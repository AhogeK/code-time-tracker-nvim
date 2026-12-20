# Code Time Tracker for Neovim

Automatic coding-time tracking and private, local analytics for Neovim — part of the
**Code Time Tracker** family, which shares one coding history across editors.

**Status:** `v0.5.0` — under development. This version contains the shared-database storage layer,
the tracking layer that records sessions from editor activity, the local statistics layer that
aggregates sessions into the summary, heatmap, streak, time-of-day, week-hour, language, project,
hourly and weekday dimensions, and the sync layer that pushes and pulls sessions with a
self-hosted ctt-server; the statusline and a published package are still ahead.

## The family

Code Time Tracker keeps one local session history and one export format across editors and
dashboards:

| Project | Role |
| --- | --- |
| [JetBrains plugin](https://github.com/AhogeK/code-time-tracker) | Original client; **owns the shared SQLite schema** |
| [VS Code extension](https://github.com/AhogeK/code-time-tracker-vscode) | Second client, same database, export format and sync protocol |
| [ctt-web](https://github.com/AhogeK/ctt-web) | Self-hosted dashboard for the collected history |
| [ctt-server](https://github.com/AhogeK/ctt-server) | Optional sync backend; the statistics contract is decided there |

This plugin is the third client. It reads and writes the **same** local database the JetBrains
plugin uses (`~/.config/code-time-tracker/coding_data.db` on macOS and Linux,
`%APPDATA%\code-time-tracker\` on Windows) and never creates, migrates or alters its schema — the
JetBrains plugin owns that.

## Planned scope

The plan that drives this repository lives outside version control (`.omp/`, agent work
products). Its stages are:

1. **Storage** — open the shared database read/write, with a busy timeout and classified lock
   errors, without touching the schema.
2. **Tracking** — derive sessions from editor activity and idle thresholds, and write them with
   the same shape the other clients write.
3. **Statistics** — aggregate locally (today, week, month, year, project, language, hourly
   distribution) with the same semantics as the JetBrains plugin.
4. **Sync** — optional push/pull against a self-hosted ctt-server, with the API key kept in a
   local, permission-restricted file.
5. **UI** — a statusline component and a summary command.

## Requirements

- Neovim `0.10` or later (developed and verified on `0.13.0`).
- The shared database is created and owned by the JetBrains plugin. Without it, this plugin can
  only read and report an empty history — it will not create the schema itself.
- The system `curl` binary on `PATH` — the sync layer uses it to reach a self-hosted ctt-server;
  it is a system tool, not a plugin dependency. Sync stays off until both a server URL and an API
  key are configured.

## Installation

There is no released package yet. To try the source:

```bash
git clone https://github.com/AhogeK/code-time-tracker-nvim.git
```

```lua
-- lazy.nvim
{ "AhogeK/code-time-tracker-nvim", config = function() require("code_time_tracker").setup() end }
```

```lua
-- any other plugin manager, or a plain init.lua
require("code_time_tracker").setup()
```

## Development

```bash
make deps    # fetch the test-only dependencies into .tests/
make test    # run the test suite in a headless Neovim
make lint    # static checks (selene)
make fmt     # format the sources (stylua)
make gate    # the local gate: format check, lint, tests and the privacy scan
```

The full engineering rules live in [`AGENTS.md`](./AGENTS.md); the AI-facing memory and the
development plan live in `memory-bank/` and `.omp/` respectively.

## Documentation

- [README](https://github.com/AhogeK/code-time-tracker-nvim/blob/master/README.md)
- [Changelog](https://github.com/AhogeK/code-time-tracker-nvim/blob/master/CHANGELOG.md)
- [Contributing](https://github.com/AhogeK/code-time-tracker-nvim/blob/master/CONTRIBUTING.md)

## License

[MIT](./LICENSE) © AhogeK
