# set_DK_g5.py: DK_g4 whose lit edge is cold fire: it licks off him, runs down the cape and tears off, and at 3 it goes out, runs round him and stands up
from parts6_DK_g5 import *
NAME = 'the eclipse, burning'
LINE = 'A man black as a hole, and the light behind him is cold fire that licks off his edge.'
LEVELS = ('Small cold flames grow on his shoulder and his crown and break off.', 'The fire runs down his cape and tears off in long streamers.', 'His whole lit side burns and the crown holds a row of flames. The fire goes out, runs round him from the hem up and stands up high.')
FLOATS = True
CROWN = {1: '''
......kk......
.....bkkk.....
n....bkkk....k
bk...bkkkk..kk
bkk.kbkkkk.kkk
ykkkkbkkkkkkkk
yknkkkkkkkkknk
bkkkkkbnkkkknk
yknkkkknkkkkkk
.yyybbbnnnnnp.
..kkkkkkkkkk..''', 2: '''
.......kk.......
.......yk.......
......ybkk......
b.....ybkk.....k
yk....ybkkk...kk
ykk..kybkkk..kkk
ykk..kybkkk.kkkk
.ykk.kkkkkk.kkk.
.ykkkkkkkkkkknk.
.yknkkyWkkkkknk.
.yknkkbykkkkkkn.
.ykkkkkkkkkkkkp.
.Wyyyybbbbbnnnp.
..kkkkkkkkkkkk..''', 3: '''
........k.......
.......kk.......
.......kkk......
k......kkk.....k
kk.....kkk....kk
ykk...kkkkk..kkk
.kk...kkkkk..kk.
.ykk..kkkkk..kk.
.ykkk.kkkkk.kkk.
.ykkkkkkkkkkkkn.
.yknkkkyWkkkknn.
.ybkkkkbykkkkkp.
..ykkkkkkkkkkn..
.ybbkkkkkkkkknp.
.WWWyyyyybbbbnp.
..kkkkkkkkkkkk..'''}
TOP = {1: -26, 2: -28, 3: -30}
CAPE = {('down', 1): [(-10, -6, 5), (-8, -8, 7), (-4, -8, 7), (-1, -10, 9)], ('down', 2): [(-10, -6, 5), (-8, -8, 7), (-3, -10, 8), (0, -11, 9)], ('down', 3): [(-11, -6, 5), (-9, -8, 7), (-4, -10, 9), (0, -13, 11)],
    ('up', 1): [(-12, -5, 4), (-9, -8, 7), (-4, -8, 7), (-1, -10, 9)], ('up', 2): [(-12, -5, 4), (-9, -8, 7), (-3, -10, 8), (0, -11, 9)], ('up', 3): [(-12, -5, 4), (-10, -8, 7), (-4, -10, 9), (0, -13, 11)],
    ('right', 1): [(-11, -5, 2), (-7, -8, 2), (-2, -12, 2)], ('right', 2): [(-11, -5, 2), (-7, -8, 1), (0, -12, 0)], ('right', 3): [(-11, -5, 3), (-7, -8, 2), (0, -15, 1)]}
def hem(level, d, t, walk):
    w = lambda u, n: math.sin(TAU * (u * n - (4 if walk else 1) * t / N))
    if level == 1: return lambda u: 1 if .08 < u < .34 or .46 < u < .6 or .72 < u < .94 else 0
    if level == 2: return lambda u: 1.4 * abs(math.sin(TAU * u * 1.5 + .4)) - .6 + .4 * w(u, 1)
    return lambda u: 1.7 * abs(math.sin(TAU * u * 1.75 + .5)) - 1.1 + .5 * w(u, 1)
def power(level, t, walk):                            # how strong he burns, and how high up him (px over the grass) the fire has come
    if walk: return 1 + .12 * math.sin(TAU * t / N * 2), 60
    if level < 3: return 1, 60
    p = key(t, (0, 1.), (4, 1.), (6, .75), (8, 0.), (10, 0.), (12, 1.1), (16, 1.55), (18, 1.45), (22, 1.))
    return p, 60 if t < 8 or t > 16 else [0, 0, 1, 6, 14, 24, 33, 45, 60][t - 8]
