Scriptname RotM_MealEffect extends ActiveMagicEffect Hidden
; Rulers of the Mind - Fase 8 - o RECEPTOR da refeicao do jogador (D040).
;
; POR QUE ESTE SCRIPT EXISTE
; A deteccao de "o jogador comeu/bebeu" morava no `Event OnMagicEffectApply` da
; alias 0 da QUST 0x801 (RotM_ExitPlayerAlias). O reteste `fase7-saida-c6` MEDIU
; essa alias VAZIA - `quest_running=true` + `alias_ref=None`, com `ALFR` no
; PlayerRef e `FNAM 0` - e evento de referencia so e despachado PELA referencia:
; com a alias vazia o evento nunca chegou, e `needs-eat`/`needs-drink` sairiam
; "CRITERIO NAO MEDIU" por canal, nao por codigo.
;
; O CAMINHO QUE ALCANCA O JOGADOR SEM ALIAS (assinatura lida do .psc INSTALADO)
; `Data\Source\Scripts\ActiveMagicEffect.psc`:
;   l. 141   "The following events are received from the actor this effect is attached to:"
;   l. 209-210  Event OnMagicEffectApply(ObjectReference akCaster, MagicEffect akEffect)
;   l. 105      Event OnEffectStart(Actor akTarget, Actor akCaster)
; O ActiveMagicEffect E o efeito ativo e esta preso ao ATOR-alvo; como a ability e
; dada ao jogador por `Actor.AddSpell` (`Actor.psc` l. 53), o alvo e o jogador e os
; eventos do jogador chegam aqui sem alias, sem VMAD de REFR do jogador e sem
; polling.
; `ObjectReference.psc` l. 699 declara o mesmo evento, mas `Actor.psc` (l. 720-795)
; NAO o declara: script preso a um ator so recebe o que a REFERENCIA despacha - a
; mesma armadilha de D035. `ReferenceAlias.psc` l. 262 e o caminho antigo.
;
; ONDE ELE VIVE
; MGEF 0x000802 `RotM_MealEffect` do RulersOfTheMind.esl (archetype Script,
; "Hide in UI"), unico efeito da SPEL 0x000803 `RotM_MealAbility` (tipo Ability,
; efeito constante). Quem da a ability ao jogador e
; `RotM_Needs.Rearm` (OnInit e OnPlayerLoadGame da alias do jogador).
; A regra (comida = familia Food*, bebida = FoodDamageStaminaRate 0x0010C645) e o
; portao do D039 continuam em RotM_Needs.HandleMagicEffect: este script so entrega
; o evento, sem segundo dono da regra.
;
; Sem polling: nenhum RegisterForUpdate/RegisterForSingleUpdate aqui (G4).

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

; O evento que o engine entrega ao efeito ativo quando QUALQUER magia e aplicada
; ao ator-alvo. A classificacao e o portao ficam no RotM_Needs.
Event OnMagicEffectApply(ObjectReference akCaster, MagicEffect akEffect)
    ; D054: a follower carrying the ability must not feed the player's meal meter.
    if GetTargetActor() != Game.GetPlayer()
        return
    endif
    RotM_Needs.HandleMagicEffect(akEffect)
EndEvent
