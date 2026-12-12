# shellcheck shell=bash
# Shared settings and helpers. Every script sources this first:
#   . "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../lib.sh"   (from steps/)
#
# Flags work on any script: --dry-run, --force. sh/install.sh exports them
# (and BACKUP_DIR) so every step in one run shares the same settings.
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPTS="$DOTFILES/sh"
export BACKUP_DIR="${BACKUP_DIR:-$HOME/.dev-setup-backup/$(date +%Y%m%d-%H%M%S)}"
export DRY_RUN="${DRY_RUN:-0}"
export FORCE="${FORCE:-0}"
DEFAULT_BRANCH="main"
# Not always set on Linux (containers, some sudo setups); steps rely on it.
export USER="${USER:-$(id -un)}"

parse_flags() {
  local arg
  for arg in "$@"; do
    case "$arg" in
      --dry-run) DRY_RUN=1 ;;
      --force) FORCE=1 ;;
      *) echo "unknown option: $arg" >&2; exit 2 ;;
    esac
  done
}

# shellcheck source=packages.sh
. "$SCRIPTS/packages.sh"

# ---------------------------------------------------------------------- OS ---
# macOS, or Ubuntu / Linux Mint (desktop). Everything OS-specific is decided
# here so the steps only ask is_macos / is_linux.
case "$(uname -s)" in
  Darwin) OS=macos ;;
  Linux) OS=linux ;;
  *) OS=unknown ;;
esac
is_macos() { [[ "$OS" == macos ]]; }
is_linux() { [[ "$OS" == linux ]]; }

check_supported_os() {
  if is_macos; then return 0; fi
  if is_linux && [[ -r /etc/os-release ]]; then
    local id like
    id="$(. /etc/os-release && echo "${ID:-}")"
    like="$(. /etc/os-release && echo "${ID_LIKE:-}")"
    if [[ "$id" == ubuntu || "$id" == linuxmint || " $like " == *" ubuntu "* ]]; then return 0; fi
  fi
  echo "Supported: macOS, Ubuntu, Linux Mint." >&2
  exit 1
}

# Run a command as root: directly if we already are, otherwise through sudo.
as_root() { if [[ "$(id -u)" == 0 ]]; then "$@"; else sudo "$@"; fi; }

apt_installed() { dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q "install ok installed"; }

if is_macos; then
  FONT_DIR="$HOME/Library/Fonts"
  JETBRAINS_FONT="$FONT_DIR/JetBrainsMonoNerdFontMono-Regular.ttf"
  LAZYGIT_CONFIG="$HOME/Library/Application Support/lazygit/config.yml"
  # k9s follows XDG when it is set, otherwise the macOS app-support dir.
  K9S_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/Library/Application Support}/k9s"
  GHOSTTY_PLATFORM="ghostty/macos.conf"
else
  FONT_DIR="$HOME/.local/share/fonts"
  JETBRAINS_FONT="$FONT_DIR/JetBrainsMonoNerdFont/JetBrainsMonoNerdFontMono-Regular.ttf"
  LAZYGIT_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/lazygit/config.yml"
  K9S_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/k9s"
  GHOSTTY_PLATFORM="ghostty/linux.conf"
fi

# ------------------------------------------------------------------ theme ---
# Catppuccin Latte (light) or Mocha (dark). The OS appearance is the single
# source of truth: Ghostty follows it natively (the light:/dark: theme line in
# ghostty/config) with no reload, so keying everything else off the same signal
# means a newly opened window is always already correct. sh/theme.sh flips it.
#
# THEME_CACHE is what interactive shells read, so a prompt never has to fork
# `defaults` (~20ms a shell on macOS). sh/theme.sh writes it; zsh/theme.zsh
# falls back to detect_appearance when it is missing or stale.
THEME_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/dev-setup/flavour"

