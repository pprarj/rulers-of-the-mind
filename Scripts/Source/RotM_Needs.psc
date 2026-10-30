Scriptname RotM_Needs Hidden
; Rulers of the Mind - Fase 8 - necessidades (D-13) - modulo OPCIONAL e DETECTADO.
; Fome, bebida e sono do follower. Sem survival instalado o modulo fica INERTE
; (enabled=false) e nada de necessidade roda: nem persistencia, nem evento, nem
; deslocamento de aprovacao, nem secao no painel.
;
; O QUE ESTE SCRIPT NAO FAZ (de proposito)
; - NAO le os valores do SunHelm/Frostfall: o modelo e PROPRIO (D-13/Rev26). A presenca
;   do mod de survival so LIGA o modulo, por nome de plugin.
; - NAO e um medidor separado: necessidade nao atendida e uma das ENTRADAS da aprovacao
;   (D-11). Ver RotM_Needs.GetApprovalShift e RotM_Approval.ShouldActAutonomously.
; - NAO usa polling (G4): nada de RegisterForUpdate/RegisterForSingleUpdate/
;   RegisterForUpdateGameTime. O tempo e lido por Utility.GetCurrentGameTime() no
;   instante do EVENTO (avanco preguicoso), nunca por tique.
;
; DETECCAO (E1)
; Por nome de plugin, so com as APIs que NAO escrevem Error: no log (D019):
; RotM_Derive.IsPluginPresent -> GetModByName / GetLightModByName / IsPluginInstalled.
; Nunca GetFormFromFile antes de saber que o arquivo existe.
; Candidatos medidos no perfil do Touchstone (Dev/Medicao/Fase-8/survival-probe.json):
;   SunHelmSurvival.esp   habilitado em "Touchstone (Rulers of the Mind)" (e "-Segunda")
;   Frostfall.esp         habilitado APENAS no perfil "Default" desta instancia DEV
;                         (Campfire.esm junto); o perfil do Touchstone NAO o carrega
;   iNeed.esp / LastSeed.esp: os plugins dos mods NAO estao nesta instancia DEV - o que
;                         existe sao os patches StrengthMatters_iNeed/LastSeed, de outro
;                         projeto, que NAO contam como survival presente
; Ver .psc x Config/RotM_Needs.json (D010): o .psc espelha o dado e o verificador cobra.
;
; MODELO (E2) - sem evento de engine para "o follower comeu", o que ha e medido
; 1. Fome/sede/sono sobem com o tempo de JOGO. O avanco e PREGUICOSO: cada leitura ou
;    evento calcula (agora - ultimaLeitura) * 24 horas e soma `ratesPerHour`.
; 2. Queda por EVENTO de engine, nunca por tique:
;      dormir  -> Event OnSleepStart/OnSleepStop (Form.psc l. 102/106, registrado por
;                 Form.RegisterForSleep l. 44). O alias nao tem Form como pai
;                 (Alias.psc: `Scriptname Alias Hidden`, sem extends), entao o registro
;                 e feito em Game.GetPlayer() pelo ArmNeedsHooks, e o evento chega ao
;                 script da alias que e o do jogador. INFERIDO: nao medido em jogo.
;                 Fallback medido no MESMO alias: OnSit/OnGetUp (ReferenceAlias.psc
;                 l. 340/344) + tempo de jogo sentado >= sleepMinHours.
;      comer   -> Event OnMagicEffectApply (ReferenceAlias.psc l. 262) do jogador: o
;                 efeito diz o que ele ingeriu. O GATILHO e do jogador (refeicao do
;                 grupo, D027) - nao ha evento por follower sem script no alias do
;                 follower, e o VMAD do .esl esta congelado. QUEM come e decidido pelo
;                 portao da fome de cada follower (D039): junto do jogador, mas so se
;                 estiver com fome; sem fome nao come.
;      beber   -> o mesmo evento; o Marcador de bebida e medido no Skyrim.esm:
;                 FoodDamageStaminaRate 0x0010C645 aparece em 17 ALCH e em TODOS eles a
;                 bebida alcoolica (Ale, FoodMead, FoodWine*, MQ101JuniperMead, ...).
;                 Comida = familia Food* (FoodRestoreHealth 0x000F33CB,
;                 FoodRestoreHealthDuration 0x001058A2, FoodRestoreStaminaDuration
;                 0x001058A3, FoodFortifyStamina 0x001058A4) - potions usam AlchRestore*,
;                 entao pocao NAO conta como refeicao.
; 3. Persistencia: quatro floats por follower em JsonUtil, no MESMO arquivo da aprovacao
;    (`RulersOfTheMind`): needs_hunger_<sid>, needs_thirst_<sid>, needs_sleep_<sid>,
;    needs_last_<sid>. Nao e registro por item (G4 de D-19): e o medidor do follower.
;
; APROVACAO (E3, D-11)
; GetApprovalShift devolve 0 / -5 / -12 / -25 conforme a pior carencia (reclama / triste /
; nervoso) e o RotM_Approval aplica sobre a aprovacao LIDA, sem persistir de novo: leitura
; com entrada, nao segundo medidor.
;
; PAINEL (E4, D008/D-26)
; BuildNeedsSectionJson devolve a secao "needs" que o BuildPanelJsonE4 acumula. Nenhum
; campo que o Follower Stats ja mostra.

