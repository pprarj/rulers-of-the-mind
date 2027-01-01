Scriptname RotM_Capture Hidden
; Rulers of the Mind - a follower captured on an Adventurers Guild contract (Phase 15 E4,
; D235-D242).
;
; On waking, a drawn capture marks the claim captured in the guild mod (CaptureClaim, D235) and
; the follower leaves the group for a while (D237): it is skipped by RotM_Follower.GetFollowers,
; is no longer a player teammate, and is held near the claim's spot (ghost, restrained, activation
; blocked, the rescue quest's stay package). The vanilla follower slot and factions are not touched,
; so the way back is exact. The rescue quest starts by a script event (D236), so the captive, the
; spot and the place fill before the letter is made, and the letter goes to the courier; with no
; courier delivery within 2 game days it goes straight into the inventory. Receiving the letter
; only marks it: the quest, its markers, its journal entry and the deadline start when the player
; reads it, or 3 game days after the delivery when it is never read. No screen message tells of the
; capture before that.
; The held captive kneels, tied (D256), and two captors of the place's kind (bandit, warlock or
; vampire) stand by it from the player's first arrival (D257); they leave once the capture is over
; and the player is away. While held the captive is in the vanilla dunPrisonerFaction, so the
; captors do not attack it; the follower factions are not touched.
; Where the place has a map marker a hired collector waits by it once the quest is open: the player
; may pay the ransom (300 + 50 per player level, at most 3000) instead of fighting. The offer is
; over when the player hurts the collector, the collector dies, or the player fights the captors.
; Every way out settles the claim as a failure (SettleClaim(id, false), D238): the guild mod never
; hands the claim to the player. The reward of a rescue is approval (D239). When the deadline
; passes, a letter from the follower itself comes by courier (its own quest).
;
; One capture at a time (one rescue quest). This script never names the guild mod: RotM_Contract
; and RotM_AoT do. Without the guild mod nothing starts here; with it removed mid-capture the
; follower comes back to the group (reason=aot_removed).
;
; Observable (Papyrus.0.log):
;   RotM_Capture: capture start sid=<sid> id=<id> kind=boss|chest spot=<formid> place=<name> days=<d> family=<0..3> team=<0|1>
;   RotM_Capture: capture hold sid=<sid> at=start|load|again ghost=yes|no wait=<WaitingForPlayer read back> pose=sent|no_3d prisoner=yes|no
;   RotM_Capture: capture captors sid=<sid> family=<1..3> level=<follower level> a=<formid|0> b=<formid|0>
;   RotM_Capture: capture captors gone n=<deleted> left=<still loaded>
;   RotM_Capture: capture letter sid=<sid> id=<id> via=courier|none priced=<0|1>
;   RotM_Capture: capture letter direct sid=<sid> reason=no_courier|late
;   RotM_Capture: capture letter given sid=<sid>
;   RotM_Capture: capture letter read sid=<sid> until=<t>
;   RotM_Capture: capture letter unread_open sid=<sid> until=<t>
;   RotM_Capture: capture envoy at=<formid> dist=<d> place=<name>
;   RotM_Capture: capture ransom price=<p> paid=<p>|refused|void why=hit|dead|fight
;   RotM_Capture: capture calm a=<formid>
;   RotM_Capture: capture farewell sent|given|read sid=<sid>
;   RotM_Capture: capture farewell none sid=<sid> reason=protected|no_quest|no_courier
;   RotM_Capture: capture rescued sid=<sid> id=<id> code=<c> delta=<d> approval=<a>
;   RotM_Capture: capture expired sid=<sid> id=<id> code=<c> delta=<d> approval=<a>
;   RotM_Capture: capture end sid=<sid> id=<id> reason=dead|left|dismissed|excluded|aot_removed|orphan code=<c> back=<0|1>
;   RotM_Recover: contract line sid=<sid> kind=rescued row=<r> said=yes|no [reason=...]

; ---- keys (StorageUtil, ObjKey None) ----

string Function K(string asName) global
    return "RotM_aot:cap:" + asName
EndFunction

; ---- forms of RulersOfTheMind.esl ----

int Function GetQuestLocalId() global
    return 0x833
EndFunction

int Function GetEventLocalId() global
    return 0x834
EndFunction

Quest Function GetQuest() global
    string plugin = RotM_Exit.GetPluginFile()
    if !RotM_Derive.IsPluginPresent(plugin)
        return None
    endif
    return Game.GetFormFromFile(GetQuestLocalId(), plugin) as Quest
EndFunction

Keyword Function GetEvent() global
    string plugin = RotM_Exit.GetPluginFile()
    if !RotM_Derive.IsPluginPresent(plugin)
        return None
    endif
    return Game.GetFormFromFile(GetEventLocalId(), plugin) as Keyword
EndFunction

int Function GetRansomLocalId() global
    return 0x8C6
EndFunction

int Function GetFarewellQuestLocalId() global
    return 0x8D4
EndFunction

int Function GetFarewellEventLocalId() global
    return 0x8D5
EndFunction

GlobalVariable Function GetRansomGlobal() global
    string plugin = RotM_Exit.GetPluginFile()
    if !RotM_Derive.IsPluginPresent(plugin)
        return None
    endif
    return Game.GetFormFromFile(GetRansomLocalId(), plugin) as GlobalVariable
EndFunction

Faction Function GetPrisonerFaction() global
    return Game.GetFormFromFile(0x000AA784, "Skyrim.esm") as Faction
EndFunction

WICourierScript Function GetCourier() global
    return Game.GetFormFromFile(0x00039F82, "Skyrim.esm") as WICourierScript
EndFunction

; ---- state ----

bool Function IsOn() global
    return StorageUtil.GetIntValue(None, K("on"), 0) == 1
EndFunction

bool Function IsCaptive(Actor akActor) global
    if akActor == None || !IsOn()
        return false
    endif
    return StorageUtil.GetFormValue(None, K("actor")) == akActor as Form
EndFunction

