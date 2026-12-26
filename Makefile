# Day-to-day commands for the dev setup. Run `make` to list them.
# Each target is a thin wrapper around a script in sh/, which also run on their own.
#
# The loop:
#   Machine A:  edit a config (it's symlinked, so just edit it in place) → make push
#   Machine B:  make update

SHELL := /bin/bash
.DEFAULT_GOAL := help

S := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))/sh

.PHONY: help install browser browser-bench force-install dry-run backup update plugins upgrade push status brew-diff cleanup version history rollback release personal remove-iterm2 agent agent-claude agent-opencode tokenpass tokenpass-on tokenpass-off tokenpass-rotate opencode-go opencode-go-on opencode-go-off theme light dark catppuccin light-catppuccin dark-catppuccin cornea light-cornea dark-cornea cornea-clear light-cornea-clear dark-cornea-clear cornea-clear-medium light-cornea-clear-medium dark-cornea-clear-medium cornea-lens light-cornea-lens dark-cornea-lens cornea-lens-vivid light-cornea-lens-vivid dark-cornea-lens-vivid

help: ## Show this help
	@grep -E '^[a-z0-9-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  \033[35m%-20s\033[0m %s\n", $$1, $$2}'

install: ## First-time setup: install everything missing, link configs
	@$(S)/install.sh

force-install: ## Back up all configs, then reinstall oh-my-zsh, plugins and links from scratch
	@$(S)/install.sh --force

dry-run: ## Show what install would do without changing anything
	@$(S)/install.sh --dry-run

backup: ## Copy all configs to ~/.dev-setup-backup/<timestamp>/ without changing anything
	@$(S)/backup.sh

update: ## Move to the latest version and apply it (run this on every machine)
	@$(S)/update.sh

plugins: ## Sync shell, tmux, and Neovim plugins
	@$(S)/plugins.sh

upgrade: ## Move to newer versions on this machine, then run `make push` to share them
	@$(S)/upgrade.sh

push: ## Commit and push local changes (optional: msg="...")
	@$(S)/push.sh $(if $(msg),"$(msg)")

status: ## Show uncommitted changes and any configs that aren't linked
	@$(S)/status.sh

browser: ## Install Brave and apply browser/ (blocking, sleeping tabs, Google search, vertical tabs)
	@$(S)/steps/18-browser.sh

browser-bench: ## Benchmark Safari, Firefox and Brave; HTML report in /tmp/browser-bench (quick=1 browsers=brave,firefox runs=2)
	@$(S)/browser-bench.sh $(if $(quick),--quick) $(if $(browsers),--browsers $(browsers)) $(if $(runs),--runs $(runs))

brew-diff: ## List Homebrew packages on this machine that are missing from sh/packages.sh
	@$(S)/brew-diff.sh

cleanup: ## Offer to remove your own Homebrew extras unused for 30 days (y / n / all)
	@$(S)/cleanup.sh

# Mode only, profile untouched. `profile=<name>` switches both in one go;
# `make light --catppuccin` is NOT valid, make claims the flag itself.
light: ## Light mode, keeping the active theme profile (add profile=<name> to switch both)
	@$(S)/theme.sh light $(if $(profile),--$(profile),)

dark: ## Dark mode, keeping the active theme profile (add profile=<name> to switch both)
	@$(S)/theme.sh dark $(if $(profile),--$(profile),)

# Profile only, mode untouched.
catppuccin: ## Catppuccin profile (Latte / Mocha), keeping the current mode
	@$(S)/theme.sh --catppuccin

cornea: ## Cornea profile (Cornea Light / Dark, built for keratoconus), keeping the current mode
	@$(S)/theme.sh --cornea

cornea-clear: ## Cornea Clear Light / Dark: Cornea's rules, lighter and more colourful accents, keeping the current mode
	@$(S)/theme.sh --cornea-clear

cornea-clear-medium: ## Cornea Clear with keywords and functions in Medium weight, keeping the current mode
	@$(S)/theme.sh --cornea-clear-medium

cornea-lens: ## Cornea Lens Light / Dark: more colour, for lenses-in days, keeping the current mode
	@$(S)/theme.sh --cornea-lens

