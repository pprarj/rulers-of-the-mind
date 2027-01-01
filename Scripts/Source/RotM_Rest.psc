Scriptname RotM_Rest extends Quest
{A hurt follower opens the conversation and sleeps the wound off (D259, D260, D261), then wakes up
and says whether the player waited (D262, D263, D264).}

; State per follower, in StorageUtil (ObjKey None, D044):
;   0 none, 1 waiting to talk, 2 walking to the player, 3 talking, 4 resting (going to bed; lying
;   once the key "lie" exists).
;   After a full rest: 5 the line is owed (catching up, or waiting its turn), 6 walking to the
;   player, 7 saying it. A follower in 5..7 follows and is available as any other.
; The key "after" says which line is owed (1 waited, 2 left the first time, 3 left again); taking
; it away is the claim to pay for it, so one rest pays once. "abandoned" counts the times this
; follower woke up alone.
; The key "rest" marks a live rest. RestEnd takes it away first, so a poll that was halfway through
; a hold can see that the rest ended and undo what it wrote.
; The conversation can open while a poll is halfway through its checks: a poll reads the state
; again right before it writes it (StillIn, D292).
; KeyList() holds every follower whose state is not 0. The quest polls only while that list or the
; list of hurt followers has someone, and holds the health of the loaded hurt ones (D267).
; A robbed follower opens the same conversation (D269): states 1..3 with the key "rob", its line
; picked by the robbed faction instead of the trait faction, and no bed.
; Recovered goods open a third one (D289): states 1..3 with the key "done", no bed. What is owed is
; kept apart, in KeyThanks() (RotM_Recover.OweThanks), so that it waits for a follower that is busy
; with another talk or resting, and survives a talk that is put aside.
; Every opening line is followed by an answer of the player (D290); no opening ends on its own.
; An NPC only sleeps in a bed that has no owner, their own or their faction's. While a follower rests,
; a bed that does not serve is made theirs (D271): "ownkind" (1 actor, 2 faction, 3 nobody) and "own"
; keep what is given back, and only while the owner is still the follower.
;
; Log lines:
;   RotM_Rest: talk queued|wait|walk|open|hold|kept|end sid=...
;   RotM_Rest: rest start|walk|bed|nolie|activate|lying|end sid=...
;   RotM_Rest: rest owner retake|back sid=...
;   RotM_Rest: rest wake|caught|catch|seek|talk walk|talk open|after|after cancel sid=...
;   RotM_Recover: recover thanks sid=<sid> boss=Yes|No line=conversation|loose|none delta=<n>
; D280, D281: the robbed talk asks whether to take the goods back; a trifle is one line and no
; answer (kind "cheap").

; ---- ids (rotm_rest.py writes the same ones) ----

int Function GetQuestLocalId() global
    return 0x843
EndFunction

int Function TraitFactionId() global
    return 0x844
EndFunction

int Function BedFactionId() global
    return 0x845
EndFunction

int Function OfferFactionId() global
    return 0x846
EndFunction

int Function GreetFactionId() global
    return 0x847
EndFunction

; The rank picks the line after a rest: (kind - 1) * 6 + trait row.
int Function WakeFactionId() global
    return 0x86B
EndFunction

int Function WakeTopicId() global
    return 0x86C
EndFunction

; The rank picks the line of a robbed follower (D269): the rows of "robbed".
int Function RobbedFactionId() global
    return 0x891
EndFunction

; Member while the choice about the stolen goods is open (D280); the rank picks the answer lines.
int Function PendingFactionId() global
    return 0x89C
EndFunction

; Say topics: one per row of the variants, from this id on.
int Function BountyTopicId() global
    return 0x89F
EndFunction

string Function BountyVariants() global
    return "-,greedy,proud,loyal"
EndFunction

int Function CheapTopicId() global
    return 0x8A7
EndFunction

string Function CheapVariants() global
    return "-,proud,cowardly,detached,honorable"
EndFunction

; The rank picks the opening line of the thanks (D289): the rows of "done".
int Function DoneFactionId() global
    return 0x8D8
EndFunction

; Member when the thief died: the answer that says so shows, its rank picking the reply line.
int Function BossFactionId() global
    return 0x8D9
EndFunction

; Aliases of the quest: 0 talker, 1..4 sleepers, 5..8 their beds.
int Function TalkerAlias() global
    return 0
EndFunction

int Function SleeperAlias() global
    return 1
EndFunction

int Function BedAlias() global
    return 5
EndFunction

int Function GetSlots() global
    return 4
EndFunction

; ---- numbers ----

float Function TalkRange() global
    return 2048.0
EndFunction

float Function BedRange() global
    return 2048.0
EndFunction

float Function NearRange() global
    return 4096.0
EndFunction

; Real seconds: the conversation did not open, the follower did not lie down.
float Function TalkSeconds() global
    return 180.0
EndFunction

float Function LieSeconds() global
    return 120.0
EndFunction

float Function RestHours() global
    return 8.0
EndFunction

; Real seconds per try, counted while within ActivateRange of the bed without lying (D278).
float Function TrySeconds() global
    return 8.0
EndFunction

float Function ActivateRange() global
    return 200.0
EndFunction

; Local x of the two sides of a bed the follower is put on before it is activated.
float Function SideOffset() global
    return 84.0
EndFunction

; Real seconds a hurt follower's conversation waits for a bed before it opens without one (D279).
float Function BedWaitSeconds() global
    return 10.0
EndFunction

; The "nolie" line: every so many real seconds, at most so many lines.
float Function NoLieSeconds() global
    return 15.0
EndFunction

int Function NoLieLines() global
    return 6
EndFunction

int Function RetakeLines() global
    return 5
EndFunction

; Real seconds the normal follow gets before the follower is moved behind the player.
float Function CatchSeconds() global
    return 60.0
EndFunction

; Game hours after which the follower is no longer moved.
float Function GiveUpHours() global
    return 24.0
EndFunction

float Function MoveBack() global
    return 600.0
EndFunction

; Indoors MoveBack() is often outside the room (D293).
float Function MoveBackInside() global
    return 100.0
EndFunction

; A moved follower farther than this, or this much higher or lower, is put on the player.
float Function MoveNear() global
    return 1000.0
EndFunction

float Function MoveHeight() global
    return 256.0
EndFunction

; Searches for the player per waking.
int Function SeekTries() global
    return 3
EndFunction

; ---- state ----

string Function KeyList() global
    return "RotM_rest:list"
EndFunction

string Function K(string asName, string asSid) global
    return "RotM_rest:" + asName + ":" + asSid
EndFunction

; Followers that still owe the thanks for their recovered goods (D289).
string Function KeyThanks() global
    return "RotM_rest:thanks"
EndFunction

int Function StateOf(string asSid) global
    return StorageUtil.GetIntValue(None, K("state", asSid), 0)
EndFunction

bool Function IsResting(Actor akActor) global
    if akActor == None
        return false
    endif
    return StateOf(RotM_Derive.GetStableIdentity(akActor)) == 4
EndFunction

bool Function IsLive(string asSid) global
    return StorageUtil.HasIntValue(None, K("rest", asSid))
EndFunction

Function SetState(Actor akActor, string asSid, int aiState) global
    if aiState == 0
        StorageUtil.UnsetIntValue(None, K("state", asSid))
        StorageUtil.FormListRemove(None, KeyList(), akActor, true)
    else
        StorageUtil.SetIntValue(None, K("state", asSid), aiState)
        StorageUtil.FormListAdd(None, KeyList(), akActor, false)
    endif
EndFunction

Form Function Local(int aiId) global
    string plugin = RotM_Exit.GetPluginFile()
    if !RotM_Derive.IsPluginPresent(plugin)
        return None
    endif
    return Game.GetFormFromFile(aiId, plugin)
EndFunction

Faction Function Fac(int aiId) global
    return Local(aiId) as Faction
EndFunction

ReferenceAlias Function AliasOf(int aiAlias) global
    Quest q = Local(GetQuestLocalId()) as Quest
    if q == None
        return None
    endif
    return q.GetAlias(aiAlias) as ReferenceAlias
EndFunction

Function Arm() global
    RotM_Rest q = Local(GetQuestLocalId()) as RotM_Rest
    if q != None
        q.RegisterForSingleUpdate(2.0)
    endif
EndFunction

; ---- the poll ----

; A second update can arrive while a long Tick runs: only one of them holds the health at a time.
bool holding = false

Event OnUpdate()
    bool loaded = false
    if !holding
        holding = true
        loaded = RotM_Recover.HoldHurt()
        holding = false
    endif
    Tick()
    if StorageUtil.FormListCount(None, KeyList()) > 0 || StorageUtil.FormListCount(None, KeyThanks()) > 0 || loaded
        RegisterForSingleUpdate(2.0)
    elseif StorageUtil.FormListCount(None, RotM_Recover.KeyHurt()) > 0
        RegisterForSingleUpdate(8.0)
    endif
EndEvent

Function Tick() global
    PromoteThanks()
    Form[] list = StorageUtil.FormListToArray(None, KeyList())
    ; One conversation at a time.
    bool talking = false
    int i = 0
    while i < list.Length
        Actor a = list[i] as Actor
        if a != None
            int st = StateOf(RotM_Derive.GetStableIdentity(a))
            talking = talking || st == 2 || st == 3 || st == 6 || st == 7
        endif
        i += 1
    endWhile
    i = 0
    while i < list.Length
        Actor a = list[i] as Actor
        if a == None
            StorageUtil.FormListRemove(None, KeyList(), list[i], true)
        else
            string sid = RotM_Derive.GetStableIdentity(a)
            int st = StateOf(sid)
            if st == 1 && !talking
                talking = TryOpen(a, sid)
            elseif st == 2
                TickWalk(a, sid)
            elseif st == 3
                if !UI.IsMenuOpen("Dialogue Menu") && StillIn(a, sid, 3)
                    Drop(a, sid, "closed")
                endif
            elseif st == 4
                TickRest(a, sid)
            elseif st == 5
                talking = TickAfter(a, sid, talking) || talking
            elseif st == 6
                TickAfterWalk(a, sid)
            elseif st == 7
                if !a.IsInDialogueWithPlayer() && !UI.IsMenuOpen("Dialogue Menu")
                    Finish(a, sid, "conversation")
                endif
            endif
        endif
        i += 1
    endWhile
    MarkOffers()
