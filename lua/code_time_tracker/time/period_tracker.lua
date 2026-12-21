--- The period boundary tracker (the JetBrains `PeriodManager` equivalent).
---
--- Each of the four display periods keeps a snapshot of its current window
--- start on the naive local wall-clock axis. Comparing against a fresh start
--- detects a rollover (midnight, ISO Monday, the 1st of the month, January 1)
--- without listening to any event; the caller checks from its own timer.
local clock = require "code_time_tracker.clock"
local period = require "code_time_tracker.stats.period"

local M = {}

local PERIOD_NAMES = { "today", "week", "month", "year" }
local PERIOD_KINDS = {
  today = "day",
  week = "week",
  month = "month",
  year = "year",
}

--- Fired with the `User` pattern `CodeTimeTrackerPeriodReset` and
--- `data.period` once per rolled-over period.
M.PERIOD_RESET_EVENT = "CodeTimeTrackerPeriodReset"

M.PERIODS = PERIOD_NAMES

---@type table<string, integer>
local starts = {}

---@return integer axis_seconds
local function axis_now()
  return period.parse(clock.now_timestamp())
end

--- Take a fresh snapshot of every period's window start.
function M.reset()
  local now = axis_now()
  for _, name in ipairs(PERIOD_NAMES) do
    starts[name] = period.start_of(now, PERIOD_KINDS[name])
  end
end

--- Fill missing snapshots with the current window starts without touching the
--- existing ones, so a boundary crossed before the first check is still seen.
function M.ensure_initialized()
  local now = axis_now()
  for _, name in ipairs(PERIOD_NAMES) do
    if starts[name] == nil then
      starts[name] = period.start_of(now, PERIOD_KINDS[name])
    end
  end
end

--- Whether `name`'s window start differs from its snapshot. A missing
--- snapshot is initialized (not reported as changed).
---@param name string
---@return boolean changed
function M.is_period_changed(name)
  local kind = PERIOD_KINDS[name]
  if kind == nil then
    return false
  end
  local start = period.start_of(axis_now(), kind)
  if starts[name] == nil then
    starts[name] = start
    return false
  end
  return start ~= starts[name]
end

--- Write the current window start back as `name`'s snapshot.
---@param name string
function M.reset_period(name)
  local kind = PERIOD_KINDS[name]
  if kind == nil then
    return
  end
  starts[name] = period.start_of(axis_now(), kind)
end

--- Broadcast that `name` rolled over (the `PERIOD_RESET_TOPIC` equivalent).
---@param name string
function M.fire_reset(name)
  vim.api.nvim_exec_autocmds("User", { pattern = M.PERIOD_RESET_EVENT, data = { period = name } })
end

return M
