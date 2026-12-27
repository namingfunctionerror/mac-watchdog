SH_FILES := $(wildcard scripts/*.sh)
BATS_FILES := $(wildcard tests/*.bats) tests/helper.bash
FAKE_FILES := $(wildcard tests/fake-mac/*)

.PHONY: check test lint fmt package install uninstall status

check: lint test

test:
	bats tests

lint:
	shellcheck $(SH_FILES) $(BATS_FILES) $(FAKE_FILES)
	shfmt -d $(SH_FILES) $(BATS_FILES) $(FAKE_FILES)

fmt:
	shfmt -w $(SH_FILES) $(BATS_FILES) $(FAKE_FILES)

package: ## Build the release archive in build/
	./scripts/package.sh build

install: ## Build the notifier, copy everything to the Library and start the agent
	./scripts/install.sh

uninstall: ## Remove the agent, program, settings, state and logs
	./scripts/uninstall.sh

status: ## Show whether the agent runs and what it saw last
	./scripts/status.sh
