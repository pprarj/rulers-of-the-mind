Scriptname RotM_Panel Hidden
; Rulers of the Mind - Phase 3 E1+E2+E3 - board via the Lodestone WebUI (D-27) + trait section (D-1/D-22) + trigger before recruiting and Follower Stats omission (D-26)
; E1: Hidden creates the view when WebUIAvailable, waits for WebUIIsViewReady,
; calls WebUICall/Show/Hide, registers WebUIRegisterListener to close.
; Backend chosen by Lodestone (Prisma UI or Magelight UI; Meridian UI is discontinued and not a dependency).
; No C++ of its own, only Papyrus through the Lodestone.psc WebUI* functions (1048-1403).
; C2 (D046): the panel TAKES focus (WebUIFocusView) after the page signals that it drew, and
; gives it back on close - without focus the Close button receives no click. This revokes the earlier "no focus" rule (G4).
; E2: trait section - 2-3 poles never on the same axis via RotM_Derive (pluginName:localID
; + seed + version), Housecarl forced to Loyal (D-22), keyword RotM_NoPersonality 0x800
; hides the section, whatItDoes/whereItBites from RotM_Traits.json v1. JSON via WebUICall.
; Adds a section without redoing E1 - the board accumulates sections.
; E3: trigger - talking to an actor before recruiting (not yet IsFollower) opens the same
; panel via crosshair/dialogue; omission when there is no Follower Stats / no follower
; (show empty without a crash). Follower Stats detection when the panel opens
; (A-16) via Game.GetModByName / GetLightModByName / GetFormFromFile /
; IsPluginInstalled without MCM (absence sentinel: see HasFollowerStats).
; Phase 6 E3: build and craft section (BuildPanelJsonE4) - class of the NPC's record,
; criterion of the derived pole in short text, planned perks with the role of each
; one, cap per follower and what it has crafted. Nothing that Follower Stats already
; shows (D-26): the section does not repeat health/magicka/stamina/level/skills.
; Phase 7 E3: "exit" section in the SAME BuildPanelJsonE4 (D008: the section accumulates, it is not
; redone) - what the follower would return now, per mode (RotM_Exit). Also with no
; Follower Stats field.
; Phase 8 E4: "needs" section in the SAME BuildPanelJsonE4 (D-13) - hunger/thirst/sleep/state
; of the follower, only when survival is installed (RotM_Needs). When off, the section comes out
; {"enabled":false}: empty, no invented number. Also no Follower Stats field
; (D-26) - health/magicka/stamina/level/skills remain omitted by ShouldOmitStats.

; ---- constants ----

string Function GetViewId() global
    return "RulersOfTheMind"
EndFunction

string Function GetViewPath() global
    return "RulersOfTheMind/index.html"
EndFunction

string Function GetCloseEvent() global
    return "RotMPanelClose"
EndFunction

string Function GetCloseJs() global
    return "RotMPanelClose"
EndFunction

string Function GetReadyEvent() global
    return "RotMPanelReady"
EndFunction

string Function GetReadyJs() global
    return "RotMPanelReady"
EndFunction

; Lodestone surface 1018000, focus 1022000 (Lodestone.psc, "THE ORDER THAT WORKS").
int Function GetMinLodestoneVersion() global
    return 1022000
EndFunction

string Function GetViewReadyEvent() global
    return "LodestoneWebUIViewReady"
EndFunction

string Function GetLogEvent() global
    return "RotMPanelLog"
EndFunction

string Function GetLogJs() global
    return "RotMPanelLog"
EndFunction

string Function GetKeyPendingJson() global
    return "RotM_panel_pending"
EndFunction

; 1 when the last ContinueOpen that had a payload showed the panel, 0 when it failed, -1 before
; any (reset by ShowPanel). Lets ShowPanel report the result of an open that the
; LodestoneWebUIViewReady handler continued first.
string Function GetKeyOpenResult() global
    return "RotM_panel_openresult"
EndFunction

string Function GetKeyOpenSid() global
    return "RotM_panel_sid"
EndFunction

; ---- Fase 11c E4 (D151): a Dialogue Menu that opens over the panel closes the panel ----
; D141 keeps the view from APPEARING over an open Dialogue Menu, but nothing covered a dialogue
; that opens AFTER the show (forcegreet, or E between the show and the focus): the focused view
; stayed on top and Esc did not reach the Dialogue Menu. From ShowPanel to ClosePanel the player
; alias is registered for the Dialogue Menu (RegisterForMenu); OnMenuOpen closes the panel by the
; ClosePanel path (focus released, hide) and writes `close reason=dialogue`. A dialogue that opens
; BEFORE the show is still D141's (the open waits). 1 = the panel was closed since the last open
; (ShowPanel resets it to 0): the page's next RotMPanelReady neither shows nor focuses it.
string Function GetKeyClosed() global
    return "RotM_panel_closed"
EndFunction

string Function GetDialogueMenu() global
    return "Dialogue Menu"
EndFunction

; The player alias of the plugin quest (alias 0, RotM_ExitPlayerAlias): the only instance that can
; hold a menu registration. None when the plugin or the quest is missing (D019: presence first).
ReferenceAlias Function GetPlayerAlias() global
    if !RotM_Derive.IsPluginPresent(RotM_Exit.GetPluginFile())
        return None
    endif
    Quest q = Game.GetFormFromFile(RotM_Exit.GetExitQuestFormId(), RotM_Exit.GetPluginFile()) as Quest
    if q == None
        return None
    endif
    return q.GetAlias(RotM_Exit.GetPlayerAliasId()) as ReferenceAlias
EndFunction

Function WatchDialogue(bool abOn) global
    ReferenceAlias a = GetPlayerAlias()
    if a == None
        LogMsg("dialogue watch on" + LogBool(abOn) + " skipped - no alias")
        return
    endif
    if abOn
        a.RegisterForMenu(GetDialogueMenu())
    else
        a.UnregisterForMenu(GetDialogueMenu())
    endif
    LogMsg("dialogue watch on" + LogBool(abOn))
EndFunction

; OnMenuOpen("Dialogue Menu") of the player alias.
Function OnDialogueMenuOpened() global
    if StorageUtil.GetIntValue(None, GetKeyClosed(), 1) == 1
        LogMsg("dialogue opened - panel already closed, watch off")
        WatchDialogue(false)
        return
    endif
    bool visible = Lodestone.WebUIIsViewVisible(GetViewId())
    int result = StorageUtil.GetIntValue(None, GetKeyOpenResult(), -1)
    if visible || result == 1
        LogMsg("close reason=dialogue visible" + LogBool(visible) + " result=" + result)
        ClosePanelFor("dialogue")
        return
    endif
    if result == 0
        LogMsg("dialogue opened - the open had failed, watch off")
        StorageUtil.SetIntValue(None, GetKeyClosed(), 1)
        WatchDialogue(false)
        return
    endif
    ; Open still in progress (-1 or 2): ContinueOpen waits for the menu to close (D141).
    LogMsg("dialogue opened before show - D141 wait holds result=" + result)
EndFunction

; OnPlayerLoadGame: no view survives a load, so the registration that the save kept is dropped.
Function ResetWatchOnLoad(ReferenceAlias akAlias) global
    StorageUtil.SetIntValue(None, GetKeyClosed(), 1)
    if akAlias != None
        akAlias.UnregisterForMenu(GetDialogueMenu())
    endif
EndFunction

