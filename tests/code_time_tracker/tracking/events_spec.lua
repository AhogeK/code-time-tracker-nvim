-- Activity source tests: autocmd wiring, clock and listener teardown.

local events = require "code_time_tracker.tracking.events"

--- Run a test body with a controllable monotonic clock.
---@param initial_ms integer
---@param fn fun(clock: { now: integer })
local function with_clock(initial_ms, fn)
  local original_now = vim.uv.now
  local clock = { now = initial_ms }
  vim.uv.now = function()
    return clock.now
  end
  local ok, err = pcall(fn, clock)
  vim.uv.now = original_now
  if not ok then
    error(err, 0)
  end
end

local activity_cases = {
  { event = "CursorMoved", kind = "cursor" },
  { event = "CursorMovedI", kind = "cursor" },
  { event = "TextChanged", kind = "text" },
  { event = "TextChangedI", kind = "text" },
  { event = "TextChangedP", kind = "text" },
  { event = "InsertLeave", kind = "insert_leave" },
  { event = "BufEnter", kind = "buf_enter" },
  { event = "WinEnter", kind = "win_enter" },
  { event = "WinScrolled", kind = "scroll" },
  { event = "BufWritePost", kind = "save" },
}

describe("code_time_tracker.tracking.events", function()
  before_each(function()
    -- The specs run inside `-c`, before Neovim enters its main loop.
    vim.api.nvim_exec_autocmds("VimEnter", {})
  end)

  after_each(function()
    events.stop()
  end)

  it("shouldIgnore activity until VimEnter when the editor is still starting", function()
    local saved = package.loaded["code_time_tracker.tracking.events"]
    package.loaded["code_time_tracker.tracking.events"] = nil
    local fresh = require "code_time_tracker.tracking.events"
    package.loaded["code_time_tracker.tracking.events"] = saved

    local received = {}
    fresh.start(function(activity)
      table.insert(received, activity)
    end)

    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    assert.are.equal(0, #received)

    vim.api.nvim_exec_autocmds("VimEnter", {})
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    assert.are.equal(1, #received)
    fresh.stop()
  end)

  for _, case in ipairs(activity_cases) do
    local event_name = case.event
    local kind = case.kind
    it("should report " .. kind .. " activity when " .. event_name .. " fires", function()
      with_clock(1000, function(clock)
        local received = {}
        events.start(function(activity)
          table.insert(received, activity)
        end)

        clock.now = 2000
        vim.api.nvim_exec_autocmds(event_name, { pattern = "*" })

        assert.are.equal(1, #received)
        assert.are.equal(kind, received[1].kind)
        assert.are.equal(2000, received[1].at_ms)
      end)
    end)
  end

  it("should tell a resize apart from a real scroll when WinScrolled fires", function()
    -- Resize: the window size changes; the viewport may also shift to keep the
    -- cursor visible (topline != 0), so the size delta is the signal.
    assert.is_true(events.is_resize_scroll {
      ["1000"] = { topline = 0, topfill = 0, leftcol = 0, skipcol = 0, height = -28, width = -30 },
      all = { topline = 0, topfill = 0, leftcol = 0, skipcol = 0, height = 28, width = 30 },
    })
    assert.is_true(events.is_resize_scroll {
      ["1000"] = { topline = 28, topfill = 0, leftcol = 0, skipcol = 0, height = -28, width = -30 },
    })
    -- A horizontal resize changes only the width.
    assert.is_true(events.is_resize_scroll {
      ["1000"] = { topline = 0, topfill = 0, leftcol = 0, skipcol = 0, height = 0, width = -20 },
    })

    -- Real scroll: only the viewport moves, the size stays the same.
    assert.is_false(events.is_resize_scroll {
      ["1000"] = { topline = 19, topfill = 0, leftcol = 0, skipcol = 0, height = 0, width = 0 },
      all = { topline = 19, topfill = 0, leftcol = 0, skipcol = 0, height = 0, width = 0 },
    })
    assert.is_false(events.is_resize_scroll {
      ["1000"] = { topline = 0, topfill = 0, leftcol = 5, skipcol = 0, height = 0, width = 0 },
    })
    assert.is_false(events.is_resize_scroll {})
  end)

  it("should not report activity and should stop the listener when VimLeavePre fires", function()
    local received = {}
    local group_id = events.start(function(activity)
      table.insert(received, activity)
    end)

    vim.api.nvim_exec_autocmds("VimLeavePre", { pattern = "*" })
    assert.are.equal(0, #received)

    vim.api.nvim_exec_autocmds("CursorMoved", { pattern = "*" })
    assert.are.equal(0, #received)

    local ok = pcall(vim.api.nvim_get_autocmds, { group = group_id })
    assert.is_false(ok)
  end)

  local focus_events = { "FocusLost", "FocusGained" }
  for _, event_name in ipairs(focus_events) do
    local focus_event = event_name
    it("should not report activity when " .. focus_event .. " fires", function()
      local received = {}
      events.start(function(activity)
        table.insert(received, activity)
      end)

      vim.api.nvim_exec_autocmds(focus_event, { pattern = "*" })

      assert.are.equal(0, #received)
    end)
  end

  it("should produce no callbacks after M.stop", function()
    local received = {}
    events.start(function(activity)
      table.insert(received, activity)
    end)
    events.stop()

    for _, case in ipairs(activity_cases) do
      vim.api.nvim_exec_autocmds(case.event, { pattern = "*" })
    end

    assert.are.equal(0, #received)
  end)

  it("should allow M.stop to be called twice", function()
    events.start(function() end)
    events.stop()
    assert.has_no.errors(function()
      events.stop()
    end)

    local received = {}
    events.start(function(activity)
      table.insert(received, activity)
    end)
    vim.api.nvim_exec_autocmds("CursorMoved", { pattern = "*" })

    assert.are.equal(1, #received)
  end)

  it("should replace the previous listener when M.start is called twice", function()
    local first_calls = 0
    local second_calls = 0
    events.start(function()
      first_calls = first_calls + 1
    end)
    events.start(function()
      second_calls = second_calls + 1
    end)

    vim.api.nvim_exec_autocmds("CursorMoved", { pattern = "*" })

    assert.are.equal(0, first_calls)
    assert.are.equal(1, second_calls)
  end)

  it("should leave no autocmds for the group after M.stop", function()
    local group_id = events.start(function() end)

    events.stop()

    local ok = pcall(vim.api.nvim_get_autocmds, { group = group_id })
    assert.is_false(ok)
  end)
end)
