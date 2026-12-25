# Managed by shr-foundation. Change the source there: the next sync overwrites local edits.
# Repository-specific targets go in Makefile.local, included at the end.

# ---- base ------------------------------------------------------------------
SHELL := /usr/bin/env bash
.DEFAULT_GOAL := help

.PHONY: help
help: ## List the targets
	@grep -hE '^[a-zA-Z0-9_.-]+:.*## ' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*## "}; {printf "  %-24s %s\n", $$1, $$2}'

.PHONY: setup
setup:: ## Install the git hooks and the tools pinned in .tool-versions
	@command -v pre-commit >/dev/null || { echo "install pre-commit first (pipx install pre-commit)"; exit 1; }
	pre-commit install
	@if command -v mise >/dev/null && [ -f .tool-versions ]; then mise install; fi

.PHONY: lint
lint:: ## Run every pre-commit hook on every file
	pre-commit run --all-files

.PHONY: links
links: ## Check the relative Markdown links
	python3 scripts/check-links.py

.PHONY: test
test:: ## Run the tests of every stack (stacks add their own)
	@true

.PHONY: build
build:: ## Build every stack (stacks add their own)
	@true

.PHONY: check
check:: lint links test ## Everything the pull request checks run

# ---- ansible ---------------------------------------------------------------
ANSIBLE_VENV ?= .venv-ansible
ANSIBLE_BIN := $(ANSIBLE_VENV)/bin

.PHONY: ansible-setup ansible-lint ansible-syntax ansible-molecule
setup:: ansible-setup

ANSIBLE_DEFAULT_REQUIREMENTS := ansible-core ansible-lint molecule molecule-plugins[docker]

ansible-setup: ## Ansible: create the tool venv from requirements-ansible.txt (the default tools when it is missing)
	python3 -m venv $(ANSIBLE_VENV)
	@if [ -f requirements-ansible.txt ]; then $(ANSIBLE_BIN)/pip install -q -r requirements-ansible.txt; \
	  else $(ANSIBLE_BIN)/pip install -q $(ANSIBLE_DEFAULT_REQUIREMENTS); fi
	@if [ -f requirements.yml ]; then $(ANSIBLE_BIN)/ansible-galaxy install -r requirements.yml >/dev/null; fi
	@if [ -x $(ANSIBLE_BIN)/molecule ]; then $(ANSIBLE_BIN)/ansible-galaxy collection install community.docker ansible.posix >/dev/null; fi

ansible-lint: ## Ansible: ansible-lint (production profile; creates the tool venv when missing)
	@test -x $(ANSIBLE_BIN)/ansible-lint || $(MAKE) --no-print-directory ansible-setup >/dev/null
	$(ANSIBLE_BIN)/ansible-lint

ansible-syntax: ## Ansible: syntax check of every playbook (playbooks/, site.yml, *playbook*.yml, tests/test.yml)
	@set -e; found=0; for p in playbooks/*.yml site.yml *playbook*.yml tests/test.yml; do [ -f "$$p" ] || continue; \
	  found=1; $(ANSIBLE_BIN)/ansible-playbook --syntax-check -i localhost, "$$p"; done; \
	  [ "$$found" = 1 ] || echo "no playbook to check"

ansible-molecule: ## Ansible: molecule test of the repository role and of every role with a scenario (needs Docker)
# The tool venv comes first on the PATH: molecule calls ansible-playbook, which must be the venv one (docker libraries).
# Molecule only prints a summary; on a failure the scenario runs again with --debug, so the log shows the real error.
	@set -e; root=$$(pwd); for m in molecule roles/*/molecule; do [ -d "$$m" ] || continue; \
	  (cd "$$(dirname $$m)" && export PATH="$$root/$(ANSIBLE_BIN):$$PATH" \
	    && { "$$root/$(ANSIBLE_BIN)/molecule" test --all \
	      || { echo "molecule failed in $$m: running it again with --debug"; \
	           "$$root/$(ANSIBLE_BIN)/molecule" --debug test --all; exit 1; }; }); done

test:: ansible-syntax ansible-lint

-include Makefile.local
