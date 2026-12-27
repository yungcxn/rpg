# antlers_play.py: how he moves with the antlers: hook, rake, into the earth, the head thrown up, the call of the clouds; what he borrows from the old rubbed set: storm.py
from antlers_sky import *
from storm import F, crabs, paws, WAYS_, mid, rubbing, still
from tall import Ogre
class Giant(Ogre):                                  # the game's ogre, and black in the bolt as the small ones are
    def __init__(s, c, x, y, **k): super().__init__(c, x, y, **k); s.shock = 0; s.load = 0; s.speed = .8
    def tick(s): s.shock -= 1; super().tick()
    def draw(s, sc):
        if s.shock > 0: s.flash = 0; s.tint = {v: 'k' if v in 'kwnurbg' else 'w' for v in 'kwnrubosWyBgRclpie'}
        super().draw(sc); s.tint = None
    def club(s, me=None, reach=0):                  # up, held, down in three frames with a step: what lies under it is hit
        s.pose = 'wind'; s.held_ = True; yield from wait(12)
        for i in range(3): s.x += s.f * 3; yield
        s.pose = 'hit'; s.c.puff_dust(s.x + 30 * s.f, s.y, 9, s.f, 1, 16); s.c.jolt = 4; s.c.burst('dirt', s.x + 30 * s.f, s.y, 1, 8, 2, lift=2.4, shape='chip', rest=12, glow=False)
        if me and abs(me.x - s.x) < reach: me.struck(s.f, 1.6)
        yield from wait(9); s.pose = None; s.held_ = False
def keyed(tilt, **k): return tilt, k
def poses(L):
    d = DOWN[L - 1]
    return dict(back=keyed(-.15, hip=(-2, 2.5), chest=(-4, -1), head=(-6, -5), wing=.4, tail=.7, fn=(-2, 0), hot=1), hook=keyed(.95, hip=(2, .5), chest=(5, 3.5), head=(10, 7), wing=-.4, tail=-.2, fn=(7, 0), hot=2, grin=1),
                low=keyed(.75, hip=(1, 0), chest=(1, 4.5), head=(2, d * .75), wing=-.3, tail=-.1, hot=1), up=keyed(-.42, hip=(-2, 4), chest=(-3, -7), head=(-5, -11), fn=(3, 8), ff=(4, 3), wing=1, tail=.9, hot=2, grin=1),
                rake=keyed(-.1, hip=(0, 2.5), chest=(3, -4), head=(7, -7), fn=(4, 6), ff=(4, 2), wing=.8, tail=-.3, hot=2, grin=1), call=keyed(-.2, hip=(-2, 2), chest=(-3, -2), head=(-4, -5), fn=(2, 0), wing=.5, tail=.5, hot=1.3),
                earth=keyed((1.4, 1.05, .85)[L - 1], hip=(1, -.5), chest=(3, 6), head=(6, d), fn=(5, 0), ff=(5, 0), wing=-.2, tail=1, hot=2))
def pose(me, name, n, go=0, how='both', **k): t, p = poses(me.level)[name]; me.to = t; p = {**p, **k}; return Key({'nod': .9 * max(0, p['head'][1]), **p}, n, go, how)      # his neck is long: the head alone goes all the way down
def blow(me, first, then, on, wind=6, go=7, at=2, fall=3):      # weight away, three frames of it, the touch on frame at, held
    yield from me.play(pose(me, first, wind)); me.smear_on()
    for i, _ in enumerate(me.play(pose(me, then, 3, go, 'into'))): i == at and (on(), setattr(me.c, 'stop', 2)); yield
    me.smear_off(); yield from me.play(pose(me, then, fall)); me.to = 0.
def foremost(me): E = [q for v in me.ends.values() for q in v]; return me.world(max(E, key=lambda q: q[0])) if E else me.at('brow')
def broken(c, f, power=2., n=3, way=0):              # where three or more fall in one stroke: three large pieces each, few sparks, one breath of smoke
    if f.hidden: return
    f.stunned = 0; shatter(c, f, n, power, None, 1.9, 26, 3, way); c.burst('ember', f.x, f.y, f.high, 4, 2.2, lift=1.5, life=16); c.puff(f.x, f.y, f.high, 6, 'bnnk', 16)
