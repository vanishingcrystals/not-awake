' Converts the fonts to font.csv: face,code,width,r0..r8 (bitmask per row, MSB left).
' NA is the text font (font/na_font.txt), S35 the 3x5 digits and capitals (glyphs35.bi).
' fontgen <na_font.txt> <font.csv>
#include once "glyphs35.bi"

Dim As String srcpath = Command(1), outpath = Command(2)
If outpath = "" Then outpath = "font.csv"
InitGlyphs()

Dim As Integer fo = FreeFile
Open outpath For Output As #fo
Print #fo, "face,code,width,r0,r1,r2,r3,r4,r5,r6,r7,r8"

' NA: parse the drawing
Dim As Integer fi = FreeFile, nGlyph = 0, rowsRead = 0, code = -1, w = 0
Dim As Integer masks(0 To 8)
Dim As String ln
If Open(srcpath For Input As #fi) <> 0 Then
    Print "fontgen: cannot open "; srcpath
    End 1
End If

Sub EmitNA(ByVal f As Integer, ByVal code As Integer, ByVal w As Integer, masks() As Integer)
    Dim As String s = "NA," & code & "," & w
    For r As Integer = 0 To 8 : s &= "," & masks(r) : Next
    Print #f, s
End Sub

While Not Eof(fi)
    Line Input #fi, ln
    If Left(ln, 1) = ";" Then Continue While
    If code < 0 Then
        If Left(ln, 1) = "=" And Len(ln) >= 2 Then code = Asc(Mid(ln, 2, 1)) : rowsRead = 0 : w = 0
        Continue While
    End If
    If code >= 0 And rowsRead < 9 Then
        ln = RTrim(ln, Any Chr(13, 10))
        If rowsRead = 0 Then w = Len(ln)
        If Len(ln) <> w Then
            Print "fontgen: glyph "; Chr(code); " row "; rowsRead; " is "; Len(ln); " wide, expected "; w
            End 1
        End If
        Dim As Integer m = 0
        For x As Integer = 1 To w
            Dim As String ch = Mid(ln, x, 1)
            If ch = "#" Then
                m Or= (1 Shl (w - x))
            ElseIf ch <> "." Then
                Print "fontgen: glyph "; Chr(code); " has a stray '"; ch; "'"
                End 1
            End If
        Next
        masks(rowsRead) = m
        rowsRead += 1
        If rowsRead = 9 Then
            EmitNA fo, code, w, masks()
            nGlyph += 1
            code = -1 : rowsRead = 0
        End If
    End If
Wend
Close #fi

' S35: the 3x5 set
For g As Integer = 0 To Len(glyphChars) - 1
    Dim As String rowsOut = ""
    If Mid(glyphChars, g + 1, 1) = "#" Then          ' the hash is five columns wide (see texgen.bas)
        Print #fo, "S35,35,5,10,31,10,31,10,0,0,0,0"
        Continue For
    End If
    For row As Integer = 0 To 4
        Dim As Integer mask = 0
        For col As Integer = 0 To 2
            If Mid(glyphs(g), row * 3 + col + 1, 1) = "1" Then mask Or= (1 Shl (2 - col))
        Next
        rowsOut &= "," & mask
    Next
    Print #fo, "S35," & Asc(Mid(glyphChars, g + 1, 1)) & ",3" & rowsOut & ",0,0,0,0"
Next
Close #fo
Print "fontgen: "; nGlyph; " NA glyphs"
