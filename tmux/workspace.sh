#!/bin/sh
# Keys for an nvim workspace (zsh/zsh.d/workspace.zsh): the editor plus a
# Claude pane and a shell pane in one tmux window. Bound in tmux/tmux.conf.
#
#   workspace.sh hide          Ctrl-s a: hide / show the Claude + shell column
#   workspace.sh pop claude    Ctrl-s i: pop up Claude and jump in; again: back
#   workspace.sh pop term      Ctrl-s t: same for the shell
#   workspace.sh pop editor    Ctrl-s e: back to the editor; restarts nvim if it quit
#   workspace.sh toggle <role> Ctrl-s h e / i / t: hide or show the editor / Claude /
#                              the shell on its own (shrunk to a sliver, still running)
#   workspace.sh branches      Ctrl-s w / s: record each window's git branch for the tree
#
# "Pop" remembers whether the column was hidden, so going back to the editor
# hides it again: the side panes come up when wanted and get out of the way.
opt() { tmux show -wqv "@ws_$1"; }

# Ctrl-s w / s run this first: tmux can't call git while drawing the tree, so
# each window's branch (of its active pane's folder) is recorded as @ws_branch.
if [ "$1" = branches ]; then
  tmux list-windows -a -F '#{window_id} #{pane_current_path}' | while read -r id dir; do
    br=$(git -C "$dir" branch --show-current 2>/dev/null)
    [ -n "$br" ] || br=$(git -C "$dir" rev-parse --short HEAD 2>/dev/null)
    if [ -n "$br" ]; then tmux set -w -t "$id" @ws_branch "$br"; else tmux set -wu -t "$id" @ws_branch; fi
  done
  # And give windows opened before colour tags existed a tag of their own.
  zsh -c '. ~/.zsh.d/workspace.zsh && _ws_tag_all' 2>/dev/null
  exit 0
fi

editor=$(opt editor)
if [ -z "$editor" ]; then
  tmux display "No nvim workspace in this window (start one with: nvim)"
  exit 0
fi

alive() { [ -n "$1" ] && tmux list-panes -F '#{pane_id}' | grep -qx -- "$1"; }

# Lay the window out again from the @ws_hid_* flags: a hidden pane shrinks to
# one cell (its program keeps running), the others share the room. Shown, the
# sizes are the ones the workspace was built with: editor 60%, Claude 70% of
# the column.
layout() {
  [ "$(tmux display -p '#{window_zoomed_flag}')" = 1 ] && tmux resize-pane -Z
  w=$(tmux display -p '#{window_width}'); h=$(tmux display -p '#{window_height}')
  claude=$(opt claude); term=$(opt term)
  alive "$claude" || claude=; alive "$term" || term=
  hc=$(opt hid_claude); ht=$(opt hid_term)
  [ -n "$claude" ] || hc=1; [ -n "$term" ] || ht=1
  if [ -z "$claude$term" ]; then return; fi
  if [ "$(opt hid_editor)" = 1 ]; then ew=1
  elif [ "$hc" = 1 ] && [ "$ht" = 1 ]; then ew=$((w - 2))
  else ew=$((w * 60 / 100)); fi
  tmux resize-pane -t "$editor" -x "$ew"
  if [ -n "$claude" ] && [ -n "$term" ]; then
    if [ "$hc" = 1 ] && [ "$ht" != 1 ]; then ch=1
    elif [ "$ht" = 1 ] && [ "$hc" != 1 ]; then ch=$((h - 2))
    else ch=$((h * 70 / 100)); fi
    tmux resize-pane -t "$claude" -y "$ch"
  fi
}

case "$1" in
  toggle)
    role=$2
    if ! alive "$(opt "$role")"; then
      case $role in claude) k=i ;; term) k=t ;; *) k=e ;; esac
      tmux display "No $role pane here (Ctrl-s $k brings it back)"
      exit 0
    fi
    if [ "$(opt "hid_$role")" = 1 ]; then
      tmux set -wu "@ws_hid_$role"
      layout
      tmux select-pane -t "$(opt "$role")"
      exit 0
    fi
    # Keep at least one pane in view.
    n=0
    for r in editor claude term; do
      [ "$r" = "$role" ] && continue
      alive "$(opt "$r")" && [ "$(opt "hid_$r")" != 1 ] && n=$((n + 1))
    done
    if [ "$n" = 0 ]; then
      tmux display "That would hide everything: show another pane first"
      exit 0
    fi
    tmux set -w "@ws_hid_$role" 1
    layout
    # Focus off the pane that just went away.
    if [ "$(tmux display -p '#{pane_id}')" = "$(opt "$role")" ]; then
      for r in editor claude term; do
        p=$(opt "$r")
        if [ "$r" != "$role" ] && alive "$p" && [ "$(opt "hid_$r")" != 1 ]; then
          tmux select-pane -t "$p"; break
        fi
      done
    fi
    ;;
  hide)
    tmux set -wu @ws_popped
    tmux select-pane -t "$editor" \; resize-pane -Z -t "$editor"
    ;;
  pop)
    target=$(opt "$2")
    # Popping a pane hidden with Ctrl-s h shows it again.
    if [ "$(opt "hid_$2")" = 1 ]; then
      tmux set -wu "@ws_hid_$2"; layout
    fi
    # Closed with `exit`? Make it again, in its place: Claude above the shell,
    # or the shell below Claude, or the whole column if both are gone.
    if ! alive "$target"; then
      dir=$(tmux display -p -t "$editor" '#{pane_current_path}' 2>/dev/null)
      [ -n "$dir" ] || dir=$(tmux display -p '#{pane_current_path}')
      claude=$(opt claude); term=$(opt term)
      if [ "$2" = editor ]; then
        # Full height, on the left, where it was.
        target=$(tmux split-window -f -h -b -d -l 60% -c "$dir" -P -F '#{pane_id}')
        editor=$target
      elif [ "$2" = claude ] && alive "$term"; then
        target=$(tmux split-window -v -b -d -l 70% -t "$term" -c "$dir" -P -F '#{pane_id}')
      elif [ "$2" = term ] && alive "$claude"; then
        target=$(tmux split-window -v -d -l 30% -t "$claude" -c "$dir" -P -F '#{pane_id}')
      else
        target=$(tmux split-window -h -d -l 40% -t "$editor" -c "$dir" -P -F '#{pane_id}')
      fi
      tmux set -w "@ws_$2" "$target"
    fi
    # Quit (/exit, :q) but the pane is still a shell: start it again.
    if [ "$(tmux display -p -t "$target" '#{pane_current_command}')" = zsh ]; then
      case "$2" in
        claude) tmux send-keys -t "$target" claude Enter ;;
        editor) tmux send-keys -t "$target" nvim Enter ;;
      esac
    fi
    if [ "$2" = editor ]; then
      tmux select-pane -t "$target"
      exit 0
    fi
    here=$(tmux display -p '#{pane_id}')
    if [ "$here" = "$target" ]; then
      # Back to the editor; re-hide if the column was hidden before.
      tmux select-pane -t "$editor"
      if [ "$(opt popped)" = 1 ]; then
        tmux set -wu @ws_popped \; resize-pane -Z -t "$editor"
      fi
    else
      if [ "$(tmux display -p '#{window_zoomed_flag}')" = 1 ]; then
        tmux set -w @ws_popped 1 \; resize-pane -Z -t "$editor"   # unhide
      fi
      tmux select-pane -t "$target"
    fi
    ;;
esac
