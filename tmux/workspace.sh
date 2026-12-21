#!/bin/sh
# Keys for an nvim workspace (zsh/zsh.d/workspace.zsh): the editor plus a
# Claude pane and a shell pane in one tmux window. Bound in tmux/tmux.conf.
#
#   workspace.sh hide          Ctrl-s a: hide / show the Claude + shell column
#   workspace.sh pop claude    Ctrl-s i: pop up the agent and jump in; again: back
#   workspace.sh swap y|f      Ctrl-s u: swap the agent pane between Claude and
#                              OpenCode, in place (the old one is stopped):
#                              y resumes the window's session, f starts fresh
#   workspace.sh agent <pane> <agent> [fresh]  start one, resuming the window's session
#   workspace.sh replan        OpenCode's plan changed: restart its open panes
#   workspace.sh pop term      Ctrl-s t: same for the shell
#   workspace.sh pop editor    Ctrl-s e: back to the editor; restarts nvim if it quit
#   workspace.sh toggle <role> Ctrl-s h n / c / t: hide or show neovim / Claude /
#                              the shell on its own (out of the window, still running)
#   workspace.sh prune         hook: drop hidden panes whose window has closed
#   workspace.sh branch <dir>  the bar: the folder's git branch
#   workspace.sh branches      Ctrl-s w / s: record each window's git branch for the tree
#   workspace.sh mouse         Ctrl-s m: lock / unlock the mouse in every session and nvim
#   workspace.sh reap          hook + new shells: stop orphaned nvim / Claude / helpers
#
# "Pop" remembers whether the column was hidden, so going back to the editor
# hides it again: the side panes come up when wanted and get out of the way.

