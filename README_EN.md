# EroBooks Framework

*Some stories stay with you long after you close the book.*

**EroBooks is a reading framework built on SLO Aroused NG.** Supported books influence the player character's arousal based on their category, the player's preferences, and the time spent reading.

Creators can add support for their books through JSON files, without editing the EroBooks plugin or writing scripts.

## How it works

When you close a supported book, the framework evaluates the reading duration and applies the corresponding contribution through SLO Aroused NG. Effects decay over in-game time, and repeated readings provide diminishing returns.

The framework supports four categories:

| Category | JSON identifier |
| --- | --- |
| Romance | `romance` |
| Erotic | `erotic` |
| Explicit | `explicit` |
| Dark / BDSM / Dark Fantasy | `dark` |

Players can set a preference for each category in the MCM:

- **Like:** reading can increase arousal.
- **Neutral:** reading adds no new arousal contribution.
- **Dislike:** reading can decrease arousal.

Effect intensity and duration are configurable. The category describes the book; the character's response depends on the selected preferences.

## Features

- SLO Aroused NG integration for reading effects.
- Separate preferences for all four categories.
- Minimum reading duration and a time-based contribution up to the configured full-effect duration.
- A per-book cooldown and diminishing returns for repeated readings.
- Effect decay over in-game time.
- An MCM with settings, diagnostics, and JSON pack reloading.
- Book registration using the source plugin and local FormID.

The system measures how long a book stays open; it does not check whether every page has been read. Only registered books receive a category. EroBooks does not automatically analyze book titles or content.

## Requirements

| Mod | Purpose |
| --- | --- |
| **SLO Aroused NG** | Provides the arousal system. Install all mandatory dependencies listed on its mod page as well. |
| **powerofthree's Papyrus Extender** | Provides the book-reading events. Required by EroBooks. |
| **SkyUI** | Provides the MCM configuration menu. |

Use versions compatible with your Skyrim and SKSE installation. The author tested EroBooks with **SLO Aroused NG 3.3.5**.

## Installation

The `.pex` files are the compiled scripts used by the game. With these files included in the download, you do not need to compile the `.psc` source files to play.

1. Install the requirements and their dependencies.
2. Install EroBooks through your mod manager and enable its `.esp` plugin.
3. Install a JSON pack that registers the books you want to use, along with the mods providing those books.
4. Launch the game through SKSE and configure your preferences in the EroBooks MCM.

### Downloading from GitHub

Select **Code → Download ZIP** to download the repository. Extract the archive and use the directory containing the `.esp` plugin as the mod root: `Scripts`, `Interface`, and the other game folders should sit alongside it.

For MO2, compress the contents of that directory into a ZIP and install it normally. If installing the GitHub ZIP directly, adjust the installation root to the directory containing the `.esp`; the archive may include an outer folder named after the repository.

The `.psc` files are included for reference and modification. The game uses the corresponding `.pex` files.

## Adding book support with JSON

Create a uniquely named file, such as `YourAuthor_YourPack.json`, and install it at:

```text
Data/SKSE/Plugins/StorageUtilData/EroBooks/Packs/YourAuthor_YourPack.json
```

Inside a mod package, the path normally starts at `SKSE/`, because the mod manager installs the package contents into `Data`.

### Example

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

**The plugin name and IDs above are placeholders.** Replace them with your books' actual values.

Each entry uses this format:

```text
category|Plugin.ext|0xLOCALFORMID
```

- The outer **`"0"` key is fixed** and contains all entries. It does not represent a category.
- Use one of the four category identifiers listed above.
- Provide the source plugin's full filename, including `.esp`, `.esm`, or `.esl`.
- Use the **local FormID of the BOOK base record**, without the load-order prefix. Do not use the ID of a placed reference.
- Do not add extra spaces around the `|` separators.
- Save as **UTF-8 without BOM**, with the lowercase `.json` extension, no comments, and no trailing comma after the last entry.
- Place the file directly inside `EroBooks/Packs/`, without subfolders.

For example, a full FormID of `05000800` corresponds to local ID `0x000800`. For a light plugin, `FE123800` corresponds to local ID `0x800`.

JSON packs only classify existing books. They do not create books or distribute them to shops, containers, or NPCs. One file may register multiple books; separate packs for different mods can make maintenance easier.

After installing or editing a pack, use the JSON reload option in the MCM. If you added new files through your mod manager, restart the game so they become available. Check the MCM counters and diagnostics to confirm loading.

See the [JSON pack guide](docs/PACOTES_JSON.md) for format rules, precedence, and troubleshooting, or the [Papyrus API reference](docs/API.md) for script integration. Both guides are in English.

## Updates and bug reports

Keep `.psc` and `.pex` files from the same version together. Editing a `.psc` alone does not change in-game behavior: its corresponding `.pex` must also be recompiled and updated.

When reporting an issue, include your EroBooks, Skyrim, and SLO Aroused NG versions, plus the steps to reproduce it. For book integration issues, include the JSON file and the MCM counters. If you have a Papyrus log, include the relevant entries marked `[EroBooksNG]` or `[EroBooksNG JSON]`.

## Credits

Thanks to the authors and contributors of **SLO Aroused NG**, **SKSE**, **SkyUI**, **PapyrusUtil**, and **powerofthree's Papyrus Extender** for the resources used by this framework.
