Scriptname RotM_MealBoot extends Quest Hidden
; Rulers of the Mind - Fase 8 - o ARRANQUE da refeicao do jogador (D040).
;
; POR QUE ESTE SCRIPT EXISTE
; A refeicao do jogador (comer/beber) precisa de um efeito ativo preso a ele:
; MGEF 0x000802 + SPEL 0x000803 do RulersOfTheMind.esl. Alguem tem de dar essa
; ability ao jogador, e a alias 0 da QUST 0x801 NAO serve - o reteste
; `fase7-saida-c6` MEDIU `quest_running=true` + `alias_ref=None` (a quest roda, a
; alias nao preenche), e o `OnInit` de script de ALIAS nao e um contrato.
; Este e um script DE QUEST: mora no VMAD do proprio QUST 0x000801 e o `OnInit`
; roda quando a quest (Start Game Enabled) comeca, sem depender de alias nenhuma.
; A quest roda: medido no c6.
;
; O QUE ELE FAZ, E SO ISSO
;   RotM_Needs.ArmMealAbility()  -> Game.GetPlayer().AddSpell(RotM_MealAbility),
;   idempotente (HasSpell antes; `Actor.psc` l. 53 e 328), com a presenca do
;   plugin conferida ANTES do Game.GetFormFromFile (D019) e a linha observavel
;   `RotM_Needs: mealhook armed ability=0x000803 has=<b> added=<b>`.
; Quem classifica o efeito e quem aplica o portao do D039 continua sendo o
; RotM_Needs (HandleMagicEffect), chamado pelo ActiveMagicEffect do MGEF.
;
; O QUE ELE NAO FAZ
; - Nao registra evento nenhum: nenhum RegisterForUpdate* (G4).
; - Nao trata do SONO nem do gancho de morte: os dois continuam no
;   RotM_ExitPlayerAlias (D034/D023), intocados por D040.
;
; ASSINATURA, LIDA DO .psc INSTALADO
;   Quest.psc l. 1        Scriptname Quest extends Form Hidden
;   (OnInit nao e evento de record: e o init do proprio script, o mesmo que o
;   RotM_ExitPlayerAlias usa em OnInit - medido no c5, `rearm event=oninit`.)

Event OnInit()
    RotM_Needs.ArmMealAbility()
EndEvent
