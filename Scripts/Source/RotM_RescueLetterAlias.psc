Scriptname RotM_RescueLetterAlias extends ReferenceAlias
; Rulers of the Mind - the letter of the rescue quest (D241), either of the two: receiving it is
; only marked; reading it opens the rescue.

Event OnContainerChanged(ObjectReference akNewContainer, ObjectReference akOldContainer)
    if akNewContainer == Game.GetPlayer() as ObjectReference
        RotM_Capture.HandleLetterDelivered()
    endif
EndEvent

Event OnRead()
    RotM_Capture.HandleLetterRead()
EndEvent
