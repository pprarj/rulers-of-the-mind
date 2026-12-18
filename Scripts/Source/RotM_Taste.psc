Scriptname RotM_Taste Hidden
; Rulers of the Mind - Phase 10 E1 - tastes, aversions and phobia (D-40, D-42)
;
; THE PRINCIPLE (D-40): a pole is what the follower DOES; a taste is what the follower THINKS of
; what YOU do. A taste is therefore only a set of triggers with a sign, wired to approval.
;   - ONE taste and ONE aversion per follower, on different topics, among the eight in
;     RotM_Derive.GetTopicIds. Derived from the SAME hash as the poles (RotM_Derive.DeriveTopics):
;     no table of its own, no persistence for the taste itself.
;   - They feed APPROVAL only. This script never calls RotM_Exit.CheckExitByApproval and never
;     touches autonomy: a taste cannot make a follower leave.
;   - PHOBIA (D-42) = aversion + the pole Covarde. The follower fights worse (Confidence is
;     lowered, never to 0 = Cowardly, which would make the engine flee) and keeps fighting.
;     Nothing here blocks a door, a quest or a travel.
;
; TRIGGERS (all events, no polling; no RegisterForUpdate*):
;   kill   RotM_ExitPlayerAlias.OnActorKilled -> HandleKill (PO3 hook already armed by D024):
;          dragon, undead, daedra, thalmor, nobility (a guard), animal
;   drink  RotM_Needs.HandleMagicEffect, kind=drink -> HandleDrink: topic drink
;   spell  RotM_Study.Finish, reason=learned -> HandleSpellLearned: topic magic
;   combat RotM_MealEffect.OnCombatStateChanged (the ability rides on followers, D054)
;          -> HandleCombat: phobia on/off
;
; Observable (Papyrus.0.log):
;   RotM_Taste: taste derive <sid> seed=<n> ver=<n> taste=<t> aversion=<t>
;   RotM_Taste: taste hit follower=<sid> topic=<t> sign=<+|-> delta=<n> cause=<kill|drink|spell>
;   RotM_Taste: taste skip follower=<sid> topic=<t> reason=cooldown
;   RotM_Taste: phobia on follower=<sid> topic=<t> confidence=<a>-><b>
;   RotM_Taste: phobia off follower=<sid> confidence=<b>

; ---- tuning (D-15: initial values, measured later) ----

; Approval per hit. Small on purpose: a taste is a frequent, small modifier, not a motor (D-40).
int Function GetHitDelta() global
    return 1
EndFunction

; Game days between two hits of the same topic on the same follower (1 game hour).
float Function GetHitCooldownDays() global
    return 0.0416
EndFunction

; Confidence while in phobia. 1 = Cautious: the actor still fights. Never 0 (Cowardly).
int Function GetPhobiaConfidence() global
    return 1
EndFunction

string Function GetPhobiaPole() global
    return "Covarde"
EndFunction

string Function GetPhobiaKeyPrefix() global
    return "RotM_Taste:conf:"
EndFunction

string Function GetCooldownKeyPrefix() global
    return "RotM_Taste:last:"
EndFunction

; Label shown in the panel, in English (translatable text, D-5).
; D167: the Papyrus string cache is one pool, blind to case, and the first spelling in wins. A
; label that is one bare word another literal also spells (the topic ids and tokens: "daedra",
; "magic", "dragons") can come back in that other case, so every label here is a phrase no
; other literal spells: "The Daedra", like "The undead" and "The Thalmor".
string Function GetTopicLabel(string asTopic) global
    if asTopic == "magia"
        return "Magic and spells"
    elseif asTopic == "mortosvivos"
        return "The undead"
    elseif asTopic == "daedra"
        return "The Daedra"
    elseif asTopic == "dragoes"
        return "The dragons"
    elseif asTopic == "thalmor"
        return "The Thalmor"
    elseif asTopic == "nobreza"
        return "Nobility and authority"
    elseif asTopic == "bebida"
        return "Drink and revelry"
    elseif asTopic == "animais"
        return "Animals and beasts"
    endif
    return asTopic
EndFunction

; ---- derivation, read side ----

