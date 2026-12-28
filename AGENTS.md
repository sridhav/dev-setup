# AGENTS.md

Guide for AI agents working in this repo. Read it before changing anything.

## What this repo is

One dev setup shared across all of the owner's machines (**macOS**, **Ubuntu**, **Linux Mint** desktops): Ghostty, Neovim, oh-my-zsh + Powerlevel10k, and tmux, all themed **Catppuccin** — Mocha in dark mode, Latte in light, switched with `make light` / `make dark`. Each machine clones this repo and runs `make install`. The configs are **symlinked** into `~`, so editing `~/.zshrc`, `~/.config/nvim/…` and so on edits this repo directly.

Changes reach the other machines by git: `make push` on one, `make update` on each of the others.

## Layout

| Path | Purpose |
| --- | --- |
| `sh/packages.sh` | The only package lists: `FORMULAE` (Homebrew, macOS + Linux), `MACOS_FORMULAE`, `CASKS` (macOS apps/fonts), `APT_PACKAGES` (Ubuntu/Mint basics). |
| `sh/lib.sh` | Shared settings (`OMZ_PLUGINS`, `OMZ_THEMES`, `LINKS`, `BACKUP_PATHS`, `NODE_VERSION`, `RETIRED`), OS detection and per-OS paths (`OS`, `is_macos`, `is_linux`, `FONT_DIR`, `JETBRAINS_FONT`, `LAZYGIT_CONFIG`, `GHOSTTY_PLATFORM`, `BREW_FORMULAE`), theme detection (`THEME_CACHE`, `detect_appearance`, `flavour_for`), and helpers (`step`, `ok`, `skip`, `info`, `warn`, `run`, `as_root`, `apt_installed`, `set_aside`, `git_clone`). |
| `sh/install.sh` | Runs `sh/steps/[0-9][0-9]-*.sh` in filename order. Flags: `--dry-run`, `--force`. |
| `sh/steps/NN-name.sh` | One install step per file. Each one can run on its own. |
| `sh/{update,plugins,upgrade,push,backup,status,brew-diff}.sh` | The day-to-day commands. |
| `sh/remove-iterm2.sh` | `make remove-iterm2`. Deliberately **not** an install step: it removes an app the setup never installed, so it only runs when asked. Moves iTerm2 into `~/.dev-setup-backup/<timestamp>/removed/`, never deletes. |
| `sh/theme.sh` | `make light` / `make dark` / `make theme`, plus one target per profile (`make cornea-clear`, `make catppuccin` keep the mode; `make light-cornea-clear` and friends set both; `make light profile=<name>` is the general form, and `make light --cornea-clear` is **not** valid — make claims the flag itself). Flips the OS appearance (macOS `osascript`, Linux `gsettings`) and caches the mode in `~/.cache/dev-setup/flavour`, then re-sources tmux. Ghostty follows the OS with no reload, which is why the OS is the signal: Ghostty 1.3 has no CLI reload, only the `reload_config` keybind. |
| `zsh/theme.zsh` → `~/.config/zsh/theme.zsh` | Sets `DEV_SETUP_THEME` (light/dark), `DEV_SETUP_FLAVOUR` (latte/mocha) and `DEV_SETUP_DIR` from that cache. Sourced near the top of the zshrc, **not** from `~/.zsh.d`, because the flavour has to be known before oh-my-zsh loads. Must stay silent (instant prompt). |
| `sh/gen-theme.py` | Generates the six per-theme files for a Ghostty theme: `sh/gen-theme.py "<ghostty theme>" <slug>` writes `zsh/p10k-palette-<slug>.zsh`, `tmux/theme-<slug>.conf`, `zsh/syntax-<slug>.zsh`, `k9s/skins/<slug>.yaml`, `nvim/lua/themes/<slug>.lua` and `lazygit/theme-<slug>.yml`. Catppuccin's own files are hand-made and stay that way; everything added on top is generated, so run it once per theme and commit the output. The 26 semantic names are **synthesised** from 16 ANSI colours + fg/bg (greys interpolated, Catppuccin-only hues blended), so eyeball the result. |
| `CORNEA.md` | The `cornea` profile's rules (APCA contrast floors and caps, six low-chroma hues, no italics) and the keratoconus research behind them, plus screen settings for lenses in/out. Read before touching `theme-overrides/cornea-*.conf` or `ghostty/themes/`; `sh/check-cornea.py` must pass after. |
| `ghostty/themes/` | Ghostty themes designed in this repo (Cornea Light/Dark). `sh/gen-theme.py` searches here first; `sh/theme.sh` writes them into `theme.conf` by absolute path, so they need no link. |
| `THEMES.md` | **Read this before any theme work.** How mode/profile/slug fit together, every file a theme change has to touch, the four ways it has broken before, and the checks to run. Kept out of here so it only costs context when it is the job. |
| `THEME_PROFILES` in `sh/lib.sh` | A profile is a light/dark theme pair: `catppuccin` (Latte/Mocha) and `cornea` (Cornea Light / Dark, designed to `CORNEA.md` rather than picked), with variants `cornea-clear`, `cornea-clear-medium`, `cornea-lens` and `cornea-lens-vivid` that change only the light half's accents (CORNEA.md, "The variants"). `theme_profile`, `profile_field` and `slug_for` read it; the active one is cached in `~/.cache/dev-setup/profile`. Every per-theme file is named after the **slug**. |
| `theme-overrides/<slug>.conf` | Hand-chosen colours for a generated theme, `NAME = #rrggbb` per line, applied by `sh/gen-theme.py` before it writes. The way to tune a generated theme without any file becoming hand-owned: re-running the generator re-applies them. See `theme-overrides/README.md`. |
| `zsh/p10k-palette-<slug>.zsh` | The `P10K_COLOR_*` palette, sourced by `zsh/p10k.zsh` before the style file. The style files name colors only through these variables, so one palette swap recolors both `classic` and `rainbow`. |
| `sh/{version,history,rollback,release}.sh` | Version control: git is the history and GitHub `origin/main` is the latest. `update.sh` refuses to run on a dirty tree (except when `nvim/lazy-lock.json` is the only change: that is local plugin drift, so it resets it) and only fast-forwards. After `make upgrade`, `make push` before `make update`. |
| `zsh/zsh.d/dev-setup.zsh` | Daily background `git fetch`; shows "N update(s) available" after the first prompt. Must never print during shell startup (Powerlevel10k instant prompt) and must never apply updates itself. |
| `Makefile` | One-line wrappers around `sh/`. No logic lives here. |
| `zsh/zshrc` → `~/.zshrc` | `plugins=(...)` here is the **source of truth** for zsh plugins. |
| `zsh/p10k.zsh` → `~/.p10k.zsh` | Prompt loader: sources the flavour palette, then `zsh/p10k-<theme>.zsh` (`classic` or `rainbow`) for the `zstyle ':catppuccin:p10k' theme` in the zshrc. |
| `zsh/zsh.d/*.zsh` → `~/.zsh.d/` | Shell snippets, sourced by the zshrc via a glob. |
| `zsh/catppuccin-syntax-highlighting-{mocha,latte}.zsh` → `~/.config/zsh/` | zsh-syntax-highlighting colors, one file per flavour; the zshrc sources the one `$DEV_SETUP_FLAVOUR` names. Must load *before* oh-my-zsh. Keep the two in step. |
| `ghostty/config` → `~/.config/ghostty/config` | Ghostty settings shared by all OSes. Includes `platform.conf` at the end. |
| `ghostty/{macos,linux}.conf` → `~/.config/ghostty/platform.conf` | Per-OS keybindings and window settings. Keep both files' actions in sync; on Linux Cmd becomes Ctrl+Shift and Cmd+Shift becomes Ctrl+Shift+Alt. |
| (Ghostty font) | **Requires the JetBrainsMono Nerd Font Mono font** (macOS: cask `font-jetbrains-mono-nerd-font`; Linux: Nerd Fonts release → `~/.local/share/fonts`); step 04 fails if it's missing. Check with `ghostty +validate-config --config-file=ghostty/config`. |
| `nvim/` → `~/.config/nvim` | Neovim (lazy.nvim). `nvim/lua/config/theme.lua` is the one place that knows which colourscheme, palette and bar colours the active profile+mode mean; anything that needs a colour asks it (`palette()`, `lualine_theme()`, `bufferline()`) rather than `catppuccin.palettes`, which would hand Catppuccin's colours to a bar drawn over another theme. `nvim/lua/themes/<slug>.lua` holds the generated palettes. `nvim/lazy-lock.json` pins plugin versions for every machine. `nvim/CHEATSHEET.md` (opened by `<leader>k`) is the **one cheat sheet for every key**: Neovim, tmux and Ghostty (Mac and Linux columns). Update it whenever you change a keymap in any of them. One plugin per file in `nvim/lua/plugins/`; settings, keymaps and autocmds not tied to a plugin go in `nvim/lua/config/{options,keymaps,autocmds}.lua`. External tools the plugins need (`lazygit`, `ripgrep`, `fd`, `tree-sitter-cli`) go in `sh/packages.sh`; linters, formatters, LSP servers and debug adapters go in the mason lists in `nvim/lua/plugins/lsp.lua`. |
| `tmux/tmux.conf` → `~/.tmux.conf` | tmux + tpm. Its `set -g @plugin` lines are the source of truth for tmux plugins; step 11 installs any that are missing. |
| `lazygit/config.yml` → `$LAZYGIT_CONFIG` (macOS `~/Library/Application Support/lazygit/`, Linux `~/.config/lazygit/`) | lazygit, Catppuccin Mocha (blue accent) — the dark flavour, and the fallback when `$LG_CONFIG_FILE` is unset. `lazygit/theme-latte.yml` is layered over it in light mode by `zsh/zsh.d/lazygit.zsh`; keep the two files' keys in step. Used by Neovim's `<leader>gg`. |
| `k9s/skins/catppuccin-{mocha,latte}.yaml` → `$K9S_CONFIG_DIR/skins/` (macOS `~/Library/Application Support/k9s/`, Linux `~/.config/k9s/`) | k9s skins, one per Catppuccin flavour. Only the skins are tracked; `zsh/zsh.d/k9s.zsh` sets `K9S_SKIN` to `catppuccin-$DEV_SETUP_FLAVOUR`, which is why no k9s config file is needed; its `k9s` wrapper re-reads the flavour at launch so a shell opened before `make light` still gets the right skin. Do **not** track the rest of that directory: k9s rewrites `config.yaml` itself (so a symlinked tracked file would leave every machine dirty, and `update.sh` refuses to run on a dirty tree), and `clusters/` holds one directory per cluster **named after its full ARN**. Kubeconfig is never managed: k9s reads `$KUBECONFIG` or `~/.kube/config`. |
| `sesh/sesh.toml` → `~/.config/sesh/sesh.toml` | sesh, the tmux session picker (`Ctrl-s o`, bound in `tmux/tmux.conf`), built-in picker so no fzf. Needs zoxide (`zsh/zsh.d/zoxide.zsh`) for its folder list. `zsh/zsh.d/sesh.zsh` adds Alt-s in the shell. Sessions opened through sesh are named after the git repo, plain `tmux` ones keep numbers; either way the tmux bar shows a session *number* (ID + 1), which the owner prefers over names. Machine-specific project paths don't belong here. |
| `zsh/zsh.d/workspace.zsh` → `~/.zsh.d/`, `tmux/workspace.sh` → `~/.config/tmux/` | `nvim` inside tmux builds a workspace (new windows stay a plain shell until then): editor left, the agent (Claude or OpenCode, see `sh/agent.sh` below) top right, shell bottom right, one set per window, tied to the editor; quitting nvim leaves them up and `Ctrl-s e` brings it back. If an editor is already open for the folder it offers to jump there. `Ctrl-s a` hides the side column, `Ctrl-s h` then `n` / `c` / `t` (neovim / Claude / terminal) hides or shows one pane (shrunk to a sliver, flag `@ws_hid_<role>`), `Ctrl-s i` / `Ctrl-s t` / `Ctrl-s e` pop Claude / the shell / the editor, re-creating any that was closed. Pane IDs live in window options `@ws_editor`, `@ws_claude`, `@ws_term`. Each project gets a colour tag (`@ws_color`, stored as a palette *name* like `#{@tag_3}`, read with `#{E:@ws_color}`); open projects never share one. The 8 `@tag_*` colours in `tmux/tmux.conf` are the one deliberate exception to "never hardcode a hex": the owner asked for tags that are easy to tell apart, which the low-chroma profiles' accents are not. |
| `browser/`, `sh/steps/18-browser.sh`, `sh/brave.py` | Brave (cask on macOS, apt repo on Linux), `make browser`. `policies.json` is locked (Linux `/etc/brave/policies/managed/`, macOS `/Library/Managed Preferences/com.brave.Browser.plist`, which macOS only honours there: user `defaults` count as recommended, and Brave's own policies cannot be recommended), Google search is locked there too on Linux (as a recommended default it lost to Brave's own first-run choice); on macOS the step drops every `DefaultSearchProvider*` key, because Brave blocks them on Macs not enrolled in MDM (`brave://policy`: "This policy is blocked"), so the search engine is set by hand there. `prefs.json` is merged into the profile only while Brave is closed (vertical tabs have no policy). `policies-macos.json` is merged into the Mac's locked policies (Apple Passwords extension, Brave's password manager off); the Apple helper manifest is symlinked from Chrome's into Brave's `NativeMessagingHosts`. Default browser and Dock/panel pin run once per machine (markers in `~/.cache/dev-setup/`). `make browser-bench` (`sh/browser-bench.sh`, `browser/bench/{bench,report}.mjs`) benchmarks the installed browsers over WebDriver and writes a self-contained HTML report to `/tmp/browser-bench/`; never write its output into the repo. Never overwrite a Managed Preferences file MDM wrote. Policy names must exist in `brave/brave-core` or `chromium` `components/policy/resources/templates/policy_definitions`; check `brave://policy` for errors. |
| `amphetamine/settings.json`, `sh/steps/19-amphetamine.sh` | Amphetamine (Mac App Store, so `mas` installs it from `MAS_APPS` in `sh/packages.sh`; needs an App Store sign-in). Its settings live in the sandbox container (`~/Library/Containers/com.if.Amphetamine/.../com.if.Amphetamine`); step 19 writes only the keys that differ, with the app quit, then reopens it (`sh/brave.py defaults --domain`). Cursor movement needs Accessibility permission, which only the owner can grant: the step opens that page when Amphetamine turns it back off. Opens at login through a System Events login item. macOS only. Never track the stats keys (`Total Session Run Time`, `Session Durations`). |
| `opencode/tui.json` → `~/.config/opencode/tui.json` | opencode TUI theme: `system`, which takes Ghostty's live palette, so opencode matches every profile (cornea included) and mode and this file never changes. Don't name a theme like `catppuccin` there: it would ignore the profile. Never put keys or MCP tokens in a tracked file: those stay machine-only in `~/.config/opencode/tokenpass.jsonc` or `~/.config/dev-setup/` (untracked). |
| `opencode/tokenpass.json`, `zsh/zsh.d/opencode.zsh`, `sh/tokenpass.sh` | OpenCode on **Vercel Token Pass**, plugged in and out per machine (`make tokenpass-on` / `tokenpass-off` / `tokenpass`). `opencode/tokenpass.json` is the tracked models and agents (GLM 5.3 default; `@quick` GLM 5.3 Flash, `@bulk` / `explore` DeepSeek V4.1 Flash, `@deep` Kimi K3.1 Pro, which `build` / `plan` may not call by themselves). It is **not linked**: the `opencode` wrapper passes it as `OPENCODE_CONFIG_CONTENT`, with `--standalone` (the shared `opencode serve --service` daemon would ignore it), only while the state in `~/.cache/dev-setup/tokenpass` is `on`. The key is always a Token Pass-scoped one (429/403 at the limit, never paid fallback); the Vercel CLI writes it and its OpenCode entry to `~/.config/dev-setup/` (macOS: key in the Keychain), never to a tracked file or `~/.zshrc`. Model IDs must come from the live `https://ai-gateway.vercel.sh/v1/models` and the Token Pass featured list. |
| `opencode/gateways` | Gateways (OpenRouter, Vercel AI Gateway, Together AI, DeepInfra, Fireworks, Groq, …) OpenCode gets whenever their key is in the environment, plan or not: `<models.dev id> <variable OpenCode reads> [aliases]` per line, read by the `opencode` wrapper in `zsh/zsh.d/opencode.zsh`. It copies an alias into the canonical variable, adds the provider to the plan's `enabled_providers` (the substitution needs that key spelled `"enabled_providers": [` in the plan files), and runs `--standalone` (the shared service never sees keys exported after it started). Under Token Pass a Vercel *alias* is never promoted, so a paid key can't stand in for the Token Pass one. Keys stay machine-only (untracked `~/.zsh.d/*.zsh`). Provider ids and variables must match `https://models.dev/api.json`. |
| `opencode/go.json`, `sh/opencode-go.sh` | OpenCode on an **OpenCode Go** subscription, the same way (`make opencode-go-on` / `opencode-go-off` / `opencode-go`, state in `~/.cache/dev-setup/opencode-go`): same agents and models as `tokenpass.json`, as `opencode-go/<id>`. The sign-in is OpenCode's own (`opencode auth login opencode`, in OpenCode's data dir), so the repo writes nothing secret. **One plan at a time:** each `on` turns the other off, and the wrapper prefers Token Pass if both state files say `on`. "Use balance" must stay off on the console's Go page so the limit stops instead of billing. Model IDs must come from the live `https://opencode.ai/inference/go/v1/models`. Every plan switch (both scripts, `on` and `off`) calls `opencode_replan` (`sh/lib.sh`) → `workspace.sh replan`, which `respawn-pane -k`s each workspace agent pane running OpenCode and starts it again on its `@ws_sid_opencode`, so the new plan reaches open panes with their sessions. |
| `sh/agent.sh`, `@ws_agent` | Which agent the workspace's agent pane runs: `make agent-claude` / `agent-opencode` (machine-only, `~/.cache/dev-setup/agent`; `DEV_SETUP_AGENT` for one shell), `CODING_AGENTS` in `sh/lib.sh`. The pane keeps the role name `claude` (`@ws_claude`, `Ctrl-s i`) whatever runs in it; `@ws_agent` names it, and `Ctrl-s u` (`workspace.sh swap`) swaps it in place. Every start goes through `workspace.sh agent`, which gives the window one session ID per agent (`@ws_sid_claude`, `@ws_sid_opencode`) before launching, so swapping back resumes that window's conversation (`f` at the prompt picks a fresh ID). Closing or swapping a pane must leave no process behind: test it on a throwaway tmux socket loaded with `tmux/tmux.conf`. |

