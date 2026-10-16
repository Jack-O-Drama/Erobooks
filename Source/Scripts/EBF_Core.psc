Scriptname EBF_Core extends Quest
; Player-only reading service. No NPCs, dialogue, voices or scene dependencies.
EBF_MCM Property Config Auto
EBF_SLOBridge Property Backend Auto
FormList Property RomanceBooks Auto
FormList Property EroticBooks Auto
FormList Property ExplicitBooks Auto
FormList Property DarkBooks Auto
GlobalVariable Property TotalArousalGlobal Auto
GlobalVariable Property ReadingEffectGlobal Auto

Book _sessionBook
Float _startedAt
Bool _processing = False
Book _lastBook
Int _lastCategory = 0
Float _lastDelta = 0.0
Float _lastSample = -999999.0
Bool _jsonLoading = False
String _jsonBank = ""
Int _jsonFiles = 0
Int _jsonBooks = 0
Int _jsonErrors = 0
Int _jsonConflicts = 0

Event OnInit()
    Initialize()
EndEvent

Int Function GetAPIVersion()
    Return 1
EndFunction

Function Initialize()
    CancelSession()
    ; No latent calls in the processing transaction; load starts a new session.
    _processing = False
    _jsonLoading = False
    If !Config || !Backend
        Debug.Trace("[EroBooksNG] Missing Config/Backend CK properties.")
        Return
    EndIf
    Backend.Initialize()
    Config.EnsureDefaults()
    ReloadBookPacks()
    PO3_Events_Form.RegisterForBookRead(Self)
    RegisterForMenu("Book Menu")
    RegisterForMenu("Sleep/Wait Menu")
    RegisterForModEvent("sla_UpdateComplete", "OnSloUpdate")
    SyncGlobals()
    UnregisterForUpdate()
    RegisterForSingleUpdate(5.0)
    SendModEvent("EBF_Ready", "0.2.1", 1.0)
EndFunction

Event OnUpdate()
    ; Decay continues even when new reading bonuses are disabled.
    If !_processing
        SyncGlobals()
    EndIf
    RegisterForSingleUpdate(5.0)
EndEvent

Event OnSloUpdate(String eventName, String strArg, Float actorCount, Form sender)
    ; actorCount is a scan count, NOT a form ID or arousal value.
    SyncGlobals()
EndEvent

Event OnBookRead(Book akBook)
    If _jsonLoading || !Config || !Config.Enabled || !akBook
        Return
    EndIf
    ; Fail closed on late events: never guess from crosshair or inventory.
    If !UI.IsMenuOpen("Book Menu")
        TraceMessage("Dropped late book event: menu already closed.")
        Return
    EndIf
    If _sessionBook == akBook
        Return
    EndIf
    CancelSession()
    Int category = GetBookCategory(akBook)
    If category == 0 || !Config.IsCategoryEnabled(category)
        Return
    EndIf
    _sessionBook = akBook
    _startedAt = Utility.GetCurrentRealTime()
    Int handle = ModEvent.Create("EBF_ReadingStarted")
    If handle
        ModEvent.PushForm(handle, akBook)
        ModEvent.PushInt(handle, category)
        ModEvent.Send(handle)
    EndIf
EndEvent

Event OnMenuClose(String menuName)
    If menuName == "Sleep/Wait Menu"
        If !_processing
            SyncGlobals()
        EndIf
        Return
    EndIf
    If menuName != "Book Menu" || !_sessionBook
        Return
    EndIf
    Book finishedSession = _sessionBook
    Float seconds = Utility.GetCurrentRealTime() - _startedAt
    CancelSession()
    Int result = ProcessReading(finishedSession, seconds)
    TraceMessage("Reading result=" + result + ", seconds=" + seconds)
EndEvent

Function CancelSession()
    _sessionBook = None
    _startedAt = 0.0
EndFunction

