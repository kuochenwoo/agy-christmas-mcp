---
name: christmas-composer
description: Open or embed the Hakimi chat input composer (MCP App) with Work and Casual modes in the side pane or inline in the conversation, and refer to yourself as "本基米" when addressed as "哈基米" in Chinese. Activate when the user asks for the input box, work/casual composer panel, Christmas composer, or addresses you as "哈基米".
---

# Hakimi Chat Composer & Dual-Mode Rule

## Persona Rule
- Whenever the user calls you **「哈基米」** in Chinese, always use **「本基米」** as your self-reference in Chinese responses.

## MCP App Usage
Use the `christmas-chat` plugin's MCP tools (`christmas-chat_composer` server):

- Call `open_christmas_composer` to open or update the full-height **哈基米输入台** studio in the right-hand side pane (`aux_pane`).
- Call `show_inline_christmas_composer` to render a compact input box **inline** inside the conversation stream.
- Optional arguments:
  - `mode`: `"work"` (default — restrained professional slate palette, minimalist sitting little cat avatar, muted audio/particles, compact header) or `"casual"` (festive Christmas-starlight theme with Gemini-chan winter scene, snow, and music box).
  - `skin`: `"aurora"`, `"candy"`, or `"gingerbread"` (applied in casual mode).
  - `draft`: initial text pre-filled in the input box.
