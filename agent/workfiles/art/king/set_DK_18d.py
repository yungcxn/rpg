# set_DK_18d.py: DK_18c, the buried carry him and are proud of it: hands, a litter, a wave of bodies that wades through the earth with him; one slips, the others catch him
from parts6_DK_18d import *
from parts_a import curve
NAME = 'the hands under his feet, carried'
LINE = 'The buried carry him through the earth. If one slips, all the others catch him, and he does not even look.'
LEVELS = ('two hands break out of the earth and bear his feet; crumbs jump and roll', 'four arms carry him and his long cape like a litter, and cold breath comes out of their graves', 'a whole crowd of the buried lifts him high; light falls up out of the grave, and when one slips the others shoot up and catch him')
FLOATS = True
LIFT = {1: 5, 2: 9, 3: 12}
FOLD_F = ((.3, .24, .3, .24, 'n'), (.12, .09, .12, .1, 'b'), (.2, .17, .05, .05, 'y'), (.52, .5, .06, .1, 'n'), (.8, .74, .12, .14, 'n'), (.28, .3, .03, .05, 'k'))
FOLD_B = ((.16, .1, .12, .12, 'n'), (.36, .32, .14, .14, 'n'), (.3, .25, .04, .05, 'b'), (.62, .6, .12, .13, 'n'), (.84, .84, .08, .1, 'n'))
FOLD_S = ((.3, .24, .16, .2, 'n'), (.12, .12, .1, .1, 'b'), (.7, .62, .14, .16, 'n'))
def king(fr, level, t, L, sag=0, dx=0, hop=0, tilt=0., cape=None, extra={}):    # him on his height: cloth, man, crown; dx: he leans over, tilt: what he stands on goes down to the right, hop: the crown lags
    d = fr.dir; m = {p: c for p, c in move(man_(fr, '18'), 0, -fr.bob).items() if p[1] < -2 or fr.act == 'walk'}; head_ = move(smokehead(fr), 0, -fr.bob)
    c = ringed(cape); b = over(m, c, head_) if d == 'up' else over(c, m) if d == 'right' else over(m, c, head_); b = {p: q for p, q in b.items() if p[1] > -16 + min(0, hop)}
    if tilt: b = {(x, y + (round(tilt * x) if y > -11 else 0)): c for (x, y), c in sorted(b.items(), key=lambda q: q[0][1])}
    b = lean(b, dx, -10, 0)
    if tilt: b = plugged(b)
    return move(over(b, move(crown(fr, level, t), round(dx), hop)), 0, sag - L)
def plugged(px):                                       # what a tilt tears open is black again
    o = dict(px)
    for x, y in {(x + i, y + j) for x, y in px for i, j in STEP} - set(px):
        if (x, y - 1) in px and (x, y + 1) in px or (x - 1, y) in px and (x + 1, y) in px: o[x, y] = 'k'
    return o
def dress(fr, level, t):
    if fr.dir == 'left': return turnq(dress(at(fr.act, 'right', t), level, t))
    return (one, two, three)[level - 1](fr, t)
def capes(fr, level, t, trim='p'):
    d = fr.dir; w = fr.act == 'walk'; s = hang(fr, t, 1.6, .6)
    K = {('down', 1): [(-10, -7, 6), (-6, -8, 7), (-3, -9, 8)], ('down', 2): [(-10, -7, 6), (-6, -9, 8), (-2, -10, 9)], ('down', 3): [(-10, -7, 6), (-6, -9, 8), (-3, -11, 10), (0, -16, 15)],
         ('right', 1): [(-10, -6, 0), (-6, -8, -1), (-1, -10, -3)], ('right', 2): [(-10, -6, 0), (-6, -9, -1), (-1, -12, -3)], ('right', 3): [(-10, -6, 0), (-5, -10, -1), (0, -17, -2)],
         ('up', 1): [(-11, -5, 4), (-6, -8, 7), (-1, -10, 9)], ('up', 2): [(-11, -5, 4), (-5, -10, 9), (3, -14, 13), (9, -18, 17)], ('up', 3): [(-11, -5, 4), (-6, -9, 8), (-3, -11, 10), (1, -17, 16)]}[d, level]
    f = {'down': FOLD_F, 'right': FOLD_S, 'up': FOLD_B}[d]; g = 1 if t % 8 > 3 else 0
    hem = {'down': tongues((.12, .2, 2), (.86, .18, 2)), 'right': tongues((.15, .25, 2), (.6, .3, 1)), 'up': tongues((.2, .2, 1 + g), (.52, .2, 2), (.84, .16, 2 - g))}[d]
    if level == 2 and d == 'up': hem = lambda u: 6 * math.sin(math.pi * min(1, max(0, (u - .08) / .84))) ** .8 - (1 if w else 0)
    side = (lambda v: -abs(s(v)) * .8 - (2.5 * v if w else 0)) if d == 'right' else s
    return cloth(K, f, side, hem, trim)
