#!/usr/bin/env python3
"""Dev-only thin HTTP/WS API until / alongside C++ server_api.

Serves:
  GET /api/health
  GET /api/md
  GET /api/md/history?symbol=&period=&from=&to=&limit=
  WS  /ws/md?inst=c2705[,…]   JSON envelopes {type,env,seq,data}
  GET /api/md/sse?inst=…      legacy SSE (optional)

Stdlib only — no pip install required for local start.sh.
"""

from __future__ import annotations

import argparse
import json
import os
import queue
import select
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

import docs_lib  # noqa: E402
from md.bus import parse_inst_query  # noqa: E402
from md.history import history_payload  # noqa: E402
from md.service import MdService  # noqa: E402
from settings_catalog import response_for  # noqa: E402
from md.ws_util import (  # noqa: E402
    accept_key,
    encode_close,
    encode_text,
    envelope,
    is_websocket_upgrade,
    try_read_text,
)

VERSION = "0.6.6-dev"
ENV = "sim"

MD = MdService()


def run_env() -> str:
    # Badge from hongyuan env_mode / trading_env; CTP sim ≠ 实盘.
    return MD.trading_env()


def health_payload() -> dict:
    md = MD.status()
    return {
        "ok": True,
        "service": "mystabx-api",
        "impl": "python-dev",
        "version": VERSION,
        "env": run_env(),
        "note": "Thin bridge; prefer C++ server_api when built",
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
        self.send_header("Content-Length", str(data.__len__()))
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
            self.send_header("Access-Control-Allow-Headers", "Content-Type")
            self.send_header("Vary", "Origin")
        self.end_headers()

    def do_GET(self) -> None:  # noqa: N802
        parsed = urlparse(self.path)
        path = parsed.path.rstrip("/") or "/"
        qs = parse_qs(parsed.query)

        if is_websocket_upgrade(self.headers) and path in ("/ws/md", "/ws"):
            self._handle_ws(qs)
            return

        if path in ("/api/health", "/health"):
            self._send_json(200, health_payload())
            return

        if path == "/api/settings/catalog":
            self._send_json(200, response_for("catalog"))
            return
        if path == "/api/settings/environments":
            self._send_json(200, response_for("environments"))
            return
        if path == "/api/settings/data-sources":
            self._send_json(200, response_for("data-sources"))
            return

        if path in ("/api/md/sse", "/md/sse"):
            self._stream_sse(qs)
            return

        if path in ("/api/md/history", "/md/history"):
            symbol = (qs.get("symbol") or qs.get("inst") or [""])[0]
            period = (qs.get("period") or ["1m"])[0]
            from_s = (qs.get("from") or [None])[0]
            to_s = (qs.get("to") or [None])[0]
            limit_s = (qs.get("limit") or [None])[0]
            kind_s = (qs.get("kind") or [None])[0]
            exchange_s = (qs.get("exchange") or [None])[0]
            body = history_payload(
                symbol, period, from_s, to_s, limit_s, kind=kind_s, exchange=exchange_s
            )
            code = 200 if body.get("ok", True) else 400
            self._send_json(code, body)
            return

        if path in ("/api/md", "/md"):
            self._send_json(
                200,
                {
                    "service": "mystabx-md",
                    "ws": "/ws/md?inst=" + MD.settings.corn_main,
                    "sse": "/api/md/sse?inst=" + MD.settings.corn_main,
                    "history": "/api/md/history?symbol=&period=1m",
                    "corn_main": MD.settings.corn_main,
                    "status": MD.status(),
                    "contract": {
                        "envelope": "type/env/seq/data",
                        "types": "hello|tick|pong",
                        "legacy_sse": "event: tick (optional)",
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
                    "settings": "/api/settings/catalog",
                    "docs": "/api/docs",
                    "md_ws": "/ws/md?inst=" + MD.settings.corn_main,
                },
            )
            return

        if path == "/api/docs":
            self._send_json(200, {"ok": True, "dirs": docs_lib.list_dir_counts()})
            return

        if path.startswith("/api/docs/"):
            parts = [p for p in path.split("/") if p]
            # api, docs, slug[, name]
            if len(parts) == 3:
                listed = docs_lib.list_files(parts[2])
                if listed is None:
                    self._send_json(
                        404,
                        {"ok": False, "error": "unknown_slug", "slug": parts[2]},
                    )
                    return
                self._send_json(200, listed)
                return
            if len(parts) == 4:
                body = docs_lib.read_file(parts[2], parts[3])
                if body is None:
                    self._send_json(
                        404,
                        {
                            "ok": False,
                            "error": "not_found",
                            "slug": parts[2],
                            "name": parts[3],
                        },
                    )
                    return
                self._send_json(200, body)
                return

        self._send_json(404, {"ok": False, "error": "not_found", "path": path})

    def _handle_ws(self, qs: dict) -> None:
        key = self.headers.get("Sec-WebSocket-Key")
        if not key:
            self.send_error(400, "Missing Sec-WebSocket-Key")
            return
        raw_inst = (qs.get("inst") or [None])[0]
        instruments = parse_inst_query(raw_inst, MD.settings.default_inst)
        MD.ensure_instruments(instruments)

        self.send_response(101, "Switching Protocols")
        self.send_header("Upgrade", "websocket")
        self.send_header("Connection", "Upgrade")
        self.send_header("Sec-WebSocket-Accept", accept_key(key))
        self.end_headers()

        sock = self.connection
        sock.setblocking(False)

        hello = {
            "ok": True,
            "mode": MD.status().get("mode"),
            "inst": sorted(instruments),
            "corn_main": MD.settings.corn_main,
            "note": MD.status().get("note"),
        }
        try:
            env = run_env()
            sock.sendall(encode_text(envelope("hello", hello, env=env)))
            for tick in MD.bus.latest(instruments):
                sock.sendall(
                    encode_text(
                        envelope(
                            "tick", tick, seq=int(tick.get("seq") or 0), env=env
                        )
                    )
                )

            q = MD.bus.subscribe()
            last_ping = time.monotonic()
            buf = bytearray()
            try:
                while True:
                    r, _, _ = select.select([sock], [], [], 1.0)
                    if r:
                        chunk = sock.recv(4096)
                        if not chunk:
                            break
                        buf.extend(chunk)
                        while True:
                            text, close = try_read_text(buf)
                            if close == "close":
                                raise ConnectionResetError("client close")
                            if text is None:
                                break
                            try:
                                msg = json.loads(text)
                            except json.JSONDecodeError:
                                continue
                            if isinstance(msg, dict) and msg.get("type") == "ping":
                                sock.sendall(
                                    encode_text(
                                        envelope(
                                            "pong",
                                            {"t": int(time.time())},
                                            env=env,
                                        )
                                    )
                                )
                    try:
                        tick = q.get_nowait()
                    except queue.Empty:
                        tick = None
                    if tick is not None:
                        inst = str(tick.get("inst") or "")
                        if any(inst.lower() == i.lower() for i in instruments):
                            sock.sendall(
                                encode_text(
                                    envelope(
                                        "tick",
                                        tick,
                                        seq=int(tick.get("seq") or 0),
                                        env=env,
                                    )
                                )
                            )
                    now = time.monotonic()
                    if now - last_ping >= 15.0:
                        sock.sendall(
                            encode_text(
                                envelope("ping", {"t": int(now)}, env=env)
                            )
                        )
                        last_ping = now
            finally:
                MD.bus.unsubscribe(q)
        except (BrokenPipeError, ConnectionResetError, OSError):
            pass
        finally:
            try:
                sock.sendall(encode_close())
            except OSError:
                pass
            try:
                sock.close()
            except OSError:
                pass
            # Prevent BaseHTTPRequestHandler from touching the closed socket.
            self.close_connection = True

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
                    if any(inst.lower() == i.lower() for i in instruments):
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
    httpd.allow_reuse_address = True
    print(
        f"[mystabx-api] listening http://{args.host}:{args.port}/  "
        f"health=/api/health  md_ws=/ws/md?inst={MD.settings.corn_main}  "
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
