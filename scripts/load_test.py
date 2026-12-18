#!/usr/bin/env python3
"""Simple load generator (stdlib only): mostly reads, a few writes.

  python scripts/load_test.py http://localhost:8080 60 20
                              base_url            secs threads
"""
import json
import random
import sys
import threading
import time
import urllib.request

base = sys.argv[1] if len(sys.argv) > 1 else "http://localhost:8080"
duration = int(sys.argv[2]) if len(sys.argv) > 2 else 60
threads = int(sys.argv[3]) if len(sys.argv) > 3 else 10
counts = {"ok": 0, "err": 0}
lock = threading.Lock()


def hit(path, body=None):
    data = json.dumps(body).encode() if body else None
    req = urllib.request.Request(base + path, data=data, headers={"Content-Type": "application/json"})
    try:
        urllib.request.urlopen(req, timeout=10).read()
        key = "ok"
    except Exception:
        key = "err"
    with lock:
        counts[key] += 1


def worker(end):
    while time.time() < end:
        r = random.random()
        if r < 0.7:
            hit("/products")
        elif r < 0.95:
            hit(f"/products/{random.randint(1, 20)}")
        else:
            hit("/orders", {"product_id": random.randint(1, 20), "quantity": random.randint(1, 3)})


end = time.time() + duration
ts = [threading.Thread(target=worker, args=(end,)) for _ in range(threads)]
[t.start() for t in ts]
[t.join() for t in ts]
print(counts)
