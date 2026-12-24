# bars.py: The Barred Gate. he rears up, the finger bones of his wings are the bars of two tall leaves, claws lock them in the middle, his tail comes round one side and is the bolt. drawn flat, by curve and by hand, far to near.
# st = (bolt drawn back, px; leaf open, px; phase of the fire 0 .. 5) at level 3, (tail along, px; its hook up, px; 0) at level 2
from scene import *
from skulls import curve
FORM = {2: Form(2), 3: Form(3)}
NEAR = ((1, 0), (-1, 0), (0, 1), (0, -1)); ROUND = (*NEAR, (1, 1), (1, -1), (-1, 1), (-1, -1))
def tube(pts, edge=.35, light=(-.45, -.9), tones='rw'):     # a bent, tapered body: pts (x, y, radius); edge: from how far off its middle the dark side begins
    line = curve(pts, 12); o = {}
    for x, y, r in line:
        for X in range(math.floor(x - r), math.ceil(x + r) + 1):
            for Y in range(math.floor(y - r), math.ceil(y + r) + 1):
                d = math.hypot(X - x, Y - y) - r
                if d <= .1 and d < o.get((X, Y), (9,))[0]: o[X, Y] = d, tones[int(-((X - x) * light[0] + (Y - y) * light[1]) > r * edge)]
    return {q: c for q, (_, c) in o.items()}
def poly(P, c='r'):
    o = {}; ys = [p[1] for p in P]; xs = [p[0] for p in P]
    for y in range(math.floor(min(ys)), math.ceil(max(ys)) + 1):
        for x in range(math.floor(min(xs)), math.ceil(max(xs)) + 1):
            if sum((b > y) != (e > y) and x < (d - a) * (y - b) / (e - b) + a for (a, b), (d, e) in zip(P, P[1:] + P[:1])) % 2: o[x, y] = c
    return o
def lay(px, own, line='k'):                          # over all that lies there, its line round it
    if line:
        for x, y in own:
            for a, b in NEAR:
                if (x + a, y + b) not in own: px[x + a, y + b] = line
    px.update(own)
def flip(P): return [(-p[0], *p[1:]) for p in P]
def grid(px, rows, x, y):                            # a drawn part, its upper left at x, y; '.' shows what is behind
    for j, r in enumerate(rows.split()):
        for i, c in enumerate(r):
            if c != '.': px[x + i, y + j] = c
FRONT3 = """
....kkkkk....
..kkrrkwwkk..
.krrrrkrwwwk.
krrrrrkrrwwwk
kkkkrrrrrkkkk
kookkrrrkkook
kkoookrkoookk
.kkkkrrwkkkk.
..krrrrrwwk..
...krrrwwk...
...krrrwwk...
...krrrwwk...
..krrrrrwwk..
..krkrrwkwk..
..kWkkkkkWk..
..kWkwwwkWk..
...kkwwwkk...
....kwwwk....
.....kkk....."""
SIDE3 = """
....kkkkk.............
..kkrrrrrkkk..........
.krrrrrrrrrrkk........
krrrkkkkrrrrrrkk......
krrrrkookkrrrrrrkk....
kwrrrrkkkrrrrrrrrrkk..
.kwwrrrrrrrrrrrrrrrrk.
..kwwwkkkkrrrrrrrkrrrk
...kwwwwkWkkkrrrrrrrrk
....kkwwwkwwkWkkkrrrwk
.......kkwwwwwwkkWkkWk
.........kkkwwwwwwkkWk
............kkkkkkk.k."""
FRONT2 = """
...kkkkkk...
..krrrrwwk..
.krrrrrrwwk.
kkkrrrrrwkkk
kookkrrkkook
kkoookkoookk
.kkkrrrwkkk.
..krrrrwwk..
...krrrwk...
...krrrwk...
..krrrrwwk..
..kWkkkkWk..
..kWkwwkWk..
....kwwk....
....kkkk...."""
SIDE2 = """
....kkkkk.........
..kkrrrrrkkk......
.krrrrrrrrrrkkk...
krrrkkkkrrrrrrrkk.
krrrrkookrrrrrrrrk
kwrrrrkkkrrrrrkrrk
.kwwrrrrrrrrrrrrwk
..kwwwkkkkWkkWkkWk
...kwwwwwwkwwwwkWk
....kkkwwwwwwwwwk.
.......kkkkkkkkk.."""
UP = (0, 0, 1, 1, 1, 1, 0, 0)                       # his breath: all above the bolt a px higher
def claw(px, x, y, way=1): lay(px, {(x, y): 's', (x + 1, y): 's', (x, y - 1): 's', (x + 1, y - 1): 's', (x + way * 1 + (way < 0), y + 0): 's'})
def bone(px, P, glow=0):                             # a finger bone of a leaf: lit red, dark line on its shade side and to the air; glow: the side the fire lights, 1 right, -1 left
    own = tube(P, 9)
    for x, y in own:
        for a, b in NEAR:
            if (x + a, y + b) not in own and (a > 0 or px.get((x + a, y + b)) != 'w'): px[x + a, y + b] = 'k'
    px.update(own)
    if glow: px.update({q: 'o' for q in own if (q[0] + glow, q[1]) not in own and q[1] > -19})
