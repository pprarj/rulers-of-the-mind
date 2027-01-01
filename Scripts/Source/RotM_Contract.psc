Scriptname RotM_Contract Hidden
; Rulers of the Mind - followers take Adventurers of Tamriel contracts while the player sleeps
; (Phase 15 E2 to E4; design D200, D201; D220-D226, D227-D234, D235-D242).
;
; Simulated (D201): the follower never leaves the world. When the player wakes from a sleep that was
; not interrupted, near a guild hall, each follower may take one combat offer from that hall's board
; (AoT_Api.ClaimOffer through RotM_AoT) and its outcome is drawn at once.
;   success      AoT_Api.SettleClaim(id, true): the guild pays the follower (gold into its inventory,
;                points under the actor); the gold also counts as earned in the wallet; one message.
;   failure      a second draw picks the kind (D228): hurt, robbed or captured. Hurt and robbed
;                settle the claim as a failure at once (D233) and live in RotM_Recover. Captured
;                (D235) marks the claim captured and hands it to RotM_Capture, which settles it
;                as a failure when the capture ends (rescued, expired or cut).
; A claim never expires on its own (AoT contract), so every claim RotM makes is in one list and
; every way out of it settles it as a failure: the follower dead, gone from the group, excluded
; (D209), or the guild mod removed (D225).
;
; Without Adventurers of Tamriel nothing here runs and nothing is logged: every entry point returns
; first on RotM_AoT.IsPresent(), and RotM_AoT is the only script that names AoT_Api (D220).
;
; Observable (Papyrus.0.log):
;   RotM_Contract: sleep armed by=aot | shared=needs
;   RotM_Contract: contract skip reason=off|interrupted|no_hall|no_follower [hall=<h>]
;   RotM_Contract: offers ready hall=<h> n=<m> ms=<milliseconds>
;   RotM_Contract: draw hall=<h> followers=<n> offers=<m> test=<0|1|2> prep=yes|no|reread ms=<milliseconds>
;   RotM_Contract: contract skip sid=<sid> reason=resting|claim_open|interval|no_offer [since=<days>]
;   RotM_Contract: contract pass sid=<sid> want=<pct> roll=<n>
;   RotM_Contract: contract refused sid=<sid> id=<id> code=<code> [reread=yes]
;   RotM_Contract: contract claimed sid=<sid> id=<id> band=<b> gold=<g> want=<pct> chance=<pct> roll=<n> outcome=success|fail
;   RotM_Contract: contract settled sid=<sid> id=<id> outcome=success gold=<g> points=<p> total=<t> code=<c>
;   RotM_Contract: contract robbed fallback sid=<sid> id=<id> reason=no_spot|no_quest|quest_busy|nothing|quest_start
;   RotM_Contract: contract captured fallback sid=<sid> id=<id> reason=protected who=<w>|no_humanoid|no_spot|no_quest|quest_busy|refused code=<c>|quest_start|no_actor
;   RotM_Contract: contract skip sid=<sid> reason=no_humanoid test=5
;   RotM_Contract: contract outcome=injured|robbed|captured sid=<sid> id=<id> weights=<i>/<r>/<c> roll=<n> test=<t>
;   RotM_Contract: contract held sid=<sid> id=<id> outcome=captured
;   RotM_Contract: contract settled sid=<sid> id=<id> outcome=injured|robbed code=<c>
;   RotM_Contract: claim released sid=<sid> id=<id> reason=dead|left|dismissed|excluded|stale code=<c>
;   RotM_Contract: claim dropped id=<id> reason=aot_removed

; ---- keys (StorageUtil, ObjKey None) ----

string Function KeyClaims() global
    return "RotM_aot:claims"
EndFunction

string Function KeyActors() global
    return "RotM_aot:actors"
EndFunction

string Function KeyOutcome(int aiId) global
    return "RotM_aot:outcome:" + aiId
EndFunction

string Function KeyLast(string asSid) global
    return "RotM_aot:last:" + asSid
EndFunction

