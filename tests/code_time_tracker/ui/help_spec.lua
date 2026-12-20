local commands = require "code_time_tracker.ui.commands"
local defaults = require "code_time_tracker.config"

local spec_dir = debug.getinfo(1, "S").source:sub(2):match "^(.*/)"
local doc_path = spec_dir .. "../../../doc/code-time-tracker.txt"

local function read_doc()
  local file = assert(io.open(doc_path, "rb"))
  local content = file:read "*a"
  file:close()
  return content
end

local function config_section(content)
  local start = content:find("4%. CONFIGURATION", 1)
  assert.truthy(start, "the help file has no CONFIGURATION section")
  local tail = content:sub(start)
  local next_section = tail:find("\n=+%s*\n%d+%.", 2)
  if next_section then
    return tail:sub(1, next_section)
  end
  return tail
end

local function documented_options(content)
  local names = {}
  for name in config_section(content):gmatch "\n%s*`([%w_%.]+)`" do
    names[name] = true
  end
  return names
end

local function resolve_default(name)
  local value = defaults
  for part in name:gmatch "[^%.]+" do
    if type(value) ~= "table" then
      return nil
    end
    value = value[part]
  end
  return value
end

local function command_lines(content)
  local commands_found = {}
  for line in content:gmatch "[^\n]+" do
    local name, sub = line:match "^:(CodeTimeTracker)%s*(%S*)"
    if name then
      commands_found[name] = commands_found[name] or {}
      if sub ~= "" then
        commands_found[name][sub] = true
      end
    end
  end
  return commands_found
end

describe("code_time_tracker help", function()
  it("shouldDocumentEveryOption when the help file is compared with the defaults", function()
    local content = read_doc()
    local documented = documented_options(content)
    local count = 0
    for _ in pairs(documented) do
      count = count + 1
    end
    assert.truthy(count > 0, "no options were found in the help file")

    for name in pairs(documented) do
      assert.is_not_nil(
        resolve_default(name),
        "the help file documents an option that is not in config.lua: " .. name
      )
    end

    for key, value in pairs(defaults) do
      assert.truthy(documented[key], "the help file does not document: " .. key)
      if type(value) == "table" then
        for nested in pairs(value) do
          local full = key .. "." .. nested
          assert.truthy(documented[full], "the help file does not document: " .. full)
        end
      end
    end
  end)

  it(
    "shouldDocumentEveryCommand when the help file is compared with the registered commands",
    function()
      commands.setup()
      local content = read_doc()
      local found = command_lines(content)

      assert.truthy(found.CodeTimeTracker, "the help file does not document :CodeTimeTracker")
      assert.are.equal(2, vim.fn.exists ":CodeTimeTracker")

      local documented_subs = {}
      for sub in pairs(found.CodeTimeTracker) do
        documented_subs[#documented_subs + 1] = sub
      end
      table.sort(documented_subs)

      local expected_subs = vim.deepcopy(commands.subcommands)
      table.sort(expected_subs)
      assert.are.same(expected_subs, documented_subs)
    end
  )

  it("shouldDocumentTheStatusline when the help file is read", function()
    local content = read_doc()
    assert.truthy(content:find("statusline()", 1, true))
    assert.truthy(content:find("⏱?", 1, true))
  end)
end)