EndFunction

; ---- the conversation (D259) ----

; Owed after a contract that hurt. Once per contract: the caller asks once.
Function QueueTalk(Actor akActor) global
    if RotM_Recover.IsHurt(akActor)
        AddTalk(akActor, false)
    endif
EndFunction

; Owed after a contract that robbed, while its recover quest is open (D269), or for the one line
; about a trifle (D281).
Function QueueRobbed(Actor akActor) global
    if RotM_Recover.IsRobbedNow(akActor) || RotM_Recover.IsCheapOwed(akActor)
        AddTalk(akActor, true)
    endif
EndFunction

bool Function IsRobbedTalk(string asSid) global
    return StorageUtil.HasIntValue(None, K("rob", asSid))
EndFunction

bool Function IsCheapTalk(string asSid) global
    return StorageUtil.GetIntValue(None, K("rob", asSid), 0) == 2
EndFunction

Function AddTalk(Actor akActor, bool abRobbed) global
    string sid = RotM_Derive.GetStableIdentity(akActor)
    ; A wound or a robbery goes first; the thanks are asked for again after it.
    PutAsideThanks(akActor, sid)
    string later = "hurtnext"
    if abRobbed
        later = "robnext"
    endif
    if StateOf(sid) >= 5
        ; The line after the last rest comes first; this conversation is asked for when it is paid.
        StorageUtil.SetIntValue(None, K(later, sid), 1)
        Debug.Trace("RotM_Rest: talk later sid=" + sid + " state=" + StateOf(sid))
        return
    endif
    if StateOf(sid) != 0
        Debug.Trace("RotM_Rest: talk skip sid=" + sid + " state=" + StateOf(sid))
        StorageUtil.UnsetIntValue(None, RotM_Recover.KeyCheap(sid))
        return
    endif
    if abRobbed && RotM_Recover.IsCheapOwed(akActor)
        StorageUtil.SetIntValue(None, K("rob", sid), 2)
    elseif abRobbed
        StorageUtil.SetIntValue(None, K("rob", sid), 1)
    else
        StorageUtil.UnsetIntValue(None, K("rob", sid))
    endif
    int row = SetTalkRank(akActor, sid)
    if row < 0
        StorageUtil.UnsetIntValue(None, K("rob", sid))
        return
    endif
    StorageUtil.SetFloatValue(None, K("queued", sid), Utility.GetCurrentRealTime())
    StorageUtil.UnsetStringValue(None, K("why", sid))
    SetState(akActor, sid, 1)
    Debug.Trace("RotM_Rest: talk queued sid=" + sid + " row=" + row + " kind=" + TalkKind(sid))
    Arm()
EndFunction

string Function TalkKind(string asSid) global
    if IsDoneTalk(asSid)
        return "done"
    elseif IsCheapTalk(asSid)
        return "cheap"
    elseif IsRobbedTalk(asSid)
        return "robbed"
    endif
    return "injured"
EndFunction

int Function SetTalkRank(Actor akActor, string asSid) global
    if IsDoneTalk(asSid)
        return SetDoneRank(akActor, asSid)
    elseif IsRobbedTalk(asSid)
        return SetRobbedRank(akActor)
    endif
    return SetTraitRank(akActor)
EndFunction

; ---- the thanks for recovered goods (D289) ----

bool Function IsDoneTalk(string asSid) global
    return StorageUtil.HasIntValue(None, K("done", asSid))
EndFunction

; Out of the trait and robbed factions, whose opening lines come first in the topic. Drop gives a
; choice still pending its factions back.
int Function SetDoneRank(Actor akActor, string asSid) global
    Faction done = Fac(DoneFactionId())
    Faction boss = Fac(BossFactionId())
    if done == None || boss == None
        return -1
    endif
    Faction other = Fac(TraitFactionId())
    if other != None
        akActor.RemoveFromFaction(other)
    endif
    other = Fac(RobbedFactionId())
    if other != None
        akActor.RemoveFromFaction(other)
    endif
    if RotM_Recover.IsThankedBoss(asSid)
        akActor.AddToFaction(boss)
        akActor.SetFactionRank(boss, RotM_Recover.ThanksBountyRow(asSid))
    else
        akActor.RemoveFromFaction(boss)
    endif
    int row = RotM_Recover.ThanksDoneRow(asSid)
    akActor.AddToFaction(done)
    akActor.SetFactionRank(done, row)
    return row
EndFunction

; Owed followers that are free get their talk queued; a gone one gets none.
Function PromoteThanks() global
    Form[] list = StorageUtil.FormListToArray(None, KeyThanks())
    int i = 0
    while i < list.Length
        Actor a = list[i] as Actor
        if a == None
            StorageUtil.FormListRemove(None, KeyThanks(), list[i], true)
        else
            QueueThanks(a)
        endif
        i += 1
    endWhile
EndFunction

Function QueueThanks(Actor akActor) global
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if !RotM_Recover.IsThanksOwed(sid)
        StorageUtil.FormListRemove(None, KeyThanks(), akActor, true)
        return
    endif
    if StateOf(sid) != 0
        return
    endif
    string gone = RotM_Recover.GoneReason(akActor)
    if gone != ""
        RotM_Recover.PayThanks(akActor, sid, "none", gone)
        return
    endif
    StorageUtil.UnsetIntValue(None, K("rob", sid))
    StorageUtil.SetIntValue(None, K("done", sid), 1)
    int row = SetTalkRank(akActor, sid)
    if row < 0
        StorageUtil.UnsetIntValue(None, K("done", sid))
        RotM_Recover.PayThanks(akActor, sid, "none", "no_plugin")
        return
    endif
    StorageUtil.SetFloatValue(None, K("queued", sid), Utility.GetCurrentRealTime())
    StorageUtil.UnsetStringValue(None, K("why", sid))
    SetState(akActor, sid, 1)
    Debug.Trace("RotM_Rest: talk queued sid=" + sid + " row=" + row + " kind=" + TalkKind(sid))
    Arm()
EndFunction

; The thanks talk steps back for something else; they stay owed.
Function PutAsideThanks(Actor akActor, string asSid) global
    int st = StateOf(asSid)
    if IsDoneTalk(asSid) && st >= 1 && st <= 3
        Drop(akActor, asSid, "later")
    endif
EndFunction

; The thanks talk did not open in time: the same line, said on the spot when it can be heard. The
; approval changes either way.
Function LooseThanks(Actor akActor, string asSid) global
    ; Out of the list first: a poll that comes while the line is said must not queue it again.
    StorageUtil.FormListRemove(None, KeyThanks(), akActor, true)
    int row = RotM_Recover.ThanksDoneRow(asSid)
    Drop(akActor, asSid, "timeout")
    string line = "none"
    Topic tp = Local(RotM_Recover.LineBase("done") + row) as Topic
    if tp != None && RotM_Config.IsVoiceOn()
        if RotM_Recover.HearBlock(akActor, RotM_Recover.HearDistance()) == ""
            if RotM_Recover.Tell(akActor, tp) > 0
                line = "loose"
            endif
            akActor.ClearLookAt()
        endif
    endif
    RotM_Recover.PayThanks(akActor, asSid, line, "timeout")
EndFunction

; Out of the trait faction, so that no line of the hurt conversation can match.
int Function SetRobbedRank(Actor akActor) global
    Faction f = Fac(RobbedFactionId())
    Faction pending = Fac(PendingFactionId())
    if f == None || pending == None
        return -1
    endif
    string[] traits = RotM_API.GetTraits(akActor)
    int row = RotM_Recover.LineRow("robbed", traits)
    int rank = RotM_Recover.CoinRow("robbed", row)
    if IsCheapTalk(RotM_Derive.GetStableIdentity(akActor))
        ; The one-line greets sit at rank 10 and up: no answer goes with them.
        row = RotM_Recover.RowIn(CheapVariants(), traits)
        rank = 10 + row
        akActor.RemoveFromFaction(pending)
    else
        akActor.AddToFaction(pending)
        akActor.SetFactionRank(pending, row)
    endif
    Faction trait = Fac(TraitFactionId())
    if trait != None
        akActor.RemoveFromFaction(trait)
    endif
    akActor.AddToFaction(f)
    akActor.SetFactionRank(f, rank)
    return rank
EndFunction

; The rank picks the line: the rows of RotM_Recover.LineVariants("injured").
int Function SetTraitRank(Actor akActor) global
    Faction f = Fac(TraitFactionId())
    if f == None
        return -1
    endif
    int row = RotM_Recover.LineRow("injured", RotM_API.GetTraits(akActor))
    akActor.AddToFaction(f)
    akActor.SetFactionRank(f, row)
    return row
EndFunction

; Why the conversation cannot open now; "" when it can.
string Function Blocked(Actor akActor) global
    string gone = RotM_Recover.GoneReason(akActor)
    if gone != ""
        return gone
    endif
    Actor p = Game.GetPlayer()
    if Utility.IsInMenuMode() || UI.IsMenuOpen("Dialogue Menu")
        return "menu"
    elseif p.IsInCombat() || akActor.IsInCombat()
        return "combat"
    elseif p.IsOnMount()
        return "mounted"
    elseif p.GetSleepState() != 0
        return "player_sleep"
    elseif p.GetCurrentScene() != None || akActor.GetCurrentScene() != None
        return "scene"
    elseif !akActor.Is3DLoaded()
        return "no_3d"
    elseif akActor.IsBleedingOut()
        return "down"
    elseif akActor.GetDistance(p) > TalkRange()
        return "far"
    endif
    return ""
EndFunction

bool Function TalkTimedOut(string asSid) global
    return Utility.GetCurrentRealTime() - StorageUtil.GetFloatValue(None, K("queued", asSid), 0.0) >= TalkSeconds()
EndFunction

; True while the follower is still in aiState and is not talking with the player. Asked last,
; right before a write: the answer of the top of the poll is old by then.
bool Function StillIn(Actor akActor, string asSid, int aiState) global
    if akActor.IsInDialogueWithPlayer()
        return false
    endif
    int st = StateOf(asSid)
    if st != aiState
        Debug.Trace("RotM_Rest: talk kept sid=" + asSid + " want=" + aiState + " state=" + st)
        return false
    endif
    return true
