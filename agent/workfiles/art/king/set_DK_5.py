# set_DK_5.py: under the land: his cape is the meadow itself with its earth below; standing he sinks into it, until a crown lies in the grass and two eyes look out under it
from parts3_DK_3 import *
NAME = 'under the land'
LINE = 'When he stops there is only a crown lying in the grass, with two eyes under it.'
LEVELS = ('His cape is a piece of the meadow, roots and all. When he stops, the ground takes him to the knees.',
          'He has pulled the land up to his chin. It takes him to the chest, and he heaves himself out again.',
          'The land lies over his head. He goes under to the eyes, shuts the ground like a lid, and flowers open on it.')
CROWN = {1: '''
......Ws......
.s...Wsso...o.
Wso..Wsuo..sou
Wsso.ssuo.ssou
.ssuossuossuo.
.Wsssssssssou.
.sskssksskssu.
.uuouuouuouuw.''', 2: '''
.......Ws.......
......Wsso......
......Wsuo..o...
...s..Wsuo.sou..
s.Wso.ssuo.suu.s
WssuoossuosssoWu
.ssuosssuossuso.
.Wsssssssssssou.
.sssssssssssoou.
.sskssksskssksu.
.uuouuouuouuouw.''', 3: '''
.......Ws.......
......WWso......
......Wsso......
..s..WssuWo..o..
.Wso.Wssuso.sou.
.Wsuossuussosuo.
s.ssuosuussuuo.s
Wssssuosusuosoou
.lsssssssssssoou
.Wllsssssssssou.
.slsssssssssoou.
.llkssksskssksu.
.luouuouuouuouw.'''}
def land(px, fr, t, more=0):                          # the ground's own px where the letter is g: the meadow lies on him where it lies under him
    vx, vy = SPEED[fr.dir] if fr.act == 'walk' else (0, 0); ox, oy = round(vx * t), round(vy * t); g_ = GRASS.load(); L = RGB['l']; o = {}
    for (x, y), c in px.items():
        if c == 'g' and any(g_[(x + CX + ox + a) % 64, (y + FEET + oy + e) % 48] == L for a, e in ((0, 0), (31, 23), (17, 9))): c = 'l'
        o[x, y] = c
    return o
def earth(px, t, roots=(), sw=0):                     # below the grass the cut earth, two px, and roots that hang out of it
    lo = {}
    for x, y in px: lo[x] = max(lo.get(x, -99), y)
    o = dict(px)
    for x, y in lo.items():
        for j, c in enumerate('wuul' if (x * 5) % 7 < 5 else 'uwul'):
            if (x, y - j) in px: o[x, y - j] = c
    for i, (x, n) in enumerate(roots):
        if x in lo:
            for j in range(n): o[x + round(sw * j / 2 + .4 * math.sin(t * math.pi / 12 + i)), lo[x] + 1 + j] = 'wu'[j % 2]
    return o
