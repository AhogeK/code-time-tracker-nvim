local device = require "code_time_tracker.sync.device"
local identity = require "code_time_tracker.storage.identity"
local connection = require "code_time_tracker.storage.connection"
local version = require "code_time_tracker.version"
local spec_dir = debug.getinfo(1, "S").source:sub(2):match "^(.*/)"
local fixture = dofile(spec_dir .. "../storage/schema_fixture.lua")

describe("code_time_tracker.sync.device", function()
  local db
  local path

  before_each(function()
    db, path = fixture.setup()
  end)

  after_each(function()
    fixture.cleanup(db, path)
    db = nil
    path = nil
  end)

  it("shouldEqualTheInstallationId when resolving the device id", function()
    connection.execute(
      db,
      "INSERT INTO app_user(user_id, created_at) VALUES (?, ?)",
      { "installation-1", "2026-01-01T00:00:00" }
    )

    local resolved = identity.resolve(db)
    local result = device.device_id(db)

    assert.is_true(result.ok, result.err)
    assert.are.equal(resolved.user_id, result.device_id)
  end)

  it("shouldSendSixIdentityHeaders when building request headers", function()
    local headers = device.headers "installation-1"
    local v = vim.version()
    local nvim_version = string.format("%d.%d.%d", v.major, v.minor, v.patch)

    assert.are.equal("installation-1", headers["X-Device-ID"])
    assert.are.equal(vim.uv.os_gethostname(), headers["X-Device-Name"])
    local platforms = { macOS = true, Windows = true, Linux = true }
    assert.is_true(platforms[headers["X-Platform"]] == true)
    assert.are.equal("Neovim", headers["X-IDE-Name"])
    assert.are.equal(nvim_version, headers["X-IDE-Version"])
    assert.are.equal(version.version, headers["X-App-Version"])

    local count = 0
    for _ in pairs(headers) do
      count = count + 1
    end
    assert.are.equal(6, count)
  end)

  it("shouldRespectServerBounds when building the registration payload", function()
    local payload = device.registration "installation-1"

    assert.are.equal("installation-1", payload.deviceId)
    assert.is_true(#payload.deviceName <= 255)
    assert.is_true(#payload.platform <= 50)
    assert.is_true(#payload.ideName <= 100)
    assert.is_true(#payload.ideVersion <= 50)
    assert.is_true(#payload.appVersion <= 50)
    assert.are.equal("Neovim", payload.ideName)
    assert.are.equal(version.version, payload.appVersion)
  end)
end)
