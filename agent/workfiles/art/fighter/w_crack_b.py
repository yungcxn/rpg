# w_crack_b.py: b) Not Yet in motion. his blow puts a line through a foe: the picture slides along it and closes, the foe stays two px wrong and
# walks on; when he closes his fist all lines give at once. held, the picture itself is cut along his way and slides apart with all of them
from w_crack_plate import *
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
    def cut(s, f, ang, high, k=8, hold=9, L=0):
        if not hasattr(f, 'lines'): f.lines, f.wide, f.hot = [], 2, False; f.cell = lambda: lined(f)
        s.q.append((f, f.x, f.y, Slip(ang, L or (27 if f.big else 22), high, s.c.t % 50 + 1, 36 if L else 32 if f.big else 24, 30 if L else 24 if f.big else 16), s.c.t, k, hold, len(f.lines))); f.lines.append((ang, 0, -high)); f.hits += 1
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
def fist(me, n=6, back=False): return me.play(Key(P['guard'].but(sink=0, lean=.12, near=(12, -11), far=(-2, -4), hands='palm'), n, how='both'))       # his open hand out before him, the other behind
SHUTS = P['guard'].but(sink=1, lean=.05, near=(6, -10), far=(-2, -4), feet=((-5, 0), (4, 0)))      # then it shuts at his chest, white between the fingers
def shut(me, n=2):
    yield from me.play(Key(SHUTS, n, how='snap')); me.c.lay(lambda a, k: spot(a, me.c, me.hand(0)[0] + me.f, me.hand(0)[1], (3, 5, 4, 3, 2, 1)[k]), 6)
def splinter_fan(c, me, n=8, tail=6, seed=4):        # the dash: thin splinters of air, long at his back, each its own length, they break off behind him
    r = random.Random(seed); L = [(r.uniform(-15, 15) + (i - 3) * 1.5, (1, .45, .8, .35, .95, .6, .5)[i], (i - 3) * 3.1 + r.uniform(-1, 1)) for i in range(7)]; t0 = c.t; at = []
    def g(a, k):
        if k < n: at[:] = [me.x - 5 * me.f, me.y - 10]
        z = min(1, (k + 1) / 3); q = max(0, (k - n) / tail)
        for i, (ang, l, dy) in enumerate(L):
            A = math.radians(ang * .5); l1, l0 = 62 * l * z, 62 * l * q; w = 1.7 * (1 - q * .7); x, y = at[0], at[1] + dy; f = -me.f; p = [(x + f * l0, y - w + math.sin(A) * l0), (x + f * l1, y + math.sin(A) * l1), (x + f * l0, y + w + math.sin(A) * l0)]
            if l1 - l0 < 3: continue
            M = inside(p, XX, YY); e = rolled(M, 0, 1) & ~M; a[e] = NUM['n']; a[M] = NUM['W' if i % 3 else 'y']; c.lit |= M | e
    c.lay(g, n + tail)
def tufts(c, *q):                                    # more hatch on the field, so that a shifted half is seen there
    h = scene.stage.SHEET.crop((32, 0, 48, 16)).convert('RGBA'); [c.sc.ground.paste(h, p, h) for p in q]
