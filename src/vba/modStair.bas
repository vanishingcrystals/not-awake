Attribute VB_Name = "modStair"
' The stairwell. One landing is reused for every floor, and some floors have one
' thing changed. Same as usual: go down. Something different: go back up.
' A wrong choice resets the floor to 7.
Option Explicit

' the rendered differences (STAIR_x@name images) and the ones painted live
Private Const RENDERED As String = "light extra_rail eye door_open window_day drawing shoes water balloon rabbit"
Private Const LIVE As String = "mirror number_wrong number_rev caption dark driver"
Private lastAnom As String
Private landings As Long
Private captionText As String

Public Function FloorName(ByVal f As Long) As String
    If f <= 0 Then FloorName = "G" Else FloorName = CStr(f)
End Function

Public Sub StairEnter()
    gMode = M_WALK
    gNode = NodeIndex("STAIR")
    gFacing = 0
    If gStairDone Then gFloor = 4 Else gFloor = 7
    landings = 0
    gStairAnom = ""
    lastAnom = ""
    NewLanding
    ZoneSound "STAIR"
    ArriveAtView
    ZoneCard "STAIR"
End Sub

Private Sub NewLanding()
    Dim all As Variant, a As String
    landings = landings + 1
    gStairAnom = ""
    captionText = ""
    If landings > 1 And Rnd < 0.5 Then
        all = Split(RENDERED & " " & LIVE, " ")
        Do
            a = CStr(all(RndInt(0, UBound(all))))
        Loop While a = lastAnom
        ' a rendered difference whose picture is missing can't be found: pick a live one
        If InStr(" " & RENDERED & " ", " " & a & " ") > 0 Then
            If Not HasImage("STAIR_N@" & a) And Not HasImage("STAIR_E@" & a) And Not HasImage("STAIR_S@" & a) And _
               Not HasImage("STAIR_W@" & a) Then a = "number_rev"
        End If
        gStairAnom = a
        lastAnom = a
        If a = "caption" Then captionText = Pick("caption")
    End If
End Sub

' facing N is down, facing S is up
Public Sub StairDecide(ByVal goingDown As Boolean)
    Dim correct As Boolean, k As Long
    correct = (goingDown And Len(gStairAnom) = 0) Or ((Not goingDown) And Len(gStairAnom) > 0)
    PlaySfx "sfx_step"
    For k = 1 To 2
        WalkAnim 260, 0.16
        If goingDown Then ShadeAll 2
        PlaySfx "sfx_step"
    Next k
    If correct Then
        gFloor = gFloor - 1
        If 7 - gFloor > gStairBest Then gStairBest = 7 - gFloor
        If Not goingDown Then AddEvent "stair_up"
    Else
        If gFloor < 7 Then AddEvent "stair_wrong"
        gFloor = 7
        landings = 1
    End If
    If gFloor <= 0 Then
        ' the door at the bottom, and the yard
        gStairDone = True
        AddEvent "stair_done"
        AddLucidity 10
        SaveState
        Say Pick("stair_ground")
        WaitMs 1400
        LinkTo "SHED", "stairs"
        Exit Sub
    End If
    NewLanding
    gFacing = IIf(goingDown, 0, 2)
    gNode = NodeIndex("STAIR")
    ArriveAtView
End Sub

' what the landing paints live: the floor numbers, and some of the differences
Public Sub StairOverlay(ByVal mirror As Boolean)
    Dim x0 As Long, y0 As Long, x1 As Long, y1 As Long, s As String, k As String, w As Long, ink As Long
    k = BaseViewKey()
    ink = ColorIdx(R_FLUOR, 2)
    s = FloorName(gFloor)
    If gStairAnom = "number_wrong" Then s = FloorName(IIf(gFloor >= 6, gFloor - 2, gFloor + 2))
    If OverlayRect(k, "floor_number", x0, y0, x1, y1) Then
        If mirror Then w = x1 - x0: x0 = SCR_W - x1 + 1: x1 = x0 + w
        PaintNumber s, x0, y0, x1, y1, ink, (gStairAnom = "number_rev")
    End If
    If OverlayRect(k, "floor_next", x0, y0, x1, y1) Then
        If mirror Then w = x1 - x0: x0 = SCR_W - x1 + 1: x1 = x0 + w
        PaintNumber FloorName(gFloor - 1), x0, y0, x1, y1, ink, False
    End If
    Select Case gStairAnom
        Case "dark"
            ShadeAll 4
        Case "caption"
            If Len(captionText) = 0 Then captionText = Pick("caption")
            DrawCaption captionText, gUH \ 7
        Case "driver"
            If gFacing = 0 Then DrawDriver 1, -10
    End Select
End Sub

Public Function StairAnomalyList() As String
    StairAnomalyList = RENDERED & " " & LIVE
End Function
