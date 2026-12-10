Scriptname RotM_Approval extends Quest Hidden
; Rulers of the Mind - Phase 4 E1+E2+E3 - counter + BG3 + loyal with low approval (D-24/P-13)
; Persistence: StorageUtil, ObjKey None (value of the save, SKSE co-save), key RotM_approval_<stable id>
;     Range -100..100, default 0, clamp. Stable identity pluginName:localID via RotM_Derive.
;     Does not read the NFF Regard (D-11). Save/reload preserves it (SKSE co-save).
;     D-11/D-24
; E2: BG3-style up/down from vanilla events without polling - two Story Manager events:
;     +10 OnStoryPlayerGetsFavor (favor_earned, e.g. giving gold to a beggar / helping)
;     -15 OnStoryCrimeGold (crime_gold, e.g. a crime with a bounty)
;     Applies to all current followers via RotM_Follower.GetFollowers(), clamps -100..100,
;     logs RotM_Approval: delta=<n> new=<m> reason=<tag> to Papyrus.0.log via ModApprovalWithReason.
;     No polling, events only.

; ---- file / key ----

string Function GetApprovalKeyPrefix() global
    return "RotM_approval_"
EndFunction

string Function GetApprovalKeyForStableId(string stableId) global
    if stableId == ""
        return ""
    endif
    return GetApprovalKeyPrefix() + stableId
EndFunction

string Function GetApprovalKey(Actor akActor) global
    if akActor == None
        return ""
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return ""
    endif
    return GetApprovalKeyForStableId(sid)
EndFunction

; ---- clamp ----

int Function ClampApproval(int value) global
    if value < -100
        return -100
    elseif value > 100
        return 100
    endif
    return value
EndFunction

; ---- core get/set/mod ----

int Function GetApprovalByStableId(string stableId) global
    if stableId == ""
        Debug.Trace("RotM_Approval: " + stableId + " approval=0 (empty sid)")
        return 0
    endif
    string jKey = GetApprovalKeyForStableId(stableId)
    int v = 0
    if StorageUtil.HasIntValue(None, jKey)
        v = StorageUtil.GetIntValue(None, jKey, 0)
    else
        v = 0
    endif
    v = ClampApproval(v)
    return v
EndFunction

int Function GetApproval(Actor akActor) global
    if akActor == None
        Debug.Trace("RotM_Approval: None approval=0")
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        Debug.Trace("RotM_Approval: None approval=0 (no sid)")
        return 0
    endif
    return GetApprovalByStableId(sid)
EndFunction

int Function SetApprovalByStableId(string stableId, int value) global
    if stableId == ""
        Debug.Trace("RotM_Approval: " + stableId + " approval=0 (empty sid set ignored)")
        return 0
    endif
    int clamped = ClampApproval(value)
    string jKey = GetApprovalKeyForStableId(stableId)
    StorageUtil.SetIntValue(None, jKey, clamped)
    Debug.Trace("RotM_Approval: " + stableId + " approval=" + clamped)
    return clamped
EndFunction

; Sum by AdjustIntValue (no read-add-write), then clamp; the stored value is rewritten only when
; the sum left the range. Same log line as SetApprovalByStableId.
int Function AdjustApprovalByStableId(string stableId, int delta) global
    string jKey = GetApprovalKeyForStableId(stableId)
    int raw = StorageUtil.AdjustIntValue(None, jKey, delta)
    int clamped = ClampApproval(raw)
    if clamped != raw
        StorageUtil.SetIntValue(None, jKey, clamped)
    endif
    Debug.Trace("RotM_Approval: " + stableId + " approval=" + clamped)
    return clamped
EndFunction

int Function SetApproval(Actor akActor, int value) global
    if akActor == None
        Debug.Trace("RotM_Approval: None approval=0 (set ignored)")
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        Debug.Trace("RotM_Approval: None approval=0 (no sid set ignored)")
        return 0
    endif
    return SetApprovalByStableId(sid, value)
EndFunction

int Function ModApprovalByStableId(string stableId, int delta) global
    if stableId == ""
        Debug.Trace("RotM_Approval: " + stableId + " delta=" + delta + " new=0 (empty sid)")
        return 0
    endif
    GetApprovalByStableId(stableId)
    int next = AdjustApprovalByStableId(stableId, delta)
    Debug.Trace("RotM_Approval: " + stableId + " delta=" + delta + " new=" + next)
    return next
EndFunction

