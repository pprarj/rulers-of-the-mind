Scriptname RotM_Follower Hidden
; Rulers of the Mind - Fase 2 - deteccao do vinculo (D-4)
; Sinal vanilla puro: IsPlayerTeammate / CurrentFollowerFaction (0x5C84E) / CurrentHireling (0xBD738)
; Sem dependencia de NFF/SFF/framework proprio. Persistencia vem do que o jogo ja persiste
; (faction membership e teammate flag). GetFollowers devolve 0-2 vanilla lendo os aliases
; 0=Follower e 1=Animal da quest DialogueFollower (0x750BA). NFF/SFF tambem marcam o sinal
; vanilla, entao IsFollower responde true sem ramificacao.

; ---- constants ----

; Skyrim.esm FormIDs low 24 bit. High byte resolvido por GetFormFromFile.
; CurrentFollowerFaction = 0x0005C84E  (FACT)
; CurrentHireling       = 0x000BD738  (FACT)
; DialogueFollower      = 0x000750BA  (QUST) aliases 0=Follower 1=Animal

Faction Function GetCurrentFollowerFaction() global
    Form f = Game.GetFormFromFile(0x0005C84E, "Skyrim.esm")
    return f as Faction
EndFunction

Faction Function GetHirelingFaction() global
    Form f = Game.GetFormFromFile(0x000BD738, "Skyrim.esm")
    return f as Faction
EndFunction

Quest Function GetDialogueFollowerQuest() global
    Form f = Game.GetFormFromFile(0x000750BA, "Skyrim.esm")
    return f as Quest
EndFunction

; ---- IsFollower ----

bool Function IsFollower(Actor akActor) global
    if akActor == None
        return false
    endif
    ; Morto ainda pode estar na faccao; consideramos nao follower se morto?
    ; Vanilla IsDead ainda retorna true para IsPlayerTeammate; deixamos o criterio
    ; decidir. Aqui so perguntamos o sinal.
    ; D-4 puro: so sinal vanilla. NFF tambem marca CurrentFollowerFaction/
    ; PlayerFollowerFaction + SetPlayerTeammate, mas ao dispensar ele mantem o
    ; ator em CurrentFollowerFaction/PlayerFollowerFac com rank -1 (ver
    ; nwsFollowerControllerScript.RemoveAction l. 616-623: AddToFaction se
    ; ausente, depois SetFactionRank -1). IsInFaction sozinho contaria rank -1
    ; como membro (caso Uthgerd base rank -1, ALEM-POTENCIAL), gerando
    ; falso-positivo apos NFF Dismiss. Filtro: rank != -1.
    if akActor.IsPlayerTeammate()
        return true
    endif
    Faction cf = GetCurrentFollowerFaction()
    if cf != None && akActor.IsInFaction(cf) && akActor.GetFactionRank(cf) != -1
        return true
    endif
    Faction hf = GetHirelingFaction()
    if hf != None && akActor.IsInFaction(hf) && akActor.GetFactionRank(hf) != -1
        return true
    endif
    return false
EndFunction

; ---- GetFollowers (0-2 vanilla, estendido para NFF) ----

Actor[] Function GetFollowers() global
    Quest q = GetDialogueFollowerQuest()
    if q == None
        Actor[] emptyNone = PapyrusUtil.ActorArray(0)
        return emptyNone
    endif
    ; Investigacao NFF: DialogueFollowerScript.pex do NFF so encaminha
    ; SetFollower -> nwsFollowerControllerScript.RecruitFollower e
    ; DismissFollower -> RemoveFollower (deferido 0.2s via doAction/OnUpdate).
    ; RecruitAction l. 425-493: SearchAlias(myActor,0) procura alias vazio
    ; em DialogueFollower, ForceRefTo, SetPlayerTeammate(true) e
    ; AddToFaction(CurrFollowerFac/PlayerFollowerFac). RemoveAction l. 540-636:
    ; SetPlayerTeammate(false) + Clear(alias) + SetFactionRank -1.
    ; Logo NFF REUSA os aliases da DialogueFollower (0..slotsUsed+1, max 10+2
    ; via nwsFollowerMaxCount), nao array separado no controller. GetFollowers
    ; vanilla lendo so 0/1 falha quando NFF usa slot >=2 ou quando a leitura
    ; ocorre antes do RegisterForSingleUpdate. Fix: varrer todos os aliases
    ; da quest e filtrar por IsFollower (rank != -1 + teammate). Sem ramificar
    ; por framework (D-4); fallback vanilla quando NFF ausente. Nao inventamos
    ; API do controller: nao ha array publico legivel, so aliases.
    Actor[] result = PapyrusUtil.ActorArray(0)
    int maxAliases = 16 ; cobre vanilla 2 + NFF ate 12 (10+2) com folga
    int i = 0
    while i < maxAliases
        Alias al = q.GetAlias(i)
        if al
            ReferenceAlias ra = al as ReferenceAlias
            if ra
                Actor a = ra.GetActorReference() as Actor
                if a != None && IsFollower(a)
                    result = PapyrusUtil.PushActor(result, a)
                endif
            endif
        endif
        i += 1
    endWhile
    return result
EndFunction

; ---- helpers for instrumentation (Touchstone) ----

; Log one actor state with RotM_ prefix for Papyrus.0.log filtering.
Function TraceFollower(Actor akActor, string tag) global
    if akActor == None
        Debug.Trace("RotM_Follower: " + tag + " ak=None IsFollower=false Followers=0")
        return
    endif
    bool isF = IsFollower(akActor)
    Actor[] followers = GetFollowers()
    int n = followers.Length
    string name = akActor.GetDisplayName()
    if name == ""
        name = akActor.GetActorBase().GetName()
    endif
    Debug.Trace("RotM_Follower: " + tag + " name=" + name + " IsFollower=" + isF + " Followers=" + n)
EndFunction

Function TraceAll(string tag) global
    Actor[] followers = GetFollowers()
    int n = followers.Length
    Debug.Trace("RotM_Follower: " + tag + " Followers.Length=" + n)
    int i = 0
    while i < n
        Actor a = followers[i]
        if a
            Debug.Trace("RotM_Follower: " + tag + " [" + i + "] " + a.GetDisplayName() + " IsFollower=" + IsFollower(a))
        else
            Debug.Trace("RotM_Follower: " + tag + " [" + i + "] None")
        endif
        i += 1
    endWhile
EndFunction
