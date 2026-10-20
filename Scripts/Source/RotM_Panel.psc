Scriptname RotM_Panel Hidden
; Rulers of the Mind - Fase 3 E1 - quadro via WebUI do Lodestone (D-27)
; Hidden cria view quando WebUIAvailable, aguarda WebUIIsViewReady,
; chama WebUICall/Show/Hide, registra WebUIRegisterListener para fechar.
; Backend escolhido pelo Lodestone (Meridian preferido, Prisma fallback - fronteira 9).
; Sem C++ proprio, so Papyrus via Lodestone.psc WebUI* (1048-1403).
; G4: um painel por vez, sem tomar foco (nao chama WebUIFocusView).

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
    Debug.Trace("RotM_Panel: " + msg + " backend=" + backend + " viewState=" + viewState + " available=" + avail)
EndFunction

; Ensure view exists and is ready. Returns true when WebUICall can be delivered.
; Calls WebUICreateView if needed, polls WebUIIsViewReady, registers listener for close.
bool Function EnsureView() global
    if !Lodestone.WebUIAvailable()
        LogMsg("EnsureView skipped - no backend")
        return false
    endif

    string viewId = GetViewId()
    string viewPath = GetViewPath()

    bool created = Lodestone.WebUICreateView(viewId, viewPath)
    LogMsg("WebUICreateView id=" + viewId + " path=" + viewPath + " accepted=" + created)

    int tries = 0
    while tries < 50 && !Lodestone.WebUIIsViewReady(viewId)
        Utility.Wait(0.1)
        tries += 1
    endWhile
    tries += 1

    bool ready = Lodestone.WebUIIsViewReady(viewId)
    int vs = Lodestone.WebUIGetViewState(viewId)
    string readyStr = "false"
    if ready
        readyStr = "true"
    endif
    LogMsg("EnsureView ready=" + readyStr + " tries=" + tries + " viewState=" + vs)

    if !ready
        return false
    endif

    string closeJs = GetCloseJs()
    string closeEv = GetCloseEvent()
    bool regClose = Lodestone.WebUIRegisterListener(viewId, closeJs, closeEv)
    string regCloseStr = "false"
    if regClose
        regCloseStr = "true"
    endif
    LogMsg("WebUIRegisterListener close js=" + closeJs + " ev=" + closeEv + " ok=" + regCloseStr)

    string readyJs = GetReadyJs()
    string readyEv = GetReadyEvent()
    bool regReady = Lodestone.WebUIRegisterListener(viewId, readyJs, readyEv)
    string regReadyStr = "false"
    if regReady
        regReadyStr = "true"
    endif
    LogMsg("WebUIRegisterListener ready js=" + readyJs + " ev=" + readyEv + " ok=" + regReadyStr)

    return ready
EndFunction

; Show panel with JSON payload. Payload is plain string (JSON) delivered as single arg
; to window.RotMPanelUpdate(json) in the page. Call only after EnsureView ready.
bool Function ShowPanel(string json) global
    if !EnsureView()
        LogMsg("ShowPanel abort - EnsureView false")
        return false
    endif
    string viewId = GetViewId()
    bool called = Lodestone.WebUICall(viewId, "RotMPanelUpdate", json)
    string calledStr = "false"
    if called
        calledStr = "true"
    endif
    LogMsg("WebUICall RotMPanelUpdate ok=" + calledStr + " jsonLen=" + StringUtil.GetLength(json))
    bool shown = Lodestone.WebUIShow(viewId)
    string shownStr = "false"
    if shown
        shownStr = "true"
    endif
    LogMsg("WebUIShow ok=" + shownStr + " json=" + json)
    if called && shown
        return true
    endif
    return false
EndFunction

; Hide panel without destroying it. Safe to call when no backend or view not visible.
bool Function HidePanel() global
    string viewId = GetViewId()
    bool hidden = Lodestone.WebUIHide(viewId)
    string hs = "false"
    if hidden
        hs = "true"
    endif
    LogMsg("WebUIHide ok=" + hs)
    return hidden
EndFunction

; Destroy view and free listeners. Use on game load if recreating from scratch.
bool Function DestroyPanel() global
    string viewId = GetViewId()
    bool destroyed = Lodestone.WebUIDestroyView(viewId)
    string ds = "false"
    if destroyed
        ds = "true"
    endif
    LogMsg("WebUIDestroyView ok=" + ds)
    return destroyed
EndFunction

; Convenience for Touchstone / Papyrus.0.log filtering: open with hello payload, log backend.
Function TraceOpen(string tag, string json) global
    string backend = Lodestone.WebUIGetBackend()
    LogMsg("TraceOpen tag=" + tag + " backend=" + backend)
    bool ok = ShowPanel(json)
    string okStr = "false"
    if ok
        okStr = "true"
    endif
    LogMsg("TraceOpen result ok=" + okStr + " tag=" + tag)
EndFunction

Function TraceClose(string tag) global
    LogMsg("TraceClose tag=" + tag)
    bool ok = HidePanel()
    string okStr = "false"
    if ok
        okStr = "true"
    endif
    LogMsg("TraceClose result ok=" + okStr + " tag=" + tag)
EndFunction

; Close handler for consumer: hosting quest/alias should do
;   RegisterForModEvent("RotMPanelClose", "OnRotMPanelClose")
; and in OnModEvent hide. Hidden itself has no instance to receive events,
; so the listener registered in EnsureView just ensures the bridge emits the
; mod event; the host instance handles it.
; Keeping the comment here so the contract is visible from source.