def shoes(d, L, sag, dx=0): return over(move(shoe(d, -7, -2), dx, sag - L), move(shoe(d, 2 if d != 'right' else 1, -2), dx, sag - L))
JUMP = ((-13, 3, -.9, -2.2, 10, 1), (12, 3, .8, -2.7, 11, 1), (0, 5, .3, -1.7, 11, 0), (-8, 5, -.4, -1.2, 5, 0), (9, 5, .7, -1., 7, 0))
def one(fr, t):                                        # two hands: they sink under his weight, then heave him up
    d = fr.dir; L = 5; glow, ground, front, behind = {}, {}, {}, {}; vx, vy = SPEED[d]
    if fr.act == 'idle':
        sag = (0, 0, 0, 0, 0, 1, 1, 2, 3, 3, 3, 0, -2, -3, -3, -2, -2, -1, -1, 0, 0, 0, 0, 0)[t]
        X = (-6, 6) if d != 'right' else (-5, 5)
        for x, f, y in ((X[0], False, 5), (X[1], True, 4)):
            shake = (t % 2) * (6 <= t <= 10) * (1 if f else -1); ground.update(pit('big', x, y - 1)); front = over(front, sunk(arm((x + (1 if f else -1), y + 6), (x + shake, -2 + sag), 0, 'cup', NEAR, f, (1.9, 1.6)), y - 1), clods('big', x, y, f))
        behind = under(d, L, sag)
        for n, (x, y, vx, vy, b, big_) in enumerate(JUMP): glow.update(crumb(x, y, vx, vy, t - b, 11, 9 + n % 2, big=big_))
        return finish(over(king(fr, 1, t, L, sag, cape=capes(fr, 1, t)), {} if d == 'up' else shoes(d, L, sag)), behind, front, glow, ground)
    behind = under(d, L, 0, 3, True)
    for a, n, s in passed(t, ((0, -1), (3, 1))):       # a hand for every step: it breaks out before the foot comes down, bears it, and stays behind
        gx, gy = root(fr, a, s * 4, 4); gy += 1.5 * s * (d == 'right')
        if not -29 < gx < 28 or gy > 16: continue
        if vy and (a > 3 if vy > 0 else a < 2):        # its arm is behind him: only the palm is seen, darker the longer
            if -1 < a < 7: behind = over(behind, held('cup', gx, -L + 3, NEAR if a in (4, 1) else MID if a in (5, 0) else FAR, s > 0))
            continue
        bears = 1 <= a <= 3; u = {-1: .2, 0: .75, 4: .7, 5: .4, 6: .1}.get(a, 1); back_ = d == 'right' and s < 0; e = clods('big' if u > .6 else 'small', gx, gy + 1, s > 0)
        px = sunk(arm((gx, gy + 6), (gx * (.55 if vx else 1), -L + 3) if bears else (gx, gy + 6 - 7 * u), 0, 'cup' if bears else 'open', MID if d == 'right' and s < 0 else NEAR, s > 0, (1.9, 1.6)), round(gy))
        ground.update(pit('big' if u > .6 else 'small', gx, gy)); (behind if back_ else front).update(over(px, e))
        if vy and bears and gy > 4: behind = over(shade(gx, gy), behind)
        if a < 5:
            for i, (cx, cv, cy) in enumerate(((-6, -.8, -2.2), (6, .9, -1.6))): glow.update(crumb(gx + cx, gy, cv, cy, a + 1, 7, gy + 4, (0, 0), i == (s > 0)))
    return finish(king(fr, 1, t, L, cape=capes(fr, 1, t)), behind, front, glow, ground)
