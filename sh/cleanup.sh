#!/usr/bin/env bash
# Offer to remove Homebrew packages you haven't used in 30 days. Asks about
# each one: y removes it, a removes it and every one after it, n keeps it and
# counts as a use, so it isn't asked about again for another 30 days (tools that
# only other programs run, like a git hook's, would otherwise come up every time).
# `make cleanup`. Not part of `make update`: removing things is only done when asked.
#
# Only extras are offered: what you installed yourself on top of
# sh/packages.sh. The setup's own packages are never offered, since the next
# install would put them back, and some (rg, fd) are only ever run by Neovim.
#   apps (casks, macOS)  unused = not opened in 30 days, by macOS's own record
#   command-line tools   unused = not run from the shell in 30 days, by the log
#                        zsh/zsh.d/dev-setup.zsh keeps; not judged until that
#                        log is 30 days old. A tool with no commands (a
#                        library) is never offered.
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
parse_flags "$@"

DAYS=30
USED="${BREW_USED_DIR:-$HOME/.cache/dev-setup/brew-used}"
now=$(date +%s)
cutoff=$((now - DAYS * 86400))

step "Homebrew packages unused for $DAYS days"
load_brew || { skip "Homebrew not found"; exit 0; }
export HOMEBREW_NO_AUTO_UPDATE=1

mtime() { if is_macos; then stat -f %m "$1"; else stat -c %Y "$1"; fi 2>/dev/null || true; }
day() { if is_macos; then date -r "$1" +%Y-%m-%d; else date -d "@$1" +%Y-%m-%d; fi; }
in_list() { local x n="$1"; shift; for x in "$@"; do [[ "$x" == "$n" ]] && return 0; done; return 1; }

# Candidates, one "kind|name|why" per line.
candidates=()

# Command-line tools: the newest log entry among the formula's commands.
since=$(mtime "$USED/.since")
if [[ -z "$since" ]]; then
  info "command-line tools: no usage log yet (open a new shell to start it)"
elif ((since > cutoff)); then
  info "command-line tools: usage log only started $(day "$since"); judged from $(day $((since + DAYS * 86400)))"
else
  prefix=$(brew --prefix)
  for f in $(brew leaves --installed-on-request); do
    in_list "$f" "${BREW_FORMULAE[@]}" && continue
    [[ -d "$prefix/opt/$f/bin" ]] || continue
    last=0 any=0
    for b in "$prefix/opt/$f/bin"/*; do
      [[ -e "$b" ]] || continue
      any=1
      t=$(mtime "$USED/${b##*/}")
      [[ -n "$t" ]] && ((t > last)) && last=$t
    done
    ((any)) || continue
    t=$(mtime "$USED/.kept-$f")
    [[ -n "$t" ]] && ((t > last)) && last=$t
    ((last > cutoff)) && continue
    if ((last)); then why="last used $(day "$last")"; else why="not run since $(day "$since")"; fi
    candidates+=("formula|$f|$why")
  done
fi

# Apps: macOS's last-opened date, or the install date if never opened.
if is_macos; then
  for c in $(brew list --cask -1); do
    in_list "$c" "${CASKS[@]}" && continue
    app=$(brew info --cask "$c" 2>/dev/null | sed -n 's/^\(.*\.app\) (App)$/\1/p' | head -1)
    [[ -n "$app" ]] || continue # fonts, command-line casks: nothing to judge by
    path="/Applications/$app"
    [[ -d "$path" ]] || path="$HOME/Applications/$app"
    [[ -d "$path" ]] || continue
    used=$(mdls -raw -name kMDItemLastUsedDate "$path" 2>/dev/null)
    if [[ -n "$used" && "$used" != "(null)" ]]; then
      t=$(date -j -f "%Y-%m-%d %H:%M:%S %z" "$used" +%s 2>/dev/null) || continue
      why="last opened $(day "$t")"
    else
      t=$(mtime "$(brew --prefix)/Caskroom/$c")
      [[ -n "$t" ]] || continue
      why="never opened, installed $(day "$t")"
    fi
    k=$(mtime "$USED/.kept-$c")
    [[ -n "$k" ]] && ((k > cutoff)) && continue
    ((t > cutoff)) && continue
    candidates+=("cask|$c|$why")
  done
fi

if ((${#candidates[@]} == 0)); then
  ok "nothing unused"
  exit 0
fi

for c in "${candidates[@]}"; do n=${c#*|}; info "${n%%|*}  (${n#*|})"; done
if ((DRY_RUN)) || ! { : </dev/tty; } 2>/dev/null; then
  info "not asking (dry run or no terminal); run 'make cleanup' in a terminal to choose"
  exit 0
fi

all=0
for c in "${candidates[@]}"; do
  kind=${c%%|*} rest=${c#*|}
  name=${rest%%|*} why=${rest#*|}
  if ((!all)); then
    while :; do
      printf '  remove %s (%s)? [y]es / [n]o / [a]ll remaining: ' "$name" "$why" >/dev/tty
      read -r ans </dev/tty || ans=n
      case "$ans" in
        y | Y | yes) break ;;
        a | A | all) all=1 && break ;;
        n | N | no | "") ans=n && break ;;
      esac
    done
    if [[ "$ans" == n ]]; then
      mkdir -p "$USED" && : >"$USED/.kept-$name"
      info "kept $name; not asked again for $DAYS days"
      continue
    fi
  fi
  if [[ "$kind" == cask ]]; then
    brew uninstall --cask "$name" && ok "removed $name" || warn "could not remove $name"
  else
    brew uninstall "$name" && ok "removed $name" || warn "could not remove $name (another package may need it)"
  fi
done
