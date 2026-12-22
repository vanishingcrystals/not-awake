Attribute VB_Name = "modPara"
' Sleep paralysis, false awakenings and the ending.
Option Explicit

Private paraFear As Double
Private paraMove As Double
Private paraGood As Long
Private paraPrompt As Long           ' 0 none, else the A_ action expected
Private paraPromptUntil As Double
Private paraT0 As Double
Private paraLastMs As Double
Private paraLastBreathMs As Double
Private paraOnset As Boolean
Private paraFrame As Long
Private paraSaidMs As Double          ' when the last line of words went up
Private Const BREATH_PERIOD As Double = 4200#

Public Sub EnterParalysis(ByVal onset As Boolean)
    paraFear = IIf(onset, 10, 22)
    paraMove = 0: paraGood = 0: paraPrompt = 0
    paraT0 = NowMs(): paraLastMs = paraT0: paraLastBreathMs = paraT0
    paraOnset = onset
    If gNode < 1 Then gNode = NodeIndex("NA_BED")
    gMode = M_PARA
    MarkVisited "NULL"
    AddEvent "paralysis"
    AddMood -2, -2
    PlayAmb "amb_null"
    StopMusic
    ParaRender
    Say Pick(IIf(onset, "para_onset", "para_wake"))
    paraSaidMs = NowMs()
End Sub

