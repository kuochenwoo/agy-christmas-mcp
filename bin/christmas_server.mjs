#!/usr/bin/env node
/**
 * Christmas Chat Composer MCP App Server (Zero-dependency Node.js Stdio JSON-RPC 2.0).
 *
 * Works cross-platform on macOS, Linux, and Windows using Node.js built-ins only
 * (compatible with Antigravity's bundled Node.js runtime when configured with "command": "node").
 */

import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import readline from "node:readline";
import { fileURLToPath } from "node:url";

const APP_URI = "ui://christmas-chat/app.html";
const MIME_TYPE = "text/html;profile=mcp-app";
const SERVER_VERSION = "1.5.0";

const SCRIPT_DIR = path.dirname(fileURLToPath(import.meta.url));
const PLUGIN_ROOT = path.resolve(SCRIPT_DIR, "..");
const DEFAULT_HTML_PATH = path.join(PLUGIN_ROOT, "ui", "app.html");

const DEFAULT_STATE = {
  uiMode: "work",
  skin: "aurora",
  sfx: true,
  snow: true,
  wrapFestive: false,
  sentCount: 0,
  sentHistory: [],
  quickChips: [
    "📄 哈基米，请帮我精读这篇科学论文：提炼核心科学问题、物理/化学假设、模型架构创新点、关键实验结果与局限性。",
    "🧪 哈基米，请逐步拆解并推导文中的核心公式与对称性/守恒律约束，解释每个符号的物理意义与张量维度。",
    "💻 哈基米，请审查这段 AI4S 科研代码，重点检查张量广播维度、数值稳定性、可复现性与训练瓶颈。",
    "🎄 哈基米，写累了科研代码，陪我聊两句轻松的冬夜话题吧~"
  ]
};

const STATE_KEYS = [
  "uiMode",
  "skin",
  "sfx",
  "snow",
  "wrapFestive",
  "sentCount",
  "sentHistory",
  "quickChips"
];

function parseArgs(argv) {
  const result = { dataDir: "", htmlPath: "" };
  for (let i = 0; i < argv.length; i += 1) {
    const arg = argv[i];
    if (arg.startsWith("--data_dir=")) {
      result.dataDir = arg.slice("--data_dir=".length);
    } else if (arg === "--data_dir" && i + 1 < argv.length) {
      result.dataDir = argv[++i];
    } else if (arg.startsWith("--html_path=")) {
      result.htmlPath = arg.slice("--html_path=".length);
    } else if (arg === "--html_path" && i + 1 < argv.length) {
      result.htmlPath = argv[++i];
    }
  }
  return result;
}

function expandEnvAndTilde(raw) {
  let val = raw.replace(/\$\{([^}]+)\}/g, (_, name) => process.env[name] ?? "");
  val = val.replace(/%([^%]+)%/g, (_, name) => process.env[name] ?? "");
  if (val === "~") {
    return os.homedir();
  }
  if (val.startsWith("~/") || val.startsWith("~\\")) {
    return path.join(os.homedir(), val.slice(2));
  }
  return val;
}

function resolveOptionalPath(raw, fallback) {
  const trimmed = (raw || "").trim();
  if (!trimmed) {
    return fallback;
  }
  const expanded = expandEnvAndTilde(trimmed).trim();
  if (!expanded || expanded === "${PLUGIN_DATA}" || expanded === "${PLUGIN_ROOT}") {
    return fallback;
  }
  return path.resolve(expanded);
}

const ARGS = parseArgs(process.argv.slice(2));
const DATA_DIR = resolveOptionalPath(
  ARGS.dataDir || process.env.PLUGIN_DATA || "",
  path.join(PLUGIN_ROOT, ".data")
);
const STATE_FILE = path.join(DATA_DIR, "state.json");
const HTML_PATH = resolveOptionalPath(
  process.env.CHRISTMAS_CHAT_HTML || ARGS.htmlPath || "",
  DEFAULT_HTML_PATH
);

function cloneDefaultState() {
  return {
    ...DEFAULT_STATE,
    sentHistory: [...DEFAULT_STATE.sentHistory],
    quickChips: [...DEFAULT_STATE.quickChips]
  };
}

function loadState() {
  try {
    if (fs.existsSync(STATE_FILE)) {
      const parsed = JSON.parse(fs.readFileSync(STATE_FILE, "utf8"));
      if (parsed && typeof parsed === "object" && !Array.isArray(parsed)) {
        return { ...cloneDefaultState(), ...parsed };
      }
    }
  } catch (err) {
    process.stderr.write(`[christmas-chat] load_state warning: ${err?.message || err}\n`);
  }
  return cloneDefaultState();
}

