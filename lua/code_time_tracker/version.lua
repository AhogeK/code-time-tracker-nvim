--- The single source of truth for the plugin version.
---
--- The release script reads this file to stamp the artifact, and the local gate
--- compares it with the version shown in README.md and CHANGELOG.md.
---@type string
local M = {}

M.version = "0.10.3"

return M
