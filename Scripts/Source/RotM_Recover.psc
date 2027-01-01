Scriptname RotM_Recover Hidden
; Rulers of the Mind - what a failed Adventurers Guild contract leaves behind (Phase 15 E3,
; D227-D233): the follower hurt, or robbed with a quest to take the goods back, and the lines the
; follower says about it.
;
; This script never names the guild mod: RotM_Contract reads the claim's spot and place through
; RotM_AoT and hands them in. So the hurt and the recover quest can still be undone and closed in a
; game where the guild mod was removed.
;
; Hurt (D229): the follower's maximum health drops by 40% of its base until the next uninterrupted sleep,
; or until it dies, leaves, is dismissed or is excluded. Never stacks, never kills. D252: the
; current health also drops to 35% of the new maximum, so the wound shows. D253: while hurt the
; follower's health does not regenerate (HealRate is taken away and given back on every way out,
; and lent back while it is down in bleedout); potions and spells still heal, up to the lower
; maximum.
; D267: no HealRate is not enough, the engine heals essential followers past it. While anyone is
; hurt the game setting fEssentialNonCombatHealRateBonus is 0, and the health of a loaded hurt
; follower is also held at its level: a slow rise is taken back, a sudden one (potion, spell)
; becomes the new level.
; The lines (D233, D252): a hurt or robbed follower walks up to the player, looks at them and
; speaks; the INFO fragments report that the line really ran, and it is said again when none does.
; Robbed (D230, D231, D268): half of the gold the follower earned itself (never the gold the player
; gave) and the most valuable stack of its inventory, looted or handed over (never gold, a key, a
; quest item or one it wears) go to the claim's spot: the boss, or the relic chest. With no gold
; taken, the lines that speak of coin give way to ones that do not. One recover quest at a time;
; killing the boss or opening the chest gives the goods back; the deadline, the follower's death,
; leaving, dismissal or exclusion close it with nothing back.
; D280: the quest only holds the place at first (pending): no stage, objective or journal, until the
; player answers the follower. Accepting starts it and its deadline; refusing, or 3 game days with
; no answer, closes it. D281: a take worth less than 100 opens no quest at all (never for greedy).
;
; Observable (Papyrus.0.log):
;   RotM_Recover: recover pending|accepted|refused|expired sid=<sid> value=<v>
;   RotM_Recover: recover thanks sid=<sid> boss=Yes|No line=conversation|loose|none delta=<n>
;   RotM_Recover: recover cheap sid=<sid> value=<v> gold=<g> item=<name|none> qty=<q>
;   RotM_Recover: hurt start sid=<sid> id=<id> amt=<n> base=<b>
;   RotM_Recover: hurt skip sid=<sid> id=<id> reason=already
;   RotM_Recover: hurt end sid=<sid> amt=<n> reason=rest|left|dead|dismissed|excluded|gone
;   RotM_Recover: hurt regen off sid=<sid> at=injure|sweep|up taken=<HealRate> now=<read back>
;   RotM_Recover: hurt regen on sid=<sid> why=down|<hurt end reason> given=<HealRate> now=<read back>
;   RotM_Recover: hurt state sid=<sid> essential=<b> protected=<b> healrate=<r> healratemult=<m> combatregenmult=<c> bonus=<read> stored=<kept> now=<setting>
;   RotM_Recover: heal bonus off at=injure|sweep|load|init|heal read=<value> now=<read back>
;   RotM_Recover: heal bonus on at=<same> given=<value> now=<read back>
;   RotM_Recover: hurt hold sid=<sid> from=<hp> to=<hp read back> secs=<n> pct=<rise, % of max per second> why=slow|combat_end   (5 per wound at most)
;   RotM_Recover: hurt level sid=<sid> start=<hp> now=<hp> held=<hp taken back>   (once, 20 s after the wound)
;   RotM_Recover: recover start sid=<sid> id=<id> kind=boss|chest spot=<formid> place=<name> gold=<g> item=<name|none> qty=<q> loot=<q that was loot> expire=<t> [reason=no_po3]
;   RotM_Recover: recover done sid=<sid> reason=killed|opened gold=<back>/<taken> item=<name|none> qty=<back>/<taken>
;   RotM_Recover: recover end sid=<sid> reason=deadline|dead|left|dismissed|excluded|spot_gone|orphan gold=<g> item=<name|none> qty=<q>
;   RotM_Recover: contract line sid=<sid> kind=cheap|rescued row=<r> said=yes|called|no [reason=muted|busy|no_topic|not_started]
;   RotM_Recover: contract walk sid=<sid> from=<n> to=<n> secs=<n> end=arrived|near|nopath|timeout|away|cell|combat|busy|bed|no_3d|dead|excluded|dismissed
;   RotM_Recover: contract line sid=<sid> kind=injured|robbed row=<r> said=yes|no [reason=muted|no_topic|dead|excluded|dismissed|menu|bed|no_3d|combat|busy|far|turn] dist=<n|-1> bed=<sleepstate> wait=<seconds> started=yes|no tries=<n> pose=evg|idle|none

; ---- keys (StorageUtil, ObjKey None) ----

string Function KeyHurt() global
    return "RotM_aot:hurt"
EndFunction

string Function KeyHurtAmt(string asSid) global
    return "RotM_aot:hurtamt:" + asSid
EndFunction

; The HealRate taken from a hurt follower (D253); 0 while it is lent back in bleedout.
string Function KeyHurtRegen(string asSid) global
    return "RotM_aot:hurtregen:" + asSid
EndFunction

string Function K(string asName) global
    return "RotM_aot:rec:" + asName
EndFunction

; The held level of a hurt follower (D267).
string Function KeyWound(string asName, string asSid) global
    return "RotM_aot:wound:" + asName + ":" + asSid
EndFunction

; Units of a recovered stack that were not loot, to be skipped by the loot record (D268).
string Function KeyItemBack(string asSid, Form akItem) global
    return "RotM_aot:itemback:" + asSid + "_" + akItem.GetFormID()
EndFunction

string Function KeyGoldBack(string asSid) global
    return "RotM_aot:goldback:" + asSid
EndFunction

; ---- hurt (D229) ----

int Function GetHurtPct() global
    return 40
EndFunction

bool Function IsHurt(Actor akActor) global
    return akActor != None && StorageUtil.FormListFind(None, KeyHurt(), akActor) >= 0
EndFunction

Function Injure(Actor akActor, string asSid, int aiId) global
    if akActor == None
        return
    endif
    if IsHurt(akActor)
        Debug.Trace("RotM_Recover: hurt skip sid=" + asSid + " id=" + aiId + " reason=already")
        return
    endif
    float base = akActor.GetBaseActorValue("Health")
    int amt = ((base * GetHurtPct()) / 100.0) as int
    if amt < 1
        amt = 1
    endif
    ; Full health first, so the lower maximum can never take the follower to zero.
    akActor.RestoreActorValue("Health", 100000.0)
    akActor.ModActorValue("Health", -(amt as float))
    StorageUtil.FormListAdd(None, KeyHurt(), akActor, false)
    StorageUtil.SetIntValue(None, KeyHurtAmt(asSid), amt)
    Debug.Trace("RotM_Recover: hurt start sid=" + asSid + " id=" + aiId + " amt=" + amt + " base=" + (base as int))
    float bonus = Game.GetGameSettingFloat(HealBonusName())
    SyncHealBonus("injure")
    TraceWoundState(akActor, asSid, bonus)
    HoldRegen(akActor, asSid, "injure")
    ShowWound(akActor)
    StartWatch(akActor, asSid)
    ; D259: the quest offers the rest while someone is hurt.
    RotM_Rest.Arm()
