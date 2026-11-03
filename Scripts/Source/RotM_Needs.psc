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
;      dormir  -> Event OnSleepStart/OnSleepStop (Form.psc l. 102/106), registrado
;                 pelo Form.RegisterForSleep (l. 44) no FORM DA QUEST que carrega o
;                 RotM_MealBoot (D041). O contrato do .psc instalado diz que quem
;                 recebe e o FORM registrado (l. 43), e o `Quest` herda `Form`
;                 (Quest.psc l. 1): o script preso a quest registra `Self` e recebe
;                 os dois eventos. `Alias.psc` nao herda Form, e o registro no form
;                 do jogador nao alcancava script nenhum nosso. O fallback
;                 OnSit/OnGetUp morreu com D041: `Quest.psc` nao declara esses
;                 eventos. A entrega em jogo e a rodada; aqui se le o contrato.
;      comer   -> Event OnMagicEffectApply do JOGADOR (D040). NAO e mais o evento da
;                 alias 0: o reteste `fase7-saida-c6` MEDIU a alias vazia
;                 (`quest_running=true` + `alias_ref=None`) e evento de referencia
;                 so e despachado PELA referencia. O caminho agora e o
;                 ActiveMagicEffect (ActiveMagicEffect.psc l. 141 "events are
;                 received from the actor this effect is attached to", l. 209-210
;                 OnMagicEffectApply, l. 105 OnEffectStart): o MGEF 0x000802
;                 RotM_MealEffect e o unico efeito da SPEL 0x000803 RotM_MealAbility,
;                 que o script de quest RotM_MealBoot da ao jogador por AddSpell.
;                 O efeito diz o que ele ingeriu. O GATILHO e do jogador (refeicao
;                 do grupo, D027) - nao ha evento por follower sem script no alias
;                 do follower. QUEM come e decidido pelo portao da fome de cada
;                 follower (D039): junto do jogador, mas so se estiver com fome; sem
;                 fome nao come. Ver a secao D040 mais abaixo.
;      beber   -> o mesmo evento; o Marcador de bebida e medido no Skyrim.esm:
;                 FoodDamageStaminaRate 0x0010C645 aparece em 17 ALCH e em TODOS eles a
;                 bebida alcoolica (Ale, FoodMead, FoodWine*, MQ101JuniperMead, ...).
;                 Comida = familia Food* (FoodRestoreHealth 0x000F33CB,
;                 FoodRestoreHealthDuration 0x001058A2, FoodRestoreStaminaDuration
;                 0x001058A3, FoodFortifyStamina 0x001058A4) - potions usam AlchRestore*,
;                 entao pocao NAO conta como refeicao.
; 3. Persistencia: quatro floats por follower em StorageUtil (ObjKey None, valor do save), chaves RotM_needs_*, ao lado da aprovacao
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

int Function GetNeedsVersion() global
    return 2
EndFunction

string Function GetKeyHunger() global
    return "RotM_needs_hunger_"
EndFunction

string Function GetKeyThirst() global
    return "RotM_needs_thirst_"
EndFunction

string Function GetKeySleep() global
    return "RotM_needs_sleep_"
EndFunction

string Function GetKeyLast() global
    return "RotM_needs_last_"
EndFunction

string Function GetKeySleepStart() global
    return "RotM_needs_sleepstart"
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
    if IsBethesdaSurvivalOn()
        return "bethesda"
    endif
    return ""
EndFunction

; Bethesda Survival Mode (Creation Club ccqdrsse001-survivalmode.esl). The plugin always loads, so
; its presence says nothing: the signal is the GlobalShort Survival_ModeEnabled (local id 0x000826,
; value 0 = off, read with houseCARL in the plugin record). Plugin presence is checked BEFORE
; Game.GetFormFromFile (D019).
string Function GetBethesdaSurvivalPlugin() global
    return "ccqdrsse001-survivalmode.esl"
EndFunction

int Function GetBethesdaSurvivalGlobalId() global
    return 0x000826
EndFunction

bool Function IsBethesdaSurvivalOn() global
    string pluginName = GetBethesdaSurvivalPlugin()
    if !RotM_Derive.IsPluginPresent(pluginName)
        return false
    endif
    GlobalVariable g = Game.GetFormFromFile(GetBethesdaSurvivalGlobalId(), pluginName) as GlobalVariable
    if g == None
        return false
    endif
    return g.GetValue() > 0.0
EndFunction

bool Function IsEnabled() global
    return GetSurvivalTag() != ""