def horn(px, P, edge=.3): lay(px, tube(P, edge, tones='su'))
def tail(px, pts, plates=(), hook=1.):               # the bolt: a lit bar, its lower side in shade, joints of plates (px from the tip), a bone hook that grips upward
    x, y, r = pts[-1]; h = hook; line = curve(pts, 12); body = tube(pts, .3, (-.1, -1)); far = 0; todo = list(plates); full = sum(math.dist(p[:2], q[:2]) for p, q in zip(line, line[1:])) - 5
    bone = tube([(x - 1, y, r + .4), (x + 3 * h, y + .5, 1.4 * h), (x + 5.5 * h, y - 2.5 * h, 1.1 * h), (x + 4 * h, y - 7 * h, .2)], .3, tones='su')
    for (a, b, r), (c, d, _) in zip(line[-2::-1], line[:0:-1]):
        u, v = c - a, d - b; m = math.hypot(u, v); far += m
        if todo and m and todo[0] <= far < full:
            todo.pop(0); u /= m; v /= m
            for j in range(-10, 11): q = round(a - v * r * j / 9 + u * (1 - abs(j) / 10) * 1.2), round(b + u * r * j / 9 + v * (1 - abs(j) / 10) * 1.2); body.update({q: 'k'} if q in body else {})
    lay(px, bone); lay(px, body)
FLAMES = """
....o....
....oo...
.....o...
....ooo..
...oooo..
o..oooo..
oo.ooooo.
ooooooooo
.oooooooo
.ooooWooo
ooooWWoo.
oooWWWooo
ooWWWWooo
ooWWWWWoo
ooWWWWWoo
.oWWWWWo.
.oWWWWWo.""", """
...o.....
...o.....
..oo.....
..ooo....
...ooo..o
...oooooo
..ooooooo
.oooooooo
.ooooooo.
oooWoooo.
oooWWoooo
ooWWWoooo
ooWWWWooo
ooWWWWWoo
ooWWWWWoo
.oWWWWWo.
.oWWWWWo.""", """
.....o...
....oo...
....oo...
...ooo...
.o.oooo..
.oooooo..
.ooooooo.
ooooooooo
ooooooooo
.oooWooo.
.ooWWoooo
ooWWWWooo
ooWWWWooo
ooWWWWWoo
ooWWWWWoo
.oWWWWWo.
.oWWWWWo."""
def flame(px, x, g, ph):                             # the fire behind the leaves: a thin tongue first, then his drawn body, three shapes by turns
    if g < 3: lay(px, tube([(x, -2, g * .9), (x, -8, g * .8), (x + 1, -9 - 3 * g, .3)], 9, tones='oo')); return
    lay(px, {(x + i - 4, j - 18): c for j, r in enumerate(FLAMES[ph % 3].split()) for i, c in enumerate(r) if c != '.'})
def hooks(px, f, x, ys):                             # the claws on the inner edge of a leaf, f its side
    for y in ys: lay(px, {(x - f * i, y + j): c for i, j, c in ((0, 0, 's'), (1, 0, 's'), (2, 0, 's'), (3, 1, 's'), (0, 1, 's'), (1, 1, 'u'), (2, 1, 's'))})
def front3(px, st, b):
    s, g, ph = st; top = -36 - b; h = round(g * .5)
    for f in (-1, 1): X = lambda P: P if f > 0 else flip(P); horn(px, X([(4, -31 - b, 1.9), (8.4, -34 - b, 1.6), (8, -39 - b, 1.3), (2.6, -42.4 - b, .3)]))
    lay(px, poly([(-13, top + 3), (-8, top + 5), (8, top + 5), (13, top + 3), (11, -1), (-11, -1)], 'k'), None)
    if g: flame(px, 0, g, ph)
    for f in (-1, 1):
        X = lambda P: [(p[0] * f, *p[1:]) for p in P]
        lay(px, poly(X([(3 + g, -2), (3 + g, -16), (7 + g * .7, -23), (10 + g * .3, top + 7), (14, top), (17, top), (19.6, -20), (19, -2)]), 'w'))
        bone(px, X([(15.8, top + 1, 1.4), (13.4 + h * .3, -25 - b, 1.2), (11.4 + h, -14, 1.2), (10.8 + h, -2, 1.1)]), -f * (g > 2))
        bone(px, X([(15.4, top, 2), (10.6 + g * .3, top + 7, 1.8), (8 + g * .7, -22, 1.6), (4.6 + g, -16, 1.5), (4.2 + g, -2, 1.2)]), -f * (g > 1))
        bone(px, X([(16, top, 2.2), (18, -25, 1.8), (18.6, -12, 1.6), (17.6, -2, 1.3)]))
        horn(px, X([(16, top + .5, 2.1), (17.6, top - 3, 1.4), (17, top - 6.6, .3)]))
        for x in (4 + g, 11 + h, 18): claw(px, f * x - (f > 0), 0, -f)
        hooks(px, f, f * (2 + g), (-17, -2) if f < 0 else (-13,))
    grid(px, FRONT3, -6, -35 - b)
    tail(px, [(-18.6, -6, 3.4), (-17.6, -6, 3.3), (-.3 - s * .5, -6, 2.5), (17 - s, -6, 1.6)], (8, 16, 24))
