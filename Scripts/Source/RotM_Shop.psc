Scriptname RotM_Shop Hidden
; Rulers of the Mind - Phase 5b E3 - the follower's trip to a shop: ask, wait, walk, trade.
;
; TRIGGER (D058, D063)
;   The player enters a city or town (OnLocationChange on the player's ability effect,
;   RotM_MealEffect; new location with LocTypeCity 0x013168 or LocTypeTown 0x013166, coming from
;   outside that city). One follower per trip: the first autonomous follower (ShouldActAutonomously,
;   D-24), not dead, not in combat, with something to trade.
;
; FLOW (one trip at a time, state in StorageUtil with ObjKey None, D044)
;   near  - 5b E10 (D080): the vendors the choice accepts (open, a trade the follower wants) are
;           kept, and the request waits (state Near, a tick every GetNearTickSeconds on the quest)
;           until the follower stands within GetNearDistance of one of them for GetNearHoldSeconds,
;           on any floor. Only then the try is spent and the ask runs.
;   ask   - a short notification; the anchor is the player's cell and position.
;   wait  - RegisterForSingleUpdate ticks on the quest RotM_ExitQuest (script RotM_MealBoot); the
;           player must stay in the anchor cell (or, outdoors, inside the anchor radius) for the
;           wait time, or the trip ends with reason player_left.
;   go    - 5b E10 (D081, D082): a scene of the plugin. The quest RotM_ShopTripQuest gets the
;           follower and the vendor in its two aliases (ReferenceAlias.ForceRefTo), the scene
;           RotM_ShopTripScene runs a travel package to the vendor alias (phase 1) and a short
;           timer (phase 2). While it runs the follower's WaitingForPlayer is 1, the old value kept.
;           A tick every GetSceneTickSeconds watches: arrival (the package action done, or within
;           GetSceneArriveDistance), no progress (GetSceneStallSeconds), the deadline
;           (GetSceneDeadlineSeconds), combat, the follower gone, the player out of the city.
;   arrive- RotM_Wallet.GetTradeRefusalReason again with the vendor, then the trade.
;   trade - sell what the follower looted and does not protect, then buy consumables by pole,
;           then gear with what is left (E4): at most one weapon and one armor piece, by class
;           (D-31, D067) and the dominant pole's criterion (D068), only when it beats the equipped
;           item by that criterion; equipped without locking it (D070).
;   end   - every exit of a trip that started the scene (arrived and traded, gave up, load) stops
;           the scene and the quest, gives WaitingForPlayer back and has the follower evaluate its
;           package again (SceneEnd). The scene is temporary and hands the follower back to its
;           framework: no package override, no linked ref, no package that stays on (D082).
;
; WHEN IT CANNOT (D058): give up at once, a notification with the reason, try again on the next
; trigger, capped per city and per game day. Reasons: no_vendor, vendor_closed, no_gold,
; nothing_to_trade, player_left, timeout, cap, scene_busy, scene_failed, combat, follower_absent
; (and, from the stall and the arrival gate, too_far; at the end of the wait, follower_away).
;
; 5b E11: at the end of the wait the follower is checked against the vendor again - another cell
;   indoors, another space, or beyond GetAwayDistanceExterior outdoors ends the request with
;   follower_away before the scene (D084). Every exit of a running trip claims it first through
;   ClaimTripEnd, the load included (D083). One "shop scene after" line per trip, GetAfterSeconds
;   after the scene end, tells whether the follower follows the player again (D085).
;
; OUTSIDE THE WALLS (5b E7, D076): a walled city's Location also covers cells outside the walls, in
;   another worldspace than its vendors. There the request waits (state Pending) until the player
;   reaches the vendors' space, at most GetPendingSeconds; leaving the city drops it.
; THE CHOICE (5b E7, D077): the same choice as D066/D071, from one loot pass per follower and one
;   chest pass per vendor, the faction members split among mod-event workers.
;
; LOG: one line per decision, "RotM_Shop: shop
;   vendor|scan|pending|pending_done|pending_drop|near|ask|scene start|scene arrived|scene end|
;   scene refused|trade|giveup ...".
; Initial values below are starting points, tuned in the final test (D-15, D062, D064).

; ============================================================
; tuning
; ============================================================

float Function GetWaitSeconds() global
    return 60.0
EndFunction

float Function GetTickSeconds() global
    return 5.0
EndFunction

float Function GetAnchorRadius() global
    return 512.0
EndFunction

; 5b E10 (D080): the request waits until the follower stands this close to an accepted vendor
; (3D distance, same cell indoors or same worldspace outdoors) for this long; the tick of that
; wait; and how long the request waits at most.
float Function GetNearDistance() global
    return 1000.0
EndFunction

float Function GetNearHoldSeconds() global
    return 8.0
EndFunction

float Function GetNearTickSeconds() global
    return 1.0
EndFunction

float Function GetNearSeconds() global
    return 900.0
EndFunction

; 5b E10 (D082): the scene's watch. Arrival within GetSceneArriveDistance (or the package action
; done); no progress of GetSceneStallStep units in GetSceneStallSeconds = stall; the ceiling of the
; whole walk; the grace before a scene that is not playing counts as failed. These replace the
; three calls of 90 s of D074.
float Function GetSceneTickSeconds() global
    return 1.0
EndFunction

float Function GetSceneArriveDistance() global
    return 300.0
EndFunction

float Function GetSceneStallStep() global
    return 64.0
EndFunction

float Function GetSceneStallSeconds() global
    return 10.0
EndFunction

float Function GetSceneDeadlineSeconds() global
    return 60.0
EndFunction

float Function GetSceneStartGraceSeconds() global
    return 3.0
EndFunction

; 5b E11 (D084): at the end of the wait, a follower farther than this from an OUTDOOR vendor (same
; worldspace) has wandered off and the trip does not start. fase5br3 measured walks of 5007 and
; 5177 units arriving in 50.9 and 49.7 s (92-98 units/s); at the slower pace the 60 s deadline,
; less the start, covers about 5550 units including the 300 of the arrival.
float Function GetAwayDistanceExterior() global
    return 5500.0
EndFunction

; 5b E11 (D085): the "scene after" line is written this long after the scene end.
float Function GetAfterSeconds() global
    return 10.0
EndFunction

; 5b E10 (D081): the trip's records in RulersOfTheMind.esl (rotm_plugin.py).
int Function GetTripQuestFormId() global
    return 0x0000080C
EndFunction

int Function GetTripSceneFormId() global
    return 0x0000080D
EndFunction

; ReferenceAlias ids of RotM_ShopTripQuest (rotm_plugin.py TRIP_ALIAS_*).
int Function GetTripAliasFollower() global
    return 0
EndFunction

int Function GetTripAliasVendor() global
    return 1
EndFunction

; The scene's package action (index 1, phase 1).
int Function GetTripActionWalk() global
    return 1
EndFunction

; 5b E7 (D076): how long a request outside the walls waits for the player to reach the vendors'
; space, and the tick of that wait.
float Function GetPendingSeconds() global
    return 300.0
EndFunction

float Function GetPendingTickSeconds() global
    return 2.0
EndFunction

; 5b E7 (D077): the vendor scan runs on this many threads (the caller and mod-event workers); the
; caller waits for the workers up to GetScanWaitSeconds and scans any slice still missing itself.
int Function GetScanThreads() global
    return 6
EndFunction

float Function GetScanWaitSeconds() global
    return 8.0
EndFunction

; No worker started within this time: the caller scans every slice itself.
float Function GetScanStartSeconds() global
    return 1.5
EndFunction

; A second request while one is still choosing (seconds since it started) is skipped.
float Function GetBusySeconds() global
    return 60.0
EndFunction

; Load doors read per cell, and cells crossed, to find where an interior vendor's door leads (D076).
int Function GetSpaceDoorsMax() global
    return 6
EndFunction

int Function GetSpaceHopsMax() global
    return 2
EndFunction

int Function GetTriesPerCityPerDay() global
    return 2
EndFunction

float Function GetBuyFactor() global
    return 1.5
EndFunction

float Function GetSellFactor() global
    return 0.33
EndFunction

float Function GetDetachedSellFactor() global
    return 0.2
EndFunction

int Function GetGreedyKeepValue() global
    return 200
EndFunction

int Function GetMaxSaleStacks() global
    return 10
EndFunction

int Function GetCautiousPotionQty() global
    return 2
EndFunction

int Function GetCautiousFoodQty() global
    return 2
EndFunction

int Function GetGluttonFoodQty() global
    return 5
EndFunction

; ============================================================
; state
; ============================================================

int Function StateIdle() global
    return 0
EndFunction

int Function StateWait() global
    return 1
EndFunction

int Function StateWalk() global
    return 2
EndFunction

int Function StateTrade() global
    return 3
EndFunction

; 5b E7 (D076): a request waiting for the player to reach the vendors' space (outside the walls).
int Function StatePending() global
    return 4
EndFunction

; 5b E10 (D080): a request waiting for the follower to stand near an accepted vendor.
int Function StateNear() global
    return 5
EndFunction

string Function K(string asName) global
    return "RotM_shop_" + asName
EndFunction

int Function GetTripState() global
    return StorageUtil.GetIntValue(None, K("state"), 0)
EndFunction

Function SetTripState(int aiState) global
    StorageUtil.SetIntValue(None, K("state"), aiState)
EndFunction

int Function GetTrip() global
    return StorageUtil.GetIntValue(None, K("trip"), 0)
EndFunction

Actor Function GetTripFollower() global
    return StorageUtil.GetFormValue(None, K("follower")) as Actor
EndFunction

Actor Function GetTripVendor() global
    return StorageUtil.GetFormValue(None, K("vendor")) as Actor
EndFunction

Location Function GetTripCity() global
    return StorageUtil.GetFormValue(None, K("city")) as Location
EndFunction

ObjectReference Function GetTripChest() global
    return StorageUtil.GetFormValue(None, K("chest")) as ObjectReference
EndFunction

Function ClearTrip() global
    SetTripState(StateIdle())
    StorageUtil.UnsetFormValue(None, K("follower"))
    StorageUtil.UnsetFormValue(None, K("vendor"))
    StorageUtil.UnsetFormValue(None, K("city"))
    StorageUtil.UnsetFormValue(None, K("chest"))
    StorageUtil.UnsetFormValue(None, K("anchorcell"))
    StorageUtil.UnsetFloatValue(None, K("waited"))
    StorageUtil.UnsetFloatValue(None, K("walkstart"))
    StorageUtil.UnsetFloatValue(None, K("sbest"))
    StorageUtil.UnsetFloatValue(None, K("sbestat"))
    StorageUtil.UnsetIntValue(None, K("scene"))
EndFunction

; 5b E7 (D078): the first closer of a running trip claims it; a later closer writes nothing. Ask
; resets the claim.
bool Function ClaimTripEnd() global
    if GetTripState() == StateIdle()
        return false
    endif
    return StorageUtil.AdjustIntValue(None, K("endclaim"), 1) == 1
EndFunction

; 5b E11 (D083): true once a closer has claimed the running trip; the tick then does nothing more
; for it (no scene started, no arrival) while that closer finishes.
bool Function IsTripEnding() global
    return StorageUtil.GetIntValue(None, K("endclaim"), 0) > 0
EndFunction

; The walk event of 5b E3-E9 (D074). Nothing sends it since 5b E10; Arm unregisters it, so a save
; that had it registered drops it on load.
string Function GetWalkEvent() global
    return "RotM_ShopWalk"
EndFunction

; 5b E7 (D077): the vendor scan's workers (RotM_MealBoot.OnShopScan).
string Function GetScanEvent() global
    return "RotM_ShopScan"
EndFunction

; 5b E11 (D085): the "scene after" line (RotM_MealBoot.OnShopAfter), strArg the trip.
string Function GetAfterEvent() global
    return "RotM_ShopAfter"
EndFunction

; The quest whose script (RotM_MealBoot) receives the tick and the scan workers.
Quest Function GetHost() global
    return Game.GetFormFromFile(RotM_Exit.GetExitQuestFormId(), RotM_Derive.GetSelfPluginName()) as Quest
EndFunction

Quest Function GetTripQuest() global
    return Game.GetFormFromFile(GetTripQuestFormId(), RotM_Derive.GetSelfPluginName()) as Quest
EndFunction

Scene Function GetTripScene() global
    return Game.GetFormFromFile(GetTripSceneFormId(), RotM_Derive.GetSelfPluginName()) as Scene
EndFunction

Function ScheduleSceneTick() global
    Quest q = GetHost()
    if q != None
        q.RegisterForSingleUpdate(GetSceneTickSeconds())
    endif
EndFunction

Function ScheduleTick() global
    Quest q = GetHost()
    if q != None
        q.RegisterForSingleUpdate(GetTickSeconds())
    endif
EndFunction

; ============================================================
; text helpers
; ============================================================

string Function Hex(Form akForm) global
    if akForm == None
        return "None"
    endif
    if RotM_Exit.IsPo3Present()
        return PO3_SKSEFunctions.IntToString(akForm.GetFormID(), true)
    endif
    return "" + akForm.GetFormID()
EndFunction

string Function ActorName(Actor akActor) global
    if akActor == None
        return "None"
    endif
    return akActor.GetDisplayName()
EndFunction

string Function LocName(Location akLoc) global
    if akLoc == None
        return "None"
    endif
    return akLoc.GetName()
EndFunction

; 5b E6 (D074): the follower's cell (hex FormID) and its distance to the player, for the go, walk and
; arrive lines - they tell whether the follower moved, and whether the follower framework pulled it back.
string Function CellText(Actor akActor) global
    if akActor == None
        return "None"
    endif
    Cell c = akActor.GetParentCell()
    if c == None
        return "None"
    endif
    return Hex(c)
EndFunction

string Function PlayerDistText(Actor akActor) global
    if akActor == None
        return "None"
    endif
    return "" + akActor.GetDistance(Game.GetPlayer())
EndFunction

string Function HourText() global
    return "" + RotM_Wallet.GetGameHour()
EndFunction

Function Log(string asLine) global
    if !RotM_Config.IsLogOn()
        return
    endif
    Debug.Trace("RotM_Shop: shop " + asLine)
EndFunction