def slit(c, x, y, ang, L, k, hold, up=17, down=16, seed=3):          # the cut goes on through the air: above it the field is slid k px one way, below it the other; the gap is torn: lenses of night of unlike length, short cracks off them. it closes in 5 frames
    r = random.Random(seed); o, v = math.cos(math.radians(ang)), math.sin(math.radians(ang)); u_ = (XX - x) * o + (YY - y) * v; h_ = -(XX - x) * v + (YY - y) * o; put = lambda u, h: (x + u * o - h * v, y + u * v + h * o)
    ends = (-1, -.62, -.12, .2, .7, 1); lens = [(put((p + q) / 2 * L, (-1) ** n * .8), (q - p) / 2 * L + 2.5, (1.6, 3.2, 2.2, 3.4, 1.5)[n], n) for n, (p, q) in enumerate(zip(ends, ends[1:]))]; side_ = [(put(-.6 * L, -1), put(-.5 * L, -9)), (put(.18 * L, 1), put(.3 * L, 10)), (put(.68 * L, -1), put(.62 * L, -7))]
    rag = 5 * noise(u_ / 6, h_ * 0 + 3.5, seed); up_, dn_ = (h_ < 0) & (h_ > -up + rag) & (np.abs(u_) < L + rag * .8), (h_ >= 0) & (h_ < down - rag) & (np.abs(u_) < L + rag * .8)
    def g(a, i):
        z = (.6, 1.25)[i] if i < 2 else 1 if i < hold else 1 - ease((i - hold + 1) / 5)
        if z * k < 1: return
        snap = a.copy(); [a.__setitem__(m, rolled(snap, round(w * o * k * z), round(w * v * k * z))[m]) for m, w in ((up_, 1), (dn_, -1))]
        for (X, Y), l, w, n in lens:
            if i or n < 3: needle(a, c, X, Y, math.radians(ang + (-1) ** n * 4), l * min(1, z), w * z, c.t, n + seed)
        if i and z > .5: [seam(a, c, [p, ((p[0] + q[0]) / 2 + 1.5, (p[1] + q[1]) / 2), q]) for p, q in side_]
    c.lay(g, hold + 5)
def rule():
    c = Air(seed=5); tufts(c, *((x, 64) for x in (96, 112, 128)), *((x, 80) for x in (16, 32, 48, 80, 112, 128, 144)), *((x, 96) for x in (32, 48, 64, 80, 96, 128, 144, 160, 176))); me = him(c, 84, 2); X = Lines(c, me); f = crab(c, 146, GY + 12, lambda: (20, GY + 12) if not f.hits else (98, GY + 34) if f.y < GY + 23 and f.x > 101 else (20, GY + 25), 1.1)
    def play():
        keys.say('heavy: he shuts his fist'); yield from me.stand(5); keys.tap('heavy'); yield from fist(me, 6); yield from shut(me); me.gust = (.8, .4); keys.say('no line in it: nothing'); yield from me.keep(7); yield from me.play(Key(P['guard'], 4))
        while f.x > me.x + 33: yield
        keys.stick(1, 1); keys.tap('light'); keys.say('light: a line through it'); chop = P['cross'].but(near=(12, -5), hands='palm')
        yield from blow(me, P['wind'].but(near=(-6, -16)), 5, chop, 3, 0, lambda x, y: (X.cut(f, 24, 8, 8, 9, 44), slit(c, f.x + 31, f.y - 8 + 14, 24, 25, 8, 10, 15, 12)), 10, 'n'); keys.stick(); keys.say('it walks on. it does not know'); yield from me.play(Key(P['guard'], 5)); yield from me.settle(5)
        f.speed = 1.35
        while f.x > 72: yield
        keys.tap('heavy'); keys.say('his fist shuts: now it knows'); yield from fist(me, 6); yield from shut(me); me.gust = (1.2, .8); me.flare = .4; freeze_(f); f.wide = 4; f.hot = True; slit(c, f.x - 3, f.y - 9, 24, 27, 6, 6, 15, 11); yield from me.keep(7); f.hot = False; c.shake(5); L = f.lines; me.bits.spray(f.x, f.y - 8, f.y, 9, -90, 160, 2, 1.3, .5); drop(c, f, 8, (16, 3, 12), .9); yield from me.keep(6); me.flare = 0; yield from me.settle(8); yield from me.stand(60)
    return c.film(play(), n=130)
def freeze_(f): f.grip = True; f.way = None; f.cell = lambda q=type(f).cell(f): Cell(two(q.px, f), True)
def two(px, f):                                      # the last still beat: both halves apart along the first line, light in it
    L = f.lines[0]; o, s = math.cos(math.radians(L[0])), math.sin(math.radians(L[0])); d = f.wide; out = {}
    for (x, y), v in px.items():
        z = side(L, x, y); e = 'W' if f.hot and abs(z) < 1 else v; out[(x + round(o * d / 2 + s * d * .3), y + round(s * d / 2 - o * d * .3)) if z < 0 else (x - round(o * d / 2), y - round(s * d / 2) + 1)] = e
    return ink(out)
