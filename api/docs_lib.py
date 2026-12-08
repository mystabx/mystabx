"""Read-only knowledge docs helpers for /api/docs* (portal)."""

from __future__ import annotations

import re
from pathlib import Path
from typing import Optional

# Sidebar Browse + Learn (excludes later shells like community).
DOC_SLUGS: tuple[str, ...] = (
    "brokers",
    "marketdata",
    "trading",
    "risk",
    "backtest",
    "guides",
    "examples",
    "commands",
    "config",
    "api",
    "topics",
    "learn",
    "playbook",
)

_SLUG_RE = re.compile(r"^[a-z][a-z0-9-]*$")
_FILE_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]*$")


def docs_root() -> Path:
    env = __import__("os").environ.get("MYSTABX_ROOT", "").strip()
    if env:
        return Path(env).resolve() / "docs"
    # api/docs_lib.py → repo root
    return Path(__file__).resolve().parent.parent / "docs"


def is_allowed_slug(slug: str) -> bool:
    return bool(slug) and _SLUG_RE.match(slug) is not None and slug in DOC_SLUGS


def normalize_doc_name(name: str) -> Optional[str]:
    raw = (name or "").strip()
    if not raw:
        return None
    if raw.endswith(".md"):
        raw = raw[:-3]
    if not _FILE_RE.match(raw):
        return None
    if ".." in raw or "/" in raw or "\\" in raw:
        return None
    return raw


def _title_from_md(text: str, fallback: str) -> str:
    for line in text.splitlines():
        s = line.strip()
        if s.startswith("# "):
            return s[2:].strip() or fallback
    return fallback


def list_dir_counts() -> list[dict]:
    root = docs_root()
    out: list[dict] = []
    for slug in DOC_SLUGS:
        d = root / slug
        count = 0
        if d.is_dir():
            count = sum(1 for p in d.iterdir() if p.is_file() and p.suffix == ".md")
        out.append({"slug": slug, "count": count})
    return out


def list_files(slug: str) -> Optional[dict]:
    if not is_allowed_slug(slug):
        return None
    d = docs_root() / slug
    if not d.is_dir():
        return {"ok": True, "slug": slug, "files": [], "count": 0}
    files: list[dict] = []
    for p in sorted(d.iterdir(), key=lambda x: x.name.lower()):
        if not p.is_file() or p.suffix != ".md":
            continue
        try:
            text = p.read_text(encoding="utf-8")
        except OSError:
            text = ""
        name = p.stem
        files.append(
            {
                "name": name,
                "file": p.name,
                "title": _title_from_md(text, name),
            }
        )
    return {"ok": True, "slug": slug, "files": files, "count": len(files)}


def read_file(slug: str, name: str) -> Optional[dict]:
    if not is_allowed_slug(slug):
        return None
    stem = normalize_doc_name(name)
    if not stem:
        return None
    root = docs_root().resolve()
    path = (root / slug / f"{stem}.md").resolve()
    try:
        path.relative_to(root / slug)
    except ValueError:
        return None
    if not path.is_file():
        return None
    try:
        content = path.read_text(encoding="utf-8")
    except OSError:
        return None
    return {
        "ok": True,
        "slug": slug,
        "name": stem,
        "file": path.name,
        "title": _title_from_md(content, stem),
        "content": content,
    }
