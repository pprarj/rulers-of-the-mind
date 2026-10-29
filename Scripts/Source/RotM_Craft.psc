Scriptname RotM_Craft Hidden
; Rulers of the Mind - Fase 6 E2 - craft proprio (D-7 craft / D-25)
; Fundir (smelt), desmontar (breakdown) e temperar (temper) por RECEITA DO PROJETO,
; nunca pelo menu vanilla (o Papyrus nao controla o menu de craft).
; Dado versionado: rotm-src/Config/RotM_Craft.json v1 - as tabelas abaixo sao o
; espelho em codigo e Dev/Python/rotm_fase6_verify.py exige igualdade item a item.
; Regras medidas nesta fase:
;   - consome exatamente o que a receita declara e entrega exatamente o que ela
;     declara (nada de graca); toda checagem acontece ANTES de qualquer mutacao,
;     entao recusa deixa carteira e inventario intactos;
;   - paga do contador EARNED (D-25; SpendEarnedGoldByStableId, nao SpendGold);
;   - presencial: estacao equivalente na MESMA cell e a distancia <= 1024
;     (GetStationMaxDistance), achada por keyword de mobilia;
;   - gate: RotM_Approval.ShouldActAutonomously - leal com approval <= -50 nao
;     faz craft (D-24);
;   - o traco escolhe o CRITERIO de o que fabricar (D-31), via
;     RotM_Build.GetCriterionMode(polo): value|damage|defense|variety|focus|default.
; Observavel (Papyrus.0.log):
;   RotM_Craft: <stableId> recipe=<id> ok=<0|1> earned=<e> total=<t> motivo=<tag>
; motivo: ok | unknown_recipe | no_actor | approval_low | station_none |
;         station_far | no_material | no_gold | bad_data | no_recipe_available
; Revisao 26 mapa linha 6. Sem polling: so funcao chamada por evento/comando.

; ============================================================
; dado versionado - espelho de Config/RotM_Craft.json v1
; ============================================================

string Function GetCraftFile() global
    return "RulersOfTheMind"
EndFunction

string Function GetSkyrimFile() global
    return "Skyrim.esm"
EndFunction

int Function GetStationMaxDistance() global
    return 1024
EndFunction

int Function GetCellRefScanCap() global
    return 800
EndFunction

int Function GetRecipeCount() global
    return 7
EndFunction

string[] Function GetRecipeIdTable() global
    string[] t = new string[7]
    t[0] = "smelt_iron_ingot"
    t[1] = "smelt_steel_ingot"
    t[2] = "smelt_gold_ingot"
    t[3] = "breakdown_iron_sword"
    t[4] = "breakdown_leather_boots"
    t[5] = "temper_iron_sword_to_steel"
    t[6] = "temper_iron_cuirass_to_steel"
    return t
EndFunction

string[] Function GetRecipeKindTable() global
    string[] t = new string[7]
    t[0] = "smelt"
    t[1] = "smelt"
    t[2] = "smelt"
    t[3] = "breakdown"
    t[4] = "breakdown"
    t[5] = "temper"
    t[6] = "temper"
    return t
EndFunction

string[] Function GetRecipeStationTable() global
    string[] t = new string[7]
    t[0] = "smelter"
    t[1] = "smelter"
    t[2] = "smelter"
    t[3] = "forge"
    t[4] = "tanning"
    t[5] = "grindstone"
    t[6] = "workbench"
    return t
EndFunction

int[] Function GetRecipeFeeTable() global
    int[] t = new int[7]
    t[0] = 3
    t[1] = 4
    t[2] = 8
    t[3] = 4
    t[4] = 2
    t[5] = 10
    t[6] = 12
    return t
EndFunction

int[] Function GetRecipeValueTable() global
    int[] t = new int[7]
    t[0] = 10
    t[1] = 16
    t[2] = 40
    t[3] = 6
    t[4] = 4
    t[5] = 45
    t[6] = 60
    return t
EndFunction

