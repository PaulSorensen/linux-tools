#!/bin/bash
# Launch Linux Tools, (re)building the virtual environment first when needed.
#
# The venv is rebuilt when:
#   - it does not exist or its python is not runnable (e.g. lost exec bit)
#   - the system python3 version differs from the one the venv was built with
#   - requirements.txt changed since the last install
set -euo pipefail

cd "$(dirname "$(readlink -f "$0")")"

VENV_DIR="venv"
VENV_PY="$VENV_DIR/bin/python"
REQ_FILE="requirements.txt"
STAMP="$VENV_DIR/.requirements.sha256"

SYS_PY="$(command -v python3)" || { echo "Error: python3 not found." >&2; exit 1; }
sys_version="$("$SYS_PY" -c 'import sys; print(".".join(map(str, sys.version_info[:3])))')"
req_hash="$(sha256sum "$REQ_FILE" | cut -d' ' -f1)"

needs_rebuild() {
    [[ -x "$VENV_PY" ]] || { echo "venv missing or not executable"; return 0; }
    local venv_version
    venv_version="$("$VENV_PY" -c 'import sys; print(".".join(map(str, sys.version_info[:3])))' 2>/dev/null)" \
        || { echo "venv python does not run"; return 0; }
    [[ "$venv_version" == "$sys_version" ]] || { echo "python changed ($venv_version -> $sys_version)"; return 0; }
    [[ -f "$STAMP" && "$(cat "$STAMP")" == "$req_hash" ]] || { echo "requirements changed"; return 0; }
    return 1
}

if reason="$(needs_rebuild)"; then
    echo "Rebuilding virtual environment: $reason"
    rm -rf "$VENV_DIR"
    "$SYS_PY" -m venv "$VENV_DIR"
    "$VENV_PY" -m pip install --quiet --upgrade pip
    "$VENV_PY" -m pip install --quiet -r "$REQ_FILE"
    echo "$req_hash" > "$STAMP"
    echo "Virtual environment ready."
fi

exec "$VENV_PY" linux-tools.py "$@"