EndFunction

; A dialogue menu while the follower walks may be their own conversation opening: the alias is
; left alone for one poll, and the next one decides.
bool Function MayBeOpening(string asSid, string asWhy) global
    if asWhy != "menu" || !UI.IsMenuOpen("Dialogue Menu")
        StorageUtil.UnsetIntValue(None, K("hold", asSid))
        return false
    endif
    if StorageUtil.HasIntValue(None, K("hold", asSid))
        return false
    endif
    StorageUtil.SetIntValue(None, K("hold", asSid), 1)
    Debug.Trace("RotM_Rest: talk hold sid=" + asSid)
    return true
EndFunction

bool Function TryOpen(Actor akActor, string asSid) global
    string why = Blocked(akActor)
    if why == "dead" || why == "excluded" || why == "dismissed"
        if StillIn(akActor, asSid, 1)
            Drop(akActor, asSid, why)
        endif
        return false
    endif
    bool rob = IsRobbedTalk(asSid)
    bool done = IsDoneTalk(asSid)
    if rob && !IsCheapTalk(asSid) && !RotM_Recover.IsRobbedNow(akActor)
        if StillIn(akActor, asSid, 1)
            Drop(akActor, asSid, "quest_closed")
        endif
        return false
    endif
    if TalkTimedOut(asSid)
        if StillIn(akActor, asSid, 1)
            GiveUp(akActor, asSid)
        endif
        return false
    endif
    if why != ""
        TraceWait(asSid, why)
        return false
    endif
    ReferenceAlias talker = AliasOf(TalkerAlias())
    Faction greet = Fac(GreetFactionId())
    Faction bedFac = Fac(BedFactionId())
    if talker == None || greet == None || bedFac == None
        if StillIn(akActor, asSid, 1)
            Drop(akActor, asSid, "no_plugin")
        endif
        return false
    endif
    ; The sleep answer shows only with a bed.
    ObjectReference bed = None
    if !rob && !done
        bed = FindBed(akActor)
        if bed == None && RotM_Recover.IsHurt(akActor)
            ; A bed just left is still busy for a moment: look again on each poll before opening
            ; without one (D279).
            float now = Utility.GetCurrentRealTime()
            float since = StorageUtil.GetFloatValue(None, K("bedwait", asSid), -1.0)
            if since < 0.0 || since > now
                StorageUtil.SetFloatValue(None, K("bedwait", asSid), now)
                return false
            elseif now - since < BedWaitSeconds()
                return false
            endif
            TraceNoBed(akActor, asSid)
        endif
    endif
    ; The search for a bed is slow: an answer may have started a rest with its own bed.
    if !StillIn(akActor, asSid, 1)
        return false
    endif
    StorageUtil.UnsetFloatValue(None, K("bedwait", asSid))
    if bed != None
        akActor.AddToFaction(bedFac)
        StorageUtil.SetFormValue(None, K("bed", asSid), bed)
    else
        akActor.RemoveFromFaction(bedFac)
        StorageUtil.UnsetFormValue(None, K("bed", asSid))
    endif
    SetTalkRank(akActor, asSid)
    StorageUtil.UnsetIntValue(None, K("hold", asSid))
    if !StillIn(akActor, asSid, 1)
        return false
    endif
    ; The state first: the greet cannot open before the faction and the alias.
    SetState(akActor, asSid, 2)
    akActor.AddToFaction(greet)
    talker.ForceRefTo(akActor)
    akActor.EvaluatePackage()
    Debug.Trace("RotM_Rest: talk walk sid=" + asSid + " bed=" + HasBed(bed) + " kind=" + TalkKind(asSid))
    return true
EndFunction

string Function HasBed(ObjectReference akBed) global
    if akBed == None
        return "none"
    endif
    return "" + akBed.GetFormID()
EndFunction

Function TraceWait(string asSid, string asWhy) global
    if StorageUtil.GetStringValue(None, K("why", asSid)) != asWhy
        StorageUtil.SetStringValue(None, K("why", asSid), asWhy)
        Debug.Trace("RotM_Rest: talk wait sid=" + asSid + " why=" + asWhy)
    endif
EndFunction

Function TickWalk(Actor akActor, string asSid) global
    if akActor.IsInDialogueWithPlayer()
        return
    endif
    string why = Blocked(akActor)
    if why == "dead" || why == "excluded" || why == "dismissed"
        if StillIn(akActor, asSid, 2)
            Drop(akActor, asSid, why)
        endif
    elseif MayBeOpening(asSid, why)
        return
    elseif IsRobbedTalk(asSid) && !IsCheapTalk(asSid) && !RotM_Recover.IsRobbedNow(akActor)
        if StillIn(akActor, asSid, 2)
            Drop(akActor, asSid, "quest_closed")
        endif
    elseif TalkTimedOut(asSid)
        if StillIn(akActor, asSid, 2)
            GiveUp(akActor, asSid)
        endif
    elseif why != ""
        ; Withdrawn, and asked again when it can open. The state first: a greet that opens now
        ; writes over it.
        if StillIn(akActor, asSid, 2)
            SetState(akActor, asSid, 1)
            CloseTalker(akActor)
            TraceWait(asSid, why)
        endif
    endif
EndFunction

; Not opened in time: the loose line of before, and the normal topic stays.
Function GiveUp(Actor akActor, string asSid) global
    if IsDoneTalk(asSid)
        LooseThanks(akActor, asSid)
        return
    endif
    Actor[] one = new Actor[1]
    string[] kind = new string[1]
    one[0] = akActor
    kind[0] = TalkKind(asSid)
    Drop(akActor, asSid, "timeout")
    if kind[0] == "cheap"
        RotM_Recover.SayFrom(akActor, asSid, "cheap", CheapTopicId(), CheapVariants())
    else
        RotM_Recover.SayWhenHeard(one, kind)
    endif
EndFunction

Function CloseTalker(Actor akActor) global
    ReferenceAlias talker = AliasOf(TalkerAlias())
    if talker != None && talker.GetActorReference() == akActor
        talker.Clear()
    endif
    Faction greet = Fac(GreetFactionId())
    if greet != None && akActor.IsInFaction(greet)
        akActor.RemoveFromFaction(greet)
        akActor.EvaluatePackage()
    endif
EndFunction

; A conversation that ends with no rest.
Function Drop(Actor akActor, string asSid, string asWhy) global
    CloseTalker(akActor)
    Faction bedFac = Fac(BedFactionId())
    if bedFac != None
        akActor.RemoveFromFaction(bedFac)
    endif
    Faction robbed = Fac(RobbedFactionId())
    if robbed != None
        akActor.RemoveFromFaction(robbed)
    endif
    Faction pending = Fac(PendingFactionId())
    if pending != None
        akActor.RemoveFromFaction(pending)
    endif
    bool done = StorageUtil.UnsetIntValue(None, K("done", asSid))
    if done
        Faction own = Fac(DoneFactionId())
        if own != None
            akActor.RemoveFromFaction(own)
        endif
        own = Fac(BossFactionId())
        if own != None
            akActor.RemoveFromFaction(own)
        endif
    endif
    ; A choice still open stays in the normal conversation (D280).
    RotM_Recover.MarkPending(akActor)
    if IsCheapTalk(asSid)
        StorageUtil.UnsetIntValue(None, RotM_Recover.KeyCheap(asSid))
    endif
    StorageUtil.UnsetIntValue(None, K("rob", asSid))
    StorageUtil.UnsetFormValue(None, K("bed", asSid))
    StorageUtil.UnsetFloatValue(None, K("queued", asSid))
    StorageUtil.UnsetStringValue(None, K("why", asSid))
    StorageUtil.UnsetFloatValue(None, K("bedwait", asSid))
    StorageUtil.UnsetIntValue(None, K("hold", asSid))
    SetState(akActor, asSid, 0)
    Debug.Trace("RotM_Rest: talk end sid=" + asSid + " why=" + asWhy)
    if done
        ; Closed, answered or not, pays; a gone follower settles with no talk. Any other end puts
        ; the talk aside and the next poll asks again. LooseThanks pays its own.
        if asWhy == "closed"
            RotM_Recover.PayThanks(akActor, asSid, "conversation", asWhy)
        elseif asWhy == "dead" || asWhy == "excluded" || asWhy == "dismissed" || asWhy == "left" || asWhy == "no_plugin"
            RotM_Recover.PayThanks(akActor, asSid, "none", asWhy)
        endif
    endif
EndFunction

; ---- the fragments of TIF__RotM_RestInfo ----

Function Opened(Actor akActor) global
    if akActor == None
        return
    endif
    Faction greet = Fac(GreetFactionId())
    if greet != None
        akActor.RemoveFromFaction(greet)
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    int st = StateOf(sid)
    if st == 1 || st == 2
        SetState(akActor, sid, 3)
        Debug.Trace("RotM_Rest: talk open sid=" + sid)
        Arm()
    elseif st == 5 || st == 6
        SetState(akActor, sid, 7)
        Debug.Trace("RotM_Rest: rest talk open sid=" + sid)
        Arm()
    endif
EndFunction

Function ChoseNotNow(Actor akActor) global
    if akActor == None
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    int st = StateOf(sid)
    if st >= 1 && st <= 3
        Drop(akActor, sid, "notnow")
    endif
EndFunction

; "Show me. We'll take it back." (D269, D280): from the conversation or from the normal topic.
Function ChoseShow(Actor akActor) global
    if akActor == None
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    int st = StateOf(sid)
    if st >= 1 && st <= 3 && IsRobbedTalk(sid)
        Drop(akActor, sid, "show")
    endif
    if RotM_Recover.IsRobbedNow(akActor)
        RotM_Recover.Accept()
    endif
EndFunction

; "It's not worth the trouble. Let it go." (D280). A quest of an older save stays open.
Function ChoseRefuse(Actor akActor) global
    if akActor == None
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    int st = StateOf(sid)
    if st >= 1 && st <= 3 && IsRobbedTalk(sid)
        Drop(akActor, sid, "refused")
    endif
    if RotM_Recover.IsRobbedNow(akActor)
        RotM_Recover.Refuse("refused")
    endif
EndFunction

