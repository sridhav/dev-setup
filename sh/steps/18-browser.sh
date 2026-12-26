#!/usr/bin/env bash
# Brave: install it (macOS: cask in step 04; Linux: Brave's apt repo), then apply
# browser/: policies.json (locked), recommended.json (defaults the user can
# change) and prefs.json (profile settings with no policy, e.g. vertical tabs).
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../lib.sh"
parse_flags "$@"

B="$DOTFILES/browser"
PY="$DOTFILES/sh/brave.py"
dry=""; ((DRY_RUN)) && dry="--dry-run"

step "Browser (Brave)"

# Copy $1 to root-owned $2 unless it is already identical.
install_policy() {
  if cmp -s "$1" "$2"; then skip "$3"; return; fi
  run as_root install -d -m 0755 "$(dirname "$2")"
  run as_root install -m 0644 "$1" "$2"
  ok "$3"
}

if is_macos; then
  if [[ ! -d "$BRAVE_APP" ]]; then
    # Normally step 04 has already installed it; this makes `make browser` work alone.
    info "installing brave-browser"
    run brew install --cask brave-browser
    ok "Brave"
  else
    skip "Brave"
  fi
  # Locked policies only count on macOS when "forced", i.e. in Managed
  # Preferences. Never overwrite one that MDM put there: only replace a file
  # this step wrote itself (its last copy is kept in the cache).
  managed="/Library/Managed Preferences/com.brave.Browser.plist"
  mine="${XDG_CACHE_HOME:-$HOME/.cache}/dev-setup/brave-managed.plist"
  tmp="$(mktemp)"; plutil -convert xml1 -o "$tmp" "$B/policies.json"
  if [[ -e "$managed" ]] && ! cmp -s "$managed" "$tmp" && ! cmp -s "$managed" "$mine"; then
    warn "$managed exists and was not written by dev-setup (MDM?); leaving it"
  else
    install_policy "$tmp" "$managed" "locked policies"
    ((DRY_RUN)) || { mkdir -p "$(dirname "$mine")"; cp "$tmp" "$mine"; }
  fi
  rm -f "$tmp"
  rc=0
  python3 "$PY" defaults "$B/recommended.json" $dry || rc=$?
  case $rc in 0) ok "default search: Google" ;; 10) skip "default search: Google" ;; *) exit $rc ;; esac
else
  if apt_installed brave-browser; then
    skip "Brave"
  else
    info "adding Brave's apt repository"
    run as_root install -m 0755 -d /usr/share/keyrings
    run as_root curl -fsSLo /usr/share/keyrings/brave-browser-archive-keyring.gpg \
      https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg
    run as_root curl -fsSLo /etc/apt/sources.list.d/brave-browser-release.sources \
      https://brave-browser-apt-release.s3.brave.com/brave-browser.sources
    run as_root apt-get update
    run as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y brave-browser
    ok "Brave"
  fi
  install_policy "$B/policies.json" /etc/brave/policies/managed/dev-setup.json "locked policies"
  install_policy "$B/recommended.json" /etc/brave/policies/recommended/dev-setup.json "default search: Google"
fi

# Brave rewrites Preferences on exit, so only touch it while Brave is closed.
if pgrep -x "$BRAVE_PROCESS" >/dev/null 2>&1; then
  warn "Brave is running: quit it and re-run sh/steps/18-browser.sh for vertical tabs and the plain new tab"
else
  rc=0
  python3 "$PY" prefs "$B/prefs.json" "$BRAVE_PROFILE/Preferences" $dry || rc=$?
  case $rc in 0) ok "vertical tabs, plain new tab" ;; 10) skip "vertical tabs, plain new tab" ;; *) exit $rc ;; esac
fi
