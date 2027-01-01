Scriptname RotM_Wallet Hidden
; Rulers of the Mind - Phase 5 - wallet and economic autonomy (D-7/D-8/D-9/D-25)
; E1: two counters per follower, SKSE co-save via StorageUtil (ObjKey None), RotM_wallet_* keys
;     keys wallet_received_<stableId> / wallet_earned_<stableId> via RotM_Derive.GetStableIdentity
;     default 0, non-negative, clamped. API: GetGoldReceived/Earned/Total, SpendGold earned-first,
;     GiveGoldFromPlayer (received). Log RotM_Wallet: <stableId> received=<r> earned=<e> total=<t>
; E2: autonomous looting - when ShouldActAutonomously authorizes (Phase 4 E3 housecarl PlayerHousecarlFaction 0xA2C8D + approval<=-50, D012)
;     loot goes to earned, per event with no polling (function called by an event, no loop). Loyal blocks it.
;     Log RotM_Wallet: loot <stableId> earned+<n> total=<t>
; E3: in-person buy/sell + refusal/protection (D-7/D-8/D-9) - only same cell/short distance and the
;     vendor's own working hours (Phase 5b E3, D060: read from the vendor faction, no fixed 8-20).
;     Outside -> refusal vendor_closed|too_far
;     wallet untouched. Debits/credits earned first. D-8: ShouldTrade/IsProtectedItem (equipped/keyword)
;     as a flag; if the A-1/A-2 surface is negative (measured: EquipVeto only equips, Barter/ContainerMenu have no veto),
;     it delivers a flag without faking a block (pure counter + recorded pending item).
; D-25 two counters with earned-first, P-12, A-1/A-2 measured before proposing D-8.

; ---- file / keys ----

string Function GetReceivedKeyPrefix() global
    return "RotM_wallet_received_"
EndFunction

string Function GetEarnedKeyPrefix() global
    return "RotM_wallet_earned_"
EndFunction

string Function GetReceivedKeyForStableId(string stableId) global
    if stableId == ""
        return ""
    endif
    return GetReceivedKeyPrefix() + stableId
EndFunction

string Function GetEarnedKeyForStableId(string stableId) global
    if stableId == ""
        return ""
    endif
    return GetEarnedKeyPrefix() + stableId
EndFunction

string Function GetReceivedKey(Actor akActor) global
    if akActor == None
        return ""
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return ""
    endif
    return GetReceivedKeyForStableId(sid)
EndFunction

string Function GetEarnedKey(Actor akActor) global
    if akActor == None
        return ""
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return ""
    endif
    return GetEarnedKeyForStableId(sid)
EndFunction

; ---- clamp ----

int Function ClampWallet(int value) global
    if value < 0
        return 0
    endif
    return value
EndFunction

; ---- core get/set ----

int Function GetGoldReceivedByStableId(string stableId) global
    if stableId == ""
        return 0
    endif
    string jKey = GetReceivedKeyForStableId(stableId)
    int v = 0
    if StorageUtil.HasIntValue(None, jKey)
        v = StorageUtil.GetIntValue(None, jKey, 0)
    else
        v = 0
    endif
    v = ClampWallet(v)
    return v
EndFunction

int Function GetGoldReceived(Actor akActor) global
    if akActor == None
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return 0
    endif
    return GetGoldReceivedByStableId(sid)
EndFunction

int Function GetGoldEarnedByStableId(string stableId) global
    if stableId == ""
        return 0
    endif
    string jKey = GetEarnedKeyForStableId(stableId)
    int v = 0
    if StorageUtil.HasIntValue(None, jKey)
        v = StorageUtil.GetIntValue(None, jKey, 0)
    else
        v = 0
    endif
    v = ClampWallet(v)
    return v
EndFunction

int Function GetGoldEarned(Actor akActor) global
    if akActor == None
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return 0
    endif
    return GetGoldEarnedByStableId(sid)
EndFunction

int Function GetGoldTotalByStableId(string stableId) global
    if stableId == ""
        return 0
    endif
    int r = GetGoldReceivedByStableId(stableId)
    int e = GetGoldEarnedByStableId(stableId)
    return r + e
