# dev-setup

Ghostty, Neovim, oh-my-zsh + Powerlevel10k, and tmux, all in Catppuccin — Mocha in dark mode, Latte in light (`make light` / `make dark`) — set up the same way on every machine: **macOS**, **Ubuntu** and **Linux Mint** (desktop).

## New Mac

```sh
xcode-select --install            # needed for git and make; re-run after the dialog finishes
git clone git@github.com:sridhav/dev-setup.git ~/dev-setup   # any location works
cd ~/dev-setup && make install
```

## New Ubuntu / Linux Mint machine

```sh
sudo apt update && sudo apt install -y git make
git clone git@github.com:sridhav/dev-setup.git ~/dev-setup   # or https://github.com/sridhav/dev-setup.git
cd ~/dev-setup && make install
```

It asks for your password (sudo) for apt, Docker and the login shell. **Log out and back in afterwards** so zsh becomes your shell and `docker` works without sudo.

## What `make install` does

The same numbered steps in the same order on every machine. Where macOS and Linux differ, the step does the right thing for each:

| Step | macOS | Ubuntu / Linux Mint |
| --- | --- | --- |
| 01 System basics | Xcode Command Line Tools | apt: build tools, git, curl, **zsh**, clipboard (xclip, wl-clipboard), LibreOffice |
| 02 Homebrew | ✓ | ✓ (Homebrew on Linux, `/home/linuxbrew`) |
| 03 Formulae (`sh/packages.sh`) | shared list + colima/docker | shared list (same versions as the Macs) |
| 04 Apps and fonts | casks: Ghostty, JetBrains Mono Nerd Font, LibreOffice, Brave | Ghostty (.deb from ghostty-ubuntu), JetBrains Mono Nerd Font → `~/.local/share/fonts` |
| 05 MesloLGS NF font | ✓ | ✓ |
| 06 oh-my-zsh | ✓ | ✓ |
| 07 zsh plugins and themes | ✓ | ✓ |
| 08 tmux plugin manager | ✓ | ✓ |
| 09 Node 24 via mise | ✓ | ✓ |
| 10 Link configs into `~` | ✓ | ✓ (Ghostty keybindings: `ghostty/linux.conf`) |
| 11 tmux plugins | ✓ | ✓ |
| 12 Neovim plugins (`lazy-lock.json`) | ✓ | ✓ |
| 13 zsh as login shell | ✓ | ✓ |
| 14 Docker | runs via colima (`colima start`) | Docker Engine from Docker's apt repo, service enabled, you're added to the `docker` group |
| 15 Default terminal | Ghostty opens shell scripts (`duti`) | `x-terminal-emulator` + the GNOME/Cinnamon default-terminal setting |
| 16 Claude Code CLI | Anthropic's installer → `~/.local/bin/claude` | same installer, same path |
| 17 Remove retired tools (`RETIRED` in `sh/lib.sh`) | e.g. `~/.nvm` once Node from mise works | same |
| 18 Browser (`browser/`, `make browser`) | Brave + locked policies in Managed Preferences (search engine set by hand: Brave blocks that policy without MDM), vertical tabs, Apple Passwords, default browser, Dock pin | Brave from its apt repo, policies in `/etc/brave/policies/` (Google search locked), default browser, dock (GNOME) / panel (Cinnamon) pin |
| 19 Mac App Store apps (`MAS_APPS`) | Amphetamine via `mas`, settings from `amphetamine/settings.json` (awake with no limit, cursor moves when idle, session at launch and wake, opens at login) | skipped (macOS only) |

The JetBrains Mono Nerd Font is required, because the Ghostty config uses it. Step 04 fails if it's missing.

**All keys in one place:** press `<leader>k` (Space, then k) in Neovim to open `nvim/CHEATSHEET.md`, which covers Neovim, tmux and Ghostty.

**Ghostty keys:** the shared settings are in `ghostty/config`. Keybindings are per OS, in `ghostty/macos.conf` and `ghostty/linux.conf`. On Linux, Cmd becomes Ctrl+Shift, and Cmd+Shift becomes Ctrl+Shift+Alt. For example, a split is Cmd+D on a Mac and Ctrl+Shift+D on Linux.

Anything already installed is skipped, so it's safe to re-run.

## Force install and backups

```sh
make force-install   # back up, then reinstall oh-my-zsh, zsh/tmux/Neovim plugins, and config links
make backup          # only take a backup
```

Every backup goes to `~/.dev-setup-backup/<timestamp>/`, readable only by you:

- `snapshot/` holds real copies (not links) of all shell, p10k, oh-my-zsh custom, Ghostty, Neovim, tmux and git configs, including machine-only files in `~/.zsh.d`.
- `replaced/` holds the old oh-my-zsh, plugin folders and config files that the install moved aside.

Force install asks for confirmation. Brew packages and Node are still skipped if they're already installed. To restore, copy files back from `snapshot/`.

## Keeping Macs in sync

Configs are symlinked, so editing `~/.zshrc`, `~/.config/nvim/...` and so on edits the repo directly.

