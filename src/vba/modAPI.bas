Attribute VB_Name = "modAPI"
' Windows API calls: window, drawing, keyboard, sound, timer.
' On a Mac these all do nothing and the game runs in step mode, drawn in cells.
'
' The game window is a plain STATIC control owned by Excel, so there is no
' window procedure in VBA. A frame is one StretchDIBits call.
Option Explicit

#If Mac Then
#Else
  #If VBA7 Then
    Private Declare PtrSafe Function GetAsyncKeyState Lib "user32" (ByVal vKey As Long) As Integer
    Private Declare PtrSafe Function mciSendStringA Lib "winmm.dll" (ByVal lpstrCommand As String, _
        ByVal lpstrReturnString As String, ByVal uReturnLength As Long, ByVal hwndCallback As LongPtr) As Long
    Private Declare PtrSafe Function timeBeginPeriod Lib "winmm.dll" (ByVal uPeriod As Long) As Long
    Private Declare PtrSafe Function timeEndPeriod Lib "winmm.dll" (ByVal uPeriod As Long) As Long
    Private Declare PtrSafe Sub SleepMs Lib "kernel32" Alias "Sleep" (ByVal dwMilliseconds As Long)
    Private Declare PtrSafe Function QueryPerformanceCounter Lib "kernel32" (ByRef c As Currency) As Long
    Private Declare PtrSafe Function QueryPerformanceFrequency Lib "kernel32" (ByRef c As Currency) As Long
    Private Declare PtrSafe Function CreateWindowExA Lib "user32" (ByVal dwExStyle As Long, ByVal lpClassName As String, _
        ByVal lpWindowName As String, ByVal dwStyle As Long, ByVal x As Long, ByVal y As Long, ByVal w As Long, ByVal h As Long, _
        ByVal hWndParent As LongPtr, ByVal hMenu As LongPtr, ByVal hInstance As LongPtr, ByVal lpParam As LongPtr) As LongPtr
    Private Declare PtrSafe Function DestroyWindow Lib "user32" (ByVal hwnd As LongPtr) As Long
    Private Declare PtrSafe Function IsWindow Lib "user32" (ByVal hwnd As LongPtr) As Long
    Private Declare PtrSafe Function GetForegroundWindow Lib "user32" () As LongPtr
    Private Declare PtrSafe Function SetForegroundWindow Lib "user32" (ByVal hwnd As LongPtr) As Long
    Private Declare PtrSafe Function SetFocusTo Lib "user32" Alias "SetFocus" (ByVal hwnd As LongPtr) As LongPtr
    Private Declare PtrSafe Function GetDC Lib "user32" (ByVal hwnd As LongPtr) As LongPtr
    Private Declare PtrSafe Function ReleaseDC Lib "user32" (ByVal hwnd As LongPtr, ByVal hdc As LongPtr) As Long
    Private Declare PtrSafe Function GetWindowRect Lib "user32" (ByVal hwnd As LongPtr, ByRef r As Long) As Long
    Private Declare PtrSafe Function MonitorFromWindow Lib "user32" (ByVal hwnd As LongPtr, ByVal flags As Long) As LongPtr
    Private Declare PtrSafe Function GetMonitorInfoA Lib "user32" (ByVal hMon As LongPtr, ByRef mi As Long) As Long
    Private Declare PtrSafe Function GetSystemMetrics Lib "user32" (ByVal n As Long) As Long
    Private Declare PtrSafe Function FindWindowExA Lib "user32" (ByVal hParent As LongPtr, ByVal hAfter As LongPtr, _
        ByVal cls As String, ByVal title As String) As LongPtr
    Private Declare PtrSafe Function ShowCursor Lib "user32" (ByVal bShow As Long) As Long
    Private Declare PtrSafe Function SetStretchBltMode Lib "gdi32" (ByVal hdc As LongPtr, ByVal mode As Long) As Long
    Private Declare PtrSafe Function IntersectClipRect Lib "gdi32" (ByVal hdc As LongPtr, ByVal x0 As Long, ByVal y0 As Long, _
        ByVal x1 As Long, ByVal y1 As Long) As Long
    Private Declare PtrSafe Function StretchDIBits Lib "gdi32" (ByVal hdc As LongPtr, ByVal xDest As Long, ByVal yDest As Long, _
        ByVal wDest As Long, ByVal hDest As Long, ByVal xSrc As Long, ByVal ySrc As Long, ByVal wSrc As Long, ByVal hSrc As Long, _
        ByRef bits As Byte, ByRef info As Long, ByVal usage As Long, ByVal rop As Long) As Long
    Private gWnd As LongPtr
  #Else
    Private Declare Function GetAsyncKeyState Lib "user32" (ByVal vKey As Long) As Integer
    Private Declare Function mciSendStringA Lib "winmm.dll" (ByVal lpstrCommand As String, _
        ByVal lpstrReturnString As String, ByVal uReturnLength As Long, ByVal hwndCallback As Long) As Long
    Private Declare Function timeBeginPeriod Lib "winmm.dll" (ByVal uPeriod As Long) As Long
    Private Declare Function timeEndPeriod Lib "winmm.dll" (ByVal uPeriod As Long) As Long
    Private Declare Sub SleepMs Lib "kernel32" Alias "Sleep" (ByVal dwMilliseconds As Long)
    Private Declare Function QueryPerformanceCounter Lib "kernel32" (ByRef c As Currency) As Long
    Private Declare Function QueryPerformanceFrequency Lib "kernel32" (ByRef c As Currency) As Long
    Private Declare Function CreateWindowExA Lib "user32" (ByVal dwExStyle As Long, ByVal lpClassName As String, _
        ByVal lpWindowName As String, ByVal dwStyle As Long, ByVal x As Long, ByVal y As Long, ByVal w As Long, ByVal h As Long, _
        ByVal hWndParent As Long, ByVal hMenu As Long, ByVal hInstance As Long, ByVal lpParam As Long) As Long
    Private Declare Function DestroyWindow Lib "user32" (ByVal hwnd As Long) As Long
    Private Declare Function IsWindow Lib "user32" (ByVal hwnd As Long) As Long
    Private Declare Function GetForegroundWindow Lib "user32" () As Long
    Private Declare Function SetForegroundWindow Lib "user32" (ByVal hwnd As Long) As Long
    Private Declare Function SetFocusTo Lib "user32" Alias "SetFocus" (ByVal hwnd As Long) As Long
    Private Declare Function GetDC Lib "user32" (ByVal hwnd As Long) As Long
    Private Declare Function ReleaseDC Lib "user32" (ByVal hwnd As Long, ByVal hdc As Long) As Long
    Private Declare Function GetWindowRect Lib "user32" (ByVal hwnd As Long, ByRef r As Long) As Long
    Private Declare Function MonitorFromWindow Lib "user32" (ByVal hwnd As Long, ByVal flags As Long) As Long
    Private Declare Function GetMonitorInfoA Lib "user32" (ByVal hMon As Long, ByRef mi As Long) As Long
    Private Declare Function GetSystemMetrics Lib "user32" (ByVal n As Long) As Long
    Private Declare Function FindWindowExA Lib "user32" (ByVal hParent As Long, ByVal hAfter As Long, _
        ByVal cls As String, ByVal title As String) As Long
    Private Declare Function ShowCursor Lib "user32" (ByVal bShow As Long) As Long
    Private Declare Function SetStretchBltMode Lib "gdi32" (ByVal hdc As Long, ByVal mode As Long) As Long
    Private Declare Function IntersectClipRect Lib "gdi32" (ByVal hdc As Long, ByVal x0 As Long, ByVal y0 As Long, _
        ByVal x1 As Long, ByVal y1 As Long) As Long
    Private Declare Function StretchDIBits Lib "gdi32" (ByVal hdc As Long, ByVal xDest As Long, ByVal yDest As Long, _
        ByVal wDest As Long, ByVal hDest As Long, ByVal xSrc As Long, ByVal ySrc As Long, ByVal wSrc As Long, ByVal hSrc As Long, _
        ByRef bits As Byte, ByRef info As Long, ByVal usage As Long, ByVal rop As Long) As Long
    Private gWnd As Long
  #End If
