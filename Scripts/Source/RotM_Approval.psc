Scriptname RotM_Approval extends Quest Hidden
; Rulers of the Mind - Fase 4 E1+E2+E3 - contador + BG3 + leal com aprovacao baixa (D-24/P-13)
; Persistence: StorageUtil, ObjKey None (value of the save, SKSE co-save), key RotM_approval_<stable id>
;     Range -100..100, default 0, clamp. Identidade estavel pluginName:localID via RotM_Derive.
;     Nao le Regard do NFF (D-11). Save/reload preserva (co-save do SKSE).
;     D-11/D-24, Revisao 25/26
; E2: BG3-style up/down por eventos vanilla sem polling - dois eventos Story Manager:
;     +10 OnStoryPlayerGetsFavor (favor_earned, ex.: doar ouro a mendigo/ajuda)
;     -15 OnStoryCrimeGold (crime_gold, ex.: crime com multa)
;     Aplica a todos os followers atuais via RotM_Follower.GetFollowers(), clampa -100..100,
;     loga RotM_Approval: delta=<n> new=<m> reason=<tag> em Papyrus.0.log via ModApprovalWithReason.
;     Sem polling, so evento.

; ---- file / key ----

string Function GetApprovalKeyPrefix() global
    return "RotM_approval_"
EndFunction

string Function GetApprovalKeyForStableId(string stableId) global
    if stableId == ""
        return ""
    endif
    return GetApprovalKeyPrefix() + stableId
EndFunction

string Function GetApprovalKey(Actor akActor) global
    if akActor == None
        return ""
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return ""
    endif
    return GetApprovalKeyForStableId(sid)
EndFunction

; ---- clamp ----

int Function ClampApproval(int value) global
    if value < -100
        return -100
    elseif value > 100
        return 100
    endif
    return value
EndFunction

; ---- core get/set/mod ----

int Function GetApprovalByStableId(string stableId) global
    if stableId == ""
        Debug.Trace("RotM_Approval: " + stableId + " approval=0 (empty sid)")
        return 0
    endif
    string jKey = GetApprovalKeyForStableId(stableId)
    int v = 0
    if StorageUtil.HasIntValue(None, jKey)
        v = StorageUtil.GetIntValue(None, jKey, 0)
    else
        v = 0
    endif
    v = ClampApproval(v)
    return v
EndFunction

int Function GetApproval(Actor akActor) global
    if akActor == None
        Debug.Trace("RotM_Approval: None approval=0")
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        Debug.Trace("RotM_Approval: None approval=0 (no sid)")
        return 0
    endif
    return GetApprovalByStableId(sid)
EndFunction

int Function SetApprovalByStableId(string stableId, int value) global
    if stableId == ""
        Debug.Trace("RotM_Approval: " + stableId + " approval=0 (empty sid set ignored)")
        return 0
    endif
    int clamped = ClampApproval(value)
    string jKey = GetApprovalKeyForStableId(stableId)
    StorageUtil.SetIntValue(None, jKey, clamped)
    Debug.Trace("RotM_Approval: " + stableId + " approval=" + clamped)
    return clamped
EndFunction

; Sum by AdjustIntValue (no read-add-write), then clamp; the stored value is rewritten only when
; the sum left the range. Same log line as SetApprovalByStableId.
int Function AdjustApprovalByStableId(string stableId, int delta) global
    string jKey = GetApprovalKeyForStableId(stableId)
    int raw = StorageUtil.AdjustIntValue(None, jKey, delta)
    int clamped = ClampApproval(raw)
    if clamped != raw
        StorageUtil.SetIntValue(None, jKey, clamped)
    endif
    Debug.Trace("RotM_Approval: " + stableId + " approval=" + clamped)
    return clamped
EndFunction

int Function SetApproval(Actor akActor, int value) global
    if akActor == None
        Debug.Trace("RotM_Approval: None approval=0 (set ignored)")
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        Debug.Trace("RotM_Approval: None approval=0 (no sid set ignored)")
        return 0
    endif
    return SetApprovalByStableId(sid, value)
EndFunction

int Function ModApprovalByStableId(string stableId, int delta) global
    if stableId == ""
        Debug.Trace("RotM_Approval: " + stableId + " delta=" + delta + " new=0 (empty sid)")
        return 0
    endif
    GetApprovalByStableId(stableId)
    int next = AdjustApprovalByStableId(stableId, delta)
    Debug.Trace("RotM_Approval: " + stableId + " delta=" + delta + " new=" + next)
    return next
