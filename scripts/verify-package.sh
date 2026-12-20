#!/usr/bin/env bash
# Verify the built artifact: the file list, the version and the privacy scan.
set -euo pipefail

cd "$(dirname "$0")/.."

version="$(sed -nE 's/^M\.version = "([^"]+)".*/\1/p' lua/code_time_tracker/version.lua | head -n 1)"
artifact="build/code-time-tracker-nvim-${version}.tar.gz"

if [[ ! -f "$artifact" ]]; then
	echo "verify-package failed: artifact not found: ${artifact}" >&2
	exit 1
fi

entries="$(tar -tzf "$artifact")"

for required in \
	"code-time-tracker-nvim-${version}/lua/code_time_tracker/init.lua" \
	"code-time-tracker-nvim-${version}/lua/code_time_tracker/version.lua" \
	"code-time-tracker-nvim-${version}/lua/code_time_tracker/storage/language/vocabulary.json" \
	"code-time-tracker-nvim-${version}/plugin/code_time_tracker.lua" \
	"code-time-tracker-nvim-${version}/doc/code-time-tracker.txt" \
	"code-time-tracker-nvim-${version}/README.md" \
	"code-time-tracker-nvim-${version}/LICENSE"; do
	if ! printf '%s\n' "$entries" | grep -qxF "$required"; then
		echo "verify-package failed: missing entry ${required}" >&2
		exit 1
	fi
done

for forbidden in "memory-bank/" "AGENTS.md" ".omp/" ".tests/" "build/"; do
	if printf '%s\n' "$entries" | grep -qF "$forbidden"; then
		echo "verify-package failed: artifact contains ${forbidden}" >&2
		exit 1
	fi
done

packaged_version="$(tar -xzOf "$artifact" "code-time-tracker-nvim-${version}/lua/code_time_tracker/version.lua" |
	sed -nE 's/^M\.version = "([^"]+)".*/\1/p' | head -n 1)"
if [[ "$packaged_version" != "$version" ]]; then
	echo "verify-package failed: packaged version ${packaged_version} != ${version}" >&2
	exit 1
fi

expected_vocabulary_sha="be7de60211d7604b68a70bcb399b8252f5d4a51576a88100f995fb9a43a8ea04"
packaged_vocabulary_sha="$(tar -xzOf "$artifact" \
	"code-time-tracker-nvim-${version}/lua/code_time_tracker/storage/language/vocabulary.json" |
	shasum -a 256 | awk '{print $1}')"
if [[ "$packaged_vocabulary_sha" != "$expected_vocabulary_sha" ]]; then
	echo "verify-package failed: packaged vocabulary sha256 ${packaged_vocabulary_sha} != ${expected_vocabulary_sha}" >&2
	exit 1
fi

if tar -xzOf "$artifact" "code-time-tracker-nvim-${version}/README.md" |
	grep -qE '/Users/[A-Za-z0-9._-]+/(Library|Desktop|Documents)'; then
	echo "verify-package failed: the packaged README contains a private path" >&2
	exit 1
fi

echo "package verified: ${artifact}"
echo "Entries: $(printf '%s\n' "$entries" | wc -l | tr -d ' ')"
echo "SHA-256: $(shasum -a 256 "$artifact" | awk '{print $1}')"
