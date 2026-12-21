#!/usr/bin/env bash
# Choose the coding agent the nvim workspace starts beside the editor.
#   sh/agent.sh            show the current one
#   sh/agent.sh <name>     use <name> in new workspaces on this machine
# Machine-only: the choice lives in AGENT_CACHE, never in a tracked file.
# One window can still swap its agent in place with Ctrl-s u.
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

name="" flags=()
for arg in "$@"; do
  case "$arg" in
    --*) flags+=("$arg") ;;
    *) name=$arg ;;
  esac
done
parse_flags ${flags[@]+"${flags[@]}"}

current() {
  local v=""
  [[ -r "$AGENT_CACHE" ]] && read -r v < "$AGENT_CACHE" 2>/dev/null
  local a
  for a in "${CODING_AGENTS[@]}"; do [[ "$v" == "$a" ]] && { echo "$v"; return; }; done
  echo "${CODING_AGENTS[0]}"
}

if [[ -z "$name" ]]; then
  echo "workspace agent: $(current)   (choices: ${CODING_AGENTS[*]}; swap one window with Ctrl-s u)"
  exit 0
fi

known=0
for a in "${CODING_AGENTS[@]}"; do [[ "$name" == "$a" ]] && known=1; done
if ! ((known)); then
  warn "unknown agent: $name (choices: ${CODING_AGENTS[*]})"
  exit 2
fi
command -v "$name" >/dev/null 2>&1 || warn "$name isn't installed on this machine; new workspaces will fall back to ${CODING_AGENTS[0]}"

step "workspace agent"
if [[ "$(current)" == "$name" ]] && [[ -r "$AGENT_CACHE" ]]; then
  skip "$name"
  exit 0
fi
run mkdir -p "$(dirname "$AGENT_CACHE")"
if ((DRY_RUN)); then info "would write $name to $AGENT_CACHE"; else echo "$name" > "$AGENT_CACHE"; fi
ok "new workspaces start $name (open ones keep theirs; Ctrl-s u swaps)"
