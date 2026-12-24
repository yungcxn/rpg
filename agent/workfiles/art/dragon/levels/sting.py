"""sting.py, The Sting: from level 2 on he is drawn in flat px here, not by the kit: few masses, each a tube or an outline with its lit side upper left, laid back to front, each closed in ink."""
import math
from drake import smoothstep
from scene import *
FORM = {2: Form(2), 3: Form(3)}
def crv(P, n=14):
    """a smooth curve through rows of numbers, places first -> rows"""
    P = [P[0]] + list(P) + [P[-1]]; o = []
    for a, b, c, d in zip(P, P[1:], P[2:], P[3:]):
        for j in range(n): t = j / n; o.append(tuple(.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t + (3 * q - p - 3 * r + s) * t ** 3) for p, q, r, s in zip(a, b, c, d)))
    return o + [tuple(P[-1])]
def tube(P, tone='rw', at=-.25, n=14, raw=False):
    """rows (x, y, radius) -> px; tone lit and dark, at: how far round the light reaches, -1 all lit"""
    C = P if raw else crv(P, n); o = {}
    for x in range(math.floor(min(c[0] - c[2] for c in C)), math.ceil(max(c[0] + c[2] for c in C)) + 1):
        for y in range(math.floor(min(c[1] - c[2] for c in C)), math.ceil(max(c[1] + c[2] for c in C)) + 1):
            d, a, b, r = min((math.hypot(x - a, y - b) / max(r, .3), a, b, max(r, .3)) for a, b, r in C)
            if d <= 1: o[x, y] = tone[0] if (-(x - a) * .55 - (y - b) * .83) / r >= at else tone[1]
    return o
def poly(P, tone='r', smooth=False):
    P = crv(list(P) + [P[0]], 6) if smooth else P; o = {}
    for y in range(math.floor(min(p[1] for p in P)), math.ceil(max(p[1] for p in P)) + 1):
        for x in range(math.floor(min(p[0] for p in P)), math.ceil(max(p[0] for p in P)) + 1):
            c = False
            for (a, b), (d, e) in zip(P, P[1:] + P[:1]):
                if (b > y + .01) != (e > y + .01) and x + .01 < (d - a) * (y + .01 - b) / (e - b) + a: c = not c
            if c: o[x, y] = tone
    return o
def rim(o, dark, x=1, y=1, own=None):
    """the edge that looks away from the light, x y px deep"""
    return {q: dark if (own is None or c in own) and (q[0] + x, q[1] + y) not in o else c for q, c in o.items()}
def lay(px, *parts, ink='k'):
    """parts as one mass, closed in ink over what lies there"""
    o = {}; [o.update(p) for p in parts]
    if ink:
        for x, y in o:
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if q not in o: px[q] = ink
    px.update(o)
def plates(px, C, cuts, tone='rw', at=-.25, step=1.0):
    """a row of plates along the curve C (rows of x y radius), each lying over the next one: cuts are places along it 0 to 1; step: px a plate stands out at its hind end"""
    n = len(C) - 1
    for a, b in list(zip(cuts, cuts[1:]))[::-1]:
        i, j = round(a * n), round(b * n); lay(px, tube([(x, y, r + step * k / max(1, j - i)) for k, (x, y, r) in enumerate(C[i:j + 1])], tone, at, raw=True))
def grid(px, rows, x, y, flip=False):
    for j, r in enumerate(rows.strip('\n').split('\n')):
        for i, c in enumerate(r):
            if c not in '. ': px[x + (-i if flip else i), y + j] = c
def blade(px, x, y, deg, long, wide, fire=0, hook=0):
    """the bone blade: its root, where it points; two barbs, a long point, a lit and a dark half; fire 0 to 3 wells up in its point"""
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg)); L, w = long, wide; at = lambda q, b=hook: (x + (q[0] * c - (q[1] + b * max(0, q[0] / L) ** 2) * s), y + (q[0] * s + (q[1] + b * max(0, q[0] / L) ** 2) * c))
    whole = poly([at(q) for q in ((0, -1.6), (-L * .28, -w), (L * .12, -w * .86), (L * .5, -w * .5), (L, 0), (L * .5, w * .5), (L * .12, w * .86), (-L * .28, w), (0, 1.6))], 's'); up = 1 if c < .3 else -1
    o = {q: 'u' if ((q[0] - x) * -s + (q[1] - y) * c - hook * max(0, ((q[0] - x) * c + (q[1] - y) * s) / L) ** 2) * up < -.4 else 's' for q in whole}
    if fire: o = {q: v if (a := (q[0] - x) * c + (q[1] - y) * s) < L * (1, .55, .2, -.2)[fire] and v == 'u' or v == 's' and a < L * (2, 1, .84, .7)[fire] else 'W' if a > L * .86 and fire > 2 else 'o' for q, v in o.items()}
    lay(px, o)
