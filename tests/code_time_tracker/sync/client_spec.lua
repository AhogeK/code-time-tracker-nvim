local client = require "code_time_tracker.sync.client"
local http = require "code_time_tracker.sync.http"
local connection = require "code_time_tracker.storage.connection"
local sessions = require "code_time_tracker.storage.sessions"
local cursor = require "code_time_tracker.storage.cursor"
local spec_dir = debug.getinfo(1, "S").source:sub(2):match "^(.*/)"
local fixture = dofile(spec_dir .. "../storage/schema_fixture.lua")

local SERVER_URL = "http://127.0.0.1:9/ctt-server"
local DEVICE_ID = "installation-1"
local API_KEY = "cttak_" .. "a1b2c3d4" .. "_" .. string.rep("z", 32)

local function envelope(data)
  return vim.json.encode {
    success = true,
    message = "Operation successful",
    data = data,
    timestamp = "2026-01-01T00:00:00Z",
  }
end

local function push_ok(next_cursor)
  return { status = 200, headers = {}, body = envelope { nextCursor = next_cursor or 1 } }
end

local function pull_ok(changes, next_cursor, has_more)
  return {
    status = 200,
    headers = {},
    body = envelope { changes = changes or {}, nextCursor = next_cursor or 0, hasMore = has_more },
  }
end

