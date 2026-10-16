Scriptname EBF_MCM extends SKI_ConfigBase
EBF_Core Property Core Auto
Bool Property Enabled = True Auto
Bool Property Notifications = False Auto
Bool Property DebugLogging = False Auto
Float Property MinimumSeconds = 8.0 Auto
Float Property FullEffectSeconds = 30.0 Auto
Float Property CooldownHours = 2.0 Auto
Float Property RecoveryHours = 72.0 Auto
Float Property PositiveCap = 60.0 Auto
Float Property NegativeCap = 40.0 Auto
Float[] _strength
Float[] _halfLife
Int[] _preference
Bool[] _categoryEnabled
String[] _names
Int[] _strengthOID
Int[] _halfOID
Int[] _prefOID
Int[] _enabledOID
Int _masterOID
Int _notificationOID
Int _debugOID
Int _minimumOID
Int _fullOID
Int _cooldownOID
Int _recoveryOID
Int _positiveOID
Int _negativeOID
Int _clearOID
Int _historyOID
Int _reloadPacksOID

Int Function GetVersion()
    Return 4
EndFunction

Function EnsureDefaults()
    If !_strength
        _strength = New Float[4]
        _strength[0] = 6.0
        _strength[1] = 18.0
        _strength[2] = 30.0
        _strength[3] = 25.0
    EndIf
    If !_halfLife
        _halfLife = New Float[4]
        _halfLife[0] = 8.0
        _halfLife[1] = 3.0
        _halfLife[2] = 2.0
        _halfLife[3] = 3.0
    EndIf
    If !_preference
        _preference = New Int[4]
        _preference[0] = 2
        _preference[1] = 2
        _preference[2] = 2
        _preference[3] = 2
    EndIf
    If !_categoryEnabled
        _categoryEnabled = New Bool[4]
        _categoryEnabled[0] = True
        _categoryEnabled[1] = True
        _categoryEnabled[2] = True
        _categoryEnabled[3] = True
    EndIf
    If !_names
        _names = New String[4]
        _names[0] = "Romance"
        _names[1] = "Erotico"
        _names[2] = "Explicito"
        _names[3] = "BDSM / Dark Fantasy"
    EndIf
EndFunction

Event OnConfigInit()
    ModName = "EroBooks Framework"
    SetupPages()
    EnsureDefaults()
EndEvent

Function SetupPages()
    Pages = New String[1]
    Pages[0] = "Configuracoes"
EndFunction

Event OnConfigOpen()
    ; Refresh page names in existing saves without resetting any settings.
    SetupPages()
EndEvent

Float Function Clamp(Float value, Float low, Float high)
    If value < low
        Return low
    ElseIf value > high
        Return high
    EndIf
    Return value
EndFunction

Float Function GetMinimumSeconds()
    Return Clamp(MinimumSeconds, 1.0, 120.0)
EndFunction

Float Function GetFullEffectSeconds()
    Return Clamp(FullEffectSeconds, GetMinimumSeconds(), 300.0)
EndFunction

Float Function GetCooldownHours()
    Return Clamp(CooldownHours, 0.0, 168.0)
EndFunction

Float Function GetRecoveryHours()
    Return Clamp(RecoveryHours, GetCooldownHours() + 1.0, 720.0)
EndFunction

Float Function GetStrength(Int category)
    EnsureDefaults()
    If category < 1 || category > 4
        Return 0.0
    EndIf
    Return Clamp(_strength[category - 1], 0.0, 100.0)
EndFunction

Float Function GetHalfLife(Int category)
    EnsureDefaults()
    If category < 1 || category > 4
        Return 3.0
    EndIf
    Return Clamp(_halfLife[category - 1], 0.1, 168.0)
EndFunction

Int Function GetPreference(Int category)
    EnsureDefaults()
    If category < 1 || category > 4
        Return 1
    EndIf
    Return _preference[category - 1]
EndFunction

Bool Function IsCategoryEnabled(Int category)
    EnsureDefaults()
    If category < 1 || category > 4
        Return False
    EndIf
    Return _categoryEnabled[category - 1]
EndFunction

String[] Function PreferenceNames()
    String[] names = New String[3]
    names[0] = "Repulsa"
    names[1] = "Neutro"
    names[2] = "Gosta"
    Return names
EndFunction

