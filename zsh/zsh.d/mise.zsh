# mise: language versions (Node now; Python, Go and others when a project
# asks). Homebrew installs tools, mise installs runtimes. The global Node comes
# from ~/.config/mise/config.toml (step 09 writes it, NODE_VERSION in
# sh/lib.sh); a project's .mise.toml, .node-version or .nvmrc switches it on cd.
# `mise activate` only defines a hook, so it prints nothing (instant prompt).
(( $+commands[mise] )) && eval "$(mise activate zsh)"
