Attribute VB_Name = "modWorld"
' Pre-rendered places: nodes with four facings, exits, links between places,
' the figure, Dad's pages, and numbers drawn onto walls.
Option Explicit

Private OvlKey() As String, OvlName() As String, OvlQuad() As String
Private OvlN As Long
Private SprFootX(1 To 3) As Long, SprFootY(1 To 3) As Long, SprW(1 To 3) As Long, SprH(1 To 3) As Long
Private dissolveNext As Boolean           ' dissolve into the next view
Public gSeen As String                    ' places visited so far, for the car menu

Public Sub WorldInit()
    Dim ws As Worksheet, a As Variant, i As Long, n As Long, d As Long
    gTrace = "zones"
    Set ws = SheetByName("ZONES")
    n = LastRow(ws, 1) - 1
    a = ws.Range(ws.Cells(2, 1), ws.Cells(n + 1, 6)).Value2
    ZoneCount = n
    ReDim ZoneId(1 To n): ReDim ZoneName(1 To n)
    ReDim ZoneLink(1 To n): ReDim ZoneAmb(1 To n): ReDim ZoneMusic(1 To n)
    For i = 1 To n
        ZoneId(i) = CStr(a(i, 1)): ZoneName(i) = CStr(a(i, 2))
        ZoneLink(i) = CDbl(a(i, 3)): ZoneAmb(i) = CStr(a(i, 4)): ZoneMusic(i) = CStr(a(i, 5))
    Next i
    gTrace = "world"
    Set ws = SheetByName("WORLD")
    n = LastRow(ws, 1) - 1
    a = ws.Range(ws.Cells(2, 1), ws.Cells(n + 1, 14)).Value2
    NodeCount = n
    ReDim NodeId(1 To n): ReDim NodeZone(1 To n): ReDim NodeExit(1 To n, 0 To 3): ReDim NodeTxt(1 To n, 0 To 3)
    ReDim NodeUD(1 To n): ReDim NodeSD(1 To n)
    For i = 1 To n
        NodeId(i) = CStr(a(i, 1)): NodeZone(i) = CStr(a(i, 2))
        For d = 0 To 3
            NodeExit(i, d) = CStr(a(i, 5 + d))
            NodeTxt(i, d) = CStr(a(i, 11 + d))
        Next d
        NodeUD(i) = CLng(a(i, 9)): NodeSD(i) = CLng(a(i, 10))
    Next i
    gTrace = "overlays"
    Set ws = SheetByName("OVERLAYS")
    OvlN = LastRow(ws, 1) - 1
    If OvlN > 0 Then
        a = ws.Range(ws.Cells(2, 1), ws.Cells(OvlN + 1, 3)).Value2
        ReDim OvlKey(1 To OvlN): ReDim OvlName(1 To OvlN): ReDim OvlQuad(1 To OvlN)
        For i = 1 To OvlN
            OvlKey(i) = CStr(a(i, 1)): OvlName(i) = CStr(a(i, 2)): OvlQuad(i) = CStr(a(i, 3))
        Next i
    End If
    gTrace = "sprites"
    Set ws = SheetByName("SPRITES")
    a = ws.Range("A2:E4").Value2
    For i = 1 To 3
        SprW(i) = CLng(a(i, 2)): SprH(i) = CLng(a(i, 3))
        SprFootX(i) = CLng(a(i, 4)): SprFootY(i) = CLng(a(i, 5))
    Next i
    gTrace = "pages"
    Set ws = SheetByName("PAGES")
    a = ws.Range("A2:C10").Value2
    ReDim PageView(1 To NPAGES): ReDim PageText(1 To NPAGES)
    For i = 1 To NPAGES
        PageView(i) = CStr(a(i, 2)): PageText(i) = CStr(a(i, 3))
    Next i
End Sub

Public Function NodeIndex(ByVal id As String) As Long
    Dim i As Long
    For i = 1 To NodeCount
        If NodeId(i) = id Then NodeIndex = i: Exit Function
    Next i
End Function

Public Function ZoneIndex(ByVal id As String) As Long
    Dim i As Long
    For i = 1 To ZoneCount
        If ZoneId(i) = id Then ZoneIndex = i: Exit Function
    Next i
