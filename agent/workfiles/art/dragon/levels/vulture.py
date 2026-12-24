"""vulture.py: The Old Vulture. from level 2 he is drawn in 2d by hand: paint() empties the kit's px and lays tubes, plates and strips back to front, each with its own ink line.
x right, y down (up is minus), feet at 0, light from the upper left. st (whole numbers, from live): head aside, head up, strips aside, eye"""
from scene import *
import math
FORM = {2: Form(2), 3: Form(3)}
class Pad:
    def __init__(s): s.px = {}
    def lay(s, m, line='k'):                        # m {(x, y): letter}; its ink line covers what lay there before
        if line: s.px.update({q: line for x, y in m for q in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)) if q not in m})
        s.px.update(m); return m
    def dots(s, rows, x, y, flip=False):            # a drawn grid, '.' is nothing, its own ink in it
        for j, r in enumerate(rows):
            for i, c in enumerate(r):
                if c != '.': s.px[x + (len(r) - 1 - i if flip else i), y + j] = c
def curve(pts, n=8):                                # through all pts, soft; any number of values a point
    p = [pts[0], *pts, pts[-1]]; o = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        for k in range(n): t = k / n; o.append(tuple(.5 * (2 * B + (C - A) * t + (2 * A - 5 * B + 4 * C - D) * t * t + (3 * B - A - 3 * C + D) * t ** 3) for A, B, C, D in zip(a, b, c, d)))
    return o + [tuple(pts[-1])]
def tube(pts, tones='wr', cut=-.25, soft=True):     # pts (x, y, r); tones dark, lit; cut: where the dark side begins, -1 none
    q = curve(pts) if soft else pts; o = {}
    if not soft: q = [tuple(a + (b - a) * k / 12 for a, b in zip(u, v)) for u, v in zip(pts, pts[1:]) for k in range(13)]
    R = max(p[2] for p in q) + 1; xs = [p[0] for p in q]; ys = [p[1] for p in q]
    for y in range(math.floor(min(ys) - R), math.ceil(max(ys) + R) + 1):
        for x in range(math.floor(min(xs) - R), math.ceil(max(xs) + R) + 1):
            d, a, b, r = min((math.hypot(x - a, y - b) - r, a, b, r) for a, b, r in q)
            if d <= 0: o[x, y] = tones[0] if (-(x - a) * .6 - (y - b) * .8) / max(r, .5) < cut else tones[-1]
    return clean(o)
def clean(o):                                       # a px of a tone alone among the other tones goes with them
    for _ in range(2):
        for (x, y), c in list(o.items()):
            n = [o.get(q) for q in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))]; other = [v for v in n if v and v != c]
            if len(other) >= 2 and n.count(c) < 2: o[x, y] = other[0]
    return o
def inside(pts, x, y):
    c = False
    for (a, b), (d, e) in zip(pts, pts[1:] + pts[:1]):
        if (b > y) != (e > y) and x < (d - a) * (y - b) / (e - b) + a: c = not c
    return c
def plate(pts, c='r', shades=()):                   # a filled outline; shades: (points, letter) laid on it, cut to it
    xs = [p[0] for p in pts]; ys = [p[1] for p in pts]; o = {(x, y): c for y in range(math.floor(min(ys)), math.ceil(max(ys)) + 1) for x in range(math.floor(min(xs)), math.ceil(max(xs)) + 1) if inside(pts, x + .01, y + .01)}
    for q, k in shades: o.update({p: k for p in o if inside(q, p[0] + .01, p[1] + .01)})
    return o
