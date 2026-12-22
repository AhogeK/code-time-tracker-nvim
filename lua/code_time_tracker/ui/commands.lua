--- The user commands: summary scratch buffer, sync round and plugin status.
local M = {}

local connection = require "code_time_tracker.storage.connection"
local clock = require "code_time_tracker.clock"
local stats = require "code_time_tracker.stats"
local period = require "code_time_tracker.stats.period"
local statusline = require "code_time_tracker.ui.statusline"
local storage = require "code_time_tracker.storage"
local sync = require "code_time_tracker.sync"

local SUMMARY_FILE_TYPE = "code-time-tracker-summary"
local SUMMARY_TITLE = "Code Time Tracker Statistics"
local TOP_ENTRIES = 5
local DAILY_ACTIVITY_DAYS = 366
local SPARKLINE_DAYS = 14
local SECONDS_PER_DAY = 86400
local SPARK_RAMP = { "▁", "▂", "▃", "▄", "▅", "▆", "▇", "█" }

--- Subcommands accepted by `:CodeTimeTracker`.
---@type string[]
M.subcommands = { "scope", "status", "sync" }

--- Statusline scopes in cycle order.
---@type string[]
M.scopes = { "today", "week", "month", "year", "total" }

--- Plug mapping that cycles the statusline scope without touching the open
--- session; map it to one key, for example
--- `vim.keymap.set("n", "<leader>ts", "<Plug>(CodeTimeTrackerCycleScope)")`.
M.CYCLE_SCOPE_MAPPING = "<Plug>(CodeTimeTrackerCycleScope)"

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

---@param count integer
---@return string
local function days_label(count)
  if count == 1 then
    return "1 day"
  end
  return count .. " days"
end

