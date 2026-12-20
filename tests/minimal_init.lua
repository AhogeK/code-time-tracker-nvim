-- Minimal init for the headless test run.
--
-- It puts the plugin and the test-only dependencies on the runtime path and
-- keeps the tests away from the shared session database.

-- Pin the time zone so the sync Instant assertions do not depend on the developer's
-- machine. This must run before anything touches the C library's time functions.
vim.env.TZ = "UTC"

local root = vim.fn.fnamemodify(vim.fn.resolve(debug.getinfo(1, "S").source:sub(2)), ":p:h:h")

vim.opt.runtimepath:prepend(root)
vim.opt.runtimepath:append(root .. "/.tests/site/pack/deps/start/plenary.nvim")
vim.opt.swapfile = false
vim.opt.shadafile = "NONE"

-- Tests must never touch the database shared with the JetBrains plugin.
vim.env.CTT_TEST_MODE = "1"

-- `--noplugin` keeps the plugin directory unloaded, so plenary's command has to
-- be sourced explicitly before the busted runner can be called.
vim.cmd "runtime! plugin/plenary.vim"
require "plenary.busted"
