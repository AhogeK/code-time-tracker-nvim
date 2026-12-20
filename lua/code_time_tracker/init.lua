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
local version = require "code_time_tracker.version"

--- The effective configuration after `setup()` ran.
---@type CodeTimeTrackerConfig
M.config = vim.deepcopy(defaults)

--- Merge the user's options over the defaults.
---@param opts? table User options; see `lua/code_time_tracker/config.lua`.
---@return CodeTimeTrackerConfig config The effective configuration.
function M.setup(opts)
  M.config = vim.tbl_deep_extend("force", vim.deepcopy(defaults), opts or {})

  return M.config
end

--- The plugin version, read from `lua/code_time_tracker/version.lua`.
---@type string
M.version = version.version

return M
