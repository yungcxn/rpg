# himself_change.py: the part that leads changes: the seven chapters' own parts worn by one body, three ways to hand over, the same change at his three ages
from himself_fx import *
from himself_fx import put as put_
import clay_kit, dust_mane, fire_kit, gullet_kit, storm_kit, tail_rig, wings_air, wings_parts
NAMES = ('dust', 'gullet', 'wings', 'tail', 'clay', 'storm', 'fire')
SAYS = dict(dust='the mane: dust', gullet='the gullet: iron', wings='the wings: hooks', tail='the tail: plates', clay='the paws: baked clay', storm='the horns: storm', fire='the heart: his fire')
AT_ = dict(dust='nape', gullet='jaws', wings='wrist', tail='tail1', clay='near', storm='horn', fire='chest')      # where its light sits
ROOT_ = dict(dust='nape', gullet='jaws', wings='nape', tail='tail4', clay='chest', storm='brow', fire='chest')   # what stays in place while it is too big
EX = wings_parts.EX; K = wings_parts.K
DARK = dict(r='w', u='w', w='k', s='u', o='r', W='s'); COLD = dict(r='w', u='w', o='w', s='u', W='u', y='n', b='n', B='n', R='w', c='n'); DUSTY = dict(r='u', w='w', o='u', s='o', W='s', y='u', b='w', n='w')
class Loft:                                         # a stage of its own for each part: what a kit hangs on it runs only while the part is worn
    def __init__(s, c): s.__dict__.update(c=c, each=[], acts=[], closing=None, me=None)
    def __getattr__(s, n): return getattr(s.__dict__['c'], n)
    def __setattr__(s, n, v): setattr(s.c, n, v) if n in ('jolt', 'stop', 'flash') else s.__dict__.__setitem__(n, v)
class Thin:                                         # what a part throws round itself, seen through while it comes
    def __init__(s, sc, k): s.sc, s.k = sc, k
    def __getattr__(s, n): return getattr(s.sc, n)
    def cut(s, c): return c if s.k >= 1 else Cell({p: v for p, v in c.px.items() if red.grain(p[0] / 2.5, p[1] / 2.5, 4) < s.k}, c.glow)
    def put(s, c, *a, **k): s.k > 0 and s.sc.put(s.cut(c), *a, **k)
    def flat(s, c, *a, **k): s.k > 0 and s.sc.flat(s.cut(c), *a, **k)
def wear(n, c, x, y, L):
    k = Loft(c); wings_air.airy(k, L) if n == 'wings' else None
    if n == 'dust': me = Dragon(k, x, y, L); me.mane = dust_mane.Mane(k, me, L)
    if n == 'gullet': me = gullet_kit.Maw(k, x, y, L)
    if n == 'wings': me = wings_parts.Drake(k, x, y, L)
    if n == 'tail': me = tail_rig.Beast(k, x, y, L); me.T = tail_rig.Tail(k, me)
    if n == 'clay': me = clay_kit.him(k, x, y, L)
    if n == 'storm': me = storm_kit.Him(k, x, y, L)
    if n == 'fire': me = fire_kit.Him(k, x, y, L); st = fire_kit.Stove(me, 1., 0); fire_kit.life_of(k, me, st)
    me.steps_ = False; me.calm = False; me.loft = k; return me
class Part: 
    """how a worn part is seen: gone 0 whole .. 1 not there, size, tone a map of letters or None, hot 1 white .. 0"""
    def __init__(s, gone=0., size=1., tone=None, hot=0.): s.gone, s.size, s.tone, s.hot = gone, size, tone, hot
