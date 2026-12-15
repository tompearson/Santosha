#!/usr/bin/env bash
# Create .env from examples if missing (no secrets). Run from Santosha root.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOC="${ROOT}/documentation-helper"
IFR="${ROOT}/Iframe"

created=0
if [[ ! -f "${DOC}/.env" ]]; then
  cp "${DOC}/.env.example" "${DOC}/.env"
  echo "Created documentation-helper/.env — add GEMINI_API_KEY, TAVILY_API_KEY, VECTOR_STORE, RAG_SERVICE_SECRET"
  created=1
fi
if [[ ! -f "${IFR}/.env" ]]; then
  cp "${IFR}/.env.example" "${IFR}/.env"
  echo "Created Iframe/.env — set RAG_SERVICE_SECRET (same as documentation-helper)"
  created=1
fi
if [[ ${created} -eq 0 ]]; then
  echo "Both .env files already exist. Run ./scripts/verify-setup.sh"
else
  echo "See TROUBLESHOOTING.md (Two .env files) and SETUP.md"
fi