Scriptname RotM_Exit extends ReferenceAlias Hidden
; Rulers of the Mind - Phase 7 E1+E2+E3 - exit and return (D-12/D-18/D-19/A-11/D-25/D024)
;
; E1 - three exit modes, plus dismissal:
;   a        friendly    returns all of `received` and whatever is NOT equipped; keeps the
;                        `earned` and whatever is equipped (D-12 A + D-19).
;   b        disagreement depends on the trait (D-12 B): the greedy keeps everything; the others
;                        return as in mode A.
;   c        death       nothing is returned to the player at the moment of death - the player
;                        loots the corpse and recovers 100%; the wallet materializes on the
;                        body (A-11, E2) and both counters reset to zero.
;   dispensa dismissal   D-18: returns NOTHING. The bond did not end, so it is the absence of
;                        an exit, not a fourth mode.
;
; E2 - A-11: the wallet money is not in the inventory, so death has to materialize it on the
; corpse, otherwise mode C does not deliver 100%.
;
; E3 - the "exit" section of the panel (RotM_Panel.BuildPanelJsonE4): what the follower would
; return right now, per mode, without repeating any Follower Stats field (D-26).
;
; G4 - OBSERVABLE RULE, NEVER A RECORD (D-19): nothing here stores per-item provenance.
; A-10 asked for a record that grows with the game and fails silently when the item comes back
; through a trade; what exists is a read of the actor's state AT THE MOMENT OF EXIT - what is
; equipped (GetWornForm/GetEquippedObject/IsEquipped) and what is not. No new key in
; JsonUtil, no persisted list: only the two RotM_Wallet counters (D-25).
;
; Versioned data file, v1. The tables below are its in-code mirror, and a Python mirror
; checks the equality item by item (D010).
;
; Observable (Papyrus.0.log), one line per exit:
;   RotM_Exit: <sid> mode=<a|b|c|dispensa> returned=<n> gold=<g> kept=<n>
; and, on the death path, one more:
;   RotM_Exit: death <sid> materialized=<g> received=0 earned=0
; `returned` = stacks returned to the player; `gold` = gold returned; `kept` = stacks the
; follower keeps (the equipped ones; for the Greedy also the unequipped quest items; on
; dismissal, on death and in B of the greedy, everything).
;
; Supporting criterion lines:
;   RotM_Exit: return sid=<sid> greedy=<b> stacks=<m> scanned=<n> questitem=<p> questitemkept=<k>
;   RotM_Exit: killhook armed alias=0 po3=<v>        (single re-arm: RotM_Needs.Rearm)
;   RotM_Needs: rearm survival=<b> meal=<b> sleep=<b> kill=<b> event=<oninit|onplayerloadgame>
;   RotM_Exit: aliasfill player=<b> follower=<b>                     (C1: are aliases 0 and 1 filled?)
;   RotM_Exit: aliasfill phase=<no_quest|no_alias>                   (D034: no quest/alias)
;   RotM_Exit: killhook refused reason=<no_alias|no_po3>
; `questitem` = quest item entries in the inventory; `questitemkept` = how many STAYED with the
; follower (equipped + the ones the trait kept).
;
; DEATH TRIGGER (D024) - PO3 RegisterForActorKilled, NO refill and NO load.
; Alias 0 "Player" of QUST 0x000801 RotM_ExitQuest is filled by the forced ref
; PlayerRef (0x14) and its script (RotM_ExitPlayerAlias) calls ArmKillHook(Self):
; from then on the alias receives OnActorKilled(victim, killer) for EVERY death in the game.
; HandleActorKilled asks RotM_Follower.IsFollower(victim) and only then materializes the
; wallet on the body. No alias tracks a follower, there is no ForceRefTo, and recruiting
; after a load requires no load at all. The signature was read from the installed .psc
; (PO3_Events_Alias.psc l. 17-20), never from memory.
;
; Quest item (D024): the return depends on the TRAIT. The Greedy keeps the unequipped quest
; item (it delivers and collects the reward); the others return the unequipped quest
; item along with the rest. PO3 detects quest items (GetQuestItemForms, section below) -
; plain Papyrus cannot read that flag. "The Detached does not even pick up quest items" is a
; future loot/dialogue phase, outside this one.
;
; No polling: no RegisterForUpdate/RegisterForSingleUpdate (death is an event; exit is a
; direct call). The `.pex` of this script and `RotM_ExitPlayerAlias.pex` have been in the mod
; folder since the A-11 fix (D023), and the alias VMAD requires both.

; ============================================================
; versioned data - mirror of the versioned data file, v1
; ============================================================

string Function GetSkyrimFile() global
    return "Skyrim.esm"
EndFunction

int Function GetModeCount() global
    return 4
EndFunction

string[] Function GetModeIdTable() global
    string[] t = new string[4]
    t[0] = "a"
    t[1] = "b"
    t[2] = "c"
    t[3] = "dispensa"
    return t
EndFunction

string[] Function GetModeLabelTable() global
    string[] t = new string[4]
    t[0] = "amigavel"
    t[1] = "desacordo"
    t[2] = "morte"
    t[3] = "dispensa"
    return t
EndFunction

; what each mode returns in ITEMS: non_equipped | by_trait | none
string[] Function GetModeItemsTable() global
    string[] t = new string[4]
    t[0] = "non_equipped"
    t[1] = "by_trait"
    t[2] = "none"
    t[3] = "none"
    return t
EndFunction

; what each mode returns in GOLD: received | by_trait | materialize | none
string[] Function GetModeGoldTable() global
    string[] t = new string[4]
    t[0] = "received"
    t[1] = "by_trait"
    t[2] = "materialize"
    t[3] = "none"
    return t
EndFunction

string Function GetModeFriendly() global
    return "a"
EndFunction

string Function GetModeDisagreement() global
    return "b"
EndFunction

string Function GetModeDeath() global
    return "c"
EndFunction

string Function GetModeDismiss() global
    return "dispensa"
EndFunction

; D-12 B: the greedy keeps everything; the others return.
string Function GetGreedyPole() global
    return "Ganancioso"
EndFunction

; Gold001 = MISC 0x0000000F of Skyrim.esm (measured; see the versioned data file).
int Function GetGoldFormId() global
    return 0x0000000F
EndFunction

int Function GetSlotFirst() global
    return 30
EndFunction

int Function GetSlotLast() global
    return 43
EndFunction

int Function GetHandLeft() global
    return 0
EndFunction

int Function GetHandRight() global
    return 1
EndFunction

Form Function GetGoldForm() global
    return Game.GetFormFromFile(GetGoldFormId(), GetSkyrimFile())
EndFunction

; ============================================================
; quest + alias of the plugin - the target of the death hook (D023/D024)
; ============================================================
; `OnActorKilled` is NOT an actor event: PO3 Papyrus Extender delivers it, and an ALIAS is
; what registers (D024). The record has not changed since D023:
;
;   RulersOfTheMind.esl, QUST 0x000801 RotM_ExitQuest (Start Game Enabled)
;     alias 0 "Player"    forced ref 0x14, script RotM_ExitPlayerAlias  <- arms the hook
;     alias 1 "Follower"  no fill data,     script RotM_Exit              <- inert (D024)
;
; Alias 0 is filled by the PlayerRef forced ref: there is nothing to fill on load, and the
; registration holds for whichever follower exists at the time of death. That is why
; RefillAlias/ForceRefTo/TraceTracking of D023 were removed. Alias 1 stays in the record with
; the Optional flag (C1): with no fill data, a required alias makes the quest start fail. The
; VMAD still points RotM_Exit at it and the script declares no `Event OnDeath`, so it receives
; nothing. If aliasfill measures player=false, alias 1 was not the cause (see the C1 measurement).
string Function GetPluginFile() global
    return "RulersOfTheMind.esl"
