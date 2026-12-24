# trap.py: The Wing Jaw. his wings are a mouth and he is what sits in the throat; all of him is drawn in 2d, a view and level from the same few masses. st = (how far the jaws stand open -4 shut .. 0 rest .. 6 wide, how far his own jaw 0 1)
from scene import *
import skulls
from drake import smoothstep
FORM = {2: Form(2), 3: Form(3)}
def limb(pts, light='r', dark='w', edge=.35):        # a tapered bone or muscle, (x, up, radius) root to tip, lit from the upper left -> px
    o = {}; line = [(x, -y, max(r, .3)) for x, y, r in skulls.curve(pts, 9)]; R = max(p[2] for p in line) + 1
    for y in range(math.floor(min(p[1] for p in line) - R), math.ceil(max(p[1] for p in line) + R) + 1):
        for x in range(math.floor(min(p[0] for p in line) - R), math.ceil(max(p[0] for p in line) + R) + 1):
            d, a, b, r = min((math.hypot(x - a, y - b) - r, a, b, r) for a, b, r in line)
            if d <= 0: o[x, y] = dark if (x - a) * .6 + (y - b) > r * edge else light
    return clean(o, max(p[2] for p in pts) > 1.5 and pts[-1][2] > 1)
ROUND = (1, 0), (-1, 0), (0, 1), (0, -1)
def clean(o, blunt=False):                           # no lone px in a mass; blunt: no spur at its edge
    for _ in (0, 1):
        for q in [q for q in o if blunt and sum((q[0] + a, q[1] + b) in o for a, b in ROUND) < 2]: del o[q]
        for (x, y), c in list(o.items()):
            n = [o.get((x + a, y + b)) for a, b in ROUND]; e = [v for v in n if v and v != c]
            if n.count(c) < 2 and len(e) > 1: o[x, y] = max(e, key=e.count)
    return o
def poly(pts, c):
    o = {}; P_ = [(x, -y) for x, y in pts]
    for y in range(math.floor(min(p[1] for p in P_)), math.ceil(max(p[1] for p in P_)) + 1):
        for x in range(math.floor(min(p[0] for p in P_)), math.ceil(max(p[0] for p in P_)) + 1):
            if sum((b > y) != (e > y) and x < (d - a) * (y - b) / (e - b) + a for (a, b), (d, e) in zip(P_, P_[1:] + P_[:1])) % 2: o[x, y] = c
    return o
def grid(rows, x, y): return {(round(x) + i, j - round(y)): c for j, r in enumerate(rows.split()) for i, c in enumerate(r) if c != '.'}      # x y: its upper left
class Sheet(dict):
    def lay(s, own, ink=True):                       # over all that lies there, with its own outline
        if ink:
            for x, y in own:
                for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if q not in own: s[q] = 'k'
        s.update(own)
def between(a, b, hub, sag, n=8):                    # the hem from finger to finger, hollow toward the hand
    m = [(a[k] + b[k]) / 2 + (hub[k] - (a[k] + b[k]) / 2) * sag * 2 for k in (0, 1)]
    return [tuple(a[k] * (1 - t) ** 2 + 2 * m[k] * t * (1 - t) + b[k] * t * t for k in (0, 1)) for t in (j / n for j in range(n + 1))]
def fan(hub, tips, sag=.2, lip=2.2, rib=.8, skin='w', roots=None):      # a wing's skin from one hand, its fingers over it, its hem a red lip; roots: where on the arm each finger springs, None: the arm is that finger
    o = {}
    for a, b in zip(tips, tips[1:]):
        hem = between(a, b, hub, sag); p = poly([hub, *hem], skin); o.update({q: 'r' if min(math.hypot(q[0] - x, -q[1] - y) for x, y in hem) < lip else c for q, c in p.items()})
    for t, r in zip(tips, roots or [hub] * len(tips)):
        if r: o.update(limb([(*r, rib), ((r[0] + t[0]) / 2 + (t[0] - r[0]) * .08, (r[1] + t[1]) / 2 + 1, rib), (*t, rib)], 'r', 'r'))
    return clean(o)
