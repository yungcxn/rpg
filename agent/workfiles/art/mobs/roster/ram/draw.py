# draw.py: the ram from the parts of ../../ram/body.py -> cells.txt (change poses here)
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.dont_write_bytecode = True; sys.path.insert(0, os.path.join(D, '..', '..', 'ram'))
from body import *
D = os.path.dirname(os.path.abspath(__file__))
def cloak(x=0, top=-20, low=-7, wide=7.4, drop=4):         # the fleece from before or behind: a hump with torn hems
    return tube((x + .5, top, 6), (x, top + 6.5, wide), smooth=False) | {q for k, a in enumerate((-5.5, -2, 2, 5.5)) for q in poly((x + a - 2.3, low - 2), (x + a + 2.3, low - 2), (x + a - .5, low + drop - k % 2 * 1.5))}
def hoof(f, x, y, h=6, far=False):
    f.solid(tube((x, y - h, 2), (x, y - 2, 1.4), smooth=False), *(('w', 'w', 'w') if far else SKIN), up=1); f.part({(math.floor(x) + i - 1, math.floor(y) - 1 - j) for i in (0, 1) for j in (0, 1)}, 'k', False)
CURL = ((2.6, -23, 2.2), (6.5, -27, 2.7), (11.5, -25, 2.8), (13.2, -18.5, 2.6), (10.5, -13, 2.1), (7.5, -11, 1.5), (9.5, -8.2, 1))
def curls(f, x, y, k=1, back=False):
    for s in (-1, 1):
        r = [(x + s * a * k, y + 23 + b * k, c) for a, b, c in (CURL[:-2] if back else CURL)]; r = [(a, b + 23 * k - 23, c) for a, b, c in r]; horn(f, r, 3.2, (s, 0))
def mask(f, x, y):                                          # brow at y, muzzle 16 below
    f.solid(poly((x - 4, y), (x + 4, y), (x + 4.5, y + 6), (x + 2, y + 16), (x - 2, y + 16), (x - 4.5, y + 6)), *SKIN, up=1); f.mark({(x + a, y + b) for a in (-1, 0) for b in range(3, 12)}, 'o')
def eyes(f, x, y):
    for a in (-4, 3): f.px[x + a, y + 5] = 'W'; f.px[x + a, y + 4] = 'k'
    for a in (-3, 2): f.px[x + a, y + 5] = f.px[x + a, y + 4] = 'k'
    for a, b in ((-1, 14), (0, 14), (-1, 15), (0, 15)): f.px[x + a, y + b] = 'k'
def down(i):
    f = Fig(); d = -i; hoof(f, -4, (0, 0)[i]); hoof(f, 4, (0, -3)[i]); f.solid(cloak(0, -20 + d, -7 + d), *FLEECE, d=3, up=1); mask(f, 0, -23 + d); curls(f, 0, -23 + d); eyes(f, 0, -23 + d); return f.cell()
def wind_down():             # the forehead almost on the turf, the rump up behind it, one hoof scraping
    f = Fig(); hoof(f, 5, -4, 8, True); hoof(f, -5, 0, 7); f.solid(cloak(0, -22, -12, 8.4), *FLEECE, d=3, up=1); mask(f, 0, -17); curls(f, 0, -17); eyes(f, 0, -17)
    f.part(tube((8, -8, 2), (11, -4, 1.5), (9, -1.5, 1.2), smooth=False), 'u'); f.part({(8, -1), (9, -1), (10, -1), (8, -2), (9, -2)}, 'k', False); return f.cell()
def hit_down():              # the horns before everything, both hooves thrown up beside them
    f = Fig(); f.solid(cloak(0, -25, -17, 7.8), *FLEECE, d=3, up=1)
    for s in (-1, 1): f.solid(tube((s * 4, -13, 2.4), (s * 9, -7, 1.8), (s * 8, -3, 1.4), smooth=False), *SKIN, up=1); f.part({(math.floor(s * 8) + a, -2 - b) for a in (-1, 0, 1) for b in (0, 1)}, 'k', False)
    mask(f, 0, -18); curls(f, 0, -18, 1.12); eyes(f, 0, -18); return f.cell()
def rump(f, y):
    f.solid(poly((-2, y - 1), (2, y - 1), (3, y + 3), (1, y + 7), (-1, y + 7), (-3, y + 3)), 'n', 'u', 'u', up=1, edge=False); f.mark({(-5, y - 3), (-4, y - 3), (-4, y - 4), (3, y - 4), (4, y - 4), (4, y - 3)}, 'u')
def up(i):
    f = Fig(); d = -i; hoof(f, -4, 0); hoof(f, 4, (0, -3)[i]); curls(f, 0, -27 + d, 1, True); f.solid(poly((-4, -29 + d), (3, -29 + d), (4, -22 + d), (-5, -22 + d)), *SKIN, up=1); f.solid(cloak(0, -18 + d, -6 + d, 7.8), *FLEECE, d=3, up=1); rump(f, -15 + d); return f.cell()