def strip(pts, wind=0, teeth=((-1, 0), (-.5, 4), (0, -1), (.6, 2), (1, -3)), tones='wr', fold=.3):     # torn skin along a spine (x, y, half its width), root to end; wind: px its end is blown aside; teeth: its hem (across, -1 his left edge to 1 the right one when it hangs, px longer); fold: across, where the shade, tones[0], begins
    n = len(pts) - 1; q = curve([(x + wind * (j / n) ** 1.6, y, w) for j, (x, y, w) in enumerate(pts)], 6); L, R, F = [], [], []
    for j, (x, y, w) in enumerate(q):
        a, c = q[max(0, j - 1)], q[min(len(q) - 1, j + 1)]; d = math.hypot(c[0] - a[0], c[1] - a[1]) or 1; ux, uy = (c[0] - a[0]) / d, (c[1] - a[1]) / d
        L.append((x + uy * w, y - ux * w)); R.append((x - uy * w, y + ux * w)); F.append((x + uy * w * fold, y - ux * w * fold))
    x, y, w = q[-1]; hem = [(x + uy * w * u + ux * k, y - ux * w * u + uy * k) for u, k in teeth[::-1]]
    out = [(L[-1][0] + ux * 9, L[-1][1] + uy * 9), (L[-1][0] + uy * 9, L[-1][1] - ux * 9)]; return plate(L[:-1] + hem + R[:-1][::-1], tones[1], [(F + [(F[-1][0] + ux * 9, F[-1][1] + uy * 9)] + out + [(a + uy * 3, b - ux * 3) for a, b, *_ in L[::-1]], tones[0])])
def mirror(m): return {(-x, y): c for (x, y), c in m.items()}
HEAD = {('front', 3): """
....kkkkkkk....
..kkrrrrrrwkk..
.krrrrrrrrrwwk.
.krrrrrrrrwwwk.
.kkkrrrrrwwkkk.
.kookkrrwkkook.
.krkookrkookwk.
..kwkkkrkkkwk..
...kkrrrrwkk...
....krrrrwk....
...kkrrrrwkk...
..kwkrrrrwkwk..
..kWkrrrrwkWk..
..kwWkrrwkWwk..
..kkWkssukWkk..
...kkkssukkk...
....kWssuWk....
.....kssuk.....
.....kssuk.....
.....ksuuk.....
......kuk......
.......k.......""", ('side', 3): """
......kkkkk.............
...kkkrrrrrkk...........
..krrrrrrrrrrkk.........
.krrrrkkkkkkrrrkk.......
.krrrrrkoookkrrrrkk.....
.kwrrrrrkkkkrrrrrrrkk...
.kwwrrrrrrrrrrrrkrrssk..
..kwwwrrwkkWkWkrrrrsssk.
..kwwwwwkWkkkkkWkWkkssk.
...kkwwwwkkkkkkkkkkkkssk
.....kkwwwwkkWkWkk..kssk
.......kkwwwwwwwwwk.ksuk
.........kkkkkkkkk..kuk.
.....................k..""", ('front', 2): """
...kkkkkkk...
..krrrrrrwk..
.krrrrrrrwwk.
.kkrrrrrwwkk.
.kookrrwkook.
.kkookrkookk.
..kkkkrkkkk..
...krrrrwk...
...krrrrwk...
..kwkrrwkwk..
..kWkrrwkWk..
..kkWrswWkk..
....kssuk....
....ksuuk....
.....kuk.....
......k......""", ('side', 2): """
.....kkkk..........
..kkkrrrrkk........
.krrrrrrrrrkk......
.krrrkkkkkrrrkk....
.kwrrrkoookrrrrkk..
.kwwrrrkkkrrrrrrrk.
..kwwrrrrrrrrrkrssk
...kwwwwkkWkkrrrssk
....kwwwwkkkWkkWkssk
.....kkwwwwwwwkk.kuk
.......kkkkkkk....k."""}
FOOT = {'front': """
...krrwk...
..krrrwwk..
.krrrrwwwk.
kskkssukkuk
ksk.ksuk.kuk
.k...kk...k""", 'side': """
...krrwk.....
..krrrwwkkk..
.kskkrrrwwskk
kskk.kskkwkssk
kuk..ksskkk.ksk
.k....kkk....k""", 'hand': """
krrrwk
krrwwk
kssuuk
kskkuk
.k..k."""}
G = lambda t: t.strip('\n').split('\n')
def face(view, lv, eye):                           # eye 1: he looks at you, the eyes burn white
    return [r.replace('ooo', 'oWo') if 'ooo' in r else r.replace('kook', 'koWk', 1)[::-1].replace('kook', 'koWk', 1)[::-1] for r in G(HEAD[view, lv])] if eye else G(HEAD[view, lv])
