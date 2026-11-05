Scriptname RotM_Build Hidden
; Rulers of the Mind - Phase 6 E1 - the follower's own build (D-16/D-23/D-28/D-31)
; The CLASS comes from the NPC record (ActorBase.GetClass; when the class is not in the
; map, it falls back to the record skills via GetBaseActorValue). The CRITERION comes from the trait
; (D-31): the derived pole chooses HOW to choose within the class, never the class.
; Versioned data: RotM_Build.json v1 - the tables below are the in-code mirror
; and a Python mirror requires item-by-item equality.
; CAP: GetCapPerks() = 3 per follower (MCM in Phase 12).
;
; A-9 NOT MEASURED: it is not known whether Actor.AddPerk writes to the actor instance or to the
; actorbase (D-23/D-28). So the data carries perkApply=0 and NO distribution
; runs: the observable line always comes out with apply=0, and AddPerk only exists behind
; this data gate. Flipping perkApply to 1 waits for the A-9 verdict.
; No perk is added to any follower while perkApply=0.
; Observable (Papyrus.0.log), one line per planned perk:
;   RotM_Build: <stableId> class=<c> perks=<n> add=<perkId> why=<polo> apply=<0|1> cap=<n> tier=<i> source=<record|skills|none> mode=<criterio>
; A-9 would be settled by a before/after perk check on the actor and on its base;
; that measurement is not part of this script.

; ============================================================
; versioned data - mirror of RotM_Build.json v1
; ============================================================

string Function GetBuildFile() global
    return "RulersOfTheMind"
EndFunction

string Function GetSkyrimFile() global
    return "Skyrim.esm"
EndFunction

int Function GetCapPerks() global
    return 3
EndFunction

; 0 = do not distribute perks. Becomes 1 ONLY after the A-9 verdict.
int Function GetPerkApplyFlag() global
    return 0
EndFunction

int Function GetArchetypeCount() global
    return 4
EndFunction

string[] Function GetArchetypeTable() global
    string[] t = new string[4]
    t[0] = "warrior"
    t[1] = "archer"
    t[2] = "mage"
    t[3] = "thief"
    return t
EndFunction

int Function GetArchetypeIndex(string archetype) global
    string[] t = GetArchetypeTable()
    int i = 0
    while i < t.Length
        if t[i] == archetype
            return i
        endif
        i += 1
    endWhile
    return -1
EndFunction

int Function GetClassMapCount() global
    return 20
EndFunction

int[] Function GetClassMapFormIdTable() global
    int[] m = new int[20]
    m[0] = 0x00013176 ; CombatWarrior1H
    m[1] = 0x0001CE15 ; CombatWarrior2H
    m[2] = 0x0001CE16 ; CombatBarbarian
    m[3] = 0x00013182 ; CombatMonk
    m[4] = 0x0002A477 ; GuardOrc1H
    m[5] = 0x0010E714 ; GuardOrc2H
    m[6] = 0x00013181 ; CombatRanger
    m[7] = 0x0001317D ; CombatScout
    m[8] = 0x0001E7D0 ; CombatMageDestruction
    m[9] = 0x0001CE14 ; CombatMageConjurer
    m[10] = 0x0001317A ; CombatMageElemental
    m[11] = 0x000C969F ; CombatMageNecro
    m[12] = 0x00013179 ; CombatSorcerer
    m[13] = 0x00013178 ; CombatWitchblade
    m[14] = 0x0001317B ; CombatMystic
    m[15] = 0x0001317E ; CombatThief
    m[16] = 0x00013180 ; CombatRogue
    m[17] = 0x0001317F ; CombatAssassin
    m[18] = 0x0001317C ; CombatNightblade
    m[19] = 0x000FB0DA ; CombatNightingale
    return m
EndFunction

int[] Function GetClassMapArchetypeIndexTable() global
    int[] a = new int[20]
    a[0] = 0
    a[1] = 0
    a[2] = 0
    a[3] = 0
    a[4] = 0
    a[5] = 0
    a[6] = 1
    a[7] = 1
    a[8] = 2
    a[9] = 2
    a[10] = 2
    a[11] = 2
    a[12] = 2
    a[13] = 2
    a[14] = 2
    a[15] = 3
    a[16] = 3
    a[17] = 3
    a[18] = 3
    a[19] = 3
    return a
