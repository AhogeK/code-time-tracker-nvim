-- Tracking loop tests: session write-back, idle flush, public API and degraded storage.

local tracker = require "code_time_tracker"
local tracking = require "code_time_tracker.tracking"
local storage = require "code_time_tracker.storage"
local connection = require "code_time_tracker.storage.connection"
local spec_dir = debug.getinfo(1, "S").source:sub(2):match "^(.*/)"
local fixture = dofile(spec_dir .. "../storage/schema_fixture.lua")

local created_buffers = {}

local function make_buffer(file, filetype)
  vim.cmd.edit(vim.fn.fnameescape(file))
  local buf = vim.api.nvim_get_current_buf()
  vim.bo[buf].filetype = filetype
  created_buffers[#created_buffers + 1] = buf
  return buf
end

local function wait_for_rows(db, expected)
  vim.wait(2000, function()
    local listed = storage.sessions.list(db)
    return listed.ok and #listed.rows == expected
  end, 10)
  return storage.sessions.list(db)
end

describe("code_time_tracker.tracking", function()
  local db
  local path
  local project_dir
  local original_resolve
  local resolve_calls = 0

  before_each(function()
    db, path = fixture.setup()
    project_dir = fixture.directory() .. "/sample-project"
    vim.fn.mkdir(project_dir .. "/.git", "p")
    local file = assert(io.open(project_dir .. "/main.lua", "w"))
    file:close()

    tracker.setup {
      database_path = path,
      idle_threshold_ms = 50,
      idle_check_interval_ms = 10,
      busy_timeout_ms = 20,
    }
    -- The specs run inside `-c`, before Neovim enters its main loop.
    vim.api.nvim_exec_autocmds("VimEnter", {})
  end)

  after_each(function()
    require("code_time_tracker.clock").set(nil)
    tracking.stop()
    if original_resolve then
      storage.identity.resolve = original_resolve
      original_resolve = nil
    end
    for _, buf in ipairs(created_buffers) do
      if vim.api.nvim_buf_is_valid(buf) then
        vim.api.nvim_buf_delete(buf, { force = true })
      end
    end
    created_buffers = {}
    tracker.setup()
    fixture.cleanup(db, path)
  end)

  it(
    "shouldWriteOneRow per project and language when an edit, a buffer switch and idle happen",
    function()
      local buf_a = make_buffer(project_dir .. "/main.lua", "lua")
      local buf_b = make_buffer(project_dir .. "/other.py", "python")
      vim.api.nvim_set_current_buf(buf_a)

      local started = tracking.start()
      assert.is_true(started.ok, started.err)

      vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
      vim.api.nvim_set_current_buf(buf_b)

      local listed = wait_for_rows(db, 2)
      assert.is_true(listed.ok, listed.err)
      assert.are.equal(2, #listed.rows)

      for _, row in ipairs(listed.rows) do
        assert.are.equal("sample-project", row.project_name)
        assert.are.equal(0, row.is_synced)
        assert.is_string(row.user_id)
        assert.is_true(#row.user_id > 0)
        assert.matches(
          "^%x%x%x%x%x%x%x%x%-%x%x%x%x%-4%x%x%x%-[89ab]%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$",
          row.session_uuid
        )
        assert.matches("^%d%d%d%d%-%d%d%-%d%dT%d%d:%d%d:%d%d$", row.start_time)
        assert.matches("^%d%d%d%d%-%d%d%-%d%dT%d%d:%d%d:%d%d$", row.end_time)
      end
      local languages = { listed.rows[1].language, listed.rows[2].language }
      table.sort(languages)
      assert.are.same({ "lua", "python" }, languages)
      assert.is_nil(tracking.current())
    end
  )

  it("shouldSplit the session when the filetype changes", function()
    local buf_a = make_buffer(project_dir .. "/main.lua", "lua")
    local buf_b = make_buffer(project_dir .. "/other.py", "python")
    vim.api.nvim_set_current_buf(buf_a)
    assert.is_true(tracking.start().ok)

    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    vim.api.nvim_set_current_buf(buf_b)

    local listed = wait_for_rows(db, 2)
    assert.is_true(listed.ok, listed.err)
    assert.are.equal(2, #listed.rows)
    local languages = { listed.rows[1].language, listed.rows[2].language }
    table.sort(languages)
    assert.are.same({ "lua", "python" }, languages)
  end)

  it("shouldSplit the session when the project changes", function()
    local other_dir = fixture.directory() .. "/other-project"
    vim.fn.mkdir(other_dir .. "/.git", "p")
    local other_file = assert(io.open(other_dir .. "/main.lua", "w"))
    other_file:close()
    local buf_a = make_buffer(project_dir .. "/main.lua", "lua")
    local buf_b = make_buffer(other_dir .. "/main.lua", "lua")
    vim.api.nvim_set_current_buf(buf_a)
    assert.is_true(tracking.start().ok)

    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    vim.api.nvim_set_current_buf(buf_b)

    local listed = wait_for_rows(db, 2)
    assert.is_true(listed.ok, listed.err)
    assert.are.equal(2, #listed.rows)
    local projects = { listed.rows[1].project_name, listed.rows[2].project_name }
    table.sort(projects)
    assert.are.same({ "other-project", "sample-project" }, projects)
  end)

  it("shouldNotTrack an unnamed scratch buffer when activity happens", function()
    local scratch = vim.api.nvim_create_buf(false, true)
    created_buffers[#created_buffers + 1] = scratch
    vim.api.nvim_set_current_buf(scratch)
    assert.is_true(tracking.start().ok)

    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })

    assert.is_nil(tracking.current())
  end)

  it("shouldKeep the session when another buffer of the same filetype is wiped", function()
    local buf_a = make_buffer(project_dir .. "/main.lua", "lua")
    local buf_b = make_buffer(project_dir .. "/other.lua", "lua")
    vim.api.nvim_set_current_buf(buf_a)
    assert.is_true(tracking.start().ok)
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    assert.is_truthy(tracking.current())

    vim.api.nvim_buf_delete(buf_b, { force = true })

    assert.is_truthy(tracking.current())
    assert.are.equal(0, #storage.sessions.list(db).rows)
  end)

  it("shouldEnd the split row at the split time instead of the idle tail", function()
    local clock = require "code_time_tracker.clock"
    local now_ms = 5000000
    clock.set {
      now_ms = function()
        return now_ms
      end,
      now_timestamp = function()
        return "2026-12-21T10:00:00"
      end,
    }
    local buf_a = make_buffer(project_dir .. "/main.lua", "lua")
    local buf_b = make_buffer(project_dir .. "/other.py", "python")
    vim.api.nvim_set_current_buf(buf_a)
    assert.is_true(tracking.start().ok)
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })

    now_ms = now_ms + 30 * 1000
    vim.api.nvim_set_current_buf(buf_b)

    local listed = storage.sessions.list(db)
    assert.is_true(listed.ok, listed.err)
    assert.are.equal(1, #listed.rows)
    assert.are.equal("lua", listed.rows[1].language)
    -- 30 seconds of activity, and no idle tail: the split ends where it happens.
    assert.are.equal("2026-12-21T10:00:30", listed.rows[1].end_time)
  end)

  it("shouldFlush the open session when its buffer is wiped", function()
    local buf = make_buffer(project_dir .. "/main.lua", "lua")
    vim.api.nvim_set_current_buf(buf)
    assert.is_true(tracking.start().ok)
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    assert.is_truthy(tracking.current())

    vim.api.nvim_buf_delete(buf, { force = true })

    assert.is_nil(tracking.current())
    local listed = storage.sessions.list(db)
    assert.is_true(listed.ok, listed.err)
    assert.are.equal(1, #listed.rows)
    assert.are.equal("lua", listed.rows[1].language)
  end)

  it("shouldFlush the open session when setup() is called again", function()
    local buf = make_buffer(project_dir .. "/main.lua", "lua")
    vim.api.nvim_set_current_buf(buf)
    assert.is_true(tracking.start().ok)
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    assert.is_truthy(tracking.current())

    tracker.setup {
      database_path = path,
      idle_threshold_ms = 50,
      idle_check_interval_ms = 10,
      busy_timeout_ms = 20,
    }

    assert.is_nil(tracking.current())
    local listed = storage.sessions.list(db)
    assert.is_true(listed.ok, listed.err)
    assert.are.equal(1, #listed.rows)
  end)

  it("shouldStopTracking when setup() disables tracking", function()
    local buf = make_buffer(project_dir .. "/main.lua", "lua")
    vim.api.nvim_set_current_buf(buf)
    assert.is_true(tracking.start().ok)
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    assert.is_truthy(tracking.current())

    tracker.setup { database_path = path, tracking = { enabled = false } }

    assert.is_nil(tracking.current())
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    assert.is_nil(tracking.current())
  end)

  it("shouldExtend the session when insert-mode typing or scrolling fires", function()
    tracker.setup {
      database_path = path,
      idle_threshold_ms = 5000,
      idle_check_interval_ms = 1000,
      busy_timeout_ms = 20,
    }
    local buf = make_buffer(project_dir .. "/main.lua", "lua")
    vim.api.nvim_set_current_buf(buf)
    assert.is_true(tracking.start().ok)

    vim.api.nvim_exec_autocmds("TextChangedI", { pattern = "*" })
    local first = tracking.current()
    assert.is_truthy(first)
    local first_at = first.last_activity_ms

    vim.wait(20, function()
      return false
    end, 5)
    vim.api.nvim_exec_autocmds("WinScrolled", { pattern = "*" })
    local second = tracking.current()
    assert.is_truthy(second)
    assert.is_true(second.last_activity_ms > first_at)
  end)

  it("shouldRecord the Neovim ide name and version when a session is written", function()
    local buf = make_buffer(project_dir .. "/main.lua", "lua")
    vim.api.nvim_set_current_buf(buf)
    assert.is_true(tracking.start().ok)

    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    tracking.stop()

    local listed = storage.sessions.list(db)
    assert.is_true(listed.ok, listed.err)
    assert.are.equal(1, #listed.rows)
    local row = listed.rows[1]
    local v = vim.version()
    assert.are.equal("Neovim", row.ide_name)
    assert.are.equal(string.format("%d.%d.%d", v.major, v.minor, v.patch), row.ide_version)
  end)

  it("shouldKeep the raw filetype and buffer directory when no git root exists", function()
    local plain_dir = fixture.directory() .. "/plain-dir"
    vim.fn.mkdir(plain_dir, "p")
    local file = assert(io.open(plain_dir .. "/script.unknown", "w"))
    file:close()
    make_buffer(plain_dir .. "/script.unknown", "unknownlang")
    assert.is_true(tracking.start().ok)

    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    tracking.stop()

    local listed = storage.sessions.list(db)
    assert.is_true(listed.ok, listed.err)
    assert.are.equal(1, #listed.rows)
    assert.are.equal("unknownlang", listed.rows[1].language)
    assert.are.equal("plain-dir", listed.rows[1].project_name)
  end)

  it("shouldFlush the open session when VimLeavePre fires", function()
    local buf = make_buffer(project_dir .. "/main.lua", "lua")
    vim.api.nvim_set_current_buf(buf)
    assert.is_true(tracking.start().ok)

    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    assert.is_truthy(tracking.current())

    vim.api.nvim_exec_autocmds("VimLeavePre", { pattern = "*" })

    assert.is_nil(tracking.current())
    local listed = storage.sessions.list(db)
    assert.is_true(listed.ok, listed.err)
    assert.are.equal(1, #listed.rows)
    assert.has_no.errors(function()
      vim.api.nvim_exec_autocmds("VimLeavePre", { pattern = "*" })
    end)
    assert.are.equal(1, #storage.sessions.list(db).rows)
  end)

  it("shouldKeepAnEmptyFiletype when a session is written", function()
    local buf = make_buffer(project_dir .. "/no-ft", "")
    vim.api.nvim_set_current_buf(buf)
    assert.is_true(tracking.start().ok)

    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    tracking.stop()

    local listed = storage.sessions.list(db)
    assert.is_true(listed.ok, listed.err)
    assert.are.equal(1, #listed.rows)
    assert.are.equal("", listed.rows[1].language)
  end)

  it("shouldKeep a busy row past three ticks and write it once the lock clears", function()
    local buf = make_buffer(project_dir .. "/main.lua", "lua")
    vim.api.nvim_set_current_buf(buf)
    assert.is_true(tracking.start().ok)
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })

    local locked = connection.execute(db, "BEGIN EXCLUSIVE")
    assert.is_true(locked.ok, locked.err)
    vim.wait(120, function()
      return false
    end, 5)
    assert.is_nil(tracking.current())
    assert.are.equal(0, #storage.sessions.list(db).rows)

    connection.execute(db, "ROLLBACK")
    local listed = wait_for_rows(db, 1)
    assert.is_true(listed.ok, listed.err)
    assert.are.equal(1, #listed.rows)
    assert.are.equal("lua", listed.rows[1].language)
  end)

  it("shouldReportFailure when M.stop cannot write a busy database", function()
    local buf = make_buffer(project_dir .. "/main.lua", "lua")
    vim.api.nvim_set_current_buf(buf)
    assert.is_true(tracking.start().ok)
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })

    local locked = connection.execute(db, "BEGIN EXCLUSIVE")
    assert.is_true(locked.ok, locked.err)
    local stopped = tracking.stop()
    connection.execute(db, "ROLLBACK")

    assert.is_false(stopped.ok)
    assert.is_string(stopped.err)
    assert.is_true(#stopped.err > 0)
    assert.is_nil(tracking.current())
    assert.are.equal(0, #storage.sessions.list(db).rows)
  end)

  it("shouldFlush the open session when M.stop is called", function()
    tracker.setup {
      database_path = path,
      idle_threshold_ms = 60000,
      idle_check_interval_ms = 5000,
      busy_timeout_ms = 20,
    }
    local buf = make_buffer(project_dir .. "/main.lua", "lua")
    vim.api.nvim_set_current_buf(buf)
    assert.is_true(tracking.start().ok)

    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    assert.is_truthy(tracking.current())

    local stopped = tracking.stop()
    assert.is_true(stopped.ok)

    assert.is_nil(tracking.current())
    local listed = storage.sessions.list(db)
    assert.is_true(listed.ok, listed.err)
    assert.are.equal(1, #listed.rows)
    assert.are.equal("lua", listed.rows[1].language)

    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    assert.is_nil(tracking.current())
  end)

  it("shouldReportFailure when the shared database is unavailable", function()
    local missing = fixture.directory() .. "/missing.db"
    tracker.setup {
      database_path = missing,
      idle_threshold_ms = 50,
      idle_check_interval_ms = 10,
      busy_timeout_ms = 20,
    }

    local started = tracking.start()
    assert.is_false(started.ok)
    assert.is_string(started.err)
    assert.is_true(#started.err > 0)
    assert.is_nil(tracking.current())
    assert.is_nil(vim.uv.fs_stat(missing))

    assert.is_true(tracking.stop().ok)
  end)

  it("shouldReportFailure and not retry when the shared database is busy", function()
    original_resolve = storage.identity.resolve
    resolve_calls = 0
    storage.identity.resolve = function(...)
      resolve_calls = resolve_calls + 1
      return original_resolve(...)
    end
    local locked = connection.execute(db, "BEGIN EXCLUSIVE")
    assert.is_true(locked.ok, locked.err)

    local started = tracking.start()
    connection.execute(db, "ROLLBACK")

    assert.is_false(started.ok)
    assert.is_string(started.err)
    local message = started.err:lower()
    assert.is_truthy(message:find("busy", 1, true) or message:find("locked", 1, true))
    assert.are.equal(1, resolve_calls)
    assert.is_nil(tracking.current())

    local retried = vim.wait(100, function()
      return resolve_calls > 1
    end, 5)
    assert.is_false(retried)
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    assert.are.equal(1, resolve_calls)
    assert.are.equal(0, #storage.sessions.list(db).rows)
  end)

  it("shouldBeSafe when M.stop is called twice", function()
    local buf = make_buffer(project_dir .. "/main.lua", "lua")
    vim.api.nvim_set_current_buf(buf)
    tracking.start()
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })

    assert.is_true(tracking.stop().ok)
    assert.has_no.errors(function()
      tracking.stop()
    end)
    assert.are.equal(1, #storage.sessions.list(db).rows)
  end)

  it("shouldStartTrackingOnly when tracking is enabled in setup", function()
    local buf = make_buffer(project_dir .. "/main.lua", "lua")
    vim.api.nvim_set_current_buf(buf)

    tracker.setup {
      database_path = path,
      tracking = { enabled = false },
      idle_threshold_ms = 50,
      idle_check_interval_ms = 10,
    }
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    assert.is_nil(tracking.current())

    tracker.setup {
      database_path = path,
      tracking = { enabled = true },
      idle_threshold_ms = 50,
      idle_check_interval_ms = 10,
    }
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    assert.is_truthy(tracking.current())

    assert.is_true(tracker.stop_tracking().ok)
    assert.is_nil(tracking.current())
  end)

  it("shouldEmitSessionWritten when a session is flushed", function()
    local emitted = 0
    local group = vim.api.nvim_create_augroup("CttSpecSessionWritten", { clear = true })
    vim.api.nvim_create_autocmd("User", {
      group = group,
      pattern = "CodeTimeTrackerSessionWritten",
      callback = function()
        emitted = emitted + 1
      end,
    })
    local buf = make_buffer(project_dir .. "/main.lua", "lua")
    vim.api.nvim_set_current_buf(buf)
    assert.is_true(tracking.start().ok)

    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    assert.is_true(tracking.stop().ok)
    vim.api.nvim_del_augroup_by_id(group)

    assert.are.equal(1, emitted)
    assert.are.equal(1, #storage.sessions.list(db).rows)
  end)

  it("shouldNotEmitSessionWritten when the flush fails", function()
    local emitted = 0
    local group = vim.api.nvim_create_augroup("CttSpecSessionWritten", { clear = true })
    vim.api.nvim_create_autocmd("User", {
      group = group,
      pattern = "CodeTimeTrackerSessionWritten",
      callback = function()
        emitted = emitted + 1
      end,
    })
    local buf = make_buffer(project_dir .. "/main.lua", "lua")
    vim.api.nvim_set_current_buf(buf)
    assert.is_true(tracking.start().ok)
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })

    local locked = connection.execute(db, "BEGIN EXCLUSIVE")
    assert.is_true(locked.ok, locked.err)
    local stopped = tracking.stop()
    connection.execute(db, "ROLLBACK")
    vim.api.nvim_del_augroup_by_id(group)

    assert.is_false(stopped.ok)
    assert.are.equal(0, emitted)
    assert.are.equal(0, #storage.sessions.list(db).rows)
  end)

  it("shouldRefreshTheStatusline when a session is flushed", function()
    local statusline = require "code_time_tracker.ui.statusline"
    local original_refresh = statusline.refresh
    local calls = 0
    statusline.refresh = function()
      calls = calls + 1
      return { ok = true }
    end

    local ok, err = pcall(function()
      local buf = make_buffer(project_dir .. "/main.lua", "lua")
      vim.api.nvim_set_current_buf(buf)
      assert.is_true(tracking.start().ok)
      vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
      assert.is_true(tracking.stop().ok)
      assert.truthy(calls >= 1)
    end)
    statusline.refresh = original_refresh
    if not ok then
      error(err)
    end
  end)

  it("shouldIgnore a special buffer when it emits activity", function()
    local buf = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_buf_set_name(buf, "panel://telescope")
    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].filetype = "TelescopePrompt"
    created_buffers[#created_buffers + 1] = buf
    vim.api.nvim_set_current_buf(buf)

    assert.is_true(tracking.start().ok)
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })

    assert.is_nil(tracking.current())
  end)

  it("shouldIgnore a readonly file buffer when it emits activity", function()
    local buf = make_buffer(project_dir .. "/viewed.lua", "lua")
    vim.bo[buf].readonly = true
    vim.api.nvim_set_current_buf(buf)

    assert.is_true(tracking.start().ok)
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })

    assert.is_nil(tracking.current())
  end)

  it(
    "shouldClose the open session at the switch time when activity moves to an untracked buffer",
    function()
      local clock = require "code_time_tracker.clock"
      local now_ms = 5000000
      clock.set {
        now_ms = function()
          return now_ms
        end,
        now_timestamp = function()
          return "2026-12-21T10:00:00"
        end,
      }
      tracker.setup {
        database_path = path,
        idle_threshold_ms = 10000,
        idle_check_interval_ms = 1000,
        busy_timeout_ms = 20,
      }
      local buf = make_buffer(project_dir .. "/main.lua", "lua")
      vim.api.nvim_set_current_buf(buf)
      assert.is_true(tracking.start().ok)
      vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
      assert.is_not_nil(tracking.current())

      local help = vim.api.nvim_create_buf(true, false)
      vim.api.nvim_buf_set_name(help, "panel://help")
      vim.bo[help].buftype = "help"
      created_buffers[#created_buffers + 1] = help
      now_ms = now_ms + 5 * 1000
      vim.api.nvim_set_current_buf(help)
      vim.api.nvim_exec_autocmds("CursorMoved", { pattern = "*" })

      assert.is_nil(tracking.current())
      local listed = storage.sessions.list(db)
      assert.is_true(listed.ok, listed.err)
      assert.are.equal(1, #listed.rows)
      -- 5 seconds of activity out of a 10-second idle threshold: closing at the
      -- last activity (10:00:00) or crediting the idle tail (10:00:10) would both
      -- fail; the session ends where the tracked file was left.
      assert.are.equal("2026-12-21T10:00:05", listed.rows[1].end_time)
    end
  )

  it("shouldClose the open session when the current buffer turns read-only", function()
    local clock = require "code_time_tracker.clock"
    local now_ms = 5000000
    clock.set {
      now_ms = function()
        return now_ms
      end,
      now_timestamp = function()
        return "2026-12-21T10:00:00"
      end,
    }
    tracker.setup {
      database_path = path,
      idle_threshold_ms = 10000,
      idle_check_interval_ms = 1000,
      busy_timeout_ms = 20,
    }
    local buf = make_buffer(project_dir .. "/viewed.lua", "lua")
    vim.api.nvim_set_current_buf(buf)
    assert.is_true(tracking.start().ok)
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
    assert.is_not_nil(tracking.current())

    vim.bo[buf].readonly = true
    now_ms = now_ms + 5 * 1000
    vim.api.nvim_exec_autocmds("CursorMoved", { pattern = "*" })

    assert.is_nil(tracking.current())
    local listed = storage.sessions.list(db)
    assert.is_true(listed.ok, listed.err)
    assert.are.equal(1, #listed.rows)
    assert.are.equal("2026-12-21T10:00:05", listed.rows[1].end_time)
  end)

  it("shouldIgnore an unmodifiable file buffer when it emits activity", function()
    local buf = make_buffer(project_dir .. "/locked.lua", "lua")
    vim.bo[buf].modifiable = false
    vim.api.nvim_set_current_buf(buf)

    assert.is_true(tracking.start().ok)
    vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })

    assert.is_nil(tracking.current())
  end)

  it("shouldPublishTheSessionStartedEvent when a session opens", function()
    local started = 0
    local group = vim.api.nvim_create_augroup("CttSpecSessionStarted", { clear = true })
    vim.api.nvim_create_autocmd("User", {
      group = group,
      pattern = "CodeTimeTrackerSessionStarted",
      callback = function()
        started = started + 1
      end,
    })
    local buf = make_buffer(project_dir .. "/main.lua", "lua")
    vim.api.nvim_set_current_buf(buf)
    assert.is_true(tracking.start().ok)

    local ok, err = pcall(function()
      vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
      assert.are.equal(1, started)
      vim.api.nvim_exec_autocmds("TextChanged", { pattern = "*" })
      assert.are.equal(1, started)
    end)
    pcall(vim.api.nvim_del_augroup_by_id, group)
    if not ok then
      error(err, 0)
    end
  end)
end)
