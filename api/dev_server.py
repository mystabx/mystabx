#!/usr/bin/env python3
"""Dev-only thin HTTP API until C++ mystabx-server lands.

Serves:
  GET /api/health
  GET /api/md/sse?inst=c2705[,…]   text/event-stream ticks
  GET /md/sse?inst=…               alias

Stdlib only — no pip install required for local start.sh.
"""

from __future__ import annotations

import argparse
import json
import os
import queue
import sys
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Optional
from urllib.parse import parse_qs, urlparse

# Allow `python api/dev_server.py` without installing a package.
_API_DIR = Path(__file__).resolve().parent
if str(_API_DIR) not in sys.path:
    sys.path.insert(0, str(_API_DIR))

from md.bus import parse_inst_query  # noqa: E402
from md.service import MdService  # noqa: E402

VERSION = "0.6.5-dev"
ENV = "sim"

MD = MdService()


def health_payload() -> dict:
    md = MD.status()
    return {
        "ok": True,
        "service": "mystabx-api",
        "impl": "python-dev",
        "version": VERSION,
        "env": ENV,
        "note": "Thin bridge until C++ mystabx-server (Drogon) replaces this process",
        "md": md,
    }


def _cors_origin(handler: BaseHTTPRequestHandler) -> Optional[str]:
    origin = handler.headers.get("Origin", "")
    if origin.startswith("http://127.0.0.1:") or origin.startswith("http://localhost:"):
        return origin
    return None


class Handler(BaseHTTPRequestHandler):
    server_version = f"mystabx-dev/{VERSION}"
    protocol_version = "HTTP/1.1"

    def log_message(self, fmt: str, *args) -> None:
        sys.stderr.write("[mystabx-api] %s - %s\n" % (self.address_string(), fmt % args))

    def _send_json(self, code: int, body: dict) -> None:
        data = json.dumps(body, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("Connection", "close")
        origin = _cors_origin(self)
        if origin:
            self.send_header("Access-Control-Allow-Origin", origin)
            self.send_header("Vary", "Origin")
        self.end_headers()
        self.wfile.write(data)

    def do_OPTIONS(self) -> None:  # noqa: N802
        origin = _cors_origin(self)
        self.send_response(204)
        if origin:
            self.send_header("Access-Control-Allow-Origin", origin)
            self.send_header("Access-Control-Allow-Methods", "GET, OPTIONS")
            self.send_header("Access-Control-Allow-Headers", "Content-Type, Last-Event-ID")
            self.send_header("Vary", "Origin")
        self.end_headers()

    def do_GET(self) -> None:  # noqa: N802
        parsed = urlparse(self.path)
        path = parsed.path.rstrip("/") or "/"
        qs = parse_qs(parsed.query)

        if path in ("/api/health", "/health"):
            self._send_json(200, health_payload())
            return

        if path in ("/api/md/sse", "/md/sse"):
            self._stream_sse(qs)
            return

        if path in ("/api/md", "/md"):
            self._send_json(
                200,
                {
                    "service": "mystabx-md",
                    "sse": "/api/md/sse?inst=" + MD.settings.corn_main,
                    "corn_main": MD.settings.corn_main,
                    "status": MD.status(),
                    "contract": {
                        "event": "tick",
                        "fields": ["inst", "last", "bid1", "ask1", "vol", "ts", "source"],
                        "heartbeat": "event: ping every ~15s",
                    },
                },
            )
            return

        if path in ("/", "/api"):
            self._send_json(
                200,
                {
                    "service": "mystabx-api",
                    "impl": "python-dev",
                    "health": "/api/health",
                    "md_sse": "/api/md/sse?inst=" + MD.settings.corn_main,
                },
            )
            return

        self._send_json(404, {"ok": False, "error": "not_found", "path": path})

    def _stream_sse(self, qs: dict) -> None:
        raw_inst = (qs.get("inst") or [None])[0]
        instruments = parse_inst_query(raw_inst, MD.settings.default_inst)
        MD.ensure_instruments(instruments)

        origin = _cors_origin(self)
        self.send_response(200)
        self.send_header("Content-Type", "text/event-stream; charset=utf-8")
        self.send_header("Cache-Control", "no-cache, no-store")
        self.send_header("Connection", "keep-alive")
        self.send_header("X-Accel-Buffering", "no")
        if origin:
            self.send_header("Access-Control-Allow-Origin", origin)
            self.send_header("Vary", "Origin")
        self.end_headers()

        # Hello + snapshot
        hello = {
            "ok": True,
            "mode": MD.status().get("mode"),
            "inst": sorted(instruments),
            "corn_main": MD.settings.corn_main,
            "note": MD.status().get("note"),
        }
        self._sse_write("hello", hello)

        for tick in MD.bus.latest(instruments):
            self._sse_write("tick", tick, event_id=str(tick.get("seq", "")))

        q = MD.bus.subscribe()
        last_ping = time.monotonic()
        try:
            while True:
                try:
                    tick = q.get(timeout=1.0)
                except queue.Empty:
                    tick = None
                if tick is not None:
                    inst = str(tick.get("inst") or "")
                    if inst in instruments:
                        self._sse_write("tick", tick, event_id=str(tick.get("seq", "")))
                now = time.monotonic()
                if now - last_ping >= 15.0:
                    self._sse_write("ping", {"t": int(now)})
                    last_ping = now
        except (BrokenPipeError, ConnectionResetError, OSError):
            pass
        finally:
            MD.bus.unsubscribe(q)

    def _sse_write(self, event: str, data: dict, event_id: str = "") -> None:
        payload = json.dumps(data, ensure_ascii=False, separators=(",", ":"))
        chunks = [f"event: {event}\n"]
        if event_id:
            chunks.append(f"id: {event_id}\n")
        chunks.append(f"data: {payload}\n\n")
        self.wfile.write("".join(chunks).encode("utf-8"))
        self.wfile.flush()


def parse_args(argv: list | None = None) -> argparse.Namespace:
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


def main(argv: list | None = None) -> int:
    args = parse_args(argv)
    MD.start()
    httpd = ThreadingHTTPServer((args.host, args.port), Handler)
    # Allow faster restart after Ctrl+C on macOS.
    httpd.allow_reuse_address = True
    print(
        f"[mystabx-api] listening http://{args.host}:{args.port}/  "
        f"health=/api/health  md_sse=/api/md/sse?inst={MD.settings.corn_main}  "
        f"md_mode={MD.status().get('mode')}",
        flush=True,
    )
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print("\n[mystabx-api] shutdown", flush=True)
    finally:
        MD.stop()
        httpd.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
