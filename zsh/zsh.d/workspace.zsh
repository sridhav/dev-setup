# Every tmux window is a workspace: the editor on the left, Claude Code top
# right and a shell under it. A tmux hook (tmux/tmux.conf) types ` nvim` into
# each new window, which builds it; typing nvim yourself does the same.
#
#   - One per window: running nvim again reuses the panes, never adds more.
#   - Already open? If an editor is running for this folder (or in this
#     window), it offers to jump there instead of starting a second one.
#   - Ctrl-s a hides / shows the Claude + shell column; Ctrl-s i / Ctrl-s t
#     pop up Claude / the shell and jump in (tmux/workspace.sh).
#   - Quitting the editor leaves Claude and the shell running; Ctrl-s e brings
#     the editor back. Ctrl-s & closes the whole window.
#
# Outside tmux, and for $EDITOR (git commit, crontab), nvim is plain nvim:
# only this interactive function builds the layout.
(( $+commands[nvim] )) || return

nvim() {
  [[ -n $TMUX && -n $TMUX_PANE ]] || { command nvim "$@"; return }
  if [[ -n $DEV_WS_FILES && $# -eq 0 ]]; then
    eval "set -- $DEV_WS_FILES"
  fi
  unset DEV_WS_FILES

  local here=$PWD win line ans
  win=$(tmux display -p -t "$TMUX_PANE" '#{window_id}')

  # An editor already open for this folder, or in this window?
  line=$(tmux list-panes -a -F '#{pane_id}|#{window_id}|#{session_name}:#{window_index}|#{window_name}|#{pane_current_command}|#{pane_current_path}' |
    awk -F'|' -v d="$here" -v w="$win" -v me="$TMUX_PANE" \
      '$1 != me && $5 == "nvim" && ($6 == d || $2 == w) { print; exit }')
  # DEV_WS_NEW: set when "n" below opened a fresh window, so it doesn't ask again.
  if [[ -n $line && -z $DEV_WS_NEW ]]; then
    local -a f=("${(@s:|:)line}")
    print -n "nvim is already open in window ${f[3]} (${f[4]}). Enter = jump there, n = new workspace: "
    read -k1 ans; [[ $ans == $'\n' ]] || print
    if [[ $ans != [nN] ]]; then
      tmux switch-client -t "${f[3]}" \; select-pane -t "${f[1]}"
      return
    fi
    # "n": a second editor. If this window already has one, the new one gets
    # its own window, so the two never share (or close) each other's Claude
    # and shell; otherwise it is built right here.
    if [[ ${f[2]} == $win ]]; then
      # The new window builds its own workspace (tmux hook); the files to open
      # ride along in DEV_WS_FILES.
      tmux new-window -c "$here" -e "DEV_WS_FILES=${(j: :)${(q)@}}"
      return
    fi
  fi

  # Claude + shell column, created once per window.
  local claude term
  claude=$(tmux show -wqv -t "$win" @ws_claude)
  if [[ -z $claude ]] || ! tmux list-panes -t "$win" -F '#{pane_id}' | grep -qx -- "$claude"; then
    claude=$(tmux split-window -h -d -l 40% -t "$TMUX_PANE" -c "$here" -P -F '#{pane_id}')
    term=$(tmux split-window -v -d -l 30% -t "$claude" -c "$here" -P -F '#{pane_id}')
    # Started as a shell, then claude typed into it: the pane gets the full
    # interactive PATH, and if Claude exits the shell stays.
    tmux send-keys -t "$claude" claude Enter
    tmux set -w -t "$win" @ws_claude "$claude" \; set -w -t "$win" @ws_term "$term" \
      \; set -w -t "$win" @ws_editor "$TMUX_PANE"
  fi

  # Quitting nvim leaves the workspace up: Claude keeps its conversation, and
  # Ctrl-s e (or typing nvim here again) brings the editor back. Ctrl-s &
  # closes the whole window.
  tmux set -w -t "$win" @ws_editor "$TMUX_PANE"
  command nvim "$@"
}