def plates(px, P, size=1.):                          # a back of plates that lie over each other, each points down and back
    for x, y in P: lay(px, poly([(x + 4 * size, y - 5 * size), (x - size, y - 4 * size), (x - 6 * size, y + 2 * size), (x - 6 * size, y + 4 * size), (x - size, y + 3 * size), (x + 5 * size, y + 4 * size)], 'r'))
def side3(px, st, b):
    s, g, ph = st; e = -g; top = -35 - b
    lay(px, tube([(8, -31 - b, 4), (2, -31 - b, 4.4), (-3, -25 - b, 5.4), (-6, -16, 5.4), (-9, -9, 4.4)], .2))
    plates(px, [(-10.6, -14), (-9, -22 - b), (-6.4, -29 - b)])
    if g: flame(px, 17, g, ph)
    lay(px, tube([(-5, -13, 5), (0, -8, 3.2), (-5, -4.6, 1.9), (-3, -1, 1.5)], .3)); claw(px, -4, 0); claw(px, -1, 0)
    lay(px, poly([(-3, top), (7, top + 7), (15 + e, -20), (16 + e, -2), (4, -2), (0, -14), (-4, -24)], 'w'))
    bone(px, [(-3, top, 1.5), (-1, -24, 1.4), (2.6, -13, 1.3), (4, -2, 1.1)])
    bone(px, [(-3, top, 1.6), (5, -26, 1.5), (9 + e * .5, -15, 1.4), (10 + e * .5, -2, 1.2)])
    bone(px, [(-3, top, 2.2), (7 + e * .3, top + 7, 2), (14.6 + e, -20, 1.7), (16 + e, -2, 1.4)], g > 1)
    lay(px, tube([(-7, -25 - b, 2.6), (-4, top, 2.4)], .3)); horn(px, [(-4, top, 2.1), (-6.4, top - 3, 1.5), (-5.6, top - 7, .3)])
    for x in (4, 10 + round(e * .5), 16 + e): claw(px, x, 0)
    horn(px, [(16.6 + e, -18, 1.4), (19.6 + e, -18, 1.1), (21.6 + e, -15.4, .3)])
    horn(px, [(9, -32 - b, 1.9), (5, -35 - b, 1.7), (5, -39 - b, 1.3), (10, -42.4 - b, .3)])
    grid(px, SIDE3, 5, -35 - b)
    tail(px, [(-11, -12, 4), (-15 - s * .15, -7.6, 3.4), (-10 - s * .2, -5.6, 2.9), (0 - s * .5, -6, 2.4), (16 - s, -7, 1.6)], (8, 15, 22, 29, 36))
def front2(px, st, b):
    s, u, _ = st; top = -24 - b
    lay(px, tube([(0, -23 - b, 5.6), (0, -16, 6), (0, -9, 4)], .1, tones='rw')); lay(px, tube([(0, -18 - b, 6), (0, -8, 4)], 9, tones='kk'), None)
    for f in (-1, 1):
        X = lambda P: P if f > 0 else flip(P)
        lay(px, tube(X([(5, -9, 3), (7, -5, 2), (5.6, -1, 1.5)]), .2, tones='ww')); claw(px, f * 6 - (f > 0), 0, -f)
        lay(px, tube(X([(4, -24 - b, 2.8), (11, -21 - b, 2.2), (17, top, 1.8)]), .2)); X = lambda P: [(p[0] * f, *p[1:]) for p in P]
        lay(px, poly(X([(12, -2), (10, -13), (12, -20 - b), (17, top), (19, top), (23, -12), (23, -2), (20, -5), (17, -2)]), 'w'))
        bone(px, X([(17, top, 1.3), (16, -13, 1.2), (17, -2, 1)])); bone(px, X([(17, top, 1.9), (12, -18 - b, 1.8), (10.6, -11, 1.5), (11.4, -2, 1.2)])); bone(px, X([(17, top, 2), (21.6, -17, 1.7), (23, -9, 1.4), (22.6, -2, 1.1)]))
        horn(px, X([(17, top, 1.8), (19, top - 3, 1.2), (18.6, top - 5.6, .3)]))
        for x in (12, 17, 22): claw(px, f * x - (f > 0), 0, -f)
    for f in (-1, 1): horn(px, [(f * u, v, r) for u, v, r in ((4, -24 - b, 1.7), (8, -26.6 - b, 1.5), (8.4, -32 - b, .3))])
    grid(px, FRONT2, -6, -27 - b)
    tail(px, [(-25, -5, 2.6), (-20, -5, 2.5), (-14 + s, -5 - u * .5, 1.6)], (4,), .8)