; ---- Fase 11c E1 (D140, D141): open from dialogue without the wait, and the timing line ----
; Before: the INFO fragment asked for the panel, the alias waited for the Dialogue Menu to close
; and only THEN built the JSON (six derivations, ~6 s in the 2026-11-27 round), so the view came
; up seconds later, over the next conversation. Now the request starts two threads:
;   RotM_BuildForDialogue  builds the JSON at once, while the menu is still open (BuildForDialogue)
;   RotM_OpenForDialogue   waits for the menu to close and shows the view at once
;                          (OpenAfterDialogue): the built JSON if it is ready, else a loading
;                          payload that BuildForDialogue fills when it finishes (FillLoaded).
; Order that keeps the two threads from missing each other: the opener marks "loading shown"
; BEFORE it reads the built JSON; the builder stores the JSON BEFORE it reads the mark. Whatever
; the interleaving, either the opener sees the JSON or the builder sees the mark (a double fill
; is harmless: same payload).
; Timing line, one per open, written when the full content is on screen:
;   RotM_Panel: timing build=<ms> create=<ms> show=<ms> filled=<ms> wait=<ms> path=<p> loading=<b>
; build = time to build the JSON; create/show/filled = from the moment the panel may appear (the
; Dialogue Menu closed, or the direct call) to WebUICreateView, the first WebUIShow and the full
; content; wait = how long the Dialogue Menu stayed open after the request (dialogue path only).

string Function GetBuildEvent() global
    return "RotM_BuildForDialogue"
EndFunction

string Function GetKeyBuiltJson() global
    return "RotM_panel_built"
EndFunction

string Function GetKeyLoadingShown() global
    return "RotM_panel_loading"
EndFunction

string Function GetKeyT(string asName) global
    return "RotM_panel_t_" + asName
EndFunction

Function MarkTime(string asName) global
    StorageUtil.SetFloatValue(None, GetKeyT(asName), Utility.GetCurrentRealTime())
EndFunction

int Function MsSince(string asFrom, string asTo) global
    float a = StorageUtil.GetFloatValue(None, GetKeyT(asFrom), 0.0)
    float b = StorageUtil.GetFloatValue(None, GetKeyT(asTo), 0.0)
    if a <= 0.0 || b <= 0.0 || b < a
        return -1
    endif
    return ((b - a) * 1000.0) as int
EndFunction

; Resets the timestamps of one open. t0 is the moment the panel may appear.
Function ResetTiming(string asPath) global
    StorageUtil.SetStringValue(None, GetKeyT("path"), asPath)
    StorageUtil.SetFloatValue(None, GetKeyT("create"), 0.0)
    StorageUtil.SetFloatValue(None, GetKeyT("show"), 0.0)
    StorageUtil.SetFloatValue(None, GetKeyT("filled"), 0.0)
EndFunction

Function EmitTiming(bool abLoading) global
    MarkTime("filled")
    int build = StorageUtil.GetIntValue(None, GetKeyT("buildms"), -1)
    string path = StorageUtil.GetStringValue(None, GetKeyT("path"), "direct")
    int wait = -1
    if path == "dialogue"
        wait = MsSince("req", "t0")
    endif
    LogMsg("timing build=" + build + " create=" + MsSince("t0", "create") + " show=" + MsSince("t0", "show") + " filled=" + MsSince("t0", "filled") + " wait=" + wait + " path=" + path + " loading" + LogBool(abLoading))
EndFunction

string Function BuildLoadingJson(Actor akActor) global
    string nm = ""
    if akActor
        nm = akActor.GetDisplayName()
    endif
    return "{\"title\":\"Rulers of the Mind\",\"subtitle\":\"" + EscapeJson(nm) + "\",\"loading\":true,\"empty\":true,\"panelSize\":" + RotM_Config.GetPanelSizePct() + "}"
EndFunction

bool Function IsLoadingJson(string asJson) global
    return StringUtil.Find(asJson, "\"loading\":true") >= 0
EndFunction

; D141: never show the view over a Dialogue Menu. Waits (bounded, menu mode) for it to close;
; false when it is still open after the bound.
bool Function WaitDialogueClosed(int aiMaxWaits) global
    int n = 0
    while UI.IsMenuOpen("Dialogue Menu") && n < aiMaxWaits
        Utility.WaitMenuMode(0.2)
        n += 1
    endwhile
    return !UI.IsMenuOpen("Dialogue Menu")
EndFunction

; ---- E2: trait config ----

string Function GetTraitsVersionKey() global
    return "RotM_traitsVersion"
EndFunction

string Function GetSeedKey() global
    return "RotM_seed"
EndFunction

; Version written once with the seed. 1 = saves from before Phase 10b (no profiles);
; 2 = profiles with since <= 2 apply (D102: an old save never sees a new profile).
int Function GetDefaultTraitsVersion() global
    return 2
EndFunction

int Function GetTraitsVersion() global
    if StorageUtil.HasIntValue(None, GetTraitsVersionKey())
        return StorageUtil.GetIntValue(None, GetTraitsVersionKey(), GetDefaultTraitsVersion())
    endif
    return GetDefaultTraitsVersion()
EndFunction

int Function GetSeed() global
    if StorageUtil.HasIntValue(None, GetSeedKey())
        return StorageUtil.GetIntValue(None, GetSeedKey())
    endif
    ; Fallback only: since D165 the seed is written at quest start and at every load
    ; (InitSeedAtStart), so a first access without it means neither event ran yet.
    return WriteSeedAndVersion("firstuse")
EndFunction

Function EnsureSeedAndVersion() global
    if !StorageUtil.HasIntValue(None, GetSeedKey())
        WriteSeedAndVersion("firstuse")
        return
    endif
    if !StorageUtil.HasIntValue(None, GetTraitsVersionKey())
        StorageUtil.SetIntValue(None, GetTraitsVersionKey(), GetDefaultTraitsVersion())
    endif
EndFunction

; Phase 13 E2 c2 (D165): the seed and the traits version are written at the START - the OnInit
; of quest 0x801 (Start Game Enabled) and every OnPlayerLoadGame - so every save made after the
; install already carries them, and loading an older save can no longer re-roll the traits of a
; follower nobody looked at yet. A seed already stored is never rewritten (D-37, D102); a save
; from before this fix gets one at its first load. asWhy: "oninit" or "load".
Function InitSeedAtStart(string asWhy) global
    if StorageUtil.HasIntValue(None, GetSeedKey())
        if !StorageUtil.HasIntValue(None, GetTraitsVersionKey())
            StorageUtil.SetIntValue(None, GetTraitsVersionKey(), GetDefaultTraitsVersion())
        endif
        return
    endif
    WriteSeedAndVersion(asWhy)
EndFunction

; The one writer of a new seed. Writes the version too when missing, and logs once per save
; (the line exists only when a value is written).
int Function WriteSeedAndVersion(string asWhy) global
    int s = Utility.RandomInt(1, 2147483647)
    if s == 0
        s = 91011
    endif
    StorageUtil.SetIntValue(None, GetSeedKey(), s)
    if !StorageUtil.HasIntValue(None, GetTraitsVersionKey())
        StorageUtil.SetIntValue(None, GetTraitsVersionKey(), GetDefaultTraitsVersion())
    endif
    Debug.Trace("RotM_Derive: seed init seed=" + s + " ver=" + GetTraitsVersion() + " why=" + asWhy)
    return s
EndFunction

; Housecarl detection via faction PlayerHousecarlFaction 0x000A2C8D (Skyrim.esm) - A-15/D012.
; A keyword does not mark a housecarl: JobHousecarl 0x0002CDBF exists only on Faleen (D011,
; measured), whereas the faction is exactly the 8 vanilla housecarls - 5 in Skyrim.esm
; (Whiterun/Solitude/Windhelm/Riften/Markarth) and 3 in HearthFires.esm (Falkreath/
; Hjaalmarch/Pale) - and nobody else, across the whole DEV load order.
Faction Function GetHousecarlFaction() global
    Form f = Game.GetFormFromFile(0x000A2C8D, "Skyrim.esm")
    return f as Faction
EndFunction

