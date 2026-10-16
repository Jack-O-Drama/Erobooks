Scriptname EBF_SLOBridge extends Quest
; 0.1.1: own the clock/decay; publish FLAT, named contributions to SLO.
Float[] _levels
Float[] _halfLives
Float[] _publishedLevels
Float _sampleDay
Int _decaySchema = 0
Bool _busy = False

Bool Function IsReady()
    Return SloangNative.GetVersion() >= 30300005
EndFunction

String Function EffectID(Int category, Bool negative = False)
    String suffix = "Positive"
    If negative
        suffix = "Negative"
    EndIf
    Return "EroBooksNG_v1_C" + category + "_" + suffix
EndFunction

Function Initialize()
    _busy = False
    ; Republish after load even if the separate SLO co-save was reset.
    ResetPublishedCache()
    Refresh()
EndFunction

Function ResetPublishedCache()
    ; Allocate a typed array instead of casting None to Float[].
    ; -1 forces republishing all eight channels without changing live levels.
    _publishedLevels = New Float[8]
    Int pending = 0
    While pending < 8
        _publishedLevels[pending] = -1.0
        pending += 1
    EndWhile
EndFunction

Function EnsureState()
    If _decaySchema != 2 || !_levels || !_halfLives
        _levels = New Float[8]
        _halfLives = New Float[8]
        Int i = 0
        While i < 8
            _halfLives[i] = 3.0
            i += 1
        EndWhile
        _sampleDay = Utility.GetCurrentGameTime()
        ; Never import potentially enormous legacy timed effects.
        ; PublishLocked clears exactly the eight EroBooks keys.
        _decaySchema = 2
        Debug.Trace("[EroBooksNG] Decay schema 2 initialized; replacing legacy EroBooks effects.")
    EndIf
    If !_publishedLevels
        ResetPublishedCache()
    EndIf
EndFunction

Float Function DecayedLevel(Float currentLevel, Float elapsedHours, Float halfLifeHours)
    ; Magnitudes are unsigned; positive/negative channels remain separate.
    Float magnitude = Clamp(currentLevel, 0.0, 100.0)
    Float halfLife = Clamp(halfLifeHours, 0.1, 168.0)
    ; A backwards clock must NEVER turn decay into exponential growth.
    If !(elapsedHours > 0.0)
        Return magnitude
    EndIf
    If elapsedHours >= halfLife * 64.0
        Return 0.0
    EndIf
    Float result = magnitude * Math.Pow(0.5, elapsedHours / halfLife)
    If result < 0.001
        Return 0.0
    EndIf
    Return Clamp(result, 0.0, magnitude)
EndFunction

Function AdvanceLocked()
    EnsureState()
    Float now = Utility.GetCurrentGameTime()
    Float elapsedHours = (now - _sampleDay) * 24.0
    Int i = 0
    While i < 8
        _levels[i] = DecayedLevel(_levels[i], elapsedHours, _halfLives[i])
        i += 1
    EndWhile
    ; Rebase after a backwards jump, preserving rather than amplifying values.
    _sampleDay = now
EndFunction

Function PublishLocked()
    Actor playerRef = Game.GetPlayer()
    Int i = 0
    While i < 8
        Bool negative = i >= 4
        Int category = i + 1
        Float signValue = 1.0
        If negative
            category = i - 3
            signValue = -1.0
        EndIf
        String id = EffectID(category, negative)
        If _publishedLevels[i] != _levels[i]
            If _levels[i] > 0.0
                ; Replaces the value AND removes the SLO native timer.
                SloangNative.AddFlatEffect(playerRef, id, _levels[i] * signValue)
            Else
                ; SLO ignores SetDynamicEffect(..., 0); removal must be explicit.
                SloangNative.ClearDynamicEffect(playerRef, id)
            EndIf
            _publishedLevels[i] = _levels[i]
        EndIf
        i += 1
    EndWhile
EndFunction

Function Refresh()
    If _busy || !IsReady()
        Return
    EndIf
    _busy = True
    AdvanceLocked()
    PublishLocked()
    _busy = False
EndFunction

Float Function GetTotalArousal()
    If !IsReady()
        Return 0.0
    EndIf
    Refresh()
    Return SloangNative.GetArousal(Game.GetPlayer())
EndFunction

Float Function GetReadingEffect()
    If !IsReady()
        Return 0.0
    EndIf
    Refresh()
    Float total = 0.0
    Int category = 1
    While category <= 4
        total += SloangNative.GetDynamicEffectValue(Game.GetPlayer(), EffectID(category))
        total += SloangNative.GetDynamicEffectValue(Game.GetPlayer(), EffectID(category, True))
        category += 1
    EndWhile
    Return total
EndFunction

Float Function ApplyReading(Int category, Float amount, Float halfLifeHours, Float positiveCap, Float negativeCap)
    If _busy
        ; Internal sentinel: Core rejects without consuming book history.
        Return -1000.0
    EndIf
    If category < 1 || category > 4 || amount == 0.0 || !IsReady()
        Return 0.0
    EndIf
    _busy = True
    AdvanceLocked()
    Bool negative = amount < 0.0
    Float signValue = 1.0
    Float cap = Clamp(positiveCap, 0.0, 100.0)
    Int first = 0
    If negative
        signValue = -1.0
        cap = Clamp(negativeCap, 0.0, 100.0)
        first = 4
    EndIf
    Float occupied = 0.0
    Int i = first
    While i < first + 4
        occupied += _levels[i]
        i += 1
    EndWhile
    Float addition = Clamp(amount * signValue, 0.0, Clamp(cap - occupied, 0.0, cap))
    If addition > 0.0
        Int index = first + category - 1
        _levels[index] = _levels[index] + addition
        _halfLives[index] = Clamp(halfLifeHours, 0.1, 168.0)
    EndIf
    ; No baseline is taken from an already-invalid native timed value.
    PublishLocked()
    _busy = False
    Return addition * signValue
EndFunction

Function ClearReadingEffects()
    If _busy || !IsReady()
        Return
    EndIf
    _busy = True
    EnsureState()
    Int i = 0
    While i < 8
        _levels[i] = 0.0
        _publishedLevels[i] = -1.0
        i += 1
    EndWhile
    _sampleDay = Utility.GetCurrentGameTime()
    PublishLocked()
    _busy = False
EndFunction

Float Function Clamp(Float value, Float low, Float high)
    ; Inverted comparison also rejects NaN instead of propagating it.
    If !(value >= low)
        Return low
    ElseIf value > high
        Return high
    EndIf
    Return value
EndFunction