F = folds([(0, 0, 'l'), (.07, .05, 'g'), (.3, .22, 'k'), (.36, .26, 'l'), (.41, .3, 'g'), (.7, .74, 'k'), (.75, .78, 'g'), (.9, .92, 'n')])
B = folds([(0, 0, 'l'), (.06, .04, 'g'), (.22, .16, 'k'), (.27, .2, 'l'), (.32, .24, 'g'), (.5, .46, 'k'), (.55, .5, 'l'), (.6, .54, 'g'), (.76, .78, 'k'), (.8, .82, 'g'), (.92, .93, 'n')])
S = folds([(0, 0, 'l'), (.1, .06, 'g'), (.4, .34, 'k'), (.5, .4, 'l'), (.58, .46, 'g'), (.86, .9, 'n')])
FRONT = {1: [(-10, -5, 4), (-8, -8, 7), (-4, -9, 8), (1, -10, 9)], 2: [(-10, -6, 5), (-8, -9, 8), (-4, -11, 10), (0, -13, 12), (3, -14, 13)], 3: [(-18, -7, 6), (-14, -8, 7), (-11, -9, 8), (-9, -13, 12), (-6, -14, 13), (0, -15, 14), (2, -16, 15)]}
SIDE = {1: [(-10, -5, -1), (-7, -9, -1), (-3, -12, -2), (1, -14, -3)], 2: [(-10, -7, 2), (-7, -9, 4), (-3, -12, 5), (0, -16, 6), (3, -19, 6)], 3: [(-18, -8, 0), (-13, -9, 1), (-11, -9, 4), (-9, -12, 6), (-5, -14, 6), (0, -18, 6), (2, -22, 6)]}
CUT = {1: ((-11, -3, 2), (-3, 3, 1), (3, 10, 2)), 2: ((-15, -7, 3), (-7, 0, 2), (0, 7, 2), (7, 14, 3)), 3: ((-20, -12, 3), (-12, -4, 2), (-4, 4, 2), (4, 12, 2), (12, 20, 3))}
CUTR = {1: ((-14, -8, 2), (-8, -2, 2)), 2: ((-19, -11, 2), (-11, -3, 2), (-3, 6, 2)), 3: ((-26, -17, 2), (-17, -8, 2), (-8, 0, 2), (0, 8, 2))}
# at rest the land lies flat on the ground: half its width, how high and how low from row 0, how high it stands at his neck; its folds
REST = {1: (15, 3, 5, 6), 2: (17, 4, 6, 6), 3: (21, 5, 7, 4)}
CREASE = {1: (((-7, -3), (-11, 1)), ((8, -1), (10, 2))), 2: (((-7, -4), (-10, -1), (-10, 3)), ((7, -3), (12, 0))), 3: (((-8, -4), (-13, -2), (-15, 1)), ((9, -3), (12, 0), (12, 3)), ((-5, 3), (-7, 5)))}
SPINE = {1: (((-2, -8), (-3, -3), (-2, 2)), ((4, -6), (5, -2))), 2: (((-1, -7), (-2, -2), (0, 3)), ((5, -5), (6, 0))), 3: (((0, -4), (-1, 1), (1, 5)), ((-6, -4), (-7, 1)), ((6, -3), (6, 1)))}
def rest(fr, t, lv, s):
    R, h, low, neck = REST[lv]; br = .5 + .5 * wave(t); R += .8 * br; cx = -2 if fr.dir == 'right' else 0; neck = max(1, neck + (DEEP[lv - 1] - s)); o = {}; top, bot = {}, {}
    for x in range(-R.__ceil__(), R.__ceil__()):
        q = 1 - ((x + .5) / R) ** 2
        if q <= .02: continue
        top[x] = round(-h * q ** .75 - neck * math.exp(-((x + .5) / 8.5) ** 4) + .8 * math.sin(x * .9 + 1)); bot[x] = round(low * q ** .65 + .7 * math.sin(x * .75))
    for x in top:
        for y in range(top[x], bot[x] + 1):
            e = y - top[x]; f = bot[x] - y
            o[x + cx, y] = 'l' if e == 0 and x < 7 else 'n' if (e <= 1 and x >= 9 or x > R - 3) else 'u' if f == 0 and (x * 3) % 7 < 4 else 'l' if f == 1 and (x * 5) % 7 < 4 or f == 2 and x % 5 == 0 else 'g'
    for pts in CREASE[lv] + (SPINE[lv] if fr.dir == 'up' else ()):
        for (x, y), (u, v) in zip(pts, pts[1:]):
            n = max(abs(u - x), abs(v - y))
            for i in range(n + 1):
                p = (round(lerp(x, u, i / n)) + cx, round(lerp(y, v, i / n)))
                if p in o: o[p] = 'k'; o[p[0] + 1, p[1]] = 'l' if (p[0] + 1, p[1]) in o and o[p[0] + 1, p[1]] != 'k' else o.get((p[0] + 1, p[1]), 'k')
    return land(o, fr, t)
