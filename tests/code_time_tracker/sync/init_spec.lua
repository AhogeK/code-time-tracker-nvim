local sync = require "code_time_tracker.sync"
local http = require "code_time_tracker.sync.http"
local plugin = require "code_time_tracker"
local credentials = require "code_time_tracker.credentials"
local connection = require "code_time_tracker.storage.connection"
local sessions = require "code_time_tracker.storage.sessions"
local cursor = require "code_time_tracker.storage.cursor"
local defaults = require "code_time_tracker.config"
local spec_dir = debug.getinfo(1, "S").source:sub(2):match "^(.*/)"
local fixture = dofile(spec_dir .. "../storage/schema_fixture.lua")

local SERVER_URL = "http://127.0.0.1:9/ctt-server"
local API_KEY = "cttak_" .. "a1b2c3d4" .. "_" .. string.rep("z", 32)

local function envelope(data)
  return vim.json.encode {
    success = true,
    message = "Operation successful",
    data = data,
    timestamp = "2026-01-01T00:00:00Z",
  }
end

local function pull_page(changes, next_cursor, has_more)
  return {
    status = 200,
    headers = {},
    body = envelope { changes = changes or {}, nextCursor = next_cursor, hasMore = has_more },
  }
end

local function push_ok(next_cursor)
  return { status = 200, headers = {}, body = envelope { nextCursor = next_cursor or 1 } }
end

local function device_ok()
  return { status = 200, headers = {}, body = envelope { id = "installation-1" } }
end