End Function

Public Function CurZone() As String
    If gMode = M_PARA Then CurZone = "NULL": Exit Function
    If gMode = M_RAY Then CurZone = RayZone(): Exit Function
    If gNode < 1 Or gNode > NodeCount Then CurZone = "FLAT": Exit Function
    CurZone = NodeZone(gNode)
End Function

Public Function ZoneNameOf(ByVal zid As String) As String
    Dim zi As Long
    zi = ZoneIndex(zid)
    If zi > 0 Then ZoneNameOf = ZoneName(zi)
End Function

' which picture
Public Function BaseViewKey() As String
    BaseViewKey = NodeId(gNode) & "_" & DirChar(gFacing)
End Function

' the page (1..9) lying in this view, if it hasn't been picked up yet
Public Function PageHere() As Long
    Dim i As Long, k As String
    If gMode <> M_WALK Then Exit Function
    k = BaseViewKey()
    For i = 1 To NPAGES
        If PageView(i) = k And Not HasPage(i) Then PageHere = i: Exit Function
    Next i
End Function

Public Function CurrentViewKey() As String
    Dim k As String, z As String
    k = BaseViewKey()
    z = CurZone()
    If z = "STAIR" And Len(gStairAnom) > 0 Then
        If HasImage(k & "@" & gStairAnom) Then k = k & "@" & gStairAnom
    ElseIf z = "SHED" And gQuake Then
        If PageHere() > 0 And HasImage(k & "@quake_page") Then
            k = k & "@quake_page"
        ElseIf HasImage(k & "@quake") Then
            k = k & "@quake"
        End If
    ElseIf Left$(NodeId(gNode), 3) = "FA_" And gFalseIsDream Then
        If HasImage(k & "@" & gFalseAnom) Then k = k & "@" & gFalseAnom
    ElseIf PageHere() > 0 Then
        If HasImage(k & "@page") Then k = k & "@page"
    End If
    CurrentViewKey = k
End Function

' compose the current view into FB (does not present)
Public Sub ComposeView()
    Dim key As String, mirror As Boolean
    key = CurrentViewKey()
    mirror = (CurZone() = "STAIR" And gStairAnom = "mirror")
    If Not BlitView(key, mirror) Then
        Clear U_NIGHT
    End If
    If CurZone() = "STAIR" Then StairOverlay mirror
    If gDrvStage > 0 And gFacing = gDrvFacing Then DrawDriver gDrvStage, 0
    If gStability < 0.95 Then Vignette 2.2 * (1 - gStability)
End Sub

Public Sub ShowView()
    ClearMessage
    ComposeView
    If dissolveNext Then DissolveIn 150
    dissolveNext = False
    Present
End Sub

' painted-on numbers
' the quad an overlay occupies in this view: True if it is on screen
Public Function OverlayRect(ByVal key As String, ByVal nm As String, ByRef x0 As Long, ByRef y0 As Long, _
                            ByRef x1 As Long, ByRef y1 As Long) As Boolean
    Dim i As Long, v As Variant, k As Long
    For i = 1 To OvlN
        If OvlKey(i) = key And OvlName(i) = nm Then
            v = Split(OvlQuad(i), " ")
            x0 = 9999: y0 = 9999: x1 = -9999: y1 = -9999
            For k = 0 To 6 Step 2
                If CLng(v(k)) + 1 < x0 Then x0 = CLng(v(k)) + 1
                If CLng(v(k)) + 1 > x1 Then x1 = CLng(v(k)) + 1
                If CLng(v(k + 1)) + 1 < y0 Then y0 = CLng(v(k + 1)) + 1
                If CLng(v(k + 1)) + 1 > y1 Then y1 = CLng(v(k + 1)) + 1
            Next k
            OverlayRect = True
            Exit Function
        End If
    Next i
End Function

