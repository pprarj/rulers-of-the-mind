Scriptname RotM_Wallet Hidden
; Rulers of the Mind - Fase 5 - carteira e autonomia economica (D-7/D-8/D-9/D-25)
; E1: dois contadores por follower, co-save do SKSE via StorageUtil (ObjKey None), chaves RotM_wallet_*
;     chaves wallet_received_<stableId> / wallet_earned_<stableId> via RotM_Derive.GetStableIdentity
;     default 0, nao-negativo, clamp. API: GetGoldReceived/Earned/Total, SpendGold earned-first,
;     GiveGoldFromPlayer (received). Log RotM_Wallet: <stableId> received=<r> earned=<e> total=<t>
; E2: saque autonomo - quando ShouldActAutonomously autoriza (Fase 4 E3 housecarl PlayerHousecarlFaction 0xA2C8D + approval<=-50, D012)
;     loot para earned por evento sem polling (funcao chamada por evento, sem loop). Leal bloqueia.
;     Log RotM_Wallet: loot <stableId> earned+<n> total=<t>
; E3: compra/venda presencial + recusa/protecao (D-7/D-8/D-9) - so mesma cell/distancia curta e horario
;     8-20 via GetCurrentGameTime + IsInFaction MerchantFaction 0x51596. Fora -> recusa vendor_closed|too_far
;     wallet intacta. Debita/credita earned primeiro. D-8: ShouldTrade/IsProtectedItem (equipado/keyword)
;     como flag; se superficie A-1/A-2 negativa (medida: EquipVeto so equipa, Barter/ContainerMenu sem veto),
;     entrega flag sem fingir bloqueio (contador puro + pendencia registrada).
; Revisao 26 mapa linha 5. D-25 dois contadores com earned-first, P-12, A-1/A-2 medidos antes de propor D-8.

; ---- file / keys ----

string Function GetReceivedKeyPrefix() global
    return "RotM_wallet_received_"
EndFunction

string Function GetEarnedKeyPrefix() global
    return "RotM_wallet_earned_"
EndFunction

string Function GetReceivedKeyForStableId(string stableId) global
    if stableId == ""
        return ""
    endif
    return GetReceivedKeyPrefix() + stableId
EndFunction

string Function GetEarnedKeyForStableId(string stableId) global
    if stableId == ""
        return ""
    endif
    return GetEarnedKeyPrefix() + stableId
EndFunction

string Function GetReceivedKey(Actor akActor) global
    if akActor == None
        return ""
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return ""
    endif
    return GetReceivedKeyForStableId(sid)
EndFunction

string Function GetEarnedKey(Actor akActor) global
    if akActor == None
        return ""
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return ""
    endif
    return GetEarnedKeyForStableId(sid)
EndFunction

; ---- clamp ----

int Function ClampWallet(int value) global
    if value < 0
        return 0
    endif
    return value
EndFunction

; ---- core get/set ----

int Function GetGoldReceivedByStableId(string stableId) global
    if stableId == ""
        return 0
    endif
    string jKey = GetReceivedKeyForStableId(stableId)
    int v = 0
    if StorageUtil.HasIntValue(None, jKey)
        v = StorageUtil.GetIntValue(None, jKey, 0)
    else
        v = 0
    endif
    v = ClampWallet(v)
    return v
EndFunction

int Function GetGoldReceived(Actor akActor) global
    if akActor == None
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return 0
    endif
    return GetGoldReceivedByStableId(sid)
EndFunction

int Function GetGoldEarnedByStableId(string stableId) global
    if stableId == ""
        return 0
    endif
    string jKey = GetEarnedKeyForStableId(stableId)
    int v = 0
    if StorageUtil.HasIntValue(None, jKey)
        v = StorageUtil.GetIntValue(None, jKey, 0)
    else
        v = 0
    endif
    v = ClampWallet(v)
    return v
EndFunction

int Function GetGoldEarned(Actor akActor) global
    if akActor == None
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return 0
    endif
    return GetGoldEarnedByStableId(sid)
EndFunction

int Function GetGoldTotalByStableId(string stableId) global
    if stableId == ""
        return 0
    endif
    int r = GetGoldReceivedByStableId(stableId)
    int e = GetGoldEarnedByStableId(stableId)
    return r + e
EndFunction

int Function GetGoldTotal(Actor akActor) global
    if akActor == None
        return 0
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return 0
    endif
    return GetGoldTotalByStableId(sid)
EndFunction