; ============================================================
; DADO (espelho de Config/RotM_Needs.json v1 - D010)
; ============================================================

string Function GetNeedsFile() global
    return "RulersOfTheMind"
EndFunction

int Function GetNeedsVersion() global
    return 1
EndFunction

string Function GetKeyHunger() global
    return "needs_hunger_"
EndFunction

string Function GetKeyThirst() global
    return "needs_thirst_"
EndFunction

string Function GetKeySleep() global
    return "needs_sleep_"
EndFunction

string Function GetKeyLast() global
    return "needs_last_"
EndFunction

string Function GetKeySleepStart() global
    return "needs_sleepstart"
EndFunction

string Function GetKeySitStart() global
    return "needs_sitstart"
EndFunction

int Function GetSurvivalCount() global
    return 4
EndFunction

string Function GetSurvivalTagAt(int aiIndex) global
    if aiIndex == 0
        return "sunhelm"
    elseif aiIndex == 1
        return "frostfall"
    elseif aiIndex == 2
        return "ineed"
    elseif aiIndex == 3
        return "lastseed"
    endif
    return ""
EndFunction

string Function GetSurvivalPluginAt(int aiIndex) global
    if aiIndex == 0
        return "SunHelmSurvival.esp"
    elseif aiIndex == 1
        return "Frostfall.esp"
    elseif aiIndex == 2
        return "iNeed.esp"
    elseif aiIndex == 3
        return "LastSeed.esp"
    endif
    return ""
EndFunction

float Function GetMaxValue() global
    return 100.0
EndFunction

float Function GetHungerPerHour() global
    return 1.6
EndFunction

float Function GetThirstPerHour() global
    return 2.2
EndFunction

float Function GetSleepPerHour() global
    return 1.2
EndFunction

float Function GetLevel1() global
    return 40.0
EndFunction

float Function GetLevel2() global
    return 65.0
EndFunction

float Function GetLevel3() global
    return 85.0
EndFunction

float Function GetMealHunger() global
    return 30.0
EndFunction

float Function GetDrinkThirst() global
    return 40.0
EndFunction

float Function GetSleepRecoverPerHour() global
    return 12.0
EndFunction

float Function GetSleepMinHours() global
    return 1.0
EndFunction

; Portao por necessidade (D039): o follower so recebe a refeicao se a fome dele estiver
; ACIMA deste limiar, e a bebida se a sede estiver acima. O limiar e o `gates` do
; Config/RotM_Needs.json, e a comparacao e ESTRITA (`>`): em 40.0 exato ainda nao come.
float Function GetMealHungerGate() global
    return 40.0
EndFunction

float Function GetDrinkThirstGate() global
    return 40.0
EndFunction

int Function GetShiftLevel1() global
    return -5
EndFunction

int Function GetShiftLevel2() global
    return -12
EndFunction

int Function GetShiftLevel3() global
    return -25
EndFunction

string Function GetReasonLevel1() global
    return "reclama"
