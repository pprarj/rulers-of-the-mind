Scriptname RotM_Exit extends ReferenceAlias Hidden
; Rulers of the Mind - Fase 7 E1+E2+E3 - saida e devolucao (D-12/D-18/D-19/A-11/D-25)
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
; follower mantem (equipados no modo A/B sem ganancia; todos na dispensa, na morte e no B do
; ganancioso).
;
; O receptor de A-11 e o Event OnDeath no fim do arquivo, ANEXADO ao alias 1
; ("Follower") da QUST 0x000801 RotM_ExitQuest do RulersOfTheMind.esl - quest
; criada no conserto do A-11 (D023), com o alias preenchido por ForceRefTo
; (TrackFollower/RefillAlias, abaixo). Sem esse record o evento nao chega: o
; harness chamava OnFollowerDeath direto, e o criterio item 6 media o CORPO do
; evento e nao o gatilho.
;
; Item de quest: a devolucao NAO move item de quest (GetQuestItemForms, secao
; abaixo). Ele fica com o follower - e o caso que o Papyrus puro nao detecta, e
; por isso o PO3 Papyrus Extender entra como dependencia declarada (fronteira 9).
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
; quest + alias do plugin - o gatilho de A-11 (D023)
; ============================================================
; `Event OnDeath` so chega a script ANEXADO ao ator: `ReferenceAlias.psc` l. 348
; declara o evento, e nao ha `RegisterForDeath` no Papyrus desta instalacao
; (D021). Quem anexa e o alias 1 ("Follower") da quest do plugin:
;
;   RulersOfTheMind.esl, QUST 0x000801 RotM_ExitQuest (Start Game Enabled)
;     alias 0 "Player"    forced ref 0x14, script RotM_ExitPlayerAlias
;     alias 1 "Follower"  ForceRefTo,        script RotM_Exit
;
; O preenchimento e EXPLICITO porque nao ha condicao de engine para "o follower
; atual": o sinal vanilla (IsPlayerTeammate / CurrentFollowerFaction 0x5C84E /
; CurrentHireling 0xBD738) esta em RotM_Follower.IsFollower, e condition de
; alias nao chama Papyrus. RefillAlias() roda no OnInit e no OnPlayerLoadGame do
; alias do jogador (os dois eventos existem: `ReferenceAlias.psc` l. 405); entre
; um load e outro o alias aponta o follower registrado naquele load. O buraco
; residual (recrutar depois do load e morrer antes do proximo) esta declarado no
; D023 e e pergunta de desenho do autor - a fase proibe polling.
string Function GetPluginFile() global
    return "RulersOfTheMind.esl"
EndFunction

; Local ID do QUST no plugin (o mesmo esquema do 0x000800 da keyword, D019).
int Function GetExitQuestFormId() global
    return 0x00000801
EndFunction

int Function GetFollowerAliasId() global
    return 1
EndFunction

bool Function IsPluginPresent() global
    return RotM_Derive.IsPluginPresent(GetPluginFile())
EndFunction

; GetFormFromFile so DEPOIS do IsPluginPresent: com o arquivo ausente ele
; escreve `Error: File "<nome>" does not exist or is not currently loaded` em
; TODA chamada (medido, D019). Sem o plugin: None, e nenhuma linha no log.
Quest Function GetExitQuest() global
    if !IsPluginPresent()
        return None
    endif
    return Game.GetFormFromFile(GetExitQuestFormId(), GetPluginFile()) as Quest
EndFunction

ReferenceAlias Function GetFollowerAlias() global
    Quest q = GetExitQuest()
    if q == None
        return None
    endif
    return q.GetAlias(GetFollowerAliasId()) as ReferenceAlias
EndFunction

; Aponta o alias do follower para akActor (None esvazia). Nao loga no caminho
; normal - a linha sai so quando o alvo MUDA.
Function TrackFollower(Actor akActor) global
    ReferenceAlias ra = GetFollowerAlias()
    if ra == None
        return
    endif
    Actor cur = ra.GetActorReference() as Actor
    if akActor == None
        if cur == None
            return
        endif
        ra.Clear()
        Debug.Trace("RotM_Exit: track cleared")
        return
    endif
    if cur == akActor
        return
    endif
    ra.ForceRefTo(akActor)
    Debug.Trace("RotM_Exit: track sid=" + RotM_Derive.GetStableIdentity(akActor) + " alias=" + GetFollowerAliasId())
EndFunction