def dress(fr, level, t, head):
    d, walk, b = fr.dir, fr.act == 'walk', fr.bob; side, up = d == 'right', d == 'up'; T = t % N; P, C = power(level, T, walk); ev = level == 3 and not walk
    nod = (1 if 7 <= T <= 12 else 0) if ev else (1 if not walk and T % 12 >= 7 else 0); spread = 0 if not ev else key(T, (0, 0), (6, 0), (9, -1.6), (12, -1), (15, 2.2), (18, 1.6), (22, 0))
    swing = lambda y: (1.2 if walk else .8) * math.sin((TAU * t / 6 if walk else TAU * t / N) - y * .12) * min(1, max(0, (y + 9) / 9))
    K = [(y + (b if y < -5 else 0), l - spread * max(0, y + 9) / 10, r + (0 if side else .7 * spread * max(0, y + 9) / 10)) for y, l, r in CAPE[d, level]]
    if walk and side: K = [(y - (1 if y > -2 else 0), l - (3 if y > -2 else 1 if y > -8 else 0), r) for y, l, r in K]
    S = shape(K, swing, hem(level, d, T, walk))
    heat = lambda y: P * ({1: .6, 2: .75, 3: 1.}[level] + .3 * math.sin(TAU * (y / 26 + (2 if walk else 1) * t / N))) * max(0., min(1., (C + y) / 3 + .5)) + (.5 if 0 < C + y < 5 and C < 50 else 0)
    F = {1: [(.28, .22, 1., 'n', .1), (.52, .5, .9, 'n', .35), (.74, .8, 1.1, 'n', .1)], 2: [(.24, .2, 1., 'n', .25), (.45, .42, 1., 'n', .5), (.72, .78, 1.4, 'n', .2)], 3: [(.25, .2, 1.3, 'n', .2), (.46, .42, 1.2, 'n', .45), (.62, .64, .8, 'n', .6), (.76, .82, 1.6, 'n', .15)]}[level]
    if level < 3 and not walk:                        # one light runs along his edge: at 1 up to the crown, at 2 down to the hem, where the fire then tears off
        calm = heat; run = lerp(4, -34, T / 12) if level == 1 else lerp(-34, 4, T / 10)
        heat = lambda y: calm(y) + (.7 * max(0, 1 - abs(y - run) / 5) if T < 13 else 0)
    cape = lit(fold(S, F), heat)
    him = {p for p in fr.px if p[1] > fr.head[3] and p[1] >= -10 + b}; legs = {p: {'r': 'n', 'u': 'n', 'o': 'b'}.get(c, 'k') for p, c in fr.px.items() if p in him and p[1] > (-4 if walk else -3)}
    hd = move(smokehead(fr), 0, nod); cr = move(rows(-8 if level > 1 else -7, TOP[level], CROWN[level]), 0, b + nod)
    dim = heat(-20)
    if P < .3: hd = {p: 'k' if c in 'npw' else 'n' if c == 'b' and (p[0] - 1, p[1]) not in hd else c for p, c in hd.items()}      # the fire is out: two eyes in a black shape
    if dim < .5: cr = {p: {'W': 'b', 'y': 'n', 'b': 'n'}.get(c, c) if dim < .25 else {'W': 'y', 'y': 'b'}.get(c, c) for p, c in cr.items()}
    if d == 'down':
        A = {(x, y) for x, y in him if y < -2}; tr = {p: 'k' for p in A}
        for y in range(-9 + b, -2):                   # his arms, black on black, told by one fold each
            for x, c in ((-5 - (y > -6), 'b' if y < -5 else 'n'), (4 + (y > -6), 'n')):
                if (x, y) in A: tr[x, y] = c
        body = {**rim(cape), **legs, **tr}
        body.update(rows(-6, -10 + b, ('nnkkkkkkkknk\n.kbnkkkknnk.\n...kbnn.....', 'bbkkkkkkkknn\n.kbbkkkknnk.\n...kbyn.....', 'yykkkkkkkknn\n.byykkkknnk.\n...byWyn....')[level - 1]))
        for y in range(-7 + b, -3): body[-1 + (y > -5), y] = 'n'
    elif up: body = {**legs, **{(x, y + b): 'k' for x in range(-4, 4) for y in (-13, -12, -11)}, **rim(cape)}
    else: body = {**legs, **rim({p: 'k' for p in him if p[0] > -3}), **rim(cape)}
    fire, off = burning(level, d, T, walk, b + nod, P, C, S)
    front = {**hd, **rim(cr)}; behind = over(rim(fire), plug(body, front)); ground = {}
    if level > 1: k = (P if C > 8 else .0) * (1. if level == 3 else .8); ground = lawn(t, fr.act, d, *{'down': (-11, 1), 'up': (-11, 1), 'right': (-14, 1)}[d], *((8, 3.6) if level == 2 else (13, 5)), min(1.4, k))
    off = {p: c for p, c in off.items() if p not in body and p not in front}      # what flies off comes from behind him
    return Look(*map(clip, (body, behind, front, off, ground)))
