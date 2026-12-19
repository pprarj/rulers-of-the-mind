Scriptname RotM_Derive Hidden
; Rulers of the Mind - Phase 1 - pure trait derivation
; trait = f(hash(stable identity, seed, version)) -> 2-3 poles, never the same axis
; Stable identity = pluginName + ":" + localFormID of the ActorBase (survives reordering and ESL)
; Hash = (h * 31 + c) & 0x7FFFFFFF, ASCII only, deterministic, with a Python mirror
; D018: c is folded to UPPERCASE (a-z -> A-Z) because Papyrus GetNthChar
; returns the case from the engine's case-insensitive cache; see HashString.
; D-1 D-29 D-30 D-36 D-37 D-41

; Returns stable identity "PluginName:localID" for the actor's base.
; Uses plugin name + local FormID, not raw FormID, so reordering load order does not change it.
; For ESL (high byte 0xFE): local = low 12 bits, light index = bits 12..23
string Function GetStableIdentity(Actor akActor) global
    if akActor == None
        return ""
    endif
    ActorBase akBase = akActor.GetActorBase()
    if akBase == None
        return ""
    endif
    int fid = akBase.GetFormID()
    int hi = Math.RightShift(fid, 24)
    if hi == 0xFE
        int lightIdx = Math.LogicalAnd(Math.RightShift(fid, 12), 0xFFF)
        int local = Math.LogicalAnd(fid, 0xFFF)
        string modName = Game.GetLightModName(lightIdx)
        if modName == ""
            modName = Game.GetModName(hi)
        endif
        return modName + ":" + local
    else
        int local = Math.LogicalAnd(fid, 0x00FFFFFF)
        string modName = Game.GetModName(hi)
        return modName + ":" + local
    endif
EndFunction

; Pure hash over ASCII string, 31-bit positive. Mirrors Python.
; D018: in Skyrim the string is a case-insensitive BSFixedString, and StringUtil.GetNthChar
; returns the character from a ONE-character cache - the case is the one that was registered
; first in the session (measured 2026-10-29: UPPERCASE; the comment in the installed
; StringUtil.psc records the same thing). Without normalizing, the same stableId would have two
; hashes (and two traits) depending on load order. The ASCII lowercase ->
; uppercase fold below is what makes the hash deterministic; the Python mirror does the same
; (hash_string).
int Function HashString(string s) global
    int h = 0
    int len = StringUtil.GetLength(s)
    int i = 0
    while i < len
        string ch = StringUtil.GetNthChar(s, i)
        int c = StringUtil.AsOrd(ch)
        if c >= 97 && c <= 122
            c -= 32
        endif
        h = Math.LogicalAnd(h * 31 + c, 0x7FFFFFFF)
        i += 1
    endWhile
    return h
EndFunction

; Hash of stableId + "|" + seed + "|" + version
int Function HashIdentity(string stableId, int seed, int version) global
    string s = stableId + "|" + seed + "|" + version
    return HashString(s)
EndFunction

; Returns 2 or 3
int Function GetTraitCount(int hash) global
    return 2 + Math.LogicalAnd(hash, 1)
EndFunction

