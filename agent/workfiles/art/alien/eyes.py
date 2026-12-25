# eyes.py: the Lure's small eyes as shots (the user 2026-12-25: "include smearing and effects to the small eyes tho to make visually clear that they are projectiles and
# do damage"). the scenes of lure3.py and lastone.py play as they are, twice: once blind to learn every flight and hit, once with the eyes drawn anew. nothing of theirs is
# moved, not one die is thrown more; from the frame heavy is let go every px is theirs. each eye is a comet: 1 water 2 gold and fire 3 black with a gold edge
import functools, moves, keys, lure as base, lure3, lastone
from lure import *
class Blind:                                         # a scene that takes what is drawn and shows nothing
    def put(s, *a, **k): pass
    flat = over = put
class Aside:
    def __init__(s, sc, dx, du): s.sc, s.dx, s.du = sc, dx, du
    def put(s, cell, x, y, lift=0, **k): s.sc.put(cell, x + s.dx, y, lift=max(2, lift + s.du), **k)
class Spy:                                           # the stage, and what a foe laid on it
    def __init__(s, sc): s.sc, s.got = sc, None
    def __getattr__(s, n): return getattr(s.sc, n)
    def put(s, cell, x, y, lift=0, **k): s.got = s.got or (cell.px, round(x), round(y - lift)); s.sc.put(cell, x, y, lift=lift, **k)
BLIND = Blind(); INF = 10 ** 6; NONE = Cell({})
# the tape: what the scene did, frame by frame
class Tape:
    def __init__(s): s.at = []; s.flights = []; s.free = INF; s.body = {}
def played(fn, level, tape, style=None):
    """fn(level) with every flight written to tape, or, with a style, drawn by it"""
    show = style is not None; keep = []; ctx = [None]
    def patch(o, k, v): keep.append((o, k, o[k] if isinstance(o, dict) else getattr(o, k))); o.__setitem__(k, v) if isinstance(o, dict) else setattr(o, k, v)
    def mute(c, n0):
        for b in c.bits[n0:]:
            if show and c.t + b.life + 1 < tape.free and b.ramp == RAMP_FLY[level]: b.cell = lambda: NONE
    def flight(c, L, kind): F = dict(lamp=L.i, kind=kind, t0=c.t, t1=c.t, hits=[]); tape.flights.append(F) if not show else 0; return F
    def watched(c, g, F):
        while True:
            was = ctx[0]; ctx[0] = F; n = len(c.each)
            try: next(g)
            except StopIteration: return
            finally:
                ctx[0] = was
                if show:
                    for i in range(n, len(c.each)): c.each[i] = quiet(c, c.each[i])
            F['t1'] = c.t; yield
    def quiet(c, d):
        def f(sc, t): n = len(c.bits); d(sc if t >= tape.free else BLIND, t); mute(c, n)
        return f
    def send(c, L, x, *a, **k): return (yield from watched(c, lure3_send(c, L, x, *a, **k), flight(c, L, 'out')))
    def back(c, L, *a, **k): return (yield from watched(c, base_back(c, L, *a, **k), flight(c, L, 'home')))
    def stream(c, x, y, *a, **k):
        if k.get('out'): return (yield from base_stream(c, x, y, *a, **k))
        L = min((q for q in c.lu.lamps if q.out), key=lambda q: math.hypot(q.x - x, q.y - y)); return (yield from watched(c, base_stream(c, x, y, *a, **k), flight(c, L, 'coat')))
    def sting(c, o, *a, **k):
        n = len(c.bits); base_sting(c, o, *a, **k)
        if ctx[0] is not None: ctx[0]['hits'].append((c.t, c.foes.index(o))); mute(c, n)
    def last(c, *a, **k):
        if not show: tape.free = c.t
        return (yield from last_(c, *a, **k))
    def draw(s, sc, t):
        if show: style.saw.append([(o.x, o.y, o.lift, o.high, o.hidden or bool(o.grip), o.big) for o in s.c.foes])      # for same.py: the foes went as they do
        if show and t < tape.free: return style.lamps(s, sc, t)
        if not show: tape.at.append(dict(lamps=[(L.x, L.y, L.up, L.out, L.hide) for L in s.lamps], home=[s.home(L.i) for L in s.lamps], me=(s.me.x, s.me.y, s.me.f), foes=[(o.x, o.y, o.lift, o.high, o.hidden or bool(o.grip), o.big) for o in s.c.foes]))
        lure_draw(s, sc, t)
    def begin(*a, **k):
        c, me, lu = start_(*a, **k)
        if not show: return c, me, lu
        style.begin(c, tape, level); m_ = me.draw
        def him(sc): x = me.x; me.x += style.recoil(c.t) if c.t < tape.free else 0; m_(sc); me.x = x
        me.draw = him; return c, me, lu
    def foe(s, c, *a, **k):
        prey_(s, c, *a, **k); d_ = s.draw
        def seen(sc):
            q = Spy(sc); d_(q); j = c.foes.index(s); was = tape.body.get((j, c.t - 1))
            if q.got: tape.body[j, c.t] = (was[0], *q.got[1:]) if s.burn and was else q.got      # its flames are no part of it
        if not show: s.draw = seen; return
        def f(sc):
            i = c.foes.index(s); x, w = s.x, s.flash
            if c.t < tape.free: s.x += style.jolt(i, c.t); s.flash = 2 if style.struck(i, c.t) else w
            d_(sc); s.x, s.flash = x, w
        s.draw = f
    lure3_send, base_back, base_stream, base_sting, last_, lure_draw, start_, prey_ = lure3.send, base.back, base.stream, base.sting, lastone.last, Lure.draw, base.start, Prey.__init__
    patch(lure3.NEW, 'send', send); patch(lure3, 'send', send); [patch(m, 'back', back) for m in (base, lure3, lastone)]; [patch(m, 'stream', stream) for m in (lure3, lastone)]; [patch(m, 'sting', sting) for m in (base, lure3)]
    patch(lastone, 'last', last); patch(Lure, 'draw', draw); [patch(m, 'start', begin) for m in (base, lure3, lastone)]; patch(Prey, '__init__', foe)
    try: return fn(level)
    finally: [o.__setitem__(k, v) if isinstance(o, dict) else setattr(o, k, v) for o, k, v in reversed(keep)]
from show import RAMP
RAMP_FLY = {l: RAMP.get(FLY[l], FLY[l]) for l in FLY}
# the way of an eye: knots in time, a smooth curve through them, and at rest the scene's own place with the swing of the brake on it
def hermite(K, t, soft_=.35, end=.8):
    """K: (t, (x, y, up)[, 'stop' or 'go'])"""
    if t <= K[0][0]: return K[0][1]
    if t >= K[-1][0]: return K[-1][1]
    def tan(i, out_):
        h = K[i][2] if len(K[i]) > 2 else None
        if h == 'go' or h == 'stop' and out_: return (0, 0, 0)      # it sticks, and tears itself loose
        a, b = K[max(0, i - 1)], K[i if h == 'stop' else min(len(K) - 1, i + 1)]; k = 1.3 if h == 'stop' else soft_ if i == 0 else end if i == len(K) - 1 else 1; return tuple(k * (q - p) / (b[0] - a[0]) for p, q in zip(a[1], b[1]))
    i = max(j for j in range(len(K) - 1) if K[j][0] <= t); h = K[i + 1][0] - K[i][0]; s = (t - K[i][0]) / h; A, B = tan(i, True), tan(i + 1, False); s2, s3 = s * s, s ** 3
    return tuple((2 * s3 - 3 * s2 + 1) * p + (s3 - 2 * s2 + s) * h * a + (3 * s2 - 2 * s3) * q + (s3 - s2) * h * b for p, q, a, b in zip(K[i][1], K[i + 1][1], A, B))
