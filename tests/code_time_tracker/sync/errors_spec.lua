local errors = require "code_time_tracker.sync.errors"

describe("code_time_tracker.sync.errors", function()
  it("shouldParseFlatErrorBody when the server sends an ErrorResponse", function()
    local body = vim.json.encode {
      code = "AUTH_010",
      message = "API key is missing",
      httpStatus = 401,
      timestamp = "2026-08-25T10:30:00Z",
    }

    local parsed = errors.parse(401, body)

    assert.is_not_nil(parsed)
    assert.are.equal("AUTH_010", parsed.code)
    assert.are.equal("API key is missing", parsed.message)
    assert.are.equal("reauthenticate", parsed.action)
  end)

  it("shouldParseEnvelopeErrorBody when the server sends a RestApiResponse", function()
    local body = vim.json.encode {
      success = false,
      message = "Device not registered",
      data = { code = "DEVICE_001", message = "Unknown device" },
      timestamp = "2026-08-25T10:30:00Z",
    }

    local parsed = errors.parse(404, body)

    assert.is_not_nil(parsed)
    assert.are.equal("DEVICE_001", parsed.code)
    assert.is_truthy(parsed.message:find("Device not registered", 1, true))
    assert.are.equal("reconfigure", parsed.action)
  end)

  it("shouldParseNumericTimestamp when the security filter writes an epoch", function()
    local body = vim.json.encode {
      code = "AUTH_020",
      message = "API key invalid or expired",
      timestamp = 1787653800000,
    }

    local parsed = errors.parse(401, body)

    assert.is_not_nil(parsed)
    assert.are.equal("AUTH_020", parsed.code)
    assert.are.equal("reauthenticate", parsed.action)
  end)

  it("shouldReturnNil when the body is not parseable", function()
    assert.is_nil(errors.parse(500, "not json at all"))
    assert.is_nil(errors.parse(500, ""))
    assert.is_nil(errors.parse(500, "[1,2,3]"))
    assert.is_nil(errors.parse(500, vim.json.encode { message = "no code here" }))
  end)

  it("shouldMapEveryServerCode to its action", function()
    local cases = {
      AUTH_010 = "reauthenticate",
      AUTH_011 = "reauthenticate",
      AUTH_012 = "reauthenticate",
      AUTH_020 = "reauthenticate",
      AUTH_025 = "reauthenticate",
      AUTH_003 = "reconfigure",
      RATE_LIMIT_001 = "backoff",
      COMMON_002 = "stop",
      COMMON_003 = "stop",
      DEVICE_001 = "reconfigure",
    }
    for code, expected in pairs(cases) do
      local parsed = errors.parse(400, vim.json.encode { code = code, message = "m" })
      assert.is_not_nil(parsed, code)
      assert.are.equal(code, parsed.code)
      assert.are.equal(expected, parsed.action, code)
    end
  end)

  it("shouldNeverExposeTheKey when the message echoes it", function()
    local fake_key = "cttak_a1b2c3d4_" .. string.rep("z", 32)
    local body = vim.json.encode { code = "AUTH_020", message = "rejected key " .. fake_key }

    local parsed = errors.parse(401, body)

    assert.is_not_nil(parsed)
    assert.is_nil(parsed.message:find(fake_key, 1, true))
  end)
end)
