Scriptname RotM_RestSleeperAlias extends ReferenceAlias
{A sleeping follower that is hit, fights or dies ends the rest with no healing (D260).}

Event OnCombatStateChanged(Actor akTarget, int aeCombatState)
    if aeCombatState == 1
        RotM_Rest.Disturbed(GetActorReference(), "combat")
    endif
EndEvent

Event OnHit(ObjectReference akAggressor, Form akSource, Projectile akProjectile, bool abPowerAttack, bool abSneakAttack, bool abBashAttack, bool abHitBlocked)
    Actor by = akAggressor as Actor
    Actor me = GetActorReference()
    ; A healing spell is not an attack.
    if by != None && me != None && (akSource as Weapon || by.IsHostileToActor(me))
        RotM_Rest.Disturbed(me, "attacked")
    endif
EndEvent

Event OnDeath(Actor akKiller)
    RotM_Rest.Disturbed(GetActorReference(), "dead")
EndEvent
