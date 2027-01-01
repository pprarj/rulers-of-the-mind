Scriptname RotM_Relation Hidden
; Rulers of the Mind - Phase 12c E1 - relation with the player: state and probes.
;
; State (StorageUtil, ObjKey None, same save as the approval - D044):
;   RotM_rel_causes_<sid>      StringList, ring of the last 5 approval causes (D143)
;   RotM_gift_last_<sid>       float, game day of the last gift of that follower (D144)
;   RotM_gift_last_group       float, game day of the last gift of any follower (D145)
;   RotM_bleed_helped_<sid>    float, game day of the last helped bleedout (D146)
;
; Probes (one log line each, no write to any vanilla value):
;   RotM_Relation: rank follower=<sid> rank=<n> origin=<housecarl|hireling|follower> why=<w>   (D148)
;   RotM_Relation: rank summary n=<n> not3=<k> why=<w>
;   RotM_Relation: bleed enter follower=<sid> playercombat=<true|false> dist=<n> near=<true|false>          (D147)
;   RotM_Relation: bleed heal follower=<sid> effect=<name> restore=true                              (D147, D161)
;   RotM_Relation: bleed diag follower=<sid> effect=<name> caster=<player|other|none> bleeding=<b> open=<0|1> up=<s|-1> (D161)
;
; Nothing here calls SetRelationshipRank. No polling: every line comes from an event
; the mod already receives (roster join, OnEnterBleedout, OnMagicEffectApply of alias 1).
;
; Phase 12c E2 (D152-D154): the band of the effective approval, the causes as player text for the
; panel, and a notice on the spot for every change of approval with a cause (D284) and for a gift:
;   RotM_Approval: band follower=<sid> from=<band> to=<band> cause=<cause>
;   RotM_Relation: notify follower=<sid> kind=<cause> shown=<true|false> delta=<d> sum=<shown or kept>
;   RotM_Relation: notify follower=<sid> kind=gift shown=<true|false>

; ============================================================
; Approval causes - ring of 5 (D143)
; ============================================================

string Function GetKeyCauses() global
    return "RotM_rel_causes_"
EndFunction

int Function GetCauseRingSize() global
    return 5
EndFunction

; Entry: "<dir>|<cause>|<game day>", dir = approved | disapproved. Oldest at index 0.
; A zero delta is not a cause and is not kept.
Function PushCause(string asStableId, int aiDelta, string asCause) global
    if asStableId == "" || aiDelta == 0
        return
    endif
    string dir = "approved"
    if aiDelta < 0
        dir = "disapproved"
    endif
    string k = GetKeyCauses() + asStableId
    StorageUtil.StringListAdd(None, k, dir + "|" + asCause + "|" + Utility.GetCurrentGameTime(), true)
    while StorageUtil.StringListCount(None, k) > GetCauseRingSize()
        StorageUtil.StringListRemoveAt(None, k, 0)
    endWhile
    Debug.Trace("RotM_Relation: cause follower=" + asStableId + " dir=" + dir + " cause=" + asCause + " kept=" + StorageUtil.StringListCount(None, k))
EndFunction

int Function GetCauseCount(string asStableId) global
    if asStableId == ""
        return 0
    endif
    return StorageUtil.StringListCount(None, GetKeyCauses() + asStableId)
EndFunction

; Raw entry at index (0 = oldest); "" out of range.
string Function GetCauseAt(string asStableId, int aiIndex) global
    if aiIndex < 0 || aiIndex >= GetCauseCount(asStableId)
        return ""
    endif
    return StorageUtil.StringListGet(None, GetKeyCauses() + asStableId, aiIndex)
EndFunction

Function ClearCauses(string asStableId) global
    if asStableId != ""
        StorageUtil.StringListClear(None, GetKeyCauses() + asStableId)
    endif
EndFunction

; ============================================================
; Gift dates (D144 per follower, D145 group). Read and written by the gift of E2.
; ============================================================

string Function GetKeyGiftLast() global
    return "RotM_gift_last_"
EndFunction

string Function GetKeyGiftLastGroup() global
    return "RotM_gift_last_group"
EndFunction

; -1.0 = never gave.
float Function GetLastGiftDay(string asStableId) global
    if asStableId == ""
        return -1.0
    endif
    return StorageUtil.GetFloatValue(None, GetKeyGiftLast() + asStableId, -1.0)
EndFunction

float Function GetLastGroupGiftDay() global
    return StorageUtil.GetFloatValue(None, GetKeyGiftLastGroup(), -1.0)
EndFunction

; Writes both keys: a gift of one follower is also the last gift of the group.
Function SetGiftGiven(string asStableId, float afDay) global
    if asStableId == ""
        return
    endif
    StorageUtil.SetFloatValue(None, GetKeyGiftLast() + asStableId, afDay)
    StorageUtil.SetFloatValue(None, GetKeyGiftLastGroup(), afDay)