; D226: the test key. 0 (absent) = normal play; 1 = every eligible follower takes an offer and
; succeeds; 2 = takes one and fails (kind drawn); D228: 3 = fails hurt, 4 = fails robbed, 5 = fails
; captured. Written only by the test harness (StorageUtil, never the console); the hall and the
; open-claim rules still apply, the interval between two contracts does not. Visible in the draw line.
string Function KeyTestForce() global
    return "RotM_aot:testforce"
EndFunction

int Function GetTestForce() global
    return StorageUtil.GetIntValue(None, KeyTestForce(), 0)
EndFunction

; ---- the sleep hook (D221) ----

; The quest 0x801 receives the sleep events (RotM_MealBoot). RotM_Needs arms it for survival;
; this arms it also for the contracts, so a game with the guild mod and no survival mod still gets
; OnSleepStop. abArmed: the needs already registered the quest. Returns true when sleep is armed.
bool Function ArmSleep(Quest akQuest, bool abArmed) global
    if !RotM_AoT.IsPresent()
        return abArmed
    endif
    if abArmed
        Debug.Trace("RotM_Contract: sleep armed shared=needs")
        return true
    endif
    if akQuest == None || !RotM_Config.IsContractsOn()
        return false
    endif
    akQuest.RegisterForSleep()
    Debug.Trace("RotM_Contract: sleep armed by=aot")
    return true
EndFunction

; The MCM switched the contracts option: register or release the quest at once, keeping the
; registration the needs hold.
Function ApplyContractsOption() global
    if !RotM_AoT.IsPresent()
        return
    endif
    Quest q = None
    if RotM_Derive.IsPluginPresent(RotM_Exit.GetPluginFile())
        q = Game.GetFormFromFile(RotM_Exit.GetExitQuestFormId(), RotM_Exit.GetPluginFile()) as Quest
    endif
    if q == None
        return
    endif
    bool needs = RotM_Needs.IsEnabled()
    if RotM_Config.IsContractsOn()
        ArmSleep(q, needs)
    elseif !needs
        q.UnregisterForSleep()
        Debug.Trace("RotM_Contract: sleep released by=aot")
    endif
EndFunction

; ---- the board read at sleep start (D252) ----
; Reading the board is the slow part of the wake-up (the guild walks every board list), so it is
; done while the player sleeps. Nothing is drawn, claimed or changed until the player wakes, so an
; interrupted sleep leaves no trace.

string Function KeyPrep(string asName) global
    return "RotM_aot:prep:" + asName
EndFunction

Function ClearPrep() global
    StorageUtil.IntListClear(None, KeyPrep("offers"))
    StorageUtil.UnsetIntValue(None, KeyPrep("wanted"))
    StorageUtil.UnsetIntValue(None, KeyPrep("ready"))
    StorageUtil.UnsetIntValue(None, KeyPrep("fromprep"))
    StorageUtil.UnsetIntValue(None, KeyPrep("hall"))
    StorageUtil.UnsetFormValue(None, KeyPrep("cell"))
    StorageUtil.UnsetFloatValue(None, KeyPrep("at"))
    StorageUtil.UnsetFloatValue(None, KeyPrep("busy"))
EndFunction

; Called by OnSleepStart: true when the board is to be read now.
bool Function WantPrep() global
    ClearPrep()
    if !RotM_AoT.IsPresent() || !RotM_Config.IsContractsOn()
        return false
    endif
    StorageUtil.SetIntValue(None, KeyPrep("wanted"), 1)
    return true
EndFunction

; Runs on a thread of its own (RotM_MealBoot.OnContractPrep). No Wait in here: the player sleeps.
Function PrepareSleep() global
    if StorageUtil.GetIntValue(None, KeyPrep("wanted"), 0) != 1
        return
    endif
    float t0 = Utility.GetCurrentRealTime()
    StorageUtil.SetFloatValue(None, KeyPrep("busy"), t0)
    Actor player = Game.GetPlayer()
    Cell here = player.GetParentCell()
    int hall = RotM_AoT.HallNear(player)
    int n = 0
    if hall >= 0
        ReadBoard(hall)
        n = StorageUtil.IntListCount(None, KeyPrep("offers"))
    endif
    StorageUtil.SetIntValue(None, KeyPrep("hall"), hall)
    StorageUtil.SetFormValue(None, KeyPrep("cell"), here)
    StorageUtil.SetFloatValue(None, KeyPrep("at"), Utility.GetCurrentGameTime())
    StorageUtil.SetIntValue(None, KeyPrep("ready"), 1)
    StorageUtil.UnsetFloatValue(None, KeyPrep("busy"))
    Debug.Trace("RotM_Contract: offers ready hall=" + hall + " n=" + n + " ms=" + MillisSince(t0))