; D255: who holds a captive there. 1 bandit camp, 2 warlock lair, 3 vampire lair, 0 none (a
; capture needs one of them).
int Function FamilyOf(Location akPlace) global
    if akPlace == None
        return 0
    endif
    if akPlace.HasKeyword(Game.GetFormFromFile(0x000130DF, "Skyrim.esm") as Keyword)
        return 1
    elseif akPlace.HasKeyword(Game.GetFormFromFile(0x000130EC, "Skyrim.esm") as Keyword)
        return 2
    elseif akPlace.HasKeyword(Game.GetFormFromFile(0x000130EB, "Skyrim.esm") as Keyword)
        return 3
    endif
    return 0
EndFunction

; The rescue is open (journal, markers, deadline) once the letter was read, or 3 game days after it
; arrived unread. A capture made by an earlier version has its deadline already and counts as open.
bool Function IsOpen() global
    return StorageUtil.HasFloatValue(None, K("until"))
EndFunction

; D254: game days the courier gets before the letter goes straight to the player.
float Function GetLetterDays() global
    return 2.0
EndFunction

; Game days a delivered letter may stay unread before the rescue opens by itself.
float Function GetUnreadDays() global
    return 3.0
EndFunction

; 300 gold plus 50 per player level, at most 3000.
int Function RansomFor(int aiLevel) global
    int price = 300 + 50 * aiLevel
    if price > 3000
        price = 3000
    endif
    return price
EndFunction

int Function GetPaidApproval() global
    return 5
EndFunction

; D240: the followers the mod already protects from leaving over approval are never captured.
; "" when the follower may be captured, else who protects it.
string Function ProtectedReason(Actor akActor) global
    if RotM_Panel.IsHousecarl(akActor)
        return "housecarl"
    elseif RotM_Exit.IsPlayerSpouse(akActor)
        return "spouse"
    elseif RotM_Exit.IsSeranaUnderSDA(akActor)
        return "sda"
    elseif RotM_Exit.IsRomantasyBond(akActor)
        return "romantasy"
    endif
    return ""
EndFunction

; D239: approval on a rescue, and the loss when nobody came. Both go through the MCM scale.
int Function GetRescueApproval() global
    return 15
EndFunction

int Function GetExpireApproval() global
    return -25
EndFunction

; ---- the capture (D235-D237) ----

; Captures the follower and opens the rescue quest. The spot and the place were read by the caller
; before any other call on the claim. Returns "" when it happened, else why not: the contract then
; turns the outcome into a hurt follower and settles the claim as a failure (state 2 or 3).
string Function TryCapture(Actor akActor, string asSid, int aiId, ObjectReference akSpot, Location akPlace) global
    if akActor == None
        return "no_actor"
    endif
    string prot = ProtectedReason(akActor)
    if prot != ""
        return "protected who=" + prot
    endif
    if akSpot == None
        return "no_spot"
    endif
    ; D255: only a bandit camp, a warlock lair or a vampire lair holds captives.
    if FamilyOf(akPlace) == 0
        return "no_humanoid"
    endif
    Quest q = GetQuest()
    Keyword ev = GetEvent()
    if q == None || ev == None
        return "no_quest"
    endif
    if IsOn() || q.IsRunning() || q.IsStopping()
        return "quest_busy"
    endif
    int code = RotM_AoT.CaptureClaim(aiId)
    if code != 0
        return "refused code=" + code
    endif
    ; The claim is captured in the guild mod from here on: every way out settles it.
    StorageUtil.SetIntValue(None, K("on"), 1)
    StorageUtil.SetStringValue(None, K("sid"), asSid)
    StorageUtil.SetIntValue(None, K("id"), aiId)
    StorageUtil.SetFormValue(None, K("actor"), akActor)
    StorageUtil.SetFormValue(None, K("spot"), akSpot)
    if !ev.SendStoryEventAndWait(akPlace, akActor, akSpot) || !q.IsRunning()
        Clear()
        if q.IsRunning()
            q.Stop()
        endif
        return "quest_start"
    endif
    int team = 0
    if akActor.IsPlayerTeammate()
        team = 1
    endif
    StorageUtil.SetIntValue(None, K("team"), team)
    int price = RansomFor(Game.GetPlayer().GetLevel())
    StorageUtil.SetIntValue(None, K("price"), price)
    GlobalVariable ransom = GetRansomGlobal()
    if ransom != None
        ransom.SetValue(price as float)
        q.UpdateCurrentInstanceGlobal(ransom)
    endif
    ; A collector can wait only where the place has a map marker (the alias stays empty else).
    int priced = 0
    if GetEnvoy(q) != None && ransom != None
        priced = 1
    endif
    StorageUtil.SetIntValue(None, K("priced"), priced)
    int days = RotM_Config.GetCaptureDays()
    int family = FamilyOf(akPlace)
    StorageUtil.SetIntValue(None, K("days"), days)
    StorageUtil.SetIntValue(None, K("family"), family)
    StorageUtil.SetFloatValue(None, K("sent"), Utility.GetCurrentGameTime())
    Hold(akActor, akSpot)
    ; A follower held only by the teammate flag (a mod follower with its own quest) shows no
    ; signal once held; dismissed is read only when the factions still showed one here.
    StorageUtil.SetIntValue(None, K("sig"), RotM_Follower.IsFollowerSignal(akActor) as int)
    q.RegisterForSingleUpdateGameTime(1.0)
    string kind = "chest"
    if (akSpot as Actor) != None
        kind = "boss"
    endif
    string place = "none"
    if akPlace != None
        place = akPlace.GetName()
    endif
    Debug.Trace("RotM_Capture: capture start sid=" + asSid + " id=" + aiId + " kind=" + kind + " spot=" + akSpot.GetFormID() + " place=" + place + " days=" + days + " family=" + family + " team=" + team)
    SendLetter(q, asSid, aiId)
    RotM_Needs.SyncRoster(RotM_Follower.GetFollowers())
    return ""
EndFunction

; D237: out of the group and held near the spot. Undone by Free.
; D244: the follower's WaitingForPlayer is kept (key wfp) and set to HeldWait, so a follower
; framework that pulls far followers to the player (NFF warp) treats the captive as waiting.
Function Hold(Actor akActor, ObjectReference akSpot) global
    StorageUtil.SetFloatValue(None, K("wfp"), akActor.GetActorValue("WaitingForPlayer"))
    akActor.StopCombat()
    akActor.SetPlayerTeammate(false)
    EnsurePrisoner(akActor)
    akActor.MoveTo(akSpot)
    HoldFlags(akActor, "start")
