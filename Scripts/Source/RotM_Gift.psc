Scriptname RotM_Gift Hidden
; Rulers of the Mind - the follower's gift to the player (Phase 12c E2, D155-D157).
;
; A follower who holds the player in high regard (effective approval at or above the MCM threshold,
; default +50) sometimes gives a gift: at rest_start or city_enter, 25% per check, at most one gift
; per check, 7 game days per follower and 2 days between gifts of any follower. Only two poles
; give in 1.0: Desapegado (the vanilla adoption gift list) and Estudioso (a book or a scroll, in
; turns). A follower with both alternates. The gift is never something the player gave: it is made
; new from a leveled list, resolved in a hidden container, and PAID from the follower's EARNED gold
; (D-25); no earned gold, no gift. Model: FGReceiveGift of the vanilla adoption script.
;
; D010: the numbers and the leveled lists below mirror Dev/Python/RotM_Gift.json (canonical,
; development data in the private root; nothing reads it at runtime);
; Dev/Python/rotm_gift_verify.py proves the two equal.
;
; Observable (Papyrus.0.log, Debug.Trace on purpose):
;   RotM_Gift: check why=<rest_start|city_enter> on=<b> followers=<n>
;   RotM_Gift: skip follower=<sid> reason=<group_wait|no_pole|gate|approval|wait|roll|no_earned|no_item|no_form>
;   RotM_Gift: give follower=<sid> pole=<p> kind=<item|book|scroll|gold> source=earned cost=<n> ok=<0|1>

; ---- data (mirror of Dev/Python/RotM_Gift.json v1) ----

int Function GetDataVersion() global
    return 1
EndFunction

; Chance per check, in percent.
int Function GetChancePct() global
    return 25
EndFunction

float Function GetFollowerWaitDays() global
    return 7.0
EndFunction

float Function GetGroupWaitDays() global
    return 2.0
EndFunction

; Default MCM threshold of effective approval (the Devoted band).
int Function GetDefaultMinApproval() global
    return 50
EndFunction

; Desapegado: WIChangeLocation05GiftAdult (Skyrim.esm).
int Function GetDetachedListId() global
    return 0x00070E34
EndFunction

; Estudioso: LItemBookClutter and LItemScrolls (Skyrim.esm).
int Function GetBookListId() global
    return 0x000D9F89
EndFunction

int Function GetScrollListId() global
    return 0x000A44CC
EndFunction

; The hidden container: WICourierContainer (Skyrim.esm), placed disabled and deleted after use.
int Function GetContainerId() global
    return 0x00039FB8
EndFunction

; The gift DIAL of the mod's plugin (under RotM_TalkBranch, one shared-info INFO per covered voice type).
int Function GetGiftTopicId() global
    return 0x00000F4F
EndFunction

; ---- options ----

bool Function IsOn() global
    return RotM_Config.IsGiftOn()
EndFunction

int Function GetMinApproval() global
    return RotM_Config.GetGiftMinApproval()
EndFunction

; ---- keys ----

string Function GetKeyPole() global
    return "RotM_gift_pole_"
EndFunction

string Function GetKeyKind() global
    return "RotM_gift_kind_"
EndFunction

; ---- the check ----

; The poles of the follower that give, in a fixed order: Desapegado then Estudioso.
string[] Function GiverPoles(Actor akActor) global
    string[] poles = RotM_Panel.GetPolesForActor(akActor)
    bool det = poles.Find("Desapegado") >= 0
    bool stu = poles.Find("Estudioso") >= 0
    int n = 0
    if det
        n += 1
    endif
    if stu
        n += 1
    endif
    string[] out = Utility.CreateStringArray(n)
    int i = 0
    if det
        out[i] = "Desapegado"
        i += 1
    endif
    if stu
        out[i] = "Estudioso"
    endif
    return out
EndFunction

; The pole that gives this time: with both, the one that did not give last (D096 rotation).
string Function PickPole(string asSid, string[] akGivers) global
    if akGivers.Length == 1
        return akGivers[0]
    endif
    string last = StorageUtil.GetStringValue(None, GetKeyPole() + asSid, "")
    if last == akGivers[0]
        return akGivers[1]
    endif
    return akGivers[0]
EndFunction

; Estudioso alternates book and scroll, starting with a book.
int Function PickStudyList(string asSid) global
    string last = StorageUtil.GetStringValue(None, GetKeyKind() + asSid, "")
    if last == "book"
        StorageUtil.SetStringValue(None, GetKeyKind() + asSid, "scroll")
        return GetScrollListId()
    endif
    StorageUtil.SetStringValue(None, GetKeyKind() + asSid, "book")
    return GetBookListId()
EndFunction

Function Skip(string asSid, string asReason) global
    Debug.Trace("RotM_Gift: skip follower=" + asSid + " reason=" + asReason)
EndFunction