EndFunction

int Function MillisSince(float afRealTime) global
    return ((Utility.GetCurrentRealTime() - afRealTime) * 1000.0) as int
EndFunction

; The offers of the hall into the prep list, which the draw reads.
Function ReadBoard(int aiHall) global
    StorageUtil.UnsetIntValue(None, KeyPrep("fromprep"))
    int[] offers = RotM_AoT.CombatOffers(aiHall)
    StorageUtil.IntListClear(None, KeyPrep("offers"))
    if offers.Length > 0
        StorageUtil.IntListCopy(None, KeyPrep("offers"), offers)
    endif
EndFunction

; At wake-up: true when the read made at sleep start can be used. One still running is waited for
; instead of starting a second. A read that did not start yet is called off.
bool Function TakePrep() global
    float busy = StorageUtil.GetFloatValue(None, KeyPrep("busy"), 0.0)
    float age = Utility.GetCurrentRealTime() - busy
    int ticks = 0
    while busy > 0.0 && age >= 0.0 && age < 60.0 && ticks < 120
        Utility.Wait(0.25)
        ticks += 1
        busy = StorageUtil.GetFloatValue(None, KeyPrep("busy"), 0.0)
        age = Utility.GetCurrentRealTime() - busy
    endWhile
    StorageUtil.UnsetIntValue(None, KeyPrep("wanted"))
    if busy > 0.0 || StorageUtil.GetIntValue(None, KeyPrep("ready"), 0) != 1
        return false
    endif
    float slept = Utility.GetCurrentGameTime() - StorageUtil.GetFloatValue(None, KeyPrep("at"), -10.0)
    if slept < 0.0 || slept > 1.5
        return false
    endif
    return StorageUtil.GetFormValue(None, KeyPrep("cell")) == Game.GetPlayer().GetParentCell() as Form
EndFunction

; True when at least one offer of the prep list is still on the board.
bool Function AnyOfferOpen() global
    int i = StorageUtil.IntListCount(None, KeyPrep("offers")) - 1
    while i >= 0
        if RotM_AoT.OfferState(StorageUtil.IntListGet(None, KeyPrep("offers"), i)) == 1
            return true
        endif
        i -= 1
    endWhile
    return false
EndFunction

; ---- the draw (D222) ----

