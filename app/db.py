"""Database layer: separate writer (primary) and reader (replica) pools.

SELECT statements are routed to the read replica, everything else to the primary.
Every query emits the custom DogStatsD timing metric `db.query.duration_ms`.
"""
import logging
import os
import time
from contextlib import contextmanager

import psycopg2
from datadog import statsd
from psycopg2.extras import RealDictCursor
from psycopg2.pool import ThreadedConnectionPool

log = logging.getLogger("ecommerce.db")

WRITER_HOST = os.getenv("DB_WRITER_HOST", "db")
READER_HOST = os.getenv("DB_READER_HOST", WRITER_HOST)
HOSTS = {"writer": WRITER_HOST, "reader": READER_HOST}

_pools = {}


def _dsn(host):
    return {
        "host": host,
        "port": int(os.getenv("DB_PORT", "5432")),
        "dbname": os.getenv("DB_NAME", "ecommerce"),
        "user": os.getenv("DB_USER", "ecommerce"),
        "password": os.getenv("DB_PASSWORD", "ecommerce"),
        "sslmode": os.getenv("DB_SSLMODE", "prefer"),
        "connect_timeout": 5,
    }


def init_pools(retries=30, delay=2):
    maxconn = int(os.getenv("DB_POOL_MAX", "10"))
    for role, host in HOSTS.items():
        for attempt in range(1, retries + 1):
            try:
                _pools[role] = ThreadedConnectionPool(1, maxconn, **_dsn(host))
                log.info("db pool ready role=%s host=%s", role, host)
                break
            except psycopg2.OperationalError as exc:
                if attempt == retries:
                    raise
                log.warning("db not ready role=%s host=%s attempt=%d: %s", role, host, attempt, exc)
                time.sleep(delay)


def close_pools():
    for pool in _pools.values():
        pool.closeall()
    _pools.clear()


@contextmanager
def _conn(role):
    pool = _pools[role]
    conn = pool.getconn()
    try:
        yield conn
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        pool.putconn(conn)


def route(sql):
    """SELECT -> reader (replica); INSERT/UPDATE/DELETE/DDL -> writer (primary)."""
    return "reader" if sql.lstrip().lower().startswith("select") else "writer"


def query(sql, params=None, fetch="all", role=None):
    role = role or route(sql)
    start = time.perf_counter()
    try:
        with _conn(role) as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute(sql, params)
                if fetch == "all":
                    return cur.fetchall()
                if fetch == "one":
                    return cur.fetchone()
                return None
    finally:
        elapsed_ms = (time.perf_counter() - start) * 1000
        statsd.timing('db.query.duration_ms', elapsed_ms, tags=[f"db_role:{role}"])
        log.info("db_query role=%s host=%s duration_ms=%.2f", role, HOSTS[role], elapsed_ms)


def seed_database(path):
    """Run the seed script against the primary (used for RDS where initdb.d is unavailable)."""
    with open(path, "r", encoding="utf-8") as fh:
        sql = fh.read()
    with _conn("writer") as conn:
        with conn.cursor() as cur:
            cur.execute(sql)
    log.info("seed script applied host=%s file=%s", WRITER_HOST, path)