EndFunction

; Cold path value stored by Rearm (OnInit / OnPlayerLoadGame): the hot path (an effect applied
; to the player) reads this instead of running the plugin detection on every event. It goes
; stale if the mode is switched on or off without a load; the next load refreshes it.
string Function GetKeySurvivalOn() global
    return "RotM_survival_on"
EndFunction

bool Function IsEnabledCached() global
    return StorageUtil.GetIntValue(None, GetKeySurvivalOn(), 0) == 1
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
    return ClampNeed(StorageUtil.GetFloatValue(None, GetKeyHunger() + asStableId, 0.0))
EndFunction

float Function GetThirstByStableId(string asStableId) global
    if asStableId == ""
        return 0.0
    endif
    return ClampNeed(StorageUtil.GetFloatValue(None, GetKeyThirst() + asStableId, 0.0))
EndFunction

float Function GetSleepByStableId(string asStableId) global
    if asStableId == ""
        return 0.0
    endif
    return ClampNeed(StorageUtil.GetFloatValue(None, GetKeySleep() + asStableId, 0.0))
EndFunction

float Function GetLastByStableId(string asStableId) global
    if asStableId == ""
        return -1.0
    endif
    return StorageUtil.GetFloatValue(None, GetKeyLast() + asStableId, -1.0)
EndFunction

Function SetHungerByStableId(string asStableId, float afValue) global
    if asStableId == ""
        return
    endif
    StorageUtil.SetFloatValue(None, GetKeyHunger() + asStableId, ClampNeed(afValue))
EndFunction

Function SetThirstByStableId(string asStableId, float afValue) global
    if asStableId == ""
        return
    endif
    StorageUtil.SetFloatValue(None, GetKeyThirst() + asStableId, ClampNeed(afValue))
EndFunction

Function SetSleepByStableId(string asStableId, float afValue) global
    if asStableId == ""
        return
    endif
    StorageUtil.SetFloatValue(None, GetKeySleep() + asStableId, ClampNeed(afValue))
EndFunction

Function SetLastByStableId(string asStableId, float afDays) global
    if asStableId == ""
        return
    endif
    StorageUtil.SetFloatValue(None, GetKeyLast() + asStableId, afDays)
EndFunction

; Sum by AdjustFloatValue, then clamp to the need range (rewritten only when it left it).
Function AdjustNeed(string asKey, float afDelta) global
    float raw = StorageUtil.AdjustFloatValue(None, asKey, afDelta)
    float clamped = ClampNeed(raw)
    if clamped != raw
        StorageUtil.SetFloatValue(None, asKey, clamped)
    endif
EndFunction

; Avanco preguicoso: horas de JOGO desde a ultima leitura viram carencia. Primeira
; leitura de um follower so fixa o relogio (nasce alimentado, sem carencia).
Function AdvanceByStableId(string asStableId, float afNowDays) global
    if asStableId == ""
        return
    endif
    string kLast = GetKeyLast() + asStableId
    if !StorageUtil.HasFloatValue(None, kLast)
        StorageUtil.SetFloatValue(None, kLast, afNowDays)
        if !StorageUtil.HasFloatValue(None, GetKeyHunger() + asStableId)
            StorageUtil.SetFloatValue(None, GetKeyHunger() + asStableId, 0.0)
            StorageUtil.SetFloatValue(None, GetKeyThirst() + asStableId, 0.0)
            StorageUtil.SetFloatValue(None, GetKeySleep() + asStableId, 0.0)
        endif
        return
    endif
    float last = StorageUtil.GetFloatValue(None, kLast, afNowDays)
    StorageUtil.SetFloatValue(None, kLast, afNowDays)
    float hours = (afNowDays - last) * 24.0
    if hours <= 0.0
        return
    endif
    AdjustNeed(GetKeyHunger() + asStableId, hours * GetHungerPerHour())
    AdjustNeed(GetKeyThirst() + asStableId, hours * GetThirstPerHour())
    AdjustNeed(GetKeySleep() + asStableId, hours * GetSleepPerHour())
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

; ---- group roster (C1, E3): time outside the group does not count ----
; Only followers inside the group age. Every pass over the current followers syncs a roster of
; stable ids kept in the save: one that left the roster is dropped (its clock is not touched, so
; nothing accrues while it is away); one that joins gets its clock reset to now, so it returns
; with the need it had when it left. Same shape as the Sunhelm follower-needs add-on, which adds
; the follower on join and removes it on dismiss (Nexus mod 167280; the mechanism is stated
; there, the code was not read). Events, no polling: the passes run at the module's own events
; (time jump, meal, drink, sleep). A dismissal and a rehire with NO pass in between is not seen.
string Function GetKeyRoster() global
    return "RotM_needs_roster"
