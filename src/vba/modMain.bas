Attribute VB_Name = "modMain"
' Start-up, main loop, input, menus, restoring Excel.
'
' On Windows the loop polls the keyboard. In step mode (and on a Mac) each key is
' an Application.OnKey macro. Both end up in HandleAction.
Option Explicit

Private oldCalc As Long, oldStatus As Boolean, oldFormulaBar As Boolean, oldEvents As Boolean
Private oldHeadings As Boolean, oldFull As Boolean
Private stateSaved As Boolean
Private prevKeys(0 To 13) As Boolean
Private prevLetters(65 To 90) As Boolean
Private lastRepeat As Double
Private forceStep As Boolean
Public Const GAME_VERSION As String = "3.0"
Private pauseFrom As Long
Private memoMap() As Long
Private Const KEYS_LIST As String = "UP DOWN LEFT RIGHT W S A D R SPACE RETURN ESC F2 Z"

' entry points
Public Sub NA_Play()
    If gRunning Then Exit Sub
    On Error GoTo Fail
    gHeadless = False
    gStepMode = forceStep Or (Not IsWindowsHost())
    Boot
    If gStepMode Then
        If gRunning Then BindKeys True
    Else
        MainLoop
    End If
    Exit Sub
Fail:
    Sorry Err.Number, Err.Description
End Sub

Public Sub NA_PlayStepMode()
    forceStep = True
    NA_Play
    forceStep = False
End Sub

