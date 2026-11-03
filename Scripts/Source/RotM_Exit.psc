Scriptname RotM_Exit extends ReferenceAlias Hidden
; Rulers of the Mind - Fase 7 E1+E2+E3 - saida e devolucao (D-12/D-18/D-19/A-11/D-25/D024)
;
; E1 - tres modos de saida, mais a dispensa:
;   a        amigavel    devolve todo o `received` e o que NAO esta equipado; mantem o
;                        `earned` e o que esta equipado (D-12 A + D-19).
;   b        desacordo   depende do traco (D-12 B): o ganancioso mantem tudo; os demais
;                        devolvem como o modo A.
;   c        morte       nada e devolvido ao jogador no instante da morte - o jogador
;                        loteia o cadaver e recupera 100%; a carteira materializa no
;                        corpo (A-11, E2) e os dois contadores zeram.
;   dispensa dispensa    D-18: nao devolve NADA. O vinculo nao acabou, entao e ausencia
;                        de saida, nao um quarto modo.
;
; E2 - A-11: o dinheiro da carteira nao esta no inventario, entao a morte tem de
; materializa-lo no cadaver, senao o modo C nao entrega 100%.
;
; E3 - secao "exit" do painel (RotM_Panel.BuildPanelJsonE4): o que o follower devolveria
; agora, por modo, sem repetir campo do Follower Stats (D-26).
;
; G4 - REGRA OBSERVAVEL, NUNCA REGISTRO (D-19): nada aqui guarda procedencia item a item.
; A-10 pedia um registro que cresce com o jogo e erra em silencio quando o item volta pela
; troca; o que existe e a leitura do estado do ator NO INSTANTE DA SAIDA - o que esta
; equipado (GetWornForm/GetEquippedObject/IsEquipped) e o que nao esta. Nenhuma chave nova
; no JsonUtil, nenhuma lista persistida: so os dois contadores da RotM_Wallet (D-25).
;
; Dado versionado: rotm-src/Config/RotM_Exit.json v1. As tabelas abaixo sao o espelho em
; codigo e Dev/Python/rotm_fase7_verify.py cobra a igualdade item a item (D010).
;
; Observavel (Papyrus.0.log), uma linha por saida:
;   RotM_Exit: <sid> mode=<a|b|c|dispensa> returned=<n> gold=<g> kept=<n>
; e, no caminho de morte, mais uma:
;   RotM_Exit: death <sid> materialized=<g> received=0 earned=0
; `returned` = stacks devolvidas ao jogador; `gold` = ouro devolvido; `kept` = stacks que o
; follower mantem (os equipados; no Ganancioso tambem os quest items nao equipados; na
; dispensa, na morte e no B do ganancioso, tudo).
;
; Linhas de apoio do criterio:
;   RotM_Exit: return sid=<sid> greedy=<b> stacks=<m> scanned=<n> questitem=<p> questitemkept=<k>
;   RotM_Exit: killhook armed alias=0 po3=<v>        (re-arme unico: RotM_Needs.Rearm)
;   RotM_Needs: rearm survival=<b> meal=<b> sleep=<b> kill=<b> event=<oninit|onplayerloadgame>
;   RotM_Exit: aliasfill player=<b> follower=<b>                     (C1: as aliases 0 e 1 estao cheias?)
;   RotM_Exit: aliasfill phase=<no_quest|no_alias>                   (D034: sem quest/alias)
;   RotM_Exit: killhook refused reason=<no_alias|no_po3>
; `questitem` = entradas de quest item no inventario; `questitemkept` = quantas FICARAM com o
; follower (equipadas + as que o traco manteve).
;
; GATILHO DA MORTE (D024) - PO3 RegisterForActorKilled, SEM refill e SEM load.
; A alias 0 "Player" da QUST 0x000801 RotM_ExitQuest e cheia pelo forced ref
; PlayerRef 0x14) e o script dela (RotM_ExitPlayerAlias) chama ArmKillHook(Self):
; a partir dai a alias recebe OnActorKilled(victim, killer) de TODA morte do jogo.
; HandleActorKilled pergunta RotM_Follower.IsFollower(victim) e so entao materializa
; a carteira no corpo. Nao ha alias rastreando follower, nao ha ForceRefTo, e
; recrutar depois do load nao exige load nenhum. A assinatura foi lida do .psc
; instalado (PO3_Events_Alias.psc l. 17-20), nunca de memoria.
;
; Item de quest (D024): a devolucao depende do TRACO. O Ganancioso mantem o quest
; item nao equipado (ele entrega e pega a recompensa); os demais devolvem o quest
; item nao equipado junto com o resto. Quem detecta quest item e o PO3
; (GetQuestItemForms, secao abaixo) - o Papyrus puro nao le esse flag. "Desapegado
; nem pega quest item" e fase futura de loot/fala, fora desta.
;
; Sem polling: nada de RegisterForUpdate/RegisterForSingleUpdate (a morte e evento; a saida e
; chamada direta). O `.pex` deste script e o `RotM_ExitPlayerAlias.pex` estao na pasta do mod
; desde o conserto do A-11 (D023), e o VMAD do alias exige os dois.

; ============================================================
; dado versionado - espelho de Config/RotM_Exit.json v1
; ============================================================

string Function GetSkyrimFile() global
    return "Skyrim.esm"
EndFunction

int Function GetModeCount() global
    return 4
EndFunction

string[] Function GetModeIdTable() global
    string[] t = new string[4]
    t[0] = "a"
    t[1] = "b"
    t[2] = "c"
    t[3] = "dispensa"
    return t
EndFunction

string[] Function GetModeLabelTable() global
    string[] t = new string[4]
    t[0] = "amigavel"
    t[1] = "desacordo"
    t[2] = "morte"
    t[3] = "dispensa"
    return t
EndFunction

; o que cada modo devolve de ITEM: non_equipped | by_trait | none
string[] Function GetModeItemsTable() global
    string[] t = new string[4]
    t[0] = "non_equipped"
    t[1] = "by_trait"
    t[2] = "none"
    t[3] = "none"
    return t
