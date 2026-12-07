"""Roles / menus / derived permissions against platform.db sys_* tables."""

from __future__ import annotations

import uuid
from datetime import datetime, timezone
from threading import Lock

from studio.db import DEFAULT_TENANT_ID, connect

_lock = Lock()

BUILTIN_ROLE_CODES = frozenset({"owner", "analyst", "trader", "risk_admin", "admin"})
DATA_SCOPES = frozenset({"all", "dept_and_children", "dept", "self", "custom"})
MENU_TYPES = frozenset({"directory", "menu", "button"})


def _now() -> str:
    return datetime.now(timezone.utc).replace(microsecond=0).isoformat().replace("+00:00", "Z")


def _new_id(prefix: str) -> str:
    return f"{prefix}-{uuid.uuid4().hex[:12]}"


def _role_row(conn, role_id: str, tenant_id: str) -> dict | None:
    row = conn.execute(
        """
        SELECT id, code, name, description, data_scope
        FROM sys_roles
        WHERE id = ? AND tenant_id = ? AND is_deleted = 0
        """,
        (role_id, tenant_id),
    ).fetchone()
    if not row:
        return None
    menu_ids = [
        r["menu_id"]
        for r in conn.execute(
            """
            SELECT menu_id FROM sys_role_menus
            WHERE role_id = ? AND is_deleted = 0
            """,
            (role_id,),
        ).fetchall()
    ]
    user_ids = [
        r["user_id"]
        for r in conn.execute(
            """
            SELECT user_id FROM sys_user_roles
            WHERE role_id = ? AND is_deleted = 0
            """,
            (role_id,),
        ).fetchall()
    ]
    permission_codes = [
        r["permission"]
        for r in conn.execute(
            """
            SELECT DISTINCT m.permission AS permission
            FROM sys_role_menus rm
            JOIN sys_menus m ON m.id = rm.menu_id
            WHERE rm.role_id = ? AND rm.is_deleted = 0
              AND m.is_deleted = 0 AND m.permission IS NOT NULL AND trim(m.permission) != ''
            ORDER BY m.permission
            """,
            (role_id,),
        ).fetchall()
    ]
    return {
        "id": row["id"],
        "code": row["code"],
        "name": row["name"],
        "description": row["description"] or "",
        "data_scope": row["data_scope"],
        "menu_ids": menu_ids,
        "user_ids": user_ids,
        "permission_codes": permission_codes,
        "builtin": row["code"] in BUILTIN_ROLE_CODES,
    }


def query_roles(q: str = "", data_scope: str = "", tenant_id: str = DEFAULT_TENANT_ID) -> list[dict]:
    needle = q.strip().lower()
    scope = data_scope.strip()
    with _lock:
        with connect() as conn:
            rows = conn.execute(
                """
                SELECT id FROM sys_roles
                WHERE tenant_id = ? AND is_deleted = 0
                ORDER BY code
                """,
                (tenant_id,),
            ).fetchall()
            out: list[dict] = []
            for r in rows:
                item = _role_row(conn, r["id"], tenant_id)
                if not item:
                    continue
                if scope and item["data_scope"] != scope:
                    continue
                if needle:
                    blob = " ".join(
                        [item["code"], item["name"], item["description"], item["data_scope"]]
                    ).lower()
                    if needle not in blob:
                        continue
                out.append(item)
            return out


def _sync_role_menus(conn, role_id: str, menu_ids: list[str], actor: str) -> None:
    now = _now()
    wanted = {mid for mid in menu_ids if mid}
    existing = {
        r["menu_id"]: r["is_deleted"]
        for r in conn.execute(
            "SELECT menu_id, is_deleted FROM sys_role_menus WHERE role_id = ?",
            (role_id,),
        ).fetchall()
    }
    for mid, deleted in existing.items():
        if mid in wanted and deleted:
            conn.execute(
                """
                UPDATE sys_role_menus
                SET is_deleted = 0, deleted_at = NULL, granted_at = ?, granted_by = ?
                WHERE role_id = ? AND menu_id = ?
                """,
                (now, actor, role_id, mid),
            )
        elif mid not in wanted and not deleted:
            conn.execute(
                """
                UPDATE sys_role_menus
                SET is_deleted = 1, deleted_at = ?
                WHERE role_id = ? AND menu_id = ?
                """,
                (now, role_id, mid),
            )
    for mid in wanted:
        if mid not in existing:
            conn.execute(
                """
                INSERT INTO sys_role_menus (role_id, menu_id, granted_at, granted_by, is_deleted, deleted_at)
                VALUES (?, ?, ?, ?, 0, NULL)
                """,
                (role_id, mid, now, actor),
            )


