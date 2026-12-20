-- Session lifecycle tests: wall-clock anchoring, idle boundary and immutable state.

local session = require "code_time_tracker.tracking.session"

local START_TIME = "2026-03-01T10:00:00"
local START_MONO_MS = 1000
local ACTIVITY_MONO_MS = 31000
local THRESHOLD_MS = 60000
local EXPECTED_END_TIME = "2026-03-01T10:01:30"

local function session_opts()
  return {
    session_uuid = "5f0c6c7a-6d5a-4e7d-9a1e-5b4f0f7c1a2b",
    project_name = "code-time-tracker-nvim",
    language = "lua",
    platform = "macOS",
    ide_name = "Neovim",
    ide_version = "0.10.4",
    start_time = START_TIME,
    now_ms = START_MONO_MS,
  }
end

local function active_state()
  local state = session.new(session_opts())
  return session.on_activity(state, ACTIVITY_MONO_MS)
end

describe("code_time_tracker.tracking.session", function()
  it("should initialize the monotonic start anchor when the session is created", function()
    local state = session.new(session_opts())

    assert.are.equal(START_MONO_MS, state.start_mono_ms)
    assert.is_nil(state.last_activity_ms)
  end)

  it("should not be idle when the session has never had activity", function()
    local state = session.new(session_opts())

    assert.is_false(session.is_idle(state, START_MONO_MS + THRESHOLD_MS, THRESHOLD_MS))
  end)

  it("should record the latest activity time when on_activity is called", function()
    local state = session.new(session_opts())

    state = session.on_activity(state, 5000)
    state = session.on_activity(state, ACTIVITY_MONO_MS)

    assert.are.equal(ACTIVITY_MONO_MS, state.last_activity_ms)
  end)

  it("should not be idle after 59999 ms of inactivity", function()
    local state = active_state()

    assert.is_false(session.is_idle(state, ACTIVITY_MONO_MS + 59999, THRESHOLD_MS))
  end)

  it("should be idle after 60000 ms of inactivity", function()
    local state = active_state()

    assert.is_true(session.is_idle(state, ACTIVITY_MONO_MS + THRESHOLD_MS, THRESHOLD_MS))
  end)

  it("should anchor end_time to start_time plus monotonic activity and threshold", function()
    local state = active_state()

    local result = session.close(state, ACTIVITY_MONO_MS + THRESHOLD_MS, THRESHOLD_MS)

    assert.is_true(result.ok)
    assert.are.equal(EXPECTED_END_TIME, result.end_time)
    assert.are.equal(result.end_time, result.row.end_time)
  end)

  it("should produce the same end_time when closed at a much later now_ms", function()
    local state = active_state()

    local early = session.close(state, ACTIVITY_MONO_MS + THRESHOLD_MS, THRESHOLD_MS)
    local late = session.close(state, 999999999, THRESHOLD_MS)

    assert.is_true(early.ok)
    assert.is_true(late.ok)
    assert.are.equal(EXPECTED_END_TIME, early.end_time)
    assert.are.equal(early.end_time, late.end_time)
  end)

  it("should format end_time as local ISO date-time without a timezone offset", function()
    local result = session.close(active_state(), ACTIVITY_MONO_MS + THRESHOLD_MS, THRESHOLD_MS)

    assert.are.equal(EXPECTED_END_TIME, result.end_time)
    assert.matches("^%d%d%d%d%-%d%d%-%d%dT%d%d:%d%d:%d%d$", result.end_time)
  end)

  it("should set last_modified to end_time when a session closes", function()
    local result = session.close(active_state(), ACTIVITY_MONO_MS + THRESHOLD_MS, THRESHOLD_MS)

    assert.is_true(result.ok)
    assert.are.equal(result.end_time, result.last_modified)
  end)

  it("should include every storage field in the closed row", function()
    local opts = session_opts()
    local state = session.on_activity(session.new(opts), ACTIVITY_MONO_MS)

    local result = session.close(state, ACTIVITY_MONO_MS + THRESHOLD_MS, THRESHOLD_MS)

    assert.is_true(result.ok)
    assert.are.same({
      session_uuid = opts.session_uuid,
      project_name = opts.project_name,
      language = opts.language,
      platform = opts.platform,
      ide_name = opts.ide_name,
      ide_version = opts.ide_version,
      start_time = opts.start_time,
      end_time = EXPECTED_END_TIME,
    }, result.row)
  end)

  it("should refuse to close a session that has never had activity", function()
    local state = session.new(session_opts())

    local result = session.close(state, ACTIVITY_MONO_MS + THRESHOLD_MS, THRESHOLD_MS)

    assert.is_false(result.ok)
    assert.is_string(result.err)
    assert.is_true(#result.err > 0)
    assert.is_nil(result.row)
  end)

  it("should refuse to close when the monotonic clock goes backwards", function()
    local state = session.new(session_opts())
    state = session.on_activity(state, START_MONO_MS - 1)

    local result = session.close(state, ACTIVITY_MONO_MS + THRESHOLD_MS, THRESHOLD_MS)

    assert.is_false(result.ok)
    assert.is_string(result.err)
    assert.is_true(#result.err > 0)
    assert.is_nil(result.row)
  end)

  it("should refuse to close when start_time is unparseable", function()
    local opts = session_opts()
    opts.start_time = "not-a-timestamp"
    local state = session.on_activity(session.new(opts), ACTIVITY_MONO_MS)

    local result = session.close(state, ACTIVITY_MONO_MS + THRESHOLD_MS, THRESHOLD_MS)

    assert.is_false(result.ok)
    assert.is_string(result.err)
    assert.is_true(#result.err > 0)
    assert.is_nil(result.row)
  end)

  it("should not mutate the state when closing a session", function()
    local state = active_state()
    local snapshot = vim.deepcopy(state)

    local result = session.close(state, ACTIVITY_MONO_MS + THRESHOLD_MS + 5000, THRESHOLD_MS)

    assert.is_true(result.ok)
    assert.are.same(snapshot, state)
  end)
end)