string Function ReasonText(string asReason) global
    if asReason == "no_vendor"
        return "there is no merchant here"
    elseif asReason == "vendor_closed"
        return "the shop is closed"
    elseif asReason == "no_gold"
        return "the merchant is out of gold"
    elseif asReason == "nothing_to_trade"
        return "nothing worth trading"
    elseif asReason == "player_left"
        return "you moved on"
    elseif asReason == "timeout"
        return "the merchant took too long to reach"
    elseif asReason == "path_failed"
        return "no way to the merchant"
    elseif asReason == "cap"
        return "enough shop trips here today"
    elseif asReason == "too_far"
        return "could not get close to the merchant"
    elseif asReason == "scene_busy"
        return "someone is busy with something else"
    elseif asReason == "scene_failed"
        return "could not set off"
    elseif asReason == "combat"
        return "a fight broke out"
    elseif asReason == "follower_busy"
        return "busy with something else"
    elseif asReason == "follower_absent"
        return "no longer with you"
    elseif asReason == "follower_away"
        return "wandered off"
    endif
    return asReason
EndFunction

; ============================================================
; places
; ============================================================

bool Function IsCityOrTown(Location akLoc) global
    if akLoc == None
        return false
    endif
    Keyword kCity = Game.GetFormFromFile(0x00013168, "Skyrim.esm") as Keyword
    Keyword kTown = Game.GetFormFromFile(0x00013166, "Skyrim.esm") as Keyword
    if kCity != None && akLoc.HasKeyword(kCity)
        return true
    endif
    return kTown != None && akLoc.HasKeyword(kTown)
EndFunction

; akLoc is the city itself or one of its children (Location.IsChild: ObjectReference.psc l. 604
; uses akLocation.IsChild(currLoc) for "currLoc is inside akLocation"; measured in fase5b-sonda:
; Whiterun.IsChild(Belethor's store) = TRUE, Riverwood.IsChild(store) = False).
bool Function IsInCity(Location akCity, Location akLoc) global
    if akCity == None || akLoc == None
        return false
    endif
    if akLoc == akCity
        return true
    endif
    return akCity.IsChild(akLoc)
EndFunction

bool Function IsPlayerInTripCity() global
    Actor player = Game.GetPlayer()
    return IsInCity(GetTripCity(), player.GetCurrentLocation())
EndFunction

; Still at the anchor: same cell; outdoors also any cell within the radius (exterior cells are
; 4096 units wide, so standing near a cell border must not count as leaving).
bool Function IsPlayerAtAnchor() global
    Actor player = Game.GetPlayer()
    Cell anchor = StorageUtil.GetFormValue(None, K("anchorcell")) as Cell
    Cell now = player.GetParentCell()
    float dx = player.GetPositionX() - StorageUtil.GetFloatValue(None, K("ax"))
    float dy = player.GetPositionY() - StorageUtil.GetFloatValue(None, K("ay"))
    float dz = player.GetPositionZ() - StorageUtil.GetFloatValue(None, K("az"))
    float d = Math.sqrt(dx * dx + dy * dy + dz * dz)
    if anchor == None || now == None
        return false
    endif
    if now == anchor
        return d < GetAnchorRadius()
    endif
    if anchor.IsInterior() || now.IsInterior()
        return false
    endif
    return d < GetAnchorRadius()
EndFunction

; ============================================================
; poles and categories
; ============================================================

bool Function HasPole(string[] asPoles, string asPole) global
    int i = 0
    while i < asPoles.Length
        if asPoles[i] == asPole
            return true
        endif
        i += 1
    endWhile
    return false
EndFunction

bool Function BuysConsumables(string[] asPoles) global
    return HasPole(asPoles, "Cauteloso") || HasPole(asPoles, "Glutao") || HasPole(asPoles, "Estudioso") || HasPole(asPoles, "Exigente")
EndFunction

; potion | food | poison | tome | scroll | other
string Function CategoryOf(Form akItem) global
    Potion p = akItem as Potion
    if p != None
        if p.IsFood()
            return "food"
        endif
        if p.IsPoison()
            return "poison"
        endif
        return "potion"
    endif
    Book b = akItem as Book
    if b != None && b.GetSpell() != None
        return "tome"
    endif
    if (akItem as Scroll) != None
        return "scroll"
    endif
    return "other"
EndFunction

; A category this follower buys is never sold by it (it would sell and buy back the same thing).
bool Function PoleBuysCategory(string[] asPoles, string asCat) global
    if asCat == "potion"
        return HasPole(asPoles, "Cauteloso") || HasPole(asPoles, "Exigente")
    elseif asCat == "food"
        return HasPole(asPoles, "Cauteloso") || HasPole(asPoles, "Glutao")
    elseif asCat == "tome" || asCat == "scroll"
        return HasPole(asPoles, "Estudioso")
    endif
    return false
EndFunction

int Function SaleUnitPrice(Form akItem, string[] asPoles) global
    return SaleUnitPriceOf(akItem.GetGoldValue(), asPoles)
EndFunction

int Function BuyUnitPrice(Form akItem) global
    return BuyUnitPriceOf(akItem.GetGoldValue())
EndFunction

; 5b E7 (D077): the prices from a gold value already read. Floor and ceiling are computed in the
; script (a float cast to int truncates toward zero): the same values as Math.Floor / Math.Ceiling,
; without a native call per item of the vendor scan.
int Function FloorF(float afValue) global
    int c = afValue as int
    if (c as float) > afValue
        c -= 1
    endif
    return c
EndFunction

int Function CeilF(float afValue) global
    int c = afValue as int
    if (c as float) < afValue
        c += 1
    endif
    return c
EndFunction

int Function SaleUnitPriceOf(int aiValue, string[] asPoles) global
    float f = GetSellFactor()
    if HasPole(asPoles, "Desapegado")
        f = GetDetachedSellFactor()
    endif
    return FloorF(aiValue * f)
EndFunction

int Function BuyUnitPriceOf(int aiValue) global
    int v = CeilF(aiValue * GetBuyFactor())
    if v < 1
        v = 1
    endif
    return v
EndFunction

; ============================================================
; loot record - what the follower picked up itself (not what the player handed over)
; ============================================================

string Function LootListKey(string asSid) global
    return "RotM_shop_loot_" + asSid
EndFunction

string Function LootQtyKey(string asSid, Form akItem) global
    return "RotM_shop_lootqty_" + asSid + "_" + akItem.GetFormID()
EndFunction

int Function GetLootQty(string asSid, Form akItem) global
    return StorageUtil.GetIntValue(None, LootQtyKey(asSid, akItem), 0)
EndFunction

Function ForgetLoot(string asSid, Form akItem) global
    StorageUtil.FormListRemove(None, LootListKey(asSid), akItem, true)
    StorageUtil.UnsetIntValue(None, LootQtyKey(asSid, akItem))
EndFunction

; Called by RotM_MealEffect.OnItemAdded on a follower for anything that is not Gold.
; Loot = taken from a container or corpse (a source container that is not the player). No source
; (picked from the world, or added by a script or an outfit) is not recorded: an outfit reset must
; not become merchandise. From the player = handed over, never loot. From the last vendor chest =
; a purchase (the event is queued and can arrive after the trip closed, hence "last").
Function HandleFollowerItemAdded(Actor akFollower, Form akBaseItem, int aiCount, ObjectReference akSource) global
    if akFollower == None || akBaseItem == None || aiCount <= 0 || akSource == None
        return
    endif
    if akSource == (Game.GetPlayer() as ObjectReference)
        return
    endif
    if GetTripState() == StateTrade()
        return
    endif
    ObjectReference chest = StorageUtil.GetFormValue(None, K("lastchest")) as ObjectReference
    if chest != None && akSource == chest
        return
    endif
    if !akBaseItem.IsPlayable()
        return
    endif
    if !RotM_Follower.IsFollower(akFollower)
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akFollower)
    if sid == ""
        return
    endif
    ; D268: a gift of the player coming back from the recover spot is not loot.
    aiCount -= RotM_Recover.ConsumeItemBack(sid, akBaseItem, aiCount)
    if aiCount <= 0
        return
    endif
    StorageUtil.FormListAdd(None, LootListKey(sid), akBaseItem, false)
    int q = StorageUtil.AdjustIntValue(None, LootQtyKey(sid, akBaseItem), aiCount)
    Debug.Trace("RotM_Shop: loot sid=" + sid + " item=" + akBaseItem.GetName() + " form=" + Hex(akBaseItem) + " qty=+" + aiCount + " tracked=" + q)
EndFunction

; Sellable: looted, playable, not Gold, not equipped, not a quest item, not kept by the trait
; (Ganancioso keeps the expensive), not of a category the follower buys, worth something.
bool Function IsSellable(Actor akFollower, Form akItem, string[] asPoles, Form[] akQuestItems) global
    if akItem == None || !akItem.IsPlayable()
        return false
    endif
    if akItem.GetFormID() == RotM_Exit.GetGoldFormId()
        return false
    endif
    if RotM_Exit.IsFormEquipped(akFollower, akItem)
        return false
    endif
    if RotM_Exit.IsQuestItemForm(akQuestItems, akItem)
        return false
    endif
    if HasPole(asPoles, "Ganancioso") && akItem.GetGoldValue() >= GetGreedyKeepValue()
        return false
    endif
    if PoleBuysCategory(asPoles, CategoryOf(akItem))
        return false
    endif
    return SaleUnitPrice(akItem, asPoles) > 0
EndFunction

; 5b E7 (D077): IsSellable without the equipped test, the cheap tests first. Returns the sale unit,
; 0 = not sellable.
int Function SellUnitBeforeEquipped(Form akItem, string[] asPoles, Form[] akQuestItems) global
    if !akItem.IsPlayable()
        return 0
    endif
    if akItem.GetFormID() == RotM_Exit.GetGoldFormId()
        return 0
    endif
    int v = akItem.GetGoldValue()
    if HasPole(asPoles, "Ganancioso") && v >= GetGreedyKeepValue()
        return 0
    endif
    int unit = SaleUnitPriceOf(v, asPoles)
    if unit <= 0
        return 0
    endif
    if RotM_Exit.IsQuestItemForm(akQuestItems, akItem)
        return 0
    endif
    if BuysConsumables(asPoles) && PoleBuysCategory(asPoles, CategoryOf(akItem))
        return 0
    endif
    return unit
EndFunction

; The forms RotM_Exit.IsFormEquipped compares after IsEquipped - worn in slots 30-43, held in each
; hand - read once.
Form[] Function WornForms(Actor akActor) global
    int first = RotM_Exit.GetSlotFirst()
    int last = RotM_Exit.GetSlotLast()
    Form[] w = Utility.CreateFormArray(last - first + 3)
    int k = 0
    int slot = first
    while slot <= last
        int mask = Armor.GetMaskForSlot(slot)
        if mask != 0
            w[k] = akActor.GetWornForm(mask)
        endif
        k += 1
        slot += 1
    endWhile
    w[k] = akActor.GetEquippedObject(RotM_Exit.GetHandLeft())
    w[k + 1] = akActor.GetEquippedObject(RotM_Exit.GetHandRight())
    return w
EndFunction

; 5b E7 (D077): one pass over the loot record gives both numbers the choice needs: how many stacks
; are sellable and the cheapest sale unit among them. DoSales' dry run sells at least one stack
; exactly when that unit fits the chest gold (the gold only goes down, and the first stack that
; fits is sold), so the vendor scan needs no loot pass per vendor. The predicate is IsSellable's;
; the equipped test (RotM_Exit.IsFormEquipped, ~31 natives per item) runs last, against a set read
; once. Returns [count, cheapest unit (0 = none)].
int[] Function SellSummary(Actor akFollower, string[] asPoles) global
    int[] r = new int[2]
    string sid = RotM_Derive.GetStableIdentity(akFollower)
    string lk = LootListKey(sid)
    int n = StorageUtil.FormListCount(None, lk)
    if n <= 0
        return r
    endif
    Form[] qi = RotM_Exit.GetQuestItemForms(akFollower)
    Form[] worn
    bool wornRead = false
    int i = 0
    while i < n
        Form it = StorageUtil.FormListGet(None, lk, i)
        if it != None && GetLootQty(sid, it) > 0 && akFollower.GetItemCount(it) > 0
            int unit = SellUnitBeforeEquipped(it, asPoles, qi)
            if unit > 0
                if !wornRead
                    worn = WornForms(akFollower)
                    wornRead = true
                endif
                if !akFollower.IsEquipped(it) && !RotM_Exit.IsQuestItemForm(worn, it)
                    r[0] = r[0] + 1
                    if r[1] == 0 || unit < r[1]
                        r[1] = unit
                    endif
                endif
            endif
        endif
        i += 1
    endWhile
    return r
EndFunction

; ============================================================
; the trade (dry run before walking, real at arrival)
; ============================================================

; Returns how many stacks were (or would be) sold. The chest gold is the ceiling.
int Function DoSales(Actor akFollower, Actor akVendor, ObjectReference akChest, string[] asPoles, bool abDry) global
    string sid = RotM_Derive.GetStableIdentity(akFollower)
    string lk = LootListKey(sid)
    Form gold = RotM_Exit.GetGoldForm()
    Form[] qi = RotM_Exit.GetQuestItemForms(akFollower)
    int chestGold = akChest.GetItemCount(gold)
    int sold = 0
    int i = StorageUtil.FormListCount(None, lk) - 1
    while i >= 0 && sold < GetMaxSaleStacks()
        Form it = StorageUtil.FormListGet(None, lk, i)
        int have = 0
        if it != None
            have = akFollower.GetItemCount(it)
        endif
        int qty = 0
        if it != None
            qty = GetLootQty(sid, it)
        endif
        if qty > have
            qty = have
        endif
        if it == None || qty <= 0
            if !abDry && it != None
                ForgetLoot(sid, it)
            endif
        elseif IsSellable(akFollower, it, asPoles, qi)
            int unit = SaleUnitPrice(it, asPoles)
            int canPay = chestGold / unit
            if qty > canPay
                qty = canPay
            endif
            if qty > 0
                int price = unit * qty
                if abDry
                    chestGold -= price
                    sold += 1
                else
                    int before = chestGold
                    int e0 = RotM_Wallet.GetGoldEarned(akFollower)
                    if RotM_Wallet.TrySale(akFollower, akVendor, price)
                        akFollower.RemoveItem(it, qty, true, akChest)
                        akChest.RemoveItem(gold, price, true)
                        chestGold = akChest.GetItemCount(gold)
                        if StorageUtil.AdjustIntValue(None, LootQtyKey(sid, it), -qty) <= 0
                            ForgetLoot(sid, it)
                        endif
                        sold += 1
                        Log("trade kind=sell follower=" + sid + " vendor=" + ActorName(akVendor) + " item=" + it.GetName() + " form=" + Hex(it) + " qty=" + qty + " unit=" + unit + " price=" + price + " chestgold_before=" + before + " chestgold_after=" + chestGold + " earned_before=" + e0 + " earned_after=" + RotM_Wallet.GetGoldEarned(akFollower) + " hour=" + HourText())
                    else
                        return sold
                    endif
                endif
            endif
        endif
        i -= 1
    endWhile
    return sold
EndFunction

; Cheapest (or most expensive) stock item of a category; Estudioso skips tomes already known.
Form Function PickStock(Actor akFollower, ObjectReference akChest, string asCat, bool abMostExpensive) global
    Form[] stock = akChest.GetContainerForms()
    Form best = None
    int bestValue = 0
    int i = 0
    while i < stock.Length
        Form it = stock[i]
        if it != None && it.IsPlayable() && it.GetGoldValue() > 0 && akChest.GetItemCount(it) > 0 && CategoryOf(it) == asCat
            bool ok = true
            if asCat == "tome"
                Book b = it as Book
                ok = !akFollower.HasSpell(b.GetSpell())
            endif
            if ok
                int v = it.GetGoldValue()
                if best == None || (abMostExpensive && v > bestValue) || (!abMostExpensive && v < bestValue)
                    best = it
                    bestValue = v
                endif
            endif
        endif
        i += 1
    endWhile
    return best
EndFunction

; One purchase line. Returns the gold spent (0 = nothing bought). aiBudget is the gold left.
int Function BuyOne(Actor akFollower, Actor akVendor, ObjectReference akChest, string asCat, bool abMostExpensive, int aiMaxQty, int aiBudget, string asPole, bool abDry) global
    Form it = PickStock(akFollower, akChest, asCat, abMostExpensive)
    if it == None
        return 0
    endif
    int unit = BuyUnitPrice(it)
    int qty = aiMaxQty
    int inStock = akChest.GetItemCount(it)
    if qty > inStock
        qty = inStock
    endif
    if qty > aiBudget / unit
        qty = aiBudget / unit
    endif
    if qty <= 0
        return 0
    endif
    int price = unit * qty
    if abDry
        return price
    endif
    Form gold = RotM_Exit.GetGoldForm()
    int before = akChest.GetItemCount(gold)
    int r0 = RotM_Wallet.GetGoldReceived(akFollower)
    int e0 = RotM_Wallet.GetGoldEarned(akFollower)
    if !RotM_Wallet.TryPurchase(akFollower, akVendor, price)
        return 0
    endif
    akChest.RemoveItem(it, qty, true, akFollower)
    akChest.AddItem(gold, price, true)
    Log("trade kind=buy pole=" + asPole + " category=" + asCat + " follower=" + RotM_Derive.GetStableIdentity(akFollower) + " vendor=" + ActorName(akVendor) + " item=" + it.GetName() + " form=" + Hex(it) + " qty=" + qty + " unit=" + unit + " price=" + price + " chestgold_before=" + before + " chestgold_after=" + akChest.GetItemCount(gold) + " earned_before=" + e0 + " earned_after=" + RotM_Wallet.GetGoldEarned(akFollower) + " received_before=" + r0 + " received_after=" + RotM_Wallet.GetGoldReceived(akFollower) + " hour=" + HourText())
    return price
EndFunction

; One consumable line into the plan st (st[0] budget left, st[1] consumable lines).
Function PlanConsumable(int[] st, Actor akFollower, Actor akVendor, ObjectReference akChest, string asCat, bool abMostExpensive, int aiMaxQty, string asPole, bool abDry) global
    int spent = BuyOne(akFollower, akVendor, akChest, asCat, abMostExpensive, aiMaxQty, st[0], asPole, abDry)
    if spent > 0
        st[0] = st[0] - spent
        st[1] = st[1] + 1
    endif
EndFunction

; The purchase plan, in order: consumables by pole (the design's pole table: Cauteloso potion and
; food, Glutao food in quantity, Estudioso a tome and a scroll, Exigente the most expensive potion),
; then gear with what is left (Phase 5b E4: at most one weapon and one armor piece, D068-D070).
; Paid from the wallet, earned first (RotM_Wallet.TryPurchase -> SpendGold, D-25).
; Returns [budget left, consumable lines, gear lines].
int[] Function PlanPurchases(Actor akFollower, Actor akVendor, ObjectReference akChest, string[] asPoles, bool abDry) global
    int[] st = new int[3]
    st[0] = RotM_Wallet.GetGoldTotal(akFollower)
    if HasPole(asPoles, "Cauteloso")
        PlanConsumable(st, akFollower, akVendor, akChest, "potion", false, GetCautiousPotionQty(), "Cauteloso", abDry)
        PlanConsumable(st, akFollower, akVendor, akChest, "food", false, GetCautiousFoodQty(), "Cauteloso", abDry)
    endif
    if HasPole(asPoles, "Glutao")
        PlanConsumable(st, akFollower, akVendor, akChest, "food", false, GetGluttonFoodQty(), "Glutao", abDry)
    endif
    if HasPole(asPoles, "Estudioso")
        PlanConsumable(st, akFollower, akVendor, akChest, "tome", false, 1, "Estudioso", abDry)
        PlanConsumable(st, akFollower, akVendor, akChest, "scroll", false, 1, "Estudioso", abDry)
    endif
    if HasPole(asPoles, "Exigente")
        PlanConsumable(st, akFollower, akVendor, akChest, "potion", true, 1, "Exigente", abDry)
    endif
    string mode = GearMode(asPoles)
    if GetMaxGearWeapons() > 0
        int spentW = BuyGear(akFollower, akVendor, akChest, mode, true, st[0], abDry)
        if spentW > 0
            st[0] = st[0] - spentW
            st[2] = st[2] + 1
        endif
    endif
    if GetMaxGearArmor() > 0
        int spentA = BuyGear(akFollower, akVendor, akChest, mode, false, st[0], abDry)
        if spentA > 0
            st[0] = st[0] - spentA
            st[2] = st[2] + 1
        endif
    endif
    return st
EndFunction

; Returns how many purchase lines (consumables and gear) were (or would be) made.
int Function DoPurchases(Actor akFollower, Actor akVendor, ObjectReference akChest, string[] asPoles, bool abDry) global
    int[] st = PlanPurchases(akFollower, akVendor, akChest, asPoles, abDry)
    return st[1] + st[2]
EndFunction

; ============================================================
; gear (Phase 5b E4): weapon and armor by class (D-31) and pole criterion
; ============================================================

; Per trip (D-15 initial value). The code buys at most ONE of each: a value above 1 behaves as 1,
; 0 turns the line off (D069).
int Function GetMaxGearWeapons() global
    return 1
EndFunction

int Function GetMaxGearArmor() global
    return 1
EndFunction

; The criterion of the dominant pole (RotM_Build.GetDominantPole, the same pick the build uses):
; value, damage, defense, variety, focus or default.
string Function GearMode(string[] asPoles) global
    return RotM_Build.GetCriterionMode(RotM_Build.GetDominantPole(asPoles))
EndFunction

; Weapon kind by the vanilla type keyword (Weapon.psc l. 88-122): bow covers crossbows too.
string Function WeaponKind(Weapon akW) global
    if akW == None
        return ""
    endif
    if akW.IsBow()
        return "bow"
    elseif akW.IsGreatsword()
        return "greatsword"
    elseif akW.IsBattleaxe()
        return "battleaxe"
    elseif akW.IsWarhammer()
        return "warhammer"
    elseif akW.IsSword()
        return "sword"
    elseif akW.IsDagger()
        return "dagger"
    elseif akW.IsWarAxe()
        return "waraxe"
    elseif akW.IsMace()
        return "mace"
    endif
    return ""
EndFunction

; The skill that uses the weapon, in RotM_Build's skill names (D067). Staff and unarmed: "".
string Function WeaponSkillOf(Weapon akW) global
    string k = WeaponKind(akW)
    if k == "bow"
        return "Marksman"
    elseif k == "greatsword" || k == "battleaxe" || k == "warhammer"
        return "TwoHanded"
    elseif k != ""
        return "OneHanded"
    endif
    return ""
EndFunction

; HeavyArmor | LightArmor | Clothing (keywords, Armor.psc l. 46-56) | "".
string Function ArmorSkillOf(Armor akA) global
    if akA == None
        return ""
    endif
    if akA.IsHeavyArmor()
        return "HeavyArmor"
    elseif akA.IsLightArmor()
        return "LightArmor"
    elseif akA.IsClothing()
        return "Clothing"
    endif
    return ""
EndFunction

; The skill list RotM_Build already uses for the archetype (GetFallbackSkill* tables).
bool Function ArchHasSkill(int aiArch, string asSkill) global
    if aiArch < 0 || aiArch >= RotM_Build.GetArchetypeCount()
        return false
    endif
    int[] start = RotM_Build.GetFallbackSkillStartTable()
    int[] cnt = RotM_Build.GetFallbackSkillCountTable()
    string[] names = RotM_Build.GetFallbackSkillNameFlat()
    int i = 0
    while i < cnt[aiArch]
        if names[start[aiArch] + i] == asSkill
            return true
        endif
        i += 1
    endWhile
    return false
EndFunction

bool Function IsMage(Actor akFollower) global
    return RotM_Build.GetClass(akFollower) == "mage"
EndFunction

; Weapon skills the class buys (D067): the weapon skills in the archetype's list (warrior OneHanded
; and TwoHanded, archer Marksman). Mage: none (its weapon is the spell; staves have no damage to
; compare). A list with no weapon skill (thief) keeps the kind of the weapon in its right hand.
string[] Function WeaponSkillsFor(Actor akFollower) global
    string[] s = PapyrusUtil.StringArray(0)
    string arch = RotM_Build.GetClass(akFollower)
    int ai = RotM_Build.GetArchetypeIndex(arch)
    if ai < 0 || arch == "mage"
        return s
    endif
    if ArchHasSkill(ai, "OneHanded")
        s = PapyrusUtil.PushString(s, "OneHanded")
    endif
    if ArchHasSkill(ai, "TwoHanded")
        s = PapyrusUtil.PushString(s, "TwoHanded")
    endif
    if ArchHasSkill(ai, "Marksman")
        s = PapyrusUtil.PushString(s, "Marksman")
    endif
    if s.Length == 0
        string eq = WeaponSkillOf(akFollower.GetEquippedWeapon(false))
        if eq != ""
            s = PapyrusUtil.PushString(s, eq)
        endif
    endif
    return s