Event OnPageReset(String page)
    EnsureDefaults()
    If page == ""
        SetTitleText("EroBooks Framework")
        ; SkyUI option area center: (376, 223). DDS canvas: 1024 x 512.
        ; Transparent margins keep the visible artwork inside the panel.
        LoadCustomContent("EroBooks/EBF_MCM_Logo.dds", -136.0, -33.0)
        SetInfoText("Selecione Configuracoes no menu ao lado para ajustar o framework.")
        Return
    EndIf
    UnloadCustomContent()
    SetInfoText("")
    _strengthOID = New Int[4]
    _halfOID = New Int[4]
    _prefOID = New Int[4]
    _enabledOID = New Int[4]
    SetCursorFillMode(TOP_TO_BOTTOM)
    AddHeaderOption("Leitura e familiaridade")
    _masterOID = AddToggleOption("Ativar framework", Enabled)
    _notificationOID = AddToggleOption("Notificacoes", Notifications)
    _debugOID = AddToggleOption("Log de diagnostico", DebugLogging)
    _minimumOID = AddSliderOption("Tempo minimo", GetMinimumSeconds(), "{0} s reais")
    _fullOID = AddSliderOption("Tempo para efeito completo", GetFullEffectSeconds(), "{0} s reais")
    _cooldownOID = AddSliderOption("Recarga por livro", GetCooldownHours(), "{1} h de jogo")
    _recoveryOID = AddSliderOption("Recuperar novidade apos", GetRecoveryHours(), "{0} h de jogo")
    _positiveOID = AddSliderOption("Limite positivo dos livros", PositiveCap, "{0}")
    _negativeOID = AddSliderOption("Limite negativo dos livros", NegativeCap, "{0}")
    AddEmptyOption()
    AddHeaderOption("Diagnostico")
    String status = "Propriedades ausentes"
    If Core && Core.Backend
        status = "SLO indisponivel / antigo"
        If Core.Backend.IsReady()
            status = "SLO conectado"
        EndIf
        AddSliderOption("Arousal total (amostra)", Core.Backend.GetTotalArousal(), "{1}", OPTION_FLAG_DISABLED)
        AddSliderOption("Efeito dos livros (amostra)", Core.GetReadingStimulation(), "{1}", OPTION_FLAG_DISABLED)
    EndIf
    AddTextOption("Backend", status, OPTION_FLAG_DISABLED)
    _clearOID = AddTextOption("Limpar efeitos dos livros", "Executar")
    _historyOID = AddTextOption("Zerar historico de leitura", "Executar")
    AddEmptyOption()
    AddHeaderOption("Pacotes JSON")
    If Core
        AddTextOption("Arquivos validos", Core.GetJsonPackCount() As String, OPTION_FLAG_DISABLED)
        AddTextOption("Livros cadastrados via JSON", Core.GetJsonBookCount() As String, OPTION_FLAG_DISABLED)
        AddTextOption("Erros / entradas ignoradas", Core.GetJsonErrorCount() As String, OPTION_FLAG_DISABLED)
        AddTextOption("Conflitos de categoria", Core.GetJsonConflictCount() As String, OPTION_FLAG_DISABLED)
    EndIf
    _reloadPacksOID = AddTextOption("Recarregar pacotes JSON", "Executar")
    SetCursorPosition(1)
    String[] preferences = PreferenceNames()
    Int i = 0
    While i < 4
        AddHeaderOption(_names[i])
        _enabledOID[i] = AddToggleOption("Aplicar mecanica", _categoryEnabled[i])
        _strengthOID[i] = AddSliderOption("Intensidade", _strength[i], "{0}")
        _halfOID[i] = AddSliderOption("Meia-vida do efeito", _halfLife[i], "{1} h de jogo")
        _prefOID[i] = AddMenuOption("Preferencia", preferences[_preference[i]])
        i += 1
    EndWhile
EndEvent

Event OnOptionSelect(Int option)
    If option == _masterOID
        If Core
            Core.SetEnabled(!Enabled)
        Else
            Enabled = !Enabled
        EndIf
        SetToggleOptionValue(option, Enabled)
    ElseIf option == _notificationOID
        Notifications = !Notifications
        SetToggleOptionValue(option, Notifications)
    ElseIf option == _debugOID
        DebugLogging = !DebugLogging
        SetToggleOptionValue(option, DebugLogging)
    ElseIf option == _reloadPacksOID && Core
        SetTextOptionValue(option, "Carregando...")
        If !Core.ReloadBookPacks()
            ShowMessage("Framework ocupado. Tente novamente apos terminar a leitura ou recarga.", False)
        EndIf
        ForcePageReset()
    ElseIf option == _clearOID && Core
        If ShowMessage("Limpar somente os efeitos do EroBooks?", True)
            Core.ClearEffects()
            ForcePageReset()
        EndIf
    ElseIf option == _historyOID && Core
        If ShowMessage("Zerar familiaridade e contagem? Isso permite novos bonus de primeira leitura.", True)
            Core.ResetHistory()
            ForcePageReset()
        EndIf
    Else
        Int i = 0
        While i < 4
            If option == _enabledOID[i]
                _categoryEnabled[i] = !_categoryEnabled[i]
                If Core
                    Core.CancelSession()
                EndIf
                SetToggleOptionValue(option, _categoryEnabled[i])
                Return
            EndIf
            i += 1
        EndWhile
    EndIf
