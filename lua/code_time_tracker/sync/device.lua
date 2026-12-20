--- The client identity the ctt-server expects on every request.
---
--- The device id is the local installation id — the same value as the local
--- `user_id` resolved by `storage.identity.resolve` — because the family keys
--- `sync_cursor` by `(user_id, device_id)` and every IDE on one machine shares
--- the installation.
local M = {}

local identity = require "code_time_tracker.storage.identity"
local version = require "code_time_tracker.version"

local DEVICE_NAME_MAX = 255
local PLATFORM_MAX = 50
local IDE_NAME_MAX = 100
local IDE_VERSION_MAX = 50
local APP_VERSION_MAX = 50

--- The family platform name for this host.
---@return string
local function platform_name()
  if vim.fn.has "win32" == 1 then
    return "Windows"
  end
  if vim.fn.has "mac" == 1 then
    return "macOS"
  end
  return "Linux"
end

--- The host name, without spawning a subprocess.
---@return string
local function host_name()
  local name = vim.uv.os_gethostname()
  if type(name) ~= "string" or name == "" then
    return "unknown"
  end
  return name
end

--- The running Neovim version as `major.minor.patch`.
---@return string
local function neovim_version()
  local v = vim.version()
  return string.format("%d.%d.%d", v.major, v.minor, v.patch)
end

---@param value string
---@param max_length integer
---@return string
local function bounded(value, max_length)
  if #value <= max_length then
    return value
  end
  return value:sub(1, max_length)
end

--- The device id: the local installation id.
---@param db CttDb
---@return { ok: boolean, device_id?: string, err?: string }
function M.device_id(db)
  local resolved = identity.resolve(db)
  if not resolved.ok then
    return { ok = false, err = resolved.err }
  end
  return { ok = true, device_id = resolved.user_id }
end

--- The identity headers every request carries.
---@param device_id string
---@return table<string, string>
function M.headers(device_id)
  return {
    ["X-Device-ID"] = device_id,
    ["X-Device-Name"] = bounded(host_name(), DEVICE_NAME_MAX),
    ["X-Platform"] = bounded(platform_name(), PLATFORM_MAX),
    ["X-IDE-Name"] = "Neovim",
    ["X-IDE-Version"] = bounded(neovim_version(), IDE_VERSION_MAX),
    ["X-App-Version"] = bounded(version.version, APP_VERSION_MAX),
  }
end

--- The device registration payload.
---@param device_id string
---@return table
function M.registration(device_id)
  return {
    deviceId = device_id,
    deviceName = bounded(host_name(), DEVICE_NAME_MAX),
    platform = bounded(platform_name(), PLATFORM_MAX),
    ideName = bounded("Neovim", IDE_NAME_MAX),
    ideVersion = bounded(neovim_version(), IDE_VERSION_MAX),
    appVersion = bounded(version.version, APP_VERSION_MAX),
  }
end

return M
