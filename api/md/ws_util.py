"""Minimal RFC6455 text WebSocket helpers (stdlib only) for Python API fallback."""

from __future__ import annotations

import base64
import hashlib
import json
import struct
from typing import Any, Optional


GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"


def accept_key(sec_key: str) -> str:
    digest = hashlib.sha1((sec_key + GUID).encode("utf-8")).digest()
    return base64.b64encode(digest).decode("ascii")


def encode_text(payload: str) -> bytes:
    data = payload.encode("utf-8")
    n = len(data)
    header = bytearray([0x81])  # FIN + text
    if n < 126:
        header.append(n)
    elif n < 65536:
        header.append(126)
        header.extend(struct.pack("!H", n))
    else:
        header.append(127)
        header.extend(struct.pack("!Q", n))
    return bytes(header) + data


def encode_close(code: int = 1000) -> bytes:
    return bytes([0x88, 0x02]) + struct.pack("!H", code)


def try_read_text(buf: bytearray) -> tuple[Optional[str], Optional[str]]:
    """Return (text, 'close'|None). Consumes complete frames from buf.
    Incomplete → (None, None). Close frame → (None, 'close').
    """
    if len(buf) < 2:
        return None, None
    b0, b1 = buf[0], buf[1]
    opcode = b0 & 0x0F
    masked = (b1 & 0x80) != 0
    ln = b1 & 0x7F
    idx = 2
    if ln == 126:
        if len(buf) < 4:
            return None, None
        ln = struct.unpack("!H", buf[2:4])[0]
        idx = 4
    elif ln == 127:
        if len(buf) < 10:
            return None, None
        ln = struct.unpack("!Q", buf[2:10])[0]
        idx = 10
    mask_len = 4 if masked else 0
    if len(buf) < idx + mask_len + ln:
        return None, None
    mask = buf[idx : idx + mask_len] if masked else b""
    idx += mask_len
    payload = bytearray(buf[idx : idx + ln])
    del buf[: idx + ln]
    if masked:
        for i in range(len(payload)):
            payload[i] ^= mask[i % 4]
    if opcode == 0x8:
        return None, "close"
    if opcode == 0x9:  # ping → ignore here; caller may pong
        return None, None
    if opcode == 0x1:
        return payload.decode("utf-8", errors="replace"), None
    return None, None


def envelope(
    msg_type: str, data: dict[str, Any], seq: int = 0, env: str = "sim"
) -> str:
    body: dict[str, Any] = {"type": msg_type, "env": env, "data": data}
    if seq:
        body["seq"] = seq
    return json.dumps(body, ensure_ascii=False, separators=(",", ":"))


def is_websocket_upgrade(headers: Any) -> bool:
    upgrade = (headers.get("Upgrade") or "").lower()
    connection = (headers.get("Connection") or "").lower()
    return upgrade == "websocket" and "upgrade" in connection
