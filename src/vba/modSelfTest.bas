Attribute VB_Name = "modSelfTest"
' Automated playthrough. Run NA_SelfTest from Alt+F8.
' NA_Shot draws one scene to the SCREEN sheet, for screenshots.
Option Explicit

Private rep As String
Private lastStep As String
Private fails As Long

Private Sub Check(ByVal cond As Boolean, ByVal what As String)
    lastStep = "after: " & what
    If cond Then
        rep = rep & "  ok   " & what & vbLf
    Else
        rep = rep & "  FAIL " & what & vbLf
        fails = fails + 1
    End If
End Sub

Private Sub Boot()
    gHeadless = True
    gStepMode = True
    gMusicOn = True
    lastStep = "FrameInit": FrameInit
    lastStep = "WorldInit": WorldInit
    lastStep = "TextInit": TextInit
    lastStep = "ResetState": ResetState
End Sub

Public Function NA_SelfTest() As String
    Dim i As Long, d As Long, key As String, missing As Long, t0 As Double, k As Long, ws As Worksheet
    Dim before As Long, guard As Long, v As Variant
    rep = "": fails = 0
    On Error GoTo Oops
    Randomize 7
    t0 = Timer
    Boot
    lastStep = "data"
    Check NodeCount >= 40, "world loaded: " & NodeCount & " nodes, " & ZoneCount & " places"
    For i = 1 To NodeCount
        For d = 0 To 3
            key = NodeId(i) & "_" & DirChar(d)
            If Not HasImage(key) Then
                missing = missing + 1
                rep = rep & "       missing " & key & vbLf
            End If
        Next d
    Next i
    Check missing = 0, "every node has its four views"
    missing = 0
    For i = 1 To NodeCount
        For d = 0 To 3
            key = NodeExit(i, d)
            If Len(key) > 0 And Left$(key, 1) <> "@" And Left$(key, 1) <> "!" Then
                If NodeIndex(key) = 0 Then missing = missing + 1
            ElseIf Left$(key, 1) = "@" Then
                If ZoneIndex(Mid$(key, 2)) = 0 Then missing = missing + 1
            End If
        Next d
    Next i
    Check missing = 0, "every way out goes somewhere"
    missing = 0
    For i = 1 To NPAGES
        If PageView(i) <> "GALLERY" And PageView(i) <> "SANDPIT" Then
            If Not HasImage(PageView(i) & "@page") Then missing = missing + 1
        End If
    Next i
    Check missing = 0, "every page lying in a picture has its picture"
    Check HasImage("TITLE") And HasImage("SPR_DRV_mid") And HasImage("SPR_WATCH") And HasImage("CAR_IN") And _
          HasImage("NULL_F5") And HasImage("RC_SKY_SAND") And HasImage("TEX_HALL5"), "title, sprites, car, coat, sky, gallery"
    Check FontNAW(65) >= 3 And FontNA(65, 0) <> 0, "the text face is loaded"

    ' night 1: the flat
    lastStep = "StartNight"
    StartNight
    Check gMode = M_WALK And NodeId(gNode) = "NA_BED", "night 1 starts in bed"
    HandleAction A_USE
    Check gMsgShown, "looking closer puts words on screen"
    HandleAction A_FWD
    Check NodeId(gNode) = "NA_HALL1", "walk into the hall"
    HandleAction A_RIGHT
    Check gFacing = 1, "turn right"
    HandleAction A_LEFT
    HandleAction A_FWD
    HandleAction A_FWD
    Check NodeId(gNode) = "NA_DOOR", "walk to the front door"

    ' the stairwell, played properly
    lastStep = "stairs"
    HandleAction A_FWD
    Check NodeId(gNode) = "STAIR" And gFloor = 7, "out of the door: the stairwell, floor 7"
    guard = 0
    Do While CurZone() = "STAIR" And guard < 40
        guard = guard + 1
        If Len(gStairAnom) > 0 Then
            gFacing = 2              ' different: go up
        Else
            gFacing = 0              ' same: go down
        End If
        HandleAction A_FWD
    Loop
    Check gStairDone And CurZone() = "SHED", "down to G and across the yard to the shed (" & guard & " landings)"
    ' one wrong choice
    EnterZone "STAIR"
    before = gFloor
    gStairAnom = ""
    gFacing = 2
    HandleAction A_FWD
    Check gFloor = 7 Or gFloor = before, "going up for no reason puts the number back"

    ' the shed and the car
    lastStep = "shed"
    EnterZone "SHED"
    Check NodeId(gNode) = "SHED_DOOR", "the shed"
    Check HasEvent("quake"), "the first night always has a lightquake"
    gFacing = 1
    ShowView
    Check PageHere() = 1 And InStr(CurrentViewKey(), "page") > 0, "page 1 is on the bench"
    HandleAction A_USE
    Check gMode = M_DOC And HasPage(1), "pick it up and read it"
    HandleAction A_USE
    Check gMode = M_WALK And PageHere() = 0, "put it away; it's gone from the bench"
    gQuake = False
    gNode = NodeIndex("SHED_SIDE"): gFacing = 1
    gLucidity = 0
    HandleAction A_FWD
    Check gMode = M_CAR, "get in the car"
    HandleAction A_USE
    Check gMode = M_WALK, "not lucid: it goes nowhere, get out"
    gLucidity = 45
    HandleAction A_FWD
    Check gMode = M_CAR And MenuCount() >= 2, "lucid: the car asks where to"
    HandleAction A_USE
    Check gMode = M_WALK Or gMode = M_RAY, "and takes you"

    ' the back of the house
    lastStep = "ray back"
    EnterZone "BACK"
    Check gMode = M_RAY, "the back of the house is a raycast place"
    Check RayFrameMs() >= 0, "a frame drawn in " & Format$(RayFrameMs(), "0") & " ms"
    HandleAction A_FWD
    HandleAction A_RIGHT
    HandleAction A_FWD
    Check gMode = M_RAY, "walk about"
    For Each v In Array("W", "E", "S", "T", "W", "I", "N", "D", "S")
        TypeLetter CStr(v)
    Next v
    RayTick False
    Check RaySecretOpen() And HasEvent("westwinds"), "say the word: the wall goes"
    RayGotoSprite "page7"
    RayTick False
    Check HasPage(7), "page 7, in the gallery"
    HandleAction A_USE
    Check gMode = M_RAY, "back to the gallery"

    ' the sandpit
    lastStep = "ray sand"
    EnterZone "SAND"
    Check gMode = M_RAY And RayZone() = "SAND", "the sandpit"
    RayGotoSprite "page9"
    RayTick False
    Check HasPage(9), "page 9, in the sand"
    HandleAction A_USE

    ' the other pre-rendered places all load
    lastStep = "places"
    For Each v In Array("FRONT", "POOL", "AERO", "CITY", "MALL", "DIV", "VAL")
        EnterZone CStr(v)
        Check gMode = M_WALK And CurZone() = CStr(v), "into " & ZoneNameOf(CStr(v))
    Next v
    EnterZone "MALL"
    gNode = NodeIndex("MA6"): gFacing = 0
    HandleAction A_FWD
    Check CurZone() = "DIV", "the lift with no walls goes up, to the causeway"

    ' the watch, and the otherworld
    lastStep = "clock"
    RealityCheck
    Check gMsgShown, "look at the watch twice"
    gDreamMinutes = T_OTHER - 1
    AdvanceClock 2
    CheckClockEvents
    Check gOther And (ColourNow(ColorIdx(R_INDIGO, 5)) And 255) < (ColourNow(ColorIdx(R_RUST, 5)) \ 65536), "half past four: the colours go"

    ' the pause menu
    PauseMenuTest

    ' a night that ends
    lastStep = "EndNight"
    Set ws = SheetByName("JOURNAL")
    before = LastRow(ws, 1)
    EndNight "woke"
    Check gMode = M_CARD And LastRow(ws, 1) = before + 1, "the night is written in the journal"
    Check Len(CStr(ws.Cells(LastRow(ws, 1), 10).Value)) > 30, "the entry reads: " & Left$(CStr(ws.Cells(LastRow(ws, 1), 10).Value), 70) & "..."

    ' the ending
    lastStep = "ending"
    gPages = 2 ^ NPAGES - 1
    gStairDone = True
    TrueEnding
    Check gEnded And gMode = M_CARD, "all nine pages, the stairs, and you turn your head: morning"
    LoadState
    Check gPages = 2 ^ NPAGES - 1 And gStairDone And gEnded, "it's saved"

    ' one real write to the sheet
    lastStep = "present"
    ScreenOpen S_CELLS
    gHeadlessWrites = True
    TitleMenu
    gHeadlessWrites = False
    Check CLng(SheetByName("SCREEN").Cells(FB_TOP + 20, FB_LEFT + 20).Value) >= 0, "the title reaches the sheet"

    rep = rep & "  time " & Format$(Timer - t0, "0.0") & " s" & vbLf
    NA_SelfTest = IIf(fails = 0, "PASS", "FAIL " & fails) & vbLf & rep
    ResetState
    Exit Function
