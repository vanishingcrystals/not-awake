Attribute VB_Name = "modDream"
' Nights: clock, lucidity, journal, chart, saving.
'
' Each night gets a point on the upper/downer and static/dynamic chart, as in
' LSD Dream Emulator, and the quadrant picks the next night's starting place.
' Times: 4:30 colours change, 5:00 paralysis, 5:40 alarm.
Option Explicit

Private gMoodN As Long
Private gParaDone As Boolean
Public Const T_OTHER As Long = 450        ' 04:30
Public Const T_PARA As Long = 480         ' 05:00
Public Const T_ALARM As Long = 520        ' 05:40

' bookkeeping
Public Sub AddMood(ByVal ud As Double, ByVal sd As Double)
    gMoodUD = gMoodUD + ud
    gMoodSD = gMoodSD + sd
    gMoodN = gMoodN + 1
End Sub

Public Sub AddEvent(ByVal e As String)
    If InStr(1, "|" & gEvents & "|", "|" & e & "|") = 0 Then
        If Len(gEvents) > 0 Then gEvents = gEvents & "|"
        gEvents = gEvents & e
    End If
End Sub

Public Function HasEvent(ByVal e As String) As Boolean
    HasEvent = InStr(1, "|" & gEvents & "|", "|" & e & "|") > 0
End Function

Public Sub MarkVisited(ByVal z As String)
    If InStr(1, "|" & gVisited & "|", "|" & z & "|") = 0 Then
        If Len(gVisited) > 0 Then gVisited = gVisited & "|"
        gVisited = gVisited & z
    End If
End Sub

Public Sub AddLucidity(ByVal n As Long)
    gLucidity = gLucidity + n
    If gLucidity > 100 Then gLucidity = 100
    If gLucidity < 0 Then gLucidity = 0
    If gLucidity > gLucidPeak Then gLucidPeak = gLucidity
    If gLucidity >= 60 Then
        SetFX fxFade, fxRot, fxInvert, 1
    Else
        SetFX fxFade, fxRot, fxInvert, 0
    End If
End Sub

