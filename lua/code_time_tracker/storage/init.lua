--- Storage domain facade: connection, sessions, identity, sync cursor and the
--- server's language vocabulary mirror.
local M = {}

M.connection = require "code_time_tracker.storage.connection"
M.errors = require "code_time_tracker.storage.errors"
M.sessions = require "code_time_tracker.storage.sessions"
M.identity = require "code_time_tracker.storage.identity"
M.cursor = require "code_time_tracker.storage.cursor"
M.language = require "code_time_tracker.storage.language"

local REQUIRED_TABLES = { "coding_sessions", "app_user", "sync_cursor" }
local REQUIRED_COLUMNS = {
  "id",
  "session_uuid",
  "user_id",
  "project_name",
  "language",
  "platform",
  "ide_name",
  "ide_version",
  "start_time",
  "end_time",
  "last_modified",
  "is_deleted",
  "is_synced",
  "synced_at",
  "sync_version",
  "owner_user_id",
}

---@param opts? { path?: string, busy_timeout_ms?: integer }
---@return CttResult result
function M.open(opts)
  return M.connection.open(opts)
end

---@param db CttDb
function M.close(db)
  M.connection.close(db)
end

--- Check the shared database against the schema this client needs.
---@param db CttDb
---@return { ok: boolean, missing_tables?: string[], missing_columns?: string[] }
function M.check_schema(db)
  local missing_tables = {}
  local missing_columns = {}

  local tables = M.connection.query(db, "SELECT name FROM sqlite_master WHERE type = 'table'")
  local present_tables = {}
  if tables.ok then
    for _, row in ipairs(tables.rows) do
      present_tables[row.name] = true
    end
  end
  for _, name in ipairs(REQUIRED_TABLES) do
    if not present_tables[name] then
      missing_tables[#missing_tables + 1] = name
    end
  end

  local present_columns = {}
  if present_tables.coding_sessions then
    local columns = M.connection.query(db, "PRAGMA table_info(coding_sessions)")
    if columns.ok then
      for _, row in ipairs(columns.rows) do
        present_columns[row.name] = true
      end
    end
  end
  for _, name in ipairs(REQUIRED_COLUMNS) do
    if not present_columns[name] then
      missing_columns[#missing_columns + 1] = name
    end
  end

  return {
    ok = #missing_tables == 0 and #missing_columns == 0,
    missing_tables = missing_tables,
    missing_columns = missing_columns,
  }
end

return M