# Ask the OS: echoes "light" or "dark". Never fails; anything unknown is dark.
detect_appearance() {
  local style scheme gtk
  if is_macos; then
    # The key does not exist at all in Light mode, hence the 2>/dev/null.
    style="$(defaults read -g AppleInterfaceStyle 2>/dev/null || true)"
    if [[ "$style" == Dark ]]; then echo dark; else echo light; fi
    return 0
  fi
  if command -v gsettings >/dev/null 2>&1; then
    scheme="$(gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null || true)"
    case "$scheme" in
      *prefer-light*) echo light; return 0 ;;
      *prefer-dark*)  echo dark;  return 0 ;;
    esac
    # "default" leaves it to the GTK theme, so read that instead (Mint).
    # gsettings quotes its output, and an unset theme comes back as '' -- strip
    # the quotes so that reads as empty and falls through to the default below.
    gtk="$(gsettings get org.gnome.desktop.interface gtk-theme 2>/dev/null || true)"
    gtk="${gtk//\'/}"
    case "$gtk" in
      *[Dd]ark*) echo dark; return 0 ;;
      ?*)        echo light; return 0 ;;
    esac
  fi
  echo dark
}

# ---- profiles -------------------------------------------------------------
# A profile is a light/dark pair of themes. "catppuccin" is the original and
# stays hand-made. The two scleral profiles are picked for lowest visible light
# scatter (crisp letters with a glow over them); each one's halves come from
# different families on purpose, chosen for how little they scatter rather than
# for matching each other. They differ only in the light half, which is the one
# that scatters -- "scleral" keeps No Clown Fiesta Light, "kanso-scleral" is the
# warmer Kanso Pearl -- and share Kanagawa Dragon for dark.
#
# "cornea" is the one designed rather than picked: Cornea Light/Dark live in
# ghostty/themes and are built to the keratoconus targets in CORNEA.md (APCA
# contrast floors and caps, six low-chroma hues). Light is the default to use.
#
# The cornea-* variants share Cornea Dark and differ in the light half: cornea-clear
# meets the same rules with lighter, more colourful accents (cornea-clear-medium
# adds Medium-weight keywords); cornea-lens and cornea-lens-vivid relax them for
# lenses-in days (CORNEA.md, "Lenses-in variants").
#
# The kanso-paper* profiles are designed too (THEMES.md, "The Kanso Paper family"):
# Kanso Pearl's page, softer book-like ink, muted colours; Kanagawa Dragon for dark.
#
#  name|ghostty light|ghostty dark|light slug|dark slug
THEME_PROFILES=(
  "catppuccin|Catppuccin Latte|Catppuccin Mocha|latte|mocha"
  "scleral|No Clown Fiesta Light|Kanagawa Dragon|ncf-light|kanagawa-dragon"
  "kanso-scleral|Kanso Pearl|Kanagawa Dragon|kanso-pearl|kanagawa-dragon"
  "kanso-paper|Kanso Paper|Kanagawa Dragon|kanso-paper|kanagawa-dragon"
  "kanso-paper-soft|Kanso Paper Soft|Kanagawa Dragon|kanso-paper-soft|kanagawa-dragon"
  "kanso-paper-distinct|Kanso Paper Distinct|Kanagawa Dragon|kanso-paper-distinct|kanagawa-dragon"
  "kanso-paper-distinct-plus|Kanso Paper Distinct Plus|Kanagawa Dragon|kanso-paper-distinct-plus|kanagawa-dragon"
  "kanso-paper-clear|Kanso Paper Clear|Kanagawa Dragon|kanso-paper-clear|kanagawa-dragon"
  "cornea|Cornea Light|Cornea Dark|cornea-light|cornea-dark"
  "cornea-clear|Cornea Clear Light|Cornea Dark|cornea-clear-light|cornea-dark"
  "cornea-clear-medium|Cornea Clear Medium Light|Cornea Dark|cornea-clear-light|cornea-dark"
  "cornea-lens|Cornea Lens Light|Cornea Dark|cornea-lens-light|cornea-dark"
  "cornea-lens-vivid|Cornea Lens Vivid Light|Cornea Dark|cornea-lens-vivid-light|cornea-dark"
)
THEME_PROFILE_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/dev-setup/profile"

# The active profile name; "catppuccin" unless one was chosen.
theme_profile() {
  local v=""
  [[ -r "$THEME_PROFILE_CACHE" ]] && read -r v < "$THEME_PROFILE_CACHE" 2>/dev/null
  case "$v" in scleral|kanso-scleral|cornea|cornea-clear|cornea-clear-medium|cornea-lens|cornea-lens-vivid|kanso-paper|kanso-paper-soft|kanso-paper-distinct|kanso-paper-distinct-plus|kanso-paper-clear|catppuccin) echo "$v" ;; *) echo catppuccin ;; esac
}

