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

# Portal-visible aliases for root docs/*.md (not under a sidebar slug folder).
# key: (slug, stem) → filename under docs/
ROOT_DOC_ALIASES: dict[tuple[str, str], str] = {
    ("topics", "product-design"): "product-design.md",
    ("topics", "changelog"): "changelog.md",
    ("topics", "versioning"): "versioning.md",
}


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


_ACCESS_VALUES = frozenset({"all", "lite", "pro", "ultra"})


def _parse_frontmatter(text: str) -> tuple[dict[str, str], str]:
    """Parse optional YAML-like frontmatter (`---` … `---`). Returns (meta, body)."""
    if not text.startswith("---"):
        # Allow BOM / leading blank lines
        stripped = text.lstrip("\ufeff")
        if not stripped.startswith("---"):
            return {}, text
        text = stripped
    lines = text.splitlines(keepends=True)
    if not lines or lines[0].strip() != "---":
        return {}, text
    meta: dict[str, str] = {}
    i = 1
    while i < len(lines):
        raw = lines[i]
        if raw.strip() == "---":
            body = "".join(lines[i + 1 :])
            if body.startswith("\n"):
                body = body[1:]
            return meta, body
        line = raw.strip()
        if line and not line.startswith("#") and ":" in line:
            key, _, val = line.partition(":")
            meta[key.strip().lower()] = val.strip().strip("\"'")
        i += 1
    return {}, text


def _access_from_md(text: str) -> str:
    meta, _ = _parse_frontmatter(text)
    raw = (meta.get("access") or "").strip().lower()
    if raw in _ACCESS_VALUES:
        return raw
    return "all"


def _title_from_md(text: str, fallback: str) -> str:
    _, body = _parse_frontmatter(text)
    for line in body.splitlines():
        s = line.strip()
        if s.startswith("# "):
            return s[2:].strip() or fallback
    return fallback


def list_dir_counts() -> list[dict]:
    root = docs_root()
    out: list[dict] = []
    for slug in DOC_SLUGS:
        d = root / slug
        names: set[str] = set()
        if d.is_dir():
            for p in d.iterdir():
                if p.is_file() and p.suffix == ".md":
                    names.add(p.stem)
        for (alias_slug, stem), filename in ROOT_DOC_ALIASES.items():
            if alias_slug == slug and (root / filename).is_file():
                names.add(stem)
        out.append({"slug": slug, "count": len(names)})
    return out


def list_files(slug: str) -> Optional[dict]:
    if not is_allowed_slug(slug):
        return None
    d = docs_root() / slug
    files: list[dict] = []
    seen: set[str] = set()
    if d.is_dir():
        for p in sorted(d.iterdir(), key=lambda x: x.name.lower()):
            if not p.is_file() or p.suffix != ".md":
                continue
            try:
                text = p.read_text(encoding="utf-8")
            except OSError:
                text = ""
            name = p.stem
            seen.add(name)
            files.append(
                {
                    "name": name,
                    "file": p.name,
                    "title": _title_from_md(text, name),
                    "access": _access_from_md(text),
                }
            )
    root = docs_root()
    for (alias_slug, stem), filename in ROOT_DOC_ALIASES.items():
        if alias_slug != slug or stem in seen:
            continue
        path = root / filename
        if not path.is_file():
            continue
        try:
            text = path.read_text(encoding="utf-8")
        except OSError:
            text = ""
        files.append(
            {
                "name": stem,
                "file": filename,
                "title": _title_from_md(text, stem),
                "access": _access_from_md(text),
            }
        )
    files.sort(key=lambda row: str(row["name"]).lower())
    return {"ok": True, "slug": slug, "files": files, "count": len(files)}


def read_file(slug: str, name: str) -> Optional[dict]:
    if not is_allowed_slug(slug):
        return None
    stem = normalize_doc_name(name)
    if not stem:
        return None
    root = docs_root().resolve()
    alias = ROOT_DOC_ALIASES.get((slug, stem))
    if alias:
        path = (root / alias).resolve()
        try:
            path.relative_to(root)
        except ValueError:
            return None
    else:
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
        "access": _access_from_md(content),
        "content": content,
    }
