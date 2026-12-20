--- Exact mirror of the ctt-server language vocabulary.
---
--- Display-only: lookups never rewrite a stored value. The algorithm mirrors
--- `LanguageVocabulary.normalize` and the VS Code client's
--- `src/language/language-vocabulary.ts`.
local M = {}

M.OTHER = "Other"

---@class CttLanguageLookup
---@field name string
---@field kind string

local JSON_PATH = (function()
  local source = debug.getinfo(1, "S").source
  local path = source:sub(1, 1) == "@" and source:sub(2) or source
  return path:match "^(.*/)" .. "language/vocabulary.json"
end)()

local index = {}
local non_languages = {}
local loaded = false

---@param value string
---@return string
local function fold(value)
  local bytes = { value:byte(1, -1) }
  local chars = {}
  local count = #bytes
  local position = 1
  while position <= count do
    local first = bytes[position]
    local length = 1
    local codepoint = first
    if first >= 0xF0 and position + 3 <= count then
      length = 4
      codepoint = (first - 0xF0) * 0x40000
        + (bytes[position + 1] - 0x80) * 0x1000
        + (bytes[position + 2] - 0x80) * 0x40
        + (bytes[position + 3] - 0x80)
    elseif first >= 0xE0 and position + 2 <= count then
      length = 3
      codepoint = (first - 0xE0) * 0x1000
        + (bytes[position + 1] - 0x80) * 0x40
        + (bytes[position + 2] - 0x80)
    elseif first >= 0xC0 and position + 1 <= count then
      length = 2
      codepoint = (first - 0xC0) * 0x40 + (bytes[position + 1] - 0x80)
    end
    chars[#chars + 1] = { codepoint = codepoint, start = position, finish = position + length - 1 }
    position = position + length
  end

  local function is_java_whitespace(codepoint)
    if codepoint == 0x09 or codepoint == 0x0A or codepoint == 0x0B or codepoint == 0x0C then
      return true
    end
    if codepoint == 0x0D or codepoint == 0x20 then
      return true
    end
    if codepoint >= 0x1C and codepoint <= 0x1F then
      return true
    end
    if codepoint == 0x1680 then
      return true
    end
    if codepoint >= 0x2000 and codepoint <= 0x2006 then
      return true
    end
    if codepoint >= 0x2008 and codepoint <= 0x200A then
      return true
    end
    if codepoint == 0x2028 or codepoint == 0x2029 then
      return true
    end
    return codepoint == 0x205F or codepoint == 0x3000
  end

  local first_index = 1
  while first_index <= #chars and is_java_whitespace(chars[first_index].codepoint) do
    first_index = first_index + 1
  end
  local last_index = #chars
  while last_index >= first_index and is_java_whitespace(chars[last_index].codepoint) do
    last_index = last_index - 1
  end
  if first_index > last_index then
    return ""
  end
  local trimmed = value:sub(chars[first_index].start, chars[last_index].finish)
  return trimmed:lower()
end

---@return table vocabulary
local function load_vocabulary()
  local file = assert(io.open(JSON_PATH, "rb"))
  local content = file:read "*a"
  file:close()
  local ok, json = pcall(require, "vim.json")
  if ok and json.decode then
    return json.decode(content)
  end
  return vim.fn.json_decode(content)
end

local function ensure_loaded()
  if loaded then
    return
  end
  loaded = true
  local vocabulary = load_vocabulary()
  M.version = vocabulary.version

  local canonical_names = {}
  for name in pairs(vocabulary.canonical) do
    canonical_names[#canonical_names + 1] = name
  end
  table.sort(canonical_names)
  for _, name in ipairs(canonical_names) do
    local token = fold(name)
    if index[token] == nil then
      index[token] = name
    end
  end

  local alias_names = {}
  for alias in pairs(vocabulary.aliases) do
    alias_names[#alias_names + 1] = alias
  end
  table.sort(alias_names)
  local dangling = {}
  for _, alias in ipairs(alias_names) do
    local target = vocabulary.aliases[alias]
    local canonical = index[fold(target)]
    if canonical == nil then
      dangling[#dangling + 1] = alias
    else
      local token = fold(alias)
      if index[token] == nil then
        index[token] = canonical
      end
    end
  end
  M.dangling_aliases = dangling

  for _, value in ipairs(vocabulary.nonLanguages) do
    non_languages[fold(value)] = true
  end
end

setmetatable(M, {
  __index = function(_, key)
    if key == "version" or key == "dangling_aliases" then
      ensure_loaded()
      return rawget(M, key)
    end
  end,
})

---@param raw string?
---@return CttLanguageLookup
function M.lookup(raw)
  if raw == nil then
    return { name = "", kind = "blank" }
  end
  local token = fold(raw)
  if token == "" then
    return { name = "", kind = "blank" }
  end
  ensure_loaded()
  if non_languages[token] then
    return { name = M.OTHER, kind = "non-language" }
  end
  local canonical = index[token]
  if canonical ~= nil then
    return { name = canonical, kind = "canonical" }
  end
  return { name = raw, kind = "unknown" }
end

---@param raw string?
---@return string
function M.normalize(raw)
  return M.lookup(raw).name
end

return M
