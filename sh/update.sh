#!/usr/bin/env bash
# Run this on every machine: move to the latest version on the remote and apply it.
# Stops (changing nothing) if this machine has uncommitted config edits, so local
# work is never overwritten. Only fast-forwards: no merge commits.
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
parse_flags "$@"
g() { git -C "$DOTFILES" "$@"; }

step "Check for local changes"
# lazy-lock.json changes on its own when Neovim records the plugin versions this
# machine happens to have. Those aren't edits worth keeping: put it back and
# let the plugin sync below install the pinned versions. (After `make upgrade`,
# run `make push` before `make update`, or the upgrade is undone here.)
lock="nvim/lazy-lock.json"
if [[ "$(g status --porcelain)" == " M $lock" ]]; then
  info "resetting $lock (local plugin versions; the pinned ones are installed next)"
  run g checkout -- "$lock"
fi
if [[ -n "$(g status --porcelain)" ]]; then
  g status --short
  warn "This machine has config changes that aren't pushed. Run 'make push' first (or 'git -C $DOTFILES stash' to set them aside)."
  exit 1
fi
ok "clean"

# After `make rollback`, the repo sits on an old commit; go back to main.
if ! g symbolic-ref -q HEAD >/dev/null; then
  info "leaving rollback, back to $DEFAULT_BRANCH"
  g checkout --quiet "$DEFAULT_BRANCH"
fi

step "Fetch latest"
if ! g rev-parse --abbrev-ref '@{upstream}' >/dev/null 2>&1; then
  warn "No remote set up yet. See README → 'Version control'."
  exit 1
fi
g fetch --quiet --tags
incoming="$(g log --oneline 'HEAD..@{upstream}')"
if [[ -z "$incoming" ]]; then
  skip "already on the latest version ($(g rev-parse --short HEAD))"
else
  printf '%s\n' "$incoming" | sed 's/^/    /'
  ((DRY_RUN)) && info "dry run: not moving to these"
  ((DRY_RUN)) || g merge --ff-only --quiet '@{upstream}' || {
    warn "This machine has commits the remote doesn't. Run 'make push' first."
    exit 1
  }
  ((DRY_RUN)) || ok "now on $(g rev-parse --short HEAD)"
fi

"$SCRIPTS/install.sh"

# Every Homebrew formula and cask on this machine, not only the setup's, to
# their latest versions. Casks that update themselves (auto_updates) are left
# to do so. A failure warns and carries on: one broken formula shouldn't stop
# the config from being applied.
step "Upgrade Homebrew packages"
if load_brew; then
  run brew update --quiet
  outdated="$(HOMEBREW_NO_AUTO_UPDATE=1 brew outdated --quiet)"
  if [[ -z "$outdated" ]]; then
    skip "everything is on the latest version"
  else
    info "$(printf '%s\n' "$outdated" | wc -l | tr -d ' ') to upgrade: $(printf '%s\n' "$outdated" | paste -sd ' ' -)"
    run brew upgrade || warn "some packages failed to upgrade"
  fi
else
  warn "Homebrew not found; skipping upgrades"
fi

"$SCRIPTS/plugins.sh"
# Clear the "updates available" notice.
run rm -f "$HOME/.cache/dev-setup/behind"
