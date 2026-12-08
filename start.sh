#!/usr/bin/env bash
# mystabx local stack launcher (docs/architecture.md §3 — Vue + API)
# Default: api (mystabx-server or python bridge) then ui (Vite). Gateway optional.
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
# Thin Python bridge until C++ mystabx-server is built.
API_PY_SCRIPT="${ROOT}/api/dev_server.py"

WITH_GATEWAY=0
CMD="start"
PIDS=()
CHILD_NAMES=()
CLEANED=0
EXIT_CODE=0
API_IMPL="" # cpp | python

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
  start          Check deps, bootstrap if needed, start the local stack (default)
  stop           Stop processes tracked under .run/pids/
  status         Show pid files, ports, and binary readiness
  check          Dependency / readiness only (no start)
  help           Show this help

Options (start):
  --with-gateway   Also launch mystabx-gateway when an executable exists
  --api-port N     API listen port (default 8080)
  --ui-port N      Vite port (default 5173)

Stack (architecture v0.6.x):
  1. api/  → mystabx-server (C++) or api/dev_server.py   http://127.0.0.1:8080/
           includes GET /api/md/sse (CTP ticks or mock)
  2. ui/   → Vite dev server                             http://127.0.0.1:5173/
  3. gateway/ → mystabx-gateway / mystabx-md-feed        optional (--with-gateway;
           md-feed used by Python SSE when CTP assets ready)

Bootstrap:
  - Missing ui/node_modules → npm install (when package.json present)
  - Missing C++ mystabx-server → use Python api/dev_server.py if available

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

resolve_python() {
  if command -v python3 >/dev/null 2>&1; then
    command -v python3
    return 0
  fi
  if command -v python >/dev/null 2>&1; then
    command -v python
    return 0
  fi
  return 1
}

