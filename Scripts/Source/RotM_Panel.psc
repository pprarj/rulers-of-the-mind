Scriptname RotM_Panel Hidden
; Rulers of the Mind - Fase 3 E1+E2+E3 - quadro via WebUI do Lodestone (D-27) + secao de traco (D-1/D-22) + gatilho antes de recrutar e omissao Follower Stats (D-26)
; E1: Hidden cria view quando WebUIAvailable, aguarda WebUIIsViewReady,
; chama WebUICall/Show/Hide, registra WebUIRegisterListener para fechar.
; Backend escolhido pelo Lodestone (Prisma UI ou Magelight UI; Meridian UI descontinuado, fronteira 9).
; Sem C++ proprio, so Papyrus via Lodestone.psc WebUI* (1048-1403).
; C2 (D046): o painel TOMA foco (WebUIFocusView) depois que a pagina avisa que desenhou, e o
; devolve ao fechar - sem foco o botao Close nao recebe clique. Isto revoga o "G4: sem tomar foco".
; E2: secao de traco - 2-3 polos nunca mesmo eixo via RotM_Derive (pluginName:localID
; + semente + versao), Housecarl Leal forcado (D-22), keyword RotM_NoPersonality 0x800
; oculta secao, whatItDoes/whereItBites de RotM_Traits.json v1. JSON via WebUICall.
; Acrescenta secao sem refazer E1 - quadro acumula secoes.
; E3: gatilho - falar com ator antes de recrutar (ainda nao IsFollower) abre mesmo
; painel via crosshair/dialogo; omissao quando sem Follower Stats / sem follower
; (mostrar vazio sem crash). Deteccao Follower Stats na abertura do painel
; (A-16) via Game.GetModByName / GetLightModByName / GetFormFromFile /
; IsPluginInstalled sem MCM (sentinela de ausencia: ver HasFollowerStats).
; Fase 6 E3: secao de build e craft (BuildPanelJsonE4) - classe do record do NPC,
; criterio do polo derivado em texto curto, perks planejados com o papel de cada
; um, teto por follower e o que ele fabricou. Nada que o Follower Stats ja mostre
; (D-26): a secao nao repete vida/magicka/vigor/nivel/skills.
; Fase 7 E3: secao "exit" no MESMO BuildPanelJsonE4 (D008: a secao acumula, nao
; refaz) - o que o follower devolveria agora, por modo (RotM_Exit). Tambem sem
; campo do Follower Stats.
; Fase 8 E4: secao "needs" no MESMO BuildPanelJsonE4 (D-13) - fome/sede/sono/estado
; do follower, so quando ha survival instalado (RotM_Needs). Desligado, a secao sai
; {"enabled":false}: vazia, sem numero inventado. Tambem sem campo do Follower Stats
; (D-26) - vida/magicka/vigor/nivel/skills continuam omitidos por ShouldOmitStats.

; ---- constants ----

string Function GetViewId() global
    return "RulersOfTheMind"
EndFunction

string Function GetViewPath() global
    return "RulersOfTheMind/index.html"
EndFunction

string Function GetCloseEvent() global
    return "RotMPanelClose"
EndFunction

string Function GetCloseJs() global
    return "RotMPanelClose"
EndFunction

string Function GetReadyEvent() global
    return "RotMPanelReady"
EndFunction

string Function GetReadyJs() global
    return "RotMPanelReady"
EndFunction

; Lodestone surface 1018000, focus 1022000 (Lodestone.psc, "THE ORDER THAT WORKS").
int Function GetMinLodestoneVersion() global
    return 1022000
EndFunction

string Function GetViewReadyEvent() global
    return "LodestoneWebUIViewReady"
EndFunction

string Function GetLogEvent() global
    return "RotMPanelLog"
EndFunction

string Function GetLogJs() global
    return "RotMPanelLog"
EndFunction

string Function GetKeyPendingJson() global
    return "RotM_panel_pending"
EndFunction

; 1 when the last ContinueOpen that had a payload showed the panel, 0 when it failed, -1 before
; any (reset by ShowPanel). Lets ShowPanel report the result of an open that the
; LodestoneWebUIViewReady handler continued first.
string Function GetKeyOpenResult() global
    return "RotM_panel_openresult"
EndFunction

string Function GetKeyOpenSid() global
    return "RotM_panel_sid"
EndFunction

; ---- E2: trait config ----

string Function GetTraitsVersionKey() global
    return "RotM_traitsVersion"
EndFunction

string Function GetSeedKey() global
    return "RotM_seed"
EndFunction

int Function GetDefaultTraitsVersion() global
    return 1
EndFunction

int Function GetTraitsVersion() global
    if StorageUtil.HasIntValue(None, GetTraitsVersionKey())
        return StorageUtil.GetIntValue(None, GetTraitsVersionKey(), GetDefaultTraitsVersion())
    endif
    return GetDefaultTraitsVersion()
EndFunction

