"""furnace.py: The Furnace. "Somebody left the oven door open." A hunched, plated beast that carries an oven: a hump far over a low hung wedge of a head, bent arms dug in the ground, rib bones like the bars of a grate over
the fire in his chest, burnt wings whose finger bones are the chimneys. Drawn flat, not in 3d: paint empties the kit's px and lays masses back to front, all cut from hard cornered shapes (poly: corners, bone: x, y, half
width along a bent line), each lit from the upper left and inked round; heads and claws are letters by hand. st: (how far the grate stands open 0 to 3, the flame's flicker 0 1, the chimneys' age 0 none to 8). m = -1 mirrors."""
import functools, math
from PIL import Image, ImageDraw
from scene import *
FORM = {2: Form(2), 3: Form(3)}
Q, W, H, OX, OY = 6, 112, 100, 56, 80                # masses are cut out of a picture Q times as fine
RISE = (0, 0, 1, 1, 1, 1, 0, 0)                      # the breath, px up
def cut(draw):
    im = Image.new('L', (W * Q, H * Q)); draw(ImageDraw.Draw(im)); q = im.resize((W, H), Image.BOX).load()
    return frozenset((x - OX, y - OY) for x in range(W) for y in range(H) if q[x, y] > 120)
at = lambda p: ((p[0] + OX + .5) * Q, (p[1] + OY + .5) * Q)
@functools.lru_cache(None)
def poly(*pts): return cut(lambda d: d.polygon([at(p) for p in pts], fill=255))
@functools.lru_cache(None)
def bone(*pts):                                      # straight pieces, a hard knot at each bend
    def draw(d):
        for (a, b, r), (x, y, s) in zip(pts, pts[1:]):
            n = math.hypot(x - a, y - b) or 1; u, v = (b - y) / n, (x - a) / n
            d.polygon([at(p) for p in ((a + u * r, b + v * r), (x + u * s, y + v * s), (x - u * s, y - v * s), (a - u * r, b - v * r))], fill=255)
        for x, y, r in pts[1:-1]: d.polygon([at(p) for p in ((x - r, y), (x, y - r), (x + r, y), (x, y + r))], fill=255)
    return cut(draw)
def up(s, d, a=0): return frozenset((x + a, y - d) for x, y in s) if d or a else s
mir = lambda m, pts: pts if m > 0 else [(-p[0], *p[1:]) for p in pts]
class Sheet(dict):
    def lay(s, m, tone='rw', shade=(2, 2), ink=True):  # a mass: tone its lit letter and its dark one, shade: how far in from the lower right the dark reaches
        if ink: s.update({(x + a, y + b): 'k' for x, y in m for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + a, y + b) not in m})
        s.update({(x, y): tone[(x + shade[0], y + shade[1]) not in m] for x, y in m}); return m
    def soft(s):                                     # ink between two lit reds turns wine, so the plates stay one hide; the head comes after and keeps its line
        old = dict(s); near = lambda x, y: ((old.get((x + a, y + b)), old.get((x - a, y - b))) for a, b in ((1, 0), (0, 1)))
        s.update({(x, y): 'w' for (x, y), c in old.items() if c == 'k' and ('r', 'r') in near(x, y) and all((x + a, y + b) in old for a in (-1, 0, 1) for b in (-1, 0, 1))})
    def grid(s, rows, x, y, flip=False):             # letters by hand, x y their upper left; a dot leaves what is there
        for j, r in enumerate(rows):
            for i, c in enumerate(r[::-1] if flip else r):
                if c != '.': s[x + i, y + j] = c
