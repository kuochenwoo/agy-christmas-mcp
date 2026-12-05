#Requires -Version 5.1
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$PluginName = 'christmas-chat'
$TargetDir = Join-Path (Join-Path (Join-Path (Join-Path $env:USERPROFILE '.gemini') 'config') 'plugins') $PluginName

function Copy-TreeInPlace {
    param([string]$SourceDir, [string]$DestDir)
    [System.IO.Directory]::CreateDirectory($DestDir) | Out-Null
    foreach ($entry in [System.IO.Directory]::GetFileSystemEntries($SourceDir)) {
        $name = [System.IO.Path]::GetFileName($entry)
        if ($name -eq '.DS_Store' -or $name -eq 'Thumbs.db' -or $name -eq 'desktop.ini') {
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

Write-Host "==> Installing Antigravity plugin '$PluginName' (Windows, pure built-in Node runtime)"
Write-Host "    Source: $ScriptDir"
Write-Host "    Target: $TargetDir"

[System.IO.Directory]::CreateDirectory($TargetDir) | Out-Null

# Clean up legacy Python / old server files from earlier versions while preserving .data\state.json
$TargetBin = Join-Path $TargetDir 'bin'
foreach ($stale in @('christmas_server.py', 'run_server.sh', 'run_server.cmd', 'server.mjs')) {
    $stalePath = Join-Path $TargetBin $stale
    if ([System.IO.File]::Exists($stalePath)) {
        try { [System.IO.File]::Delete($stalePath) } catch {}
    }
}

# Sync plugin payload in-place (preserves .data\state.json)
foreach ($item in @('plugin.json', 'mcp_config.json', 'README.md', 'assets', 'bin', 'skills', 'themes', 'ui')) {
    $srcPath = Join-Path $ScriptDir $item
    $dstPath = Join-Path $TargetDir $item
    if ([System.IO.Directory]::Exists($srcPath)) {
        Copy-TreeInPlace -SourceDir $srcPath -DestDir $dstPath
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

$requiredFiles = @(
    'plugin.json',
    'mcp_config.json',
    'bin\christmas_server.mjs',
    'ui\app.html',
    'assets\avatar_icon.png',
    'skills\christmas-composer\SKILL.md',
    'skills\hakimi-persona\SKILL.md',
    'themes\hakimi-aurora-starlight-dark.json',
    'themes\hakimi-work-slate-light.json'
)
foreach ($rel in $requiredFiles) {
    $full = Join-Path $TargetDir $rel
    if (-not [System.IO.File]::Exists($full)) {
        Write-Error "Installation verification failed: missing required file '$full'"
        exit 1
    }
}
Write-Host "==> Verified plugin payload files (9/9 present)."

$nodeCmd = Get-Command 'node.exe' -ErrorAction SilentlyContinue
if ($nodeCmd) {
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
    & $nodeCmd.Source -e $smokeJs $serverMjs
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Node.js MCP server smoke test failed."
        exit 1
    }
} else {
    Write-Host "==> No system node.exe on PATH; Antigravity's built-in Node runtime will launch christmas_server.mjs automatically."
}

Write-Host ""
Write-Host "Done! Installed to: $TargetDir" -ForegroundColor Green
Write-Host "Open Antigravity -> Side Pane (+) -> '哈基米输入台' to start using it."
