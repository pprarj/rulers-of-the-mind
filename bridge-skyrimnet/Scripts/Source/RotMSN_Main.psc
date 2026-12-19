Scriptname RotMSN_Main extends Quest
; Rulers of the Mind - SkyrimNet bridge: the state and the two layers (Phase 14 E2, D178-D187;
; the action layer was removed in Phase 14 E3, D191).
;
; WHERE IT LIVES
; QUST 0x800 RotMSN_Quest of RulersOfTheMind_SkyrimNet.esl (Start Game Enabled), with the player
; alias 0 (RotMSN_PlayerAlias), which calls Setup on every new game and every load.
;
; WHAT IT TALKS TO
; Rulers of the Mind only through its public contract, RotM_API (and its ModEvent
; RotM_TalkTrigger); SkyrimNet only through SkyrimNetApi. No other script of either mod is named.
;
; THE TWO LAYERS
;   1. decorator   RegisterDecorator("rotm_personality"): a prompt template of this bridge
;                  (character_bio) calls Decorate(Actor) and gets traits, tastes and approval.
;   2. narration   the bridge takes the voice of Rulers of the Mind (SetVoiceDelegate); every
;                  RotM_TalkTrigger becomes a DirectNarration with one short line built here, so
;                  the follower answers in its SkyrimNet voice instead of a recorded line.
;
; MITIGATION 1 (D179): no narration while SkyrimNet has speech queued (GetSpeechQueueSize > 0).
;
; THE SWITCH (D183, D206): the bridge can be turned off without uninstalling, on the "SkyrimNet
; Bridge" page of the Rulers of the Mind menu. The switch belongs to Rulers of the Mind (RotM_API
; version 2, IsBridgeEnabled); the bridge hears each change through the ModEvent RotM_BridgeSwitch
; (RotMSN_PlayerAlias). Off, it gives the voice back (SetVoiceDelegate false), the decorator returns
; ""; the mod speaks with its own recorded voice again. The variable enabled is the switch a save
; made before D206 kept here: Setup hands it over once (AdoptBridgeSwitch), and it is read again
; only with a Rulers of the Mind older than API version 2.
;
; Observable: one log line per layer and per mitigation, prefixed RotMSN_.

bool enabled = true
bool voiceHeld = false

string Function PluginFile() global
    return "RulersOfTheMind_SkyrimNet.esl"
EndFunction

string Function DecoratorId() global
    return "rotm_personality"
EndFunction

RotMSN_Main Function GetMain() global
    return Game.GetFormFromFile(0x00000800, PluginFile()) as RotMSN_Main
EndFunction

bool Function IsEnabled()
    if RotM_API.GetApiVersion() >= 2
        return RotM_API.IsBridgeEnabled()
    endif
    return enabled
EndFunction

bool Function VoiceHeld()
    return voiceHeld
EndFunction

; ---- setup: every new game and every load (the alias), and on every switch in the menu ----

Function Setup(string asWhen)
    int api = RotM_API.GetApiVersion()
    if api < 1
        Debug.Trace("RotMSN: setup when=" + asWhen + " skipped reason=api api=" + api)
        return
    endif
    if api >= 2
        RotM_API.AdoptBridgeSwitch(enabled)
    endif
    if !IsEnabled()
        ReleaseVoice(asWhen)
        Debug.Trace("RotMSN: setup when=" + asWhen + " enabled=false api=" + api)
        return
    endif
    int dec = SkyrimNetApi.RegisterDecorator(DecoratorId(), "RotMSN_Main", "Decorate")
    Debug.Trace("RotMSN_Decorator: register when=" + asWhen + " id=" + DecoratorId() + " result=" + dec)
    voiceHeld = RotM_API.SetVoiceDelegate(PluginFile(), true)
    Debug.Trace("RotMSN_Voice: take when=" + asWhen + " held=" + voiceHeld + " delegated=" + RotM_API.IsVoiceDelegated())
    Debug.Trace("RotMSN: setup when=" + asWhen + " enabled=true api=" + api)
EndFunction

Function ReleaseVoice(string asWhen)
    bool released = RotM_API.SetVoiceDelegate(PluginFile(), false)
    voiceHeld = false
    Debug.Trace("RotMSN_Voice: release when=" + asWhen + " ok=" + released + " delegated=" + RotM_API.IsVoiceDelegated())
EndFunction

