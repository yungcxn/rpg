# set_DK_13.py: the frightened cape: the player's red cape strains away from its king like a dog on a leash; he looks at it and it drops flat
from parts3_DK_26 import *
NAME = 'the frightened cape'
LINE = 'His own cape is afraid of him.'
LEVELS = ('It pulls away from him with its whole hem. He looks at it, and it drops flat and lies still.',
          'It has dug its fingers into the ground and is tearing itself off his shoulders: only a few threads hold.',
          'It has torn loose and stands there on its own, empty and shaking, at the end of the leash in his hand.')
CROWN = {1: '''
.....WWy......
WWy....yy.WWy.
..yy...yb...yb
..yb..Wyb...yb
.Wyb.Wyyb..yyb
WyybWWyybbyybb
nbbnnbbnnbbnnn''', 2: '''
.....WWy......
.......yy.....
WWy....Wyb.WWy
..yy...Wyb...y
..yb..Wyyb..yb
.Wyb..Wypb..yb
.Wyb.Wyipb.yyb
WyybWWyppbbybb
WyyWyybbyybbbn
nnbnnbnnbnnbnn''', 3: '''
.....WWWy.......
.......Wyb......
.WWy...Wyb..WWy.
...yy..Wyyb...yy
WW.Wyb.Wipb.W.yb
.Wyyyb.Wipb.yyyb
.WyyybWyipb.yybb
.WWyybWyppbbyybn
WyyWyyWyppbbybbn
WiyyiyybbyibbibN
nnbnnbnnbnnbnnnn'''.replace('N', 'n')}
def fear(fr, t):                                      # 0 strains, 1 lies flat
    return 0 if fr.act == 'walk' else keyed(t, [(0, 0), (10, 0), (13, 1), (18, 1), (23, 0)])
def shake(fr, t): return 0 if fr.act == 'walk' or 10 <= t <= 18 else (0, 1, 0, 0, 1, 0, 1, 0, 0, 1)[t % 10]
def yank(fr, t): return wave(t, 4, -.1) if fr.act == 'walk' else 0
FOLD = ('orrrrrwwrrrrwwww', 'orrrrrwwrrrrwwrrrwww', 'orrrrwwrrrrwwww')
def claws(n, deep=.86, f=None):                       # the hem runs out in fingers
    def tone(u, v, x, y):
        if v > deep and math.cos(2 * math.pi * n * u) < -.25: return ''
        return ('o' if u < .8 else 'r') if v > deep + .05 else f(u, v) if f else 'r'
    return tone
def strain(fr, t, lv, d):                             # levels 1 and 2: straight pulled cloth from his shoulders to where it grips
    f = fear(fr, t); s = shake(fr, t); w = yank(fr, t) * 1.6; b = fr.bob; n = (3, 4)[lv - 1]
    if d == 'down': a, b_, c, e = ((-3, -10 + b), (4, -11 + b), (6 + w, 2), (17 + w, -7 + s)) if lv == 1 else ((6 + s, -8), (9 + s, -12), (13 + w, 4), (25 + w, -8 + s))
    elif d == 'right': a, b_, c, e = ((-3, -10 + b), (0, -10 + b), (-16 - w, -5 + s), (-7 - w, 1)) if lv == 1 else ((-8, -12 + s), (-6, -7 + s), (-24 - w, -5 + s), (-12 - w, 4))
    else: a, b_, c, e = ((-6, -10 + b), (5, -10 + b), (-4, 7 + w), (13, 5 + w + s)) if lv == 1 else ((-3, -6 + s), (7, -7 + s), (-3, 13 + w), (18, 9 + w + s))
    if f:                                             # down it goes: the far edge slides on, all of it sinks to the ground
        g0 = lambda p: (p[0] * (1 + .08 * f), lerp(p[1], 2 + (p[1] - 2) * .3 if d != 'up' else 4 + (p[1] - 4) * .62, f))
        c, e = g0(c), g0(e)
        if lv == 2: a, b_ = g0(a), g0(b_)
    lump = lambda u, v: (0, -(4 * f if d != 'up' else 0) * v * (1 - v) * abs(math.sin(5 * u + 1)))
    if d == 'down' and lv == 1 and f: lump = lambda u, v: (0, 3.5 * f * math.sin(math.pi * v))
    P = quad(a, b_, c, e, lump); tone = claws(n, .8, lambda u, v: 'k' if lv == 2 and v < .3 and abs(u - .55) < .1 * (1 - v / .3) else pick(FOLD[lv - 1], u))
    px = patch(P, tone, 60, 50); th = {}
    if lv == 2:                                       # the threads that still hold
        y = -10 + b; R_ = {'down': ((5, y), (5, y + 2)), 'right': ((-3, y), (-3, y + 3)), 'up': ((0, y), (4, y))}[d]; E_ = {'down': (b_, a), 'right': (a, b_), 'up': (a, b_)}[d]
        for i, (p, q) in enumerate(zip(R_, E_)):
            m = ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2 + 3 * f); th |= {(round(x), round(y)): 'ro'[i % 2] for x, y in (curve(p, m, q)(k / 24) for k in range(25))}
    return px, th
