#!/usr/bin/env bash
# Build the release artifact from the current tree.
#
# The artifact is a source distribution built from the release commit, so the
# published content is exactly what the repository holds.
set -euo pipefail

cd "$(dirname "$0")/.."

version="$(sed -nE 's/^M\.version = "([^"]+)".*/\1/p' lua/code_time_tracker/version.lua | head -n 1)"
if [[ -z "$version" ]]; then
	echo "package failed: cannot read the version from lua/code_time_tracker/version.lua" >&2
	exit 1
fi

build_dir="build"
artifact="${build_dir}/code-time-tracker-nvim-${version}.tar.gz"

rm -rf "${build_dir}"
mkdir -p "${build_dir}"

# Only the files a Neovim plugin needs; the AI workspaces and the local build
# state never reach the artifact.
git archive --format=tar --prefix="code-time-tracker-nvim-${version}/" \
	HEAD lua plugin doc README.md CHANGELOG.md LICENSE | gzip -n -9 >"${artifact}"

echo "packaged: $(pwd)/${artifact}"
