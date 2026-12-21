-- The clock module: the single time source, and the guarantee that no other
-- module reads the host clock directly.

local clock = require "code_time_tracker.clock"
local spec_dir = debug.getinfo(1, "S").source:sub(2):match "^(.*/)"
local plugin_root = vim.fn.fnamemodify(spec_dir .. "../..", ":p")

describe("code_time_tracker.clock", function()
  after_each(function()
    clock.set(nil)
  end)

  it("shouldUse the host clock when no replacement is set", function()
    assert.is_number(clock.now_ms())
    assert.is_number(clock.now_epoch())
    assert.matches("^%d%d%d%d%-%d%d%-%d%dT%d%d:%d%d:%d%d$", clock.now_timestamp())
  end)

  it("shouldUse the replacement clock when set", function()
    clock.set {
      now_ms = function()
        return 1234
      end,
      now_epoch = function()
        return 42
      end,
      now_timestamp = function()
        return "2026-12-21T00:00:00"
      end,
    }

    assert.are.equal(1234, clock.now_ms())
    assert.are.equal(42, clock.now_epoch())
    assert.are.equal("2026-12-21T00:00:00", clock.now_timestamp())
  end)

  it("shouldFindNoDirectClockReads when scanning every lua module", function()
    local offenders = {}
    local files = vim.fn.glob(plugin_root .. "lua/**/*.lua", false, true)
    assert.is_true(#files > 0)

    for _, path in ipairs(files) do
      if not path:match "code_time_tracker/clock%.lua$" then
        local lines = vim.fn.readfile(path)
        for index, line in ipairs(lines) do
          local code = line:gsub("%-%-.*$", "")
          if code:find "vim%.uv%.now" then
            offenders[#offenders + 1] = path .. ":" .. index .. " uses vim.uv.now"
          end
          if code:find "os%.time%s*%(%s*%)" then
            offenders[#offenders + 1] = path .. ":" .. index .. " calls os.time()"
          end
          if code:find "os%.date%s*[\"']" then
            offenders[#offenders + 1] = path .. ":" .. index .. " reads os.date"
          end
          local args = code:match "os%.date%s*(%b())"
          if args and not args:find(",", 1, true) then
            offenders[#offenders + 1] = path .. ":" .. index .. " reads os.date with one argument"
          end
        end
      end
    end

    assert.are.same({}, offenders)
  end)
end)