EndFunction

int Function GetTierCount() global
    return 3
EndFunction

; level range per tier (0..2), the same for the four classes
int[] Function GetTierLevelFlat() global
    int[] t = new int[12]
    t[0] = 1
    t[1] = 5
    t[2] = 10
    t[3] = 1
    t[4] = 5
    t[5] = 10
    t[6] = 1
    t[7] = 5
    t[8] = 10
    t[9] = 1
    t[10] = 5
    t[11] = 10
    return t
EndFunction

; 36 slots: indice = archIdx * 9 + tier * 3 + tagIdx, tagIdx 0=damage 1=defense 2=utility
int[] Function GetTierPerkFormIdFlat() global
    int[] p = new int[36]
    p[0] = 0x000BABE4 ; Armsman00
    p[1] = 0x000BCD2A ; Juggernaut00
    p[2] = 0x00052D50 ; FightingStance
    p[3] = 0x0005F56F ; Bladesman30
    p[4] = 0x000BCCAE ; ShieldWall00
    p[5] = 0x00058F6D ; Conditioning
    p[6] = 0x0003AF83 ; DeepWounds30
    p[7] = 0x00053128 ; MagicResistance30
    p[8] = 0x00051B17 ; MatchingSet
    p[9] = 0x000BABED ; Overdraw00
    p[10] = 0x000BE123 ; AgileDefender00
    p[11] = 0x00058F61 ; EagleEye30
    p[12] = 0x00105F1C ; CriticalShot30
    p[13] = 0x00051B1B ; CustomFit
    p[14] = 0x00058F63 ; Ranger
    p[15] = 0x00105F19 ; QuickShot
    p[16] = 0x00053128 ; MagicResistance30
    p[17] = 0x00051B12 ; HuntersDiscipline
    p[18] = 0x000581E7 ; AugmentedFlames
    p[19] = 0x00053128 ; MagicResistance30
    p[20] = 0x000581F4 ; Recovery30
    p[21] = 0x000581EA ; AugmentedFrost
    p[22] = 0x00058F69 ; ElementalProtection
    p[23] = 0x000581F8 ; Regeneration
    p[24] = 0x00058200 ; AugmentedShock
    p[25] = 0x00053129 ; MagicResistance50
    p[26] = 0x000581F9 ; Respite
    p[27] = 0x000BE126 ; Stealth00
    p[28] = 0x00058213 ; MuffledMovement
    p[29] = 0x00096590 ; ExtraPockets
    p[30] = 0x00105F23 ; SilentRoll
    p[31] = 0x0005820C ; LightFoot
    p[32] = 0x0005820A ; GoldenTouch
    p[33] = 0x000C07C6 ; Stealth20
    p[34] = 0x00105F22 ; WindWalker
    p[35] = 0x00105F26 ; TreasureHunter
    return p
EndFunction

int Function GetTierPerkFormId(int archIdx, int tier, int tagIdx) global
    if archIdx < 0 || archIdx >= GetArchetypeCount()
        return 0
    endif
    if tier < 0 || tier >= GetTierCount()
        return 0
    endif
    if tagIdx < 0 || tagIdx > 2
        return 0
    endif
    int[] p = GetTierPerkFormIdFlat()
    return p[archIdx * 9 + tier * 3 + tagIdx]
EndFunction

int Function GetTierLevelFor(int archIdx, int tier) global
    if archIdx < 0 || archIdx >= GetArchetypeCount()
        return 999
    endif
    if tier < 0 || tier >= GetTierCount()
        return 999
    endif
    int[] t = GetTierLevelFlat()
    return t[archIdx * 3 + tier]
EndFunction

; ---- criterion per pole (D-31) ----

int Function GetCriterionCount() global
    return 20
EndFunction

string[] Function GetPoleTable() global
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