def claw(p, x, y, dx, dy, w=0): p.lay(tube([(x + w, y, 1), (x + w + dx, y + dy, .3)], 'us', soft=False))      # a finger's bone, out of the hem
def front3(p, hx, hu, wx, b, eye):
    b = 2 - b
    p.lay(tube([(6, -12, 3), (16, -7, 2.4), (24, -5, 1.7), (28, -7, 1.2)])); p.lay(tube([(28, -7, 1.3), (29.5, -10, 1), (28, -13, .3)], 'us'))
    for s in (1, -1):
        f = (lambda m: m) if s > 0 else mirror; w = wx * s; T = 'wr' if s > 0 else 'rw'; F = .3 if s > 0 else -.3; q = Pad()
        p.lay(f(tube([(4, -20, 3.6), (8.5, -13, 2.4), (8, -4, 1.5)], 'wr' if s < 0 else 'ww')))
        s < 0 and claw(q, 28, -15, 1, 4, w); d = 4 * (s > 0); q.lay(strip([(24, -33 + b, 2), (26.5, -26 - d / 2, 2.6), (27.5, -17 - d, 1.5)], w, tones=T, fold=F))
        e = 7 * (s > 0); claw(q, 23, -5 - e, .5, 4, w); q.lay(strip([(20, -34 + b, 3), (21, -20 - e / 2, 3.3), (22.5, -8 - e, 1.9)], w, tones=T, fold=F))
        q.lay(strip([(13.5, -34 + b, 2.6), (14, -24, 2.7), (15, -13, 1.5)], w * .7, tones=T, fold=F))
        q.lay(tube([(24, -34 + b, 1.8), (27, -36 + b, 1.3), (29, -40 + b, .4)], 'us'))
        p.px.update(f(q.px))
    p.lay(tube([(0, -33 + b, 8), (0, -24 + b, 7), (0, -17, 5)], 'ww'))
    for s in (1, -1):
        f = (lambda m: m) if s > 0 else mirror
        p.lay(f(tube([(2, -35 + b, 6), (11, -37 + b, 5.2), (19, -34 + b, 3.4), (24, -34 + b, 2.2)])))
        p.dots(G(FOOT['front']), 3 if s > 0 else -13, -4, s < 0)
    p.lay(plate([(-9, -36 + b), (-11, -42 + b), (-6, -40 + b), (-5, -44 + b), (-1, -41 + b), (2, -44 + b), (5, -40 + b), (10, -43 + b), (9, -36 + b), (13, -32 + b), (8, -31 + b), (9, -24 + b), (5, -27 + b), (1, -22 + b), (-3, -26 + b), (-8, -22 + b), (-8, -30 + b), (-13, -30 + b)], 'k'), None)
    x, y = hx, -23 + b - hu
    p.lay(tube([(0, -35 + b, 3.2), (3 - hx * .2, -31 + b, 3), (hx * .5 + 1, -26 + b - hu * .6, 2.6), (x, y + 2, 3)]))
    for s in (1, -1): p.lay(tube([(x + s * 4, y + 1, 1.8), (x + s * 9, y - 1, 1.5), (x + s * 12, y + 6, 1.2), (x + s * 10.5, y + 13, .3)], 'us'))
    p.dots(face('front', 3, eye), x - 7, y - 2)
