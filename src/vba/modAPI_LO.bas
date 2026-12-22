Attribute VB_Name = "modAPI"
' Stand-in for modAPI used by the LibreOffice test build, which can't parse
' the Declares. Same public names, does nothing.
Option Explicit

Public Const VK_RETURN As Long = &HD
Public Const VK_ESCAPE As Long = &H1B
Public Const VK_SPACE As Long = &H20
Public Const VK_LEFT As Long = &H25
Public Const VK_UP As Long = &H26
Public Const VK_RIGHT As Long = &H27
Public Const VK_DOWN As Long = &H28
Public Const VK_F2 As Long = &H71

Public Function IsWindowsHost() As Boolean
    IsWindowsHost = False
End Function
Public Sub KeysBegin()
End Sub
Public Function KeyDown(ByVal vk As Long) As Boolean
    KeyDown = False
End Function
Public Function NowMs() As Double
    NowMs = Timer * 1000#
End Function
Public Sub WaitMs(ByVal ms As Double)
End Sub
Public Function WinOpen(ByVal mode As Long) As Boolean
    WinOpen = False
End Function
Public Function WinAlive() As Boolean
    WinAlive = False
End Function
Public Sub WinClose()
End Sub
Public Sub WinPalette(ByRef pal() As Long)
End Sub
Public Sub WinBlit(ByRef px() As Byte, ByVal zoom As Double, ByVal ox As Double, ByVal oy As Double)
End Sub
Public Function Mci(ByVal cmd As String) As Long
    Mci = -1
End Function
Public Function TempFolder() As String
    TempFolder = "/tmp/"
End Function
Public Sub StrBytes(ByVal s As String, ByRef dest() As Byte)
    Dim i As Long, c As Long
    ReDim dest(0 To 2 * Len(s) - 1)
    For i = 1 To Len(s)
        c = AscW(Mid$(s, i, 1))
        If c < 0 Then c = c + 65536
        dest(2 * i - 2) = c And 255
        dest(2 * i - 1) = c \ 256
    Next i
End Sub
