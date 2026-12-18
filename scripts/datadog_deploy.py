#!/usr/bin/env python3
"""Create the dashboard + monitor in Datadog and write the dashboard URL into submission.json.

Usage (Git Bash):
  export DD_API_KEY=... DD_APP_KEY=... DD_SITE=datadoghq.com
  python scripts/datadog_deploy.py
"""
import json
import os
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
API_KEY = os.environ.get("DD_API_KEY")
APP_KEY = os.environ.get("DD_APP_KEY")
SITE = os.environ.get("DD_SITE", "datadoghq.com")

if not API_KEY or not APP_KEY:
    sys.exit("Set DD_API_KEY and DD_APP_KEY first.")

API = f"https://api.{SITE}"
APP = f"https://app.{SITE}" if SITE in ("datadoghq.com", "datadoghq.eu") else f"https://{SITE}"


def call(path, body):
    req = urllib.request.Request(
        API + path,
        data=json.dumps(body).encode(),
        method="POST",
        headers={
            "Content-Type": "application/json",
            "DD-API-KEY": API_KEY,
            "DD-APPLICATION-KEY": APP_KEY,
        },
    )
    with urllib.request.urlopen(req, timeout=30) as resp:
        return json.load(resp)


def main():
    dashboard = json.loads((ROOT / "datadog/dashboard.json").read_text())
    monitor = json.loads((ROOT / "datadog/monitor.json").read_text())

    created = call("/api/v1/dashboard", dashboard)
    url = APP + created["url"]
    print("Dashboard:", url)

    # Try to make the dashboard publicly shareable (needs permission; falls back to private URL)
    try:
        shared = call("/api/v1/dashboard/public", {"dashboard_id": created["id"], "share_type": "open"})
        url = shared.get("public_url", url)
        print("Public URL:", url)
    except urllib.error.HTTPError as exc:
        print(f"Could not create public share link ({exc.code}); use Share > Generate public URL in the UI.")

    mon = call("/api/v1/monitor", monitor)
    print("Monitor id:", mon.get("id"))

    sub_path = ROOT / "submission.json"
    sub = json.loads(sub_path.read_text())
    sub["datadog_dashboard_url"] = url
    sub_path.write_text(json.dumps(sub, indent=2) + "\n")
    print("submission.json updated")


if __name__ == "__main__":
    try:
        main()
    except urllib.error.HTTPError as exc:
        sys.exit(f"Datadog API error {exc.code}: {exc.read().decode()}")
