-- Editor activity listener for the Code Time Tracker.

---@class CttActivity
---@field at_ms integer Monotonic milliseconds from clock.now_ms()
---@field kind string "cursor" | "text" | "insert_leave" | "buf_enter" | "win_enter" | "scroll" | "save"

local clock = require "code_time_tracker.clock"

local M = {}

local augroup_id = nil

--- Whether a `WinScrolled` event payload came from a window resize rather than
--- from scrolling.
---
--- A terminal or window resize makes Neovim fire `WinScrolled` too: the viewport
--- moves to keep the cursor visible while the window's height or width changes.
--- A real scroll only moves `topline`/`leftcol` and never changes the size.
---@param event table `vim.v.event` inside a `WinScrolled` autocmd
---@return boolean
function M.is_resize_scroll(event)
  if type(event) ~= "table" then
    return false
  end
  for key, change in pairs(event) do
    if key ~= "all" and type(change) == "table" then
      if (change.height or 0) ~= 0 or (change.width or 0) ~= 0 then
        return true
      end
    end
  end
  return false
end

-- Neovim fires BufEnter/WinEnter for the file named on the command line before
-- startup finishes; that is not user interaction. The JetBrains and VS Code
-- clients also open no session until the first real action.
local entered = vim.v.vim_did_enter == 1
if not entered then
  local startup_group = vim.api.nvim_create_augroup("CodeTimeTrackerStartup", { clear = true })
  vim.api.nvim_create_autocmd("VimEnter", {
    group = startup_group,
    once = true,
    callback = function()
      entered = true
      vim.api.nvim_del_augroup_by_id(startup_group)
    end,
  })
end

local activity_events = {
  { event = "CursorMoved", kind = "cursor" },
  { event = "CursorMovedI", kind = "cursor" },
  { event = "TextChanged", kind = "text" },
  { event = "TextChangedI", kind = "text" },
  { event = "TextChangedP", kind = "text" },
  { event = "InsertLeave", kind = "insert_leave" },
  { event = "BufEnter", kind = "buf_enter" },
  { event = "WinEnter", kind = "win_enter" },
  { event = "WinScrolled", kind = "scroll" },
  { event = "BufWritePost", kind = "save" },
}

--- Start listening for editor activity.
---@param on_activity fun(activity: CttActivity)
---@return integer group_id
function M.start(on_activity)
  M.stop()

  local group_id = vim.api.nvim_create_augroup("CodeTimeTrackerActivity", { clear = true })
  augroup_id = group_id

  for _, spec in ipairs(activity_events) do
    local kind = spec.kind
    vim.api.nvim_create_autocmd(spec.event, {
      group = group_id,
      callback = function()
        if not entered then
          return
        end
        if kind == "scroll" and M.is_resize_scroll(vim.v.event) then
          return
        end
        on_activity { at_ms = clock.now_ms(), kind = kind }
      end,
    })
  end

  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group_id,
    callback = function()
      M.stop()
    end,
  })

  return group_id
end

--- Stop listening and release every handle. Idempotent.
function M.stop()
  if augroup_id == nil then
    return
  end

  local group_id = augroup_id
  augroup_id = nil
  pcall(vim.api.nvim_del_augroup_by_id, group_id)
end

return M
