--- SQLite access for the shared session database, through LuaJIT's FFI.
---
--- The plugin never owns the shared schema: it opens the existing database
--- read/write, never with `SQLITE_OPEN_CREATE`, and never runs DDL against it.
local M = {}

local ffi = require "ffi"

ffi.cdef [[
typedef struct sqlite3 sqlite3;
typedef struct sqlite3_stmt sqlite3_stmt;
typedef void (*sqlite3_destructor_type)(void *);

int sqlite3_open_v2(const char *filename, sqlite3 **ppDb, int flags, const char *zVfs);
int sqlite3_close_v2(sqlite3 *db);
int sqlite3_busy_timeout(sqlite3 *db, int ms);
const char *sqlite3_errmsg(sqlite3 *db);
int sqlite3_extended_errcode(sqlite3 *db);
int sqlite3_prepare_v2(
  sqlite3 *db,
  const char *zSql,
  int nByte,
  sqlite3_stmt **ppStmt,
  const char **pzTail
);
int sqlite3_step(sqlite3_stmt *pStmt);
int sqlite3_finalize(sqlite3_stmt *pStmt);
int sqlite3_bind_parameter_count(sqlite3_stmt *pStmt);
int sqlite3_bind_null(sqlite3_stmt *pStmt, int index);
int sqlite3_bind_int64(sqlite3_stmt *pStmt, int index, long long value);
int sqlite3_bind_double(sqlite3_stmt *pStmt, int index, double value);
int sqlite3_bind_text(
  sqlite3_stmt *pStmt,
  int index,
  const char *value,
  int length,
  sqlite3_destructor_type destructor
);
int sqlite3_column_count(sqlite3_stmt *pStmt);
const char *sqlite3_column_name(sqlite3_stmt *pStmt, int index);
int sqlite3_column_type(sqlite3_stmt *pStmt, int index);
long long sqlite3_column_int64(sqlite3_stmt *pStmt, int index);
double sqlite3_column_double(sqlite3_stmt *pStmt, int index);
const char *sqlite3_column_text(sqlite3_stmt *pStmt, int index);
int sqlite3_column_bytes(sqlite3_stmt *pStmt, int index);
int sqlite3_changes(sqlite3 *db);
]]

local SQLITE_OK = 0
local SQLITE_ROW = 100
local SQLITE_DONE = 101
local SQLITE_MISUSE = 21

local SQLITE_INTEGER = 1
local SQLITE_FLOAT = 2
local SQLITE_TEXT = 3
local SQLITE_BLOB = 4

local SQLITE_OPEN_READWRITE = 0x00000002
local SQLITE_OPEN_FULLMUTEX = 0x00010000

local LIBRARY_NAMES = {
  "sqlite3",
  "libsqlite3.dylib",
  "libsqlite3.so.0",
  "libsqlite3.so",
  "winsqlite3.dll",
  "sqlite3.dll",
  "/usr/lib/libsqlite3.dylib",
  "/usr/lib/x86_64-linux-gnu/libsqlite3.so.0",
}

local library = nil
local library_error = nil
local library_attempted = false

local SQLITE_TRANSIENT = ffi.cast("sqlite3_destructor_type", -1)

