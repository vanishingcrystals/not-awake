#!/usr/bin/env python3
"""
Builds the pictures, textures, font and sounds into build/.
Each stage can be run alone.

usage: build_assets.py [--only STAGE] [--jobs N]
"""
import os, sys, csv, json, shutil, subprocess, hashlib, argparse, glob, time
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
SRC, BUILD, ASSETS, BIN = (os.path.join(ROOT, d) for d in ('src', 'build', 'assets', 'bin'))
TEX = os.path.join(ASSETS, 'textures')
PAL = os.path.join(ASSETS, 'palette', 'palette.txt')


def run(cmd, cwd=None, quiet=True):
    r = subprocess.run(cmd, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if r.returncode != 0:
        print('FAILED:', ' '.join(cmd)); print(r.stdout[-2500:]); raise SystemExit(1)
    if not quiet:
        print(r.stdout)
    return r.stdout


def fname(key):
    return key.replace('@', '__')


def stage_textures():
    print('[1] palette + FreeBASIC textures')
    sys.path.insert(0, os.path.join(SRC, 'build'))
    import palette
    palette.write(os.path.join(ASSETS, 'palette'))
    os.makedirs(BIN, exist_ok=True)
    run(['gfortran', '-O2', '-o', os.path.join(BIN, 'dreamquant'), os.path.join(SRC, 'fortran', 'dreamquant.f90')])
    run(['fbc', '-O', '2', os.path.join(SRC, 'freebasic', 'texgen.bas'), '-x', os.path.join(BIN, 'texgen')])
    bmpdir = os.path.join(TEX, 'bmp'); os.makedirs(bmpdir, exist_ok=True)
    run([os.path.join(BIN, 'texgen'), bmpdir])
    for b in sorted(glob.glob(os.path.join(bmpdir, '*.bmp'))):
        n = os.path.splitext(os.path.basename(b))[0]
        run(['convert', b, '-alpha', 'off', '-depth', '8', 'PNG24:' + os.path.join(TEX, n + '.png')])
    run(['fbc', '-O', '2', os.path.join(SRC, 'freebasic', 'fontgen.bas'), '-x', os.path.join(BIN, 'fontgen')])
    run([os.path.join(BIN, 'fontgen'), os.path.join(SRC, 'font', 'na_font.txt'), os.path.join(BUILD, 'font.csv')])
    neon_signs()
    run([sys.executable, os.path.join(SRC, 'build', 'rc_textures.py'), os.path.join(BUILD, 'download', 'tex'), TEX])


# City signs, drawn at 8x with a blurred copy for the glow, then reduced
CJK = '/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc'
NEON = [  # name, final w x h, background, ink, text, vertical
    ('neon_v1', 16, 48, '#160c14', '#ff58b0', 'ホテル', True),        # a hotel up the alley
    ('neon_v2', 16, 56, '#0c1410', '#64ffa0', '中華そば', True),      # the noodle stall
    ('neon_v3', 16, 48, '#140e08', '#ffa040', '喫茶店', True),        # a cafe, shut
    ('neon_station', 64, 20, '#0c2240', '#f0f4ff', '霞町駅', False),  # Kasumi-cho station
]


def neon_signs():
    tmp = os.path.join(BUILD, 'neon'); os.makedirs(tmp, exist_ok=True)
    for name, w, h, bg, ink, text, vert in NEON:
        S = 8; W, H = w * S, h * S
        base = os.path.join(tmp, name + '_base.png')
        cmd = ['convert', '-size', f'{W}x{H}', 'xc:' + bg, '-font', CJK, '-fill', ink]
        if vert:
            step = H // len(text); ps = int(min(W, step) * 0.78)
            for i, ch in enumerate(text):
                cmd += ['-pointsize', str(ps), '-gravity', 'north', '-annotate', f'+0+{i * step + (step - ps) // 2 - ps // 8}', ch]
        else:
            ps = int(H * 0.62)
            cmd += ['-pointsize', str(ps), '-gravity', 'west', '-annotate', f'+{S * 4}+0', text]
            # an arrow down to the platforms, and the line colour along the bottom
            cmd += ['-stroke', ink, '-strokewidth', str(S * 2), '-draw',
                    f'line {W - S * 10},{S * 4} {W - S * 10},{H - S * 6}', '-draw',
                    f'line {W - S * 14},{H - S * 10} {W - S * 10},{H - S * 6}', '-draw',
                    f'line {W - S * 6},{H - S * 10} {W - S * 10},{H - S * 6}',
                    '-stroke', 'none', '-fill', '#30c0b0', '-draw', f'rectangle 0,{H - S * 2} {W},{H}']
        run(cmd + [base])
        run(['convert', base, '(', '+clone', '-blur', f'0x{S * 1.5}', ')', '-compose', 'screen', '-composite',
             '-filter', 'Box', '-resize', f'{w}x{h}!', '-depth', '8', 'PNG24:' + os.path.join(TEX, name + '.png')])


def stage_audio():
    print('[A] Fortran: ambience, effects, the score, the title theme')
    os.makedirs(BIN, exist_ok=True)
    adir = os.path.join(ASSETS, 'audio'); shutil.rmtree(adir, ignore_errors=True); os.makedirs(adir)
    f = os.path.join(SRC, 'fortran')
    for prog in ('dreamsynth', 'themesynth', 'musicsynth'):
        run(['gfortran', '-O2', '-J', BUILD, os.path.join(f, 'dsp.f90'), os.path.join(f, prog + '.f90'), '-o', os.path.join(BIN, prog)])
        run([os.path.join(BIN, prog), adir])
    print('    ' + ', '.join(sorted(os.path.splitext(n)[0] for n in os.listdir(adir))))


def pov(inp, out, w, h, extra=(), cwd=None):
    cmd = ['povray', '+L' + TEX, '+L' + os.path.join(SRC, 'pov'), '+I' + inp, '+O' + out,
           f'+W{w}', f'+H{h}', '+A0.3', '-D', '+FN'] + list(extra)
    run(cmd, cwd=cwd)


def stage_models():
    # only when asked for (--only models): the .inc files it writes are kept in src/pov
    print('[B] Blender: the cloth, the borrowed furniture, the dummies')
    b = os.path.join(SRC, 'blender'); p = os.path.join(SRC, 'pov'); dl = os.path.join(BUILD, 'download')
    run([sys.executable, os.path.join(b, 'cloth.py'), p])
    run([sys.executable, os.path.join(b, 'props.py'), dl, p, TEX])
    # human_base_meshes_bundle.blend: from download.blender.org/demo/asset-bundles/human-base-meshes/
    run([sys.executable, os.path.join(b, 'people.py'), os.path.join(dl, 'human_base_meshes_bundle.blend'), p, TEX])


def stage_views(jobs):
    print('[2] Julia view generator')
    run(['julia', os.path.join(SRC, 'julia', 'gen_views.jl'), os.path.join(SRC, 'world', 'world.toml'), BUILD], quiet=False)
    rend = os.path.join(BUILD, 'renders'); os.makedirs(rend, exist_ok=True)
    print('[3] POV-Ray pre-pass: the photograph of the hallway')
    pov(os.path.join(BUILD, 'pov_views', 'PRE_hall_photo.pov'), os.path.join(TEX, 'hall_photo.png'), 160, 120)
    rows = list(csv.DictReader(open(os.path.join(BUILD, 'manifest.csv'))))
    print(f'[4] POV-Ray: {len(rows)} views on {jobs} threads')
    t0 = time.time()

    def one(r):
        out = os.path.join(rend, fname(r['key']) + '.png')
        if not os.path.exists(out):
            pov(os.path.join(BUILD, r['pov']), out, int(r['width']), int(r['height']))
        return r['key']
    with ThreadPoolExecutor(jobs) as ex:
        for i, k in enumerate(ex.map(one, rows)):
            if i % 25 == 0:
                print(f'    {i}/{len(rows)}  {time.time() - t0:.0f}s')
    print('[5] POV-Ray: gallery walls, sprites, the watch, the key art and the lettering')
    for t in range(6):
        out = os.path.join(rend, f'TEX_HALL{t}.png')
        if not os.path.exists(out):
            pov(os.path.join(SRC, 'pov', 'hall_tex.pov'), out, 256, 256, [f'Declare=TEX={t}'])
    for k in (0, 1, 2, 3, 5):
        pov(os.path.join(SRC, 'pov', 'sprites.pov'), os.path.join(rend, f'SPR{k}.png'), 256, 512, ['+UA', f'Declare=SPR={k}'])
    for k in (1, 2, 3):          # the robe moving, from the cloth simulation
        pov(os.path.join(SRC, 'pov', 'sprites.pov'), os.path.join(rend, f'SPR5_{k}.png'), 256, 512, ['+UA', 'Declare=SPR=5', f'Declare=SWAY={k}'])
    pov(os.path.join(SRC, 'pov', 'sprites.pov'), os.path.join(rend, 'SPR4.png'), 352, 264, ['+UA', 'Declare=SPR=4'])
    pov(os.path.join(SRC, 'pov', 'logo.pov'), os.path.join(rend, 'LOGO.png'), 1920, 480, ['+UA'])
    pov(os.path.join(SRC, 'pov', 'title.pov'), os.path.join(rend, 'KEY.png'), 640, 480)
    # ImageMagick lays the lettering over the key art
    run(['convert', os.path.join(rend, 'KEY.png'), '(', os.path.join(rend, 'LOGO.png'), '-resize', '500x', ')',
         '-gravity', 'north', '-geometry', '+0+30', '-composite', os.path.join(rend, 'TITLE.png')])


def stage_gimp():
    print('[6] GIMP Script-Fu: bloom on every view, warped panic frames')
    scripts = os.path.expanduser('~/.config/GIMP/2.10/scripts'); os.makedirs(scripts, exist_ok=True)
    shutil.copy(os.path.join(SRC, 'gimp', 'na_dream.scm'), scripts)
    gdir = os.path.join(BUILD, 'gimp'); shutil.rmtree(gdir, ignore_errors=True); os.makedirs(gdir)
    for f in glob.glob(os.path.join(BUILD, 'renders', '*.png')):
        shutil.copy(f, gdir)
    batch = [f'(na-bloom-batch "{gdir}/[A-Z]*_[NESW]*.png" 40 8 0.62)',
             f'(na-bloom-batch "{gdir}/NULL_*.png" 30 7 0.5)',
             f'(na-bloom-batch "{gdir}/CAR_IN*.png" 40 8 0.6)',
             f'(na-bloom-batch "{gdir}/TITLE.png" 50 11 0.55)']
    for k in range(5):
        batch.append(f'(na-warp-file "{gdir}/NULL_F{k}.png" "{gdir}/NULL_F{k}__warp.png" 5 50)')
    cmd = ['gimp', '-i', '-d']
    for b in batch:
        cmd += ['-b', b]
    cmd += ['-b', '(gimp-quit 0)']
    run(cmd)


def quantise(src_png, key, w, h, ramps, dither, alpha=False, pal=PAL, grade=()):
    q = os.path.join(BUILD, 'quant'); os.makedirs(q, exist_ok=True)
    ppm = os.path.join(q, fname(key) + '.ppm')
    idx = os.path.join(q, fname(key) + '.idx')
    prev = os.path.join(q, fname(key) + '_p.ppm')
    # ImageMagick: box-filter down to framebuffer size, a touch of sharpening, flatten alpha
    run(['convert', src_png, '-background', 'black', '-alpha', 'remove' if not alpha else 'off', *grade,
         '-filter', 'Box', '-resize', f'{w}x{h}!', '-unsharp', '0x0.5', '-depth', '8', ppm])
    args = [os.path.join(BIN, 'dreamquant'), ppm, pal, idx, prev, ramps, str(dither)]
    if alpha:
        pgm = os.path.join(q, fname(key) + '_a.pgm')
        run(['convert', src_png, '-alpha', 'extract', '-filter', 'Box', '-resize', f'{w}x{h}!', '-depth', '8', pgm])
        args.append(pgm)
    run(args)
    pv = os.path.join(BUILD, 'preview'); os.makedirs(pv, exist_ok=True)
    run(['convert', prev, '-depth', '8', os.path.join(pv, fname(key) + '.png')])
    return idx


# ImageMagick colour adjustment for each place
GRADE = {
    'FLAT': ['-sigmoidal-contrast', '3x42%', '-modulate', '100,94'],
    'FA': ['-modulate', '104,82'],
    'NULL': ['-sigmoidal-contrast', '3x36%', '-modulate', '100,105'],
    'STAIR': ['-sigmoidal-contrast', '3x55%', '-modulate', '96,72'],
    'SHED': ['-sigmoidal-contrast', '3x40%', '-modulate', '100,85'],
    'SHED_QUAKE': ['-sigmoidal-contrast', '3x40%', '-modulate', '100,125'],
    'SHED_DAY': ['-modulate', '103,85'],
    'FRONT': ['-fill', '#ffcf9a', '-colorize', '7', '-modulate', '104,96'],
    'POOL': ['-sigmoidal-contrast', '2x55%', '-modulate', '100,118'],
    'AERO': ['-modulate', '101,116'],
    'CITY': ['-sigmoidal-contrast', '4x30%', '-modulate', '104,130'],
    'MALL': ['-fill', '#ffe4c8', '-colorize', '5', '-modulate', '101,104'],
    'DIV': ['-fill', '#ffd8f0', '-colorize', '6', '-modulate', '101,108'],
    'TITLE': ['-sigmoidal-contrast', '6x34%', '-modulate', '104,135'],
    'VAL': ['-sigmoidal-contrast', '3x45%', '-modulate', '104,112'],
}


def group_of(key, zone_of):
    base, _, var = key.partition('@')
    if base.startswith('FA_'): return 'FA'
    if base.startswith('NULL'): return 'NULL'
    if base == 'TITLE': return 'TITLE'
    z = 'SHED' if base.startswith('CAR') else zone_of[base.rsplit('_', 1)[0]]
    if z == 'SHED' and var.startswith('quake'): z = 'SHED_QUAKE'
    if z == 'SHED' and var.startswith('day'): z = 'SHED_DAY'
    return z


def stage_quantise():
    print('[7] ImageMagick grading, a palette for each place, Fortran ordered dither')
    sys.path.insert(0, os.path.join(SRC, 'build'))
    import scene_palettes
    world = __import__('tomllib').load(open(os.path.join(SRC, 'world', 'world.toml'), 'rb'))
    zone_of = {n['id']: n['zone'] for n in world['node']}
    rows = list(csv.DictReader(open(os.path.join(BUILD, 'manifest.csv'))))
    gdir = os.path.join(BUILD, 'gimp'); rd = os.path.join(BUILD, 'renders')
    gr = os.path.join(BUILD, 'graded'); shutil.rmtree(gr, ignore_errors=True); os.makedirs(gr)
    atlas = {}
    W, H = world['camera']['screen_w'], world['camera']['screen_h']
    views = {r['key']: fname(r['key']) for r in rows}
    views.update({f'NULL_F{k}@warp': f'NULL_F{k}__warp' for k in range(5)}); views['TITLE'] = 'TITLE'
    groups = {}

    def grade(k):
        g = group_of(k, zone_of); o = os.path.join(gr, fname(k) + '.png')
        run(['convert', os.path.join(gdir, views[k] + '.png'), '-alpha', 'off', *GRADE.get(g, []), '-depth', '8', o])
        return k, g, o
    with ThreadPoolExecutor(2) as ex:
        for k, g, o in ex.map(grade, views): groups.setdefault(g, []).append(o)
    # the walk-about places: which wall belongs where
    rc = {'RAY_BACK': ['rc_back_wall0', 'rc_back_wall1', 'rc_back_floor', 'rc_back_ceil0', 'rc_back_ceil1', 'rc_door0', 'rc_stars'],
          'RAY_SAND': ['rc_sand', 'rc_sky_sand', 'rc_block0', 'rc_block1', 'rc_block2', 'rc_block3', 'rc_fence', 'rc_door1', 'rc_turf']}
    for g, names in rc.items(): groups[g] = [os.path.join(TEX, n + '.png') for n in names]
    halls = []
    for t in range(6):
        h = os.path.join(gr, f'TEX_HALL{t}.png'); halls.append(h)
        run(['convert', os.path.join(rd, f'TEX_HALL{t}.png'), '-alpha', 'off', '-filter', 'Box', '-resize', '64x64!', '-depth', '8', h])
    groups['RAY_BACK'] += halls
    scene_palettes.main(groups, BUILD, shaded=set(rc))

    def add(key, idx, w, h, kind, pal=''):
        data = open(idx, 'rb').read()
        assert len(data) == w * h, key
        atlas[key] = {'w': w, 'h': h, 'kind': kind, 'pal': pal, 'idx': os.path.relpath(idx, BUILD),
                      'sha': hashlib.sha1(data).hexdigest()}

    def one(k):
        g = group_of(k, zone_of)
        return k, g, quantise(os.path.join(gr, fname(k) + '.png'), k, W, H, 'all', 9, pal=os.path.join(BUILD, 'pals', g + '.txt'))
    with ThreadPoolExecutor(2) as ex:
        for k, g, idx in ex.map(one, views): add(k, idx, W, H, 'view', g)
    # raycaster walls, floors and ceilings: 64 x 64, and a sky
    for g in rc:
        for f in groups[g]:
            key = os.path.splitext(os.path.basename(f))[0].upper()
            w, h = (256, 64) if key == 'RC_SKY_SAND' else (64, 64)
            add(key, quantise(f, key, w, h, 'all', 4, pal=os.path.join(BUILD, 'pals', g + '.txt')), w, h, 'texture')
    # sprites: the raycaster scales them from 64 x 128; the watch is drawn at its own size
    for k, nm in (('0', 'SUNFLOWER'), ('1', 'RABBIT'), ('2', 'PALM'), ('3', 'PAGE'), ('5', 'DRIVER'),
                  ('5_1', 'DRIVER1'), ('5_2', 'DRIVER2'), ('5_3', 'DRIVER3')):
        key = 'SPR_' + nm
        add(key, quantise(os.path.join(rd, f'SPR{k}.png'), key, 64, 128, '06' if k[0] == '5' else 'all', 10, alpha=True), 64, 128, 'sprite')
    add('SPR_WATCH', quantise(os.path.join(rd, 'SPR4.png'), 'SPR_WATCH', 176, 132, '026', 10, alpha=True), 176, 132, 'sprite')
    # the figure, standing in the pre-rendered places, at the three distances gen_views.jl measured
    spr = {r['scale']: r for r in csv.DictReader(open(os.path.join(BUILD, 'sprites.csv')))}
    for scale, r in spr.items():
        sh = max(8, round(int(r['height_px']) * 2.0 / 1.98))          # the frame is 2 m tall
        sw = max(4, sh // 2)
        key = f'SPR_DRV_{scale}'
        add(key, quantise(os.path.join(rd, 'SPR5.png'), key, sw, sh, '06', 10, alpha=True), sw, sh, 'sprite')
        atlas[key].update({'foot_x': int(r['foot_x']), 'foot_y': int(r['foot_y'])})
    # variants identical to their base are dropped: VBA falls back to the base view
    dropped = 0
    for key in list(atlas):
        if '@' in key and key.split('@')[0] in atlas and atlas[key]['sha'] == atlas[key.split('@')[0]]['sha']:
            del atlas[key]; dropped += 1
    json.dump(atlas, open(os.path.join(BUILD, 'atlas.json'), 'w'), indent=0)
    print(f'    atlas: {len(atlas)} images ({dropped} invisible variants dropped)')


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--only'); ap.add_argument('--jobs', type=int, default=os.cpu_count() or 2)
    a = ap.parse_args()
    stages = {'models': stage_models, 'audio': stage_audio, 'textures': stage_textures, 'views': lambda: stage_views(a.jobs), 'gimp': stage_gimp, 'quantise': stage_quantise}
    for name, fn in stages.items():
        if (a.only and a.only != name) or (name == 'models' and not a.only):
            continue
        fn()