def u_low(p): return p[2] < 12
def ribbon(way, w, paint):                           # way: px a half step apart, the head first; w(s) half its width s px behind; paint(s, v from -1 to 1) -> letter
    px = {}; n = len(way)
    for i, (x, y) in enumerate(way):
        a, b = way[max(0, i - 2)], way[min(n - 1, i + 2)]; m = math.dist(a, b) or 1; nx, ny = (b[1] - a[1]) / m, (a[0] - b[0]) / m; s = i / 2; W = w(s)
        if W <= 0: continue
        for j in range(-math.ceil(W * 2), math.ceil(W * 2) + 1):
            v = j / 2
            if abs(v) > W: continue
            q = round(x + nx * v), round(y + ny * v)
            if q not in px:
                c = paint(s, v / W)
                if c: px[q] = c
    return px
def lens(ang, a, b, paint, at=(0, 0)):               # the eye's own shape: two bows that meet in a point at each end; paint(u, v) both -1 to 1
    def f(u, v): e = b * (1 - (u / a) ** 2) if abs(u) < a else -1; return paint(u / a, v / max(.3, e)) if abs(v) <= e else None
    return shape(f, ang, (a, b), at)
def thrown(sc, k, n, x, y, up, ang, wide, speed, seed, draw, g=.16, z=8):      # n pieces off one place, their ways known beforehand; draw(j, k, angle) -> px
    for j in range(n):
        a = math.radians(ang + wide * ((j + .5) / n - .5) + 14 * (noise2(j, seed) - .5)); v = speed * (.6 + .6 * noise2(j, seed, 2)); q = (1 - .86 ** k) / .14; dx, du = math.cos(a) * v * q, -math.sin(a) * v * q + 1.1 * k * .5 - g * k * k * .5
        if up + du < 0: continue
        va, vb = math.cos(a) * v * .86 ** k, math.sin(a) * v * .86 ** k - .55 + g * k; px = draw(j, k, math.degrees(math.atan2(vb, va)))
        if px: sc.put(Cell(px, True), x + dx, y, lift=up + du, shadow=False, z=z)
IRIS = {1: 'yb', 2: 'so', 3: 'so'}; LID = {1: 'bb', 2: 'ow', 3: 'sk'}; SHADE = {1: 'W', 2: 's', 3: 'y'}      # iris and its rim; the lid's lit edge and its body; the white under the lid
def eyed(l, af, ab, up, dn, look=(0, 0), r=2.9, open_=1.0, lid=1.6, slit=1.1, p=1.8, lean=0):
    """an eye that is wide and has corners: f(u, v) -> letter. af, ab its corners ahead and behind, up, dn its bows; open_ 0 to 1 how far the upper lid is off the lower"""
    r *= .88 if l == 1 else 1
    def f(u, v):
        A = af if u > 0 else ab; m = 1 - (max(0, abs(u) - .8) / A) ** p if abs(u) < A else -1
        if m <= 0 or v < -up * m - .01 or v > dn * m + .01: return
        edge = lerp(dn * m + .3, -up * m + lid * m ** .5, open_) + lean * u / A
        if v < edge: return ('W' if l == 1 else 's') if open_ < .2 and abs(v - dn * m * .45) < .55 and m > .25 else LID[l][0] if v > edge - 1 else LID[l][1]
        d = math.hypot(u - look[0], (v - look[1]) * .92); q = 1 - ((v - look[1]) / (r + .3)) ** 2
        if q > 0 and abs(u - look[0]) < slit * q + .15: return 'k'
        if d < r: return IRIS[l][0] if d < r - .9 else IRIS[l][1]
        return SHADE[l] if v < edge + 1 and l != 3 or v > dn * m - .8 else 'W'
    return f
def aimed(f, ang, box):                              # turned to ang, never on its head: its upper lid stays above
    if math.cos(math.radians(ang)) >= 0: return shape(f, ang, box)
    return {(-x, y): v for (x, y), v in shape(f, 180 - ang, box).items()}
def eyeball(l, ang, a, b, lean=0):      # the eye in flight: its corner is its point, slit and iris ahead; lean: its lid drawn down ahead
    return rim(aimed(eyed(l, a, a * .82, b, b * .92, (1, .2), min(3, b * .8), 1, (1.1, 2, 1.5)[l - 1] + lean * .5, 1.2, 2.2, lean), ang, (a, b)), 'k')
def lick(Q, n0, n1, off, w, paint, loose=False):     # a torn piece of a smear along its way, off(m) px aside; loose: it hangs on nothing, pointed at both ends
    out = []; N = len(Q)
    for i in range(max(0, n0), min(N, n1)):
        a, b = Q[max(0, i - 3)], Q[min(N - 1, i + 3)]; m = math.dist(a, b) or 1; o = off((i - n0) / max(1, n1 - n0)); out.append((Q[i][0] + (b[1] - a[1]) / m * o, Q[i][1] - (b[0] - a[0]) / m * o))
    L = max(1, len(out) / 2); return ribbon(out, lambda q: w * math.sin(math.pi * min(1, q / L) ** .7) ** 1.4 - .1 if loose else w * max(0, 1 - q / L) ** .85 + .25, lambda q, v: '!' if q > L - 2.6 and L > 5 else paint(q / L, v)) if len(out) > 3 else {}
def edged(parts, e):                                 # each piece with its own dark edge, no edge over another's light
    px = {}; [px.update({a: e for a, v in q.items() if v == '!'}) for q in parts]; parts = [{a: v for a, v in q.items() if v != '!'} for q in parts]      # ! a tip: it runs out thin, the edge ends no piece in a knob
    [px.update(rim(q, e)) for q in parts if q]; [px.update(q) for q in parts]; return px
def level_(g, most=32):                              # an eye is wide: whatever way it came, it opens no steeper than this
    g = (g + 180) % 360 - 180; return max(-most, min(most, g)) if abs(g) <= 90 else 180 + max(-most, min(most, (g + 360) % 360 - 180))
def flung(l, f_, a, b, g, w, turn, ahead, aside):      # a lid torn off, f_ -1 the upper, 1 the lower: a bow thick in its middle, hollow to the eye it was on
    ca, sa = math.cos(math.radians(g)), math.sin(math.radians(g)); nx, ny = (-sa * w, ca * w)      # n points down
    def paint(p, v):
        r = v * f_
        if r < -.2 + .5 * (1 - p * p): return
        return LID[l][0] if r < .62 else 'bwk'[l - 1]
    ang = g + turn * f_ * w * -1; return lens(ang, a, b * 2, lambda p, v: paint(p, v * (1 if math.cos(math.radians(ang)) >= 0 else -1)), (round(ca * ahead + nx * aside * f_), round(sa * ahead + ny * aside * f_)))