# Orphans: programs whose terminal went away (a pane, window or session closed
# under them) but which kept running, re-parented to init, where nothing can
# ever reach them again. Neovim's `--embed` server is the usual one (they grew
# to ~1 GB each over days and ignored SIGTERM); Claude, the helper servers it
# starts (MCP, its plugins) and Neovim's language servers can be left behind
# the same way. Three tests, all of which must hold, so nothing is stopped
# that is meant to be running:
#   1. it's one of those programs, by name (never ollama, colima, docker, a dev
#      server), and not `claude -p` / a Claude service; OpenCode's TUI and the
#      private server `--standalone` gives it (`serve --stdio`) count, never
#      its shared `serve --service` daemon, `opencode run` or a `serve` you ran;
#   2. it's orphaned: its parent is init (or a Linux desktop's systemd --user);
#   3. its terminal is gone: the tmux pane named in its environment
#      (TMUX_PANE) no longer exists, or it was started in a Ghostty tab outside
#      tmux. A job started by launchd, cron or a GUI carries neither, so it is
#      never touched, even though it is orphaned too.
# Run on pane / window / session close (tmux/tmux.conf) and by every new shell
# (zsh/zsh.d/dev-setup.zsh). Needs no tmux, so it comes before any tmux call.
if [ "$1" = reap ]; then
  orphans() {
    # Orphans go to pid 1, or on a Linux desktop to the user's systemd.
    ps -U "$(id -u)" -o pid=,ppid=,args= | awk '
      { pid = $1; ppid = $2; $1 = $2 = ""; a[pid] = substr($0, 3); p[pid] = ppid; o[++n] = pid }
      END {
        r[1] = 1
        for (i = 1; i <= n; i++) if (a[o[i]] ~ /^(\/usr)?\/lib\/systemd\/systemd --user/) r[o[i]] = 1
        for (i = 1; i <= n; i++) {
          x = o[i]; if (!(p[x] in r)) continue
          c = a[x]; split(c, w, " "); b = w[1]; sub(/.*\//, "", b)
          if (b == "nvim" && c ~ / --embed/) print x
          else if (b == "claude" && c !~ /daemon|serve|--bg|remote| -p( |$)| --print/) print x
          else if (b == "opencode" && c !~ /--service| run( |$)/ && (c !~ / serve( |$)/ || c ~ /--stdio/)) print x
          else if (b ~ /^(gopls|marksman|lua-language-server|rust-analyzer|clangd|terraform-ls|taplo|helm_ls|jdtls|ruff)$/) print x
          else if (c ~ /language-server|langserver|\/mason\/packages\//) print x
          else if (b ~ /^(node|npx|npm|bun|deno|uv|uvx|python[0-9.]*)$/ && c ~ /mcp|\/\.claude\//) print x
        }
      }' | while read -r x; do gone_terminal "$x" && echo "$x"; done
  }
  envof() { # the process's environment, one VAR=value per line
    if [ -r "/proc/$1/environ" ]; then tr '\0' '\n' <"/proc/$1/environ"
    else ps -E -p "$1" -o command= 2>/dev/null | tr ' ' '\n'; fi
  }
  gone_terminal() {
    e=$(envof "$1")
    pane=$(printf '%s\n' "$e" | sed -n 's/^TMUX_PANE=//p' | head -1)
    if [ -n "$pane" ]; then
      sock=$(printf '%s\n' "$e" | sed -n 's/^TMUX=\([^,]*\),.*/\1/p' | head -1)
      ! tmux ${sock:+-S "$sock"} list-panes -a -F '#{pane_id}' 2>/dev/null | grep -qx -- "$pane"
    else
      printf '%s\n' "$e" | grep -qx 'TERM_PROGRAM=ghostty'
    fi
  }
  # One sweep at a time: closing a session fires several hooks at once.
  lock=${TMPDIR:-/tmp}/dev-setup-reap.$(id -u)
  find "$lock" -maxdepth 0 -mmin +1 -exec rmdir {} \; 2>/dev/null # a sweep that died
  mkdir "$lock" 2>/dev/null || exit 0
  # Never outlive 10 seconds, whatever happens (normally it is gone in ~1).
  (sleep 10 && kill -9 $$) 2>/dev/null &
  guard=$!
  trap 'kill $guard 2>/dev/null; rmdir "$lock"' EXIT
  sleep "${2:-1}" # let what the closed terminal hung up finish exiting
  alive() { for x in $1; do kill -0 "$x" 2>/dev/null && return 0; done; return 1; }
  # Twice: stopping a Claude orphans its own helpers, caught by the second pass.
  for pass in 1 2; do
    pids=$(orphans)
    [ -n "$pids" ] || break
    kill $pids 2>/dev/null
    # Up to 2s to exit, checked every 0.2s, so a quick exit isn't waited on.
    n=0
    while alive "$pids" && [ $n -lt 10 ]; do sleep 0.2; n=$((n + 1)); done
    # KILL only what is still an orphan by the same rules (not a reused pid).
    left=$(orphans | grep -Fx "$(printf '%s\n' $pids)")
    [ -n "$left" ] && kill -9 $left 2>/dev/null
    sleep 0.3
  done
  exit 0
fi

# The bar's git branch (tmux/tmux.conf status-right): "  main" for the
# folder, the commit when detached, nothing outside a repo. First, before any
# tmux call: the bar runs it every status-interval, so it does only git.
if [ "$1" = branch ]; then
  br=$(git -C "$2" symbolic-ref --short -q HEAD 2>/dev/null || git -C "$2" rev-parse --short HEAD 2>/dev/null)
  [ -n "$br" ] && printf '  %s' "$br"
  exit 0
fi

# Ctrl-s m: lock the mouse everywhere, or unlock it. tmux's `mouse` stays on
# throughout: switched off, Ghostty takes the clicks back and a double or
# triple click selects text. Locking instead removes every tmux mouse binding,
# in all key tables and so in every session, which leaves tmux swallowing each
# click. They are saved first and put back on unlock. Neovim asks tmux for the
# mouse itself, so each one is told too, through the server address it left in
# its pane's @nvim_server (nvim/lua/config/autocmds.lua); a Neovim started
# later reads @mouse_locked itself.
MOUSE_KEYS=${XDG_CACHE_HOME:-$HOME/.cache}/dev-setup/mouse-keys.conf
mouse_bindings() { # "table key" for every mouse binding
  tmux list-keys | awk '{for (i = 1; i < NF; i++) if ($i == "-T") { print $(i+1), $(i+2); break }}' \
    | grep -E ' [A-Za-z0-9]*(Mouse|Wheel|Click)'
}
unbind_mouse() {
  mouse_bindings | while read -r table key; do tmux unbind -T "$table" "$key"; done
}
if [ "$1" = mouse ]; then
  if [ "$2" = relock ]; then # tmux.conf, on a reload while locked
    # Locked by an older version that saved nothing: save now, or unlocking
    # would leave tmux with no mouse bindings at all.
    if [ ! -s "$MOUSE_KEYS" ]; then
      mkdir -p "${MOUSE_KEYS%/*}"
      tmux list-keys | grep -E -- '-T [^ ]+ +[A-Za-z0-9]*(Mouse|Wheel|Click)' >"$MOUSE_KEYS"
    fi
    unbind_mouse
    exit 0
  fi
  if [ "$(tmux show -gqv @mouse_locked)" = 1 ]; then
    [ -s "$MOUSE_KEYS" ] && tmux source-file "$MOUSE_KEYS"
    tmux set -gu @mouse_locked \; display "mouse on"
    cmd='set mouse&'
  else
    mkdir -p "${MOUSE_KEYS%/*}"
    tmux list-keys | grep -E -- '-T [^ ]+ +[A-Za-z0-9]*(Mouse|Wheel|Click)' >"$MOUSE_KEYS"
    unbind_mouse
    tmux set -g @mouse_locked 1 \; display "mouse locked"
    cmd='set mouse='
  fi
  tmux refresh-client -S 2>/dev/null
  command -v nvim >/dev/null 2>&1 || exit 0
  tmux list-panes -a -F '#{@nvim_server}' | sort -u | while read -r s; do
    [ -S "$s" ] && nvim --server "$s" --remote-expr "execute('$cmd')" >/dev/null 2>&1
  done
  exit 0
fi

# The window the key was pressed in: the bindings pass it (#{window_id}), so
# nothing depends on which session tmux would call current.
W=${WS_WIN:-$(tmux display -p '#{window_id}')}
opt() { tmux show -wqv -t "$W" "@ws_$1"; }
STASH=_ws_hidden   # where hidden panes wait (Ctrl-s h); kept out of every list

# A window closed while one of its panes was hidden: close the hidden pane too
# (tmux hook window-unlinked, in tmux/tmux.conf).
if [ "$1" = prune ]; then
  tmux list-windows -t "=$STASH" -F '#{window_id} #{@ws_owner}' 2>/dev/null | while read -r id owner; do
    tmux display -p -t "$owner" '' >/dev/null 2>&1 || tmux kill-window -t "$id"
  done
  exit 0
fi

# Ctrl-s w / s run this first: tmux can't call git while drawing the tree, so
# each window's branch (of its active pane's folder) is recorded as @ws_branch.
if [ "$1" = branches ]; then
  # All windows at once, not one after another: the tree waits for this.
  tmux list-windows -a -F '#{window_id} #{pane_current_path}' | while read -r id dir; do
    {
      br=$(git -C "$dir" symbolic-ref --short -q HEAD 2>/dev/null || git -C "$dir" rev-parse --short HEAD 2>/dev/null)
      if [ -n "$br" ]; then tmux set -w -t "$id" @ws_branch "$br"; else tmux set -wu -t "$id" @ws_branch; fi
    } &
  done
  wait
  # And give windows opened before colour tags existed a tag of their own. In
  # the background: the first pass over many untagged windows takes most of a
  # second, and the tree must not wait for it (they show from the next look).
  zsh -c '. ~/.zsh.d/workspace.zsh && _ws_tag_all' >/dev/null 2>&1 &
  exit 0
fi

# Start an agent in a pane (zsh/zsh.d/workspace.zsh, swap, pop):
#   workspace.sh agent <pane> <claude|opencode> [fresh]
# Each window keeps one session ID per agent (@ws_sid_claude,
# @ws_sid_opencode), chosen here before the agent starts, so swapping away
# and back (Ctrl-s u, y) or restarting one that quit reopens the same
# conversation, and a second window in the same folder never picks up this
# one's. `fresh` (Ctrl-s u, f) chooses a new ID. Claude takes a new ID with
# --session-id and an existing one with --resume; OpenCode's -s does both.
# Typed into the pane's shell, so it gets the interactive PATH and the
# opencode wrapper, and the shell stays if the agent exits.
if [ "$1" = agent ]; then
  pane=$2 a=${3:-claude}
  newid() { (uuidgen 2>/dev/null || cat /proc/sys/kernel/random/uuid) | tr 'A-F' 'a-f'; }
  sid=$(opt "sid_$a")
  [ "$4" = fresh ] && sid=
  case $a in
    opencode)
      if [ -z "$sid" ]; then
        sid=ses_$(newid | tr -d - | cut -c1-26)
        tmux set -w -t "$W" @ws_sid_opencode "$sid"
      fi
      cmd="opencode -s $sid" ;;
    *)
      if [ -z "$sid" ]; then
        sid=$(newid)
        tmux set -w -t "$W" @ws_sid_claude "$sid"
      fi
      # A session that never got a message has no file yet: start it again
      # under the same ID rather than fail to resume it.
      if [ -n "$(find "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/projects" -maxdepth 2 -name "$sid.jsonl" 2>/dev/null | head -1)" ]; then
        cmd="claude --resume $sid"
      else
        cmd="claude --session-id $sid"
      fi ;;
  esac
  tmux send-keys -t "$pane" "$cmd" Enter
  exit 0
fi

# OpenCode's plan changed (make tokenpass-on/off, make opencode-go-on/off):
# restart every workspace agent pane that is running OpenCode, so it picks up
# the new plan, resuming the window's session. respawn-pane -k stops the old
# one the way closing a pane does (its TUI and private server exit with it;
# reap mops up anything else) and keeps the pane ID, so @ws_claude stays
# right. A pane where OpenCode was quit (just the shell) is left alone: it
# gets the new plan when it's next started.
if [ "$1" = replan ]; then
  runs_opencode() { # pane: any process under it named opencode
    root=$(tmux display -p -t "$1" '#{pane_pid}' 2>/dev/null) || return 1
    ps -U "$(id -u)" -o pid=,ppid=,comm= | awk -v r="$root" '
      { p[$1] = $2; c[$1] = $3 }
      END { for (x in p) { n = c[x]; sub(/.*\//, "", n); if (n != "opencode") continue
              y = x; while (y > 1) { if (y == r) { f = 1; exit }; y = p[y] } }
            exit !f }'
  }
  n=0
  for w in $(tmux list-windows -a -F '#{window_id}' 2>/dev/null); do
    [ "$(tmux show -wqv -t "$w" @ws_agent)" = opencode ] || continue
    p=$(tmux show -wqv -t "$w" @ws_claude)
    [ -n "$p" ] && runs_opencode "$p" || continue
    dir=$(tmux display -p -t "$p" '#{pane_current_path}')
    tmux respawn-pane -k -t "$p" -c "$dir"
    WS_WIN=$w "$0" agent "$p" opencode
    n=$((n + 1))
  done
  [ $n -gt 0 ] && "$0" reap 2 >/dev/null 2>&1 &
  echo "$n"
  exit 0
fi

editor=$(opt editor)
if [ -z "$editor" ]; then
  tmux display "No nvim workspace in this window (start one with: nvim)"
  exit 0
fi

alive() { [ -n "$1" ] && tmux list-panes -t "$W" -F '#{pane_id}' | grep -qx -- "$1"; }
exists() { [ -n "$1" ] && tmux display -p -t "$1" '#{pane_id}' >/dev/null 2>&1; }
win=$W

# Hide: the pane leaves the window altogether, into a window of its own in the
# detached session $STASH, made the pane's exact size, so its program keeps
# running and sees no resize (nvim's explorer stays as it was). Show: it goes
# back where it was, at the size it had.
stash() {
  p=$1
  pw=$(tmux display -p -t "$p" '#{pane_width}'); ph=$(tmux display -p -t "$p" '#{pane_height}')
  [ "$(tmux display -p -t "$W" '#{window_zoomed_flag}')" = 1 ] && tmux resize-pane -Z -t "$W"
  placeholder=
  if ! tmux has-session -t "=$STASH" 2>/dev/null; then
    placeholder=$(tmux new-session -d -s "$STASH" -x "$pw" -y "$ph" -P -F '#{window_id}')
  fi
  tmux break-pane -d -s "$p" -t "$STASH:"
  sw=$(tmux display -p -t "$p" '#{window_id}')
  tmux set -w -t "$sw" @ws_owner "$win" \; set -w -t "$sw" window-size manual \; resize-window -t "$sw" -x "$pw" -y "$ph" \; resize-pane -t "$p" -x "$pw" -y "$ph"
  if [ -n "$placeholder" ]; then tmux kill-window -t "$placeholder"; fi
}
unstash() {
  p=$(opt "$1")
  tmux set -wu -t "$W" "@ws_hid_$1"
  exists "$p" || return 1
  pw=$(tmux display -p -t "$p" '#{pane_width}'); ph=$(tmux display -p -t "$p" '#{pane_height}')
  [ "$(tmux display -p -t "$W" '#{window_zoomed_flag}')" = 1 ] && tmux resize-pane -Z -t "$W"
  here=$(tmux display -p -t "$W" '#{pane_id}')
  claude=$(opt claude); term=$(opt term)
  # Back at the size it had, unless that no longer fits beside what's there
  # now (then the sizes a workspace is built with).
  fit() { # $1 wanted, $2 room in the pane it splits, $3 fallback %
    if [ "$1" -lt $(($2 - 2)) ]; then echo "$1"; else echo "$3%"; fi
  }
  W_w=$(tmux display -p -t "$W" '#{window_width}')
  case $1 in
    editor) tmux join-pane -d -f -h -b -l "$(fit "$pw" "$W_w" 60)" -s "$p" -t "$here" ;;
    claude)
      if alive "$term"; then tmux join-pane -d -v -b -l "$(fit "$ph" "$(tmux display -p -t "$term" '#{pane_height}')" 70)" -s "$p" -t "$term"
      elif alive "$editor"; then tmux join-pane -d -h -l "$(fit "$pw" "$W_w" 40)" -s "$p" -t "$editor"
      else tmux join-pane -d -h -l "$(fit "$pw" "$W_w" 40)" -s "$p" -t "$here"; fi ;;
    term)
      if alive "$claude"; then tmux join-pane -d -v -l "$(fit "$ph" "$(tmux display -p -t "$claude" '#{pane_height}')" 30)" -s "$p" -t "$claude"
      elif alive "$editor"; then tmux join-pane -d -h -l "$(fit "$pw" "$W_w" 40)" -s "$p" -t "$editor"
      else tmux join-pane -d -h -l "$(fit "$pw" "$W_w" 40)" -s "$p" -t "$here"; fi ;;
  esac
}

