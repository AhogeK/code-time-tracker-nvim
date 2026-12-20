--- The user commands: summary scratch buffer, sync round and plugin status.
local M = {}

local connection = require "code_time_tracker.storage.connection"
local stats = require "code_time_tracker.stats"
local statusline = require "code_time_tracker.ui.statusline"
local storage = require "code_time_tracker.storage"
local sync = require "code_time_tracker.sync"

local SUMMARY_FILE_TYPE = "code-time-tracker-summary"
local SUMMARY_TITLE = "Code Time Tracker Summary"
local TOP_ENTRIES = 5

--- Subcommands accepted by `:CodeTimeTracker`.
---@type string[]
M.subcommands = { "sync", "status" }

local last_sync_error = nil

--- The effective configuration after `setup()` ran.
---@return CodeTimeTrackerConfig
local function config()
  return require("code_time_tracker").config
end

---@param code integer?
---@return boolean busy
local function is_busy(code)
  return type(code) == "number" and storage.errors.is_busy(code)
end

---@return CttDb? db
---@return { ok: boolean, code?: integer, err?: string }? failure
local function open_database()
  local cfg = config()
  local opened = storage.open {
    path = cfg.database_path,
    busy_timeout_ms = cfg.busy_timeout_ms,
  }
  if not opened.ok then
    return nil, opened
  end
  return opened.db, nil
end

---@param db CttDb
---@return string? last_sync
local function last_sync_at(db)
  local result = connection.query(
    db,
    "SELECT last_sync_at FROM sync_cursor WHERE last_sync_at IS NOT NULL "
      .. "ORDER BY last_sync_at DESC LIMIT 1"
  )
  if result.ok and result.rows[1] and type(result.rows[1].last_sync_at) == "string" then
    return result.rows[1].last_sync_at
  end
  return nil
end

