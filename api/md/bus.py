"""Thread-safe tick fan-out for SSE subscribers."""

from __future__ import annotations

import queue
import threading
import time
from typing import Any, Dict, Iterable, List, Optional, Set


class TickBus:
    def __init__(self) -> None:
        self._lock = threading.Lock()
        self._subs: List[queue.Queue] = []
        self._latest: Dict[str, Dict[str, Any]] = {}
        self._seq = 0

    def publish(self, tick: Dict[str, Any]) -> None:
        inst = str(tick.get("inst") or "").strip()
        if not inst:
            return
        with self._lock:
            self._seq += 1
            tick = dict(tick)
            tick.setdefault("seq", self._seq)
            self._latest[inst] = tick
            dead: List[queue.Queue] = []
            for q in self._subs:
                try:
                    q.put_nowait(tick)
                except queue.Full:
                    # Drop oldest then retry once — SSE clients must stay live.
                    try:
                        q.get_nowait()
                    except queue.Empty:
                        pass
                    try:
                        q.put_nowait(tick)
                    except queue.Full:
                        dead.append(q)
            for q in dead:
                if q in self._subs:
                    self._subs.remove(q)

    def latest(self, instruments: Optional[Iterable[str]] = None) -> List[Dict[str, Any]]:
        with self._lock:
            if instruments is None:
                return list(self._latest.values())
            wanted = {i.strip() for i in instruments if i and i.strip()}
            by_lower = {k.lower(): v for k, v in self._latest.items()}
            out: List[Dict[str, Any]] = []
            for inst in wanted:
                hit = self._latest.get(inst)
                if hit is None:
                    hit = by_lower.get(inst.lower())
                if hit is not None:
                    out.append(hit)
            return out

    def subscribe(self, maxsize: int = 256) -> queue.Queue:
        q: queue.Queue = queue.Queue(maxsize=maxsize)
        with self._lock:
            self._subs.append(q)
        return q

    def unsubscribe(self, q: queue.Queue) -> None:
        with self._lock:
            if q in self._subs:
                self._subs.remove(q)

    def subscriber_count(self) -> int:
        with self._lock:
            return len(self._subs)


def parse_inst_query(raw: Optional[str], fallback: str) -> Set[str]:
    text = (raw or "").strip() or fallback
    parts = [p.strip() for p in text.replace(";", ",").split(",")]
    return {p for p in parts if p}


def sleep_heartbeat(seconds: float = 15.0) -> None:
    time.sleep(seconds)