int Function GetSeed() global
    if StorageUtil.HasIntValue(None, GetSeedKey())
        return StorageUtil.GetIntValue(None, GetSeedKey())
    endif
    ; first access: generate and persist the per-save seed in StorageUtil (ObjKey None)
    int s = Utility.RandomInt(1, 2147483647)
    if s == 0
        s = 91011
    endif
    StorageUtil.SetIntValue(None, GetSeedKey(), s)
    if !StorageUtil.HasIntValue(None, GetTraitsVersionKey())
        StorageUtil.SetIntValue(None, GetTraitsVersionKey(), GetDefaultTraitsVersion())
    endif
    return s
EndFunction

Function EnsureSeedAndVersion() global
    if !StorageUtil.HasIntValue(None, GetSeedKey())
        int s = Utility.RandomInt(1, 2147483647)
        if s == 0
            s = 91011
        endif
        StorageUtil.SetIntValue(None, GetSeedKey(), s)
    endif
    if !StorageUtil.HasIntValue(None, GetTraitsVersionKey())
        StorageUtil.SetIntValue(None, GetTraitsVersionKey(), GetDefaultTraitsVersion())
    endif
EndFunction

; Housecarl detection via faction PlayerHousecarlFaction 0x000A2C8D (Skyrim.esm) - A-15/D012.
; A keyword nao marca housecarl: JobHousecarl 0x0002CDBF so existe na Faleen (D011,
; medido), enquanto a faction e exatamente das 8 housecarls vanilla - 5 em Skyrim.esm
; (Whiterun/Solitude/Windhelm/Riften/Markarth) e 3 em HearthFires.esm (Falkreath/
; Hjaalmarch/Pale) - e de mais ninguem, em toda a load order da DEV.
Faction Function GetHousecarlFaction() global
    Form f = Game.GetFormFromFile(0x000A2C8D, "Skyrim.esm")
    return f as Faction
EndFunction

bool Function IsHousecarl(Actor akActor) global
    if akActor == None
        return false
    endif
    Faction fac = GetHousecarlFaction()
    if fac == None
        return false
    endif
    return akActor.IsInFaction(fac)
EndFunction

; whatItDoes / whereItBites lookup - espelho de RotM_Traits.json v1 (10 eixos 20 polos)
; Fonte canonica: rotm-src/Config/RotM_Traits.json ; texto copiado sem alteracao semantica
; ASCII puro - sem acento no literal (Papyrus ascii padrao)
string Function GetWhatItDoes(string poleId) global
    if poleId == "Ganancioso"
        return "loots everything, buys by value, guards what is expensive in a trade, keeps everything on exit"
    elseif poleId == "Desapegado"
        return "gives gifts, sells cheap, hands everything back"
    elseif poleId == "Honrado"
        return "leaves civilian corpses alone, disapproves of theft and murder"
    elseif poleId == "Oportunista"
        return "loots anyone, approves of the scam"
    elseif poleId == "Cauteloso"
        return "picks what protects, within their class; stocks potions and food; brews or buys their own potions"
    elseif poleId == "Temerario"
        return "picks what kills; trades defense for damage"
    elseif poleId == "Orgulhoso"
        return "reacts to orders, to being dismissed and to being passed over for another follower"
    elseif poleId == "Humilde"
        return "tolerates all of that"
    elseif poleId == "Leal"
        return "approval drops slowly and they never leave. Forced pole of a housecarl"
    elseif poleId == "Voluvel"
        return "drops fast, leaves early"
    elseif poleId == "Estudioso"
        return "varies skills; reads books; buys tomes and scrolls; enchants and experiments"
    elseif poleId == "Pratico"
        return "one weapon, for life"
    elseif poleId == "Sociavel"
        return "talks a lot, to the player and among followers"
    elseif poleId == "Arisco"
        return "stays quiet, and is bothered by those who talk too much"
    elseif poleId == "Glutao"
        return "eats and drinks more, complains early, spends on food"
    elseif poleId == "Frugal"
        return "endures, and saves"
    elseif poleId == "Exigente"
        return "only the best: sleeps at an inn, eats and drinks well, wants the best gear - and pays from their own purse"
    elseif poleId == "Flexivel"
        return "adapts to the situation"
    elseif poleId == "Corajoso"
        return "faces whatever is ahead; disapproves of fleeing, bribes and avoided fights"
    elseif poleId == "Covarde"
        return "falls back in a bad fight, keeps distance, hesitates to engage; more likely to leave after a near-death"
    endif
    return ""
EndFunction

; Player-facing English name of a pole (C2 E4). The id stays the internal identifier.
string Function GetPoleLabel(string poleId) global
    if poleId == "Ganancioso"
        return "Greedy"
    elseif poleId == "Desapegado"
        return "Detached"
    elseif poleId == "Honrado"
        return "Honorable"
    elseif poleId == "Oportunista"
        return "Opportunist"
    elseif poleId == "Cauteloso"
        return "Cautious"
    elseif poleId == "Temerario"
        return "Reckless"
    elseif poleId == "Orgulhoso"
        return "Proud"
    elseif poleId == "Humilde"
        return "Humble"
    elseif poleId == "Leal"
        return "Loyal"
    elseif poleId == "Voluvel"
        return "Fickle"
    elseif poleId == "Estudioso"
        return "Studious"
    elseif poleId == "Pratico"
        return "Practical"
    elseif poleId == "Sociavel"
        return "Sociable"
    elseif poleId == "Arisco"
        return "Aloof"
    elseif poleId == "Glutao"
        return "Gluttonous"
    elseif poleId == "Frugal"
        return "Frugal"
    elseif poleId == "Exigente"
        return "Demanding"
    elseif poleId == "Flexivel"
        return "Flexible"
    elseif poleId == "Corajoso"
        return "Brave"
    elseif poleId == "Covarde"
        return "Cowardly"
    endif
    return poleId