; From the conversation or from the normal topic.
Function ChoseSleep(Actor akActor) global
    if !RotM_Recover.IsHurt(akActor)
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    PutAsideThanks(akActor, sid)
    int st = StateOf(sid)
    if st == 4
        return
    endif
    if st >= 5
        Finish(akActor, sid, "rest_again")
        if RotM_Recover.GoneReason(akActor) != ""
            return
        endif
        st = StateOf(sid)
    endif
    ObjectReference bed = None
    if st > 0
        bed = StorageUtil.GetFormValue(None, K("bed", sid)) as ObjectReference
    endif
    if bed == None
        bed = FindBed(akActor)
    endif
    int slot = FreeSlot()
    if bed == None || slot < 0
        if bed == None
            TraceNoBed(akActor, sid)
        endif
        Debug.Trace("RotM_Rest: rest refused sid=" + sid + " bed=" + HasBed(bed) + " slot=" + slot)
        if st > 0
            Drop(akActor, sid, "no_rest")
        endif
        return
    endif
    CloseTalker(akActor)
    Faction offer = Fac(OfferFactionId())
    if offer != None
        akActor.RemoveFromFaction(offer)
    endif
    StorageUtil.UnsetFloatValue(None, K("queued", sid))
    StorageUtil.UnsetStringValue(None, K("why", sid))
    StorageUtil.SetFormValue(None, K("bed", sid), bed)
    StorageUtil.SetIntValue(None, K("slot", sid), slot + 1)
    StorageUtil.SetIntValue(None, K("filled", sid), 0)
    StorageUtil.SetFloatValue(None, K("told", sid), Utility.GetCurrentGameTime())
    StorageUtil.UnsetFloatValue(None, K("lie", sid))
    ClearBedWatch(sid)
    ClearTries(sid)
    StorageUtil.UnsetIntValue(None, K("retakes", sid))
    StorageUtil.SetIntValue(None, K("rest", sid), 1)
    SetState(akActor, sid, 4)
    Debug.Trace("RotM_Rest: rest start sid=" + sid + " bed=" + HasBed(bed) + " slot=" + slot)
    Arm()
EndFunction

; ---- the bed ----

int Function FreeSlot() global
    Form[] list = StorageUtil.FormListToArray(None, KeyList())
    int slot = 0
    while slot < GetSlots()
        bool used = false
        int i = 0
        while i < list.Length
            Actor a = list[i] as Actor
            if a != None && StorageUtil.GetIntValue(None, K("slot", RotM_Derive.GetStableIdentity(a)), 0) == slot + 1
                used = true
            endif
            i += 1
        endWhile
        if !used
            return slot
        endif
        slot += 1
    endWhile
    return -1
EndFunction

bool Function IsTaken(ObjectReference akBed, Actor akFor) global
    Form[] list = StorageUtil.FormListToArray(None, KeyList())
    int i = 0
    while i < list.Length
        Actor a = list[i] as Actor
        if a != None && a != akFor
            string sid = RotM_Derive.GetStableIdentity(a)
            if StateOf(sid) == 4 && StorageUtil.GetFormValue(None, K("bed", sid)) == akBed as Form
                return true
            endif
        endif
        i += 1
    endWhile
    return false
EndFunction

; Nobody's, the player's, the follower's, or a faction of theirs. The cell owns what the bed does not.
bool Function MayUse(Actor akActor, ObjectReference akBed) global
    ActorBase who = akBed.GetActorOwner()
    Faction fac = akBed.GetFactionOwner()
    if who == None && fac == None
        Cell c = akBed.GetParentCell()
        if c != None
            who = c.GetActorOwner()
            fac = c.GetFactionOwner()
        endif
    endif
    if who != None
        return who == Game.GetPlayer().GetActorBase() || who == akActor.GetActorBase()
    endif
    if fac != None
        return fac == Game.GetFormFromFile(0x00000DB1, "Skyrim.esm") as Faction || akActor.IsInFaction(fac)
    endif
    return true
EndFunction

; Furniture type 3 = bed, form type 40 = furniture.
bool Function IsBed(ObjectReference akRef) global
    if akRef == None || akRef.IsDisabled() || !akRef.Is3DLoaded()
        return false
    endif
    Furniture base = akRef.GetBaseObject() as Furniture
    return base != None && PO3_SKSEFunctions.GetFurnitureType(base) == 3
EndFunction

; The nearest free bed the follower may use, akSkip aside. A bed nobody has taken comes first; one
; that is only reserved (not occupied) counts when there is no other: the follower's own reservation
; stays on a bed after they leave it (D279).
ObjectReference Function FindBed(Actor akActor, ObjectReference akSkip = None) global
    if akActor == None || !akActor.Is3DLoaded()
        return None
    endif
    ObjectReference[] found = PO3_SKSEFunctions.FindAllReferencesOfFormType(akActor, 40, BedRange())
    ObjectReference best = None
    ObjectReference held = None
    float bestAt = BedRange() + 1.0
    float heldAt = BedRange() + 1.0
    int i = 0
    while i < found.Length
        ObjectReference r = found[i]
        if r != akSkip && IsBed(r)
            if !r.IsFurnitureInUse(true) && !IsTaken(r, akActor) && MayUse(akActor, r)
                float d = akActor.GetDistance(r)
                if !r.IsFurnitureInUse()
                    if d < bestAt
                        best = r
                        bestAt = d
                    endif
                elseif d < heldAt
                    held = r
                    heldAt = d
                endif
            endif
        endif
        i += 1
    endWhile
    if best == None
        return held
    endif
    return best
EndFunction

; Why no bed was accepted: one line, written again only when the counts change.
Function TraceNoBed(Actor akActor, string asSid) global
    if akActor == None || !akActor.Is3DLoaded()
        return
    endif
    ObjectReference[] found = PO3_SKSEFunctions.FindAllReferencesOfFormType(akActor, 40, BedRange())
    int seen = 0
    int inUse = 0
    int owned = 0
    int taken = 0
    int i = 0
    while i < found.Length
        ObjectReference r = found[i]
        if IsBed(r)
            seen += 1
            if r.IsFurnitureInUse(true)
                inUse += 1
            elseif IsTaken(r, akActor)
                taken += 1
            elseif !MayUse(akActor, r)
                owned += 1
            endif
        endif
        i += 1
    endWhile
    string why = "seen=" + seen + " why=inuse:" + inUse + ",owner:" + owned + ",taken:" + taken
    if StorageUtil.GetStringValue(None, K("nobed", asSid)) != why
        StorageUtil.SetStringValue(None, K("nobed", asSid), why)
        Debug.Trace("RotM_Rest: talk bed none sid=" + asSid + " " + why)
    endif
EndFunction

; The normal topic "You should get some rest now." while hurt, out of combat and near a bed.
Function MarkOffers() global
    Faction offer = Fac(OfferFactionId())
    if offer == None
        return
    endif
    int i = StorageUtil.FormListCount(None, RotM_Recover.KeyHurt()) - 1
    while i >= 0
        Actor a = StorageUtil.FormListGet(None, RotM_Recover.KeyHurt(), i) as Actor
        if a != None
            string sid = RotM_Derive.GetStableIdentity(a)
            bool want = StateOf(sid) == 0 && RotM_Recover.GoneReason(a) == "" && a.Is3DLoaded() && !a.IsInCombat()
            if want && FindBed(a) == None
                want = false
                TraceNoBed(a, sid)
            elseif want
                StorageUtil.UnsetStringValue(None, K("nobed", sid))
            endif
            if want && !a.IsInFaction(offer)
                SetTraitRank(a)
                a.AddToFaction(offer)
                Debug.Trace("RotM_Rest: talk offer sid=" + sid + " on=yes")
            elseif !want && a.IsInFaction(offer)
                a.RemoveFromFaction(offer)
                Debug.Trace("RotM_Rest: talk offer sid=" + sid + " on=no")
            endif
        endif
        i -= 1
    endWhile
EndFunction

; ---- the owner of the bed (D271) ----

string Function OwnerText(ObjectReference akBed) global
    if akBed == None
        return "no_bed"
    endif
    ActorBase who = akBed.GetActorOwner()
    if who != None
        return "actor:" + who.GetFormID()
    endif
    Faction fac = akBed.GetFactionOwner()
    if fac != None
        return "faction:" + fac.GetFormID()
    endif
    return "none"
EndFunction

; True when the sleep package cannot use the bed as it is. The cell owns what the bed does not.
bool Function NeedsOwner(Actor akActor, ObjectReference akBed) global
    ActorBase who = akBed.GetActorOwner()
    Faction fac = akBed.GetFactionOwner()
    if who == None && fac == None
        Cell c = akBed.GetParentCell()
        if c != None
            who = c.GetActorOwner()
            fac = c.GetFactionOwner()
        endif
    endif
    if who != None
        return who != akActor.GetActorBase()
    endif
    if fac != None
        return fac == Game.GetFormFromFile(0x00000DB1, "Skyrim.esm") as Faction || !akActor.IsInFaction(fac)
    endif
    return false
EndFunction

Function SetOwner(ObjectReference akBed, int aiKind, Form akWas) global
    if aiKind == 2
        akBed.SetFactionOwner(akWas as Faction)
        return
    endif
    if aiKind == 1
        akBed.SetActorOwner(akWas as ActorBase)
        return
    endif
    ; Nobody's: read back, and clear it the other way if the actor owner stayed.
    akBed.SetActorOwner(None)
    if akBed.GetActorOwner() != None
        akBed.SetFactionOwner(None)
    endif
EndFunction

