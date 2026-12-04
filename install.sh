#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_NAME="christmas-chat"
TARGET_DIR="${HOME}/.gemini/config/plugins/${PLUGIN_NAME}"
RUNTIME="auto"

for arg in "$@"; do
  case "$arg" in
    --auto)
      RUNTIME="auto"
      ;;
    --python)
      RUNTIME="python"
      ;;
    --node)
      RUNTIME="node"
      ;;
    -h|--help)
      echo "Usage: bash install.sh [--auto | --node | --python]"
      echo "  --auto    Auto-detect Node.js 18+ or Python 3.8+ (default; prefers verified runtime)."
      echo "  --node    Force cross-platform Node.js MCP server."
      echo "  --python  Force Python 3.8+ MCP server."
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 1
      ;;
  esac
done

export PATH="/opt/homebrew/bin:/usr/local/bin:$HOME/.local/bin:$HOME/.nvm/current/bin:$HOME/anaconda3/bin:$HOME/miniconda3/bin:$HOME/miniforge3/bin:$HOME/.pyenv/shims:/usr/bin:/bin:$PATH"

find_node() {
  local cand
  for cand in \
    "$(command -v node 2>/dev/null || true)" \
    "/opt/homebrew/bin/node" \
    "/usr/local/bin/node" \
    "/usr/bin/node"; do
    [ -n "$cand" ] && [ -x "$cand" ] || continue
    if "$cand" -e 'process.exit(Number(process.versions.node.split(".")[0]) >= 18 ? 0 : 1)' >/dev/null 2>&1; then
      printf '%s\n' "$cand"
      return 0
    fi
  done
  return 1
}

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

NODE_BIN="$(find_node || true)"
PY_BIN=""
SELECTED_RUNTIME="${RUNTIME}"

if [ "${RUNTIME}" = "auto" ]; then
  if [ -n "${NODE_BIN}" ]; then
    SELECTED_RUNTIME="node"
  else
    PY_BIN="$(find_python || true)"
    if [ -n "${PY_BIN}" ]; then
      SELECTED_RUNTIME="python"
    else
      SELECTED_RUNTIME="node"
    fi
  fi
elif [ "${RUNTIME}" = "python" ]; then
  PY_BIN="$(find_python)" || {
    echo "Error: Python 3.8+ is required for --python mode but was not found." >&2
    exit 1
  }
fi

echo "==> Installing Antigravity plugin '${PLUGIN_NAME}' (macOS / Linux, runtime=${SELECTED_RUNTIME})"
echo "    Source: ${SCRIPT_DIR}"
echo "    Target: ${TARGET_DIR}"

if [ "${SELECTED_RUNTIME}" = "python" ]; then
  echo "==> Detected Python: ${PY_BIN} ($("${PY_BIN}" --version 2>&1))"
elif [ -n "${NODE_BIN}" ]; then
  echo "==> Detected Node.js: ${NODE_BIN} ($("${NODE_BIN}" --version 2>&1))"
else
  echo "==> Neither system Node.js 18+ nor Python 3.8+ found on PATH (falling back to Antigravity bundled Node.js)."
fi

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

# Write MCP config
if [ "${SELECTED_RUNTIME}" = "python" ]; then
  cp "${SCRIPT_DIR}/configs/mcp_config.macos.json" "${TARGET_DIR}/mcp_config.json"
else
  cp "${SCRIPT_DIR}/configs/mcp_config.node.json" "${TARGET_DIR}/mcp_config.json"
fi

# Ensure server scripts are executable
chmod +x "${TARGET_DIR}/bin/christmas_server.mjs" "${TARGET_DIR}/bin/run_server.sh" "${TARGET_DIR}/bin/christmas_server.py"

if [ "${SELECTED_RUNTIME}" = "node" ]; then
  if [ -n "${NODE_BIN}" ]; then
    echo "==> Running Node.js MCP server smoke test..."
    "${NODE_BIN}" - "${TARGET_DIR}" <<'NODEEOF'
const { spawnSync } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

const target = process.argv[2];
const serverPath = path.join(target, "bin", "christmas_server.mjs");
const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), "christmas-chat-smoke-"));

try {
  const reqs = [
    { jsonrpc: "2.0", id: 1, method: "initialize", params: { protocolVersion: "2025-03-26" } },
    { jsonrpc: "2.0", id: 2, method: "tools/list", params: {} },
    { jsonrpc: "2.0", id: 3, method: "resources/read", params: { uri: "ui://christmas-chat/app.html" } }
  ];
  const proc = spawnSync(process.execPath, [serverPath, `--data_dir=${tmpDir}`], {
    input: reqs.map((r) => JSON.stringify(r)).join("\n") + "\n",
    encoding: "utf8",
    timeout: 10000
  });
  if (proc.status !== 0) {
    throw new Error(`Server exited with code ${proc.status}: ${proc.stderr}`);
  }
  const lines = proc.stdout
    .trim()
    .split(/\r?\n/)
    .filter(Boolean)
    .map((line) => JSON.parse(line));
  if (lines.length !== 3) {
    throw new Error(`Expected 3 JSON-RPC responses, got ${lines.length}`);
  }
  const tools = lines[1].result.tools.map((t) => t.name);
  const htmlLen = lines[2].result.contents[0].text.length;
  if (!tools.includes("open_christmas_composer")) {
    throw new Error(`Missing expected tool: ${JSON.stringify(tools)}`);
  }
  if (htmlLen <= 10000) {
    throw new Error(`Unexpectedly small UI bundle: ${htmlLen}`);
  }
  console.log(`    Smoke test passed (runtime=node, tools=${JSON.stringify(tools)}, ui_bytes=${htmlLen})`);
} finally {
  fs.rmSync(tmpDir, { recursive: true, force: true });
}
NODEEOF
  else
    echo "==> Skipping local smoke test (no system node on PATH); Antigravity's bundled Node runtime will launch the server."
  fi
else
  echo "==> Running Python MCP server smoke test..."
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
    print(f"    Smoke test passed (runtime=python, tools={tools}, ui_bytes={html_len})")
PYEOF
fi

echo ""
echo "Done! Installed to: ${TARGET_DIR}"
echo "Next steps:"
echo "  1. Open Antigravity (or reload plugins / restart if it was already running)."
echo "  2. Click '+' in the right side pane and select '哈基米输入台', or ask Hakimi to open it."
