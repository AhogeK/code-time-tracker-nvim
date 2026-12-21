-- Editor activity listener for the Code Time Tracker.

---@class CttActivity
---@field at_ms integer Monotonic milliseconds from clock.now_ms()
---@field kind string "cursor" | "text" | "insert_leave" | "buf_enter" | "win_enter" | "scroll" | "save"

local clock = require "code_time_tracker.clock"

local M = {}

local augroup_id = nil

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