EndFunction

; D253: takes the follower's HealRate away and keeps how much, so exactly that is given back.
Function HoldRegen(Actor akActor, string asSid, string asAt) global
    ; An essential follower with no regeneration could stay down: the watch lends it back.
    ActorBase ab = akActor.GetActorBase()
    if ab != None && (ab.IsEssential() || ab.IsProtected())
        RotM_Exit.GiveBleedWatch(akActor)
    endif
    float rate = akActor.GetActorValue("HealRate")
    if rate > 0.0
        akActor.ModActorValue("HealRate", -rate)
    else
        rate = 0.0
    endif
    StorageUtil.SetFloatValue(None, KeyHurtRegen(asSid), StorageUtil.GetFloatValue(None, KeyHurtRegen(asSid), 0.0) + rate)
    Debug.Trace("RotM_Recover: hurt regen off sid=" + asSid + " at=" + asAt + " taken=" + rate + " now=" + akActor.GetActorValue("HealRate"))
EndFunction

Function GiveRegen(Actor akActor, string asSid, string asWhy) global
    float taken = StorageUtil.GetFloatValue(None, KeyHurtRegen(asSid), 0.0)
    if taken <= 0.0
        return
    endif
    akActor.ModActorValue("HealRate", taken)
    StorageUtil.SetFloatValue(None, KeyHurtRegen(asSid), 0.0)
    Debug.Trace("RotM_Recover: hurt regen on sid=" + asSid + " why=" + asWhy + " given=" + taken + " now=" + akActor.GetActorValue("HealRate"))
EndFunction

; The bleedout watch (RotM_Exit.HandleBleedWatch): a hurt follower that is down gets its
; regeneration back so it can get up, and loses it again once up.
Function HandleHurtBleed(Actor akActor, string asSid, bool abDown) global
    if !IsHurt(akActor) || !StorageUtil.HasFloatValue(None, KeyHurtRegen(asSid))
        return
    endif
    if abDown
        GiveRegen(akActor, asSid, "down")
    elseif !akActor.IsDead()
        HoldRegen(akActor, asSid, "up")
    endif
EndFunction

float Function GetWoundPct() global
    return 0.35
EndFunction

; D252: the lower maximum alone shows nothing. The current health drops to a part of it, so the
; health bar, and a pose mod that reads it, show the wound until it is healed. Never to zero.
Function ShowWound(Actor akActor) global
    if !IsHurt(akActor)
        return
    endif
    float pct = akActor.GetActorValuePercentage("Health")
    float cur = akActor.GetActorValue("Health")
    if pct <= GetWoundPct() || cur <= 1.0
        return
    endif
    float target = cur / pct * GetWoundPct()
    if target < 1.0
        target = 1.0
    endif
    akActor.DamageActorValue("Health", cur - target)
EndFunction

; ---- the health bonus and the level (D267) ----

string Function HealBonusName() global
    return "fEssentialNonCombatHealRateBonus"
EndFunction

; A game setting is not in the save and lasts until the game closes, so the value read before is
; kept in a file: a load of a save with no one hurt, in the same session, still finds it.
string Function HealBonusFile() global
    return "RulersOfTheMind/healbonus"
EndFunction

; 0 while anyone is hurt; the value read before is given back with the last one healed. A zero is
; never kept, so this script's own zero is not taken for the original.
Function SyncHealBonus(string asAt) global
    string name = HealBonusName()
    string store = HealBonusFile()
    float cur = Game.GetGameSettingFloat(name)
    if StorageUtil.FormListCount(None, KeyHurt()) > 0
        if cur > 0.0
            JsonUtil.SetFloatValue(store, "value", cur)
            JsonUtil.Save(store)
            Game.SetGameSettingFloat(name, 0.0)
            Debug.Trace("RotM_Recover: heal bonus off at=" + asAt + " read=" + cur + " now=" + Game.GetGameSettingFloat(name))
        endif
        return
    endif
    float kept = JsonUtil.GetFloatValue(store, "value", 0.0)
    if kept <= 0.0
        return
    endif
    if cur <= 0.0
        Game.SetGameSettingFloat(name, kept)
        Debug.Trace("RotM_Recover: heal bonus on at=" + asAt + " given=" + kept + " now=" + Game.GetGameSettingFloat(name))
    endif
    JsonUtil.UnsetFloatValue(store, "value")
    JsonUtil.Save(store)
EndFunction

; What the engine can heal this follower with, once per wound.
Function TraceWoundState(Actor akActor, string asSid, float afBonus) global
    bool essential = false
    bool protected = false
    ActorBase ab = akActor.GetActorBase()
    if ab != None
        essential = ab.IsEssential()
        protected = ab.IsProtected()
    endif
    Debug.Trace("RotM_Recover: hurt state sid=" + asSid + " essential=" + essential + " protected=" + protected + " healrate=" + akActor.GetActorValue("HealRate") + " healratemult=" + akActor.GetActorValue("HealRateMult") + " combatregenmult=" + akActor.GetActorValue("CombatHealthRegenMult") + " bonus=" + afBonus + " stored=" + JsonUtil.GetFloatValue(HealBonusFile(), "value", 0.0) + " now=" + Game.GetGameSettingFloat(HealBonusName()))
EndFunction

; Percent of the maximum health per second above which a rise is a potion or a spell.
float Function GetJumpRate() global
    return 8.0
EndFunction

; Real seconds between two readings above which the level is only read again.
float Function GetMaxGap() global
    return 6.0
EndFunction

Function StartWatch(Actor akActor, string asSid) global
    float now = Utility.GetCurrentRealTime()
    float cur = akActor.GetActorValue("Health")
    StorageUtil.SetFloatValue(None, KeyWound("level", asSid), cur)
    StorageUtil.SetFloatValue(None, KeyWound("from", asSid), cur)
    StorageUtil.SetFloatValue(None, KeyWound("at", asSid), now)
    StorageUtil.SetFloatValue(None, KeyWound("born", asSid), now)
    StorageUtil.SetFloatValue(None, KeyWound("held", asSid), 0.0)
    StorageUtil.SetIntValue(None, KeyWound("lines", asSid), 0)
    StorageUtil.SetIntValue(None, KeyWound("combat", asSid), akActor.IsInCombat() as int)
EndFunction

Function ClearWatch(string asSid) global
    StorageUtil.UnsetFloatValue(None, KeyWound("level", asSid))
    StorageUtil.UnsetFloatValue(None, KeyWound("from", asSid))
    StorageUtil.UnsetFloatValue(None, KeyWound("at", asSid))
    StorageUtil.UnsetFloatValue(None, KeyWound("born", asSid))
    StorageUtil.UnsetFloatValue(None, KeyWound("held", asSid))
    StorageUtil.UnsetIntValue(None, KeyWound("lines", asSid))
    StorageUtil.UnsetIntValue(None, KeyWound("combat", asSid))
EndFunction

; The poll of RotM_Rest. True while a hurt follower is loaded.
bool Function HoldHurt() global
    bool loaded = false
    int i = StorageUtil.FormListCount(None, KeyHurt()) - 1
    while i >= 0
        Actor a = StorageUtil.FormListGet(None, KeyHurt(), i) as Actor
        if a != None && a.Is3DLoaded()
            loaded = true
            HoldLevel(a, RotM_Derive.GetStableIdentity(a))
        endif
        i -= 1
    endWhile
    return loaded
EndFunction

