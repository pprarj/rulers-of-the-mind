Scriptname RotM_RescueQuest extends Quest
; Rulers of the Mind - the quest to rescue a follower captured on a guild contract (Phase 15 E4,
; D236). Its job is the hourly check of the deadline and of the captive and, while the ransom can
; be paid, the watch for a fight with the captors; the logic is RotM_Capture.

Event OnUpdateGameTime()
    RotM_Capture.Check("timer")
EndEvent

Event OnUpdate()
    float nextLook = RotM_Capture.WatchOffer(self)
    if nextLook > 0.0
        RegisterForSingleUpdate(nextLook)
    endif
EndEvent