; Sum by AdjustIntValue; a counter never stays below zero.
Function AdjustGoldReceivedByStableId(string stableId, int delta) global
    string jKey = GetReceivedKeyForStableId(stableId)
    if StorageUtil.AdjustIntValue(None, jKey, delta) < 0
        StorageUtil.SetIntValue(None, jKey, 0)
    endif
EndFunction

Function AdjustGoldEarnedByStableId(string stableId, int delta) global
    string jKey = GetEarnedKeyForStableId(stableId)
    if StorageUtil.AdjustIntValue(None, jKey, delta) < 0
        StorageUtil.SetIntValue(None, jKey, 0)
    endif
EndFunction

Function SetGoldReceivedByStableId(string stableId, int value) global
    if stableId == ""
        return
    endif
    int clamped = ClampWallet(value)
    string jKey = GetReceivedKeyForStableId(stableId)
    StorageUtil.SetIntValue(None, jKey, clamped)
EndFunction

Function SetGoldEarnedByStableId(string stableId, int value) global
    if stableId == ""
        return
    endif
    int clamped = ClampWallet(value)
    string jKey = GetEarnedKeyForStableId(stableId)
    StorageUtil.SetIntValue(None, jKey, clamped)
EndFunction

; ---- trace ----

Function TraceWalletByStableId(string stableId, string tag) global
    int r = GetGoldReceivedByStableId(stableId)
    int e = GetGoldEarnedByStableId(stableId)
    int t = r + e
    Debug.Trace("RotM_Wallet: " + tag + " " + stableId + " received=" + r + " earned=" + e + " total=" + t)
EndFunction

Function TraceWallet(Actor akActor, string tag) global
    if akActor == None
        Debug.Trace("RotM_Wallet: " + tag + " None received=0 earned=0 total=0")
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        Debug.Trace("RotM_Wallet: " + tag + " NoneSid received=0 earned=0 total=0")
        return
    endif
    int r = GetGoldReceivedByStableId(sid)
    int e = GetGoldEarnedByStableId(sid)
    int t = r + e
    Debug.Trace("RotM_Wallet: " + sid + " received=" + r + " earned=" + e + " total=" + t + " tag=" + tag)
EndFunction

; ============================================================
; E1 - carteira: give, add earned, spend earned-first
; ============================================================

; Ouro recebido do jogador -> contador received. Nao mexe no inventario vanilla (D-8: intocavel).
Function GiveGoldFromPlayerByStableId(string stableId, int amount) global
    if stableId == ""
        return
    endif
    if amount <= 0
        TraceWalletByStableId(stableId, "give_ignored")
        return
    endif
    AdjustGoldReceivedByStableId(stableId, amount)
    int r = GetGoldReceivedByStableId(stableId)
    int e = GetGoldEarnedByStableId(stableId)
    int t = r + e
    Debug.Trace("RotM_Wallet: " + stableId + " received=" + r + " earned=" + e + " total=" + t + " give+" + amount)
EndFunction

Function GiveGoldFromPlayer(Actor akActor, int amount) global
    if akActor == None
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return
    endif
    GiveGoldFromPlayerByStableId(sid, amount)
EndFunction

; Ouro ganho (saque, venda) -> contador earned.
Function AddEarnedGoldByStableId(string stableId, int amount) global
    if stableId == ""
        return
    endif
    if amount <= 0
        TraceWalletByStableId(stableId, "addEarned_ignored")
        return
    endif
    AdjustGoldEarnedByStableId(stableId, amount)
    int r = GetGoldReceivedByStableId(stableId)
    int e = GetGoldEarnedByStableId(stableId)
    int t = r + e
    Debug.Trace("RotM_Wallet: " + stableId + " received=" + r + " earned=" + e + " total=" + t + " earned+" + amount)
EndFunction

Function AddEarnedGold(Actor akActor, int amount) global
    if akActor == None
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return
    endif
    AddEarnedGoldByStableId(sid, amount)
EndFunction

