#!/usr/bin/env bash
# OpenCode on an OpenCode Go subscription, plugged in and out on this machine.
#   sh/opencode-go.sh          show whether it's on and signed in
#   sh/opencode-go.sh on       plug in (first time: sign in to OpenCode)
#   sh/opencode-go.sh off      plug out: OpenCode goes back to its own config;
#                              the sign-in stays, so `on` is instant next time
#
# The models and agents are tracked in opencode/go.json; zsh/zsh.d/opencode.zsh
# layers it over OpenCode's own config while this is on. The sign-in is
# OpenCode's own (`opencode auth login opencode`), stored in OpenCode's data
# dir: nothing secret is written by this repo. Turning Go on turns Token Pass
# off (sh/tokenpass.sh), and the other way round.
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

cmd="" flags=()
for arg in "$@"; do
  case "$arg" in
    --*) flags+=("$arg") ;;
    *) cmd=$arg ;;
  esac
done
parse_flags ${flags[@]+"${flags[@]}"}

state() { local v=""; [[ -r "$OPENCODE_GO_STATE" ]] && read -r v < "$OPENCODE_GO_STATE" 2>/dev/null; [[ "$v" == on ]] && echo on || echo off; }
write_state() { # file value
  run mkdir -p "$(dirname "$1")"
  if ((DRY_RUN)); then info "would write $2 to $1"; else echo "$2" > "$1"; fi
}
signed_in() { command opencode auth list 2>/dev/null | grep -qi 'opencode'; }

case "$cmd" in
  "")
    echo "OpenCode Go: $(state)"
    if signed_in; then echo "  sign-in: OpenCode account connected on this machine"; else echo "  sign-in: not yet (make opencode-go-on)"; fi
    echo "  usage: /usage in OpenCode, or https://opencode.ai/console/go (5-hour, weekly and monthly allowance)"
    echo "  keep \"Use balance\" off there: at the limit Go then stops instead of billing your balance"
    ;;
  on)
    step "OpenCode Go"
    command -v opencode >/dev/null 2>&1 || { warn "opencode isn't installed (make install)"; exit 1; }
    if ! signed_in; then
      info "sign in with the OpenCode account that has the Go subscription (https://opencode.ai/console/go)"
      if ((DRY_RUN)); then info "would run: opencode auth login opencode"
      else command opencode auth login opencode || exit 1
      fi
      ((DRY_RUN)) || signed_in || { warn "not signed in; nothing changed"; exit 1; }
    fi
    if [[ "$(state)" == on ]]; then skip "on"; exit 0; fi
    write_state "$OPENCODE_GO_STATE" on
    if [[ -r "$TOKENPASS_STATE" ]] && grep -qx on "$TOKENPASS_STATE"; then
      write_state "$TOKENPASS_STATE" off
      info "Token Pass turned off (one plan at a time; make tokenpass-on switches back)"
    fi
    opencode_replan
    ok "on: opencode now uses OpenCode Go (GLM 5.3 by default)"
    ;;
  off)
    step "OpenCode Go"
    if [[ "$(state)" == off ]]; then skip "off"; exit 0; fi
    write_state "$OPENCODE_GO_STATE" off
    opencode_replan
    ok "off: opencode uses its own config again (the sign-in stays; make opencode-go-on turns it back on)"
    ;;
  *) warn "usage: $0 [on|off]"; exit 2 ;;
esac
