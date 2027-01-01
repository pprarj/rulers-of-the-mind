Scriptname RotM_Study Hidden
; Rulers of the Mind - Phase 9 E1: the Estudioso studies spell tomes in idle time (D-33, D-34, A-23).
;
; One study per follower at a time. State lives in StorageUtil, ObjKey None (D044), keyed by the
; stable identity: "RotM_study_<field>_<sid>" plus the roster list "RotM_study_roster".
;
; Three modes, decided when a study OPENS (never once for the whole run - D-33):
;   vanilla - no Intelligence Matters (IM) spell-learning module installed: the follower learns the
;             spell at the first idle step (Book.GetSpell + AddSpell), no clock.
;   im_off  - the IM is there but IM_Core.bModuleSpellLearning is false (the API_* do NOT check it,
;             IM_SpellLearning.psc l. 1033-1130): same path as vanilla.
;   im      - the module is on: the clock is the IM's (API_GetStudyHours at the start,
;             API_AddStudyHours per step); the IM never calls AddSpell, so the handler of the
;             IM_NpcSpellStudied mod event (OnImStudied, RotM_MealBoot) teaches the spell (D-111 of the IM).
;
; Cadence (D086): NO short loop. One single game-time update of the host quest (1 game hour),
; re-armed only while some follower has the Estudioso pole or a study is open, plus the sleep events
; of the same quest (the hours slept are credited at once). Each step credits the game hours since the
; previous step, capped, and only if the window is open.
;
; Window (D-34): player standing still (moved < GetStillRadius since the previous step, same cell), no
; combat (player or follower), follower loaded and near. Label: city (player in a city/town), sit
; (follower sitting), rest (anything else), sleep (the hours of a sleep). Otherwise the step pauses and
; writes `study pause`.
;
; Lines (prefix `RotM_Study: `):
;   study start follower=<sid> spell=<hex> mode=<vanilla|im_off|im> hours=<h> trip=<n>
;   study step follower=<sid> spell=<hex> window=<w> hours=<h> done=<d> total=<t> left=<l>
;   study pause follower=<sid> spell=<hex> reason=<combat|moving|far|unloaded>
;   study end follower=<sid> spell=<hex> reason=<learned|left|abandoned> hours_done=<h> tome=<removed|kept|none>

; ============================================================
; constants and keys
; ============================================================

string Function GetImPlugin() global
    return "IntelligenceMatters_SpellLearning.esp"
EndFunction

string Function GetImCorePlugin() global
    return "IntelligenceMatters_Core.esp"
EndFunction

string Function GetPole() global
    return "Estudioso"
EndFunction

string Function GetModEvent() global
    return "IM_NpcSpellStudied"
EndFunction

float Function GetTickHours() global
    return 1.0
EndFunction

; the most game hours one step credits (a long wait or a travel does not become study)
float Function GetStepCapHours() global
    return 4.0
EndFunction

float Function GetSleepCapHours() global
    return 12.0
EndFunction

float Function GetStillRadius() global
    return 250.0
EndFunction

float Function GetNearDistance() global
    return 1500.0
EndFunction

float Function GetSleepNearDistance() global
    return 3000.0
EndFunction

; game days to wait for the IM event after the clock reached zero before closing without it
float Function GetAwaitDays() global
    return 0.0833
EndFunction

string Function K(string asField, string asSid) global
    return "RotM_study_" + asField + "_" + asSid
EndFunction

string Function GetRosterKey() global
    return "RotM_study_roster"
EndFunction

string Function GetSleepKey() global
    return "RotM_study_sleepstart"
EndFunction

Function Log(string asLine) global
    if !RotM_Config.IsLogOn()
        return
    endif
    Debug.Trace("RotM_Study: study " + asLine)
EndFunction

; ============================================================
; IM access
; ============================================================

IM_SpellLearning Function GetIm() global
    if !Game.IsPluginInstalled(GetImPlugin())
        return None
    endif
    Quest q = Game.GetFormFromFile(0x000001, GetImPlugin()) as Quest
    if q == None
        return None
    endif
    return q as IM_SpellLearning
EndFunction

