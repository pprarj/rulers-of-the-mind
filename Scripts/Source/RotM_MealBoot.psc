Scriptname RotM_MealBoot extends Quest Hidden
; Rulers of the Mind - Fase 8 - o script DE QUEST do QUST 0x000801: o arranque da
; refeicao do jogador (D040) e o dono do SONO (D041).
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
; O SONO TAMBEM MORA AQUI DESDE D041
; O sono era o ultimo item da Fase 8 preso a alias 0. O evento e de FORM, e o
; contrato do .psc INSTALADO diz que quem registra e quem recebe: `Form.psc` l. 43
; "Registers this form to receive events when the player sleeps and wakes up"
; (funcao `RegisterForSleep` na l. 44), l. 101 "Received when the player sleeps ...
; (after registering)" e o `Event OnSleepStart` na l. 102, e o `Event OnSleepStop`
; na l. 106. O `Quest` herda `Form` (`Quest.psc` l. 1
; `Scriptname Quest extends Form Hidden`), entao este script registra o FORM da
; quest - `Self` - e recebe os dois eventos. A alias nao podia: `Alias.psc` e
; `Scriptname Alias Hidden`, sem extends; e o registro no FORM do jogador nao
; alcancava script nenhum nosso. O fallback `OnSit`/`OnGetUp` que vivia na alias
; SAIU com D041: `Quest.psc` nao declara esses eventos (so os `OnStory*`).
;
; O QUE ELE FAZ, E SO ISSO
;   RotM_Needs.ArmMealAbility()  -> Game.GetPlayer().AddSpell(RotM_MealAbility),
;   idempotente (HasSpell antes; `Actor.psc` l. 53 e 328), com a presenca do
;   plugin conferida ANTES do Game.GetFormFromFile (D019) e a linha observavel
;   `RotM_Needs: mealhook armed ability=0x000803 has=<b> added=<b>`.
;   RotM_Needs.ArmSleepHook(Self) -> Form.RegisterForSleep no FORM da quest, com a
;   linha observavel `RotM_Needs: hooks armed survival=<tag> sleep=<b>`.
;   OnSleepStart/OnSleepStop -> RotM_Needs.HandleSleepStart/HandleSleepStop, que
;   marcam a entrada do evento (`RotM_Needs: sleephook event=start|stop`) e
;   alimentam o MESMO medidor de sono do RotM_Needs.
; Quem classifica o efeito e quem aplica o portao do D039 continua sendo o
; RotM_Needs (HandleMagicEffect), chamado pelo ActiveMagicEffect do MGEF.
;
; O QUE ELE NAO FAZ
; - Nao registra evento de tempo nenhum: nenhum RegisterForUpdate* (G4).
; - Nao trata do gancho de morte: continua no RotM_ExitPlayerAlias (D034/D023).
;
; ASSINATURA, LIDA DO .psc INSTALADO
;   Quest.psc l. 1        Scriptname Quest extends Form Hidden
;   Form.psc l. 44        Function RegisterForSleep() native
;   Form.psc l. 102       Event OnSleepStart(float afSleepStartTime, float afDesiredSleepEndTime)
;   Form.psc l. 106       Event OnSleepStop(bool abInterrupted)
;   (OnInit nao e evento de record: e o init do proprio script, o mesmo que o
;   RotM_ExitPlayerAlias usa em OnInit - medido no c5, `rearm event=oninit`.)

Event OnInit()
    RotM_Needs.ArmMealAbility()
    RotM_Needs.ArmSleepHook(Self)
EndEvent

; D041 - o sono chega ao script do FORM registrado (`Form.psc` l. 101/105), e o form
; registrado e esta quest (`RotM_Needs.ArmSleepHook(Self)`). Estes dois eventos
; alimentam o mesmo medidor: `HandleSleepStart` grava o inicio em dias de jogo e
; `HandleSleepStop` aplica as horas dormidas ao sono dos followers.
Event OnSleepStart(float afSleepStartTime, float afDesiredSleepEndTime)
    RotM_Needs.HandleSleepStart(afSleepStartTime)
EndEvent

Event OnSleepStop(bool abInterrupted)
    RotM_Needs.HandleSleepStop()
EndEvent
