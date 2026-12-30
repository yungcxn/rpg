# set_DK_14.py: the three tents: he wears a war tent as his robe; standing its pegs hold and it is taut, walking they are torn out, it billows and drags them after him
from parts3_DK_14 import *
NAME = 'the three tents'
LINE = 'White, he spares you. Red, he does not. Black, it is too late.'
LEVELS = ('White: a war tent hangs from his shoulders, its flaps tied open. When he stops, the pegs go into the ground.',
          'Red: it has come up over his head and shuts over half of him. Ropes hold it, and a long pennon flies.',
          'Black: the tent falls to the ground in one piece, staked and roped, and no wind moves it. A burning seam holds it shut, and two bright eyes look out of the slit.')
CROWN = {1: '''
......s......
.....Wso.....
s....sso....o
Ws..Wssoo..su
Wso.sssoo.sou
Wssossssousou
.Wssssssssou.
.sososososuu.
.uuuouuouuuw.''', 2: '''
.......s.......
......Wso......
......sso......
s..W..sso..s..o
Ws.so.Wsoo.so.u
Wsssossrsoosouu
Wssssosrssosouu
.Wsssssssssoou.
.srosrosroouru.
.uuuouuouuouuw.''', 3: '''
.......s.......
......WWo......
.s....Wso....o.
.Wo...Wso...su.
Wsso.Wssoo.sssu
Wsso.Wskoo.ssou
.WsoWsskkosssu.
.WssssskkssWsu.
.WssssssssssoU.
.skoskoskouoku.
.uuuouuouuouuw.'''.replace('U', 'u')}
PAL = {1: dict(gores='WWyWWWyWyyb', wall='WyWWyWWyyb', trim='sso', edge='s', lining='yb', rope='su', flag='WWy'),
       2: dict(gores='rrwrrrwrrww', wall='rwrrwrrwwk', trim='sso', edge='s', lining='wk', rope='su', flag='rrw'),
       3: dict(gores='nkkknkkkkkk', wall='nkkknkkkkkk', trim='sou', edge='s', lining='kk', rope='uw', flag='nkk')}
# front: roof to the eave, wall to the ring on the ground; (y, left, right)
ROOF = {1: [(-10, -5, 4), (-8, -8, 7), (-5, -11, 10)], 2: [(-18, -7, 6), (-12, -8, 7), (-9, -10, 9), (-5, -14, 13)], 3: [(-18, -7, 6), (-13, -8, 7), (-9, -10, 9), (-5, -12, 11)]}
WALL = {1: [(-5, -9, 8), (2, -11, 10)], 2: [(-5, -12, 11), (2, -14, 13)], 3: [(-5, -12, 11), (0, -15, 14), (4, -18, 17)]}
ROOFR = {1: [(-10, -5, 2), (-8, -8, 3), (-5, -11, 2)], 2: [(-18, -7, 5), (-12, -8, 5), (-9, -11, 6), (-5, -15, 7)], 3: [(-18, -7, 6), (-13, -8, 6), (-9, -10, 7), (-5, -13, 8)]}
WALLR = {1: [(-5, -9, 1), (2, -11, 0)], 2: [(-5, -13, 5), (2, -16, 6)], 3: [(-5, -13, 8), (0, -16, 9), (4, -21, 11)]}
PEGS = {1: ((-16, 2), (16, 2)), 2: ((-21, 1), (20, 1), (-14, 8)), 3: ((-26, 3), (25, 3), (-17, 12))}
PEGSR = {1: ((-17, 2), (-12, 6)), 2: ((-22, 1), (12, 1), (-14, 8)), 3: ((-27, 3), (19, 3), (-15, 12))}
def slack(t, lv):                                     # standing: the cloth goes slack, a peg creeps up, it is driven in and all snaps taut
    return keyed(t, ((0, 0), (7, 0), (12, 1), (15, 1), (16, -.5), (18, 0)))
