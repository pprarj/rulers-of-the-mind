Scriptname RotM_API Hidden
; Rulers of the Mind - the public contract, API version 2 (Phase 12 E1, D123-D126; version 2 in
; Phase 14 E10, D206: the bridge switch)
;
; THIS SCRIPT IS THE CONTRACT. Every other RotM_* script is internal and may change between
; versions without notice; a function here keeps its name, parameters and meaning for as long as
; GetApiVersion() stays at or above the version that introduced it. Call it, do not extend it.
;
; Every function is global and only reads, except the voice delegation and the one-time adoption of
; the bridge switch. Approval is read-only by
; design: this contract has no way to change a follower's approval.
;
; TOKENS. Traits and topics are named by stable English tokens, never by the internal ids:
;   traits (20): greedy detached honorable opportunist cautious reckless proud humble loyal fickle
;                studious practical sociable aloof gluttonous frugal demanding flexible brave
;                cowardly
;   topics (8):  magic undead daedra dragons thalmor nobility drink animals
; Token order matches the axis pairs: greedy/detached, honorable/opportunist, ... brave/cowardly.
;
; EVENT. Every line the mod delivers sends the ModEvent "RotM_TalkTrigger" with four values:
;   Form   the follower that speaks
;   string the trigger (loot, loot_big, sell, sell_big, buy, buy_inn, buy_big, buy_cheap,
;          refuse_trade, leave, leave_crime, leave_hurt, study_done, taste_hit, city_enter,
;          city_enter_night, city_enter_city, city_enter_town, dragon_seen, combat_start,
;          combat_start_hurt, combat_start_strong, rest_start, gift)
;   string the trait that spoke: a trait token, or taste:<topic>:<+|-> on taste_hit
;   string the pool of the line: p:<trait>, c:<trait>+<trait> (a conflict), or t:<topic>:<+|->
; Receive it with RegisterForModEvent("RotM_TalkTrigger", "<your handler>") on a form of your
; own (register again after every game load), and declare the handler with exactly the four
; parameters, in this order:
;   Event OnRotMTalkTrigger(Form akFollower, string asTrigger, string asTrait, string asPool)
;
; VOICE DELEGATION. SetVoiceDelegate(<your plugin file name>, true) tells the mod not to play its
; own pre-written line: it still decides who speaks, when, and with which trait, and still sends
; RotM_TalkTrigger, but no longer calls Say. The delegation counts only while the plugin named
; as owner is loaded, so uninstalling the delegate gives the voice back. While another loaded
; plugin holds it, a second owner is refused.
;
; EXCLUSION (version 2). The keyword RotM_NoPersonality (0x000800 in RulersOfTheMind.esl) on an
; actor, or the exclusion token RotM_ExclusionToken (0x000FA0, a MISC) in its inventory, puts it
; out of this mod: no traits, no tastes, no talk, and the mod does not act on it (approval, exit,
; shop, needs and wallet leave it alone). Its stored state waits and comes back when both are
; gone. HasNoPersonality reads both.
;
; BRIDGE SWITCH (version 2). The on/off switch of the SkyrimNet bridge lives here, shown on the
; "SkyrimNet Bridge" page of this mod's menu. IsBridgeEnabled reads it; every change sends the
; ModEvent "RotM_BridgeSwitch" with one bool, the new value:
;   Event OnRotMBridgeSwitch(bool abOn)
; AdoptBridgeSwitch hands over, once per save, a value the bridge kept before version 2.

; The contract version. 1 = this file as first published.
int Function GetApiVersion() global
    return 2
EndFunction

; True when akActor carries the keyword RotM_NoPersonality or the exclusion token.
bool Function HasNoPersonality(Actor akActor) global
    return RotM_Derive.HasNoPersonality(akActor)
EndFunction

; The 2 or 3 trait tokens of akActor; empty for None or an excluded actor.
string[] Function GetTraits(Actor akActor) global
    string[] ids = RotM_Panel.GetPolesForActor(akActor)
    string[] out = Utility.CreateStringArray(ids.Length)
    int i = 0
    while i < ids.Length
        out[i] = RotM_Derive.PoleToken(ids[i])
        i += 1
    endWhile
    return out
EndFunction

; Display name of a trait token, in English (greedy -> Greedy); "" for an unknown token.
string Function GetTraitLabel(string asTrait) global
    string id = RotM_Derive.PoleIdFromToken(asTrait)
    if id == ""
        return ""
    endif
    return RotM_Panel.GetPoleLabel(id)
EndFunction

; Approval of akActor toward the player, -100 to 100; 0 for None or an actor never met.
int Function GetApproval(Actor akActor) global
    return RotM_Approval.GetApproval(akActor)
EndFunction

; True when akActor will act on its own (loot, trade, study...) at its present approval and needs.
bool Function WillActOnOwn(Actor akActor) global
    return RotM_Approval.ShouldActAutonomously(akActor)
EndFunction

; The topic token akActor likes, as an array of one; empty for None or an excluded actor.
string[] Function GetLikes(Actor akActor) global
    string[] topics = RotM_Taste.GetTopicsFor(akActor)
    if topics.Length < 2
        return Utility.CreateStringArray(0)
    endif
    string[] out = Utility.CreateStringArray(1)
    out[0] = RotM_Derive.TopicToken(topics[0])
    return out
EndFunction

; The topic token akActor dislikes, as an array of one; empty for None or an excluded actor.
string[] Function GetDislikes(Actor akActor) global
    string[] topics = RotM_Taste.GetTopicsFor(akActor)
    if topics.Length < 2
        return Utility.CreateStringArray(0)
    endif
    string[] out = Utility.CreateStringArray(1)
    out[0] = RotM_Derive.TopicToken(topics[1])
    return out
EndFunction

; True while akActor's phobia is on (its disliked topic is in the fight and it has the trait
; cowardly).
bool Function IsPhobic(Actor akActor) global
    return RotM_Taste.IsPhobic(akActor)
EndFunction

; The identity the mod keys every follower by, "<plugin>:<local form id>" of the actor's base;
; "" for None. It survives load order changes, so it is a safe key for your own state.
string Function GetStableId(Actor akActor) global
    return RotM_Derive.GetStableIdentity(akActor)
EndFunction

; asOwner = your plugin's file name (MyMod.esp). abOn true takes the voice, false gives it back.
; True when the state asked for is the state now.
bool Function SetVoiceDelegate(string asOwner, bool abOn) global
    return RotM_Talk.SetVoiceDelegate(asOwner, abOn)
EndFunction

; True while a loaded plugin holds the voice.
bool Function IsVoiceDelegated() global
    return RotM_Talk.IsVoiceDelegated()
EndFunction

; Version 2: true while the SkyrimNet bridge is switched on (the default).
bool Function IsBridgeEnabled() global
    return RotM_Bridge.IsOn()
EndFunction

; Version 2: the switch takes abWasOn only if it never had a value in this save; true when taken.
bool Function AdoptBridgeSwitch(bool abWasOn) global
    return RotM_Bridge.Adopt(abWasOn)
EndFunction
