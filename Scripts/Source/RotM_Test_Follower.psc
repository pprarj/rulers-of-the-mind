Scriptname RotM_Test_Follower Hidden
; Rulers of the Mind - Fase 2 - harness de prova
; Chamado pelo Touchstone via CGF. Nao cria estado, so loga com prefixo RotM_.
; Todo log comeca com "RotM_" para filtro do Papyrus.0.log.

Function Dump(Actor akActor, string tag) global
    RotM_Follower.TraceFollower(akActor, tag)
EndFunction

Function DumpAll(string tag) global
    RotM_Follower.TraceAll(tag)
EndFunction

Function Ping(string tag) global
    Debug.Trace("RotM_Test_Follower: " + tag + " ping")
    DumpAll(tag + "-all")
EndFunction

; Helper to call from console without Actor param: dumps followers count
Function DumpFollowers(string tag) global
    Actor[] a = RotM_Follower.GetFollowers()
    int n = a.Length
    Debug.Trace("RotM_Test_Follower: " + tag + " Followers=" + n)
    int i = 0
    while i < n
        Actor ak = a[i]
        string name = ""
        if ak
            name = ak.GetDisplayName()
            if name == ""
                ActorBase ab = ak.GetActorBase()
                if ab
                    name = ab.GetName()
                endif
            endif
        endif
        Debug.Trace("RotM_Test_Follower: " + tag + " [" + i + "] " + name)
        i += 1
    endWhile
EndFunction