# ---- by hand
FACE3 = """
...kk.....kk...
..krrkk.kkrrk..
.krrrrkkkrrrrk.
krrrrrkrkrrrrwk
krkkrrkrkrrkkwk
kkkkkrrrrrkkkkk
kkoookkrkkoookk
.kwkkokrkokkwk.
.kwwkkrrrkkwwk.
..kwkrrrrrkwk..
...kkrrrrwkk...
..kkrrrrrrwkk..
..krkrrrrkrwk..
..krrrkkkrrwk..
.kWkrkWkWkrkWk.
.kWkkwWkWwkkWk.
kkWkWkwwwkWkWkk
kwWWWwwwwwWWWwk
kwwWwwwwwwwWwwk
.kwwwwwwwwwwwk.
..kkwwwwwwwkk..
....kkkkkkk....""".split()
SIDE3 = """
..kkkkk...............
.krrrrrkkk............
krrrrrrrrrkkk.........
krrkkkkrrrrrrkkk......
krwkkkkkkrrrrrrrkkkk..
krrwkooookkrrrrrrrrrk.
krrrwkkkkrrrrrrrrrkrrk
kwrrrrrrrrrkrrrrrrrrrk
.kwwrrrwwrkWkrrrrkkkwk
.kwwwwkkkkkWkkkkkWkWk.
..kwwwkWkWkWWkWkkWkWWk
..kwwwwWWwWwWWwWkWWwWk
...kwwwwwwwwwwwwwwwwwk
....kkkwwwwwwwwwwwwkk.
.......kkkkkkkkkkkk...""".split()
FACE2 = """
...k...k...
..krk.krk..
.krrrkrrrk.
krrrrrrrrwk
kkkrrkrrkkk
koookrkoook
.kkwrrrwkk.
..kkrrrkk..
.kkrrrrwkk.
.krkrrkrwk.
.kkrkkkrkk.
.kWkWkWkWk.
kkWwwwwwWkk
kwwwwwwwwwk
.kwwwwwwwk.
..kkkkkkk..""".split()
SIDE2 = """
..kkkk...........
.krrrrkkk........
krrrrrrrrkk......
krrkkkkrrrrkkkk..
krrwkoookrrrrrrk.
krrrwkkkrrrrrrkrk
.kwrrrrrkrrrrrrrk
.kwwrwwkWkrrrkkwk
..kwwkkkWkkkkWkk.
..kwwwkWWwWkkWWk.
...kwwwwwwwwwwwk.
....kkkkkkkkkkk..""".split()
HAND = """
..kkkkkk...
.krrkrrkkk.
krrkrrkrrwk
ksskssksskk
kskkskkskuk
.k..k..k.k.""".split()
HAND2 = """
.kkkkkk..
krkrrkrkk
kskssksuk
kskkskkuk
.k..k..k.""".split()
CLUB3 = """
....kk.......
...krrk.kkk..
.kkkrrrkrrk..
krrrrrkorrkk.
.krrrrkokrrrk
..krrrokrrrk.
kkrrrkokrrwk.
krrrrkookrwkk
.kkrrrkokrrwk
..krrrkkrwwk.
.krwkwwwwkk..
..kk.kkkk....""".split()
CLUB2 = """
...kk.....
..krrkkk..
.kkrrkrrk.
krrrkorrwk
.krrkorwk.
.krrrkorwk
krrrrkorwk
.kkrrrkwk.
...kkkkk..""".split()
FLAMES = [['..k..', '.kok.', '.kok.', 'koWok', 'koWok'], ['..k..', '..k..', '.kok.', '.kok.', 'kookk', 'koWok', 'koWok', '.kWk.'], ['.k...', '.kk..', '.kok.', '.kook', 'kookk', 'koWok', 'koWok', '.kWk.'], ['..k..', '.kwk.', '.kwk.', 'kwwk.', '.kok.', '.kok.'], ['.k...', '.kk..', 'kwk..', '.kwk.', '..k..']]
def stacks(s, hub, fingers, st, d, late, web=.85, deep=.45, rag=()):  # fingers: (knuckle, tip) from the front one back; the skin hangs in rags between them. web: how far out it still holds, deep: how far in the tears go, rag: gaps burnt away
    hx, hy = hub; hy -= d; F = [((a, b - d), (x, y - d)) for (a, b), (x, y) in fingers]; on = lambda p, q, t: (p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t)
    for j, (k, l) in enumerate(zip(F, F[1:])):
        w = .1 if j in rag else web; p, q = on(*k, w), on(*l, w * .8); hem = lambda t, r: on((hx, hy), on(p, q, t), r)
        s.lay(poly((hx, hy), k[0], p, hem(.22, .9), hem(.42, 1), hem(.58, 1 - deep), hem(.75, .92), q, l[0]), 'rw' if (j + late // 2) % 2 else 'ww', (2, 1))
    for j, (k, t) in enumerate(F):
        m = s.lay(bone((hx, hy, 1.7), (*k, 1.4), (*t, 1)), 'rw', (1, 1)); s.update({q: 'wk'[(q[0] + 1, q[1]) not in m] for q in m if math.dist(q, t) < 4.5})
        x, y = round(t[0]), round(t[1]); s.grid(['oo'], x - 1, y); a = st[2] - late - j
        if 0 < a <= 5: g = FLAMES[a - 1]; s.grid(g, x - 3, y - len(g) + 1)
def fire(s, hole, st, x, y, h, w):                   # behind the ribs, x y its foot, h high, w half as wide: an ember bed at rest, then a flame in tongues, white only in its core
    o, f, _ = st; s.lay(hole, 'kk'); t = (.6, .65, .85, 1)[o]; g = -1 if f else 1
    def tongue(a, h, c, base=0): s.update({q: c for q in poly(*((x + p * a * w * g, y - base - b * h * t) for p, b in ((-1, 0), (-.95, .45), (-1.05, 1), (-.6, .62), (-.45, .85), (-.15, .5), (.1, .74), (.35, .5), (.6, .92), (.68, .55), (1, .8), (.9, .3), (1, 0)))) & hole})
    tongue(1, h * (1 if o else 1.5), 'r')
    tongue(.8, h * .84, 'o')
    if o > 1: s.update({q: 'W' for q in poly(*((x + a * w * g, y - 2 - b * h) for a, b in ((-.22, .05), (-.25, .24), (0, .62), (.2, .24), (.2, .05), (0, -.06)))) & hole})
def plates(s, rows, d, shade=(1, 2)):
    for p in rows: s.lay(up(poly(*p), d), 'rw', shade)
# ---- the beasts
def front3(s, st, d, i):
    o = st[0]; c = d + max(0, o - 1); e = (0, .4, .8, 1)[o]
    s.lay(bone((10, -8, 4), (19, -3, 3), (25, -3, 2.4), (28, -8, 1.8)), 'rw'); s.grid(CLUB3, 20, -21, True)
    stacks(s, (-9, -25), (((-9, -36), (-10, -43)), ((-20, -35), (-24, -41)), (((-24, -25), (-28, -28)))), st, c, 0, .9, .3)
    stacks(s, (9, -25), (((13, -36), (12, -39)), ((22, -34), (24, -42)), ((26, -27), (31, -33))), st, c, 2, .85, .5)
    for m in (1, -1): s.lay(poly(*mir(m, [(8, -10), (14, -12), (14, -5), (11, -1), (7, -1)])), 'wk', (1, 1)); s.grid(HAND2, 6 if m > 0 else -14, -3, m < 0)
    s.lay(up(poly((-17, -20), (-15, -28), (-8, -33), (0, -35), (8, -33), (15, -28), (17, -20), (13, -8), (9, -5), (-9, -5), (-13, -8)), d), 'rw', (2, 3))
    hole = up(poly((-6, -24), (6, -24), (13, -21), (13, -10), (9, -4), (6, -6), (3, -3), (-2, -5), (-6, -3), (-9, -5), (-13, -10), (-13, -21)), d); fire(s, hole, st, 0, -3 - d, 12, 9)
    for m in (-1, 1):
        g = lambda *r: mir(m, r); cutoff = m > 0
        for r in (g((11, -21, 1), (15, -14, 1.2), *(((12 + 2 * e, -5, .5),) if cutoff else ((14 + e, -11, 1.3),))), g((8, -21, 1), (10 + 3 * e, -13, 1.2), *(((9 + 4 * e, -10, 1.3),) if cutoff else ((7 + 5 * e, -3, .5),))), g((4 + 2 * e, -18, 1), (5 + 5 * e, -9, 1.2), (2 + 7 * e, -1 - 2 * e, .5))): s.lay(up(bone(*r), d), 'su', (1, 1))
    for m in (1, -1):
        g = lambda *r: mir(m, r)
        s.lay(up(bone(*g((16, -24, 4.6), (21 - (m > 0), -15, 3.4))), d), 'rw', (2, 2)); s.lay(bone(*g((21 - (m > 0), -15 - d, 3), (17, -5, 2.4), (17, -2, 2.8))), 'rw', (2, 1)); s.lay(up(poly(*g((18, -17), (22, -19), (27 - 2 * (m > 0), -11), (20, -11))), d), 'rw', (1, 1))
        s.grid(HAND, 12 if m > 0 else -22, -4, m < 0)
    s.lay(up(poly((-9, -20), (-9, -33), (9, -33), (9, -20)), c), 'wk', (1, 1))
    plates(s, [((-5, -27), (-8, -34), (-4, -39), (-1, -35), (0, -28)), ((0, -28), (1, -35), (5, -38), (8, -33), (5, -27))], c)
    plates(s, [((-11, -21), (-13, -29), (-20, -31), (-19, -27), (-25, -19), (-18, -17)), ((-6, -27), (-8, -34), (-13, -36), (-13, -33), (-20, -29), (-12, -22))], c)
    plates(s, [((11, -21), (13, -28), (21, -29), (19, -25), (25, -20), (18, -17)), ((6, -27), (7, -33), (11, -37), (13, -32), (18, -30), (12, -22))], c)
    s.lay(up(bone((-5, -24, 2.6), (-12, -25, 2.4), (-18, -29, 1.6), (-19, -36, .3)), c), 'su', (1, 1)); s.lay(up(bone((5, -24, 2.6), (12, -25, 2.4), (14, -27, 2)), c), 'su', (1, 1))
    s.soft(); s.grid(FACE3, -7, -31 - c)
# ---- the beasts
def front3(s, st, d, i):
    o = st[0]; c = d + max(0, o - 1); e = (0, .4, .8, 1)[o]
    s.lay(bone((10, -8, 4), (19, -3, 3), (25, -3, 2.4), (28, -8, 1.8)), 'rw'); s.grid(CLUB3, 20, -21, True)
    stacks(s, (-9, -25), (((-9, -36), (-10, -43)), ((-20, -35), (-24, -41)), (((-24, -25), (-28, -28)))), st, c, 0, .9, .3)
    stacks(s, (9, -25), (((13, -36), (12, -39)), ((22, -34), (24, -42)), ((26, -27), (31, -33))), st, c, 2, .85, .5)
    for m in (1, -1): s.lay(poly(*mir(m, [(8, -10), (14, -12), (14, -5), (11, -1), (7, -1)])), 'wk', (1, 1)); s.grid(HAND2, 6 if m > 0 else -14, -3, m < 0)
    s.lay(up(poly((-17, -20), (-15, -28), (-8, -33), (0, -35), (8, -33), (15, -28), (17, -20), (13, -8), (9, -5), (-9, -5), (-13, -8)), d), 'rw', (2, 3))
    hole = up(poly((-6, -24), (6, -24), (13, -21), (13, -10), (9, -4), (6, -6), (3, -3), (-2, -5), (-6, -3), (-9, -5), (-13, -10), (-13, -21)), d); fire(s, hole, st, 0, -3 - d, 12, 9)
    for m in (-1, 1):
        g = lambda *r: mir(m, r); cutoff = m > 0
        for r in (g((11, -21, 1), (15, -14, 1.2), *(((12 + 2 * e, -5, .5),) if cutoff else ((14 + e, -11, 1.3),))), g((8, -21, 1), (10 + 3 * e, -13, 1.2), *(((9 + 4 * e, -10, 1.3),) if cutoff else ((7 + 5 * e, -3, .5),))), g((4 + 2 * e, -18, 1), (5 + 5 * e, -9, 1.2), (2 + 7 * e, -1 - 2 * e, .5))): s.lay(up(bone(*r), d), 'su', (1, 1))
    for m in (1, -1):
        g = lambda *r: mir(m, r)
        s.lay(up(bone(*g((16, -24, 4.6), (21 - (m > 0), -15, 3.4))), d), 'rw', (2, 2)); s.lay(bone(*g((21 - (m > 0), -15 - d, 3), (17, -5, 2.4), (17, -2, 2.8))), 'rw', (2, 1)); s.lay(up(poly(*g((18, -17), (22, -19), (27 - 2 * (m > 0), -11), (20, -11))), d), 'rw', (1, 1))
        s.grid(HAND, 12 if m > 0 else -22, -4, m < 0)
    s.lay(up(poly((-9, -20), (-9, -33), (9, -33), (9, -20)), c), 'wk', (1, 1))
    plates(s, [((-5, -27), (-8, -34), (-4, -39), (-1, -35), (0, -28)), ((0, -28), (1, -35), (5, -38), (8, -33), (5, -27))], c)
    plates(s, [((-11, -21), (-13, -29), (-20, -31), (-19, -27), (-25, -19), (-18, -17)), ((-6, -27), (-8, -34), (-13, -36), (-13, -33), (-20, -29), (-12, -22))], c)
    plates(s, [((11, -21), (13, -28), (21, -29), (19, -25), (25, -20), (18, -17)), ((6, -27), (7, -33), (11, -37), (13, -32), (18, -30), (12, -22))], c)
    s.lay(up(bone((-5, -24, 2.6), (-12, -25, 2.4), (-18, -29, 1.6), (-19, -36, .3)), c), 'su', (1, 1)); s.lay(up(bone((5, -24, 2.6), (12, -25, 2.4), (14, -27, 2)), c), 'su', (1, 1))
    s.soft(); s.grid(FACE3, -7, -31 - c)
def club(s, x, y, m=1):                              # the tail's end: a lump burst into shards, the split glows
    s.lay(poly(*((x + a * m, y + b) for a, b in ((-3, 5), (-6, 1), (-3, 0), (-6, -6), (-1, -3), (0, -10), (3, -4), (7, -7), (5, -1), (7, 3), (3, 3), (1, 6)))), 'rw'); s.grid([r[::m] for r in ('k..', 'ok.', '.ok', '.ok', 'ok.', '.k.')], x - 1, y - 4)
def side3(s, st, d, i):
    o = st[0]; c = d + max(0, o - 1); e = (0, .4, .8, 1)[o]
    s.lay(bone((-13, -12, 4.4), (-19, -4, 3), (-26, -3, 2.2), (-28, -8, 1.5)), 'rw'); s.grid(CLUB3, -31, -18)
    s.lay(bone((-8, -9, 4), (-5, -5, 2.4), (-6, -1, 2)), 'wk', (1, 1)); s.lay(bone((10, -18, 4), (13, -10, 2.6), (17, -2, 2.4)), 'wk', (1, 1)); s.grid(HAND2, 14, -3)
    stacks(s, (-4, -24), (((-1, -37), (3, -42)), ((-12, -37), (-12, -43)), ((-20, -32), (-25, -38)), ((-22, -24), (-30, -26))), st, c, 0, .85, .35)
    s.lay(up(poly((-16, -12), (-15, -18), (-10, -24), (-4, -30), (4, -33), (12, -31), (16, -24), (14, -12), (4, -6), (-6, -6), (-13, -7)), d), 'rw', (3, 3))
    hole = up(poly((-13, -14), (-8, -19), (3, -20), (6, -13), (4, -5), (-1, -3), (-5, -5), (-9, -3), (-12, -7)), d); fire(s, hole, st, -1, -3 - d, 16, 7)
    for x, y, r, k in ((-8, -3, .5, -1.6), (-4, -2, .5, -1.6), (1, -8, 1.2, .8)): s.lay(up(bone((x, -20, 1.1), (x - 2 + k * e, -12, 1.2), (x + k * 2 * e, y, r)), d), 'su', (1, 1))
    plates(s, [((-17, -11), (-20, -20), (-16, -19), (-11, -23), (-6, -18), (-11, -13)), ((-14, -18), (-16, -28), (-11, -26), (-4, -30), (0, -20), (-7, -16)), ((-7, -23), (-9, -34), (-3, -32), (5, -36), (8, -24), (0, -18))], d)
    s.lay(poly((-18, -14 - d), (-11, -14 - d), (-9, -8), (-12, -5), (-16, -7)), 'rw'); s.lay(bone((-13, -7, 2.4), (-17, -3, 2), (-13, -1, 2)), 'rw', (1, 1)); s.grid(HAND2, -16, -3)
    s.lay(up(bone((8, -22, 4), (4, -13, 3)), d), 'rw'); s.lay(bone((4, -13 - d, 2.6), (9, -4, 2.2), (10, -2, 2.4)), 'rw', (1, 1)); s.grid(HAND, 5, -4)
    s.lay(up(poly((6, -33), (15, -31), (21, -24), (18, -12), (11, -12), (8, -22)), c), 'rw', (3, 2)); plates(s, [((2, -20), (0, -31), (4, -30), (11, -35), (16, -25), (11, -17))], c)
    s.lay(up(bone((14, -20, 2), (18, -26, 1.8), (20, -27, 1.6)), c), 'uw', (1, 1)); s.lay(up(bone((12, -18, 2.8), (13, -26, 2.5), (19, -31, 1.7), (26, -30, .3)), c), 'su', (1, 1))
    s.soft(); s.grid(SIDE3, 9, -21 - c)
def front2(s, st, d, i):
    o = st[0]; e = (0, .5, 1)[o]
    s.lay(bone((9, -7, 3), (18, -2, 2.4), (23, -3, 1.8), (24, -7, 1.4)), 'rw'); s.grid(CLUB2, 19, -15, True)
    for m in (1, -1): stacks(s, (9 * m, -21), [((a * m, b), (x * m, y)) for (a, b), (x, y) in (((11, -30), (12, -36)), ((21, -27), (26, -32)), ((22, -17), (27, -16)))], st, d, 9, .95, .2)
    for m in (1, -1): s.lay(poly(*mir(m, [(5, -8), (10, -10), (10, -4), (8, -1), (5, -1)])), 'wk', (1, 1)); s.grid(HAND2, 4 if m > 0 else -12, -3, m < 0)
    s.lay(up(poly((-12, -17), (-10, -23), (-4, -28), (4, -28), (10, -23), (12, -17), (9, -6), (6, -4), (-6, -4), (-9, -6)), d), 'rw', (2, 3))
    hole = up(poly((-5, -17), (5, -17), (8, -13), (7, -6), (4, -4), (0, -3), (-4, -4), (-7, -6), (-8, -13)), d); fire(s, hole, st, 0, -3 - d, 8, 6)
    for m in (1, -1):
        for r in (((7, -16, .9), (9, -11, 1), (6 + 2 * e, -4, .4)), ((4 + e, -10, .8), (4 + 3 * e, -7, 1), (1 + 5 * e, -2 - e, .4))): s.lay(up(bone(*mir(m, r)), d), 'su', (1, 1))
    for m in (1, -1):
        g = lambda *r: mir(m, r)
        s.lay(up(bone(*g((11, -20, 3.6), (16, -12, 2.6))), d), 'rw'); s.lay(bone(*g((16, -12 - d, 2.2), (13, -4, 1.9), (13, -2, 2))), 'rw', (1, 1)); s.grid(HAND2, 9 if m > 0 else -17, -3, m < 0); plates(s, [g((7, -19), (7, -26), (14, -27), (13, -24), (18, -18), (12, -15))], d)
    s.lay(up(poly((-6, -17), (-6, -26), (6, -26), (6, -17)), d), 'wk', (1, 1)); plates(s, [((-5, -22), (-6, -28), (-2, -31), (0, -27), (0, -22)), ((0, -22), (1, -28), (5, -29), (5, -22))], d)
    for m in (1, -1): s.lay(up(bone(*mir(m, ((3, -22, 1.8), (9, -23, 1.6), (13, -26, 1), (13, -30, .3)))), d), 'su', (1, 1))
    s.soft(); s.grid(FACE2, -5, -24 - d - o // 2)
def side2(s, st, d, i):
    o = st[0]; e = (0, .5, 1)[o]
    s.lay(bone((-12, -9, 3.4), (-18, -3, 2.4), (-24, -4, 1.8)), 'rw'); s.grid(CLUB2, -28, -9)
    s.lay(bone((-6, -8, 3), (-3, -4, 2), (-4, -1, 1.6)), 'wk', (1, 1)); s.lay(bone((8, -14, 3), (10, -7, 2), (13, -2, 2)), 'wk', (1, 1)); s.grid(HAND2, 10, -3)
    stacks(s, (-2, -18), (((-2, -30), (2, -37)), ((-13, -30), (-15, -36)), ((-18, -20), (-25, -22))), st, d, 9, .95, .2)
    s.lay(up(poly((-15, -10), (-13, -16), (-6, -21), (1, -26), (8, -25), (12, -20), (11, -10), (3, -5), (-7, -5), (-12, -6)), d), 'rw')
    hole = up(poly((-8, -12), (-4, -15), (2, -15), (4, -9), (1, -4), (-6, -4), (-9, -7)), d); fire(s, hole, st, -4, -4 - d, 11, 5)
    for x, k in ((-6, -1), (-1, 1)): s.lay(up(bone((x + 1, -15, 1), (x - 1 + k * e * .5, -9, 1.1), (x + 1 + k * e * 1.6, -3, .4)), d), 'su', (1, 1))
    plates(s, [((-14, -10), (-16, -17), (-12, -16), (-7, -19), (-3, -14), (-8, -11)), ((-7, -17), (-8, -25), (-4, -23), (2, -27), (5, -18), (-1, -14))], d)
    s.lay(poly((-15, -11 - d), (-9, -12 - d), (-7, -7), (-10, -4), (-14, -5)), 'rw'); s.lay(bone((-12, -5, 2), (-14, -2, 1.8), (-11, -1, 1.6)), 'rw', (1, 1)); s.grid(HAND2, -14, -3)
    s.lay(up(bone((6, -17, 3), (4, -10, 2.4)), d), 'rw'); s.lay(bone((4, -10 - d, 2.2), (7, -4, 2), (8, -2, 2)), 'rw', (1, 1)); s.grid(HAND2, 4, -3)
    s.lay(up(poly((4, -25), (11, -24), (16, -19), (14, -10), (9, -11)), d), 'rw', (3, 2)); plates(s, [((1, -15), (0, -23), (3, -22), (8, -26), (11, -19), (8, -13))], d)
    s.lay(up(bone((10, -16, 2), (11, -21, 1.8), (15, -24, 1.2), (20, -24, .3)), d), 'su', (1, 1)); s.soft(); s.grid(SIDE2, 8, -17 - d)
def paint(px, F, S, dep, lv, i, P, view):
    s = Sheet(); st = P.st or (0, 0, 0); {'front2': front2, 'side2': side2, 'front3': front3, 'side3': side3}[f'{view}{lv}'](s, st, RISE[i % 8], i); s.update({(x + a, y + b): 'k' for x, y in list(s) for a, b in ((1, 0), (0, 1)) if (x + a, y + b) not in s and sum((x + a + u, y + b + v) in s for u, v in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 3}); px.clear(); px.update(s)
def live(me):                                        # long rest, he draws breath slower than he lets it go, the chimneys catch one after the other
    t = me.c.t % 144; o = 0 if t < 60 or t >= 114 else 1 if t < 70 or t >= 111 else 2 if t < 76 or t >= 108 else 3
    o = min(o, me.level); me.st = (o, t // 6 % 2 if o == 3 else 0, (t - 90) // 6 + 1 if 90 <= t < 138 else 0)
