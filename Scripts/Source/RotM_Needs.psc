Scriptname RotM_Needs Hidden
; Rulers of the Mind - Phase 8 - needs (D-13) - OPTIONAL and DETECTED module.
; Hunger, thirst and sleep of the follower. Without a survival mod the module stays INERT
; (enabled=false) and no needs logic runs: no persistence, no event, no
; approval shift, no panel section.
;
; WHAT THIS SCRIPT DELIBERATELY DOES NOT DO
; - It does NOT read the SunHelm/Frostfall values: the model is OUR OWN (D-13/Rev26). The presence
;   of the survival mod only TURNS the module ON, by plugin name.
; - It is NOT a separate meter: an unmet need is one of the INPUTS of approval
;   (D-11). See RotM_Needs.GetApprovalShift and RotM_Approval.ShouldActAutonomously.
; - It does NOT use polling (G4): no RegisterForUpdate/RegisterForSingleUpdate/
;   RegisterForUpdateGameTime. Time is read by Utility.GetCurrentGameTime() at the
;   moment of the EVENT (lazy advance), never by tick.
;
; DETECTION (E1)
; By plugin name, using only APIs that do NOT write Error: to the log (D019):
; RotM_Derive.IsPluginPresent -> GetModByName / GetLightModByName / IsPluginInstalled.
; Never GetFormFromFile before knowing the file exists.
; Candidates measured in the test profile:
;   SunHelmSurvival.esp   enabled in the test profiles (main and second)
;   Frostfall.esp         enabled ONLY in the "Default" profile of this DEV instance
;                         (Campfire.esm along with it); the test profile does NOT load it
;   iNeed.esp / LastSeed.esp: the plugins of these mods are NOT in this DEV instance - what exists
;                         are the StrengthMatters_iNeed/LastSeed patches, from another
;                         project, which do NOT count as survival present
; The .psc mirrors the needs data config (D010) and a Python mirror verifier checks it.
;
; MODEL (E2) - there is no engine event for "the follower ate", so what exists is measured
; 1. Hunger/thirst/sleep rise with GAME time. The advance is LAZY: each read or
;    event computes (now - lastRead) * 24 hours and adds `ratesPerHour`.
; 2. Drop by engine EVENT, never by tick:
;      sleep   -> Event OnSleepStart/OnSleepStop (Form.psc l. 102/106), registered
;                 through Form.RegisterForSleep (l. 44) on the QUEST FORM that carries
;                 RotM_MealBoot (D041). The installed .psc contract says the receiver is
;                 the REGISTERED form (l. 43), and `Quest` inherits `Form`
;                 (Quest.psc l. 1): the script attached to the quest registers `Self` and receives
;                 both events. `Alias.psc` does not inherit Form, and registering on the
;                 player's form reached none of our scripts. The OnSit/OnGetUp fallback
;                 died with D041: `Quest.psc` does not declare those events. Delivery in game
;                 is checked by a test round; here only the contract is read.
;      eating  -> Event OnMagicEffectApply of the PLAYER (D040). It is NO LONGER the event of
;                 alias 0: a retest MEASURED the alias EMPTY
;                 (`quest_running=true` + `alias_ref=None`), and a reference event is
;                 only dispatched BY the reference. The path now is the
;                 ActiveMagicEffect (ActiveMagicEffect.psc l. 141 "events are
;                 received from the actor this effect is attached to", l. 209-210
;                 OnMagicEffectApply, l. 105 OnEffectStart): MGEF 0x000802
;                 RotM_MealEffect is the only effect of SPEL 0x000803 RotM_MealAbility,
;                 which is given to the player by AddSpell (RotM_Needs.Rearm).
;                 The effect says what was ingested. The TRIGGER is the player (group meal,
;                 D027) - there is no per-follower event without a script on the follower's
;                 alias. WHO eats is decided by each follower's hunger gate (D039): next to
;                 the player, but only if hungry; without hunger they do not eat.
;                 See the D040 section further below.
;      drinking-> the same event; the drink marker is measured in Skyrim.esm (and, since D164,
;                 the water of SunHelm, resolved per load - see GetSurvivalDrinkCount):
;                 FoodDamageStaminaRate 0x0010C645 appears in 17 ALCH and in ALL of them it is
;                 an alcoholic drink (Ale, FoodMead, FoodWine*, MQ101JuniperMead, ...).
;                 Food = Food* family (FoodRestoreHealth 0x000F33CB,
;                 FoodRestoreHealthDuration 0x001058A2, FoodRestoreStaminaDuration
;                 0x001058A3, FoodFortifyStamina 0x001058A4) - potions use AlchRestore*,
;                 so a potion does NOT count as a meal.
; 3. Persistence: four floats per follower in StorageUtil (ObjKey None, save value), keys RotM_needs_*, next to approval
;    (`RulersOfTheMind`): needs_hunger_<sid>, needs_thirst_<sid>, needs_sleep_<sid>,
;    needs_last_<sid>. Not a per-item record (G4 of D-19): it is the follower's meter.
;
; APPROVAL (E3, D-11)
; GetApprovalShift returns 0 / -5 / -12 / -25 according to the worst lack (complains / sad /
; nervous) and RotM_Approval applies it over the approval as READ, without persisting again: a read
; with an input, not a second meter.
;
; PANEL (E4, D008/D-26)
; BuildNeedsSectionJson returns the "needs" section that BuildPanelJsonE4 accumulates. No
; field that Follower Stats already shows.

; ============================================================
; DATA (mirror of the needs data config v1 - D010)
; ============================================================

int Function GetNeedsVersion() global
    return 2
EndFunction

string Function GetKeyHunger() global
    return "RotM_needs_hunger_"
EndFunction

string Function GetKeyThirst() global
    return "RotM_needs_thirst_"
EndFunction

string Function GetKeySleep() global
    return "RotM_needs_sleep_"
EndFunction

string Function GetKeyLast() global
    return "RotM_needs_last_"
EndFunction

string Function GetKeySleepStart() global
    return "RotM_needs_sleepstart"
EndFunction

int Function GetSurvivalCount() global
    return 4
EndFunction

string Function GetSurvivalTagAt(int aiIndex) global
    if aiIndex == 0
        return "sunhelm"
    elseif aiIndex == 1
        return "frostfall"
    elseif aiIndex == 2
        return "ineed"
    elseif aiIndex == 3
        return "lastseed"
    endif
    return ""
EndFunction

