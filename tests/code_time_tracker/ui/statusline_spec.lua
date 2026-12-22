local tracker = require "code_time_tracker"
local statusline = require "code_time_tracker.ui.statusline"
local stats = require "code_time_tracker.stats"
local storage = require "code_time_tracker.storage"
local spec_dir = debug.getinfo(1, "S").source:sub(2):match "^(.*/)"
local fixture = dofile(spec_dir .. "../storage/schema_fixture.lua")

local function insert_row(db, overrides)
  local row = {
    session_uuid = "row-1",
    user_id = "user-1",
    project_name = "project-a",
    language = "Lua",
    platform = "nvim",
    ide_name = "Neovim",
    ide_version = "0.13.0",
    start_time = os.date "%Y-%m-%dT%H:%M:%S",
    end_time = os.date("%Y-%m-%dT%H:%M:%S", os.time() + 1800),
  }
  for key, value in pairs(overrides or {}) do
    row[key] = value
  end
  return storage.sessions.insert(db, row)
end

describe("code_time_tracker.ui.statusline", function()
  local db
  local path
  local original_summary

  before_each(function()
    db, path = fixture.setup()
    original_summary = stats.summary
  end)

  after_each(function()
    statusline.stop()
    stats.summary = original_summary
    tracker.setup { database_path = path }
    fixture.cleanup(db, path)
  end)

  it("shouldReturnEmptyString when the statusline is disabled", function()
    tracker.setup { statusline = { enabled = false }, database_path = path }
    statusline.refresh()

    assert.are.equal("", statusline.component())
  end)

  it("shouldShowTheConfiguredScope when scope changes", function()
    local by_scope = {
      today = 5400,
      week = 3 * 3600 + 25 * 60,
      month = 2 * 86400 + 3 * 3600,
      year = 0,
      total = 4 * 3600,
    }
    stats.summary = function()
      return {
        today = by_scope.today,
        week = by_scope.week,
        month = by_scope.month,
        year = by_scope.year,
        total = by_scope.total,
      }
    end

    local expected = {
      today = "Today: 01:30:00",
      week = "This Week: 03:25:00",
      month = "This Month: 51:00:00",
      year = "This Year: 00:00:00",
      total = "Total: 04:00:00",
    }
    for scope, text in pairs(expected) do
      tracker.setup { statusline = { enabled = true, scope = scope }, database_path = path }
      local refreshed = statusline.refresh()
      assert.is_true(refreshed.ok, refreshed.err)
      assert.are.equal(text, statusline.component())
      assert.are.equal(text, refreshed.text)
    end
  end)

  it("shouldReuseTheCachedScopes when the scope changes without a new refresh", function()
    stats.summary = function()
      return { today = 1800, week = 7200, month = 9000, year = 10000, total = 20000 }
    end
    tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
    local refreshed = statusline.refresh()
    assert.is_true(refreshed.ok, refreshed.err)
    assert.are.equal("Today: 00:30:00", refreshed.text)

    tracker.config.statusline.scope = "week"
    assert.are.equal("This Week: 02:00:00", statusline.component())
  end)

  it("shouldEmitPlainStatuslineText when composed into a statusline expression", function()
    tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
    statusline.refresh()
    local text = statusline.component()
    assert.is_nil(text:find("%", 1, true), "statusline text must not contain %")
    assert.is_nil(text:find("\n", 1, true), "statusline text must be single-line")
    assert.is_nil(text:find("\27", 1, true), "statusline text must not contain escape sequences")
  end)

  it("shouldFormatClockDurations when given seconds", function()
    assert.are.equal("01:30:00", statusline.format_clock(5400))
    assert.are.equal("00:00:00", statusline.format_clock(0))
    assert.are.equal("00:00:00", statusline.format_clock(-5))
    assert.are.equal("00:00:00", statusline.format_clock "not a number")
    assert.are.equal("25:01:01", statusline.format_clock(90061))
    assert.are.equal("00:00:59", statusline.format_clock(59.9))
  end)

  it("shouldFormatCompactDurations when given seconds", function()
    assert.are.equal("2h 2m 17s", statusline.format_compact(7337))
    assert.are.equal("51m 37s", statusline.format_compact(3097))
    assert.are.equal("37s", statusline.format_compact(37))
    assert.are.equal("0s", statusline.format_compact(0))
    assert.are.equal("1h 0m 0s", statusline.format_compact(3600))
    assert.are.equal("0s", statusline.format_compact(-1))
  end)

  it("shouldFormatPercents when given a part and a total", function()
    assert.are.equal("50%", statusline.format_percent(50, 100))
    assert.are.equal("12.5%", statusline.format_percent(1, 8))
    assert.are.equal("0.5%", statusline.format_percent(1, 200))
    assert.are.equal("0%", statusline.format_percent(0, 100))
    assert.are.equal("0%", statusline.format_percent(50, 0))
  end)

  it("shouldNotTouchTheDatabase when the component is evaluated", function()
    tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
    local date = os.date "%Y-%m-%d"
    local inserted = insert_row(db, {
      start_time = date .. "T00:00:00",
      end_time = date .. "T00:30:00",
    })
    assert.is_true(inserted.ok, inserted.err)
    local refreshed = statusline.refresh()
    assert.is_true(refreshed.ok, refreshed.err)
    local cached = statusline.component()
    assert.are.equal("Today: 00:30:00", cached)

    -- After the cache is populated, the database must not be opened again by
    -- the component, even when the database is gone.
    local original_open = storage.open
    storage.open = function()
      error "component must not open the database"
    end
    local ok, value = pcall(statusline.component)
    storage.open = original_open

    assert.is_true(ok)
    assert.are.equal(cached, value)
  end)

  it("shouldShowUnavailableText when the database is unavailable", function()
    tracker.setup {
      statusline = { enabled = true, scope = "today" },
      database_path = fixture.directory() .. "/does-not-exist.db",
    }
    local refreshed = statusline.refresh()

    assert.is_false(refreshed.ok)
    assert.are.equal("Code Time Tracker: unavailable", refreshed.text)
    assert.are.equal("Code Time Tracker: unavailable", statusline.component())
  end)

  it("shouldStopRefreshing when stop is called", function()
    tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
    statusline.refresh()
    assert.is_true(statusline.stop().ok)
    assert.is_true(statusline.stop().ok)
  end)

  it("shouldRefresh when a session is written", function()
    tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
    local today = 30 * 60
    stats.summary = function()
      return { today = today, week = today, month = today, year = today, total = today }
    end
    statusline.refresh()
    assert.are.equal("Today: 00:30:00", statusline.component())

    today = 60 * 60
    vim.api.nvim_exec_autocmds("User", { pattern = "CodeTimeTrackerSessionWritten" })
    assert.are.equal("Today: 01:00:00", statusline.component())

    statusline.stop()
    today = 2 * 60 * 60
    vim.api.nvim_exec_autocmds("User", { pattern = "CodeTimeTrackerSessionWritten" })
    assert.are.equal("Today: 01:00:00", statusline.component())
  end)

  it("shouldAdd the live open session when the statusline renders with a session open", function()
    local original_date = os.date
    os.date = function(fmt, time)
      if fmt == "%Y-%m-%dT%H:%M:%S" and time == nil then
        return "2026-12-21T12:00:00"
      end
      return original_date(fmt, time)
    end
    tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
    stats.summary = function()
      return { today = 3600, week = 3600, month = 3600, year = 3600, total = 3600 }
    end
    statusline.refresh()
    assert.are.equal("Today: 01:00:00", statusline.component())

    local tracking = require "code_time_tracker.tracking"
    local original_current = tracking.current
    tracking.current = function()
      return {
        start_mono_ms = vim.uv.now() - 25 * 1000,
        start_time = "2026-12-21T11:59:35",
      }
    end
    local ok, err = pcall(function()
      assert.are.equal("Today: 01:00:25", statusline.component())
    end)
    tracking.current = original_current
    os.date = original_date
    if not ok then
      error(err, 0)
    end
  end)

  it("shouldFallBackToToday when the configured scope is unknown", function()
    local clock = require "code_time_tracker.clock"
    clock.set {
      now_timestamp = function()
        return "2026-12-22T00:00:30"
      end,
    }
    tracker.setup { statusline = { enabled = true, scope = "fortnight" }, database_path = path }
    stats.summary = function()
      return { today = 3600, week = 3600, month = 3600, year = 3600, total = 3600 }
    end
    statusline.refresh()
    assert.are.equal("Today: 01:00:00", statusline.component())

    local tracking = require "code_time_tracker.tracking"
    local original_current = tracking.current
    local now = vim.uv.now()
    tracking.current = function()
      return {
        start_mono_ms = now - 90 * 1000,
        start_time = "2026-12-21T23:59:00",
      }
    end
    local ok, err = pcall(function()
      -- The label fell back to Today, so the live seconds must be clipped to today (30s), not all 90s.
      assert.are.equal("Today: 01:00:30", statusline.component())
    end)
    tracking.current = original_current
    clock.set(nil)
    if not ok then
      error(err, 0)
    end
  end)

  it("shouldStop crediting idle time after the idle threshold", function()
    tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
    stats.summary = function()
      return { today = 3600, week = 3600, month = 3600, year = 3600, total = 3600 }
    end
    statusline.refresh()
    assert.are.equal("Today: 01:00:00", statusline.component())

    local tracking = require "code_time_tracker.tracking"
    local original_current = tracking.current
    local now = vim.uv.now()
    tracking.current = function()
      return {
        start_mono_ms = now - 200 * 1000,
        last_activity_ms = now - 190 * 1000,
        start_time = os.date("%Y-%m-%dT%H:%M:%S", os.time() - 200),
      }
    end
    local ok, err = pcall(function()
      -- 10s of activity plus the 60s idle credit; the remaining 130s of idleness are not credited.
      assert.are.equal("Today: 01:01:10", statusline.component())
    end)
    tracking.current = original_current
    if not ok then
      error(err, 0)
    end
  end)

  it("shouldIgnore an idle session whose capped end is before the current window", function()
    local clock = require "code_time_tracker.clock"
    clock.set {
      now_timestamp = function()
        return "2026-12-22T00:00:05"
      end,
    }
    tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
    stats.summary = function()
      return { today = 0, week = 0, month = 0, year = 0, total = 0 }
    end
    statusline.refresh()

    local tracking = require "code_time_tracker.tracking"
    local original_current = tracking.current
    local now = vim.uv.now()
    tracking.current = function()
      return {
        start_mono_ms = now - 305 * 1000,
        last_activity_ms = now - 125 * 1000,
        start_time = "2026-12-21T23:55:00",
      }
    end
    local ok, err = pcall(function()
      -- The idle cap ends the session at 23:59:00 (yesterday): nothing is credited to today.
      assert.are.equal("Today: 00:00:00", statusline.component())
    end)
    tracking.current = original_current
    clock.set(nil)
    if not ok then
      error(err, 0)
    end
  end)

  it(
    "shouldClip the live seconds to the current day when the session started before midnight",
    function()
      local original_date = os.date
      os.date = function(fmt, time)
        if fmt == "%Y-%m-%dT%H:%M:%S" and time == nil then
          return "2026-12-22T00:00:30"
        end
        return original_date(fmt, time)
      end
      tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
      stats.summary = function()
        return { today = 0, week = 0, month = 0, year = 0, total = 0 }
      end
      statusline.refresh()

      local tracking = require "code_time_tracker.tracking"
      local original_current = tracking.current
      tracking.current = function()
        return {
          start_mono_ms = vim.uv.now() - 90 * 1000,
          start_time = "2026-12-21T23:59:00",
        }
      end
      local ok, err = pcall(function()
        assert.are.equal("Today: 00:00:30", statusline.component())
      end)
      tracking.current = original_current
      os.date = original_date
      if not ok then
        error(err, 0)
      end
    end
  )

  it(
    "shouldClip the live seconds to the current week when the session started on Sunday",
    function()
      local original_date = os.date
      os.date = function(fmt, time)
        if fmt == "%Y-%m-%dT%H:%M:%S" and time == nil then
          return "2026-12-21T00:00:40"
        end
        return original_date(fmt, time)
      end
      tracker.setup { statusline = { enabled = true, scope = "week" }, database_path = path }
      stats.summary = function()
        return { today = 0, week = 0, month = 0, year = 0, total = 0 }
      end
      statusline.refresh()

      local tracking = require "code_time_tracker.tracking"
      local original_current = tracking.current
      tracking.current = function()
        return {
          start_mono_ms = vim.uv.now() - 100 * 1000,
          start_time = "2026-12-20T23:59:00",
        }
      end
      local ok, err = pcall(function()
        assert.are.equal("This Week: 00:00:40", statusline.component())
      end)
      tracking.current = original_current
      os.date = original_date
      if not ok then
        error(err, 0)
      end
    end
  )

  it("shouldRefresh the cache when the period rolls over", function()
    local original_date = os.date
    local now_text = "2026-12-21T23:59:50"
    os.date = function(fmt, time)
      if fmt == "%Y-%m-%dT%H:%M:%S" and time == nil then
        return now_text
      end
      return original_date(fmt, time)
    end
    local current_today = 3600
    local summary_calls = 0
    stats.summary = function()
      summary_calls = summary_calls + 1
      return {
        today = current_today,
        week = current_today,
        month = current_today,
        year = current_today,
        total = current_today,
      }
    end
    require("code_time_tracker.time.period_tracker").reset()
    tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
    summary_calls = 0
    statusline.refresh()
    assert.are.equal("Today: 01:00:00", statusline.component())
    assert.are.equal(1, summary_calls)

    assert.is_false(statusline.tick())
    assert.are.equal(1, summary_calls)

    now_text = "2026-12-22T00:00:01"
    current_today = 0
    local events = {}
    local group = vim.api.nvim_create_augroup("CttSpecPeriodReset", { clear = true })
    vim.api.nvim_create_autocmd("User", {
      group = group,
      pattern = require("code_time_tracker.time.period_tracker").PERIOD_RESET_EVENT,
      callback = function(args)
        events[#events + 1] = args.data and args.data.period or "?"
      end,
    })
    local original_cmd = vim.cmd
    local redraws = 0
    vim.cmd = function(arg, ...)
      if arg == "redrawstatus" then
        redraws = redraws + 1
        return
      end
      return original_cmd(arg, ...)
    end
    local ok, err = pcall(function()
      assert.is_true(statusline.tick())
      assert.are.equal(2, summary_calls)
      assert.are.equal(1, redraws)
      assert.are.equal("Today: 00:00:00", statusline.component())
      assert.are.same({ "today" }, events)
    end)
    vim.cmd = original_cmd
    pcall(vim.api.nvim_del_augroup_by_id, group)
    os.date = original_date
    if not ok then
      error(err, 0)
    end
  end)

  it("shouldFire the rollover event when a refresh ran after midnight", function()
    local original_date = os.date
    local now_text = "2026-12-21T23:59:50"
    os.date = function(fmt, time)
      if fmt == "%Y-%m-%dT%H:%M:%S" and time == nil then
        return now_text
      end
      return original_date(fmt, time)
    end
    require("code_time_tracker.time.period_tracker").reset()
    tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
    statusline.refresh()
    assert.is_false(statusline.tick())

    now_text = "2026-12-22T00:00:01"
    statusline.refresh()
    local events = {}
    local group = vim.api.nvim_create_augroup("CttSpecPeriodResetAfterRefresh", { clear = true })
    vim.api.nvim_create_autocmd("User", {
      group = group,
      pattern = require("code_time_tracker.time.period_tracker").PERIOD_RESET_EVENT,
      callback = function(args)
        events[#events + 1] = args.data and args.data.period or "?"
      end,
    })
    local original_cmd = vim.cmd
    vim.cmd = function(arg, ...)
      if arg == "redrawstatus" then
        return
      end
      return original_cmd(arg, ...)
    end
    local ok, err = pcall(function()
      assert.is_true(statusline.tick())
      assert.are.same({ "today" }, events)
    end)
    vim.cmd = original_cmd
    pcall(vim.api.nvim_del_augroup_by_id, group)
    os.date = original_date
    if not ok then
      error(err, 0)
    end
  end)

  it("shouldFire a reset for every rolled-over period when the year changes", function()
    local original_date = os.date
    local now_text = "2026-12-31T23:59:50"
    os.date = function(fmt, time)
      if fmt == "%Y-%m-%dT%H:%M:%S" and time == nil then
        return now_text
      end
      return original_date(fmt, time)
    end
    require("code_time_tracker.time.period_tracker").reset()
    tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
    statusline.refresh()
    assert.is_false(statusline.tick())

    now_text = "2027-01-01T00:00:01"
    local events = {}
    local group = vim.api.nvim_create_augroup("CttSpecMultiPeriodReset", { clear = true })
    vim.api.nvim_create_autocmd("User", {
      group = group,
      pattern = require("code_time_tracker.time.period_tracker").PERIOD_RESET_EVENT,
      callback = function(args)
        events[#events + 1] = args.data and args.data.period or "?"
      end,
    })
    local original_cmd = vim.cmd
    vim.cmd = function(arg, ...)
      if arg == "redrawstatus" then
        return
      end
      return original_cmd(arg, ...)
    end
    local ok, err = pcall(function()
      assert.is_true(statusline.tick())
      assert.are.same({ "today", "month", "year" }, events)
    end)
    vim.cmd = original_cmd
    pcall(vim.api.nvim_del_augroup_by_id, group)
    os.date = original_date
    if not ok then
      error(err, 0)
    end
  end)

  it("shouldTickQuietly when the statusline is disabled", function()
    tracker.setup { statusline = { enabled = false }, database_path = path }
    local original_cmd = vim.cmd
    local redraws = 0
    vim.cmd = function(arg, ...)
      if arg == "redrawstatus" then
        redraws = redraws + 1
        return
      end
      return original_cmd(arg, ...)
    end
    local ok, err = pcall(function()
      for _ = 1, 3 do
        assert.is_false(statusline.tick())
      end
      assert.are.equal(0, redraws)
    end)
    vim.cmd = original_cmd
    if not ok then
      error(err, 0)
    end
  end)

  it("shouldRequestARedraw when a session is open", function()
    require("code_time_tracker.time.period_tracker").reset()
    local tracking = require "code_time_tracker.tracking"
    local original_current = tracking.current
    local original_cmd = vim.cmd
    local redraws = 0
    vim.cmd = function(arg, ...)
      if arg == "redrawstatus" then
        redraws = redraws + 1
        return
      end
      return original_cmd(arg, ...)
    end

    local ok, err = pcall(function()
      tracking.current = function()
        return nil
      end
      assert.is_false(statusline.tick())
      assert.are.equal(0, redraws)

      tracking.current = function()
        return {
          start_mono_ms = vim.uv.now(),
          start_time = os.date "%Y-%m-%dT%H:%M:%S",
        }
      end
      assert.is_true(statusline.tick())
      assert.are.equal(1, redraws)
    end)
    tracking.current = original_current
    vim.cmd = original_cmd
    if not ok then
      error(err, 0)
    end
  end)

  it("shouldPoll the database when no session is open", function()
    tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
    local calls = 0
    local current_today = 3600
    stats.summary = function()
      calls = calls + 1
      return {
        today = current_today,
        week = current_today,
        month = current_today,
        year = current_today,
        total = current_today,
      }
    end
    assert.is_true(statusline.poll())
    assert.are.equal(1, calls)
    current_today = 4200
    assert.is_true(statusline.poll())
    assert.are.equal(2, calls)
    assert.are.equal("Today: 01:10:00", statusline.component())
  end)

  it("shouldFreezeTheDatabaseBase while a session is open and reload it after", function()
    local original_date = os.date
    os.date = function(fmt, time)
      if fmt == "%Y-%m-%dT%H:%M:%S" and time == nil then
        return "2026-12-21T12:00:00"
      end
      return original_date(fmt, time)
    end
    local stats_calls = 0
    local current_today = 3600
    stats.summary = function()
      stats_calls = stats_calls + 1
      return {
        today = current_today,
        week = current_today,
        month = current_today,
        year = current_today,
        total = current_today,
      }
    end
    tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
    assert.are.equal("Today: 01:00:00", statusline.component())

    local tracking = require "code_time_tracker.tracking"
    local original_current = tracking.current
    tracking.current = function()
      return {
        start_mono_ms = vim.uv.now() - 30 * 1000,
        start_time = "2026-12-21T11:59:30",
      }
    end
    local ok, err = pcall(function()
      current_today = 4260
      local calls_before = stats_calls
      assert.is_false(statusline.poll())
      assert.are.equal(calls_before, stats_calls)
      assert.are.equal("Today: 01:00:30", statusline.component())

      tracking.current = function()
        return nil
      end
      assert.is_true(statusline.poll())
      assert.are.equal(calls_before + 1, stats_calls)
      assert.are.equal("Today: 01:11:00", statusline.component())
    end)
    tracking.current = original_current
    os.date = original_date
    if not ok then
      error(err, 0)
    end
  end)

  it("shouldRefreshTheBaseline when a session opens", function()
    local original_date = os.date
    os.date = function(fmt, time)
      if fmt == "%Y-%m-%dT%H:%M:%S" and time == nil then
        return "2026-12-21T12:00:00"
      end
      return original_date(fmt, time)
    end
    require("code_time_tracker.time.period_tracker").reset()
    local calls = 0
    local current_today = 3600
    stats.summary = function()
      calls = calls + 1
      return {
        today = current_today,
        week = current_today,
        month = current_today,
        year = current_today,
        total = current_today,
      }
    end
    tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }

    local tracking = require "code_time_tracker.tracking"
    local original_current = tracking.current
    local original_cmd = vim.cmd
    vim.cmd = function(arg, ...)
      if arg == "redrawstatus" then
        return
      end
      return original_cmd(arg, ...)
    end
    local ok, err = pcall(function()
      -- Another client persisted its session just before this one opened; the
      -- first tick of the new session folds it into the baseline.
      current_today = 3660
      local session_mono = vim.uv.now()
      tracking.current = function()
        return { start_mono_ms = session_mono, start_time = "2026-12-21T12:00:00" }
      end
      local calls_before = calls
      assert.is_true(statusline.tick())
      assert.are.equal(calls_before + 1, calls)
      assert.are.equal("Today: 01:01:00", statusline.component())

      -- Once the baseline matches the open session, ticks stop polling the database.
      current_today = 4260
      assert.is_true(statusline.tick())
      assert.are.equal(calls_before + 1, calls)
      assert.are.equal("Today: 01:01:00", statusline.component())
    end)
    tracking.current = original_current
    vim.cmd = original_cmd
    os.date = original_date
    if not ok then
      error(err, 0)
    end
  end)

  it("shouldRefreshTheBaseline when a session starts", function()
    local calls = 0
    local current_today = 3600
    stats.summary = function()
      calls = calls + 1
      return {
        today = current_today,
        week = current_today,
        month = current_today,
        year = current_today,
        total = current_today,
      }
    end
    tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
    local calls_before = calls
    local tracking = require "code_time_tracker.tracking"
    local original_current = tracking.current
    local session_mono = vim.uv.now()
    tracking.current = function()
      return { start_mono_ms = session_mono, start_time = "2026-12-21T12:00:00" }
    end
    local ok, err = pcall(function()
      current_today = 3660
      vim.api.nvim_exec_autocmds("User", { pattern = "CodeTimeTrackerSessionStarted" })
      assert.are.equal(calls_before + 1, calls)
      assert.are.equal("Today: 01:01:00", statusline.component())
    end)
    tracking.current = original_current
    if not ok then
      error(err, 0)
    end
  end)

  it("shouldSkipTheRefresh when a session is written while a session is open", function()
    local calls = 0
    local current_today = 3600
    stats.summary = function()
      calls = calls + 1
      return {
        today = current_today,
        week = current_today,
        month = current_today,
        year = current_today,
        total = current_today,
      }
    end
    tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
    local calls_before = calls
    local tracking = require "code_time_tracker.tracking"
    local original_current = tracking.current
    tracking.current = function()
      return { start_mono_ms = 1234, start_time = "2026-12-21T12:00:00" }
    end
    local ok, err = pcall(function()
      current_today = 4260
      vim.api.nvim_exec_autocmds("User", { pattern = "CodeTimeTrackerSessionWritten" })
      assert.are.equal(calls_before, calls)

      tracking.current = function()
        return nil
      end
      vim.api.nvim_exec_autocmds("User", { pattern = "CodeTimeTrackerSessionWritten" })
      assert.are.equal(calls_before + 1, calls)
    end)
    tracking.current = original_current
    if not ok then
      error(err, 0)
    end
  end)

  it("shouldPollFromTheRefreshTimer while a session is open", function()
    statusline.stop()
    local uv = vim.uv or vim.loop
    local original_new_timer = uv.new_timer
    local refresh_callback = nil
    uv.new_timer = function()
      local fake = {}
      function fake:start(timeout, _repeat_ms, callback)
        if timeout == 30 * 1000 then
          refresh_callback = callback
        end
      end
      function fake:stop() end
      function fake:close() end
      function fake:is_closing()
        return false
      end
      return fake
    end
    local calls = 0
    stats.summary = function()
      calls = calls + 1
      return { today = 7200, week = 7200, month = 7200, year = 7200, total = 7200 }
    end
    local setup_ok, setup_err = pcall(function()
      tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
    end)
    uv.new_timer = original_new_timer
    if not setup_ok then
      error(setup_err, 0)
    end
    assert.is_function(refresh_callback)

    local tracking = require "code_time_tracker.tracking"
    local original_current = tracking.current
    tracking.current = function()
      return { start_mono_ms = 9876, start_time = "2026-12-21T12:00:00" }
    end
    local calls_before = calls
    local ok, err = pcall(function()
      refresh_callback()
      vim.wait(100, function()
        return false
      end, 10)
      assert.are.equal(calls_before, calls)

      tracking.current = function()
        return nil
      end
      refresh_callback()
      vim.wait(500, function()
        return calls > calls_before
      end, 10)
      assert.are.equal(calls_before + 1, calls)
    end)
    tracking.current = original_current
    if not ok then
      error(err, 0)
    end
  end)

  it("shouldRetryAFailedBaselineReadAtThePollCadence while a session is open", function()
    local clock = require "code_time_tracker.clock"
    local original_open = storage.open
    local original_date = os.date
    local opens = 0
    local fail_open = true
    storage.open = function(...)
      opens = opens + 1
      if fail_open then
        return { ok = false, err = "busy" }
      end
      return original_open(...)
    end
    local fake_ms = 1000000
    clock.set {
      now_ms = function()
        return fake_ms
      end,
    }
    os.date = function(fmt, time)
      if fmt == "%Y-%m-%dT%H:%M:%S" and time == nil then
        return "2026-12-21T12:00:00"
      end
      return original_date(fmt, time)
    end
    require("code_time_tracker.time.period_tracker").reset()
    tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
    local tracking = require "code_time_tracker.tracking"
    local original_current = tracking.current
    local session_mono = fake_ms
    tracking.current = function()
      return { start_mono_ms = session_mono, start_time = "2026-12-21T12:00:00" }
    end
    local original_cmd = vim.cmd
    vim.cmd = function(arg, ...)
      if arg == "redrawstatus" then
        return
      end
      return original_cmd(arg, ...)
    end
    local ok, err = pcall(function()
      -- The baseline read at session start fails.
      assert.is_true(statusline.tick())
      assert.is_true(statusline.component():find "unavailable" ~= nil)
      local opens_after_failure = opens

      -- Ticks inside the poll interval do not retry.
      assert.is_true(statusline.tick())
      assert.are.equal(opens_after_failure, opens)

      -- After the poll interval the read is retried and recovers.
      fake_ms = fake_ms + 30 * 1000
      fail_open = false
      assert.is_true(statusline.tick())
      assert.are.equal(opens_after_failure + 1, opens)
      assert.are.equal("Today: 00:00:30", statusline.component())
    end)
    tracking.current = original_current
    vim.cmd = original_cmd
    os.date = original_date
    storage.open = original_open
    clock.set(nil)
    if not ok then
      error(err, 0)
    end
  end)

  it("shouldNotRetryTheBaselineReadEveryTick when the database is unavailable", function()
    local original_open = storage.open
    local original_date = os.date
    local opens = 0
    storage.open = function()
      opens = opens + 1
      return { ok = false, err = "unavailable" }
    end
    os.date = function(fmt, time)
      if fmt == "%Y-%m-%dT%H:%M:%S" and time == nil then
        return "2026-12-21T12:00:00"
      end
      return original_date(fmt, time)
    end
    require("code_time_tracker.time.period_tracker").reset()
    tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
    local tracking = require "code_time_tracker.tracking"
    local original_current = tracking.current
    local session_mono = vim.uv.now()
    tracking.current = function()
      return { start_mono_ms = session_mono, start_time = "2026-12-21T12:00:00" }
    end
    local original_cmd = vim.cmd
    vim.cmd = function(arg, ...)
      if arg == "redrawstatus" then
        return
      end
      return original_cmd(arg, ...)
    end
    local opens_before = opens
    local ok, err = pcall(function()
      for _ = 1, 3 do
        assert.is_true(statusline.tick())
      end
      assert.are.equal(opens_before + 1, opens)
    end)
    tracking.current = original_current
    vim.cmd = original_cmd
    os.date = original_date
    storage.open = original_open
    if not ok then
      error(err, 0)
    end
  end)
end)