local function make_row(overrides)
  local row = {
    session_uuid = "11111111-1111-4111-8111-111111111111",
    user_id = DEVICE_ID,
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

local function remote_change(overrides)
  local change = {
    changeId = 8,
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
  for key, value in pairs(overrides or {}) do
    change[key] = value
  end
  return change
end

describe("code_time_tracker.sync.client", function()
  local db
  local path
  local calls
  local responses

  local function install_fake()
    calls = {}
    responses = {}
    http.set_transport(function(req)
      calls[#calls + 1] = req
      local next = table.remove(responses, 1)
      if type(next) == "function" then
        return next(req)
      end
      return next
    end)
  end

  before_each(function()
    db, path = fixture.setup()
    install_fake()
  end)

  after_each(function()
    http.set_transport(nil)
    fixture.cleanup(db, path)
    db = nil
    path = nil
  end)

  it("shouldSendTheExactWireFields when pushing a session", function()
    local row = make_row {
      language = string.rep("L", 60),
    }
    assert.is_true(sessions.insert(db, row).ok)
    assert.is_true(
      connection.execute(
        db,
        "UPDATE coding_sessions SET last_modified = ?, sync_version = ? WHERE session_uuid = ?",
        { "2026-01-01T11:00:05", 3, row.session_uuid }
      ).ok
    )
    responses[1] = push_ok(1)

    local result = client.push {
      db = db,
      device_id = DEVICE_ID,
      api_key = API_KEY,
      server_url = SERVER_URL,
    }

    assert.is_true(result.ok, result.err)
    assert.are.equal(1, result.pushed)
    assert.are.equal(1, #calls)
    assert.are.equal("POST", calls[1].method)
    assert.are.equal(SERVER_URL .. "/api/v1/sync/push", calls[1].url)
    assert.are.equal("Bearer " .. API_KEY, calls[1].headers["Authorization"])
    assert.are.equal("application/json", calls[1].headers["Content-Type"])
    assert.are.equal(DEVICE_ID, calls[1].headers["X-Device-ID"])

    local body = vim.json.decode(calls[1].body)
    assert.are.equal(DEVICE_ID, body.deviceId)
    assert.are.equal(1, #body.sessions)
    local wire = body.sessions[1]
    assert.are.equal(row.session_uuid, wire.sessionUuid)
    assert.are.equal("project-a", wire.projectName)
    assert.are.equal(string.rep("L", 50), wire.language)
    assert.are.equal("2026-01-01T10:00:00Z", wire.startTime)
    assert.are.equal("2026-01-01T11:00:00Z", wire.endTime)
    assert.are.equal("2026-01-01T11:00:05Z", wire.clientModifiedAt)
    assert.are.equal(3, wire.clientVersion)
    assert.are.equal(false, wire.deleted)
    assert.are.equal("Neovim", wire.ideName)
    assert.are.equal("0.13.0", wire.ideVersion)
    assert.is_nil(wire.last_modified)
    assert.is_nil(wire.sync_version)
    assert.is_nil(wire.is_deleted)

    local stored = connection.query(
      db,
      "SELECT is_synced, synced_at FROM coding_sessions WHERE session_uuid = ?",
      { row.session_uuid }
    )
    assert.are.equal(1, stored.rows[1].is_synced)
    assert.is_not_nil(stored.rows[1].synced_at)
    local push_cursor = connection.query(
      db,
      "SELECT last_push_at FROM sync_cursor WHERE device_id = ?",
      { DEVICE_ID }
    )
    assert.is_not_nil(push_cursor.rows[1].last_push_at)
  end)

  it("shouldSplitAt500Sessions when more rows are dirty", function()
    for index = 1, 501 do
      local ok = sessions.insert(
        db,
        make_row {
          session_uuid = string.format("11111111-1111-4111-8111-%012d", index),
          start_time = string.format(
            "2026-01-01T10:%02d:%02d",
            math.floor(index / 60) % 60,
            index % 60
          ),
        }
      )
      assert.is_true(ok.ok, ok.err)
    end
    responses[1] = push_ok(501)
    responses[2] = push_ok(501)

    local result = client.push {
      db = db,
      device_id = DEVICE_ID,
      api_key = API_KEY,
      server_url = SERVER_URL,
    }

    assert.is_true(result.ok, result.err)
    assert.are.equal(501, result.pushed)
    assert.are.equal(2, #calls)
    assert.are.equal(500, #vim.json.decode(calls[1].body).sessions)
    assert.are.equal(1, #vim.json.decode(calls[2].body).sessions)
  end)

  it("shouldPushJetBrainsTimestampRows when stored in fractional or minute form", function()
    local row = make_row {
      start_time = "2026-01-01T10:15:30.123456",
      end_time = "2026-01-01T10:16",
    }
    assert.is_true(sessions.insert(db, row).ok)
    assert.is_true(
      connection.execute(
        db,
        "UPDATE coding_sessions SET last_modified = ? WHERE session_uuid = ?",
        { "2026-01-01T10:16:30.654321", row.session_uuid }
      ).ok
    )
    responses[1] = push_ok(1)

    local result = client.push {
      db = db,
      device_id = DEVICE_ID,
      api_key = API_KEY,
      server_url = SERVER_URL,
    }

    assert.is_true(result.ok, result.err)
    assert.are.equal(1, result.pushed)
    local wire = vim.json.decode(calls[1].body).sessions[1]
    assert.are.equal("2026-01-01T10:15:30Z", wire.startTime)
    assert.are.equal("2026-01-01T10:16:00Z", wire.endTime)
    assert.are.equal("2026-01-01T10:16:30Z", wire.clientModifiedAt)
  end)

  it("shouldReportSkippedRowsAndKeepPushing when a dirty timestamp is unreadable", function()
    local bad = make_row {
      session_uuid = "00000000-0000-4000-8000-000000000001",
      start_time = "0000-00-00T00:00:00",
    }
    local good = make_row {
      session_uuid = "11111111-1111-4111-8111-111111111111",
    }
    assert.is_true(sessions.insert(db, bad).ok)
    assert.is_true(sessions.insert(db, good).ok)
    responses[1] = push_ok(1)

    local result = client.push {
      db = db,
      device_id = DEVICE_ID,
      api_key = API_KEY,
      server_url = SERVER_URL,
    }

    assert.is_false(result.ok)
    assert.are.equal("INVALID_ROW", result.code)
    assert.are.equal(1, result.pushed)
    assert.are.equal(1, #result.skipped)
    assert.are.equal(bad.session_uuid, result.skipped[1].uuid)
    assert.is_truthy(result.err)
    local stored = connection.query(
      db,
      "SELECT session_uuid, is_synced FROM coding_sessions ORDER BY session_uuid"
    )
    assert.are.equal(0, stored.rows[1].is_synced)
    assert.are.equal(1, stored.rows[2].is_synced)
  end)

  it("shouldRefuseToCallTheServer when server_url lacks the context path", function()
    assert.is_true(sessions.insert(db, make_row()).ok)

    local result = client.push {
      db = db,
      device_id = DEVICE_ID,
      api_key = API_KEY,
      server_url = "http://127.0.0.1:9",
    }

    assert.is_false(result.ok)
    assert.are.equal("CONFIG", result.code)
    assert.are.equal(0, #calls)
  end)

  it("shouldFollowNextCursor when pull reports more changes", function()
    assert.is_true(cursor.set_pull_cursor(db, DEVICE_ID, DEVICE_ID, 7).ok)
    responses[1] = pull_ok({ remote_change() }, 10, true)
    responses[2] = pull_ok({}, 10, false)

    local result = client.pull {
      db = db,
      device_id = DEVICE_ID,
      api_key = API_KEY,
      server_url = SERVER_URL,
    }

    assert.is_true(result.ok, result.err)
    assert.are.equal(1, result.applied)
    assert.are.equal(2, #calls)
    assert.are.equal(SERVER_URL .. "/api/v1/sync/pull", calls[1].url)
    assert.are.equal(7, vim.json.decode(calls[1].body).lastPulledChangeId)
    assert.are.equal(7, vim.json.decode(calls[1].body).replayFromChangeId)
    assert.are.equal(10, vim.json.decode(calls[2].body).lastPulledChangeId)
    assert.are.equal(10, vim.json.decode(calls[2].body).replayFromChangeId)
    assert.are.equal("Bearer " .. API_KEY, calls[1].headers["Authorization"])

    local read_cursor = cursor.get_pull_cursor(db, DEVICE_ID)
    assert.are.equal(10, read_cursor.changes)

    local applied = connection.query(
      db,
      "SELECT * FROM coding_sessions WHERE session_uuid = ?",
      { "33333333-3333-4333-8333-333333333333" }
    )
    assert.are.equal(1, #applied.rows)
    assert.are.equal("remote-proj", applied.rows[1].project_name)
    assert.are.equal("2026-01-01T10:00:00", applied.rows[1].start_time)
    assert.are.equal(1, applied.rows[1].is_synced)
    assert.is_not_nil(applied.rows[1].synced_at)
  end)

  it("shouldStopAfter20Pages when pull keeps reporting hasMore", function()
    local page = 0
    http.set_transport(function(req)
      calls[#calls + 1] = req
      page = page + 1
      local requested = vim.json.decode(req.body).lastPulledChangeId
      return pull_ok({}, requested + 1, true)
    end)

    local result = client.pull {
      db = db,
      device_id = DEVICE_ID,
      api_key = API_KEY,
      server_url = SERVER_URL,
    }

    assert.is_false(result.ok)
    assert.are.equal("TRUNCATED", result.code)
    assert.are.equal(20, #calls)
    assert.is_not_nil(result.err)
    assert.are.equal(20, cursor.get_pull_cursor(db, DEVICE_ID).changes)
  end)

  it("shouldPreserveOwnerUserId when a pulled row is applied", function()
    local existing_uuid = "44444444-4444-4444-8444-444444444444"
    assert.is_true(sessions.insert(db, make_row { session_uuid = existing_uuid }).ok)
    assert.is_true(
      connection.execute(
        db,
        "UPDATE coding_sessions SET owner_user_id = ?, sync_version = 1 WHERE session_uuid = ?",
        { "server-user-1", existing_uuid }
      ).ok
    )
    local new_uuid = "55555555-5555-4555-8555-555555555555"
    responses[1] = pull_ok({
      remote_change {
        changeId = 9,
        sessionUuid = new_uuid,
        projectName = "brand-new",
        deleted = false,
      },
      remote_change {
        changeId = 10,
        sessionUuid = existing_uuid,
        projectName = "renamed-remotely",
        clientVersion = 2,
        serverVersion = 1,
        deleted = false,
      },
    }, 10, false)

    local result = client.pull {
      db = db,
      device_id = DEVICE_ID,
      api_key = API_KEY,
      server_url = SERVER_URL,
    }

    assert.is_true(result.ok, result.err)
    assert.are.equal(2, result.applied)
    local rows = connection.query(
      db,
      "SELECT session_uuid, owner_user_id, project_name FROM coding_sessions"
    ).rows
    local by_uuid = {}
    for _, row in ipairs(rows) do
      by_uuid[row.session_uuid] = row
    end
    assert.are.equal(vim.NIL, by_uuid[new_uuid].owner_user_id)
    assert.are.equal("server-user-1", by_uuid[existing_uuid].owner_user_id)
    assert.are.equal("renamed-remotely", by_uuid[existing_uuid].project_name)
  end)

  it("shouldParseThe4xxBody when the server rejects the push", function()
    assert.is_true(sessions.insert(db, make_row()).ok)
    responses[1] = {
      status = 401,
      headers = {},
      body = vim.json.encode {
        code = "AUTH_020",
        message = "API key invalid or expired",
        httpStatus = 401,
        timestamp = "2026-01-01T00:00:00Z",
      },
    }

    local result = client.push {
      db = db,
      device_id = DEVICE_ID,
      api_key = API_KEY,
      server_url = SERVER_URL,
    }

    assert.is_false(result.ok)
    assert.are.equal("AUTH_020", result.code)
    assert.are.equal("reauthenticate", result.action)
    assert.is_truthy(result.err:find("API key invalid or expired", 1, true))
    assert.is_nil(result.err:find(API_KEY, 1, true))

    local stored = connection.query(db, "SELECT is_synced FROM coding_sessions")
    assert.are.equal(0, stored.rows[1].is_synced)
  end)

  it("shouldPushThroughTheCurlTransport when a loopback server answers", function()
    if vim.fn.exepath "curl" == "" then
      return
    end
    http.set_transport(nil)
    assert.is_true(sessions.insert(db, make_row()).ok)

    local received = {}
    local response_body = envelope { nextCursor = 1 }
    local server = assert(vim.uv.new_tcp())
    server:bind("127.0.0.1", 0)
    local port = server:getsockname().port
    server:listen(128, function(err)
      if err then
        return
      end
      local peer = vim.uv.new_tcp()
      server:accept(peer)
      local chunks = {}
      peer:read_start(function(read_err, chunk)
        if read_err or not chunk then
          return
        end
        chunks[#chunks + 1] = chunk
        local data = table.concat(chunks)
        local header_end = data:find("\r\n\r\n", 1, true)
        if not header_end then
          return
        end
        local head = data:sub(1, header_end - 1)
        local length = tonumber(head:match "[Cc]ontent%-[Ll]ength:%s*(%d+)") or 0
        local body = data:sub(header_end + 4)
        if #body < length then
          return
        end
        received.head = head
        received.body = body
        peer:read_stop()
        local response = "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: "
          .. #response_body
          .. "\r\nConnection: close\r\n\r\n"
          .. response_body
        peer:write(response, function()
          peer:close()
        end)
      end)
    end)

    local ok, err = pcall(function()
      local result = client.push {
        db = db,
        device_id = DEVICE_ID,
        api_key = API_KEY,
        server_url = "http://127.0.0.1:" .. port .. "/ctt-server",
      }
      assert.is_true(result.ok, result.err)
      assert.are.equal(1, result.pushed)
    end)
    server:close()
    assert.is_true(ok, err)
    assert.is_truthy(received.head:find("POST /ctt-server/api/v1/sync/push HTTP/1.1", 1, true))
    assert.are.equal(DEVICE_ID, vim.json.decode(received.body).deviceId)
  end)
end)