EndFunction

; Armor kinds the class buys (D067): HeavyArmor / LightArmor from the archetype's list (warrior
; heavy, archer light); mage clothing (robes); a list with neither (thief) keeps the kind of the
; body piece it wears (slot 32).
string[] Function ArmorKindsFor(Actor akFollower) global
    string[] s = PapyrusUtil.StringArray(0)
    string arch = RotM_Build.GetClass(akFollower)
    int ai = RotM_Build.GetArchetypeIndex(arch)
    if ai < 0
        return s
    endif
    if arch == "mage"
        return PapyrusUtil.PushString(s, "Clothing")
    endif
    if ArchHasSkill(ai, "HeavyArmor")
        s = PapyrusUtil.PushString(s, "HeavyArmor")
    endif
    if ArchHasSkill(ai, "LightArmor")
        s = PapyrusUtil.PushString(s, "LightArmor")
    endif
    if s.Length == 0
        string eq = ArmorSkillOf(akFollower.GetWornForm(Armor.GetMaskForSlot(32)) as Armor)
        if eq != ""
            s = PapyrusUtil.PushString(s, eq)
        endif
    endif
    return s
EndFunction

; Shields only for a class with Block in its list (warrior).
bool Function AllowsShield(Actor akFollower) global
    return ArchHasSkill(RotM_Build.GetArchetypeIndex(RotM_Build.GetClass(akFollower)), "Block")
EndFunction

; Slots compared, in this order (Armor.psc l. 111-148: slot N = bit N-30): body 32, hair 31
; (where most helmets sit), head 30, hands 33, feet 37, shield 39. Jewelry and other slots: never.
int[] Function GearSlotTable() global
    int[] t = new int[6]
    t[0] = 32
    t[1] = 31
    t[2] = 30
    t[3] = 33
    t[4] = 37
    t[5] = 39
    return t
EndFunction

; The first slot of the table that the piece occupies; -1 = none of them.
int Function ArmorSlotOf(Armor akA) global
    if akA == None
        return -1
    endif
    int m = akA.GetSlotMask()
    int[] t = GearSlotTable()
    int i = 0
    while i < t.Length
        if Math.LogicalAnd(m, Armor.GetMaskForSlot(t[i])) != 0
            return t[i]
        endif
        i += 1
    endWhile
    return -1
EndFunction

bool Function CarriesWeaponKind(Actor akFollower, string asKind) global
    Form[] inv = akFollower.GetContainerForms()
    int i = 0
    while i < inv.Length
        Weapon w = inv[i] as Weapon
        if w != None && akFollower.GetItemCount(w) > 0 && WeaponKind(w) == asKind
            return true
        endif
        i += 1
    endWhile
    return false
EndFunction

; The score of one item under the mode (D068). The SAME function scores the chest item and the
; equipped one; nothing equipped = 0.
;   weapon: value -> gold value; damage/default -> base damage; defense and focus -> 0 (they buy
;           no weapon); variety -> 1 when the follower carries no weapon of that kind, else 0.
;   armor:  value -> gold value; otherwise armor rating (shield included). A mage's clothing has
;           no rating, so for a mage clothing scores by gold value (enchantment raises it).
int Function GearScore(Actor akFollower, Form akItem, string asMode) global
    if akItem == None
        return 0
    endif
    Weapon w = akItem as Weapon
    if w != None
        if asMode == "value"
            return w.GetGoldValue()
        elseif asMode == "defense" || asMode == "focus"
            return 0
        elseif asMode == "variety"
            if CarriesWeaponKind(akFollower, WeaponKind(w))
                return 0
            endif
            return 1
        endif
        return w.GetBaseDamage()
    endif
    Armor a = akItem as Armor
    if a != None
        if asMode == "value" || (a.IsClothing() && IsMage(akFollower))
            return a.GetGoldValue()
        endif
        return a.GetArmorRating()
    endif
    return 0
EndFunction

string Function SlotText(bool abWeapon, int aiSlot) global
    if abWeapon
        return "right_hand"
    endif
    return "" + aiSlot
EndFunction

Function SkipGear(Actor akFollower, bool abWeapon, string asMode, string asReason, string asDetail) global
    string line = "armor"
    if abWeapon
        line = "weapon"
    endif
    Log("skip-gear reason=" + asReason + " line=" + line + " follower=" + RotM_Derive.GetStableIdentity(akFollower) + " class=" + RotM_Build.GetClass(akFollower) + " mode=" + asMode + asDetail + " hour=" + HourText())
EndFunction