EndFunction

Function SyncRoster(Actor[] akFollowers) global
    string rosterKey = GetKeyRoster()
    int n = akFollowers.Length
    string[] current = Utility.CreateStringArray(n)
    int i = 0
    while i < n
        if akFollowers[i] != None
            current[i] = RotM_Derive.GetStableIdentity(akFollowers[i])
        endif
        i += 1
    endWhile
    string[] known = StorageUtil.StringListToArray(None, rosterKey)
    i = 0
    while i < known.Length
        if current.Find(known[i]) < 0
            StorageUtil.StringListRemove(None, rosterKey, known[i], true)
            Debug.Trace("RotM_Needs: roster left sid=" + known[i])
        endif
        i += 1
    endWhile
    float now = Utility.GetCurrentGameTime()
    i = 0
    while i < n
        string sid = current[i]
        if sid != "" && !StorageUtil.StringListHas(None, rosterKey, sid)
            StorageUtil.StringListAdd(None, rosterKey, sid, false)
            StorageUtil.SetFloatValue(None, GetKeyLast() + sid, now)
            Debug.Trace("RotM_Needs: roster joined sid=" + sid)
        endif
        i += 1
    endWhile
    RotM_Exit.TrackFollowers(akFollowers)
    RotM_Wallet.ArmLootAbility(akFollowers)
EndFunction

Function AdvanceFollowers() global
    Actor[] followers = RotM_Follower.GetFollowers()
    SyncRoster(followers)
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
    SyncRoster(followers)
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
    SyncRoster(followers)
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
    SyncRoster(followers)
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
; eventos - dois donos, nenhum deles a alias 0 (D040/D041)
;   SONO  -> RotM_MealBoot (script DE QUEST do QUST 0x801): Form.RegisterForSleep
;   COMER -> RotM_MealEffect (ActiveMagicEffect do MGEF 0x802): OnMagicEffectApply
; ============================================================

; ---- D040: a refeicao nao passa pela alias 0 ----
; A ability SPEL 0x000803 RotM_MealAbility carrega o MGEF 0x000802, cujo script
; (RotM_MealEffect, extends ActiveMagicEffect) recebe os eventos do ATOR a que
; esta preso - o jogador, porque e nele que o AddSpell acontece. Isso dispensa
; alias, VMAD de REFR do jogador e polling.
; Quem chama ArmMealAbility e o re-arme unico (Rearm, abaixo), disparado pelo OnInit e pelo
; OnPlayerLoadGame da alias do jogador (RotM_ExitPlayerAlias).

; FormID LOCAL da ability no RulersOfTheMind.esl (D040). Nao e FormID de load
; order: o GetFormFromFile recebe o id local para plugin leve, como a keyword
; 0x000800 do A-30 (RotM_Derive.HasNoPersonality).
int Function GetMealAbilityFormId() global
    return 0x000803
EndFunction

; A ability do proprio plugin, ou None. A presenca do plugin e conferida ANTES do
; Game.GetFormFromFile: com o arquivo ausente ele escreve Error: no log (D019,
; rotina medicao do HasNoPersonality) e nao se sonda arquivo que pode faltar.
Spell Function GetMealAbility() global
    string pluginName = RotM_Derive.GetSelfPluginName()
    if !RotM_Derive.IsPluginPresent(pluginName)
        return None
    endif
    return Game.GetFormFromFile(GetMealAbilityFormId(), pluginName) as Spell
EndFunction

; O jogador, com espera CURTA e limitada: o OnInit de script de quest pode rodar
; antes de o jogador existir (jogo novo). Utility.Wait (Utility.psc l. 32) e
; bloqueio, nao registro: nenhum RegisterForUpdate* entra no jogo (G4).
Actor Function WaitForPlayer(int aiTries) global
    int i = 0
    while i < aiTries
        Actor player = Game.GetPlayer()
        if player != None
            return player
        endif
        Utility.Wait(0.5)
        i += 1
    endWhile
    return Game.GetPlayer()
EndFunction

