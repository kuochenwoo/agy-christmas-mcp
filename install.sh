#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_NAME="christmas-chat"
TARGET_DIR="${HOME}/.gemini/config/plugins/${PLUGIN_NAME}"

echo "==> Installing Antigravity plugin '${PLUGIN_NAME}' (macOS / Linux, pure built-in Node runtime)"
echo "    Source: ${SCRIPT_DIR}"
echo "    Target: ${TARGET_DIR}"

mkdir -p "${TARGET_DIR}"

# Clean up legacy Python / old server files from earlier versions while preserving .data/state.json
rm -f "${TARGET_DIR}/bin/christmas_server.py" \
      "${TARGET_DIR}/bin/run_server.sh" \
      "${TARGET_DIR}/bin/run_server.cmd" \
      "${TARGET_DIR}/bin/server.mjs" 2>/dev/null || true

# Copy plugin payload cleanly without overwriting existing user state in .data/
for item in plugin.json mcp_config.json README.md assets bin skills themes ui; do
  if [ -e "${SCRIPT_DIR}/${item}" ]; then
    rm -rf "${TARGET_DIR}/${item}"
    cp -R "${SCRIPT_DIR}/${item}" "${TARGET_DIR}/${item}"
  fi
done

find "${TARGET_DIR}" -name '.DS_Store' -delete 2>/dev/null || true
chmod +x "${TARGET_DIR}/bin/christmas_server.mjs"

export PATH="/opt/homebrew/bin:/usr/local/bin:$HOME/.local/bin:/usr/bin:/bin:$PATH"
if command -v node >/dev/null 2>&1 && node -e 'process.exit(Number(process.versions.node.split(".")[0]) >= 18 ? 0 : 1)' >/dev/null 2>&1; then
  echo "==> Running Node.js MCP server smoke test..."
  node - "${TARGET_DIR}" <<'NODEEOF'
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
  const lines = proc.stdout.trim().split(/\r?\n/).filter(Boolean).map((line) => JSON.parse(line));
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
  echo "==> No system node on PATH; Antigravity's built-in Node runtime will launch christmas_server.mjs automatically."
fi

echo ""
echo "Done! Installed to: ${TARGET_DIR}"
echo "Open Antigravity -> Side Pane (+) -> '哈基米输入台' to start using it."