def passed(t, slots, lap=6):                           # who carries him in turn: slots (his step, more..) -> (age in steps, slot): -1 the grass lifts, 1 to 3 he bears, 6 he is gone
    return [(a, *q) for q in slots for a in range(-1, 7) if (t - q[0]) % lap == a % lap]
def root(fr, a, x, y, mid=2):                          # where he stands in the grass: that goes by under the king as fast as he walks
    vx, vy = SPEED[fr.dir]; return x * (not vx) - vx * (a - mid), y - vy * (a - mid)
def two_walk(fr, t):                                   # the litter goes from hand to hand: who let go sinks back into the earth, the next one is up before
    d = fr.dir; L = 9; glow, ground, front, behind = {}, {}, {}, {}; vx, vy = SPEED[d]; sag = 0; drag = (vx * .45, vy * .3)
    if vx:
        low = lambda x: curve([(-33, 2), (-27, 0), (-20, 2), (-15, 2), (-9, -3), (-5, -6), (9, -6), (13, -4), (20, 1), (30, 9)], x); near = []; hands = []
        for j in range(4):
            x = (16 * j - vx * t + 34) % 64 - 34; env = ease((27 - x) / 11) * ease((x + 33) / 6)
            if env > 0: hands.append((j % 2, x, env))
        for n, x, env in sorted(hands):
            g = 6 if n else 3; hx = x * .88; hy = low(hx) if -29 < x < 12 else g + 6 - (g + 6 - low(hx)) * env * .85; near += [hx]; kind = 'open' if not -29 < x < 12 else 'cup' if hx > -8 else 'bear'
            px = over(sunk(arm((x, g + 6), (hx, hy), -1, kind, NEAR if n else MID, hx > -8 and n, (1.8, 1.35)), g - 1), clods('big' if env > .7 and n else 'small', x, g, n)); ground.update(pit('big' if env > .7 and n else 'small', x, g - 1))
            if n: front = over(front, px)
            else: behind = over(behind, px)
            if -4 < x <= 2: glow.update(breath(x, g - 3, 3, 9, .9, -1, drag))
            if x > 8: glow.update(crumb(x + 5, g, .8, -2.2, (27 - x) / vx, 7, g + 4, (vx, 0), n))
        w = lambda x: .8 * math.sin(2 * math.pi * (t / 6 + x / 22)); reach_ = lambda x: min([abs(x - h) for h in near if h < 0] + [9])
        top = [(-32, 1 + w(-32)), (-28, -6), (-24, -7), (-17, -12 + w(-17)), (-11, -17 + w(-11) * .5), (-6, -19), (-3, -19)]; hem = [(x, low(x) - 3 + min(2, reach_(x) * .3)) for x in range(-32, -4, 2)] + [(-3, -6)]
        train = ringed(drape(top, hem, 'bnnkkknnkkknkk', -31, -3)); behind = over({(x, y): 'k' for y in range(-L - 2, 4) for x in range(-9 + max(0, y), 6 - max(0, y + 2))}, behind)
        ground = {**furrow(fr, t, [(-14, 6, 2.4, 18), (-8, 3, 2., 22)]), **ground}
        return finish(over(train, king(fr, 2, t, L, cape=capes(fr, 2, t))), behind, front, glow, ground)
    up = d == 'up'; hold = {-1: 1, 0: 1, 5: 0}; h = []; slots = ((0, -6, -L + 3, 4, 'cup'), (3, 6, -L + 3, 4, 'cup'), (2, -17 if up else -20, 3 if up else 0, 9 if up else 6, 'bear'), (5, 16 if up else 19, 3 if up else 1, 9 if up else 6, 'bear')); mid = 2.6 if up else 1.9
    lift_ = lambda p: (0, 0, 0, 0, 1, 2)[(t - p) % 6]; h = [slots[2][2] + lift_(2 + up), slots[3][2] + lift_(5 + up)]
    for a, p, x, y, y0, kind in sorted(passed(t, slots), key=lambda q: root(fr, q[0], 0, q[4], mid)[1]):
        gx, gy = root(fr, a, x, y0, mid); u = {-1: .1, 0: .7, 4: .6, 5: .2, 6: 0}.get(a, 1); bears = 1 <= a <= 3; s = 1 if x > 0 else -1; cup = kind == 'cup'
        if cup and vy and (a > 3 if vy > 0 else a < 4):
            if not up and -1 < a < 7: behind = over(behind, held('cup', x, y, NEAR if a == 4 else MID if a == 5 else FAR, s > 0))
            continue
        if gy > 16 or not u: continue
        px = sunk(arm((gx + s, gy + 6), (x, y) if bears else (gx, gy + 6 - 7 * u), s * (0 if cup else 2), kind if bears else 'open', NEAR, s > 0, (1.8, 1.4) if cup else (1.7, 1.25)), round(gy)); back_ = gy < (6 if up and cup else y + 1); e = clods('big' if cup and u > .6 else 'small', gx, gy + 1, s > 0)
        ground.update(pit('big' if cup and u > .6 else 'small', gx, gy))
        if back_: behind = over(behind, px, e)
        else: front = over(front, px, e)
        if a <= 3: glow.update(crumb(gx + 5 * s, gy, .8 * s, -2.2, a + 1, 6, gy + 4, (0, vy * .8), cup))
        if not cup and 1 <= a <= 4: glow.update(breath(gx + s * 7, gy - 3, (a - 1) * 2, 9, .6, s))
    if not up:
        wing = two_wing(fr, t, h, L); body = over(ringed({(x, y): 'k' if abs(x + .5) < 7 and y > -8 else c for (x, y), c in wing.items()}), king(fr, 2, t, L, cape=capes(fr, 2, t))); behind = over(under(d, L, 0, 4), behind)
    else:
        cp = {(x, y + (round(lift(x, h)) if y > -9 else 0)): c for (x, y), c in capes(fr, 2, t).items()}; body = king(fr, 2, t, L, cape=cp)
    ground = {**furrow(fr, t, [(x, 12, 2.4, 16) for x in (slots[2][1], slots[3][1]) if up] + [(0, 6 if up else -4, 3.4, 22)]), **ground}
    return finish(body, behind, front, glow, ground)