## Rules (don't break these)

1. **Never commit secrets.** No passwords, tokens, keys, hostnames tied to credentials, or files from `~/.zsh.d/` that aren't already in `zsh/zsh.d/`. Machine-only settings stay as unlinked files in `~/.zsh.d/` on that machine. Before every commit, check the staged diff for anything secret-looking.
2. **No git identity.** `~/.gitconfig` is deliberately not managed, because each machine uses a different git user. Don't add it back.
3. **Idempotent.** Every step checks first and prints `skip` if the thing already exists. A re-run must change nothing. Only `--force` reinstalls, and it must `set_aside` (back up) before replacing.
4. **Fixed order.** Steps run by their numeric prefix. A new step gets a number that puts it where it belongs, and anything it depends on must run in an earlier step. For example, brew is 02, so anything using `brew` goes after it.
5. **Dry-run safe.** Anything that changes the system goes through `run …`, so `--dry-run` changes nothing.
6. **Cross-platform.** Every step must work on macOS *and* Ubuntu/Linux Mint. Branch with `is_macos` / `is_linux`, and take paths from `lib.sh` (`FONT_DIR`, `LAZYGIT_CONFIG`, …), never hard-coded `~/Library` or `/opt/homebrew`. On Linux, root commands go through `run as_root …`. Mint reports `ID=linuxmint` and `UBUNTU_CODENAME` (use that for Ubuntu repos). Linux Docker is native Docker Engine (step 14), not colima.
7. **macOS bash 3.2.** Scripts run under `/bin/bash` 3.2: no associative arrays, no `mapfile`, no `${var,,}`. Each step script starts with:
   ```bash
   #!/usr/bin/env bash
   # <one-line description>
   . "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../lib.sh"
   parse_flags "$@"
   ```
   (Top-level scripts in `sh/` use `/lib.sh` instead of `/../lib.sh`.)
