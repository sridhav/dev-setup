# opencode: with Token Pass plugged in (sh/tokenpass.sh, make tokenpass-on),
# layer the tracked models and agents (opencode/tokenpass.json) and this
# machine's Token Pass key over OpenCode's own config. Plugged out, opencode
# runs untouched.
#
# Read at launch, not at shell startup, so `make tokenpass-on/off` reaches a
# shell that was already open. The key is loaded in a subshell, so it never
# sits in the interactive shell's environment.
#
# --standalone: OpenCode 2.x otherwise talks to a shared background service
# (`opencode serve --service`) that was started with someone else's
# environment and would ignore OPENCODE_CONFIG*. The private server lives and
# dies with this opencode.
opencode() {
  local state="" dir="${XDG_CONFIG_HOME:-$HOME/.config}/dev-setup"
  local cache="${XDG_CACHE_HOME:-$HOME/.cache}/dev-setup/tokenpass"
  [[ -r $cache ]] && read -r state < "$cache" 2>/dev/null
  if [[ $state != on || ! -r ${DEV_SETUP_DIR:-}/opencode/tokenpass.json ]]; then
    command opencode "$@"
    return
  fi
  local server=(--standalone)
  [[ " $* " == *" --server "* || " $* " == *" --standalone "* || ${1:-} == serve ]] && server=()
  (
    [[ -r $dir/tokenpass.zsh ]] && source "$dir/tokenpass.zsh"
    [[ -r $dir/opencode-tokenpass.json ]] && export OPENCODE_CONFIG="$dir/opencode-tokenpass.json"
    export OPENCODE_CONFIG_CONTENT="$(<"$DEV_SETUP_DIR/opencode/tokenpass.json")"
    command opencode "$@" "${server[@]}"
  )
}
