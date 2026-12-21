--- Read and write session rows in the shared `coding_sessions` table.
---
--- The table is owned by the JetBrains plugin; this module only inserts and
--- reads rows using the family's column set and timestamp format.
local M = {}

local connection = require "code_time_tracker.storage.connection"
local clock = require "code_time_tracker.clock"

local INSERT_SQL = [[
INSERT OR IGNORE INTO coding_sessions(
    session_uuid, user_id, project_name, language, platform, ide_name, ide_version,
    start_time, end_time, last_modified, is_synced, synced_at, sync_version
) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0, NULL, 0)
]]

local REQUIRED_FIELDS = {
  "session_uuid",
  "user_id",
  "project_name",
  "language",
  "platform",
  "ide_name",
  "start_time",
  "end_time",
}

--- The current local time in the family's `ISO_LOCAL_DATE_TIME` form.
---@return string
local function now_local()
  return clock.now_timestamp()
end

---@class CttSessionRow
---@field session_uuid string
---@field user_id string
---@field project_name string
---@field language string
---@field platform string
---@field ide_name string
---@field ide_version? string
---@field start_time string
---@field end_time string

--- Insert one session row.
---@param db CttDb
---@param row CttSessionRow
---@return CttResult result
function M.insert(db, row)
  for _, field in ipairs(REQUIRED_FIELDS) do
    local value = row[field]
    local valid
    if field == "language" then
      valid = type(value) == "string"
    else
      valid = type(value) == "string" and value ~= ""
    end
    if not valid then
      return { ok = false, err = "missing required field: " .. field }
    end
  end

  local result = connection.execute(db, INSERT_SQL, {
    row.session_uuid,
    row.user_id,
    row.project_name,
    row.language,
    row.platform,
    row.ide_name,
    row.ide_version,
    row.start_time,
    row.end_time,
    now_local(),
  })
  if not result.ok then
    return result
  end
  if result.changes == 0 then
    local existing = connection.query(
      db,
      "SELECT session_uuid FROM coding_sessions WHERE session_uuid = ? LIMIT 1",
      { row.session_uuid }
    )
    if not existing.ok then
      return existing
    end
    if #existing.rows > 0 then
      return { ok = true, changes = 0 }
    end
    return {
      ok = false,
      err = "insert was skipped without inserting a row or matching a duplicate: "
        .. row.session_uuid,
      code = 19,
    }
  end
  return result
end

--- Read sessions, newest last.
---@param db CttDb
---@param opts? { start?: string, end?: string, limit?: integer }
---@return CttResult result
function M.list(db, opts)
  opts = opts or {}
  local clauses = { "is_deleted = 0" }
  local params = {}
  if opts.start then
    clauses[#clauses + 1] = "end_time > ?"
    params[#params + 1] = opts.start
  end
  if opts["end"] then
    clauses[#clauses + 1] = "start_time < ?"
    params[#params + 1] = opts["end"]
  end
  local sql = "SELECT * FROM coding_sessions WHERE "
    .. table.concat(clauses, " AND ")
    .. " ORDER BY start_time"
  if opts.limit then
    sql = sql .. " LIMIT ?"
    params[#params + 1] = opts.limit
  end
  return connection.query(db, sql, params)
end

--- Read the rows that have not been synced yet (the push set).
---@param db CttDb
---@param opts? { limit?: integer }
---@return CttResult result
function M.list_dirty(db, opts)
  opts = opts or {}
  local sql =
    "SELECT * FROM coding_sessions WHERE is_synced = 0 AND is_deleted = 0 ORDER BY start_time"
  local params = {}
  if opts.limit then
    sql = sql .. " LIMIT ?"
    params[#params + 1] = opts.limit
  end
  return connection.query(db, sql, params)
end

return M
