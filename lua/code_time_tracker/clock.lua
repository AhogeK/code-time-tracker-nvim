--- The single time source for the plugin.
---
--- Two clocks are used and never mixed: `now_ms()` is the monotonic clock that
--- drives the idle maths, and the wall-clock helpers (`now_epoch()`,
--- `now_timestamp()`) produce the naive local timestamps stored in the shared
--- database. Everything that reads a clock goes through this module, so tests
--- can replace the host clock with `clock.set`.
local M = {}

---@class CodeTimeTrackerClock
---@field now_ms? fun(): integer Monotonic milliseconds.
---@field now_epoch? fun(): integer Wall-clock seconds.
---@field now_timestamp? fun(): string Local `"YYYY-MM-DDTHH:MM:SS"`.

---@type CodeTimeTrackerClock?
local override = nil

--- Replace the host clock for tests; pass nil to restore it.
---@param replacement? CodeTimeTrackerClock
function M.set(replacement)
  override = replacement
end

--- Monotonic milliseconds (only for elapsed/idle maths).
---@return integer
function M.now_ms()
  if override and override.now_ms then
    return override.now_ms()
  end
  return vim.uv.now()
end

--- Wall-clock seconds since the epoch.
---@return integer
function M.now_epoch()
  if override and override.now_epoch then
    return override.now_epoch()
  end
  return os.time()
end

--- The current local wall-clock timestamp, `"YYYY-MM-DDTHH:MM:SS"`.
---@return string
function M.now_timestamp()
  if override and override.now_timestamp then
    return override.now_timestamp()
  end
  return os.date "%Y-%m-%dT%H:%M:%S"
end

--- Format an epoch second as a local `"YYYY-MM-DDTHH:MM:SS"` timestamp.
---@param epoch_s integer
---@return string
function M.format_timestamp(epoch_s)
  return os.date("%Y-%m-%dT%H:%M:%S", epoch_s)
end

return M
