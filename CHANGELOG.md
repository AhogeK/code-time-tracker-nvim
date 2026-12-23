# Changelog

All notable changes to the Code Time Tracker for Neovim extension are documented here.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project uses
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.11.1] - Unreleased

### Fixed

- Window or terminal resizes no longer count as activity. Neovim fires `WinScrolled` for a resize
  too (the viewport moves to keep the cursor visible), and the plugin treated that as a user
  scroll, so an idle editor could open a minute-long session by itself after the machine woke and
  the terminal reflowed. `WinScrolled` now only counts when the window size did not change.

## [0.11.0] - Unreleased

### Added

- `:CodeTimeTracker scope [today|week|month|year|total]` switches the statusline scope at
  runtime without restarting Neovim or flushing the open session; without an argument it cycles
  through the five scopes, and the subcommand completes the scope names. The statusline snapshot
  now caches all five scope totals, so a switch during an open session reuses the fixed baseline
  instead of re-reading the database. `statusline.scope` in `setup()` remains the persistent
  option.
- `<Plug>(CodeTimeTrackerCycleScope)` normal-mode mapping cycles the scope; map it to a single
  key, for example `vim.keymap.set("n", "<leader>ts", "<Plug>(CodeTimeTrackerCycleScope)")`.

## [0.10.3] - Unreleased

### Fixed

- Activity in an untracked buffer (terminal, help, prompt, quickfix, nofile, unmodifiable or
  read-only) now closes any open session at that moment instead of leaving it to the idle timer.
  Previously the statusline's live clock kept counting through the idle tail while keys in
  `:terminal` or `:help` looked like they were being recorded.

## [0.10.2] - Unreleased

### Fixed

- The statusline no longer polls the database periodically while a session is open. An open
  session adds its live seconds on top of the cached database figure, so a poll in the middle of a
  session double-counted rows another client persisted in the meantime (for example a JetBrains idle
  tail overlapping the start of a Neovim session). The database is re-read when the session ends,
  when a session opens (a new `CodeTimeTrackerSessionStarted` User event, so rows another client
  persisted before it opened are folded in right away) and while no session is open: the fixed
  baseline plus live ticker rule of the JetBrains widget, whose database baseline stays fixed for
  the whole open session. A failed read is retried at the 30-second poll cadence instead of
  on every one-second tick, and the `CodeTimeTrackerSessionWritten` handler and the sync command
  follow the same rule.

## [0.10.1] - Unreleased

### Fixed

- Opening a file (`nvim file`) no longer starts a session before the first interaction: activity
  raised before `VimEnter` is ignored, matching the JetBrains and VS Code clients. Special
  buffers (terminal, help, prompt, quickfix, nofile), unmodifiable documents and read-only files
  (`nvim -R`, `:view`) no longer count as activity.

## [0.10.0] - Unreleased

Period boundary tracker and a tracking-disable fix.

### Added

- **Period boundary tracker** (`time/period_tracker.lua`), the JetBrains `PeriodManager`
  equivalent: it snapshots the day, ISO week, month and year window starts and the statusline
  checks it once per second; a rollover fires the `User` `CodeTimeTrackerPeriodReset` event
  (`data.period`) before refreshing the cache.

### Fixed

- Re-running `setup()` with `tracking.enabled = false` now stops the tracking loop (activity
  listeners, idle timer and the open session are torn down) instead of only flushing the open
  session and letting the next activity open a new one.

## [0.9.0] - 2026-12-21

First public pre-release: macOS arm64 is verified on Neovim 0.12.6 and 0.13.0; Windows and Linux
are unverified.

Session splits, the five persist points, idle-capped statusline time, an injectable clock and
periodic sync.

### Changed

- **One row per (project, language).** Moving to a buffer of another filetype or another project
  ends the open session at that moment and starts a new one, matching the JetBrains client's split
  rule. Unnamed scratch buffers are no longer tracked.

### Added

