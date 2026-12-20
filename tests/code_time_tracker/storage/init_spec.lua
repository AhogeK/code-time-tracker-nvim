local storage = require "code_time_tracker.storage"
local connection = require "code_time_tracker.storage.connection"
local spec_dir = debug.getinfo(1, "S").source:sub(2):match "^(.*/)"
local fixture = dofile(spec_dir .. "schema_fixture.lua")

describe("code_time_tracker.storage", function()
  local db
  local path

  before_each(function()
    db, path = fixture.setup()
  end)

  after_each(function()
    fixture.cleanup(db, path)
    db = nil
    path = nil
  end)

  it("shouldReportOk when the fixture has the full schema", function()
    local result = storage.check_schema(db)

    assert.is_true(result.ok)
    assert.are.same({}, result.missing_tables)
    assert.are.same({}, result.missing_columns)
  end)

  it("shouldReportMissing when a table and a column are absent", function()
    assert.is_true(connection.execute(db, "DROP TABLE sync_cursor").ok)
    assert.is_true(
      connection.execute(db, "ALTER TABLE coding_sessions DROP COLUMN owner_user_id").ok
    )

    local result = storage.check_schema(db)

    assert.is_false(result.ok)
    assert.are.same({ "sync_cursor" }, result.missing_tables)
    assert.are.same({ "owner_user_id" }, result.missing_columns)
  end)

  it("shouldReportMissing when coding_sessions is absent", function()
    assert.is_true(connection.execute(db, "DROP TABLE coding_sessions").ok)

    local result = storage.check_schema(db)

    assert.is_false(result.ok)
    assert.is_true(vim.tbl_contains(result.missing_tables, "coding_sessions"))
    assert.is_true(vim.tbl_contains(result.missing_columns, "owner_user_id"))
  end)
end)
