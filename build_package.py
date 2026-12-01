"""Build the importable Mudlet .mpackage from Translator.lua."""
from datetime import datetime
from pathlib import Path
from xml.sax.saxutils import escape
from zipfile import ZIP_DEFLATED, ZipFile


ROOT = Path(__file__).resolve().parent
SOURCE = ROOT / "Translator.lua"
OUTPUT = ROOT / "Translator.mpackage"

# Package details shown in Mudlet's Package Manager. Raise VERSION for every release.
NAME = "Translator"
TITLE = "MUME Translator"
AUTHOR = "Emre Impraimoglu"
VERSION = "1.1.0"
DESCRIPTION = (
    "Adds a [translate] link to says, tells and narrates in MUME. "
    "Clicking it translates the message with DeepL and shows the translation on the line below. "
    "Needs a DeepL API key."
)


def lua_string(value):
    """A Lua long string; Mudlet's config.lua uses this form."""
    if "]]" in value:
        raise ValueError(f"Package detail must not contain ']]': {value!r}")
    return f"[[{value}]]"


config = "\n".join([
    f"mpackage = {lua_string(NAME)}",
    f"author = {lua_string(AUTHOR)}",
    f"icon = {lua_string('')}",
    f"title = {lua_string(TITLE)}",
    f"description = {lua_string(DESCRIPTION)}",
    f"version = {lua_string(VERSION)}",
    f"dependencies = {lua_string('')}",
    f'created = "{datetime.now().astimezone().isoformat(timespec="seconds")}"',
    "",
])

lua = escape(SOURCE.read_text(encoding="utf-8"))
xml = f'''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE MudletPackage>
<MudletPackage version="1.0">
  <TriggerPackage/>
  <AliasPackage/>
  <ActionPackage/>
  <ScriptPackage>
    <ScriptGroup isActive="yes" isFolder="yes">
      <name>MUME Translator</name>
      <packageName>{NAME}</packageName>
      <script></script>
      <eventHandlerList/>
      <Script isActive="yes" isFolder="no">
        <name>MUME Translator</name>
        <packageName>{NAME}</packageName>
        <script>{lua}</script>
        <eventHandlerList/>
      </Script>
    </ScriptGroup>
  </ScriptPackage>
  <KeyPackage/>
</MudletPackage>
'''

with ZipFile(OUTPUT, "w", ZIP_DEFLATED) as package:
    package.writestr("Translator.xml", xml)
    package.writestr("config.lua", config)

print(f"Created {OUTPUT} (version {VERSION})")
