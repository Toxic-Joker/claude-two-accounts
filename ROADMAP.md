# Roadmap

Ideas for where this could go, roughly in order of value. Unless marked done, they aren't built yet. Open an issue to discuss one, or send a pull request.

## At a glance

<p align="center">
  <img src="docs/roadmap.svg" width="100%" alt="Roadmap. Done: Linux launcher, Windows and Mac guides, sharing options, CI checks. Next: 1 Windows tested, 2 macOS tested, 3 any number of accounts, 4 share skills and settings. Later: 5 which account am I on, 6 separate dock icons, 7 switch at usage limit. Not planned: sharing logins, patching the app.">
</p>

Numbers match the sections below. To change the picture, edit the lists in [`docs/make_roadmap_svg.py`](docs/make_roadmap_svg.py) and run `python3 docs/make_roadmap_svg.py docs/roadmap.svg`.

## Next

### 1. Windows, tested
Turn the [Windows sketch](windows/README.md) into a tested `install.ps1` that mirrors `install.sh`: find the app (MSIX or older install), create the launcher and a Start menu shortcut with the Claude icon, and uninstall cleanly. The first thing to confirm is that the app passes `CLAUDE_CONFIG_DIR` on to its Claude Code sessions there.

### 2. macOS, tested
Turn the [macOS sketch](macos/README.md) into a tested installer: the `open -n -a Claude --env … --args --user-data-dir=…` launcher, the Dock `.app`, and an uninstall. The first thing to confirm is that `open --env` gets `CLAUDE_CONFIG_DIR` to the app's Claude Code sessions. If you need many profiles on a Mac today, [claude-multiprofile](https://github.com/jmdarre-v/claude-multiprofile) already does it well; this repo should stay the small two-account version rather than rebuild that.

### 3. Any number of accounts
`./install.sh --name work` would create `claude-work-app`, `claude-work`, `~/.claude-work`, `~/.config/Claude-work` and a "Claude (work)" menu entry. Today the name "Account 2" and the `-alt` folders are fixed.

### 4. Share skills and settings between accounts
Most people want the same `CLAUDE.md`, skills, agents and hooks on both accounts. Options, from simplest:
- a `sync` command that copies chosen items from `~/.claude` into each extra folder (and leaves logins, history and sessions alone),
- symlinks for read-only items like `skills/`,
- a targets file listing every config folder, so one sync updates all of them.

Hook paths in `settings.json` would need rewriting per folder.

The README already lists two manual ways ([one shared `CLAUDE.md`, or one shared config folder](README.md#options-one-setup-for-both-accounts)); this item would make the choice a flag in `install.sh`, and test Option B.

## Later

### 5. See which account you're on
- A status line snippet showing the account's folder (`~/.claude-alt` → "Account 2").
- A `claude2 --where` or `doctor` command that lists each launcher, its data folder, its config folder and whether each exists, without ever reading login files.

### 6. Separate dock icons
Both windows currently group under one dock icon because they share `StartupWMClass`. Look into giving the second instance its own window class (Chromium's `--class` on X11, app id on Wayland) and its own icon tint, so they're told apart at a glance.

### 7. Switch account when a limit is hit
When one account hits its usage limit, offer to continue the work in the other account's app, through a handoff note the new session reads first. This would stay opt-in and never move login data.

### 8. Quality
- ~~A GitHub Action running `shellcheck` on the scripts and `desktop-file-validate` on the menu entry.~~ Done: [`lint.yml`](.github/workflows/lint.yml).
- ~~An install test in a throwaway `HOME`, like the one used to check this repo.~~ Done: [`tests/install-test.sh`](tests/install-test.sh), run in CI.

## Not planned

- Copying or sharing logins, tokens or `.credentials.json` between accounts. Each account signs in by itself.
- Patching or repackaging the Claude app.
