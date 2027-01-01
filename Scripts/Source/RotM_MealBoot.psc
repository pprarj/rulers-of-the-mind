Scriptname RotM_MealBoot extends Quest Hidden
; Rulers of the Mind - quest script of QUST 0x000801: owner of the SLEEP events (D041).
;
; Sleep is a FORM event: Form.psc l. 44 `RegisterForSleep`, l. 102 `OnSleepStart`, l. 106
; `OnSleepStop` (Quest.psc l. 1: `Scriptname Quest extends Form Hidden`). The quest form is
; the one registered, by RotM_Needs.Rearm (RegisterForSleep when a survival mod is present,
; UnregisterForSleep when it is not); this script only receives the two events.
; Since C1 it no longer arms anything on OnInit: the meal ability, the sleep registration
; and the PO3 death hook are armed in ONE place, RotM_Needs.Rearm, called by OnInit and
; OnPlayerLoadGame of the player alias (RotM_ExitPlayerAlias). No polling.

; C1: the boot left here. What arms the ability is this quest's RegisterForSleep and the
; single re-arm RotM_Needs.Rearm, called by OnInit and by OnPlayerLoadGame of the player's alias
; (RotM_ExitPlayerAlias) - a quest OnInit also arming would be a duplicate arm, and
; the quest has no load event. This script receives the quest form's sleep events and, since
; 5b E3, the shop trip's tick and walk event (end of file).

; D041 - sleep reaches the script of the registered FORM (`Form.psc` l. 101/105), and the
; registered form is this quest (`RotM_Needs.ArmSleepHook(Self)`). These two events
; feed the same meter: `HandleSleepStart` records the start in game days and
; `HandleSleepStop` applies the hours slept to the followers' sleep.
; Phase 15 E2 (D221): the hook is also armed for the Adventurers of Tamriel contracts
; (RotM_Contract.ArmSleep), with no survival mod at all. What it fed before stays fed only when the
; survival hook is the one armed (RotM_Needs.IsEnabledCached, the flag Rearm stores), so a game with
; the guild mod and no survival mod gets nothing new but the contracts.
Event OnSleepStart(float afSleepStartTime, float afDesiredSleepEndTime)
    ; Phase 15 E17 (D252): the guild board is read while the player sleeps, on a thread of its own,
    ; so nothing below waits for it.
    if RotM_Contract.WantPrep()
        RegisterForModEvent("RotM_ContractPrep", "OnContractPrep")
        SendModEvent("RotM_ContractPrep")
    endif
    if !RotM_Needs.IsEnabledCached()
        return
    endif
    RotM_Needs.HandleSleepStart(afSleepStartTime)
    RotM_Study.SleepStart(afSleepStartTime)
    ; Phase 10 E2b (D098): the source of rest_start (armed only with the sleep hook).
    RotM_Talk.HandleRestStart()
EndEvent

Event OnSleepStop(bool abInterrupted)
    if RotM_Needs.IsEnabledCached()
        RotM_Needs.HandleSleepStop()
        RotM_Study.SleepStop()
    endif
    RotM_Contract.HandleSleepStop(abInterrupted)
EndEvent

; Phase 15 E17 (D252): the board read of a contract wake-up, and the walk of a follower that comes
; to tell what happened. Both call straight into global functions of other scripts, so this quest's
; lock is not held while they run.
Event OnContractPrep(string eventName, string strArg, float numArg, Form sender)
    RotM_Contract.PrepareSleep()
EndEvent

Event OnContractWalk(string eventName, string strArg, float numArg, Form sender)
    RotM_Recover.Walk(sender as Actor, strArg, numArg as int)
EndEvent

; Phase 9 E1 (D086): the Estudioso study. One game-time update (1 game hour), re-armed only while there
; is a follower with the pole or an open study; and the IM mod event that ends a study.
Event OnUpdateGameTime()
    RotM_Study.Tick()
EndEvent

Event OnImStudied(Form akActor, Form akSpell, int aiHours)
    RotM_Study.HandleLearned(akActor, akSpell, aiHours)
EndEvent

; Phase 5b E3 (D061) - the shop trip. RotM_Shop registers this quest form for a single update
; while a request or a trip waits, walks or is pending (bounded: each ends by itself, by giveup or
; by its ceiling). 5b E10 (D082): the walk is a scene of the plugin, watched by this tick; the
; walk mod event of D074 is gone, and RotM_Shop.Arm unregisters it from older saves.
Event OnUpdate()
    RotM_Shop.Tick()
EndEvent

; 5b E7 (D077): a worker of the vendor scan - strArg the scan id, numArg the slice. The call goes
; straight to a global function of another script, so this quest's lock is not held while it runs
; and the workers run side by side.
Event OnShopScan(string eventName, string strArg, float numArg, Form sender)
    RotM_Shop.ScanWorker(strArg as int, numArg as int)
EndEvent

; 5b E11 (D085): the "scene after" line of a trip - strArg the trip. It waits on its own thread, a
; global function of another script, so this quest's lock is not held while it waits.
Event OnShopAfter(string eventName, string strArg, float numArg, Form sender)
    RotM_Shop.SceneAfter(strArg as int)
EndEvent
