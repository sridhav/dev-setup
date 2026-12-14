# Tells you when this dev setup has updates on the remote.
# Once a day a silent background `git fetch` counts the new commits; the count
# is shown after your next command (not on the first prompt, which would trip
# Powerlevel10k's instant-prompt warning). It never applies updates itself.

# This file is a symlink into the repo; resolve it to find the repo root.
typeset -g _DEV_SETUP_REPO=${${(%):-%x}:A:h:h:h}
typeset -g _DEV_SETUP_CACHE=$HOME/.cache/dev-setup

() {
  [[ -d $_DEV_SETUP_REPO/.git ]] || return
  mkdir -p $_DEV_SETUP_CACHE
  local stamp=$_DEV_SETUP_CACHE/last-check
  # Skip if we already checked in the last 24h.
  [[ -f $stamp && -z $(find $stamp -mmin +1440 2>/dev/null) ]] && return
  touch $stamp
  {
    GIT_TERMINAL_PROMPT=0 git -C $_DEV_SETUP_REPO fetch --quiet || return
    local n=$(git -C $_DEV_SETUP_REPO rev-list --count 'HEAD..@{upstream}' 2>/dev/null)
    if (( ${n:-0} > 0 )); then print $n >| $_DEV_SETUP_CACHE/behind; else rm -f $_DEV_SETUP_CACHE/behind; fi
  } &>/dev/null &!
}

# Stop orphaned Neovim servers. Neovim is a window process plus an
# `nvim --embed` server; when the window side dies without a clean exit (a tmux
# pane or terminal closed under it) the server can live on, re-parented to
# init, with nothing able to reach it again. They grew to ~1 GB each over a
# couple of days and ignored SIGTERM, hence the KILL after a grace period. An
# `--embed` server whose parent is pid 1 is always unreachable, so nothing
# reachable is lost. Silent and in the background, on every new shell.
() {
  {
    local -a pids
    pids=(${(f)"$(ps -A -o pid=,ppid=,args= | awk '$2 == 1 && $3 ~ /(^|\/)nvim$/ && $4 == "--embed" {print $1}')"})
    (( $#pids )) || return
    kill $pids
    sleep 5
    kill -9 $pids
  } &>/dev/null &!
}

# Log which Homebrew commands you run, for `make update`'s offer to remove the
# ones unused in 30 days (sh/brew-prune.sh). One empty file per command in
# brew-used/, whose modified time is the last run. No subprocess: $commands is
# zsh's own command table and `: >|` is a builtin, so it costs nothing per
# command. Catches each command in a pipeline or list, and through one alias.
typeset -g _DEV_SETUP_USED=$_DEV_SETUP_CACHE/brew-used
[[ -d $_DEV_SETUP_USED ]] || { mkdir -p $_DEV_SETUP_USED && : >| $_DEV_SETUP_USED/.since }
_dev_setup_log_brew() {
  [[ -n $HOMEBREW_PREFIX ]] || return
  local w next=1 p
  for w in ${(z)1}; do
    case $w in
      ('|'|'||'|'&&'|';'|'|&'|'&') next=1; continue ;;
    esac
    (( next )) || continue
    case $w in
      (*=*|sudo|command|builtin|exec|noglob|nocorrect|time|env) continue ;;
    esac
    next=0
    [[ -n ${aliases[$w]} ]] && w=${${(z)aliases[$w]}[1]}
    p=${commands[$w]}
    [[ $p == $HOMEBREW_PREFIX/* ]] && : >| $_DEV_SETUP_USED/${w:t} 2>/dev/null
  done
}
autoload -Uz add-zsh-hook
add-zsh-hook preexec _dev_setup_log_brew

typeset -gi _dev_setup_prompts=0
_dev_setup_notice() {
  (( ++_dev_setup_prompts < 2 )) && return
  add-zsh-hook -d precmd _dev_setup_notice
  local f=$_DEV_SETUP_CACHE/behind
  [[ -s $f ]] && print -P "%F{#f9e2af}󰚰 dev-setup: $(<$f) update(s) available. Run: make -C $_DEV_SETUP_REPO update%f"
}
autoload -Uz add-zsh-hook
add-zsh-hook precmd _dev_setup_notice