EndFunction

int Function GetGoldTotal(Actor akActor) global
    if akActor == None
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return 0
    endif
    return GetGoldTotalByStableId(sid)
EndFunction

; Sum by AdjustIntValue; a counter never stays below zero.
Function AdjustGoldReceivedByStableId(string stableId, int delta) global
    string jKey = GetReceivedKeyForStableId(stableId)
    if StorageUtil.AdjustIntValue(None, jKey, delta) < 0
        StorageUtil.SetIntValue(None, jKey, 0)
    endif
EndFunction

Function AdjustGoldEarnedByStableId(string stableId, int delta) global
    string jKey = GetEarnedKeyForStableId(stableId)
    if StorageUtil.AdjustIntValue(None, jKey, delta) < 0
        StorageUtil.SetIntValue(None, jKey, 0)
    endif
EndFunction

Function SetGoldReceivedByStableId(string stableId, int value) global
    if stableId == ""
        return
    endif
    int clamped = ClampWallet(value)
    string jKey = GetReceivedKeyForStableId(stableId)
    StorageUtil.SetIntValue(None, jKey, clamped)
EndFunction

Function SetGoldEarnedByStableId(string stableId, int value) global
    if stableId == ""
        return
    endif
    int clamped = ClampWallet(value)
    string jKey = GetEarnedKeyForStableId(stableId)
    StorageUtil.SetIntValue(None, jKey, clamped)
EndFunction

; ---- trace ----

Function TraceWalletByStableId(string stableId, string tag) global
    int r = GetGoldReceivedByStableId(stableId)
    int e = GetGoldEarnedByStableId(stableId)
    int t = r + e
    Debug.Trace("RotM_Wallet: " + tag + " " + stableId + " received=" + r + " earned=" + e + " total=" + t)
EndFunction

Function TraceWallet(Actor akActor, string tag) global
    if akActor == None
        Debug.Trace("RotM_Wallet: " + tag + " None received=0 earned=0 total=0")
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        Debug.Trace("RotM_Wallet: " + tag + " NoneSid received=0 earned=0 total=0")
        return
    endif
    int r = GetGoldReceivedByStableId(sid)
    int e = GetGoldEarnedByStableId(sid)
    int t = r + e
    Debug.Trace("RotM_Wallet: " + sid + " received=" + r + " earned=" + e + " total=" + t + " tag=" + tag)
EndFunction

; ============================================================
; E1 - carteira: give, add earned, spend earned-first
; ============================================================

; Gold received from the player -> received counter. Does not touch the vanilla inventory (D-8: untouchable).
Function GiveGoldFromPlayerByStableId(string stableId, int amount) global
    if stableId == ""
        return
    endif
    if amount <= 0
        TraceWalletByStableId(stableId, "give_ignored")
        return
    endif
    AdjustGoldReceivedByStableId(stableId, amount)
    int r = GetGoldReceivedByStableId(stableId)
    int e = GetGoldEarnedByStableId(stableId)
    int t = r + e
    Debug.Trace("RotM_Wallet: " + stableId + " received=" + r + " earned=" + e + " total=" + t + " give+" + amount)
EndFunction

Function GiveGoldFromPlayer(Actor akActor, int amount) global
    if akActor == None
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return
    endif
    GiveGoldFromPlayerByStableId(sid, amount)
EndFunction

; Gold earned (looting, selling) -> earned counter.
Function AddEarnedGoldByStableId(string stableId, int amount) global
    if stableId == ""
        return
    endif
    if amount <= 0
        TraceWalletByStableId(stableId, "addEarned_ignored")
        return
    endif
    AdjustGoldEarnedByStableId(stableId, amount)
    int r = GetGoldReceivedByStableId(stableId)
    int e = GetGoldEarnedByStableId(stableId)
    int t = r + e
    Debug.Trace("RotM_Wallet: " + stableId + " received=" + r + " earned=" + e + " total=" + t + " earned+" + amount)
EndFunction

Function AddEarnedGold(Actor akActor, int amount) global
    if akActor == None
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return
    endif
    AddEarnedGoldByStableId(sid, amount)
