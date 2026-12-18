"""E-commerce API: reads -> RDS read replica, writes -> RDS primary, observable via Datadog."""
import json
import logging
import os
from contextlib import asynccontextmanager
from typing import Optional

from datadog import initialize, statsd
from fastapi import FastAPI, HTTPException, Query
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field

import db

SERVICE = os.getenv("DD_SERVICE", "ecommerce-api")
ENV = os.getenv("DD_ENV", "development")


class JsonFormatter(logging.Formatter):
    """JSON logs carrying Datadog trace correlation fields (DD_LOGS_INJECTION=true)."""

    def format(self, record):
        payload = {
            "timestamp": self.formatTime(record, "%Y-%m-%dT%H:%M:%S%z"),
            "level": record.levelname,
            "logger": record.name,
            "message": record.getMessage(),
            "dd.service": getattr(record, "dd.service", SERVICE),
            "dd.env": getattr(record, "dd.env", ENV),
            "dd.version": getattr(record, "dd.version", os.getenv("DD_VERSION", "")),
            "dd.trace_id": str(getattr(record, "dd.trace_id", "0")),
            "dd.span_id": str(getattr(record, "dd.span_id", "0")),
        }
        if record.exc_info:
            payload["exc_info"] = self.formatException(record.exc_info)
        return json.dumps(payload)


_handler = logging.StreamHandler()
_handler.setFormatter(JsonFormatter())
logging.basicConfig(level=os.getenv("LOG_LEVEL", "INFO"), handlers=[_handler], force=True)
log = logging.getLogger("ecommerce.api")

# DogStatsD client -> Datadog Agent (UDP 8125)
initialize(
    statsd_host=os.getenv("DD_AGENT_HOST", "localhost"),
    statsd_port=int(os.getenv("DD_DOGSTATSD_PORT", "8125")),
)


@asynccontextmanager
async def lifespan(app: FastAPI):
    db.init_pools()
    if os.getenv("SEED_ON_STARTUP", "false").lower() == "true":
        db.seed_database(os.getenv("SEED_FILE", "/app/seeds/init.sql"))
    yield
    db.close_pools()


app = FastAPI(title="E-commerce API", version="1.0.0", lifespan=lifespan)


@app.middleware("http")
async def count_product_requests(request, call_next):
    # Custom COUNTER metric: every request to any /products endpoint
    if request.url.path.startswith("/products"):
        statsd.increment('products.requests.total')
    return await call_next(request)


class OrderIn(BaseModel):
    product_id: int
    quantity: int = Field(1, ge=1, le=100)


@app.get("/health")
def health():
    try:
        db.query("SELECT 1 AS ok", fetch="one", role="writer")
        db.query("SELECT 1 AS ok", fetch="one", role="reader")
    except Exception as exc:  # noqa: BLE001
        log.error("health check failed: %s", exc)
        return JSONResponse(status_code=503, content={"status": "unhealthy"})
    return {"status": "ok", "service": SERVICE, "env": ENV}


@app.get("/products")
def list_products(
    category: Optional[str] = None,
    limit: int = Query(50, ge=1, le=200),
    offset: int = Query(0, ge=0),
):
    cols = "id, sku, name, description, category, price_cents, stock"
    if category:
        return db.query(
            f"SELECT {cols} FROM products WHERE category = %s ORDER BY id LIMIT %s OFFSET %s",
            (category, limit, offset),
        )
    return db.query(
        f"SELECT {cols} FROM products ORDER BY id LIMIT %s OFFSET %s", (limit, offset)
    )


@app.get("/products/{product_id}")
def get_product(product_id: int):
    row = db.query(
        "SELECT id, sku, name, description, category, price_cents, stock "
        "FROM products WHERE id = %s",
        (product_id,),
        fetch="one",
    )
    if not row:
        raise HTTPException(status_code=404, detail="product not found")
    return row


@app.post("/orders", status_code=201)
def create_order(order: OrderIn):
    """Simulated write: INSERT is routed to the primary."""
    row = db.query(
        "INSERT INTO orders (product_id, quantity, total_cents) "
        "SELECT id, %s, price_cents * %s FROM products WHERE id = %s "
        "RETURNING id, product_id, quantity, total_cents, status, created_at",
        (order.quantity, order.quantity, order.product_id),
        fetch="one",
    )
    if not row:
        raise HTTPException(status_code=404, detail="product not found")
    statsd.increment('orders.created.total')
    return row


@app.get("/debug/db-routing")
def db_routing():
    """Shows which host serves reads vs writes (replica reports is_replica=true)."""
    sql = "SELECT inet_server_addr()::text AS server_ip, pg_is_in_recovery() AS is_replica"
    return {
        "writer": {"host": db.WRITER_HOST, **db.query(sql, fetch="one", role="writer")},
        "reader": {"host": db.READER_HOST, **db.query(sql, fetch="one", role="reader")},
    }
