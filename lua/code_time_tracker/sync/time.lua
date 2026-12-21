--- Convert between the family's local wall-clock timestamps and UTC Instants.
---
--- The stored value is a local wall-clock time with no offset; the wire value
--- is an Instant (UTC, `Z` suffix). Only the wire boundary converts — the
--- statistics side keeps wall-clock semantics.
local clock = require "code_time_tracker.clock"

local M = {}

--- Days since 1970-01-01 for a proleptic Gregorian date (Howard Hinnant).
---@param y integer
---@param m integer
---@param d integer
---@return integer
local function days_from_civil(y, m, d)
  if m <= 2 then
    y = y - 1
  end
  local era = math.floor(y / 400)
  local yoe = y - era * 400
  local mp = m + (m > 2 and -3 or 9)
  local doy = math.floor((153 * mp + 2) / 5) + d - 1
  local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
  return era * 146097 + doe - 719468
end

--- Inverse of `days_from_civil`.
---@param z integer
---@return integer y
---@return integer m
---@return integer d
local function civil_from_days(z)
  z = z + 719468
  local era = math.floor(z / 146097)
  local doe = z - era * 146097
  local yoe = math.floor(
    (doe - math.floor(doe / 1460) + math.floor(doe / 36524) - math.floor(doe / 146096)) / 365
  )
  local y = yoe + era * 400
  local doy = doe - (365 * yoe + math.floor(yoe / 4) - math.floor(yoe / 100))
  local mp = math.floor((5 * doy + 2) / 153)
  local d = doy - math.floor((153 * mp + 2) / 5) + 1
  local m = mp + (mp < 10 and 3 or -9)
  if m <= 2 then
    y = y + 1
  end
  return y, m, d
end

--- Validate a calendar date and return its days since the epoch, or nil.
---@param y integer
---@param m integer
---@param d integer
---@return integer?
local function valid_days(y, m, d)
  if m < 1 or m > 12 or d < 1 or d > 31 or y < 1 then
    return nil
  end
  local days = days_from_civil(y, m, d)
  local cy, cm, cd = civil_from_days(days)
  if cy ~= y or cm ~= m or cd ~= d then
    return nil
  end
  return days
end

--- The UTC offset in seconds at an epoch, from the C time-zone database.
---@param epoch integer
---@return integer
local function default_offset_at(epoch)
  local zone = os.date("%z", epoch)
  if not zone or #zone ~= 5 then
    return 0
  end
  local sign = zone:sub(1, 1) == "-" and -1 or 1
  local hours = tonumber(zone:sub(2, 3)) or 0
  local minutes = tonumber(zone:sub(4, 5)) or 0
  return sign * (hours * 3600 + minutes * 60)
end

--- Parse a stored local timestamp into local-as-UTC epoch seconds.
---
--- Accepts the family's `ISO_LOCAL_DATE_TIME` forms:
--- `YYYY-MM-DDTHH:MM:SS`, `YYYY-MM-DDTHH:MM:SS.ffffff` (fractional seconds
--- are truncated to the second) and `YYYY-MM-DDTHH:MM` (seconds omitted when
--- zero), matching `stats/period.lua`.
---@param value string
---@return integer?
local function parse_local(value)
  if type(value) ~= "string" then
    return nil
  end
  local date_part, time_part = value:match "^(%d%d%d%d%-%d%d%-%d%d)T(.*)$"
  if not date_part then
    return nil
  end
  local y, m, d = date_part:match "^(%d%d%d%d)%-(%d%d)%-(%d%d)$"
  if not y then
    return nil
  end
  local hh, mm, ss
  if time_part:match "^%d%d:%d%d$" then
    hh, mm = time_part:match "^(%d%d):(%d%d)$"
    ss = "0"
  elseif time_part:match "^%d%d:%d%d:%d%d$" then
    hh, mm, ss = time_part:match "^(%d%d):(%d%d):(%d%d)$"
  elseif time_part:match "^%d%d:%d%d:%d%d%.%d+$" then
    hh, mm, ss = time_part:match "^(%d%d):(%d%d):(%d%d)%.%d+$"
  else
    return nil
  end
  y, m, d, hh, mm, ss =
    tonumber(y), tonumber(m), tonumber(d), tonumber(hh), tonumber(mm), tonumber(ss)
  if hh > 23 or mm > 59 or ss > 59 then
    return nil
  end
  local days = valid_days(y, m, d)
  if not days then
    return nil
  end
  return days * 86400 + hh * 3600 + mm * 60 + ss
end

--- Parse an ISO-8601 Instant (`Z` or `±HH:MM`) into a UTC epoch.
---@param value string
---@return integer?
local function parse_instant(value)
  if type(value) ~= "string" then
    return nil
  end
  local y, m, d, hh, mm, ss, frac, zone =
    value:match "^(%d%d%d%d)%-(%d%d)%-(%d%d)T(%d%d):(%d%d):(%d%d)(%.?%d*)(.*)$"
  if not y then
    return nil
  end
  y, m, d, hh, mm, ss =
    tonumber(y), tonumber(m), tonumber(d), tonumber(hh), tonumber(mm), tonumber(ss)
  if hh > 23 or mm > 59 or ss > 59 then
    return nil
  end
  if frac ~= nil and frac ~= "" and not frac:match "^%.%d+$" then
    return nil
  end
  if zone ~= "Z" and not zone:match "^[+-]%d%d:%d%d$" then
    return nil
  end
  local days = valid_days(y, m, d)
  if not days then
    return nil
  end
  local offset = 0
  if zone ~= "Z" then
    local sign = zone:sub(1, 1) == "-" and -1 or 1
    local zh = tonumber(zone:sub(2, 3))
    local zm = tonumber(zone:sub(5, 6))
    if zh > 23 or zm > 59 then
      return nil
    end
    offset = sign * (zh * 3600 + zm * 60)
  end
  return days * 86400 + hh * 3600 + mm * 60 + ss - offset
end

--- The local wall-clock timestamp as UTC epoch seconds.
---@param value string
---@return integer?
function M.local_to_epoch(value)
  return parse_local(value)
end

--- Convert a local wall-clock timestamp to a UTC Instant string.
---@param value string
---@param offset_at? fun(epoch: integer): integer Injected zone offset (tests).
---@return string?
function M.local_to_instant(value, offset_at)
  local local_as_utc = parse_local(value)
  if not local_as_utc then
    return nil
  end
  local zone_offset = offset_at or default_offset_at
  local guess = local_as_utc - zone_offset(clock.now_epoch())
  local epoch = local_as_utc - zone_offset(guess)
  return os.date("!%Y-%m-%dT%H:%M:%SZ", epoch)
end

--- Convert an Instant string to the local wall-clock timestamp.
---@param value string
---@return string?
function M.instant_to_local(value)
  local epoch = parse_instant(value)
  if not epoch then
    return nil
  end
  return clock.format_timestamp(epoch)
end

--- Convert an Instant string to a UTC epoch (seconds), for comparison.
---@param value string
---@return integer?
function M.instant_to_epoch(value)
  return parse_instant(value)
end

return M