STAKES = (.12, .33, .67, .88)                         # black: iron stakes nail the hem down, between them it is drawn up
def ring(u, deep): return -deep * abs(2 * u - 1) ** 3  # a round hem seen from above: its ends are higher
def tent(fr, t, lv, s):
    r = fr.dir == 'right'; w = fr.act == 'walk'; P = PAL[lv]; roof = (ROOFR if r else ROOF)[lv]; wall = (WALLR if r else WALL)[lv]; b = fr.bob
    roof = [(y + (b if y < -8 else 0), l, q) for y, l, q in roof]; ph = 2 * math.pi * t / 6
    if w and lv < 3: B = 2.6 if lv == 1 else 2; push = lambda v: (-B * math.sin(math.pi * v) * (1 + .5 * math.sin(ph)) - (2.2 * v if r else 0), B * (0 if r else 1) * math.sin(math.pi * v) * (1 + .5 * math.sin(ph + 1.5)))
    else: push = lambda v: (s * 2.4 * math.sin(math.pi * v), -s * 2.4 * math.sin(math.pi * v))
    if lv == 3: hem = lambda u: round(ring(u, 2.4) + 1.3 * max(math.exp(-((u - k) / .055) ** 2) for k in STAKES) - (1 if w else 0))
    elif w: hem = lambda u: round(ring(u, 2) - (2 if lv == 1 else 1) - 1.3 * (.5 + .5 * math.sin(ph - u * 9.4)))
    else: hem = lambda u: round(ring(u, 2.4) + .8 * abs(s) * math.sin(u * 12))
    top = shell(roof, lambda u, v, x, y: pick(P['gores'], u), push)
    side = shell(wall, lambda u, v, x, y: pick(P['wall'], u), push, hem); lo = {}
    for x, y in side: lo[x] = max(lo.get(x, -99), y)
    for x, y in lo.items():
        side[x, y] = P['trim'][1] if x < 8 else P['trim'][2]
        if lv > 1 and (x, y - 1) in side: side[x, y - 1] = P['trim'][0] if x < 6 else P['trim'][1]
    if lv == 3: return top, side, {}, {}
    l, q = edges(roof, -5); p, z = push(1); l, q = round(l + p), round(q + z); val = {}
    for x in range(l, q + 1):
        ye = -5 + round(1 + ring((x - l + .5) / (q - l + 1), 1.6)); g_ = pick(P['gores'], (x - l + .5) / (q - l + 1))
        val[x, ye] = P['trim'][0] if x < 4 else P['trim'][1]
        for y in range(-6, ye): val.setdefault((x, y), g_) if (x, y) not in top else None
        if (x - l) % 4 != 3: val[x, ye + 1] = P['trim'][1] if lv == 3 and (x - l) % 4 == 1 else g_
        if (x - l) % 4 == 1: val[x, ye + 2] = P['trim'][1] if x < 6 else P['trim'][2]
    under = {(x, y + 1): 'k' for x, y in val if (x, y + 1) not in val}
    return top, side, under, val
def opened(px, f): return {p: c for p, c in px.items() if not f(*p)}
PEG = 'sok .uk .wk'; PEGUP = 'sok .uk .ok .wk'
def ropes(fr, t, lv, s):
    r = fr.dir == 'right'; P = PAL[lv]; g = {}
    if fr.act == 'walk': return trailing(fr, t, lv) if lv < 3 else embers(fr, t)
    l, q = edges((ROOFR if r else ROOF)[lv], -5 if lv < 3 else -11)
    for i, (x, y) in enumerate((PEGSR if r else PEGS)[lv]):
        loose = i == 1; up = 1 if loose and s > .7 else 0; near = y > 5
        a = ((-9 if x < 0 else 9), 3) if near else (l if x < 0 else 4 if r and lv < 3 else q, -3 if lv < 3 else -10)
        g |= rope(a, (x, y - 1 - up), max(0, s) * (1.8 if loose else .8), P['rope']); g |= rows(x - (x < 0), y - 1 - up, PEGUP if up else PEG)
        if loose and lv < 3 and 16 <= t < 22: g |= puff(x + 1, y, (t - 16) / 6, 1); g |= puff(x - 1, y, (t - 16) / 6, -1)
    return g
