' Shim.vb: the parts of Excel's object model the game uses.
Imports System
Imports System.Collections.Generic
Imports System.IO
Imports System.Runtime.InteropServices
Public Module Shim
    Public Books As New Dictionary(Of String, Worksheet)
    Public Application As New AppObj
    Public ActiveWindow As New WinObj
    Public ThisWorkbook As New BookObj
    Public WritesCount As Integer
    Private poking As Boolean
    Public Function MsgBox(s As Object, Optional b As Integer = 0, Optional t As Object = Nothing) As Integer
        RunIt.L("MSGBOX " & CStr(s)) : Return 7
    End Function
    Public Const vbKeyW As Integer = 87, vbKeyS As Integer = 83, vbKeyA As Integer = 65, vbKeyD As Integer = 68
    Public Function VbTimer() As Double
        Return DateTime.Now.TimeOfDay.TotalSeconds
    End Function
    Public Function VbArray(ParamArray a() As Object) As Object
        Return a
    End Function
    <StructLayout(LayoutKind.Sequential)> Structure MSG
        Public hwnd As IntPtr
        Public message As UInteger
        Public wp As IntPtr
        Public lp As IntPtr
        Public t As UInteger
        Public x As Integer
        Public y As Integer
    End Structure
    Private Declare Auto Function PeekMessage Lib "user32" (ByRef m As MSG, ByVal h As IntPtr, ByVal a As UInteger, ByVal b As UInteger, ByVal r As UInteger) As Boolean
    Private Declare Auto Function TranslateMessage Lib "user32" (ByRef m As MSG) As Boolean
    Private Declare Auto Function DispatchMessage Lib "user32" (ByRef m As MSG) As IntPtr
    Public HaveWin As Boolean = RuntimeInformation.IsOSPlatform(OSPlatform.Windows)
    Public Sub DoEv()
        If Not HaveWin Then Return
        Dim m As New MSG
        While PeekMessage(m, IntPtr.Zero, 0, 0, 1)
            TranslateMessage(m)
            DispatchMessage(m)
        End While
        If RunIt.Pending <> "" And Not poking Then
            poking = True : RunIt.Poke() : poking = False
        End If
    End Sub
    Public Sub LoadBook(path As String)
        ' name TAB row TAB col TAB n|s TAB value   (one cell a line; \n \t \\ escaped)
        For Each ln In File.ReadLines(path)
            Dim p = ln.Split(ControlChars.Tab)
            If Not Books.ContainsKey(p(0)) Then Books(p(0)) = New Worksheet(p(0))
            If p.Length < 5 Then Continue For
            Dim v As Object
            If p(3) = "n" Then v = Double.Parse(p(4), Globalization.CultureInfo.InvariantCulture) Else v = p(4).Replace("\n", vbLf).Replace("\t", vbTab).Replace("\\", "\")
            Books(p(0)).Put(CInt(p(1)), CInt(p(2)), v)
        Next
    End Sub
End Module
Public Module FBin
    Private fs(20) As FileStream
    Public Function FreeF() As Short
        For i = 1 To 20
            If fs(i) Is Nothing Then Return i
        Next
        Return 1
    End Function
    Public Sub Open(p As String, f As Integer)
        fs(f) = New FileStream(p, FileMode.Create)
    End Sub
    Public Sub Put(f As Integer, b() As Byte)
        fs(f).Write(b, 0, b.Length)
    End Sub
    Public Sub CloseF(f As Integer)
        fs(f).Close() : fs(f) = Nothing
    End Sub
End Module
Public Class Worksheet
    Public Name As String
    Public Visible As Integer
    Private d As New Dictionary(Of Long, Object)
    Public maxR As Integer = 1, maxC As Integer = 1
    Public Sub New(n As String)
        Name = n
    End Sub
    Public Function Cell(r As Integer, c As Integer) As Object
        Dim v As Object = Nothing
        d.TryGetValue(CLng(r) * 100000 + c, v)
        Return v
    End Function
    Public Sub Put(r As Integer, c As Integer, v As Object)
        d(CLng(r) * 100000 + c) = v
        If r > maxR Then maxR = r
        If c > maxC Then maxC = c
    End Sub
    Public ReadOnly Property Cells(r As Integer, c As Integer) As Range
        Get
            Return New Range(Me, r, c, r, c)
        End Get
    End Property
    Public ReadOnly Property Range(a As Object, Optional b As Object = Nothing) As Range
        Get
            If TypeOf a Is Range Then
                Dim x = DirectCast(a, Range), y = DirectCast(b, Range)
                Return New Range(Me, x.r0, x.c0, y.r1, y.c1)
            End If
            Dim p = CStr(a).Split(":"c)
            Dim q = Parse(p(0)), z = Parse(p(p.Length - 1))
            Return New Range(Me, q.Item1, q.Item2, z.Item1, z.Item2)
        End Get
    End Property
    Private Function Parse(s As String) As Tuple(Of Integer, Integer)
        Dim c = 0, i = 0
        While i < s.Length AndAlso Char.IsLetter(s(i))
            c = c * 26 + Asc(Char.ToUpper(s(i))) - 64 : i += 1
        End While
        Return Tuple.Create(CInt(s.Substring(i)), c)
    End Function
    Public ReadOnly Property Rows(r As Integer) As Range
        Get
            Return New Range(Me, r, 1, r, maxC)
        End Get
    End Property
    Public ReadOnly Property Columns(c As Integer) As Range
        Get
            Return New Range(Me, 1, c, maxR, c)
        End Get
    End Property
    Public ReadOnly Property UsedRange As Range
        Get
            Return New Range(Me, 1, 1, maxR, maxC)
        End Get
    End Property
    Public Sub Activate()
    End Sub
End Class
Public Class Range
    Public r0, c0, r1, c1 As Integer
    Private ws As Worksheet
    Public Sub New(w As Worksheet, a As Integer, b As Integer, c As Integer, d As Integer)
        ws = w : r0 = a : c0 = b : r1 = c : c1 = d
    End Sub
    Public Property Value As Object
        Get
            Return Value2
        End Get
        Set(v As Object)
            Value2 = v
        End Set
    End Property
    Public Property Value2 As Object
        Get
            If r0 = r1 And c0 = c1 Then Return ws.Cell(r0, c0)
            Dim a(r1 - r0 + 1, c1 - c0 + 1) As Object
            For r = r0 To r1 : For c = c0 To c1 : a(r - r0 + 1, c - c0 + 1) = ws.Cell(r, c) : Next : Next
            Return a
        End Get
        Set(v As Object)
            Shim.WritesCount += 1
            If TypeOf v Is Array Then
                Dim a = DirectCast(v, Array)
                Dim o = If(a.GetLength(0) > r1 - r0 + 1, 1, 0)
                For r = r0 To r1 : For c = c0 To c1 : ws.Put(r, c, a.GetValue(r - r0 + o, c - c0 + o)) : Next : Next
            Else
                For r = r0 To r1 : For c = c0 To c1 : ws.Put(r, c, v) : Next : Next
            End If
        End Set
    End Property
    Public ReadOnly Property Row As Integer
        Get
            Return r0
        End Get
    End Property
    Public ReadOnly Property Rows As CountObj
        Get
            Return New CountObj With {.Count = r1 - r0 + 1}
        End Get
    End Property
    Public Property RowHeight As Double = 4.5
    Public Property ColumnWidth As Double = 0.5
    Public Property Width As Double = 4.5
    Public Property Interior As New FmtObj
    Public ReadOnly Property FormatConditions As New FcObj
    Public Sub ClearContents()
        For r = r0 To Math.Min(r1, ws.maxR) : For c = c0 To Math.Min(c1, ws.maxC) : ws.Put(r, c, Nothing) : Next : Next
    End Sub
    Public Sub [Select]()
    End Sub
End Class
Public Class CountObj
    Public Count As Integer
End Class
Public Class FmtObj
    Public Color As Object
End Class
Public Class FcRule
    Public Interior As New FmtObj
    Public Font As New FmtObj
    Public StopIfTrue As Boolean
End Class
Public Class FcObj
    Public Count As Integer = 56
    Public Sub Delete()
        Count = 0
    End Sub
    Public Function Add(a As Integer, b As Integer, c As Object) As Object
        Count += 1
        Return New FcRule
    End Function
End Class
Public Class AppObj
    Public StatusBar As Object
    Public Calculation, DisplayStatusBar, DisplayFormulaBar, EnableEvents, DisplayFullScreen, Interactive, EnableCancelKey, ScreenUpdating As Object
    Public PathSeparator As String = "\"
    Public Version As String = "16.0"
    Public OperatingSystem As String = "Windows (64-bit) NT 10.00"
    Public Hwnd As Integer = 0
    Public Sub OnKey(k As Object, Optional p As Object = Nothing)
    End Sub
End Class
Public Class WinObj
    Public Caption, DisplayHeadings, DisplayGridlines, DisplayWorkbookTabs, DisplayHorizontalScrollBar, DisplayVerticalScrollBar, Zoom, ScrollRow, ScrollColumn, WindowState As Object
End Class
Public Class BookObj
    Public EnableAutoRecover As Boolean
    Public Path As String = "."
    Public Name As String = "NOT_AWAKE.xlsm"
    Public Sub Save()
    End Sub
    Public ReadOnly Property Worksheets As IEnumerable(Of Worksheet)
        Get
            Return Shim.Books.Values
        End Get
    End Property
End Class
