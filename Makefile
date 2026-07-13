SHELL := /usr/bin/env bash
BATS ?= bats

.PHONY: test test-native lint format-check layers size check
test:
	WORKSEED_TEST_UNAME_S=Linux WORKSEED_OS_RELEASE=$(CURDIR)/tests/fixtures/ubuntu-22.04-os-release WORKSEED_SKIP_PREREQUISITES=1 $(BATS) tests/unit tests/integration

test-native:
	WORKSEED_SKIP_PREREQUISITES=1 $(BATS) tests/unit tests/integration

lint:
	shellcheck -s sh workseed bootstrap.sh
	find lib adapters steps cmd scripts tests -type f -name '*.sh' -exec shellcheck {} +

format-check:
	shfmt -d -i 4 -ci workseed bootstrap.sh lib adapters steps cmd scripts tests

layers:
	scripts/dev/check-layers.sh

size:
	scripts/dev/check-size.sh

check: lint format-check layers size test