8. **Themes come in profiles.** Catppuccin (Latte/Mocha) is the default and is hand-made. The other, `cornea` (and its variants), exists because the owner has keratoconus; it is designed rather than picked: its rules are in `CORNEA.md` and enforced by `sh/check-cornea.py`, which must keep passing. Adding a profile means a row in `THEME_PROFILES` and one `sh/gen-theme.py` run per theme — never hand-written colour files, and never a rewrite of a tracked config at switch time. To tune a generated theme, put the colours in `theme-overrides/<slug>.conf` and re-run the generator; never edit the six files it writes. **Ghostty, the tmux bar and Neovim all paint the same `base`**, so a bar drawn on any other grey reads as the terminal and tmux disagreeing — see THEMES.md, "One background, three programs". Swapping a profile's themes, adding one, or changing where any colour comes from: follow `THEMES.md`, which lists every edit site in order.
9. **Catppuccin everywhere, both flavours.** Mocha is dark, Latte is light, and `make light` / `make dark` (`sh/theme.sh`) switch between them. Any new tool gets the official `catppuccin/<tool>` port, if one exists, in **both** flavours — a tool that only has Mocha colors will stay dark in light mode. The OS appearance is the single source of truth (Ghostty follows it natively; nothing else may rewrite a tracked config to switch).
10. **Single source of truth.** Packages only in `sh/packages.sh`. Plugins, links and versions only in `sh/lib.sh`. Don't copy these lists into the Makefile, README, or other scripts; read them from those files.