Private Function BreathPos(ByVal ms As Double) As Double
    ' -1 .. +1
    BreathPos = Sin(2# * 3.14159265 * ((ms - paraT0) Mod BREATH_PERIOD) / BREATH_PERIOD)
End Function

Public Sub ParaRender()
    Dim key As String, pos As Double, mark As Long, i As Long, frame As Long, u As Long, cx As Long, y As Long
    frame = Int(paraFear / 22)
    If frame > 4 Then frame = 4
    If frame < 0 Then frame = 0
    paraFrame = frame
    key = "NULL_F" & frame
    If paraFear > 62 And HasImage(key & "@warp") And (Int(NowMs() / 350) Mod 2 = 0) Then key = key & "@warp"
    BlitView key
    Vignette 0.6 + paraFear / 40#
    ' breathing bar
    If gMsgShown And NowMs() - paraSaidMs > 3800 Then ClearMessage
    If Not gMsgShown Then UIClear
    u = gUW \ 48                                   ' layout unit
    cx = gUW \ 2
    y = gUH \ 9
    pos = BreathPos(NowMs())
    mark = cx + Int(pos * 10 * u)
    UIFill cx - 11 * u, y - u - 2, cx + 11 * u, y + u + 2, UI_DIM
    UIFill cx - 11 * u, y, cx + 11 * u, y, U_LOW
    UIFill cx - 2 * u, y - u, cx - 2 * u, y + u, U_RULE
    UIFill cx + 2 * u, y - u, cx + 2 * u, y + u, U_RULE
    UIFill mark - 1, y - u + 1, mark + 1, y + u - 1, U_WHITE
    UIFill cx - 14 * u, y + u + 3, cx + 14 * u, y + 9 * u, UI_NONE
    ' progress
    i = Int(paraMove / 100# * 22 * u)
    If i > 0 Then UIFill cx - 11 * u, y + u + 4, cx - 11 * u + i, y + u + 6, U_SEL
    ' arrow prompt
    If paraPrompt <> 0 Then UICentre PromptGlyph(paraPrompt), y + 3 * u + 6, U_SEL, U_BLACK, u \ 2
    If gLucidity >= 60 And frame >= 2 And paraPrompt = 0 Then DrawCaption "turn your head", y + 3 * u + 8
    Present
End Sub

Private Function PromptGlyph(ByVal a As Long) As String
    Select Case a
        Case A_LEFT: PromptGlyph = "<"
        Case A_RIGHT: PromptGlyph = ">"
        Case A_FWD: PromptGlyph = "^"
        Case Else: PromptGlyph = "v"
    End Select
End Function

' realtime: called from the main loop every tick
Public Sub ParaTick()
    Dim nowT As Double, dt As Double
    nowT = NowMs()
    dt = (nowT - paraLastMs) / 1000#
    paraLastMs = nowT
    If dt > 1 Then dt = 1
    paraFear = paraFear + dt * 3.6
    If paraPrompt <> 0 And nowT > paraPromptUntil Then
        paraPrompt = 0: paraFear = paraFear + 8
    End If
    If CheckParaEnd() Then Exit Sub
    ParaRender
End Sub

Public Sub ParaAction(ByVal a As Long)
    Dim nowT As Double, pos As Double
    nowT = NowMs()
    If gStepMode Then
        ' step mode has no ticks, so use the elapsed time
        paraFear = paraFear + (nowT - paraLastMs) / 1000# * 2.4
        paraLastMs = nowT
    End If
    Select Case a
        Case A_USE
            pos = BreathPos(nowT)
            If Abs(pos) < 0.2 And nowT - paraLastBreathMs > 900 Then
                paraGood = paraGood + 1
                paraFear = paraFear - 9
                paraLastBreathMs = nowT
                PlaySfx "sfx_breath"
                If paraGood Mod 3 = 0 And paraPrompt = 0 Then
                    paraPrompt = Choose(RndInt(1, 4), A_LEFT, A_RIGHT, A_FWD, A_BACK)
                    paraPromptUntil = nowT + 1700
                End If
            Else
                paraFear = paraFear + 11                    ' mistimed breath
            End If
        Case A_LEFT, A_RIGHT, A_FWD, A_BACK
            If gLucidity >= 60 And paraFrame >= 2 And (a = A_LEFT Or a = A_RIGHT) And paraPrompt = 0 Then
                Confront
                Exit Sub
            End If
            If paraPrompt <> 0 Then
                If a = paraPrompt Then
                    paraMove = paraMove + 34
                    ShowMessage Pick("para_move")
                    paraSaidMs = nowT
                Else
                    paraFear = paraFear + 10
                End If
                paraPrompt = 0
            Else
                paraFear = paraFear + 4                     ' wrong key
            End If
        Case A_CHECK
            ShowMessage "You can't lift your arm to look at your watch."
            paraSaidMs = nowT
            AddLucidity 4
    End Select
    If paraFear < 0 Then paraFear = 0
    If CheckParaEnd() Then Exit Sub
    ParaRender
End Sub

Private Function CheckParaEnd() As Boolean
    Dim k As Long
    If paraMove >= 100 Then
        CheckParaEnd = True
        PlaySfx "sfx_breath"
        Say Pick("para_free")
        WaitMs 1200
        ClearMessage
        FadeTo 8, 50
        EnterFalseAwakening False
    ElseIf paraFear >= 112 Then
        CheckParaEnd = True
        AddEvent "sat"
        AddMood -3, -1
        Say Pick("para_sat")
        WaitMs 1200
        ClearMessage
        For k = 1 To 6
            SetFX 0, 0, (k Mod 2 = 1), 0
            Present
            WaitMs 90
        Next k
        SetFX 0, 0, False, 0
        AddLucidity -30
        FadeTo 8, 50
        EnterFalseAwakening True
    End If
End Function

' confronting it
Private Sub Confront()
    Dim k As Long
    AddEvent "confront"
    PlaySfx "sfx_grey"
    Say "You turn your head and look at it. It's very close."
    WaitMs 1200
    ClearMessage
    For k = 1 To 4
        BlitView "NULL_F4"
        SetFX 0, k, (k Mod 2 = 0), 1
        Present
        WaitMs 140
    Next k
    SetFX 0, 0, False, 0
    For k = 1 To 8
        BlitView "NULL_F4"
        CellsShowThrough k / 8#
        Present
        WaitMs 120
    Next k
    WaitMs 600
    If gPages = (2 ^ NPAGES - 1) And gStairDone Then
        TrueEnding
    Else
        AddLucidity 15
        Say Pick("confront_notyet")
        WaitMs 1800
        ClearMessage
        EnterFalseAwakening False
    End If
End Sub

' false awakening
Public Sub EnterFalseAwakening(ByVal forceDream As Boolean)
    Dim p As Double
    p = 0.5 + 0.04 * gNight
    If p > 0.75 Then p = 0.75
    gFalseIsDream = forceDream Or (Rnd < p)
    If gFalseIsDream Then
        gFalseAnom = Choose(RndInt(1, 4), "fa_bricked", "fa_tvface", "fa_window", "fa_sleeper")
    Else
        gFalseAnom = ""
    End If
    gMode = M_FALSE
    gDrvStage = 0
    gNode = NodeIndex("FA_BED")
    gFacing = 0
    PlayAmb ""
    PlaySfx "sfx_wake"
    gOther = False
    SetFX 0, 0, False, 0
    ClearMessage
    ComposeView
    FadeTo 0, 40
    ShowView
    Say Pick("fa_enter")
End Sub

Public Sub FalseGetUp()
    If gFalseIsDream Then
        AddEvent "false_awake"
        AddLucidity -10
        Say Pick("fa_fooled")
        WaitMs 1600
        gMode = M_WALK
        LinkTo RandomDreamZone("NULL"), "false"
    Else
        EndNight "woke"
    End If
End Sub

Public Sub FalseCheck()
    If gFalseIsDream Then
        AddEvent "lucid"
        AddLucidity 40
        Say Pick("fa_caught")
        WaitMs 1600
        gMode = M_WALK
        LinkTo RandomDreamZone("NULL"), "false"
    Else
        Say Pick("fa_real")
        WaitMs 1400
        EndNight "woke"
    End If
End Sub

' the true ending
' ending: the coat on the door, then the shed in daylight, then credits
Public Sub TrueEnding()
    Dim k As Long
    gEnded = True
    AddEvent "awake"
    gMode = M_END
    PlayAmb ""
    StaticLevel 0
    gOther = False
    SetFX 8, 0, False, 0
    ClearMessage
    If Not BlitView("NULL_F5") Then BlitView "NULL_F0"
    For k = 8 To 0 Step -1
        SetFX k, 0, False, 0
        Present
        WaitMs 110
    Next k
    PlayMusic "mus_end", False
    Say Pick("end_coat")
    WaitMs 4200
    Say Pick("end_coat2")
    WaitMs 4200
    ClearMessage
    FadeTo 8, 80
    gNode = NodeIndex("SHED_DOOR"): gFacing = 0
    If Not BlitView("SHED_DOOR_N@day") Then BlitView "SHED_DOOR_N"
    For k = 8 To 0 Step -1
        SetFX k, 0, False, IIf(k < 2, 1, 0)
        Present
        WaitMs 110
    Next k
    Say Pick("end_shed")
    WaitMs 4600
    If HasImage("CAR_IN@day") Then
        ClearMessage
        BlitView "CAR_IN@day"
        Present
        Say Pick("end_car")
        WaitMs 4600
    End If
    ClearMessage
    FadeTo 8, 90
    SetFX 0, 0, False, 0
    WriteJournal "awake"
    SaveState
    RollCredits
    gMode = M_CARD
    ClearMessage
    Clear U_BLACK
    UICentre "THE END", gUH * 2 \ 5, U_SEL, 0, 2
    UICentre "You can carry on playing from the title screen.", gUH * 2 \ 5 + 30, U_GREY
    Present
End Sub
