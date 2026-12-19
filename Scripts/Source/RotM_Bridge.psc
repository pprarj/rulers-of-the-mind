Scriptname RotM_Bridge Hidden
; Rulers of the Mind - the switch of the optional SkyrimNet bridge (Phase 14 E10, D206).
;
; The main mod owns the bridge's on/off switch, so its own menu can show it on a "SkyrimNet Bridge"
; page without naming any type of the bridge (the bridge depends on RotM_API, never the reverse).
; The bridge reads the switch through RotM_API.IsBridgeEnabled and hears every change through the
; ModEvent "RotM_BridgeSwitch" (one bool: the new value).
;
; STATE (StorageUtil, ObjKey None, D044): RotM_Bridge:on (1 = on, the default; 0 = off) and
; RotM_Bridge:adopted (1 once the switch has a value chosen by the player or taken from the bridge).
;
; ADOPTION: a save made with the 1.1 bridge before this version keeps the switch in a variable of
; the bridge. On its first load with this version the bridge hands that value over once
; (RotM_API.AdoptBridgeSwitch); the adopted mark makes every later call a no-op, so a switch
; turned off on purpose never comes back on by the default.
;
; Observable: "RotM_Bridge: set on=<b> by=<who>" and "RotM_Bridge: adopt was=<b> result=<taken|kept>".

string Function GetPluginFile() global
    return "RulersOfTheMind_SkyrimNet.esl"
EndFunction

string Function GetKeyOn() global
    return "RotM_Bridge:on"
EndFunction

string Function GetKeyAdopted() global
    return "RotM_Bridge:adopted"
EndFunction

string Function GetSwitchEvent() global
    return "RotM_BridgeSwitch"
EndFunction

; The bridge plugin is loaded. The bridge is a light plugin: IsPluginPresent tries the full index,
; the light index and IsPluginInstalled, none of which logs (D019).
bool Function IsPresent() global
    return RotM_Derive.IsPluginPresent(GetPluginFile())
EndFunction

bool Function IsOn() global
    return StorageUtil.GetIntValue(None, GetKeyOn(), 1) != 0
EndFunction

; Writes the switch, marks it adopted and tells the bridge.
Function SetOn(bool abOn, string asBy) global
    int v = 0
    if abOn
        v = 1
    endif
    StorageUtil.SetIntValue(None, GetKeyOn(), v)
    StorageUtil.SetIntValue(None, GetKeyAdopted(), 1)
    bool sent = false
    int h = ModEvent.Create(GetSwitchEvent())
    if h
        ModEvent.PushBool(h, abOn)
        sent = ModEvent.Send(h)
    endif
    Debug.Trace("RotM_Bridge: set on" + RotM_Panel.LogBool(abOn) + " by=" + asBy + " sent" + RotM_Panel.LogBool(sent))
EndFunction

; Takes the bridge's own value once; true when taken, false when the switch already had one.
bool Function Adopt(bool abWasOn) global
    if StorageUtil.GetIntValue(None, GetKeyAdopted(), 0) == 1
        Debug.Trace("RotM_Bridge: adopt was" + RotM_Panel.LogBool(abWasOn) + " result=kept on" + RotM_Panel.LogBool(IsOn()))
        return false
    endif
    int v = 0
    if abWasOn
        v = 1
    endif
    StorageUtil.SetIntValue(None, GetKeyOn(), v)
    StorageUtil.SetIntValue(None, GetKeyAdopted(), 1)
    Debug.Trace("RotM_Bridge: adopt was" + RotM_Panel.LogBool(abWasOn) + " result=taken on" + RotM_Panel.LogBool(IsOn()))
    return true
EndFunction