int Function ModApproval(Actor akActor, int delta) global
    if akActor == None
        Debug.Trace("RotM_Approval: None delta=" + delta + " new=0")
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        Debug.Trace("RotM_Approval: None delta=" + delta + " new=0 (no sid)")
        return 0
    endif
    return ModApprovalByStableId(sid, delta)
EndFunction

; Variant with the cause of the change. One line per change (C3 E1, D052):
;   RotM_Approval: <sid> delta=<n> cause=<event> now=<n>
int Function ModApprovalWithReasonByStableId(string stableId, int delta, string reason) global
    return ModApprovalWithReasonCore(stableId, delta, reason, None)
EndFunction

; Phase 12c E2 (D152, D154): with the actor known, the change also checks the band and shows the
; notice (RotM_Relation.AfterApprovalChange); with None (a caller that only has the id) it does not.
int Function ModApprovalWithReasonCore(string stableId, int delta, string reason, Actor akActor) global
    if stableId == ""
        Debug.Trace("RotM_Approval: " + stableId + " delta=" + delta + " cause=" + reason + " now=0 (empty sid)")
        return 0
    endif
    int before = GetApprovalByStableId(stableId)
    int next = AdjustApprovalByStableId(stableId, delta)
    Debug.Trace("RotM_Approval: " + stableId + " delta=" + delta + " cause=" + reason + " now=" + next)
    ; Phase 12c E1 (D143): the last 5 causes, for the panel of E2.
    RotM_Relation.PushCause(stableId, delta, reason)
    RotM_Relation.AfterApprovalChange(akActor, stableId, before, next, reason)
    return next
EndFunction

int Function ModApprovalWithReason(Actor akActor, int delta, string reason) global
    if akActor == None
        Debug.Trace("RotM_Approval: None delta=" + delta + " cause=" + reason + " now=0")
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        Debug.Trace("RotM_Approval: None delta=" + delta + " cause=" + reason + " now=0 (no sid)")
        return 0
    endif
    return ModApprovalWithReasonCore(sid, delta, reason, akActor)
EndFunction

; ---- helpers ----

bool Function HasApprovalByStableId(string stableId) global
    if stableId == ""
        return false
    endif
    string jKey = GetApprovalKeyForStableId(stableId)
    return StorageUtil.HasIntValue(None, jKey)
EndFunction

bool Function HasApproval(Actor akActor) global
    if akActor == None
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    return HasApprovalByStableId(sid)
EndFunction

bool Function ClearApprovalByStableId(string stableId) global
    if stableId == ""
        return false
    endif
    string jKey = GetApprovalKeyForStableId(stableId)
    bool ok = StorageUtil.UnsetIntValue(None, jKey)
    Debug.Trace("RotM_Approval: " + stableId + " clear ok=" + ok)
    return ok
EndFunction

bool Function ClearApproval(Actor akActor) global
    if akActor == None
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    return ClearApprovalByStableId(sid)
EndFunction

; ---- trace ----

Function TraceApproval(Actor akActor, string tag) global
    string sid = ""
    if akActor
        sid = RotM_Derive.GetStableIdentity(akActor)
    else
        sid = "None"
    endif
    int v = GetApproval(akActor)
    string name = "None"
    if akActor
        name = akActor.GetDisplayName()
        if name == ""
            ActorBase ab = akActor.GetActorBase()
            if ab
                name = ab.GetName()
            endif
        endif
    endif
    Debug.Trace("RotM_Approval: " + tag + " sid=" + sid + " name=" + name + " approval=" + v)
EndFunction

Function TraceApprovalByStableId(string stableId, string tag) global
    int v = GetApprovalByStableId(stableId)
    Debug.Trace("RotM_Approval: " + tag + " sid=" + stableId + " approval=" + v)
EndFunction

; ============================================================
; E2 - BG3-style rises and falls from vanilla events without polling
; ============================================================
; Two Story Manager events observable without a quest:
;   OnStoryPlayerGetsFavor -> +10 reason=favor_earned  (giving gold to a beggar / helping)
;   OnStoryCrimeGold       -> -15 reason=crime_gold    (crime with a bounty)
; No polling: a Quest script receives the event and applies it to all current followers.
; C3 E1 (D052): the event is NOT a broadcast. The Story Manager delivers OnStory* to a quest that IT
; starts, from a node (SMQN) under the event node. The .esl has two quests with this script
; (RotM_ApprovalFavorQuest under AFAV, RotM_ApprovalCrimeQuest under ADCR), without Start Game
; Enabled; each handler applies and calls Stop() so the next event can start the quest.
; The class (global) functions also work without a quest instance:
; the test can call ApplyFavorEarned / ApplyCrimeGold directly via CGF.
; ============================================================