def side3(p, hx, hu, wx, b, eye):
    b = 2 - b
    for x, y, l in ((-20, -11, 8), (-26, -11, 6)): p.lay(strip([(x, y, 2.6), (x - 1, y + l * .6, 2.4), (x - 2, y + l, 1.4)], wx * .4, tones='ww'))
    p.lay(tube([(-8, -17, 4), (-17, -12, 2.8), (-25, -11, 2), (-29, -16, 1.4)])); p.lay(tube([(-29, -16, 1.6), (-29, -20, 1.4), (-26, -24, .4)], 'us'))
    p.lay(tube([(-1, -18, 4), (7, -12, 2.2), (4, -4, 1.5)], 'ww')); p.dots(G(FOOT['side']), 1, -5)
    p.lay(tube([(-8, -20 + b, 6), (-1, -28 + b, 8.5), (4, -31 + b, 6.5)], 'wr', 0))
    p.lay(tube([(-5, -18, 4.6), (1, -12, 2.6), (-3, -4, 1.6)])); p.dots(G(FOOT['side']), -7, -4)
    claw(p, -22, -15, -1.5, 4, wx); p.lay(strip([(-12, -40 + b, 3), (-17, -29, 3.6), (-21, -18, 2)], wx))
    claw(p, -16, -5, -1, 4, wx); p.lay(strip([(-9, -39 + b, 3), (-12, -22, 4), (-16, -8, 2.2)], wx))
    p.lay(strip([(-4, -38 + b, 3), (-6, -24, 3.8), (-8, -11, 2)], wx * .7))
    p.lay(tube([(-12, -39 + b, 1.8), (-16, -40 + b, 1.4), (-18, -42.6 + b, .4)], 'us'))
    p.lay(tube([(-13, -40 + b, 2.4), (-6, -39 + b, 4.2), (3, -34 + b, 5.6)]))
    p.lay(plate([(1, -40 + b), (-8, -44 + b), (-1, -44 + b), (6, -41 + b), (10, -38 + b), (13, -31 + b), (10, -30 + b), (11, -23 + b), (6, -26 + b), (3, -20 + b), (1, -27 + b), (-5, -25 + b), (-3, -31 + b), (-10, -32 + b), (-3, -36 + b), (-11, -39 + b)], 'k'), None)
    x, y = 11 + hx // 2, -20 + b - hu
    n = [(6, -34 + b, 3.2), (12, -35 + b - hu * .3, 3.1), (17, -30 + b - hu * .7, 2.8), (x + 4, y + 3, 3)]; q = curve(n)
    for k in (6, 11, 16): u, v, r = q[k]; u2, v2, _ = q[k + 1]; d = math.hypot(u2 - u, v2 - v); a, c = (v2 - v) / d, -(u2 - u) / d; p.lay(tube([(u + a * r, v + c * r, 1.9), (u + a * (r + 3.4) - 1.6, v + c * (r + 3.4) - 1, .5)], 'wr', soft=False))      # the knobs of his bare spine
    p.lay(tube(n))
    p.dots(face('side', 3, eye), x - 4, y)
    p.lay(tube([(x, y + 3, 1.8), (x - 5, y + 1, 1.5), (x - 7, y + 6, 1.2), (x - 5, y + 12, .3)], 'us'))
def front2(p, hx, hu, wx, b, eye):
    b = 1 - b
    p.lay(tube([(4, -11, 3), (14, -5, 2.2), (21, -3, 1.5), (25, -7, .4)]))
    for s in (1, -1):
        f = (lambda m: m) if s > 0 else mirror; w = wx * s; T = 'wr' if s > 0 else 'rw'; F = .2 if s > 0 else -.2; q = Pad()
        p.lay(f(tube([(3, -18, 3.4), (6.5, -11, 2.6), (6, -2, 1.8)], 'ww')))
        claw(q, 25, -15, 1, 3, w); q.lay(strip([(17, -31 + b, 2.2), (21, -24, 2.8), (24, -17, 1.8)], w, tones=T, fold=F))
        claw(q, 22, -5, .5, 3, w); q.lay(strip([(17, -30 + b, 2.6), (18.5, -20, 3.8), (21, -7, 2.2)], w, tones=T, fold=F))
        q.lay(tube([(16, -31 + b, 1.6), (20, -36 + b, .4)], 'us'))
        p.px.update(f(q.px))
    p.lay(tube([(0, -28 + b, 6.5), (0, -20 + b, 6), (0, -14, 4)], 'ww'))
    for s in (1, -1):
        f = (lambda m: m) if s > 0 else mirror
        p.lay(f(tube([(2, -29 + b, 5), (9, -32 + b, 4.4), (15, -29 + b, 2.9), (14.5, -17, 2.4), (13, -4, 2)])))
        p.dots(G(FOOT['hand']), 10 if s > 0 else -15, -3, s < 0)
    p.lay(plate([(-7, -29 + b), (-5, -34 + b), (-2, -31 + b), (0, -35 + b), (3, -31 + b), (6, -33 + b), (7, -28 + b), (6, -22 + b), (0, -20 + b), (-6, -22 + b)], 'k'), None)
    x, y = hx, -23 + b - hu
    p.lay(tube([(0, -31 + b, 2.6), (1.5, -27 + b, 3), (x, y + 2, 3.4)])); p.lay(plate([(-4, -33 + b), (0, -34 + b), (5, -33 + b), (4, -28 + b), (-1, -30 + b), (-4, -28 + b)], 'k'), None)
    for s in (1, -1): p.lay(tube([(x + s * 4, y + 2, 1.6), (x + s * 8, y, 1.3), (x + s * 10, y + 4, 1), (x + s * 9, y + 10, .3)], 'us'))
    p.dots(face('front', 2, eye), x - 6, y - 1)