#End If

' virtual-key codes used by the realtime loop
Public Const VK_RETURN As Long = &HD
Public Const VK_ESCAPE As Long = &H1B
Public Const VK_SPACE As Long = &H20
Public Const VK_LEFT As Long = &H25
Public Const VK_UP As Long = &H26
Public Const VK_RIGHT As Long = &H27
Public Const VK_DOWN As Long = &H28
Public Const VK_F2 As Long = &H71

Private bmi(0 To 265) As Long            ' BITMAPINFO: ten longs of header, 256 of palette
Private picX As Long, picY As Long, picW As Long, picH As Long      ' where the picture sits in the window
Private keysLive As Boolean
Private cursorHidden As Boolean
Private qpcF As Double

Public Function IsWindowsHost() As Boolean
#If Mac Then
    IsWindowsHost = False
#Else
    IsWindowsHost = True
#End If
End Function

' keys
' call once per tick: ignore keys when another program is in front
Public Sub KeysBegin()
#If Mac Then
    keysLive = False
#Else
  #If VBA7 Then
    Dim f As LongPtr
  #Else
    Dim f As Long
  #End If
    keysLive = False
    If gHeadless Then Exit Sub
    f = GetForegroundWindow()
    If f = 0 Then Exit Sub
    If gWnd <> 0 And f = gWnd Then
        keysLive = True
    ElseIf f = Application.hwnd Then
        keysLive = True
    End If
