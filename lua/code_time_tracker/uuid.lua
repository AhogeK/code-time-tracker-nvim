--- UUIDv4 generation for session identifiers.
local M = {}

--- Generate a random UUIDv4 string.
---@return string uuid
function M.v4()
  local bytes = { vim.uv.random(16):byte(1, 16) }
  bytes[7] = bytes[7] % 16 + 0x40
  bytes[9] = bytes[9] % 64 + 0x80
  local hex = {}
  for index = 1, 16 do
    hex[index] = string.format("%02x", bytes[index])
  end
  return table.concat(hex, "", 1, 4)
    .. "-"
    .. table.concat(hex, "", 5, 6)
    .. "-"
    .. table.concat(hex, "", 7, 8)
    .. "-"
    .. table.concat(hex, "", 9, 10)
    .. "-"
    .. table.concat(hex, "", 11, 16)
end

return M
