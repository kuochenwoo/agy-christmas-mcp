#Requires -Version 5.1
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$PluginName = 'christmas-chat'
$TargetDir = Join-Path (Join-Path (Join-Path (Join-Path $env:USERPROFILE '.gemini') 'config') 'plugins') $PluginName

Write-Host "==> Installing Antigravity plugin '$PluginName' (Windows)"
Write-Host "    Source: $ScriptDir"
Write-Host "    Target: $TargetDir"

function Test-RealPython {
    param([string]$ExePath, [string[]]$PrefixArgs = @())
    if ([string]::IsNullOrWhiteSpace($ExePath)) { return $null }
    if ($ExePath -like '*\WindowsApps\*') { return $null }
    try {
        $argsList = @()
        if ($PrefixArgs.Count -gt 0) { $argsList += $PrefixArgs }
        $argsList += @('-c', 'import sys; print(sys.executable if sys.version_info >= (3, 8) else "")')
        $out = & $ExePath @argsList 2>$null
        if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($out)) {
            $resolved = ($out | Select-Object -First 1).Trim()
            if ((Test-Path -LiteralPath $resolved) -and ($resolved -notlike '*\WindowsApps\*')) {
                return $resolved
            }
        }
    } catch {
        return $null
    }
    return $null
}

function Find-RealPython {
    # 1. Explicit override via environment variable
    if (-not [string]::IsNullOrWhiteSpace($env:CHRISTMAS_CHAT_PYTHON)) {
        $found = Test-RealPython -ExePath $env:CHRISTMAS_CHAT_PYTHON
        if ($found) { return $found }
    }

    # 2. Official Windows Python Launcher (py -3)
    $pyCmd = Get-Command 'py.exe' -ErrorAction SilentlyContinue
    if ($pyCmd) {
        $found = Test-RealPython -ExePath $pyCmd.Source -PrefixArgs @('-3')
        if ($found) { return $found }
    }

    # 3. python / python3 on PATH (excluding Microsoft Store WindowsApps stubs)
    foreach ($name in @('python.exe', 'python3.exe')) {
        $cmds = Get-Command $name -All -ErrorAction SilentlyContinue
        if ($cmds) {
            foreach ($c in $cmds) {
                $found = Test-RealPython -ExePath $c.Source
                if ($found) { return $found }
            }
        }
    }

    # 4. Common Python & Conda install directories on Windows
    $candidates = @(
        (Join-Path $env:USERPROFILE 'anaconda3\python.exe'),
        (Join-Path $env:USERPROFILE 'miniconda3\python.exe'),
        (Join-Path $env:USERPROFILE 'miniforge3\python.exe'),
        'C:\ProgramData\anaconda3\python.exe',
        'C:\ProgramData\miniconda3\python.exe'
    )
    $localPyRoot = Join-Path $env:LOCALAPPDATA 'Programs\Python'
    if (Test-Path -LiteralPath $localPyRoot) {
        Get-ChildItem -LiteralPath $localPyRoot -Directory -Filter 'Python3*' -ErrorAction SilentlyContinue |
            Sort-Object Name -Descending |
            ForEach-Object { $candidates += (Join-Path $_.FullName 'python.exe') }
    }
    Get-ChildItem -LiteralPath 'C:\' -Directory -Filter 'Python3*' -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending |
        ForEach-Object { $candidates += (Join-Path $_.FullName 'python.exe') }

    foreach ($cand in $candidates) {
        if (Test-Path -LiteralPath $cand) {
            $found = Test-RealPython -ExePath $cand
            if ($found) { return $found }
        }
    }
    return $null
}

$PythonExe = Find-RealPython
if (-not $PythonExe) {
    Write-Error "Python 3.8+ was not found on this machine. Install Python 3 from https://www.python.org/downloads/ (check 'Add python.exe to PATH') and run this installer again."
    exit 1
}

$PyVer = & $PythonExe --version 2>&1
Write-Host "==> Detected Python: $PythonExe ($PyVer)"

if (-not (Test-Path -LiteralPath $TargetDir)) {
    New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
}

