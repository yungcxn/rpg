# ropes_b.py: set b, The Clinch: both hands on it, off the grass, and the knees; how many it got is how it is thrown: 1 round his hip, 2 over his back, 3 over his
# head and down into the turf between his posts, which gives like a hide and throws up what stood near. his back is empty: the posts stand round the place.
# Clinch: him, his hands on what he holds | seat, wrestle: he and the foe move as one | Ring: the posts, shrugged off, and the turf that gives | grab, knee, hip, back, up, down | the scenes
from ropes_a import *
from ropes_play import _post
class KneePit(Pit):
    """the pit fighter with a knee thrust out: kn (leg, knee, foot) puts it where the kit's short thigh cannot"""
    def __init__(s, *a, kn=None): s.kn = kn; super().__init__(*a)
    def leg(s, n):
        if s.kn and s.kn[0] == n: _, K, F = s.kn; s.kneeat[n], s.footat[n] = K, F; s.leg_ang[n] = math.degrees(math.atan2(F[1] - K[1], F[0] - K[0]))
        return super().leg(n)
_hide = functools.lru_cache(maxsize=512)(lambda posts, d, level: {p: 'k' if v == 'n' else v for p, v in hide(posts, (0, 0), d, level, 3).items() if v != 'l' or d < 0})
G = ('claw', 'claw')
S.update(
    reachin=S_(lean=.16, sink=-7, near=(15, -14), far=(19, -18), hands=G, feet=((-11, 0), (9, 0))), clutch=S_(lean=-.02, sink=-8, hands=G, feet=((-9, 0), (6, 0))),
    cock=S_(lean=.2, sink=-7, hands=G, feet=((-15, -2), (5, 0)), knee=(-.3, -.6)), k1=S_(lean=-.16, sink=-9, hands=G, feet=((9, -8), (-4, 0)), knee=(-1.9, 0), front=(1, 0, 1, 1)),
    cock2=S_(lean=.12, sink=-7, view='down', hands=G, feet=((-3, 0), (-14, -3)), front=(1, 1, 1, 0)), k2=S_(lean=-.06, sink=-10, view='down', hands=G, feet=((-6, 0), (10, -11)), knee=(0, -1.9), front=(1, 1, 0, 1)),
    cock3=S_(lean=.24, sink=-4, hands=G, feet=((-10, 0), (6, 0)), knee=(-1, -1)), k3=S_(lean=-.24, sink=-10, hands=G, feet=((10, -13), (-9, -3)), knee=(-1.9, .2), front=(1, 0, 1, 0)),
    turnin=S_(lean=.05, sink=-6, view='down', hands=G, feet=((-10, 0), (9, 0)), front=(1, 1, 1, 1)), hipped=S_(lean=.12, sink=-6, view='down', hands=G, feet=((-11, 0), (10, 0)), front=(1, 1, 1, 1)), hipout=S_(lean=.3, sink=-7, hands=G, feet=((-13, 0), (9, 0)), front=(1, 0, 1, 0)),
    under_=S_(lean=.3, sink=-4, hands=G, feet=((-9, 0), (8, 0)), knee=(-1, -1)), bent=S_(lean=.5, sink=-5, hands=G, feet=((-11, 0), (8, 0)), head=(0, 1), front=(0, 0, 1, 0)), cast=S_(lean=.38, sink=-7, hands=G, feet=((-13, 0), (9, 0)), front=(1, 0, 1, 0)),
    hoist=S_(lean=0, sink=-10, view='down', head=(0, -1), hands=('palm', 'palm'), feet=((-9, 0), (8, 0)), front=(1, 1, 1, 1)), arch=S_(lean=-.14, sink=-10, hands=('palm', 'palm'), feet=((-10, 0), (6, 0)), front=(0, 0, 1, 0)), drive=S_(lean=.3, sink=-7, hands=('palm', 'palm'), feet=((-12, 0), (9, 0)), front=(1, 0, 1, 0)))
class Turf(Stage):                                   # what falls here throws up grass and torn earth, no sand. late_: the hit stop holds the frame AFTER the white one
    late_ = (0, 0)
    def __init__(s, *a, **k):
        super().__init__(*a, **k)
        def d(sc, t):
            if s.late_[0] and t > s.late_[1]: s.stop = max(s.stop, s.late_[0]); s.late_ = (0, 0)
        s.each.append(d)
    def thud(s, x, y, size=1, turf=True): s.burst('turf', x, y, 1, round(6 * size), 1.6, -90, 160, lift=1.5, shape='leaf', rest=8, glow=False); s.burst('dirt', x, y, 1, round(3 * size), 1.4, -90, 160, lift=1.6, shape='chip', rest=4, glow=False)
class Clinch(Roper):
    """held: what he has in his hands: they lie on its shell, on the side that is his, wherever it goes"""
    held = None; two = None; kn = None
    def man(s): return KneePit(s.look, s.live(), Corner(s.level, s.left), s.chains if not s.calm else None, kn=s.kn)
    def live(s):
        p = super().live()
        if s.calm or not (s.held or s.two): return p
        p = copy.copy(p); C_ = (2 + (-p.sink + 11) * p.lean, p.sink - 11)
        if s.two: p.near, p.far = (s.grab(q, C_, 7)[0] for q in sorted(s.two, key=lambda q: (q.x - s.x) * s.f)); p.hands = G
        if s.two and min(q.lift + q.high for q in s.two) - s.lift > 40: p.near, p.far = ((q[0] + d, q[1] - 4) for q, d in ((p.near, -5), (p.far, 5))); p.front = (0, 0, 1, 1); p.elbow = (-1, 1); return p     # over his head: from below, from outside, his face free
        if s.two: return p
        over = s.held.lift + s.held.high - s.lift > 38 and not s.held.big; p.near, p.far = s.grab(s.held, C_, 6 if over else 6.5, 8 if over else 3.6); p.near, p.far = ((q[0] - 1, q[1] + (1, 4)[i]) for i, q in enumerate(sorted((p.near, p.far), key=lambda q: -q[1]))) if s.held.big else (p.near, p.far); p.front = (0, 0, 1, 1) if over else p.front; return p
    def grab(s, f, C_, r, wide=0):
        x, y = (f.x - s.x) * s.f, s.lift - f.lift - f.high; d = math.dist((x, y), C_) or 1; u = (C_[0] - x) / d, (C_[1] - y) / d; r *= 1.5 if f.big else 1; e = 1 if u[0] < 0 else -1
        return [(x + u[0] * r - u[1] * wide * k * e, y + u[1] * r + u[0] * wide * k * e) for k in (-1, 1)]
