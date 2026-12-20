local language_display = require "code_time_tracker.stats.language_display"
local language = require "code_time_tracker.storage.language"

local spec_dir = debug.getinfo(1, "S").source:sub(2):match "^(.*/)"

describe("code_time_tracker.stats.language_display", function()
  it("shouldUseOneBucket when Markdown differs only by case", function()
    assert.are.equal("Markdown", language_display.normalize_display "Markdown")
    assert.are.equal("Markdown", language_display.normalize_display "markdown")
  end)

  it("shouldUseOneBucket when JAVA differs only by case", function()
    assert.are.equal("Java", language_display.normalize_display "JAVA")
    assert.are.equal("Java", language_display.normalize_display "java")
  end)

  it("shouldKeepTheVocabularyResult when the value is already canonical", function()
    assert.are.equal("C", language_display.normalize_display "C")
    assert.are.equal("", language_display.normalize_display "")
    local non_language = language.lookup "text/plain"
    assert.are.equal(non_language.name, language_display.normalize_display "text/plain")
  end)

  it("shouldNotRemap when a vocabulary token collides with a bridge key", function()
    local previous = language_display.bridge.markdown
    language_display.bridge.markdown = "Text"
    local result = language_display.normalize_display "markdown"
    language_display.bridge.markdown = previous
    assert.are.equal("Markdown", result)
  end)

  it("shouldUseTheBridgeTarget when an unknown filetype is in the bridge table", function()
    assert.are.equal("C#", language_display.normalize_display "cs")
    assert.are.equal("C++", language_display.normalize_display "hpp")
    assert.are.equal("Elixir", language_display.normalize_display "exs")
    assert.are.equal("F#", language_display.normalize_display "fsproj")
  end)

  it("shouldReturnTheRawValue when an unknown filetype is not in the bridge table", function()
    assert.are.equal("tmux", language_display.normalize_display "tmux")
    assert.are.equal("alpha", language_display.normalize_display "alpha")
  end)

  it("shouldOnlyContainCanonicalTargets when every bridge entry is checked", function()
    local path = spec_dir .. "../../../lua/code_time_tracker/storage/language/vocabulary.json"
    local file = assert(io.open(path, "rb"))
    local content = file:read "*a"
    file:close()
    local vocabulary = vim.json.decode(content)

    local count = 0
    for token, target in pairs(language_display.bridge) do
      count = count + 1
      assert.is_not_nil(vocabulary.canonical[target], token .. " -> " .. target)
    end
    assert.is_true(count > 0)
  end)

  it("shouldNotOverrideTheVocabulary when a token is already known", function()
    local path = spec_dir .. "../../../lua/code_time_tracker/storage/language/vocabulary.json"
    local file = assert(io.open(path, "rb"))
    local content = file:read "*a"
    file:close()
    local vocabulary = vim.json.decode(content)

    local tokens = {}
    for name in pairs(vocabulary.canonical) do
      tokens[#tokens + 1] = name
    end
    for alias in pairs(vocabulary.aliases) do
      tokens[#tokens + 1] = alias
    end

    local checked = 0
    for _, token in ipairs(tokens) do
      local outcome = language.lookup(token)
      if outcome.kind ~= "unknown" and outcome.kind ~= "blank" then
        checked = checked + 1
        assert.are.equal(outcome.name, language_display.normalize_display(token), token)
      end
    end
    assert.is_true(checked > 0)
  end)
end)