; A slow rise since the last reading is taken back. A sudden one is the new level, unless it comes
; with the end of a fight. A drop takes the level down with it. Nothing is taken in bleedout, dead
; or resting, and never below the level or below 1.
Function HoldLevel(Actor akActor, string asSid) global
    float now = Utility.GetCurrentRealTime()
    float level = StorageUtil.GetFloatValue(None, KeyWound("level", asSid), -1.0)
    float secs = now - StorageUtil.GetFloatValue(None, KeyWound("at", asSid), now)
    if level >= 0.0 && secs >= 0.0 && secs < 0.5
        return
    endif
    bool fought = StorageUtil.GetIntValue(None, KeyWound("combat", asSid), 0) == 1
    bool fighting = akActor.IsInCombat()
    float cur = akActor.GetActorValue("Health")
    float next = cur
    if level >= 0.0 && secs >= 0.0 && secs <= GetMaxGap() && cur > level + 0.05 && !akActor.IsDead() && !akActor.IsBleedingOut() && !RotM_Rest.IsResting(akActor)
        float pct = akActor.GetActorValuePercentage("Health")
        if pct > 0.0
            ; the maximum is cur / pct
            float rate = (cur - level) * pct / cur * 100.0 / secs
            bool fightEnd = fought && !fighting && rate > GetJumpRate()
            if rate <= GetJumpRate() || fightEnd
                float target = level
                if target < 1.0
                    target = 1.0
                endif
                if cur > target
                    akActor.DamageActorValue("Health", cur - target)
                    StorageUtil.AdjustFloatValue(None, KeyWound("held", asSid), cur - target)
                    TraceHold(akActor, asSid, cur, secs, rate, fightEnd)
                endif
                next = target
            endif
        endif
    endif
    ; Health read in bleedout is no level: the next reading only reads again.
    if akActor.IsDead() || akActor.IsBleedingOut()
        next = -1.0
    endif
    StorageUtil.SetFloatValue(None, KeyWound("level", asSid), next)
    StorageUtil.SetFloatValue(None, KeyWound("at", asSid), now)
    StorageUtil.SetIntValue(None, KeyWound("combat", asSid), fighting as int)
    if StorageUtil.HasFloatValue(None, KeyWound("born", asSid))
        float age = now - StorageUtil.GetFloatValue(None, KeyWound("born", asSid), 0.0)
        if age < 0.0 || age >= 20.0
            StorageUtil.UnsetFloatValue(None, KeyWound("born", asSid))
            Debug.Trace("RotM_Recover: hurt level sid=" + asSid + " start=" + (StorageUtil.GetFloatValue(None, KeyWound("from", asSid), 0.0) as int) + " now=" + (akActor.GetActorValue("Health") as int) + " held=" + (StorageUtil.GetFloatValue(None, KeyWound("held", asSid), 0.0) as int))
        endif
    endif
EndFunction

; Five lines per wound at most, the last one kept for the end of a fight.
Function TraceHold(Actor akActor, string asSid, float afFrom, float afSecs, float afRate, bool abFightEnd) global
    int lines = StorageUtil.GetIntValue(None, KeyWound("lines", asSid), 0)
    int cap = 4
    string why = "slow"
    if abFightEnd
        cap = 5
        why = "combat_end"
    endif
    if lines >= cap
        return
    endif
    StorageUtil.SetIntValue(None, KeyWound("lines", asSid), lines + 1)
    Debug.Trace("RotM_Recover: hurt hold sid=" + asSid + " from=" + (afFrom as int) + " to=" + (akActor.GetActorValue("Health") as int) + " secs=" + afSecs + " pct=" + afRate + " why=" + why)
EndFunction

Function HealAt(int aiIndex, string asReason) global
    Actor a = StorageUtil.FormListGet(None, KeyHurt(), aiIndex) as Actor
    StorageUtil.FormListRemoveAt(None, KeyHurt(), aiIndex)
    SyncHealBonus("heal")
    if a == None
        Debug.Trace("RotM_Recover: hurt end sid= amt=0 reason=gone")
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(a)
    int amt = StorageUtil.GetIntValue(None, KeyHurtAmt(sid), 0)
    StorageUtil.UnsetIntValue(None, KeyHurtAmt(sid))
    ClearWatch(sid)
    if amt > 0
        a.ModActorValue("Health", amt as float)
    endif
    GiveRegen(a, sid, asReason)
    StorageUtil.UnsetFloatValue(None, KeyHurtRegen(sid))
    Debug.Trace("RotM_Recover: hurt end sid=" + sid + " amt=" + amt + " reason=" + asReason)
    RotM_Rest.Release(a, asReason)
EndFunction

; An uninterrupted sleep heals every hurt follower (D229). A rest ends first, as slept (D272), so
; one still resting here keeps its wound until its rest ends.
Function HealAll(string asReason) global
    int i = StorageUtil.FormListCount(None, KeyHurt()) - 1
    while i >= 0
        Actor a = StorageUtil.FormListGet(None, KeyHurt(), i) as Actor
        if RotM_Rest.IsResting(a)
            Debug.Trace("RotM_Recover: hurt keep sid=" + RotM_Derive.GetStableIdentity(a) + " reason=resting")
        else
            HealAt(i, asReason)
        endif
        i -= 1
    endWhile
EndFunction

Function HealFor(Actor akActor, string asReason) global
    if akActor == None
        return
    endif
    int i = StorageUtil.FormListFind(None, KeyHurt(), akActor)
    if i >= 0
        HealAt(i, asReason)
    endif
EndFunction

; On sleep and load: a hurt follower that died, left the group or was excluded is healed and
; forgotten, so nothing stays in the save. One hurt before D253 loses its regeneration here, once.
Function HurtSweep() global
    int i = StorageUtil.FormListCount(None, KeyHurt()) - 1
    while i >= 0
        Actor a = StorageUtil.FormListGet(None, KeyHurt(), i) as Actor
        string reason = GoneReason(a)
        if reason != ""
            HealAt(i, reason)
        else
            string sid = RotM_Derive.GetStableIdentity(a)
            if !StorageUtil.HasFloatValue(None, KeyHurtRegen(sid))
                HoldRegen(a, sid, "sweep")
                ShowWound(a)
            endif
        endif
        i -= 1
    endWhile
    SyncHealBonus("sweep")
EndFunction

; "" while the follower is still with the player; else why not.
string Function GoneReason(Actor akActor) global
    if akActor == None || akActor.IsDead()
        return "dead"
    elseif RotM_Derive.HasNoPersonality(akActor)
        return "excluded"
    elseif !RotM_Follower.IsFollowerSignal(akActor)
        return "dismissed"
    endif
    return ""
EndFunction

; ---- the recover quest (D230, D231) ----

int Function GetQuestLocalId() global
    return 0x812
EndFunction

Quest Function GetQuest() global
    string plugin = RotM_Exit.GetPluginFile()
    if !RotM_Derive.IsPluginPresent(plugin)
        return None
    endif
    return Game.GetFormFromFile(GetQuestLocalId(), plugin) as Quest
EndFunction

bool Function IsOn() global
    return StorageUtil.GetIntValue(None, K("on"), 0) == 1
EndFunction

; The open quest still waits for the player's answer (D280).
bool Function IsPending() global
    return IsOn() && StorageUtil.GetIntValue(None, K("pending"), 0) == 1
EndFunction

; A take below this value opens no quest (D281).
int Function CheapValue() global
    return 100
EndFunction

; Game days the choice stays open before it counts as a refusal (D280).
float Function PendingDays() global
    return 3.0
EndFunction

; The follower was robbed of a trifle and still owes the line that says so (D281).
string Function KeyCheap(string asSid) global
    return "RotM_aot:cheap:" + asSid
EndFunction

bool Function IsCheapOwed(Actor akActor) global
    return akActor != None && StorageUtil.HasIntValue(None, KeyCheap(RotM_Derive.GetStableIdentity(akActor)))
