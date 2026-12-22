' Textures for Hollins Road, the stairwell, the Baths, Green Hill, Arcadia Centre
' and the raycast places. Included by texgen.bas.

' a crayon stroke: two passes, a pixel dropped here and there
Sub Crayon(img As Any Ptr, x1 As Integer, y1 As Integer, x2 As Integer, y2 As Integer, c As ULong)
    Dim As Integer n = Abs(x2 - x1)
    If Abs(y2 - y1) > n Then n = Abs(y2 - y1)
    If n = 0 Then n = 1
    For i As Integer = 0 To n
        Dim As Integer px = x1 + (x2 - x1) * i \ n, py = y1 + (y2 - y1) * i \ n
        If Rnd > 0.12 Then PSet img, (px, py), c
        If Rnd > 0.45 Then PSet img, (px, py + 1), c
    Next
End Sub

' fill a rectangle with back-and-forth crayon scribble
Sub Scribble(img As Any Ptr, x0 As Integer, y0 As Integer, x1 As Integer, y1 As Integer, c As ULong)
    Dim As Integer y = y0
    While y <= y1
        Crayon img, x0 + Int(Rnd * 2), y, x1 - Int(Rnd * 2), y + 1, c
        y += 2
    Wend
End Sub

' made-up glyph on a 5x5 grid
Sub DreamGlyph(img As Any Ptr, x As Integer, y As Integer, sc As Integer, c As ULong)
    Dim As Integer k, a, b
    For k = 0 To 2 + Int(Rnd * 3)
        a = Int(Rnd * 5) : b = Int(Rnd * 5)
        If Rnd < 0.5 Then
            Line img, (x + a * sc, y + b * sc)-(x + 4 * sc, y + b * sc), c
        Else
            Line img, (x + a * sc, y + b * sc)-(x + a * sc, y + 4 * sc), c
        End If
    Next
    If Rnd < 0.4 Then Line img, (x, y)-(x + 4 * sc, y + 4 * sc), c, B
End Sub

Sub BoxBlur(img As Any Ptr, w As Integer, h As Integer, passes As Integer)
    Dim As Integer x, y, p, dx, dy, n, r, g, b
    Dim As ULong buf(0 To w - 1, 0 To h - 1)
    For p = 1 To passes
        For y = 0 To h - 1 : For x = 0 To w - 1
            r = 0 : g = 0 : b = 0 : n = 0
            For dy = -1 To 1 : For dx = -1 To 1
                If x + dx >= 0 And x + dx < w And y + dy >= 0 And y + dy < h Then
                    Dim As ULong q = Point(x + dx, y + dy, img)
                    r += (q Shr 16) And 255 : g += (q Shr 8) And 255 : b += q And 255 : n += 1
                End If
            Next : Next
            buf(x, y) = RGB(r \ n, g \ n, b \ n)
        Next : Next
        For y = 0 To h - 1 : For x = 0 To w - 1
            PSet img, (x, y), buf(x, y)
        Next : Next
    Next
End Sub

' a flower made of five dots round a middle
Sub Flower(img As Any Ptr, cx As Integer, cy As Integer, r As Integer, petal As ULong, midc As ULong)
    For k As Integer = 0 To 4
        Dim As Double a = k * 6.2832 / 5 - 1.5708
        Circle img, (cx + Cos(a) * r, cy + Sin(a) * r), r \ 2 + 1, petal, , , , F
    Next
    Circle img, (cx, cy), r \ 2, midc, , , , F
End Sub