; Run when the follower is sent to bed and on every poll of the rest. Makes the bed the follower's
; when it does not serve them, and takes it back after another mod writes a new owner (a rented bed
; is given to the player again): the new owner is then what is given back.
Function KeepBed(Actor akActor, string asSid) global
    ObjectReference bed = StorageUtil.GetFormValue(None, K("bed", asSid)) as ObjectReference
    if bed == None || !IsLive(asSid)
        return
    endif
    ActorBase me = akActor.GetActorBase()
    ActorBase who = bed.GetActorOwner()
    if who == me
        return
    endif
    bool held = StorageUtil.GetIntValue(None, K("ownkind", asSid), 0) != 0
    if !held && !NeedsOwner(akActor, bed)
        return
    endif
    Faction fac = bed.GetFactionOwner()
    ; A second poll may have written between the two reads: the next one looks again.
    if bed.GetActorOwner() != who
        return
    endif
    int kind = 3
    Form was = None
    if who != None
        kind = 1
        was = who
    elseif fac != None
        kind = 2
        was = fac
    endif
    string from = OwnerText(bed)
    StorageUtil.SetFormValue(None, K("own", asSid), was)
    StorageUtil.SetIntValue(None, K("ownkind", asSid), kind)
    bed.SetActorOwner(me)
    if !IsLive(asSid)
        ; The rest ended while the owner was being written: give it back from here.
        SetOwner(bed, kind, was)
        StorageUtil.UnsetIntValue(None, K("ownkind", asSid))
        StorageUtil.UnsetFormValue(None, K("own", asSid))
        Debug.Trace("RotM_Rest: rest owner back sid=" + asSid + " to=" + from + " read=" + OwnerText(bed) + " undone=ended")
        return
    endif
    if held && StorageUtil.AdjustIntValue(None, K("retakes", asSid), 1) <= RetakeLines()
        Debug.Trace("RotM_Rest: rest owner retake sid=" + asSid + " from=" + from)
    endif
EndFunction

; Before the bed alias is cleared (the alias keeps the reference reachable). Nothing is written when
; the owner is no longer the follower.
Function GiveBed(Actor akActor, string asSid) global
    int kind = StorageUtil.GetIntValue(None, K("ownkind", asSid), 0)
    if kind == 0
        return
    endif
    ObjectReference bed = StorageUtil.GetFormValue(None, K("bed", asSid)) as ObjectReference
    Form was = StorageUtil.GetFormValue(None, K("own", asSid))
    StorageUtil.UnsetIntValue(None, K("ownkind", asSid))
    StorageUtil.UnsetFormValue(None, K("own", asSid))
    if bed == None
        Debug.Trace("RotM_Rest: rest owner back sid=" + asSid + " to=lost read=no_bed")
        return
    endif
    if bed.GetActorOwner() != akActor.GetActorBase()
        Debug.Trace("RotM_Rest: rest owner back sid=" + asSid + " to=kept read=" + OwnerText(bed))
        return
    endif
    string to = "none"
    if kind == 1 && was != None
        to = "actor:" + was.GetFormID()
    elseif kind == 2 && was != None
        to = "faction:" + was.GetFormID()
    endif
    SetOwner(bed, kind, was)
    Debug.Trace("RotM_Rest: rest owner back sid=" + asSid + " to=" + to + " read=" + OwnerText(bed))
EndFunction

; ---- the walk to the bed ----

Function ClearBedWatch(string asSid) global
    StorageUtil.UnsetFloatValue(None, K("near", asSid))
    StorageUtil.UnsetIntValue(None, K("nolie", asSid))
EndFunction

Function ClearTries(string asSid) global
    StorageUtil.UnsetIntValue(None, K("side", asSid))
    StorageUtil.UnsetIntValue(None, K("other", asSid))
    StorageUtil.UnsetIntValue(None, K("tries", asSid))
    StorageUtil.UnsetStringValue(None, K("via", asSid))
    StorageUtil.UnsetIntValue(None, K("resit", asSid))
    ClearBackSpot(asSid)
EndFunction

Function ClearBackSpot(string asSid) global
    StorageUtil.UnsetFloatValue(None, K("backx", asSid))
    StorageUtil.UnsetFloatValue(None, K("backy", asSid))
    StorageUtil.UnsetFloatValue(None, K("backz", asSid))
EndFunction

; Where the follower is, in the bed's own x and y, as "x,y". Z angle is clockwise from north.
string Function LocalText(ObjectReference akBed, Actor akActor) global
    float a = akBed.GetAngleZ()
    float wx = akActor.GetPositionX() - akBed.GetPositionX()
    float wy = akActor.GetPositionY() - akBed.GetPositionY()
    float lx = wx * Math.Cos(a) - wy * Math.Sin(a)
    float ly = wx * Math.Sin(a) + wy * Math.Cos(a)
    return (lx as int) + "," + (ly as int)
EndFunction

; A follower that stops beside a bed they cannot enter from there: its left side, then its right
; side, then one other free bed the same way, then the floor beside it (D278). One try per step,
; each after TrySeconds near the bed.
Function TryBed(Actor akActor, string asSid) global
    if akActor.IsInDialogueWithPlayer() || !akActor.Is3DLoaded()
        return
    endif
    ObjectReference bed = StorageUtil.GetFormValue(None, K("bed", asSid)) as ObjectReference
    if bed == None || !bed.Is3DLoaded()
        return
    endif
    if akActor.GetDistance(bed) >= ActivateRange()
        StorageUtil.UnsetFloatValue(None, K("near", asSid))
        return
    endif
    float now = Utility.GetCurrentRealTime()
    float since = StorageUtil.GetFloatValue(None, K("near", asSid), -1.0)
    if since < 0.0 || since > now
        StorageUtil.SetFloatValue(None, K("near", asSid), now)
        return
    elseif now - since < TrySeconds()
        return
    endif
    StorageUtil.UnsetFloatValue(None, K("near", asSid))
    int side = StorageUtil.GetIntValue(None, K("side", asSid), 0)
    if side < 2
        TrySide(akActor, asSid, bed, side)
    elseif StorageUtil.HasIntValue(None, K("other", asSid)) || !SwitchBed(akActor, asSid, bed)
        SitDown(akActor, asSid, "floor")
    endif
EndFunction

; Side 0 is local -x (the left), side 1 local +x. The follower is put there, facing the bed, and the
; bed is activated for them. Where they stood is kept, to put them back if nothing works.
Function TrySide(Actor akActor, string asSid, ObjectReference akBed, int aiSide) global
    float lx = -SideOffset()
    float turn = 90.0
    string via = "left"
    if aiSide == 1
        lx = SideOffset()
        turn = -90.0
        via = "right"
    endif
    if StorageUtil.HasIntValue(None, K("other", asSid))
        via = "other"
    endif
    if !StorageUtil.HasFloatValue(None, K("backx", asSid))
        StorageUtil.SetFloatValue(None, K("backx", asSid), akActor.GetPositionX())
        StorageUtil.SetFloatValue(None, K("backy", asSid), akActor.GetPositionY())
        StorageUtil.SetFloatValue(None, K("backz", asSid), akActor.GetPositionZ())
    endif
    StorageUtil.SetIntValue(None, K("side", asSid), aiSide + 1)
    StorageUtil.SetStringValue(None, K("via", asSid), via)
    int n = StorageUtil.AdjustIntValue(None, K("tries", asSid), 1)
    if !IsLive(asSid)
        return
    endif
    float a = akBed.GetAngleZ()
    akActor.SetPosition(akBed.GetPositionX() + lx * Math.Cos(a), akBed.GetPositionY() - lx * Math.Sin(a), akBed.GetPositionZ())
    akActor.SetAngle(0.0, 0.0, a + turn)
    string spot = LocalText(akBed, akActor)
    bool ret = akBed.Activate(akActor)
    Debug.Trace("RotM_Rest: rest try sid=" + asSid + " n=" + n + " via=" + via + " local=" + spot + " ret=" + ret + " sleep=" + akActor.GetSleepState())
EndFunction

; One other free bed, walked to by the same package. False when there is none.
bool Function SwitchBed(Actor akActor, string asSid, ObjectReference akOld) global
    StorageUtil.SetIntValue(None, K("other", asSid), 1)
    int slot = StorageUtil.GetIntValue(None, K("slot", asSid), 0) - 1
    ReferenceAlias where = None
    if slot >= 0
        where = AliasOf(BedAlias() + slot)
    endif
    ObjectReference bed = FindBed(akActor, akOld)
    if bed == None || where == None || !IsLive(asSid)
        return false
    endif
    GiveBed(akActor, asSid)
    StorageUtil.SetFormValue(None, K("bed", asSid), bed)
    StorageUtil.SetIntValue(None, K("side", asSid), 0)
    ClearBackSpot(asSid)
    KeepBed(akActor, asSid)
    where.ForceRefTo(bed)
    if !IsLive(asSid)
        where.Clear()
        return true
    endif
    akActor.EvaluatePackage()
    Debug.Trace("RotM_Rest: rest bed sid=" + asSid + " bed=" + HasBed(bed) + " via=other owner_now=" + OwnerText(bed))
    return true
EndFunction

; The last way: sit on the floor beside the bed, and the hours count from here.
Function SitDown(Actor akActor, string asSid, string asHow) global
    if !IsLive(asSid)
        return
    endif
    ObjectReference bed = StorageUtil.GetFormValue(None, K("bed", asSid)) as ObjectReference
    if akActor.Is3DLoaded() && StorageUtil.HasFloatValue(None, K("backx", asSid))
        float x = StorageUtil.GetFloatValue(None, K("backx", asSid))
        float y = StorageUtil.GetFloatValue(None, K("backy", asSid))
        float z = StorageUtil.GetFloatValue(None, K("backz", asSid))
        akActor.SetPosition(x, y, z)
    endif
    int n = StorageUtil.AdjustIntValue(None, K("tries", asSid), 1)
    StorageUtil.SetIntValue(None, K("floor", asSid), 1)
    Sit(akActor)
    string spot = "none"
    if bed != None
        spot = LocalText(bed, akActor)
    endif
    Debug.Trace("RotM_Rest: rest try sid=" + asSid + " n=" + n + " via=floor local=" + spot + " ret=TRUE sleep=" + akActor.GetSleepState())
    LieDown(akActor, asSid, asHow)
    if !IsLive(asSid)
        Stand(akActor, asSid)
    endif
EndFunction

; The vanilla cross-legged sit (IdleSitCrossLeggedEnter). Without 3D it is done when it loads.
Function Sit(Actor akActor) global
    if akActor == None || !akActor.Is3DLoaded()
        return
    endif
    akActor.SetDontMove(true)
    Debug.SendAnimationEvent(akActor, "IdleSitCrossLeggedEnter")
EndFunction

; Every end of a rest goes through here: up from the floor and free to move.
Function Stand(Actor akActor, string asSid) global
    if !StorageUtil.UnsetIntValue(None, K("floor", asSid))
        return
    endif
    akActor.SetDontMove(false)
    if akActor.Is3DLoaded() && !akActor.IsDead()
        Debug.SendAnimationEvent(akActor, "IdleForceDefaultState")
    endif
