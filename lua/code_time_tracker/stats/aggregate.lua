--- Interval math for the local statistics layer.
local period = require "code_time_tracker.stats.period"

local M = {}

local SECONDS_PER_DAY = 86400

---@class CttInterval
---@field start integer
---@field end integer

--- Merge overlapping and touching intervals, sorted by start.
--- Never mutates its input.
---@param intervals CttInterval[]
---@return CttInterval[]
function M.merge(intervals)
  local sorted = {}
  for index, interval in ipairs(intervals) do
    sorted[index] = { start = interval.start, ["end"] = interval["end"] }
  end
  table.sort(sorted, function(left, right)
    if left.start ~= right.start then
      return left.start < right.start
    end
    return left["end"] < right["end"]
  end)

  local merged = {}
  for _, interval in ipairs(sorted) do
    local last = merged[#merged]
    if last and interval.start <= last["end"] then
      if interval["end"] > last["end"] then
        last["end"] = interval["end"]
      end
    else
      merged[#merged + 1] = interval
    end
  end
  return merged
end

--- Split an interval at local midnight boundaries.
---@param interval CttInterval
---@return CttInterval[]
function M.split_by_day(interval)
  local pieces = {}
  local cursor = interval.start
  while cursor < interval["end"] do
    local next_midnight = period.start_of(cursor, "day") + SECONDS_PER_DAY
    local piece_end = math.min(interval["end"], next_midnight)
    pieces[#pieces + 1] = { start = cursor, ["end"] = piece_end }
    cursor = piece_end
  end
  return pieces
end

--- The total duration of a list of intervals (no merging).
---@param intervals CttInterval[]
---@return integer seconds
function M.total(intervals)
  local seconds = 0
  for _, interval in ipairs(intervals) do
    seconds = seconds + (interval["end"] - interval.start)
  end
  return seconds
end

return M
