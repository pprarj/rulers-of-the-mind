Scriptname RotM_Cold Hidden
; Rulers of the Mind - Phase 13 E3 (D170) - the follower's cold, read from Longwinter.
;
; ISOLATION: this is the ONLY script that names the Longwinter script. RotM_Needs calls it only after
; the plugin Longwinter_Core.esp was found AND the Longwinter DLL answered SKSE.GetPluginVersion
; (both checked once per load in RotM_Needs.Rearm, kept in StorageUtil). Without Longwinter nothing
; here is ever called, so the Longwinter script is never bound - the same shape as RotM_Study with
; the Intelligence Matters API.
;
; Read only, at the module's own events (panel build, approval read, trace): Longwinter sends no mod
; event, and this script registers for nothing (G4: no polling).

; Longwinter.GetStage: 0 death, 1 hypothermia, 2 freezing, 3 cold, 4 cool, 5 warm (neutral),
; 6 hot, 7 overheated, 8 exhaustion, 9 fainted. An actor its thermal tick does not follow reads 5.
int Function GetStage(Actor akActor) global
    if akActor == None
        return 5
    endif
    return Longwinter.GetStage(akActor)
EndFunction
