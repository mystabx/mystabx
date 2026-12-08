#!/usr/bin/env bash
# Resumable Stabx → mystabx history migration wrapper.
# Dry-run by default. Real run:
#   ./tools/migrate_stabx_history.sh --execute --i-understand-rm
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${SRC:-/Users/x/Documents/Stabx/v-c++/mystabx/data}"
DST="${DST:-$ROOT/data}"
PY="${PYTHON:-python3}"

exec "$PY" "$ROOT/tools/migrate_stabx_history.py" --src "$SRC" --dst "$DST" "$@"