def stander(fr, t, lv, d):                            # level 3: the cape on its own feet, nobody in it, and the leash
    f = fear(fr, t); s = shake(fr, t); w = yank(fr, t); h = 1 - .74 * f; ox, oy = {'down': (-2, -2), 'right': (-2, 0), 'up': (-4, 9)}[d]; hop = max(0, wave(t, 4, .2)) * 1.5 if fr.act == 'walk' else 0
    back = 1.6 * w                                    # each step tears it along, then it digs in again
    L = curve((18 + s, -16), (16 + s, -11), (15, -5), (11 + back, 3)); R = curve((25 + s, -17), (29 + s, -12), (29, -6), (27 + back, 1))
    def P(u, v):
        a, b_ = L(v), R(v); x, y = lerp(a[0], b_[0], u), lerp(a[1], b_[1], u) + (1.8 * math.sin(math.pi * u) * v ** 4); y = 2 + (y - 2) * h - hop * (1 - .3 * v)
        return x + (20 - x) * -.14 * f + ox, y + oy
    def ton(u, v):
        return pick(FOLD[2], u)
    px = patch(P, claws(4, .87, ton), 56, 60)
    q = P(.45, .03); px = {k: c for k, c in px.items() if k[1] > q[1] or f > .5}
    if f < .5: px |= rows(round(q[0]) - 4, round(q[1]) - 1, '..oooo.. .okkkkr. okkkkkkw rwkkkkw. .rrwww..')      # the empty collar: nobody in it
    col = P(.0, .14); hand = {'down': (8, -8 + fr.bob), 'right': (4, -7 + fr.bob), 'up': (8, -8 + fr.bob)}[d]
    m = ((hand[0] + col[0]) / 2, (hand[1] + col[1]) / 2 + 5 * f + (0 if fr.act == 'idle' else .8 * (1 - w)))
    return px, hand, col, m
def rope(p, m, q, c='so'):
    return ribbon(curve(p, m, q), lambda s: 1., lambda s, v: c[int(s * 9) % 2], 40)
def coat(fr, lv, t, d):                               # black from chin to boots, silver at the edge
    b = fr.bob; lo = (-3, -3, -2)[lv - 1]
    if d == 'right':
        o = patch(lambda u, v: (lerp(-3, 2, u) + (2 * u - 1) * 1.3 * max(0, v - .4), lerp(-10 + b, lo, v)), lambda u, v, x, y: ('y' if u < .5 else 'b') if v > .92 or (y == -10 + b and lv > 1) else pick('nkkkkn', u), 24, 24)
        return o
    def tone(u, v, x, y):
        if v > .92: return 'y' if u < .4 else 'b'
        if d == 'up': return pick('nkknkkkknkk', u)
        if y <= -9 + b and lv > 1 and x in (-3, -2, 1, 2): return 'W' if x < 0 else 'y'
        if x == -1 + (y + 10) // 5 and lv < 3: return 'b'
        if lv == 3 and x in (-1, 0): return ('W', 'k', 'y')[(y + 12) % 3] if x == -1 else 'k'
        return pick('nkkkkkkkkkn', u)
    return patch(lambda u, v: (lerp(-4.4, 3.4, u) + (2 * u - 1) * (1.2 + .5 * lv) * max(0, v - .5), lerp(-10 + b, lo, v)), tone, 34, 24)
def pads(lv, b, d):
    if lv < 2 or d == 'right': return {}
    return {**rows(-8, -11 + b, '.Wyyb Wyybn .nnn.'), **rows(3, -11 + b, 'yyyb. yybbn .nnn.')}
def turned(fr, t):                                    # where he looks: at a stop he turns his head to it
    if fr.act == 'walk' or not 8 <= t <= 18: return fr.dir
    mid = t in (8, 18); return {'down': 'down' if mid else 'right', 'up': 'up' if mid else 'right', 'right': 'down' if mid else 'left', 'left': 'down' if mid else 'right'}[fr.dir]