string[] Function GetCriterionModeTable() global
    string[] t = new string[20]
    t[0] = "value"
    t[1] = "default"
    t[2] = "default"
    t[3] = "default"
    t[4] = "defense"
    t[5] = "damage"
    t[6] = "default"
    t[7] = "default"
    t[8] = "default"
    t[9] = "default"
    t[10] = "variety"
    t[11] = "focus"
    t[12] = "default"
    t[13] = "default"
    t[14] = "default"
    t[15] = "default"
    t[16] = "value"
    t[17] = "variety"
    t[18] = "damage"
    t[19] = "defense"
    return t
EndFunction

string[] Function GetCriterionTextTable() global
    string[] t = new string[20]
    t[0] = "picks by value"
    t[1] = "follows their class"
    t[2] = "follows their class"
    t[3] = "follows their class"
    t[4] = "picks what protects"
    t[5] = "picks what kills"
    t[6] = "follows their class"
    t[7] = "follows their class"
    t[8] = "follows their class"
    t[9] = "follows their class"
    t[10] = "varies skills and experiments"
    t[11] = "one weapon, for life"
    t[12] = "follows their class"
    t[13] = "follows their class"
    t[14] = "follows their class"
    t[15] = "follows their class"
    t[16] = "only the best"
    t[17] = "adapts to what is missing"
    t[18] = "faces whatever is ahead"
    t[19] = "falls back - what protects first"
    return t
EndFunction

int Function GetPoleIndex(string pole) global
    string[] t = GetPoleTable()
    int i = 0
    while i < t.Length
        if t[i] == pole
            return i
        endif
        i += 1
    endWhile
    return -1
EndFunction

string Function GetCriterionMode(string pole) global
    int i = GetPoleIndex(pole)
    if i < 0
        return "default"
    endif
    string[] t = GetCriterionModeTable()
    return t[i]
EndFunction

string Function GetCriterionText(string pole) global
    int i = GetPoleIndex(pole)
    if i < 0
        return "follows their class"
    endif
    string[] t = GetCriterionTextTable()
    return t[i]
EndFunction

; ---- record skills, fallback when the class is not in the map ----

int[] Function GetFallbackSkillStartTable() global
    int[] t = new int[4]
    t[0] = 0
    t[1] = 4
    t[2] = 7
    t[3] = 12
    return t
EndFunction

int[] Function GetFallbackSkillCountTable() global
    int[] t = new int[4]
    t[0] = 4
    t[1] = 3
    t[2] = 5
    t[3] = 4
    return t
EndFunction

string[] Function GetFallbackSkillNameFlat() global
    string[] s = new string[16]
    s[0] = "OneHanded"
    s[1] = "TwoHanded"
    s[2] = "Block"
    s[3] = "HeavyArmor"
    s[4] = "Marksman"
    s[5] = "LightArmor"
    s[6] = "Sneak"
    s[7] = "Destruction"
    s[8] = "Restoration"
    s[9] = "Alteration"
    s[10] = "Conjuration"
    s[11] = "Illusion"
    s[12] = "Sneak"
    s[13] = "Pickpocket"
    s[14] = "Lockpicking"
    s[15] = "Speechcraft"
    return s
EndFunction

; ============================================================
; class: record first (D-31), skills only as a fallback
; ============================================================

string Function GetArchetypeForClassFormId(int localFormId) global
    int[] m = GetClassMapFormIdTable()
    int[] a = GetClassMapArchetypeIndexTable()
    string[] archs = GetArchetypeTable()
    int i = 0
    while i < m.Length
        if m[i] == localFormId
            return archs[a[i]]
        endif
        i += 1
    endWhile
    return ""
EndFunction

string Function GetClassFromRecord(Actor akActor) global
    if akActor == None
        return ""
    endif
    ActorBase ab = akActor.GetActorBase()
    if ab == None
        return ""
    endif
    Form cf = ab.GetClass()
    if cf == None
        return ""
    endif
    int fid = cf.GetFormID()
    int local = Math.LogicalAnd(fid, 0x00FFFFFF)
    return GetArchetypeForClassFormId(local)
EndFunction