def bowed(a, b, bow):                                # a bent way from a to b, half a px a step, b first
    n = max(4, round(math.dist(a, b) * 2)); m = math.dist(a, b) or 1; nx, ny = -(b[1] - a[1]) / m, (b[0] - a[0]) / m; return [(lerp(b[0], a[0], i / n) + nx * bow * math.sin(i / n * math.pi), lerp(b[1], a[1], i / n) + ny * bow * math.sin(i / n * math.pi)) for i in range(n + 1)]
def wound(k, w):                                     # 3: the hole it went in by is an eye of the deep, it looks after the one that made it, and shuts
    b = 2.6 if k < 13 else 2.6 - (k - 13) * .35
    return rim(lens(-8 * w, 5.4, max(.6, b), lambda p, v: 'k' if abs(p - .2 * w) < .16 else 's' if abs(p - .2 * w) < .42 else 'W' if b > 1 else 'k'), 'k')
def way_ang(P, i): a, b = P[min(len(P) - 1, i + 6)], P[max(0, i - 1)]; return math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
def g_up(g): return math.cos(math.radians(g)) < 0
def flame(x, y, g, n, w0):
    px = {}; a = math.radians(g)
    for i in range(round(n * 2)):
        m = i / max(1, n * 2); w = w0 * (1 - m) ** .8; X, Y = x + math.cos(a) * i / 2, y + math.sin(a) * i / 2 - 2.5 * m * m
        for d in range(-3, 4):
            if abs(d) <= w and (round(X), round(Y + d)) not in px or d == 0: px[round(X + d * abs(math.sin(a))), round(Y + d * abs(math.cos(a)))] = 's' if m < .4 and abs(d) < 2 else 'o' if m < .75 else 'r'
    return px
def shard(l, a, k, n, j):                            # a torn piece of an eye: a sliver along its way
    if k >= n - j % 3: return
    r = (5 - k * .35) * (1 if j % 2 else .75)
    if r < 1.2: return
    return rim(lens(a, r, 1.5 if k < 4 else 1, lambda p, v: ('W' if p > -.2 else 'y') if l == 1 else ('W' if p > .3 else 's' if p > -.3 else 'o') if l == 2 else ('W' if p > .4 else 's')), 'nkk'[l - 1])
def mood(t, i, F):                                   # how far it is open: a quick blink, and every while it stares: still armed
    d = t - F['tE']; m = (t + i * 13) % 38
    return .1 if int(d) == 8 or m == 18 and d > 9 else .7 if int(d) == 9 or m in (17, 19) else 1 if d < 5 or 20 <= m < 28 else .86
def little(l, look, o, a=4.6, up=3.4, dn=2.8, lid=1.3):   # the eye of his crest, no bigger than it was there: 11 px with its edge
    return rim(aimed(eyed(l, a, a, up, dn, (look[0] * .6, look[1] * .5), 2.4, o, lid, .8 if o < 1 else .6, 2), 0, (a, 4)), 'k')
