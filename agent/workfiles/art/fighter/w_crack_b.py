# w_crack_b.py: b) Not Yet in motion. his blow puts a line through a foe: the picture slides along it and closes, the foe stays two px wrong and
# walks on; when he closes his fist all lines give at once. held, the picture itself is cut along his way and slides apart with all of them
from w_crack_play import *
def side(L, x, y): g, X, Y = L; return -(x - X) * math.sin(math.radians(g)) + (y - Y) * math.cos(math.radians(g))
def lined(f):                                        # how he looks who is cut and does not know it: above each line two px beside himself, a hair of night between, a glint runs along it now and then
    px = dict(type(f).cell(f).px); t = f.c.t
    for n, L in enumerate(f.lines):
        o, s = math.cos(math.radians(L[0])), math.sin(math.radians(L[0])); d = (1, -1, .5, -.5, .6)[n % 5] * f.wide; dx, dy = round(o * d), round(s * d); low = {q: v for q, v in px.items() if side(L, *q) >= 0}; up = {(x + dx, y + dy): v for (x, y), v in px.items() if side(L, x, y) < 0}; new = {**low, **up}; run = (t * 1.6 + n * 17) % 52 - 14
        for (x, y) in list(new):
            z = side(L, x, y); u = (x - L[1]) * o + (y - L[2]) * s
            if -1 <= z < (1 if f.wide < 3 else 1.8): new[x, y] = 'W' if abs(u - run) < 3 or f.hot else 'k'
        px = new
    return Cell(px, True)