def scutes(px, C, first, last, n, long, high, side=1, seam=.5):
    """n pointed plates on the back of the curve C from first to last (0 to 1 of its way), each leans to the tip, over the one before; long, high: px of the first and the last; seam: how far its hind edge runs down the flank"""
    way = [0]; [way.append(way[-1] + math.hypot(q[0] - p[0], q[1] - p[1])) for p, q in zip(C, C[1:])]
    for j in range(n):
        t = j / max(1, n - 1); at = (first + (last - first) * t) * way[-1]; i = min(range(len(C)), key=lambda i: abs(way[i] - at)); x, y, r = C[i]; (x0, y0, _), (x1, y1, _) = C[max(0, i - 3)], C[min(len(C) - 1, i + 3)]; d = math.hypot(x1 - x0, y1 - y0) or 1; tx, ty = (x1 - x0) / d, (y1 - y0) / d; nx, ny = ty * side, -tx * side
        l, h = (u + (v - u) * t for u, v in (long, high)); q = lambda a, o: (x + tx * a + nx * o, y + ty * a + ny * o); o = poly([q(-l * .5, r - 1), q(-l * .2, r + h * .55), q(l * .7, r + h), q(l * .35, r - 1)], 'r'); lay(px, {k: 'w' if (k[0] - x) * tx + (k[1] - y) * ty > l * .28 and (k[0] - x) * nx + (k[1] - y) * ny < r + h * .75 else c for k, c in o.items()})
        for m in range(round(r * 2)):
            u = r - m * .5; k = q(l * .35 - (r - u) * .35, u); k = round(k[0]), round(k[1])
            if u > r - r * 2 * seam and px.get(k) in ('r', 'k'): px[k] = 'w' if m > 2 else 'k'
def mirror(px, half, x, y):
    """a head from the front: its left half, the right one is turned away from the light"""
    for j, r in enumerate(half.strip('\n').split('\n')):
        n = len(r)
        for i, c in enumerate(r):
            if c in '. ': continue
            px[x - n + i, y + j] = {'2': 'r', '3': 'r', '4': 'w'}.get(c, c); px[x + n - 1 - i, y + j] = {'2': 'w', '3': 'w', '4': 'w'}.get(c, c)
SIDE3 = """
....kkkkk...........
..kkrrrrrkk.........
.krrrrrrrrrkk.......
krrrrkkrrrrrrkkk....
krrrrkkkkkrrrrrrkkk.
krrrrrkoookrrrrkrrrk
kwrrrrrkkkrrrrrrrrrk
kwwrrrrrrrrrrrrrrrwk
.kwwrkkkkkkrrrrrrwk.
.kwwkuukWkkkkWkkWk..
..kwwkuuukkkkkkkk...
..kkwwwkkkWkkWkk....
....kwwwwwwwwwwk....
.....kkkkkkkkkk.....
"""
SIDE2 = """
...kkkkk.........
..krrrrrkk.......
.krrrrrrrrkkk....
krrrkkrrrrrrrkkk.
krrrrkookrrrkrrrk
kwrrrrkkrrrrrrrrk
kwwrrrrrrrrrrrrwk
.kwwrkkkkkkrrrwk.
.kkwwwkWkkkkWkk..
...kwwwwkkWkkk...
....kkwwwwwwk....
......kkkkkk.....
"""
FRONT3 = """
.....kkkk
...kkrrrr
..k2rrrrr
.k2rrrrrr
kkkkkrrrr
kwkkkkkrr
kwkookkkr
.kwkookwr
.kwwkkkwr
..k22kwwr
...kkwwrr
....kwwrr
....kwwrr
...k2wrrr
...k2krrr
...k2rrrr
...kWkkrr
...kWkwkk
....kkkww
......kkk
"""
FRONT2 = """
....kkkk
..kkrrrr
.k2rrrrr
.kkkrrrr
kwkkkkrr
.kwkookr
.kwwkkkr
..k2kwwr
...kwwrr
...kwwrr
..k2wrrr
..k2krrr
..k2rrrr
..kWkkrr
...kkwkk
.....kkk
"""
def cheeks(px, h, T):
    for a, b, c, d, e, f in T: [lay(px, rim(poly([(s * a, b + h), (s * c, d + h), (s * e, f + h)], 'r'), 'w')) for s in (-1, 1)]