; Da a ability ao jogador. Idempotente: HasSpell antes do AddSpell (`Actor.psc`
; l. 328 e l. 53). A linha observavel separa os tres desfechos de falha do
; sucesso: sem survival (`skipped`), sem plugin (`no_ability`), sem jogador
; (`no_player`) e `armed` com has/added. Devolve true se a ability esta no jogador.
bool Function ArmMealAbility() global
    TraceSurvival()
    if !IsEnabled()
        Debug.Trace("RotM_Needs: mealhook skipped enabled=false")
        return false
    endif
    Actor player = WaitForPlayer(6)
    if player == None
        Debug.Trace("RotM_Needs: mealhook skipped reason=no_player")
        return false
    endif
    Spell ability = GetMealAbility()
    if ability == None
        Debug.Trace("RotM_Needs: mealhook skipped reason=no_ability")
        return false
    endif
    bool had = player.HasSpell(ability)
    bool added = false
    if !had
        added = player.AddSpell(ability, false)
    endif
    Debug.Trace("RotM_Needs: mealhook armed ability=0x000803 has" + RotM_Panel.LogBool(had) + " added" + RotM_Panel.LogBool(added))
    return had || added
EndFunction

; Tira a ability do jogador quando o survival deixou de existir (re-arme pos-load, C1).
; Idempotente: so remove se tiver (`Actor.psc` l. 492).
Function DisarmMealAbility() global
    Actor player = Game.GetPlayer()
    Spell ability = GetMealAbility()
    if player == None || ability == None
        return
    endif
    if player.HasSpell(ability)
        bool removed = player.RemoveSpell(ability)
        Debug.Trace("RotM_Needs: mealhook disarmed removed" + RotM_Panel.LogBool(removed))
    endif
EndFunction

; OnEffectStart do MGEF: prova que o efeito ativo esta preso ao JOGADOR (e nao a
; um ator qualquer) - e o que separa "a ability nao foi dada" de "foi dada e o
; evento nao chega" na rodada.
Function TraceMealEffectStart(Actor akTarget) global
    if !IsEnabled()
        return
    endif
    bool isPlayer = akTarget != None
    if isPlayer
        isPlayer = akTarget == Game.GetPlayer()
    endif
    Debug.Trace("RotM_Needs: mealhook effect target=player start" + RotM_Panel.LogBool(isPlayer))
EndFunction

; Registra o evento de sono no FORM DESTE script (Form.RegisterForSleep, Form.psc l. 44).
; O contrato do .psc instalado diz que quem RECEBE e o form REGISTRADO (l. 43:
; "Registers this form to receive events when the player sleeps and wakes up"), e o
; evento vai para o script preso a esse form. Por isso o registro e no FORM da quest,
; feito pelo Rearm (C1, a partir do alias do jogador) - `Quest` herda `Form` (Quest.psc l. 1) e o
; script da quest e o que recebe. Nao se registra o form do jogador (nenhum script
; nosso esta preso a ele) nem a alias (`Alias.psc` nao herda Form).
bool Function ArmSleepHook(Form akForm) global
    TraceSurvival()
    if !IsEnabled()
        Debug.Trace("RotM_Needs: hooks skipped enabled=false")
        return false
    endif
    bool armed = false
    if akForm != None
        akForm.RegisterForSleep()
        armed = true
    endif
    Debug.Trace("RotM_Needs: hooks armed survival=" + GetSurvivalTagOrNone() + " sleep" + RotM_Panel.LogBool(armed))
    return armed
EndFunction

; ============================================================
; re-arme unico (C1) - OnInit e OnPlayerLoadGame da alias do jogador
; ============================================================
; Um ponto so reavalia o survival e arma OU desarma o que depende dele, e re-arma o gancho
; de morte do PO3. Idempotente: ArmMealAbility confere HasSpell, o RegisterForSleep nao soma
; registro no mesmo form, ArmKillHook desregistra antes de registrar. Nada mais arma:
; o RotM_MealBoot ficou so com os eventos de sono.
; Hoje o survival e a deteccao de plugin de GetSurvivalTag (a E3 troca por estado do modo).
; Linha: `RotM_Needs: rearm survival=<b> meal=<b> sleep=<b> kill=<b> event=<e>` (D031).
Function Rearm(Alias akAlias, string asEvent) global
    bool survival = IsEnabled()
    if survival
        StorageUtil.SetIntValue(None, GetKeySurvivalOn(), 1)
    else
        StorageUtil.SetIntValue(None, GetKeySurvivalOn(), 0)
    endif
    bool meal = false
    bool sleepArmed = false
    Quest q = None
    if akAlias != None
        q = akAlias.GetOwningQuest()
    endif
    if survival
        meal = ArmMealAbility()
        if q != None
            sleepArmed = ArmSleepHook(q as Form)
        endif
    else
        DisarmMealAbility()
        if q != None
            q.UnregisterForSleep()
        endif
    endif
    bool kill = RotM_Exit.ArmKillHook(akAlias)
    RotM_Craft.ArmCraftHook(akAlias)
    Debug.Trace("RotM_Needs: rearm survival" + RotM_Panel.LogBool(survival) + " meal" + RotM_Panel.LogBool(meal) + " sleep" + RotM_Panel.LogBool(sleepArmed) + " kill" + RotM_Panel.LogBool(kill) + " event=" + asEvent)
    RotM_Exit.TraceAliasFill()
