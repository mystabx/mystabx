#!/usr/bin/env python3
"""Regenerate ui/src/data/docs-catalog.generated.ts from docs/<slug>/*.md."""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "api"))

from docs_lib import (  # noqa: E402
    DOC_SLUGS,
    ROOT_DOC_ALIASES,
    _access_from_md,
    _title_from_md,
    docs_root,
    list_dir_counts,
)

OUT = ROOT / "ui" / "src" / "data" / "docs-catalog.generated.ts"


def main() -> int:
    root = docs_root()
    articles: dict[str, dict[str, dict]] = {}
    for slug in DOC_SLUGS:
        bucket: dict[str, dict] = {}
        d = root / slug
        seen: set[str] = set()
        if d.is_dir():
            for p in sorted(d.iterdir(), key=lambda x: x.name.lower()):
                if not p.is_file() or p.suffix != ".md":
                    continue
                text = p.read_text(encoding="utf-8")
                stem = p.stem
                seen.add(stem)
                bucket[stem] = {
                    "name": stem,
                    "file": p.name,
                    "title": _title_from_md(text, stem),
                    "access": _access_from_md(text),
                    "content": text,
                }
        for (alias_slug, stem), filename in ROOT_DOC_ALIASES.items():
            if alias_slug != slug or stem in seen:
                continue
            path = root / filename
            if not path.is_file():
                continue
            text = path.read_text(encoding="utf-8")
            bucket[stem] = {
                "name": stem,
                "file": filename,
                "title": _title_from_md(text, stem),
                "access": _access_from_md(text),
                "content": text,
            }
        articles[slug] = bucket

    counts = list_dir_counts()
    counts_json = json.dumps(counts, ensure_ascii=False, indent=2)
    articles_json = json.dumps(articles, ensure_ascii=False, indent=2)

    out = f"""/** Auto-generated from docs/<slug>/*.md — do not edit by hand. */
export type GeneratedDocFile = {{
  name: string;
  file: string;
  title: string;
  /** Open scope: all | lite | pro | ultra */
  access: string;
  content: string;
}};

export const DOCS_DIR_COUNTS: {{ slug: string; count: number }}[] = {counts_json};

export const DOCS_ARTICLES: Record<string, Record<string, GeneratedDocFile>> = 
{articles_json};
"""
    OUT.write_text(out, encoding="utf-8")
    print(f"wrote {OUT.relative_to(ROOT)} ({sum(len(v) for v in articles.values())} articles)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