def wind_up():               # the haunches wide and high, the head gone down behind them
    f = Fig(); hoof(f, -6, 0, 8); hoof(f, 6, -4, 7); curls(f, 0, -22, 1, True); f.solid(cloak(0, -20, -7, 8.8), *FLEECE, d=3, up=1); rump(f, -18); return f.cell()
def hit_up():
    f = Fig(); curls(f, 0, -33, 1.1, True); f.solid(poly((-4, -35), (3, -35), (4, -28), (-5, -28)), *SKIN, up=1)
    f.solid(cloak(0, -25, -13, 7), *FLEECE, d=3, up=1); rump(f, -21)
    for s in (-1, 1): f.solid(tube((s * 4, -10, 2.8), (s * 8, -6, 2), (s * 7, -2.5, 1.4), smooth=False), *SKIN, up=1); f.part({(s * 7 + a, -1 - b) for a in (-1, 0, 1) for b in (0, 1)}, 'k', False)
    return f.cell()
SCRAPE = dict(body=L((5, -17, 6), (10, -16, 6), (16, -13.5, 6.6), (21, -14, 5)), head=(26, -12), turn=34, hf=L((8, -11), (9, -6), (10, -2)), ff=L((20, -9), (22, -6), (21, -2)), hn=L((3, -12), (-1, -6), (1, -2)), fn=L((16, -9), (12, -5), (7, -2)))
DAZED = dict(body=L((5, -13, 6), (10, -13, 6), (16, -13, 6.4), (20, -14, 5)), head=(23, -15), turn=52, hf=L((8, -9), (12, -6), (14, -2)), ff=L((20, -9), (26, -6), (29, -2)), hn=L((3, -9), (-2, -6), (-4, -2)), fn=L((15, -9), (12, -5), (15, -2)))
def right(p, dx=-13): return Cell({(x + dx, y): c for (x, y), c in ram(p).px.items()})
def fallen():                # on its side, all four legs out towards us
    f = Fig()
    for a, b, c in (((6, -9), (4, -13), (-1, -16)), ((17, -9), (20, -14), (26, -16))): f.solid(tube((*a, 2.2), (*b, 1.6), (*c, 1.3), smooth=False), 'w', 'w', 'w'); f.part({(math.floor(c[0]) + i, math.floor(c[1]) + j) for i in (-1, 0, 1) for j in (0, -1)}, 'k', False)
    f.solid(tube((4, -7, 5.6), (10, -7, 6.2), (17, -7, 6), (22, -7, 4.6)), *FLEECE, d=3, up=1)
    for a, b, c in (((5, -4), (3, 0), (-3, 1)), ((17, -4), (21, 0), (27, 2))): f.solid(tube((*a, 2.4), (*b, 1.7), (*c, 1.4), smooth=False), *SKIN, up=1); f.part({(math.floor(c[0]) + i, math.floor(c[1]) + j) for i in (-1, 0, 1) for j in (0, 1)}, 'k', False)
    h, t = (29, -5), 12; f.solid(poly(*HEAD, at=h, turn=t), *SKIN, d=2, up=1); horn(f, [(*on(h, t, x, y), r) for x, y, r in RING], 3.2); e = on(h, t, 4.6, -.4); e = (math.floor(e[0]), math.floor(e[1])); f.px[e] = f.px[e[0] + 1, e[1]] = 'k'
    return Cell({(x - 15, y): c for (x, y), c in ink(f.px).items()})
F = dict(walk1_d=down(0), walk2_d=down(1), wind_d=wind_down(), hit_d=hit_down(), walk1_r=right(STAND), walk2_r=right(walk(2, STAND, stride=4)), wind_r=right(SCRAPE), hit_r=right(REACH),
         walk1_u=up(0), wind_u=wind_up(), hit_u=hit_up(), dazed=right(DAZED), dead=fallen())
with open(f'{D}/cells.txt', 'w') as f:
    f.write('# made by draw.py: change the poses there\n')
    for n, c in F.items():
        x0, x1 = min(x for x, _ in c.px), max(x for x, _ in c.px); y0, y1 = min(y for _, y in c.px), max(y for _, y in c.px)
        f.write(f'cell {n} at {-x0} {-y0} noink\n' + '\n'.join(''.join(c.px.get((x, y), '.') for x in range(x0, x1 + 1)) for y in range(y0, y1 + 1)) + '\n')
    f.write('''cell walk2_u like walk1_u
cell fx_leaf1 at 2 2
.gsg.
gsggn
.gnn.
cell fx_leaf2 at 2 1
ggg...
.gssgn
..gnn.
''')