; One gear line (weapon or armor). Candidate = in stock, playable, worth something, of a kind the
; class buys, in a compared slot. It must BEAT what is equipped in the same slot or hand by the
; same score (tie: no). Among the candidates that beat it and fit the budget: the biggest gain,
; tie -> the cheaper (D068). Bought: equipped without locking it (EquipItem, abPreventRemoval
; false); the replaced item stays in the inventory and leaves the loot record, so it is never
; sold (D065, D070). Returns the gold spent (0 = nothing).
int Function BuyGear(Actor akFollower, Actor akVendor, ObjectReference akChest, string asMode, bool abWeapon, int aiBudget, bool abDry) global
    if abWeapon && asMode == "focus"
        if !abDry
            SkipGear(akFollower, abWeapon, asMode, "focus", "")
        endif
        return 0
    endif
    string[] kinds
    if abWeapon
        kinds = WeaponSkillsFor(akFollower)
    else
        kinds = ArmorKindsFor(akFollower)
    endif
    if kinds.Length == 0
        if !abDry
            SkipGear(akFollower, abWeapon, asMode, "no_class", "")
        endif
        return 0
    endif
    bool shieldOk = AllowsShield(akFollower)
    Form[] stock = akChest.GetContainerForms()
    Form best = None
    Form bestEq = None
    int bestScore = 0
    int bestEqScore = 0
    int bestSlot = -1
    int bestPrice = 0
    int bestGain = 0
    int beatersOverBudget = 0
    int i = 0
    while i < stock.Length
        Form it = stock[i]
        if it != None && it.IsPlayable() && it.GetGoldValue() > 0 && akChest.GetItemCount(it) > 0
            bool ok = false
            int slot = -1
            Form eq = None
            if abWeapon
                Weapon w = it as Weapon
                if w != None && HasPole(kinds, WeaponSkillOf(w))
                    ok = true
                    eq = akFollower.GetEquippedWeapon(false)
                endif
            else
                Armor a = it as Armor
                if a != None && !a.IsJewelry() && HasPole(kinds, ArmorSkillOf(a))
                    slot = ArmorSlotOf(a)
                    if slot >= 0 && (slot != 39 || shieldOk)
                        ok = true
                        eq = akFollower.GetWornForm(Armor.GetMaskForSlot(slot))
                    endif
                endif
            endif
            if ok
                int s = GearScore(akFollower, it, asMode)
                int es = GearScore(akFollower, eq, asMode)
                if s > es
                    int price = BuyUnitPrice(it)
                    if price > aiBudget
                        beatersOverBudget += 1
                    else
                        int gain = s - es
                        if best == None || gain > bestGain || (gain == bestGain && price < bestPrice)
                            best = it
                            bestEq = eq
                            bestScore = s
                            bestEqScore = es
                            bestSlot = slot
                            bestPrice = price
                            bestGain = gain
                        endif
                    endif
                endif
            endif
        endif
        i += 1
    endWhile
    if best == None
        if !abDry
            string why = "no_better"
            if beatersOverBudget > 0
                why = "no_budget"
            endif
            SkipGear(akFollower, abWeapon, asMode, why, " vendor=" + ActorName(akVendor) + " budget=" + aiBudget + " over_budget=" + beatersOverBudget)
        endif
        return 0
    endif
    if abDry
        return bestPrice
    endif
    Form gold = RotM_Exit.GetGoldForm()
    int before = akChest.GetItemCount(gold)
    int r0 = RotM_Wallet.GetGoldReceived(akFollower)
    int e0 = RotM_Wallet.GetGoldEarned(akFollower)
    if !RotM_Wallet.TryPurchase(akFollower, akVendor, bestPrice)
        SkipGear(akFollower, abWeapon, asMode, "no_budget", " vendor=" + ActorName(akVendor) + " budget=" + aiBudget + " purchase_refused=" + bestPrice)
        return 0
    endif
    akChest.RemoveItem(best, 1, true, akFollower)
    akChest.AddItem(gold, bestPrice, true)
    akFollower.EquipItem(best, false, true)
    string sid = RotM_Derive.GetStableIdentity(akFollower)
    string eqName = "none"
    if bestEq != None
        eqName = bestEq.GetName()
        ForgetLoot(sid, bestEq)
    endif
    Log("trade buy-gear item=" + best.GetName() + " form=" + Hex(best) + " slot=" + SlotText(abWeapon, bestSlot) + " mode=" + asMode + " score=" + bestScore + " equipped=" + eqName + " equipped_form=" + Hex(bestEq) + " equipped_score=" + bestEqScore + " price=" + bestPrice + " follower=" + sid + " class=" + RotM_Build.GetClass(akFollower) + " vendor=" + ActorName(akVendor) + " worn_now" + RotM_Panel.LogBool(akFollower.IsEquipped(best)) + " chestgold_before=" + before + " chestgold_after=" + akChest.GetItemCount(gold) + " earned_before=" + e0 + " earned_after=" + RotM_Wallet.GetGoldEarned(akFollower) + " received_before=" + r0 + " received_after=" + RotM_Wallet.GetGoldReceived(akFollower) + " hour=" + HourText())
    return bestPrice
EndFunction

; Before walking (no chest yet): the class has a gear kind for this mode. Whether a chest item
; beats the equipped one and fits the budget is decided in the vendor dry run (TryAsk, D071).
bool Function BuysGear(Actor akFollower, string[] asPoles) global
    string mode = GearMode(asPoles)
    if GetMaxGearArmor() > 0 && ArmorKindsFor(akFollower).Length > 0
        return true
    endif
    return GetMaxGearWeapons() > 0 && mode != "focus" && WeaponSkillsFor(akFollower).Length > 0
EndFunction

; ============================================================
; who goes, to whom
; ============================================================

bool Function IsFollowerEligible(Actor akFollower) global
    if akFollower == None || akFollower.IsDead() || akFollower.IsDisabled() || akFollower.IsInCombat()
        return false
    endif
    ; The trip scene would set WaitingForPlayer over the hold of a rest.
    if RotM_Rest.IsResting(akFollower)
        return false
    endif
    return RotM_Approval.ShouldActAutonomously(akFollower)
EndFunction

; Tries per city per game day (D058 cap). Returns false when the cap is reached; the cap reason
; is notified once per city and day, later entries only log.
bool Function TakeTry(Actor akFollower, Location akCity) global
    int day = Math.Floor(Utility.GetCurrentGameTime())
    string dk = "RotM_shop_day_" + akCity.GetFormID()
    string tk = "RotM_shop_tries_" + akCity.GetFormID()
    if StorageUtil.GetIntValue(None, dk, -1) != day
        StorageUtil.SetIntValue(None, dk, day)
        StorageUtil.SetIntValue(None, tk, 0)
    endif
    int tries = StorageUtil.GetIntValue(None, tk, 0)
    if tries >= GetTriesPerCityPerDay()
        bool notify = tries == GetTriesPerCityPerDay()
        StorageUtil.SetIntValue(None, tk, tries + 1)
        Log("giveup reason=cap follower=" + RotM_Derive.GetStableIdentity(akFollower) + " name=" + ActorName(akFollower) + " city=" + LocName(akCity) + " tries=" + tries + " day=" + day + " notified" + RotM_Panel.LogBool(notify) + " hour=" + HourText())
        if notify
            Debug.Notification(ActorName(akFollower) + ": " + ReasonText("cap") + ".")
        endif
        return false
    endif
    StorageUtil.SetIntValue(None, tk, tries + 1)
    return true
EndFunction

; 5b E7: the cap test of TakeTry without spending a try. The scan runs only when a try is left;
; the try itself is spent after the scan, and a request left pending spends none (D076).
bool Function IsCapReached(Location akCity) global
    int day = Math.Floor(Utility.GetCurrentGameTime())
    if StorageUtil.GetIntValue(None, "RotM_shop_day_" + akCity.GetFormID(), -1) != day
        return false
    endif
    return StorageUtil.GetIntValue(None, "RotM_shop_tries_" + akCity.GetFormID(), 0) >= GetTriesPerCityPerDay()
EndFunction

; Give-up before the trip starts (nothing to undo).
Function GiveUpBefore(Actor akFollower, Actor akVendor, Location akCity, string asReason, string asDetail) global
    Log("giveup reason=" + asReason + " follower=" + RotM_Derive.GetStableIdentity(akFollower) + " name=" + ActorName(akFollower) + " vendor=" + ActorName(akVendor) + " city=" + LocName(akCity) + " hour=" + HourText() + asDetail)
    Debug.Notification(ActorName(akFollower) + " skips the shop: " + ReasonText(asReason) + ".")
EndFunction

; Give-up of a running trip. 5b E10 (D082): a trip that started the scene ends it first (SceneEnd:
; scene and quest stopped, WaitingForPlayer given back, package evaluated); the follower framework
; then brings the follower back.
; 5b E7 (D078): only the first closer writes. The tick and the location event can both close the
; same trip (fase5br c-saiu: a second "giveup reason=player_left ... vendor=None city=None state=0").
Function GiveUp(string asReason) global
    if !ClaimTripEnd()
        return
    endif
    CloseTrip(asReason, "")
EndFunction

; 5b E11: GiveUp with fields written before trip= (follower_away, D084).
Function GiveUpDetail(string asReason, string asDetail) global
    if !ClaimTripEnd()
        return
    endif
    CloseTrip(asReason, asDetail)
EndFunction

; The close of a trip whose end the caller already claimed (GiveUp, GiveUpDetail, Arrive).
Function CloseTrip(string asReason, string asDetail) global
    SceneEnd(asReason)
    Actor f = GetTripFollower()
    Actor v = GetTripVendor()
    float ws = StorageUtil.GetFloatValue(None, K("walkstart"), 0.0)
    string el = "none"
    if ws > 0.0
        el = "" + (Utility.GetCurrentRealTime() - ws)
    endif
    Log("giveup reason=" + asReason + " follower=" + RotM_Derive.GetStableIdentity(f) + " name=" + ActorName(f) + " vendor=" + ActorName(v) + " city=" + LocName(GetTripCity()) + asDetail + " trip=" + GetTrip() + " state=" + GetTripState() + " elapsed=" + el + " hour=" + HourText())
    Debug.Notification(ActorName(f) + " gives up the shop trip: " + ReasonText(asReason) + ".")
    ClearTrip()
EndFunction

; ============================================================
; the request outside the walls (5b E7, D076)
; ============================================================
; A walled city has its own worldspace (WhiterunWorld): its vendors stand there or behind doors
; that lead there. Its Location also covers the cells outside the walls, in Tamriel (fase5br:
; WhiterunExterior01/14/13/04 = 0x961B/0x961C/0x95FD/0x95FC, Location = WhiterunLocation), where
; OnLocationChange fires and no vendor can be reached on foot without the gate's load door. There
; the request waits: state Pending, a tick every GetPendingTickSeconds on the quest, and the ask
; runs (a new scan) when the player's worldspace is one of the targets. The gate fires no
; OnLocationChange (both sides are Whiterun), hence the tick.

Location Function GetPendingCity() global
    return StorageUtil.GetFormValue(None, K("pcity")) as Location
EndFunction

Function ClearPending() global
    SetTripState(StateIdle())
    StorageUtil.UnsetFormValue(None, K("pcity"))
    StorageUtil.UnsetFloatValue(None, K("pstart"))
    StorageUtil.IntListClear(None, K("ptargets"))
EndFunction

Function SchedulePendingTick() global
    Quest q = GetHost()
    if q != None
        q.RegisterForSingleUpdate(GetPendingTickSeconds())
    endif
EndFunction

; The first closer of a pending request claims it (the tick and the location event can both close it).
bool Function ClaimPendingEnd() global
    if GetTripState() != StatePending()
        return false
    endif
    return StorageUtil.AdjustIntValue(None, K("pclaim"), 1) == 1
EndFunction

Function StartPending(Location akCity, int[] aiTargets, WorldSpace akPlayerSpace, string asDetail) global
    StorageUtil.SetFormValue(None, K("pcity"), akCity)
    StorageUtil.SetFloatValue(None, K("pstart"), Utility.GetCurrentRealTime())
    StorageUtil.IntListCopy(None, K("ptargets"), aiTargets)
    StorageUtil.SetIntValue(None, K("pclaim"), 0)
    SetTripState(StatePending())
    Log("pending reason=outside_walls city=" + LocName(akCity) + " ws=" + Hex(akPlayerSpace) + " hour=" + HourText() + " targets=" + HexIdList(aiTargets) + asDetail)
    SchedulePendingTick()
EndFunction

Function PendingDrop(string asReason) global
    if !ClaimPendingEnd()
        return
    endif
    float waited = Utility.GetCurrentRealTime() - StorageUtil.GetFloatValue(None, K("pstart"))
    Log("pending_drop reason=" + asReason + " city=" + LocName(GetPendingCity()) + " waited=" + waited + " hour=" + HourText())
    ClearPending()
EndFunction

; The tick of a pending request (Tick, state Pending).
Function TickPending() global
    Actor player = Game.GetPlayer()
    Location city = GetPendingCity()
    if !IsInCity(city, player.GetCurrentLocation())
        PendingDrop("player_left")
        return
    endif
    float waited = Utility.GetCurrentRealTime() - StorageUtil.GetFloatValue(None, K("pstart"))
    WorldSpace ws = player.GetWorldSpace()
    if ws != None && StorageUtil.IntListHas(None, K("ptargets"), ws.GetFormID())
        if !ClaimPendingEnd()
            return
        endif
        Log("pending_done city=" + LocName(city) + " ws=" + Hex(ws) + " waited=" + waited + " hour=" + HourText())
        ClearPending()
        TryAsk(city, Utility.GetCurrentRealTime())
        return
    endif
    if waited >= GetPendingSeconds()
        PendingDrop("expired")
        return
    endif
    SchedulePendingTick()
EndFunction

; The spaces the request waits for. With a chosen vendor whose space is known: that space, when
; not the player's. Without one, or with its space unknown (0): every known vendor space, when
; none is the player's. Empty = no wait (a city without walls, a player indoors, or no vendor
; space known: today's behaviour).
int[] Function PendingTargets(int aiBestSpace, int[] aiSpaces, int aiCount, int aiPlayerSpace) global
    int[] t = PapyrusUtil.IntArray(0)
    ; -1 = no chosen vendor, 0 = unknown; a FormID in the FE/FF range is negative, hence not "> 0".
    if aiBestSpace != -1 && aiBestSpace != 0
        if aiBestSpace != aiPlayerSpace
            t = PapyrusUtil.PushInt(t, aiBestSpace)
        endif
        return t
    endif
    int i = 0
    while i < aiCount
        int sp = aiSpaces[i]
        if sp == aiPlayerSpace
            return PapyrusUtil.IntArray(0)
        endif
        if sp != 0 && PapyrusUtil.CountInt(t, sp) == 0
            t = PapyrusUtil.PushInt(t, sp)
        endif
        i += 1
    endWhile
    return t