def left(S):
    o = {}
    for x, y in S: o[y] = min(x, o.get(y, 99))
    return o
BLOW = {('down', 0): (0, 1., -.08), ('up', 0): (0, 1., -.08), ('right', 0): (0, 1., -.08), ('right', 1): (.13, 1.38, .02), ('down', 1): (-.04, 1.45, .0), ('up', 1): (.17, 1.1, .1)}     # which way it leans, how much longer, how it bends: standing it climbs him, walking it streams behind him
def lick(x, y, ang, L, r, t, t0, life, fly, walkside=False, bend=-.04):    # one tongue's life: it grows, its neck thins, the tip lets go and flies on: (samples while it holds on, flakes)
    a = ((t - t0) % N) / life
    if a >= 1: return [], {}
    g = ease(a / .45) if a < .45 else 1 - .75 * ease((a - .45) / .4)
    R = tongue(x, y, ang, L * g, r * min(1, .5 + g), t, t0 * .13, wig=1., bend=bend, hot=1.25) if g > .28 else []
    if a <= .5: return R, {}
    k = (a - .5) / .5; ex, ey = x + math.cos(TAU * ang) * L * .8, y - math.sin(TAU * ang) * L * .8
    return R, flake(ex + fly[0] * k + math.sin(k * 5) * 1.2, ey + fly[1] * (1 - (1 - k) ** 1.5), k, walkside)
