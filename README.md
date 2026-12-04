# 哈基米输入台 (`christmas-chat`)

为 Antigravity 打造的跨平台自定义输入工作台（MCP App 插件），原生兼容 **macOS / Windows / Linux**，支持**工作 / 休闲双模式切换**。

## 主要功能

- **工作模式（默认）**：中性灰蓝专业配色与低调坐姿小猫形象，保留轻柔可开关的飘雪特效，静音打字音效并隐藏节日装饰，为 AI4S 科研与代码工程快捷模板留出更大空间。
- **休闲模式**：一键切换回原有三套淡雅毛玻璃皮肤（星雾、山茶、松茶）、Gemini-chan 雪夜互动微景窗、八音盒、圣诞倒计时与星光信笺落款。
- **内置技能**：随插件一起打包 `christmas-composer`（侧边栏与内嵌输入台调用说明）与 `hakimi-persona`（“哈基米 / 本基米”称呼与默认小猫形象规则）。
- **零依赖原生跨平台**：默认服务端 [christmas_server.mjs](bin/christmas_server.mjs) 仅使用 Node.js 标准内置模块，在 [mcp_config.json](mcp_config.json) 中配置 `"command": "node"`，可直接复用 Antigravity 内置 Node.js 运行时（macOS / Windows / Linux 无需额外安装 Python 或 npm 依赖）；UI 资源完全内联在单个 [app.html](ui/app.html) 中。

## 安装方式（macOS / Windows / Linux）

### 方式一：通过 Antigravity CLI 一键安装（推荐）

在任意平台终端直接执行：

```bash
agy plugin install https://github.com/kuochenwoo/agy-christmas-mcp
```

由于插件清单 [plugin.json](plugin.json) 与默认 [mcp_config.json](mcp_config.json) 已完全跨平台化，安装后无需任何额外配置即可在 macOS、Windows 和 Linux 上直接使用。

### 方式二：拉取仓库后运行安装脚本

#### macOS / Linux

```bash
git clone https://github.com/kuochenwoo/agy-christmas-mcp.git
cd agy-christmas-mcp
bash install.sh
```

脚本会自动检测本机可用的运行环境（优先使用已验证的 Node.js 18+，未安装时自动切换为 Python 3.8+ 并通过冒烟测试），将插件安装到 `~/.gemini/config/plugins/christmas-chat/`（也可传 `--node` 或 `--python` 强制指定）。

#### Windows

1. 拉取或下载本仓库后，直接双击 [install.bat](install.bat)；
2. 或在 PowerShell 中进入本目录并运行：

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

脚本会自动检测本机已验证的 Node.js 18+ 或 Python 3.8+（无交互弹窗覆盖安装，自动保留 `.data/state.json`），将插件复制到 `%USERPROFILE%\.gemini\config\plugins\christmas-chat\` 并写入对应的无 BOM UTF-8 `mcp_config.json` 与执行冒烟测试（也可传 `-Runtime node` 或 `-Runtime python` 强制指定）。

> 重复运行安装脚本升级插件时，原有保存的发送记录与自定义收藏（`.data/state.json`）会保留。

### 方式三：手动安装

直接将本仓库目录复制到 Antigravity 插件目录即可，无需修改根目录的 [mcp_config.json](mcp_config.json)：

- macOS / Linux：`~/.gemini/config/plugins/christmas-chat/`
- Windows：`%USERPROFILE%\.gemini\config\plugins\christmas-chat\`
- 单项目工作区级：`<workspace>/.agents/plugins/christmas-chat/`

## 使用方法

1. 安装完成后打开 Antigravity（若已在运行，在 **Customizations → Installed** 中重新加载 `christmas-chat` 或重启应用）。
2. 在对话右侧边栏顶部点击 `+`，选择 **哈基米输入台**；或直接在对话中让哈基米调用 `open_christmas_composer` / `show_inline_christmas_composer`（支持参数 `mode: "work" | "casual"`）。
3. 在面板顶部可一键切换 `工作` / `休闲` 与 `飘雪` 开关。

## 目录结构

```text
agy-christmas-mcp/
├── plugin.json                 # Antigravity 插件清单（符合官方 v1 Schema）
├── mcp_config.json             # 跨平台默认 MCP 配置（command: "node"）
├── install.sh                  # macOS / Linux 一键安装与自检脚本
├── install.ps1                 # Windows PowerShell 一键安装与自检脚本
├── install.bat                 # Windows 双击安装入口
├── configs/
│   ├── mcp_config.node.json    # 跨平台 Node.js MCP 配置模板（默认）
│   ├── mcp_config.macos.json   # macOS / Linux Python 备用配置模板
│   └── mcp_config.windows.json # Windows Python 备用配置模板
├── bin/
│   ├── christmas_server.mjs    # 零依赖跨平台 Node.js Stdio JSON-RPC MCP 服务端（默认）
│   ├── christmas_server.py     # 零依赖 Python 3.8+ Stdio MCP 服务端（备用）
│   ├── run_server.sh           # macOS / Linux Python 备用启动脚本
│   └── run_server.cmd          # Windows Python 备用启动脚本
├── ui/
│   └── app.html                # 自包含 MCP App 界面（工作 / 休闲双模式）
├── assets/                     # 插件图标与角色透明素材
└── skills/                     # 插件内置技能（christmas-composer、hakimi-persona）
```

## 跨平台同步提示

- 仓库内已提供 `.gitattributes` 与 `.gitignore`，确保 `.mjs`/`.sh`/`.py`/`.json` 保持 LF 换行，`.bat`/`.cmd`/`.ps1` 保持 CRLF 换行，并自动忽略 `.DS_Store`、`__pycache__` 与本地运行状态。
- 如使用备用 Python 模式且机器上存在多个 Python 环境，可设置环境变量 `CHRISTMAS_CHAT_PYTHON` 指向目标 `python3` 或 `python.exe` 后再运行安装脚本。
