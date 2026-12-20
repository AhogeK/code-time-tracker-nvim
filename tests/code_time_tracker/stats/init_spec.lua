local stats = require "code_time_tracker.stats"
local sessions = require "code_time_tracker.storage.sessions"
local connection = require "code_time_tracker.storage.connection"
local period = require "code_time_tracker.stats.period"

local spec_dir = debug.getinfo(1, "S").source:sub(2):match "^(.*/)"
local fixture = dofile(spec_dir .. "../storage/schema_fixture.lua")
local fixture_dir = spec_dir .. "../../fixtures/"

local function load_fixture(name)
  local file = assert(io.open(fixture_dir .. name, "rb"))
  local content = file:read "*a"
  file:close()
  return vim.json.decode(content)
end

local function insert_fixture_rows(db, rows)
  for _, row in ipairs(rows) do
    local insert_row = {}
    for key, value in pairs(row) do
      if key ~= "is_deleted" then
        insert_row[key] = value
      end
    end
    local inserted = sessions.insert(db, insert_row)
    assert.is_true(inserted.ok, inserted.err)
    if row.is_deleted == 1 then
      local updated = connection.execute(
        db,
        "UPDATE coding_sessions SET is_deleted = 1 WHERE session_uuid = ?",
        { row.session_uuid }
      )
      assert.is_true(updated.ok, updated.err)
    end
  end
end

local function make_row(overrides)
  local row = {
    session_uuid = "row-1",
    user_id = "user-1",
    project_name = "project-a",
    language = "Lua",
    platform = "nvim",
    ide_name = "Neovim",
    ide_version = "0.13.0",
    start_time = "2026-03-10T10:00:00",
    end_time = "2026-03-10T11:00:00",
  }
  for key, value in pairs(overrides or {}) do
    row[key] = value
  end
  return row
end

local function day_window(db, start_text, end_text)
  return {
    db = db,
    start = period.parse(start_text),
    ["end"] = period.parse(end_text),
  }
end

describe("code_time_tracker.stats fixture", function()
  local db, path
  local expected
  local window

  before_each(function()
    db, path = fixture.setup()
    expected = load_fixture "expected_stats.json"
    window = day_window(db, expected.window.start, expected.window["end"])
    insert_fixture_rows(db, load_fixture "sessions.json")
  end)

  after_each(function()
    fixture.cleanup(db, path)
    db, path = nil, nil
  end)

  it("shouldMatchTheFixture when computing summary", function()
    assert.are.same(expected.summary, stats.summary(window))
  end)

  it("shouldMatchTheFixture when computing daily_average", function()
    assert.are.equal(expected.summary.daily_average, stats.summary(window).daily_average)
  end)

  it("shouldMatchTheFixture when computing heatmap", function()
    assert.are.same(expected.heatmap, stats.heatmap(window))
  end)

  it("shouldMatchTheFixture when computing streaks", function()
    assert.are.same(expected.streaks, stats.streaks(window))
  end)

  it("shouldMatchTheFixture when computing time of day", function()
    assert.are.same(expected.time_of_day, stats.time_of_day(window))
  end)

  it("shouldMatchTheFixture when computing week hour", function()
    assert.are.same(expected.week_hour, stats.week_hour(window))
  end)

  it("shouldMatchTheFixture when computing languages", function()
    assert.are.same(expected.languages, stats.languages(window))
  end)

  it("shouldMatchTheFixture when computing projects", function()
    assert.are.same(expected.projects, stats.projects(window))
  end)

  it("shouldMatchTheFixture when computing hourly", function()
    assert.are.same(expected.hourly, stats.hourly(window))
  end)

  it("shouldMatchTheFixture when computing weekday", function()
    assert.are.same(expected.weekday, stats.weekday(window))
  end)
end)

