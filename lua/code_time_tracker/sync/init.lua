--- The sync round: pull → apply → push → pull, plus the interval timer.
---
--- Sync is off by default: without both a server URL and a stored API key the
--- round returns immediately and never opens a connection or makes a request.
local M = {}

local credentials = require "code_time_tracker.credentials"
local client = require "code_time_tracker.sync.client"
local device = require "code_time_tracker.sync.device"
local storage = require "code_time_tracker.storage"
local cursor = require "code_time_tracker.storage.cursor"

local timer = nil

--- The configured server URL from the plugin's effective configuration.
---@return string
local function configured_server_url()
  local plugin = require "code_time_tracker"
  local config = plugin and plugin.config
  if type(config) ~= "table" or type(config.server_url) ~= "string" then
    return ""
  end
  return config.server_url
end

--- Whether sync is configured: a server URL and a stored key are both present.
---@return boolean
function M.enabled()
  if configured_server_url() == "" then
    return false
  end
  return credentials.read() ~= nil
end

---@param result table
---@param field string
---@param value integer
---@param source table
---@return table
local function with_count(result, field, value, source)
  result[field] = value
  if source then
    result.err = source.err
    result.code = source.code
    result.action = source.action
  end
  return result
end

--- One full round: pull → apply → push → pull.
---@param opts? { server_url?: string, api_key?: string }
---@return { ok: boolean, pulled?: integer, pushed?: integer, err?: string, code?: string, action?: string }
function M.sync_once(opts)
  opts = opts or {}
  local server_url = opts.server_url
  if type(server_url) ~= "string" or server_url == "" then
    server_url = configured_server_url()
  end
  local api_key = opts.api_key
  if type(api_key) ~= "string" or api_key == "" then
    api_key = credentials.read()
  end
  if server_url == "" or type(api_key) ~= "string" or api_key == "" then
    return { ok = true, pulled = 0, pushed = 0 }
  end

  local opened = storage.open()
  if not opened.ok then
    return {
      ok = false,
      pulled = 0,
      pushed = 0,
      err = (opened.err or "could not open the shared database")
        .. " — run sync again after it is free",
      code = "STORAGE",
      action = "retry",
    }
  end
  local db = opened.db

  local resolved = device.device_id(db)
  if not resolved.ok then
    storage.close(db)
    return {
      ok = false,
      pulled = 0,
      pushed = 0,
      err = (resolved.err or "could not resolve the device id")
        .. " — check the shared database and retry",
      code = "STORAGE",
      action = "retry",
    }
  end

  local base = {
    db = db,
    device_id = resolved.device_id,
    api_key = api_key,
    server_url = server_url,
  }

  local registered = client.register(base)
  if not registered.ok then
    storage.close(db)
    return with_count({ ok = false, pushed = 0 }, "pulled", 0, registered)
  end

  local first_pull = client.pull(base)
  local pulled = first_pull.applied or 0
  if not first_pull.ok then
    storage.close(db)
    return with_count({ ok = false }, "pulled", pulled, first_pull)
  end

  local push = client.push(base)
  local pushed = push.pushed or 0
  if not push.ok then
    storage.close(db)
    return with_count({ ok = false, pulled = pulled }, "pushed", pushed, push)
  end

  local second_pull = client.pull(base)
  pulled = pulled + (second_pull.applied or 0)
  if not second_pull.ok then
    storage.close(db)
    return with_count({ ok = false, pulled = pulled }, "pushed", pushed, second_pull)
  end

  local recorded = cursor.set_last_sync_at(db, resolved.device_id, resolved.device_id)
  storage.close(db)
  if not recorded.ok then
    return {
      ok = false,
      pulled = pulled,
      pushed = pushed,
      err = (recorded.err or "could not record the last sync time")
        .. " — the round completed; the next round will retry",
      code = "STORAGE",
      action = "retry",
    }
  end
  return { ok = true, pulled = pulled, pushed = pushed }
end

--- The augroup id of the exit hook that stops the timer; nil while not running.
---@type integer?
local exit_group_id = nil

--- The configured interval and a generation counter so a stale timer callback
--- cannot re-arm after stop().
---@type integer?
local interval_ms = nil
local generation = 0

--- Arm a one-shot timer; the next round is scheduled `interval_ms` after the
--- previous round finished (a fixed delay, matching the JetBrains scheduler).
local function arm()
  local uv = vim.uv or vim.loop
  local handle = uv.new_timer()
  if not handle then
    return
  end
  local armed = generation
  handle:start(
    interval_ms,
    0,
    vim.schedule_wrap(function()
      if armed ~= generation then
        return
      end
      if not handle:is_closing() then
        handle:stop()
        handle:close()
      end
      timer = nil
      M.sync_once()
      if armed == generation then
        arm()
      end
    end)
  )
  timer = handle
end

--- Run `sync_once` every `interval_ms` milliseconds (fixed delay).
---@param interval_ms_arg integer
function M.start(interval_ms_arg)
  M.stop()
  interval_ms = interval_ms_arg
  generation = generation + 1
  arm()
  exit_group_id = vim.api.nvim_create_augroup("CodeTimeTrackerSyncTimer", { clear = true })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = exit_group_id,
    callback = function()
      M.stop()
    end,
  })
end

function M.stop()
  generation = generation + 1
  interval_ms = nil
  if exit_group_id ~= nil then
    pcall(vim.api.nvim_del_augroup_by_id, exit_group_id)
    exit_group_id = nil
  end
  if not timer then
    return
  end
  timer:stop()
  if not timer:is_closing() then
    timer:close()
  end
  timer = nil
end

--- Whether the periodic timer is running.
---@return boolean
function M.running()
  return timer ~= nil
end

return M