; [taste, aversion] of the actor; size 0 when the actor has no personality (keyword, A-30) or no sid.
string[] Function GetTopicsFor(Actor akActor) global
    if akActor == None
        return Utility.CreateStringArray(0)
    endif
    if RotM_Derive.HasNoPersonality(akActor)
        return Utility.CreateStringArray(0)
    endif
    RotM_Panel.EnsureSeedAndVersion()
    string sid = RotM_Derive.GetStableIdentity(akActor)
    return RotM_Derive.DeriveTopics(sid, RotM_Panel.GetSeed(), RotM_Panel.GetTraitsVersion())
EndFunction

Function TraceDerive(Actor akActor, string[] asTopics) global
    if asTopics.Length < 2
        return
    endif
    Debug.Trace("RotM_Taste: taste derive " + RotM_Derive.GetStableIdentity(akActor) + " seed=" + RotM_Panel.GetSeed() + " ver=" + RotM_Panel.GetTraitsVersion() + " taste=" + asTopics[0] + " aversion=" + asTopics[1])
EndFunction

; ---- classification of an actor into a topic (vanilla records, FormIDs read from Skyrim.esm) ----

bool Function HasSkyrimKeyword(Actor akActor, int aiFormId) global
    return RotM_Derive.HasKeywordForm(akActor, Game.GetFormFromFile(aiFormId, "Skyrim.esm"))
EndFunction

; The topic an actor stands for, or "" when none. Order = most specific first.
string Function ClassifyActor(Actor akActor) global
    if akActor == None
        return ""
    endif
    if HasSkyrimKeyword(akActor, 0x00035D59)
        return "dragoes"
    endif
    if HasSkyrimKeyword(akActor, 0x00013796)
        return "mortosvivos"
    endif
    if HasSkyrimKeyword(akActor, 0x00013797)
        return "daedra"
    endif
    Faction thalmor = Game.GetFormFromFile(0x00039F26, "Skyrim.esm") as Faction
    if thalmor != None
        if akActor.IsInFaction(thalmor)
            return "thalmor"
        endif
    endif
    if akActor.IsGuard()
        return "nobreza"
    endif
    if HasSkyrimKeyword(akActor, 0x00013798)
        return "animais"
    endif
    return ""
EndFunction

; ---- hit: the taste or the aversion moves approval, nothing else ----

bool Function InCooldown(string asSid, string asTopic) global
    string sKey = GetCooldownKeyPrefix() + asSid + ":" + asTopic
    float now = Utility.GetCurrentGameTime()
    if StorageUtil.HasFloatValue(None, sKey)
        float last = StorageUtil.GetFloatValue(None, sKey, 0.0)
        if now >= last && now - last < GetHitCooldownDays()
            return true
        endif
    endif
    StorageUtil.SetFloatValue(None, sKey, now)
    return false
EndFunction

; True when the hit reached the follower (approval changed), false when it was skipped.
bool Function ApplyHit(Actor akFollower, string asTopic, string asCause) global
    if akFollower == None
        return false
    endif
    string[] topics = GetTopicsFor(akFollower)
    if topics.Length < 2
        return false
    endif
    int sign = 0
    string signStr = ""
    if topics[0] == asTopic
        sign = 1
        signStr = "+"
    elseif topics[1] == asTopic
        sign = -1
        signStr = "-"
    endif
    if sign == 0
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akFollower)
    if InCooldown(sid, asTopic)
        Debug.Trace("RotM_Taste: taste skip follower=" + sid + " topic=" + asTopic + " reason=cooldown")
        return false
    endif
    int delta = GetHitDelta()
    ; Approval only (D-40 point 3): never CheckExitByApproval. Phase 12c E2: through the actor, so a
    ; taste that moves the band shows the band notice (D154); the taste itself has none.
    RotM_Approval.ModApprovalWithReason(akFollower, sign * delta, "taste:" + asTopic)
    Debug.Trace("RotM_Taste: taste hit follower=" + sid + " topic=" + asTopic + " sign=" + signStr + " delta=" + delta + " cause=" + asCause)
    RotM_Talk.RequestTaste(akFollower, asTopic, sign)
    return true
EndFunction

Function ApplyHitToFollowers(string asTopic, string asCause) global
    Actor[] followers = RotM_Follower.GetFollowers()
    int i = 0
    while i < followers.Length
        if ApplyHit(followers[i], asTopic, asCause)
            RotM_PlayerTalk.MarkShared(followers[i], "taste:" + asTopic)
        endif
        i += 1
    endWhile
