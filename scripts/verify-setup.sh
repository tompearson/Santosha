#!/usr/bin/env bash
# Preflight checks for Santosha dev layout (submodules, branch, .env, timeout hints).
set -euo pipefail

log() { printf '%s\n' "$*"; }
fail() { log "ERROR: $*"; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
DOC="${ROOT}/documentation-helper"
IFR="${ROOT}/Iframe"

[[ -f "${ROOT}/.gitmodules" ]] || fail "Missing .gitmodules — clone with --recurse-submodules"

if ! git -C "${DOC}" rev-parse --git-dir >/dev/null 2>&1; then
  fail "documentation-helper submodule not initialized. Run: git submodule update --init --recursive"
fi
if ! git -C "${IFR}" rev-parse --git-dir >/dev/null 2>&1; then
  fail "Iframe submodule not initialized. Run: git submodule update --init --recursive"
fi

[[ -f "${DOC}/rag_api.py" ]] || fail "rag_api.py missing — git -C documentation-helper checkout site/santoshapilates"

branch="$(git -C "${DOC}" rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
if [[ "${branch}" != "site/santoshapilates" ]]; then
  log "WARNING: documentation-helper is on branch '${branch}', expected site/santoshapilates"
fi

if [[ ! -f "${DOC}/.env" ]]; then
  fail "documentation-helper/.env missing (RAG will misconfigure). Run: ./scripts/init-local-env.sh"
fi
if [[ ! -f "${IFR}/.env" ]]; then
  fail "Iframe/.env missing. Run: ./scripts/init-local-env.sh"
fi

sec_ifr="$(grep -E '^[[:space:]]*RAG_SERVICE_SECRET=' "${IFR}/.env" | head -1 | cut -d= -f2- | tr -d '\r' || true)"
sec_doc="$(grep -E '^[[:space:]]*RAG_SERVICE_SECRET=' "${DOC}/.env" | head -1 | cut -d= -f2- | tr -d '\r' || true)"
if [[ -z "${sec_ifr}" || -z "${sec_doc}" ]]; then
  log "WARNING: RAG_SERVICE_SECRET empty in one or both .env files"
elif [[ "${sec_ifr}" != "${sec_doc}" ]]; then
  fail "RAG_SERVICE_SECRET differs between Iframe/.env and documentation-helper/.env"
else
  log "OK: RAG_SERVICE_SECRET matches in both .env files"
fi

if grep -qE '^[[:space:]]*GEMINI_API_KEY=' "${IFR}/.env" 2>/dev/null && \
   ! grep -qE '^[[:space:]]*GEMINI_API_KEY=' "${DOC}/.env" 2>/dev/null; then
  log "WARNING: GEMINI_API_KEY appears only in Iframe/.env — move vector/RAG keys to documentation-helper/.env (see TROUBLESHOOTING.md)"
fi

timeout_raw="$(grep -E '^[[:space:]]*EMBED_QUERY_TIMEOUT_SECONDS=' "${IFR}/.env" | head -1 | cut -d= -f2- | tr -d '\r' || true)"
if [[ -n "${timeout_raw}" ]] && [[ "${timeout_raw}" =~ ^[0-9]+$ ]] && [[ "${timeout_raw}" -lt 15 ]]; then
  log "WARNING: EMBED_QUERY_TIMEOUT_SECONDS=${timeout_raw} is very low; use 45+ and restart ./scripts/start-demo.sh --kill"
fi

if command -v curl >/dev/null 2>&1; then
  embed_snip="$(curl -sf "http://127.0.0.1:8780/embed/" 2>/dev/null | sed -n 's/.*EMBED_QUERY_TIMEOUT_MS=\([0-9][0-9]*\).*/\1/p' | head -1 || true)"
  if [[ -n "${embed_snip}" ]] && [[ "${embed_snip}" -lt 15000 ]]; then
    log "WARNING: Running embed injects ${embed_snip}ms timeout — restart demo after .env changes (see TROUBLESHOOTING.md)"
  elif [[ -n "${embed_snip}" ]]; then
    log "OK: Running embed timeout ${embed_snip}ms ($((embed_snip / 1000))s)"
  fi
fi

log "OK: Santosha layout looks ready. Run: ./scripts/start-demo.sh"