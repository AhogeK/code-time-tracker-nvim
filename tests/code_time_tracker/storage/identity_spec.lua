local identity = require "code_time_tracker.storage.identity"
local sessions = require "code_time_tracker.storage.sessions"
local connection = require "code_time_tracker.storage.connection"
local spec_dir = debug.getinfo(1, "S").source:sub(2):match "^(.*/)"
local fixture = dofile(spec_dir .. "schema_fixture.lua")

local HEX8 = string.rep("[0-9a-f]", 8)
local HEX4 = string.rep("[0-9a-f]", 4)
local HEX3 = string.rep("[0-9a-f]", 3)
local HEX12 = string.rep("[0-9a-f]", 12)
local UUID_V4_PATTERN = "^"
  .. HEX8
  .. "%-"
  .. HEX4
  .. "%-4"
  .. HEX3
  .. "%-[89ab]"
  .. HEX3
  .. "%-"
  .. HEX12
  .. "$"

describe("code_time_tracker.storage.identity", function()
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

  it("shouldReturnAppUserRow when app_user has a row", function()
    connection.execute(
      db,
      "INSERT INTO app_user(user_id, created_at) VALUES (?, ?)",
      { "app-user-id", "2026-01-01T00:00:00" }
    )

    local result = identity.resolve(db)

    assert.is_true(result.ok, result.err)
    assert.are.equal("app-user-id", result.user_id)
  end)

  it("shouldWriteNoAppUserRow when the id comes from coding_sessions", function()
    sessions.insert(db, {
      session_uuid = "session-1",
      user_id = "legacy-user-id",
      project_name = "project",
      language = "Lua",
      platform = "nvim",
      ide_name = "Neovim",
      start_time = "2026-01-01T10:00:00",
      end_time = "2026-01-01T11:00:00",
    })

    local result = identity.resolve(db)

    assert.is_true(result.ok, result.err)
    assert.are.equal("legacy-user-id", result.user_id)
    local counted = connection.query(db, "SELECT COUNT(*) AS n FROM app_user")
    assert.are.equal(0, counted.rows[1].n)
  end)

  it("shouldInsertAndReturnUuid when both tables are empty", function()
    local result = identity.resolve(db)

    assert.is_true(result.ok, result.err)
    assert.is_truthy(result.user_id)
    local stored = connection.query(db, "SELECT user_id, created_at FROM app_user")
    assert.are.equal(1, #stored.rows)
    assert.are.equal(result.user_id, stored.rows[1].user_id)
    assert.are.equal("string", type(stored.rows[1].created_at))
    assert.is_truthy(stored.rows[1].created_at:match "^%d%d%d%d%-%d%d%-%d%dT%d%d:%d%d:%d%d$")
  end)

  it("shouldMatchUuidV4 when a new id is generated", function()
    local result = identity.resolve(db)

    assert.is_true(result.ok, result.err)
    assert.is_truthy(result.user_id:match(UUID_V4_PATTERN))
  end)
end)