def tooth(at, way, r=1.7): return limb([(at[0] - way[0] * .12, at[1] - way[1] * .12, r), (at[0] + way[0] * .5 + way[2], at[1] + way[1] * .5, r * .8), (at[0] + way[0], at[1] + way[1], .3)], 's', 'u', .5)
def spade(x, y, k=1, up=0):                          # the tail's end: a broad bone leaf with two barbs, its upper half lit; up: turned, it looks to the right
    pts = [(0, 1.2), (3, 6), (4, 3.4), (13, 0), (4, -3.4), (3, -6), (0, -1.2)]; c, n = math.cos(up), math.sin(up); turn = lambda P: [(x + (a * c - b * n) * k, y + (a * n + b * c) * k) for a, b in P]
    return {**poly(turn(pts), 's'), **poly(turn([(0, -.4), (13, -.4), (4, -3.4), (3, -6), (0, -1.2)]), 'u')}
FACES = dict(front3="""
....kkkkkkk....
..kkrrrrrwwkk..
.krrrrrrrrwwwk.
.kkkrrrrrrwkkk.
.kookkrrrkkook.
.kkoookrkoookk.
..kkkkrrrkkkk..
..krrrrrrrwwk..
...krrrrrwwk...
...krrrrrwwk...
..krrrrrrrwwk..
..krkrrrrwkwk..
..krrrrrrwwwk..
..kkWkkkkkWkk..
...kWk...kWk...
....k.....k....""", front3o="""
....kkkkkkk....
..kkrrrrrwwkk..
.krrrrrrrrwwwk.
.kkkrrrrrrwkkk.
.kookkrrrkkook.
.kkoookrkoookk.
..kkkkrrrkkkk..
..krrrrrwwwwk..
..krkrrrwwkwk..
..krrrrrwwwwk..
..kWkWkkkWkWk..
..kkooWWWookk..
..kwkoooookwk..
..kwWkkkkkWwk..
...krrrrwwwk...
....kkkkkkk....""", side3="""
....kkkkkk.........
...krrrrrrkkk......
..krrrkkkkrrrkk....
..krrrkoookrrrrkk..
..krrrrkkokrrrrrrk.
..kwrrrrrrrrrrrkrrk
..kwwrrrkkrrrrrrrrk
..kwwwrkWkkkkkrrrwk
..kwwwwkkkWkWkkkkWk
..kwwwwwkkkkkkWkkk.
...kkwwwwwwwkkkk...
.....kkkwwwwwwwk...
........kkkkkkk....""", side3o="""
....kkkkkkkkkk.....
...krrrrrrrrrrkkk..
..krrrkkkkrrrrrrrk.
..krrrkookkrrrrkrrk
..krrrrkkorrrrrrrrk
..kwrrrrrrkkkkrrrwk
..kwwrrrkkWkWkkkkWk
..kwwwrkoookk...kk.
..kwwwkoWook.......
..kwwwkoooWkkk.....
..kwwwwkookkWkkWk..
...kwwwwkkkkkkkWk..
....kkwwwwwwwwwwk..
......kkkkkkkkkk...""", front2="""
...kkkkkkk...
..krrrrwwwk..
.krrrrrwwwwk.
.kkkrrrwwkkk.
.kookkrkkook.
..kkokrkokk..
..krrrrwwwk..
...krrrwwk...
...krrrwwk...
..krkrrwkwk..
..krrrrwwwk..
..kkWkkkWkk..
...kWk.kWk...
....k...k....""", side2="""
.....kkkk........
...kkrrrrkkk.....
..krrrkkkrrrkk...
..krrrkokkrrrrk..
..krrrrkorrrrrrk.
..kwrrrrrrrrrkrrk
..kwwrrkkrrrrrrrk
..kwwwkWkkkkkrrwk
..kwwwwkkWkWkkkWk
...kwwwwkkkkkkkk.
....kkwwwwwwwk...
......kkkkkkk....""")
def hand(s, wrist, knuckles, claws, m=1, back=1.6):            # a hand on the ground: palm, then the knuckles one over the other, a claw out of each. knuckle (x, up, radius), claw way
    for (x, y, r), c in zip(knuckles, claws): s.lay(tooth((m * x, y + r * .6), (m * c[0], c[1], m * c[2]), c[3]))
    s.lay(limb([(m * wrist[0], *wrist[1:]), (m * knuckles[0][0], knuckles[0][1] + .8, knuckles[0][2] + .8)], edge=.2))
    for x, y, r in knuckles: s.lay(limb([(m * (x + back), y + 1.3, r), (m * x, y, r * .8)], edge=.35))