bool Function IsHousecarl(Actor akActor) global
    if akActor == None
        return false
    endif
    Faction fac = GetHousecarlFaction()
    if fac == None
        return false
    endif
    return akActor.IsInFaction(fac)
EndFunction

; whatItDoes / whereItBites lookup - mirror of RotM_Traits.json v1 (10 axes 20 poles)
; Canonical source: the traits config JSON in the source tree ; text copied without semantic change
; Pure ASCII - no accents in the literal (Papyrus default ascii)
string Function GetWhatItDoes(string poleId) global
    if poleId == "Ganancioso"
        return "loots everything, buys by value, guards what is expensive in a trade, keeps everything on exit"
    elseif poleId == "Desapegado"
        return "gives gifts, sells cheap, hands everything back"
    elseif poleId == "Honrado"
        return "leaves civilian corpses alone, disapproves of theft and murder"
    elseif poleId == "Oportunista"
        return "loots anyone, approves of the scam"
    elseif poleId == "Cauteloso"
        return "picks what protects, within their class; stocks potions and food; brews or buys their own potions"
    elseif poleId == "Temerario"
        return "picks what kills; trades defense for damage"
    elseif poleId == "Orgulhoso"
        return "reacts to orders, to being dismissed and to being passed over for another follower"
    elseif poleId == "Humilde"
        return "tolerates all of that"
    elseif poleId == "Leal"
        return "approval drops slowly and they never leave. Forced pole of a housecarl"
    elseif poleId == "Voluvel"
        return "drops fast, leaves early"
    elseif poleId == "Estudioso"
        return "varies skills; reads books; buys tomes and scrolls; enchants and experiments"
    elseif poleId == "Pratico"
        return "one weapon, for life"
    elseif poleId == "Sociavel"
        return "talks a lot, to the player and among followers"
    elseif poleId == "Arisco"
        return "stays quiet, and is bothered by those who talk too much"
    elseif poleId == "Glutao"
        return "eats and drinks more, complains early, spends on food"
    elseif poleId == "Frugal"
        return "endures, and saves"
    elseif poleId == "Exigente"
        return "only the best: sleeps at an inn, eats and drinks well, wants the best gear - and pays from their own purse"
    elseif poleId == "Flexivel"
        return "adapts to the situation"
    elseif poleId == "Corajoso"
        return "faces whatever is ahead; disapproves of fleeing, bribes and avoided fights"
    elseif poleId == "Covarde"
        return "falls back in a bad fight, keeps distance, hesitates to engage; more likely to leave after a near-death"
    endif
    return ""
EndFunction

; Player-facing English name of a pole (C2 E4). The id stays the internal identifier.
string Function GetPoleLabel(string poleId) global
    if poleId == "Ganancioso"
        return "Greedy"
    elseif poleId == "Desapegado"
        return "Detached"
    elseif poleId == "Honrado"
        return "Honorable"
    elseif poleId == "Oportunista"
        return "Opportunist"
    elseif poleId == "Cauteloso"
        return "Cautious"
    elseif poleId == "Temerario"
        return "Reckless"
    elseif poleId == "Orgulhoso"
        return "Proud"
    elseif poleId == "Humilde"
        return "Humble"
    elseif poleId == "Leal"
        return "Loyal"
    elseif poleId == "Voluvel"
        return "Fickle"
    elseif poleId == "Estudioso"
        return "Studious"
    elseif poleId == "Pratico"
        return "Practical"
    elseif poleId == "Sociavel"
        return "Sociable"
    elseif poleId == "Arisco"
        return "Aloof"
    elseif poleId == "Glutao"
        return "Gluttonous"
    elseif poleId == "Frugal"
        return "Frugal"
    elseif poleId == "Exigente"
        return "Demanding"
    elseif poleId == "Flexivel"
        return "Flexible"
    elseif poleId == "Corajoso"
        return "Brave"
    elseif poleId == "Covarde"
        return "Cowardly"
    endif
    return poleId
EndFunction

string Function GetWhereItBites(string poleId) global
    if poleId == "Ganancioso"
        return "autonomy, exit, trade"
    elseif poleId == "Desapegado"
        return "autonomy, exit"
    elseif poleId == "Honrado"
        return "approval, autonomy"
    elseif poleId == "Oportunista"
        return "approval, autonomy"
    elseif poleId == "Cauteloso"
        return "build, autonomy, needs"
    elseif poleId == "Temerario"
        return "build, autonomy"
    elseif poleId == "Orgulhoso"
        return "approval, trade"
    elseif poleId == "Humilde"
        return "approval"
    elseif poleId == "Leal"
        return "approval, exit"
    elseif poleId == "Voluvel"
        return "approval, exit"
    elseif poleId == "Estudioso"
        return "build, autonomy"
    elseif poleId == "Pratico"
        return "build, autonomy"
    elseif poleId == "Sociavel"
        return "approval between followers, how much they talk"
    elseif poleId == "Arisco"
        return "approval between followers"
    elseif poleId == "Glutao"
        return "needs, purse"
    elseif poleId == "Frugal"
        return "needs, purse"
    elseif poleId == "Exigente"
        return "buying autonomy, needs, approval"
    elseif poleId == "Flexivel"
        return "autonomy, needs"
    elseif poleId == "Corajoso"
        return "autonomy, approval, build"
    elseif poleId == "Covarde"
        return "autonomy, exit, build"
    endif
    return ""
EndFunction

; ---- E2: JSON helpers (no JsonUtil write - manual construction) ----

; Real JSON string escape (C2 E3, D047): backslash, quote, \n \r \t, and every other control
; character (below 0x20) becomes a space. Text from the game (actor, item and perk names)
; goes through here. A string with nothing to escape is returned untouched.
; The text is NEVER rebuilt character by character: GetNthChar/Substring answer from a
; case-insensitive cache (D018), so the only splices are at the characters that need escaping.
; Residual risk, declared: a name that holds a quote or a backslash is spliced with Substring
; and may come back with a different letter case.
string Function ReplaceAll(string s, string needle, string repl) global
    int at = StringUtil.Find(s, needle, 0)
    if at < 0
        return s
    endif
    int nlen = StringUtil.GetLength(needle)
    string out = ""
    int from = 0
    while at >= 0
        out += StringUtil.Substring(s, from, at - from) + repl
        from = at + nlen
        at = StringUtil.Find(s, needle, from)
    endWhile
    return out + StringUtil.Substring(s, from, 0)
EndFunction

bool Function HasControlChar(string s) global
    int n = StringUtil.GetLength(s)
    int i = 0
    while i < n
        if StringUtil.AsOrd(StringUtil.GetNthChar(s, i)) < 32
            return true
        endif
        i += 1
    endWhile
    return false
EndFunction

string Function EscapeJson(string s) global
    if s == ""
        return s
    endif
    string out = ReplaceAll(s, "\\", "\\\\")
    out = ReplaceAll(out, "\"", "\\\"")
    out = ReplaceAll(out, "\n", "\\n")
    out = ReplaceAll(out, StringUtil.AsChar(13), "\\r")
    out = ReplaceAll(out, "\t", "\\t")
    if HasControlChar(out)
        int c = 1
        while c < 32
            out = ReplaceAll(out, StringUtil.AsChar(c), " ")
            c += 1
        endWhile
    endif
    return out
EndFunction

; Build traits JSON array fragment: [{"id":"Leal","whatItDoes":"...","whereItBites":"..."},...]
string Function BuildTraitsJson(string[] poles) global
    ; no "poles == None": comparing an array with None is the D017 defect
    if poles.Length == 0
        return "[]"
    endif
    string out = "["
    int i = 0
    while i < poles.Length
        string pid = poles[i]
        string what = EscapeJson(GetWhatItDoes(pid))
        string where = EscapeJson(GetWhereItBites(pid))
        out += "{\"id\":\"" + pid + "\",\"label\":\"" + EscapeJson(GetPoleLabel(pid)) + "\",\"whatItDoes\":\"" + what + "\",\"whereItBites\":\"" + where + "\"}"
        if i < poles.Length - 1
            out += ","
        endif
        i += 1
    endWhile
    out += "]"
    return out
