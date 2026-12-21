--- The statusline component.
---
--- The statusline is evaluated on every redraw, so `component()` returns a
--- cached, plain-text string plus the live seconds of the open session;
--- `refresh()` updates the database-backed cache on a 30-second timer and never
--- runs inside the redraw path. A one-second tick asks Neovim to redraw the
--- statusline while a session is open so the clock advances like the family
--- status bars.
local M = {}

local clock = require "code_time_tracker.clock"
local period = require "code_time_tracker.stats.period"
local stats = require "code_time_tracker.stats"
local storage = require "code_time_tracker.storage"
local tracker = require "code_time_tracker.time.period_tracker"

local PERIOD_KINDS = {
  today = "day",
  week = "week",
  month = "month",
  year = "year",
}

local REFRESH_INTERVAL_MS = 30 * 1000
local TICK_INTERVAL_MS = 1000
local UNAVAILABLE_TEXT = "Code Time Tracker: unavailable"
local SESSION_WRITTEN_EVENT = "CodeTimeTrackerSessionWritten"
local WATCH_AUGROUP = "CodeTimeTrackerStatusline"

M.PERIOD_LABELS = {
  total = "Total",
  today = "Today",
  week = "This Week",
  month = "This Month",
  year = "This Year",
}

local timer = nil
local tick_timer = nil
local cache = nil
local watch_group_id = nil

--- The effective configuration after `setup()` ran.
---@return CodeTimeTrackerConfig
local function config()
  return require("code_time_tracker").config
end

---@return boolean enabled
local function statusline_enabled()
  local cfg = config()
  return type(cfg.statusline) == "table" and cfg.statusline.enabled ~= false
end

---@param seconds any
---@return integer normalised
local function normalize_seconds(seconds)
  if type(seconds) ~= "number" or seconds ~= seconds or seconds <= 0 or seconds == math.huge then
    return 0
  end
  return math.floor(seconds)
end

--- Fixed-width clock duration HH:mm:ss (family status bar format).
---@param seconds integer
---@return string
function M.format_clock(seconds)
  local total = normalize_seconds(seconds)
  local hours = math.floor(total / 3600)
  local minutes = math.floor((total % 3600) / 60)
  local rest = total % 60
  return string.format("%02d:%02d:%02d", hours, minutes, rest)
end

--- Compact human duration (family statistics panel format): "2h 2m 17s", "51m 37s", "37s", "0s".
---@param seconds integer
---@return string
function M.format_compact(seconds)
  local total = normalize_seconds(seconds)
  local hours = math.floor(total / 3600)
  local minutes = math.floor((total % 3600) / 60)
  local rest = total % 60
  if hours > 0 then
    return string.format("%dh %dm %ds", hours, minutes, rest)
  end
  if minutes > 0 then
    return string.format("%dm %ds", minutes, rest)
  end
  return string.format("%ds", rest)
end

---@param value string
---@return string trimmed
local function trim_trailing_zeros(value)
  if not value:find(".", 1, true) then
    return value
  end
  local trimmed = value:gsub("0+$", "")
  trimmed = trimmed:gsub("%.$", "")
  return trimmed
end

--- Family share format: 2 decimals, extra precision for tiny positive shares, trailing zeros trimmed.
---@param part integer
---@param total integer
---@return string
function M.format_percent(part, total)
  if
    type(part) ~= "number"
    or type(total) ~= "number"
    or part ~= part
    or total ~= total
    or part == math.huge
    or total == math.huge
    or total <= 0
    or part <= 0
  then
    return "0%"
  end
  local percent = (part / total) * 100
  local decimals = math.min(6, math.max(2, math.ceil(-math.log10(percent)) + 1))
  local fixed = string.format("%." .. decimals .. "f", percent)
  if tonumber(fixed) == 0 and percent > 0 then
    return "<" .. string.format("%.6f", 10 ^ -6) .. "%"
  end
  return trim_trailing_zeros(fixed) .. "%"
end

---@param summary table
---@param scope string
---@return integer seconds
local function scope_seconds(summary, scope)
  local value = summary[scope]
  if type(value) ~= "number" then
    return summary.today or 0
  end
  return value
end

--- The naive local-seconds axis value of the host clock now.
---@return integer seconds
local function axis_now()
  return period.parse(clock.now_timestamp())
end

--- The start of the configured scope's period window, or nil for `total`.
---@param scope string
---@return integer? start_axis
local function period_start_for(scope)
  local kind = PERIOD_KINDS[scope]
  if kind == nil then
    return nil
  end
  return period.start_of(axis_now(), kind)
end

--- Seconds the open session contributes inside the configured scope's window.
---
--- The open session lives only in memory until the idle timer flushes it, so
--- the database figure alone stays flat while the user works. The overlap of
--- the open session with the scope's period window (day, ISO week, month or
--- year) is the same window the statistics query clips the persisted row to,
--- so the displayed value never overshoots or drops after the flush.
---@return integer seconds
local function live_extra()
  local current = require("code_time_tracker.tracking").current()
  if current == nil then
    return 0
  end
  local now_ms = clock.now_ms()
  -- Idle time beyond the threshold is not credited (the JetBrains widget stops
  -- counting there): the open session has no activity after `last_activity_ms`,
  -- so its contribution is capped at the last activity plus the threshold.
  if type(current.last_activity_ms) == "number" then
    local cap = current.last_activity_ms + config().idle_threshold_ms
    if now_ms > cap then
      now_ms = cap
    end
  end
  local elapsed = math.floor((now_ms - current.start_mono_ms) / 1000)
  if elapsed <= 0 then
    return 0
  end
  local kind = PERIOD_KINDS[config().statusline.scope]
  if kind == nil then
    return elapsed
  end
  local start_axis = period.parse(current.start_time)
  if start_axis == nil then
    return 0
  end
  -- Intersect [session start, capped end] with the scope's window at the real
  -- current time: when the capped end falls before the current window (an idle
  -- session that ended yesterday still sits in memory), nothing is credited.
  local end_axis = start_axis + elapsed
  local scope_start = period.start_of(axis_now(), kind)
  if end_axis <= scope_start then
    return 0
  end
  if start_axis >= scope_start then
    return elapsed
  end
  return end_axis - scope_start