# Copy plugin payload cleanly while preserving any existing .data\state.json
foreach ($item in @('plugin.json', 'README.md', 'assets', 'bin', 'skills', 'ui')) {
    $srcPath = Join-Path $ScriptDir $item
    $dstPath = Join-Path $TargetDir $item
    if (Test-Path -LiteralPath $srcPath) {
        if (Test-Path -LiteralPath $dstPath) {
            Remove-Item -LiteralPath $dstPath -Recurse -Force
        }
        Copy-Item -LiteralPath $srcPath -Destination $dstPath -Recurse -Force
    }
}

# Remove stray cache or metadata files
Get-ChildItem -LiteralPath $TargetDir -Recurse -Force -Include '.DS_Store', 'Thumbs.db' -ErrorAction SilentlyContinue |
    Remove-Item -Force -ErrorAction SilentlyContinue
Get-ChildItem -LiteralPath $TargetDir -Recurse -Force -Directory -Filter '__pycache__' -ErrorAction SilentlyContinue |
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue

# Write Windows-native mcp_config.json (UTF-8 without BOM) using exact resolved python.exe
$mcpConfig = [ordered]@{
    mcpServers = [ordered]@{
        composer = [ordered]@{
            command = $PythonExe
            args = @(
                '-X',
                'utf8',
                '-u',
                '${PLUGIN_ROOT}/bin/christmas_server.py',
                '--data_dir=${PLUGIN_DATA}'
            )
            env = [ordered]@{
                PYTHONUTF8 = '1'
                PYTHONUNBUFFERED = '1'
            }
        }
    }
}

$jsonText = ($mcpConfig | ConvertTo-Json -Depth 6) + "`n"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$mcpConfigPath = Join-Path $TargetDir 'mcp_config.json'
[System.IO.File]::WriteAllText($mcpConfigPath, $jsonText, $utf8NoBom)

Write-Host "==> Wrote Windows MCP config: $mcpConfigPath"
Write-Host "==> Running MCP server smoke test..."

$smokeCode = @'
import json, subprocess, sys, tempfile
from pathlib import Path

py_exe = sys.argv[1]
server_py = Path(sys.argv[2])

with tempfile.TemporaryDirectory() as td:
    reqs = [
        {"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {"protocolVersion": "2025-03-26"}},
        {"jsonrpc": "2.0", "id": 2, "method": "tools/list", "params": {}},
        {"jsonrpc": "2.0", "id": 3, "method": "resources/read", "params": {"uri": "ui://christmas-chat/app.html"}},
    ]
    proc = subprocess.run(
        [py_exe, "-X", "utf8", "-u", str(server_py), f"--data_dir={td}"],
        input="\n".join(json.dumps(r) for r in reqs) + "\n",
        capture_output=True,
        text=True,
        encoding="utf-8",
        timeout=10,
        check=True,
    )
    lines = [json.loads(line) for line in proc.stdout.strip().splitlines() if line.strip()]
    assert len(lines) == 3, f"Expected 3 responses, got {len(lines)}"
    tools = [t["name"] for t in lines[1]["result"]["tools"]]
    html_len = len(lines[2]["result"]["contents"][0]["text"])
    assert "open_christmas_composer" in tools, f"Missing expected tool: {tools}"
    assert html_len > 10000, f"Unexpectedly small UI bundle: {html_len}"
    print(f"    Smoke test passed (tools={tools}, ui_bytes={html_len})")
'@

$serverPy = Join-Path (Join-Path $TargetDir 'bin') 'christmas_server.py'
& $PythonExe -X utf8 -B -c $smokeCode $PythonExe $serverPy
if ($LASTEXITCODE -ne 0) {
    Write-Error "MCP server smoke test failed."
    exit 1
}

Write-Host ""
Write-Host "Done! Installed to: $TargetDir" -ForegroundColor Green
Write-Host "Next steps:"
Write-Host "  1. Open Antigravity (or reload plugins / restart if it was already running)."
Write-Host "  2. Click '+' in the right side pane and select '哈基米输入台', or ask Hakimi to open it."
