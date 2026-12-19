Scriptname RotMSN_PlayerAlias extends ReferenceAlias
; Rulers of the Mind - SkyrimNet bridge: the player alias of RotMSN_Quest (Phase 14 E2, D185).
;
; QUST 0x800 RotMSN_Quest, alias 0 "Player", forced ref 0x14. It is the single re-arm point:
; registrations with SkyrimNet and the ModEvent registration do not survive a load, so OnInit
; (new game) and OnPlayerLoadGame (every load) redo them. It also calls OnGameReload on the old
; bridge menu quest (QUST 0x801), which since D206 only takes that menu off the SkyUI list.

Event OnInit()
    Boot("oninit")
EndEvent

Event OnPlayerLoadGame()
    Boot("load")
    RotMSN_MCM menu = Game.GetFormFromFile(0x00000801, RotMSN_Main.PluginFile()) as RotMSN_MCM
    if menu
        menu.OnGameReload()
    else
        Debug.Trace("RotMSN_MCM: version check skipped reason=no_menu_quest")
    endif
EndEvent

Function Boot(string asWhen)
    ; RotM_API.psc:24-27: register on a form of your own, again after every load, with exactly
    ; the four parameters of the handler below.
    RegisterForModEvent("RotM_TalkTrigger", "OnRotMTalkTrigger")
    ; D206: the switch lives in Rulers of the Mind; its menu sends this with the new value.
    RegisterForModEvent("RotM_BridgeSwitch", "OnRotMBridgeSwitch")
    RotMSN_Main m = GetOwningQuest() as RotMSN_Main
    Debug.Trace("RotMSN: boot when=" + asWhen + " player=" + GetReference() + " main=" + m)
    if m
        m.Setup(asWhen)
    endif
EndFunction

Event OnRotMTalkTrigger(Form akFollower, string asTrigger, string asTrait, string asPool)
    RotMSN_Main m = GetOwningQuest() as RotMSN_Main
    if m
        m.OnTalk(akFollower as Actor, asTrigger, asTrait, asPool)
    endif
EndEvent

Event OnRotMBridgeSwitch(bool abOn)
    RotMSN_Main m = GetOwningQuest() as RotMSN_Main
    if m
        m.OnSwitch(abOn)
    endif
EndEvent
