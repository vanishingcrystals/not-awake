"""
Maps for the raycast places. Each has a grid of wall codes, a floor type per
column (0 normal, 1 none, 2 stone) and a list of sprites (kind, x, y).

BACK: 1 wallpaper, 2 damp wallpaper, 3 door to the Baths, 4 wall opened by the
password, 5 stars, 6 face, 7 face with open mouth, 8 plaque, 9 stone, 10 door home
SAND: 11-14 toy blocks, 15 fence, 16 blue door
"""
import random
from collections import deque

BACK_W, BACK_H = 64, 33


def _reach(g, start):
    seen = {start}; q = deque([start])
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            p = (x + dx, y + dy)
            if 0 <= p[0] < len(g[0]) and 0 <= p[1] < len(g) and g[p[1]][p[0]] == 0 and p not in seen:
                seen.add(p); q.append(p)
    return seen


def back():
    rnd = random.Random(1985)
    W, H = BACK_W, BACK_H
    g = [[0] * W for _ in range(H)]
    region = [0] * W
    # the yellow rooms, x 0..35: walls on a 6-cell grid, opened up at random
    for y in range(H):
        for x in range(36):
            if x in (0, 35) or y in (0, H - 1):
                g[y][x] = 1
    for gx in range(6, 35, 6):
        for y0 in range(0, H - 1, 6):
            if rnd.random() < 0.55:
                gap = rnd.randrange(1, 5)
                for y in range(y0, min(H - 1, y0 + 7)):
                    if not (y0 + gap <= y <= y0 + gap + 1):
                        g[y][gx] = 1
    for gy in range(6, H - 1, 6):
        for x0 in range(0, 35, 6):
            if rnd.random() < 0.55:
                gap = rnd.randrange(1, 5)
                for x in range(x0, min(35, x0 + 7)):
                    if not (x0 + gap <= x <= x0 + gap + 1):
                        g[gy][x] = 1
    for _ in range(14):                              # a few free-standing pillars
        x, y = rnd.randrange(2, 34), rnd.randrange(2, H - 2)
        if x % 6 and y % 6:
            g[y][x] = 1
    start = (3, 16)
    g[16][2] = g[16][3] = g[16][4] = 0
    # open walls until every room is connected
    for _ in range(200):
        r = _reach(g, start)
        cut = [(x, y) for y in range(1, H - 1) for x in range(1, 35) if g[y][x] == 0 and (x, y) not in r]
        if not cut:
            break
        x, y = cut[0]
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            wx, wy = x + dx, y + dy
            if 0 < wx < 35 and 0 < wy < H - 1 and g[wy][wx] == 1:
                g[wy][wx] = 0
                if len(_reach(g, start)) > len(r):
                    break
                g[wy][wx] = 1
        else:
            g[y][x] = 1
    # damp patches on a fifth of the walls
    for y in range(H):
        for x in range(36):
            if g[y][x] == 1 and rnd.random() < 0.2:
                g[y][x] = 2
    # the door to the Baths, on the south wall, far from the start
    r = _reach(g, start)
    for x in range(28, 4, -1):
        if (x, H - 2) in r:
            g[H - 1][x] = 3
            break
    # wall opened by the password, east side
    for y in (16, 15, 17, 14, 18, 13, 19):
        if (34, y) in r:
            g[y][35] = 4
            secret_y = y
            break
    # nothing, x 36..49: stars on every side of a zigzag bridge
    for y in range(H):
        for x in range(36, 50):
            g[y][x] = 5
            region[x] = 1
    pts = [(36, secret_y), (40, secret_y), (40, 9), (45, 9), (45, 23), (49, 23), (49, 16)]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        for x in range(min(x0, x1), max(x0, x1) + 1):
            for y in range(min(y0, y1), max(y0, y1) + 1):
                g[y][x] = 0
    # the gallery, x 50..63: faces and plaques in stone
    for x in range(50, W):
        region[x] = 2
        for y in range(H):
            g[y][x] = 9
    for y in range(10, 23):
        for x in range(51, 63):
            g[y][x] = 0
    g[16][50] = 0
    for y in range(9, 24):
        for x in (50, 63):
            if g[y][x] != 0:
                g[y][x] = rnd.choice([6, 6, 7, 8, 9])
    for x in range(50, 64):
        for y in (9, 23):
            g[y][x] = rnd.choice([6, 6, 7, 8, 9])
    for (x, y) in ((54, 13), (59, 13), (54, 19), (59, 19)):
        g[y][x] = 8
    g[16][63] = 10
    sprites = [('start', 3, 16), ('driver', 30, 4), ('palm', 9, 3), ('palm', 26, 28), ('page7', 57, 16)]
    return g, region, sprites


def sand():
    rnd = random.Random(1987)
    W, H = 28, 24
    g = [[0] * W for _ in range(H)]
    for y in range(H):
        for x in range(W):
            if x in (0, W - 1) or y in (0, H - 1):
                g[y][x] = 15
    g[0][14] = 16
    # toy blocks
    for (x, y, w, h) in ((4, 4, 2, 2), (20, 5, 2, 3), (6, 14, 3, 1), (18, 15, 1, 3), (11, 8, 1, 1),
                         (15, 8, 1, 1), (12, 8, 3, 0), (23, 18, 2, 2), (3, 19, 1, 2)):
        for yy in range(y, y + max(h, 1)):
            for xx in range(x, x + w):
                g[yy][xx] = 11 + rnd.randrange(4)
    sprites = [('start', 14, 20), ('page9', 21, 9), ('rabbit', 9, 6), ('rabbit', 24, 12),
               ('palm', 7, 18), ('palm', 22, 3)]
    for x in range(2, W - 2, 3):
        sprites.append(('sunflower', x, 1))
    sprites.append(('driver', 2, 2))
    return g, [0] * W, sprites