def toes(px, x, y, n=2, way=1):
    for j in range(n): px[x + way * j * 2, y] = 's'; px[x + way * j * 2, y - 1] = 's'; px[x + way * j * 2 + way, y] = 'k'
def fan(px, knee, wrist, tips, dips, end):
    """the skin of the arm: from the elbow over the finger tips down to end, red fingers from the wrist"""
    hem = [q for t, d in zip(tips, dips + [end]) for q in (t, d)]; lay(px, poly([knee, *hem, wrist], 'w'))
    for t in tips: px.update({q: 'r' for q in tube([(*wrist, 1.2), ((wrist[0] + t[0]) / 2, (wrist[1] + t[1]) / 2 - 1, 1), (*t, .7)], 'rr') if px.get(q) == 'w'})
def vambrace(px, P): lay(px, rim(poly(P, 'r', True), 'w'))
def swung(T, way, turn=2):
    """the tail's places with its tip moved by way, the root stays"""
    n = len(T) - 1; return [(x + way[0] * (j / n) ** turn, y + way[1] * (j / n) ** turn, r) for j, (x, y, r) in enumerate(T)]
def side3(px, way, tip, fire, b, h):
    lay(px, tube([(-5, -13, 5), (-1, -8, 3.4), (-5, -3, 2.2)], 'ww'), tube([(-5, -1, 1.6), (0, -1, 1.5)], 'ww')); toes(px, -1, 0)
    lay(px, tube([(12, -14, 3), (16, -18, 2.4), (17, -9, 2), (18, -1, 1.8)], 'ww'))
    C = crv(swung([(-6, -15 - b, 8.5), (-15, -18 - b, 7), (-21, -24 - b, 5), (-19, -31.5 - b, 4), (-10, -34.5 - b, 3.2), (0, -34 - b, 2.5), (6, -31.5 - b, 1.8)], way)); D = crv([(-11, -14 - b, 8.5), (-2, -15 - b, 8.5), (7, -13 - b, 7.5), (15, -9, 5)])
    lay(px, tube(C, 'rw', -.15, raw=True), tube(D, 'rw', -.35, raw=True)); scutes(px, C, .27, .9, 6, (9, 6), (3.6, 2.8)); scutes(px, D, .3, .8, 2, (10, 8), (3, 3), seam=0)
    p, q = C[-8], C[-1]; blade(px, q[0], q[1], math.degrees(math.atan2(q[1] - p[1], q[0] - p[0])) - 10 + tip, 14, 5, fire, 3)
    lay(px, tube([(-12, -13, 6), (-6, -9, 4.4), (-11, -4, 2.6)], at=-.4), tube([(-12, -1, 1.8), (-6, -1, 1.7)])); toes(px, -7, 0)
    fan(px, (2, -25 - b), (6, -19 - b), [(-8, -26 - b), (-14, -19 - b), (-13, -10), (-4, -5)], [(-7, -22 - b), (-9, -15 - b), (-6, -9)], (4, -7))
    lay(px, tube([(2, -24 - b, 2.8), (5, -19 - b, 3.4), (8, -11, 3), (9, -2, 2.4)]), tube([(9, -1, 2), (14, -1, 1.7)])); toes(px, 13, 0); vambrace(px, [(-1, -24 - b), (2, -28 - b), (6, -23 - b), (9, -16 - b), (8, -9 - b), (3, -16 - b)])
    lay(px, tube([(16, -17 + h, 1.6), (22, -20.5 + h, 1.4), (27, -18.5 + h, 1), (30, -14 + h, .4)], 'uu'))
    grid(px, SIDE3, 9, -15 + h); lay(px, tube([(11, -14 + h, 1.9), (16, -18 + h, 1.9), (23, -17.5 + h, 1.4), (29, -12.5 + h, .4)], 'su'))
