--- HTTP transport seam for the sync client.
---
--- The default transport shells out to the system `curl` through `vim.system`
--- (no runtime Lua dependency, no hand-written TLS stack). Tests replace it
--- through `set_transport` so no test opens a socket except the explicit
--- loopback end-to-end test.
local M = {}

---@class CttHttpRequest
---@field method string
---@field url string
---@field headers table<string, string>
---@field body? string

---@class CttHttpResponse
---@field status integer
---@field body string
---@field headers table<string, string>
---@field err? string

local CURL_NOT_FOUND =
  "`curl` was not found on PATH — sync needs it to reach the server; install curl or disable sync"

--- Sort header names so the curl argument vector is deterministic.
---@param headers table<string, string>
---@return string[]
local function sorted_keys(headers)
  local keys = {}
  for name in pairs(headers or {}) do
    keys[#keys + 1] = name
  end
  table.sort(keys)
  return keys
end

--- The default transport: one `curl` invocation per request.
---@param req CttHttpRequest
---@return CttHttpResponse
local function default_transport(req)
  local curl = vim.fn.exepath "curl"
  if curl == "" then
    return { status = 0, body = "", headers = {}, err = CURL_NOT_FOUND }
  end

  local args = {
    curl,
    "--silent",
    "--show-error",
    "--max-time",
    "30",
    "--request",
    req.method,
  }
  for _, name in ipairs(sorted_keys(req.headers)) do
    args[#args + 1] = "--header"
    args[#args + 1] = name .. ": " .. req.headers[name]
  end
  if req.body ~= nil then
    args[#args + 1] = "--data-binary"
    args[#args + 1] = "@-"
  end
  args[#args + 1] = "--write-out"
  args[#args + 1] = "\n%{http_code}"
  args[#args + 1] = req.url

  local result = vim.system(args, { text = true, stdin = req.body }):wait()
  if result.code ~= 0 then
    local stderr = (result.stderr or ""):gsub("%s+$", "")
    if stderr == "" then
      stderr = "curl exited with code " .. tostring(result.code)
    end
    return { status = 0, body = "", headers = {}, err = stderr }
  end

  local stdout = result.stdout or ""
  local body, status_text = stdout:match "^(.*)\n(%d%d%d)$"
  local status = tonumber(status_text)
  if not status then
    return {
      status = 0,
      body = "",
      headers = {},
      err = "could not read the HTTP status from the curl response",
    }
  end
  return { status = status, body = body or "", headers = {} }
end

local transport = default_transport

--- Send one request.
---@param req CttHttpRequest
---@return CttHttpResponse
function M.request(req)
  return transport(req)
end

--- Replace the transport (tests inject a fake here; nil restores curl).
---@param next_transport fun(req: CttHttpRequest): CttHttpResponse?
function M.set_transport(next_transport)
  if next_transport == nil then
    transport = default_transport
  else
    transport = next_transport
  end
end

return M
