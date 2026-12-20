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
      today = 45 * 60,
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
      today = "45m",
      week = "3h25m",
      month = "2d3h",
      year = "0m",
      total = "4h0m",
    }
    for scope, text in pairs(expected) do
      tracker.setup { statusline = { enabled = true, scope = scope }, database_path = path }
      local refreshed = statusline.refresh()
      assert.is_true(refreshed.ok, refreshed.err)
      assert.truthy(statusline.component():find(text, 1, true))
      assert.are.equal(text, statusline.format_duration(by_scope[scope]))
    end
  end)

  it("shouldFormatDurations when given seconds", function()
    assert.are.equal("0m", statusline.format_duration(0))
    assert.are.equal("45m", statusline.format_duration(45 * 60))
    assert.are.equal("3h25m", statusline.format_duration(3 * 3600 + 25 * 60))
    assert.are.equal("2d3h", statusline.format_duration(2 * 86400 + 3 * 3600))
  end)

  it("shouldNotTouchTheDatabase when the component is evaluated", function()
    tracker.setup { statusline = { enabled = true, scope = "today" }, database_path = path }
    local inserted = insert_row(db)
    assert.is_true(inserted.ok, inserted.err)
    local refreshed = statusline.refresh()
    assert.is_true(refreshed.ok, refreshed.err)
    local cached = statusline.component()
    assert.truthy(cached ~= "")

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

  it("shouldShowDistinctMarker when the database is unavailable", function()
    tracker.setup {
      statusline = { enabled = true, scope = "today" },
      database_path = fixture.directory() .. "/does-not-exist.db",
    }
    local refreshed = statusline.refresh()

    assert.is_false(refreshed.ok)
    local text = statusline.component()
    assert.truthy(text ~= "" and text ~= "0m")
    assert.truthy(text:find("⏱?", 1, true))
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
    assert.are.equal("⏱ 30m", statusline.component())

    today = 60 * 60
    vim.api.nvim_exec_autocmds("User", { pattern = "CodeTimeTrackerSessionWritten" })
    assert.are.equal("⏱ 1h0m", statusline.component())

    statusline.stop()
    today = 2 * 60 * 60
    vim.api.nvim_exec_autocmds("User", { pattern = "CodeTimeTrackerSessionWritten" })
    assert.are.equal("⏱ 1h0m", statusline.component())
  end)
end)