def front3(px, way, tip, fire, b, h):
    C = crv(swung([(5, -18 - b, 6.5), (12, -23 - b, 5), (13.5, -29 - b, 4), (8, -35 - b, 3.3), (0, -35 - b, 2.4)], way, 1))
    for s in (-1, 1): lay(px, tube([(s * 7, -10, 5), (s * 11, -5, 3), (s * 10, -1, 2.2)], 'ww'))
    lay(px, tube(C, 'rw', -.15, raw=True)); scutes(px, C, .4, .68, 2, (9, 8), (2.6, 2.4), side=-1, seam=.3); lay(px, tube([(-12, -16 - b, 6), (0, -16 - b, 6.4), (12, -16 - b, 6)], at=-.1))
    for s in (-1, 1):
        fan(px, (s * 19, -30 - b), (s * 19, -21 - b), [(s * 24, -34 - b), (s * 30, -28 - b), (s * 30, -17), (s * 24, -8)], [(s * 25, -29 - b), (s * 25, -21), (s * 23, -13)], (s * 17, -6))
        lay(px, tube([(s * 8, -14 - b, 5), (s * 13, -20 - b, 4), (s * 18, -27 - b, 3.2)])); lay(px, tube([(s * 18, -28 - b, 3), (s * 19, -22 - b, 3.6), (s * 17, -11, 3.1), (s * 15, -2, 2.5)]), tube([(s * 12, -1, 1.8), (s * 18, -1, 1.8)])); toes(px, s * 15 - 3, 0, 4); vambrace(px, [(s * 15, -27 - b), (s * 18, -33 - b), (s * 22, -27 - b), (s * 21, -19 - b), (s * 17.5, -12 - b), (s * 16, -19 - b)])
        lay(px, tube([(s * 23, -33 - b, 1.5), (s * 24, -36 - b, 1.2), (s * 22, -40 - b, .4)], 'su'))
    cheeks(px, h, ((4, -13, 14, -10, 4, -6),)); mirror(px, FRONT3, 0, -18 + h)
    for s in (-1, 1): lay(px, tube([(s * 8, -15 + h, 1.6), (s * 13, -17.5 + h, 1.8), (s * 17, -14 + h, 1.8), (s * 16.5, -9 + h, 1.3), (s * 13, -5 + h, .4)], 'su'))
    blade(px, C[-1][0], C[-1][1] + 3.5, 90 - tip, 13, 4.6, fire)
def side2(px, way, tip, fire, b, h):
    lay(px, tube([(-4, -12, 4), (0, -7, 3), (-4, -3, 2)], 'ww'), tube([(-4, -1, 1.5), (0, -1, 1.4)], 'ww')); toes(px, -1, 0)
    lay(px, tube([(9, -13, 3), (13, -17, 2.2), (14, -8, 1.8), (15, -1, 1.6)], 'ww'))
    C = crv(swung([(-7, -14 - b, 6.5), (-16, -14 - b, 5), (-22, -20 - b, 3.8), (-22, -28 - b, 2.8), (-16, -32 - b, 2)], way)); D = crv([(-9, -13 - b, 7.5), (-1, -15 - b, 7.5), (6, -15 - b, 6), (12, -14, 4)]); lay(px, tube(C, 'rw', -.15, raw=True), tube(D, 'rw', -.35, raw=True)); scutes(px, C, .42, .88, 4, (7, 5), (3.4, 2.4), seam=.35)
    p, q = C[-6], C[-1]; blade(px, q[0], q[1], math.degrees(math.atan2(q[1] - p[1], q[0] - p[0])) + tip - 8, 10, 4, fire, 2.4)
    lay(px, tube([(-8.5, -11.5, 5.6), (-4, -8, 3.8), (-9, -4, 2.2)], at=-.4), tube([(-10, -1, 1.6), (-5, -1, 1.5)])); toes(px, -6, 0)
    fan(px, (0, -26 - b), (3, -19 - b), [(-9, -28 - b), (-15, -20 - b), (-13, -10), (-4, -5)], [(-8, -23 - b), (-10, -15 - b), (-6, -9)], (2, -7))
    lay(px, tube([(0, -25 - b, 2.2), (3, -19 - b, 2.8), (6, -10, 2.4), (7, -2, 2)]), tube([(7, -1, 1.7), (11, -1, 1.5)])); toes(px, 10, 0); vambrace(px, [(-2, -24 - b), (0, -27.5 - b), (4, -22 - b), (6, -12 - b), (1, -17 - b)])
    grid(px, SIDE2, 9, -20 + h); lay(px, tube([(10, -18 + h, 1.6), (15, -21 + h, 1.4), (21, -20 + h, .4)], 'su'))
