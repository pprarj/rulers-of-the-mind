Scriptname RotMSN_MCM extends SKI_ConfigBase
; Rulers of the Mind - SkyrimNet bridge: the old menu quest, now empty (Phase 14 E10, D206).
;
; QUST 0x801 RotMSN_MCMQuest (Start Game Enabled, no alias, one script). Until D206 it was the
; bridge's own SkyUI menu ("RotM SkyrimNet Bridge", D183). The switch moved to the "SkyrimNet Bridge"
; page of the Rulers of the Mind menu, and this script only takes the old menu off the SkyUI list:
; it never names a mod (no ModName, no pages) and never registers. On every new game and every load
; (OnInit, and RotMSN_PlayerAlias calling OnGameReload) it listens for the SkyUI manager and asks it
; to unregister this quest: a save that had the old menu loses the entry, a new game never had it.
; The manager answers -2 while busy; it repeats its ready event, so the request is sent again.
;
; Observable: "RotMSN_MCM: unregister result=<i>" (index freed, -1 = not listed, -2 = busy).

int Function GetVersion()
    return 2
EndFunction

Event OnConfigInit()
EndEvent

; Not the SKI_ConfigBase one on purpose: that one registers this quest as a menu.
Event OnGameReload()
    RegisterForModEvent("SKICP_configManagerReady", "OnConfigManagerReady")
    Debug.Trace("RotMSN_MCM: retired, waiting for the SkyUI manager")
EndEvent

Event OnConfigManagerReady(string a_eventName, string a_strArg, float a_numArg, Form a_sender)
    SKI_ConfigManager manager = a_sender as SKI_ConfigManager
    if !manager
        return
    endif
    int r = manager.UnregisterMod(Self)
    Debug.Trace("RotMSN_MCM: unregister result=" + r)
    if r != -2
        UnregisterForModEvent("SKICP_configManagerReady")
    endif
EndEvent