def upsert_role(payload: dict, tenant_id: str = DEFAULT_TENANT_ID, actor: str = "admin") -> dict:
    code = str(payload.get("code") or "").strip()
    name = str(payload.get("name") or "").strip()
    if not code or not name:
        raise ValueError("code and name are required")
    data_scope = str(payload.get("data_scope") or "self").strip()
    if data_scope not in DATA_SCOPES:
        raise ValueError("invalid data_scope")
    description = str(payload.get("description") or "").strip()
    menu_ids = [str(x) for x in (payload.get("menu_ids") or [])]
    role_id = str(payload.get("id") or "").strip()
    now = _now()

    with _lock:
        with connect() as conn:
            if role_id:
                row = conn.execute(
                    """
                    SELECT id, code FROM sys_roles
                    WHERE id = ? AND tenant_id = ? AND is_deleted = 0
                    """,
                    (role_id, tenant_id),
                ).fetchone()
                if not row:
                    raise ValueError("role not found")
                if row["code"] in BUILTIN_ROLE_CODES and code != row["code"]:
                    raise ValueError("builtin role code cannot change")
                clash = conn.execute(
                    """
                    SELECT id FROM sys_roles
                    WHERE tenant_id = ? AND code = ? AND is_deleted = 0 AND id != ?
                    """,
                    (tenant_id, code, role_id),
                ).fetchone()
                if clash:
                    raise ValueError("role code already exists")
                conn.execute(
                    """
                    UPDATE sys_roles
                    SET code = ?, name = ?, description = ?, data_scope = ?, updated_at = ?
                    WHERE id = ?
                    """,
                    (code, name, description, data_scope, now, role_id),
                )
            else:
                clash = conn.execute(
                    """
                    SELECT id FROM sys_roles
                    WHERE tenant_id = ? AND code = ? AND is_deleted = 0
                    """,
                    (tenant_id, code),
                ).fetchone()
                if clash:
                    raise ValueError("role code already exists")
                role_id = _new_id("role")
                conn.execute(
                    """
                    INSERT INTO sys_roles (
                      id, tenant_id, code, name, description, data_scope,
                      is_deleted, deleted_at, created_at, updated_at
                    ) VALUES (?, ?, ?, ?, ?, ?, 0, NULL, ?, ?)
                    """,
                    (role_id, tenant_id, code, name, description, data_scope, now, now),
                )
            # validate menus exist in tenant
            if menu_ids:
                placeholders = ",".join("?" for _ in menu_ids)
                found = {
                    r["id"]
                    for r in conn.execute(
                        f"""
                        SELECT id FROM sys_menus
                        WHERE tenant_id = ? AND is_deleted = 0 AND id IN ({placeholders})
                        """,
                        (tenant_id, *menu_ids),
                    ).fetchall()
                }
                missing = [mid for mid in menu_ids if mid not in found]
                if missing:
                    raise ValueError(f"unknown menu_ids: {', '.join(missing)}")
            _sync_role_menus(conn, role_id, menu_ids, actor)
            conn.commit()
            item = _role_row(conn, role_id, tenant_id)
            if not item:
                raise RuntimeError("role missing after upsert")
            return item


def delete_role(role_id: str, tenant_id: str = DEFAULT_TENANT_ID) -> str:
    now = _now()
    with _lock:
        with connect() as conn:
            row = conn.execute(
                """
                SELECT id, code FROM sys_roles
                WHERE id = ? AND tenant_id = ? AND is_deleted = 0
                """,
                (role_id, tenant_id),
            ).fetchone()
            if not row:
                return "missing"
            if row["code"] in BUILTIN_ROLE_CODES:
                return "protected"
            conn.execute(
                """
                UPDATE sys_roles
                SET is_deleted = 1, deleted_at = ?, updated_at = ?
                WHERE id = ?
                """,
                (now, now, role_id),
            )
            conn.execute(
                """
                UPDATE sys_role_menus
                SET is_deleted = 1, deleted_at = ?
                WHERE role_id = ? AND is_deleted = 0
                """,
                (now, role_id),
            )
            conn.execute(
                """
                UPDATE sys_user_roles
                SET is_deleted = 1, deleted_at = ?
                WHERE role_id = ? AND is_deleted = 0
                """,
                (now, role_id),
            )
            conn.commit()
            return "ok"


def _menu_dict(row) -> dict:
    return {
        "id": row["id"],
        "parent_id": row["parent_id"],
        "code": row["code"],
        "name": row["name"],
        "menu_type": row["menu_type"],
        "path": row["path"] or "",
        "component": row["component"] or "",
        "permission": row["permission"] or "",
        "icon": row["icon"] or "",
        "sort_order": int(row["sort_order"] or 0),
        "is_visible": bool(row["is_visible"]),
        "status": row["status"],
    }


