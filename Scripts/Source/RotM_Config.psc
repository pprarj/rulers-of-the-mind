Scriptname RotM_Config Hidden
; Rulers of the Mind - the player's options (Phase 12 E2, D128).
;
; Every option lives in StorageUtil (ObjKey None), one key each, and the DEFAULT of every option is
; the literal the mod used before the MCM existed: a save that never opened the menu behaves
; exactly as before, and a new game starts at the defaults. There is no GlobalVariable and no
; engine condition behind any option (D-37 stays: nothing here changes a trait, a seed or a table).
; The getters of the mod (RotM_Talk, RotM_Approval, RotM_Exit, RotM_Needs, ...) read these keys on
; every use, so an option takes effect at once, in the same save, and is in the save.
;
; Observable (Papyrus.0.log; written with Debug.Trace on purpose, never through the log gate):
;   RotM_Config: set <name>=<value> by=<who>
;   RotM_Config: state talk=<b> voice=<b> cooldown=<pct> log=<b> shop=<b> craft=<b> study=<b> needs=<b>
;                approval=<pct> exit=<n> gift=<b> giftmin=<n>
;   RotM_Config: reset all

string Function GetModVersion() global
    return "1.0.0"
EndFunction

string Function Key(string asName) global
    return "RotM_cfg:" + asName
EndFunction

; ---- the options: name, default ----

; On/off options default to ON (1): the behaviour before the menu.
bool Function GetFlag(string asName) global
    return StorageUtil.GetIntValue(None, Key(asName), 1) == 1
EndFunction

int Function GetInt(string asName, int aiDefault) global
    return StorageUtil.GetIntValue(None, Key(asName), aiDefault)
EndFunction

Function SetFlag(string asName, bool abOn, string asWho = "mcm") global
    int v = 0
    if abOn
        v = 1
    endif
    StorageUtil.SetIntValue(None, Key(asName), v)
    Debug.Trace("RotM_Config: set " + asName + "=" + v + " by=" + asWho)
EndFunction

Function SetInt(string asName, int aiValue, string asWho = "mcm") global
    StorageUtil.SetIntValue(None, Key(asName), aiValue)
    Debug.Trace("RotM_Config: set " + asName + "=" + aiValue + " by=" + asWho)
EndFunction

; talk: the mod speaks on its own (every RotM_Talk.Request). voice: it plays the line (Say).
bool Function IsTalkOn() global
    return GetFlag("talk")
EndFunction

bool Function IsVoiceOn() global
    return GetFlag("voice")
EndFunction

; Detailed log: the three log wrappers (RotM_Shop.Log, RotM_Study.Log, RotM_Panel.LogMsg).
bool Function IsLogOn() global
    return GetFlag("log")
EndFunction

bool Function IsShopOn() global
    return GetFlag("shop")
EndFunction

bool Function IsCraftOn() global
    return GetFlag("craft")
EndFunction

bool Function IsStudyOn() global
    return GetFlag("study")
EndFunction

bool Function IsNeedsOn() global
    return GetFlag("needs")
EndFunction

; Talk cooldown, in percent of the A-35 base (100 = the base).
int Function GetCooldownPct() global
    return GetInt("cooldown", 100)
EndFunction

; Scale of the favor and crime approval deltas, in percent (100 = +10 / -15).
int Function GetApprovalPct() global
    return GetInt("approval", 100)
EndFunction

; Exit-by-approval threshold: a follower whose approval drops to this or below leaves (default -80).
int Function GetExitThresholdValue() global
    return GetInt("exit", -80)
EndFunction

; Phase 12c E2 (D155): followers give gifts (on by default) and the effective approval they need.
bool Function IsGiftOn() global
    return GetFlag("gift")
EndFunction

int Function GetGiftMinApproval() global
    return GetInt("giftmin", 50)
EndFunction

; Phase 14 E6 (D196): panel size, in percent of the size it has on a 1080p screen (the page also
; grows with the screen height). Clamped to the slider range, so an odd stored value cannot hide it.
int Function GetPanelSizePct() global
    int v = GetInt("panelsize", 100)
    if v < GetPanelSizeMin()
        return GetPanelSizeMin()
    elseif v > GetPanelSizeMax()
        return GetPanelSizeMax()
    endif
    return v
EndFunction

int Function GetPanelSizeMin() global
    return 50
EndFunction

int Function GetPanelSizeMax() global
    return 200
EndFunction

Function ResetAll() global
    string[] names = Utility.CreateStringArray(13)
    names[0] = "talk"
    names[1] = "voice"
    names[2] = "log"
    names[3] = "shop"
    names[4] = "craft"
    names[5] = "study"
    names[6] = "needs"
    names[7] = "cooldown"
    names[8] = "approval"
    names[9] = "exit"
    names[10] = "gift"
    names[11] = "giftmin"
    names[12] = "panelsize"
    int i = 0
    while i < names.Length
        StorageUtil.UnsetIntValue(None, Key(names[i]))
        i += 1
    endWhile
    Debug.Trace("RotM_Config: reset all")
EndFunction

Function TraceState() global
    Debug.Trace("RotM_Config: state talk" + RotM_Panel.LogBool(IsTalkOn()) + " voice" + RotM_Panel.LogBool(IsVoiceOn()) + " cooldown=" + GetCooldownPct() + " log" + RotM_Panel.LogBool(IsLogOn()) + " shop" + RotM_Panel.LogBool(IsShopOn()) + " craft" + RotM_Panel.LogBool(IsCraftOn()) + " study" + RotM_Panel.LogBool(IsStudyOn()) + " needs" + RotM_Panel.LogBool(IsNeedsOn()) + " approval=" + GetApprovalPct() + " exit=" + GetExitThresholdValue() + " gift" + RotM_Panel.LogBool(IsGiftOn()) + " giftmin=" + GetGiftMinApproval() + " panelsize=" + GetPanelSizePct())
EndFunction
