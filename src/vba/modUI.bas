Attribute VB_Name = "modUI"
' Text boxes, menus, pages, title, credits. The UI layer is 320 x 240 in a window
' and 192 x 144 in cells, so positions are worked out from gUW and gUH.
Option Explicit

Private Const LH As Long = 11             ' line height
Public gMsgShown As Boolean
Private menuItems() As String
Private menuN As Long
Public menuSel As Long
Private menuTitle As String
Private cardUntil As Double               ' when the name of the place goes away

' word wrap
' splits s into lines no wider than w pixels; returns the count, lines in found()
Public Function WrapText(ByVal s As String, ByVal w As Long, ByRef found() As String) As Long
    Dim words As Variant, i As Long, cur As String, trial As String, n As Long, paras As Variant, p As Long
    ReDim found(1 To 40)
    paras = Split(s, vbLf)
    For p = 0 To UBound(paras)
        words = Split(Trim$(Replace(CStr(paras(p)), vbCr, "")), " ")
        cur = ""
        For i = 0 To UBound(words)
            If Len(cur) = 0 Then trial = CStr(words(i)) Else trial = cur & " " & CStr(words(i))
            If TextWidth(trial) > w And Len(cur) > 0 Then
                If n >= 39 Then Exit For
                n = n + 1
                found(n) = cur
                cur = CStr(words(i))
            Else
                cur = trial
            End If
        Next i
        If n >= 39 Then Exit For
        n = n + 1
        found(n) = cur
    Next p
    WrapText = n
End Function

' boxes
' dimmed box with a 1 px border
Public Sub UIBox(ByVal x0 As Long, ByVal y0 As Long, ByVal x1 As Long, ByVal y1 As Long)
    UIFill x0, y0, x1, y1, UI_DIM
    UIFill x0 + 1, y0, x1 - 1, y0, U_GREY
    UIFill x0 + 1, y1, x1 - 1, y1, U_GREY
    UIFill x0, y0 + 1, x0, y1 - 1, U_GREY
    UIFill x1, y0 + 1, x1, y1 - 1, U_GREY
End Sub

' the narration box along the bottom of the screen; stays until the next move
Public Sub ShowMessage(ByVal s As String)
    Dim lines() As String, n As Long, i As Long, h As Long, y0 As Long, x0 As Long
    ClearMessage
    If Len(Trim$(s)) = 0 Then Exit Sub
    x0 = 6
    If gUW > 300 Then x0 = 20
    n = WrapText(s, gUW - 2 * x0 - 16, lines)
    If n > 5 Then n = 5
    h = n * LH + 9
    y0 = gUH - x0 \ 2 - 5 - h
    UIBox x0, y0, gUW - x0 + 1, y0 + h
    For i = 1 To n
        UIText lines(i), x0 + 8, y0 + 5 + (i - 1) * LH, U_WHITE, U_BLACK
    Next i
    gMsgShown = True
End Sub

' show a message over whatever is on screen now, and present it
Public Sub Say(ByVal s As String)
    ShowMessage s
    Present
End Sub

Public Sub ClearMessage()
    If UIUsed Then UIClear
    gMsgShown = False
    cardUntil = 0
End Sub

' place name
Public Sub CardShow(ByVal s As String)
    ClearMessage
    UICentre s, gUH \ 14, U_WHITE, U_BLACK
    cardUntil = NowMs() + 2200
    Present
End Sub

Public Sub CardTick()
    If cardUntil = 0 Then Exit Sub
    If NowMs() < cardUntil Then Exit Sub
    ClearMessage
    Present
End Sub

' loading message
Public Sub Notice(ByVal s As String)
    If gHeadless Then Exit Sub
    If gScreenMode = S_CELLS Then
        Application.StatusBar = "NOT AWAKE: " & s
        Exit Sub
    End If
    Clear U_BLACK
    UIClear
    UIText s, 12, gUH - 20, U_LOW
    Present
End Sub

' menus
Public Sub MenuStart(ByVal title As String, ByVal items As String, Optional ByVal sel As Long = 1)
    Dim v As Variant, i As Long
    v = Split(items, "|")
    menuN = UBound(v) + 1
    ReDim menuItems(1 To menuN)
    For i = 1 To menuN
        menuItems(i) = CStr(v(i - 1))
    Next i
    menuTitle = title
    menuSel = sel
    If menuSel < 1 Or menuSel > menuN Then menuSel = 1
