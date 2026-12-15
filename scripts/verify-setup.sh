#!/usr/bin/env bash
# Preflight checks for Santosha dev layout (submodules, branch, optional .env secrets).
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

if [[ ! -f "${IFR}/.env" ]]; then
  log "WARNING: Iframe/.env missing (cp Iframe/.env.example Iframe/.env)"
elif [[ ! -f "${DOC}/.env" ]]; then
  log "WARNING: documentation-helper/.env missing"
else
  sec_ifr="$(grep -E '^[[:space:]]*RAG_SERVICE_SECRET=' "${IFR}/.env" | head -1 | cut -d= -f2- | tr -d '\r' || true)"
  sec_doc="$(grep -E '^[[:space:]]*RAG_SERVICE_SECRET=' "${DOC}/.env" | head -1 | cut -d= -f2- | tr -d '\r' || true)"
  if [[ -z "${sec_ifr}" || -z "${sec_doc}" ]]; then
    log "WARNING: RAG_SERVICE_SECRET empty in one or both .env files"
  elif [[ "${sec_ifr}" != "${sec_doc}" ]]; then
    fail "RAG_SERVICE_SECRET differs between Iframe/.env and documentation-helper/.env"
  else
    log "OK: RAG_SERVICE_SECRET matches in both .env files"
  fi
fi

log "OK: Santosha layout looks ready. Run: ./scripts/start-demo.sh"