Scriptname RotM_ExitPlayerAlias extends ReferenceAlias Hidden
; Rulers of the Mind - receiver for the PLAYER in the plugin quest (D023) and the single
; re-arm point (C1).
;
; WHERE IT LIVES
; QUST 0x000801 RotM_ExitQuest of RulersOfTheMind.esl (Start Game Enabled):
;   alias 0 "Player"    forced ref 0x14                 -> THIS script
;   alias 1 "Follower"  no fill data, flag Optional     -> RotM_Exit (inert, D024)
; Until C1 alias 1 was required and had no fill data, which is the probable reason alias 0
; never filled in the earlier rounds (quest_running=true, alias_ref=None); the observable is
; `RotM_Exit: aliasfill player=<b> follower=<b>`, printed after every re-arm.
;
; WHAT IT DOES
; OnInit and OnPlayerLoadGame first write the per-save trait seed when it is missing (D165), then
; call RotM_Needs.Rearm, the ONE place that re-evaluates the
; survival state, arms or disarms the meal ability and the sleep registration, and re-arms
; the PO3 death hook (idempotent, so a repeated call never doubles anything). Nothing else
; arms. OnCellAttach no longer re-arms: it ran on every cell change and duplicated the call.
;
; PO3 ActorKilled
; `OnActorKilled` is not an actor event: PO3 Papyrus Extender delivers it to a registered
; ALIAS. Signatures, read from the installed PO3_Events_Alias.psc:
;   l. 17  Function RegisterForActorKilled(Alias akAlias) global native
;   l. 18  Function UnregisterForActorKilled(Alias akAlias) global native
;   l. 20  Event OnActorKilled(Actor akVictim, Actor akKiller)
; Other events, read from the installed ReferenceAlias.psc:
;   l. 405 Event OnPlayerLoadGame()
;   l. 401 Event OnPlayerFastTravelEnd(float afTravelGameTimeHours)
;   l. 360 Event OnLocationChange(Location akOldLoc, Location akNewLoc)
; Eating lives in the MGEF 0x802 script (RotM_MealEffect) and sleep in the quest script
; (RotM_MealBoot): neither depends on this alias (D040, D041).
;
; No polling: no RegisterForUpdate*. Game time is read at the event (RotM_Needs).

Event OnInit()
    ; D165: the per-save trait seed is written first, before anything can derive a trait.
    RotM_Panel.InitSeedAtStart("oninit")
    RotM_Follower.LogTeammateSource("oninit")
    RegisterPanelEvents()
    RotM_Needs.Rearm(Self, "oninit")
    ; D267: a new game in the same session still gives the game setting back.
    RotM_Recover.SyncHealBonus("init")
EndEvent

Event OnPlayerLoadGame()
    ; D209: the exclusion forms are read again after every load (the load order may have changed).
    RotM_Derive.ForgetExclusionForms()
    RotM_Panel.InitSeedAtStart("load")
    RotM_Follower.LogTeammateSource("load")
    RegisterPanelEvents()
    RotM_Panel.ResetWatchOnLoad(Self)
    RotM_Needs.Rearm(Self, "onplayerloadgame")
    ; D259, D260: a conversation or a rest that was saved halfway goes on.
    RotM_Rest.Resume()
    ReloadMenu()
EndEvent

; D168: the SkyUI menu quest (QUST 0x80F, RotM_MCMQuest) has no player alias, and an alias
; added to a quest that already runs in a save came out empty after load (D035). This alias
; does receive OnPlayerLoadGame, so it does what SKI_PlayerLoadGameAlias does for the menu.
Function ReloadMenu()
    RotM_MCM menu = Game.GetFormFromFile(0x0000080F, RotM_Exit.GetPluginFile()) as RotM_MCM
    if menu
        menu.OnGameReload()
    else
        Debug.Trace("RotM_MCM: version check skipped reason=no_menu_quest")
    endif
EndFunction

; ---- panel events (C2 E2, D046) ----
; Registrations are cheap and idempotent, so they are redone at every load. The Lodestone
; bridge delivers the page's callbacks as mod events with the view id in strArg.
Function RegisterPanelEvents()
    RegisterForModEvent(RotM_Panel.GetViewReadyEvent(), "OnPanelViewReady")
    RegisterForModEvent(RotM_Panel.GetReadyEvent(), "OnPanelPageReady")
    RegisterForModEvent(RotM_Panel.GetCloseEvent(), "OnPanelClose")
    RegisterForModEvent(RotM_Panel.GetLogEvent(), "OnPanelPageLog")
    RegisterForModEvent(RotM_Panel.GetDialogueEvent(), "OnOpenForDialogue")
    RegisterForModEvent(RotM_Panel.GetBuildEvent(), "OnBuildForDialogue")