EndFunction

; The idle does not survive a conversation, an unload or a game load: sit again when it can.
Function KeepSeated(Actor akActor, string asSid) global
    if !StorageUtil.HasIntValue(None, K("floor", asSid))
        return
    endif
    if !akActor.Is3DLoaded() || akActor.IsInDialogueWithPlayer()
        StorageUtil.SetIntValue(None, K("resit", asSid), 1)
    elseif StorageUtil.UnsetIntValue(None, K("resit", asSid))
        Sit(akActor)
    endif
EndFunction

; Why the follower is not lying yet: read by whoever looks at the log of a failed rest.
Function TraceNoLie(Actor akActor, string asSid) global
    int count = StorageUtil.GetIntValue(None, K("nolie", asSid), 0)
    if count >= NoLieLines()
        return
    endif
    float secs = Utility.GetCurrentRealTime() - StorageUtil.GetFloatValue(None, K("walk", asSid), 0.0)
    if secs < (count + 1) * NoLieSeconds()
        return
    endif
    StorageUtil.SetIntValue(None, K("nolie", asSid), count + 1)
    ObjectReference bed = StorageUtil.GetFormValue(None, K("bed", asSid)) as ObjectReference
    int dist = -1
    bool inUse = false
    if bed != None
        dist = akActor.GetDistance(bed) as int
        inUse = bed.IsFurnitureInUse()
    endif
    Package running = akActor.GetCurrentPackage()
    int pkg = 0
    if running != None
        pkg = running.GetFormID()
    endif
    Debug.Trace("RotM_Rest: rest nolie sid=" + asSid + " secs=" + (secs as int) + " dist=" + dist + " pkg=" + pkg + " sleep=" + akActor.GetSleepState() + " inuse=" + inUse + " owner=" + OwnerText(bed))
EndFunction

; ---- the rest (D260) ----

Function TickRest(Actor akActor, string asSid) global
    if StorageUtil.HasFloatValue(None, K("lie", asSid))
        TickSleep(akActor, asSid)
    else
        TickGoToBed(akActor, asSid)
    endif
EndFunction

Function TickGoToBed(Actor akActor, string asSid) global
    string gone = RotM_Recover.GoneReason(akActor)
    if gone != ""
        EndRest(akActor, gone)
        return
    endif
    if akActor.IsInCombat()
        EndRest(akActor, "combat")
        return
    endif
    ; Eight hours since told: the player slept or waited before the follower was seen lying.
    if HoursSince(StorageUtil.GetFloatValue(None, K("told", asSid), 0.0)) >= RestHours()
        EndRest(akActor, "slept")
        return
    endif
    if StorageUtil.GetIntValue(None, K("filled", asSid), 0) == 0
        if !akActor.IsInDialogueWithPlayer()
            SendToBed(akActor, asSid)
        endif
        return
    endif
    HoldWait(akActor, asSid)
    KeepBed(akActor, asSid)
    if akActor.GetSleepState() >= 3
        ; The way in that worked: "asleep" when the package did it alone.
        LieDown(akActor, asSid, StorageUtil.GetStringValue(None, K("via", asSid), "asleep"))
    elseif Utility.GetCurrentRealTime() - StorageUtil.GetFloatValue(None, K("walk", asSid), 0.0) >= LieSeconds()
        SitDown(akActor, asSid, "timeout")
    else
        TraceNoLie(akActor, asSid)
        TryBed(akActor, asSid)
    endif
EndFunction

; WaitingForPlayer is kept and set to HeldWait (D244): the follow packages, the door and the fast
; travel then leave the follower where it is.
Function SendToBed(Actor akActor, string asSid) global
    int slot = StorageUtil.GetIntValue(None, K("slot", asSid), 0) - 1
    ObjectReference bed = StorageUtil.GetFormValue(None, K("bed", asSid)) as ObjectReference
    ReferenceAlias sleeper = None
    ReferenceAlias where = None
    if slot >= 0
        sleeper = AliasOf(SleeperAlias() + slot)
        where = AliasOf(BedAlias() + slot)
    endif
    if bed == None || sleeper == None || where == None
        EndRest(akActor, "no_bed")
        return
    endif
    float back = akActor.GetActorValue("WaitingForPlayer")
    StorageUtil.SetFloatValue(None, K("wfp", asSid), back)
    HoldWait(akActor, asSid)
    ; The owner is settled before the package can look for the bed.
    string ownerWas = OwnerText(bed)
    KeepBed(akActor, asSid)
    Debug.Trace("RotM_Rest: rest bed sid=" + asSid + " bed=" + HasBed(bed) + " owner_was=" + ownerWas + " owner_now=" + OwnerText(bed))
    where.ForceRefTo(bed)
    sleeper.ForceRefTo(akActor)
    StorageUtil.SetIntValue(None, K("filled", asSid), 1)
    StorageUtil.SetFloatValue(None, K("walk", asSid), Utility.GetCurrentRealTime())
    if !IsLive(asSid)
        ; The rest ended while the aliases were being filled: give them back.
        sleeper.Clear()
        where.Clear()
        StorageUtil.UnsetIntValue(None, K("filled", asSid))
        StorageUtil.UnsetFloatValue(None, K("walk", asSid))
        ; A rest end that ran before "filled" was written left the wait in place, and the value
        ; to give back may have been stored after it.
        if akActor.GetActorValue("WaitingForPlayer") == RotM_Capture.HeldWait()
            akActor.SetActorValue("WaitingForPlayer", back)
        endif
        StorageUtil.UnsetFloatValue(None, K("wfp", asSid))
        akActor.EvaluatePackage()
        Debug.Trace("RotM_Rest: rest walk sid=" + asSid + " undone=ended")
        return
    endif
    akActor.EvaluatePackage()
    Debug.Trace("RotM_Rest: rest walk sid=" + asSid + " wait=" + akActor.GetActorValue("WaitingForPlayer"))
EndFunction

; A hit or a night of the player can end the rest while this runs, so the live mark is read again
; after the write. The value to give back is read before the first check, while it still exists.
Function HoldWait(Actor akActor, string asSid) global
    float back = StorageUtil.GetFloatValue(None, K("wfp", asSid), 0.0)
    if !IsLive(asSid) || akActor.GetActorValue("WaitingForPlayer") == RotM_Capture.HeldWait()
        return
    endif
    akActor.SetActorValue("WaitingForPlayer", RotM_Capture.HeldWait())
    if !IsLive(asSid)
        akActor.SetActorValue("WaitingForPlayer", back)
        akActor.EvaluatePackage()
        Debug.Trace("RotM_Rest: rest hold sid=" + asSid + " undone=ended")
    endif
EndFunction

Function LieDown(Actor akActor, string asSid, string asHow) global
    if !IsLive(asSid)
        return
    endif
    StorageUtil.SetFloatValue(None, K("lie", asSid), Utility.GetCurrentGameTime())
    Debug.Trace("RotM_Rest: rest lying sid=" + asSid + " how=" + asHow)
EndFunction

float Function HoursSince(float afGameDays) global
    return (Utility.GetCurrentGameTime() - afGameDays) * 24.0
EndFunction

Function TickSleep(Actor akActor, string asSid) global
    string gone = RotM_Recover.GoneReason(akActor)
    if gone != ""
        EndRest(akActor, gone)
    elseif akActor.IsInCombat()
        EndRest(akActor, "combat")
    elseif HoursSince(StorageUtil.GetFloatValue(None, K("lie", asSid), 0.0)) >= RestHours()
        EndRest(akActor, "slept")
    else
        HoldWait(akActor, asSid)
        KeepBed(akActor, asSid)
        KeepSeated(akActor, asSid)
    endif
EndFunction

; Hit, in combat or dead, seen by the sleeper alias.
Function Disturbed(Actor akActor, string asReason) global
    if akActor != None && IsResting(akActor)
        EndRest(akActor, asReason)
    endif
EndFunction

bool Function IsNear(Actor akActor) global
    Actor p = Game.GetPlayer()
    Cell here = p.GetParentCell()
    if here != None && akActor.GetParentCell() == here
        return true
    endif
    WorldSpace w = p.GetWorldSpace()
    return w != None && akActor.GetWorldSpace() == w && akActor.GetDistance(p) <= NearRange()
EndFunction

Function EndRest(Actor akActor, string asReason) global
    RestEnd(akActor, asReason, IsNear(akActor))
EndFunction

; The one way out of a rest. "slept" heals, counts as the follower's sleep and is followed by what
; they say on waking; nothing else is, and no other end is the player's fault. abPlayerSlept: the
; player's own sleep ended it, and its hours already went to every follower (RotM_Needs).
Function RestEnd(Actor akActor, string asReason, bool abNear, bool abPlayerSlept = false) global
    string sid = RotM_Derive.GetStableIdentity(akActor)
    ; One end per rest: whoever takes the mark away does it.
    if !StorageUtil.UnsetIntValue(None, K("rest", sid))
        return
    endif
    GiveBed(akActor, sid)
    ClearBedWatch(sid)
    Stand(akActor, sid)
    ClearTries(sid)
    StorageUtil.UnsetIntValue(None, K("retakes", sid))
    int slot = StorageUtil.GetIntValue(None, K("slot", sid), 0) - 1
    if slot >= 0 && StorageUtil.GetIntValue(None, K("filled", sid), 0) == 1
        ReferenceAlias sleeper = AliasOf(SleeperAlias() + slot)
        ReferenceAlias where = AliasOf(BedAlias() + slot)
        if sleeper != None
            sleeper.Clear()
        endif
        if where != None
            where.Clear()
        endif
        if akActor.GetActorValue("WaitingForPlayer") == RotM_Capture.HeldWait()
            akActor.SetActorValue("WaitingForPlayer", StorageUtil.GetFloatValue(None, K("wfp", sid), 0.0))
        endif
    endif
    Faction bedFac = Fac(BedFactionId())
    if bedFac != None
        akActor.RemoveFromFaction(bedFac)
    endif
    StorageUtil.UnsetIntValue(None, K("slot", sid))
    StorageUtil.UnsetIntValue(None, K("filled", sid))
    StorageUtil.UnsetFormValue(None, K("bed", sid))
    StorageUtil.UnsetFloatValue(None, K("wfp", sid))
    StorageUtil.UnsetFloatValue(None, K("told", sid))
    StorageUtil.UnsetFloatValue(None, K("walk", sid))
    StorageUtil.UnsetFloatValue(None, K("lie", sid))
    SetState(akActor, sid, 0)
    int near = 0
    if abNear
        near = 1
    endif
    akActor.EvaluatePackage()
    Debug.Trace("RotM_Rest: rest end sid=" + sid + " reason=" + asReason + " near=" + near)
    if asReason == "slept"
        RotM_Recover.HealFor(akActor, "slept")
        if !abPlayerSlept
            RotM_Needs.SleepByStableId(sid, RestHours())
        endif
        Wake(akActor, sid, abNear)
    endif
