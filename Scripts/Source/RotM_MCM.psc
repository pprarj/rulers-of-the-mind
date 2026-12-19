Scriptname RotM_MCM extends SKI_ConfigBase
; Rulers of the Mind - the SkyUI menu (Phase 12 E2, D128). Plain SkyUI, no MCM Helper.
;
; The script of the quest RotM_MCMQuest (Start Game Enabled, no alias, one script, the same shape
; of the other SkyUI menus of the tree). It keeps NO copy of any option: every option is read from
; RotM_Config (StorageUtil) when the page is drawn and written back at once, so the menu cannot
; disagree with the mod, a save carries the choices, and a new game starts at the defaults.
; Pages are plain strings (no $ keys, no translation file), so the page dispatch by == is safe.
; D167: no shown text is a bare word another literal or identifier also spells ("Debug", "log",
; "none"...): the Papyrus string cache is blind to case and may hand back the other spelling.
;
; WHAT IS NOT HERE, on purpose (D-37): trait seed, table version, profile, perks, the shop's
; engineering constants. They change who a follower is, and a menu must not.
;
; Observable: every change logs "RotM_Config: set <name>=<v> by=mcm" (RotM_Config); the Debug page
; has a button that writes the whole state in one line.

string Function PageGeneral() global
    return "General"
EndFunction

string Function PageAutonomy() global
    return "Autonomy"
EndFunction

string Function PageApproval() global
    return "Approval and gifts"
EndFunction

string Function PageInfo() global
    return "Information"
EndFunction

string Function PageDebug() global
    return "Debug tools"
EndFunction

; Phase 14 E10 (D206): shown only while the SkyrimNet bridge plugin is loaded.
string Function PageBridge() global
    return "SkyrimNet Bridge"
EndFunction

; 2 (D167): the page names changed; a save made with version 1 rebuilds its page list.
int Function GetVersion()
    return 2
EndFunction

Event OnConfigInit()
    ModName = "Rulers of the Mind"
    BuildPages()
    Debug.Trace("RotM_MCM: config init pages=" + Pages.Length)
EndEvent

; D206: the page list is built again every time the menu opens (SKI_ConfigBase.OpenConfig sends
; Pages to the menu right after OnConfigOpen), so the bridge page follows the plugin being loaded.
Function BuildPages()
    bool bridge = RotM_Bridge.IsPresent()
    if bridge
        Pages = new string[6]
    else
        Pages = new string[5]
    endif
    Pages[0] = PageGeneral()
    Pages[1] = PageAutonomy()
    Pages[2] = PageApproval()
    if bridge
        Pages[3] = PageBridge()
        Pages[4] = PageInfo()
        Pages[5] = PageDebug()
    else
        Pages[3] = PageInfo()
        Pages[4] = PageDebug()
    endif
EndFunction

; D168: the quest has no SKI_PlayerLoadGameAlias, so after a load SkyUI never calls this by
; itself. RotM_ExitPlayerAlias.OnPlayerLoadGame calls it, as that alias would (SkyUI:
; SKI_PlayerLoadGameAlias -> SKI_QuestBase.OnGameReload). The base re-registers the menu
; events and runs CheckVersion, which calls OnVersionUpdate when GetVersion grew.
; One line per load (and one at game start): saved = the version the save carries.
Event OnGameReload()
    Debug.Trace("RotM_MCM: version check saved=" + CurrentVersion + " now=" + GetVersion())
    Parent.OnGameReload()
EndEvent

; A save made with an older menu version gets the page list again. CurrentVersion is still the
; saved value here (CheckVersion writes it after this event); 0 means a new game, whose
; OnConfigInit already ran in the same OnGameReload, so the list is not built twice.
Event OnVersionUpdate(int aVersion)
    if CurrentVersion > 0
        OnConfigInit()
    endif
EndEvent

Event OnConfigOpen()
    BuildPages()
    Debug.Trace("RotM_MCM: config open pages=" + Pages.Length + " bridge" + RotM_Panel.LogBool(Pages.Length == 6))
EndEvent

