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
# Left alone on purpose: an old ~/.nvm. Delete it by hand once Node from mise
# works (`rm -rf ~/.nvm`); nothing here reads it any more.
