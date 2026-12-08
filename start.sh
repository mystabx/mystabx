#!/usr/bin/env bash
# mystabx local stack launcher (docs/architecture.md §3 — Vue + C++ API)
# Default: api (mystabx-server) then ui (Vite). Gateway is optional (--with-gateway).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

RUN_DIR="${ROOT}/.run"
# Asia/Shanghai calendar day so local late-night runs stay on one dated folder.
LOG_DATE="$(TZ=Asia/Shanghai date +%Y-%m-%d)"
LOG_DIR="${RUN_DIR}/logs/${LOG_DATE}"
PID_DIR="${RUN_DIR}/pids"

API_HOST="127.0.0.1"
API_PORT="8080"
UI_HOST="127.0.0.1"
UI_PORT="5173"

# Preferred locations once api/CMake targets land; fall back to common build layouts.
SERVER_BIN_CANDIDATES=(
  "${ROOT}/build/api/mystabx-server"
  "${ROOT}/build/mystabx-server"
  "${ROOT}/build/bin/mystabx-server"
)
GATEWAY_BIN_CANDIDATES=(
  "${ROOT}/build/gateway/mystabx-gateway"
  "${ROOT}/build/mystabx-gateway"
  "${ROOT}/build/bin/mystabx-gateway"
)

WITH_GATEWAY=0
CMD="start"
PIDS=()
CHILD_NAMES=()
CLEANED=0
EXIT_CODE=0

blue_link() {
  local url="$1"
  printf '\033]8;;%s\033\\\033[34m%s\033[0m\033]8;;\033\\\n' "$url" "$url"
}

log()  { printf '[mystabx] %s\n' "$*"; }
ok()   { printf '[mystabx] \033[32mOK\033[0m  %s\n' "$*"; }
warn() { printf '[mystabx] \033[33mWARN\033[0m %s\n' "$*" >&2; }
die()  {
  printf '[mystabx] \033[31mERROR\033[0m %s\n' "$*" >&2
  EXIT_CODE=1
  exit 1
}

usage() {
  cat <<'EOF'
Usage: ./start.sh [command] [options]

Commands:
  start          Check deps and start the local stack (default)
  stop           Stop processes tracked under .run/pids/
  status         Show pid files, ports, and binary readiness
  check          Dependency / scaffold readiness only (no start)
  help           Show this help

Options (start):
  --with-gateway   Also launch mystabx-gateway when an executable exists
  --api-port N     API listen port (default 8080)
  --ui-port N      Vite port (default 5173)

Stack (architecture v0.6.x):
  1. api/  → mystabx-server   REST/WS   http://127.0.0.1:8080/
  2. ui/   → Vite dev server            http://127.0.0.1:5173/
  3. gateway/ → mystabx-gateway         optional (--with-gateway)

Stop:
  Ctrl+C in the start terminal, or: ./start.sh stop
EOF
}

port_in_use() {
  local _host="$1" port="$2"
  if command -v lsof >/dev/null 2>&1; then
    lsof -nP -iTCP:"${port}" -sTCP:LISTEN >/dev/null 2>&1 && return 0
    return 1
  fi
  if command -v nc >/dev/null 2>&1; then
    nc -z "$_host" "$port" >/dev/null 2>&1 && return 0
    return 1
  fi
  return 1
}

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "missing command: $1"
}