bool Function IsImModuleOn() global
    if !Game.IsPluginInstalled(GetImCorePlugin())
        return false
    endif
    Quest cq = Game.GetFormFromFile(0x000801, GetImCorePlugin()) as Quest
    if cq == None
        return false
    endif
    IM_Core c = cq as IM_Core
    if c == None
        return false
    endif
    return c.bModuleSpellLearning
EndFunction

; vanilla | im_off | im
string Function ResolveMode() global
    if GetIm() == None
        return "vanilla"
    endif
    if !IsImModuleOn()
        return "im_off"
    endif
    return "im"
EndFunction

Quest Function GetHost() global
    return RotM_Shop.GetHost()
EndFunction

; ============================================================
; state
; ============================================================

bool Function HasStudy(string asSid) global
    return asSid != "" && StorageUtil.StringListFind(None, GetRosterKey(), asSid) >= 0
EndFunction

Spell Function GetStudySpell(string asSid) global
    return StorageUtil.GetFormValue(None, K("spell", asSid), None) as Spell
EndFunction

Book Function GetStudyBook(string asSid) global
    return StorageUtil.GetFormValue(None, K("book", asSid), None) as Book
EndFunction

Actor Function GetStudyActor(string asSid) global
    return StorageUtil.GetFormValue(None, K("actor", asSid), None) as Actor
EndFunction

string Function GetStudyMode(string asSid) global
    return StorageUtil.GetStringValue(None, K("mode", asSid), "vanilla")
EndFunction

Function ClearStudy(string asSid) global
    StorageUtil.StringListRemove(None, GetRosterKey(), asSid, true)
    StorageUtil.UnsetFormValue(None, K("spell", asSid))
    StorageUtil.UnsetFormValue(None, K("book", asSid))
    StorageUtil.UnsetFormValue(None, K("actor", asSid))
    StorageUtil.UnsetStringValue(None, K("mode", asSid))
    StorageUtil.UnsetFloatValue(None, K("last", asSid))
    StorageUtil.UnsetFloatValue(None, K("await", asSid))
EndFunction

bool Function HasPole(Actor akActor) global
    if akActor == None
        return false
    endif
    return RotM_Shop.HasPole(RotM_Panel.GetPolesForActor(akActor), GetPole())
EndFunction

; first tome in the inventory whose spell the follower does not know
Book Function FindTome(Actor akActor) global
    int n = akActor.GetNumItems()
    int i = 0
    while i < n
        Book b = akActor.GetNthForm(i) as Book
        if b != None
            Spell sp = b.GetSpell()
            if sp != None && !akActor.HasSpell(sp)
                return b
            endif
        endif
        i += 1
    endWhile
    return None
EndFunction

; ============================================================
; open
; ============================================================

; Opens a study for the follower when it has the pole, a tome it can learn from, no study yet and the
; autonomy gate (D-24) lets it act. Returns true if one opened.
bool Function TryOpen(Actor akActor) global
    if akActor == None
        return false
    endif
    if !RotM_Config.IsStudyOn()
        Debug.Trace("RotM_Study: study skip reason=option_off")
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == "" || HasStudy(sid) || RotM_Rest.IsResting(akActor)
        return false
    endif
    if !HasPole(akActor)
        return false
    endif
    Book b = FindTome(akActor)
    if b == None
        return false
    endif
    if !RotM_Approval.ShouldActAutonomously(akActor)
        return false
    endif
    Spell sp = b.GetSpell()
    string mode = ResolveMode()
    float hours = 0.0
    if mode == "im"
        hours = GetIm().API_GetStudyHours(akActor, sp)
    endif
    StorageUtil.StringListAdd(None, GetRosterKey(), sid, false)
    StorageUtil.SetFormValue(None, K("spell", sid), sp)
    StorageUtil.SetFormValue(None, K("book", sid), b)
    StorageUtil.SetFormValue(None, K("actor", sid), akActor)
    StorageUtil.SetStringValue(None, K("mode", sid), mode)
    StorageUtil.SetFloatValue(None, K("last", sid), Utility.GetCurrentGameTime())
    Log("start follower=" + sid + " spell=" + RotM_Shop.Hex(sp) + " mode=" + mode + " hours=" + hours + " trip=" + RotM_Shop.GetTrip())
    ScheduleTick()
    return true
EndFunction

; ============================================================
; advance and end
; ============================================================

