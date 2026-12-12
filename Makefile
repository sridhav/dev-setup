# Day-to-day commands for the dev setup. Run `make` to list them.
# Each target is a thin wrapper around a script in sh/, which also run on their own.
#
# The loop:
#   Machine A:  edit a config (it's symlinked, so just edit it in place) → make push
#   Machine B:  make update

SHELL := /bin/bash
.DEFAULT_GOAL := help

S := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))/sh

.PHONY: help install force-install dry-run backup update plugins upgrade push status brew-diff version history rollback release personal remove-iterm2 theme light dark catppuccin scleral kanso-scleral light-catppuccin dark-catppuccin light-scleral dark-scleral light-kanso-scleral dark-kanso-scleral cornea light-cornea dark-cornea cornea-clear light-cornea-clear dark-cornea-clear cornea-clear-medium light-cornea-clear-medium dark-cornea-clear-medium cornea-lens light-cornea-lens dark-cornea-lens cornea-lens-vivid light-cornea-lens-vivid dark-cornea-lens-vivid kanso-paper light-kanso-paper dark-kanso-paper kanso-paper-soft light-kanso-paper-soft dark-kanso-paper-soft kanso-paper-distinct light-kanso-paper-distinct dark-kanso-paper-distinct kanso-paper-distinct-plus light-kanso-paper-distinct-plus dark-kanso-paper-distinct-plus kanso-paper-clear light-kanso-paper-clear dark-kanso-paper-clear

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

brew-diff: ## List Homebrew packages on this machine that are missing from sh/packages.sh
	@$(S)/brew-diff.sh

# Mode only, profile untouched. `profile=<name>` switches both in one go;
# `make light --catppuccin` is NOT valid, make claims the flag itself.
light: ## Light mode, keeping the active theme profile (add profile=<name> to switch both)
	@$(S)/theme.sh light $(if $(profile),--$(profile),)

dark: ## Dark mode, keeping the active theme profile (add profile=<name> to switch both)
	@$(S)/theme.sh dark $(if $(profile),--$(profile),)

# Profile only, mode untouched.
catppuccin: ## Catppuccin profile (Latte / Mocha), keeping the current mode
	@$(S)/theme.sh --catppuccin

scleral: ## Scleral profile (No Clown Fiesta Light / Kanagawa Dragon), keeping the current mode
	@$(S)/theme.sh --scleral

kanso-scleral: ## Kanso scleral profile (Kanso Pearl / Kanagawa Dragon), keeping the current mode
	@$(S)/theme.sh --kanso-scleral

kanso-paper: ## Kanso Paper: Kanso's page and colours, soft book-like ink, keeping the current mode
	@$(S)/theme.sh --kanso-paper

kanso-paper-soft: ## Kanso Paper Soft: softer still, like e-ink, keeping the current mode
	@$(S)/theme.sh --kanso-paper-soft

kanso-paper-distinct: ## Kanso Paper Distinct: Kanso's feel, hues spread evenly, keeping the current mode
	@$(S)/theme.sh --kanso-paper-distinct

kanso-paper-distinct-plus: ## Kanso Paper Distinct Plus: a little more colour, keeping the current mode
	@$(S)/theme.sh --kanso-paper-distinct-plus

kanso-paper-clear: ## Kanso Paper Clear: muted colours, the easiest to tell apart, keeping the current mode
	@$(S)/theme.sh --kanso-paper-clear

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

light-scleral: ## Light mode, No Clown Fiesta Light (lowest light scatter)
	@$(S)/theme.sh light --scleral

dark-scleral: ## Dark mode, Kanagawa Dragon (lowest halation)
	@$(S)/theme.sh dark --scleral

light-kanso-scleral: ## Light mode, Kanso Pearl (warmer low-scatter light)
	@$(S)/theme.sh light --kanso-scleral

dark-kanso-scleral: ## Dark mode, Kanagawa Dragon (lowest halation)
	@$(S)/theme.sh dark --kanso-scleral

light-kanso-paper: ## Light mode, Kanso Paper
	@$(S)/theme.sh light --kanso-paper

dark-kanso-paper: ## Dark mode, Kanagawa Dragon
	@$(S)/theme.sh dark --kanso-paper

light-kanso-paper-soft: ## Light mode, Kanso Paper Soft
	@$(S)/theme.sh light --kanso-paper-soft

dark-kanso-paper-soft: ## Dark mode, Kanagawa Dragon
	@$(S)/theme.sh dark --kanso-paper-soft

light-kanso-paper-distinct: ## Light mode, Kanso Paper Distinct
	@$(S)/theme.sh light --kanso-paper-distinct

dark-kanso-paper-distinct: ## Dark mode, Kanagawa Dragon
	@$(S)/theme.sh dark --kanso-paper-distinct

light-kanso-paper-distinct-plus: ## Light mode, Kanso Paper Distinct Plus
	@$(S)/theme.sh light --kanso-paper-distinct-plus

dark-kanso-paper-distinct-plus: ## Dark mode, Kanagawa Dragon
	@$(S)/theme.sh dark --kanso-paper-distinct-plus

light-kanso-paper-clear: ## Light mode, Kanso Paper Clear
	@$(S)/theme.sh light --kanso-paper-clear

dark-kanso-paper-clear: ## Dark mode, Kanagawa Dragon
	@$(S)/theme.sh dark --kanso-paper-clear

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

remove-iterm2: ## macOS: move iTerm2 and its settings into ~/.dev-setup-backup/ (not run by make install)
	@$(S)/remove-iterm2.sh
