#!/usr/bin/env python3
"""
Screenshots of the cell version, through LibreOffice.

usage: shots.py book.xlsm outdir [names]
"""
import os, sys, subprocess
HERE = os.path.dirname(os.path.abspath(__file__))
SHOTS_ALL = [('title', 'title'), ('walk', 'say:NA_HALL1:W'), ('stair', 'stair:caption'), ('stairnum', 'stair:'),
         ('back', 'back'), ('gallery', 'gallery'), ('sand', 'sand'), ('page', 'page:5'), ('car', 'car'),
         ('watch', 'watch'), ('para', 'para'), ('mall', 'walk:MA2:N'), ('city', 'walk:CI3:E'),
         ('pool', 'walk:PO2:W'), ('aero', 'walk:AE2:E'), ('other', 'other:FR_LIVING:S'), ('card', 'card')]
book, outdir = sys.argv[1], sys.argv[2]
only = sys.argv[3].split(',') if len(sys.argv) > 3 else None
SHOTS = [x for x in SHOTS_ALL if only is None or x[0] in only]
os.makedirs(outdir, exist_ok=True)
tmp = os.path.join(outdir, '_shot.xlsm')
for name, spec in SHOTS:
    r = subprocess.run(['/usr/bin/python3', os.path.join(HERE, 'lo_harness.py'), book, f'modSelfTest.NA_Shot:{spec}',
                        '--save', tmp], capture_output=True, text=True, timeout=600)
    last = [l for l in r.stdout.splitlines() if 'NA_Shot' in l]
    print(name, last[-1][:120] if last else r.stdout[-300:])
    subprocess.run([sys.executable, os.path.join(HERE, 'sheet_snapshot.py'), tmp, os.path.join(outdir, name + '.png'), '1'])
os.remove(tmp)