float Function GetArchetypeSkillScore(Actor akActor, int archIdx) global
    if akActor == None || archIdx < 0 || archIdx >= GetArchetypeCount()
        return 0.0
    endif
    int[] start = GetFallbackSkillStartTable()
    int[] cnt = GetFallbackSkillCountTable()
    string[] names = GetFallbackSkillNameFlat()
    float best = 0.0
    int i = 0
    while i < cnt[archIdx]
        float v = akActor.GetBaseActorValue(names[start[archIdx] + i])
        if v > best
            best = v
        endif
        i += 1
    endWhile
    return best
EndFunction

; A tie goes to the class with the lowest index (warrior, archer, mage, thief).
string Function GetClassFromSkills(Actor akActor) global
    if akActor == None
        return ""
    endif
    string[] archs = GetArchetypeTable()
    string bestArch = ""
    float bestScore = -1.0
    int i = 0
    while i < archs.Length
        float s = GetArchetypeSkillScore(akActor, i)
        if s > bestScore
            bestScore = s
            bestArch = archs[i]
        endif
        i += 1
    endWhile
    return bestArch
EndFunction

string Function GetClass(Actor akActor) global
    string arch = GetClassFromRecord(akActor)
    if arch != ""
        return arch
    endif
    return GetClassFromSkills(akActor)
EndFunction

string Function GetClassSource(Actor akActor) global
    if akActor == None
        return "none"
    endif
    if GetClassFromRecord(akActor) != ""
        return "record"
    endif
    if GetClassFromSkills(akActor) != ""
        return "skills"
    endif
    return "none"
EndFunction

; ============================================================
; trait -> criterion -> perks
; ============================================================

; First derived pole with its own criterion; without one, "default" (follows the class).
string Function GetDominantPole(string[] poles) global
    ; no "poles == None": comparing an array with None is the D017 defect
    if poles.Length == 0
        return ""
    endif
    int i = 0
    while i < poles.Length
        if GetCriterionMode(poles[i]) != "default"
            return poles[i]
        endif
        i += 1
    endWhile
    return poles[0]
EndFunction

int Function GetTagIndexForMode(string mode, int tierIndex) global
    if mode == "defense"
        return 1
    elseif mode == "value"
        return 2
    elseif mode == "variety"
        if Math.LogicalAnd(tierIndex, 1) == 1
            return 1
        endif
        return 0
    endif
    return 0
EndFunction

string Function GetTagName(int tagIdx) global
    if tagIdx == 1
        return "defense"
    elseif tagIdx == 2
        return "utility"
    endif
    return "damage"
EndFunction

; Follower perk plan: cap GetCapPerks(), level range per tier,
; tag chosen by the criterion. Never exceeds the cap by construction.
int[] Function GetPerkPlanFormIds(int archIdx, int level, string mode) global
    int cap = GetCapPerks()
    int[] plan = Utility.CreateIntArray(cap)
    int n = 0
    int t = 0
    while t < GetTierCount()
        if n < cap && level >= GetTierLevelFor(archIdx, t)
            int tagIdx = GetTagIndexForMode(mode, t)
            int pid = GetTierPerkFormId(archIdx, t, tagIdx)
            if pid != 0
                plan[n] = pid
                n += 1
            endif
        endif
        t += 1
    endWhile
    return Utility.ResizeIntArray(plan, n)
EndFunction

; ============================================================
; hex for the observable line (Papyrus has no printf)
; ============================================================

string Function HexDigit(int d) global
    if d == 0
        return "0"
    elseif d == 1
        return "1"
    elseif d == 2
        return "2"
    elseif d == 3
        return "3"
    elseif d == 4
        return "4"
    elseif d == 5
        return "5"
    elseif d == 6
        return "6"
    elseif d == 7
        return "7"
    elseif d == 8
        return "8"
    elseif d == 9
        return "9"
    elseif d == 10
        return "A"
    elseif d == 11
        return "B"
    elseif d == 12
        return "C"
    elseif d == 13
        return "D"
    elseif d == 14
        return "E"
    endif
    return "F"
EndFunction

string Function ToHex32(int value) global
    string s = "0x"
    int shift = 28
    while shift >= 0
        s += HexDigit(Math.LogicalAnd(Math.RightShift(value, shift), 0xF))
        shift -= 4
    endWhile
    return s
