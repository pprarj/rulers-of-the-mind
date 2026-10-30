Scriptname RotM_ExitPlayerAlias extends ReferenceAlias Hidden
; Rulers of the Mind - receptor do JOGADOR na quest do plugin (D023) e o gancho de morte
; sem refill (D024).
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
;   alias 0 "Player"    forced ref 0x14 -> ESTE script (arma o gancho e recebe a morte)
;   alias 1 "Follower"  sem fill data   -> script RotM_Exit (inerte, D024)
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
; REGISTRO EM DOIS PONTOS, E NENHUM DELES E DEPENDENCIA DE LOAD
; OnInit (start da quest: jogo novo ou o primeiro load de um save que ainda nao tinha a
; quest) e OnPlayerLoadGame (re-arme; e barato e um registro perdido silenciaria a mesa -
; mesmo padrao do TOTD). Nenhum dos dois PREENCHE alias, e a morte funciona sem load
; nenhum: o que cada um deixa no log e a linha `killhook armed`.
;
; Sem polling: nada de RegisterForUpdate/RegisterForSingleUpdate (condicao 6 do criterio).

Event OnInit()
    RotM_Exit.ArmKillHook(Self)
EndEvent

Event OnPlayerLoadGame()
    RotM_Exit.ArmKillHook(Self)
EndEvent

Event OnActorKilled(Actor akVictim, Actor akKiller)
    ; ENTRADA do evento (D031): esta linha e o que separa "o gancho nao disparou" de
    ; "o filtro rejeitou". Sem ela a rodada fase7-saida-c1 viu o Kill voltar 200 com o
    ; log vazio e nao pode dizer qual dos dois foi.
    RotM_Exit.TraceKilledIn(akVictim, akKiller)
    RotM_Exit.HandleActorKilled(akVictim, akKiller)
EndEvent