find_bin() {
  local candidate
  for candidate in "$@"; do
    if [[ -x "$candidate" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

ensure_dirs() {
  mkdir -p "$LOG_DIR" "$PID_DIR"
}

write_pid() {
  local name="$1" pid="$2"
  printf '%s\n' "$pid" >"${PID_DIR}/${name}.pid"
}

clear_pid() {
  local name="$1"
  rm -f "${PID_DIR}/${name}.pid"
}

read_pid() {
  local name="$1" file="${PID_DIR}/${name}.pid"
  [[ -f "$file" ]] || return 1
  local pid
  pid="$(tr -d '[:space:]' <"$file")"
  [[ -n "$pid" ]] || return 1
  printf '%s\n' "$pid"
}

pid_alive() {
  local pid="$1"
  kill -0 "$pid" >/dev/null 2>&1
}

track() {
  local name="$1" pid="$2"
  PIDS+=("$pid")
  CHILD_NAMES+=("$name")
  write_pid "$name" "$pid"
}

cleanup() {
  # EXIT trap replaces the shell's exit status with the trap's last status
  # unless we exit explicitly — preserve die()/failure via EXIT_CODE.
  local ec="$EXIT_CODE"
  if [[ "$ec" -eq 0 ]]; then
    ec=$?
  fi
  if [[ "$CLEANED" -eq 1 ]]; then
    exit "$ec"
  fi
  CLEANED=1
  if [[ ${#PIDS[@]} -gt 0 ]]; then
    log "shutting down..."
    local i
    for ((i = ${#PIDS[@]} - 1; i >= 0; i--)); do
      local pid="${PIDS[$i]}"
      local name="${CHILD_NAMES[$i]:-pid}"
      if pid_alive "$pid"; then
        log "stop ${name} (pid ${pid})"
        kill "$pid" >/dev/null 2>&1 || true
      fi
      clear_pid "$name"
    done
    for ((i = ${#PIDS[@]} - 1; i >= 0; i--)); do
      wait "${PIDS[$i]}" >/dev/null 2>&1 || true
    done
    ok "all tracked children stopped"
  fi
  exit "$ec"
}

cmd_stop() {
  ensure_dirs
  local stopped=0
  local name file pid
  shopt -s nullglob
  for file in "${PID_DIR}"/*.pid; do
    name="$(basename "$file" .pid)"
    pid="$(tr -d '[:space:]' <"$file" || true)"
    if [[ -n "${pid:-}" ]] && pid_alive "$pid"; then
      log "stop ${name} (pid ${pid})"
      kill "$pid" >/dev/null 2>&1 || true
      # Give graceful exit a moment, then force if needed.
      sleep 0.2
      if pid_alive "$pid"; then
        kill -9 "$pid" >/dev/null 2>&1 || true
      fi
      stopped=1
    else
      warn "${name}: stale pid file (${pid:-empty})"
    fi
    rm -f "$file"
  done
  shopt -u nullglob
  if [[ "$stopped" -eq 0 ]]; then
    log "nothing to stop (no live pids under ${PID_DIR})"
  else
    ok "stop complete"
  fi
}

print_port_line() {
  local label="$1" host="$2" port="$3"
  if port_in_use "$host" "$port"; then
    printf '  %-12s %s:%s  LISTEN\n' "$label" "$host" "$port"
  else
    printf '  %-12s %s:%s  idle\n' "$label" "$host" "$port"
  fi
}

cmd_status() {
  ensure_dirs
  log "root: ${ROOT}"
  log "logs: ${LOG_DIR}"
  echo
  log "binaries:"
  local server gateway
  if server="$(find_bin "${SERVER_BIN_CANDIDATES[@]}")"; then
    printf '  mystabx-server   %s\n' "$server"
  else
    printf '  mystabx-server   (missing — api/ still scaffold)\n'
  fi
  if gateway="$(find_bin "${GATEWAY_BIN_CANDIDATES[@]}")"; then
    printf '  mystabx-gateway  %s\n' "$gateway"
  else
    printf '  mystabx-gateway  (missing — optional; INTERFACE lib only today)\n'
  fi
  echo
  log "ports:"
  print_port_line "api" "$API_HOST" "$API_PORT"
  print_port_line "ui" "$UI_HOST" "$UI_PORT"
  echo
  log "pid files:"
  local any=0 name file pid
  shopt -s nullglob
  for file in "${PID_DIR}"/*.pid; do
    any=1
    name="$(basename "$file" .pid)"
    pid="$(tr -d '[:space:]' <"$file" || true)"
    if [[ -n "${pid:-}" ]] && pid_alive "$pid"; then
      printf '  %s  pid %s  alive\n' "$name" "$pid"
    else
      printf '  %s  pid %s  stale\n' "$name" "${pid:-?}"
    fi
  done
  shopt -u nullglob
  if [[ "$any" -eq 0 ]]; then
    printf '  (none)\n'
  fi
}

check_deps() {
  local mode="${1:-soft}" # soft = warn; hard = die on missing for start
  local ok_all=1

  if ! command -v cmake >/dev/null 2>&1; then
    warn "cmake not found (needed to build C++ api/gateway)"
    ok_all=0
  else
    ok "cmake: $(command -v cmake)"
  fi

  if ! command -v node >/dev/null 2>&1; then
    warn "node not found (needed for ui Vite)"
    ok_all=0
  else
    ok "node: $(node -v 2>/dev/null || true)"
  fi

  if ! command -v npm >/dev/null 2>&1; then
    warn "npm not found (needed for ui Vite)"
    ok_all=0
  else
    ok "npm: $(npm -v 2>/dev/null || true)"
  fi

  if [[ ! -f "${ROOT}/ui/package.json" ]]; then
    warn "ui/package.json missing"
    ok_all=0
  elif [[ ! -d "${ROOT}/ui/node_modules" ]]; then
    warn "ui/node_modules missing — when UI deps land: (cd ui && npm install)"
    ok_all=0
  else
    ok "ui/node_modules present"
  fi

  local server
  if server="$(find_bin "${SERVER_BIN_CANDIDATES[@]}")"; then
    ok "mystabx-server: ${server}"
  else
    warn "mystabx-server binary not built yet (api/ is scaffold; expected under build/)"
    ok_all=0
  fi

  if [[ "$WITH_GATEWAY" -eq 1 ]]; then
    local gateway
    if gateway="$(find_bin "${GATEWAY_BIN_CANDIDATES[@]}")"; then
      ok "mystabx-gateway: ${gateway}"
    else
      warn "mystabx-gateway executable not found (gateway/ is INTERFACE library until an executable target lands)"
      ok_all=0
    fi
  fi

  if [[ "$mode" == "hard" && "$ok_all" -ne 1 ]]; then
    echo
    die "stack not ready — scaffold placeholders only. Implement api (mystabx-server) and ui deps, then re-run. Use: ./start.sh check"
  fi

  return 0
}

cmd_check() {
  log "dependency / scaffold check (no processes started)"
  check_deps soft
  echo
  log "URLs (when running):"
  printf '  UI   '
  blue_link "http://${UI_HOST}:${UI_PORT}/"
  printf '  API  '
  blue_link "http://${API_HOST}:${API_PORT}/"
  printf '  health (planned): http://%s:%s/api/health\n' "$API_HOST" "$API_PORT"
  if [[ "$WITH_GATEWAY" -eq 1 ]]; then
    log "gateway: requested (--with-gateway); starts only if executable exists"
  else
    log "gateway: skipped (pass --with-gateway to include)"
  fi
}

wait_for_port() {
  local name="$1" host="$2" port="$3" pid="$4" log_file="$5" attempts="${6:-20}"
  local i
  for ((i = 1; i <= attempts; i++)); do
    if ! pid_alive "$pid"; then
      die "${name} exited early — see ${log_file}"
    fi
    if port_in_use "$host" "$port"; then
      ok "${name} listening on http://${host}:${port}/ (pid ${pid})"
      return 0
    fi
    sleep 0.3
  done
  if ! pid_alive "$pid"; then
    die "${name} exited early — see ${log_file}"
  fi
  warn "${name} still starting; check ${log_file}"
}

start_api() {
  local server
  server="$(find_bin "${SERVER_BIN_CANDIDATES[@]}")" \
    || die "mystabx-server not found under build/ — api/ still scaffold"

  if port_in_use "$API_HOST" "$API_PORT"; then
    die "API port ${API_HOST}:${API_PORT} already in use"
  fi

  local log_file="${LOG_DIR}/api-server.log"
  log "starting api (mystabx-server ${API_HOST}:${API_PORT}) → ${log_file}"
  (
    # Prefer env knobs when the binary supports them; ignore if not.
    export MYSTABX_API_HOST="$API_HOST"
    export MYSTABX_API_PORT="$API_PORT"
    "$server" --host "$API_HOST" --port "$API_PORT"
  ) >"$log_file" 2>&1 &
  local pid=$!
  track "api-server" "$pid"
  wait_for_port "api" "$API_HOST" "$API_PORT" "$pid" "$log_file" 25
}

start_gateway() {
  local gateway
  if ! gateway="$(find_bin "${GATEWAY_BIN_CANDIDATES[@]}")"; then
    die "mystabx-gateway executable missing (pass without --with-gateway until an executable target exists)"
  fi
  local log_file="${LOG_DIR}/gateway.log"
  log "starting gateway (mystabx-gateway) → ${log_file}"
  (
    "$gateway"
  ) >"$log_file" 2>&1 &
  local pid=$!
  track "gateway" "$pid"
  sleep 0.3
  if ! pid_alive "$pid"; then
    # Historical mock binaries often smoke-start then exit; treat clean exit as OK.
    ok "gateway started (process exited; see ${log_file} if unexpected)"
    clear_pid "gateway"
    # Remove from tracked long-running wait list by leaving CLEANED path alone —
    # drop last track entry if it matches this short-lived pid.
    local last=$(( ${#PIDS[@]} - 1 ))
    if [[ "$last" -ge 0 && "${PIDS[$last]}" == "$pid" ]]; then
      unset "PIDS[$last]"
      unset "CHILD_NAMES[$last]"
      # Compact arrays (bash 3.2 / macOS)
      PIDS=("${PIDS[@]+"${PIDS[@]}"}")
      CHILD_NAMES=("${CHILD_NAMES[@]+"${CHILD_NAMES[@]}"}")
    fi
    return 0
  fi
  ok "gateway running (pid ${pid})"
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
  log "starting ui (Vite ${UI_HOST}:${UI_PORT}) → ${log_file}"
  (
    cd "${ROOT}/ui"
    npm run dev -- --host "$UI_HOST" --port "$UI_PORT" --strictPort
  ) >"$log_file" 2>&1 &
  local pid=$!
  track "ui-vite" "$pid"
  wait_for_port "ui" "$UI_HOST" "$UI_PORT" "$pid" "$log_file" 30
}

cmd_start() {
  ensure_dirs
  trap cleanup INT TERM EXIT

  log "root: ${ROOT}"
  log "logs: ${LOG_DIR}"
  check_deps hard

  # Order: optional gateway → api → ui (api before ui so Vite proxy target exists)
  if [[ "$WITH_GATEWAY" -eq 1 ]]; then
    start_gateway
  else
    log "gateway skipped (use --with-gateway to include)"
  fi
  start_api
  start_ui

  echo
  log "stack ready"
  printf '  UI   '
  blue_link "http://${UI_HOST}:${UI_PORT}/"
  printf '  API  '
  blue_link "http://${API_HOST}:${API_PORT}/"
  printf '  health (planned): http://%s:%s/api/health\n' "$API_HOST" "$API_PORT"
  if [[ "$WITH_GATEWAY" -eq 1 ]]; then
    log "gateway: included"
  fi
  log "Ctrl+C or ./start.sh stop  — stops tracked children"
  echo

  local pid
  for pid in "${PIDS[@]+"${PIDS[@]}"}"; do
    wait "$pid" || true
  done
}

parse_args() {
  local positional=()
  while [[ $# -gt 0 ]]; do
    case "$1" in
      start|stop|status|check|help|-h|--help)
        positional+=("$1")
        shift
        ;;
      --with-gateway)
        WITH_GATEWAY=1
        shift
        ;;
      --api-port)
        [[ $# -ge 2 ]] || die "--api-port needs a value"
        API_PORT="$2"
        shift 2
        ;;
      --ui-port)
        [[ $# -ge 2 ]] || die "--ui-port needs a value"
        UI_PORT="$2"
        shift 2
        ;;
      --)
        shift
        break
        ;;
      -*)
        die "unknown option: $1 (try: ./start.sh help)"
        ;;
      *)
        positional+=("$1")
        shift
        ;;
    esac
  done

  if [[ ${#positional[@]} -gt 0 ]]; then
    CMD="${positional[0]}"
  fi
  if [[ ${#positional[@]} -gt 1 ]]; then
    die "unexpected args after command: ${positional[*]:1}"
  fi
}

main() {
  parse_args "$@"
  case "$CMD" in
    start)  cmd_start ;;
    stop)   cmd_stop ;;
    status) cmd_status ;;
    check)  cmd_check ;;
    help|-h|--help) usage ;;
    *) die "unknown command: ${CMD} (try: ./start.sh help)" ;;
  esac
}

main "$@"
