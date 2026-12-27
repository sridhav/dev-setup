#!/usr/bin/env bash
# Brave: install it (macOS: cask in step 04; Linux: Brave's apt repo), then apply
# browser/: policies.json (locked, Google search included) and prefs.json
# (profile settings with no policy, e.g. vertical tabs);
# macOS adds policies-macos.json (Apple Passwords). Then, once per machine, asks
# to be the default browser and pins Brave to the Dock / panel.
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

# Brave's folder in your home must be yours. An installer or updater run with
# sudo can leave it owned by root, and then nothing here can write there.
fix_owner() {
  local d; d="$(dirname "$(dirname "$BRAVE_PROFILE")")"   # .../BraveSoftware
  if [[ -e "$d" ]] && [[ -n "$(find "$d" ! -user "$USER" -print -quit 2>/dev/null)" ]]; then
    run as_root chown -R "$USER" "$d"
    ok "made $d yours again"
  fi
}

# Force it: unlock Brave's folder (owner, locked flags, deny ACLs) with sudo.
unlock_brave_dir() {
  local d; d="$(dirname "$(dirname "$BRAVE_PROFILE")")"
  run as_root mkdir -p "$d"
  run as_root chown -R "$USER" "$d"
  if is_macos; then
    run as_root chflags -R nouchg,noschg "$d"
    run as_root chmod -R -N "$d" 2>/dev/null || true
  fi
  run as_root chmod -R u+rwX "$d"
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
  tmp="$(mktemp)"
  # Brave blocks the search-engine policy on any Mac not enrolled in MDM
  # ("This policy is blocked"), so leave it out there; set Google once by hand.
  python3 "$PY" merge --drop DefaultSearchProvider "$B/policies.json" "$B/policies-macos.json" | plutil -convert xml1 -o "$tmp" -
  if [[ -e "$managed" ]] && ! cmp -s "$managed" "$tmp" && ! cmp -s "$managed" "$mine"; then
    warn "$managed exists and was not written by dev-setup (MDM?); leaving it"
  else
    install_policy "$tmp" "$managed" "locked policies"
    ((DRY_RUN)) || { mkdir -p "$(dirname "$mine")"; cp "$tmp" "$mine"; }
  fi
  rm -f "$tmp"

  # Clear the old per-user search defaults: blocked too, they only show errors.
  if defaults read com.brave.Browser DefaultSearchProviderEnabled >/dev/null 2>&1; then
    for k in Enabled Name Keyword SearchURL SuggestURL; do run defaults delete com.brave.Browser "DefaultSearchProvider$k" 2>/dev/null || true; done
    ok "removed the blocked search defaults"
  fi
  info "search engine: Brave blocks setting it on Macs without MDM; pick Google once in brave://settings/search"

  fix_owner
  # Apple Passwords: macOS ships its extension helper's manifest for Chrome
  # only. Link it into Brave's profile so it follows macOS updates.
  host_src="/Library/Google/Chrome/NativeMessagingHosts/com.apple.passwordmanager.json"
  host_dst="$(dirname "$BRAVE_PROFILE")/NativeMessagingHosts/com.apple.passwordmanager.json"
  if [[ ! -e "$host_src" ]]; then
    warn "Apple Passwords helper not found ($host_src); needs macOS 15+"
  elif [[ -L "$host_dst" && "$(readlink "$host_dst")" == "$host_src" ]]; then
    skip "Apple Passwords helper"
  else
    # If the plain write fails, unlock the folder with sudo and write it as
    # root, then hand it back. A failure even then (macOS privacy protection,
    # which sudo can't override) only warns: it must not stop the install.
    link() { mkdir -p "$(dirname "$host_dst")" 2>/dev/null && ln -sfn "$host_src" "$host_dst" 2>/dev/null; }
    if ((DRY_RUN)); then
      info "would link $host_dst"
    elif link; then
      ok "Apple Passwords helper"
    elif unlock_brave_dir && { link || { as_root mkdir -p "$(dirname "$host_dst")" && as_root ln -sfn "$host_src" "$host_dst" && as_root chown -h "$USER" "$host_dst"; }; }; then
      ok "Apple Passwords helper (after unlocking Brave's folder with sudo)"
    else
      warn "macOS still refuses $(dirname "$host_dst"): give your terminal Full Disk Access (System Settings → Privacy & Security), then re-run make browser"
    fi
  fi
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
  install_policy "$B/policies.json" /etc/brave/policies/managed/dev-setup.json "locked policies (incl. Google search)"
  # Google search used to be a recommended policy, which Brave's own first-run
  # choice overrides; it is locked now, so drop the old file.
  [[ -e /etc/brave/policies/recommended/dev-setup.json ]] && run as_root rm -f /etc/brave/policies/recommended/dev-setup.json
fi

is_linux && fix_owner
# Brave rewrites Preferences on exit, so only touch it while Brave is closed.
if pgrep -x "$BRAVE_PROCESS" >/dev/null 2>&1; then
  warn "Brave is running: quit it and re-run sh/steps/18-browser.sh for vertical tabs and the plain new tab"
else
  rc=0
  python3 "$PY" prefs "$B/prefs.json" "$BRAVE_PROFILE/Preferences" $dry 2>/dev/null || rc=$?
  if [[ $rc != 0 && $rc != 10 ]]; then   # permission error: unlock with sudo, try once more
    unlock_brave_dir && { rc=0; python3 "$PY" prefs "$B/prefs.json" "$BRAVE_PROFILE/Preferences" $dry || rc=$?; }
  fi
  case $rc in
    0) ok "vertical tabs, plain new tab" ;;
    10) skip "vertical tabs, plain new tab" ;;
    *) warn "macOS still refuses $BRAVE_PROFILE/Preferences: give your terminal Full Disk Access (System Settings → Privacy & Security), then re-run make browser" ;;
  esac