string[] Function GetRecipeTagTable() global
    string[] t = new string[7]
    t[0] = "material"
    t[1] = "material"
    t[2] = "material"
    t[3] = "material"
    t[4] = "material"
    t[5] = "damage"
    t[6] = "defense"
    return t
EndFunction

; Entradas: 10 slots no total (0..9), agrupados por receita em GetInputStartTable.
int[] Function GetInputStartTable() global
    int[] t = new int[7]
    t[0] = 0
    t[1] = 1
    t[2] = 3
    t[3] = 4
    t[4] = 5
    t[5] = 6
    t[6] = 8
    return t
EndFunction

int[] Function GetInputCountTable() global
    int[] t = new int[7]
    t[0] = 1
    t[1] = 2
    t[2] = 1
    t[3] = 1
    t[4] = 1
    t[5] = 2
    t[6] = 2
    return t
EndFunction

; 0 OreIron / 1 Charcoal / 2 OreIron / 3 OreGold / 4 IronSword /
; 5 ArmorLeatherBoots / 6 IronSword / 7 IngotIron / 8 ArmorIronCuirass / 9 IngotSteel
int[] Function GetInputFormIdFlat() global
    int[] t = new int[10]
    t[0] = 0x00071CF3 ; OreIron
    t[1] = 0x00071CF3 ; OreIron
    t[2] = 0x00033760 ; Charcoal
    t[3] = 0x0005ACDE ; OreGold
    t[4] = 0x00012EB7 ; IronSword
    t[5] = 0x00013920 ; ArmorLeatherBoots
    t[6] = 0x00012EB7 ; IronSword
    t[7] = 0x0005ACE4 ; IngotIron
    t[8] = 0x00012E49 ; ArmorIronCuirass
    t[9] = 0x0005ACE5 ; IngotSteel
    return t
EndFunction

int[] Function GetInputQtyFlat() global
    int[] t = new int[10]
    t[0] = 1
    t[1] = 1
    t[2] = 1
    t[3] = 2
    t[4] = 1
    t[5] = 1
    t[6] = 1
    t[7] = 1
    t[8] = 1
    t[9] = 1
    return t
EndFunction

; Saidas: 7 slots (uma por receita).
int[] Function GetOutputFormIdFlat() global
    int[] t = new int[7]
    t[0] = 0x0005ACE4 ; IngotIron
    t[1] = 0x0005ACE5 ; IngotSteel
    t[2] = 0x0005AD9E ; IngotGold
    t[3] = 0x0005ACE4 ; IngotIron
    t[4] = 0x000DB5D2 ; Leather01
    t[5] = 0x00013989 ; SteelSword
    t[6] = 0x00013952 ; ArmorSteelCuirassA
    return t
EndFunction

int[] Function GetOutputQtyFlat() global
    int[] t = new int[7]
    t[0] = 1
    t[1] = 1
    t[2] = 1
    t[3] = 1
    t[4] = 1
    t[5] = 1
    t[6] = 1
    return t
EndFunction

; Estacoes: keywords de mobilia medidas no FURN do Skyrim.esm (ver _esm_verify.json).
int Function GetStationKeywordCount(string station) global
    if station == "grindstone"
        return 1
    elseif station == "smelter" || station == "forge" || station == "tanning" || station == "workbench"
        return 2
    endif
    return 0
EndFunction

int Function GetStationKeywordFormId(string station, int i) global
    if station == "smelter"
        if i == 0
            return 0x000A5CCE ; CraftingSmelter
        elseif i == 1
            return 0x0009C6C3 ; isSmelter
        endif
    elseif station == "forge"
        if i == 0
            return 0x00088105 ; CraftingSmithingForge
        elseif i == 1
            return 0x000CAE0A ; isBlacksmithForge
        endif
    elseif station == "tanning"
        if i == 0
            return 0x0007866A ; CraftingTanningRack
        elseif i == 1
            return 0x000727A0 ; isTanning
        endif
    elseif station == "grindstone"
        if i == 0
            return 0x00088108 ; CraftingSmithingSharpeningWheel
        endif
    elseif station == "workbench"
        if i == 0
            return 0x000ADB78 ; CraftingSmithingArmorTable
        elseif i == 1
            return 0x000D932E ; isBlacksmithWorkbench
        endif
    endif
    return 0