EndFunction

; The captors are very aggressive and a captive has no faction that protects it (the ghost only
; takes the damage away). The vanilla dunPrisonerFaction is a friend of bandits, warlocks, vampires
; and the player. The key keeps whether the mod added it (1) or the follower was already in (0).
Function EnsurePrisoner(Actor akActor) global
    Faction prisoners = GetPrisonerFaction()
    if prisoners == None
        return
    endif
    bool member = akActor.IsInFaction(prisoners)
    if !StorageUtil.HasIntValue(None, K("prisoner"))
        StorageUtil.SetIntValue(None, K("prisoner"), (!member) as int)
    endif
    if !member
        akActor.AddToFaction(prisoners)
    endif
EndFunction

; Once per attacker: a captor (or the boss at the spot) already fighting the captive stops. A fight
; with the player goes on.
Function CalmAttackers(Actor akCaptive) global
    int i = StorageUtil.FormListCount(None, K("captors")) - 1
    while i >= 0
        CalmOne(StorageUtil.FormListGet(None, K("captors"), i) as Actor, akCaptive)
        i -= 1
    endWhile
    CalmOne(StorageUtil.GetFormValue(None, K("spot")) as Actor, akCaptive)
EndFunction

Function CalmOne(Actor akAttacker, Actor akCaptive) global
    if akAttacker == None || akAttacker.IsDead() || akAttacker.GetCombatTarget() != akCaptive
        return
    endif
    if StorageUtil.FormListFind(None, K("calmed"), akAttacker) >= 0
        return
    endif
    StorageUtil.FormListAdd(None, K("calmed"), akAttacker, false)
    akAttacker.StopCombat()
    Debug.Trace("RotM_Capture: capture calm a=" + akAttacker.GetFormID())
EndFunction

; D244: the WaitingForPlayer value while held. Not 1: the vanilla follower alias and NFF read 1
; on unload as "waiting" and dismiss after about three days, fewer than the rescue's days. Any
; value other than 0 stops NFF's warp to the player (CheckIsWaiting).
float Function HeldWait() global
    return 2.0
EndFunction

; D243: the ghost set right after the move did not hold (fase15: IsGhost false with the captive
; held). D244: the follower framework that holds the captive's slot (NFF) sets ghost when the 3D
; loads and clears it two seconds later, so one set on load always loses. The flags are set here
; at the start, on load, and by the captive alias's watch while the 3D stays loaded (at=again,
; only when the ghost was gone); the log line reads the flag and the wait value back.
Function HoldFlags(Actor akActor, string asAt) global
    if akActor.GetActorValue("WaitingForPlayer") != HeldWait()
        akActor.SetActorValue("WaitingForPlayer", HeldWait())
    endif
    akActor.SetGhost(true)
    akActor.SetRestrained(true)
    akActor.BlockActivation(true)
    EnsurePrisoner(akActor)
    akActor.EvaluatePackage()
    string pose = Pose(akActor)
    string ghost = "no"
    if akActor.IsGhost()
        ghost = "yes"
    endif
    string prisoner = "no"
    if akActor.IsInFaction(GetPrisonerFaction())
        prisoner = "yes"
    endif
    CalmAttackers(akActor)
    Debug.Trace("RotM_Capture: capture hold sid=" + StorageUtil.GetStringValue(None, K("sid")) + " at=" + asAt + " ghost=" + ghost + " wait=" + akActor.GetActorValue("WaitingForPlayer") + " pose=" + pose + " prisoner=" + prisoner)
EndFunction

; D256: kneeling and tied. The vanilla idle records only pass when the actor is entering a
; furniture, so the graph event goes straight to the actor. There is no way to read the pose back,
; so the watch sends it again while the captive is loaded.
string Function Pose(Actor akActor) global
    if !akActor.Is3DLoaded()
        return "no_3d"
    endif
    Debug.SendAnimationEvent(akActor, "IdleBoundKneesEnterInstant")
    return "sent"
EndFunction

; The captive alias: the captive's 3D loaded. Only while it is still held (never after Free).
Function HandleCaptiveLoad(Actor akActor) global
    if akActor == None || akActor.IsDead() || !IsCaptive(akActor)
        return
    endif
    HoldFlags(akActor, "load")
    EnsureCaptors(akActor)
EndFunction

; The captive alias's watch (D244): the ghost was cleared (or the wait value changed, by a
; follower framework's command) while the captive is still held and loaded. False when the watch
; should stop.
bool Function WatchCaptive(Actor akActor) global
    if akActor == None || akActor.IsDead() || !akActor.Is3DLoaded() || !IsCaptive(akActor)
        return false
    endif
    if !akActor.IsGhost() || akActor.GetActorValue("WaitingForPlayer") != HeldWait()
        HoldFlags(akActor, "again")
    else
        Pose(akActor)
    endif
    EnsureCaptors(akActor)
    CalmAttackers(akActor)
    return true
EndFunction

; ---- the captors (D257) ----

LeveledActor Function CaptorList(int aiFamily, int aiSlot) global
    int id = 0x00033973                 ; LCharVampire
    if aiFamily == 1
        id = 0x00039CFC                 ; LCharBanditMelee1H
        if aiSlot == 1
            id = 0x0001E770             ; LCharBanditMissile
        endif
    elseif aiFamily == 2
        id = 0x0001E7D1                 ; LCharWarlockFire
        if aiSlot == 1
            id = 0x0001E7D2             ; LCharWarlockIce
        endif
    endif
    return Game.GetFormFromFile(id, "Skyrim.esm") as LeveledActor
EndFunction

Faction Function CaptorFaction(int aiFamily) global
    int id = 0x00027242                 ; VampireFaction
    if aiFamily == 1
        id = 0x0001BCC0                 ; BanditFaction
    elseif aiFamily == 2
        id = 0x00026724                 ; WarlockFaction
    endif
    return Game.GetFormFromFile(id, "Skyrim.esm") as Faction