class drop:
    """he falls apart along the line that was drawn: the top slides down the cut, tips, lies flat within 8 frames; both halves keep that slanted cut, its edge lit.
    fly: it is blown (dx, dy) away in fly frames, turns once in the air; on_: called with (x, y) of the half every frame it flies"""
    def __init__(s, c, f, h, to, push=1.0, at=None, wait_=0, lie=999, fly=0, high=26, on_=None):
        s.lie = lie; L = f.lines[0] if hasattr(f, 'lines') and not fly else (math.degrees(T), 0, -h); f.__dict__.pop('cell', None); f.stunned = 0; q = type(f).cell(f); s.up, s.low, s.o = {}, {}, (math.cos(math.radians(L[0])), math.sin(math.radians(L[0])))
        for (x, y), v in q.px.items():
            z = side((L[0], 0, -h), x, y); d = s.up if z < 0 else s.low; d[x, y + (h if z < 0 else 0)] = 'W' if -1 <= z < 0 else 'y' if 0 <= z < 1 else 'n' if 1 <= z < 2 and v != 'k' else v
        f.hidden = True; s.c, s.t0, s.x, s.y, s.h, s.to, s.big, s.wait, s.at = c, c.t, f.x, f.y, h, to, f.big, wait_, at or ((3, 2), (-3, -2)); s.fly, s.high, s.on_ = fly, high, on_; s.n = fly or 8; s.w = 1 if s.to[0] > 0 else -1; on(c, s.draw)
    def draw(s, a, t):
        u = t - s.t0 - s.wait; dx, dy, deg = s.to
        if u > s.lie: n = (u - s.lie) / 10; s.low, s.up = ({q: v for q, v in p.items() if hash_(*q, 7) > n} for p in (s.low, s.up))
        if len(s.low) < 9 or len(s.up) < 9: s.c.front.remove(s.draw); return
        (lx, ly), (ux, uy) = s.at; k = max(0, min(1, u / s.n)); z = 1 - k
        if u == s.n: s.c.thud(s.x + dx, s.y + dy, .7 if s.big else .45); b = getattr(s.c.me, 'bits', None); b.spray(s.x + dx, s.y + dy - 4, s.y + dy, 7, -90, 160, 1.7, 1.1, .8)
        sink = 0 if u < 3 else 1 if u < 6 else 2; low = {(x, min(y, -sink) if y > -3 else y): v for (x, y), v in s.low.items()} if sink else s.low
        if s.fly: e = 1 - z ** 1.35; X, Y, up, g = s.x + ux * z + dx * e, s.y + dy * e, (s.h - uy) * z + s.high * 4 * k * z, (deg + 360 * s.w) * k
        else: g_ = s.o[1] / max(.3, s.o[0]) * s.w; e = k ** 1.4; X, Y, up, g = s.x + ux * z + dx * e, s.y + dy * e, max(0, (s.h - uy) * (1 - k ** 2.2)), deg * k ** 2
        if s.on_ and 0 < u < s.n and s.on_(X, Y - up): s.on_ = None
        p = rot(Cell(s.up, True), g).px if g else s.up; m = max(v for _, v in s.up); p = {(x, y - (max(v for _, v in p) if up <= 0 or u >= s.n else 0)): v for (x, y), v in p.items()}
        def top():
            low_ = max(v for _, v in p); blit(a, s.c, p, X, Y - max(0, up) + (low_ if up > 0 else 0), 0, shade=up < 8)
        [q() for _, q in sorted([(s.y + ly * z, lambda: blit(a, s.c, low, s.x + lx * z, s.y + ly * z)), (s.y + dy * (k > .5) + .1, top)], key=lambda q: q[0])]