def upper(m, u, d, br): return lambda x, y: (m * (x + (.2 * u if x > 12 else 0)), y + br + u * (.7 if x < 12 else .5) - d * (1.7 if x < 28 else .4))
def front3(o, jaw, br):
    s = Sheet(); u = max(o, 0) * .9; d = max(-o, 0)
    s.lay(limb([(16, 5, 3), (23, 3.6, 2.6), (27, 4.6, 1.9), (27.2, 6.6, 1.4)])); s.lay(spade(26.6, 6.4, .7, 1.5))
    s.lay(limb([(-7, 23 + br, 5), (0, 24 + br, 5.4), (7, 23 + br, 5)], 'w', 'w'))
    s.lay(poly([(-22, 11), (-20, 30), (0, 27 + br), (20, 30), (22, 11), (12, 12), (7, 9), (-7, 9), (-12, 12)], 'k'), False)
    for m in (-1, 1):                                # the outer sails, all that is left of the wings he had
        w = upper(m, u, d, br); hub = w(18, 33); T = [w(25.5, 36.4 - (m > 0) * 2), w(28, 26 + (m > 0)), w(24.6, 17)]; s.lay(fan(hub, [*T, w(21, 17)], .34, 1.2, roots=[hub, hub, hub, None])); s.lay(tooth(T[0], (m * 2.2, 4, 0), 1.4)); s.lay(tooth(T[1], (m * 1.6, -4, 0), 1.2))
    hy = 23 + br - .3 * u - d * .5
    s.lay(grid(FACES['front3o' if jaw else 'front3'], -7, hy), False)
    for m in (-1, 1): s.lay(limb([(m * 5, hy - 1.4, 1.5), (m * 9, hy + 1, 1.3), (m * 10.5, hy + 5, .4)], 's', 'u'))
    for m in (-1, 1):
        low = -.4 * u + d * .5
        s.lay(tooth((m * 23, 14.4), (m * 5, 1.6, 0), 1.5)); s.lay(limb([(m * 21.6, 16, 2), (m * 22, 13.4, 3), (m * 21.4, 8.6, 2.4), (m * 19.4, 5.4, 1.5)], edge=.2))
        hand(s, (19.4, 5.4, 1.6), ((15, 2.6, 2.4), (9, 2, 2)), ((-.8, 9.4 + low, 1.4, 1.9), (-1.6, 6 + low * .7, 1.1, 1.6)), m)
        w = upper(m, u, d, br); hub = w(18.6, 33 + .3 * d); tips = [w(7, 26), w(13.4, 22.5), w(20.4, 18.5)]
        for t, l in zip(tips[1:], (6, 10)): s.lay(tooth(t, (-m * .8, -l, m * .7)))
        s.lay(fan(hub, [w(0, 26 + .6 * d), *tips, w(22, 26)], .22, 1.3, roots=[None, None, w(14, 33), hub, None])); s.lay(tooth(w(12.6, 37), (m * 1.4, 4.6, -m * .6), 1.5))
        s.lay(limb([w(2.8, 26.4 + .6 * d) + (2.8,), w(7, 31 + .4 * d) + (1.9,), w(12, 34.6) + (2.8,)], edge=.2)); s.lay(limb([w(12, 34.8) + (2.9,), w(16.4, 34) + (2.3,), w(20.4, 31) + (1.4,), w(22, 28.4) + (1.9,)], edge=.2))
    return s
