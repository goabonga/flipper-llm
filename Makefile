# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Chris

CC       ?= cc
CFLAGS   ?= -O2
CFLAGS   += -std=c11 -Wall -Wextra -Wpedantic -Werror -Isrc
# Unit tests run with the address and undefined behaviour sanitizers.
SANITIZE ?= address,undefined
BUILD    := build
TEST_FLAGS = -g -fno-pie -no-pie \
	$(if $(SANITIZE),-fsanitize=$(SANITIZE) -fno-sanitize-recover=all)

.PHONY: help test clean

help: ## Show the targets
	@awk -F ':.*## ' '/^[a-z-]+:.*## / {printf "  make %-14s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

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

clean: ## Remove what was built
	rm -rf $(BUILD)
