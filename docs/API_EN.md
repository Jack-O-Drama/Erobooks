# API v1 — EroBooks Framework 0.2.1

Access the API through a typed property, `EBF_Core Property Core Auto`, assigned to EBF_CoreQuest in the Creation Kit. There is no hardcoded FormID lookup. This API targets the player, not an arbitrary Actor.

## Classification and queries

| Method | Return value / behavior |
| --- | --- |
| `GetAPIVersion()` | 1 |
| `RegisterBook(Book, Int)` | Bool; sets a persistent category override, 1–4 |
| `UnregisterBook(Book)` | Removes the API override; JSON/FormList classifications remain valid |
| `GetBookCategory(Book)` | 0 unknown; 1 Romance; 2 Erotic; 3 Explicit; 4 BDSM/Dark Fantasy |
| `GetBookReadCount(Book)` | Total accepted sessions since installation or ResetHistory |
| `GetBookFamiliarity(Book)` | Recent reading count, capped at 4; returns 0 after familiarity recovery |
| `GetLastBook()` | Last book with an accepted session, or None |
| `GetLastCategory()` | Category of the last accepted session |
| `GetLastAppliedDelta()` | Contribution calculated and sent to SLO for the last reading; does not confirm execution by the DLL |
| `GetReadingStimulation()` | Current sum of the framework's eight effects, positive or negative |
| `Backend.GetTotalArousal()` | Total Float value, not clamped to 0–100; this is not Exposure |
| `Backend.IsReady()` | Checks the SLO version; does not diagnose the entire DLL/installation |
| `SyncGlobals()` | Updates the two Global samples if the backend responds to the version query |

Precedence: API override > JSON > FormLists. Within JSON registrations and, separately, within FormLists, Dark > Explicit > Erotic > Romance. Repeated API registration of the same book does not duplicate its index entry; the latest API override wins. Add-ons should avoid competing over classification. Nothing modifies the BOOK record in the plugin.

StorageUtil uses the base Book forms as owners for `EBF.v1.Category`, `EBF.v1.TotalReads`, `EBF.v1.RecentReads`, and `EBF.v1.LastDay`. The `EBF.v1.History` and `EBF.v1.Registered` indexes belong to the Core quest. Do not use `None` as the owner of these keys or clear StorageUtil globally.

Creators can register books without scripts through JSON: see [PACOTES_JSON.md](PACOTES_JSON.md). The API and FormLists remain available. JSON registration uses its own lists and is rebuilt when a save loads. API registrations stored in StorageUtil depend on the co-save; add-ons should reconstruct them if it is lost. JSON packs do not restore lost reading history.

### JSON loader (introduced in 0.2.0)

| Method | Result |
| --- | --- |
| `ReloadBookPacks()` | Bool; False if busy; True if the scan completed, even if files/entries had errors |
| `GetJsonPackCount()` | Files with a valid structure in the last scan |
| `GetJsonBookCount()` | Unique books registered through JSON |
| `GetJsonErrorCount()` | Files/entries skipped because of errors |
| `GetJsonConflictCount()` | Occurrences of conflicting classifications between entries |
| `IsLoadingBookPacks()` | Whether a reload is in progress |

StorageUtil reserves lists `EBF.json.a.1` through `EBF.json.a.4` and `EBF.json.b.1` through `EBF.json.b.4` on the Core quest. These are internal alternating banks; add-ons must not edit them. The loader never sets or removes `EBF.v1.Category` and never writes to reading history. Other JSON helper methods in Core are implementation details, not extension points.

## Reading input

`Int ProcessReading(Book akBook, Float seconds)` is the entry point used by the detector or an add-on providing an alternative reader. `seconds` must be the real-time duration of a completed session, not in-game time. An add-on observing the native session must not duplicate the call. NPC actors are not supported.

| Code | Result |
| ---: | --- |
| 1 | Session accepted; the contribution may be zero because of preference, caps, or familiarity |
| -1 | Unclassified book or None |
| -2 | Framework/category disabled, or essential properties missing |
| -3 | Duration below the minimum |
| -4 | Per-book cooldown active |
| -5 | SLO version unavailable or below the target version |
| -6 | Transaction/JSON reload in progress; silent rejection without a recursive event |

Rejected sessions do not change history. Accepted readings with zero contribution count and renew the familiarity recovery period. `FirstRead` means the first session accepted by EroBooks in this history, not Skyrim's Read flag.

Requested contribution formula:

```text
intensity × preference (-1/0/+1) × familiarity (1/.6/.25/0) × min(seconds/fullEffectDuration, 1)
```

Sessions below the minimum duration are rejected first. Caps reduce the applied contribution. There is currently no additional attenuation based on total arousal.

## Events

Register on your Form/Alias/ActiveEffect as supported by SKSE. Repeat registrations in your OnPlayerLoadGame handler, using an alias where necessary. Events are asynchronous notifications, without guaranteed durable delivery or ordering between listeners. Do not recursively modify the framework from callbacks.

### Typed events through ModEvent

```papyrus
RegisterForModEvent("EBF_BookRead", "OnRead")

Event OnRead(Form bookForm, Int category, Float seconds, Float delta, Bool firstRead, Int recentCount)
EndEvent
```

`EBF_FirstRead` uses exactly the same signature. It is additionally emitted only for the first accepted session.

```papyrus
Event OnReadingStarted(Form bookForm, Int category)
EndEvent

Event OnReadingRejected(Form bookForm, Int reason)
EndEvent
```

Register these handlers for `EBF_ReadingStarted` and `EBF_ReadingRejected`, respectively. Native sessions for unknown books or disabled categories/framework settings are ignored before starting and do not emit reading events. ProcessReading rejections emit an event except for code -6.

### Standard events through SendModEvent

`EBF_Ready`: strArg="0.2.1", numArg=1 (API version). Indicates that initialization, the JSON scan, and event registrations are complete; it does **not** mean every dependency or pack is healthy. Check Backend.IsReady and the JSON counters. A manual reload does not emit EBF_Ready.

`EBF_ArousalSampled`: empty strArg, numArg=total arousal. Emitted when synchronization observes a different total; the change may originate from other mods. It is not a notification for every instantaneous change.

```papyrus
Event OnArousalSampled(String eventName, String strArg, Float total, Form sender)
EndEvent
```

## Maintenance

- `SetEnabled(Bool)`: cancels the current session and changes the enabled flag; preserves history and existing effects.
- `CancelSession()`: cancels only the session in progress, without applying a reading contribution.
- `ClearEffects()`: removes only the eight keys from `EroBooksNG_v1_C1_Positive` through `EroBooksNG_v1_C4_Negative`; does not touch Exposure or other mods' effects.
- `ResetHistory()`: clears the history of all tracked books and the last-reading data; preserves classification and active effects. Makes first-reading bonuses available again.
- `Initialize()`: lifecycle operation used during initialization/load; do not call it from reading callbacks.

Consumers need an adapter compatible with their own API. The event signatures above show the callback interface.

### Backend behavior introduced in 0.1.1

The backend maintains its own clock and publishes flat contributions to SLO. On the first load, it clears the eight legacy effects. Public Core API signatures remain unchanged; readings during a busy update return -6 without consuming history. Backend queries update decay before returning the result.

## Pack format in 0.2.1

The Papyrus API remains v1; the JSON file format is now v2 (`{"0":["romance|Plugin.esp|0x800"]}`). There are no version fields in the JSON. Version 0.2.0 JSON files using category keys are rejected with conversion instructions to avoid results that depend on the BSFixedString cache. See [PACOTES_JSON.md](PACOTES_JSON.md).