def side2(px, st, b):
    s, u, _ = st; top = -26 - b
    lay(px, tube([(12, -23 - b, 3.8), (5, -21 - b, 5), (-4, -16, 6), (-11, -12, 4.6)], .2))
    plates(px, [(-15, -14), (-7, -20 - b)], 1)
    lay(px, tube([(-12, -10, 5), (-6, -7, 3), (-12, -4, 1.9), (-10, -1, 1.5)], .3)); claw(px, -10, 0); claw(px, -7, 0)
    lay(px, poly([(1, top), (11, -19), (16, -2), (5, -2), (0, -12)], 'w'))
    bone(px, [(1, top, 1.4), (2, -14, 1.3), (5, -2, 1.1)]); bone(px, [(1, top, 1.5), (8, -14, 1.4), (11, -2, 1.1)]); bone(px, [(1, top, 2), (10, -20, 1.8), (15, -12, 1.6), (17, -2, 1.3)])
    lay(px, tube([(-3, -19 - b, 2.4), (0, top, 2.2)], .3)); horn(px, [(0, top, 1.8), (-2.4, top - 3, 1.3), (-2, top - 5.6, .3)])
    for x in (5, 11, 17): claw(px, x, 0)
    horn(px, [(17, -10, 1), (19, -9.6, .9), (20.4, -8, .3)])
    horn(px, [(14, -27 - b, 1.7), (10, -29 - b, 1.4), (8.6, -33.4 - b, .3)])
    grid(px, SIDE2, 10, -30 - b)
    tail(px, [(-15, -11, 3.4), (-22, -7, 2.4), (-23, -3.6, 2), (-16, -3, 2), (-6 + s, -5 - u * .5, 1.4)], (5, 11, 17), .9)
def clean(px):                                      # no lone ink, no scraps of hide under 6 px, no pinholes, K a nostril that stays, and ink all round
    for (x, y), c in list(px.items()):
        if c == 'k' and all(px.get((x + a, y + b), 'k') not in 'kK' for a, b in ROUND): px[x, y] = px[x - 1, y]
        elif c == 'K': px[x, y] = 'k'
    seen = set()
    for q, c in list(px.items()):
        if c not in 'rwu' or q in seen: continue
        own = [q]; seen.add(q); edge = []
        for x, y in own:
            for a, b in NEAR:
                e = x + a, y + b
                if px.get(e) == c: seen.add(e) or own.append(e) if e not in seen else None
                elif e in px: edge.append(px[e])
        if c != 'u' and len(own) < 6 and edge: d = max('kwro', key=edge.count); px.update({e: d for e in own})
    px.update({(x + a, y + b): 'k' for x, y in list(px) for a, b in NEAR if (x + a, y + b) not in px and sum((x + a + c, y + b + d) in px for c, d in NEAR) > 3})
    for (x, y), c in list(px.items()):
        if c != 'k': [px.setdefault((x + a, y + b), 'k') for a, b in NEAR]
DRAW = {(2, 'front'): front2, (2, 'side'): side2, (3, 'front'): front3, (3, 'side'): side3}
def paint(px, F, S, dep, lv, i, P, view):
    if (lv, view) in DRAW: px.clear(); DRAW[lv, view](px, tuple(P.st) or (0, 0, 0), UP[i % 8] - (lv == 3)); clean(px)
def track(t, *keys):                                 # (frame, value) .. held between, eased by the frames given
    v = keys[0][1]
    for f, x in keys:
        if t >= f: v = x
    return v
def live(me):
    t = me.c.t % 144
    if me.level == 3: s = track(t, (0, 0), (48, -1), (54, 1), (57, 4), (59, 9), (61, 15), (64, 20), (68, 26), (107, 21), (109, 10), (110, 3), (111, -1), (114, 0)); g = track(t, (0, 0), (70, 1), (74, 2), (77, 3), (80, 4), (84, 5), (99, 4), (101, 2), (103, 0)); me.st = s, g, t // 4 % 6 if g else 0
    else: me.st = (*track(t, (0, (0, 0)), (60, (-1, 1)), (64, (-1, 2)), (68, (0, 3)), (92, (1, 1)), (95, (1, 0)), (102, (0, 0))), 0)