EndFunction

string Function GetReasonLevel2() global
    return "triste"
EndFunction

string Function GetReasonLevel3() global
    return "nervoso"
EndFunction

int Function GetFoodEffectCount() global
    return 4
EndFunction

int Function GetFoodEffectIdAt(int aiIndex) global
    if aiIndex == 0
        return 0x000F33CB ; FoodRestoreHealth
    elseif aiIndex == 1
        return 0x001058A2 ; FoodRestoreHealthDuration
    elseif aiIndex == 2
        return 0x001058A3 ; FoodRestoreStaminaDuration
    elseif aiIndex == 3
        return 0x001058A4 ; FoodFortifyStamina
    endif
    return 0
EndFunction

int Function GetDrinkEffectCount() global
    return 1
EndFunction

int Function GetDrinkEffectIdAt(int aiIndex) global
    if aiIndex == 0
        return 0x0010C645 ; FoodDamageStaminaRate (alcool)
    endif
    return 0
EndFunction

; ============================================================
; E1 - deteccao do survival (o portao do modulo)
; ============================================================

; Primeiro candidato presente, na ordem do dado; "" quando nenhum.
string Function GetSurvivalTag() global
    int i = 0
    int n = GetSurvivalCount()
    while i < n
        string pluginName = GetSurvivalPluginAt(i)
        if pluginName != ""
            if RotM_Derive.IsPluginPresent(pluginName)
                return GetSurvivalTagAt(i)
            endif
        endif
        i += 1
    endWhile
    return ""
EndFunction

bool Function IsEnabled() global
    return GetSurvivalTag() != ""
EndFunction

string Function GetSurvivalTagOrNone() global
    string tag = GetSurvivalTag()
    if tag == ""
        return "none"
    endif
    return tag
EndFunction

; Linha observavel do E1. Uma por sessao basta (o criterio le a ultima da rodada).
; O token booleano sai de RotM_Panel.LogBool (D031): fragmento literal "=true"/"=false";
; nunca string s = "true" - a caixa do Papyrus nao se controla.
Function TraceSurvival() global
    string tag = GetSurvivalTagOrNone()
    Debug.Trace("RotM_Needs: survival " + tag + " enabled" + RotM_Panel.LogBool(tag != "none"))
EndFunction

; ============================================================
; modelo - leitura/escrita e avanco preguicoso (sem polling)
; ============================================================

float Function ClampNeed(float afValue) global
    if afValue < 0.0
        return 0.0
    endif
    if afValue > GetMaxValue()
        return GetMaxValue()
    endif
    return afValue
EndFunction

; inteiro para log/JSON (o valor guardado e float)
int Function RoundNeed(float afValue) global
    return (afValue + 0.5) as int
EndFunction

float Function GetHungerByStableId(string asStableId) global
    if asStableId == ""
        return 0.0
    endif
    return ClampNeed(JsonUtil.GetFloatValue(GetNeedsFile(), GetKeyHunger() + asStableId, 0.0))
EndFunction

float Function GetThirstByStableId(string asStableId) global
    if asStableId == ""
        return 0.0
    endif
    return ClampNeed(JsonUtil.GetFloatValue(GetNeedsFile(), GetKeyThirst() + asStableId, 0.0))
EndFunction

float Function GetSleepByStableId(string asStableId) global
    if asStableId == ""
        return 0.0
    endif
    return ClampNeed(JsonUtil.GetFloatValue(GetNeedsFile(), GetKeySleep() + asStableId, 0.0))
EndFunction

float Function GetLastByStableId(string asStableId) global
    if asStableId == ""
        return -1.0
    endif
    return JsonUtil.GetFloatValue(GetNeedsFile(), GetKeyLast() + asStableId, -1.0)
EndFunction

Function SetHungerByStableId(string asStableId, float afValue) global
    if asStableId == ""
        return
    endif
    JsonUtil.SetFloatValue(GetNeedsFile(), GetKeyHunger() + asStableId, ClampNeed(afValue))
EndFunction

Function SetThirstByStableId(string asStableId, float afValue) global
    if asStableId == ""
        return
    endif
    JsonUtil.SetFloatValue(GetNeedsFile(), GetKeyThirst() + asStableId, ClampNeed(afValue))