#End If
End Sub

Public Function KeyDown(ByVal vk As Long) As Boolean
#If Mac Then
    KeyDown = False
#Else
    If Not keysLive Then Exit Function
    KeyDown = (GetAsyncKeyState(vk) < 0)
#End If
End Function

' time
' milliseconds; the performance counter where there is one, Timer elsewhere
Public Function NowMs() As Double
    Static lastT As Double, dayOffset As Double
    Dim t As Double
#If Mac Then
#Else
    Dim c As Currency
    If qpcF = 0 Then
        If QueryPerformanceFrequency(c) <> 0 Then qpcF = CDbl(c) Else qpcF = -1
    End If
    If qpcF > 0 Then
        QueryPerformanceCounter c
        NowMs = CDbl(c) / qpcF * 1000#
        Exit Function
    End If
#End If
    t = Timer
    If t < lastT - 1 Then dayOffset = dayOffset + 86400#
    lastT = t
    NowMs = (t + dayOffset) * 1000#
End Function

' wait without freezing Excel
Public Sub WaitMs(ByVal ms As Double)
    Dim t0 As Double
    If gHeadless Then Exit Sub
    t0 = NowMs()
    Do While NowMs() - t0 < ms
        If Not gRunning Then Exit Do
#If Mac Then
#Else
        If ms - (NowMs() - t0) > 2 Then SleepMs 1
#End If
        If ms > 100 Then IdlePresent
        DoEvents
    Loop
End Sub

' the window
' mode S_FULL: the whole monitor Excel is on; S_SHEET: exactly over the cells
Public Function WinOpen(ByVal mode As Long) As Boolean
#If Mac Then
    WinOpen = False