EndFunction

; ============================================================
; distribution - gated by A-9
; ============================================================

; Reads the plan and writes the observable line. With perkApply=0 it does NOT call AddPerk.
Function ApplyBuild(Actor akActor) global
    int cap = GetCapPerks()
    int apply = GetPerkApplyFlag()
    string applyStr = "0"
    if apply == 1
        applyStr = "1"
    endif
    if akActor == None
        Debug.Trace("RotM_Build: none class=none perks=0 add=0x00000000 why=none apply=" + applyStr + " cap=" + cap + " tier=0 source=none mode=default")
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    string arch = GetClass(akActor)
    string src = GetClassSource(akActor)
    string[] poles = RotM_Panel.GetPolesForActor(akActor)
    string pole = GetDominantPole(poles)
    string mode = GetCriterionMode(pole)
    int archIdx = GetArchetypeIndex(arch)
    int level = akActor.GetLevel()
    int[] plan = GetPerkPlanFormIds(archIdx, level, mode)
    int n = plan.Length
    int i = 0
    while i < n
        string pid = ToHex32(plan[i])
        if apply == 1
            Perk pk = Game.GetFormFromFile(plan[i], GetSkyrimFile()) as Perk
            if pk != None && !akActor.HasPerk(pk)
                akActor.AddPerk(pk)
            endif
        endif
        Debug.Trace("RotM_Build: " + sid + " class=" + arch + " perks=" + n + " add=" + pid + " why=" + pole + " apply=" + applyStr + " cap=" + cap + " tier=" + i + " source=" + src + " mode=" + mode)
        i += 1
    endWhile
    if n == 0
        Debug.Trace("RotM_Build: " + sid + " class=" + arch + " perks=0 add=0x00000000 why=" + pole + " apply=" + applyStr + " cap=" + cap + " tier=-1 source=" + src + " mode=" + mode)
    endif
EndFunction

; ============================================================
; panel section (E3) - no field that Follower Stats already shows (D-26)
; ============================================================

string Function BuildSectionJson(Actor akActor) global
    if akActor == None
        return "{\"class\":\"none\",\"source\":\"none\",\"pole\":\"\",\"poleLabel\":\"\",\"mode\":\"default\",\"why\":\"\",\"apply\":0,\"cap\":3,\"perks\":[]}"
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    string arch = GetClass(akActor)
    string src = GetClassSource(akActor)
    string[] poles = RotM_Panel.GetPolesForActor(akActor)
    string pole = GetDominantPole(poles)
    string mode = GetCriterionMode(pole)
    string why = GetCriterionText(pole)
    int archIdx = GetArchetypeIndex(arch)
    int level = akActor.GetLevel()
    int[] plan = GetPerkPlanFormIds(archIdx, level, mode)
    int cap = GetCapPerks()
    string applyStr = "0"
    if GetPerkApplyFlag() == 1
        applyStr = "1"
    endif
    string perks = "["
    int i = 0
    while i < plan.Length
        int tagIdx = GetTagIndexForMode(mode, i)
        string nm = ""
        Perk pk = Game.GetFormFromFile(plan[i], GetSkyrimFile()) as Perk
        if pk != None
            nm = pk.GetName()
        endif
        if i > 0
            perks += ","
        endif
        perks += "{\"id\":\"" + ToHex32(plan[i]) + "\",\"name\":\"" + RotM_Panel.EscapeJson(nm) + "\",\"tag\":\"" + GetTagName(tagIdx) + "\",\"tier\":" + i + "}"
        i += 1
    endWhile
    perks += "]"
    string json = "{\"class\":\"" + arch + "\",\"source\":\"" + src + "\",\"pole\":\"" + pole + "\",\"poleLabel\":\"" + RotM_Panel.EscapeJson(RotM_Panel.GetPoleLabel(pole)) + "\",\"mode\":\"" + mode + "\",\"why\":\"" + why + "\",\"apply\":" + applyStr + ",\"cap\":" + cap + ",\"perks\":" + perks + "}"
    return json
EndFunction
