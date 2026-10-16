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
    if akActor.IsPlayerTeammate()
        return true
    endif
    Faction cf = GetCurrentFollowerFaction()
    if cf != None && akActor.IsInFaction(cf)
        return true
    endif
    Faction hf = GetHirelingFaction()
    if hf != None && akActor.IsInFaction(hf)
        return true
    endif
    return false
EndFunction

; ---- GetFollowers (0-2 vanilla) ----

Actor[] Function GetFollowers() global
    Quest q = GetDialogueFollowerQuest()
    if q == None
        Actor[] emptyNone = PapyrusUtil.ActorArray(0)
        return emptyNone
    endif
    ReferenceAlias a0 = q.GetAlias(0) as ReferenceAlias
    ReferenceAlias a1 = q.GetAlias(1) as ReferenceAlias
    Actor f0 = None
    Actor f1 = None
    if a0
        f0 = a0.GetActorReference() as Actor
    endif
    if a1
        f1 = a1.GetActorReference() as Actor
    endif
    bool v0 = f0 != None && IsFollower(f0)
    bool v1 = f1 != None && IsFollower(f1)
    if v0 && v1
        Actor[] out = new Actor[2]
        out[0] = f0
        out[1] = f1
        return out
    elseif v0
        Actor[] out = new Actor[1]
        out[0] = f0
        return out
    elseif v1
        Actor[] out = new Actor[1]
        out[0] = f1
        return out
    else
        Actor[] empty2 = PapyrusUtil.ActorArray(0)
        return empty2
    endif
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
