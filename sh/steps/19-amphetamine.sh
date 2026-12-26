#!/usr/bin/env bash
# Mac App Store apps (MAS_APPS, via mas) and Amphetamine's settings: keep the
# Mac awake with no time limit, move the cursor when idle, start at login.
# macOS only: Linux has no Amphetamine.
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../lib.sh"
parse_flags "$@"

step "Mac App Store apps (Amphetamine)"
if ! is_macos; then skip "macOS only"; exit 0; fi

for entry in "${MAS_APPS[@]}"; do
  id="${entry%%|*}" name="${entry#*|}"
  if [[ -d "/Applications/$name.app" ]]; then skip "$name"; continue; fi
  if ! command -v mas >/dev/null 2>&1; then
    ((DRY_RUN)) && { info "would install $name with mas (step 03 installs mas)"; continue; }
    warn "mas missing (step 03 installs it)"; exit 1
  fi
  info "installing $name from the App Store"
  # `get` adds a free app you never had; `install` one you already own.
  if run mas get "$id" 2>/dev/null || run mas install "$id"; then
    ok "$name"
  else
    warn "$name: sign in to the App Store, or install it from macappstore://apps.apple.com/app/id$id"
  fi
done

APP=/Applications/Amphetamine.app
[[ -d "$APP" ]] || exit 0

# Settings live in the app's sandbox container. Write only the keys that
# differ, with Amphetamine closed (it would overwrite them), then reopen it.
prefs="$HOME/Library/Containers/com.if.Amphetamine/Data/Library/Preferences/com.if.Amphetamine"
spec="$DOTFILES/amphetamine/settings.json"
rc=0; python3 "$SCRIPTS/brave.py" defaults "$spec" --domain "$prefs" --dry-run >/dev/null || rc=$?
if [[ $rc == 10 ]]; then
  skip "Amphetamine settings"
elif [[ $rc == 0 ]]; then
  was_running=0; pgrep -xq Amphetamine && was_running=1
  ((was_running)) && run osascript -e 'tell application "Amphetamine" to quit'
  ((DRY_RUN)) || sleep 2
  python3 "$SCRIPTS/brave.py" defaults "$spec" --domain "$prefs" $( ((DRY_RUN)) && echo --dry-run ) | sed 's/^/    /'
  run open -gj "$APP"
  ok "Amphetamine settings (cursor movement on, session at launch and wake)"
  # Amphetamine turns cursor movement back off unless it may control the
  # cursor (Accessibility). macOS lets only you grant that, so open the page.
  if ((!DRY_RUN)); then
    sleep 4
    if [[ "$(defaults read "$prefs" "Enable Mouse Movement" 2>/dev/null)" != 1 ]]; then
      warn "allow Amphetamine under Accessibility (opening it now), then re-run sh/steps/19-amphetamine.sh"
      open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
    fi
  fi
else
  warn "could not read Amphetamine's settings"; exit 1
fi

# Open at login, hidden. System Events asks once for permission to do this.
if osascript -e 'tell application "System Events" to get the name of every login item' 2>/dev/null | grep -q Amphetamine; then
  skip "Amphetamine opens at login"
else
  run osascript -e "tell application \"System Events\" to make login item at end with properties {path:\"$APP\", hidden:true}" >/dev/null
  ok "Amphetamine opens at login"
fi
