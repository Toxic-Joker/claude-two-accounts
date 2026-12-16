#!/usr/bin/env node
// One-way sync for option C ("shared tools, separate logins"): main (~/.claude) -> an extra account's folder.
// Skills, agents, hooks, plugins and CLAUDE.md are shared through links made by the installer;
// this copies the two things that can't be shared that way:
//   1. settings.json  - main wins, so edit settings on the main account.
//   2. MCP servers    - user-scope servers from ~/.claude.json are merged into ~/.claude-alt/.claude.json;
//                       servers only the second account has are kept.
// Runs before each start of the launchers. Never touches logins, history, projects or sessions.
// Does nothing unless the account folder has a `.shared-tools` file (the installers create it for option C).
// Which folder: CLAUDE_ACCOUNT_DIR, else CLAUDE2_CONFIG_DIR (older name), else ~/.claude-alt.
// Works on Linux, macOS and Windows (Node 16+).
'use strict';
const fs = require('fs');
const path = require('path');
const home = require('os').homedir();
const main = path.join(home, '.claude');
const alt = process.env.CLAUDE_ACCOUNT_DIR || process.env.CLAUDE2_CONFIG_DIR || path.join(home, '.claude-alt');

if (!fs.existsSync(path.join(alt, '.shared-tools'))) process.exit(0);

function writeAtomic(file, text) {
  const tmp = file + '.sync-tmp';
  fs.writeFileSync(tmp, text);
  fs.renameSync(tmp, file);
}

// 1. settings.json
try {
  const dst = path.join(alt, 'settings.json');
  let isLink = false;
  try { isLink = fs.lstatSync(dst).isSymbolicLink(); } catch (e) { /* missing: fine */ }
  if (!isLink) writeAtomic(dst, fs.readFileSync(path.join(main, 'settings.json'), 'utf8'));
} catch (e) {
  if (e.code !== 'ENOENT') console.error('claude2-sync: settings.json not copied:', e.message);
}

// 2. MCP servers
try {
  const srcFile = path.join(home, '.claude.json');
  if (fs.existsSync(srcFile)) {
    const src = JSON.parse(fs.readFileSync(srcFile, 'utf8'));
    const altFile = path.join(alt, '.claude.json');
    const dst = fs.existsSync(altFile) ? JSON.parse(fs.readFileSync(altFile, 'utf8')) : {};
    dst.mcpServers = Object.assign({}, dst.mcpServers, src.mcpServers || {});
    writeAtomic(altFile, JSON.stringify(dst, null, 2));
  }
} catch (e) {
  console.error('claude2-sync: MCP servers not copied:', e.message);
}
