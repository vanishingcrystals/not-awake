Attribute VB_Name = "modRay"
' Raycaster for the back of the house, the gallery and the sandpit.
'
' Walls by DDA, floors and ceilings by row, sprites sorted back to front.
' Maps are sheets, one cell per square (see LoadMap).
Option Explicit

Private Const TS As Long = 64          ' texture size
Private Const RW As Long = 160         ' rendered at half size
Private Const RH As Long = 120
Private RB() As Byte
Private Const PLANE As Double = 0.78
Private curMap As String
Private Map() As Long, Region() As Long
Private MW As Long, MH As Long
Private px As Double, py As Double, dirX As Double, dirY As Double, plX As Double, plY As Double
Private TexPx() As Long                    ' (texture slot, 0..4095)
Private Sky() As Long, SkyOK As Boolean  ' 256 x 64
Private ZBuf() As Double
' sprites: kind, x, y, alive
Private SpK() As String, SpX() As Double, SpY() As Double, SpOn() As Boolean, SpN As Long
Private drvI As Long
Private secretOpen As Boolean
Private lastFrameMs As Double
Private strideLen As Double
Private drvLastMs As Double

' wall code -> texture slot (slots are loaded in RayLoadTextures)
Private Function WallSlot(ByVal code As Long) As Long
    WallSlot = code
End Function

Public Function RayZone() As String
    If curMap = "SAND" Then RayZone = "SAND" Else RayZone = "BACK"
End Function

Private Sub LoadTex(ByVal slot As Long, ByVal key As String)
    Dim i As Long, b() As Byte, k As Long
    i = ImgIndex(key)
    If i = 0 Then
        For k = 0 To TS * TS - 1
            TexPx(slot, k) = ColorIdx(R_ASH, 2 + ((k \ 8) Mod 2))
        Next k
        Exit Sub
    End If
    ImgToArray i, b
    For k = 0 To TS * TS - 1
        TexPx(slot, k) = b(k)
    Next k
End Sub

Private Sub RayLoadTextures()
    Dim i As Long, b() As Byte, k As Long
    ReDim TexPx(0 To 24, 0 To TS * TS - 1)
    LoadTex 1, "RC_BACK_WALL0"
    LoadTex 2, "RC_BACK_WALL1"
    LoadTex 3, "RC_DOOR0"
    LoadTex 4, "RC_BACK_WALL1"
    LoadTex 5, "RC_STARS"
    LoadTex 6, "TEX_HALL1"
    LoadTex 7, "TEX_HALL2"
    LoadTex 8, "TEX_HALL3"
    LoadTex 9, "TEX_HALL0"
    LoadTex 10, "TEX_HALL5"
    LoadTex 11, "RC_BLOCK0"
    LoadTex 12, "RC_BLOCK1"
    LoadTex 13, "RC_BLOCK2"
    LoadTex 14, "RC_BLOCK3"
    LoadTex 15, "RC_FENCE"
    LoadTex 16, "RC_DOOR1"
    ' floors and ceilings
    LoadTex 17, "RC_BACK_FLOOR"
    LoadTex 18, "RC_BACK_CEIL0"
    LoadTex 19, "RC_BACK_CEIL1"
    LoadTex 20, "RC_SAND"
    LoadTex 21, "RC_TURF"
    LoadTex 22, "TEX_HALL0"
    i = ImgIndex("RC_SKY_SAND")
    SkyOK = (i > 0)
    If SkyOK Then
        ImgToArray i, b
        ReDim Sky(0 To 256 * 64 - 1)
        For k = 0 To 256 * 64 - 1
            Sky(k) = b(k)
        Next k
    End If
End Sub