EndFunction

; Where a vendor is reached from: its worldspace outdoors; indoors, the worldspace its cell's load
; doors lead to (PO3 GetDoorDestination, PO3_SKSEFunctions.psc l. 623), crossing at most
; GetSpaceHopsMax cells. None = unknown, which never makes a request wait.
WorldSpace Function VendorSpace(Actor akVendor, bool abPo3) global
    WorldSpace ws = akVendor.GetWorldSpace()
    if ws != None || !abPo3
        return ws
    endif
    return CellExitSpace(akVendor.GetParentCell(), GetSpaceHopsMax())
EndFunction

WorldSpace Function CellExitSpace(Cell akCell, int aiHops) global
    if akCell == None || aiHops <= 0
        return None
    endif
    ; 29 = kDoor (FormType.psc); Cell.GetNumRefs / GetNthRef (Cell.psc l. 39/42).
    int n = akCell.GetNumRefs(29)
    if n > GetSpaceDoorsMax()
        n = GetSpaceDoorsMax()
    endif
    ObjectReference[] inner = new ObjectReference[8]
    int k = 0
    int i = 0
    while i < n
        ObjectReference doorRef = akCell.GetNthRef(i, 29)
        if doorRef != None
            ObjectReference dest = PO3_SKSEFunctions.GetDoorDestination(doorRef)
            if dest != None
                WorldSpace out = dest.GetWorldSpace()
                if out != None
                    return out
                endif
                if k < 8
                    inner[k] = dest
                    k += 1
                endif
            endif
        endif
        i += 1
    endWhile
    int j = 0
    while j < k
        Cell nextCell = inner[j].GetParentCell()
        if nextCell != None && nextCell != akCell
            WorldSpace deeper = CellExitSpace(nextCell, aiHops - 1)
            if deeper != None
                return deeper
            endif
        endif
        j += 1
    endWhile
    return None
EndFunction

; ============================================================
; the request near the vendor (5b E10, D080)
; ============================================================
; The choice keeps every vendor it accepts (open, with a chest, a trade the follower wants:
; status 2 and score > 0 in the scan). The request then waits, state Near, until the follower
; stands within GetNearDistance of one of them for GetNearHoldSeconds - the nearest one in range,
; open at that moment. Indoors the distance counts only in the vendor's own cell, outdoors only in
; its worldspace (a distance across cells compares unrelated coordinates). Leaving the city drops
; the request, as outside the walls (D076); no try is spent until the trigger.

Location Function GetNearCity() global
    return StorageUtil.GetFormValue(None, K("ncity")) as Location
EndFunction

Function ClearNear() global
    SetTripState(StateIdle())
    StorageUtil.UnsetFormValue(None, K("ncity"))
    StorageUtil.UnsetFormValue(None, K("nfollower"))
    StorageUtil.UnsetFormValue(None, K("nheld"))
    StorageUtil.UnsetFloatValue(None, K("nheldsince"))
    StorageUtil.UnsetFloatValue(None, K("nstart"))
    StorageUtil.UnsetIntValue(None, K("nsellable"))
    StorageUtil.FormListClear(None, K("ncands"))
EndFunction

Function ScheduleNearTick() global
    Quest q = GetHost()
    if q != None
        q.RegisterForSingleUpdate(GetNearTickSeconds())
    endif
EndFunction

; The first closer of a near request claims it (the tick and the location event can both close it).
bool Function ClaimNearEnd() global
    if GetTripState() != StateNear()
        return false
    endif
    return StorageUtil.AdjustIntValue(None, K("nclaim"), 1) == 1
EndFunction

Function StartNear(Actor akFollower, Location akCity, Form[] akCands, int aiSellable, string asDetail) global
    StorageUtil.SetFormValue(None, K("ncity"), akCity)
    StorageUtil.SetFormValue(None, K("nfollower"), akFollower)
    StorageUtil.UnsetFormValue(None, K("nheld"))
    StorageUtil.SetFloatValue(None, K("nstart"), Utility.GetCurrentRealTime())
    StorageUtil.SetIntValue(None, K("nsellable"), aiSellable)
    StorageUtil.FormListCopy(None, K("ncands"), akCands)
    StorageUtil.SetIntValue(None, K("nclaim"), 0)
    SetTripState(StateNear())
    string names = ""
    int i = 0
    while i < akCands.Length
        if i > 0
            names += ","
        endif
        names += ActorName(akCands[i] as Actor)
        i += 1
    endWhile
    Log("pending reason=not_near city=" + LocName(akCity) + " follower=" + RotM_Derive.GetStableIdentity(akFollower) + " name=" + ActorName(akFollower) + " candidates=" + akCands.Length + " vendors=" + names + " distance=" + GetNearDistance() + " hold=" + GetNearHoldSeconds() + " hour=" + HourText() + asDetail)
    ScheduleNearTick()
EndFunction

Function NearDrop(string asReason) global
    if !ClaimNearEnd()
        return
    endif
    float waited = Utility.GetCurrentRealTime() - StorageUtil.GetFloatValue(None, K("nstart"))
    Actor f = StorageUtil.GetFormValue(None, K("nfollower")) as Actor
    Log("pending_drop reason=" + asReason + " kind=near city=" + LocName(GetNearCity()) + " follower=" + RotM_Derive.GetStableIdentity(f) + " waited=" + waited + " hour=" + HourText())
    ClearNear()
EndFunction

; Distance from the follower to a vendor, or -1.0 when they are not in a comparable space: indoors
; the same cell, outdoors the same worldspace.
float Function NearDistance(Actor akFollower, Actor akVendor) global
    WorldSpace wv = akVendor.GetWorldSpace()
    if wv == None
        Cell cv = akVendor.GetParentCell()
        if cv == None || akFollower.GetParentCell() != cv
            return -1.0
        endif
    elseif akFollower.GetWorldSpace() != wv
        return -1.0
    endif
    return akFollower.GetDistance(akVendor)
EndFunction

; The tick of a near request (Tick, state Near).
Function TickNear() global
    Actor player = Game.GetPlayer()
    Location city = GetNearCity()
    if !IsInCity(city, player.GetCurrentLocation())
        NearDrop("player_left")
        return
    endif
    Actor f = StorageUtil.GetFormValue(None, K("nfollower")) as Actor
    if f == None || f.IsDead() || !RotM_Follower.IsFollower(f)
        NearDrop("follower_absent")
        return
    endif
    float now = Utility.GetCurrentRealTime()
    float waited = now - StorageUtil.GetFloatValue(None, K("nstart"))
    if waited >= GetNearSeconds()
        NearDrop("expired")
        return
    endif
    ; The nearest accepted vendor in range, open now. A follower that cannot go now (combat, not
    ; autonomous) holds nobody.
    Actor v = None
    float vd = 0.0
    int n = StorageUtil.FormListCount(None, K("ncands"))
    if IsFollowerEligible(f)
        int i = 0
        while i < n
            Actor a = StorageUtil.FormListGet(None, K("ncands"), i) as Actor
            if a != None && !a.IsDead() && !a.IsDisabled()
                float d = NearDistance(f, a)
                if d >= 0.0 && d <= GetNearDistance() && (v == None || d < vd)
                    if RotM_Wallet.IsVendorOpenNow(a)
                        v = a
                        vd = d
                    endif
                endif
            endif
            i += 1
        endWhile
    endif
    Actor held = StorageUtil.GetFormValue(None, K("nheld")) as Actor
    if v == None
        if held != None
            StorageUtil.UnsetFormValue(None, K("nheld"))
        endif
        ScheduleNearTick()
        return
    endif
    if v != held
        StorageUtil.SetFormValue(None, K("nheld"), v)
        StorageUtil.SetFloatValue(None, K("nheldsince"), now)
        ScheduleNearTick()
        return
    endif
    float heldFor = now - StorageUtil.GetFloatValue(None, K("nheldsince"))
    if heldFor < GetNearHoldSeconds()
        ScheduleNearTick()
        return
    endif
    ObjectReference chest = RotM_Wallet.GetVendorChest(v)
    if chest == None
        StorageUtil.UnsetFormValue(None, K("nheld"))
        ScheduleNearTick()
        return
    endif
    if !ClaimNearEnd()
        return
    endif
    Log("near vendor=" + ActorName(v) + " follower=" + RotM_Derive.GetStableIdentity(f) + " dist=" + vd + " held=" + heldFor + " hour=" + HourText() + " name=" + ActorName(f) + " vendorRef=" + Hex(v) + " city=" + LocName(city) + " waited=" + waited + " candidates=" + n + " fcell=" + CellText(f))
    int sellable = StorageUtil.GetIntValue(None, K("nsellable"))
    ClearNear()
    if !TakeTry(f, city)
        return
    endif
    Ask(f, v, chest, city, RotM_Panel.GetPolesForActor(f), sellable)
EndFunction

; ============================================================
; the vendor scan (5b E7, D077)
; ============================================================
; The choice is the one of D066/D071 (open now, then the most of the three trades, then the bigger
; chest gold, ties in discovery order), computed with fewer native calls and on several threads:
;   - the loot pass runs once per follower (SellSummary), not once per vendor;
;   - each vendor chest is read in ONE pass that keeps exactly what PickStock and BuyGear would
;     pick (same filters, same order, same ties); the purchase lines are then simulated in
;     PlanPurchases' order and gear counts when a beater fits the budget left;
;   - the class, the equipped scores and the slot masks are read once per follower;
;   - the JobMerchantFaction members are split in GetScanThreads slices; the caller scans slice 0
;     and mod-event workers (RotM_MealBoot.OnShopScan) the others. A worker that does not report
;     in GetScanWaitSeconds has its slice scanned by the caller, so the result does not depend on
;     the workers.
; One "shop vendor" line per vendor (D075, now with t= and space=) and one "shop scan" line per
; choice, both written by the caller in discovery order.

string Function GetScanRoot() global
    return "RotM_shopscan_"
EndFunction

string Function ScanPrefix(int aiScan) global
    return GetScanRoot() + aiScan + "_"
EndFunction

int Function B2I(bool abValue) global
    if abValue
        return 1
    endif
    return 0
EndFunction

string Function HexId(int aiFormId, bool abPo3) global
    if aiFormId == 0
        return "None"
    endif
    if abPo3
        return PO3_SKSEFunctions.IntToString(aiFormId, true)
    endif
    return "" + aiFormId
EndFunction

string Function HexIdList(int[] aiIds) global
    bool po3 = RotM_Exit.IsPo3Present()
    string s = ""
    int i = 0
    while i < aiIds.Length
        if i > 0
            s += ","
        endif
        s += HexId(aiIds[i], po3)
        i += 1
    endWhile
    if s == ""
        return "none"
    endif
    return s
EndFunction

; The JobMerchantFaction members (PO3 GetAllActorsInFaction), without None entries, as Form[] so
; the workers get the same list in the same order (StorageUtil.FormListCopy).
Form[] Function ScanMembers() global
    Faction jm = RotM_Wallet.GetMerchantFaction()
    if jm == None || !RotM_Exit.IsPo3Present()
        return Utility.CreateFormArray(0)
    endif
    Actor[] all = PO3_SKSEFunctions.GetAllActorsInFaction(jm)
    int n = 0
    int i = 0
    while i < all.Length
        if all[i] != None
            n += 1
        endif
        i += 1
    endWhile
    Form[] r = Utility.CreateFormArray(n)
    int k = 0
    i = 0
    while i < all.Length
        if all[i] != None
            r[k] = all[i]
            k += 1
        endif
        i += 1
    endWhile
    return r
EndFunction

; GearScore with the class and the carried weapon kinds read once; same result.
int Function GearScoreFast(Form akItem, string asMode, bool abMage, string[] asCarried) global
    if akItem == None
        return 0
    endif
    Weapon w = akItem as Weapon
    if w != None
        if asMode == "value"
            return w.GetGoldValue()
        elseif asMode == "defense" || asMode == "focus"
            return 0
        elseif asMode == "variety"
            if HasPole(asCarried, WeaponKind(w))
                return 0
            endif
            return 1
        endif
        return w.GetBaseDamage()
    endif
    Armor a = akItem as Armor
    if a != None
        if asMode == "value" || (abMage && a.IsClothing())
            return a.GetGoldValue()
        endif
        return a.GetArmorRating()
    endif
    return 0
EndFunction

; The weapon kinds the follower carries (CarriesWeaponKind for every kind at once).
string[] Function CarriedWeaponKinds(Actor akFollower) global
    string[] s = PapyrusUtil.StringArray(0)
    Form[] inv = akFollower.GetContainerForms()
    int i = 0
    while i < inv.Length
        Weapon w = inv[i] as Weapon
        if w != None && akFollower.GetItemCount(w) > 0
            string kind = WeaponKind(w)
            if !HasPole(s, kind)
                s = PapyrusUtil.PushString(s, kind)
            endif
        endif
        i += 1
    endWhile
    return s
EndFunction

; The follower's side of the choice, read once. Layout:
;   0 cheapest sale unit (0 = nothing to sell)  1 budget (wallet total)
;   2 Cauteloso  3 Glutao  4 Estudioso  5 Exigente
;   6 weapon line on  7 armor line on  8 shield allowed  9 mage
;   10 score of the equipped weapon  11-16 score worn per GearSlotTable slot  17-22 slot masks
;   23 player outdoors (vendor spaces wanted)  24 PO3 present
int[] Function ScanContext(Actor akFollower, string[] asPoles, int[] aiSell, string asMode, string[] asWk, string[] asAk, string[] asCarried, bool abNeedSpace) global
    int[] ci = new int[25]
    ci[0] = aiSell[1]
    ci[1] = RotM_Wallet.GetGoldTotal(akFollower)
    ci[2] = B2I(HasPole(asPoles, "Cauteloso"))
    ci[3] = B2I(HasPole(asPoles, "Glutao"))
    ci[4] = B2I(HasPole(asPoles, "Estudioso"))
    ci[5] = B2I(HasPole(asPoles, "Exigente"))
    ci[6] = B2I(asWk.Length > 0)
    ci[7] = B2I(asAk.Length > 0)
    bool mage = IsMage(akFollower)
    ci[9] = B2I(mage)
    if asWk.Length > 0
        ci[10] = GearScoreFast(akFollower.GetEquippedWeapon(false), asMode, mage, asCarried)
    endif
    if asAk.Length > 0
        ci[8] = B2I(AllowsShield(akFollower))
        int[] slots = GearSlotTable()
        int j = 0
        while j < slots.Length
            int mask = Armor.GetMaskForSlot(slots[j])
            ci[17 + j] = mask
            ci[11 + j] = GearScoreFast(akFollower.GetWornForm(mask), asMode, mage, asCarried)
            j += 1
        endWhile
    endif
    ci[23] = B2I(abNeedSpace)
    ci[24] = B2I(RotM_Exit.IsPo3Present())
    return ci
