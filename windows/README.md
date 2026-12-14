# Windows: how it could work (untested)

> Nothing here has been tested on Windows yet. It follows the same idea as the Linux setup and what others report; treat it as a starting point and please open an issue or pull request with what you find.

The idea doesn't change: start a second copy of the app with **its own `--user-data-dir`** (own login) and **its own `CLAUDE_CONFIG_DIR`** (own Claude Code settings, skills and history).

| | Linux (tested) | Windows (expected) |
|---|---|---|
| App binary | `claude-desktop` | `claude.exe` inside the MSIX package (versioned folder under `C:\Program Files\WindowsApps\`), or `%LOCALAPPDATA%\AnthropicClaude\claude.exe` on older installs |
| First account's app data | `~/.config/Claude` | `%APPDATA%\Claude` |
| Second account's app data | `~/.config/Claude-alt` | `%APPDATA%\Claude-alt` |
| First account's Claude Code folder | `~/.claude` | `%USERPROFILE%\.claude` |
| Second account's Claude Code folder | `~/.claude-alt` | `%USERPROFILE%\.claude-alt` |
| Launcher | shell script + `.desktop` entry | PowerShell script + shortcut |

## Try it

1. Save [`claude2-app.ps1`](claude2-app.ps1) somewhere stable, for example `%USERPROFILE%\bin\`.
2. Run it once from PowerShell to check it finds the app:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\bin\claude2-app.ps1"
   ```

   If it can't find `claude.exe`, open the normal app and run this to get its path, then set `CLAUDE_DESKTOP_EXE` to it:

   ```powershell
   Get-Process | Where-Object { $_.Name -like "*claude*" } | Select-Object -First 1 -ExpandProperty Path
   ```

3. Make a desktop or Start menu shortcut whose target is:

   ```
   powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "%USERPROFILE%\bin\claude2-app.ps1"
   ```

   Name it **Claude (Account 2)** and give it the Claude icon. A shortcut can't set an environment variable by itself, which is why it goes through the script.

4. Sign in with your second account in the new window, then check in a Code session:

   ```powershell
   echo $env:CLAUDE_CONFIG_DIR
   ```

   It should print `C:\Users\<you>\.claude-alt`.

5. Optional terminal command: put [`claude2.cmd`](claude2.cmd) in a folder on your `PATH`, then run `claude2` and `/login` with the second account.

## What to watch for

- **Does the app keep the environment variable?** On Linux the app passes `CLAUDE_CONFIG_DIR` on to its Claude Code sessions. MSIX apps run with some isolation; this is the first thing to verify (step 4).
- **Updates move the app.** The MSIX folder name contains the version, so the script looks it up on every launch instead of hard-coding it. Shortcuts that point straight at that folder break after an update.
- **Sign-in links.** Only one app is registered for `claude://` links, so a browser sign-in can come back to the normal app. Sign in with email inside the Account 2 window instead. Others report the main app's welcome screen popping up now and then while the second one runs; closing it is reported to be harmless.
- **Windows-only settings.** Claude Code on Windows may need Git for Windows (Git Bash). Hooks in `settings.json` that call `node <path>` need Windows paths in the second folder too.

## Prior art

[ajc3xc/dual-claude-launcher](https://github.com/ajc3xc/dual-claude-launcher) runs two Claude desktop windows on Windows with `--user-data-dir`, with scripts that re-find the MSIX path after updates. It focuses on separate MCP servers rather than separate accounts and Claude Code folders.