| On the machine where you changed something | On every other machine |
| --- | --- |
| `make push` (or `make push msg="add lazygit"`) | `make update` |

- **New tool:** add it to `sh/packages.sh`, then `make push`. `make brew-diff` lists what this machine has that the list doesn't.
- **New zsh plugin:** add it to `plugins=(...)` in `zsh/zshrc`. If it doesn't ship with oh-my-zsh, also add `"name|git-url"` to `OMZ_PLUGINS` in `sh/lib.sh`. Step 07 stops with an error if any plugin in the zshrc isn't installed.
- **Newer versions:** `make upgrade` (brew + Neovim plugins, which rewrites `lazy-lock.json`), then `make push`.
- **Check this machine:** `make status`.
- **Light or dark:** `make light` / `make dark` (`make theme` prints the current one).
  `make light` / `make dark` keep whichever profile is active. They flip the OS appearance,
  which Ghostty follows straight away; Neovim switches when you focus it, and shells already open need `exec zsh`.
- **Built for keratoconus:** `make light-cornea` switches to Cornea Light / Dark, designed in this repo to research-based
  contrast and colour targets rather than picked from a list. **[CORNEA.md](CORNEA.md)** has the rules, the evidence,
  the screen settings for lenses in and out, and the Dell UltraSharp monitor settings. Variants keep its rules with
  easier-to-tell-apart colours (`make light-cornea-clear`, `make light-cornea-clear-medium`) or add more colour for
  lenses-in days (`make light-cornea-lens`, `make light-cornea-lens-vivid`).

## Coding agent (Claude or OpenCode)