EndFunction

; o que cada modo devolve de OURO: received | by_trait | materialize | none
string[] Function GetModeGoldTable() global
    string[] t = new string[4]
    t[0] = "received"
    t[1] = "by_trait"
    t[2] = "materialize"
    t[3] = "none"
    return t
EndFunction

string Function GetModeFriendly() global
    return "a"
EndFunction

string Function GetModeDisagreement() global
    return "b"
EndFunction

string Function GetModeDeath() global
    return "c"
EndFunction

string Function GetModeDismiss() global
    return "dispensa"
EndFunction

; D-12 B: o ganancioso mantem tudo; os demais devolvem.
string Function GetGreedyPole() global
    return "Ganancioso"
EndFunction

; Gold001 = MISC 0x0000000F do Skyrim.esm (medido; ver Config/RotM_Exit.json).
int Function GetGoldFormId() global
    return 0x0000000F
EndFunction

int Function GetSlotFirst() global
    return 30
EndFunction

int Function GetSlotLast() global
    return 43
EndFunction

int Function GetHandLeft() global
    return 0
EndFunction

int Function GetHandRight() global
    return 1
EndFunction

Form Function GetGoldForm() global
    return Game.GetFormFromFile(GetGoldFormId(), GetSkyrimFile())
EndFunction

; ============================================================
; quest + alias do plugin - o alvo do gancho de morte (D023/D024)
; ============================================================
; `OnActorKilled` NAO e evento do ator: quem entrega e o PO3 Papyrus Extender, e quem se
; registra e uma ALIAS (D024). O record nao mudou desde D023:
;
;   RulersOfTheMind.esl, QUST 0x000801 RotM_ExitQuest (Start Game Enabled)
;     alias 0 "Player"    forced ref 0x14, script RotM_ExitPlayerAlias  <- arma o gancho
;     alias 1 "Follower"  sem fill data,    script RotM_Exit            <- inerte (D024)
;
; A alias 0 e cheia pelo forced ref PlayerRef: nao ha o que preencher no load, e o registro
; vale para o follower que existir na hora da morte. Por isso sairam
; RefillAlias/ForceRefTo/TraceTracking de D023. A alias 1 continua no record com a flag
; Optional (C1): sem fill data, uma alias obrigatoria faz o start da quest falhar. O VMAD
; ainda aponta o RotM_Exit nela e o script nao declara `Event OnDeath`, entao ela nao recebe
; nada. Se a aliasfill medir player=false, a alias 1 nao era a causa (ver o MEDIDO da C1).
string Function GetPluginFile() global
    return "RulersOfTheMind.esl"
EndFunction

; Local ID do QUST no plugin (o mesmo esquema do 0x000800 da keyword, D019).
int Function GetExitQuestFormId() global
    return 0x00000801
EndFunction

int Function GetPlayerAliasId() global
    return 0
EndFunction

; Alias 1 do record: continua no .esl e no VMAD, Optional e inerte de proposito (D024).
int Function GetFollowerAliasId() global
    return 1
EndFunction

; ============================================================
; gancho de morte - PO3 RegisterForActorKilled (D024)
; ============================================================
; Assinatura LIDA do .psc instalado, nunca de memoria:
;   mods\powerofthree's Papyrus Extender\Source\scripts\PO3_Events_Alias.psc
;     l. 17  Function RegisterForActorKilled(Alias akAlias) global native
;     l. 18  Function UnregisterForActorKilled(Alias akAlias) global native
;     l. 20  Event OnActorKilled(Actor akVictim, Actor akKiller)
; O registro e GLOBAL e recebe a alias; o evento e despachado para o script anexado a ela
; (RotM_ExitPlayerAlias, que declara o `Event OnActorKilled` e chama este modulo). O padrao -
; registrar com `Self` e declarar o evento no proprio script, sem herdar de PO3_Events_Alias -
; e o medido no projeto irmao desta arvore (`TOTD_PlayerAlias.psc` l. 8-10 e 33).
;
; O registro e refeito pelo re-arme unico (RotM_Needs.Rearm, chamado pelo OnInit e pelo
; OnPlayerLoadGame da alias do jogador). PO3 e dependencia declarada (fronteira 9, D023): sem
; a DLL o gancho nao arma e a linha `killhook refused reason=no_po3` denuncia; nada quebra, a
; morte so nao materializa. Devolve true se o gancho ficou armado.
bool Function ArmKillHook(Alias akAlias) global
    if akAlias == None
        Debug.Trace("RotM_Exit: killhook refused reason=no_alias")
        return false
    endif
    if !IsPo3Present()
        Debug.Trace("RotM_Exit: killhook refused reason=no_po3 declared=" + GetPo3Plugin() + " dll=" + GetPo3Dll())
        return false
    endif
    ; D034: DESREGISTRA antes de registrar. Sem o desregistro cada re-arme poderia somar uma
    ; entrada no co-save do PO3 e o mesmo `death` sairia duas vezes. Desregistrar o que nao
    ; esta registrado e inofensivo. Assinatura em PO3_Events_Alias.psc l. 18.
    PO3_Events_Alias.UnregisterForActorKilled(akAlias)
    PO3_Events_Alias.RegisterForActorKilled(akAlias)
    Debug.Trace("RotM_Exit: killhook armed alias=" + GetPlayerAliasId() + " po3=" + GetPo3Version())
    return true
EndFunction

