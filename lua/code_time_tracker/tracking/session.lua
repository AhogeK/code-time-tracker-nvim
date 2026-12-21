-- Session lifecycle for the Code Time Tracker.

---@class CttSessionState
---@field session_uuid string
---@field project_name string
---@field language string
---@field platform string
---@field ide_name string
---@field ide_version string
---@field start_time string Local ISO local date-time
---@field start_mono_ms integer
---@field last_activity_ms integer?

---@class CttSessionRow
---@field session_uuid string
---@field project_name string
---@field language string
---@field platform string
---@field ide_name string
---@field ide_version string
---@field start_time string
---@field end_time string

local clock = require "code_time_tracker.clock"

local M = {}

---@param value string
---@return integer?
local function parse_local_timestamp(value)
  if type(value) ~= "string" then
    return nil
  end

  local year, month, day, hour, min, sec =
    string.match(value, "^(%d%d%d%d)%-(%d%d)%-(%d%d)T(%d%d):(%d%d):(%d%d)$")
  if year == nil then
    return nil
  end

  local epoch_s = os.time {
    year = tonumber(year),
    month = tonumber(month),
    day = tonumber(day),
    hour = tonumber(hour),
    min = tonumber(min),
    sec = tonumber(sec),
  }
  if epoch_s == nil or os.date("%Y-%m-%dT%H:%M:%S", epoch_s) ~= value then
    return nil
  end

  return epoch_s
end

--- Create a session.
---@param opts { session_uuid: string, project_name: string, language: string, platform: string, ide_name: string, ide_version: string, start_time: string, now_ms: integer }
---@return CttSessionState
function M.new(opts)
  return {
    session_uuid = opts.session_uuid,
    project_name = opts.project_name,
    language = opts.language,
    platform = opts.platform,
    ide_name = opts.ide_name,
    ide_version = opts.ide_version,
    start_time = opts.start_time,
    start_mono_ms = opts.now_ms,
  }
end

--- Record activity.
---@param state CttSessionState
---@param now_ms integer
---@return CttSessionState
function M.on_activity(state, now_ms)
  local next_state = {}
  for key, value in pairs(state) do
    next_state[key] = value
  end
  next_state.last_activity_ms = now_ms
  return next_state
end

--- Whether the session has been idle long enough to close.
---@param state CttSessionState
---@param now_ms integer
---@param threshold_ms integer
---@return boolean
function M.is_idle(state, now_ms, threshold_ms)
  if state.last_activity_ms == nil then
    return false
  end
  return now_ms - state.last_activity_ms >= threshold_ms
end

--- Build the storage row for a closed session.
---@param state CttSessionState
---@param end_timestamp string
---@return CttSessionRow
local function build_row(state, end_timestamp)
  return {
    session_uuid = state.session_uuid,
    project_name = state.project_name,
    language = state.language,
    platform = state.platform,
    ide_name = state.ide_name,
    ide_version = state.ide_version,
    start_time = state.start_time,
    end_time = end_timestamp,
  }
end

--- Close the session.
---@param state CttSessionState
---@param now_ms integer
---@param threshold_ms integer
---@return { ok: boolean, row?: CttSessionRow, end_time?: string, last_modified?: string, err?: string }
function M.close(state, now_ms, threshold_ms)
  local _ = now_ms
  if state.last_activity_ms == nil then
    return { ok = false, err = "cannot close a session without activity" }
  end

  local elapsed_ms = state.last_activity_ms - state.start_mono_ms
  if elapsed_ms < 0 then
    return { ok = false, err = "session monotonic clock moved backwards" }
  end

  local start_epoch_s = parse_local_timestamp(state.start_time)
  if start_epoch_s == nil then
    return { ok = false, err = "invalid session start_time" }
  end

  local end_timestamp =
    clock.format_timestamp(start_epoch_s + math.floor((elapsed_ms + threshold_ms) / 1000))
  local row = build_row(state, end_timestamp)

  return {
    ok = true,
    row = row,
    end_time = end_timestamp,
    last_modified = end_timestamp,
  }
end

--- Close the session at the current time.
---
--- Language and project switches, a wiped buffer and process exit close the
--- session where it actually ends; only the idle close credits the idle tail
--- (last activity + threshold), matching the JetBrains clients.
---@param state CttSessionState
---@param now_ms integer
---@return { ok: boolean, row?: CttSessionRow, end_time?: string, last_modified?: string, err?: string }
function M.close_now(state, now_ms)
  if state.last_activity_ms == nil then
    return { ok = false, err = "cannot close a session without activity" }
  end

  local elapsed_ms = now_ms - state.start_mono_ms
  if elapsed_ms < 0 then
    return { ok = false, err = "session monotonic clock moved backwards" }
  end

  local start_epoch_s = parse_local_timestamp(state.start_time)
  if start_epoch_s == nil then
    return { ok = false, err = "invalid session start_time" }
  end

  local end_timestamp = clock.format_timestamp(start_epoch_s + math.floor(elapsed_ms / 1000))
  return {
    ok = true,
    row = build_row(state, end_timestamp),
    end_time = end_timestamp,
    last_modified = end_timestamp,
  }
end

return M
