# set_DK_18e.py: DK_18c, what carries him is used up: his smoke runs down over the hands and they burn to ash under it, new ones have to come
from parts6_DK_18d import *
from parts_a import curve
from set_DK_18d import king, shoes, bearer, passed, root, FOLD_F, FOLD_B, FOLD_S
NAME = 'the hands under his feet, burnt up'
LINE = 'Whoever carries him burns to ash under his feet. A new hand has to come before the old one is gone.'
LEVELS = ('one hand after the other glows, crumbles, and a new one takes its place', 'he stands on long arms that burn down like candles; his torn cape smoulders and flakes of ash fly up', 'he stands on a heap of burnt bodies that glows from inside; one gets up and reaches for his crown, and is ash before he touches it')
FLOATS = True
def dress(fr, level, t):
    if fr.dir == 'left': return turnq(dress(at(fr.act, 'right', t), level, t))
    return (one, two, three)[level - 1](fr, t)
def tatters(fr, level, t):                             # his cape, burnt off in long rags
    d = fr.dir; w = fr.act == 'walk'; s = hang(fr, t, 2.2, .8); m = lambda n: 1.2 * math.sin(2 * math.pi * (t / (6 if w else 24) + n * .31))
    if level == 1:
        K = {'down': [(-10, -7, 6), (-6, -8, 7), (-4, -9, 8)], 'right': [(-10, -6, 0), (-6, -8, -1), (-3, -10, -3)], 'up': [(-11, -5, 4), (-6, -8, 7), (-3, -10, 9)]}[d]
        hem = tongues((.1, .16, 4 + m(0)), (.38, .13, 2 + m(1)), (.64, .12, 1 + m(2)), (.9, .15, 3 + m(3))) if d != 'up' else tongues((.12, .15, 4 + m(0)), (.38, .13, 2 + m(1)), (.62, .14, 5 + m(2)), (.9, .13, 3 + m(3)))
    elif level == 2:
        K = {'down': [(-10, -7, 6), (-6, -9, 8), (-1, -12, 11)], 'right': [(-10, -6, 0), (-5, -10, -1), (0, -15, -3)], 'up': [(-11, -5, 4), (-5, -10, 9), (0, -13, 12)]}[d]
        hem = {'down': tongues((.08, .13, 7 + m(0)), (.27, .1, 3 + m(1)), (.74, .1, 2 + m(2)), (.92, .12, 6 + m(3))), 'right': tongues((.1, .16, 6 + m(0)), (.42, .16, 4 + m(1)), (.78, .16, 7 + m(2))), 'up': tongues((.1, .13, 7 + m(0)), (.32, .12, 4 + m(1)), (.56, .13, 8 + m(2)), (.78, .1, 3 + m(3)), (.93, .1, 6 + m(1)))}[d]
    else:
        K = {'down': [(-10, -7, 6), (-6, -9, 8), (-1, -13, 12)], 'right': [(-10, -6, 0), (-5, -10, -1), (0, -16, -2)], 'up': [(-11, -5, 4), (-5, -10, 9), (0, -14, 13)]}[d]
        hem = {'down': tongues((.08, .14, 5 + m(0)), (.3, .12, 2 + m(1)), (.7, .12, 1 + m(2)), (.9, .14, 4 + m(3))), 'right': tongues((.12, .18, 5 + m(0)), (.5, .18, 3 + m(1)), (.85, .14, 4 + m(2))), 'up': tongues((.12, .14, 5 + m(0)), (.36, .13, 3 + m(1)), (.6, .14, 6 + m(2)), (.88, .13, 4 + m(3)))}[d]
    side = (lambda v: -abs(s(v)) * .8 - (4 * v * v if w else 0)) if d == 'right' else s
    return smoulder(ringed(cloth(K, {'down': FOLD_F, 'right': FOLD_S, 'up': FOLD_B}[d], side, hem, 'p')), t, level, (.7, .7, .9)[level - 1])
