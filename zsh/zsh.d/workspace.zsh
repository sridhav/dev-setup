# `nvim` inside tmux opens a workspace: the editor on the left, the coding
# agent top right (Claude Code, or OpenCode: make agent-opencode, Ctrl-s u to
# swap) and a shell under it, in this window. New windows stay a plain shell
# until you type nvim.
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

# Shells load this once, at startup. So that a change to it (an edit here, or
# `make update`) reaches shells already open, nvim checks the file's time and
# reloads it first when it has changed.
zmodload -F zsh/stat b:zstat 2>/dev/null
_WS_SRC=${${(%):-%x}:A}
_WS_MTIME=$(zstat +mtime "$_WS_SRC" 2>/dev/null)

# Project colour tags: an 8-colour palette made to be told apart at a glance
# (@tag_1 .. @tag_8 in tmux/tmux.conf, a light and a dark set that follow
# `make light` / `make dark`). A window stores the *name*, #{@tag_3}, so a mode
# switch recolours it. Every window of a project shares one; open projects
# never share one until all 8 are taken.
# The agent a new workspace starts: $DEV_SETUP_AGENT for one shell, else this
# machine's choice (make agent-<name>, sh/agent.sh), else claude. One that
# isn't installed falls back to claude.
_ws_agent() {
  local a=${DEV_SETUP_AGENT:-} f=${XDG_CACHE_HOME:-$HOME/.cache}/dev-setup/agent
  [[ -z $a && -r $f ]] && read -r a < "$f" 2>/dev/null
  case $a in claude|opencode) ;; *) a=claude ;; esac
  (( $+commands[$a] )) || a=claude
  print -n $a
}
_ws_key() { print -n ${$(git -C "$1" rev-parse --show-toplevel 2>/dev/null):-$1}; }
_ws_accent() {
  local key=$(_ws_key "$1") line c n taken
  local -a open
  open=("${(@f)$(tmux list-windows -a -f '#{!=:#{session_name},_ws_hidden}' -F '#{@ws_key}|#{@ws_color}')}")
  for line in $open; do
    c=${line#*|}
    [[ ${line%%|*} == $key && $c == '#{@tag_'* ]] && { print -n $c; return }
  done
  for n in {1..8}; do
    taken=0
    for line in $open; [[ ${line#*|} == "#{@tag_$n}" ]] && taken=1
    (( taken )) || { print -n "#{@tag_$n}"; return }
  done
  local -i h=0; for c in ${(s::)key}; do h=$(( (h * 31 + #c) % 1000003 )); done
  print -n "#{@tag_$(( h % 8 + 1 ))}"
}
# Tag every window that has none yet, by its folder's project (Ctrl-s w runs
# this through tmux/workspace.sh, so windows opened before tags join in).
_ws_tag_all() {
  local id dir
  tmux list-windows -a -f '#{!=:#{session_name},_ws_hidden}' -F '#{window_id}|#{@ws_color}|#{pane_current_path}' | while IFS='|' read -r id c dir; do
    [[ $c == '#{@tag_'* ]] && continue   # already on the palette
    tmux set -w -t "$id" @ws_color "$(_ws_accent "$dir")" \; set -w -t "$id" @ws_key "$(_ws_key "$dir")"
  done
}
# A " 3 " chip: the window number on the project's colour, in the palette's
# text colour on top. $1 = accent hex, $2 = text hex.
_ws_chip() {
  local re='^#[0-9a-fA-F]{6}$'
  if [[ $1 =~ $re && $2 =~ $re ]]; then
    local c t
    c="$((0x${1[2,3]}));$((0x${1[4,5]}));$((0x${1[6,7]}))"
    t="$((0x${2[2,3]}));$((0x${2[4,5]}));$((0x${2[6,7]}))"
    printf '\e[38;2;%s;48;2;%sm %s \e[0m' "$t" "$c" "$3"
  else
    printf '[%s]' "$3"
  fi
}

# Arrow-key menu: ↑/↓ or j/k move, Enter picks, Esc or q cancels. Draws the
# rows in place and redraws them as the selection moves. Sets REPLY to the
# chosen row (1..n), or 0 for cancel.
_ws_menu() {
  local -i sel=1 n=$# i
  local key rest
  print -n '\e[?25l'   # hide the cursor while choosing
  while true; do
    for i in {1..$n}; do
      if (( i == sel )); then print -r -- $'\e[2K\e[1m ❯ '"${@[i]}"$'\e[0m'
      else print -r -- $'\e[2K   '"${@[i]}"; fi
    done
    print -n $'\e[2K\e[2m↑/↓ move · Enter open · Esc cancel\e[0m'
    read -sk1 key </dev/tty
    case $key in
      $'\e')
        read -sk2 -t 0.05 rest </dev/tty
        case $rest in
          '[A') (( sel > 1 )) && (( sel-- )) ;;
          '[B') (( sel < n )) && (( sel++ )) ;;
          *) REPLY=0; break ;;
        esac ;;
      k) (( sel > 1 )) && (( sel-- )) ;;
      j) (( sel < n )) && (( sel++ )) ;;
      $'\n' | $'\r') REPLY=$sel; break ;;
      q) REPLY=0; break ;;
    esac
    print -n "\r\e[${n}A"   # back to the first row, redraw
  done
  print $'\r\e[2K\e[?25h'   # clear the hint line, cursor back
}

