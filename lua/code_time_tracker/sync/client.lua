--- Push local sessions to and pull remote changes from ctt-server.
---
--- Push sends the dirty rows in batches of 500 and marks them synced after
--- the server accepts them. Pull requests pages until `hasMore` is false,
--- applies each change through the LWW conflict resolver and advances the
--- pull cursor after each applied page.
local M = {}

local clock = require "code_time_tracker.clock"
local http = require "code_time_tracker.sync.http"
local device = require "code_time_tracker.sync.device"
local errors = require "code_time_tracker.sync.errors"
local conflict = require "code_time_tracker.sync.conflict"
local time = require "code_time_tracker.sync.time"
local connection = require "code_time_tracker.storage.connection"
local sessions = require "code_time_tracker.storage.sessions"
local cursor = require "code_time_tracker.storage.cursor"
local storage_errors = require "code_time_tracker.storage.errors"

local PUSH_BATCH_SIZE = 500
local MAX_PULL_PAGES = 20
local CONTEXT_PATH = "/ctt-server"
local LANGUAGE_MAX = 50

local UPSERT_SQL = [[
INSERT INTO coding_sessions(
    session_uuid, user_id, project_name, language, platform, ide_name, ide_version,
    start_time, end_time, last_modified, is_synced, synced_at, sync_version, owner_user_id
) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?, ?)
ON CONFLICT(session_uuid) DO UPDATE SET
    project_name = excluded.project_name,
    language = excluded.language,
    start_time = excluded.start_time,
    end_time = excluded.end_time,
    last_modified = excluded.last_modified,
    is_synced = 1,
    synced_at = excluded.synced_at,
    sync_version = excluded.sync_version,
    owner_user_id = excluded.owner_user_id,
    is_deleted = 0
]]

-- Same statement with a NULL owner_user_id literal, because a trailing nil in
-- the parameter list would collapse the Lua array and break binding.
local UPSERT_NULL_OWNER_SQL = [[
INSERT INTO coding_sessions(
    session_uuid, user_id, project_name, language, platform, ide_name, ide_version,
    start_time, end_time, last_modified, is_synced, synced_at, sync_version, owner_user_id
) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?, NULL)
ON CONFLICT(session_uuid) DO UPDATE SET
    project_name = excluded.project_name,
    language = excluded.language,
    start_time = excluded.start_time,
    end_time = excluded.end_time,
    last_modified = excluded.last_modified,
    is_synced = 1,
    synced_at = excluded.synced_at,
    sync_version = excluded.sync_version,
    owner_user_id = NULL,
    is_deleted = 0
]]

local DELETE_SQL = [[
UPDATE coding_sessions
SET is_deleted = 1, last_modified = ?, is_synced = 1, synced_at = ?, sync_version = ?
WHERE session_uuid = ?
]]

local PUSH_CURSOR_SQL = [[
INSERT INTO sync_cursor(user_id, device_id, last_push_at, updated_at)
VALUES (?, ?, ?, ?)
ON CONFLICT(user_id, device_id) DO UPDATE SET
    last_push_at = excluded.last_push_at,
    updated_at = excluded.updated_at
]]

---@return string
local function now_local()
  return clock.now_timestamp()
end

--- The family platform name for this host.
---@return string
local function platform_name()
  if vim.fn.has "win32" == 1 then
    return "Windows"
  end
  if vim.fn.has "mac" == 1 then
    return "macOS"
  end
  return "Linux"
end

--- Remove the API key (and any key-shaped token) from an error message.
---@param text string?
---@param api_key string?
---@return string
local function scrub(text, api_key)
  if type(text) ~= "string" then
    return ""
  end
  if type(api_key) == "string" and api_key ~= "" then
    local escaped = api_key:gsub("[^%w]", "%%%0")
    text = text:gsub(escaped, "cttak_***")
  end
  return (text:gsub("cttak_[A-Za-z0-9_-]+", "cttak_***"))
end

