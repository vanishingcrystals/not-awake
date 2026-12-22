#!/usr/bin/env python3
"""
Picks 104 colours for each group of pictures (weighted k-means in OKLab).
Writes build/pals/<GROUP>.txt and build/pals.json, which also lists the nearest
colour at seven darker levels, used for shading.
"""
import os, sys, json, numpy as np
from PIL import Image
K = 104
SHADES = [1, .84, .69, .55, .42, .30, .19, .09]


def lab(rgb):
    c = rgb / 255.0
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    m = np.cbrt(c @ np.array([[0.4122214708, 0.2119034982, 0.0883024619], [0.5363325363, 0.6806995451, 0.2817188376], [0.0514459929, 0.1073969566, 0.6299787005]]))
    return m @ np.array([[0.2104542553, 1.9779984951, 0.0259040371], [0.7936177850, -2.4285922050, 0.7827717662], [-0.0040720468, 0.4505937099, -0.8086757660]])


def nearest(p, c):
    return np.argmin(((p[:, None, :] - c[None, :, :]) ** 2).sum(2), axis=1)


def build(files, shaded=False):
    hist = {}
    for f, sh in [(f, s) for f in files for s in (SHADES if shaded else [1])]:
        im = Image.open(f).convert('RGB')
        a = (np.asarray(im if shaded else im.resize((160, 120), Image.BOX)).reshape(-1, 3) * sh).astype(np.uint8) >> 2
        v, n = np.unique(a[:, 0].astype(np.int32) << 12 | a[:, 1].astype(np.int32) << 6 | a[:, 2], return_counts=True)
        for k, c in zip(v.tolist(), n.tolist()): hist[k] = hist.get(k, 0) + c
    ks = np.array(sorted(hist)); w = np.sqrt(np.array([hist[k] for k in ks.tolist()], float))
    if len(ks) > 24000:
        o = np.argsort(-w)[:24000]; ks, w = ks[o], w[o]
    rgb = np.stack([ks >> 12, (ks >> 6) & 63, ks & 63], 1) * 4.0 + 2
    p = lab(rgb) * np.array([1.25, 1.0, 1.0])
    # farthest-point start, then k-means
    c = [p[np.argmin(p[:, 0])]]; d = ((p - c[0]) ** 2).sum(1)
    for _ in range(K - 1):
        i = np.argmax(d * np.sqrt(w)); c.append(p[i]); d = np.minimum(d, ((p - p[i]) ** 2).sum(1))
    c = np.array(c)
    for _ in range(24):
        q = nearest(p, c)
        for j in range(K):
            m = q == j
            if m.any(): c[j] = np.average(p[m], axis=0, weights=w[m])
    q = nearest(p, c)
    out = np.array([np.average(rgb[q == j], axis=0, weights=w[q == j]) if (q == j).any() else rgb[0] for j in range(K)])
    out = np.clip(np.rint(out), 0, 255).astype(int)
    out[0] = np.minimum(out[0], 6)                                   # always include black
    L = lab(out.astype(float))
    dk = [(nearest(lab(out * f), L) + 104).tolist() for f in SHADES[1:]]
    return out, dk


def main(groups, bdir, shaded=()):
    os.makedirs(os.path.join(bdir, 'pals'), exist_ok=True); js = {}
    for g, files in groups.items():
        rgb, dk = build(files, g in shaded)
        open(os.path.join(bdir, 'pals', g + '.txt'), 'w').write(''.join('%d %d %d\n' % tuple(r) for r in rgb))
        js[g] = {'rgb': rgb.tolist(), 'darker': dk}
        print(f'    {g}: {len(files)} pictures')
    json.dump(js, open(os.path.join(bdir, 'pals.json'), 'w'))
