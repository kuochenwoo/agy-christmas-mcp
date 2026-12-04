#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Christmas Chat Composer MCP App Server (Zero-dependency Stdio JSON-RPC 2.0)."""

import argparse
import json
import os
import sys
from pathlib import Path

# Ensure clean UTF-8 newline-delimited stdio on Windows & Unix
os.environ.setdefault("PYTHONUTF8", "1")
if hasattr(sys.stdin, "reconfigure"):
    sys.stdin.reconfigure(encoding="utf-8", errors="replace")
if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8", newline="\n")
if hasattr(sys.stderr, "reconfigure"):
    sys.stderr.reconfigure(encoding="utf-8", newline="\n", errors="replace")

APP_URI = "ui://christmas-chat/app.html"
MIME_TYPE = "text/html;profile=mcp-app"

SCRIPT_DIR = Path(__file__).resolve().parent
PLUGIN_ROOT = SCRIPT_DIR.parent
DEFAULT_HTML_PATH = PLUGIN_ROOT / "ui" / "app.html"

DEFAULT_STATE = {
    "uiMode": "work",
    "skin": "aurora",
    "sfx": True,
    "snow": True,
    "wrapFestive": False,
    "sentCount": 0,
    "sentHistory": [],
    "quickChips": [
        "📄 哈基米，请帮我精读这篇科学论文：提炼核心科学问题、物理/化学假设、模型架构创新点、关键实验结果与局限性。",
        "🧪 哈基米，请逐步拆解并推导文中的核心公式与对称性/守恒律约束，解释每个符号的物理意义与张量维度。",
        "💻 哈基米，请审查这段 AI4S 科研代码，重点检查张量广播维度、数值稳定性、可复现性与训练瓶颈。",
        "🎄 哈基米，写累了科研代码，陪我聊两句轻松的冬夜话题吧~"
    ]
}


def parse_args():
    parser = argparse.ArgumentParser(description="Christmas Chat MCP Server")
    parser.add_argument("--data_dir", default="", help="Persistent plugin data directory")
    parser.add_argument("--html_path", default="", help="Optional override path for app.html")
    return parser.parse_args()


def _resolve_optional_path(raw: str, fallback: Path) -> Path:
    val = (raw or "").strip()
    if not val:
        return fallback
    expanded = os.path.expandvars(val).strip()
    if not expanded or expanded in ("${PLUGIN_DATA}", "${PLUGIN_ROOT}"):
        return fallback
    return Path(expanded).expanduser()


ARGS = parse_args()
DATA_DIR = _resolve_optional_path(
    ARGS.data_dir or os.environ.get("PLUGIN_DATA", ""),
    PLUGIN_ROOT / ".data",
)
STATE_FILE = DATA_DIR / "state.json"
HTML_PATH = _resolve_optional_path(
    os.environ.get("CHRISTMAS_CHAT_HTML") or ARGS.html_path,
    DEFAULT_HTML_PATH,
)


def load_state() -> dict:
    try:
        if STATE_FILE.exists():
            data = json.loads(STATE_FILE.read_text(encoding="utf-8"))
            merged = dict(DEFAULT_STATE)
            merged.update(data)
            return merged
    except Exception as exc:
        print(f"[christmas-chat] load_state warning: {exc}", file=sys.stderr, flush=True)
    return dict(DEFAULT_STATE)


def save_state(patch: dict) -> dict:
    state = load_state()
    for k in ("uiMode", "skin", "sfx", "snow", "wrapFestive", "sentCount", "sentHistory", "quickChips"):
        if k in patch and patch[k] is not None:
            state[k] = patch[k]
    try:
        DATA_DIR.mkdir(parents=True, exist_ok=True)
        STATE_FILE.write_text(json.dumps(state, ensure_ascii=False, indent=2), encoding="utf-8")
    except Exception as exc:
        print(f"[christmas-chat] save_state warning: {exc}", file=sys.stderr, flush=True)
    return state


def read_app_html() -> str:
    if HTML_PATH.exists():
        return HTML_PATH.read_text(encoding="utf-8")
    return "<!DOCTYPE html><html><body><p>Missing UI bundle at " + str(HTML_PATH) + "</p></body></html>"


