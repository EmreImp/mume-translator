-- MUME Translator for Mudlet
-- Click [translate] after a received say/tell/narrate line to translate it to English.
-- The translation is inserted on the line below the original message.
-- Requires Mudlet 5.1+ and a DeepL API Free key, set with: translator key <your key>

MumeTranslator = MumeTranslator or {}
MumeTranslator.config = {
  targetLanguage = "EN",
  apiUrl = "https://api-free.deepl.com/v2/translate",
}

-- The DeepL key is not part of this script: `translator key <key>` saves it in a file in the
-- Mudlet profile, so updating, removing or sharing the package never touches it.
local KEY_FILE = getMudletHomeDir() .. "/mume-translator.lua"

local PREFIX = "[Translation] "
-- How far (in lines) to look for the original message when it has moved: lines shift when
-- translations are inserted above it or when Mudlet trims the oldest lines of the buffer.
local SEARCH_RADIUS = 500

local function trim(value)
  return (value:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function loadKey()
  if not io.exists(KEY_FILE) then return nil end
  local saved = {}
  local ok = pcall(table.load, KEY_FILE, saved)
  return ok and saved.apiKey or nil
end

-- Last characters of the key, enough to recognise it without showing it.
local function keyHint(key)
  return "…" .. key:sub(-6)
end

MumeTranslator.apiKey = loadKey()

-- `translator key` shows whether a key is set, `translator key <key>` saves one,
-- `translator key clear` removes it.
function MumeTranslator.keyCommand(argument)
  argument = trim(argument or "")
  if argument == "" then
    if MumeTranslator.apiKey then
      cecho("\n<green>[Translator] DeepL key is set (" .. keyHint(MumeTranslator.apiKey) .. ").\n")
    else
      cecho("\n<tomato>[Translator] No DeepL key set. Type: translator key <your key>\n")
    end
  elseif argument == "clear" then
    MumeTranslator.apiKey = nil
    os.remove(KEY_FILE)
    cecho("\n<green>[Translator] DeepL key removed.\n")
  else
    MumeTranslator.apiKey = argument
    table.save(KEY_FILE, { apiKey = argument })
    cecho("\n<green>[Translator] DeepL key saved (" .. keyHint(argument) .. ").\n")
  end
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
  if not MumeTranslator.apiKey then
    cecho("\n<tomato>[Translator] No DeepL key set. Type: translator key <your key>\n")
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
    ["Authorization"] = "DeepL-Auth-Key " .. MumeTranslator.apiKey,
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

if MumeTranslator.keyAlias then killAlias(MumeTranslator.keyAlias) end
MumeTranslator.keyAlias = tempAlias([[^translator key(?:\s+(.*))?$]], [[MumeTranslator.keyCommand(matches[2])]])

if MumeTranslator.successHandler then killAnonymousEventHandler(MumeTranslator.successHandler) end
if MumeTranslator.errorHandler then killAnonymousEventHandler(MumeTranslator.errorHandler) end
MumeTranslator.successHandler = registerAnonymousEventHandler("sysPostHttpDone", MumeTranslator.onSuccess)
MumeTranslator.errorHandler = registerAnonymousEventHandler("sysPostHttpError", MumeTranslator.onError)

if not MumeTranslator.apiKey then
  cecho("<green>[Translator] Loaded. <tomato>No DeepL key set yet. Type: translator key <your key>\n")
else
  cecho("<green>[Translator] Loaded.\n")
end
