#!/usr/bin/env bash
# mystabx local stack launcher (architecture §4.2 Phase 1 topology)
# Starts: platform C++ (ctp-gateway + runtime/engine), research FastAPI, ui Vite.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

RUN_DIR="${ROOT}/.run"
# Asia/Shanghai calendar day so local late-night runs stay on one dated folder.
LOG_DATE="$(TZ=Asia/Shanghai date +%Y-%m-%d)"
LOG_DIR="${RUN_DIR}/logs/${LOG_DATE}"
mkdir -p "$LOG_DIR"

RESEARCH_HOST="127.0.0.1"
RESEARCH_PORT="8000"
UI_HOST="127.0.0.1"
UI_PORT="5173"
MONITOR_BIND="127.0.0.1:8787"

RUNTIME_BIN="${ROOT}/build/runtime/mystabx-runtime"
GATEWAY_BIN="${ROOT}/build/ctp-gateway/mystabx-ctp-gateway"

PIDS=()
CHILD_NAMES=()
CLEANED=0

blue_link() {
  local url="$1"
  # OSC 8 hyperlink + ANSI blue (clickable in supporting terminals)
  printf '\033]8;;%s\033\\\033[34m%s\033[0m\033]8;;\033\\\n' "$url" "$url"
}

log()  { printf '[mystabx] %s\n' "$*"; }
ok()   { printf '[mystabx] \033[32mOK\033[0m  %s\n' "$*"; }
warn() { printf '[mystabx] \033[33mWARN\033[0m %s\n' "$*" >&2; }
die()  { printf '[mystabx] \033[31mERROR\033[0m %s\n' "$*" >&2; exit 1; }

port_in_use() {
  local host="$1" port="$2"
  if command -v lsof >/dev/null 2>&1; then
    # Any LISTEN on the port counts as in-use (host filter is advisory).
    if lsof -nP -iTCP:"${port}" -sTCP:LISTEN >/dev/null 2>&1; then
      return 0
    fi
    return 1
  fi
  if command -v nc >/dev/null 2>&1; then
    nc -z "$host" "$port" >/dev/null 2>&1 && return 0
    return 1
  fi
  return 1
}

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "missing command: $1"
}