; O follower a rastrear: o primeiro de RotM_Follower.GetFollowers (0-2 vanilla,
; estendido a NFF/SFF pelo mesmo sinal vanilla, D-4). Sem follower, None.
Actor Function GetTrackedCandidate() global
    Actor[] fs = RotM_Follower.GetFollowers()
    if fs.Length > 0
        Actor a = fs[0]
        if a != None
            return a
        endif
    endif
    return None
EndFunction

Function RefillAlias() global
    TrackFollower(GetTrackedCandidate())
EndFunction

; Estado do rastreio numa linha, sem mudar nada. E o que o criterio item 6 le
; antes de matar o follower: prova que o alias aponta o ator que vai morrer, e
; nao um follower antigo.
Function TraceTracking() global
    ReferenceAlias ra = GetFollowerAlias()
    if ra == None
        Debug.Trace("RotM_Exit: tracking refused reason=no_alias quest=" + GetExitQuestFormId() + " alias=" + GetFollowerAliasId())
        return
    endif
    Actor a = ra.GetActorReference() as Actor
    string sid = "None"
    if a != None
        sid = RotM_Derive.GetStableIdentity(a)
    endif
    Debug.Trace("RotM_Exit: tracking alias=" + GetFollowerAliasId() + " quest=" + GetExitQuestFormId() + " sid=" + sid)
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

; Stacks nao equipadas E que nao sao item de quest - o que a regra devolve.
; Nao move nada; so conta. Item de quest conta em CountKeptStacks.
int Function CountReturnableStacks(Actor akActor) global
    if akActor == None
        return 0
    endif
    int n = akActor.GetNumItems()
    Form[] questItems = GetQuestItemForms(akActor)
    int c = 0
    int i = 0
    while i < n
        Form f = akActor.GetNthForm(i)
        if f != None
            if !IsFormEquipped(akActor, f) && !IsQuestItemForm(questItems, f)
                c += 1
            endif
        endif
        i += 1
    endWhile
    return c
EndFunction

; Stacks que o follower mantem em A/B sem ganancia: as equipadas mais os quest
; items nao equipados (que a regra nao move).
int Function CountKeptStacks(Actor akActor) global
    if akActor == None
        return 0
    endif
    int n = akActor.GetNumItems()
    Form[] questItems = GetQuestItemForms(akActor)
    int c = 0
    int i = 0
    while i < n
        Form f = akActor.GetNthForm(i)
        if f != None
            if IsFormEquipped(akActor, f) || IsQuestItemForm(questItems, f)
                c += 1
            endif
        endif
        i += 1
    endWhile
    return c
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
; item de quest - PO3 Papyrus Extender (D023, fronteira 9)
; ============================================================
; A devolucao por regra observavel (D-19) NAO move item de quest: ele nao pode
; sair do inventario do jogador por script e voltaria preso na mao errada. O
; teste NAO e `IsQuestItem`: o nativo existe e esta medido em
; PO3_SKSEFunctions.psc l. 655, mas a assinatura e
; IsQuestItem(ObjectReference akRef) - pergunta pelo flag de uma REFERENCIA, e
; um Form dentro de um inventario (Weapon/Armor/MiscObject) nao e referencia.
; O nativo que responde a pergunta certa e
; GetQuestItems(ObjectReference akRef, bool abNoEquipped = false, bool
; abNoFavorited = false) (l. 637): devolve os Forms dos quest items do
; container, uma chamada por operacao, e a comparacao e por Form (D-19).
;
; PO3 e dependencia declarada (fronteira 9). O guarda e SKSE.GetPluginVersion
; (SKSE.psc l. 20) com o nome da DLL, SKSE\Plugins\po3_PapyrusExtender.dll -
; nao ha .esp/.esl do PO3 para Game.GetModByName. Sem PO3 a lista sai vazia, a
; devolucao volta a mover quest item e a linha do return diz
; `questitem=unavailable`: falha visivel, nunca silenciosa.
string Function GetPo3Plugin() global
    return "po3_PapyrusExtender"
EndFunction

