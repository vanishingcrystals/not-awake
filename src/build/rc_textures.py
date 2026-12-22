#!/usr/bin/env python3
"""
64 x 64 textures for the raycast places. Carpet, ceiling, plaster, sand and wood
start from Poly Haven photographs (CC0).

usage: rc_textures.py <download dir> <texture dir>
"""
import sys, os, json, subprocess, urllib.request
DL, TEX = sys.argv[1:3]; os.makedirs(DL, exist_ok=True)
UA = {'User-Agent': 'not-awake-build/3'}


def get(n):
    p = os.path.join(DL, n + '.jpg')
    if not os.path.exists(p):
        j = json.load(urllib.request.urlopen(urllib.request.Request('https://api.polyhaven.com/files/' + n, headers=UA), timeout=60))
        open(p, 'wb').write(urllib.request.urlopen(urllib.request.Request(j['Diffuse']['1k']['jpg']['url'], headers=UA), timeout=90).read())
    return p


def im(out, *a): subprocess.run(['convert', *a, '-depth', '8', 'PNG24:' + os.path.join(TEX, out)], check=True)


small = ['-filter', 'Box', '-resize', '64x64!', '-unsharp', '0x0.7']
im('rc_sand.png', get('playground_sand'), '-crop', '420x420+100+100', '+repage', '-colorspace', 'gray', '-normalize', '+level', '45%,100%', '+level-colors', '#c98a3c,#ffe9a8', *small)
im('rc_back_floor.png', get('dirty_carpet'), '-crop', '500x500+60+60', '+repage', '-colorspace', 'gray', '-normalize', '+level-colors', '#4c3a16,#b8954a', *small)
im('rc_back_ceil0.png', get('ceiling_interior'), '-crop', '512x512+0+0', '+repage', '-colorspace', 'gray', '-normalize', '+level', '35%,100%', '+level-colors', '#5c5230,#d8cc98', *small,
   '-fill', '#6a603c', '-draw', 'line 0,0 63,0', '-draw', 'line 0,0 0,63')
im('rc_back_ceil1.png', os.path.join(TEX, 'rc_back_ceil0.png'), '-fill', '#8a8058', '-draw', 'rectangle 7,15 56,48', '-fill', '#fffbe0', '-draw', 'rectangle 9,17 54,46',
   '-fill', '#e8dfae', '-draw', 'line 9,27 54,27', '-draw', 'line 9,36 54,36')
# wallpaper: chevrons over plaster
arrows = []
for x in range(0, 64, 16):
    for y in range(-8, 72, 8):
        arrows += ['-draw', f'line {x},{y + 4} {x + 8},{y}', '-draw', f'line {x + 8},{y} {x + 16},{y + 4}']
tmp = os.path.join(DL, 'paper.png')
subprocess.run(['convert', '-size', '64x64', 'xc:#cdb457', '-fill', 'none', '-stroke', '#b59a3e', *arrows, tmp], check=True)
plaster = os.path.join(DL, 'plaster64.png')
subprocess.run(['convert', get('decrepit_wallpaper'), '-crop', '620x620+200+200', '+repage', '-colorspace', 'gray', '-normalize', *small, '+level', '62%,100%', plaster], check=True)
skirt = ['-fill', '#6e5722', '-draw', 'rectangle 0,59 63,63', '-fill', '#93773a', '-draw', 'line 0,58 63,58']
im('rc_back_wall0.png', tmp, plaster, '-compose', 'multiply', '-composite', '-compose', 'over', *skirt)
im('rc_back_wall1.png', tmp, plaster, '-compose', 'multiply', '-composite', '(', '-size', '64x64', 'radial-gradient:#6d5a28-white', '-roll', '+14+20', ')', '-compose', 'multiply', '-composite', '-compose', 'over', *skirt)
# toy blocks
wood = os.path.join(DL, 'wood64.png')
subprocess.run(['convert', get('plywood'), '-crop', '700x700+100+100', '+repage', '-colorspace', 'gray', '-normalize', '+level-colors', '#c99a5e,#f6d8a4', *small, wood], check=True)
for k, (rim, ink, ch) in enumerate((('#d02820', '#2048c0', 'Q'), ('#2058d0', '#d02820', '4'), ('#f0c010', '#208a30', 'E'), ('#28a038', '#c0208a', '&'))):
    im(f'rc_block{k}.png', wood, '-fill', 'none', '-stroke', rim, '-strokewidth', '6', '-draw', 'rectangle 2,2 61,61', '-stroke', '#00000050', '-strokewidth', '1', '-draw', 'rectangle 0,0 63,63',
       '-stroke', 'none', '-fill', ink, '-font', 'DejaVu-Serif-Bold', '-pointsize', '46', '-gravity', 'center', '-annotate', '+0+0', ch)
print('rc textures done')