def side3(o, jaw, br):
    s = Sheet(); u = max(o, 0) * .9; d = max(-o, 0); w = lambda x, y: (x, y + br + u * (.2 + x * .025) - d * .06 * x); hub = w(3, 36)
    s.lay(limb([(-10, 14, 5.5), (-17, 10, 3.4), (-21, 8, 2)])); s.lay({(-x - 41, y): c for (x, y), c in spade(-21, 8, .75).items()})
    s.lay(fan(w(3, 34), [w(3, 20), w(14, 23), w(15, 33)], lip=0, roots=[None] * 3)); s.lay(limb([(4, 6, 3), (16, 2, 2.4), (24, 5, 1.6)], 'w', 'w'))
    s.lay(tooth(w(-14, 36), (-3, 3, 0), 1.2)); s.lay(tooth(w(-19, 26), (-3, -1, 0), 1.2)); s.lay(fan(hub, [w(-14, 36), w(-19, 26), (-13, 17)], .28, 1.2))
    s.lay(poly([(-2, 8), (-4, 26), (10, 28), (13, 14), (6, 6)], 'k'), False)
    s.lay(limb([(-12, 13, 6), (-7, 19, 6.5), (-1, 20, 5)])); s.lay(limb([(-11, 12, 5.4), (-7, 7, 3), (-12, 3, 1.8), (-7, 1, 1.4)])); s.lay({(x, y): 's' for x, y in ((-5, -1), (-6, -1), (-5, 0), (-9, 0), (-9, -1))}, False)
    hx, hy = 7 + .4 * u - 1.2 * d, 22 + br
    s.lay(limb([(hx + 6, hy - 1.6, 1.9), (hx + 1, hy - 1.4, 1.8), (hx - 3, hy - 4, 1.2), (hx - 4.5, hy - 8, .3)], 's', 'u')); s.lay(grid(FACES['side3o' if jaw else 'side3'], hx, hy), False)
    s.lay(limb([(-3, 15.6, 4), (-1, 10.4, 2.7), (1.6, 6.4, 3.4)], edge=.75)); s.lay(limb([(1.6, 6.2, 3.5), (6.6, 4, 2.9), (12, 3.6, 1.6)], edge=.2))
    hand(s, (12, 3.6, 1.7), ((18, 2.4, 2.1), (23, 2.6, 2.4)), ((2, 5.4, .8, 1.6), (4.4, 10.4, 1.8, 2.1)), 1, -1.6)
    tips = [w(-8, 22), w(2, 24), w(13, 28), w(23, 31)]
    s.lay(tooth(w(16, 30.5), (2, -8, 1.2), 1.5)); s.lay(tooth(tips[3], (1, -8, 1)))
    s.lay({**poly([hub, w(15, 37), w(23, 33), tips[3]], 'w'), **fan(hub, tips, .2, 1.4, roots=[None, hub, w(9, 37), None])}); s.lay(tooth(w(-4, 36.6), (-3.4, 4, -.6), 1.6)); s.lay(limb([(-8, 21, 4.2), (-7, 27.6, 2.4), w(-2.4, 34.4) + (3.4,)], edge=.2)); s.lay(limb([w(-2.4, 34.6) + (3.4,), w(5, 37) + (3,), w(15.6, 36.8) + (1.5,), w(21, 34.6) + (2.4,), w(24, 32) + (1.7,)], edge=.2)); s.lay(tooth(w(25, 32), (4, -10, 2), 2))
    return s
def front2(o, jaw, br):
    s = Sheet(); d = -o * .8
    s.lay(limb([(14, 5, 2.4), (20, 4, 2), (24, 6, 1.5), (24.6, 8, 1)])); s.lay(spade(24.4, 8, .62, 1.4)); s.lay(limb([(-5, 24 + br, 4), (0, 26 + br, 4.4), (5, 24 + br, 4)], 'w', 'w')); s.lay(limb([(0, 20, 7), (0, 12, 5)], 'w', 'k', .7))
    for m in (-1, 1):
        s.lay(limb([(m * 3.5, 12, 2.6), (m * 6.6, 7, 2), (m * 6, 2.4, 1.6)], 'w', 'w')); s.lay({(m * x, y): 's' for x in (4, 7) for y in (0, -1)}); w = lambda x, y: (m * x, y + br)
        hub = w(16, 29); [s.lay(tooth(t, z, 1.1)) for t, z in ((w(24.4, 20), (m * 1.6, -3, 0)), (w(21, 32.4), (m * 1.4, 4, 0)))]; s.lay(fan(hub, [w(18, 15), w(24.4, 20), w(21, 32.4)], lip=1.2, roots=[None, hub, hub]))
    hy = 22 + br; s.lay(grid(FACES['front2'], -6, hy), False)
    for m in (-1, 1): s.lay(limb([(m * 4, hy - 1, 1.4), (m * 7, hy + 1, 1.1), (m * 8.5, hy + 4, .4)], 's', 'u'))
    for m in (-1, 1):
        w = lambda x, y: (m * x, y + br); hub = w(16, 29); s.lay(limb([(m * 15, 28 + br, 2.6), (m * 17.6, 20, 2.7), (m * 17.6, 12, 2.2), (m * 16.4, 6.4, 1.4)], edge=.2))
        hand(s, (16.4, 6.4, 1.5), ((15.4, 2.2, 1.9), (11.6, 1.8, 1.5)), ((-1.4, 7.4, 1.2, 1.5), (-1.4, 4.6, .8, 1.3)), m)
        t = w(11 - d, 19); s.lay(tooth(t, (-m, -5, m), 1.5)); s.lay(fan(hub, [w(3, 25), t, w(18, 19)], lip=1.3, roots=[None, hub, None])); s.lay(tooth(w(13.6, 31), (m * 1.4, 5, -m * .5), 1.4)); s.lay(limb([w(2.6, 26) + (2.6,), w(7, 28.8) + (1.7,), w(13, 30) + (2.7,)], edge=.2)); s.lay(limb([w(13, 29.4) + (2.7,), w(16.6, 27) + (2.4,), w(17.8, 22) + (2,)], edge=.2))
    return s