def furrow(fr, t, pts):                               # what its fingers scratch into the ground
    o = {}
    if fr.act != 'walk': return o
    vx, vy = SPEED[fr.dir]; sx, sy = -(vx > 0) + (vx < 0), -(vy > 0) + (vy < 0); sp = abs(vx) + abs(vy)
    for j, (x, y) in enumerate(pts):
        for k in range(1, 30):
            q = (k - sp * t + 3 * j) % 8
            if q < 6 - k // 8: o[round(x + sx * k + (q > 3 and sx == 0)), round(y + sy * k + (q > 3 and sy == 0))] = 'n' if k > 12 else 'w'
    return inside(o)
def bits(fr, t, lv, at_):                             # scraps of it, and earth from under its fingers
    o = {}; x, y = at_
    for i in range((1, 2, 2)[lv - 1]):
        a = (t + 11 * i) % 24
        if a > 6 or a < 1 or (fr.act == 'idle' and i == 0 and a > 6): continue
        dx, dy = drift(fr, a); sh = (('uu. wuu', '.uu uw.', 'uu w.') if i == 0 else ('rr. wrr', '.r. rrw .w.', 'rr. .w.'))[min(2, a // 2)]
        o |= rows(round(x + (i * 4 - 1) + (1 if x > 0 else -1) * a * .7 + dx * .5), round(y - (i * 9) - (2.4 * a - .42 * a * a if i == 0 else -a) + dy * .5), sh)
    return o
def dress(fr, level, t):
    lv = level; d = side(fr); rt = fr.dir != 'left'; b = fr.bob; M = lambda px: flip(px, rt)
    import kingkit; hf = kingkit._frame(fr.act, turned(fr, t), fr.i); hd = headpx(hf)
    lg = M(legs(fr, 'n', 'k', 'b', 'n')) if rt else legs(fr, 'n', 'k', 'b', 'n'); ct = M(coat(fr, lv, t, d)); pd = M(pads(lv, b, d))
    A = lambda k, **q: arm(fr, k, 'n', 'k', 'yb', y=-9 + b, **q)
    near = A(1) if d == 'right' else {}
    if not rt: near = mirror(arm(at(fr.act, 'right', t), 1, 'n', 'k', 'yb', y=-9 + b))
    if lv < 3:
        px, th = strain(fr, t, lv, d); px, th = M(px), M(th)
        if d == 'down': ls = [px, lg, A(-1), A(1), ct, pd, th]
        elif d == 'right': ls = [px, lg, ct, near, th]
        else: ls = [lg, A(-1), A(1), ct, pd, th, px]
        tip = {'down': [(18, -5), (8, 2)], 'right': [(-17, -4), (-9, 1)], 'up': [(-3, 6), (12, 4)]}[d] if lv == 1 else {'down': [(26, -6), (15, 3)], 'right': [(-25, -4), (-13, 3)], 'up': [(-2, 12), (17, 8)]}[d]
    else:
        px, hand, col, m = stander(fr, t, lv, 'down' if d == 'right' else d)
        if d == 'right':                              # it stands behind him, he holds the leash over his hip
            px = mirror(px); hand = (-7, -7 + b); col = (-1 - col[0], col[1]); m = (-1 - m[0], m[1]); hold = rim(rows(-7, -9 + b, '...nnn ..nnnk ybnk.. yb....'))
        else: hold = rim(rows(3, -9 + b, 'nnn... nnnnk. .kknyy ....yb'))
        rp = rope(hand, m, col); rp, px, hold = M(rp), M(px), M(hold); hx, hy = hand
        if d == 'down': ls = [px, lg, A(-1), rp, ct, hold, pd]
        elif d == 'right': ls = [px, lg, rp, ct, hold]
        else: ls = [lg, A(-1), hold, ct, pd, rp, px]
        tip = {'down': [(26, -1), (10, 1)], 'right': [(-27, -1), (-11, 1)], 'up': [(8, 12), (23, 10)]}[d]
    body = stack(*ls)
    if fr.dir == 'up' and hf.dir == 'up': body.update(rim(hd))
    else: body.update(hd)
    body.update(crown(CROWN[lv], fr, t, x0=-7 - (lv == 3), dx={'right': -1, 'left': 1}.get(hf.dir, 0), over='yb', at0=14, wide=4))
    if d == 'up' and lv > 1: body.update(stack({k: c for k, c in px.items() if k[1] > -9})) if lv == 3 else None
    if not rt: tip = [(-1 - x, y) for x, y in tip]
    fly = bits(fr, t, lv, tip[0]) if fear(fr, t) < .2 else {}; walk = fr.act == 'walk'
    return done(body, fr, glow={} if walk else fly, ground={**furrow(fr, t, tip), **(fly if walk else {})})
