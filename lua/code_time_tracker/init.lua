--- Code Time Tracker for Neovim — plugin entry point.
---
--- The plugin is the third client of the Code Time Tracker family. It reads and
--- writes the session database shared with the JetBrains plugin and never owns
--- its schema.
---
--- Call `setup()` from your configuration:
---
--- ```lua
--- require("code_time_tracker").setup()
--- ```
local M = {}

local defaults = require "code_time_tracker.config"
local tracking = require "code_time_tracker.tracking"
local version = require "code_time_tracker.version"
local statusline = require "code_time_tracker.ui.statusline"

--- The effective configuration after `setup()` ran.
---@type CodeTimeTrackerConfig
M.config = vim.deepcopy(defaults)

--- Merge the user's options over the defaults.
---@param opts? table User options; see `lua/code_time_tracker/config.lua`.
---@return CodeTimeTrackerConfig config The effective configuration.
function M.setup(opts)
  -- A re-run of setup() is a settings change: flush the open session first so
  -- no tracked time is attributed to the previous configuration.
  tracking.flush()

  M.config = vim.tbl_deep_extend("force", vim.deepcopy(defaults), opts or {})

  require("code_time_tracker.ui.commands").setup()
  statusline.refresh()
  statusline.start()

  if M.config.tracking.enabled then
    M.start_tracking()
  else
    M.stop_tracking()
  end

  M.schedule_sync()

  return M.config
end

--- Start or stop the periodic sync loop according to the current configuration.
--- The family default is a fixed 5-minute delay between rounds; sync stays off
--- unless both a server URL and a stored key are present.
---@return boolean scheduled
function M.schedule_sync()
  local sync = require "code_time_tracker.sync"
  local minutes = M.config.sync_interval_minutes
  if type(minutes) ~= "number" or minutes <= 0 or not sync.enabled() then
    sync.stop()
    return false
  end
  sync.start(minutes * 60 * 1000)
  return true
end

--- The statusline component string.
---
--- Add it to your statusline yourself; the plugin never rewrites the
--- `statusline` option. Returns `""` when the component is disabled and a
--- distinct marker when the shared database is unavailable. See
--- `ui/statusline.lua`.
---@return string
function M.statusline()
  return statusline.component()
end

--- Start tracking. Safe to call once.
---@param opts? { buffer?: integer }
---@return { ok: boolean, err?: string }
function M.start_tracking(opts)
  return tracking.start(opts)
end

--- Stop tracking and flush the open session.
---@return { ok: boolean, err?: string }
function M.stop_tracking()
  return tracking.stop()
end

--- The plugin version, read from `lua/code_time_tracker/version.lua`.
---@type string
M.version = version.version

return M