EndFunction

; ============================================================
; leitura do dado por receita
; ============================================================

int Function GetRecipeIndex(string recipeId) global
    if recipeId == ""
        return -1
    endif
    string[] ids = GetRecipeIdTable()
    int i = 0
    while i < ids.Length
        if ids[i] == recipeId
            return i
        endif
        i += 1
    endWhile
    return -1
EndFunction

string Function GetRecipeIdByIndex(int idx) global
    if idx < 0
        return ""
    endif
    string[] ids = GetRecipeIdTable()
    if idx >= ids.Length
        return ""
    endif
    return ids[idx]
EndFunction

string Function GetRecipeKindByIndex(int idx) global
    string[] t = GetRecipeKindTable()
    if idx < 0 || idx >= t.Length
        return ""
    endif
    return t[idx]
EndFunction

string Function GetRecipeStationByIndex(int idx) global
    string[] t = GetRecipeStationTable()
    if idx < 0 || idx >= t.Length
        return ""
    endif
    return t[idx]
EndFunction

int Function GetRecipeFeeByIndex(int idx) global
    int[] t = GetRecipeFeeTable()
    if idx < 0 || idx >= t.Length
        return 0
    endif
    return t[idx]
EndFunction

int Function GetRecipeValueByIndex(int idx) global
    int[] t = GetRecipeValueTable()
    if idx < 0 || idx >= t.Length
        return 0
    endif
    return t[idx]
EndFunction

string Function GetRecipeTagByIndex(int idx) global
    string[] t = GetRecipeTagTable()
    if idx < 0 || idx >= t.Length
        return ""
    endif
    return t[idx]
EndFunction

int Function GetInputStartByIndex(int idx) global
    int[] t = GetInputStartTable()
    if idx < 0 || idx >= t.Length
        return -1
    endif
    return t[idx]
EndFunction

int Function GetInputCountByIndex(int idx) global
    int[] t = GetInputCountTable()
    if idx < 0 || idx >= t.Length
        return 0
    endif
    return t[idx]
EndFunction

int Function GetOutputFormIdByIndex(int idx) global
    int[] t = GetOutputFormIdFlat()
    if idx < 0 || idx >= t.Length
        return 0
    endif
    return t[idx]
EndFunction

int Function GetOutputQtyByIndex(int idx) global
    int[] t = GetOutputQtyFlat()
    if idx < 0 || idx >= t.Length
        return 0
    endif
    return t[idx]
EndFunction

; ============================================================
; ledger de craft por follower (o que ele ja fabricou)
; ============================================================

string Function GetCraftCountKeyPrefix() global
    return "craft_n_"
EndFunction

string Function GetCraftCountKey(string stableId, string recipeId) global
    if stableId == ""
        return ""
    endif
    if recipeId == ""
        return ""
    endif
    return "craft_n_" + stableId + "_" + recipeId
EndFunction

int Function GetCraftCountByStableId(string stableId, string recipeId) global
    string jKey = GetCraftCountKey(stableId, recipeId)
    if jKey == ""
        return 0
    endif
    string jFile = GetCraftFile()
    if !JsonUtil.HasIntValue(jFile, jKey)
        return 0
    endif
    int v = JsonUtil.GetIntValue(jFile, jKey, 0)
    if v < 0
        return 0
    endif
    return v
EndFunction

int Function AddCraftCountByStableId(string stableId, string recipeId) global
    string jKey = GetCraftCountKey(stableId, recipeId)
    if jKey == ""
        return 0
    endif
    int v = GetCraftCountByStableId(stableId, recipeId) + 1
    JsonUtil.SetIntValue(GetCraftFile(), jKey, v)
    return v