Function HandleSleepStop(bool abInterrupted) global
    ; D229, D233: the sweep and the rest run before the guild check, so a hurt follower or an open
    ; recover quest is still undone and closed in a game where the guild mod was removed.
    Sweep("sleep")
    if !abInterrupted
        ; D261: a rest that had its hours ends first, and what was still to be said goes away.
        RotM_Rest.OnPlayerSlept()
        RotM_Recover.HealAll("rest")
    endif
    if !RotM_AoT.IsPresent()
        return
    endif
    if !RotM_Config.IsContractsOn()
        Debug.Trace("RotM_Contract: contract skip reason=off")
        return
    endif
    if abInterrupted
        ClearPrep()
        Debug.Trace("RotM_Contract: contract skip reason=interrupted")
        return
    endif
    float t0 = Utility.GetCurrentRealTime()
    bool prep = TakePrep()
    int hall = -1
    if prep
        hall = StorageUtil.GetIntValue(None, KeyPrep("hall"), -1)
    else
        hall = RotM_AoT.HallNear(Game.GetPlayer())
    endif
    if hall < 0
        ClearPrep()
        Debug.Trace("RotM_Contract: contract skip reason=no_hall")
        return
    endif
    Actor[] fol = RotM_Follower.GetFollowers()
    if fol.Length == 0
        ClearPrep()
        Debug.Trace("RotM_Contract: contract skip reason=no_follower hall=" + hall)
        return
    endif
    string source = "no"
    if prep && AnyOfferOpen()
        source = "yes"
        StorageUtil.SetIntValue(None, KeyPrep("fromprep"), 1)
    else
        if prep
            source = "reread"
        endif
        ReadBoard(hall)
    endif
    Debug.Trace("RotM_Contract: draw hall=" + hall + " followers=" + fol.Length + " offers=" + StorageUtil.IntListCount(None, KeyPrep("offers")) + " test=" + GetTestForce() + " prep=" + source + " ms=" + MillisSince(t0))
    float now = Utility.GetCurrentGameTime()
    ; The conversations are asked for only after every follower has had its contract.
    string[] lines = PapyrusUtil.StringArray(fol.Length)
    int i = 0
    while i < fol.Length
        lines[i] = DrawFor(fol[i], hall, now)
        i += 1
    endWhile
    ClearPrep()
    ; D259, D269: a follower that came back hurt or robbed opens the conversation.
    i = 0
    while i < fol.Length
        if lines[i] == "injured"
            RotM_Rest.QueueTalk(fol[i])
        elseif lines[i] == "robbed"
            RotM_Rest.QueueRobbed(fol[i])
        endif
        i += 1
    endWhile
EndFunction

; Returns the line the follower owes the player ("injured", "robbed"), or "".
string Function DrawFor(Actor akActor, int aiHall, float afNow) global
    if akActor == None || akActor.IsDead()
        return ""
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return ""
    endif
    ; A follower still in bed does not take work.
    if RotM_Rest.IsResting(akActor)
        Debug.Trace("RotM_Contract: contract skip sid=" + sid + " reason=resting")
        return ""
    endif
    if HasOpenClaim(akActor)
        Debug.Trace("RotM_Contract: contract skip sid=" + sid + " reason=claim_open")
        return ""
    endif
    int force = GetTestForce()
    float last = StorageUtil.GetFloatValue(None, KeyLast(sid), -1000.0)
    float since = afNow - last
    ; The test key skips the wait between two contracts.
    if force == 0 && since < RotM_Config.GetContractDays() as float
        Debug.Trace("RotM_Contract: contract skip sid=" + sid + " reason=interval since=" + since)
        return ""
    endif
    string[] traits = RotM_API.GetTraits(akActor)
    int want = WantChance(traits)
    int roll = Utility.RandomInt(0, 99)
    if force == 0 && roll >= want
        Debug.Trace("RotM_Contract: contract pass sid=" + sid + " want=" + want + " roll=" + roll)
        return ""
    endif
    ; D255: the outcome and, for a failure, its kind are drawn before the claim, so a capture can
    ; still choose an offer that has captors. The rolls are made once and survive a reread.
    int roll2 = Utility.RandomInt(0, 99)
    int wi = FailWeight(traits, 0)
    int wr = FailWeight(traits, 1)
    int wc = FailWeight(traits, 2)
    ; D240: a protected follower is never drawn captured.
    if RotM_Capture.ProtectedReason(akActor) != ""
        wc = 0
    endif
    int kindRoll = -1
    if force < 3 && wi + wr + wc > 0
        kindRoll = Utility.RandomInt(0, wi + wr + wc - 1)
    endif
    int drawn = KindFor(force, kindRoll, wi, wr)
    int id = 0
    int chance = 0
    int kind = 0
    bool ok = false
    int code = -1
    int tries = 0
    while code != 0
        int[] offers = StorageUtil.IntListToArray(None, KeyPrep("offers"))
        id = PickOffer(akActor, traits, offers)
        if id <= 0
            Debug.Trace("RotM_Contract: contract skip sid=" + sid + " reason=no_offer")
            return ""
        endif
        chance = SuccessChance(akActor, traits, RotM_AoT.OfferBand(id))
        ok = roll2 < chance
        if force == 1
            ok = true
        elseif force >= 2
            ok = false
        endif
        kind = drawn
        if !ok && kind == 2 && !HasCaptors(id)
            int other = PickOffer(akActor, traits, CaptorOffers(offers))
            if other > 0
                id = other
            elseif force == 5
                Debug.Trace("RotM_Contract: contract skip sid=" + sid + " reason=no_humanoid test=5")
                Debug.Notification("Test: no bandit camp, warlock lair or vampire lair on the guild board.")
                return ""
            else
                Debug.Trace("RotM_Contract: contract captured fallback sid=" + sid + " id=" + id + " reason=no_humanoid")
                kind = 0
            endif
        endif
        code = RotM_AoT.ClaimOffer(id, akActor)
        if code != 0
            tries += 1
            if tries > 1 || StorageUtil.GetIntValue(None, KeyPrep("fromprep"), 0) != 1
                Debug.Trace("RotM_Contract: contract refused sid=" + sid + " id=" + id + " code=" + code)
                return ""
            endif
            ; The board changed while the player slept: read it once more.
            Debug.Trace("RotM_Contract: contract refused sid=" + sid + " id=" + id + " code=" + code + " reread=yes")
            ReadBoard(aiHall)
        endif
    endWhile
    AddClaim(id, akActor)
    StorageUtil.SetFloatValue(None, KeyLast(sid), afNow)
    string outcome = "fail"
    if ok
        outcome = "success"
    endif
    StorageUtil.SetStringValue(None, KeyOutcome(id), outcome)
    Debug.Trace("RotM_Contract: contract claimed sid=" + sid + " id=" + id + " band=" + RotM_AoT.OfferBand(id) + " gold=" + RotM_AoT.OfferGold(id) + " want=" + want + " chance=" + chance + " roll=" + roll2 + " outcome=" + outcome)
    if ok
        Succeed(akActor, sid, id)
        return ""
    endif
    return Fail(akActor, sid, id, kind, wi + "/" + wr + "/" + wc, kindRoll, force)
