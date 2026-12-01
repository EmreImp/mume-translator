# MUME Translator for Mudlet

Adds a **`[translate]`** link to what other players say, tell you and narrate in [MUME](https://mume.org/). Click it, and the message is translated with [DeepL](https://www.deepl.com/) (into English, or [a language you choose](#commands)) and shown on the line below:

```
Gorbag tells you 'Wo treffen wir uns heute Abend?'
[Translation] Where are we meeting tonight?
```

Nothing is translated or sent anywhere until you click.

## Contents

- [Install](#install)
- [Get a DeepL key](#get-a-deepl-key)
- [Commands](#commands)
- [Update](#update)
- [What gets a link](#what-gets-a-link)
- [Settings](#settings)
- [Troubleshooting](#troubleshooting)
- [Privacy](#privacy)
- [Development](#development)
- [Thanks](#thanks)

## Install

Needs Mudlet 5.1 or newer. Type this in Mudlet's command line:

```
lua installPackage("https://github.com/EmreImp/mume-translator/releases/latest/download/Translator.mpackage")
```

Or download `Translator.mpackage` from the [latest release](https://github.com/EmreImp/mume-translator/releases/latest) and install it in Mudlet's **Package Manager**.

Then [get a DeepL key](#get-a-deepl-key) and [set it](#commands).

## Get a DeepL key

1. Sign up for **DeepL API Free** at <https://www.deepl.com/pro-api>. DeepL asks for a credit card to verify you, but the free plan costs nothing.
2. On your DeepL account page, open **API Keys** and copy the key. Free keys end in `:fx`.

The free plan allows 500,000 characters a month, far more than chat needs. Keep the key private: anyone who has it can use your quota.

## Commands

Type in Mudlet (these commands are never sent to MUME):

| Command | Does |
|---|---|
| `translator` | Shows these commands and the status: on or off, whether a key is set, and the language. |
| `translator off` | Stops adding `[translate]` links to new messages. |
| `translator on` | Adds them again (the default). |
| `translator key <your key>` | Saves your DeepL key. |
| `translator key` | Shows whether a key is set. |
| `translator key clear` | Removes the key. |
| `translator language <language>` | Translates into that language from now on, e.g. `translator language german`, `translator language indonesian`. |
| `translator language` | Shows the current language (English by default). |

Languages: arabic, brazilian, bulgarian, chinese, czech, danish, dutch, english, estonian, finnish, french, german, greek, hungarian, indonesian, italian, japanese, korean, latvian, lithuanian, norwegian, polish, portuguese, romanian, russian, slovak, slovenian, spanish, swedish, turkish, ukrainian. DeepL codes such as `DE`, `EN-GB` or `PT-BR` work too; DeepL lists all its languages and codes on its [supported languages page](https://developers.deepl.com/docs/getting-started/supported-languages) (use the "target" codes).

Key, language and on/off are saved in your Mudlet profile folder (`mume-translator.lua`), not in the package, so they stay set when you update.

## Update

```
lua uninstallPackage("Translator"); installPackage("https://github.com/EmreImp/mume-translator/releases/latest/download/Translator.mpackage")
```

Mudlet won't install over an existing package, so this removes the old one first. Your settings stay as they are.

## What gets a link

| Channel | Example |
|---|---|
| say | `Gorbag says 'Hallo zusammen'` |
| tell (to you) | `Gorbag tells you 'Wo treffen wir uns?'` |
| narrate | `Gorbag narrates 'Quelqu'un à Bree ?'` |

- The message must be in quotes. Mobs' speech gets a link too.
- No link for your own messages, other channels (yell, whisper, group, ...) or emotes.
- After translating, the link disappears.
- If the game itself splits a message over two lines, only the first line is translated.

## Settings

Only one, for a paid DeepL Pro key: at the top of the **MUME Translator** script in Mudlet's Script Editor, change `apiUrl` to `https://api.deepl.com/v2/translate` and click **Save Item**. Updating the package resets it.

## Troubleshooting

| You see | Fix |
|---|---|
| `No DeepL key set` | Run `translator key <your key>`. |
| `Request failed: ... 403` | Wrong key, or a free key with the Pro `apiUrl` (or the other way round). |
| `Request failed: ... 456` | Your monthly DeepL quota is used up. |
| `A translation is already in progress` | Wait a second and click again. |
| No links at all | Reconnect, or check in the Script Editor that **MUME Translator** is ticked. |

## Privacy

A click sends that one message to DeepL, nothing else. On the free plan DeepL may keep the text, so think before translating anything private.

## Development

- `Translator.lua` is the script; `build_package.py` builds `Translator.mpackage` from it (`python build_package.py`).
- To release: raise `VERSION` in `build_package.py`, commit, then push a matching tag:
  ```
  git tag v1.4.0
  git push origin main v1.4.0
  ```
  GitHub builds the package and publishes the release ([release.yml](.github/workflows/release.yml)). The build stops if the tag and `VERSION` differ.

## Thanks

To all my friends who helped me test this. And no I am not affiliated with DeepL. This is only a hobby side-project for me thus use it at your own risk and think once more: there is nothing like a free-plan. Your data may be used to train/crunch or whatsoever so be carefull on what you are translating.