EndFunction

int Function ModApproval(Actor akActor, int delta) global
    if akActor == None
        Debug.Trace("RotM_Approval: None delta=" + delta + " new=0")
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        Debug.Trace("RotM_Approval: None delta=" + delta + " new=0 (no sid)")
        return 0
    endif
    return ModApprovalByStableId(sid, delta)
EndFunction

; Variant with the cause of the change. One line per change (C3 E1, D052):
;   RotM_Approval: <sid> delta=<n> cause=<event> now=<n>
int Function ModApprovalWithReasonByStableId(string stableId, int delta, string reason) global
    if stableId == ""
        Debug.Trace("RotM_Approval: " + stableId + " delta=" + delta + " cause=" + reason + " now=0 (empty sid)")
        return 0
    endif
    int next = AdjustApprovalByStableId(stableId, delta)
    Debug.Trace("RotM_Approval: " + stableId + " delta=" + delta + " cause=" + reason + " now=" + next)
    return next
EndFunction

int Function ModApprovalWithReason(Actor akActor, int delta, string reason) global
    if akActor == None
        Debug.Trace("RotM_Approval: None delta=" + delta + " cause=" + reason + " now=0")
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        Debug.Trace("RotM_Approval: None delta=" + delta + " cause=" + reason + " now=0 (no sid)")
        return 0
    endif
    return ModApprovalWithReasonByStableId(sid, delta, reason)
EndFunction

; ---- helpers ----

bool Function HasApprovalByStableId(string stableId) global
    if stableId == ""
        return false
    endif
    string jKey = GetApprovalKeyForStableId(stableId)
    return StorageUtil.HasIntValue(None, jKey)
EndFunction

bool Function HasApproval(Actor akActor) global
    if akActor == None
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    return HasApprovalByStableId(sid)
EndFunction

bool Function ClearApprovalByStableId(string stableId) global
    if stableId == ""
        return false
    endif
    string jKey = GetApprovalKeyForStableId(stableId)
    bool ok = StorageUtil.UnsetIntValue(None, jKey)
    Debug.Trace("RotM_Approval: " + stableId + " clear ok=" + ok)
    return ok
EndFunction

bool Function ClearApproval(Actor akActor) global
    if akActor == None
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    return ClearApprovalByStableId(sid)
EndFunction

; ---- trace ----

Function TraceApproval(Actor akActor, string tag) global
    string sid = ""
    if akActor
        sid = RotM_Derive.GetStableIdentity(akActor)
    else
        sid = "None"
    endif
    int v = GetApproval(akActor)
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
    Debug.Trace("RotM_Approval: " + tag + " sid=" + sid + " name=" + name + " approval=" + v)
EndFunction

Function TraceApprovalByStableId(string stableId, string tag) global
    int v = GetApprovalByStableId(stableId)
    Debug.Trace("RotM_Approval: " + tag + " sid=" + stableId + " approval=" + v)
EndFunction

; ============================================================
; E2 - sobe e desce BG3 por eventos vanilla sem polling
; ============================================================
; Dois eventos Story Manager observaveis sem quest:
;   OnStoryPlayerGetsFavor -> +10 reason=favor_earned  (doar ouro a mendigo / ajuda)
;   OnStoryCrimeGold       -> -15 reason=crime_gold    (crime com multa)
; Sem polling: Quest script recebe o evento e aplica a todos os followers atuais.
; C3 E1 (D052): o evento NAO e broadcast. O Story Manager entrega OnStory* a quest que ELE
; inicia, a partir de um no (SMQN) sob o no do evento. O .esl tem duas quests com este script
; (RotM_ApprovalFavorQuest sob AFAV, RotM_ApprovalCrimeQuest sob ADCR), sem Start Game
; Enabled; cada handler aplica e chama Stop() para o proximo evento poder iniciar a quest.
; As funcoes de classe (global) tambem funcionam sem quest instance:
; o teste pode chamar ApplyFavorEarned / ApplyCrimeGold diretamente via CGF.
; ============================================================

; ---- deltas ----

int Function GetFavorDelta() global
    return 10
EndFunction

int Function GetCrimeDelta() global
    return -15
EndFunction

