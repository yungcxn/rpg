# set_DK_v.py: the regent of the night: he glides in a round of night; the grass in it keeps its blades but loses its colour, and it lifts only after he is gone
from parts2_m import *
NAME = 'the regent of the night'
LINE = 'Where he walks it is night, even at noon: the ground around him goes dark, and it gets light again behind him.'
LEVELS = ('a small round of night under his feet', 'the night is two tiles wide and stays behind for a moment, white hem on robe and shoulder mantle', 'a long train of dusk follows him with small cold lights in it, a second mantle, a tall crown')
CROWN = {1: '''
......kk......
.k...kWyk...k.
kWk..kWbk..kyk
kWbkkWbbnkkybk
kWbbkWbbnkybnk
.kWbbWbbnybnk.
.kWbbWbbnybnk.
.kkkkkkkkkkkk.
.kWyWyWybybbk.
..kkkkkkkkkk..''', 2: '''
......kk......
.....kWyk.....
.k...kWbk...k.
kWk.kWbbnk.kyk
kWbkkWbbnkkybk
kWbbkWbbnkybnk
kyWbbWbbnybnnk
.kWbbWbbnybnk.
.kkkkkkkkkkkk.
.kWWyWWybyybk.
..kyyyyybbbk..
...kkkkkkkk...''', 3: '''
......kk......
.....kWyk.....
.....kWbk.....
.k..kWbbnk..k.
kWk.kWbbnk.kyk
kWbkWbWWbnkybk
kWbbWbWybnybnk
kyWbWbyybnbnnk
kyWbbWbbnybnnk
.kWbbWbbnybnk.
.kkkkkkkkkkkk.
.kWWyWWybyybk.
..kyyyyybbbk..
...kkkkkkkk...'''}
def crown(fr, level, t):
    c = grid(-7, fr.head[2] + 5, CROWN[level], 14)
    if level > 1: c.update(glint(c, t, 'yb', .6, 1, 1, -1))
    return c
HAIR, FACE = {'u': 'b', 'w': 'n'}, {'o': 'e', 'u': 'y', 'w': 'n'}
TW, TH = 64, 48
_r = random.Random(7); BLADES = {}
for _i in range(150):
    _x, _y = _r.randrange(TW), _r.randrange(TH); BLADES[_x, _y] = 'b'; BLADES[_x, (_y - 1) % TH] = 'b'; BLADES[(_x + 1) % TW, _y] = 'k'
_g = GRASS.load()
for _x in range(TW):
    for _y in range(TH):
        if _g[_x, _y] == RGB['l']: BLADES[_x, _y] = 'y'
def night(d, walk, level, t):
    vx, vy = SPEED[d] if walk else (0, 0); ox, oy = round(vx * t), round(vy * t); br = 1 + .05 * wave(t, 1)
    R = {1: (11, 4.5), 2: (19, 8), 3: (19, 8.5)}[level]; ux, uy = {'down': (0, -1), 'up': (0, 1), 'right': (-1, 0), 'left': (1, 0)}[d]
    n = {1: 5, 2: 14, 3: 26}[level] * (1 if walk else {1: 0, 2: 0, 3: .6}[level]); n = n * (.3 if uy > 0 else .4 if uy else 1); o = {}
    D = [(ux * n * k / 6, uy * n * k / 6 + .5, R[0] * br * (1 - (.4 if uy else .72) * k / 6), R[1] * br * (1 - .6 * k / 6)) for k in range(7 if n else 1)]
    for x in range(-33, 33):
        for y in range(-34, 16):
            f = min(((x - a) / p) ** 2 + ((y - b) / q) ** 2 for a, b, p, q in D); X, Y = x + CX + ox, y + FEET + oy
            f += .12 * math.sin(X * .9 + Y * 1.7) * math.sin(X * .35 - Y)
            if f < .62 or f < .85 and (X + Y) % 2 == 0 or f < 1.1 and X % 2 == 0 and Y % 2 == 0: o[x, y] = BLADES.get((X % TW, Y % TH), 'n')
    return o
LIGHT = ('b', 'y.|.b', '.W|yW|.b', '.W.|yWy|.y.|.b.', '.W|yW|.b', 'y|b')
def lights(d, walk, t):                                          # cold lights: they rise out of the dusk he left and stay behind
    ux, uy = {'down': (0, -1), 'up': (0, 1), 'right': (-1, 0), 'left': (1, 0)}[d]; o = {}
    for i, (along, across, b) in enumerate(((13, -9, 0), (17, 8, 5), (12, 11, 10), (20, -3, 14), (15, -13, 19))):
        a = (t - b) % N
        if a < 12:
            k = a / 12; go = along * (.75 if uy < 0 else .45 if uy else 1) + (8 * k if walk else 0) * (1 if ux else .5); x = ux * go + (across if uy else 0); y = uy * go + (across * .45 if ux else 0) - 5 * k
            o.update(spark(x + math.sin(k * 5 + i), y, k, LIGHT))
    return inside(o)