DISC, WIDE = ([(a, b) for a in range(-9, 10) for b in range(-7, 8) if (a / p) ** 2 + (b / q) ** 2 <= 1] for p, q in ((7.4, 5.4), (9.4, 7.4)))
class Comet:
    """the eyes in one playing of a scene: their ways and hits off the tape, then every frame drawn. an eye stretches along its way, slit ahead, its light is torn off it in licks"""
    def begin(s, c, tape, l):
        s.c, s.T, s.l = c, tape, l; s.saw = []; s.dips = {}; s.ways = {}; s.hits = []; s.births = []; n = len(tape.at) - 1; s.end = n
        for i in range(l): s.ways[i] = s.plan(i)
        for i in range(l): s.graze(i)
        for h in s.hits:
            if h.get('led'): h['ang'] = s.heading(s.ways[h['lamp']], h['lamp'], h['t'])      # as it really came down
        rank = lambda h: (h['t'], h['side'], h.get('over', False), h['lamp'])
        for h in s.hits: h['small'] = bool(h.get('led')) or any(q['t'] >= h['t'] - 10 and rank(q) < rank(h) and (q['lamp'] != h['lamp'] or s.crowd(h['t'])) and math.dist(s.foe(q['foe'], h['t'])[:2], s.foe(h['foe'], h['t'])[:2]) < 40 for q in s.hits); h['lid'] = 1 if s.foe(h['foe'], h['t'])[1] > max([s.foe(q['foe'], h['t'])[1] for q in s.hits if q is not h and abs(q['t'] - h['t']) < 11], default=0) + 6 else -1      # the first opens the great eye; who strikes there within ten frames after it tears him and no more
        for h in s.hits:                             # bursts that would lie on each other: the later is the thinner, the earlier is over sooner
            near = [q for q in s.hits if q is not h and abs(q['t'] - h['t']) < 8 and math.dist(s.foe(q['foe'], h['t'])[:2], s.foe(h['foe'], h['t'])[:2]) < 40]
            h['late'] = any(q['foe'] == h['foe'] and 0 <= h['t'] - q['t'] < 16 and rank(q) < rank(h) for q in s.hits if q is not h)      # the great eye opens once in a foe, who comes after tears lids and sparks off him
            h['slim'] = any(rank(q) < rank(h) for q in near); h['cut'] = min([q['t'] - h['t'] + 3 for q in near if q['t'] > h['t']], default=99)
            if h['small'] and not h.get('led') and (h['late'] or h['cut'] < 6) and any(j != h['foe'] and s.T.body.get((j, h['t'])) and math.dist(s.middle(j, h['t']), s.middle(h['foe'], h['t'])) < 26 for j in range(len(s.T.at[0]['foes']))): h['lid'] = 0      # in a pile of foes no lid flies
    def graze(s, i):                                 # on its way home it hurts as well; led by the stick it comes down on whom it would run into: he flashes, jolts and bursts, small; his way is left as it is
        D = s.ways[i]; s.dips[i] = []
        for t in range(1, min(s.end, s.T.free - 8)):
            a = s.T.at[t]; F = next((F for F in reversed(D) if F['t0'] <= t), None)
            if F is None or a['lamps'][i][4] or not a['lamps'][i][3]: continue
            p, q = s.pos(D, i, t, True), s.pos(D, i, t - 1, True)
            if F['kind'] == 'out':
                if not s.fast(i, t) or any(0 < G['t0'] - t < 6 for G in D): continue
                r = s.pos(D, i, t); real = {j: m for m, _, j in s.under(t, r[0], r[1] - r[2])}; bare = {j: m for m, _, j in s.under(t, p[0], p[1] - p[2])}
                for j in {**bare, **real}:
                    Y = a['foes'][j][1]
                    if bare.get(j, 0) < 14 and real.get(j, 0) < 9 or abs(Y - p[1]) > (26 if real.get(j, 0) > 8 else 17) or any(h['foe'] == j and abs(t - h['t']) < 16 for h in s.hits) or any(abs(t - d[0]) < 5 for d in s.dips[i]): continue
                    n = max((n for n in range(t, t + 4) if n == t or s.fast(i, n)), key=lambda n: (min(60, s.on(i, n, j)), -n)); p, q = s.pos(D, i, n, True), s.pos(D, i, n - 1, True)      # it strikes where it is most on him
                    x, y = s.middle(j, n); s.dips[i].append((n, max(-12, min(12, x - p[0])), max(-10, min(14, p[1] - p[2] - y)))); s.hits.append(dict(t=n, foe=j, way=1 if p[0] >= q[0] else -1, ang=0, side=False, lamp=i, graze=True, led=True)); break
                continue
            if t > F['tE'] - 2 or math.dist(p[:2], q[:2]) < 1.8: continue
            for j, (x, y, lift, high, away, big) in enumerate(a['foes']):
                if away or abs(x - p[0]) > 10 + 3 * big or abs(y - p[1]) > 9 or any(h['foe'] == j and abs(t - h['t']) < 16 for h in s.hits): continue
                s.hits.append(dict(t=t, foe=j, way=1 if p[0] >= q[0] else -1, ang=s.heading(D, i, t), side=False, lamp=i, graze=True))
    def fast(s, i, t): return s.steered(i, t) and max(s.led(j, t) for j in range(s.l) if s.steered(j, t)) >= .7
    def on(s, i, t, j): x, y, u = s.pos(s.ways[i], i, t, True); return sum(m for m, _, k in s.under(t, x, y - u) if k == j)
    def under(s, t, x, y, disc=DISC):                           # whose px an eye at x, y would cover: (how many, his y, who)
        out = []; t = max(0, min(s.end, round(t)))
        for j, q in enumerate(s.T.at[t]['foes']):
            b = s.T.body.get((j, t))
            if q[4] or not b or abs(b[1] - x) > 30 or abs(b[2] - 8 - y) > 34: continue
            px, X, Y = b; X, Y = round(x) - X, round(y) - Y; m = sum((X + a, Y + b) in px for a, b in disc)
            if m: out.append((m, q[1], j))
        return out
    def middle(s, j, t): px, X, Y = s.T.body[j, t]; xs, ys = sorted(a for a, _ in px), sorted(b for _, b in px); return X + xs[len(xs) // 2], Y + ys[len(ys) // 2]
    def struck(s, j, t): return any(h.get('graze') and h['foe'] == j and 0 <= t - h['t'] < 2 for h in s.hits)
    def _sim(s, i, t):
        n = s.end; t = max(0, min(n, t)); a = math.floor(t); b = min(n, a + 1); A, B = s.T.at[a]['lamps'][i], s.T.at[b]['lamps'][i]; k = t - a
        return tuple(lerp(A[j], B[j], k) for j in range(3)) if A[3] and B[3] else A[:3]
    def crest(s, i, t): a = s.T.at[max(0, min(s.end, t))]; x, u = a['home'][i]; return x, a['me'][1], u
    def foe(s, j, t): x, y, lift, high, *_ = s.T.at[max(0, min(s.end, t))]['foes'][j]; return x, y, lift + high * .6
    def plan(s, i):                                  # every flight of this lamp, knots and all
        Fs = []
        for F in sorted((F for F in s.T.flights if F['lamp'] == i and F['t0'] < s.T.free), key=lambda F: F['t0']):
            if Fs and F['kind'] != 'out' and Fs[-1]['kind'] in ('home', 'coat') and F['t0'] <= Fs[-1]['t1'] + 1: G = Fs[-1]; G['t1'] = max(G['t1'], F['t1']); G['hits'] += F['hits']; G['kind'] = 'coat'; continue
            Fs.append(dict(F, hits=list(F['hits'])))
        done = []
        for F in Fs:
            t0, t1 = F['t0'], F['t1']; prev = done[-1] if done and done[-1]['kind'] == 'out' else None; nxt = next((G['t0'] for G in Fs if G['t0'] > t0), INF); at = s.T.at; mx, my, f = at[t0]['me']
            p0 = s.pos(done, i, t0 - 1) if prev else s.crest(i, t0 - 1); F['birth'] = F['kind'] == 'out' and not prev; F['lane'] = s.lane(F) if F['birth'] else None; mx1, my1, f1 = at[min(s.end, t1)]['me']
            pe = s._sim(i, t1) if F['kind'] == 'out' else (mx1 + 4 * f1, my1, 13) if F['kind'] == 'coat' else s.crest(i, t1 + 1); hs = sorted(F['hits']); K = [(t0 - 1, p0)]; w = 1 if pe[0] >= p0[0] else -1; F['way'] = w
            main, side_, seen = [], [], set()
            for th, j in hs:                         # one a frame lies on its way, who is struck beside it gets a lash
                if any(j == g[1] for g in main + side_): continue
                (main if th not in seen else side_).append((th, j)); seen.add(th)
            for th, j in list(main):
                for sh, g in list(side_):            # the one nearer the straight way is gone through
                    if sh == th:
                        d = lambda q: abs(s.foe(q, th)[1] - lerp(p0[1], pe[1], min(1, max(0, (s.foe(q, th)[0] - p0[0]) / ((pe[0] - p0[0]) or 1)))))
                        if d(g) < d(j): main.remove((th, j)); side_.remove((sh, g)); main.append((sh, g)); side_.append((th, j)); j = g
            main.sort(); F['main'] = main; F['side'] = side_; first = main[0][0] if main else t1
            K += s.knots(F, K, main, pe, (mx, my, f), first, min(nxt, s.T.free) - 1); F['K'] = K; F['tE'] = K[-1][0]; done.append(F); bow = [dict(F, K=[k for k in K if k is not F.get('short')])]      # the great eye lies along the bow of its way, not along the last leap
            for th, j in main: s.hits.append(dict(t=th, foe=j, way=w, ang=s.heading(bow, i, th if F['lane'] is not None else th + .5), side=False, lamp=i, over=F['lane'] == 1))
            for th, j in side_: s.hits.append(dict(t=th, foe=j, way=w, ang=0 if w > 0 else 180, side=True, lamp=i))
            if F['birth']: s.births.append((t0, i, f))
        return done
    def lane(s, F):                                  # thrown one right after the other each has a way of its own: 0 the straight one, 1 over it, 2 low over the grass. alone: None
        B = sorted(G['t0'] for G in s.T.flights if G['kind'] == 'out' and G['t0'] < s.T.free and abs(G['t0'] - F['t0']) < 7 and not any(o['lamp'] == G['lamp'] and o['t0'] < G['t0'] for o in s.T.flights)); return B.index(F['t0']) if len(B) > 1 else None
    def knots(s, F, K, main, pe, me, first, cap):
        t0, t1 = F['t0'], F['t1']; w = F['way']; p0 = K[0][1]; mx, my, f = me; out = []; two = 6 * (bool(main) and any(G['lamp'] != F['lamp'] and any(j == main[0][1] and abs(t - first) < 3 for t, j in G['hits']) for G in s.T.flights))      # two: another strikes him at the same time, it comes from higher
        if F['birth']:                               # it gathers way, it is fastest where it strikes
            if p0[0] * f < mx * f - 4 and first > t0 + 4: out.append((t0 + 2, (mx + 9 * f, my, 34)))       # off the back of his crest it goes over his head
            elif F['lane'] == 2: out.append((t0, (mx + 11 * f, my + 3, 13)))       # out of his face before his arm, a hand off him at once
            elif F['lane'] is None and first > t0 + 2: out.append((t0 + 1, (mx + (12 if first > t0 + 4 else 8) * f, my + 1, 17)))
            if F['lane'] and main: x, y, u = s.foe(main[0][1], first); out.append((lerp(t0 - 1, first, .5), (lerp(p0[0], x, .52), lerp(p0[1], y, .5) + (0, 0, 12)[F['lane']], (0, max(p0[2], u) + 12 + two * 1.5, 1)[F['lane']])))
        elif not F['birth'] and first > t0 + 3: out.append((t0 + 1, (p0[0] - 3 * w, p0[1], p0[2] + 2)))       # it draws back before it goes
        for th, j in main:
            x, y, u = s.foe(j, th); a, b, c = ((4, 1, 0), (1 - two / 2 if th == first else 1, 1, 9 + (two if th == first else 0)), (6, 3, 0))[F['lane'] or 0]; seen = any(G['lamp'] != F['lamp'] and any(q == j and 0 < th - n < 10 for n, q in G['hits']) for G in s.T.flights); low = F['lane'] == 1 and seen; c = 1 if low else c; P = (x - a * w, y + b, u + c)
            if th == first and F['birth'] and not any(G['lamp'] != F['lamp'] and any(q == j and 0 < th - n < 7 for n, q in G['hits']) for G in s.T.flights): B = out[-1] if out else K[0]; q = s.short(B, th, P, j, 11 if two else 15); out += [q] if q else []; F['short'] = q
            out += [(th - 1, (x - 5 * w, y, u + 16))] if low else []; out.append((th, P)); out += [(th + 1, (x + 9 * w, y + 1, u - 3))] if low else []      # he is torn already: down through him, and up again behind him
        near = F['kind'] != 'out' and any(G['kind'] != 'out' and G['lamp'] != F['lamp'] and abs(G['t0'] - t0) < 7 for G in s.T.flights)      # called home together they come one over the other
        if near and main: th, (a, b, c) = out[-1]; out.append((lerp(th, t1, .45), (lerp(a, pe[0], .45), lerp(b, pe[1], .5), 26)))
        if F['lane'] == 2 and not main: return [*out, (t0 + 4, (pe[0] - 1, pe[1] + 1, pe[2] - 7))]      # no one there: flung past its place, it swings up into it
        if not main: out.append((t0 + (t1 - t0) * .6, (lerp(p0[0], pe[0], .5), lerp(p0[1], pe[1], .5) + 5 * (1 if pe[1] >= p0[1] else -1), lerp(p0[2], pe[2], .5) + (-3 if F['kind'] == 'out' else (6, 16, -7)[F['lamp']] if near else 4))))
        if F['lane'] is not None and main: pe = (*pe[:2], pe[2] + (6, 9, 8)[F['lane']])      # off him it goes up, clear of who stands there
        out.append((max(t1, (out[-1][0] if main else 0) + (4 if main and out[-1][0] > main[-1][0] else 2)), pe)); return out
    def short(s, B, th, P, j, most):                       # the frame before the blow it is just short of him, its longest step is the one into him
        if th - B[0] < 2.5: return
        a, b = (B[1][0], B[1][1] - B[1][2]), (P[0], P[1] - P[2]); n = math.dist(a, b) or 1; k = next((k for k in range(10, 22) if sum(m for m, _, q in s.under(th - 1, lerp(b[0], a[0], k / n), lerp(b[1], a[1], k / n)) if q == j) < 4), 21); k = min(k, most, 1.6 * n / (th - B[0])); g = k / n
        return th - 1, (lerp(P[0], B[1][0], g), lerp(P[1], B[1][1], g), lerp(P[2], B[1][2], g) + 3)
    def pos(s, done, i, t, bare=False):         # bare: without its getting out of a foe's way
        F = next((F for F in reversed(done) if F['t0'] - 1 <= t), None)
        if F is None: return s.crest(i, round(t))
        if t <= F['tE'] or F['kind'] != 'out': return hermite(F['K'], t)
        e = F['tE']; a, b = hermite(F['K'], e - .01), hermite(F['K'], e - .51); v = [max(-9, min(9, (p - q) * 2)) for p, q in zip(a, b)]; d = t - e; k = d * math.exp(-d / 3) * math.cos(d * .5) * (1 if F['lane'] is None else .4) if d < 24 else 0; x, y, u = s._sim(i, max(t, F['t1'])); u -= s.stoop(i, t, d); cx, cu = (0, 0) if bare else s.clear(i, t); x += cx * min(1, d / 6); u += cu * min(1, d / 6); ax, ay, au = hermite(F['K'], e); sx, sy, su = s._sim(i, max(e, F['t1'])); m = max(0, 1 - d / 5); fx, fu = s.apart(i, t); x += fx * (1 - m); u += fu * (1 - m); return x + v[0] * k + (ax - sx) * m, y + v[1] * k * .6 + (ay - sy) * m, u + v[2] * k * .5 + (au - su) * m
    def apart(s, i, t):                              # where they hang together they hang side by side: every one is seen
        a = b = 0
        for q in range(-4, 5):
            A = s.T.at[max(0, min(s.end, round(t) + q))]['lamps']; me = A[i]
            for j, o in enumerate(A):
                if j != i and me[3] and o[3]: k = min(1, max(0, 1.6 - math.dist((me[0], me[1] - me[2]), (o[0], o[1] - o[2])) / 13)) / 9; a += ((0, 8, -8)[i] - (0, 8, -8)[j]) * k / 2; b += ((5, -3, -3)[i] - (5, -3, -3)[j]) * k / 2
        return a, b
    def stoop(s, i, t, d):                           # led, it comes down to where it hits
        if d < 9 or u_low(s._sim(i, t)): return 0
        return 9 * min(1, (d - 9) / 4) * sum(min(1, math.dist(s._sim(i, t + q - .5)[:2], s._sim(i, t + q + .5)[:2]) / 2) for q in (-2, -1, 0, 1, 2)) / 5
    def led(s, i, t): return min(1, sum(min(1, math.dist(s._sim(i, t + q - .5)[:2], s._sim(i, t + q + .5)[:2]) / 2) for q in (-2, -1, 0, 1, 2)) / 4)
    @functools.lru_cache(maxsize=None)
    def steered(s, i, t):                            # the stick moves them all as one, the slowest of them too
        on = [j for j in range(s.l) if t > s.since(j, t) + 11 and s.T.at[max(0, min(s.end, t))]['lamps'][j][3]]; return i in on and max(s.led(j, t + q) for j in on for q in range(-4, 3)) > .8
    @functools.lru_cache(maxsize=None)
    def since(s, i, t): F = max((F for F in s.T.flights if F['lamp'] == i and F['t0'] <= t), key=lambda F: F['t0'], default=None); return max([F['t1'], *(h[0] + 2 for h in F['hits'])]) if F and F['kind'] == 'out' else INF      # when it came to where it hangs
    def spot(s, i, t): (x, y, u), (a, b) = s._sim(i, t), s.apart(i, t); return x + a, y - u - b
    room = 27
    @functools.lru_cache(maxsize=None)
    def need(s, i, t):
        (x, y, u), (a, b) = s._sim(i, t), s.apart(i, t); x += a; y -= u + b - s.stoop(i, t, t - s.since(i, t)); eyes_ = []
        for j in range(i + 1, s.l) if s.steered(i, t) else ():      # two led eyes are no pair of glasses
            if s.steered(j, t): X, Y = s.spot(j, t); c, d = s.clear(j, t); eyes_.append((X + c, Y + s.stoop(j, t, t - s.since(j, t)) - d))
        return min(((dx, up) for dx in (0, 5, -5, 10, -10, 15, -15) for up in range(0, s.room + 1, 3)), key=lambda q: sum(60 * max(0, 1 - max(abs(x + q[0] - X) / 17, abs(y - q[1] - Y) / 12)) for X, Y in eyes_) + (lambda m: 9 * (m > 0) + 1.6 * m)(sum(m for m, *_ in s.under(t, x + q[0], y - q[1], WIDE))) + abs(q[0]) * 1.1 + q[1] + 4 * max(0, 8 - (y - q[1])))
    def clear(s, i, t):                              # it hangs beside or over whom it meets, never on him; led it comes down through him, at once, and is off again
        n = math.floor(t); k = t - n; A = [s.need(i, n + q) for q in range(-5, 7)]; W = [1 - k, *[1] * 10, k]; x, u = (sum(w * q[j] for w, q in zip(W, A)) / 11 for j in (0, 1))
        for h, a, b in s.dips.get(i, ()):
            d = t - h
            if -4 < d < 5: k = min(d + 4, 4) if d <= 0 else 0; k = (.0, .06, .22, .58, 1.)[int(k)] + (k % 1) * ((.06, .16, .36, .42, 0)[int(k)]) if d <= 0 else (1 - d / 5) ** 1.3; x, u = lerp(x, a, k), lerp(u, b, k)
        return x, u
    def scr(s, done, i, t): x, y, u = s.pos(done, i, t); return x, y - u
    def heading(s, done, i, t): a, b = s.scr(done, i, t), s.scr(done, i, t - .6); return math.degrees(math.atan2(a[1] - b[1], a[0] - b[0]))
    def way(s, i, t, frames=3.4, most=28):         # where it was, half a px a step, the head first; where it turned back, or was put to another place out of sight, the way is cut, a smear never lies over itself
        D = s.ways[i]; F = next((F for F in reversed(D) if F['t0'] - 1 <= t), None); led = F and F['kind'] == 'out' and t > F['tE'] + 11; frames, most = ((9, min(most, 25)) if s.l > 1 else (12, 30)) if led else (frames, most); out = [s.scr(D, i, t)]; far = 0; last_ = out[0]; q = t
        while q > t - frames and far < most:
            q -= 1 / 14; p = s.scr(D, i, q); d = math.dist(last_, p)
            if d > 3.6 or led and len(out) > 24 and math.dist(p, out[0]) < 6 or not led and len(out) > 12 and (p[0] - last_[0]) * (out[0][0] - out[8][0]) + (p[1] - last_[1]) * (out[0][1] - out[8][1]) > .3 * d * 4: break
            while d >= .5: k = .5 / d; last_ = (lerp(last_[0], p[0], k), lerp(last_[1], p[1], k)); out.append(last_); far += .5; d = math.dist(last_, p)
        F = next((F for F in reversed(D) if F['t0'] - 1 <= t), None); d = t - F['tE'] if F else 0; return out[:round(most * 2 * (max(0, 1 - d / 3) if 0 < d < 12 else 1))]
    def nose(s, i, t, F, P):                         # where it looks: ahead, and braking still where it flew
        if 0 < t - F['tE'] < 4: return level_(s.heading(s.ways[i], i, F['tE']), 28)
        if not F['birth'] and t < F['t0'] + 3: return level_(way_ang([s.scr(s.ways[i], i, F['t0'] + 5), s.scr(s.ways[i], i, F['t0'])], 0), 28)      # it draws back, its look already there
        g = way_ang(P, 0) if len(P) > 3 else 0 if F['way'] > 0 else 180; return level_(g, 28) if F['main'] and t > F['main'][-1][0] else level_(g, 42)      # once it is through it rights itself
    def recoil(s, t): return sum((-3, -3, -2, -1)[t - t0] * f for t0, i, f in s.births if 0 <= t - t0 < 4)
    def jolt(s, j, t): return sum((3, 6, 5, 3, 2, 1)[t - h['t']] * h['way'] * (.5 if s.T.at[h['t']]['foes'][j][5] else 1) for h in s.hits if h['foe'] == j and 0 <= t - h['t'] < 6)
    def lamps(s, lu, sc, t):
        lu.step(); me, l, c = lu.me, lu.l, lu.c; fly = set(); off = {}
        for i, L in enumerate(lu.lamps):
            if L.lit > .5 and i == 0 and not L.out and not L.hide and not me.hidden: lu.blades(sc, L.x, L.y + 2, (9, 11, 14)[l - 1], t)
            D = s.ways[i]; F = next((F for F in reversed(D) if F['t0'] <= t), None)
            if me.hidden or F is None: continue
            on = t <= F['tE']; tail = not on and t - F['tE'] < 5
            if on or tail and F['kind'] == 'out': fly.add(i)
            if L.hide or (F['kind'] != 'out' and not on and not tail): continue
            x, y, u = s.pos(D, i, t)
            if F['kind'] == 'out' and not (on or tail) and not L.out: continue
            v = math.dist(s.scr(D, i, t), s.scr(D, i, t - 1)); moving = on or t - F['tE'] < 3 or s.steered(i, t)
            z = min(7, me.y - y - .8) if abs(x - me.x) < 15 and not (F['lane'] == 2 and t < F['t0'] + 6) else 7; b = getattr(c, 'beast', None)
            if s.steered(i, t): z = max([z, *(Y - y + 1 for _, Y, _ in s.under(t, x, y - u))])      # led it is in front of whom it comes down on
            if not moving: z = min([z, *(Y - y - .6 for m, Y, _ in s.under(t, x, y - u) if m > 5)])
            if b and b.on and b.up > 0 and abs(x - b.x) < b.R + (45 if on else 12) and y > b.y - 40:      # where the great one is up they are out, and come home from behind it
                if not on: fly.add(i); continue
                z = b.y - b.R * .36 - 3 - y
            off[i] = (x - L.x, u - L.up)
            gone = F['kind'] != 'out' and not on
            if not gone: lu.blades(sc, x, y + 2, (11, 14, 16)[l - 1], t); sc.flat(Cell({(a, b): 'g' for a in range(-4, 5) for b in (0, 1) if abs(a) + b < 5}), x, y)
            s.eye(sc, t, i, F, x, y, u, v, moving, gone, z)
        for h in s.hits:
            if t >= h['t']: s.hit(sc, t, t - h['t'], h)
        for t0, i, f in s.births:
            if -4 <= t - t0 < 4: s.birth(sc, t, t - t0, i, f)
        M = lu.motes; real = c.sc; order = {id(m): n for n, m in enumerate(M)}; left = []
        for i in (None, 0, 1, 2):                    # what lives round a lamp keeps to where it is drawn
            lu.motes = [m for m in M if (m['on'].i if m['on'] is not None else None) == i]; c.sc = BLIND if i in fly else Aside(real, *off[i]) if i in off else real; lu.moving(); left += lu.motes
        c.sc = real; lu.motes = sorted(left, key=lambda m: order[id(m)])
    def lash(s, sc, t, k, h, x, y, u):               # who is struck beside its way: a whip of its light cuts over to him
        X, Y = s.scr(s.ways[h['lamp']], h['lamp'], h['t'] - .5); l = s.l; W = bowed((X - x, Y - y + u), (0, 0), 6 * h['way']); N = len(W); tone = lambda m, v: 'yos'[l - 1]
        sc.put(Cell(edged([lick(W, 2, round(N * (.55, .4, .25)[k]), lambda m: 1.2 * m, 1.6, tone), lick(W, round(N * .5), N - 2, lambda m: 1.4 - 2 * m, 1.1, tone, True) if k < 1 else {}], 'nkk'[l - 1]), True), x, y, lift=u, shadow=False, z=7)
    def crowd(s, t): return sum(any(F['t0'] <= t <= F['tE'] + 2 for F in D) for D in s.ways.values()) > 1
    def smear(s, l, Q, t, thin=False, led=False):            # broken licks, the widest right behind the eye. 1 three laps of water and a drop 2 fire, flames stand off its back 3 two arms of the dark with a gold edge and what is torn off them
        N = len(Q); sg = -1 if Q[-1][0] < 0 else 1; j_ = .05 * math.sin(t * 2.3); at = lambda q: round(N * q); parts = []; far = Q[min(N - 1, 24)]; fold = max(.5 if thin else 0, min(1, 1.5 * abs(far[1]) / (math.hypot(*far) or 1) - .4))      # sg: which side is up; fold: up and down its licks close to one point behind it, else they stand like ears
        def tone(o):                                 # o: where on the smear's whole length its piece begins and ends
            def f(m, v):
                g = lerp(o[0], o[1], m); h = v * o[2]
                if l == 1: return 'y' if g < .8 and h < .5 else 'b'
                if l == 2: return 's' if g < .45 and abs(v) < .5 else 'o' if g < .7 else 'r'
                return 's' if h < -.35 and m > .06 or m > .84 else 'k'
            return f
        T = ((.10, .62 + j_, 4.2, 1.6, 1.35, -1, 0), (.14, .48 - j_, 4.0, 2.6, 1.15, 1, 0), (.38 + j_, .78, -.3, .5, 1.3, 1, 1), (.74, 1.0, 1.1, .1, .9, -1, 1)) if l < 3 else \
            ((.08, .76 + j_, 4.2, 3.4, 1.7, -1, 0), (.12, .54 - j_, 4.0, 3.2, 1.4, 1, 0), (.40, .72 + j_, .2, .6, 1.3, 1, 1), (.82, 1.0, 2.6, .8, 1.0, -1, 1))      # the two that come off its lids run beside it: right behind the eye there is nothing
        if led: T = (T[0], (T[1][0], .36, *T[1][2:]), (.78, *T[3][1:])) if l > 1 else ((.10, .80 + j_, 4.0, .2, 1.4, -1, 0), (.14, .44 - j_, 4.0, 3.0, 1.1, 1, 0), (.60 + j_, 1.0, 3.0, .6, .95, 1, 1))      # slow: one long lick, one short, the end hangs on nothing, or it is a tadpole. 1 is the slowest: long, and torn beside its length, nothing is left behind it
        for a, b, o0, o1, w0, side, loose in T[:2 if thin or N < 44 else 4]: parts.append(lick(Q, at(a), at(b), lambda m, o0=o0, o1=o1, side=side: sg * side * lerp(o0, o1 if loose else lerp(o1, 0, fold), m), w0 * (.7 if thin else 1), tone((a, b, side)), loose))
        if l == 2:
            P = [(a, b) for a, b in Q]
            for j, q in enumerate((.34, .52, .72)[:0 if thin else 3]): a, b = P[min(N - 1, at(q))]; g = way_ang(P, at(q)); parts.insert(0, flame(a, b - 3 + 3 * q, g + (152 if g_up(g) else -152), (6, 5.5, 4)[j] * (.7 + .6 * noise2(t, j, 7)), 1.7))
        return edged(parts, 'nwk'[l - 1])
    def eye(s, sc, t, i, F, x, y, u, v, moving, gone, z):
        l = s.l; X, Y = x, y - u; hot = [h for h in s.hits if h['lamp'] == i and 0 <= t - h['t'] < 7]; thin = s.crowd(t) or any(h['small'] for h in hot); P = s.way(i, t, (3.2, 3.2, 3.6)[l - 1] * (.9 if thin else 1) * (1.4 if F['kind'] != 'out' else 1), 21 if thin or F['kind'] == 'out' and any(h.get('graze') for h in hot) else (25, 27, 30)[l - 1])
        if any(h['small'] and not h['lid'] for h in hot): P = P[:29]       # where two foes stand on each other nothing more is laid on them than it takes
        if len(P) > 20 and moving: sc.put(Cell(s.smear(l, [(a - X, b - Y) for a, b in P], t, thin, F['kind'] == 'out' and t > F['tE'] + 11), True), X, y, lift=u, shadow=False, z=z - .1)
        if gone or any(t - h['t'] == 1 and not (h['small'] or h['late'] or h['side'] or h.get('graze')) for h in hot): return      # it is the great eye that stands open there
        if moving: g = s.nose(i, t, F, P); q = s.grown(i, F, t); sc.put(Cell(eyeball(l, g, (6.6 + (0 if thin else min(1, max(0, (v - 3) / 3)))) * q, 4.1 * q ** .7, 1.3 * (l == 1 and s.steered(i, t))), True), X, y, lift=u, shadow=False, z=z)
        else: s.rest(sc, t, i, F, x, y, u, z)
    def grown(s, i, F, t): return ((.62, .8, .94) if F['birth'] else (.76, .86, .95))[int(t - F['t0'])] if 0 <= t - F['t0'] < 3 else (.93, .82, .73)[min(2, int(t - F['tE']) - 1)] if 0 < t - F['tE'] < 3 else (.86, .74, .62)[max(0, int(t - F['tE']) + 2)] if F['kind'] != 'out' and t > F['tE'] - 3 else min(1, .6 + .4 * sum(s.steered(i, t + q) for q in range(-2, 3)) / 5) if F['kind'] == 'out' and t > F['tE'] else 1      # small off his crest and back to it, small where it comes to rest or leaves it
    def look(s, i, t):                               # its slit goes after the nearest foe, a little late
        a = b = 0
        for q in range(max(0, t - 6), t + 1):
            A = s.T.at[min(q, s.end)]; X, Y, U = A['lamps'][i][:3]; near = min(((x - X, y - Y) for x, y, _, _, away, _ in A['foes'] if not away), key=lambda d: math.hypot(*d), default=(20, 0)); m = max(14, math.hypot(*near)); a += near[0] / m / 7; b += near[1] / m / 7
        return 2.3 * a, .7 * b + .3
    def awake(s, i, t, F): return little(s.l, s.look(i, t), mood(t, i, F))
    def glow(s, sc, t, i, x, y):                     # the low flicker of its light on the grass under it: a wide slit of it, never whole
        l = s.l; A, B, C, D = INKS[l]; r = (7, 8, 9)[l - 1] + noise2(t // 3, i, 5) * 2.5; px = {}
        for a in range(-10, 11):
            h = 2.2 * (1 - (a / r) ** 2) if abs(a) < r else -1
            for b in range(-2, 3):
                if abs(b) <= h and noise2(a // 2, b * 3 + t // 4, i + 11) > .5: px[a, b + 1] = B if abs(a) < r * .55 else C if l < 3 else 'n'
        sc.flat(Cell(px, True), x, y)
    def rest(s, sc, t, i, F, x, y, u, z):            # it hangs by its own light: what is left of the smear stands up off its back and licks. 1 water 2 fire 3 dark, gold at its edge
        l = s.l; s.glow(sc, t, i, x, y); w = -F['way']; n = 6.5 + 1.4 * math.sin(t * .31 + i) + (0, .5, 1.5)[l - 1]; q = []
        for a, m_, b in ((4, 1, 1.35), (2, .6, 1.0))[:1 if l == 1 else 2]:
            W = [(w * (a + j * .3 + 1.2 * math.sin(j * .3 - t * .33 + i + a) * j / 14), -.8 - j * .4) for j in range(round(n * 2 * m_) + 3)]
            q.append(lick(W, 0, len(W), lambda m: 0, b, lambda m, v: ('y' if m < .5 else 'b') if l == 1 else ('s' if m < .4 else 'o' if m < .75 else 'r') if l == 2 else ('s' if v * w > .1 or m > .7 else 'k')))
        k = (t + i * 9) % 24
        if k < 9: q.append(lens(-90, 1.8 - k * .1, .7, lambda p, v: 'yos'[l - 1], (round(w * (6.5 + .6 * n + .5 * math.sin(t * .4))), round(-n - 1 - k * .5))))
        sc.put(Cell({**edged(q, 'nkk'[l - 1]), **s.awake(i, t, F)}, True), x, y, lift=u, shadow=False, z=z)
    def birth(s, sc, t, k, i, f):                    # its place in the crest flares, the eye is torn out as small as it is: the hole flares backward
        l = s.l; x, y, u = s.crest(i, t); px = {}
        if k < 0:
            for j, g in enumerate((112, 158, 70)): g = g if f > 0 else 180 - g; n = (3, 5, 7.5, 9)[k + 4] * (1, .8, .6)[j] * (.85, 1, 1.05)[l - 1]; a = math.radians(g); px.update(lens(-g, n / 2, (1.2, 1.5, 1.8, 1.9)[k + 4], lambda p, v: ('W' if k > -3 and p < -.1 else 'y') if l == 1 else ('s' if p < 0 else 'o') if l == 2 else ('s' if abs(v) > .35 or p > .3 else 'k'), (round(math.cos(a) * (2.5 + n / 2)), round(-math.sin(a) * (2.5 + n / 2)))))
            sc.put(Cell(rim(px, 'nkk'[l - 1]), True), x, y, lift=u, shadow=False, z=-1)
            if k > -3: sc.put(Cell(little(l, (2 * f, 0), 1, 3.6, 2.9, 2.5, .8), True), x, y, lift=u, shadow=False, z=1)
            return
        for j, g in enumerate((158, 214, 262)): n = (5, 9, 7, 4)[k] * (1.1, .8, .65)[j] * (.8, .95, 1.1)[l - 1]; o = (1, 3, 6, 9)[k]; g = g if f > 0 else 180 - g; a = math.radians(g); px.update(lens(g, n / 2, (1.5, 1.6, 1.2, .8)[k], lambda p, v: 'W' if k < 1 and abs(v) < .4 else 'yos'[l - 1], (round(math.cos(a) * (o + n / 2)), round(math.sin(a) * (o + n / 2)))))
        sc.put(Cell(rim(px, 'k'), True), x, y, lift=u, shadow=False, z=-1)
    def hit(s, sc, t, k, h):                         # it goes through: a great eye is torn open across him, and its two lids are blown off his far side
        l = s.l; x, y, u = s.foe(h['foe'], t); g = level_(h['ang']); w = 1 if math.cos(math.radians(g)) >= 0 else -1; sz = (.88, 1, 1.12)[l - 1] * (.72 if h['side'] or h['slim'] else 1); ca, sa = math.cos(math.radians(g)), math.sin(math.radians(g))
        if h['small']: return s.tear(sc, t, k, h, x, y, u, g, w)
        if h['side'] and k < 3 and s.T.at[h['t']]['lamps'][h['lamp']][3]: s.lash(sc, t, k, h, x, y, u)
        if k < 2 and not h['late'] and not h.get('graze'):
            if k == 0 and h.get('over'): return      # it comes down on him from above: two eyes would stand there
            a, b, o = ((9, 3.4, -2), (13.5, 5.2, 4))[k]; sc.put(Cell(rim(aimed(eyed(l, a * sz, a * .9 * sz, b * sz, b * .9 * sz, (1.5, .2), b * .8 * sz, 1, 1.4, (1, 1.7)[k], 1.8), g, (a * sz, b * sz)), 'k'), True), x + ca * o, y, lift=u - sa * o, shadow=False, z=7.5)
        elif k < (5 if h['slim'] else 7) and k < h['cut']:
            j = max(0, k - 2); parts = []
            for f_ in (-1, 1): c = flung(l, f_, (11, 10.5, 9, 7, 4.5)[j] * sz, (3, 2.8, 2.3, 1.7, 1.1)[j] * sz, g, w, 12 * j + 6, (6, 9, 11.5, 13.5, 15)[j] * sz, (3.6, 5.6, 7.4, 8.8, 10)[j] * sz); parts.append(c)
            sc.put(Cell(edged(parts, 'nkk'[l - 1]), True), x, y, lift=u, shadow=False, z=7.5)
        if k > 1 and k < h['cut'] + 3: thrown(sc, k, 2 if h['side'] or h['slim'] or h.get('graze') else 4, x + ca * 6, y, u - sa * 6, -g, 90, (3.6, 4, 4.4)[l - 1], h['t'] + h['foe'], lambda j, k, a: shard(l, a, k, 10, j), z=8)
        if l == 3 and 1 < k < 20 and not h['slim'] and not h['late']: sc.put(Cell(wound(k, h['way']), True), x, y, lift=u, shadow=False, z=3)
    def tear(s, sc, t, k, h, x, y, u, g, w):         # he bleeds light already: a short slit through him along its way, one lid off his far side
        l = s.l; ca, sa = math.cos(math.radians(g)), math.sin(math.radians(g)); parts = []
        if k < 4: a = (6, 9, 8, 5)[k]; o = (-2, 4, 9, 12)[k]; parts.append(lens(g, a, (1.6, 1.1, .8, .6)[k], lambda p, v: 'W' if abs(v) < .5 and p > -.4 and k < 3 else 'yos'[l - 1], (round(ca * o), round(sa * o))))
        if 0 < k < 6 and h['lid']: j = k - 1; f_ = h['lid']; parts.append(flung(l, f_, (6, 7, 6.5, 5.5, 4)[j], (2, 2, 1.8, 1.4, 1)[j], g, w, 14 * j + 8, (9, 12, 14.5, 16.5, 18)[j], (6, 7.4, 8.6, 9.6, 10.2)[j]))
        if parts: sc.put(Cell(edged(parts, 'nkk'[l - 1]), True), x, y, lift=u, shadow=False, z=6.95)
        if k > 2: thrown(sc, k, 2, x + ca * 6, y, u - sa * 6, -g, 70, 3.6, h['t'] + h['foe'], lambda j, k, a: shard(l, a, k, 9, j), z=8)
def drawn(fn):
    def f(level): T = Tape(); played(fn, level, T); return played(fn, level, T, Comet())
    return f
FROM = dict(light=lure3.SCENES['light'], coat=lastone.SCENES['coat'], fight=lastone.SCENES['fight'])
SCENES = {f'a_{n}': drawn(fn) for n, fn in FROM.items()}; LEVELS = {'a_fight': (3,)}
