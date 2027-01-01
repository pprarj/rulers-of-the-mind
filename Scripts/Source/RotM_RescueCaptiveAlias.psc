Scriptname RotM_RescueCaptiveAlias extends ReferenceAlias
; Rulers of the Mind - the captive of the rescue quest (D237, D239). Its activation is blocked
; while it is held, so talking to it reaches only this event: that is the rescue.

; D243: the hold is set again each time the captive's 3D loads (the player arrives, or a save
; with the captive near is loaded). D244: then a watch sets it again every few seconds while the
; 3D stays loaded, because the follower framework holding the captive's slot clears the ghost
; two seconds after the load. The watch stops when the 3D unloads or the capture ends.
Event OnLoad()
    RotM_Capture.HandleCaptiveLoad(GetActorReference())
    ArmWatch()
EndEvent

float Function WatchSeconds()
    return 4.0
EndFunction

Function ArmWatch()
    RegisterForSingleUpdate(WatchSeconds())
EndFunction

Event OnUpdate()
    if RotM_Capture.WatchCaptive(GetActorReference())
        RegisterForSingleUpdate(WatchSeconds())
    endif
EndEvent

Event OnUnload()
    UnregisterForUpdate()
EndEvent

Event OnActivate(ObjectReference akActionRef)
    RotM_Capture.HandleRescue(GetActorReference(), akActionRef)
EndEvent

Event OnDeath(Actor akKiller)
    UnregisterForUpdate()
    RotM_Capture.EndFor(GetActorReference(), "dead")
EndEvent
