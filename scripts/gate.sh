#!/usr/bin/env bash
# Local gate for Code Time Tracker for Neovim.
#
# Runs, in order: the worktree guard, the version gate, the privacy scan, the
# formatter check, the linter and the test suite. Every step must pass before a
# commit is pushed. The repository has no CI: this gate is the evidence.
set -euo pipefail

cd "$(dirname "$0")/.."

failures=0

fail() {
	failures=$((failures + 1))
	echo "Gate failed: $1" >&2
}

# --- worktree guard ---------------------------------------------------------
# The primary checkout stays on the integration branch; implementation happens
# in a worktree under .worktrees/.
primary_branch="$(git symbolic-ref --short HEAD 2>/dev/null || echo "(detached)")"
if [[ "$(git worktree list --porcelain | sed -n '1s/^worktree //p')" == "$(pwd -P)" ]]; then
	if ! git show-ref --verify --quiet refs/heads/develop; then
		# Bootstrap: the integration branch does not exist yet, so the first
		# commit lands on the default branch.
		echo "Gate note: no 'develop' branch yet — bootstrap commit allowed on '$primary_branch'."
	elif [[ "$primary_branch" != "develop" ]]; then
		fail "the primary worktree is on '$primary_branch', expected 'develop'"
	fi
fi

# --- version gate -----------------------------------------------------------
version="$(sed -nE 's/^M\.version = "([^"]+)".*/\1/p' lua/code_time_tracker/version.lua | head -n 1)"
if [[ -z "$version" ]]; then
	fail "cannot read the version from lua/code_time_tracker/version.lua"
else
	status_paragraph="$(awk '/^\*\*Status:\*\*/{f=1} f&&/^[[:space:]]*$/{exit} f{print}' README.md)"
	if ! printf '%s\n' "$status_paragraph" | grep -qF "v${version}"; then
		fail "README.md status line does not show v${version}"
	fi
	extra="$(printf '%s\n' "$status_paragraph" | grep -oE 'v?[0-9]+\.[0-9]+\.[0-9]+' | grep -v "^v${version}$" || true)"
	if [[ -n "$extra" ]]; then
		fail "README.md status line shows another version: ${extra}"
	fi
	if ! grep -qE "^## \[${version}\]" CHANGELOG.md; then
		fail "CHANGELOG.md has no [${version}] entry"
	fi
fi

# --- privacy scan -----------------------------------------------------------
# Reports locations only; the matched text is never echoed back.
scan_output="$(mktemp)"
scan_error="$(mktemp)"
trap 'rm -f "$scan_output" "$scan_error"' EXIT

# Loopback addresses are not host locators, so 127.0.0.0/8 and 0.0.0.0 stay allowed.
# The IP pattern uses look-around, so ripgrep needs --pcre2; a scanner error must fail the
# gate instead of silently passing.
git ls-files -z | xargs -0 rg --pcre2 --no-heading --line-number --with-filename \
	-e '/Users/[A-Za-z0-9._-]+/(Library|Desktop|Documents)' \
	-e '/home/[A-Za-z0-9._-]+/' \
	-e '(?<![\d.])(?!127\.|0\.0\.0\.0)([0-9]{1,3}\.){3}[0-9]{1,3}(?![\d.])' \
	-e 'ghp_[A-Za-z0-9]{20,}' \
	-e 'sk-[A-Za-z0-9]{20,}' \
	-e 'Bearer [A-Za-z0-9._-]{20,}' \
	-e 'eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.' \
	2>"$scan_error" | cut -d: -f1 | sort -u >"$scan_output" || true

if [[ -s "$scan_error" ]]; then
	fail "privacy scan could not run: $(head -n 1 "$scan_error")"
fi

if [[ -s "$scan_output" ]]; then
	fail "privacy scan found $(wc -l <"$scan_output" | tr -d ' ') file(s) with a private pattern:"
	while IFS= read -r file; do
		echo "  - ${file}" >&2
	done <"$scan_output"
fi

# --- format, lint and tests -------------------------------------------------
if command -v stylua >/dev/null 2>&1; then
	stylua --check lua tests || fail "stylua --check"
else
	fail "stylua is not installed — 'brew install stylua'"
fi

if command -v selene >/dev/null 2>&1; then
	selene lua tests || fail "selene"
else
	fail "selene is not installed — 'brew install selene'"
fi

# The test suite must never touch the database shared with the JetBrains plugin.
# The user's IDE may be writing to the real file concurrently, so a stat comparison
# is not a reliable guard; instead run the suite with a sandboxed HOME so the
# plugin's default database path cannot resolve to the real shared database, and
# fail if the run creates a database at the sandboxed path.
test_home="$(mktemp -d)"
sandbox_db="$test_home/.config/code-time-tracker/coding_data.db"

if [[ -d .tests/site/pack/deps/start/plenary.nvim ]]; then
	if ! HOME="$test_home" XDG_CONFIG_HOME="$test_home/.config" XDG_DATA_HOME="$test_home/.local/share" make test; then
		fail "make test"
	fi
else
	fail "test dependencies are missing — 'make deps'"
fi

if [[ -e "$sandbox_db" ]]; then
	fail "a test created the shared database at the sandboxed path: ${sandbox_db}"
fi
rm -rf "$test_home"

if [[ "$failures" -gt 0 ]]; then
	echo "Gate failed with ${failures} problem(s)." >&2
	exit 1
fi

echo "Gate passed: worktree, version, privacy scan, format, lint, tests."
