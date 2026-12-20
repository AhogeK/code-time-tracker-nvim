local credentials = require "code_time_tracker.credentials"

local function make_key(prefix, secret)
  return "cttak_" .. prefix .. "_" .. secret
end

local VALID_PREFIX = "a1b2c3d4"
local VALID_SECRET = string.rep("s", 32)
local VALID_KEY = make_key(VALID_PREFIX, VALID_SECRET)

describe("code_time_tracker.credentials", function()
  local original_data_home
  local original_user_profile
  local temp_root

  before_each(function()
    original_data_home = vim.env.XDG_DATA_HOME
    original_user_profile = vim.env.USERPROFILE
    temp_root = vim.fn.tempname() .. "-ctt-credentials"
    vim.env.XDG_DATA_HOME = temp_root
  end)

  after_each(function()
    vim.env.XDG_DATA_HOME = original_data_home
    vim.env.USERPROFILE = original_user_profile
    vim.fn.delete(temp_root, "rf")
  end)

  it("shouldRoundTripTheKey when a valid key is written", function()
    assert.is_false(credentials.has_key())
    assert.is_nil(credentials.read())

    local written = credentials.write(VALID_KEY)
    assert.is_true(written.ok, written.err)
    assert.is_true(credentials.has_key())
    assert.are.equal(VALID_KEY, credentials.read())
    assert.are.equal(
      vim.fn.stdpath "data" .. "/code-time-tracker/credentials.json",
      credentials.path()
    )
  end)

  it("shouldUseOwnerOnlyFileMode when the key is written", function()
    if vim.fn.has "win32" == 1 then
      return
    end
    local written = credentials.write(VALID_KEY)
    assert.is_true(written.ok, written.err)

    local stat = vim.uv.fs_stat(credentials.path())
    assert.is_not_nil(stat)
    -- 0600 = 384
    assert.are.equal(384, stat.mode % 512)
  end)

  it("shouldRejectMalformedKey when the key shape is wrong", function()
    for _, bad in ipairs {
      "",
      "not-a-key",
      "cttak_short_" .. VALID_SECRET,
      make_key(VALID_PREFIX, "too-short"),
      make_key(VALID_PREFIX, VALID_SECRET .. "x"),
      "wrong__" .. VALID_SECRET,
    } do
      local written = credentials.write(bad)
      assert.is_false(written.ok, "expected rejection for: " .. bad)
      assert.is_string(written.err)
      assert.is_false(credentials.has_key())
    end
  end)

  it("shouldRedactTheSecret when a key is displayed", function()
    local redacted = credentials.redact(VALID_KEY)

    assert.is_truthy(redacted:find("cttak_" .. VALID_PREFIX, 1, true))
    assert.is_truthy(redacted:find("…", 1, true))
    assert.is_nil(redacted:find(VALID_SECRET, 1, true))
  end)

  it("shouldReturnEmptyString when redacting no key", function()
    assert.are.equal("", credentials.redact(nil))
    assert.are.equal("", credentials.redact "")
  end)

  it("shouldRemoveTheKey when cleared", function()
    assert.is_true(credentials.write(VALID_KEY).ok)
    local cleared = credentials.clear()

    assert.is_true(cleared.ok, cleared.err)
    assert.is_false(credentials.has_key())
    assert.is_nil(credentials.read())

    local cleared_again = credentials.clear()
    assert.is_true(cleared_again.ok, cleared_again.err)
  end)
end)
