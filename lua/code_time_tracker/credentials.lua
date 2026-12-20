--- The local API key store for the ctt-server.
---
--- The key lives in the data directory with mode 0600 — never in the
--- configuration directory, which is routinely committed or backed up. The key
--- is only ever displayed through its visible prefix.
local M = {}

local FILE_MODE = 384 -- 0600
local DIR_MODE = 448 -- 0700
local KEY_PREFIX_LENGTH = 14 -- "cttak_" .. 8 characters
local KEY_SECRET_LENGTH = 32
local KEY_TOTAL_LENGTH = KEY_PREFIX_LENGTH + 1 + KEY_SECRET_LENGTH
local MARKER = "…"

--- Whether a string has the `cttak_<8>_<32>` shape.
---@param key any
---@return boolean
local function is_valid_key(key)
  if type(key) ~= "string" or #key ~= KEY_TOTAL_LENGTH then
    return false
  end
  if key:sub(1, 6) ~= "cttak_" or key:sub(KEY_PREFIX_LENGTH + 1, KEY_PREFIX_LENGTH + 1) ~= "_" then
    return false
  end
  local body = key:sub(7, KEY_PREFIX_LENGTH) .. key:sub(KEY_PREFIX_LENGTH + 2, KEY_TOTAL_LENGTH)
  return body:match "^[A-Za-z0-9_-]+$" ~= nil
end

--- The path of the credentials file.
---@return string
function M.path()
  return vim.fn.stdpath "data" .. "/code-time-tracker/credentials.json"
end

--- Read the credentials JSON file.
---@return table?
local function read_file()
  local path = M.path()
  local fd = vim.uv.fs_open(path, "r", 438)
  if not fd then
    return nil
  end
  local stat = vim.uv.fs_fstat(fd)
  if not stat then
    vim.uv.fs_close(fd)
    return nil
  end
  local content = vim.uv.fs_read(fd, stat.size, 0)
  vim.uv.fs_close(fd)
  if type(content) ~= "string" or content == "" then
    return nil
  end
  local ok, decoded = pcall(vim.json.decode, content)
  if not ok or type(decoded) ~= "table" then
    return nil
  end
  return decoded
end

--- Whether a key is stored.
---@return boolean
function M.has_key()
  return M.read() ~= nil
end

--- The stored API key, or nil.
---@return string?
function M.read()
  local decoded = read_file()
  if not decoded then
    return nil
  end
  local key = decoded.api_key
  if not is_valid_key(key) then
    return nil
  end
  return key
end

--- Store the API key with mode 0600.
---@param key string
---@return { ok: boolean, err?: string }
function M.write(key)
  if not is_valid_key(key) then
    return {
      ok = false,
      err = "API key must have the form cttak_<8 characters>_<32 characters>",
    }
  end

  local path = M.path()
  local dir = path:match "^(.*)/[^/]+$"
  if dir then
    local mkdir_ok, mkdir_err = pcall(vim.fn.mkdir, dir, "p", DIR_MODE)
    if not mkdir_ok then
      return {
        ok = false,
        err = "failed to create the credentials directory: " .. tostring(mkdir_err),
      }
    end
  end

  local fd, open_err = vim.uv.fs_open(path, "w", FILE_MODE)
  if not fd then
    return { ok = false, err = "failed to open the credentials file: " .. tostring(open_err) }
  end
  local payload = vim.json.encode { api_key = key }
  local written, write_err = vim.uv.fs_write(fd, payload, 0)
  vim.uv.fs_close(fd)
  if not written then
    return { ok = false, err = "failed to write the credentials file: " .. tostring(write_err) }
  end
  -- `open(..., "w", 0600)` only applies the mode on creation; enforce it on
  -- an existing file that was written with a wider mode.
  vim.uv.fs_chmod(path, FILE_MODE)
  return { ok = true }
end

--- Remove the stored key.
---@return { ok: boolean, err?: string }
function M.clear()
  local path = M.path()
  local ok, err, err_name = vim.uv.fs_unlink(path)
  if not ok and err_name ~= "ENOENT" and err ~= "ENOENT" then
    return {
      ok = false,
      err = "failed to remove the credentials file: " .. tostring(err_name or err),
    }
  end
  return { ok = true }
end

--- A safe representation for display: the prefix only.
---@param key string?
---@return string
function M.redact(key)
  if not is_valid_key(key) then
    return ""
  end
  return key:sub(1, KEY_PREFIX_LENGTH) .. "_" .. MARKER
end

return M
