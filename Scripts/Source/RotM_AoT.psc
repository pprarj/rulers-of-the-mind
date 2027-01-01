Scriptname RotM_AoT Hidden
; Rulers of the Mind - the one script that names Adventurers of Tamriel (Phase 15 E2, D220).
;
; Adventurers of Tamriel is a soft dependency. Its public contract 1.1 (AoT 1.6.0, DEVELOPMENT.md
; "Public contract for other mods (version 1.1)") is a set of Global functions on the script AoT_Api.
; Only this script calls them, and nothing calls this script before IsPresent() answered true
; (RotM_Contract checks it at the top of every entry point), so without the mod no RotM script that
; runs ever links AoT_Api. Every function here is a plain pass-through, except HallNear, which also
; finds the hall from its other floors (Phase 15 E10, D245).
;
; Signatures copied from AoT_Api.psc of AoT 1.6.0 (c57d7cc), recorded in D220:
;   Int ApiVersion()
;   Int HallNear(ObjectReference ref, Float radius = 4096.0)        -1 when no hall is near
;   Int HallCount()                                                 0 without the data (E10)
;   ObjectReference HallDoor(Int hall)                              the street door, or None (E10)
;   Int[] CombatOffers(Int hall)                                    empty when none
;   Int OfferState(Int id)                                          0 gone .. 5 settled
;   Int OfferBand(Int id)                                           0 (F) to 5, -1 unknown
;   Int OfferGold(Int id)                                           -1 unknown
;   Int ClaimOffer(Int id, Actor who)                               0 done or a refusal code
;   Int SettleClaim(Int id, Bool success)                           0 done or a refusal code
;   Int GetAdventurerPoints(Actor a)                                -1 for a non member
;   ObjectReference ClaimSpot(Int id)       the living boss or the relic chest of a claim, or None
;   Location ClaimPlace(Int id)              where a claim takes place, or None (both from Phase 15 E3, D227)
;   Location OfferLocation(Int id)           where a live offer takes place, or None (D255)
; Refusal codes: 1 guild not ready, 2 unknown id or wrong state, 3 not a combat offer, 4 the
; player, 5 None or dead, 6 already claimed, 8 cannot go on, 9 player not a member, 10 the
; player's list did not open.

string Function GetPluginFile() global
    return "AdventurersOfTamriel.esp"
EndFunction

bool Function IsPresent() global
    return Game.IsPluginInstalled(GetPluginFile())
EndFunction

int Function ApiVersion() global
    return AoT_Api.ApiVersion()
EndFunction

; Phase 15 E10 (D245). AoT_Api.HallNear knows only the main cell of a hall (and its street door). The
; rented bed is upstairs and the hall has a lower floor too: two more interior cells, where the API
; answers -1. All three cells of a hall carry the same Location record (read in the hall plugins of
; AoT 1.6.0 and of its later layout), so when the API answers -1 indoors, the hall is the one whose
; Location is the reference's. The street and the main cell never reach the fallback.
int Function HallNear(ObjectReference akRef) global
    int hall = AoT_Api.HallNear(akRef)
    if hall >= 0 || akRef == None || !akRef.IsInInterior()
        return hall
    endif
    Location here = akRef.GetCurrentLocation()
    if here == None
        return -1
    endif
    int n = AoT_Api.HallCount()
    int i = 0
    while i < n
        if HallLocationByDoor(i) == here
            Debug.Trace("RotM_AoT: hall floor hall=" + i + " via=door")
            return i
        endif
        i += 1
    endWhile
    i = 0
    while i < n
        if HallLocationByTable(i) == here
            Debug.Trace("RotM_AoT: hall floor hall=" + i + " via=table")
            return i
        endif
        i += 1
    endWhile
    return -1
EndFunction

