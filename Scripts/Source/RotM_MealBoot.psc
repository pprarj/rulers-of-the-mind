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
; the quest has no load event. This script only receives the quest form's sleep events.

; D041 - sleep reaches the script of the registered FORM (`Form.psc` l. 101/105), and the
; registered form is this quest (`RotM_Needs.ArmSleepHook(Self)`). These two events
; feed the same meter: `HandleSleepStart` records the start in game days and
; `HandleSleepStop` applies the hours slept to the followers' sleep.
Event OnSleepStart(float afSleepStartTime, float afDesiredSleepEndTime)
    RotM_Needs.HandleSleepStart(afSleepStartTime)
EndEvent

Event OnSleepStop(bool abInterrupted)
    RotM_Needs.HandleSleepStop()
EndEvent