EndFunction

; Spends gold: earned first, then received. Returns true if the balance was enough.
bool Function SpendGoldByStableId(string stableId, int amount) global
    if stableId == ""
        return false
    endif
    if amount <= 0
        return true
    endif
    int r = GetGoldReceivedByStableId(stableId)
    int e = GetGoldEarnedByStableId(stableId)
    int t = r + e
    if amount > t
        Debug.Trace("RotM_Wallet: " + stableId + " received=" + r + " earned=" + e + " total=" + t + " spend_fail amount=" + amount)
        return false
    endif
    int fromEarned = amount
    if fromEarned > e
        fromEarned = e
    endif
    int fromReceived = amount - fromEarned
    AdjustGoldEarnedByStableId(stableId, -fromEarned)
    AdjustGoldReceivedByStableId(stableId, -fromReceived)
    int r2 = GetGoldReceivedByStableId(stableId)
    int e2 = GetGoldEarnedByStableId(stableId)
    int t2 = r2 + e2
    Debug.Trace("RotM_Wallet: " + stableId + " received=" + r2 + " earned=" + e2 + " total=" + t2 + " spend-" + amount + " fromEarned=" + fromEarned + " fromReceived=" + fromReceived)
    return true
EndFunction

bool Function SpendGold(Actor akActor, int amount) global
    if akActor == None
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return false
    endif
    return SpendGoldByStableId(sid, amount)
EndFunction

; Phase 6 E2 (D-25/D-7 craft): spends ONLY from the earned counter - own crafting is
; the follower's work, so it does not reach the gold the player gave (received).
; false when earned < amount; in that case neither counter changes.
bool Function SpendEarnedGoldByStableId(string stableId, int amount) global
    if stableId == ""
        return false
    endif
    if amount <= 0
        return true
    endif
    int paid = GetGoldEarnedByStableId(stableId)
    if amount > paid
        int r0 = GetGoldReceivedByStableId(stableId)
        Debug.Trace("RotM_Wallet: " + stableId + " earned=" + paid + " received=" + r0 + " spend_earned_fail amount=" + amount)
        return false
    endif
    AdjustGoldEarnedByStableId(stableId, -amount)
    int r = GetGoldReceivedByStableId(stableId)
    int e = GetGoldEarnedByStableId(stableId)
    Debug.Trace("RotM_Wallet: " + stableId + " received=" + r + " earned=" + e + " total=" + (r + e) + " spend_earned-" + amount)
    return true
EndFunction

bool Function SpendEarnedGold(Actor akActor, int amount) global
    if akActor == None
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return false
    endif
    return SpendEarnedGoldByStableId(sid, amount)
EndFunction

; Clears the wallet (for test/isolation). Not a D-19 output.
bool Function ClearWalletByStableId(string stableId) global
    if stableId == ""
        return false
    endif
    string kR = GetReceivedKeyForStableId(stableId)
    string kE = GetEarnedKeyForStableId(stableId)
    bool okR = StorageUtil.UnsetIntValue(None, kR)
    bool okE = StorageUtil.UnsetIntValue(None, kE)
    Debug.Trace("RotM_Wallet: " + stableId + " clear received=" + okR + " earned=" + okE)
    return okR || okE
EndFunction

bool Function ClearWallet(Actor akActor) global
    if akActor == None
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return false
    endif
    return ClearWalletByStableId(sid)
EndFunction

; ============================================================
; E2 - autonomous looting (D-7) per event, no polling
; ============================================================
; No-polling event: function called by an event (e.g. loot, container OnItemAdded,
; or an autonomy trigger). There is no RegisterForUpdate/Wait. The gating is ShouldActAutonomously
; (Phase 4 E3: housecarl with approval<=-50 -> false). Loyal is blocked.
; If a future trait parametrizes looting, this function gains weight; today it is a stub trait (approval).

