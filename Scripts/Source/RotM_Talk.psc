Scriptname RotM_Talk Hidden
; Rulers of the Mind - Phase 10 E2 - delivery and choice of the line (D-5, D-35, D-38, D-39)
;
; WHAT SPEAKS: a pre-written line (no LLM, D-5) kept as an INFO of RulersOfTheMind.esl. Every
; (pool, trigger) pair is one DIAL, and its lines are INFOs under it; the script plays one with
; Actor.Say(Topic). The record is what Phase 11 voices per voice type; with no audio the engine
; shows the INFO text as a subtitle for the time of the text. INFERRED, not measured: that Say
; on a Topic of the mod's own quest picks an INFO with no condition and shows the subtitle.
;
; THE TABLE: GetRowPools/GetRowTriggers are row i = DIAL local id GetRowFormBase() + i. The
; generator (Dev/Python/rotm_plugin.py) reads the same rows from rotm_talk_model.py and
; rotm_talk_parity.py proves the two tables equal. 49 pools: 20 of pole (p:<pole>), 13 of
; conflict (c:<A>+<B>) and 16 of taste/aversion (t:<topic>:<+|->). Since E3 (D099) a pole pool
; may have more than one row, and CHILD triggers (loot_big, buy_inn, city_enter_town, ...) are
; conditions read when the parent's event fires (the Child* functions below), never a new event.
;
; THE CASCADE (D-38), per request:
;   1 an ALIVE conflict wins (an opposite pair, or two of the same pole, in the group at a
;     trigger the conflict pool is registered for; when a follower acted it must be one of them)
;   2 who ACTED speaks: exactly one of the speaker's poles is a decider of the trigger
;   3 no action: the narrowest trigger wins (the trigger, then its parent, ...) with ONE pole
;   4 a tie is a ROTATION on the last pole that spoke (never a draw)
; WHO speaks (D-39): one follower per trigger. A follower that acted speaks for itself; an
; ambient trigger scores each candidate by weight * (1 + hours since it last spoke, max 24):
; Sociavel weighs 3, Arisco 1, else 2; a tie goes to the lowest index. A group cooldown per
; trigger follows (A-35 is OPEN: the base below is a provisional number of adjustment).
;
; STATE (D-37, one line per follower in StorageUtil, ObjKey None; the group has one per trigger):
;   RotM_Talk:last:<sid>  string  the last pole that spoke (the D-38 rotation field)
;   RotM_Talk:when:<sid>  float   game time it last spoke
;   RotM_Talk:cd:<trigger> float  game time the group may speak again at that trigger
;
; Observable (Papyrus.0.log):
;   RotM_Talk: talk trigger=<g> step=<1-4> pole=<p> follower=<sid> pool=<pool> row=<n>
;   RotM_Talk: talk skip reason=<cooldown|busy|none|off> trigger=<g>   (off = the MCM option, D128)
;   RotM_Talk: talk muted row=<n>   (the MCM voice option is off: no Say, no subtitle, D128)
;   RotM_Talk: talk test pool=<pool> trigger=<g> row=<n> follower=<sid>
;   RotM_Talk: talk source=<g> from=<event>   (once per load, E2b, RotM_Talk.TraceSources)
;   RotM_Talk: talk event name=RotM_TalkTrigger trigger=<g> trait=<token> pool=<token> follower=<sid> delegated=<b> sent=<b>
;   RotM_Talk: talk delegated row=<n> owner=<plugin>
;   RotM_Talk: voice delegate on=<b> owner=<plugin> ok=<b> reason=<ok|no_owner|held|owner_not_loaded> holder=<plugin>
;
; PUBLIC (Phase 12 E1, the contract in RotM_API): every line Speak delivers sends the ModEvent
; RotM_TalkTrigger (D124), and a mod that delegates the voice (SetVoiceDelegate, D125) keeps
; the choice of who speaks and when here, but Deliver no longer calls Say: the delegate speaks.

; ---- tuning (D-15: provisional) ----

; A-35: group cooldown base, in game days (about 12 game minutes). Sociavel x0.5, Arisco x2.
float Function GetCooldownBaseDays() global
    ; Phase 12 E2 (D128): the MCM scales the base in percent; 100 (the default) is the literal.
    int pct = RotM_Config.GetCooldownPct()
    if pct == 100
        return 0.0083
    endif
    return 0.0083 * (pct as float) / 100.0
EndFunction

; Cap on the wait that counts in the speaker score, in game hours.
float Function GetWaitCapHours() global
    return 24.0
EndFunction

; DIAL local id of row 0 in RulersOfTheMind.esl.
int Function GetRowFormBase() global
    return 0x900
EndFunction

string Function GetKeyLast() global
    return "RotM_Talk:last:"
EndFunction

string Function GetKeyWhen() global
    return "RotM_Talk:when:"
EndFunction

string Function GetKeyCooldown() global
    return "RotM_Talk:cd:"
EndFunction

; ---- the tables (mirror of Dev/Python/rotm_talk_model.py; rotm_talk_parity.py compares them) ----

