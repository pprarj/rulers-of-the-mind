Scriptname RotM_MealEffect extends ActiveMagicEffect Hidden
; Rulers of the Mind - Phase 8 - the RECEIVER of the player's meal (D040).
;
; WHY THIS SCRIPT EXISTS
; Detection of "the player ate/drank" lived in the `Event OnMagicEffectApply` of
; alias 0 of QUST 0x801 (RotM_ExitPlayerAlias). A retest MEASURED
; that alias EMPTY - `quest_running=true` + `alias_ref=None`, with `ALFR` on
; PlayerRef and `FNAM 0` - and a reference event is only dispatched BY the reference:
; with the alias empty the event never arrived, and `needs-eat`/`needs-drink` would come out
; as "criterion did not measure" because of the channel, not the code.
;
; THE PATH THAT REACHES THE PLAYER WITHOUT AN ALIAS (signature read from the INSTALLED .psc)
; `Data\Source\Scripts\ActiveMagicEffect.psc`:
;   l. 141   "The following events are received from the actor this effect is attached to:"
;   l. 209-210  Event OnMagicEffectApply(ObjectReference akCaster, MagicEffect akEffect)
;   l. 105      Event OnEffectStart(Actor akTarget, Actor akCaster)
; The ActiveMagicEffect IS the active effect and is attached to the target ACTOR; since the ability is
; given to the player by `Actor.AddSpell` (`Actor.psc` l. 53), the target is the player and the
; player's events arrive here without an alias, without a player REFR VMAD and without
; polling.
; `ObjectReference.psc` l. 699 declares the same event, but `Actor.psc` (l. 720-795)
; does NOT: a script attached to an actor only receives what the REFERENCE dispatches - the
; same trap as D035. `ReferenceAlias.psc` l. 262 is the old path.
;
; WHERE IT LIVES
; MGEF 0x000802 `RotM_MealEffect` of RulersOfTheMind.esl (archetype Script,
; "Hide in UI"), the only effect of SPEL 0x000803 `RotM_MealAbility` (type Ability,
; constant effect). Whoever gives the ability to the player is
; `RotM_Needs.Rearm` (OnInit and OnPlayerLoadGame of the player alias).
; The rule (food = Food* family, drink = FoodDamageStaminaRate 0x0010C645 or a survival drink,
; D164) and the
; D039 gate remain in RotM_Needs.HandleMagicEffect: this script only delivers
; the event, with no second owner of the rule.
;
; No polling: no RegisterForUpdate/RegisterForSingleUpdate here (G4). The shop trip's bounded
; tick lives on the quest (RotM_MealBoot, D061); this effect only hands over two events:
; the player's location change (shop trigger, D058) and a follower's item arrival (loot record).

; 5b E6 (D073): the target is cached here and no event calls GetTargetActor(). The engine can hand
; an event to an instance whose native object is already gone: the same ability rides on the
; followers (D054). In fase5b the player's effect started once per round, and the error came 0.4 to
; 1.6 s after the player changed cell away from the follower (inferred: the follower's instance lost
; its native object with its OnLocationChange still queued). GetTargetActor() then failed with
; "no native object bound" ([None].RotM_MealEffect.OnLocationChange). Script variables
; survive on the orphaned instance, so the cached target answers and `finished` drops the event.
; A save made before this change keeps an instance without the cache until the ability is given
; again (the event is then ignored); the mod has no public release, so no save in the field has it.
Actor target = None
bool finished = false

Event OnEffectStart(Actor akTarget, Actor akCaster)
    target = akTarget
    finished = false
    if akTarget != None && akTarget != Game.GetPlayer()
        ; C3 E3 (D054): on a follower the same ability listens for items arriving
        ; (ObjectReference-style inventory events: ActiveMagicEffect.psc l. 193 event). Since 5b E3
        ; (D065) without the Gold-only filter: Gold goes to the wallet, the rest to the loot record.
        return
    endif
    RotM_Needs.TraceMealEffectStart(akTarget)
EndEvent

; ActiveMagicEffect.psc l. 110. Marks the instance dead before any late event reaches it.
Event OnEffectFinish(Actor akTarget, Actor akCaster)
    finished = true
    ; Phase 10 E1 (D-42): never leave a follower with the lowered Confidence of a phobia.
    if akTarget != None && akTarget != Game.GetPlayer()
        RotM_Taste.PhobiaOff(akTarget)
    endif
EndEvent

; True when this instance is alive and attached to the player.
bool Function IsLivePlayerEffect()
    if finished || target == None
        return false
    endif
    return target == Game.GetPlayer()
EndFunction

Event OnItemAdded(Form akBaseItem, int aiItemCount, ObjectReference akItemReference, ObjectReference akSourceContainer)
    Actor t = target
    if finished || t == None || t == Game.GetPlayer()
        return
    endif
    ; D209: the exclusion token arrived - this ability leaves the follower at once (the roster
    ; then leaves it out, and it comes back with the next roster sync after the token is gone).
    if akBaseItem != None && akBaseItem == RotM_Derive.GetExclusionToken()
        Debug.Trace("RotM_Follower: excluded by token sid=" + RotM_Derive.GetStableIdentity(t))
        RotM_Wallet.DisarmLootAbility(t)
        return
    endif
    if akBaseItem != None && akBaseItem.GetFormID() == RotM_Exit.GetGoldFormId()
        RotM_Wallet.HandleGoldAdded(t, aiItemCount, akSourceContainer)
        return
    endif
    RotM_Shop.HandleFollowerItemAdded(t, akBaseItem, aiItemCount, akSourceContainer)
EndEvent

; 5b E3 (D058): the shop trigger. ActiveMagicEffect.psc l. 308, received from the target actor.
Event OnLocationChange(Location akOldLoc, Location akNewLoc)
    if !IsLivePlayerEffect()
        return
    endif
    RotM_Shop.HandlePlayerLocationChange(akOldLoc, akNewLoc)
    ; Phase 10 E2b (D098): the source of city_enter / city_enter_night.
    RotM_Talk.HandleLocationChange(akNewLoc)
EndEvent

; The event the engine delivers to the active effect when ANY spell is applied
; to the target actor. The classification and the gate stay in RotM_Needs.
Event OnMagicEffectApply(ObjectReference akCaster, MagicEffect akEffect)
    ; D054: a follower carrying the ability must not feed the player's meal meter.
    if !IsLivePlayerEffect()
        return
    endif
    RotM_Needs.HandleMagicEffect(akEffect)
EndEvent

; Phase 10 E1 (D-42): ActiveMagicEffect.psc l. 288, received from the actor the effect is on.
; Only followers (the ability rides on them, D054); the player's instance is ignored.
Event OnCombatStateChanged(Actor akTarget, int aeCombatState)
    Actor t = target
    if finished || t == None || t == Game.GetPlayer()
        return
    endif
    RotM_Taste.HandleCombat(t, akTarget, aeCombatState)
    ; Phase 10 E2b (D098): the combat start is the source of combat_start / dragon_seen.
    RotM_Talk.HandleCombatStart(t, akTarget, aeCombatState)
EndEvent