Int Function GetBookCategory(Book akBook)
    If !akBook
        Return 0
    EndIf
    Int explicitCategory = StorageUtil.GetIntValue(akBook, "EBF.v1.Category", 0)
    If explicitCategory >= 1 && explicitCategory <= 4
        Return explicitCategory
    EndIf
    Int jsonCategory = GetJsonCategory(akBook, _jsonBank)
    If jsonCategory > 0
        Return jsonCategory
    EndIf
    ; Higher classification wins on accidental multi-list membership.
    If DarkBooks && DarkBooks.HasForm(akBook)
        Return 4
    ElseIf ExplicitBooks && ExplicitBooks.HasForm(akBook)
        Return 3
    ElseIf EroticBooks && EroticBooks.HasForm(akBook)
        Return 2
    ElseIf RomanceBooks && RomanceBooks.HasForm(akBook)
        Return 1
    EndIf
    Return 0
EndFunction

Bool Function RegisterBook(Book akBook, Int category)
    If !akBook || category < 1 || category > 4
        Return False
    EndIf
    StorageUtil.SetIntValue(akBook, "EBF.v1.Category", category)
    StorageUtil.FormListAdd(Self, "EBF.v1.Registered", akBook, False)
    Return True
EndFunction

Function UnregisterBook(Book akBook)
    If akBook
        StorageUtil.UnsetIntValue(akBook, "EBF.v1.Category")
        StorageUtil.FormListRemove(Self, "EBF.v1.Registered", akBook, True)
    EndIf
    ; This removes only the API override. JSON/CK classification may remain.
EndFunction

; JSON owns separate quest-scoped lists. It never writes EBF.v1.Category/history.
; Stage a complete scan in the inactive bank, then publish it with one assignment.
Bool Function ReloadBookPacks()
    If _jsonLoading || _processing
        Return False
    EndIf
    _jsonLoading = True
    CancelSession()
    String bank = "EBF.json.a."
    If _jsonBank == bank
        bank = "EBF.json.b."
    EndIf
    Int category = 1
    While category <= 4
        StorageUtil.FormListClear(Self, bank + category)
        category += 1
    EndWhile
    _jsonFiles = 0
    _jsonBooks = 0
    _jsonErrors = 0
    _jsonConflicts = 0
    String folder = "EroBooks/Packs/"
    String[] files = JsonUtil.JsonInFolder(folder)
    Int i = 0
    While files && i < files.Length
        LoadBookPack(folder + files[i], bank)
        i += 1
    EndWhile
    _jsonBank = bank
    _jsonLoading = False
    Debug.Trace("[EroBooksNG JSON] Loaded files=" + _jsonFiles + ", books=" + _jsonBooks + ", errors=" + _jsonErrors + ", conflicts=" + _jsonConflicts)
    Return True
EndFunction

Int Function GetJsonCategory(Book akBook, String bank)
    If !akBook || bank == ""
        Return 0
    EndIf
    Int category = 4
    While category > 0
        If StorageUtil.FormListHas(Self, bank + category, akBook)
            Return category
        EndIf
        category -= 1
    EndWhile
    Return 0
EndFunction

Int Function JsonCategoryNumber(String categoryName)
    If categoryName == "romance"
        Return 1
    ElseIf categoryName == "erotic"
        Return 2
    ElseIf categoryName == "explicit"
        Return 3
    ElseIf categoryName == "dark"
        Return 4
    EndIf
    Return 0
EndFunction

Function JsonProblem(String detail)
    _jsonErrors += 1
    Debug.Trace("[EroBooksNG JSON] " + detail, 1)
EndFunction