EndFunction

; The list's entry with the highest level not above the follower's; else its lowest.
Form Function PickByLevel(LeveledActor akList, int aiLevel) global
    Form best = None
    Form low = None
    int bestLevel = -1
    int lowLevel = 100000
    int i = akList.GetNumForms() - 1
    while i >= 0
        int level = akList.GetNthLevel(i)
        if level <= aiLevel && level > bestLevel
            best = akList.GetNthForm(i)
            bestLevel = level
        endif
        if level < lowLevel
            low = akList.GetNthForm(i)
            lowLevel = level
        endif
        i -= 1
    endWhile
    if best != None
        return best
    endif
    return low
EndFunction

; Once per capture, when the captive is first loaded.
Function EnsureCaptors(Actor akCaptive) global
    if !IsOn() || StorageUtil.GetIntValue(None, K("spawned"), 0) == 1 || !akCaptive.Is3DLoaded()
        return
    endif
    StorageUtil.SetIntValue(None, K("spawned"), 1)
    int family = StorageUtil.GetIntValue(None, K("family"), -1)
    if family < 0
        ; a capture made before D257 kept no family: read it from the quest's place
        Quest q = GetQuest()
        LocationAlias place = None
        if q != None
            place = q.GetAlias(2) as LocationAlias
        endif
        family = 0
        if place != None
            family = FamilyOf(place.GetLocation())
        endif
    endif
    if family <= 0
        return
    endif
    Actor a = SpawnCaptor(akCaptive, family, 0, 130.0)
    Actor b = SpawnCaptor(akCaptive, family, 1, -130.0)
    int idA = 0
    if a != None
        idA = a.GetFormID()
    endif
    int idB = 0
    if b != None
        idB = b.GetFormID()
    endif
    Debug.Trace("RotM_Capture: capture captors sid=" + StorageUtil.GetStringValue(None, K("sid")) + " family=" + family + " level=" + akCaptive.GetLevel() + " a=" + idA + " b=" + idB)
EndFunction

Actor Function SpawnCaptor(Actor akCaptive, int aiFamily, int aiSlot, float afOffset) global
    LeveledActor list = CaptorList(aiFamily, aiSlot)
    if list == None
        return None
    endif
    Form pick = PickByLevel(list, akCaptive.GetLevel())
    if pick == None
        return None
    endif
    Actor c = akCaptive.PlaceAtMe(pick, 1, true, true) as Actor
    if c == None
        return None
    endif
    StorageUtil.FormListAdd(None, K("captors"), c, false)
    c.MoveTo(akCaptive, afOffset, 0.0, 0.0, false)
    ; The boss's factions, so they do not fight it.
    Actor boss = StorageUtil.GetFormValue(None, K("spot")) as Actor
    if boss != None
        Faction[] theirs = boss.GetFactions(0, 127)
        int i = 0
        while i < theirs.Length
            c.AddToFaction(theirs[i])
            i += 1
        endWhile
    endif
    c.AddToFaction(CaptorFaction(aiFamily))
    c.Enable()
    return c
EndFunction

; The capture is over: its captors wait to be removed until the player is away.
Function RemoveCaptors() global
    int i = StorageUtil.FormListCount(None, K("captors")) - 1
    while i >= 0
        StorageUtil.FormListAdd(None, K("oldcaptors"), StorageUtil.FormListGet(None, K("captors"), i), false)
        i -= 1
    endWhile
    StorageUtil.FormListClear(None, K("captors"))
    SweepCaptors()
EndFunction

; On the end of a capture, on sleep and on load: the captors of an ended capture that are not
; loaded are deleted; the others wait for a later sweep.
Function SweepCaptors() global
    int i = StorageUtil.FormListCount(None, K("oldcaptors")) - 1
    if i < 0
        return
    endif
    int gone = 0
    int left = 0
    while i >= 0
        ObjectReference r = StorageUtil.FormListGet(None, K("oldcaptors"), i) as ObjectReference
        if r != None && r.Is3DLoaded()
            left += 1
        else
            if r != None
                r.Disable()
                r.Delete()
                gone += 1
            endif
            StorageUtil.FormListRemoveAt(None, K("oldcaptors"), i)
        endif
        i -= 1
    endWhile
    Debug.Trace("RotM_Capture: capture captors gone n=" + gone + " left=" + left)
EndFunction

; Arms the captive alias's watch when the captive's 3D is loaded. OnLoad did not come after a save
; with the captive near was loaded, so Check (on load, sleep and every hour) arms it too.
Function ArmWatch(Quest akQuest, Actor akActor) global
    if akQuest == None || akActor == None || akActor.IsDead() || !akActor.Is3DLoaded()
        return
    endif
    RotM_RescueCaptiveAlias ca = akQuest.GetAlias(0) as RotM_RescueCaptiveAlias
    if ca != None && ca.GetActorReference() == akActor
        ca.ArmWatch()
    endif
EndFunction

; abBack: the follower comes back to the group (teammate as it was, next to the player).
; afWait: the WaitingForPlayer kept by Hold (D244), read before the keys are cleared; 0 when a
; capture made before the key existed has none. aiPrisoner: the "prisoner" key, read before the
; keys are cleared; the faction is taken back only when the mod added it.
Function Free(Actor akActor, bool abBack, int aiTeam, float afWait, int aiPrisoner) global
    if akActor == None
        return
    endif
    akActor.SetActorValue("WaitingForPlayer", afWait)
    akActor.BlockActivation(false)
    akActor.SetRestrained(false)
    akActor.SetGhost(false)
    if akActor.Is3DLoaded()
        Debug.SendAnimationEvent(akActor, "IdleForceDefaultState")
    endif
    LeavePrisoners(akActor, aiPrisoner)
    if abBack
        if aiTeam == 1
            akActor.SetPlayerTeammate(true)
        endif
    endif
    akActor.EvaluatePackage()
EndFunction

Function LeavePrisoners(Actor akActor, int aiPrisoner) global
    Faction prisoners = GetPrisonerFaction()
    if aiPrisoner == 1 && prisoners != None
        akActor.RemoveFromFaction(prisoners)
    endif
EndFunction

