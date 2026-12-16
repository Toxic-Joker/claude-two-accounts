# macOS: how it could work (untested)

> Nothing here has been tested on a Mac yet. It follows the same idea as the Linux setup and what others report. Treat it as a starting point, and please open an issue or pull request with what you find.

**Want something ready-made?** [jmdarre-v/claude-multiprofile](https://github.com/jmdarre-v/claude-multiprofile) is a maintained macOS tool for exactly this (any number of profiles, Dock launchers, a `doctor` command, sign-in workarounds). Use it if you'd rather not build your own launcher. This folder shows the bare method in a few lines.

The idea doesn't change: start a second copy of the app with **its own `--user-data-dir`** (own login) and **its own `CLAUDE_CONFIG_DIR`** (own Claude Code settings, skills and history).

| | Linux (tested) | macOS (expected) |
|---|---|---|
| App | `claude-desktop` | `/Applications/Claude.app` |
| Start a second copy | run the binary with `--user-data-dir` | `open -n -a Claude --args --user-data-dir=…` |
| Pass `CLAUDE_CONFIG_DIR` to it | inherited from the launcher | `open --env CLAUDE_CONFIG_DIR=…` (`open` doesn't hand over your shell's environment by itself) |
| First account's app data | `~/.config/Claude` | `~/Library/Application Support/Claude` |
| Second account's app data | `~/.config/Claude-alt` | `~/Library/Application Support/Claude-alt` |
| Claude Code folders | `~/.claude`, `~/.claude-alt` | `~/.claude`, `~/.claude-alt` |
| Launcher | shell script + `.desktop` entry | shell script wrapped in a small AppleScript `.app` |

The core of [`claude2-app.sh`](claude2-app.sh) is one line:

```bash
open -n -a Claude --env "CLAUDE_CONFIG_DIR=$HOME/.claude-alt" --args --user-data-dir="$HOME/Library/Application Support/Claude-alt"
```

## Try it

1. Run the launcher once from Terminal:

   ```bash
   ./macos/claude2-app.sh
   ```

   A second, signed-out Claude window should open next to your normal one.

2. Sign in with your second account in that window (see the sign-in notes below first).

3. In a Code session there, check:

   ```bash
   echo $CLAUDE_CONFIG_DIR
   ```

   It should print `/Users/<you>/.claude-alt`. If it prints nothing, `--env` didn't reach the app: tell us your macOS version in an issue.

4. For a Dock icon, run [`make-launcher.sh`](make-launcher.sh). It copies the script to `~/bin/claude2-app` and builds `~/Applications/Claude (Account 2).app` with `osacompile`, giving it its own bundle id so the Dock doesn't mix it up with other AppleScript launchers.

5. Optional terminal command: put [`claude2`](claude2) in a folder on your `PATH`, then run `claude2` and `/login` with the second account. On macOS, Claude Code keeps that login in the Keychain under a key tied to the config folder, so the two accounts stay apart.

**More accounts, shared tools and colored icons** (`--name`, option C, [`tools/make-account-icon.py`](../tools/make-account-icon.py)) are built for Linux and Windows but not yet for macOS. By hand, a third account is the same launcher with `.claude-3` and `Claude-3` in place of `.claude-alt` and `Claude-alt`, and option C is the same symlinks as on Linux. For the icon, the source is the `.icns` inside `Claude.app/Contents/Resources`. See roadmap item 2.

## What to watch for

- **Sign in with nothing else open.** Browser sign-ins (Google, for example) come back through a `claude://` link, and macOS can hand it to your normal Claude instead, since both copies are the same app. Quit the normal Claude while signing in the second one, or use email with the code typed into the window. If an account ends up signed in to the wrong copy: quit every Claude window, open only that copy, sign out and back in.
- **Both windows are titled "Claude".** The window title comes from the app itself; changing it would break code signing. Use the Dock launcher's icon, or a different theme per account, to tell them apart.
- **Moving the config folder signs Claude Code out**, because the Keychain entry is tied to the folder's path. Run `/logout` in `claude2` before you delete or rename `~/.claude-alt`.
- **App updates.** Both copies run the same `Claude.app`, so updating it updates both. Restart both after an update.

## Prior art

- [jmdarre-v/claude-multiprofile](https://github.com/jmdarre-v/claude-multiprofile): the full macOS tool; most of the notes above come from its documentation.
- [aoxborrow's gist](https://gist.github.com/aoxborrow/5a3a0ac0aa37819cc19439b70a552221) and [this guide](https://claude-code-plugins-self.vercel.app/blog/run-two-instances-claude-desktop-and-code) show the same `open -n … --user-data-dir` pattern.