' a toy block face for the sandpit: bevelled square, one fat letter
Sub ToyBlock(nm As String, r As Integer, g As Integer, b As Integer, letter As String)
    Dim As Any Ptr t = ImageCreate(32, 32)
    Dim As Integer x, y
    For y = 0 To 31 : For x = 0 To 31
        PSet t, (x, y), rgbJ(r, g, b, 4)
    Next : Next
    Line t, (0, 0)-(31, 1), RGB(r + (255 - r) \ 2, g + (255 - g) \ 2, b + (255 - b) \ 2), BF
    Line t, (0, 0)-(1, 31), RGB(r + (255 - r) \ 2, g + (255 - g) \ 2, b + (255 - b) \ 2), BF
    Line t, (0, 30)-(31, 31), RGB(r \ 2, g \ 2, b \ 2), BF
    Line t, (30, 0)-(31, 31), RGB(r \ 2, g \ 2, b \ 2), BF
    Line t, (3, 3)-(28, 28), RGB(r \ 2 + 60, g \ 2 + 60, b \ 2 + 60), B
    DrawText3x5 t, 10, 6, letter, RGB(250, 246, 236), 4
    SaveTex t, nm : ImageDestroy t
End Sub

Sub PaintV2()
    Dim As Any Ptr t
    Dim As Integer x, y, i, j, k
    Print "texgen: second batch"

    ' stairwell lino: grey-green, flecked
    t = ImageCreate(32, 32)
    For y = 0 To 31 : For x = 0 To 31
        PSet t, (x, y), rgbJ(96, 112, 100, 5)
        If Rnd < 0.05 Then PSet t, (x, y), RGB(178, 184, 170)
        If Rnd < 0.04 Then PSet t, (x, y), RGB(52, 60, 54)
    Next : Next
    SaveTex t, "lino_speck" : ImageDestroy t

    ' a child's drawing: house, sun, the long grey car
    t = ImageCreate(48, 36)
    Line t, (0, 0)-(47, 35), RGB(240, 236, 222), BF
    For y = 0 To 35 : For x = 0 To 47
        If Rnd < 0.05 Then PSet t, (x, y), RGB(228, 224, 208)
    Next : Next
    Circle t, (7, 6), 3, RGB(240, 200, 40), , , , F
    For k = 0 To 7
        Dim As Double a = k * 0.785
        Crayon t, 7 + Cos(a) * 5, 6 + Sin(a) * 5, 7 + Cos(a) * 7, 6 + Sin(a) * 7, RGB(236, 180, 30)
    Next
    Scribble t, 33, 9, 44, 19, RGB(200, 60, 50)                       ' house
    Crayon t, 32, 9, 38, 3, RGB(120, 60, 40) : Crayon t, 38, 3, 45, 9, RGB(120, 60, 40)
    Line t, (37, 13)-(40, 19), RGB(80, 50, 30), BF
    Crayon t, 0, 31, 47, 30, RGB(70, 150, 60)                          ' ground
    Scribble t, 3, 21, 31, 27, RGB(140, 142, 150)                      ' the car, too long
    Crayon t, 3, 21, 31, 21, RGB(70, 70, 80) : Crayon t, 3, 27, 31, 27, RGB(70, 70, 80)
    For k = 0 To 5                                                       ' too many windows
        Line t, (5 + k * 4, 22)-(7 + k * 4, 24), RGB(90, 140, 210), BF
    Next
    Circle t, (8, 28), 2, RGB(30, 30, 30), , , , F
    Circle t, (26, 28), 2, RGB(30, 30, 30), , , , F
    Crayon t, 14, 20, 16, 16, RGB(40, 40, 40) : Circle t, (16, 15), 1, RGB(40, 40, 40)  ' somebody in it
    SaveTex t, "drawing_car" : ImageDestroy t

    ' wood panelling
    t = ImageCreate(32, 64)
    For y = 0 To 63 : For x = 0 To 31
        Dim As Integer pl = x \ 8
        Dim As Integer gr = Int(7 * Sin(y * 0.21 + pl * 2.1 + Sin(x * 0.7) * 0.6))
        If (x Mod 8) = 0 Then
            PSet t, (x, y), RGB(44, 26, 16)
        Else
            PSet t, (x, y), rgbJ(118 + gr + (pl * 5 Mod 11), 76 + gr, 44, 3)
        End If
    Next : Next
    SaveTex t, "woodpanel" : ImageDestroy t

    ' 1970s wallpaper: orange flowers on mustard
    t = ImageCreate(32, 32)
    For y = 0 To 31 : For x = 0 To 31
        PSet t, (x, y), rgbJ(192, 150, 82, 4)
    Next : Next
    Flower t, 8, 8, 3, RGB(204, 98, 42), RGB(98, 58, 30)
    Flower t, 24, 24, 3, RGB(204, 98, 42), RGB(98, 58, 30)
    Flower t, 24, 6, 2, RGB(170, 120, 52), RGB(120, 80, 40)
    Flower t, 7, 25, 2, RGB(170, 120, 52), RGB(120, 80, 40)
    Line t, (12, 12)-(20, 20), RGB(120, 110, 50)
    Line t, (14, 13)-(16, 11), RGB(120, 110, 50)
    SaveTex t, "wallpaper_floral" : ImageDestroy t

    ' kids' room paper: balloons, stars, triangles in primary colours
    t = ImageCreate(32, 32)
    For y = 0 To 31 : For x = 0 To 31
        PSet t, (x, y), rgbJ(176, 206, 232, 3)
    Next : Next
    Circle t, (22, 8), 3, RGB(222, 52, 50), , , 1.25, F
    Line t, (22, 12)-(21, 18), RGB(90, 90, 110)
    Line t, (4, 4)-(8, 4), RGB(250, 210, 40) : Line t, (6, 2)-(6, 6), RGB(250, 210, 40)
    PSet t, (5, 3), RGB(250, 210, 40) : PSet t, (7, 5), RGB(250, 210, 40)
    For k = 0 To 4 : Line t, (8 + k, 26 - k)-(16 - k, 26 - k), RGB(60, 170, 70) : Next
    Circle t, (27, 26), 2, RGB(40, 90, 210), , , , F
    PSet t, (14, 6), RGB(240, 240, 250) : PSet t, (2, 18), RGB(240, 240, 250) : PSet t, (29, 16), RGB(240, 240, 250)
    SaveTex t, "wallpaper_kids" : ImageDestroy t

    ' beige carpet
    t = ImageCreate(32, 32)
    For y = 0 To 31 : For x = 0 To 31
        PSet t, (x, y), rgbJ(176, 160, 130, 9)
        If Rnd < 0.03 Then PSet t, (x, y), RGB(140, 122, 96)
    Next : Next
    SaveTex t, "carpet_beige" : ImageDestroy t

    ' sofa fabric: brown with big cream flowers
    t = ImageCreate(32, 32)
    For y = 0 To 31 : For x = 0 To 31
        PSet t, (x, y), rgbJ(108, 68, 48, 5)
    Next : Next
    Flower t, 9, 10, 4, RGB(226, 200, 150), RGB(200, 110, 50)
    Flower t, 25, 25, 4, RGB(226, 200, 150), RGB(200, 110, 50)
    Flower t, 25, 7, 2, RGB(180, 120, 70), RGB(90, 50, 30)
    SaveTex t, "floral_fabric" : ImageDestroy t

    ' the test card: bars, a grid, the round middle, a child in it
    t = ImageCreate(64, 48)
    For y = 0 To 47 : For x = 0 To 63
        Dim As ULong tc = RGB(112, 112, 116)
        If (x Mod 8) = 4 Or (y Mod 8) = 4 Then tc = RGB(230, 230, 230)
        Dim As Integer ddx = x - 32, ddy = y - 24
        If ddx * ddx + ddy * ddy <= 21 * 21 Then
            If y < 14 Then
                Select Case (x - 11) \ 7
                    Case 0 : tc = RGB(220, 220, 220)
                    Case 1 : tc = RGB(220, 220, 40)
                    Case 2 : tc = RGB(40, 210, 220)
                    Case 3 : tc = RGB(40, 200, 50)
                    Case 4 : tc = RGB(210, 40, 210)
                    Case Else : tc = RGB(200, 40, 40)
                End Select
            ElseIf y > 34 Then
                Dim As Integer gv = ((x - 11) \ 6) * 28
                If gv > 250 Then gv = 250
                tc = RGB(gv, gv, gv)
            Else
                tc = RGB(196, 188, 170)
            End If
        End If
        PSet t, (x, y), tc
    Next : Next
    Circle t, (32, 24), 21, RGB(240, 240, 240)
    Line t, (26, 15)-(38, 33), RGB(150, 170, 200), BF                     ' the middle picture
    Circle t, (32, 19), 3, RGB(220, 180, 150), , , , F                    ' the girl
    Line t, (29, 17)-(35, 17), RGB(70, 40, 30) : PSet t, (29, 18), RGB(70, 40, 30) : PSet t, (35, 18), RGB(70, 40, 30)
    For k = 0 To 7 : Line t, (32 - k \ 2 - 1, 23 + k)-(32 + k \ 2 + 1, 23 + k), RGB(190, 40, 50) : Next
    PSet t, (31, 19), RGB(20, 20, 30) : PSet t, (33, 19), RGB(20, 20, 30)
    Line t, (36, 22)-(36, 31), RGB(240, 240, 240)                          ' her chalk
    SaveTex t, "testcard" : ImageDestroy t

    ' lace tablecloth
    t = ImageCreate(32, 32)
    For y = 0 To 31 : For x = 0 To 31
        PSet t, (x, y), rgbJ(236, 230, 214, 3)
        Dim As Integer lx = (x Mod 8) - 4, ly = (y Mod 8) - 4
        If lx * lx + ly * ly = 5 Or lx * lx + ly * ly = 4 Then PSet t, (x, y), RGB(160, 150, 132)
        If x Mod 8 = 0 And y Mod 8 = 0 Then PSet t, (x, y), RGB(150, 140, 120)
    Next : Next
    SaveTex t, "lace" : ImageDestroy t

    ' family photo
    t = ImageCreate(24, 30)
    For y = 0 To 29 : For x = 0 To 23
        PSet t, (x, y), RGB(150 + y, 132 + y \ 2, 100)
    Next : Next
    For k = 0 To 2
        Circle t, (5 + k * 7, 8 + (k Mod 2)), 3, RGB(210, 170, 140), , , 1.2, F
        Line t, (2 + k * 7, 13)-(8 + k * 7, 21), RGB(60 + k * 40, 60, 90 - k * 20), BF
    Next
    BoxBlur t, 24, 30, 3
    Line t, (1, 22)-(22, 26), RGB(128, 130, 138), BF                       ' the car, sharp
    Line t, (3, 21)-(15, 22), RGB(110, 112, 120), BF
    PSet t, (22, 24), RGB(250, 240, 200) : PSet t, (1, 24), RGB(220, 40, 40)
    Circle t, (5, 27), 1, RGB(20, 20, 20), , , , F : Circle t, (18, 27), 1, RGB(20, 20, 20), , , , F
    SaveTex t, "photo_blur" : ImageDestroy t

    ' pool tile: small white squares
    t = ImageCreate(32, 32)
    For y = 0 To 31 : For x = 0 To 31
        If (x Mod 8) = 0 Or (y Mod 8) = 0 Then
            PSet t, (x, y), rgbJ(168, 192, 196, 3)
        Else
            PSet t, (x, y), rgbJ(232, 240, 240, 2)
        End If
    Next : Next
    For i = 0 To 2
        Dim As Integer tx = Int(Rnd * 4) * 8, ty = Int(Rnd * 4) * 8
        Line t, (tx + 1, ty + 1)-(tx + 7, ty + 7), rgbJ(214, 232, 236, 2), BF
    Next
    SaveTex t, "tile_pool" : ImageDestroy t

    ' the pool sign
    t = ImageCreate(64, 32)
    Line t, (0, 0)-(63, 31), RGB(244, 244, 240), BF
    Line t, (0, 0)-(63, 31), RGB(196, 40, 40), B
    Line t, (1, 1)-(62, 30), RGB(196, 40, 40), B
    DrawText3x5 t, 12, 5, "NO RUNNING", RGB(30, 50, 120)
    DrawText3x5 t, 14, 13, "NO DIVING", RGB(30, 50, 120)
    DrawText3x5 t, 14, 21, "NO WAKING", RGB(30, 50, 120)
    SaveTex t, "sign_pool" : ImageDestroy t

    ' the pedestal monitor in the dome: a hill, as wallpaper
    t = ImageCreate(40, 30)
    For y = 0 To 29 : For x = 0 To 39
        PSet t, (x, y), RGB(60 + y * 4, 130 + y * 3, 230)
    Next : Next
    Circle t, (20, 52), 34, RGB(80, 190, 50), , , , F
    Circle t, (12, 40), 18, RGB(110, 210, 70), , , , F
    For k = 0 To 3
        Line t, (2, 2 + k * 6)-(5, 5 + k * 6), RGB(240, 240, 250), BF
        Line t, (2, 6 + k * 6)-(5, 6 + k * 6), RGB(250, 250, 250)
    Next
    Line t, (0, 27)-(39, 29), RGB(40, 80, 170), BF
    Line t, (1, 27)-(6, 29), RGB(70, 170, 80), BF
    Circle t, (31, 8), 2, RGB(250, 250, 255), , , 0.5, F : Circle t, (34, 8), 2, RGB(250, 250, 255), , , 0.5, F
    SaveTex t, "desktop_hill" : ImageDestroy t

    ' Arcadia Centre: the name over the doors
    t = ImageCreate(64, 16)
    Line t, (0, 0)-(63, 15), RGB(240, 236, 224), BF
    DrawText3x5 t, 4, 1, "ARCADIA", RGB(40, 64, 150), 2
    Line t, (0, 12)-(21, 13), RGB(230, 90, 150), BF
    Line t, (21, 12)-(42, 13), RGB(60, 190, 190), BF
    Line t, (42, 12)-(63, 13), RGB(240, 200, 60), BF
    SaveTex t, "neon_mall" : ImageDestroy t

    ' the store directory. YOU ARE HERE is in three places
    t = ImageCreate(24, 42)
    Line t, (0, 0)-(23, 41), RGB(232, 226, 210), BF
    Line t, (0, 0)-(23, 4), RGB(30, 120, 118), BF
    Line t, (3, 2)-(20, 2), RGB(240, 240, 240)
    For k = 0 To 8
        Dim As Integer bx = 2 + (k Mod 3) * 7, byy = 7 + (k \ 3) * 8
        Line t, (bx, byy)-(bx + 5, byy + 5), RGB(120 + (k * 47) Mod 120, 120 + (k * 29) Mod 110, 130 + (k * 61) Mod 100), BF
    Next
    Line t, (2, 31)-(20, 31), RGB(130, 130, 130)
    For k = 0 To 3 : Line t, (2, 34 + k * 2)-(10 + (k * 5) Mod 9, 34 + k * 2), RGB(90, 90, 100) : Next
    For k = 0 To 2
        Dim As Integer yx = 5 + k * 6, yy = 13 + ((k * 5) Mod 3) * 8
        Circle t, (yx, yy), 1, RGB(220, 30, 30), , , , F
    Next
    SaveTex t, "mall_directory" : ImageDestroy t

    ' arcade carpet: neon shapes on navy
    t = ImageCreate(32, 32)
    For y = 0 To 31 : For x = 0 To 31
        PSet t, (x, y), rgbJ(20, 18, 52, 3)
    Next : Next
    For k = 0 To 9
        Dim As Integer sx = Int(Rnd * 28), sy = Int(Rnd * 28)
        Dim As ULong nc
        Select Case k Mod 4
            Case 0 : nc = RGB(250, 60, 180)
            Case 1 : nc = RGB(60, 230, 240)
            Case 2 : nc = RGB(250, 230, 60)
            Case Else : nc = RGB(90, 240, 90)
        End Select
        Select Case k Mod 3
            Case 0 : Line t, (sx, sy + 3)-(sx + 2, sy), nc : Line t, (sx + 2, sy)-(sx + 4, sy + 3), nc : Line t, (sx, sy + 3)-(sx + 4, sy + 3), nc
            Case 1 : For i = 0 To 5 : PSet t, (sx + i, sy + Int(1.5 * Sin(i * 1.3))), nc : Next
            Case Else : Circle t, (sx + 2, sy + 2), 1, nc
        End Select
    Next
    SaveTex t, "carpet_arcade" : ImageDestroy t

    ' arcade screen: the bedroom
    t = ImageCreate(32, 24)
    Line t, (0, 0)-(31, 23), RGB(10, 10, 30), BF
    Line t, (2, 6)-(29, 17), RGB(40, 50, 110), BF
    Line t, (2, 15)-(29, 17), RGB(80, 60, 50), BF
    Line t, (4, 12)-(13, 15), RGB(180, 50, 60), BF                     ' bed
    Line t, (4, 11)-(6, 12), RGB(230, 230, 230), BF
    Line t, (21, 8)-(25, 12), RGB(250, 160, 60), BF                    ' window
    Line t, (16, 8)-(19, 15), RGB(20, 20, 30), BF                      ' door, open a bit
    Line t, (16, 8)-(16, 15), RGB(120, 100, 80)
    DrawText3x5 t, 1, 0, "1UP", RGB(240, 60, 60)
    DrawText3x5 t, 18, 0, "00", RGB(240, 240, 240)
    DrawText3x5 t, 6, 19, "START", RGB(250, 220, 60)
    SaveTex t, "arcade_screen" : ImageDestroy t

    ' prize wall
    t = ImageCreate(64, 26)
    Line t, (0, 0)-(63, 25), RGB(192, 172, 140), BF
    For y = 2 To 25 Step 4 : For x = 2 To 63 Step 4 : PSet t, (x, y), RGB(130, 112, 88) : Next : Next
    Line t, (0, 12)-(63, 12), RGB(110, 80, 50) : Line t, (0, 24)-(63, 24), RGB(110, 80, 50)
    Line t, (3, 6)-(8, 7), RGB(230, 190, 60), BF : Circle t, (3, 6), 2, RGB(230, 190, 60)        ' a key
    Line t, (13, 4)-(17, 10), RGB(200, 40, 40), BF : Line t, (17, 6)-(19, 8), RGB(200, 40, 40), BF ' a mitten
    Circle t, (26, 7), 3, RGB(200, 200, 210) : Line t, (26, 2)-(26, 11), RGB(60, 40, 30)          ' a watch
    PSet t, (26, 7), RGB(30, 30, 30)
    Line t, (33, 7)-(44, 10), RGB(140, 142, 150), BF : PSet t, (35, 11), RGB(20, 20, 20) : PSet t, (42, 11), RGB(20, 20, 20)   ' a toy car
    Circle t, (52, 7), 3, RGB(240, 180, 200), , , , F : Line t, (50, 1)-(51, 4), RGB(240, 180, 200), BF : Line t, (53, 1)-(54, 4), RGB(240, 180, 200), BF  ' rabbit
    Line t, (59, 5)-(61, 9), RGB(250, 250, 244), BF                                                  ' a tooth
    Line t, (4, 16)-(12, 21), RGB(60, 90, 200), BF : Line t, (5, 17)-(9, 17), RGB(240, 240, 240)    ' a library card
    Circle t, (21, 18), 3, RGB(220, 40, 60), , , 1.2, F : Line t, (21, 22)-(22, 23), RGB(80, 80, 80) ' a balloon
    Line t, (30, 17)-(37, 18), RGB(240, 120, 200), BF                                                 ' a hair slide
    Circle t, (45, 19), 3, RGB(240, 240, 240), , , , F : PSet t, (44, 18), RGB(30, 30, 30) : PSet t, (46, 18), RGB(30, 30, 30)  ' a ball
    Line t, (52, 15)-(60, 22), RGB(250, 250, 240), BF : Line t, (53, 17)-(59, 17), RGB(120, 120, 120) : Line t, (53, 19)-(58, 19), RGB(120, 120, 120)  ' a page
    For k = 0 To 9 : Line t, (3 + k * 6, 11)-(5 + k * 6, 11), RGB(250, 250, 250) : PSet t, (4 + k * 6, 11), RGB(200, 40, 40) : Next   ' price tags, blank
    SaveTex t, "prize_wall" : ImageDestroy t

    ' raycast places (32 x 32)
    ' back of the house: yellow wallpaper, damp carpet, ceiling tiles, strip lights
    For j = 0 To 1
        t = ImageCreate(32, 32)
        For y = 0 To 31 : For x = 0 To 31
            Dim As Integer m = Abs(((x + y \ 2) Mod 8) - 4)
            If m = 0 And (y Mod 4) < 2 Then
                PSet t, (x, y), rgbJ(176, 162, 92, 3)
            Else
                PSet t, (x, y), rgbJ(198, 184, 108, 3)
            End If
            If y >= 29 Then PSet t, (x, y), rgbJ(150, 130, 80, 3)
        Next : Next
        If j = 1 Then                                                   ' a damp stain and a socket
            For y = 0 To 31 : For x = 0 To 31
                Dim As Integer sdx = x - 10, sdy = y - 20
                If sdx * sdx + sdy * sdy * 2 < 60 + Rnd * 40 Then PSet t, (x, y), rgbJ(160, 140, 84, 4)
            Next : Next
            Line t, (22, 22)-(26, 26), RGB(232, 228, 210), BF
            PSet t, (23, 24), RGB(60, 60, 60) : PSet t, (25, 24), RGB(60, 60, 60)
        End If
        SaveTex t, "rc_back_wall" & j : ImageDestroy t
    Next
    t = ImageCreate(32, 32)
    For y = 0 To 31 : For x = 0 To 31
        PSet t, (x, y), rgbJ(150, 132, 88, 10)
    Next : Next
    SaveTex t, "rc_back_floor" : ImageDestroy t
    For j = 0 To 1
        t = ImageCreate(32, 32)
        For y = 0 To 31 : For x = 0 To 31
            If (x Mod 16) = 0 Or (y Mod 16) = 0 Then
                PSet t, (x, y), RGB(160, 154, 128)
            Else
                PSet t, (x, y), rgbJ(208, 202, 176, 3)
            End If
        Next : Next
        If j = 1 Then
            Line t, (2, 9)-(29, 22), RGB(255, 255, 240), BF
            For x = 4 To 28 Step 4 : Line t, (x, 9)-(x, 22), RGB(226, 228, 210) : Next
        End If
        SaveTex t, "rc_back_ceil" & j : ImageDestroy t
    Next
    ' stars
    t = ImageCreate(32, 32)
    For y = 0 To 31 : For x = 0 To 31
        PSet t, (x, y), RGB(6, 6, 16)
        If Rnd < 0.03 Then PSet t, (x, y), rgbJ(200, 200, 240, 40)
    Next : Next
    PSet t, (9, 9), RGB(255, 255, 255) : PSet t, (10, 9), RGB(255, 255, 255) : PSet t, (9, 10), RGB(255, 255, 255) : PSet t, (10, 10), RGB(255, 255, 255)
    SaveTex t, "rc_stars" : ImageDestroy t
    ' the sandpit: blocks, sand, astroturf, a painted fence, the door out
    ToyBlock "rc_block0", 220, 50, 50, "A"
    ToyBlock "rc_block1", 50, 110, 220, "B"
    ToyBlock "rc_block2", 250, 200, 40, "C"
    ToyBlock "rc_block3", 60, 180, 80, "K"
    t = ImageCreate(32, 32)
    For y = 0 To 31 : For x = 0 To 31
        PSet t, (x, y), rgbJ(228, 202, 142, 9)
        If Rnd < 0.02 Then PSet t, (x, y), RGB(180, 160, 120)
    Next : Next
    SaveTex t, "rc_sand" : ImageDestroy t
    t = ImageCreate(32, 32)
    For y = 0 To 31 : For x = 0 To 31
        If ((y \ 8) Mod 2) = 0 Then PSet t, (x, y), rgbJ(70, 186, 64, 8) Else PSet t, (x, y), rgbJ(90, 204, 76, 8)
    Next : Next
    SaveTex t, "rc_turf" : ImageDestroy t
    t = ImageCreate(32, 32)
    For x = 0 To 31
        Dim As ULong fc
        Select Case (x \ 8)
            Case 0 : fc = RGB(240, 150, 190)
            Case 1 : fc = RGB(250, 226, 110)
            Case 2 : fc = RGB(130, 200, 240)
            Case Else : fc = RGB(160, 230, 150)
        End Select
        For y = 0 To 31
            If (x Mod 8) = 7 Then PSet t, (x, y), RGB(70, 60, 60) Else PSet t, (x, y), fc
        Next
    Next
    For x = 0 To 31 Step 8 : Circle t, (x + 3, 6), 1, RGB(90, 80, 80), , , , F : Circle t, (x + 3, 26), 1, RGB(90, 80, 80), , , , F : Next
    SaveTex t, "rc_fence" : ImageDestroy t
    For j = 0 To 1                                                        ' doors: 0 back of the house, 1 sandpit
        t = ImageCreate(32, 32)
        If j = 0 Then
            For y = 0 To 31 : For x = 0 To 31 : PSet t, (x, y), rgbJ(198, 184, 108, 3) : Next : Next
            Line t, (7, 3)-(24, 31), RGB(120, 92, 60), BF
            Line t, (9, 5)-(22, 15), RGB(100, 76, 50), B : Line t, (9, 18)-(22, 29), RGB(100, 76, 50), B
        Else
            For y = 0 To 31 : For x = 0 To 31 : PSet t, (x, y), rgbJ(240, 150, 190, 3) : Next : Next
            Line t, (7, 3)-(24, 31), RGB(60, 90, 210), BF
            Line t, (14, 10)-(17, 10), RGB(250, 220, 60) : Line t, (15, 8)-(15, 12), RGB(250, 220, 60)
        End If
        Circle t, (21, 18), 1, RGB(230, 200, 80), , , , F
        SaveTex t, "rc_door" & j : ImageDestroy t
    Next

    ' the sandpit sky, wrapped all the way round (256 x 64): flat blue, fat clouds, far hills
    t = ImageCreate(256, 64)
    For y = 0 To 63 : For x = 0 To 255
        PSet t, (x, y), RGB(70 + y * 2, 150 + y, 240)
    Next : Next
    For k = 0 To 11
        Dim As Integer ccx = (k * 71) Mod 256, ccy = 10 + (k * 13) Mod 22
        For i = 0 To 4
            Dim As Integer px2 = ccx + i * 5 - 10
            If px2 < 0 Then px2 += 256
            Circle t, (px2 Mod 256, ccy - (i Mod 2) * 3), 5 + (i Mod 3), RGB(250, 250, 252), , , 0.7, F
        Next
    Next
    For x = 0 To 255
        Dim As Integer hh = 52 + Int(4 * Sin(x * 0.049) + 3 * Sin(x * 0.11 + 1.0))
        Line t, (x, hh)-(x, 63), RGB(120, 190, 120)
    Next
    Circle t, (200, 14), 7, RGB(255, 246, 160), , , , F
    SaveTex t, "rc_sky_sand" : ImageDestroy t
End Sub
