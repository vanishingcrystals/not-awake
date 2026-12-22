"""
The 56-colour ramp palette: 7 ramps of 8 shades, index = ramp * 8 + shade.
Interpolated in OKLab between three anchor colours.
"""
import math, json, os

RAMPS = [
    # name,      dark anchor,      mid anchor (shade ~4), light anchor
    ('ASH',     (14, 11, 18),     (112, 104, 110),   (238, 232, 220)),
    ('SODIUM',  (22, 10, 12),     (214, 120, 44),    (255, 232, 170)),
    ('FLUOR',   (8, 16, 18),      (120, 160, 128),   (236, 250, 228)),
    ('ROSE',    (24, 6, 26),      (200, 70, 150),    (255, 212, 236)),
    ('INDIGO',  (6, 6, 30),       (72, 70, 178),     (204, 210, 255)),
    ('TEAL',    (4, 18, 26),      (34, 136, 140),    (200, 252, 238)),
    ('RUST',    (24, 2, 6),       (176, 22, 20),     (250, 196, 172)),   # red, for the robe
]


def _lin(c):
    c /= 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def _gam(c):
    c = max(0.0, min(1.0, c))
    c = 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055
    return int(round(c * 255))


def to_oklab(rgb):
    r, g, b = (_lin(x) for x in rgb)
    l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b
    m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b
    s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b
    l, m, s = (math.copysign(abs(v) ** (1 / 3), v) for v in (l, m, s))
    return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


def from_oklab(lab):
    L, a, b = lab
    l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
    return (_gam(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
            _gam(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
            _gam(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s))


def build():
    pal = []
    for name, d, m, l in RAMPS:
        D, M, Lt = to_oklab(d), to_oklab(m), to_oklab(l)
        for s in range(8):
            t = s / 7.0
            # piecewise through the mid anchor at t = 4/7, eased
            if t <= 4 / 7:
                u = t / (4 / 7); A, B = D, M
            else:
                u = (t - 4 / 7) / (3 / 7); A, B = M, Lt
            u = u * u * (3 - 2 * u) * 0.35 + u * 0.65
            lab = tuple(A[i] + (B[i] - A[i]) * u for i in range(3))
            pal.append((name, s, from_oklab(lab)))
    return pal


def write(outdir):
    pal = build()
    os.makedirs(outdir, exist_ok=True)
    with open(os.path.join(outdir, 'palette.txt'), 'w') as f:        # for Fortran / FreeBASIC
        for _, _, (r, g, b) in pal:
            f.write(f'{r} {g} {b}\n')
    with open(os.path.join(outdir, 'palette.json'), 'w') as f:
        json.dump([{'index': i, 'ramp': n, 'shade': s, 'rgb': c} for i, (n, s, c) in enumerate(pal)], f, indent=1)
    # GIMP palette
    with open(os.path.join(outdir, 'dream56.gpl'), 'w') as f:
        f.write('GIMP Palette\nName: NOT AWAKE dream56\nColumns: 8\n#\n')
        for i, (n, s, (r, g, b)) in enumerate(pal):
            f.write(f'{r:3d} {g:3d} {b:3d}\t{n}{s}\n')
    return pal


if __name__ == '__main__':
    import sys
    pal = write(sys.argv[1] if len(sys.argv) > 1 else '.')
    for i, (n, s, c) in enumerate(pal):
        print(i, n, s, c)
