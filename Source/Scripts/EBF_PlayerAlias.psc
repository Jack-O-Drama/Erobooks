Scriptname EBF_PlayerAlias extends ReferenceAlias
EBF_Core Property Core Auto

Event OnPlayerLoadGame()
    If Core
        Core.Initialize()
    EndIf
EndEvent
