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
; The rule (food = Food* family, drink = FoodDamageStaminaRate 0x0010C645) and the
; D039 gate remain in RotM_Needs.HandleMagicEffect: this script only delivers
; the event, with no second owner of the rule.
;
; No polling: no RegisterForUpdate/RegisterForSingleUpdate here (G4).

Event OnEffectStart(Actor akTarget, Actor akCaster)
    if akTarget != None && akTarget != Game.GetPlayer()
        ; C3 E3 (D054): on a follower the same ability only listens for Gold arriving
        ; (ObjectReference-style inventory events: ActiveMagicEffect.psc l. 5 filter, l. 193 event).
        Form gold = RotM_Exit.GetGoldForm()
        if gold != None
            AddInventoryEventFilter(gold)
        endif
        return
    endif
    RotM_Needs.TraceMealEffectStart(akTarget)
EndEvent

Event OnItemAdded(Form akBaseItem, int aiItemCount, ObjectReference akItemReference, ObjectReference akSourceContainer)
    Actor t = GetTargetActor()
    if t == None || t == Game.GetPlayer()
        return
    endif
    RotM_Wallet.HandleGoldAdded(t, aiItemCount, akSourceContainer)
EndEvent

; The event the engine delivers to the active effect when ANY spell is applied
; to the target actor. The classification and the gate stay in RotM_Needs.
Event OnMagicEffectApply(ObjectReference akCaster, MagicEffect akEffect)
    ; D054: a follower carrying the ability must not feed the player's meal meter.
    if GetTargetActor() != Game.GetPlayer()
        return
    endif
    RotM_Needs.HandleMagicEffect(akEffect)
EndEvent
