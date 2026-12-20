local errors = require "code_time_tracker.storage.errors"
local connection = require "code_time_tracker.storage.connection"
local spec_dir = debug.getinfo(1, "S").source:sub(2):match "^(.*/)"
local fixture = dofile(spec_dir .. "schema_fixture.lua")

describe("code_time_tracker.storage.errors", function()
  it("shouldClassifyRetryable when the code is SQLITE_BUSY", function()
    assert.are.equal(errors.RETRYABLE, errors.classify(5))
  end)

  it("shouldClassifyRetryable when the code is SQLITE_LOCKED", function()
    assert.are.equal(errors.RETRYABLE, errors.classify(6))
  end)

  it("shouldClassifyDegrade when the code is SQLITE_CANTOPEN", function()
    assert.are.equal(errors.DEGRADE, errors.classify(14))
  end)

  it("shouldClassifyFatal when the code is a constraint error", function()
    assert.are.equal(errors.FATAL, errors.classify(19))
    assert.are.equal(errors.FATAL, errors.classify(2067))
  end)

  it("shouldClassifyFatal when the code is unknown", function()
    assert.are.equal(errors.FATAL, errors.classify(1))
    assert.are.equal(errors.FATAL, errors.classify(9999))
  end)

  it("shouldClassifyByPrimaryCode when an extended busy code is given", function()
    assert.are.equal(errors.RETRYABLE, errors.classify(5 + 2 * 256))
  end)

  it("shouldReportBusy when the code is 5 or 6", function()
    assert.is_true(errors.is_busy(5))
    assert.is_true(errors.is_busy(6))
    assert.is_true(errors.is_busy(517))
    assert.is_false(errors.is_busy(14))
    assert.is_false(errors.is_busy(19))
    assert.is_false(errors.is_busy(0))
  end)

  it("shouldReturnBusyOnce when the database is locked by another connection", function()
    local db, path = fixture.setup()
    local other_result = connection.open { path = path, busy_timeout_ms = 50 }
    assert.is_true(other_result.ok, other_result.err)
    local other = other_result.db

    local timeout = connection.execute(db, "PRAGMA busy_timeout = 50")
    assert.is_true(timeout.ok, timeout.err)
    local locked = connection.execute(other, "BEGIN EXCLUSIVE")
    assert.is_true(locked.ok, locked.err)

    local calls = 0
    local function counted_execute(...)
      calls = calls + 1
      return connection.execute(...)
    end
    local result = counted_execute(
      db,
      "INSERT INTO app_user(user_id, created_at) VALUES (?, ?)",
      { "user", "2026-01-01T00:00:00" }
    )

    connection.execute(other, "ROLLBACK")
    connection.close(other)
    fixture.cleanup(db, path)

    assert.is_false(result.ok)
    assert.is_number(result.code)
    assert.is_true(errors.is_busy(result.code))
    assert.are.equal(errors.RETRYABLE, errors.classify(result.code))
    assert.are.equal(1, calls)
  end)
end)