bool Function TryAutoLootGoldByStableId(string stableId, bool isHousecarl, int approval, int amount) global
    if stableId == ""
        return false
    endif
    if amount <= 0
        return false
    endif
    bool canAct = RotM_Approval.ShouldActAutonomouslyByStableId(stableId, isHousecarl, approval)
    if !canAct
        int r = GetGoldReceivedByStableId(stableId)
        int e = GetGoldEarnedByStableId(stableId)
        int t = r + e
        Debug.Trace("RotM_Wallet: loot " + stableId + " blocked approval=" + approval + " housecarl=" + isHousecarl + " total=" + t)
        return false
    endif
    AddEarnedGoldByStableId(stableId, amount)
    int r2 = GetGoldReceivedByStableId(stableId)
    int e2 = GetGoldEarnedByStableId(stableId)
    int t2 = r2 + e2
    Debug.Trace("RotM_Wallet: loot " + stableId + " earned+" + amount + " total=" + t2)
    return true
EndFunction

bool Function TryAutoLootGold(Actor akFollower, int amount) global
    if akFollower == None
        return false
    endif
    if amount <= 0
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akFollower)
    if sid == ""
        return false
    endif
    bool isH = RotM_Panel.IsHousecarl(akFollower)
    ; D028/D054: the loot gate reads the EFFECTIVE approval (stored + needs shift), the same
    ; value ShouldActAutonomously reads, not the stored one.
    int ap = RotM_Approval.GetApproval(akFollower)
    int eff = RotM_Approval.GetEffectiveApprovalByStableId(sid, ap, RotM_Approval.GetNeedsShift(akFollower))
    bool looted = TryAutoLootGoldByStableId(sid, isH, eff, amount)
    if looted
        RotM_Talk.Request(RotM_Talk.ChildLoot(amount), akFollower)
    endif
    return looted
EndFunction

; ---- C3 E3 (D054): the game trigger of the loot ----
; The follower gets the ability RotM_MealAbility (same MGEF as the player's meal hook) and its
; RotM_MealEffect registers an inventory filter on Gold; OnItemAdded reaches HandleGoldAdded.
; Source container: the player = a gift (not loot, ignored here); anything else (corpse, chest,
; the ground) = loot. No polling.
Function HandleGoldAdded(Actor akFollower, int aiCount, ObjectReference akSource) global
    if akFollower == None || aiCount <= 0
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akFollower)
    bool isF = RotM_Follower.IsFollower(akFollower)
    bool fromPlayer = akSource != None && akSource == (Game.GetPlayer() as ObjectReference)
    Debug.Trace("RotM_Wallet: goldadded sid=" + sid + " count=" + aiCount + " fromplayer" + RotM_Panel.LogBool(fromPlayer) + " isfollower" + RotM_Panel.LogBool(isF))
    if !isF || fromPlayer
        return
    endif
    ; Phase 15 E3 (D231, D234): gold the recover quest gave back, or the guild paid, is already counted as earned.
    if RotM_Recover.ConsumeGoldBack(sid, aiCount)
        Debug.Trace("RotM_Wallet: goldadded sid=" + sid + " count=" + aiCount + " skip=goldback")
        return
    endif
    TryAutoLootGold(akFollower, aiCount)
EndFunction

Function ArmLootAbility(Actor[] akFollowers) global
    Spell ability = RotM_Needs.GetMealAbility()
    if ability == None
        return
    endif
    int i = 0
    while i < akFollowers.Length
        Actor a = akFollowers[i]
        if a != None && a != Game.GetPlayer() && !a.HasSpell(ability)
            bool added = a.AddSpell(ability, false)
            Debug.Trace("RotM_Wallet: lootability sid=" + RotM_Derive.GetStableIdentity(a) + " added" + RotM_Panel.LogBool(added))
        endif
        i += 1
    endWhile
EndFunction

Function DisarmLootAbility(Actor akActor) global
    Spell ability = RotM_Needs.GetMealAbility()
    if ability == None || akActor == None || akActor == Game.GetPlayer()
        return
    endif
    if akActor.HasSpell(ability)
        akActor.RemoveSpell(ability)
        Debug.Trace("RotM_Wallet: lootability removed sid=" + RotM_Derive.GetStableIdentity(akActor))
    endif
