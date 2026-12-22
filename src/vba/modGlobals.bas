Attribute VB_Name = "modGlobals"
' NOT AWAKE
' Constants and shared state.
'
' Colour numbers: 0-31 unused, 32-47 text and menus, 48-103 seven ramps of eight
' shades (sprites), 104-207 the current place's own colours.
Option Explicit

' screen
Public Const SCR_W As Long = 320
Public Const SCR_H As Long = 240
Public Const PIX_N As Long = 76800       ' SCR_W * SCR_H
Public Const CELL_W As Long = 192        ' the screen when it's drawn in cells
Public Const CELL_H As Long = 144
Public Const FB_TOP As Long = 2          ' first screen row on the SCREEN sheet
Public Const FB_LEFT As Long = 2         ' first screen column (B)
Public Const TRANSP As Long = 255        ' transparent pixel in sprites
Public Const NCOLORS As Long = 56
Public Const RAMP0 As Long = 48          ' colour number of the first ramp's darkest shade
Public Const S_FULL As Long = 0          ' screen modes: the whole monitor,
Public Const S_SHEET As Long = 1         ' a window laid over the sheet,
Public Const S_CELLS As Long = 2         ' or the cells of the sheet themselves
Public gScreenMode As Long
Public gUW As Long, gUH As Long          ' size of the lettering layer in this mode

' the lettering layer: nothing, darken what's underneath, or a colour
Public Const UI_NONE As Long = 0
Public Const UI_DIM As Long = 1
Public Const U_BLACK As Long = 32
Public Const U_LOW As Long = 33          ' the small print
Public Const U_GREY As Long = 34         ' borders, lines not selected
Public Const U_WHITE As Long = 35
Public Const U_SEL As Long = 36          ' the selected line
Public Const U_RULE As Long = 37         ' Dad's paper: the lines on it,
Public Const U_MARGIN As Long = 38       ' the margin,
Public Const U_RED As Long = 39          ' the date in red biro,
Public Const U_INK As Long = 40          ' and the rest in blue
Public Const U_PALE As Long = 41
Public Const U_NIGHT As Long = 42

' palette ramps
Public Const R_ASH As Long = 0
Public Const R_SODIUM As Long = 1
Public Const R_FLUOR As Long = 2
Public Const R_ROSE As Long = 3
Public Const R_INDIGO As Long = 4
Public Const R_TEAL As Long = 5
Public Const R_RUST As Long = 6

' game modes
Public Const M_BOOT As Long = 0
Public Const M_TITLE As Long = 1
Public Const M_WALK As Long = 2          ' pre-rendered places
Public Const M_RAY As Long = 3           ' the raycast places
Public Const M_PARA As Long = 4          ' sleep paralysis
Public Const M_FALSE As Long = 5         ' false awakening
Public Const M_CARD As Long = 6          ' the morning card
Public Const M_END As Long = 7           ' the ending
Public Const M_PAUSE As Long = 8         ' pause menu
Public Const M_CAR As Long = 9           ' sitting in the car
Public Const M_DOC As Long = 10          ' reading one of Dad's pages
Public Const M_MEMO As Long = 11         ' the list of pages, from the pause menu
Public Const M_OPTIONS As Long = 12

' actions
Public Const A_NONE As Long = 0
Public Const A_FWD As Long = 1
Public Const A_BACK As Long = 2
Public Const A_LEFT As Long = 3
Public Const A_RIGHT As Long = 4
Public Const A_CHECK As Long = 5         ' R: look at your watch
Public Const A_USE As Long = 6           ' SPACE / ENTER
Public Const A_ESC As Long = 7
Public Const A_RENDERER As Long = 20

' world data (parallel arrays, as in DVZ)
Public NodeId() As String
Public NodeZone() As String
Public NodeExit() As String              ' (node, 0..3)  N E S W
Public NodeTxt() As String               ' (node, 0..3)
Public NodeUD() As Long                  ' upper(+) / downer(-)
Public NodeSD() As Long                  ' dynamic(+) / static(-)
Public NodeCount As Long
Public ZoneId() As String
Public ZoneName() As String
Public ZoneLink() As Double
Public ZoneAmb() As String
Public ZoneMusic() As String
Public ZoneCount As Long
Public PageView() As String              ' (1..9) where each page lies
Public PageText() As String
Public Const NPAGES As Long = 9

