# Roadmap

Ideas for where this could go, roughly in order of value. Unless marked done, they aren't built yet. Open an issue to discuss one, or send a pull request.

## At a glance

<p align="center">
  <img src="docs/roadmap.svg" width="100%" alt="Roadmap. Done: Linux launcher, 1 Windows tested, 4 shared tools between accounts, 8 CI checks. Next: 2 macOS tested, 3 any number of accounts, 9 Windows: the rest. Later: 5 which account am I on, 6 separate dock icons, 7 switch at usage limit. Not planned: sharing logins, patching the app.">
</p>

Numbers match the sections below. To change the picture, edit the lists in [`docs/make_roadmap_svg.py`](docs/make_roadmap_svg.py) and run `python3 docs/make_roadmap_svg.py docs/roadmap.svg`.

## Next

### 2. macOS, tested
Turn the [macOS sketch](macos/README.md) into a tested installer: the `open -n -a Claude --env … --args --user-data-dir=…` launcher, the Dock `.app`, option C with symlinks, and an uninstall. The first thing to confirm is that `open --env` gets `CLAUDE_CONFIG_DIR` to the app's Claude Code sessions. If you need many profiles on a Mac today, [claude-multiprofile](https://github.com/jmdarre-v/claude-multiprofile) already does it well; this repo should stay the small two-account version rather than rebuild that.

### 3. Any number of accounts
`./install.sh --name work` would create `claude-work-app`, `claude-work`, `~/.claude-work`, `~/.config/Claude-work` and a "Claude (work)" menu entry. Today the name "Account 2" and the `-alt` folders are fixed.

### 9. Windows: the rest
- A test run of `install.ps1` on a real Windows PC with the Store app (CI runs it on a clean Windows runner, without the app).
- Check the browser sign-in, `/login` in `claude2`, and behaviour after an app update.

## Later

### 5. See which account you're on
- A status line snippet showing the account's folder (`~/.claude-alt` → "Account 2").
- A `claude2 --where` or `doctor` command that lists each launcher, its data folder, its config folder and whether each exists, without ever reading login files.

### 6. Separate dock icons
Both windows currently group under one dock icon because they share `StartupWMClass`. Look into giving the second instance its own window class (Chromium's `--class` on X11, app id on Wayland) and its own icon tint, so they're told apart at a glance.

### 7. Switch account when a limit is hit
When one account hits its usage limit, offer to continue the work in the other account's app, through a handoff note the new session reads first. This would stay opt-in and never move login data.

## Done

### 1. Windows, tested
Tested on Windows 11 with the Store (MSIX) app: the app passes `CLAUDE_CONFIG_DIR` on to its Code sessions. The repo now has [`windows/install.ps1`](windows/install.ps1) (launcher, `claude2.cmd`, a Start menu shortcut with a stable icon, `-Uninstall`), a launcher that finds the Store app directly and has `-DryRun`, and notes on the Store app's AppData virtualization. See [windows/README.md](windows/README.md).

### 4. Share skills and settings between accounts
Done as [option C, "shared tools, separate logins"](README.md#option-c-shared-tools-separate-logins-recommended): `./install.sh --shared-tools` or `install.ps1 -SharedTools` links skills, agents, hooks, plugins and `CLAUDE.md` to the first account, and [`bin/claude2-sync.js`](bin/claude2-sync.js) copies `settings.json` and merges MCP servers before each start. Logins, history and account details stay separate. Built and checked with the app on Windows; the Linux version is covered by the install test.

### 8. Quality
- A GitHub Action running `shellcheck` and `desktop-file-validate`: [`lint.yml`](.github/workflows/lint.yml).
- An install test in a throwaway `HOME`, including option C: [`tests/install-test.sh`](tests/install-test.sh).
- A Windows job running `PSScriptAnalyzer` and a throwaway install of `windows/install.ps1 -SharedTools`.

## Not planned

- Copying or sharing logins, tokens or `.credentials.json` between accounts. Each account signs in by itself.
- Patching or repackaging the Claude app.
