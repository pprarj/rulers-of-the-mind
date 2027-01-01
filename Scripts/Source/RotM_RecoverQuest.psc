Scriptname RotM_RecoverQuest extends Quest
; Rulers of the Mind - the quest to take back what was stolen from a follower (Phase 15 E3, D231).
; Its only job is the hourly check of the deadline and of the follower; the logic is RotM_Recover.

Event OnUpdateGameTime()
    RotM_Recover.Check("timer")
EndEvent