' a number painted into a rectangle of the picture, as big as fits
Public Sub PaintNumber(ByVal s As String, ByVal x0 As Long, ByVal y0 As Long, ByVal x1 As Long, ByVal y1 As Long, _
                       ByVal idx As Long, ByVal reversed As Boolean)
    Dim scl As Long, w As Long, h As Long, tx As Long, ty As Long, r As Long, c As Long, t As Long, a As Long, b As Long
    h = y1 - y0 + 1: w = x1 - x0 + 1
    scl = Int((h * 0.42) / 5)
    If scl < 1 Then scl = 1
    Do While scl > 1 And PaintWidth(s, scl) > w * 0.85
        scl = scl - 1
    Loop
    tx = x0 + (w - PaintWidth(s, scl)) \ 2
    ty = y0 + (h - 5 * scl) \ 2
    PaintText s, tx, ty, idx, scl
    If reversed Then
        For r = ty To ty + 5 * scl - 1
            If r >= 1 And r <= SCR_H Then
                a = tx: b = tx + PaintWidth(s, scl) - 1
                If a < 1 Then a = 1
                If b > SCR_W Then b = SCR_W
                Do While a < b
                    t = FB((r - 1) * SCR_W + a - 1)
                    FB((r - 1) * SCR_W + a - 1) = FB((r - 1) * SCR_W + b - 1)
                    FB((r - 1) * SCR_W + b - 1) = t
                    a = a + 1: b = b - 1
                Loop
            End If
        Next r
    End If
End Sub

' moving
Public Sub DoForward()
    Dim ex As String, target As Long
    ClearMessage
    ex = NodeExit(gNode, gFacing)
    If Len(ex) = 0 Then
        WallBump
    ElseIf Left$(ex, 1) = "@" Then
        LinkTo Mid$(ex, 2), "door"
    ElseIf ex = "!fall" Then
        FallOff
    ElseIf ex = "!down" Then
        StairDecide True
    ElseIf ex = "!up" Then
        StairDecide False
    ElseIf ex = "!car" Then
        CarEnter
    ElseIf ex = "!lift" Then
        TakeLift
    ElseIf ex = "!wake" Then
        FalseGetUp
    Else
        target = NodeIndex(ex)
        If target = 0 Then
            WallBump
            Exit Sub
        End If
        If gDrvStage = 3 And gFacing = gDrvFacing Then
            DriverContact
            Exit Sub
        End If
        StepTo target
    End If
End Sub

Public Sub StepTo(ByVal target As Long)
    PlaySfx "sfx_step"
    WalkAnim 330, 0.3
    dissolveNext = True
    gNode = target
    If gDrvStage > 0 And gFacing = gDrvFacing Then
        gDrvStage = gDrvStage + 1
        If gDrvStage > 3 Then gDrvStage = 3
    Else
        gDrvStage = 0
        MaybeSpawnDriver
    End If
    ArriveAtView
End Sub

Public Sub DoTurn(ByVal dirn As Long)
    ClearMessage
    PlaySfx "sfx_turn"
    SnapTake
    gFacing = (gFacing + dirn + 4) Mod 4
    If gDrvStage > 0 And gFacing <> gDrvFacing Then gDrvStage = 0
    If Not (CurZone() = "STAIR" And gStairAnom = "mirror") Then
        ComposeView
        TurnAnim dirn, 260
    End If
    ArriveAtView
End Sub

Public Sub DoTurnAround()
    DoTurn 1
    DoTurn 1
End Sub

' on arriving at a view: advance the clock, update mood, random events
Public Sub ArriveAtView()
    gSteps = gSteps + 1
    AddMood NodeUD(gNode), NodeSD(gNode)
    AdvanceClock RndInt(1, 3)
    If CurZone() = "SHED" Then MaybeQuake
    UpdateStatic
    ShowView
    CheckClockEvents
End Sub

Private Sub WallBump()
    Dim zi As Long
    zi = ZoneIndex(CurZone())
    If zi > 0 Then
        If Rnd < ZoneLink(zi) * (1.6 - gStability) Then
            LinkTo RandomDreamZone(ZoneId(zi)), "wall"
            Exit Sub
        End If
    End If
    PlaySfx "sfx_step"
    WalkAnim 90, 0.04
    ShowView
    Say Pick("bump")
End Sub