EndFunction

; The first GearSlotTable index whose mask the piece occupies (ArmorSlotOf, masks read once).
int Function SlotIndexOf(Armor akA, int[] ci) global
    int m = akA.GetSlotMask()
    int j = 0
    while j < 6
        if Math.LogicalAnd(m, ci[17 + j]) != 0
            return j
        endif
        j += 1
    endWhile
    return -1
EndFunction

; One purchase line of the dry plan (BuyOne with the stock pick already made). b[0] budget, b[1] lines.
Function SimLine(int[] b, Form akItem, int aiValue, int aiStock, int aiMaxQty) global
    if akItem == None
        return
    endif
    int unit = BuyUnitPriceOf(aiValue)
    int qty = aiMaxQty
    if qty > aiStock
        qty = aiStock
    endif
    if qty > b[0] / unit
        qty = b[0] / unit
    endif
    if qty <= 0
        return
    endif
    b[0] = b[0] - unit * qty
    b[1] = b[1] + 1
EndFunction

; The vendor's score: one point each for sell, consumables and gear (D066, D071) - the values
; DoSales and PlanPurchases' dry runs give, from one pass over the chest.
int Function ScoreVendor(Actor akFollower, ObjectReference akChest, int aiChestGold, int[] ci, string[] asWk, string[] asAk, string[] asCarried, string asMode) global
    int score = 0
    if ci[0] > 0 && ci[0] <= aiChestGold
        score = 1
    endif
    int total = ci[1]
    bool potMinOn = ci[2] == 1
    bool potMaxOn = ci[5] == 1
    bool foodOn = ci[2] == 1 || ci[3] == 1
    bool bookOn = ci[4] == 1
    bool wOn = ci[6] == 1
    bool aOn = ci[7] == 1
    bool shieldOk = ci[8] == 1
    bool mage = ci[9] == 1
    if total <= 0 || (!potMinOn && !potMaxOn && !foodOn && !bookOn && !wOn && !aOn)
        return score
    endif
    int[] slots = GearSlotTable()
    Form potMin = None
    int potMinV = 0
    int potMinN = 0
    Form potMax = None
    int potMaxV = 0
    int potMaxN = 0
    Form foodMin = None
    int foodMinV = 0
    int foodMinN = 0
    Form tomeMin = None
    int tomeMinV = 0
    int tomeMinN = 0
    Form scrollMin = None
    int scrollMinV = 0
    int scrollMinN = 0
    int gearMin = 0
    Form[] stock = akChest.GetContainerForms()
    int i = 0
    while i < stock.Length
        Form it = stock[i]
        if it != None
            Potion p = it as Potion
            Book b = it as Book
            Scroll sc = it as Scroll
            Weapon w = it as Weapon
            Armor a = it as Armor
            if p != None
                if potMinOn || potMaxOn || foodOn
                    int pv = it.GetGoldValue()
                    if pv > 0
                        if p.IsFood()
                            if foodOn && (foodMin == None || pv < foodMinV) && it.IsPlayable()
                                int fn = akChest.GetItemCount(it)
                                if fn > 0
                                    foodMin = it
                                    foodMinV = pv
                                    foodMinN = fn
                                endif
                            endif
                        elseif !p.IsPoison()
                            bool wantMin = potMinOn && (potMin == None || pv < potMinV)
                            bool wantMax = potMaxOn && (potMax == None || pv > potMaxV)
                            if (wantMin || wantMax) && it.IsPlayable()
                                int pn = akChest.GetItemCount(it)
                                if pn > 0
                                    if wantMin
                                        potMin = it
                                        potMinV = pv
                                        potMinN = pn
                                    endif
                                    if wantMax
                                        potMax = it
                                        potMaxV = pv
                                        potMaxN = pn
                                    endif
                                endif
                            endif
                        endif
                    endif
                endif
            elseif b != None
                if bookOn
                    Spell sp = b.GetSpell()
                    if sp != None
                        int bv = it.GetGoldValue()
                        if bv > 0 && (tomeMin == None || bv < tomeMinV) && it.IsPlayable()
                            int bn = akChest.GetItemCount(it)
                            if bn > 0 && !akFollower.HasSpell(sp)
                                tomeMin = it
                                tomeMinV = bv
                                tomeMinN = bn
                            endif
                        endif
                    endif
                endif
            elseif sc != None
                if bookOn
                    int sv = it.GetGoldValue()
                    if sv > 0 && (scrollMin == None || sv < scrollMinV) && it.IsPlayable()
                        int sn = akChest.GetItemCount(it)
                        if sn > 0
                            scrollMin = it
                            scrollMinV = sv
                            scrollMinN = sn
                        endif
                    endif
                endif
            elseif w != None
                if wOn
                    int wv = it.GetGoldValue()
                    if wv > 0
                        int wp = BuyUnitPriceOf(wv)
                        if wp <= total && (gearMin == 0 || wp < gearMin) && it.IsPlayable() && akChest.GetItemCount(it) > 0
                            if HasPole(asWk, WeaponSkillOf(w)) && GearScoreFast(it, asMode, mage, asCarried) > ci[10]
                                gearMin = wp
                            endif
                        endif
                    endif
                endif
            elseif a != None
                if aOn
                    int av = it.GetGoldValue()
                    if av > 0
                        int ap = BuyUnitPriceOf(av)
                        if ap <= total && (gearMin == 0 || ap < gearMin) && it.IsPlayable() && akChest.GetItemCount(it) > 0
                            if !a.IsJewelry() && HasPole(asAk, ArmorSkillOf(a))
                                int sj = SlotIndexOf(a, ci)
                                if sj >= 0 && (slots[sj] != 39 || shieldOk)
                                    if GearScoreFast(it, asMode, mage, asCarried) > ci[11 + sj]
                                        gearMin = ap
                                    endif
                                endif
                            endif
                        endif
                    endif
                endif
            endif
        endif
        i += 1
    endWhile
    int[] bud = new int[2]
    bud[0] = total
    if ci[2] == 1
        SimLine(bud, potMin, potMinV, potMinN, GetCautiousPotionQty())
        SimLine(bud, foodMin, foodMinV, foodMinN, GetCautiousFoodQty())
    endif
    if ci[3] == 1
        SimLine(bud, foodMin, foodMinV, foodMinN, GetGluttonFoodQty())
    endif
    if ci[4] == 1
        SimLine(bud, tomeMin, tomeMinV, tomeMinN, 1)
        SimLine(bud, scrollMin, scrollMinV, scrollMinN, 1)
    endif
    if ci[5] == 1
        SimLine(bud, potMax, potMaxV, potMaxN, 1)
    endif
    if bud[1] > 0
        score += 1
    endif
    ; Gear: the weapon line runs with the budget left by the consumables, the armor line with what
    ; the weapon left - so a gear line exists exactly when some beater fits that first budget.
    if gearMin > 0 && gearMin <= bud[0]
        score += 1
    endif
    return score
EndFunction

; One slice: the members at aiSlice, aiSlice + aiThreads, ... For each city vendor (the D060
; test: in the city, alive, enabled, not a follower, a vendor; location first): open now
; (IsVendorOpenNow), chest, score, space, and the vendor line, added to the lists under asOut in
; member order. info = chest gold * 16 + score * 4 + status
; (0 closed, 1 open without chest, 2 open with chest).
Function ScanSlice(Form[] akMembers, Location akCity, Actor akFollower, int[] ci, string[] asWk, string[] asAk, string[] asCarried, string asMode, int aiSlice, int aiThreads, string asOut, float afT0) global
    Faction mf = RotM_Wallet.GetMerchantFaction()
    Form gold = RotM_Exit.GetGoldForm()
    bool po3 = ci[24] == 1
    float h = RotM_Wallet.GetGameHour()
    string hour = "" + h
    int i = aiSlice
    while i < akMembers.Length
        Actor a = akMembers[i] as Actor
        if a != None
            Location loc = a.GetCurrentLocation()
            if IsInCity(akCity, loc) && !a.IsDead() && !a.IsDisabled() && !RotM_Follower.IsFollowerSignal(a)
                Faction vf = RotM_Wallet.GetVendorFactionOf(a)
                if vf != None || (mf != None && a.IsInFaction(mf))
                    string sht = "none"
                    string eht = "none"
                    bool isOpen = false
                    if vf != None
                        int sh = vf.GetVendorStartHour()
                        int eh = vf.GetVendorEndHour()
                        sht = "" + sh
                        eht = "" + eh
                        if sh == eh
                            Debug.Trace("RotM_Wallet: vendorhours closed reason=start_equals_end vendor=" + a.GetDisplayName() + " start=" + sh + " end=" + eh)
                        else
                            isOpen = RotM_Wallet.IsHourInWindow(h, sh, eh)
                        endif
                    endif
                    int status = 0
                    int score = 0
                    int cg = 0
                    string scoreText = "none"
                    if isOpen
                        ObjectReference c = vf.GetMerchantContainer()
                        if c != None
                            status = 2
                            cg = c.GetItemCount(gold)
                            score = ScoreVendor(akFollower, c, cg, ci, asWk, asAk, asCarried, asMode)
                            scoreText = "" + score
                        else
                            status = 1
                            scoreText = "no_chest"
                        endif
                    endif
                    int spaceId = 0
                    if ci[23] == 1
                        WorldSpace sp = VendorSpace(a, po3)
                        if sp != None
                            spaceId = sp.GetFormID()
                        endif
                    endif
                    int locId = 0
                    if loc != None
                        locId = loc.GetFormID()
                    endif
                    int vfId = 0
                    if vf != None
                        vfId = vf.GetFormID()
                    endif
                    string line = "vendor name=" + ActorName(a) + " ref=" + HexId(a.GetFormID(), po3) + " loc=" + LocName(loc) + " open" + RotM_Panel.LogBool(isOpen) + " faction=" + HexId(vfId, po3) + " start=" + sht + " end=" + eht + " score=" + scoreText + " lochex=" + HexId(locId, po3) + " hour=" + hour + " t=" + (Utility.GetCurrentRealTime() - afT0) + " space=" + HexId(spaceId, po3)
                    StorageUtil.IntListAdd(None, asOut + "i", i)
                    StorageUtil.IntListAdd(None, asOut + "n", cg * 16 + score * 4 + status)
                    StorageUtil.IntListAdd(None, asOut + "s", spaceId)
                    StorageUtil.StringListAdd(None, asOut + "t", line)
                endif
            endif
        endif
        i += aiThreads
    endWhile
EndFunction

; RotM_MealBoot.OnShopScan (mod event sent by TryAsk): one worker of the scan, on its own thread.
Function ScanWorker(int aiScan, int aiSlice) global
    if aiScan <= 0 || StorageUtil.GetIntValue(None, K("scancur")) != aiScan
        return
    endif
    string p = ScanPrefix(aiScan)
    StorageUtil.AdjustIntValue(None, p + "started", 1)
    Form[] members = StorageUtil.FormListToArray(None, p + "m")
    Location city = StorageUtil.GetFormValue(None, p + "city") as Location
    Actor f = StorageUtil.GetFormValue(None, p + "f") as Actor
    int[] ci = StorageUtil.IntListToArray(None, p + "ci")
    string[] wk = StorageUtil.StringListToArray(None, p + "wk")
    string[] ak = StorageUtil.StringListToArray(None, p + "ak")
    string[] carried = StorageUtil.StringListToArray(None, p + "carried")
    string mode = StorageUtil.GetStringValue(None, p + "mode")
    int threads = StorageUtil.GetIntValue(None, p + "threads")
    float t0 = StorageUtil.GetFloatValue(None, p + "t0")
    if f == None || ci.Length < 25 || threads <= aiSlice
        return
    endif
    ScanSlice(members, city, f, ci, wk, ak, carried, mode, aiSlice, threads, p + "o" + aiSlice + "_", t0)
    if StorageUtil.GetIntValue(None, K("scancur")) == aiScan
        StorageUtil.SetIntValue(None, p + "done" + aiSlice, 1)
        StorageUtil.AdjustIntValue(None, p + "done", 1)
    endif
EndFunction

; ============================================================
; entry points
; ============================================================

; RotM_MealEffect.OnLocationChange, player only.
Function HandlePlayerLocationChange(Location akOld, Location akNew) global
    float t0 = Utility.GetCurrentRealTime()
    int st = GetTripState()
    if st == StatePending()
        ; 5b E7 (D076): leaving the city drops the request; moving inside it keeps waiting.
        if !IsInCity(GetPendingCity(), akNew)
            PendingDrop("player_left")
        endif
        return
    endif
    if st == StateNear()
        ; 5b E10 (D080): the same for the request near the vendor.
        if !IsInCity(GetNearCity(), akNew)
            NearDrop("player_left")
        endif
        return
    endif
    if st != StateIdle()
        if !IsInCity(GetTripCity(), akNew)
            GiveUp("player_left")
        endif
        return
    endif
    if !IsCityOrTown(akNew)
        return
    endif
    if IsInCity(akNew, akOld)
        Log("skip reason=inside_city city=" + LocName(akNew) + " from=" + LocName(akOld))
        return
    endif
    TryAsk(akNew, t0)
EndFunction

; afT0: real time of the entry (or of the end of the wait outside the walls); the scan line's
; elapsed counts from it. A second request while one is still choosing is skipped.
Function TryAsk(Location akCity, float afT0) global
    if !RotM_Config.IsShopOn()
        Debug.Trace("RotM_Shop: shop skip reason=option_off city=" + LocName(akCity))
        return
    endif
    float now = Utility.GetCurrentRealTime()
    float busy = StorageUtil.GetFloatValue(None, K("busy"), 0.0)
    if busy > 0.0 && now >= busy && now - busy < GetBusySeconds()
        Log("skip reason=busy city=" + LocName(akCity) + " since=" + (now - busy) + " hour=" + HourText())
        return
    endif
    StorageUtil.SetFloatValue(None, K("busy"), now)
    TryAskRun(akCity, afT0)
    StorageUtil.UnsetFloatValue(None, K("busy"))
EndFunction

