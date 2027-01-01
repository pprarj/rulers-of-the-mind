Scriptname RotM_FarewellLetterAlias extends ReferenceAlias
; Rulers of the Mind - the farewell letter: its quest stays up until the player reads it, so the
; follower's name in the text holds.

Event OnContainerChanged(ObjectReference akNewContainer, ObjectReference akOldContainer)
    if akNewContainer == Game.GetPlayer() as ObjectReference
        RotM_Capture.FarewellGiven()
    endif
EndEvent

Event OnRead()
    RotM_Capture.FarewellRead(GetOwningQuest())
EndEvent