string[] Function GetRowPools() global
    string[] t = Utility.CreateStringArray(53)
    t[0] = "p:Ganancioso"
    t[1] = "p:Desapegado"
    t[2] = "p:Honrado"
    t[3] = "p:Oportunista"
    t[4] = "p:Cauteloso"
    t[5] = "p:Temerario"
    t[6] = "p:Orgulhoso"
    t[7] = "p:Orgulhoso"
    t[8] = "p:Humilde"
    t[9] = "p:Leal"
    t[10] = "p:Voluvel"
    t[11] = "p:Estudioso"
    t[12] = "p:Pratico"
    t[13] = "p:Sociavel"
    t[14] = "p:Sociavel"
    t[15] = "p:Arisco"
    t[16] = "p:Arisco"
    t[17] = "p:Glutao"
    t[18] = "p:Glutao"
    t[19] = "p:Frugal"
    t[20] = "p:Exigente"
    t[21] = "p:Flexivel"
    t[22] = "p:Corajoso"
    t[23] = "p:Covarde"
    t[24] = "c:Ganancioso+Desapegado"
    t[25] = "c:Honrado+Oportunista"
    t[26] = "c:Cauteloso+Temerario"
    t[27] = "c:Orgulhoso+Humilde"
    t[28] = "c:Leal+Voluvel"
    t[29] = "c:Estudioso+Pratico"
    t[30] = "c:Sociavel+Arisco"
    t[31] = "c:Glutao+Frugal"
    t[32] = "c:Exigente+Flexivel"
    t[33] = "c:Corajoso+Covarde"
    t[34] = "c:Ganancioso+Ganancioso"
    t[35] = "c:Glutao+Glutao"
    t[36] = "c:Estudioso+Estudioso"
    t[37] = "t:magia:+"
    t[38] = "t:magia:-"
    t[39] = "t:mortosvivos:+"
    t[40] = "t:mortosvivos:-"
    t[41] = "t:daedra:+"
    t[42] = "t:daedra:-"
    t[43] = "t:dragoes:+"
    t[44] = "t:dragoes:-"
    t[45] = "t:thalmor:+"
    t[46] = "t:thalmor:-"
    t[47] = "t:nobreza:+"
    t[48] = "t:nobreza:-"
    t[49] = "t:bebida:+"
    t[50] = "t:bebida:-"
    t[51] = "t:animais:+"
    t[52] = "t:animais:-"
    return t
EndFunction

string[] Function GetRowTriggers() global
    string[] t = Utility.CreateStringArray(53)
    t[0] = "loot_big"
    t[1] = "sell_big"
    t[2] = "leave_crime"
    t[3] = "loot"
    t[4] = "refuse_trade"
    t[5] = "dragon_seen"
    t[6] = "leave_hurt"
    t[7] = "city_enter_city"
    t[8] = "city_enter_town"
    t[9] = "combat_start_hurt"
    t[10] = "leave"
    t[11] = "study_done"
    t[12] = "sell"
    t[13] = "city_enter_night"
    t[14] = "city_enter_city"
    t[15] = "city_enter"
    t[16] = "rest_start"
    t[17] = "buy_inn"
    t[18] = "rest_start"
    t[19] = "buy_cheap"
    t[20] = "buy_big"
    t[21] = "buy"
    t[22] = "combat_start"
    t[23] = "combat_start_strong"
    t[24] = "loot"
    t[25] = "loot"
    t[26] = "dragon_seen"
    t[27] = "city_enter"
    t[28] = "leave"
    t[29] = "study_done"
    t[30] = "city_enter"
    t[31] = "buy"
    t[32] = "refuse_trade"
    t[33] = "combat_start"
    t[34] = "loot"
    t[35] = "buy"
    t[36] = "study_done"
    t[37] = "taste_hit"
    t[38] = "taste_hit"
    t[39] = "taste_hit"
    t[40] = "taste_hit"
    t[41] = "taste_hit"
    t[42] = "taste_hit"
    t[43] = "taste_hit"
    t[44] = "taste_hit"
    t[45] = "taste_hit"
    t[46] = "taste_hit"
    t[47] = "taste_hit"
    t[48] = "taste_hit"
    t[49] = "taste_hit"
    t[50] = "taste_hit"
    t[51] = "taste_hit"
    t[52] = "taste_hit"
    return t
EndFunction

string[] Function GetTriggerIds() global
    string[] t = Utility.CreateStringArray(23)
    t[0] = "loot"
    t[1] = "loot_big"
    t[2] = "sell"
    t[3] = "sell_big"
    t[4] = "buy"
    t[5] = "buy_inn"
    t[6] = "buy_big"
    t[7] = "buy_cheap"
    t[8] = "refuse_trade"
    t[9] = "leave"
    t[10] = "leave_crime"
    t[11] = "leave_hurt"
    t[12] = "study_done"
    t[13] = "taste_hit"
    t[14] = "city_enter"
    t[15] = "city_enter_night"
    t[16] = "city_enter_city"
    t[17] = "city_enter_town"
    t[18] = "dragon_seen"
    t[19] = "combat_start"
    t[20] = "combat_start_hurt"
    t[21] = "combat_start_strong"
    t[22] = "rest_start"
    return t
EndFunction

string[] Function GetTriggerParents() global
    string[] t = Utility.CreateStringArray(23)
    t[0] = ""
    t[1] = "loot"
    t[2] = ""
    t[3] = "sell"
    t[4] = ""
    t[5] = "buy"
    t[6] = "buy"
    t[7] = "buy"
    t[8] = ""
    t[9] = ""
    t[10] = "leave"
    t[11] = "leave"
    t[12] = ""
    t[13] = ""
    t[14] = ""
    t[15] = "city_enter"
    t[16] = "city_enter"
    t[17] = "city_enter"
    t[18] = ""
    t[19] = ""
    t[20] = "combat_start"
    t[21] = "combat_start"
    t[22] = ""
    return t
