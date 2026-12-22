--- Tracking write-back loop for the Code Time Tracker.
---
--- Editor activity opens and extends a session on the monotonic clock; an idle
--- timer closes the session and writes one row to the shared database. The two
--- clocks are never mixed: `clock.now_ms()` drives the idle maths and the wall
--- clock drives the stored timestamps.
local M = {}

local clock = require "code_time_tracker.clock"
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

--- Notify the UI layer that a new session opened (the first activity after an
--- idle gap, a scope switch or a fresh start).
local function notify_session_started()
  vim.api.nvim_exec_autocmds("User", { pattern = "CodeTimeTrackerSessionStarted" })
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
    start_time = clock.now_timestamp(),
    now_ms = now_ms,
  }
  state.session.bufnr = bufnr
end

local close_session

--- Whether a buffer still belongs to the open session's (project, language).
---@param session_state CttSessionState
---@param bufnr integer
---@return boolean
local function same_scope(session_state, bufnr)
  return session_state.language == vim.bo[bufnr].filetype
    and session_state.project_name == project_name(bufnr)
end

--- Whether a buffer is a local, editable file document.
---
--- Matches the clients' rule that only local writable files are tracked
--- (JetBrains `vFile.isInLocalFileSystem && vFile.isWritable`, VS Code
--- `scheme === 'file' && writable`): special buffers (terminal, help, prompt,
--- quickfix, nofile), unmodifiable and read-only (`nvim -R`, `:view`) documents
--- are not.
---@param bufnr integer
---@return boolean
local function trackable_buffer(bufnr)
  if vim.api.nvim_buf_get_name(bufnr) == "" then
    return false
  end
  local options = vim.bo[bufnr]
  if options.buftype ~= "" then
    return false
  end
  return options.modifiable and not options.readonly
end

--- Record one activity and open a session when this is the first one.
---
--- One row is one (project, language) pair: moving to a buffer of another
--- filetype or project ends the open session and starts a new one, which is
--- the JetBrains client's split rule.
---@param activity CttActivity
local function handle_activity(activity)
  local _ = activity
  if not state.running then
    return
  end
  local now_ms = clock.now_ms()
  local bufnr = vim.api.nvim_get_current_buf()
  -- Only local, editable file buffers are tracked; a scratch buffer (for
  -- example the one Neovim falls back to after deleting the current one), a
  -- terminal, help or quickfix buffer, or a read-only document is not a file
  -- to count.
  if not trackable_buffer(bufnr) then
    -- Leaving a tracked file for a non-code surface (help, terminal, quickfix,
    -- a read-only view) ends its session at that moment instead of letting the
    -- live clock keep counting through the idle tail.
    if state.session ~= nil then
      close_session(now_ms)
      flush_pending()
    end
    return
  end
  if state.session ~= nil and not same_scope(state.session, bufnr) then
    close_session(now_ms)
    flush_pending()
  end
  if state.session == nil then
    open_session(now_ms)
    notify_session_started()
  end
  state.session = session.on_activity(state.session, now_ms)
  state.session.bufnr = bufnr
end

--- Close the open session and queue its row for writing.
---
--- The idle path credits the idle tail (last activity + threshold); every
--- other close (split, buffer wipe, explicit flush, exit) ends at the current
--- time, like the JetBrains clients.
---@param now_ms integer
---@param credit_idle? boolean
function close_session(now_ms, credit_idle)
  if state.session == nil then
    return
  end
  local closed
  if credit_idle then
    closed = session.close(state.session, now_ms, config().idle_threshold_ms)
  else
    closed = session.close_now(state.session, now_ms)
  end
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
  local now_ms = clock.now_ms()
  if state.session and session.is_idle(state.session, now_ms, config().idle_threshold_ms) then
    close_session(now_ms, true)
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
  -- A page of the tracked project going away ends its session right there.
  vim.api.nvim_create_autocmd({ "BufDelete", "BufWipeout" }, {
    group = augroup_id,
    callback = function(args)
      if not state.running or state.session == nil then
        return
      end
      local bufnr = args.buf
      if bufnr == nil or not vim.api.nvim_buf_is_valid(bufnr) then
        return
      end
      if state.session.bufnr == bufnr then
        local now_ms = clock.now_ms()
        close_session(now_ms)
        flush_pending()
      end
    end,
  })

  local timer = vim.uv.new_timer()
  state.timer = timer
  timer:start(cfg.idle_check_interval_ms, cfg.idle_check_interval_ms, vim.schedule_wrap(tick))

  return { ok = true }
end

--- Flush the open session: close it at the current time and write every
--- pending row. Used when `setup()` runs again (a settings change).
---@return { ok: boolean, err?: string }
function M.flush()
  if not state.running then
    return { ok = true }
  end
  local now_ms = clock.now_ms()
  close_session(now_ms)
  local err = flush_pending()
  if err then
    return { ok = false, err = err }
  end
  return { ok = true }
end

--- Stop tracking; flush the open session.
---@return { ok: boolean, err?: string }
function M.stop()
  if not state.running then
    return { ok = true }
  end

  local now_ms = clock.now_ms()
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
