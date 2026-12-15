# Letter Hive (`letterhive.koplugin`)

A 7-letter honeycomb word puzzle game for **KOReader**, inspired by Spelling Bee / Harf Kovanı. Form words of at least 4 letters using the 7 letters in the hive—always including the center letter—using your own installed KOReader StarDict dictionaries.

## Features

- **Touch-First Honeycomb UI**: Tap the 7 hexagonal tiles directly on your e-reader screen without needing an on-screen keyboard.
- **KOReader Dictionary Integration**: Automatically scans installed StarDict (`.ifo` / `.idx`) dictionaries in `koreader/data/dict/`, caches filtered word lists for fast loading, and supports looking up word definitions via `sdcv` when tapping found words or answers. (Includes a compact built-in starter word list as a fallback if no dictionary is installed for a language.)
- **Multi-Language UI & Gameplay**: Independently choose both the **UI Language** and **Game Language** (`English`, `Türkçe`, `Deutsch`, `Français`, `Español`), with language-aware UTF-8 case folding (including Turkish `ı`/`I` and `i`/`İ` rules).
- **Configurable Hive Size**: Adjust the honeycomb size (**Small**, **Medium**, **Large**) in Settings to fit different e-reader screen sizes.
- **Game Rules & Scoring**:
  - Minimum 4 letters per word; letters can be reused.
  - Every word must contain the center letter.
  - 4-letter words score 1 point; longer words score 1 point per letter; pangrams (using all 7 letters) award a +7 bonus.
  - Built-in validation messages (*Too short*, *Missing center letter*, *Not in word list*, *Already found*) and persistent progress saving per language.

## Installation

1. Download the release archive (`letterhive-v2.zip`).
2. Extract it into your KOReader `plugins/` directory so the folder structure looks like:
   ```text
   koreader/plugins/letterhive.koplugin/
   ├── _meta.lua
   ├── main.lua
   └── letterhive/
       ├── dictionary.lua
       ├── fallback_words.lua
       ├── gamewidget.lua
       ├── hexwidget.lua
       ├── lang_rules.lua
       ├── locale.lua
       └── puzzle.lua
   ```
3. Restart KOReader.

## Usage

1. Open **Tools → More tools → Letter Hive** (or bind it to a gesture via Gesture Manager).
2. Tap letters on the honeycomb to build a word in the preview box above the hive, then tap **Submit** (or **Delete**, **Clear**, **Shuffle**, **Answers** below the hive).
3. Tap the **⚙** icon in the top-left corner to change:
   - **UI Language**
   - **Game Language**
   - **Hive Size** (`Small` / `Medium` / `Large`)
   - **Dictionaries** (automatic language matching or manual selection)
   - **New Puzzle** / **Rebuild Dictionary Cache**

## AI Transparency & Attribution

This plugin was designed and written with the assistance of **Gemini** (built by Google). All Lua modules, custom scanline hexagon rendering, StarDict `.idx` parsing, and multi-language localization were generated and iterated through AI-assisted development.

