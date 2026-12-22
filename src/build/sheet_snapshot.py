#!/usr/bin/env python3
"""
Saves the SCREEN sheet of a workbook as a PNG.

usage: sheet_snapshot.py book.xlsm out.png [scale]
"""
import sys, openpyxl
from PIL import Image

W, H = 192, 144
book, out = sys.argv[1], sys.argv[2]
scale = int(sys.argv[3]) if len(sys.argv) > 3 else 1
wb = openpyxl.load_workbook(book, keep_vba=False, read_only=True)
pal = {}
for row in wb['PALETTE'].iter_rows(min_row=2, max_row=57, values_only=True):
    pal[int(row[0])] = (int(row[1]), int(row[2]), int(row[3]))
img = Image.new('RGB', (W, H))
missing = 0
for y, row in enumerate(wb['SCREEN'].iter_rows(min_row=2, max_row=1 + H, min_col=2, max_col=1 + W, values_only=True)):
    for x, v in enumerate(row):
        if v is None:
            missing += 1
            img.putpixel((x, y), (255, 0, 255))
        else:
            img.putpixel((x, y), pal.get(int(v), (255, 0, 255)))
img.resize((W * scale, H * scale), Image.NEAREST).save(out)
print('cells without a value:', missing)
