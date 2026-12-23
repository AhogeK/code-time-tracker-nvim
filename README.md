# Code Time Tracker for Neovim

Automatic coding-time tracking and private, local analytics for Neovim — part of the
**Code Time Tracker** family, which shares one coding history across editors.

**Status:** `v0.11.1` — under development. The previous pre-release was macOS arm64 only; Windows
and Linux are unverified. This version contains the shared-database storage layer,
the tracking layer that records sessions from editor activity, the local statistics layer that
aggregates sessions into the summary, heatmap, streak, time-of-day, week-hour, language, project,
hourly and weekday dimensions, the sync layer that pushes and pulls sessions with a self-hosted
ctt-server, and the UI layer: a family-style statusline component, the `:CodeTimeTracker` summary
with a 14-day sparkline and distribution bars, sync and status commands, and a help file covering
every option and command.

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
  key are configured. `:CodeTimeTracker sync` and automatic sync rounds require `curl`.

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

## Statusline

The plugin never rewrites your `statusline` option. Add the component yourself:

```vim
set statusline=%f\ %=%{v:lua.require('code_time_tracker').statusline()}\ %l:%c
```

Put the component to the right of `%=` (or after `%f`): with the component at the far left,
a long file name overflows a 60-column statusline and Neovim truncates the clock text.

The component shows the tracked time for `statusline.scope` (`total`, `today`, `week`, `month` or
`year`) in the family text format `<label>: HH:mm:ss`, where the label is `Total`, `Today`,
`This Week`, `This Month` or `This Year` — for example `Today: 01:30:00`. It is plain text with no
icon or escape sequences, evaluated on every redraw from a cached value refreshed on a 30-second
poll while no session is open, when a session opens and when a session row is written; the live
seconds of the open session are added on top (the database baseline stays fixed while a session is
open, so rows another client persists meanwhile are folded in when it ends), clipped to the
configured scope's period window (day, ISO week, month or year), and the statusline is
redrawn every second while a session is open, so the clock advances while you work. When the period
window rolls over the cache reloads within one second, so `Today` resets without restarting Neovim.
The component never touches the database; when the shared database is unavailable it shows
`Code Time Tracker: unavailable`.

## Commands

- `:CodeTimeTracker` — open the read-only summary scratch buffer titled `Code Time Tracker
  Statistics`: Summary cards (Today, Daily Avg, This Week, This Month, This Year, Total), Yearly
  Coding Activity with a 14-day sparkline, Languages and Projects bars, and Sync state. Press `q`
  or `<C-w>` to close.
- `:CodeTimeTracker scope [today|week|month|year|total]` — switch the statusline scope at
  runtime without restarting or flushing the open session; without an argument it cycles
  through the five scopes. While a session is open the switch reuses the cached per-scope
  baseline (no mid-session database read). Map `<Plug>(CodeTimeTrackerCycleScope)` to one key
  for a single-key switch, for example
  `vim.keymap.set("n", "<leader>ts", "<Plug>(CodeTimeTrackerCycleScope)")`.
- `:CodeTimeTracker sync` — run one sync round and report the result. Sync requires a
  `server_url` and a stored API key, and the sync layer reaches the server through the `curl`
  binary on `PATH`.
- `:CodeTimeTracker status` — show the plugin state as text.

## Highlights and themes

The summary window uses plugin highlight groups that link to canonical Neovim groups, so every
colorscheme (tokyonight, catppuccin, gruvbox, rose-pine, kanagawa, everforest, nightfox, …)
applies out of the box and a theme or the user can override any group:

| Group | Default link | Used for |
| --- | --- | --- |
| `CodeTimeTrackerTitle` | `Title` | section headings |
| `CodeTimeTrackerLabel` | `Comment` | card labels and sync details |
| `CodeTimeTrackerBar` | `Identifier` | filled chart bar |
| `CodeTimeTrackerBarEmpty` | `Comment` | empty chart bar |
| `CodeTimeTrackerSparkline` | `Special` | 14-day sparkline |

The plugin never hardcodes colours, declares every group with `default = true` and re-applies the
links after every `:colorscheme`. Override a group before or after `setup()`:

```lua
vim.api.nvim_set_hl(0, "CodeTimeTrackerBar", { fg = "#89b4fa" })
```

The statusline component is plain text, so it inherits the highlight of the surrounding statusline
expression or statusline plugin.

Other UI plugins: the statusline component has no `%` items or escape sequences and the plugin never
rewrites `statusline` (lualine, mini.statusline, heirline, airline, dropbar statusline); commands
report through `vim.notify` (noice.nvim, nvim-notify, snacks notifier, fidget); the summary buffer is
unlisted (`buflisted = false`, `buftype = nofile`) so bufferline, tabline and buffer switchers skip
it; the summary window sets `winbar` only on itself, so a winbar plugin such as dropbar.nvim or
barbecue may replace the title without breaking; keymaps are buffer-local (`q`, `<C-w>`).

See `:help code-time-tracker` for the full documentation.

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