EndFunction

string Function GetWhereItBites(string poleId) global
    if poleId == "Ganancioso"
        return "autonomy, exit, trade"
    elseif poleId == "Desapegado"
        return "autonomy, exit"
    elseif poleId == "Honrado"
        return "approval, autonomy"
    elseif poleId == "Oportunista"
        return "approval, autonomy"
    elseif poleId == "Cauteloso"
        return "build, autonomy, needs"
    elseif poleId == "Temerario"
        return "build, autonomy"
    elseif poleId == "Orgulhoso"
        return "approval, trade"
    elseif poleId == "Humilde"
        return "approval"
    elseif poleId == "Leal"
        return "approval, exit"
    elseif poleId == "Voluvel"
        return "approval, exit"
    elseif poleId == "Estudioso"
        return "build, autonomy"
    elseif poleId == "Pratico"
        return "build, autonomy"
    elseif poleId == "Sociavel"
        return "approval between followers, how much they talk"
    elseif poleId == "Arisco"
        return "approval between followers"
    elseif poleId == "Glutao"
        return "needs, purse"
    elseif poleId == "Frugal"
        return "needs, purse"
    elseif poleId == "Exigente"
        return "buying autonomy, needs, approval"
    elseif poleId == "Flexivel"
        return "autonomy, needs"
    elseif poleId == "Corajoso"
        return "autonomy, approval, build"
    elseif poleId == "Covarde"
        return "autonomy, exit, build"
    endif
    return ""
EndFunction

; ---- E2: JSON helpers (sem JsonUtil write - construcao manual) ----

; Real JSON string escape (C2 E3, D047): backslash, quote, \n \r \t, and every other control
; character (below 0x20) becomes a space. Text from the game (actor, item and perk names)
; goes through here. A string with nothing to escape is returned untouched.
; The text is NEVER rebuilt character by character: GetNthChar/Substring answer from a
; case-insensitive cache (D018), so the only splices are at the characters that need escaping.
; Residual risk, declared: a name that holds a quote or a backslash is spliced with Substring
; and may come back with a different letter case.
string Function ReplaceAll(string s, string needle, string repl) global
    int at = StringUtil.Find(s, needle, 0)
    if at < 0
        return s
    endif
    int nlen = StringUtil.GetLength(needle)
    string out = ""
    int from = 0
    while at >= 0
        out += StringUtil.Substring(s, from, at - from) + repl
        from = at + nlen
        at = StringUtil.Find(s, needle, from)
    endWhile
    return out + StringUtil.Substring(s, from, 0)
EndFunction

bool Function HasControlChar(string s) global
    int n = StringUtil.GetLength(s)
    int i = 0
    while i < n
        if StringUtil.AsOrd(StringUtil.GetNthChar(s, i)) < 32
            return true
        endif
        i += 1
    endWhile
    return false
EndFunction

string Function EscapeJson(string s) global
    if s == ""
        return s
    endif
    string out = ReplaceAll(s, "\\", "\\\\")
    out = ReplaceAll(out, "\"", "\\\"")
    out = ReplaceAll(out, "\n", "\\n")
    out = ReplaceAll(out, StringUtil.AsChar(13), "\\r")
    out = ReplaceAll(out, "\t", "\\t")
    if HasControlChar(out)
        int c = 1
        while c < 32
            out = ReplaceAll(out, StringUtil.AsChar(c), " ")
            c += 1
        endWhile
    endif
    return out
EndFunction

; Build traits JSON array fragment: [{"id":"Leal","whatItDoes":"...","whereItBites":"..."},...]
string Function BuildTraitsJson(string[] poles) global
    ; sem "poles == None": comparacao de array com None e o defeito D017
    if poles.Length == 0
        return "[]"
    endif
    string out = "["
    int i = 0
    while i < poles.Length
        string pid = poles[i]
        string what = EscapeJson(GetWhatItDoes(pid))
        string where = EscapeJson(GetWhereItBites(pid))
        out += "{\"id\":\"" + pid + "\",\"label\":\"" + EscapeJson(GetPoleLabel(pid)) + "\",\"whatItDoes\":\"" + what + "\",\"whereItBites\":\"" + where + "\"}"
        if i < poles.Length - 1
            out += ","
        endif
        i += 1
    endWhile
    out += "]"
    return out
EndFunction