def root(c, x, y, E, lv, onhit=None):
    """one lightning in the turf: a bent trunk to the farthest of E [(x, y, foe or None)], thick at its root, a point at its end; the others leave it as arms, twigs stand off all of them, no two alike. white, then gold and orange as it thins, then a torn black crack, grass in it"""
    seed = random.randrange(99); t0 = c.t; E = sorted(E, key=lambda e: -math.hypot(e[0] - x, e[1] - y)); s = 1 if E[0][0] > x else -1; W0 = (2., 2.6, 3.2)[lv - 1]; ways = []; done = set()
    def bent(a, b, k, amp, m=3):                    # few long legs, each thrown to the other side, never the same length
        U = ((0, .2, .34, .62, .74, 1), (0, .3, .46, .8, 1), (0, .42, .6, 1))[3 - m]; dx, dy = b[0] - a[0], b[1] - a[1]; l = math.hypot(dx, dy) or 1; return [(a[0] + dx * u - dy / l * o_, a[1] + dy * u + dx / l * o_ * .6) for i, u in enumerate(U) for o_ in [0 if i in (0, len(U) - 1) else amp * (1 if (i + k) % 2 else -1) * (.6 + .8 * noise2(i, k, seed))]]
    trunk_ = bent((x, y), E[0][:2], seed % 2, 7 + lv); ways.append((trunk_, 0., W0, .25))
    for i, e in enumerate(E[1:]): q = min(trunk_[1:-1], key=lambda p: abs(math.hypot(p[0] - x, p[1] - y) - math.hypot(e[0] - x, e[1] - y) * (.3 + .2 * i))); ways.append((bent(q, e[:2], i, 4 + lv, 2), math.hypot(q[0] - x, q[1] - y), W0 * .62, .2))
    for w, (P, at, r, _) in enumerate(list(ways)):  # twigs: out of the bends, forward and off to the side the bend throws them
        for j in range(1, len(P) - 1):
            if (j + w) % (3 if w else 4) == 3: continue
            p, q, n_ = P[j - 1], P[j], P[j + 1]; a = math.atan2((q[1] - p[1]) / .6, q[0] - p[0]) + (.25 if j % 2 else -.2); l = (9 + 4 * lv) * (.55 + .9 * noise2(j, w, seed)); e = (q[0] + math.cos(a) * l, q[1] + math.sin(a) * l * .6); ways.append(([q, (lerp(q[0], e[0], .55) - (e[1] - q[1]) * .25, lerp(q[1], e[1], .55) + (e[0] - q[0]) * .12), e], at + math.hypot(q[0] - x, q[1] - y) * (not at), r * .45, 0.))
    speed = 17; c.until = max(getattr(c, 'until', 0), t0 + 33); D = []
    for P, at, r0, r1 in ways:
        l = sum(math.dist(a, b) for a, b in zip(P, P[1:]))
        D.append((P, at, r0, r1, l))
    def d(sc, t):
        k = t - t0; o = {}
        if k > 26: return
        thin = 1 if k < 5 else max(0, 1 - (k - 4) / 4); W, F_, K = set(), set(), {}
        for P, at, r0, r1, l in D:
            grown = ((k + 1) * speed - at) / l
            if grown <= 0: continue
            for q, u in taper(P, lambda u: (r0 * (1 - u) ** .7 + r1) * (thin if k > 4 else 1) if u <= grown else -1).items():
                if u > grown: continue
                if k < 10 and (k < 6 or u < 1.05 - .13 * (k - 5)): W.add(q); r1 and u < .72 and F_.add(q)
                elif k >= 7 and noise2(q[0] // 3, q[1], seed) > .2 + .035 * (k - 7) + .3 * u: K[q] = 'k'
        for r, v, S in ((2, 'o', F_), (1, 'o', W), (1, 's', F_)) if k < 6 else ((1, 'o', F_),):      # full only at the root and along the trunk; arms and twigs end in points
            for a, b in S:
                for q in ((a + r, b), (a - r, b), (a, b + 1), (a, b - 1)): q not in W and o.__setitem__(q, v)
        o = {**K, **o, **{q: 'W' if k < 6 else 's' for q in W}}; sc.flat(Cell(o, True), 0, 0)
    c.each.append(d)
    def g():
        for k in range(9):
            for f in [f for f in c.foes if f not in done and not f.hidden]:
                for P, at, r0, r1, l in D:
                    if any(at + math.hypot(q[0] - P[0][0], q[1] - P[0][1]) <= (k + 1) * speed and abs(q[0] - f.x) < f.w and abs(q[1] - f.y) < 9 for a, b in zip(P, P[1:]) for q in ((lerp(a[0], b[0], v), lerp(a[1], b[1], v)) for v in (0, .33, .66, 1))):
                        done.add(f); leaps(c, f.x, f.y + 2, (28, 34, 42)[lv - 1], lv, 1., 9); zap(c, f, lv, 1., 1.2 * s, 2.2); fern(c, f.x, f.y + 2, 9 + 2 * lv, lv); onhit and onhit(f); c.go(after(6, one(lambda f=f: broken(c, f, 2.)))); break
            yield
    c.go(g())
def hop(c, f, g, L, late=2):
    """from one foe on to the next: one kinked line over the gap between their two backs, three frames whole, two torn; the next one gets it on its first frame"""
    t0 = c.t; seed = random.randrange(99); side = lambda f, s: (f.x + s * 3, f.y - f.high - f.lift - 1)
    def d(sc, t):
        k = t - t0 - late
        if not 0 <= k < 5: return
        s = 1 if g.x > f.x else -1; a, b = side(f, s), side(g, -s); X = lambda u: lerp(a[0], b[0], u); Y = lambda u: lerp(a[1], b[1], u); h = 9 + 2 * L; j = (0, 0, 1, 1, 1)[k]
        P = [a, (X(.22), Y(.22) - h * (1, .7)[j]), (X(.4), Y(.4) - h * (.35, .9)[j]), (X(.72), Y(.72) - h * (1.15, .55)[j]), b]; T = taper(P, lambda u: 0); px = {}
        if k < 3:
            for q in T: px.update({(q[0], q[1] + 2): 'o', (q[0], q[1] - 1): 'o'}); L == 3 and px.update({(q[0] + s, q[1] - 2): 'o'})
            for q in T: px[q] = 'W'; px[q[0], q[1] + 1] = 'W' if L > 1 else 's'
        else: px = {(x, y + k - 3): 'so'[k - 3] for (x, y), u in T.items() if noise2(int(u * 7), 3, seed) > .35}
        show(sc, px, max(f.y, g.y), 22)
    c.each.append(d); c.go(after(late, one(lambda: zap(c, g, L, .35, 1.1 if g.x > f.x else -1.1, 1., rays=2))))
def give(c, me, f, L, w, up, far=()):               # a blade goes over through the end that is nearest to the foe, and on from it to the next
    me.n -= 1; P = foremost(me); t0 = c.t; strike(c, lambda: foremost(me) if me.c.t - t0 < 4 else P, lambda: mid(f), L, w, 7, 2); zap(c, f, L, w, 1.5 * me.f, up); fern(c, f.x, f.y + 2, 7 + 2 * L, L); last = f
    for i, g in enumerate(far): hop(c, last, g, L, 2 + 3 * i); last = g
def laden(c, *fs):                                  # what he gave them stays: it jumps over their backs, now here, now there, one more a blow, never at rest
    for f in fs: f.load = 0
    def d(sc, t):
        for i, f in enumerate(fs):
            for j in range(f.load if not f.hidden else 0):
                k = (t + 3 * j + 2 * i) % 6; n = (t + 3 * j + 2 * i) // 6 * 3 + j + 7 * i
                if k > 3: continue
                a, b = noise2(n, 1, 3), noise2(n, 2, 3); x0 = f.x + (a - .5) * 14; s = 1 if b > .5 else -1; y0 = f.y - f.lift - f.high * .7; P = crack((x0 + s * (9 + 5 * b), y0 - 4 - 9 * a), (x0 - s * 3, y0), n, 3.2); px = {}
                if k < 3: hot(px, P, .5)
                else: px = {q: 's' for q, u in taper(P, lambda u: 0).items() if noise2(int(u * 5), n, 2) > .4}
                show(sc, px, f.y, 6)
    c.each.append(d)
def raked(c, me):                                   # the way of the ends of his antlers: bowed streaks beside each other, each torn from its tail
    N = (2, 3, 4)[me.level - 1]
    def end(m, j): m.cell(); E = sorted(m.ends.get(0, []) + m.ends.get(1, []), key=lambda q: -math.hypot(q[0], q[1])); return E[j * 2 % len(E)] if E else None
    for j in range(N): me.track(f'end{j}', lambda m, j=j: end(m, j))
    def d(sc, t):
        px = {}
        for j in range(N):
            T = [q for q in me.tracks[f'end{j}'][1] if t - q[3] <= 2][-3:]
            if len(T) < 2 or t - T[-1][3] > 1 or math.dist(T[-1][:2], T[-2][:2]) < 4 or any(math.dist(p[:2], q[:2]) > 40 for p, q in zip(T, T[1:])): continue
            way = [(p[0], p[1]) for p in gait.crv([(a, b + y, 0) for a, b, y, _ in T], 9)]
            for q, u in taper(way, lambda u: .95 * u ** 2).items():
                if u > .22 + .3 * noise2(q[0], j, me.level): px[q] = 'W' if u > .8 and j == 0 else 's' if u > .55 else 'o'
        show(sc, px, me.y, .8)
    c.each.append(d)
def charge(c, me, big, st, n, L, sink=22, each=lambda i, k: None):      # the clouds are one: it sinks, turns, darkens by the stage; his head goes higher with it
    for i in range(n):
        if i == 1: strip.say('they sink into one, darker by the stage')
        q = poses(L)['call'][1]; K = Key({**q, 'chest': (-3 - i, -2 - 1.5 * i), 'head': (-4 - i, -5 - 2 * i), 'wing': .5 + .15 * i}, 14, how='both')
        for k, _ in enumerate(me.play(K)):
            st[0] = (i + (k + 1) / 14) / n; big.up = UP - sink * st[0]; big.dark = 1 + st[0]; big.spin = 1 + 1.5 * st[0]; each(i, k)
            if k in (9, 11) and i: big.light = .3 + .3 * i; big.at = (-9, 11)[k > 9]
            yield
        strip.stage(i + 1); strike(c, lambda: tip(me), lambda: (big.x - big.w * .6, big.y, big.up - 1), L, .2 + .1 * i, 6, 1, 4)
def fling(me, on=lambda: None, hold=5):             # the head goes up, the forefeet leave the ground: the call to all clouds
    yield from me.play(pose(me, 'low', 6)); me.smear_on(); yield from me.play(pose(me, 'up', 3, 0, 'into')); on(); me.smear_off(); yield from me.play(pose(me, 'up', hold)); me.to = 0.
def pawed(c, me):                                   # full: a short burst out of the ground round his paws
    L = me.level; c.jolt = 3; c.lit(me.x + 6 * me.f, me.y, 30, 4); hits = set()
    for j, a in enumerate((8, 172, -30, 205, 40, 140)[:3 + L]): r = (17, 20, 24)[L - 1] * (1, .8, 1.1, .9, .7, 1)[j]; q = math.radians(a); earth(c, me.x + me.f * 14 * math.cos(q), me.y + 1 + 5 * math.sin(q), a, r, L, 7, 'all', .5, 14, hits=hits)
    fern(c, me.x + 9 * me.f, me.y + 1, 9 + 2 * L, L)
def over(c):                                       # the last blow has fallen: everything ends from here, the wrecks at once
    if c.closing is not None: return
    c.closing = c.t; kit._leave(c, 3.4); c.each.append(lambda sc, t: [setattr(p, 'rest', -1 if t - c.closing > 30 else min(p.rest, p.lie + 9 if p.down else 99)) for p in c.pieces])      # storm_kit.close hides what still flies
def under(c, b): return [f for f in c.foes if not f.hidden and abs(f.x - b.x) < b.w * .8 and abs(f.y - b.y) < 9]
def struck(c, b, L, kill=True):                     # one cloud strikes: all in its shadow's heart
    b.strike(L)
    for j, f in enumerate(under(c, b)): c.go(after(1, one(lambda f=f: (zap(c, f, L, 1.2, .6 if f.x >= b.x else -.6, 2.2), kill and c.go(after(7, one(lambda: f.wreck(2, 11))))))))
def betwixt(c, C, f, L):                             # who stands between two bolts gets a fork of both, out of their lower bend
    for b in sorted(C, key=lambda b: abs(b.x - f.x))[:2]: s = 1 if f.x > b.x else -1; strike(c, (b.x + 2 * s, b.y, 25), (f.x - 3 * s, f.y, f.high + 3), L, .9, 9, 1, 5, 22)
    c.go(after(2, one(lambda: zap(c, f, L, 1.2, .3, 2.4)))); c.go(after(9, one(lambda: f.wreck(2, 11))))
def drift(b, f, n, off=0):                          # after one foe, slowly, never faster than it could walk away
    for i in range(n): u = 1 - (1 - (i + 1) / n) ** 2; b.x += max(-2.2, min(2.2, (f.x + off - b.x) * (.05 + .3 * u))); b.y += max(-.9, min(.9, (f.y - b.y) * .12)); yield
