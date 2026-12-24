#!/usr/bin/env bash
# Verify the piece module on its own with the repository's governed interpreter
# (never a bare python from PATH). The work is in tools/verify.py.
set -euo pipefail

MODULE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ -z "${PYTHON_BIN:-}" ]]; then
  eval "$("$(dirname "$MODULE_DIR")/gov" env)"
fi
exec "$PYTHON_BIN" "$MODULE_DIR/tools/verify.py"
