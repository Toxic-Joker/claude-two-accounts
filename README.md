<h1 align="center">
  <img src="docs/banner.svg" width="100%" alt="Two Claude accounts on one computer">
</h1>

<p align="center">
  <a href="https://github.com/Toxic-Joker/claude-two-accounts/actions/workflows/lint.yml"><img src="https://github.com/Toxic-Joker/claude-two-accounts/actions/workflows/lint.yml/badge.svg" alt="lint"></a>
</p>

Run the Claude desktop app on **two accounts at the same time**, each with its own login, its own Claude Code settings, skills and history. No signing out to switch.

Tested on Linux (Parrot OS, Debian based) with the official Claude desktop app and Claude Code, December 2026.

| Launcher | App data and login | Claude Code config | Account |
|---|---|---|---|
| **Claude** (the normal app) | `~/.config/Claude` | `~/.claude` | first |
| **Claude (Account 2)** | `~/.config/Claude-alt` | `~/.claude-alt` | second |

In a terminal, `claude` stays on the first account and `claude2` uses the second.

## How it works

Two things decide which account a Claude Code session in the desktop app uses:

1. **The app's login.** The app keeps its login in its data folder and hands its own token to the Claude Code sessions it starts. Start the app with Electron's `--user-data-dir=<folder>` flag and it runs as a **separate instance**, next to the normal one, with its own login, cookies and settings.
2. **The Claude Code config folder.** Claude Code keeps settings, skills, hooks, agents, plugins and history in the folder named by `CLAUDE_CONFIG_DIR` (default `~/.claude`). The app's Claude Code sessions use whatever `CLAUDE_CONFIG_DIR` the app itself was started with.

So the second launcher sets both:

```bash
export CLAUDE_CONFIG_DIR="$HOME/.claude-alt"
exec claude-desktop --user-data-dir="$HOME/.config/Claude-alt" "$@"
```

> `CLAUDE_USER_DATA_DIR` does **not** work for this: signed builds of the app ignore it. Use the `--user-data-dir` flag.

## Install

```bash
git clone https://github.com/Toxic-Joker/claude-two-accounts.git
cd claude-two-accounts
./install.sh
```

The installer:

- copies `bin/claude2-app` (desktop app) and `bin/claude2` (terminal) to `~/.local/bin`,
- adds a **Claude (Account 2)** entry to your app menu (`~/.local/share/applications/claude2-app.desktop`),
- creates `~/.claude-alt`.

It doesn't touch the normal app, its menu entry or `~/.claude`. If your app binary isn't called `claude-desktop`, set `CLAUDE_DESKTOP_BIN` (for example in `~/.profile`) or edit `~/.local/bin/claude2-app`.

## Sign in (once)

1. Open **Claude (Account 2)** from the app menu. It starts signed out: sign in with your **second** account.
2. Keep (or sign the normal **Claude** app back into) your **first** account.
3. For the terminal, run `claude2` and `/login` with the second account the first time.

If signing in hands off to a web browser and the return link opens the normal app instead, sign in with email inside the Account 2 window.

## Check it

Start a Code session in each app and run:

```bash
echo $CLAUDE_CONFIG_DIR
```

- **Claude (Account 2)** prints `/home/<you>/.claude-alt`.
- The normal **Claude** app prints nothing, which means the default `~/.claude`.

## What is shared and what isn't

Each config folder is its own world. Nothing in `~/.claude` reaches `~/.claude-alt`:

- `CLAUDE.md`, `skills/`, `agents/`, `hooks/`, `settings.json` and `rules/`: copy (or sync) the ones you want into `~/.claude-alt`. Hook commands in `settings.json` hold absolute paths, so point them at the new folder.
- **Plugins and MCP servers** added with `--scope user` belong to one folder. To add one to the second account, prefix the command:

  ```bash
  CLAUDE_CONFIG_DIR="$HOME/.claude-alt" claude mcp add <name> --scope user -- <command>
  CLAUDE_CONFIG_DIR="$HOME/.claude-alt" claude plugin install <plugin>@anthropic-plugin-directory
  ```

  A fresh config folder only knows the `anthropic-plugin-directory` marketplace.
