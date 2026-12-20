--- Decide how a local row reacts to a remote session snapshot.
---
--- The priority order is the server's (`ConflictResolver.java`), highest first:
--- a delete beats an edit; identical content is skipped; the larger
--- `serverVersion` wins; the larger `clientVersion` wins; the later
--- `clientModifiedAt` wins; otherwise the local row stays and the conflict is
--- recorded by the caller.
local M = {}

local time = require "code_time_tracker.sync.time"

---@param value any
---@return boolean
local function as_bool(value)
  if type(value) == "number" then
    return value ~= 0
  end
  return value == true
end

---@param value any
---@return number
local function as_version(value)
  if type(value) == "number" then
    return value
  end
  return 0
end

--- Convert an Instant to local wall-clock so local and remote strings sort
--- on the same axis.
---@param value any
---@return string
local function normalize_time(value)
  if type(value) ~= "string" then
    return ""
  end
  if value:match "[Zz]$" or value:match "[+-]%d%d:%d%d$" then
    local converted = time.instant_to_local(value)
    if converted then
      return converted
    end
  end
  return value
end

---@param row table
---@return table
local function local_view(row)
  return {
    project_name = row.project_name or row.projectName or "",
    language = row.language or "",
    start_time = normalize_time(row.start_time or row.startTime),
    end_time = normalize_time(row.end_time or row.endTime),
    deleted = as_bool(row.is_deleted ~= nil and row.is_deleted or row.deleted),
    server_version = as_version(row.server_version or row.serverVersion),
    client_version = as_version(row.sync_version or row.clientVersion),
    modified_at = normalize_time(row.last_modified or row.clientModifiedAt),
  }
end

---@param row table
---@return table
local function remote_view(row)
  return {
    project_name = row.projectName or row.project_name or "",
    language = row.language or "",
    start_time = normalize_time(row.startTime or row.start_time),
    end_time = normalize_time(row.endTime or row.end_time),
    deleted = as_bool(row.deleted ~= nil and row.deleted or row.is_deleted),
    server_version = as_version(row.serverVersion or row.server_version),
    client_version = as_version(row.clientVersion or row.sync_version),
    modified_at = normalize_time(row.clientModifiedAt or row.last_modified),
  }
end

---@param local_state table
---@param remote_state table
---@return boolean
local function same_content(local_state, remote_state)
  return local_state.project_name == remote_state.project_name
    and local_state.language == remote_state.language
    and local_state.start_time == remote_state.start_time
    and local_state.end_time == remote_state.end_time
    and local_state.deleted == remote_state.deleted
end

---@param remote_deleted boolean
---@return string
local function apply_action(remote_deleted)
  return remote_deleted and "delete" or "update"
end

--- Decide what happens to a local row when a remote row arrives.
---@param local_row table
---@param remote table
---@return { action: "skip" | "update" | "delete" | "keep_local", reason: string }
function M.resolve(local_row, remote)
  local local_state = local_view(local_row or {})
  local remote_state = remote_view(remote or {})

  -- 1. A delete wins over an edit.
  if local_state.deleted ~= remote_state.deleted then
    if remote_state.deleted then
      return { action = "delete", reason = "remote_delete_wins" }
    end
    return { action = "keep_local", reason = "local_delete_wins" }
  end

  -- 2. Identical content is a no-op.
  if same_content(local_state, remote_state) then
    return { action = "skip", reason = "identical_content" }
  end

  -- 3. The larger server version wins, only when both sides have one.
  if
    local_state.server_version > 0
    and remote_state.server_version > 0
    and local_state.server_version ~= remote_state.server_version
  then
    if remote_state.server_version > local_state.server_version then
      return { action = apply_action(remote_state.deleted), reason = "server_version" }
    end
    return { action = "keep_local", reason = "server_version" }
  end

  -- 4. The larger client version wins.
  if local_state.client_version ~= remote_state.client_version then
    if remote_state.client_version > local_state.client_version then
      return { action = apply_action(remote_state.deleted), reason = "client_version" }
    end
    return { action = "keep_local", reason = "client_version" }
  end

  -- 5. The later modification wins.
  if local_state.modified_at ~= remote_state.modified_at then
    if remote_state.modified_at > local_state.modified_at then
      return { action = apply_action(remote_state.deleted), reason = "client_modified_at" }
    end
    return { action = "keep_local", reason = "client_modified_at" }
  end

  -- 6. Otherwise keep the local row and record the conflict.
  return { action = "keep_local", reason = "conflict" }
end

return M