# field N (1-5) of a profile's row
profile_field() { # profile n
  local row rest i=1
  for row in "${THEME_PROFILES[@]}"; do
    if [[ "${row%%|*}" == "$1" ]]; then
      rest="$row"
      while (( i < $2 )); do rest="${rest#*|}"; i=$((i+1)); done
      echo "${rest%%|*}"; return 0
    fi
  done
  return 1
}

# The theme slug for a profile + mode, e.g. kanso-scleral+light -> kanso-pearl.
# Everything per-theme is named after it: zsh/p10k-palette-<slug>.zsh,
# tmux/theme-<slug>.conf, k9s/skins/<slug>.yaml, lazygit/theme-<slug>.yml.
slug_for() { # profile mode
  if [[ "$2" == light ]]; then profile_field "$1" 4; else profile_field "$1" 5; fi
}

# light -> latte, dark -> mocha, for the default profile. Kept because the
# Catppuccin files are named by flavour.
flavour_for() { case "$1" in light) echo latte ;; *) echo mocha ;; esac; }

# Formulae for this OS: the shared list, plus the macOS-only ones on a Mac.
BREW_FORMULAE=("${FORMULAE[@]}")
if is_macos; then BREW_FORMULAE+=("${MACOS_FORMULAE[@]}"); fi

# ------------------------------------------------------------------ config ---
# (macOS) Where each cask lands, so apps installed outside Homebrew aren't reinstalled.
cask_app_path() {
  case "$1" in
    ghostty) echo "/Applications/Ghostty.app" ;;
    libreoffice) echo "/Applications/LibreOffice.app" ;;
    # Fonts count as present if installed by hand, not just via Homebrew.
    font-jetbrains-mono-nerd-font) echo "$JETBRAINS_FONT" ;;
    *) echo "" ;;
  esac
}

OMZ_PLUGINS=(
  "zsh-autosuggestions|https://github.com/zsh-users/zsh-autosuggestions"
  "zsh-syntax-highlighting|https://github.com/zsh-users/zsh-syntax-highlighting.git"
  "catppuccin-powerlevel10k-themes|https://github.com/tolkonepiu/catppuccin-powerlevel10k-themes"
)
OMZ_THEMES=(
  "powerlevel10k|https://github.com/romkatv/powerlevel10k.git"
)
NODE_VERSION="24"

# What this setup used to install and no longer does. Step 17 removes each one
# from every machine (`make update` runs it), but only once the check -- the
# replacement working -- passes, so a machine is never left without the tool.
# Add a line when you drop something; never delete one (a machine that has not
# updated in months still needs it).
#   "path|<path>|<check>"     delete <path>
#   "brew|<formula>|<check>"  brew uninstall, unless another formula needs it
RETIRED=(
  # nvm -> mise (2026-12). Step 09 moves nvm's global npm tools first; this
  # waits until it has.
  "path|$HOME/.nvm|mise which node && [ -z \"\$(nvm_globals_missing)\" ]"
)

