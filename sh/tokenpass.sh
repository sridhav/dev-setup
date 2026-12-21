#!/usr/bin/env bash
# OpenCode on Vercel Token Pass, plugged in and out on this machine.
#   sh/tokenpass.sh            status
#   sh/tokenpass.sh on         plug in: the first time, set up a Token Pass-scoped
#                              key with the Vercel CLI (previewed, then asked)
#   sh/tokenpass.sh off        plug out: OpenCode goes back to its own config;
#                              the key stays, so `on` is instant next time
#   sh/tokenpass.sh rotate     new key / other team (vercel token-pass --reconfigure)
#
# Only a Token Pass-scoped key is used: it fails with 429 (5-hour window) or
# 403 (monthly allowance) instead of falling back to paid AI Gateway credits.
# The key and the CLI's OpenCode entry go to TOKENPASS_DIR, never to a tracked
# file (on macOS the key itself sits in the Keychain). The models and agents
# are tracked in opencode/tokenpass.json; zsh/zsh.d/opencode.zsh layers both
# over OpenCode's own config while this is on.
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

cmd="" flags=()
for arg in "$@"; do
  case "$arg" in
    --*) flags+=("$arg") ;;
    *) cmd=$arg ;;
  esac
done
parse_flags ${flags[@]+"${flags[@]}"}

state() { local v=""; [[ -r "$TOKENPASS_STATE" ]] && read -r v < "$TOKENPASS_STATE" 2>/dev/null; [[ "$v" == on ]] && echo on || echo off; }
set_up() { [[ -s "$TOKENPASS_RC" || -s "$TOKENPASS_OPENCODE" ]]; }
write_state() {
  run mkdir -p "$(dirname "$TOKENPASS_STATE")"
  if ((DRY_RUN)); then info "would write $1 to $TOKENPASS_STATE"; else echo "$1" > "$TOKENPASS_STATE"; fi
}

# The installed CLI if there is one, else the latest through npx.
vercel_cli() {
  if command -v vercel >/dev/null 2>&1; then vercel "$@"; else npx --yes vercel@latest "$@"; fi
}

setup() { # extra args for `vercel token-pass setup`
  command -v opencode >/dev/null 2>&1 || { warn "opencode isn't installed (make install)"; exit 1; }
  if ! vercel_cli whoami >/dev/null 2>&1; then
    warn "Not logged in to Vercel. First:"
    info "vercel login"
    info "then subscribe in the dashboard: AI Gateway → Token Pass (\$5/month)"
    info "then run this again"
    exit 1
  fi
  run mkdir -p "$TOKENPASS_DIR"
  run chmod 700 "$TOKENPASS_DIR"
  if [[ ! -s "$TOKENPASS_OPENCODE" ]] && ! ((DRY_RUN)); then
    echo '{ "$schema": "https://opencode.ai/config.json" }' > "$TOKENPASS_OPENCODE"
  fi
  local args=(--agent opencode
    --agent-config "opencode=$TOKENPASS_OPENCODE"
    --shell-rc "$TOKENPASS_RC"
    --name "opencode-token-pass-$(hostname -s)")
  info "preview (nothing written yet):"
  vercel_cli token-pass setup "${args[@]}" "$@" --dry-run || exit 1
  ((DRY_RUN)) && exit 0
  printf '  Apply this? [y/N] '
  local a; read -r a
  [[ "$a" == [yY]* ]] || { info "nothing changed"; exit 0; }
  vercel_cli token-pass setup "${args[@]}" "$@" || exit 1
  chmod 600 "$TOKENPASS_RC" "$TOKENPASS_OPENCODE" 2>/dev/null
}

case "$cmd" in
  "")
    echo "Token Pass for OpenCode: $(state)"
    if set_up; then echo "  key: set up on this machine ($TOKENPASS_DIR)"; else echo "  key: not set up (make tokenpass-on)"; fi
    echo "  usage: Vercel dashboard → AI Gateway → Token Pass (allowance, 5-hour window, UTC resets)"
    ;;
  on)
    step "Token Pass for OpenCode"
    set_up || setup
    if [[ "$(state)" == on ]]; then skip "on"; exit 0; fi
    write_state on
    if [[ -r "$OPENCODE_GO_STATE" ]] && grep -qx on "$OPENCODE_GO_STATE"; then
      if ((DRY_RUN)); then info "would write off to $OPENCODE_GO_STATE"; else echo off > "$OPENCODE_GO_STATE"; fi
      info "OpenCode Go turned off (one plan at a time; make opencode-go-on switches back)"
    fi
    opencode_replan
    ok "on: opencode now uses Token Pass (GLM 5.3 by default)"
    ;;
  rotate)
    step "Token Pass key"
    setup --reconfigure
    ok "done"
    ;;
  off)
    step "Token Pass for OpenCode"
    if [[ "$(state)" == off ]]; then skip "off"; exit 0; fi
    write_state off
    opencode_replan
    ok "off: opencode uses its own config again (the key stays; make tokenpass-on turns it back on)"
    ;;
  *) warn "usage: $0 [on|off|rotate]"; exit 2 ;;
esac