- **Connectors added on claude.ai** follow the account, not the folder, so they show up wherever that account is signed in.

**Never copy** `.credentials.json`, `history.jsonl`, `projects/` or `sessions/` between the two folders: they hold one account's login and history.

## Options: one setup for both accounts

By default the two accounts have separate setups. If you'd rather keep them the same, there are two ways, depending on how much you want to share.

### Option A: share one `CLAUDE.md` (instructions only)

Point the second folder's `CLAUDE.md` at the first one, so you write your instructions once and both accounts follow them:

```bash
mv ~/.claude-alt/CLAUDE.md ~/.claude-alt/CLAUDE.md.bak 2>/dev/null   # keep any existing one
ln -s ~/.claude/CLAUDE.md ~/.claude-alt/CLAUDE.md
```

This shares **only the instructions**. Skills, agents, hooks, plugins, MCP servers and `settings.json` are separate files and folders, so a skill you add to one account still won't appear in the other. Copy or sync those as described above. Everything else stays apart, including logins and history.

### Option B: share the whole config folder (untested)

> Not tested yet. Try it with a backup of `~/.claude`, and please report what you find.

The desktop app keeps its **login in its own data folder** (`--user-data-dir`), not in the Claude Code config folder. So both app windows can, in principle, use the **same** config folder and still be on two different accounts. Then skills, agents, hooks, plugins, MCP servers, settings and `CLAUDE.md` are all the same on both, with nothing to copy or sync.

To try it, make the second launcher use the first account's folder. In `~/.local/bin/claude2-app`, change:

```bash
export CLAUDE_CONFIG_DIR="$HOME/.claude-alt"
```

to:

```bash
export CLAUDE_CONFIG_DIR="$HOME/.claude"
```

What you give up:

- **History and memory mix.** Both accounts write to the same `projects/`, `sessions/` and history, so the session list and Claude's per-project memory are shared too.
- **One terminal login.** The terminal CLI keeps its login in the config folder, so `claude` and `claude2` can no longer be on different accounts. This only affects the terminal, not the desktop app.
- **Account details may clash.** Claude Code saves some account details in a `.claude.json` file. Two accounts writing to the same one might overwrite each other's entries. Check that each window still shows the right account after a restart.

To go back, set the launcher to `~/.claude-alt` again.

## Good to know

- **Both windows group under one dock icon.** The second entry keeps `StartupWMClass=com.anthropic.Claude` so it gets the Claude icon. Docks match windows by that class, so both instances show under one icon.
- **Updates:** both instances run the same installed app, so updating it updates both. Restart both after an update.
- **Don't edit the app's own `.desktop` file** (for example `com.anthropic.Claude.desktop`): the app regenerates it. It stays the first account's launcher.
- **Remote Control** (continuing a local session from another device) is a per-app setting. Check it in each instance if you care who can reach your sessions.

## Uninstall

```bash
./install.sh --uninstall
```

This removes the launchers and the menu entry. The second account's data stays in `~/.claude-alt` and `~/.config/Claude-alt`; delete those folders to remove it completely (that also signs the account out on this computer).

## Test

```bash
tests/install-test.sh
```

It installs into a throwaway home folder with a fake app, checks the launchers, the menu entry and what they pass to the app, then uninstalls. Your real setup isn't touched. CI runs it on every push, with `shellcheck` and `desktop-file-validate`.

## Other platforms

- **Windows:** not tested yet. [windows/README.md](windows/README.md) explains how it should work there, with a PowerShell launcher sketch and a `claude2.cmd` terminal wrapper.
- **macOS:** not tested yet. [macos/README.md](macos/README.md) explains how it should work there, with a one-line `open -n` launcher, a script that wraps it in a Dock app, and a `claude2` terminal wrapper.

## Roadmap

<a href="ROADMAP.md"><img src="docs/roadmap.svg" width="100%" alt="Roadmap overview: what is done, next, later and not planned. Details in ROADMAP.md."></a>

Planned ideas (tested Windows and macOS installers, any number of accounts, sharing skills between accounts, and more) are in [ROADMAP.md](ROADMAP.md).

## License

MIT, see [LICENSE](LICENSE).
