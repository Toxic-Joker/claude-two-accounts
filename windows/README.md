# Windows

Tested on **Windows 11** with the **Microsoft Store (MSIX)** build of the Claude desktop app and Claude Code, December 2026. A Code session in the Account 2 window ran with `CLAUDE_CONFIG_DIR` set to `C:\Users\<you>\.claude-alt` and loaded the shared `CLAUDE.md`. So the app does pass the variable on to its Code sessions on Windows too.

The idea is the same as on Linux: start a second copy of the app with **its own `--user-data-dir`** (own login) and **its own `CLAUDE_CONFIG_DIR`** (own Claude Code folder).

| | Linux | Windows |
|---|---|---|
| App | `claude-desktop` | `<package folder>\app\Claude.exe` from the Store package `Claude` (a versioned folder under `C:\Program Files\WindowsApps\`) |
| First account's app data | `~/.config/Claude` | `%APPDATA%\Claude` |
| Second account's app data | `~/.config/Claude-alt` | `%APPDATA%\Claude-alt` |
| First account's Claude Code folder | `~/.claude` | `%USERPROFILE%\.claude` |
| Second account's Claude Code folder | `~/.claude-alt` | `%USERPROFILE%\.claude-alt` |
| Launcher | shell script + `.desktop` entry | PowerShell script + Start menu shortcut |
| Shared folders (option C) | symlinks | directory junctions (no admin needed) |

## Install

Open a **normal PowerShell window** (not a terminal inside a Claude session, see [why](#the-store-app-virtualizes-appdata)), then:

```powershell
git clone https://github.com/Toxic-Joker/claude-two-accounts.git
cd claude-two-accounts
powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\install.ps1 -SharedTools
```

Leave out `-SharedTools` if the second account should have its own, separate setup.

The installer:

- copies [`claude2-app.ps1`](claude2-app.ps1), [`claude2.cmd`](claude2.cmd) and [`claude2-make-shortcut.ps1`](claude2-make-shortcut.ps1) to `%USERPROFILE%\bin` (change it with `-BinDir`),
- creates `%USERPROFILE%\.claude-alt`,
- adds a **Claude (Account 2)** shortcut to the Start menu, with Claude's icon copied to `%USERPROFILE%\bin\claude2.ico`,
- with `-SharedTools`, also sets up [option C](#option-c-shared-tools):
  - links the second account's tools to the first's,
  - adds the sync script [`claude2-sync.js`](../bin/claude2-sync.js),
  - runs it once.

Add `%USERPROFILE%\bin` to your `PATH` to use `claude2` in a terminal.

Then:

1. Open **Claude (Account 2)** from the Start menu and sign in with your **second** account.
2. Check it in a Code session in that window:

   ```powershell
   echo $env:CLAUDE_CONFIG_DIR
   ```

   It prints `C:\Users\<you>\.claude-alt`.
3. Optional: run `claude2` in a terminal and `/login` with the second account.

To see what the launcher would start without starting it:

```powershell
powershell -NoProfile -File "$env:USERPROFILE\bin\claude2-app.ps1" -DryRun
```

If it can't find the app, set `CLAUDE_DESKTOP_EXE` to `Claude.exe`'s full path. With the normal app open, this prints it:

```powershell
Get-Process | Where-Object { $_.Name -like "*claude*" } | Select-Object -First 1 -ExpandProperty Path
```

## Option C: shared tools

With `-SharedTools`, the second account uses the first account's tools but keeps its own login and history:

```
%USERPROFILE%\.claude-alt\
  skills\  agents\  hooks\  plugins\  commands\  output-styles\
                 -> junctions to the same folders in %USERPROFILE%\.claude (the ones that exist)
  CLAUDE.md      one line: @C:/Users/<you>/.claude/CLAUDE.md  (an import, UTF-8 without BOM)
  settings.json  copied from %USERPROFILE%\.claude by claude2-sync.js before each start
  .claude.json   user-scope MCP servers merged in from %USERPROFILE%\.claude.json; the rest is the second account's own
```

Not shared: the login, `history.jsonl`, `projects\` (including per-project memory), `sessions\`, and the account details in `.claude.json`.

Why it's built this way:

- **Junctions, not symlinks.** Making symlinks on Windows needs admin rights or Developer Mode (`New-Item -ItemType SymbolicLink` fails with "Administrator privilege required"). Directory junctions work for any user.
- **`CLAUDE.md` is an `@` import, not a link.** That works without symlinks. It's written without a byte-order mark: PowerShell 5.1's `Set-Content -Encoding utf8` adds one, and it isn't known whether that breaks the import.
- **`settings.json` is copied, not linked.** File links need admin rights, and a hard link would break if Claude Code saves the file by writing a new one and renaming it. The copy goes one way, so **edit settings on the first account**.
- **Plugins work without reinstalling.** `installed_plugins.json` records absolute paths into `%USERPROFILE%\.claude\plugins`, which the junction makes valid for both accounts. Which plugins are on lives in `settings.json`, which is copied.
- **MCP servers are merged.** The first account's servers overwrite entries with the same name; servers only the second account has are kept.

To share another folder, add a junction the same way:

```powershell
New-Item -ItemType Junction -Path "$env:USERPROFILE\.claude-alt\rules" -Target "$env:USERPROFILE\.claude\rules"
```

The sync needs [Node.js](https://nodejs.org/) on `PATH`. Claude Code hooks usually need it anyway.

## What to watch for

### The Store app virtualizes AppData
Store (MSIX) apps get a private view of `%APPDATA%`. Files that the app, or a Claude Code session started by the app, writes there may land in the package's private copy instead of your real `%APPDATA%`. So:

- run `install.ps1` and `claude2-make-shortcut.ps1` from a normal PowerShell window, not from a terminal inside Claude, or the Start menu shortcut may not show up;
- don't create `%APPDATA%\Claude-alt` yourself. The app creates it on first start.

### Updates move the app
The Store folder's name contains the version, so it changes with every update. The launcher looks up `<package folder>\app\Claude.exe` on each start, and the shortcut points at the launcher, with its icon copied to a stable place. A shortcut aimed straight at the `WindowsApps` folder would break after an update. If the icon ever goes blank, re-run `claude2-make-shortcut.ps1`.

### A PowerShell window full of app logs
If a PowerShell window opens next to the Account 2 app and fills with lines like `MaxListenersExceededWarning`, `DeprecationWarning` or `Render frame was disposed`, those are the app's own internal log messages, which are normally hidden. They're harmless. The window appears because `powershell -WindowStyle Hidden` is ignored when **Windows Terminal** is the default terminal (the Windows 11 default), and the app attaches its log to that console. Don't close the window while the app is open: closing it closes the app too.

The shortcut avoids this by starting the launcher through `conhost.exe --headless`, which gives it no window at all. If you made your shortcut with an older version of this repo, re-run `claude2-make-shortcut.ps1` to update it.

Older, non-Store installs at `%LOCALAPPDATA%\AnthropicClaude\claude.exe` are used as a fallback; that path wasn't tested.

### Sign-in links
Only one app is registered for `claude://` links, so a browser sign-in can come back to the normal app. If that happens, sign in with email inside the Account 2 window. Others report the main app's welcome screen popping up now and then while the second one runs; closing it is reported to be harmless.

### Removing the second account safely
`install.ps1 -Uninstall` removes the launchers, the sync script and the shortcut, and keeps both accounts' data.

With option C, **remove the junctions before deleting `%USERPROFILE%\.claude-alt`**. In Windows PowerShell 5.1, `Remove-Item -Recurse` on a folder that contains junctions can follow them and delete the first account's files. `rmdir` removes only the link:

```powershell
foreach ($d in "skills","agents","hooks","plugins","commands","output-styles") {
  $p = "$env:USERPROFILE\.claude-alt\$d"
  if ((Test-Path $p) -and (Get-Item $p -Force).LinkType -eq "Junction") { cmd /c rmdir "$p" }
}
```

Deleting `%APPDATA%\Claude-alt` signs the second account out of the app on this computer.

## Not tested yet

- The browser sign-in hand-off (the test used email).
- `/login` in the `claude2` terminal command.
- What happens after an app update.
- The older, non-Store install.

## Prior art

[ajc3xc/dual-claude-launcher](https://github.com/ajc3xc/dual-claude-launcher) runs two Claude desktop windows on Windows with `--user-data-dir`, with scripts that re-find the Store path after updates. It focuses on separate MCP servers rather than separate accounts and Claude Code folders.