---@param db CttDb
---@return string[]
local function sync_section(db)
  local lines = {}
  if not sync.enabled() then
    lines[#lines + 1] = "Sync is disabled."
    return lines
  end
  lines[#lines + 1] = "Sync is configured."
  local last_sync = db and last_sync_at(db) or nil
  lines[#lines + 1] = "Last sync: " .. (last_sync or "never")
  if last_sync_error then
    lines[#lines + 1] = "Last error: " .. last_sync_error
  end
  return lines
end

---@param lines string[]
---@param title string
---@param entries { name: string, seconds: integer }[]
local function add_ranked(lines, title, entries)
  lines[#lines + 1] = ""
  lines[#lines + 1] = title
  if #entries == 0 then
    lines[#lines + 1] = "  None recorded yet."
    return
  end
  for index = 1, math.min(#entries, TOP_ENTRIES) do
    local entry = entries[index]
    lines[#lines + 1] =
      string.format("  %-20s %s", entry.name, statusline.format_duration(entry.seconds))
  end
end

---@return string content
local function build_summary()
  local lines = { SUMMARY_TITLE, "" }
  local db, failure = open_database()
  if not db then
    if failure and is_busy(failure.code) then
      lines[#lines + 1] = "The shared database is busy; try again."
    else
      lines[#lines + 1] = "The shared database is not available."
      lines[#lines + 1] = "Open the JetBrains plugin once to create it."
    end
    return table.concat(lines, "\n")
  end

  local probe = storage.sessions.list(db, { limit = 1 })
  if not probe.ok then
    storage.close(db)
    if is_busy(probe.code) then
      lines[#lines + 1] = "The shared database is busy; try again."
    else
      lines[#lines + 1] = "The shared database is not available."
      lines[#lines + 1] = "Open the JetBrains plugin once to create it."
    end
    return table.concat(lines, "\n")
  end

  if #probe.rows == 0 then
    lines[#lines + 1] = "No sessions recorded yet."
    lines[#lines + 1] = ""
    lines[#lines + 1] = "Sync"
    for _, line in ipairs(sync_section(db)) do
      lines[#lines + 1] = "  " .. line
    end
    storage.close(db)
    return table.concat(lines, "\n")
  end

  local summary = stats.summary { db = db }
  local languages = stats.languages { db = db, start = 0 }
  local projects = stats.projects { db = db, start = 0 }
  local sync_lines = sync_section(db)
  storage.close(db)

  lines[#lines + 1] = "Today:   " .. statusline.format_duration(summary.today)
  lines[#lines + 1] = "Week:    " .. statusline.format_duration(summary.week)
  lines[#lines + 1] = "Month:   " .. statusline.format_duration(summary.month)
  lines[#lines + 1] = "Year:    " .. statusline.format_duration(summary.year)
  lines[#lines + 1] = "Total:   " .. statusline.format_duration(summary.total)
  add_ranked(lines, "Top languages", languages)
  add_ranked(lines, "Top projects", projects)
  lines[#lines + 1] = ""
  lines[#lines + 1] = "Sync"
  for _, line in ipairs(sync_lines) do
    lines[#lines + 1] = "  " .. line
  end
  return table.concat(lines, "\n")
end

---@param win integer
local function close_window(win)
  if not vim.api.nvim_win_is_valid(win) then
    return
  end
  if not pcall(vim.api.nvim_win_close, win, true) then
    pcall(vim.cmd, "enew")
  end
end

---@return boolean? ok
local function open_summary_buffer()
  local content
  local ok, built = pcall(build_summary)
  if ok then
    content = built
  else
    content = "The Code Time Tracker summary could not be read: " .. tostring(built)
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(content, "\n", { plain = true }))
  vim.bo[buf].filetype = SUMMARY_FILE_TYPE
  vim.bo[buf].modified = false
  vim.bo[buf].modifiable = false

  vim.cmd "belowright split"
  local win = vim.api.nvim_get_current_win()
  vim.api.nvim_win_set_buf(win, buf)
  vim.api.nvim_set_option_value("winbar", " " .. SUMMARY_TITLE .. " ", { win = win })
  vim.api.nvim_set_option_value("number", false, { win = win })
  vim.api.nvim_set_option_value("relativenumber", false, { win = win })

  local function close_buffer()
    close_window(win)
  end
  vim.keymap.set("n", "q", close_buffer, {
    buffer = buf,
    silent = true,
    nowait = true,
    desc = "Close the Code Time Tracker summary",
  })
  vim.keymap.set("n", "<C-w>", close_buffer, {
    buffer = buf,
    silent = true,
    nowait = true,
    desc = "Close the Code Time Tracker summary",
  })
  return true
end

--- Open the read-only summary scratch buffer.
---@return { ok: boolean, err?: string }
function M.open_summary()
  local ok, err = pcall(open_summary_buffer)
  if not ok then
    return { ok = false, err = tostring(err) }
  end
  return { ok = true }
end

--- Run one sync round and report the result.
---@return { ok: boolean, pulled?: integer, pushed?: integer, err?: string }
function M.run_sync()
  if not sync.enabled() then
    vim.notify("Sync is disabled.", vim.log.levels.INFO)
    return { ok = false, err = "Sync is disabled." }
  end
  local result = sync.sync_once()
  if result.ok then
    last_sync_error = nil
    statusline.refresh()
    vim.notify(
      string.format("Sync complete: pulled %d, pushed %d", result.pulled or 0, result.pushed or 0),
      vim.log.levels.INFO
    )
    return result
  end
  last_sync_error = result.err or "sync failed"
  vim.notify("Sync failed: " .. last_sync_error, vim.log.levels.ERROR)
  return result
end

---@return boolean on
local function tracking_enabled()
  local ok, autocmds = pcall(vim.api.nvim_get_autocmds, { group = "CodeTimeTrackerActivity" })
  return ok and type(autocmds) == "table" and #autocmds > 0
end

---@return string state
local function database_state()
  local db, failure = open_database()
  if not db then
    if failure and is_busy(failure.code) then
      return "busy"
    end
    return "unavailable"
  end
  local probe = storage.sessions.list(db, { limit = 1 })
  storage.close(db)
  if not probe.ok then
    return is_busy(probe.code) and "busy" or "unavailable"
  end
  return "available"
end

---@return string? last_sync
local function last_sync_from_database()
  local db = open_database()
  if not db then
    return nil
  end
  local value = last_sync_at(db)
  storage.close(db)
  return value
end

--- The plugin state as text.
---@return string text
function M.status()
  local version = require("code_time_tracker.version").version
  local sync_enabled = sync.enabled()
  local lines = {
    "Code Time Tracker " .. version,
    "Tracking: " .. (tracking_enabled() and "on" or "off"),
    "Database: " .. database_state(),
    "Sync: " .. (sync_enabled and "configured" or "disabled"),
    "Last sync: " .. (sync_enabled and (last_sync_from_database() or "never") or "n/a"),
  }
  if last_sync_error then
    lines[#lines + 1] = "Last error: " .. last_sync_error
  end
  local text = table.concat(lines, "\n")
  vim.notify(text, vim.log.levels.INFO)
  return text
end

--- Register the `:CodeTimeTracker` user command. Idempotent.
function M.setup()
  vim.api.nvim_create_user_command("CodeTimeTracker", function(opts)
    local sub = opts.fargs[1]
    if sub == nil or sub == "" then
      M.open_summary()
    elseif sub == "sync" then
      M.run_sync()
    elseif sub == "status" then
      M.status()
    else
      vim.notify("Unknown CodeTimeTracker subcommand: " .. tostring(sub), vim.log.levels.ERROR)
    end
  end, {
    nargs = "*",
    desc = "Code Time Tracker summary, sync and status",
    complete = function(arg_lead)
      local matches = {}
      for _, name in ipairs(M.subcommands) do
        if name:sub(1, #arg_lead) == arg_lead then
          matches[#matches + 1] = name
        end
      end
      return matches
    end,
  })
end

return M
