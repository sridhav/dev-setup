# shellcheck shell=bash
# Packages installed on every machine. Add a name here, then `make push`; other
# machines get it on `make update`. `make brew-diff` lists what this machine has
# that these lists lack.

# Homebrew formulae on macOS *and* Linux, so every machine runs the same versions
# (apt's Neovim is too old for this config, which needs 0.11+).
FORMULAE=(
  neovim tmux tree-sitter-cli gh direnv
  lazygit ripgrep fd   # Neovim: <leader>gg (lazygit), the snacks picker's grep (rg) and file search (fd)
  kubernetes-cli k9s libpq
  sesh zoxide   # tmux project picker (Ctrl-s o); zoxide remembers the folders you visit for it
  mise   # language versions (Node; Python, Go… per project). Replaces nvm
  opencode   # AI coding agent (terminal; themed via opencode/tui.json)
)

# macOS only: Docker runs in a colima VM there. Linux gets native Docker Engine
# from Docker's apt repo instead (step 14).
MACOS_FORMULAE=(
  colima docker docker-buildx docker-compose
  duti   # step 15: sets Ghostty as the handler for shell scripts
  mas    # step 19: installs Mac App Store apps (MAS_APPS) from the command line
)

# Mac App Store apps, "id|App name" (the name of /Applications/<name>.app).
# Step 19 installs them with mas; you must be signed in to the App Store.
MAS_APPS=(
  "937984704|Amphetamine"   # keep-awake + cursor movement; settings in amphetamine/settings.json
)

# macOS apps and fonts (Homebrew casks). On Linux, step 04 installs Ghostty and
# the font another way, and LibreOffice comes from apt.
CASKS=(
  ghostty
  font-jetbrains-mono-nerd-font   # required: Ghostty uses "JetBrainsMono Nerd Font Mono"
  libreoffice
  brave-browser   # browser/: policies and settings applied by step 18
)

# Ubuntu / Linux Mint (apt): what Homebrew, Neovim plugins (compilers, unzip,
# python venv for Mason) and the desktop need. zsh becomes the login shell.
APT_PACKAGES=(
  build-essential procps curl file git ca-certificates
  zsh unzip xz-utils fontconfig python3-venv
  xclip wl-clipboard   # Neovim's system clipboard on X11 (Mint) and Wayland (Ubuntu)
  libreoffice
)