EndFunction

string[] Function GetTriggerDeciders() global
    string[] t = Utility.CreateStringArray(23)
    t[0] = "Ganancioso,Oportunista"
    t[1] = "Ganancioso,Oportunista"
    t[2] = "Ganancioso,Pratico"
    t[3] = "Ganancioso,Pratico"
    t[4] = "Glutao,Exigente,Frugal"
    t[5] = "Glutao,Exigente,Frugal"
    t[6] = "Glutao,Exigente,Frugal"
    t[7] = "Glutao,Exigente,Frugal"
    t[8] = "Cauteloso,Exigente,Frugal"
    t[9] = "Voluvel,Orgulhoso,Honrado"
    t[10] = "Voluvel,Orgulhoso,Honrado"
    t[11] = "Voluvel,Orgulhoso,Honrado"
    t[12] = "Estudioso,Ganancioso"
    t[13] = ""
    t[14] = ""
    t[15] = ""
    t[16] = ""
    t[17] = ""
    t[18] = ""
    t[19] = ""
    t[20] = ""
    t[21] = ""
    t[22] = ""
    return t
EndFunction

string[] Function GetConflictPoleA() global
    string[] t = Utility.CreateStringArray(13)
    t[0] = "Ganancioso"
    t[1] = "Honrado"
    t[2] = "Cauteloso"
    t[3] = "Orgulhoso"
    t[4] = "Leal"
    t[5] = "Estudioso"
    t[6] = "Sociavel"
    t[7] = "Glutao"
    t[8] = "Exigente"
    t[9] = "Corajoso"
    t[10] = "Ganancioso"
    t[11] = "Glutao"
    t[12] = "Estudioso"
    return t
EndFunction

string[] Function GetConflictPoleB() global
    string[] t = Utility.CreateStringArray(13)
    t[0] = "Desapegado"
    t[1] = "Oportunista"
    t[2] = "Temerario"
    t[3] = "Humilde"
    t[4] = "Voluvel"
    t[5] = "Pratico"
    t[6] = "Arisco"
    t[7] = "Frugal"
    t[8] = "Flexivel"
    t[9] = "Covarde"
    t[10] = "Ganancioso"
    t[11] = "Glutao"
    t[12] = "Estudioso"
    return t
EndFunction

; ---- lookups ----

int Function FindRow(string asPool, string asTrigger) global
    string[] pools = GetRowPools()
    string[] trigs = GetRowTriggers()
    int i = 0
    while i < pools.Length
        if pools[i] == asPool && trigs[i] == asTrigger
            return i
        endif
        i += 1
    endWhile
    return -1
EndFunction

string Function TriggerParent(string asTrigger) global
    string[] ids = GetTriggerIds()
    string[] parents = GetTriggerParents()
    int i = 0
    while i < ids.Length
        if ids[i] == asTrigger
            return parents[i]
        endif
        i += 1
    endWhile
    return ""
EndFunction

bool Function IsDecider(string asTrigger, string asPole) global
    string[] ids = GetTriggerIds()
    string[] deciders = GetTriggerDeciders()
    int i = 0
    while i < ids.Length
        if ids[i] == asTrigger
            return StringUtil.Find("," + deciders[i] + ",", "," + asPole + ",") >= 0
        endif
        i += 1
    endWhile
    return false
EndFunction

bool Function HasPoleIn(string[] asPoles, string asPole) global
    int i = 0
    while i < asPoles.Length
        if asPoles[i] == asPole
            return true
        endif
        i += 1
    endWhile
    return false
EndFunction

; The trigger (the requested one or an ancestor) where the pool has its row; "" when none.
string Function ResolveRowTrigger(string asTrigger, string asPool) global
    string t = asTrigger
    while t != ""
        if FindRow(asPool, t) >= 0
            return t
        endif
        t = TriggerParent(t)
    endWhile
    return ""
EndFunction

; ---- the cascade, steps 2-4, for ONE speaker (pure: no game state) ----

; D-38 step 4: the candidate after the last pole that spoke; the first when the last is not there.
string Function Rodizio(string[] asCands, int aiCount, string asLast) global
    if aiCount <= 0
        return ""
    endif
    int i = 0
    while i < aiCount
        if asCands[i] == asLast
            return asCands[(i + 1) % aiCount]
        endif
        i += 1
    endWhile
    return asCands[0]
EndFunction

; "<step>|<pole>" (step 2, 3 or 4) or "" when the speaker has no pool at the trigger or above it.
string Function ChooseForSpeaker(string asTrigger, string[] asPoles, string asLast) global
    string[] cands = Utility.CreateStringArray(asPoles.Length + 1)
    int n = 0
    int i = 0
    while i < asPoles.Length
        if IsDecider(asTrigger, asPoles[i]) && FindRow("p:" + asPoles[i], asTrigger) >= 0
            cands[n] = asPoles[i]
            n += 1
        endif
        i += 1
    endWhile
    if n == 1
        return "2|" + cands[0]
    elseif n > 1
        return "4|" + Rodizio(cands, n, asLast)
    endif
    string t = asTrigger
    while t != ""
        n = 0
        i = 0
        while i < asPoles.Length
            if FindRow("p:" + asPoles[i], t) >= 0
                cands[n] = asPoles[i]
                n += 1
            endif
            i += 1
        endWhile
        if n == 1
            return "3|" + cands[0]
        elseif n > 1
            return "4|" + Rodizio(cands, n, asLast)
        endif
        t = TriggerParent(t)
    endWhile
    return ""
