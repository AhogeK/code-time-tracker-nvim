--- Local statistics over the shared session database.
---
--- Two duration semantics mirror the server (`StatsCalculator.java:36-44`):
---
--- - **merged**: overlapping intervals are merged first so concurrent sessions
---   across projects or windows are counted once.
--- - **raw**: every session contributes its own duration.
---
--- Local dimension   Server endpoint                                      Server semantics
--- summary           GET /api/v1/stats/summary                             merged
--- heatmap           GET /api/v1/stats/heatmap                             merged
--- streaks           GET /api/v1/stats/streaks                             merged
--- time_of_day       GET /api/v1/stats/distribution?type=TIME_OF_DAY       merged
--- week_hour         GET /api/v1/stats/week-hour                           merged
--- languages         GET /api/v1/stats/distribution?type=LANGUAGES         raw
--- projects          GET /api/v1/stats/distribution?type=PROJECTS          raw
--- hourly            GET /api/v1/stats/hourly                              raw
--- weekday           GET /api/v1/stats/distribution?type=WEEKDAY           raw
---
--- Endpoint citations (ctt-server):
--- - summary: `StatsController.java:196` (`@GetMapping("/summary")`)
--- - heatmap: `StatsController.java:286` (`@GetMapping("/heatmap")`)
--- - streaks: `StatsController.java:388` (`@GetMapping("/streaks")`)
--- - distribution: `StatsController.java:482` (`@GetMapping("/distribution")`
---   with `@RequestParam("type") DistributionType`, enum at
---   `stats/enums/DistributionType.java`)
--- - hourly: `StatsController.java:594` (`@GetMapping("/hourly")`)
--- - week-hour: `StatsController.java:825` (`@GetMapping("/week-hour")`)
--- - semantics: `stats/service/StatsCalculator.java:36-44`; raw accumulation
---   at `StatsCalculator.java:485-505` and `804-810`, hourly at `520-552`,
---   merged time-of-day at `630-656`, merged week-hour at `682-740`, merged
---   heatmap at `407-425`, merged streaks at `431-456`, merged summary at
---   `333-378`.
---
--- `summary` and `streaks` mirror the server endpoints, which take no date
--- window: when `start` is omitted they load the full live history. The
--- windowed dimensions (heatmap, time_of_day, week_hour, languages, projects,
--- hourly, weekday) default an omitted `start` to the start of the current
--- week. An explicit `start` / `end` bounds the load for every dimension.
---
--- Every function reads through `storage.sessions.list` and returns an empty
--- result when the database is unavailable; it never raises. Rows with
--- `end_time <= start_time` or a span longer than 7 days (the VS Code
--- `MAX_SESSION_SPAN_MS` guard, `src/stats/statistics.ts:39`) are skipped.
local storage = require "code_time_tracker.storage"
local clock = require "code_time_tracker.clock"
local period = require "code_time_tracker.stats.period"
local aggregate = require "code_time_tracker.stats.aggregate"
local language_display = require "code_time_tracker.stats.language_display"

local M = {}

local SECONDS_PER_DAY = 86400
local SECONDS_PER_HOUR = 3600
local MAX_SESSION_SPAN = 7 * SECONDS_PER_DAY
local BUCKET_BOUNDARIES = { 6, 12, 18, 24 }
local TIME_OF_DAY_BUCKETS = { "00-06", "06-12", "12-18", "18-24" }
local WEEKDAY_NAMES = {
  "MONDAY",
  "TUESDAY",
  "WEDNESDAY",
  "THURSDAY",
  "FRIDAY",
  "SATURDAY",
  "SUNDAY",
}

---@class CttStatsOptions
---@field db CttDb
---@field start? integer local-seconds axis; defaults to the start of the current week for the windowed dimensions, no bound for summary and streaks
---@field end? integer exclusive local-seconds bound

---@class CttSessionInterval
---@field start integer
---@field end integer
---@field language string
---@field project_name string

---@return integer seconds
local function current_seconds()
  return period.parse(clock.now_timestamp()) or 0
end