case "$1" in
  swap)
    # The agent pane (role "claude", whichever agent runs in it) gets the other
    # agent: a fresh pane split from it, then the old one is killed, so the new
    # one takes its exact place and the after-kill-pane hook reaps what the
    # old agent leaves behind (its MCP helpers). $2 is the answer to Ctrl-s u:
    # y resumes this window's session of the other agent, f starts a fresh
    # one, anything else changes nothing.
    case $2 in
      y|Y|'') fresh= ;;
      f|F) fresh=fresh ;;
      *) exit 0 ;;
    esac
    [ "$(opt hid_claude)" = 1 ] && unstash claude
    p=$(opt claude)
    if ! alive "$p"; then
      tmux display "No agent pane here (Ctrl-s i brings it back)"
      exit 0
    fi
    cur=$(opt agent)
    case ${cur:-claude} in claude) next=opencode ;; *) next=claude ;; esac
    dir=$(tmux display -p -t "$p" '#{pane_current_path}')
    new=$(tmux split-window -v -d -t "$p" -c "$dir" -P -F '#{pane_id}')
    tmux set -w -t "$W" @ws_claude "$new" \; set -w -t "$W" @ws_agent "$next"
    tmux kill-pane -t "$p"
    "$0" agent "$new" "$next" $fresh
    tmux select-pane -t "$new" \; display "agent: $next${fresh:+ (new session)}"
    ;;
  toggle)
    role=$2
    p=$(opt "$role")
    case $role in claude) k=i ;; term) k=t ;; *) k=e ;; esac
    if [ "$(opt "hid_$role")" = 1 ]; then
      if unstash "$role"; then tmux select-pane -t "$p"
      else tmux display "That $role pane is gone (Ctrl-s $k starts a new one)"; fi
      exit 0
    fi
    if ! alive "$p"; then
      tmux display "No $role pane here (Ctrl-s $k brings it back)"
      exit 0
    fi
    if [ "$(tmux display -p -t "$W" '#{window_panes}')" -le 1 ]; then
      tmux display "That would hide everything: show another pane first"
      exit 0
    fi
    tmux set -w -t "$W" "@ws_hid_$role" 1
    stash "$p"
    ;;
  hide)
    [ "$(opt hid_editor)" = 1 ] && unstash editor
    tmux set -wu -t "$W" @ws_popped
    tmux select-pane -t "$editor" \; resize-pane -Z -t "$editor"
    ;;
  pop)
    # Popping a pane hidden with Ctrl-s h shows it again.
    [ "$(opt "hid_$2")" = 1 ] && unstash "$2"
    target=$(opt "$2")
    # Closed with `exit`? Make it again, in its place: Claude above the shell,
    # or the shell below Claude, or the whole column if both are gone.
    if ! alive "$target"; then
      dir=$(tmux display -p -t "$editor" '#{pane_current_path}' 2>/dev/null)
      [ -n "$dir" ] || dir=$(tmux display -p -t "$W" '#{pane_current_path}')
      claude=$(opt claude); term=$(opt term)
      if [ "$2" = editor ]; then
        # Full height, on the left, where it was.
        target=$(tmux split-window -t "$W" -f -h -b -d -l 60% -c "$dir" -P -F '#{pane_id}')
        editor=$target
      elif [ "$2" = claude ] && alive "$term"; then
        target=$(tmux split-window -v -b -d -l 70% -t "$term" -c "$dir" -P -F '#{pane_id}')
      elif [ "$2" = term ] && alive "$claude"; then
        target=$(tmux split-window -v -d -l 30% -t "$claude" -c "$dir" -P -F '#{pane_id}')
      else
        anchor=$editor; alive "$anchor" || anchor=$(tmux display -p -t "$W" '#{pane_id}')
        target=$(tmux split-window -h -d -l 40% -t "$anchor" -c "$dir" -P -F '#{pane_id}')
      fi
      tmux set -w -t "$W" "@ws_$2" "$target"
    fi
    # Quit (/exit, :q) but the pane is still a shell: start it again.
    if [ "$(tmux display -p -t "$target" '#{pane_current_command}')" = zsh ]; then
      case "$2" in
        claude) "$0" agent "$target" "$(opt agent)" ;;
        editor) tmux send-keys -t "$target" nvim Enter ;;
      esac
    fi
    if [ "$2" = editor ]; then
      tmux select-pane -t "$target"
      exit 0
    fi
    here=$(tmux display -p -t "$W" '#{pane_id}')
    if [ "$here" = "$target" ]; then
      # Back to the editor; re-hide if the column was hidden before.
      tmux select-pane -t "$editor"
      if [ "$(opt popped)" = 1 ]; then
        tmux set -wu -t "$W" @ws_popped \; resize-pane -Z -t "$editor"
      fi
    else
      if [ "$(tmux display -p -t "$W" '#{window_zoomed_flag}')" = 1 ]; then
        tmux set -w @ws_popped 1 \; resize-pane -Z -t "$editor"   # unhide
      fi
      tmux select-pane -t "$target"
    fi
    ;;
esac
exit 0