EndFunction

; ---- Phase 10b E1 - profiles per follower (D-3) ----
; Data file: Data/SKSE/Plugins/StorageUtilData/RotM_Profiles.json, read with JsonUtil (PapyrusUtil).
; JsonUtil parses the file once and keeps it in memory; each lookup walks "profiles" and stops
; at the first stableId match. A missing or unparsable file, an unknown pole id, or a filter that
; leaves fewer than 2 axes: the profile is ignored and the actor falls back to the general case
; (no filter), never an error. "No filter" is ONE element "" (RotM_Derive.FilterNone, D017).
string Function GetProfilesFile() global
    return "RotM_Profiles"
EndFunction

string Function GetProfilesSource() global
    return "RotM_Profiles.json"
EndFunction

; Elements of a string array at a JSON path; size 0 when the path is absent or not an array.
string[] Function ReadProfileList(string asFile, int aiIndex, string asKey) global
    string path = ".profiles[" + aiIndex + "]." + asKey
    if !JsonUtil.CanResolvePath(asFile, path)
        return Utility.CreateStringArray(0)
    endif
    if !JsonUtil.IsPathArray(asFile, path)
        return Utility.CreateStringArray(0)
    endif
    if JsonUtil.PathCount(asFile, path) <= 0
        return Utility.CreateStringArray(0)
    endif
    return JsonUtil.PathStringElements(asFile, path, "")
EndFunction

; Same list, but size 0 becomes the "no filter" array.
string[] Function ListOrNone(string[] list) global
    if list.Length == 0
        return RotM_Derive.FilterNone()
    endif
    return list
EndFunction

; true when every element is a known pole id.
bool Function AllPoleIds(string[] list) global
    int i = 0
    while i < list.Length
        if !RotM_Derive.IsPoleId(list[i])
            return false
        endif
        i += 1
    endWhile
    return true
EndFunction

; Index of the VALID profile of stableId inside "profiles"; -1 when there is none or it is ignored.
; abLog writes the observable line (one per resolution; GetPolesForActor passes true).
int Function ResolveProfileIndex(string asStableId, bool abLog) global
    if asStableId == ""
        return -1
    endif
    string f = GetProfilesFile()
    if !JsonUtil.JsonExists(f)
        if abLog
            Debug.Trace("RotM_Derive: profile none " + asStableId)
        endif
        return -1
    endif
    if !JsonUtil.IsGood(f)
        if abLog
            Debug.Trace("RotM_Derive: profile file invalid source=" + GetProfilesSource() + " errors=" + JsonUtil.GetErrors(f))
            Debug.Trace("RotM_Derive: profile none " + asStableId)
        endif
        return -1
    endif
    int n = JsonUtil.PathCount(f, ".profiles")
    int idx = -1
    int i = 0
    while i < n && idx < 0
        if JsonUtil.GetPathStringValue(f, ".profiles[" + i + "].stableId", "") == asStableId
            idx = i
        endif
        i += 1
    endWhile
    if idx < 0
        if abLog
            Debug.Trace("RotM_Derive: profile none " + asStableId)
        endif
        return -1
    endif
    ; D102: a profile only applies to a save whose traits version is >= its "since"
    ; (absent = 1). An older save keeps the draw it had before the profile existed.
    int since = JsonUtil.GetPathIntValue(f, ".profiles[" + idx + "].since", 1)
    int saveVer = GetTraitsVersion()
    if saveVer < since
        if abLog
            Debug.Trace("RotM_Derive: profile skipped " + asStableId + " since=" + since + " save=" + saveVer)
        endif
        return -1
    endif
    string[] allowed = ReadProfileList(f, idx, "allowed")
    string[] forbidden = ReadProfileList(f, idx, "forbidden")
    if !AllPoleIds(allowed) || !AllPoleIds(forbidden)
        if abLog
            Debug.Trace("RotM_Derive: profile ignored " + asStableId + " reason=unknown_pole source=" + GetProfilesSource())
            Debug.Trace("RotM_Derive: profile none " + asStableId)
        endif
        return -1
    endif
    int axes = RotM_Derive.CountAvailableAxes(ListOrNone(allowed), ListOrNone(forbidden))
    if axes < 2
        if abLog
            Debug.Trace("RotM_Derive: profile ignored " + asStableId + " reason=few_axes axes=" + axes + " source=" + GetProfilesSource())
            Debug.Trace("RotM_Derive: profile none " + asStableId)
        endif
        return -1
    endif
    if abLog
        Debug.Trace("RotM_Derive: profile " + asStableId + " allowed=" + allowed.Length + " forbidden=" + forbidden.Length + " source=" + GetProfilesSource())
    endif
    return idx
EndFunction

string[] Function GetAllowedAt(int aiIndex) global
    if aiIndex < 0
        return RotM_Derive.FilterNone()
    endif
    return ListOrNone(ReadProfileList(GetProfilesFile(), aiIndex, "allowed"))
EndFunction

string[] Function GetForbiddenAt(int aiIndex) global
    if aiIndex < 0
        return RotM_Derive.FilterNone()
    endif
    return ListOrNone(ReadProfileList(GetProfilesFile(), aiIndex, "forbidden"))
EndFunction

; Quiet lookups by stableId (no log line). GetPolesForActor resolves the index once instead.
string[] Function GetAllowedFor(string stableId) global
    return GetAllowedAt(ResolveProfileIndex(stableId, false))
EndFunction

string[] Function GetForbiddenFor(string stableId) global
    return GetForbiddenAt(ResolveProfileIndex(stableId, false))
EndFunction

; Derives poles for an actor using RotM_Derive + seed + version + housecarl + keyword
string[] Function GetPolesForActor(Actor akActor) global
    if akActor == None
        return Utility.CreateStringArray(0)
    endif
    if RotM_Derive.HasNoPersonality(akActor)
        return Utility.CreateStringArray(0)
    endif
    EnsureSeedAndVersion()
    int seed = GetSeed()
    int ver = GetTraitsVersion()
    bool isH = IsHousecarl(akActor)
    string sid = RotM_Derive.GetStableIdentity(akActor)
    int profileIdx = ResolveProfileIndex(sid, true)
    string[] allowed = GetAllowedAt(profileIdx)
    string[] forbidden = GetForbiddenAt(profileIdx)
    return RotM_Derive.DeriveForActor(akActor, seed, ver, isH, allowed, forbidden)
EndFunction

