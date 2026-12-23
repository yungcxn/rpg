"""the land set: grounds, their edges, trees, giants, strands, loose things (format.txt).
draws land.png, land_height.png, land.txt, reads them back, lays every accepted picture from them.
python3 land.py         draw, write, check
python3 land.py bite    shift every piece by a px, one at a time: the px that differ must rise"""
import os
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import binary_fill_holes

HERE = os.path.dirname(os.path.abspath(__file__)) + '/'
ROOT_DIR = HERE + '../../../../'
SHEET = ROOT_DIR + 'assets/sheet.png'
PICKS = HERE + '../picks/world-'
RELAID = ROOT_DIR + 'agent/scratch/world/cut/land/'
WIDE = 32
MOST_NEW = 250
TAU = 2 * np.pi
NAMES = ('clear ink wine navy red rust green orange lime sand purple blue pink sky peach '
         'snow').split()
RGB = [0x000000, 0x0a080d, 0x4d2536, 0x373461, 0xd41c3d, 0x9e5252, 0x3f9e59, 0xf2825c, 0x88c44d,
       0xffc76e, 0x782c96, 0x4854a8, 0xd4689a, 0x7199d9, 0xf7aaa8, 0xdfe9f5]
C = {n: i for i, n in enumerate(NAMES)}
PAL = np.array([[c >> 16, c >> 8 & 255, c & 255] for c in RGB], np.uint8)
GLYPH = dict(zip('.kwnrugolspbiyeW', range(16)))


def grid(text):
    rows = text.strip('\n').split('\n')
    w = max(map(len, rows))
    return np.array([[GLYPH.get(c, 0) for c in r.ljust(w, '.')] for r in rows], np.uint8)


