Scriptname RotM_FarewellQuest extends Quest
; Rulers of the Mind - the letter of a follower nobody came for. Its timer puts the letter in the
; inventory when the courier did not deliver it; the logic is RotM_Capture.

Event OnUpdateGameTime()
    RotM_Capture.FarewellLate(self)
EndEvent