; Resolve allowed/forbidden por RotM_Profiles.json v1 (0 perfis hoje - fallback vazio)
; Leitura futura: JsonUtil PathMembers em arquivo RulersOfTheMind_Profiles se existir
; "Sem filtro" e UM elemento "" (RotM_Derive.FilterNone), nunca array de tamanho 0 (D017).
string[] Function GetAllowedFor(string stableId) global
    return RotM_Derive.FilterNone()
EndFunction

string[] Function GetForbiddenFor(string stableId) global
    return RotM_Derive.FilterNone()
EndFunction

; Derive polos para ator usando RotM_Derive + seed + versao + housecarl + keyword
string[] Function GetPolesForActor(Actor akActor) global
    if akActor == None
        return Utility.CreateStringArray(0)
    endif
    if RotM_Derive.HasNoPersonality(akActor)
        return Utility.CreateStringArray(0)
    endif
    EnsureSeedAndVersion()
    int seed = GetSeed()
    int ver = GetTraitsVersion()
    bool isH = IsHousecarl(akActor)
    string sid = RotM_Derive.GetStableIdentity(akActor)
    string[] allowed = GetAllowedFor(sid)
    string[] forbidden = GetForbiddenFor(sid)
    return RotM_Derive.DeriveForActor(akActor, seed, ver, isH, allowed, forbidden)
EndFunction

; Build JSON completo do painel (titulo + secao de traco). Cada exibicao rele versao e semente.
string Function BuildPanelJson(Actor akActor, string titleOverride, string subtitleOverride) global
    string title = "Rulers of the Mind"
    if titleOverride != ""
        title = titleOverride
    endif
    string subtitle = "--"
    if subtitleOverride != ""
        subtitle = subtitleOverride
    elseif akActor != None
        string nm = akActor.GetDisplayName()
        if nm == ""
            ActorBase ab = akActor.GetActorBase()
            if ab
                nm = ab.GetName()
            endif
        endif
        if nm != ""
            subtitle = nm
        endif
    endif

    string stableId = ""
    string fidHex = "0x00000000"
    bool isH = false
    bool hasNoPers = false
    string[] poles = Utility.CreateStringArray(0)
    if akActor != None
        stableId = RotM_Derive.GetStableIdentity(akActor)
        fidHex = stableId
        isH = IsHousecarl(akActor)
        hasNoPers = RotM_Derive.HasNoPersonality(akActor)
        if !hasNoPers
            poles = GetPolesForActor(akActor)
        endif
    endif

    string traitsJson = BuildTraitsJson(poles)
    string stableEsc = EscapeJson(stableId)
    string titleEsc = EscapeJson(title)
    string subtitleEsc = EscapeJson(subtitle)

    string isHStr = JsonBool(isH)
    string noPersStr = JsonBool(hasNoPers)
    int ver = GetTraitsVersion()
    int seed = GetSeed()

    ; traitsHidden true quando keyword presente -> secao oculta
    string hiddenStr = JsonBool(hasNoPers)

    string json = "{\"title\":\"" + titleEsc + "\",\"subtitle\":\"" + subtitleEsc + "\",\"stableId\":\"" + stableEsc + "\",\"fid\":\"" + fidHex + "\",\"isHousecarl\"" + isHStr + ",\"hasNoPersonality\"" + noPersStr + ",\"traitsHidden\"" + hiddenStr + ",\"traitsVersion\":" + ver + ",\"seed\":" + seed + ",\"traits\":" + traitsJson + "}"
    return json
EndFunction

; Show panel para ator - atalho que constroi JSON e chama ShowPanel
bool Function ShowTraitsPanel(Actor akActor, string titleOverride, string subtitleOverride) global
    string json = BuildPanelJson(akActor, titleOverride, subtitleOverride)
    LogMsg("ShowTraitsPanel stableId=" + RotM_Derive.GetStableIdentity(akActor) + " isHousecarl=" + IsHousecarl(akActor) + " hasNoPers=" + RotM_Derive.HasNoPersonality(akActor) + " jsonLen=" + StringUtil.GetLength(json))
    return ShowPanel(json)
EndFunction

; ==== Fase 3 E3 - gatilho antes de recrutar + omissao Follower Stats (D-26/A-16) ====
; Gatilho: falar com ator ainda nao IsFollower abre mesmo painel com secao de traco.
; Omissao: na abertura do painel detecta Follower Stats via GetModByName /
; GetLightModByName / GetFormFromFile / IsPluginInstalled (sem MCM). Havendo,
; omite vida/magicka/vigor/nivel/skills -
; campos duplicados (Revisao 1); onde dado dele e contexto para dado nosso, fica.
; Sem follower (akActor==None) mostra vazio sem crash; sem Follower Stats mostra tudo.

string[] Function GetFollowerStatsCandidates() global
    string[] a = new string[4]
    a[0] = "FollowerStats.esp"
    a[1] = "Follower Stats.esp"
    a[2] = "FollowerStats.esl"
    a[3] = "Follower Stats.esl"
    return a
EndFunction