def trailing(fr, t, lv):                              # the torn out pegs hop after him at the ends of their ropes
    r = fr.dir == 'right'; P = PAL[lv]; g = {}; n = lv
    ends = {'right': ((-20, 3), (-24, -2)), 'down': ((14, -7), (19, -1)), 'up': ((-6, 10), (8, 12))}[fr.dir][:n]
    for i, (x, y) in enumerate(ends):
        k = ((t + i * 2) % 6) / 6; hop = abs(math.sin(math.pi * k)) * 3; x += round(1.5 * math.sin(2 * math.pi * (t / 6 + i * .3)))
        a = {'right': (-11 - lv, -3), 'down': (10 + lv, -3), 'up': (x * .6, 1)}[fr.dir]
        g |= rope(a, (x, y - hop), 1.2 - hop * .4, P['rope']); g |= rows(round(x) - 1, round(y - hop), ('sW. uok .uw', 'ok. suk .wk')[t // 2 % 2])
    return {**furrows(fr, t, (ends[0][0],)), **g} if lv == 2 else g
def furrows(fr, t, xs):                               # what they tear out of the ground stays behind him
    g = {}
    if fr.dir == 'down': return g
    for i, x in enumerate(xs):
        for a in range((t + i) % 3, 7, 3): g |= onto(fr, t, a, rows(-16, 4 + 3 * i, ('wuuw .kk.', 'wuw', 'ww')[a // 3]) if fr.dir == 'right' else rows(x, 3, ('uw uw wk', 'uw wk', 'w')[a // 3]))
    return g
def embers(fr, t):                                    # black: what burns inside falls out under the hem, glows on the grass and goes out
    if fr.dir == 'down': return pool(5, 10, 3 + (t % 6 in (1, 2, 3)), 1.1)
    g = {}
    for a in range(t % 4, 12, 4):
        n = (t - a) // 4 % 3; x = (-4, 5, 0)[n]; g |= onto(fr, t, a, rows(-13 + x if fr.dir == 'right' else x, (3, 5, 4)[n], ('so. osr .ru', 'so. .ru', 'ru .w')[a // 4]))
    return g
def sparks(t):                                        # and out of the slit when it opens again
    g = {}
    for x, dx, t0 in ((-3, -5, 17), (2, 6, 18), (0, 2, 20)):
        a = (t - t0) % N
        if a < 6: g |= rows(round(x + dx * (a / 8) ** .7 * 1.6), round(-14 - 3 * a + .12 * a * a), ('sW oo', '.s so r.', 'so .r', 'or', 'ru')[min(4, a // 2 + (a > 5))])
    return g
SLIT = {-17: 6, -16: 6, -15: 6, -14: 6, -13: 6, -12: 6, -11: 5, -10: 3, -9: 1}
def shutter(t): return clock(t, (0, 0), (9, 1), (10, 2), (18, 1), (19, 0))      # black: the slit shuts, the seam burns up, it opens
def black(fr, t, body, cloth):
    r = fr.dir == 'right'; b = fr.bob; w = fr.act == 'walk'; m = 0 if w else shutter(t)
    def half(y): h = SLIT.get(y - b, 0) - (0, 3, 9)[m]; return h if h > 0 else 0
    face = {p: {'o': 'w', 'u': 'w', 'w': 'k', 's': 'u'}.get(c, c) for p, c in headpx(fr).items()}; e = eyes(fr, below='s')
    op = {(x, y) for y in range(-18, -8) for h in (half(y),) if h for x in (range(4 - h, 7) if r else range(-h, h)) if (x, y) in cloth or r and x < 6}
    for y in range(-17, -8):
        h = half(y)
        if h: body[(3 - h) if r else -h - 1, y] = 's'
        if h and not r: body[h, y] = 'o'
    body |= {p: face.get(p, 'k') if p[1] - b > -15 else 'k' for p in op} | {p: c for p, c in e.items() if p in op}
    lo = max(y for x, y in cloth if x == 0); y0 = -9 + b if m < 2 else -17 + b; step = .5 + .5 * math.sin(2 * math.pi * t / 6)
    for y in range(y0, lo + 1):
        h = round(max(0, (y + 9) * (.36 + .16 * step))) if w else 0; hot = m and abs(y - lo + (t - 9) * 3.2) <= 3
        if r:
            e_ = max((x for x, v in cloth if v == y), default=0)
            if y < -5 or y > -2: body[e_, y] = 'o' if y % 3 else 's'
            if w and h:
                for x in range(e_ - h, e_ + 1): body[x, y] = 's' if x == e_ - h else 'k' if y < -2 else 'r' if y < 0 else 'o' if y < lo - 1 else 's'
        elif h:
            for x in range(-h, h): f = lo - y + abs(x + .5) * .5; leg = -4 < x < 3 and x not in (-1, 0) and y < lo - 1 - (step > .5) * (x < 0); body[x, y] = 'n' if leg and x in (-3, 1) else 'k' if leg or f > 8 else 'w' if f > 7 else 'r' if f > 4.5 else 'o' if f > 2 else 's'
            body[-h - 1, y] = 's'; body[h, y] = 'o'
        else: body[-1, y] = 'W' if hot else 's'; body[0, y] = 's' if hot else 'k' if y % 3 == 0 else 'o'
    return body
def iron(fr, cloth):
    r = fr.dir == 'right'; l, q = min(x for x, y in cloth if y > -2), max(x for x, y in cloth if y > -2); o = {}
    for k in STAKES:
        x = round(lerp(l, q, k)); x = min(q - 1, max(l, x)); y = max((y for a, y in cloth if a == x), default=2); o |= rows(x, y - 1, 'uw wk')
    return o
TEARS = ((-6, -10), (3, -12), (-1, -3), (8, -4))
RIP = ('.u uw .w w.', '.o so ou .w', '.s sW so r.')
LIMP = ('ynnnn ynnkk .ynkk .ynnk ..ynk ..o.u', 'ynnnn .ynkk .ynnk .ynkk ..nnk ..s.o')
def limp(x, y, t, way):                               # black: the long pennon hangs dead along its pole
    q = rows(1, 0, LIMP[7 < t < 14]); return {(x + way * a, y + e): k for (a, e), k in q.items()}
DEVICE = 's..s..o ss.s.oo sssooou .sosou. .......  .ssoou.'
def dress(fr, level, t):
    lv, d, b, w = level, fr.dir, fr.bob, fr.act == 'walk'
    if d == 'left': return turnq(dress(at(fr.act, 'right', t), lv, t))
    r = d == 'right'; s = 0 if w or lv == 3 else slack(t, lv); P = PAL[lv]; top, side, under, val = tent(fr, t, lv, s); hd = headpx(fr)
    cloth = {**side, **{p: c for p, c in under.items() if p in side}, **top, **val}
    C = crown(CROWN[lv], fr, t, x0=-(len(CROWN[lv].split()[0]) // 2) - 1 - r, k=.08, wide=99)
    ty = min(y for _, y in C); way = -1 if r and w else 1
    up = (4, 6, 8)[lv - 1]; X = -r - (lv == 1)
    fl = limp(X, ty - up, t, -1 if r else 1) if lv == 3 else pennon((X, ty - up), (0, 11, 14)[lv], (0, 3, 4)[lv], t, way, P['flag'], 1.2 if w else .7, 0, 4 if w else 2, 5 - lv)
    F = rim({**fl, **{(X, y): 'u' if y > ty - up else 's' for y in range(ty - up, ty + 1)}})
    lg = legs(fr, 'n', 'k', 'w', 'k')
    if d == 'up':
        body = stack(lg if w else {}, hd, cloth)
        if lv == 3:
            for i, (x, y) in enumerate(TEARS): body |= rows(x, y + b * (y < -5), RIP[2 if w and (t // 3 + i) % 4 == 0 or 12 <= t + i < 17 else 1 if w or 10 < t + i < 19 else 0])
        elif lv == 2: body |= rows(-4, -14 + b, DEVICE)
        else: body |= {p: c for y in (-9, -6, -1) for p, c in rows(-2, y + (b if y == -9 else 0), 'b.s .s. s.b').items()}
    elif lv < 3:
        man = stack(lg, trunk(fr, 'bnnk' if r else 'bbnnnnkk', (-5, 'so')), arm(fr, 1, 'b', 'n', 'oo', y=-9 + b, n=5) if r else arm(fr, -1, 'b', 'n', 'oo', x=-5 + (lv == 1), y=-9 + b, n=4), {} if r or lv == 2 else arm(fr, 1, 'n', 'k', 'ou', x=2, y=-9 + b, n=4))
        if lv == 1: op = (lambda x, y: x > 1 - (y + 10) * .35) if r else (lambda x, y: -2 - (y + 10) * .4 < x < 1 + (y + 10) * .4)
        else: op = (lambda x, y: x > (0 if y < -10 else 3 - (y + 10) * .1)) if r else (lambda x, y: -6 - (y + 10) * .1 * (y > -10) < x < 0 - (y > -10) * (y + 10) * .1)
        cl = opened(cloth, op); cl = {p: (P['edge'] if op(p[0] + (1 if r or p[0] < (0 if lv == 1 else -4) else -1), p[1]) else c) for p, c in cl.items()}
        body = stack(man, cl, hd) if lv == 1 else stack(hd, man, cl)
    else: body = black(fr, t, stack(cloth), cloth)
    if lv == 3: body |= iron(fr, cloth)
    body = {**F, **body, **C} 
    return done(body, fr, ground=ropes(fr, t, lv, s), glow=sparks(t) if lv == 3 and not w and d != 'up' else {})
