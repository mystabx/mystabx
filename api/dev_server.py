#!/usr/bin/env python3
"""Dev-only thin HTTP API until C++ mystabx-server lands.

Serves architecture-aligned GET /api/health on 127.0.0.1:8080 by default.
Stdlib only — no pip install required for local start.sh.
"""

from __future__ import annotations

import argparse
import json
import os
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse

VERSION = "0.6.4-dev"
ENV = "sim"


def health_payload() -> dict:
    return {
        "ok": True,
        "service": "mystabx-api",
        "impl": "python-dev",
        "version": VERSION,
        "env": ENV,
        "note": "Thin bridge until C++ mystabx-server (Drogon) replaces this process",
    }


class Handler(BaseHTTPRequestHandler):
    server_version = f"mystabx-dev/{VERSION}"

    def log_message(self, fmt: str, *args) -> None:
        sys.stderr.write("[mystabx-api] %s - %s\n" % (self.address_string(), fmt % args))

    def _send_json(self, code: int, body: dict) -> None:
        data = json.dumps(body, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        # Vite dev origin (ui) may call health directly; keep CORS narrow.
        origin = self.headers.get("Origin", "")
        if origin.startswith("http://127.0.0.1:") or origin.startswith("http://localhost:"):
            self.send_header("Access-Control-Allow-Origin", origin)
            self.send_header("Vary", "Origin")
        self.end_headers()
        self.wfile.write(data)

    def do_OPTIONS(self) -> None:  # noqa: N802
        origin = self.headers.get("Origin", "")
        self.send_response(204)
        if origin.startswith("http://127.0.0.1:") or origin.startswith("http://localhost:"):
            self.send_header("Access-Control-Allow-Origin", origin)
            self.send_header("Access-Control-Allow-Methods", "GET, OPTIONS")
            self.send_header("Access-Control-Allow-Headers", "Content-Type")
            self.send_header("Vary", "Origin")
        self.end_headers()

    def do_GET(self) -> None:  # noqa: N802
        path = urlparse(self.path).path.rstrip("/") or "/"
        if path in ("/api/health", "/health"):
            self._send_json(200, health_payload())
            return
        if path in ("/", "/api"):
            self._send_json(
                200,
                {
                    "service": "mystabx-api",
                    "impl": "python-dev",
                    "health": "/api/health",
                },
            )
            return
        self._send_json(404, {"ok": False, "error": "not_found", "path": path})


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    p = argparse.ArgumentParser(description="mystabx thin Python API (dev bridge)")
    p.add_argument(
        "--host",
        default=os.environ.get("MYSTABX_API_HOST", "127.0.0.1"),
        help="bind host (default 127.0.0.1)",
    )
    p.add_argument(
        "--port",
        type=int,
        default=int(os.environ.get("MYSTABX_API_PORT", "8080")),
        help="bind port (default 8080)",
    )
    return p.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)
    httpd = ThreadingHTTPServer((args.host, args.port), Handler)
    print(
        f"[mystabx-api] listening http://{args.host}:{args.port}/  health=/api/health",
        flush=True,
    )
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print("\n[mystabx-api] shutdown", flush=True)
    finally:
        httpd.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
