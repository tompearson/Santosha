#!/usr/bin/env bash
# Start RAG API (documentation-helper) + embed dev server (Iframe) for local /demo.
#
# Run from Santosha repo root (or via Iframe/scripts/start-local-demo.sh wrapper).
#
# Usage:
#   ./scripts/start-demo.sh              # reuse or start
#   ./scripts/start-demo.sh --open       # also open demo in browser
#   ./scripts/start-demo.sh --kill       # free ports 8000/8780 then start fresh
#   RAG_PORT=8001 EMBED_DEV_PORT=8781 ./scripts/start-demo.sh
#
# Stop: Ctrl+C (stops only processes this script started; use --kill to replace old listeners)

set -euo pipefail

log() { printf '%s\n' "$*"; }

OPEN_BROWSER=0
KILL_PORTS=0
for arg in "$@"; do
  case "${arg}" in
    --open) OPEN_BROWSER=1 ;;
    --kill) KILL_PORTS=1 ;;
    -h | --help)
      sed -n '2,14p' "$0" | sed 's/^# \?//'
      exit 0
      ;;
    *)
      log "Unknown option: ${arg} (try --help)"
      exit 1
      ;;
  esac
done

export PATH="${HOME}/.local/bin:${HOME}/AppData/Roaming/Python/Python312/Scripts:${HOME}/AppData/Local/Programs/Python/Python312:${HOME}/AppData/Local/Programs/Python/Python312/Scripts:${PATH}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SANTOSHA_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
DOC_HELPER="${SANTOSHA_ROOT}/documentation-helper"
IFRAME_ROOT="${SANTOSHA_ROOT}/Iframe"

python_ok() {
  command -v "$1" >/dev/null 2>&1 && "$1" -c "import sys" >/dev/null 2>&1
}

resolve_python() {
  local cand
  for cand in "${PYTHON:-}" python3.12 python3 python; do
    [[ -z "${cand}" ]] && continue
    if python_ok "${cand}"; then
      printf '%s' "${cand}"
      return 0
    fi
  done
  for cand in \
    "/c/Users/${USERNAME}/AppData/Local/Programs/Python/Python312/python.exe" \
    "/c/Users/${USERNAME}/AppData/Local/Programs/Python/Python313/python.exe" \
    "/c/Users/${USERNAME}/AppData/Local/Programs/Python/Python311/python.exe"; do
    if [[ -x "${cand}" ]] && "${cand}" -c "import sys" >/dev/null 2>&1; then
      printf '%s' "${cand}"
      return 0
    fi
  done
  return 1
}

PYTHON_BIN=""
if ! PYTHON_BIN="$(resolve_python)"; then
  log "ERROR: No working Python found. Install Python 3.11+ and ensure it is on PATH."
  log "  Windows: winget install Python.Python.3.12"
  exit 1
fi

is_windows_like() {
  case "$(uname -s 2>/dev/null)" in
    MINGW* | MSYS* | CYGWIN* | Windows_NT) return 0 ;;
    *) return 1 ;;
  esac
}

open_url() {
  local url=$1
  if command -v xdg-open >/dev/null 2>&1; then
    xdg-open "${url}" >/dev/null 2>&1 || true
  elif command -v open >/dev/null 2>&1; then
    open "${url}" >/dev/null 2>&1 || true
  elif is_windows_like; then
    cmd.exe //c start "" "${url}" >/dev/null 2>&1 || true
  fi
}

RAG_HOST="${RAG_HOST:-127.0.0.1}"
RAG_PORT="${RAG_PORT:-8000}"
EMBED_HOST="${EMBED_DEV_HOST:-127.0.0.1}"
EMBED_PORT="${EMBED_DEV_PORT:-8780}"
RAG_URL="http://${RAG_HOST}:${RAG_PORT}"
DEMO_URL="http://${EMBED_HOST}:${EMBED_PORT}/demo/"

RAG_PID=""
EMBED_PID=""
STARTED_RAG=0
STARTED_EMBED=0

cleanup() {
  log ""
  log "Shutting down..."
  if [[ -n "${EMBED_PID}" ]] && kill -0 "${EMBED_PID}" 2>/dev/null; then
    kill "${EMBED_PID}" 2>/dev/null || true
    wait "${EMBED_PID}" 2>/dev/null || true
  fi
  if [[ ${STARTED_RAG} -eq 1 ]] && [[ -n "${RAG_PID}" ]] && kill -0 "${RAG_PID}" 2>/dev/null; then
    kill "${RAG_PID}" 2>/dev/null || true
    wait "${RAG_PID}" 2>/dev/null || true
  fi
}
trap cleanup EXIT INT TERM