; Gasta gold: earned primeiro, depois received. Retorna true se tinha saldo suficiente.
bool Function SpendGoldByStableId(string stableId, int amount) global
    if stableId == ""
        return false
    endif
    if amount <= 0
        return true
    endif
    int r = GetGoldReceivedByStableId(stableId)
    int e = GetGoldEarnedByStableId(stableId)
    int t = r + e
    if amount > t
        Debug.Trace("RotM_Wallet: " + stableId + " received=" + r + " earned=" + e + " total=" + t + " spend_fail amount=" + amount)
        return false
    endif
    int fromEarned = amount
    if fromEarned > e
        fromEarned = e
    endif
    int fromReceived = amount - fromEarned
    AdjustGoldEarnedByStableId(stableId, -fromEarned)
    AdjustGoldReceivedByStableId(stableId, -fromReceived)
    int r2 = GetGoldReceivedByStableId(stableId)
    int e2 = GetGoldEarnedByStableId(stableId)
    int t2 = r2 + e2
    Debug.Trace("RotM_Wallet: " + stableId + " received=" + r2 + " earned=" + e2 + " total=" + t2 + " spend-" + amount + " fromEarned=" + fromEarned + " fromReceived=" + fromReceived)
    return true
EndFunction

bool Function SpendGold(Actor akActor, int amount) global
    if akActor == None
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return false
    endif
    return SpendGoldByStableId(sid, amount)
EndFunction

; Fase 6 E2 (D-25/D-7 craft): gasta SO do contador earned - craft proprio e
; trabalho do follower, entao nao alcanca o ouro que o jogador deu (received).
; false quando earned < amount; nesse caso nenhum dos dois contadores muda.
bool Function SpendEarnedGoldByStableId(string stableId, int amount) global
    if stableId == ""
        return false
    endif
    if amount <= 0
        return true
    endif
    int paid = GetGoldEarnedByStableId(stableId)
    if amount > paid
        int r0 = GetGoldReceivedByStableId(stableId)
        Debug.Trace("RotM_Wallet: " + stableId + " earned=" + paid + " received=" + r0 + " spend_earned_fail amount=" + amount)
        return false
    endif
    AdjustGoldEarnedByStableId(stableId, -amount)
    int r = GetGoldReceivedByStableId(stableId)
    int e = GetGoldEarnedByStableId(stableId)
    Debug.Trace("RotM_Wallet: " + stableId + " received=" + r + " earned=" + e + " total=" + (r + e) + " spend_earned-" + amount)
    return true
EndFunction

bool Function SpendEarnedGold(Actor akActor, int amount) global
    if akActor == None
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return false
    endif
    return SpendEarnedGoldByStableId(sid, amount)
EndFunction

; Limpa carteira (para teste/isolamento). Nao e saida D-19.
bool Function ClearWalletByStableId(string stableId) global
    if stableId == ""
        return false
    endif
    string kR = GetReceivedKeyForStableId(stableId)
    string kE = GetEarnedKeyForStableId(stableId)
    bool okR = StorageUtil.UnsetIntValue(None, kR)
    bool okE = StorageUtil.UnsetIntValue(None, kE)
    Debug.Trace("RotM_Wallet: " + stableId + " clear received=" + okR + " earned=" + okE)
    return okR || okE
EndFunction

bool Function ClearWallet(Actor akActor) global
    if akActor == None
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akActor)
    if sid == ""
        return false
    endif
    return ClearWalletByStableId(sid)
EndFunction

; ============================================================
; E2 - saque autonomo (D-7) por evento sem polling
; ============================================================
; Evento sem polling: funcao chamada por evento (ex.: loot, OnItemAdded do container,
; ou gatilho de autonomia). Nao ha RegisterForUpdate/Wait. O gating e ShouldActAutonomously
; (Fase 4 E3: housecarl com approval<=-50 -> false). Leal bloqueado.
; Se o traco futuro parametrizar saque, esta funcao ganha peso; hoje e traco stub (aprovacao).

bool Function TryAutoLootGoldByStableId(string stableId, bool isHousecarl, int approval, int amount) global
    if stableId == ""
        return false
    endif
    if amount <= 0
        return false
    endif
    bool canAct = RotM_Approval.ShouldActAutonomouslyByStableId(stableId, isHousecarl, approval)
    if !canAct
        int r = GetGoldReceivedByStableId(stableId)
        int e = GetGoldEarnedByStableId(stableId)
        int t = r + e
        Debug.Trace("RotM_Wallet: loot " + stableId + " blocked approval=" + approval + " housecarl=" + isHousecarl + " total=" + t)
        return false
    endif
    AddEarnedGoldByStableId(stableId, amount)
    int r2 = GetGoldReceivedByStableId(stableId)
    int e2 = GetGoldEarnedByStableId(stableId)
    int t2 = r2 + e2
    Debug.Trace("RotM_Wallet: loot " + stableId + " earned+" + amount + " total=" + t2)
    return true
EndFunction