T = -.12
def cutline(x): return 76 + (x - 90) * T
class Cut:
    """the great one: the picture is cut along his way through all of them and slides apart (b_peak), stands, and closes; they do not"""
    def __init__(s, c, foes):
        s.c, s.t0 = c, c.t; at = cutline; s.w = math.degrees(T); U = [(8, at(8)), (46, at(46) - 2), (82, at(82) + 2), (120, at(120) - 1), (166, at(166))]; up = [(4, 58), (40, 38), (78, 46), (116, 24), (156, 36)]; dn = [(20, 100), (54, 96), (88, 106), (124, 90), (160, 84)]
        s.G = Broken([[U[i], U[i + 1], up[i + 1], up[i]] for i in range(4)] + [[U[i], U[i + 1], dn[i + 1], dn[i]] for i in range(4)], 6, rim='air'); s.G.face = [2, 0, 1, 0, 0, 2, 0, 1]; s.G.off = [(9, -4), (10, 5), (8, 9), (12, -7), (-7, 5), (-9, -3), (-6, 6), (-8, -5)]; s.S = [(f, f.x, f.y, pieces(f, [(0, -14 if f.big else -8, s.w)])) for f in foes]; [setattr(f, 'hidden', True) for f in foes]; s.gone = False; on(c, s.draw)
    HOLD = 11
    def draw(s, a, t):
        u = t - s.t0; k = (.45, .75, 1, 1.12)[u] if u < 4 else 1; at = cutline; z_ = 1 if u < s.HOLD else 1 - (u - s.HOLD) / 7; reach = 166 - 42 * (u + 1)
        if u > s.HOLD + 20: s.c.front.remove(s.draw); return
        if u < s.HOLD: s.G.draw(a, s.c, k, t, alive=[i for i in range(8) if (8, 46, 82, 120)[i % 4] >= reach - 8]); s.snap = a.copy()
        else:                                        # the same pieces, as they stood: they come loose, nearest to his hand first, and fall
            v = u - s.HOLD
            for i in (3, 7, 2, 6, 1, 5, 0, 4):
                w = max(0, v - (3 - i % 4) * 1.5); plate(a, s.c, s.snap, inset(s.G.q[i], .6 + min(1, v * .5)), (-1 if i % 2 else 1) * .5 * w, (-1.2 if i < 4 else .3) * w + .16 * w * w, (.022 if i % 2 else -.026) * w, max(.12, 1 - (w / 17) ** 1.7), max(.3, math.cos(w * .1)), fly=min(1, .3 + w / 4)) if w < 16 else None
        if z_ > .05:
            k = min(k, 1) * z_
            for x, L, d, s_ in ((45, 25, 2, 7), (90, 27, -2, 3), (135, 24, 1, 5)): x < reach - 14 or needle(a, s.c, x, at(x) + d, T, L * (.4 + .6 * k), 5.4 * k, t, s_)
            for q in () if u > s.HOLD else ([(20, at(20) + 2), (12, at(12) - 1), (4, at(4) + 2), (0, at(0))], [(159, at(159) + 1), (164, at(164) - 2), (170, at(170))], [(66, at(66) + 2), (72, at(72) - 2)], [(111, at(111) - 2), (117, at(117) + 1)]): seam(a, s.c, q)
        if u < s.HOLD:
            for i, (f, x, y0, P_) in enumerate(s.S):
                h = -14 if f.big else -8
                for p, X, Y in sorted(P_, key=lambda e: -e[2]): up = Y < h; z = max(v for _, v in p); blit(a, s.c, p, x + X + (-9 if up else 5) * k, y0 + Y + z + (-5 if up else 5) * k, (-9, 7, -6, -8)[i % 4] * up * k, shade=not up)