EndFunction

; ============================================================
; E3 - in-person buy/sell + refusal/protection (D-7/D-8/D-9)
; ============================================================
; D-9: in person only, vendor during working hours, never through an abstracted script.
; Documented heuristic: same cell OR distance < 1024.
; Phase 5b E3 (D060), from the fase5b-sonda measurement:
;   is a vendor  = member of JobMerchantFaction 0x51596 OR PO3 GetVendorFaction(v) != None.
;                  Faction.IsVendor() is NOT used: it answered False with the Vendor flag set.
;   open now     = GetVendorFaction(v) != None (it turns None when the vendor is off duty) AND the
;                  game hour inside GetVendorStartHour..GetVendorEndHour of that faction, wrapping
;                  past midnight; start == end counts as closed and leaves a log line.
; Outside -> refusal vendor_closed|too_far|no_vendor, wallet untouched.
; D-8: ShouldTrade (flag) and IsProtectedItem (equipped/keyword) - if the A-1/A-2 surface is negative,
; it delivers a flag without faking a block (the consumer decides). A-1/A-2 measurement: EquipVeto only equips
; (ActorEquipManager::EquipObject), BarterMenu/ContainerMenu/GiftMenu have no native veto.
; There is no OnBarterVeto/ContainerVeto in Papyrus.

Faction Function GetMerchantFaction() global
    Form f = Game.GetFormFromFile(0x00051596, "Skyrim.esm")
    return f as Faction
EndFunction

; PO3 GetVendorFaction (PO3_SKSEFunctions.psc l. 91). None when PO3 is absent.
Faction Function GetVendorFactionOf(Actor akVendor) global
    if akVendor == None || !RotM_Exit.IsPo3Present()
        return None
    endif
    return PO3_SKSEFunctions.GetVendorFaction(akVendor)
EndFunction

bool Function IsVendor(Actor akVendor) global
    if akVendor == None
        return false
    endif
    Faction mf = GetMerchantFaction()
    if mf != None && akVendor.IsInFaction(mf)
        return true
    endif
    return GetVendorFactionOf(akVendor) != None
EndFunction

float Function GetGameHour() global
    float gt = Utility.GetCurrentGameTime()
    return (gt - Math.Floor(gt)) * 24.0
EndFunction

; Hour window of a vendor faction; it may wrap past midnight (start > end).
bool Function IsHourInWindow(float hour, int startH, int endH) global
    if startH == endH
        return false
    endif
    if startH < endH
        return hour >= startH && hour < endH
    endif
    return hour >= startH || hour < endH
EndFunction

; F2 (D060): the vendor faction is present only while the vendor works (measured: Belethor at 21h
; answers None and walks the street), and the hours come from that faction (Elrindir 0-24).
bool Function IsVendorOpenNow(Actor akVendor) global
    Faction vf = GetVendorFactionOf(akVendor)
    if vf == None
        return false
    endif
    int sh = vf.GetVendorStartHour()
    int eh = vf.GetVendorEndHour()
    if sh == eh
        Debug.Trace("RotM_Wallet: vendorhours closed reason=start_equals_end vendor=" + akVendor.GetDisplayName() + " start=" + sh + " end=" + eh)
        return false
    endif
    return IsHourInWindow(GetGameHour(), sh, eh)
EndFunction

; The vendor's merchant chest (SKSE Faction.GetMerchantContainer, Faction.psc l. 124); None when
; the vendor is off duty or has no chest.
ObjectReference Function GetVendorChest(Actor akVendor) global
    Faction vf = GetVendorFactionOf(akVendor)
    if vf == None
        return None
    endif
    return vf.GetMerchantContainer()
EndFunction

bool Function IsNearby(Actor akFollower, Actor akVendor) global
    if akFollower == None || akVendor == None
        return false
    endif
    Cell cF = akFollower.GetParentCell()
    Cell cV = akVendor.GetParentCell()
    if cF != None && cV != None && cF == cV
        return true
    endif
    float d = akFollower.GetDistance(akVendor)
    if d < 1024.0
        return true
    endif
    return false
EndFunction