EndFunction

Function SetSleepByStableId(string asStableId, float afValue) global
    if asStableId == ""
        return
    endif
    JsonUtil.SetFloatValue(GetNeedsFile(), GetKeySleep() + asStableId, ClampNeed(afValue))
EndFunction

Function SetLastByStableId(string asStableId, float afDays) global
    if asStableId == ""
        return
    endif
    JsonUtil.SetFloatValue(GetNeedsFile(), GetKeyLast() + asStableId, afDays)
EndFunction

; Avanco preguicoso: horas de JOGO desde a ultima leitura viram carencia. Primeira
; leitura de um follower so fixa o relogio (nasce alimentado, sem carencia).
Function AdvanceByStableId(string asStableId, float afNowDays) global
    if asStableId == ""
        return
    endif
    string f = GetNeedsFile()
    string kLast = GetKeyLast() + asStableId
    if !JsonUtil.HasFloatValue(f, kLast)
        JsonUtil.SetFloatValue(f, kLast, afNowDays)
        if !JsonUtil.HasFloatValue(f, GetKeyHunger() + asStableId)
            JsonUtil.SetFloatValue(f, GetKeyHunger() + asStableId, 0.0)
            JsonUtil.SetFloatValue(f, GetKeyThirst() + asStableId, 0.0)
            JsonUtil.SetFloatValue(f, GetKeySleep() + asStableId, 0.0)
        endif
        return
    endif
    float last = JsonUtil.GetFloatValue(f, kLast, afNowDays)
    JsonUtil.SetFloatValue(f, kLast, afNowDays)
    float hours = (afNowDays - last) * 24.0
    if hours <= 0.0
        return
    endif
    SetHungerByStableId(asStableId, JsonUtil.GetFloatValue(f, GetKeyHunger() + asStableId, 0.0) + hours * GetHungerPerHour())
    SetThirstByStableId(asStableId, JsonUtil.GetFloatValue(f, GetKeyThirst() + asStableId, 0.0) + hours * GetThirstPerHour())
    SetSleepByStableId(asStableId, JsonUtil.GetFloatValue(f, GetKeySleep() + asStableId, 0.0) + hours * GetSleepPerHour())
EndFunction

Function AdvanceActor(Actor akActor) global
    if akActor == None
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return
    endif
    AdvanceByStableId(sid, Utility.GetCurrentGameTime())
EndFunction

Function AdvanceFollowers() global
    Actor[] followers = RotM_Follower.GetFollowers()
    int i = 0
    while i < followers.Length
        AdvanceActor(followers[i])
        i += 1
    endWhile
EndFunction

; ---- niveis e estados ----

int Function GetLevelForValue(float afValue) global
    if afValue >= GetLevel3()
        return 3
    elseif afValue >= GetLevel2()
        return 2
    elseif afValue >= GetLevel1()
        return 1
    endif
    return 0
EndFunction

string Function GetHungerState(float afValue) global
    int lvl = GetLevelForValue(afValue)
    if lvl >= 3
        return "starving"
    elseif lvl == 2
        return "famished"
    elseif lvl == 1
        return "hungry"
    endif
    return "ok"
EndFunction

string Function GetThirstState(float afValue) global
    int lvl = GetLevelForValue(afValue)
    if lvl >= 3
        return "dehydrated"
    elseif lvl == 2
        return "parched"
    elseif lvl == 1
        return "thirsty"
    endif
    return "ok"
EndFunction

string Function GetSleepState(float afValue) global
    int lvl = GetLevelForValue(afValue)
    if lvl >= 3
        return "exhausted"
    elseif lvl == 2
        return "weary"
    elseif lvl == 1
        return "tired"
    endif
    return "ok"
EndFunction

int Function GetWorstLevelByStableId(string asStableId) global
    int lh = GetLevelForValue(GetHungerByStableId(asStableId))
    int lt = GetLevelForValue(GetThirstByStableId(asStableId))
    int ls = GetLevelForValue(GetSleepByStableId(asStableId))
    int worst = 0
    if lh > worst
        worst = lh
    endif
    if lt > worst
        worst = lt
    endif
    if ls > worst
        worst = ls
    endif
    return worst