EndFunction

; Comer/beber: o efeito aplicado ao jogador diz o que ele ingeriu (ver cabecalho).
; Chamado pelo RotM_MealEffect (ActiveMagicEffect do MGEF 0x802) desde D040 - a
; classificacao e o portao continuam AQUI, num dono so.
Function HandleMagicEffect(MagicEffect akEffect) global
    if !IsEnabledCached()
        return
    endif
    if akEffect == None
        return
    endif
    Form ef = akEffect as Form
    string kind = GetEffectKindName(ef)
    ; "other" (every spell and potion) leaves no line: only food and drink are events of this
    ; module (C1, E3: the `effect apply kind=other` line left the hot path).
    if kind == "other"
        return
    endif
    ; ENTRADA do evento (D031): sem esta linha a rodada nao separa "o evento nao
    ; chegou" de "chegou e o filtro rejeitou".
    Debug.Trace("RotM_Needs: effect apply kind=" + kind)
    ; One food = one meal: a dish with two listed effects (Vegetable Soup) fires this event
    ; once per effect in the same frame, so a second hit inside the window is dropped.
    if IsDuplicateIngest(kind)
        Debug.Trace("RotM_Needs: effect duplicate kind=" + kind + " ignored")
        return
    endif
    if kind == "food"
        ApplyMealToFollowers()
        TraceAllFollowers("meal")
        return
    endif
    if kind == "drink"
        ApplyDrinkToFollowers()
        TraceAllFollowers("drink")
    endif
EndFunction

; Window (real seconds) inside which effects of the same kind count as one ingestion. All the
; effects of one consumed item are applied together; two separate items cannot be eaten that fast.
float Function GetIngestWindow() global
    return 0.5
EndFunction

; True when the same kind was already counted inside the window. Real time restarts at every
; game launch, so a stored stamp in the future (now < last) is treated as stale.
bool Function IsDuplicateIngest(string asKind) global
    string ingestKey = "RotM_ingest_last_" + asKind
    float now = Utility.GetCurrentRealTime()
    float last = StorageUtil.GetFloatValue(None, ingestKey, -100.0)
    StorageUtil.SetFloatValue(None, ingestKey, now)
    if now >= last && now - last < GetIngestWindow()
        return true
    endif
    return false
EndFunction

; "food", "drink" ou "other" - uma classificacao por efeito aplicado, e a mesma
; que decide o que atende. comida = familia Food*, bebida = o marcador medido no
; Skyrim.esm (FoodDamageStaminaRate 0x0010C645); pocao usa AlchRestore* e cai em
; "other" de proposito (nao e refeicao).
string Function GetEffectKindName(Form akEffect) global
    if IsFoodEffect(akEffect)
        return "food"
    endif
    if IsDrinkEffect(akEffect)
        return "drink"
    endif
    return "other"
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

; Inicio do sono: o evento traz o inicio em dias de jogo (Form.psc l. 102). A linha de
; ENTRADA do evento (D031) separa "o evento nao chegou ao script da quest" de "chegou e
; nao havia inicio" na rodada.
Function HandleSleepStart(float afSleepStartTime) global
    if !IsEnabled()
        return
    endif
    Debug.Trace("RotM_Needs: sleephook event=start")
    StorageUtil.SetFloatValue(None, GetKeySleepStart(), afSleepStartTime)
EndFunction

; Fim do sono: horas dormidas = tempo de JOGO decorrido; sem o inicio, nao aplica nada.
Function HandleSleepStop() global
    if !IsEnabled()
        return
    endif
    Debug.Trace("RotM_Needs: sleephook event=stop")
    float start = StorageUtil.GetFloatValue(None, GetKeySleepStart(), -1.0)
    StorageUtil.SetFloatValue(None, GetKeySleepStart(), -1.0)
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
