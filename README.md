# MUME Translator for Mudlet

A small [Mudlet](https://www.mudlet.org/) package for [MUME](https://mume.org/). When someone talks to you in another language, a clickable **`[translate]`** link appears at the end of the line. Clicking it sends only that message to [DeepL](https://www.deepl.com/) and puts the English translation on the line right below the message, even if you click a message further up:

```
Gorbag tells you 'Wo treffen wir uns heute Abend?' [translate]
[Translation] Where are we meeting tonight?
A troll arrives from the south.
```

Nothing is translated automatically and nothing is sent to the game: text goes to DeepL only when you click a link.

## What is supported

The package watches incoming lines of these three forms. The message must start with a quote (`'` or `"`). The comma before it is optional, so `says 'text'`, `says, 'text'` and `says "text"` all match. The quotes themselves are not sent to DeepL.

| Channel | Line it matches | Example |
|---|---|---|
| **say** | `<someone> says '<text>'` | `An orc says 'Burzum-ishi krimpatul.'` |
| **tell** (to you) | `<someone> tells you '<text>'` | `Gorbag tells you 'Wo treffen wir uns?'` |
| **narrate** | `<someone> narrates '<text>'` | `Gorbag narrates 'Quelqu'un à Bree ?'` |

**Not supported** (no `[translate]` link appears):

- Your own messages: `You say ...`, `You tell ...`, `You narrate ...`.
- Other channels and verbs: yell, shout, whisper, ask, sing, pray, emotes, and group/clan/guild channels.
- Tells to someone other than you: only `tells you` matches.
- Messages that wrap onto a second line: only the first line is translated.

**Things to know about the matching:**

- **Mobs talk the same way players do,** so `The guard says 'Halt!'` also gets a link. Ignore links you don't need; nothing happens unless you click. Prose without a quote, such as `A sign says the following: ...`, gets no link.
- **The target language is English** by default. The source language is detected by DeepL.

## Requirements

- **Mudlet 5.1 or newer.** `echoLink`, `postHTTP` and the HTTP events are used.
- **A DeepL API key** (see below). The free plan is enough for chat.

## Getting a DeepL API key

1. Go to <https://www.deepl.com/pro-api> and choose **DeepL API Free**. Don't choose the "DeepL Pro" translator subscription; that's a different product.
2. Create an account and complete the sign-up. DeepL asks for a credit card to verify the account, even on the free plan. The free plan is not charged.
3. After signing in, open your account page and go to the **API Keys** tab. Copy the key.
   - A **free** key ends in `:fx`, for example `1a2b3c4d-....-....:fx`.
4. The free plan allows 500,000 characters per month. That's far more than chat needs. Your usage is shown on the same account page.

**Keep the key private.** Anyone with it can use your quota. Don't post it. The key is never part of the package; it's saved in your Mudlet profile folder (see [Setting your key](#setting-your-key)), so don't share a full profile backup.

**Pro key instead of a free key:** a Pro key doesn't end in `:fx`, and it needs the Pro endpoint. Change `apiUrl` to `https://api.deepl.com/v2/translate` (see [Configuration](#configuration)).

## Installing

1. Install the package, either way:
   - **From the link:** type this in Mudlet's command line and press Enter:
     ```
     lua installPackage("https://github.com/EmreImp/mume-translator/releases/latest/download/Translator.mpackage")
     ```
     The link always points at the newest release.
   - **From a file:** download `Translator.mpackage` from the [latest release](https://github.com/EmreImp/mume-translator/releases/latest). In Mudlet, open **Package Manager**, choose **Install new package**, and select the file.
2. Check the Package Manager: **MUME Translator** should be listed with its version. The main window shows `[Translator] Loaded.`
3. Set your DeepL key once, as below.
4. If no links appear on the next tell, reconnect or reload the profile.

To check that it works, ask someone to `tell` you something, or say something in another language. A `[translate]` link should appear at the end of the line.

**Updating:** `installPackage` refuses a package that is already installed, so remove the old one first. In one line:

```
lua uninstallPackage("Translator"); installPackage("https://github.com/EmreImp/mume-translator/releases/latest/download/Translator.mpackage")
```

Or remove **Translator** in the Package Manager and install again from the link. Your key stays set either way.

## Setting your key

Type these in Mudlet's command line. They're handled by the package and never sent to MUME.

| Command | What it does |
|---|---|
| `translator key <your key>` | Saves the key, for example `translator key 1a2b3c4d-....:fx`. |
| `translator key` | Shows whether a key is set, with only its last characters. |
| `translator key clear` | Removes the saved key. |

The key is saved in plain text in the file `mume-translator.lua` in your Mudlet profile folder. It survives updates and reinstalls of the package. Mudlet shows the command you typed in the main window, so the key is visible there once.

**Upgrading from 1.1.0:** the key you pasted into the script is not carried over. Set it once with `translator key <your key>`.

## Configuration

Settings are at the top of the **MUME Translator** script (`Translator.lua` in this folder). Edit them in the Script Editor and click **Save Item**; they apply right away. An update of the package resets them to the defaults.

| Setting | Default | Meaning |
|---|---|---|
| `targetLanguage` | `"EN"` | Language to translate into, as a DeepL code: `EN`, `DE`, `FR`, `ES` and so on. See DeepL's [list of languages](https://developers.deepl.com/docs/resources/supported-languages). |
| `apiUrl` | `https://api-free.deepl.com/v2/translate` | DeepL endpoint. Use `https://api.deepl.com/v2/translate` for a Pro key. |

**To support another channel,** copy one of the `tempRegexTrigger(...)` blocks near the bottom of the script and change the verb, for example `tells the group`. Keep the rest of the pattern: the message is the 3rd capture group (`matches[4]`), after the speaker and the quote character.

## Using it

- **Click `[translate]`** behind a line, old or new. The translation appears as `[Translation] ...` in sky blue **on the line right below that message**. Everything after it moves down one line.
- **The `[translate]` link disappears** once the translation is in, so each message is translated only once.
- **Long messages work too.** Mudlet wraps lines longer than its wrap width (100 characters by default) onto several lines; the translation goes below the last of them.
- **One translation at a time.** While a request is running, further clicks show `A translation is already in progress`. Wait a second and click again.
- **When the translation goes at the end instead:**
  - The message is still the last line of the output, so there's no line below it yet. The translation is appended, which puts it right below anyway.
  - The message can't be found any more. Mudlet removes the oldest lines once its buffer is full, and the script only looks 500 lines around where the message was. The translation is then appended at the end.

## Troubleshooting

| Message | Cause |
|---|---|
| `No DeepL key set. Type: translator key <your key>` | No key saved yet, or it was removed with `translator key clear`. |
| `Request failed: ... 403` | The key is wrong, or a free key is used with the Pro URL (or the other way round). |
| `Request failed: ... 456` | The monthly character quota is used up. |
| `Could not read the API response` | DeepL answered with something unexpected. Check the key and the account page. |
| `Already translated: see the line below that message.` | That message was translated before; its translation is the line below it. |
| No `[translate]` links at all | The script isn't active or the profile wasn't reloaded. In the Script Editor, check that **MUME Translator** is ticked. |

## Privacy

Clicking `[translate]` sends that message, which was written by another player, to DeepL's servers. Nothing is sent without a click, and nothing else is sent: no character names, no other lines. On the free plan DeepL may keep submitted text to improve its service; see DeepL's terms before translating anything private.

## Files

| File | Purpose |
|---|---|
| `Translator.lua` | The script. Edit this one. |
| `build_package.py` | Builds `Translator.mpackage` from `Translator.lua`. Also holds the package details Mudlet's Package Manager shows (title, author, version, description). |
| `Translator.mpackage` | A local build of the package. Players should use the one from the latest release. |
| `.github/workflows/release.yml` | Builds and publishes a release when a version tag is pushed. |

**To try a change locally,** rebuild the package from this folder and install the new `Translator.mpackage` in Mudlet (remove the old one first):

```
python build_package.py
```

## Releasing

Releases are built by GitHub ([.github/workflows/release.yml](.github/workflows/release.yml)). Pushing a version tag builds `Translator.mpackage` from `Translator.lua` and publishes it as a release, which is what the install link downloads.

1. Raise `VERSION` at the top of `build_package.py`, for example to `1.2.0`, and commit.
2. Tag that commit with the same version and push the tag:
   ```
   git tag v1.2.0
   git push origin main v1.2.0
   ```
3. Watch the **Actions** tab. The release appears under **Releases** when it's done.

The workflow stops if the tag and `VERSION` differ, so the version Mudlet shows always matches the release.

## Thanks

To all my friends who helped me test this. And no I am not affiliated with DeepL. This is only a hobby side-project for me thus use it at your own risk and think once more: there is nothing like a free-plan. Your data may be used to train/crunch or whatsoever so be carefull on what you are translating.