`nvim` in tmux opens the editor with a coding agent beside it. `make agent-opencode` / `make agent-claude` picks
which one new workspaces start on this machine (`make agent` shows it), and `Ctrl-s u` swaps one window's agent in
the same pane (`y` picks up that window's earlier session of the other agent, `f` starts a fresh one).

OpenCode can run on **Vercel Token Pass** ($5/month for a set of open-weight models), switched per machine:

| Command | What it does |
| --- | --- |
| `make tokenpass-on` | Plugs OpenCode into Token Pass. The first time it needs `vercel login` and an active Token Pass (Vercel dashboard → AI Gateway → Token Pass), then previews and, if you say yes, creates a **Token Pass-only key**: at the limit it errors (429 for the 5-hour window, 403 for the month) instead of billing anything else. |
| `make tokenpass-off` | Plugs it out: OpenCode runs on its own config again. The key stays, so `on` is instant. |
| `make tokenpass` | Shows whether it's on. Usage, the 5-hour window and resets are on the Token Pass tab in the dashboard. |
| `make tokenpass-rotate` | New key, or another Vercel team. |

While it's on, OpenCode uses GLM 5.3. Inside OpenCode, `Tab` switches build / plan, `/models` picks any model, and
`@quick` (GLM 5.3 Flash: small edits), `@bulk` (DeepSeek V4.1 Flash: reading lots, read-only) and `@deep` (Kimi K3.1
Pro: hard problems, only when you call it, it uses the allowance fastest) hand a job to a cheaper or stronger model.
The models live in `opencode/tokenpass.json`.

Or on an **OpenCode Go** subscription ($10/month, https://opencode.ai/console/go), with the same agents and models:

| Command | What it does |
| --- | --- |
| `make opencode-go-on` | Plugs OpenCode into Go. The first time it signs in to your OpenCode account (`opencode auth login opencode`). Turns Token Pass off: one plan at a time. |
| `make opencode-go-off` | Plugs it out. The sign-in stays, so `on` is instant. |
| `make opencode-go` | Shows whether it's on and signed in. Usage is `/usage` in OpenCode or the Go page in the console (5-hour, weekly and monthly allowance, shared by every model). |

Switching plan (either `on`, or `off`) restarts the OpenCode already open in nvim workspaces on the new plan, each
resuming its session; OpenCode opened elsewhere keeps its plan until restarted.

Keep **Use balance** off on the Go page (it is by default): at the limit Go then stops instead of billing your balance.
The models live in `opencode/go.json`; `make tokenpass-on` switches back to Token Pass.

**Other gateways** (OpenRouter, Vercel AI Gateway, Together AI, DeepInfra, Fireworks, Groq and the rest of
`opencode/gateways`) appear in `/models` whenever their key is exported, with or without a plan; the plan's model stays
the default. Put the export in an untracked `~/.zsh.d/<name>.zsh` on that machine, e.g.
`export OPENROUTER_API_KEY=...`; common alternative names (`TOGETHER_AI_API_KEY`, `VERCEL_AI_GATEWAY_API_KEY`, ...)
work too. Open a new OpenCode after adding a key.

## Version control

Git is the version history, and a private GitHub repo is the copy every machine pulls from. Every commit is a version.

| Command | What it does |
| --- | --- |
| `make update` | Moves to the latest version on GitHub and applies it. Shows what's incoming, upgrades every Homebrew formula and cask to its latest version, then removes the old versions and dependencies nothing needs any more (`brew cleanup`, `brew autoremove`). Stops without changing anything if this machine has unpushed edits, and only fast-forwards (never merges). |
| `make cleanup` | Offers, one by one, to remove Homebrew packages you added yourself (not the setup's own) that you haven't used in 30 days: `y` removes it, `n` keeps it for another 30 days, `a` removes it and all the rest. Apps go by when macOS last opened them; command-line tools by a log the shell keeps of what you run. |
| `make version` | Shows which version this machine is on and how far behind or ahead it is. |
| `make history` | Lists recent versions. |
| `make rollback to=<commit or tag>` | Puts **this machine only** back on an earlier version and re-applies it. `make update` returns it to the latest. |
| `make release` (optional `name=v1.2`) | Tags the current version, for example `v2026.09.21`, so you can roll back to a known-good point by name. |

**Update notice:** once a day, each machine quietly checks GitHub in the background (`~/.zsh.d/dev-setup.zsh`). If there are new versions, the next prompt shows `dev-setup: N update(s) available`. It never applies them by itself, because an install can add apps or ask for your password.

### First-time setup (once)

```sh
git add -A && git commit -m "initial dev setup"
gh repo create dev-setup --private --source . --push   # or add any private remote and push
```

On each other machine: `git clone <url> ~/dev-setup && cd ~/dev-setup && make install`.

## Secrets and machine-only settings

Put them in `~/.zsh.d/<name>.zsh`. The zshrc sources every `*.zsh` file there, and only the files linked by `sh/install.sh` come from this repo, so anything else stays on that machine. Never commit secrets here.

## Themes

`make theme` shows the active mode, profile and theme. `make light` / `make dark` switch mode, keeping the profile. `make catppuccin` and `make cornea` (and its variants `make cornea-clear`, `make cornea-clear-medium`, `make cornea-lens`, `make cornea-lens-vivid`) switch profile, keeping the mode. `make light-cornea-clear` and the rest of the `<mode>-<profile>` targets set both at once; `make light profile=cornea-clear` is the general form (`make light --cornea-clear` is not valid — make claims the flag itself).

**[THEMES.md](THEMES.md)** is the guide to the rest: how mode, profile and slug fit together, how to swap a profile's themes for different ones, how to add a profile, and what to check before pushing one.

## Layout

```
Makefile                  one-word wrappers for the scripts in sh/
sh/
  packages.sh             brew formulae + casks
  lib.sh                  shared settings (plugins, links, backup paths) + helpers
  install.sh              runs steps/ in order (--dry-run, --force)
  steps/01-…19-*.sh       one script per install step, each re-runnable alone
  update.sh               latest version from git + install + brew upgrade/cleanup + plugins   (make update)
  plugins.sh              sync oh-my-zsh, zsh/tmux/Neovim plugins
  upgrade.sh              newer brew + Neovim plugin versions
  push.sh ["message"]     commit + push
  version.sh / history.sh / rollback.sh / release.sh   version control
  backup.sh               snapshot all configs
  status.sh               uncommitted changes + unlinked configs
  brew-diff.sh            brew packages missing from sh/packages.sh
  cleanup.sh              offer to remove extras unused for 30 days (make cleanup)
  agent.sh [claude|opencode]          the workspace's coding agent   (make agent-<name>)
  tokenpass.sh [on|off|rotate]        OpenCode on Vercel Token Pass   (make tokenpass-on/off)
  opencode-go.sh [on|off]             OpenCode on OpenCode Go         (make opencode-go-on/off)
  theme.sh [light|dark] [--catppuccin|--cornea|--cornea-clear|--cornea-clear-medium|--cornea-lens|--cornea-lens-vivid]
                                     switch mode and/or theme profile; no argument prints both
  gen-theme.py "<theme>" <slug>       generate the per-theme colour files for a Ghostty theme
  check-cornea.py         check every cornea palette against CORNEA.md's targets
  remove-iterm2.sh        macOS: move iTerm2 into the backup   (make remove-iterm2)
ghostty/config            → ~/.config/ghostty/config
nvim/                     → ~/.config/nvim
zsh/zshrc                 → ~/.zshrc
zsh/p10k.zsh              → ~/.p10k.zsh   (loads the flavour palette, then p10k-classic.zsh or p10k-rainbow.zsh)
zsh/theme.zsh             → ~/.config/zsh/theme.zsh   (light or dark, read by everything below)
zsh/zsh.d/*.zsh           → ~/.zsh.d/
zsh/catppuccin-syntax-highlighting-{mocha,latte}.zsh → ~/.config/zsh/
tmux/tmux.conf            → ~/.tmux.conf
lazygit/config.yml        → ~/Library/Application Support/lazygit/config.yml
k9s/skins/*.yaml          → ~/Library/Application Support/k9s/skins/  (Linux: ~/.config/k9s/)
opencode/tui.json         → ~/.config/opencode/tui.json
opencode/tokenpass.json   (not linked) models + agents, used only while Token Pass is on
opencode/go.json          (not linked) models + agents, used only while OpenCode Go is on
```

To re-run one step, e.g. after a failed plugin clone: `sh/steps/07-omz-plugins.sh`