; Builds the full panel JSON (title + trait section). Each display re-reads the version and seed.
string Function BuildPanelJson(Actor akActor, string titleOverride, string subtitleOverride) global
    string title = "Rulers of the Mind"
    if titleOverride != ""
        title = titleOverride
    endif
    string subtitle = "--"
    if subtitleOverride != ""
        subtitle = subtitleOverride
    elseif akActor != None
        string nm = akActor.GetDisplayName()
        if nm == ""
            ActorBase ab = akActor.GetActorBase()
            if ab
                nm = ab.GetName()
            endif
        endif
        if nm != ""
            subtitle = nm
        endif
    endif

    string stableId = ""
    string fidHex = "0x00000000"
    bool isH = false
    bool hasNoPers = false
    string[] poles = Utility.CreateStringArray(0)
    if akActor != None
        stableId = RotM_Derive.GetStableIdentity(akActor)
        fidHex = stableId
        isH = IsHousecarl(akActor)
        hasNoPers = RotM_Derive.HasNoPersonality(akActor)
        if !hasNoPers
            poles = GetPolesForActor(akActor)
        endif
    endif

    string traitsJson = BuildTraitsJson(poles)
    string stableEsc = EscapeJson(stableId)
    string titleEsc = EscapeJson(title)
    string subtitleEsc = EscapeJson(subtitle)

    string isHStr = JsonBool(isH)
    string noPersStr = JsonBool(hasNoPers)
    int ver = GetTraitsVersion()
    int seed = GetSeed()

    ; traitsHidden true when the keyword is present -> section hidden
    string hiddenStr = JsonBool(hasNoPers)

    string json = "{\"title\":\"" + titleEsc + "\",\"subtitle\":\"" + subtitleEsc + "\",\"stableId\":\"" + stableEsc + "\",\"fid\":\"" + fidHex + "\",\"isHousecarl\"" + isHStr + ",\"hasNoPersonality\"" + noPersStr + ",\"traitsHidden\"" + hiddenStr + ",\"traitsVersion\":" + ver + ",\"seed\":" + seed + ",\"traits\":" + traitsJson + ",\"panelSize\":" + RotM_Config.GetPanelSizePct() + "}"
    ; Fase 11c E3 (D149): the page no longer shows ids, versions or seeds; they go to the log
    LogMsg("panel meta sid=" + stableId + " housecarl" + LogBool(isH) + " noPersonality" + LogBool(hasNoPers) + " traitsVersion=" + ver + " seed=" + seed + " traits=" + poles.Length)
    return json
EndFunction

; Shows the panel for an actor - shortcut that builds the JSON and calls ShowPanel
bool Function ShowTraitsPanel(Actor akActor, string titleOverride, string subtitleOverride) global
    string json = BuildPanelJson(akActor, titleOverride, subtitleOverride)
    LogMsg("ShowTraitsPanel stableId=" + RotM_Derive.GetStableIdentity(akActor) + " isHousecarl=" + IsHousecarl(akActor) + " hasNoPers=" + RotM_Derive.HasNoPersonality(akActor) + " jsonLen=" + StringUtil.GetLength(json))
    return ShowPanel(json)
EndFunction

; ==== Phase 3 E3 - trigger before recruiting + Follower Stats omission (D-26/A-16) ====
; Trigger: talking to an actor that is not yet IsFollower opens the same panel with the trait section.
; Omission: when the panel opens, detects Follower Stats via GetModByName /
; GetLightModByName / GetFormFromFile / IsPluginInstalled (no MCM). If present,
; omits health/magicka/stamina/level/skills -
; duplicated fields; where its data is context for ours, it stays.
; With no follower (akActor==None) shows empty without a crash; without Follower Stats shows everything.

string[] Function GetFollowerStatsCandidates() global
    string[] a = new string[4]
    a[0] = "FollowerStats.esp"
    a[1] = "Follower Stats.esp"
    a[2] = "FollowerStats.esl"
    a[3] = "Follower Stats.esl"
    return a
EndFunction

; Plugin presence detection, with the right sentinel test on all FOUR
; paths. MEASURED in a retest (2026-10-29): with FollowerStats.esp OUT of the
; profile, the log said
;   HasFollowerStats true via GetLightModByName FollowerStats.esp idx=65535
; - GetLightModByName returns 65535 (0xFFFF) for an absent plugin, and the old
; code tested `lidx != -1`: the sentinel passed as "present" and
; hasFollowerStats/omitStats came out TRUE. GetModByName returns 255 (0xFF).
; The index test is RotM_Derive.IsFullModIndexValid/IsLightModIndexValid:
; range [0, count), which covers 255, 65535, -1 and any other sentinel.
; GetFormFromFile is the only one of the four that writes Error: to the log when the
; file is missing (Error: File "<name>" does not exist or is not currently
; loaded - it was the HasNoPersonality defect), so it only runs after
; one of the three paths that do NOT log has confirmed presence; there it confirms
; FormID 0x000800 of the plugin and does not change the verdict.
bool Function HasFollowerStats() global
    string[] cands = GetFollowerStatsCandidates()
    int i = 0
    while i < cands.Length
        string cand = cands[i]
        if cand != ""
            bool present = false
            string via = ""
            int idx = Game.GetModByName(cand)
            if RotM_Derive.IsFullModIndexValid(idx)
                present = true
                via = "GetModByName idx=" + idx
            endif
            if !present
                int lidx = Game.GetLightModByName(cand)
                if RotM_Derive.IsLightModIndexValid(lidx)
                    present = true
                    via = "GetLightModByName idx=" + lidx
                endif
            endif
            if !present
                if Game.IsPluginInstalled(cand)
                    present = true
                    via = "IsPluginInstalled"
                endif
            endif
            if present
                Form f = Game.GetFormFromFile(0x00000800, cand)
                if f != None
                    via = via + " form=0x00000800"
                endif
                LogMsg("HasFollowerStats true via " + via + " " + cand)
                return true
            endif
        endif
        i += 1
    endWhile
    LogMsg("HasFollowerStats false")
    return false
EndFunction

bool Function ShouldOmitStats() global
    return HasFollowerStats()
EndFunction

; Safe actor value read (None -> 0.0)
float Function GetAVSafe(Actor akActor, string avName) global
    if akActor == None
        return 0.0
    endif
    return akActor.GetActorValue(avName)
EndFunction

int Function GetLevelSafe(Actor akActor) global
    if akActor == None
        return 0
    endif
    return akActor.GetLevel()
EndFunction

; Builds the stats JSON fragment; when omit==true returns the omit marker without values
; Shape: {"omit":true} or {"omit":false,"health":..,"magicka":..,"stamina":..,"level":..,"empty":bool}
string Function BuildStatsJson(Actor akActor, bool omit) global
    if akActor == None
        if omit
            return "{\"omit\":true,\"empty\":true}"
        endif
        return "{\"omit\":false,\"empty\":true,\"health\":0,\"magicka\":0,\"stamina\":0,\"level\":0}"
    endif
    if omit
        return "{\"omit\":true,\"empty\":false}"
    endif
    float h = GetAVSafe(akActor, "Health")
    float m = GetAVSafe(akActor, "Magicka")
    float s = GetAVSafe(akActor, "Stamina")
    int lvl = GetLevelSafe(akActor)
    return "{\"omit\":false,\"empty\":false,\"health\":" + h + ",\"magicka\":" + m + ",\"stamina\":" + s + ",\"level\":" + lvl + "}"
EndFunction

; ============================================================
; boolean token - ONE owner for the payload and another for the log
; ============================================================
; MEASURED in an in-game round: when the concatenated value is a Bool, Papyrus
; does NOT write `true`/`false` - it writes `TRUE` (true) and `False` (false), and the
; JSON comes out invalid for JSON.parse:
;   RotM_Exit: state ... greedy=TRUE ...                  (trace line)
;   "isHousecarl":False ... "hasFollowerStats":False ...  (panel payload)
;
; MEASURED in later rounds (two runs): the
; previous fix (Substring of "true"/"false") did NOT hold the case - `available=TRUE`,
; `hasStats=False` and `"isHousecarl":False` kept coming out, and the SAME payload carried
; `"exit":{"greedy":false` and `{"omit":false,...}` in lowercase. The INSTALLED .psc explains it
; (StringUtil.psc l. 3-13): the Papyrus string is a BSFixedString in a
; CASE-INSENSITIVE cache and "which version is used depends on which was found first";
; GetNthChar/AsChar/Substring return BSFixedString and fall into the same cache. That is:
; a short word the engine already interned (the Bool becomes TRUE/False) comes back with ITS case.
;
; The solution (D031) is what the SAME payload proves: a string whose case is the source's is the
; LONG literal that nobody else interns (`{"omit":false,...}` and
; `"needs":{"enabled":true,...}` come out lowercase). So the token comes out as a literal FRAGMENT
; with the separator attached - never the bare word, never rebuilt by Substring
; (the Substring return is a BSFixedString and falls into the same cache). `JsonBool` serves the
; payload (`"key"` + `:true`), `LogBool` serves the trace line (`greedy` + `=true`).
; Payload and log keep the SAME token; a number (1/0) is not used because the verifier and the
; panel match `true`/`false` and because the `needs` section already comes out as a literal.
string Function JsonBool(bool abValue) global
    if abValue
        return ":true"
    endif
    return ":false"
