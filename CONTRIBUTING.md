# Contributing to Code Time Tracker for Neovim

Thanks for your interest in improving this plugin. This guide covers how to set up the project,
what the code conventions are, and how to get a change merged.

## Prerequisites

- **Neovim** 0.10 or later (developed on 0.13.0)
- **make** (the task runner used below)
- **Git** 2.x or later
- Optional, for the static checks: [StyLua](https://github.com/JohnnyMorganz/StyLua) (formatting)
  and [Selene](https://github.com/Kampfkarren/selene) (linting). Both are installed with
  `brew install stylua selene`.

## Development setup

```bash
git clone https://github.com/AhogeK/code-time-tracker-nvim.git
cd code-time-tracker-nvim
make deps
```

`make deps` fetches the test-only dependencies into `.tests/` (ignored by Git). Nothing is
installed into your Neovim runtime, and the plugin itself has **no runtime dependency**.

### Running the plugin

Point your Neovim at the checkout and call `setup()`:

```lua
require("code_time_tracker").setup()
```

There is nothing to see yet — the tracking, statistics, sync and UI stages are still to be
implemented.

### Available commands

| Command | What it does |
| --- | --- |
| `make deps` | Fetch the test-only dependencies into `.tests/` |
| `make test` | Run the test suite in a headless Neovim |
| `make lint` | Static analysis with Selene |
| `make fmt` | Format the sources with StyLua |
| `make fmt-check` | Verify formatting without rewriting files |
| `make gate` | The local gate: format check, lint, tests and the privacy scan |
| `make doc` | Generate the Vim help tags for `doc/` |

## The local gate

`make gate` is the check that must pass before a commit is pushed. It runs the formatter in check
mode, the linter, the test suite and a privacy scan over the repository files, the changed lines,
the new files and the commit messages.

The repository has **no CI**: every check runs locally, because a green local gate is the evidence
that the change is safe to merge.

## Release procedure

Releases are cut from `master`, which carries only non-AI content.

```bash
# 1. build the release artifact from the release commit on master
make package
make verify-package

# 2. tag and publish (annotated tag, release notes)
git tag -a v<version> -m "Code Time Tracker for Neovim <version>"
git push origin v<version>
gh release create v<version> --title "..." --notes "...release notes" \
  code-time-tracker-nvim-<version>.tar.gz
```

- The release commit carries the version, the changelog section and the README status line together.
- The published artifact is built from `master`.
- Record the artifact digest, the tag, the verification commands and the rollback step in the
  release notes.

## Code Style

The project is written in Lua and follows these conventions:

- **Language** — code, comments, and commit messages are English
- **Naming** — `PascalCase` for classes, `camelCase` for functions and variables,
  `UPPER_SNAKE_CASE` for constants, `kebab-case` for file names
- **No globals** — every module returns a local table; `vim.g` and `_G` writes are not allowed
- **Comments** — explain *why*, not *what*. Public API gets LuaCATS annotations
- **No `TODO`/`FIXME`** — open work belongs in the plan, not in the source
- **Formatting** — StyLua with the repository configuration; the gate fails on drift

## Commit messages

Use [Conventional Commits](https://www.conventionalcommits.org/):

```text
feat(tracker): record idle sessions into the shared database
fix(storage): classify lock errors instead of retrying blindly
docs(memory-bank): record the shared vocabulary contract
chore(release): bump version to 0.1.0
```

Never add AI attribution or co-author trailers.

## Pull requests

1. Open a branch from `develop`: `feat/<kebab-purpose>`, `fix/<kebab-purpose>` or
   `hotfix/<kebab-purpose>`.
2. Make the change in a worktree under `.worktrees/<kebab-purpose>/`; the primary checkout stays on
   `develop`.
3. Run `make gate` and record the output in the pull request.
4. The pull request body follows `Summary / Verification / Residual risk / Checklist`.
5. After the review is clear, the change is merged into `develop`, and the stage is delivered to
   `master` with a separate pull request that carries only non-AI content.

## Reporting bugs

Open an issue with the Neovim version, your OS, the steps to reproduce and the output of the
`Code Time Tracker` log channel (`:lua require("code_time_tracker.log").show()` once that exists).