; ============================================================
; diagnostico da alias do jogador (D034) - chamavel pelo roteiro
; ============================================================
; Responde a pergunta que o `OnPlayerLoadGame` mudo deixou em aberto: a alias 0 esta
; PREENCHIDA com o PlayerRef (`player`)? E a alias 1, que nao tem fill data, ficou vazia
; (`follower`)? O evento de load e despachado PELA referencia do jogador; alias vazia nao
; recebe evento de referencia nenhum. Sem quest ou sem alias no plugin, a linha diz qual dos
; dois faltou, em vez de silencio.
Function TraceAliasFill() global
    Quest q = Game.GetFormFromFile(GetExitQuestFormId(), GetPluginFile()) as Quest
    if q == None
        Debug.Trace("RotM_Exit: aliasfill phase=no_quest")
        return
    endif
    ReferenceAlias a = q.GetAlias(GetPlayerAliasId()) as ReferenceAlias
    if a == None
        Debug.Trace("RotM_Exit: aliasfill phase=no_alias")
        return
    endif
    ObjectReference r = a.GetReference()
    Actor p = Game.GetPlayer()
    bool isPlayer = false
    if r != None && p != None
        isPlayer = (r == p as ObjectReference)
    endif
    bool followerFilled = false
    ReferenceAlias f = q.GetAlias(GetFollowerAliasId()) as ReferenceAlias
    if f != None
        followerFilled = f.GetReference() != None
    endif
    Debug.Trace("RotM_Exit: aliasfill player" + RotM_Panel.LogBool(isPlayer) + " follower" + RotM_Panel.LogBool(followerFilled))
EndFunction

; ============================================================
; leitura do estado do ator na hora da saida (D-19)
; ============================================================
; "Equipado" = o que o ator veste/empunha NESTE instante. Tres leituras, todas do ator:
;   1. IsEquipped(Form) - cobre arma, escudo, tocha e o que mais estiver empunhado;
;   2. GetWornForm(mask) por slot biped (Armor.GetMaskForSlot) - a leitura por slot;
;   3. GetEquippedObject(mao) - o Form da mao esquerda/direita.
; GetEquippedItemId/GetWornItemId NAO entram: devolvem o itemId da INSTANCIA (Actor.psc
; l. 869/880) e nao o Form, entao nao comparam com um Form do inventario - e a comparacao
; de D-19 e por Form.

bool Function IsFormEquipped(Actor akActor, Form akForm) global
    if akActor == None || akForm == None
        return false
    endif
    if akActor.IsEquipped(akForm)
        return true
    endif
    int slot = GetSlotFirst()
    int last = GetSlotLast()
    while slot <= last
        int mask = Armor.GetMaskForSlot(slot)
        if mask != 0
            if akActor.GetWornForm(mask) == akForm
                return true
            endif
        endif
        slot += 1
    endWhile
    if akActor.GetEquippedObject(GetHandLeft()) == akForm
        return true
    endif
    if akActor.GetEquippedObject(GetHandRight()) == akForm
        return true
    endif
    return false
EndFunction

; Stacks no inventario (equipadas + nao equipadas). GetNumItems conta entradas, nao unidades.
int Function CountInventoryStacks(Actor akActor) global
    if akActor == None
        return 0
    endif
    return akActor.GetNumItems()
EndFunction

; Stacks que o follower mantem em A/B sem ganancia: as equipadas.
int Function CountEquippedStacks(Actor akActor) global
    if akActor == None
        return 0
    endif
    int n = akActor.GetNumItems()
    int c = 0
    int i = 0
    while i < n
        Form f = akActor.GetNthForm(i)
        if f != None
            if IsFormEquipped(akActor, f)
                c += 1
            endif
        endif
        i += 1
    endWhile
    return c
EndFunction