; Credits afHours of study on the follower's open study (the window label goes to the log). In the
; vanilla and im_off modes the spell is learned here at once. Returns the hours left (0 = ended or
; waiting for the IM event), -1 when there is no study.
float Function Advance(Actor akActor, float afHours, string asWindow) global
    if akActor == None
        return -1.0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if !HasStudy(sid)
        return -1.0
    endif
    ; No reading in bed: the window is spent with no credit.
    if RotM_Rest.IsResting(akActor)
        Log("pause follower=" + sid + " spell=" + RotM_Shop.Hex(GetStudySpell(sid)) + " reason=resting")
        return 0.0
    endif
    Spell sp = GetStudySpell(sid)
    if sp == None
        Abandon(akActor, "abandoned")
        return -1.0
    endif
    if akActor.HasSpell(sp)
        Abandon(akActor, "abandoned")
        return 0.0
    endif
    string mode = GetStudyMode(sid)
    if mode != "im"
        Finish(akActor, sp, "learned", 0)
        return 0.0
    endif
    if StorageUtil.GetFloatValue(None, K("await", sid), -1.0) >= 0.0
        return 0.0
    endif
    IM_SpellLearning im = GetIm()
    if im == None
        Abandon(akActor, "abandoned")
        return -1.0
    endif
    float hrs = afHours
    if hrs < 0.0
        hrs = 0.0
    endif
    float leftH = im.API_AddStudyHours(akActor, sp, hrs)
    if leftH < 0.0
        Abandon(akActor, "abandoned")
        return -1.0
    endif
    float total = im.API_GetStudyHoursTotal(akActor, sp)
    float done = im.API_GetStudyHoursDone(akActor, sp)
    if leftH <= 0.0
        ; the IM dropped its record and sent the event (handled by OnImStudied); wait for it
        StorageUtil.SetFloatValue(None, K("await", sid), Utility.GetCurrentGameTime())
    endif
    Log("step follower=" + sid + " spell=" + RotM_Shop.Hex(sp) + " window=" + asWindow + " hours=" + hrs + " done=" + done + " total=" + total + " left=" + leftH)
    return leftH
EndFunction

; Teaches the spell and closes the study. The tome leaves only here, at the END (A-23); the
; Ganancioso keeps it to resell. aiHoursDone is the IM total (0 outside the im mode).
Function Finish(Actor akActor, Spell akSpell, string asReason, int aiHoursDone) global
    string sid = RotM_Derive.GetStableIdentity(akActor)
    Book b = GetStudyBook(sid)
    string tome = "none"
    if asReason == "learned"
        akActor.AddSpell(akSpell, false)
        RotM_Taste.HandleSpellLearned(akActor)
        RotM_Talk.Request("study_done", akActor)
        if b != None
            if RotM_Exit.IsGreedy(akActor)
                tome = "kept"
            else
                akActor.RemoveItem(b, 1, true, None)
                tome = "removed"
            endif
        endif
    endif
    Log("end follower=" + sid + " spell=" + RotM_Shop.Hex(akSpell) + " reason=" + asReason + " hours_done=" + aiHoursDone + " tome=" + tome)
    ClearStudy(sid)
EndFunction

; Follower left the group, died, was dismissed, or the study cannot go on: drops the IM record (no
; concept raised, no event), writes the end line and keeps the tome in the follower's inventory.
Function Abandon(Actor akActor, string asReason) global
    if akActor == None
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if !HasStudy(sid)
        return
    endif
    Spell sp = GetStudySpell(sid)
    float done = 0.0
    if GetStudyMode(sid) == "im" && sp != None
        IM_SpellLearning im = GetIm()
        if im != None
            done = im.API_GetStudyHoursDone(akActor, sp)
            im.API_AbandonStudy(akActor, sp)
        endif
    endif
    Log("end follower=" + sid + " spell=" + RotM_Shop.Hex(sp) + " reason=" + asReason + " hours_done=" + (done as int) + " tome=none")
    ClearStudy(sid)
EndFunction

; Handler body of the IM_NpcSpellStudied mod event (RotM_MealBoot.OnImStudied).
Function HandleLearned(Form akActor, Form akSpell, int aiHours) global
    Actor a = akActor as Actor
    Spell sp = akSpell as Spell
    if a == None || sp == None
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(a)
    if !HasStudy(sid) || GetStudySpell(sid) != sp
        return
    endif
    Finish(a, sp, "learned", aiHours)
