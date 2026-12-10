# the drop's rock spikes (kb/design.txt The drop's crack, pick b): 3 levels x 3 sizes x 3 rise
# frames, each a 16x32 cell, into assets/sheet.png at tiles 199,0 (9 x 6); the png is the
# source after this (a redraw by hand keeps working): rerun only to start over
import sys
from PIL import Image

PAL = {
    'ink': (10, 8, 13), 'wine': (77, 37, 54), 'navy': (55, 52, 97), 'rust': (158, 82, 82),
    'sand': (255, 199, 110), 'blue': (72, 84, 168), 'sky': (113, 153, 217),
    'snow': (223, 233, 245), 'orange': (242, 130, 92),
}
LEVELS = [
    dict(lit='sand', face='rust', dark='wine', gleam='snow', crumb=('rust', 'wine')),
    dict(lit='sky', face='blue', dark='navy', gleam='snow', crumb=('blue', 'navy')),
    dict(lit='snow', face='sky', dark='blue', gleam='sky', crumb=('sky', 'blue')),
]
SIZES = [(12, 7), (18, 9), (26, 11)]
SHARES = [0.4, 0.72, 1.0]
TX, TY = 199, 0


def inside(px, py, poly):
    c = False
    n = len(poly)
    for i in range(n):
        (x0, y0), (x1, y1) = poly[i], poly[(i + 1) % n]
        if (y0 > py) != (y1 > py) and px < (x1 - x0) * (py - y0) / (y1 - y0) + x0:
            c = not c
    return c


def cell(level, size, share):
    L = LEVELS[level]
    full_h, full_w = SIZES[size]
    h = max(3, round(full_h * share))
    # the part above the ground: as wide as the full spike is at that height
    w = full_w * (0.55 + 0.45 * share)
    bx, by = 8.0, 30.0
    lean = 1.5 if size else 1.0
    tip = (bx + lean, by - h)
    ridge = (bx + 0.5, by)
    # a shard: each edge kinked where a facet breaks, the tip leaning off the middle
    left = [(bx - w / 2, by), ridge, tip, (bx - w * 0.3, by - h * 0.52)]
    right = [ridge, (bx + w / 2, by), (bx + w * 0.32, by - h * 0.42), tip]
    chip = []
    if size and share > 0.5:
        # a small shard broken off against its foot
        edge = min(bx + w / 2, 10.0)
        chip = [(edge - 1, by), (edge + 3, by), (edge + 2, by - 4)]
    g = {}
    for y in range(32):
        for x in range(16):
            p = (x + 0.5, y + 0.5)
            if inside(*p, left):
                g[(x, y)] = L['lit']
            elif inside(*p, right):
                g[(x, y)] = L['face']
            elif chip and inside(*p, chip):
                g[(x, y)] = L['face']
    # the shade edge down the right face, a gleam running down the lit one
    for y in range(32):
        row = sorted(x for (x, yy) in g if yy == y and x <= bx + w / 2)
        if len(row) >= 3:
            g[(row[-1], y)] = L['dark']
        if len(row) >= 4 and by - h + 2 < y < by - 1:
            g[(row[0] + 1, y)] = L['gleam']
    # the ink outline round it
    out = dict(g)
    for (x, y) in g:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + dx, y + dy)
            if q not in g and 0 <= q[0] < 16 and 0 <= q[1] < 32:
                out[q] = 'ink'
    # the ground broken round its foot: crumbs either side
    for k, dx in enumerate((-w / 2 - 2, -w / 2 - 1, w / 2 + 1, w / 2 + 2)):
        x = max(1, min(14, int(bx + dx)))
        if 0 <= x < 16:
            out[(x, 30)] = L['crumb'][k % 2]
            if k in (0, 3):
                out[(x, 29)] = L['crumb'][1]
    return out


def main(path):
    im = Image.open(path).convert('RGBA')
    for level in range(3):
        for size in range(3):
            for f, share in enumerate(SHARES):
                x0 = (TX + size * 3 + f) * 16
                y0 = (TY + level * 2) * 16
                for (x, y), c in cell(level, size, share).items():
                    im.putpixel((x0 + x, y0 + y), PAL[c] + (255,))
    im.save(path)


main(sys.argv[1])