Event OnPageReset(string a_page)
    ; The page is read from the options, never from a copy of this script (INDICE.md:341).
    SetCursorFillMode(LEFT_TO_RIGHT)
    if a_page == "" || a_page == PageGeneral()
        DrawGeneral()
    elseif a_page == PageAutonomy()
        DrawAutonomy()
    elseif a_page == PageApproval()
        DrawApproval()
    elseif a_page == PageInfo()
        DrawInfo()
    elseif a_page == PageDebug()
        DrawDebug()
    elseif a_page == PageBridge()
        DrawBridge()
    endif
EndEvent

Function DrawGeneral()
    AddHeaderOption("Talk and voice")
    AddHeaderOption("")
    AddToggleOptionST("TalkOn", "Followers talk on their own", RotM_Config.IsTalkOn())
    AddToggleOptionST("VoiceOn", "Play the voiced line", RotM_Config.IsVoiceOn())
    AddSliderOptionST("Cooldown", "Pause between lines", RotM_Config.GetCooldownPct() as float, "{0}%")
    AddEmptyOption()
    ; Phase 14 E6 (D196): the panel size on the left, the log on the right (two balanced columns)
    AddHeaderOption("Panel")
    AddHeaderOption("Papyrus log")
    AddSliderOptionST("PanelSize", "Panel size", RotM_Config.GetPanelSizePct() as float, "{0}%")
    AddToggleOptionST("LogOn", "Detailed log", RotM_Config.IsLogOn())
    ; Phase 14 E11 (D209): the exclusion token, the button on the left and what it does on the right.
    AddHeaderOption("Leave a follower out")
    AddHeaderOption("")
    int tokenFlag = OPTION_FLAG_NONE
    if RotM_Derive.GetExclusionToken() == None
        tokenFlag = OPTION_FLAG_DISABLED
    endif
    AddTextOptionST("ExclusionToken", "Get an exclusion token", "", tokenFlag)
    AddTextOption("Give it to a follower", "mod leaves it alone", OPTION_FLAG_DISABLED)
EndFunction

Function DrawAutonomy()
    AddHeaderOption("What a follower may do on its own")
    AddHeaderOption("")
    AddToggleOptionST("ShopOn", "Go shopping", RotM_Config.IsShopOn())
    AddToggleOptionST("CraftOn", "Craft at a station", RotM_Config.IsCraftOn())
    AddToggleOptionST("StudyOn", "Study spell tomes", RotM_Config.IsStudyOn())
    int needsFlag = OPTION_FLAG_NONE
    string tag = RotM_Needs.GetSurvivalTagOrNone()
    if tag == "none"
        needsFlag = OPTION_FLAG_DISABLED
    endif
    AddToggleOptionST("NeedsOn", "Hunger, thirst and sleep", RotM_Config.IsNeedsOn(), needsFlag)
EndFunction

Function DrawApproval()
    AddHeaderOption("How approval moves")
    AddHeaderOption("")
    AddSliderOptionST("ApprovalScale", "Size of favor and crime changes", RotM_Config.GetApprovalPct() as float, "{0}%")
    AddSliderOptionST("ExitThreshold", "A follower leaves at or below", RotM_Config.GetExitThresholdValue() as float, "{0}")
    AddHeaderOption("Gifts")
    AddHeaderOption("")
    AddToggleOptionST("GiftOn", "Followers give gifts", RotM_Config.IsGiftOn())
    AddSliderOptionST("GiftMin", "Approval needed for a gift", RotM_Config.GetGiftMinApproval() as float, "{0}")
EndFunction

