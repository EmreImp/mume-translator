-- MUME Translator for Mudlet
-- Click [translate] after a received say/tell/narrate line to translate it (English by default).
-- The translation is inserted on the line below the original message.
-- Requires Mudlet 5.1+ and a DeepL API Free key, set with: translator key <your key>

MumeTranslator = MumeTranslator or {}
MumeTranslator.config = {
  apiUrl = "https://api-free.deepl.com/v2/translate",
}

-- The DeepL key and the target language are not part of this script: the `translator key` and
-- `translator language` commands save them in a file in the Mudlet profile, so updating, removing
-- or sharing the package never touches them.
local SETTINGS_FILE = getMudletHomeDir() .. "/mume-translator.lua"
local DEFAULT_LANGUAGE = "EN"

-- Language names accepted by `translator language`, mapped to DeepL target codes.
-- A DeepL code itself (e.g. `de`, `pt-br`) is accepted too.
local LANGUAGES = {
  arabic = "AR", bulgarian = "BG", chinese = "ZH", czech = "CS", danish = "DA", dutch = "NL",
  english = "EN", estonian = "ET", finnish = "FI", french = "FR", german = "DE", deutsch = "DE",
  greek = "EL", hungarian = "HU", indonesian = "ID", italian = "IT", japanese = "JA",
  korean = "KO", latvian = "LV", lithuanian = "LT", norwegian = "NB", polish = "PL",
  portuguese = "PT-PT", brazilian = "PT-BR", romanian = "RO", russian = "RU", slovak = "SK",
  slovenian = "SL", spanish = "ES", swedish = "SV", turkish = "TR", ukrainian = "UK",
}
-- DeepL target codes accepted as typed: the ones above plus regional variants.
local CODES = { ["EN-GB"] = true, ["EN-US"] = true, ["ZH-HANS"] = true, ["ZH-HANT"] = true }
for _, code in pairs(LANGUAGES) do CODES[code] = true end

local PREFIX = "[Translation] "
local LINK = "[translate]"
-- How far (in lines) to look for the original message when it has moved: lines shift when
-- translations are inserted above it or when Mudlet trims the oldest lines of the buffer.
local SEARCH_RADIUS = 500
-- Mudlet wraps long lines into several buffer lines (at 100 characters by default), so a message
-- and its link can span a few lines.
local MAX_MESSAGE_LINES = 10

