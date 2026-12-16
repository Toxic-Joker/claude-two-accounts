# Windows

Tested on **Windows 11** with the **Microsoft Store (MSIX)** build of the Claude desktop app and Claude Code, December 2026, with **three accounts open at once** (the normal app, Account 2 and Account 3). In each extra window, a Code session ran with its own `CLAUDE_CONFIG_DIR` (`C:\Users\<you>\.claude-alt`, `C:\Users\<you>\.claude-3`) and loaded the shared `CLAUDE.md`. So the app passes the variable on to its Code sessions on Windows too.

The idea is the same as on Linux: start another copy of the app with **its own `--user-data-dir`** (own login) and **its own `CLAUDE_CONFIG_DIR`** (own Claude Code folder).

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

Leave out `-SharedTools` if the account should have its own, separate setup.

The installer:

- copies the launcher scripts to `%USERPROFILE%\bin` (change it with `-BinDir`):
  - [`claude2-app.ps1`](claude2-app.ps1) and [`claude2-account.ps1`](claude2-account.ps1), used by every account,
  - [`claude2-make-shortcut.ps1`](claude2-make-shortcut.ps1),
  - the sync script [`claude2-sync.js`](../bin/claude2-sync.js),
  - the icon maker [`make-account-icon.py`](../tools/make-account-icon.py),