bool Function IsPo3Present() global
    return SKSE.GetPluginVersion(GetPo3Plugin()) >= 0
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
; itens - devolve o que NAO esta equipado (D-19)
; ============================================================
; Duas passadas de proposito: mover item durante a leitura invalida os indices de
; GetNthForm (o inventario encolhe no meio do laco). A primeira passada so COLETA os
; Forms; a segunda remove.
; A regra vale para TODO stack do inventario que nao esteja equipado e que NAO seja item
; de quest (o quest item fica com o follower - D023), ouro solto incluido:
; o dinheiro DO follower vive nos dois contadores da carteira (D-25) e sai por
; ReturnReceivedGold, mas se houver Gold no inventario (loot mod, save antigo) ele nao e
; equipamento e volta junto como qualquer peca. `returned` conta stacks de ITEM; `gold`
; conta o ouro dos contadores - as duas grandezas nao se misturam na linha.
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
    Form[] questItems = GetQuestItemForms(akActor)
    Form[] forms = Utility.CreateFormArray(n)
    int count = 0
    int qKept = 0
    int i = 0
    while i < n
        Form f = akActor.GetNthForm(i)
        if f != None
            if IsQuestItemForm(questItems, f)
                ; item de quest fica com o follower (D-19 + D023)
                qKept += 1
            elseif !IsFormEquipped(akActor, f)
                forms[count] = f
                count += 1
            endif
        endif
        i += 1
    endWhile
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
    string qi = "" + qKept
    if !IsPo3Present()
        qi = "unavailable"
    endif
    Debug.Trace("RotM_Exit: return sid=" + sid + " stacks=" + moved + " scanned=" + n + " questitem=" + qi)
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

; Receptor de A-11. Precisa de um ReferenceAlias apontando para o follower (VMAD de uma
; quest do plugin); sem esse record o evento nao chega, e o caminho medido e a chamada
; direta a OnFollowerDeath. O alias e o veiculo certo porque OnDeath e evento do ator: so
; recebe quem esta anexado a ele (script na ref ou alias/efeito ativo), e nao ha
; RegisterForDeath no Papyrus - medido em Actor.psc l. 732 (Event OnDeath) contra as
; funcoes RegisterFor* de Quest/Actor.
Event OnDeath(Actor akKiller)
    Actor dying = GetActorReference() as Actor
    if dying == None
        Debug.Trace("RotM_Exit: refused death reason=no_alias_actor materialized=0 received=0 earned=0")
        return
    endif
    OnFollowerDeath(dying, akKiller)
EndEvent

; ============================================================
; E3 - secao "exit" do painel (D008/D-26)
; ============================================================
; O que o follower devolveria AGORA, por modo. A projecao nao inventa gatilho nem limiar: os
; modos vivos sao a e b (c exige morte; dispensa nao devolve nada por D-18), e "b" so difere
; quando o traco derivado traz Ganancioso. A lista `nonEquipped` e o que o painel mostra e o
; Follower Stats nao tem (D-26) - nenhum campo de vida/magicka/vigor/nivel/skills. Ela lista o
; que a regra DEVOLVERIA: item de quest nao entra (D023), e conta em `kept`.

string Function JsonSafeText(string s) global
    ; nome de item vem do jogo. O payload e JSON montado a mao (RotM_Panel.EscapeJson e
    ; pass-through), entao uma aspa no nome quebraria o quadro inteiro. A caixa NAO se
    ; reconstroi caractere a caractere: GetNthChar le por cache case-insensitive (D018) e
    ; devolveria maiuscula. Nome com aspa vira o rotulo generico; e o unico caso perdido.
    if StringUtil.Find(s, "\"", 0) >= 0
        return "item"
    endif
    return s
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
    int equipped = CountKeptStacks(akActor)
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
            if !IsFormEquipped(akActor, f) && !IsQuestItemForm(questItems, f)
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
    string aMod = BuildExitModeJson(nonEq, received, equipped)
    int bItems = nonEq
    int bGold = received
    int bKept = equipped
    if greedy
        bItems = 0
        bGold = 0
        bKept = keptAll
    endif
    string bMod = BuildExitModeJson(bItems, bGold, bKept)
    string cMod = "{\"materialized\":" + (received + earned) + "}"
    string dMod = BuildExitModeJson(0, 0, keptAll)
    string greedyStr = "false"
    if greedy
        greedyStr = "true"
    endif
    return "{\"greedy\":" + greedyStr + ",\"a\":" + aMod + ",\"b\":" + bMod + ",\"c\":" + cMod + ",\"dispensa\":" + dMod + ",\"nonEquipped\":" + list + "}"
EndFunction

; ============================================================
; traco observavel para o harness (uma linha com tudo que o item le)
; ============================================================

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
    string greedyStr = "false"
    if greedy
        greedyStr = "true"
    endif
    Debug.Trace("RotM_Exit: state " + sid + " greedy=" + greedyStr + " total=" + total + " equipped=" + equipped + " nonEquipped=" + nonEq + " received=" + received + " earned=" + earned + " tag=" + tag)
EndFunction
