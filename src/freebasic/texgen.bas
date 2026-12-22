' Draws the small textures (16 to 64 pixels) as BMP files.
' Uses the null graphics driver, so it doesn't need a display.
' fbc -O 2 texgen.bas ; ./texgen <outdir>
#include "fbgfx.bi"
Using FB

Dim Shared outdir As String

Function rgbJ(r As Integer, g As Integer, b As Integer, j As Integer) As ULong
    ' colour with +/- j random jitter per channel (clamped)
    Dim As Integer d = Int(Rnd * (2 * j + 1)) - j
    r += d : g += d : b += d
    If r < 0 Then r = 0
    If g < 0 Then g = 0
    If b < 0 Then b = 0
    If r > 255 Then r = 255
    If g > 255 Then g = 255
    If b > 255 Then b = 255
    Return RGB(r, g, b)
End Function

Sub SaveTex(img As Any Ptr, nm As String)
    BSave outdir & "/" & nm & ".bmp", img
    Print "  "; nm
End Sub

#include once "glyphs35.bi"

Sub DrawText3x5(img As Any Ptr, x As Integer, y As Integer, s As String, c As ULong, sc As Integer = 1)
    Dim As Integer cx = x
    For k As Integer = 1 To Len(s)
        Dim As String ch = UCase(Mid(s, k, 1))
        Dim As Integer gi = InStr(glyphChars, ch) - 1
        If ch = "#" Then                      ' the hash needs five columns to read as a hash
            Dim As String hsh = "0101011111010101111101010"
            For row As Integer = 0 To 4
                For col As Integer = 0 To 4
                    If Mid(hsh, row * 5 + col + 1, 1) = "1" Then Line img, (cx + col * sc, y + row * sc)-(cx + col * sc + sc - 1, y + row * sc + sc - 1), c, BF
                Next
            Next
            cx += 6 * sc
            Continue For
        End If
        If gi >= 0 Then
            For row As Integer = 0 To 4
                For col As Integer = 0 To 2
                    If Mid(glyphs(gi), row * 3 + col + 1, 1) = "1" Then
                        Line img, (cx + col * sc, y + row * sc)-(cx + col * sc + sc - 1, y + row * sc + sc - 1), c, BF
                    End If
                Next
            Next
        End If
        cx += 4 * sc
    Next
End Sub

' unreadable writing for the plaques
Sub DrawFalseScript(img As Any Ptr, x0 As Integer, y0 As Integer, wdt As Integer, c As ULong)
    Dim As Integer x = x0
    While x < x0 + wdt - 3
        Dim As Integer kind = Int(Rnd * 5)
        Select Case kind
            Case 0 : Line img, (x, y0)-(x, y0 + 4), c : x += 2
            Case 1 : Line img, (x, y0 + 4)-(x + 2, y0), c : x += 3
            Case 2 : Circle img, (x + 1, y0 + 2), 1, c : x += 3
            Case 3 : Line img, (x, y0 + 2)-(x + 2, y0 + 2), c : PSet img, (x + 1, y0), c : x += 3
            Case Else : x += 2                                            ' word gap
        End Select
    Wend
End Sub

#include once "tex_v2.bi"

