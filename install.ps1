#Requires -Version 5.1
param(
    [ValidateSet('auto', 'node', 'python')]
    [string]$Runtime = 'auto',
    [switch]$UsePython
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($UsePython) {
    $Runtime = 'python'
}

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$PluginName = 'christmas-chat'
$TargetDir = Join-Path (Join-Path (Join-Path (Join-Path $env:USERPROFILE '.gemini') 'config') 'plugins') $PluginName

function Copy-TreeInPlace {
    param([string]$SourceDir, [string]$DestDir)
    [System.IO.Directory]::CreateDirectory($DestDir) | Out-Null
    foreach ($entry in [System.IO.Directory]::GetFileSystemEntries($SourceDir)) {
        $name = [System.IO.Path]::GetFileName($entry)
        if ($name -eq '.DS_Store' -or $name -eq 'Thumbs.db' -or $name -eq 'desktop.ini' -or $name -eq '__pycache__') {
            continue
        }
        $dst = Join-Path $DestDir $name
        if ([System.IO.Directory]::Exists($entry)) {
            Copy-TreeInPlace -SourceDir $entry -DestDir $dst
        } else {
            if ([System.IO.File]::Exists($dst)) {
                try { [System.IO.File]::SetAttributes($dst, [System.IO.FileAttributes]::Normal) } catch {}
            }
            [System.IO.File]::Copy($entry, $dst, $true)
        }
    }
}

function Find-NodeExe {
    $nodeCmd = Get-Command 'node.exe' -ErrorAction SilentlyContinue
    if ($nodeCmd) {
        try {
            & $nodeCmd.Source -e "process.exit(Number(process.versions.node.split('.')[0]) >= 18 ? 0 : 1)" 2>$null
            if ($LASTEXITCODE -eq 0) { return $nodeCmd.Source }
        } catch {
            return $null
        }
    }
    return $null
}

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
    if (-not [string]::IsNullOrWhiteSpace($env:CHRISTMAS_CHAT_PYTHON)) {
        $found = Test-RealPython -ExePath $env:CHRISTMAS_CHAT_PYTHON
        if ($found) { return $found }
    }

    $pyCmd = Get-Command 'py.exe' -ErrorAction SilentlyContinue
    if ($pyCmd) {
        $found = Test-RealPython -ExePath $pyCmd.Source -PrefixArgs @('-3')
        if ($found) { return $found }
    }

    foreach ($name in @('python.exe', 'python3.exe')) {
        $cmds = Get-Command $name -All -ErrorAction SilentlyContinue
        if ($cmds) {
            foreach ($c in $cmds) {
                $found = Test-RealPython -ExePath $c.Source
                if ($found) { return $found }
            }
        }
    }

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

$NodeExe = Find-NodeExe
$PythonExe = $null
$SelectedRuntime = $Runtime

if ($Runtime -eq 'auto') {
    if ($NodeExe) {
        $SelectedRuntime = 'node'
    } else {
        $PythonExe = Find-RealPython
        if ($PythonExe) {
            $SelectedRuntime = 'python'
        } else {
            $SelectedRuntime = 'node'
        }
    }
} elseif ($Runtime -eq 'python') {
    $PythonExe = Find-RealPython
    if (-not $PythonExe) {
        Write-Error "Python 3.8+ was not found on this machine. Install Python 3 or run with -Runtime node."
        exit 1
    }
}

Write-Host "==> Installing Antigravity plugin '$PluginName' (Windows, runtime=$SelectedRuntime)"
Write-Host "    Source: $ScriptDir"
Write-Host "    Target: $TargetDir"

if ($SelectedRuntime -eq 'python') {
    $PyVer = & $PythonExe --version 2>&1
    Write-Host "==> Detected Python: $PythonExe ($PyVer)"
} elseif ($NodeExe) {
    $NodeVer = & $NodeExe --version 2>&1
    Write-Host "==> Detected Node.js: $NodeExe ($NodeVer)"
} else {
    Write-Host "==> Neither system Node.js 18+ nor Python 3.8+ found on PATH (using Antigravity bundled Node.js)."
}

[System.IO.Directory]::CreateDirectory($TargetDir) | Out-Null

# Sync plugin payload in-place (works even while Antigravity watches target folders, preserves .data\state.json)
foreach ($item in @('plugin.json', 'README.md', 'assets', 'bin', 'skills', 'ui')) {
    $srcPath = Join-Path $ScriptDir $item
    $dstPath = Join-Path $TargetDir $item
    if ([System.IO.Directory]::Exists($srcPath)) {
        Copy-TreeInPlace -SourceDir $srcPath -DestDir $dstPath
        # Clean up any stray nested directory left by older PowerShell versions
        $nestedDup = Join-Path $dstPath $item
        if ([System.IO.Directory]::Exists($nestedDup)) {
            try { [System.IO.Directory]::Delete($nestedDup, $true) } catch {}
        }
    } elseif ([System.IO.File]::Exists($srcPath)) {
        if ([System.IO.File]::Exists($dstPath)) {
            try { [System.IO.File]::SetAttributes($dstPath, [System.IO.FileAttributes]::Normal) } catch {}
        }
        [System.IO.File]::Copy($srcPath, $dstPath, $true)
    }
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$mcpConfigPath = Join-Path $TargetDir 'mcp_config.json'

if ($SelectedRuntime -eq 'python') {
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
    [System.IO.File]::WriteAllText($mcpConfigPath, $jsonText, $utf8NoBom)
    Write-Host "==> Wrote Windows Python MCP config: $mcpConfigPath"
} else {
    $mcpConfig = [ordered]@{
        mcpServers = [ordered]@{
            composer = [ordered]@{
                command = 'node'
                args = @(
                    '${PLUGIN_ROOT}/bin/christmas_server.mjs',
                    '--data_dir=${PLUGIN_DATA}'
                )
            }
        }
    }
    $jsonText = ($mcpConfig | ConvertTo-Json -Depth 6) + "`n"
    [System.IO.File]::WriteAllText($mcpConfigPath, $jsonText, $utf8NoBom)
    Write-Host "==> Wrote cross-platform Node.js MCP config: $mcpConfigPath"
}

# Verify all required plugin files are present
$requiredFiles = @(
    'plugin.json',
    'mcp_config.json',
    'bin\christmas_server.mjs',
    'bin\christmas_server.py',
    'ui\app.html',
    'assets\avatar_icon.png',
    'skills\christmas-composer\SKILL.md',
    'skills\hakimi-persona\SKILL.md'
)
foreach ($rel in $requiredFiles) {
    $full = Join-Path $TargetDir $rel
    if (-not [System.IO.File]::Exists($full)) {
        Write-Error "Installation verification failed: missing required file '$full'"
        exit 1
    }
}
Write-Host "==> Verified plugin payload files (8/8 present)."

if ($SelectedRuntime -eq 'python') {
    Write-Host "==> Running Python MCP server smoke test..."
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
    print(f"    Smoke test passed (runtime=python, tools={tools}, ui_bytes={html_len})")
'@
    $serverPy = Join-Path (Join-Path $TargetDir 'bin') 'christmas_server.py'
    & $PythonExe -X utf8 -B -c $smokeCode $PythonExe $serverPy
    if ($LASTEXITCODE -ne 0) {
        Write-Error "MCP server smoke test failed."
        exit 1
    }
} elseif ($NodeExe) {
    Write-Host "==> Running Node.js MCP server smoke test..."
    $smokeJs = @'
const { spawnSync } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

const serverPath = process.argv[1];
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
  const lines = proc.stdout.trim().split(/\r?\n/).filter(Boolean).map((l) => JSON.parse(l));
  if (lines.length !== 3) throw new Error(`Expected 3 responses, got ${lines.length}`);
  const tools = lines[1].result.tools.map((t) => t.name);
  const htmlLen = lines[2].result.contents[0].text.length;
  if (!tools.includes("open_christmas_composer")) throw new Error(`Missing tool: ${tools}`);
  if (htmlLen <= 10000) throw new Error(`Unexpectedly small UI bundle: ${htmlLen}`);
  console.log(`    Smoke test passed (runtime=node, tools=${JSON.stringify(tools)}, ui_bytes=${htmlLen})`);
} finally {
  fs.rmSync(tmpDir, { recursive: true, force: true });
}
'@
    $serverMjs = Join-Path (Join-Path $TargetDir 'bin') 'christmas_server.mjs'
    & $NodeExe -e $smokeJs $serverMjs
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Node.js MCP server smoke test failed."
        exit 1
    }
} else {
    Write-Host "==> Skipping CLI smoke test (no system node.exe on PATH); Antigravity's bundled Node.js will launch christmas_server.mjs."
}

Write-Host ""
Write-Host "Done! Installed to: $TargetDir" -ForegroundColor Green
Write-Host "Next steps:"
Write-Host "  1. In Antigravity, open Customizations -> Installed -> christmas-chat -> MCP -> Restart (or restart Antigravity)."
Write-Host "  2. Click '+' in the right side pane and select '哈基米输入台', or ask Hakimi to open it."
