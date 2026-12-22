Attribute VB_Name = "modFrame"
' Frame buffer, palettes, pictures and fonts.
'
' FB is 320 x 240 bytes, one colour number per pixel. UI is a separate layer for
' text and menus. Fades and tints change the palette, not the pixels.
' Present draws to the game window, or to the SCREEN sheet when there isn't one
' (192 x 144 numbers coloured by 56 conditional formats).
Option Explicit

Public FB() As Byte
Private Shown() As Byte                   ' FB with the lettering laid over it
Private Snap() As Byte
Private UI() As Byte
Private UIBlank() As Byte
Public UIUsed As Boolean
Private uiTop As Long, uiBot As Long      ' rows of the lettering layer in use

Private BasePal(0 To 255) As Long         ' &HRRGGBB, as painted
Private PalNow() As Long                  ' after fades and tints
Private PalOut() As Long                  ' after flicker
Private Remap(0 To 255) As Long           ' cells only: nearest of the 56
Private remapOld As Boolean
Public DkT(0 To 7, 0 To 255) As Byte      ' a colour, n shades darker
Private Lum(0 To 255) As Long
Private PalName() As String, PalRow() As Variant
Private PalN As Long
Private palCur As String

Private gScreen As Range
Private gDream As Worksheet
Private CellOut() As Long
Private CellX(1 To 192) As Long, CellY(1 To 144) As Long

' the picture store (decoded the first time each one is needed)
Private ImgSheet As Worksheet
Private ImgKey() As String, ImgPal() As String
Private ImgLastHit As Long
Private ImgW() As Long, ImgH() As Long
Private ImgData() As Variant
Private ImgDone() As Boolean
Private ImgCount As Long

' fonts: NA (the text face, proportional, 9 rows) and S35 (3x5, numbers painted on walls)
Public FontNA(32 To 126, 0 To 8) As Long
Public FontNAW(32 To 126) As Long
Private FontS35(32 To 126, 0 To 4) As Long
Private FontS35W(32 To 126) As Long

' palette effects
Public fxFade As Long                     ' 0..8 eighths darker
Public fxRot As Long                      ' the hue wheel, in sevenths
Public fxInvert As Boolean
Public fxBright As Long                   ' 1 = brighter (lucid)
Private flick As Double
Private camZoom As Double                 ' idle zoom

Private Const BAYER4 As String = "0 8 2 10 12 4 14 6 3 11 1 9 15 7 13 5"
Public BayerM(0 To 3, 0 To 3) As Long
Private VigD() As Byte                    ' distance from the middle of the picture, and the
Private BayT() As Byte                    ' dither pattern, a byte a pixel

