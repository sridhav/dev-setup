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
#
# Gateways (opencode/gateways): any gateway whose key is in the environment
# (OPENROUTER_API_KEY, AI_GATEWAY_API_KEY, TOGETHER_API_KEY, DEEPINFRA_API_KEY,
# ...) shows up in OpenCode's model list, plan or not. OpenCode already enables
# a models.dev provider when its variable is set; this adds the rest: it copies
# an alias (TOGETHER_AI_API_KEY ...) into the variable OpenCode reads, adds the
# provider to the plan's enabled_providers (which would hide it otherwise), and
# uses a private server, since the shared one never sees keys exported after
# it started. The plan's default model stays the default.
_opencode_gateways() { # sets reply=(provider ids found); exports, so call it in the subshell
  reply=()
  local file=${DEV_SETUP_DIR:-}/opencode/gateways prov var alias
  [[ -r $file ]] || return 0
  while read -r prov var alias; do
    [[ -z $prov || $prov == \#* ]] && continue
    if [[ -z ${(P)var:-} ]]; then
      [[ $prov == vercel && ${1:-} == tokenpass ]] && continue # never a paid key over Token Pass
      for alias in ${=alias}; do
        [[ -n ${(P)alias:-} ]] && { export $var=${(P)alias}; break; }
      done
    fi
    [[ -n ${(P)var:-} ]] && reply+=($prov)
  done < $file
}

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
  [[ -n $plan && ! -r ${DEV_SETUP_DIR:-}/opencode/$plan.json ]] && plan=""
  local server=(--standalone)
  [[ " $* " == *" --server "* || " $* " == *" --standalone "* || ${1:-} == serve ]] && server=()
  (
    if [[ $plan == tokenpass ]]; then
      [[ -r $dir/tokenpass.zsh ]] && source "$dir/tokenpass.zsh"
      [[ -r $dir/opencode-tokenpass.json ]] && export OPENCODE_CONFIG="$dir/opencode-tokenpass.json"
    fi
    local reply; _opencode_gateways $plan; local gateways=($reply)
    if [[ -z $plan ]]; then
      ((${#gateways})) || server=() # nothing to add: OpenCode untouched
      command opencode "$@" "${server[@]}"
      return
    fi
    local content="$(<"$DEV_SETUP_DIR/opencode/$plan.json")" key='"enabled_providers": [' extra="" prov
    for prov in $gateways; do
      [[ $content == *"\"$prov\""* ]] || extra+="\"$prov\", "
    done
    [[ -n $extra ]] && content=${content/"$key"/$key$extra}
    export OPENCODE_CONFIG_CONTENT=$content
    command opencode "$@" "${server[@]}"
  )
}
