-- Period boundary tracker specs: snapshot comparison on an injected clock.

local clock = require "code_time_tracker.clock"
local tracker = require "code_time_tracker.time.period_tracker"

describe("code_time_tracker.time.period_tracker", function()
  local now = "2026-12-21T12:00:00"

  before_each(function()
    now = "2026-12-21T12:00:00"
    clock.set {
      now_timestamp = function()
        return now
      end,
    }
    tracker.reset()
  end)

  after_each(function()
    clock.set(nil)
  end)

  it("shouldReport today when midnight is crossed", function()
    now = "2026-12-21T23:59:59"
    tracker.reset()
    assert.is_false(tracker.is_period_changed "today")

    now = "2026-12-22T00:00:00"
    assert.is_true(tracker.is_period_changed "today")
    assert.is_false(tracker.is_period_changed "week")
    assert.is_false(tracker.is_period_changed "month")
    assert.is_false(tracker.is_period_changed "year")
  end)

  it("shouldReport week when the ISO Monday is crossed", function()
    now = "2026-12-27T23:59:59"
    tracker.reset()

    now = "2026-12-28T00:00:00"
    assert.is_true(tracker.is_period_changed "week")
    assert.is_true(tracker.is_period_changed "today")
    assert.is_false(tracker.is_period_changed "month")
    assert.is_false(tracker.is_period_changed "year")
  end)

  it("shouldReport month and year when the new year starts", function()
    now = "2026-12-31T23:59:59"
    tracker.reset()

    now = "2027-01-01T00:00:00"
    assert.is_true(tracker.is_period_changed "today")
    assert.is_true(tracker.is_period_changed "month")
    assert.is_true(tracker.is_period_changed "year")
    assert.is_false(tracker.is_period_changed "week")
  end)

  it("shouldNotReport a change when no boundary is crossed", function()
    now = "2026-12-22T12:00:00"
    tracker.reset()
    now = "2026-12-22T23:59:59"
    assert.is_false(tracker.is_period_changed "today")
    assert.is_false(tracker.is_period_changed "week")
  end)

  it("shouldBroadcast a reset event when fire_reset is called", function()
    local events = {}
    local group = vim.api.nvim_create_augroup("CttSpecPeriodTrackerReset", { clear = true })
    vim.api.nvim_create_autocmd("User", {
      group = group,
      pattern = tracker.PERIOD_RESET_EVENT,
      callback = function(args)
        events[#events + 1] = args.data and args.data.period or "?"
      end,
    })
    local ok, err = pcall(function()
      tracker.fire_reset "today"
      assert.are.same({ "today" }, events)
    end)
    pcall(vim.api.nvim_del_augroup_by_id, group)
    if not ok then
      error(err, 0)
    end
  end)

  it("shouldKeep existing snapshots when ensure_initialized is called", function()
    now = "2026-12-21T23:59:59"
    tracker.reset()
    now = "2026-12-22T00:00:00"

    tracker.ensure_initialized()
    assert.is_true(tracker.is_period_changed "today")
  end)

  it("shouldFill a missing snapshot when ensure_initialized is called", function()
    local saved = package.loaded["code_time_tracker.time.period_tracker"]
    package.loaded["code_time_tracker.time.period_tracker"] = nil
    local fresh = require "code_time_tracker.time.period_tracker"
    package.loaded["code_time_tracker.time.period_tracker"] = saved

    clock.set {
      now_timestamp = function()
        return "2026-12-21T23:59:59"
      end,
    }
    fresh.ensure_initialized()
    clock.set {
      now_timestamp = function()
        return "2026-12-22T00:00:00"
      end,
    }
    assert.is_true(fresh.is_period_changed "today")
  end)

  it("shouldReset only the named period when reset_period is called", function()
    now = "2026-12-31T23:59:59"
    tracker.reset()
    now = "2027-01-01T00:00:00"
    assert.is_true(tracker.is_period_changed "today")
    assert.is_true(tracker.is_period_changed "month")
    assert.is_true(tracker.is_period_changed "year")

    tracker.reset_period "year"
    assert.is_false(tracker.is_period_changed "year")
    assert.is_true(tracker.is_period_changed "today")
    assert.is_true(tracker.is_period_changed "month")
  end)
end)