- writes the account's terminal command, `claude2.cmd`, from the [`claude2.cmd`](claude2.cmd) template,
- creates `%USERPROFILE%\.claude-alt`,
- adds a **Claude (Account 2)** shortcut to the Start menu, with a [colored icon](#icons),
- with `-SharedTools`, also sets up [option C](#option-c-shared-tools):
  - links the account's tools to the first account's,
  - turns the sync on for this account,
  - runs the sync once.

Add `%USERPROFILE%\bin` to your `PATH` to use `claude2` in a terminal.

Then:

1. Open **Claude (Account 2)** from the Start menu and sign in with your **second** account.
2. Check it in a Code session in that window:

   ```powershell
   echo $env:CLAUDE_CONFIG_DIR
   ```

   It prints `C:\Users\<you>\.claude-alt`.
3. Optional: run `claude2` in a terminal and `/login` with the second account.
4. Before adding connectors to this account, read [Sign-in and connector links](#sign-in-and-connector-links).

To see what the launcher would start without starting it:

```powershell
powershell -NoProfile -File "$env:USERPROFILE\bin\claude2-app.ps1" -DryRun
```

If it can't find the app, set `CLAUDE_DESKTOP_EXE` to `Claude.exe`'s full path. With the normal app open, this prints it:

```powershell
Get-Process | Where-Object { $_.Name -like "*claude*" } | Select-Object -First 1 -ExpandProperty Path
```

### Updating from an earlier version

Re-run the installer the same way you first ran it, with `-SharedTools` if you use option C. The sync is now turned on per account, and an older Account 2 install only gets the sync again once the installer runs with `-SharedTools`. The links, logins and history stay as they are.

## More accounts

Add `-Name` for a third account, a fourth, or a named one:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\install.ps1 -Name 3 -SharedTools
```

| `-Name` | Start menu | Terminal | Claude Code folder | App data and login | Icon |
|---|---|---|---|---|---|
| *(none)* or `2` | Claude (Account 2) | `claude2` | `%USERPROFILE%\.claude-alt` | `%APPDATA%\Claude-alt` | blue, "2" |
| `3` | Claude (Account 3) | `claude3` | `%USERPROFILE%\.claude-3` | `%APPDATA%\Claude-3` | green, "3" |
| `4` … `9` | Claude (Account 4) … | `claude4` … | `.claude-4` … | `Claude-4` … | purple, teal, pink, slate, brown, indigo |
| `work` | Claude (work) | `claude-work` | `%USERPROFILE%\.claude-work` | `%APPDATA%\Claude-work` | a color picked from the name, "W" |

Names may use letters, digits, `-` and `_`. Account 2 keeps the `alt` folders so earlier installs don't move. Each account signs in once in its own window, and once with `/login` in its terminal command. All of them can be open at the same time.

Option C is set per account: each one can share your tools or keep its own setup. If you later add a folder to `%USERPROFILE%\.claude` that you want shared (`commands`, `rules`, …), re-run the installer with `-SharedTools` for each account that shares tools.

## Option C: shared tools

With `-SharedTools`, the account uses the first account's tools but keeps its own login and history:

```
%USERPROFILE%\.claude-alt\          (or .claude-3, ...)
  skills\  agents\  hooks\  plugins\  commands\  output-styles\
                 -> junctions to the same folders in %USERPROFILE%\.claude (the ones that exist)
  CLAUDE.md      one line: @C:/Users/<you>/.claude/CLAUDE.md  (an import, UTF-8 without BOM)
  settings.json  copied from %USERPROFILE%\.claude by claude2-sync.js before each start
  .claude.json   user-scope MCP servers merged in from %USERPROFILE%\.claude.json; the rest is this account's own
  .shared-tools  marks the account as option C, so the launchers run the sync for it
```

Not shared: the login, `history.jsonl`, `projects\` (including per-project memory), `sessions\`, and the account details in `.claude.json`.

Why it's built this way:

- **Junctions, not symlinks.** Making symlinks on Windows needs admin rights or Developer Mode (`New-Item -ItemType SymbolicLink` fails with "Administrator privilege required"). Directory junctions work for any user.
- **`CLAUDE.md` is an `@` import, not a link.** That works without symlinks. It's written without a byte-order mark: PowerShell 5.1's `Set-Content -Encoding utf8` adds one, and it isn't known whether that breaks the import.
- **`settings.json` is copied, not linked.** File links need admin rights, and a hard link would break if Claude Code saves the file by writing a new one and renaming it. The copy goes one way, so **edit settings on the first account**.
- **Plugins work without reinstalling.** `installed_plugins.json` records absolute paths into `%USERPROFILE%\.claude\plugins`, which the junction makes valid for every account. Which plugins are on lives in `settings.json`, which is copied.
- **MCP servers are merged.** The first account's servers overwrite entries with the same name; servers only this account has are kept.

To share another folder by hand, add a junction the same way:

```powershell
New-Item -ItemType Junction -Path "$env:USERPROFILE\.claude-alt\rules" -Target "$env:USERPROFILE\.claude\rules"
```

The sync needs [Node.js](https://nodejs.org/) on `PATH`. Claude Code hooks usually need it anyway.

## Icons

Each extra account's Start menu entry gets its own icon: **Claude's own logo, recolored, with the account's number or first letter in a badge** (blue "2", green "3", and so on). The normal app keeps Claude's orange. Pin the entries to the taskbar or Start to tell them apart at a glance.

- The icon is made **on your computer** by [`make-account-icon.py`](../tools/make-account-icon.py), from the installed app's own `assets\Square44x44Logo.targetsize-256.png`. This repo ships no copy of the logo.
- It needs Python with Pillow (`pip install pillow`). Without them, the shortcut gets Claude's plain icon, copied out of the app.
- The `.ico` is kept in `%USERPROFILE%\bin` (`claude-account-2.ico`, …), so app updates don't break it. To refresh it after an update, or to make the colored one after installing Pillow, re-run `claude2-make-shortcut.ps1 -Name <n>`.

**What can't be changed:**

- **The tray icon (notification area).** Every running copy shows the same Claude icon and tooltip. The app draws it from its own files inside the read-only Store folder, and there's no launch option to change it. In the tray settings you can hide all but one of them.
- **The taskbar.** All copies group under one taskbar button. Windows groups windows by the app's ID, which the app sets itself, with no launch option to change it.

Changing either would mean patching the app, which this repo doesn't do. To tell windows apart, use the pinned shortcuts, the window itself, or `echo $env:CLAUDE_CONFIG_DIR` in a Code session.

## What to watch for

### The Store app virtualizes AppData
Store (MSIX) apps get a private view of `%APPDATA%`. Files that the app, or a Claude Code session started by the app, writes there may land in the package's private copy instead of your real `%APPDATA%`. So:

- run `install.ps1` and `claude2-make-shortcut.ps1` from a normal PowerShell window, not from a terminal inside Claude, or the Start menu shortcut may not show up;
- don't create `%APPDATA%\Claude-alt` (or `Claude-3`, …) yourself. The app creates it on first start.

### Updates move the app
The Store folder's name contains the version, so it changes with every update. The launcher looks up `<package folder>\app\Claude.exe` on each start, and the shortcut points at the launcher, with its icon kept in a stable place. A shortcut aimed straight at the `WindowsApps` folder would break after an update.

Older, non-Store installs at `%LOCALAPPDATA%\AnthropicClaude\claude.exe` are used as a fallback; that path wasn't tested.

### A PowerShell window full of app logs
If a PowerShell window opens next to an extra account's app and fills with lines like `MaxListenersExceededWarning`, `DeprecationWarning` or `Render frame was disposed`, those are the app's own internal log messages, which are normally hidden. They're harmless. The window appears because `powershell -WindowStyle Hidden` is ignored when **Windows Terminal** is the default terminal (the Windows 11 default), and the app attaches its log to that console. Don't close the window while the app is open: closing it closes the app too.

The shortcut avoids this by starting the launcher through `conhost.exe --headless`, which gives it no window at all. If you made your shortcut with an older version of this repo, re-run the installer (or `claude2-make-shortcut.ps1`) to update it.

### Sign-in and connector links
Windows sends every `claude://` link to **one** handler: the Store app, started **without** `--user-data-dir`. So any flow that finishes through a `claude://` link reaches the **normal** app, not the extra account that started it:

- **Signing in through the browser.** Sign in with email inside the extra account's window instead.
- **Connectors.** In a test, connecting a connector from the Account 2 window opened Chrome, and Chrome's "Open Claude" prompt then opened the main app. The connector flow also uses the browser's own claude.ai session, which may be a different account.

What works: connectors belong to the **account**, not the app. **Add them on claude.ai in a browser signed in to that account**, ideally with one browser profile per Claude account, so the whole flow stays on one account. They then show up in that account's app (press Ctrl+R in its window to reload). Dismiss any "Open Claude" prompt.

What doesn't help:

- Closing the main app first. The link just starts the main app again.
- Pointing `claude://` at an extra account's launcher in the registry. Only one account can win, it breaks the main account's sign-in, and app updates can reset it.

Others also report the main app's welcome screen popping up now and then while another copy runs; closing it is reported to be harmless.

### Removing an account safely
`install.ps1 -Uninstall` (add `-Name 3` for Account 3) removes that account's shortcut, terminal command and icon, and keeps every account's data. The shared scripts go with the last account.

With option C, **remove the junctions before deleting the account's folder**. In Windows PowerShell 5.1, `Remove-Item -Recurse` on a folder that contains junctions can follow them and delete the first account's files. `rmdir` removes only the link:

```powershell
$acct = "$env:USERPROFILE\.claude-alt"   # or .claude-3, ...
foreach ($d in "skills","agents","hooks","plugins","commands","output-styles") {
  $p = Join-Path $acct $d
  if ((Test-Path $p) -and (Get-Item $p -Force).LinkType -eq "Junction") { cmd /c rmdir "$p" }
}
```

Deleting `%APPDATA%\Claude-alt` (or `Claude-3`, …) signs that account out of the app on this computer.

## Not tested yet

- The browser sign-in hand-off (the tests used email).
- `/login` in the terminal commands (`claude2`, `claude3`).
- What happens after an app update.
- The older, non-Store install.
- More than three copies of the app at once.

## Prior art

[ajc3xc/dual-claude-launcher](https://github.com/ajc3xc/dual-claude-launcher) runs two Claude desktop windows on Windows with `--user-data-dir`, with scripts that re-find the Store path after updates. It focuses on separate MCP servers rather than separate accounts and Claude Code folders.