EndFunction

int Function GetCraftedRecipeCountByStableId(string stableId) global
    int n = 0
    int i = 0
    int total = GetRecipeCount()
    while i < total
        if GetCraftCountByStableId(stableId, GetRecipeIdByIndex(i)) > 0
            n += 1
        endif
        i += 1
    endWhile
    return n
EndFunction

string Function BuildCraftedJson(string stableId) global
    string out = "["
    bool first = true
    int i = 0
    int total = GetRecipeCount()
    while i < total
        string rid = GetRecipeIdByIndex(i)
        int n = GetCraftCountByStableId(stableId, rid)
        if n > 0
            if !first
                out += ","
            endif
            out += "{\"recipe\":\"" + rid + "\",\"n\":" + n + "}"
            first = false
        endif
        i += 1
    endWhile
    out += "]"
    return out
EndFunction

; Fragmento da secao de craft do painel (Fase 6 E3). So o que e nosso: quantas
; receitas ele ja fabricou e quantas vezes cada uma (D-26: nada do Follower Stats).
string Function BuildCraftSectionJson(Actor akActor) global
    string sid = ""
    if akActor != None
        sid = RotM_Derive.GetStableIdentity(akActor)
    endif
    int total = 0
    if sid != ""
        total = GetCraftedRecipeCountByStableId(sid)
    endif
    return "{\"total\":" + total + ",\"recipes\":" + BuildCraftedJson(sid) + "}"
EndFunction

; ============================================================
; estacao equivalente perto, por keyword de mobilia
; ============================================================

; NUNCA devolve array de tamanho 0 e nunca encolhe o array (D017): em Papyrus
; comparar um array com None lanca "Cannot cast from None to Form[]" e aborta a
; funcao. Slot nulo e pulado por quem consome (BaseHasAnyKeyword).
Form[] Function GetStationKeywords(string station) global
    int n = GetStationKeywordCount(station)
    int size = n
    if size < 1
        size = 1
    endif
    Form[] kws = Utility.CreateFormArray(size)
    int i = 0
    while i < n
        Form f = Game.GetFormFromFile(GetStationKeywordFormId(station, i), GetSkyrimFile())
        if f != None
            kws[i] = f
        endif
        i += 1
    endWhile
    return kws
EndFunction

bool Function BaseHasAnyKeyword(Form akBase, Form[] kws) global
    ; sem "kws == None": comparacao de array com None e o defeito D017
    if akBase == None || kws.Length == 0
        return false
    endif
    int i = 0
    while i < kws.Length
        Keyword k = kws[i] as Keyword
        if k != None && akBase.HasKeyword(k)
            return true
        endif
        i += 1
    endWhile
    return false
EndFunction

; Varre as referencias da cell do ator atras da mobilia da estacao.
; result[0] recebe a distancia da mais proxima (-1.0 quando nao achou).
; O retorno e a referencia mais proxima, MESMO que esteja longe: quem chama
; distingue station_none (None) de station_far (distancia > GetStationMaxDistance).
ObjectReference Function FindNearestStation(Actor akActor, string station, float[] result) global
    ; sem "result != None": o chamador sempre passa array de tamanho 1 (D017)
    if result.Length > 0
        result[0] = -1.0
    endif
    if akActor == None
        return None
    endif
    Cell c = akActor.GetParentCell()
    if c == None
        return None
    endif
    Form[] kws = GetStationKeywords(station)
    if kws.Length == 0
        return None
    endif
    int n = c.GetNumRefs()
    if n > GetCellRefScanCap()
        n = GetCellRefScanCap()
    endif
    ObjectReference best = None
    float bestD = -1.0
    int i = 0
    while i < n
        ObjectReference r = c.GetNthRef(i)
        ObjectReference selfRef = akActor as ObjectReference
        if r != None && r != selfRef
            Form b = r.GetBaseObject()
            if BaseHasAnyKeyword(b, kws)
                float d = r.GetDistance(selfRef)
                if best == None || d < bestD
                    best = r
                    bestD = d
                endif
            endif
        endif
        i += 1
    endWhile
    if best != None && result.Length > 0
        result[0] = bestD
    endif
    return best
