--- Classification of sqlite3 error codes for the storage layer.
---
--- Classification is a pure function over the primary sqlite3 result code
--- (`code & 0xFF`). The storage layer never retries on its own: a busy error is
--- returned once and the caller decides what to do.
local M = {}

M.RETRYABLE = "retryable"
M.FATAL = "fatal"
M.DEGRADE = "degrade"

local SQLITE_BUSY = 5
local SQLITE_LOCKED = 6
local SQLITE_CANTOPEN = 14

---@param code integer
---@return integer primary
local function primary_code(code)
  return math.floor(code) % 256
end

---@param code integer
---@return boolean
function M.is_busy(code)
  local primary = primary_code(code)
  return primary == SQLITE_BUSY or primary == SQLITE_LOCKED
end

---@param code integer
---@return string kind
function M.classify(code)
  local primary = primary_code(code)
  if primary == SQLITE_BUSY or primary == SQLITE_LOCKED then
    return M.RETRYABLE
  end
  if primary == SQLITE_CANTOPEN then
    return M.DEGRADE
  end
  return M.FATAL
end

return M