fi

# Default browser and Dock/panel pin: done once per machine (marker files), so
# changing your mind later in the OS is never undone by `make update`.
mark="${XDG_CACHE_HOME:-$HOME/.cache}/dev-setup"
if [[ -e "$mark/brave-default-asked" ]]; then
  skip "default browser (asked before)"
elif is_macos; then
  current="$(osascript -l JavaScript -e 'ObjC.import("AppKit"); $.NSWorkspace.sharedWorkspace.URLForApplicationToOpenURL($.NSURL.URLWithString("https://example.com")).path.js' 2>/dev/null || true)"
  if [[ "$current" == "$BRAVE_APP" ]]; then
    skip "default browser"
  else
    info "macOS will ask to confirm Brave as the default browser"
    run duti -s com.brave.Browser http
    run duti -s com.brave.Browser https
    ((DRY_RUN)) || { mkdir -p "$mark"; touch "$mark/brave-default-asked"; }
    ok "default browser"
  fi
elif [[ -z "${XDG_CURRENT_DESKTOP:-}" ]]; then
  skip "default browser (no desktop session)"
elif [[ "$(xdg-settings get default-web-browser 2>/dev/null || true)" == brave-browser.desktop ]]; then
  skip "default browser"
else
  run xdg-settings set default-web-browser brave-browser.desktop
  ((DRY_RUN)) || { mkdir -p "$mark"; touch "$mark/brave-default-asked"; }
  ok "default browser"
fi

pinned=0
if [[ -e "$mark/brave-pinned" ]]; then
  skip "pinned (done before)"
elif is_macos; then
  if defaults read com.apple.dock persistent-apps 2>/dev/null | grep -qE 'Brave(%20| )Browser\.app'; then
    skip "pinned to the Dock"; pinned=1
  else
    run defaults write com.apple.dock persistent-apps -array-add \
      "<dict><key>tile-data</key><dict><key>file-data</key><dict><key>_CFURLString</key><string>file://${BRAVE_APP// /%20}/</string><key>_CFURLStringType</key><integer>15</integer></dict></dict></dict>"
    run killall Dock
    ok "pinned to the Dock"; pinned=1
  fi
elif [[ "${XDG_CURRENT_DESKTOP:-}" == *GNOME* ]]; then
  favs="$(gsettings get org.gnome.shell favorite-apps 2>/dev/null || true)"
  if [[ "$favs" == *brave-browser.desktop* ]]; then
    skip "pinned to the dock"; pinned=1
  else
    favs="${favs%]}"; [[ "$favs" == "[" || "$favs" == "@as [" ]] && favs="['brave-browser.desktop']" || favs="$favs, 'brave-browser.desktop']"
    run gsettings set org.gnome.shell favorite-apps "$favs"
    ok "pinned to the dock"; pinned=1
  fi
elif [[ "${XDG_CURRENT_DESKTOP:-}" == *Cinnamon* ]]; then
  rc=0; python3 "$PY" pin-cinnamon brave-browser.desktop $dry || rc=$?
  case $rc in 0) ok "pinned to the panel"; pinned=1 ;; 10) skip "pinned to the panel"; pinned=1 ;; 11) skip "pin (no Cinnamon panel config yet)" ;; *) exit $rc ;; esac
else
  skip "pin (no GNOME or Cinnamon session)"
fi
((pinned && !DRY_RUN)) && { mkdir -p "$mark"; touch "$mark/brave-pinned"; }
true