def at_(me, w, q): r, a, h, turn = q; a = math.radians(a); return me.x + w * r * math.cos(a), h + r * math.sin(a) + me.lift, turn * w
def seat(me, f, w, q): f.x, u, f.turn = at_(me, w, q); f.lift = max(-9, u - f.high); f.y = me.y - 1; f.q = q; f.stunned = 40
def wake(P, age, level, off, seed=0):                # the air behind what is swung: it keeps off it, narrow there, broad and frayed at its tail, no white, no line round it; it goes from the tail
    W = walk([(x, -u) for x, u in P], .5) if len(P) > 2 and sum(math.dist(a, b) for a, b in zip(P, P[1:])) > off + 8 else []; W = W[:max(0, len(W) - 2 * off)][-84 + 10 * age:]; n = len(W); q = {}
    for s in range(6):
        r = random.Random(seed * 9 + s); side = (s - 2.5) / 2.5; a0, a1 = r.uniform(0, .4) + age * .15, 1 - abs(side) * r.uniform(.1, .5) - age * .04
        for i in range(n):
            k = i / n; x, y, a = W[i]
            if not a0 <= k <= a1 or k > .55 and s % 2 == 0 or noise2(i // 9, s, seed) < .24 + age * .07: continue
            o = side * (3 + 5 * (1 - k)) + math.sin(i * .09 + s * 2) * (1 - k); u, v = -math.sin(a), math.cos(a)
            for j in range(2 if .3 < k < .85 and s % 2 and age < 3 else 1): q[round(x + u * (o + j)), round(y + v * (o + j))] = {3: 'orr'}.get(level, 'ybb')[0 if k > .6 and age < 2 else 1 if k > .25 else 2]
    return q
def wrestle(c, me, f, *rows, w=None, up=None, wind=True):
    """rows: (frames, pose, turned, (r, angle, height, turn), how, go, lift): he takes the pose, turned (1 as he stood, -1 the other way round), the foe goes round him on a bow: angle 0 before him, 90 over him, 180 behind"""
    w = w or me.f; me.calm = False; me.held = f; f.grip = True; f.tok = object(); f.way = None; trail = []; t1 = [None]
    if wind: seed_ = c.t; put(c, lambda k, P=trail: wake(P[-7:], 0 if t1[0] is None else c.t - t1[0], me.level, 12, seed_) if t1[0] is None or c.t - t1[0] < 6 else {}, 0, me.y, 0, -2, 60)
    for n, pose, turned, q, how, go, lift, *smear in rows:
        a, q0, x0, l0 = me.p, f.q, me.x, me.lift; me.smear = smear[0] if smear else ''
        for i in range(n):
            t = EASE[how]((i + 1) / n); me.p = a.mix(S[pose] if isinstance(pose, str) else pose, t); me.dir = 'right' if w * (turned if t >= .5 else (1 if not hasattr(me, 'turned') else me.turned)) > 0 else 'left'
            me.x = x0 + go * w * t; me.lift = lerp(l0, lift, t); seat(me, f, w, tuple(lerp(b, d, t) for b, d in zip(q0, q))); trail.append((f.x, f.lift + f.high)) if wind else 0; yield
        me.turned = turned
    me.smear = ''; t1[0] = c.t; del me.turned
def cracked(f, n, level):                            # what it got is seen on its shell: a crack for each knee
    ways = [((-7, -9), (-4, -8), (-3, -6), (-5, -4)), ((3, -13), (2, -10), (4, -8), (2, -6)), ((-1, -14), (-2, -11), (0, -9), (-1, -5), (1, -3))]; f.count = n
    def px(fo):
        out = {}
        for W_ in ways[:n]:
            for a, b in zip(W_, W_[1:]):
                for k in range(5): x, y = round(lerp(a[0], b[0], k / 4)), round(lerp(a[1], b[1], k / 4)); out[x, y] = 'k'; out.setdefault((x + 1, y), 'W' if level < 3 else 's')
        return out
    f.crack = {(x, y - 6 * f.big): v for (x, y), v in px(f).items()}
class Foe(Foe):
    crack = None; count = 0; q = (0, 0, 0, 0); paled = -99
    def draw(s, sc):                                 # white for one frame a blow, in the hit stop too: a blow and the throw after it are one
        n = len(s.c.sc.frames)
        if s.flash > 0 and not s.hidden:
            s.flash = 0 if n - s.paled < 9 else s.flash; s.paled = n if s.flash else s.paled
            if s.flash and s.c.stop: s.c.late_ = (s.c.stop, s.c.t); s.c.stop = 0
        super().draw(sc)
    def cell(s):
        t = s.turn
        if not s.crack: return super().cell()
        s.turn = 0; q = super().cell(); s.turn = t; px = dict(q.px); f = s.f; px.update({(x * f, y): v for (x, y), v in s.crack.items() if px.get((x * f, y), 'k') != 'k'}); q = Cell(px, True)
        return Cell({(x, y - s.high): v for (x, y), v in rot(Cell({(x, y + s.high): v for (x, y), v in px.items()}), t).px.items()}, True) if t else q
def foe_(c, x, x1, n=30, big=False, y=78): f = Foe(c, x, y, big=big, dir='left' if x > x1 else 'right'); f.way = (x1, y); f.speed = abs(x - x1) / n; return f
FIELD_ = {1: ((-50, -13), (66, -14)), 2: ((-48, -15), (66, -17), (80, 11)), 3: ((-50, -16), (64, -18), (-62, 11))}; LEAN = (7, 2, 5); TALL = (22, 27, 20)
class Ring:
    """the posts round the place (x, y) and the one line on the far side, from post 0 to post 1. up[i] when it stands; hit(x, deep): the turf gives there,
    4 frames down, 8 out, the posts lean in, the line goes slack, then snaps tight and rings. bag: (x, height) of who lies in the line"""
    def __init__(s, c, me, level, stand=False): s.c, s.me, s.level, s.x, s.y = c, me, level, me.x, me.y; s.P = [(me.x + a, me.y + b) for a, b in FIELD_[level]]; s.up = [int(stand)] * len(s.P); s.d = 0; s.at = me.x; s.wide = 1; s.ring = 0; s.jerk = [0] * 3; s.bow = 1; s.bag = None; c.each.append(s.draw); me.left = 0 if stand else me.left
    def draw(s, sc, t):
        l = s.level; d = s.d; s.ring = max(0, s.ring - .085); tops = {}
        if d <= -1 or d > 1: sc.flat(Cell(give(round(d), l, round(42 * s.wide), 16), True), round(s.at), s.y)
        for i, (x, y) in enumerate(s.P):
            if not s.up[i]: continue
            g = 1 if s.at > x else -1; h = TALL[i]; lean = clamp(LEAN[i] * (1 if s.x > x else -1) * .8 + g * max(-3, d) * .62 * s.bow + s.jerk[i], -h * 1.4, h * 1.4); top = (x + lean, y - max(5, h * math.sqrt(max(.03, 1 - (lean / h / 1.45) ** 2)))); tops[i] = top
            sc.put(Cell(_post(l, (round(x), 0), (round(top[0]), round(top[1] - y)), 4 + i, True), True), 0, round(y), shadow=False, z=0)
        if 0 in tops and 1 in tops:
            E = [(lerp(s.P[i][0], tops[i][0], .5), lerp(s.P[i][1], tops[i][1], .5)) for i in (0, 1)]; y = min(s.P[0][1], s.P[1][1])
            if s.bag: b = (s.bag[0], s.y - s.bag[1]); q = {**strand(l, hang(E[0], b, 2, 12), 2, 1, True), **strand(l, hang(b, E[1], 2, 12), 3, 1, True)}
            else: q = ringline(l, *E, max(0, d) * .8, s.ring, t)
            sc.put(Cell(shift(q, y), True), 0, y, shadow=False, z=-.1 if not s.bag else 0)
    def shrug(s):                                    # one jerk of the shoulder: they leap off his back, turn over once in the air and stand round the place
        c, me = s.c, s.me; me.calm = False
        yield from me.play(Key(S['stand'].but(sink=-4, lean=.22, near=(-8, -8), far=(12, -9)), 3, 0, 'both'))
        def off(i, w):
            for _ in range(w): yield
            me.left -= 1; x1, y1 = s.P[i]; x0 = me.x - 11 * me.f; T = 8; t0 = c.t; g = 1 if x1 > me.x else -1; q = lambda: min(1, (c.t - t0 + 1) / T)
            def turning(k): a = math.radians(100 + 350 * ((k + 1) / T) ** .9); u = (-math.cos(a) * 10 * g, -math.sin(a) * 10); return post(me.level, (round(-u[0]), round(-u[1])), (round(u[0]), round(u[1])), 4 + i, False, False, thin=True)
            put(c, lambda k: turning(k) if k < T else {}, lambda: lerp(x0, x1, q()), y1 - 1, lambda: lerp(26 + y1 - me.y, 9, q()) + 118 * q() * (1 - q()), 0, T)
            for _ in range(T): yield
            s.up[i] = 1; c.thud(x1, y1, .5); c.jolt = max(c.jolt, 2); s.ring = 1; put(c, lambda k: {p: v for p, v in ramming(me.level).items() if k < 4 or noise2(*p, 3) > (k - 4) / 6}, x1, y1, 0, .3, 10)
        for i in range(len(s.P)): c.go(off(i, i * 2))
        yield from me.play(Key(S['stand'].but(sink=-9, lean=-.1, near=(-12, -12), far=(15, -15)), 3, 0, 'snap')); yield from me.settle(4)
    def fetch(s):                                    # and home again: PART 1's home(), quick
        O = sorted(range(len(s.P)), key=lambda i: abs(s.P[i][0] - s.me.x))
        def out(i): s.up[O[i]] = 0
        def lean(i, px): s.jerk[O[i]] = px * (1 if s.me.x > s.P[O[i]][0] else -1)
        keys.say('the posts come home'); yield from home(s.c, s.me, [s.P[i] for i in O], lean, out, lag=1, wait=3)
    def hit(s, x, deep, *there, body=None, react=None, wide=1, bow=1):      # there: (foe, vx, up) who stands near and is thrown up with it
        c, L = s.c, s.level; s.at = x; s.wide = wide; s.bow = bow; c.thud(x, s.y, .7 + .2 * L); c.jolt = max(c.jolt, 3 + L); c.stop = max(c.stop, 2)
        def g():
            for k, z in enumerate((.42, .78, .95, 1, .8, .3, -.3, -.42, -.2, .12, .05, 0)):
                s.d = deep * z
                if body and k < 6: body.lift = -max(0, s.d) + 1; body.sq = (.75, .72, .78, .85, 1, 1)[k]; body.stunned = 40
                if k == 5: s.ring = 1; put(c, lambda k: clods((0, 0), 5 + L, L + k // 2, (6, 12, 15, 11, 6)[k], 15 + k * 4) if k < 5 else {}, x, s.y + 4, 3, .6, 5)
                if k == 5:
                    if react: react()
                    for q, vx, up in there: fly(c, s.me, q, vx, up, 15 * (1 if vx > 0 else -1), high=8) if not q.hidden else 0
                yield
            s.d = 0
        c.go(g())
def grab(c, me, f, key='light', reach_=26, lift=22):         # both hands go out and close on its shell; it is off the grass at once
    keys.tap(key) if key else 0; yield from me.play(Key(S['clutch'].but(near=(4, -10), far=(8, -13), lean=-.08), 2, -1, 'both')); q = f.x - me.x; go = clamp(q * me.f - 24, 0, reach_); f.way = None
    yield from me.play(Key(S['reachin'], 3, go, 'snap')); d = math.hypot((f.x - me.x), 9 - 17); f.q = (abs(f.x - me.x), 0, f.lift + f.high, f.turn * me.f); f.grip = True; f.stunned = 40; yield from wrestle(c, me, f, (3, 'clutch', 1, (24, 0, lift, -8), 'out', 0, 0), wind=False)
THRUST = {1: ('cock', S_(lean=-.14, sink=-7, hands=G, feet=((7, -7), (-5, 0)), knee=(-1.9, 0), front=(1, 0, 1, 1)), 0, (12, -15), (6, -6)), 2: ('cock2', S_(lean=-.06, sink=-10, view='down', hands=G, feet=((-6, 0), (9, -12)), knee=(0, -1.9), front=(1, 1, 0, 1)), 1, (13, -20), (9, -10)),
    3: ('cock3', S_(lean=-.26, sink=-11, hands=G, feet=((6, -14), (-9, -3)), knee=(-1.9, .2), front=(1, 0, 1, 0)), 0, (10, -25), (8, -14))}; S.update({f'on{n}': t[1] for n, t in THRUST.items()})
def shards(c, me, f, way=0, n=4, k=1.):              # what a blow breaks off a shell: splinters of it out of the far side, no star. way: degrees, 0 to where he looks
    seed = c.t; w = me.f; big = f.big
    def px(t):
        q = {}; r = random.Random(seed)
        for i in range(n):
            a = math.radians(way + (i - (n - 1) / 2) * 34 + r.uniform(-9, 9)); d = f.w - 1 + (t + 1) * r.uniform(3.2, 5) * k; x, y = math.cos(a) * d, math.sin(a) * d - t * t * .35; b = a + t * r.uniform(-.9, .9); l = r.uniform(2.4, 4) * k * (1, 1, .85, .7, .5, .4)[t]; o = {}
            bone(o, (x - math.cos(b) * l, -y + math.sin(b) * l), (x + math.cos(b) * l, -y - math.sin(b) * l), 3.4 if t < 3 else 2, 1, ('ybn', 'eun', 'bbn')[i % 3]); q.update(ink(o))
        return q
    put(c, lambda t: px(t - 1) if 0 < t < 7 else {}, f.x, me.y, f.lift + f.high, .7, 7, w)
def hurt(c, f, n, level, stop=None): f.hit(0, 0, 0, 40, scrap=False); f.grip = True; c.stop = max(c.stop, (1, 2, 3)[n - 1] if stop is None else stop); c.jolt = max(c.jolt, n + 1)
def lay(me, f, x, h, turn): f.x = me.x + me.f * x; f.lift = max(-9, h + me.lift - f.high); f.turn = turn * me.f; f.q = (x, 0, h, turn); f.y = me.y - 1; f.stunned = 40
def knee(c, me, f, n, key='light', wait=4, high=0, held=2, end=2, react=None, crack=True, lift=None, up=None, whip=0):
    """the knee that touches. n 1 2 3: which knee, how high. both hands stay on the shell; it is pulled down onto the knee, the knee is ON it on the flash frame, it folds over it,
    is lifted by it (up px, a hand more each time) and drops back into his hands. lift: how high his own feet leave the grass"""
    keys.tap(key) if key else 0; a, _, leg, K, F = THRUST[n]; b = S[f'on{n}']; me.kn = None; l1 = (0, 0, 7)[n - 1] if lift is None else lift; up = (5, 8, 11)[n - 1] if up is None else up; X, H = K[0] + (12 if f.big else 8), -K[1] + (3 if f.big else 4); h0 = f.q[2]; big = f.big
    if big: yield from me.play(Key(S[a], wait, -1, 'both'))
    else: yield from wrestle(c, me, f, (wait, a, 1, (23, 0, H - 3, 10), 'both', -2, max(0, me.lift * .6)), wind=False)
    p0, l0, x0, (r, _, h, t0) = me.p, me.lift, me.x, f.q if not big else ((f.x - me.x) * me.f, 0, 14, 0)
    for i, t in enumerate((.55, 1)):
        me.p = p0.mix(b, t); me.lift = lerp(l0, l1, t); me.x = x0 + 3 * me.f * t; me.kn = (leg, (lerp(3, K[0], t), lerp(-9, K[1], t)), (lerp(2, F[0], t), lerp(-1, F[1], t)))
        if big: me.x = lerp(x0, f.x - me.f * X, t); f.lean = -.14 * me.f * (i == 1)
        else: lay(me, f, lerp(r, X, t), lerp(h, H, t), lerp(t0, -20 - whip, t))
        if i == 0: yield
    f.sq = 1.2 if not big else 1; hurt(c, f, n, me.level); shards(c, me, f, 25 * n - 20 if not big else 0, 2 + n if not big else 2 + n // 2, .8 + .15 * n)
    if crack: cracked(f, n, me.level)
    yield
    if react: me.held = None; f.sq = 1; react(); yield; yield; k0 = me.kn; yield from me.play(Key(b, held + 1, 1, 'out')); me.kn = None; yield from me.play(Key(S['land'].but(lean=.06), 4, 0, 'both', '', 0)); return
    for i in range(2 + held):                        # up over the knee, its legs whip on, it hangs there a moment
        t = EASE['out']((i + 1) / (2 + held)); f.sq = 1.1 if i == 0 else 1; me.kn = (leg, (K[0], K[1] - round(2 * t)), (F[0] + round(2 * t), F[1] - 1))
        if big: f.lift = 2 * math.sin(math.pi * t)
        else: lay(me, f, X + 1, H + up * t, -20 - whip + (2 * whip + 22) * t)
        yield
    me.kn = None; f.lean = 0
    if big: f.lift = 0; yield from me.play(Key(S['clutch'], 2, -2, 'both'))
    elif end: yield from wrestle(c, me, f, (end + (n == 3), 'clutch', 1, (24, 0, 17, -4), 'both', 0, 0 if lift is None else l1 * .6), wind=False)
BURST['knee'] = ((-68, 13, 3), (-116, 11, 2.8), (-20, 10, 2.6), (-160, 6, 2.2))
HOLD = (22, 88, 28, 180)                              # over his head on straight arms, 4 px of grass over his cap
def drop(me, f): me.held = None; me.dir = 'right' if (f.x > me.x) else 'left'
def hip(c, me, f, key='heavy', dist=30):              # 1: he turns in under it, it goes low and flat round his hip, to the other side
    keys.tap(key) if key else 0; yield from wrestle(c, me, f, (5, 'turnin', 1, (21, 8, 17, 30), 'both', 3, 0), (3, 'hipped', 1, (16, 30, 11, 70), 'line', 1, 0), (3, 'hipped', -1, (12, 90, 7, 110), 'line', 0, 0), (3, 'hipped', -1, (19, 158, 11, 150), 'line', 0, 0), (3, 'hipout', -1, (dist, 184, 8, 190), 'into', 0, 0)); struck(f, 60); f.grip = True; drop(me, f)
def back(c, me, f, key='heavy', dist=32):            # 2: his back under it: up over the shoulders in a high bow, and down before him
    keys.tap(key) if key else 0; yield from wrestle(c, me, f, (5, 'under_', 1, (19, 25, 16, 30), 'both', 4, 0), (4, 'bent', -1, (22, 80, 19, 100), 'line', 0, 0), (3, 'bent', -1, (24, 118, 19, 170), 'line', 0, 0), (4, 'cast', -1, (dist, 194, 11, 270), 'into', 0, 0)); struck(f, 60); f.grip = True; drop(me, f)
def up(c, me, f, key=None): yield from wrestle(c, me, f, (4, 'under_', 1, (20, 15, 15, 20), 'both', 3, 0), (6, 'hoist', 1, HOLD, 'both', 0, 0), (3, 'hoist', 1, HOLD, 'line', 0, 0))
def down(c, me, f, dist=31, lift=0):                 # 3: arched back, and from over his head straight down before him
    yield from wrestle(c, me, f, (4, 'arch', 1, (23, 104, 28, 180), 'both', -2, lift), (4, 'drive', 1, (dist, -14, 13, 196), 'hang', 3, 0)); struck(f, 60); f.grip = True; me.held = None
DEEP = (7, 10, 14)
def stay(me, pose, n=5): yield from me.play(Key(S[pose].but(near=(13, -8), far=(16, -11)), n, 0, 'out')); yield from me.settle(6)
S['push'] = S_(lean=.44, sink=-5, near=(18, -13), far=(20, -18), hands=('palm', 'palm'), feet=((-17, 0), (5, 0)), knee=(-.2, -1), front=(1, 0, 1, 0))
def shove(c, me, f, react):                          # his whole body behind both hands: back on his heels with it, then off with it, flat along the grass
    yield from wrestle(c, me, f, (5, 'cock', 1, (21, 0, 16, 6), 'both', -5, 0), wind=False); x0, a = me.x, me.p
    for t in (.5, 1): me.p = a.mix(S['push'], t); me.x = x0 + 13 * t * me.f; lay(me, f, 21 + 6 * t, 16, 6 + 6 * t); me.smear = 'nf'; me.held = f; yield
    me.held = None; me.smear = ''; hurt(c, f, 3, me.level); shards(c, me, f, 5, 4, 1); react(); yield from me.play(Key(S['push'].but(near=(19, -14), far=(21, -19)), 8, 5, 'out'))
def round_(c, me, f, n=9):                          # he steps round with it, it goes behind his back to the other side and stays in his hands
    w = me.f; yield from wrestle(c, me, f, (3, 'turnin', 1, (20, 20, 13, 6), 'both', 2, 0), (3, 'hipped', 1, (11, 90, 9, 0), 'line', 0, 0), (n - 5, 'clutch', -1, (24, 180, 20, 8), 'line', 0, 0), w=w, wind=False); f.q = (24, 0, 20, -8)
def wait_(f, h):
    while f.lift > h or f.vu > 0: yield
    f.vx = f.vu = f.spin = 0
def bed(c, me, f, vx, up): return lambda: fly(c, me, f, vx, up, 14 if vx > 0 else -14, die=0)
SIDE = ((0, (-13, -19), (-9, -9)), (1, (13, -19), (9, -9)))
def both(c, me, fs, rows):                           # one in each hand. rows: (frames, pose, ((dx, height, turn) behind, ahead), how, lift, who gets the knee on its last frame)
    me.two = fs; me.calm = False; w = me.f; now = [((f.x - me.x) * w, f.lift + f.high, f.turn * w) for f in fs]
    for f in fs: f.grip = True; f.way = None; f.tok = object(); f.y = me.y - 1
    for n, pose, to, how, lift, who in rows:
        a, l0, b = me.p, me.lift, list(now); me.kn = None
        for i in range(n):
            t = EASE[how]((i + 1) / n); me.p = a.mix(S[pose], t); me.lift = lerp(l0, lift, t)
            if who is not None and i >= n - 2: g, K, F = SIDE[who]; h = (.6, 1)[i - n + 2]; me.kn = (g, (K[0] * h, lerp(-9, K[1], h)), (F[0], F[1] * h))
            for j, f in enumerate(fs): now[j] = tuple(lerp(u, v, t) for u, v in zip(b[j], to[j])); f.x = me.x + now[j][0] * w; f.lift = max(0, now[j][1] - f.high + me.lift); f.turn = now[j][2] * w; f.stunned = 40
            if who is not None and i == n - 1: f = fs[who]; d = (-1, 1)[who]; hurt(c, f, 1, me.level, 2); f.sq = 1.2; shards(c, me, f, 25 if d > 0 else 155, 4, 1); cracked(f, f.count + 1, me.level)
            yield
        if who is not None: fs[who].sq = 1; yield
    me.kn = None
def knees2(c, me, a, b, quick=False):                # a behind him, b before him: a knee each, the other stays in its hand
    keys.tap('light'); yield from both(c, me, (a, b), [(4, 'spread', ((-25, 14, 0), (25, 13, 0)), 'both', 0, None), (3, 'spread', ((-25, 20, 8), (25, 17, -8)), 'out', 0, None), (3, 'kfore', ((-25, 20, 10), (21, 23, 16)), 'snap', 2, 1), (3, 'kfore', ((-25, 19, 10), (23, 29, -14)), 'out', 3, None)] + ([] if quick else [(3, 'spread', ((-25, 16, 8), (25, 19, -8)), 'both', 0, None)]))
    if quick: return
    keys.tap('light'); yield from both(c, me, (a, b), [(3, 'kback', ((-21, 23, -16), (25, 20, -8)), 'snap', 2, 0), (3, 'kback', ((-23, 29, 14), (25, 19, -8)), 'out', 3, None)])
def clap(c, me, a, b, quick=False, then=None):      # and HE strikes the two together: arms wide, 4 frames, shell on shell over his head, held, both shiver
    yield from knees2(c, me, a, b, quick); w = me.f
    keys.tap('light'); yield from both(c, me, (a, b), [(4, 'wide', ((-29, 24, 20), (29, 24, -20)), 'out', 0, None), (2, 'wide', ((-30, 25, 24), (30, 25, -24)), 'line', 0, None), (4, 'clash', ((-8, 48, 80), (8, 48, -80)), 'into', 3, None)])
    then and then()
    for f, d in ((a, 110), (b, 70)): hurt(c, f, 3, me.level, 3); cracked(f, 3, me.level); shards(c, me, f, d if w > 0 else 180 - d, 4, 1.2)
    for i in range(5 - 2 * quick): a.x = me.x + (-8 - (i % 2)) * w; b.x = me.x + (8 + (i % 2)) * w; yield
    me.two = None; fly(c, me, a, -3.4 * w, 2.2, -16 * w, high=9); fly(c, me, b, 3.4 * w, 2.2, 16 * w, high=9); yield from me.play(Key(S['wide'], 4, 0, 'out', '', 0), Key(S['land'].but(lean=0), 3, 0, 'both', '', 0))
def after_(c, me, a, b):                             # the one before him gets the knee and is let go; the one behind him comes over his head and flies after it
    yield from knees2(c, me, a, b, True); w = me.f; me.two = None; b.grip = True; fly(c, me, b, 4.2 * w, 1.5, 12 * w, die=0); keys.tap('heavy'); a.q = (25, 180, 19, 10); me.held = a
    yield from wrestle(c, me, a, (4, 'arch', 1, (21, 100, 28, 90), 'both', -1, 0), (2, 'push', 1, (24, 18, 17, 180), 'into', 5, 0)); me.held = None; struck(a, 60); a.flash = 0; fly(c, me, a, 8 * w, .9, 20 * w, die=0); c.go(caught(c, me, a, b)); yield from me.play(Key(S['push'], 5, 1, 'out'))
def caught(c, me, a, b, n=16):
    w = me.f
    for _ in range(n):
        if (b.x - a.x) * w < 15: break
        yield
    for f, vx in ((b, 3.4), (a, 1.6)): shards(c, me, f, 20, 4, 1.1); fly(c, me, f, vx * w, 2.4, 14 * w, high=8)
    c.stop = max(c.stop, 2)
BURST['clap'] = ((-90, 14, 3.2), (-52, 10, 2.6), (-128, 11, 2.8), (90, 9, 2.6), (18, 7, 2.4))
S.update(spread=S_(sink=-7, view='down', hands=G, feet=((-10, 0), (10, 0)), front=(1, 1, 1, 1)), kfore=S_(lean=-.06, sink=-10, view='down', hands=G, feet=((-6, 0), (9, -12)), knee=(0, -1.9), front=(1, 1, 1, 1)), kback=S_(lean=.06, sink=-10, view='down', hands=G, feet=((-9, -12), (6, 0)), knee=(1.9, 0), front=(1, 1, 1, 1)),
    wide=S_(sink=-6, view='down', hands=G, head=(0, -1), feet=((-12, 0), (12, 0)), front=(1, 1, 1, 1)), under2=S_(sink=-4, view='down', hands=G, feet=((-10, 0), (10, 0)), knee=(1, -1), front=(1, 1, 1, 1)), clash=S_(sink=-10, view='down', hands=G, feet=((-7, 0), (7, 0)), head=(0, -1), front=(1, 1, 1, 1)),
    kneel=S_(lean=.08, sink=-2, near=(14, -11), far=(17, -14), hands=('palm', 'palm'), feet=((-12, 0), (10, 0)), front=(1, 0, 1, 0)))
S['sunk'] = S['hoist'].but(sink=-7)
KNEEL = (0, (-3, -3), (-13, -2))
def fling(c, me, a, b, R, D):                        # one over each shoulder: b, from before him, back over the one; a, from behind, over the other and down before him
    keys.tap('heavy'); w = me.f; yield from both(c, me, (a, b), [(4, 'under2', ((-22, 17, 10), (22, 17, -10)), 'both', 0, None), (3, 'clash', ((-24, 24, 30), (9, 48, -90)), 'both', 0, None), (2, 'clash', ((-21, 34, 60), (-14, 46, -140)), 'line', 0, None), (3, 'wide', ((-7, 48, 110), (-33, 13, -190)), 'line', 0, None)])
    me.two = None; struck(b, 60); b.grip = True; c.thud(b.x, b.y, 1); shards(c, me, b, 160, 3, 1); fly(c, me, b, -2.8 * w, 3.4, -14 * w); me.held = a; a.q = (7, 0, 0, 0); a.turn = 110 * w; a.q = (22, 105, 27, 110)
    yield from wrestle(c, me, a, (2, 'arch', 1, (22, 80, 27, 140), 'line', 0, 0), (4, 'drive', 1, (31, -14, 13, 196), 'hang', 3, 0)); struck(a, 60); a.grip = True; me.held = None
def flyknee(c, me, f, n, X, L, T, react, sink=6, held=4):      # he goes to meet it: off the grass, and the knee is ON it on the last frame of the way
    _, _, leg, K, F = THRUST[n]; w = me.f; p0, x0, l0 = me.p, me.x, me.lift; me.calm = False; me.held = None; up_ = S[f'on{n}'].but(near=(-9, -20), far=(16, -26), hands=('fist', 'half')); fx = fl = ft = None
    for i in range(T):
        t = (i + 1) / T; me.x = lerp(x0, X, t); me.lift = lerp(l0, L, EASE['out'](t)); k = clamp((i - T + 3) / 2, 0, 1); me.p = p0.mix(S['cock'].but(near=(12, -22), far=(15, -24)), min(1, t * 2)).mix(up_, k); me.kn = (leg, (lerp(4, K[0], k), lerp(-11, K[1], k)), (lerp(0, F[0], k), lerp(-3, F[1], k))) if k > 0 else None; me.smear = 'NF'[leg] if k > 0 else ''
        if i == T - 3: fx, fl, ft = f.x, f.lift, f.turn; f.grip = True; f.way = None; f.tok = object(); f.y = me.y - 1
        elif i > T - 3: h = (i - T + 3) / 2; f.x = lerp(fx, X + w * (K[0] + 8), h); f.lift = lerp(fl, max(0, L - K[1] + 4 - f.high), h); f.turn = lerp(ft, -20 * w, h)
        if i == T - 1: hurt(c, f, 3, me.level); shards(c, me, f, 30, 5, 1.2); f.sq = 1.2; react()
        yield
    me.smear = ''; f.sq = 1; yield from me.play(Key(up_, held, 3, 'out', '', L + 1)); me.kn = None; yield from me.play(Key(S['air'], sink, 2, 'into', '', 0), Key(S['land'], 3, 0, 'out', '', 0))
def meet(c, me, fs, X, H, T=11):                     # who was thrown up comes from three sides, meets over the turf, shell on shell, and is off again three ways
    W = [(f.x, f.lift, f.y, f.turn) for f in fs]; to = ((0, -11), (-13, 2), (13, 2))
    for f in fs: f.tok = object(); f.grip = True; f.way = None; f.vx = f.vu = f.spin = 0
    for k in range(T):
        t = (k + 1) / T; e = 1 - (1 - t) ** 2.4; h = t ** 1.5
        for i, (f, (x, l, y, a)) in enumerate(zip(fs, W)): f.stunned = 30; f.x = lerp(x, X + to[i][0], h if i else t); f.lift = lerp(l, H + to[i][1], e if i else t); f.y = lerp(y, me.y - 1, t); f.turn = a + (16, 13, -13)[i] * (k + 1)
        yield
    for i, f in enumerate(fs): struck(f); f.grip = True; shards(c, me, f, (-90, 165, 15)[i] if me.f > 0 else (-90, 15, 165)[i], 2, 1.1)
    c.stop = max(c.stop, 2); c.jolt = 6; yield
    for i, f in enumerate(fs): fly(c, me, f, (.4, -4.4, 4.4)[i], (-.6, .9, 1.2)[i], (9, -16, 16)[i], high=(2, 4, 6)[i])
def climb(c, me, f, n=4, step_=9):                   # held at 3: every knee takes them both higher off the grass
    for i in range(n): keys.stage(min(3, i + 1)); f.hot = 24; yield from knee(c, me, f, (1, 2, 3, 2, 3)[i], None, wait=3, held=0, end=0, lift=(i + 1) * step_, up=4, whip=16)
def step_in(c, me, x, y, n=5):                       # quick in, both hands out
    a, x0, y0 = me.p, me.x, me.y; me.calm = False
    for i in range(n): t = EASE['out']((i + 1) / n); me.p = a.mix(S['reachin'], t); me.x = lerp(x0, x, t); me.y = lerp(y0, y, t); me.smear = 'N' if i > 1 else ''; yield
    me.smear = ''
def later(n, fn):                                    # fn after n frames, beside what goes on
    for _ in range(n): yield
    fn()
def reset(me, x, v=2.4): return me.go(x - me.x, v, turn=False) if abs(me.x - x) > 2 else me.settle(5)
def b_light(level):
    c = Turf(); me = Clinch(c, 88, 80, level, (2, 3, 3)[level - 1]); air(c, me); R = Ring(c, me, level); D = DEEP[level - 1]
    def start(): keys.say('his posts and their line round the place'); yield from me.stand(2); yield from R.shrug(); keys.stick(1)
    def end(): keys.stick(); me.dir = 'right'; yield from reset(me, 88); me.x = 88; yield from R.fetch(); yield from me.stand(4)
    def hold_(f, seq):
        keys.press('light', 3); yield from grab(c, me, f, None)
        for i, n in enumerate(seq): keys.stage(min(3, i + 1)); yield from knee(c, me, f, n, None, wait=4, held=1, lift=(0, 3, 9, 13)[i], up=4 + 2 * i, whip=8 + 6 * i)
    def g1():
        a = foe_(c, 190, 116, 21, y=79); a.way = None; c.go(later(7, lambda: setattr(a, 'way', (116, 79)))); yield from start()
        while a.x > 119: yield
        keys.say('light: both hands on it, a knee'); yield from grab(c, me, a); yield from knee(c, me, a, 1, None); keys.say('light again: the other knee'); b = foe_(c, 200, 114, 36, y=79); yield from knee(c, me, a, 2); keys.say('the third breaks it'); yield from knee(c, me, a, 3, react=lambda: fly(c, me, a, 2, 4.2, 15, high=14)); keys.stick(); yield from me.settle(5)
        while b.x > me.x + 32: yield
        keys.stick(1); keys.say('held: he holds on, each knee higher'); yield from hold_(b, (1, 2, 3)); keys.say('let go: off with it, his whole body'); keys.let('light'); yield from shove(c, me, b, lambda: fly(c, me, b, 5.4, 2.2, 18)); yield from end()
    def g2():
        a = foe_(c, 200, 60, 48, y=79); a.speed = 3.2; a.way = None; c.go(later(8, lambda: setattr(a, 'way', (60, 79)))); yield from start(); keys.say('one comes running: he leaps to meet it')
        while a.x > me.x + 66: yield
        keys.tap('light'); yield from flyknee(c, me, a, 3, me.x + 14, 9, 7, lambda: fly(c, me, a, 1, 3.1, 8, stop=2, die=0), sink=5, held=3)
        while a.lift > 22 or a.vu > 0: yield
        keys.say('down into his hands: the other knee'); yield from grab(c, me, a, 'light'); yield from knee(c, me, a, 2, None, held=1); b = foe_(c, 186, 126, 24, y=79); keys.say('the third sends it up'); yield from knee(c, me, a, 3, held=1, react=lambda: fly(c, me, a, 1.5, 4.6, 12, high=15)); yield from me.settle(4)
        while b.x > me.x + 31: yield
        d = foe_(c, -16, me.x - 70, 44, y=79); keys.stick(1); keys.say('held: he holds on, the knees go on'); yield from hold_(b, (1,)); keys.stick(-1); keys.say('one at his back: round with it'); yield from round_(c, me, b); keys.stage(3); yield from knee(c, me, b, 3, None, held=1)
        keys.say('let go: into the next one'); keys.let('light'); yield from shove(c, me, b, lambda: c.go(into(b, d))); keys.stick(); yield from me.settle(4); yield from end()
    def into(b, d):
        d.way = None; w = me.f; b.tok = object(); yield; yield
        while (d.x - b.x) * w > 15: b.x += w * min(6, (d.x - b.x) * w - 14.9); b.lift = max(3, b.lift - 2); b.turn += 14 * w; yield
        shards(c, me, d, 10, 5, 1.2); c.stop = 2; fly(c, me, d, 3 * w, 3.4, 16 * w, stop=2, high=8); fly(c, me, b, 1.2 * w, 4.4, -14 * w, high=8)
    def g3():
        a = foe_(c, 184, 116, 19, y=79); b = foe_(c, -16, 60, 27, y=79); a.way = b.way = None; yield from start(); a.way = (116, 79); b.way = (60, 79)
        while a.x > 120 or b.x < 56: yield
        keys.say('light: one in each hand, a knee each'); E = []; yield from clap(c, me, b, a, then=lambda: (E.append(foe_(c, 190, 114, 21, y=79)), keys.say('and he claps them together'))); e = E[0]; yield from me.settle(4)
        while e.x > me.x + 32: yield
        keys.press('light', 3); keys.stick(1); keys.say('held: every knee takes them higher'); yield from grab(c, me, e, None); yield from climb(c, me, e, 3, 8); keys.let('light'); keys.say('let go at the top'); keys.stick(0, -1)
        yield from knee(c, me, e, 3, None, wait=3, held=3, lift=31, react=lambda: fly(c, me, e, 3, 1.6, 16, stop=1, high=8)); R.hit(me.x + 17, 5); yield from me.settle(5); yield from end()
    return film(c, (g1, g2, g3)[level - 1](), (8, 4, 8)[level - 1], 210)
def b_heavy(level):
    X0 = 76; c = Turf(); me = Clinch(c, X0, 80, level, 0); air(c, me); R = Ring(c, me, level, True); D = DEEP[level - 1]
    def home_(): keys.stick(); me.dir = 'right'; yield from reset(me, X0); me.x = X0
    def g1():
        a = foe_(c, 190, 102, 26, y=79); keys.say('his posts and their line round the place'); yield from me.stand(6); keys.stick(1)
        while a.x > 107: yield
        keys.say('light: both hands on it, a knee'); yield from grab(c, me, a); yield from knee(c, me, a, 1, None); keys.stick(-1); keys.say('heavy after one: round his hip'); yield from hip(c, me, a)
        R.hit(a.x, D, body=a, react=lambda: fly(c, me, a, -2.6, 4.2, -15)); keys.say('the turf gives, and throws it out'); d = foe_(c, 184, 102, 42, y=79); yield from stay(me, 'hipout', 7); me.dir = 'right'; keys.stick(1)
        while d.x > me.x + 31: yield
        keys.press('heavy', 3); keys.say('heavy held: all three, and up with it'); yield from thrice(c, me, d); keys.say('let go: over his head, into the turf'); keys.let('heavy'); yield from down(c, me, d); R.hit(d.x, D + 3, body=d, react=lambda: fly(c, me, d, 1.2, 5.6, 15, high=16), wide=1.2); yield from me.play(Key(S['drive'], 7, 0, 'line')); yield from me.play(Key(S['clutch'].but(near=(-8, -8), far=(14, -11)), 5, 0, 'both')); yield from home_()
        while not d.hidden: yield
    def g2():
        a = foe_(c, 190, 102, 26, y=79); keys.say('his posts and their line round the place'); yield from me.stand(6); keys.stick(1)
        while a.x > 107: yield
        keys.say('light, light: two knees'); yield from grab(c, me, a); yield from knee(c, me, a, 1, None, held=1); yield from knee(c, me, a, 2, held=1); keys.stick(-1); keys.say('heavy after two: over his back'); yield from back(c, me, a)
        R.hit(a.x, D, body=a, react=lambda: fly(c, me, a, .8, 4.2, 14, die=0)); yield from me.play(Key(S['cast'], 6, 0, 'line')); keys.say('the turf hands it back'); yield from me.play(Key(S['clutch'].but(near=(8, -12), far=(13, -17), lean=-.06), 6, 0, 'both'))
        e = foe_(c, -14, me.x - 66, 50, y=74); d = foe_(c, 190, me.x + 40, 60, y=78); yield from wait_(a, 24)
        keys.press('heavy', 3); keys.stage(2); keys.say('held: the third, and up with it'); yield from grab(c, me, a, None); keys.stage(3); yield from knee(c, me, a, 3, None, held=1); yield from up(c, me, a); yield; yield
        keys.say('let go: down between the two'); keys.let('heavy'); yield from down(c, me, a); R.hit(a.x, D + 3, body=a, react=lambda: c.go(meet(c, me, (a, e, d), a.x + 6, 49)), wide=1.2); yield from me.play(Key(S['drive'], 7, 0, 'line')); keys.say('who stood there goes up too, and they meet'); yield from me.play(Key(S['clutch'].but(near=(-8, -8), far=(14, -11), head=(0, -1)), 6, -3, 'both'))
        while not (a.hidden and d.hidden and e.hidden): yield
        yield from home_(); yield from me.stand(8)
    def g3():
        a = foe_(c, -14, 52, 21, y=79); a.dir = 'right'; b = foe_(c, 190, 100, 27, y=79); keys.say('his posts and their line round the place'); yield from me.stand(6)
        while a.x < 46 or b.x > 106: yield
        keys.say('one in each hand, a knee each'); yield from knees2(c, me, a, b); keys.say('heavy: one over each shoulder'); yield from fling(c, me, a, b, R, D)
        R.hit(a.x, D, body=a, react=lambda: fly(c, me, a, -.3, 4.4, -14, die=0)); yield from me.play(Key(S['cast'], 6, 0, 'line'), Key(S['clutch'].but(near=(8, -12), far=(13, -17), lean=-.06), 5, 0, 'both')); yield from wait_(a, 24)
        keys.press('heavy', 3); keys.stage(2); keys.say('out of the air, and held: the third'); yield from grab(c, me, a, None); keys.stage(3); yield from knee(c, me, a, 3, None, held=1); yield from up(c, me, a); keys.stick(0, 1); keys.let('heavy'); keys.say('his turf throws him up with it')
        me.held = a; R.hit(me.x, 5, wide=1.3, bow=2); yield from wrestle(c, me, a, (3, 'sunk', 1, (21, 90, 26, 180), 'both', 0, -4), (8, 'hoist', 1, HOLD, 'out', 0, 78), wind=False); yield from wrestle(c, me, a, (5, 'arch', 1, (23, 100, 28, 180), 'line', 0, 86), (5, 'drive', 1, (30, -26, 15, 196), 'into', 5, 0)); keys.say('and down with it from up there'); struck(a, 60); a.grip = True; me.held = None; me.p = S['kneel']; me.kn = KNEEL
        c.jolt = 8; c.stop = 3; shards(c, me, a, 60, 6, 1.4); R.hit(a.x, D + 2, body=a, react=lambda: gone(c, a, 1), wide=1.3, bow=2.6); yield from me.play(Key(S['kneel'], 15, 0, 'line')); me.kn = None; yield from me.play(Key(S['clutch'].but(near=(-8, -8), far=(14, -11)), 7, 0, 'both')); yield from home_()
    return film(c, (g1, g2, g3)[level - 1](), 14, 210)
def thrice(c, me, f):                                # held: he gives it all three without a pause, and has it over his head
    yield from grab(c, me, f, None)
    for n in (1, 2, 3): keys.stage(n); yield from knee(c, me, f, n, None, wait=3, held=0, end=0)
    yield from up(c, me, f)
def tip_over(c, me, B, R, n=10, deep=14, react=None, haul_=36):              # from behind, both hands on its shoulders: he goes back a step at a time and it comes over backward, off its feet, onto the turf before him
    w = me.f; me.held = B; B.grip = True; x0, m0 = B.x, me.x; a = me.p
    for i in range(n):
        t = EASE['into']((i + 1) / n); u = (i + 1) / n; B.turn = -118 * w * t; B.x = x0 - 9 * w * t; B.lift = 9 * math.sin(math.pi * min(1, t * 1.1)) * .8; me.x = m0 - haul_ * w * u ** 1.5; me.held = B if u < .86 else None; me.p = a.mix(S['haul_'], min(1, u * 2)); B.stunned = 60; yield
    me.held = None; B.flash = 1; me.p = S['haul_']; shards(c, me, B, 60, 5, 1.3); R.hit(B.x, deep, wide=1.3, body=B, react=react)
S['haul_'] = S_(lean=-.04, sink=-7, hands=G, feet=((-12, 0), (8, 0)), knee=(-.5, -.6))
def charge(c, me, B, to, v=3.4, lane=99, wait=0, stop=lambda: False):      # the big one runs down a lane of its own, past him, brakes and turns up behind him
    for _ in range(wait): yield
    B.grip = True; B.y = lane; B.dir = 'left'
    while B.x > to: k = min(1, max(.25, (B.x - to) / 26)); B.x -= v * k; B.steps += 1; B.lean = -.14 * k; B.way = (B.x, B.y); B.y = lerp(80, lane, clamp((B.x - to) / 14, 0, 1)); c.dust(B.x + 9, B.y, 4, 1) if B.steps % 5 == 0 else 0; yield
    B.lean = 0; B.way = None; B.y = 79
def aside(c, me, n=7, y=64): me.calm = False; yield from me.step(me.x + 3, y, n)      # up the field, out of its lane: its horn goes by before his feet
def thrown_up(c, me, B, vx=.5):                      # the turf throws up even that: it hangs in the air, turns, and breaks as it comes down
    B.grip = True; vu = 6; B.lift = max(0, B.lift)
    while vu > -3.4: B.lift += vu; vu -= .42; B.turn += 8 * (1 if vx > 0 else -1); B.x += vx; B.stunned = 40; yield
    c.stop = 2; shards(c, me, B, 90, 6, 1.4); gone_big(c, B, 1 if vx > 0 else -1)
WAIT = S_(near=(-14, -5), far=(15, -6), hands=('claw', 'claw'), elbow=(1, -1), feet=((-9, 0), (8, 0)))      # he lets it pass: both hands low and wide, his face free (before it a stranger saw him drink)
def b_big(level):
    c = Turf(); me = Clinch(c, 104, 80, level, 0); air(c, me); R = Ring(c, me, level, True); B = Foe(c, 200, 99, big=True)
    def g():
        keys.say('his posts and their line round the place'); c.go(charge(c, me, B, 84, wait=8)); yield from me.stand(10)
        while B.x > me.x + 62: yield
        keys.say('a big one: he lets it run past'); keys.stick(0, -1); yield from aside(c, me); yield from me.play(Key(WAIT, 3, 0, 'both'))
        while B.x > me.x - 14: yield
        me.dir = 'left'; yield from me.play(Key(WAIT.but(sink=-7, lean=.1), 3, 0, 'both'))
        while B.x > 84: yield
        keys.stick(-1); keys.say('from behind, by its shoulders: a knee'); me.held = B; yield from step_in(c, me, B.x + 25, 80); f = B; f.q = (25, 0, 14, 0)
        for n in (1, 2, 3): keys.say('another, and another') if n == 2 else 0; yield from knee(c, me, B, n, 'light', wait=4, held=1, lift=0)
        keys.tap('heavy'); keys.stick(1); keys.say('heavy: over backward, into the turf'); yield from tip_over(c, me, B, R, 11, react=lambda: c.go(thrown_up(c, me, B, -.4))); c.jolt = 7; c.stop = 3; yield from me.play(Key(S['haul_'].but(near=(12, -9), far=(16, -12)), 7, -2, 'out')); keys.stick(); keys.say('the turf throws up even that'); yield from me.settle(6)
        while not B.hidden: yield
        yield from me.stand(10); me.dir = 'right'; yield from reset(me, 104); me.x = 104; yield from me.stand(13)
    return film(c, g(), 16, 210)
def inline(c, me, R, f, x, back_=4):                 # thrown into the line on the far side: it takes it, bags, holds it 3 frames and gives it back twice as fast
    f.tok = object(); f.grip = True; x0, y0, l0, a = f.x, f.y, f.lift, f.turn; w = me.f; yl = R.P[0][1]
    for k in range(6): t = (k + 1) / 6; f.x = lerp(x0, x, t); f.y = lerp(y0, yl + 1, t); f.lift = lerp(l0, 8, t) + 10 * math.sin(math.pi * t); f.turn = a + 200 * t * w; f.stunned = 40; yield
    for k, z in enumerate((6, 11, 14, 13)): R.bag = (f.x + 1 * w, 31 + z); f.lift = 7 + z; R.d = 0; f.stunned = 40; c.jolt = max(c.jolt, 2) if k == 0 else c.jolt; yield
    R.bag = None; R.ring = 1; x0, y0, l0, x1 = f.x, f.y, f.lift, me.x + 24 * w
    for k in range(back_): t = (k + 1) / back_; f.x = lerp(x0, x1, t); f.y = lerp(y0, me.y - 1, t); f.lift = lerp(l0, 18, t); f.turn -= 40 * w; f.stunned = 40; yield
def b_fight(level):
    c = Turf(); me = Clinch(c, 88, 80, level, 0); air(c, me); R = Ring(c, me, level, True); D = DEEP[level - 1]; a = foe_(c, 206, 116, 21, y=79); e = foe_(c, -30, 54, 36, y=90); B = Foe(c, 226, 79, big=True); S1 = []
    def rush():
        B.dir = 'left'; B.x = 206
        for _ in range(60):
            if B.x < me.x + 30: break
            B.grip = True; B.x -= 3.4; B.steps += 1; B.lean = -.14; B.way = (B.x, B.y); yield
        B.lean = 0
        for i in range(34): B.way = (B.x, B.y); B.x += (0, 0, 1)[i] if i < 3 else 2.6; B.steps += 1; yield
    def g():
        keys.say('the clinch'); yield from me.stand(3); keys.stick(1)
        while a.x > 122: yield
        yield from grab(c, me, a); yield from knee(c, me, a, 1, None, held=0); c.go(rush()); keys.stick(-1); keys.say('one knee, and round his hip'); yield from hip(c, me, a); e.way = None; R.hit(a.x, D, (e, -.6, 5.6), body=a, react=lambda: fly(c, me, a, -2.6, 4.6, -15), wide=1.2); yield from me.play(Key(S['cast'], 4, 0, 'line')); keys.stick(); keys.say('and the big one is on him')
        X = me.x - 26; s1 = foe_(c, -14, X - 27, 14, y=79); s1.way = None; s2 = foe_(c, 176, X + 30, 18, y=90); s2.way = None
        def go2(): s1.way = (X - 27, 79); s2.way = (X + 28, 79); s2.speed = 4.8
        c.go(later(7, go2)); yield from taken(c, me, B, X); keys.stick(1)
        while s1.x < me.x - 32 or s2.x > me.x + 34: yield
        keys.say('one in each hand'); B.x = 212; B.lean = 0; c.go(charge(c, me, B, 62, v=5, wait=3)); keys.say('one let go, the other thrown after it'); yield from after_(c, me, s1, s2); keys.stick(0, -1)
        while B.x > me.x + 66: yield
        keys.say('the big one again: past it'); yield from aside(c, me, 5)
        while B.x > me.x - 12: yield
        me.dir = 'left'; keys.stick(-1); yield from me.play(Key(S['clutch'], 2, 0, 'both')); me.held = B
        while B.x > 63: yield
        yield from step_in(c, me, B.x + 25, 80, 4); B.q = (25, 0, 14, 0); p = foe_(c, 190, 124, 32, y=79); yield from knee(c, me, B, 3, 'light', wait=3, held=0, lift=0)
        keys.tap('heavy'); keys.say('over backward, into the turf'); yield from tip_over(c, me, B, R, 8, react=lambda: gone_big(c, B, -1), haul_=15); yield from me.play(Key(S['haul_'].but(near=(12, -9), far=(16, -12)), 4, -2, 'out')); me.dir = 'right'; keys.stick(1)
        while p.x > me.x + 34: yield
        keys.press('heavy'); keys.say('the last: into the line'); yield from grab(c, me, p, None); me.held = None; keys.let('heavy'); c.go(inline(c, me, R, p, min(me.x + 32, 131))); yield from me.play(Key(S['push'], 2, 3, 'snap', 'nf'), Key(S['push'], 3, 0, 'out'), Key(S['cock'].but(near=(10, -20), far=(14, -23)), 3, -11, 'both')); keys.say('it gives it back, into his knee'); keys.tap('light')
        yield from flyknee(c, me, p, 3, me.x + 2, 5, 7, lambda: fly(c, me, p, 5.6, 2, 18, stop=2, high=4), sink=4, held=4); c.jolt = 6; keys.say('the clinch'); keys.stick(); yield from reset(me, 88, 3); me.x = 88
        while not p.hidden: yield
    return film(c, g(), 12, 230)