end

--- The statusline component.
---
--- Returns a plain-text string without escape sequences. Returns `""` when the
--- statusline component is disabled and `Code Time Tracker: unavailable` when
--- the shared database cannot be read. Never opens the database.
---@return string
function M.component()
  if not statusline_enabled() then
    return ""
  end
  if cache == nil or not cache.ok then
    return UNAVAILABLE_TEXT
  end
  return cache.label .. ": " .. M.format_clock((cache.seconds or 0) + live_extra())
end

---@param err? string
---@return { ok: boolean, text: string, err?: string } cached
local function unavailable(err)
  cache = { ok = false, err = err }
  return { ok = false, text = UNAVAILABLE_TEXT, err = err }
end

--- Refresh the cached statusline value.
---@return { ok: boolean, text: string, err?: string }
function M.refresh()
  if not statusline_enabled() then
    cache = { ok = true, label = "", seconds = 0 }
    return { ok = true, text = "" }
  end

  local cfg = config()
  local opened = storage.open {
    path = cfg.database_path,
    busy_timeout_ms = cfg.busy_timeout_ms,
  }
  if not opened.ok then
    return unavailable(opened.err)
  end

  local probe = storage.sessions.list(opened.db, { limit = 1 })
  if not probe.ok then
    storage.close(opened.db)
    return unavailable(probe.err)
  end

  local summary = stats.summary { db = opened.db }
  storage.close(opened.db)
  local scope = M.PERIOD_LABELS[cfg.statusline.scope] and cfg.statusline.scope or "today"
  cache = {
    ok = true,
    label = M.PERIOD_LABELS[scope],
    seconds = scope_seconds(summary, scope),
    period_start = period_start_for(scope),
  }
  tracker.reset_period(scope)
  return { ok = true, text = M.component() }
end

--- Whether the configured scope's period window rolled over since the cache
--- was filled (midnight, ISO week start, month start or year start).
---@return boolean changed
local function boundary_changed()
  local kind = PERIOD_KINDS[config().statusline.scope]
  if kind == nil or cache == nil or not cache.ok or cache.period_start == nil then
    return false
  end
  return tracker.is_period_changed(config().statusline.scope)
end

--- One-second tick: reload the cache when the period window rolls over (so
--- `Today` resets to the new day without restarting Neovim) and ask Neovim to
--- redraw the statusline while a session is open so the live clock advances.
---@return boolean redrawn
function M.tick()
  if not statusline_enabled() then
    return false
  end
  local rolled_over = boundary_changed()
  if rolled_over then
    tracker.fire_reset(config().statusline.scope)
    M.refresh()
  end
  if not rolled_over and require("code_time_tracker.tracking").current() == nil then
    return false
  end
  vim.cmd "redrawstatus"
  return true
end

local function ensure_timer()
  local uv = vim.uv or vim.loop
  if timer == nil then
    local handle = uv.new_timer()
    if handle then
      handle:start(
        REFRESH_INTERVAL_MS,
        REFRESH_INTERVAL_MS,
        vim.schedule_wrap(function()
          M.refresh()
        end)
      )
      timer = handle
    end
  end
  if tick_timer == nil then
    local handle = uv.new_timer()
    if handle then
      handle:start(
        TICK_INTERVAL_MS,
        TICK_INTERVAL_MS,
        vim.schedule_wrap(function()
          M.tick()
        end)
      )
      tick_timer = handle
    end
  end
end

local function ensure_watch()
  if watch_group_id ~= nil then
    return
  end
  local group_id = vim.api.nvim_create_augroup(WATCH_AUGROUP, { clear = true })
  vim.api.nvim_create_autocmd("User", {
    group = group_id,
    pattern = SESSION_WRITTEN_EVENT,
    callback = function()
      M.refresh()
    end,
  })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group_id,
    callback = function()
      M.stop()
    end,
  })
  watch_group_id = group_id
end

--- Start the refresh timer and the session-written watcher if they are not
--- already running.
function M.start()
  if statusline_enabled() then
    ensure_timer()
    ensure_watch()
  end
end

--- Stop the refresh timer and the session-written watcher and drop every
--- handle. Idempotent.
---@return { ok: boolean }
function M.stop()
  if timer ~= nil then
    local handle = timer
    timer = nil
    if not handle:is_closing() then
      handle:stop()
      handle:close()
    end
  end
  if tick_timer ~= nil then
    local handle = tick_timer
    tick_timer = nil
    if not handle:is_closing() then
      handle:stop()
      handle:close()
    end
  end
  if watch_group_id ~= nil then
    local group_id = watch_group_id
    watch_group_id = nil
    pcall(vim.api.nvim_del_augroup_by_id, group_id)
  end
  return { ok = true }
end

return M