EndFunction

; ---- after waking (D262, D263, D264) ----

; abNear: the player was there when the rest ended. If not, the count rises and the follower
; follows again, wherever they were told to stay before.
Function Wake(Actor akActor, string asSid, bool abNear) global
    Faction wakeFac = Fac(WakeFactionId())
    if wakeFac == None || RotM_Recover.GoneReason(akActor) != ""
        return
    endif
    int kind = 1
    int count = StorageUtil.GetIntValue(None, K("abandoned", asSid), 0)
    if !abNear
        count = StorageUtil.AdjustIntValue(None, K("abandoned", asSid), 1)
        kind = 3
        if count == 1
            kind = 2
        endif
    endif
    ; One row picks both the line and the number.
    int row = RotM_Recover.LineRow("injured", RotM_API.GetTraits(akActor))
    ; Out of the trait faction, so that no line of before the rest can match.
    Faction trait = Fac(TraitFactionId())
    if trait != None
        akActor.RemoveFromFaction(trait)
    endif
    akActor.AddToFaction(wakeFac)
    akActor.SetFactionRank(wakeFac, (kind - 1) * 6 + row)
    float now = Utility.GetCurrentRealTime()
    StorageUtil.SetIntValue(None, K("after", asSid), kind)
    StorageUtil.SetIntValue(None, K("row", asSid), row)
    StorageUtil.SetFloatValue(None, K("woke", asSid), Utility.GetCurrentGameTime())
    StorageUtil.SetFloatValue(None, K("walk", asSid), now)
    if abNear
        StorageUtil.SetFloatValue(None, K("since", asSid), now)
    else
        akActor.SetActorValue("WaitingForPlayer", 0.0)
    endif
    SetState(akActor, asSid, 5)
    akActor.EvaluatePackage()
    Debug.Trace("RotM_Rest: rest wake sid=" + asSid + " kind=" + kind + " row=" + row + " count=" + count)
    Arm()
EndFunction

; State 5. "since" exists once the follower reached the player: from then the line has TalkSeconds
; to be said in a conversation. True when a conversation was opened now.
bool Function TickAfter(Actor akActor, string asSid, bool abBusy) global
    string gone = RotM_Recover.GoneReason(akActor)
    if gone != ""
        Cancel(akActor, asSid, gone)
        return false
    endif
    if !StorageUtil.HasIntValue(None, K("after", asSid))
        return false
    endif
    if !StorageUtil.HasFloatValue(None, K("since", asSid))
        if HasArrived(akActor)
            StorageUtil.SetFloatValue(None, K("since", asSid), Utility.GetCurrentRealTime())
            Debug.Trace("RotM_Rest: rest caught sid=" + asSid + " dist=" + (akActor.GetDistance(Game.GetPlayer()) as int))
        else
            CatchUp(akActor, asSid)
        endif
        return false
    endif
    if LineLate(asSid)
        if StillIn(akActor, asSid, 5)
            LooseLine(akActor, asSid)
        endif
        return false
    endif
    if abBusy
        return false
    endif
    string why = Blocked(akActor)
    if SeekAgain(akActor, asSid, why)
        return false
    endif
    ReferenceAlias talker = AliasOf(TalkerAlias())
    Faction greet = Fac(GreetFactionId())
    if why != "" || talker == None || greet == None
        TraceWait(asSid, why)
        return false
    endif
    StorageUtil.UnsetIntValue(None, K("hold", asSid))
    if !StillIn(akActor, asSid, 5)
        return false
    endif
    SetState(akActor, asSid, 6)
    akActor.AddToFaction(greet)
    talker.ForceRefTo(akActor)
    akActor.EvaluatePackage()
    Debug.Trace("RotM_Rest: rest talk walk sid=" + asSid)
    return true
EndFunction

Function TickAfterWalk(Actor akActor, string asSid) global
    if akActor.IsInDialogueWithPlayer()
        return
    endif
    string why = Blocked(akActor)
    if why == "dead" || why == "excluded" || why == "dismissed"
        if StillIn(akActor, asSid, 6)
            Cancel(akActor, asSid, why)
        endif
    elseif MayBeOpening(asSid, why)
        return
    elseif LineLate(asSid)
        if StillIn(akActor, asSid, 6)
            LooseLine(akActor, asSid)
        endif
    elseif why != ""
        if StillIn(akActor, asSid, 6)
            SetState(akActor, asSid, 5)
            CloseTalker(akActor)
            TraceWait(asSid, why)
        endif
    endif
EndFunction

; The follower reached the player and is gone again: the search starts over (D293), at most
; SeekTries() searches per waking. After that the line is paid as before.
bool Function SeekAgain(Actor akActor, string asSid, string asWhy) global
    if asWhy != "far" && asWhy != "no_3d"
        return false
    endif
    int n = StorageUtil.GetIntValue(None, K("seek", asSid), 0)
    if n >= SeekTries() || StorageUtil.HasIntValue(None, K("gaveup", asSid))
        return false
    endif
    StorageUtil.SetIntValue(None, K("seek", asSid), n + 1)
    StorageUtil.UnsetFloatValue(None, K("since", asSid))
    StorageUtil.SetFloatValue(None, K("walk", asSid), Utility.GetCurrentRealTime())
    Debug.Trace("RotM_Rest: rest seek sid=" + asSid + " why=" + asWhy + " try=" + (n + 1))
    return true
EndFunction

bool Function LineLate(string asSid) global
    return Utility.GetCurrentRealTime() - StorageUtil.GetFloatValue(None, K("since", asSid), 0.0) >= TalkSeconds()
EndFunction

bool Function HasArrived(Actor akActor) global
    return akActor.Is3DLoaded() && IsNear(akActor) && akActor.GetDistance(Game.GetPlayer()) <= TalkRange()
EndFunction

; The normal follow goes first. After CatchSeconds the follower is moved to the player (behind
; them, closer indoors); after GiveUpHours no longer, and the line waits for the next meeting.
Function CatchUp(Actor akActor, string asSid) global
    if StorageUtil.HasIntValue(None, K("gaveup", asSid))
        return
    endif
    if HoursSince(StorageUtil.GetFloatValue(None, K("woke", asSid), 0.0)) >= GiveUpHours()
        StorageUtil.SetIntValue(None, K("gaveup", asSid), 1)
        Debug.Trace("RotM_Rest: rest catch sid=" + asSid + " gaveup=day")
        return
    endif
    ; A search is running: the one the waking started counts too.
    int n = StorageUtil.GetIntValue(None, K("seek", asSid), 0)
    if n == 0
        n = 1
        StorageUtil.SetIntValue(None, K("seek", asSid), n)
    endif
    float now = Utility.GetCurrentRealTime()
    if now - StorageUtil.GetFloatValue(None, K("walk", asSid), 0.0) < CatchSeconds()
        return
    endif
    string why = MoveBlock(akActor)
    if why != ""
        TraceWait(asSid, why)
        return
    endif
    ; Before the move, which waits: a second poll must not move them again.
    StorageUtil.SetFloatValue(None, K("walk", asSid), now)
    string how = MoveBehind(akActor, asSid)
    Actor p = Game.GetPlayer()
    int inside = 0
    if IsIndoors()
        inside = 1
    endif
    int dz = (akActor.GetPositionZ() - p.GetPositionZ()) as int
    Debug.Trace("RotM_Rest: rest catch sid=" + asSid + " moved=" + how + " dist=" + (akActor.GetDistance(p) as int) + " in=" + inside + " dz=" + dz + " try=" + n)
EndFunction

; Why the follower is not moved now; "" when they can be.
string Function MoveBlock(Actor akActor) global
    Actor p = Game.GetPlayer()
    if Utility.IsInMenuMode() || UI.IsMenuOpen("Dialogue Menu")
        return "menu"
    elseif p.IsInCombat() || akActor.IsInCombat()
        return "combat"
    elseif p.GetCurrentScene() != None || akActor.GetCurrentScene() != None
        return "scene"
    elseif p.GetSleepState() != 0
        return "player_sleep"
    elseif p.IsOnMount()
        return "mounted"
    elseif p.IsArrested() || !Game.IsMovementControlsEnabled()
        return "held"
    elseif RotM_Capture.IsCaptive(akActor)
        return "captive"
    elseif akActor.IsBleedingOut()
        return "down"
    endif
    return ""
EndFunction

bool Function IsIndoors() global
    Cell here = Game.GetPlayer().GetParentCell()
    return here != None && here.IsInterior()
EndFunction

; "behind", or "onplayer" when the first place did not serve: the follower is then put where the
; player is, and their package makes room.
string Function MoveBehind(Actor akActor, string asSid) global
    Actor p = Game.GetPlayer()
    float back = MoveBack()
    if IsIndoors()
        back = MoveBackInside()
    endif
    float facing = p.GetAngleZ()
    akActor.MoveTo(p, -back * Math.Sin(facing), -back * Math.Cos(facing), 0.0, false)
    PO3_SKSEFunctions.MoveToNearestNavmeshLocation(akActor)
    akActor.EvaluatePackage()
    if LandedNear(akActor) || StateOf(asSid) != 5
        return "behind"
    endif
    akActor.MoveTo(p, 0.0, 0.0, 0.0, false)
    akActor.EvaluatePackage()
    return "onplayer"
EndFunction

; Read once the 3D is in and a fall has had time to show.
bool Function LandedNear(Actor akActor) global
    int i = 0
    while !akActor.Is3DLoaded() && i < 20
        Utility.Wait(0.1)
        i += 1
    endWhile
    Utility.Wait(1.0)
    if !akActor.Is3DLoaded()
        return false
    endif
    Actor p = Game.GetPlayer()
    return akActor.GetDistance(p) < MoveNear() && Math.abs(akActor.GetPositionZ() - p.GetPositionZ()) < MoveHeight()