; ---- the letter ----

; The quest makes two letters: alias 3 (no price) and alias 6 (with the ransom). One is sent.
ReferenceAlias Function LetterAlias(Quest akQuest) global
    if akQuest == None
        return None
    endif
    int aliasId = 3
    if StorageUtil.GetIntValue(None, K("priced"), 0) == 1
        aliasId = 6
    endif
    return akQuest.GetAlias(aliasId) as ReferenceAlias
EndFunction

; D241: the letter is made by the quest (alias 3, At the spot, initially disabled) and handed to
; the vanilla courier, the way BQ01 hands its bounty letter over. No voice.
Function SendLetter(Quest akQuest, string asSid, int aiId) global
    string via = "none"
    ReferenceAlias la = LetterAlias(akQuest)
    WICourierScript courier = GetCourier()
    if la != None && la.GetReference() != None && courier != None
        la.TryToEnable()
        courier.addRefToContainer(la.GetReference())
        via = "courier"
    endif
    Debug.Trace("RotM_Capture: capture letter sid=" + asSid + " id=" + aiId + " via=" + via + " priced=" + StorageUtil.GetIntValue(None, K("priced"), 0))
    if via == "none"
        DeliverLetter(akQuest, "no_courier")
    endif
EndFunction

; No courier, or none within GetLetterDays(): the letter goes into the player's inventory, taken out
; of the courier's bag when it is there.
Function DeliverLetter(Quest akQuest, string asWhy) global
    Debug.Trace("RotM_Capture: capture letter direct sid=" + StorageUtil.GetStringValue(None, K("sid")) + " reason=" + asWhy)
    ReferenceAlias la = LetterAlias(akQuest)
    if la != None && la.GetReference() != None
        ObjectReference letter = la.GetReference()
        Actor player = Game.GetPlayer()
        la.TryToEnable()
        WICourierScript courier = GetCourier()
        if courier != None
            courier.removeRefFromContainer(letter, true)
        endif
        if player.GetItemCount(letter) == 0
            player.AddItem(letter)
        endif
    endif
    HandleLetterDelivered()
EndFunction

; The letter reached the player (the letter alias, or DeliverLetter): only marked, with the time.
Function HandleLetterDelivered() global
    if !IsOn() || StorageUtil.GetIntValue(None, K("letter"), 0) == 1
        return
    endif
    StorageUtil.SetIntValue(None, K("letter"), 1)
    StorageUtil.SetFloatValue(None, K("got"), Utility.GetCurrentGameTime())
    Debug.Trace("RotM_Capture: capture letter given sid=" + StorageUtil.GetStringValue(None, K("sid")))
EndFunction

; The player read the letter.
Function HandleLetterRead() global
    if !IsOn() || IsOpen()
        return
    endif
    HandleLetterDelivered()
    OpenRescue(GetQuest(), "read")
EndFunction

; The rescue opens here: quest, markers, journal, deadline counted from now, and the collector.
Function OpenRescue(Quest akQuest, string asHow) global
    if !IsOn() || IsOpen() || akQuest == None || !akQuest.IsRunning()
        return
    endif
    int days = StorageUtil.GetIntValue(None, K("days"), RotM_Config.GetCaptureDays())
    float until = Utility.GetCurrentGameTime() + (days as float)
    StorageUtil.SetFloatValue(None, K("until"), until)
    akQuest.SetStage(10)
    akQuest.SetObjectiveDisplayed(Objective(), true)
    Debug.Trace("RotM_Capture: capture letter " + asHow + " sid=" + StorageUtil.GetStringValue(None, K("sid")) + " until=" + until)
    ShowEnvoy(akQuest)
EndFunction

; 20 while the ransom can be paid, else 10.
int Function Objective() global
    if IsOffered()
        return 20
    endif
    return 10
EndFunction

; A letter the courier still carries is taken back when the capture ends (D241).
Function RecallLetter(Quest akQuest) global
    if akQuest == None || StorageUtil.GetIntValue(None, K("letter"), 0) == 1
        return
    endif
    ReferenceAlias la = LetterAlias(akQuest)
    WICourierScript courier = GetCourier()
    if la != None && la.GetReference() != None && courier != None
        courier.removeRefFromContainer(la.GetReference())
    endif
EndFunction

; ---- the ransom collector ----

; The collector (alias 5), by the map marker (alias 4). None where the place has no marker, and for
; a capture made before the alias existed.
Actor Function GetEnvoy(Quest akQuest) global
    if akQuest == None
        return None
    endif
    ReferenceAlias ea = akQuest.GetAlias(5) as ReferenceAlias
    if ea == None
        return None
    endif
    return ea.GetActorReference()
EndFunction

; The ransom can still be paid.
bool Function IsOffered() global
    return StorageUtil.GetIntValue(None, K("priced"), 0) == 1 && StorageUtil.GetIntValue(None, K("void"), 0) == 0
EndFunction

Function ShowEnvoy(Quest akQuest) global
    Actor envoy = GetEnvoy(akQuest)
    if envoy == None || !IsOffered()
        return
    endif
    envoy.Enable()
    Actor boss = StorageUtil.GetFormValue(None, K("spot")) as Actor
    if boss != None && !boss.IsDead()
        StorageUtil.SetIntValue(None, K("bossalive"), 1)
    endif
    string place = "none"
    LocationAlias la = akQuest.GetAlias(2) as LocationAlias
    if la != None && la.GetLocation() != None
        place = la.GetLocation().GetName()
    endif
    Debug.Trace("RotM_Capture: capture envoy at=" + envoy.GetFormID() + " dist=" + Game.GetPlayer().GetDistance(envoy) + " place=" + place)
    akQuest.RegisterForSingleUpdate(5.0)
EndFunction

; The collector was hurt or killed, or the player went for the captors: from now on only force.
Function VoidOffer(string asWhy) global
    if !IsOn() || !IsOffered()
        return
    endif
    StorageUtil.SetIntValue(None, K("void"), 1)
    Quest q = GetQuest()
    if q != None && q.IsRunning() && IsOpen()
        q.SetStage(20)
        q.SetObjectiveDisplayed(20, false)
        q.SetObjectiveDisplayed(10, true)
    endif
    Debug.Trace("RotM_Capture: capture ransom price=" + StorageUtil.GetIntValue(None, K("price")) + " void why=" + asWhy)