---@return boolean loaded
local function ensure_library()
  if library_attempted then
    return library ~= nil
  end
  library_attempted = true
  local errors = {}
  for _, name in ipairs(LIBRARY_NAMES) do
    local ok, loaded = pcall(ffi.load, name)
    if ok then
      library = loaded
      return true
    end
    errors[#errors + 1] = name .. ": " .. tostring(loaded)
  end
  library_error = "failed to load the sqlite3 library (" .. table.concat(errors, "; ") .. ")"
  return false
end

---@param handle userdata
---@return string message
---@return integer code
local function last_error(handle)
  local code = tonumber(library.sqlite3_extended_errcode(handle))
  local message = ffi.string(library.sqlite3_errmsg(handle))
  return message, code
end

---@class CttDb
---@field handle userdata
---@field path string

---@class CttResult
---@field ok boolean
---@field err? string
---@field code? integer
---@field changes? integer
---@field rows? table[]
---@field db? CttDb
---@field user_id? string

--- Resolve the path of the shared session database.
---@param opts? { path?: string }
---@return string path
function M.resolve_path(opts)
  if opts and opts.path then
    return opts.path
  end
  if vim.env.CTT_TEST_MODE == "1" then
    return (os.getenv "TMPDIR" or "/tmp")
      .. "/code-time-tracker-test-"
      .. vim.fn.getpid()
      .. "/coding_data.db"
  end
  return require("code_time_tracker.config").database_path
end

--- Open the shared session database. Never creates the file.
---@param opts? { path?: string, busy_timeout_ms?: integer }
---@return CttResult result
function M.open(opts)
  opts = opts or {}
  local path = M.resolve_path(opts)

  if vim.env.CTT_TEST_MODE == "1" then
    local shared = require("code_time_tracker.config").database_path
    if path == shared then
      return {
        ok = false,
        err = "test-mode guard: refusing to open the shared database at " .. path,
      }
    end
  end

  if not ensure_library() then
    return { ok = false, err = library_error }
  end

  local out = ffi.new "sqlite3 *[1]"
  local flags = SQLITE_OPEN_READWRITE + SQLITE_OPEN_FULLMUTEX
  local rc = tonumber(library.sqlite3_open_v2(path, out, flags, nil))
  local handle = out[0]
  if rc ~= SQLITE_OK then
    local message
    if rc == 14 then
      message = string.format(
        "shared database does not exist at %s; the JetBrains plugin creates it — "
          .. "open the JetBrains plugin once",
        path
      )
    elseif handle ~= nil then
      message = ffi.string(library.sqlite3_errmsg(handle))
    else
      message = "sqlite3_open_v2 failed with code " .. rc
    end
    if handle ~= nil then
      library.sqlite3_close_v2(handle)
    end
    return { ok = false, err = message, code = rc }
  end

  local timeout = opts.busy_timeout_ms or require("code_time_tracker.config").busy_timeout_ms
  library.sqlite3_busy_timeout(handle, timeout)
  return { ok = true, db = { handle = handle, path = path } }
end

---@param statement userdata
---@param params? table
---@return string? err
---@return integer? code
local function bind_params(statement, params)
  local expected = tonumber(library.sqlite3_bind_parameter_count(statement))
  local supplied = params and #params or 0
  if expected ~= supplied then
    return string.format(
      "parameter count mismatch: statement expects %d, got %d",
      expected,
      supplied
    ),
      SQLITE_MISUSE
  end

  for index = 1, expected do
    local value = params[index]
    local rc
    local value_type = type(value)
    if value == nil then
      rc = library.sqlite3_bind_null(statement, index)
    elseif value_type == "string" then
      rc = library.sqlite3_bind_text(statement, index, value, #value, SQLITE_TRANSIENT)
    elseif value_type == "number" then
      if value == math.floor(value) then
        rc = library.sqlite3_bind_int64(statement, index, value)
      else
        rc = library.sqlite3_bind_double(statement, index, value)
      end
    elseif value_type == "boolean" then
      rc = library.sqlite3_bind_int64(statement, index, value and 1 or 0)
    else
      return string.format("unsupported parameter type at index %d: %s", index, value_type),
        SQLITE_MISUSE
    end
    if rc ~= SQLITE_OK then
      return string.format("failed to bind parameter %d (code %d)", index, rc), rc
    end
  end
  return nil
end

---@param db CttDb
---@param sql string
---@param params? table
---@param mode string
---@return CttResult result
local function run(db, sql, params, mode)
  if not ensure_library() then
    return { ok = false, err = library_error }
  end
  if type(db) ~= "table" or db.handle == nil then
    return { ok = false, err = "database connection is not open" }
  end

  local statement_ptr = ffi.new "sqlite3_stmt *[1]"
  local rc = tonumber(library.sqlite3_prepare_v2(db.handle, sql, -1, statement_ptr, nil))
  if rc ~= SQLITE_OK then
    local message, code = last_error(db.handle)
    return { ok = false, err = message, code = code }
  end

  local statement = statement_ptr[0]
  local bind_err, bind_code = bind_params(statement, params)
  if bind_err then
    library.sqlite3_finalize(statement)
    return { ok = false, err = bind_err, code = bind_code }
  end

  if mode == "execute" then
    rc = tonumber(library.sqlite3_step(statement))
    if rc ~= SQLITE_DONE and rc ~= SQLITE_ROW then
      local message, code = last_error(db.handle)
      library.sqlite3_finalize(statement)
      return { ok = false, err = message, code = code }
    end
    library.sqlite3_finalize(statement)
    return { ok = true, changes = tonumber(library.sqlite3_changes(db.handle)) }
  end

  local columns = tonumber(library.sqlite3_column_count(statement))
  local names = {}
  for index = 0, columns - 1 do
    names[index] = ffi.string(library.sqlite3_column_name(statement, index))
  end

  local rows = {}
  while true do
    rc = tonumber(library.sqlite3_step(statement))
    if rc == SQLITE_ROW then
      local row = {}
      for index = 0, columns - 1 do
        local column_type = tonumber(library.sqlite3_column_type(statement, index))
        local value
        if column_type == SQLITE_INTEGER then
          value = tonumber(library.sqlite3_column_int64(statement, index))
        elseif column_type == SQLITE_FLOAT then
          value = tonumber(library.sqlite3_column_double(statement, index))
        elseif column_type == SQLITE_TEXT or column_type == SQLITE_BLOB then
          local pointer = library.sqlite3_column_text(statement, index)
          local length = tonumber(library.sqlite3_column_bytes(statement, index))
          value = pointer ~= nil and ffi.string(pointer, length) or ""
        else
          value = vim.NIL
        end
        row[names[index]] = value
      end
      rows[#rows + 1] = row
    elseif rc == SQLITE_DONE then
      break
    else
      local message, code = last_error(db.handle)
      library.sqlite3_finalize(statement)
      return { ok = false, err = message, code = code }
    end
  end

  library.sqlite3_finalize(statement)
  return { ok = true, rows = rows }
end

--- Run a query; every row comes back as a map of column name to value.
---@param db CttDb
---@param sql string
---@param params? table
---@return CttResult result
function M.query(db, sql, params)
  return run(db, sql, params, "query")
end

--- Run a statement that changes rows.
---@param db CttDb
---@param sql string
---@param params? table
---@return CttResult result
function M.execute(db, sql, params)
  return run(db, sql, params, "execute")
end

--- Close the connection.
---@param db CttDb
function M.close(db)
  if type(db) ~= "table" or db.handle == nil then
    return
  end
  if ensure_library() then
    library.sqlite3_close_v2(db.handle)
  end
  db.handle = nil
end

return M