EndEvent

Function OpenSlider(Float currentValue, Float defaultValue, Float low, Float high, Float intervalValue)
    SetSliderDialogStartValue(currentValue)
    SetSliderDialogDefaultValue(defaultValue)
    SetSliderDialogRange(low, high)
    SetSliderDialogInterval(intervalValue)
EndFunction

Event OnOptionSliderOpen(Int option)
    If option == _minimumOID
        OpenSlider(GetMinimumSeconds(), 8.0, 1.0, 120.0, 1.0)
    ElseIf option == _fullOID
        OpenSlider(GetFullEffectSeconds(), 30.0, GetMinimumSeconds(), 300.0, 1.0)
    ElseIf option == _cooldownOID
        OpenSlider(GetCooldownHours(), 2.0, 0.0, 168.0, 0.5)
    ElseIf option == _recoveryOID
        OpenSlider(GetRecoveryHours(), 72.0, GetCooldownHours() + 1.0, 720.0, 1.0)
    ElseIf option == _positiveOID
        OpenSlider(PositiveCap, 60.0, 0.0, 100.0, 1.0)
    ElseIf option == _negativeOID
        OpenSlider(NegativeCap, 40.0, 0.0, 100.0, 1.0)
    Else
        Int i = 0
        While i < 4
            If option == _strengthOID[i]
                OpenSlider(_strength[i], _strength[i], 0.0, 100.0, 1.0)
                Return
            ElseIf option == _halfOID[i]
                OpenSlider(_halfLife[i], _halfLife[i], 0.1, 168.0, 0.1)
                Return
            EndIf
            i += 1
        EndWhile
    EndIf
EndEvent

Event OnOptionSliderAccept(Int option, Float value)
    If option == _minimumOID
        MinimumSeconds = value
    ElseIf option == _fullOID
        FullEffectSeconds = value
    ElseIf option == _cooldownOID
        CooldownHours = value
    ElseIf option == _recoveryOID
        RecoveryHours = value
    ElseIf option == _positiveOID
        PositiveCap = value
    ElseIf option == _negativeOID
        NegativeCap = value
    Else
        Int i = 0
        While i < 4
            If option == _strengthOID[i]
                _strength[i] = value
            ElseIf option == _halfOID[i]
                _halfLife[i] = value
            EndIf
            i += 1
        EndWhile
    EndIf
    ForcePageReset()
EndEvent

Event OnOptionMenuOpen(Int option)
    Int i = 0
    While i < 4
        If option == _prefOID[i]
            SetMenuDialogStartIndex(_preference[i])
            SetMenuDialogDefaultIndex(2)
            SetMenuDialogOptions(PreferenceNames())
            Return
        EndIf
        i += 1
    EndWhile
EndEvent

Event OnOptionMenuAccept(Int option, Int index)
    If index < 0 || index > 2
        Return
    EndIf
    Int i = 0
    While i < 4
        If option == _prefOID[i]
            _preference[i] = index
            ForcePageReset()
            Return
        EndIf
        i += 1
    EndWhile
EndEvent

Event OnOptionHighlight(Int option)
    If option == _reloadPacksOID
        SetInfoText("Rele os JSONs em SKSE/Plugins/StorageUtilData/EroBooks/Packs. Atualiza categorias sem apagar historico nem efeitos. Erros detalhados no log Papyrus.")
    ElseIf option == _minimumOID || option == _fullOID
        SetInfoText("Conta segundos reais com Book Menu aberto. Nao detecta paginas nem comprova conclusao. Fechar cedo nao gera efeito.")
    ElseIf option == _recoveryOID || option == _cooldownOID
        SetInfoText("Por livro: 100%, 60%, 25%, 0%. A novidade volta apos o intervalo sem uma leitura aceita daquele livro.")
    ElseIf option == _positiveOID || option == _negativeOID
        SetInfoText("Limita novas contribuicoes dos livros, somando todas as categorias desse sinal. Reduzir o limite nao corta efeitos existentes; use Limpar efeitos.")
    Else
        SetInfoText("Desativar uma categoria apenas ignora sua mecanica. Livros nao sao removidos. Efeitos ja ativos continuam decaindo.")
    EndIf
EndEvent