' setup
Public Sub FrameInit()
    Dim i As Long, x As Long, y As Long, v As Variant, k As Long, d As Double
    Set gDream = SheetByName("SCREEN")
    Set gScreen = gDream.Range(gDream.Cells(FB_TOP, FB_LEFT), gDream.Cells(FB_TOP + CELL_H - 1, FB_LEFT + CELL_W - 1))
    ReDim FB(0 To PIX_N - 1): ReDim Shown(0 To PIX_N - 1): ReDim Snap(0 To PIX_N - 1)
    ReDim VigD(0 To PIX_N - 1): ReDim BayT(0 To PIX_N - 1)
    ReDim PalNow(0 To 255): ReDim PalOut(0 To 255)
    ReDim CellOut(1 To CELL_H, 1 To CELL_W)
    v = Split(BAYER4, " ")
    For k = 0 To 15
        BayerM(k \ 4, k Mod 4) = CLng(v(k))
    Next k
    i = 0
    For y = 0 To SCR_H - 1
        For x = 0 To SCR_W - 1
            d = ((x - 159.5) / 160#) ^ 2 + ((y - 119.5) / 120#) ^ 2
            VigD(i) = Int(d * 32)
            BayT(i) = BayerM(y And 3, x And 3)
            i = i + 1
        Next x
    Next y
    For x = 1 To CELL_W: CellX(x) = Int((x - 0.5) * SCR_W / CELL_W): Next x
    For y = 1 To CELL_H: CellY(y) = Int((y - 0.5) * SCR_H / CELL_H): Next y
    UISize
    gTrace = "palette": LoadPalettes
    gTrace = "fonts": LoadFonts
    gTrace = "atlas": LoadAtlas
    gTrace = "frame ok"
    flick = 1: camZoom = 1
    Clear U_BLACK
    SetFX 0, 0, False, 0
End Sub

' size of the UI layer for the current screen mode
Private Sub UISize()
    If gScreenMode = S_CELLS Then
        gUW = CELL_W: gUH = CELL_H
    Else
        gUW = SCR_W: gUH = SCR_H
    End If
    ReDim UI(0 To gUW * gUH - 1)
    ReDim UIBlank(0 To gUW * gUH - 1)
    UIUsed = True
    UIClear
End Sub

' open whichever screen is wanted; if a window can't be had, use the cells
Public Sub ScreenOpen(ByVal mode As Long)
    gScreenMode = mode
    If Not gHeadless Then
        If mode = S_CELLS Then
            WinClose
            EnsureConditionalPalette
        ElseIf Not WinOpen(mode) Then
            gScreenMode = S_CELLS
            EnsureConditionalPalette
        End If
    End If
    camZoom = 1
    UISize
    BuildPalette
End Sub

Private Sub LoadPalettes()
    Dim ws As Worksheet, a As Variant, i As Long, k As Long, v As Long, n As Long
    Set ws = SheetByName("PALETTE")
    a = ws.Range("A2:D57").Value2
    For i = 1 To 56
        k = RAMP0 + CLng(a(i, 1))
        BasePal(k) = CLng(a(i, 2)) * 65536 + CLng(a(i, 3)) * 256 + CLng(a(i, 4))
        For n = 0 To 7
            v = (k And 7) - n
            If v < 0 Then v = 0
            DkT(n, k) = (k And &HF8) Or v
        Next n
    Next i
    ' the lettering
    BasePal(U_BLACK) = BasePal(ColorIdx(R_ASH, 0)): BasePal(U_LOW) = BasePal(ColorIdx(R_ASH, 4))
    BasePal(U_GREY) = BasePal(ColorIdx(R_ASH, 5)): BasePal(U_WHITE) = BasePal(ColorIdx(R_ASH, 7))
    BasePal(U_SEL) = BasePal(ColorIdx(R_SODIUM, 7)): BasePal(U_RULE) = BasePal(ColorIdx(R_INDIGO, 6))
    BasePal(U_MARGIN) = BasePal(ColorIdx(R_ROSE, 4)): BasePal(U_RED) = BasePal(ColorIdx(R_ROSE, 2))
    BasePal(U_INK) = BasePal(ColorIdx(R_INDIGO, 1)): BasePal(U_PALE) = BasePal(ColorIdx(R_INDIGO, 4))
    BasePal(U_NIGHT) = BasePal(ColorIdx(R_INDIGO, 2))
    For i = 0 To 47
        For n = 1 To 7: DkT(n, i) = U_BLACK: Next n
        DkT(0, i) = i
    Next i
    ' the pictures' own colours: name, 104 colours, and seven times 104 for
    ' which of them stands in for each when it's one to seven shades darker
    Set ws = SheetByName("PALS")
    PalN = LastRow(ws, 1)
    ReDim PalName(1 To PalN): ReDim PalRow(1 To PalN)
    For i = 1 To PalN
        a = ws.Range(ws.Cells(i, 1), ws.Cells(i, 833)).Value2
        PalName(i) = CStr(a(1, 1))
        PalRow(i) = a
    Next i
    palCur = ""
    UsePalette PalName(1)
End Sub

Public Sub UsePalette(ByVal nm As String)
    Dim i As Long, k As Long, n As Long, c As Long
    If Len(nm) = 0 Or nm = palCur Then Exit Sub
    For i = 1 To PalN
        If PalName(i) = nm Then Exit For
    Next i
    If i > PalN Then Exit Sub
    For k = 0 To 103
        BasePal(104 + k) = CLng(PalRow(i)(1, 2 + k))
        DkT(0, 104 + k) = 104 + k
    Next k
    For n = 1 To 7
        For k = 0 To 103
            DkT(n, 104 + k) = CLng(PalRow(i)(1, 2 + n * 104 + k))
        Next k
    Next n
    palCur = nm
    For k = 0 To 255
        c = BasePal(k)
        Lum(k) = ((c \ 65536) * 77 + ((c \ 256) And 255) * 150 + (c And 255) * 29) \ 256
    Next k
    BuildPalette
End Sub

Private Sub LoadFonts()
    Dim ws As Worksheet, a As Variant, i As Long, j As Long, code As Long, nRows As Long
    Set ws = SheetByName("FONT")
    nRows = LastRow(ws, 1)
    a = ws.Range(ws.Cells(2, 1), ws.Cells(nRows, 12)).Value2
    For code = 32 To 126
        FontNAW(code) = 3: FontS35W(code) = 3
    Next code
    For i = 1 To UBound(a, 1)
        code = CLng(a(i, 2))
        If code >= 32 And code <= 126 Then
            If CStr(a(i, 1)) = "NA" Then
                FontNAW(code) = CLng(a(i, 3))
                For j = 0 To 8: FontNA(code, j) = CLng(a(i, 4 + j)): Next j
            Else
                FontS35W(code) = CLng(a(i, 3))
                For j = 0 To 4: FontS35(code, j) = CLng(a(i, 4 + j)): Next j
            End If
        End If
    Next i
End Sub

' reads the index only; pixels are loaded on first use
Private Sub LoadAtlas()
    Dim a As Variant, i As Long, n As Long
    Set ImgSheet = SheetByName("ATLAS")
    n = LastRow(ImgSheet, 1) - 1
    ImgCount = n
    ReDim ImgKey(1 To n): ReDim ImgPal(1 To n)
    ReDim ImgW(1 To n): ReDim ImgH(1 To n): ReDim ImgData(1 To n): ReDim ImgDone(1 To n)
    a = ImgSheet.Range(ImgSheet.Cells(2, 1), ImgSheet.Cells(n + 1, 4)).Value2
    For i = 1 To n
        ImgKey(i) = CStr(a(i, 1))
        ImgW(i) = CLng(a(i, 2)): ImgH(i) = CLng(a(i, 3))
        ImgPal(i) = CStr(a(i, 4))
    Next i
    ImgLastHit = 0
End Sub

Public Function ImgIndex(ByVal key As String) As Long
    Dim i As Long
    If ImgLastHit > 0 Then
        If ImgKey(ImgLastHit) = key Then ImgIndex = ImgLastHit: Exit Function
    End If
    For i = 1 To ImgCount
        If ImgKey(i) = key Then
            ImgIndex = i
            ImgLastHit = i
            Exit Function
        End If
    Next i
End Function

Public Function HasImage(ByVal key As String) As Boolean
    HasImage = (ImgIndex(key) > 0)
End Function

' Full pictures (those with a palette) are two pixels to a character, which
' is how VBA stores strings, so they can be assigned to a Byte array.
' Textures and sprites are one character a pixel: the low byte is the colour.
Private Sub DecodeImage(ByVal i As Long)
    Dim raw() As Byte, px() As Byte, n As Long, k As Long
    If Len(ImgPal(i)) > 0 Then
        StrBytes CStr(ImgSheet.Cells(i + 1, 5).Value) & CStr(ImgSheet.Cells(i + 1, 6).Value), px
    Else
        n = ImgW(i) * ImgH(i)
        ReDim px(0 To n - 1)
        StrBytes CStr(ImgSheet.Cells(i + 1, 5).Value), raw
        For k = 0 To n - 1
            px(k) = raw(2 * k)
        Next k
    End If
    ImgData(i) = px
    ImgDone(i) = True
End Sub

Public Function ImgWidth(ByVal i As Long) As Long
    ImgWidth = ImgW(i)
End Function

Public Function ImgHeight(ByVal i As Long) As Long
    ImgHeight = ImgH(i)
End Function

Public Sub ImgToArray(ByVal i As Long, ByRef dest() As Byte)
    If Not ImgDone(i) Then DecodeImage i
    dest = ImgData(i)
End Sub

' drawing (coordinates count from 1)
Public Sub Clear(ByVal idx As Long)
    Dim i As Long
    For i = 0 To PIX_N - 1
        FB(i) = idx
    Next i
End Sub

Public Function BlitView(ByVal key As String, Optional ByVal mirror As Boolean = False) As Boolean
    Dim i As Long, y As Long, a As Long, b As Long, t As Byte
    i = ImgIndex(key)
    If i = 0 Then Exit Function
    If Not ImgDone(i) Then DecodeImage i
    FB = ImgData(i)
    UsePalette ImgPal(i)
    If mirror Then
        For y = 0 To SCR_H - 1
            a = y * SCR_W: b = a + SCR_W - 1
            Do While a < b
                t = FB(a): FB(a) = FB(b): FB(b) = t
                a = a + 1: b = b - 1
            Loop
        Next y
    End If
    BlitView = True
End Function

' sprite with transparency, placed by its top-left corner
Public Sub BlitSprite(ByVal key As String, ByVal x0 As Long, ByVal y0 As Long)
    Dim i As Long, px() As Byte, x As Long, y As Long, sx As Long, sy As Long, v As Long, w As Long, h As Long
    i = ImgIndex(key)
    If i = 0 Then Exit Sub
    ImgToArray i, px
    w = ImgW(i): h = ImgH(i)
    For y = 0 To h - 1
        sy = y0 + y
        If sy >= 1 And sy <= SCR_H Then
            For x = 0 To w - 1
                sx = x0 + x
                If sx >= 1 And sx <= SCR_W Then
                    v = px(y * w + x)
                    If v <> TRANSP Then FB((sy - 1) * SCR_W + sx - 1) = v
                End If
            Next x
        End If
    Next y
End Sub

Public Sub FillRect(ByVal x0 As Long, ByVal y0 As Long, ByVal x1 As Long, ByVal y1 As Long, ByVal idx As Long)
    Dim i As Long, y As Long
    If x0 < 1 Then x0 = 1
    If y0 < 1 Then y0 = 1
    If x1 > SCR_W Then x1 = SCR_W
    If y1 > SCR_H Then y1 = SCR_H
    For y = y0 To y1
        For i = (y - 1) * SCR_W + x0 - 1 To (y - 1) * SCR_W + x1 - 1
            FB(i) = idx
        Next i
    Next y
End Sub

' the whole picture, n shades darker
Public Sub ShadeAll(ByVal n As Long)
    Dim i As Long
    If n > 7 Then n = 7
    If n < 1 Then Exit Sub
    For i = 0 To PIX_N - 1
        FB(i) = DkT(n, FB(i))
    Next i
End Sub

' darken towards the edges
Public Sub Vignette(ByVal strength As Double)
    Dim i As Long, n As Long, s As Long
    s = Int(strength * 15)
    For i = 0 To PIX_N - 1
        n = (VigD(i) * s + BayT(i) * 16&) \ 256
        If n > 0 Then
            If n > 7 Then n = 7
            FB(i) = DkT(n, FB(i))
        End If
    Next i
End Sub

' draw a number into the picture itself (not the UI layer), so it fades
' with it. Uses the S35 font.
Public Sub PaintText(ByVal s As String, ByVal x As Long, ByVal y As Long, ByVal idx As Long, ByVal scl As Long)
    Dim k As Long, ch As Long, row As Long, col As Long, gw As Long, cx As Long
    cx = x
    For k = 1 To Len(s)
        ch = CharCode(Mid$(s, k, 1), True)
        gw = FontS35W(ch)
        For row = 0 To 4
            For col = 0 To gw - 1
                If (FontS35(ch, row) And CLng(2 ^ (gw - 1 - col))) <> 0 Then
                    FillRect cx + col * scl, y + row * scl, cx + (col + 1) * scl - 1, y + (row + 1) * scl - 1, idx
                End If
            Next col
        Next row
        cx = cx + (gw + 1) * scl
    Next k
End Sub

Public Function PaintWidth(ByVal s As String, ByVal scl As Long) As Long
    Dim k As Long, w As Long
    For k = 1 To Len(s)
        w = w + FontS35W(CharCode(Mid$(s, k, 1), True)) + 1
    Next k
    If w > 0 Then w = w - 1
    PaintWidth = w * scl
End Function

Private Function CharCode(ByVal ch As String, ByVal caps As Boolean) As Long
    Dim c As Long
    c = AscW(ch)
    If caps And c >= 97 And c <= 122 Then c = c - 32
    If c < 32 Or c > 126 Then c = 63
    CharCode = c
End Function

' random coloured pixels
Public Sub NoiseFill(ByVal amount As Double)
    Dim i As Long, n As Long
    n = Int(PIX_N * amount)
    For i = 1 To n
        FB(Int(Rnd * PIX_N)) = RAMP0 + Int(Rnd * NCOLORS)
    Next i
End Sub

' replace dark areas with a cell grid
Public Sub CellsShowThrough(ByVal amount As Double)
    Dim i As Long, x As Long, y As Long, lo As Long
    For y = 0 To SCR_H - 1
        For x = 0 To SCR_W - 1
            If Lum(FB(i)) < 26 Then
                If y Mod 9 = 0 Or x Mod 24 = 0 Then
                    FB(i) = ColorIdx(R_ASH, 5)
                ElseIf Rnd < amount Then
                    FB(i) = ColorIdx(R_ASH, 7)
                End If
            End If
            i = i + 1
        Next x
    Next y
End Sub

' colour
Public Sub SetFX(Optional ByVal fade As Long = 0, Optional ByVal rot As Long = 0, Optional ByVal inv As Boolean = False, _
                 Optional ByVal bright As Long = 0)
    fxFade = fade: fxRot = rot: fxInvert = inv: fxBright = bright
    BuildPalette
End Sub

' Build PalNow from BasePal. gOther (after 4:30) turns cool colours
' grey and warm ones rust.
Public Sub BuildPalette()
    Dim i As Long, c As Long, r As Double, g As Double, b As Double, l As Double, w As Double, k As Double
    Dim cs As Double, sn As Double, r2 As Double, g2 As Double, b2 As Double
    k = 1 - fxFade / 8#
    If k < 0 Then k = 0
    cs = Cos(fxRot * 0.8975979): sn = Sin(fxRot * 0.8975979)
    For i = 0 To 47
        PalNow(i) = BasePal(i)
    Next i
    For i = RAMP0 To 207
        c = BasePal(i)
        r = c \ 65536: g = (c \ 256) And 255: b = c And 255
        If fxInvert Then r = 255 - r: g = 255 - g: b = 255 - b
        If gOther Then
            l = 0.3 * r + 0.59 * g + 0.11 * b
            w = (r - b) / (r + g + b + 12) * 3.2
            If w < 0 Then w = 0
            If w > 1 Then w = 1
            r = l * (0.62 + 0.75 * w): g = l * (0.62 - 0.08 * w): b = l * (0.66 - 0.36 * w)
        End If
        If fxRot <> 0 Then
            r2 = (0.299 + 0.701 * cs + 0.168 * sn) * r + (0.587 - 0.587 * cs + 0.33 * sn) * g + (0.114 - 0.114 * cs - 0.497 * sn) * b
            g2 = (0.299 - 0.299 * cs - 0.328 * sn) * r + (0.587 + 0.413 * cs + 0.035 * sn) * g + (0.114 - 0.114 * cs + 0.292 * sn) * b
            b2 = (0.299 - 0.3 * cs + 1.25 * sn) * r + (0.587 - 0.588 * cs - 1.05 * sn) * g + (0.114 + 0.886 * cs - 0.203 * sn) * b
            r = r2: g = g2: b = b2
        End If
        If fxBright > 0 Then r = r * 1.14 + 8: g = g * 1.14 + 8: b = b * 1.14 + 10
        PalNow(i) = PackRGB(r * k, g * k, b * k)
    Next i
    remapOld = True
End Sub

Private Function PackRGB(ByVal r As Double, ByVal g As Double, ByVal b As Double) As Long
    If r < 0 Then r = 0
    If g < 0 Then g = 0
    If b < 0 Then b = 0
    If r > 255 Then r = 255
    If g > 255 Then g = 255
    If b > 255 Then b = 255
    PackRGB = Int(r) * 65536 + Int(g) * 256 + Int(b)
End Function

Public Function ColourNow(ByVal idx As Long) As Long
    ColourNow = PalNow(idx)
End Function

' for the cells: which of the 56 is nearest to each colour as it is now
Private Sub BuildRemap()
    Dim i As Long, k As Long, c As Long, r As Long, g As Long, b As Long, d As Long, best As Long
    Dim pr(0 To 55) As Long, pg(0 To 55) As Long, pb(0 To 55) As Long
    For k = 0 To 55
        c = BasePal(RAMP0 + k)
        pr(k) = c \ 65536: pg(k) = (c \ 256) And 255: pb(k) = c And 255
    Next k
    For i = 32 To 207
        c = PalNow(i)
        r = c \ 65536: g = (c \ 256) And 255: b = c And 255
        best = 2000000000
        For k = 0 To 55
            d = 3 * (r - pr(k)) * (r - pr(k)) + 5 * (g - pg(k)) * (g - pg(k)) + 2 * (b - pb(k)) * (b - pb(k))
            If d < best Then best = d: Remap(i) = k
        Next k
    Next i
    remapOld = False
End Sub

' showing it
Private Sub Compose()
    Dim i As Long, u As Long
    Shown = FB
    If UIUsed And uiBot >= uiTop Then
        For i = (uiTop - 1) * gUW To uiBot * gUW - 1
            u = UI(i)
            If u <> 0 Then
                If u = UI_DIM Then Shown(i) = DkT(6, FB(i)) Else Shown(i) = u
            End If
        Next i
    End If
End Sub

Public Sub Present()
    If gHeadless And Not gHeadlessWrites Then Exit Sub    ' self-test: the sheet write is tested once
    If gScreenMode = S_CELLS Then
        PresentCells
    Else
        Compose
        SendPalette
        BlitShown
    End If
    If Not gHeadless Then DoEvents
End Sub

Private Sub PresentCells()
    Dim r As Long, c As Long, u As Long, b0 As Long, v As Long
    If remapOld Then BuildRemap
    For r = 1 To CELL_H
        b0 = CellY(r) * SCR_W
        For c = 1 To CELL_W
            v = FB(b0 + CellX(c))
            If UIUsed Then
                u = UI((r - 1) * CELL_W + c - 1)
                If u = UI_DIM Then
                    v = DkT(6, v)
                ElseIf u <> 0 Then
                    v = u
                End If
            End If
            CellOut(r, c) = Remap(v)
        Next c
    Next r
    gScreen.Value2 = CellOut
End Sub

Private Sub SendPalette()
    Dim i As Long, c As Long, f As Long
    PalOut = PalNow
    f = Int(flick * 256)
    If f <> 256 Then
        For i = RAMP0 To 207
            c = PalNow(i)
            PalOut(i) = PackRGB(((c \ 65536) * f) \ 256, (((c \ 256) And 255) * f) \ 256, ((c And 255) * f) \ 256)
        Next i
    End If
    WinPalette PalOut
End Sub

Private Sub BlitShown()
    Dim k As Double, t As Double
    k = (camZoom - 1) * 0.4
    t = NowMs()
    WinBlit Shown, camZoom, k * Sin(t / 2300#), k * Sin(t / 3100# + 1)
End Sub

' redraw the last frame with a little flicker and drift
Public Sub IdlePresent()
    Static lastT As Double
    Dim t As Double, tz As Double
    If gHeadless Or gScreenMode = S_CELLS Then Exit Sub
    t = NowMs()
    If t - lastT < 32 Then Exit Sub
    lastT = t
    If Not WinAlive() Then
        gRunning = False
        Exit Sub
    End If
    Select Case gMode
        Case M_WALK, M_FALSE, M_RAY, M_PARA
            Select Case CurZone()
                Case "STAIR", "SHED", "BACK", "MALL"
                    If Rnd < 0.012 Then flick = 0.84 Else flick = 0.985 + Rnd * 0.03
                Case "FLAT", "NULL"
                    flick = flick * 0.8 + (0.96 + Rnd * 0.08) * 0.2
                Case Else
                    flick = 1 + 0.025 * Sin(t / 900#)
            End Select
        Case Else
            flick = 1
    End Select
    If (gMode = M_WALK Or gMode = M_FALSE) And Not UIUsed Then tz = 1.03 Else tz = 1
    camZoom = camZoom + (tz - camZoom) * 0.06
    If tz = 1 And camZoom < 1.0015 Then camZoom = 1
    SendPalette
    BlitShown
End Sub

' show the frame pushed off centre (falling, the lift)
Public Sub PresentAt(ByVal zoom As Double, ByVal ox As Double, ByVal oy As Double)
    If gHeadless Or gScreenMode = S_CELLS Then
        Present
        Exit Sub
    End If
    Compose
    SendPalette
    WinBlit Shown, zoom, ox, oy
    DoEvents
End Sub

Public Sub EnsureConditionalPalette()
    Dim k As Long, fc As Object, c As Long
    On Error Resume Next
    If gScreen.FormatConditions.Count = NCOLORS Then Exit Sub
    gScreen.FormatConditions.Delete
    For k = 0 To NCOLORS - 1
        c = BasePal(RAMP0 + k)
        Set fc = gScreen.FormatConditions.Add(1, 3, "=" & k)     ' xlCellValue, xlEqual
        fc.Interior.Color = RGB(c \ 65536, (c \ 256) And 255, c And 255)
        fc.Font.Color = RGB(c \ 65536, (c \ 256) And 255, c And 255)
    Next k
End Sub

' getting from one view to the next
Public Sub SnapTake()
    Snap = FB
End Sub

Private Function Ease(ByVal f As Double) As Double
    If f > 1 Then f = 1
    Ease = f * f * (3 - 2 * f)
End Function

' walking: zoom in with a slight bob
Public Sub WalkAnim(ByVal ms As Double, ByVal reach As Double)
    Dim t0 As Double, f As Double, z0 As Double
    If gHeadless Then Exit Sub
    If gScreenMode <> S_CELLS Then
        Compose
        SendPalette
        z0 = camZoom
        t0 = NowMs()
        Do
            f = (NowMs() - t0) / ms
            WinBlit Shown, z0 + reach * Ease(f), 0.007 * Sin(f * 6.2832), 0.011 * Abs(Sin(f * 6.2832))
            DoEvents
            If f >= 1 Or Not WinAlive() Then Exit Do
        Loop
    End If
    SnapTake
    SnapZoom 1 + reach
    SnapTake
    If gScreenMode = S_CELLS Then Present
End Sub

' enlarge the snapshot about its middle, into FB
Public Sub SnapZoom(ByVal scl As Double)
    Dim x As Long, y As Long, i As Long, b0 As Long
    Dim mx(0 To 319) As Long
    For x = 0 To SCR_W - 1
        mx(x) = Int((x - 159.5) / scl + 160)
    Next x
    For y = 0 To SCR_H - 1
        b0 = Int((y - 119.5) / scl + 120) * SCR_W
        For x = 0 To SCR_W - 1
            FB(i) = Snap(b0 + mx(x))
            i = i + 1
        Next x
    Next y
End Sub

' turning: slide Snap out and FB in
Public Sub TurnAnim(ByVal dirn As Long, ByVal ms As Double)
    Dim t0 As Double, f As Double, e As Double, z As Double
    If gHeadless Or gScreenMode = S_CELLS Then Exit Sub
    Compose
    SendPalette
    z = camZoom
    t0 = NowMs()
    Do
        f = (NowMs() - t0) / ms
        e = Ease(f)
        WinBlit Snap, z, -dirn * e * z, 0
        WinBlit Shown, z, dirn * (1 - e) * z, 0
        DoEvents
        If f >= 1 Or Not WinAlive() Then Exit Do
    Loop
End Sub

' dithered dissolve from Snap to FB
Public Sub DissolveIn(ByVal ms As Double)
    Dim i As Long, k As Long, t0 As Double
    If gHeadless Or gScreenMode = S_CELLS Then Exit Sub
    SendPalette
    For k = 3 To 15 Step 4
        t0 = NowMs()
        For i = 0 To PIX_N - 1
            If BayT(i) < k Then Shown(i) = FB(i) Else Shown(i) = Snap(i)
        Next i
        BlitShown
        WaitMs ms / 4 - (NowMs() - t0)
    Next k
End Sub

' copy random runs of Snap into FB
Public Sub DissolveFromSnap(ByVal amount As Double)
    Dim i As Long, n As Long, j As Long
    n = Int(PIX_N * amount / 8)
    For i = 1 To n
        j = Int(Rnd * (PIX_N - 8))
        FB(j) = Snap(j): FB(j + 1) = Snap(j + 1): FB(j + 2) = Snap(j + 2): FB(j + 3) = Snap(j + 3)
        FB(j + 4) = Snap(j + 4): FB(j + 5) = Snap(j + 5): FB(j + 6) = Snap(j + 6): FB(j + 7) = Snap(j + 7)
    Next i
End Sub

Public Sub FadeTo(ByVal target As Long, Optional ByVal stepMs As Long = 40)
    Do While fxFade <> target
        If target > fxFade Then fxFade = fxFade + 1 Else fxFade = fxFade - 1
        BuildPalette
        Present
        WaitMs stepMs
    Loop
End Sub

' the lettering layer
Public Sub UIClear()
    If UIUsed Then UI = UIBlank
    UIUsed = False
    uiTop = gUH + 1: uiBot = 0
End Sub

Public Sub UIFill(ByVal x0 As Long, ByVal y0 As Long, ByVal x1 As Long, ByVal y1 As Long, ByVal v As Long)
    Dim i As Long, y As Long
    If x0 < 1 Then x0 = 1
    If y0 < 1 Then y0 = 1
    If x1 > gUW Then x1 = gUW
    If y1 > gUH Then y1 = gUH
    If y1 < y0 Or x1 < x0 Then Exit Sub
    For y = y0 To y1
        For i = (y - 1) * gUW + x0 - 1 To (y - 1) * gUW + x1 - 1
            UI(i) = v
        Next i
    Next y
    If y0 < uiTop Then uiTop = y0
    If y1 > uiBot Then uiBot = y1
    UIUsed = True
End Sub

Public Sub UIText(ByVal s As String, ByVal x As Long, ByVal y As Long, ByVal idx As Long, _
                  Optional ByVal shadow As Long = 0, Optional ByVal scl As Long = 1)
    If shadow > 0 Then UITextRaw s, x + scl, y + scl, shadow, scl
    UITextRaw s, x, y, idx, scl
End Sub

Public Sub UITextRaw(ByVal s As String, ByVal x As Long, ByVal y As Long, ByVal idx As Long, ByVal scl As Long)
    Dim k As Long, ch As Long, row As Long, col As Long, bits As Long, cx As Long, gw As Long, px As Long, py As Long, m As Long
    cx = x
    For k = 1 To Len(s)
        ch = CharCode(Mid$(s, k, 1), False)
        gw = FontNAW(ch)
        For row = 0 To 8
            bits = FontNA(ch, row)
            If bits <> 0 Then
                m = CLng(2 ^ (gw - 1))
                py = y + row * scl
                For col = 0 To gw - 1
                    If (bits And m) <> 0 Then
                        px = cx + col * scl
                        If scl > 1 Then
                            UIFill px, py, px + scl - 1, py + scl - 1, idx
                        ElseIf px >= 1 And px <= gUW And py >= 1 And py <= gUH Then
                            UI((py - 1) * gUW + px - 1) = idx
                        End If
                    End If
                    m = m \ 2
                Next col
            End If
        Next row
        cx = cx + (gw + 1) * scl
    Next k
    If y < uiTop Then uiTop = y
    If uiTop < 1 Then uiTop = 1
    If y + 9 * scl > uiBot Then uiBot = y + 9 * scl
    If uiBot > gUH Then uiBot = gUH
    UIUsed = True
End Sub

Public Sub UICentre(ByVal s As String, ByVal y As Long, ByVal idx As Long, Optional ByVal shadow As Long = 0, Optional ByVal scl As Long = 1)
    UIText s, (gUW - TextWidth(s, scl)) \ 2 + 1, y, idx, shadow, scl
End Sub

Public Function TextWidth(ByVal s As String, Optional ByVal scl As Long = 1) As Long
    Dim k As Long, w As Long
    For k = 1 To Len(s)
        w = w + FontNAW(CharCode(Mid$(s, k, 1), False)) + 1
    Next k
    If w > 0 Then w = w - 1
    TextWidth = w * scl
End Function

Public Function FrameChecksum() As Double
    Dim i As Long, s As Double
    For i = 0 To PIX_N - 1 Step 7
        s = s + CLng(FB(i)) * ((i Mod 13) + 1)
    Next i
    FrameChecksum = s
End Function