Function DrawInfo()
    AddHeaderOption("Rulers of the Mind")
    AddHeaderOption("")
    AddTextOption("Mod version", RotM_Config.GetModVersion(), OPTION_FLAG_DISABLED)
    AddTextOption("Public API version", "" + RotM_API.GetApiVersion(), OPTION_FLAG_DISABLED)
    AddHeaderOption("Found in this game")
    AddHeaderOption("")
    AddTextOption("PapyrusUtil", YesNo(PapyrusUtil.GetVersion() > 0), OPTION_FLAG_DISABLED)
    AddTextOption("powerofthree's Papyrus Extender", YesNo(RotM_Exit.IsPo3Present()), OPTION_FLAG_DISABLED)
    int lv = Lodestone.GetVersion()
    string lodeText = "not found"
    if lv > 0
        lodeText = Lodestone.GetVersionString()
        if lv < RotM_Panel.GetMinLodestoneVersion()
            lodeText = lodeText + " (too old)"
        endif
    endif
    AddTextOption("Lodestone", lodeText, OPTION_FLAG_DISABLED)
    string backend = "not available"
    if lv > 0
        backend = Lodestone.WebUIGetBackend()
        if backend == ""
            backend = "not available"
        endif
    endif
    AddTextOption("Panel backend", backend, OPTION_FLAG_DISABLED)
    AddTextOption("Intelligence Matters spell learning", YesNo(RotM_Study.IsImModuleOn()), OPTION_FLAG_DISABLED)
    string survival = RotM_Needs.GetSurvivalTagOrNone()
    if survival == "none"
        survival = "not found"
    endif
    AddTextOption("Survival mod", survival, OPTION_FLAG_DISABLED)
    AddTextOption("Follower Stats", YesNo(RotM_Panel.HasFollowerStats()), OPTION_FLAG_DISABLED)
    AddHeaderOption("Voice lines")
    AddHeaderOption("")
    string who = "the mod"
    if RotM_Talk.IsVoiceDelegated()
        who = RotM_Talk.GetVoiceDelegateOwner()
    endif
    AddTextOption("Spoken by", who, OPTION_FLAG_DISABLED)
EndFunction

; D206: two columns, never one empty. The switch is the main mod's (RotM_Bridge); the voice row
; reads the voice delegation, which the bridge takes or gives back when the switch moves.
Function DrawBridge()
    AddHeaderOption("Rulers of the Mind and SkyrimNet")
    AddHeaderOption("Follower voice")
    AddToggleOptionST("BridgeOn", "Bridge on", RotM_Bridge.IsOn())
    AddTextOption("Handed to SkyrimNet", YesNo(RotM_Talk.IsVoiceDelegated()), OPTION_FLAG_DISABLED)
EndFunction

Function DrawDebug()
    AddHeaderOption("Debug tools")
    AddHeaderOption("")
    AddTextOptionST("DumpState", "Write the options to the log", "")
    AddTextOptionST("ResetAll", "Restore every option", "")
EndFunction

string Function YesNo(bool abValue)
    if abValue
        return "yes"
    endif
    return "no"
EndFunction

; ---- SkyrimNet Bridge (D206) ----

State BridgeOn
    Event OnSelectST()
        bool v = !RotM_Bridge.IsOn()
        RotM_Bridge.SetOn(v, "mcm")
        SetToggleOptionValueST(v)
    EndEvent
    Event OnDefaultST()
        RotM_Bridge.SetOn(true, "mcm_default")
        SetToggleOptionValueST(true)
    EndEvent
    Event OnHighlightST()
        SetInfoText("On: followers of Rulers of the Mind speak through SkyrimNet, and their traits, tastes and approval reach its prompts. Off: they speak with their recorded lines again.")
    EndEvent
EndState

; ---- General ----

State ExclusionToken
    Event OnSelectST()
        Form t = RotM_Derive.GetExclusionToken()
        if t != None
            Game.GetPlayer().AddItem(t, 1, false)
            Debug.Trace("RotM_MCM: exclusion token given to the player")
        endif
    EndEvent
    Event OnHighlightST()
        SetInfoText("Puts an exclusion token in your inventory. Give it to a follower: Rulers of the Mind leaves that follower alone (no traits, talk, approval, shopping or leaving). Take it back and everything returns as it was.")
    EndEvent
EndState

State TalkOn
    Event OnSelectST()
        bool v = !RotM_Config.IsTalkOn()
        RotM_Config.SetFlag("talk", v)
        SetToggleOptionValueST(v)
    EndEvent
    Event OnDefaultST()
        RotM_Config.SetFlag("talk", true)
        SetToggleOptionValueST(true)
    EndEvent
    Event OnHighlightST()
        SetInfoText("Off: followers stop commenting on their own (loot, shops, cities, fights). The panel and the dialogue menu still work.")
    EndEvent
EndState