EndFunction

Function ClearGiftDates(string asStableId) global
    if asStableId != ""
        StorageUtil.UnsetFloatValue(None, GetKeyGiftLast() + asStableId)
    endif
EndFunction

Function ClearGroupGiftDate() global
    StorageUtil.UnsetFloatValue(None, GetKeyGiftLastGroup())
EndFunction

; ============================================================
; Bleedout help memory (D146). Written by the bleedout of E2, read by nobody yet (item 5).
; ============================================================

string Function GetKeyBleedHelped() global
    return "RotM_bleed_helped_"
EndFunction

float Function GetLastHelpedBleedDay(string asStableId) global
    if asStableId == ""
        return -1.0
    endif
    return StorageUtil.GetFloatValue(None, GetKeyBleedHelped() + asStableId, -1.0)
EndFunction

Function SetHelpedBleed(string asStableId, float afDay) global
    if asStableId != ""
        StorageUtil.SetFloatValue(None, GetKeyBleedHelped() + asStableId, afDay)
    endif
EndFunction

Function ClearHelpedBleed(string asStableId) global
    if asStableId != ""
        StorageUtil.UnsetFloatValue(None, GetKeyBleedHelped() + asStableId)
    endif
EndFunction

; ============================================================
; Rank probe (D148) - reads GetRelationshipRank(Player), never writes it.
; ============================================================

; Origin the mod knows: housecarl (RotM_Panel.IsHousecarl), hireling (CurrentHireling rank != -1),
; follower (everything else: DialogueFollower or a framework that sets the vanilla signal).
string Function GetOrigin(Actor akActor) global
    if RotM_Panel.IsHousecarl(akActor)
        return "housecarl"
    endif
    Faction hf = RotM_Follower.GetHirelingFaction()
    if hf != None && akActor.IsInFaction(hf) && akActor.GetFactionRank(hf) != -1
        return "hireling"
    endif
    return "follower"
EndFunction

; One line for one follower; returns the rank read (-99 for None).
int Function LogRankOne(Actor akActor, string asWhy) global
    if akActor == None
        return -99
    endif
    int r = akActor.GetRelationshipRank(Game.GetPlayer())
    Debug.Trace("RotM_Relation: rank follower=" + RotM_Derive.GetStableIdentity(akActor) + " rank=" + r + " origin=" + GetOrigin(akActor) + " why=" + asWhy)
    return r
EndFunction

; Every follower of the group plus a summary line. Callable by CGF (`why` = probe).
int Function LogRanks(string asWhy) global
    Actor[] followers = RotM_Follower.GetFollowers()
    int n = 0
    int not3 = 0
    int i = 0
    while i < followers.Length
        if followers[i] != None
            n += 1
            if LogRankOne(followers[i], asWhy) != 3
                not3 += 1
            endif
        endif
        i += 1
    endWhile
    Debug.Trace("RotM_Relation: rank summary n=" + n + " not3=" + not3 + " why=" + asWhy)
    return not3
EndFunction

; ============================================================
; Bleedout help probe (D147) - the two candidate cases, both by event.
; ============================================================

; Distance (game units) for "the player is near" when the follower falls.
float Function GetHelpNearDistance() global
    return 1024.0
EndFunction

; Skyrim.esm MagicRestoreHealth (KYWD 0x01CEB0), on Healing Hands, Heal Other, Grand Healing.
Keyword Function GetRestoreHealthKeyword() global
    return Game.GetFormFromFile(0x0001CEB0, "Skyrim.esm") as Keyword
EndFunction

; Case B, read when the follower falls (OnEnterBleedout): the engine has no event for the
; moment it gets up, so the entry is the only evented instant.
Function LogBleedEnter(Actor akActor) global
    if akActor == None
        return
    endif
    Actor pl = Game.GetPlayer()
    bool inCombat = pl.IsInCombat()
    float dist = akActor.GetDistance(pl)
    bool near = inCombat && dist <= GetHelpNearDistance()
    Debug.Trace("RotM_Relation: bleed enter follower=" + RotM_Derive.GetStableIdentity(akActor) + " playercombat" + RotM_Panel.LogBool(inCombat) + " dist=" + (dist as int) + " near" + RotM_Panel.LogBool(near))
EndFunction