EndFunction

; The rescue quest's real-time timer while the offer stands. Returns the seconds to the next look,
; 0 to stop looking.
float Function WatchOffer(Quest akQuest) global
    if !IsOn() || !IsOpen() || !IsOffered() || akQuest == None
        return 0.0
    endif
    LocationAlias la = akQuest.GetAlias(2) as LocationAlias
    if la == None || la.GetLocation() == None || !Game.GetPlayer().IsInLocation(la.GetLocation())
        return 15.0
    endif
    if IsFighting()
        VoidOffer("fight")
        return 0.0
    endif
    return 4.0
EndFunction

; The player went in with steel: a captor is dead or has the player as target; the boss at the spot
; has the player as target, or died after the offer opened; or, indoors and with PO3, someone of the
; captors' faction is among the player's combat targets. A sentry outdoors, on the way to the
; collector, does not count.
bool Function IsFighting() global
    Actor player = Game.GetPlayer()
    int i = StorageUtil.FormListCount(None, K("captors")) - 1
    while i >= 0
        if IsAgainst(StorageUtil.FormListGet(None, K("captors"), i) as Actor, player)
            return true
        endif
        i -= 1
    endWhile
    Actor boss = StorageUtil.GetFormValue(None, K("spot")) as Actor
    if boss != None
        if boss.GetCombatTarget() == player || (boss.IsDead() && StorageUtil.GetIntValue(None, K("bossalive"), 0) == 1)
            return true
        endif
    endif
    if !player.IsInCombat() || !player.IsInInterior() || !RotM_Exit.IsPo3Present()
        return false
    endif
    Faction theirs = CaptorFaction(StorageUtil.GetIntValue(None, K("family"), 0))
    Actor[] targets = PO3_SKSEFunctions.GetCombatTargets(player)
    i = 0
    while i < targets.Length
        if targets[i] != None && targets[i].IsInFaction(theirs)
            return true
        endif
        i += 1
    endWhile
    return false
EndFunction

bool Function IsAgainst(Actor akCaptor, Actor akPlayer) global
    return akCaptor != None && (akCaptor.IsDead() || akCaptor.GetCombatTarget() == akPlayer)
EndFunction

; The collector's "I have the gold" line.
Function PayRansom(Actor akSpeaker) global
    if !IsOn() || !IsOpen() || !IsOffered()
        return
    endif
    Quest q = GetQuest()
    Actor a = StorageUtil.GetFormValue(None, K("actor")) as Actor
    int price = StorageUtil.GetIntValue(None, K("price"))
    Actor player = Game.GetPlayer()
    Form gold = Game.GetFormFromFile(0x0000000F, "Skyrim.esm")
    if a == None || a.IsDead() || akSpeaker != GetEnvoy(q) || player.GetItemCount(gold) < price
        return
    endif
    string sid = StorageUtil.GetStringValue(None, K("sid"))
    int id = StorageUtil.GetIntValue(None, K("id"))
    int team = StorageUtil.GetIntValue(None, K("team"))
    float wait = StorageUtil.GetFloatValue(None, K("wfp"), 0.0)
    int prisoner = StorageUtil.GetIntValue(None, K("prisoner"), 0)
    int objective = Objective()
    player.RemoveItem(gold, price)
    int code = -1
    if RotM_AoT.IsPresent()
        code = RotM_AoT.SettleClaim(id, false)
    endif
    q.SetObjectiveCompleted(objective, true)
    q.SetStage(110)
    Debug.Trace("RotM_Capture: capture ransom price=" + price + " paid=" + price)
    Close(q)
    Game.FadeOutGame(true, true, 0.5, 1.0)
    Utility.Wait(1.5)
    a.MoveTo(player, 80.0, 80.0, 0.0)
    ; The kneeling pose is only undone on a loaded body.
    int tries = 0
    while !a.Is3DLoaded() && tries < 10
        Utility.Wait(0.2)
        tries += 1
    endWhile
    Free(a, true, team, wait, prisoner)
    Game.FadeOutGame(false, true, 0.5, 1.0)
    int delta = RotM_Approval.ScaleDelta(GetPaidApproval())
    int now = RotM_Approval.ModApprovalWithReason(a, delta, "ransomed")
    Debug.Trace("RotM_Capture: capture rescued sid=" + sid + " id=" + id + " code=" + code + " delta=" + delta + " approval=" + now)
    Debug.Notification(RotM_Follower.NameOf(a) + " is free and back at your side.")
    RotM_Needs.SyncRoster(RotM_Follower.GetFollowers())
    RotM_Recover.SayFrom(a, sid, "rescued", LineBase("rescued"), LineVariants("rescued"))
EndFunction

; The collector's "steel, not gold" line: the offer stands, the player may come back.
Function RansomRefused() global
    if IsOn()
        Debug.Trace("RotM_Capture: capture ransom price=" + StorageUtil.GetIntValue(None, K("price")) + " refused")
    endif
EndFunction

; ---- the ways out ----

; The captive alias: the player talked to (activated) the captive (D239).
Function HandleRescue(Actor akActor, ObjectReference akActionRef) global
    if akActionRef != Game.GetPlayer() as ObjectReference || !IsCaptive(akActor)
        return
    endif
    string sid = StorageUtil.GetStringValue(None, K("sid"))
    int id = StorageUtil.GetIntValue(None, K("id"))
    int team = StorageUtil.GetIntValue(None, K("team"))
    float wait = StorageUtil.GetFloatValue(None, K("wfp"), 0.0)
    int prisoner = StorageUtil.GetIntValue(None, K("prisoner"), 0)
    int code = -1
    if RotM_AoT.IsPresent()
        code = RotM_AoT.SettleClaim(id, false)
    endif
    Quest q = GetQuest()
    if q != None && q.IsRunning() && IsOpen()
        q.SetObjectiveCompleted(Objective(), true)
        q.SetStage(100)
    endif
    Close(q)
    Free(akActor, true, team, wait, prisoner)
    int delta = RotM_Approval.ScaleDelta(GetRescueApproval())
    int now = RotM_Approval.ModApprovalWithReason(akActor, delta, "rescued")
    Debug.Trace("RotM_Capture: capture rescued sid=" + sid + " id=" + id + " code=" + code + " delta=" + delta + " approval=" + now)
    Debug.Notification(RotM_Follower.NameOf(akActor) + " is free and back at your side.")
    RotM_Needs.SyncRoster(RotM_Follower.GetFollowers())
    RotM_Recover.SayFrom(akActor, sid, "rescued", LineBase("rescued"), LineVariants("rescued"))
