local time = require "code_time_tracker.sync.time"

describe("code_time_tracker.sync.time", function()
  it("shouldConvertLocalWallClockToInstant when the zone is UTC", function()
    assert.are.equal("2026-01-01T10:00:00Z", time.local_to_instant "2026-01-01T10:00:00")
  end)

  it("shouldConvertModuleOffset when the wall clock is at a fixed offset", function()
    local plus_eight = function()
      return 8 * 3600
    end
    assert.are.equal(
      "2026-01-01T02:00:00Z",
      time.local_to_instant("2026-01-01T10:00:00", plus_eight)
    )
  end)

  it("shouldResolveOffsetForTheLocalTime when a DST boundary is crossed", function()
    -- A local 03:00 wall clock whose offset differs from "now" must use the
    -- offset at the target instant, not the offset at the current time.
    local local_as_utc = time.local_to_epoch "2026-03-08T03:00:00"
    local offset_at = function(epoch)
      if epoch < local_as_utc + 60 * 60 then
        return -5 * 3600 -- before the transition
      end
      return -4 * 3600 -- after the transition
    end
    assert.are.equal(
      "2026-03-08T07:00:00Z",
      time.local_to_instant("2026-03-08T03:00:00", offset_at)
    )
  end)

  it("shouldAcceptFamilyStoredForms when parsing local timestamps", function()
    assert.are.equal("2026-01-01T10:15:30Z", time.local_to_instant "2026-01-01T10:15:30.123456")
    assert.are.equal("2026-01-01T10:15:00Z", time.local_to_instant "2026-01-01T10:15")
    assert.are.equal("2026-01-01T10:15:30Z", time.local_to_instant "2026-01-01T10:15:30")
  end)

  it("shouldConvertInstantToLocalWallClock when given Z or an offset", function()
    assert.are.equal("2026-01-01T10:00:00", time.instant_to_local "2026-01-01T10:00:00Z")
    assert.are.equal("2026-01-01T10:00:00", time.instant_to_local "2026-01-01T10:00:00.250Z")
    assert.are.equal("2026-01-01T10:00:00", time.instant_to_local "2026-01-01T18:00:00+08:00")
  end)

  it("shouldReturnNil when a timestamp is malformed", function()
    assert.is_nil(time.local_to_instant "not-a-time")
    assert.is_nil(time.local_to_instant "2026-13-01T10:00:00")
    assert.is_nil(time.local_to_instant "2026-02-30T10:00:00")
    assert.is_nil(time.instant_to_local "2026-01-01T10:00:00")
    assert.is_nil(time.instant_to_local "garbage")
  end)
end)
