# NOT AWAKE

A first-person walking game that runs inside an Excel workbook. All of the code is VBA, and the pictures, maps, text and sound are stored on worksheets.

![Title](screens/title.png)

You keep dreaming about the car in your dad's shed. Somebody left it at his filling station in 1985 and he kept it for eighteen years. He wrote nine pages about it, and they turn up in the dreams.

| | |
|---|---|
| ![](screens/back.png) | ![](screens/pool.png) |
| ![](screens/mall.png) | ![](screens/para.png) |

**This game has flashing images.** See the warning on the MANUAL sheet.

## Playing

You need Windows and Excel 2010 or later (32- or 64-bit).

1. Download `NOT_AWAKE.xlsm`.
2. Right-click it, open Properties, tick **Unblock**, click OK.
3. Open it, click **Enable Content**, and press **PLAY** on the MANUAL sheet (or Ctrl+Shift+N).

The first start takes a few seconds because the sounds are written to `%TEMP%\NA_NotAwake_audio`.

| Key | |
|---|---|
| Up / W | walk (hold to keep going) |
| Left, Right / A, D | turn |
| Down / S | turn round, or step back in the 3D areas |
| Space, Enter, Z | look, pick up, select, breathe |
| R | check your watch |
| Esc | pause |
| F2 | full screen, over the sheet, or drawn in cells |

The rest of the instructions are on the MANUAL sheet. If the game stops, the message box says where it stopped. Please include that text in the issue.

On a Mac the PLAY (STEP MODE) button should work, one key press per step and without sound. It hasn't been tried.

## Building

The workbook is in the repository, so you only need this if you change something. On Linux with Python 3, xlsxwriter, Pillow, numpy, POV-Ray 3.7, ImageMagick 6, GIMP 2.10, Julia 1.10, gfortran and FreeBASIC 1.10:

    python3 src/build/build_assets.py
    python3 src/build/build_workbook.py --out NOT_AWAKE.xlsm

The first command renders about 270 views and takes around half an hour. [NOTES.md](NOTES.md) describes how the engine and the build work.

## Credits

Models and photo textures from [Poly Haven](https://polyhaven.com) (CC0). Shop dummies and stone faces from the Human Base Meshes bundle by Blender Studio and contributors (CC0). Cloth simulated in Blender. Sound and music synthesised in Fortran.

The engine borrows ideas from DVZ_Tech_1 by Oleksandr Shumakov, a first-person shooter in Excel. The hidden gallery is a nod to the Hall of Tortured Souls in Excel 95.

Free to copy and share. Please don't sell it.