def lift(x, h): return (h[0] - 3) * min(1, max(0, (-x - 9) / 6)) + (h[1] - 3) * min(1, max(0, (x - 9) / 6))   # the corner nobody holds for a step hangs lower
def two_wing(fr, t, h, L):                             # his cape from the front, held up at both corners
    s_ = hang(fr, t, 1., .4); g = 1 if t % 8 > 3 else 0; lift = lambda u: h[0] if u < .5 else h[1]
    wing = cloth([(-10, -6, 5), (-6, -10, 9), (0, -16, 15), (5, -20, 19), (8, -22, 21)], ((.05, .08, .06, .07, 'n'), (.2, .2, .1, .08, 'n'), (.26, .27, .03, .03, 'b'), (.34, .36, .05, .05, 'n'), (.68, .66, .05, .05, 'n'), (.8, .8, .1, .08, 'n'), (.93, .92, .04, .05, 'n')), s_,
        lambda u: round(lift(u) - 3 - (8 - L)) * max(0, 1 - min(u, 1 - u) / .2) + (5 + g) * math.sin(math.pi * min(1, max(0, (u - .1) / .8))) ** .7 - 2)
    return move(wing, 0, -L)
def two(fr, t):                                        # the litter: two arms bear him, two his cape; a heave runs through it from the far end to him, each grave breathes out as it strains
    if fr.act == 'walk': return two_walk(fr, t)
    d = fr.dir; L = 9; glow, ground, front, behind = {}, {}, {}, {}; walk = fr.act == 'walk'; vx, vy = SPEED[d]; drag = (vx * .45, vy * .3) if walk else (0, 0)
    up_ = lambda n: keyed(t, (3 + 3 * n, 0), (6 + 3 * n, 1), (8 + 3 * n, 1), (13 + 3 * n, 0)) if not walk else .5 + .5 * math.sin(2 * math.pi * (t / 6 - n * .3))
    sag = round(-2 * up_(2)) if not walk else 0; stride = lambda n: math.sin(2 * math.pi * (t / 6 + n * .5)) if walk else 0
    if d == 'up': A = [(-16, 9, -16, 3, 0, -1), (15, 9, 15, 3, 1, 1)]
    elif d == 'down': A = [(-21, 6, -20, 0, 0, -1), (20, 8, 19, 1, 1, 1)]
    else: A = [(-28, 5, -27, 0, 0, -1), (-15, 9, -15, 2, 1, 1)]
    h = [y1 - (3 if not walk else 2) * up_(n) for (_, _, _, y1, n, _) in A]
    for n, x, f, y in ((0, -6, False, 4), (1, 6, True, 5)) if d != 'right' else ((0, 5, True, 2), (1, -3, False, 5)):
        y -= d == 'up' and 4; gx = x + (stride(n) * 1.5 if d == 'right' else 0); ground.update(pit('big', gx, y - 1)); px = over(sunk(arm((gx + (1 if f else -1), y + 6), (x, -L + (6 if d == 'down' else 3) + sag), 2 if f else -2, 'cup', MID if d == 'right' and not n else NEAR, f, (1.8, 1.4)), y - 1), clods('big' if d != 'right' or n else 'small', gx, y, f)); front = over(front, px)
    if d == 'up': behind, front = front, {}
    for (x0, y0, x1, y1, n, s), hy in zip(A, h):
        gx = x0 + stride(n) * 1.5 * (d == 'right'); ground.update(pit('small', gx, y0 - 1)); front = over(front, sunk(arm((gx, y0 + 5), (x1, hy), s * 2.5, 'bear', NEAR, s > 0, (1.6, 1.15)), y0 - 1), clods('small', gx, y0, s > 0))
        for lap in (0, N):
            a = t + lap - (6 + 3 * n)
            if not walk: glow.update(breath(x0 + s * 4, y0 - 3, a, 10, 1.2, s))
        if walk: glow.update(breath(x0 + s * 3, y0 - 3, (t + n * 6) % 12, 9, .9, -1 if vx else s, drag))
    if not walk: glow.update(breath(9, 1, t - 13, 9, 1.2, 1))
    cp = capes(fr, 2, t)
    if d == 'up': train = {}
    elif d == 'down':                                  # from the front it falls to both sides behind him, two hands hold up its corners, between them it hangs through and is open on its black inside
        s_ = hang(fr, t, 1.6, .6); g = 1 if t % 8 > 3 else 0; lift = lambda u: h[0] if u < .5 else h[1]
        wing = cloth([(-10, -6, 5), (-6, -10, 9), (0, -16, 15), (5, -20, 19), (8, -22, 21)], ((.05, .08, .06, .07, 'n'), (.2, .2, .1, .08, 'n'), (.26, .27, .03, .03, 'b'), (.34, .36, .05, .05, 'n'), (.68, .66, .05, .05, 'n'), (.8, .8, .1, .08, 'n'), (.93, .92, .04, .05, 'n')), s_,
            lambda u: round(lift(u) - 3 - (8 - L)) * max(0, 1 - min(u, 1 - u) / .2) + (5 + g) * math.sin(math.pi * min(1, max(0, (u - .1) / .8))) ** .7 - 2)
        train = ringed({(x, y): 'k' if abs(x + .5) < 7 and y > -8 else c for (x, y), c in move(wing, 0, sag - L).items()})
    else:
        w = lambda x, amp=1.: amp * math.sin(2 * math.pi * (t / (6 if walk else 24) + x / 22)); e = 1.3 if walk else .5; b = 9
        top = [(-32, h[0] + 1 + w(-32, e)), (-28, h[0] - 6), (-24, h[0] - 7), (-17, -12 + w(-17, e) + sag * .5), (-11, -17 + w(-11, e * .5) + sag), (-6, -19 + sag), (-3, -19 + sag)]      # one sweep of cloth from his shoulders down to the far hand, the near one holds up the middle of its hem
        low = [(-32, h[0] + 5 + w(-31, e)), (-28, h[0] - 3), (-24, h[0] - 1), (-20, 2 + w(-20, e)), (-15, h[1] - 3), (-10, 1 + w(-10, e)), (-5, -3 + sag), (-3, -6 + sag)]
        train = ringed(drape(top, low, 'bnnkkknnkkknkk', -31, -3))
    if d == 'right': behind = over(behind, under(d, L, sag, 2))
    k = king(fr, 2, t, L, sag, cape=cp); body = over(train, k, shoes(d, L, sag) if not walk else {})
    if walk: ground = {**furrow(fr, t, [(x0, y0, 2.4, 16) for x0, y0, *_ in A] + [(0, 4, 3.4, 22)]), **ground}
    for n, (x, y, vx_, vy_, b, big_) in enumerate(((-20, 9, -.6, -1.6, 7, 0) if d != 'down' else (-21, 6, -.6, -1.8, 5, 1), (-7, 5, -.7, -2., 11, 1), (10, 5, .8, -2.3, 13, 1))):
        a = (t - b) % N if not walk else (t - b) % 12; glow.update(crumb(x, y, vx_, vy_, a, 9, y + 5, (vx * .8, vy * .6) if walk else (0, 0), big_))
    return finish(body, behind, front, glow, ground)
