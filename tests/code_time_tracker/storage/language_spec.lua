local language = require "code_time_tracker.storage.language"
local spec_dir = debug.getinfo(1, "S").source:sub(2):match "^(.*/)"
local vocabulary_path = spec_dir
  .. "../../../lua/code_time_tracker/storage/language/vocabulary.json"

local function read_vocabulary()
  local file = assert(io.open(vocabulary_path, "rb"))
  local content = file:read "*a"
  file:close()
  return content
end

local function decode_json(content)
  local ok, json = pcall(require, "vim.json")
  if ok and json.decode then
    return json.decode(content)
  end
  return vim.fn.json_decode(content)
end

describe("code_time_tracker.storage.language", function()
  it("shouldBeExactlyTheServerCopy when measuring the committed vocabulary", function()
    local raw = read_vocabulary()

    assert.are.equal(39845, #raw)
  end)

  it("shouldHaveTheServerChecksum when hashing the committed vocabulary", function()
    local raw = read_vocabulary()

    assert.are.equal(
      "be7de60211d7604b68a70bcb399b8252f5d4a51576a88100f995fb9a43a8ea04",
      vim.fn.sha256(raw)
    )
  end)

  it("shouldExposeTheVocabularyShape when loading the vocabulary", function()
    local vocabulary = decode_json(read_vocabulary())

    assert.are.equal(2, language.version)
    assert.are.equal(2, vocabulary.version)
    local canonical_count = 0
    for _ in pairs(vocabulary.canonical) do
      canonical_count = canonical_count + 1
    end
    assert.are.equal(842, canonical_count)
    local alias_count = 0
    for _ in pairs(vocabulary.aliases) do
      alias_count = alias_count + 1
    end
    assert.are.equal(489, alias_count)
    assert.are.equal(76, #vocabulary.nonLanguages)
    assert.is_table(language.dangling_aliases)
  end)

  it("shouldFoldCase when looking up Markdown in either case", function()
    local upper = language.lookup "Markdown"
    local lower = language.lookup "markdown"

    assert.are.equal("Markdown", upper.name)
    assert.are.equal("canonical", upper.kind)
    assert.are.equal(upper.name, lower.name)
    assert.are.equal(upper.kind, lower.kind)
  end)

  it("shouldResolveToCanonicalName when looking up JAVA", function()
    local result = language.lookup "JAVA"

    assert.are.equal("Java", result.name)
    assert.are.equal("canonical", result.kind)
  end)

  it("shouldResolveAliasesToCanonicalName when looking up an alias", function()
    local result = language.lookup "js"

    assert.are.equal("JavaScript", result.name)
    assert.are.equal("canonical", result.kind)
    assert.are_not.equal("js", result.name)
  end)

  it("shouldMapToOther when looking up a non-language", function()
    local result = language.lookup "archive"

    assert.are.equal("Other", result.name)
    assert.are.equal("non-language", result.kind)
    assert.are.equal("Other", language.OTHER)
  end)

  it("shouldReturnRawValue when looking up an unknown identifier", function()
    local result = language.lookup "Brainfuck-Unknown"

    assert.are.equal("Brainfuck-Unknown", result.name)
    assert.are.equal("unknown", result.kind)
  end)

  it("shouldReturnBlank when the value is nil or blank", function()
    local nil_result = language.lookup(nil)
    local empty_result = language.lookup ""
    local spaces_result = language.lookup " \t\n\r"

    assert.are.equal("", nil_result.name)
    assert.are.equal("blank", nil_result.kind)
    assert.are.equal("", empty_result.name)
    assert.are.equal("blank", empty_result.kind)
    assert.are.equal("", spaces_result.name)
    assert.are.equal("blank", spaces_result.kind)
  end)

  it("shouldStripJavaWhitespace when folding a padded value", function()
    local result = language.lookup "  \tMarkdown\n"

    assert.are.equal("Markdown", result.name)
    assert.are.equal("canonical", result.kind)
  end)

  it("shouldKeepNbsp when folding a value with a trailing NBSP", function()
    local raw = "Markdown\194\160"

    local result = language.lookup(raw)

    assert.are.equal(raw, result.name)
    assert.are.equal("unknown", result.kind)
  end)

  it("shouldNormalizeToTheLookupName when normalizing", function()
    assert.are.equal("Markdown", language.normalize "markdown")
    assert.are.equal("Other", language.normalize "archive")
    assert.are.equal("", language.normalize(nil))
  end)
end)