describe("code_time_tracker.stats edge cases", function()
  local db, path

  before_each(function()
    db, path = fixture.setup()
  end)

  after_each(function()
    fixture.cleanup(db, path)
    db, path = nil, nil
  end)

  it("shouldCountOverlappingOnceMergedAndTwiceRaw when two sessions overlap", function()
    assert.is_true(sessions.insert(
      db,
      make_row {
        session_uuid = "overlap-a",
        project_name = "alpha",
        language = "Lua",
        start_time = "2026-03-10T10:00:00",
        end_time = "2026-03-10T11:00:00",
      }
    ).ok)
    assert.is_true(sessions.insert(
      db,
      make_row {
        session_uuid = "overlap-b",
        project_name = "beta",
        language = "Lua",
        start_time = "2026-03-10T10:30:00",
        end_time = "2026-03-10T11:30:00",
      }
    ).ok)
    local opts = day_window(db, "2026-03-10T00:00:00", "2026-03-11T00:00:00")

    local summary = stats.summary(opts)
    assert.are.equal(5400, summary.total)
    assert.are.equal(5400, summary.today)

    local time_of_day = stats.time_of_day(opts)
    local time_of_day_total = 0
    for _, bucket in ipairs(time_of_day) do
      time_of_day_total = time_of_day_total + bucket.seconds
    end
    assert.are.equal(5400, time_of_day_total)

    assert.are.same({ { name = "Lua", seconds = 7200 } }, stats.languages(opts))
    assert.are.same({
      { name = "alpha", seconds = 3600 },
      { name = "beta", seconds = 3600 },
    }, stats.projects(opts))

    local hourly = stats.hourly(opts)
    assert.are.equal(10, hourly[11].hour)
    assert.are.equal(1, hourly[11].active_days)
    assert.are.equal(5400, hourly[11].average_seconds)
    assert.are.equal(11, hourly[12].hour)
    assert.are.equal(1800, hourly[12].average_seconds)
    assert.are.same({ { name = "TUESDAY", seconds = 7200 } }, stats.weekday(opts))
  end)

  it("shouldExcludeTheRow when a session is soft deleted", function()
    assert.is_true(sessions.insert(
      db,
      make_row {
        session_uuid = "deleted",
        start_time = "2026-03-10T10:00:00",
        end_time = "2026-03-10T11:00:00",
      }
    ).ok)
    assert.is_true(
      connection.execute(db, "UPDATE coding_sessions SET is_deleted = 1 WHERE session_uuid = ?", {
        "deleted",
      }).ok
    )
    local opts = day_window(db, "2026-03-10T00:00:00", "2026-03-11T00:00:00")
    assert.are.equal(0, stats.summary(opts).total)
    assert.are.same({}, stats.languages(opts))
  end)

  it("shouldSkipTheRow when end_time is not after start_time", function()
    assert.is_true(sessions.insert(
      db,
      make_row {
        session_uuid = "backwards",
        start_time = "2026-03-10T10:00:00",
        end_time = "2026-03-10T09:00:00",
      }
    ).ok)
    assert.is_true(sessions.insert(
      db,
      make_row {
        session_uuid = "equal",
        start_time = "2026-03-10T10:00:00",
        end_time = "2026-03-10T10:00:00",
      }
    ).ok)
    local opts = day_window(db, "2026-03-10T00:00:00", "2026-03-11T00:00:00")
    assert.are.equal(0, stats.summary(opts).total)
    assert.are.same({}, stats.projects(opts))
  end)

  it("shouldSkipTheRow when a session spans more than seven days", function()
    assert.is_true(sessions.insert(
      db,
      make_row {
        session_uuid = "too-long",
        start_time = "2026-03-01T00:00:00",
        end_time = "2026-03-09T00:00:00",
      }
    ).ok)
    assert.is_true(sessions.insert(
      db,
      make_row {
        session_uuid = "exactly-seven-days",
        start_time = "2026-03-01T00:00:00",
        end_time = "2026-03-08T00:00:00",
      }
    ).ok)
    local opts = day_window(db, "2026-03-01T00:00:00", "2026-03-10T00:00:00")
    assert.are.equal(604800, stats.summary(opts).total)
  end)

  it("shouldKeepFullHistoryInSummary when no start is given", function()
    local now = period.parse(os.date "%Y-%m-%dT%H:%M:%S")
    local week_start = period.start_of(now, "week")
    assert.is_true(sessions.insert(
      db,
      make_row {
        session_uuid = "last-week",
        start_time = period.format(week_start - 7200),
        end_time = period.format(week_start - 3600),
      }
    ).ok)
    assert.is_true(sessions.insert(
      db,
      make_row {
        session_uuid = "this-week",
        start_time = period.format(week_start),
        end_time = period.format(week_start + 3600),
      }
    ).ok)

    local summary = stats.summary { db = db }
    assert.are.equal(7200, summary.total)
    assert.are.equal(3600, summary.week)

    -- The windowed dimensions still default to the current week.
    local time_of_day = stats.time_of_day { db = db }
    local total = 0
    for _, bucket in ipairs(time_of_day) do
      total = total + bucket.seconds
    end
    assert.are.equal(3600, total)
  end)

  it("shouldSeeOlderActivity when computing streaks with no start", function()
    local now = period.parse(os.date "%Y-%m-%dT%H:%M:%S")
    local week_start = period.start_of(now, "week")
    for offset = 5, 3, -1 do
      local day_start = week_start - offset * 86400
      assert.is_true(sessions.insert(
        db,
        make_row {
          session_uuid = "older-" .. offset,
          start_time = period.format(day_start + 3600),
          end_time = period.format(day_start + 7200),
        }
      ).ok)
    end

    local streaks = stats.streaks { db = db }
    assert.are.equal(3, streaks.max)
  end)

  it("shouldReturnEmptyResults when the database is unavailable", function()
    local opts = day_window({ handle = nil }, "2026-03-10T00:00:00", "2026-03-11T00:00:00")

    assert.are.same({
      total = 0,
      daily_average = 0,
      today = 0,
      week = 0,
      month = 0,
      year = 0,
    }, stats.summary(opts))
    assert.are.same({ days = {} }, stats.heatmap(opts))
    assert.are.same({ current = 0, max = 0 }, stats.streaks(opts))
    assert.are.same({
      { bucket = "00-06", seconds = 0 },
      { bucket = "06-12", seconds = 0 },
      { bucket = "12-18", seconds = 0 },
      { bucket = "18-24", seconds = 0 },
    }, stats.time_of_day(opts))
    assert.are.same({}, stats.week_hour(opts))
    assert.are.same({}, stats.languages(opts))
    assert.are.same({}, stats.projects(opts))
    local hourly = stats.hourly(opts)
    assert.are.equal(24, #hourly)
    for _, point in ipairs(hourly) do
      assert.are.equal(0, point.average_seconds)
      assert.are.equal(0, point.active_days)
    end
    assert.are.same({}, stats.weekday(opts))

    assert.are.same({
      total = 0,
      daily_average = 0,
      today = 0,
      week = 0,
      month = 0,
      year = 0,
    }, stats.summary {})
  end)
end)