string Function GetTradeRefusalReason(Actor akFollower, Actor akVendor) global
    if akVendor == None
        return "no_vendor"
    endif
    if !IsVendor(akVendor)
        return "no_vendor"
    endif
    if !IsVendorOpenNow(akVendor)
        return "vendor_closed"
    endif
    if !IsNearby(akFollower, akVendor)
        return "too_far"
    endif
    return ""
EndFunction

bool Function ShouldTrade(Actor akFollower, Actor akVendor) global
    string reason = GetTradeRefusalReason(akFollower, akVendor)
    return reason == ""
EndFunction

; D-9/D054: the stable id has no Actor, so the follower is looked up among the current group and
; its PRESENCE is checked like the Actor variants do. Not in the group = absent = refused.
Actor Function FindFollowerByStableId(string stableId) global
    Actor[] fs = RotM_Follower.GetFollowers()
    int i = 0
    while i < fs.Length
        if fs[i] != None && RotM_Derive.GetStableIdentity(fs[i]) == stableId
            return fs[i]
        endif
        i += 1
    endWhile
    return None
EndFunction

string Function GetTradeRefusalReasonByStableId(string stableId, Actor akVendor) global
    Actor f = FindFollowerByStableId(stableId)
    if f == None
        return "follower_absent"
    endif
    return GetTradeRefusalReason(f, akVendor)
EndFunction

bool Function ShouldTradeByStableId(string stableId, Actor akVendor) global
    return GetTradeRefusalReasonByStableId(stableId, akVendor) == ""
EndFunction

; Protection of valuables: equipped or an expensive keyword. With no native container veto (A-1/A-2 negative),
; this function is a flag for the consumer; the real block is a future re-equip/substitute via EquipVeto
; when it is equipment, not a swap.
bool Function IsProtectedItem(Actor akFollower, Form akItem) global
    if akFollower == None || akItem == None
        return false
    endif
    if akFollower.IsEquipped(akItem)
        return true
    endif
    ; value keyword: e.g. ArmorJewelry / Weapon etc may go here; for now only equipped items are protected
    ; Future extension: HasKeyword WornHasKeyword for VendorItemArrow etc
    return false
EndFunction

; Buy: the follower pays price to the vendor. Debits earned first. Only in person + within hours.
bool Function TryPurchaseByStableId(string stableId, Actor akVendor, int price) global
    if stableId == ""
        return false
    endif
    if price <= 0
        return false
    endif
    string vendorId = ""
    if akVendor
        vendorId = RotM_Derive.GetStableIdentity(akVendor)
        if vendorId == ""
            vendorId = akVendor.GetDisplayName()
        endif
    endif
    string reason = GetTradeRefusalReasonByStableId(stableId, akVendor)
    if reason != ""
        int r = GetGoldReceivedByStableId(stableId)
        int e = GetGoldEarnedByStableId(stableId)
        int t = r + e
        Debug.Trace("RotM_Wallet: barter " + stableId + " vendor=" + vendorId + " ok=0 reason=" + reason + " price=" + price + " total=" + t)
        return false
    endif
    bool ok = SpendGoldByStableId(stableId, price)
    int r2 = GetGoldReceivedByStableId(stableId)
    int e2 = GetGoldEarnedByStableId(stableId)
    int t2 = r2 + e2
    string okStr = "0"
    if ok
        okStr = "1"
    endif
    Debug.Trace("RotM_Wallet: barter " + stableId + " vendor=" + vendorId + " ok=" + okStr + " total=" + t2 + " price=" + price)
    return ok
EndFunction