; Returns array of pole ids (e.g. "Ganancioso") derived from stableId/seed/version.
; filters: if allowed not empty, only those poles may appear; forbidden removes poles; never picks two from same axis.
; Pure: no keyword, no housecarl logic here. Use DeriveWithHousecarl for D-22.
string[] Function DeriveTraits(string stableId, int seed, int version, string[] allowed, string[] forbidden) global
    if stableId == ""
        return Utility.CreateStringArray(0)
    endif
    int h = HashIdentity(stableId, seed, version)
    int count = GetTraitCount(h)
    ; Build pool of 20 poles grouped by axis index 0..9, each axis has 2 poles
    ; Axis 1:0 Ganancioso(0) Desapegado(1) 2: Honrado Oportunista ... 10: Corajoso Covarde
    string[] allPoles = new string[20]
    allPoles[0] = "Ganancioso"
    allPoles[1] = "Desapegado"
    allPoles[2] = "Honrado"
    allPoles[3] = "Oportunista"
    allPoles[4] = "Cauteloso"
    allPoles[5] = "Temerario"
    allPoles[6] = "Orgulhoso"
    allPoles[7] = "Humilde"
    allPoles[8] = "Leal"
    allPoles[9] = "Voluvel"
    allPoles[10] = "Estudioso"
    allPoles[11] = "Pratico"
    allPoles[12] = "Sociavel"
    allPoles[13] = "Arisco"
    allPoles[14] = "Glutao"
    allPoles[15] = "Frugal"
    allPoles[16] = "Exigente"
    allPoles[17] = "Flexivel"
    allPoles[18] = "Corajoso"
    allPoles[19] = "Covarde"

    ; Filter by allowed/forbidden at pole level
    ; If allowed is non-empty, a pole must be in allowed; if forbidden contains it, skip.
    ; D017: in Papyrus comparing an array with None ("allowed != None") throws
    ; "Cannot cast from None to String[]" and aborts the function. "No filter" is an
    ; array of ONE element "" (FilterNone), never a size-0 array.
    bool hasAllow = false
    if allowed.Length > 0
        if allowed[0] != ""
            hasAllow = true
        endif
    endif
    bool hasForbid = false
    if forbidden.Length > 0
        if forbidden[0] != ""
            hasForbid = true
        endif
    endif

    ; Track which axes are still available (indices 0..9)
    int[] availAxes = Utility.CreateIntArray(10)
    int availCount = 0
    int ax = 0
    while ax < 10
        ; check if this axis has at least one pole not forbidden and (if allow) allowed
        bool axisHasCandidate = false
        int p = 0
        while p < 2
            int poleIdx = ax * 2 + p
            string pole = allPoles[poleIdx]
            bool inAllow = !hasAllow
            if hasAllow
                int k = 0
                while k < allowed.Length
                    if allowed[k] == pole
                        inAllow = true
                    endif
                    k += 1
                endWhile
            endif
            bool inForbid = false
            if hasForbid
                int k = 0
                while k < forbidden.Length
                    if forbidden[k] == pole
                        inForbid = true
                    endif
                    k += 1
                endWhile
            endif
            if inAllow && !inForbid
                axisHasCandidate = true
            endif
            p += 1
        endWhile
        if axisHasCandidate
            availAxes[availCount] = ax
            availCount += 1
        endif
        ax += 1
    endWhile

    if availCount < count
        count = availCount
    endif
    if count <= 0
        Debug.Trace("RotM_Derive: " + stableId + " seed=" + seed + " ver=" + version + " count=0 avail=" + availCount + " poles=none")
        return Utility.CreateStringArray(0)
    endif

    string[] result = Utility.CreateStringArray(count)
    int cur = h
    ; advance once so count bit does not bias first pick
    cur = Math.LogicalAnd(cur * 1664525 + 1013904223, 0x7FFFFFFF)
    int picked = 0
    while picked < count
        int r = availCount - picked
        ; remaining available axes are in availAxes[0 .. availCount-1] but first 'picked' have been swapped out
        ; Simple: pick index in remaining window [picked, availCount-1] via modulo
        int pickIdx = picked + (cur % r)
        ; swap
        int tmp = availAxes[picked]
        availAxes[picked] = availAxes[pickIdx]
        availAxes[pickIdx] = tmp
        int chosenAxis = availAxes[picked]
        ; choose side 0 or 1, respecting filter
        int side = Math.LogicalAnd(Math.RightShift(cur, 16), 1)
        ; if chosen side is filtered out, flip
        int candA = chosenAxis * 2 + side
        int candB = chosenAxis * 2 + (1 - side)
        string poleA = allPoles[candA]
        string poleB = allPoles[candB]
        bool aOk = true
        bool bOk = true
        if hasAllow
            aOk = false
            bOk = false
            int k = 0
            while k < allowed.Length
                if allowed[k] == poleA
                    aOk = true
                endif
                if allowed[k] == poleB
                    bOk = true
                endif
                k += 1
            endWhile
        endif
        if hasForbid
            int k = 0
            while k < forbidden.Length
                if forbidden[k] == poleA
                    aOk = false
                endif
                if forbidden[k] == poleB
                    bOk = false
                endif
                k += 1
            endWhile
        endif
        string chosenPole
        if aOk
            chosenPole = poleA
        elseif bOk
            chosenPole = poleB
        else
            ; should not happen because axisHasCandidate guaranteed one, but fallback
            chosenPole = poleA
        endif
        result[picked] = chosenPole
        cur = Math.LogicalAnd(cur * 1664525 + 1013904223, 0x7FFFFFFF)
        picked += 1
    endWhile
    ; Observable derivation line (D015): the criterion compares THESE poles with the
    ; Python mirror. Without it, the actor did not derive.
    Debug.Trace("RotM_Derive: " + stableId + " seed=" + seed + " ver=" + version + " count=" + count + " avail=" + availCount + " poles=" + JoinPoles(result))
    return result