bool Function TryAutoLootGold(Actor akFollower, int amount) global
    if akFollower == None
        return false
    endif
    if amount <= 0
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akFollower)
    if sid == ""
        return false
    endif
    bool isH = RotM_Panel.IsHousecarl(akFollower)
    ; D028/D054: the loot gate reads the EFFECTIVE approval (stored + needs shift), the same
    ; value ShouldActAutonomously reads, not the stored one.
    int ap = RotM_Approval.GetApproval(akFollower)
    int eff = RotM_Approval.GetEffectiveApprovalByStableId(sid, ap, RotM_Approval.GetNeedsShift(akFollower))
    return TryAutoLootGoldByStableId(sid, isH, eff, amount)
EndFunction

; ---- C3 E3 (D054): the game trigger of the loot ----
; The follower gets the ability RotM_MealAbility (same MGEF as the player's meal hook) and its
; RotM_MealEffect registers an inventory filter on Gold; OnItemAdded reaches HandleGoldAdded.
; Source container: the player = a gift (not loot, ignored here); anything else (corpse, chest,
; the ground) = loot. No polling.
Function HandleGoldAdded(Actor akFollower, int aiCount, ObjectReference akSource) global
    if akFollower == None || aiCount <= 0
        return
    endif
    string sid = RotM_Derive.GetStableIdentity(akFollower)
    bool isF = RotM_Follower.IsFollower(akFollower)
    bool fromPlayer = akSource != None && akSource == (Game.GetPlayer() as ObjectReference)
    Debug.Trace("RotM_Wallet: goldadded sid=" + sid + " count=" + aiCount + " fromplayer" + RotM_Panel.LogBool(fromPlayer) + " isfollower" + RotM_Panel.LogBool(isF))
    if !isF || fromPlayer
        return
    endif
    TryAutoLootGold(akFollower, aiCount)
EndFunction

Function ArmLootAbility(Actor[] akFollowers) global
    Spell ability = RotM_Needs.GetMealAbility()
    if ability == None
        return
    endif
    int i = 0
    while i < akFollowers.Length
        Actor a = akFollowers[i]
        if a != None && a != Game.GetPlayer() && !a.HasSpell(ability)
            bool added = a.AddSpell(ability, false)
            Debug.Trace("RotM_Wallet: lootability sid=" + RotM_Derive.GetStableIdentity(a) + " added" + RotM_Panel.LogBool(added))
        endif
        i += 1
    endWhile
EndFunction

Function DisarmLootAbility(Actor akActor) global
    Spell ability = RotM_Needs.GetMealAbility()
    if ability == None || akActor == None || akActor == Game.GetPlayer()
        return
    endif
    if akActor.HasSpell(ability)
        akActor.RemoveSpell(ability)
        Debug.Trace("RotM_Wallet: lootability removed sid=" + RotM_Derive.GetStableIdentity(akActor))
    endif
EndFunction

; Variante direta para teste: aplica loot sem passar por ShouldAct (usar com controle).
Function AddLootGoldForTestByStableId(string stableId, int amount) global
    AddEarnedGoldByStableId(stableId, amount)
    int r = GetGoldReceivedByStableId(stableId)
    int e = GetGoldEarnedByStableId(stableId)
    int t = r + e
    Debug.Trace("RotM_Wallet: loot " + stableId + " earned+" + amount + " total=" + t + " test")
EndFunction

; ============================================================
; E3 - compra/venda presencial + recusa/protecao (D-7/D-8/D-9)
; ============================================================
; D-9: so presencial, vendedor em horario de trabalho, nunca por script abstraido.
; Heuristica documentada (criterio): mesma cell OU distancia < 1024, horario 8-20 via
; Utility.GetCurrentGameTime (dias *24), e vendedor IsInFaction JobMerchantFaction 0x51596.
; Fora -> recusa vendor_closed|too_far|no_vendor, wallet intacta.
; D-8: ShouldTrade (flag) e IsProtectedItem (equipado/keyword) - se superficie A-1/A-2 negativa,
; entrega flag sem fingir bloqueio (consumidor decide). Medicao A-1/A-2: EquipVeto so equipa
; (ActorEquipManager::EquipObject), BarterMenu/ContainerMenu/GiftMenu sem veto nativo - ver
; Dev/Medicao/Fase-5-E1/A1A2-scout.md. Nao ha OnBarterVeto/ContainerVeto em Papyrus.

Faction Function GetMerchantFaction() global
    Form f = Game.GetFormFromFile(0x00051596, "Skyrim.esm")
    return f as Faction
EndFunction

bool Function IsVendor(Actor akVendor) global
    if akVendor == None
        return false
    endif
    Faction mf = GetMerchantFaction()
    if mf == None
        return false
    endif
    return akVendor.IsInFaction(mf)
EndFunction

bool Function IsVendorOpenHours() global
    float gt = Utility.GetCurrentGameTime()
    float dayFrac = gt - Math.Floor(gt)
    float hour = dayFrac * 24.0
    if hour >= 8.0 && hour < 20.0
        return true
    endif
    return false
EndFunction

bool Function IsNearby(Actor akFollower, Actor akVendor) global
    if akFollower == None || akVendor == None
        return false
    endif
    Cell cF = akFollower.GetParentCell()
    Cell cV = akVendor.GetParentCell()
    if cF != None && cV != None && cF == cV
        return true
    endif
    float d = akFollower.GetDistance(akVendor)
    if d < 1024.0
        return true
    endif
    return false
EndFunction

string Function GetTradeRefusalReason(Actor akFollower, Actor akVendor) global
    if akVendor == None
        return "no_vendor"
    endif
    if !IsVendor(akVendor)
        return "no_vendor"
    endif
    if !IsVendorOpenHours()
        return "vendor_closed"
    endif
    if !IsNearby(akFollower, akVendor)
        return "too_far"
    endif
    return ""
EndFunction

bool Function ShouldTrade(Actor akFollower, Actor akVendor) global
    string reason = GetTradeRefusalReason(akFollower, akVendor)
    return reason == ""
EndFunction

; D-9/D054: the stable id has no Actor, so the follower is looked up among the current group and
; its PRESENCE is checked like the Actor variants do. Not in the group = absent = refused.
Actor Function FindFollowerByStableId(string stableId) global
    Actor[] fs = RotM_Follower.GetFollowers()
    int i = 0
    while i < fs.Length
        if fs[i] != None && RotM_Derive.GetStableIdentity(fs[i]) == stableId
            return fs[i]
        endif
        i += 1
    endWhile
    return None
EndFunction

string Function GetTradeRefusalReasonByStableId(string stableId, Actor akVendor) global
    Actor f = FindFollowerByStableId(stableId)
    if f == None
        return "follower_absent"
    endif
    return GetTradeRefusalReason(f, akVendor)
EndFunction

bool Function ShouldTradeByStableId(string stableId, Actor akVendor) global
    return GetTradeRefusalReasonByStableId(stableId, akVendor) == ""
EndFunction

; Protecao de valioso: equipado ou keyword cara. Sem veto de container nativo (A-1/A-2 negativa),
; esta funcao e flag para o consumidor; o bloqueio real e reequip/substitute futuro via EquipVeto
; quando for equipagem, nao troca.
bool Function IsProtectedItem(Actor akFollower, Form akItem) global
    if akFollower == None || akItem == None
        return false
    endif
    if akFollower.IsEquipped(akItem)
        return true
    endif
    ; keyword de valor: ex. ArmorJewelry / Weapon etc pode vir aqui; por ora so equipado protege
    ; Extensao futura: HasKeyword WornHasKeyword para VendorItemArrow etc
    return false
EndFunction

; Compra: follower paga price ao vendor. Debita earned primeiro. So se presencial+horario.
bool Function TryPurchaseByStableId(string stableId, Actor akVendor, int price) global
    if stableId == ""
        return false
    endif
    if price <= 0
        return false
    endif
    string vendorId = ""
    if akVendor
        vendorId = RotM_Derive.GetStableIdentity(akVendor)
        if vendorId == ""
            vendorId = akVendor.GetDisplayName()
        endif
    endif
    string reason = GetTradeRefusalReasonByStableId(stableId, akVendor)
    if reason != ""
        int r = GetGoldReceivedByStableId(stableId)
        int e = GetGoldEarnedByStableId(stableId)
        int t = r + e
        Debug.Trace("RotM_Wallet: barter " + stableId + " vendor=" + vendorId + " ok=0 reason=" + reason + " price=" + price + " total=" + t)
        return false
    endif
    bool ok = SpendGoldByStableId(stableId, price)
    int r2 = GetGoldReceivedByStableId(stableId)
    int e2 = GetGoldEarnedByStableId(stableId)
    int t2 = r2 + e2
    string okStr = "0"
    if ok
        okStr = "1"
    endif
    Debug.Trace("RotM_Wallet: barter " + stableId + " vendor=" + vendorId + " ok=" + okStr + " total=" + t2 + " price=" + price)
    return ok
EndFunction

bool Function TryPurchase(Actor akFollower, Actor akVendor, int price) global
    if akFollower == None
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akFollower)
    if sid == ""
        return false
    endif
    string reason = GetTradeRefusalReason(akFollower, akVendor)
    string vendorId = ""
    if akVendor
        vendorId = RotM_Derive.GetStableIdentity(akVendor)
        if vendorId == ""
            vendorId = akVendor.GetDisplayName()
        endif
        if vendorId == ""
            vendorId = "vendor"
        endif
    else
        vendorId = "None"
    endif
    if reason != ""
        int r = GetGoldReceivedByStableId(sid)
        int e = GetGoldEarnedByStableId(sid)
        int t = r + e
        Debug.Trace("RotM_Wallet: barter " + sid + " vendor=" + vendorId + " ok=0 reason=" + reason + " price=" + price + " total=" + t)
        return false
    endif
    bool ok = SpendGoldByStableId(sid, price)
    int r2 = GetGoldReceivedByStableId(sid)
    int e2 = GetGoldEarnedByStableId(sid)
    int t2 = r2 + e2
    string okStr = "0"
    if ok
        okStr = "1"
    endif
    Debug.Trace("RotM_Wallet: barter " + sid + " vendor=" + vendorId + " ok=" + okStr + " total=" + t2 + " price=" + price)
    return ok