local function trim(value)
  return (value:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- { apiKey = ..., targetLanguage = ..., off = true }; any may be missing (no `off` = on).
local function loadSettings()
  local saved = {}
  if io.exists(SETTINGS_FILE) and not pcall(table.load, SETTINGS_FILE, saved) then saved = {} end
  return saved
end

local function saveSettings()
  table.save(SETTINGS_FILE, MumeTranslator.settings)
end

MumeTranslator.settings = loadSettings()

local function targetLanguage()
  return MumeTranslator.settings.targetLanguage or DEFAULT_LANGUAGE
end

-- "German (DE)" for a known code, else just the code.
local function languageLabel(code)
  local name = nil
  for candidate, candidateCode in pairs(LANGUAGES) do
    if candidateCode == code and candidate ~= "deutsch" then name = candidate end
  end
  return name and (name:sub(1, 1):upper() .. name:sub(2) .. " (" .. code .. ")") or code
end

-- Last characters of the key, enough to recognise it without showing it.
local function keyHint(key)
  return "…" .. key:sub(-6)
end

-- `translator key` shows whether a key is set, `translator key <key>` saves one,
-- `translator key clear` removes it.
function MumeTranslator.keyCommand(argument)
  argument = trim(argument or "")
  local settings = MumeTranslator.settings
  if argument == "" then
    if settings.apiKey then
      cecho("\n<green>[Translator] DeepL key is set (" .. keyHint(settings.apiKey) .. ").\n")
    else
      cecho("\n<tomato>[Translator] No DeepL key set. Type: ")
      echo("translator key <your key>\n")
    end
  elseif argument == "clear" then
    settings.apiKey = nil
    saveSettings()
    cecho("\n<green>[Translator] DeepL key removed.\n")
  else
    settings.apiKey = argument
    saveSettings()
    cecho("\n<green>[Translator] DeepL key saved (" .. keyHint(argument) .. ").\n")
  end
end

-- `translator language` shows the target language, `translator language <name or DeepL code>`
-- sets it (e.g. german, indonesian, DE, PT-BR).
-- `translator` (or `translator help`): the commands and the current state. Command lines use echo,
-- not cecho, because cecho would read "<key>" as a colour tag.
function MumeTranslator.helpCommand()
  local settings = MumeTranslator.settings
  cecho("\n<green>[Translator]<reset> Click <sky_blue>[translate]<reset> behind a say, tell or narrate to translate it.\n")
  echo("  translator key <key>          save your DeepL key\n")
  echo("  translator key                show whether a key is set\n")
  echo("  translator key clear          remove the key\n")
  echo("  translator language <name>    translate into that language (german, indonesian, DE, ...)\n")
  echo("  translator language           show the current language\n")
  echo("  translator on / off           show or hide the [translate] links\n")
  echo("  translator                    this help and the status\n")
  local state = settings.off and "off" or "on"
  local key = settings.apiKey and ("key set (" .. keyHint(settings.apiKey) .. ")") or "no key set"
  echo("  Now: " .. state .. ", " .. key .. ", translating into " .. languageLabel(targetLanguage()) .. ".\n")
end

-- `translator on` / `translator off`: show or stop adding [translate] links to new messages.
function MumeTranslator.switchCommand(state)
  MumeTranslator.settings.off = (state == "off") or nil
  saveSettings()
  if state == "off" then
    cecho("\n<green>[Translator] Off: new messages get no [translate] link. Type 'translator on' to turn it back on.\n")
  else
    cecho("\n<green>[Translator] On: says, tells and narrates get a [translate] link.\n")
  end
end

function MumeTranslator.languageCommand(argument)
  argument = trim(argument or ""):lower()
  if argument == "" then
    cecho("\n<green>[Translator] Translating into " .. languageLabel(targetLanguage()) .. ".\n")
    return
  end
  local code = LANGUAGES[argument] or (CODES[argument:upper()] and argument:upper())
  if not code then
    cecho("\n<tomato>[Translator] Unknown language '" .. argument .. "'. Use a name such as german or indonesian, or a DeepL code such as DE.\n")
    return
  end
  MumeTranslator.settings.targetLanguage = code
  saveSettings()
  cecho("\n<green>[Translator] Translating into " .. languageLabel(code) .. " from now on.\n")
end

local function lineAt(number)
  return getLines("main", number, number + 1)[1]
end

local function startsWith(value, start)
  return value ~= nil and value:sub(1, #start) == start
end

-- Messages are compared without whitespace: wrapping can drop the space at a line break.
local function squash(value)
  return (value:gsub("%s+", ""))
end

local function consistent(joined, target)
  local length = math.min(#joined, #target)
  return joined:sub(1, length) == target:sub(1, length)
end

-- If the message `target` (squashed) starts on line `first`, returns its last line: the line with
-- the link, or the line the message ends on when the link is already gone. Otherwise nil.
local function messageEnd(first, target)
  local joined = ""
  for number = first, first + MAX_MESSAGE_LINES - 1 do
    local text = lineAt(number)
    if text == nil then return nil end
    joined = joined .. squash(text)
    if joined == "" or not consistent(joined, target) then return nil end
    if #joined >= #target then
      if text:find(LINK, 1, true) then return number end
      if startsWith(trim(lineAt(number + 1) or ""), LINK) then return number + 1 end
      return number
    end
  end
  return nil
end

-- The current last line of the message received as `source`, nearest to where it was.
local function findMessage(source)
  local target = squash(source.line)
  local count = getLineCount("main")
  for offset = 0, SEARCH_RADIUS do
    for _, first in ipairs({ source.hint + offset, source.hint - offset }) do
      if first >= 0 and first <= count then
        local last = messageEnd(first, target)
        if last then return last end
      end
    end
  end
  return nil
end

local function insertLine(number, text)
  moveCursor("main", 0, number)
  insertText("main", text .. "\n")
  moveCursor("main", 0, number)
  selectSection("main", 0, #PREFIX)
  setFgColor("main", 135, 206, 235) -- sky blue, like the appended form
  deselect("main")
  resetFormat("main")
end

-- Removes the [translate] link from line `number`. When the link had been wrapped onto a line of
-- its own, that line is now empty and is deleted.
local function removeLink(number)
  moveCursor("main", 0, number)
  if selectString("main", " " .. LINK, 1) == -1 and selectString("main", LINK, 1) == -1 then return end
  replace("main", "")
  deselect("main")
  if trim(lineAt(number) or "") == "" and lineAt(number + 1) ~= nil then
    moveCursor("main", 0, number)
    deleteLine("main")
  end
end

-- Puts the translation on the line below the message and removes the message's link. Appends the
-- translation at the end instead when the message can't be found or nothing follows it yet.
local function show(source, translation)
  local last = source and findMessage(source)
  if last and lineAt(last + 1) ~= nil then
    if not startsWith(lineAt(last + 1), PREFIX) then insertLine(last + 1, PREFIX .. translation) end
  else
    cecho("\n<sky_blue>" .. PREFIX)
    echo(translation .. "\n")
  end
  if last then removeLink(last) end
  moveCursorEnd("main")
end

-- True when the line below the original message already holds its translation.
local function alreadyTranslated(source)
  local last = findMessage(source)
  return last ~= nil and startsWith(lineAt(last + 1), PREFIX)
end

function MumeTranslator.translate(text, source)
  local config = MumeTranslator.config
  if not MumeTranslator.settings.apiKey then
    cecho("\n<tomato>[Translator] No DeepL key set. Type: ")
    echo("translator key <your key>\n")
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
  local payload = yajl.to_string({ text = { text }, target_lang = targetLanguage() })
  local headers = {
    ["Authorization"] = "DeepL-Auth-Key " .. MumeTranslator.settings.apiKey,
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
  show(pending.source, translation)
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
  if MumeTranslator.settings.off then return end
  text = trim(text or "")
  if text == "" then return end
  -- Remember the line as received (before the link is added) and where it is, to put the
  -- translation right below it later.
  local source = { line = line, hint = getLineNumber("main") }
  echoLink(" " .. LINK, function() MumeTranslator.translate(text, source) end,
    "Translate this message", false)
end

if MumeTranslator.keyAlias then killAlias(MumeTranslator.keyAlias) end
MumeTranslator.keyAlias = tempAlias([[^translator key(?:\s+(.*))?$]], [[MumeTranslator.keyCommand(matches[2])]])
if MumeTranslator.languageAlias then killAlias(MumeTranslator.languageAlias) end
MumeTranslator.languageAlias = tempAlias([[^translator language(?:\s+(.*))?$]],
  [[MumeTranslator.languageCommand(matches[2])]])
if MumeTranslator.helpAlias then killAlias(MumeTranslator.helpAlias) end
MumeTranslator.helpAlias = tempAlias([[^translator(?:\s+help)?$]], [[MumeTranslator.helpCommand()]])
if MumeTranslator.switchAlias then killAlias(MumeTranslator.switchAlias) end
MumeTranslator.switchAlias = tempAlias([[^translator\s+(on|off)$]], [[MumeTranslator.switchCommand(matches[2])]])

if MumeTranslator.successHandler then killAnonymousEventHandler(MumeTranslator.successHandler) end
if MumeTranslator.errorHandler then killAnonymousEventHandler(MumeTranslator.errorHandler) end
MumeTranslator.successHandler = registerAnonymousEventHandler("sysPostHttpDone", MumeTranslator.onSuccess)
MumeTranslator.errorHandler = registerAnonymousEventHandler("sysPostHttpError", MumeTranslator.onError)

if not MumeTranslator.settings.apiKey then
  cecho("<green>[Translator] Loaded. <tomato>No DeepL key set yet. Type: ")
  echo("translator key <your key>\n")
elseif MumeTranslator.settings.off then
  cecho("<green>[Translator] Loaded, but off. Type 'translator on' to show [translate] links.\n")
else
  cecho("<green>[Translator] Loaded. Type 'translator' for help.\n")
end