EndFunction

; The conversation did not open in time: the same line, said on the spot when it can be heard. The
; approval changes either way.
Function LooseLine(Actor akActor, string asSid) global
    CloseTalker(akActor)
    int kind = StorageUtil.GetIntValue(None, K("after", asSid), 0)
    if !StorageUtil.UnsetIntValue(None, K("after", asSid))
        return
    endif
    string line = "none"
    Topic tp = Local(WakeTopicId()) as Topic
    if tp != None && RotM_Config.IsVoiceOn()
        if RotM_Recover.HearBlock(akActor, RotM_Recover.HearDistance()) == ""
            if RotM_Recover.Tell(akActor, tp) > 0
                line = "loose"
            endif
            akActor.ClearLookAt()
        endif
    endif
    Pay(akActor, asSid, kind, line)
EndFunction

Function Finish(Actor akActor, string asSid, string asLine) global
    int kind = StorageUtil.GetIntValue(None, K("after", asSid), 0)
    if !StorageUtil.UnsetIntValue(None, K("after", asSid))
        return
    endif
    Pay(akActor, asSid, kind, asLine)
EndFunction

; The line is over: the approval changes, and only then the follower may leave over it.
Function Pay(Actor akActor, string asSid, int aiKind, string asLine) global
    int row = StorageUtil.GetIntValue(None, K("row", asSid), 0)
    bool hurtNext = StorageUtil.UnsetIntValue(None, K("hurtnext", asSid))
    bool robNext = StorageUtil.UnsetIntValue(None, K("robnext", asSid))
    ClearAfter(akActor, asSid)
    int delta = AfterDelta(aiKind, row)
    string cause = "rest_left"
    if aiKind == 1
        cause = "rest_waited"
    endif
    Debug.Trace("RotM_Rest: rest after sid=" + asSid + " kind=" + aiKind + " row=" + row + " delta=" + delta + " line=" + asLine)
    if delta != 0
        int now = RotM_Approval.ModApprovalWithReason(akActor, delta, cause)
        if delta < 0
            RotM_Exit.CheckExitByApproval(akActor, now, cause)
        endif
    endif
    if hurtNext && RotM_Recover.GoneReason(akActor) == ""
        QueueTalk(akActor)
    endif
    if robNext && RotM_Recover.GoneReason(akActor) == ""
        QueueRobbed(akActor)
    endif
EndFunction

; Waited +5. Left alone: nothing the first time; then by the trait row of the line (1 proud,
; 2 cowardly, 3 reckless, 4 brave).
int Function AfterDelta(int aiKind, int aiRow) global
    if aiKind == 1
        return 5
    elseif aiKind == 2
        return 0
    elseif aiRow == 1 || aiRow == 2
        return -15
    elseif aiRow == 3 || aiRow == 4
        return -5
    endif
    return -10
EndFunction

Function ClearAfter(Actor akActor, string asSid) global
    CloseTalker(akActor)
    Faction wakeFac = Fac(WakeFactionId())
    if wakeFac != None
        akActor.RemoveFromFaction(wakeFac)
    endif
    StorageUtil.UnsetIntValue(None, K("after", asSid))
    StorageUtil.UnsetIntValue(None, K("row", asSid))
    StorageUtil.UnsetIntValue(None, K("gaveup", asSid))
    StorageUtil.UnsetIntValue(None, K("seek", asSid))
    StorageUtil.UnsetIntValue(None, K("hold", asSid))
    StorageUtil.UnsetFloatValue(None, K("since", asSid))
    StorageUtil.UnsetFloatValue(None, K("walk", asSid))
    StorageUtil.UnsetFloatValue(None, K("woke", asSid))
    StorageUtil.UnsetStringValue(None, K("why", asSid))
    SetState(akActor, asSid, 0)
EndFunction

; Gone before the line was said: nothing is said and nothing changes.
Function Cancel(Actor akActor, string asSid, string asWhy) global
    StorageUtil.UnsetIntValue(None, K("hurtnext", asSid))
    StorageUtil.UnsetIntValue(None, K("robnext", asSid))
    ClearAfter(akActor, asSid)
    if asWhy == "dead" || asWhy == "excluded"
        StorageUtil.UnsetIntValue(None, K("abandoned", asSid))
    endif
    Debug.Trace("RotM_Rest: rest after cancel sid=" + asSid + " why=" + asWhy)
EndFunction

; ---- hooks ----

; The follower left the bond or died (RotM_Contract.ReleaseFor), or the wound was healed
; (RotM_Recover.HealAt).
Function Release(Actor akActor, string asReason) global
    if akActor == None
        return
    endif
    Faction offer = Fac(OfferFactionId())
    if offer != None
        akActor.RemoveFromFaction(offer)
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    ; The count goes with the bond; a dismissal that can be undone keeps it.
    if asReason == "dead" || asReason == "excluded" || asReason == "left"
        StorageUtil.UnsetIntValue(None, K("abandoned", sid))
    endif
    bool gone = asReason == "dead" || asReason == "excluded" || asReason == "left" || asReason == "dismissed"
    int st = StateOf(sid)
    if IsDoneTalk(sid)
        ; A healed wound leaves the thanks talk alone.
        if gone && st >= 1 && st <= 3
            Drop(akActor, sid, asReason)
        endif
    elseif st == 4
        EndRest(akActor, asReason)
    elseif st >= 5
        ; A healed wound does not take the line away; only the follower being gone does.
        if asReason == "dead" || asReason == "excluded" || asReason == "left" || asReason == "dismissed"
            Cancel(akActor, sid, asReason)
        endif
    elseif st > 0
        Drop(akActor, sid, asReason)
    endif
    ; Gone before the thanks: no talk.
    if gone
        RotM_Recover.PayThanks(akActor, sid, "none", asReason)
    endif
EndFunction

; An uninterrupted sleep of the player, however short: what is owed to be said goes away (the wound
; heals, D229), and a rest ends as slept, lying or still on the way to bed (D272).
Function OnPlayerSlept() global
    Form[] list = StorageUtil.FormListToArray(None, KeyList())
    int i = 0
    while i < list.Length
        Actor a = list[i] as Actor
        if a != None
            string sid = RotM_Derive.GetStableIdentity(a)
            int st = StateOf(sid)
            if st >= 1 && st <= 3
                Drop(a, sid, "player_slept")
            elseif st == 4
                string gone = RotM_Recover.GoneReason(a)
                if gone != ""
                    EndRest(a, gone)
                else
                    RestEnd(a, "slept", IsNear(a), true)
                endif
            endif
        endif
        i += 1
    endWhile
EndFunction

; A follower held with no rest and no captivity to hold it goes back to following (load only).
Function FreeHeld(Actor akActor) global
    if akActor == None || akActor.GetActorValue("WaitingForPlayer") != RotM_Capture.HeldWait()
        return
    endif
    if IsResting(akActor) || RotM_Capture.IsCaptive(akActor)
        return
    endif
    akActor.SetActorValue("WaitingForPlayer", 0.0)
    akActor.EvaluatePackage()
    Debug.Trace("RotM_Rest: wait freed sid=" + RotM_Derive.GetStableIdentity(akActor))
EndFunction

Function FreeAllHeld() global
    Actor[] fol = RotM_Follower.GetFollowers()
    int i = 0
    while i < fol.Length
        FreeHeld(fol[i])
        i += 1
    endWhile
    ; A hurt follower left far away may not be listed as a follower now.
    i = StorageUtil.FormListCount(None, RotM_Recover.KeyHurt()) - 1
    while i >= 0
        FreeHeld(StorageUtil.FormListGet(None, RotM_Recover.KeyHurt(), i) as Actor)
        i -= 1
    endWhile
EndFunction

; On load: the real-time clocks start over (they do not survive a game launch).
Function Resume() global
    Form[] list = StorageUtil.FormListToArray(None, KeyList())
    float now = Utility.GetCurrentRealTime()
    int i = 0
    while i < list.Length
        Actor a = list[i] as Actor
        if a != None
            string sid = RotM_Derive.GetStableIdentity(a)
            int st = StateOf(sid)
            if st >= 1 && st <= 3
                StorageUtil.SetFloatValue(None, K("queued", sid), now)
            elseif st == 4
                StorageUtil.SetFloatValue(None, K("walk", sid), now)
                ; The poll looks at the bed's owner again (a rest begun without it gets it there).
                ClearBedWatch(sid)
                if StorageUtil.HasIntValue(None, K("floor", sid))
                    StorageUtil.SetIntValue(None, K("resit", sid), 1)
                endif
            elseif st >= 5
                StorageUtil.SetFloatValue(None, K("walk", sid), now)
                if StorageUtil.HasFloatValue(None, K("since", sid))
                    StorageUtil.SetFloatValue(None, K("since", sid), now)
                endif
                if st >= 6
                    ; A conversation does not survive a load: the line is still owed.
                    CloseTalker(a)
                    SetState(a, sid, 5)
                endif
            endif
            Debug.Trace("RotM_Rest: talk resume sid=" + sid + " state=" + st)
        endif
        i += 1
    endWhile
    FreeAllHeld()
    ; D267: the game setting is not in the save.
    RotM_Recover.SyncHealBonus("load")
    if list.Length > 0 || StorageUtil.FormListCount(None, KeyThanks()) > 0 || StorageUtil.FormListCount(None, RotM_Recover.KeyHurt()) > 0
        Arm()
    endif
EndFunction

; ---- test entry ----

; Hurts every follower now and opens the conversation, with no hall and no sleep.
Function TestHurtNow() global
    Actor[] fol = RotM_Follower.GetFollowers()
    int i = 0
    while i < fol.Length
        string sid = RotM_Derive.GetStableIdentity(fol[i])
        if !RotM_Recover.IsHurt(fol[i])
            RotM_Recover.Injure(fol[i], sid, -1)
        endif
        Debug.Trace("RotM_Rest: talk test sid=" + sid)
        QueueTalk(fol[i])
        i += 1
    endWhile
    if fol.Length == 0
        Debug.Trace("RotM_Rest: talk test sid= followers=0")
    endif
EndFunction
