#!/usr/bin/env python3
"""
Builds NOT_AWAKE.xlsm: manual, data sheets and the VBA project.

usage: build_workbook.py [--test] [--out FILE]
--test uses modAPI_LO instead of modAPI, for LibreOffice
"""
import os, sys, json, csv, base64, tomllib, argparse
import xlsxwriter
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from vbaproject import build_vba_project
import text_bank, maps

ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
BUILD = os.path.join(ROOT, 'build')
VBA = os.path.join(ROOT, 'src', 'vba')
SCR_W, SCR_H, FB_TOP, FB_LEFT = 192, 144, 2, 2          # the screen when it's made of cells; 1-based, as in VBA

STD_MODULES = ['modGlobals', 'modAPI', 'modFrame', 'modUI', 'modAudio', 'modText', 'modWorld',
               'modStair', 'modCar', 'modRay', 'modPara', 'modDream', 'modMain', 'modSelfTest']
SHEETS = [  # (name, codename, visible)
    ('MANUAL', 'shManual', True), ('SCREEN', 'shScreen', True), ('JOURNAL', 'shJournal', True),
    ('CHART', 'shChart', True), ('ATLAS', 'shAtlas', False), ('WORLD', 'shWorld', False),
    ('ZONES', 'shZones', False), ('PAGES', 'shPages', False), ('OVERLAYS', 'shOverlays', False),
    ('SPRITES', 'shSprites', False), ('PALETTE', 'shPalette', False), ('PALS', 'shPals', False), ('FONT', 'shFont', False),
    ('TEXT', 'shText', False), ('MAP_BACK', 'shMapBack', False), ('MAP_SAND', 'shMapSand', False),
    ('AUDIO', 'shAudio', False), ('SAVE', 'shSave', False),
]


def read_module(name, test):
    fn = 'modAPI_LO.bas' if (name == 'modAPI' and test) else name + '.bas'
    txt = open(os.path.join(VBA, fn), encoding='ascii').read()
    return '\n'.join(l for l in txt.splitlines() if not l.startswith('Attribute ')) + '\n'


def na_font():
    f = {}
    for r in csv.DictReader(open(os.path.join(BUILD, 'font.csv'))):
        if r['face'] == 'NA':
            f[int(r['code'])] = (int(r['width']), [int(r['r%d' % i]) for i in range(9)])
    f.setdefault(32, (3, [0] * 9))
    return f


def na_text(draw, x, y, s, fill, font, scale):
    """the game's own face, drawn at a scale, for the diagrams in the manual"""
    for ch in s:
        w, rows = font.get(ord(ch), font[63])
        for ry, m in enumerate(rows):
            for cx in range(w):
                if m & (1 << (w - 1 - cx)):
                    draw.rectangle([x + cx * scale, y + ry * scale, x + (cx + 1) * scale - 1, y + (ry + 1) * scale - 1], fill=fill)
        x += (w + 1) * scale
    return x


def na_width(s, font, scale):
    return (sum(font.get(ord(c), font[63])[0] + 1 for c in s) - 1) * scale


