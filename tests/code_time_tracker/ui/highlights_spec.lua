local highlights = require "code_time_tracker.ui.highlights"

describe("code_time_tracker.ui.highlights", function()
  before_each(function()
    for name in pairs(highlights.links) do
      vim.api.nvim_set_hl(0, name, {})
    end
  end)

  it("shouldLinkEveryGroupToAStandardGroup when applied", function()
    highlights.setup()
    for name, target in pairs(highlights.links) do
      local def = vim.api.nvim_get_hl(0, { name = name, link = true })
      assert.are.equal(target, def.link, name)
    end
  end)

  it("shouldKeepAUserDefinition when the default is applied", function()
    vim.api.nvim_set_hl(0, "CodeTimeTrackerTitle", { fg = "#ff0000" })
    highlights.apply()
    local def = vim.api.nvim_get_hl(0, { name = "CodeTimeTrackerTitle", link = false })
    assert.are.equal(0xff0000, def.fg)
  end)

  it("shouldReapplyAfterTheColorSchemeEvent when a scheme cleared the groups", function()
    highlights.setup()
    for name in pairs(highlights.links) do
      vim.api.nvim_set_hl(0, name, {})
    end
    vim.api.nvim_exec_autocmds("ColorScheme", {})
    for name, target in pairs(highlights.links) do
      assert.are.equal(target, vim.api.nvim_get_hl(0, { name = name, link = true }).link, name)
    end
  end)

  it("shouldRestoreTheDefaultLink when a theme override is cleared", function()
    highlights.setup()
    vim.api.nvim_set_hl(0, "CodeTimeTrackerTitle", { fg = 0xff0000 })
    local ok, err = pcall(function()
      vim.cmd "colorscheme habamax"
      assert.are.equal(
        "Title",
        vim.api.nvim_get_hl(0, { name = "CodeTimeTrackerTitle", link = true }).link
      )
    end)
    vim.cmd "colorscheme default"
    if not ok then
      error(err)
    end
  end)
end)