EndFunction

bool Function HasTraitName(Actor akActor, string asTrait) global
    return RotM_API.GetTraits(akActor).Find(asTrait) >= 0
EndFunction

; The stack worth the most that the follower may lose (D268): value times quantity, over the whole
; inventory, looted or handed over. Never gold, a key, a worn or unplayable item or a quest item.
; Needs the PO3 quest-item filter.
Form Function PickRobItem(Actor akActor) global
    if !RotM_Exit.IsPo3Present()
        return None
    endif
    Form[] qitems = RotM_Exit.GetQuestItemForms(akActor)
    int gid = RotM_Exit.GetGoldFormId()
    Form best = None
    int bestValue = 0
    int i = akActor.GetNumItems() - 1
    while i >= 0
        Form f = akActor.GetNthForm(i)
        if f != None && f.GetFormID() != gid && (f as Key) == None && f.IsPlayable()
            int v = f.GetGoldValue() * akActor.GetItemCount(f)
            if v > bestValue && !RotM_Exit.IsQuestItemForm(qitems, f) && !RotM_Exit.IsFormEquipped(akActor, f)
                best = f
                bestValue = v
            endif
        endif
        i -= 1
    endWhile
    return best
EndFunction

; Robs the follower into the claim's spot and opens the quest. Returns "" when it happened, else
; why it could not (the contract then turns the outcome into a hurt follower, D227).
string Function TryRob(Actor akActor, string asSid, int aiId, ObjectReference akSpot, Location akPlace) global
    if akSpot == None
        return "no_spot"
    endif
    Quest q = GetQuest()
    if q == None
        return "no_quest"
    endif
    Form goldForm = RotM_Exit.GetGoldForm()
    int take = 0
    if goldForm != None
        int inv = akActor.GetItemCount(goldForm)
        int earned = RotM_Wallet.GetGoldEarnedByStableId(asSid)
        if earned < inv
            inv = earned
        endif
        take = inv / 2
    endif
    Form item = PickRobItem(akActor)
    int qty = 0
    int lost = 0
    if item != None
        qty = akActor.GetItemCount(item)
        lost = RotM_Shop.GetLootQty(asSid, item)
        if lost > qty
            lost = qty
        endif
    endif
    if take <= 0 && item == None
        return "nothing"
    endif
    int value = take
    if item != None
        value += item.GetGoldValue() * qty
    endif
    bool cheap = value < CheapValue() && !HasTraitName(akActor, "greedy")
    if !cheap
        if IsOn() || q.IsRunning() || q.IsStopping()
            return "quest_busy"
        endif
        StorageUtil.SetIntValue(None, K("on"), 1)
        if !q.Start()
            StorageUtil.UnsetIntValue(None, K("on"))
            return "quest_start"
        endif
        (q.GetAlias(0) as ReferenceAlias).ForceRefTo(akSpot)
        (q.GetAlias(1) as ReferenceAlias).ForceRefTo(akActor)
    endif
    if take > 0
        akActor.RemoveItem(goldForm, take, true, akSpot)
        RotM_Wallet.AdjustGoldEarnedByStableId(asSid, -take)
        RotM_Wallet.TraceWalletByStableId(asSid, "robbed")
    endif
    if item != None
        akActor.RemoveItem(item, qty, true, akSpot)
        if lost > 0
            int left = RotM_Shop.GetLootQty(asSid, item) - lost
            if left > 0
                StorageUtil.SetIntValue(None, RotM_Shop.LootQtyKey(asSid, item), left)
            else
                RotM_Shop.ForgetLoot(asSid, item)
            endif
        endif
    endif
    if cheap
        StorageUtil.SetIntValue(None, KeyCheap(asSid), 1)
        Debug.Trace("RotM_Recover: recover cheap sid=" + asSid + " value=" + value + " gold=" + take + " item=" + ItemName(item) + " qty=" + qty)
        return ""
    endif
    float expire = Utility.GetCurrentGameTime() + PendingDays()
    StorageUtil.SetStringValue(None, K("sid"), asSid)
    StorageUtil.SetIntValue(None, K("id"), aiId)
    StorageUtil.SetFormValue(None, K("actor"), akActor)
    StorageUtil.SetFormValue(None, K("spot"), akSpot)
    StorageUtil.SetIntValue(None, K("gold"), take)
    StorageUtil.SetFormValue(None, K("item"), item)
    StorageUtil.SetIntValue(None, K("qty"), qty)
    StorageUtil.SetIntValue(None, K("loot"), lost)
    StorageUtil.SetIntValue(None, K("value"), value)
    ; "v" marks a quest opened under D280; one from an older save ends as it was.
    StorageUtil.SetIntValue(None, K("v"), 1)
    StorageUtil.SetIntValue(None, K("pending"), 1)
    StorageUtil.SetFloatValue(None, K("expire"), expire)
    q.RegisterForSingleUpdateGameTime(1.0)
    MarkPending(akActor)
    string kind = "chest"
    if (akSpot as Actor) != None
        kind = "boss"
    endif
    string place = "none"
    if akPlace != None
        place = akPlace.GetName()
    endif
    string why = ""
    if item == None && !RotM_Exit.IsPo3Present()
        why = " reason=no_po3"
    endif
    Debug.Trace("RotM_Recover: recover start sid=" + asSid + " id=" + aiId + " kind=" + kind + " spot=" + akSpot.GetFormID() + " place=" + place + " gold=" + take + " item=" + ItemName(item) + " qty=" + qty + " loot=" + lost + " expire=" + expire + why)
    Debug.Trace("RotM_Recover: recover pending sid=" + asSid + " value=" + value)
    return ""
EndFunction

; The answers stay open in the normal conversation while the choice is pending (D280): the pending
; faction ranks the trait row of the answers, the robbed one the row of the opening line.
Function MarkPending(Actor akActor) global
    if !IsPending() || !IsRobbedNow(akActor)
        return
    endif
    Faction pending = RotM_Rest.Fac(RotM_Rest.PendingFactionId())
    Faction robbed = RotM_Rest.Fac(RotM_Rest.RobbedFactionId())
    if pending == None || robbed == None
        return
    endif
    int row = LineRow("robbed", RotM_API.GetTraits(akActor))
    akActor.AddToFaction(pending)
    akActor.SetFactionRank(pending, row)
    akActor.AddToFaction(robbed)
    akActor.SetFactionRank(robbed, CoinRow("robbed", row))
EndFunction

Function ClearPending() global
    Actor a = StorageUtil.GetFormValue(None, K("actor")) as Actor
    StorageUtil.UnsetIntValue(None, K("pending"))
    StorageUtil.UnsetFloatValue(None, K("expire"))
    if a == None
        return
    endif
    Faction pending = RotM_Rest.Fac(RotM_Rest.PendingFactionId())
    Faction robbed = RotM_Rest.Fac(RotM_Rest.RobbedFactionId())
    if pending != None
        a.RemoveFromFaction(pending)
    endif
    if robbed != None
        a.RemoveFromFaction(robbed)
    endif
EndFunction