string Function GetFavorReason() global
    return "favor_earned"
EndFunction

string Function GetCrimeReason() global
    return "crime_gold"
EndFunction

; ---- apply to all current followers ----

Function ApplyApprovalDeltaToFollowers(int delta, string reason) global
    Actor[] followers = RotM_Follower.GetFollowers()
    int i = 0
    while i < followers.Length
        Actor a = followers[i]
        if a
            int now = ModApprovalWithReason(a, delta, reason)
            if delta < 0
                RotM_Exit.CheckExitByApproval(a, now, reason)
            endif
        endif
        i += 1
    endWhile
    Debug.Trace("RotM_Approval: apply delta=" + delta + " reason=" + reason + " followers=" + followers.Length)
EndFunction

Function ApplyFavorEarned() global
    ApplyApprovalDeltaToFollowers(GetFavorDelta(), GetFavorReason())
EndFunction

Function ApplyCrimeGold() global
    ApplyApprovalDeltaToFollowers(GetCrimeDelta(), GetCrimeReason())
EndFunction

; ---- Quest event handlers (instance, nao global) ----

Event OnStoryPlayerGetsFavor(ObjectReference akActor)
    Debug.Trace("RotM_Approval: story event PlayerGetsFavor")
    ApplyFavorEarned()
    Stop()
EndEvent

; Probe, no delta: the AFAV node may be "Player Activate Actor" instead of favor (the sources
; disagree). Whichever Papyrus event arrives is named in the log.
Event OnStoryActivateActor(Location akLocation, ObjectReference akActor)
    Debug.Trace("RotM_Approval: story event ActivateActor (AFAV is not favor), no delta")
    Stop()
EndEvent

Event OnStoryCrimeGold(ObjectReference akVictim, ObjectReference akCriminal, Form akFaction, int aiGoldAmount, int aiCrime)
    Debug.Trace("RotM_Approval: story event CrimeGold gold=" + aiGoldAmount)
    ApplyCrimeGold()
    Stop()
EndEvent

; ---- teste/helpers ----

Function TraceFollowersApproval(string tag) global
    Actor[] followers = RotM_Follower.GetFollowers()
    int i = 0
    while i < followers.Length
        Actor a = followers[i]
        if a
            string sid = RotM_Derive.GetStableIdentity(a)
            int v = GetApproval(a)
            string name = a.GetDisplayName()
            if name == ""
                ActorBase ab = a.GetActorBase()
                if ab
                    name = ab.GetName()
                endif
            endif
            Debug.Trace("RotM_Approval: " + tag + " [" + i + "] sid=" + sid + " name=" + name + " approval=" + v)
        else
            Debug.Trace("RotM_Approval: " + tag + " [" + i + "] None")
        endif
        i += 1
    endWhile
    Debug.Trace("RotM_Approval: " + tag + " followers=" + followers.Length)
EndFunction

; ============================================================
; E3 - leal com aprovacao baixa (D-24 / P-13)
; ============================================================
; Housecarl (PlayerHousecarlFaction 0x000A2C8D via RotM_Panel.IsHousecarl, D012) com aprovacao baixa
; (ex.: -80) FICA (IsFollower permanece true, nao dispensa), mas para de agir
; por conta propria: ShouldActAutonomously retorna false quando
; IsHousecarl && approval <= -50 (stub D-7 Fase 5 - saque/compra/venda).
; GetApprovalResponse retorna "amargo" quando leal+baixa (stub Fase 10 fala).
; Log: RotM_Approval: <stableId> housecarl=true approval=-80 shouldAct=false response=amargo
;
; Fase 8 E3 (D-11): a NECESSIDADE NAO ATENDIDA e uma das ENTRADAS desta aprovacao, nao
; um medidor separado. `RotM_Needs.GetApprovalShift` devolve 0/-5/-12/-25 conforme a pior
; carencia (reclama/triste/nervoso) e ele entra como deslocamento na LEITURA: a aprovacao
; persistida nao muda (nenhum delta novo gravado), e o portao e a resposta usam a
; aprovacao EFETIVA (aprovacao + needs). Assim a carencia desaparece quando o follower e
; atendido, e nao ha contagem dupla. A linha do log cresce com `needs=` e `approvalEff=`.
; Sem survival (RotM_Needs enabled=false) o deslocamento e 0 e a linha fica igual a de
; antes da fase - e o controle negativo do criterio.
;
; D031: os booleanos desta linha (housecarl, shouldAct, isFollower) saem de
; RotM_Panel.LogBool - fragmento literal "=true"/"=false". string s = "true"
; nao segura a caixa (BSFixedString em cache case-insensitive).
; ============================================================