EndFunction

string Function LogBool(bool abValue) global
    if abValue
        return "=true"
    endif
    return "=false"
EndFunction

; BuildPanelJson extended with omission/stats/empty and hasFollowerStats.
; Reuses the base BuildPanelJson and injects additional keys before the final '}'.
string Function BuildPanelJsonE3(Actor akActor, string titleOverride, string subtitleOverride) global
    string baseJson = BuildPanelJson(akActor, titleOverride, subtitleOverride)
    bool hasStats = HasFollowerStats()
    bool omit = hasStats
    string hasStr = JsonBool(hasStats)
    string omitStr = JsonBool(omit)
    bool empty = (akActor == None)
    string emptyStr = JsonBool(empty)
    string statsFrag = BuildStatsJson(akActor, omit)
    ; injects before the final }: , "hasFollowerStats":bool,"omitStats":bool,"empty":bool,"stats":{...}
    int len = StringUtil.GetLength(baseJson)
    string inner = StringUtil.Substring(baseJson, 0, len - 1)
    string ext = inner + ",\"hasFollowerStats\"" + hasStr + ",\"omitStats\"" + omitStr + ",\"empty\"" + emptyStr + ",\"stats\":" + statsFrag + "}"
    LogMsg("BuildPanelJsonE3 ak" + LogBool(empty) + " hasStats" + LogBool(hasStats) + " omit" + LogBool(omit))
    return ext
EndFunction

; ==== Phase 6 E3 - build and craft section in the panel (D-16/D-26) ====
; Adds the section WITHOUT redoing E1/E2/E3. What Follower Stats already shows
; (health, magicka, stamina, level, skills) remains omitted by ShouldOmitStats;
; the new section brings only what is ours: class (from the record), criterion of the pole in
; short text, planned perks with the role of each, cap, and what the follower
; crafted (RotM_Craft). No field duplicated from the neighbor (D-26).
string Function BuildPanelJsonE4(Actor akActor, string titleOverride, string subtitleOverride) global
    string baseJson = BuildPanelJsonE3(akActor, titleOverride, subtitleOverride)
    string buildFrag = RotM_Build.BuildSectionJson(akActor)
    string craftFrag = RotM_Craft.BuildCraftSectionJson(akActor)
    string exitFrag = RotM_Exit.BuildExitSectionJson(akActor)
    ; Phase 8 E4 (D-13/D008): needs. Without survival the section comes out {"enabled":false} and
    ; no hunger/thirst/sleep number is computed (the module is inert).
    string needsFrag = RotM_Needs.BuildNeedsSectionJson(akActor)
    ; Phase 9 E1: the study section ({"active":false} when there is none)
    string studyFrag = RotM_Study.BuildStudySectionJson(akActor)
    ; Phase 10 E1 (D-40): taste and aversion, shown before and after recruiting (D-2)
    string tasteFrag = RotM_Taste.BuildTasteSectionJson(akActor)
    ; Phase 12c E2 (D152, D153): the band and the last 5 causes, never a number
    string approvalFrag = RotM_Relation.BuildApprovalSectionJson(akActor)
    ; Phase 14 E5 (D195): one line with the Serana Dialogue Add-On state ("" when it does not apply)
    string sdaLine = RotM_Exit.BuildSDALine(akActor)
    ; Phase 15 E1 (D219): a Romantasy Lover or Spouse uses the same line of the panel.
    if sdaLine == ""
        sdaLine = RotM_Exit.BuildRomantasyLine(akActor)
    endif
    int len = StringUtil.GetLength(baseJson)
    string inner = StringUtil.Substring(baseJson, 0, len - 1)
    string ext = inner + ",\"build\":" + buildFrag + ",\"craft\":" + craftFrag + ",\"exit\":" + exitFrag + ",\"needs\":" + needsFrag + ",\"study\":" + studyFrag + ",\"taste\":" + tasteFrag + ",\"approval\":" + approvalFrag + ",\"sda\":\"" + EscapeJson(sdaLine) + "\"}"
    LogMsg("BuildPanelJsonE4 jsonLen=" + StringUtil.GetLength(ext))
    return ext
EndFunction

; Main trigger: open the panel for an actor (None shows empty without a crash).
; Used by the Lodestone hotkey/command and by dialogue/activation before recruiting.
bool Function TryOpenForActor(Actor akActor) global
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
    bool hasStats = HasFollowerStats()
    LogMsg("TryOpenForActor ak=" + name + " hasStats" + LogBool(hasStats))
    string openSid = "none"
    if akActor != None
        openSid = RotM_Derive.GetStableIdentity(akActor)
    endif
    StorageUtil.SetStringValue(None, GetKeyOpenSid(), openSid)
    ResetTiming("direct")
    MarkTime("t0")
    string payload = BuildPanelJsonE4(akActor, "", "")
    MarkTime("built")
    StorageUtil.SetIntValue(None, GetKeyT("buildms"), MsSince("t0", "built"))
    bool ok = ShowPanel(payload)
    string okStr = LogBool(ok)
    LogMsg("TryOpenForActor result ok" + okStr + " ak=" + name)
    return ok
EndFunction

bool Function TryOpenForCrosshair() global
    ObjectReference refr = Game.GetCurrentCrosshairRef()
    Actor ak = refr as Actor
    string kind = "None"
    if ak
        kind = "Actor"
    elseif refr
        kind = "Ref"
    endif
    LogMsg("TryOpenForCrosshair kind=" + kind)
    return TryOpenForActor(ak)
EndFunction

bool Function TryOpenForDialogue(Actor akSpeaker) global
    string name = "None"
    if akSpeaker
        name = akSpeaker.GetDisplayName()
    endif
    LogMsg("TryOpenForDialogue speaker=" + name)
    return TryOpenForActor(akSpeaker)
EndFunction

; C3 E0 (D051). The INFO fragment (TIF__RotM_OpenPanel) runs while the Dialogue Menu is still
; open, so it does NOT open the panel itself: it sends this mod event, and the player alias
; (RotM_ExitPlayerAlias.OnOpenForDialogue) waits for the menu to close and then calls
; TryOpenForDialogue. Weak evidence only that a view can be shown over the Dialogue Menu
; (inference, not measured): waiting is the cautious order.
string Function GetDialogueEvent() global
    return "RotM_OpenForDialogue"
EndFunction

Function RequestOpenForDialogue(Actor akSpeaker) global
    string name = "None"
    if akSpeaker
        name = akSpeaker.GetDisplayName()
    endif
    ; D140: forget the last open's JSON and mark, then start the builder and the opener.
    StorageUtil.SetStringValue(None, GetKeyBuiltJson(), "")
    StorageUtil.SetIntValue(None, GetKeyLoadingShown(), 0)
    StorageUtil.SetIntValue(None, GetKeyT("buildms"), -1)
    ResetTiming("dialogue")
    MarkTime("req")
    int hb = ModEvent.Create(GetBuildEvent())
    bool sentBuild = false
    if hb
        ModEvent.PushForm(hb, akSpeaker)
        sentBuild = ModEvent.Send(hb)
    endif
    int handle = ModEvent.Create(GetDialogueEvent())
    if handle
        ModEvent.PushForm(handle, akSpeaker)
        bool sent = ModEvent.Send(handle)
        LogMsg("RequestOpenForDialogue speaker=" + name + " sent" + LogBool(sent) + " build" + LogBool(sentBuild))
    else
        LogMsg("RequestOpenForDialogue speaker=" + name + " ModEvent.Create failed")
    endif
