# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Chris

CC       ?= cc
CFLAGS   ?= -O2
CFLAGS   += -std=c11 -Wall -Wextra -Wpedantic -Werror -Isrc
# Unit tests run with the address and undefined behaviour sanitizers.
SANITIZE ?= address,undefined
# The SDK that the application is built with: the one of the last official firmware.
CHANNEL  ?= release
BUILD    := build
# What needs no Flipper: it is tested, and checked by clang-tidy.
PORTABLE := src/text.c src/keyboard.c
SOURCES  := $(wildcard src/*.[ch] tests/*.[ch])
SCRIPTS  := $(wildcard scripts/*.sh .github/actions/*/*.sh)
TEST_FLAGS = -g -fno-pie -no-pie \
	$(if $(SANITIZE),-fsanitize=$(SANITIZE) -fno-sanitize-recover=all)

export UFBT_HOME ?= $(CURDIR)/.ufbt

.PHONY: help all sdk launch test format format-check lint shellcheck test-scripts workflows clean

help: ## Show the targets
	@awk -F ':.*## ' '/^[a-z-]+:.*## / {printf "  make %-14s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

sdk: ## Get the SDK of the last official firmware (CHANNEL=)
	uv run ufbt update --channel=$(CHANNEL)

all: ## Build dist/llm.fap
	uv run ufbt

launch: ## Build, install and start the application on a Flipper connected with USB
	uv run ufbt launch

test: $(BUILD)/test_text $(BUILD)/test_keyboard $(BUILD)/test_models ## Run the tests, on the computer
	$(BUILD)/test_text
	$(BUILD)/test_keyboard
	find models -name '*.tlm' -print0 | sort -z | xargs -0 $(BUILD)/test_models

$(BUILD)/test_text: tests/test_text.c src/text.c
$(BUILD)/test_keyboard: tests/test_keyboard.c src/keyboard.c src/text.c
$(BUILD)/test_models: tests/test_models.c src/tiny_llama.c

$(BUILD)/test_%: $(wildcard src/*.h) tests/check.h
	@mkdir -p $(BUILD)
	$(CC) $(CFLAGS) $(TEST_FLAGS) $(LDFLAGS) -o $@ $(filter %.c,$^) -lm

format: ## Format the sources
	clang-format -i $(SOURCES)

format-check: ## Check the format of the sources
	clang-format --dry-run -Werror $(SOURCES)

lint: ## Check the sources that need no Flipper
	clang-tidy --quiet $(PORTABLE) $(wildcard tests/*.c) -- -std=c11 -Isrc

shellcheck: ## Check the shell scripts
	shellcheck $(SCRIPTS)

test-scripts: ## Test the script that updates the models
	uv run python -m unittest tests/test_update_models.py

workflows: ## Check the workflows
	uv run actionlint
	uv run zizmor --no-progress --offline .github

clean: ## Remove what was built
	rm -rf $(BUILD) dist
