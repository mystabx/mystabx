"""SQLite access to data/platform/platform.db (sys_* RBAC authority)."""

from __future__ import annotations

import os
import sqlite3
from pathlib import Path

DEFAULT_TENANT_ID = "tenant-local"

_REPO_ROOT = Path(__file__).resolve().parents[1]
_DEFAULT_DB = _REPO_ROOT / "data" / "platform" / "platform.db"
_SCHEMA_SQL = _REPO_ROOT / "schemas" / "sql" / "platform_v1.sqlite.sql"

_ensured = False


def platform_db_path() -> Path:
    override = os.environ.get("MYSTABX_PLATFORM_DB", "").strip()
    if override:
        return Path(override).expanduser().resolve()
    return _DEFAULT_DB


def ensure_platform_db() -> Path:
    """Create platform.db from DDL seed when the file is missing."""
    global _ensured
    path = platform_db_path()
    if path.exists():
        _ensured = True
        return path
    path.parent.mkdir(parents=True, exist_ok=True)
    if not _SCHEMA_SQL.is_file():
        raise FileNotFoundError(f"schema DDL missing: {_SCHEMA_SQL}")
    sql = _SCHEMA_SQL.read_text(encoding="utf-8")
    with sqlite3.connect(path) as conn:
        conn.executescript(sql)
        conn.commit()
    _ensured = True
    return path


def connect() -> sqlite3.Connection:
    path = ensure_platform_db() if not _ensured else platform_db_path()
    if not path.exists():
        path = ensure_platform_db()
    conn = sqlite3.connect(path, check_same_thread=False)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON")
    return conn