--- Resolve the half-open window and its reference day.
---
--- The reference day for `today` / `week` / `month` / `year` and `streaks` is
--- the local day containing the last second of the window (`end - 1`) when an
--- exclusive `end` is given, and the current local day otherwise.
---@param opts? CttStatsOptions
---@param weekly_default boolean whether an omitted `start` defaults to the start of the current week
---@return integer? start_seconds
---@return integer? end_seconds
---@return integer reference_day
local function resolve_window(opts, weekly_default)
  opts = opts or {}
  local start_seconds = opts.start
  if start_seconds == nil and weekly_default then
    start_seconds = period.start_of(current_seconds(), "week")
  end
  local end_seconds = opts["end"]
  local reference_day
  if end_seconds ~= nil then
    reference_day = period.start_of(end_seconds - 1, "day")
  else
    reference_day = period.start_of(current_seconds(), "day")
  end
  return start_seconds, end_seconds, reference_day
end

--- Read and validate the rows in the window.
---@param opts? CttStatsOptions
---@param weekly_default boolean whether an omitted `start` defaults to the start of the current week
---@return CttSessionInterval[] sessions
---@return integer? start_seconds
---@return integer? end_seconds
---@return integer reference_day
---@return boolean available
local function load_sessions(opts, weekly_default)
  local start_seconds, end_seconds, reference_day = resolve_window(opts, weekly_default)
  if type(opts) ~= "table" or opts.db == nil then
    return {}, start_seconds, end_seconds, reference_day, false
  end
  local result = storage.sessions.list(opts.db, {
    start = start_seconds and period.format(start_seconds) or nil,
    ["end"] = end_seconds and period.format(end_seconds) or nil,
  })
  if not result or not result.ok then
    return {}, start_seconds, end_seconds, reference_day, false
  end

  local sessions = {}
  for _, row in ipairs(result.rows or {}) do
    local start_time = period.parse(row.start_time)
    local end_time = period.parse(row.end_time)
    if start_time and end_time then
      local span = end_time - start_time
      if span > 0 and span <= MAX_SESSION_SPAN then
        local clipped_start = start_seconds and math.max(start_time, start_seconds) or start_time
        local clipped_end = end_seconds and math.min(end_time, end_seconds) or end_time
        if clipped_end > clipped_start then
          sessions[#sessions + 1] = {
            start = clipped_start,
            ["end"] = clipped_end,
            language = row.language,
            project_name = row.project_name,
          }
        end
      end
    end
  end
  return sessions, start_seconds, end_seconds, reference_day, true
end

---@param sessions CttSessionInterval[]
---@return CttInterval[]
local function intervals_of(sessions)
  local intervals = {}
  for index, session in ipairs(sessions) do
    intervals[index] = { start = session.start, ["end"] = session["end"] }
  end
  return intervals
end