def query_menus(q: str = "", tenant_id: str = DEFAULT_TENANT_ID) -> list[dict]:
    needle = q.strip().lower()
    with _lock:
        with connect() as conn:
            rows = conn.execute(
                """
                SELECT id, parent_id, code, name, menu_type, path, component, permission,
                       icon, sort_order, is_visible, status
                FROM sys_menus
                WHERE tenant_id = ? AND is_deleted = 0
                ORDER BY sort_order, code
                """,
                (tenant_id,),
            ).fetchall()
            out = [_menu_dict(r) for r in rows]
            if not needle:
                return out
            return [
                m
                for m in out
                if needle
                in " ".join(
                    [m["code"], m["name"], m["path"], m["permission"], m["menu_type"]]
                ).lower()
            ]


def upsert_menu(payload: dict, tenant_id: str = DEFAULT_TENANT_ID) -> dict:
    code = str(payload.get("code") or "").strip()
    name = str(payload.get("name") or "").strip()
    if not code or not name:
        raise ValueError("code and name are required")
    menu_type = str(payload.get("menu_type") or "menu").strip()
    if menu_type not in MENU_TYPES:
        raise ValueError("invalid menu_type")
    parent_id = payload.get("parent_id")
    parent_id = str(parent_id).strip() if parent_id else None
    path = str(payload.get("path") or "").strip()
    component = str(payload.get("component") or "").strip() or None
    permission = str(payload.get("permission") or "").strip() or None
    icon = str(payload.get("icon") or "").strip() or None
    sort_order = int(payload.get("sort_order") or 0)
    is_visible = 1 if payload.get("is_visible", True) else 0
    status = str(payload.get("status") or "active").strip()
    if status not in ("active", "disabled"):
        raise ValueError("invalid status")
    menu_id = str(payload.get("id") or "").strip()
    now = _now()

    with _lock:
        with connect() as conn:
            if parent_id:
                parent = conn.execute(
                    """
                    SELECT id FROM sys_menus
                    WHERE id = ? AND tenant_id = ? AND is_deleted = 0
                    """,
                    (parent_id, tenant_id),
                ).fetchone()
                if not parent:
                    raise ValueError("parent menu not found")
            if menu_id:
                row = conn.execute(
                    """
                    SELECT id FROM sys_menus
                    WHERE id = ? AND tenant_id = ? AND is_deleted = 0
                    """,
                    (menu_id, tenant_id),
                ).fetchone()
                if not row:
                    raise ValueError("menu not found")
                if parent_id == menu_id:
                    raise ValueError("menu cannot be its own parent")
                clash = conn.execute(
                    """
                    SELECT id FROM sys_menus
                    WHERE tenant_id = ? AND code = ? AND is_deleted = 0 AND id != ?
                    """,
                    (tenant_id, code, menu_id),
                ).fetchone()
                if clash:
                    raise ValueError("menu code already exists")
                conn.execute(
                    """
                    UPDATE sys_menus
                    SET parent_id = ?, code = ?, name = ?, menu_type = ?, path = ?,
                        component = ?, permission = ?, icon = ?, sort_order = ?,
                        is_visible = ?, status = ?, updated_at = ?
                    WHERE id = ?
                    """,
                    (
                        parent_id,
                        code,
                        name,
                        menu_type,
                        path or None,
                        component,
                        permission,
                        icon,
                        sort_order,
                        is_visible,
                        status,
                        now,
                        menu_id,
                    ),
                )
            else:
                clash = conn.execute(
                    """
                    SELECT id FROM sys_menus
                    WHERE tenant_id = ? AND code = ? AND is_deleted = 0
                    """,
                    (tenant_id, code),
                ).fetchone()
                if clash:
                    raise ValueError("menu code already exists")
                menu_id = _new_id("menu")
                conn.execute(
                    """
                    INSERT INTO sys_menus (
                      id, tenant_id, parent_id, code, name, menu_type, path, component,
                      permission, icon, sort_order, is_visible, status,
                      is_deleted, deleted_at, created_at, updated_at
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0, NULL, ?, ?)
                    """,
                    (
                        menu_id,
                        tenant_id,
                        parent_id,
                        code,
                        name,
                        menu_type,
                        path or None,
                        component,
                        permission,
                        icon,
                        sort_order,
                        is_visible,
                        status,
                        now,
                        now,
                    ),
                )
            conn.commit()
            row = conn.execute(
                """
                SELECT id, parent_id, code, name, menu_type, path, component, permission,
                       icon, sort_order, is_visible, status
                FROM sys_menus WHERE id = ?
                """,
                (menu_id,),
            ).fetchone()
            return _menu_dict(row)


