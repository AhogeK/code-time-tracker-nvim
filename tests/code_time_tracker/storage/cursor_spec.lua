local cursor = require "code_time_tracker.storage.cursor"
local connection = require "code_time_tracker.storage.connection"
local spec_dir = debug.getinfo(1, "S").source:sub(2):match "^(.*/)"
local fixture = dofile(spec_dir .. "schema_fixture.lua")

describe("code_time_tracker.storage.cursor", function()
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

  it("shouldReturnZero when the device has no cursor row", function()
    local result = cursor.get_pull_cursor(db, "unknown-device")

    assert.is_true(result.ok, result.err)
    assert.are.equal(0, result.changes)
  end)

  it("shouldReadBackTheCursor when it is set", function()
    local written = cursor.set_pull_cursor(db, "user-1", "device-1", 42)
    assert.is_true(written.ok, written.err)

    local read = cursor.get_pull_cursor(db, "device-1")

    assert.is_true(read.ok, read.err)
    assert.are.equal(42, read.changes)
    local row = connection.query(
      db,
      "SELECT last_pulled_change_id, updated_at FROM sync_cursor WHERE device_id = ?",
      { "device-1" }
    )
    assert.are.equal(1, #row.rows)
    assert.is_truthy(row.rows[1].updated_at:match "^%d%d%d%d%-%d%d%-%d%dT%d%d:%d%d:%d%d$")
  end)

  it("shouldNotMoveBackwards when a smaller change id is set", function()
    assert.is_true(cursor.set_pull_cursor(db, "user-1", "device-1", 42).ok)
    assert.is_true(cursor.set_pull_cursor(db, "user-1", "device-1", 10).ok)

    local read = cursor.get_pull_cursor(db, "device-1")

    assert.is_true(read.ok, read.err)
    assert.are.equal(42, read.changes)
  end)

  it("shouldWriteLastSyncAt when set_last_sync_at is called", function()
    local written = cursor.set_last_sync_at(db, "user-1", "device-1")
    assert.is_true(written.ok, written.err)

    local row = connection.query(
      db,
      "SELECT last_sync_at, updated_at FROM sync_cursor WHERE user_id = ? AND device_id = ?",
      { "user-1", "device-1" }
    )
    assert.are.equal(1, #row.rows)
    assert.is_truthy(row.rows[1].last_sync_at:match "^%d%d%d%d%-%d%d%-%d%dT%d%d:%d%d:%d%d$")
    assert.is_truthy(row.rows[1].updated_at:match "^%d%d%d%d%-%d%d%-%d%dT%d%d:%d%d:%d%d$")
  end)
end)