def aglow(px, top, t, n=0):                             # the palm that bears him glows where his foot lies on it: the finger tips hottest, it beats slowly
    h = (t + n * 5) % 12 < 7; X = min([x for (x, y), c in px.items() if c != 'k' and y < top + 4] or [0]); o = {}
    for (x, y), c in px.items():                       # one finger burns down to the palm, the others only at their tips: never a band
        k = ((x - X) // 2 + n) % 5; d = (5, 2, 1, 3, 1)[k] + (h and k in (0, 3)); q = y - top; o[x, y] = c if c == 'k' or q > d else 'p' if q > d - 1 - (k == 0) else 'W' if k in (0, 3) and q < 2 and h else 'i'
    return o
def pillar(x, gy, wy, a, L, tone, flip, r=(1.8, 1.5), bend=0, kind='cup', off=4, burn=(5, 15), rise=(8, 15), k=1.):   # one place under his foot over 24 steps, a: how old the arm is that stands there: it burns from the fingers down, its heir comes up beside it and slides under
    s = 1 if flip else -1; top = wy - 7; f = top - 4 + (gy + 4 - top + 4) * ((a - burn[0]) / (burn[1] - burn[0])) if a >= burn[0] else -99; o = {}; e = {}
    heir = ease((a - rise[0]) / (rise[1] - rise[0])); slide = ease((a - rise[1]) / 4)
    if heir > 0:
        hx = x + s * off * (1 - slide); y_ = gy + 6 + (wy - gy - 6) * heir; e = sunk(arm((hx + s, gy + 6), (hx, y_), bend * s, kind if heir > .9 else 'open', tone, flip, r), gy); e = aglow(e, y_ - 6, round(a), x + 1) if heir > .9 and kind == 'cup' else e
    if a < burn[1] + 1: o = burnt(sunk(arm((x + s, gy + 6), (x, wy), bend * s, kind, tone, flip, r), gy), lambda i, j: j, f, x); o = aglow(o, top + 1, round(a), x) if a < burn[0] + 1 and kind == 'cup' else o
    return over(e, o), f if a >= burn[0] and a <= burn[1] else None
def one(fr, t):
    d = fr.dir; L = 5; glow, ground, front, behind = {}, {}, {}, {}; vx, vy = SPEED[d]
    if fr.act == 'idle':
        X = (-6, 6) if d != 'right' else (-5, 5); sag = (0, 0, 0, 0, 0, 0, 0, 1, 1, 2, 1, 0)[t % 12]
        for n, (x, f_, y) in enumerate(((X[0], False, 5), (X[1], True, 4))):
            a = (t + 3 - 12 * n) % 24; ground.update(pit('big', x, y - 1)); px, f = pillar(x, y - 1, -2 + sag, a, L, NEAR, f_); front = over(front, px, clods('big', x, y, f_)); s = 1 if f_ else -1
            for i, (bx, b) in enumerate(((-4, 6), (3, 8), (0, 10), (-2, 13))): glow.update(flake(x + bx, -5 + b * .6, .35 * (i % 2 * 2 - 1) + .2 * s, -1.25, a - b, 9, 1.4, i * .3))
            for bx, b in ((-3 * s, 1), (4 * s, 3)): glow.update(wisp(x + bx, -5, a - b, 7, 1.1, s))
        behind = under(d, L, sag)
        return finish(over(king(fr, 1, t, L, sag, cape=tatters(fr, 1, t)), {} if d == 'up' else shoes(d, L, sag)), behind, front, glow, ground)
    walked(fr, t, L, range(-1, 9), (1.9, 1.6), behind, front, glow, ground); ash(fr, t, 3., ground)
    return finish(king(fr, 1, t, L, cape=tatters(fr, 1, t)), behind, front, glow, ground)
def ash(fr, t, w, ground):
    vx, vy = SPEED[fr.dir]; ground.update({p: c for p, c in ashway(fr, t, [(-9 if vx else 0, 6 if vx else -9 if vy > 0 else 9, w, 26)]).items() if p not in ground})
def walked(fr, t, L, ages, r, behind, front, glow, ground):   # a hand for every step, it burns under his foot, stays in the ground and is ash as soon as he has left it
    d = fr.dir; vx, vy = SPEED[d]; behind.update(under(d, L, 0, 3))
    for a in ages:
        for n, s in ((0, -1), (3, 1)):
            if (t - n) % 6 != a % 6: continue
            gx, gy = root(fr, a, s * 4, 4); gy += 1.5 * s * bool(vx); bears = 1 <= a <= 3; tone = MID if vx and s < 0 else NEAR
            if vy and (a > 3 if vy > 0 else a < 2):
                if -1 < a < 7: behind.update(over(behind, aglow(held('cup', gx, -L + 3, NEAR if a in (4, 1) else MID if a in (5, 0) else FAR, s > 0), -L - 3, t, n)))
                continue
            if abs(gx) > 26 or gy > 16: continue
            u = {-1: .2, 0: .75}.get(a, 1); wy = -L + 3 if bears else gy + 6 - (7 if a < 1 else L + 3) * u; px = arm((gx, gy + 6), (gx * (.55 if vx and bears else 1), wy), 0, 'cup' if bears else 'open', tone, s > 0, r)
            if bears: px = aglow(px, wy - 6, t, n)
            if a > 3: px = burnt(px, lambda i, j: j, wy - 11 + (gy + 3 - wy + 9) * ((a - 3) / 4.5), s + 3)
            if vy and bears and gy > 4: behind.update({p: c for p, c in shade(gx, gy).items() if p not in behind})
            back_ = vx and s < 0; (behind if back_ else front).update(over(sunk(px, round(gy)), clods('big' if a < 6 else 'small', gx, gy + 1, s > 0))); ground.update(pit('big' if a < 6 else 'small', gx, gy))
            if 3 <= a <= 8:
                for i in (0, 1): glow.update(flake(gx + (3, -3)[i], wy - 5 + a - 3, .3 * (i * 2 - 1), -1.3, (a - 3) if i else a - 4, 6, 1.2, i * .4 + n * .1))
def two(fr, t):
    d = fr.dir; L = 9; glow, ground, front, behind = {}, {}, {}, {}; vx, vy = SPEED[d]; cape = tatters(fr, 2, t); up = d == 'up'
    if fr.act == 'walk':
        walked(fr, t, L, range(-1, 9), (1.7, 1.3), behind, front, glow, ground); ash(fr, t, 4., ground)
        for n in range(3): glow.update(flake((-9, 6, -4)[n] - 4 * bool(vx), -7 - 3 * n, -vx * .5, -vy * .4 - .9, (t - 4 * n) % 12, 8, 1.3, n * .3))
        return finish(king(fr, 2, t, L, 0, cape=cape), behind, front, glow, ground)
    sag = (0, 0, 0, 0, 1, 1)[t % 6]
    P = [(-6, 5, 0, NEAR, False), (6, 4, 12, NEAR, True), (-13, 1, 6, MID, False), (13, 0, 18, MID, True)] if d != 'right' else [(-5, 6, 0, NEAR, False), (5, 4, 12, NEAR, True), (-13, 2, 6, MID, False), (12, 0, 18, MID, True)]
    for x, y, b, tone, f_ in sorted(P, key=lambda q: q[1]):
        a = (t + 3 - b) % 24; near = tone == NEAR; s = 1 if f_ else -1; y -= 4 * (up and near); px, f = pillar(x, y - 1, (-6 if near else -5) + sag, a, L, tone, f_, (1.7, 1.3) if near else (1.5, 1.15), 1.5, 'cup' if near else 'bear', 5, (4, 17), (9, 16)); px = over(px, clods('big' if near else 'small', x, y, f_)); ground.update(pit('big' if near else 'small', x, y - 1))
        if near and not up: front = over(front, px)
        else: behind = over(behind, px)
        for i, (bx, k) in enumerate(((-4, 6), (3, 9), (0, 13))): glow.update(flake(x + bx, -12 + k * .9, .4 * (i % 2 * 2 - 1) + .25 * s, -1.4, a - k, 9, 1.5, i * .3 + b * .1))
    for n, (x, b) in enumerate(((-11, 2), (10, 9), (-8, 16))): glow.update(flake(x, -5, .3 * (1 if x > 0 else -1), -1.5, (t - b) % N, 11, 1.8, n * .37))
    for n, (x, b) in enumerate(((-2, 0), (3, 8), (-4, 15))): glow.update(wisp(x, -8, (t - b) % N, 9, 1.3, 1 - n % 2 * 2))
    behind = over(under(d, L, sag), behind)
    return finish(over(king(fr, 2, t, L, sag, cape=cape), {} if up else shoes(d, L, sag)), behind, front, glow, ground)
FALL = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 4, 4, 4, 2, -1, -1, 0, 0, 0)       # the heap gives way under him, then the new ones push him up
RISE = (0, .1, .2, .45, .75, .95, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0)
def heap(t, view, m, sag=0, low=0, came=lambda n: 1, gone=lambda n: 0, spot=None):   # burnt bodies under him as one mass: dark ash, two of them have eyes, one place at a time is on fire
    seams = set(); side = view == 'side'; hp = dark(side, -12, 9, low)
    for n, (x, g, y) in enumerate(((-9, 3, -3), (9, 3, -2), (-17, 7, 4), (15, 8, 5), (-1, 12, 4))): px, e = husk(view, x, y + m(n) + round(low * (1, 1, .4, .4, .8)[n]), g, low // 2, n % 2 == 1 and not side, (1., .2, .2, 1., .2)[n]); px = {p: 'k' if c == 'p' and n not in (0, 3) else c for p, c in px.items()}; hp = over(hp, px); seams = (seams - set(px)) | e
    for x, g, hx, hy, n, tone in ((-12, 2, -14, -4, 0, NEAR), (13, 3, 11, -4, 1, MID), (-5, 8, -5, -5, 2, NEAR), (6, 9, 5 if not side else 6, -5 if not side else -9, 3, MID if not side else NEAR)):   # the hands that still hold him, and those that come when the heap gives way
        q = came(n); px = sunk(arm((x, g + 4), (x + (hx - x) * q, g + 4 + (hy + sag - g - 4) * q), 2 * (1 if x > 0 else -1), ('cup' if side and n == 3 else 'bear') if q > .9 else 'open', tone, x > 0, (1.5, 1.1)), g) if q else {}
        px = charred(px) if gone(n) is None else burnt(px, lambda i, j: j, gone(n), n) if gone(n) else px; hp = over(hp, px); seams -= set(px)
    if side: hp = over({(x, y): 'k' for x in range(-9, 7) for y in range(-17 + sag, -9)}, hp)
    X, Y, R, hot = spot; return cracks(hp, seams, lambda x, y: hot - (math.hypot((x - X) / R, (y - Y) / (R * .8))) ** 2, t, 4)
def three(fr, t):
    d = fr.dir; L = 12; glow, ground, front, behind = {}, {}, {}, {}; vx, vy = SPEED[d]; cape = tatters(fr, 3, t); up = d == 'up'; view = {'down': 'front', 'up': 'back', 'right': 'side'}[d]
    if fr.act == 'walk': return finish(*trodden(fr, t, L, view, cape))
    sag = FALL[t]; m = lambda n: 1 if (t + n * 5) % 24 in (3, 4, 5, 6) else 0; low = max(0, sag)
    came = lambda n: 1 if t < 14 else 0 if t < 16 else ease((t - 15 - n * .6) / 5); f = -22 + (t - 4) * 1.6; gone = lambda n: 0 if t >= 14 else None if n in (1, 2) else f + n + 6 if t >= 4 else 0
    spot = (curve([(0, -13), (6, -10), (12, 3), (17, 10), (21, 2), (24, -13)], t), curve([(0, 4), (6, 0), (12, 2), (17, 3), (24, 4)], t), 8 if not 13 <= t <= 16 else 10, 1.15 if t < 18 else .95)      # the fire wanders through the heap
    behind = heap(t, view, m, sag, low, came, gone, spot)
    front = {}
    for x, y, f_ in ((-17, 7, False), (15, 8, True), (-1, 12, False)): front = over(front, clods('big', x, y, f_))
    for x, y in ((-17, 6), (15, 7), (0, 11)): ground.update(pit('big', x, y))
    sx = 17; r = RISE[t]                               # the one who gets up: turned to him, thin, he leans in with his whole back
    if r:
        y = round(10 - 23 * (r if t > 4 else (0, 0, .08, .3, .66)[t])); reach = ease((t - 3) / 4); f = -42 + 48 * ease((t - 8) / 9) if t >= 8 else -99; hx, hy = (15 - 6 * reach, y + 2 - 15 * reach) if t > 4 else ((0, 0), (17, 4), (16, -3), (15, -9), (13, -13))[t]      # his hand comes first
        b = lean(bearer(sx + 2, 5, y, NEAR, 'side', (None, None), 0, True), -3 * reach, y - 6, y + 14)
        low_ = max(q[1] for q in b) if b else 5; foot_ = [(p, c) for p, c in b.items() if p[1] == low_ - 1]      # his trunk goes down into the heap, thinner where it leaves it
        for k in range(1, 6 - low_ + 1): b.update({(p[0] - k // 3, low_ + k - 1): 'k' if c == 'k' or n % 5 == k % 3 else {'y': 'b', 'b': 'n'}.get(c, c) if k > 3 else c for n, (p, c) in enumerate(sorted(foot_)) if n < len(foot_) - k // 2 or c == 'k' and n == len(foot_) - 1 - k // 2})
        a_ = over(limb([(sx + 1 - 3 * reach, y + 1), (sx - 1 - 4 * reach, y - 5 * reach), (hx, hy)], 1.5, 1.1, NEAR), hand('open', hx, hy, NEAR, True)); px = over(a_, b)
        px = sunk(px, 5); px = burnt(px, lambda i, j: j, f, 9, 3.4); front = over(px, front); 
        if t >= 8:
            for i in range(9):
                b_ = 8 + i; fy = -42 + 48 * ease((b_ - 8) / 9); q = flake(hx + 1 + i * 1., max(-36, fy), -2. - .35 * (i % 3), -.75 + .12 * (i % 4), t - b_, 9, 1.2, i * .21); (glow if i % 3 else ground).update(q)
    ground = {**litgrass({**clods('big', -17, 7), **clods('big', 15, 8, True), **clods('big', -1, 12)}, 6, 2), **ground}
    for i, (x, y, b) in enumerate(((-15, 0, 13), (13, 2, 14), (-6, 6, 15), (4, 5, 14), (-20, 3, 3), (-3, 8, 19))): glow.update(flake(x, y, .5 * (1 if x > 0 else -1), -1.5, (t - b) % N, 9, 1.6, i * .23))
    return finish(over(king(fr, 3, t, L, sag, cape=cape), {} if up else shoes(d, L, sag)), behind, front, glow, ground)
def trodden(fr, t, L, view, cape):                     # the heap goes with him as one slow mass: ahead a hand and a shoulder come up out of the grass into it, behind it breaks off, burns and is ash
    d = fr.dir; vx, vy = SPEED[d]; glow, ground, front, behind = {}, {}, {}, {}; m = lambda n: round(.9 * math.sin(2 * math.pi * (t / 12 + n * .37))); w = math.sin(2 * math.pi * t / 24)
    behind = heap(t, view, m, spot=(-14, 3 + 2 * w, 8, 1.1) if vx else (12 * w, 4, 7, 1.05))
    for x, y, f_ in ((-17, 7, False), (15, 8, True), (-1, 12, False)): ground.update(pit('big', x, y - 1)); front = over(front, clods('big', x, y, f_))
    for a, p, s in passed(t, ((0, -1), (3, 1))):       # ahead
        x, y = root(fr, a, 0, 6 + 2 * s, 5.4) if vx else root(fr, a, 9 * s, 6, 1.66)
        if up_(vy) or abs(x) > 26 or vx and x < 11 or not 3 < y <= 16: continue
        u = {1: .5, 2: .85}.get(a, 1) if vx else {0: .5}.get(a, 1); h = y + 5 - 13 * u; px = over(bust(view, x - 5 if vx else x - 4 * s, y + 7 - 8 * u, MID, 1, False), arm((x, y + 6), (x - 2 * bool(vx), h), 0, 'open', NEAR, s > 0, (1.7, 1.3))) if s < 0 and u > .8 else arm((x, y + 6), (x - 2 * bool(vx), h), 0, 'open', NEAR, s > 0, (1.7, 1.3)); px = over(sunk(px, round(y)), clods('big' if u > .6 else 'small', x, y, s > 0)); ground.update(pit('big' if u > .6 else 'small', x, y - 1))
        if vx or y < 5: behind = over(px, behind)
        else: front = over(front, px)
        glow.update(crumb(x + 5, y, .8, -2.2, a + 1, 6, y + 4, (vx * .6, vy * .6), s > 0))
    for a, p, s in passed(t, ((1, -1), (4, 1))):       # behind
        x, y = root(fr, a, 0, 6 + 2 * s, .2) if vx else root(fr, a, 11 * s, 6, 1.4)
        if vy > 0 or abs(x) > 25 or vx and x > -12 or not 3 < y <= 16: continue
        k = (a - 2) if vx else (a - 1); px, e = husk(view, x, y - 4 + 2 * k, round(y), 1, s > 0 and not vx, 1.); px = burnt(cracks(px, e, lambda i, j: .9, t, s), lambda i, j: j, y - 15 + k * 5, s + 3); px = over(px, clods('low', x, y, s > 0))
        if vx or y < 7: behind = over(px, behind)
        else: front = over(front, px)
    for n in range(6): b = (t - 2 * n) % 12; glow.update(flake((-14, -19, -10, -16, -21, -12)[n] if vx else (-14, 13, -18, 17, -11, 15)[n], (2, 4, -2)[n % 3], -vx * .35 + (0 if vx else .3 * (n % 2 * 2 - 1)), -1.1 - .12 * max(0, vy), b, 7, 1.4, n * .27))
    ground = {**ashway(fr, t, [(-12, 5, 2.4, 20), (-10, 10, 3.2, 22)] if vx else [(-14, 9, 3., 11), (14, 9, 3., 11), (0, 13, 4., 8)] if vy < 0 else []), **ground}; sag = (0, 1, 1)[t % 3] - 1
    return over(king(fr, 3, t, L, sag, cape=cape)), behind, front, glow, ground
def up_(vy): return vy < 0