; Case A, from OnMagicEffectApply of the tracked follower: only effects that carry
; MagicRestoreHealth (Phase 12c E4, D161: other effects return at once, without a line).
; Every heal logs the diagnostic line before any return; a heal of the player with the fall
; open logs `bleed heal ... restore=true` and goes to RotM_Exit.HandlePlayerHeal, which decides.
Function HandleMagicOnFollower(Actor akActor, ObjectReference akCaster, MagicEffect akEffect) global
    if akActor == None || akEffect == None
        return
    endif
    Keyword kw = GetRestoreHealthKeyword()
    if kw == None || !akEffect.HasKeyword(kw)
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    bool isPlayer = akCaster != None && akCaster == Game.GetPlayer() as ObjectReference
    bool bleeding = akActor.IsBleedingOut()
    int open = StorageUtil.GetIntValue(None, RotM_Exit.GetKeyBleedOpen() + sid, 0)
    string casterName = "none"
    if isPlayer
        casterName = "player"
    elseif akCaster != None
        casterName = "other"
    endif
    Debug.Trace("RotM_Relation: bleed diag follower=" + sid + " effect=" + akEffect.GetName() + " caster=" + casterName + " bleeding" + RotM_Panel.LogBool(bleeding) + " open=" + open + " up=" + (RotM_Exit.GetSecondsSinceUp(sid) as int))
    if !isPlayer || open != 1
        return
    endif
    Debug.Trace("RotM_Relation: bleed heal follower=" + sid + " effect=" + akEffect.GetName() + " restore=true")
    RotM_Exit.HandlePlayerHeal(akActor, bleeding)
EndFunction

; ============================================================
; Phase 12c E2 - band (D152), causes as text (D153), notice (D154)
; ============================================================

; Band of an EFFECTIVE approval (D152). Bitter covers everything at or below -50 (a housecarl can
; go down to -100 and stays). The panel shows the word, never the number.
string Function BandOf(int aiEffective) global
    if aiEffective <= -50
        return "Bitter"
    elseif aiEffective <= -20
        return "Displeased"
    elseif aiEffective < 20
        return "Neutral"
    elseif aiEffective < 50
        return "Friendly"
    endif
    return "Devoted"
EndFunction

int Function GetEffective(Actor akActor) global
    string sid = RotM_Derive.GetStableIdentity(akActor)
    return RotM_Approval.GetEffectiveApprovalByStableId(sid, RotM_Approval.GetApproval(akActor), RotM_Approval.GetNeedsShift(akActor))
EndFunction

; Player text of a cause; "" for a cause the panel does not show.
string Function CauseText(string asCause) global
    if asCause == "favor_earned"
        return "You did someone a good turn"
    elseif asCause == "crime_gold"
        return "You broke the law"
    elseif asCause == "bleedout"
        return "They fell in battle"
    elseif asCause == "bleedout_help"
        return "You healed them when they fell"
    elseif asCause == "robbed_refused"
        return "You would not get back what was stolen from them"
    elseif asCause == "recovered"
        return "You got their stolen goods back"
    elseif asCause == "recover_late"
        return "You never went for their stolen goods"
    elseif asCause == "rest_waited"
        return "You waited while they rested"
    elseif asCause == "rest_left"
        return "You left them behind to rest"
    elseif asCause == "rescued"
        return "You came for them"
    elseif asCause == "not_rescued"
        return "You never came for them"
    elseif asCause == "ransomed"
        return "You paid for their freedom"
    elseif StringUtil.Find(asCause, "taste:") == 0
        return RotM_Taste.GetTopicLabel(StringUtil.Substring(asCause, 6))
    endif
    return ""
EndFunction

; D163: the approval section of an actor with nothing between them yet. A whole object, so no
; bare word of it can come back recased from the string cache.
string Function NoApprovalJson() global
    return "{\"band\":\"\",\"causes\":[]}"
EndFunction

; "approval":{"band":"<band>","causes":[{"text":"...","dir":"up|down"},...]} newest cause first,
; or the empty block {"band":"","causes":[]} when the actor is no follower and has no approval yet
; (the panel says "Nothing between you yet"). No number leaves this function.
; D163: never the bare literal "null" - the VM string cache may hand it back as "NULL", which is
; no JSON, and the page refuses the whole payload.
string Function BuildApprovalSectionJson(Actor akActor) global
    if akActor == None
        return NoApprovalJson()
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return NoApprovalJson()
    endif
    if !RotM_Follower.IsFollower(akActor) && !RotM_Approval.HasApprovalByStableId(sid) && GetCauseCount(sid) == 0
        return NoApprovalJson()
    endif
    string band = BandOf(GetEffective(akActor))
    string arr = ""
    int i = GetCauseCount(sid) - 1
    while i >= 0
        string e = GetCauseAt(sid, i)
        int p1 = StringUtil.Find(e, "|")
        if p1 > 0
            string dir = StringUtil.Substring(e, 0, p1)
            string rest = StringUtil.Substring(e, p1 + 1)
            int p2 = StringUtil.Find(rest, "|")
            string cause = rest
            if p2 >= 0
                cause = StringUtil.Substring(rest, 0, p2)
            endif
            string t = CauseText(cause)
            if t != ""
                string d = "down"
                if dir == "approved"
                    d = "up"
                endif
                if arr != ""
                    arr += ","
                endif
                arr += "{\"text\":\"" + RotM_Panel.EscapeJson(t) + "\",\"dir\":\"" + d + "\"}"
            endif
        endif
        i -= 1
    endWhile
    return "{\"band\":\"" + band + "\",\"causes\":[" + arr + "]}"