class Lines:
    """the foes with lines in them: cut(f, ang, high) puts one more in: the picture round him slides k px along it at once, stands so for a beat, closes"""
    def __init__(s, c, me): s.c, s.me, s.q = c, me, []; on(c, s.draw)
    def cut(s, f, ang, high, k=8, hold=9):
        if not hasattr(f, 'lines'): f.lines, f.wide, f.hot = [], 2, False; f.cell = lambda: lined(f)
        s.q.append((f, f.x, f.y, Slip(ang, 27 if f.big else 22, high, s.c.t % 50 + 1, 32 if f.big else 24, 24 if f.big else 16), s.c.t, k, hold, len(f.lines))); f.lines.append((ang, 0, -high)); f.hits += 1
        s.me.bits.spray(f.x, f.y - high, f.y, 6, ang if s.me.f > 0 else ang + 180, 40, 2.6, .8, .3)
        q = f.way; f.way = None; s.c.go(s.stand(f, q, hold)); return f
    def stand(s, f, way, n): f.held_ = True; yield from wait(n); f.held_ = False; f.way = way
    def draw(s, a, t):
        s.q = [q for q in s.q if t - q[4] < q[6] + 7]
        for f, x, y, S, t0, k, hold, n in s.q:
            u = t - t0; z = k * (.7 if u == 0 else 1 if u <= hold else 1 - ease((u - hold) / 6))
            if z < 1 or f.hidden: continue
            S.draw(a, s.c, x, y, z, t); o, v = math.cos(math.radians(S.ang)), math.sin(math.radians(S.ang))
            if u < 4: w = S.L * (1, 1.5, 1.7, 1.8)[u]; e = S.L * (0, .4, 1.1, 1.6)[u]; [seam(a, s.c, [(x + o * e * d, y - S.high + v * e * d), (x + o * w * d, y - S.high + v * w * d)]) for d in (-1, 1)]; spot(a, s.c, x + o * w * (1 - .3 * u), y - S.high + v * w * (1 - .3 * u), 4 - u // 2)
def fist(me, n=6, back=False): return me.play(Key(P['guard'].but(sink=0, lean=-.05, near=(5, -11), far=(9, -9), hands='palm'), n, how='both'))       # his open hand before his ribs, then it shuts
SHUTS = P['guard'].but(sink=1, lean=.2, near=(8, -5), far=(-5, -5), feet=((-5, 0), (4, 0)))
def rule():
    c = Air(seed=5); me = him(c, 84, 2); X = Lines(c, me); f = crab(c, 144, GY + 11, lambda: (20, GY + 11), 1.1)
    def play():
        keys.say('heavy: he shuts his fist'); yield from me.stand(5); keys.tap('heavy'); yield from fist(me, 6); yield from me.play(Key(SHUTS, 2, how='snap')); me.gust = (.8, .4); keys.say('no line in it: nothing'); yield from me.keep(7); yield from me.play(Key(P['guard'], 4))
        while f.x > me.x + 33: yield
        keys.stick(1, 1); keys.tap('light'); keys.say('light: a line through it'); chop = P['cross'].but(near=(12, -5), hands='palm')
        yield from blow(me, P['wind'].but(near=(-6, -16)), 5, chop, 3, 0, lambda x, y: X.cut(f, 24, 8), 10, 'n'); keys.stick(); keys.say('it walks on. it does not know'); yield from me.play(Key(P['guard'], 5)); yield from me.settle(5)
        while f.x > 64: yield
        keys.tap('heavy'); keys.say('his fist shuts: now it knows'); yield from fist(me, 6); yield from me.play(Key(SHUTS, 2, how='snap')); me.gust = (1.2, .8); me.flare = .4; freeze_(f); f.wide = 4; f.hot = True; yield from me.keep(7); f.hot = False; c.shake(5); L = f.lines; me.bits.spray(f.x, f.y - 8, f.y, 9, -90, 160, 2, 1.3, .5); drop(c, f, 8, (24, 6, 160), .9); yield from me.keep(6); me.flare = 0; yield from me.settle(8); yield from me.stand(60)
    return c.film(play(), n=130)
def freeze_(f): f.grip = True; f.way = None; f.cell = lambda q=type(f).cell(f): Cell(two(q.px, f), True)
def two(px, f):                                      # the last still beat: both halves apart along the first line, light in it
    L = f.lines[0]; o, s = math.cos(math.radians(L[0])), math.sin(math.radians(L[0])); d = f.wide; out = {}
    for (x, y), v in px.items():
        z = side(L, x, y); e = 'W' if f.hot and abs(z) < 1 else v; out[(x + round(o * d / 2 + s * d * .3), y + round(s * d / 2 - o * d * .3)) if z < 0 else (x - round(o * d / 2), y - round(s * d / 2) + 1)] = e
    return ink(out)
class drop:
    """he falls apart: the half that stands folds on its legs, the other slides off, turns and lies; the round of each cut is night with a star in it"""
    def __init__(s, c, f, h, to, push=1.0, at=None, wait_=0, lie=999):
        s.lie = lie
        f.cell = lambda q=type(f): q.cell(f); f.__dict__.pop('cell'); f.stunned = 0; low, up = halves(f, -h, 2.4 if f.big else 1.9); f.hidden = True; s.low, s.up = ({(u - min(p)[0] - (max(p)[0] - min(p)[0]) // 2, v): k for (u, v), k in p.items()} for p in (low, up)); s.up = {(u, v + h): k for (u, v), k in s.up.items()}
        s.c, s.t0, s.x, s.y, s.h, s.to, s.big, s.wait, s.at = c, c.t, f.x, f.y, h, to, f.big, wait_, at or ((5, 5), (-7, -4)); s.n = 13 if f.big else 10; on(c, s.draw)
    def draw(s, a, t):
        u = t - s.t0 - s.wait; dx, dy, deg = s.to
        if u > s.lie: n = (u - s.lie) / 10; s.low, s.up = ({q: v for q, v in p.items() if hash_(*q, 7) > n} for p in (s.low, s.up))
        if len(s.low) < 9 or len(s.up) < 9: s.c.front.remove(s.draw); return
        (lx, ly), (ux, uy) = s.at; k = max(0, min(1, u / s.n)); e = k * k * .6 + k * .4
        if u == s.n: s.c.thud(s.x + dx, s.y + dy, .7 if s.big else .45); b = getattr(s.c.me, 'bits', None); b.spray(s.x + dx, s.y + dy - 4, s.y + dy, 7, -90, 160, 1.7, 1.1, .8)
        hop = (math.sin(k * math.pi) * (9 if s.big else 7)) + (1.6 * (u - s.n) * (5 - u + s.n) / 6 if s.n < u < s.n + 5 else 0); sink = 0 if u < 3 else 1 if u < 6 else 2; low = {(x, min(y, -sink) if y > -3 else y): v for (x, y), v in s.low.items()} if sink else s.low; w = math.sin(u * 1.1) * 2 * max(0, 1 - u / 12) if u > 0 else 0
        parts = [(s.y + ly * (1 - k), lambda: blit(a, s.c, low, s.x + lx * (1 - k) + w, s.y + ly * (1 - k))), (s.y + dy * (k > .5), lambda: blit(a, s.c, s.up, s.x + ux + (dx - ux) * e, s.y - s.h * (1 - e) + uy * (1 - k) + dy * e - hop, deg * e, shade=k > .6))]; [g() for _, g in sorted(parts, key=lambda q: q[0])]
T = -.12
def cutline(x): return 76 + (x - 90) * T
class Cut:
    """the great one: the picture is cut along his way through all of them and slides apart (b_peak), stands, and closes; they do not"""
    def __init__(s, c, foes):
        s.c, s.t0 = c, c.t; at = cutline; s.w = math.degrees(T); U = [(8, at(8)), (46, at(46) - 2), (82, at(82) + 2), (120, at(120) - 1), (166, at(166))]; up = [(4, 58), (40, 38), (78, 46), (116, 24), (156, 36)]; dn = [(20, 100), (54, 96), (88, 106), (124, 90), (160, 84)]
        s.G = Broken([[U[i], U[i + 1], up[i + 1], up[i]] for i in range(4)] + [[U[i], U[i + 1], dn[i + 1], dn[i]] for i in range(4)], 6, rim='air'); s.G.face = [2, 0, 1, 0, 0, 2, 0, 1]; s.G.off = [(9, -4), (10, 5), (8, 9), (12, -7), (-7, 5), (-9, -3), (-6, 6), (-8, -5)]; s.S = [(f, f.x, f.y, pieces(f, [(0, -14 if f.big else -8, s.w)])) for f in foes]; [setattr(f, 'hidden', True) for f in foes]; s.gone = False; on(c, s.draw)
    HOLD = 13
    def draw(s, a, t):
        u = t - s.t0; k = (.45, .85, 1.12)[u] if u < 3 else 1 if u < s.HOLD else 1 - ease((u - s.HOLD) / 9); at = cutline
        if u > s.HOLD + 9: s.c.front.remove(s.draw); return
        if k > .1:
            s.G.draw(a, s.c, k, t)
            for x, L, d, s_ in ((45, 25, 2, 7), (90, 27, -2, 3), (135, 24, 1, 5)): needle(a, s.c, x, at(x) + d, T, L * (.4 + .6 * k), 5.4 * k, t, s_)
            for q in ([(20, at(20) + 2), (12, at(12) - 1), (4, at(4) + 2), (0, at(0))], [(159, at(159) + 1), (164, at(164) - 2), (170, at(170))], [(66, at(66) + 2), (72, at(72) - 2)], [(111, at(111) - 2), (117, at(117) + 1)]): seam(a, s.c, q)
        if u < s.HOLD:
            for i, (f, x, y0, P_) in enumerate(s.S):
                h = -14 if f.big else -8
                for p, X, Y in sorted(P_, key=lambda e: -e[2]): up = Y < h; z = max(v for _, v in p); blit(a, s.c, p, x + X + (-9 if up else 5) * k, y0 + Y + z + (-5 if up else 5) * k, (-9, 7, -6, -8)[i % 4] * up * k, shade=not up)
def fight():
    c = Air(seed=5); me = him(c, 44, 3); X = Lines(c, me); goal = {}; F = {}
    def foe(n, x, y, to, speed, make=crab): f = F[n] = make(c, x, y, lambda: goal[n], speed); goal[n] = to; return f
    A = foe('a', 82, GY + 2, (60, GY + 2), .5); foe('b', 150, 91, (92, 91), .5); foe('c', 186, 70, (118, 70), .6); foe('d', 8, 42, (48, 69), .5); foe('big', 222, 84, (150, 84), .55, big); chop = P['cross'].but(near=(12, -8), hands='palm')
    def ping(f, *q): return lambda x, y: (X.cut(f, *q), c.shake(2))
    def play():
        keys.say('two blows, two lines in it'); yield from me.stand(5); keys.stick(1); keys.tap('light'); yield from blow(me, P['wind'].but(near=(-6, -16)), 5, chop, 9, 0, ping(A, 26, 9, 7, 6), 4, 'n'); keys.tap('light'); yield from blow(me, 'wind', 5, 'jab', 3, 1, ping(A, -30, 6, 7, 6), 7); keys.stick(); yield from me.play(Key(P['guard'], 4)); keys.say('they only slide. it fights on')
        goal['a'] = (me.x + 19, me.y + 2); A.speed = 1.0; yield from wait(8); A.lean = .5; yield from wait(5); A.lean = -.6; me.flash = 3; me.gust = (-2.4, .8); c.shake(5); star(c, me.x + 6, me.y, 10, .7, 180, 'Wso'); yield from me.play(Key(P['hurt'], 3, -13)); A.lean = 0; yield from me.play(Key(P['crouch'], 5, -2)); goal['a'] = (A.x + 2, A.y); keys.tap('heavy'); keys.say('heavy: his fist shuts'); yield from fist(me, 5); yield from me.play(Key(SHUTS, 2, how='snap'))
        me.gust = (1.6, .8); me.flare = .5; freeze_(A); A.wide = 4; A.hot = True; yield from me.keep(6); drop(c, A, 9, (17, 4, 90), lie=34); c.shake(5); me.bits.spray(A.x, A.y - 9, A.y, 10, -90, 170, 2.4, 1.3, .3); yield from me.keep(6); me.flare = 0
        goal['b'], goal['c'], goal['big'] = (84, 91), (116, 87), (146, 84); yield from me.play(Key(P['guard'], 4)); keys.stick(1); keys.press('light', 2); keys.say('light held: through all of them'); low = P['crouch'].but(near=(-8, -8), far=(7, -5)); yield from me.play(Key(low, 7, -21, 'both'), Key(low, 6)); keys.stage(1); c.shake(2); me.flare = .3; me.gust = (-1, .3); yield from me.keep(9, low); keys.stage(2); c.shake(3); me.flare = .6; me.gust = (-1.6, .5); yield from me.keep(10, low, tremble=1); keys.let('light')
        me.solid = False; me.gust = (-3, .2); x0 = me.x; row = sorted((f for f in F.values() if not f.hidden and f.x > me.x), key=lambda f: f.x); me.smear = 'nf'
        for i in range(8):
            c.ghost(me) if i % 2 == 0 else None; me.p = P['arrow']; me.calm = False; me.x = x0 + (184 - x0) * (1 - (1 - (i + 1) / 8) ** 1.6); c.dust(me.x - 8, me.y, 3, 1); yield
            for f in [f for f in row if f.x < me.x]: row.remove(f); X.cut(f, *((-28, 14) if f.big else (24 if f is F['b'] else -20, 8)), 8, 16); c.shake(2)
        me.smear = ''; me.solid = True; me.flare = .3; keys.stick(); goal.update(b=(66, 87), c=(100, 83), d=(28, 91)); [setattr(F[n], 'speed', .7) for n in 'bcd']; yield from me.keep(13, P['dash']); keys.say('they walk on'); yield from me.play(Key(P['guard'], 6, 0, 'both')); yield from me.settle(5); me.flare = 0; yield from me.stand(12)
        me.dir = 'left'; B = F['big']; goal['big'] = (140, 84); keys.stick(-1); keys.say('the big one needs more'); yield from me.go(B.x + 31 - me.x, 1.6)
        for i, (pre, pose, limb, sm, q) in enumerate((('wind', chop, 0, 'n', (22, 20, 7, 5)), ('guard', 'jab', 1, 'f', (-24, 9, 7, 5)), (P['wind'].but(near=(-6, -16)), chop, 0, 'n', (34, 14, 9, 9)))): keys.tap('light'); yield from blow(me, pre, 5, pose, 2, limb, ping(B, *q), 4 + 3 * (i == 2), sm)
        keys.stick(); yield from me.play(Key(P['guard'], 4)); yield from me.play(Key(P['crouch'], 2), Key(P['guard'], 8, me.x - 184, 'both')); me.dir = 'right'; yield from me.settle(5); goal['d'] = (28, 91); goal['b'] = (66, 87); goal['c'] = (100, 83)
        keys.press('heavy', 3); keys.say('heavy held: he lets them wait'); open_ = P['guard'].but(sink=0, lean=-.05, near=(5, -11), far=(9, -9), hands='palm'); all_ = [F[n] for n in ('d', 'b', 'c', 'big')]; X.cut(F['d'], -16, 8, 7, 7) if not hasattr(F['d'], 'lines') else None; yield from me.play(Key(open_, 8, how='both'))
        def creep(a, t):                             # the grass between them parts along his way, further by the stage
            z = creep.k; [seam(a, c, part([(u, cutline(u) + 9 + (u * 7 % 5) - 2) for u in range(x0, x1, -5)], min(1, z / 3 + .1))) for x0, x1 in ((176, 156), (128, 110), (92, 76), (58, 38), (18, 2))] if z else None
        creep.k = 0; on(c, creep, True)
        for n in (1, 2, 3):
            keys.stage(n); c.shake(1 + n); creep.k = n; me.flare = .3 * n; me.gust = (.7 * n, .4 * n)
            for f in all_: f.wide = 2 + n; f.hot = True; me.bits.spray(f.x, f.y - 9, f.y, 2 + n, -90, 120, 1 + .3 * n, .9, .2)
            yield from me.keep(4); [setattr(f, 'hot', False) for f in all_]; yield from me.keep(11, tremble=n == 3)
        for f in all_: f.lines = f.lines[:1]
        keys.let('heavy'); keys.say('now'); yield from me.play(Key(SHUTS, 2, how='snap')); me.gust = (1.4, 1); me.flare = 1; c.c = c.front.remove(creep) if creep in c.front else None; c.back.remove(creep); [f.__dict__.pop('cell', None) for f in all_]; [freeze(f) for f in all_]; Cut(c, all_); c.shake(4); [me.bits.spray(x, cutline(x), cutline(x) + 10, 4, -90, 120, 1.8, 1.6, .5) for x in (28, 66, 100, 140)]; yield from me.keep(Cut.HOLD, SHUTS)
        for f, h, to in ((F['d'], 8, (17, -19, 20)), (F['b'], 8, (19, 12, 18)), (F['c'], 8, (-15, -21, -20)), (F['big'], 13, (-25, 11, 80))): drop(c, f, h, to, 1, ((5, 5), (-9, -5)))
        c.shake(8); [me.bits.spray(x, cutline(x), cutline(x) + 12, 8, -90, 170, 3, 1.4, .5) for x in (28, 66, 100, 140)]; yield from me.keep(10); keys.say('they were dead long ago'); me.flare = .3; yield from me.play(Key(P['guard'], 6, how='both')); me.flare = 0; yield from me.settle(8); yield from me.stand(80)
    return c.film(play(), n=N_)
N_ = 340
SCENES = dict(b_rule=rule, b_fight=fight)
