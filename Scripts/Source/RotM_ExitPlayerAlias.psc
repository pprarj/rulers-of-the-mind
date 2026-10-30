Scriptname RotM_ExitPlayerAlias extends ReferenceAlias Hidden
; Rulers of the Mind - receptor do JOGADOR na quest do plugin (D023) e o gancho de morte
; sem refill (D024). As NECESSIDADES nao moram mais aqui: D040 tirou o comer/beber e
; D041 tirou o sono.
;
; POR QUE ESTE SCRIPT EXISTE
; `OnActorKilled` nao e evento do ator: quem entrega e o PO3 Papyrus Extender, e quem se
; registra e uma ALIAS. A alias 0 "Player" da QUST 0x000801 RotM_ExitQuest esta SEMPRE
; cheia (forced ref PlayerRef 0x14), entao nao ha o que preencher no load: o registro vale
; para o follower que existir na hora da morte, recrutado ontem ou agora. Foi assim que o
; `Event OnDeath` do alias 1 e o `RefillAlias` de D023 sairam - o autor recusou depender de
; load ("toda vez que recrutar precisar carregar o save e complicado").
;
; ONDE ELE VIVE
; QUST 0x000801 RotM_ExitQuest do RulersOfTheMind.esl (Start Game Enabled):
;   alias 0 "Player"    forced ref 0x14 -> ESTE script (arma os ganchos e recebe os eventos)
;   alias 1 "Follower"  sem fill data   -> script RotM_Exit (inerte, D024)
; Ate D040 os eventos das necessidades moravam aqui. D040 TIRA o comer/beber: a
; alias 0 foi MEDIDA VAZIA no reteste `fase7-saida-c6` (`quest_running=true` +
; `alias_ref=None`), e evento de referencia so e despachado PELA referencia. A
; refeicao passou para o ActiveMagicEffect do MGEF 0x802 (script RotM_MealEffect),
; dado ao jogador pelo script de quest RotM_MealBoot - nenhum dos dois depende de
; alias. D041 TIRA o sono: ele tambem nao pode morar aqui. O que sobra e o GANCHO DE
; MORTE (OnActorKilled), que nao depende de a alias encher porque o PO3 despacha por
; registro, nao por preenchimento.
;
; ASSINATURA, LIDA DO .psc INSTALADO (nunca de memoria)
; mods\powerofthree's Papyrus Extender\Source\scripts\PO3_Events_Alias.psc:
;   l. 17  Function RegisterForActorKilled(Alias akAlias) global native
;   l. 18  Function UnregisterForActorKilled(Alias akAlias) global native
;   l. 20  Event OnActorKilled(Actor akVictim, Actor akKiller)
; O script que recebe declara o `Event OnActorKilled` e chama o global com `Self`; nao
; precisa herdar de PO3_Events_Alias. Padrao medido no projeto irmao desta arvore
; (`TOTD_PlayerAlias.psc` l. 8-10 e 33).
;
; ASSINATURAS DESTE SCRIPT, tambem lidas do .psc instalado
;   ReferenceAlias.psc l. 401      Event OnPlayerFastTravelEnd(float afTravelGameTimeHours)
;   ReferenceAlias.psc l. 360      Event OnLocationChange(Location akOldLoc, Location akNewLoc)
;   ReferenceAlias.psc l. 405      Event OnPlayerLoadGame()
;   ReferenceAlias.psc l. 204      Event OnCellAttach()
; D040: o `ReferenceAlias.psc` l. 262 `OnMagicEffectApply` (que era o gatilho da
; refeicao aqui) saiu DESTE script. Com a alias vazia o evento nao chega, e se ela
; um dia encher o gatilho do MGEF 0x802 ja existe - manter os dois aplicaria a
; refeicao DUAS vezes.
; D041: o SONO tambem saiu. Ele e evento de FORM (`Form.psc` l. 44 `RegisterForSleep`,
; l. 102 `OnSleepStart`, l. 106 `OnSleepStop`) e o contrato do .psc diz que quem
; recebe e o FORM registrado - a alias nao herda Form (`Alias.psc`: `Scriptname
; Alias Hidden`, sem extends) e o registro no form do jogador nao alcancava este
; script. Dono novo: o script DE QUEST `RotM_MealBoot` (`Quest.psc` l. 1
; `Scriptname Quest extends Form Hidden`), que registra a propria quest. O fallback
; `OnSit`/`OnGetUp` (`ReferenceAlias.psc` l. 340/344) saiu junto: `Quest.psc` nao
; declara esses eventos. Restam aqui a VIAGEM RAPIDA e a TROCA DE LOCAL (caminho do
; tempo de jogo), que ainda dependem de a alias encher - ver D041.
;
; REGISTRO EM TRES PONTOS, E NENHUM DELES E DEPENDENCIA DE LOAD (D034)
; 1. OnInit - start da quest (jogo novo, ou o primeiro load de um save que ainda nao
;    tinha a quest); e o que arma no boot de jogo novo.
; 2. OnPlayerLoadGame - o evento documentado do `ReferenceAlias.psc` l. 405 ("Recebido
;    imediatamente depois de o jogador carregar um save"). NAO CHEGOU a esta alias nas
;    rodadas `fase7-saida-c2` e `-c3`: no MESMO load o log tem `OnPlayerLoadGame` de
;    outras quests com alias do jogador (SkyUI `SKI_ConfigMenuInstance`, `OBodyNGQuest`,
;    SunHelm `_SHMainQuest`, ccBGSSSE001 Fishing) e nada desta alias, sem erro de bind e
;    com este `.pex` contendo o evento. O mecanismo NAO esta provado; o evento fica
;    declarado porque e barato e e o caminho documentado.
; 3. OnCellAttach - `ReferenceAlias.psc` l. 204 ("recebido quando a celula-mae deste
;    objeto e anexada"): evento da REFERENCIA, nao do load, e por isso NAO depende do
;    despacho do load. Chega em todo load (a celula do jogador e anexada de novo) e
;    tambem em troca de celula, entao o `killhook armed` pode sair mais de uma vez por
;    sessao. O registro e IDEMPOTENTE: `RotM_Exit.ArmKillHook` desregistra antes de
;    registrar (`PO3_Events_Alias.psc` l. 18), entao re-armar nao duplica o gancho.
; Cada caminho comeca com `RotM_Exit: rearm event=<oninit|onplayerloadgame|oncellattach>`
; no log: e o que separa "o evento nao chegou a alias" de "chegou e nao gravou".
; Nenhum dos tres PREENCHE alias, e a morte funciona sem load nenhum: o que cada um
; deixa no log e a linha `killhook armed`.
;
; Sem polling: nada de RegisterForUpdate/RegisterForSingleUpdate/RegisterForUpdateGameTime
; (condicao 6 do criterio). O tempo de jogo e lido no instante do EVENTO
; (Utility.GetCurrentGameTime) por RotM_Needs, nunca por tique.

Event OnInit()
    Debug.Trace("RotM_Exit: rearm event=oninit")
    RotM_Exit.ArmKillHook(Self)
EndEvent

Event OnPlayerLoadGame()
    Debug.Trace("RotM_Exit: rearm event=onplayerloadgame")
    RotM_Exit.ArmKillHook(Self)
EndEvent

; D034 - o re-arme que o c3 nao tinha. E evento da REFERENCIA do jogador (ReferenceAlias.psc
; l. 204): chega quando a celula-mae do jogador e anexada, o que todo load refaz.
Event OnCellAttach()
    Debug.Trace("RotM_Exit: rearm event=oncellattach")
    RotM_Exit.ArmKillHook(Self)
EndEvent

Event OnActorKilled(Actor akVictim, Actor akKiller)
    ; ENTRADA do evento (D031): esta linha e o que separa "o gancho nao disparou" de
    ; "o filtro rejeitou". Sem ela a rodada fase7-saida-c1 viu o Kill voltar 200 com o
    ; log vazio e nao pode dizer qual dos dois foi.
    RotM_Exit.TraceKilledIn(akVictim, akKiller)
    RotM_Exit.HandleActorKilled(akVictim, akKiller)
EndEvent

; ---- Fase 8: o tempo de jogo que anda sem evento de necessidade ----
; O SONO nao esta mais aqui: desde D041 ele mora no RotM_MealBoot, junto do arranque
; da refeicao, e o fallback OnSit/OnGetUp saiu com ele (o `Quest` nao declara esses
; eventos). Os dois eventos abaixo continuam sendo de REFERENCIA do jogador e por
; isso ainda dependem de a alias encher - o c6 mediu que ela NAO enche, entao este e
; o resto da divida da alias 0, registrado em D041.
Event OnPlayerFastTravelEnd(float afTravelGameTimeHours)
    RotM_Needs.HandleTimeJump(afTravelGameTimeHours)
EndEvent

Event OnLocationChange(Location akOldLoc, Location akNewLoc)
    RotM_Needs.HandleTimeJump(0.0)
EndEvent