EndFunction

; "No filter" for allowed/forbidden: ONE element "" (D017). Never a
; size-0 array and never None - comparing an array with None in Papyrus throws an error.
string[] Function FilterNone() global
    string[] t = Utility.CreateStringArray(1)
    t[0] = ""
    return t
EndFunction

; ---- Phase 10b E1 - profile guard (D-3) ----
; The 20 pole ids in table order (same order as DeriveTraits; the Python parity script checks it).
string[] Function GetPoleIds() global
    string[] t = new string[20]
    t[0] = "Ganancioso"
    t[1] = "Desapegado"
    t[2] = "Honrado"
    t[3] = "Oportunista"
    t[4] = "Cauteloso"
    t[5] = "Temerario"
    t[6] = "Orgulhoso"
    t[7] = "Humilde"
    t[8] = "Leal"
    t[9] = "Voluvel"
    t[10] = "Estudioso"
    t[11] = "Pratico"
    t[12] = "Sociavel"
    t[13] = "Arisco"
    t[14] = "Glutao"
    t[15] = "Frugal"
    t[16] = "Exigente"
    t[17] = "Flexivel"
    t[18] = "Corajoso"
    t[19] = "Covarde"
    return t
EndFunction

; true when asPole is one of the 20 pole ids (Papyrus string compare is case-insensitive).
bool Function IsPoleId(string asPole) global
    string[] ids = GetPoleIds()
    int i = 0
    while i < ids.Length
        if ids[i] == asPole
            return true
        endif
        i += 1
    endWhile
    return false
EndFunction

; Number of axes (0..10) that still have at least one pole after the filter. DeriveTraits draws
; one pole per axis, so fewer than 2 axes means fewer than 2 traits. "No filter" is [""] (D017).
; Mirror: RotM_Derive.py count_available_axes.
int Function CountAvailableAxes(string[] allowed, string[] forbidden) global
    string[] ids = GetPoleIds()
    bool hasAllow = false
    if allowed.Length > 0
        if allowed[0] != ""
            hasAllow = true
        endif
    endif
    bool hasForbid = false
    if forbidden.Length > 0
        if forbidden[0] != ""
            hasForbid = true
        endif
    endif
    int axes = 0
    int ax = 0
    while ax < 10
        bool ok = false
        int p = 0
        while p < 2
            string pole = ids[ax * 2 + p]
            bool inAllow = !hasAllow
            if hasAllow
                if allowed.Find(pole) >= 0
                    inAllow = true
                endif
            endif
            bool inForbid = false
            if hasForbid
                if forbidden.Find(pole) >= 0
                    inForbid = true
                endif
            endif
            if inAllow && !inForbid
                ok = true
            endif
            p += 1
        endWhile
        if ok
            axes += 1
        endif
        ax += 1
    endWhile
    return axes
EndFunction

; Poles separated by "|" for the log line.
string Function JoinPoles(string[] poles) global
    string s = ""
    int i = 0
    while i < poles.Length
        if i > 0
            s += "|"
        endif
        s += poles[i]
        i += 1
    endWhile
    return s
EndFunction

