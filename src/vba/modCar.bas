Attribute VB_Name = "modCar"
' The car in the shed: sitting in it, choosing where to go, lightquakes.
Option Explicit

Private carDest() As String
Private carDestN As Long
Private carFromNode As Long, carFromFacing As Long

Public Sub MaybeQuake()
    Dim k As Long
    If gQuake Then Exit Sub
    If Rnd >= 0.3 And gNight > 1 Then Exit Sub
    If gNight <= 1 And HasEvent("quake") Then Exit Sub
    gQuake = True
    AddEvent "quake"
    AddMood -1, 1
    PlaySfx "sfx_quake"
    ' flicker to purple
    For k = 1 To 5
        SetFX 3 - (k Mod 2) * 3, IIf(k Mod 2 = 0, 3, 0), False, 0
        ComposeView
        Present
        WaitMs 70
    Next k
    SetFX 0, 0, False, 0
End Sub

Public Sub CarEnter()
    Dim z As Variant, items As String
    carFromNode = gNode: carFromFacing = gFacing
    PlaySfx "sfx_door"
    AddEvent "car"
    gMode = M_CAR
    ClearMessage
    If gQuake And HasImage("CAR_IN@quake") Then
        BlitView "CAR_IN@quake"
    Else
        BlitView "CAR_IN"
    End If
    Present
    WaitMs 500
    If gQuake Then
        Say Pick("car_quake")
        WaitMs 1800
        AddLucidity 5
        LinkTo RandomDreamZone(CurZone()), "car"
        Exit Sub
    End If
    If gLucidity < 30 Then
        MenuClear
        Say Pick("car_still")
        Exit Sub
    End If
    ' lucid: choose a place
    carDestN = 0
    ReDim carDest(1 To 12)
    For Each z In Split("FLAT|FRONT|BACK|POOL|AERO|CITY|MALL|DIV|VAL|SAND", "|")
        If InStr(1, gSeen & "|", "|" & CStr(z) & "|") > 0 Then
            carDestN = carDestN + 1
            carDest(carDestN) = CStr(z)
            items = items & ZoneNameOf(CStr(z)) & "|"
        End If
    Next z
    items = items & "Get out"
    MenuStart "Where to?", items, 1
    MenuDraw
End Sub

Public Sub CarAction(ByVal a As Long)
    Dim i As Long
    If a = A_ESC Then
        CarLeave
        Exit Sub
    End If
    If MenuCount() = 0 Or gLucidity < 30 Then
        ' no menu: any key gets you out
        CarLeave
        Exit Sub
    End If
    If MenuMove(a) Then
        MenuDraw
        Exit Sub
    End If
    If a = A_USE Then
        i = menuSel
        PlaySfx "sfx_select"
        If i > carDestN Then
            CarLeave
        Else
            AddLucidity -10
            AddEvent "drove"
            Say Pick("car_drive")
            WaitMs 1200
            LinkTo carDest(i), "car"
        End If
    End If
End Sub

Private Sub CarLeave()
    PlaySfx "sfx_door"
    MenuClear
    gMode = M_WALK
    gNode = carFromNode: gFacing = carFromFacing
    ShowView
End Sub