def side2(o, jaw, br):
    s = Sheet(); d = -o * .8; w = lambda x, y: (x, y + br - d * .06 * x); hub = w(0, 31)
    s.lay(limb([(-10, 12, 4.5), (-17, 9, 2.6), (-21, 7, 1.6)])); s.lay({(-x - 41, y): c for (x, y), c in spade(-21, 7, .5).items()}); s.lay(limb([(4, 12, 2.6), (12, 1.6, 1.8)], 'w', 'w'))
    s.lay(tooth(w(-13, 31), (-3, 3, 0), 1.1)); s.lay(tooth(w(-18, 21), (-3, -1, 0), 1.1)); s.lay(fan(hub, [w(-13, 31), w(-18, 21), (-13, 13)], .28, 1.2))
    s.lay(limb([(-11, 12, 5.4), (-5, 17, 5.6), (2, 18, 5), (8, 16, 4)])); s.lay(limb([(-10, 11, 4.6), (-6, 6, 2.6), (-11, 2.4, 1.6), (-6, 1, 1.3)])); s.lay({(x, y): 's' for x, y in ((-4, -1), (-5, -1), (-4, 0), (-8, 0), (-8, -1))}, False)
    s.lay(limb([(13, 19.4 + br, 1.6), (8, 19.6 + br, 1.6), (4.6, 17 + br, 1.1), (3.6, 13.6 + br, .3)], 's', 'u')); s.lay(grid(FACES['side2'], 7, 21 + br), False)
    s.lay(limb([(-2, 18, 3.4), (-1, 12.6, 2.2), (1, 8, 2.8)], edge=.75)); s.lay(limb([(1, 8, 2.9), (4.4, 5, 2.4), (7.6, 3.4, 1.4)], edge=.2))
    hand(s, (7.6, 3.4, 1.5), ((10.6, 2, 1.7), (14.4, 2.2, 1.9)), ((1.6, 3.6, .5, 1.3), (3.8, 7, 1.4, 1.6)), 1, -1.2)
    tips = [w(-7, 18), w(3, 21), w(13, 26)]; s.lay(fan(hub, tips, .2, 1.3, roots=[None, hub, None])); s.lay(tooth(w(-3.4, 31), (-2.6, 4.4, -.5), 1.4)); s.lay(limb([(-6, 18, 3.6), (-5.4, 23.6, 2), w(-2.4, 28.8) + (2.8,)], edge=.2)); s.lay(limb([w(-2.4, 29) + (2.8,), w(3, 31) + (2.4,), w(9.4, 30.2) + (1.3,), w(14, 27.8) + (1.9,)], edge=.2)); s.lay(tooth(w(15, 27), (3, -7, 1.4), 1.6))
    return s
DRAW = {('front', 3): front3, ('side', 3): side3, ('front', 2): front2, ('side', 2): side2}
def paint(px, F, S, dep, lv, i, P, view):
    if (view, lv) not in DRAW: return
    o, jaw = P.st or (0, 0); px.clear(); px.update(DRAW[view, lv](o, jaw, (0, 0, 1, 1, 1, 1, 0, 0)[i % 8]))
def live(me):                                        # long still; the jaws open slowly, stand wide, snap in 3 frames, stay locked, ease back
    t = me.c.t % 144; wide, shut = (6, -4) if me.level == 3 else (2, -3)
    o = 0 if t < 54 else wide * smoothstep((t - 54) / 36) if t < 104 else wide + (shut - wide) * (t - 103) / 3 if t < 106 else shut if t < 117 else shut * (1 - smoothstep((t - 117) / 16)) if t < 133 else 0
    me.st = (round(o), int(me.level == 3 and 76 <= t < 105))
