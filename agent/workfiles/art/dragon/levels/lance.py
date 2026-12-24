"""lance.py: The Lance. from level 2 the kit's body is dropped and he is laid by hand in 2d: masks from curves, each part inked and lit by one rule, the heads as letter grids.
st: (near or left scythe, far or right scythe, tail) in steps, 0 is rest. side view faces right, front view is mirrored but for its light"""
import math
from scene import *
FORM = {2: Form(1.5), 3: Form(2.5)}
def spl(P, n=8):
    m = len(P); out = []
    for i in range(m - 1):
        a, b, c, d = (P[min(m - 1, max(0, i + j))] for j in (-1, 0, 1, 2))
        for t in range(n): t /= n; out.append(tuple(.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t + (3 * q - p - 3 * r + s) * t ** 3) for p, q, r, s in zip(a, b, c, d)))
    return out + [tuple(map(float, P[-1]))]
def limb(*P): return {(x, y) for a, b, r in spl(P) for x in range(int(a - r) - 2, int(a + r) + 3) for y in range(int(b - r) - 2, int(b + r) + 3) if (x - a) ** 2 + (y - b) ** 2 <= max(r, .5) ** 2}
def poly(Q):
    m = set()
    for y in range(math.floor(min(q[1] for q in Q)) - 1, math.ceil(max(q[1] for q in Q)) + 2):
        xs = sorted(a[0] + (y + .01 - a[1]) * (b[0] - a[0]) / (b[1] - a[1]) for a, b in zip(Q, Q[1:] + Q[:1]) if (a[1] <= y + .01) != (b[1] <= y + .01))
        for a, b in zip(xs[::2], xs[1::2]): m |= {(x, y) for x in range(math.ceil(a - .3), math.floor(b + .3) + 1)}
    return m
def turn(P, at, deg, by=(0, 0)): c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg)); return [(at[0] + by[0] + (x - at[0]) * c + (y - at[1]) * s, at[1] + by[1] - (x - at[0]) * s + (y - at[1]) * c) for x, y in P]
def flip(m): return {(-x, y) for x, y in m} if isinstance(m, set) else [(-q[0], *q[1:]) for q in m]
def lay(px, m, base, dark=None, off=(1, 2), ink=True):   # a part: ink round it over what lies behind, its base, its dark side where the mask ends towards off
    if ink: px.update({(x + a, y + b): 'k' for x, y in m for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + a, y + b) not in m})
    px.update({(x, y): dark if dark and ((x + off[0], y + off[1]) not in m or (x, y + off[1]) not in m) else base for x, y in m})
def grid(px, rows, ox, oy): px.update({(ox + x, oy + y): c for y, r in enumerate(rows) for x, c in enumerate(r) if c not in '. '})
def claws(px, x, y, n, way, far=False):                  # way 1: they point right; 0: at you
    for j in range(n):
        if way: grid(px, ('kk.', 'suk', 'kk.') if j == 0 else ('sk', 'kk'), x + 1 - 3 * j, y - (1 if j == 0 else 0))
        else: grid(px, ('sk', 'sk', 'kk') if not far else ('uk', 'kk'), x + 2 * j, y - 1)
def scythe(px, bone, hem, ribs, skin, arm, tip, w0, off, cut=.66):    # bone: the lit upper edge; hem: its points are the finger ends, straight between them; ribs: how far along bone each finger starts
    B = spl(bone, 10); m = poly(B + hem[::-1]); lay(px, m, *skin, off=off); n = len(B)
    for at, h in ribs: a = B[int(at * (n - 1))]; q = limb((*a, 1.5), (a[0] * .5 + hem[h][0] * .5, a[1] * .5 + hem[h][1] * .5, 1.1), (*hem[h], .6)) & m; px.update({p: arm[0] for p in q})
    e = {}
    for j, (a, b) in enumerate(B):
        t = j / (n - 1); r = w0 * (1 - .62 * t)
        for x in range(int(a - r) - 2, int(a + r) + 3):
            for y in range(int(b - r) - 2, int(b + r) + 3):
                if (x, y) in m and (x - a) ** 2 + (y - b) ** 2 <= r * r: e[x, y] = max(e.get((x, y), 0), t)
    for (x, y), t in e.items(): low = any((x + a, y + b) not in e for a, b in ((0, 1),)) ; px[x, y] = tip[low] if t > cut else arm[0] if not low else arm[1]