Function TryAskRun(Location akCity, float afT0) global
    Actor player = Game.GetPlayer()
    if player.IsInCombat()
        Log("skip reason=player_combat city=" + LocName(akCity))
        return
    endif
    Actor[] fs = RotM_Follower.GetFollowers()
    Actor pick = None
    string[] pickPoles
    int[] sell
    bool haveSell = false
    bool anyEligible = false
    int i = 0
    while i < fs.Length && pick == None
        Actor a = fs[i]
        if IsFollowerEligible(a)
            anyEligible = true
            string[] poles = RotM_Panel.GetPolesForActor(a)
            ; Something to trade (the old HasSomethingToTrade, the cheap side first): gold and a
            ; pole or class that buys, or a sellable stack.
            if RotM_Wallet.GetGoldTotal(a) > 0 && (BuysConsumables(poles) || BuysGear(a, poles))
                pick = a
                pickPoles = poles
            else
                int[] sm = SellSummary(a, poles)
                if sm[0] > 0
                    pick = a
                    pickPoles = poles
                    sell = sm
                    haveSell = true
                endif
            endif
        endif
        i += 1
    endWhile
    if !anyEligible
        Log("skip reason=no_follower city=" + LocName(akCity) + " followers=" + fs.Length)
        return
    endif
    if pick == None
        ; Nobody wants anything: logged, not notified and not counted (nobody asked to go).
        Log("giveup reason=nothing_to_trade follower=none city=" + LocName(akCity) + " followers=" + fs.Length + " hour=" + HourText())
        return
    endif
    if IsCapReached(akCity)
        TakeTry(pick, akCity)
        return
    endif
    if !haveSell
        sell = SellSummary(pick, pickPoles)
    endif
    int sellable = sell[0]
    float tPick = Utility.GetCurrentRealTime() - afT0

    ; the follower's side, read once
    string mode = GearMode(pickPoles)
    string[] wk = PapyrusUtil.StringArray(0)
    if GetMaxGearWeapons() > 0 && mode != "focus"
        wk = WeaponSkillsFor(pick)
    endif
    string[] ak = PapyrusUtil.StringArray(0)
    if GetMaxGearArmor() > 0
        ak = ArmorKindsFor(pick)
    endif
    string[] carried = PapyrusUtil.StringArray(0)
    if wk.Length > 0 && mode == "variety"
        carried = CarriedWeaponKinds(pick)
    endif
    WorldSpace pws = player.GetWorldSpace()
    int[] ci = ScanContext(pick, pickPoles, sell, mode, wk, ak, carried, pws != None)

    ; the scan
    float tScan0 = Utility.GetCurrentRealTime()
    Form[] members = ScanMembers()
    int threads = GetScanThreads()
    if members.Length <= threads
        threads = 1
    endif
    int scanId = StorageUtil.AdjustIntValue(None, K("scanid"), 1)
    string p = ScanPrefix(scanId)
    StorageUtil.ClearAllPrefix(GetScanRoot())
    if threads > 1
        StorageUtil.FormListCopy(None, p + "m", members)
        StorageUtil.SetFormValue(None, p + "city", akCity)
        StorageUtil.SetFormValue(None, p + "f", pick)
        StorageUtil.IntListCopy(None, p + "ci", ci)
        StorageUtil.StringListCopy(None, p + "wk", wk)
        StorageUtil.StringListCopy(None, p + "ak", ak)
        StorageUtil.StringListCopy(None, p + "carried", carried)
        StorageUtil.SetStringValue(None, p + "mode", mode)
        StorageUtil.SetIntValue(None, p + "threads", threads)
        StorageUtil.SetFloatValue(None, p + "t0", tScan0)
        StorageUtil.SetIntValue(None, K("scancur"), scanId)
        Quest q = GetHost()
        int w = 1
        while w < threads && q != None
            q.SendModEvent(GetScanEvent(), "" + scanId, w as float)
            w += 1
        endWhile
    endif
    ScanSlice(members, akCity, pick, ci, wk, ak, carried, mode, 0, threads, p + "o0_", tScan0)
    int started = 0
    if threads > 1
        float waitStart = Utility.GetCurrentRealTime()
        bool waiting = true
        while waiting
            float waitedScan = Utility.GetCurrentRealTime() - waitStart
            if StorageUtil.GetIntValue(None, p + "done") >= threads - 1
                waiting = false
            elseif waitedScan >= GetScanWaitSeconds()
                waiting = false
            elseif waitedScan >= GetScanStartSeconds() && StorageUtil.GetIntValue(None, p + "started") == 0
                waiting = false
            else
                Utility.Wait(0.1)
            endif
        endWhile
        started = StorageUtil.GetIntValue(None, p + "started")
    endif

    ; merge the slices (a slice whose worker did not report is scanned here)
    int[] idx = new int[128]
    int[] info = new int[128]
    int[] space = new int[128]
    string[] text = new string[128]
    int cnt = 0
    int fallback = 0
    int s = 0
    while s < threads
        string out = p + "o" + s + "_"
        if s > 0 && StorageUtil.GetIntValue(None, p + "done" + s) != 1
            out = p + "m" + s + "_"
            ScanSlice(members, akCity, pick, ci, wk, ak, carried, mode, s, threads, out, tScan0)
            fallback += 1
        endif
        int[] li = StorageUtil.IntListToArray(None, out + "i")
        int[] ln = StorageUtil.IntListToArray(None, out + "n")
        int[] ls = StorageUtil.IntListToArray(None, out + "s")
        string[] lt = StorageUtil.StringListToArray(None, out + "t")
        int q2 = 0
        while q2 < li.Length && cnt < 128
            idx[cnt] = li[q2]
            info[cnt] = ln[q2]
            space[cnt] = ls[q2]
            text[cnt] = lt[q2]
            cnt += 1
            q2 += 1
        endWhile
        s += 1
    endWhile
    StorageUtil.SetIntValue(None, K("scancur"), 0)
    StorageUtil.ClearAllPrefix(GetScanRoot())

    ; discovery order = member order
    int x = 1
    while x < cnt
        int ki = idx[x]
        int kn = info[x]
        int ks = space[x]
        string kt = text[x]
        int y = x - 1
        while y >= 0 && idx[y] > ki
            idx[y + 1] = idx[y]
            info[y + 1] = info[y]
            space[y + 1] = space[y]
            text[y + 1] = text[y]
            y -= 1
        endWhile
        idx[y + 1] = ki
        info[y + 1] = kn
        space[y + 1] = ks
        text[y + 1] = kt
        x += 1
    endWhile

    ; Vendor choice (D066, D071): open now, then the most of the three trades it allows (sell,
    ; consumables, gear: one point each), then the bigger chest gold; ties keep the discovery order.
    int bestIdx = -1
    int bestScore = -1
    int bestGold = -1
    int bestSpace = -1
    int open = 0
    int scored = 0
    int k = 0
    while k < cnt
        int status = info[k] % 4
        int score = (info[k] / 4) % 4
        int cg = info[k] / 16
        if status >= 1
            open += 1
        endif
        if status == 2
            scored += 1
            if score > 0 && (score > bestScore || (score == bestScore && cg > bestGold))
                bestIdx = idx[k]
                bestScore = score
                bestGold = cg
                bestSpace = space[k]
            endif
        endif
        Log(text[k])
        k += 1
    endWhile
    Actor best = None
    if bestIdx >= 0
        best = members[bestIdx] as Actor
    endif
    float elapsed = Utility.GetCurrentRealTime() - afT0
    Log("scan vendors=" + cnt + " open=" + open + " scored=" + scored + " elapsed=" + elapsed + " hour=" + HourText() + " t_pick=" + tPick + " t_scan=" + (Utility.GetCurrentRealTime() - tScan0) + " threads=" + threads + " started=" + started + " fallback=" + fallback + " members=" + members.Length + " city=" + LocName(akCity) + " best=" + ActorName(best))

    ; outside the walls (D076): wait for the player to reach the vendors' space; no try spent
    if pws != None && cnt > 0
        int[] targets = PendingTargets(bestSpace, space, cnt, pws.GetFormID())
        if targets.Length > 0
            StartPending(akCity, targets, pws, " vendors=" + cnt + " best=" + ActorName(best) + " elapsed=" + elapsed + " wsname=" + pws.GetName())
            return
        endif
    endif

    ; A give-up now spends the try (D058). 5b E10 (D080): a vendor to go to spends none yet - the
    ; request waits near the vendors and spends it at the trigger (TickNear).
    if cnt == 0 || best == None
        if !TakeTry(pick, akCity)
            return
        endif
        if cnt == 0
            GiveUpBefore(pick, None, akCity, "no_vendor", "")
            return
        endif
        string why = "nothing_to_trade"
        if scored == 0
            why = "vendor_closed"
        elseif sellable > 0
            why = "no_gold"
        endif
        GiveUpBefore(pick, None, akCity, why, " vendors=" + cnt + " open=" + scored + " sellable=" + sellable)
        return
    endif
    ; Every vendor the choice accepts (open, with a chest, score > 0) is a candidate.
    Form[] cands = PapyrusUtil.FormArray(0)
    int c = 0
    while c < cnt
        if info[c] % 4 == 2 && (info[c] / 4) % 4 > 0
            Actor ca = members[idx[c]] as Actor
            if ca != None
                cands = PapyrusUtil.PushForm(cands, ca)
            endif
        endif
        c += 1
    endWhile
    StartNear(pick, akCity, cands, sellable, " best=" + ActorName(best) + " elapsed=" + elapsed)
EndFunction

Function Ask(Actor akFollower, Actor akVendor, ObjectReference akChest, Location akCity, string[] asPoles, int aiSellable) global
    Actor player = Game.GetPlayer()
    int trip = StorageUtil.AdjustIntValue(None, K("trip"), 1)
    StorageUtil.SetFormValue(None, K("follower"), akFollower)
    StorageUtil.SetFormValue(None, K("vendor"), akVendor)
    StorageUtil.SetFormValue(None, K("city"), akCity)
    StorageUtil.SetFormValue(None, K("chest"), akChest)
    StorageUtil.SetFormValue(None, K("lastchest"), akChest)
    StorageUtil.SetFormValue(None, K("anchorcell"), player.GetParentCell())
    StorageUtil.SetFloatValue(None, K("ax"), player.GetPositionX())
    StorageUtil.SetFloatValue(None, K("ay"), player.GetPositionY())
    StorageUtil.SetFloatValue(None, K("az"), player.GetPositionZ())
    StorageUtil.SetFloatValue(None, K("waited"), 0.0)
    StorageUtil.UnsetFloatValue(None, K("walkstart"))
    StorageUtil.SetIntValue(None, K("endclaim"), 0)
    SetTripState(StateWait())
    Form gold = RotM_Exit.GetGoldForm()
    Log("ask follower=" + RotM_Derive.GetStableIdentity(akFollower) + " name=" + ActorName(akFollower) + " vendor=" + ActorName(akVendor) + " vendorRef=" + Hex(akVendor) + " chest=" + Hex(akChest) + " chestgold=" + akChest.GetItemCount(gold) + " city=" + LocName(akCity) + " sellable=" + aiSellable + " buys" + RotM_Panel.LogBool(BuysConsumables(asPoles)) + " buysgear" + RotM_Panel.LogBool(BuysGear(akFollower, asPoles)) + " gearmode=" + GearMode(asPoles) +" earned=" + RotM_Wallet.GetGoldEarned(akFollower) + " received=" + RotM_Wallet.GetGoldReceived(akFollower) + " trip=" + trip + " wait=" + GetWaitSeconds() + " hour=" + HourText())
    Debug.Notification(ActorName(akFollower) + " asks to visit " + ActorName(akVendor) + ". Wait here a moment.")
    ScheduleTick()
EndFunction

; RotM_MealBoot.OnUpdate (the quest tick).
Function Tick() global
    int st = GetTripState()
    ; 5b E11 (D083): a trip already claimed by a closer (the load, the location event) is that
    ; closer's to finish; the tick neither starts its scene nor watches it.
    if (st == StateWait() || st == StateWalk() || st == StateTrade()) && IsTripEnding()
        return
    endif
    if st == StateWait()
        if !IsPlayerAtAnchor()
            GiveUp("player_left")
            return
        endif
        Actor f = GetTripFollower()
        if !IsFollowerEligible(f)
            GiveUp("follower_busy")
            return
        endif
        float waited = StorageUtil.GetFloatValue(None, K("waited")) + GetTickSeconds()
        StorageUtil.SetFloatValue(None, K("waited"), waited)
        if waited < GetWaitSeconds()
            ScheduleTick()
            return
        endif
        Actor v = GetTripVendor()
        if !RotM_Wallet.IsVendorOpenNow(v)
            GiveUp("vendor_closed")
            return
        endif
        string away = FollowerAwayDetail(f, v)
        if away != ""
            GiveUpDetail("follower_away", away)
            return
        endif
        StartScene(f, v, waited)
    elseif st == StateWalk()
        TickScene()
    elseif st == StatePending()
        TickPending()
    elseif st == StateNear()
        TickNear()
    endif
EndFunction

; ============================================================
; the trip by scene (5b E10, D081, D082)
; ============================================================

; 5b E11 (D084): the follower against the vendor of the ask, at the end of the wait. Away: indoors
; in another cell than the vendor's, outdoors in another space or farther than
; GetAwayDistanceExterior (NearDistance answers -1 for "not comparable"). Returns "" when the
; follower is still there, else the fields of the giveup line.
string Function FollowerAwayDetail(Actor akFollower, Actor akVendor) global
    if akFollower == None || akVendor == None
        return ""
    endif
    float d = NearDistance(akFollower, akVendor)
    bool away = d < 0.0
    if !away && akVendor.GetWorldSpace() != None && d > GetAwayDistanceExterior()
        away = true
    endif
    if !away
        return ""
    endif
    return " fcell=" + CellText(akFollower) + " vcell=" + CellText(akVendor) + " dist=" + akFollower.GetDistance(akVendor)
EndFunction

ReferenceAlias Function TripAlias(Quest akQuest, int aiId) global
    if akQuest == None
        return None
    endif
    return akQuest.GetAlias(aiId) as ReferenceAlias
EndFunction