; Deteccao de plugin presente, com o teste de sentinela certo nos QUATRO
; caminhos. MEDIDO no reteste-c2 (2026-10-29): com o FollowerStats.esp FORA do
; perfil, o log dizia
;   HasFollowerStats true via GetLightModByName FollowerStats.esp idx=65535
; - o GetLightModByName devolve 65535 (0xFFFF) para plugin ausente, e o codigo
; antigo testava `lidx != -1`: o sentinela passava como "presente" e
; hasFollowerStats/omitStats saiam TRUE. O GetModByName devolve 255 (0xFF).
; O teste de indice e RotM_Derive.IsFullModIndexValid/IsLightModIndexValid:
; faixa [0, contagem), que cobre 255, 65535, -1 e qualquer outro sentinela.
; O GetFormFromFile e o unico dos quatro que escreve Error: no log quando o
; arquivo falta (Error: File "<nome>" does not exist or is not currently
; loaded - foi o defeito do HasNoPersonality), por isso ele so roda depois que
; um dos tres caminhos que NAO logam confirmou a presenca; ali ele confirma a
; FormID 0x000800 do plugin e nao muda o veredito.
bool Function HasFollowerStats() global
    string[] cands = GetFollowerStatsCandidates()
    int i = 0
    while i < cands.Length
        string cand = cands[i]
        if cand != ""
            bool present = false
            string via = ""
            int idx = Game.GetModByName(cand)
            if RotM_Derive.IsFullModIndexValid(idx)
                present = true
                via = "GetModByName idx=" + idx
            endif
            if !present
                int lidx = Game.GetLightModByName(cand)
                if RotM_Derive.IsLightModIndexValid(lidx)
                    present = true
                    via = "GetLightModByName idx=" + lidx
                endif
            endif
            if !present
                if Game.IsPluginInstalled(cand)
                    present = true
                    via = "IsPluginInstalled"
                endif
            endif
            if present
                Form f = Game.GetFormFromFile(0x00000800, cand)
                if f != None
                    via = via + " form=0x00000800"
                endif
                LogMsg("HasFollowerStats true via " + via + " " + cand)
                return true
            endif
        endif
        i += 1
    endWhile
    LogMsg("HasFollowerStats false")
    return false
EndFunction

bool Function ShouldOmitStats() global
    return HasFollowerStats()
EndFunction

; Leitura de actor value segura (None -> 0.0)
float Function GetAVSafe(Actor akActor, string avName) global
    if akActor == None
        return 0.0
    endif
    return akActor.GetActorValue(avName)
EndFunction

int Function GetLevelSafe(Actor akActor) global
    if akActor == None
        return 0
    endif
    return akActor.GetLevel()
EndFunction

; Monta fragmento stats JSON; quando omit==true retorna omit marker sem valores
; Forma: {"omit":true} ou {"omit":false,"health":..,"magicka":..,"stamina":..,"level":..,"empty":bool}
string Function BuildStatsJson(Actor akActor, bool omit) global
    if akActor == None
        if omit
            return "{\"omit\":true,\"empty\":true}"
        endif
        return "{\"omit\":false,\"empty\":true,\"health\":0,\"magicka\":0,\"stamina\":0,\"level\":0}"
    endif
    if omit
        return "{\"omit\":true,\"empty\":false}"
    endif
    float h = GetAVSafe(akActor, "Health")
    float m = GetAVSafe(akActor, "Magicka")
    float s = GetAVSafe(akActor, "Stamina")
    int lvl = GetLevelSafe(akActor)
    return "{\"omit\":false,\"empty\":false,\"health\":" + h + ",\"magicka\":" + m + ",\"stamina\":" + s + ",\"level\":" + lvl + "}"
EndFunction

; ============================================================
; token booleano - UM dono para o payload e outro para o log
; ============================================================
; MEDIDO na rodada TS-20261029-220104-070b: quando o valor concatenado e um Bool, o
; Papyrus NAO escreve `true`/`false` - escreve `TRUE` (verdadeiro) e `False` (falso), e o
; JSON sai invalido para JSON.parse:
;   RotM_Exit: state ... greedy=TRUE ...                  (linha de traco)
;   "isHousecarl":False ... "hasFollowerStats":False ...  (payload do painel)
;
; MEDIDO na rodada fase7-saida-c1 (TS-20261029-233625-e763 e TS-20261030-002817-81b3): o
; conserto anterior (Substring de "true"/"false") NAO segurou a caixa - `available=TRUE`,
; `hasStats=False` e `"isHousecarl":False` continuaram saindo, e o MESMO payload trouxe
; `"exit":{"greedy":false` e `{"omit":false,...}` minusculos. O `.psc` INSTALADO explica
; (`Data\Scripts\Source\StringUtil.psc` l. 3-13): a string do Papyrus e BSFixedString num
; cache CASE-INSENSITIVE e "qual versao e usada depende de qual foi encontrada primeiro";
; GetNthChar/AsChar/Substring devolvem BSFixedString e caem no mesmo cache. Ou seja:
; palavra curta que o motor ja internou (o Bool vira TRUE/False) volta com a caixa DELE.
;
; A solucao (D031) e o que o MESMO payload prova: a cadeia cuja caixa e a do fonte e o
; literal LONGO que mais ninguem interna (`{"omit":false,...}` e
; `"needs":{"enabled":true,...}` saem minusculos). Por isso o token sai como FRAGMENTO
; literal com o separador junto - nunca a palavra solta, nunca remontado por Substring
; (o retorno de Substring e BSFixedString e cai no mesmo cache). `JsonBool` serve o
; payload (`"chave"` + `:true`), `LogBool` serve a linha de traco (`greedy` + `=true`).
; Payload e log ficam com o MESMO token; numero (1/0) nao se usa porque o criterio e o
; painel casam `true`/`false` e porque a secao `needs` ja sai por literal.
string Function JsonBool(bool abValue) global
    if abValue
        return ":true"
    endif
    return ":false"