## Common tasks

**Add a package or app**
- Command-line tool for every OS: `FORMULAE` in `sh/packages.sh` (Homebrew has Linux builds for nearly everything; check `https://formulae.brew.sh/api/formula/<name>.json` for `x86_64_linux`).
- macOS-only formula: `MACOS_FORMULAE`. macOS app or font: `CASKS`, plus a Linux equivalent in step 04 if it's needed there.
- Linux system package (needs apt, e.g. a library or desktop app): `APT_PACKAGES`.
- If a cask's app might already be installed outside Homebrew, add its `/Applications/…` path to `cask_app_path` in `sh/lib.sh` so it isn't reinstalled.
- `sh/brew-diff.sh` lists what's on this machine but missing from the list.

**Add a zsh plugin**
- Add its name to `plugins=(...)` in `zsh/zshrc`.
- If it doesn't ship with oh-my-zsh (check `~/.oh-my-zsh/plugins/<name>`), add `"name|git-url"` to `OMZ_PLUGINS` in `sh/lib.sh`.
- Step 07 fails if any plugin in the zshrc isn't installed.

**Add or change a config file that should be synced**
- Put it in the repo, then add `"repo/path|$HOME/target"` to `LINKS` in `sh/lib.sh`.
- Also add the target to `BACKUP_PATHS` so force installs back it up.
- For a new shell snippet, add `zsh/zsh.d/<name>.zsh` and its `LINKS` entry. The zshrc sources everything in `~/.zsh.d/` automatically.

