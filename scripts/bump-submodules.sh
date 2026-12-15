#!/usr/bin/env bash
# Show submodule revisions and remind to commit gitlinks in Santosha after child pushes.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${ROOT}"

echo "Submodule status (from Santosha root):"
git submodule status

echo ""
echo "After pushing changes in documentation-helper or Iframe:"
echo "  1. cd into the submodule, commit and push as usual"
echo "  2. cd back to Santosha root"
echo "  3. git add documentation-helper Iframe"
echo "  4. git commit -m \"Bump submodule pointers for …\""
echo ""
echo "To pull latest tracked branch tip into a submodule (intentional bump only):"
echo "  git submodule update --remote documentation-helper   # tracks site/santoshapilates"
echo "  git submodule update --remote Iframe                   # tracks main"