port_in_use() {
  local port=$1
  if command -v ss >/dev/null 2>&1; then
    ss -ltn 2>/dev/null | grep -q ":${port} " && return 0
    return 1
  fi
  if command -v netstat >/dev/null 2>&1; then
    netstat -ano 2>/dev/null | grep -qE "[.:]${port}[[:space:]].*LISTENING" && return 0
    return 1
  fi
  return 1
}

kill_port() {
  local port=$1
  if ! port_in_use "${port}"; then
    return 0
  fi
  if command -v fuser >/dev/null 2>&1; then
    log "Killing listener(s) on port ${port}..."
    fuser -k "${port}/tcp" >/dev/null 2>&1 || true
    sleep 1
    return 0
  fi
  if is_windows_like && command -v netstat >/dev/null 2>&1 && command -v taskkill >/dev/null 2>&1; then
    local pids
    pids="$(netstat -ano 2>/dev/null | grep -E "[.:]${port}[[:space:]].*LISTENING" | awk '{print $NF}' | sort -u)"
    if [[ -z "${pids}" ]]; then
      return 0
    fi
    log "Killing listener(s) on port ${port} (PIDs: ${pids})..."
    while read -r pid; do
      [[ -z "${pid}" || "${pid}" == "0" ]] && continue
      taskkill //PID "${pid}" //F >/dev/null 2>&1 || true
    done <<<"${pids}"
    sleep 1
    return 0
  fi
  log "ERROR: port ${port} is in use and could not be freed automatically. Stop the process manually or use another port."
  exit 1
}

rag_healthy() {
  curl -sf "${RAG_URL}/health" 2>/dev/null | grep -q documentation-helper-gemini
}

embed_up() {
  curl -sf "http://${EMBED_HOST}:${EMBED_PORT}/embed/" >/dev/null 2>&1
}

embed_timeout_status() {
  local inject_ms
  inject_ms="$(curl -sf "http://${EMBED_HOST}:${EMBED_PORT}/embed/" 2>/dev/null \
    | sed -n 's/.*EMBED_QUERY_TIMEOUT_MS=\([0-9][0-9]*\).*/\1/p' | head -1)"
  if [[ -n "${inject_ms}" ]]; then
    log "  Query timeout (browser): $((inject_ms / 1000))s (EMBED_QUERY_TIMEOUT_MS=${inject_ms} in /embed/)"
  else
    log "  Query timeout (browser): not injected — open /embed/ directly or restart dev_server"
  fi
  if [[ -f "${IFRAME_ROOT}/.env" ]]; then
    local sec
    sec="$(grep -E '^[[:space:]]*EMBED_QUERY_TIMEOUT_SECONDS=' "${IFRAME_ROOT}/.env" 2>/dev/null | head -1 | cut -d= -f2- | tr -d '\r' || true)"
    if [[ -n "${sec}" ]] && [[ "${sec}" =~ ^[0-9]+$ ]] && [[ "${sec}" -lt 15 ]]; then
      log "  WARNING: EMBED_QUERY_TIMEOUT_SECONDS=${sec} is very low — use 45+ (see TROUBLESHOOTING.md)"
    elif [[ -n "${sec}" ]]; then
      log "  (.env EMBED_QUERY_TIMEOUT_SECONDS=${sec} — restart with --kill after changes)"
    fi
  fi
}

if ! git -C "${DOC_HELPER}" rev-parse --git-dir >/dev/null 2>&1; then
  log "ERROR: documentation-helper submodule missing at ${DOC_HELPER}"
  log "  git submodule update --init --recursive"
  exit 1
fi

if ! git -C "${IFRAME_ROOT}" rev-parse --git-dir >/dev/null 2>&1; then
  log "ERROR: Iframe submodule missing at ${IFRAME_ROOT}"
  log "  git submodule update --init --recursive"
  exit 1
fi

if [[ ! -f "${DOC_HELPER}/rag_api.py" ]]; then
  log "ERROR: ${DOC_HELPER}/rag_api.py not found."
  log "  git -C documentation-helper checkout site/santoshapilates"
  exit 1
fi

if [[ ! -f "${IFRAME_ROOT}/.env" ]]; then
  log "WARNING: ${IFRAME_ROOT}/.env missing — copy .env.example and set RAG_SERVICE_SECRET"
  log "  cp Iframe/.env.example Iframe/.env"
fi

if ! command -v pipenv >/dev/null 2>&1 && ! "${PYTHON_BIN}" -m pipenv --version >/dev/null 2>&1; then
  log "ERROR: pipenv not found. Install with: ${PYTHON_BIN} -m pip install --user pipenv"
  exit 1
fi