EndFunction

; D255: a capture needs a place with captors (bandit camp, warlock or vampire lair).
bool Function HasCaptors(int aiId) global
    return RotM_Capture.FamilyOf(RotM_AoT.OfferLocation(aiId)) > 0
EndFunction

; The offers of the list that have captors; the others are zeroed, which PickOffer skips.
int[] Function CaptorOffers(int[] akOffers) global
    int i = 0
    while i < akOffers.Length
        if akOffers[i] > 0 && !HasCaptors(akOffers[i])
            akOffers[i] = 0
        endif
        i += 1
    endWhile
    return akOffers
EndFunction

; The kind of failure: 0 hurt, 1 robbed, 2 captured. The test key 3, 4 or 5 fixes it.
int Function KindFor(int aiForce, int aiRoll, int aiHurt, int aiRobbed) global
    if aiForce >= 3
        return aiForce - 3
    endif
    if aiRoll < aiHurt
        return 0
    elseif aiRoll < aiHurt + aiRobbed
        return 1
    endif
    return 2
EndFunction

; ---- traits (D223) ----
; Base wish 25% per eligible sleep, plus the trait deltas below, times the menu weight (100% =
; unchanged), clamped to 0..95. The success deltas join the chance of SuccessChance.

int Function GetBaseWant() global
    return 25
EndFunction

int Function WantDelta(string asTrait) global
    if asTrait == "greedy" || asTrait == "reckless"
        return 15
    elseif asTrait == "opportunist" || asTrait == "brave" || asTrait == "proud"
        return 10
    elseif asTrait == "fickle"
        return 5
    elseif asTrait == "detached" || asTrait == "cautious" || asTrait == "loyal"
        return -10
    elseif asTrait == "cowardly"
        return -20
    endif
    return 0
EndFunction

int Function SkillDelta(string asTrait) global
    if asTrait == "cautious"
        return 10
    elseif asTrait == "brave" || asTrait == "practical"
        return 5
    elseif asTrait == "reckless" || asTrait == "cowardly"
        return -10
    endif
    return 0
EndFunction

int Function WantChance(string[] akTraits) global
    int w = GetBaseWant()
    int i = 0
    while i < akTraits.Length
        w += WantDelta(akTraits[i])
        i += 1
    endWhile
    if w < 0
        w = 0
    endif
    w = (w * RotM_Config.GetContractWeightPct()) / 100
    return Clamp(w, 0, 95)