; Housecarl variant: forces Leal (D-22), never forces Corajoso, remaining 1-2 derived avoiding axis 5
string[] Function DeriveForHousecarl(string stableId, int seed, int version, string[] allowed, string[] forbidden) global
    if stableId == ""
        return Utility.CreateStringArray(0)
    endif
    ; Ensure forbidden does not hide Leal; allowed if present must contain Leal or we still force it
    ; Build extended forbidden that excludes Voluvel? No, Leal forced means Voluvel cannot appear.
    ; So add Voluvel to forbidden for the remaining picks and remove Leal axis from pool.
    ; Derive remaining traits from pool without axis 5 (Leal/Voluvel index 4)
    ; Create temp allowed/forbidden that exclude axis 5
    ; Simpler: call DeriveTraits for 1-2 picks then prepend Leal
    int h = HashIdentity(stableId, seed, version)
    int total = GetTraitCount(h)
    int remain = total - 1
    if remain < 1
        remain = 1
    endif
    ; Build filter that excludes Leal/Voluvel axis for remainder
    string[] extraForbid
    bool hasForbidIn = false
    if forbidden.Length > 0
        if forbidden[0] != ""
            hasForbidIn = true
        endif
    endif
    if hasForbidIn
        extraForbid = Utility.CreateStringArray(forbidden.Length + 2)
        int i = 0
        while i < forbidden.Length
            extraForbid[i] = forbidden[i]
            i += 1
        endWhile
        extraForbid[forbidden.Length] = "Leal"
        extraForbid[forbidden.Length + 1] = "Voluvel"
    else
        extraForbid = Utility.CreateStringArray(2)
        extraForbid[0] = "Leal"
        extraForbid[1] = "Voluvel"
    endif
    string[] rest = DeriveTraits(stableId, seed, version, allowed, extraForbid)
    ; Trim rest to remain size if needed (DeriveTraits may return up to 2 due to count logic)
    int restLen = rest.Length
    if restLen > remain
        restLen = remain
    endif
    string[] out = Utility.CreateStringArray(restLen + 1)
    out[0] = "Leal"
    int i = 0
    while i < restLen
        out[i + 1] = rest[i]
        i += 1
    endWhile
    Debug.Trace("RotM_Derive: " + stableId + " seed=" + seed + " ver=" + version + " count=" + restLen + " avail=-1 housecarl=1 poles=" + JoinPoles(out))
    return out
EndFunction

; ---- plugin presence, without dirtying Papyrus.0.log ----
; MEASURED in a retest on 2026-10-29:
;   - Game.GetLightModByName returns 65535 (0xFFFF) for an absent plugin, and NOT
;     -1: the old test (lidx != -1) read the sentinel as "present";
;   - Game.GetModByName returns 255 (0xFF) for an absent plugin;
;   - Game.GetFormFromFile with the file absent writes to the log
;     Error: File "<name>" does not exist or is not currently loaded on EVERY
;     call (the 40 lines from one panel boot came out of HasNoPersonality).
; The two index APIs and IsPluginInstalled do not log. A valid index lies in
; [0, count) - Game.psc: "returns the index of the specified mod" and "returns
; the number of active mods" -, so the test is a range test and does not depend on which
; sentinel the runtime uses.
int Function GetModIndexNone() global
    return 255
EndFunction

int Function GetLightModIndexNone() global
    return 65535
EndFunction

bool Function IsModIndexValid(int aiIndex, int aiSentinel, int aiCount) global
    if aiIndex < 0
        return false
    endif
    if aiIndex == aiSentinel
        return false
    endif
    if aiCount > 0
        if aiIndex >= aiCount
            return false
        endif
    endif
    return true
EndFunction

bool Function IsFullModIndexValid(int aiIndex) global
    return IsModIndexValid(aiIndex, GetModIndexNone(), Game.GetModCount())
EndFunction

bool Function IsLightModIndexValid(int aiIndex) global
    return IsModIndexValid(aiIndex, GetLightModIndexNone(), Game.GetLightModCount())
EndFunction

; Plugin present? Only the three APIs that do NOT log. Never calls GetFormFromFile:
; with the file absent it writes Error: to the log (measured, above).
bool Function IsPluginPresent(string asPlugin) global
    if asPlugin == ""
        return false
    endif
    if IsFullModIndexValid(Game.GetModByName(asPlugin))
        return true
    endif
    if IsLightModIndexValid(Game.GetLightModByName(asPlugin))
        return true
    endif
    return Game.IsPluginInstalled(asPlugin)
EndFunction

; Plugin name of the mod: `RulersOfTheMind.esl`, the light plugin (ESL-flagged)
; created on 2026-10-29, with ONE keyword -
; RotM_NoPersonality 0x000800 (A-30). A single .esl, and not alternative .esp/.esl:
; the mod never had a plugin before and does not have both.
string Function GetSelfPluginName() global
    return "RulersOfTheMind.esl"
EndFunction

