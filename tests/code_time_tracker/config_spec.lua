-- Smoke test for the configuration merge; the feature modules get their own
-- specs as the stages land.

--- The untouched default values, captured before any setup() call.
---@return table
local function defaults_snapshot()
  local defaults = require "code_time_tracker.config"
  return {
    idle_threshold_ms = 60 * 1000,
    idle_check_interval_ms = 5 * 1000,
    tracking = { enabled = false },
    server_url = "",
    api_key = "",
    statusline = { enabled = true, scope = "today" },
    log_level = "info",
    database_path = defaults.database_path,
    busy_timeout_ms = 1000,
    sync_interval_minutes = 5,
  }
end

describe("code_time_tracker.setup", function()
  it("returns the defaults when no options are given", function()
    local tracker = require "code_time_tracker"
    local config = tracker.setup()

    assert.are.same(defaults_snapshot(), config)
  end)

  it("merges user options over the defaults", function()
    local tracker = require "code_time_tracker"
    local config = tracker.setup { idle_threshold_ms = 1000, statusline = { scope = "week" } }

    assert.are.equal(1000, config.idle_threshold_ms)
    assert.are.equal("week", config.statusline.scope)
    assert.is_true(config.statusline.enabled)
  end)

  it("keeps the user configuration out of the defaults", function()
    local tracker = require "code_time_tracker"
    tracker.setup { idle_threshold_ms = 1 }

    assert.are.equal(60 * 1000, require("code_time_tracker.config").idle_threshold_ms)
  end)

  it("should default the idle threshold to the family-compatible 60000 ms", function()
    local config = require("code_time_tracker").setup()

    assert.are.equal(60000, config.idle_threshold_ms)
  end)

  it("should default the idle check interval to 5000 ms", function()
    local config = require("code_time_tracker").setup()

    assert.are.equal(5000, config.idle_check_interval_ms)
  end)

  it("should default tracking to disabled", function()
    local config = require("code_time_tracker").setup()

    assert.is_false(config.tracking.enabled)
  end)
end)