EndFunction

; Local ID of the QUST in the plugin (same scheme as 0x000800 of the keyword, D019).
int Function GetExitQuestFormId() global
    return 0x00000801
EndFunction

int Function GetPlayerAliasId() global
    return 0
EndFunction

; Alias 1 of the record: stays in the .esl and in the VMAD, Optional and inert on purpose (D024).
int Function GetFollowerAliasId() global
    return 1
EndFunction

; ============================================================
; death hook - PO3 RegisterForActorKilled (D024)
; ============================================================
; Signature READ from the installed .psc, never from memory:
;   PO3_Events_Alias.psc (PO3 Papyrus Extender, Source\scripts)
;     l. 17  Function RegisterForActorKilled(Alias akAlias) global native
;     l. 18  Function UnregisterForActorKilled(Alias akAlias) global native
;     l. 20  Event OnActorKilled(Actor akVictim, Actor akKiller)
; The registration is GLOBAL and takes the alias; the event is dispatched to the script attached
; to it (RotM_ExitPlayerAlias, which declares the `Event OnActorKilled` and calls this module).
; The pattern - registering with `Self` and declaring the event in the script itself, without
; inheriting from PO3_Events_Alias - is the one measured in a sibling mod of this tree
; (its player alias script, l. 8-10 and 33).
;
; The registration is redone by the single re-arm (RotM_Needs.Rearm, called by the OnInit and
; the OnPlayerLoadGame of the player alias). PO3 is a declared dependency (D023): without the
; DLL the hook does not arm and the line `killhook refused reason=no_po3` reports it; nothing
; breaks, death just does not materialize. Returns true if the hook was armed.
bool Function ArmKillHook(Alias akAlias) global
    if akAlias == None
        Debug.Trace("RotM_Exit: killhook refused reason=no_alias")
        return false
    endif
    if !IsPo3Present()
        Debug.Trace("RotM_Exit: killhook refused reason=no_po3 declared=" + GetPo3Plugin() + " dll=" + GetPo3Dll())
        return false
    endif
    ; D034: UNREGISTER before registering. Without the unregister each re-arm could add one
    ; entry to the PO3 co-save and the same `death` would come out twice. Unregistering what is
    ; not registered is harmless. Signature in PO3_Events_Alias.psc l. 18.
    PO3_Events_Alias.UnregisterForActorKilled(akAlias)
    PO3_Events_Alias.RegisterForActorKilled(akAlias)
    Debug.Trace("RotM_Exit: killhook armed alias=" + GetPlayerAliasId() + " po3=" + GetPo3Version())
    return true
EndFunction

; ============================================================
; diagnostics of the player alias (D034) - callable by the test script
; ============================================================
; Answers the question the silent `OnPlayerLoadGame` left open: is alias 0 FILLED with the
; PlayerRef (`player`)? And alias 1, which has no fill data, is it empty (`follower`)? The load
; event is dispatched BY the player's reference; an empty alias receives no reference event at
; all. Without a quest or an alias in the plugin, the line says which of the two was missing,
; instead of silence.
Function TraceAliasFill() global
    Quest q = Game.GetFormFromFile(GetExitQuestFormId(), GetPluginFile()) as Quest
    if q == None
        Debug.Trace("RotM_Exit: aliasfill phase=no_quest")
        return
    endif
    ReferenceAlias a = q.GetAlias(GetPlayerAliasId()) as ReferenceAlias
    if a == None
        Debug.Trace("RotM_Exit: aliasfill phase=no_alias")
        return
    endif
    ObjectReference r = a.GetReference()
    Actor p = Game.GetPlayer()
    bool isPlayer = false
    if r != None && p != None
        isPlayer = (r == p as ObjectReference)
    endif
    bool followerFilled = false
    ReferenceAlias f = q.GetAlias(GetFollowerAliasId()) as ReferenceAlias
    if f != None
        followerFilled = f.GetReference() != None
    endif
    Debug.Trace("RotM_Exit: aliasfill player" + RotM_Panel.LogBool(isPlayer) + " follower" + RotM_Panel.LogBool(followerFilled))
EndFunction

; ============================================================
; reading the actor's state at exit time (D-19)
; ============================================================
; "Equipped" = what the actor wears/wields RIGHT NOW. Three reads, all from the actor:
;   1. IsEquipped(Form) - covers weapon, shield, torch and whatever else is wielded;
;   2. GetWornForm(mask) per biped slot (Armor.GetMaskForSlot) - the per-slot read;
;   3. GetEquippedObject(hand) - the Form of the left/right hand.
; GetEquippedItemId/GetWornItemId do NOT take part: they return the itemId of the INSTANCE
; (Actor.psc l. 869/880) and not the Form, so they do not compare with an inventory Form -
; and the D-19 comparison is by Form.

bool Function IsFormEquipped(Actor akActor, Form akForm) global
    if akActor == None || akForm == None
        return false
    endif
    if akActor.IsEquipped(akForm)
        return true
    endif
    int slot = GetSlotFirst()
    int last = GetSlotLast()
    while slot <= last
        int mask = Armor.GetMaskForSlot(slot)
        if mask != 0
            if akActor.GetWornForm(mask) == akForm
                return true
            endif
        endif
        slot += 1
    endWhile
    if akActor.GetEquippedObject(GetHandLeft()) == akForm
        return true
    endif
    if akActor.GetEquippedObject(GetHandRight()) == akForm
        return true
    endif
    return false
EndFunction

; Stacks in the inventory (equipped + unequipped). GetNumItems counts entries, not units.
int Function CountInventoryStacks(Actor akActor) global
    if akActor == None
        return 0
    endif
    return akActor.GetNumItems()
EndFunction

; Stacks the follower keeps in A/B without greed: the equipped ones.
int Function CountEquippedStacks(Actor akActor) global
    if akActor == None
        return 0
    endif
    int n = akActor.GetNumItems()
    int c = 0
    int i = 0
    while i < n
        Form f = akActor.GetNthForm(i)
        if f != None
            if IsFormEquipped(akActor, f)
                c += 1
            endif
        endif
        i += 1
    endWhile
    return c
EndFunction