; Keyword check: returns true if actor has RotM_NoPersonality (A-30).
; The keyword is 0x000800 in `RulersOfTheMind.esl`. Plugin presence is
; checked BEFORE GetFormFromFile: with the file absent (a profile without the
; plugin, or a load order that does not load it) it logs
; Error: File "<name>" does not exist or is not currently loaded on EVERY
; call - MEASURED in a retest, 40 lines in one panel boot, from
; DeriveForActor/BuildPanelJson/BuildSectionJson -, and a file that does not
; exist is not probed. Without the plugin, the function returns false without touching the log.
; D209 (14 E11): the exclusion token counts as the keyword - a follower carrying it is excluded
; too, and dropping it gives the personality back. The two forms are resolved ONCE per game
; load and kept in StorageUtil (ResolveExclusionForms), because this runs for every follower in
; RotM_Follower.IsFollower and dozens of times per panel opening: per call it is one int, two
; forms, HasKeyword and GetItemCount, with no plugin probe and no GetFormFromFile.
bool Function HasNoPersonality(Actor akActor) global
    if akActor == None
        return false
    endif
    if StorageUtil.GetIntValue(None, GetExclusionResolvedKey(), 0) != 1
        ResolveExclusionForms()
    endif
    Keyword k = StorageUtil.GetFormValue(None, GetExclusionKeywordKey()) as Keyword
    if k != None && akActor.HasKeyword(k)
        return true
    endif
    Form t = StorageUtil.GetFormValue(None, GetExclusionTokenKey())
    return t != None && akActor.GetItemCount(t) > 0
EndFunction

; LOCAL FormID of the exclusion token (MISC RotM_ExclusionToken) in RulersOfTheMind.esl (D209).
int Function GetExclusionTokenFormId() global
    return 0x000FA0
EndFunction

string Function GetExclusionResolvedKey() global
    return "RotM_Derive:excl_resolved"
EndFunction

string Function GetExclusionKeywordKey() global
    return "RotM_Derive:excl_keyword"
EndFunction

string Function GetExclusionTokenKey() global
    return "RotM_Derive:excl_token"
EndFunction

; The token form, or None when the plugin is not loaded.
Form Function GetExclusionToken() global
    if StorageUtil.GetIntValue(None, GetExclusionResolvedKey(), 0) != 1
        ResolveExclusionForms()
    endif
    return StorageUtil.GetFormValue(None, GetExclusionTokenKey())
EndFunction

; Reads the keyword and the token from the plugin, once. Plugin presence first (D019: a missing
; file is never probed). RotM_ExitPlayerAlias.OnPlayerLoadGame calls ForgetExclusionForms, so a
; plugin added to or removed from the load order is seen at the next load.
Function ResolveExclusionForms() global
    string pluginName = GetSelfPluginName()
    Form k = None
    Form t = None
    if IsPluginPresent(pluginName)
        k = Game.GetFormFromFile(0x000800, pluginName)
        t = Game.GetFormFromFile(GetExclusionTokenFormId(), pluginName)
    endif
    StorageUtil.SetFormValue(None, GetExclusionKeywordKey(), k)
    StorageUtil.SetFormValue(None, GetExclusionTokenKey(), t)
    StorageUtil.SetIntValue(None, GetExclusionResolvedKey(), 1)
    Debug.Trace("RotM_Derive: exclusion forms keyword" + (k != None) + " token" + (t != None))
EndFunction

Function ForgetExclusionForms() global
    StorageUtil.SetIntValue(None, GetExclusionResolvedKey(), 0)
EndFunction

; true if akActor has the keyword of the given form; form None or non-Keyword -> false.
bool Function HasKeywordForm(Actor akActor, Form akForm) global
    if akForm == None
        return false
    endif
    Keyword k = akForm as Keyword
    if k == None
        return false
    endif
    return akActor.HasKeyword(k)
EndFunction

; Full entry: returns empty if HasNoPersonality, otherwise Derive (housecarl flag selects variant)
string[] Function DeriveForActor(Actor akActor, int seed, int version, bool isHousecarl, string[] allowed, string[] forbidden) global
    if HasNoPersonality(akActor)
        return Utility.CreateStringArray(0)
    endif
    string sid = GetStableIdentity(akActor)
    if isHousecarl
        return DeriveForHousecarl(sid, seed, version, allowed, forbidden)
    else
        return DeriveTraits(sid, seed, version, allowed, forbidden)
    endif
EndFunction

; ---- Phase 10 E1 - tastes and aversions (D-40) ----
; Eight topics, fixed order (the order is part of what the hash indexes, like the poles, D-37).
string[] Function GetTopicIds() global
    string[] t = new string[8]
    t[0] = "magia"
    t[1] = "mortosvivos"
    t[2] = "daedra"
    t[3] = "dragoes"
    t[4] = "thalmor"
    t[5] = "nobreza"
    t[6] = "bebida"
    t[7] = "animais"
    return t
