.PHONY: help install install-force install-replace dry-run uninstall test lint version check

VERSION := $(shell cat VERSION)

help: ## Show this help
	@awk 'BEGIN {FS = ":.*##"; printf "kalypso-claude-workflow v$(VERSION)\n\nTargets:\n"} /^[a-zA-Z_-]+:.*?##/ { printf "  \033[36m%-18s\033[0m %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

install: ## Install to ~/.claude (interactive, merges settings.json)
	./install.sh

install-force: ## Install without prompts (merges settings.json)
	./install.sh --force

install-replace: ## Install and overwrite settings.json instead of merging
	./install.sh --replace --force

dry-run: ## Show what install would change without writing anything
	./install.sh --dry-run --force

uninstall: ## Restore the latest backup under ~/.claude/.backup-*
	./install.sh --uninstall

test: ## Run bats smoke tests
	@command -v bats >/dev/null || { echo "bats not installed — brew install bats-core"; exit 1; }
	bats test/

lint: ## Run shellcheck on all bash scripts
	@command -v shellcheck >/dev/null || { echo "shellcheck not installed — brew install shellcheck"; exit 1; }
	shellcheck -S warning install.sh hooks/router.sh bin/claude-init.sh

check: lint test ## Lint + test

version: ## Print the installed workflow version
	@echo $(VERSION)
