#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_NAME="christmas-chat"
TARGET_DIR="${HOME}/.gemini/config/plugins/${PLUGIN_NAME}"

echo "==> Installing Antigravity plugin '${PLUGIN_NAME}' (macOS / Linux)"
echo "    Source: ${SCRIPT_DIR}"
echo "    Target: ${TARGET_DIR}"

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
  echo "Error: Python 3.8+ is required but was not found." >&2
  echo "Install Python 3 (e.g. 'brew install python' or from https://www.python.org/downloads/) and re-run." >&2
  exit 1
}
echo "==> Detected Python: ${PY_BIN} ($("${PY_BIN}" --version 2>&1))"

mkdir -p "${TARGET_DIR}"

# Copy plugin payload cleanly without overwriting existing user state in .data/
for item in plugin.json README.md assets bin skills ui; do
  if [ -e "${SCRIPT_DIR}/${item}" ]; then
    rm -rf "${TARGET_DIR}/${item}"
    cp -R "${SCRIPT_DIR}/${item}" "${TARGET_DIR}/${item}"
  fi
done

# Strip macOS metadata and Python bytecode caches from target
find "${TARGET_DIR}" -name '.DS_Store' -delete 2>/dev/null || true
find "${TARGET_DIR}" -name '__pycache__' -type d -exec rm -rf {} + 2>/dev/null || true

# Write macOS / Linux MCP config
cp "${SCRIPT_DIR}/configs/mcp_config.macos.json" "${TARGET_DIR}/mcp_config.json"

# Ensure launcher and server scripts are executable (important after ZIP or Windows copy)
chmod +x "${TARGET_DIR}/bin/run_server.sh" "${TARGET_DIR}/bin/christmas_server.py"

echo "==> Running MCP server smoke test..."
"${PY_BIN}" -B - "${TARGET_DIR}" <<'PYEOF'
import json
import subprocess
import sys
import tempfile
from pathlib import Path

target = Path(sys.argv[1])
launcher = target / "bin" / "run_server.sh"

with tempfile.TemporaryDirectory() as td:
    reqs = [
        {"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {"protocolVersion": "2025-03-26"}},
        {"jsonrpc": "2.0", "id": 2, "method": "tools/list", "params": {}},
        {"jsonrpc": "2.0", "id": 3, "method": "resources/read", "params": {"uri": "ui://christmas-chat/app.html"}},
    ]
    proc = subprocess.run(
        ["/bin/bash", str(launcher), f"--data_dir={td}"],
        input="\n".join(json.dumps(r) for r in reqs) + "\n",
        capture_output=True,
        text=True,
        encoding="utf-8",
        timeout=10,
        check=True,
    )
    lines = [json.loads(line) for line in proc.stdout.strip().splitlines() if line.strip()]
    assert len(lines) == 3, f"Expected 3 JSON-RPC responses, got {len(lines)}"
    tools = [t["name"] for t in lines[1]["result"]["tools"]]
    html_len = len(lines[2]["result"]["contents"][0]["text"])
    assert "open_christmas_composer" in tools, f"Missing expected tool: {tools}"
    assert html_len > 10000, f"Unexpectedly small UI bundle: {html_len}"
    print(f"    Smoke test passed (tools={tools}, ui_bytes={html_len})")
PYEOF

echo ""
echo "Done! Installed to: ${TARGET_DIR}"
echo "Next steps:"
echo "  1. Open Antigravity (or reload plugins / restart if it was already running)."
echo "  2. Click '+' in the right side pane and select '哈基米输入台', or ask Hakimi to open it."