Public Sub AdvanceClock(ByVal mins As Long)
    gDreamMinutes = gDreamMinutes + mins
    If gLucidity > 0 And Rnd < 0.5 Then AddLucidity -1
    gStability = Clamp(gStability - 0.004 * mins + (gLucidity / 100#) * 0.006 * mins, 0.35, 1#)
End Sub

Public Sub CheckClockEvents()
    If gMode <> M_WALK And gMode <> M_RAY Then Exit Sub
    If gDreamMinutes >= T_OTHER And Not gOther Then
        gOther = True
        AddEvent "otherworld"
        BuildPalette
        PlayMusic "mus_hollow"
        If gMode = M_RAY Then
            RayRender
        Else
            ShowView
        End If
        Say Pick("otherworld")
    ElseIf gDreamMinutes >= T_PARA And Not gParaDone Then
        gParaDone = True
        Say Pick("para_coming")
        WaitMs 1800
        ClearMessage
        FadeTo 8, 60
        SetFX 0, 0, False, 0
        EnterParalysis False
    ElseIf gDreamMinutes >= T_ALARM Then
        EndNight "alarm"
    End If
End Sub

' the watch
' R: check the time twice
Public Sub RealityCheck()
    Dim onceS As String, againS As String, stable As Boolean
    If gMode = M_FALSE Then
        WatchPanel ClockText(gDreamMinutes)
        WaitMs 900
        If gFalseIsDream Then againS = ClockTextUnstable(gDreamMinutes) Else againS = ClockText(gDreamMinutes)
        WatchPanel againS
        WaitMs 1100
        FalseCheck
        Exit Sub
    End If
    PlaySfx "sfx_check"
    onceS = ClockText(gDreamMinutes)
    WatchPanel onceS
    WaitMs 900
    stable = (Rnd < 0.18 + 0.1 * gStability)
    If stable Then againS = onceS Else againS = ClockTextUnstable(gDreamMinutes)
    PlaySfx "sfx_check"
    WatchPanel againS
    WaitMs 1200
    If gMode = M_RAY Then
        RayRender
    Else
        ShowView
    End If
    If stable Then
        Say Pick("check_same")
    Else
        AddEvent "lucid"
        AddLucidity 25
        AddMood 2, 0
        If gLucidity >= 30 Then
            Say Pick("check_lucid")
        Else
            Say Pick("check_changed")
        End If
    End If
End Sub

' draw the watch with a time on it
Public Sub WatchPanel(ByVal s As String)
    Dim i As Long, x0 As Long, y0 As Long
    ClearMessage
    If gMode = M_RAY Then
        RayRender False
    Else
        ComposeView
    End If
    ShadeAll 5
    i = ImgIndex("SPR_WATCH")
    x0 = (SCR_W - 176) \ 2 + 1: y0 = (SCR_H - 132) \ 2 + 1
    If i > 0 Then
        BlitSprite "SPR_WATCH", x0, y0
    Else
        FillRect x0 + 57, y0 + 43, x0 + 118, y0 + 88, ColorIdx(R_FLUOR, 4)
    End If
    UICentre s, (gUH - 9 * (gUW \ 150)) \ 2 + 1, U_NIGHT, 0, gUW \ 150
    Present
End Sub

' nights
Public Sub StartNight()
    Dim startZone As String, k As Long
    gNight = gNight + 1
    gEverPlayed = True
    gDreamMinutes = 125 + RndInt(0, 40)
    gMoodUD = 0: gMoodSD = 0: gMoodN = 0: gSteps = 0
    gVisited = "": gEvents = ""
    gLucidity = gLucidity \ 3                 ' a third carries over
    gLucidPeak = gLucidity
    gStability = 1#
    gDrvStage = 0
    gParaDone = False
    gOther = False
    gQuake = False
    StopMusic
    SetFX 0, 0, False, 0
    ClearMessage
    If gNight = 1 Then Prologue
    ' night card, then break up the title picture
    BlitView "TITLE"
    ShadeAll 6
    UICentre "NIGHT " & Format$(gNight, "00"), gUH * 2 \ 5, U_WHITE, U_BLACK, 2
    UICentre Pick("night_open"), gUH * 2 \ 5 + 28, U_GREY, U_BLACK
    Present
    WaitMs 2300
    ClearMessage
    SnapTake
    For k = 1 To 7
        NoiseFill 0.1
        DissolveFromSnap 0.3
        SetFX k, 0, False, 0
        Present
        WaitMs 70
    Next k
    If Not gRunning And Not gHeadless Then Exit Sub
    SetFX 0, 0, False, 0
    Select Case gLastQuadrant
        Case "UD": startZone = "AERO"
        Case "US": startZone = "VAL"
        Case "DS": startZone = "POOL"
        Case "DD": startZone = "CITY"
        Case Else: startZone = "FLAT"
    End Select
    If gNight = 1 Then startZone = "FLAT"
    ' sometimes start on the stairs
    If gNight >= 2 And Rnd < 0.2 Then
        EnterParalysis True
        Exit Sub
    End If
    If startZone = "FLAT" Then
        MarkVisited "FLAT"
        If InStr(1, gSeen & "|", "|FLAT|") = 0 Then gSeen = gSeen & "|FLAT"
        gNode = NodeIndex("NA_BED"): gFacing = 0
        gMode = M_WALK
        ZoneSound "FLAT"
        ArriveAtView
        If gNight = 1 Then Say Pick("first_night")
    Else
        EnterZone startZone
    End If
End Sub

Public Function ChartX() As Double      ' static (-9) .. dynamic (+9)
    If gMoodN = 0 Then Exit Function
    ChartX = Round(Clamp(gMoodSD / gMoodN * 4.5, -9, 9), 1)
End Function

Public Function ChartY() As Double      ' downer (-9) .. upper (+9)
    If gMoodN = 0 Then Exit Function
    ChartY = Round(Clamp(gMoodUD / gMoodN * 4.5, -9, 9), 1)
End Function

Public Sub EndNight(ByVal reason As String)
    Dim x As Double, y As Double, q As String, lines() As String, n As Long, i As Long, t As Long, m As Long
    StopAmb
    StopMusic
    StaticLevel 0
    ClearMessage
    FadeTo 8, 45
    gOther = False
    SetFX 0, 0, False, 0
    x = ChartX(): y = ChartY()
    q = IIf(y >= 0, "U", "D") & IIf(x >= 0, "D", "S")
    gLastQuadrant = q
    WriteJournal reason
    SaveState
    ' morning card
    ShadeAll 6
    t = gUH \ 18: m = 4
    If gUH > 200 Then t = 20: m = 8
    UICentre "NIGHT " & Format$(gNight, "00"), t, U_WHITE, U_BLACK, 2
    UICentre ReasonTitle(reason), t + 22, U_GREY, U_BLACK
    DrawChartGlyph x, y, t + 34
    UICentre QuadrantName(q), t + 34 + 43 * (gUW \ 160), U_SEL, U_BLACK
    n = WrapText(JournalText(reason), gUW - gUW \ 5, lines)
    If n > m Then
        n = m
        lines(m) = lines(m) & " ..."
    End If
    For i = 1 To n
        UIText lines(i), gUW \ 10, t + 36 + 43 * (gUW \ 160) + i * 11, U_WHITE, U_BLACK
    Next i
    Present
    PlaySfx "sfx_wake"
    gMode = M_CARD
End Sub

Private Function QuadrantName(ByVal q As String) As String
    Select Case q
        Case "UD": QuadrantName = "upper, dynamic"
        Case "US": QuadrantName = "upper, static"
        Case "DS": QuadrantName = "downer, static"
        Case Else: QuadrantName = "downer, dynamic"
    End Select
End Function

Private Function ReasonTitle(ByVal r As String) As String
    Select Case r
        Case "woke": ReasonTitle = "You woke up."
        Case "fell": ReasonTitle = "You fell, and woke."
        Case "driver": ReasonTitle = "It caught up with you."
        Case "alarm": ReasonTitle = "The alarm."
        Case "awake": ReasonTitle = "Awake."
        Case Else: ReasonTitle = r
    End Select
End Function

' small chart with tonight's point
Private Sub DrawChartGlyph(ByVal x As Double, ByVal y As Double, ByVal top As Long)
    Dim gx As Long, gy As Long, cx As Long, cy As Long, r As Long
    r = 19 * (gUW \ 160)
    cx = gUW \ 2: cy = top + r
    UIFill cx - r, cy - r, cx + r, cy + r, U_NIGHT
    UIFill cx, cy - r, cx, cy + r, U_PALE
    UIFill cx - r, cy, cx + r, cy, U_PALE
    gx = cx + Int(x * r / 9.5): gy = cy - Int(y * r / 9.5)
    UIFill gx - 2, gy - 1, gx + 2, gy + 1, U_SEL
    UIFill gx - 1, gy - 2, gx + 1, gy + 2, U_SEL
End Sub

Public Function VisitedNames() As String
    Dim parts As Variant, i As Long, s As String, nm As String
    If Len(gVisited) = 0 Then Exit Function
    parts = Split(gVisited, "|")
    For i = 0 To UBound(parts)
        nm = ZoneNameOf(CStr(parts(i)))
        If Len(nm) > 0 Then
            If Len(s) > 0 Then s = s & ", "
            s = s & nm
        End If
    Next i
    VisitedNames = s
End Function

' the journal
Public Function JournalText(ByVal reason As String) As String
    Dim parts As Variant, i As Long, s As String, ev As Variant
    parts = Split(gVisited & "|", "|")
    s = Pick("open_" & parts(0), Pick("open_FLAT"))
    For i = 1 To UBound(parts) - 1
        If i > 3 Then Exit For
        s = s & " " & Pick("zone_" & parts(i), "")
    Next i
    For Each ev In Array("lucid", "driver", "driver_seen", "stair_done", "stair_wrong", "quake", "drove", "page", _
                         "westwinds", "paralysis", "sat", "confront", "false_awake", "fell", "lift", "otherworld")
        If HasEvent(CStr(ev)) And BankHas("event_" & ev) Then s = s & " " & Pick("event_" & ev)
    Next ev
    s = s & " " & Pick("close_" & reason)
    Do While InStr(s, "  ") > 0: s = Replace(s, "  ", " "): Loop
    JournalText = Trim$(s)
End Function

Public Sub WriteJournal(ByVal reason As String)
    Dim ws As Worksheet, r As Long
    Set ws = SheetByName("JOURNAL")
    r = LastRow(ws, 1) + 1
    If r < 4 Then r = 4
    ws.Cells(r, 1).Value = gNight
    ws.Cells(r, 2).Value = Now
    ws.Cells(r, 3).Value = ClockText(gDreamMinutes)
    ws.Cells(r, 4).Value = VisitedNames()
    ws.Cells(r, 5).Value = ChartX()
    ws.Cells(r, 6).Value = ChartY()
    ws.Cells(r, 7).Value = gLucidPeak
    ws.Cells(r, 8).Value = PageCount()
    ws.Cells(r, 9).Value = ReasonTitle(reason)
    ws.Cells(r, 10).Value = JournalText(reason)
End Sub

' the save
Public Sub SaveState()
    Dim ws As Worksheet
    Set ws = SheetByName("SAVE")
    ws.Range("B1").Value = gNight
    ws.Range("B2").Value = gLucidity
    ws.Range("B3").Value = gPages
    ws.Range("B4").Value = IIf(gStairDone, 1, 0)
    ws.Range("B5").Value = gStairBest
    ws.Range("B6").Value = IIf(gEnded, 1, 0)
    ws.Range("B7").Value = gLastQuadrant
    ws.Range("B8").Value = gDriverContacts
    ws.Range("B9").Value = gSeen
    ws.Range("B10").Value = IIf(gMusicOn, 1, 0)
End Sub

Public Sub LoadState()
    Dim ws As Worksheet
    Set ws = SheetByName("SAVE")
    gNight = CLng(Val(ws.Range("B1").Value))
    gLucidity = CLng(Val(ws.Range("B2").Value))
    gPages = CLng(Val(ws.Range("B3").Value))
    gStairDone = (Val(ws.Range("B4").Value) = 1)
    gStairBest = CLng(Val(ws.Range("B5").Value))
    gEnded = (Val(ws.Range("B6").Value) = 1)
    gLastQuadrant = CStr(ws.Range("B7").Value)
    gDriverContacts = CLng(Val(ws.Range("B8").Value))
    gSeen = CStr(ws.Range("B9").Value)
    gMusicOn = (CStr(ws.Range("B10").Value) <> "0")
End Sub

Public Sub ResetState()
    Dim ws As Worksheet, last As Long
    gNight = 0: gLucidity = 0: gPages = 0: gStairDone = False: gStairBest = 0: gEnded = False
    gLastQuadrant = "": gDriverContacts = 0: gSeen = ""
    SaveState
    Set ws = SheetByName("JOURNAL")
    last = LastRow(ws, 1)
    If last >= 4 Then ws.Range(ws.Cells(4, 1), ws.Cells(last, 10)).ClearContents
End Sub