State VoiceOn
    Event OnSelectST()
        bool v = !RotM_Config.IsVoiceOn()
        RotM_Config.SetFlag("voice", v)
        SetToggleOptionValueST(v)
    EndEvent
    Event OnDefaultST()
        RotM_Config.SetFlag("voice", true)
        SetToggleOptionValueST(true)
    EndEvent
    Event OnHighlightST()
        SetInfoText("Off: the mod does not play its lines at all, so there is no voice and no subtitle either. It still decides who would speak and sends the event other mods listen to.")
    EndEvent
EndState

State Cooldown
    Event OnSliderOpenST()
        SetSliderDialogStartValue(RotM_Config.GetCooldownPct() as float)
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(25.0, 400.0)
        SetSliderDialogInterval(25.0)
    EndEvent
    Event OnSliderAcceptST(float a_value)
        RotM_Config.SetInt("cooldown", a_value as int)
        SetSliderOptionValueST(a_value, "{0}%")
    EndEvent
    Event OnDefaultST()
        RotM_Config.SetInt("cooldown", 100)
        SetSliderOptionValueST(100.0, "{0}%")
    EndEvent
    Event OnHighlightST()
        SetInfoText("How long the group stays quiet after a line, in percent of the default (about 12 game minutes). Higher is quieter.")
    EndEvent
EndState

State LogOn
    Event OnSelectST()
        bool v = !RotM_Config.IsLogOn()
        RotM_Config.SetFlag("log", v)
        SetToggleOptionValueST(v)
    EndEvent
    Event OnDefaultST()
        RotM_Config.SetFlag("log", true)
        SetToggleOptionValueST(true)
    EndEvent
    Event OnHighlightST()
        SetInfoText("The shop, study and panel lines in Papyrus.0.log. Off keeps the log small; errors and the other lines are not affected.")
    EndEvent
EndState

; ---- Autonomy ----

State ShopOn
    Event OnSelectST()
        bool v = !RotM_Config.IsShopOn()
        RotM_Config.SetFlag("shop", v)
        SetToggleOptionValueST(v)
    EndEvent
    Event OnDefaultST()
        RotM_Config.SetFlag("shop", true)
        SetToggleOptionValueST(true)
    EndEvent
    Event OnHighlightST()
        SetInfoText("Off: followers do not ask to go shopping when you reach a city. A trip already under way finishes.")
    EndEvent
EndState

State CraftOn
    Event OnSelectST()
        bool v = !RotM_Config.IsCraftOn()
        RotM_Config.SetFlag("craft", v)
        SetToggleOptionValueST(v)
    EndEvent
    Event OnDefaultST()
        RotM_Config.SetFlag("craft", true)
        SetToggleOptionValueST(true)
    EndEvent
    Event OnHighlightST()
        SetInfoText("Off: followers do not craft when you use a forge, smelter, workbench, tanning rack or grindstone.")
    EndEvent
EndState

State StudyOn
    Event OnSelectST()
        bool v = !RotM_Config.IsStudyOn()
        RotM_Config.SetFlag("study", v)
        SetToggleOptionValueST(v)
    EndEvent
    Event OnDefaultST()
        RotM_Config.SetFlag("study", true)
        SetToggleOptionValueST(true)
    EndEvent
    Event OnHighlightST()
        SetInfoText("Off: no follower starts a new study. A study already open finishes.")
    EndEvent
EndState

State NeedsOn
    Event OnSelectST()
        bool v = !RotM_Config.IsNeedsOn()
        RotM_Config.SetFlag("needs", v)
        RotM_Needs.ApplyNeedsOption()
        SetToggleOptionValueST(v)
    EndEvent
    Event OnDefaultST()
        RotM_Config.SetFlag("needs", true)
        RotM_Needs.ApplyNeedsOption()
        SetToggleOptionValueST(true)
    EndEvent
    Event OnHighlightST()
        SetInfoText("Needs a survival mod (SunHelm, Frostfall, iNeed, Last Seed, Longwinter or the Survival mode). With only Longwinter or Frostfall, just sleep counts, and a follower Longwinter finds cold counts as a need too. Off: followers stop tracking needs, and need no longer lowers approval.")
    EndEvent
EndState

; ---- Approval ----

