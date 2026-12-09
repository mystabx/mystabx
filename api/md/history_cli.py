#!/usr/bin/env python3
"""CLI for Vite middleware / smoke tests: print history_payload JSON on stdout.

Usage:
  PYTHONPATH=api python3 -m md.history_cli symbol=RB2701 period=1m from=2026-11-01 limit=500
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

# Allow `python3 api/md/history_cli.py` without PYTHONPATH.
_API = Path(__file__).resolve().parents[1]
if str(_API) not in sys.path:
    sys.path.insert(0, str(_API))

from md.history import history_payload  # noqa: E402


def main(argv: list[str]) -> int:
    params: dict[str, str] = {}
    for a in argv:
        if "=" in a:
            k, v = a.split("=", 1)
            params[k.strip()] = v.strip()
    body = history_payload(
        params.get("symbol", ""),
        params.get("period", "1m"),
        params.get("from"),
        params.get("to"),
        params.get("limit"),
        kind=params.get("kind"),
        exchange=params.get("exchange"),
    )
    sys.stdout.write(json.dumps(body, ensure_ascii=False, separators=(",", ":")))
    sys.stdout.write("\n")
    return 0 if body.get("ok") else 1


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