EndFunction

; ---- notice (D154) ----

; Game days between two notices of the same kind for the same follower (1 game hour).
float Function GetNotifyGapDays() global
    return 0.0416
EndFunction

string Function GetKeyNotify() global
    return "RotM_rel_notify_"
EndFunction

; One notice per change with a cause (D284): "<name>: +5 approval. <cause>." with the new band when
; it moved. The gap is per follower, cause and direction; what it or the smallest change keeps
; quiet is added to the next notice of the same. A change of band is always shown.
Function NotifyApproval(Actor akActor, string asSid, string asCause, int aiDelta, string asBand) global
    string slot = asCause + ":up:" + asSid
    if aiDelta < 0
        slot = asCause + ":down:" + asSid
    endif
    string kAt = GetKeyNotify() + "at:" + slot
    string kSum = GetKeyNotify() + "sum:" + slot
    int sum = StorageUtil.GetIntValue(None, kSum, 0) + aiDelta
    int size = sum
    if size < 0
        size = -size
    endif
    float now = Utility.GetCurrentGameTime()
    float last = StorageUtil.GetFloatValue(None, kAt, -1.0)
    bool quiet = last >= 0.0 && now - last < GetNotifyGapDays()
    bool shown = asBand != "" || (!quiet && size >= RotM_Config.GetNoticeMin())
    if shown
        string amount = "" + sum
        if sum > 0
            amount = "+" + sum
        endif
        string text = ActorName(akActor) + ": " + amount + " approval."
        string why = CauseText(asCause)
        if why != ""
            text += " " + why + "."
        endif
        if asBand != ""
            text += " Now feels " + asBand + " toward you."
        endif
        Debug.Notification(text)
        StorageUtil.SetFloatValue(None, kAt, now)
        StorageUtil.UnsetIntValue(None, kSum)
    else
        StorageUtil.SetIntValue(None, kSum, sum)
    endif
    Debug.Trace("RotM_Relation: notify follower=" + asSid + " kind=" + asCause + " shown" + RotM_Panel.LogBool(shown) + " delta=" + aiDelta + " sum=" + sum)
EndFunction

; Shows asText unless the same kind was shown for this follower within the gap. True when shown.
bool Function Notify(Actor akActor, string asKind, string asText) global
    if akActor == None || asText == ""
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    string k = GetKeyNotify() + asKind + ":" + sid
    float now = Utility.GetCurrentGameTime()
    float last = StorageUtil.GetFloatValue(None, k, -1.0)
    bool shown = !(last >= 0.0 && now - last < GetNotifyGapDays())
    if shown
        Debug.Notification(asText)
        StorageUtil.SetFloatValue(None, k, now)
    endif
    Debug.Trace("RotM_Relation: notify follower=" + sid + " kind=" + asKind + " shown" + RotM_Panel.LogBool(shown))
    return shown
EndFunction

string Function ActorName(Actor akActor) global
    string nm = akActor.GetDisplayName()
    if nm == ""
        ActorBase ab = akActor.GetActorBase()
        if ab != None
            nm = ab.GetName()
        endif
    endif
    return nm
EndFunction

; Called by RotM_Approval after every change with a cause (stored values before and after). The
; band is read on the effective value with the need of this moment on both sides, so a change of
; band means the change of approval moved it. Every change that is not zero goes to the notice
; (D284), unless the player turned it off.
Function AfterApprovalChange(Actor akActor, string asStableId, int aiBefore, int aiAfter, string asCause) global
    if akActor == None || asStableId == ""
        return
    endif
    int shift = RotM_Approval.GetNeedsShift(akActor)
    string b0 = BandOf(RotM_Approval.ClampApproval(aiBefore + shift))
    string b1 = BandOf(RotM_Approval.ClampApproval(aiAfter + shift))
    bool moved = b0 != b1
    if moved
        Debug.Trace("RotM_Approval: band follower=" + asStableId + " from=" + b0 + " to=" + b1 + " cause=" + asCause)
    endif
    int delta = aiAfter - aiBefore
    if delta == 0 || !RotM_Config.IsNoticeOn()
        return
    endif
    string band = ""
    if moved
        band = b1
    endif
    NotifyApproval(akActor, asStableId, asCause, delta, band)
EndFunction
