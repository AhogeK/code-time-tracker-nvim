local aggregate = require "code_time_tracker.stats.aggregate"
local period = require "code_time_tracker.stats.period"

local function interval(start_text, end_text)
  return { start = period.parse(start_text), ["end"] = period.parse(end_text) }
end

describe("code_time_tracker.stats.aggregate", function()
  it("shouldMergeIntoOne when intervals overlap", function()
    local merged = aggregate.merge {
      interval("2026-03-10T10:00:00", "2026-03-10T11:00:00"),
      interval("2026-03-10T10:30:00", "2026-03-10T11:30:00"),
    }
    assert.are.equal(1, #merged)
    assert.are.equal("2026-03-10T10:00:00", period.format(merged[1].start))
    assert.are.equal("2026-03-10T11:30:00", period.format(merged[1]["end"]))
  end)

  it("shouldMergeIntoOne when intervals touch", function()
    local merged = aggregate.merge {
      interval("2026-03-10T10:00:00", "2026-03-10T11:00:00"),
      interval("2026-03-10T11:00:00", "2026-03-10T12:00:00"),
    }
    assert.are.equal(1, #merged)
    assert.are.equal("2026-03-10T10:00:00", period.format(merged[1].start))
    assert.are.equal("2026-03-10T12:00:00", period.format(merged[1]["end"]))
  end)

  it("shouldKeepIntervalsSeparate when they do not overlap or touch", function()
    local merged = aggregate.merge {
      interval("2026-03-10T11:00:01", "2026-03-10T12:00:00"),
      interval("2026-03-10T10:00:00", "2026-03-10T11:00:00"),
    }
    assert.are.equal(2, #merged)
    assert.are.equal("2026-03-10T10:00:00", period.format(merged[1].start))
    assert.are.equal("2026-03-10T11:00:00", period.format(merged[1]["end"]))
    assert.are.equal("2026-03-10T11:00:01", period.format(merged[2].start))
    assert.are.equal("2026-03-10T12:00:00", period.format(merged[2]["end"]))
  end)

  it("shouldNotMutateItsInput when merging overlapping intervals", function()
    local first = interval("2026-03-10T10:00:00", "2026-03-10T11:00:00")
    local second = interval("2026-03-10T10:30:00", "2026-03-10T11:30:00")
    local input = { first, second }

    aggregate.merge(input)

    assert.are.equal(2, #input)
    assert.are.equal("2026-03-10T10:00:00", period.format(input[1].start))
    assert.are.equal("2026-03-10T11:00:00", period.format(input[1]["end"]))
    assert.are.equal("2026-03-10T10:30:00", period.format(input[2].start))
    assert.are.equal("2026-03-10T11:30:00", period.format(input[2]["end"]))
  end)

  it("shouldSplitAtLocalMidnight when an interval crosses a day", function()
    local pieces = aggregate.split_by_day(interval("2026-03-10T23:30:00", "2026-03-11T00:30:00"))
    assert.are.equal(2, #pieces)
    assert.are.equal("2026-03-10T23:30:00", period.format(pieces[1].start))
    assert.are.equal("2026-03-11T00:00:00", period.format(pieces[1]["end"]))
    assert.are.equal("2026-03-11T00:00:00", period.format(pieces[2].start))
    assert.are.equal("2026-03-11T00:30:00", period.format(pieces[2]["end"]))
  end)

  it("shouldReturnOnePiece when an interval stays within one day", function()
    local pieces = aggregate.split_by_day(interval("2026-03-10T10:00:00", "2026-03-10T11:00:00"))
    assert.are.equal(1, #pieces)
    assert.are.equal("2026-03-10T10:00:00", period.format(pieces[1].start))
    assert.are.equal("2026-03-10T11:00:00", period.format(pieces[1]["end"]))
  end)

  it("shouldCountEveryInterval when totalling without merging", function()
    local total = aggregate.total {
      interval("2026-03-10T10:00:00", "2026-03-10T11:00:00"),
      interval("2026-03-10T10:30:00", "2026-03-10T11:30:00"),
    }
    assert.are.equal(7200, total)
  end)
end)