; A regra de devolucao, numa funcao so: devolve o stack quando ele NAO esta equipado e
; (nao e quest item OU o traco devolve quest item). Contagem, devolucao e painel chamam
; esta funcao - e o que impede as tres de divergirem (D024).
bool Function IsReturnableForm(Actor akActor, Form akForm, Form[] akQuestItems, bool abGreedy) global
    if akActor == None || akForm == None
        return false
    endif
    ; D053: only playable items come back (the follower's own gear the engine gave it, such as the
    ; vanilla hunting bow, is not the player's), and loose Gold never does: the money of the exit
    ; is the `received` counter alone (D-25), so a returned Gold stack would be paid twice.
    if !akForm.IsPlayable()
        return false
    endif
    if akForm.GetFormID() == GetGoldFormId()
        return false
    endif
    if IsFormEquipped(akActor, akForm)
        return false
    endif
    if IsQuestItemForm(akQuestItems, akForm) && IsQuestItemKeptByTrait(abGreedy)
        return false
    endif
    return true
EndFunction

; Stacks que a regra DEVOLVE. Nao move nada; so conta.
int Function CountReturnableStacks(Actor akActor) global
    if akActor == None
        return 0
    endif
    int n = akActor.GetNumItems()
    Form[] questItems = GetQuestItemForms(akActor)
    bool greedy = IsGreedy(akActor)
    int c = 0
    int i = 0
    while i < n
        if IsReturnableForm(akActor, akActor.GetNthForm(i), questItems, greedy)
            c += 1
        endif
        i += 1
    endWhile
    return c
EndFunction

; Stacks que o follower MANTEM: por construcao e o que a regra nao devolve, entao a soma
; com CountReturnableStacks da o inventario inteiro - nao ha terceiro caso (D024).
int Function CountKeptStacks(Actor akActor) global
    return CountInventoryStacks(akActor) - CountReturnableStacks(akActor)
EndFunction

; ============================================================
; dinheiro - so os dois contadores (D-25); ouro nao se "equipa"
; ============================================================

; Devolve o contador `received` inteiro ao jogador e o zera. O `earned` NAO se toca:
; o follower mantem o que conseguiu sozinho (D-12 A).
int Function ReturnReceivedGoldByStableId(string stableId) global
    if stableId == ""
        return 0
    endif
    int r = RotM_Wallet.GetGoldReceivedByStableId(stableId)
    if r <= 0
        return 0
    endif
    Form gold = GetGoldForm()
    Actor player = Game.GetPlayer()
    if gold == None || player == None
        Debug.Trace("RotM_Exit: refused gold sid=" + stableId + " reason=no_gold_form amount=" + r)
        return 0
    endif
    player.AddItem(gold, r, true)
    RotM_Wallet.SetGoldReceivedByStableId(stableId, 0)
    int e = RotM_Wallet.GetGoldEarnedByStableId(stableId)
    Debug.Trace("RotM_Wallet: " + stableId + " received=0 earned=" + e + " total=" + e + " exit_return-" + r)
    return r
EndFunction

int Function ReturnReceivedGold(Actor akActor) global
    if akActor == None
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return 0
    endif
    return ReturnReceivedGoldByStableId(sid)
EndFunction

; ============================================================
; item de quest - PO3 Papyrus Extender (D023/D024, fronteira 9)
; ============================================================
; A devolucao por regra observavel (D-19) so move quest item quando o TRACO devolve
; (D024): o Ganancioso mantem o quest item nao equipado (ele entrega e pega a recompensa);
; os demais devolvem o quest item nao equipado junto com o resto. Quest item EQUIPADO
; nunca se move - a regra so devolve o que nao esta equipado.
;
; O teste NAO e `IsQuestItem`: o nativo existe e esta medido em PO3_SKSEFunctions.psc
; l. 655, mas a assinatura e IsQuestItem(ObjectReference akRef) - pergunta pelo flag de
; uma REFERENCIA, e um Form dentro de um inventario (Weapon/Armor/MiscObject) nao e
; referencia. O nativo que responde a pergunta certa e
; GetQuestItems(ObjectReference akRef, bool abNoEquipped = false, bool
; abNoFavorited = false) (l. 637): devolve os Forms dos quest items do container, uma
; chamada por operacao, e a comparacao e por Form (D-19).
;
; PO3 e dependencia declarada (fronteira 9). O guarda e SKSE.GetPluginVersion
; (SKSE.psc l. 20) com o nome DECLARADO pela DLL, e NAO o nome do arquivo.
; MEDIDO na Fase 7 (rodada TS-20261029-220104-070b): com o nome do arquivo o
; nativo responde -1 em todo boot, o gancho recusa e a devolucao nunca ve o
; quest item:
;   SKSE GetPluginVersion ["po3_PapyrusExtender"] -> returned:-1
;   RotM_Exit: killhook refused reason=no_po3
; O nome declarado esta no skse64.log de uma sessao que carregou o PO3 (lido do
; log instalado, nunca de memoria):
;   plugin po3_PapyrusExtender.dll (00000001 powerofthree's Papyrus Extender 06050020) loaded correctly
; O .psc instalado do PO3 nao carrega esse nome (ele vive na DLL), entao a prova
; e o log do SKSE, nao o fonte do PO3.
string Function GetPo3Plugin() global
    return "powerofthree's Papyrus Extender"
EndFunction

; Nome do ARQUIVO da DLL. NAO resolve em GetPluginVersion (medido: -1), por isso
; e a segunda tentativa e nunca a primeira: se uma versao futura do SKSE passar a
; casar pelo arquivo, o guarda continua de pe; hoje ela nao muda o veredito.
string Function GetPo3Dll() global
    return "po3_PapyrusExtender"
EndFunction

; Versao do PO3: a maior das duas sondas (declarado, depois arquivo); -1 quando
; nenhuma resolve. O numero tambem vai para a linha `killhook armed po3=<v>`.
int Function GetPo3Version() global
    int v = SKSE.GetPluginVersion(GetPo3Plugin())
    if v < 0
        v = SKSE.GetPluginVersion(GetPo3Dll())
    endif
    return v
EndFunction

bool Function IsPo3Present() global
    return GetPo3Version() >= 0
EndFunction

; Regra do traco (D024), espelhada de Config/RotM_Exit.json ("questItem.keepWhenGreedy").
bool Function IsQuestItemKeptByGreedy() global
    return true
EndFunction

bool Function IsQuestItemKeptByTrait(bool abGreedy) global
    return abGreedy && IsQuestItemKeptByGreedy()
EndFunction

Form[] Function GetQuestItemForms(Actor akActor) global
    Form[] empty = Utility.CreateFormArray(0)
    if akActor == None
        return empty
    endif
    if !IsPo3Present()
        return empty
    endif
    return PO3_SKSEFunctions.GetQuestItems(akActor)
EndFunction

bool Function IsQuestItemForm(Form[] akQuestItems, Form akForm) global
    if akForm == None
        return false
    endif
    int i = 0
    while i < akQuestItems.Length
        if akQuestItems[i] == akForm
            return true
        endif
        i += 1
    endWhile
    return false
EndFunction

; ============================================================
; itens - devolve o que a regra de D-19/D024 devolve
; ============================================================
; Duas passadas de proposito: mover item durante a leitura invalida os indices de
; GetNthForm (o inventario encolhe no meio do laco). A primeira passada so COLETA os
; Forms; a segunda remove.
; O que volta e o que IsReturnableForm responde true: nao equipado E (nao quest item OU o
; traco devolve quest item). Ouro solto incluido: o dinheiro DO follower vive nos dois
; contadores da carteira (D-25) e sai por ReturnReceivedGold, mas se houver Gold no
; inventario (loot mod, save antigo) ele nao e equipamento e volta junto como qualquer peca.
; `returned` conta stacks de ITEM; `gold` conta o ouro dos contadores - as duas grandezas
; nao se misturam na linha.
int Function DoReturnByRule(Actor akActor, ObjectReference akTo) global
    if akActor == None || akTo == None
        return 0
    endif
    int n = akActor.GetNumItems()
    if n <= 0
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    ObjectReference selfRef = akActor as ObjectReference
    if akTo == selfRef
        Debug.Trace("RotM_Exit: refused return sid=" + sid + " reason=same_container")
        return 0
    endif
    bool greedy = IsGreedy(akActor)
    Form[] questItems = GetQuestItemForms(akActor)
    Form[] forms = Utility.CreateFormArray(n)
    int count = 0
    int qPresent = 0
    int qReturned = 0
    int i = 0
    while i < n
        Form f = akActor.GetNthForm(i)
        if f != None
            bool isQ = IsQuestItemForm(questItems, f)
            if isQ
                qPresent += 1
            endif
            if IsReturnableForm(akActor, f, questItems, greedy)
                forms[count] = f
                count += 1
                if isQ
                    qReturned += 1
                endif
            endif
        endif
        i += 1
    endWhile
    int qKept = qPresent - qReturned
    int moved = 0
    i = 0
    while i < count
        Form item = forms[i]
        int units = akActor.GetItemCount(item)
        if units > 0
            akActor.RemoveItem(item, units, true, akTo)
            moved += 1
        endif
        i += 1
    endWhile
    string qi = "" + qPresent
    string qk = "" + qKept
    if !IsPo3Present()
        qi = "unavailable"
        qk = "unavailable"
    endif
    string greedyStr = RotM_Panel.LogBool(greedy)
    Debug.Trace("RotM_Exit: return sid=" + sid + " greedy" + greedyStr + " stacks=" + moved + " scanned=" + n + " questitem=" + qi + " questitemkept=" + qk)
    return moved
EndFunction

; ============================================================
; traco - so o que o modo B pergunta (D-12 B)
; ============================================================

bool Function IsGreedyByPoles(string[] poles) global
    ; sem comparar array com None: em Papyrus isso lanca e aborta a funcao (D016)
    int i = 0
    string greedyPole = GetGreedyPole()
    while i < poles.Length
        if poles[i] == greedyPole
            return true
        endif
        i += 1
    endWhile
    return false
EndFunction

bool Function IsGreedy(Actor akActor) global
    if akActor == None
        return false
    endif
    return IsGreedyByPoles(RotM_Panel.GetPolesForActor(akActor))
EndFunction

; ============================================================
; E1 - os modos
; ============================================================

int Function ExitFriendly(Actor akActor) global
    return DoExit(akActor, GetModeFriendly())
EndFunction

int Function ExitDisagreement(Actor akActor) global
    return DoExit(akActor, GetModeDisagreement())
EndFunction

; D-18: dispensa normal nao devolve nada; ela so registra a ausencia de saida.
int Function ExitDismiss(Actor akActor) global
    return DoExit(akActor, GetModeDismiss())
EndFunction

; Executa o modo e escreve a linha observavel. Devolve o numero de stacks devolvidas.
; Modo c (morte) NAO se executa por aqui: o caminho e OnFollowerDeath, que alem da linha
; de saida materializa a carteira no cadaver (E2).
int Function DoExit(Actor akActor, string asMode) global
    if akActor == None
        Debug.Trace("RotM_Exit: refused mode=" + asMode + " reason=no_actor returned=0 gold=0 kept=0")
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        Debug.Trace("RotM_Exit: refused mode=" + asMode + " reason=no_sid returned=0 gold=0 kept=0")
        return 0
    endif
    if asMode == GetModeDeath()
        ; C so existe pela morte; executar o modo c num ator vivo devolveria 0 de qualquer
        ; forma, mas esconderia a montagem errada por tras de uma linha normal.
        Debug.Trace("RotM_Exit: refused mode=" + asMode + " sid=" + sid + " reason=c_is_death_only returned=0 gold=0 kept=0")
        return 0
    endif
    int returned = 0
    int gold = 0
    int kept = 0
    if asMode == GetModeDismiss()
        ; D-18: nada se move. kept = tudo (o vinculo continua).
        kept = CountInventoryStacks(akActor)
    elseif asMode == GetModeFriendly()
        returned = DoReturnByRule(akActor, Game.GetPlayer())
        gold = ReturnReceivedGoldByStableId(sid)
        kept = CountKeptStacks(akActor)
    elseif asMode == GetModeDisagreement()
        if IsGreedy(akActor)
            ; ganancioso mantem tudo: nenhum item, nenhum ouro
            kept = CountInventoryStacks(akActor)
        else
            returned = DoReturnByRule(akActor, Game.GetPlayer())
            gold = ReturnReceivedGoldByStableId(sid)
            kept = CountKeptStacks(akActor)
        endif
    else
        Debug.Trace("RotM_Exit: refused mode=" + asMode + " sid=" + sid + " reason=unknown_mode returned=0 gold=0 kept=0")
        return 0
    endif
    Debug.Trace("RotM_Exit: " + sid + " mode=" + asMode + " returned=" + returned + " gold=" + gold + " kept=" + kept)
    return returned
EndFunction

; ============================================================
; C3 E2 (D053) - saida por aprovacao e bleedout do protegido
; ============================================================
; Limiar e delta de bleedout sao valores PROVISORIOS do desenho (nenhum numero existia; o
; planejamento confirma ou troca). A saida e A (amigavel) quando a causa da queda nao e hostil
; e B (desacordo) quando e crime ou bleedout. Housecarl (Leal) nunca sai.
int Function GetExitThreshold() global
    return -80
EndFunction

int Function GetBleedoutDelta() global
    return -30
EndFunction

string Function GetBleedoutReason() global
    return "bleedout"
EndFunction

bool Function IsHostileCause(string asReason) global
    return asReason == "crime_gold" || asReason == GetBleedoutReason()
EndFunction

; Encerra o vinculo de verdade. Vanilla: DialogueFollowerScript.DismissFollower(0, 0) (sem fala,
; so a mensagem), que tira o teammate, tira o CurrentHireling e limpa a alias. Fora da alias
; vanilla (slot extra do NFF, animal): teammate off e rank -1 nas duas faccoes, a convencao do
; NFF que RotM_Follower.IsFollower ja le.
Function EndBond(Actor akActor) global
    if akActor == None || akActor == Game.GetPlayer()
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    string via = "fallback"
    Quest q = RotM_Follower.GetDialogueFollowerQuest()
    DialogueFollowerScript dfs = None
    if q != None
        dfs = q as DialogueFollowerScript
    endif
    if dfs != None && dfs.pFollowerAlias != None
        if dfs.pFollowerAlias.GetActorReference() == akActor
            dfs.DismissFollower(0, 0)
            via = "vanilla"
        endif
    endif
    if via == "fallback"
        akActor.SetPlayerTeammate(false)
        Faction cf = RotM_Follower.GetCurrentFollowerFaction()
        if cf != None && akActor.IsInFaction(cf)
            akActor.SetFactionRank(cf, -1)
        endif
        Faction hf = RotM_Follower.GetHirelingFaction()
        if hf != None && akActor.IsInFaction(hf)
            akActor.SetFactionRank(hf, -1)
        endif
    endif
    RotM_Wallet.DisarmLootAbility(akActor)
    Debug.Trace("RotM_Exit: bond ended sid=" + sid + " via=" + via + " stillfollower" + RotM_Panel.LogBool(RotM_Follower.IsFollower(akActor)))
    RotM_Needs.SyncRoster(RotM_Follower.GetFollowers())
EndFunction

; Devolve (modo a ou b) e depois encerra o vinculo. Linha: `RotM_Exit: approval-exit sid=<sid>
; cause=<c> mode=<a|b>`, seguida da linha `mode=` do DoExit e da `bond ended`.
int Function ExitByApproval(Actor akActor, string asReason) global
    if akActor == None
        return 0
    endif
    string mode = GetModeFriendly()
    if IsHostileCause(asReason)
        mode = GetModeDisagreement()
    endif
    Debug.Trace("RotM_Exit: approval-exit sid=" + RotM_Derive.GetStableIdentity(akActor) + " cause=" + asReason + " mode=" + mode)
    int returned = DoExit(akActor, mode)
    EndBond(akActor)
    return returned
EndFunction

; Chamado depois de cada queda de aprovacao de follower (ApplyApprovalDeltaToFollowers e o
; bleedout). `aiApproval` e o valor guardado ja somado.
Function CheckExitByApproval(Actor akActor, int aiApproval, string asReason) global
    if akActor == None || aiApproval > GetExitThreshold()
        return
    endif
    if RotM_Panel.IsHousecarl(akActor)
        Debug.Trace("RotM_Exit: approval-exit blocked sid=" + RotM_Derive.GetStableIdentity(akActor) + " reason=housecarl approval=" + aiApproval)
        return
    endif
    if !RotM_Follower.IsFollower(akActor)
        return
    endif
    ExitByApproval(akActor, asReason)
EndFunction

; D037: follower protegido/essencial em bleedout nao morre; a aprovacao cai e a saida vem
; quando cruza o limiar. Nao protegido nao faz bleedout (morre, A-11). Evento da alias 1.
Function HandleBleedout(Actor akActor) global
    if akActor == None
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    ActorBase ab = akActor.GetActorBase()
    bool prot = ab != None && (ab.IsProtected() || ab.IsEssential())
    bool isF = RotM_Follower.IsFollower(akActor)
    Debug.Trace("RotM_Exit: bleedout sid=" + sid + " protected" + RotM_Panel.LogBool(prot) + " isfollower" + RotM_Panel.LogBool(isF))
    if !prot || !isF
        return
    endif
    int now = RotM_Approval.ModApprovalWithReason(akActor, GetBleedoutDelta(), GetBleedoutReason())
    CheckExitByApproval(akActor, now, GetBleedoutReason())
EndFunction

; Alias 1 ("Follower") recebe o OnEnterBleedout do protegido: a alias e cheia por script com o
; primeiro follower protegido/essencial do grupo (uma so; mais de um exige mais aliases). Chamado
; pelo SyncRoster. Solta a alias quando o ocupante deixou o grupo.
Function TrackFollowers(Actor[] akFollowers) global
    Quest q = Game.GetFormFromFile(GetExitQuestFormId(), GetPluginFile()) as Quest
    if q == None
        return
    endif
    ReferenceAlias fa = q.GetAlias(GetFollowerAliasId()) as ReferenceAlias
    if fa == None
        return
    endif
    Actor cur = fa.GetActorReference()
    int i = 0
    if cur != None
        while i < akFollowers.Length
            if akFollowers[i] == cur
                return
            endif
            i += 1
        endWhile
        fa.Clear()
        Debug.Trace("RotM_Exit: bleedout tracking cleared")
    endif
    i = 0
    while i < akFollowers.Length
        Actor a = akFollowers[i]
        if a != None
            ActorBase ab = a.GetActorBase()
            if ab != None && (ab.IsProtected() || ab.IsEssential())
                fa.ForceRefTo(a)
                Debug.Trace("RotM_Exit: bleedout tracking sid=" + RotM_Derive.GetStableIdentity(a))
                return
            endif
        endif
        i += 1
    endWhile
EndFunction

Event OnEnterBleedout()
    HandleBleedout(GetActorReference())
EndEvent

; ============================================================
; E2 - A-11: a carteira materializa no cadaver
; ============================================================
; `received + earned` viram ouro NO CORPO (o jogador recupera 100% ao lotear, D-12 C) e os
; dois contadores zeram. Sem carteira, nada de ouro e a linha sai com materialized=0.
Function MaterializeOnDeath(Actor akActor) global
    if akActor == None
        Debug.Trace("RotM_Exit: refused death reason=no_actor materialized=0 received=0 earned=0")
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        Debug.Trace("RotM_Exit: refused death reason=no_sid materialized=0 received=0 earned=0")
        return
    endif
    int r = RotM_Wallet.GetGoldReceivedByStableId(sid)
    int e = RotM_Wallet.GetGoldEarnedByStableId(sid)
    int total = r + e
    if total > 0
        Form gold = GetGoldForm()
        if gold != None
            akActor.AddItem(gold, total, true)
        else
            Debug.Trace("RotM_Exit: refused death sid=" + sid + " reason=no_gold_form amount=" + total)
        endif
    endif
    RotM_Wallet.SetGoldReceivedByStableId(sid, 0)
    RotM_Wallet.SetGoldEarnedByStableId(sid, 0)
    int r2 = RotM_Wallet.GetGoldReceivedByStableId(sid)
    int e2 = RotM_Wallet.GetGoldEarnedByStableId(sid)
    Debug.Trace("RotM_Exit: death " + sid + " materialized=" + total + " received=" + r2 + " earned=" + e2)
EndFunction

; Caminho unico da morte. Escreve a linha de saida do modo c (nada devolvido ao jogador
; enquanto vivo: quem recupera e o saque do cadaver) e depois materializa a carteira.
Function OnFollowerDeath(Actor akActor, Actor akKiller) global
    if akActor == None
        Debug.Trace("RotM_Exit: refused death reason=no_actor materialized=0 received=0 earned=0")
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    int keptAll = CountInventoryStacks(akActor)
    Debug.Trace("RotM_Exit: " + sid + " mode=" + GetModeDeath() + " returned=0 gold=0 kept=" + keptAll)
    MaterializeOnDeath(akActor)
EndFunction

; ============================================================
; gatilho de morte - OnActorKilled do PO3 (D024)
; ============================================================
; `OnActorKilled` chega para TODA morte do jogo (bicho, bandido, NPC): o filtro e aqui, e
; nao no registro. `RotM_Follower.IsFollower` e o mesmo sinal vanilla do resto do mod (D-4),
; e nao depende de alias preenchido, de load nem de quem foi recrutado quando. O jogador
; nunca e follower; o guarda dele fica explicito para a carteira do jogador nao ser tocada
; no dia em que isso mudar.
;
; D031 - o que a rodada fase7-saida-c1 mediu e o que mudou aqui.
; O `Actor.Kill` do Farengar voltou HTTP 200 e NENHUMA linha `mode=c`/`death` saiu, e o
; ramo de rejeicao nao escrevia nada: "o evento nao chegou" e "o filtro rejeitou" davam o
; mesmo log (vazio). Duas mudancas, as duas observaveis na proxima rodada:
;   1. DUAS linhas novas por morte: `RotM_Exit: killed victim=<sid> killer=<sid>` na
;      entrada do evento (a alias do jogador) e `RotM_Exit: handle victim=<sid>
;      isfollower... teammate... cfac... crank... hfac... hrank... taken...` na saida do
;      filtro. Sem `killed` o gancho nao disparou; com `killed` e `taken=false` o gatilho
;      chegou e o filtro rejeitou. Nenhuma das duas usa a palavra `death` nem `mode=`,
;      porque o criterio procura a AUSENCIA das duas no controle negativo.
;   2. Cada sinal do vinculo e lido em FUNCAO PROPRIA (uma chamada nativa por funcao).
;      Se uma delas falhar no ator recem-morto, o Papyrus aborta SO aquela funcao e
;      devolve o padrao dela; as outras continuam medindo. Sem essa separacao, uma falha
;      em `IsPlayerTeammate` derrubava `IsFollower` inteira e o filtro rejeitava em
;      silencio - que e uma das duas explicacoes que a rodada nao conseguiu separar.
; O sinal DURAVEL e a membership de faccao (`CurrentFollowerFaction`/`CurrentHireling`):
; ela vive no ator e sobrevive a morte. O piso de rank 0 continua valendo porque o NFF
; marca a faccao e deixa rank -1 ao dispensar (falso-positivo de D-4 fechado de novo).
bool Function ProbeIsFollower(Actor akActor) global
    if akActor == None
        return false
    endif
    return RotM_Follower.IsFollower(akActor)
EndFunction

bool Function ProbeTeammate(Actor akActor) global
    if akActor == None
        return false
    endif
    return akActor.IsPlayerTeammate()
EndFunction

bool Function ProbeInFaction(Actor akActor, Faction akFaction) global
    if akActor == None || akFaction == None
        return false
    endif
    return akActor.IsInFaction(akFaction)
EndFunction

int Function ProbeFactionRank(Actor akActor, Faction akFaction) global
    if akActor == None || akFaction == None
        return -1
    endif
    return akActor.GetFactionRank(akFaction)
EndFunction

bool Function IsKilledFollower(Actor akVictim) global
    if akVictim == None
        return false
    endif
    if akVictim == Game.GetPlayer()
        return false
    endif
    if ProbeIsFollower(akVictim)
        return true
    endif
    ; segunda passada com as sondas isoladas (D031): o sinal que sobrevive a morte
    if ProbeTeammate(akVictim)
        return true
    endif
    Faction cf = RotM_Follower.GetCurrentFollowerFaction()
    if ProbeInFaction(akVictim, cf) && ProbeFactionRank(akVictim, cf) >= 0
        return true
    endif
    Faction hf = RotM_Follower.GetHirelingFaction()
    if ProbeInFaction(akVictim, hf) && ProbeFactionRank(akVictim, hf) >= 0
        return true
    endif
    return false
EndFunction

; Entrada do evento do PO3 - chamada pela alias do jogador, antes do filtro (D031).
Function TraceKilledIn(Actor akVictim, Actor akKiller) global
    string vsid = "None"
    if akVictim != None
        vsid = RotM_Derive.GetStableIdentity(akVictim)
    endif
    string ksid = "None"
    if akKiller != None
        ksid = RotM_Derive.GetStableIdentity(akKiller)
    endif
    Debug.Trace("RotM_Exit: killed victim=" + vsid + " killer=" + ksid)
EndFunction

; Saida do filtro - uma linha por morte com cada sonda e o veredito (D031).
; Cada leitura esta numa funcao propria: a que falhar devolve o padrao dela e a linha sai
; mesmo assim. `taken` e o que `HandleActorKilled` decidiu.
Function TraceHandle(Actor akVictim, bool abTaken) global
    string sid = "None"
    if akVictim != None
        sid = RotM_Derive.GetStableIdentity(akVictim)
    endif
    bool isF = ProbeIsFollower(akVictim)
    bool team = ProbeTeammate(akVictim)
    Faction cf = RotM_Follower.GetCurrentFollowerFaction()
    bool cfac = ProbeInFaction(akVictim, cf)
    int crank = ProbeFactionRank(akVictim, cf)
    Faction hf = RotM_Follower.GetHirelingFaction()
    bool hfac = ProbeInFaction(akVictim, hf)
    int hrank = ProbeFactionRank(akVictim, hf)
    Debug.Trace("RotM_Exit: handle victim=" + sid + " isfollower" + RotM_Panel.LogBool(isF) + " teammate" + RotM_Panel.LogBool(team) + " cfac" + RotM_Panel.LogBool(cfac) + " crank=" + crank + " hfac" + RotM_Panel.LogBool(hfac) + " hrank=" + hrank + " taken" + RotM_Panel.LogBool(abTaken))
EndFunction

; Corpo do evento do PO3 (RotM_ExitPlayerAlias.Event OnActorKilled chama esta funcao).
; Sem aliases, sem polling: quem chama e o motor. O veredito sai no log ANTES do efeito
; (D031): a linha `handle` separa rejeicao de evento ausente, e `mode=c`/`death` continuam
; saindo so quando o filtro aceita.
Function HandleActorKilled(Actor akVictim, Actor akKiller) global
    bool taken = IsKilledFollower(akVictim)
    TraceHandle(akVictim, taken)
    if !taken
        return
    endif
    OnFollowerDeath(akVictim, akKiller)
EndFunction

; ============================================================
; E3 - secao "exit" do painel (D008/D-26)
; ============================================================
; O que o follower devolveria AGORA, por modo. A projecao nao inventa gatilho nem limiar: os
; modos vivos sao a e b (c exige morte; dispensa nao devolve nada por D-18), e "b" so difere
; quando o traco derivado traz Ganancioso. A lista `nonEquipped` e o que o painel mostra e o
; Follower Stats nao tem (D-26) - nenhum campo de vida/magicka/vigor/nivel/skills. Ela usa a
; MESMA IsReturnableForm da devolucao: o quest item so entra na lista quando o traco o
; devolve (D024).

string Function JsonSafeText(string s) global
    ; The name of an item comes from the game and the payload is JSON built by hand: it goes
    ; through the real escape (C2 E3), no longer collapsed to a generic label.
    return RotM_Panel.EscapeJson(s)
EndFunction

string Function BuildExitModeJson(int items, int gold, int kept) global
    return "{\"items\":" + items + ",\"gold\":" + gold + ",\"kept\":" + kept + "}"
EndFunction

string Function EmptyExitSectionJson() global
    return "{\"greedy\":false,\"a\":" + BuildExitModeJson(0, 0, 0) + ",\"b\":" + BuildExitModeJson(0, 0, 0) + ",\"c\":{\"materialized\":0},\"dispensa\":" + BuildExitModeJson(0, 0, 0) + ",\"nonEquipped\":[]}"
EndFunction

string Function BuildExitSectionJson(Actor akActor) global
    if akActor == None
        return EmptyExitSectionJson()
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return EmptyExitSectionJson()
    endif
    bool greedy = IsGreedy(akActor)
    int received = RotM_Wallet.GetGoldReceivedByStableId(sid)
    int earned = RotM_Wallet.GetGoldEarnedByStableId(sid)
    int total = CountInventoryStacks(akActor)
    int keptByRule = CountKeptStacks(akActor)
    int nonEq = CountReturnableStacks(akActor)
    int keptAll = total
    Form[] questItems = GetQuestItemForms(akActor)
    ; lista dos nao equipados, com nome e unidades (o que o quadro mostra)
    Form gold = GetGoldForm()
    string list = "["
    int written = 0
    int i = 0
    while i < total
        Form f = akActor.GetNthForm(i)
        if f != None && f != gold
            if IsReturnableForm(akActor, f, questItems, greedy)
                string nm = f.GetName()
                if nm == ""
                    nm = "item"
                endif
                int units = akActor.GetItemCount(f)
                if written > 0
                    list += ","
                endif
                list += "{\"name\":\"" + JsonSafeText(nm) + "\",\"count\":" + units + "}"
                written += 1
            endif
        endif
        i += 1
    endWhile
    list += "]"
    string aMod = BuildExitModeJson(nonEq, received, keptByRule)
    int bItems = nonEq
    int bGold = received
    int bKept = keptByRule
    if greedy
        bItems = 0
        bGold = 0
        bKept = keptAll
    endif
    string bMod = BuildExitModeJson(bItems, bGold, bKept)
    string cMod = "{\"materialized\":" + (received + earned) + "}"
    string dMod = BuildExitModeJson(0, 0, keptAll)
    string greedyStr = RotM_Panel.JsonBool(greedy)
    return "{\"greedy\"" + greedyStr + ",\"a\":" + aMod + ",\"b\":" + bMod + ",\"c\":" + cMod + ",\"dispensa\":" + dMod + ",\"nonEquipped\":" + list + "}"
EndFunction

; ============================================================
; traco observavel para o harness (uma linha com tudo que o item le)
; ============================================================
; `equipped` conta o que esta vestido/empunhado AGORA; `nonEquipped` conta o que a regra
; DEVOLVERIA (ja com o traco: quest item nao equipado so entra na conta quando o traco o
; devolve). Um quest item mantido pelo Ganancioso nao aparece em nenhum dos dois, entao
; `total` pode ser maior que `equipped + nonEquipped` - e isso que denuncia o caso (D024).

Function TraceExit(Actor akActor, string tag) global
    string sid = "None"
    if akActor != None
        sid = RotM_Derive.GetStableIdentity(akActor)
    endif
    bool greedy = false
    int total = 0
    int equipped = 0
    int nonEq = 0
    int received = 0
    int earned = 0
    if akActor != None
        greedy = IsGreedy(akActor)
        total = CountInventoryStacks(akActor)
        equipped = CountEquippedStacks(akActor)
        nonEq = CountReturnableStacks(akActor)
        received = RotM_Wallet.GetGoldReceived(akActor)
        earned = RotM_Wallet.GetGoldEarned(akActor)
    endif
    string greedyStr = RotM_Panel.LogBool(greedy)
    Debug.Trace("RotM_Exit: state " + sid + " greedy" + greedyStr + " total=" + total + " equipped=" + equipped + " nonEquipped=" + nonEq + " received=" + received + " earned=" + earned + " tag=" + tag)
EndFunction
