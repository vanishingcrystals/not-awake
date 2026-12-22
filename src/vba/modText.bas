Attribute VB_Name = "modText"
' Lines of text from the TEXT sheet, clock text, letter swapping.
Option Explicit

Private BankKey() As String           ' one entry per key
Private BankFirst() As Long           ' first line index for that key
Private BankN() As Long               ' how many lines
Private BankLine() As String
Private BankKeys As Long

' the TEXT sheet is grouped by key; build a small index over it
Public Sub TextInit()
    Dim ws As Worksheet, a As Variant, i As Long, n As Long, k As String
    Set ws = SheetByName("TEXT")
    n = LastRow(ws, 1)
    BankKeys = 0
    If n < 2 Then Exit Sub
    a = ws.Range(ws.Cells(2, 1), ws.Cells(n, 2)).Value2
    ReDim BankLine(1 To n - 1)
    ReDim BankKey(1 To n - 1): ReDim BankFirst(1 To n - 1): ReDim BankN(1 To n - 1)
    For i = 1 To n - 1
        BankLine(i) = CStr(a(i, 2))
        k = CStr(a(i, 1))
        If BankKeys = 0 Then
            BankKeys = 1: BankKey(1) = k: BankFirst(1) = i: BankN(1) = 1
        ElseIf BankKey(BankKeys) = k Then
            BankN(BankKeys) = BankN(BankKeys) + 1
        Else
            BankKeys = BankKeys + 1: BankKey(BankKeys) = k: BankFirst(BankKeys) = i: BankN(BankKeys) = 1
        End If
    Next i
End Sub

Private Function BankIndex(ByVal key As String) As Long
    Dim i As Long
    For i = 1 To BankKeys
        If BankKey(i) = key Then BankIndex = i: Exit Function
    Next i
End Function

Public Function Pick(ByVal key As String, Optional ByVal fallback As String = "") As String
    Dim b As Long
    b = BankIndex(key)
    If b = 0 Then
        Pick = fallback
    Else
        Pick = BankLine(BankFirst(b) + RndInt(0, BankN(b) - 1))
    End If
End Function

Public Function BankHas(ByVal key As String) As Boolean
    BankHas = (BankIndex(key) > 0)
End Function

' amount 0..1: share of letters changed
Public Function Corrupt(ByVal s As String, ByVal amount As Double) As String
    Dim i As Long, ch As String, outS As String, p As Long
    Const SRC_CH As String = "aeilmnorstuAEILOS"
    Const DST_CH As String = "oclIrhnnsfvAFJ1QS"
    If amount <= 0 Then Corrupt = s: Exit Function
    i = 1
    Do While i <= Len(s)
        ch = Mid$(s, i, 1)
        If Rnd < amount Then
            p = InStr(1, SRC_CH, ch, vbBinaryCompare)
            If p > 0 Then
                ch = Mid$(DST_CH, p, 1)
            ElseIf ch <> " " And i < Len(s) And Rnd < 0.5 Then
                ' two letters change places
                ch = Mid$(s, i + 1, 1) & ch
                i = i + 1
            End If
        End If
        outS = outS & ch
        i = i + 1
    Loop
    Corrupt = outS
End Function

Public Function ClockText(ByVal minutes As Long) As String
    Dim h As Long, m As Long
    h = (21 + minutes \ 60) Mod 24
    m = minutes Mod 60
    ClockText = Format$(h, "00") & ":" & Format$(m, "00")
End Function

' a different time for the second look
Public Function ClockTextUnstable(ByVal minutes As Long) As String
    Select Case RndInt(0, 5)
        Case 0: ClockTextUnstable = Format$(RndInt(24, 99), "00") & ":" & Format$(RndInt(60, 99), "00")
        Case 1: ClockTextUnstable = "88:88"
        Case 2: ClockTextUnstable = Mid$(ClockText(minutes), 4, 2) & ":" & Mid$(ClockText(minutes), 1, 2)
        Case 3: ClockTextUnstable = ClockText(minutes + RndInt(90, 400))
        Case 4: ClockTextUnstable = "#N/A"
        Case Else: ClockTextUnstable = Left$(ClockText(minutes), 3) & "7?"
    End Select
    If Len(ClockTextUnstable) > 5 Then ClockTextUnstable = Left$(ClockTextUnstable, 5)
End Function

Public Function Whisper() As String
    Whisper = Pick("whisper")
End Function
