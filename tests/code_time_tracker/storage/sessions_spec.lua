local sessions = require "code_time_tracker.storage.sessions"
local connection = require "code_time_tracker.storage.connection"
local spec_dir = debug.getinfo(1, "S").source:sub(2):match "^(.*/)"
local fixture = dofile(spec_dir .. "schema_fixture.lua")

local function make_row(overrides)
  local row = {
    session_uuid = "11111111-1111-4111-8111-111111111111",
    user_id = "user-1",
    project_name = "project-a",
    language = "Lua",
    platform = "nvim",
    ide_name = "Neovim",
    ide_version = "0.13.0",
    start_time = "2026-01-01T10:00:00",
    end_time = "2026-01-01T11:00:00",
  }
  for key, value in pairs(overrides or {}) do
    row[key] = value
  end
  return row
end

describe("code_time_tracker.storage.sessions", function()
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

  it("shouldReadBackEveryField when a row is inserted", function()
    local row = make_row()
    local inserted = sessions.insert(db, row)
    assert.is_true(inserted.ok, inserted.err)
    assert.are.equal(1, inserted.changes)

    local listed = sessions.list(db)
    assert.is_true(listed.ok, listed.err)
    assert.are.equal(1, #listed.rows)
    local stored = listed.rows[1]
    for _, field in ipairs {
      "session_uuid",
      "user_id",
      "project_name",
      "language",
      "platform",
      "ide_name",
      "ide_version",
      "start_time",
      "end_time",
    } do
      assert.are.equal(row[field], stored[field], field)
    end
    assert.is_truthy(stored.last_modified:match "^%d%d%d%d%-%d%d%-%d%dT%d%d:%d%d:%d%d$")
  end)

  it("shouldKeepOneRowAndReportZeroChanges when the session_uuid is duplicated", function()
    assert.is_true(sessions.insert(db, make_row()).ok)

    local second = sessions.insert(db, make_row { project_name = "other-project" })

    assert.is_true(second.ok, second.err)
    assert.are.equal(0, second.changes)
    local counted = connection.query(db, "SELECT COUNT(*) AS n FROM coding_sessions")
    assert.are.equal(1, counted.rows[1].n)
    local listed = sessions.list(db)
    assert.are.equal("project-a", listed.rows[1].project_name)
  end)

  it("shouldApplySchemaDefaults when a row is inserted", function()
    sessions.insert(db, make_row())

    local result = connection.query(
      db,
      "SELECT is_deleted, is_synced, synced_at, owner_user_id FROM coding_sessions WHERE session_uuid = ?",
      { "11111111-1111-4111-8111-111111111111" }
    )

    assert.is_true(result.ok, result.err)
    local stored = result.rows[1]
    assert.are.equal(0, stored.is_deleted)
    assert.are.equal(0, stored.is_synced)
    assert.are.equal(vim.NIL, stored.synced_at)
    assert.are.equal(vim.NIL, stored.owner_user_id)
  end)

  it("shouldFailAndWriteNothing when a required field is missing", function()
    local required = {
      "session_uuid",
      "user_id",
      "project_name",
      "language",
      "platform",
      "ide_name",
      "start_time",
      "end_time",
    }
    for _, field in ipairs(required) do
      local bad_values = field == "language" and { false } or { false, "" }
      for _, bad_value in ipairs(bad_values) do
        local row = make_row()
        if bad_value == false then
          row[field] = nil
        else
          row[field] = bad_value
        end
        local result = sessions.insert(db, row)
        assert.is_false(result.ok, field)
        assert.is_truthy(result.err, field)
        assert.is_truthy(result.err:find("required field", 1, true), field)
      end
    end
    local counted = connection.query(db, "SELECT COUNT(*) AS n FROM coding_sessions")
    assert.are.equal(0, counted.rows[1].n)
  end)

  it("shouldAcceptAnEmptyLanguage when a row is inserted", function()
    local inserted = sessions.insert(db, make_row { language = "" })

    assert.is_true(inserted.ok, inserted.err)
    assert.are.equal(1, inserted.changes)
    local listed = sessions.list(db)
    assert.is_true(listed.ok, listed.err)
    assert.are.equal(1, #listed.rows)
    assert.are.equal("", listed.rows[1].language)
  end)

  it("shouldRejectANilLanguage when a row is inserted", function()
    local row = make_row()
    row.language = nil

    local result = sessions.insert(db, row)

    assert.is_false(result.ok)
    assert.is_truthy(result.err)
    assert.is_truthy(result.err:find("required field", 1, true))
    assert.are.equal(0, #sessions.list(db).rows)
  end)

  it("shouldReturnOverlappingRows when listing a half-open range", function()
    sessions.insert(
      db,
      make_row {
        session_uuid = "a",
        start_time = "2026-01-01T10:00:00",
        end_time = "2026-01-01T11:00:00",
      }
    )
    sessions.insert(
      db,
      make_row {
        session_uuid = "b",
        start_time = "2026-01-01T11:00:00",
        end_time = "2026-01-01T12:00:00",
      }
    )
    sessions.insert(
      db,
      make_row {
        session_uuid = "c",
        start_time = "2026-01-01T09:00:00",
        end_time = "2026-01-01T10:00:00",
      }
    )
    sessions.insert(
      db,
      make_row {
        session_uuid = "d",
        start_time = "2026-01-01T10:30:00",
        end_time = "2026-01-01T11:30:00",
      }
    )
    sessions.insert(
      db,
      make_row {
        session_uuid = "e",
        start_time = "2026-01-01T10:15:00",
        end_time = "2026-01-01T10:45:00",
      }
    )
    connection.execute(
      db,
      "UPDATE coding_sessions SET is_deleted = 1 WHERE session_uuid = ?",
      { "e" }
    )

    local result = sessions.list(db, {
      start = "2026-01-01T10:00:00",
      ["end"] = "2026-01-01T11:00:00",
    })

    assert.is_true(result.ok, result.err)
    assert.are.equal(2, #result.rows)
    assert.are.equal("a", result.rows[1].session_uuid)
    assert.are.equal("d", result.rows[2].session_uuid)
  end)

  it("shouldReturnOnlyUnsyncedUndeletedRows when listing dirty rows", function()
    sessions.insert(
      db,
      make_row {
        session_uuid = "a",
        start_time = "2026-01-01T10:00:00",
        end_time = "2026-01-01T11:00:00",
      }
    )
    sessions.insert(
      db,
      make_row {
        session_uuid = "b",
        start_time = "2026-01-01T11:00:00",
        end_time = "2026-01-01T12:00:00",
      }
    )
    sessions.insert(
      db,
      make_row {
        session_uuid = "c",
        start_time = "2026-01-01T12:00:00",
        end_time = "2026-01-01T13:00:00",
      }
    )
    connection.execute(
      db,
      "UPDATE coding_sessions SET is_synced = 1 WHERE session_uuid = ?",
      { "a" }
    )
    connection.execute(
      db,
      "UPDATE coding_sessions SET is_deleted = 1 WHERE session_uuid = ?",
      { "b" }
    )

    local result = sessions.list_dirty(db)

    assert.is_true(result.ok, result.err)
    assert.are.equal(1, #result.rows)
    assert.are.equal("c", result.rows[1].session_uuid)
  end)
end)