def noise(h, w, cell_px, seed, octaves=2):
    rng, out, amp, tot = np.random.default_rng(seed), np.zeros((h, w)), 1.0, 0
    for o in range(octaves):
        c = max(2, cell_px >> o)
        g = rng.random((h // c + 3, w // c + 3))
        yy, xx = np.arange(h) / c, np.arange(w) / c
        y0, x0 = yy.astype(int), xx.astype(int)
        fy, fx = yy - y0, xx - x0
        fy, fx = (fy * fy * (3 - 2 * fy))[:, None], (fx * fx * (3 - 2 * fx))[None]
        a = g[y0][:, x0] * (1 - fx) + g[y0][:, x0 + 1] * fx
        b = g[y0 + 1][:, x0] * (1 - fx) + g[y0 + 1][:, x0 + 1] * fx
        out += amp * (a * (1 - fy) + b * fy)
        tot += amp
        amp /= 2
    return out / tot


def grow(m, n=1):
    for _ in range(n):
        p = np.pad(m, 1)
        m = p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    return m


def onto(im, a, x, y):
    h, w = a.shape
    x, y = int(round(x)), int(round(y))
    x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, im.shape[1]), min(y + h, im.shape[0])
    if x1 > x0 and y1 > y0:
        s, d = a[y0 - y:y1 - y, x0 - x:x1 - x], im[y0:y1, x0:x1]
        d[s > 0] = s[s > 0]


def rim(a):
    """one ink px round the shape"""
    p = np.pad(a, 1)
    p[grow(p > 0) & ~(p > 0)] = 1
    return p


def indexed(path):
    a = np.array(Image.open(path).convert('RGBA'))
    v = a[..., 0].astype(int) << 16 | a[..., 1].astype(int) << 8 | a[..., 2]
    out = np.full(v.shape, 255, np.uint8)
    for i, c in enumerate(RGB[1:], 1):
        out[v == c] = i
    out[a[..., 3] == 0] = 0
    return out


_sheet = indexed(SHEET)


def cell(tx, ty, w=1, h=1):
    a = _sheet[ty * 16:(ty + h) * 16, tx * 16:(tx + w) * 16].copy()
    assert a.max() < 16, ('a sheet cell outside the 16 colours', tx, ty)
    return a


# drawing: crowns and trunks

RAMP = {'own': 'sand lime green navy', 'night': 'lime green navy ink',
        'gold': 'orange sand lime green', 'silver': 'snow sky green navy',
        'maple': 'sand orange red wine', 'copper': 'orange rust wine ink',
        'cool': 'lime green navy ink', 'autumn': 'sand orange rust wine'}


def tri(t):
    return 2 * abs(t - np.floor(t + .5))


EDGE = {  # (angle, x, y, r) -> how far the leaf tips reach, 0..1
    'scallop': lambda a, x, y, r: abs(np.sin(a * r * .46)),
    'point': lambda a, x, y, r: 1 - tri(a * r / 4.6),
    'fringe': lambda a, x, y, r: np.where(np.sin(a) > -.2, 1 - tri(x / 4.), .3),
    'flame': lambda a, x, y, r: 1 - tri(x / 4. + .12 * y),
    'needle': lambda a, x, y, r: np.where(np.sin(a) < .35, 1 - tri(x / 5. + .5), .25),
    'hand': lambda a, x, y, r: np.maximum(1 - tri(a * r / 7.), .55 * (1 - tri(a * r / 2.33)))}
TICK = {'fringe': ('g.g.g\n.g.g.', 'g..g\n.g.g'), 'scallop': ('g..g.\n.gg.g', '.g..g\ng.gg.'),
        'point': ('g...g\n.g.g.\n..g..', '..g\n.g.\ng..\n.g.'),
        'flame': ('..g\n.g.\n.g.\ng..', '.g\n.g\ng.'),
        'hand': ('g.g.g\n.ggg.\n..g..', '..g.\ng.g.\n.gg.\n...g'),
        'needle': ('g.g.g\n.ggg.', 'g.g\n.g.')}
SPRIG = ((-2.2, 4), (-.75, 5), (.7, 3), (2.4, 4))


def crown_of(w, h, lobes, edge, ramp='own', amp=.22, comb=.3, body=.62, tick_every=1,
             sprig=((.5, .5),), dots=(), gap='green'):
    sa, li, gr, na = (C[c] for c in RAMP[ramp].split())
    tick, reach = TICK[edge], EDGE[edge]
    yy, xx = np.mgrid[0:h, 0:w] + .0
    im = np.zeros((h, w), np.uint8)
    checks = ((xx.astype(int) + yy.astype(int)) % 2 == 0)
    checks &= ((xx.astype(int) // 2 + yy.astype(int) // 2) % 2 == 0)
    for i, (x, y, rx, ry) in enumerate(lobes):
        ux, uy = (xx - x) / rx, (yy - y) / ry
        d, r = np.hypot(ux, uy), (rx + ry) / 2
        e = reach(np.arctan2(uy, ux) + i, xx - x, yy - y, r)
        m = d < 1 - amp + amp * e * 1.35
        lit = -(ux * .55 + uy * .83)
        q = np.hypot(ux - .36, uy - .46)
        im[m] = gr
        b = q + comb * (e - .5) * .6 > body
        core = m & (d < 1 - 1.3 / r - amp + amp * e * 1.35)
        im[core & b] = li
        im[core & (d + .12 * e > .64) & (lit > .80 * np.maximum(d, .01))] = sa
        if i % tick_every == 0:
            g = grid(tick[i // tick_every % len(tick)])
            o = np.zeros_like(im)
            onto(o, g, int(x - g.shape[1] / 2 + rx * .12), int(y - g.shape[0] / 2 + ry * .02))
            im[(o > 0) & core] = gr
        im[core & ~b & (q > body - .3) & checks] = li
        if gap != 'green':
            im[m & ~core & (lit < -.55)] = C[gap]
    for px, py in sprig:
        for t, n in SPRIG:
            for l in range(n):
                x = int(round(w * px + np.cos(t) * l * 1.1))
                y = int(round(h * py + np.sin(t) * l * 1.1))
                if 0 <= x < w and 0 <= y < h and im[y, x]:
                    im[y, x] = na
    for g, pts in dots:
        for px, py in pts:
            a = grid(g)
            onto(im, a, int(px * w) - a.shape[1] // 2, int(py * h) - a.shape[0] // 2)
    im[binary_fill_holes(im > 0) & (im == 0)] = na
    beside = sum(np.roll(im > 0, s, a).astype(int) for s in (1, -1) for a in (0, 1))
    im[(im > 0) & (beside < 2)] = 0
    return rim(im)


def ring(cx, cy, a, b, n, rx, ry, seed, mid):
    rg = np.random.default_rng(seed)
    p = [(cx + np.cos(t) * a, cy + np.sin(t) * b,
          rx * rg.uniform(.9, 1.1), ry * rg.uniform(.9, 1.1))
         for t in np.arange(n) * TAU / n + rg.random()]
    return sorted(p, key=lambda q: q[1]) + [mid]


BERRY = '.rr.\nrorr\n.rrr\n..w.'
CANDLE = '.W.\n.W.\nWWe\nWee\n.e.'


def crowns():
    his = cell(4, 11, 2, 4)[:29]
    his[27:, 16:] = 0
    his[28][his[28] > 1] = 1
    linden = [(18, 7, 9, 6.5), (11, 13, 9, 6.5), (25, 14, 9, 6.5), (18, 19, 10, 6.5),
              (9, 23, 8.5, 6.5), (27, 24, 8.5, 6.5), (18, 28, 11, 6.5), (11, 33, 9, 6),
              (25, 34, 9, 6)]
    oak = [(16, 9, 10, 8), (34, 8, 11, 8), (7, 19, 7.5, 7), (45, 18, 7.5, 7), (26, 19, 11, 8),
           (13, 28, 10, 8), (39, 28, 10, 8), (26, 31, 9, 6.5)]
    poplar = [(10, 9, 5, 9), (7, 19, 6, 9), (13.5, 24, 6, 9), (6.5, 32, 6, 9), (13.5, 38, 6, 9),
              (8, 47, 7, 9), (12.5, 52, 6, 7)]
    pine = [(20, 7, 11, 6), (38, 8, 12, 6), (11, 14, 10, 6), (29, 13, 12, 6.5), (47, 15, 10, 6),
            (20, 19, 11, 5.5), (38, 19, 12, 5.5)]
    berries = ((BERRY, ((.3, .42), (.62, .3), (.7, .62), (.4, .72), (.18, .62))),)
    candles = ((CANDLE, ((.26, .2), (.55, .14), (.8, .34), (.5, .42), (.2, .56), (.68, .64),
                         (.4, .76))),)
    return {
        'his': his,
        'linden': crown_of(36, 42, linden, 'fringe', 'own', .20, .5, tick_every=2,
                           sprig=((.52, .40), (.42, .66))),
        'oak': crown_of(52, 38, oak, 'scallop', 'night', .20, .34, gap='navy',
                        sprig=((.34, .52), (.66, .5))),
        'rowan': crown_of(36, 34, ring(18, 17, 10, 9, 6, 8.5, 8, 4, (18, 17, 7, 6.5)), 'point',
                          'own', .36, .5, dots=berries),
        'poplar': crown_of(20, 60, poplar, 'flame', 'own', .30, .55, body=.5,
                           sprig=((.5, .5), (.45, .75))),
        'chestnut': crown_of(46, 40, ring(23, 20, 14, 12, 7, 9.5, 9, 9, (23, 19, 9, 8)), 'hand',
                             'own', .26, .4, dots=candles, sprig=((.5, .55), (.3, .4), (.7, .7))),
        'shorepine': crown_of(58, 26, pine, 'needle', 'night', .24, .7, gap='navy',
                              sprig=((.36, .5), (.66, .55)))}


def trunk(w, h, seed, flare, tones='rust wine navy ink'):
    body, wi, na, _ = (C[c] for c in tones.split())
    rg = np.random.default_rng(seed)
    wide = w + 2 * flare + 4
    im = np.zeros((h, wide), np.uint8)
    c, ph = wide / 2, rg.integers(0, 3)
    toes = [rg.integers(0, 4) for _ in range(wide)]
    fall = max(8, flare * 2.2)
    for y in range(h):
        k = max(0., 1 - (h - 1 - y) / fall)
        r = w / 2 + k * k * flare + (.6 if y < 5 else 0)
        a, b = int(round(c - r - (rg.random() < .12))), int(round(c + r + (rg.random() < .12)))
        for x in range(max(a, 0), min(b, wide)):
            v = (x + .5 - c) / r
            col = int(round((v + 1) * w / 2 * (1 + .25 * k))) + ph
            fleck = col % 6 == 1 and (y // 3 * 5 + col) % 7 < 2
            groove = col % 3 == 0 and (y * 7 + col * 13) % 17 > 1
            im[y, x] = wi if groove else na if fleck else body
            if v > .72 and col % 2:
                im[y, x] = wi
    for x in range(wide):
        e = abs(x - c) / (w / 2 + flare)
        cut = int(toes[x // 3 * 3] * (.4 + e) + 3 * (e > .86))
        if cut:
            im[h - cut:, x] = 0
    return rim(im)


def leaning(w, h, seed):
    """the coast pine's stem: lit above, dark at the foot, leaning with the wind"""
    a = trunk(w, h, seed, 3, 'orange rust wine ink')
    tall, wide = a.shape
    o = np.zeros((tall, wide + 8), np.uint8)
    for y in range(tall):
        t = 1 - y / tall
        r = a[y].copy()
        if y > tall * .62 + (y % 3):
            r[r == C['orange']] = C['rust']
        dx = int(round(4 + 3.4 * np.sin(t * 2.6) - 3 * t))
        o[y, dx:dx + wide] = r
    return o


def trunks():
    return {'his': cell(4, 11, 2, 4)[27:], 'stout': trunk(15, 34, 3, 9), 'thin': trunk(6, 30, 5, 4),
            'red': leaning(5, 42, 8), 'birch': cell(94, 16, 2, 4)[34:, 6:22]}


# drawing: giants, strands

def giant_art(h, root, w=80, wide=128, seed=4):
    """parts: 1 edge, 2 lit, 3 body, 4 shade, 5 groove, 6 root fold; a middle repeats every 48"""
    yy, xx = np.mgrid[0:h, 0:wide] + .0
    up = (h - 1 - yy) if root else 0 * yy + 90
    ph = yy * TAU / 48
    k = np.exp(-np.maximum(up - 8, 0) / 11.) * np.clip((yy + 1) / 10, 0, 1) if root else 0 * yy
    half = w / 2 + 1.0 * np.sin(ph) + k * 22
    u = (xx + .5 - wide / 2 - .8 * np.sin(ph + 1)) / half
    th = np.arcsin(np.clip(u, -1, 1)) / (np.pi / 2)
    rg = np.random.default_rng(seed)
    n = 9
    base = np.linspace(-1, 1, n + 1) + np.r_[0, (rg.random(n - 1) - .5) * .10, 0]
    line = np.array([b + (.03 * np.sin(ph + i * 2.1) + .014 * np.sin(ph * 2 + i)
                          if 0 < i < n else 0 * yy) for i, b in enumerate(base)])
    pl = np.clip((th[None] >= line).sum(0) - 1, 0, n - 1)
    lo = np.take_along_axis(line, pl[None], 0)[0]
    hi = np.take_along_axis(line, pl[None] + 1, 0)[0]
    q = (th - lo) / (hi - lo) * 2 - 1
    left = (th - lo) * (half * np.pi / 2 * np.sqrt(np.clip(1 - u * u, .06, 1)))
    toe = (rg.random(n) * 5)[pl]
    low = 0 * yy + h
    if root:
        low = h - 1 - 10 * (1 - np.sqrt(np.clip(1 - u * u, 0, 1))) - toe * k
        low = low - 6 * (1 - np.sqrt(np.clip(1 - q * q, 0, 1))) * k
    m = (abs(u) < 1) & (yy <= low)
    a = np.zeros((h, wide), np.uint8)
    a[m] = np.where(pl < 2, 2, np.where(pl < 6, 3, 4))[m]
    g = m & (pl > 0) & (left < 1.5 + .8 * np.sin(ph + pl) + k * 1.2)
    a[g] = 5
    a[g & (k > .22)] = 6
    lip = m & (pl > 0) & (pl < 5) & (left >= 2) & (left < 3.1)
    a[lip & (np.sin(ph * 2 + pl * 3) > .1)] = 2
    a[m & ((abs(u) * half > half - 1.2) | (root & np.roll(~m, -1, 0)))] = 1
    return a


BARK = {'red': 'ink orange rust wine navy ink', 'cherry': 'ink rust wine navy wine ink',
        'drowned': 'ink blue navy navy ink ink'}
FAR = dict(orange='rust', rust='wine', wine='navy', navy='ink', blue='navy', snow='pink',
           peach='purple', pink='purple', purple='navy')


def barked(a, tones):
    return np.r_[0, [C[c] for c in tones.split()]].astype(np.uint8)[a]


def dash(l):
    a = np.zeros((16, 32), np.uint8)
    x = np.arange(32)
    for j, (x0, n) in enumerate(((3, l), (14, l - 5))):
        y, on = 4 + j * 7, (x >= x0) & (x < x0 + n)
        a[y, on] = C['orange']
        a[y + 1, on & (x > x0 + 1) & (x < x0 + n - 3)] = C['rust']
        a[y + 2, on & (x > x0 + 2)] = C['ink']
    return a


def stump_disc():
    yy, xx = np.mgrid[0:32, 0:96] + .0
    d = np.hypot((xx - 47.5) / 43, (yy - 15.5) / 13)
    a = np.zeros((32, 96), np.uint8)
    a[d < 1] = C['rust']
    a[d < .93] = C['sand']
    wave = d * 5.2 + .05 * np.sin(np.arctan2(yy - 15, xx - 47) * 5)
    a[(d < .8) & (abs(wave % 1 - .5) < .10)] = C['orange']
    a[(d < .93) & (yy > 15) & (d > .84)] = C['orange']
    return rim(a)[1:-1, 1:-1]


FLOWERS = [grid(t) for t in ('.WW..\nWWeWW\nWeoeW\n.WeW.\n.W.W.',
                             '.W.W.\nWWeWW\n.eoe.\nWWeWW\n..W..',
                             '.WW.\nWWeW\nWeWW\n.WW.', '.W.\nWoW\n.W.', 'WW\nWe')]
TONE = {'light': {}, 'mid': dict(snow='peach', peach='pink', orange='wine'),
        'dark': dict(snow='pink', peach='purple', orange='purple')}


def strand(seed, l):
    """a twig set with flowers all the way, thick at the top, single buds at its tip"""
    a = np.zeros((l + 2, 16), np.uint8)
    rg = np.random.default_rng(seed)
    for i in range(l):
        a[i, int(round(7.5 + np.sin(i * .075 + seed) * 1.7))] = C['wine']
    for i in range(0, l, 3):
        t = i / l
        x = 7.5 + np.sin(i * .075 + seed) * 1.7
        tone = ('mid', 'light', 'light', 'mid', 'dark')[(i // 3 + seed) % 5]
        if rg.random() < .62 * (1 - t * .9):
            which = int(rg.integers(0, 3))
        else:
            which = 3 if rg.random() < .75 - t * .4 else 4
        f = swapped(FLOWERS[which], TONE[tone])
        onto(a, f, x - f.shape[1] / 2 + rg.uniform(-1.6, 1.6) * (1 - t * .5), i - 1)
    a[a == C['ink']] = 0
    return a


# drawing: grounds, edges, loose things

def flat(c):
    return np.full((16, 16), C[c], np.uint8)


def marks(base, col, pts):
    a = flat(base)
    for x, y, l in pts:
        a[y, x:x + l] = C[col]
    return a


def hatch(base, col, seed, share):
    y, x = np.mgrid[0:16, 0:16]
    w = np.minimum(np.minimum(x, 15 - x), np.minimum(y, 15 - y)) / 6.
    a = flat(base)
    blades = (x % 2 == 0) & ((y + x // 2 * 3) % 5 < 3)
    a[blades & (noise(16, 16, 7, seed) * np.clip(w + .25, 0, 1) > share)] = C[col]
    return a


def spread(bits, seed, n):
    rg = np.random.default_rng(seed)
    a = np.zeros((16, 16), np.uint8)
    for i in range(n):
        b = grid(bits[i % len(bits)])
        onto(a, b, rg.integers(2, 15 - b.shape[1]), rg.integers(2, 15 - b.shape[0]))
    return a


def strewn(base, bits, seed, n):
    a = flat(base)
    rg = np.random.default_rng(seed)
    spots = []
    while len(spots) < n:
        x, y = rg.integers(1, 13), rg.integers(1, 14)
        if all(abs(x - u) + abs(y - v) * 1.3 > 3 for u, v in spots):
            spots.append((x, y))
            onto(a, grid(bits[len(spots) % len(bits)]), x, y)
    return a


# the parts of an edge tile, by the colour each has in land.png
PARTS = dict(fill='orange', second='sand', lip='rust', rim='green', blade_rim='navy', blade='blue')
SHAPES = [(1, 0), (2, 0), (3, 0), (3, 1), (4, 0), (5, 0), (6, 0), (7, 0), (8, 0), (9, 0), (10, 0),
          (11, 0), (12, 0), (12, 1), (13, 0), (14, 0)]


def mirrored(m):
    return (m & 1) << 1 | (m >> 1 & 1) | (m >> 2 & 1) << 3 | (m >> 3 & 1) << 2


def edge_field(m, v):
    """4 corners (nw 1, ne 2, sw 4, se 8) -> inside or not, 3 px beyond the tile on every side"""
    a, b, c, d = (m >> i & 1 for i in range(4))
    q = (np.arange(-3, 19) + .5) / 16
    u, w = np.meshgrid(q, q)
    uu, ww = np.clip(u, 0, 1), np.clip(w, 0, 1)
    f = a * (1 - uu) * (1 - ww) + b * uu * (1 - ww) + c * (1 - uu) * ww + d * uu * ww - .5
    win = np.sin(np.pi * uu) * np.sin(np.pi * ww)
    s = v * 1.9 + a + 2 * b + 3 * c
    wave = np.sin(u * 9 + s) + .7 * np.sin(w * 8 + s * 2) + .6 * np.sin((u - w) * 13 + s)
    f = f + win * 2.2 / 16 * wave
    if a == d and b == c and a != b:
        f = f + .12 * win
    return f > 0


def edge_art(m, v):
    """right sides are the mirrored left ones, but the blades keep their step of 3 and 5 px"""
    q = mirrored(m)
    a = edge_field(q, 0)[:, ::-1] if q < m else edge_field(m, v)
    x = np.arange(22)[None].repeat(22, 0)
    out, lip = grow(a) & ~a, a & grow(~a)
    up, down = np.roll(a, -1, 0) & ~a, np.roll(a, 1, 0) & ~a
    blade = (np.roll(up, -1, 0) | np.roll(up, -2, 0) * (x % 5 == 1)) & (x % 3 != 0) & ~a
    blade |= np.roll(down, 1, 0) & (x % 4 == 1) & ~a
    o = np.zeros((22, 22), np.uint8)
    for part, where in (('fill', a), ('second', a & grow(~a, 2)), ('lip', lip), ('rim', out),
                        ('blade', blade), ('blade_rim', blade & out)):
        o[where] = C[PARTS[part]]
    return o[3:-3, 3:-3]


FALLING = ('WW\nWe', '.W\ne.', 'ii\n.i', 'ei', 'WW', 'e', 'We\n.e', 'i', '.WW\nWWe\nWe.', 'WWe',
           '.W\nWe\ne.', 'i\ni', 'ii.\niie\n.ii', 'eii', 'e\nW', 'WWe\n.We')


def falling_petals():
    a = np.zeros((16, 16), np.uint8)
    for i, t in enumerate(FALLING):
        onto(a, grid(t), i % 4 * 4, i // 4 * 4)
    return a


def swapped(a, pairs, outline=False):
    lut = np.arange(16, dtype=np.uint8)
    for p, q in pairs.items():
        lut[C[p]] = C[q]
    o = lut[a]
    if outline:
        o[(a == 1) & grow(np.pad(a, 1) == 0)[1:-1, 1:-1]] = 1
    return o


def ramp_swap(src, dst):
    return {p: q for p, q in zip(RAMP[src].split(), RAMP[dst].split()) if p != q}


# the set: pieces packed on whole tiles, their words

def tiles(a):
    for y in range(0, a.shape[0], 16):
        for x in range(0, a.shape[1], 16):
            yield x // 16, y // 16, a[y:y + 16, x:x + 16]


def same(t):
    """equal for a tile, its mirror and any recolour of both"""
    out = []
    for u in (t, t[:, ::-1]):
        seen = dict.fromkeys(u.ravel().tolist())
        seen.pop(0, None)
        lut = np.zeros(16, np.uint8)
        for i, c in enumerate(seen, 1):
            lut[c] = i
        out.append(lut[u].tobytes())
    return min(out)


def on_blocks(a, ox, oy):
    h, w = a.shape
    o = np.zeros((-(-(oy + h) // 16) * 16, -(-(ox + w) // 16) * 16), np.uint8)
    o[oy:oy + h, ox:ox + w] = a
    return o


class Writer:
    def __init__(self):
        self.pieces, self.lines = [], []
        self.on_sheet = {}

    def head(self, text):
        self.lines.append(('', text))

    def add(self, name, art, *words, height=None, reuse=None):
        """laid in its block where it takes the fewest new tiles. reuse: the sheet cell whose tiles
        it may share"""
        h, w = art.shape
        whole = h % 16 == 0 and w % 16 == 0
        spots = [(0, 0)] if whole else [(x, y) for y in range(16) for x in range(16)]
        shared = {}
        if reuse:
            tx, ty, tw, th = reuse
            for x in range(tw):
                for y in range(th):
                    shared[cell(tx + x, ty + y).tobytes()] = (tx + x, ty + y)

        def cost(s):
            t = [t for _, _, t in tiles(on_blocks(art, *s)) if t.any()]
            new = sum(u.tobytes() not in shared for u in t)
            return new, on_blocks(art, *s).size, abs(s[0] - 8 + w % 16 // 2), -s[1]
        ox, oy = min(spots, key=cost)
        block = on_blocks(art, ox, oy)
        words = [*words]
        if not whole:
            words.append(f'box {ox} {oy} {w} {h}')
        tall = np.zeros_like(block) if height is None else on_blocks(height, ox, oy)
        for x, y, t in tiles(block):
            if t.any() and t.tobytes() in shared:
                words.append('cell {} {} old {} {}'.format(x, y, *shared[t.tobytes()]))
                t[:] = 0
        first = {}
        for x, y, t in tiles(block):
            if t.any() and t[:, ::-1].tobytes() in first:
                words.append('cell {} {} mirror {} {}'.format(x, y, *first[t[:, ::-1].tobytes()]))
                t[:] = 0
            elif t.any():
                first[t.tobytes()] = x, y
        self.pieces.append((name, block, tall, words))
        self.lines.append((name, words))

    def old(self, name, tx, ty, w, h, *words):
        self.lines.append((f'{name} {tx} {ty} {w} {h} old', list(words)))

    def made(self, name, *words):
        self.lines.append((name, list(words)))

    def pack(self):
        used = np.zeros((64, WIDE), bool)
        at = {}
        for name, block, _, _ in sorted(self.pieces, key=lambda p: (-p[1].size, p[0])):
            h, w = block.shape[0] // 16, block.shape[1] // 16
            at[name] = next((x, y) for y in range(60) for x in range(WIDE - w + 1)
                            if not used[y:y + h, x:x + w].any())
            x, y = at[name]
            used[y:y + h, x:x + w] = True
        rows = int(np.flatnonzero(used.any(1)).max()) + 1
        art, high = (np.zeros((rows * 16, WIDE * 16), np.uint8) for _ in range(2))
        for name, block, tall, _ in self.pieces:
            x, y = at[name]
            h, w = block.shape
            art[y * 16:y * 16 + h, x * 16:x * 16 + w] = block
            high[y * 16:y * 16 + h, x * 16:x * 16 + w] = tall
        return at, art, high

    def write(self):
        at, art, high = self.pack()
        im = Image.fromarray(art, 'P')
        im.putpalette(PAL.ravel().tolist())
        im.save(HERE + 'land.png', transparency=0, optimize=True)
        rgba = np.zeros((*high.shape, 4), np.uint8)
        rgba[..., 0], rgba[..., 3] = high, np.where(high > 0, 255, 0)
        Image.fromarray(rgba, 'RGBA').save(HERE + 'land_height.png', optimize=True)
        size = {n: (b.shape[1] // 16, b.shape[0] // 16) for n, b, _, _ in self.pieces}
        with open(HERE + 'land.txt', 'w') as f:
            for name, words in self.lines:
                if not name:
                    f.write(words + '\n')
                    continue
                place = (*at[name], *size[name]) if name in at else ()
                f.write(wrapped(' '.join(map(str, (name, *place))), words) + '\n')


def wrapped(first, words):
    out, line = [], first
    for w in words:
        if len(line) + len(w) + 2 > 100:
            out.append(line)
            line = '   '
        line += '  ' + w
    return '\n'.join(out + [line])


def pairs_text(pairs):
    return 'swap ' + ' '.join(f'{p}={q}' for p, q in pairs.items())


def column_height(a, add=0):
    """a wall that looks south: a px stands as high as it is over the lowest px of its column"""
    y = np.arange(a.shape[0])[:, None]
    low = np.where(a > 0, y, 0).max(0)
    return np.where(a > 0, low - y + add, 0).astype(np.uint8)


HEAD = """land: the grounds, trees and giants of the new world. made by land.py, never by hand.
how to read a line: name tx ty w h, then words two spaces apart; a line that starts blank goes on.
  old           tx ty is the cell on assets/sheet.png, nothing drawn in land.png
  box x y w h   the art's own px inside its tiles (left, top, width, height), when not all of them
  cell x y old X Y   this tile of the piece (empty in land.png) is that cell of assets/sheet.png
  cell x y mirror X Y   this tile (empty in land.png) is tile X Y of the same piece, mirrored
  land_height.png holds the height of such tiles too, at their empty place
  stands n      n = the feet row, px from the piece's top; flat = ground, nothing stands
  mirror        laid both ways round
  of <piece> swap a=b ..   the build makes it from that piece, all swaps at once
  outline       ink next to an empty px stays ink, the swap takes only the ink inside
"""
EDGE_HEAD = """
edges: a ground's border, drawn once for all grounds. a tile is picked by which of its four corners
  the ground holds: nw 1, ne 2, sw 4, se 8, the sum is the number; all four = a fill tile.
  edge3 and edge12 have a second drawing (b), laid where x + y is odd. the colours are parts:
  orange fill, sand the second px from the border, rust the border px, green the px just outside,
  navy the same where a blade starts, blue the blade beyond it.
  ten shapes; the six right sides (2 8 9 10 7 14) are the left ones mirrored, only their blades
  keep the step: 1 to 6 px a tile. they are drawn too, so every picture comes back px for px"""
GROUND_HEAD = """
grounds: "fills" one of these a tile, by hash, either way round; "rare" that share of the tiles
  instead; "edges" what the build puts for each part: a colour, clear, or fill = the px of the
  fill tile at the same place. edge tile n of a ground takes fill (n + b) modulo their count.
  a wide road, a side road and an island in a road are the same tiles: the island is its hole"""
TREE_HEAD = """
trees: a crown and a trunk, any crown on any trunk; the build joins them. "over" = how many px the
  crown reaches down over the trunk, both in the middle; under the crown moved down by 2 px the
  trunk is navy, its ink stays ink. crowns alone, row over row, are the roof of a wood"""
LOOK_HEAD = """
other looks of the crowns and trunks, by swap"""
GIANT_HEAD = """
giants: a root, over it the middle again and again, 48 px a time, to the top of the view.
  heights in a middle count from its lowest row: add 48 for each one under it.
  a giant stump is a root with the disc on it, the disc's lowest row 26 px over the root's feet.
  cherry bark: bands laid over it every 17 px, in turn, a third of them mirrored.
  far = the row behind: the same pieces one step darker, no bands"""
STRAND_HEAD = """
strands: hang from the top, the lowest row moves most (sways top = the top row stays). hung higher
  = shorter. in front every 6 to 8 px, behind them the far ones every 15 px"""
LOOSE_HEAD = """
loose things"""
SWAP_LIME = {'green': 'lime', 'beach': 'lime', 'wet': 'lime', 'navy': 'lime'}
EDGE_PARTS = ('fill', 'second', 'lip', 'rim', 'blade_rim', 'blade')
_blades = lambda c: ('fill', 'fill', 'fill', 'clear', c, c)
GROUNDS = {  # fills, rare, share, what each part becomes
    'grass': (['green'], ['green_b'], 25, _blades('green')),
    'moss': (['green'], ['green_a'], 50, _blades('green')),
    'lawn': (['lime'], [], 0, _blades('lime')),
    'shade': (['navy'], ['navy_a'], 40, _blades('navy')),
    'heather': (['heath'], ['heath_a'], 50, _blades('purple')),
    'road': (['beach', 'beach_a', 'beach'], ['mid0', 'mid2'], 10,
             ('fill', 'fill', 'rust', 'green', 'green', 'green')),
    'beach': (['beach'], ['beach_a'], 50, ('fill', 'fill', 'orange', 'clear', 'clear', 'clear')),
    'flat': (['wet'], ['wet_a', 'wet_b'], 45,
             ('fill', 'fill', 'orange', 'clear', 'clear', 'clear')),
    'pool': (['water'], ['water_b'], 50, ('fill', 'fill', 'snow', 'orange', 'orange', 'clear')),
    'heaps': (['heap'], ['heap_b', 'heap_c'], 70, ('fill', 'fill', 'fill', 'purple', 'purple',
                                                  'clear')),
    'heaps_deep': (['heap_a'], ['heap_d'], 50, ('fill', 'fill', 'fill', 'clear', 'clear', 'clear'))}
TREES = dict(his=('own', 'his', 2), linden=('own', 'his', 8), oak=('night', 'stout', 8),
             rowan=('own', 'thin', 8), poplar=('own', 'thin', 14), chestnut=('own', 'stout', 8),
             shorepine=('night', 'red', 8))
LOOKS = dict(his='gold', linden='silver', oak='copper', rowan='maple', poplar='autumn',
             chestnut='cool', shorepine='own')
OLD_THINGS = {
    'hatch': (2, 0, 1, 1), 'sprout': (1, 46, 1, 1), 'fl0': (2, 46, 1, 1), 'fl1': (3, 46, 1, 1),
    'fl2': (4, 46, 1, 1), 'sun': (0, 11, 1, 2), 'rock': (1, 55, 1, 1), 'bush': (2, 55, 1, 1),
    'reeds': (53, 48, 1, 2), 'pine': (92, 16, 2, 4), 'birch': (94, 16, 2, 4),
    'willow': (96, 16, 3, 4), 'stump': (99, 16, 1, 1), 'log': (100, 16, 2, 1)}
FLAT_OLD = {'hatch', 'sprout', 'fl0', 'fl1', 'fl2'}


def far_swap(first, colours):
    """the first swap, then one step darker"""
    step = {c: FAR.get(first.get(c, c), first.get(c, c)) for c in colours}
    return {p: q for p, q in step.items() if p != q}


def draw():
    s = Writer()
    s.head(HEAD)
    s.head('fills')
    s.old('lime', 1, 0, 1, 1, 'flat')
    s.old('mid0', 76, 33, 1, 1, 'flat')
    s.old('mid2', 78, 33, 1, 1, 'flat')
    for n, c in (('green', 'green'), ('beach', 'sand'), ('wet', 'peach'), ('navy', 'navy')):
        s.made(n, 'of lime', pairs_text({'lime': c}), 'flat')
    fills = {
        'green_a': hatch('green', 'navy', 3, .34),
        'green_b': marks('green', 'lime', [(3, 4, 1), (2, 3, 1), (4, 3, 1), (11, 11, 1),
                                           (10, 10, 1), (12, 10, 1)]),
        'heath': marks('purple', 'pink', [(2, 3, 2), (9, 6, 2), (4, 11, 2), (12, 13, 2)]),
        'heath_a': marks('purple', 'pink', [
            (1, 2, 2), (2, 1, 2), (6, 5, 2), (7, 4, 1), (12, 3, 2), (10, 9, 2), (11, 8, 2),
            (3, 10, 2), (4, 9, 1), (7, 14, 2), (13, 13, 2)]),
        'wet_a': marks('peach', 'orange', [(1, 4, 6), (7, 5, 5), (4, 11, 7), (11, 12, 4)]),
        'wet_b': marks('peach', 'orange', [(9, 3, 4), (2, 9, 5)]),
        'beach_a': marks('sand', 'orange', [(3, 3, 3), (10, 8, 3), (5, 13, 2)]),
        'heap': marks('pink', 'peach', [(1, 2, 2), (2, 3, 1), (7, 1, 2), (12, 4, 2), (4, 7, 2),
                                        (10, 9, 2), (11, 8, 1), (1, 12, 2), (7, 13, 2),
                                        (14, 12, 1)]),
        'heap_a': marks('peach', 'snow', [(2, 2, 2), (8, 4, 2), (9, 3, 1), (13, 7, 2), (3, 8, 2),
                                          (7, 11, 2), (12, 13, 2), (1, 14, 1)]),
        'heap_b': strewn('pink', ('ee', 'W', 'e.\nee', '.e\ne.', 'WW'), 3, 10),
        'heap_c': strewn('pink', ('e', 'ee\n.e', 'W', 'p'), 5, 7),
        'heap_d': strewn('peach', ('WW', 'i', '.W\nW.', 'W', 'ii'), 8, 10),
        'navy_a': marks('navy', 'ink', [(2, 4, 4), (9, 9, 5), (4, 13, 3)]),
        'water': marks('sky', 'blue', [(1, 3, 5), (9, 6, 4), (3, 11, 6), (11, 14, 4)])}
    fills['water_b'] = np.roll(fills['water'], (0, 4), (0, 1))
    for n, a in fills.items():
        s.add(n, a, 'flat', 'mirror')
    s.head(EDGE_HEAD)
    for m, v in SHAPES:
        s.add(f'edge{m}{"b" * v}', edge_art(m, v), 'flat')
    s.head(GROUND_HEAD)
    for n, (f, rare, share, parts) in GROUNDS.items():
        words = ['fills ' + ' '.join(f)]
        if rare:
            words.append(f'rare {share}% ' + ' '.join(rare))
        words.append('edges ' + ' '.join(f'{PARTS[p]}={q}' for p, q in zip(EDGE_PARTS, parts)))
        s.made('ground ' + n, *words)
    s.head(TREE_HEAD)
    for n, a in crowns().items():
        s.add(f'c_{n}', a, 'mirror', reuse=(4, 11, 2, 4) if n == 'his' else None)
    for n, a in trunks().items():
        reuse = {'his': (4, 11, 2, 4), 'birch': (94, 16, 2, 4)}.get(n)
        s.add(f't_{n}', a, 'mirror', 'stands feet', height=column_height(a), reuse=reuse)
    for n, (_, t, over) in TREES.items():
        s.made('tree ' + n, f'c_{n} on t_{t}', f'over {over}')
    s.head(LOOK_HEAD)
    for n, look in LOOKS.items():
        pairs = ramp_swap(TREES[n][0], look)
        words = ['outline'] if 'ink' in pairs else []
        s.made(f'c_{n}_{look}', f'of c_{n}', pairs_text(pairs), *words)
    s.head('any other of these ramps fits any crown (lit, body, comb, gap): '
           'swap by the crown\'s own.')
    for n, r in RAMP.items():
        s.head(f'  {n}: {r}')
    s.head('  crowns drawn in own: his linden rowan poplar chestnut; in night: oak shorepine')
    s.head(GIANT_HEAD)
    root, mid = giant_art(48, True), giant_art(48, False)[:, 16:112]
    red = BARK['red']
    s.add('root_red', barked(root, red), 'stands feet', height=column_height(root))
    up = np.where(mid > 0, np.arange(48, 0, -1)[:, None], 0).astype(np.uint8)
    s.add('mid_red', barked(mid, red), 'repeat_y', height=up)
    disc = stump_disc()
    s.add('disc', disc, height=np.where(disc > 0, 26, 0).astype(np.uint8))
    s.add('band_a', dash(15), 'mirror', 'over cherry')
    s.add('band_b', dash(11)[:, ::-1], 'mirror', 'over cherry')
    for bark, tones in BARK.items():
        lut = dict(zip(red.split(), tones.split()))
        near = {p: q for p, q in lut.items() if p != q}
        far = far_swap(near, dict.fromkeys(red.split()))
        for piece in ('root', 'mid'):
            repeat = ['repeat_y'] if piece == 'mid' else []
            if near:
                s.made(f'{piece}_{bark}', f'of {piece}_red', pairs_text(near), *repeat)
            s.made(f'{piece}_{bark}_far', f'of {piece}_red', pairs_text(far), *repeat)
    s.made('great tree', 'root_red at -52 0', 'root_red at 52 0', 'root_red at 0 14',
           'each with its middles; x y in px, the last one in front')
    s.head(STRAND_HEAD)
    for i, l in enumerate((78, 78, 62)):
        a = strand(i * 3 + 2, l)
        s.add(f'strand{i}', a, 'sways top')
        s.made(f'strand{i}_far', f'of strand{i}',
               pairs_text(far_swap({}, [NAMES[c] for c in np.unique(a) if c])), 'sways top')
    s.head(LOOSE_HEAD)
    for n, (tx, ty, w, h) in OLD_THINGS.items():
        s.old(n, tx, ty, w, h, 'flat' if n in FLAT_OLD else f'stands {h * 16 - 1}')
    s.add('litter', spread(('ou\n.u', 'uo\no.', 'u', 'ou'), 4, 8), 'flat')
    s.add('stones', spread(('.ey\neyn\nnn.', 'yn\nnn', 'y'), 5, 5), 'flat')
    s.add('petal', spread(('ee', 'e.\nei', 'W', 'i'), 6, 9), 'flat')
    s.add('tufts', spread(('l.l.l\n.lll.', 'l.l\n.l.', '.l\nl.'), 7, 4), 'flat')
    s.add('tuftg', spread(('g.g.g\n.ggg.', 'g.g\n.g.', '.g\ng.'), 9, 4), 'flat')
    s.add('falling', falling_petals(), 'sixteen single petals in the air, 4 x 4 px each')
    for p in s.pieces:
        i = next((i for i, w in enumerate(p[3]) if w == 'stands feet'), None)
        if i is not None:
            box = next((w for w in p[3] if w.startswith('box')), None)
            top, h = (int(v) for v in box.split()[2::2]) if box else (0, p[1].shape[0])
            p[3][i] = f'stands {top + h - 1}'
    s.write()


# reading the set back: nothing above but the colours and the px helpers is used from here on

class Set:
    """every piece by name, from land.png, land.txt and the sheet; shift: one piece a px off"""

    def __init__(self, shift=None):
        self.p, self.grounds, self.trees, self.great, self.height = {}, {}, {}, [], {}
        self.art = np.array(Image.open(HERE + 'land.png'))
        self.high = np.array(Image.open(HERE + 'land_height.png'))[..., 0]
        self.shift = shift
        text = open(HERE + 'land.txt').read().replace('\n     ', '  ')
        for line in text.split('\n'):
            if line and line[0] != ' ':
                self.read(line)

    def keep(self, name, a):
        self.p[name] = np.roll(a, 1, 1) if name == self.shift else a

    def read(self, line):
        first, *words = line.split('  ')
        f = first.split()
        if f[0] == 'ground' and words:
            self.ground(f[1], dict(w.split(' ', 1) for w in words))
        elif f[0] == 'tree' and words:
            crown, trunk_name = words[0].split(' on ')
            self.trees[f[1]] = crown, trunk_name, int(words[1].split()[1])
        elif first == 'great tree':
            self.great = [(w.split()[0], *map(int, w.split()[2:])) for w in words if ' at ' in w]
        elif len(f) > 4 and all(v.isdigit() for v in f[1:5]):
            self.piece(f, words)
        elif words and words[0].startswith('of '):
            pairs = next(w for w in words if w.startswith('swap')).split()[1:]
            self.keep(f[0], swapped(self.p[words[0][3:]], dict(p.split('=') for p in pairs),
                                    'outline' in words))

    def piece(self, f, words):
        tx, ty, w, h = map(int, f[1:5])
        if f[5:] == ['old']:
            self.keep(f[0], cell(tx, ty, w, h))
            return
        where = np.s_[ty * 16:(ty + h) * 16, tx * 16:(tx + w) * 16]
        a, high = self.art[where].copy(), self.high[where]
        for word in words:
            v = word.split()
            if v[0] == 'cell':
                x, y = int(v[1]) * 16, int(v[2]) * 16
                fx, fy = int(v[4]), int(v[5])
                a[y:y + 16, x:x + 16] = (cell(fx, fy) if v[3] == 'old' else
                                         a[fy * 16:fy * 16 + 16, fx * 16:fx * 16 + 16][:, ::-1])
        for word in words:
            v = word.split()
            if v[0] == 'box':
                x, y, bw, bh = map(int, v[1:])
                a, high = a[y:y + bh, x:x + bw], high[y:y + bh, x:x + bw]
        self.height[f[0]] = high
        self.keep(f[0], a)

    def ground(self, name, words):
        fills = words['fills'].split()
        share, *rare = words.get('rare', '0%').split()
        parts = [e.split('=') for e in words['edges'].split()]
        for m, v in SHAPES:
            shape, under = self.p[f'edge{m}{"b" * v}'], self.p[fills[(m + v) % len(fills)]]
            o = np.zeros((16, 16), np.uint8)
            for part, to in parts:
                here = shape == C[part]
                o[here] = under[here] if to == 'fill' else C[to]
            self.p[f'{name}:{m}{"b" * v}'] = o
        self.grounds[name] = fills, rare, int(share[:-1]) / 100

    def tree(self, crown, trunk_name, over):
        cr, tr = self.p[crown], self.p[trunk_name]
        h, w = cr.shape[0] + tr.shape[0] - over, max(cr.shape[1], tr.shape[1])
        im, shade = np.zeros((h, w), np.uint8), np.zeros((h, w), np.uint8)
        at = (w - cr.shape[1]) // 2
        onto(im, tr, (w - tr.shape[1]) // 2, h - tr.shape[0])
        onto(shade, cr, at, 2)
        im[(shade > 0) & (im > 1)] = C['navy']
        onto(im, cr, at, 0)
        return im


class Scene:
    """ground by corners, things sorted by their feet"""

    def __init__(self, pieces, base='lime', w=320, h=180):
        self.s, self.p, self.w, self.h, self.things = pieces, pieces.p, w, h, []
        self.im = np.zeros((h + 16, w + 16), np.uint8)
        for y in range(0, h, 16):
            for x in range(0, w, 16):
                self.tile(base, x // 16, y // 16)

    def tile(self, name, x, y, flip=False):
        a = self.p[name]
        onto(self.im, a[:, ::-1] if flip else a, x * 16, y * 16)

    def lay(self, name, *at):
        for x, y in at:
            self.tile(name, x, y)

    def ground(self, name, inside, seed=1, rare=None, share=None):
        fills, some, usual = self.s.grounds[name]
        some = some if rare is None else rare
        share = share or usual
        rg = np.random.default_rng(seed)
        nx, ny = self.w // 16 + 2, self.h // 16 + 2
        g = np.array([[bool(inside(x, y)) for x in range(nx)] for y in range(ny)])
        for y in range(ny - 1):
            for x in range(nx - 1):
                m = g[y, x] | g[y, x + 1] << 1 | g[y + 1, x] << 2 | g[y + 1, x + 1] << 3
                r, k = rg.random(), rg.integers(9)
                if m == 15:
                    pick = some if some and r < share else fills
                    self.tile(pick[k % len(pick)], x, y, r > .5)
                elif m:
                    self.tile(f'{name}:{m}{"b" if m in (3, 12) and (x + y) % 2 else ""}', x, y)

    def put(self, name, x, foot, dy=0, flip=False):
        """x its middle, foot its lowest px, dy = sorted as if it stood that much lower"""
        a = self.p[name]
        left, top = x - (a.shape[1] + 1) // 2, foot - a.shape[0] + 1
        self.things.append((foot + dy, left, top, a[:, ::-1] if flip else a))

    def tree(self, kind, x, foot, look=None, on=None, flip=False):
        crown, trunk_name, over = self.s.trees[kind]
        a = self.s.tree(crown + (f'_{look}' if look else ''), f't_{on}' if on else trunk_name, over)
        left = x - a.shape[1] / 2
        self.things.append((foot, left, foot - a.shape[0] + 1, a[:, ::-1] if flip else a))

    def wood(self, mask, kinds, seed, gap=(26, 15)):
        """one bit a tile; kind and place come from a hash. front row: trunks, else crowns"""
        rg = np.random.default_rng(seed)
        for j, y in enumerate(range(-20, self.h + 30, gap[1])):
            for x in range(-20 + (j % 2) * gap[0] // 2, self.w + 24, gap[0]):
                xx, yy = int(x + rg.integers(-3, 4)), int(y + rg.integers(-2, 3))
                r = rg.random()
                if not mask(xx / 16, yy / 16):
                    continue
                kind, look, on = kinds(xx, yy, r)
                flip = r * 7 % 1 > .5
                if not mask(xx / 16, (yy + gap[1] + 3) / 16):
                    self.tree(kind, xx, yy + 30 + int(r * 97 % 9) - 4, look, on, flip)
                else:
                    a = self.p[self.s.trees[kind][0] + (f'_{look}' if look else '')]
                    top = yy - 14 - a.shape[0] / 2
                    a = a[:, ::-1] if flip else a
                    self.things.append((yy + 30, xx - a.shape[1] / 2, top, a))

    def giant(self, x, foot, bark, far=False, seed=1):
        e = '_far' if far else ''
        self.put(f'root_{bark}{e}', x, foot)
        for y in range(foot - 48, -1, -48):
            self.put(f'mid_{bark}{e}', x, y, dy=foot - y)
        if bark == 'cherry' and not far:
            rg = np.random.default_rng(seed)
            for i, y in enumerate(range(foot - 40, -10, -17)):
                name = ('band_a', 'band_b')[i % 2]
                self.put(name, x - 14 + rg.integers(-12, 26), y, foot - y + .5, i % 3 == 0)

    def giant_stump(self, x, foot):
        self.put('root_red', x, foot)
        self.put('disc', x, foot - 26, dy=26.5)

    def great_tree(self, x, foot):
        for _, dx, dy in self.s.great:
            self.giant(x + dx, foot + dy, 'red')

    def him(self, x, foot, at=(11, 11)):
        self.things.append((foot, x - 8, foot - 31, cell(*at, 1, 2)))

    def draw(self):
        im = self.im.copy()
        for _, x, y, a in sorted(self.things, key=lambda t: t[0]):
            onto(im, a, x, y)
        im = im[:self.h, :self.w]
        return np.where(im == 0, 1, im).astype(np.uint8)


def near(pts, w):
    """a way: is a tile corner within w / 2 tiles of the line"""
    q = [np.array(p, float) for p in pts]
    for _ in range(3):
        cut = [v for a, b in zip(q, q[1:]) for v in (.75 * a + .25 * b, .25 * a + .75 * b)]
        q = [q[0]] + cut + [q[-1]]
    a, d = np.array(q[:-1]), np.array(q[1:]) - np.array(q[:-1])
    long = (d * d).sum(1) + 1e-9

    def inside(x, y):
        v = np.array([x, y]) - a
        t = np.clip((v * d).sum(1) / long, 0, 1)
        return np.hypot(*(v - t[:, None] * d).T).min() < w / 2
    return inside


def oval(cx, cy, rx, ry):
    return lambda x, y: np.hypot((x - cx) / rx, (y - cy) / ry) < 1


def any_of(*f):
    return lambda x, y: any(g(x, y) for g in f)


def smooth(cell_px, seed):
    n = noise(200, 340, cell_px, seed, 1)
    return lambda x, y: n[int(np.clip(y * 16, 0, 199)), int(np.clip(x * 16, 0, 339))]


def by_share(*table):
    def kind(x, y, r):
        return next((k + (None,) * (3 - len(k)) for top, k in table if r < top))
    return kind


# the accepted pictures, as they were laid

def road(p, width, islands=False):
    s = Scene(p)
    main = near([(-2, 7.7), (5, 7.5), (12, 6.9), (22, 6.7)], width)
    side = near([(12.6, 7), (14, 10), (13.4, 14)], 3)
    isle = any_of(oval(5.2, 7.4, 3.9, .9), oval(18.6, 6.7, 3.4, .9)) if islands else lambda x, y: 0
    way = lambda x, y: (main(x, y) or side(x, y)) and not isle(x, y)
    edge = lambda x: 7.2 - width / 2 - 1.5 + .5 * np.sin(x * .55 + 1)
    s.ground('grass', lambda x, y: y < edge(x) + .5, 3)
    s.ground('shade', lambda x, y: y < edge(x) - 1.1, 6)
    s.ground('moss', any_of(oval(4.4, 12.2, 3.6, 1.7), oval(18.5, 11.6, 2.8, 1.5)), 5)
    s.ground('road', way, 2)
    dark = any_of(oval(4.4, 12.2, 3.6 * 1.1, 1.7 * 1.1), oval(18.5, 11.6, 2.8 * 1.1, 1.5 * 1.1))
    corners = [(0, 0), (1, 0), (0, 1), (1, 1)]
    spots = [(x, y) for y in range(12) for x in range(20) if edge(x) + .6 < y < 10.4
             and not any(dark(x + i, y + j) or way(x + i, y + j) for i, j in corners)]
    np.random.default_rng(8).shuffle(spots)
    for at, n in zip(spots, ('hatch', 'fl0', 'hatch', 'fl2', 'sprout', 'hatch', 'fl1') * 2):
        s.tile(n, *at)
    s.lay('stones', (4, 7), (16, 6))
    s.lay('litter', (9, 6), (13, 9), (18, 7))
    if islands:
        s.lay('fl0', (4, 7))
        s.lay('sprout', (6, 7))
        s.lay('fl2', (18, 6))
        s.put('sun', 72, 124)
    s.wood(lambda x, y: y < edge(x) - .9, by_share(
        (.16, ('oak',)), (.36, ('linden',)), (.42, ('poplar',)), (.54, ('rowan',)),
        (.60, ('his', 'gold')), (1, ('his',))), 4)
    s.tree('chestnut', 42, 178)
    s.tree('rowan', 294, 176)
    if width < 7:
        s.put('sun', 262, int((7.2 + width / 2) * 16) + 20)
    s.him(150, 118)
    return s.draw()


def deep(p, kinds):
    s = Scene(p)
    edge = lambda x: 4.9 + .6 * np.sin(x * .5 + .6)
    s.ground('grass', lambda x, y: y < edge(x) + 1.4, 3)
    s.ground('shade', lambda x, y: y < edge(x) - .2, 6)
    s.ground('road', near([(-2, 9.6), (8, 9.4), (22, 8.8)], 5), 2)
    s.lay('stones', (15, 8))
    s.lay('litter', (5, 8), (11, 9))
    s.wood(lambda x, y: y < edge(x), kinds, 4)
    s.him(176, 150)
    return s.draw()


LED = by_share((.09, ('oak',)), (.17, ('rowan',)), (.22, ('poplar',)), (.27, ('his', 'gold')),
               (1, ('his',)))
_zone = smooth(110, 21)


def groves(x, y, r):
    v = _zone(max(x, 0) / 16, max(y, 0) / 16) + (r - .5) * .10 + x / 1600 - .1
    kind = ('oak' if v < .36 else 'his' if v < .50 else 'linden' if v < .62 else
            'rowan' if v < .72 else 'shorepine')
    return kind, None, 'birch' if kind == 'linden' and r < .5 else None


def mixed(x, y, r):
    kinds = ('his', 'linden', 'oak', 'rowan', 'chestnut', 'poplar', 'his', 'linden')
    return kinds[int(r * 8)], None, None


def leaf_kinds(p):
    im = np.full((180, 320), C['lime'], np.uint8)
    top = [(n, None, None) for n in p.trees]
    low = [(n, LOOKS[n], 'birch' if n == 'linden' else None) for n in p.trees]
    for y, row in ((88, top), (176, low)):
        art = []
        for n, look, on in row:
            crown, trunk_name, over = p.trees[n]
            crown += f'_{look}' if look else ''
            art.append(p.tree(crown, f't_{on}' if on else trunk_name, over))
        x, gap = 4, (314 - sum(a.shape[1] for a in art)) / (len(art) - 1)
        for a in art:
            onto(im, a, x, y - a.shape[0])
            x += a.shape[1] + gap
    return im


def shafts(im, at=((52, 20, 150, .55), (150, 26, 166, .55))):
    """light between the crowns, laid over in code: no tile"""
    yy, xx = np.mgrid[0:im.shape[0], 0:im.shape[1]]
    o = im.copy()
    for i, (x0, w, end, lean) in enumerate(at):
        c = x0 + yy * lean
        m = (abs(xx - c) < w / 2 + 1.5 * np.sin(i)) & (yy < end - ((xx - c) / (w / 2))**2 * 9)
        for a, b in (('green', 'lime'), ('rust', 'orange'), ('wine', 'rust'), ('orange', 'sand')):
            o[m & (im == C[a])] = C[b]
    return o


def middle(p):
    s = Scene(p, 'green')
    s.ground('shade', lambda x, y: y < 5.0 + .5 * np.sin(x * .7), 1, share=.5)
    s.lay('green_a', (3, 8), (12, 8), (16, 10), (8, 10), (1, 9))
    s.lay('green_b', (6, 8), (10, 7), (14, 10), (18, 9))
    s.lay('litter', (5, 9), (13, 7), (11, 10))
    for x, f in ((26, 80), (128, 70), (212, 76), (306, 80)):
        s.giant(x, f, 'red', True)
    s.giant(70, 112, 'red')
    s.giant(290, 136, 'red')
    s.giant_stump(190, 120)
    s.put('tufts', 116, 116)
    s.put('tuftg', 236, 134)
    s.him(148, 146)
    return shafts(s.draw())


def heath(p):
    s = Scene(p, 'green')
    n = smooth(90, 5)
    s.ground('heather', lambda x, y: n(x, y) > .50 or oval(15, 10, 5, 3)(x, y), 2)
    s.ground('road', near([(-1, 9), (6, 8.4), (11, 5.6), (21, 4.8)], 5), 3)
    s.lay('stones', (8, 7), (15, 4))
    for name, x, f in (('birch', 40, 84), ('birch', 66, 98), ('pine', 118, 66), ('pine', 140, 58),
                       ('birch', 292, 150)):
        s.put(name, x, f)
    s.tree('rowan', 232, 158)
    s.tree('his', 262, 172, 'gold', 'birch')
    s.tree('shorepine', 90, 177)
    s.put('rock', 186, 138)
    s.put('rock', 198, 144)
    s.him(178, 92)
    return s.draw()


def coast(p):
    s = Scene(p)
    s.ground('beach', lambda x, y: y > 3.6 + .5 * np.sin(x * .6), 1)
    s.ground('flat', lambda x, y: y > 7.4 + .7 * np.sin(x * .42 + 1), 2)
    s.ground('pool', any_of(oval(14, 9.6, 3.2, 1.1), oval(3.4, 10.2, 1.8, 1)), 3)
    s.ground('grass', lambda x, y: y < 2.2, 3, ())
    s.ground('shade', lambda x, y: y < .8, 3, ())
    s.wood(lambda x, y: y < 1.5 + .5 * np.sin(x * .8),
           by_share((.45, ('shorepine',)), (.8, ('his',)), (1, ('oak',))), 5, (30, 15))
    s.tree('shorepine', 58, 114)
    s.tree('shorepine', 236, 122, flip=True)
    s.tree('linden', 280, 108, 'silver', 'birch')
    s.put('rock', 92, 118)
    s.put('rock', 212, 128)
    for x, y in ((118, 74), (126, 78), (131, 72), (166, 80), (173, 76), (196, 70)):
        s.put('reeds', x, y)
    s.him(160, 130)
    return s.draw()


def start(p):
    s = Scene(p, 'green')
    lawn = lambda x, y: np.hypot((x - 10) / 8.5, (y - 8.6) / 3.2) < 1 + .06 * np.sin(x * 2)
    s.ground('lawn', lawn, 1)
    s.ground('shade', lambda x, y: y < 3.4 + .4 * np.sin(x * .8), 1, share=.5)
    s.ground('road', any_of(near([(10, 7), (10.4, 9), (10, 13)], 5),
                            near([(10, 7.4), (5, 8.6), (-2, 9.6)], 5),
                            near([(10, 7.4), (15, 8.4), (22, 9.4)], 5)), 3)
    s.great_tree(160, 86)
    s.lay('fl0', (3, 6), (16, 6))
    s.lay('fl2', (5, 10))
    s.put('sun', 70, 170)
    s.put('bush', 258, 172)
    s.put('tuftg', 40, 120)
    s.put('tufts', 288, 122)
    s.him(160, 140)
    return s.draw()


GUST = (52, 104)


def wind(f, x):
    u = (f - GUST[0]) / (GUST[1] - GUST[0])
    return np.exp(-(((x + 70) - u * 460) / 70)**2) if 0 <= u <= 1 else 0.


def swayed(a, f, phase, x):
    """the top row stays, the lowest goes furthest: 1.7 px of its own, 9 px in the gust"""
    h, w = a.shape
    o = np.zeros((h, w + 24), np.uint8)
    for y in range(h):
        t = y / h
        own = 1.7 * t * np.sin(TAU * f / 44 + phase - t * 1.4)
        o[y, 12 + int(round(own + 9 * wind(f, x) * t * t)):][:w] = a[y]
    return o


def strands_of():
    rg = np.random.default_rng(3)
    far, front = [], []
    for i, x in enumerate(range(2, 330, 15)):
        far.append((f'strand{i % 3}_far', x + int(rg.integers(-4, 5)),
                    -44 + int(rg.integers(-14, 14)), rg.random() * 6))
    depth = noise(1, 360, 70, 9)[0]
    for x in range(-2, 330, 8):
        front.append((f'strand{int(rg.integers(3))}', x + int(rg.integers(-3, 4)),
                      int(-58 + depth[x + 10] * 74 + rg.integers(-10, 11)), rg.random() * 6))
    for x in range(-4, 330, 6):
        front.append((f'strand{int(rg.integers(3))}', x + int(rg.integers(-2, 3)),
                      int(rg.integers(-66, -46)), rg.random() * 6))
    return far, front


def in_the_air(p, s, f, frames=176):
    a = p.p['falling']
    one = [a[i // 4 * 4:i // 4 * 4 + 4, i % 4 * 4:i % 4 * 4 + 4] for i in range(16)]
    small, big = one[:8], one[8:]
    rg, n = np.random.default_rng(5), 130
    xs, feet, start_at = rg.uniform(-20, 330, n), rg.uniform(74, 186, n), rg.random(n)
    swing, wide = rg.uniform(0, TAU, n), rg.uniform(5, 12, n)
    for i in range(n):
        q = (start_at[i] + f / frames * (2 if i % 3 else 3)) % 1
        h = (1 - q) * (feet[i] + 8)
        x = xs[i] + wide[i] * np.sin(TAU * q * 3 + swing[i]) + 16 * q
        x += 26 * wind(f, x) * (h > 3)
        bit = (small if feet[i] < 150 or i % 2 else big)[int(i + f * .3) % 8]
        s.things.append((feet[i], x, feet[i] - h, bit))
    u = (f - GUST[0]) / (GUST[1] - GUST[0])
    for i in range(46):
        v = u * 1.25 - (i * .618) % 1 * .30
        if not 0 < v < 1:
            continue
        z, x = 112 + (i * 37 % 62), -40 + v * 430 + 10 * np.sin(i)
        lift = (6 + i * 13 % 24) * np.sin(np.pi * v)**.8 + 4 * np.sin(x / 19 + i)
        s.things.append((z, x, z - max(0, lift), small[int(i + f * .6) % 8]))


def sakura(p, f=60):
    s = Scene(p, 'green')
    s.ground('shade', lambda x, y: y < 5.0 + .5 * np.sin(x * .7 + 2), 1, share=.5)
    s.ground('lawn', oval(10.6, 8.4, 4.4, 1.8), 1)
    s.lay('green_a', (3, 8), (16, 10), (7, 10))
    heaps = any_of(oval(4.6, 7., 3.8, 1.1), oval(17.2, 8.1, 3.6, 1.2), oval(14, 11.4, 3.4, 1.7),
                   oval(3, 10.8, 2.4, 1.1))
    s.ground('heaps', lambda x, y: y > 5 and heaps(x, y), 2)
    s.ground('heaps_deep', any_of(oval(4.6, 7., 2.6, .8), oval(17.4, 8.1, 2.5, .8)), 3)
    s.lay('petal', (9, 9), (12, 7), (7, 8), (10, 10), (5, 9), (8, 7))
    for x, foot in ((10, 78), (126, 74), (204, 80)):
        s.giant(x, foot, 'cherry', True)
    for x, foot, seed in ((66, 112, 3), (278, 130, 4), (-14, 222, 6)):
        s.giant(x, foot, 'cherry', False, seed)
    s.him(146, 146, (57 + f // 8 % 2, 0))
    far, front = strands_of()
    for foot, row in ((90, far), (400, front)):
        for name, x, y, phase in row:
            s.things.append((foot, x - 20, y, swayed(p.p[name], f, phase, x)))
    in_the_air(p, s, f)
    return s.draw()


PICTURES = {
    'road-5': lambda p: road(p, 5), 'road-7-islands': lambda p: road(p, 7, True), 'heath': heath,
    'beach-pine': coast, 'wood-led': lambda p: deep(p, LED),
    'wood-groves': lambda p: deep(p, groves),
    'wood-mixed': lambda p: deep(p, mixed), 'leaf-kinds': leaf_kinds, 'middle-shafts': middle,
    'sakura-wood': sakura, 'start-tree': start}


def differ(p, name):
    im = picture(p, name)
    return int((im != indexed(PICKS + name + '.png')).sum()), im


def picture(p, name):
    return PICTURES[name](p)


def check():
    p = Set()
    art = p.art
    drawn = [t for _, _, t in tiles(art) if t.any()]
    print('new tiles', len(drawn), 'of', MOST_NEW, 'at most; png', art.shape[1], 'x', art.shape[0])
    twice = len(drawn) - len({same(t) for t in drawn})
    print('tiles equal, mirrored or recoloured inside the set:', twice)
    known = {}
    for x, y, t in tiles(_sheet):
        if (t > 0).sum() > 8 and t.max() < 16:
            known[min(t.tobytes(), t[:, ::-1].tobytes())] = x, y
    keys = [min(t.tobytes(), t[:, ::-1].tobytes()) for t in drawn]
    again = [known[k] for k in keys if k in known]
    print('tiles of more than 8 px that are on the sheet already:', len(again), again)
    long = [l for l in open(HERE + 'land.txt') if len(l) > 101]
    os.makedirs(RELAID, exist_ok=True)
    bad = 0
    for name in PICTURES:
        n, im = differ(p, name)
        bad += n
        Image.fromarray(PAL[im]).save(f'{RELAID}{name}.png')
        print(f'{name:16} px that differ: {n}')
    ok = not (bad or twice or again or long or len(drawn) > MOST_NEW)
    print('check', 'ok' if ok else 'failed')
    return ok


def bite():
    whole = Set()
    names = [n for n in whole.p if ':' not in n]
    unseen = []
    for n in names:
        if (np.roll(whole.p[n], 1, 1) == whole.p[n]).all():
            print(f'{n:20} one colour, a shift changes nothing')
            continue
        p = Set(n)
        rise = {k: d for k in PICTURES if (d := differ(p, k)[0])}
        if not rise:
            unseen.append(n)
        print(f'{n:20}', ' '.join(f'{k} {d}' for k, d in rise.items()) or 'in no picture')
    print('in no picture:', *unseen)


if __name__ == '__main__':
    if sys.argv[1:] == ['bite']:
        bite()
    else:
        draw()
        sys.exit(not check())