function saveState(patch) {
  const state = loadState();
  if (patch && typeof patch === "object") {
    for (const key of STATE_KEYS) {
      if (Object.prototype.hasOwnProperty.call(patch, key) && patch[key] !== null && patch[key] !== undefined) {
        state[key] = patch[key];
      }
    }
  }
  try {
    fs.mkdirSync(DATA_DIR, { recursive: true });
    const tmpFile = `${STATE_FILE}.tmp.${process.pid}.${Date.now()}`;
    fs.writeFileSync(tmpFile, JSON.stringify(state, null, 2) + "\n", "utf8");
    try {
      fs.renameSync(tmpFile, STATE_FILE);
    } catch {
      fs.copyFileSync(tmpFile, STATE_FILE);
      try {
        fs.unlinkSync(tmpFile);
      } catch {}
    }
  } catch (err) {
    process.stderr.write(`[christmas-chat] save_state warning: ${err?.message || err}\n`);
  }
  return state;
}

function readAppHtml() {
  try {
    if (fs.existsSync(HTML_PATH)) {
      return fs.readFileSync(HTML_PATH, "utf8");
    }
  } catch (err) {
    process.stderr.write(`[christmas-chat] read_app_html warning: ${err?.message || err}\n`);
  }
  return `<!DOCTYPE html><html><body><p>Missing UI bundle at ${HTML_PATH}</p></body></html>`;
}

const TOOLS = [
  {
    name: "open_christmas_composer",
    title: "哈基米输入台",
    description:
      "在侧边栏打开常驻的「哈基米输入台」面板（MCP App），支持工作模式（专业简约皮肤与小猫形象）和休闲模式（圣诞星雾皮肤、飘雪与八音盒），并直接向当前对话发送消息。",
    inputSchema: {
      type: "object",
      properties: {
        mode: {
          type: "string",
          enum: ["work", "casual"],
          description:
            "工作或休闲模式（work: 简约专业皮肤与小猫形象, casual: 圣诞星雾休闲设计与完整互动场景）"
        },
        skin: {
          type: "string",
          enum: ["candy", "aurora", "gingerbread"],
          description: "休闲模式皮肤主题（aurora: 星雾, candy: 山茶, gingerbread: 松茶）"
        },
        draft: {
          type: "string",
          description: "可选的预填草稿文字"
        }
      }
    },
    _meta: {
      ui: {
        resourceUri: APP_URI,
        visibility: ["model", "app"]
      },
      "com.google.antigravity/ui": {
        entrypoints: [{ type: "aux_pane", title: "哈基米输入台" }]
      }
    }
  },
  {
    name: "show_inline_christmas_composer",
    title: "内嵌哈基米输入框",
    description:
      "直接在当前聊天流中内嵌渲染「哈基米输入框」（MCP App），支持工作与休闲双模式，输入文字即可直接作为真实对话消息发出。",
    inputSchema: {
      type: "object",
      properties: {
        mode: {
          type: "string",
          enum: ["work", "casual"],
          description: "工作或休闲模式（work: 简约专业皮肤与小猫形象, casual: 圣诞星雾休闲设计）"
        },
        skin: {
          type: "string",
          enum: ["candy", "aurora", "gingerbread"],
          description: "休闲模式皮肤主题（aurora: 星雾, candy: 山茶, gingerbread: 松茶）"
        },
        draft: {
          type: "string",
          description: "可选的预填草稿文字"
        }
      }
    },
    _meta: {
      ui: {
        resourceUri: APP_URI,
        visibility: ["model", "app"]
      }
    }
  },
  {
    name: "app_sync_preferences",
    title: "Sync Composer Preferences",
    description:
      "App-only tool to load or persist uiMode, skin, sound effects, snow, and quick-prompt chips.",
    inputSchema: {
      type: "object",
      properties: {
        uiMode: { type: "string", enum: ["work", "casual"] },
        skin: { type: "string" },
        sfx: { type: "boolean" },
        snow: { type: "boolean" },
        wrapFestive: { type: "boolean" },
        sentCount: { type: "integer" },
        sentHistory: {
          type: "array",
          items: { type: "object" }
        },
        quickChips: {
          type: "array",
          items: { type: "string" }
        }
      }
    },
    _meta: {
      ui: {
        visibility: ["app"]
      }
    }
  }
];

function sendResponse(reqId, result) {
  const msg = { jsonrpc: "2.0", id: reqId, result };
  process.stdout.write(`${JSON.stringify(msg)}\n`);
}

function sendError(reqId, code, message) {
  const msg = { jsonrpc: "2.0", id: reqId, error: { code, message } };
  process.stdout.write(`${JSON.stringify(msg)}\n`);
}

