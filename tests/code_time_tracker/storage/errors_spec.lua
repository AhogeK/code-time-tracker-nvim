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
    local ffi = require "ffi"
    local db, path = fixture.setup()
    local other_result = connection.open { path = path, busy_timeout_ms = 50 }
    assert.is_true(other_result.ok, other_result.err)
    local other = other_result.db

    local timeout = connection.execute(db, "PRAGMA busy_timeout = 50")
    assert.is_true(timeout.ok, timeout.err)
    local locked = connection.execute(other, "BEGIN EXCLUSIVE")
    assert.is_true(locked.ok, locked.err)

    local counts = { prepare = 0, step = 0 }
    local real_load = ffi.load
    ffi.load = function(name)
      local real = real_load(name)
      local proxy = {}
      setmetatable(proxy, {
        __index = function(_, key)
          if key == "sqlite3_prepare_v2" or key == "sqlite3_step" then
            local counter = key == "sqlite3_prepare_v2" and "prepare" or "step"
            return function(...)
              counts[counter] = counts[counter] + 1
              return real[key](...)
            end
          end
          return real[key]
        end,
      })
      return proxy
    end

    local previous_module = package.loaded["code_time_tracker.storage.connection"]
    package.loaded["code_time_tracker.storage.connection"] = nil
    local fresh_connection = require "code_time_tracker.storage.connection"
    package.loaded["code_time_tracker.storage.connection"] = previous_module

    local result = fresh_connection.execute(
      db,
      "INSERT INTO app_user(user_id, created_at) VALUES (?, ?)",
      { "user", "2026-01-01T00:00:00" }
    )
    ffi.load = real_load

    connection.execute(other, "ROLLBACK")
    connection.close(other)
    fixture.cleanup(db, path)

    assert.is_false(result.ok)
    assert.is_number(result.code)
    assert.is_true(errors.is_busy(result.code))
    assert.are.equal(errors.RETRYABLE, errors.classify(result.code))
    assert.are.equal(1, counts.prepare)
    assert.is_true(counts.step <= 1)
    assert.is_true(counts.prepare + counts.step >= 1)
  end)
end)
