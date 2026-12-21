--- Configuration defaults for the Code Time Tracker plugin.
---
--- The table is the single source of truth for every option the plugin reads.
--- `setup()` merges the user's options over these values.
---@class CodeTimeTrackerConfig
local M = {}

--- The shared database path for the current platform.
---@return string
local function default_database_path()
  if vim.fn.has "win32" == 1 then
    local appdata = vim.env.APPDATA or (vim.fn.expand "~" .. "\\AppData\\Roaming")
    return appdata .. "\\code-time-tracker\\coding_data.db"
  end
  return vim.fn.expand "~" .. "/.config/code-time-tracker/coding_data.db"
end

--- Idle time in milliseconds after which the current session is closed. The
--- default matches the JetBrains and VS Code clients.
---@type integer
M.idle_threshold_ms = 60 * 1000

--- Idle check interval in milliseconds. The family checks every 5 seconds.
---@type integer
M.idle_check_interval_ms = 5 * 1000

--- Tracking settings.
---@class CodeTimeTrackerTrackingConfig
---@field enabled boolean Whether tracking starts automatically inside setup().
M.tracking = { enabled = false }

--- Where the shared session database lives. The schema is owned by the JetBrains
--- plugin; this plugin only reads and writes rows.
---@type string
M.database_path = default_database_path()

--- Busy timeout in milliseconds for the shared database connection.
---@type integer
M.busy_timeout_ms = 1000

--- Optional ctt-server base URL. Sync stays disabled while this is empty.
---@type string
M.server_url = ""

--- API key for the ctt-server. The key is read from the local credentials file,
--- never from this table.
---@type string
M.api_key = ""

--- Statusline component settings.
---@class CodeTimeTrackerStatuslineConfig
---@field enabled boolean Show the tracked time in the statusline.
---@field scope string Which period to show: "total", "today", "week", "month" or "year".
M.statusline = { enabled = true, scope = "today" }

--- Log level for the plugin's own log channel: "debug", "info", "warn" or "error".
---@type string
M.log_level = "info"

--- Periodic sync interval in minutes. Zero disables the timer; the family
--- default is a fixed 5-minute delay between rounds. Sync also requires a
--- server URL and a stored API key.
---@type integer
M.sync_interval_minutes = 5

return M