string Function GetApprovalResponseByStableId(string stableId, bool isHousecarl, int approval) global
    if isHousecarl && approval <= -50
        return "amargo"
    endif
    return ""
EndFunction

string Function GetApprovalResponse(Actor akActor) global
    if akActor == None
        return ""
    endif
    bool isH = RotM_Panel.IsHousecarl(akActor)
    string sid = RotM_Derive.GetStableIdentity(akActor)
    int ap = GetApproval(akActor)
    int shift = GetNeedsShift(akActor)
    int eff = GetEffectiveApprovalByStableId(sid, ap, shift)
    return GetApprovalResponseByStableId(sid, isH, eff)
EndFunction

; ---- Fase 8 E3: a necessidade como ENTRADA (D-11) ----

; Deslocamento vindo das necessidades nao atendidas: 0 (ok) / -5 (reclama) / -12 (triste) /
; -25 (nervoso), e 0 quando o modulo esta inerte (sem survival), quando o ator nao e
; follower ou quando ele esta atendido.
int Function GetNeedsShift(Actor akActor) global
    return RotM_Needs.GetApprovalShift(akActor)
EndFunction

string Function GetNeedsReason(Actor akActor) global
    return RotM_Needs.GetApprovalReason(akActor)
EndFunction

; Aprovacao EFETIVA = persistida + necessidade, clampada no mesmo -100..100.
int Function GetEffectiveApprovalByStableId(string stableId, int approval, int needsShift) global
    if stableId == ""
        return approval
    endif
    return ClampApproval(approval + needsShift)
EndFunction

bool Function ShouldActAutonomouslyByStableId(string stableId, bool isHousecarl, int approval) global
    if stableId == ""
        return true
    endif
    if isHousecarl && approval <= -50
        return false
    endif
    return true
EndFunction

bool Function ShouldActAutonomously(Actor akActor) global
    if akActor == None
        return true
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return true
    endif
    bool isH = RotM_Panel.IsHousecarl(akActor)
    int ap = GetApproval(akActor)
    ; Fase 8 E3 (D-11): a carencia entra AQUI, na leitura, e nao como delta gravado.
    int shift = GetNeedsShift(akActor)
    int eff = GetEffectiveApprovalByStableId(sid, ap, shift)
    bool shouldAct = ShouldActAutonomouslyByStableId(sid, isH, eff)
    string resp = GetApprovalResponseByStableId(sid, isH, eff)
    string needReason = GetNeedsReason(akActor)
    if needReason == ""
        needReason = "none"
    endif
    Debug.Trace("RotM_Approval: " + sid + " housecarl" + RotM_Panel.LogBool(isH) + " approval=" + ap + " shouldAct" + RotM_Panel.LogBool(shouldAct) + " response=" + resp + " needs=" + shift + " needreason=" + needReason + " approvalEff=" + eff)
    return shouldAct
EndFunction

Function TraceE3(Actor akActor, string tag) global
    string sid = ""
    if akActor
        sid = RotM_Derive.GetStableIdentity(akActor)
    else
        sid = "None"
    endif
    bool isH = false
    if akActor
        isH = RotM_Panel.IsHousecarl(akActor)
    endif
    int ap = GetApproval(akActor)
    bool shouldAct = ShouldActAutonomously(akActor)
    string resp = GetApprovalResponse(akActor)
    bool isF = false
    if akActor
        isF = RotM_Follower.IsFollower(akActor)
    endif
    int shift = GetNeedsShift(akActor)
    string needReason = GetNeedsReason(akActor)
    if needReason == ""
        needReason = "none"
    endif
    Debug.Trace("RotM_Approval: " + tag + " sid=" + sid + " housecarl" + RotM_Panel.LogBool(isH) + " approval=" + ap + " shouldAct" + RotM_Panel.LogBool(shouldAct) + " response=" + resp + " isFollower" + RotM_Panel.LogBool(isF) + " needs=" + shift + " needreason=" + needReason + " approvalEff=" + GetEffectiveApprovalByStableId(sid, ap, shift))
EndFunction
