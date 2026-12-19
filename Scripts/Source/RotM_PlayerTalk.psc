Scriptname RotM_PlayerTalk Hidden
; Rulers of the Mind - Phase 11b E1 - the player's dialogue branch (D115, D116, D117)
;
; THE BRANCH (RulersOfTheMind.esl, quest RotM_DialogueQuest): the entry topic "Can we talk?" shows for a
; follower bound by the vanilla sign of D-4 (CurrentFollowerFaction or CurrentHireling with rank >= 0)
; without RotM_NoPersonality. Its answer offers conversations 1-3; each one has 20 answers, one per pole,
; and an answer plays only when GetFactionRank(RotM_PoleFaction) on the follower equals its pole index.
;
; THE MIRROR (D116): a dialogue condition cannot read StorageUtil nor the derived traits, so the pole of
; the turn is mirrored as the follower's rank in RotM_PoleFaction (pole index 0-19, table order of
; RotM_Derive.GetPoleIds). Begin() writes it in the BEGIN fragment of the entry answer, before the
; conversations are offered. The pole of the turn is the D-38 step 4 rotation (RotM_Talk.Rodizio): the
; pole after the last one that spoke, in the order of the follower's traits, never a draw. It shares the
; last-pole field of RotM_Talk (RotM_Talk:last:<sid>), so an ambient line and an answer advance the same
; rotation.
;
; Observable (Papyrus.0.log):
;   RotM_PlayerTalk entry follower=<sid> poles=<a|b|c> last=<pole|none> pole=<p> rank=<i>
;   RotM_PlayerTalk entry skip reason=<no_faction|no_traits|no_actor> follower=<sid>
;   RotM_PlayerTalk info=<pole index>:<conv> pole=<p> follower=<sid> rank=<i> variant=<0|1> next=<0|1|-1>
;                                                                     (one per answer played, D117, D190)
;   RotM_PlayerTalk shared on follower=<sid> reason=<reason>                     (D142)
;   RotM_PlayerTalk shared off follower=<sid>                                    (D142)
;
; THE SHARED MARK (D142): conversation 3 ("What do you think of what we did?") asks for a lived event.
; Its 20 answers also need GetFactionRank(RotM_SharedFaction) >= 1. MarkShared sets rank 1 when an
; approval change or a taste hit reaches the follower (RotM_Approval.ApplyApprovalDeltaToFollowers,
; RotM_Taste.ApplyHitToFollowers); Said clears it when a conversation 3 answer plays.
;
; THE TURN (Phase 14 E3, D190): each pole has two answers per conversation. The first needs
; GetFactionRank(RotM_TurnFaction_C<conv>) < 1 (outside the faction reads -1), the second == 1. The begin
; fragment of either answer flips the turn. Phase 14 E10 (D208): the turn is kept PER POLE, in
; StorageUtil (RotM_PlayerTalk:turn:<sid>:<pole>:<conv>, 0 or 1), and Begin mirrors the turn of the
; pole it chose into the three turn factions. With the turn per conversation only, a follower with
; two poles alternated pole and turn in step (both have period 2), so each pole only ever said one of
; its two answers (measured in game, 2026-12-19). Now each pole says its own two in turn,
; whatever the rotation does between them.

int Function GetFactionLocalId() global
    return 0xF00
EndFunction

Faction Function GetPoleFaction() global
    string plugin = RotM_Derive.GetSelfPluginName()
    if !RotM_Derive.IsPluginPresent(plugin)
        return None
    endif
    return Game.GetFormFromFile(GetFactionLocalId(), plugin) as Faction
EndFunction

int Function GetSharedFactionLocalId() global
    return 0xF4E
EndFunction

int Function GetSharedConv() global
    return 3
EndFunction

; Phase 14 E3 (D190): RotM_TurnFaction_C1..C3 are 0xF61..0xF63.
int Function GetTurnFactionLocalId(int aiConv) global
    return 0xF60 + aiConv
EndFunction

Faction Function GetTurnFaction(int aiConv) global
    if aiConv < 1 || aiConv > 3
        return None
    endif
    string plugin = RotM_Derive.GetSelfPluginName()
    if !RotM_Derive.IsPluginPresent(plugin)
        return None
    endif
    return Game.GetFormFromFile(GetTurnFactionLocalId(aiConv), plugin) as Faction
EndFunction

Faction Function GetSharedFaction() global
    string plugin = RotM_Derive.GetSelfPluginName()
    if !RotM_Derive.IsPluginPresent(plugin)
        return None
    endif
    return Game.GetFormFromFile(GetSharedFactionLocalId(), plugin) as Faction
EndFunction

; A shared event reached this follower: conversation 3 can show (D142).
Function MarkShared(Actor akFollower, string asReason) global
    if akFollower == None
        return
    endif
    Faction f = GetSharedFaction()
    if f == None
        return
    endif
    if akFollower.GetFactionRank(f) < 1
        akFollower.SetFactionRank(f, 1)
        Debug.Trace("RotM_PlayerTalk shared on follower=" + RotM_Derive.GetStableIdentity(akFollower) + " reason=" + asReason)
    endif
EndFunction

