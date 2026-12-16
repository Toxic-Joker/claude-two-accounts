# Roadmap

Ideas for where this could go, roughly in order of value. Unless marked done, they aren't built yet. Open an issue to discuss one, or send a pull request.

## At a glance

<p align="center">
  <img src="docs/roadmap.svg" width="100%" alt="Roadmap. Done: Linux launcher, 1 Windows tested, 3 any number of accounts, 4 shared tools between accounts, 8 CI checks. Next: 2 macOS tested, 9 Windows: the rest. Later: 5 which account am I on, 6 tell accounts apart, 7 switch at usage limit. Not planned: sharing logins, patching the app.">
</p>

Numbers match the sections below. To change the picture, edit the lists in [`docs/make_roadmap_svg.py`](docs/make_roadmap_svg.py) and run `python3 docs/make_roadmap_svg.py docs/roadmap.svg`.

## Next

### 2. macOS, tested
Turn the [macOS sketch](macos/README.md) into a tested installer: the `open -n -a Claude --env … --args --user-data-dir=…` launcher, the Dock `.app`, option C with symlinks, and an uninstall. The first thing to confirm is that `open --env` gets `CLAUDE_CONFIG_DIR` to the app's Claude Code sessions. If you need many profiles on a Mac today, [claude-multiprofile](https://github.com/jmdarre-v/claude-multiprofile) already does it well; this repo should stay the small two-account version rather than rebuild that.

### 9. Windows: the rest
- A test run of the new `install.ps1 -Name` on a real Windows PC with the Store app. The third account was tested there with prototype scripts; CI runs the installer on a clean Windows runner, without the app.
- Check the browser sign-in, `/login` in `claude2` and `claude3`, behaviour after an app update, and more than three copies at once.
- One re-run that adds newly shared folders to every account that uses option C, instead of one run per account.

## Later

### 5. See which account you're on
- A status line snippet showing the account's folder (`~/.claude-alt` → "Account 2").
- A `claude2 --where` or `doctor` command that lists each launcher, its data folder, its config folder and whether each exists, without ever reading login files. It could also remind you which browser profile goes with which account, for [connectors](README.md#sign-in-and-connector-links).

### 6. Tell accounts apart
- **Done:** each extra account's menu entry and Start menu shortcut gets a colored icon with a number badge, made on your computer from the app's own icon ([`tools/make-account-icon.py`](tools/make-account-icon.py)).
- **Linux:** windows still group under one dock icon because every entry shares `StartupWMClass`. Look into a separate window class per account (Chromium's `--class` on X11, app id on Wayland).
- **Windows:** the tray icon and the taskbar grouping are set by the app itself (its own tray icon file and its AppUserModelID), with no launch option to change them. Not possible without patching the app, which is out of scope.

### 7. Switch account when a limit is hit
When one account hits its usage limit, offer to continue the work in the other account's app, through a handoff note the new session reads first. This would stay opt-in and never move login data.

## Done

### 3. Any number of accounts
`./install.sh --name 3` and `windows\install.ps1 -Name 3` add Account 3 (`claude3`, `~/.claude-3`, "Claude (Account 3)"), and names work too (`--name work` → `claude-work`, "Claude (work)"). Account 2 keeps its `alt` folders. Option C is set per account. Three accounts at once were tested with the app on Windows; Linux is covered by the install test. See [More accounts](README.md#more-accounts).

### 1. Windows, tested
Tested on Windows 11 with the Store (MSIX) app: the app passes `CLAUDE_CONFIG_DIR` on to its Code sessions. The repo now has [`windows/install.ps1`](windows/install.ps1) (launcher, `claude2.cmd`, a Start menu shortcut with a stable icon, `-Uninstall`), a launcher that finds the Store app directly and has `-DryRun`, and notes on the Store app's AppData virtualization. See [windows/README.md](windows/README.md).

### 4. Share skills and settings between accounts
Done as [option C, "shared tools, separate logins"](README.md#option-c-shared-tools-separate-logins-recommended): `./install.sh --shared-tools` or `install.ps1 -SharedTools` links skills, agents, hooks, plugins and `CLAUDE.md` to the first account, and [`bin/claude2-sync.js`](bin/claude2-sync.js) copies `settings.json` and merges MCP servers before each start. Logins, history and account details stay separate. Built and checked with the app on Windows; the Linux version is covered by the install test.

### 8. Quality
- A GitHub Action running `shellcheck` and `desktop-file-validate`: [`lint.yml`](.github/workflows/lint.yml).
- An install test in a throwaway `HOME`, including option C: [`tests/install-test.sh`](tests/install-test.sh).
- A Windows job running `PSScriptAnalyzer` and a throwaway install of `windows/install.ps1` for Account 2 (shared tools) and Account 3, including the icons.

## Not planned

- Copying or sharing logins, tokens or `.credentials.json` between accounts. Each account signs in by itself.
- Patching or repackaging the Claude app.