# repo path -> target path
LINKS=(
  "zsh/zshrc|$HOME/.zshrc"
  "zsh/p10k.zsh|$HOME/.p10k.zsh"
  # Flavour-aware: zsh/theme.zsh decides which of these the zshrc sources.
  "zsh/theme.zsh|$HOME/.config/zsh/theme.zsh"
  "zsh/catppuccin-syntax-highlighting-mocha.zsh|$HOME/.config/zsh/catppuccin-syntax-highlighting-mocha.zsh"
  "zsh/catppuccin-syntax-highlighting-latte.zsh|$HOME/.config/zsh/catppuccin-syntax-highlighting-latte.zsh"
  "zsh/syntax-ncf-light.zsh|$HOME/.config/zsh/syntax-ncf-light.zsh"
  "zsh/syntax-kanso-pearl.zsh|$HOME/.config/zsh/syntax-kanso-pearl.zsh"
  "zsh/syntax-kanagawa-dragon.zsh|$HOME/.config/zsh/syntax-kanagawa-dragon.zsh"
  "zsh/syntax-cornea-light.zsh|$HOME/.config/zsh/syntax-cornea-light.zsh"
  "zsh/syntax-cornea-dark.zsh|$HOME/.config/zsh/syntax-cornea-dark.zsh"
  "zsh/syntax-cornea-clear-light.zsh|$HOME/.config/zsh/syntax-cornea-clear-light.zsh"
  "zsh/syntax-cornea-lens-light.zsh|$HOME/.config/zsh/syntax-cornea-lens-light.zsh"
  "zsh/syntax-cornea-lens-vivid-light.zsh|$HOME/.config/zsh/syntax-cornea-lens-vivid-light.zsh"
  "zsh/syntax-kanso-paper.zsh|$HOME/.config/zsh/syntax-kanso-paper.zsh"
  "zsh/syntax-kanso-paper-soft.zsh|$HOME/.config/zsh/syntax-kanso-paper-soft.zsh"
  "zsh/syntax-kanso-paper-distinct.zsh|$HOME/.config/zsh/syntax-kanso-paper-distinct.zsh"
  "zsh/syntax-kanso-paper-distinct-plus.zsh|$HOME/.config/zsh/syntax-kanso-paper-distinct-plus.zsh"
  "zsh/syntax-kanso-paper-clear.zsh|$HOME/.config/zsh/syntax-kanso-paper-clear.zsh"
  "zsh/zsh.d/brew.zsh|$HOME/.zsh.d/brew.zsh"
  "zsh/zsh.d/history.zsh|$HOME/.zsh.d/history.zsh"
  "zsh/zsh.d/path.zsh|$HOME/.zsh.d/path.zsh"
  "zsh/zsh.d/tmux.zsh|$HOME/.zsh.d/tmux.zsh"
  "zsh/zsh.d/dev-setup.zsh|$HOME/.zsh.d/dev-setup.zsh"
  "zsh/zsh.d/mise.zsh|$HOME/.zsh.d/mise.zsh"
  "zsh/zsh.d/k9s.zsh|$HOME/.zsh.d/k9s.zsh"
  "zsh/zsh.d/lazygit.zsh|$HOME/.zsh.d/lazygit.zsh"
  "zsh/zsh.d/zoxide.zsh|$HOME/.zsh.d/zoxide.zsh"
  "zsh/zsh.d/sesh.zsh|$HOME/.zsh.d/sesh.zsh"
  "zsh/zsh.d/workspace.zsh|$HOME/.zsh.d/workspace.zsh"
  "tmux/workspace.sh|$HOME/.config/tmux/workspace.sh"
  "ghostty/config|$HOME/.config/ghostty/config"
  # Keybindings etc. that differ per OS; the shared config includes platform.conf.
  "$GHOSTTY_PLATFORM|$HOME/.config/ghostty/platform.conf"
  "nvim|$HOME/.config/nvim"
  "tmux/tmux.conf|$HOME/.tmux.conf"
  "lazygit/config.yml|$LAZYGIT_CONFIG"
  # Only the skin: k9s rewrites its own config.yaml with the current context,
  # which would dirty the tree on every machine and leak cluster names.
  # zsh/zsh.d/k9s.zsh points K9S_SKIN at this file instead.
  "k9s/skins/catppuccin-mocha.yaml|$K9S_CONFIG_DIR/skins/catppuccin-mocha.yaml"
  "k9s/skins/catppuccin-latte.yaml|$K9S_CONFIG_DIR/skins/catppuccin-latte.yaml"
  "k9s/skins/ncf-light.yaml|$K9S_CONFIG_DIR/skins/ncf-light.yaml"
  "k9s/skins/kanso-pearl.yaml|$K9S_CONFIG_DIR/skins/kanso-pearl.yaml"
  "k9s/skins/kanagawa-dragon.yaml|$K9S_CONFIG_DIR/skins/kanagawa-dragon.yaml"
  "k9s/skins/cornea-light.yaml|$K9S_CONFIG_DIR/skins/cornea-light.yaml"
  "k9s/skins/cornea-dark.yaml|$K9S_CONFIG_DIR/skins/cornea-dark.yaml"
  "k9s/skins/cornea-clear-light.yaml|$K9S_CONFIG_DIR/skins/cornea-clear-light.yaml"
  "k9s/skins/cornea-lens-light.yaml|$K9S_CONFIG_DIR/skins/cornea-lens-light.yaml"
  "k9s/skins/cornea-lens-vivid-light.yaml|$K9S_CONFIG_DIR/skins/cornea-lens-vivid-light.yaml"
  "k9s/skins/kanso-paper.yaml|$K9S_CONFIG_DIR/skins/kanso-paper.yaml"
  "k9s/skins/kanso-paper-soft.yaml|$K9S_CONFIG_DIR/skins/kanso-paper-soft.yaml"
  "k9s/skins/kanso-paper-distinct.yaml|$K9S_CONFIG_DIR/skins/kanso-paper-distinct.yaml"
  "k9s/skins/kanso-paper-distinct-plus.yaml|$K9S_CONFIG_DIR/skins/kanso-paper-distinct-plus.yaml"
  "k9s/skins/kanso-paper-clear.yaml|$K9S_CONFIG_DIR/skins/kanso-paper-clear.yaml"
  "opencode/tui.json|$HOME/.config/opencode/tui.json"
  "sesh/sesh.toml|$HOME/.config/sesh/sesh.toml"
)

