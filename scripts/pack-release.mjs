#!/usr/bin/env node
/**
 * Portable Pure-Node Release Packager (inspired by Amark's pack-release.mjs).
 * Produces self-contained `release/christmas-chat` + `.tar.gz` + `.zip` + `SHA256SUMS.txt`
 * compatible out-of-the-box with Antigravity's built-in Node runtime on macOS, Windows, and Linux.
 */

import crypto from "node:crypto";
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const rootDir = path.resolve(__dirname, "..");
const manifest = JSON.parse(fs.readFileSync(path.join(rootDir, "plugin.json"), "utf8"));
const version = manifest.version;

const releaseRoot = path.join(rootDir, "release");
const pluginDir = path.join(releaseRoot, "christmas-chat");

fs.rmSync(releaseRoot, { recursive: true, force: true });
fs.mkdirSync(pluginDir, { recursive: true });

const PAYLOAD_ITEMS = [
  "plugin.json",
  "mcp_config.json",
  "README.md",
  "assets",
  "bin",
  "skills",
  "themes",
  "ui"
];

for (const item of PAYLOAD_ITEMS) {
  const src = path.join(rootDir, item);
  const dst = path.join(pluginDir, item);
  fs.cpSync(src, dst, {
    recursive: true,
    filter: (sourcePath) => {
      const base = path.basename(sourcePath);
      return base !== ".DS_Store" && base !== "Thumbs.db" && !base.includes(".tmp.");
    }
  });
}

const archiveBase = `christmas-chat-v${version}`;
const tarName = `${archiveBase}.tar.gz`;
const zipName = `${archiveBase}.zip`;
const tarPath = path.join(releaseRoot, tarName);
const zipPath = path.join(releaseRoot, zipName);

const cleanEnv = { ...process.env, COPYFILE_DISABLE: "1" };
execFileSync("tar", ["-czf", tarPath, "-C", releaseRoot, "christmas-chat"], { env: cleanEnv });

function createZipCrossPlatform() {
  if (process.platform !== "win32") {
    try {
      execFileSync("zip", ["-qrX", zipPath, "christmas-chat"], { cwd: releaseRoot, env: cleanEnv });
      return;
    } catch {}
  }
  try {
    execFileSync("tar", ["-a", "-cf", zipPath, "-C", releaseRoot, "christmas-chat"], { env: cleanEnv });
    return;
  } catch {
    execFileSync(
      "powershell.exe",
      [
        "-NoProfile",
        "-Command",
        `Compress-Archive -Path '${pluginDir}' -DestinationPath '${zipPath}' -Force`
      ],
      { cwd: releaseRoot }
    );
  }
}
createZipCrossPlatform();

function sha256File(filePath) {
  return crypto.createHash("sha256").update(fs.readFileSync(filePath)).digest("hex");
}

const tarSha = sha256File(tarPath);
const zipSha = sha256File(zipPath);
fs.writeFileSync(
  path.join(releaseRoot, "SHA256SUMS.txt"),
  `${tarSha}  ${tarName}\n${zipSha}  ${zipName}\n`,
  "utf8"
);

console.log(`[pack-release] Built portable plugin v${version} at ${pluginDir}`);
console.log(`[pack-release] ${tarName} (${fs.statSync(tarPath).size} bytes, sha256: ${tarSha})`);
console.log(`[pack-release] ${zipName} (${fs.statSync(zipPath).size} bytes, sha256: ${zipSha})`);