EndFunction

; ---- the cascade, step 1 (pure) ----

; aiActor is the follower index that acted, -1 when none. asPoles/aiOwner are flat: entry i is a
; pole of follower aiOwner[i]; aiCount entries count. Returns i * 256 + j (flat indices of the
; two poles of the pair; the conflict pool is "c:" + asPoles[i] + "+" + asPoles[j]) or -1.
int Function FindConflictPair(string asTrigger, string[] asPoles, int[] aiOwner, int aiCount, int aiActor) global
    string[] polesA = GetConflictPoleA()
    string[] polesB = GetConflictPoleB()
    string t = asTrigger
    while t != ""
        int k = 0
        while k < polesA.Length
            if FindRow("c:" + polesA[k] + "+" + polesB[k], t) >= 0
                int i = 0
                while i < aiCount
                    if asPoles[i] == polesA[k]
                        int j = 0
                        while j < aiCount
                            if asPoles[j] == polesB[k] && aiOwner[j] != aiOwner[i]
                                if aiActor < 0 || aiOwner[i] == aiActor || aiOwner[j] == aiActor
                                    return i * 256 + j
                                endif
                            endif
                            j += 1
                        endWhile
                    endif
                    i += 1
                endWhile
            endif
            k += 1
        endWhile
        t = TriggerParent(t)
    endWhile
    return -1
EndFunction

; ---- who speaks (D-39, pure) ----

float Function SpeakerWeight(string[] asPoles) global
    if HasPoleIn(asPoles, "Sociavel")
        return 3.0
    endif
    if HasPoleIn(asPoles, "Arisco")
        return 1.0
    endif
    return 2.0
EndFunction

float Function CooldownFactor(string[] asPoles) global
    if HasPoleIn(asPoles, "Sociavel")
        return 0.5
    endif
    if HasPoleIn(asPoles, "Arisco")
        return 2.0
    endif
    return 1.0
EndFunction

; The highest weight * (1 + min(wait hours, cap)); a tie goes to the lowest index. -1 when empty.
int Function PickSpeaker(float[] afWeights, float[] afWaitHours, int aiCount) global
    float best = -1.0
    int bestI = -1
    int i = 0
    while i < aiCount
        float w = afWaitHours[i]
        if w > GetWaitCapHours()
            w = GetWaitCapHours()
        endif
        float score = afWeights[i] * (1.0 + w)
        if score > best + 0.000001
            best = score
            bestI = i
        endif
        i += 1
    endWhile
    return bestI
EndFunction