EndFunction

bool Function HasTrait(string[] akTraits, string asTrait) global
    return akTraits.Find(asTrait) >= 0
EndFunction

; ---- chance and the offer (D224) ----
; The band's level is 10 + 8 x band (F 10, E 18, D 26, C 34, B 42, A/S 50); the chance is
; 60 + 2 x (follower level - band level) + the trait deltas, clamped to 10..95.

int Function BandLevel(int aiBand) global
    if aiBand < 0
        aiBand = 0
    endif
    return 10 + 8 * aiBand
EndFunction

int Function SuccessChance(Actor akActor, string[] akTraits, int aiBand) global
    int c = 60 + 2 * (akActor.GetLevel() - BandLevel(aiBand))
    int i = 0
    while i < akTraits.Length
        c += SkillDelta(akTraits[i])
        i += 1
    endWhile
    return Clamp(c, 10, 95)
EndFunction

; Which offer: greedy or reckless take the best paid; cautious the lowest band; anyone else the
; highest band whose chance is at least 50, else the lowest band. Only offers still on the board.
int Function PickOffer(Actor akActor, string[] akTraits, int[] akOffers) global
    bool rich = HasTrait(akTraits, "greedy") || HasTrait(akTraits, "reckless")
    bool safe = HasTrait(akTraits, "cautious")
    int best = 0
    int bestGold = -1
    int low = 0
    int lowBand = 99
    int fit = 0
    int fitBand = -1
    int i = 0
    while i < akOffers.Length
        int id = akOffers[i]
        if id > 0 && RotM_AoT.OfferState(id) == 1
            int band = RotM_AoT.OfferBand(id)
            int gold = RotM_AoT.OfferGold(id)
            if gold > bestGold
                best = id
                bestGold = gold
            endif
            if band < lowBand
                low = id
                lowBand = band
            endif
            if band > fitBand && SuccessChance(akActor, akTraits, band) >= 50
                fit = id
                fitBand = band
            endif
        endif
        i += 1
    endWhile
    if rich
        return best
    elseif safe || fit == 0
        return low
    endif
    return fit
EndFunction

; ---- outcomes (D225) ----

Function Succeed(Actor akActor, string asSid, int aiId) global
    Form goldForm = RotM_Exit.GetGoldForm()
    int g0 = 0
    if goldForm != None
        g0 = akActor.GetItemCount(goldForm)
    endif
    int p0 = RotM_AoT.GetAdventurerPoints(akActor)
    if p0 < 0
        p0 = 0
    endif
    ; The guild pays with AddItem and no source, which the wallet hook would count as loot; the
    ; one sum into earned is the Adjust below (D234).
    RotM_Recover.ArmGoldBack(asSid)
    int code = RotM_AoT.SettleClaim(aiId, true)
    RemoveClaim(aiId)
    int gold = 0
    if goldForm != None
        gold = akActor.GetItemCount(goldForm) - g0
    endif
    int paid = 0
    if code == 0 && gold > 0
        paid = gold
    endif
    RotM_Recover.SettleGoldBack(asSid, paid)
    int total = RotM_AoT.GetAdventurerPoints(akActor)
    int points = total - p0
    Debug.Trace("RotM_Contract: contract settled sid=" + asSid + " id=" + aiId + " outcome=success gold=" + gold + " points=" + points + " total=" + total + " code=" + code)
    if code != 0
        return
    endif
    if gold > 0
        RotM_Wallet.AdjustGoldEarnedByStableId(asSid, gold)
        RotM_Wallet.TraceWalletByStableId(asSid, "contract")
    endif
    Debug.MessageBox(RotM_Follower.NameOf(akActor) + " took a contract from the Adventurers Guild board while you slept and came back with " + gold + " gold and " + points + " adventurer points.")
EndFunction

; ---- the kind of failure (D228) ----
; Base weights hurt 50 / robbed 30 / captured 20, plus the trait deltas below; each weight has a
; floor of 0 and the draw is proportional to the sum.

