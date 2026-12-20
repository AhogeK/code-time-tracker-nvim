local period = require "code_time_tracker.stats.period"

describe("code_time_tracker.stats.period", function()
  it("shouldRoundTripEveryStoredTimestampForm when formatting parsed text", function()
    local cases = {
      { "2026-03-10T10:30:45", "2026-03-10T10:30:45" },
      { "2026-03-10T10:30:45.123456", "2026-03-10T10:30:45" },
      { "2026-03-10T10:30", "2026-03-10T10:30:00" },
    }
    for _, case in ipairs(cases) do
      local seconds = period.parse(case[1])
      assert.is_number(seconds, case[1])
      assert.are.equal(case[2], period.format(seconds), case[1])
    end
  end)

  it("shouldReturnNil when the timestamp is malformed", function()
    local malformed = {
      "",
      "not-a-timestamp",
      "2026-13-01T00:00:00",
      "2026-02-30T00:00:00",
      "2026-03-10 10:00:00",
      "2026-03-10T24:00:00",
      "2026-03-10T10:60:00",
      "2026-03-10T10:00:60",
      "2026-03-10T10:00:00.",
      "2026-03-10",
    }
    for _, text in ipairs(malformed) do
      assert.is_nil(period.parse(text), text)
    end
    assert.is_nil(period.parse(nil))
  end)

  it("shouldIgnoreDst when measuring wall-clock seconds", function()
    local start = period.parse "2026-03-29T01:30:00"
    local finish = period.parse "2026-03-29T03:30:00"
    assert.are.equal(7200, finish - start)
  end)

  it("shouldStartOnMonday when locating the week of a Wednesday", function()
    local wednesday = period.parse "2026-03-11T12:00:00"
    assert.are.equal(period.parse "2026-03-09T00:00:00", period.start_of(wednesday, "week"))
    assert.are.equal(period.parse "2026-03-16T00:00:00", period.period_end(wednesday, "week"))
  end)

  it("shouldEndOnTheFirstOfTheNextMonth when locating the month of a date", function()
    local mid_month = period.parse "2026-03-15T08:00:00"
    assert.are.equal(period.parse "2026-03-01T00:00:00", period.start_of(mid_month, "month"))
    assert.are.equal(period.parse "2026-04-01T00:00:00", period.period_end(mid_month, "month"))
    local december = period.parse "2025-12-31T23:00:00"
    assert.are.equal(period.parse "2026-01-01T00:00:00", period.period_end(december, "month"))
  end)

  it("shouldEndOnJanuaryFirstOfTheNextYear when locating the year of a date", function()
    local date = period.parse "2026-03-15T08:00:00"
    assert.are.equal(period.parse "2026-01-01T00:00:00", period.start_of(date, "year"))
    assert.are.equal(period.parse "2027-01-01T00:00:00", period.period_end(date, "year"))
  end)

  it("shouldTreatTheDayRangeAsHalfOpen when a session ends exactly at midnight", function()
    local inside = period.parse "2026-03-10T23:59:59"
    local boundary = period.parse "2026-03-11T00:00:00"
    local day_start = period.start_of(inside, "day")
    local day_end = period.period_end(inside, "day")
    assert.are.equal(day_start + 86400, day_end)
    assert.are.equal(boundary, day_end)
    -- The boundary instant belongs to the next day, so an interval that ends
    -- there has no overlap with the previous day's [start, end) range.
    assert.are.equal(boundary, period.start_of(boundary, "day"))
    assert.is_true(period.period_end(boundary, "day") > day_end)
    assert.are.equal("2026-03-10", period.day_key(day_end - 1))
    assert.are.equal("2026-03-11", period.day_key(day_end))
  end)

  it("shouldExposeCalendarFields when asked for day key, weekday and hour", function()
    local tuesday = period.parse "2026-03-10T23:30:00"
    assert.are.equal("2026-03-10", period.day_key(tuesday))
    assert.are.equal(2, period.weekday(tuesday))
    assert.are.equal(23, period.hour(tuesday))
    local monday = period.parse "2026-03-09T00:00:00"
    assert.are.equal(1, period.weekday(monday))
    assert.are.equal(0, period.hour(monday))
    local sunday = period.parse "2026-03-15T12:00:00"
    assert.are.equal(7, period.weekday(sunday))
  end)
end)
