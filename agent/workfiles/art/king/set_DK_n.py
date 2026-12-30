# set_DK_n.py: the boy below: an ink blue king who walks on black water; in it stands the player as he was, red cape, no crown
from parts2_h import *
NAME = 'the boy below'; LINE = 'He walks on dark water, and in it you still see yourself: the red cape, no crown.'
LEVELS = ('a small dark pool under his feet, in it the boy up to his chest', 'the pool is wider: the whole boy stands in it upside down', 'the boy below moves a beat late, moon light lies on the water, silver on collar and hem')
FLOATS = False
C1 = """.k....kk....k.
kWk..kWsk..kok
kWsk.kWsk.ksok
kWsskWssokssok
kWsssssssssouk
.kWkskskokouk.
.kssssssooouk.
..kkkkkkkkkk.."""
C2 = """.......kk.......
.k....kWsk....k.
kWk..kWssok..kok
ksk...kssk...kok
kWsk.kWssok.ksok
kWsskkWsokksssok
.kWsskWssokssok.
.kWsssssssssouk.
.kWkbsksskobkuk.
..ksssssooooouk.
...kkkkkkkkkkk.."""
C3 = """.......kk.......
......kWsk......
.kk..kWWssk..kk.
kWsk..kWsk..kWok
kWsk.kWkksk.kWok
.kWskkWkkskkWok.
.kWssWWsssssssk.
.kWWskWWsskssok.
.kWWWssssssssok.
.kWybsWybssybok.
.kWWssssssssouk.
..kkssssssoookk.
....kkkkkkkk...."""
INK = dict(o='b', u='n', w='n', W='W', r='n', s='b')
FLAT = folds((0, 0, 'b'), (.1, .08, 'n'))
LOW = list(range(0, -13, -1)); ALL = SIDE = [r for r in range(0, -21, -1) if r not in (-3, -5)]   # which of the boy's rows the water shows, from his feet down
def below(act, d, t, level):                                     # the player's own sprite upside down in his own colours, a ripple runs through its rows
    f = at(act, d, t - 2 if level == 3 else t); o = {}
    for k, r in enumerate(LOW if level == 1 else SIDE if d == 'right' else ALL):
        q = 2 * math.pi * (k / 6.5 - 2 * t / N); sh = round(.62 * math.sin(q)); gap = k > 2 and (k * 2 + t) % 24 == 0
        for x in range(-9, 10):
            c = f.px.get((x, r + f.bob * (r < -9)))
            if c and not gap: o[x + sh, 1 + k] = c
    return o
def pool(level, t, v):                                           # the still black water, its edge breathes; walking it draws out behind him
    rx, y0, y1 = ((11, -4, 13), (14, -5, 19), (17, -6, 19))[level - 1]; c, ry = (y0 + y1) / 2, (y1 - y0) / 2; o = {}
    for x in range(-31, 32):
        for y in range(-14, 20):
            for b, z in ((0, 1.), (1.1, .8), (2., .55)) if v != (0, 0) else ((0, 1.),):
                X, Y = x + v[0] * b, y - c + v[1] * b
                a = math.atan2(Y / ry, X / rx)
                if math.hypot(X / rx, Y / ry) < z * (1 + .05 * math.sin(3 * a + 1) + .04 * math.sin(5 * a + 2 * math.pi * t / N)): o[x, y] = 'k'
    return {**{p: ('b' if p[1] > c or p[0] > 6 else 'k') if any(q not in o for q in n4(p)) else 'n' for p in o}}
def ring(x, y, r, c):
    o = {}
    for i in range(80):
        a = 2 * math.pi * i / 80
        o[round(x + r * math.cos(a)), round(y + .36 * r * math.sin(a))] = c
    return o
