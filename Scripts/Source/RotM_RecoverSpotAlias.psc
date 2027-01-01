Scriptname RotM_RecoverSpotAlias extends ReferenceAlias
; Rulers of the Mind - the spot of the recover quest (D231): the boss that holds the stolen goods,
; or the chest they were put in.

Event OnDeath(Actor akKiller)
    RotM_Recover.HandleSpot(GetReference(), "killed")
EndEvent

Event OnActivate(ObjectReference akActionRef)
    if akActionRef != Game.GetPlayer() as ObjectReference
        return
    endif
    if (GetReference() as Actor) != None
        return
    endif
    RotM_Recover.HandleSpot(GetReference(), "opened")
EndEvent