; A conversation 3 answer played: the mark goes out until the next shared event (D142).
Function ClearShared(Actor akFollower) global
    if akFollower == None
        return
    endif
    Faction f = GetSharedFaction()
    if f == None
        return
    endif
    akFollower.RemoveFromFaction(f)
    Debug.Trace("RotM_PlayerTalk shared off follower=" + RotM_Derive.GetStableIdentity(akFollower))
EndFunction

; Index of a pole id in the table order (0-19), -1 when it is not one.
int Function PoleIndex(string asPole) global
    string[] ids = RotM_Derive.GetPoleIds()
    int i = 0
    while i < ids.Length
        if ids[i] == asPole
            return i
        endif
        i += 1
    endWhile
    return -1
EndFunction

; The pole of the turn for a follower whose last pole is asLast (pure).
string Function PoleOfTurn(string[] asPoles, string asLast) global
    return RotM_Talk.Rodizio(asPoles, asPoles.Length, asLast)
EndFunction

; Begin fragment of the entry answer: advance the rotation and write the mirror.
Function Begin(Actor akSpeaker) global
    if akSpeaker == None
        Debug.Trace("RotM_PlayerTalk entry skip reason=no_actor follower=")
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akSpeaker)
    Faction f = GetPoleFaction()
    if f == None
        Debug.Trace("RotM_PlayerTalk entry skip reason=no_faction follower=" + sid)
        return
    endif
    string[] poles = RotM_Panel.GetPolesForActor(akSpeaker)
    if poles.Length == 0
        ; no pole: leave the faction, so no answer passes its condition
        akSpeaker.RemoveFromFaction(f)
        Debug.Trace("RotM_PlayerTalk entry skip reason=no_traits follower=" + sid)
        return
    endif
    string last = RotM_Talk.GetLastPole(sid)
    string pole = PoleOfTurn(poles, last)
    akSpeaker.SetFactionRank(f, PoleIndex(pole))
    StorageUtil.SetStringValue(None, RotM_Talk.GetKeyLast() + sid, pole)
    string turns = MirrorTurns(akSpeaker, sid, pole)
    string lastOut = last
    if lastOut == ""
        lastOut = "none"
    endif
    Debug.Trace("RotM_PlayerTalk entry follower=" + sid + " poles=" + RotM_Derive.JoinPoles(poles) + " last=" + lastOut + " pole=" + pole + " rank=" + akSpeaker.GetFactionRank(f) + " turns=" + turns)
EndFunction

; Begin fragment of every first answer (TIF__RotM_PlayerTalkInfo): which INFO played.
Function Said(ObjectReference akSpeakerRef, int aiPole, int aiConv) global
    SaidVariant(akSpeakerRef, aiPole, aiConv, 0)
EndFunction

; D208: the key of the turn of one pole in one conversation, for one follower.
string Function TurnKey(string asSid, string asPole, int aiConv) global
    return "RotM_PlayerTalk:turn:" + asSid + ":" + asPole + ":" + aiConv
EndFunction

; D208: writes the saved turn of asPole (0 when never said) as the rank in each turn faction; returns
; the three turns as "c1|c2|c3" for the entry line (-1 where the faction is missing).
string Function MirrorTurns(Actor akSpeaker, string asSid, string asPole) global
    string out = ""
    int c = 1
    while c <= 3
        int t = -1
        Faction tf = GetTurnFaction(c)
        if tf != None
            t = StorageUtil.GetIntValue(None, TurnKey(asSid, asPole, c), 0)
            akSpeaker.SetFactionRank(tf, t)
        endif
        if c > 1
            out += "|"
        endif
        out += t
        c += 1
    endWhile
    return out
EndFunction

; The next answer of this pole in this conversation is the other one (D190, D208); returns it, or -1
; without actor or faction.
int Function FlipTurn(Actor akSpeaker, int aiConv, int aiVariant, string asSid = "", string asPole = "") global
    Faction tf = GetTurnFaction(aiConv)
    if akSpeaker == None || tf == None
        return -1
    endif
    int nextVariant = 1
    if aiVariant == 1
        nextVariant = 0
    endif
    akSpeaker.SetFactionRank(tf, nextVariant)
    if asSid != "" && asPole != ""
        StorageUtil.SetIntValue(None, TurnKey(asSid, asPole, aiConv), nextVariant)
    endif
    return nextVariant
EndFunction

; Begin fragment of every answer: aiVariant 0 is the first answer of the pole, 1 the second (D190).
Function SaidVariant(ObjectReference akSpeakerRef, int aiPole, int aiConv, int aiVariant) global
    Actor a = akSpeakerRef as Actor
    string sid = RotM_Derive.GetStableIdentity(a)
    int rank = -2
    Faction f = GetPoleFaction()
    if a != None && f != None
        rank = a.GetFactionRank(f)
    endif
    string[] ids = RotM_Derive.GetPoleIds()
    string pole = ""
    if aiPole >= 0 && aiPole < ids.Length
        pole = ids[aiPole]
    endif
    int nextVariant = FlipTurn(a, aiConv, aiVariant, sid, pole)
    Debug.Trace("RotM_PlayerTalk info=" + aiPole + ":" + aiConv + " pole=" + pole + " follower=" + sid + " rank=" + rank + " variant=" + aiVariant + " next=" + nextVariant)
    if aiConv == GetSharedConv()
        ClearShared(a)
    endif
EndFunction