State ApprovalScale
    Event OnSliderOpenST()
        SetSliderDialogStartValue(RotM_Config.GetApprovalPct() as float)
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(25.0, 300.0)
        SetSliderDialogInterval(25.0)
    EndEvent
    Event OnSliderAcceptST(float a_value)
        RotM_Config.SetInt("approval", a_value as int)
        SetSliderOptionValueST(a_value, "{0}%")
    EndEvent
    Event OnDefaultST()
        RotM_Config.SetInt("approval", 100)
        SetSliderOptionValueST(100.0, "{0}%")
    EndEvent
    Event OnHighlightST()
        SetInfoText("Scales what a favor adds (+10) and a crime takes away (-15), from the next one on. Approval already earned does not change.")
    EndEvent
EndState

State ExitThreshold
    Event OnSliderOpenST()
        SetSliderDialogStartValue(RotM_Config.GetExitThresholdValue() as float)
        SetSliderDialogDefaultValue(-80.0)
        SetSliderDialogRange(-100.0, -10.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(float a_value)
        RotM_Config.SetInt("exit", a_value as int)
        SetSliderOptionValueST(a_value, "{0}")
    EndEvent
    Event OnDefaultST()
        RotM_Config.SetInt("exit", -80)
        SetSliderOptionValueST(-80.0, "{0}")
    EndEvent
    Event OnHighlightST()
        SetInfoText("Applies from the next drop in approval: nobody is checked at the moment you change it. A higher number (closer to 0) makes followers leave sooner. A housecarl never leaves.")
    EndEvent
EndState

State GiftOn
    Event OnSelectST()
        bool v = !RotM_Config.IsGiftOn()
        RotM_Config.SetFlag("gift", v)
        SetToggleOptionValueST(v)
    EndEvent
    Event OnDefaultST()
        RotM_Config.SetFlag("gift", true)
        SetToggleOptionValueST(true)
    EndEvent
    Event OnHighlightST()
        SetInfoText("A follower who thinks highly of you sometimes gives you something when you rest or reach a new city, paid from the gold they earned. Only the detached and the studious give.")
    EndEvent
EndState

State GiftMin
    Event OnSliderOpenST()
        SetSliderDialogStartValue(RotM_Config.GetGiftMinApproval() as float)
        SetSliderDialogDefaultValue(50.0)
        SetSliderDialogRange(20.0, 100.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(float a_value)
        RotM_Config.SetInt("giftmin", a_value as int)
        SetSliderOptionValueST(a_value, "{0}")
    EndEvent
    Event OnDefaultST()
        RotM_Config.SetInt("giftmin", 50)
        SetSliderOptionValueST(50.0, "{0}")
    EndEvent
    Event OnHighlightST()
        SetInfoText("How much a follower must approve of you before giving a gift. 50 is the Devoted band.")
    EndEvent
EndState

; ---- Debug (INDICE.md:295: a debug function needs a trigger in game) ----

State PanelSize
    Event OnSliderOpenST()
        SetSliderDialogStartValue(RotM_Config.GetPanelSizePct() as float)
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(RotM_Config.GetPanelSizeMin() as float, RotM_Config.GetPanelSizeMax() as float)
        SetSliderDialogInterval(10.0)
    EndEvent
    Event OnSliderAcceptST(float a_value)
        RotM_Config.SetInt("panelsize", a_value as int)
        SetSliderOptionValueST(a_value, "{0}%")
    EndEvent
    Event OnDefaultST()
        RotM_Config.SetInt("panelsize", 100)
        SetSliderOptionValueST(100.0, "{0}%")
    EndEvent
    Event OnHighlightST()
        SetInfoText("Size of the follower panel. The panel already grows with the screen (100% is its size on a 1080p screen); this multiplies that.")
    EndEvent
EndState

State DumpState
    Event OnSelectST()
        RotM_Config.TraceState()
        SetTextOptionValueST("written to the log")
    EndEvent
    Event OnHighlightST()
        SetInfoText("Writes every option in one line of Papyrus.0.log.")
    EndEvent
EndState

State ResetAll
    Event OnSelectST()
        RotM_Config.ResetAll()
        RotM_Needs.ApplyNeedsOption()
        SetTextOptionValueST("options restored")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText("Puts every option back to the value the mod had before this menu existed.")
    EndEvent
EndState