; D206: the switch moved in the Rulers of the Mind menu (ModEvent RotM_BridgeSwitch).
Function OnSwitch(bool abOn)
    Debug.Trace("RotMSN: switch on=" + abOn + " enabled=" + IsEnabled())
    Setup("switch")
EndFunction

; ---- layer 1: decorator, signature of SkyrimNetApi.psc:17-18 and SkyrimNetInternal.psc:84 ----
; Speaks only for the player's followers (IsPlayerTeammate): other NPCs keep their SkyrimNet bio
; (D182). Silent for them, so a prompt with many NPCs does not flood the log.

string Function Decorate(Actor akActor) global
    if !akActor || !akActor.IsPlayerTeammate()
        return ""
    endif
    RotMSN_Main m = GetMain()
    if !m || !m.IsEnabled()
        Debug.Trace("RotMSN_Decorator: call follower=" + akActor.GetDisplayName() + " out=empty reason=off")
        return ""
    endif
    if RotM_API.HasNoPersonality(akActor)
        Debug.Trace("RotMSN_Decorator: call follower=" + akActor.GetDisplayName() + " out=empty reason=excluded")
        return ""
    endif
    string[] traits = RotM_API.GetTraits(akActor)
    if traits.Length == 0
        Debug.Trace("RotMSN_Decorator: call follower=" + akActor.GetDisplayName() + " out=empty reason=no_traits")
        return ""
    endif
    string name = akActor.GetDisplayName()
    string s = name + "'s temperament: "
    int i = 0
    while i < traits.Length
        if i > 0
            s += ", "
        endif
        s += RotM_API.GetTraitLabel(traits[i])
        i += 1
    endWhile
    s += "."
    string[] likes = RotM_API.GetLikes(akActor)
    if likes.Length > 0
        s += " " + LikeSentence(likes[0])
    endif
    string[] dislikes = RotM_API.GetDislikes(akActor)
    if dislikes.Length > 0
        s += " " + DislikeSentence(dislikes[0])
    endif
    int ap = RotM_API.GetApproval(akActor)
    s += " " + ApprovalSentence(ap) + " (approval " + ap + " on a scale from -100 to 100)."
    Debug.Trace("RotMSN_Decorator: call follower=" + name + " traits=" + traits.Length + " approval=" + ap + " out=" + s)
    return s
EndFunction

; Whole sentences, never a bare word: the Papyrus string cache is blind to case (D167).
string Function LikeSentence(string asTopic) global
    if asTopic == "magic"
        return "Enjoys talking about magic and spells."
    elseif asTopic == "undead"
        return "Is drawn to talk of the undead."
    elseif asTopic == "daedra"
        return "Is fascinated by the Daedric princes."
    elseif asTopic == "dragons"
        return "Loves any talk of dragons."
    elseif asTopic == "thalmor"
        return "Speaks well of the Thalmor."
    elseif asTopic == "nobility"
        return "Admires the nobility and their ways."
    elseif asTopic == "drink"
        return "Enjoys a good drink and the talk around it."
    elseif asTopic == "animals"
        return "Is fond of animals."
    endif
    return ""
EndFunction

string Function DislikeSentence(string asTopic) global
    if asTopic == "magic"
        return "Distrusts magic and those who wield it."
    elseif asTopic == "undead"
        return "Loathes the undead."
    elseif asTopic == "daedra"
        return "Despises the Daedric princes and their worshippers."
    elseif asTopic == "dragons"
        return "Fears and hates dragons."
    elseif asTopic == "thalmor"
        return "Hates the Thalmor."
    elseif asTopic == "nobility"
        return "Has no patience for the nobility."
    elseif asTopic == "drink"
        return "Disapproves of heavy drinking."
    elseif asTopic == "animals"
        return "Has no love for animals."
    endif
    return ""
EndFunction

string Function ApprovalSentence(int aiApproval) global
    if aiApproval >= 50
        return "Holds the player in high regard"
    elseif aiApproval >= 15
        return "Approves of the player"
    elseif aiApproval > -15
        return "Feels neutral toward the player"
    elseif aiApproval > -50
        return "Disapproves of the player"
    endif
    return "Strongly disapproves of the player"
EndFunction

; ---- layer 2: RotM_TalkTrigger -> DirectNarration, with mitigation 1 ----