**Add a Neovim plugin**
- Add `nvim/lua/plugins/<name>.lua` (lazy.nvim spec).
- If it needs a command-line tool, add that tool to `sh/packages.sh`. If it adds keymaps, add them to `nvim/CHEATSHEET.md`.
- Run `nvim --headless "+Lazy! sync" +qa` so `nvim/lazy-lock.json` records the version, and commit the lockfile with it.

**Add a tmux plugin**
- Add `set -g @plugin 'owner/name'` to `tmux/tmux.conf`. Step 11 installs it on every machine.
- If it adds or changes keys, update the tmux section of `nvim/CHEATSHEET.md`. The same goes for Ghostty keybindings: change both `ghostty/macos.conf` and `ghostty/linux.conf`, plus the Ghostty table in the cheat sheet.

**Drop a tool the setup used to install**
- Remove it from wherever it was installed, then add a line to `RETIRED` in `sh/lib.sh` with a check that its replacement works. Step 17 removes it from every machine on `make update`, and only once that check passes. Never delete a `RETIRED` line: a machine that hasn't updated in months still needs it.

**Add an install step**
- Create `sh/steps/NN-name.sh` using the header in rule 7 and make it executable (`chmod +x`).
- Use `skip`/`run`/`ok`, and call `set_aside <path>` before the existence check if `--force` should reinstall it.
- Update the step list in `README.md`.

