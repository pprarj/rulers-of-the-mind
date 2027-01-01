Scriptname RotM_RecoverFollowerAlias extends ReferenceAlias
; Rulers of the Mind - the robbed follower in the recover quest (D231): its death closes the quest
; with nothing back, with or without the PO3 death hook.

Event OnDeath(Actor akKiller)
    RotM_Recover.EndFor(GetActorReference(), "dead")
EndEvent