; "Show me. We'll take it back." (D280): only now the quest has its stage, marker and deadline.
Function Accept() global
    if !IsPending()
        TrackQuest()
        return
    endif
    Quest q = GetQuest()
    if q == None || !q.IsRunning()
        End("orphan")
        return
    endif
    string sid = StorageUtil.GetStringValue(None, K("sid"))
    int gold = StorageUtil.GetIntValue(None, K("gold"))
    Form item = StorageUtil.GetFormValue(None, K("item"))
    int qty = StorageUtil.GetIntValue(None, K("qty"))
    int days = RotM_Config.GetRecoverDays()
    StorageUtil.SetFloatValue(None, K("until"), Utility.GetCurrentGameTime() + (days as float))
    ClearPending()
    q.SetStage(10)
    q.SetObjectiveDisplayed(10, true)
    q.SetActive(true)
    Debug.Trace("RotM_Recover: recover accepted sid=" + sid + " value=" + StorageUtil.GetIntValue(None, K("value")))
    string what = ""
    if item != None && qty > 0
        what = ItemName(item)
        if qty > 1
            what += " (" + qty + ")"
        endif
    endif
    if gold > 0
        if what != ""
            what += ", "
        endif
        what += gold + " gold"
    endif
    Debug.Notification("Stolen: " + what)
EndFunction

int Function RefuseDelta(Actor akActor) global
    if HasTraitName(akActor, "greedy") || HasTraitName(akActor, "proud")
        return -10
    elseif HasTraitName(akActor, "detached")
        return 0
    endif
    return -5
EndFunction

; A loss passes through the exit check, as after a rest.
Function Relate(Actor akActor, int aiDelta, string asCause) global
    if aiDelta == 0 || GoneReason(akActor) != ""
        return
    endif
    int now = RotM_Approval.ModApprovalWithReason(akActor, aiDelta, asCause)
    if aiDelta < 0
        RotM_Exit.CheckExitByApproval(akActor, now, asCause)
    endif
EndFunction

; "Let it go" (asWhy "refused") or no answer in time ("expired"): the journal never had the quest,
; and what was taken stays where it is (D280).
Function Refuse(string asWhy) global
    if !IsPending()
        return
    endif
    Actor a = StorageUtil.GetFormValue(None, K("actor")) as Actor
    Debug.Trace("RotM_Recover: recover " + asWhy + " sid=" + StorageUtil.GetStringValue(None, K("sid")) + " value=" + StorageUtil.GetIntValue(None, K("value")))
    Quest q = GetQuest()
    Clear()
    if q != None
        q.Stop()
    endif
    ; After the quest is closed: a follower that leaves over this must not find it open.
    Relate(a, RefuseDelta(a), "robbed_refused")
EndFunction

string Function ItemName(Form akItem) global
    if akItem == None
        return "none"
    endif
    return akItem.GetName()
EndFunction

; The spot's alias: the boss died, or the player opened the chest (D231).
Function HandleSpot(ObjectReference akSpot, string asReason) global
    if !IsOn() || akSpot == None
        return
    endif
    ObjectReference spot = StorageUtil.GetFormValue(None, K("spot")) as ObjectReference
    if akSpot != spot
        return
    endif
    Actor a = StorageUtil.GetFormValue(None, K("actor")) as Actor
    if a == None || a.IsDead()
        End("dead")
        return
    endif
    string sid = StorageUtil.GetStringValue(None, K("sid"))
    int gold = StorageUtil.GetIntValue(None, K("gold"))
    Form item = StorageUtil.GetFormValue(None, K("item"))
    int qty = StorageUtil.GetIntValue(None, K("qty"))
    Form goldForm = RotM_Exit.GetGoldForm()
    int g = 0
    if gold > 0 && goldForm != None
        g = spot.GetItemCount(goldForm)
        if g > gold
            g = gold
        endif
        if g > 0
            ; The wallet's loot hook must not count this gold a second time (see ConsumeGoldBack).
            StorageUtil.SetIntValue(None, KeyGoldBack(sid), g)
            spot.RemoveItem(goldForm, g, true, a)
            RotM_Wallet.AdjustGoldEarnedByStableId(sid, g)
            RotM_Wallet.TraceWalletByStableId(sid, "recovered")
        endif
    endif
    int n = 0
    if item != None && qty > 0
        n = spot.GetItemCount(item)
        if n > qty
            n = qty
        endif
        if n > 0
            ; A quest opened before D268 keeps no "loot": all of its stack was loot.
            int loot = StorageUtil.GetIntValue(None, K("loot"), n)
            if loot < n
                StorageUtil.SetIntValue(None, KeyItemBack(sid, item), n - loot)
            endif
            spot.RemoveItem(item, n, true, a)
        endif
    endif
    bool fresh = StorageUtil.GetIntValue(None, K("v"), 0) == 1
    Quest q = GetQuest()
    ; Still pending: the goods come back and the journal never hears of it (D280).
    if q != None && q.IsRunning() && !IsPending()
        q.SetObjectiveCompleted(10, true)
        q.SetStage(100)
    endif
    Debug.Trace("RotM_Recover: recover done sid=" + sid + " reason=" + asReason + " gold=" + g + "/" + gold + " item=" + ItemName(item) + " qty=" + n + "/" + qty)
    Debug.Notification(RotM_Follower.NameOf(a) + " has the stolen goods back.")
    ; The lines are picked before Clear: CoinRow reads the gold taken.
    string[] traits = RotM_API.GetTraits(a)
    int row = CoinRow("done", LineRow("done", traits))
    int bounty = RowIn(RotM_Rest.BountyVariants(), traits)
    Clear()
    if q != None
        q.Stop()
    endif
    ; A quest of an older save is thanked with no reward, as before. D282: the contract stays
    ; failed; killing its boss is only thanked for.
    int delta = 0
    if fresh && GoneReason(a) == ""
        delta = 10
    endif
    OweThanks(a, sid, fresh && asReason == "killed", row, bounty, delta)
    RotM_Rest.QueueThanks(a)
EndFunction

; ---- the thanks owed for recovered goods (D289) ----
; "thanks" is the claim (1 the chest, 2 the thief died): whoever takes it away pays, once.

string Function KeyThanksOf(string asName, string asSid) global
    return "RotM_aot:thanks:" + asName + ":" + asSid
EndFunction

bool Function IsThanksOwed(string asSid) global
    return StorageUtil.HasIntValue(None, KeyThanksOf("owed", asSid))
EndFunction

bool Function IsThankedBoss(string asSid) global
    return StorageUtil.GetIntValue(None, KeyThanksOf("owed", asSid), 0) == 2
EndFunction

int Function ThanksDoneRow(string asSid) global
    return StorageUtil.GetIntValue(None, KeyThanksOf("row", asSid), 0)
EndFunction

int Function ThanksBountyRow(string asSid) global
    return StorageUtil.GetIntValue(None, KeyThanksOf("bounty", asSid), 0)
EndFunction

Function OweThanks(Actor akActor, string asSid, bool abBoss, int aiRow, int aiBounty, int aiDelta) global
    ; An older one that was never said is settled first.
    RotM_Rest.PutAsideThanks(akActor, asSid)
    PayThanks(akActor, asSid, "none", "again")
    int kind = 1
    if abBoss
        kind = 2
    endif
    StorageUtil.SetIntValue(None, KeyThanksOf("row", asSid), aiRow)
    StorageUtil.SetIntValue(None, KeyThanksOf("bounty", asSid), aiBounty)
    StorageUtil.SetIntValue(None, KeyThanksOf("delta", asSid), aiDelta)
    StorageUtil.SetIntValue(None, KeyThanksOf("owed", asSid), kind)
    StorageUtil.FormListAdd(None, RotM_Rest.KeyThanks(), akActor, false)
EndFunction