local function make_row(overrides)
  local row = {
    session_uuid = "11111111-1111-4111-8111-111111111111",
    user_id = "installation-1",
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

describe("code_time_tracker.sync", function()
  local db
  local path
  local calls
  local original_data_home
  local temp_root

  before_each(function()
    original_data_home = vim.env.XDG_DATA_HOME
    temp_root = vim.fn.tempname() .. "-ctt-sync"
    vim.env.XDG_DATA_HOME = temp_root
    db, path = fixture.setup()
    calls = {}
    http.set_transport(function(req)
      calls[#calls + 1] = req
      if req.url:find("/sync/push", 1, true) then
        return push_ok(1)
      end
      return pull_page({}, 0, false)
    end)
  end)

  after_each(function()
    sync.stop()
    http.set_transport(nil)
    plugin.setup {
      server_url = defaults.server_url,
      busy_timeout_ms = defaults.busy_timeout_ms,
    }
    credentials.clear()
    fixture.cleanup(db, path)
    vim.env.XDG_DATA_HOME = original_data_home
    vim.fn.delete(temp_root, "rf")
    db = nil
    path = nil
  end)

  it("shouldBeDisabledAndMakeNoRequest when no key is stored", function()
    plugin.setup { server_url = SERVER_URL }
    assert.is_false(sync.enabled())

    local result = sync.sync_once()

    assert.is_true(result.ok)
    assert.are.equal(0, result.pulled)
    assert.are.equal(0, result.pushed)
    assert.are.equal(0, #calls)
  end)

  it("shouldBeDisabledAndMakeNoRequest when no server URL is configured", function()
    plugin.setup { server_url = "" }
    assert.is_true(credentials.write(API_KEY).ok)
    assert.is_false(sync.enabled())

    local result = sync.sync_once()

    assert.is_true(result.ok)
    assert.are.equal(0, #calls)
  end)

  it("shouldRunPullApplyPushPull when a round executes", function()
    plugin.setup { server_url = SERVER_URL }
    assert.is_true(credentials.write(API_KEY).ok)
    assert.is_true(sync.enabled())
    assert.is_true(sessions.insert(db, make_row()).ok)

    local remote_change = {
      changeId = 5,
      sessionId = "22222222-2222-4222-8222-222222222222",
      sessionUuid = "33333333-3333-4333-8333-333333333333",
      op = "UPSERT",
      serverVersion = 1,
      happenedAt = "2026-01-01T12:00:00Z",
      projectName = "remote-proj",
      language = "Lua",
      startTime = "2026-01-01T10:00:00Z",
      endTime = "2026-01-01T11:00:00Z",
      clientModifiedAt = "2026-01-01T11:00:00Z",
      clientVersion = 1,
      ideName = "Neovim",
      ideVersion = "0.13.0",
      deleted = false,
    }
    local responses = {
      device_ok(),
      pull_page({ remote_change }, 5, false),
      push_ok(6),
      pull_page({}, 5, false),
    }
    http.set_transport(function(req)
      calls[#calls + 1] = req
      return table.remove(responses, 1)
    end)

    local result = sync.sync_once()

    assert.is_true(result.ok, result.err)
    assert.are.equal(1, result.pulled)
    assert.are.equal(1, result.pushed)
    assert.are.equal(4, #calls)
    assert.are.equal("POST", calls[1].method)
    assert.is_truthy(calls[1].url:find("/api/v1/devices", 1, true))
    local registration = vim.json.decode(calls[1].body)
    assert.are.equal("installation-1", registration.deviceId)
    assert.are.equal("Neovim", registration.ideName)
    assert.are.equal("Bearer " .. API_KEY, calls[1].headers["Authorization"])
    assert.is_truthy(calls[2].url:find("/api/v1/sync/pull", 1, true))
    assert.is_truthy(calls[3].url:find("/api/v1/sync/push", 1, true))
    assert.is_truthy(calls[4].url:find("/api/v1/sync/pull", 1, true))
    assert.are.equal(5, vim.json.decode(calls[4].body).lastPulledChangeId)

    local pushed = connection.query(
      db,
      "SELECT is_synced FROM coding_sessions WHERE session_uuid = ?",
      { "11111111-1111-4111-8111-111111111111" }
    )
    assert.are.equal(1, pushed.rows[1].is_synced)
    local applied = connection.query(
      db,
      "SELECT project_name FROM coding_sessions WHERE session_uuid = ?",
      { "33333333-3333-4333-8333-333333333333" }
    )
    assert.are.equal("remote-proj", applied.rows[1].project_name)
  end)

  it("shouldStopTheRound when device registration fails", function()
    plugin.setup { server_url = SERVER_URL }
    assert.is_true(credentials.write(API_KEY).ok)
    http.set_transport(function(req)
      calls[#calls + 1] = req
      return {
        status = 401,
        headers = {},
        body = vim.json.encode {
          code = "AUTH_020",
          message = "API key invalid or expired",
          timestamp = 1787653800000,
        },
      }
    end)

    local result = sync.sync_once()

    assert.is_false(result.ok)
    assert.are.equal("AUTH_020", result.code)
    assert.are.equal("reauthenticate", result.action)
    assert.are.equal(1, #calls)
    assert.is_truthy(calls[1].url:find("/api/v1/devices", 1, true))
  end)

  it("shouldDegradeWithoutLosingRows when SQLite is busy during the round", function()
    plugin.setup { server_url = SERVER_URL, busy_timeout_ms = 0 }
    assert.is_true(credentials.write(API_KEY).ok)
    assert.is_true(sessions.insert(db, make_row()).ok)

    local lock = connection.open { path = path, busy_timeout_ms = 0 }
    assert.is_true(lock.ok, lock.err)
    assert.is_true(connection.execute(lock.db, "BEGIN IMMEDIATE").ok)

    local ok, result = pcall(sync.sync_once)
    connection.execute(lock.db, "ROLLBACK")
    connection.close(lock.db)

    assert.is_true(ok, tostring(result))
    assert.is_false(result.ok)
    assert.are.equal(1, result.pushed)
    assert.are.equal("BUSY", result.code)
    assert.are.equal("retry", result.action)

    local remaining = sessions.list(db)
    assert.is_true(remaining.ok, remaining.err)
    assert.are.equal(1, #remaining.rows)
    assert.are.equal("project-a", remaining.rows[1].project_name)
    local dirty = sessions.list_dirty(db)
    assert.are.equal(1, #dirty.rows)
    assert.are.equal(0, cursor.get_pull_cursor(db, "installation-1").changes)
  end)

  it("shouldRunRoundsOnAnInterval when started and stop cleanly", function()
    plugin.setup { server_url = SERVER_URL }
    assert.is_true(credentials.write(API_KEY).ok)

    sync.start(20)
    local ran = vim.wait(1000, function()
      return #calls >= 3
    end)
    sync.stop()

    assert.is_true(ran)
    assert.is_true(#calls >= 3)
  end)

  it("shouldSchedule the periodic timer when a server URL and key are configured", function()
    assert.is_true(credentials.write(API_KEY).ok)
    plugin.setup { server_url = SERVER_URL, sync_interval_minutes = 5 }

    assert.is_true(sync.running())

    plugin.setup { server_url = SERVER_URL, sync_interval_minutes = 0 }
    assert.is_false(sync.running())
  end)

  it("shouldNotSchedule the periodic timer when sync is not configured", function()
    credentials.clear()
    plugin.setup { sync_interval_minutes = 5 }

    assert.is_false(sync.running())
  end)

  it("shouldRefuseToSchedule when the interval is not positive", function()
    assert.is_true(credentials.write(API_KEY).ok)
    plugin.setup { server_url = SERVER_URL, sync_interval_minutes = -1 }

    assert.is_false(plugin.schedule_sync())
    assert.is_false(sync.running())
  end)

  it("shouldStop the periodic timer when VimLeavePre fires", function()
    assert.is_true(credentials.write(API_KEY).ok)
    plugin.setup { server_url = SERVER_URL, sync_interval_minutes = 5 }
    assert.is_true(sync.running())

    vim.api.nvim_exec_autocmds("VimLeavePre", { pattern = "*" })

    assert.is_false(sync.running())
  end)
end)