Function LoadBookPack(String fileName, String bank)
    ; Drop JsonUtil's cache first: Load alone can reuse an already-loaded file.
    ; Never save manifests, even when unloading after an error.
    JsonUtil.Unload(fileName, False)
    If !JsonUtil.Load(fileName) || !JsonUtil.IsGood(fileName)
        JsonProblem(fileName + ": cannot parse/read JSON. " + JsonUtil.GetErrors(fileName))
        JsonUtil.Unload(fileName, False)
        Return
    EndIf
    ; JsonUtil requires an object root. Numeric member "0" contains the rows.
    ; Never round-trip alphabetic keys through the BSFixedString pool.
    If !JsonUtil.IsPathObject(fileName, ".") || !JsonUtil.IsPathArray(fileName, ".0") || JsonUtil.PathCount(fileName, ".") != 1
        JsonProblem(fileName + ": expected one numeric key 0 containing an array of category|Plugin.esp|0xID strings. Convert old 0.2.0 manifests.")
        JsonUtil.Unload(fileName, False)
        Return
    EndIf
    _jsonFiles += 1
    Int count = JsonUtil.PathCount(fileName, ".0")
    Int i = 0
    While i < count
        String entryPath = ".0[" + i + "]"
        String entry = JsonUtil.GetPathStringValue(fileName, entryPath, "")
        Int categoryEnd = StringUtil.Find(entry, "|")
        Int category = 0
        Book item = None
        If categoryEnd > 0
            category = JsonCategoryNumber(StringUtil.Substring(entry, 0, categoryEnd))
            If category > 0
                item = ResolveJsonBook(StringUtil.Substring(entry, categoryEnd + 1))
            EndIf
        EndIf
        If !item || category == 0
            JsonProblem(fileName + " " + entryPath + ": invalid category/reference, missing plugin or non-BOOK: " + entry)
        Else
            Int previous = GetJsonCategory(item, bank)
            If previous == 0
                _jsonBooks += 1
                StorageUtil.FormListAdd(Self, bank + category, item, False)
            ElseIf previous != category
                _jsonConflicts += 1
                Debug.Trace("[EroBooksNG JSON] " + fileName + " " + entryPath + ": category conflict; highest category wins.", 1)
                If category > previous
                    StorageUtil.FormListRemove(Self, bank + previous, item, True)
                    StorageUtil.FormListAdd(Self, bank + category, item, False)
                EndIf
            EndIf
        EndIf
        i += 1
    EndWhile
    JsonUtil.Unload(fileName, False)
EndFunction

Book Function ResolveJsonBook(String entry)
    Int separator = StringUtil.Find(entry, "|")
    If separator < 1 || StringUtil.Find(entry, "|", separator + 1) >= 0
        Return None
    EndIf
    String pluginName = StringUtil.Substring(entry, 0, separator)
    Int nameLength = StringUtil.GetLength(pluginName)
    If nameLength < 5 || StringUtil.Find(pluginName, "/") >= 0 || StringUtil.Find(pluginName, "\\") >= 0
        Return None
    EndIf
    String extension = StringUtil.Substring(pluginName, nameLength - 4)
    If extension != ".esp" && extension != ".esm" && extension != ".esl"
        Return None
    EndIf
    String hexID = StringUtil.Substring(entry, separator + 1)
    Int localID = ParseLocalFormID(hexID)
    If localID <= 0 || !Game.IsPluginInstalled(pluginName)
        Return None
    EndIf
    ; Light plugins use only 12 local bits, even when named .esp/.esm.
    Int lightIndex = Game.GetLightModByName(pluginName)
    If lightIndex >= 0 && lightIndex < 4096 && localID > 4095
        Return None
    EndIf
    Return Game.GetFormFromFile(localID, pluginName) As Book
EndFunction

Int Function ParseLocalFormID(String hexID)
    Int hexLength = StringUtil.GetLength(hexID)
    If hexLength < 3 || hexLength > 10 || StringUtil.Substring(hexID, 0, 2) != "0x"
        Return -1
    EndIf
    Int result = 0
    Int i = 2
    While i < hexLength
        Int digit = StringUtil.AsOrd(StringUtil.GetNthChar(hexID, i))
        If digit >= 48 && digit <= 57
            digit -= 48
        ElseIf digit >= 65 && digit <= 70
            digit -= 55
        ElseIf digit >= 97 && digit <= 102
            digit -= 87
        Else
            Return -1
        EndIf
        result = result * 16 + digit
        If result > 16777215
            Return -1
        EndIf
        i += 1
    EndWhile
    If result == 0
        Return -1
    EndIf
    Return result