; ---- state (the follower's line, D-37) ----

string Function GetLastPole(string asSid) global
    return StorageUtil.GetStringValue(None, GetKeyLast() + asSid, "")
EndFunction

float Function GetWaitHoursSince(string asSid, float afNow) global
    string sKey = GetKeyWhen() + asSid
    if !StorageUtil.HasFloatValue(None, sKey)
        return GetWaitCapHours()
    endif
    float last = StorageUtil.GetFloatValue(None, sKey, 0.0)
    if afNow < last
        return GetWaitCapHours()
    endif
    return (afNow - last) * 24.0
EndFunction

bool Function IsGroupCooling(string asTrigger, float afNow) global
    string sKey = GetKeyCooldown() + asTrigger
    if !StorageUtil.HasFloatValue(None, sKey)
        return false
    endif
    return afNow < StorageUtil.GetFloatValue(None, sKey, 0.0)
EndFunction

; ---- delivery ----

Topic Function GetRowTopic(int aiRow) global
    if aiRow < 0
        return None
    endif
    string plugin = RotM_Derive.GetSelfPluginName()
    if !RotM_Derive.IsPluginPresent(plugin)
        return None
    endif
    return Game.GetFormFromFile(GetRowFormBase() + aiRow, plugin) as Topic
EndFunction

bool Function IsBusy(Actor akSpeaker) global
    if akSpeaker == None
        return true
    endif
    if akSpeaker.IsDead() || akSpeaker.IsInDialogueWithPlayer()
        return true
    endif
    ; A follower in bed says nothing on its own.
    if RotM_Rest.IsResting(akSpeaker)
        return true
    endif
    return !akSpeaker.Is3DLoaded()
EndFunction

; ---- Phase 12 E1 - voice delegation (D125) ----
; One global holder, in StorageUtil (ObjKey None): the FILE NAME of the plugin that delegates.
; The delegation only counts while that plugin is loaded, so a delegate that is uninstalled can
; never leave the mod mute: the next read finds the plugin absent and the voice is ours again.
; Another plugin cannot take or clear a live delegation (reason=held).
string Function GetKeyVoiceDelegate() global
    return "RotM_Talk:voiceDelegate"
EndFunction

string Function GetVoiceDelegateOwner() global
    return StorageUtil.GetStringValue(None, GetKeyVoiceDelegate(), "")
EndFunction

bool Function IsVoiceDelegated() global
    string owner = GetVoiceDelegateOwner()
    if owner == ""
        return false
    endif
    return RotM_Derive.IsPluginPresent(owner)
EndFunction

; abOn true: asOwner (a loaded plugin's file name) takes the voice. abOn false: asOwner gives it
; back. True when the state asked for is the state now; false, with nothing changed, otherwise.
bool Function SetVoiceDelegate(string asOwner, bool abOn) global
    string cur = GetVoiceDelegateOwner()
    string reason = "ok"
    bool ok = true
    if asOwner == ""
        reason = "no_owner"
        ok = false
    elseif cur != "" && cur != asOwner && RotM_Derive.IsPluginPresent(cur)
        reason = "held"
        ok = false
    elseif abOn && !RotM_Derive.IsPluginPresent(asOwner)
        reason = "owner_not_loaded"
        ok = false
    elseif abOn
        StorageUtil.SetStringValue(None, GetKeyVoiceDelegate(), asOwner)
    else
        StorageUtil.UnsetStringValue(None, GetKeyVoiceDelegate())
    endif
    Debug.Trace("RotM_Talk: voice delegate on" + RotM_Panel.LogBool(abOn) + " owner=" + asOwner + " ok" + RotM_Panel.LogBool(ok) + " reason=" + reason + " holder=" + GetVoiceDelegateOwner())
    return ok
EndFunction

; Plays the row's line as the speaker. False when the row has no Topic in the loaded plugin.
; With the voice delegated (D125) the line counts as delivered and Say is not called.
bool Function Deliver(Actor akSpeaker, int aiRow) global
    Topic tp = GetRowTopic(aiRow)
    if tp == None
        return false
    endif
    if IsVoiceDelegated()
        Debug.Trace("RotM_Talk: talk delegated row=" + aiRow + " owner=" + GetVoiceDelegateOwner())
        return true
    endif
    if !RotM_Config.IsVoiceOn()
        Debug.Trace("RotM_Talk: talk muted row=" + aiRow)
        return true
    endif
    akSpeaker.Say(tp)
    return true
EndFunction

; ---- Phase 12 E1 - the public event (D124) ----
string Function GetTalkTriggerEvent() global
    return "RotM_TalkTrigger"
EndFunction

; Public form of the pole that spoke: the pole token, or taste:<topic token>:<+|-> for taste_hit.
string Function PublicPole(string asPole) global
    if StringUtil.Find(asPole, "taste:") == 0
        string rest = StringUtil.Substring(asPole, 6)
        int colon = StringUtil.Find(rest, ":")
        if colon <= 0
            return ""
        endif
        return "taste:" + RotM_Derive.TopicToken(StringUtil.Substring(rest, 0, colon)) + StringUtil.Substring(rest, colon)
    endif
    return RotM_Derive.PoleToken(asPole)
EndFunction

; Public form of a pool: p:<pole>, c:<pole>+<pole>, t:<topic>:<+|->, each in tokens.
string Function PublicPool(string asPool) global
    string kind = StringUtil.Substring(asPool, 0, 2)
    string rest = StringUtil.Substring(asPool, 2)
    if kind == "p:"
        return "p:" + RotM_Derive.PoleToken(rest)
    elseif kind == "c:"
        int plus = StringUtil.Find(rest, "+")
        if plus <= 0
            return ""
        endif
        return "c:" + RotM_Derive.PoleToken(StringUtil.Substring(rest, 0, plus)) + "+" + RotM_Derive.PoleToken(StringUtil.Substring(rest, plus + 1))
    elseif kind == "t:"
        int colon = StringUtil.Find(rest, ":")
        if colon <= 0
            return ""
        endif
        return "t:" + RotM_Derive.TopicToken(StringUtil.Substring(rest, 0, colon)) + StringUtil.Substring(rest, colon)
    endif
    return ""
EndFunction

; Sends RotM_TalkTrigger: (Form follower, string trigger, string trait, string pool). A receiver
; declares exactly these four parameters, in this order.
bool Function SendTalkTrigger(Actor akSpeaker, string asTrigger, string asPole, string asPool) global
    int handle = ModEvent.Create(GetTalkTriggerEvent())
    if !handle
        return false
    endif
    ModEvent.PushForm(handle, akSpeaker)
    ModEvent.PushString(handle, asTrigger)
    ModEvent.PushString(handle, PublicPole(asPole))
    ModEvent.PushString(handle, PublicPool(asPool))
    return ModEvent.Send(handle)
EndFunction

Function Remember(Actor akSpeaker, string asSid, string asPole, string asTrigger, float afNow) global
    StorageUtil.SetStringValue(None, GetKeyLast() + asSid, asPole)
    StorageUtil.SetFloatValue(None, GetKeyWhen() + asSid, afNow)
    float until = afNow + GetCooldownBaseDays() * CooldownFactor(RotM_Panel.GetPolesForActor(akSpeaker))
    StorageUtil.SetFloatValue(None, GetKeyCooldown() + asTrigger, until)
EndFunction

Function SkipLine(string asReason, string asTrigger) global
    Debug.Trace("RotM_Talk: talk skip reason=" + asReason + " trigger=" + asTrigger)
EndFunction

; Common tail: busy check, delivery, state and the log line.
Function Speak(Actor akSpeaker, int aiStep, string asPole, string asPool, string asTrigger, float afNow) global
    string rowTrigger = ResolveRowTrigger(asTrigger, asPool)
    int row = FindRow(asPool, rowTrigger)
    if row < 0
        SkipLine("none", asTrigger)
        return
    endif
    if IsBusy(akSpeaker)
        SkipLine("busy", asTrigger)
        return
    endif
    if !Deliver(akSpeaker, row)
        SkipLine("none", asTrigger)
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akSpeaker)
    Remember(akSpeaker, sid, asPole, asTrigger, afNow)
    Debug.Trace("RotM_Talk: talk trigger=" + asTrigger + " step=" + aiStep + " pole=" + asPole + " follower=" + sid + " pool=" + asPool + " row=" + row)
    bool sent = SendTalkTrigger(akSpeaker, asTrigger, asPole, asPool)
    Debug.Trace("RotM_Talk: talk event name=" + GetTalkTriggerEvent() + " trigger=" + asTrigger + " trait=" + PublicPole(asPole) + " pool=" + PublicPool(asPool) + " follower=" + sid + " delegated" + RotM_Panel.LogBool(IsVoiceDelegated()) + " sent" + RotM_Panel.LogBool(sent))
EndFunction

; ---- the entry points ----

; An event happened at asTrigger. akActor is the follower that ACTED (loot, buy, ...), None for an
; ambient event. One follower speaks, by D-38 and D-39.
Function Request(string asTrigger, Actor akActor = None) global
    if !RotM_Config.IsTalkOn()
        SkipLine("off", asTrigger)
        return
    endif
    float now = Utility.GetCurrentGameTime()
    if IsGroupCooling(asTrigger, now)
        SkipLine("cooldown", asTrigger)
        return
    endif
    Actor[] followers = RotM_Follower.GetFollowers()
    int n = followers.Length
    if n == 0
        SkipLine("none", asTrigger)
        return
    endif
    string[] flat = Utility.CreateStringArray(n * 4)
    int[] owner = Utility.CreateIntArray(n * 4)
    int fc = 0
    int actorIdx = -1
    int k = 0
    while k < n
        if followers[k] == akActor
            actorIdx = k
        endif
        string[] poles = RotM_Panel.GetPolesForActor(followers[k])
        int p = 0
        while p < poles.Length && fc < n * 4
            flat[fc] = poles[p]
            owner[fc] = k
            fc += 1
            p += 1
        endWhile
        k += 1
    endWhile
    if akActor != None && actorIdx < 0
        SkipLine("none", asTrigger)
        return
    endif
    ; step 1: an alive conflict wins over everything
    int pair = FindConflictPair(asTrigger, flat, owner, fc, actorIdx)
    if pair >= 0
        int ci = pair / 256
        int cj = pair - ci * 256
        string cpool = "c:" + flat[ci] + "+" + flat[cj]
        int who = actorIdx
        if who < 0
            float[] cw = Utility.CreateFloatArray(2)
            float[] cwait = Utility.CreateFloatArray(2)
            cw[0] = SpeakerWeight(RotM_Panel.GetPolesForActor(followers[owner[ci]]))
            cw[1] = SpeakerWeight(RotM_Panel.GetPolesForActor(followers[owner[cj]]))
            cwait[0] = GetWaitHoursSince(RotM_Derive.GetStableIdentity(followers[owner[ci]]), now)
            cwait[1] = GetWaitHoursSince(RotM_Derive.GetStableIdentity(followers[owner[cj]]), now)
            if PickSpeaker(cw, cwait, 2) == 0
                who = owner[ci]
            else
                who = owner[cj]
            endif
        endif
        string spole = flat[ci]
        if owner[cj] == who
            spole = flat[cj]
        endif
        Speak(followers[who], 1, spole, cpool, asTrigger, now)
        return
    endif
    ; steps 2-4: the follower that acted speaks for itself; an ambient event picks one (D-39)
    if actorIdx >= 0
        string res = ChooseForSpeaker(asTrigger, RotM_Panel.GetPolesForActor(followers[actorIdx]), GetLastPole(RotM_Derive.GetStableIdentity(followers[actorIdx])))
        if res == ""
            SkipLine("none", asTrigger)
            return
        endif
        Speak(followers[actorIdx], (StringUtil.GetNthChar(res, 0)) as int, StringUtil.Substring(res, 2), "p:" + StringUtil.Substring(res, 2), asTrigger, now)
        return
    endif
    string[] results = Utility.CreateStringArray(n)
    float[] weights = Utility.CreateFloatArray(n)
    float[] waits = Utility.CreateFloatArray(n)
    int[] map = Utility.CreateIntArray(n)
    int m = 0
    k = 0
    while k < n
        string sid = RotM_Derive.GetStableIdentity(followers[k])
        string[] fp = RotM_Panel.GetPolesForActor(followers[k])
        string r = ChooseForSpeaker(asTrigger, fp, GetLastPole(sid))
        if r != ""
            results[m] = r
            weights[m] = SpeakerWeight(fp)
            waits[m] = GetWaitHoursSince(sid, now)
            map[m] = k
            m += 1
        endif
        k += 1
    endWhile
    int pick = PickSpeaker(weights, waits, m)
    if pick < 0
        SkipLine("none", asTrigger)
        return
    endif
    string rr = results[pick]
    string rp = StringUtil.Substring(rr, 2)
    Speak(followers[map[pick]], (StringUtil.GetNthChar(rr, 0)) as int, rp, "p:" + rp, asTrigger, now)
EndFunction

; A taste or an aversion was hit (RotM_Taste.ApplyHit): the follower that has it explains itself.
; Same cooldown rule as every other trigger (the trigger is taste_hit).
Function RequestTaste(Actor akFollower, string asTopic, int aiSign) global
    if akFollower == None
        return
    endif
    if !RotM_Config.IsTalkOn()
        SkipLine("off", "taste_hit")
        return
    endif
    string trig = "taste_hit"
    float now = Utility.GetCurrentGameTime()
    if IsGroupCooling(trig, now)
        SkipLine("cooldown", trig)
        return
    endif
    string signStr = "+"
    if aiSign < 0
        signStr = "-"
    endif
    Speak(akFollower, 2, "taste:" + asTopic + ":" + signStr, "t:" + asTopic + ":" + signStr, trig, now)
EndFunction

; ---- Phase 10 E2b: the SOURCE of the ambient triggers (D098) ----
;
; city_enter / city_enter_night: the player's OnLocationChange (the ability on the player,
;   RotM_MealEffect) -> HandleLocationChange. Fires on entering a city or town (the keywords of
;   RotM_Shop.IsCityOrTown), once per visit: moving between the city and its children (shops, inns)
;   does not fire again; leaving the city clears the memory. Night = game hour 20 to 5.
; dragon_seen / combat_start: OnCombatStateChanged of the ability that rides on the followers
;   (D054, RotM_MealEffect) -> HandleCombatStart. A dragon target (RotM_Taste.ClassifyActor) is
;   dragon_seen, any other target is combat_start (or its child, E3). Group cooldown stops a second follower or a new
;   fight right after.
; rest_start: OnSleepStart of the quest form (RotM_MealBoot). The sleep hook is armed only when a
;   survival mod is present (RotM_Needs.Rearm, C1 control kept as it is): no survival, no rest_start.
; No loop, no polling: each one is an event the game already delivers to a script of the mod.