**Change a theme, swap a profile's themes, or add a profile**
- Read `THEMES.md` first and work through its checklist; the edit sites span `sh/lib.sh`, `sh/theme.sh`, the `Makefile`, `zsh/theme.zsh`, `nvim/lua/config/theme.lua` and six generated files per theme, and missing one leaves the setup half-themed.
- Never hand-write a colour file and never hardcode a hex: every config names colours through `$P10K_COLOR_*`, `#{@thm_*}` or `require("config.theme").palette()`.

**Add a tool that has colors**
- Give it both flavours. If it takes a skin/theme *name* from the environment, key that off `$DEV_SETUP_FLAVOUR` (see `zsh/zsh.d/k9s.zsh`).
- If it only takes config *files*, ship the dark theme in the tracked config and layer the light one over it (`lazygit/theme-latte.yml` via `$LG_CONFIG_FILE`, see `zsh/zsh.d/lazygit.zsh`). Never have `theme.sh` rewrite a tracked file: every machine's tree would go dirty and `make update` refuses to run on a dirty tree.
- If it can follow the terminal or the OS by itself, prefer that and track one config (`opencode/tui.json` sets `"theme": "system"`; `theme` must be a plain string, an object makes opencode drop the whole file).
- Anything long-running needs a way to pick the change up: tmux is re-sourced by `theme.sh`, Neovim re-checks on `FocusGained`.
- A tool that reads its theme from the environment needs a shell wrapper too: the exported variable is fixed when the shell starts, so `make light` would not reach a tool launched from an already-open shell. Call `dev_setup_flavour_now` in the wrapper (see `zsh/zsh.d/k9s.zsh`, `zsh/zsh.d/lazygit.zsh`) and keep the export for subprocesses that bypass it, like Neovim's `<leader>gg`.