def delete_menu(menu_id: str, tenant_id: str = DEFAULT_TENANT_ID) -> str:
    now = _now()
    with _lock:
        with connect() as conn:
            row = conn.execute(
                """
                SELECT id FROM sys_menus
                WHERE id = ? AND tenant_id = ? AND is_deleted = 0
                """,
                (menu_id, tenant_id),
            ).fetchone()
            if not row:
                return "missing"
            # soft-delete self + descendants (one level deep is enough for seed trees; walk BFS)
            queue = [menu_id]
            seen: set[str] = set()
            while queue:
                current = queue.pop(0)
                if current in seen:
                    continue
                seen.add(current)
                kids = conn.execute(
                    """
                    SELECT id FROM sys_menus
                    WHERE parent_id = ? AND tenant_id = ? AND is_deleted = 0
                    """,
                    (current, tenant_id),
                ).fetchall()
                queue.extend(r["id"] for r in kids)
            for mid in seen:
                conn.execute(
                    """
                    UPDATE sys_menus
                    SET is_deleted = 1, deleted_at = ?, updated_at = ?
                    WHERE id = ?
                    """,
                    (now, now, mid),
                )
                conn.execute(
                    """
                    UPDATE sys_role_menus
                    SET is_deleted = 1, deleted_at = ?
                    WHERE menu_id = ? AND is_deleted = 0
                    """,
                    (now, mid),
                )
            conn.commit()
            return "ok"


def query_permissions(q: str = "", module: str = "", tenant_id: str = DEFAULT_TENANT_ID) -> list[dict]:
    """Derived from sys_menus.permission — no separate sys_permissions table."""
    needle = q.strip().lower()
    module_filter = module.strip()
    with _lock:
        with connect() as conn:
            rows = conn.execute(
                """
                SELECT m.id, m.code, m.name, m.path, m.permission, m.status, m.parent_id,
                       p.name AS parent_name
                FROM sys_menus m
                LEFT JOIN sys_menus p ON p.id = m.parent_id AND p.is_deleted = 0
                WHERE m.tenant_id = ? AND m.is_deleted = 0
                  AND m.permission IS NOT NULL AND trim(m.permission) != ''
                ORDER BY m.permission
                """,
                (tenant_id,),
            ).fetchall()
            out: list[dict] = []
            for r in rows:
                code = r["permission"]
                mod = (r["parent_name"] or code.split(":")[0] if code else "system") or "system"
                item = {
                    "id": r["id"],
                    "code": code,
                    "name": r["name"],
                    "module": mod,
                    "menu_id": r["id"],
                    "menu_code": r["code"],
                    "menu_path": r["path"] or "",
                    "enabled": r["status"] == "active",
                    "description": f"挂在菜单 {r['code']}",
                }
                if module_filter and module_filter != "全部" and item["module"] != module_filter:
                    continue
                if needle:
                    blob = " ".join(
                        [item["code"], item["name"], item["module"], item["menu_path"]]
                    ).lower()
                    if needle not in blob:
                        continue
                out.append(item)
            return out


def update_permission(payload: dict, tenant_id: str = DEFAULT_TENANT_ID) -> dict:
    """Update permission string / enablement on the owning menu row."""
    menu_id = str(payload.get("id") or payload.get("menu_id") or "").strip()
    code = str(payload.get("code") or "").strip()
    name = str(payload.get("name") or "").strip()
    if not menu_id:
        raise ValueError("id (menu_id) is required")
    if not code:
        raise ValueError("code is required")
    enabled = payload.get("enabled", True)
    now = _now()
    with _lock:
        with connect() as conn:
            row = conn.execute(
                """
                SELECT id, name FROM sys_menus
                WHERE id = ? AND tenant_id = ? AND is_deleted = 0
                """,
                (menu_id, tenant_id),
            ).fetchone()
            if not row:
                raise ValueError("menu not found")
            conn.execute(
                """
                UPDATE sys_menus
                SET permission = ?, name = ?, status = ?, updated_at = ?
                WHERE id = ?
                """,
                (
                    code,
                    name or row["name"],
                    "active" if enabled else "disabled",
                    now,
                    menu_id,
                ),
            )
            conn.commit()
    items = query_permissions(tenant_id=tenant_id)
    for item in items:
        if item["id"] == menu_id:
            return item
    raise RuntimeError("permission missing after update")