def bearer(x, gy, y, tone, view, hands, nod=0, flip=False, kinds=('bear', 'bear'), bend=4):   # a buried one to the waist: gy the grass he stands in, y the row of his shoulders, hands the two wrists (None: hidden); bend: how far the elbows go out
    b = bust(view, x, y, tone, nod, flip); a = {}
    for n, (h, s) in enumerate(zip(hands, (-1, 1))):
        if h is None: continue
        sh = (x + s * (5 if view != 'side' else 2) - 2 * (view == 'side'), y + 1); hx, hy = h; e = ((sh[0] + hx) / 2 + s * min(bend, max(0., 10 - math.hypot(hx - sh[0], hy - sh[1]) * .5)), (sh[1] + hy) / 2 + 1.5)
        a = over(a, limb([sh, e, (hx, hy)], 1.4, 1.05, tone), hand(kinds[n], hx, hy, tone, s > 0))
    return sunk(over(b, a) if view != 'front' else over(a, b), gy)
SAG = (0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 4, 8, 8, 3, -1, -2, -2, -1, -1, 0, 0, 0, 0, 0)
DX = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 4, 4, 1, -1, -1, 0, 0, 0, 0, 0, 0, 0, 0)
TILT = (0, 0, 0, 0, 0, 0, 0, 0, 0, .06, .18, .26, .22, .05, -.07, -.05, 0, 0, 0, 0, 0, 0, 0, 0)
HOP = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, -1, -1, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
SLIP = (0, 0, 0, 0, 0, 0, 0, .1, .2, .5, 1, 1, 1, 1, 1, 1, .9, .75, .5, .25, .1, 0, 0, 0)          # the one that fails: 0 he bears, 1 he lies
CATCH = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, .35, .8, 1, 1, 1, 1, 1, .95, .8, .55, .3, .1, 0)        # the arms that shoot up for him
LIP = {**clods('low', -19, 3), **clods('low', 19, 3), **clods('big', -12, 7), **clods('big', 12, 7, True), **clods('big', 0, 12)}
def lit3(low, *a, **k): return underlit(bearer(*a, **k), low - 2)
def newcomers(fr, t, far, tone=NEAR):                  # at 3 the crowd wades: ahead a hand breaks out of the grass and is taken in, behind one lets go and goes under; -> [(behind the crowd?, px)], pits
    vx, vy = SPEED[fr.dir]; o = []; pits = {}
    for a, p, s in passed(t, ((0, -1), (3, 1))):
        for ahead in (True, False):
            if vx: x, y = root(fr, a, 0, 5 + 3 * s, 5.6 if ahead else .2); gone = x < 13 if ahead else x > -14
            else:
                x, y = root(fr, a, s * (far - (0 if ahead else 2)), 6, 1.66 if ahead else 2.4); gone = False
                if (vy > 0) != ahead or not 4 < y <= 16: continue
            u = ({1: .55} if vx else {0: .6}).get(a, 1) if ahead else ({4: .8, 5: .4} if vx else {3: .85, 4: .45}).get(a, 1)
            if abs(x) > 26 or gone: continue
            h = y + 5 - 13 * u; px = over(sunk(arm((x, y + 6), (x + (2 if ahead else -2) * (vx > 0), h), 0, 'open', tone if s > 0 or vy else MID, (x < 0) == ahead, (1.7, 1.3)), round(y)), clods('big' if u > .5 else 'small', x, y, s > 0)); pits.update(pit('big' if u > .5 else 'small', x, y - 1)); o.append((bool(vx) or y < 7, px))
    return o, pits
