-- MUME Translator for Mudlet
-- Click [translate] after a received say/tell/narrate line to translate it to English.
-- The translation is inserted on the line below the original message.
-- Requires Mudlet 5.1+ and a DeepL API Free key.

MumeTranslator = MumeTranslator or {}
MumeTranslator.config = MumeTranslator.config or {
  apiKey = "", -- Paste your DeepL API Free key between the quotes.
  targetLanguage = "EN",
  apiUrl = "https://api-free.deepl.com/v2/translate",
}

local PREFIX = "[Translation] "
-- How far (in lines) to look for the original message when it has moved: lines shift when
-- translations are inserted above it or when Mudlet trims the oldest lines of the buffer.
local SEARCH_RADIUS = 500

local function trim(value)
  return (value:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function lineAt(number)
  return getLines("main", number, number + 1)[1]
end

local function startsWith(value, start)
  return value ~= nil and value:sub(1, #start) == start
end

-- The current number of the line that starts with `original`, nearest to where it was (`hint`).
local function findLine(original, hint)
  local last = getLineCount("main")
  for offset = 0, SEARCH_RADIUS do
    for _, number in ipairs({ hint + offset, hint - offset }) do
      if number >= 0 and number <= last and startsWith(lineAt(number), original) then return number end
    end
  end
  return nil
end

-- Inserts the translation as a new line right below the original. Returns false when that is not
-- possible (original no longer found, or it is still the last line), so the caller can append instead.
local function insertBelow(source, translation)
  local number = findLine(source.line, source.hint)
  if not number then return false end
  local below = lineAt(number + 1)
  if below == nil then return false end
  if startsWith(below, PREFIX) then return true end -- already translated (e.g. clicked twice)
  moveCursor("main", 0, number + 1)
  insertText("main", PREFIX .. translation .. "\n")
  moveCursor("main", 0, number + 1)
  selectSection("main", 0, #PREFIX)
  setFgColor("main", 135, 206, 235) -- sky blue, like the appended form
  deselect("main")
  resetFormat("main")
  moveCursorEnd("main")
  return true
end

-- True when the line below the original message already holds its translation.
local function alreadyTranslated(source)
  local number = findLine(source.line, source.hint)
  return number ~= nil and startsWith(lineAt(number + 1), PREFIX)
end

function MumeTranslator.translate(text, source)
  local config = MumeTranslator.config
  if not config.apiKey or config.apiKey == "" then
    cecho("\n<tomato>[Translator] Set MumeTranslator.config.apiKey in the Translator script first.\n")
    return
  end
  if source and alreadyTranslated(source) then
    cecho("\n<tomato>[Translator] Already translated: see the line below that message.\n")
    return
  end
  if MumeTranslator.pending then
    cecho("\n<tomato>[Translator] A translation is already in progress; try again in a moment.\n")
    return
  end

  text = trim(text or "")
  if text == "" then return end

  MumeTranslator.pending = { source = source }
  -- DeepL's v2 endpoint requires `text` to be an array, even for one string.
  local payload = yajl.to_string({ text = { text }, target_lang = config.targetLanguage })
  local headers = {
    ["Authorization"] = "DeepL-Auth-Key " .. config.apiKey,
    ["Content-Type"] = "application/json",
  }
  local ok, err = pcall(postHTTP, payload, config.apiUrl, headers)
  if not ok then
    MumeTranslator.pending = nil
    cecho("\n<tomato>[Translator] Could not send request: " .. tostring(err) .. "\n")
  end
end

function MumeTranslator.onSuccess(_, url, body)
  if url ~= MumeTranslator.config.apiUrl then return true end
  local pending = MumeTranslator.pending or {}
  MumeTranslator.pending = nil
  local ok, data = pcall(yajl.to_value, body)
  if not ok or not data or not data.translations or not data.translations[1] then
    cecho("\n<tomato>[Translator] Could not read the API response. Check the key and DeepL account.\n")
    return true
  end
  local translation = data.translations[1].text:gsub("[\r\n]+", " ")
  if not (pending.source and insertBelow(pending.source, translation)) then
    cecho("\n<sky_blue>" .. PREFIX)
    echo(translation .. "\n")
  end
  return true
end

function MumeTranslator.onError(_, message, url)
  if url ~= MumeTranslator.config.apiUrl then return true end
  MumeTranslator.pending = nil
  cecho("\n<tomato>[Translator] Request failed: " .. tostring(message) .. "\n")
  return true
end

-- MUME renders speech as: Name says 'text' / Name tells you 'text' / Name narrates 'text'
-- (optionally with a comma before the quote). The opening quote is required, so prose such as
-- "A sign says ..." does not match. The closing quote is optional (a wrapped message has none on
-- its first line) and is kept out of the captured text.
-- matches[2] = speaker, matches[3] = quote character, matches[4] = message.
if MumeTranslator.sayTrigger then killTrigger(MumeTranslator.sayTrigger) end
if MumeTranslator.tellTrigger then killTrigger(MumeTranslator.tellTrigger) end
if MumeTranslator.narrateTrigger then killTrigger(MumeTranslator.narrateTrigger) end
MumeTranslator.sayTrigger = tempRegexTrigger(
  [[^(.+?) says,? (['"])(.*?)\2?$]],
  [[MumeTranslator.capture(matches[4])]]
)
MumeTranslator.tellTrigger = tempRegexTrigger(
  [[^(.+?) tells you,? (['"])(.*?)\2?$]],
  [[MumeTranslator.capture(matches[4])]]
)
MumeTranslator.narrateTrigger = tempRegexTrigger(
  [[^(.+?) narrates,? (['"])(.*?)\2?$]],
  [[MumeTranslator.capture(matches[4])]]
)

function MumeTranslator.capture(text)
  text = trim(text or "")
  if text == "" then return end
  -- Remember the line as received (before the link is added) and where it is, to put the
  -- translation right below it later.
  local source = { line = line, hint = getLineNumber("main") }
  echoLink(" [translate]", function() MumeTranslator.translate(text, source) end,
    "Translate this message to English", false)
end

if MumeTranslator.successHandler then killAnonymousEventHandler(MumeTranslator.successHandler) end
if MumeTranslator.errorHandler then killAnonymousEventHandler(MumeTranslator.errorHandler) end
MumeTranslator.successHandler = registerAnonymousEventHandler("sysPostHttpDone", MumeTranslator.onSuccess)
MumeTranslator.errorHandler = registerAnonymousEventHandler("sysPostHttpError", MumeTranslator.onError)

if not MumeTranslator.config.apiKey or MumeTranslator.config.apiKey == "" then
  cecho("<green>[Translator] Loaded. Configure your DeepL API key in this script.\n")
else
  cecho("<green>[Translator] Loaded.\n")
end
