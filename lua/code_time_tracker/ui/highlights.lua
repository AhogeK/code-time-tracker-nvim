--- Theme-friendly highlight groups for the summary window.
---
--- The plugin never sets literal colours. Every group links to a canonical
--- Neovim group with `default = true`, so a colorscheme (or the user) can
--- override any group and the plugin only supplies a fallback. The links are
--- re-applied on `ColorScheme` because switching themes clears highlight
--- definitions. See `:h code-time-tracker-highlights`.
local M = {}

--- Default links keyed by the plugin's highlight group.
---@type table<string, string>
M.links = {
  CodeTimeTrackerTitle = "Title",
  CodeTimeTrackerLabel = "Comment",
  CodeTimeTrackerBar = "Identifier",
  CodeTimeTrackerBarEmpty = "Comment",
  CodeTimeTrackerSparkline = "Special",
}

--- Apply the default links. Definitions that already exist win, while a group
--- that was cleared (e.g. by a colorscheme) is restored.
function M.apply()
  for name, target in pairs(M.links) do
    local defined = next(vim.api.nvim_get_hl(0, { name = name, link = true, create = false }))
      ~= nil
    vim.api.nvim_set_hl(0, name, { link = target, default = defined })
  end
end

--- Re-apply the links after every `:colorscheme`.
function M.setup()
  local group = vim.api.nvim_create_augroup("CodeTimeTrackerHighlights", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = M.apply,
  })
  M.apply()
end

return M