def three(fr, t):
    d = fr.dir; L = 12; glow, ground, front, behind = {}, {}, {}, {}; view = {'down': 'front', 'up': 'back', 'right': 'side'}[d]; walk = fr.act == 'walk'; side = d == 'right'; vx, vy = SPEED[d]
    sag, dx, tilt, hop, slip, catch_ = (SAG[t], DX[t], TILT[t], HOP[t], SLIP[t], CATCH[t]) if not walk else (0, 0, 0, 0, 0, 0)
    if walk: sag = (0, 1, 1, 0, 1, 1)[t % 6] - 1
    m = lambda n: (1 if (t + n * 5) % 24 in (3, 4, 5, 6) else 0) if not walk else round(1.4 * math.sin(2 * math.pi * (t / 6 + n * .37)))
    sx = lambda n: round(1.4 * math.cos(2 * math.pi * (t / 6 + n * .37))) if walk and side else 0
    wade = lambda n: (0, 0, 0, 1, 4, 3)[(t + (0, 3, 2)[n - 3] ) % 6] if walk else 0      # walking they let go in turn, two always hold
    hem = lambda x: sag + tilt * x                      # every hand goes with the cloth it holds
    strain = -1 if t in (13, 14, 15) and not walk else 0
    far = 17 if side else 19
    for n, x, s in ((1, -far, -1), (2, far, 1)):
        c = catch_ if s > 0 else 0; y = -1 + m(n) - 3 * c + 2 * strain * (s < 0); ground.update(pit('small', x, 2)); behind = over(behind, rimmed(bearer(x + sx(n), 3, y, FAR, view, (None, (x + 5, -8 + hem(x + 5))) if s < 0 else ((x - 6 - 2 * c, (-7 - 2 * c + hem(x - 6))), None) if not side else ((x - 4, -5 + 0), None), 0)), clods('low', x, 3))
    behind = over(behind, dark(side, -13, 6))
    for n, x, s in ((3, -12, -1), (4, 12, 1)):
        q = slip if s > 0 else 0; shake = (t % 2) * (0 < q < .6 and t < 12); y = 2 + (m(n) * (q == 0) if not walk else wade(n)) + 5 * q + strain * (s < 0); free = wade(n) > 2
        wrist = (x + s * 5 + 3 * q + shake, -6 + hem(x + s * 5) + 9 * q) if not side else (x + (1 if s < 0 else -5) + 6 * q, -6 + hem(x) + 9 * q)
        if free: wrist = (wrist[0] + (2 * s if not side else 3), wrist[1] + 4)
        front = over(front, (lit3 if q < .3 else lambda low, *a, **k: bearer(*a, **k))(7, x + sx(n) * (not walk) + shake, 7, y, NEAR if q < .3 else FAR, view, (wrist, None) if s < 0 and not side else (None, wrist), round(2 * q), kinds=('bear', 'open' if q > .3 or free else 'bear') if not free or s > 0 else ('open', 'open')), clods('big', x, 7, s > 0))
    if catch_:                                         # one great hand comes up between them, the light of the grave on it, and has him; a second one behind it holds the corner of his cape
        c = ease((t - 10) / 2.6) if t < 14 else ease(catch_); sx_ = 5 if side else 9; hy = 11 + (-4 + hem(sx_) - 11) * c
        front = over(front, sunk(arm((20 if not side else 17, 9), (16 - 2 * c, 10 + (-8 + hem(14) - 10) * c), 3, 'bear', MID, True, (1.4, 1.1)), 5))
        px = arm((sx_ + 3, 15), (sx_, hy), 2.5, 'open' if c < .5 else 'cup', NEAR, True, (2.6, 1.9)); px = {p: {'n': 'b', 'b': 'y', 'y': 'W'}.get(q, q) if p[1] < hy + 4 else q for p, q in px.items()}; px = {**{(x + i, y + j): 'k' for x, y in px for i in (-1, 0, 1) for j in (0, 1)}, **px}
        front = over(front, sunk(px, 9), clods('big', sx_ + 2, 9))
    nod = 1 if t in (11, 12) and not walk else 0
    front = over(front, lit3(12, sx(5) * (not walk), 12, 9 + (m(5) if not walk else wade(5) // 2) + strain, NEAR, view, ((-5, -5 + hem(-5)), (5, -5 + hem(5))) if not side else ((-6, -5 + sag), (3, -5 + sag)), nod, bend=5), clods('big', 0, 12))
    if side: behind = over({(x, y): 'k' for x in range(-9, 7) for y in range(-17 + sag, -9)}, behind)
    if side: front = over(sunk(arm((9, 8), (5, -9 + sag), 1, 'cup', NEAR, True, (1.6, 1.3)), 6), front)      # from the side his front foot has a palm of its own
    ground = {**litgrass(LIP, 2), **ground}
    if walk: ground = {**ground, **furrow(fr, t, [(-20, 4, 2.4, 14), (20, 4, 2.4, 14), (0, 9, 6., 20)] if not side else [(-14, 4, 1.6, 16), (-10, 8, 2.6, 20), (-6, 13, 2.6, 26)])}
    if not walk:
        for n, (x, y, vx_, vy_, b, big_) in enumerate(((14, 5, 1., -2.2, 11, 1), (20, 4, .9, -3., 12, 1), (7, 10, .5, -2.4, 12, 0), (-15, 6, -.8, -2., 13, 1), (-6, 11, -.5, -1.5, 13, 0), (-20, 3, -.6, -1.2, 3, 0))): glow.update(crumb(x, y, vx_, vy_, t - b, 11, min(18, y + 8), big=big_))
        for x, y, b, s in ((-17, 0, 15, -1), (20, -2, 14, 1), (-8, 7, 0, -1)): glow.update(breath(x, y, (t - b) % N, 9, 1.3, s))
    else:
        for n in range(4): glow.update(crumb((-16, 14, 5, -5)[n] + (6 if side else 0), (6, 5, 11, 11)[n], (-.7, .8, .4, -.5)[n] + (.6 if side else 0), -2. - .3 * (n % 2), (t - 3 * n) % 12, 8, 14 + n % 3, (vx * .7, vy * .5), n % 2 == 0))
        for n, (x, y) in enumerate(((-18, 0), (17, 0))): glow.update(breath(x, y, (t - 6 * n) % 12, 9, 1., -1 if side else (-1, 1)[n], (vx * .5, vy * .3)))
    if walk:
        new, pits = newcomers(fr, t, 20); ground = {**ground, **pits}
        for b, px in new:
            if b: behind = over(px, behind)
            else: front = over(front, px)
    k = king(fr, 3, t, L, sag, dx, hop, tilt, capes(fr, 3, t, 'py'))
    return finish(over(k, shoes(d, L, sag, 0) if d != 'up' and not walk else {}), behind, front, glow, ground)