--- Actionable guidance for an action, without ever naming the key.
---@param action string
---@return string
local function guidance(action)
  if action == "reauthenticate" then
    return "create a new API key with the SYNC scope on the server and store it again"
  elseif action == "reconfigure" then
    return "check the server_url (it must include the /ctt-server path) and device registration"
  elseif action == "backoff" then
    return "the server asked to slow down; retry later"
  elseif action == "retry" then
    return "check the connection to the server and retry"
  end
  return "the request was rejected; check the plugin version and server configuration"
end

--- Validate and normalise the connection options.
---@param opts table
---@return string? url
---@return table? failure
local function validate_config(opts)
  if type(opts.device_id) ~= "string" or opts.device_id == "" then
    return nil,
      {
        ok = false,
        code = "CONFIG",
        action = "reconfigure",
        err = "device_id is missing — resolve the local installation identity first",
      }
  end
  if type(opts.api_key) ~= "string" or opts.api_key == "" then
    return nil,
      {
        ok = false,
        code = "CONFIG",
        action = "reauthenticate",
        err = "API key is missing — store a cttak_ key with credentials.write()",
      }
  end
  if type(opts.server_url) ~= "string" or opts.server_url == "" then
    return nil,
      {
        ok = false,
        code = "CONFIG",
        action = "reconfigure",
        err = "server_url is not configured — set server_url to https://<host>/ctt-server",
      }
  end
  local url = opts.server_url:gsub("/+$", "")
  if url:sub(-#CONTEXT_PATH) ~= CONTEXT_PATH then
    return nil,
      {
        ok = false,
        code = "CONFIG",
        action = "reconfigure",
        err = "server_url must include the /ctt-server context path "
          .. "(for example https://host/ctt-server)",
      }
  end
  if not url:match "^https?://" then
    return nil,
      {
        ok = false,
        code = "CONFIG",
        action = "reconfigure",
        err = "server_url must be an http:// or https:// URL including /ctt-server",
      }
  end
  return url
end

---@param opts table
---@return table<string, string>
local function request_headers(opts)
  local headers = device.headers(opts.device_id)
  headers["Authorization"] = "Bearer " .. opts.api_key
  headers["Content-Type"] = "application/json"
  headers["Accept"] = "application/json"
  return headers
end

---@param result CttResult
---@param api_key string
---@param count_field string
---@param count integer
---@return table failure
local function storage_failure(result, api_key, count_field, count)
  local busy = result.code ~= nil and storage_errors.is_busy(result.code)
  local action = busy and "retry" or "stop"
  local failure = {
    ok = false,
    code = busy and "BUSY" or "STORAGE",
    action = action,
    err = scrub(
      (result.err or "the database operation failed") .. " — " .. guidance(action),
      api_key
    ),
  }
  failure[count_field] = count
  return failure
end

---@param resp CttHttpResponse
---@param api_key string
---@return table failure
local function network_failure(resp, api_key)
  return {
    ok = false,
    code = "NETWORK",
    action = "retry",
    err = scrub(
      "could not reach the server: "
        .. tostring(resp.err or "no response")
        .. " — "
        .. guidance "retry",
      api_key
    ),
  }
end

---@param status integer
---@param body string
---@param api_key string
---@return table failure
local function http_failure(status, body, api_key)
  local parsed = errors.parse(status, body)
  if parsed then
    return {
      ok = false,
      code = parsed.code,
      action = parsed.action,
      err = scrub(parsed.message .. " — " .. guidance(parsed.action), api_key),
    }
  end
  return {
    ok = false,
    code = "UNKNOWN",
    action = "stop",
    err = scrub(
      "the server returned HTTP " .. tostring(status) .. " — " .. guidance "stop",
      api_key
    ),
  }
end

--- Check the response and decode its success payload.
---@param resp CttHttpResponse
---@param api_key string
---@return table? data
---@return table? failure
local function decode_response(resp, api_key)
  if resp == nil or resp.err ~= nil or type(resp.status) ~= "number" or resp.status == 0 then
    return nil, network_failure(resp or { err = "no response" }, api_key)
  end
  if resp.status < 200 or resp.status >= 300 then
    return nil, http_failure(resp.status, resp.body or "", api_key)
  end
  local ok, decoded = pcall(vim.json.decode, resp.body or "")
  if not ok or type(decoded) ~= "table" or vim.islist(decoded) then
    return nil,
      {
        ok = false,
        code = "PROTOCOL",
        action = "stop",
        err = "the server returned an unreadable response — " .. guidance "stop",
      }
  end
  if decoded.success == false then
    local parsed = errors.parse(resp.status, resp.body or "")
    if parsed then
      return nil,
        {
          ok = false,
          code = parsed.code,
          action = parsed.action,
          err = scrub(parsed.message .. " — " .. guidance(parsed.action), api_key),
        }
    end
    return nil,
      {
        ok = false,
        code = "UNKNOWN",
        action = "stop",
        err = "the server reported an error without a code — " .. guidance "stop",
      }
  end
  local data = decoded.data ~= nil and decoded.data or decoded
  if type(data) ~= "table" then
    return nil,
      {
        ok = false,
        code = "PROTOCOL",
        action = "stop",
        err = "the server response has no data object — " .. guidance "stop",
      }
  end
  return data, nil
end

--- Map a stored row to the wire session object.
---@param row table
---@return table?
---@return string? reason
local function to_wire_session(row)
  local start_time = time.local_to_instant(row.start_time)
  if not start_time then
    return nil, "unreadable start_time"
  end
  local end_time = time.local_to_instant(row.end_time)
  if not end_time then
    return nil, "unreadable end_time"
  end
  local modified_at = time.local_to_instant(row.last_modified)
  if not modified_at then
    return nil, "unreadable last_modified"
  end
  local ide_version = row.ide_version
  if ide_version == vim.NIL then
    ide_version = nil
  end
  return {
    sessionUuid = row.session_uuid,
    projectName = row.project_name,
    language = vim.fn.strcharpart(row.language, 0, LANGUAGE_MAX),
    startTime = start_time,
    endTime = end_time,
    clientModifiedAt = modified_at,
    clientVersion = tonumber(row.sync_version) or 0,
    deleted = row.is_deleted == 1 or row.is_deleted == true,
    ideName = row.ide_name,
    ideVersion = ide_version,
  }
end

---@param db CttDb
---@param uuids string[]
---@return CttResult result
local function mark_synced(db, uuids)
  local placeholders = {}
  local params = { now_local() }
  for index, uuid in ipairs(uuids) do
    placeholders[index] = "?"
    params[#params + 1] = uuid
  end
  local sql = "UPDATE coding_sessions SET is_synced = 1, synced_at = ? WHERE session_uuid IN ("
    .. table.concat(placeholders, ", ")
    .. ")"
  return connection.execute(db, sql, params)
end

---@param db CttDb
---@param device_id string
---@return CttResult result
local function record_push_at(db, device_id)
  local now = now_local()
  return connection.execute(db, PUSH_CURSOR_SQL, { device_id, device_id, now, now })
end

--- Register this device with the server (idempotent).
---@param opts { device_id: string, api_key: string, server_url: string }
---@return { ok: boolean, err?: string, code?: string, action?: string }
function M.register(opts)
  local url, config_failure = validate_config(opts)
  if not url then
    return config_failure
  end
  local resp = http.request {
    method = "POST",
    url = url .. "/api/v1/devices",
    headers = request_headers(opts),
    body = vim.json.encode(device.registration(opts.device_id)),
  }
  local _, failure = decode_response(resp, opts.api_key)
  if failure then
    return failure
  end
  return { ok = true }
end

--- Push local sessions to the server.
---@param opts { db: CttDb, device_id: string, api_key: string, server_url: string, batch_size?: integer }
---@return { ok: boolean, pushed?: integer, skipped?: table[], err?: string, code?: string, action?: string }
function M.push(opts)
  local url, config_failure = validate_config(opts)
  if not url then
    return config_failure
  end
  local batch_size = opts.batch_size
  if type(batch_size) ~= "number" or batch_size < 1 then
    batch_size = PUSH_BATCH_SIZE
  end

  local pushed = 0
  local skipped = {}
  local skipped_uuids = {}
  while true do
    -- Skipped rows stay dirty but are excluded from subsequent batches, so a
    -- bad row neither stalls newer sessions nor loops forever.
    local dirty = sessions.list_dirty(opts.db, { limit = batch_size + #skipped })
    if not dirty.ok then
      return storage_failure(dirty, opts.api_key, "pushed", pushed)
    end
    local rows = {}
    for _, row in ipairs(dirty.rows or {}) do
      if not skipped_uuids[row.session_uuid] then
        rows[#rows + 1] = row
      end
    end
    if #rows == 0 then
      break
    end

    local wire_sessions = {}
    local uuids = {}
    for _, row in ipairs(rows) do
      local wire, reason = to_wire_session(row)
      if wire then
        wire_sessions[#wire_sessions + 1] = wire
        uuids[#uuids + 1] = row.session_uuid
      else
        skipped_uuids[row.session_uuid] = true
        skipped[#skipped + 1] = { uuid = row.session_uuid, reason = reason }
      end
    end

    if #wire_sessions > 0 then
      local resp = http.request {
        method = "POST",
        url = url .. "/api/v1/sync/push",
        headers = request_headers(opts),
        body = vim.json.encode { deviceId = opts.device_id, sessions = wire_sessions },
      }
      local _, failure = decode_response(resp, opts.api_key)
      if failure then
        failure.pushed = pushed
        if #skipped > 0 then
          failure.skipped = skipped
        end
        return failure
      end

      pushed = pushed + #uuids
      local marked = mark_synced(opts.db, uuids)
      if not marked.ok then
        return storage_failure(marked, opts.api_key, "pushed", pushed)
      end
      local recorded = record_push_at(opts.db, opts.device_id)
      if not recorded.ok then
        return storage_failure(recorded, opts.api_key, "pushed", pushed)
      end
    end

    if #rows < batch_size then
      break
    end
  end

  if #skipped > 0 then
    local identifiers = {}
    for _, entry in ipairs(skipped) do
      identifiers[#identifiers + 1] = entry.uuid
    end
    return {
      ok = false,
      pushed = pushed,
      skipped = skipped,
      code = "INVALID_ROW",
      action = "stop",
      err = "skipped " .. #skipped .. " session(s) with unreadable timestamps: " .. table.concat(
        identifiers,
        ", "
      ) .. " — check the local database rows",
    }
  end

  return { ok = true, pushed = pushed }
end

--- Extract the deleted flag from a remote change.
---@param change table
---@return boolean
local function change_deleted(change)
  return change.deleted == true or change.op == "DELETE"
end

--- Apply one remote change to the local database.
---@param db CttDb
---@param change table
---@param device_id string
---@return { ok: boolean, applied?: boolean, err?: string, code?: integer, action?: string }
local function apply_change(db, change, device_id)
  local session_uuid = change.sessionUuid
  if type(session_uuid) ~= "string" or session_uuid == "" then
    return { ok = true, applied = false }
  end

  local found = connection.query(
    db,
    "SELECT * FROM coding_sessions WHERE session_uuid = ? LIMIT 1",
    { session_uuid }
  )
  if not found.ok then
    return found
  end
  local local_row = found.rows[1]

  local remote = {
    projectName = change.projectName,
    language = change.language,
    startTime = change.startTime,
    endTime = change.endTime,
    clientModifiedAt = change.clientModifiedAt,
    clientVersion = change.clientVersion,
    serverVersion = change.serverVersion,
    deleted = change_deleted(change),
  }
  local decision = conflict.resolve(local_row or {}, remote)

  if decision.action == "skip" or decision.action == "keep_local" then
    return { ok = true, applied = false }
  end

  local now = now_local()
  if decision.action == "delete" then
    if not local_row then
      return { ok = true, applied = false }
    end
    local last_modified = time.instant_to_local(change.clientModifiedAt)
      or local_row.last_modified
      or now
    local updated = connection.execute(db, DELETE_SQL, {
      last_modified,
      now,
      tonumber(change.clientVersion) or 0,
      session_uuid,
    })
    if not updated.ok then
      return updated
    end
    return { ok = true, applied = true }
  end

  -- decision.action == "update"
  local project_name = change.projectName
  local language = change.language
  if type(project_name) ~= "string" or project_name == "" then
    project_name = local_row and local_row.project_name or nil
  end
  if type(language) ~= "string" or language == "" then
    language = local_row and local_row.language or nil
  end
  if not project_name or not language then
    return { ok = true, applied = false }
  end

  local start_time = time.instant_to_local(change.startTime)
    or (local_row and local_row.start_time)
    or now
  local end_time = time.instant_to_local(change.endTime)
    or (local_row and local_row.end_time)
    or now
  local last_modified = time.instant_to_local(change.clientModifiedAt)
    or (local_row and local_row.last_modified)
    or now
  local ide_name = change.ideName
  if type(ide_name) ~= "string" or ide_name == "" then
    ide_name = local_row and local_row.ide_name or "Neovim"
  end
  local ide_version = change.ideVersion
  if ide_version == vim.NIL then
    ide_version = nil
  end
  if ide_version == nil and local_row then
    ide_version = local_row.ide_version
    if ide_version == vim.NIL then
      ide_version = nil
    end
  end
  local platform = local_row and local_row.platform or platform_name()
  local user_id = local_row and local_row.user_id or device_id
  -- `owner_user_id` is the signed-in server account id, never the installation
  -- id: preserve an existing local value and leave it NULL for a new row.
  local owner_user_id = nil
  if local_row and local_row.owner_user_id ~= nil and local_row.owner_user_id ~= vim.NIL then
    owner_user_id = local_row.owner_user_id
  end

  local params = {
    session_uuid,
    user_id,
    project_name,
    language,
    platform,
    ide_name,
    ide_version,
    start_time,
    end_time,
    last_modified,
    now,
    tonumber(change.clientVersion) or 0,
  }
  local sql = UPSERT_NULL_OWNER_SQL
  if owner_user_id ~= nil then
    params[#params + 1] = owner_user_id
    sql = UPSERT_SQL
  end
  local upserted = connection.execute(db, sql, params)
  if not upserted.ok then
    return upserted
  end
  return { ok = true, applied = true }
end

--- Pull remote changes and apply them.
---@param opts { db: CttDb, device_id: string, api_key: string, server_url: string }
---@return { ok: boolean, applied?: integer, err?: string, code?: string, action?: string }
function M.pull(opts)
  local url, config_failure = validate_config(opts)
  if not url then
    return config_failure
  end

  local read_cursor = cursor.get_pull_cursor(opts.db, opts.device_id)
  if not read_cursor.ok then
    return storage_failure(read_cursor, opts.api_key, "applied", 0)
  end
  local position = read_cursor.changes or 0
  local applied = 0

  for page = 1, MAX_PULL_PAGES do
    local resp = http.request {
      method = "POST",
      url = url .. "/api/v1/sync/pull",
      headers = request_headers(opts),
      body = vim.json.encode {
        deviceId = opts.device_id,
        lastPulledChangeId = position,
        replayFromChangeId = position,
      },
    }
    local data, failure = decode_response(resp, opts.api_key)
    if failure then
      failure.applied = applied
      return failure
    end
    if type(data.changes) ~= "table" or type(data.nextCursor) ~= "number" then
      return {
        ok = false,
        applied = applied,
        code = "PROTOCOL",
        action = "stop",
        err = "the server pull response is missing changes or nextCursor — " .. guidance "stop",
      }
    end

    for _, change in ipairs(data.changes) do
      local outcome = apply_change(opts.db, change, opts.device_id)
      if not outcome.ok then
        return storage_failure(outcome, opts.api_key, "applied", applied)
      end
      if outcome.applied then
        applied = applied + 1
      end
    end

    local next_cursor = data.nextCursor
    if next_cursor > position then
      local moved = cursor.set_pull_cursor(opts.db, opts.device_id, opts.device_id, next_cursor)
      if not moved.ok then
        return storage_failure(moved, opts.api_key, "applied", applied)
      end
      position = next_cursor
    end

    if not data.hasMore then
      return { ok = true, applied = applied }
    end
    if page == MAX_PULL_PAGES then
      return {
        ok = false,
        applied = applied,
        code = "TRUNCATED",
        action = "retry",
        err = "pull stopped after "
          .. MAX_PULL_PAGES
          .. " pages; more changes remain on the server — run sync again",
      }
    end
  end

  return { ok = true, applied = applied }
end

return M
