#!/usr/bin/env bash
# Remove what this setup used to install (RETIRED in lib.sh), once its replacement works; move off removed theme profiles.
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../lib.sh"
parse_flags "$@"
load_brew || true

step "Remove retired tools"
for entry in "${RETIRED[@]}"; do
  kind="${entry%%|*}"; rest="${entry#*|}"
  target="${rest%%|*}"; check="${rest#*|}"
  case "$kind" in
    path) present() { [[ -e "$target" || -L "$target" ]]; } ;;
    brew) present() { command -v brew >/dev/null 2>&1 && brew list --formula "$target" >/dev/null 2>&1; } ;;
    *) warn "unknown RETIRED kind: $entry"; continue ;;
  esac
  if ! present; then skip "$target gone"; continue; fi
  if ! (eval "$check") >/dev/null 2>&1; then
    warn "keeping $target: its replacement isn't working yet ($check)"
    continue
  fi
  if [[ "$kind" == brew && -n "$(brew uses --installed "$target" 2>/dev/null)" ]]; then
    skip "$target (other formulae still need it)"
    continue
  fi
  case "$kind" in
    path) run rm -rf "$target" ;;
    brew) run brew uninstall "$target" ;;
  esac
  ok "removed $target"
done

# A theme profile THEME_PROFILES no longer has (scleral, kanso-scleral and the
# Kanso Paper family went in 2026-12) leaves Ghostty's theme.conf naming a theme
# that is gone. Move such a machine to cornea-clear, keeping its mode.
pf=""
[[ -r "$THEME_PROFILE_CACHE" ]] && read -r pf < "$THEME_PROFILE_CACHE" || true
if [[ -n "$pf" ]] && ! profile_field "$pf" 1 >/dev/null; then
  info "theme profile $pf was removed; switching to cornea-clear"
  run "$SCRIPTS/theme.sh" --cornea-clear
else
  skip "theme profile ${pf:-catppuccin}"
fi