int Function FailBase(int aiKind) global
    if aiKind == 0
        return 50
    elseif aiKind == 1
        return 30
    endif
    return 20
EndFunction

; aiKind: 0 hurt, 1 robbed, 2 captured.
int Function FailDelta(string asTrait, int aiKind) global
    if asTrait == "brave"
        if aiKind == 0
            return 10
        elseif aiKind == 2
            return -5
        endif
    elseif asTrait == "reckless"
        if aiKind == 0
            return 5
        elseif aiKind == 2
            return 10
        endif
    elseif asTrait == "cowardly"
        if aiKind == 0
            return -10
        elseif aiKind == 1
            return 10
        endif
        return -5
    elseif asTrait == "cautious"
        if aiKind == 0
            return -5
        elseif aiKind == 1
            return 5
        endif
        return -10
    elseif asTrait == "greedy"
        if aiKind == 1
            return 10
        endif
    elseif asTrait == "proud"
        if aiKind == 2
            return 5
        endif
    endif
    return 0
EndFunction

int Function FailWeight(string[] akTraits, int aiKind) global
    int w = FailBase(aiKind)
    int i = 0
    while i < akTraits.Length
        w += FailDelta(akTraits[i], aiKind)
        i += 1
    endWhile
    if w < 0
        w = 0
    endif
    return w
EndFunction

string Function KindName(int aiKind) global
    if aiKind == 0
        return "injured"
    elseif aiKind == 1
        return "robbed"
    endif
    return "captured"
EndFunction

; A drawn failure (D228, D233): act on the kind drawn before the claim and settle the claim as a
; failure in the same wake-up. Robbed reads the claim's spot and place BEFORE the settle (D227);
; when the robbery cannot happen the follower comes back hurt instead.
string Function Fail(Actor akActor, string asSid, int aiId, int aiKind, string asWeights, int aiRoll, int aiForce) global
    int kind = aiKind
    if kind == 1
        string why = RotM_Recover.TryRob(akActor, asSid, aiId, RotM_AoT.ClaimSpot(aiId), RotM_AoT.ClaimPlace(aiId))
        if why != ""
            Debug.Trace("RotM_Contract: contract robbed fallback sid=" + asSid + " id=" + aiId + " reason=" + why)
            kind = 0
            if aiForce == 4 && why == "nothing"
                Debug.Notification("Test: " + RotM_Follower.NameOf(akActor) + " carries nothing to rob, so came back hurt.")
            endif
        endif
    elseif kind == 2
        ; D235: the spot and the place are read before any other call on the claim.
        string cwhy = RotM_Capture.TryCapture(akActor, asSid, aiId, RotM_AoT.ClaimSpot(aiId), RotM_AoT.ClaimPlace(aiId))
        if cwhy != ""
            Debug.Trace("RotM_Contract: contract captured fallback sid=" + asSid + " id=" + aiId + " reason=" + cwhy)
            kind = 0
        endif
    endif
    StorageUtil.SetStringValue(None, KeyOutcome(aiId), KindName(kind))
    Debug.Trace("RotM_Contract: contract outcome=" + KindName(kind) + " sid=" + asSid + " id=" + aiId + " weights=" + asWeights + " roll=" + aiRoll + " test=" + aiForce)
    string name = RotM_Follower.NameOf(akActor)
    if kind == 2
        ; D235, D238: RotM_Capture owns the claim now and settles it when the capture ends.
        RemoveClaim(aiId)
        Debug.Trace("RotM_Contract: contract held sid=" + asSid + " id=" + aiId + " outcome=captured")
        return ""
    endif
    int code = RotM_AoT.SettleClaim(aiId, false)
    RemoveClaim(aiId)
    Debug.Trace("RotM_Contract: contract settled sid=" + asSid + " id=" + aiId + " outcome=" + KindName(kind) + " code=" + code)
    ; D280: the robbed follower tells it itself, in the conversation.
    if kind == 0
        RotM_Recover.Injure(akActor, asSid, aiId)
        Debug.MessageBox(name + " took a contract from the Adventurers Guild board while you slept and came back hurt. Their health stays lower until they rest, or until your next uninterrupted sleep.")
    endif
    return KindName(kind)