--- Pack separator-joined segments into lines that fit the window width.
---@param parts string[]
---@param columns integer
---@return string[]
local function wrap_segments(parts, columns)
  local rows = {}
  local current = nil
  for _, part in ipairs(parts) do
    local candidate = current and (current .. " · " .. part) or part
    if current ~= nil and vim.fn.strdisplaywidth("  " .. candidate) > columns then
      rows[#rows + 1] = "  " .. current
      candidate = part
    end
    current = candidate
  end
  if current ~= nil then
    rows[#rows + 1] = "  " .. current
  end
  return rows
end

---@param name string
---@param width integer
---@return string
local function truncate_name(name, width)
  if vim.fn.strdisplaywidth(name) <= width then
    return name
  end
  local result = ""
  local used = 0
  local index = 0
  while true do
    local char = vim.fn.strcharpart(name, index, 1)
    if char == "" then
      break
    end
    local char_width = vim.fn.strdisplaywidth(char)
    if used + char_width > width then
      break
    end
    result = result .. char
    used = used + char_width
    index = index + 1
  end
  return result
end

---@param text string
---@param width integer
---@return string
local function pad_right(text, width)
  local padding = width - vim.fn.strdisplaywidth(text)
  if padding <= 0 then
    return text
  end
  return text .. string.rep(" ", padding)
end

---@param lines string[]
---@param title string
---@param entries { name: string, seconds: integer }[]
local function add_distribution(lines, title, entries)
  lines[#lines + 1] = ""
  lines[#lines + 1] = title
  if #entries == 0 then
    lines[#lines + 1] = "  No recorded activity."
    return
  end

  local total = 0
  for _, entry in ipairs(entries) do
    total = total + entry.seconds
  end
  local displayed = {}
  local longest = 0
  for index = 1, math.min(#entries, TOP_ENTRIES) do
    local entry = entries[index]
    displayed[index] = entry
    longest = math.max(longest, vim.fn.strdisplaywidth(entry.name))
  end
  local rendered = {}
  local percent_width, duration_width = 6, 10
  for _, entry in ipairs(displayed) do
    local percent = statusline.format_percent(entry.seconds, total)
    local duration = statusline.format_compact(entry.seconds)
    percent_width = math.max(percent_width, vim.fn.strdisplaywidth(percent))
    duration_width = math.max(duration_width, vim.fn.strdisplaywidth(duration))
    rendered[#rendered + 1] = { entry = entry, percent = percent, duration = duration }
  end
  local name_width = math.max(1, math.min(16, longest))
  local columns = vim.o.columns or 80
  local bar_width = columns - (2 + name_width + 1 + percent_width + 1 + duration_width + 1)
  if bar_width < 8 then
    bar_width = 8
  elseif bar_width > 24 then
    bar_width = 24
  end
  local row_format = string.format("  %%s %%%ds %%%ds %%s", percent_width, duration_width)

  for _, row in ipairs(rendered) do
    local entry = row.entry
    local name = pad_right(truncate_name(entry.name, name_width), name_width)
    local filled = 0
    if total > 0 and entry.seconds > 0 then
      filled = math.floor((entry.seconds / total) * bar_width + 0.5)
      if filled < 1 then
        filled = 1
      elseif filled > bar_width then
        filled = bar_width
      end
    end
    local bar = string.rep("█", filled) .. string.rep("░", bar_width - filled)
    lines[#lines + 1] = string.format(row_format, name, row.percent, row.duration, bar)
  end
end

---@param days { date: string, seconds: integer }[]
---@return string sparkline 14 cells ending on the reference day
---@return integer max_day
local function build_sparkline(days)
  local values = {}
  local start_index = math.max(1, #days - SPARKLINE_DAYS + 1)
  for index = start_index, #days do
    values[#values + 1] = days[index].seconds
  end
  while #values < SPARKLINE_DAYS do
    table.insert(values, 1, 0)
  end

  local max_day = 0
  for _, seconds in ipairs(values) do
    if seconds > max_day then
      max_day = seconds
    end
  end

  local cells = {}
  for index, seconds in ipairs(values) do
    if seconds <= 0 or max_day <= 0 then
      -- A visible zero cell keeps the 14-day band readable instead of a gap.
      cells[index] = "·"
    else
      local level = math.ceil((seconds / max_day) * #SPARK_RAMP)
      if level < 1 then
        level = 1
      elseif level > #SPARK_RAMP then
        level = #SPARK_RAMP
      end
      cells[index] = SPARK_RAMP[level]
    end
  end
  return table.concat(cells), max_day
end

---@param lines string[]
---@param failure { ok: boolean, code?: integer, err?: string }?
local function add_unavailable(lines, failure)
  lines[#lines + 1] = "Statistics unavailable"
  if failure and is_busy(failure.code) then
    lines[#lines + 1] = "The shared database is busy; try again."
  else
    lines[#lines + 1] = "The shared database is not available."
    lines[#lines + 1] = "Open the JetBrains plugin once to create it."
  end
end

---@param lines string[]
---@param sync_lines string[]
local function add_sync(lines, sync_lines)
  lines[#lines + 1] = ""
  lines[#lines + 1] = "Sync"
  for _, line in ipairs(sync_lines) do
    lines[#lines + 1] = "  " .. line
  end
end

---@return string content
local function build_summary()
  local lines = {}
  local db, failure = open_database()
  if not db then
    add_unavailable(lines, failure)
    return table.concat(lines, "\n")
  end

  local probe = storage.sessions.list(db, { limit = 1 })
  if not probe.ok then
    storage.close(db)
    add_unavailable(lines, probe)
    return table.concat(lines, "\n")
  end

  if #probe.rows == 0 then
    local sync_lines = sync_section(db)
    storage.close(db)
    lines[#lines + 1] = "No coding activity recorded yet"
    lines[#lines + 1] =
      "Edit files in Neovim to start tracking. Statistics appear here after the first tracked session."
    add_sync(lines, sync_lines)
    return table.concat(lines, "\n")
  end

  local summary = stats.summary { db = db }
  local languages = stats.languages { db = db, start = 0 }
  local projects = stats.projects { db = db, start = 0 }
  local now = period.parse(clock.now_timestamp()) or 0
  local today_start = period.start_of(now, "day")
  local heatmap = stats.heatmap {
    db = db,
    start = today_start - (DAILY_ACTIVITY_DAYS - 1) * SECONDS_PER_DAY,
    ["end"] = today_start + SECONDS_PER_DAY,
  }
  local streaks = stats.streaks { db = db }
  local sync_lines = sync_section(db)
  storage.close(db)

  local active_days = 0
  for _, day in ipairs(heatmap.days) do
    if day.seconds > 0 then
      active_days = active_days + 1
    end
  end
  local sparkline, max_day = build_sparkline(heatmap.days)

  lines[#lines + 1] = "Summary"
  local cards = {
    { "Today", summary.today },
    { "Daily Avg", summary.daily_average or 0 },
    { "This Week", summary.week },
    { "This Month", summary.month },
    { "This Year", summary.year },
    { "Total", summary.total },
  }
  for _, card in ipairs(cards) do
    lines[#lines + 1] = string.format("  %-12s %s", card[1], statusline.format_compact(card[2]))
  end

  lines[#lines + 1] = ""
  lines[#lines + 1] = "Yearly Coding Activity"
  for _, row in
    ipairs(wrap_segments({
      string.format("Total Active Days: %d", active_days),
      string.format("Max Streak: %s", days_label(streaks.max)),
      string.format("Current Streak: %s", days_label(streaks.current)),
    }, vim.o.columns or 80))
  do
    lines[#lines + 1] = row
  end
  lines[#lines + 1] = "  Last 14 days (max "
    .. statusline.format_compact(max_day)
    .. "):  "
    .. sparkline

  add_distribution(lines, "Languages", languages)
  add_distribution(lines, "Projects", projects)
  add_sync(lines, sync_lines)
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

local SUMMARY_NS = vim.api.nvim_create_namespace "code_time_tracker_summary"
local SUMMARY_TITLES = {
  Summary = true,
  ["Yearly Coding Activity"] = true,
  Languages = true,
  Projects = true,
  Sync = true,
}

---@param buf integer
---@param lines string[]
local function apply_summary_highlights(buf, lines)
  local section = nil
  for index, line in ipairs(lines) do
    local row = index - 1
    if SUMMARY_TITLES[line] then
      section = line
      vim.api.nvim_buf_set_extmark(buf, SUMMARY_NS, row, 0, {
        line_hl_group = "CodeTimeTrackerTitle",
      })
    elseif section == "Summary" and line:match "^  %S" then
      vim.api.nvim_buf_set_extmark(buf, SUMMARY_NS, row, 2, {
        end_col = math.min(#line, 14),
        hl_group = "CodeTimeTrackerLabel",
      })
    elseif line:match "^  Last 14 days %(max .*%):" then
      local _, after = line:find "):  "
      if after then
        vim.api.nvim_buf_set_extmark(buf, SUMMARY_NS, row, after, {
          end_col = #line,
          hl_group = "CodeTimeTrackerSparkline",
        })
      end
    elseif (section == "Languages" or section == "Projects") and not line:match "^  No " then
      -- Plain search: a Lua character class would match UTF-8 continuation bytes.
      local bar_start = line:find("█", 1, true) or line:find("░", 1, true)
      if bar_start then
        local filled, empty = 0, 0
        for _ in line:gmatch "█" do
          filled = filled + 1
        end
        for _ in line:gmatch "░" do
          empty = empty + 1
        end
        if filled > 0 then
          vim.api.nvim_buf_set_extmark(buf, SUMMARY_NS, row, bar_start - 1, {
            end_col = bar_start - 1 + 3 * filled,
            hl_group = "CodeTimeTrackerBar",
          })
        end
        if empty > 0 then
          vim.api.nvim_buf_set_extmark(buf, SUMMARY_NS, row, bar_start - 1 + 3 * filled, {
            end_col = bar_start - 1 + 3 * (filled + empty),
            hl_group = "CodeTimeTrackerBarEmpty",
          })
        end
      end
    elseif section == "Sync" and line:match "^  %S" then
      vim.api.nvim_buf_set_extmark(buf, SUMMARY_NS, row, 0, {
        end_col = #line,
        hl_group = "CodeTimeTrackerLabel",
      })
    end
  end
end

---@return boolean? ok
local function open_summary_buffer()
  local content
  local ok, built = pcall(build_summary)
  if ok then
    content = built
  else
    content = "Statistics unavailable\nThe Code Time Tracker summary could not be read: "
      .. tostring(built)
  end
  local lines = vim.split(content, "\n", { plain = true })

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  apply_summary_highlights(buf, lines)
  vim.bo[buf].filetype = SUMMARY_FILE_TYPE
  vim.bo[buf].modified = false
  vim.bo[buf].modifiable = false

  vim.cmd "belowright split"
  local win = vim.api.nvim_get_current_win()
  vim.api.nvim_win_set_buf(win, buf)
  local content_height = #vim.split(content, "\n", { plain = true })
  local max_height = math.max(10, math.floor(vim.o.lines * 0.7))
  -- One extra row for the window bar so every summary line is visible.
  pcall(vim.api.nvim_win_set_height, win, math.min(content_height + 1, max_height))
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
    statusline.poll()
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

--- Set the statusline scope without restarting or flushing the open session.
---
--- Without a name the scope cycles today -> week -> month -> year -> total.
--- The statusline cache is refreshed immediately, so the new label and figure
--- show on the next redraw.
---@param name? string One of "today", "week", "month", "year", "total"; nil cycles.
---@return { ok: boolean, scope: string, err?: string }
function M.set_scope(name)
  local cfg = config()
  local current = cfg.statusline.scope
  local chosen = name
  if chosen == nil or chosen == "" then
    local next_index = 1
    for i, value in ipairs(M.scopes) do
      if value == current then
        next_index = i + 1
        break
      end
    end
    if next_index > #M.scopes then
      next_index = 1
    end
    chosen = M.scopes[next_index]
  end

  local valid = false
  for _, value in ipairs(M.scopes) do
    if value == chosen then
      valid = true
      break
    end
  end
  if not valid then
    local message = "Unknown statusline scope: "
      .. tostring(chosen)
      .. " (use "
      .. table.concat(M.scopes, ", ")
      .. ")"
    vim.notify(message, vim.log.levels.ERROR)
    return { ok = false, scope = current, err = message }
  end

  cfg.statusline.scope = chosen
  if chosen ~= current then
    -- The cached snapshot holds every scope, so a switch during an open
    -- session only changes the label and reuses the fixed baseline; only an
    -- idle switch re-reads the database right away.
    if require("code_time_tracker.tracking").current() == nil then
      statusline.refresh()
    else
      vim.cmd "redrawstatus"
    end
  end
  local label = statusline.PERIOD_LABELS[chosen] or chosen
  vim.notify("Statusline scope: " .. label .. " (" .. chosen .. ")", vim.log.levels.INFO)
  return { ok = true, scope = chosen }
end

--- Register the `:CodeTimeTracker` user command. Idempotent.
function M.setup()
  vim.api.nvim_create_user_command("CodeTimeTracker", function(opts)
    local sub = opts.fargs[1]
    if sub == nil or sub == "" then
      M.open_summary()
    elseif sub == "scope" then
      M.set_scope(opts.fargs[2])
    elseif sub == "sync" then
      M.run_sync()
    elseif sub == "status" then
      M.status()
    else
      vim.notify("Unknown CodeTimeTracker subcommand: " .. tostring(sub), vim.log.levels.ERROR)
    end
  end, {
    nargs = "*",
    desc = "Code Time Tracker summary, scope, sync and status",
    complete = function(arg_lead, cmd_line)
      local line = cmd_line or ""
      local parts = vim.split(line, "%s+", { trimempty = true })
      local trailing_space = line:match "%s$" ~= nil
      local candidates
      if #parts <= 1 or (#parts == 2 and not trailing_space) then
        candidates = M.subcommands
      elseif
        parts[2] == "scope"
        and ((#parts == 2 and trailing_space) or (#parts == 3 and not trailing_space))
      then
        candidates = M.scopes
      else
        candidates = {}
      end
      local matches = {}
      for _, name in ipairs(candidates) do
        if name:sub(1, #arg_lead) == arg_lead then
          matches[#matches + 1] = name
        end
      end
      return matches
    end,
  })
  vim.keymap.set("n", M.CYCLE_SCOPE_MAPPING, "<Cmd>CodeTimeTracker scope<CR>", {
    silent = true,
    desc = "Cycle the Code Time Tracker statusline scope",
  })
end

return M