' maps
' sheet layout: A1 width, B1 height; the map from row 2; under it one row
' with each column's floor (0 ordinary, 1 nothing, 2 stone); then sprites,
' one per row: kind, x, y
Private Sub RayLoadMap(ByVal nm As String)
    Dim ws As Worksheet, a As Variant, x As Long, y As Long, r As Long, n As Long
    Set ws = SheetByName("MAP_" & nm)
    MW = CLng(ws.Range("A1").Value): MH = CLng(ws.Range("B1").Value)
    a = ws.Range(ws.Cells(2, 1), ws.Cells(MH + 2, MW)).Value2
    ReDim Map(0 To MW - 1, 0 To MH - 1)
    ReDim Region(0 To MW - 1)
    For y = 0 To MH - 1
        For x = 0 To MW - 1
            Map(x, y) = CLng(a(y + 1, x + 1))
        Next x
    Next y
    For x = 0 To MW - 1
        Region(x) = CLng(a(MH + 1, x + 1))
    Next x
    n = LastRow(ws, 1) - (MH + 3)
    If n < 0 Then n = 0
    SpN = n
    ReDim SpK(1 To n + 1): ReDim SpX(1 To n + 1): ReDim SpY(1 To n + 1): ReDim SpOn(1 To n + 1)
    drvI = 0
    For r = 1 To n
        SpK(r) = CStr(ws.Cells(MH + 3 + r, 1).Value)
        SpX(r) = CDbl(ws.Cells(MH + 3 + r, 2).Value) + 0.5
        SpY(r) = CDbl(ws.Cells(MH + 3 + r, 3).Value) + 0.5
        SpOn(r) = True
        If SpK(r) = "start" Then px = SpX(r): py = SpY(r): SpOn(r) = False
        If SpK(r) = "driver" Then drvI = r
        If Left$(SpK(r), 4) = "page" Then SpOn(r) = Not HasPage(CLng(Mid$(SpK(r), 5)))
    Next r
    curMap = nm
    secretOpen = False
End Sub

Public Sub RayEnter(ByVal nm As String)
    gTrace = "ray " & nm
    If Not IsArrayReady() Then RayLoadTextures
    gTrace = "ray map " & nm
    RayLoadMap nm
    gTrace = "ray start " & nm
    ReDim ZBuf(1 To RW): ReDim RB(0 To RW * RH - 1)
    dirX = 1: dirY = 0: plX = 0: plY = PLANE
    UsePalette "RAY_" & nm
    gMode = M_RAY
    gDrvStage = 0
    gTyped = ""
    drvLastMs = NowMs()
    If drvI > 0 Then SpOn(drvI) = (Rnd < 0.55 + 0.05 * gNight)
    MarkVisited nm
    ZoneSound nm
    gTrace = "ray render " & nm
    RayRender
    ZoneCard nm
    gTrace = "ray ok " & nm
End Sub

Private Function IsArrayReady() As Boolean
    On Error GoTo No
    IsArrayReady = (UBound(TexPx, 1) = 24)
    Exit Function
No:
    IsArrayReady = False
End Function

Private Function Cell(ByVal x As Long, ByVal y As Long) As Long
    If x < 0 Or y < 0 Or x >= MW Or y >= MH Then Cell = 9: Exit Function
    Cell = Map(x, y)
End Function

