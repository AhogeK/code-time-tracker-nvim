--- Turn the server's error bodies into codes and client actions.
---
--- Two body shapes coexist on the server: the flat `ErrorResponse`
--- `{ code, message, ... }` and the `RestApiResponse` envelope
--- `{ success, message, data, timestamp }`. The `timestamp` may be an ISO
--- string or a numeric epoch; the parser ignores it either way.
local M = {}

local ACTIONS = {
  AUTH_010 = "reauthenticate",
  AUTH_011 = "reauthenticate",
  AUTH_012 = "reauthenticate",
  AUTH_020 = "reauthenticate",
  AUTH_025 = "reauthenticate",
  AUTH_003 = "reconfigure",
  RATE_LIMIT_001 = "backoff",
  COMMON_002 = "stop",
  COMMON_003 = "stop",
  DEVICE_001 = "reconfigure",
}

local UNKNOWN_ACTION = "stop"
local API_KEY_PATTERN = "cttak_[A-Za-z0-9_-]+"

---@class CttSyncError
---@field code string
---@field message string
---@field action string

--- Remove any API-key-shaped token from a server message.
---@param message string
---@return string
local function scrub(message)
  return (message:gsub(API_KEY_PATTERN, "cttak_***"))
end

--- Parse an error body and classify it.
---@param status integer
---@param body string
---@return CttSyncError?
function M.parse(status, body)
  local _ = status
  if type(body) ~= "string" or body == "" then
    return nil
  end
  local ok, decoded = pcall(vim.json.decode, body)
  if not ok or type(decoded) ~= "table" then
    return nil
  end
  if vim.islist(decoded) then
    return nil
  end

  local data = type(decoded.data) == "table" and not vim.islist(decoded.data) and decoded.data
    or nil
  local code = type(decoded.code) == "string" and decoded.code ~= "" and decoded.code or nil
  if not code and data and type(data.code) == "string" and data.code ~= "" then
    code = data.code
  end
  if not code then
    return nil
  end

  local message = ""
  if type(decoded.message) == "string" and decoded.message ~= "" then
    message = decoded.message
  elseif data and type(data.message) == "string" then
    message = data.message
  end

  return {
    code = code,
    message = scrub(message),
    action = ACTIONS[code] or UNKNOWN_ACTION,
  }
end

return M
