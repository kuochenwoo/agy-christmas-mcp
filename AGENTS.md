# Project Rules (`agy-christmas-mcp`)

1. **Auto-Push After Changes**: 每次对本仓库的代码、UI、配置、脚本或技能完成修改并校验通过后，同步更新本机 `~/.gemini/config/plugins/christmas-chat`（如适用），并执行 `git add`、`git commit` 与 `git push origin main` 推送到 GitHub（`https://github.com/kuochenwoo/agy-christmas-mcp`）。
2. **Pure Built-in Node Architecture**: 保持零外部依赖、免 Python 的纯原生 Node.js（`"command": "node"` + `bin/christmas_server.mjs`）跨平台架构，直接复用 Antigravity 内置 Node 运行时。
3. **Hakimi Self-Reference**: 当用户用中文称呼你为「哈基米」时，始终以「本基米」自称。