; ---- deltas ----

int Function GetFavorDelta() global
    return ScaleDelta(10)
EndFunction

int Function GetCrimeDelta() global
    return ScaleDelta(-15)
EndFunction

; Phase 12 E2 (D128): the MCM scales the two deltas in percent; 100 (the default) is the literal.
; Rounds to the nearest whole point (a half rounds up).
int Function ScaleDelta(int aiBase) global
    int pct = RotM_Config.GetApprovalPct()
    if pct == 100
        return aiBase
    endif
    return Math.Floor((aiBase as float) * (pct as float) / 100.0 + 0.5)
EndFunction

string Function GetFavorReason() global
    return "favor_earned"
EndFunction

string Function GetCrimeReason() global
    return "crime_gold"
EndFunction

; ---- apply to all current followers ----

Function ApplyApprovalDeltaToFollowers(int delta, string reason) global
    Actor[] followers = RotM_Follower.GetFollowers()
    int i = 0
    while i < followers.Length
        Actor a = followers[i]
        if a
            int now = ModApprovalWithReason(a, delta, reason)
            if delta < 0
                RotM_Exit.CheckExitByApproval(a, now, reason)
            endif
            if delta != 0
                RotM_PlayerTalk.MarkShared(a, reason)
            endif
        endif
        i += 1
    endWhile
    Debug.Trace("RotM_Approval: apply delta=" + delta + " reason=" + reason + " followers=" + followers.Length)
EndFunction

Function ApplyFavorEarned() global
    ApplyApprovalDeltaToFollowers(GetFavorDelta(), GetFavorReason())
EndFunction

Function ApplyCrimeGold() global
    ApplyApprovalDeltaToFollowers(GetCrimeDelta(), GetCrimeReason())
EndFunction

; ---- Quest event handlers (instance, not global) ----

Event OnStoryPlayerGetsFavor(ObjectReference akActor)
    Debug.Trace("RotM_Approval: story event PlayerGetsFavor")
    ApplyFavorEarned()
    Stop()
EndEvent

; Probe, no delta: the AFAV node may be "Player Activate Actor" instead of favor (the sources
; disagree). Whichever Papyrus event arrives is named in the log.
Event OnStoryActivateActor(Location akLocation, ObjectReference akActor)
    Debug.Trace("RotM_Approval: story event ActivateActor (AFAV is not favor), no delta")
    Stop()
EndEvent

Event OnStoryCrimeGold(ObjectReference akVictim, ObjectReference akCriminal, Form akFaction, int aiGoldAmount, int aiCrime)
    Debug.Trace("RotM_Approval: story event CrimeGold gold=" + aiGoldAmount)
    ApplyCrimeGold()
    Stop()
EndEvent

; ---- test/helpers ----

Function TraceFollowersApproval(string tag) global
    Actor[] followers = RotM_Follower.GetFollowers()
    int i = 0
    while i < followers.Length
        Actor a = followers[i]
        if a
            string sid = RotM_Derive.GetStableIdentity(a)
            int v = GetApproval(a)
            string name = a.GetDisplayName()
            if name == ""
                ActorBase ab = a.GetActorBase()
                if ab
                    name = ab.GetName()
                endif
            endif
            Debug.Trace("RotM_Approval: " + tag + " [" + i + "] sid=" + sid + " name=" + name + " approval=" + v)
        else
            Debug.Trace("RotM_Approval: " + tag + " [" + i + "] None")
        endif
        i += 1
    endWhile
    Debug.Trace("RotM_Approval: " + tag + " followers=" + followers.Length)
EndFunction

; ============================================================
; E3 - loyal with low approval (D-24 / P-13)
; ============================================================
; A housecarl (PlayerHousecarlFaction 0x000A2C8D via RotM_Panel.IsHousecarl, D012) with low approval
; (e.g. -80) STAYS (IsFollower remains true, is not dismissed), but stops acting
; on its own: ShouldActAutonomously returns false when
; IsHousecarl && approval <= -50 (D-7 stub, Phase 5 - loot/buy/sell).
; GetApprovalResponse returns "amargo" when loyal+low (Phase 10 speech stub).
; Log: RotM_Approval: <stableId> housecarl=true approval=-80 shouldAct=false response=amargo
;
; Phase 8 E3 (D-11): the UNMET NEED is one of the INPUTS to this approval, not
; a separate gauge. `RotM_Needs.GetApprovalShift` returns 0/-5/-12/-25 according to the worst
; lack (complains/sad/angry) and it enters as an offset on the READ: the persisted
; approval does not change (no new delta is written), and the gate and the response use the
; EFFECTIVE approval (approval + needs). So the lack goes away when the follower is
; looked after, and there is no double counting. The log line gains `needs=` and `approvalEff=`.
; Without survival (RotM_Needs enabled=false) the offset is 0 and the line is identical to the one
; from before the phase - and it is the negative control of the criterion.
;
; D031: the booleans on this line (housecarl, shouldAct, isFollower) come from
; RotM_Panel.LogBool - literal fragment "=true"/"=false". string s = "true"
; does not keep the case (cached case-insensitive BSFixedString).
; ============================================================