EndFunction

Event OnPanelViewReady(string eventName, string strArg, float numArg, Form sender)
    if strArg == RotM_Panel.GetViewId()
        RotM_Panel.ContinueOpen()
    endif
EndEvent

Event OnPanelPageReady(string eventName, string strArg, float numArg, Form sender)
    RotM_Panel.OnPageReady()
EndEvent

Event OnPanelClose(string eventName, string strArg, float numArg, Form sender)
    RotM_Panel.ClosePanel()
EndEvent

; Fase 11c E4 (D151): registered only from ShowPanel to ClosePanel (RotM_Panel.WatchDialogue).
Event OnMenuOpen(string menuName)
    if menuName == RotM_Panel.GetDialogueMenu()
        RotM_Panel.OnDialogueMenuOpened()
    endif
EndEvent

Event OnPanelPageLog(string eventName, string strArg, float numArg, Form sender)
    Debug.Trace("RotM_Panel: page " + strArg)
    if StringUtil.Find(strArg, "loading timeout") == 0
        RotM_Panel.TraceLoadingStuck(strArg)
    endif
EndEvent

; C3 E0 (D051): the dialogue fragment sends the speaker here. Wait (menu mode, bounded) for
; the Dialogue Menu to close, then open the panel; a second request while one is waiting is
; dropped.
bool openingForDialogue = false
; Receiver signature = exactly what RequestOpenForDialogue pushes (one Form), per ModEvent.psc.

Event OnOpenForDialogue(Form akSpeaker)
    if openingForDialogue
        Debug.Trace("RotM_Panel: OnOpenForDialogue dropped, one already waiting")
        return
    endif
    openingForDialogue = true
    int waited = 0
    while UI.IsMenuOpen("Dialogue Menu") && waited < 50
        Utility.WaitMenuMode(0.2)
        waited += 1
    endwhile
    Debug.Trace("RotM_Panel: OnOpenForDialogue menu closed after waits=" + waited)
    ; Fase 11c E1 (D140): the JSON is built by OnBuildForDialogue meanwhile; show at once.
    RotM_Panel.OpenAfterDialogue(akSpeaker as Actor)
    openingForDialogue = false
EndEvent

; Fase 11c E1 (D140): the builder thread, started together with OnOpenForDialogue.
Event OnBuildForDialogue(Form akSpeaker)
    RotM_Panel.BuildForDialogue(akSpeaker as Actor)
EndEvent

; C3 E4 (D055): PO3_Events_Alias.psc l. 111-118, the player entering furniture.
Event OnEnterFurniture(ObjectReference akRef)
    RotM_Craft.HandleStationUse(akRef)
EndEvent

Event OnActorKilled(Actor akVictim, Actor akKiller)
    ; ENTRY of the event (D031): this line separates "the hook did not fire" from
    ; "the filter rejected". Without it a past round saw the Kill return 200 with an empty
    ; log and could not tell which of the two it was.
    RotM_Exit.TraceKilledIn(akVictim, akKiller)
    RotM_Exit.HandleActorKilled(akVictim, akKiller)
    ; Phase 10 E1 (D-40): taste/aversion on a kill by the player or a follower; approval only.
    RotM_Taste.HandleKill(akVictim, akKiller)
EndEvent

; ---- Phase 8: game time that advances without a need event ----
; SLEEP is no longer here: since D041 it lives in RotM_MealBoot, next to the meal
; bootstrap, and the OnSit/OnGetUp fallback left with it (`Quest` does not declare those
; events). The two events below are still PLAYER REFERENCE events and so
; still depend on the alias filling - a measurement showed it does NOT fill, so this is
; the remainder of the alias 0 debt, recorded in D041.
Event OnPlayerFastTravelEnd(float afTravelGameTimeHours)
    RotM_Needs.HandleTimeJump(afTravelGameTimeHours)
EndEvent

Event OnLocationChange(Location akOldLoc, Location akNewLoc)
    RotM_Needs.HandleTimeJump(0.0)
EndEvent
