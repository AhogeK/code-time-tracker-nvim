local connection = require "code_time_tracker.storage.connection"
local config = require "code_time_tracker.config"
local spec_dir = debug.getinfo(1, "S").source:sub(2):match "^(.*/)"
local fixture = dofile(spec_dir .. "schema_fixture.lua")

describe("code_time_tracker.storage.connection", function()
  local db
  local path

  after_each(function()
    fixture.cleanup(db, path)
    db = nil
    path = nil
  end)

  it("shouldFailAndCreateNoFile when opening a missing database file", function()
    local dir = fixture.directory()
    vim.fn.delete(dir, "rf")
    vim.fn.mkdir(dir, "p")
    local missing = dir .. "/missing.db"

    local result = connection.open { path = missing }

    assert.is_false(result.ok)
    assert.is_truthy(result.err)
    assert.are.equal(14, result.code)
    assert.is_nil(vim.uv.fs_stat(missing))
    assert.is_truthy(result.err:find "does not exist", 1, true)
    assert.is_truthy(result.err:find("JetBrains", 1, true))
    fixture.cleanup(nil, missing)
  end)

  it("shouldOpen when the database file exists", function()
    local dir = fixture.directory()
    vim.fn.delete(dir, "rf")
    vim.fn.mkdir(dir, "p")
    path = dir .. "/coding_data.db"
    local file = assert(io.open(path, "w"))
    file:close()

    local result = connection.open { path = path }

    assert.is_true(result.ok, result.err)
    assert.are.equal(path, result.db.path)
    assert.is_not_nil(result.db.handle)
    db = result.db
  end)

  it("shouldReadConfiguredBusyTimeout when the default is used", function()
    db, path = fixture.setup()

    local result = connection.query(db, "PRAGMA busy_timeout")

    assert.is_true(result.ok, result.err)
    assert.are.equal(1000, result.rows[1].timeout)
    assert.are.equal(config.busy_timeout_ms, result.rows[1].timeout)
  end)

  it("shouldReadOverriddenBusyTimeout when busy_timeout_ms is given", function()
    local dir = fixture.directory()
    vim.fn.delete(dir, "rf")
    vim.fn.mkdir(dir, "p")
    path = dir .. "/coding_data.db"
    local file = assert(io.open(path, "w"))
    file:close()

    local opened = connection.open { path = path, busy_timeout_ms = 250 }
    assert.is_true(opened.ok, opened.err)
    db = opened.db

    local result = connection.query(db, "PRAGMA busy_timeout")

    assert.is_true(result.ok, result.err)
    assert.are.equal(250, result.rows[1].timeout)
  end)

  it("shouldMapColumnsByType when a query returns typed columns", function()
    db, path = fixture.setup()

    local result =
      connection.query(db, "SELECT 7 AS int_col, 'hello' AS text_col, NULL AS null_col")

    assert.is_true(result.ok, result.err)
    assert.are.equal(1, #result.rows)
    assert.are.equal(7, result.rows[1].int_col)
    assert.are.equal("hello", result.rows[1].text_col)
    assert.are.equal(vim.NIL, result.rows[1].null_col)
  end)

  it("shouldFilterRows when a query binds a text parameter", function()
    db, path = fixture.setup()

    local hit = connection.query(
      db,
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
      { "app_user" }
    )
    local miss = connection.query(
      db,
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
      { "no_such_table" }
    )

    assert.is_true(hit.ok, hit.err)
    assert.are.equal(1, #hit.rows)
    assert.are.equal("app_user", hit.rows[1].name)
    assert.is_true(miss.ok, miss.err)
    assert.are.equal(0, #miss.rows)
  end)

  it("shouldBindEveryScalarType when parameters are bound", function()
    db, path = fixture.setup()

    local result = connection.query(
      db,
      "SELECT typeof(?) AS text_type, typeof(?) AS int_type, typeof(?) AS real_type, "
        .. "typeof(?) AS bool_type, typeof(?) AS null_type, ? AS int_value",
      { "s", 42, 1.5, true, nil, 42 }
    )

    assert.is_true(result.ok, result.err)
    local row = result.rows[1]
    assert.are.equal("text", row.text_type)
    assert.are.equal("integer", row.int_type)
    assert.are.equal("real", row.real_type)
    assert.are.equal("integer", row.bool_type)
    assert.are.equal("null", row.null_type)
    assert.are.equal(42, row.int_value)
  end)

  it("shouldFailAndExecuteNothing when the parameter count is wrong", function()
    db, path = fixture.setup()

    local result = connection.execute(
      db,
      "INSERT INTO app_user(user_id, created_at) VALUES (?, ?)",
      { "only-one" }
    )
    local count = connection.query(db, "SELECT COUNT(*) AS n FROM app_user")

    assert.is_false(result.ok)
    assert.is_truthy(result.err)
    assert.are.equal(0, count.rows[1].n)
  end)

  it("shouldReturnEmptyTable when a query matches no rows", function()
    db, path = fixture.setup()

    local result = connection.query(db, "SELECT * FROM app_user WHERE user_id = ?", { "absent" })

    assert.is_true(result.ok, result.err)
    assert.is_table(result.rows)
    assert.are.equal(0, #result.rows)
    assert.is_nil(next(result.rows))
  end)

  it("shouldRefuseSharedDatabase when test mode is active", function()
    local shared = config.database_path
    local before = vim.uv.fs_stat(shared)

    local result = connection.open { path = shared }

    assert.is_false(result.ok)
    assert.is_truthy(result.err)
    assert.is_truthy(result.err:lower():find("test", 1, true))
    local after = vim.uv.fs_stat(shared)
    if before then
      assert.are.equal(before.size, after.size)
      assert.are.equal(before.mtime.sec, after.mtime.sec)
    else
      assert.is_nil(after)
    end
  end)

  it("shouldResolveToTempDirectory when test mode is active", function()
    local tmp = os.getenv "TMPDIR" or "/tmp"
    local expected = tmp .. "/code-time-tracker-test-" .. vim.fn.getpid() .. "/coding_data.db"

    local resolved = connection.resolve_path()

    assert.are.equal(expected, resolved)
    assert.are_not.equal(config.database_path, resolved)
  end)

  it("shouldPreferExplicitPath when opts.path is given", function()
    assert.are.equal("/tmp/explicit.db", connection.resolve_path { path = "/tmp/explicit.db" })
  end)

  it("shouldDegradeWithoutRaising when the sqlite library cannot be loaded", function()
    local ffi = require "ffi"
    local real_load = ffi.load
    ffi.load = function(name)
      error("simulated missing library: " .. name)
    end

    local previous_module = package.loaded["code_time_tracker.storage.connection"]
    package.loaded["code_time_tracker.storage.connection"] = nil
    local ok_require, fresh = pcall(require, "code_time_tracker.storage.connection")
    package.loaded["code_time_tracker.storage.connection"] = previous_module
    assert.is_true(ok_require, fresh)

    local fake_db = { handle = {}, path = "/tmp/unused.db" }
    local open_ok, opened = pcall(fresh.open, { path = fixture.directory() .. "/unused.db" })
    local query_ok, queried = pcall(fresh.query, fake_db, "SELECT 1")
    local execute_ok, executed = pcall(fresh.execute, fake_db, "SELECT 1")
    ffi.load = real_load

    assert.is_true(open_ok, opened)
    assert.is_true(query_ok, queried)
    assert.is_true(execute_ok, executed)
    for _, result in ipairs { opened, queried, executed } do
      assert.is_false(result.ok)
      assert.is_truthy(result.err)
      assert.is_truthy(result.err:find("sqlite3", 1, true))
    end
  end)
end)