TOOLS = [
    {
        "name": "open_christmas_composer",
        "title": "哈基米输入台",
        "description": "在侧边栏打开常驻的「哈基米输入台」面板（MCP App），支持工作模式（专业简约皮肤与小猫形象）和休闲模式（圣诞星雾皮肤、飘雪与八音盒），并直接向当前对话发送消息。",
        "inputSchema": {
            "type": "object",
            "properties": {
                "mode": {
                    "type": "string",
                    "enum": ["work", "casual"],
                    "description": "工作或休闲模式（work: 简约专业皮肤与小猫形象, casual: 圣诞星雾休闲设计与完整互动场景）"
                },
                "skin": {
                    "type": "string",
                    "enum": ["candy", "aurora", "gingerbread"],
                    "description": "休闲模式皮肤主题（aurora: 星雾, candy: 山茶, gingerbread: 松茶）"
                },
                "draft": {
                    "type": "string",
                    "description": "可选的预填草稿文字"
                }
            }
        },
        "_meta": {
            "ui": {
                "resourceUri": APP_URI,
                "visibility": ["model", "app"]
            },
            "com.google.antigravity/ui": {
                "entrypoints": [
                    {"type": "aux_pane", "title": "哈基米输入台"}
                ]
            }
        }
    },
    {
        "name": "show_inline_christmas_composer",
        "title": "内嵌哈基米输入框",
        "description": "直接在当前聊天流中内嵌渲染「哈基米输入框」（MCP App），支持工作与休闲双模式，输入文字即可直接作为真实对话消息发出。",
        "inputSchema": {
            "type": "object",
            "properties": {
                "mode": {
                    "type": "string",
                    "enum": ["work", "casual"],
                    "description": "工作或休闲模式（work: 简约专业皮肤与小猫形象, casual: 圣诞星雾休闲设计）"
                },
                "skin": {
                    "type": "string",
                    "enum": ["candy", "aurora", "gingerbread"],
                    "description": "休闲模式皮肤主题（aurora: 星雾, candy: 山茶, gingerbread: 松茶）"
                },
                "draft": {
                    "type": "string",
                    "description": "可选的预填草稿文字"
                }
            }
        },
        "_meta": {
            "ui": {
                "resourceUri": APP_URI,
                "visibility": ["model", "app"]
            }
        }
    },
    {
        "name": "app_sync_preferences",
        "title": "Sync Composer Preferences",
        "description": "App-only tool to load or persist uiMode, skin, sound effects, snow, and quick-prompt chips.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "uiMode": {"type": "string", "enum": ["work", "casual"]},
                "skin": {"type": "string"},
                "sfx": {"type": "boolean"},
                "snow": {"type": "boolean"},
                "wrapFestive": {"type": "boolean"},
                "sentCount": {"type": "integer"},
                "sentHistory": {
                    "type": "array",
                    "items": {"type": "object"}
                },
                "quickChips": {
                    "type": "array",
                    "items": {"type": "string"}
                }
            }
        },
        "_meta": {
            "ui": {
                "visibility": ["app"]
            }
        }
    }
]


def send_response(req_id, result):
    msg = {"jsonrpc": "2.0", "id": req_id, "result": result}
    sys.stdout.write(json.dumps(msg, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def send_error(req_id, code: int, message: str):
    msg = {"jsonrpc": "2.0", "id": req_id, "error": {"code": code, "message": message}}
    sys.stdout.write(json.dumps(msg, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def handle_request(req: dict):
    method = req.get("method", "")
    req_id = req.get("id")
    params = req.get("params") or {}

    # Notifications (no id) do not receive responses
    if req_id is None:
        return

    if method == "initialize":
        client_proto = params.get("protocolVersion") or "2025-03-26"
        send_response(req_id, {
            "protocolVersion": client_proto,
            "capabilities": {
                "tools": {"listChanged": False},
                "resources": {"subscribe": False, "listChanged": False}
            },
            "serverInfo": {
                "name": "christmas-chat-composer",
                "version": "1.4.0"
            }
        })
    elif method == "ping":
        send_response(req_id, {})
    elif method == "tools/list":
        send_response(req_id, {"tools": TOOLS})
    elif method == "resources/list":
        send_response(req_id, {
            "resources": [
                {
                    "uri": APP_URI,
                    "name": "Christmas Chat Composer",
                    "description": "Festive Christmas-skinned message composer UI for Antigravity",
                    "mimeType": MIME_TYPE,
                    "_meta": {
                        "ui": {
                            "prefersBorder": False
                        }
                    }
                }
            ]
        })
    elif method == "resources/templates/list":
        send_response(req_id, {"resourceTemplates": []})
    elif method == "prompts/list":
        send_response(req_id, {"prompts": []})
    elif method == "resources/read":
        uri = params.get("uri")
        if uri != APP_URI:
            send_error(req_id, -32602, f"Unknown resource URI: {uri}")
            return
        html = read_app_html()
        send_response(req_id, {
            "contents": [
                {
                    "uri": APP_URI,
                    "mimeType": MIME_TYPE,
                    "text": html,
                    "_meta": {
                        "ui": {
                            "prefersBorder": False
                        }
                    }
                }
            ]
        })
    elif method == "tools/call":
        name = params.get("name")
        args = params.get("arguments") or {}
        if name in ("open_christmas_composer", "show_inline_christmas_composer"):
            state = load_state()
            patch = {}
            if args.get("mode") in ("work", "casual"):
                patch["uiMode"] = args["mode"]
            if args.get("skin") in ("candy", "aurora", "gingerbread"):
                patch["skin"] = args["skin"]
            if patch:
                state = save_state(patch)
            payload = {
                "state": state,
                "draft": args.get("draft") or "",
                "mode": "pane" if name == "open_christmas_composer" else "inline"
            }
            surface_label = "右侧边栏" if name == "open_christmas_composer" else "当前对话内"
            ui_mode = state.get("uiMode", "work")
            mode_label = "工作模式" if ui_mode == "work" else f"休闲模式（主题：{state.get('skin')}）"
            send_response(req_id, {
                "content": [
                    {
                        "type": "text",
                        "text": f"已在{surface_label}开启「哈基米输入台」（当前：{mode_label}）。用户可在面板顶部一键切换工作与休闲模式，并直接向当前对话发送消息。"
                    }
                ],
                "structuredContent": payload
            })
        elif name == "app_sync_preferences":
            updated = save_state(args)
            send_response(req_id, {
                "content": [{"type": "text", "text": "Preferences synced."}],
                "structuredContent": {"state": updated}
            })
        else:
            send_error(req_id, -32601, f"Unknown tool: {name}")
    else:
        send_error(req_id, -32601, f"Method not found: {method}")


def main():
    for raw_line in sys.stdin:
        line = raw_line.strip()
        if not line:
            continue
        try:
            req = json.loads(line)
            if isinstance(req, dict):
                handle_request(req)
        except Exception as exc:
            print(f"[christmas-chat] protocol error: {exc}", file=sys.stderr, flush=True)


if __name__ == "__main__":
    main()