EndFunction

; Estado unico do follower: o da pior carencia (empate fica na ordem fome, sede, sono).
string Function GetWorstStateByStableId(string asStableId) global
    float h = GetHungerByStableId(asStableId)
    float t = GetThirstByStableId(asStableId)
    float s = GetSleepByStableId(asStableId)
    int lh = GetLevelForValue(h)
    int lt = GetLevelForValue(t)
    int ls = GetLevelForValue(s)
    int worst = GetWorstLevelByStableId(asStableId)
    if worst == 0
        return "ok"
    endif
    if lh == worst
        return GetHungerState(h)
    elseif lt == worst
        return GetThirstState(t)
    endif
    return GetSleepState(s)
EndFunction

; ---- o que atende: refeicao, bebida, sono ----
; Refeicao e bebida passam pelo portao por necessidade (D039): so quem esta com fome/sede
; acima do limiar. O sono nao tem portao - dormir recupera o sono de quem quer que seja.

Function EatByStableId(string asStableId) global
    if asStableId == ""
        return
    endif
    float cur = GetHungerByStableId(asStableId)
    SetHungerByStableId(asStableId, cur - GetMealHunger())
EndFunction

Function DrinkByStableId(string asStableId) global
    if asStableId == ""
        return
    endif
    float cur = GetThirstByStableId(asStableId)
    SetThirstByStableId(asStableId, cur - GetDrinkThirst())
EndFunction

; Portao do D039, na leitura (uma consulta por follower por refeicao; nenhum polling).
bool Function ShouldEatByStableId(string asStableId) global
    return GetHungerByStableId(asStableId) > GetMealHungerGate()
EndFunction

bool Function ShouldDrinkByStableId(string asStableId) global
    return GetThirstByStableId(asStableId) > GetDrinkThirstGate()
EndFunction

Function SleepByStableId(string asStableId, float afHours) global
    if asStableId == ""
        return
    endif
    float cur = GetSleepByStableId(asStableId)
    SetSleepByStableId(asStableId, cur - afHours * GetSleepRecoverPerHour())
EndFunction

Function ApplyMealToFollowers() global
    Actor[] followers = RotM_Follower.GetFollowers()
    int i = 0
    while i < followers.Length
        Actor a = followers[i]
        if a != None
            string sid = RotM_Derive.GetStableIdentity(a)
            AdvanceByStableId(sid, Utility.GetCurrentGameTime())
            if ShouldEatByStableId(sid)
                EatByStableId(sid)
            endif
        endif
        i += 1
    endWhile
EndFunction

Function ApplyDrinkToFollowers() global
    Actor[] followers = RotM_Follower.GetFollowers()
    int i = 0
    while i < followers.Length
        Actor a = followers[i]
        if a != None
            string sid = RotM_Derive.GetStableIdentity(a)
            AdvanceByStableId(sid, Utility.GetCurrentGameTime())
            if ShouldDrinkByStableId(sid)
                DrinkByStableId(sid)
            endif
        endif
        i += 1
    endWhile
EndFunction

Function ApplySleepToFollowers(float afHours) global
    Actor[] followers = RotM_Follower.GetFollowers()
    int i = 0
    while i < followers.Length
        Actor a = followers[i]
        if a != None
            string sid = RotM_Derive.GetStableIdentity(a)
            AdvanceByStableId(sid, Utility.GetCurrentGameTime())
            SleepByStableId(sid, afHours)
        endif
        i += 1
    endWhile
EndFunction

; ============================================================
; eventos - chamados pelo RotM_ExitPlayerAlias (alias 0 do jogador, QUST 0x801)
; ============================================================

; Registra o evento de sono no FORM do jogador (Form.RegisterForSleep, Form.psc l. 44).
; O alias nao pode registrar direto: Alias.psc nao tem Form como pai (medido).
Function ArmNeedsHooks(Alias akAlias) global
    TraceSurvival()
    if !IsEnabled()
        Debug.Trace("RotM_Needs: hooks skipped enabled=false")
        return
    endif
    Actor player = Game.GetPlayer()
    bool armed = false
    if player != None
        player.RegisterForSleep()
        armed = true
    endif
    Debug.Trace("RotM_Needs: hooks armed survival=" + GetSurvivalTagOrNone() + " sleep" + RotM_Panel.LogBool(armed))