' SPACE: look closer; pick up a page if there is one
Public Sub LookCloser()
    Dim s As String, n As Long
    n = PageHere()
    If n > 0 Then
        PickUpPage n
        Exit Sub
    End If
    s = NodeTxt(gNode, gFacing)
    If CurZone() = "STAIR" And gFacing = 3 Then s = s & " It says " & FloorName(gFloor) & "."
    If Len(s) = 0 Then s = Pick("closer_" & CurZone(), Pick("closer"))
    Say Corrupt(s, (1 - gStability) * 0.2)
End Sub

Public Sub PickUpPage(ByVal n As Long)
    gPages = gPages Or (2 ^ (n - 1))
    PlaySfx "sfx_page"
    AddEvent "page"
    AddLucidity 5
    SaveState
    gPrevMode = gMode
    gMode = M_DOC
    ShowPage n
End Sub

' leave a page and go back to whatever you were doing
Public Sub ClosePage()
    gMode = gPrevMode
    ClearMessage
    If gMode = M_RAY Then
        RayRender
    ElseIf gMode = M_MEMO Then
        MemoMenu
    Else
        ShowView
        Say "One of Dad's pages. You put it in your pocket. (" & PageCount() & " of " & NPAGES & ")"
    End If
End Sub

Public Function RandomDreamZone(ByVal notZone As String) As String
    Dim pool As Variant, z As String, n As Long
    pool = Array("FLAT", "FRONT", "BACK", "POOL", "AERO", "CITY", "MALL", "DIV", "VAL", "SAND")
    Do
        z = pool(RndInt(0, UBound(pool)))
        n = n + 1
    Loop While z = notZone And n < 20
    RandomDreamZone = z
End Function

' linking
Public Sub LinkTo(ByVal zid As String, ByVal how As String)
    Dim k As Long
    ClearMessage
    PlaySfx "sfx_link"
    AddEvent "link"
    AddMood 0, 2
    ' hue shift and noise while the place changes
    SnapTake
    For k = 1 To 7
        SetFX 0, k Mod 7, (k Mod 3 = 0), 1
        DissolveFromSnap 0.5
        NoiseFill 0.05 * k
        Present
        WaitMs 48
    Next k
    SetFX 0, 0, False, 0
    gDrvStage = 0
    gQuake = False
    dissolveNext = False
    EnterZone zid
End Sub

Public Sub EnterZone(ByVal zid As String)
    MarkVisited zid
    If InStr(1, "|" & gSeen & "|", "|" & zid & "|") = 0 Then gSeen = gSeen & "|" & zid
    gMode = M_WALK
    gStairAnom = ""
    Select Case zid
        Case "FLAT"
            gNode = NodeIndex(Choose(RndInt(1, 5), "NA_BED", "NA_HALL1", "NA_HALL2", "NA_KITCHEN", "NA_BATH"))
            gFacing = RndInt(0, 3)
        Case "STAIR"
            StairEnter
            Exit Sub
        Case "SHED"
            gNode = NodeIndex("SHED_DOOR"): gFacing = 0
        Case "FRONT"
            gNode = NodeIndex(IIf(Rnd < 0.5, "FR_LIVING", "FR_HALL")): gFacing = RndInt(0, 3)
        Case "BACK", "SAND"
            RayEnter zid
            Exit Sub
        Case "POOL"
            gNode = NodeIndex("PO1"): gFacing = 0
        Case "AERO"
            gNode = NodeIndex("AE1"): gFacing = 0
        Case "CITY"
            gNode = NodeIndex(IIf(Rnd < 0.6, "CI1", "CI2")): gFacing = 0
        Case "MALL"
            gNode = NodeIndex("MA1"): gFacing = 0
        Case "DIV"
            gNode = NodeIndex("DIV1"): gFacing = 0
        Case "VAL"
            gNode = NodeIndex(IIf(Rnd < 0.5, "VAL1", "VAL3")): gFacing = 1
        Case Else
            gNode = NodeIndex("NA_BED"): gFacing = 0
    End Select
    ZoneSound zid
    ArriveAtView
    ZoneCard zid
End Sub