# Everything backup.sh copies. Symlinks are followed, so the backup holds real
# file contents, not links into this repo. ~/.zsh.d includes machine-only
# secrets, hence the 700 permissions on backups.
BACKUP_PATHS=(
  "$HOME/.zshrc" "$HOME/.zprofile" "$HOME/.zshenv" "$HOME/.zsh.d"
  "$HOME/.p10k.zsh" "$HOME/.p10k-rainbow-catppuccin-mocha.zsh" "$HOME/.config/zsh"
  "$HOME/.oh-my-zsh/custom"
  "$HOME/.config/ghostty" "$HOME/.config/nvim"
  "$HOME/.tmux.conf"
  "$LAZYGIT_CONFIG"
  "$K9S_CONFIG_DIR/skins"
  "$HOME/.config/opencode/tui.json"
  "$HOME/.config/sesh"
  "$HOME/.gitconfig" "$HOME/.config/git"
)

# ----------------------------------------------------------------- helpers ---
# Step title, numbered from the script's filename (07-omz-plugins.sh → [07]).
step() {
  local num
  num="$(basename "$0")"
  num="${num%%-*}"
  [[ "$num" =~ ^[0-9]+$ ]] || num="•"
  printf '\n\033[1;35m[%s] %s\033[0m\n' "$num" "$*"
}
ok()   { printf '  \033[32m✓\033[0m %s\n' "$*"; }
skip() { printf '  \033[90m• %s (already present)\033[0m\n' "$*"; }
info() { printf '  \033[34m→\033[0m %s\n' "$*"; }
warn() { printf '  \033[33m!\033[0m %s\n' "$*"; }
run()  { if ((DRY_RUN)); then info "would run: $*"; else "$@"; fi; }

# Global npm packages installed under nvm's Node that mise's Node doesn't have
# yet, space-separated (npm and corepack ship with Node and are left out).
# Step 09 installs them; step 17 only retires ~/.nvm once this prints nothing.
nvm_globals_missing() {
  local dest mods pkg name missing=""
  dest="$(mise where "node@$NODE_VERSION" 2>/dev/null)/lib/node_modules"
  for mods in "$HOME"/.nvm/versions/node/*/lib/node_modules; do
    [[ -d "$mods" ]] || continue
    for pkg in "$mods"/[!@]* "$mods"/@*/*; do
      [[ -d "$pkg" ]] || continue
      name="${pkg#"$mods"/}"
      case "$name" in npm | corepack) continue ;; esac
      [[ -d "$dest/$name" ]] && continue
      case " $missing " in *" $name "*) ;; *) missing="$missing $name" ;; esac
    done
  done
  echo "${missing# }"
}

# Each script runs in its own process, so put Homebrew on PATH here.
load_brew() {
  local b
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew "$HOME/.linuxbrew/bin/brew"; do
    if [[ -x "$b" ]]; then eval "$("$b" shellenv)"; return 0; fi
  done
  return 1
}
load_brew || true

# --force: move an existing install out of the way (into the backup) so the
# step installs fresh.
set_aside() { # path
  if ((FORCE)) && [[ -e "$1" || -L "$1" ]]; then
    local dest="$BACKUP_DIR/replaced/${1#"$HOME"/}"
    info "moving $1 → $dest"
    run mkdir -p "$(dirname "$dest")"
    run mv "$1" "$dest"
  fi
}

git_clone() { # name url dest
  set_aside "$3"
  if [[ -d "$3" ]]; then skip "$1"; return; fi
  info "cloning $1"
  run git clone --depth=1 "$2" "$3"
  ok "$1"
}