; The return rule, in one function: returns the stack when it is NOT equipped and
; (is not a quest item OR the trait returns quest items). Counting, return and panel all call
; this function - which keeps the three from diverging (D024).
bool Function IsReturnableForm(Actor akActor, Form akForm, Form[] akQuestItems, bool abGreedy) global
    if akActor == None || akForm == None
        return false
    endif
    ; D053: only playable items come back (the follower's own gear the engine gave it, such as the
    ; vanilla hunting bow, is not the player's), and loose Gold never does: the money of the exit
    ; is the `received` counter alone (D-25), so a returned Gold stack would be paid twice.
    if !akForm.IsPlayable()
        return false
    endif
    if akForm.GetFormID() == GetGoldFormId()
        return false
    endif
    ; D209: the exclusion token never leaves the follower by this mod (D053 exception).
    if akForm == RotM_Derive.GetExclusionToken()
        return false
    endif
    if IsFormEquipped(akActor, akForm)
        return false
    endif
    if IsQuestItemForm(akQuestItems, akForm) && IsQuestItemKeptByTrait(abGreedy)
        return false
    endif
    return true
EndFunction

; Stacks the rule RETURNS. Moves nothing; only counts.
int Function CountReturnableStacks(Actor akActor) global
    if akActor == None
        return 0
    endif
    int n = akActor.GetNumItems()
    Form[] questItems = GetQuestItemForms(akActor)
    bool greedy = IsGreedy(akActor)
    int c = 0
    int i = 0
    while i < n
        if IsReturnableForm(akActor, akActor.GetNthForm(i), questItems, greedy)
            c += 1
        endif
        i += 1
    endWhile
    return c
EndFunction

; Stacks the follower KEEPS: by construction it is whatever the rule does not return, so the
; sum with CountReturnableStacks gives the whole inventory - there is no third case (D024).
int Function CountKeptStacks(Actor akActor) global
    return CountInventoryStacks(akActor) - CountReturnableStacks(akActor)
EndFunction

; ============================================================
; money - only the two counters (D-25); gold is not "equipped"
; ============================================================

; Returns the whole `received` counter to the player and zeroes it. `earned` is NOT touched:
; the follower keeps what it got on its own (D-12 A).
int Function ReturnReceivedGoldByStableId(string stableId) global
    if stableId == ""
        return 0
    endif
    int r = RotM_Wallet.GetGoldReceivedByStableId(stableId)
    if r <= 0
        return 0
    endif
    Form gold = GetGoldForm()
    Actor player = Game.GetPlayer()
    if gold == None || player == None
        Debug.Trace("RotM_Exit: refused gold sid=" + stableId + " reason=no_gold_form amount=" + r)
        return 0
    endif
    player.AddItem(gold, r, true)
    RotM_Wallet.SetGoldReceivedByStableId(stableId, 0)
    int e = RotM_Wallet.GetGoldEarnedByStableId(stableId)
    Debug.Trace("RotM_Wallet: " + stableId + " received=0 earned=" + e + " total=" + e + " exit_return-" + r)
    return r
EndFunction

int Function ReturnReceivedGold(Actor akActor) global
    if akActor == None
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return 0
    endif
    return ReturnReceivedGoldByStableId(sid)
EndFunction

; ============================================================
; quest item - PO3 Papyrus Extender (D023/D024)
; ============================================================
; The return by observable rule (D-19) only moves a quest item when the TRAIT returns it
; (D024): the Greedy keeps the unequipped quest item (it delivers and collects the reward);
; the others return the unequipped quest item along with the rest. An EQUIPPED quest item
; is never moved - the rule only returns what is not equipped.
;
; The test is NOT `IsQuestItem`: the native exists and is measured in PO3_SKSEFunctions.psc
; l. 655, but its signature is IsQuestItem(ObjectReference akRef) - it asks for the flag of a
; REFERENCE, and a Form inside an inventory (Weapon/Armor/MiscObject) is not a reference.
; The native that answers the right question is
; GetQuestItems(ObjectReference akRef, bool abNoEquipped = false, bool
; abNoFavorited = false) (l. 637): it returns the Forms of the container's quest items, one
; call per operation, and the comparison is by Form (D-19).
;
; PO3 is a declared dependency. The guard is SKSE.GetPluginVersion
; (SKSE.psc l. 20) with the name DECLARED by the DLL, and NOT the file name.
; MEASURED in Phase 7: with the file name the
; native answers -1 on every boot, the hook refuses and the return never sees the
; quest item:
;   SKSE GetPluginVersion ["po3_PapyrusExtender"] -> returned:-1
;   RotM_Exit: killhook refused reason=no_po3
; The declared name is in the skse64.log of a session that loaded PO3 (read from the
; installed log, never from memory):
;   plugin po3_PapyrusExtender.dll (00000001 powerofthree's Papyrus Extender 06050020) loaded correctly
; PO3's installed .psc does not carry that name (it lives in the DLL), so the proof
; is the SKSE log, not the PO3 source.
string Function GetPo3Plugin() global
    return "powerofthree's Papyrus Extender"
EndFunction

; Name of the DLL FILE. It does NOT resolve in GetPluginVersion (measured: -1), so it is the
; second attempt and never the first: if a future SKSE version starts matching by file, the
; guard still stands; today it does not change the verdict.
string Function GetPo3Dll() global
    return "po3_PapyrusExtender"
EndFunction

; PO3 version: the result of the two probes (declared name first, then file); -1 when
; neither resolves. The number also goes to the line `killhook armed po3=<v>`.
int Function GetPo3Version() global
    int v = SKSE.GetPluginVersion(GetPo3Plugin())
    if v < 0
        v = SKSE.GetPluginVersion(GetPo3Dll())
    endif
    return v
EndFunction

bool Function IsPo3Present() global
    return GetPo3Version() >= 0
EndFunction

; Trait rule (D024), mirrored from the versioned data file ("questItem.keepWhenGreedy").
bool Function IsQuestItemKeptByGreedy() global
    return true
EndFunction

bool Function IsQuestItemKeptByTrait(bool abGreedy) global
    return abGreedy && IsQuestItemKeptByGreedy()
EndFunction

Form[] Function GetQuestItemForms(Actor akActor) global
    Form[] empty = Utility.CreateFormArray(0)
    if akActor == None
        return empty
    endif
    if !IsPo3Present()
        return empty
    endif
    return PO3_SKSEFunctions.GetQuestItems(akActor)
EndFunction

bool Function IsQuestItemForm(Form[] akQuestItems, Form akForm) global
    if akForm == None
        return false
    endif
    int i = 0
    while i < akQuestItems.Length
        if akQuestItems[i] == akForm
            return true
        endif
        i += 1
    endWhile
    return false
EndFunction

; ============================================================
; items - returns what the D-19/D024 rule returns
; ============================================================
; Two passes on purpose: moving items while reading invalidates the GetNthForm indices (the
; inventory shrinks in the middle of the loop). The first pass only COLLECTS the Forms; the
; second removes.
; What comes back is whatever IsReturnableForm answers true for: not equipped AND (not a
; quest item OR the trait returns quest items), and playable. Loose Gold is excluded (D053):
; the follower's money lives in the two wallet counters (D-25) and leaves through
; ReturnReceivedGold, so a Gold stack in the inventory would be paid twice.
; `returned` counts ITEM stacks; `gold` counts the gold of the counters - the two quantities
; do not mix in the line.
int Function DoReturnByRule(Actor akActor, ObjectReference akTo) global
    if akActor == None || akTo == None
        return 0
    endif
    int n = akActor.GetNumItems()
    if n <= 0
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    ObjectReference selfRef = akActor as ObjectReference
    if akTo == selfRef
        Debug.Trace("RotM_Exit: refused return sid=" + sid + " reason=same_container")
        return 0
    endif
    bool greedy = IsGreedy(akActor)
    Form[] questItems = GetQuestItemForms(akActor)
    Form[] forms = Utility.CreateFormArray(n)
    int count = 0
    int qPresent = 0
    int qReturned = 0
    int i = 0
    while i < n
        Form f = akActor.GetNthForm(i)
        if f != None
            bool isQ = IsQuestItemForm(questItems, f)
            if isQ
                qPresent += 1
            endif
            if IsReturnableForm(akActor, f, questItems, greedy)
                forms[count] = f
                count += 1
                if isQ
                    qReturned += 1
                endif
            endif
        endif
        i += 1
    endWhile
    int qKept = qPresent - qReturned
    int moved = 0
    i = 0
    while i < count
        Form item = forms[i]
        int units = akActor.GetItemCount(item)
        if units > 0
            akActor.RemoveItem(item, units, true, akTo)
            moved += 1
        endif
        i += 1
    endWhile
    string qi = "" + qPresent
    string qk = "" + qKept
    if !IsPo3Present()
        qi = "unavailable"
        qk = "unavailable"
    endif
    string greedyStr = RotM_Panel.LogBool(greedy)
    Debug.Trace("RotM_Exit: return sid=" + sid + " greedy" + greedyStr + " stacks=" + moved + " scanned=" + n + " questitem=" + qi + " questitemkept=" + qk)
    return moved
EndFunction

; ============================================================
; trait - only what mode B asks (D-12 B)
; ============================================================

bool Function IsGreedyByPoles(string[] poles) global
    ; do not compare an array with None: in Papyrus that throws and aborts the function (D016)
    int i = 0
    string greedyPole = GetGreedyPole()
    while i < poles.Length
        if poles[i] == greedyPole
            return true
        endif
        i += 1
    endWhile
    return false
EndFunction

bool Function IsGreedy(Actor akActor) global
    if akActor == None
        return false
    endif
    return IsGreedyByPoles(RotM_Panel.GetPolesForActor(akActor))
EndFunction

; ============================================================
; E1 - the modes
; ============================================================

int Function ExitFriendly(Actor akActor) global
    return DoExit(akActor, GetModeFriendly())
EndFunction

int Function ExitDisagreement(Actor akActor) global
    return DoExit(akActor, GetModeDisagreement())
EndFunction

; D-18: a normal dismissal returns nothing; it only records the absence of an exit.
int Function ExitDismiss(Actor akActor) global
    return DoExit(akActor, GetModeDismiss())
EndFunction

; Runs the mode and writes the observable line. Returns the number of stacks returned.
; Mode c (death) is NOT run through here: the path is OnFollowerDeath, which besides the exit
; line materializes the wallet on the corpse (E2).
int Function DoExit(Actor akActor, string asMode) global
    if akActor == None
        Debug.Trace("RotM_Exit: refused mode=" + asMode + " reason=no_actor returned=0 gold=0 kept=0")
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        Debug.Trace("RotM_Exit: refused mode=" + asMode + " reason=no_sid returned=0 gold=0 kept=0")
        return 0
    endif
    if asMode == GetModeDeath()
        ; C only exists through death; running mode c on a living actor would return 0 anyway,
        ; but it would hide the wrong wiring behind a normal line.
        Debug.Trace("RotM_Exit: refused mode=" + asMode + " sid=" + sid + " reason=c_is_death_only returned=0 gold=0 kept=0")
        return 0
    endif
    int returned = 0
    int gold = 0
    int kept = 0
    if asMode == GetModeDismiss()
        ; D-18: nothing moves. kept = everything (the bond continues).
        kept = CountInventoryStacks(akActor)
    elseif asMode == GetModeFriendly()
        returned = DoReturnByRule(akActor, Game.GetPlayer())
        gold = ReturnReceivedGoldByStableId(sid)
        kept = CountKeptStacks(akActor)
    elseif asMode == GetModeDisagreement()
        if IsGreedy(akActor)
            ; the greedy keeps everything: no item, no gold
            kept = CountInventoryStacks(akActor)
        else
            returned = DoReturnByRule(akActor, Game.GetPlayer())
            gold = ReturnReceivedGoldByStableId(sid)
            kept = CountKeptStacks(akActor)
        endif
    else
        Debug.Trace("RotM_Exit: refused mode=" + asMode + " sid=" + sid + " reason=unknown_mode returned=0 gold=0 kept=0")
        return 0
    endif
    Debug.Trace("RotM_Exit: " + sid + " mode=" + asMode + " returned=" + returned + " gold=" + gold + " kept=" + kept)
    return returned
EndFunction

; ============================================================
; C3 E2 (D053) - exit by approval and bleedout of the protected
; ============================================================
; The threshold and the bleedout delta are PROVISIONAL values of the design (no number existed
; before; they may be replaced). The exit is A (friendly) when the cause of the drop is not
; hostile and B (disagreement) when it is crime or bleedout. Housecarl (Leal) never leaves.
int Function GetExitThreshold() global
    ; Phase 12 E2 (D128): the MCM option; the default is the literal -80. Read at each check, so a new
    ; value counts from the next drop in approval (nobody is re-checked when it is set).
    return RotM_Config.GetExitThresholdValue()
EndFunction

int Function GetBleedoutDelta() global
    return -30
EndFunction

string Function GetBleedoutReason() global
    return "bleedout"
EndFunction

bool Function IsHostileCause(string asReason) global
    return asReason == "crime_gold" || asReason == GetBleedoutReason()
EndFunction

; Really ends the bond. Vanilla: DialogueFollowerScript.DismissFollower(0, 0) (no dialogue,
; only the message), which clears the teammate, clears CurrentHireling and clears the alias.
; Outside the vanilla alias (NFF extra slot, animal): teammate off and rank -1 in both
; factions, the NFF convention that RotM_Follower.IsFollower already reads.
Function EndBond(Actor akActor, string asTalkTrigger = "leave") global
    if akActor == None || akActor == Game.GetPlayer()
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    string via = "fallback"
    RotM_Talk.Request(asTalkTrigger, akActor)
    Quest q = RotM_Follower.GetDialogueFollowerQuest()
    DialogueFollowerScript dfs = None
    if q != None
        dfs = q as DialogueFollowerScript
    endif
    if dfs != None && dfs.pFollowerAlias != None
        if dfs.pFollowerAlias.GetActorReference() == akActor
            dfs.DismissFollower(0, 0)
            via = "vanilla"
        endif
    endif
    if via == "fallback"
        akActor.SetPlayerTeammate(false)
        Faction cf = RotM_Follower.GetCurrentFollowerFaction()
        if cf != None && akActor.IsInFaction(cf)
            akActor.SetFactionRank(cf, -1)
        endif
        Faction hf = RotM_Follower.GetHirelingFaction()
        if hf != None && akActor.IsInFaction(hf)
            akActor.SetFactionRank(hf, -1)
        endif
    endif
    RotM_Wallet.DisarmLootAbility(akActor)
    RotM_Study.Abandon(akActor, "left")
    ; Phase 15 E2 (D225): a guild contract the follower had open closes as a failure.
    RotM_Contract.ReleaseFor(akActor, "left")
    Debug.Trace("RotM_Exit: bond ended sid=" + sid + " via=" + via + " stillfollower" + RotM_Panel.LogBool(RotM_Follower.IsFollower(akActor)))
    RotM_Needs.SyncRoster(RotM_Follower.GetFollowers())
EndFunction

; Returns (mode a or b) and then ends the bond. Line: `RotM_Exit: approval-exit sid=<sid>
; cause=<c> mode=<a|b>`, followed by the `mode=` line of DoExit and the `bond ended` one.
int Function ExitByApproval(Actor akActor, string asReason) global
    if akActor == None
        return 0
    endif
    string mode = GetModeFriendly()
    if IsHostileCause(asReason)
        mode = GetModeDisagreement()
    endif
    Debug.Trace("RotM_Exit: approval-exit sid=" + RotM_Derive.GetStableIdentity(akActor) + " cause=" + asReason + " mode=" + mode)
    int returned = DoExit(akActor, mode)
    EndBond(akActor, RotM_Talk.ChildLeave(asReason))
    return returned
EndFunction

; Called after each approval drop of a follower (ApplyApprovalDeltaToFollowers and the
; bleedout). `aiApproval` is the stored value, already summed.
Function CheckExitByApproval(Actor akActor, int aiApproval, string asReason) global
    if akActor == None || aiApproval > GetExitThreshold()
        return
    endif
    if RotM_Panel.IsHousecarl(akActor)
        Debug.Trace("RotM_Exit: approval-exit blocked sid=" + RotM_Derive.GetStableIdentity(akActor) + " reason=housecarl approval=" + aiApproval)
        return
    endif
    ; Phase 14 E5 (D193): a spouse of the player never leaves over approval.
    if IsPlayerSpouse(akActor)
        Debug.Trace("RotM_Exit: approval-exit blocked sid=" + RotM_Derive.GetStableIdentity(akActor) + " reason=spouse approval=" + aiApproval)
        return
    endif
    ; Phase 14 E5 (D194): with Serana Dialogue Add-On loaded, Serana is its to keep or lose.
    if IsSeranaUnderSDA(akActor)
        Debug.Trace("RotM_Exit: approval-exit blocked sid=" + RotM_Derive.GetStableIdentity(akActor) + " reason=sda approval=" + aiApproval)
        return
    endif
    ; Phase 15 E1 (D218): with Romantasy loaded, its Lover and Spouse never leave over approval.
    if IsRomantasyBond(akActor)
        Debug.Trace("RotM_Exit: approval-exit blocked sid=" + RotM_Derive.GetStableIdentity(akActor) + " reason=romantasy level=" + GetRomantasyLevel(akActor) + " approval=" + aiApproval)
        return
    endif
    if !RotM_Follower.IsFollower(akActor)
        return
    endif
    ; Phase 15 E1 (D217): the menu can turn the approval exit off for every follower.
    if !RotM_Config.IsApprovalExitOn()
        Debug.Trace("RotM_Exit: approval-exit blocked sid=" + RotM_Derive.GetStableIdentity(akActor) + " reason=off approval=" + aiApproval)
        return
    endif
    ExitByApproval(akActor, asReason)
EndFunction

; ---- Phase 14 E5 - the spouse and Serana Dialogue Add-On hold the exit (D192, D193, D194) ----

; D193: a spouse is an actor in PlayerMarriedFaction (Skyrim.esm 0x0C6472). Only the end of the
; wedding (RelationshipMarriageWedding) adds the actor to it; courting uses another faction and a
; failed wedding adds nothing. Read only: RotM never writes the faction nor the relationship rank.
bool Function IsPlayerSpouse(Actor akActor) global
    if akActor == None
        return false
    endif
    Faction married = Game.GetFormFromFile(0x000C6472, "Skyrim.esm") as Faction
    if married == None
        return false
    endif
    return akActor.IsInFaction(married)
EndFunction

string Function GetSDAPluginName() global
    return "SeranaDialogAddon.esp"
EndFunction

; D194: true when Serana Dialogue Add-On is loaded. Never logs (RotM_Derive.IsPluginPresent).
bool Function IsSDAPresent() global
    return RotM_Derive.IsPluginPresent(GetSDAPluginName())
EndFunction

; Serana: the DLC1Serana actor base (Dawnguard.esm 0x002B6C). D019: presence before GetFormFromFile.
bool Function IsSerana(Actor akActor) global
    if akActor == None
        return false
    endif
    if !RotM_Derive.IsPluginPresent("Dawnguard.esm")
        return false
    endif
    Form base = Game.GetFormFromFile(0x00002B6C, "Dawnguard.esm")
    if base == None
        return false
    endif
    return akActor.GetActorBase() == base
EndFunction

bool Function IsSeranaUnderSDA(Actor akActor) global
    if !IsSDAPresent()
        return false
    endif
    return IsSerana(akActor)
EndFunction

; Reads one SDA global (0 when absent). D019: presence checked in the same function. Read only.
float Function GetSDAGlobal(int aiFormId) global
    string plugin = GetSDAPluginName()
    if !RotM_Derive.IsPluginPresent(plugin)
        return 0.0
    endif
    GlobalVariable g = Game.GetFormFromFile(aiFormId, plugin) as GlobalVariable
    if g == None
        return 0.0
    endif
    return g.GetValue()
EndFunction

; The SDA flags, measured in its scripts (Docs/Estudo-SDA-1.1.md): each is 0 or 1, never a scale.
; SDA_IsSeranaMarried 0xB5819B (set to 1 by the SDA wedding), SDA_Friendship 0x4162C4 (set to 1
; after "Touching the Sky" or seven days together; no script lowers it).
; The panel line, in player words; "" when it does not apply.
string Function BuildSDALine(Actor akActor) global
    if !IsSeranaUnderSDA(akActor)
        return ""
    endif
    string line = "Serana Dialogue Add-On keeps her story. She will not leave you over this."
    if GetSDAGlobal(0x00B5819B) >= 1.0
        line = "Married to you, as Serana Dialogue Add-On tells it. She will not leave you over this."
    elseif GetSDAGlobal(0x004162C4) >= 1.0
        line = "A friend, as Serana Dialogue Add-On tells it. She will not leave you over this."
    endif
    Debug.Trace("RotM_Exit: sda line sid=" + RotM_Derive.GetStableIdentity(akActor) + " married=" + (GetSDAGlobal(0x00B5819B) as int) + " friendship=" + (GetSDAGlobal(0x004162C4) as int))
    return line
EndFunction

; ---- Phase 15 E1 - Romantasy Lover and Spouse hold the exit (D218, D219) ----

; The plugin, and the name its SKSE DLL declares (read from the DLL's SKSEPlugin_Version data,
; D218; the file name is not what SKSE.GetPluginVersion takes, see D029).
string Function GetRomantasyPlugin() global
    return "CS_Romantasy.esp"
EndFunction

string Function GetRomantasyDll() global
    return "Romantasy"
EndFunction

; Romantasy levels run 1-6 (Stranger..Spouse), 0 for an actor it does not manage. 5 = Lover.
int Function GetRomantasyBondLevel() global
    return 5
EndFunction

; D218: both the plugin and the DLL. Without the DLL the native GetLevel has nothing bound to it,
; so it is never called. Never logs.
bool Function IsRomantasyPresent() global
    if !RotM_Derive.IsPluginPresent(GetRomantasyPlugin())
        return false
    endif
    return SKSE.GetPluginVersion(GetRomantasyDll()) >= 0
EndFunction

; The Romantasy level of the actor, 0 when Romantasy is absent or does not manage it. Read only:
; RotM never changes Romantasy points or levels. Presence checked in this function.
int Function GetRomantasyLevel(Actor akActor) global
    if akActor == None
        return 0
    endif
    if !IsRomantasyPresent()
        return 0
    endif
    return Romantasy.GetLevel(akActor)
EndFunction

; D218: Lover or Spouse in Romantasy (its Spouse is not the vanilla marriage, so D193 misses it).
bool Function IsRomantasyBond(Actor akActor) global
    if akActor == None
        return false
    endif
    if !IsRomantasyPresent()
        return false
    endif
    return Romantasy.GetLevel(akActor) >= GetRomantasyBondLevel()
EndFunction

; D219: the panel line for a Romantasy bond, in the same slot as the SDA line ("" when none).
string Function BuildRomantasyLine(Actor akActor) global
    int lv = GetRomantasyLevel(akActor)
    if lv < GetRomantasyBondLevel()
        return ""
    endif
    string line = "Your lover, as Romantasy tells it. Approval alone will not make them leave."
    if lv >= 6
        line = "Your spouse, as Romantasy tells it. Approval alone will not make them leave."
    endif
    Debug.Trace("RotM_Exit: romantasy line sid=" + RotM_Derive.GetStableIdentity(akActor) + " level=" + lv)
    return line
EndFunction

; D037: a protected/essential follower in bleedout does not die; approval drops and the exit
; comes when it crosses the threshold. An unprotected one does not bleed out (it dies, A-11). Alias 1 event.
Function HandleBleedout(Actor akActor) global
    if akActor == None
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    ActorBase ab = akActor.GetActorBase()
    bool prot = ab != None && (ab.IsProtected() || ab.IsEssential())
    bool isF = RotM_Follower.IsFollower(akActor)
    Debug.Trace("RotM_Exit: bleedout sid=" + sid + " protected" + RotM_Panel.LogBool(prot) + " isfollower" + RotM_Panel.LogBool(isF))
    if !prot || !isF
        return
    endif
    ; Phase 12c E1 (D147): probe of the "help" case B (player in combat and near at the fall).
    RotM_Relation.LogBleedEnter(akActor)
    int now = RotM_Approval.ModApprovalWithReason(akActor, GetBleedoutDelta(), GetBleedoutReason())
    ; Phase 12c E2 (D156): the fall stays open for the help of the player. Phase 12c E4 (D161): it
    ; closes on the help, or on the first heal after the follower got up on its own.
    StorageUtil.SetIntValue(None, GetKeyBleedOpen() + sid, 1)
    StorageUtil.UnsetFloatValue(None, GetKeyBleedUp() + sid)
    Debug.Trace("RotM_Exit: bleedout cost sid=" + sid + " helped=0 delta=" + GetBleedoutDelta())
    CheckExitByApproval(akActor, now, GetBleedoutReason())
EndFunction

; ---- Phase 12c E2 - the help at the fall (D156, case A of D147) ----

string Function GetKeyBleedOpen() global
    return "RotM_bleed_open_"
EndFunction

int Function GetBleedHelpDelta() global
    return 20
EndFunction

string Function GetBleedHelpReason() global
    return "bleedout_help"
EndFunction

; A heal of the player on a follower whose fall is still open: +20 back (net -10 with the -30 of
; the fall), once per fall, with no notice of its own (the band notice still shows if it moves).
Function HandleBleedHelp(Actor akActor) global
    if akActor == None
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == "" || StorageUtil.GetIntValue(None, GetKeyBleedOpen() + sid, 0) != 1
        return
    endif
    if !RotM_Follower.IsFollower(akActor)
        return
    endif
    StorageUtil.UnsetIntValue(None, GetKeyBleedOpen() + sid)
    RotM_Approval.ModApprovalWithReason(akActor, GetBleedHelpDelta(), GetBleedHelpReason())
    RotM_Relation.SetHelpedBleed(sid, Utility.GetCurrentGameTime())
    Debug.Trace("RotM_Exit: bleedout help sid=" + sid + " helped=1 delta=" + GetBleedHelpDelta())
EndFunction

; ---- Phase 12c E4 - the bleedout watch and the heal that lifts the follower (D161) ----

int Function GetWatchSpellFormId() global
    return 0x811
EndFunction

Spell Function GetWatchSpell() global
    return Game.GetFormFromFile(GetWatchSpellFormId(), GetPluginFile()) as Spell
EndFunction

; Real time (Utility.GetCurrentRealTime) at which the watch saw the follower get up.
string Function GetKeyBleedUp() global
    return "RotM_bleed_up_"
EndFunction

; Seconds after the watch saw the follower up in which a heal of the player still counts as the
; heal that lifted it: the heal reaches Papyrus after the engine applied it, and the engine may
; already have ended the fall (IsBleedingOut false inside the event).
float Function GetBleedHelpGraceSeconds() global
    return 3.0
EndFunction

; Receiver of RotM_BleedWatch: abDown true when the follower falls, false when it is up again.
Function HandleBleedWatch(Actor akActor, bool abDown) global
    if akActor == None
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return
    endif
    if abDown
        StorageUtil.UnsetFloatValue(None, GetKeyBleedUp() + sid)
    else
        StorageUtil.SetFloatValue(None, GetKeyBleedUp() + sid, Utility.GetCurrentRealTime())
    endif
    Debug.Trace("RotM_Exit: bleedout watch sid=" + sid + " down" + RotM_Panel.LogBool(abDown) + " open=" + StorageUtil.GetIntValue(None, GetKeyBleedOpen() + sid, 0))
    RotM_Recover.HandleHurtBleed(akActor, sid, abDown)
EndFunction

; Seconds since the watch saw the follower up; -1.0 when it did not (still down, or no watch).
float Function GetSecondsSinceUp(string asSid) global
    float up = StorageUtil.GetFloatValue(None, GetKeyBleedUp() + asSid, -1.0)
    if up < 0.0
        return -1.0
    endif
    float secs = Utility.GetCurrentRealTime() - up
    if secs < 0.0
        ; the real-time clock restarts with the game: a stamp from an earlier session is old
        return 9999.0
    endif
    return secs
EndFunction

; A heal of the player (MagicRestoreHealth) on the tracked follower whose fall is open. It is the
; help when the follower is still down, when the watch has not seen it up yet, or when it got up at
; most GetBleedHelpGraceSeconds() ago (the heal that lifted it). Later than that it got up on its
; own: the fall closes without help. One help per fall: HandleBleedHelp closes the fall.
Function HandlePlayerHeal(Actor akActor, bool abBleeding) global
    if akActor == None
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == "" || StorageUtil.GetIntValue(None, GetKeyBleedOpen() + sid, 0) != 1
        return
    endif
    float secs = GetSecondsSinceUp(sid)
    if abBleeding || secs < 0.0 || secs <= GetBleedHelpGraceSeconds()
        HandleBleedHelp(akActor)
        return
    endif
    StorageUtil.UnsetIntValue(None, GetKeyBleedOpen() + sid)
    Debug.Trace("RotM_Exit: bleedout help refused sid=" + sid + " reason=up_alone secs=" + (secs as int))
EndFunction

; Gives the watch ability to the tracked follower once (D161).
Function GiveBleedWatch(Actor akActor) global
    Spell sp = GetWatchSpell()
    if akActor == None || sp == None || akActor.HasSpell(sp)
        return
    endif
    bool ok = akActor.AddSpell(sp, false)
    Debug.Trace("RotM_Exit: bleedout watch given sid=" + RotM_Derive.GetStableIdentity(akActor) + " ok" + RotM_Panel.LogBool(ok))
EndFunction

; Alias 1 ("Follower") receives the OnEnterBleedout of the protected one: the alias is filled
; by script with the first protected/essential follower of the group (only one; more than one
; needs more aliases). Called by SyncRoster. Releases the alias when the occupant left the group.
Function TrackFollowers(Actor[] akFollowers) global
    Quest q = Game.GetFormFromFile(GetExitQuestFormId(), GetPluginFile()) as Quest
    if q == None
        return
    endif
    ReferenceAlias fa = q.GetAlias(GetFollowerAliasId()) as ReferenceAlias
    if fa == None
        return
    endif
    Actor cur = fa.GetActorReference()
    int i = 0
    if cur != None
        while i < akFollowers.Length
            if akFollowers[i] == cur
                GiveBleedWatch(cur)
                return
            endif
            i += 1
        endWhile
        Spell sp = GetWatchSpell()
        if sp != None
            cur.RemoveSpell(sp)
        endif
        fa.Clear()
        Debug.Trace("RotM_Exit: bleedout tracking cleared")
    endif
    i = 0
    while i < akFollowers.Length
        Actor a = akFollowers[i]
        if a != None
            ActorBase ab = a.GetActorBase()
            if ab != None && (ab.IsProtected() || ab.IsEssential())
                fa.ForceRefTo(a)
                Debug.Trace("RotM_Exit: bleedout tracking sid=" + RotM_Derive.GetStableIdentity(a))
                GiveBleedWatch(a)
                return
            endif
        endif
        i += 1
    endWhile
EndFunction

Event OnEnterBleedout()
    HandleBleedout(GetActorReference())
EndEvent

; Phase 12c E1 (D147): probe of the "help" case A (the player heals the fallen follower).
; The body returns at once unless the caster is the player.
Event OnMagicEffectApply(ObjectReference akCaster, MagicEffect akEffect)
    RotM_Relation.HandleMagicOnFollower(GetActorReference(), akCaster, akEffect)
EndEvent

; ============================================================
; E2 - A-11: the wallet materializes on the corpse
; ============================================================
; `received + earned` become gold ON THE BODY (the player recovers 100% when looting, D-12 C)
; and the two counters reset. Without a wallet, no gold and the line comes out with materialized=0.
Function MaterializeOnDeath(Actor akActor) global
    if akActor == None
        Debug.Trace("RotM_Exit: refused death reason=no_actor materialized=0 received=0 earned=0")
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        Debug.Trace("RotM_Exit: refused death reason=no_sid materialized=0 received=0 earned=0")
        return
    endif
    int r = RotM_Wallet.GetGoldReceivedByStableId(sid)
    int e = RotM_Wallet.GetGoldEarnedByStableId(sid)
    int total = r + e
    if total > 0
        Form gold = GetGoldForm()
        if gold != None
            akActor.AddItem(gold, total, true)
        else
            Debug.Trace("RotM_Exit: refused death sid=" + sid + " reason=no_gold_form amount=" + total)
        endif
    endif
    RotM_Wallet.SetGoldReceivedByStableId(sid, 0)
    RotM_Wallet.SetGoldEarnedByStableId(sid, 0)
    int r2 = RotM_Wallet.GetGoldReceivedByStableId(sid)
    int e2 = RotM_Wallet.GetGoldEarnedByStableId(sid)
    Debug.Trace("RotM_Exit: death " + sid + " materialized=" + total + " received=" + r2 + " earned=" + e2)
EndFunction

; Single death path. Writes the exit line of mode c (nothing returned to the player while
; alive: the one who recovers is the corpse loot) and then materializes the wallet.
Function OnFollowerDeath(Actor akActor, Actor akKiller) global
    if akActor == None
        Debug.Trace("RotM_Exit: refused death reason=no_actor materialized=0 received=0 earned=0")
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    int keptAll = CountInventoryStacks(akActor)
    Debug.Trace("RotM_Exit: " + sid + " mode=" + GetModeDeath() + " returned=0 gold=0 kept=" + keptAll)
    RotM_Study.Abandon(akActor, "left")
    ; Phase 15 E2 (D225): a guild contract the follower had open closes as a failure.
    RotM_Contract.ReleaseFor(akActor, "dead")
    MaterializeOnDeath(akActor)
EndFunction

; ============================================================
; death trigger - PO3 OnActorKilled (D024)
; ============================================================
; `OnActorKilled` arrives for EVERY death in the game (critter, bandit, NPC): the filter is
; here, not in the registration. `RotM_Follower.IsFollower` is the same vanilla signal as the
; rest of the mod (D-4), and does not depend on a filled alias, on a load, or on who was
; recruited when. The player is never a follower; its guard stays explicit so that the
; player's wallet is not touched the day that changes.
;
; D031 - what the C1 exit round measured and what changed here.
; The Farengar `Actor.Kill` returned HTTP 200 and NO `mode=c`/`death` line came out, and the
; rejection branch wrote nothing: "the event did not arrive" and "the filter rejected" gave
; the same (empty) log. Two changes, both observable in the next round:
;   1. TWO new lines per death: `RotM_Exit: killed victim=<sid> killer=<sid>` at the event
;      entry (the player alias) and `RotM_Exit: handle victim=<sid>
;      isfollower... teammate... cfac... crank... hfac... hrank... taken...` at the filter
;      exit. Without `killed` the hook did not fire; with `killed` and `taken=false` the
;      trigger arrived and the filter rejected. Neither uses the word `death` or `mode=`,
;      because the criterion looks for the ABSENCE of both in the negative control.
;   2. Each bond signal is read in its OWN FUNCTION (one native call per function).
;      If one of them fails on the freshly dead actor, Papyrus aborts ONLY that function and
;      returns its default; the others keep measuring. Without this separation, a failure in
;      `IsPlayerTeammate` took down the whole `IsFollower` and the filter rejected in
;      silence - which is one of the two explanations the round could not separate.
; The DURABLE signal is faction membership (`CurrentFollowerFaction`/`CurrentHireling`):
; it lives on the actor and survives death. The rank floor of 0 still holds because NFF marks
; the faction and leaves rank -1 on dismissal (D-4 false positive closed again).
bool Function ProbeIsFollower(Actor akActor) global
    if akActor == None
        return false
    endif
    ; D209: the signal, not IsFollower: an excluded follower that dies still leaves its wallet gold
    ; on the body, or the gold would be lost.
    return RotM_Follower.IsFollowerSignal(akActor)
EndFunction

bool Function ProbeTeammate(Actor akActor) global
    if akActor == None
        return false
    endif
    return akActor.IsPlayerTeammate()
EndFunction

bool Function ProbeInFaction(Actor akActor, Faction akFaction) global
    if akActor == None || akFaction == None
        return false
    endif
    return akActor.IsInFaction(akFaction)
EndFunction

int Function ProbeFactionRank(Actor akActor, Faction akFaction) global
    if akActor == None || akFaction == None
        return -1
    endif
    return akActor.GetFactionRank(akFaction)
EndFunction

bool Function IsKilledFollower(Actor akVictim) global
    if akVictim == None
        return false
    endif
    if akVictim == Game.GetPlayer()
        return false
    endif
    if ProbeIsFollower(akVictim)
        return true
    endif
    ; second pass with the probes isolated (D031): the signal that survives death
    if ProbeTeammate(akVictim)
        return true
    endif
    Faction cf = RotM_Follower.GetCurrentFollowerFaction()
    if ProbeInFaction(akVictim, cf) && ProbeFactionRank(akVictim, cf) >= 0
        return true
    endif
    Faction hf = RotM_Follower.GetHirelingFaction()
    if ProbeInFaction(akVictim, hf) && ProbeFactionRank(akVictim, hf) >= 0
        return true
    endif
    return false
EndFunction

; Entry of the PO3 event - called by the player alias, before the filter (D031).
Function TraceKilledIn(Actor akVictim, Actor akKiller) global
    string vsid = "None"
    if akVictim != None
        vsid = RotM_Derive.GetStableIdentity(akVictim)
    endif
    string ksid = "None"
    if akKiller != None
        ksid = RotM_Derive.GetStableIdentity(akKiller)
    endif
    Debug.Trace("RotM_Exit: killed victim=" + vsid + " killer=" + ksid)
EndFunction

; Filter exit - one line per death with each probe and the verdict (D031).
; Each read is in its own function: the one that fails returns its default and the line comes
; out anyway. `taken` is what `HandleActorKilled` decided.
Function TraceHandle(Actor akVictim, bool abTaken) global
    string sid = "None"
    if akVictim != None
        sid = RotM_Derive.GetStableIdentity(akVictim)
    endif
    bool isF = ProbeIsFollower(akVictim)
    bool team = ProbeTeammate(akVictim)
    Faction cf = RotM_Follower.GetCurrentFollowerFaction()
    bool cfac = ProbeInFaction(akVictim, cf)
    int crank = ProbeFactionRank(akVictim, cf)
    Faction hf = RotM_Follower.GetHirelingFaction()
    bool hfac = ProbeInFaction(akVictim, hf)
    int hrank = ProbeFactionRank(akVictim, hf)
    Debug.Trace("RotM_Exit: handle victim=" + sid + " isfollower" + RotM_Panel.LogBool(isF) + " teammate" + RotM_Panel.LogBool(team) + " cfac" + RotM_Panel.LogBool(cfac) + " crank=" + crank + " hfac" + RotM_Panel.LogBool(hfac) + " hrank=" + hrank + " taken" + RotM_Panel.LogBool(abTaken))
EndFunction

; Body of the PO3 event (RotM_ExitPlayerAlias.Event OnActorKilled calls this function).
; No aliases, no polling: the caller is the engine. The verdict goes to the log BEFORE the
; effect (D031): the `handle` line separates rejection from a missing event, and `mode=c`/`death`
; keep coming out only when the filter accepts.
Function HandleActorKilled(Actor akVictim, Actor akKiller) global
    bool taken = IsKilledFollower(akVictim)
    TraceHandle(akVictim, taken)
    if !taken
        return
    endif
    OnFollowerDeath(akVictim, akKiller)
EndFunction

; ============================================================
; E3 - "exit" section of the panel (D008/D-26)
; ============================================================
; What the follower would return NOW, per mode. The projection invents no trigger or
; threshold: the live modes are a and b (c requires death; dismissal returns nothing by D-18),
; and "b" only differs when the derived trait brings Ganancioso. The `nonEquipped` list is what
; the panel shows and Follower Stats does not have (D-26) - no health/magicka/stamina/level/
; skills field. It uses the SAME IsReturnableForm as the return: the quest item only enters
; the list when the trait returns it (D024).

string Function JsonSafeText(string s) global
    ; The name of an item comes from the game and the payload is JSON built by hand: it goes
    ; through the real escape (C2 E3), no longer collapsed to a generic label.
    return RotM_Panel.EscapeJson(s)
EndFunction

string Function BuildExitModeJson(int items, int gold, int kept) global
    return "{\"items\":" + items + ",\"gold\":" + gold + ",\"kept\":" + kept + "}"
EndFunction

string Function EmptyExitSectionJson() global
    return "{\"greedy\":false,\"a\":" + BuildExitModeJson(0, 0, 0) + ",\"b\":" + BuildExitModeJson(0, 0, 0) + ",\"c\":{\"materialized\":0},\"dispensa\":" + BuildExitModeJson(0, 0, 0) + ",\"nonEquipped\":[]}"
EndFunction

; Phase 14 E6 (D199): how many unequipped stacks the panel JSON lists by name; the rest is the
; count in nonEquippedMore (the page shows 8 rows and "and N more").
int Function GetPanelListMax() global
    return 24
EndFunction

; IsReturnableForm with the worn set already read (RotM_Shop.WornForms): the same test, without
; the per-item slot scan. Gold is matched by the form the caller skips, as before.
bool Function IsReturnableFormWorn(Actor akActor, Form akForm, Form[] akQuestItems, bool abGreedy, Form[] akWorn) global
    if akActor == None || akForm == None
        return false
    endif
    if !akForm.IsPlayable()
        return false
    endif
    if akActor.IsEquipped(akForm)
        return false
    endif
    if IsQuestItemForm(akWorn, akForm)
        return false
    endif
    if IsQuestItemForm(akQuestItems, akForm) && IsQuestItemKeptByTrait(abGreedy)
        return false
    endif
    return true
EndFunction

string Function BuildExitSectionJson(Actor akActor) global
    if akActor == None
        return EmptyExitSectionJson()
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return EmptyExitSectionJson()
    endif
    bool greedy = IsGreedy(akActor)
    int received = RotM_Wallet.GetGoldReceivedByStableId(sid)
    int earned = RotM_Wallet.GetGoldEarnedByStableId(sid)
    ; Phase 14 E6 (D199): ONE pass over the inventory, read in one call. The old build walked it
    ; three times and ran IsFormEquipped (~17 natives that each wait a frame) per stack: 206
    ; returnable stacks took 123 s, and the panel sat on its loading line all that time. Same
    ; predicate as IsReturnableForm (IsEquipped, then the worn set read once), and only the
    ; listed stacks pay for the name and the count.
    Form[] inv = akActor.GetContainerForms()
    int total = inv.Length
    Form[] questItems = GetQuestItemForms(akActor)
    Form[] worn = RotM_Shop.WornForms(akActor)
    Form gold = GetGoldForm()
    int listMax = GetPanelListMax()
    string list = "["
    int written = 0
    int nonEq = 0
    int i = 0
    while i < total
        Form f = inv[i]
        if f != None && f != gold
            if IsReturnableFormWorn(akActor, f, questItems, greedy, worn)
                nonEq += 1
                if written < listMax
                    string nm = f.GetName()
                    if nm == ""
                        nm = "unnamed item" ; D167: a phrase, not the bare word the cache recases
                    endif
                    int units = akActor.GetItemCount(f)
                    if written > 0
                        list += ","
                    endif
                    list += "{\"name\":\"" + JsonSafeText(nm) + "\",\"count\":" + units + "}"
                    written += 1
                endif
            endif
        endif
        i += 1
    endWhile
    list += "]"
    int keptByRule = total - nonEq
    int keptAll = total
    string aMod = BuildExitModeJson(nonEq, received, keptByRule)
    int bItems = nonEq
    int bGold = received
    int bKept = keptByRule
    if greedy
        bItems = 0
        bGold = 0
        bKept = keptAll
    endif
    string bMod = BuildExitModeJson(bItems, bGold, bKept)
    string cMod = "{\"materialized\":" + (received + earned) + "}"
    string dMod = BuildExitModeJson(0, 0, keptAll)
    string greedyStr = RotM_Panel.JsonBool(greedy)
    return "{\"greedy\"" + greedyStr + ",\"a\":" + aMod + ",\"b\":" + bMod + ",\"c\":" + cMod + ",\"dispensa\":" + dMod + ",\"nonEquipped\":" + list + ",\"nonEquippedMore\":" + (nonEq - written) + "}"
EndFunction

; ============================================================
; observable trait (one line with everything the item reads)
; ============================================================
; `equipped` counts what is worn/wielded NOW; `nonEquipped` counts what the rule WOULD return
; (already with the trait: an unequipped quest item only enters the count when the trait
; returns it). A quest item kept by the Greedy appears in neither, so `total` can be larger
; than `equipped + nonEquipped` - and that is what reveals the case (D024).

Function TraceExit(Actor akActor, string tag) global
    string sid = "None"
    if akActor != None
        sid = RotM_Derive.GetStableIdentity(akActor)
    endif
    bool greedy = false
    int total = 0
    int equipped = 0
    int nonEq = 0
    int received = 0
    int earned = 0
    if akActor != None
        greedy = IsGreedy(akActor)
        total = CountInventoryStacks(akActor)
        equipped = CountEquippedStacks(akActor)
        nonEq = CountReturnableStacks(akActor)
        received = RotM_Wallet.GetGoldReceived(akActor)
        earned = RotM_Wallet.GetGoldEarned(akActor)
    endif
    string greedyStr = RotM_Panel.LogBool(greedy)
    Debug.Trace("RotM_Exit: state " + sid + " greedy" + greedyStr + " total=" + total + " equipped=" + equipped + " nonEquipped=" + nonEq + " received=" + received + " earned=" + earned + " tag=" + tag)
EndFunction