End Sub

Public Sub MenuClear()
    menuN = 0
    menuTitle = ""
    menuSel = 1
End Sub

Public Function MenuCount() As Long
    MenuCount = menuN
End Function

Public Function MenuItem(ByVal i As Long) As String
    If i >= 1 And i <= menuN Then MenuItem = menuItems(i)
End Function

' the menu, boxed and in the middle, or (y >= 0) unboxed from a given row down
Public Sub MenuDraw(Optional ByVal y As Long = -1)
    Dim i As Long, w As Long, h As Long, x0 As Long, y0 As Long, tw As Long, col As Long, s As String, lh2 As Long
    UIClear
    lh2 = LH
    If gUW > 300 Then lh2 = 14
    w = TextWidth(menuTitle)
    For i = 1 To menuN
        tw = TextWidth(menuItems(i)) + 10
        If tw > w Then w = tw
    Next i
    w = w + 28
    h = menuN * lh2 + 10
    If Len(menuTitle) > 0 Then h = h + 16
    x0 = (gUW - w) \ 2 + 1
    If y < 0 Then
        y0 = (gUH - h) \ 2 + 1
        UIBox x0, y0, x0 + w - 1, y0 + h - 1
    Else
        y0 = y
    End If
    If Len(menuTitle) > 0 Then
        UICentre menuTitle, y0 + 5, U_WHITE, U_BLACK
        UIFill x0 + 8, y0 + 17, x0 + w - 9, y0 + 17, U_GREY
        y0 = y0 + 16
    End If
    For i = 1 To menuN
        s = menuItems(i)
        If i = menuSel Then col = U_SEL Else col = U_GREY
        UICentre s, y0 + 6 + (i - 1) * lh2, col, U_BLACK
        If i = menuSel Then UIText ">", (gUW - TextWidth(s)) \ 2 - 7, y0 + 6 + (i - 1) * lh2, col, U_BLACK
    Next i
    If gMode = M_TITLE Then DrawFooter
    Present
End Sub

' up / down move the cursor; returns True if the selection moved
Public Function MenuMove(ByVal a As Long) As Boolean
    If a = A_FWD Or a = A_LEFT Then
        menuSel = menuSel - 1
        If menuSel < 1 Then menuSel = menuN
        MenuMove = True
    ElseIf a = A_BACK Or a = A_RIGHT Then
        menuSel = menuSel + 1
        If menuSel > menuN Then menuSel = 1
        MenuMove = True
    End If
    If MenuMove Then PlaySfx "sfx_menu"
End Function

' captions
' white text with a black outline
Public Sub DrawCaption(ByVal s As String, ByVal y As Long)
    Dim x As Long, dx As Long, dy As Long
    x = (gUW - TextWidth(s)) \ 2 + 1
    For dy = -1 To 1
        For dx = -1 To 1
            If dx <> 0 Or dy <> 0 Then UITextRaw s, x + dx, y + dy, U_BLACK, 1
        Next dx
    Next dy
    UITextRaw s, x, y, U_WHITE, 1
End Sub

' Dad's pages
' full-screen lined page
Public Sub ShowPage(ByVal n As Long)
    Dim lines() As String, k As Long, i As Long, y As Long, x0 As Long, x1 As Long, maxL As Long, col As Long
    x0 = gUW \ 12: x1 = gUW - x0
    ClearMessage
    UIFill x0, 4, x1, gUH - 4, U_WHITE
    For y = 18 To gUH - 8 Step LH
        UIFill x0 + 1, y + 9, x1 - 1, y + 9, U_RULE
    Next y
    UIFill x0 + 18, 4, x0 + 18, gUH - 4, U_MARGIN
    UIFill x0, 4, x1, 4, U_GREY
    UIFill x0, gUH - 4, x1, gUH - 4, U_GREY
    UIFill x1, 4, x1, gUH - 4, U_GREY
    k = WrapText(PageText(n), x1 - x0 - 30, lines)
    maxL = (gUH - 20) \ LH
    If k > maxL Then k = maxL
    For i = 1 To k
        If i = 1 Then col = U_RED Else col = U_INK
        UIText lines(i), x0 + 22, 8 + (i - 1) * LH, col
    Next i
    UIText CStr(n), x1 - 10, gUH - 15, U_PALE
    Present
