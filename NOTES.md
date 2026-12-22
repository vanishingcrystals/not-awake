# Notes

## Source

| | |
|---|---|
| `src/vba` | the game |
| `src/world/world.toml` | places, views, exits, text, Dad's pages |
| `src/pov` | POV-Ray scenes and meshes |
| `src/blender` | cloth simulation, model import |
| `src/julia/gen_views.jl` | writes one POV-Ray scene per view |
| `src/fortran` | sound, music, colour reduction |
| `src/freebasic` | small textures, font conversion |
| `src/gimp` | bloom, and the wavy paralysis frames |
| `src/build` | build scripts and checks |
| `src/test` | runs the game without Excel |

## Display

The frame is a 320 x 240 byte array of colour numbers. On Windows it's drawn with `StretchDIBits` into a borderless window owned by Excel, scaled by a whole number. Without a window (Mac, step mode, or if CELLS is chosen) it's reduced to 192 x 144 and written to the SCREEN sheet as numbers, and 56 conditional formats colour the cells.

Each place has a palette of 104 colours, chosen from its renders. Fades, tints and flicker only change the palette. A table for each palette gives the nearest colour at seven darker levels, used for shadows and fog.

Pictures are stored as text in the ATLAS sheet, two pixels per character. VBA strings are UTF-16, so assigning the string to a Byte array decodes it.

## Places

Most places are pre-rendered views, four per position. The back of the house, the gallery and the sandpit are raycast at 160 x 120 and doubled. Their maps are the MAP_BACK and MAP_SAND sheets, one cell per square.

## Sound

WAV files are stored as base64 in the AUDIO sheet, written to the temp folder on the first run and played with MCI. All the music uses the same eight notes as the title theme, D F E A C Bb A D.

## VBA project

`vbaproject.py` writes `vbaProject.bin` directly, so the build doesn't need Excel. It leaves out the compiled cache and Excel compiles the source when the file is opened.

Excel's compiler is stricter than LibreOffice's. `vba_lint.py` and `vba_rules.py` check for the differences that have caused trouble, such as a module-level declaration after the first procedure.

## Testing

`NA_SelfTest` (Alt+F8) plays through every place and the ending without keyboard input. It is run in LibreOffice, and in a VB.NET conversion of the code under Wine, where the window, keyboard and drawing calls are the real ones. The finished workbook has also been played in Excel on Windows.

## DVZ_Tech_1

The approach comes from this workbook by Oleksandr Shumakov (2016-2019): colours as shade ramps, maps and sounds kept on sheets, MCI for playback, keyboard polling, saving and restoring Excel's settings. It draws by setting `Interior.ColorIndex` on runs of cells that changed. Here most frames are completely new pictures, so whole frames are written at once.
