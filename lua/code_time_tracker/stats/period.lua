--- The local wall-clock time axis for statistics.
---
--- Stored timestamps are naive local date-times: the family never stores an
--- offset, so every value here is a timezone-free count of local seconds on a
--- fixed 86400-second day. The civil-date conversions use Howard Hinnant's
--- days-from-civil algorithm, which is exact and needs no library.
local M = {}

local SECONDS_PER_DAY = 86400
local SECONDS_PER_HOUR = 3600
local SECONDS_PER_MINUTE = 60

---@param year integer
---@param month integer
---@param day integer
---@return integer days
local function days_from_civil(year, month, day)
  if month <= 2 then
    year = year - 1
  end
  local era = math.floor(year / 400)
  local year_of_era = year - era * 400
  local month_prime = (month + 9) % 12
  local day_of_year = math.floor((153 * month_prime + 2) / 5) + day - 1
  local day_of_era = year_of_era * 365
    + math.floor(year_of_era / 4)
    - math.floor(year_of_era / 100)
    + day_of_year
  return era * 146097 + day_of_era - 719468
end

---@param days integer
---@return integer year
---@return integer month
---@return integer day
local function civil_from_days(days)
  local shifted = days + 719468
  local era = math.floor(shifted / 146097)
  local day_of_era = shifted - era * 146097
  local year_of_era = math.floor(
    (
      day_of_era
      - math.floor(day_of_era / 1460)
      + math.floor(day_of_era / 36524)
      - math.floor(day_of_era / 146096)
    ) / 365
  )
  local year = year_of_era + era * 400
  local day_of_year = day_of_era
    - (365 * year_of_era + math.floor(year_of_era / 4) - math.floor(year_of_era / 100))
  local month_prime = math.floor((5 * day_of_year + 2) / 153)
  local day = day_of_year - math.floor((153 * month_prime + 2) / 5) + 1
  local month = month_prime < 10 and month_prime + 3 or month_prime - 9
  if month <= 2 then
    year = year + 1
  end
  return year, month, day
end

---@param year integer
---@param month integer
---@param day integer
---@return boolean valid
local function is_valid_date(year, month, day)
  if month < 1 or month > 12 or day < 1 or day > 31 then
    return false
  end
  local round_year, round_month, round_day = civil_from_days(days_from_civil(year, month, day))
  return round_year == year and round_month == month and round_day == day
end

---@param seconds integer
---@return integer days
local function day_number(seconds)
  return math.floor(seconds / SECONDS_PER_DAY)
end

--- Parse a stored timestamp into the local-seconds axis.
---
--- Accepts `YYYY-MM-DDTHH:MM:SS`, `YYYY-MM-DDTHH:MM:SS.ffffff` (fractional
--- seconds are truncated to the second) and `YYYY-MM-DDTHH:MM`.
---@param text string
---@return integer? seconds nil when the text is malformed
function M.parse(text)
  if type(text) ~= "string" then
    return nil
  end
  local date_part, time_part = text:match "^(%d%d%d%d%-%d%d%-%d%d)T(.*)$"
  if not date_part then
    return nil
  end
  local year_text, month_text, day_text = date_part:match "^(%d%d%d%d)%-(%d%d)%-(%d%d)$"
  if not year_text then
    return nil
  end
  local hour_text, minute_text, second_text
  if time_part:match "^%d%d:%d%d$" then
    hour_text, minute_text = time_part:match "^(%d%d):(%d%d)$"
    second_text = "0"
  elseif time_part:match "^%d%d:%d%d:%d%d$" then
    hour_text, minute_text, second_text = time_part:match "^(%d%d):(%d%d):(%d%d)$"
  elseif time_part:match "^%d%d:%d%d:%d%d%.%d+$" then
    hour_text, minute_text, second_text = time_part:match "^(%d%d):(%d%d):(%d%d)%.%d+$"
  else
    return nil
  end
  local year = tonumber(year_text)
  local month = tonumber(month_text)
  local day = tonumber(day_text)
  local hour = tonumber(hour_text)
  local minute = tonumber(minute_text)
  local second = tonumber(second_text)
  if hour > 23 or minute > 59 or second > 59 then
    return nil
  end
  if not is_valid_date(year, month, day) then
    return nil
  end
  return days_from_civil(year, month, day) * SECONDS_PER_DAY
    + hour * SECONDS_PER_HOUR
    + minute * SECONDS_PER_MINUTE
    + second
end

--- Format a value on the local-seconds axis back to a timestamp.
---@param seconds integer
---@return string timestamps `"YYYY-MM-DDTHH:MM:SS"`
function M.format(seconds)
  local days = day_number(seconds)
  local remainder = seconds - days * SECONDS_PER_DAY
  local year, month, day = civil_from_days(days)
  local hour = math.floor(remainder / SECONDS_PER_HOUR)
  local minute = math.floor((remainder % SECONDS_PER_HOUR) / SECONDS_PER_MINUTE)
  local second = remainder % SECONDS_PER_MINUTE
  return string.format("%04d-%02d-%02dT%02d:%02d:%02d", year, month, day, hour, minute, second)
end

--- The start of the period that contains `seconds`.
---@param seconds integer
---@param period "day"|"week"|"month"|"year"
---@return integer start_seconds
function M.start_of(seconds, period)
  local days = day_number(seconds)
  if period == "day" then
    return days * SECONDS_PER_DAY
  end
  if period == "week" then
    return (days - (M.weekday(seconds) - 1)) * SECONDS_PER_DAY
  end
  local year, month = civil_from_days(days)
  if period == "month" then
    return days_from_civil(year, month, 1) * SECONDS_PER_DAY
  end
  if period == "year" then
    return days_from_civil(year, 1, 1) * SECONDS_PER_DAY
  end
  error("unknown period: " .. tostring(period))
end

--- The exclusive end of the period that contains `seconds`.
---@param seconds integer
---@param period "day"|"week"|"month"|"year"
---@return integer end_seconds
function M.period_end(seconds, period)
  if period == "day" then
    return M.start_of(seconds, "day") + SECONDS_PER_DAY
  end
  if period == "week" then
    return M.start_of(seconds, "week") + 7 * SECONDS_PER_DAY
  end
  local days = day_number(seconds)
  local year, month = civil_from_days(days)
  if period == "month" then
    if month == 12 then
      year, month = year + 1, 1
    else
      month = month + 1
    end
    return days_from_civil(year, month, 1) * SECONDS_PER_DAY
  end
  if period == "year" then
    return days_from_civil(year + 1, 1, 1) * SECONDS_PER_DAY
  end
  error("unknown period: " .. tostring(period))
end

--- The "YYYY-MM-DD" day key of a timestamp.
---@param seconds integer
---@return string date
function M.day_key(seconds)
  local year, month, day = civil_from_days(day_number(seconds))
  return string.format("%04d-%02d-%02d", year, month, day)
end

--- The ISO weekday of a timestamp: 1 = Monday ... 7 = Sunday.
--- 1970-01-01 was a Thursday (ISO weekday 4).
---@param seconds integer
---@return integer weekday
function M.weekday(seconds)
  return ((day_number(seconds) + 3) % 7) + 1
end

--- The hour of a timestamp: 0 ... 23.
---@param seconds integer
---@return integer hour
function M.hour(seconds)
  local remainder = seconds - day_number(seconds) * SECONDS_PER_DAY
  return math.floor(remainder / SECONDS_PER_HOUR)
end

return M