---@param intervals CttInterval[]
---@param range_start integer
---@param range_end integer
---@return integer seconds
local function merged_seconds(intervals, range_start, range_end)
  local clipped = {}
  for _, interval in ipairs(intervals) do
    local start_time = math.max(interval.start, range_start)
    local end_time = math.min(interval["end"], range_end)
    if end_time > start_time then
      clipped[#clipped + 1] = { start = start_time, ["end"] = end_time }
    end
  end
  return aggregate.total(aggregate.merge(clipped))
end

---@param sessions CttSessionInterval[]
---@param key_of fun(session: CttSessionInterval): string
---@return { name: string, seconds: integer }[]
local function accumulate_raw(sessions, key_of)
  local seconds_by_key = {}
  local keys = {}
  for _, session in ipairs(sessions) do
    local key = key_of(session)
    if seconds_by_key[key] == nil then
      seconds_by_key[key] = 0
      keys[#keys + 1] = key
    end
    seconds_by_key[key] = seconds_by_key[key] + (session["end"] - session.start)
  end
  local entries = {}
  for _, key in ipairs(keys) do
    entries[#entries + 1] = { name = key, seconds = seconds_by_key[key] }
  end
  table.sort(entries, function(left, right)
    if left.seconds ~= right.seconds then
      return left.seconds > right.seconds
    end
    return left.name < right.name
  end)
  return entries
end

---@param opts CttStatsOptions
---@return { total: integer, daily_average: integer, today: integer, week: integer, month: integer, year: integer }
function M.summary(opts)
  local sessions, _, _, reference_day = load_sessions(opts, false)
  local intervals = intervals_of(sessions)
  local day_start = reference_day
  local week_start = period.start_of(reference_day, "week")
  local month_start = period.start_of(reference_day, "month")
  local year_start = period.start_of(reference_day, "year")
  local total = aggregate.total(aggregate.merge(intervals))
  local daily_average = 0
  if #sessions > 0 then
    local earliest_start = sessions[1].start
    for _, session in ipairs(sessions) do
      if session.start < earliest_start then
        earliest_start = session.start
      end
    end
    local days_since_first = math.max(
      1,
      math.floor(
        (period.start_of(reference_day, "day") - period.start_of(earliest_start, "day"))
          / SECONDS_PER_DAY
      ) + 1
    )
    daily_average = math.floor(total / days_since_first)
  end
  return {
    total = total,
    daily_average = daily_average,
    today = merged_seconds(intervals, day_start, day_start + SECONDS_PER_DAY),
    week = merged_seconds(intervals, week_start, period.period_end(reference_day, "week")),
    month = merged_seconds(intervals, month_start, period.period_end(reference_day, "month")),
    year = merged_seconds(intervals, year_start, period.period_end(reference_day, "year")),
  }
end

---@param opts CttStatsOptions
---@return { days: { date: string, seconds: integer }[] }
function M.heatmap(opts)
  local sessions, start_seconds, end_seconds, reference_day, available = load_sessions(opts, true)
  local range_end = end_seconds or (reference_day + SECONDS_PER_DAY)
  if not available or range_end <= start_seconds then
    return { days = {} }
  end
  local by_day = {}
  for _, interval in ipairs(aggregate.merge(intervals_of(sessions))) do
    for _, piece in ipairs(aggregate.split_by_day(interval)) do
      local key = period.day_key(piece.start)
      by_day[key] = (by_day[key] or 0) + (piece["end"] - piece.start)
    end
  end
  local days = {}
  local cursor = period.start_of(start_seconds, "day")
  local last_day = period.start_of(range_end - 1, "day")
  while cursor <= last_day do
    local key = period.day_key(cursor)
    days[#days + 1] = { date = key, seconds = by_day[key] or 0 }
    cursor = cursor + SECONDS_PER_DAY
  end
  return { days = days }
end

--- Current and longest run of consecutive active days.
--- The current run ends on the reference day, or on the day before it when the
--- reference day has no activity yet.
---@param opts CttStatsOptions
---@return { current: integer, max: integer }
function M.streaks(opts)
  local sessions, _, _, reference_day = load_sessions(opts, false)
  local active = {}
  for _, interval in ipairs(aggregate.merge(intervals_of(sessions))) do
    for _, piece in ipairs(aggregate.split_by_day(interval)) do
      active[period.start_of(piece.start, "day")] = true
    end
  end
  local cursor = active[reference_day] and reference_day or (reference_day - SECONDS_PER_DAY)
  local current = 0
  while active[cursor] do
    current = current + 1
    cursor = cursor - SECONDS_PER_DAY
  end

  local active_days = {}
  for day in pairs(active) do
    active_days[#active_days + 1] = day
  end
  table.sort(active_days)
  local max = 0
  local run = 0
  local previous
  for _, day in ipairs(active_days) do
    if previous and day - previous == SECONDS_PER_DAY then
      run = run + 1
    else
      run = 1
    end
    if run > max then
      max = run
    end
    previous = day
  end
  return { current = current, max = max }
end

---@param opts CttStatsOptions
---@return { bucket: string, seconds: integer }[] four buckets
function M.time_of_day(opts)
  local sessions = load_sessions(opts, true)
  local totals = { 0, 0, 0, 0 }
  for _, interval in ipairs(aggregate.merge(intervals_of(sessions))) do
    local cursor = interval.start
    while cursor < interval["end"] do
      local day_start = period.start_of(cursor, "day")
      local index = math.floor(period.hour(cursor) / 6) + 1
      local boundary = day_start + BUCKET_BOUNDARIES[index] * SECONDS_PER_HOUR
      local slice_end = math.min(interval["end"], boundary)
      totals[index] = totals[index] + (slice_end - cursor)
      cursor = slice_end
    end
  end
  local result = {}
  for index, bucket in ipairs(TIME_OF_DAY_BUCKETS) do
    result[index] = { bucket = bucket, seconds = totals[index] }
  end
  return result
end

---@param opts CttStatsOptions
---@return { weekday: integer, hour: integer, seconds: integer }[]
function M.week_hour(opts)
  local sessions = load_sessions(opts, true)
  local cells = {}
  for _, interval in ipairs(aggregate.merge(intervals_of(sessions))) do
    local cursor = interval.start
    while cursor < interval["end"] do
      local hour_start = math.floor(cursor / SECONDS_PER_HOUR) * SECONDS_PER_HOUR
      local slice_end = math.min(interval["end"], hour_start + SECONDS_PER_HOUR)
      local weekday = period.weekday(cursor)
      local hour = period.hour(cursor)
      local key = weekday * 100 + hour
      local cell = cells[key]
      if not cell then
        cell = { weekday = weekday, hour = hour, seconds = 0 }
        cells[key] = cell
      end
      cell.seconds = cell.seconds + (slice_end - cursor)
      cursor = slice_end
    end
  end
  local keys = {}
  for key, cell in pairs(cells) do
    if cell.seconds > 0 then
      keys[#keys + 1] = key
    end
  end
  table.sort(keys)
  local result = {}
  for _, key in ipairs(keys) do
    result[#result + 1] = cells[key]
  end
  return result
end

---@param opts CttStatsOptions
---@return { name: string, seconds: integer }[]
function M.languages(opts)
  local sessions = load_sessions(opts, true)
  return accumulate_raw(sessions, function(session)
    return language_display.normalize_display(session.language)
  end)
end

---@param opts CttStatsOptions
---@return { name: string, seconds: integer }[]
function M.projects(opts)
  local sessions = load_sessions(opts, true)
  return accumulate_raw(sessions, function(session)
    return session.project_name
  end)
end

---@param opts CttStatsOptions
---@return { hour: integer, average_seconds: integer, active_days: integer }[]
function M.hourly(opts)
  local sessions = load_sessions(opts, true)
  local hour_seconds = {}
  for hour = 0, 23 do
    hour_seconds[hour] = 0
  end
  local day_seconds = {}
  for _, session in ipairs(sessions) do
    local cursor = session.start
    while cursor < session["end"] do
      local hour_start = math.floor(cursor / SECONDS_PER_HOUR) * SECONDS_PER_HOUR
      local slice_end = math.min(session["end"], hour_start + SECONDS_PER_HOUR)
      local seconds = slice_end - cursor
      local hour = period.hour(cursor)
      hour_seconds[hour] = hour_seconds[hour] + seconds
      local key = period.day_key(cursor)
      day_seconds[key] = (day_seconds[key] or 0) + seconds
      cursor = slice_end
    end
  end
  local active_days = 0
  for _, seconds in pairs(day_seconds) do
    if seconds > 0 then
      active_days = active_days + 1
    end
  end
  local result = {}
  for hour = 0, 23 do
    local average = active_days == 0 and 0 or math.floor(hour_seconds[hour] / active_days)
    result[#result + 1] = {
      hour = hour,
      average_seconds = average,
      active_days = active_days,
    }
  end
  return result
end

---@param opts CttStatsOptions
---@return { name: string, seconds: integer }[]
function M.weekday(opts)
  local sessions = load_sessions(opts, true)
  return accumulate_raw(sessions, function(session)
    return WEEKDAY_NAMES[period.weekday(session.start)]
  end)
end

return M
