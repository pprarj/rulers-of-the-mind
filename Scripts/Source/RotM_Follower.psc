Scriptname RotM_Follower Hidden
; Rulers of the Mind - Phase 2 - follower link detection (D-4)
; Pure vanilla signal: IsPlayerTeammate / CurrentFollowerFaction (0x5C84E) / CurrentHireling (0xBD738)
; No dependency on NFF/SFF/own framework. Persistence comes from what the game already persists
; (faction membership and teammate flag). GetFollowers returns 0-2 vanilla followers by reading the aliases
; 0=Follower and 1=Animal of the DialogueFollower quest (0x750BA). NFF/SFF also set the vanilla
; signal, so IsFollower answers true without branching.

; ---- constants ----

; Skyrim.esm FormIDs low 24 bit. High byte resolved by GetFormFromFile.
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
    ; A dead actor may still be in the faction; do we count it as a non-follower if dead?
    ; Vanilla IsDead still returns true for IsPlayerTeammate; we leave the decision to the
    ; caller. Here we only ask for the signal.
    ; Pure D-4: vanilla signal only. NFF also sets CurrentFollowerFaction/
    ; PlayerFollowerFaction + SetPlayerTeammate, but on dismissal it keeps the
    ; actor in CurrentFollowerFaction/PlayerFollowerFac with rank -1 (see
    ; nwsFollowerControllerScript.RemoveAction l. 616-623: AddToFaction if
    ; absent, then SetFactionRank -1). IsInFaction alone would count rank -1
    ; as a member (case: Uthgerd, base rank -1), producing a
    ; false positive after an NFF Dismiss. Filter: rank != -1.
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

; ---- GetFollowers (0-2 vanilla, extended for NFF) ----

Actor[] Function GetFollowers() global
    Quest q = GetDialogueFollowerQuest()
    if q == None
        Actor[] emptyNone = PapyrusUtil.ActorArray(0)
        return emptyNone
    endif
    ; NFF investigation: NFF's DialogueFollowerScript.pex only forwards
    ; SetFollower -> nwsFollowerControllerScript.RecruitFollower and
    ; DismissFollower -> RemoveFollower (deferred 0.2s via doAction/OnUpdate).
    ; RecruitAction l. 425-493: SearchAlias(myActor,0) looks for an empty alias
    ; in DialogueFollower, ForceRefTo, SetPlayerTeammate(true) and
    ; AddToFaction(CurrFollowerFac/PlayerFollowerFac). RemoveAction l. 540-636:
    ; SetPlayerTeammate(false) + Clear(alias) + SetFactionRank -1.
    ; So NFF REUSES the DialogueFollower aliases (0..slotsUsed+1, max 10+2
    ; via nwsFollowerMaxCount), not a separate array in the controller. A vanilla
    ; GetFollowers reading only 0/1 fails when NFF uses a slot >=2 or when the read
    ; happens before RegisterForSingleUpdate. Fix: scan all the aliases
    ; of the quest and filter by IsFollower (rank != -1 + teammate). No branching
    ; by framework (D-4); vanilla fallback when NFF is absent. We do not invent a
    ; controller API: there is no readable public array, only aliases.
    Actor[] result = PapyrusUtil.ActorArray(0)
    int maxAliases = 16 ; covers vanilla 2 + NFF up to 12 (10+2) with headroom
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

; ---- helpers for instrumentation ----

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
