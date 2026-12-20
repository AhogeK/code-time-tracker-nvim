--- Display-only bridge from Neovim filetypes the server vocabulary does not
--- know yet to canonical vocabulary names.
---
--- Mirrors the VS Code sibling's `src/stats/vscode-language-display.ts`: the
--- vocabulary lookup runs first, and the bridge is consulted only when its
--- outcome is `unknown`. Stored and pushed values are never rewritten.
local language = require "code_time_tracker.storage.language"

local M = {}

--- Neovim filetype (folded) to canonical vocabulary name.
--- Every target is asserted to exist in the server vocabulary by the spec.
---@type table<string, string>
M.bridge = {
  ["as"] = "ActionScript",
  ["cfg"] = "INI",
  ["cl"] = "Common Lisp",
  ["clj"] = "Clojure",
  ["cs"] = "C#",
  ["cshtml"] = "HTML+Razor",
  ["env"] = "Dotenv",
  ["erl"] = "Erlang",
  ["ex"] = "Elixir",
  ["exs"] = "Elixir",
  ["fs"] = "F#",
  ["fsproj"] = "F#",
  ["fsx"] = "F#",
  ["gitcommit"] = "Git Commit",
  ["gql"] = "GraphQL",
  ["h"] = "C",
  ["hpp"] = "C++",
  ["hs"] = "Haskell",
  ["ml"] = "OCaml",
  ["rmd"] = "RMarkdown",
  ["tf"] = "Terraform Template",
  ["txt"] = "Text",
  ["vimrc"] = "Vim script",
}

---@param value string
---@return string folded
local function fold(value)
  return (value:gsub("^%s+", ""):gsub("%s+$", ""):lower())
end

--- The bucket a language value is shown in.
---
--- The vocabulary lookup runs first: blank, non-language and canonical results
--- are returned unchanged. Only an `unknown` result is looked up in the
--- Neovim bridge table, falling back to the raw value.
---@param raw string?
---@return string bucket
function M.normalize_display(raw)
  local outcome = language.lookup(raw)
  if outcome.kind ~= "unknown" then
    return outcome.name
  end
  return M.bridge[fold(outcome.name)] or outcome.name
end

return M