; asLine: how it was said (conversation, loose, none). A follower that died, left or was excluded
; gets nothing; one dismissed after the recovery keeps what the goods earned.
Function PayThanks(Actor akActor, string asSid, string asLine, string asWhy) global
    bool boss = IsThankedBoss(asSid)
    if !StorageUtil.UnsetIntValue(None, KeyThanksOf("owed", asSid))
        return
    endif
    int delta = StorageUtil.GetIntValue(None, KeyThanksOf("delta", asSid), 0)
    StorageUtil.UnsetIntValue(None, KeyThanksOf("row", asSid))
    StorageUtil.UnsetIntValue(None, KeyThanksOf("bounty", asSid))
    StorageUtil.UnsetIntValue(None, KeyThanksOf("delta", asSid))
    StorageUtil.FormListRemove(None, RotM_Rest.KeyThanks(), akActor, true)
    if asWhy == "dead" || asWhy == "excluded" || asWhy == "left"
        delta = 0
    endif
    string slain = "No"
    if boss
        slain = "Yes"
    endif
    Debug.Trace("RotM_Recover: recover thanks sid=" + asSid + " boss=" + slain + " line=" + asLine + " delta=" + delta)
    if delta != 0 && akActor != None
        RotM_Approval.ModApprovalWithReason(akActor, delta, "recovered")
    endif
EndFunction

; Gold the recover quest moves back to the follower arrives through OnItemAdded from the spot, and
; the wallet would count it as loot again: it was already put back in "earned" above. Called by
; RotM_Wallet.HandleGoldAdded; true = this gold is ours, skip it.
; A payment whose size is only known after it lands (the contract success, D234) arms a large value
; first; SettleGoldBack then keeps exactly the part the wallet hook has not consumed yet.
int Function GoldBackArmed() global
    return 1000000
EndFunction

Function ArmGoldBack(string asSid) global
    if asSid != ""
        StorageUtil.SetIntValue(None, KeyGoldBack(asSid), GoldBackArmed())
    endif
EndFunction

Function SettleGoldBack(string asSid, int aiPaid) global
    if asSid == ""
        return
    endif
    int left = StorageUtil.GetIntValue(None, KeyGoldBack(asSid), 0)
    int seen = 0
    if left > 0
        seen = GoldBackArmed() - left
    endif
    int pending = aiPaid - seen
    if pending > 0
        StorageUtil.SetIntValue(None, KeyGoldBack(asSid), pending)
    else
        StorageUtil.UnsetIntValue(None, KeyGoldBack(asSid))
    endif
    Debug.Trace("RotM_Recover: goldback sid=" + asSid + " paid=" + aiPaid + " seen=" + seen + " pending=" + pending)
EndFunction

; Sleep and load: a skip nobody consumed is stale (D234).
Function ClearGoldBack() global
    StorageUtil.ClearIntValuePrefix("RotM_aot:goldback:")
    StorageUtil.ClearIntValuePrefix("RotM_aot:itemback:")
EndFunction

; Called by RotM_Shop.HandleFollowerItemAdded: how many of these units are a gift of the player
; coming back from the recover spot, and are not loot.
int Function ConsumeItemBack(string asSid, Form akItem, int aiCount) global
    string name = KeyItemBack(asSid, akItem)
    int back = StorageUtil.GetIntValue(None, name, 0)
    if back <= 0
        return 0
    endif
    if back > aiCount
        StorageUtil.SetIntValue(None, name, back - aiCount)
        return aiCount
    endif
    StorageUtil.UnsetIntValue(None, name)
    return back
EndFunction

; True while the open recover quest is this follower's.
bool Function IsRobbedNow(Actor akActor) global
    return akActor != None && IsOn() && StorageUtil.GetFormValue(None, K("actor")) == akActor as Form
EndFunction

; "Show me. We'll take it back." (D269): the quest becomes the tracked one.
Function TrackQuest() global
    Quest q = GetQuest()
    if q != None && q.IsRunning()
        q.SetActive(true)
        Debug.Trace("RotM_Recover: recover tracked active=" + q.IsActive())
    endif
EndFunction

; With no gold taken, a line that speaks of coin gives way to one that does not: of "robbed" the
; plain, greedy and detached rows use the honorable one; of "done" the plain and greedy rows use
; the loyal one.
int Function CoinRow(string asKind, int aiRow) global
    if StorageUtil.GetIntValue(None, K("gold"), 0) > 0
        return aiRow
    endif
    if asKind == "robbed" && (aiRow == 0 || aiRow == 1 || aiRow == 4)
        return 5
    elseif asKind == "done" && (aiRow == 0 || aiRow == 1)
        return 2
    endif
    return aiRow
EndFunction

bool Function ConsumeGoldBack(string asSid, int aiCount) global
    if asSid == ""
        return false
    endif
    int back = StorageUtil.GetIntValue(None, KeyGoldBack(asSid), 0)
    if back <= 0
        return false
    endif
    if back > aiCount
        StorageUtil.SetIntValue(None, KeyGoldBack(asSid), back - aiCount)
    else
        StorageUtil.UnsetIntValue(None, KeyGoldBack(asSid))
    endif
    return true
EndFunction

; Closes the quest with nothing back (D231). The goods stay where they are.
Function End(string asReason) global
    Quest q = GetQuest()
    string sid = StorageUtil.GetStringValue(None, K("sid"))
    Form item = StorageUtil.GetFormValue(None, K("item"))
    Debug.Trace("RotM_Recover: recover end sid=" + sid + " reason=" + asReason + " gold=" + StorageUtil.GetIntValue(None, K("gold")) + " item=" + ItemName(item) + " qty=" + StorageUtil.GetIntValue(None, K("qty")))
    bool pending = IsPending()
    bool late = asReason == "deadline" && StorageUtil.GetIntValue(None, K("v"), 0) == 1
    Actor a = StorageUtil.GetFormValue(None, K("actor")) as Actor
    if asReason == "deadline" && a != None
        Debug.Notification("Too much time has passed. What was stolen from " + RotM_Follower.NameOf(a) + " is lost.")
    endif
    if q != None && q.IsRunning() && !pending
        q.SetObjectiveFailed(10, true)
        q.SetStage(200)
    endif
    Clear()
    if q != None
        q.Stop()
    endif
    if late
        Relate(a, -10, "recover_late")
    endif
EndFunction

Function Clear() global
    ClearPending()
    StorageUtil.UnsetIntValue(None, K("value"))
    StorageUtil.UnsetIntValue(None, K("v"))
    StorageUtil.UnsetIntValue(None, K("on"))
    StorageUtil.UnsetStringValue(None, K("sid"))
    StorageUtil.UnsetIntValue(None, K("id"))
    StorageUtil.UnsetFormValue(None, K("actor"))
    StorageUtil.UnsetFormValue(None, K("spot"))
    StorageUtil.UnsetIntValue(None, K("gold"))
    StorageUtil.UnsetFormValue(None, K("item"))
    StorageUtil.UnsetIntValue(None, K("qty"))
    StorageUtil.UnsetIntValue(None, K("loot"))
    StorageUtil.UnsetFloatValue(None, K("until"))
EndFunction

; The follower left the bond or died (RotM_Contract.ReleaseFor).
Function EndFor(Actor akActor, string asReason) global
    if akActor == None || !IsOn()
        return
    endif
    if StorageUtil.GetFormValue(None, K("actor")) == akActor as Form
        End(asReason)
    endif
EndFunction