cleanup() {
  if [[ "$CLEANED" -eq 1 ]]; then
    return
  fi
  CLEANED=1
  log "shutting down..."
  local i
  for ((i = ${#PIDS[@]} - 1; i >= 0; i--)); do
    local pid="${PIDS[$i]}"
    local name="${CHILD_NAMES[$i]:-pid}"
    if kill -0 "$pid" >/dev/null 2>&1; then
      log "stop ${name} (pid ${pid})"
      kill "$pid" >/dev/null 2>&1 || true
    fi
  done
  for ((i = ${#PIDS[@]} - 1; i >= 0; i--)); do
    local pid="${PIDS[$i]}"
    wait "$pid" >/dev/null 2>&1 || true
  done
  ok "all tracked children stopped"
}

track() {
  local name="$1" pid="$2"
  PIDS+=("$pid")
  CHILD_NAMES+=("$name")
}

ensure_platform_build() {
  require_cmd cmake
  if [[ ! -x "$RUNTIME_BIN" || ! -x "$GATEWAY_BIN" ]]; then
    log "C++ binaries missing — configuring/building platform (cmake)..."
    # Reconfigure even when a cache exists so a renamed target (ctp-gateway) is picked up.
    cmake -S "${ROOT}/platform" -B "${ROOT}/build" -DCMAKE_BUILD_TYPE=RelWithDebInfo \
      || die "cmake configure failed (platform/ → build/)"
    cmake --build "${ROOT}/build" --target mystabx-runtime mystabx-ctp-gateway -j \
      || die "cmake build failed (targets: mystabx-runtime, mystabx-ctp-gateway)"
  fi
  [[ -x "$RUNTIME_BIN" ]] || die "runtime binary not found: ${RUNTIME_BIN}"
  [[ -x "$GATEWAY_BIN" ]] || die "ctp-gateway binary not found: ${GATEWAY_BIN}"
  ok "C++ binaries ready (engine linked into mystabx-runtime)"
}

start_cpp_layer() {
  # Scaffold binaries currently smoke-start then exit (Monitor socket TBD).
  # We still launch them first so the stack matches architecture §4.2.
  local gw_log="${LOG_DIR}/ctp-gateway.log"
  local rt_log="${LOG_DIR}/runtime.log"

  log "starting C++ ctp-gateway → ${gw_log}"
  if ! "$GATEWAY_BIN" >"$gw_log" 2>&1; then
    die "mystabx-ctp-gateway failed — see ${gw_log}"
  fi
  ok "C++ ctp-gateway (mystabx-ctp-gateway mock) started (skeleton exited cleanly; intended Monitor peer)"

  log "starting C++ runtime/engine → ${rt_log}"
  if ! "$RUNTIME_BIN" >"$rt_log" 2>&1; then
    die "mystabx-runtime failed — see ${rt_log}"
  fi
  ok "C++ runtime/engine (mystabx-runtime) started (skeleton; Monitor bind ${MONITOR_BIND} when sockets land)"
}

start_research_api() {
  require_cmd uv
  if port_in_use "$RESEARCH_HOST" "$RESEARCH_PORT"; then
    die "research API port ${RESEARCH_HOST}:${RESEARCH_PORT} already in use"
  fi
  local log_file="${LOG_DIR}/research-api.log"
  log "starting Python research API (FastAPI/uvicorn ${RESEARCH_HOST}:${RESEARCH_PORT}) → ${log_file}"
  (
    cd "$ROOT"
    # Prefer project console script; falls back via uv env.
    uv run mystabx-research-api
  ) >"$log_file" 2>&1 &
  local pid=$!
  track "research-api" "$pid"

  # Wait briefly for listen / early crash
  local i
  for i in 1 2 3 4 5 6 7 8 9 10; do
    if ! kill -0 "$pid" >/dev/null 2>&1; then
      die "research API exited early — see ${log_file}"
    fi
    if port_in_use "$RESEARCH_HOST" "$RESEARCH_PORT"; then
      ok "Python research API listening on http://${RESEARCH_HOST}:${RESEARCH_PORT}/ (pid ${pid})"
      return
    fi
    sleep 0.3
  done
  if ! kill -0 "$pid" >/dev/null 2>&1; then
    die "research API exited early — see ${log_file}"
  fi
  warn "research API still starting; check ${log_file}"
}

start_ui() {
  require_cmd npm
  require_cmd node
  if [[ ! -d "${ROOT}/ui/node_modules" ]]; then
    die "ui/node_modules missing — run: (cd ui && npm install)"
  fi
  if port_in_use "$UI_HOST" "$UI_PORT"; then
    die "frontend port ${UI_HOST}:${UI_PORT} already in use"
  fi
  local log_file="${LOG_DIR}/ui-vite.log"
  log "starting frontend (Vite ${UI_HOST}:${UI_PORT}) → ${log_file}"
  (
    cd "${ROOT}/ui"
    npm run dev -- --host "$UI_HOST" --port "$UI_PORT" --strictPort
  ) >"$log_file" 2>&1 &
  local pid=$!
  track "ui-vite" "$pid"

  local i
  for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
    if ! kill -0 "$pid" >/dev/null 2>&1; then
      die "frontend Vite exited early — see ${log_file}"
    fi
    if port_in_use "$UI_HOST" "$UI_PORT"; then
      ok "frontend Vite listening on http://${UI_HOST}:${UI_PORT}/ (pid ${pid})"
      return
    fi
    sleep 0.3
  done
  if ! kill -0 "$pid" >/dev/null 2>&1; then
    die "frontend Vite exited early — see ${log_file}"
  fi
  warn "frontend still starting; check ${log_file}"
}

main() {
  trap cleanup INT TERM EXIT

  log "root: ${ROOT}"
  log "logs: ${LOG_DIR}"

  ensure_platform_build
  start_cpp_layer
  start_research_api
  start_ui

  local ui_url="http://${UI_HOST}:${UI_PORT}/"
  echo
  log "stack ready — frontend:"
  blue_link "$ui_url"
  log "research API: http://${RESEARCH_HOST}:${RESEARCH_PORT}/"
  log "Monitor (architecture): http://${MONITOR_BIND}/  (skeleton: not listening yet)"
  log "Ctrl+C stops tracked long-running layers (research + ui)"
  echo

  # Wait on long-running children only
  local pid
  for pid in "${PIDS[@]}"; do
    wait "$pid" || true
  done
}

main "$@"