if [[ ${KILL_PORTS} -eq 1 ]]; then
  kill_port "${RAG_PORT}"
  kill_port "${EMBED_PORT}"
fi

# --- RAG API ---
if rag_healthy; then
  log "Reusing RAG API at ${RAG_URL}/health"
elif port_in_use "${RAG_PORT}"; then
  log "ERROR: Port ${RAG_PORT} is in use but ${RAG_URL}/health is not our RAG API."
  log "  Fix: stop that process, or run with --kill, or use another port:"
  log "  RAG_PORT=8001 ./scripts/start-demo.sh"
  log "  (and set RAG_API_URL=http://127.0.0.1:8001 in Iframe/.env if not using defaults)"
  exit 1
else
  log "Starting RAG API in ${DOC_HELPER} on ${RAG_URL} ..."
  (
    cd "${DOC_HELPER}"
    if command -v pipenv >/dev/null 2>&1; then
      exec pipenv run uvicorn rag_api:app --host "${RAG_HOST}" --port "${RAG_PORT}"
    else
      exec "${PYTHON_BIN}" -m pipenv run uvicorn rag_api:app --host "${RAG_HOST}" --port "${RAG_PORT}"
    fi
  ) &
  RAG_PID=$!
  STARTED_RAG=1

  log "Waiting for ${RAG_URL}/health ..."
  for _ in $(seq 1 90); do
    if rag_healthy; then
      log "RAG API is up."
      break
    fi
    if ! kill -0 "${RAG_PID}" 2>/dev/null; then
      log "ERROR: RAG process exited before /health succeeded. Check pipenv/uvicorn in documentation-helper."
      exit 1
    fi
    sleep 1
  done
  if ! rag_healthy; then
    log "ERROR: Timed out waiting for RAG /health at ${RAG_URL}"
    exit 1
  fi
fi

# --- Embed dev server ---
if embed_up; then
  log "Reusing embed dev server on http://${EMBED_HOST}:${EMBED_PORT}/"
  log ""
  log "Ready:"
  log "  Demo: ${DEMO_URL}"
  log "  RAG:  ${RAG_URL}/docs"
  embed_timeout_status
  if [[ ${STARTED_RAG} -eq 0 ]] && [[ ${STARTED_EMBED} -eq 0 ]]; then
    log ""
    log "Both servers were already running. Ctrl+C exits this script only (does not stop them)."
    log "To restart clean: ./scripts/start-demo.sh --kill"
    if [[ ${OPEN_BROWSER} -eq 1 ]]; then
      open_url "${DEMO_URL}"
    fi
    sleep infinity
  fi
elif port_in_use "${EMBED_PORT}"; then
  log "ERROR: Port ${EMBED_PORT} is in use but /embed/ is not our dev server."
  log "  Fix: --kill, or EMBED_DEV_PORT=8781 ./scripts/start-demo.sh"
  exit 1
else
  log "Starting embed dev server on http://${EMBED_HOST}:${EMBED_PORT}/ ..."
  (
    cd "${IFRAME_ROOT}"
    export EMBED_DEV_HOST="${EMBED_HOST}"
    export EMBED_DEV_PORT="${EMBED_PORT}"
    export RAG_API_URL="${RAG_URL}"
    exec "${PYTHON_BIN}" dev_server.py
  ) &
  EMBED_PID=$!
  STARTED_EMBED=1

  for _ in $(seq 1 30); do
    if embed_up; then
      break
    fi
    if ! kill -0 "${EMBED_PID}" 2>/dev/null; then
      log "ERROR: embed dev_server exited early (port ${EMBED_PORT} conflict?)"
      exit 1
    fi
    sleep 0.5
  done
  if ! embed_up; then
    log "ERROR: Timed out waiting for embed server on port ${EMBED_PORT}"
    exit 1
  fi
fi

log ""
log "Ready:"
log "  Demo (parent + iframe): ${DEMO_URL}"
log "  Widget only:            http://${EMBED_HOST}:${EMBED_PORT}/embed/"
log "  RAG API:                ${RAG_URL}/docs"
embed_timeout_status
log ""
if [[ ${STARTED_RAG} -eq 1 ]] || [[ ${STARTED_EMBED} -eq 1 ]]; then
  log "Press Ctrl+C to stop service(s) started by this script."
else
  log "Press Ctrl+C to exit."
fi

if [[ ${OPEN_BROWSER} -eq 1 ]]; then
  open_url "${DEMO_URL}"
fi

if [[ ${STARTED_EMBED} -eq 1 ]]; then
  wait "${EMBED_PID}"
elif [[ ${STARTED_RAG} -eq 1 ]]; then
  wait "${RAG_PID}"
else
  sleep infinity
fi