EndFunction

; ============================================================
; window and tick
; ============================================================

bool Function IsPlayerStill() global
    Actor p = Game.GetPlayer()
    float x = p.GetPositionX()
    float y = p.GetPositionY()
    float z = p.GetPositionZ()
    Cell c = p.GetParentCell()
    float ox = StorageUtil.GetFloatValue(None, "RotM_study_px", 0.0 - 999999.0)
    float oy = StorageUtil.GetFloatValue(None, "RotM_study_py", 0.0)
    float oz = StorageUtil.GetFloatValue(None, "RotM_study_pz", 0.0)
    Form oc = StorageUtil.GetFormValue(None, "RotM_study_pcell", None)
    StorageUtil.SetFloatValue(None, "RotM_study_px", x)
    StorageUtil.SetFloatValue(None, "RotM_study_py", y)
    StorageUtil.SetFloatValue(None, "RotM_study_pz", z)
    StorageUtil.SetFormValue(None, "RotM_study_pcell", c)
    if ox < 0.0 - 900000.0 || oc != (c as Form)
        return false
    endif
    float dx = x - ox
    float dy = y - oy
    float dz = z - oz
    float d = Math.sqrt(dx * dx + dy * dy + dz * dz)
    return d < GetStillRadius()
EndFunction

; "" when the window is shut (the reason goes in asReasonOut[0]), otherwise city | sit | rest
string Function GetWindow(Actor akActor, bool abStill, string[] asReasonOut) global
    Actor p = Game.GetPlayer()
    if p.IsInCombat() || akActor.IsInCombat()
        asReasonOut[0] = "combat"
        return ""
    endif
    if !abStill
        asReasonOut[0] = "moving"
        return ""
    endif
    if !akActor.Is3DLoaded()
        asReasonOut[0] = "unloaded"
        return ""
    endif
    if akActor.GetDistance(p) > GetNearDistance()
        asReasonOut[0] = "far"
        return ""
    endif
    if RotM_Shop.IsCityOrTown(p.GetCurrentLocation())
        return "city"
    endif
    if akActor.GetSitState() == 3
        return "sit"
    endif
    return "rest"
EndFunction

bool Function WantsTick() global
    if StorageUtil.StringListCount(None, GetRosterKey()) > 0
        return true
    endif
    Actor[] fs = RotM_Follower.GetFollowers()
    int i = 0
    while i < fs.Length
        if HasPole(fs[i])
            return true
        endif
        i += 1
    endWhile
    return false
EndFunction

Function ScheduleTick() global
    Quest q = GetHost()
    if q != None
        q.RegisterForSingleUpdateGameTime(GetTickHours())
    endif
EndFunction

; One step, called by RotM_MealBoot.OnUpdateGameTime. Closes studies of who left, opens the new ones,
; credits the open ones if the window is open, and re-arms itself only while there is work.
Function Tick() global
    Actor[] fs = RotM_Follower.GetFollowers()
    ; 1. the ones that are no longer followers
    int r = StorageUtil.StringListCount(None, GetRosterKey()) - 1
    while r >= 0
        string rsid = StorageUtil.StringListGet(None, GetRosterKey(), r)
        Actor ra = GetStudyActor(rsid)
        ; D209: IsFollowerSignal, so the study of an excluded follower waits instead of ending.
        if ra == None || !RotM_Follower.IsFollowerSignal(ra) || ra.IsDead()
            if ra != None
                Abandon(ra, "left")
            else
                Log("end follower=" + rsid + " reason=left hours_done=0 tome=none")
                ClearStudy(rsid)
            endif
        endif
        r -= 1
    endWhile
    ; 2. open
    int i = 0
    while i < fs.Length
        TryOpen(fs[i])
        i += 1
    endWhile
    ; 3. credit
    bool still = IsPlayerStill()
    float now = Utility.GetCurrentGameTime()
    int n = StorageUtil.StringListCount(None, GetRosterKey()) - 1
    string[] reason = new string[1]
    while n >= 0
        string sid = StorageUtil.StringListGet(None, GetRosterKey(), n)
        Actor a = GetStudyActor(sid)
        if a != None
            float last = StorageUtil.GetFloatValue(None, K("last", sid), now)
            StorageUtil.SetFloatValue(None, K("last", sid), now)
            float aw = StorageUtil.GetFloatValue(None, K("await", sid), -1.0)
            if aw >= 0.0 && now - aw > GetAwaitDays()
                ; the IM event never came: close here (the IM already dropped its record)
                Spell asp = GetStudySpell(sid)
                if asp != None
                    Finish(a, asp, "learned", 0)
                endif
            else
                float hrs = (now - last) * 24.0
                if hrs > GetStepCapHours()
                    hrs = GetStepCapHours()
                endif
                reason[0] = ""
                string w = GetWindow(a, still, reason)
                if w == ""
                    Log("pause follower=" + sid + " spell=" + RotM_Shop.Hex(GetStudySpell(sid)) + " reason=" + reason[0])
                else
                    Advance(a, hrs, w)
                endif
            endif
        endif
        n -= 1
    endWhile
    if WantsTick()
        ScheduleTick()
    endif