def keyboard_diagram(path, font):
    """the keys, with leader lines to what they do"""
    W, H = 900, 380
    im = Image.new('RGB', (W, H), 'white'); d = ImageDraw.Draw(im)
    S = 2
    def key(x, y, w, h, label):
        d.rounded_rectangle([x, y, x + w, y + h], radius=6, outline='black', width=2, fill='#F2F0EA')
        d.rounded_rectangle([x + 5, y + 4, x + w - 5, y + h - 8], radius=4, outline='#9A968C', width=1)
        tw = na_width(label, font, S)
        na_text(d, x + (w - tw) // 2, y + (h - 18 * 1) // 2 - 4, label, 'black', font, S)
        return (x + w // 2, y, x + w // 2, y + h)
    def leader(pt, tx, ty, text, right=True):
        x, y = pt
        d.line([x, y, tx, ty], fill='black', width=1)
        d.ellipse([x - 3, y - 3, x + 3, y + 3], fill='black')
        if right:
            na_text(d, tx + 6, ty - 9, text, 'black', font, S)
        else:
            na_text(d, tx - 6 - na_width(text, font, S), ty - 9, text, 'black', font, S)
    k = 54
    # ESC, R, Z, SPACE, ENTER, F2
    key(40, 40, k, k, 'Esc'); key(140, 40, k, k, 'F2')
    key(70, 150, k, k, 'W'); key(16, 206, k, k, 'A'); key(70, 206, k, k, 'S'); key(124, 206, k, k, 'D')
    key(200, 150, k, k, 'R')
    key(200, 290, 300, k, 'SPACE'); key(260, 206, k, k, 'Z')
    key(560, 140, 80, 2 * k + 4, 'Enter')
    key(700, 150, k, k, '^'); key(646, 206, k, k, '<'); key(700, 206, k, k, 'v'); key(754, 206, k, k, '>')
    leader((67, 40), 67, 16, 'menu / pause', True)
    leader((167, 40), 230, 16, 'screen mode', True)
    leader((227, 150), 330, 120, 'look at your watch', True)
    leader((350, 344), 350, 368, 'look closer, take, choose, breathe', True)
    leader((600, 140), 600, 84, 'same as SPACE', True)
    leader((727, 150), 727, 118, 'walk', True)
    leader((794, 260), 794, 322, 'turn', True)
    leader((713, 260), 713, 346, 'turn round', True)
    leader((43, 260), 43, 300, 'or WASD', True)
    im.save(path)


def main():
    ap = argparse.ArgumentParser(); ap.add_argument('--test', action='store_true'); ap.add_argument('--out')
    a = ap.parse_args()
    out = a.out or (os.path.join(BUILD, 'test', 'NOT_AWAKE_lo.xlsm') if a.test else os.path.join(ROOT, 'dist', 'NOT_AWAKE.xlsm'))
    os.makedirs(os.path.dirname(out), exist_ok=True)

    world = tomllib.load(open(os.path.join(ROOT, 'src', 'world', 'world.toml'), 'rb'))
    atlas = json.load(open(os.path.join(BUILD, 'atlas.json')))
    pal = json.load(open(os.path.join(ROOT, 'assets', 'palette', 'palette.json')))
    hexc = ['#%02X%02X%02X' % tuple(p['rgb']) for p in pal]
    font = na_font()

    # VBA project
    modules = [('ThisWorkbook', 'workbook', open(os.path.join(VBA, 'ThisWorkbook.cls')).read())]
    for nm, code, _ in SHEETS:
        modules.append((code, 'sheet', "Option Explicit\n"))
    for m in STD_MODULES:
        modules.append((m, 'std', read_module(m, a.test)))
    binpath = os.path.join(BUILD, 'vbaProject_test.bin' if a.test else 'vbaProject.bin')
    open(binpath, 'wb').write(build_vba_project(modules))

    wb = xlsxwriter.Workbook(out, {'strings_to_numbers': False, 'strings_to_formulas': False})
    wb.set_vba_name('ThisWorkbook')
    wb.add_vba_project(binpath)
    wb.set_properties({'title': 'NOT AWAKE', 'subject': 'A walking simulator in a worksheet',
                       'comments': 'Press PLAY on the MANUAL sheet.'})
    ws = {}
    for nm, code, vis in SHEETS:
        ws[nm] = wb.add_worksheet(nm)
        ws[nm].set_vba_name(code)
    F = lambda **k: wb.add_format(k)
    black = '#000000'

    # SCREEN
    d = ws['SCREEN']
    d.hide_gridlines(2)
    d.set_column(0, 0, 2.0, F(bg_color=black))
    d.set_column(FB_LEFT - 1, FB_LEFT - 1 + SCR_W - 1, 0.5)
    d.set_column(FB_LEFT - 1 + SCR_W, FB_LEFT + SCR_W + 30, 2.0, F(bg_color=black))
    d.set_row(0, 9, F(bg_color=black))
    for r in range(FB_TOP - 1, FB_TOP - 1 + SCR_H):
        d.set_row(r, 4.5)
    for r in range(FB_TOP - 1 + SCR_H, FB_TOP + SCR_H + 40):
        d.set_row(r, 9, F(bg_color=black))
    fb_fmt = F(num_format=';;;', font_size=1, bg_color=black)
    # the title in the 56 ramp colours: nearest, no dither, from the finished picture
    ti = Image.open(os.path.join(BUILD, 'preview', 'TITLE.png')).convert('RGB').resize((SCR_W, SCR_H), Image.BOX)
    rgbs = [tuple(p['rgb']) for p in pal]; memo = {}
    def near(c):
        if c not in memo:
            memo[c] = min(range(56), key=lambda k: 3 * (c[0] - rgbs[k][0]) ** 2 + 5 * (c[1] - rgbs[k][1]) ** 2 + 2 * (c[2] - rgbs[k][2]) ** 2)
        return memo[c]
    title = bytearray(near(c) for c in ti.getdata())
    # message shown when macros are off
    msg = 'Enable macros, then press PLAY'
    x0 = (SCR_W - (sum(font.get(ord(c), font[63])[0] + 1 for c in msg) - 1)) // 2
    for pass_, col in ((1, 0), (0, 7)):
        x = x0
        for ch in msg:
            w, rows = font.get(ord(ch), font[63])
            for ry, m in enumerate(rows):
                for cx in range(w):
                    if m & (1 << (w - 1 - cx)):
                        px_, py_ = x + cx + pass_, 120 + ry + pass_
                        if 0 <= px_ < SCR_W and 0 <= py_ < SCR_H:
                            title[py_ * SCR_W + px_] = col
            x += w + 1
    for y in range(SCR_H):
        for x in range(SCR_W):
            d.write_number(FB_TOP - 1 + y, FB_LEFT - 1 + x, title[y * SCR_W + x], fb_fmt)
    rng = xlsxwriter.utility.xl_range(FB_TOP - 1, FB_LEFT - 1, FB_TOP - 1 + SCR_H - 1, FB_LEFT - 1 + SCR_W - 1)
    for k in range(56):
        d.conditional_format(rng, {'type': 'cell', 'criteria': '==', 'value': k,
                                   'format': wb.add_format({'bg_color': hexc[k], 'font_color': hexc[k]})})
    d.set_zoom(100)

    # MANUAL
    write_manual(wb, ws['MANUAL'], F, world, font)

    # JOURNAL
    j = ws['JOURNAL']
    j.hide_gridlines(2)
    j.write('A1', 'Dream journal', F(font_name='Times New Roman', font_size=18, italic=True))
    j.write('A2', 'One line for every night, written in the morning.', F(font_name='Arial', font_size=9, font_color='#555555'))
    hdr = F(font_name='Arial', font_size=9, bold=True, bottom=1)
    for i, t in enumerate(['Night', 'Woke (real time)', 'Dream clock', 'Places', 'Static / dynamic', 'Downer / upper',
                           'Most lucid', "Dad's pages", 'How it ended', 'Entry']):
        j.write(2, i, t, hdr)
    j.set_column('A:A', 6); j.set_column('B:B', 16, F(num_format='d mmm yyyy hh:mm', font_name='Arial', font_size=9))
    j.set_column('C:C', 10); j.set_column('D:D', 34, F(font_name='Arial', font_size=9, text_wrap=True, valign='top'))
    j.set_column('E:H', 11); j.set_column('I:I', 18)
    j.set_column('J:J', 100, F(text_wrap=True, valign='top', font_name='Times New Roman', italic=True, font_size=11))
    j.freeze_panes(3, 0)

    # CHART
    c = ws['CHART']
    c.hide_gridlines(2)
    c.write('B1', 'Dream chart', F(font_name='Times New Roman', font_size=18, italic=True))
    c.write('B2', 'Each night is a point. Up is upper, down is downer; right is dynamic, left is static.',
            F(font_name='Arial', font_size=9, font_color='#555555'))
    ch = wb.add_chart({'type': 'scatter'})
    ch.add_series({'name': 'nights', 'categories': "='JOURNAL'!$E$4:$E$400", 'values': "='JOURNAL'!$F$4:$F$400",
                   'marker': {'type': 'circle', 'size': 8, 'fill': {'color': '#000000'}, 'border': {'color': '#000000'}}})
    axis = lambda nm: {'name': nm, 'min': -9, 'max': 9, 'major_unit': 3, 'crossing': 0,
                       'major_gridlines': {'visible': True, 'line': {'color': '#D8D4CC', 'dash_type': 'dash'}},
                       'num_font': {'color': '#777777', 'size': 8}, 'name_font': {'size': 9, 'bold': False},
                       'line': {'color': '#000000'}, 'label_position': 'low'}
    ch.set_x_axis(axis('static  -  dynamic'))
    ch.set_y_axis(axis('downer  -  upper'))
    ch.set_legend({'none': True})
    ch.set_chartarea({'border': {'none': True}})
    ch.set_size({'width': 620, 'height': 560})
    c.insert_chart('B4', ch)

    # data sheets
    A = ws['ATLAS']
    for i, t in enumerate(['key', 'w', 'h', 'colours', 'pixels: with colours named, two to a character (low byte first); without, one, chr(256 + colour), 255 clear']):
        A.write(0, i, t)
    row = 1
    for k_, v in atlas.items():
        data = open(os.path.join(BUILD, v['idx']), 'rb').read()
        A.write_string(row, 0, k_); A.write_number(row, 1, v['w']); A.write_number(row, 2, v['h'])
        if v['pal']:
            assert min(data) >= 32 and max(data) < 0xD0, k_
            s = data.decode('utf-16-le'); half = len(s) // 2
            A.write_string(row, 3, v['pal']); A.write_string(row, 4, s[:half]); A.write_string(row, 5, s[half:])
        else:
            s = ''.join(chr(256 + c) for c in data)
            assert len(s) <= 32767, k_
            A.write_string(row, 4, s)
        row += 1
    A.set_column('E:F', 60)

    PL = ws['PALS']
    for i, (g, p) in enumerate(json.load(open(os.path.join(BUILD, 'pals.json'))).items()):
        PL.write_string(i, 0, g)
        for k in range(104):
            r_, g_, b_ = p['rgb'][k]
            PL.write_number(i, 1 + k, r_ * 65536 + g_ * 256 + b_)
            for n in range(7):
                PL.write_number(i, 105 + n * 104 + k, p['darker'][n][k])

    W = ws['WORLD']
    for i, t in enumerate(['id', 'zone', 'x', 'z', 'N', 'E', 'S', 'W', 'moodUD', 'moodSD', 'textN', 'textE', 'textS', 'textW']):
        W.write(0, i, t)
    for i, n in enumerate(world['node'], start=1):
        vals = [n['id'], n['zone'], n['pos'][0], n['pos'][1]] + [n['exits'].get(dd, '') for dd in 'NESW'] + \
               [n['mood'][0], n['mood'][1]] + [n['text'].get(dd, '') for dd in 'NESW']
        for jx, v in enumerate(vals):
            (W.write_string if isinstance(v, str) else W.write_number)(i, jx, v)
    Z = ws['ZONES']
    for i, t in enumerate(['id', 'name', 'link_chance', 'ambient', 'music']):
        Z.write(0, i, t)
    for i, z in enumerate(world['zone'], start=1):
        for jx, v in enumerate([z['id'], z['name'], z['link_chance'], z['ambient'], z.get('music', '')]):
            (Z.write_string if isinstance(v, str) else Z.write_number)(i, jx, v)
    PG = ws['PAGES']
    for i, t in enumerate(['n', 'view', 'text']):
        PG.write(0, i, t)
    for i, p in enumerate(sorted(world['page'], key=lambda p: p['n']), start=1):
        PG.write_number(i, 0, p['n']); PG.write_string(i, 1, p['view']); PG.write_string(i, 2, p['text'].strip())

    O = ws['OVERLAYS']
    for i, rr in enumerate(csv.reader(open(os.path.join(BUILD, 'overlays.csv')))):
        for jx, v in enumerate(rr):
            O.write_string(i, jx, v)

    S = ws['SPRITES']
    for i, t in enumerate(['scale', 'w', 'h', 'foot_x', 'foot_y']):
        S.write(0, i, t)
    for i, sc in enumerate(['far', 'mid', 'near'], start=1):
        v = atlas['SPR_DRV_' + sc]
        S.write(i, 0, sc); S.write(i, 1, v['w']); S.write(i, 2, v['h']); S.write(i, 3, v['foot_x']); S.write(i, 4, v['foot_y'])

    P = ws['PALETTE']
    for i, t in enumerate(['index', 'r', 'g', 'b', 'ramp', 'shade', 'swatch']):
        P.write(0, i, t)
    for p in pal:
        rr = p['index'] + 1
        P.write(rr, 0, p['index']); P.write(rr, 1, p['rgb'][0]); P.write(rr, 2, p['rgb'][1]); P.write(rr, 3, p['rgb'][2])
        P.write(rr, 4, p['ramp']); P.write(rr, 5, p['shade']); P.write_blank(rr, 6, None, F(bg_color=hexc[p['index']]))

    FN = ws['FONT']
    for i, rr in enumerate(csv.reader(open(os.path.join(BUILD, 'font.csv')))):
        for jx, v in enumerate(rr):
            if i > 0 and jx >= 1:
                FN.write_number(i, jx, int(v))
            else:
                FN.write_string(i, jx, v)

    T = ws['TEXT']
    T.write(0, 0, 'key'); T.write(0, 1, 'line')
    for i, (k_, line) in enumerate(text_bank.rows(), start=1):
        T.write_string(i, 0, k_); T.write_string(i, 1, line)
    T.set_column('B:B', 120)

    for sheet, (g, region, sprites) in (('MAP_BACK', maps.back()), ('MAP_SAND', maps.sand())):
        M = ws[sheet]
        MH, MW = len(g), len(g[0])
        M.write_number(0, 0, MW); M.write_number(0, 1, MH)
        colours = {0: '#F4F0E4', 1: '#C8B060', 2: '#A89048', 3: '#704830', 4: '#E05040', 5: '#101020', 6: '#9A8C80',
                   7: '#B07060', 8: '#B08838', 9: '#6A625A', 10: '#40A060', 11: '#D03030', 12: '#3060D0', 13: '#E8C020',
                   14: '#30A040', 15: '#E8A0C0', 16: '#2040C0'}
        mf = {v: F(bg_color=col, align='center', font_size=7) for v, col in colours.items()}
        for y, line in enumerate(g):
            for x, v in enumerate(line):
                M.write_number(1 + y, x, v, mf[v])
        for x, v in enumerate(region):
            M.write_number(1 + MH, x, v)
        M.write_string(2 + MH, 0, 'sprites')
        for i, (kind, x, y) in enumerate(sprites, start=1):
            M.write_string(2 + MH + i, 0, kind); M.write_number(2 + MH + i, 1, x); M.write_number(2 + MH + i, 2, y)
        M.set_column(0, MW - 1, 2.6)

    AU = ws['AUDIO']
    for i, t in enumerate(['name', 'bytes', 'rate', 'base64 ->']):
        AU.write(0, i, t)
    adir = os.path.join(ROOT, 'assets', 'audio')
    for i, fn in enumerate(sorted(f for f in os.listdir(adir) if f.endswith('.wav')), start=1):
        raw = open(os.path.join(adir, fn), 'rb').read()
        b = base64.b64encode(raw).decode('ascii')
        AU.write_string(i, 0, fn[:-4]); AU.write_number(i, 1, len(raw))
        AU.write_number(i, 2, int.from_bytes(raw[24:28], 'little'))
        for jx in range(0, len(b), 32000):
            AU.write_string(i, 3 + jx // 32000, b[jx:jx + 32000])

    SV = ws['SAVE']
    for i, (t, v) in enumerate([('night', 0), ('lucidity', 0), ('pages (bits)', 0), ('stairs done', 0), ('stairs best', 0),
                                ('ended', 0), ('last quadrant', ''), ('driver', 0), ('places seen', ''), ('music', 1),
                                ('', ''), ('screen', 'FULL')]):
        SV.write(i, 0, t)
        (SV.write_string if isinstance(v, str) else SV.write_number)(i, 1, v)

    for nm, code, vis in SHEETS:
        if not vis:
            ws[nm].hide()
    ws['MANUAL'].activate()
    wb.close()
    print('wrote', out, os.path.getsize(out) // 1024, 'KB')


# the manual
def write_manual(wb, m, F, world, font):
    """The booklet. Sections in the order the boxed games used: warning, getting
    started, controls, story, the title screen, how to play, places, options,
    hints, credits, and what to do if it won't start."""
    ART = os.path.join(BUILD, 'manual'); os.makedirs(ART, exist_ok=True)
    m.hide_gridlines(2)
    m.set_column('A:A', 4); m.set_column('B:B', 24); m.set_column('C:C', 62); m.set_column('D:D', 4)
    paper = '#FFFFFF'
    H1 = F(font_name='Arial Narrow', font_size=15, bold=True, font_color='#FFFFFF', bg_color='#1A1A1A', valign='vcenter', indent=1)
    H2 = F(font_name='Arial', font_size=10, bold=True, top=1, valign='bottom')
    BODY = F(font_name='Arial', font_size=10, text_wrap=True, valign='top')
    KEY = F(font_name='Arial', font_size=10, bold=True, valign='top', text_wrap=True)
    SMALL = F(font_name='Arial', font_size=8, text_wrap=True, valign='top', font_color='#444444')
    STORY = F(font_name='Times New Roman', font_size=12, italic=True, text_wrap=True, valign='top')
    WARN = F(font_name='Arial', font_size=9, text_wrap=True, valign='top', border=1, border_color='#000000')
    WARNH = F(font_name='Arial Black', font_size=11, align='center', valign='vcenter', border=1)
    r = [0]

    def row(h=15):
        m.set_row(r[0], h); r[0] += 1

    def gap(h=10):
        row(h)

    def head(t):
        gap(18)
        m.merge_range(r[0], 1, r[0], 2, t, H1); row(24); gap(6)

    def sub(t):
        m.merge_range(r[0], 1, r[0], 2, t, H2); row(20)

    def para(t, fmt=BODY, h=None):
        lines = max(1, int(len(t) / 92) + 1 + t.count('\n'))
        m.merge_range(r[0], 1, r[0], 2, t, fmt); row(h or 14 * lines + 4)

    def pair(k_, v_):
        lines = max(1, int(len(v_) / 64) + 1)
        m.write(r[0], 1, k_, KEY); m.write(r[0], 2, v_, BODY); row(14 * lines + 4)

    def picture(path, scale, h_rows, caption=None):
        m.insert_image(r[0], 1, path, {'x_scale': scale, 'y_scale': scale, 'x_offset': 2, 'y_offset': 4, 'object_position': 3})
        for _ in range(h_rows):
            row(15)
        if caption:
            m.merge_range(r[0], 1, r[0], 2, caption, SMALL); row(14)

    # cover
    cover = os.path.join(ART, 'cover.png')
    Image.open(os.path.join(BUILD, 'preview', 'TITLE.png')).resize((640, 480), Image.NEAREST).save(cover)
    gap(14)
    m.insert_image(r[0], 1, cover, {'x_scale': 1, 'y_scale': 1, 'object_position': 3})
    for _ in range(33):
        row(15)
    m.insert_button(r[0], 1, {'macro': 'NA_Play', 'caption': 'PLAY', 'width': 170, 'height': 40})
    m.insert_button(r[0], 2, {'macro': 'NA_PlayStepMode', 'caption': 'PLAY (STEP MODE)', 'width': 170, 'height': 40, 'x_offset': 20})
    row(44)
    para('Enable macros first (see GETTING STARTED). Ctrl+Shift+N also starts the game.', SMALL)

    # warning
    gap(16)
    m.merge_range(r[0], 1, r[0], 2, 'WARNING: READ BEFORE PLAYING', WARNH); row(24)
    m.merge_range(r[0], 1, r[0], 2,
                  'A small number of people can have a seizure when they see certain kinds of flashing light or '
                  'pattern, including on a computer screen, even if they have never had one before. This game flashes, '
                  'and some of its pictures are dark and then suddenly bright. If you, or anyone in your family, has '
                  'epilepsy, ask a doctor before you play. Stop playing straight away and see a doctor if you have '
                  'dizziness, blurred eyesight, twitching of the eyes or muscles, any movement you can\'t control, '
                  'confusion, or if you black out.\n\n'
                  'Play in a lit room, sit well back from the screen, and take a break every hour.', WARN)
    row(132)

    # getting started
    head('GETTING STARTED')
    para('NOT AWAKE is a game that runs inside a Microsoft Excel workbook. Everything it needs is in this one file: '
         'the pictures are on hidden sheets, the sounds are written into cells, and the program is the workbook\'s macros.')
    sub('1.  Unblock the file')
    para('Windows marks files that come from the internet. Right-click NOT_AWAKE.xlsm, choose Properties, tick Unblock '
         'at the bottom of the General tab, and click OK. If you skip this, Excel won\'t let the macros run at all.')
    sub('2.  Enable macros')
    para('Open the workbook. If a yellow bar says macros have been disabled, click Enable Content.')
    sub('3.  Press PLAY')
    para('Press PLAY at the top of this sheet. The game opens in a window of its own that covers the screen. The '
         'first time, it takes a few seconds to unpack the sound.')
    sub('To stop')
    para('Press Esc and choose QUIT GAME, or press Alt+F4. Excel is put back the way it was, and you\'ll be asked whether to save '
         'the workbook. Save it if you want to keep your journal and Dad\'s pages.')
    sub('What you need')
    pair('Excel', 'Microsoft Excel 2010 or later for Windows, 32- or 64-bit.')
    pair('Mac', 'Excel for Mac runs the game in step mode (one key press, one step), without sound.')
    pair('Keyboard', 'Required. The mouse isn\'t used.')
    pair('Sound', 'Headphones are best.')

    # controls
    head('CONTROLS')
    kb = os.path.join(ART, 'keys.png'); keyboard_diagram(kb, font)
    picture(kb, 0.62, 16)
    pair('Up arrow / W', 'Walk forward. Hold it to keep walking.')
    pair('Left, Right / A, D', 'Turn. In the open places, turn smoothly.')
    pair('Down arrow / S', 'Turn round. In the open places, step back.')
    pair('SPACE, Enter or Z', 'Look closer at whatever is in front of you. Also picks things up, chooses in menus, and breathes during paralysis.')
    pair('R', 'Look at your watch, look away, look again.')
    pair('Esc', 'Pause. From the pause menu you can read the pages you\'ve found, or quit.')
    pair('F2', 'Switch screen mode (see OPTIONS).')
    para('In step mode (the PLAY (STEP MODE) button), every key press is one step or one turn. Use it if the '
         'normal mode is too fast for your computer, or on a Mac.', SMALL)

    # prologue
    head('PROLOGUE')
    para('You live in Flat 3C, across the yard from what used to be your dad\'s filling station.\n\n'
         'In October 1985 somebody in a red coat with the hood up left a grey Panther De Ville on the forecourt. '
         'They asked for the key to the toilet, walked off up the road and never came back. Dad put the car in his shed '
         'and kept it there for eighteen years. He told you not to sell it, and not to sit in it for long.\n\n'
         'He died this spring. You haven\'t slept properly since. You have odd dreams, and some nights you wake up and '
         'can\'t move, and there\'s somebody in a red hood standing in the doorway.\n\n'
         'Dad kept notes about the car. There are nine pages, and you keep finding them in the dreams.', STORY, 190)

    # starting the game
    head('STARTING THE GAME')
    para('Press PLAY. At the title, use Up and Down to choose, and SPACE or Enter to confirm.')
    pair('NEW GAME', 'Starts from the first night. Anything saved before is forgotten, including the journal.')
    pair('CONTINUE', 'Goes on to the next night. Shown once you have played.')
    pair('OPTIONS', 'Screen mode and music. See OPTIONS.')
    pair('QUIT', 'Closes the game.')

    # playing
    head('PLAYING THE GAME')
    shots = os.path.join(BUILD, 'shots')
    if not os.path.isdir(shots): shots = os.path.join(ROOT, 'screens')
    def shot(name, cap):
        p = os.path.join(shots, name + '.png')
        if os.path.exists(p):
            big = os.path.join(ART, 'shot_' + name + '.png')       # scaled here, pixel for pixel, so Excel doesn't smooth it
            Image.open(p).resize((480, 360), Image.BOX).save(big)
            picture(big, 1.0, 25, cap)
    sub('Each night')
    para('Each game session is one or more nights. A night starts a bit after 11 pm on your watch and ends when you '
         'wake up, when the figure catches you, or when the alarm goes at 5:40. What happened is written in the '
         'JOURNAL sheet.')
    sub('Walking about')
    para('Most places are a set of fixed views. Walk forward to go to the next one and turn to look round. '
         'Press SPACE to look at what\'s in front of you. If you walk into a wall you\'ll sometimes end up in '
         'another place.')
    shot('walk', 'Pressing SPACE in the hall.')
    para('The back of the house and the sandpit are ordinary 3D. Hold the arrows to move and turn.')
    shot('back', 'The back of the house.')
    sub('Your watch')
    para('Press R to check the time twice. If the two times are different you\'re dreaming, and knowing that raises '
         'your lucidity. With enough of it you can use the car, get rid of the figure, and turn your head during '
         'paralysis. The same time twice doesn\'t always mean you\'re awake.')
    sub('The stairwell')
    para('The stairs in your block go down from the 7th floor to G. Every landing should look the same. If it does, '
         'go down. If anything on it is different, go back up, which still counts as a floor. A wrong choice '
         'puts you back on 7. The door at G opens onto the yard.')
    shot('stairnum', 'The floor number is painted under the window.')
    sub('The car')
    para('The car does nothing unless you\'re lucid. Then it takes you to any place you\'ve already been. Now and '
         'then the shed fills with purple light, which Dad called a lightquake. Getting in while that\'s happening '
         'takes you somewhere at random.')
    sub("Dad's pages")
    para('There are nine pages in different places. Press SPACE to pick one up. You can read them again from the '
         'pause menu.')
    shot('page', 'One of Dad\'s pages.')
    sub('The figure in the red hood')
    para('Somebody in a red hooded coat sometimes turns up in the distance. The sound turns to static as it gets '
         'closer. Turn away and it goes. If you walk into it the night ends, unless you\'re lucid enough to make '
         'it disappear.')
    sub('After half past four')
    para('At 4:30 the colours and the music change. There\'s about an hour of the night left.')
    sub("When you can't move")
    para('Near morning you may wake up unable to move. This is based on sleep paralysis, which is common and '
         'usually harmless in real life. To get through it, watch the bar at the top of the screen and press SPACE '
         'when the mark is between the two lines. After a few good breaths an arrow comes up. Press the same '
         'arrow key to move a finger or a toe. Do that enough times and you wake up. Mistakes bring the figure closer.')
    sub('Waking up')
    para('Some mornings are still part of the dream. Look round the room and check your watch before you get out of bed.')
    sub('The journal and the chart')
    para('The JOURNAL sheet gets an entry for each night. The CHART sheet plots the nights from upper to downer and '
         'from static to dynamic, and the last point decides where the next night starts.')
    sub('Saving')
    para('Nights, pages and settings are stored in the workbook, so they\'re only kept if you save it. The game '
         'asks when you quit.')

    # places
    head('THE PLACES')
    for z in world['zone']:
        if z['id'] in ('NULL',):
            continue
        blurb = {
            'FLAT': 'Your room, the hall, the kitchen and the bathroom.',
            'STAIR': 'Seven floors, down to the yard.',
            'SHED': 'Dad\'s shed, where the car is.',
            'FRONT': 'A house from the seventies, at four in the afternoon.',
            'BACK': 'A maze of yellow rooms.',
            'POOL': 'Indoor swimming pools.',
            'AERO': 'Grass, bubbles and a glass dome.',
            'CITY': 'A few streets in thick fog.',
            'MALL': 'The shopping centre in Kasumi-cho.',
            'DIV': 'A tiled path in the sky.',
            'VAL': 'A garden with hedges, at dusk.',
            'SAND': 'A very big sandpit.',
        }.get(z['id'], '')
        pair(z['name'], blurb)

    # options
    head('OPTIONS')
    pair('SCREEN', 'FULL SCREEN covers the monitor Excel is on. OVER THE SHEET fits the picture over the worksheet and '
                   'leaves the rest of Excel showing. CELLS draws the game in the cells of the SCREEN sheet, one cell '
                   'to a pixel. It is much slower. F2 switches between the three.')
    pair('MUSIC', 'Turns the music off. The sounds of each place stay on.')

    # hints
    head('HINTS')
    for t in ['Press SPACE in every direction when you get somewhere new.',
              'Check your watch a few times early in the night.',
              'On the stairs, turn all the way round before you choose.',
              'Read Dad\'s page from 1 January 1993, then try typing in the yellow rooms.',
              'If you hear static, turn round.']:
        para('-  ' + t)

    # credits
    head('CREDITS')
    for k_, v_ in [('Places', 'Modelled and rendered in POV-Ray 3.7'),
                   ('The red cloth', 'Simulated in Blender 5.3'),
                   ('Furniture, ornaments', 'Poly Haven (polyhaven.com), public domain'),
                   ('Dummies, faces', 'Human Base Meshes by Blender Studio and contributors, public domain'),
                   ('Textures', 'Painted in FreeBASIC and ImageMagick; some from Poly Haven photographs'),
                   ('The car', 'After the Panther De Ville, built at Weybridge, 1974-85'),
                   ('Pictures', 'ImageMagick and GIMP; colour reduction in Fortran'),
                   ('Sound and music', 'Synthesised in Fortran'),
                   ('Main theme', '"Westwinds"'),
                   ('World layout', 'Julia and Python'),
                   ('Type', 'NA, a bitmap font made for this game'),
                   ('Engine', 'Visual Basic for Applications'),
                   ('Thanks', 'The team who hid the Hall of Tortured Souls in Excel 95; DVZ_Tech_1, for showing '
                              'that a game could run on a worksheet')]:
        pair(k_, v_)

    # if it won't start
    head("IF IT WON'T START")
    for t in ['(i)  Nothing happens when you press PLAY: macros are off. See GETTING STARTED, steps 1 and 2.',
              '(ii)  "Cannot run the macro": the file is still blocked. Close Excel, unblock the file, open it again.',
              '(iii)  The screen stays black: press F2 to change the way it draws. If that does nothing, press Alt+F4, then use PLAY (STEP MODE).',
              '(iv)  It\'s slow: make sure OPTIONS > SCREEN isn\'t set to CELLS, and close other workbooks.',
              '(v)  No sound: the game writes its sounds to your TEMP folder the first time. Check you have a '
              'little disk space free. On a Mac there is no sound.',
              '(vi)  A box says NOT AWAKE had to stop: the words in brackets say where it was. Please include them if you report it.']:
        para(t)
    gap(20)
    para('The macros are also in src/vba as plain text.', SMALL)
    m.set_landscape(); m.fit_to_pages(1, 0); m.set_paper(9)


if __name__ == '__main__':
    main()