' the night
Public gMode As Long
Public gPrevMode As Long
Public gNode As Long
Public gFacing As Long                   ' 0 N, 1 E, 2 S, 3 W
Public gNight As Long
Public gDreamMinutes As Long             ' minutes since 21:00 on the dream clock
Public gLucidity As Long                 ' 0..100
Public gLucidPeak As Long
Public gStability As Double              ' 1 = stable; lower adds vignette and swapped letters
Public gMoodUD As Double
Public gMoodSD As Double
Public gSteps As Long
Public gVisited As String                ' places visited tonight, in order
Public gEvents As String                 ' things that happened tonight
Public gOther As Boolean                 ' after half past four: everything goes rust-coloured

' what carries over
Public gPages As Long                    ' bit n-1 set = page n found
Public gStairDone As Boolean             ' reached the ground floor at least once
Public gStairBest As Long
Public gEnded As Boolean
Public gLastQuadrant As String
Public gDriverContacts As Long
Public gMusicOn As Boolean
Public gEverPlayed As Boolean

' the stairwell
Public gFloor As Long                    ' 7 .. 0 (G)
Public gStairAnom As String              ' "" or what is different on this landing

' the driver
Public gDrvStage As Long                 ' 0 none, 1 far, 2 mid, 3 near
Public gDrvFacing As Long

' the shed
Public gQuake As Boolean                 ' a lightquake is going on

' false awakening
Public gFalseIsDream As Boolean
Public gFalseAnom As String

' runtime
Public gRunning As Boolean
Public gHeadless As Boolean              ' self-test under LibreOffice / no UI
Public gHeadlessWrites As Boolean        ' self-test: let Present write to the sheet
Public gStepMode As Boolean              ' OnKey input instead of the realtime loop
Public gTrace As String                  ' last step reached, for error messages
Public gTyped As String                  ' the last letters typed (the raycast places listen)

Public Function DirChar(ByVal d As Long) As String
    DirChar = Mid$("NESW", (d And 3) + 1, 1)
End Function

Public Function Clamp(ByVal v As Double, ByVal lo As Double, ByVal hi As Double) As Double
    If v < lo Then v = lo
    If v > hi Then v = hi
    Clamp = v
End Function

Public Function ColorIdx(ByVal ramp As Long, ByVal shade As Long) As Long
    If shade < 0 Then shade = 0
    If shade > 7 Then shade = 7
    ColorIdx = RAMP0 + ramp * 8 + shade
End Function

Public Function RndInt(ByVal lo As Long, ByVal hi As Long) As Long
    RndInt = lo + Int(Rnd * (hi - lo + 1))
End Function

' last non-empty row in a column (UsedRange-based: works in Excel and LibreOffice alike)
Public Function LastRow(ByVal ws As Worksheet, ByVal col As Long) As Long
    Dim r As Long
    r = ws.UsedRange.Row + ws.UsedRange.Rows.Count - 1
    Do While r > 1
        If Len(CStr(ws.Cells(r, col).Value)) > 0 Then Exit Do
        r = r - 1
    Loop
    LastRow = r
End Function

Public Function SheetByName(ByVal nm As String) As Worksheet
    Dim ws As Worksheet
    For Each ws In ThisWorkbook.Worksheets
        If ws.Name = nm Then Set SheetByName = ws: Exit Function
    Next ws
End Function

Public Function HasPage(ByVal n As Long) As Boolean
    If n < 1 Or n > NPAGES Then Exit Function
    HasPage = ((gPages And (2 ^ (n - 1))) <> 0)
End Function

Public Function PageCount() As Long
    Dim n As Long
    For n = 1 To NPAGES
        If HasPage(n) Then PageCount = PageCount + 1
    Next n
End Function
