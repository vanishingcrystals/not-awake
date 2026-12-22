Option Explicit
' Workbook events. Opening the file doesn't start the game.

Private Sub Workbook_Open()
    On Error Resume Next
    ThisWorkbook.Worksheets("MANUAL").Activate
    Application.StatusBar = "NOT AWAKE: press PLAY on the MANUAL sheet (or Ctrl+Shift+N)"
    Application.OnKey "^+n", "NA_Play"
End Sub

Private Sub Workbook_BeforeClose(Cancel As Boolean)
    On Error Resume Next
    If gRunning Then Shutdown False
    Application.OnKey "^+n"
    Application.StatusBar = False
End Sub