EndFunction

; So a checagem presencial, sem craft - usada pelo criterio e pelo painel.
string Function GetCraftRefusalReason(Actor akActor, string recipeId) global
    int idx = GetRecipeIndex(recipeId)
    if idx < 0
        return "unknown_recipe"
    endif
    if akActor == None
        return "no_actor"
    endif
    if !RotM_Approval.ShouldActAutonomously(akActor)
        return "approval_low"
    endif
    float[] out = Utility.CreateFloatArray(1)
    ObjectReference st = FindNearestStation(akActor, GetRecipeStationByIndex(idx), out)
    if st == None
        return "station_none"
    endif
    if out[0] > GetStationMaxDistance()
        return "station_far"
    endif
    return ""
EndFunction

; ============================================================
; trace
; ============================================================

Function TraceCraft(string stableId, string recipeId, int ok, string motivo) global
    string e = "0"
    string t = "0"
    if stableId != ""
        int earned = RotM_Wallet.GetGoldEarnedByStableId(stableId)
        int received = RotM_Wallet.GetGoldReceivedByStableId(stableId)
        e = "" + earned
        t = "" + (earned + received)
    endif
    string okStr = "0"
    if ok == 1
        okStr = "1"
    endif
    if stableId == ""
        stableId = "none"
    endif
    if recipeId == ""
        recipeId = "none"
    endif
    Debug.Trace("RotM_Craft: " + stableId + " recipe=" + recipeId + " ok=" + okStr + " earned=" + e + " total=" + t + " motivo=" + motivo)
EndFunction

; ============================================================
; craft
; ============================================================

bool Function TryCraft(Actor akActor, string recipeId) global
    string sid = ""
    if akActor != None
        sid = RotM_Derive.GetStableIdentity(akActor)
    endif
    int idx = GetRecipeIndex(recipeId)
    if idx < 0
        TraceCraft(sid, recipeId, 0, "unknown_recipe")
        return false
    endif
    if akActor == None || sid == ""
        TraceCraft(sid, recipeId, 0, "no_actor")
        return false
    endif
    if !RotM_Approval.ShouldActAutonomously(akActor)
        TraceCraft(sid, recipeId, 0, "approval_low")
        return false
    endif

    float[] dist = Utility.CreateFloatArray(1)
    ObjectReference st = FindNearestStation(akActor, GetRecipeStationByIndex(idx), dist)
    if st == None
        TraceCraft(sid, recipeId, 0, "station_none")
        return false
    endif
    if dist[0] > GetStationMaxDistance()
        TraceCraft(sid, recipeId, 0, "station_far")
        return false
    endif

    ; materiais: checa TUDO antes de tocar no inventario
    int[] inIds = GetInputFormIdFlat()
    int[] inQty = GetInputQtyFlat()
    int start = GetInputStartByIndex(idx)
    int ins = GetInputCountByIndex(idx)
    int k = 0
    while k < ins
        Form f = Game.GetFormFromFile(inIds[start + k], GetSkyrimFile())
        if f == None
            TraceCraft(sid, recipeId, 0, "bad_data")
            return false
        endif
        if akActor.GetItemCount(f) < inQty[start + k]
            TraceCraft(sid, recipeId, 0, "no_material")
            return false
        endif
        k += 1
    endWhile

    int fee = GetRecipeFeeByIndex(idx)
    if RotM_Wallet.GetGoldEarnedByStableId(sid) < fee
        TraceCraft(sid, recipeId, 0, "no_gold")
        return false
    endif

    ; a partir daqui, mutacao. Tudo ja foi checado, entao nao ha meio-termo.
    RotM_Wallet.SpendEarnedGoldByStableId(sid, fee)
    k = 0
    while k < ins
        Form fin = Game.GetFormFromFile(inIds[start + k], GetSkyrimFile())
        if fin != None
            akActor.RemoveItem(fin, inQty[start + k], true)
        endif
        k += 1
    endWhile
    int[] outIds = GetOutputFormIdFlat()
    int[] outQty = GetOutputQtyFlat()
    Form fout = Game.GetFormFromFile(outIds[idx], GetSkyrimFile())
    if fout != None
        akActor.AddItem(fout, outQty[idx], true)
    endif
    AddCraftCountByStableId(sid, recipeId)

    TraceCraft(sid, recipeId, 1, "ok")
    return true