class Seven(Him):
    """one body, the parts of all chapters. has {name: Part}; dim 0 .. 1 how far the rest of him is dark"""
    def __init__(s, c, x, y, L, first, names=NAMES):
        s.has = {}; s.worn = {}; s.dim = 0.; super().__init__(c, x, y, L); s.rest = {**s.rest, **EX}; s.m = dict(s.rest); s.worn = {n: wear(n, c, x, y, L) for n in names}; s.has = {first: Part()}; s.wind = Loft(c); s.wind.me = s; wings_air.airy(s.wind, L); c.each.append(s.air); s.sync()
    def sync(s):
        m = s.live()
        for n in s.has: u = s.worn[n]; u.m = {**u.rest, **m}; u.breath = s.breath; u.x, u.y, u.dir, u.i, u.vx = s.x, s.y, s.dir, s.i, 0
    def tick(s):
        super().tick(); s.sync()
        for n in s.has: [a.tick() for a in s.worn[n].loft.acts]
        s.sync()
    def air(s, sc, t):
        [f(sc, t) for f in list(s.wind.each)]
        for n, w in list(s.has.items()): k = 1. if s.dim <= 0 and w.gone <= 0 and w.size == 1 else 0.; [f(Thin(sc, k), t) for f in list(s.worn[n].loft.each)]
    def layer(s, n, P):
        """what the part changes on the plain body: its px, and the px of the body it takes away"""
        U = s.worn[n].cell().px; w = s.has[n]; D = {p: v for p, v in U.items() if P.get(p) != v}; off = {p for p in P if p not in U}
        if w.size > 1.01:
            for x, y in list(D):                    # closed, so it grows as one piece
                for a, b in ((1, 0), (0, 1)): p = (x + a, y + b); p not in D and (x + 2 * a, y + 2 * b) in D and p in U and D.__setitem__(p, U[p])
            ax, ay = s.spot(ROOT_[n]); z = w.size; xs, ys = [p[0] for p in D] or [0], [p[1] for p in D] or [0]; B = {}
            for X in range(math.floor(ax + (min(xs) - ax) * z) - 1, math.ceil(ax + (max(xs) - ax) * z) + 2):
                for Y in range(math.floor(ay + (min(ys) - ay) * z) - 1, math.ceil(ay + (max(ys) - ay) * z) + 2):
                    v = D.get((math.floor(ax + (X - ax) / z + .5), math.floor(ay + (Y - ay) / z + .5)))
                    if v and Y <= 3: B[X, Y] = v
            D = B
        bare = {p: v for p, v in D.items() if n == 'wings' and p[0] < 1} if s.m['sweep'] > .05 else {}; D = {p: v for p, v in D.items() if p not in bare}      # thrown ahead they bare his tail: that is body, not wing
        if w.tone: D = {p: w.tone.get(v, v) for p, v in D.items()}
        hot = min(w.hot, .42) if n == 'gullet' else w.hot      # a white throat is a beard
        if w.hot > .1: D = {p: v if v == 'k' else 'W' if hot > .75 or hot > .45 and v in 'soWy' else 's' if hot > .45 or v in 'soWy' else 'o' for p, v in D.items()}
        D.update({p: DARK.get(v, v) if s.dim > .5 else v for p, v in bare.items()})
        if w.gone > 0: keep = lambda p: red.grain(p[0] / 3, p[1] / 3, 11) > w.gone; D = {p: v for p, v in D.items() if keep(p)}; off = {p for p in off if keep(p)}
        return D, off
    def cell(s):
        P = Dragon.cell(s).px; s.seams = {p for p in gait.detail.HOT if P.get(p) == 's'}
        if not s.worn: return Cell(P, True)
        s.sync()
        if len(s.has) == 1 and s.dim <= 0 and (w := next(iter(s.has.values()))).size == 1 and w.gone <= 0 and not w.tone and w.hot <= .1: px = s.worn[next(iter(s.has))].cell().px
        else:
            px = dict(P); L = [s.layer(n, P) for n in s.has]
            if s.dim > 0: px = {p: DARK.get(v, v) if s.dim >= 1 or red.grain(p[0] / 4, p[1] / 4, 8) < s.dim else v for p, v in px.items()}
            for D, off in L: [px.pop(p, None) for p in off if p not in D]
            for D, _ in L: px.update(D)
        for f in s.post: px = f(px, s)
        s.seen = px.keys(); return Cell(px, True)
    def piece(s, n): P = Dragon.cell(s).px; s.sync(); return Cell(s.layer(n, P)[0], True)