HEAD3 = '''
kkkkkk................
kssssskkk.............
krrrsssssskkk.........
krkkrrrrrsssskkk......
krkokkkrrrrrrsssskk...
.krkoookrrrrrrrrrsskk.
.krrkkkrrrrrrrrrrrrrrk
kkwwrrrrrrrrrrrrkkrrrk
krrkwwrrkkkkrrrrrrrrwk
.krwkwrkWkkkkkkkkkkwWk
..kkkkwrrkWkkWkkkkk.Wk
.....kkwwrrrrrkkk...k.
.......kkwwwkk........
.........kkk..........'''.split('\n')[1:]
HEAD2 = '''
kkkkk............
krrrrkkkk........
krkkrrrrrkkk.....
krkokkrrrrrrkk...
.krkookrrrrrrrkk.
.kwrkkrrrrrrrkrrk
..kwrrrkkkkkrrrwk
..kwwrkWkkWkkkkWk
...kkwwrrrrkkk.k.
.....kwwwwkk.....
......kkkk.......'''.split('\n')[1:]
FACE2 = '''
......k.k......
.....kskuk.....
.....kskuk.....
.....kskuk.....
.....kskuk.....
....kssksuk....
....kssksuk....
....kssksuk....
kk..krrrrwk..kk
krkkrrrrrwwkkwk
.krrrrrrrwwwwk.
..kkkrrrrwkkk..
..kookrrwkook..
..kkookrkookk..
...krrrrrwwk...
...krrrrrwwk...
....krrrwwk....
....krkrkwk....
....kkrrwkk....
....kWkkkWk....
.....k...k.....'''.split('\n')[1:]
FACE3 = '''
........k........
.......ksk.......
.......ksk.......
.......ksk.......
.......ksk.......
.......ksk.......
.......ksk.......
......kssuk......
......kssuk......
......kssuk......
......kssuk......
......kssuk......
......kssuk......
k.....kssuk.....k
krkk.krssuwk.kkwk
krrrkkrssuwkkwwwk
.krrrrrrsrwwwwwk.
.kkrrrrrsrwwwwkk.
..kkkkrrsrwkkkk..
..kookkrrwkkook..
...kookrrwkook...
...krkkrrwkkwk...
...krrrrrwwwwk...
....krrrrwwwk....
....krrrrwwwk....
....krkrrwkwk....
....kkrrrwwkk....
....kWkrrwkWk....
....kWkkkkkWk....
.....k.....k.....'''.split('\n')[1:]
def side3(px, a, b, c, up):
    S = [(-2, -18), (-10, -22), (-18, -26), (-25, -31), (-28, -38)]; H = [(-5, -10), (-11, -14), (-13, -19), (-19, -18), (-21, -23), (-28, -25), (-28, -38)]; hub = (-3, -16); U = lambda *P: [(x, y - up, *r) for x, y, *r in P]; ribs = ((.2, 1), (.4, 3), (.62, 5))
    far = lambda P: turn([(-3 + (x + 3) * .88, -16 + (y + 16) * .88) for x, y in P], hub, -15 + 6 * b, (1, -1 - up))
    scythe(px, far(S), far(H), ribs, 'ww', 'ww', 'su', 2.2, (1, 1))
    lay(px, limb((6, -11, 4), (12, -7, 2.4), (17, -3, 1.8), (20, -1, 1.5)), 'w', 'k', (0, 1)); claws(px, 22, -1, 2, 1)
    y = -14 - c; lay(px, limb((-13, -14, 4), (-19, (-14 + y) / 2, 2.4), (-24, y, 1.4)), 'r', 'w')
    lay(px, poly([(-22, y), (-23, y - 3.4), (-31, y), (-23, y + 3)]), 's', 'u', (0, 1))
    lay(px, limb(*U((-12, -13, 4.6), (-6, -13, 4.6), (0, -14, 5), (7, -14, 4.4), (13, -14, 3.8))), 'r', 'w', (1, 3))
    lay(px, limb((-12, -12 - up, 4.6), (-8, -7, 3), (-16, -4, 1.8), (-14, -1, 1.6), (-9, -1, 1.6)), 'r', 'w'); claws(px, -7, -1, 3, 1)
    scythe(px, turn(S, hub, -6 * a, (0, -up)), turn(H, hub, -6 * a, (0, -up)), ribs, 'ww', 'rw', 'su', 4.6, (1, 1))
    lay(px, limb((0, -14 - up, 4.4), (-3, -8, 2.7), (3, -4, 2), (6, -1, 1.7), (9, -1, 1.7)), 'r', 'w'); claws(px, 11, -1, 3, 1)
    for q in (((11, -12), (11, -18), (5, -20), (-4, -23), (3, -14)),): lay(px, poly(U(*q)), 'r', 'w', (0, 1))
    lay(px, poly(U((18, -16), (12, -20), (4, -23), (-4, -28), (2, -21), (8, -16))), 's', 'u', (0, 2))
    grid(px, HEAD3, 8, -19 - up)
