#!/usr/bin/env bash
set -euo pipefail

export PYTHONUTF8=1
export PYTHONUNBUFFERED=1
export PATH="/opt/homebrew/bin:/usr/local/bin:$HOME/.local/bin:$HOME/anaconda3/bin:$HOME/miniconda3/bin:$HOME/miniforge3/bin:$HOME/.pyenv/shims:/usr/bin:/bin:$PATH"

find_python() {
  local cand
  for cand in \
    "${CHRISTMAS_CHAT_PYTHON:-}" \
    "$(command -v python3 2>/dev/null || true)" \
    "$(command -v python 2>/dev/null || true)" \
    "/opt/homebrew/bin/python3" \
    "/usr/local/bin/python3" \
    "/usr/bin/python3"; do
    [ -n "$cand" ] && [ -x "$cand" ] || continue
    if "$cand" -c 'import sys; raise SystemExit(0 if sys.version_info >= (3, 8) else 1)' >/dev/null 2>&1; then
      printf '%s\n' "$cand"
      return 0
    fi
  done
  return 1
}

PY_BIN="$(find_python)" || {
  echo "[christmas-chat] Error: Python 3.8+ not found in PATH." >&2
  exit 1
}

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
exec "$PY_BIN" -X utf8 -u "$SCRIPT_DIR/christmas_server.py" "$@"