EndFunction

; Comer/beber: o efeito aplicado ao jogador diz o que ele ingeriu (ver cabecalho).
Function HandleMagicEffect(MagicEffect akEffect) global
    if !IsEnabled()
        return
    endif
    if akEffect == None
        return
    endif
    Form ef = akEffect as Form
    if IsFoodEffect(ef)
        ApplyMealToFollowers()
        TraceAllFollowers("meal")
        return
    endif
    if IsDrinkEffect(ef)
        ApplyDrinkToFollowers()
        TraceAllFollowers("drink")
    endif
EndFunction

; Comida e bebida se identificam pelo FormID do efeito, NAO por GetFormFromFile: o filtro
; roda a cada MagicEffect aplicado no jogador (caminho quente, inclui todo feitico), e cinco
; buscas de plugin por evento nao se pagam. `Form.GetFormID()` (Form.psc l. 4) devolve o FormID
; de execucao; os efeitos medidos sao do Skyrim.esm, cujo indice de load order e 0, entao o
; valor e igual ao FormID de 24 bits do dado (0x0010C645 e companhia).
bool Function IsFoodEffect(Form akEffect) global
    if akEffect == None
        return false
    endif
    int fid = akEffect.GetFormID()
    int i = 0
    while i < GetFoodEffectCount()
        if fid == GetFoodEffectIdAt(i)
            return true
        endif
        i += 1
    endWhile
    return false
EndFunction

bool Function IsDrinkEffect(Form akEffect) global
    if akEffect == None
        return false
    endif
    int fid = akEffect.GetFormID()
    int i = 0
    while i < GetDrinkEffectCount()
        if fid == GetDrinkEffectIdAt(i)
            return true
        endif
        i += 1
    endWhile
    return false
EndFunction

; Inicio do sono: o evento traz o inicio em dias de jogo (Form.psc l. 102).
Function HandleSleepStart(float afSleepStartTime) global
    if !IsEnabled()
        return
    endif
    JsonUtil.SetFloatValue(GetNeedsFile(), GetKeySleepStart(), afSleepStartTime)
    JsonUtil.SetFloatValue(GetNeedsFile(), GetKeySitStart(), -1.0)
EndFunction

; Fim do sono: horas dormidas = tempo de JOGO decorrido; sem o inicio, nao aplica nada.
Function HandleSleepStop() global
    if !IsEnabled()
        return
    endif
    string f = GetNeedsFile()
    float start = JsonUtil.GetFloatValue(f, GetKeySleepStart(), -1.0)
    JsonUtil.SetFloatValue(f, GetKeySleepStart(), -1.0)
    JsonUtil.SetFloatValue(f, GetKeySitStart(), -1.0)
    if start < 0.0
        return
    endif
    float hours = (Utility.GetCurrentGameTime() - start) * 24.0
    if hours <= 0.0
        return
    endif
    ApplySleepToFollowers(hours)
    TraceAllFollowers("sleepstop")
EndFunction

; Fallback medido no MESMO alias: OnSit/OnGetUp (ReferenceAlias.psc l. 340/344).
; So vale quando nao houve OnSleepStop: o HandleSleepStop zera o marcador de sessao.
Function HandleSit() global
    if !IsEnabled()
        return
    endif
    JsonUtil.SetFloatValue(GetNeedsFile(), GetKeySitStart(), Utility.GetCurrentGameTime())
EndFunction

Function HandleGetUp() global
    if !IsEnabled()
        return
    endif
    string f = GetNeedsFile()
    float start = JsonUtil.GetFloatValue(f, GetKeySitStart(), -1.0)
    JsonUtil.SetFloatValue(f, GetKeySitStart(), -1.0)
    if start < 0.0
        return
    endif
    float hours = (Utility.GetCurrentGameTime() - start) * 24.0
    if hours < GetSleepMinHours()
        return
    endif
    ApplySleepToFollowers(hours)
    TraceAllFollowers("reststop")
