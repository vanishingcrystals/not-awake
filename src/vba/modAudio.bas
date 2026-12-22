Attribute VB_Name = "modAudio"
' Sound. The WAV files are base64 text in the AUDIO sheet. The first run writes
' them to %TEMP%\NA_NotAwake_audio and MCI plays them from there (safe to delete).
' They're opened as mpegvideo because waveaudio can't do "play ... repeat".
Option Explicit

Private gAudioOK As Boolean
Private gAudioDir As String
Private gCurAmb As String
Private gCurMus As String
Private gStaticLvl As Long
Private gNames As String                 ' the sounds MCI has open, |like|this|
Private B0(0 To 255) As Long, B1(0 To 255) As Long, B2(0 To 255) As Long, B3(0 To 255) As Long

Public Function AudioAvailable() As Boolean
    AudioAvailable = gAudioOK
End Function

' unpack whatever isn't on disk yet, and open the short sounds so they're ready.
' The long ones, the places and the music, are opened when they're wanted.
Public Sub AudioInit()
    Dim ws As Worksheet, nRows As Long, r As Long, nm As String, path As String, nbytes As Long
    gAudioOK = False
    gNames = "|": gCurAmb = "": gCurMus = "": gStaticLvl = 0
    If gHeadless Or Not IsWindowsHost() Then Exit Sub
    On Error GoTo Failed
    gAudioDir = TempFolder() & "NA_NotAwake_audio" & Application.PathSeparator
    If Len(Dir(gAudioDir, vbDirectory)) = 0 Then MkDir gAudioDir
    Set ws = SheetByName("AUDIO")
    nRows = LastRow(ws, 1)
    InitB64
    gAudioOK = True
    For r = 2 To nRows
        nm = CStr(ws.Cells(r, 1).Value)
        nbytes = CLng(ws.Cells(r, 2).Value)
        path = gAudioDir & nm & ".wav"
        If Not FileHasSize(path, nbytes) Then
            Notice "unpacking the sound, " & (r - 1) & " of " & (nRows - 1)
            WriteSound ws, r, path, nbytes
        End If
        If Left$(nm, 4) = "sfx_" Then OpenSound nm
        If Not gRunning Then Exit For
    Next r
    Exit Sub
Failed:
    gAudioOK = False
End Sub

Private Function OpenSound(ByVal nm As String) As Boolean
    If InStr(1, gNames, "|" & nm & "|") > 0 Then OpenSound = True: Exit Function
    If Mci("open """ & gAudioDir & nm & ".wav"" type mpegvideo alias " & nm) <> 0 Then
        Mci "close " & nm
        If Mci("open """ & gAudioDir & nm & ".wav"" type waveaudio alias " & nm) <> 0 Then Exit Function
    End If
    gNames = gNames & nm & "|"
    OpenSound = True
End Function

Private Function FileHasSize(ByVal path As String, ByVal n As Long) As Boolean
    On Error GoTo No
    If Len(Dir(path)) = 0 Then Exit Function
    FileHasSize = (FileLen(path) = n)
    Exit Function
No:
    FileHasSize = False
End Function

Private Sub InitB64()
    Dim i As Long, k As Long, s As String
    s = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    For i = 1 To 64
        k = Asc(Mid$(s, i, 1))
        B0(k) = (i - 1) * 262144: B1(k) = (i - 1) * 4096: B2(k) = (i - 1) * 64: B3(k) = i - 1
    Next i
End Sub

' base64 in columns D, E, F ... -> one binary file. Every cell holds whole
' groups of four, so each four characters are three bytes, straight off.
Private Sub WriteSound(ByVal ws As Worksheet, ByVal r As Long, ByVal path As String, ByVal nbytes As Long)
    Dim wav() As Byte, raw() As Byte, col As Long, s As String, k As Long, v As Long, pos As Long, f As Integer
    ReDim wav(0 To nbytes + 2)
    col = 4
    Do
        s = CStr(ws.Cells(r, col).Value)
        If Len(s) = 0 Then Exit Do
        StrBytes s, raw
        For k = 0 To 2 * Len(s) - 8 Step 8
            v = B0(raw(k)) Or B1(raw(k + 2)) Or B2(raw(k + 4)) Or B3(raw(k + 6))
            wav(pos) = v \ 65536
            wav(pos + 1) = (v \ 256) And 255
            wav(pos + 2) = v And 255
            pos = pos + 3
        Next k
        col = col + 1
    Loop
    ReDim Preserve wav(0 To nbytes - 1)
    f = FreeFile
    If Len(Dir(path)) > 0 Then Kill path
    Open path For Binary Access Write As #f
    Put #f, 1, wav
    Close #f
End Sub

Public Sub PlayAmb(ByVal nm As String)
    If Not gAudioOK Then Exit Sub
    If nm = gCurAmb Then Exit Sub
    If Len(gCurAmb) > 0 Then Mci "stop " & gCurAmb
    gCurAmb = nm
    If Len(nm) = 0 Then Exit Sub
    If OpenSound(nm) Then
        Mci "setaudio " & nm & " volume to 520"
        If Mci("play " & nm & " from 0 repeat") <> 0 Then Mci "play " & nm & " from 0"
    End If
End Sub

Public Sub StopAmb()
    If Not gAudioOK Then Exit Sub
    If Len(gCurAmb) > 0 Then Mci "stop " & gCurAmb
    gCurAmb = ""
End Sub

' the music sits over the ambience on its own channel; "" stops it
Public Sub PlayMusic(ByVal nm As String, Optional ByVal looped As Boolean = True)
    If Not gAudioOK Then Exit Sub
    If Not gMusicOn Then nm = ""
    If nm = gCurMus Then Exit Sub
    If Len(gCurMus) > 0 Then Mci "stop " & gCurMus
    gCurMus = nm
    If Len(nm) = 0 Then Exit Sub
    If OpenSound(nm) Then
        Mci "setaudio " & nm & " volume to 640"
        If looped Then
            If Mci("play " & nm & " from 0 repeat") <> 0 Then Mci "play " & nm & " from 0"
        Else
            Mci "play " & nm & " from 0"
        End If
    End If
End Sub

Public Sub StopMusic()
    PlayMusic ""
End Sub

' the radio: 0 off, 1..3 nearer and nearer
Public Sub StaticLevel(ByVal lvl As Long)
    If Not gAudioOK Then Exit Sub
    If lvl = gStaticLvl Then Exit Sub
    If lvl <= 0 Then
        Mci "stop sfx_static"
    Else
        Mci "setaudio sfx_static volume to " & CStr(Choose(lvl, 220, 480, 900))
        If gStaticLvl <= 0 Then
            If Mci("play sfx_static from 0 repeat") <> 0 Then Mci "play sfx_static from 0"
        End If
    End If
    gStaticLvl = lvl
End Sub

Public Sub PlaySfx(ByVal nm As String)
    If Not gAudioOK Then Exit Sub
    Mci "play " & nm & " from 0"
End Sub

Public Sub AudioShutdown()
    Dim v As Variant
    If Not gAudioOK Then Exit Sub
    On Error Resume Next
    For Each v In Split(gNames, "|")
        If Len(CStr(v)) > 0 Then
            Mci "stop " & CStr(v)
            Mci "close " & CStr(v)
        End If
    Next v
    ' the unpacked files stay in %TEMP% so the next start doesn't have to unpack them again
    gAudioOK = False
    gNames = "|": gCurAmb = "": gCurMus = "": gStaticLvl = 0
End Sub
