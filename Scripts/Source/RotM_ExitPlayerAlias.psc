Scriptname RotM_ExitPlayerAlias extends ReferenceAlias Hidden
; Rulers of the Mind - conserto do A-11 (D023) - receptor dos eventos do JOGADOR
; na quest do plugin.
;
; POR QUE ESTE SCRIPT EXISTE
; O `OnDeath` que materializa a carteira na morte (RotM_Exit) precisa de um alias
; APONTANDO o follower. O motor nao tem condicao de "o follower atual" (o sinal
; vanilla esta em RotM_Follower.IsFollower, e condition de alias nao chama
; Papyrus), entao o alias e preenchido por ForceRefTo - e alguem tem de chamar
; ForceRefTo quando a lista de followers muda de sessao: isso e o load.
;
; ONDE ELE VIVE
; QUST 0x000801 RotM_ExitQuest do RulersOfTheMind.esl (Start Game Enabled):
;   alias 0 "Player"    forced ref 0x00000014 -> ESTE script
;   alias 1 "Follower"  ForceRefTo            -> script RotM_Exit (OnDeath)
;
; EVENTOS, MEDIDOS NO .psc INSTALADO (nao de memoria)
; - `OnPlayerLoadGame()` e declarado por `ReferenceAlias.psc` l. 405 (e por
;   `Actor.psc` l. 782); `Quest.psc` NAO o declara - quest sem alias de jogador
;   nao recebe o evento. Medido tambem no projeto irmao desta arvore
;   (Adventurers of Tamriel, `AoT_MissivesAdapter_Player.psc` l. 3-4: "Quest SGE
;   ... does NOT receive OnPlayerLoadGame ... This alias does").
; - `OnInit()` dispara quando o alias enche, no start da quest (jogo novo ou
;   primeiro load de um save que ainda nao tinha a quest).
;
; Sem polling (a fase proibe RegisterForUpdate/RegisterForSingleUpdate). O buraco
; residual - recrutar outro follower depois do load e esse follower morrer antes
; do proximo load - esta declarado no D023; fechar isso pede polling ou um gancho
; de morte do PO3, e e decisao do autor.

Event OnInit()
    RotM_Exit.RefillAlias()
EndEvent

Event OnPlayerLoadGame()
    RotM_Exit.RefillAlias()
EndEvent
