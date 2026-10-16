# Creator books — JSON format v2 (EroBooks 0.2.1)

Registers existing BOOK records in the four categories. The content mod remains responsible for the plugin, text, covers, and placement of books in the world. The creator's pack does not need registration scripts/quests or changes to the EroBooks ESP.

## File and folder

Create a uniquely named JSON file, such as `YourAuthor_YourPack.json`, at this game path:

```text
Data/SKSE/Plugins/StorageUtilData/EroBooks/Packs/YourAuthor_YourPack.json
```

At the root of a mod/ZIP for MO2, start with `SKSE/`, without an additional Data folder. Only JSON files directly inside Packs are read; there is no recursive search. Use the lowercase `.json` extension and UTF-8 without BOM. Unique filenames prevent different authors' files from overwriting each other.

## Template

```json
{
  "0": [
    "romance|MeuMod.esp|0x000800",
    "erotic|MeuMod.esp|0x000801",
    "explicit|MeuMod.esp|0x000802",
    "dark|MeuMod.esp|0x000803"
  ]
}
```

The plugin name and IDs above are placeholders. The `"0"` key is fixed and contains every entry. It is not a category ID. A numeric key prevents the Papyrus case-insensitive string cache from changing the spelling of JSON lookup paths. The outer object is required because the JsonUtil implementation checked during development discards root-level arrays.

Each entry uses `category|PluginName.ext|0xLOCALID`, without spaces around the separators. Spaces that are part of a plugin filename are allowed. Category values are compared case-insensitively: `Romance`, `romance`, and `ROMANCE` all work as values. The spelling of values may change in the log because of the cache, without affecting classification.

| First field | MCM category | API ID |
| --- | --- | ---: |
| romance | Romance | 1 |
| erotic | Erotic | 2 |
| explicit | Explicit | 3 |
| dark | BDSM / Dark Fantasy | 4 |

An empty pack, `{"0": []}`, is valid. Do not add `schema`, `books`, `name`, comments, or other root members. Do not repeat the `0` key. Do not use the old `{"romance": [...]}` format: it depended on the spelling of keys passed through the string cache.

## Identifying the book

Provide the active plugin containing the base BOOK record and its local ID. Do not use a placed reference, translated title, or EditorID.

- Full plugin: a local ID of up to 24 bits. For example, `05000800` in `MeuMod.esp` becomes `MeuMod.esp|0x000800`, removing the two load-order digits.
- Light plugin (ESL or an ESP/ESM flagged as light): use only the 12 local bits. `FE123800` becomes `MeuMod.esp|0x800`.
- Compacting FormIDs or renaming the plugin requires updating the manifest.
- Zero, invalid hexadecimal text, IDs above `0xFFFFFF`, and light IDs above `0xFFF` are rejected. A full ID numerically indistinguishable from a local ID cannot be detected automatically: check the record's origin.

The category uses the MCM settings for intensity, preference, half-life, familiarity, and cooldown. There is no per-book effect metadata.

## Reloading and precedence

Scanning occurs on initialization/save loading and through the MCM's JSON pack reload button. There is no polling during decay cycles. Restart the game when necessary so changes to MO2's virtual filesystem become visible to the process.

Precedence: `RegisterBook()` through the API > JSON > FormLists. Conflicting JSON classifications are resolved as Dark > Explicit > Erotic > Romance, regardless of file order. This is a tie-breaking rule, not an intensity scale. Identical duplicates do not duplicate bonuses or registered books; conflicts are reported in the MCM/log so authors can correct them.

JSON registrations use two dedicated list banks on the Core quest. A reload builds the inactive bank and publishes the result when finished. The previous bank remains inactive until reused. API keys and reading history are never used to store JSON registrations.

Removing/changing an entry or file updates its classification on the next reload. The API or FormLists may still classify that same book. Existing history and applied effects remain; effects continue their normal decay. Reloading does not restore first-reading bonuses.

## Errors and counters

- Unreadable JSON, a root that does not match the exact `{"0": [...]}` envelope, or a non-array value for `0`: the entire file is skipped.
- Invalid entry, unknown category, missing/inactive plugin, incorrect ID, or a record that is not a BOOK: only that entry is skipped.
- Packs that become invalid lose their previous JSON registrations on reload. Fixing and reloading restores registration without erasing history.
- Missing/empty folder: zero JSON files and books.

The MCM shows structurally valid files, unique JSON books, errors, and conflicts. A valid file may contain zero usable books. Counts do not include books registered only through the API/FormLists. `[EroBooksNG JSON]` entries provide error details when the game's Papyrus logging is enabled; they do not depend on EroBooks' DebugLogging setting.

The loader calls Unload(False) before/after reading to avoid cached content and does not write to the files. Native lookup paths are `.`, `.0`, and `.0[index]`. It does not use PathMembers or pass category names back as lookup paths.

## Converting 0.2.0 packs

Convert category-key packs to the template above. Move each book into the single `"0"` array and add its category as the first field. For example:

Old format:

```json
{
  "romance": ["MeuMod.esp|0x000800"]
}
```

Current format:

```json
{
  "0": ["romance|MeuMod.esp|0x000800"]
}
```

Repeat this for every entry in all four categories. Keep a backup of the original outside the active Packs folder, save the converted file as UTF-8 without BOM, and install only the converted copy. The runtime does not support both formats simultaneously.

Check that each referenced plugin is installed, the ID is local and within the correct range for its plugin type, and the record is a BOOK.

## Dependencies and validation

The loader continues to use the existing PapyrusUtil/StorageUtil/JsonUtil and SKSE requirements. JsonUtil must expose JsonInFolder, Load, Unload, IsGood, GetErrors, IsPathObject, IsPathArray, PathCount, and GetPathStringValue. If rebuilding scripts, use the official PSC files from those dependencies. Do not distribute/install stubs in their place.

Local tests that simulate the string cache and dependencies do not replace Skyrim testing. After installing a pack, reload it through the MCM, check the counters, and read one registered book. Test all categories used by the pack. Keep placeholder/test packs outside the active game data unless their entries have been replaced with real records you intend to test.
