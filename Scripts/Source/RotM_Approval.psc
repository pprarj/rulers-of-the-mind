Scriptname RotM_Approval extends Quest Hidden
; Rulers of the Mind - Fase 4 E1+E2+E3 - contador + BG3 + leal com aprovacao baixa (D-24/P-13)
; E1: Persistencia via JsonUtil sob RulersOfTheMind key approval_<pluginName:localID>
;     Range -100..100, default 0, clamp. Identidade estavel pluginName:localID via RotM_Derive.
;     Nao le Regard do NFF (D-11). Save/reload preserva (JsonUtil auto-save on savegame).
;     D-11/D-24, Revisao 25/26
; E2: BG3-style up/down por eventos vanilla sem polling - dois eventos Story Manager:
;     +10 OnStoryPlayerGetsFavor (favor_earned, ex.: doar ouro a mendigo/ajuda)
;     -15 OnStoryCrimeGold (crime_gold, ex.: crime com multa)
;     Aplica a todos os followers atuais via RotM_Follower.GetFollowers(), clampa -100..100,
;     loga RotM_Approval: delta=<n> new=<m> reason=<tag> em Papyrus.0.log via ModApprovalWithReason.
;     Sem polling, so evento. Mesmo arquivo E1, sem refazer E1.

; ---- file / key ----

string Function GetApprovalFile() global
    return "RulersOfTheMind"
EndFunction

string Function GetApprovalKeyPrefix() global
    return "approval_"
EndFunction

string Function GetApprovalKeyForStableId(string stableId) global
    if stableId == ""
        return ""
    endif
    return "approval_" + stableId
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
    string jFile = GetApprovalFile()
    string jKey = GetApprovalKeyForStableId(stableId)
    int v = 0
    if JsonUtil.HasIntValue(jFile, jKey)
        v = JsonUtil.GetIntValue(jFile, jKey, 0)
    else
        v = 0
    endif
    v = ClampApproval(v)
    Debug.Trace("RotM_Approval: " + stableId + " approval=" + v)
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
    string jFile = GetApprovalFile()
    string jKey = GetApprovalKeyForStableId(stableId)
    JsonUtil.SetIntValue(jFile, jKey, clamped)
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
    int cur = GetApprovalByStableId(stableId)
    int next = ClampApproval(cur + delta)
    SetApprovalByStableId(stableId, next)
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

; E2-compatible variant with reason tag for log RotM_Approval: delta=<n> new=<m> reason=<tag>
int Function ModApprovalWithReasonByStableId(string stableId, int delta, string reason) global
    if stableId == ""
        Debug.Trace("RotM_Approval: " + stableId + " delta=" + delta + " new=0 reason=" + reason + " (empty sid)")
        return 0
    endif
    int cur = GetApprovalByStableId(stableId)
    int next = ClampApproval(cur + delta)
    SetApprovalByStableId(stableId, next)
    Debug.Trace("RotM_Approval: " + stableId + " delta=" + delta + " new=" + next + " reason=" + reason)
    return next
EndFunction

int Function ModApprovalWithReason(Actor akActor, int delta, string reason) global
    if akActor == None
        Debug.Trace("RotM_Approval: None delta=" + delta + " new=0 reason=" + reason)
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        Debug.Trace("RotM_Approval: None delta=" + delta + " new=0 reason=" + reason + " (no sid)")
        return 0
    endif
    return ModApprovalWithReasonByStableId(sid, delta, reason)
EndFunction

; ---- helpers ----

bool Function HasApprovalByStableId(string stableId) global
    if stableId == ""
        return false
    endif
    string jFile = GetApprovalFile()
    string jKey = GetApprovalKeyForStableId(stableId)
    return JsonUtil.HasIntValue(jFile, jKey)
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
    string jFile = GetApprovalFile()
    string jKey = GetApprovalKeyForStableId(stableId)
    bool ok = JsonUtil.UnsetIntValue(jFile, jKey)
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
; Como o script estende Quest, ele precisa estar anexado a uma quest
; running (a que o ESP/ESM fornecer). Os eventos sao dispatch do Story Manager
; para TODAS as quests running, sem vinculo a quest especifica, entao o
; filtering e opcional - aplica sempre que o evento chega.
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
            ModApprovalWithReason(a, delta, reason)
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
    ApplyFavorEarned()
EndEvent

Event OnStoryCrimeGold(ObjectReference akVictim, ObjectReference akCriminal, Form akFaction, int aiGoldAmount, int aiCrime)
    ApplyCrimeGold()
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
    int ap = GetApproval(akActor)
    string sid = RotM_Derive.GetStableIdentity(akActor)
    return GetApprovalResponseByStableId(sid, isH, ap)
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
    bool shouldAct = ShouldActAutonomouslyByStableId(sid, isH, ap)
    string resp = GetApprovalResponseByStableId(sid, isH, ap)
    string isHStr = "false"
    if isH
        isHStr = "true"
    endif
    string shouldStr = "false"
    if shouldAct
        shouldStr = "true"
    endif
    Debug.Trace("RotM_Approval: " + sid + " housecarl=" + isHStr + " approval=" + ap + " shouldAct=" + shouldStr + " response=" + resp)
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
    string isHStr = "false"
    if isH
        isHStr = "true"
    endif
    string shouldStr = "false"
    if shouldAct
        shouldStr = "true"
    endif
    string isFStr = "false"
    if isF
        isFStr = "true"
    endif
    Debug.Trace("RotM_Approval: " + tag + " sid=" + sid + " housecarl=" + isHStr + " approval=" + ap + " shouldAct=" + shouldStr + " response=" + resp + " isFollower=" + isFStr)
EndFunction
