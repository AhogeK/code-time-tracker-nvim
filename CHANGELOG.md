# Changelog

All notable changes to the Code Time Tracker for Neovim extension are documented here.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project uses
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.4.0] - Unreleased

Adds the local statistics layer: session history aggregates into the summary, daily heatmap, streaks
and the time-of-day, week-hour, language, project, hourly and weekday distributions with the
server's merged and raw duration semantics on a timezone-free local wall-clock axis. The fixture
under `tests/fixtures/` is the hand-checked oracle for every dimension.

### Added

- Wall-clock period helpers, interval merging and day splitting, and the statistics dimensions.
- The display-only Neovim filetype bridge consulted only for `unknown` vocabulary outcomes.
- The `tests/fixtures/sessions.json` and `tests/fixtures/expected_stats.json` fixtures.

## [0.3.0] - Unreleased

Adds the tracking layer: editor activity opens and extends sessions, an idle timer writes them to
the shared database, and the public start/stop API flushes the open session on shutdown. Tracking
is opt-in through `setup()`.

### Added

- The tracking write-back loop: activity events, a 5 s idle check, one row per session and a
  graceful degradation when the shared database is missing or busy.
- `idle_check_interval_ms` and `tracking.enabled` configuration options, and the
  family-compatible 60 s `idle_threshold_ms` default.
- Public `start_tracking()` and `stop_tracking()` functions.

## [0.2.0] - Unreleased

Adds the shared-database storage layer: SQLite access through LuaJIT's FFI with a busy timeout and
classified lock errors, session row reads and writes in the family's schema and timestamp format,
local user id resolution, the sync cursor and an exact mirror of the server's language vocabulary.
The test suite runs against a temporary database, and the local gate guards the shared database
against changes.

### Added

- SQLite connection, query and execute helpers that never create the shared database file.
- Session insert, range list and unsynced-row queries with pre-insert validation.
- Local user id resolution and the per-device sync cursor.
- The server's language vocabulary copy and lookup, plus `make vocabulary` to refresh it.

## [0.1.0] - Unreleased

First commit of the repository: the project skeleton (plugin entry point, configuration defaults,
version source, Vim help), the engineering rules (`AGENTS.md`), the AI memory (`memory-bank/`), the
development plan (`.omp/`, not committed) and the build tooling.

No tracking, statistics, sync or UI feature is implemented yet — this version is the starting
point, not a usable release.
