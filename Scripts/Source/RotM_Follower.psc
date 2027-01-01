Scriptname RotM_Follower Hidden
; Rulers of the Mind - Phase 2 - follower link detection (D-4)
; Pure vanilla signal: IsPlayerTeammate / CurrentFollowerFaction (0x5C84E) / CurrentHireling (0xBD738)
; No dependency on NFF/SFF/own framework. Persistence comes from what the game already persists
; (faction membership and teammate flag). GetFollowers returns 0-2 vanilla followers by reading the aliases
; 0=Follower and 1=Animal of the DialogueFollower quest (0x750BA). NFF/SFF also set the vanilla
; signal, so IsFollower answers true without branching. With PO3 present it also adds the player
; teammates PO3 reports (D173), so a mod follower with its own quest is counted too. Animals
; are left out of both sources (D175).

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

; ActorTypeNPC      = 0x00013794  (KYWD) every playable race has it; animals do not
Keyword Function GetPersonKeyword() global
    Form f = Game.GetFormFromFile(0x00013794, "Skyrim.esm")
    return f as Keyword
EndFunction

; D175: an actor without ActorTypeNPC (a dog, a pet) is never a follower here. A form that
; drops the keyword (werewolf, vampire lord) is left out too, while it lasts.
bool Function IsAnimalActor(Actor akActor) global
    Keyword kw = GetPersonKeyword()
    return akActor != None && kw != None && !akActor.HasKeyword(kw)
EndFunction

; ---- IsFollower ----

; D209 (14 E11): an EXCLUDED actor - the RotM_NoPersonality keyword or the exclusion token in its
; inventory - is not a follower for this mod: the mod does not act on it. Approval, exit, shop,
; needs, wallet, gifts, talk and study all read the follower list or this test, so the one check
; here keeps all of them away. Its stored state (approval, wallet, needs, open study) is not
; erased: it waits, and counts again when the token leaves. IsFollowerSignal is the plain game
; signal, for the few callers that must still see an excluded follower as one.
bool Function IsFollower(Actor akActor) global
    if !IsFollowerSignal(akActor)
        return false
    endif
    return !RotM_Derive.HasNoPersonality(akActor)
EndFunction

bool Function IsFollowerSignal(Actor akActor) global
    if akActor == None || IsAnimalActor(akActor)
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
                ; Phase 15 E4 (D237): a captive is out of the group until it is rescued.
                if a != None && IsFollower(a) && !RotM_Capture.IsCaptive(a)
                    result = PapyrusUtil.PushActor(result, a)
                endif
            endif
        endif
        i += 1
    endWhile
    ; D173: a mod follower recruited by its own quest (Inigo, Auri) never fills a
    ; DialogueFollower alias, but the game flags it as a player teammate - the same vanilla
    ; signal IsFollower reads (D-4). PO3 GetPlayerFollowers (PO3_SKSEFunctions.psc l. 436)
    ; returns the teammates among the HIGH-process actors only, so a teammate far away drops
    ; out until it is loaded again; a vanilla follower far away is still read by the alias.
    ; Without PO3 the list is the aliases only, as before; the load line says which.
    if RotM_Exit.IsPo3Present()
        result = AddTeammates(result)
    endif
    return result
EndFunction

; ---- teammates (D173) ----

; Why a teammate from the PO3 list is not a follower; "" when it is. A summon (Conjure
; Familiar) and a reanimated thrall are commanded actors; the dead keep the flag.
string Function TeammateSkipReason(Actor akActor, Actor akPlayer) global
    if akActor == None
        return "none"
    endif
    if akActor == akPlayer
        return "player"
    endif
    if akActor.IsDead()
        return "dead"
    endif
    if akActor.IsCommandedActor()
        return "commanded"
    endif
    if IsAnimalActor(akActor)
        return "animal"
    endif
    if RotM_Derive.HasNoPersonality(akActor)
        return "excluded"
    endif
    if !IsFollower(akActor)
        return "not_follower"
    endif
    return ""
EndFunction

; Appends to akList the PO3 teammates that are followers and not already in it. Logs the
; scan only when its outcome changes (signature in StorageUtil), so a caller in a loop does
; not repeat the same lines.
Actor[] Function AddTeammates(Actor[] akList) global
    Actor[] tm = PO3_SKSEFunctions.GetPlayerFollowers()
    Actor player = Game.GetPlayer()
    int fromAlias = akList.Length
    int added = 0
    int skipped = 0
    int sig = fromAlias * 7919
    int i = 0
    while i < tm.Length
        Actor a = tm[i]
        string why = TeammateSkipReason(a, player)
        if why == ""
            if akList.Find(a) < 0
                akList = PapyrusUtil.PushActor(akList, a)
                added += 1
                sig += a.GetFormID()
            endif
        elseif a != None
            skipped += 1
            sig += a.GetFormID() * 31
        endif
        i += 1
    endWhile
    sig += tm.Length * 104729 + added * 13 + skipped
    if StorageUtil.GetIntValue(None, "RotM_Follower:teammateSig", 0) != sig
        StorageUtil.SetIntValue(None, "RotM_Follower:teammateSig", sig)
        LogTeammateScan(akList, tm, fromAlias, added, skipped, player)
    endif
    return akList
EndFunction

Function LogTeammateScan(Actor[] akList, Actor[] akTeammates, int aiFromAlias, int aiAdded, int aiSkipped, Actor akPlayer) global
    Debug.Trace("RotM_Follower: teammatescan po3=" + akTeammates.Length + " alias=" + aiFromAlias + " added=" + aiAdded + " skipped=" + aiSkipped + " total=" + akList.Length)
    int i = 0
    while i < akList.Length
        string src = "teammate"
        if i < aiFromAlias
            src = "alias"
        endif
        Debug.Trace("RotM_Follower: teammatescan follower name=" + NameOf(akList[i]) + " src=" + src)
        i += 1
    endWhile
    i = 0
    while i < akTeammates.Length
        string why = TeammateSkipReason(akTeammates[i], akPlayer)
        if why != "" && akTeammates[i] != None
            Debug.Trace("RotM_Follower: teammatescan skip name=" + NameOf(akTeammates[i]) + " reason=" + why)
        endif
        i += 1
    endWhile
EndFunction

string Function NameOf(Actor akActor) global
    if akActor == None
        return "None"
    endif
    string n = akActor.GetDisplayName()
    if n == ""
        n = akActor.GetActorBase().GetName()
    endif
    return n
EndFunction

; Once per load (D173): says whether GetFollowers also reads the teammates. The scan
; signature is reset so the first scan of the session is logged in full.
Function LogTeammateSource(string asWhen) global
    StorageUtil.SetIntValue(None, "RotM_Follower:teammateSig", 0)
    if RotM_Exit.IsPo3Present()
        Debug.Trace("RotM_Follower: teammatescan=po3 po3=" + RotM_Exit.GetPo3Version() + " at=" + asWhen)
    else
        Debug.Trace("RotM_Follower: teammatescan=unavailable reason=no_po3 at=" + asWhen)
    endif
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
