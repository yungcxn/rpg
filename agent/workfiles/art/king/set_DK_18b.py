# set_DK_18b.py: he never touches the ground: the buried come up and carry him, and he hardly looks
from parts5_DK_6b import *
from set_DK_18 import cape
NAME = 'the hands under his feet'
LINE = 'He has never touched the ground. The buried have to carry him.'
LEVELS = ('he stands in two dead hands that come out of the torn earth, and a third gropes for his hem', 'many arms claw out round him and carry his long cape, a buried head comes up between them for air', 'he stands on a heap of them; one pulls at his cape, he looks down and steps on its face')
FLOATS = True
LIFT_ = {1: 5, 2: 9, 3: 13}
CROWN = '''
......k......
.....ksk.....
..k..ksk..k..
.ksk.ksk.ksk.
kkok.kok.kskk
kskokksk.kokk
kskskksokkokk
kokskkskkskok
kokskksokskok
kkokkssokkokk
ksssssoooouuk
kouokuokuouwk
kkkkkkkkkkkkk'''
def crown_(level):                                    # needles, higher by level: the gold runs up inside the black
    g = CROWN.split()
    if level > 1: g = g[:2] + ['..k..kkk..k..', '..k..kok..k..'] + g[2:]
    if level > 2: g = ['......k......'] + g[:5] + ['.kok.kok.kok.'] + g[5:]
    return rows(-7, -16 - len(g) + 1, '\n'.join(g))
TEAR = '''
...w....ww....
.wwkkwwwkkkw..
wukkkkkkkkkkwu
.wkkkkkkkkkkw.
.uwwkkkwwkkwu.
...u.ww..uw...'''
def tear(x, y, u): return move(rows(-7, -3, TEAR if u > .5 else '..w..w.. .wkkkkw. ..wkkw.. ...u..u.' if u > .15 else '........ ..wkkw.. ...wu...'), round(x), round(y))
def dead(base, palm, side=1, grip=1., bend=4, elbow=.45):     # an arm of the dead: thin as bone, the elbow out to its side, the wrist, four fingers and a thumb; grip 0 open claws, 1 closed round something
    (x0, y0), (x1, y1) = base, (round(palm[0]), round(palm[1])); ex, ey = lerp(x0, x1, elbow) + side * bend, lerp(y0, y1, elbow)
    a = limb([(x0, y0), (ex, ey), (x1 + side, y1 + 2), (x1, y1 + 1)], 'y', 'b'); a[round(ex), round(ey)] = 'W'; a[round(ex) + 1, round(ey) + 1] = 'n'
    g = grip; s = side; X, Y = x1, y1
    F = lambda open_, shut_: finger([(X + s * lerp(a, c, g), Y + lerp(b, d, g)) for (a, b), (c, d) in zip(open_, shut_)])      # no two alike, hooked at the tips
    f = [F(((1, 0), (3, -2), (5, -2), (6, 0)), ((1, 0), (4, 0), (6, -2), (5, -5))), F(((0, 0), (2, -4), (4, -6), (5, -5)), ((0, 0), (1, -1), (1, -2), (2, -4))), F(((-1, 0), (-1, -4), (1, -8), (2, -8)), ((-1, 0), (-2, -1), (-2, -2), (-1, -3))), F(((-1, 1), (-3, 0), (-4, -2), (-3, -4)), ((-1, 1), (-4, 1), (-6, -1), (-5, -4)))]
    return over(ringed(a), *(ringed(q) for q in f), {(X, Y): 'y', (X + 1, Y): 'b', (X, Y + 1): 'b', (X + 1, Y + 1): 'n'})
def buried(px, y): return {p: c for p, c in px.items() if p[1] <= y}
HEAD = '''
...kkkkkk...
..knbyynbk..
.knyyyybnnk.
.kbykkybkkk.
.kbkkkykkkk.
.kbbkkykknk.
..kbybnybk..
..kykkkkbk..
..kbkwukbk..
..kbkuwkbk..
...kbkwwk...
....kwwk....'''
FACE = '''
..kkkkkk..
.kWWyybbk.
kWykkybkkk
kybkkybkkk
kyyybnybnk
.kbkkkkbk.
.kbkkkkbk.
..kbkkbk..
...kkkk...'''
SQUASHED = '''
..........
..........
..........
..........
.kkkkkkkk.
kWykkybkkk
kyybnnbbnk
kykkkkkkbk
.kkkkkkkk.'''
SPINE = '''
.....kkkkkk.....
...kkyyybbbkk...
..kyyybkbbbbbk..
.kyybybbkbnbbnk.
kyybybybkbbnbnnk
kybybybbkbnbnnnk
kbbbbbbknbbnnnnk
.kbbnbknbnnnnnk.
..kkkkkkkkkkkk..'''
def mound(w=20, top=-13, low=8):                      # what is under them: black, here and there a limb
    o = {}
    for y in range(top, low + 1):
        v = (y - top) / (low - top); h = 7 + (w - 7) * math.sin(math.pi / 2 * v) - (0, 1, 3)[max(0, y - low + 2)]
        for x in range(round(-h), round(h)):
            o[x, y] = 'n' if (x * 3 + y * 7) % 23 in (0, 3) and v > .1 else 'k'
    return o