' restore Excel, then show the error
Private Sub Sorry(ByVal n As Long, ByVal d As String)
    Dim s As String
    WinClose
    Shutdown False
    s = "NOT AWAKE had to stop." & vbCrLf & vbCrLf & d & " (error " & n & ", at """ & gTrace & """, version " & GAME_VERSION & ", Excel " & _
        Application.Version & ")" & vbCrLf & vbCrLf & "Your pages and journal are safe. "
    If gScreenMode = S_CELLS Then
        s = s & "Try PLAY again; if it stops in the same place, those words in brackets say where."
    Else
        s = s & "If it does this again, try PLAY (STEP MODE), which draws in the cells and needs nothing from Windows."
    End If
    MsgBox s, vbExclamation, "NOT AWAKE"
End Sub

Private Sub Boot()
    Randomize
    gRunning = True
    gTrace = "excel": SaveAppState
    Application.EnableCancelKey = 0          ' xlDisabled, as DVZ does: ESC is a game key here
    LoadState
    gScreenMode = SavedScreen()
    If gScreenMode = S_CELLS Then gTrace = "sheet": LayoutScreen
    gTrace = "frame": FrameInit
    gTrace = "screen": ScreenOpen gScreenMode
    If gScreenMode = S_CELLS Then LayoutScreen
    Notice "loading"
    gTrace = "world": WorldInit
    gTrace = "text": TextInit
    gTrace = "audio": AudioInit
    Application.StatusBar = False
    If Not gRunning Then Exit Sub
    gTrace = "title"
    PlayMusic "theme_title"
    TitleMenu
    If gStepMode Then Say "Step mode. Each key press is one step. ESC for the menu."
End Sub

Private Function SavedScreen() As Long
    Select Case CStr(SheetByName("SAVE").Range("B12").Value)
        Case "CELLS": SavedScreen = S_CELLS
        Case "SHEET": SavedScreen = S_SHEET
        Case Else: SavedScreen = S_FULL
    End Select
    If gStepMode Then SavedScreen = S_CELLS     ' the keys go to Excel, so Excel has to be in front
End Function

' the loop (Windows)
Private Sub MainLoop()
    Dim t0 As Double, a As Long, fwd As Double, rot As Double, dt As Double, lastT As Double, lastRay As Double
    On Error GoTo Fail
    lastT = NowMs()
    Do While gRunning
        t0 = NowMs()
        dt = (t0 - lastT) / 1000#: lastT = t0
        If dt > 0.12 Then dt = 0.12
        KeysBegin
        PollLetters
        a = PollAction()
        If a <> A_NONE Then HandleAction a
        If Not gRunning Then Exit Do
        Select Case gMode
            Case M_RAY
                gTrace = "walking about"
                fwd = 0: rot = 0
                If KeyDown(VK_UP) Or KeyDown(vbKeyW) Then fwd = 1.5 * dt
                If KeyDown(VK_DOWN) Or KeyDown(vbKeyS) Then fwd = -1# * dt
                If KeyDown(VK_LEFT) Or KeyDown(vbKeyA) Then rot = -1.9 * dt
                If KeyDown(VK_RIGHT) Or KeyDown(vbKeyD) Then rot = 1.9 * dt
                If fwd <> 0 Or rot <> 0 Then
                    RayMove fwd, rot
                    lastRay = t0
                ElseIf RayDriverActive() And t0 - lastRay > 85 Then
                    RayTick True
                    lastRay = t0
                Else
                    RayTick False
                    IdlePresent
                End If
                If gMode = M_RAY Then CardTick
            Case M_PARA
                gTrace = "paralysis"
                ParaTick
            Case M_WALK, M_FALSE
                gTrace = "view " & CurrentViewKey()
                ' holding a key keeps walking, at walking pace
                If NowMs() - lastRepeat > 620 Then
                    If KeyDown(VK_UP) Or KeyDown(vbKeyW) Then
                        lastRepeat = NowMs()
                        HandleAction A_FWD
                    End If
                End If
                CardTick
                IdlePresent
            Case Else
                IdlePresent
        End Select
        If gScreenMode <> S_CELLS Then
            If Not WinAlive() Then gRunning = False      ' Alt+F4 on our window: that's a quit
        End If
        Do While NowMs() - t0 < 24 And gRunning
            WaitMs 2
        Loop
        DoEvents
    Loop
    Shutdown True
    Exit Sub
Fail:
    Sorry Err.Number, Err.Description
End Sub

' wait, or until any key; returns the action if a key was pressed
Public Function WaitOrKey(ByVal ms As Double) As Long
    Dim t0 As Double, a As Long
    If gHeadless Then Exit Function
    t0 = NowMs()
    Do While NowMs() - t0 < ms And gRunning
        If gStepMode Then
            WaitMs 50
        Else
            KeysBegin
            a = PollAction()
            If a <> A_NONE Then WaitOrKey = a: Exit Function
            WaitMs 16
            IdlePresent
        End If
    Loop
End Function

' edge-triggered: an action fires on the tick its key goes down
Private Function PollAction() As Long
    Dim keyNames As Variant, i As Long, down As Boolean
    keyNames = Split(KEYS_LIST, " ")
    For i = 0 To UBound(keyNames)
        down = KeyDown(VkFor(CStr(keyNames(i))))
        If down And Not prevKeys(i) Then
            prevKeys(i) = True
            PollAction = ActionFor(CStr(keyNames(i)))
            If PollAction = A_FWD Then lastRepeat = NowMs()
            Exit Function
        End If
        prevKeys(i) = down
    Next i
End Function

' every letter typed, kept for anything that's listening for a word
Private Sub PollLetters()
    Dim k As Long, down As Boolean
    For k = 65 To 90
        down = KeyDown(k)
        If down And Not prevLetters(k) Then TypeLetter Chr$(k)
        prevLetters(k) = down
    Next k
End Sub

Public Sub TypeLetter(ByVal ch As String)
    gTyped = Right$(gTyped & UCase$(ch), 16)
End Sub

Private Function VkFor(ByVal nm As String) As Long
    Select Case nm
        Case "UP": VkFor = VK_UP
        Case "DOWN": VkFor = VK_DOWN
        Case "LEFT": VkFor = VK_LEFT
        Case "RIGHT": VkFor = VK_RIGHT
        Case "SPACE": VkFor = VK_SPACE
        Case "RETURN": VkFor = VK_RETURN
        Case "ESC": VkFor = VK_ESCAPE
        Case "F2": VkFor = VK_F2
        Case Else: VkFor = Asc(nm)
    End Select
End Function

Private Function ActionFor(ByVal nm As String) As Long
    Select Case nm
        Case "UP", "W": ActionFor = A_FWD
        Case "DOWN", "S": ActionFor = A_BACK
        Case "LEFT", "A": ActionFor = A_LEFT
        Case "RIGHT", "D": ActionFor = A_RIGHT
        Case "R": ActionFor = A_CHECK
        Case "SPACE", "RETURN", "Z": ActionFor = A_USE
        Case "ESC": ActionFor = A_ESC
        Case "F2": ActionFor = A_RENDERER
    End Select
End Function

' one action, any mode
Public Sub HandleAction(ByVal a As Long)
    If a = A_RENDERER Then
        ToggleRenderer
        Exit Sub
    End If
    Select Case gMode
        Case M_TITLE: TitleAction a
        Case M_OPTIONS: OptionsAction a
        Case M_WALK
            Select Case a
                Case A_FWD: DoForward
                Case A_LEFT: DoTurn -1
                Case A_RIGHT: DoTurn 1
                Case A_BACK: DoTurnAround
                Case A_CHECK: RealityCheck
                Case A_USE: LookCloser
                Case A_ESC: PauseMenu
            End Select
        Case M_RAY
            Select Case a
                Case A_USE: RayLook
                Case A_CHECK: RealityCheck
                Case A_ESC: PauseMenu
                Case A_FWD
                    If gStepMode Then RayMove 0.5, 0
                Case A_BACK
                    If gStepMode Then RayMove -0.4, 0
                Case A_LEFT
                    If gStepMode Then RayMove 0, -0.3927
                Case A_RIGHT
                    If gStepMode Then RayMove 0, 0.3927
            End Select
        Case M_PARA
            If a = A_ESC Then
                Say "You try to make yourself wake up, but it doesn't work. Breathe."
            Else
                ParaAction a
            End If
        Case M_FALSE
            Select Case a
                Case A_LEFT: DoTurn -1
                Case A_RIGHT: DoTurn 1
                Case A_BACK: DoTurnAround
                Case A_FWD
                    If gFacing = 0 Then
                        FalseGetUp
                    Else
                        Say "You'll have to get up. The door's in front of you."
                    End If
                Case A_CHECK: RealityCheck
                Case A_USE: LookCloser
                Case A_ESC: PauseMenu
            End Select
        Case M_CAR: CarAction a
        Case M_DOC
            PlaySfx "sfx_page"
            ClosePage
        Case M_PAUSE: PauseAction a
        Case M_MEMO: MemoAction a
        Case M_CARD, M_END
            If a = A_USE Then
                PlaySfx "sfx_select"
                StartNight
            ElseIf a = A_ESC Then
                PlayMusic "theme_title"
                TitleMenu
            End If
    End Select
    If gStepMode And Not gRunning Then Shutdown True
End Sub

' full screen, a window over the sheet, or the cells of the sheet itself
Private Sub ToggleRenderer()
    Dim m As Long
    If gStepMode Then Exit Sub
    If gMode = M_CARD Or gMode = M_END Then Exit Sub
    m = (gScreenMode + 1) Mod 3
    If gScreenMode = S_CELLS Then RestoreWindow
    If m = S_CELLS Then LayoutScreen
    ScreenOpen m
    If gScreenMode = S_CELLS And m <> S_CELLS Then LayoutScreen
    SheetByName("SAVE").Range("B12").Value = Choose(gScreenMode + 1, "FULL", "SHEET", "CELLS")
    Select Case gMode
        Case M_TITLE: TitleRedraw
        Case M_OPTIONS: OptionsMenu
        Case M_WALK, M_FALSE: ShowView
        Case M_RAY: RayRender
        Case M_PARA: ParaRender
        Case M_DOC: ClosePage
        Case M_CAR
            If MenuCount() > 0 Then MenuDraw Else Present
        Case Else: MenuDraw
    End Select
End Sub

' title and options
Private Sub TitleAction(ByVal a As Long)
    Dim it As String
    If MenuMove(a) Then
        TitleRedraw
        Exit Sub
    End If
    If a = A_ESC Then
        gRunning = False
        Exit Sub
    End If
    If a <> A_USE Then Exit Sub
    it = MenuItem(menuSel)
    PlaySfx "sfx_select"
    Select Case it
        Case "CONTINUE"
            StopMusic
            StartNight
        Case "NEW GAME"
            ResetState
            StopMusic
            StartNight
        Case "OPTIONS"
            menuSel = 1
            OptionsMenu
        Case "QUIT"
            gRunning = False
    End Select
End Sub

Private Sub OptionsAction(ByVal a As Long)
    Dim it As String
    If MenuMove(a) Then
        MenuDraw
        Exit Sub
    End If
    If a = A_ESC Then
        TitleMenu
        Exit Sub
    End If
    If a <> A_USE Then Exit Sub
    it = MenuItem(menuSel)
    PlaySfx "sfx_select"
    If Left$(it, 6) = "SCREEN" Then
        ToggleRenderer
    ElseIf Left$(it, 5) = "MUSIC" Then
        gMusicOn = Not gMusicOn
        SaveState
        If gMusicOn Then
            PlayMusic "theme_title"
        Else
            StopMusic
        End If
        OptionsMenu
    Else
        TitleMenu
    End If
End Sub

' pause, and Dad's pages
Private Sub PauseMenu()
    pauseFrom = gMode
    gMode = M_PAUSE
    ClearMessage
    If pauseFrom = M_RAY Then
        RayRender False
    Else
        ComposeView
    End If
    ShadeAll 5
    MenuStart ClockText(gDreamMinutes), "CONTINUE|PAGES  " & PageCount() & "/" & NPAGES & "|QUIT GAME", 1
    MenuDraw
    PlaySfx "sfx_menu"
End Sub

Private Sub PauseAction(ByVal a As Long)
    Dim it As String
    If MenuMove(a) Then
        MenuDraw
        Exit Sub
    End If
    If a = A_ESC Then
        ResumeFromPause
        Exit Sub
    End If
    If a <> A_USE Then Exit Sub
    it = MenuItem(menuSel)
    PlaySfx "sfx_select"
    If it = "CONTINUE" Then
        ResumeFromPause
    ElseIf Left$(it, 5) = "PAGES" Then
        MemoMenu
    Else
        gRunning = False
    End If
End Sub

Private Sub ResumeFromPause()
    gMode = pauseFrom
    ClearMessage
    Select Case gMode
        Case M_RAY: RayRender
        Case M_PARA: ParaRender
        Case Else: ShowView
    End Select
End Sub

Public Sub MemoMenu()
    Dim n As Long, items As String, k As Long, firstLine As Variant
    gMode = M_MEMO
    ReDim memoMap(1 To NPAGES + 1)
    For n = 1 To NPAGES
        If HasPage(n) Then
            k = k + 1
            memoMap(k) = n
            firstLine = Split(PageText(n), vbLf)
            items = items & CStr(firstLine(0)) & "|"
        End If
    Next n
    If k = 0 Then items = "(none yet)|"
    MenuStart "Dad's pages", items & "Back", 1
    ClearMessage
    If pauseFrom = M_RAY Then
        RayRender False
    Else
        ComposeView
    End If
    ShadeAll 5
    MenuDraw
End Sub

Private Sub MemoAction(ByVal a As Long)
    Dim i As Long
    If MenuMove(a) Then
        MenuDraw
        Exit Sub
    End If
    If a = A_ESC Then
        gMode = M_PAUSE
        PauseMenuRedraw
        Exit Sub
    End If
    If a <> A_USE Then Exit Sub
    i = menuSel
    If i < MenuCount() And PageCount() > 0 Then
        PlaySfx "sfx_page"
        gPrevMode = M_MEMO
        gMode = M_DOC
        ShowPage memoMap(i)
    Else
        gMode = M_PAUSE
        PauseMenuRedraw
    End If
End Sub

Private Sub PauseMenuRedraw()
    gMode = pauseFrom
    PauseMenu
End Sub

' step mode (OnKey)
Private Sub BindKeys(ByVal bindOn As Boolean)
    Dim k As Variant, procs As Variant, i As Long
    k = Array("{UP}", "{DOWN}", "{LEFT}", "{RIGHT}", "w", "s", "a", "d", "r", " ", "~", "{ENTER}", "{ESC}", "{F2}", "z", _
              "e", "t", "i", "n")
    procs = Array("NA_KUp", "NA_KDown", "NA_KLeft", "NA_KRight", "NA_KW", "NA_KS", "NA_KA", "NA_KD", "NA_KCheck", _
                  "NA_KUse", "NA_KUse", "NA_KUse", "NA_KEsc", "NA_KRenderer", "NA_KUse", "NA_KE", "NA_KT", "NA_KI", "NA_KN")
    On Error Resume Next
    For i = 0 To UBound(k)
        If bindOn Then
            Application.OnKey k(i), procs(i)
        Else
            Application.OnKey k(i)
        End If
    Next i
End Sub

Public Sub NA_KUp(): StepKey A_FWD, "": End Sub
Public Sub NA_KDown(): StepKey A_BACK, "": End Sub
Public Sub NA_KLeft(): StepKey A_LEFT, "": End Sub
Public Sub NA_KRight(): StepKey A_RIGHT, "": End Sub
Public Sub NA_KW(): StepKey A_FWD, "W": End Sub
Public Sub NA_KS(): StepKey A_BACK, "S": End Sub
Public Sub NA_KA(): StepKey A_LEFT, "A": End Sub
Public Sub NA_KD(): StepKey A_RIGHT, "D": End Sub
Public Sub NA_KE(): StepKey A_NONE, "E": End Sub
Public Sub NA_KT(): StepKey A_NONE, "T": End Sub
Public Sub NA_KI(): StepKey A_NONE, "I": End Sub
Public Sub NA_KN(): StepKey A_NONE, "N": End Sub
Public Sub NA_KCheck(): StepKey A_CHECK, "R": End Sub
Public Sub NA_KUse(): StepKey A_USE, "": End Sub
Public Sub NA_KEsc(): StepKey A_ESC, "": End Sub
Public Sub NA_KRenderer(): StepKey A_RENDERER, "": End Sub

Private Sub StepKey(ByVal a As Long, ByVal letter As String)
    Static busy As Boolean
    If busy Or Not gRunning Then Exit Sub
    busy = True
    On Error GoTo Fail
    If Len(letter) > 0 Then TypeLetter letter
    If a <> A_NONE Then HandleAction a
    If gMode = M_RAY And gRunning Then RayTick True
    busy = False
    Exit Sub
Fail:
    busy = False
    Sorry Err.Number, Err.Description
End Sub

' the screen, when it's made of cells
Private Sub LayoutScreen()
    Dim ws As Worksheet, want As Double, k As Long, cw As Double, w As Double
    Set ws = SheetByName("SCREEN")
    Application.ScreenUpdating = True
    ws.Activate
    On Error Resume Next
    ActiveWindow.DisplayGridlines = False
    ActiveWindow.DisplayHeadings = False
    ActiveWindow.DisplayWorkbookTabs = False
    ActiveWindow.DisplayHorizontalScrollBar = False
    ActiveWindow.DisplayVerticalScrollBar = False
    Application.DisplayFormulaBar = False
    ' square pixels: match column width (in points) to row height
    want = ws.Rows(FB_TOP).RowHeight
    cw = ws.Columns(FB_LEFT).ColumnWidth
    For k = 1 To 3
        w = ws.Columns(FB_LEFT).Width
        If w <= 0 Then Exit For
        If Abs(w - want) / want < 0.06 Then Exit For
        cw = cw * want / w
        ws.Range(ws.Columns(FB_LEFT), ws.Columns(FB_LEFT + CELL_W - 1)).ColumnWidth = cw
    Next k
    Application.DisplayFullScreen = True
    ws.Range(ws.Cells(1, 1), ws.Cells(FB_TOP + CELL_H, FB_LEFT + CELL_W)).Select
    ActiveWindow.Zoom = True
    ws.Cells(FB_TOP + CELL_H + 1, 1).Select
    ActiveWindow.ScrollRow = 1: ActiveWindow.ScrollColumn = 1
    ActiveWindow.Caption = "NOT AWAKE"
End Sub

Private Sub RestoreWindow()
    On Error Resume Next
    Application.DisplayFormulaBar = oldFormulaBar
    Application.DisplayFullScreen = oldFull
    ActiveWindow.DisplayHeadings = oldHeadings
    ActiveWindow.DisplayWorkbookTabs = True
    ActiveWindow.DisplayHorizontalScrollBar = True
    ActiveWindow.DisplayVerticalScrollBar = True
    ActiveWindow.Caption = Empty
End Sub

Private Sub SaveAppState()
    If stateSaved Then Exit Sub
    On Error Resume Next
    oldCalc = Application.Calculation
    oldStatus = Application.DisplayStatusBar
    oldFormulaBar = Application.DisplayFormulaBar
    oldEvents = Application.EnableEvents
    oldFull = Application.DisplayFullScreen
    oldHeadings = ActiveWindow.DisplayHeadings
    Application.Calculation = -4135            ' xlCalculationManual
    Application.EnableEvents = False
    Application.DisplayStatusBar = True
    ThisWorkbook.EnableAutoRecover = False      ' stop autosave interrupting the game
    If Not gStepMode Then Application.Interactive = False
    stateSaved = True
End Sub

Private Sub RestoreAppState()
    If Not stateSaved Then Exit Sub
    On Error Resume Next
    Application.Interactive = True
    Application.Calculation = oldCalc
    Application.EnableEvents = oldEvents
    Application.DisplayStatusBar = oldStatus
    Application.StatusBar = False
    Application.EnableCancelKey = 1            ' xlInterrupt
    RestoreWindow
    ThisWorkbook.EnableAutoRecover = True
    stateSaved = False
End Sub

Public Sub Shutdown(ByVal offerSave As Boolean)
    Static inShutdown As Boolean
    If inShutdown Then Exit Sub
    inShutdown = True
    On Error Resume Next
    gRunning = False
    If gStepMode Then BindKeys False
    WinClose
    AudioShutdown
    If gEverPlayed Then SaveState
    RestoreAppState
    SheetByName("MANUAL").Activate
    If offerSave And Not gHeadless And gEverPlayed Then
        If MsgBox("Save the workbook, so the journal and your pages are kept?", vbYesNo + vbQuestion, "NOT AWAKE") = vbYes Then ThisWorkbook.Save
    End If
    inShutdown = False
End Sub
