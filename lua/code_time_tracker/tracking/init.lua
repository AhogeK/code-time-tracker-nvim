--- Tracking write-back loop for the Code Time Tracker.
---
--- Editor activity opens and extends a session on the monotonic clock; an idle
--- timer closes the session and writes one row to the shared database. The two
--- clocks are never mixed: `vim.uv.now()` drives the idle maths and the wall
--- clock drives the stored timestamps.
local M = {}

local events = require "code_time_tracker.tracking.events"
local session = require "code_time_tracker.tracking.session"
local storage = require "code_time_tracker.storage"
local uuid = require "code_time_tracker.uuid"

local state = {
  running = false,
  db = nil,
  user_id = nil,
  session = nil,
  timer = nil,
  augroup_id = nil,
  pending = {},
  project_cache = {},
  last_error = nil,
}

--- The effective configuration after `setup()` ran.
---@return CodeTimeTrackerConfig
local function config()
  return require("code_time_tracker").config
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

--- Resolve the project name for a buffer, cached per buffer.
---@param bufnr integer
---@return string
local function project_name(bufnr)
  local cached = state.project_cache[bufnr]
  if cached ~= nil then
    return cached
  end

  local root = vim.fs.root(bufnr, { ".git" })
  local name
  if root then
    name = vim.fs.basename(root)
  else
    local buffer_name = vim.api.nvim_buf_get_name(bufnr)
    if buffer_name ~= "" then
      name = vim.fs.basename(vim.fs.dirname(buffer_name))
    end
    if name == nil or name == "" then
      name = vim.fs.basename(vim.uv.cwd() or "")
    end
  end

  state.project_cache[bufnr] = name
  return name
end

--- Insert one row, classifying a failure.
---@param row CttSessionRow
---@return boolean ok
---@return boolean retryable
---@return string? err
local function insert_row(row)
  row.user_id = state.user_id
  local result = storage.sessions.insert(state.db, row)
  if result.ok then
    return true, false, nil
  end
  if result.code and storage.errors.classify(result.code) == storage.errors.RETRYABLE then
    return false, true, result.err
  end
  return false, false, result.err
end

--- Notify the UI layer that at least one session row was persisted.
local function notify_session_written()
  vim.api.nvim_exec_autocmds("User", { pattern = "CodeTimeTrackerSessionWritten" })
end

--- Write every pending row.
---
--- Retryable (busy) rows stay pending for the next timer tick; a non-retryable
--- failure drops the row and is remembered so `M.stop()` can report it.
---@return string? err The error of the row that could not be written yet.
local function flush_pending()
  local written = false
  local function finish(err)
    if written then
      notify_session_written()
    end
    return err
  end

  while #state.pending > 0 do
    local entry = state.pending[1]
    local ok, retryable, err = insert_row(entry.row)
    if ok then
      table.remove(state.pending, 1)
      written = true
    elseif retryable then
      return finish(err or "shared database is busy")
    else
      table.remove(state.pending, 1)
      state.last_error = err or "failed to write a session row"
    end
  end
  return finish(nil)
end

--- Open a session for the current activity if none is open.
---@param now_ms integer
local function open_session(now_ms)
  local bufnr = vim.api.nvim_get_current_buf()
  local version = vim.version()
  state.session = session.new {
    session_uuid = uuid.v4(),
    project_name = project_name(bufnr),
    language = vim.bo[bufnr].filetype,
    platform = platform_name(),
    ide_name = "Neovim",
    ide_version = string.format("%d.%d.%d", version.major, version.minor, version.patch),
    start_time = os.date "%Y-%m-%dT%H:%M:%S",
    now_ms = now_ms,
  }
end

--- Record one activity and open a session when this is the first one.
---@param activity CttActivity
local function handle_activity(activity)
  local _ = activity
  if not state.running then
    return
  end
  local now_ms = vim.uv.now()
  if state.session == nil then
    open_session(now_ms)
  end
  state.session = session.on_activity(state.session, now_ms)
end

--- Close the open session and queue its row for writing.
---@param now_ms integer
local function close_session(now_ms)
  if state.session == nil then
    return
  end
  local closed = session.close(state.session, now_ms, config().idle_threshold_ms)
  state.session = nil
  if closed.ok then
    state.pending[#state.pending + 1] = { row = closed.row }
  end
end

--- One idle check: close an idle session and flush pending rows.
local function tick()
  if not state.running then
    return
  end
  local now_ms = vim.uv.now()
  if state.session and session.is_idle(state.session, now_ms, config().idle_threshold_ms) then
    close_session(now_ms)
  end
  flush_pending()
end

--- Start tracking.
---@param opts? { buffer?: integer }
---@return { ok: boolean, err?: string }
function M.start(opts)
  if state.running then
    return { ok = true }
  end

  local cfg = config()
  local opened = storage.open {
    path = cfg.database_path,
    busy_timeout_ms = cfg.busy_timeout_ms,
  }
  if not opened.ok then
    return { ok = false, err = opened.err, code = opened.code }
  end

  local resolved = storage.identity.resolve(opened.db)
  if not resolved.ok then
    storage.connection.close(opened.db)
    return { ok = false, err = resolved.err, code = resolved.code }
  end

  state.db = opened.db
  state.user_id = resolved.user_id
  state.session = nil
  state.pending = {}
  state.project_cache = {}
  state.last_error = nil
  state.running = true

  if opts and opts.buffer and vim.api.nvim_buf_is_valid(opts.buffer) then
    project_name(opts.buffer)
  end

  events.start(handle_activity)

  local augroup_id = vim.api.nvim_create_augroup("CodeTimeTrackerTracking", { clear = true })
  state.augroup_id = augroup_id
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = augroup_id,
    callback = function()
      M.stop()
    end,
  })

  local timer = vim.uv.new_timer()
  state.timer = timer
  timer:start(cfg.idle_check_interval_ms, cfg.idle_check_interval_ms, vim.schedule_wrap(tick))

  return { ok = true }
end

--- Stop tracking; flush the open session.
---@return { ok: boolean, err?: string }
function M.stop()
  if not state.running then
    return { ok = true }
  end

  local now_ms = vim.uv.now()
  close_session(now_ms)
  local pending_err = flush_pending()

  if state.timer then
    state.timer:stop()
    state.timer:close()
    state.timer = nil
  end
  events.stop()
  if state.augroup_id then
    pcall(vim.api.nvim_del_augroup_by_id, state.augroup_id)
    state.augroup_id = nil
  end

  if state.db then
    storage.connection.close(state.db)
    state.db = nil
  end

  local err = pending_err or state.last_error
  state.running = false
  state.user_id = nil
  state.session = nil
  state.pending = {}
  state.project_cache = {}
  state.last_error = nil

  if err then
    return { ok = false, err = err }
  end
  return { ok = true }
end

--- The currently open session.
---@return CttSessionState?
function M.current()
  return state.session
end

return M
