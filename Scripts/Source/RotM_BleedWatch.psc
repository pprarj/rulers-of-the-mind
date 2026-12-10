Scriptname RotM_BleedWatch extends ActiveMagicEffect Hidden
; Rulers of the Mind - Phase 12c E4 (D161) - the bleedout watch.
;
; Carried by RotM_BleedWatchAbility (SPEL 0x811), a constant ability whose only effect
; (RotM_BleedWatchEffect, MGEF 0x810) has the condition IsBleedingOut == 1 on the Subject.
; RotM_Exit.TrackFollowers gives it to the tracked follower and takes it back on release.
; The engine re-evaluates the condition by itself: the effect STARTS when the follower falls
; and FINISHES when it is up again - the "got up" event Papyrus does not have, with no polling.
; OnEffectFinish also runs when the ability is removed or the actor unloads; the receiver only
; stamps the time, so an extra stamp is harmless.

Event OnEffectStart(Actor akTarget, Actor akCaster)
    RotM_Exit.HandleBleedWatch(akTarget, true)
EndEvent

Event OnEffectFinish(Actor akTarget, Actor akCaster)
    RotM_Exit.HandleBleedWatch(akTarget, false)
EndEvent