float Function GetNightStartHour() global
    return 20.0
EndFunction

float Function GetNightEndHour() global
    return 5.0
EndFunction

string Function GetKeyCity() global
    return "RotM_Talk:city"
EndFunction

; Game hour (0-24) of a game time in days.
float Function GameHourOf(float afGameTime) global
    return (afGameTime - Math.Floor(afGameTime)) * 24.0
EndFunction

bool Function IsNightHour(float afHour) global
    return afHour >= GetNightStartHour() || afHour < GetNightEndHour()
EndFunction

; ---- Phase 10 E3: the CHILD trigger, read when the parent's event fires (D099) ----
; Pure functions of what the event already knows; mirror in rotm_talk_model.py (GOLDEN_CHILD).

int Function GetLootBigGold() global
    return 100
EndFunction

int Function GetTradeBigGold() global
    return 200
EndFunction

int Function GetTradeCheapGold() global
    return 20
EndFunction

float Function GetHurtHealthPct() global
    return 0.5
EndFunction

string Function ChildLoot(int aiAmount) global
    if aiAmount >= GetLootBigGold()
        return "loot_big"
    endif
    return "loot"
EndFunction

string Function ChildSell(int aiPrice) global
    if aiPrice >= GetTradeBigGold()
        return "sell_big"
    endif
    return "sell"
