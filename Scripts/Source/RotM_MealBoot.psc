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

; C1: o arranque saiu daqui. Quem arma a ability e o RegisterForSleep desta quest e o
; re-arme unico RotM_Needs.Rearm, chamado pelo OnInit e pelo OnPlayerLoadGame da alias do
; jogador (RotM_ExitPlayerAlias) - um OnInit de quest tambem armando seria arme duplicado, e
; a quest nao tem evento de load. Este script so recebe os eventos de sono do form da quest.

; D041 - o sono chega ao script do FORM registrado (`Form.psc` l. 101/105), e o form
; registrado e esta quest (`RotM_Needs.ArmSleepHook(Self)`). Estes dois eventos
; alimentam o mesmo medidor: `HandleSleepStart` grava o inicio em dias de jogo e
; `HandleSleepStop` aplica as horas dormidas ao sono dos followers.
Event OnSleepStart(float afSleepStartTime, float afDesiredSleepEndTime)
    RotM_Needs.HandleSleepStart(afSleepStartTime)
EndEvent

Event OnSleepStop(bool abInterrupted)
    RotM_Needs.HandleSleepStop()
EndEvent