EndFunction

; ---- event entries ----

Function HandleKill(Actor akVictim, Actor akKiller) global
    if akVictim == None || akKiller == None
        return
    endif
    if akKiller != Game.GetPlayer() && !RotM_Follower.IsFollower(akKiller)
        return
    endif
    if RotM_Follower.IsFollower(akVictim)
        return
    endif
    string hitTopic = ClassifyActor(akVictim)
    if hitTopic == ""
        return
    endif
    ApplyHitToFollowers(hitTopic, "kill")
EndFunction

Function HandleDrink() global
    ApplyHitToFollowers("bebida", "drink")
EndFunction

Function HandleSpellLearned(Actor akStudent) global
    ApplyHitToFollowers("magia", "spell")
EndFunction

; ---- phobia (D-42) ----

bool Function IsPhobic(Actor akActor) global
    if akActor == None
        return false
    endif
    return StorageUtil.HasFloatValue(None, GetPhobiaKeyPrefix() + RotM_Derive.GetStableIdentity(akActor))
EndFunction

bool Function HasPhobiaPole(Actor akActor) global
    string[] poles = RotM_Panel.GetPolesForActor(akActor)
    string want = GetPhobiaPole()
    int i = 0
    while i < poles.Length
        if poles[i] == want
            return true
        endif
        i += 1
    endWhile
    return false
EndFunction

Function PhobiaOn(Actor akFollower, string asTopic) global
    string sid = RotM_Derive.GetStableIdentity(akFollower)
    string sKey = GetPhobiaKeyPrefix() + sid
    if StorageUtil.HasFloatValue(None, sKey)
        return
    endif
    float orig = akFollower.GetActorValue("Confidence")
    float low = GetPhobiaConfidence()
    if orig <= low
        ; already as low as the guard allows: nothing to lower, nothing to restore
        return
    endif
    StorageUtil.SetFloatValue(None, sKey, orig)
    akFollower.SetActorValue("Confidence", low)
    Debug.Trace("RotM_Taste: phobia on follower=" + sid + " topic=" + asTopic + " confidence=" + orig + "->" + low)
EndFunction

Function PhobiaOff(Actor akFollower) global
    if akFollower == None
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akFollower)
    string sKey = GetPhobiaKeyPrefix() + sid
    if !StorageUtil.HasFloatValue(None, sKey)
        return
    endif
    float orig = StorageUtil.GetFloatValue(None, sKey, 2.0)
    StorageUtil.UnsetFloatValue(None, sKey)
    akFollower.SetActorValue("Confidence", orig)
    Debug.Trace("RotM_Taste: phobia off follower=" + sid + " confidence=" + orig)
EndFunction

; Combat state of a follower (0 = out of combat, 1 = in combat, 2 = searching).
Function HandleCombat(Actor akFollower, Actor akTarget, int aiState) global
    if akFollower == None
        return
    endif
    if aiState == 0
        PhobiaOff(akFollower)
        return
    endif
    if aiState != 1 || akTarget == None
        return
    endif
    string[] topics = GetTopicsFor(akFollower)
    if topics.Length < 2
        return
    endif
    if ClassifyActor(akTarget) != topics[1]
        return
    endif
    if !HasPhobiaPole(akFollower)
        return
    endif
    PhobiaOn(akFollower, topics[1])
EndFunction

; ---- panel section (before and after recruiting) ----

string Function BuildTasteSectionJson(Actor akActor) global
    string[] topics = GetTopicsFor(akActor)
    if topics.Length < 2
        return "{\"enabled\":false}"
    endif
    TraceDerive(akActor, topics)
    ; D031 (RotM_Panel.JsonBool): the bool goes out as the ":true"/":false" fragment, never a bare word
    ; the engine string cache could hand back as TRUE/False.
    string ph = RotM_Panel.JsonBool(IsPhobic(akActor))
    string possible = RotM_Panel.JsonBool(HasPhobiaPole(akActor))
    return "{\"enabled\":true,\"taste\":\"" + topics[0] + "\",\"tasteLabel\":\"" + GetTopicLabel(topics[0]) + "\",\"aversion\":\"" + topics[1] + "\",\"aversionLabel\":\"" + GetTopicLabel(topics[1]) + "\",\"phobia\"" + ph + ",\"phobiaPossible\"" + possible + "}"
EndFunction