EndFunction

; Viagem/local: o tempo de jogo andou sem evento de necessidade. Avanca e registra.
Function HandleTimeJump(float afHours) global
    if !IsEnabled()
        return
    endif
    AdvanceFollowers()
    TraceAllFollowers("timejump")
EndFunction

; ============================================================
; E3 - a necessidade nao atendida como ENTRADA da aprovacao (D-11)
; ============================================================

int Function GetApprovalShift(Actor akActor) global
    if akActor == None
        return 0
    endif
    if !IsEnabled()
        return 0
    endif
    if !RotM_Follower.IsFollower(akActor)
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return 0
    endif
    AdvanceByStableId(sid, Utility.GetCurrentGameTime())
    int lvl = GetWorstLevelByStableId(sid)
    if lvl >= 3
        return GetShiftLevel3()
    elseif lvl == 2
        return GetShiftLevel2()
    elseif lvl == 1
        return GetShiftLevel1()
    endif
    return 0
EndFunction

string Function GetApprovalReason(Actor akActor) global
    if akActor == None
        return ""
    endif
    if !IsEnabled()
        return ""
    endif
    if !RotM_Follower.IsFollower(akActor)
        return ""
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return ""
    endif
    int lvl = GetWorstLevelByStableId(sid)
    if lvl >= 3
        return GetReasonLevel3()
    elseif lvl == 2
        return GetReasonLevel2()
    elseif lvl == 1
        return GetReasonLevel1()
    endif
    return ""
EndFunction

; ============================================================
; E4 - secao "needs" do painel (D008/D-26)
; ============================================================

string Function BuildNeedsSectionJson(Actor akActor) global
    if !IsEnabled()
        return "{\"enabled\":false}"
    endif
    if akActor == None
        return "{\"enabled\":true,\"follower\":false}"
    endif
    if !RotM_Follower.IsFollower(akActor)
        return "{\"enabled\":true,\"follower\":false}"
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return "{\"enabled\":true,\"follower\":false}"
    endif
    AdvanceByStableId(sid, Utility.GetCurrentGameTime())
    float h = GetHungerByStableId(sid)
    float t = GetThirstByStableId(sid)
    float s = GetSleepByStableId(sid)
    ; `state` e palavra reservada do Papyrus (bloco State/EndState): o identificador local
    ; e `needState` de proposito.
    string needState = GetWorstStateByStableId(sid)
    int needShift = GetApprovalShift(akActor)
    return "{\"enabled\":true,\"follower\":true,\"hunger\":" + RoundNeed(h) + ",\"thirst\":" + RoundNeed(t) + ",\"sleep\":" + RoundNeed(s) + ",\"state\":\"" + needState + "\",\"approvalShift\":" + needShift + "}"
EndFunction

; ============================================================
; observavel do harness - uma linha por follower
; ============================================================

Function TraceNeeds(Actor akActor, string asTag) global
    string sid = "None"
    if akActor != None
        sid = RotM_Derive.GetStableIdentity(akActor)
    endif
    float h = 0.0
    float t = 0.0
    float s = 0.0
    string needState = "ok"
    if akActor != None && sid != ""
        AdvanceByStableId(sid, Utility.GetCurrentGameTime())
        h = GetHungerByStableId(sid)
        t = GetThirstByStableId(sid)
        s = GetSleepByStableId(sid)
        needState = GetWorstStateByStableId(sid)
    endif
    Debug.Trace("RotM_Needs: " + sid + " hunger=" + RoundNeed(h) + " thirst=" + RoundNeed(t) + " sleep=" + RoundNeed(s) + " state=" + needState + " enabled" + RotM_Panel.LogBool(IsEnabled()) + " tag=" + asTag)
EndFunction

Function TraceAllFollowers(string asTag) global
    Actor[] followers = RotM_Follower.GetFollowers()
    Debug.Trace("RotM_Needs: followers=" + followers.Length + " tag=" + asTag)
    int i = 0
    while i < followers.Length
        TraceNeeds(followers[i], asTag)
        i += 1
    endWhile
EndFunction
