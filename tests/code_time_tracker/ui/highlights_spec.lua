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

  it("shouldReapplyAfterAColorschemeChange when the scheme clears highlights", function()
    highlights.setup()
    -- A theme override is cleared by the next colorscheme; the default link returns.
    vim.api.nvim_set_hl(0, "CodeTimeTrackerTitle", { fg = 0xff0000 })
    vim.cmd "colorscheme habamax"
    assert.are.equal(
      "Title",
      vim.api.nvim_get_hl(0, { name = "CodeTimeTrackerTitle", link = true }).link
    )
    vim.cmd "colorscheme default"
  end)
end)