; The Location of hall aiHall read through its street door (AoT_Api.HallDoor): the door's destination
; is a reference in the main cell, and that reference carries the hall's Location. No FormID of the
; guild mod is written here. Needs PO3 (GetDoorDestination); None when anything is missing.
Location Function HallLocationByDoor(int aiHall) global
    if !RotM_Exit.IsPo3Present()
        return None
    endif
    ObjectReference street = AoT_Api.HallDoor(aiHall)
    if street == None
        return None
    endif
    ObjectReference inner = PO3_SKSEFunctions.GetDoorDestination(street)
    if inner == None
        return None
    endif
    Location loc = inner.GetCurrentLocation()
    if loc == None
        loc = inner.GetEditorLocation()
    endif
    return loc
EndFunction

; The Location of hall aiHall from the Location records of the guild mod's hall plugins, in the order
; of its halls.json (Whiterun, Markarth, Windhelm, Dawnstar, Riften, Winterhold, Morthal, Solitude,
; Falkreath; three halls per plugin). Two layouts: the published 1.6.0 keeps them in
; AdventurersOfTamriel_Floors1..3.esp, the later one in AdventurersOfTamriel_Halls1..3.esp. A plugin
; that is not installed is skipped before GetFormFromFile, so nothing is logged for it.
Location Function HallLocationByTable(int aiHall) global
    if aiHall < 0 || aiHall > 8
        return None
    endif
    int part = aiHall / 3 + 1
    string plug = "AdventurersOfTamriel_Floors" + part + ".esp"
    if Game.IsPluginInstalled(plug)
        Location loc = Game.GetFormFromFile(TableFloors(aiHall), plug) as Location
        if loc
            return loc
        endif
    endif
    plug = "AdventurersOfTamriel_Halls" + part + ".esp"
    if Game.IsPluginInstalled(plug)
        return Game.GetFormFromFile(TableHalls(aiHall), plug) as Location
    endif
    return None
EndFunction

; AoT 1.6.0, AdventurersOfTamriel_Floors<1..3>.esp, LCTN AoT_HallLocation<city>.
int Function TableFloors(int aiHall) global
    int[] id = new int[9]
    id[0] = 0x800
    id[1] = 0x937
    id[2] = 0xAB1
    id[3] = 0x800
    id[4] = 0x937
    id[5] = 0xA6E
    id[6] = 0x800
    id[7] = 0x97A
    id[8] = 0xAF4
    return id[aiHall]
EndFunction

; Later layout, AdventurersOfTamriel_Halls<1..3>.esp, LCTN AoT_HallLocation<city>.
int Function TableHalls(int aiHall) global
    int[] id = new int[9]
    id[0] = 0x4F8
    id[1] = 0x62D
    id[2] = 0x7A6
    id[3] = 0x4E2
    id[4] = 0x617
    id[5] = 0x74C
    id[6] = 0x528
    id[7] = 0x6A1
    id[8] = 0x81A
    return id[aiHall]
EndFunction

int[] Function CombatOffers(int aiHall) global
    return AoT_Api.CombatOffers(aiHall)
EndFunction

int Function OfferState(int aiId) global
    return AoT_Api.OfferState(aiId)
EndFunction

int Function OfferBand(int aiId) global
    return AoT_Api.OfferBand(aiId)
EndFunction

int Function OfferGold(int aiId) global
    return AoT_Api.OfferGold(aiId)
EndFunction

int Function ClaimOffer(int aiId, Actor akWho) global
    return AoT_Api.ClaimOffer(aiId, akWho)
EndFunction

int Function SettleClaim(int aiId, bool abSuccess) global
    return AoT_Api.SettleClaim(aiId, abSuccess)
EndFunction

int Function GetAdventurerPoints(Actor akActor) global
    return AoT_Api.GetAdventurerPoints(akActor)
EndFunction

ObjectReference Function ClaimSpot(int aiId) global
    return AoT_Api.ClaimSpot(aiId)
EndFunction

Location Function ClaimPlace(int aiId) global
    return AoT_Api.ClaimPlace(aiId)
EndFunction

Location Function OfferLocation(int aiId) global
    return AoT_Api.OfferLocation(aiId)
EndFunction

; Phase 15 E4 (D235): a claimed offer becomes captured (state 3); 0 or a refusal code.
int Function CaptureClaim(int aiId) global
    return AoT_Api.CaptureClaim(aiId)
EndFunction