**Change the prompt**
- Switch style with `zstyle ':catppuccin:p10k' 'theme'` in `zsh/zshrc` (`rainbow` is active; `classic` is kept). Edit `zsh/p10k-classic.zsh` / `zsh/p10k-rainbow.zsh` for the prompt itself. `rainbow` gives each segment its own pastel background from the palette, which is the Catppuccin look; `classic` colors the text over one surface background.
- Never run `p10k configure`: it overwrites `~/.p10k.zsh` (the loader) with stock 256-color output. If a new wizard layout is wanted, save it as `zsh/p10k-<name>.zsh` and swap every color for a `P10K_COLOR_*` name, never a hex, so both flavours keep working.
- The `zstyle ':catppuccin:p10k'` lines in `zsh/zshrc` must stay *above* `source $ZSH/oh-my-zsh.sh`, because the plugin reads them while oh-my-zsh loads.

## Verify before committing

Run these from the repo root. All must pass.

```bash
for f in sh/*.sh sh/steps/*.sh; do bash -n "$f" || echo "SYNTAX: $f"; done
sh/install.sh --dry-run         # every step runs in order, nothing changes
sh/status.sh               # shows unlinked configs (expected on Macs not yet installed)
sh/steps/07-omz-plugins.sh # exits 0 = every zshrc plugin is installed
```

If you changed anything under `zsh/`, check it loads cleanly in a throwaway `HOME` (never touch the real one for testing):