EndFunction

; D238, D242: nobody came in time. The claim fails, the quest fails, and the follower gets free
; alone and leaves the group where it was held; approval drops and its own letter says so. It can be
; hired again as before.
Function Expire() global
    Actor a = StorageUtil.GetFormValue(None, K("actor")) as Actor
    string sid = StorageUtil.GetStringValue(None, K("sid"))
    int id = StorageUtil.GetIntValue(None, K("id"))
    float wait = StorageUtil.GetFloatValue(None, K("wfp"), 0.0)
    int prisoner = StorageUtil.GetIntValue(None, K("prisoner"), 0)
    int code = -1
    if RotM_AoT.IsPresent()
        code = RotM_AoT.SettleClaim(id, false)
    endif
    Quest q = GetQuest()
    if q != None && q.IsRunning() && IsOpen()
        q.SetObjectiveFailed(Objective(), true)
        q.SetStage(200)
    endif
    Close(q)
    Free(a, false, 0, wait, prisoner)
    int delta = RotM_Approval.ScaleDelta(GetExpireApproval())
    int now = RotM_Approval.ModApprovalWithReason(a, delta, "not_rescued")
    Debug.Trace("RotM_Capture: capture expired sid=" + sid + " id=" + id + " code=" + code + " delta=" + delta + " approval=" + now)
    SendFarewell(a, sid)
    ; The capture keys are gone, so the bond's end does not come back here (ReleaseFor -> EndFor).
    RotM_Exit.EndBond(a, "leave")
EndFunction

; Ends the capture without a rescue. aot_removed and orphan bring the follower back to the group
; next to the player; dead, left, dismissed and excluded only undo the hold.
Function End(string asReason) global
    Actor a = StorageUtil.GetFormValue(None, K("actor")) as Actor
    string sid = StorageUtil.GetStringValue(None, K("sid"))
    int id = StorageUtil.GetIntValue(None, K("id"))
    int team = StorageUtil.GetIntValue(None, K("team"))
    float wait = StorageUtil.GetFloatValue(None, K("wfp"), 0.0)
    int prisoner = StorageUtil.GetIntValue(None, K("prisoner"), 0)
    int code = -1
    if asReason != "aot_removed" && RotM_AoT.IsPresent()
        code = RotM_AoT.SettleClaim(id, false)
    endif
    Quest q = GetQuest()
    if q != None && q.IsRunning() && IsOpen()
        q.SetObjectiveFailed(Objective(), true)
        q.SetStage(210)
    endif
    Close(q)
    bool back = asReason == "aot_removed" || asReason == "orphan"
    if a != None && a.IsDead()
        LeavePrisoners(a, prisoner)
    elseif a != None
        Free(a, back, team, wait, prisoner)
        if back
            a.MoveTo(Game.GetPlayer())
            Debug.Notification(RotM_Follower.NameOf(a) + " is back at your side.")
        endif
    endif
    Debug.Trace("RotM_Capture: capture end sid=" + sid + " id=" + id + " reason=" + asReason + " code=" + code + " back=" + (back as int))
    RotM_Needs.SyncRoster(RotM_Follower.GetFollowers())
EndFunction

Function Close(Quest akQuest) global
    RecallLetter(akQuest)
    ; The collector leaves like the captors: deleted once the player is away.
    Actor envoy = GetEnvoy(akQuest)
    if envoy != None
        StorageUtil.FormListAdd(None, K("captors"), envoy, false)
    endif
    RemoveCaptors()
    Clear()
    if akQuest != None
        akQuest.Stop()
    endif
EndFunction

Function Clear() global
    StorageUtil.UnsetIntValue(None, K("on"))
    StorageUtil.UnsetStringValue(None, K("sid"))
    StorageUtil.UnsetIntValue(None, K("id"))
    StorageUtil.UnsetFormValue(None, K("actor"))
    StorageUtil.UnsetFormValue(None, K("spot"))
    StorageUtil.UnsetIntValue(None, K("team"))
    StorageUtil.UnsetFloatValue(None, K("until"))
    StorageUtil.UnsetIntValue(None, K("letter"))
    StorageUtil.UnsetIntValue(None, K("sig"))
    StorageUtil.UnsetFloatValue(None, K("wfp"))
    StorageUtil.UnsetFloatValue(None, K("sent"))
    StorageUtil.UnsetIntValue(None, K("days"))
    StorageUtil.UnsetIntValue(None, K("family"))
    StorageUtil.UnsetIntValue(None, K("spawned"))
    StorageUtil.UnsetFloatValue(None, K("got"))
    StorageUtil.UnsetIntValue(None, K("prisoner"))
    StorageUtil.UnsetIntValue(None, K("price"))
    StorageUtil.UnsetIntValue(None, K("priced"))
    StorageUtil.UnsetIntValue(None, K("void"))
    StorageUtil.UnsetIntValue(None, K("bossalive"))
    StorageUtil.FormListClear(None, K("calmed"))
EndFunction

; The follower left the bond or died (RotM_Contract.ReleaseFor).
Function EndFor(Actor akActor, string asReason) global
    if IsCaptive(akActor)
        End(asReason)
    endif
EndFunction

