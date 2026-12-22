' Run.vb: runs the converted game under Wine from a key script.
Imports System
Imports System.IO
Imports System.Threading
Imports System.Runtime.InteropServices
Module RunIt
    Private Declare Sub keybd_event Lib "user32" (ByVal vk As Byte, ByVal sc As Byte, ByVal fl As Integer, ByVal x As IntPtr)
    Public Log As StreamWriter
    Sub L(s As String)
        SyncLock Log
            Log.WriteLine(DateTime.Now.ToString("HH:mm:ss.fff ") & s) : Log.Flush()
        End SyncLock
    End Sub
    Function Vk(k As String) As Byte
        Select Case k
            Case "UP" : Return 38
            Case "DOWN" : Return 40
            Case "LEFT" : Return 37
            Case "RIGHT" : Return 39
            Case "SPACE" : Return 32
            Case "ESC" : Return 27
            Case "F2" : Return 113
        End Select
        Return CByte(AscW(k(0)))
    End Function
    Sub Keys(o As Object)
        ' script lines: wait MS | KEY | hold KEY MS | shot NAME | set WHAT VALUE
        Dim n = 0
        For Each ln In File.ReadAllLines(CStr(o))
            Dim p = ln.Trim().Split(" "c)
            If p(0) = "" Then Continue For
            Select Case p(0)
                Case "wait" : Thread.Sleep(CInt(p(1)))
                Case "hold"
                    keybd_event(Vk(p(1)), 0, 0, IntPtr.Zero) : Thread.Sleep(CInt(p(2))) : keybd_event(Vk(p(1)), 0, 2, IntPtr.Zero) : Thread.Sleep(80)
                Case "shot"
                    File.WriteAllText("shot.req", p(1))
                    While File.Exists("shot.req") : Thread.Sleep(30) : End While
                Case "state"
                    L("mode " & gMode & " node " & If(gMode = 3, RayStateText(), NodeId(gNode) & " " & gFacing) & " night " & gNight & " lucid " & gLucidity & " fear " & " typed " & gTyped & " screen " & gScreenMode & " trace " & gTrace)
                Case "zone" : Pending = ln.Substring(5)
                    While Pending <> "" : Thread.Sleep(20) : End While
                Case Else
                    keybd_event(Vk(p(0)), 0, 0, IntPtr.Zero) : Thread.Sleep(90) : keybd_event(Vk(p(0)), 0, 2, IntPtr.Zero) : Thread.Sleep(60)
            End Select
        Next
        L("script done")
        gRunning = False
    End Sub
    Public Pending As String = ""
    ' runs on the game's own thread, from DoEvents
    Public Sub Poke()
        If Pending = "" Then Return
        Dim q = Pending.Split(" "c)
        Dim z = q(0)
        If z = "para" Then
            Pending = "" : gLucidity = CInt(q(1)) : EnterParalysis(False)
        ElseIf z = "at" Then
            gMode = 2 : gNode = NodeIndex(q(1)) : gFacing = CInt(q(2)) : ClearMessage() : ShowView() : Pending = ""
        ElseIf z = "end" Then
            Pending = "" : EndNight("woke")
        ElseIf z = "ending" Then
            Pending = "" : gPages = 511 : gStairDone = True : TrueEnding()
        ElseIf z = "time" Then
            gDreamMinutes = CInt(q(1)) : Pending = ""
        ElseIf z = "lucid" Then
            gLucidity = CInt(q(1)) : Pending = ""
        ElseIf z = "ray" Then
            RayTeleport(Val(q(1)), Val(q(2)), Val(q(3))) : RayRender() : Pending = ""
        ElseIf z = "goto" Then
            RayGotoSprite(q(1)) : RayTeleportBack(Val(q(2))) : RayRender() : Pending = ""
        Else
            Pending = "" : EnterZone(z)
        End If
    End Sub
    Sub Bench()
        gHeadless = False : gRunning = True : gScreenMode = 0
        FrameInit() : ScreenOpen(0) : WorldInit() : TextInit()
        L("bench: window " & WinAlive())
        Dim t = Diagnostics.Stopwatch.StartNew()
        BlitView("PO2_W") : Present() : L("first view " & t.ElapsedMilliseconds & " ms")
        t.Restart() : For i = 1 To 50 : BlitView("PO2_W") : Present() : Next : L("50 views " & t.ElapsedMilliseconds & " ms")
    End Sub
    <STAThread> Sub Main(a() As String)
        Log = New StreamWriter("run.log")
        Try
            Shim.LoadBook(a(0))
            L("book loaded")
            If a(1) = "test" Then
                L(NA_SelfTest()) : Return
            End If
            Dim th As New Thread(AddressOf Keys) With {.IsBackground = True}
            th.Start(a(1))
            NA_Play()
            L("NA_Play returned; running=" & gRunning & " trace=" & gTrace)
        Catch e As Exception
            L("EXCEPTION " & e.ToString())
        End Try
    End Sub
End Module