End Sub

' the title
Public Sub DrawTitle()
    gMode = M_TITLE
    ClearMessage
    SetFX 0, 0, False, 0
    If Not BlitView("TITLE") Then Clear U_NIGHT
End Sub

Public Sub TitleMenu()
    Dim items As String
    DrawTitle
    If gNight > 0 Then items = "CONTINUE|NEW GAME|OPTIONS|QUIT" Else items = "NEW GAME|OPTIONS|QUIT"
    MenuStart "", items, 1
    TitleRedraw
End Sub

Public Sub TitleRedraw()
    MenuDraw Int(gUH * 0.58)
End Sub

Private Sub DrawFooter()
    Dim s As String
    UIText "1985 WESTWINDS", 6, gUH - 12, U_LOW, U_BLACK
    If gNight > 0 Then
        s = "NIGHT " & Format$(gNight + 1, "00")
        UIText s, gUW - 6 - TextWidth(s), gUH - 12, U_LOW, U_BLACK
    End If
End Sub

Public Function ScreenName() As String
    ScreenName = Choose(gScreenMode + 1, "FULL SCREEN", "OVER THE SHEET", "CELLS")
End Function

Public Sub OptionsMenu()
    Dim items As String
    DrawTitle
    gMode = M_OPTIONS
    items = "SCREEN  " & ScreenName() & "|MUSIC  " & IIf(gMusicOn, "ON", "OFF") & "|BACK"
    MenuStart "OPTIONS", items, menuSel
    MenuDraw
End Sub

' before the first night
Public Sub Prologue()
    Dim i As Long, s As String, lines() As String, n As Long, k As Long, y As Long
    If gHeadless Then Exit Sub
    ClearMessage
    Clear U_BLACK
    Present
    WaitMs 700
    For i = 1 To 5
        s = Pick("prologue_" & i)
        If Len(s) = 0 Then Exit For
        ClearMessage
        n = WrapText(s, Int(gUW * 0.7), lines)
        y = (gUH - n * 13) \ 2
        For k = 1 To n
            UICentre lines(k), y + (k - 1) * 13, U_WHITE
        Next k
        Present
        If WaitOrKey(1800 + Len(s) * 42) = A_ESC Then Exit For
        ClearMessage
        Present
        WaitMs 260
        If Not gRunning Then Exit For
    Next i
    ClearMessage
End Sub

' credits, at the very end
Public Sub RollCredits()
    Dim lines As Variant, i As Long, y As Long, t As Long, s As String
    lines = Array("NOT AWAKE", "", "PLACES", "rendered in POV-Ray", "", "THE RED CLOTH", "simulated in Blender", "", _
                  "FURNITURE AND ORNAMENTS", "Poly Haven", "", "THE DUMMIES AND THE FACES", "Blender Studio", "", _
                  "TEXTURES", "FreeBASIC, ImageMagick", "", "PICTURES", "GIMP, Fortran", "", _
                  "SOUND AND MUSIC", "synthesised in Fortran")
    s = Join(lines, "|") & "||WORLD|laid out in Julia and Python||THE ENGINE|Visual Basic for Applications||with thanks to|" & _
        "the people who built the Hall|of Tortured Souls into Excel 95||and to DVZ_Tech_1|for showing it could be done|||THE END"
    lines = Split(s, "|")
    Clear U_BLACK
    For t = 0 To (UBound(lines) + 1) * 13 + gUH - 20
        UIClear
        For i = 0 To UBound(lines)
            y = gUH - t + i * 13
            If y > -10 And y < gUH Then
                s = CStr(lines(i))
                If i = 0 Or i = UBound(lines) Then
                    UICentre s, y, U_SEL
                ElseIf UCase$(s) = s Then
                    UICentre s, y, U_GREY
                Else
                    UICentre s, y, U_WHITE
                End If
            End If
        Next i
        Present
        WaitMs 40
        If gHeadless Or Not gRunning Then Exit For
    Next t
End Sub