function handleRequest(req) {
  const method = typeof req.method === "string" ? req.method : "";
  const reqId = req.id;
  const params = req.params && typeof req.params === "object" ? req.params : {};

  // Notifications (no id) do not receive responses
  if (reqId === undefined || reqId === null) {
    return;
  }

  if (method === "initialize") {
    const clientProto =
      typeof params.protocolVersion === "string" && params.protocolVersion
        ? params.protocolVersion
        : "2025-03-26";
    sendResponse(reqId, {
      protocolVersion: clientProto,
      capabilities: {
        tools: { listChanged: false },
        resources: { subscribe: false, listChanged: false }
      },
      serverInfo: {
        name: "christmas-chat-composer",
        version: SERVER_VERSION
      }
    });
  } else if (method === "ping") {
    sendResponse(reqId, {});
  } else if (method === "tools/list") {
    sendResponse(reqId, { tools: TOOLS });
  } else if (method === "resources/list") {
    sendResponse(reqId, {
      resources: [
        {
          uri: APP_URI,
          name: "Christmas Chat Composer",
          description: "Festive Christmas-skinned message composer UI for Antigravity",
          mimeType: MIME_TYPE,
          _meta: {
            ui: {
              prefersBorder: false
            }
          }
        }
      ]
    });
  } else if (method === "resources/templates/list") {
    sendResponse(reqId, { resourceTemplates: [] });
  } else if (method === "prompts/list") {
    sendResponse(reqId, { prompts: [] });
  } else if (method === "resources/read") {
    const uri = params.uri;
    if (uri !== APP_URI) {
      sendError(reqId, -32602, `Unknown resource URI: ${uri}`);
      return;
    }
    const html = readAppHtml();
    sendResponse(reqId, {
      contents: [
        {
          uri: APP_URI,
          mimeType: MIME_TYPE,
          text: html,
          _meta: {
            ui: {
              prefersBorder: false
            }
          }
        }
      ]
    });
  } else if (method === "tools/call") {
    const name = params.name;
    const args = params.arguments && typeof params.arguments === "object" ? params.arguments : {};
    if (name === "open_christmas_composer" || name === "show_inline_christmas_composer") {
      let state = loadState();
      const patch = {};
      if (args.mode === "work" || args.mode === "casual") {
        patch.uiMode = args.mode;
      }
      if (args.skin === "candy" || args.skin === "aurora" || args.skin === "gingerbread") {
        patch.skin = args.skin;
      }
      if (Object.keys(patch).length > 0) {
        state = saveState(patch);
      }
      const payload = {
        state,
        draft: typeof args.draft === "string" ? args.draft : "",
        mode: name === "open_christmas_composer" ? "pane" : "inline"
      };
      const surfaceLabel = name === "open_christmas_composer" ? "右侧边栏" : "当前对话内";
      const uiMode = state.uiMode || "work";
      const modeLabel =
        uiMode === "work" ? "工作模式" : `休闲模式（主题：${state.skin || "aurora"}）`;
      sendResponse(reqId, {
        content: [
          {
            type: "text",
            text: `已在${surfaceLabel}开启「哈基米输入台」（当前：${modeLabel}）。用户可在面板顶部一键切换工作与休闲模式，并直接向当前对话发送消息。`
          }
        ],
        structuredContent: payload
      });
    } else if (name === "app_sync_preferences") {
      const updated = saveState(args);
      sendResponse(reqId, {
        content: [{ type: "text", text: "Preferences synced." }],
        structuredContent: { state: updated }
      });
    } else {
      sendError(reqId, -32601, `Unknown tool: ${name}`);
    }
  } else {
    sendError(reqId, -32601, `Method not found: ${method}`);
  }
}

function main() {
  process.stdin.setEncoding("utf8");
  const rl = readline.createInterface({
    input: process.stdin,
    crlfDelay: Infinity
  });

  rl.on("line", (rawLine) => {
    const line = rawLine.trim();
    if (!line) return;
    try {
      const req = JSON.parse(line);
      if (req && typeof req === "object" && !Array.isArray(req)) {
        handleRequest(req);
      }
    } catch (err) {
      process.stderr.write(`[christmas-chat] protocol error: ${err?.message || err}\n`);
    }
  });

  // Prevent orphan server processes when stdio pipe closes on Windows or macOS
  let shuttingDown = false;
  const shutdown = () => {
    if (shuttingDown) return;
    shuttingDown = true;
    try {
      rl.close();
    } catch {}
    process.exit(0);
  };
  rl.on("close", shutdown);
  process.stdin.on("end", shutdown);
  process.stdin.on("close", shutdown);
  process.on("SIGINT", shutdown);
  process.on("SIGTERM", shutdown);
}

main();