```bash
T=$(mktemp -d) && mkdir -p "$T/.config/zsh" "$T/.zsh.d" \
  && ln -s "$PWD/zsh/zshrc" "$T/.zshrc" && ln -s "$PWD/zsh/p10k.zsh" "$T/.p10k.zsh" \
  && ln -s "$PWD/zsh/catppuccin-syntax-highlighting.zsh" "$T/.config/zsh/" \
  && ln -s ~/.oh-my-zsh "$T/.oh-my-zsh" && cp zsh/zsh.d/*.zsh "$T/.zsh.d/" \
  && HOME=$T ZDOTDIR=$T zsh -i -c 'echo ok' ; rm -rf "$T"
```

Expect `ok` with no errors or "plugin not found" warnings. Add `DEV_SETUP_FLAVOUR=latte` to the final `zsh` for the light flavour, and check both.

If you changed anything themed, check both flavours load and that dark is unchanged:

```bash
sh/theme.sh                                     # current mode
ghostty +validate-config --config-file=ghostty/config
for m in dark light; do                         # tmux, on a throwaway socket
  T=$(mktemp -d)/c; mkdir -p "$T/dev-setup"; echo $m > "$T/dev-setup/flavour"
  XDG_CACHE_HOME=$T tmux -L themetest -f tmux/tmux.conf new-session -d \
    && XDG_CACHE_HOME=$T tmux -L themetest show -gv @catppuccin_flavor \
    && XDG_CACHE_HOME=$T tmux -L themetest kill-server
done
```

If you changed anything Linux-related (a step's `is_linux` branch, `APT_PACKAGES`, `ghostty/linux.conf`), test it in an `ubuntu:24.04` container as a normal user with passwordless sudo: `sh/install.sh --dry-run`, then a real `make install` twice (the second run must change nothing, and `git status` must stay clean). From a Mac with colima:
- Reach the daemon with `DOCKER_HOST=unix://$HOME/.colima/<profile>/docker.sock` and an empty `DOCKER_CONFIG` dir if the credential helper fails.
- colima only shares `$HOME`, so stream the repo in (`tar … | docker run -i … 'cat > /repo.tgz'`), with `COPYFILE_DISABLE=1 tar --no-xattrs`.
- The `linuxmintd/*` images are plain Ubuntu (`ID=ubuntu`). To test Mint, write a real Mint `/etc/os-release` (`ID=linuxmint`, `ID_LIKE="ubuntu debian"`, `UBUNTU_CODENAME=noble`) into the container.
- Containers have no systemd, so step 14 skips enabling the Docker service there. That's expected.

## Pushing changes

The remote is HTTPS (`https://github.com/sridhav/dev-setup.git`). GitHub credentials are stored machine-only in `~/.zsh.d/personal.zsh` as `PERSONAL_GITHUB_USER` and `PERSONAL_GITHUB_TOKEN` — never committed to this repo.

To push from any machine (or as an AI agent):

```bash
source ~/.zsh.d/personal.zsh
git add <files>
git commit -m "short message"
git push "https://${PERSONAL_GITHUB_USER}:${PERSONAL_GITHUB_TOKEN}@github.com/sridhav/dev-setup.git" main
```

Git identity for this repo: `Sridhar Vemula <thewarrior.316@gmail.com>` — set it locally if needed:

```bash
git config user.name "Sridhar Vemula"
git config user.email "thewarrior.316@gmail.com"
```

- Commit messages: short, imperative, say what changed (`add lazygit with catppuccin theme`, `bump nvim plugins`).
- **No AI attribution:** never add `Co-Authored-By: Claude …` or any other AI/agent trailer to commits. Commits are authored as the owner only.
- `push.sh` runs `git add -A`, so make sure no stray files are in the tree first.
- Don't force-push, rewrite history, or change the remote. History is the version record every machine relies on for `make rollback`.
- `main` must always be installable, because every machine's `make update` applies it. Run the checks in "Verify before committing" first.
- Only tag (`sh/release.sh`) when the owner asks.
- After pushing, the owner runs `make update` on each other machine. Don't do this for them over SSH or similar.

## Don't

- Don't run `make install` / `--force`, `chsh`, or anything outside the repo without the owner asking. Those change the live machine.
- Don't edit files under `~/.oh-my-zsh`, `~/.tmux/plugins`, or `~/.local/share/nvim`. They're installed, not owned by this repo.
- Don't delete anything in `~/.dev-setup-backup/`.