EndFunction

string Function LogBool(bool abValue) global
    if abValue
        return "=true"
    endif
    return "=false"
EndFunction

; BuildPanelJson estendido com omissao/stats/empty e hasFollowerStats.
; Reusa BuildPanelJson base e injeta chaves adicionais antes do '}' final.
string Function BuildPanelJsonE3(Actor akActor, string titleOverride, string subtitleOverride) global
    string baseJson = BuildPanelJson(akActor, titleOverride, subtitleOverride)
    bool hasStats = HasFollowerStats()
    bool omit = hasStats
    string hasStr = JsonBool(hasStats)
    string omitStr = JsonBool(omit)
    bool empty = (akActor == None)
    string emptyStr = JsonBool(empty)
    string statsFrag = BuildStatsJson(akActor, omit)
    ; injeta antes do } final: , "hasFollowerStats":bool,"omitStats":bool,"empty":bool,"stats":{...}
    int len = StringUtil.GetLength(baseJson)
    string inner = StringUtil.Substring(baseJson, 0, len - 1)
    string ext = inner + ",\"hasFollowerStats\"" + hasStr + ",\"omitStats\"" + omitStr + ",\"empty\"" + emptyStr + ",\"stats\":" + statsFrag + "}"
    LogMsg("BuildPanelJsonE3 ak" + LogBool(empty) + " hasStats" + LogBool(hasStats) + " omit" + LogBool(omit))
    return ext
EndFunction

; ==== Fase 6 E3 - secao de build e craft no painel (D-16/D-26) ====
; Acrescenta a secao SEM refazer E1/E2/E3. O que o Follower Stats ja mostra
; (vida, magicka, vigor, nivel, skills) continua omitido por ShouldOmitStats;
; a secao nova traz so o que e nosso: classe (do record), criterio do polo em
; texto curto, perks planejados com o papel de cada um, teto, e o que o follower
; fabricou (RotM_Craft). Nenhum campo duplicado do vizinho (D-26).
string Function BuildPanelJsonE4(Actor akActor, string titleOverride, string subtitleOverride) global
    string baseJson = BuildPanelJsonE3(akActor, titleOverride, subtitleOverride)
    string buildFrag = RotM_Build.BuildSectionJson(akActor)
    string craftFrag = RotM_Craft.BuildCraftSectionJson(akActor)
    string exitFrag = RotM_Exit.BuildExitSectionJson(akActor)
    ; Fase 8 E4 (D-13/D008): necessidades. Sem survival a secao sai {"enabled":false} e
    ; nenhum numero de fome/sede/sono e calculado (o modulo esta inerte).
    string needsFrag = RotM_Needs.BuildNeedsSectionJson(akActor)
    int len = StringUtil.GetLength(baseJson)
    string inner = StringUtil.Substring(baseJson, 0, len - 1)
    string ext = inner + ",\"build\":" + buildFrag + ",\"craft\":" + craftFrag + ",\"exit\":" + exitFrag + ",\"needs\":" + needsFrag + "}"
    LogMsg("BuildPanelJsonE4 jsonLen=" + StringUtil.GetLength(ext))
    return ext
EndFunction

; Gatilho principal: abrir painel para ator (None mostra vazio sem crash).
; Usado por hotkey/comando do Lodestone e por dialogo/ativacao antes de recrutar.
bool Function TryOpenForActor(Actor akActor) global
    string name = "None"
    if akActor
        name = akActor.GetDisplayName()
        if name == ""
            ActorBase ab = akActor.GetActorBase()
            if ab
                name = ab.GetName()
            endif
        endif
    endif
    bool hasStats = HasFollowerStats()
    LogMsg("TryOpenForActor ak=" + name + " hasStats" + LogBool(hasStats))
    string openSid = "none"
    if akActor != None
        openSid = RotM_Derive.GetStableIdentity(akActor)
    endif
    StorageUtil.SetStringValue(None, GetKeyOpenSid(), openSid)
    string payload = BuildPanelJsonE4(akActor, "", "")
    bool ok = ShowPanel(payload)
    string okStr = LogBool(ok)
    LogMsg("TryOpenForActor result ok" + okStr + " ak=" + name)
    return ok
EndFunction

bool Function TryOpenForCrosshair() global
    ObjectReference refr = Game.GetCurrentCrosshairRef()
    Actor ak = refr as Actor
    string kind = "None"
    if ak
        kind = "Actor"
    elseif refr
        kind = "Ref"
    endif
    LogMsg("TryOpenForCrosshair kind=" + kind)
    return TryOpenForActor(ak)