def water(fr, level, t):
    d, walk = fr.dir, fr.act == 'walk'; v = SPEED[d] if walk else (0, 0); P = pool(level, t, v if d != 'up' else (0, 0)); inside_ = {p for p, c in P.items() if c == 'n'}; o = dict(P); add = {}
    for i in range(5 if level > 1 else 3):                       # flat dashes of ink blue that stay where they are while he walks
        x, y = random.Random(i).uniform(-14, 14), 1 + 3.2 * i
        if walk: x, y = (x - v[0] * t + 18) % 36 - 18 if v[0] else x, (y - v[1] * t + 4) % 22 - 4 if v[1] else y
        else: x += 1.3 * wave(t, 1, i * .3)
        add.update({(round(x) + j, round(y)): 'k' for j in range(4 + i % 3)})
    if level == 3:                                               # moon light, a road of dashes to his left
        for j, y in enumerate(range(-1, 17, 2)):
            n = (2, 4, 7, 3, 5, 2, 3, 6)[(j * 3 + t // 4) % 8]; x = round(-10.5 + (j % 2) * 1.6 + 1.4 * math.sin(y * 1.3 + 2 * math.pi * t / N))
            add.update({(x - n // 2 + q, y): 'W' if n > 4 and 1 < q < n - 2 else 'y' if n > 2 else 'b' for q in range(n)})
    for back in range(0, 9):                                     # a flat ring from every foot that comes down
        b = t - back
        if b % 3 if walk else b % 12: continue
        a = back; r = 4 + (1.6 if walk else 1.1) * a; side = (b // 3 % 2) * 2 - 1
        if walk and a > 5: continue
        add.update(ring((3 * side if d in ('down', 'up') else 0) - v[0] * a, 1 - v[1] * a, r, 'y' if a < (2 if walk else 4) else 'b'))
    add.update(below(fr.act, d, t, level)); o.update({p: c for p, c in add.items() if p in inside_})
    return o
def king(fr, level, t, head):
    d, b, walk = fr.dir, fr.bob, fr.act == 'walk'; side = d == 'right'; sw = swing(fr, t, 1.2, .6, .5); o, back = {}, {}
    hd = {p: INK.get(c, c) for p, c in head.items()}; o.update(legs(fr, 'b', 'n')); edge = 'y' if level == 3 else 'b'
    F = folds((0, 0, edge), (.09, .08, 'n'), (.5, .46, 'k'), (.56, .52, 'n')); hem = lambda s: [(1, 1, s)]
    if d == 'down':
        o.update(trunk(fr, folds((0, 0, 'n' if level < 3 else 'k')), -3)); o.update(arms(fr, edge, 'n', 'b'))
        if level == 1: o.update(edged(cloth(span([(-11 + b, -6, 5), (-8, -7, 6), (-6, -7, 6)], 0, None), folds((0, 0, 'b'), (.1, .1, 'n')), -2)))
        if level > 1:
            K = [(-11 + b, -6, 5), (-6, -8, 7), (-2, -9, 8)] if level == 2 else [(-11 + b, -6, 5), (-6, -8, 7), (-2, -10, 9)]
            C = cloth(span(K, 0, sw), F)
            back = edged({p: c for p, c in C.items() if abs(p[0] + .5) > 5 or p[1] < -4 or level == 2 and p[1] < 0 and abs(p[0] + .5) > 4.5})
            if level == 2: o.update(rows(-7, -11 + b, 'bnnnnnnnnnnnnk .bnnnnnnnnnnk. ..knnnnnnnnk..'))
            else: o.update(edged(rows(-7, -11 + b, 'ynnnkkkkknnnnb .ynnnkkknnnnb. ..ynnk..knnb..'))); o.update({(-6, -10 + b): 's', (-5, -9 + b): 's', (4, -9 + b): 'o', (5, -10 + b): 'o'}); o.update(rows(-3, -7, '.n..n. .n..n. .n..n. bnnnnb'))
    elif d == 'up':
        K = {1: [(-12 + b, -4, 3), (-9 + b, -6, 5), (-3, -7, 6)], 2: [(-12 + b, -4, 3), (-9 + b, -6, 5), (-4, -7, 6), (-2, -8, 7)], 3: [(-12 + b, -4, 3), (-9 + b, -6, 5), (-4, -7, 6), (-2, -9, 8)]}[level]
        o.update(edged(cloth(span(K, 0, sw), folds((0, 0, edge), (.1, .08, 'n'), (.36, .3, 'k'), (.42, .36, 'n'), (.7, .72, 'k'), (.75, .77, 'n')), 1.5 if level == 3 else 0)))
    else:
        o.update(trunk(fr, folds((0, 0, 'n'), (.75, .75, 'b')), -3)); drag = (lambda v: -(1.4 + level) * v * v) if walk else (lambda v: -.5 * v)
        K = {1: [(-11 + b, -5, 1), (-7, -5, 0), (-4, -6, -1)], 2: [(-11 + b, -5, 1), (-6, -6, 0), (-2, -8, -1)], 3: [(-11 + b, -5, 1), (-6, -7, 0), (-2, -9, 0)]}[level]
        o.update(edged(cloth(span(K, 0, sw, drag), F, 0)))
        if level > 1: o.update(edged(rows(-5, -11 + b, 'bnnnnn .bnnnn'.replace('b', edge))))
    if d == 'up': o.update({p: c for p, c in hd.items() if p[1] < -12 + b})
    else: o.update({p: c for p, c in hd.items() if p[1] < -11 + b or side and p[1] == -11 + b and p[0] > 0})
    if d != 'up' and t not in (13, 14): o.update({(x, y + b): 'W' for x, y in (((-4, -13), (-3, -13), (2, -13), (3, -13)) if d == 'down' else ((3, -13), (4, -13)))})
    g, x, y = ((C1, -7, -22), (C2, -8, -25), (C3, -8, -27))[level - 1]; c = rows(x, y + b, g)
    return o, back, {**c, **glint(c, t, 'so', .1, 1 + (level > 1))}
def black(px): return {(x, y): c if y < -11 else 'k' if c == 'n' else 'n' if c == 'k' and all(q in px and px[q] != 'k' for q in ((x + 1, y), (x - 1, y))) and all(q in px for q in n4((x, y))) else c for (x, y), c in px.items()}   # his cloth is black against the ink blue water, its folds the water's blue
def dress(fr, level, t, head):
    body, back, crown = king(fr, level, t, head); body, back = black(body), black(back); return Look(body, back, crown, {}, {p: c for p, c in water(fr, level, t).items() if -36 < p[0] < 36 and p[1] < 20})
dress = turned(dress)