string Function GetApprovalResponseByStableId(string stableId, bool isHousecarl, int approval) global
    if isHousecarl && approval <= -50
        return "amargo"
    endif
    return ""
EndFunction

string Function GetApprovalResponse(Actor akActor) global
    if akActor == None
        return ""
    endif
    bool isH = RotM_Panel.IsHousecarl(akActor)
    string sid = RotM_Derive.GetStableIdentity(akActor)
    int ap = GetApproval(akActor)
    int shift = GetNeedsShift(akActor)
    int eff = GetEffectiveApprovalByStableId(sid, ap, shift)
    return GetApprovalResponseByStableId(sid, isH, eff)
EndFunction

; ---- Phase 8 E3: the need as an INPUT (D-11) ----

; Offset coming from unmet needs: 0 (ok) / -5 (complains) / -12 (sad) /
; -25 (angry), and 0 when the module is inert (no survival), when the actor is not a
; follower or when it is looked after.
int Function GetNeedsShift(Actor akActor) global
    return RotM_Needs.GetApprovalShift(akActor)
EndFunction

string Function GetNeedsReason(Actor akActor) global
    return RotM_Needs.GetApprovalReason(akActor)
EndFunction

; EFFECTIVE approval = persisted + need, clamped to the same -100..100.
int Function GetEffectiveApprovalByStableId(string stableId, int approval, int needsShift) global
    if stableId == ""
        return approval
    endif
    return ClampApproval(approval + needsShift)
EndFunction

bool Function ShouldActAutonomouslyByStableId(string stableId, bool isHousecarl, int approval) global
    if stableId == ""
        return true
    endif
    if isHousecarl && approval <= -50
        return false
    endif
    return true
EndFunction

bool Function ShouldActAutonomously(Actor akActor) global
    if akActor == None
        return true
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return true
    endif
    bool isH = RotM_Panel.IsHousecarl(akActor)
    int ap = GetApproval(akActor)
    ; Phase 8 E3 (D-11): the lack enters HERE, on the read, not as a written delta.
    int shift = GetNeedsShift(akActor)
    int eff = GetEffectiveApprovalByStableId(sid, ap, shift)
    bool shouldAct = ShouldActAutonomouslyByStableId(sid, isH, eff)
    string resp = GetApprovalResponseByStableId(sid, isH, eff)
    string needReason = GetNeedsReason(akActor)
    if needReason == ""
        needReason = "none"
    endif
    Debug.Trace("RotM_Approval: " + sid + " housecarl" + RotM_Panel.LogBool(isH) + " approval=" + ap + " shouldAct" + RotM_Panel.LogBool(shouldAct) + " response=" + resp + " needs=" + shift + " needreason=" + needReason + " approvalEff=" + eff)
    return shouldAct
EndFunction

Function TraceE3(Actor akActor, string tag) global
    string sid = ""
    if akActor
        sid = RotM_Derive.GetStableIdentity(akActor)
    else
        sid = "None"
    endif
    bool isH = false
    if akActor
        isH = RotM_Panel.IsHousecarl(akActor)
    endif
    int ap = GetApproval(akActor)
    bool shouldAct = ShouldActAutonomously(akActor)
    string resp = GetApprovalResponse(akActor)
    bool isF = false
    if akActor
        isF = RotM_Follower.IsFollower(akActor)
    endif
    int shift = GetNeedsShift(akActor)
    string needReason = GetNeedsReason(akActor)
    if needReason == ""
        needReason = "none"
    endif
    Debug.Trace("RotM_Approval: " + tag + " sid=" + sid + " housecarl" + RotM_Panel.LogBool(isH) + " approval=" + ap + " shouldAct" + RotM_Panel.LogBool(shouldAct) + " response=" + resp + " isFollower" + RotM_Panel.LogBool(isF) + " needs=" + shift + " needreason=" + needReason + " approvalEff=" + GetEffectiveApprovalByStableId(sid, ap, shift))
EndFunction