; The guard, then the scene. Neither the follower nor the vendor may be in a scene already (of this
; mod or another); WaitingForPlayer is kept and set to 1 before the scene starts.
Function StartScene(Actor akFollower, Actor akVendor, float afWaited) global
    Scene busyF = akFollower.GetCurrentScene()
    Scene busyV = akVendor.GetCurrentScene()
    if busyF != None || busyV != None
        string who = "vendor"
        Scene busy = busyV
        if busyF != None
            who = "follower"
            busy = busyF
            if busyV != None
                who = "both"
            endif
        endif
        Log("scene refused reason=scene_busy who=" + who + " scene=" + Hex(busy) + " follower=" + RotM_Derive.GetStableIdentity(akFollower) + " vendor=" + ActorName(akVendor) + " trip=" + GetTrip() + " hour=" + HourText())
        GiveUp("scene_busy")
        return
    endif
    Quest q = GetTripQuest()
    Scene s = GetTripScene()
    if q == None || s == None
        Log("scene refused reason=no_records quest" + RotM_Panel.LogBool(q != None) + " scene" + RotM_Panel.LogBool(s != None) + " trip=" + GetTrip())
        GiveUp("scene_failed")
        return
    endif
    ; A quest left running or still stopping (a previous trip, a load) is stopped first.
    if q.IsRunning()
        q.Stop()
    endif
    int spins = 0
    while (q.IsRunning() || q.IsStopping()) && spins < 20
        Utility.Wait(0.1)
        spins += 1
    endWhile
    ; 5b E11 (D083): a closer that claimed the trip during that wait keeps it.
    if IsTripEnding()
        return
    endif
    StorageUtil.SetIntValue(None, K("sceneclaim"), 0)
    StorageUtil.SetIntValue(None, K("scene"), 1)
    StorageUtil.SetFormValue(None, K("wfp_actor"), akFollower)
    StorageUtil.SetFloatValue(None, K("wfp_old"), akFollower.GetActorValue("WaitingForPlayer"))
    StorageUtil.SetIntValue(None, K("wfp_saved"), 1)
    akFollower.SetActorValue("WaitingForPlayer", 1.0)
    float t0 = Utility.GetCurrentRealTime()
    SetTripState(StateWalk())
    StorageUtil.SetFloatValue(None, K("walkstart"), t0)
    StorageUtil.SetFloatValue(None, K("sbest"), akFollower.GetDistance(akVendor))
    StorageUtil.SetFloatValue(None, K("sbestat"), t0)
    bool started = q.Start()
    ReferenceAlias af = TripAlias(q, GetTripAliasFollower())
    ReferenceAlias av = TripAlias(q, GetTripAliasVendor())
    bool aliases = af != None && av != None
    if started && aliases
        af.ForceRefTo(akFollower)
        av.ForceRefTo(akVendor)
        s.Start()
        akFollower.EvaluatePackage()
    endif
    Log("scene start follower=" + RotM_Derive.GetStableIdentity(akFollower) + " name=" + ActorName(akFollower) + " vendor=" + ActorName(akVendor) + " vendorRef=" + Hex(akVendor) + " quest_started" + RotM_Panel.LogBool(started) + " aliases" + RotM_Panel.LogBool(aliases) + " playing" + RotM_Panel.LogBool(s.IsPlaying()) + " fscene=" + Hex(akFollower.GetCurrentScene()) + " package=" + Hex(akFollower.GetCurrentPackage()) + " wfp_old=" + StorageUtil.GetFloatValue(None, K("wfp_old")) + " wfp=" + akFollower.GetActorValue("WaitingForPlayer") + " dist=" + akFollower.GetDistance(akVendor) + " waited=" + afWaited + " deadline=" + GetSceneDeadlineSeconds() + " fcell=" + CellText(akFollower) + " vcell=" + CellText(akVendor) + " pcell=" + CellText(Game.GetPlayer()) + " d_player=" + PlayerDistText(akFollower) + " trip=" + GetTrip() + " hour=" + HourText())
    if !started || !aliases
        GiveUp("scene_failed")
        return
    endif
    ScheduleSceneTick()
EndFunction

; The watch of a running scene (Tick, state Walk).
Function TickScene() global
    Actor f = GetTripFollower()
    Actor v = GetTripVendor()
    if f == None || f.IsDead() || !RotM_Follower.IsFollower(f)
        GiveUp("follower_absent")
        return
    endif
    if !IsPlayerInTripCity()
        GiveUp("player_left")
        return
    endif
    if f.IsInCombat() || Game.GetPlayer().IsInCombat()
        GiveUp("combat")
        return
    endif
    if v == None || v.IsDead() || v.IsDisabled()
        GiveUp("no_vendor")
        return
    endif
    Scene s = GetTripScene()
    float now = Utility.GetCurrentRealTime()
    float el = now - StorageUtil.GetFloatValue(None, K("walkstart"))
    float d = f.GetDistance(v)
    bool sameCell = f.GetParentCell() == v.GetParentCell()
    if s != None && s.IsActionComplete(GetTripActionWalk())
        Arrive(f, v, el, "action")
        return
    endif
    if sameCell && d <= GetSceneArriveDistance()
        Arrive(f, v, el, "distance")
        return
    endif
    bool playing = s != None && s.IsPlaying()
    if !playing && el >= GetSceneStartGraceSeconds()
        if RotM_Wallet.IsNearby(f, v)
            Arrive(f, v, el, "stopped")
        else
            GiveUp("scene_failed")
        endif
        return
    endif
    if el >= GetSceneDeadlineSeconds()
        if RotM_Wallet.IsNearby(f, v)
            Arrive(f, v, el, "deadline")
        else
            GiveUp("timeout")
        endif
        return
    endif
    ; Progress: a new cell, or GetSceneStallStep closer than the best so far, restarts the stall clock.
    float best = StorageUtil.GetFloatValue(None, K("sbest"))
    if !sameCell || d < best - GetSceneStallStep()
        StorageUtil.SetFloatValue(None, K("sbest"), d)
        StorageUtil.SetFloatValue(None, K("sbestat"), now)
    elseif now - StorageUtil.GetFloatValue(None, K("sbestat")) >= GetSceneStallSeconds()
        if RotM_Wallet.IsNearby(f, v)
            Arrive(f, v, el, "stall")
        else
            GiveUp("too_far")
        endif
        return
    endif
    ScheduleSceneTick()
EndFunction

; Ends the trip's scene, once: scene and quest stopped, WaitingForPlayer given back, the follower's
; package evaluated again. Called by every exit of a trip that started the scene, and on load (the
; quest and the saved value survive a save; the tick does not).
Function SceneEnd(string asReason) global
    Quest q = GetTripQuest()
    Scene s = GetTripScene()
    bool running = q != None && q.IsRunning()
    bool started = StorageUtil.GetIntValue(None, K("scene"), 0) == 1
    bool saved = StorageUtil.GetIntValue(None, K("wfp_saved"), 0) == 1
    if !started && !running && !saved
        return
    endif
    if started && StorageUtil.AdjustIntValue(None, K("sceneclaim"), 1) != 1
        return
    endif
    StorageUtil.SetIntValue(None, K("scene"), 0)
    Actor f = StorageUtil.GetFormValue(None, K("wfp_actor")) as Actor
    if f == None
        f = GetTripFollower()
    endif
    Actor v = GetTripVendor()
    bool playing = s != None && s.IsPlaying()
    if playing
        s.Stop()
    endif
    if running
        q.Stop()
    endif
    string wfp = "none"
    if saved && f != None
        float was = f.GetActorValue("WaitingForPlayer")
        f.SetActorValue("WaitingForPlayer", StorageUtil.GetFloatValue(None, K("wfp_old"), 0.0))
        wfp = "" + was + "->" + f.GetActorValue("WaitingForPlayer")
    endif
    StorageUtil.UnsetIntValue(None, K("wfp_saved"))
    StorageUtil.UnsetFloatValue(None, K("wfp_old"))
    StorageUtil.UnsetFormValue(None, K("wfp_actor"))
    string pkg = "None"
    string dist = "none"
    if f != None
        f.EvaluatePackage()
        pkg = Hex(f.GetCurrentPackage())
        if v != None
            dist = "" + f.GetDistance(v)
        endif
    endif
    float ws = StorageUtil.GetFloatValue(None, K("walkstart"), 0.0)
    string el = "none"
    if ws > 0.0
        el = "" + (Utility.GetCurrentRealTime() - ws)
    endif
    bool runningNow = q != None && q.IsRunning()
    bool stoppingNow = q != None && q.IsStopping()
    Log("scene end reason=" + asReason + " follower=" + RotM_Derive.GetStableIdentity(f) + " name=" + ActorName(f) + " vendor=" + ActorName(v) + " was_playing" + RotM_Panel.LogBool(playing) + " was_running" + RotM_Panel.LogBool(running) + " quest_running" + RotM_Panel.LogBool(runningNow) + " quest_stopping" + RotM_Panel.LogBool(stoppingNow) + " wfp=" + wfp + " package=" + pkg + " dist=" + dist + " elapsed=" + el + " trip=" + GetTrip() + " hour=" + HourText())
    SendSceneAfter(f)
EndFunction

; 5b E11 (D085): one "scene after" per trip, GetAfterSeconds after its scene end, on its own thread
; (a mod event to the host quest) so no closer waits for it.
Function SendSceneAfter(Actor akFollower) global
    int trip = GetTrip()
    if akFollower == None || StorageUtil.GetIntValue(None, K("aftersent"), 0) == trip
        return
    endif
    StorageUtil.SetIntValue(None, K("aftersent"), trip)
    StorageUtil.SetFormValue(None, K("after_" + trip), akFollower)
    Quest h = GetHost()
    if h != None
        h.SendModEvent(GetAfterEvent(), "" + trip, 0.0)
    endif
EndFunction

; RotM_MealBoot.OnShopAfter. Writes what there is, loaded or not: an unloaded follower reads
; package None and a distance of FLT_MAX.
Function SceneAfter(int aiTrip) global
    Utility.Wait(GetAfterSeconds())
    Actor f = StorageUtil.GetFormValue(None, K("after_" + aiTrip)) as Actor
    StorageUtil.UnsetFormValue(None, K("after_" + aiTrip))
    string pkg = "None"
    string wfp = "none"
    if f != None
        pkg = Hex(f.GetCurrentPackage())
        wfp = "" + f.GetActorValue("WaitingForPlayer")
    endif
    Log("scene after follower=" + RotM_Derive.GetStableIdentity(f) + " package=" + pkg + " d_player=" + PlayerDistText(f) + " fcell=" + CellText(f) + " wfp=" + wfp + " trip=" + aiTrip + " hour=" + HourText())
EndFunction

; 5b E11 (D083): the arrival claims the trip's end first; every exit below closes the claimed trip.
Function Arrive(Actor akFollower, Actor akVendor, float afElapsed, string asBy) global
    if !ClaimTripEnd()
        return
    endif
    SetTripState(StateTrade())
    bool sameCell = akFollower.GetParentCell() == akVendor.GetParentCell()
    Scene s = GetTripScene()
    bool playing = s != None && s.IsPlaying()
    Log("scene arrived follower=" + RotM_Derive.GetStableIdentity(akFollower) + " name=" + ActorName(akFollower) + " vendor=" + ActorName(akVendor) + " by=" + asBy + " elapsed=" + afElapsed + " samecell" + RotM_Panel.LogBool(sameCell) + " dist=" + akFollower.GetDistance(akVendor) + " playing" + RotM_Panel.LogBool(playing) + " package=" + Hex(akFollower.GetCurrentPackage()) + " fcell=" + CellText(akFollower) + " d_player=" + PlayerDistText(akFollower) + " trip=" + GetTrip() + " hour=" + HourText())
    string reason = RotM_Wallet.GetTradeRefusalReason(akFollower, akVendor)
    ; D209: a follower that got the exclusion token on the way trades nothing; the trip closes.
    if reason == "" && RotM_Derive.HasNoPersonality(akFollower)
        reason = "excluded"
    endif
    if reason != ""
        CloseTrip(reason, "")
        return
    endif
    ObjectReference chest = RotM_Wallet.GetVendorChest(akVendor)
    if chest == None
        CloseTrip("vendor_closed", "")
        return
    endif
    string[] poles = RotM_Panel.GetPolesForActor(akFollower)
    int sold = DoSales(akFollower, akVendor, chest, poles, false)
    int bought = DoPurchases(akFollower, akVendor, chest, poles, false)
    if sold == 0 && bought == 0
        CloseTrip("nothing_to_trade", "")
        return
    endif
    Form gold = RotM_Exit.GetGoldForm()
    Log("trade done follower=" + RotM_Derive.GetStableIdentity(akFollower) + " vendor=" + ActorName(akVendor) + " sold=" + sold + " bought=" + bought + " chestgold=" + chest.GetItemCount(gold) + " earned=" + RotM_Wallet.GetGoldEarned(akFollower) + " received=" + RotM_Wallet.GetGoldReceived(akFollower) + " trip=" + GetTrip() + " hour=" + HourText())
    SceneEnd("done")
    ClearTrip()
EndFunction

; RotM_Needs.Rearm (OnInit and OnPlayerLoadGame of the player alias). The player keeps the
; ability whose effect carries the shop trigger, survival mod or not (D063). A trip cut by a load
; is closed here (its tick dies with the old session); 5b E10 (D082): a scene cut by the load is
; ended first - the quest and the saved WaitingForPlayer survive the save.
; 5b E11 (D083): the single update of the scene's tick IS saved with the game, so the tick runs again
; after the load, beside this function (fase5br3 c-load: "giveup reason=scene_failed" 0.03 s after
; "scene end reason=Load", then "giveup reason=load", same trip). The load now claims the trip
; (ClaimTripEnd) BEFORE ending the scene; a tick that runs later finds the claim and does nothing,
; and a tick that claimed first closes the trip itself - one giveup per trip either way.
bool Function Arm(Quest akHost, string asEvent) global
    if akHost != None
        akHost.UnregisterForModEvent(GetWalkEvent())
        akHost.RegisterForModEvent(GetScanEvent(), "OnShopScan")
        akHost.RegisterForModEvent(GetAfterEvent(), "OnShopAfter")
    endif
    int st = GetTripState()
    bool claimed = false
    if st == StateWait() || st == StateWalk() || st == StateTrade()
        claimed = ClaimTripEnd()
    endif
    SceneEnd("load")
    if st == StatePending()
        PendingDrop("load")
    elseif st == StateNear()
        NearDrop("load")
    elseif claimed
        Log("giveup reason=load follower=" + RotM_Derive.GetStableIdentity(GetTripFollower()) + " trip=" + GetTrip() + " state=" + st + " event=" + asEvent)
        ClearTrip()
    endif
    ; 5b E7: a scan cut by the load leaves its keys; none of its threads survives it.
    StorageUtil.UnsetFloatValue(None, K("busy"))
    StorageUtil.SetIntValue(None, K("scancur"), 0)
    StorageUtil.ClearAllPrefix(GetScanRoot())
    Actor player = Game.GetPlayer()
    Spell ability = RotM_Needs.GetMealAbility()
    bool has = false
    if player != None && ability != None
        has = player.HasSpell(ability)
        if !has
            has = player.AddSpell(ability, false)
        endif
    endif
    Debug.Trace("RotM_Shop: shop armed ability" + RotM_Panel.LogBool(has) + " host" + RotM_Panel.LogBool(akHost != None) + " event=" + asEvent)
    return has
EndFunction