EndFunction

bool Function TryOpenForDialogue(Actor akSpeaker) global
    string name = "None"
    if akSpeaker
        name = akSpeaker.GetDisplayName()
    endif
    LogMsg("TryOpenForDialogue speaker=" + name)
    return TryOpenForActor(akSpeaker)
EndFunction

; C3 E0 (D051). The INFO fragment (TIF__RotM_OpenPanel) runs while the Dialogue Menu is still
; open, so it does NOT open the panel itself: it sends this mod event, and the player alias
; (RotM_ExitPlayerAlias.OnOpenForDialogue) waits for the menu to close and then calls
; TryOpenForDialogue. Weak evidence only that a view can be shown over the Dialogue Menu
; (inference, not measured): waiting is the cautious order.
string Function GetDialogueEvent() global
    return "RotM_OpenForDialogue"
EndFunction

Function RequestOpenForDialogue(Actor akSpeaker) global
    string name = "None"
    if akSpeaker
        name = akSpeaker.GetDisplayName()
    endif
    int handle = ModEvent.Create(GetDialogueEvent())
    if handle
        ModEvent.PushForm(handle, akSpeaker)
        bool sent = ModEvent.Send(handle)
        LogMsg("RequestOpenForDialogue speaker=" + name + " sent" + LogBool(sent))
    else
        LogMsg("RequestOpenForDialogue speaker=" + name + " ModEvent.Create failed")
    endif
EndFunction

Function TraceTrigger(Actor akActor, string tag) global
    string name = "None"
    if akActor
        name = akActor.GetDisplayName()
        if name == ""
            ActorBase ab = akActor.GetActorBase()
            if ab
                name = ab.GetName()
            endif
        endif
    endif
    bool hasStats = HasFollowerStats()
    LogMsg("TraceTrigger tag=" + tag + " ak=" + name + " hasStats" + LogBool(hasStats))
    bool ok = TryOpenForActor(akActor)
    string okStr = LogBool(ok)
    LogMsg("TraceTrigger result ok" + okStr + " tag=" + tag)
EndFunction

; ---- helpers ----

bool Function IsAvailable() global
    return Lodestone.WebUIAvailable()
EndFunction

string Function GetBackendName() global
    return Lodestone.WebUIGetBackend()
EndFunction

int Function GetViewState() global
    return Lodestone.WebUIGetViewState(GetViewId())
EndFunction

bool Function IsReadyGlobal() global
    return Lodestone.WebUIIsViewReady(GetViewId())
EndFunction

bool Function IsVisibleGlobal() global
    return Lodestone.WebUIIsViewVisible(GetViewId())
EndFunction

Function LogMsg(string msg) global
    string backend = Lodestone.WebUIGetBackend()
    int viewState = Lodestone.WebUIGetViewState(GetViewId())
    bool avail = Lodestone.WebUIAvailable()
    Debug.Trace("RotM_Panel: " + msg + " backend=" + backend + " viewState=" + viewState + " available" + LogBool(avail))
EndFunction

; ---- open / ready / focus / close (C2 E2, D046) ----
; Open is a chain across events, because the view is built on the game thread and the page only
; runs once it is shown:
;   ShowPanel          create the view; if it is already ready, ContinueOpen right away
;   LodestoneWebUIViewReady (received by RotM_ExitPlayerAlias) -> ContinueOpen
;   ContinueOpen       register the page listeners, WebUICall the payload, WebUIShow
;   RotMPanelReady     the PAGE says it drew (only proof it is our page, not an error page)
;                      -> OnPageReady -> WebUIFocusView
;   RotMPanelClose     the page's Close button -> ClosePanel: release focus, hide
; Returns true when the open was accepted (the panel is on screen only after ContinueOpen).
bool Function ShowPanel(string json) global
    if !Lodestone.WebUIAvailable()
        LogMsg("ShowPanel skipped - no backend")
        return false
    endif
    int ver = Lodestone.GetVersion()
    if ver < GetMinLodestoneVersion()
        LogMsg("ShowPanel skipped - Lodestone too old version=" + ver + " need=" + GetMinLodestoneVersion())
        return false
    endif
    string viewId = GetViewId()
    StorageUtil.SetIntValue(None, GetKeyOpenResult(), -1)
    StorageUtil.SetStringValue(None, GetKeyPendingJson(), json)
    bool created = Lodestone.WebUICreateView(viewId, GetViewPath())
    LogMsg("WebUICreateView id=" + viewId + " path=" + GetViewPath() + " accepted" + LogBool(created))
    if !created
        return false
    endif
    bool ready = Lodestone.WebUIIsViewReady(viewId)
    LogMsg("open id=" + StorageUtil.GetStringValue(None, GetKeyOpenSid(), "none") + " ready" + LogBool(ready))
    if ready
        bool continued = ContinueOpen()
        if !continued
            ; The view-ready handler took the pending payload first and may still be in the middle
            ; of it (Papyrus interleaves the two threads at native calls). Stored result: 1 done,
            ; 2 taken and in progress, -1 taken before it could mark itself, 0 failed. Only a
            ; recorded failure (0) is false.
            int stored = StorageUtil.GetIntValue(None, GetKeyOpenResult(), -1)
            LogMsg("ShowPanel continued elsewhere result=" + stored)
            return stored != 0
        endif
        return true
    endif
    return true