EndFunction

string Function ChildBuy(int aiPrice, bool abInn) global
    if abInn
        return "buy_inn"
    endif
    if aiPrice >= GetTradeBigGold()
        return "buy_big"
    endif
    if aiPrice <= GetTradeCheapGold()
        return "buy_cheap"
    endif
    return "buy"
EndFunction

string Function ChildLeave(string asReason) global
    if asReason == "crime_gold"
        return "leave_crime"
    endif
    if asReason == "bleedout"
        return "leave_hurt"
    endif
    return "leave"
EndFunction

string Function ChildCombat(bool abDragon, float afPlayerHealthPct, int aiTargetLevel, int aiPlayerLevel) global
    if abDragon
        return "dragon_seen"
    endif
    if afPlayerHealthPct < GetHurtHealthPct()
        return "combat_start_hurt"
    endif
    if aiTargetLevel > aiPlayerLevel
        return "combat_start_strong"
    endif
    return "combat_start"
EndFunction

string Function ChildCity(bool abCity, bool abTown, float afHour) global
    if IsNightHour(afHour)
        return "city_enter_night"
    endif
    if abCity
        return "city_enter_city"
    endif
    if abTown
        return "city_enter_town"
    endif
    return "city_enter"
EndFunction

; The vendor keeps an inn (JobInnkeeperFaction, Skyrim.esm 0x05091B).
bool Function IsInnkeeper(Actor akVendor) global
    if akVendor == None
        return false
    endif
    Faction f = Game.GetFormFromFile(0x0005091B, "Skyrim.esm") as Faction
    return f != None && akVendor.IsInFaction(f)
EndFunction

; The location carries LocTypeCity (0x13168) / LocTypeTown (0x13166), the keywords RotM_Shop reads.
bool Function LocHasSkyrimKeyword(Location akLoc, int aiFormId) global
    if akLoc == None
        return false
    endif
    Keyword k = Game.GetFormFromFile(aiFormId, "Skyrim.esm") as Keyword
    return k != None && akLoc.HasKeyword(k)
EndFunction