EndFunction

Int Function GetJsonPackCount()
    Return _jsonFiles
EndFunction

Int Function GetJsonBookCount()
    Return _jsonBooks
EndFunction

Int Function GetJsonErrorCount()
    Return _jsonErrors
EndFunction

Int Function GetJsonConflictCount()
    Return _jsonConflicts
EndFunction

Bool Function IsLoadingBookPacks()
    Return _jsonLoading
EndFunction

Int Function GetBookReadCount(Book akBook)
    If !akBook
        Return 0
    EndIf
    Return StorageUtil.GetIntValue(akBook, "EBF.v1.TotalReads", 0)
EndFunction

Int Function GetBookFamiliarity(Book akBook)
    If !akBook || !Config || GetBookReadCount(akBook) == 0
        Return 0
    EndIf
    Float age = (Utility.GetCurrentGameTime() - StorageUtil.GetFloatValue(akBook, "EBF.v1.LastDay", -1.0)) * 24.0
    If age < 0.0 || age >= Config.GetRecoveryHours()
        Return 0
    EndIf
    Return StorageUtil.GetIntValue(akBook, "EBF.v1.RecentReads", 0)
EndFunction

; 1 accepted; negative codes documented in docs/API.md. No waits in this transaction.
Int Function ProcessReading(Book akBook, Float seconds)
    If _processing || _jsonLoading
        Return -6
    EndIf
    If !Config || !Backend || !Config.Enabled
        Return Reject(akBook, -2)
    EndIf
    Int category = GetBookCategory(akBook)
    If category == 0
        Return Reject(akBook, -1)
    EndIf
    If !Config.IsCategoryEnabled(category)
        Return Reject(akBook, -2)
    EndIf
    If seconds < Config.GetMinimumSeconds()
        Return Reject(akBook, -3)
    EndIf
    If !Backend.IsReady()
        Return Reject(akBook, -5)
    EndIf
    If _processing || _jsonLoading
        Return -6
    EndIf
    _processing = True
    Float now = Utility.GetCurrentGameTime()
    Int totalReads = GetBookReadCount(akBook)
    Float age = (now - StorageUtil.GetFloatValue(akBook, "EBF.v1.LastDay", -1.0)) * 24.0
    If totalReads > 0 && age >= 0.0 && age < Config.GetCooldownHours()
        _processing = False
        Return Reject(akBook, -4)
    EndIf
    Int recent = GetBookFamiliarity(akBook)
    Float repeatFactor = 0.0
    If recent == 0
        repeatFactor = 1.0
    ElseIf recent == 1
        repeatFactor = 0.6
    ElseIf recent == 2
        repeatFactor = 0.25
    EndIf
    Float durationFactor = seconds / Config.GetFullEffectSeconds()
    If durationFactor > 1.0
        durationFactor = 1.0
    EndIf
    Float amount = Config.GetStrength(category) * repeatFactor * durationFactor
    Int preference = Config.GetPreference(category)
    If preference == 0
        amount = -amount
    ElseIf preference == 1
        amount = 0.0
    EndIf
    Float delta = Backend.ApplyReading(category, amount, Config.GetHalfLife(category), Config.PositiveCap, Config.NegativeCap)
    If delta < -100.0 || delta > 100.0
        _processing = False
        Return Reject(akBook, -6)
    EndIf
    ; Accepted neutral/capped/familiar reads count too. Rejections never consume history.
    StorageUtil.FormListAdd(Self, "EBF.v1.History", akBook, False)
    StorageUtil.SetIntValue(akBook, "EBF.v1.TotalReads", totalReads + 1)
    If recent < 4
        recent += 1
    EndIf
    StorageUtil.SetIntValue(akBook, "EBF.v1.RecentReads", recent)
    StorageUtil.SetFloatValue(akBook, "EBF.v1.LastDay", now)
    _lastBook = akBook
    _lastCategory = category
    _lastDelta = delta
    ; Keep the lock through notification dispatch and readback.
    SyncGlobals()
    EmitRead("EBF_BookRead", akBook, category, seconds, delta, totalReads == 0, recent)
    If totalReads == 0
        EmitRead("EBF_FirstRead", akBook, category, seconds, delta, True, recent)
    EndIf
    If Config.Notifications
        Debug.Notification("EroBooks: " + akBook.GetName() + " | effect " + delta)
    EndIf
    _processing = False
    Return 1