EndFunction

; D140, builder thread (RotM_BuildForDialogue): runs while the Dialogue Menu is still open.
Function BuildForDialogue(Actor akSpeaker) global
    float t = Utility.GetCurrentRealTime()
    if akSpeaker != None
        StorageUtil.SetStringValue(None, GetKeyOpenSid(), RotM_Derive.GetStableIdentity(akSpeaker))
    else
        StorageUtil.SetStringValue(None, GetKeyOpenSid(), "none")
    endif
    string json = BuildPanelJsonE4(akSpeaker, "", "")
    StorageUtil.SetIntValue(None, GetKeyT("buildms"), ((Utility.GetCurrentRealTime() - t) * 1000.0) as int)
    StorageUtil.SetStringValue(None, GetKeyBuiltJson(), json)
    bool loading = StorageUtil.GetIntValue(None, GetKeyLoadingShown(), 0) == 1
    LogMsg("BuildForDialogue done ms=" + StorageUtil.GetIntValue(None, GetKeyT("buildms"), -1) + " loadingShown" + LogBool(loading))
    if loading
        FillLoaded(json)
    endif
EndFunction

; D140, opener thread (RotM_OpenForDialogue, after the Dialogue Menu closed).
bool Function OpenAfterDialogue(Actor akSpeaker) global
    MarkTime("t0")
    StorageUtil.SetIntValue(None, GetKeyLoadingShown(), 1)
    string json = StorageUtil.GetStringValue(None, GetKeyBuiltJson(), "")
    bool loading = (json == "")
    if loading
        json = BuildLoadingJson(akSpeaker)
    else
        StorageUtil.SetIntValue(None, GetKeyLoadingShown(), 0)
    endif
    LogMsg("OpenAfterDialogue loading" + LogBool(loading))
    return ShowPanel(json)
EndFunction

; Phase 14 E6 (D199): FillLoaded's wait, in 0.1 s steps (25 s).
int Function GetFillWaitMax() global
    return 250
EndFunction

; D140: the loading view is up (or on its way); replace its content when the open has finished.
; Phase 14 E6 (D199): the wait covers ContinueOpen's own wait for a Dialogue Menu (~10 s, D141)
; and ends early only when the open failed (0) or the panel closed; before, it gave up after 5 s
; while the open was still in progress and the loading line stayed.
Function FillLoaded(string asJson) global
    int n = 0
    int result = StorageUtil.GetIntValue(None, GetKeyOpenResult(), -1)
    while result != 1 && result != 0 && StorageUtil.GetIntValue(None, GetKeyClosed(), 0) != 1 && n < GetFillWaitMax()
        Utility.WaitMenuMode(0.1)
        n += 1
        result = StorageUtil.GetIntValue(None, GetKeyOpenResult(), -1)
    endwhile
    if result != 1
        string why = "timeout"
        if result == 0
            why = "open_failed"
        elseif StorageUtil.GetIntValue(None, GetKeyClosed(), 0) == 1
            why = "closed"
        endif
        LogMsg("FillLoaded gave up reason=" + why + " result=" + result + " waits=" + n + " jsonLen=" + StringUtil.GetLength(asJson))
        return
    endif
    StorageUtil.SetIntValue(None, GetKeyLoadingShown(), 0)
    bool called = Lodestone.WebUICall(GetViewId(), "RotMPanelUpdate", asJson)
    LogMsg("FillLoaded WebUICall ok" + LogBool(called) + " waits=" + n + " jsonLen=" + StringUtil.GetLength(asJson))
    if called
        EmitTiming(true)
    endif
EndFunction

; Phase 14 E6 (D199): the page gave up on the loading line (time limit or a bad payload); this line
; says where the open stood: the build (ms, -1 = not finished), the open result (1 done, 2 in
; progress, 0 failed, -1 not taken) and the built JSON's length (0 = not built).
Function TraceLoadingStuck(string asWhy) global
    int buildms = StorageUtil.GetIntValue(None, GetKeyT("buildms"), -1)
    int result = StorageUtil.GetIntValue(None, GetKeyOpenResult(), -1)
    int loadingShown = StorageUtil.GetIntValue(None, GetKeyLoadingShown(), 0)
    int builtLen = StringUtil.GetLength(StorageUtil.GetStringValue(None, GetKeyBuiltJson(), ""))
    Debug.Trace("RotM_Panel: loading stuck why=" + asWhy + " buildms=" + buildms + " openResult=" + result + " loadingShown=" + loadingShown + " builtLen=" + builtLen)
EndFunction

Function TraceTrigger(Actor akActor, string tag) global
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
    bool hasStats = HasFollowerStats()
    LogMsg("TraceTrigger tag=" + tag + " ak=" + name + " hasStats" + LogBool(hasStats))
    bool ok = TryOpenForActor(akActor)
    string okStr = LogBool(ok)
    LogMsg("TraceTrigger result ok" + okStr + " tag=" + tag)
EndFunction

; ---- helpers ----

bool Function IsAvailable() global
    return Lodestone.WebUIAvailable()
EndFunction

string Function GetBackendName() global
    return Lodestone.WebUIGetBackend()
EndFunction

int Function GetViewState() global
    return Lodestone.WebUIGetViewState(GetViewId())
EndFunction

bool Function IsReadyGlobal() global
    return Lodestone.WebUIIsViewReady(GetViewId())
EndFunction

bool Function IsVisibleGlobal() global
    return Lodestone.WebUIIsViewVisible(GetViewId())
EndFunction

Function LogMsg(string msg) global
    if !RotM_Config.IsLogOn()
        return
    endif
    string backend = Lodestone.WebUIGetBackend()
    int viewState = Lodestone.WebUIGetViewState(GetViewId())
    bool avail = Lodestone.WebUIAvailable()
    Debug.Trace("RotM_Panel: " + msg + " backend=" + backend + " viewState=" + viewState + " available" + LogBool(avail))
EndFunction

; ---- open / ready / focus / close (C2 E2, D046) ----
; Open is a chain across events, because the view is built on the game thread and the page only
; runs once it is shown:
;   ShowPanel          create the view; if it is already ready, ContinueOpen right away
;   LodestoneWebUIViewReady (received by RotM_ExitPlayerAlias) -> ContinueOpen
;   ContinueOpen       register the page listeners, WebUICall the payload, WebUIShow
;   RotMPanelReady     the PAGE says it drew (only proof it is our page, not an error page)
;                      -> OnPageReady -> WebUIFocusView
;   RotMPanelClose     the page's Close button -> ClosePanel: release focus, hide
; Returns true when the open was accepted (the panel is on screen only after ContinueOpen).
bool Function ShowPanel(string json) global
    if !Lodestone.WebUIAvailable()
        LogMsg("ShowPanel skipped - no backend")
        return false
    endif
    int ver = Lodestone.GetVersion()
    if ver < GetMinLodestoneVersion()
        LogMsg("ShowPanel skipped - Lodestone too old version=" + ver + " need=" + GetMinLodestoneVersion())
        return false
    endif
    string viewId = GetViewId()
    StorageUtil.SetIntValue(None, GetKeyOpenResult(), -1)
    StorageUtil.SetStringValue(None, GetKeyPendingJson(), json)
    ; D151: from here to ClosePanel, a Dialogue Menu that opens closes the panel.
    StorageUtil.SetIntValue(None, GetKeyClosed(), 0)
    WatchDialogue(true)
    bool created = Lodestone.WebUICreateView(viewId, GetViewPath())
    MarkTime("create")
    LogMsg("WebUICreateView id=" + viewId + " path=" + GetViewPath() + " accepted" + LogBool(created))
    if !created
        return false
    endif
    ; D251: the console and pausing menus hide the panel until they close. The capability exists
    ; since 1.18.0, below the 1.22.0 floor, so it needs no version guard of its own.
    if Lodestone.WebUIHasCapability("hide-under-menus")
        LogMsg("hide-under-menus on" + LogBool(Lodestone.WebUIHideUnderMenus(viewId)))
    else
        LogMsg("hide-under-menus unavailable")
    endif
    bool ready = Lodestone.WebUIIsViewReady(viewId)
    LogMsg("open id=" + StorageUtil.GetStringValue(None, GetKeyOpenSid(), "none") + " ready" + LogBool(ready))
    if ready
        bool continued = ContinueOpen()
        if !continued
            ; The view-ready handler took the pending payload first and may still be in the middle
            ; of it (Papyrus interleaves the two threads at native calls). Stored result: 1 done,
            ; 2 taken and in progress, -1 taken before it could mark itself, 0 failed. Only a
            ; recorded failure (0) is false.
            int stored = StorageUtil.GetIntValue(None, GetKeyOpenResult(), -1)
            LogMsg("ShowPanel continued elsewhere result=" + stored)
            return stored != 0
        endif
        return true
    endif
    return true