bool Function TryPurchase(Actor akFollower, Actor akVendor, int price) global
    if akFollower == None
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akFollower)
    if sid == ""
        return false
    endif
    string reason = GetTradeRefusalReason(akFollower, akVendor)
    string vendorId = ""
    if akVendor
        vendorId = RotM_Derive.GetStableIdentity(akVendor)
        if vendorId == ""
            vendorId = akVendor.GetDisplayName()
        endif
        if vendorId == ""
            vendorId = "vendor"
        endif
    else
        vendorId = "None"
    endif
    if reason != ""
        int r = GetGoldReceivedByStableId(sid)
        int e = GetGoldEarnedByStableId(sid)
        int t = r + e
        Debug.Trace("RotM_Wallet: barter " + sid + " vendor=" + vendorId + " ok=0 reason=" + reason + " price=" + price + " total=" + t)
        RotM_Talk.Request("refuse_trade", akFollower)
        return false
    endif
    bool ok = SpendGoldByStableId(sid, price)
    int r2 = GetGoldReceivedByStableId(sid)
    int e2 = GetGoldEarnedByStableId(sid)
    int t2 = r2 + e2
    string okStr = "0"
    if ok
        okStr = "1"
    endif
    Debug.Trace("RotM_Wallet: barter " + sid + " vendor=" + vendorId + " ok=" + okStr + " total=" + t2 + " price=" + price)
    if ok
        RotM_Talk.Request(RotM_Talk.ChildBuy(price, RotM_Talk.IsInnkeeper(akVendor)), akFollower)
    endif
    return ok
EndFunction

; Sell: the follower receives price from the vendor (earned). Only in person + within hours.
bool Function TrySaleByStableId(string stableId, Actor akVendor, int price) global
    if stableId == ""
        return false
    endif
    if price <= 0
        return false
    endif
    string reason = GetTradeRefusalReasonByStableId(stableId, akVendor)
    string vendorId = ""
    if akVendor
        vendorId = RotM_Derive.GetStableIdentity(akVendor)
        if vendorId == ""
            vendorId = akVendor.GetDisplayName()
        endif
    endif
    if reason != ""
        int r = GetGoldReceivedByStableId(stableId)
        int e = GetGoldEarnedByStableId(stableId)
        int t = r + e
        Debug.Trace("RotM_Wallet: barter " + stableId + " vendor=" + vendorId + " ok=0 reason=" + reason + " sale=" + price + " total=" + t)
        return false
    endif
    AddEarnedGoldByStableId(stableId, price)
    int r2 = GetGoldReceivedByStableId(stableId)
    int e2 = GetGoldEarnedByStableId(stableId)
    int t2 = r2 + e2
    Debug.Trace("RotM_Wallet: barter " + stableId + " vendor=" + vendorId + " ok=1 total=" + t2 + " sale=" + price)
    return true
EndFunction

bool Function TrySale(Actor akFollower, Actor akVendor, int price) global
    if akFollower == None
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akFollower)
    if sid == ""
        return false
    endif
    string reason = GetTradeRefusalReason(akFollower, akVendor)
    string vendorId = ""
    if akVendor
        vendorId = RotM_Derive.GetStableIdentity(akVendor)
        if vendorId == ""
            vendorId = akVendor.GetDisplayName()
        endif
        if vendorId == ""
            vendorId = "vendor"
        endif
    else
        vendorId = "None"
    endif
    if reason != ""
        int r = GetGoldReceivedByStableId(sid)
        int e = GetGoldEarnedByStableId(sid)
        int t = r + e
        Debug.Trace("RotM_Wallet: barter " + sid + " vendor=" + vendorId + " ok=0 reason=" + reason + " sale=" + price + " total=" + t)
        RotM_Talk.Request("refuse_trade", akFollower)
        return false
    endif
    AddEarnedGoldByStableId(sid, price)
    int r2 = GetGoldReceivedByStableId(sid)
    int e2 = GetGoldEarnedByStableId(sid)
    int t2 = r2 + e2
    Debug.Trace("RotM_Wallet: barter " + sid + " vendor=" + vendorId + " ok=1 total=" + t2 + " sale=" + price)
    RotM_Talk.Request(RotM_Talk.ChildSell(price), akFollower)
    return true
EndFunction

; Alias for the criterion: generic buy/sell (readability)
bool Function TryBarterPurchase(Actor akFollower, Actor akVendor, int price) global
    return TryPurchase(akFollower, akVendor, price)
EndFunction

bool Function TryBarterSale(Actor akFollower, Actor akVendor, int price) global
    return TrySale(akFollower, akVendor, price)
EndFunction