EndFunction

; ============================================================
; sleep
; ============================================================

Function SleepStart(float afStart) global
    StorageUtil.SetFloatValue(None, GetSleepKey(), afStart)
    Actor[] fs = RotM_Follower.GetFollowers()
    int i = 0
    while i < fs.Length
        TryOpen(fs[i])
        i += 1
    endWhile
EndFunction

; The hours slept (game time) go to every open study whose follower is near, out of combat.
Function SleepStop() global
    float start = StorageUtil.GetFloatValue(None, GetSleepKey(), -1.0)
    StorageUtil.SetFloatValue(None, GetSleepKey(), -1.0)
    if start < 0.0
        return
    endif
    float now = Utility.GetCurrentGameTime()
    float hrs = (now - start) * 24.0
    if hrs <= 0.0
        return
    endif
    if hrs > GetSleepCapHours()
        hrs = GetSleepCapHours()
    endif
    Actor p = Game.GetPlayer()
    int n = StorageUtil.StringListCount(None, GetRosterKey()) - 1
    while n >= 0
        string sid = StorageUtil.StringListGet(None, GetRosterKey(), n)
        Actor a = GetStudyActor(sid)
        if a != None && a.Is3DLoaded() && !a.IsInCombat() && a.GetDistance(p) <= GetSleepNearDistance()
            StorageUtil.SetFloatValue(None, K("last", sid), now)
            Advance(a, hrs, "sleep")
        endif
        n -= 1
    endWhile
    if WantsTick()
        ScheduleTick()
    endif
EndFunction

; ============================================================
; arm (every load and OnInit, from RotM_Needs.Rearm)
; ============================================================

Function Arm(Quest akHost, string asEvent) global
    if akHost == None
        return
    endif
    akHost.RegisterForModEvent(GetModEvent(), "OnImStudied")
    akHost.RegisterForSleep()
    if WantsTick()
        ScheduleTick()
    endif
    Debug.Trace("RotM_Study: arm event=" + asEvent + " mode=" + ResolveMode() + " open=" + StorageUtil.StringListCount(None, GetRosterKey()))
EndFunction

; ============================================================
; panel section
; ============================================================

string Function BuildStudySectionJson(Actor akActor) global
    string empty = "{\"active\":false}"
    if akActor == None
        return empty
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if !HasStudy(sid)
        return empty
    endif
    Spell sp = GetStudySpell(sid)
    if sp == None
        return empty
    endif
    string mode = GetStudyMode(sid)
    float total = 0.0
    float done = 0.0
    if mode == "im"
        IM_SpellLearning im = GetIm()
        if im != None
            total = im.API_GetStudyHoursTotal(akActor, sp)
            done = im.API_GetStudyHoursDone(akActor, sp)
            if total <= 0.0
                total = im.API_GetStudyHours(akActor, sp)
            endif
        endif
    endif
    float leftH = total - done
    if leftH < 0.0
        leftH = 0.0
    endif
    return "{\"active\":true,\"spell\":\"" + RotM_Panel.EscapeJson(sp.GetName()) + "\",\"mode\":\"" + mode + "\",\"done\":" + (done as int) + ",\"total\":" + (total as int) + ",\"left\":" + (leftH as int) + "}"
EndFunction