def fight():
    c = Air(seed=5); me = him(c, 44, 3); X = Lines(c, me); goal = {}; F = {}; quiet = []
    def foe(n, x, y, to, speed, make=crab): f = F[n] = make(c, x, y, lambda: (goal[n][0] + pace(n), goal[n][1]), speed); goal[n] = to; return f
    def pace(n): return 0 if n == 'a' or quiet else 9 * math.sin(c.t * .07 + ord(n[-1]) * 2)
    A = foe('a', 92, GY + 2, (84, GY + 2), .4); foe('b', 150, 91, (92, 91), .5); foe('c', 186, 70, (118, 70), .6); foe('d', 8, 42, (22, 52), .5); foe('big', 222, 84, (150, 84), .55, big); chop = P['cross'].but(near=(12, -8), hands='palm')
    def ping(f, *q): return lambda x, y: (X.cut(f, *q), c.shake(2))
    def blare():                                     # the big one shoots while he waits: over his bent back
        B = F['big']; t0 = c.t; x, y = B.x - 15, B.y - 21; B.flash = 1
        def g(a, k):
            X, Y = x - 6.5 * k, y - 1.1 * k
            if k < 5: star_hit(a, c, x, y, k, .45, 6)
            for i in range(-3, 4):
                for j in range(-3, 4):
                    q = i * i + j * j; X_, Y_ = round(X + i), round(Y + j)
                    if q <= 12 and 0 <= X_ < W and 0 <= Y_ < H: a[Y_, X_] = NUM['k' if q > 7 else 'e' if i + j < -2 else 'o' if i + j < 0 else 'w']; c.lit[Y_, X_] = True
            for l, d in ((9, -2), (13, 0), (7, 2)): seam(a, c, [(X + 5, Y + d), (X + 5 + l, Y + d + l * .17)])
        c.lay(g, 24)
    def play():
        keys.say('two blows, two lines in it'); yield from me.stand(5); keys.stick(1); keys.tap('light'); yield from blow(me, P['wind'].but(near=(-6, -16)), 5, chop, 9, 0, ping(A, 26, 9, 7, 6), 4, 'n'); keys.tap('light'); yield from blow(me, 'wind', 5, 'jab', 3, 1, ping(A, -30, 6, 7, 6), 7); keys.stick(); yield from me.play(Key(P['guard'], 4)); keys.say('they only slide. it fights on')
        goal['a'] = (me.x + 19, me.y + 2); A.speed = 1.0; yield from wait(8); A.lean = .5; yield from wait(5); A.lean = -.6; me.flash = 3; me.gust = (-2.4, .8); c.shake(5); star(c, me.x + 6, me.y, 10, .7, 180, 'Wso'); yield from me.play(Key(P['hurt'], 3, -13)); A.lean = 0; yield from me.play(Key(P['crouch'], 5, -2)); goal['a'] = (A.x + 2, A.y); keys.tap('heavy'); keys.say('heavy: his fist shuts'); yield from fist(me, 5); yield from shut(me)
        me.gust = (1.6, .8); me.flare = .5; freeze_(A); A.wide = 4; A.hot = True; yield from me.keep(6); drop(c, A, 9, (15, 3, 14), lie=34); c.shake(5); me.bits.spray(A.x, A.y - 9, A.y, 10, -90, 170, 2.4, 1.3, .3); yield from me.keep(6); me.flare = 0
        goal['b'], goal['c'], goal['big'] = (84, 91), (116, 87), (146, 84); yield from me.play(Key(P['guard'], 4)); keys.stick(1); keys.press('light', 2); keys.say('light held: through them all'); low = P['crouch'].but(near=(-8, -8), far=(7, -5)); yield from me.play(Key(low, 7, -21, 'both'), Key(low, 6)); keys.stage(1); c.shake(2); me.flare = .3; me.gust = (-1, .3); blare(); yield from me.keep(9, low); keys.stage(2); c.shake(3); me.flare = .6; me.gust = (-1.6, .5); yield from me.keep(10, low, tremble=1); keys.let('light')
        me.solid = False; me.gust = (-3, .2); x0 = me.x; row = sorted((f for f in F.values() if not f.hidden and f.x > me.x), key=lambda f: f.x); me.smear = ''
        for i in range(8):
            me.p = P['arrow']; splinter_fan(c, me) if i == 0 else None; me.calm = False; me.x = x0 + (184 - x0) * (1 - (1 - (i + 1) / 8) ** 1.6); c.dust(me.x - 8, me.y, 3, 1); yield
            for f in [f for f in row if f.x < me.x]: row.remove(f); X.cut(f, *((-28, 14) if f.big else (24 if f is F['b'] else -20, 8)), 8, 16); c.shake(2)
        me.smear = ''; me.solid = True; me.flare = .3; keys.stick(); goal.update(b=(66, 87), c=(100, 83), d=(28, 91)); [setattr(F[n], 'speed', .7) for n in 'bcd']; yield from me.keep(13, P['dash']); keys.say('they walk on'); yield from me.play(Key(P['guard'], 6, 0, 'both')); yield from me.settle(5); me.flare = 0; yield from me.stand(12)
        me.dir = 'left'; B = F['big']; goal['big'] = (140, 84); keys.stick(-1); keys.say('the big one needs more'); yield from me.go(B.x + 31 - me.x, 1.6)
        for i, (pre, pose, limb, sm, q) in enumerate((('wind', chop, 0, 'n', (22, 20, 7, 5)), ('guard', 'jab', 1, 'f', (-24, 9, 7, 5)), (P['wind'].but(near=(-6, -16)), chop, 0, 'n', (34, 14, 9, 9)))): keys.tap('light'); yield from blow(me, pre, 5, pose, 2, limb, ping(B, *q), 4 + 3 * (i == 2), sm)
        keys.stick(); yield from me.play(Key(P['guard'], 4)); yield from me.play(Key(P['crouch'], 2), Key(P['guard'], 8, me.x - 184, 'both')); me.dir = 'right'; yield from me.settle(5); goal['d'] = (28, 91); goal['b'] = (66, 87); goal['c'] = (100, 83)
        quiet.append(1); keys.press('heavy', 3); keys.say('heavy held: he lets them wait'); open_ = P['guard'].but(sink=0, lean=-.05, near=(5, -11), far=(9, -9), hands='palm'); all_ = [F[n] for n in ('d', 'b', 'c', 'big')]; X.cut(F['d'], -16, 8, 7, 7) if not hasattr(F['d'], 'lines') else None; yield from me.play(Key(open_, 8, how='both'))
        def creep(a, t):                             # the grass between them parts along his way, further by the stage
            z = creep.k; [seam(a, c, part([(u, cutline(u) + 9 + (u * 7 % 5) - 2) for u in range(x0, x1, -5)], min(1, z / 3 + .1))) for x0, x1 in ((176, 156), (128, 110), (92, 76), (58, 38), (18, 2))] if z else None
        creep.k = 0; on(c, creep, True)
        for n in (1, 2, 3):
            keys.stage(n); c.shake(1 + n); creep.k = n; me.flare = .3 * n; me.gust = (.7 * n, .4 * n)
            for f in all_: f.wide = 2 + n; f.hot = True; me.bits.spray(f.x, f.y - 9, f.y, 2 + n, -90, 120, 1 + .3 * n, .9, .2)
            yield from me.keep(4); [setattr(f, 'hot', False) for f in all_]; yield from me.keep(11, tremble=n == 3)
        for f in all_: f.lines = f.lines[:1]
        keys.let('heavy'); keys.say('now'); yield from shut(me); me.gust = (1.4, 1); me.flare = 1; c.c = c.front.remove(creep) if creep in c.front else None; c.back.remove(creep); [f.__dict__.pop('cell', None) for f in all_]; [freeze(f) for f in all_]; Cut(c, all_); c.shake(4); [me.bits.spray(x, cutline(x), cutline(x) + 10, 4, -90, 120, 1.8, 1.6, .5) for x in (28, 66, 100, 140)]; yield from me.keep(Cut.HOLD, SHUTS)
        B = F['big']; B.hidden = False
        def struck(x, y):                            # the half of the second one meets the big one: only then it goes
            if x < B.x - 27 or B.hidden: return
            B.flash = 2; star(c, B.x - 8, B.y, 15, 1, 0); c.shake(6); drop(c, B, 13, (-24, 9, -16), 1, ((2, 1), (4, -2)), 3); return True
        drop(c, F['d'], 8, (52, -46, 14), fly=17, high=20); drop(c, F['b'], 8, (72, 4, -10), fly=13, high=7, on_=struck); drop(c, F['c'], 8, (-56, 12, 16), fly=16, high=28)
        c.shake(8); [me.bits.spray(x, cutline(x), cutline(x) + 12, 8, -90, 170, 3, 1.4, .5) for x in (28, 66, 100, 140)]; yield from me.keep(10); keys.say('they were dead long ago'); me.flare = .3; yield from me.play(Key(P['guard'], 6, how='both')); me.flare = 0; yield from me.settle(8); yield from me.stand(80)
    return c.film(play(), n=N_)
N_ = 340
SCENES = dict(b_rule=rule, b_fight=fight)
