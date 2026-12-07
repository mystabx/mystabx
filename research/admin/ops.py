"""Risk precheck, compliance snapshot, and stability session for the system UI.

These values live in the studio process. They do not write Guardian or CTP.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from threading import Lock

_lock = Lock()


@dataclass(slots=True)
class RiskPrecheck:
    max_order_volume: int = 5
    max_daily_loss: float = 50000.0
    on_disconnect: str = "flatten_only"

    def as_dict(self) -> dict:
        return {
            "max_order_volume": self.max_order_volume,
            "max_daily_loss": self.max_daily_loss,
            "on_disconnect": self.on_disconnect,
            "authority": "runtime_guardian",
        }


@dataclass(slots=True)
class StabilitySession:
    running: bool = False
    phase: str = "idle"
    sampled: int = 0
    note: str = "期货压测需手动开始；休市只统计，不向柜台发单。"

    def as_dict(self) -> dict:
        return {
            "running": self.running,
            "phase": self.phase,
            "sampled": self.sampled,
            "note": self.note,
        }


_risk = RiskPrecheck()
_stability = StabilitySession()

_EVENTS = [
    {
        "trace_id": "tr_8f2a1c",
        "time": "2026-12-07 15:21:08",
        "actor": "owner",
        "action": "auth.login",
        "target": "session",
        "result": "success",
        "detail": "solo owner 本地登录",
    },
    {
        "trace_id": "tr_44ae21",
        "time": "2026-12-07 14:55:12",
        "actor": "trader",
        "action": "sim.order.submit",
        "target": "cu2602",
        "result": "success",
        "detail": "买入开仓 1 手",
    },
    {
        "trace_id": "tr_ab5510",
        "time": "2026-12-07 13:12:56",
        "actor": "risk",
        "action": "settings.write",
        "target": "guardian.max_daily_loss",
        "result": "success",
        "detail": "日内亏损阈值调整（预检副本，未写 Runtime）",
    },
    {
        "trace_id": "tr_09cc77",
        "time": "2026-12-07 14:40:03",
        "actor": "guest",
        "action": "sim.order.submit",
        "target": "IF2603",
        "result": "denied",
        "detail": "角色 readonly 无 sim:trade",
    },
]


def get_risk() -> dict:
    with _lock:
        return _risk.as_dict()


def update_risk(*, max_order_volume: int, max_daily_loss: float, on_disconnect: str) -> dict:
    if max_order_volume < 1:
        raise ValueError("max_order_volume must be >= 1")
    if max_daily_loss < 0:
        raise ValueError("max_daily_loss must be >= 0")
    if on_disconnect not in ("flatten_only", "reject_new"):
        raise ValueError("invalid on_disconnect")
    with _lock:
        _risk.max_order_volume = max_order_volume
        _risk.max_daily_loss = max_daily_loss
        _risk.on_disconnect = on_disconnect
        return _risk.as_dict()


def compliance_snapshot(trace_id: str = "") -> dict:
    needle = trace_id.strip().lower()
    events = _EVENTS
    if needle:
        events = [
            row
            for row in _EVENTS
            if needle in row["trace_id"].lower()
            or needle in row["target"].lower()
            or needle in row["actor"].lower()
        ]
    orders = sum(1 for row in _EVENTS if row["action"] == "sim.order.submit")
    cancels = sum(1 for row in _EVENTS if row["action"].endswith(".cancel"))
    return {
        "channel": "sim",
        "ctp_direct": False,
        "connected": False,
        "order_count": orders,
        "cancel_count": cancels,
        "unsupported": [
            "实盘通道（MYSTABX_ENABLE_LIVE 默认关闭）",
            "浏览器直连 CTP",
            "看穿式采集库生产版",
        ],
        "events": events if needle else [],
    }


def get_stability() -> dict:
    with _lock:
        return _stability.as_dict()


def set_stability(action: str) -> dict:
    with _lock:
        if action == "start":
            _stability.running = True
            _stability.phase = "running"
            _stability.sampled += 1
        elif action == "stop":
            _stability.running = False
            _stability.phase = "off_hours_stats"
        else:
            raise ValueError("action must be start or stop")
        return _stability.as_dict()