def body(kind, x, y, flip_=False, m=None):
    g = {'spine': SPINE, 'face': FACE, 'flat': SQUASHED}[kind].split(); w = len(g[0]); px = rows(-(w // 2), -(len(g) // 2), {'spine': SPINE, 'face': FACE, 'flat': SQUASHED}[kind])
    if flip_: px = {(-1 - a, b): c for (a, b), c in px.items()}
    if m: px = swap(px, *m)
    return move(px, round(x), round(y))
DEEP = ('ybn', 'bnk')
FIELD = [('spine', -24, -3, 0), ('face', -15, 3, 0), ('arm', -19, 7, 1), ('spine', -5, 5, 1), ('face', 2, -4, 1), ('arm', 7, 8, -1), ('spine', 13, -2, 0), ('face', 19, 5, 0), ('arm', 26, 1, 1), ('face', 29, -5, 1)]
def heap(fr, t, L):                            # while he walks: they lie in the ground, rise under him as a wave and sink behind him
    vx, vy = SPEED[fr.dir]; o = mound(16, -13, 7); P = 32 if vx else 24; hits = []
    for kind, wx, wy, f in FIELD:
        for k in range(-2, 3):
            if vx: x, y = (wx / 2 - vx * t) % P + k * P, wy * 1.2
            else: x, y = ((wx * 7) % 30 - 15), (wx * P / 64 - vy * t) % P + k * P
            e = 1 - (x / 23) ** 2 - ((y - 1) / 14) ** 2
            if e > (.1 if y > 0 else .42): hits.append((y, kind, x, y - (L - 2) * e * (1 if y < 3 else .7), min(y + 4, 8), f, e))
    for _, kind, x, y, g, f, e in sorted(hits):
        if kind == 'arm': px = dead((x, y + 8), (x - f * 3, y - 5 * e), f or 1, 0, 3)
        else: px = body(kind, x, y, f, DEEP if e < .3 or kind == 'spine' else None)
        o = over(o, buried(px, round(g)))
    return o
def still_heap(t, side, E, press):                    # standing: hand laid, each stirs in its own time, never all at once
    m = lambda n: 1 if (t + n * 5) % 24 in (3, 4, 5, 6) else 0; MID = ('yn', 'bk')
    return over(mound(), body('spine', -13, -3 - m(0), 0, DEEP), body('spine', 14, -2 - m(1), 1, DEEP), dead((-18, 4), (-18, -7 - 2 * m(2)), -1, m(2) * .5, 2), body('face', -7, -7 - m(3)),
        E, body('flat' if press else 'face', 5, -7 + (2 if press else 0), 1), body('spine', 1, 2 - m(5), 0, MID), body('spine', -14, 6, 1, DEEP), body('face', 14, 4 - m(4), 1), dead((-8, 11), (-7, 2 - m(6)), 1, .5, 2), body('face', -15, 3 - m(2)), body('spine', 6, 8, 1, DEEP), dead((13, 11), (20, 8 - m(1)), 1, 0, 1))
SHOE = {'down': 'knnnk kbnnk kssok .kkk.', 'right': 'knnk.. kbnnk. kssook .kkkk.'}
def shoes(d, L, sag, foot):                           # his own two shoes, gold at the toe; foot 2: one is lifted, 1: it has come down on a face
    a, b = ((-5, 0) if d == 'down' else (-3, 0)); dx, dy = {0: (0, 0), 2: (3, -3), 1: (3, 3)}[foot]; g = SHOE[d]
    leg = ringed(limb([(b + 1, -5), (b + 1 + dx, -3 + dy)], 'n', 'k', 3)) if foot else {}
    return move(over(leg, rows(a, -3, g), rows(b + dx, -3 + dy, g)), 0, sag - L)
def king(fr, level, t, L, sag, look_down=False):
    him = man(fr, '18'); o = {p: c for p, c in him.items() if fr.dir == 'up' or fr.act == 'walk' or p[1] < -2}
    if look_down:
        for (x, y), c in eyes(fr, 's', 'k').items(): o[x, y] = 'n'; o[x, y + 1] = 's' if c == 's' else 'k'
    if fr.dir != 'down': o = {p: ('k' if fr.part.get(p) == 'cloth' and c == 's' else c) for p, c in o.items()}
    return move(plug5(o), 0, sag - L - fr.bob)     # carried: his head stays level whatever they do below
def plug5(px):
    o = dict(px); ys = {}
    for x, y in px: ys.setdefault(x, []).append(y)
    for x, v in ys.items():
        for y in range(min(v), max(v)):
            if (x, y) not in o and max(v) - min(v) < 30 and y > -8: o[x, y] = 'k'
    return o
HOLD = ('''
....kkkk.....
...kbnnnk....
.kkssssok....
kykssoookk...
kykkykkkykkk.
kykykkykykkyk
kyykykykyykyk
.kyyyyyybybbk
..kyyybbbbnk.
...kyybbnk...
...kWybwnk...
..kyybwnnk...
..kybbnnnk...''', '''
.....kkkk....
....knnnnk...
...kssssook..
.kkksooookkk.
kbkkkkbkkkbyk
kybkbkybkkbyk
.kybkbwkbkyyk
.kyyybbbbyybk
..kkybbbbbnk.
....kybbnk...
....kbwbnnk..
...kyywbnnk..
...kbybnnnk..''')          # his shoe in an open hand, seen from the front: four fingers curled up round it and a thumb, the forearm torn off short; the other has lost a finger
FREE = '.k......k.... kykkk..kyk.k. kykyk.kkykkyk'         # the same hand when the shoe has gone: the fingers stay up
def bearer(x, y, kind, how, up=False):                # y: the row his sole stands on; how: shoe, foot (his own is drawn already), free
    g = HOLD[kind].split(); px = rows(-6, -3, '\n'.join(g)) if how == 'shoe' else {**rows(-6, 1, '\n'.join(g[4:])), **(({} if how == 'foot' else rows(-6, -2, FREE)) if not kind else ({} if how == 'foot' else mirror(rows(-6, -2, FREE))))}
    if up: px = {p: 'nk'[c == 'o'] if c in 'so' else c for p, c in px.items()}
    return move(px, round(x), round(y))
def dress(fr, level, t):
    d = fr.dir
    if d == 'left': return turnq(dress(at(fr.act, 'right', t), level, t))
    walk = fr.act == 'walk'; side = d == 'right'; up = d == 'up'; L = LIFT_[level]; vx, vy = SPEED[d]; behind, front, ground = {}, {}, {}
    sag = 0 if walk or level == 3 else clock(t, (0, 0), (8, 1), (11, 3), (12, 4), (17, 2), (18, 1), (20, 0)); shake = 0 if walk or level == 3 else (t % 2) * (6 <= t <= 10 or 13 <= t <= 18)
    foot = press = 0; down_ = False
    if level == 1:
        if walk:
            for n, s in ((0, -1), (3, 1)):
                for a in range(6):
                    if (t - n) % 6 != a: continue
                    u = (.55, .9, 1, 1, .8, .55)[a]; q = a - 2.2; gx, gy = (s * 4, -vy * q * .8 + 4) if not side else (-vx * q, 4 + 1.5 * s)
                    ground.update(tear(gx, gy + 1, u)); (behind if (up and a < 4) or (side and s < 0) else front).update(buried(bearer(gx, lerp(gy + 3, gy - 4 - L, u), s > 0, 'foot' if 0 < a < 4 else 'free'), round(gy)))
        else:
            for s, gy, x in ((-1, 3, -6), (1, 2, 6)):
                k = sag + (s > 0) * (sag > 1); ground.update(tear(x, gy + 1, 1)); front.update(buried(bearer(x + (shake if s < 0 else 0), k - L, s > 0, 'shoe', up), gy))
            r = clock(t, (0, 0), (4, 1), (7, 2), (10, 3), (12, 0), (17, 1), (20, 0)); x = 17 if not side else -17; m = 1 if x > 0 else -1      # a third, empty, gropes for his hem
            ground.update(tear(x + m, 8, 1)); front.update(buried(dead((x + m, 10), (x - m * r, 1 - 2 * r), m, 0, 2), 7))
    if level == 2:
        if walk:
            for n, s in ((0, -1), (3, 1)):
                for a in range(6):
                    if (t - n) % 6 != a: continue
                    u = (.35, .85, 1, 1, .75, .35)[a]; q = a - 2.2
                    gx, gy = (s * 5, -vy * q * .8 + 2) if not side else (-vx * q, 2 + 2 * s)
                    px_, py_ = (s * 3, lerp(gy, -L + 2, u)) if not side else (gx * (.6 if a < 4 else 1), lerp(gy, -L + 2, u))
                    ground.update(tear(gx, gy + 1, u)); (behind if (up and a < 4) or (side and s < 0) else front).update(buried(dead((gx, gy + 3), (px_, py_), s if not side else -1, 1 if a in (2, 3) else 0, 4 * u), gy + 1))
        else:
            for s, (gx, gy) in ((-1, (-5, 5)), (1, (5, 3))):
                if side: gx, gy = (-4, 3) if s < 0 else (4, 5)
                ground.update(tear(gx, gy, 1)); k = sag
                front.update(buried(dead((gx, gy + 2), (s * 3 - (s > 0) + (shake if s < 0 else 0), -L + 2 + k), s, 1, 1.5 + k * .6), gy))
    if level == 2:                                    # they carry the hem; one head wants air
        spots = [(-21, 9, -20, 1, -1), (-11, 9, -10, -1, 1), (12, 5, 14, -7, 1), (17, 11, 19, 3, 1)] if d == 'down' else [(-22, 6, -20, 0, -1), (-12, 9, -11, 0, 1), (13, 6, 14, -6, 1)] if side else [(-21, 8, -20, 1, -1), (-10, 10, -10, 0, 1), (13, 6, 14, -7, 1), (18, 11, 20, 3, 1)]
        for n, (gx, gy, hx, hy, s) in enumerate(spots):
            if walk:
                a = ((t + n * 2) % 6) / 6; u = math.sin(math.pi * min(1, a * 1.15 + .08)); q = (a - .5) * 6
                gx, gy = gx - vx * q * .6, gy - vy * q * .5; hx, hy = hx - vx * q * .3, lerp(gy, hy - vy * q * .2, u)
            else: u = 1; hy -= round(1.5 * max(0, wave(t, 1, n * .3)))
            if -29 < gx < 28 and gy < 17: ground.update(tear(gx, gy, u)); front.update(buried(dead((gx, gy + 2), (hx, hy), s, 1 if n < 2 else 0, 2 + 2 * u), gy))
        hx, hy = (3, 14) if not side else (12, 14)
        if walk: a = t % 12; hx, hy, r = hx - vx * (a - 4) * .7, hy - vy * (a - 4) * .7, clock(a, (0, 3), (2, 6), (4, 10), (7, 6), (9, 0))
        else: r = clock(t, (0, 5), (5, 6), (8, 7), (10, 12), (15, 11), (17, 8), (19, 5))
        if r and -28 < hx < 26 and -30 < hy < 16:
            ground.update(tear(hx, hy + 1, 1)); front.update(buried(move(rows(-6, 0, HEAD), round(hx), round(hy) - r + 1), round(hy)))
    cp = cape(fr, level, t, L)
    if level == 3 and d == 'down': cp = {(x, y): c if y < -L - 6 or abs(x + .5) > 5.5 else 'k' for (x, y), c in cp.items() if y < -L + 1 + max(0, abs(x + .5) - 6) * .25}      # open in front: one sees where he stands
    if level == 3:
        if walk: hp = heap(fr, t, L)
        else:
            m = -1 if side else 1; k = clock(t, (0, 0), (5, 1), (7, 2), (8, 3), (10, 4), (13, 5), (15, 6), (20, 0))
            E = [((17, -1), (19, -8), 0), ((16, -2), (15, -11), 0), ((16, -2), (13, -14), 0), ((15, -2), (11, -15), 1), ((16, -1), (14, -9), 1), ((16, -1), (17, -8), 0), ((17, 2), (20, -3), 0)][k]
            arm_ = dead((m * E[0][0], E[0][1]), (m * E[1][0] - 0, E[1][1]), m, E[2], 2)
            press = 15 <= t <= 20; foot = 2 if t in (13, 14) else 1 if press else 0; down_ = 10 <= t <= 18
            if k == 4: cp = {(x + (round(m * 3 * min(1, max(0, (m * x - 2) / 8)))), y + round(3 * min(1, max(0, (m * x - 2) / 8)))): c for (x, y), c in cp.items()}; cp = plugged_(cp)
            hp = still_heap(t, side, {}, press and not up)
            if k in (3, 4): front.update(arm_)
            else: hp = over(hp, arm_)
        behind.update(hp)
    him = king(fr, level, t, L, sag, down_)
    if not walk and not up: front = front if level == 1 else over(front, shoes(d, L, sag, foot)) if level < 3 else over(shoes(d, L, sag, foot), front)
    cr = move(glint(crown_(level), t, 3, 1.6, 2, 'so', 'W'), -1 if side else 0, -L + sag + (1 if down_ else 0)); cp = move(cp, 0, sag)
    rim_ = -16 - L + sag; him = {(x, y): c for (x, y), c in him.items() if y > rim_}
    b = over(him, cp, {p: c for p, c in him.items() if p[1] <= fr.head[3] - fr.bob - L + sag}, cr) if up else over(cp, him, cr)
    return done(Look(b, behind, front, {}, ground))
def plugged_(px):
    o = dict(px)
    for x, y in list(px):
        for a, b in N4:
            q = (x + a, y + b)
            if q not in o and sum((q[0] + i, q[1] + j) in px for i, j in N4) >= 2: o[q] = 'k'
    return o