def burning(level, d, t, walk, b, P, C, S):           # the fire behind him, and what has torn off it
    E = left(S); R, off, M = [], {}, []; lean, long_, bend = BLOW[d, int(walk)]; ws = walk and d == 'right'; tip = lean * {'up': .3, 'right': .75, 'down': 1}[d]; w = 2 if walk else 1
    fly = {'right': (-13, -3), 'down': (-3, -13), 'up': (-5, 9)}[d] if walk else (-3, -12)
    gate = lambda y: P * max(0., min(1., (C + y) / 4)); low = max(E)
    if level == 1:
        X = E.get(-3, -8); r = math.sin(TAU * 3 * w * t / N)
        if ws: M = [(-9, 2.6, 9, .45), (-3.5, 2.8, 8, 0.)]
        elif d == 'right': R += [q for y_, L_, r_, p_ in ((-10, 8, 2.6, .1), (-6, 9, 2.9, .3)) for q in tongue(E.get(y_, -7) + 2, y_ + b, .3, L_ * (1 + .3 * math.sin(TAU * (3 * t / N + p_))), r_, t, p_, wig=.5, bend=bend, hot=1.1)]
        else: R += tongue(X + 1, -4 + b, .32 + lean, 10 * long_ * (1 + .2 * r), 2.7, t, .1, turns=3 * w, wig=.5, bend=bend, hot=1.1)     # one small flame always climbs his side, close to him
        for x, y, a, L, r, t0, life in ((E.get(-8, -7) + 2 if d == 'right' else X + 1, -8 if d == 'right' else -4, .31 if d == 'right' else .34, 11, 2.8, 2, 12), (-5, -22, .29, 9, 2.4, 9, 13)) if not walk else ((X + 2, -5, .37, 7, 2.5, 0, 12), (-5, -21, .3, 7, 2.2, 5, 12), (X + 2, -6, .37, 7, 2.4, 12, 12), (-5, -21, .3, 7, 2.2, 17, 12)):
            p, q = lick(x, y + b, a + lean, L * long_, r, t, t0, life, fly, ws); off.update(q)
            if not ws or y < -9: R += p
    if level == 2:
        if ws: M = [(-8, 2.9, 12, .4), (-1.5, 3., 14, 0.)]
        else:
            for i, (y, L, r, a) in enumerate(((low - 2, 6, 2.3, .35), (-4, 7, 2.5, .32))):
                R += tongue(E.get(y, -7) + 2, y + b, a + lean, L * long_ * (1 + .3 * math.sin(TAU * (2 * w * t / N + i * .37))), r, t, i * .31, turns=2 * w, wig=.8, bend=bend)
        for i, (x, y, L) in enumerate(((0, -25, 7), (-5, -20, 6))): R += tongue(x, y + b, .27 + tip, L * (1 + .25 * math.sin(TAU * (3 * t / N + i * .4))), 2.1 - .5 * i, t, i * .5, wig=.5, hot=1.3)
        for y, a, L, t0, life in ((low - 3, .36, 12, 8, 13), (-6, .325, 13, 9, 12), (-9, .3, 8, 10, 11), (-7, .32, 8, 20, 9)) if not walk else ((low - 2, .37, 11, 0, 8), (-6, .34, 11, 4, 8), (low - 2, .37, 11, 8, 8), (-6, .34, 11, 12, 8), (low - 2, .37, 11, 16, 8), (-6, .34, 11, 20, 8)):
            k = ((t - t0) % N) / life; x = E.get(y, -7) + 2; A = a + lean; B = bend if walk else -.05
            if k < 1 and not ws: g = ease(k / .4) if k < .5 else 1 - .8 * ease((k - .5) / .3); R += tongue(x, y + b, A, L * g * long_, 1. + (2. if walk else 1.7) * g, t, t0 * .1, turns=4 if walk else 2, wig=.8 if walk else 1., bend=B, hot=1.2) if g > .25 else []
            if .5 <= k < 1 and (walk or L > 12): q = (k - .5) / .5; M_ = TAU * (A + B * .6); r = L * long_ * .8; off.update(shred((x - 2 - r * .6 if ws else x + math.cos(M_) * r) + fly[0] * q * 1.1, (y - 2 if ws else y - math.sin(M_) * r) + b + fly[1] * q * 1.1, .48 if ws else M_ / TAU, t, q))
    if level == 3:
        if ws: M = [(-13, 2.8, 14, .55), (-6.5, 3.6, 20, .2), (0, 2.8, 13, .8)]
        for i, (y, L, r, a) in enumerate(((0, 6.5 if walk and d == 'down' else 9, 2.1, .40), (-4, 9, 2.3, .36), (-8, 10, 2.5, .33), (-13, 8, 1.9, .31))):
            g = gate(y); x = E.get(y, -6 if y > -16 else -7)
            if g > .1 and not ws: R += tongue(x + 2, y + b, a + lean, L * g * long_ * (1 + .25 * math.sin(TAU * (3 * t / N + i * .37))), r * min(1, g), t, i * .31, bend=bend, hot=min(1.2, .9 * g + .1))
        for i, (x, y, L, r) in enumerate(((-6, -20, 6, 1.4), (-3, -20, 7, 1.6), (0, -22, 13, 1.9), (4, -20, 8, 1.6), (6, -19, 5, 1.4))):
            g = gate(y)
            if g > .1: R += tongue(x, y + b, .27 + tip, L * g * (1 + (.1 if i == 2 else .25) * math.sin(TAU * (3 * t / N - i * .21 + .2))), r * min(1, g), t, i * .37, wig=.9, bend=.02 * (1 - i % 2 * 3), hot=min(1.25, g + .15) if i == 2 else min(1.25 if i == 1 else .82, g))
        for x, y, t0, life in ((-15, -13, 1, 8), (-3, -33, 17, 9), (-19, -8, 18, 8)) if not walk else ((-9, -14, 0, 8), (-6, -24, 4, 8), (-9, -14, 8, 8), (-10, -5, 12, 8), (-6, -24, 16, 8), (-9, -14, 20, 8)):
            k = ((t - t0) % N) / life
            if k < 1: off.update(flake(x + fly[0] * (.9 if walk else 1) * k + math.sin(k * 5), y + b + fly[1] * (1 - (1 - k) ** 1.5), k, ws))
        if not walk:                                  # it stands up: sparks shoot out of the crown and fall behind
            for x, y, dx, dy, t0 in ((-4, -36, -1.3, -1.3, 15), (4, -35, 1.5, -1.1, 15), (-16, -12, -1.9, -1.5, 14), (1, -38, .3, -1.2, 17)):
                k = (t - t0) / 6; a = t - t0; off.update(spark(x + dx * a, y + dy * a + .16 * a * a, dx, dy + .32 * a, k))
    return over(sweep(mane(E, t, M, P)) if M else {}, sweep(flame(R))), off
dress = turned(dress)
