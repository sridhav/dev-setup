#!/usr/bin/env bash
# Node through mise (mise itself comes from Homebrew, step 03).
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../lib.sh"
parse_flags "$@"

step "Node $NODE_VERSION (mise)"
if ! command -v mise >/dev/null 2>&1; then
  if ((DRY_RUN)); then skip "mise not installed yet (step 03 installs it)"; exit 0; fi
  warn "mise is missing: run sh/steps/03-formulae.sh first"
  exit 1
fi
# `mise use -g` installs the version and records it in ~/.config/mise/config.toml,
# the machine's global default. That file is machine-owned, not linked.
if mise where "node@$NODE_VERSION" >/dev/null 2>&1 \
  && [[ "$(mise current node 2>/dev/null)" == "$NODE_VERSION"* ]]; then
  skip "node $NODE_VERSION ($(mise current node))"
else
  run mise use -g "node@$NODE_VERSION"
  ok "node $NODE_VERSION"
fi

# Coming from nvm: carry its global npm tools (vercel, ...) over to this Node,
# so step 17 can remove ~/.nvm without taking them with it.
((DRY_RUN)) && ! mise where "node@$NODE_VERSION" >/dev/null 2>&1 && exit 0
missing="$(nvm_globals_missing)"
if [[ -n "$missing" ]]; then
  info "installing npm globals from nvm: $missing (needs registry.npmjs.org)"
  # On a network with broken IPv6 and slow IPv4, Node gives each address 250 ms
  # and times out on all of them, and npm then retries for minutes in silence.
  # Give each address 5 s, and fail within a couple of minutes, not ten.
  # Failing is fine: nothing is lost, step 17 keeps ~/.nvm until these are
  # moved, and the next `make update` tries again.
  # shellcheck disable=SC2086 # one word per package
  if run env NODE_OPTIONS="--network-family-autoselection-attempt-timeout=5000" \
    mise exec "node@$NODE_VERSION" -- npm install -g --fetch-timeout=60000 --fetch-retries=1 $missing; then
    ok "npm globals moved from nvm: $missing"
  else
    warn "couldn't reach the npm registry; ~/.nvm is kept and the next update tries again"
  fi
fi