; One check (rest_start, city_enter). At most one gift.
Function CheckGift(string asWhy) global
    bool on = IsOn()
    Actor[] followers = RotM_Follower.GetFollowers()
    Debug.Trace("RotM_Gift: check why=" + asWhy + " on" + RotM_Panel.LogBool(on) + " followers=" + followers.Length)
    if !on || followers.Length == 0
        return
    endif
    float now = Utility.GetCurrentGameTime()
    float lastGroup = RotM_Relation.GetLastGroupGiftDay()
    if lastGroup >= 0.0 && now - lastGroup < GetGroupWaitDays()
        Skip("group", "group_wait")
        return
    endif
    int i = 0
    while i < followers.Length
        if TryFollower(followers[i], now)
            return
        endif
        i += 1
    endWhile
EndFunction

; True when this follower gave (ends the check).
bool Function TryFollower(Actor akActor, float afNow) global
    if akActor == None
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return false
    endif
    if RotM_Rest.IsResting(akActor)
        Skip(sid, "resting")
        return false
    endif
    string[] givers = GiverPoles(akActor)
    if givers.Length == 0
        Skip(sid, "no_pole")
        return false
    endif
    ; The autonomy gate first (a loyal housecarl at -50 or below does not act on its own).
    if !RotM_Approval.ShouldActAutonomously(akActor)
        Skip(sid, "gate")
        return false
    endif
    if RotM_Relation.GetEffective(akActor) < GetMinApproval()
        Skip(sid, "approval")
        return false
    endif
    float last = RotM_Relation.GetLastGiftDay(sid)
    if last >= 0.0 && afNow - last < GetFollowerWaitDays()
        Skip(sid, "wait")
        return false
    endif
    if Utility.RandomInt(1, 100) > GetChancePct()
        Skip(sid, "roll")
        return false
    endif
    if RotM_Wallet.GetGoldEarnedByStableId(sid) <= 0
        Skip(sid, "no_earned")
        return false
    endif
    string pole = PickPole(sid, givers)
    return Give(akActor, sid, pole, afNow)
EndFunction

; ---- the gift ----

string Function KindOf(Form akForm) global
    if akForm.GetFormID() == RotM_Exit.GetGoldFormId()
        return "gold"
    elseif akForm as Scroll
        return "scroll"
    elseif akForm as Book
        return "book"
    endif
    return "item"
EndFunction

bool Function Give(Actor akActor, string asSid, string asPole, float afNow) global
    int listId = GetDetachedListId()
    if asPole == "Estudioso"
        listId = PickStudyList(asSid)
    endif
    LeveledItem lvli = Game.GetFormFromFile(listId, "Skyrim.esm") as LeveledItem
    Form base = Game.GetFormFromFile(GetContainerId(), "Skyrim.esm")
    if lvli == None || base == None
        Skip(asSid, "no_form")
        return false
    endif
    Actor player = Game.GetPlayer()
    ObjectReference box = player.PlaceAtMe(base, 1, false, true)
    if box == None
        Skip(asSid, "no_form")
        return false
    endif
    box.AddItem(lvli, 1, true)
    int n = box.GetNumItems()
    if n <= 0
        box.Delete()
        Skip(asSid, "no_item")
        return false
    endif
    ; Cost: the value of everything the list made (gold counts as itself). Kind and name: the first.
    Form first = box.GetNthForm(0)
    string kind = KindOf(first)
    int cost = 0
    int j = 0
    while j < n
        Form f = box.GetNthForm(j)
        int c = box.GetItemCount(f)
        if f.GetFormID() == RotM_Exit.GetGoldFormId()
            cost += c
        else
            cost += f.GetGoldValue() * c
        endif
        j += 1
    endWhile
    bool ok = RotM_Wallet.SpendEarnedGoldByStableId(asSid, cost)
    if ok
        box.RemoveAllItems(player, false, true)
        RotM_Relation.SetGiftGiven(asSid, afNow)
        StorageUtil.SetStringValue(None, GetKeyPole() + asSid, asPole)
        SayGift(akActor)
        RotM_Talk.SendTalkTrigger(akActor, "gift", asPole, "p:" + asPole)
        string what = first.GetName()
        if kind == "gold"
            what = cost + " gold"
        endif
        RotM_Relation.Notify(akActor, "gift", RotM_Relation.ActorName(akActor) + " gave you " + what + ".")
    endif
    box.Delete()
    string okS = "0"
    if ok
        okS = "1"
    endif
    Debug.Trace("RotM_Gift: give follower=" + asSid + " pole=" + asPole + " kind=" + kind + " source=earned cost=" + cost + " ok=" + okS)
    return ok
EndFunction

; The vanilla gift line of the follower's voice type, through the plugin's shared-info INFOs. A voice
; type without a vanilla line has no INFO that passes, and the gift is silent (the notice stays).
Function SayGift(Actor akActor) global
    if RotM_Talk.IsVoiceDelegated() || !RotM_Config.IsVoiceOn()
        return
    endif
    string plugin = RotM_Derive.GetSelfPluginName()
    if !RotM_Derive.IsPluginPresent(plugin)
        return
    endif
    Topic tp = Game.GetFormFromFile(GetGiftTopicId(), plugin) as Topic
    if tp != None && akActor.Is3DLoaded()
        akActor.Say(tp)
    endif
EndFunction