string Function GetSurvivalPluginAt(int aiIndex) global
    if aiIndex == 0
        return "SunHelmSurvival.esp"
    elseif aiIndex == 1
        return "Frostfall.esp"
    elseif aiIndex == 2
        return "iNeed.esp"
    elseif aiIndex == 3
        return "LastSeed.esp"
    endif
    return ""
EndFunction

; Phase 13 E3 (D172): does this survival mod have hunger and thirst of its own? Frostfall does not
; (its scripts track exposure and wetness only); the others do. With no such mod present, only
; sleep counts (sleep-only), as with Longwinter alone (D170).
bool Function GetSurvivalFeedsAt(int aiIndex) global
    if aiIndex == 1
        return false
    endif
    return aiIndex >= 0 && aiIndex < GetSurvivalCount()
EndFunction

; True when a survival mod with hunger and thirst is present (the list, or the Bethesda mode on).
bool Function HasFeedingSurvival() global
    int i = 0
    int n = GetSurvivalCount()
    while i < n
        if GetSurvivalFeedsAt(i)
            if RotM_Derive.IsPluginPresent(GetSurvivalPluginAt(i))
                return true
            endif
        endif
        i += 1
    endWhile
    return IsBethesdaSurvivalOn()
EndFunction

; Phase 13 E3 (D170): Longwinter is a cold survival mod with no hunger or thirst of its own. It is
; checked LAST, after the list above and the Bethesda mode, so its tag wins only when it is the one
; survival mod; then only sleep counts (sleep-only). The DLL name is the one the plugin DECLARES to
; SKSE (read from the DLL's version data, D029), and it guards the cold read (RotM_Cold).
string Function GetLongwinterTag() global
    ; Same spelling as the DLL and script name: the Papyrus string cache keeps one spelling per
    ; word whatever the case, so the tag may print in either case; equality is case-blind and
    ; the SKSE plugin lookup compares with _stricmp, so neither depends on it (D171).
    return "Longwinter"
EndFunction

string Function GetLongwinterPlugin() global
    return "Longwinter_Core.esp"
EndFunction

string Function GetLongwinterDllName() global
    return "Longwinter"
EndFunction

string Function GetKeySleepOnly() global
    return "RotM_needs_sleeponly"
EndFunction

string Function GetKeyColdOn() global
    return "RotM_needs_coldon"
EndFunction

float Function GetMaxValue() global
    return 100.0
EndFunction

float Function GetHungerPerHour() global
    return 1.6
EndFunction

float Function GetThirstPerHour() global
    return 2.2
EndFunction

float Function GetSleepPerHour() global
    return 1.2
EndFunction

float Function GetLevel1() global
    return 40.0
EndFunction

float Function GetLevel2() global
    return 65.0
EndFunction

float Function GetLevel3() global
    return 85.0
EndFunction

float Function GetMealHunger() global
    return 30.0
EndFunction

float Function GetDrinkThirst() global
    return 40.0
EndFunction

float Function GetSleepRecoverPerHour() global
    return 12.0
EndFunction

; Per-need gate (D039, D169): the follower receives the meal when hunger has reached the
; first level, and the drink when thirst has, so the gate opens exactly where the panel shows
; Hungry/Thirsty. The gate goes through GetLevelForValue, the same function as the label;
; these two getters only document the number (both equal GetLevel1).
float Function GetMealHungerGate() global
    return 40.0
EndFunction

float Function GetDrinkThirstGate() global
    return 40.0
EndFunction

int Function GetShiftLevel1() global
    return -5
EndFunction

int Function GetShiftLevel2() global
    return -12
EndFunction

int Function GetShiftLevel3() global
    return -25
EndFunction

string Function GetReasonLevel1() global
    return "reclama"
EndFunction

string Function GetReasonLevel2() global
    return "triste"
EndFunction

string Function GetReasonLevel3() global
    return "nervoso"
EndFunction

int Function GetFoodEffectCount() global
    return 4
EndFunction

int Function GetFoodEffectIdAt(int aiIndex) global
    if aiIndex == 0
        return 0x000F33CB ; FoodRestoreHealth
    elseif aiIndex == 1
        return 0x001058A2 ; FoodRestoreHealthDuration
    elseif aiIndex == 2
        return 0x001058A3 ; FoodRestoreStaminaDuration
    elseif aiIndex == 3
        return 0x001058A4 ; FoodFortifyStamina
    endif
    return 0
EndFunction

int Function GetDrinkEffectCount() global
    return 1
EndFunction

int Function GetDrinkEffectIdAt(int aiIndex) global
    if aiIndex == 0
        return 0x0010C645 ; FoodDamageStaminaRate (alcohol)
    endif
    return 0
EndFunction

; Phase 13 E2 c2 (D164): the drink of a survival mod. Its effect lives in an .esp, whose runtime
; FormID depends on the load order, so it is resolved ONCE per load (ResolveSurvivalDrinks, from
; Rearm) and cached in StorageUtil; the hot path (IsDrinkEffect) only compares integers.
; Measured with houseCARL on the DEV instance (2026-12-16):
;   SunHelmSurvival.esp MGEF 0x093F9C _SHWaterBottleEffect is the only effect of the six ALCH
;   bottles of water and the waterskin (_SHWaterBottleMead/Wine, _SHSujammaWaterBottle,
;   _SHWaterskin_1/2/3). Salt water (_SHSaltWaterEffect) is NOT a drink: SunHelm raises thirst
;   with it. Drinking straight from a stream or fountain (_SunHelmMain.DrinkAndFill) lowers
;   SunHelm thirst by script and applies no effect, so this event never sees it.
; Bethesda Survival Mode has no thirst; iNeed and Last Seed were not on this machine to measure.
int Function GetSurvivalDrinkCount() global
    return 1
EndFunction

string Function GetSurvivalDrinkPluginAt(int aiIndex) global
    if aiIndex == 0
        return "SunHelmSurvival.esp"
    endif
    return ""
EndFunction

int Function GetSurvivalDrinkLocalIdAt(int aiIndex) global
    if aiIndex == 0
        return 0x00093F9C ; _SHWaterBottleEffect (bottles of water, waterskin)
    endif
    return 0
EndFunction

string Function GetKeySurvivalDrinkFid() global
    return "RotM_needs_drinkfid_"
EndFunction

; Once per load: the runtime FormID of each survival drink effect, or 0 when its plugin is absent.
; GetFormFromFile only after the plugin is known to be present (D019).
Function ResolveSurvivalDrinks() global
    int i = 0
    int n = GetSurvivalDrinkCount()
    while i < n
        string pluginName = GetSurvivalDrinkPluginAt(i)
        int fid = 0
        if pluginName != "" && RotM_Derive.IsPluginPresent(pluginName)
            Form f = Game.GetFormFromFile(GetSurvivalDrinkLocalIdAt(i), pluginName)
            if f != None
                fid = f.GetFormID()
            endif
            Debug.Trace("RotM_Needs: drinkfx plugin=" + pluginName + " resolved" + RotM_Panel.LogBool(fid != 0))
        endif
        StorageUtil.SetIntValue(None, GetKeySurvivalDrinkFid() + i, fid)
        i += 1
    endWhile
EndFunction

; ============================================================
; E1 - deteccao do survival (o portao do modulo)
; E1 - survival detection (the module gate)

; First candidate present, in the data order; "" when none.
string Function GetSurvivalTag() global
    int i = 0
    int n = GetSurvivalCount()
    while i < n
        string pluginName = GetSurvivalPluginAt(i)
        if pluginName != ""
            if RotM_Derive.IsPluginPresent(pluginName)
                return GetSurvivalTagAt(i)
            endif
        endif
        i += 1
    endWhile
    if IsBethesdaSurvivalOn()
        return "bethesda"
    endif
    if RotM_Derive.IsPluginPresent(GetLongwinterPlugin())
        return GetLongwinterTag()
    endif
    return ""
EndFunction

; Phase 13 E3 (D170/D171): cold-path flags, written by RefreshSurvivalFlags at Rearm and at
; ApplyNeedsOption, read on every hot path. Sleep-only: a survival mod is there, and none of them
; has hunger and thirst (Longwinter or Frostfall alone, D170/D172).
; Cold on: the Longwinter plugin AND its DLL are there (only then RotM_Cold is ever called).
bool Function IsSleepOnly() global
    return StorageUtil.GetIntValue(None, GetKeySleepOnly(), 0) == 1
EndFunction

bool Function IsColdOn() global
    return StorageUtil.GetIntValue(None, GetKeyColdOn(), 0) == 1
EndFunction

Function RefreshSurvivalFlags(string asTag) global
    if asTag != "" && !HasFeedingSurvival()
        StorageUtil.SetIntValue(None, GetKeySleepOnly(), 1)
    else
        StorageUtil.SetIntValue(None, GetKeySleepOnly(), 0)
    endif
    int dll = -1
    bool cold = false
    if RotM_Derive.IsPluginPresent(GetLongwinterPlugin())
        dll = SKSE.GetPluginVersion(GetLongwinterDllName())
        cold = dll > 0
    endif
    if cold
        StorageUtil.SetIntValue(None, GetKeyColdOn(), 1)
    else
        StorageUtil.SetIntValue(None, GetKeyColdOn(), 0)
    endif
    Debug.Trace("RotM_Needs: longwinter dll=" + dll + " sleeponly" + RotM_Panel.LogBool(IsSleepOnly()) + " cold" + RotM_Panel.LogBool(cold))
EndFunction

; Bethesda Survival Mode (Creation Club ccqdrsse001-survivalmode.esl). The plugin always loads, so
; its presence says nothing: the signal is the GlobalShort Survival_ModeEnabled (local id 0x000826,
; value 0 = off, read with houseCARL in the plugin record). Plugin presence is checked BEFORE
; Game.GetFormFromFile (D019).
string Function GetBethesdaSurvivalPlugin() global
    return "ccqdrsse001-survivalmode.esl"
EndFunction

int Function GetBethesdaSurvivalGlobalId() global
    return 0x000826
EndFunction

bool Function IsBethesdaSurvivalOn() global
    string pluginName = GetBethesdaSurvivalPlugin()
    if !RotM_Derive.IsPluginPresent(pluginName)
        return false
    endif
    GlobalVariable g = Game.GetFormFromFile(GetBethesdaSurvivalGlobalId(), pluginName) as GlobalVariable
    if g == None
        return false
    endif
    return g.GetValue() > 0.0
EndFunction

bool Function IsEnabled() global
    ; Phase 12 E2 (D128): a survival mod AND the player's option (default on).
    return GetSurvivalTag() != "" && RotM_Config.IsNeedsOn()
EndFunction

; Cold path value stored by Rearm (OnInit / OnPlayerLoadGame): the hot path (an effect applied
; to the player) reads this instead of running the plugin detection on every event. It goes
; stale if the mode is switched on or off without a load; the next load refreshes it.
string Function GetKeySurvivalOn() global
    return "RotM_survival_on"
EndFunction

bool Function IsEnabledCached() global
    return StorageUtil.GetIntValue(None, GetKeySurvivalOn(), 0) == 1 && RotM_Config.IsNeedsOn()
EndFunction

string Function GetSurvivalTagOrNone() global
    string tag = GetSurvivalTag()
    if tag == ""
        return "none"
    endif
    return tag
EndFunction

; Observable E1 line. One per session is enough (the check reads the last one of the round).
; The boolean token comes from RotM_Panel.LogBool (D031): literal fragment "=true"/"=false";
; never string s = "true" - Papyrus does not preserve string case.
Function TraceSurvival() global
    string tag = GetSurvivalTagOrNone()
    Debug.Trace("RotM_Needs: survival " + tag + " enabled" + RotM_Panel.LogBool(tag != "none"))
EndFunction

; ============================================================
; model - read/write and lazy advance (no polling)
; ============================================================

float Function ClampNeed(float afValue) global
    if afValue < 0.0
        return 0.0
    endif
    if afValue > GetMaxValue()
        return GetMaxValue()
    endif
    return afValue
EndFunction

; integer for log/JSON (the stored value is a float)
int Function RoundNeed(float afValue) global
    return (afValue + 0.5) as int
EndFunction

float Function GetHungerByStableId(string asStableId) global
    if asStableId == ""
        return 0.0
    endif
    return ClampNeed(StorageUtil.GetFloatValue(None, GetKeyHunger() + asStableId, 0.0))
EndFunction

float Function GetThirstByStableId(string asStableId) global
    if asStableId == ""
        return 0.0
    endif
    return ClampNeed(StorageUtil.GetFloatValue(None, GetKeyThirst() + asStableId, 0.0))
EndFunction

float Function GetSleepByStableId(string asStableId) global
    if asStableId == ""
        return 0.0
    endif
    return ClampNeed(StorageUtil.GetFloatValue(None, GetKeySleep() + asStableId, 0.0))
EndFunction

float Function GetLastByStableId(string asStableId) global
    if asStableId == ""
        return -1.0
    endif
    return StorageUtil.GetFloatValue(None, GetKeyLast() + asStableId, -1.0)
EndFunction

Function SetHungerByStableId(string asStableId, float afValue) global
    if asStableId == ""
        return
    endif
    StorageUtil.SetFloatValue(None, GetKeyHunger() + asStableId, ClampNeed(afValue))
EndFunction

Function SetThirstByStableId(string asStableId, float afValue) global
    if asStableId == ""
        return
    endif
    StorageUtil.SetFloatValue(None, GetKeyThirst() + asStableId, ClampNeed(afValue))
EndFunction

Function SetSleepByStableId(string asStableId, float afValue) global
    if asStableId == ""
        return
    endif
    StorageUtil.SetFloatValue(None, GetKeySleep() + asStableId, ClampNeed(afValue))
EndFunction

Function SetLastByStableId(string asStableId, float afDays) global
    if asStableId == ""
        return
    endif
    StorageUtil.SetFloatValue(None, GetKeyLast() + asStableId, afDays)
EndFunction

; Sum by AdjustFloatValue, then clamp to the need range (rewritten only when it left it).
Function AdjustNeed(string asKey, float afDelta) global
    float raw = StorageUtil.AdjustFloatValue(None, asKey, afDelta)
    float clamped = ClampNeed(raw)
    if clamped != raw
        StorageUtil.SetFloatValue(None, asKey, clamped)
    endif
EndFunction

; Lazy advance: GAME hours since the last read become lack. The first
; read of a follower only sets the clock (born fed, with no lack).
Function AdvanceByStableId(string asStableId, float afNowDays) global
    if asStableId == ""
        return
    endif
    string kLast = GetKeyLast() + asStableId
    if !StorageUtil.HasFloatValue(None, kLast)
        StorageUtil.SetFloatValue(None, kLast, afNowDays)
        if !StorageUtil.HasFloatValue(None, GetKeyHunger() + asStableId)
            StorageUtil.SetFloatValue(None, GetKeyHunger() + asStableId, 0.0)
            StorageUtil.SetFloatValue(None, GetKeyThirst() + asStableId, 0.0)
            StorageUtil.SetFloatValue(None, GetKeySleep() + asStableId, 0.0)
        endif
        return
    endif
    float last = StorageUtil.GetFloatValue(None, kLast, afNowDays)
    StorageUtil.SetFloatValue(None, kLast, afNowDays)
    float hours = (afNowDays - last) * 24.0
    if hours <= 0.0
        return
    endif
    if IsSleepOnly()
        ; D170/D172: with no survival mod that feeds, hunger and thirst stay 0 (a value left by
        ; an earlier survival mod is cleared here, at the next read).
        StorageUtil.SetFloatValue(None, GetKeyHunger() + asStableId, 0.0)
        StorageUtil.SetFloatValue(None, GetKeyThirst() + asStableId, 0.0)
    else
        AdjustNeed(GetKeyHunger() + asStableId, hours * GetHungerPerHour())
        AdjustNeed(GetKeyThirst() + asStableId, hours * GetThirstPerHour())
    endif
    AdjustNeed(GetKeySleep() + asStableId, hours * GetSleepPerHour())
EndFunction

Function AdvanceActor(Actor akActor) global
    if akActor == None
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return
    endif
    AdvanceByStableId(sid, Utility.GetCurrentGameTime())
EndFunction

; ---- group roster (C1, E3): time outside the group does not count ----
; Only followers inside the group age. Every pass over the current followers syncs a roster of
; stable ids kept in the save: one that left the roster is dropped (its clock is not touched, so
; nothing accrues while it is away); one that joins gets its clock reset to now, so it returns
; with the need it had when it left. Same shape as the Sunhelm follower-needs add-on, which adds
; the follower on join and removes it on dismiss (Nexus mod 167280; the mechanism is stated
; there, the code was not read). Events, no polling: the passes run at the module's own events
; (time jump, meal, drink, sleep). A dismissal and a rehire with NO pass in between is not seen.
string Function GetKeyRoster() global
    return "RotM_needs_roster"
EndFunction

Function SyncRoster(Actor[] akFollowers) global
    string rosterKey = GetKeyRoster()
    int n = akFollowers.Length
    string[] current = Utility.CreateStringArray(n)
    int i = 0
    while i < n
        if akFollowers[i] != None
            current[i] = RotM_Derive.GetStableIdentity(akFollowers[i])
        endif
        i += 1
    endWhile
    string[] known = StorageUtil.StringListToArray(None, rosterKey)
    i = 0
    while i < known.Length
        if current.Find(known[i]) < 0
            StorageUtil.StringListRemove(None, rosterKey, known[i], true)
            Debug.Trace("RotM_Needs: roster left sid=" + known[i])
        endif
        i += 1
    endWhile
    float now = Utility.GetCurrentGameTime()
    i = 0
    while i < n
        string sid = current[i]
        if sid != "" && !StorageUtil.StringListHas(None, rosterKey, sid)
            StorageUtil.StringListAdd(None, rosterKey, sid, false)
            StorageUtil.SetFloatValue(None, GetKeyLast() + sid, now)
            Debug.Trace("RotM_Needs: roster joined sid=" + sid)
            ; Phase 12c E1 (D148): the vanilla rank, read once per join; never written.
            RotM_Relation.LogRankOne(akFollowers[i], "join")
        endif
        i += 1
    endWhile
    RotM_Exit.TrackFollowers(akFollowers)
    RotM_Wallet.ArmLootAbility(akFollowers)
EndFunction

Function AdvanceFollowers() global
    Actor[] followers = RotM_Follower.GetFollowers()
    SyncRoster(followers)
    int i = 0
    while i < followers.Length
        AdvanceActor(followers[i])
        i += 1
    endWhile
EndFunction

; ---- levels and states ----

; D169: the level is read on the ROUNDED value, the integer the panel and the log show, so
; a stored 39.6 that the panel draws as 40 is already level 1 (label and gate agree).
int Function GetLevelForValue(float afValue) global
    float v = RoundNeed(afValue) as float
    if v >= GetLevel3()
        return 3
    elseif v >= GetLevel2()
        return 2
    elseif v >= GetLevel1()
        return 1
    endif
    return 0
EndFunction

string Function GetHungerState(float afValue) global
    int lvl = GetLevelForValue(afValue)
    if lvl >= 3
        return "starving"
    elseif lvl == 2
        return "famished"
    elseif lvl == 1
        return "hungry"
    endif
    return "ok"
EndFunction

string Function GetThirstState(float afValue) global
    int lvl = GetLevelForValue(afValue)
    if lvl >= 3
        return "dehydrated"
    elseif lvl == 2
        return "parched"
    elseif lvl == 1
        return "thirsty"
    endif
    return "ok"
EndFunction

string Function GetSleepState(float afValue) global
    int lvl = GetLevelForValue(afValue)
    if lvl >= 3
        return "exhausted"
    elseif lvl == 2
        return "weary"
    elseif lvl == 1
        return "tired"
    endif
    return "ok"
EndFunction

int Function GetWorstLevelByStableId(string asStableId) global
    int lh = GetLevelForValue(GetHungerByStableId(asStableId))
    int lt = GetLevelForValue(GetThirstByStableId(asStableId))
    int ls = GetLevelForValue(GetSleepByStableId(asStableId))
    int worst = 0
    if lh > worst
        worst = lh
    endif
    if lt > worst
        worst = lt
    endif
    if ls > worst
        worst = ls
    endif
    return worst
EndFunction

; Single follower state: that of the worst lack (a tie keeps the order hunger, thirst, sleep).
string Function GetWorstStateByStableId(string asStableId) global
    float h = GetHungerByStableId(asStableId)
    float t = GetThirstByStableId(asStableId)
    float s = GetSleepByStableId(asStableId)
    int lh = GetLevelForValue(h)
    int lt = GetLevelForValue(t)
    int ls = GetLevelForValue(s)
    int worst = GetWorstLevelByStableId(asStableId)
    if worst == 0
        return "ok"
    endif
    if lh == worst
        return GetHungerState(h)
    elseif lt == worst
        return GetThirstState(t)
    endif
    return GetSleepState(s)
EndFunction

; ---- cold (Phase 13 E3, D171) ----
; Longwinter's stage of the follower becomes a need value, so the levels, the approval shift and
; the panel bar reuse the hunger/thirst/sleep scale: stage 3 (cold) = 50 (level 1), 2 (freezing) =
; 75 (level 2), 1 (hypothermia) and 0 (death by cold) = 95 (level 3). 4 and up is not cold, and an
; actor the Longwinter tick does not follow reads 5, so it has no cold. Stage 0 is also what an
; unbound native returns, which the DLL guard (IsColdOn) rules out. Read at the event that needs it
; (panel, approval, trace), never polled.
float Function GetColdValueForStage(int aiStage) global
    if aiStage == 3
        return 50.0
    elseif aiStage == 2
        return 75.0
    elseif aiStage == 1 || aiStage == 0
        return 95.0
    endif
    return 0.0
EndFunction

float Function GetColdValue(Actor akActor) global
    if akActor == None
        return 0.0
    endif
    if !IsColdOn()
        return 0.0
    endif
    return GetColdValueForStage(RotM_Cold.GetStage(akActor))
EndFunction

string Function GetColdState(float afValue) global
    int lvl = GetLevelForValue(afValue)
    if lvl >= 3
        return "hypothermic"
    elseif lvl == 2
        return "freezing"
    elseif lvl == 1
        return "chilled"
    endif
    return "ok"
EndFunction

; Worst level with the cold read once by the caller (a tie keeps hunger, thirst, sleep, cold).
int Function GetWorstLevelWithCold(string asStableId, float afCold) global
    int worst = GetWorstLevelByStableId(asStableId)
    int lc = GetLevelForValue(afCold)
    if lc > worst
        return lc
    endif
    return worst
EndFunction

string Function GetWorstStateWithCold(string asStableId, float afCold) global
    int worst = GetWorstLevelByStableId(asStableId)
    int lc = GetLevelForValue(afCold)
    if lc > worst
        return GetColdState(afCold)
    endif
    return GetWorstStateByStableId(asStableId)
EndFunction

; ---- what meets the need: meal, drink, sleep ----
; Meal and drink go through the per-need gate (D039): only whoever is hungry/thirsty
; above the threshold. Sleep has no gate - sleeping restores sleep for anyone.

Function EatByStableId(string asStableId) global
    if asStableId == ""
        return
    endif
    float cur = GetHungerByStableId(asStableId)
    SetHungerByStableId(asStableId, cur - GetMealHunger())
EndFunction

Function DrinkByStableId(string asStableId) global
    if asStableId == ""
        return
    endif
    float cur = GetThirstByStableId(asStableId)
    SetThirstByStableId(asStableId, cur - GetDrinkThirst())
EndFunction

; D039 gate, at read time (one query per follower per meal; no polling). D169: the gate is
; the label - level 1 or more (Hungry/Thirsty and worse) eats or drinks, level 0 does not.
bool Function ShouldEatByStableId(string asStableId) global
    return GetLevelForValue(GetHungerByStableId(asStableId)) >= 1
EndFunction

bool Function ShouldDrinkByStableId(string asStableId) global
    return GetLevelForValue(GetThirstByStableId(asStableId)) >= 1
EndFunction

Function SleepByStableId(string asStableId, float afHours) global
    if asStableId == ""
        return
    endif
    float cur = GetSleepByStableId(asStableId)
    SetSleepByStableId(asStableId, cur - afHours * GetSleepRecoverPerHour())
EndFunction

Function ApplyMealToFollowers() global
    Actor[] followers = RotM_Follower.GetFollowers()
    SyncRoster(followers)
    int i = 0
    while i < followers.Length
        Actor a = followers[i]
        if a != None
            string sid = RotM_Derive.GetStableIdentity(a)
            AdvanceByStableId(sid, Utility.GetCurrentGameTime())
            if ShouldEatByStableId(sid)
                EatByStableId(sid)
            endif
        endif
        i += 1
    endWhile
EndFunction

Function ApplyDrinkToFollowers() global
    Actor[] followers = RotM_Follower.GetFollowers()
    SyncRoster(followers)
    int i = 0
    while i < followers.Length
        Actor a = followers[i]
        if a != None
            string sid = RotM_Derive.GetStableIdentity(a)
            AdvanceByStableId(sid, Utility.GetCurrentGameTime())
            if ShouldDrinkByStableId(sid)
                DrinkByStableId(sid)
            endif
        endif
        i += 1
    endWhile
EndFunction

Function ApplySleepToFollowers(float afHours) global
    Actor[] followers = RotM_Follower.GetFollowers()
    SyncRoster(followers)
    int i = 0
    while i < followers.Length
        Actor a = followers[i]
        if a != None
            string sid = RotM_Derive.GetStableIdentity(a)
            AdvanceByStableId(sid, Utility.GetCurrentGameTime())
            SleepByStableId(sid, afHours)
        endif
        i += 1
    endWhile
EndFunction

; ============================================================
; events - two owners, neither of them alias 0 (D040/D041)
;   SLEEP -> RotM_MealBoot (QUEST script of QUST 0x801): Form.RegisterForSleep
;   EAT   -> RotM_MealEffect (ActiveMagicEffect of MGEF 0x802): OnMagicEffectApply
; ============================================================

; ---- D040: the meal does not go through alias 0 ----
; The ability SPEL 0x000803 RotM_MealAbility carries MGEF 0x000802, whose script
; (RotM_MealEffect, extends ActiveMagicEffect) receives the events of the ACTOR it is
; attached to - the player, since that is where AddSpell happens. This avoids an
; alias, a player REFR VMAD and polling.
; ArmMealAbility is called by the single re-arm (Rearm, below), triggered by OnInit and by
; OnPlayerLoadGame of the player alias (RotM_ExitPlayerAlias).

; LOCAL FormID of the ability in RulersOfTheMind.esl (D040). It is not a load
; order FormID: GetFormFromFile takes the local id for a light plugin, like the keyword
; 0x000800 of A-30 (RotM_Derive.HasNoPersonality).
int Function GetMealAbilityFormId() global
    return 0x000803
EndFunction

; The mod's own ability, or None. Plugin presence is checked BEFORE
; Game.GetFormFromFile: with the file absent it writes Error: to the log (D019,
; measured in HasNoPersonality) and a file that may be missing is not probed.
Spell Function GetMealAbility() global
    string pluginName = RotM_Derive.GetSelfPluginName()
    if !RotM_Derive.IsPluginPresent(pluginName)
        return None
    endif
    return Game.GetFormFromFile(GetMealAbilityFormId(), pluginName) as Spell
EndFunction

; The player, with a SHORT, bounded wait: a quest script's OnInit may run
; before the player exists (new game). Utility.Wait (Utility.psc l. 32) is
; blocking, not a registration: no RegisterForUpdate* enters the game (G4).
Actor Function WaitForPlayer(int aiTries) global
    int i = 0
    while i < aiTries
        Actor player = Game.GetPlayer()
        if player != None
            return player
        endif
        Utility.Wait(0.5)
        i += 1
    endWhile
    return Game.GetPlayer()
EndFunction

; Gives the ability to the player. Idempotent: HasSpell before AddSpell (`Actor.psc`
; l. 328 and l. 53). The observable line separates the three failure outcomes from
; success: no survival (`skipped`), no plugin (`no_ability`), no player
; (`no_player`) and `armed` with has/added. Returns true if the ability is on the player.
bool Function ArmMealAbility() global
    TraceSurvival()
    if !IsEnabled()
        Debug.Trace("RotM_Needs: mealhook skipped enabled=false")
        return false
    endif
    Actor player = WaitForPlayer(6)
    if player == None
        Debug.Trace("RotM_Needs: mealhook skipped reason=no_player")
        return false
    endif
    Spell ability = GetMealAbility()
    if ability == None
        Debug.Trace("RotM_Needs: mealhook skipped reason=no_ability")
        return false
    endif
    bool had = player.HasSpell(ability)
    bool added = false
    if !had
        added = player.AddSpell(ability, false)
    endif
    Debug.Trace("RotM_Needs: mealhook armed ability=0x000803 has" + RotM_Panel.LogBool(had) + " added" + RotM_Panel.LogBool(added))
    return had || added
EndFunction

; Removes the ability from the player when survival no longer exists (post-load re-arm, C1).
; Idempotent: only removes if present (`Actor.psc` l. 492).
Function DisarmMealAbility() global
    Actor player = Game.GetPlayer()
    Spell ability = GetMealAbility()
    if player == None || ability == None
        return
    endif
    if player.HasSpell(ability)
        bool removed = player.RemoveSpell(ability)
        Debug.Trace("RotM_Needs: mealhook disarmed removed" + RotM_Panel.LogBool(removed))
    endif
EndFunction

; MGEF OnEffectStart: proves the active effect is attached to the PLAYER (and not to
; any actor) - it separates "the ability was not given" from "it was given and the
; event does not arrive" in the round.
Function TraceMealEffectStart(Actor akTarget) global
    if !IsEnabled()
        return
    endif
    bool isPlayer = akTarget != None
    if isPlayer
        isPlayer = akTarget == Game.GetPlayer()
    endif
    Debug.Trace("RotM_Needs: mealhook effect target=player start" + RotM_Panel.LogBool(isPlayer))
EndFunction

; Registers the sleep event on THIS script's FORM (Form.RegisterForSleep, Form.psc l. 44).
; The installed .psc contract says the RECEIVER is the REGISTERED form (l. 43:
; "Registers this form to receive events when the player sleeps and wakes up"), and the
; event goes to the script attached to that form. So the registration is on the quest FORM,
; done by Rearm (C1, from the player alias) - `Quest` inherits `Form` (Quest.psc l. 1) and the
; quest script is what receives. The player form is not registered (none of our
; scripts is attached to it) nor is the alias (`Alias.psc` does not inherit Form).
bool Function ArmSleepHook(Form akForm) global
    TraceSurvival()
    if !IsEnabled()
        Debug.Trace("RotM_Needs: hooks skipped enabled=false")
        return false
    endif
    bool armed = false
    if akForm != None
        akForm.RegisterForSleep()
        armed = true
    endif
    Debug.Trace("RotM_Needs: hooks armed survival=" + GetSurvivalTagOrNone() + " sleep" + RotM_Panel.LogBool(armed))
    return armed
EndFunction

; ============================================================
; single re-arm (C1) - OnInit and OnPlayerLoadGame of the player alias
; ============================================================
; One single point re-evaluates survival and arms OR disarms what depends on it, and re-arms the PO3
; death hook. Idempotent: ArmMealAbility checks HasSpell, RegisterForSleep does not add a
; registration on the same form, ArmKillHook unregisters before registering. Nothing else arms:
; RotM_MealBoot is left with only the sleep events.
; Today survival is the plugin detection of GetSurvivalTag (E3 swaps it for the mode state).
; Line: `RotM_Needs: rearm survival=<b> meal=<b> sleep=<b> kill=<b> event=<e>` (D031).
Function Rearm(Alias akAlias, string asEvent) global
    ResolveSurvivalDrinks()
    RefreshSurvivalFlags(GetSurvivalTag())
    bool survival = IsEnabled()
    if survival
        StorageUtil.SetIntValue(None, GetKeySurvivalOn(), 1)
    else
        StorageUtil.SetIntValue(None, GetKeySurvivalOn(), 0)
    endif
    bool meal = false
    bool sleepArmed = false
    Quest q = None
    if akAlias != None
        q = akAlias.GetOwningQuest()
    endif
    if survival
        meal = ArmMealAbility()
        if q != None
            sleepArmed = ArmSleepHook(q as Form)
        endif
    else
        ; 5b E3 (D063): the ability stays on the player without survival - its effect carries the
        ; shop trigger; the meal rule itself stays gated by IsEnabledCached (HandleMagicEffect).
        if q != None
            q.UnregisterForSleep()
        endif
    endif
    ; Phase 15 E2 (D221): the guild contracts also need the sleep events; silent without the mod.
    RotM_Contract.ArmSleep(q, sleepArmed)
    RotM_Contract.Sweep("load")
    bool kill = RotM_Exit.ArmKillHook(akAlias)
    RotM_Craft.ArmCraftHook(akAlias)
    RotM_Shop.Arm(q, asEvent)
    RotM_Study.Arm(q, asEvent)
    Debug.Trace("RotM_Needs: rearm survival" + RotM_Panel.LogBool(survival) + " meal" + RotM_Panel.LogBool(meal) + " sleep" + RotM_Panel.LogBool(sleepArmed) + " kill" + RotM_Panel.LogBool(kill) + " event=" + asEvent)
    RotM_Talk.TraceSources(sleepArmed)
    RotM_Exit.TraceAliasFill()
EndFunction

; Phase 12 E2 (D128): the MCM switched the needs option. Arms or disarms the two things Rearm arms
; for survival (the meal ability and the sleep hook) at once, without waiting for a load, and
; refreshes the cold-path flag. Idempotent. The host of the sleep hook is the quest 0x801, as in Rearm.
Function ApplyNeedsOption() global
    RefreshSurvivalFlags(GetSurvivalTag())
    bool on = IsEnabled()
    if on
        StorageUtil.SetIntValue(None, GetKeySurvivalOn(), 1)
    else
        StorageUtil.SetIntValue(None, GetKeySurvivalOn(), 0)
    endif
    Quest q = None
    if RotM_Derive.IsPluginPresent(RotM_Exit.GetPluginFile())
        q = Game.GetFormFromFile(RotM_Exit.GetExitQuestFormId(), RotM_Exit.GetPluginFile()) as Quest
    endif
    bool meal = false
    bool sleepArmed = false
    if on
        meal = ArmMealAbility()
        if q != None
            sleepArmed = ArmSleepHook(q as Form)
        endif
    elseif q != None
        q.UnregisterForSleep()
    endif
    ; Phase 15 E2 (D221): turning the needs off keeps the sleep events the guild contracts use.
    RotM_Contract.ArmSleep(q, sleepArmed)
    Debug.Trace("RotM_Needs: option applied enabled" + RotM_Panel.LogBool(on) + " meal" + RotM_Panel.LogBool(meal) + " sleep" + RotM_Panel.LogBool(sleepArmed))
EndFunction

; Eat/drink: the effect applied to the player says what was ingested (see header).
; Called by RotM_MealEffect (ActiveMagicEffect of MGEF 0x802) since D040 - the
; classification and the gate remain HERE, in a single owner.
Function HandleMagicEffect(MagicEffect akEffect) global
    if !IsEnabledCached()
        return
    endif
    if akEffect == None
        return
    endif
    Form ef = akEffect as Form
    string kind = GetEffectKindName(ef)
    ; "other" (every spell and potion) leaves no line: only food and drink are events of this
    ; module (C1, E3: the `effect apply kind=other` line left the hot path).
    if kind == "other"
        return
    endif
    ; ENTRY of the event (D031): without this line the round cannot tell "the event did not
    ; arrive" from "it arrived and the filter rejected it".
    Debug.Trace("RotM_Needs: effect apply kind=" + kind)
    ; One food = one meal: a dish with two listed effects (Vegetable Soup) fires this event
    ; once per effect in the same frame, so a second hit inside the window is dropped.
    if IsDuplicateIngest(kind)
        Debug.Trace("RotM_Needs: effect duplicate kind=" + kind + " ignored")
        return
    endif
    if kind == "food"
        ApplyMealToFollowers()
        TraceAllFollowers("meal")
        return
    endif
    if kind == "drink"
        ApplyDrinkToFollowers()
        TraceAllFollowers("drink")
        RotM_Taste.HandleDrink()
    endif
EndFunction

; Window (real seconds) inside which effects of the same kind count as one ingestion. All the
; effects of one consumed item are applied together; two separate items cannot be eaten that fast.
float Function GetIngestWindow() global
    return 0.5
EndFunction

; True when the same kind was already counted inside the window. Real time restarts at every
; game launch, so a stored stamp in the future (now < last) is treated as stale.
bool Function IsDuplicateIngest(string asKind) global
    string ingestKey = "RotM_ingest_last_" + asKind
    float now = Utility.GetCurrentRealTime()
    float last = StorageUtil.GetFloatValue(None, ingestKey, -100.0)
    StorageUtil.SetFloatValue(None, ingestKey, now)
    if now >= last && now - last < GetIngestWindow()
        return true
    endif
    return false
EndFunction

; "food", "drink" or "other" - one classification per applied effect, and the same one
; that decides what meets the need. food = Food* family, drink = the marker measured in
; Skyrim.esm (FoodDamageStaminaRate 0x0010C645) or a survival drink (D164); a potion uses AlchRestore* and falls into
; "other" on purpose (it is not a meal).
string Function GetEffectKindName(Form akEffect) global
    if IsFoodEffect(akEffect)
        return "food"
    endif
    if IsDrinkEffect(akEffect)
        return "drink"
    endif
    return "other"
EndFunction

; Food and drink are identified by the effect's FormID, NOT by GetFormFromFile: the filter
; runs on every MagicEffect applied to the player (hot path, includes every spell), and five
; plugin lookups per event are not worth paying. `Form.GetFormID()` (Form.psc l. 4) returns the runtime FormID;
; the measured effects are from Skyrim.esm, whose load order index is 0, so the
; value equals the 24-bit FormID of the data (0x0010C645 and company).
bool Function IsFoodEffect(Form akEffect) global
    if akEffect == None
        return false
    endif
    int fid = akEffect.GetFormID()
    int i = 0
    while i < GetFoodEffectCount()
        if fid == GetFoodEffectIdAt(i)
            return true
        endif
        i += 1
    endWhile
    return false
EndFunction

bool Function IsDrinkEffect(Form akEffect) global
    if akEffect == None
        return false
    endif
    int fid = akEffect.GetFormID()
    int i = 0
    while i < GetDrinkEffectCount()
        if fid == GetDrinkEffectIdAt(i)
            return true
        endif
        i += 1
    endWhile
    ; D164: the survival drinks, resolved at load (0 = plugin absent, never matches).
    i = 0
    while i < GetSurvivalDrinkCount()
        int sfid = StorageUtil.GetIntValue(None, GetKeySurvivalDrinkFid() + i, 0)
        if sfid != 0 && fid == sfid
            return true
        endif
        i += 1
    endWhile
    return false
EndFunction

; Sleep start: the event carries the start in game days (Form.psc l. 102). The event ENTRY
; line (D031) separates "the event did not reach the quest script" from "it arrived and
; there was no start" in the round.
Function HandleSleepStart(float afSleepStartTime) global
    if !IsEnabled()
        return
    endif
    Debug.Trace("RotM_Needs: sleephook event=start")
    StorageUtil.SetFloatValue(None, GetKeySleepStart(), afSleepStartTime)
EndFunction

; Sleep end: hours slept = elapsed GAME time; without the start, nothing is applied.
Function HandleSleepStop() global
    if !IsEnabled()
        return
    endif
    Debug.Trace("RotM_Needs: sleephook event=stop")
    float start = StorageUtil.GetFloatValue(None, GetKeySleepStart(), -1.0)
    StorageUtil.SetFloatValue(None, GetKeySleepStart(), -1.0)
    if start < 0.0
        return
    endif
    float hours = (Utility.GetCurrentGameTime() - start) * 24.0
    if hours <= 0.0
        return
    endif
    ApplySleepToFollowers(hours)
    TraceAllFollowers("sleepstop")
EndFunction

; Travel/location: game time moved with no needs event. Advances and logs.
Function HandleTimeJump(float afHours) global
    if !IsEnabled()
        return
    endif
    AdvanceFollowers()
    TraceAllFollowers("timejump")
EndFunction

; ============================================================
; E3 - unmet need as an INPUT of approval (D-11)
; ============================================================

int Function GetApprovalShift(Actor akActor) global
    if akActor == None
        return 0
    endif
    if !IsEnabled()
        return 0
    endif
    if !RotM_Follower.IsFollower(akActor)
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return 0
    endif
    AdvanceByStableId(sid, Utility.GetCurrentGameTime())
    int lvl = GetWorstLevelWithCold(sid, GetColdValue(akActor))
    if lvl >= 3
        return GetShiftLevel3()
    elseif lvl == 2
        return GetShiftLevel2()
    elseif lvl == 1
        return GetShiftLevel1()
    endif
    return 0
EndFunction

string Function GetApprovalReason(Actor akActor) global
    if akActor == None
        return ""
    endif
    if !IsEnabled()
        return ""
    endif
    if !RotM_Follower.IsFollower(akActor)
        return ""
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return ""
    endif
    int lvl = GetWorstLevelWithCold(sid, GetColdValue(akActor))
    if lvl >= 3
        return GetReasonLevel3()
    elseif lvl == 2
        return GetReasonLevel2()
    elseif lvl == 1
        return GetReasonLevel1()
    endif
    return ""
EndFunction

; ============================================================
; E4 - "needs" panel section (D008/D-26)
; ============================================================

string Function BuildNeedsSectionJson(Actor akActor) global
    if !IsEnabled()
        return "{\"enabled\":false}"
    endif
    if akActor == None
        return "{\"enabled\":true,\"follower\":false}"
    endif
    if !RotM_Follower.IsFollower(akActor)
        return "{\"enabled\":true,\"follower\":false}"
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return "{\"enabled\":true,\"follower\":false}"
    endif
    AdvanceByStableId(sid, Utility.GetCurrentGameTime())
    float h = GetHungerByStableId(sid)
    float t = GetThirstByStableId(sid)
    float s = GetSleepByStableId(sid)
    float c = GetColdValue(akActor)
    ; `state` is a reserved Papyrus word (State/EndState block): the local identifier
    ; is `needState` on purpose.
    string needState = GetWorstStateWithCold(sid, c)
    int needShift = GetApprovalShift(akActor)
    ; D170/D172: sleep-only leaves hunger and thirst out of the section (the panel draws no row for a
    ; missing number). D171: cold goes in only at level 1 or more (a warm follower has no row).
    string body = "{\"enabled\":true,\"follower\":true"
    if !IsSleepOnly()
        body += ",\"hunger\":" + RoundNeed(h) + ",\"thirst\":" + RoundNeed(t)
    endif
    body += ",\"sleep\":" + RoundNeed(s)
    if GetLevelForValue(c) >= 1
        body += ",\"cold\":" + RoundNeed(c)
    endif
    return body + ",\"state\":\"" + needState + "\",\"approvalShift\":" + needShift + "}"
EndFunction

; ============================================================
; harness observable - one line per follower
; ============================================================

Function TraceNeeds(Actor akActor, string asTag) global
    string sid = "None"
    if akActor != None
        sid = RotM_Derive.GetStableIdentity(akActor)
    endif
    float h = 0.0
    float t = 0.0
    float s = 0.0
    float c = 0.0
    string needState = "ok"
    if akActor != None && sid != ""
        AdvanceByStableId(sid, Utility.GetCurrentGameTime())
        h = GetHungerByStableId(sid)
        t = GetThirstByStableId(sid)
        s = GetSleepByStableId(sid)
        c = GetColdValue(akActor)
        needState = GetWorstStateWithCold(sid, c)
    endif
    Debug.Trace("RotM_Needs: " + sid + " hunger=" + RoundNeed(h) + " thirst=" + RoundNeed(t) + " sleep=" + RoundNeed(s) + " cold=" + RoundNeed(c) + " state=" + needState + " enabled" + RotM_Panel.LogBool(IsEnabled()) + " tag=" + asTag)
EndFunction

Function TraceAllFollowers(string asTag) global
    Actor[] followers = RotM_Follower.GetFollowers()
    Debug.Trace("RotM_Needs: followers=" + followers.Length + " tag=" + asTag)
    int i = 0
    while i < followers.Length
        TraceNeeds(followers[i], asTag)
        i += 1
    endWhile
EndFunction