Function OnTalk(Actor akFollower, string asTrigger, string asTrait, string asPool)
    Debug.Trace("RotMSN_Narration: in follower=" + akFollower + " trigger=" + asTrigger + " trait=" + asTrait + " pool=" + asPool)
    if !IsEnabled()
        Debug.Trace("RotMSN_Narration: skip reason=off")
        return
    endif
    if !voiceHeld
        ; the mod kept its own voice (another plugin holds it, or it was refused): never speak twice
        Debug.Trace("RotMSN_Narration: skip reason=no_voice")
        return
    endif
    if !akFollower
        Debug.Trace("RotMSN_Narration: skip reason=no_actor")
        return
    endif
    int queue = SkyrimNetApi.GetSpeechQueueSize()
    if queue > 0
        Debug.Trace("RotMSN_Speech: skip reason=busy queue=" + queue)
        return
    endif
    Debug.Trace("RotMSN_Speech: pass queue=" + queue)
    string text = BuildLine(akFollower.GetDisplayName(), asTrigger, asTrait)
    int r = SkyrimNetApi.DirectNarration(text, akFollower, Game.GetPlayer())
    Debug.Trace("RotMSN_Narration: sent result=" + r + " text=" + text)
EndFunction

; One short English line per trigger (D186): "<name>, <trait>, <what happened>."
string Function BuildLine(string asName, string asTrigger, string asTrait) global
    if StringUtil.Find(asTrait, "taste:") == 0
        string[] parts = StringUtil.Split(asTrait, ":")
        if parts.Length >= 3
            if parts[2] == "+"
                return asName + " hears talk of a subject close to their heart: " + TopicWords(parts[1]) + "."
            endif
            return asName + " hears talk of a subject they cannot stand: " + TopicWords(parts[1]) + "."
        endif
    endif
    string label = RotM_API.GetTraitLabel(asTrait)
    string who = asName
    if label != ""
        who = asName + ", being " + label + ","
    endif
    return who + " " + TriggerPhrase(asTrigger) + "."
EndFunction

string Function TopicWords(string asTopic) global
    if asTopic == "magic"
        return "magic and spells"
    elseif asTopic == "undead"
        return "the walking dead"
    elseif asTopic == "daedra"
        return "the Daedric princes"
    elseif asTopic == "dragons"
        return "the dragons of the north"
    elseif asTopic == "thalmor"
        return "the Thalmor and their agents"
    elseif asTopic == "nobility"
        return "nobles and their courts"
    elseif asTopic == "drink"
        return "drinking and taverns"
    elseif asTopic == "animals"
        return "animals and beasts"
    endif
    return "something that matters to them"
EndFunction

string Function TriggerPhrase(string asTrigger) global
    if asTrigger == "loot"
        return "eyes the loot the group just picked up"
    elseif asTrigger == "loot_big"
        return "notices how much loot the group just took"
    elseif asTrigger == "sell"
        return "watches the player sell some goods"
    elseif asTrigger == "sell_big"
        return "watches the player make a big sale"
    elseif asTrigger == "buy"
        return "watches the player buy something"
    elseif asTrigger == "buy_inn"
        return "watches the player pay the innkeeper"
    elseif asTrigger == "buy_big"
        return "watches the player spend a lot of gold"
    elseif asTrigger == "buy_cheap"
        return "watches the player buy something cheap"
    elseif asTrigger == "refuse_trade"
        return "has just refused to trade on the player's behalf"
    elseif asTrigger == "leave"
        return "has had enough and is leaving the player's company"
    elseif asTrigger == "leave_crime"
        return "is leaving the player's company over a crime"
    elseif asTrigger == "leave_hurt"
        return "is leaving the player's company after being badly hurt"
    elseif asTrigger == "study_done"
        return "has just finished studying a book"
    elseif asTrigger == "city_enter"
        return "arrives in a settlement with the player"
    elseif asTrigger == "city_enter_night"
        return "arrives in a settlement with the player at night"
    elseif asTrigger == "city_enter_city"
        return "arrives in one of the great cities with the player"
    elseif asTrigger == "city_enter_town"
        return "arrives in a small town with the player"
    elseif asTrigger == "dragon_seen"
        return "has just seen a dragon in the sky"
    elseif asTrigger == "combat_start"
        return "is drawn into a fight"
    elseif asTrigger == "combat_start_hurt"
        return "is drawn into a fight while already wounded"
    elseif asTrigger == "combat_start_strong"
        return "is drawn into a fight against a strong enemy"
    elseif asTrigger == "rest_start"
        return "settles down to rest for a while"
    elseif asTrigger == "gift"
        return "has just been given a gift by the player"
    endif
    return "reacts to what just happened"
EndFunction