EndFunction

; Venda: follower recebe price do vendor (earned). So se presencial+horario.
bool Function TrySaleByStableId(string stableId, Actor akVendor, int price) global
    if stableId == ""
        return false
    endif
    if price <= 0
        return false
    endif
    string reason = GetTradeRefusalReasonByStableId(stableId, akVendor)
    string vendorId = ""
    if akVendor
        vendorId = RotM_Derive.GetStableIdentity(akVendor)
        if vendorId == ""
            vendorId = akVendor.GetDisplayName()
        endif
    endif
    if reason != ""
        int r = GetGoldReceivedByStableId(stableId)
        int e = GetGoldEarnedByStableId(stableId)
        int t = r + e
        Debug.Trace("RotM_Wallet: barter " + stableId + " vendor=" + vendorId + " ok=0 reason=" + reason + " sale=" + price + " total=" + t)
        return false
    endif
    AddEarnedGoldByStableId(stableId, price)
    int r2 = GetGoldReceivedByStableId(stableId)
    int e2 = GetGoldEarnedByStableId(stableId)
    int t2 = r2 + e2
    Debug.Trace("RotM_Wallet: barter " + stableId + " vendor=" + vendorId + " ok=1 total=" + t2 + " sale=" + price)
    return true
EndFunction

bool Function TrySale(Actor akFollower, Actor akVendor, int price) global
    if akFollower == None
        return false
    endif
    string sid = RotM_Derive.GetStableIdentity(akFollower)
    if sid == ""
        return false
    endif
    string reason = GetTradeRefusalReason(akFollower, akVendor)
    string vendorId = ""
    if akVendor
        vendorId = RotM_Derive.GetStableIdentity(akVendor)
        if vendorId == ""
            vendorId = akVendor.GetDisplayName()
        endif
        if vendorId == ""
            vendorId = "vendor"
        endif
    else
        vendorId = "None"
    endif
    if reason != ""
        int r = GetGoldReceivedByStableId(sid)
        int e = GetGoldEarnedByStableId(sid)
        int t = r + e
        Debug.Trace("RotM_Wallet: barter " + sid + " vendor=" + vendorId + " ok=0 reason=" + reason + " sale=" + price + " total=" + t)
        return false
    endif
    AddEarnedGoldByStableId(sid, price)
    int r2 = GetGoldReceivedByStableId(sid)
    int e2 = GetGoldEarnedByStableId(sid)
    int t2 = r2 + e2
    Debug.Trace("RotM_Wallet: barter " + sid + " vendor=" + vendorId + " ok=1 total=" + t2 + " sale=" + price)
    return true
EndFunction

; Alias para criterio: compra/venda generica (legibilidade)
bool Function TryBarterPurchase(Actor akFollower, Actor akVendor, int price) global
    return TryPurchase(akFollower, akVendor, price)
EndFunction

bool Function TryBarterSale(Actor akFollower, Actor akVendor, int price) global
    return TrySale(akFollower, akVendor, price)
EndFunction