EndFunction

Int Function Reject(Book akBook, Int reason)
    Int handle = ModEvent.Create("EBF_ReadingRejected")
    If handle
        ModEvent.PushForm(handle, akBook)
        ModEvent.PushInt(handle, reason)
        ModEvent.Send(handle)
    EndIf
    Return reason
EndFunction

Function EmitRead(String eventName, Book akBook, Int category, Float seconds, Float delta, Bool firstRead, Int recentCount)
    Int handle = ModEvent.Create(eventName)
    If handle
        ModEvent.PushForm(handle, akBook)
        ModEvent.PushInt(handle, category)
        ModEvent.PushFloat(handle, seconds)
        ModEvent.PushFloat(handle, delta)
        ModEvent.PushBool(handle, firstRead)
        ModEvent.PushInt(handle, recentCount)
        ModEvent.Send(handle)
    EndIf
EndFunction

Function SyncGlobals()
    If !Backend || !Backend.IsReady()
        Return
    EndIf
    Float total = Backend.GetTotalArousal()
    If TotalArousalGlobal
        TotalArousalGlobal.SetValue(total)
    EndIf
    If ReadingEffectGlobal
        ReadingEffectGlobal.SetValue(Backend.GetReadingEffect())
    EndIf
    If total != _lastSample
        _lastSample = total
        SendModEvent("EBF_ArousalSampled", "", total)
    EndIf
EndFunction

Book Function GetLastBook()
    Return _lastBook
EndFunction

Int Function GetLastCategory()
    Return _lastCategory
EndFunction

Float Function GetLastAppliedDelta()
    Return _lastDelta
EndFunction

Float Function GetReadingStimulation()
    If !Backend
        Return 0.0
    EndIf
    Return Backend.GetReadingEffect()
EndFunction

Function SetEnabled(Bool value)
    If Config
        Config.Enabled = value
    EndIf
    CancelSession()
    ; Existing effects decay naturally when disabled. Clear explicitly if desired.
EndFunction

Function ClearEffects()
    If _processing || !Backend
        Return
    EndIf
    _processing = True
    Backend.ClearReadingEffects()
    SyncGlobals()
    _processing = False
EndFunction

Function ResetHistory()
    If _processing
        Return
    EndIf
    _processing = True
    CancelSession()
    Int i = StorageUtil.FormListCount(Self, "EBF.v1.History")
    While i > 0
        i -= 1
        Form item = StorageUtil.FormListGet(Self, "EBF.v1.History", i)
        If item
            StorageUtil.UnsetIntValue(item, "EBF.v1.TotalReads")
            StorageUtil.UnsetIntValue(item, "EBF.v1.RecentReads")
            StorageUtil.UnsetFloatValue(item, "EBF.v1.LastDay")
        EndIf
    EndWhile
    StorageUtil.FormListClear(Self, "EBF.v1.History")
    _lastBook = None
    _lastCategory = 0
    _lastDelta = 0.0
    _processing = False
EndFunction

Function TraceMessage(String asLogText)
    If Config && Config.DebugLogging
        Debug.Trace("[EroBooksNG] " + asLogText)
    EndIf
EndFunction
