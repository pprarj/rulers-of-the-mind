Scriptname RotM_RansomEnvoyAlias extends ReferenceAlias
; Rulers of the Mind - the hired collector of the rescue quest: hurt by the player or dead, the
; ransom offer is over.

Event OnHit(ObjectReference akAggressor, Form akSource, Projectile akProjectile, bool abPowerAttack, bool abSneakAttack, bool abBashAttack, bool abHitBlocked)
    if akAggressor == Game.GetPlayer() as ObjectReference
        RotM_Capture.VoidOffer("hit")
    endif
EndEvent

Event OnDeath(Actor akKiller)
    RotM_Capture.VoidOffer("dead")
EndEvent
