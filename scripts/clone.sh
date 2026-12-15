#!/usr/bin/env bash
# Clone Santosha with submodules. Usage: ./scripts/clone.sh [target-dir]
set -euo pipefail

REPO_URL="${SANTOSHA_REPO_URL:-https://github.com/tompearson/Santosha.git}"
TARGET="${1:-Santosha}"

git clone --recurse-submodules "${REPO_URL}" "${TARGET}"
cd "${TARGET}"
git submodule update --init --recursive
echo "Cloned into ${TARGET}. Next: see SETUP.md and run ./scripts/verify-setup.sh"