; Every game hour (the quest's timer), on sleep and on load (D231).
Function Check(string asWhen) global
    Quest q = GetQuest()
    if !IsOn()
        if q != None && q.IsRunning()
            Debug.Trace("RotM_Recover: recover end sid= reason=orphan gold=0 item=none qty=0")
            q.Stop()
        endif
        return
    endif
    if q == None || !q.IsRunning()
        End("orphan")
        return
    endif
    Actor a = StorageUtil.GetFormValue(None, K("actor")) as Actor
    string reason = GoneReason(a)
    if reason == "" && StorageUtil.GetFormValue(None, K("spot")) == None
        reason = "spot_gone"
    endif
    if reason == "" && !IsPending() && Utility.GetCurrentGameTime() >= StorageUtil.GetFloatValue(None, K("until"), 0.0)
        reason = "deadline"
    endif
    if reason != ""
        End(reason)
        return
    endif
    if IsPending() && Utility.GetCurrentGameTime() >= StorageUtil.GetFloatValue(None, K("expire"), 0.0)
        Refuse("expired")
        return
    endif
    q.RegisterForSingleUpdateGameTime(1.0)
EndFunction

; ---- the lines (D232) ----
; One DIAL per line under RotM_TalkBranch; the row is the first trait of the list the follower has,
; else 0, the plain line. The generator (rotm_contract_talk.py) checks this table against its data.

int Function LineBase(string asKind) global
    if asKind == "injured"
        return 0x813
    elseif asKind == "robbed"
        return 0x819
    elseif asKind == "done"
        return 0x81F
    endif
    return 0
EndFunction

string Function LineVariants(string asKind) global
    if asKind == "injured"
        return "-,proud,cowardly,reckless,brave,loyal"
    elseif asKind == "robbed"
        return "-,greedy,proud,cowardly,detached,honorable"
    elseif asKind == "done"
        return "-,greedy,loyal,proud"
    endif
    return "-"
EndFunction

int Function LineRow(string asKind, string[] akTraits) global
    return RowIn(LineVariants(asKind), akTraits)
EndFunction

int Function RowIn(string asVariants, string[] akTraits) global
    string[] v = PapyrusUtil.StringSplit(asVariants, ",")
    int i = 1
    while i < v.Length
        if akTraits.Find(v[i]) >= 0
            return i
        endif
        i += 1
    endWhile
    return 0
EndFunction

; How near a follower has to be to speak from where it stands.
int Function HearDistance() global
    return 512
EndFunction

; How far a follower may be for the walk to the player to start (D252).
int Function WalkRange() global
    return 2048
EndFunction

; The distance at which the walk ends and the line is said.
int Function StopDistance() global
    return 180
EndFunction

; PathToReference pace: 0.0 walks, 1.0 runs.
float Function WalkPace() global
    return 0.4
EndFunction

; Quarter seconds a walk may last.
int Function WalkTicks() global
    return 80
EndFunction

int Function HearWaitSeconds() global
    return 60
EndFunction

string Function GetWalkEvent() global
    return "RotM_ContractWalk"
EndFunction

string Function KeyWalk(string asName) global
    return "RotM_aot:walk:" + asName
EndFunction

string Function KeyLine(string asName) global
    return "RotM_aot:line:" + asName
EndFunction

; Why the player would not hear this follower now; "" when the line can be said.
string Function HearBlock(Actor akActor, int aiRange) global
    string gone = GoneReason(akActor)
    if gone != ""
        return gone
    endif
    Actor player = Game.GetPlayer()
    if Utility.IsInMenuMode()
        return "menu"
    elseif player.GetSleepState() >= 3
        return "bed"
    elseif !akActor.Is3DLoaded()
        return "no_3d"
    elseif akActor.IsInCombat() || player.IsInCombat()
        return "combat"
    elseif RotM_Talk.IsBusy(akActor) || akActor.GetCurrentScene() != None || UI.IsMenuOpen("Dialogue Menu")
        return "busy"
    elseif akActor.GetDistance(player) > aiRange
        return "far"
    endif
    return ""
EndFunction

Function TraceHeard(Actor akActor, string asKind, int aiRow, string asSaid, int aiWaited, int aiTries, string asPose) global
    int dist = -1
    string sid = ""
    if akActor != None
        sid = RotM_Derive.GetStableIdentity(akActor)
        if akActor.Is3DLoaded()
            dist = akActor.GetDistance(Game.GetPlayer()) as int
        endif
    endif
    ; aiTries: the calls made, negative when no fragment of the line ever ran.
    string started = "no"
    if aiTries > 0
        started = "yes"
    elseif aiTries < 0
        aiTries = -aiTries
    endif
    Debug.Trace("RotM_Recover: contract line sid=" + sid + " kind=" + asKind + " row=" + aiRow + " said=" + asSaid + " dist=" + dist + " bed=" + Game.GetPlayer().GetSleepState() + " wait=" + aiWaited + " started=" + started + " tries=" + aiTries + " pose=" + asPose)
EndFunction

; The lines owed after a wake-up: asKinds[i] is "" or the kind akActors[i] has to say. Each waits
; until the message boxes are closed and the player is up, then the follower walks over and says
; it, one follower at a time. Where it cannot walk, it speaks from near the player. Utility.Wait
; stands still in menus, so the limit counts seconds of play only.
Function SayWhenHeard(Actor[] akActors, string[] asKinds) global
    int owed = 0
    int i = 0
    while i < akActors.Length
        if asKinds[i] != ""
            owed += 1
        endif
        i += 1
    endWhile
    if owed == 0
        return
    endif
    int[] walks = PapyrusUtil.IntArray(akActors.Length)
    int waited = 0
    while owed > 0
        Utility.Wait(1.0)
        waited += 1
        bool spoke = false
        i = 0
        while i < akActors.Length
            string kind = asKinds[i]
            if kind != ""
                Actor a = akActors[i]
                int row = 0
                Topic tp = None
                string plugin = RotM_Exit.GetPluginFile()
                if a != None
                    row = CoinRow(kind, LineRow(kind, RotM_API.GetTraits(a)))
                    if RotM_Derive.IsPluginPresent(plugin)
                        tp = Game.GetFormFromFile(LineBase(kind) + row, plugin) as Topic
                    endif
                endif
                string said = ""
                int tries = 0
                string pose = "none"
                int range = HearDistance()
                if walks[i] < 2
                    range = WalkRange()
                endif
                string why = HearBlock(a, range)
                if why == "dead" || why == "excluded" || why == "dismissed"
                    said = "no reason=" + why
                elseif tp == None
                    said = "no reason=no_topic"
                elseif !RotM_Config.IsVoiceOn()
                    said = "no reason=muted"
                elseif why == "" && !spoke
                    if walks[i] < 2 && a.GetDistance(Game.GetPlayer()) > StopDistance() && !IsWalking()
                        walks[i] = walks[i] + 1
                        string how = Approach(a, RotM_Derive.GetStableIdentity(a))
                        if how == "away" || how == "timeout"
                            walks[i] = 2
                        endif
                    endif
                    why = HearBlock(a, HearDistance())
                    if why == ""
                        if kind == "injured"
                            pose = ShowPain(a)
                        endif
                        tries = Tell(a, tp)
                        if pose == "idle"
                            Debug.SendAnimationEvent(a, "IdleForceDefaultState")
                        endif
                        spoke = true
                        said = "yes"
                    endif
                    if a != None
                        a.ClearLookAt()
                        a.EvaluatePackage()
                    endif
                endif
                if said == "" && waited >= HearWaitSeconds()
                    if why == ""
                        why = "turn"
                    endif
                    said = "no reason=" + why
                endif
                if said != ""
                    TraceHeard(a, kind, row, said, waited, tries, pose)
                    asKinds[i] = ""
                    owed -= 1
                endif
            endif
            i += 1
        endWhile
    endWhile
EndFunction

; ---- the walk to the player (D252) ----

; True while another wake-up still walks a follower over.
bool Function IsWalking() global
    float busy = StorageUtil.GetFloatValue(None, KeyWalk("busy"), 0.0)
    float age = Utility.GetCurrentRealTime() - busy
    return busy > 0.0 && age >= 0.0 && age < 40.0
EndFunction

; One walk on a thread of its own (RotM_MealBoot.OnContractWalk): PathToReference only returns
; when the walk ends. asMode "stop" ends the one running: a new path request interrupts it.
Function Walk(Actor akActor, string asMode, int aiSeq) global
    if akActor == None
        return
    endif
    if asMode == "stop"
        akActor.PathToReference(akActor, 1.0)
        return
    endif
    bool ok = akActor.PathToReference(Game.GetPlayer(), WalkPace())
    if StorageUtil.GetIntValue(None, KeyWalk("seq"), 0) != aiSeq
        return
    endif
    int result = 2
    if ok
        result = 1
    endif
    StorageUtil.SetIntValue(None, KeyWalk("result"), result)
EndFunction

; Walks the follower up to the player, looking at them, and returns how the walk ended.
string Function Approach(Actor akActor, string asSid) global
    Actor player = Game.GetPlayer()
    Quest host = Game.GetFormFromFile(RotM_Exit.GetExitQuestFormId(), RotM_Exit.GetPluginFile()) as Quest
    if host == None
        return "nopath"
    endif
    float t0 = Utility.GetCurrentRealTime()
    StorageUtil.SetFloatValue(None, KeyWalk("busy"), t0)
    int seq = StorageUtil.GetIntValue(None, KeyWalk("seq"), 0) + 1
    StorageUtil.SetIntValue(None, KeyWalk("seq"), seq)
    StorageUtil.SetIntValue(None, KeyWalk("result"), 0)
    Cell here = player.GetParentCell()
    float x = player.GetPositionX()
    float y = player.GetPositionY()
    float from = akActor.GetDistance(player)
    float best = from
    akActor.SetLookAt(player)
    host.RegisterForModEvent(GetWalkEvent(), "OnContractWalk")
    akActor.SendModEvent(GetWalkEvent(), "to", seq as float)
    int ticks = 0
    string how = ""
    float dist = from
    while how == ""
        Utility.Wait(0.25)
        ticks += 1
        dist = akActor.GetDistance(player)
        string why = HearBlock(akActor, 100000)
        Cell now = player.GetParentCell()
        float dx = player.GetPositionX() - x
        float dy = player.GetPositionY() - y
        int result = StorageUtil.GetIntValue(None, KeyWalk("result"), 0)
        if why != "" && why != "menu"
            how = why
        elseif now != here && ((here != None && here.IsInterior()) || (now != None && now.IsInterior()))
            how = "cell"
        elseif dist <= StopDistance()
            how = "arrived"
        elseif dist > best + 400.0 && dx * dx + dy * dy > 160000.0
            how = "away"
        elseif result == 1
            how = "near"
        elseif result == 2
            how = "nopath"
        elseif ticks >= WalkTicks()
            how = "timeout"
        endif
        if dist < best
            best = dist
        endif
    endWhile
    StorageUtil.SetIntValue(None, KeyWalk("seq"), seq + 1)
    akActor.SendModEvent(GetWalkEvent(), "stop", 0.0)
    StorageUtil.UnsetFloatValue(None, KeyWalk("busy"))
    Debug.Trace("RotM_Recover: contract walk sid=" + asSid + " from=" + (from as int) + " to=" + (dist as int) + " secs=" + ((Utility.GetCurrentRealTime() - t0) as int) + " end=" + how)
    return how
EndFunction

; ---- the line itself (D252) ----

; A hurt follower shows it while telling. EVG Conditional Idles, when present and on, poses
; anyone under half health; without it the vanilla standing pain idle is played.
string Function ShowPain(Actor akActor) global
    string evg = "EVGConditionalIdles.esp"
    if RotM_Derive.IsPluginPresent(evg)
        GlobalVariable on = Game.GetFormFromFile(0x00000D6D, evg) as GlobalVariable
        if on != None && on.GetValue() == 1.0
            return "evg"
        endif
    endif
    Idle pain = Game.GetFormFromFile(0x000D8735, "Skyrim.esm") as Idle
    if pain != None && akActor.PlayIdle(pain)
        return "idle"
    endif
    return "none"
EndFunction

; Called by the fragments of the injured, robbed, done and trifle INFOs (TIF__RotM_ContractLine).
Function LineRan(ObjectReference akSpeaker, string asPart) global
    if akSpeaker == None || StorageUtil.GetFormValue(None, KeyLine("actor")) != akSpeaker as Form
        return
    endif
    StorageUtil.SetIntValue(None, KeyLine(asPart), 1)
    if asPart == "begin"
        StorageUtil.SetIntValue(None, KeyLine("beginseen"), 1)
    endif
EndFunction

bool Function LineStarted() global
    return StorageUtil.GetIntValue(None, KeyLine("begin"), 0) == 1 || StorageUtil.GetIntValue(None, KeyLine("end"), 0) == 1
EndFunction

; Says the line, and says it again while no fragment of it runs, three calls at most. Returns the
; calls made, negative when the line never ran. Holds until the line ends.
int Function Tell(Actor akActor, Topic akTopic) global
    StorageUtil.SetFormValue(None, KeyLine("actor"), akActor)
    akActor.SetLookAt(Game.GetPlayer())
    int tries = 0
    bool started = false
    bool go = true
    while go && !started && tries < 3
        StorageUtil.SetIntValue(None, KeyLine("begin"), 0)
        StorageUtil.SetIntValue(None, KeyLine("end"), 0)
        akActor.Say(akTopic)
        tries += 1
        ; 2 s for the line to start. Until a start was ever seen, a whole line is waited for, so
        ; an engine that only runs the end fragment never makes the follower repeat itself.
        int limit = 32
        if StorageUtil.GetIntValue(None, KeyLine("beginseen"), 0) == 1
            limit = 8
        endif
        int t = 0
        while t < limit && !LineStarted()
            Utility.Wait(0.25)
            t += 1
        endWhile
        started = LineStarted()
        go = HearBlock(akActor, HearDistance()) == ""
    endWhile
    if started
        int held = 0
        while held < 32 && StorageUtil.GetIntValue(None, KeyLine("end"), 0) == 0
            Utility.Wait(0.25)
            held += 1
        endWhile
    endif
    StorageUtil.UnsetFormValue(None, KeyLine("actor"))
    if started
        return tries
    endif
    return -tries
EndFunction

; Also plays the rescue lines of RotM_Capture (D239), from its own table.
; said=yes means the line started (Tell). The rescue lines carry no fragment, so for them a start
; cannot be seen: said=called.
Function SayFrom(Actor akActor, string asSid, string asKind, int aiBase, string asVariants) global
    if akActor == None
        return
    endif
    int row = CoinRow(asKind, RowIn(asVariants, RotM_API.GetTraits(akActor)))
    Topic tp = None
    string plugin = RotM_Exit.GetPluginFile()
    if aiBase > 0 && RotM_Derive.IsPluginPresent(plugin)
        tp = Game.GetFormFromFile(aiBase + row, plugin) as Topic
    endif
    string said = "no reason=no_topic"
    if tp != None
        if !RotM_Config.IsVoiceOn()
            said = "no reason=muted"
        else
            Utility.Wait(1.0)
            if RotM_Talk.IsBusy(akActor)
                said = "no reason=busy"
            elseif asKind == "rescued"
                akActor.Say(tp)
                said = "called"
            else
                if Tell(akActor, tp) > 0
                    said = "yes"
                else
                    said = "no reason=not_started"
                endif
                akActor.ClearLookAt()
            endif
        endif
    endif
    Debug.Trace("RotM_Recover: contract line sid=" + asSid + " kind=" + asKind + " row=" + row + " said=" + said)
EndFunction
