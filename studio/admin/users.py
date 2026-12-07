"""In-process user directory for GET/POST/DELETE /v1/admin/users."""

from __future__ import annotations

from dataclasses import dataclass, field
from threading import Lock

_lock = Lock()


@dataclass(slots=True)
class UserRecord:
    id: str
    username: str
    display_name: str
    email: str
    status: str
    role_ids: list[str] = field(default_factory=list)
    mode: str = "institution"
    last_login_at: str | None = None

    def as_dict(self) -> dict:
        return {
            "id": self.id,
            "username": self.username,
            "display_name": self.display_name,
            "email": self.email,
            "status": self.status,
            "role_ids": list(self.role_ids),
            "mode": self.mode,
            "last_login_at": self.last_login_at,
        }


def _seed() -> list[UserRecord]:
    # role_ids align with schemas/sql platform seed (sys_roles.id)
    rows = [
        ("u1", "owner", "本机 Owner", "owner@localhost", "active", ["role-owner"], "solo", "2026-12-07 15:20:11"),
        ("u2", "analyst", "研究员 林清", "linqing@example.com", "active", ["role-analyst"], "institution", "2026-12-07 14:02:44"),
        ("u3", "trader", "交易员 周衡", "zhouheng@example.com", "active", ["role-trader"], "institution", "2026-12-06 21:18:03"),
        ("u4", "risk", "风控 沈岚", "shenlan@example.com", "active", ["role-risk-admin"], "institution", "2026-12-07 09:41:27"),
        ("u5", "guest", "只读访客", "guest@example.com", "disabled", ["role-analyst"], "institution", None),
        ("u6", "ops", "运维 何舟", "hezhou@example.com", "active", ["role-admin"], "institution", "2026-12-05 18:11:02"),
        ("u7", "quant_a", "量化 陈启", "chenqi@example.com", "active", ["role-analyst"], "institution", "2026-12-07 08:22:19"),
        ("u8", "quant_b", "量化 陆远", "luyuan@example.com", "active", ["role-analyst"], "institution", "2026-12-06 16:40:55"),
        ("u9", "trader_b", "交易员 韩奕", "hanyi@example.com", "active", ["role-trader"], "institution", "2026-12-07 10:05:33"),
        ("u10", "trader_c", "交易员 许宁", "xuning@example.com", "disabled", ["role-trader"], "institution", None),
        ("u11", "audit", "审计 纪岚", "jilan@example.com", "active", ["role-risk-admin"], "institution", "2026-12-04 12:18:47"),
        ("u12", "viewer", "观察员 白露", "bailu@example.com", "active", ["role-analyst"], "institution", "2026-12-03 09:01:12"),
        ("u13", "desk_a", "席位助理 宋柯", "songke@example.com", "active", ["role-trader"], "institution", "2026-12-02 21:44:08"),
        ("u14", "desk_b", "席位助理 梁舟", "liangzhou@example.com", "active", ["role-trader"], "institution", "2026-12-01 15:27:36"),
        ("u15", "temp", "临时账号", "temp@example.com", "disabled", ["role-analyst"], "institution", None),
    ]
    return [
        UserRecord(
            id=i,
            username=name,
            display_name=display,
            email=email,
            status=status,
            role_ids=list(roles),
            mode=mode,
            last_login_at=last,
        )
        for i, name, display, email, status, roles, mode, last in rows
    ]


_users: list[UserRecord] = _seed()
_seq = 16


def query_users(q: str = "", mode: str = "") -> list[dict]:
    needle = q.strip().lower()
    mode_filter = mode.strip()
    if mode_filter == "全部":
        mode_filter = ""
    with _lock:
        rows = [row.as_dict() for row in _users]
    matched: list[dict] = []
    for row in rows:
        if mode_filter and row["mode"] != mode_filter:
            continue
        if needle:
            blob = " ".join(
                [row["username"], row["display_name"], row["email"]]
            ).lower()
            if needle not in blob:
                continue
        matched.append(row)
    return matched


def upsert_user(payload: dict) -> dict:
    global _seq
    username = str(payload.get("username") or "").strip()
    display_name = str(payload.get("display_name") or "").strip()
    if not username or not display_name:
        raise ValueError("username and display_name are required")
    user_id = str(payload.get("id") or "").strip()
    status = payload.get("status") or "active"
    if status not in ("active", "disabled"):
        raise ValueError("invalid status")
    mode = payload.get("mode") or "institution"
    if mode not in ("solo", "institution"):
        raise ValueError("invalid mode")
    role_ids = [str(x) for x in (payload.get("role_ids") or [])]
    record = UserRecord(
        id=user_id,
        username=username,
        display_name=display_name,
        email=str(payload.get("email") or "").strip(),
        status=status,
        role_ids=role_ids,
        mode=mode,
        last_login_at=payload.get("last_login_at"),
    )
    with _lock:
        if record.id:
            for index, row in enumerate(_users):
                if row.id == record.id:
                    record.last_login_at = record.last_login_at or row.last_login_at
                    _users[index] = record
                    return record.as_dict()
        _seq += 1
        record.id = record.id or f"u{_seq}"
        _users.insert(0, record)
        return record.as_dict()


def delete_user(user_id: str) -> str:
    """Return 'ok', 'protected', or 'missing'."""
    with _lock:
        if user_id == "u1":
            return "protected"
        before = len(_users)
        _users[:] = [row for row in _users if row.id != user_id]
        if len(_users) == before:
            return "missing"
        return "ok"