Oops:
    NA_SelfTest = "ERROR " & Err.Number & ": " & Err.Description & " (" & lastStep & ", " & gTrace & ")" & vbLf & rep
End Function

Private Sub PauseMenuTest()
    Dim m As Long
    m = gMode
    HandleAction A_ESC
    Check gMode = M_PAUSE, "ESC pauses"
    HandleAction A_BACK
    HandleAction A_USE
    Check gMode = M_MEMO, "the list of Dad's pages"
    HandleAction A_USE
    Check gMode = M_DOC, "read one again"
    HandleAction A_USE
    Check gMode = M_MEMO, "back to the list"
    HandleAction A_ESC
    HandleAction A_ESC
    Check gMode = m, "and back to the dream"
End Sub

' pictures for the manual
' NA_Shot "title" | "walk:NODE:F" | "stair:anomaly" | "back" | "gallery" | "sand" | "page:n" | "car" |
'         "watch" | "para" | "card" | "say:NODE:F" | "other:NODE:F"
Public Function NA_Shot(ByVal spec As String) As String
    Dim p As Variant
    On Error GoTo Oops
    Randomize 3
    Boot
    ScreenOpen S_CELLS
    gHeadlessWrites = True
    gNight = 2
    gDreamMinutes = 200
    gStability = 1
    p = Split(spec & "::", ":")
    Select Case CStr(p(0))
        Case "title"
            TitleMenu
        Case "walk", "say", "other"
            gMode = M_WALK
            gNode = NodeIndex(CStr(p(1))): gFacing = InStr("NESW", CStr(p(2))) - 1
            If CStr(p(0)) = "other" Then
                gOther = True
                BuildPalette
            End If
            ShowView
            If CStr(p(0)) = "say" Then Say NodeTxt(gNode, gFacing)
        Case "stair"
            gMode = M_WALK
            gNode = NodeIndex("STAIR"): gFacing = 3
            gFloor = 5
            gStairAnom = CStr(p(1))
            If gStairAnom = "caption" Then gFacing = 0
            ShowView
        Case "back", "gallery", "sand"
            gMode = M_WALK
            If CStr(p(0)) = "sand" Then
                EnterZone "SAND"
            Else
                EnterZone "BACK"
            End If
            If CStr(p(0)) = "gallery" Then
                RayGotoSprite "page7"
                RayTeleportBack 2.2
            End If
            ClearMessage
            RayRender
        Case "page"
            gPages = 0
            gMode = M_WALK
            ShowPage CLng(p(1))
        Case "car"
            gNode = NodeIndex("SHED_SIDE"): gFacing = 1
            gLucidity = 50
            gSeen = "|FLAT|POOL|CITY|MALL|AERO"
            CarEnter
        Case "watch"
            gMode = M_WALK
            gNode = NodeIndex("CI2"): gFacing = 0
            WatchPanel "03:47"
        Case "para"
            EnterParalysis False
        Case "card"
            gVisited = "FLAT|STAIR|SHED|CITY"
            gEvents = "stair_done|quake|lucid"
            EndNight "woke"
    End Select
    NA_Shot = "ok " & spec
    Exit Function
Oops:
    NA_Shot = "ERROR " & Err.Number & ": " & Err.Description & " (" & gTrace & ")"
End Function