; The player changed location. A city or town not yet announced is an ambient event.
Function HandleLocationChange(Location akNew) global
    Location last = StorageUtil.GetFormValue(None, GetKeyCity()) as Location
    if !RotM_Shop.IsCityOrTown(akNew)
        if last != None && !RotM_Shop.IsInCity(last, akNew)
            StorageUtil.UnsetFormValue(None, GetKeyCity())
        endif
        return
    endif
    if akNew == last
        return
    endif
    StorageUtil.SetFormValue(None, GetKeyCity(), akNew)
    bool isCity = LocHasSkyrimKeyword(akNew, 0x00013168)
    bool isTown = LocHasSkyrimKeyword(akNew, 0x00013166)
    Request(ChildCity(isCity, isTown, GameHourOf(Utility.GetCurrentGameTime())))
    ; Phase 12c E2 (D155): a city not yet announced is also a gift check.
    RotM_Gift.CheckGift("city_enter")
EndFunction

; A follower's combat state changed (0 out, 1 in combat, 2 searching): only the start counts.
Function HandleCombatStart(Actor akFollower, Actor akTarget, int aiState) global
    if akFollower == None || akTarget == None || aiState != 1
        return
    endif
    if akTarget == Game.GetPlayer()
        return
    endif
    Actor player = Game.GetPlayer()
    bool dragon = RotM_Taste.ClassifyActor(akTarget) == "dragoes"
    Request(ChildCombat(dragon, player.GetActorValuePercentage("Health"), akTarget.GetLevel(), player.GetLevel()))
EndFunction

; The player started to sleep or rest (the quest form's OnSleepStart).
Function HandleRestStart() global
    Request("rest_start")
    ; Phase 12c E2 (D155): the rest is also a gift check.
    RotM_Gift.CheckGift("rest_start")
EndFunction

; Once per load (RotM_Needs.Rearm): what feeds each ambient trigger, and whether the sleep hook is armed.
Function TraceSources(bool abSleepArmed) global
    string armed = RotM_Panel.LogBool(abSleepArmed)
    Debug.Trace("RotM_Talk: talk source=city_enter from=OnLocationChange(player ability)")
    Debug.Trace("RotM_Talk: talk source=city_enter_night from=OnLocationChange(player ability, hour 20-5)")
    Debug.Trace("RotM_Talk: talk source=dragon_seen from=OnCombatStateChanged(follower ability, dragon target)")
    Debug.Trace("RotM_Talk: talk source=combat_start from=OnCombatStateChanged(follower ability)")
    Debug.Trace("RotM_Talk: talk source=rest_start from=OnSleepStart(quest form) armed" + armed)
    ; E3 (D099): the children are conditions of the parent's event, not events of their own.
    Debug.Trace("RotM_Talk: talk source=city_enter_city from=city_enter(LocTypeCity, day)")
    Debug.Trace("RotM_Talk: talk source=city_enter_town from=city_enter(LocTypeTown, day)")
    Debug.Trace("RotM_Talk: talk source=combat_start_hurt from=combat_start(player health < 50%)")
    Debug.Trace("RotM_Talk: talk source=combat_start_strong from=combat_start(target level > player level)")
    Debug.Trace("RotM_Talk: talk source=loot_big from=loot(gold >= 100)")
    Debug.Trace("RotM_Talk: talk source=sell_big from=sell(price >= 200)")
    Debug.Trace("RotM_Talk: talk source=buy_inn from=buy(innkeeper vendor)")
    Debug.Trace("RotM_Talk: talk source=buy_big from=buy(price >= 200)")
    Debug.Trace("RotM_Talk: talk source=buy_cheap from=buy(price <= 20)")
    Debug.Trace("RotM_Talk: talk source=leave_crime from=leave(reason crime_gold)")
    Debug.Trace("RotM_Talk: talk source=leave_hurt from=leave(reason bleedout)")
EndFunction

; The test line of a pool: plays the pool's first row as the speaker, with no cascade, no
; cooldown and no state (one test line per pool, E2). False when the pool has no row.
bool Function TestPool(string asPool, Actor akSpeaker) global
    string[] pools = GetRowPools()
    string[] trigs = GetRowTriggers()
    int i = 0
    while i < pools.Length
        if pools[i] == asPool
            if akSpeaker == None
                return false
            endif
            bool ok = Deliver(akSpeaker, i)
            Debug.Trace("RotM_Talk: talk test pool=" + asPool + " trigger=" + trigs[i] + " row=" + i + " follower=" + RotM_Derive.GetStableIdentity(akSpeaker) + " delivered" + RotM_Panel.LogBool(ok))
            return ok
        endif
        i += 1
    endWhile
    return false
EndFunction

; The test line of ONE row (E5): plays row aiRow as the speaker, with the same `talk test` line as
; TestPool, no cascade, no cooldown and no state. False, and no line, when the speaker is None or
; the row is out of range.
bool Function TestRow(int aiRow, Actor akSpeaker) global
    string[] pools = GetRowPools()
    if akSpeaker == None || aiRow < 0 || aiRow >= pools.Length
        return false
    endif
    string[] trigs = GetRowTriggers()
    bool ok = Deliver(akSpeaker, aiRow)
    Debug.Trace("RotM_Talk: talk test pool=" + pools[aiRow] + " trigger=" + trigs[aiRow] + " row=" + aiRow + " follower=" + RotM_Derive.GetStableIdentity(akSpeaker) + " delivered" + RotM_Panel.LogBool(ok))
    return ok
EndFunction