; Every game hour (the quest's timer), on sleep and on load (RotM_Contract.Sweep).
Function Check(string asWhen) global
    SweepCaptors()
    Quest q = GetQuest()
    if !IsOn()
        if q != None && q.IsRunning()
            RemoveCaptors()
            ; The keys were lost: undo the hold of whoever the quest still holds.
            Actor held = (q.GetAlias(0) as ReferenceAlias).GetActorReference()
            q.Stop()
            if held != None && !held.IsDead()
                Free(held, true, 1, 0.0, 1)
            endif
            Debug.Trace("RotM_Capture: capture end sid= id=0 reason=orphan code=-1 back=1")
        endif
        return
    endif
    if q == None || !q.IsRunning()
        End("orphan")
        return
    endif
    Actor a = StorageUtil.GetFormValue(None, K("actor")) as Actor
    string reason = ""
    if a == None || a.IsDead()
        reason = "dead"
    elseif RotM_Derive.HasNoPersonality(a)
        reason = "excluded"
    elseif StorageUtil.GetIntValue(None, K("sig"), 0) == 1 && !RotM_Follower.IsFollowerSignal(a)
        reason = "dismissed"
    elseif !RotM_AoT.IsPresent()
        reason = "aot_removed"
    endif
    if reason != ""
        End(reason)
        return
    endif
    if IsOpen()
        if Utility.GetCurrentGameTime() >= StorageUtil.GetFloatValue(None, K("until"), 0.0)
            Expire()
            return
        endif
    elseif StorageUtil.GetIntValue(None, K("letter"), 0) == 1
        if Utility.GetCurrentGameTime() - StorageUtil.GetFloatValue(None, K("got"), 0.0) >= GetUnreadDays()
            OpenRescue(q, "unread_open")
        endif
    elseif Utility.GetCurrentGameTime() - StorageUtil.GetFloatValue(None, K("sent"), 0.0) >= GetLetterDays()
        DeliverLetter(q, "late")
    endif
    if IsOpen() && IsOffered()
        q.RegisterForSingleUpdate(5.0)
    endif
    ArmWatch(q, a)
    q.RegisterForSingleUpdateGameTime(1.0)
EndFunction

; ---- the farewell letter (keys RotM_aot:far:) ----

string Function F(string asName) global
    return "RotM_aot:far:" + asName
EndFunction

Quest Function GetFarewellQuest() global
    string plugin = RotM_Exit.GetPluginFile()
    if !RotM_Derive.IsPluginPresent(plugin)
        return None
    endif
    return Game.GetFormFromFile(GetFarewellQuestLocalId(), plugin) as Quest
EndFunction

; The deadline passed: a letter from the follower itself, by courier. Its quest is apart, so the
; rescue quest can stop (and another capture happen); it stays up until the letter is read, so the
; name in it holds.
Function SendFarewell(Actor akActor, string asSid) global
    if akActor == None
        return
    endif
    if ProtectedReason(akActor) != ""
        Debug.Trace("RotM_Capture: capture farewell none sid=" + asSid + " reason=protected")
        return
    endif
    Quest q = GetFarewellQuest()
    string plugin = RotM_Exit.GetPluginFile()
    Keyword ev = None
    if q != None
        ev = Game.GetFormFromFile(GetFarewellEventLocalId(), plugin) as Keyword
    endif
    if ev == None
        Debug.Trace("RotM_Capture: capture farewell none sid=" + asSid + " reason=no_quest")
        return
    endif
    ; An older farewell never read gives way.
    if q.IsRunning()
        q.Stop()
    endif
    int tries = 0
    while (q.IsRunning() || q.IsStopping()) && tries < 20
        Utility.Wait(0.5)
        tries += 1
    endWhile
    if !ev.SendStoryEventAndWait(None, akActor) || !q.IsRunning()
        Debug.Trace("RotM_Capture: capture farewell none sid=" + asSid + " reason=no_quest")
        return
    endif
    StorageUtil.SetStringValue(None, F("sid"), asSid)
    StorageUtil.UnsetIntValue(None, F("given"))
    ReferenceAlias la = q.GetAlias(1) as ReferenceAlias
    WICourierScript courier = GetCourier()
    if la == None || la.GetReference() == None || courier == None
        Debug.Trace("RotM_Capture: capture farewell none sid=" + asSid + " reason=no_courier")
        q.Stop()
        return
    endif
    la.TryToEnable()
    courier.addRefToContainer(la.GetReference())
    Debug.Trace("RotM_Capture: capture farewell sent sid=" + asSid)
    q.RegisterForSingleUpdateGameTime(GetLetterDays() * 24.0)
EndFunction

; No courier delivery within GetLetterDays(): straight into the inventory.
Function FarewellLate(Quest akQuest) global
    if akQuest == None || !akQuest.IsRunning() || StorageUtil.GetIntValue(None, F("given"), 0) == 1
        return
    endif
    ReferenceAlias la = akQuest.GetAlias(1) as ReferenceAlias
    if la == None || la.GetReference() == None
        return
    endif
    ObjectReference letter = la.GetReference()
    Actor player = Game.GetPlayer()
    la.TryToEnable()
    WICourierScript courier = GetCourier()
    if courier != None
        courier.removeRefFromContainer(letter, true)
    endif
    if player.GetItemCount(letter) == 0
        player.AddItem(letter)
    endif
    FarewellGiven()
EndFunction

Function FarewellGiven() global
    if StorageUtil.GetIntValue(None, F("given"), 0) == 1
        return
    endif
    StorageUtil.SetIntValue(None, F("given"), 1)
    Debug.Trace("RotM_Capture: capture farewell given sid=" + StorageUtil.GetStringValue(None, F("sid")))
EndFunction

Function FarewellRead(Quest akQuest) global
    Debug.Trace("RotM_Capture: capture farewell read sid=" + StorageUtil.GetStringValue(None, F("sid")))
    ; Wait() does not run while the book is open, so the quest stops after it is closed.
    Utility.Wait(1.0)
    if akQuest != None && akQuest.IsRunning()
        akQuest.Stop()
    endif
EndFunction

; ---- the lines (D232 shape; text for E5) ----
; One DIAL per line under RotM_TalkBranch; the generator (rotm_capture.py) checks this table
; against its data.

int Function LineBase(string asKind) global
    if asKind == "rescued"
        return 0x837
    endif
    return 0
EndFunction

string Function LineVariants(string asKind) global
    if asKind == "rescued"
        return "-,proud,loyal,cowardly,reckless,detached"
    endif
    return "-"
EndFunction