- **Five persist points**, matching the JetBrains client: idle timeout, filetype/project switch,
  buffer wipe (`BufDelete` / `BufWipeout`), a re-run of `setup()` (settings change) and process
  exit (`VimLeavePre`). Only the idle close credits the idle tail (last activity + threshold);
  every other close ends the session at the current time.
- **Periodic sync**: `sync_interval_minutes` (default 5, fixed delay) starts the sync timer when a
  server URL and a stored API key are configured, and stops it on exit or when disabled.
- **`clock.lua`** is now the single time source (`now_ms`, `now_epoch`, `now_timestamp`), with a
  test hook (`clock.set`) and a test that fails if any other module reads the host clock directly.
- The statusline stops crediting time once the open session has been idle longer than
  `idle_threshold_ms` (the JetBrains widget stops counting there too).

## [0.8.0] - Unreleased

Live statusline clock, fuller editor activity detection and automatic period resets.

### Added

- Editor activity now includes text changes in insert mode (`TextChangedI`, `TextChangedP`),
  insert-mode cursor movement (`CursorMovedI`), scrolling (`WinScrolled`), saving (`BufWritePost`)
  and window switches (`WinEnter`), matching the JetBrains and VS Code activity triggers.
- The statusline clock advances while a session is open: the open session's elapsed seconds are
  clipped to the configured scope's period window and added to the cached database value, and the
  statusline is redrawn once per second while a session is open.
- The cached statusline figure reloads within one second when the configured period window rolls
  over (day, ISO week, month or year), so `Today` resets without restarting Neovim.

## [0.7.0] - Unreleased

Aligns the user interface with the JetBrains plugin and VS Code extension: the statusline uses the
family `<label>: HH:mm:ss` text, and the summary panel follows the family layout with a 14-day
sparkline and adaptive distribution bars.

### Changed

- The statusline component renders the family text `Today: 01:30:00` instead of a compact duration
  and clock icon; an unavailable database renders `Code Time Tracker: unavailable`.
- The summary panel is titled `Code Time Tracker Statistics` in the window bar only and shows
  Summary, Yearly Coding Activity, Languages, Projects and Sync sections with compact durations,
  family percent formatting and the family empty, error and sync copy.

### Added

- A 14-day activity sparkline with its explicit maximum under Yearly Coding Activity.
- Adaptive `█`/`░` distribution bars for Languages and Projects.
- `daily_average` in the statistics summary.
- `CodeTimeTracker*` highlight groups linked to canonical Neovim groups with `default = true`,
  re-applied on `ColorScheme`, and summary extmarks for headings, labels, bars and the sparkline;
  the plugin sets no literal colours, so any colorscheme applies and any group can be overridden.

## [0.6.0] - Unreleased

Adds the user-interface layer: a statusline component and the `:CodeTimeTracker` summary, sync and
status commands. The summary opens in a read-only scratch buffer, the help file documents every
option and command, and the release package verifies the bundled language vocabulary.

### Added

- The statusline component with cached refresh, scope selection, compact duration formatting and a
  distinct unavailable-database marker.
- The `:CodeTimeTracker` command with the summary scratch buffer, `:CodeTimeTracker sync` and
  `:CodeTimeTracker status`, and `plugin/code_time_tracker.lua` for command registration.
- Help documentation for commands, the statusline component and every configuration option, plus
  tests comparing the help file with the configuration defaults and registered commands.

## [0.5.0] - Unreleased

Adds the sync layer: dirty sessions push to a self-hosted ctt-server in batches of 500 and remote
changes pull and apply through the server's LWW conflict resolver. Sync is off by default and needs
both a configured server URL and a stored API key; the key lives in a 0600 credentials file under
Neovim's data directory, and requests go through the system `curl` binary.

### Added

- The credentials store for the `cttak_` API key with owner-only permissions and prefix-only
  redaction.
- The sync modules: transport seam, local-to-Instant conversion, device identity, error
  classification, conflict resolution, push/pull client and the sync round timer.
- Unit tests for the sync layer and a loopback transport test for the curl path.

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