def front3(px, a, b, c, up):
    U = lambda *P: [(x, y - up) for x, y in P]
    S = [(7, -15), (15, -18), (23, -25), (28.6, -37)]; H = [(9, -9), (18, -8), (19, -13), (26, -14), (27, -19), (29.4, -23), (28.6, -37)]; hub = (8, -13)
    y = -4 - c; lay(px, limb((4, -8, 3), (15, -5, 2), (24, y, 1.2)), 'r', 'w', (0, 1)); lay(px, poly([(22, y), (23, y - 3), (29, y), (23, y + 3)]), 's', 'u', (0, 1))
    for s, k in ((-1, a), (1, b)):
        f = flip if s < 0 else lambda m: m; q = lambda P: f([(x, y - up) for x, y in turn(P, hub, 5 * k)])
        scythe(px, q(S), q(H), ((.2, 1), (.4, 3), (.62, 5)), 'ww', 'rw', 'su', 4.6, (1, 1))
        lay(px, f(limb((7, -8, 3), (9, -4, 2.2), (8, -1, 1.6))), 'w', 'k', (0, 1)); claws(px, 7 if s > 0 else -9, 0, 2, 0, True)
    for s in (-1, 1): f = flip if s < 0 else lambda m: m; lay(px, f(limb((6, -14 - up, 3.4), (12, -12 - up, 4), (16, -7, 2.9), (18, -2, 2.3))), 'r', 'w', (1, 1)); claws(px, 16 if s > 0 else -20, 0, 3, 0)
    lay(px, limb((0, -13 - up, 5), (0, -9 - up, 6)), 'w', 'k', (1, 3))
    for q in (((5, -8), (11, -13), (14, -20), (4, -15)), ((1, -12), (7, -15), (8, -23), (1, -17))):
        for f, c in ((flip, 'rw'), (list, 'rw')): lay(px, poly(U(*f(q))), *c, (1, 1))
    grid(px, FACE3, -8, -29 - up)
