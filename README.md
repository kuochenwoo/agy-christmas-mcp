# 哈基米输入台 (`christmas-chat`)

为 Antigravity 打造的跨平台自定义输入工作台（MCP App 插件），兼容 **macOS** 与 **Windows**，支持**工作 / 休闲双模式切换**。

## 主要功能

- **工作模式（默认）**：中性灰蓝专业配色与低调坐姿小猫形象，保留轻柔可开关的飘雪特效，静音打字音效并隐藏节日装饰，为 AI4S 科研与代码工程快捷模板留出更大空间。
- **休闲模式**：一键切换回原有三套淡雅毛玻璃皮肤（星雾、山茶、松茶）、Gemini-chan 雪夜互动微景窗、八音盒、圣诞倒计时与星光信笺落款。
- **内置技能**：随插件一起打包 `christmas-composer`（侧边栏与内嵌输入台调用说明）与 `hakimi-persona`（“哈基米 / 本基米”称呼与默认小猫形象规则）。
- **零第三方依赖**：服务端 [christmas_server.py](bin/christmas_server.py) 仅依赖 Python 3.8+ 标准库，UI 资源完全内联在单个 [app.html](ui/app.html) 中。

## 安装方式（macOS / Windows）

前置条件：本机已安装 **Python 3.8 或更高版本**（支持系统 Python、Homebrew、官方 Python 安装包、Anaconda / Miniconda）。

### macOS / Linux

在终端进入本目录并运行：

```bash
bash install.sh
```

脚本会自动检测可用的 Python 3.8+，将插件复制到 `~/.gemini/config/plugins/christmas-chat/`，写入 macOS/Linux 启动配置，并执行一次 MCP JSON-RPC 冒烟测试。

### Windows

任选以下一种方式：

1. 直接双击 [install.bat](install.bat)。
2. 或在 PowerShell 中进入本目录并运行：

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

脚本会自动跳过 Windows Microsoft Store 的空壳 `python.exe` 占位符，定位真实的 Python 3.8+ 解释器路径，将插件复制到 `%USERPROFILE%\.gemini\config\plugins\christmas-chat\`，写入无 BOM 的 UTF-8 `mcp_config.json`（直接调用解析到的 `python.exe`，避免弹窗和路径空格转义问题），并执行一次 MCP JSON-RPC 冒烟测试。

> 重复运行安装脚本升级插件时，原有保存的发送记录与自定义收藏（`.data/state.json`）会保留。

### 手动安装（可选）

如果直接把本目录复制到 Antigravity 插件目录，只需按系统选用对应的 MCP 启动配置覆盖根目录的 `mcp_config.json`：

- macOS / Linux：目标目录 `~/.gemini/config/plugins/christmas-chat/`，使用 [configs/mcp_config.macos.json](configs/mcp_config.macos.json)，并运行 `chmod +x bin/run_server.sh bin/christmas_server.py`。
- Windows：目标目录 `%USERPROFILE%\.gemini\config\plugins\christmas-chat\`，使用 [configs/mcp_config.windows.json](configs/mcp_config.windows.json)（会通过 [bin/run_server.cmd](bin/run_server.cmd) 自动查找 `py -3`、`python` 或 Anaconda）。

## 使用方法

1. 安装完成后打开 Antigravity（若已在运行，在插件页重新加载 `christmas-chat` 或重启应用）。
2. 在对话右侧边栏顶部点击 `+`，选择 **哈基米输入台**；或直接在对话中让哈基米调用 `open_christmas_composer` / `show_inline_christmas_composer`（支持参数 `mode: "work" | "casual"`）。
3. 在面板顶部可一键切换 `工作` / `休闲` 与 `飘雪` 开关。

## 目录结构

```text
agy-christmas-mcp/
├── plugin.json                 # Antigravity 插件清单
├── mcp_config.json             # 默认 MCP 配置（安装脚本会按系统自动写入对应版本）
├── install.sh                  # macOS / Linux 一键安装与自检脚本
├── install.ps1                 # Windows PowerShell 一键安装与自检脚本
├── install.bat                 # Windows 双击安装入口
├── configs/
│   ├── mcp_config.macos.json   # macOS / Linux 配置模板
│   └── mcp_config.windows.json # Windows 配置模板
├── bin/
│   ├── christmas_server.py     # 零依赖 Python Stdio JSON-RPC MCP 服务端
│   ├── run_server.sh           # macOS / Linux 启动脚本
│   └── run_server.cmd          # Windows 启动脚本
├── ui/
│   └── app.html                # 自包含 MCP App 界面（工作 / 休闲双模式）
├── assets/                     # 插件图标与角色透明素材
└── skills/                     # 插件内置技能（christmas-composer、hakimi-persona）
```

## 跨平台同步提示

- 如需通过 Git 在 Mac 与 Windows 之间同步，仓库内已提供 `.gitattributes` 与 `.gitignore`，确保 `.sh` 始终保持 LF 换行、`.bat`/`.cmd`/`.ps1` 保持 CRLF 换行，并自动忽略 `.DS_Store`、`__pycache__` 与本地运行状态。
- 如机器上存在多个 Python 环境且希望固定指定解释器，可设置环境变量 `CHRISTMAS_CHAT_PYTHON` 指向目标 `python3` 或 `python.exe` 后再运行安装脚本。
