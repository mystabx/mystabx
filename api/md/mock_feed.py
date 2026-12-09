"""Simulated ticks labeled source=mock (keeps SSE path alive without CTP)."""

from __future__ import annotations

import math
import random
import threading
import time
from datetime import datetime, timezone
from typing import Iterable, Set
from zoneinfo import ZoneInfo

from .bus import TickBus

# Asia/Shanghai display for ts; fallback if zoneinfo data missing.
try:
    SH_TZ = ZoneInfo("Asia/Shanghai")
except Exception:  # pragma: no cover
    SH_TZ = timezone.utc


class MockFeed:
    def __init__(self, bus: TickBus, instruments: Iterable[str]) -> None:
        self._bus = bus
        self._instruments: Set[str] = {i.strip() for i in instruments if i.strip()}
        self._stop = threading.Event()
        self._thread: threading.Thread | None = None
        # Seed mid prices by product letter
        self._mid = {inst: _seed_mid(inst) for inst in self._instruments}

    def start(self) -> None:
        if self._thread and self._thread.is_alive():
            return
        self._stop.clear()
        self._thread = threading.Thread(target=self._run, name="md-mock", daemon=True)
        self._thread.start()

    def stop(self) -> None:
        self._stop.set()
        if self._thread:
            self._thread.join(timeout=2.0)

    def ensure_instruments(self, instruments: Iterable[str]) -> None:
        for inst in instruments:
            inst = inst.strip()
            if not inst:
                continue
            if inst not in self._instruments:
                self._instruments.add(inst)
                self._mid[inst] = _seed_mid(inst)

    def _run(self) -> None:
        t0 = time.time()
        while not self._stop.is_set():
            now = datetime.now(tz=SH_TZ)
            elapsed = time.time() - t0
            for inst in list(self._instruments):
                mid = self._mid.get(inst, 2400.0)
                # Gentle walk + small sine so the home card visibly updates.
                mid += random.uniform(-0.8, 0.8) + 0.15 * math.sin(elapsed / 3.0)
                mid = max(1.0, mid)
                self._mid[inst] = mid
                tick_size = _tick_size(inst)
                last = _round_tick(mid, tick_size)
                seed = _seed_mid(inst)
                vol = int(10000 + (elapsed * 7) + random.randint(0, 20))
                payload = {
                    "inst": inst,
                    "last": last,
                    "open": seed,
                    "high": max(seed, last),
                    "low": min(seed, last),
                    "preSettle": seed,
                    "preClose": seed,
                    "settle": seed,
                    "limitUp": _round_tick(seed * 1.08, tick_size),
                    "limitDown": _round_tick(seed * 0.92, tick_size),
                    "oi": 120000,
                    "vol": vol,
                    "ts": now.isoformat(timespec="milliseconds"),
                    "source": "mock",
                }
                # Synthesize 5-level book for DepthPanel (guide §13.1).
                for i in range(1, 6):
                    payload[f"bid{i}"] = _round_tick(last - tick_size * i, tick_size)
                    payload[f"ask{i}"] = _round_tick(last + tick_size * i, tick_size)
                    payload[f"bidVol{i}"] = random.randint(1, 40) * i
                    payload[f"askVol{i}"] = random.randint(1, 40) * i
                self._bus.publish(payload)
            self._stop.wait(0.6)


def _seed_mid(inst: str) -> float:
    key = inst.lower()
    if key.startswith("c") and len(key) >= 2 and key[1].isdigit():
        return 2380.0  # corn-ish
    if key.startswith("cu"):
        return 75000.0
    if key.startswith("ag"):
        return 7200.0
    return 1000.0 + (abs(hash(inst)) % 500)


def _tick_size(inst: str) -> float:
    key = inst.lower()
    if key.startswith("c") and len(key) >= 2 and key[1].isdigit():
        return 1.0
    if key.startswith("cu"):
        return 10.0
    return 1.0


def _round_tick(price: float, tick: float) -> float:
    if tick <= 0:
        return round(price, 2)
    return round(round(price / tick) * tick, 4)
