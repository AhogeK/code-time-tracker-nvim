local conflict = require "code_time_tracker.sync.conflict"

local function local_row(overrides)
  local row = {
    session_uuid = "11111111-1111-4111-8111-111111111111",
    project_name = "project-a",
    language = "Lua",
    start_time = "2026-01-01T10:00:00",
    end_time = "2026-01-01T11:00:00",
    last_modified = "2026-01-01T11:00:00",
    is_deleted = 0,
    sync_version = 1,
    server_version = 0,
  }
  for key, value in pairs(overrides or {}) do
    row[key] = value
  end
  return row
end

local function remote(overrides)
  local change = {
    sessionUuid = "11111111-1111-4111-8111-111111111111",
    projectName = "project-a",
    language = "Lua",
    startTime = "2026-01-01T10:00:00Z",
    endTime = "2026-01-01T11:00:00Z",
    clientModifiedAt = "2026-01-01T11:00:00Z",
    clientVersion = 1,
    serverVersion = 1,
    deleted = false,
  }
  for key, value in pairs(overrides or {}) do
    change[key] = value
  end
  return change
end

describe("code_time_tracker.sync.conflict", function()
  it("shouldDelete when the remote delete faces a local edit", function()
    local result = conflict.resolve(
      local_row { sync_version = 9 },
      remote { deleted = true, clientVersion = 0, clientModifiedAt = "2025-01-01T00:00:00Z" }
    )

    assert.are.equal("delete", result.action)
    assert.is_string(result.reason)
  end)

  it("shouldKeepLocal when the local delete faces a remote edit", function()
    local result = conflict.resolve(
      local_row { is_deleted = 1, sync_version = 0 },
      remote { deleted = false, clientVersion = 9, serverVersion = 9 }
    )

    assert.are.equal("keep_local", result.action)
    assert.is_string(result.reason)
  end)

  it("shouldSkipIdenticalContent when nothing changed", function()
    local result = conflict.resolve(
      local_row { sync_version = 1 },
      remote { clientVersion = 5, serverVersion = 5, clientModifiedAt = "2026-02-01T00:00:00Z" }
    )

    assert.are.equal("skip", result.action)
  end)

  it("shouldApplyRemote when the remote server version is larger", function()
    local result = conflict.resolve(
      local_row { server_version = 2 },
      remote { serverVersion = 3, projectName = "renamed", clientVersion = 1 }
    )

    assert.are.equal("update", result.action)

    local reverse = conflict.resolve(
      local_row { server_version = 4 },
      remote { serverVersion = 3, projectName = "renamed" }
    )
    assert.are.equal("keep_local", reverse.action)
  end)

  it("shouldApplyRemote when the remote client version is larger", function()
    local result = conflict.resolve(
      local_row { sync_version = 2 },
      remote { clientVersion = 3, projectName = "renamed" }
    )

    assert.are.equal("update", result.action)

    local reverse = conflict.resolve(
      local_row { sync_version = 4 },
      remote { clientVersion = 3, projectName = "renamed" }
    )
    assert.are.equal("keep_local", reverse.action)
  end)

  it("shouldApplyRemote when the remote modification is later", function()
    local result = conflict.resolve(
      local_row { last_modified = "2026-01-01T11:00:00" },
      remote {
        clientVersion = 1,
        clientModifiedAt = "2026-01-01T12:00:00Z",
        projectName = "renamed",
      }
    )

    assert.are.equal("update", result.action)

    local reverse = conflict.resolve(
      local_row { last_modified = "2026-01-01T13:00:00" },
      remote {
        clientVersion = 1,
        clientModifiedAt = "2026-01-01T12:00:00Z",
        projectName = "renamed",
      }
    )
    assert.are.equal("keep_local", reverse.action)
  end)

  it("shouldKeepLocal when the versions and times tie", function()
    local result = conflict.resolve(
      local_row(),
      remote { projectName = "renamed", clientModifiedAt = "2026-01-01T11:00:00Z" }
    )

    assert.are.equal("keep_local", result.action)
    assert.is_string(result.reason)
  end)

  it("shouldDelete when a winning remote snapshot is deleted", function()
    local result = conflict.resolve(
      local_row { is_deleted = 1, sync_version = 1 },
      remote { deleted = true, clientVersion = 2, endTime = "2026-01-01T12:00:00Z" }
    )

    assert.are.equal("delete", result.action)
  end)
end)
