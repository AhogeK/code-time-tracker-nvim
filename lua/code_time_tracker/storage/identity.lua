--- Resolve the local installation's user id from the shared database.
---
--- The resolution order mirrors the JetBrains and VS Code clients: `app_user`
--- first, then legacy ids in `coding_sessions`, and only when both are empty a
--- fresh UUIDv4 persisted in `app_user`.
local M = {}

local connection = require "code_time_tracker.storage.connection"

---@return string
local function now_local()
  return os.date "%Y-%m-%dT%H:%M:%S"
end

---@return string
local function uuid_v4()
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

--- Resolve the local user id, creating it only when the family database has none.
---@param db CttDb
---@return CttResult result
function M.resolve(db)
  local app_user =
    connection.query(db, "SELECT user_id FROM app_user ORDER BY created_at, user_id LIMIT 1")
  if not app_user.ok then
    return app_user
  end
  local first = app_user.rows[1]
  if first and type(first.user_id) == "string" and first.user_id ~= "" then
    return { ok = true, user_id = first.user_id }
  end

  local legacy = connection.query(
    db,
    "SELECT user_id FROM coding_sessions WHERE user_id IS NOT NULL AND user_id <> '' "
      .. "ORDER BY id LIMIT 1"
  )
  if not legacy.ok then
    return legacy
  end
  local legacy_row = legacy.rows[1]
  if legacy_row and type(legacy_row.user_id) == "string" and legacy_row.user_id ~= "" then
    return { ok = true, user_id = legacy_row.user_id }
  end

  local fresh = uuid_v4()
  local inserted = connection.execute(
    db,
    "INSERT OR IGNORE INTO app_user(user_id, created_at) VALUES (?, ?)",
    { fresh, now_local() }
  )
  if not inserted.ok then
    return inserted
  end
  return { ok = true, user_id = fresh }
end

return M