GOES = ((-10, -3), (8, -4), (-3, -5), (3, -2))
BEDS = ((-15, 0), (13, 2), (-9, 4), (16, -2), (4, 5))
def blooms(t, walk, px):                    # daisies: shut as long as he looks, open when he has shut the ground
    o = {}
    for i, (x, y) in enumerate(GOES if walk else BEDS):
        a = 0 if walk else clock(t, (0, 0), (14 + i % 3, 1), (15 + i % 3, 2), (20, 1), (21, 0)); q = rows(x - 1, y - 2 + (a > 0), ('.W. .s. .l.', '.W. WsW .l.', 'W.W .s. W.W')[a])
        if all(p in px for p in q): o |= q
    return o
def clods(fr, t, lv):                                 # earth: it flies when he heaves himself up, it slips when the lid shuts, it drops from the hem as he goes
    air, ground = {}, {}
    if fr.act == 'walk':
        for k in range(12):
            a = (t % 3) + 3 * k; n = (t - a) // 3
            if a > 7: break
            j = (-9, 5, -4, 10)[n % 4] * (1 + .15 * lv); x, y = (round(j), 2) if fr.dir in ('down', 'up') else (round(-8 - 3 * lv + abs(j) * .6), (n % 2) * 2 - 1)
            q = onto(fr, t, a, rows(x, y, ('.uu. uuwu uwwk .kk.', 'uu. uwk .k.', 'uu wk')[min(2, a // 3)])); ground |= q if min((p[0] for p in q), default=-33) > -32 and min((p[1] for p in q), default=-45) > -43 else {}
        return air, ground
    if lv < 3:
        k = t - 13
        if 0 <= k <= 8:
            for x, dx, vy, sh in ((-9, -1.3, 3.2, 'uu. uwk .kk'), (8, 1.1, 3.8, 'uu wk'), (10, 1.7, 2.6, 'uw')):
                y = -vy * (k + 1) + .52 * (k + 1) ** 2; q = rows(round(x + dx * min(k, 2 * vy)), round(min(y, 1)) + 1, sh); air |= q
    elif 12 <= t <= 19:
        for x, dx, a in ((-9, -1.2, 12), (8, .9, 13)):
            k = t - a
            if k >= 0: air |= rows(round(x + dx * min(k, 5)), round(-6 + min(k, 5) * 1.9), 'uu wk' if k < 7 else 'uw')
    return air, ground
F3 = folds([(0, 0, 'l'), (.06, .05, 'g'), (.27, .24, 'k'), (.32, .28, 'l'), (.37, .32, 'g'), (.92, .94, 'n')])
B3 = folds([(0, 0, 'l'), (.06, .05, 'g'), (.36, .32, 'k'), (.41, .36, 'l'), (.46, .4, 'g'), (.72, .74, 'k'), (.76, .78, 'g'), (.92, .94, 'n')])
S3 = folds([(0, 0, 'l'), (.1, .06, 'g'), (.46, .4, 'k'), (.54, .46, 'l'), (.6, .5, 'g'), (.88, .9, 'n')])
SOD = ('wwuuul', 'wuwwuul', 'wwwuul', 'wwosul', 'wuwuuul', 'wwwul')
ROOTS = ((-20, 3), (-16, 2), (-13, 4), (-9, 2), (-5, 3), (-1, 5), (4, 2), (8, 4), (12, 3))
def clump(px, fr, t):                                 # at 3 a whole sod is torn out with him: dark earth, a stone, and roots that swing under it
    lo = {}
    for x, y in px: lo[x] = max(lo.get(x, -99), y)
    o = dict(px)
    for x, y in lo.items():
        for j, c in enumerate(SOD[x // 2 % 6]):
            if (x, y - j) in px: o[x, y - j] = c
    for i, (x, n) in enumerate(ROOTS):
        if x in lo:
            for j in range(n):
                q = (x + round(j * .5 * math.sin(2 * math.pi * t / 6 - j * .5 + i)), lo[x] + 1 + j); o[q] = 'u' if j % 3 else 'w'
                if j < n // 2: o[q[0] + 1, q[1]] = 'w'
    return o
def mantle(fr, t, lv, s):
    f = {'down': F, 'up': B, 'right': S}[fr.dir] if lv < 3 else {'down': F3, 'up': B3, 'right': S3}[fr.dir]; r = fr.dir == 'right'
    if fr.act == 'walk':
        s0 = hang(fr, t, 3, .4); c = cloth((SIDE if r else FRONT)[lv], f, (lambda v: -v * (abs(s0(v)) + 1)) if r else s0, fr.bob)
        c = biggest(tongues(c, fingers(t, True, *(CUTR if r else CUT)[lv])))
        if lv == 3: return clump(land(c, fr, t), fr, t)
        return earth(land(c, fr, t), t, [(x, 1 + (x % 3 == 0)) for x in range(-27 + lv, 19, 4)])
    return rest(fr, t, lv, s)
DEEP = (4, 7, 11)
def sunk(t, lv): return DEEP[2] if lv == 3 else tide(t, (0, DEEP[lv - 1] - 1), (12, DEEP[lv - 1] + 2), (15, DEEP[lv - 1] - 3), (18, DEEP[lv - 1] - 1))
def lid(t): return clock(t, (0, 0), (11, 1), (12, 2), (13, 4), (21, 2), (22, 0))
def shut(fr): return {p: {'o': 'u', 'u': 'w', 'w': 'k', 's': 'u'}.get(c, c) for p, c in headpx(fr).items()}
def dress(fr, level, t):
    lv, d, b, w = level, fr.dir, fr.bob, fr.act == 'walk'
    if d == 'left': q = dress(at(fr.act, 'right', t), lv, t); return Look(mirror(q.body), glow=mirror(q.glow), ground=mirror(q.ground))
    s = 0 if w else sunk(t, lv); hd = move(headpx(fr), 0, s); m = mantle(fr, t, lv, s); C = crown(CROWN[lv], fr, t, x0=-7 - (lv > 1) - (d == 'right'), k=.08, wide=99, lift=s)
    r = d == 'right'; lg = legs(fr, 'w', 'k', 'u', 'k') if w else {}
    if d == 'up': body = stack(lg if lv == 1 else {}, hd, m) if lv < 3 else stack(m)
    elif lv == 1:
        if r:
            coat = patch(quad((-4, -10 + b + s), (1, -10 + b + s), (-4, s - 2), (2, s - 2)), lambda u, v, x, y: 'so'[u > .5] if y == -5 + b + s else pick('uwwk', u), 20, 24)
            body = stack(lg, m, cut(coat, lambda x, y: y < 1), move(arm(fr, 1, 'u', 'w', 'oo', y=-9 + b, n=5), 0, s), hd)
        else:
            coat = {(x, y): 'uwwkkkkwwk'[x + 5] for y in range(-10 + b + s, 0) for x in range(-4, 4)}; coat |= {(x, -5 + b + s): 's' if x < 0 else 'o' for x in range(-4, 4) if x not in (-1, 0)}
            body = stack(lg, m, cut(coat, lambda x, y: y < (0 if w else 1)), hd)
        if not w: a = -5 if r else -6; body |= {(x, 1): 'k' for x in range(a, a + 12)} | {(x, 2): 'k' if x in (a, a + 11) else 'uwu'[x % 3] for x in range(a + 1, a + 11)}
    elif lv == 2: body = stack(m, hd)
    else:
        n = 0 if w else lid(t); x0, x1 = (0, 6) if r else (-6, 6); base = -16 + b + s
        op = {(x, y) for y in range(base, base + 7 - n) for x in range(x0 + (y == base + 6 - n), x1 - (y == base + 6 - n))}
        fc = {p: c for p, c in move(headpx(fr) if w else shut(fr), 0, s).items() if p in op and n < 4 and (p[0] > -5 or not r)}; ey = eyes(fr, 'W', 'k', None, s)
        if n == 0 and 7 <= t % 24 <= 9 and not w and not r: ey = {(x + (1 if x in (-3, 2) else -1), y): c for (x, y), c in ey.items()}
        body = stack(m, {p: 'k' for p in op}) | fc | {p: c for p, c in ey.items() if p in op}
    if lv == 3: body |= {p: c for p, c in blooms(t, w, {p for p, c in m.items() if c != 'w' and (c != 'u' or not w)}).items() if body.get(p) != 'W'}
    body |= C
    air, ground = clods(at(fr.act, d, t), t, lv); return done(body, fr, glow=air, ground=ground)