def run_(me, way, n, tail=.5, wide=1):              # a light on its way under his hide: a seam that opens ahead and closes behind; way: spots or points of his own frame
    c = me.c; t0 = c.t
    def d(px, m):
        k = (c.t - t0) / n
        if not 0 <= k < 1 + tail: return px
        W_ = red.crv([(*(me.spot(v) if isinstance(v, str) else v), 0) for v in way], 14); N = len(W_); hi, lo = round(N * min(1, k)), round(N * max(0, k - tail)); o = {}
        for i in range(lo, hi):
            x, y, _ = W_[i]; x, y = math.floor(x + .5) + (0, 1, 1, 0, -1)[i // 4 % 5], math.floor(y + .5) + (0, 0, 1)[i // 5 % 3]; u = (i - lo) / max(1, hi - lo)
            if (x, y) in px: o[x, y] = 'W' if u > .7 else 's' if u > .35 else 'o'; u > .45 and o.setdefault((x, y + 1), 's' if u > .7 else 'o'); u > .7 and wide and o.setdefault((x + 1, y), 'W' if u > .85 else 's')
        glow = {(x + a, y + b) for x, y in o for a in range(-3, 4) for b in range(-3, 4) if abs(a) + abs(b) < 5}; UP = dict(k='k', w='r', r='o', u='o', s='W')
        for p in m.seams:                           # his own seams wake where it has gone by
            if p in glow: o.setdefault(p, 's')
        px = {q: UP.get(v, v) if q in glow else v for q, v in px.items()}; return {**px, **{p: v for p, v in o.items() if p in px}}
    me.post.append(d)
def mark(me, n, L):                                 # what the new part throws round itself when it is there
    c = me.c; x, y, up = me.at(AT_[n]); Y = me.y + 1
    if n == 'dust': puffed(c, x - 4, Y, 9, -1, 1, 20); puffed(c, x + 8, Y, 7, 1, 1, 18)
    if n == 'gullet': c.burst('steel', x, Y, up, 8, 2.2, 0, 150, lift=1.8, shape='shard', rest=14, streak=0, life=18); gullet_kit.steam(c, x + 2, Y, 6, 18)
    if n == 'wings': [wings_air.gust(me.wind, me.x + 16 * s, me.y - 2, 'right' if s > 0 else 'left', 16, L, size=.6) for s in (1, -1)]
    if n == 'tail': c.burst('ember', x, Y, up, 12, 2.4, lift=1.4, life=14); puffed(c, x, Y, 7, -1, 1, 18)
    if n == 'clay': clay_kit.splat(c, x + 2, me.y, 3, L, .8)
    if n == 'storm': bolts(me, [((x - 3, me.y - up), (x + 15, me.y - up - 9)), ((x - 8, me.y - up), (x - 20, me.y - up - 6))], 6); c.burst('spark', x, Y, up, 8, 2.4, lift=1.2, life=10)
    if n == 'fire': c.burst('ember', x + 3, Y, up, 16, 2.8, 0, 150, lift=1.4, life=16)
    side = 1 if x > me.x else -1; n not in ('dust', 'clay', 'wings') and lit_(c, x, me.y + 1, 17 + 4 * L, 6, 's', side)
def bolts(me, S, life=7, lv=None, w=1.):            # S: (from, to) in the view
    c = me.c; t0 = c.t
    for i, (a, b) in enumerate(S): c.each.append(lambda sc, t, a=a, b=b, i=i: 0 <= t - t0 < life and storm_kit.show(sc, storm_kit.bolt(a, b, 5 + i * 7 + (t - t0) // 2, w, lv or me.L, t - t0, life), me.y + 1, 4))
def deed(me, n):
    """what the part is for, in ten frames"""
    c = me.c; L = me.L; u = me.worn[n]
    if n == 'dust':
        for i in range(8): s = math.sin(i * 1.9) * (1 - i / 10); me.m = {**me.rest, 'chest': (2 * s, 1), 'head': (-3 * s, 1 + 3 * abs(s)), 'mane': .9 * (1 - i / 8), 'swing': -6 * s}; i in (1, 4) and puffed(c, me.x + (10 if i == 1 else -12), me.y + 1, 8, 1 if i == 1 else -1, 1, 18); yield
    if n == 'gullet':
        yield from me.play(K(dict(chest=(-3, 0), head=(-5, -5), grin=1, mane=.3, hot=2), 4, how='both'), K(dict(chest=(3, 2), head=(8, 4), grin=1, mane=-.2, hot=2), 2, how='into')); me.m['grin'] = 0; x, y, up = me.at('jaws'); gullet_kit.snap_(c, x - 5, me.y + 1, up, L); c.jolt = 2; yield from wait(1)
    if n == 'wings':
        yield from me.play(K(dict(fly=1, beat=.9, chest=(-1, -2), head=(1, -4), tail=.6, hot=2, glow=1), 4, how='both'), K(dict(fly=1, beat=-.8, chest=(1, 3), head=(3, 3), tail=-.2, hot=2), 2, how='into')); [wings_air.gust(me.wind, me.x + 18 * s, me.y, 'right' if s > 0 else 'left', 26, L, size=.8) for s in (1, -1)]; c.jolt = 2; yield from wait(1)
    if n == 'tail':
        T = u.T; T.to((178, 40, 0, 60, 1.15), 4, lag=.3); yield from me.play(K(dict(hip=(1, 2), chest=(1, 1), head=(3, 2)), 4, how='both')); T.smear_on(); T.to((181, -30, 0, 20, 1.25), 2, 'into', lag=.2); yield from me.play(K(dict(hip=(-2, -1), chest=(-1, 0), head=(-2, -3)), 3, how='into')); T.smear_off(); x, y, _ = T.tip; tail_rig.split(c, x - 12, x + 10, me.y + 1, L); puffed(c, x, me.y + 2, 9, -1, 1, 18); c.jolt = 3; yield; T.rest()
    if n == 'clay':
        yield from me.play(K(dict(chest=(-2, -3), head=(0, -3), fn=(7, 11), hot=2), 5, how='both'), K(dict(chest=(2, 3), head=(4, 4), fn=(5, 0), hot=2), 2, how='into')); x, y, _ = me.at('near'); clay_kit.splat(c, x, me.y + 1, 0, L, 1.); puffed(c, x + 6, me.y + 2, 8, 1, 1, 18); c.jolt = 4; yield from wait(1)
    if n == 'storm':
        yield from me.play(K(dict(chest=(0, 2), head=(3, 6), mane=.2), 4, how='both'), K(dict(chest=(-1, -2), head=(-1, -5), mane=1, hot=2), 2, how='snap')); a, b = [storm_kit.tip(u, i) for i in (0, 1)]; bolts(me, [((a[0], me.y - a[2]), (b[0] + 3, me.y - b[2] + 1)), ((min(a[0], b[0]) - 1, me.y - a[2] + 3), (me.x - 17, me.y - 27))], 7); yield from wait(1)
    if n == 'fire':
        yield from me.play(K(dict(chest=(-2, 1), head=(-3, 1), hot=1), 4, how='both')); u.stove.swell = .9; x, y, up = me.at('chest'); yield from me.play(K(dict(chest=(2, -2), head=(0, -5), grin=1, hot=2, mane=.5), 2, how='snap')); c.burst('ember', x + 5, me.y + 1, up, 14, 2.6, 0, 100, lift=1.2, life=15); lit_(c, x + 10, me.y + 1, 24, 6, 's', 1); yield from wait(1)
        for _ in range(1): u.stove.swell = .4; yield
        u.stove.swell = 0.
    yield from me.play(K(me.rest, 3, how='both')); me.m = dict(me.rest); me.calm = True
def arrives(me, b, L, tone=None, n=5, size=1.36, stay=0, after=None):       # it is there: a third too big for n frames, then it sits; stay: frames he keeps his pose
    c = me.c; w = me.has[b]; w.gone = 0.; mark(me, b, L); c.jolt = 2 + L // 2; a = dict(me.m)
    for i in range(n + 1):
        i == stay and after and after(); w.size = 1 + (size - 1) * ((.7, 1.17)[i] if i < 2 else 1 if i < n else .45); w.hot = 0. if tone else (1., .6, .5, .5, .3, 0, 0)[i]; w.tone = tone if tone and i < 3 else None; me.dim = 1. if i < n - 1 else .5
        me.m = {k: tuple(lerp(p, q, .25) for p, q in zip(v, me.rest[k])) if isinstance(v, tuple) else lerp(v, me.rest[k], .25) for k, v in me.m.items()} if i >= max(2, stay) else me.m; yield
    me.has = {b: Part()}; me.dim = 0.
def shake_(me, a, b):
    """like a wet beast: the old part breaks off him and lies in the grass, the new one comes up out of the dust"""
    c = me.c; me.dim = .5; yield from me.play(K(dict(chest=(-1, 3), head=(-2, 4), hip=(0, 2), wing=-.1), 3, how='both')); me.dim = 1.; old = me.piece(a); me.has = {b: Part(1.)}
    crumbles(c, Cell({p: DUSTY.get(v, v) for p, v in old.px.items()}, True), me.x, me.y, 15, 4 + NAMES.index(a), 20, 4, 12); x, y, up = me.at(ROOT_[a]); c.jolt = 3; puffed(c, x, me.y + 2, 8, -1 if x < me.x else 1, 1, 18)
    for i in range(8):
        s = math.sin(i * 2.1 + .6) * (1 - i / 14); me.m = {**me.rest, 'chest': (2.6 * s, 1.5), 'head': (-4 * s, 2 + 4 * abs(s)), 'hip': (-2 * s, .8), 'flap': 5 * s, 'mane': .7 * abs(s), 'swing': -7 * s, 'wing': .35 * abs(s), 'tail': .3 * s}
        i % 2 == 0 and c.bit(me.x + random.uniform(-14, 14), me.y + 1, 22, 2.8 * s, 0, 1.6, .2, 24, 'uuw', shape='flake', rest=8, glow=False); i == 4 and puffed(c, me.at(ROOT_[b])[0], me.y + 2, 9, 1, 1, 18); yield
    yield from arrives(me, b, me.L, DUSTY)
def path(a, b):
    """over the body from part to part, along his back or his breast"""
    P = {'tail': -2, 'wings': 0, 'fire': 2, 'clay': 3, 'dust': 1, 'storm': 4, 'gullet': 5}; ends = [AT_[a], AT_[b]]; back = P[a] > P[b]; mid = [n for k, n in ((-1, 'belly'), (1, 'chest'), (3.5, 'nape')) if min(P[a], P[b]) < k < max(P[a], P[b])]
    return [ends[0], *(mid[::-1] if back else mid), ends[1]]
def light_(me, a, b):
    """he stands like iron; the old part burns out, its light creeps along his seams to the next and bursts there"""
    c = me.c; w = me.has[a]; me.calm = False; me.has[b] = Part(1.); me.m = {**me.rest, 'hot': 0}; me.dim = .5
    for i in range(3): w.hot = (1., .7, 0)[i]; w.tone = COLD if i == 2 else None; yield; me.dim = 1.
    run_(me, path(a, b), 8); x, y, up = me.at(AT_[a])
    for i in range(8):
        w.gone = F.clamp((i - 1) / 6); i % 2 == 0 and i < 8 and c.bit(me.at(ROOT_[a])[0] + random.uniform(-7, 7), me.y + 1, max(4, up + random.uniform(-6, 5)), .3, 0, .1, .08, 20, 'uww', shape='flake', rest=6, glow=False); me.tremble = 1 if i > 6 else 0; yield
    me.tremble = 0; del me.has[a]; me.m = {**me.rest, 'chest': (0, -2), 'head': (0, -3), 'mane': .4, 'hot': 2}; yield from arrives(me, b, me.L)
def threads(me, a, n):                              # the old part goes to dust and is drawn into his teeth: low round his breast from behind him, from above over his nose
    c = me.c; t0 = c.t; r = random.Random(NAMES.index(a)); P = sorted(me.piece(a).px); S = [(r.choice(P), r.uniform(0, .5), r.uniform(-4, 4), r.choice((1.2, 1.7, 2.3))) for _ in range(11)] if P else []
    def d(sc, t):
        k = (t - t0) / n; px = {}; J = me.spot('jaws'); J = J[0] + 1, J[1] + 1
        if not 0 <= k < 1: return
        for (x, y), late, off, w in S:
            m = (J[0] + 9 + off, J[1] - 9 + off) if y < J[1] - 3 else (J[0] + 10 + off, -4 + off * .5); e1 = (k - late) / .5; e0 = max(0, e1 - .4)
            for j in range(26):
                e = lerp(e0, e1, j / 25)
                if not 0 <= e <= 1: continue
                e = e ** 1.5; X, Y = [(1 - e) ** 2 * p + 2 * e * (1 - e) * q + e * e * z for p, q, z in zip((x, y), m, J)]; wave = 2.6 * math.sin(e * 7 + late * 40) * (1 - e); X, Y = X + wave * .5, Y + wave; h = w * (.3 + .7 * math.sin(math.pi * min(1, .2 + .8 * j / 25))) * (1.15 - .5 * e)
                for u in range(-2, 3):
                    for v in range(-2, 3):
                        if math.hypot(u, v) <= h and red.grain((X + u) / 2.2 - t * .6, (Y + v) / 1.4, 3) > .62 - .4 * j / 25: px[math.floor(X + u), math.floor(Y + v)] = 'o' if e > .8 else 'u' if v <= 0 else 'w'
        put_(c, sc, px, me.x, me.y, z=3)
    c.each.append(d)
def flame(me, aim, n=9, size=1.):                   # one breath out of his teeth: thin at the mouth, torn wide where it breaks on the part
    c = me.c; t0 = c.t
    def d(sc, t):
        k = t - t0
        if not 0 <= k < n + 4: return
        s = me.spot('jaws'); s = s[0] + 1, s[1] + 1; e = aim(); g = math.dist(s, e) or 1; ux, uy = (e[0] - s[0]) / g, (e[1] - s[1]) / g; hi, lo = F.snap(k, -1, 3) * 1.25, 1.25 * F.ease(k, n - 3, n + 4); px = {}
        for j in range(round(g * 2.6) + 8):
            v = j / (g * 2)
            if not lo <= v <= hi: continue
            w = size * (1. + 5. * min(1, v) + 3 * max(0, v - .85) * 4) * (1 - .5 * lo)
            for m in range(-round(w * 2), round(w * 2) + 1):
                z = m / 2 / w; h = 1.1 - abs(z) - .35 * max(0, v - .5) + (red.grain(v * g / 4 - k * 1.3, z * 2 + 9, 4) - .5) * 1.5 - .4 * lo
                if h > .05: p = math.floor(s[0] + ux * g * v - uy * m / 2 + .5), math.floor(s[1] + uy * g * v + ux * m / 2 + .5); px[p] = 'W' if h > 1.1 else 's' if h > .7 else 'o' if h > .36 else 'r' if h > .16 else 'w'
        put_(c, sc, fd.mend({p: v for p, v in px.items() if p[1] < 3}, 6), me.x, me.y, z=3)
    c.each.append(d)
BENT = dict(wings=dict(sweep=.8, fsweep=.8, low=.15, chest=(-3, 1), head=(-6, 1)), tail=dict(chest=(-2, 3), head=(-3, 9), hip=(1, 1)), clay=dict(chest=(-3, 0), head=(-4, 9), fn=(6, 5)), fire=dict(chest=(-1, -2), head=(-2, -6)),
            gullet=dict(chest=(-1, -1), head=(-2, -5)), storm=dict(chest=(0, 3), head=(2, 9)), dust=dict(chest=(0, 3), head=(1, 9)))
def breath_(me, a, b):
    """he draws the old part in as dust and breathes the new one alight; what his mouth cannot reach is lit from inside"""
    c = me.c; me.calm = False; w = me.has[a]; me.dim = .5; w.tone = DUSTY; inside = b not in ('wings', 'tail', 'clay'); threads(me, a, 8); i = 0
    for _ in me.play(K(dict(chest=(-2, -1), head=(-3, -3), grin=1, hot=2, mane=.3), 4, how='both')): i += 1; w.gone = i / 4; me.dim = 1.; yield
    n = me.has = {b: Part(1., tone=COLD)}; w = n[b]; i = 0
    if b == 'tail': me.worn[b].T.to((60, -14, -42, 10, 1.25), 4, 'out', lag=.1)
    for _ in me.play(K({**BENT[b], 'grin': 0 if inside else 1, 'hot': 2}, 3, how='both')): i += 1; w.gone = 1. if inside else 1 - i / 3; yield
    if inside:
        if b == 'gullet': run_(me, ['jaws', 'chest', 'chest', 'jaws'], 6, .6)
        elif b == 'fire': run_(me, ['jaws', 'nape', 'chest'], 5, .6)
        else: J = me.spot('jaws'); run_(me, [(J[0] - 3, J[1] - 2), 'chest', AT_[b]], 6, .6); c.rise_('ember', me.x + J[0], me.y + 1, -J[1], 4, 3, .8, 12)
        for i in range(4): w.gone = 1 - i / 4 if b not in ('gullet', 'fire') else 1.; me.tremble = i % 2; yield
        me.tremble = 0; yield from arrives(me, b, me.L)
    else:
        aim = lambda: {'wings': lambda: (me.spot('jaws')[0] + 17, me.spot('jaws')[1] + 1), 'tail': lambda: (lambda T: ((T[0] - me.x), T[1] - me.y - T[2]))(me.worn[b].T.tip), 'clay': lambda: (me.spot('near')[0] + 1, me.spot('near')[1] - 3)}[b]()
        flame(me, aim, 8, .8 if b == 'clay' else 1.); c.jolt = 1
        for i in range(4): w.hot = F.clamp(i / 3) * .6; w.tone = COLD if i < 2 else None; me.m['head'] = (me.m['head'][0] + .4 * math.sin(i * 1.4), me.m['head'][1]); yield
        me.m['grin'] = 0
        yield from arrives(me, b, me.L, size=1.2 if b in ('tail', 'wings') else 1.36, stay=4, after=me.worn[b].T.rest if b == 'tail' else None)
def swap(way, rule):
    def scene(L):
        c = Stage(); me = Seven(c, 100, 86, L, 'dust')
        def g():
            strip.say(rule); yield from me.stand(6)
            for a, b in zip(NAMES, NAMES[1:] + NAMES[:1]): strip.say(SAYS[b]); yield from way(me, a, b); yield from deed(me, b)
            me.i = -7; yield from me.stand(6)
        return reel(c, g())
    return scene
def ages(L):
    """one change at each age: the tail hands over to the horns"""
    c = Stage(); me = Seven(c, 100, 88, L, 'tail', ('tail', 'storm'))
    def out(n, k=.6):                               # the tail burns out from its light on
        w = me.has['tail']; w.tone = COLD; w.hot = 0
        for i in range(n): w.gone = max(w.gone, F.clamp((i + 1) / n)); yield
    def g():
        strip.say(('a whelp: a thorn on its tail', 'half grown: a ridge of plates', 'grown: a split tail, lit')[L - 1]); yield from me.stand(18); strip.say(('one spark. it has to try twice', 'the light runs through him to the horns', 'from both ends at once, the turf cracks')[L - 1]); me.calm = False; me.dim = .5; w = me.has['tail']; w.hot = 1.; yield; w.hot = .6; me.dim = 1.; yield; me.has['storm'] = Part(1.)
        if L == 1:
            w.hot = 0; w.tone = COLD; run_(me, ['tail1', 'tail4', 'belly'], 8, .4); yield from me.play(K(dict(head=(-2, 2)), 10, how='both')); c.rise_('uuww', me.x - 2, me.y + 1, 12, 3, 4, .6, 16, glow=False); yield from me.play(K(dict(chest=(0, 3), head=(1, 6)), 5, how='both')); yield from me.play(K(dict(chest=(-1, -2), head=(-1, -3), fn=(4, 7)), 4, how='both'), K(dict(chest=(1, 2), head=(2, 2)), 2, how='into')); c.jolt = 2; puffed(c, me.at('near')[0] + 3, me.y + 1, 6, 1, 1, 14); run_(me, ['tail1', 'tail4', 'belly', 'nape', 'horn'], 7); c.go(out(6)); yield from me.play(K(dict(chest=(0, -1), head=(1, -4), hot=2), 7, how='both'))
        if L == 2: run_(me, ['tail1', 'tail4', 'belly', 'chest', 'nape', 'horn'], 16, .45); c.go(out(10)); yield from me.play(K(dict(hip=(0, -2), hot=2, tail=.3), 5, how='both'), K(dict(hip=(0, 0), chest=(0, -2), hot=2, wing=.35), 5, how='both'), K(dict(chest=(0, -1), head=(1, -4), mane=.7, hot=2, wing=.2), 7, how='both'))
        if L == 3:
            run_(me, ['tail1', 'tail4', 'belly', 'nape'], 9, .7); run_(me, ['jaws', 'chest', 'nape'], 9, .7); c.go(out(9)); t0 = c.t + 5; R = rays(7, 38, 6); c.each.insert(0, lambda sc, t: 0 <= t - t0 < 34 and turf(sc, R, F.snap(t - t0, 0, 7), 1 - (t - t0) / 26, me.x, me.y + 1)); yield from me.play(K(dict(chest=(0, 3), hip=(0, 2), head=(1, 5), hot=2), 5, how='both')); c.jolt = 4; puffed(c, me.x - 20, me.y + 2, 9, -1, 1, 18); puffed(c, me.x + 22, me.y + 2, 9, 1, 1, 18); yield from me.play(K(dict(chest=(0, -1), head=(0, -4), mane=.8, hot=2, wing=.5), 6, how='both'))
        me.has.pop('tail'); strip.say(('one horn that snaps', 'forked horns, a spark runs down his mane', 'black glass horns: lightning out of both')[L - 1]); yield from arrives(me, 'storm', L); u = me.worn['storm']; tip = lambda i: (lambda q: (q[0], me.y - q[2]))(storm_kit.tip(u, i)); yield from wait(3)
        if L == 1:
            yield from me.play(K(dict(chest=(-3, 1), head=(-4, 4)), 6, how='both'), K(dict(chest=(4, 3), head=(7, 9), mane=.3), 2, 5, how='into')); x, y = tip(0); bolts(me, [((x, y), (me.x + 40, me.y + 1))], 6); storm_kit.fern(c, me.x + 40, me.y + 2, 6, 1); c.jolt = 2; yield from wait(4); yield from me.play(K(me.rest, 8, -5, 'both'))
        if L == 2: yield from deed(me, 'storm')
        if L == 3:
            yield from me.play(K(dict(chest=(-3, -6), head=(-3, -8), fn=(4, 10), ff=(5, 8), hip=(0, 3), mane=.8, wing=.6, hot=2, grin=1), 8, how='both')); yield from wait(2); a, b = tip(0), tip(1); A, B = (me.x - 46, me.y + 2), (me.x + 50, me.y + 3); bolts(me, [(min(a, b), A), (max(a, b), B)], 12, w=1.4); [storm_kit.fern(c, *p, 11, 3) for p in (A, B)]; [lit_(c, *p, 22, 5) for p in (A, B)]; c.jolt = 4; me.tremble = 1; yield from wait(9); me.tremble = 0
            yield from me.play(K(dict(chest=(2, 3), head=(4, 3), hip=(0, 1), mane=.4, hot=2, grin=1), 3, how='into')); c.jolt = 4; puffed(c, me.x + 20, me.y + 2, 9, 1, 1, 18); yield from wait(5); yield from me.play(K(me.rest, 8, how='both'))
        yield from me.stand(36 if L == 2 else 24)
    return reel(c, g())
L_ = dust_mane.looped; SWAPS = dict(swap_a=L_(swap(shake_, 'he shakes the old one off')), swap_b=L_(swap(light_, 'the light runs to the next part')), swap_c=L_(swap(breath_, 'he breathes the next one alight')), ages=ages)
