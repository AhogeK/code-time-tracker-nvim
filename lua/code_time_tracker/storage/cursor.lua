--- The per-device sync cursor stored in the shared `sync_cursor` table.
local M = {}

local connection = require "code_time_tracker.storage.connection"
local clock = require "code_time_tracker.clock"

local SET_PULL_CURSOR_SQL = [[
INSERT INTO sync_cursor(user_id, device_id, last_pulled_change_id, updated_at)
VALUES (?, ?, ?, ?)
ON CONFLICT(user_id, device_id) DO UPDATE SET
  last_pulled_change_id = MAX(last_pulled_change_id, excluded.last_pulled_change_id),
  updated_at = excluded.updated_at
]]

local SET_LAST_SYNC_AT_SQL = [[
INSERT INTO sync_cursor(user_id, device_id, last_sync_at, updated_at)
VALUES (?, ?, ?, ?)
ON CONFLICT(user_id, device_id) DO UPDATE SET
  last_sync_at = excluded.last_sync_at,
  updated_at = excluded.updated_at
]]

---@return string
local function now_local()
  return clock.now_timestamp()
end

--- Read the pull cursor for a device.
---@param db CttDb
---@param device_id string
---@return CttResult result
function M.get_pull_cursor(db, device_id)
  local result = connection.query(
    db,
    "SELECT last_pulled_change_id FROM sync_cursor WHERE device_id = ?",
    { device_id }
  )
  if not result.ok then
    return result
  end
  local row = result.rows[1]
  local cursor = 0
  if row and type(row.last_pulled_change_id) == "number" then
    cursor = row.last_pulled_change_id
  end
  return { ok = true, changes = cursor }
end

--- Advance the pull cursor; never moves it backwards.
---@param db CttDb
---@param user_id string
---@param device_id string
---@param change_id integer
---@return CttResult result
function M.set_pull_cursor(db, user_id, device_id, change_id)
  return connection.execute(db, SET_PULL_CURSOR_SQL, {
    user_id,
    device_id,
    change_id,
    now_local(),
  })
end

--- Record the time of the last completed sync round.
---@param db CttDb
---@param user_id string
---@param device_id string
---@return CttResult result
function M.set_last_sync_at(db, user_id, device_id)
  local now = now_local()
  return connection.execute(db, SET_LAST_SYNC_AT_SQL, { user_id, device_id, now, now })
end

return M