def side2(p, hx, hu, wx, b, eye):
    b = 1 - b
    p.lay(strip([(-19, -8, 2.4), (-20, -5, 2.2), (-21, -2, 1.3)], wx * .4, tones='ww')); p.lay(tube([(-6, -14, 4), (-13, -10, 2.8), (-20, -8, 1.8), (-24, -11, 1.2)])); p.lay(tube([(-24, -11, 1.3), (-24, -14, 1), (-22, -17, .3)], 'us'))
    p.lay(tube([(4, -18, 3.6), (9, -11, 2.4), (8, -4, 1.8)], 'ww')); p.dots([r.replace('r', 'w') for r in G(FOOT['hand'])], 6, -3)
    p.lay(tube([(-7, -16 + b, 5.4), (-1, -23 + b, 7), (5, -25 + b, 5.6)], 'wr', 0))
    p.lay(tube([(-6, -14, 4), (-3, -8, 2.4), (-7, -2, 1.8)], 'ww'))
    claw(p, -18, -17, -1.5, 3, wx); p.lay(strip([(-8, -34 + b, 2.6), (-13, -26, 3.4), (-17, -19, 2)], wx, fold=0))
    claw(p, -14, -4, -1, 3, wx); p.lay(strip([(-7, -32 + b, 3), (-8, -19, 4.4), (-13, -6, 2.6)], wx, fold=0))
    p.lay(tube([(-8, -34 + b, 1.5), (-11, -38 + b, .4)], 'us'))
    p.lay(tube([(6, -26 + b, 4.6), (0, -30 + b, 4), (-7, -34 + b, 2.2), (-2, -18, 2.6), (1, -4, 2)])); p.dots(G(FOOT['hand']), -2, -3)
    p.lay(plate([(3, -32 + b), (-4, -36 + b), (4, -35 + b), (9, -32 + b), (12, -27 + b), (9, -21 + b), (6, -23 + b), (3, -20 + b), (2, -26 + b), (-3, -28 + b)], 'k'), None)
    x, y = 10 + hx // 2, -22 + b - hu
    p.lay(tube([(6, -28 + b, 3.4), (11, -29 + b, 3.2), (15, -26 + b, 2.8), (x + 4, y + 3, 3)]))
    p.dots(face('side', 2, eye), x - 2, y)
    p.lay(tube([(x, y + 2, 1.6), (x - 4, y, 1.3), (x - 6, y + 4, 1), (x - 5, y + 10, .3)], 'us'))

KEYS = dict(aside=((26, 0), (42, -4), (47, -4), (66, 4), (71, 4), (88, 0), (144, 0)), lift=((90, 0), (102, 5), (124, 5), (138, 0), (144, 0)), wind=((32, 0), (47, 2), (54, 2), (74, -3), (80, -3), (96, 1), (104, 0), (110, 1), (120, 0), (144, 0)))     # the head swings like a bell, the skin follows late; then he lifts it and looks
def key(name, t):                                   # slow, fast, slow between two of them
    a = (0, 0)
    for b in KEYS[name]:
        if t <= b[0]: u = (t - a[0]) / max(1, b[0] - a[0]); return a[1] + (b[1] - a[1]) * u * u * (3 - 2 * u)
        a = b
def live(me): t = me.c.t % 144; k = 1 if me.level == 3 else .5; up = key('lift', t); me.st = (round(key('aside', t) * k), round(up * k), round(key('wind', t) * (.5 + k / 2)), int(up > 4))
def paint(px, F, S, dep, lv, i, P, view):           # only the front and the side are drawn; the back and the turned sides borrow them
    p = Pad(); side = round(F.yaw / 90) % 4; hx, hu, wx, eye = P.st or (0, 0, 0, 0)
    globals()[f'{"side" if side % 2 else "front"}{lv}'](p, hx, hu, wx, int(i in (3, 4, 5, 6)), eye); px.clear(); px.update(mirror(p.px) if side == 3 else p.px)
