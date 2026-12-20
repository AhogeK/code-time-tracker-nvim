-- Temporary database fixture for the storage specs.
--
-- The DDL is a verbatim copy of the owner's schema from the JetBrains plugin
-- (`MigrationManager.kt`) and only ever runs against a temporary database under
-- the test directory. The shared family database is never touched.

local connection = require "code_time_tracker.storage.connection"

local M = {}

local DDL = {
  [[
CREATE TABLE IF NOT EXISTS coding_sessions (
    id INTEGER PRIMARY KEY AUTOINCREMENT,

    session_uuid TEXT NOT NULL UNIQUE,

    user_id TEXT NOT NULL,

    project_name TEXT NOT NULL,

    language TEXT NOT NULL,

    platform TEXT NOT NULL,

    ide_name TEXT NOT NULL,

    ide_version TEXT,

    start_time TEXT NOT NULL,

    end_time TEXT NOT NULL,

    last_modified TEXT NOT NULL,

    is_deleted INTEGER NOT NULL DEFAULT 0,

    is_synced INTEGER NOT NULL DEFAULT 0,

    synced_at TEXT,

    sync_version INTEGER NOT NULL DEFAULT 0,

    owner_user_id TEXT
);
]],
  [[
CREATE TABLE IF NOT EXISTS app_user (
    user_id TEXT NOT NULL PRIMARY KEY,
    created_at TEXT NOT NULL
);
]],
  [[
CREATE TABLE IF NOT EXISTS sync_cursor (
    user_id TEXT NOT NULL,
    device_id TEXT NOT NULL,
    last_pulled_change_id INTEGER NOT NULL DEFAULT 0,
    last_push_at TEXT,
    last_sync_at TEXT,
    updated_at TEXT NOT NULL,
    PRIMARY KEY (user_id, device_id)
);
]],
  [[
CREATE UNIQUE INDEX IF NOT EXISTS idx_session_uuid
ON coding_sessions(session_uuid)
]],
  [[
CREATE INDEX IF NOT EXISTS idx_sessions_time_range
ON coding_sessions(is_deleted, start_time, end_time)
]],
  [[
CREATE INDEX IF NOT EXISTS idx_sessions_min_time
ON coding_sessions(is_deleted, start_time)
]],
  [[
CREATE INDEX IF NOT EXISTS idx_sessions_sync_state
ON coding_sessions(is_synced, last_modified)
]],
}

--- The temporary test directory of this Neovim process.
---@return string
function M.directory()
  return (os.getenv "TMPDIR" or "/tmp") .. "/code-time-tracker-test-" .. vim.fn.getpid()
end

--- Create a fresh temporary database with the owner's schema.
---@return CttDb db
---@return string path
function M.setup()
  local dir = M.directory()
  vim.fn.delete(dir, "rf")
  vim.fn.mkdir(dir, "p")
  local path = dir .. "/coding_data.db"
  local file = assert(io.open(path, "w"))
  file:close()

  local opened = connection.open { path = path }
  assert.is_true(opened.ok, opened.err)
  for _, sql in ipairs(DDL) do
    local executed = connection.execute(opened.db, sql)
    assert.is_true(executed.ok, executed.err)
  end
  return opened.db, path
end

--- Close the connection and remove the temporary directory.
---@param db? CttDb
---@param path? string
function M.cleanup(db, path)
  if db then
    connection.close(db)
  end
  local dir = path and path:match "^(.*)/[^/]+$" or M.directory()
  vim.fn.delete(dir, "rf")
end

return M