EndFunction

; Called when the view is ready: from ShowPanel (view already built) or from the
; LodestoneWebUIViewReady handler. A second call with nothing pending does nothing.
bool Function ContinueOpen() global
    string viewId = GetViewId()
    string json = StorageUtil.GetStringValue(None, GetKeyPendingJson(), "")
    if json == ""
        LogMsg("ContinueOpen nothing pending")
        return false
    endif
    ; Mark the open as taken BEFORE clearing the payload, so a second ContinueOpen that finds
    ; nothing pending always finds the mark too (never the stale -1 as a false negative).
    StorageUtil.SetIntValue(None, GetKeyOpenResult(), 2)
    StorageUtil.SetStringValue(None, GetKeyPendingJson(), "")
    bool regClose = Lodestone.WebUIRegisterListener(viewId, GetCloseJs(), GetCloseEvent())
    bool regReady = Lodestone.WebUIRegisterListener(viewId, GetReadyJs(), GetReadyEvent())
    bool regLog = Lodestone.WebUIRegisterListener(viewId, GetLogJs(), GetLogEvent())
    LogMsg("WebUIRegisterListener close" + LogBool(regClose) + " ready" + LogBool(regReady) + " log" + LogBool(regLog))
    bool called = Lodestone.WebUICall(viewId, "RotMPanelUpdate", json)
    LogMsg("WebUICall RotMPanelUpdate ok" + LogBool(called) + " jsonLen=" + StringUtil.GetLength(json))
    bool shown = Lodestone.WebUIShow(viewId)
    LogMsg("WebUIShow ok" + LogBool(shown) + " json=" + json)
    bool opened = called && shown
    if opened
        StorageUtil.SetIntValue(None, GetKeyOpenResult(), 1)
    else
        StorageUtil.SetIntValue(None, GetKeyOpenResult(), 0)
    endif
    return opened
EndFunction

; The page drew (RotMPanelReady): only now ask for the mouse and keyboard.
Function OnPageReady() global
    string viewId = GetViewId()
    if !Lodestone.WebUIIsViewVisible(viewId)
        ; The page signals after its first draw, which can be before ContinueOpen's WebUIShow
        ; takes effect. The open was asked for, so show it here rather than skip the focus.
        bool shownNow = Lodestone.WebUIShow(viewId)
        LogMsg("page ready but view hidden - WebUIShow" + LogBool(shownNow))
        if !shownNow
            return
        endif
    endif
    bool asked = Lodestone.WebUIFocusView(viewId)
    LogMsg("WebUIFocusView accepted" + LogBool(asked) + " focused" + LogBool(Lodestone.WebUIIsViewFocused(viewId)))
EndFunction

; The Close button: give the mouse and keyboard back, then hide.
Function ClosePanel() global
    string viewId = GetViewId()
    string sid = StorageUtil.GetStringValue(None, GetKeyOpenSid(), "none")
    bool released = Lodestone.WebUIClearFocus(viewId)
    bool hidden = Lodestone.WebUIHide(viewId)
    LogMsg("close id=" + sid + " hidden" + LogBool(hidden) + " focusReleased" + LogBool(released))
EndFunction

; Hide panel without destroying it. Safe to call when no backend or view not visible.
bool Function HidePanel() global
    string viewId = GetViewId()
    bool hidden = Lodestone.WebUIHide(viewId)
    string hs = LogBool(hidden)
    LogMsg("WebUIHide ok" + hs)
    return hidden
EndFunction

; Destroy view and free listeners. Use on game load if recreating from scratch.
bool Function DestroyPanel() global
    string viewId = GetViewId()
    bool destroyed = Lodestone.WebUIDestroyView(viewId)
    string ds = LogBool(destroyed)
    LogMsg("WebUIDestroyView ok" + ds)
    return destroyed
EndFunction

; Convenience for Touchstone / Papyrus.0.log filtering: open with hello payload, log backend.
Function TraceOpen(string tag, string json) global
    string backend = Lodestone.WebUIGetBackend()
    LogMsg("TraceOpen tag=" + tag + " backend=" + backend)
    bool ok = ShowPanel(json)
    string okStr = LogBool(ok)
    LogMsg("TraceOpen result ok" + okStr + " tag=" + tag)
EndFunction

Function TraceClose(string tag) global
    LogMsg("TraceClose tag=" + tag)
    bool ok = HidePanel()
    string okStr = LogBool(ok)
    LogMsg("TraceClose result ok" + okStr + " tag=" + tag)
EndFunction

; The mod events (LodestoneWebUIViewReady, RotMPanelReady, RotMPanelClose, RotMPanelLog) are
; received by RotM_ExitPlayerAlias, the only script with an instance that lives with the save;
; this Hidden script has none. They are registered at OnInit and OnPlayerLoadGame.