' drawing
Public Sub RayRender(Optional ByVal showIt As Boolean = True)
    Dim x As Long, y As Long, h2 As Long, camX As Double, rdx As Double, rdy As Double
    Dim mx As Long, my As Long, sdx As Double, sdy As Double, ddx As Double, ddy As Double
    Dim stX As Long, stY As Long, hit As Long, side As Long, perp As Double, lineH As Long
    Dim y0 As Long, y1 As Long, wx As Double, tx As Long, ty As Long, slot As Long, c As Long, fog As Double, f As Long
    Dim rd0x As Double, rd0y As Double, rd1x As Double, rd1y As Double, rowD As Double, fx As Double, fy As Double
    Dim fsx As Double, fsy As Double, cx As Long, cy As Long, reg As Long, fl As Long, ce As Long, sk As Long
    Dim ang As Double, t0 As Double, texStep As Double, texPos As Double, fd As Double, row As Long, roc As Long, d16 As Double
    t0 = NowMs()
    h2 = RH \ 2
    ' fog per unit of distance
    If curMap = "SAND" Then
        fog = 0.18
    ElseIf Region(Int(px)) = 2 Then
        fog = 0.32
    ElseIf Region(Int(px)) = 1 Then
        fog = 0.3
    Else
        fog = 0.38
    End If
    ' floors and ceilings, row by row (Lode Vandevenne's floor casting)
    rd0x = dirX - plX: rd0y = dirY - plY: rd1x = dirX + plX: rd1y = dirY + plY
    ang = Atn2(dirY, dirX)
    For y = h2 + 1 To RH
        rowD = (0.5 * RH) / (y - h2 - 0.5)
        fsx = rowD * (rd1x - rd0x) / RW: fsy = rowD * (rd1y - rd0y) / RW
        fx = px + rowD * rd0x: fy = py + rowD * rd0y
        fd = rowD * fog
        row = (y - 1) * RW - 1: roc = (RH - y) * RW - 1
        For x = 1 To RW
            f = Int(fd + BayerM(x And 3, y And 3) / 16#)
            If f > 7 Then f = 7
            cx = Int(fx): cy = Int(fy)
            tx = Int(TS * (fx - cx)) And (TS - 1): ty = Int(TS * (fy - cy)) And (TS - 1)
            If cx >= 0 And cx < MW Then reg = Region(cx) Else reg = 0
            If curMap = "SAND" Then
                fl = 20
                ce = -1
            ElseIf reg = 1 Then
                fl = 5: ce = 5
            ElseIf reg = 2 Then
                fl = 22: ce = -2
            Else
                fl = 17
                If (cx Mod 3) = 1 And (cy Mod 3) = 1 Then ce = 19 Else ce = 18
            End If
            c = TexPx(fl, ty * TS + tx)
            RB(row + x) = DkT(f, c)
            ' the ceiling, mirrored
            If ce >= 0 Then
                c = TexPx(ce, ty * TS + tx)
                RB(roc + x) = DkT(f, c)
            ElseIf ce = -2 Then
                RB(roc + x) = ColorIdx(R_ASH, 0)
            End If
            fx = fx + fsx: fy = fy + fsy
        Next x
    Next y
    ' sky (sandpit only)
    If curMap = "SAND" And SkyOK Then
        For x = 1 To RW
            sk = Int((ang + Atn((x - RW / 2) / RW * 2 * PLANE)) / 6.2831853 * 256 * 2) And 255
            For y = 1 To h2
                RB((y - 1) * RW + x - 1) = Sky(((y - 1) * 64 \ h2) * 256 + sk)
            Next y
        Next x
    End If
    ' walls
    For x = 1 To RW
        camX = 2 * (x - 0.5) / RW - 1
        rdx = dirX + plX * camX: rdy = dirY + plY * camX
        mx = Int(px): my = Int(py)
        If rdx = 0 Then ddx = 1E+30 Else ddx = Abs(1 / rdx)
        If rdy = 0 Then ddy = 1E+30 Else ddy = Abs(1 / rdy)
        If rdx < 0 Then
            stX = -1: sdx = (px - mx) * ddx
        Else
            stX = 1: sdx = (mx + 1 - px) * ddx
        End If
        If rdy < 0 Then
            stY = -1: sdy = (py - my) * ddy
        Else
            stY = 1: sdy = (my + 1 - py) * ddy
        End If
        hit = 0
        Do While hit = 0
            If sdx < sdy Then
                sdx = sdx + ddx: mx = mx + stX: side = 0
            Else
                sdy = sdy + ddy: my = my + stY: side = 1
            End If
            hit = Cell(mx, my)
            If hit > 0 And hit = 4 And secretOpen Then hit = 0
        Loop
        If side = 0 Then perp = sdx - ddx Else perp = sdy - ddy
        If perp < 0.01 Then perp = 0.01
        ZBuf(x) = perp
        lineH = Int(RH / perp)
        y0 = h2 - lineH \ 2 + 1: y1 = h2 + lineH \ 2
        If side = 0 Then wx = py + perp * rdy Else wx = px + perp * rdx
        wx = wx - Int(wx)
        tx = Int(wx * TS)
        If (side = 0 And rdx < 0) Or (side = 1 And rdy > 0) Then tx = TS - 1 - tx
        slot = WallSlot(hit)
        If slot > 16 Then slot = 9
        fd = perp * fog + side * 0.75
        texStep = TS / lineH
        texPos = 0
        If y0 < 1 Then texPos = (1 - y0) * texStep: y0 = 1
        If y1 > RH Then y1 = RH
        roc = (y0 - 1) * RW + x - 1
        For y = y0 To y1
            ty = Int(texPos) And (TS - 1)
            texPos = texPos + texStep
            c = TexPx(slot, ty * TS + tx)
            f = Int(fd + BayerM(x And 3, y And 3) / 16#)
            If f > 7 Then f = 7
            RB(roc) = DkT(f, c)
            roc = roc + RW
        Next y
    Next x
    DrawSprites fog
    ' double to 320 x 240
    y0 = 0
    For y = 0 To RH - 1
        y1 = y0 + SCR_W
        For x = y * RW To y * RW + RW - 1
            FB(y0) = RB(x): FB(y0 + 1) = RB(x): FB(y1) = RB(x): FB(y1 + 1) = RB(x)
            y0 = y0 + 2: y1 = y1 + 2
        Next x
        y0 = y1
    Next y
    lastFrameMs = NowMs() - t0
    If showIt Then Present
End Sub

Private Function Atn2(ByVal y As Double, ByVal x As Double) As Double
    If x > 0 Then
        Atn2 = Atn(y / x)
    ElseIf x < 0 Then
        Atn2 = Atn(y / x) + IIf(y >= 0, 3.14159265358979, -3.14159265358979)
    Else
        Atn2 = IIf(y >= 0, 1.5707963267949, -1.5707963267949)
    End If
    If Atn2 < 0 Then Atn2 = Atn2 + 6.28318530717959
End Function

Private Function SpriteKey(ByVal k As String) As String
    Select Case k
        Case "driver"
            ' animation frames 0 1 2 3 3 2 1
            SpriteKey = "SPR_DRIVER" & Choose((Int(NowMs() / 170) And 7) + 1, "", "", "1", "2", "3", "3", "2", "1")
        Case "sunflower": SpriteKey = "SPR_SUNFLOWER"
        Case "rabbit": SpriteKey = "SPR_RABBIT"
        Case "palm": SpriteKey = "SPR_PALM"
        Case Else
            If Left$(k, 4) = "page" Then SpriteKey = "SPR_PAGE"
    End Select
End Function

Private Sub DrawSprites(ByVal fog As Double)
    Dim order() As Long, dist() As Double, i As Long, j As Long, t As Long, n As Long
    Dim sx As Double, sy As Double, inv As Double, trX As Double, trY As Double, scrX As Long
    Dim h As Long, w As Long, y0 As Long, x0 As Long, x As Long, y As Long, tx As Long, ty As Long
    Dim b() As Byte, ii As Long, v As Long, f As Long, iw As Long, ih As Long
    If SpN = 0 Then Exit Sub
    ReDim order(1 To SpN): ReDim dist(1 To SpN)
    For i = 1 To SpN
        If SpOn(i) And Len(SpriteKey(SpK(i))) > 0 Then
            n = n + 1
            order(n) = i
            dist(n) = (px - SpX(i)) ^ 2 + (py - SpY(i)) ^ 2
        End If
    Next i
    For i = 1 To n - 1                       ' sort far to near
        For j = i + 1 To n
            If dist(j) > dist(i) Then
                t = order(i): order(i) = order(j): order(j) = t
                sx = dist(i): dist(i) = dist(j): dist(j) = sx
            End If
        Next j
    Next i
    inv = 1 / (plX * dirY - dirX * plY)
    For j = 1 To n
        i = order(j)
        ii = ImgIndex(SpriteKey(SpK(i)))
        If ii > 0 Then
            ImgToArray ii, b
            iw = ImgWidth(ii): ih = ImgHeight(ii)
            sx = SpX(i) - px: sy = SpY(i) - py
            trX = inv * (dirY * sx - dirX * sy)
            trY = inv * (-plY * sx + plX * sy)
            If trY > 0.1 Then
                scrX = Int((RW / 2) * (1 + trX / trY))
                h = Int(RH / trY)                ' a sprite frame is as tall as a wall
                w = h \ 2
                y0 = RH \ 2 + h \ 2 - h + 1
                x0 = scrX - w \ 2
                f = Int(trY * fog)
                If f > 7 Then f = 7
                For x = x0 To x0 + w - 1
                    If x >= 1 And x <= RW Then
                        If trY < ZBuf(x) Then
                            tx = Int((x - x0) * iw / w)
                            For y = y0 To y0 + h - 1
                                If y >= 1 And y <= RH Then
                                    ty = Int((y - y0) * ih / h)
                                    v = b(ty * iw + tx)
                                    If v <> TRANSP Then
                                        RB((y - 1) * RW + x - 1) = DkT(f, v)
                                    End If
                                End If
                            Next y
                        End If
                    End If
                Next x
            End If
        End If
    Next j
End Sub

' moving
Private Function Blocked(ByVal x As Double, ByVal y As Double) As Long
    Dim c As Long, i As Long
    c = Cell(Int(x), Int(y))
    If c = 4 And secretOpen Then c = 0
    Blocked = c
    If c = 0 Then
        For i = 1 To SpN
            If SpOn(i) And SpK(i) <> "driver" And Left$(SpK(i), 4) <> "page" Then
                If (x - SpX(i)) ^ 2 + (y - SpY(i)) ^ 2 < 0.09 Then Blocked = -1: Exit Function
            End If
        Next i
    End If
End Function

Public Sub RayMove(ByVal fwd As Double, ByVal rot As Double)
    Dim nx As Double, ny As Double, c As Double, s As Double, ox As Double, b As Long
    ClearMessage
    If rot <> 0 Then
        c = Cos(rot): s = Sin(rot)
        ox = dirX: dirX = dirX * c - dirY * s: dirY = ox * s + dirY * c
        ox = plX: plX = plX * c - plY * s: plY = ox * s + plY * c
    End If
    If fwd <> 0 Then
        nx = px + dirX * fwd: ny = py + dirY * fwd
        b = Blocked(nx + Sgn(dirX * fwd) * 0.22, py)
        If b = 0 Then
            px = nx
        Else
            If ExitCell(b) Then Exit Sub
        End If
        b = Blocked(px, ny + Sgn(dirY * fwd) * 0.22)
        If b = 0 Then
            py = ny
        Else
            If ExitCell(b) Then Exit Sub
        End If
        strideLen = strideLen + Abs(fwd)
        If strideLen > 0.62 Then
            strideLen = 0
            gSteps = gSteps + 1
            PlaySfx "sfx_step"
            AdvanceClock 1
            AddMood IIf(curMap = "SAND", 1, -1), IIf(curMap = "SAND", 1, -1)
        End If
    End If
    RayTick False
    If gMode <> M_RAY Then Exit Sub
    RayRender
    CheckClockEvents
End Sub

' walking into a door
Private Function ExitCell(ByVal b As Long) As Boolean
    Select Case b
        Case 3
            ExitCell = True
            Say Pick("ray_door_pool")
            WaitMs 900
            LinkTo "POOL", "door"
        Case 10
            ExitCell = True
            AddEvent "gallery_out"
            Say Pick("ray_door_flat")
            WaitMs 1100
            LinkTo "FLAT", "door"
        Case 16
            ExitCell = True
            Say Pick("ray_door_front")
            WaitMs 900
            LinkTo "FRONT", "door"
    End Select
End Function

' per-tick updates
Public Sub RayTick(ByVal render As Boolean)
    Dim i As Long, d As Double, nowT As Double, dt As Double, sx As Double, sy As Double, l As Double, st As Long
    nowT = NowMs()
    dt = (nowT - drvLastMs) / 1000#: drvLastMs = nowT
    If dt > 0.5 Then dt = 0.5
    ' pages: walk over one to pick it up
    For i = 1 To SpN
        If SpOn(i) And Left$(SpK(i), 4) = "page" Then
            If (px - SpX(i)) ^ 2 + (py - SpY(i)) ^ 2 < 0.36 Then
                SpOn(i) = False
                PickUpPage CLng(Mid$(SpK(i), 5))
                Exit Sub
            End If
        End If
    Next i
    ' the figure walks towards you
    If drvI > 0 Then
        If SpOn(drvI) Then
            sx = px - SpX(drvI): sy = py - SpY(drvI)
            l = Sqr(sx * sx + sy * sy)
            If l < 0.45 Then
                DriverContact
                Exit Sub
            End If
            If l > 0.01 And Not gHeadless Then
                If Cell(Int(SpX(drvI) + sx / l * dt * 0.42), Int(SpY(drvI))) = 0 Then SpX(drvI) = SpX(drvI) + sx / l * dt * 0.42
                If Cell(Int(SpX(drvI)), Int(SpY(drvI) + sy / l * dt * 0.42)) = 0 Then SpY(drvI) = SpY(drvI) + sy / l * dt * 0.42
            End If
            If l < 2 Then
                st = 3
            ElseIf l < 4 Then
                st = 2
            ElseIf l < 7 Then
                st = 1
            End If
            StaticLevel st
        Else
            StaticLevel 0
        End If
    End If
    ' password
    If curMap = "BACK" And Not secretOpen Then
        If Right$(gTyped, 9) = "WESTWINDS" Then
            secretOpen = True
            gTyped = ""
            AddEvent "westwinds"
            AddLucidity 10
            PlaySfx "sfx_quake"
            Say Pick("westwinds")
            Exit Sub
        End If
    End If
    If render Then RayRender
End Sub

Public Function RayDriverActive() As Boolean
    If drvI > 0 Then RayDriverActive = SpOn(drvI)
End Function

Public Sub RayDriverGone()
    If drvI > 0 Then SpOn(drvI) = False
    StaticLevel 0
End Sub

' SPACE
Public Sub RayLook()
    Dim c As Long, s As String
    c = Cell(Int(px + dirX * 0.9), Int(py + dirY * 0.9))
    If c = 4 And secretOpen Then c = 0
    If c = 0 Then
        s = Pick("ray_open_" & curMap)
    Else
        s = Pick("ray_" & c)
    End If
    If Len(s) = 0 Then s = Pick("closer")
    Say s
End Sub

Public Function RayStateText() As String
    RayStateText = curMap & " " & Format$(px, "0.00") & "," & Format$(py, "0.00") & " secret=" & secretOpen & " frame=" & Format$(lastFrameMs, "0") & "ms"
End Function

' self-test hooks
Public Sub RayTeleport(ByVal x As Double, ByVal y As Double, ByVal ang As Double)
    px = x: py = y
    dirX = Cos(ang): dirY = Sin(ang)
    plX = -dirY * PLANE: plY = dirX * PLANE
End Sub

' jump to a sprite
Public Sub RayGotoSprite(ByVal kind As String)
    Dim i As Long
    For i = 1 To SpN
        If SpK(i) = kind Then px = SpX(i): py = SpY(i): Exit Sub
    Next i
End Sub

Public Sub RayTeleportBack(ByVal d As Double)
    px = px - dirX * d: py = py - dirY * d
End Sub

Public Function RayFrameMs() As Double
    RayFrameMs = lastFrameMs
End Function

Public Function RaySecretOpen() As Boolean
    RaySecretOpen = secretOpen
End Function