EndFunction

; Called when the view is ready: from ShowPanel (view already built) or from the
; LodestoneWebUIViewReady handler. A second call with nothing pending does nothing.
bool Function ContinueOpen() global
    string viewId = GetViewId()
    string json = StorageUtil.GetStringValue(None, GetKeyPendingJson(), "")
    if json == ""
        LogMsg("ContinueOpen nothing pending")
        return false
    endif
    ; Mark the open as taken BEFORE clearing the payload, so a second ContinueOpen that finds
    ; nothing pending always finds the mark too (never the stale -1 as a false negative).
    StorageUtil.SetIntValue(None, GetKeyOpenResult(), 2)
    StorageUtil.SetStringValue(None, GetKeyPendingJson(), "")
    bool regClose = Lodestone.WebUIRegisterListener(viewId, GetCloseJs(), GetCloseEvent())
    bool regReady = Lodestone.WebUIRegisterListener(viewId, GetReadyJs(), GetReadyEvent())
    bool regLog = Lodestone.WebUIRegisterListener(viewId, GetLogJs(), GetLogEvent())
    LogMsg("WebUIRegisterListener close" + LogBool(regClose) + " ready" + LogBool(regReady) + " log" + LogBool(regLog))
    bool called = Lodestone.WebUICall(viewId, "RotMPanelUpdate", json)
    LogMsg("WebUICall RotMPanelUpdate ok" + LogBool(called) + " jsonLen=" + StringUtil.GetLength(json))
    ; D141: a Dialogue Menu reopened since the request (the next conversation) keeps the view hidden
    ; until it closes; still open after ~10 s, the open is dropped.
    if !WaitDialogueClosed(50)
        LogMsg("WebUIShow refused - Dialogue Menu open")
        StorageUtil.SetIntValue(None, GetKeyOpenResult(), 0)
        return false
    endif
    bool shown = Lodestone.WebUIShow(viewId)
    MarkTime("show")
    LogMsg("WebUIShow ok" + LogBool(shown) + " json=" + json)
    bool opened = called && shown
    if opened
        StorageUtil.SetIntValue(None, GetKeyOpenResult(), 1)
        if !IsLoadingJson(json)
            EmitTiming(false)
        endif
        ; D151: a Dialogue Menu that opened between the wait and the show (its OnMenuOpen saw the
        ; open still in progress) closes the panel here.
        if UI.IsMenuOpen(GetDialogueMenu())
            LogMsg("close reason=dialogue after show")
            ClosePanelFor("dialogue")
        endif
    else
        StorageUtil.SetIntValue(None, GetKeyOpenResult(), 0)
    endif
    return opened
EndFunction

; The page drew (RotMPanelReady): only now ask for the mouse and keyboard.
Function OnPageReady() global
    string viewId = GetViewId()
    ; D151: closed since the open (Close button, or a Dialogue Menu over it): the page signals after
    ; every update, and that signal must not bring the panel back.
    if StorageUtil.GetIntValue(None, GetKeyClosed(), 0) == 1
        LogMsg("page ready after close - no show, no focus")
        return
    endif
    if !Lodestone.WebUIIsViewVisible(viewId)
        ; The page signals after its first draw, which can be before ContinueOpen's WebUIShow
        ; takes effect. The open was asked for, so show it here rather than skip the focus -
        ; unless a Dialogue Menu is open (D141): ContinueOpen shows it when that closes.
        if UI.IsMenuOpen("Dialogue Menu")
            LogMsg("page ready but Dialogue Menu open - no show, no focus")
            return
        endif
        bool shownNow = Lodestone.WebUIShow(viewId)
        LogMsg("page ready but view hidden - WebUIShow" + LogBool(shownNow))
        if !shownNow
            return
        endif
    endif
    ; D151: a Dialogue Menu opened between the show and the focus (E pressed): close, do not focus.
    if UI.IsMenuOpen(GetDialogueMenu())
        LogMsg("close reason=dialogue before focus")
        ClosePanelFor("dialogue")
        return
    endif
    bool asked = Lodestone.WebUIFocusView(viewId)
    LogMsg("WebUIFocusView accepted" + LogBool(asked) + " focused" + LogBool(Lodestone.WebUIIsViewFocused(viewId)))
EndFunction

; The Close button: give the mouse and keyboard back, then hide.
Function ClosePanel() global
    ClosePanelFor("button")
EndFunction

; asReason: button (the page's Close) or dialogue (D151). The line keeps the earlier prefix
; `close id=<sid> hidden=<b> focusReleased=<b>` and adds the reason at the end.
Function ClosePanelFor(string asReason) global
    string viewId = GetViewId()
    string sid = StorageUtil.GetStringValue(None, GetKeyOpenSid(), "none")
    StorageUtil.SetIntValue(None, GetKeyClosed(), 1)
    bool released = Lodestone.WebUIClearFocus(viewId)
    bool hidden = Lodestone.WebUIHide(viewId)
    LogMsg("close id=" + sid + " hidden" + LogBool(hidden) + " focusReleased" + LogBool(released) + " reason=" + asReason)
    WatchDialogue(false)
EndFunction

; Hide panel without destroying it. Safe to call when no backend or view not visible.
bool Function HidePanel() global
    string viewId = GetViewId()
    bool hidden = Lodestone.WebUIHide(viewId)
    string hs = LogBool(hidden)
    LogMsg("WebUIHide ok" + hs)
    return hidden
EndFunction

; Destroy view and free listeners. Use on game load if recreating from scratch.
bool Function DestroyPanel() global
    string viewId = GetViewId()
    bool destroyed = Lodestone.WebUIDestroyView(viewId)
    string ds = LogBool(destroyed)
    LogMsg("WebUIDestroyView ok" + ds)
    return destroyed
EndFunction

; Convenience for Papyrus.0.log filtering: open with hello payload, log backend.
Function TraceOpen(string tag, string json) global
    string backend = Lodestone.WebUIGetBackend()
    LogMsg("TraceOpen tag=" + tag + " backend=" + backend)
    bool ok = ShowPanel(json)
    string okStr = LogBool(ok)
    LogMsg("TraceOpen result ok" + okStr + " tag=" + tag)
EndFunction

Function TraceClose(string tag) global
    LogMsg("TraceClose tag=" + tag)
    bool ok = HidePanel()
    string okStr = LogBool(ok)
    LogMsg("TraceClose result ok" + okStr + " tag=" + tag)
EndFunction

; The mod events (LodestoneWebUIViewReady, RotMPanelReady, RotMPanelClose, RotMPanelLog) are
; received by RotM_ExitPlayerAlias, the only script with an instance that lives with the save;
; this Hidden script has none. They are registered at OnInit and OnPlayerLoadGame.
