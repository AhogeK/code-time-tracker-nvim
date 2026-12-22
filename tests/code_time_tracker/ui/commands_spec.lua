local tracker = require "code_time_tracker"
local commands = require "code_time_tracker.ui.commands"
local sync = require "code_time_tracker.sync"
local storage = require "code_time_tracker.storage"
local connection = require "code_time_tracker.storage.connection"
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

local function today_session(overrides)
  local date = os.date "%Y-%m-%d"
  local base = {
    start_time = date .. "T00:00:00",
    end_time = date .. "T00:30:00",
  }
  for key, value in pairs(overrides or {}) do
    base[key] = value
  end
  return base
end

local function capture_notify(callback)
  local messages = {}
  local original = vim.notify
  vim.notify = function(message)
    messages[#messages + 1] = message
  end
  local ok, err = pcall(callback)
  vim.notify = original
  if not ok then
    error(err)
  end
  return table.concat(messages, "\n")
end

local function current_summary_buffer()
  local bufnr = vim.api.nvim_get_current_buf()
  return bufnr, vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
end

local function close_summary()
  if vim.api.nvim_win_get_config(0).relative ~= "" or #vim.api.nvim_list_wins() > 1 then
    vim.cmd "close"
  end
end

describe("code_time_tracker.ui.commands", function()
  local db
  local path
  local original_sync_once
  local original_enabled

  before_each(function()
    db, path = fixture.setup()
    original_sync_once = sync.sync_once
    original_enabled = sync.enabled
    tracker.setup { database_path = path }
  end)

  after_each(function()
    close_summary()
    sync.sync_once = original_sync_once
    sync.enabled = original_enabled
    tracker.setup { database_path = path }
    fixture.cleanup(db, path)
  end)

  it("shouldOpenScratchBuffer when the summary command runs", function()
    local inserted = insert_row(db, today_session { session_uuid = "today-row" })
    assert.is_true(inserted.ok, inserted.err)

    vim.cmd "CodeTimeTracker"
    local bufnr, lines = current_summary_buffer()

    assert.are.equal("nofile", vim.bo[bufnr].buftype)
    assert.are.equal("wipe", vim.bo[bufnr].bufhidden)
    assert.is_false(vim.bo[bufnr].swapfile)
    assert.is_false(vim.bo[bufnr].buflisted)
    assert.are.equal("code-time-tracker-summary", vim.bo[bufnr].filetype)
    assert.is_false(vim.bo[bufnr].modifiable)
    assert.are.equal(" Code Time Tracker Statistics ", vim.wo.winbar)

    local content = table.concat(lines, "\n")
    assert.is_nil(content:find("Code Time Tracker Statistics", 1, true))
    for _, section in ipairs {
      "Summary",
      "Today",
      "Daily Avg",
      "This Week",
      "This Month",
      "This Year",
      "Total",
      "Yearly Coding Activity",
      "Languages",
      "Projects",
      "Sync",
    } do
      assert.truthy(content:find(section, 1, true), "missing section label: " .. section)
    end
    assert.truthy(content:find("30m 0s", 1, true))
    assert.truthy(
      content:find("Total Active Days: 1 · Max Streak: 1 day · Current Streak: 1 day", 1, true)
    )
    assert.truthy(content:find("Last 14 days (max 30m 0s):  ", 1, true))
    assert.truthy(content:find("Sync is disabled.", 1, true))
  end)

  it("shouldListTopLanguagesAndProjects when sessions exist", function()
    insert_row(db, {
      session_uuid = "row-1",
      project_name = "alpha",
      language = "Lua",
      start_time = os.date("%Y-%m-%dT%H:%M:%S", os.time() - 3600),
      end_time = os.date "%Y-%m-%dT%H:%M:%S",
    })
    insert_row(db, {
      session_uuid = "row-2",
      project_name = "beta",
      language = "Python",
      start_time = os.date("%Y-%m-%dT%H:%M:%S", os.time() - 7200),
      end_time = os.date("%Y-%m-%dT%H:%M:%S", os.time() - 3600),
    })

    local result = commands.open_summary()
    assert.is_true(result.ok)
    local _, lines = current_summary_buffer()
    local content = table.concat(lines, "\n")
    assert.truthy(content:find("Lua", 1, true))
    assert.truthy(content:find("Python", 1, true))
    assert.truthy(content:find("alpha", 1, true))
    assert.truthy(content:find("beta", 1, true))
    assert.truthy(content:find("50%", 1, true))
    assert.truthy(content:find("1h 0m 0s", 1, true))
    assert.truthy(content:find("█", 1, true))
    assert.truthy(content:find("░", 1, true))
    assert.truthy(content:find("·", 1, true))
    assert.truthy(content:find("Sync is disabled.", 1, true))
  end)

  it("shouldHighlightSectionsBarsAndSparkline when the summary opens", function()
    insert_row(db, {
      session_uuid = "row-1",
      project_name = "alpha",
      language = "Lua",
      start_time = os.date("%Y-%m-%dT%H:%M:%S", os.time() - 3600),
      end_time = os.date "%Y-%m-%dT%H:%M:%S",
    })
    insert_row(db, {
      session_uuid = "row-2",
      project_name = "beta",
      language = "Python",
      start_time = os.date("%Y-%m-%dT%H:%M:%S", os.time() - 7200),
      end_time = os.date("%Y-%m-%dT%H:%M:%S", os.time() - 3600),
    })
    local result = commands.open_summary()
    assert.is_true(result.ok)
    local bufnr = vim.api.nvim_get_current_buf()
    local counts = {}
    for _, mark in ipairs(vim.api.nvim_buf_get_extmarks(bufnr, -1, 0, -1, { details = true })) do
      local details = mark[4]
      local hl = details.hl_group or details.line_hl_group
      counts[hl] = (counts[hl] or 0) + 1
    end
    assert.is_true((counts.CodeTimeTrackerTitle or 0) >= 5)
    assert.is_true((counts.CodeTimeTrackerLabel or 0) >= 1)
    assert.is_true((counts.CodeTimeTrackerBar or 0) >= 1)
    assert.is_true((counts.CodeTimeTrackerBarEmpty or 0) >= 1)
    assert.is_true((counts.CodeTimeTrackerSparkline or 0) >= 1)
  end)

  it("shouldFitTheWindow when the window is narrow and a duration is long", function()
    local previous = vim.o.columns
    vim.o.columns = 60
    insert_row(db, {
      session_uuid = "row-long",
      project_name = "very-long-project-name-here",
      language = "Lua",
      start_time = os.date("%Y-%m-%dT%H:%M:%S", os.time() - 40000),
      end_time = os.date "%Y-%m-%dT%H:%M:%S",
    })
    local ok, err = pcall(function()
      local result = commands.open_summary()
      assert.is_true(result.ok)
      local _, lines = current_summary_buffer()
      for _, line in ipairs(lines) do
        assert.is_true(vim.fn.strdisplaywidth(line) <= 60, "line too wide: " .. line)
      end
      local content = table.concat(lines, "\n")
      assert.truthy(content:find("11h 6m 40s", 1, true))
      assert.truthy(content:find("Current Streak:", 1, true))
      assert.truthy(content:find("Max Streak:", 1, true))
    end)
    vim.o.columns = previous
    close_summary()
    if not ok then
      error(err)
    end
  end)

  it("shouldHighlightTheBarAtTheRightByte when a name has multibyte characters", function()
    insert_row(db, {
      session_uuid = "row-cjk",
      project_name = "中文项目",
      language = "Lua",
      start_time = os.date("%Y-%m-%dT%H:%M:%S", os.time() - 3600),
      end_time = os.date "%Y-%m-%dT%H:%M:%S",
    })
    local result = commands.open_summary()
    assert.is_true(result.ok)
    local bufnr, lines = current_summary_buffer()
    local bar_row, bar_col
    for index, line in ipairs(lines) do
      if line:find("中文项目", 1, true) then
        bar_row = index - 1
        bar_col = (line:find("█", 1, true) or line:find("░", 1, true)) - 1
        break
      end
    end
    assert.is_truthy(bar_row, "project row not found")
    local found = false
    for _, mark in ipairs(vim.api.nvim_buf_get_extmarks(bufnr, -1, 0, -1, { details = true })) do
      if mark[2] == bar_row and mark[3] == bar_col then
        assert.are.equal("CodeTimeTrackerBar", mark[4].hl_group)
        found = true
      end
    end
    assert.is_true(found, "bar highlight does not start at the bar")
  end)

  it("shouldShowEverySummaryLine when the window is tall enough", function()
    local previous_lines = vim.o.lines
    vim.o.lines = 60
    insert_row(db, {
      session_uuid = "row-h",
      project_name = "alpha",
      language = "Lua",
      start_time = os.date("%Y-%m-%dT%H:%M:%S", os.time() - 3600),
      end_time = os.date "%Y-%m-%dT%H:%M:%S",
    })
    local ok, err = pcall(function()
      local result = commands.open_summary()
      assert.is_true(result.ok)
      local _, lines = current_summary_buffer()
      assert.are.equal(1, vim.fn.line "w0")
      assert.is_true(vim.fn.line "w$" >= #lines, "last summary line is off-screen")
    end)
    vim.o.lines = previous_lines
    close_summary()
    if not ok then
      error(err)
    end
  end)

  it("shouldRenderEmptyState when no sessions exist", function()
    vim.cmd "CodeTimeTracker"
    local _, lines = current_summary_buffer()
    local content = table.concat(lines, "\n")

    assert.truthy(content:find("No coding activity recorded yet", 1, true))
    assert.truthy(
      content:find(
        "Edit files in Neovim to start tracking. Statistics appear here after the first tracked session.",
        1,
        true
      )
    )
    assert.truthy(content:find("Sync is disabled.", 1, true))
    assert.is_nil(content:find("No sessions recorded yet.", 1, true))
  end)

  it("shouldRenderActionableHint when the database is unavailable", function()
    tracker.setup { database_path = fixture.directory() .. "/missing.db" }
    vim.cmd "CodeTimeTracker"
    local _, lines = current_summary_buffer()
    local content = table.concat(lines, "\n")

    assert.truthy(content:find("Statistics unavailable", 1, true))
    assert.truthy(content:find("The shared database is not available.", 1, true))
    assert.truthy(content:find("JetBrains", 1, true))
  end)

  it("shouldRenderBusyMessage when the database is locked", function()
    tracker.setup { database_path = path, busy_timeout_ms = 10 }
    local other = storage.open { path = path, busy_timeout_ms = 10 }
    assert.is_true(other.ok, other.err)
    local locked = connection.execute(other.db, "BEGIN EXCLUSIVE")
    assert.is_true(locked.ok, locked.err)

    local ok, result = pcall(commands.open_summary)
    connection.execute(other.db, "ROLLBACK")
    storage.close(other.db)

    assert.is_true(ok)
    assert.is_true(result.ok)
    local _, lines = current_summary_buffer()
    local content = table.concat(lines, "\n")
    assert.truthy(content:find("Statistics unavailable", 1, true))
    assert.truthy(content:find("The shared database is busy; try again.", 1, true))
  end)

  it("shouldReportSyncDisabled when sync is not configured", function()
    local calls = 0
    sync.sync_once = function()
      calls = calls + 1
      return { ok = true, pulled = 0, pushed = 0 }
    end

    local result = capture_notify(function()
      local outcome = commands.run_sync()
      assert.is_false(outcome.ok)
    end)

    assert.are.equal(0, calls)
    assert.truthy(result:find("Sync is disabled.", 1, true))
  end)

  it("shouldRenderPluginState when the status command runs", function()
    local result = commands.status()
    local text = type(result) == "string" and result or table.concat(result, "\n")

    assert.truthy(text:find(require("code_time_tracker.version").version, 1, true))
    assert.truthy(text:find("Tracking:", 1, true))
    assert.truthy(text:find("Database:", 1, true))
    assert.truthy(text:find("Sync:", 1, true))
  end)

  it("shouldRegisterCommands when the plugin file is sourced", function()
    pcall(vim.api.nvim_del_user_command, "CodeTimeTracker")
    assert.are.equal(0, vim.fn.exists ":CodeTimeTracker")

    vim.cmd "runtime! plugin/code_time_tracker.lua"

    assert.are.equal(2, vim.fn.exists ":CodeTimeTracker")
    local completions = vim.fn.getcompletion("CodeTimeTracker ", "cmdline")
    table.sort(completions)
    assert.are.same({ "scope", "status", "sync" }, completions)
  end)

  it("shouldCompleteScopeNames when completing the scope subcommand", function()
    vim.cmd "runtime! plugin/code_time_tracker.lua"
    local completions = vim.fn.getcompletion("CodeTimeTracker scope ", "cmdline")
    assert.are.same({ "today", "week", "month", "year", "total" }, completions)
    assert.are.same({ "scope" }, vim.fn.getcompletion("CodeTimeTracker scope", "cmdline"))
    assert.are.same({ "week" }, vim.fn.getcompletion("CodeTimeTracker scope w", "cmdline"))
    assert.are.same({}, vim.fn.getcompletion("CodeTimeTracker scope week ", "cmdline"))
  end)

  it("shouldSetTheScope when the scope subcommand names one", function()
    tracker.setup { database_path = path, statusline = { scope = "today" } }
    local output = capture_notify(function()
      local result = commands.set_scope "week"
      assert.is_true(result.ok)
    end)
    assert.are.equal("week", tracker.config.statusline.scope)
    assert.truthy(output:find("This Week", 1, true))
  end)

  it("shouldCycleTheScope when the scope subcommand has no argument", function()
    tracker.setup { database_path = path, statusline = { scope = "today" } }
    assert.is_true(commands.set_scope().ok)
    assert.are.equal("week", tracker.config.statusline.scope)

    assert.is_true(commands.set_scope("total").ok)
    assert.is_true(commands.set_scope().ok)
    assert.are.equal("today", tracker.config.statusline.scope)
  end)

  it("shouldRejectAnUnknownScope without changing the current one", function()
    tracker.setup { database_path = path, statusline = { scope = "month" } }
    local output = capture_notify(function()
      local result = commands.set_scope "fortnight"
      assert.is_false(result.ok)
    end)
    assert.are.equal("month", tracker.config.statusline.scope)
    assert.truthy(output:find("Unknown statusline scope", 1, true))
  end)

  it("shouldRefreshTheStatusline when the scope changes", function()
    local statusline = require "code_time_tracker.ui.statusline"
    local original_refresh = statusline.refresh
    local calls = 0
    statusline.refresh = function()
      calls = calls + 1
      return { ok = true, text = "" }
    end
    local ok, err = pcall(function()
      commands.set_scope "year"
      assert.truthy(calls >= 1)
    end)
    statusline.refresh = original_refresh
    if not ok then
      error(err)
    end
  end)

  it("shouldKeepTheOpenSession when the scope changes", function()
    local tracking = require "code_time_tracker.tracking"
    vim.api.nvim_exec_autocmds("VimEnter", {})
    local buf = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_buf_set_name(buf, fixture.directory() .. "/scope-switch.lua")
    vim.bo[buf].filetype = "lua"
    vim.api.nvim_set_current_buf(buf)
    assert.is_true(tracking.start().ok)
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    assert.is_not_nil(tracking.current())

    local ok, err = pcall(function()
      commands.set_scope "week"
      assert.is_not_nil(tracking.current())
    end)
    tracking.stop()
    vim.api.nvim_buf_delete(buf, { force = true })
    if not ok then
      error(err)
    end
  end)

  it("shouldKeepTheFixedBaseline when the scope changes while a session is open", function()
    local tracking = require "code_time_tracker.tracking"
    local statusline = require "code_time_tracker.ui.statusline"
    vim.api.nvim_exec_autocmds("VimEnter", {})
    local buf = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_buf_set_name(buf, fixture.directory() .. "/scope-baseline.lua")
    vim.bo[buf].filetype = "lua"
    vim.api.nvim_set_current_buf(buf)
    assert.is_true(tracking.start().ok)
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    assert.is_not_nil(tracking.current())

    local original_refresh = statusline.refresh
    local calls = 0
    statusline.refresh = function()
      calls = calls + 1
      return { ok = true, text = "" }
    end
    local ok, err = pcall(function()
      capture_notify(function()
        commands.set_scope "week"
      end)
      assert.are.equal(0, calls)
      assert.are.equal("week", tracker.config.statusline.scope)
      assert.is_not_nil(tracking.current())
    end)
    statusline.refresh = original_refresh
    tracking.stop()
    vim.api.nvim_buf_delete(buf, { force = true })
    if not ok then
      error(err)
    end
  end)

  it("shouldCycleTheScope through the Plug mapping", function()
    vim.cmd "runtime! plugin/code_time_tracker.lua"
    tracker.setup { database_path = path, statusline = { enabled = true, scope = "today" } }
    local mapping = vim.fn.maparg(commands.CYCLE_SCOPE_MAPPING, "n")
    assert.is_true(type(mapping) == "string" and mapping ~= "")

    local ok, err = pcall(function()
      capture_notify(function()
        local keys = vim.api.nvim_replace_termcodes(commands.CYCLE_SCOPE_MAPPING, true, true, true)
        vim.api.nvim_feedkeys(keys, "x", false)
      end)
      assert.are.equal("week", tracker.config.statusline.scope)

      commands.setup()
      assert.are.equal(mapping, vim.fn.maparg(commands.CYCLE_SCOPE_MAPPING, "n"))
    end)
    tracker.setup { database_path = path, statusline = { enabled = true, scope = "today" } }
    if not ok then
      error(err)
    end
  end)

  it("shouldExposeSummaryBufferState when reopening after closing", function()
    insert_row(db)
    commands.open_summary()
    local _, first = current_summary_buffer()
    local first_content = table.concat(first, "\n")
    close_summary()
    commands.open_summary()
    local _, second = current_summary_buffer()
    local second_content = table.concat(second, "\n")

    assert.are.equal(first_content, second_content)
  end)

  it("shouldRefreshTheStatusline when sync succeeds", function()
    local statusline = require "code_time_tracker.ui.statusline"
    local original_refresh = statusline.refresh
    local calls = 0
    statusline.refresh = function()
      calls = calls + 1
      return { ok = true, text = "" }
    end
    sync.enabled = function()
      return true
    end
    sync.sync_once = function()
      return { ok = true, pulled = 2, pushed = 3 }
    end

    local ok, err = pcall(function()
      local output = capture_notify(function()
        local outcome = commands.run_sync()
        assert.is_true(outcome.ok)
      end)
      assert.truthy(calls >= 1)
      assert.truthy(output:find("pulled 2", 1, true))
    end)
    statusline.refresh = original_refresh
    if not ok then
      error(err)
    end
  end)
end)
