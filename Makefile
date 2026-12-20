# Development tasks for Code Time Tracker for Neovim.
#
# The local gate is `make gate`; it must pass before a commit is pushed.

NVIM ?= nvim
DEPS_DIR := .tests
PLENARY_DIR := $(DEPS_DIR)/site/pack/deps/start/plenary.nvim
LUA_SOURCES := $(shell find lua tests -name '*.lua' 2>/dev/null)
VOCABULARY_SRC ?= $(firstword $(wildcard ../ctt-server/src/main/resources/language/vocabulary.json ../../../ctt-server/src/main/resources/language/vocabulary.json))
VOCABULARY_DST := lua/code_time_tracker/storage/language/vocabulary.json

.PHONY: all deps test lint fmt fmt-check gate doc vocabulary clean package verify-package

all: gate

## deps: fetch the test-only dependencies into .tests/
deps:
	@mkdir -p $(DEPS_DIR)/site/pack/deps/start
	@if [ -d "$(PLENARY_DIR)" ]; then \
		echo "deps: plenary.nvim already present"; \
	else \
		git clone --depth 1 https://github.com/nvim-lua/plenary.nvim.git "$(PLENARY_DIR)"; \
	fi

## test: run the test suite in a headless Neovim
test:
	@if [ ! -d "$(PLENARY_DIR)" ]; then \
		echo "test: missing test dependencies — run 'make deps' first" >&2; exit 1; \
	fi
	$(NVIM) --headless --noplugin -u tests/minimal_init.lua \
		-c "PlenaryBustedDirectory tests/ { minimal_init = 'tests/minimal_init.lua' }"

## lint: static analysis with Selene
lint:
	@command -v selene >/dev/null 2>&1 || { \
		echo "lint: selene is not installed — 'brew install selene'" >&2; exit 1; }
	selene lua tests

## fmt: format the sources with StyLua
fmt:
	@command -v stylua >/dev/null 2>&1 || { \
		echo "fmt: stylua is not installed — 'brew install stylua'" >&2; exit 1; }
	stylua lua tests

## fmt-check: verify formatting without rewriting files
fmt-check:
	@command -v stylua >/dev/null 2>&1 || { \
		echo "fmt-check: stylua is not installed — 'brew install stylua'" >&2; exit 1; }
	stylua --check lua tests

## gate: the local gate — format check, lint, tests, worktree and version rules
gate:
	@bash scripts/gate.sh

## vocabulary: copy the server's language vocabulary byte for byte into the plugin
vocabulary:
	@src="$(VOCABULARY_SRC)"; \
	if [ -z "$$src" ] || [ ! -f "$$src" ]; then \
		echo "vocabulary: source file not found — set VOCABULARY_SRC" >&2; \
		exit 1; \
	fi; \
	if command -v shasum >/dev/null 2>&1; then \
		hash_cmd="shasum -a 256"; \
	elif command -v sha256sum >/dev/null 2>&1; then \
		hash_cmd="sha256sum"; \
	else \
		echo "vocabulary: no sha256 tool found (need shasum or sha256sum)" >&2; \
		exit 1; \
	fi; \
	guard="$$($$hash_cmd "$$src" | cut -d' ' -f1)"; \
	if [ -z "$$guard" ]; then \
		echo "vocabulary: failed to compute sha256 for $$src" >&2; \
		exit 1; \
	fi; \
	mkdir -p "$(dir $(VOCABULARY_DST))"; \
	cp "$$src" "$(VOCABULARY_DST)"; \
	size="$$(wc -c < "$(VOCABULARY_DST)" | tr -d ' ')"; \
	sha="$$($$hash_cmd "$(VOCABULARY_DST)" | cut -d' ' -f1)"; \
	if [ -z "$$sha" ]; then \
		echo "vocabulary: failed to compute sha256 for $(VOCABULARY_DST)" >&2; \
		exit 1; \
	fi; \
	echo "vocabulary: copied $$src -> $(VOCABULARY_DST)"; \
	echo "vocabulary: $$size bytes, sha256 $$sha"

## doc: regenerate the help tags for doc/
doc:
	$(NVIM) --headless -c "helptags doc" -c "qa"

## package: build the release artifact from the current tree
package:
	@bash scripts/package.sh

## verify-package: verify the built artifact
verify-package:
	@bash scripts/verify-package.sh

## clean: remove the local build and test artifacts
clean:
	rm -rf $(DEPS_DIR) build