#Else
  #If VBA7 Then
    Dim h As LongPtr, hx As LongPtr
  #Else
    Dim h As Long, hx As Long
  #End If
    Dim r(0 To 3) As Long, mi(0 To 9) As Long, s As Long, w As Long, ht As Long, found As Boolean
    If gHeadless Then Exit Function
    WinClose
    hx = Application.hwnd
    If mode = S_SHEET Then
        h = FindWindowExA(hx, 0, "XLDESK", vbNullString)
        If h <> 0 Then h = FindWindowExA(h, 0, "EXCEL7", vbNullString)
        If h <> 0 Then
            If GetWindowRect(h, r(0)) <> 0 Then found = (r(2) - r(0) >= 320 And r(3) - r(1) >= 240)
        End If
    End If
    If Not found Then
        mi(0) = 40
        h = MonitorFromWindow(hx, 2)
        If h <> 0 Then
            If GetMonitorInfoA(h, mi(0)) <> 0 Then
                r(0) = mi(1): r(1) = mi(2): r(2) = mi(3): r(3) = mi(4)
                found = (r(2) > r(0))
            End If
        End If
        If Not found Then
            r(0) = 0: r(1) = 0: r(2) = GetSystemMetrics(0): r(3) = GetSystemMetrics(1)
        End If
    End If
    w = r(2) - r(0): ht = r(3) - r(1)
    ' WS_POPUP + WS_VISIBLE + SS_NOTIFY + SS_BLACKRECT, owned by Excel so it stays in front of it
    gWnd = CreateWindowExA(0, "STATIC", "NOT AWAKE", &H90000104, r(0), r(1), w, ht, hx, 0, 0, 0)
    If gWnd = 0 Then Exit Function
    ' largest whole-number scale that fits
    s = w \ SCR_W
    If ht \ SCR_H < s Then s = ht \ SCR_H
    If s >= 1 Then
        picW = SCR_W * s: picH = SCR_H * s
    Else
        picW = w: picH = (w * SCR_H) \ SCR_W
    End If
    picX = (w - picW) \ 2: picY = (ht - picH) \ 2
    bmi(0) = 40: bmi(1) = SCR_W: bmi(2) = -SCR_H: bmi(3) = 524289     ' one plane, eight bits
    bmi(8) = 256: bmi(9) = 256
    SetForegroundWindow gWnd
    SetFocusTo gWnd
    If Not cursorHidden Then ShowCursor 0: cursorHidden = True
    timeBeginPeriod 1
    DoEvents
    WinOpen = True
#End If
End Function

Public Function WinAlive() As Boolean
#If Mac Then
#Else
    If gWnd <> 0 Then WinAlive = (IsWindow(gWnd) <> 0)
#End If
End Function

Public Sub WinClose()
#If Mac Then
#Else
    If cursorHidden Then ShowCursor 1: cursorHidden = False
    If gWnd <> 0 Then
        timeEndPeriod 1
        If IsWindow(gWnd) <> 0 Then DestroyWindow gWnd
        gWnd = 0
    End If
#End If
End Sub

' colours as &HRRGGBB
Public Sub WinPalette(ByRef pal() As Long)
    Dim i As Long
    For i = 0 To 255
        bmi(10 + i) = pal(i)
    Next i
End Sub

' one frame: zoom about the middle, offsets as a fraction of the picture
Public Sub WinBlit(ByRef px() As Byte, ByVal zoom As Double, ByVal ox As Double, ByVal oy As Double)
#If Mac Then
#Else
  #If VBA7 Then
    Dim dc As LongPtr
  #Else
    Dim dc As Long
  #End If
    Dim dw As Long, dh As Long, dx As Long, dy As Long
    If gWnd = 0 Then Exit Sub
    dc = GetDC(gWnd)
    If dc = 0 Then Exit Sub
    dw = CLng(picW * zoom): dh = CLng(picH * zoom)
    dx = picX + (picW - dw) \ 2 + CLng(picW * ox)
    dy = picY + (picH - dh) \ 2 + CLng(picH * oy)
    SetStretchBltMode dc, 3
    IntersectClipRect dc, picX, picY, picX + picW, picY + picH
    StretchDIBits dc, dx, dy, dw, dh, 0, 0, SCR_W, SCR_H, px(0), bmi(0), 0, &HCC0020
    ReleaseDC gWnd, dc
#End If
End Sub

' sound and files
' MCI: returns 0 on success
Public Function Mci(ByVal cmd As String) As Long
#If Mac Then
    Mci = -1
#Else
    If gHeadless Then Mci = -1: Exit Function
    Mci = mciSendStringA(cmd, vbNullString, 0, 0)
#End If
End Function

Public Function TempFolder() As String
    Dim p As String
#If Mac Then
    p = Environ("TMPDIR")
#Else
    p = Environ("TEMP")
#End If
    If Len(p) = 0 Then p = ThisWorkbook.Path
    If Right$(p, 1) <> Application.PathSeparator Then p = p & Application.PathSeparator
    TempFolder = p
End Function

' the bytes of a string, two to a character, as they sit in memory
Public Sub StrBytes(ByVal s As String, ByRef dest() As Byte)
    dest = s
End Sub
