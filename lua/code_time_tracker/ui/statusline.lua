--- The statusline component.
---
--- The statusline is evaluated on every redraw, so `component()` only returns a
--- cached, plain-text string; `refresh()` updates the cache on a 30-second
--- timer and never runs inside the redraw path.
local M = {}

local stats = require "code_time_tracker.stats"
local storage = require "code_time_tracker.storage"

local REFRESH_INTERVAL_MS = 30 * 1000
local MARKER = "⏱?"
local SESSION_WRITTEN_EVENT = "CodeTimeTrackerSessionWritten"
local WATCH_AUGROUP = "CodeTimeTrackerStatusline"

local timer = nil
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

--- Format a duration for the statusline.
---@param seconds integer
---@return string
function M.format_duration(seconds)
  if type(seconds) ~= "number" or seconds <= 0 then
    return "0m"
  end
  seconds = math.floor(seconds)
  local days = math.floor(seconds / 86400)
  if days >= 1 then
    local hours = math.floor((seconds % 86400) / 3600)
    return string.format("%dd%dh", days, hours)
  end
  local hours = math.floor(seconds / 3600)
  if hours >= 1 then
    local minutes = math.floor((seconds % 3600) / 60)
    return string.format("%dh%dm", hours, minutes)
  end
  return string.format("%dm", math.floor(seconds / 60))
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

--- The statusline component.
---
--- Returns a plain-text string without escape sequences. Returns `""` when the
--- statusline component is disabled and the unavailable marker `⏱?` when the
--- shared database cannot be read. Never opens the database.
---@return string
function M.component()
  if not statusline_enabled() then
    return ""
  end
  if cache == nil then
    return MARKER
  end
  return cache.text or MARKER
end

---@return { ok: boolean, text?: string, err?: string } cached
local function unavailable(err)
  cache = { ok = false, text = MARKER, err = err }
  return { ok = false, text = MARKER, err = err }
end

--- Refresh the cached statusline value.
---@return { ok: boolean, text?: string, err?: string }
function M.refresh()
  if not statusline_enabled() then
    cache = { ok = true, text = "" }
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
  local text = "⏱ " .. M.format_duration(scope_seconds(summary, cfg.statusline.scope))
  cache = { ok = true, text = text }
  return { ok = true, text = text }
end

local function ensure_timer()
  if timer ~= nil then
    return
  end
  local uv = vim.uv or vim.loop
  local handle = uv.new_timer()
  if not handle then
    return
  end
  handle:start(
    REFRESH_INTERVAL_MS,
    REFRESH_INTERVAL_MS,
    vim.schedule_wrap(function()
      M.refresh()
    end)
  )
  timer = handle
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
  if watch_group_id ~= nil then
    local group_id = watch_group_id
    watch_group_id = nil
    pcall(vim.api.nvim_del_augroup_by_id, group_id)
  end
  return { ok = true }
end

return M