def side2(px, a, b, c, up):
    S = [(0, -19), (-7, -23), (-14, -27), (-19, -31), (-21, -34)]; H = [(-2, -9), (-9, -8), (-11, -14), (-19, -14), (-18, -20), (-23, -22), (-21, -34)]; hub = (-1, -16); U = lambda *P: [(x, y - up, *r) for x, y, *r in P]; ribs = ((.12, 1), (.35, 3), (.62, 5))
    far = lambda P: turn([(-1 + (x + 1) * .9, -16 + (y + 16) * .85) for x, y in P], hub, -16 + 6 * b, (2, -1 - up))
    scythe(px, far(S), far(H), ribs, 'ww', 'ww', 'ww', 2, (1, 1))
    lay(px, limb((5, -11, 3.6), (8, -6, 2.4), (10, -3, 1.8), (12, -1, 1.5)), 'w', 'k', (0, 1)); claws(px, 14, -1, 2, 1)
    y = -9 - c; lay(px, limb((-9, -11, 3.4), (-15, (-10 + y) / 2, 2), (-21, y, 1.2)), 'r', 'w'); lay(px, poly([(-20, y), (-21, y - 2), (-27, y), (-21, y + 2)]), 's', 'u', (0, 1))
    lay(px, limb(*U((-8, -11, 4), (-3, -13, 4.4), (2, -15, 5), (7, -17, 3.6), (11, -17, 3))), 'r', 'w', (1, 3))
    lay(px, limb((-8, -10 - up, 4), (-5, -6, 2.8), (-10, -3, 1.6), (-8, -1, 1.5), (-5, -1, 1.5)), 'r', 'w'); claws(px, -3, -1, 2, 1)
    scythe(px, turn(S, hub, -6 * a, (0, -up)), turn(H, hub, -6 * a, (0, -up)), ribs, 'ww', 'rw', 'su', 4.6, (1, 1), .8)
    lay(px, limb((1, -14 - up, 4.4), (-1, -8, 2.6), (2, -4, 1.9), (4, -1, 1.6), (6, -1, 1.5)), 'r', 'w'); claws(px, 8, -1, 3, 1)
    lay(px, poly(U((9, -11), (9, -17), (4, -19), (-3, -20), (3, -13))), 'r', 'w', (0, 1)); lay(px, poly(U((17, -21), (11, -24), (5, -28), (1, -32), (5, -26), (11, -21))), 'u'); lay(px, poly(U((14, -19), (8, -22), (2, -25), (-2, -29), (2, -22), (8, -18))), 's', 'u', (0, 1))
    grid(px, HEAD2, 8, -22 - up)
def front2(px, a, b, c, up):
    U = lambda *P: [(x, y - up) for x, y in P]
    S = [(8, -19), (14, -22), (19, -26), (22, -34)]; H = [(9, -7), (17, -3), (17, -10), (24, -9), (22, -16), (26, -19), (22, -34)]; hub = (9, -16)
    y = -3 - c; lay(px, limb((4, -7, 3), (12, -4, 1.8), (18, y, 1.2)), 'r', 'w', (0, 1)); lay(px, poly([(18, y), (19, y - 2), (25, y), (19, y + 2)]), 's', 'u', (0, 1))
    for s, k in ((-1, a), (1, b)):
        f = flip if s < 0 else lambda m: m; q = lambda P: f([(x, y - up) for x, y in turn(P, hub, 5 * k)])
        scythe(px, q(S), q(H), ((.12, 1), (.35, 3), (.62, 5)), 'ww', 'rw', 'su', 4.4, (1, 1), .8)
        lay(px, f(limb((5, -9, 3), (6, -4, 2.2), (5, -1, 1.7))), 'w', 'k', (0, 1)); claws(px, 4 if s > 0 else -6, 0, 2, 0, True)
    for s in (-1, 1): f = flip if s < 0 else lambda m: m; lay(px, f(limb((6, -17 - up, 3.4), (11, -16 - up, 3.8), (12, -8, 2.5), (13, -2, 2.1))), 'r', 'w', (1, 1)); claws(px, 11 if s > 0 else -15, 0, 3, 0)
    lay(px, limb((0, -17 - up, 5.4), (0, -12 - up, 4.6)), 'w', 'k', (1, 3))
    for f in (flip, list): lay(px, poly(U(*f(((3, -12), (8, -17), (9, -25), (2, -19))))), 'r', 'w', (1, 1))
    grid(px, FACE2, -7, -25 - up)
def paint(px, F, S, dep, lv, i, P, view):
    st = P.st or (0, 0, 0); up = int(i % 8 in (3, 4, 5, 6)); px.clear(); {('side', 2): side2, ('side', 3): side3, ('front', 2): front2, ('front', 3): front3}['side' if view == 'side' else 'front', lv](px, *st, up)
def live(me):                                       # the two scythes shut like shears, slow then a snap, and open again one after the other; later the tail lifts its point and thrusts
    t = me.c.t % 144; key = lambda *K: next((v for at, v in reversed(K) if t >= at), 0); a = key((30, 1), (38, 2), (42, 3), (44, 4), (62, 3), (65, 2), (69, 1), (75, 0)); b = key((34, 1), (41, 2), (44, 4), (70, 3), (73, 2), (77, 1), (84, 0)); c = key((100, 1), (106, 2), (112, 3), (128, 1), (130, 0))
    me.st = (a, b, c) if me.level == 3 else (min(a, 2), min(b, 2), min(c, 1))