Sub Main()
    outdir = Command(1)
    If outdir = "" Then outdir = "."
    ScreenRes 320, 240, 32, , GFX_NULL
    Randomize 1987, 3          ' fixed seed + Mersenne Twister: rebuilds are identical
    InitGlyphs()
    Dim As Any Ptr t
    Dim As Integer x, y, i, j

    ' corridor wall: white ceramic, 4x4 tiles of 8px with grey grout
    t = ImageCreate(32, 32)
    For y = 0 To 31 : For x = 0 To 31
        If (x Mod 8) = 0 Or (y Mod 8) = 0 Then
            PSet t, (x, y), rgbJ(150, 156, 150, 4)
        Else
            PSet t, (x, y), rgbJ(222, 228, 220, 3)
        End If
    Next : Next
    For i = 0 To 5          ' a few tiles a shade off, as real walls have
        Dim As Integer tx = Int(Rnd * 4) * 8, ty = Int(Rnd * 4) * 8
        Line t, (tx + 1, ty + 1)-(tx + 7, ty + 7), rgbJ(210, 216, 206, 3), BF
    Next
    SaveTex t, "tile_wall" : ImageDestroy t

    ' corridor floor: grey terrazzo
    t = ImageCreate(32, 32)
    For y = 0 To 31 : For x = 0 To 31
        Dim As Integer v = 120 + Int(Rnd * 18)
        If Rnd < 0.08 Then v = 70 + Int(Rnd * 30)
        If Rnd < 0.04 Then v = 180
        PSet t, (x, y), RGB(v, v + 2, v - 2)
    Next : Next
    SaveTex t, "terrazzo" : ImageDestroy t

    ' tactile paving strip (yellow dots)
    t = ImageCreate(16, 16)
    Line t, (0, 0)-(15, 15), RGB(196, 160, 40), BF
    For y = 2 To 14 Step 4 : For x = 2 To 14 Step 4
        Circle t, (x, y), 1, RGB(232, 204, 80), , , , F
        PSet t, (x + 1, y + 1), RGB(150, 118, 30)
    Next : Next
    SaveTex t, "tactile" : ImageDestroy t

    ' apartment wallpaper: faded diamonds with a small cross
    t = ImageCreate(32, 32)
    Line t, (0, 0)-(31, 31), RGB(176, 150, 150), BF
    For y = 0 To 31 : For x = 0 To 31
        If ((x + y) Mod 16) = 0 Or ((x - y + 32) Mod 16) = 0 Then PSet t, (x, y), RGB(150, 118, 126)
        If Rnd < 0.15 Then PSet t, (x, y), rgbJ(170, 144, 146, 6)
    Next : Next
    For i = 0 To 1 : For j = 0 To 1
        Dim As Integer cx = 8 + i * 16, cy = 8 + j * 16
        PSet t, (cx, cy), RGB(120, 86, 100) : PSet t, (cx - 1, cy), RGB(120, 86, 100) : PSet t, (cx + 1, cy), RGB(120, 86, 100)
        PSet t, (cx, cy - 1), RGB(120, 86, 100) : PSet t, (cx, cy + 1), RGB(120, 86, 100)
    Next : Next
    SaveTex t, "wallpaper" : ImageDestroy t

    ' carpet: teal noise
    t = ImageCreate(32, 32)
    For y = 0 To 31 : For x = 0 To 31
        PSet t, (x, y), rgbJ(40, 92, 96, 14)
    Next : Next
    SaveTex t, "carpet" : ImageDestroy t

    ' floorboards
    t = ImageCreate(32, 64)
    For y = 0 To 63 : For x = 0 To 31
        Dim As Integer plank = x \ 8
        Dim As Integer base_ = 112 + ((plank * 37) Mod 23)
        Dim As Integer grain = Int(6 * Sin((y + plank * 13) * 0.35 + x * 0.2))
        If (x Mod 8) = 0 Then
            PSet t, (x, y), RGB(52, 30, 22)
        ElseIf ((y + plank * 21) Mod 64) = 0 Then
            PSet t, (x, y), RGB(60, 36, 26)
        Else
            PSet t, (x, y), rgbJ(base_ + grain, 72 + grain, 46, 4)
        End If
    Next : Next
    SaveTex t, "floorboards" : ImageDestroy t

    ' grass and hedge
    t = ImageCreate(32, 32)
    For y = 0 To 31 : For x = 0 To 31
        PSet t, (x, y), rgbJ(64, 104, 58, 18)
        If Rnd < 0.06 Then PSet t, (x, y), RGB(120, 150, 80)
    Next : Next
    SaveTex t, "grass" : ImageDestroy t
    t = ImageCreate(32, 32)
    For y = 0 To 31 : For x = 0 To 31
        PSet t, (x, y), rgbJ(30, 62, 40, 12)
    Next : Next
    For i = 0 To 60
        x = Int(Rnd * 32) : y = Int(Rnd * 32)
        Circle t, (x, y), 1 + Int(Rnd * 2), rgbJ(52, 96, 56, 10), , , , F
    Next
    SaveTex t, "hedge" : ImageDestroy t

    ' bathroom: small teal tiles
    t = ImageCreate(16, 16)
    For y = 0 To 15 : For x = 0 To 15
        If (x Mod 4) = 0 Or (y Mod 4) = 0 Then PSet t, (x, y), RGB(200, 210, 204) Else PSet t, (x, y), rgbJ(70, 150, 150, 6)
    Next : Next
    SaveTex t, "bath_tile" : ImageDestroy t

    ' kitchen linoleum
    t = ImageCreate(16, 16)
    For y = 0 To 15 : For x = 0 To 15
        If ((x \ 8) + (y \ 8)) Mod 2 = 0 Then PSet t, (x, y), rgbJ(200, 190, 160, 5) Else PSet t, (x, y), rgbJ(120, 70, 60, 5)
    Next : Next
    SaveTex t, "linoleum" : ImageDestroy t

    ' CRT screen with a spreadsheet
    t = ImageCreate(40, 30)
    Line t, (0, 0)-(39, 29), RGB(212, 226, 214), BF
    Line t, (0, 0)-(39, 3), RGB(40, 120, 70), BF                    ' title bar
    For x = 0 To 39 Step 8 : Line t, (x, 4)-(x, 29), RGB(160, 176, 164) : Next
    For y = 4 To 29 Step 3 : Line t, (0, y)-(39, y), RGB(160, 176, 164) : Next
    Line t, (0, 4)-(5, 29), RGB(190, 200, 192), BF                  ' row headers
    Line t, (17, 13)-(24, 16), RGB(30, 110, 60), B                   ' the selected cell
    For i = 0 To 14
        x = 7 + Int(Rnd * 4) * 8 : y = 6 + Int(Rnd * 7) * 3
        Line t, (x, y)-(x + 2 + Int(Rnd * 4), y), RGB(60, 70, 64)
    Next
    SaveTex t, "crt_sheet" : ImageDestroy t

    ' posters and their variants
    ' poster A: sun, eyes closed / open
    For i = 0 To 1
        t = ImageCreate(32, 48)
        Line t, (0, 0)-(31, 47), RGB(236, 222, 180), BF
        Line t, (0, 0)-(31, 47), RGB(70, 60, 50), B
        Circle t, (16, 18), 9, RGB(224, 132, 40), , , , F
        For j = 0 To 7
            Dim As Double a = j * 3.14159 / 4
            Line t, (16 + Cos(a) * 11, 18 + Sin(a) * 11)-(16 + Cos(a) * 14, 18 + Sin(a) * 14), RGB(224, 132, 40)
        Next
        If i = 0 Then
            Line t, (11, 17)-(14, 17), RGB(80, 40, 20) : Line t, (18, 17)-(21, 17), RGB(80, 40, 20)   ' closed
        Else
            Circle t, (12, 17), 2, RGB(250, 250, 250), , , , F : PSet t, (12, 17), RGB(10, 10, 10)
            Circle t, (20, 17), 2, RGB(250, 250, 250), , , , F : PSet t, (20, 17), RGB(10, 10, 10)
        End If
        Line t, (13, 22)-(19, 22), RGB(80, 40, 20)
        DrawText3x5 t, 3, 34, "SLEEP", RGB(60, 50, 90)
        DrawText3x5 t, 5, 40, "TIGHT", RGB(60, 50, 90)
        SaveTex t, IIf(i = 0, "poster_sun", "poster_sun_awake") : ImageDestroy t
    Next
    ' poster B: one highlighted cell, =A1
    t = ImageCreate(32, 48)
    Line t, (0, 0)-(31, 47), RGB(40, 64, 90), BF
    For x = 2 To 30 Step 7 : Line t, (x, 6)-(x, 34), RGB(90, 120, 150) : Next
    For y = 6 To 34 Step 4 : Line t, (2, y)-(30, y), RGB(90, 120, 150) : Next
    Line t, (9, 14)-(16, 18), RGB(240, 210, 80), BF
    DrawText3x5 t, 6, 38, "=A1", RGB(230, 236, 240)
    SaveTex t, "poster_cell" : ImageDestroy t
    ' poster C: counting sheep, the last one is a number
    t = ImageCreate(48, 32)
    Line t, (0, 0)-(47, 31), RGB(200, 216, 230), BF
    Line t, (0, 22)-(47, 31), RGB(110, 150, 90), BF
    For j = 0 To 2
        Circle t, (8 + j * 13, 16), 4, RGB(246, 246, 240), , , , F
        Line t, (5 + j * 13, 20)-(5 + j * 13, 23), RGB(40, 40, 40) : Line t, (10 + j * 13, 20)-(10 + j * 13, 23), RGB(40, 40, 40)
        PSet t, (12 + j * 13, 14), RGB(40, 40, 40)
    Next
    DrawText3x5 t, 41, 12, "8", RGB(40, 40, 40), 1
    DrawText3x5 t, 3, 2, "COUNT", RGB(50, 60, 90)
    SaveTex t, "poster_sheep" : ImageDestroy t

    ' the corridor sign, and its reversed twin
    For i = 0 To 1
        t = ImageCreate(64, 16)
        Line t, (0, 0)-(63, 15), RGB(24, 96, 64), BF
        Line t, (0, 0)-(63, 15), RGB(220, 230, 220), B
        DrawText3x5 t, 5, 5, "#REF!", RGB(236, 240, 236), 1
        If i = 0 Then
            Line t, (40, 8)-(56, 8), RGB(236, 240, 236) : Line t, (52, 5)-(56, 8), RGB(236, 240, 236) : Line t, (52, 11)-(56, 8), RGB(236, 240, 236)
        Else
            Line t, (40, 8)-(56, 8), RGB(236, 240, 236) : Line t, (44, 5)-(40, 8), RGB(236, 240, 236) : Line t, (44, 11)-(40, 8), RGB(236, 240, 236)
        End If
        SaveTex t, IIf(i = 0, "sign_ref", "sign_ref_rev") : ImageDestroy t
    Next

    ' name plaques for the hall (bronze, false script)
    For i = 0 To 2
        t = ImageCreate(32, 16)
        Line t, (0, 0)-(31, 15), RGB(120, 84, 40), BF
        Line t, (0, 0)-(31, 15), RGB(70, 46, 20), B
        DrawFalseScript t, 3, 3, 26, RGB(230, 196, 120)
        DrawFalseScript t, 3, 9, 20 + i * 2, RGB(210, 172, 100)
        SaveTex t, "plaque" & i : ImageDestroy t
    Next

    ' painted door
    t = ImageCreate(24, 48)
    Line t, (0, 0)-(23, 47), RGB(176, 150, 150), BF
    Line t, (3, 4)-(20, 47), RGB(110, 70, 60), BF
    Line t, (5, 7)-(18, 22), RGB(130, 86, 72), B
    Line t, (5, 26)-(18, 44), RGB(130, 86, 72), B
    Circle t, (17, 27), 1, RGB(220, 190, 90), , , , F
    SaveTex t, "painted_door" : ImageDestroy t

    ' ceiling stain / crack for the paralysis ceiling
    t = ImageCreate(64, 64)
    Line t, (0, 0)-(63, 63), RGB(200, 196, 186), BF
    For y = 0 To 63 : For x = 0 To 63
        If Rnd < 0.2 Then PSet t, (x, y), rgbJ(192, 188, 178, 5)
    Next : Next
    x = 6 : y = 30
    For i = 0 To 90
        Dim As Integer nx = x + 1, ny = y + Int(Rnd * 3) - 1
        Line t, (x, y)-(nx, ny), RGB(110, 104, 96)
        If Rnd < 0.06 Then Line t, (nx, ny)-(nx + Int(Rnd * 6), ny + Int(Rnd * 9) - 4), RGB(130, 124, 116)
        x = nx : y = ny
        If x > 62 Then Exit For
    Next
    Circle t, (44, 18), 9, RGB(176, 166, 140), , , 0.7
    Circle t, (44, 18), 6, RGB(184, 174, 150), , , 0.7
    SaveTex t, "ceiling_crack" : ImageDestroy t
    PaintV2()
End Sub

Main()
