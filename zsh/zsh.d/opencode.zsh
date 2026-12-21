# opencode: with a plan plugged in, layer its tracked models and agents over
# OpenCode's own config. Plugged out, opencode runs untouched. One plan at a
# time (turning one on turns the other off):
#   Token Pass (sh/tokenpass.sh, make tokenpass-on): opencode/tokenpass.json
#     plus this machine's Token Pass key;
#   OpenCode Go (sh/opencode-go.sh, make opencode-go-on): opencode/go.json,
#     signed in through OpenCode's own `opencode auth login opencode`.
#
# Read at launch, not at shell startup, so `make tokenpass-on/off` and
# `make opencode-go-on/off` reach a shell that was already open. The key is
# loaded in a subshell, so it never sits in the interactive shell's
# environment.
#
# --standalone: OpenCode 2.x otherwise talks to a shared background service
# (`opencode serve --service`) that was started with someone else's
# environment and would ignore OPENCODE_CONFIG*. The private server lives and
# dies with this opencode.
opencode() {
  local state="" plan="" dir="${XDG_CONFIG_HOME:-$HOME/.config}/dev-setup"
  local cache="${XDG_CACHE_HOME:-$HOME/.cache}/dev-setup"
  [[ -r $cache/tokenpass ]] && read -r state < "$cache/tokenpass" 2>/dev/null
  [[ $state == on ]] && plan=tokenpass
  if [[ -z $plan ]]; then
    state=""
    [[ -r $cache/opencode-go ]] && read -r state < "$cache/opencode-go" 2>/dev/null
    [[ $state == on ]] && plan=go
  fi
  if [[ -z $plan || ! -r ${DEV_SETUP_DIR:-}/opencode/$plan.json ]]; then
    command opencode "$@"
    return
  fi
  local server=(--standalone)
  [[ " $* " == *" --server "* || " $* " == *" --standalone "* || ${1:-} == serve ]] && server=()
  (
    if [[ $plan == tokenpass ]]; then
      [[ -r $dir/tokenpass.zsh ]] && source "$dir/tokenpass.zsh"
      [[ -r $dir/opencode-tokenpass.json ]] && export OPENCODE_CONFIG="$dir/opencode-tokenpass.json"
    fi
    export OPENCODE_CONFIG_CONTENT="$(<"$DEV_SETUP_DIR/opencode/$plan.json")"
    command opencode "$@" "${server[@]}"
  )
}