def dress(fr, level, t):
    if fr.dir == 'left': q = _dress(at('idle', 'right', t), level, t, fr.act == 'walk'); q = Look(*(mirror(p) for p in (q.body, q.behind, q.front, q.glow, {})))
    else: q = _dress(at('idle', fr.dir, t), level, t, fr.act == 'walk')
    walk = fr.act == 'walk'; q.ground = night(fr.dir, walk, level, t)
    if level == 3: q.ground.update(lights(fr.dir, walk, t))
    return finish(q)
def trim(px, tones='Wyb'):                                       # the lowest px of every column: a white hem, darker to the right
    low = {}; xs = [x for x, _ in px]; a, b = min(xs), max(xs)
    for x, y in px: low[x] = max(low.get(x, -99), y)
    return {**px, **{(x, y): tones[min(len(tones) - 1, int((x - a) / (b - a + 1) * len(tones)))] for x, y in low.items()}}
def _dress(fr, level, t, walk):
    d = fr.dir; side = d == 'right'; back = 2 if walk else 0; v_ = 1.5 * wave(t, 2) if walk else .8 * wave(t, 1)
    if side:
        K = {1: [(-9, -4, 2), (-5, -4, 2), (0, -5, 2)], 2: [(-9, -4, 2), (-5, -4, 2), (-1, -7, 2), (1, -9, 2)], 3: [(-9, -4, 2), (-5, -4, 2), (-2, -7, 2), (1, -11, 2)]}[level]; sw = lambda v: -back * v + v_ * v ** 2
        M = {1: [(-10, -4, 1), (-8, -5, 3), (-4, -6, 3)], 2: [(-10, -4, 1), (-8, -6, 3), (-3, -7, 4)], 3: [(-10, -4, 1), (-8, -6, 3), (-3, -9, 4)]}[level]
    else:
        up = d == 'up'; end = {1: 0, 2: 1, 3: 2 if up else 1}[level]; w = {1: -1, 2: 1, 3: 1}[level]
        K = [(-9, -5, 4), (-4, -5, 4), (end, -6 - w, 5 + w)]; sw = lambda v: v_ * v ** 2
        M = {1: [(-10, -5, 4), (-9, -7, 6), (-5, -7, 6)], 2: [(-10, -6, 5), (-9, -7, 6), (-5, -9, 8)], 3: [(-10, -6, 5), (-9, -8, 7), (-4, -10, 9)]}[level]
        if up and level == 3: M[1:] = [(-9, -8, 7), (-5, -9, 8)]
        if up: M = [(M[0][0] - 1, M[0][1] + 1, M[0][2] - 1), *M[1:]]
    F = [(0, 0, 'y'), (.09, .07, 'b'), (.36, .34, 'n'), (.44, .44, 'b'), (.52, .5, 'k'), (.58, .56, 'b'), (.76, .74, 'n'), (.9, .9, 'k')] if not side else [(0, 0, 'y'), (.1, .1, 'b'), (.45, .5, 'n'), (.55, .62, 'k'), (.64, .7, 'b'), (.85, .85, 'n')]
    robe = cloth(span(K, 0, sw), F, 1 if d == 'up' and level > 1 else 0, (), lambda u: 1 if walk and math.sin(u * 8 - 2 * math.pi * t / N * 4) > .55 else 0)
    if level > 1: robe = trim(robe, 'byb' if side else 'Wyb')
    G = [(0, 0, 'y'), (.07, .06, 'b'), (.3, .2, 'n'), (.52, .55, 'k'), (.58, .62, 'n'), (.8, .84, 'k')]
    m = cloth(span(M, 0, lambda v: (round(.7 * wave(t, 2, -.15)) - (1 if side else 0)) * (v > .4) if walk else 0), G, 2.6 if d == 'up' else 0, (), lambda u: (3 * (1 - u) if level < 3 else 4 * abs(u - .3)) if side else 4.2 * max(0, 1 - abs(2 * u - 1) * 1.15) - .6 if d == 'down' else 0); m = trim(m, 'ybn' if level == 1 else 'Wybyb')
    if level == 3:                                               # the second mantle on the first
        m2 = cloth(span([(y, l + (1 if i else 0), r - (1 if i else 0)) for i, (y, l, r) in enumerate(M[:2])] + [(-6, M[2][1] + 2, M[2][2] - 2)], 0), [(0, 0, 'W'), (.08, .08, 'y'), (.3, .26, 'b'), (.7, .72, 'n')], 2 if d == 'up' else 0, (), lambda u: 2.6 * max(0, 1 - abs(2 * u - 1) * 1.3) if d == 'down' else 0); m = put(m, ink4(trim(m2, 'Wyyb')))
    arm = {}
    if d == 'up' : arm = move(grid(-4, 0, '.kkkkkk. kyekkyyk kkyeeykk .kkkkkk.'), 0, -2)
    elif side: arm = {}
    o = put(ink4(robe), arm, ink4(m)) if d != 'up' else put(ink4(robe), ink4(m), {q: c for q, c in arm.items() if q[1] > M[2][0] + 1 or c != 'k' and q[1] > M[2][0]})
    clasp = {}
    if d == 'down': clasp = rows(-2, -10, '.WW. WbnW .WW.' if level > 2 else '.Wy. .bn.' if level > 1 else '.Wy.')
    elif side: clasp = rows(1, -10, 'W y' if level > 1 else 'W')
    return Look(put(o, clasp, dim(fr, HAIR, FACE), crown(fr, level, t)))