EndFunction

int Function GetTopicCount() global
    return 8
EndFunction

; ---- Phase 12 E1 - public tokens (D123) ----
; The public contract (RotM_API, the RotM_TalkTrigger event) names a pole and a topic by an
; English token, index by index with GetPoleIds and GetTopicIds. The internal ids above do not
; change: they are what the hash and the saved state use (D-37). Only the contract speaks tokens.
string[] Function GetPoleTokens() global
    string[] t = new string[20]
    t[0] = "greedy"
    t[1] = "detached"
    t[2] = "honorable"
    t[3] = "opportunist"
    t[4] = "cautious"
    t[5] = "reckless"
    t[6] = "proud"
    t[7] = "humble"
    t[8] = "loyal"
    t[9] = "fickle"
    t[10] = "studious"
    t[11] = "practical"
    t[12] = "sociable"
    t[13] = "aloof"
    t[14] = "gluttonous"
    t[15] = "frugal"
    t[16] = "demanding"
    t[17] = "flexible"
    t[18] = "brave"
    t[19] = "cowardly"
    return t
EndFunction

string[] Function GetTopicTokens() global
    string[] t = new string[8]
    t[0] = "magic"
    t[1] = "undead"
    t[2] = "daedra"
    t[3] = "dragons"
    t[4] = "thalmor"
    t[5] = "nobility"
    t[6] = "drink"
    t[7] = "animals"
    return t
EndFunction

; Index of asValue in asList, -1 when absent (Papyrus string compare is case-insensitive).
int Function IndexIn(string[] asList, string asValue) global
    if asValue == ""
        return -1
    endif
    int i = 0
    while i < asList.Length
        if asList[i] == asValue
            return i
        endif
        i += 1
    endWhile
    return -1
EndFunction

; Token of an internal pole id; "" when asPole is not one of the 20.
string Function PoleToken(string asPole) global
    int i = IndexIn(GetPoleIds(), asPole)
    if i < 0
        return ""
    endif
    string[] tok = GetPoleTokens()
    return tok[i]
EndFunction

; Internal pole id of a public token; "" when asToken is not one of the 20.
string Function PoleIdFromToken(string asToken) global
    int i = IndexIn(GetPoleTokens(), asToken)
    if i < 0
        return ""
    endif
    string[] ids = GetPoleIds()
    return ids[i]
EndFunction

; Token of an internal topic id; "" when asTopic is not one of the 8.
string Function TopicToken(string asTopic) global
    int i = IndexIn(GetTopicIds(), asTopic)
    if i < 0
        return ""
    endif
    string[] tok = GetTopicTokens()
    return tok[i]
EndFunction

int Function NextLcg(int cur) global
    return Math.LogicalAnd(cur * 1664525 + 1013904223, 0x7FFFFFFF)
EndFunction

; Taste index 0..7 and aversion index 0..7, always different. Same hash as the poles, with the
; salt 0x2F6B1D so the topic stream is not the trait stream. Mirror: RotM_Derive.py derive_topics.
int Function DeriveTasteIndex(string stableId, int seed, int version) global
    int h = HashIdentity(stableId, seed, version)
    int cur = NextLcg(Math.LogicalXor(h, 0x2F6B1D))
    return Math.RightShift(cur, 8) % 8
EndFunction

int Function DeriveAversionIndex(string stableId, int seed, int version) global
    int h = HashIdentity(stableId, seed, version)
    int cur = NextLcg(Math.LogicalXor(h, 0x2F6B1D))
    int taste = Math.RightShift(cur, 8) % 8
    cur = NextLcg(cur)
    int off = Math.RightShift(cur, 8) % 7
    return (taste + 1 + off) % 8
EndFunction

; [taste, aversion] topic ids; size 0 when the identity is empty.
string[] Function DeriveTopics(string stableId, int seed, int version) global
    if stableId == ""
        return Utility.CreateStringArray(0)
    endif
    string[] ids = GetTopicIds()
    string[] r = Utility.CreateStringArray(2)
    r[0] = ids[DeriveTasteIndex(stableId, seed, version)]
    r[1] = ids[DeriveAversionIndex(stableId, seed, version)]
    return r
EndFunction