EndFunction

; Escolha do que fabricar pelo criterio do polo (D-31). Devolve "" quando nao
; ha receita para o criterio.
string Function SelectRecipeForPole(Actor akActor, string pole) global
    string mode = RotM_Build.GetCriterionMode(pole)
    string sid = ""
    if akActor != None
        sid = RotM_Derive.GetStableIdentity(akActor)
    endif
    int total = GetRecipeCount()
    int i = 0
    if mode == "value"
        string bestId = ""
        int bestVal = -1
        while i < total
            int v = GetRecipeValueByIndex(i)
            if v > bestVal
                bestVal = v
                bestId = GetRecipeIdByIndex(i)
            endif
            i += 1
        endWhile
        return bestId
    elseif mode == "damage" || mode == "defense"
        while i < total
            if GetRecipeTagByIndex(i) == mode
                return GetRecipeIdByIndex(i)
            endif
            i += 1
        endWhile
        ; sem receita daquele tag, cai na primeira (defesa do dado)
        if total > 0
            return GetRecipeIdByIndex(0)
        endif
        return ""
    elseif mode == "variety"
        string lowId = ""
        int lowN = -1
        while i < total
            int n = GetCraftCountByStableId(sid, GetRecipeIdByIndex(i))
            if lowN < 0 || n < lowN
                lowN = n
                lowId = GetRecipeIdByIndex(i)
            endif
            i += 1
        endWhile
        return lowId
    elseif mode == "focus"
        string highId = ""
        int highN = -1
        while i < total
            int n2 = GetCraftCountByStableId(sid, GetRecipeIdByIndex(i))
            if n2 > highN
                highN = n2
                highId = GetRecipeIdByIndex(i)
            endif
            i += 1
        endWhile
        return highId
    endif
    if total > 0
        return GetRecipeIdByIndex(0)
    endif
    return ""
EndFunction

; Entrada autonoma: criterio do polo escolhe a receita, TryCraft aplica as regras.
bool Function TryCraftAutonomous(Actor akActor, string pole) global
    string sid = ""
    if akActor != None
        sid = RotM_Derive.GetStableIdentity(akActor)
    endif
    if pole == ""
        TraceCraft(sid, "none", 0, "no_pole")
        return false
    endif
    string rid = SelectRecipeForPole(akActor, pole)
    if rid == ""
        TraceCraft(sid, "none", 0, "no_recipe_available")
        return false
    endif
    return TryCraft(akActor, rid)
EndFunction

; ============================================================
; sonda descartavel de material - nao e producao
; ============================================================
; D?? o material da receita ao ator para isolar a medicao de material do resto.
Function GrantRecipeInputsForTest(Actor akActor, string recipeId) global
    int idx = GetRecipeIndex(recipeId)
    if idx < 0 || akActor == None
        return
    endif
    int[] inIds = GetInputFormIdFlat()
    int[] inQty = GetInputQtyFlat()
    int start = GetInputStartByIndex(idx)
    int ins = GetInputCountByIndex(idx)
    int k = 0
    while k < ins
        Form f = Game.GetFormFromFile(inIds[start + k], GetSkyrimFile())
        if f != None
            akActor.AddItem(f, inQty[start + k], true)
        endif
        k += 1
    endWhile
    Debug.Trace("RotM_Craft: " + RotM_Derive.GetStableIdentity(akActor) + " granted_inputs recipe=" + recipeId)
EndFunction
