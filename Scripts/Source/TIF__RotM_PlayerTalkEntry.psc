;BEGIN FRAGMENT CODE - Do not edit anything between this and the end comment
;NEXT FRAGMENT INDEX 1
Scriptname TIF__RotM_PlayerTalkEntry Extends TopicInfo Hidden
; Rulers of the Mind - Phase 11b (D116): begin fragment of the entry answer of the player's branch.

;BEGIN FRAGMENT Fragment_0
Function Fragment_0(ObjectReference akSpeakerRef)
Actor akSpeaker = akSpeakerRef as Actor
;BEGIN CODE
    RotM_PlayerTalk.Begin(akSpeaker)
;END CODE
EndFunction
;END FRAGMENT

;END FRAGMENT CODE - Do not edit anything above this line