' the ambience of a place, and its music (after 4:30, the low one, everywhere)
Public Sub ZoneSound(ByVal zid As String)
    Dim zi As Long
    zi = ZoneIndex(zid)
    If zi = 0 Then Exit Sub
    PlayAmb ZoneAmb(zi)
    If gOther Then
        PlayMusic "mus_hollow"
    Else
        PlayMusic ZoneMusic(zi)
    End If
End Sub

' show the place name on the first visit each night
Public Sub ZoneCard(ByVal zid As String)
    Dim nm As String
    If gMode <> M_WALK And gMode <> M_RAY Then Exit Sub
    If HasEvent("card_" & zid) Then Exit Sub
    AddEvent "card_" & zid
    nm = ZoneNameOf(zid)
    If Len(nm) = 0 Then Exit Sub
    If Not gMsgShown Then CardShow nm
End Sub

Private Sub FallOff()
    Dim k As Long
    PlaySfx "sfx_fall"
    AddEvent "fell"
    AddMood 1, 2
    For k = 1 To 26
        If k Mod 4 = 0 Then SetFX k \ 4, 0, False, 0
        PresentAt 1 + k * 0.02, 0.01 * Sin(k), -k * k * 0.0011
        WaitMs 34
    Next k
    EndNight "fell"
End Sub

' the lift (always goes to the causeway)
Private Sub TakeLift()
    Dim k As Long
    PlaySfx "sfx_lift"
    AddEvent "lift"
    Say Pick("lift")
    WaitMs 1100
    ClearMessage
    For k = 1 To 30
        PresentAt 1.02 + k * 0.004, 0, k * k * 0.0009
        WaitMs 40
    Next k
    LinkTo "DIV", "lift"
End Sub

' the driver
Public Sub DrawDriver(ByVal stage As Long, ByVal xOff As Long)
    Dim nm As String
    If stage < 1 Or stage > 3 Then Exit Sub
    nm = Choose(stage, "SPR_DRV_far", "SPR_DRV_mid", "SPR_DRV_near")
    BlitSprite nm, SprFootX(stage) - SprW(stage) \ 2 + 1 + xOff, SprFootY(stage) - SprH(stage) + 1
End Sub

Private Sub MaybeSpawnDriver()
    Dim z As String, p As Double, ex As String
    z = CurZone()
    If z = "SHED" Or z = "STAIR" Or z = "MALL" Then Exit Sub
    ex = NodeExit(gNode, gFacing)
    If Len(ex) = 0 Or Left$(ex, 1) = "@" Or Left$(ex, 1) = "!" Then Exit Sub
    p = 0.035 + 0.01 * gNight + IIf(gOther, 0.05, 0)
    If p > 0.15 Then p = 0.15
    If Rnd < p Then
        gDrvStage = 1
        gDrvFacing = gFacing
        AddEvent "driver_seen"
        AddMood -1, 0
    End If
End Sub

' radio static by distance
Public Sub UpdateStatic()
    If gDrvStage > 0 Then
        StaticLevel gDrvStage
    ElseIf gMode <> M_RAY Then
        StaticLevel 0
    End If
End Sub

Public Sub DriverContact()
    Dim k As Long
    gDriverContacts = gDriverContacts + 1
    PlaySfx "sfx_grey"
    AddEvent "driver"
    If gLucidity >= 50 Then
        ' lucid: it disappears
        For k = 1 To 6
            If gMode = M_RAY Then
                RayRender False
            Else
                ComposeView
                DrawDriver 3, RndInt(-5, 5)
            End If
            NoiseFill 0.1 * k
            Present
            WaitMs 60
        Next k
        gDrvStage = 0
        StaticLevel 0
        AddLucidity -20
        AddEvent "driver_faded"
        If gMode = M_RAY Then
            RayDriverGone
            RayRender
        Else
            ShowView
        End If
        Say Pick("driver_lucid")
        Exit Sub
    End If
    For k = 0 To 7
        SetFX k, 0, (k Mod 2 = 1), 0
        Present
        WaitMs 70
    Next k
    SetFX 0, 0, False, 0
    StaticLevel 0
    gLucidity = 0
    gDrvStage = 0
    EndNight "driver"
End Sub