nvim() {
  if [[ -n $_WS_MTIME && $(zstat +mtime "$_WS_SRC" 2>/dev/null) != $_WS_MTIME ]]; then
    source "$_WS_SRC" && nvim "$@"
    return
  fi
  [[ -n $TMUX && -n $TMUX_PANE ]] || { command nvim "$@"; return }
  if [[ -n $DEV_WS_FILES && $# -eq 0 ]]; then
    eval "set -- $DEV_WS_FILES"
  fi
  unset DEV_WS_FILES

  # The project is the folder given (nvim ~/code/x), else where you are.
  local here=$PWD win line ans
  [[ $# -eq 1 && -d $1 ]] && here=${1:A}
  win=$(tmux display -p -t "$TMUX_PANE" '#{window_id}')
  # This window's editor is hidden (Ctrl-s h n): bring it back, not a second one.
  if [[ $# -eq 0 && $(tmux show -wqv -t "$win" @ws_hid_editor) == 1 ]]; then
    WS_WIN=$win ~/.config/tmux/workspace.sh toggle editor
    return
  fi

  # Editors open on this folder (list them all), and whether this window
  # already has one (its Claude and shell belong to that editor).
  local -a hits f
  local panes mine
  panes=$(tmux list-panes -a -F '#{pane_id}|#{window_id}|#{window_index}|#{window_name}|#{pane_current_command}|#{pane_current_path}|#{t/p:window_activity}|#{session_name}')
  hits=("${(@f)$(print -r -- $panes | awk -F'|' -v d="$here" -v me="$TMUX_PANE" '$1 != me && $5 == "nvim" && $6 == d && $8 != "_ws_hidden"')}")
  hits=(${hits:#})
  mine=$(print -r -- $panes | awk -F'|' -v w="$win" -v me="$TMUX_PANE" '$1 != me && $5 == "nvim" && $2 == w { print $1; exit }')

  # DEV_WS_NEW: set in the fresh window "n" below opens, so it doesn't ask again.
  if (( $#hits )) && [[ -z $DEV_WS_NEW ]]; then
    local i tagfg br dir
    local -a rows
    tagfg=$(tmux display -p '#{@tag_fg}')
    for i in {1..$#hits}; do
      f=("${(@s:|:)hits[i]}")
      # The branch that window's editor is on (or the commit, if detached).
      br=$(git -C "${f[6]}" branch --show-current 2>/dev/null)
      [[ -z $br ]] && br=$(git -C "${f[6]}" rev-parse --short HEAD 2>/dev/null)
      # The folder, as in the Ctrl-s w tree: ~ for home, cut from the front.
      dir=${f[6]/#$HOME/\~}
      (( ${#dir} > 34 )) && dir="…${dir[-33,-1]}"
      rows+=("$(_ws_chip "$(tmux display -p -t "${f[2]}" '#{E:@ws_color}')" "$tagfg" "${f[3]}")  $(printf '%-24s %-21s %-36s last used %s' "${f[4]}" "${br:+ $br}" "$dir" "${f[7]}")")
    done
    rows+=("+ New workspace here")
    print "${here:t} is already open:"
    _ws_menu $rows
    if (( REPLY >= 1 && REPLY <= $#hits )); then
      f=("${(@s:|:)hits[REPLY]}")
      tmux switch-client -t "${f[8]}:${f[3]}" \; select-pane -t "${f[1]}"
      return
    fi
    (( REPLY == $#rows )) || return   # Esc: cancel
  fi
  # A second editor in a window that already has one gets its own window, so
  # the two never share (or close) each other's Claude and shell. The files to
  # open ride along in DEV_WS_FILES; the leading space keeps it out of history.
  if [[ -n $mine && -z $DEV_WS_NEW ]]; then
    local p=$(tmux new-window -P -F '#{pane_id}' -c "$here" -e "DEV_WS_FILES=${(j: :)${(q)@}}")
    tmux send-keys -t "$p" " DEV_WS_NEW=1 nvim" Enter
    return
  fi

  # Colour tag (_ws_accent): one palette colour per project, shown as a chip
  # (the window number on that colour) in the bar, the Ctrl-s w tree and the
  # list above.
  tmux set -w -t "$win" @ws_color "$(_ws_accent "$here")" \; set -w -t "$win" @ws_key "$(_ws_key "$here")"

  # Agent + shell column, created once per window. The agent pane keeps the
  # role name "claude" (@ws_claude, Ctrl-s i) whichever agent runs in it;
  # @ws_agent says which one (_ws_agent, swapped with Ctrl-s u).
  local claude term agent
  claude=$(tmux show -wqv -t "$win" @ws_claude)
  if [[ -z $claude ]] || ! tmux list-panes -t "$win" -F '#{pane_id}' | grep -qx -- "$claude"; then
    agent=$(_ws_agent)
    claude=$(tmux split-window -h -d -l 40% -t "$TMUX_PANE" -c "$here" -P -F '#{pane_id}')
    term=$(tmux split-window -v -d -l 30% -t "$claude" -c "$here" -P -F '#{pane_id}')
    # Started as a shell, then the agent typed into it (workspace.sh agent,
    # which also gives the window its session ID, so Ctrl-s u can come back
    # to it): the pane gets the full interactive PATH and the opencode
    # wrapper, and if the agent exits the shell stays.
    WS_WIN=$win ~/.config/tmux/workspace.sh agent "$claude" "$agent"
    tmux set -w -t "$win" @ws_claude "$claude" \; set -w -t "$win" @ws_term "$term" \
      \; set -w -t "$win" @ws_editor "$TMUX_PANE" \; set -w -t "$win" @ws_agent "$agent"
  fi

  # Quitting nvim leaves the workspace up: Claude keeps its conversation, and
  # Ctrl-s e (or typing nvim here again) brings the editor back. Ctrl-s &
  # closes the whole window.
  tmux set -w -t "$win" @ws_editor "$TMUX_PANE"
  command nvim "$@"
}