cornea-lens-vivid: ## Cornea Lens Vivid Light / Dark: most colour, for lenses-in days, keeping the current mode
	@$(S)/theme.sh --cornea-lens-vivid

# Both at once.
light-catppuccin: ## Light mode, Catppuccin Latte
	@$(S)/theme.sh light --catppuccin

dark-catppuccin: ## Dark mode, Catppuccin Mocha
	@$(S)/theme.sh dark --catppuccin

light-cornea: ## Light mode, Cornea Light (the default to use; see CORNEA.md)
	@$(S)/theme.sh light --cornea

dark-cornea: ## Dark mode, Cornea Dark (for a lit room, lenses in)
	@$(S)/theme.sh dark --cornea

light-cornea-clear: ## Light mode, Cornea Clear Light
	@$(S)/theme.sh light --cornea-clear

dark-cornea-clear: ## Dark mode, Cornea Dark (shared by every cornea profile)
	@$(S)/theme.sh dark --cornea-clear

light-cornea-clear-medium: ## Light mode, Cornea Clear Medium Light
	@$(S)/theme.sh light --cornea-clear-medium

dark-cornea-clear-medium: ## Dark mode, Cornea Dark (shared by every cornea profile)
	@$(S)/theme.sh dark --cornea-clear-medium

light-cornea-lens: ## Light mode, Cornea Lens Light
	@$(S)/theme.sh light --cornea-lens

dark-cornea-lens: ## Dark mode, Cornea Dark (shared by every cornea profile)
	@$(S)/theme.sh dark --cornea-lens

light-cornea-lens-vivid: ## Light mode, Cornea Lens Vivid Light
	@$(S)/theme.sh light --cornea-lens-vivid

dark-cornea-lens-vivid: ## Dark mode, Cornea Dark (shared by every cornea profile)
	@$(S)/theme.sh dark --cornea-lens-vivid

theme: ## Show the current mode, profile and theme
	@$(S)/theme.sh

version: ## Show which version this machine is on and whether it's behind
	@$(S)/version.sh

history: ## List recent versions (commits), newest first
	@$(S)/history.sh

rollback: ## Put this machine back on an earlier version: make rollback to=<commit|tag>
	@$(S)/rollback.sh "$(to)"

release: ## Tag the current version (vYYYY.MM.DD, or name=...) and push the tag
	@$(S)/release.sh $(if $(name),"$(name)")

personal: ## Generate ~/.zsh.d/personal.zsh with GitHub credentials (re-run with force=1 to overwrite)
	@$(S)/personal.sh $(if $(filter 1,$(force)),--force)

agent: ## Show which coding agent new nvim workspaces start (Ctrl-s u swaps one window)
	@$(S)/agent.sh

agent-claude: ## New nvim workspaces start Claude Code (this machine)
	@$(S)/agent.sh claude

agent-opencode: ## New nvim workspaces start OpenCode (this machine)
	@$(S)/agent.sh opencode

tokenpass: ## Show whether OpenCode uses Vercel Token Pass on this machine
	@$(S)/tokenpass.sh

tokenpass-on: ## Plug OpenCode into Vercel Token Pass (first time: sets up a Token Pass-only key after a preview)
	@$(S)/tokenpass.sh on

tokenpass-off: ## Plug OpenCode out of Token Pass (keeps the key, so tokenpass-on is instant)
	@$(S)/tokenpass.sh off

tokenpass-rotate: ## New Token Pass key, or switch Vercel team
	@$(S)/tokenpass.sh rotate

opencode-go: ## Show whether OpenCode uses an OpenCode Go subscription on this machine
	@$(S)/opencode-go.sh

opencode-go-on: ## Plug OpenCode into OpenCode Go (first time: sign in to OpenCode; turns Token Pass off)
	@$(S)/opencode-go.sh on

opencode-go-off: ## Plug OpenCode out of OpenCode Go (keeps the sign-in, so opencode-go-on is instant)
	@$(S)/opencode-go.sh off

remove-iterm2: ## macOS: move iTerm2 and its settings into ~/.dev-setup-backup/ (not run by make install)
	@$(S)/remove-iterm2.sh
