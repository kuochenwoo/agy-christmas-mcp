# 哈基米输入台 (`christmas-chat`)

为 Google Antigravity 打造的跨平台自定义输入工作台（MCP App 插件），原生兼容 **macOS / Windows / Linux**，支持**工作 / 休闲双模式切换**，采用**免 Python 的纯内置 Node 零依赖打包架构**。

## 主要功能

- **工作模式（默认）**：中性灰蓝专业配色、主题匹配数字时钟与低调坐姿小猫形象，保留轻柔可开关的飘雪特效，静音打字音效并隐藏节日装饰，为 AI4S 科研与代码工程快捷模板留出更大空间。
- **休闲模式**：一键切换三套淡雅毛玻璃皮肤（星雾、山茶、松茶）、Gemini-chan 雪夜互动微景窗、数字时钟、八音盒、圣诞倒计时与星光信笺落款。
- **内置技能**：随插件一起打包 `christmas-composer`（侧边栏与内嵌输入台调用说明）与 `hakimi-persona`（“哈基米 / 本基米”称呼与默认小猫形象规则）。
- **免 Python · 纯内置 Node 零外部依赖**：服务端 [christmas_server.mjs](bin/christmas_server.mjs) 仅使用 Node.js 标准内置模块，[mcp_config.json](mcp_config.json) 直接声明 `"command": "node"`，在 **macOS / Windows / Linux** 下均自动复用 Antigravity 桌面端内置 Node 运行时（即使系统未安装 Node 或 Python 也能解压即用）；前端 UI 完全自包含于单个 [app.html](ui/app.html) 中。

## 安装方式（macOS / Windows / Linux 通用）

### 方式一：通过 Antigravity CLI 一键安装（推荐）

```bash
agy plugin install https://github.com/kuochenwoo/agy-christmas-mcp
```

### 方式二：直接克隆到插件目录（免脚本、方便随时 `git pull` 同步）

- **macOS / Linux**：
  ```bash
  mkdir -p ~/.gemini/config/plugins
  git clone https://github.com/kuochenwoo/agy-christmas-mcp.git ~/.gemini/config/plugins/christmas-chat
  ```
- **Windows (PowerShell)**：
  ```powershell
  New-Item -ItemType Directory -Force -Path "$HOME\.gemini\config\plugins" | Out-Null
  git clone https://github.com/kuochenwoo/agy-christmas-mcp.git "$HOME\.gemini\config\plugins\christmas-chat"
  ```

### 方式三：本地开发覆盖安装脚本（自动保留历史记录 `.data/state.json`）

- **macOS / Linux**：`bash install.sh`
- **Windows**：双击 [install.bat](install.bat) 或运行 `powershell -ExecutionPolicy Bypass -File .\install.ps1`

## 发行包打包

若在装有 Node.js 的开发机上构建离线通用发行包（`.tar.gz` / `.zip` / `SHA256SUMS.txt`）：

```bash
node scripts/pack-release.mjs
```

## 目录结构

```text
agy-christmas-mcp/
├── plugin.json                 # Antigravity 插件清单（符合官方 v1 Schema）
├── mcp_config.json             # 跨平台纯内置 Node MCP 配置（command: "node"）
├── AGENTS.md                   # 仓库开发与自动推送 GitHub 规则
├── install.sh                  # macOS / Linux 覆盖安装脚本（纯 Node）
├── install.ps1                 # Windows PowerShell 覆盖安装脚本（纯 Node）
├── install.bat                 # Windows 双击安装入口
├── scripts/
│   └── pack-release.mjs        # 零依赖跨平台发行打包脚本（生成 .tar.gz / .zip）
├── bin/
│   └── christmas_server.mjs    # 零依赖原生 Node.js Stdio JSON-RPC MCP 服务端
├── ui/
│   └── app.html                # 单文件自包含界面（工作 / 休闲双模式 + 数字时钟）
├── assets/                     # 插件图标与角色透明素材（小猫 + Gemini-chan）
└── skills/                     # 插件内置技能（christmas-composer、hakimi-persona）
```