def front2(px, way, tip, fire, b, h):
    C = crv(swung([(4, -16 - b, 5), (10, -23 - b, 4), (12, -30 - b, 3), (8, -34 - b, 2.2)], way)); lay(px, tube(C, 'rw', -.15, raw=True)); scutes(px, C, .42, .78, 2, (7, 6), (3, 2.6), side=-1, seam=.3); blade(px, C[-1][0], C[-1][1], 222 + tip, 10, 4, fire, -2.4)
    for s in (-1, 1): lay(px, tube([(s * 6, -9, 4), (s * 9, -5, 2.6), (s * 8, -1, 2)], 'ww'))
    lay(px, tube([(-9, -17 - b, 5), (0, -19 - b, 6.9), (9, -17 - b, 5)], at=-.1))
    for s in (-1, 1):
        fan(px, (s * 15, -26 - b), (s * 16, -18 - b), [(s * 20, -33 - b), (s * 26, -24 - b), (s * 26, -14), (s * 22, -7)], [(s * 21, -25 - b), (s * 22, -18), (s * 21, -12)], (s * 15, -6))
        lay(px, tube([(s * 7, -17 - b, 4), (s * 15, -24 - b, 2.8), (s * 16, -20 - b, 2.8), (s * 15, -10, 2.6), (s * 13, -2, 2.1)]), tube([(s * 11, -1, 1.5), (s * 15, -1, 1.5)])); toes(px, s * 13 - 2, 0, 3); vambrace(px, [(s * 13, -22 - b), (s * 15, -27 - b), (s * 18, -22 - b), (s * 15.5, -13 - b)])
    cheeks(px, h, ((4, -14, 10, -11, 4, -9),)); mirror(px, FRONT2, 0, -18 + h)
    for s in (-1, 1): lay(px, tube([(s * 7, -15 + h, 1.4), (s * 11, -17 + h, 1.5), (s * 13.5, -13.5 + h, 1.2), (s * 12, -9 + h, .4)], 'su'))
WAY = {('side', 3): ((-5, -.6, -14), (5, 4.5, 16)), ('front', 3): ((3, 0, -8), (-1, 4, 4)), ('side', 2): ((-4, 1, -10), (4, 2, 16)), ('front', 2): ((3, 1, 10), (-4, 1, -14))}     # tail drawn back, tail stabbing: x y of its tip, degrees of the blade
def live(me):
    t = me.c.t % 144; ease = lambda a, b: smoothstep(max(0, min(1, (t - a) / (b - a))))
    a = -ease(30, 74) + 2 * ease(88, 92) - ease(102, 136); fire = 0 if t < 56 or t > 126 else 1 if t < 68 or t > 118 else 2 if t < 80 or t > 108 else 3; me.st = (round(a * 6), min(fire, me.level))
def paint(px, F, S, dep, lv, i, P, view):
    a, fire = P.st or (0, 0); back, stab = WAY[view, lv]; a /= 6; i %= 8; m = [abs(a) * v for v in (stab if a > 0 else back)]; px.clear(); b = (0, 0, 1, 1, 1, 1, 0, 0)[i]; h = (0, 0, 0, 0, 1, 1, 1, 0)[i]; {('front', 2): front2, ('front', 3): front3, ('side', 2): side2, ('side', 3): side3}[view, lv](px, m[:2], m[2], fire, b, h)
    for q in [q for q in px if q[1] > 1]: del px[q]
    out, todo = set(), [(-40, -50)]                  # bits of ground shut in between two parts are ink, only the wide gaps stay open
    while todo:
        q = todo.pop()
        if q in out or q in px or not (-41 < q[0] < 41 and -51 < q[1] < 3): continue
        out.add(q); todo += [(q[0] + 1, q[1]), (q[0] - 1, q[1]), (q[0], q[1] + 1), (q[0], q[1] - 1)]
    for q in {(x, y) for x in range(-40, 41) for y in range(-50, 2)} - out - set(px):
        if q in px: continue
        hole, todo = {q}, [q]
        while todo:
            x, y = todo.pop()
            for e in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if e not in px and e not in hole: hole.add(e); todo.append(e)
        if len(hole) < 5: px.update(dict.fromkeys(hole, 'k'))
