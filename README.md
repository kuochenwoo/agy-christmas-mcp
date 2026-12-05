# 哈基米输入台 (`christmas-chat` v1.6.0)

为 Google Antigravity 打造的跨平台自定义输入工作台与**官方原生主题插件**，原生兼容 **macOS / Windows / Linux**，支持**工作 / 休闲双模式切换**，采用**免 Python 的纯内置 Node 零依赖打包架构**与**官方零 CDP `themes/*.json` 主题协议**。

## ✨ 主要功能

- **官方原生 5 套恬静客户端主题（Antigravity `2.37+` / `2.38+`）**：无需 CDP 注入或修改安装包，直接在 **Settings → Appearance（外观设置）** 中即可将整个 Antigravity 主窗口、侧边栏、代码块高亮与聊天背景换上配套皮肤（停用插件自动无损还原）：

  | 主题名称 | 模式 | 主色调 | 壁纸微纹理 |
  | :--- | :---: | :---: | :---: |
  | **Hakimi Work Slate (工作简约浅)** | `light` | `#476C8A` | 纯净纸面 |
  | **Hakimi Work Slate Dark (工作简约深)** | `dark` | `#5E89AD` | 纯净暗灰 |
  | **Hakimi Starlight Aurora (星雾双子深)** | `dark` | `#7F8CE3` | 星夜极光四芒星 |
  | **Hakimi Frost Camellia (初雪山茶浅)** | `light` | `#B86B84` | 初雪薄粉水彩雾 |
  | **Hakimi Pine Mist Tea (松烟白茶浅)** | `light` | `#4A7E68` | 松烟白茶微雪雾 |

- **工作 / 休闲双模式侧边栏输入台**：
  - **工作模式（默认）**：中性灰蓝专业配色、主题匹配数字时钟与低调坐姿小猫形象，专注 AI4S 科研与代码工程快捷模板。
  - **休闲模式**：三套淡雅毛玻璃皮肤（星雾、山茶、松茶）、Gemini-chan 雪夜互动微景窗、数字时钟、八音盒、圣诞倒计时与星光信笺落款。
- **内置技能**：随插件打包 `christmas-composer` 与 `hakimi-persona`（“哈基米 / 本基米”称呼与默认形象规则）。
- **免 Python · 纯内置 Node 零外部依赖**：服务端 [christmas_server.mjs](bin/christmas_server.mjs) 仅使用 Node.js 标准内置模块，[mcp_config.json](mcp_config.json) 直接声明 `"command": "node"`，自动复用 Antigravity 内置 Node 运行时；前端 UI 自包含于单个 [app.html](ui/app.html) 中。

## 🚀 安装与同步（macOS / Windows / Linux 通用）

### 方式一：通过 Antigravity CLI 一键安装（推荐）

```bash
agy plugin install https://github.com/kuochenwoo/agy-christmas-mcp
```

### 方式二：直接克隆到插件目录（方便随时 `git pull` 同步）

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

### 方式三：本地覆盖安装脚本（保留历史记录 `.data/state.json`）

- **macOS / Linux**：`bash install.sh`
- **Windows**：双击 [install.bat](install.bat) 或运行 `powershell -ExecutionPolicy Bypass -File .\install.ps1`

## 📦 发行包打包

```bash
node scripts/pack-release.mjs
```

## 📁 目录结构

```text
agy-christmas-mcp/
├── plugin.json                 # Antigravity 插件清单（v1.6.0）
├── mcp_config.json             # 跨平台纯内置 Node MCP 配置（command: "node"）
├── AGENTS.md                   # 仓库开发与自动推送 GitHub 规则
├── install.sh / install.ps1    # 跨平台覆盖安装脚本（纯 Node）
├── scripts/
│   └── pack-release.mjs        # 零依赖跨平台发行打包脚本（.tar.gz / .zip）
├── themes/                     # 5 套官方原生 PluginThemeItem 主题（18 seeds + 18 syntax + wallpapers）
├── bin/
│   └── christmas_server.mjs    # 零依赖原生 Node.js Stdio JSON-RPC MCP 服务端
├── ui/
│   └── app.html                # 单文件自包含界面（工作 / 休闲双模式 + 数字时钟）
├── assets/                     # 插件图标、角色透明素材与淡雅微纹理壁纸
└── skills/                     # 插件内置技能（christmas-composer、hakimi-persona）
```