EndFunction

; ---- the claim list and its cleanup (D225) ----

Function AddClaim(int aiId, Actor akActor) global
    StorageUtil.IntListAdd(None, KeyClaims(), aiId, false)
    StorageUtil.FormListAdd(None, KeyActors(), akActor, true)
EndFunction

Function RemoveClaim(int aiId) global
    int i = StorageUtil.IntListFind(None, KeyClaims(), aiId)
    if i >= 0
        StorageUtil.IntListRemoveAt(None, KeyClaims(), i)
        StorageUtil.FormListRemoveAt(None, KeyActors(), i)
    endif
    StorageUtil.UnsetStringValue(None, KeyOutcome(aiId))
EndFunction

int Function CountClaims() global
    return StorageUtil.IntListCount(None, KeyClaims())
EndFunction

bool Function HasOpenClaim(Actor akActor) global
    return StorageUtil.FormListFind(None, KeyActors(), akActor) >= 0
EndFunction

; Closes one listed claim as a failure (or drops it when the guild mod is gone) and logs why.
Function ReleaseAt(int aiIndex, string asReason, bool abPresent) global
    int id = StorageUtil.IntListGet(None, KeyClaims(), aiIndex)
    Actor a = StorageUtil.FormListGet(None, KeyActors(), aiIndex) as Actor
    StorageUtil.IntListRemoveAt(None, KeyClaims(), aiIndex)
    StorageUtil.FormListRemoveAt(None, KeyActors(), aiIndex)
    StorageUtil.UnsetStringValue(None, KeyOutcome(id))
    if !abPresent
        Debug.Trace("RotM_Contract: claim dropped id=" + id + " reason=aot_removed")
        return
    endif
    int code = RotM_AoT.SettleClaim(id, false)
    Debug.Trace("RotM_Contract: claim released sid=" + RotM_Derive.GetStableIdentity(a) + " id=" + id + " reason=" + asReason + " code=" + code)
EndFunction

; Every listed claim whose follower can no longer finish it. Every claim is settled in the same
; wake-up, so one still listed was cut by a save or a crash mid-draw: reason=stale. D233: the sweep
; also heals a hurt follower that is gone and checks the recover quest, even with no claim listed.
Function Sweep(string asWhen) global
    RotM_Recover.ClearGoldBack()
    RotM_Recover.HurtSweep()
    RotM_Recover.Check(asWhen)
    RotM_Capture.Check(asWhen)
    int n = CountClaims()
    if n == 0
        return
    endif
    bool present = RotM_AoT.IsPresent()
    int i = n - 1
    while i >= 0
        Actor a = StorageUtil.FormListGet(None, KeyActors(), i) as Actor
        string reason = "stale"
        if a == None || a.IsDead()
            reason = "dead"
        elseif RotM_Derive.HasNoPersonality(a)
            reason = "excluded"
        elseif !RotM_Follower.IsFollowerSignal(a)
            reason = "dismissed"
        endif
        ReleaseAt(i, reason, present)
        i -= 1
    endWhile
EndFunction

; The follower ended the bond (RotM_Exit.EndBond) or died (RotM_Exit.OnFollowerDeath).
Function ReleaseFor(Actor akActor, string asReason) global
    if akActor == None
        return
    endif
    RotM_Rest.Release(akActor, asReason)
    RotM_Recover.HealFor(akActor, asReason)
    RotM_Recover.EndFor(akActor, asReason)
    RotM_Capture.EndFor(akActor, asReason)
    if CountClaims() == 0
        return
    endif
    bool present = RotM_AoT.IsPresent()
    int i = StorageUtil.FormListCount(None, KeyActors()) - 1
    while i >= 0
        if StorageUtil.FormListGet(None, KeyActors(), i) == akActor as Form
            ReleaseAt(i, asReason, present)
        endif
        i -= 1
    endWhile
EndFunction

int Function Clamp(int v, int lo, int hi) global
    if v < lo
        return lo
    elseif v > hi
        return hi
    endif
    return v
EndFunction