# Sets API_IMPL to cpp|python; prints a human label on stdout when found.
resolve_api() {
  local server py
  if server="$(find_bin "${SERVER_BIN_CANDIDATES[@]}")"; then
    API_IMPL="cpp"
    printf '%s\n' "$server"
    return 0
  fi
  if [[ -f "$API_PY_SCRIPT" ]] && py="$(resolve_python)"; then
    API_IMPL="python"
    printf '%s\n' "${py} ${API_PY_SCRIPT}"
    return 0
  fi
  API_IMPL=""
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
  log "binaries / api:"
  local server
  if server="$(find_bin "${SERVER_BIN_CANDIDATES[@]}")"; then
    printf '  mystabx-server   %s\n' "$server"
  elif [[ -f "$API_PY_SCRIPT" ]]; then
    printf '  api (python)     %s\n' "$API_PY_SCRIPT"
  else
    printf '  api              (missing)\n'
  fi
  local gateway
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

ensure_ui_deps() {
  local mode="${1:-soft}" # soft=warn; hard=die; bootstrap=npm install then hard
  if [[ ! -f "${ROOT}/ui/package.json" ]]; then
    if [[ "$mode" == "soft" ]]; then
      warn "ui/package.json missing"
      return 1
    fi
    die "ui/package.json missing — cannot start Vite UI"
  fi
  if [[ -d "${ROOT}/ui/node_modules" ]]; then
    ok "ui/node_modules present"
    return 0
  fi
  if [[ "$mode" == "soft" ]]; then
    warn "ui/node_modules missing — start will run: (cd ui && npm install)"
    return 1
  fi
  require_cmd npm
  require_cmd node
  log "ui/node_modules missing — running npm install"
  (
    cd "${ROOT}/ui"
    npm install
  ) || die "npm install failed in ui/"
  [[ -d "${ROOT}/ui/node_modules" ]] || die "ui/node_modules still missing after npm install"
  ok "ui deps installed"
  return 0
}

check_deps() {
  local mode="${1:-soft}" # soft = warn; hard = die on missing for start
  local ok_all=1

  if ! command -v cmake >/dev/null 2>&1; then
    warn "cmake not found (needed later to build C++ api/gateway; Python bridge does not need it)"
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
    if [[ "$mode" == "hard" ]]; then
      ensure_ui_deps bootstrap || ok_all=0
    else
      warn "ui/node_modules missing — will auto npm install on start"
      # Not a hard blocker for check: bootstrap is available.
    fi
  else
    ok "ui/node_modules present"
  fi

  local server
  if server="$(find_bin "${SERVER_BIN_CANDIDATES[@]}")"; then
    ok "mystabx-server: ${server}"
  elif [[ -f "$API_PY_SCRIPT" ]] && resolve_python >/dev/null; then
    ok "api bridge: ${API_PY_SCRIPT} (python; C++ mystabx-server not built yet)"
  else
    warn "no API: need mystabx-server under build/ or ${API_PY_SCRIPT} + python3"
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
    die "stack not ready — install node/npm, ensure api/dev_server.py or mystabx-server, then re-run. Use: ./start.sh check"
  fi

  return 0
}

print_urls() {
  printf '  UI     '
  blue_link "http://${UI_HOST}:${UI_PORT}/"
  printf '  API    '
  blue_link "http://${API_HOST}:${API_PORT}/"
  printf '  health '
  blue_link "http://${API_HOST}:${API_PORT}/api/health"
  # Default corn main is documented in deploy/config/md.toml.example (override via md.local.toml).
  local corn_main="c2705"
  if [[ -f "${ROOT}/deploy/config/md.local.toml" ]]; then
    local parsed
    parsed="$(sed -n 's/^[[:space:]]*corn_main[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "${ROOT}/deploy/config/md.local.toml" | head -n1)"
    [[ -n "${parsed:-}" ]] && corn_main="$parsed"
  elif [[ -f "${ROOT}/deploy/config/md.toml.example" ]]; then
    local parsed
    parsed="$(sed -n 's/^[[:space:]]*corn_main[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "${ROOT}/deploy/config/md.toml.example" | head -n1)"
    [[ -n "${parsed:-}" ]] && corn_main="$parsed"
  fi
  printf '  md sse '
  blue_link "http://${API_HOST}:${API_PORT}/api/md/sse?inst=${corn_main}"
}

cmd_check() {
  log "dependency / readiness check (no processes started)"
  check_deps soft
  echo
  log "URLs (when running):"
  print_urls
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
  local resolved
  if ! resolved="$(resolve_api)"; then
    die "no API available — build mystabx-server or keep api/dev_server.py + python3"
  fi

  if port_in_use "$API_HOST" "$API_PORT"; then
    die "API port ${API_HOST}:${API_PORT} already in use"
  fi

  local log_file="${LOG_DIR}/api-server.log"
  export MYSTABX_API_HOST="$API_HOST"
  export MYSTABX_API_PORT="$API_PORT"

  if [[ "$API_IMPL" == "cpp" ]]; then
    log "starting api (mystabx-server ${API_HOST}:${API_PORT}) → ${log_file}"
    (
      "$resolved" --host "$API_HOST" --port "$API_PORT"
    ) >"$log_file" 2>&1 &
  else
    local py
    py="$(resolve_python)" || die "python3 not found (needed for api/dev_server.py)"
    log "starting api (python bridge ${API_HOST}:${API_PORT}) → ${log_file}"
    (
      "$py" "$API_PY_SCRIPT" --host "$API_HOST" --port "$API_PORT"
    ) >"$log_file" 2>&1 &
  fi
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
    local last=$(( ${#PIDS[@]} - 1 ))
    if [[ "$last" -ge 0 && "${PIDS[$last]}" == "$pid" ]]; then
      unset "PIDS[$last]"
      unset "CHILD_NAMES[$last]"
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
  ensure_ui_deps bootstrap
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
  wait_for_port "ui" "$UI_HOST" "$UI_PORT" "$pid" "$log_file" 40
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
  print_urls
  if [[ "$API_IMPL" == "python" ]]; then
    log "api impl: python bridge (api/dev_server.py) — replace with C++ mystabx-server when ready"
  else
    log "api impl: mystabx-server (C++)"
  fi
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
