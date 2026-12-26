"""aura_moves: chapter 1 at play: who is dusted and by what (Dusted), the third light of the three auras, and what fire does to each aura; the clips: aura_play.py. the clouds, the bite, the draw and the blast are dust.py's, as drawn"""
from aura_coat import *
from tall import *
from dust import film
FIRE = dict(s='W', u='s', w='o', o='W')
def tongue(c, a, b, high=11, n=6, tones='Wsor'):
    """fire thrown from a to b (x, y, up): a head, a body torn off behind"""
    t0 = c.t; seed = random.randrange(99)
    def d(sc, t):
        k = (t - t0 + 1) / n; px = {}
        if k > 1.5: return
        for i in range(26):
            q = k - i * .022
            if not 0 <= q <= 1 or i > 8 and noise2(i // 3, t, seed) < i / 34: continue
            x, y, u = lerp(a[0], b[0], q), lerp(a[1], b[1], q), lerp(a[2], b[2], q) + high * math.sin(q * math.pi); r = 2.6 * (1 - i / 28)
            for X in range(-3, 4):
                for Y in range(-3, 4):
                    if math.hypot(X, Y) <= r: px.setdefault((fl(x + X), fl(y - u + Y)), tones[0] if i < 5 else tones[1] if i < 12 else tones[2] if i < 20 else tones[3])
        view(sc, ink(px) if px else px, max(a[1], b[1]) + 2)
    c.each.append(d)
def cast(c, a, b, n=12):
    """dust thrown from a to b: a loose swarm of torn flakes, the first far ahead, thinning out behind"""
    t0 = c.t; S = random.randrange(99)
    def d(sc, t):
        px = {}
        for i in range(22):
            q = (t - t0 + 1) / n - i * .024 - .1 * noise2(i, 1, S)
            if not 0 <= q <= 1: continue
            side = 7 * (noise2(i, 2, S) - .5) * math.sin(q * math.pi); X = fl(lerp(a[0], b[0], q)); Y = fl(lerp(a[1], b[1], q) - lerp(a[2], b[2], q) - (17 + 12 * noise2(i, 3, S)) * math.sin(q * math.pi) + side); w = 1 + (i % 3 == 0) + (i < 9)
            px.update({(X + p, Y): 's' if p < w - 1 or i % 4 == 0 else 'u' for p in range(w)}); i % 3 == 0 and px.update({(X + p + 1, Y + 1): 'u' for p in range(w)})
        view(sc, px, max(a[1], b[1]) + 2)
    c.each.append(d)
class Dusted:
    """coats by foe. a cloud gives one, the aura one each time he steps into it (from level 2 on); up(): his coats go off and the fire jumps to the next within 44 px"""
    def __init__(s, c, me, air):
        s.c, s.me, s.air = c, me, air; s.n, s.seen = {}, {}; [coat(f, s.of, me.L) for f in c.foes]; c.each.append(s.tick); air.on = s.struck; me.D = s
    def of(s, f): return s.n.get(id(f), 0)
    def give(s, f, n=1):
        if f.hidden: return
        s.n[id(f)] = min(3, s.of(f) + n); t0 = s.c.t; s.c.each.append(lambda sc, t: t - t0 < 9 and view(sc, surf(f.x - 10, f.x + 10, f.y + 2, 9 - .8 * (t - t0), t * 3, 7, 1, ends=(4, 4)), f.y + 2))
    def tick(s, sc, t):
        for f in s.c.foes:
            if f.hidden or f.lift > 3: continue
            S = {getattr(b, 'spit', 0) for b in s.air.B if b.T is None and b.kind == 'air' and b.age > 5 and abs(f.x - b.x) < b.rx * .8 and abs(f.y - b.y) < 9}
            q = s.me.L > 1 and s.me.aura.touch(f)
            if q: S.add(('aura', q))
            for q in S:
                if t - s.seen.get((id(f), q), -99) > 9 and t - s.seen.get((id(f), 'coat'), -99) > 11: s.give(f); s.seen[id(f), 'coat'] = t
                s.seen[id(f), q] = t
    def struck(s, f, b):
        if b.thick or s.c.t - s.seen.get((id(f), 'fire'), -99) < 14: return
        s.seen[id(f), 'fire'] = s.c.t
        if s.of(f): s.c.go(s.up(f, 0))
        else: f.hit(1.4 * (1 if f.x >= s.me.x else -1), stun=14, scrap=False)
    def up(s, f, jumps=9, wait_=0):
        yield from wait(wait_); n = s.of(f); c = s.c
        if not n or f.hidden: return
        s.n[id(f)] = 0; f.wore = 0.; s.seen[id(f), 'fire'] = c.t + 6 * n * f.big; w = 1 if f.x >= s.me.x else -1; x, y = f.x, f.y
        near_ = sorted([o for o in c.foes if o is not f and not o.hidden and s.of(o) and math.hypot(o.x - x, (o.y - y) * 1.5) < 44], key=lambda o: abs(o.x - x))[:1 if s.me.L == 1 else 3] if jumps else []
        for i in range(n if f.big else 1):
            s.air.bang(x, y + 1, 7 + 9 * i * f.big, (.42 + .15 * n) if not f.big else .62, n=5, dur=11); f.hit(((2.2, 3., 3)[n - 1] if not f.big else 3) * w, up=(0, 3., 2.)[n - 1], stun=(16, 26, 26)[n - 1], scrap=False); c.jolt = 2 + n
            if f.big: f.hp -= 3; yield from wait(6)
        if n == 3 and not f.big or f.hp <= 0: broken(f, w, 3 if not f.big else 11)
        if n == 3 and s.me.L == 3:                  # 3: who goes up with three coats throws his dust on the clean ones
            for o in [o for o in c.foes if o is not f and not o.hidden and not s.of(o) and 0 < o.x < 200 and math.hypot(o.x - x, (o.y - y) * 1.5) < 86][:3]: cast(c, (x, y, 12), (o.x, o.y, 5)); c.go(after(11, once(lambda o=o: (s.give(o, 2), setattr(o, 'stunned', 8)))))
        yield from wait(3)
        for o in near_: s.of(o) and (tongue(c, (x, y, 9), (o.x, o.y, 6), 14, 9), c.go(s.up(o, jumps - 1, 9)))
def lay(L, kind, x, y, foes, dir='right'):
    c = High(h=HIGH_); c.lit = lambda *a, **k: glint(c, *a, **k); me = Him(c, x, y, L, dir); F = [Foe(c, *f[:2], big=len(f) > 2) for f in foes]; me.mane = Shed(c, me, L); me.aura = AURA[kind](c, me); air = Air(c, L); D = Dusted(c, me, air); return c, me, air, F, D
HIGH_ = 150
def off_(*F, by=26, speed=.7):                      # they have enough and turn away
    for f in F: w = 1 if f.x > f.c.me.x else -1; f.speed = speed; f.way = (f.x + w * by, f.y)
def round_(me, r, dy=20): return [f for f in me.c.foes if not f.hidden and abs(f.x - me.x) < r and abs(f.y - me.y) < dy]
def third(me, D, kind):
    """the end of the light chain: a coat for all round him, each aura in its own way"""
    c = me.c; A = me.aura; strip.tap('light')
    if kind == 'a':                                 # he rears and stamps: the clay flies off his legs
        yield from me.play(Key(dict(hip=(-4, 4), chest=(-6, -9), head=(-7, -11), wing=.7, fn=(2, 13), ff=(5, 16), tail=-.3), 9, how='both'), Key(dict(hip=(0, 0), chest=(3, 3.5), head=(5, 5), wing=-.3, fn=(2, 0), ff=(3, 0)), 2, 3, 'line')); c.jolt = 5; c.stop = 2; A.spend(); t0 = c.t; x0, y0 = me.x + 6 * me.f, me.y; c.thud(x0, y0, 1.)
        P = [(vx, vy, vu, i) for i, (vx, vy, vu) in enumerate(((3.1, .3, 1.7), (2.4, -.7, 2.6), (3.6, .8, 1.), (1.2, 1.1, 2.9), (-1.6, 1., 2.7), (-3., .1, 2.1), (-3.9, .5, 1.1), (-2.3, -.8, 2.8), (3.4, .2, 3.1), (-3.2, -.2, 3.)))][:(6, 8, 10)[me.L - 1]]; laid = set()
        def d(sc, t):
            a = t - t0 + 1
            for vx, vy, vu, i in P:
                u = vu * a - .17 * a * a; land = vu / .17; b = min(a, land); x, y = x0 + vx * b, y0 + 2 + vy * b
                if a >= land and i not in laid: laid.add(i); A.lie.append([x, y, t, random.randrange(99), 0]); c.jolt = max(c.jolt, 1)
                if a < land:
                    g = shard(0, 0, 40 * i + (a * 31 if a < land else 0), 10 - i % 3, 5, me.L, i, a < land); sc.flat(Cell({(p, 1): 'g' for p in range(-3, 4)}), x, y); sc.put(Cell(g, True), x, y, lift=max(0, u) + 1, shadow=False)
            if a < 20:
                for w in (-1, 1): r = 8 + 54 * EASE['out'](a / 20); view(sc, surf(x0 + w * r - 16, x0 + w * r + 16, y0 + 2 + w, 18 * (1 - a / 23), t * 2, 4 + w, w, ends=(5, 5)), y0 + 3)
        c.each.append(d); c.go(coats(me, D, 74, 4.))
        yield from me.play(Key(dict(chest=(2, 4), head=(4, 6)), 9), Key({}, 8, -3, 'both'))
    elif kind == 'b':                               # he shakes from mane to tail: the tide runs out and comes back
        yield from me.play(Key(dict(hip=(-2, 3), chest=(-4, 2), head=(-6, -2), wing=.4, tail=.3), 6, how='both')); c.go(coats(me, D, 74, 4.6))
        def flow():
            for i in range(36): A.out = 44 * math.sin(min(1, (i + 1) / 11) * math.pi / 2) * (1 - EASE['both'](max(0, (i - 16) / 19))); A.wave = max(A.wave, 1.3 if i < 14 else 0); yield
            A.out = 0.
        c.go(flow()); c.jolt = 3
        for i in range(9): w = 1 - 2 * (i % 2); yield from me.play(Key(dict(chest=(2, 2 + w * .5), head=(3 + 2.5 * w, 3 - 2 * w), wing=-.2 + .25 * w, tail=.3 * w, mane=.5 * w), 2, how='line'))
        yield from me.play(Key({}, 6, how='both'))
    else:                                           # he goes low and jerks up: the ground under each of them lets go
        yield from me.play(Key(dict(hip=(-1, 3), chest=(1, 6), head=(5, 10), wing=-.3), 8, how='both')); A.pull = 1.3; c.jolt = 4
        for f in round_(me, 78): c.go(lets_go(c, f, D))
        for i, (p, q, h) in enumerate(((30, 5, 40), (-34, -4, 50), (56, -7, 58), (-60, 7, 36), (4, 14, 30), (76, 4, 44))[:(3, 5, 6)[me.L - 1]]): c.go(after(1 + abs(p) // 14, geyser(me, me.x + p * me.f, me.y + q, h, i, 24)))
        yield from me.play(Key(dict(hip=(-1, -1), chest=(-3, -5), head=(-4, -9), wing=.8, mane=.8, tail=.4), 3, how='line'), Key(dict(chest=(-2, -4), head=(-3, -7), wing=.7, mane=.6), 12), Key({}, 7, how='both'))
    me.calm = True
def geyser(me, x, y, high, seed=0, n=22, air=None):
    """the ground there lets go: a torn pillar of dust shoots up, a sod rides on it; with air it stays hanging, and can be lit"""
    c = me.c; t0 = c.t; w = 5 + high // 10
    def d(sc, t):
        a = t - t0 + 1
        if a > n: return
        k = EASE['out'](min(1, a / 6)); fall = max(0, (a - n * .55) / (n * .45)); view(sc, curtain(x, y, w, max(4, high * k), t * 3, seed, to=3 - seed % 3 * 3, thin=.3 * fall), y + 1); view(sc, surf(x - w - 5, x + w + 5, y + 2, 6 * (1 - fall), t, seed, ends=(4, 4)), y + 2)
        if seed % 2 == 0 or air is not None: sod(sc, x + seed % 2 * 4 - 2, y + 1, 5 + seed % 3, (high * .8) * k * (1 - fall ** 2), (-.3, .25, -.15)[seed % 3], seed)
    c.each.append(d); c.jolt = max(c.jolt, 2); c.burst('turf', x, y, 2, 5, 2, lift=2.4, life=16)
    if air is not None:
        yield from wait(4); B = [air.add(x + i % 2 * 3 - 1, y, 5 + i * (high - 12) / 3, 8.5 - i * .9, 7, kind='hang', life=112, k=.8) for i in range(4)]; [setattr(b, 'fix', .2) for b in B]
    yield
def coats(me, D, r, speed):
    for f in sorted(round_(me, r), key=lambda f: abs(f.x - me.x)): me.c.go(after(max(1, round((abs(f.x - me.x) - 14) / speed)), iter((D.give(f),)) if False else once(lambda f=f: (D.give(f), setattr(f, 'stunned', 8)))))
    yield
def once(fn): fn(); yield
def lets_go(c, f, D, n=26):
    t0 = c.t; x, y = f.x, f.y; f.held_ = True
    def d(sc, t):
        a = t - t0
        if a < n: k = EASE['out'](min(1, a / 7)); view(sc, rain(x, y + 4, 12, 34 * k + 4, t * 1.6, 3, 0, max(0, (a - 16) / 10)), y + 4); [sod(sc, x + p, y + q, w, (7 + w) * math.sin(min(1, a / n) * math.pi), z, w) for p, q, w, z in ((-13, 4, 4, -.3), (11, 6, 5, .25))]
    c.each.append(d); yield from wait(4); D.give(f)
    for i in range(12): f.lift = 3 * math.sin((i + 1) / 13 * math.pi); yield
    f.lift = 0; f.held_ = False
def aura_burns(me, D, A, n=16):
    """the spark goes into what he wears round his feet: it burns itself out, and whoever it touches goes up"""
    c = me.c; A.fire = c.t; A.wave = A.pull = 1.3; S = sorted([f for f in c.foes if not f.hidden and D.of(f) and (A.touch(f) or abs(f.x - me.x) < 50 and abs(f.y - me.y) < 14)], key=lambda f: abs(f.x - me.x)); me.tint = BLACK; c.jolt = 4; c.lit(me.x, me.y + 2, 46)
    for i, f in enumerate(S): c.go(D.up(f, 9, 2 + 6 * i))
    for i in range(n): A.out = 14 * math.sin(i / n * math.pi); yield
    A.fire = None; A.out = 0; A.spend(); [burnt(c, me.x + a, me.y + b, r, r * .42, 46) for a, b, r in ((-30, 0, 9), (-6, 6, 6), (22, 5, 11), (37, -3, 5))]; me.tint = None
def aim(me, tap=True):                              # the bite with nothing before it: the spark goes down into what lies at his feet
    c = me.c; tap and strip.tap('heavy'); yield from me.play(Key(dict(UPS, grin=1, head=(-4, -3)), 7, how='both'), Key(dict(OUT, grin=0, head=(6, 10), chest=(3, 5), hot=2), 2, 1, 'line')); x, y, u = me.at('jaws'); spark(c, x + 2 * me.f, y, u, 1.); c.stop = 2; yield from me.play(Key(dict(OUT, grin=0, head=(6, 11), chest=(3, 5), hot=2), 3))
def cakes_burn(me, D, A):                           # a: from cake to cake, back along his way
    c = me.c; Q = sorted(A.lie, key=lambda q: abs(q[0] - me.x)); i = 0; done = set()
    for x, y, t0, seed, hit in Q:
        if done and min(abs(x - o) for o in done) < 6: continue
        if abs(x - me.x) < 15: continue
        done.add(x); D.air.bang(x, y + 1, 6, .62, n=5, dur=9); A.lie[:] = [q for q in A.lie if abs(q[0] - x) > 6]
        for f in c.foes: not f.hidden and D.of(f) and abs(f.x - x) < 10 and c.go(D.up(f, 9, 2))
        yield from wait(3)
def surf_burns(me, D, stages, f=None):                      # b: the tide let go: a burning surf that rolls ahead, breaks and dies
    c = me.c; t0 = c.t; f = f or me.f; x0 = me.x + 14 * f; far = 44 + 30 * stages; n = 24; met = set()
    def d(sc, t):
        a = t - t0; k = min(1, a / n); head = far * (1 - (1 - k) ** 1.7)
        if a > n + 12: return
        for i, (dy, h, back) in enumerate(((-7, 13, 30), (0, 19, 42), (7, 12, 24))):
            lo, hi = x0 + f * max(0, head - back - 8 * i), x0 + f * (head - 5 * abs(dy) / 7); lo, hi = min(lo, hi), max(lo, hi); g = surf(lo, hi, me.y + dy + 1, h * (1 - .8 * max(0, k - .55) / .45) * min(1, .4 + a / 6), t * 2, i + 2, f, 0, (14, 4) if f > 0 else (4, 14)); px = {}
            for (x, y), v in g.items():
                q = (head - (x - x0) * f) / back + .5 * float(vn(x / 4, y / 3 + t * .3, 2)) - .25 + .5 * max(0, k - .6)
                if a > n and noise2(x // 2, y // 2, a) < (a - n) / 12: continue
                px[x, y] = 'W' if q < .12 else 's' if q < .42 else 'o' if q < .75 else 'r' if q < 1 else 'w'
            sc.flat(Cell(streaks(g, i)), 0, 0); view(sc, px, me.y + dy + 1)
        if a % 4 == 0 and a < n: burnt(c, x0 + f * head * .92, me.y + 1, 9, 5, 34); c.lit(x0 + f * head, me.y + 2, 16)
        for z in c.foes:
            if not z.hidden and id(z) not in met and 0 < (z.x - x0) * f < head + 4 and abs(z.y - me.y) < 14: met.add(id(z)); D.n[id(z)] = min(3, 1 + stages); c.go(D.up(z, 0))
    c.each.append(d)
def fire_falls(me, D, r=78, n=46, slabs=0):                  # c: what hung comes down burning, not on him
    c = me.c; t0 = c.t; P = []
    for i in range(n):
        x = me.x + (1 if i % 2 else -1) * lerp(19, r, noise2(i, 1, 3)); P.append((x, me.y + lerp(-13, 14, noise2(i, 2, 3)), i * .42, 7 + i % 5, lerp(62, 96, noise2(i, 3, 3))))
    def d(sc, t):
        for i, (x, y, w, l, h) in enumerate(P):
            a = t - t0 - w; u = h - 4 * a - .35 * a * a
            if a < 0: continue
            if u > 0:                               # a torn streak aslant, its head white
                px = {}
                for j in range(l * 2):
                    if j > l and noise2(j // 3, int(a) // 2 + i, 4) < (j - l) / l: continue
                    for X in range(1 + (j < l) + (j < 3)): px[fl(X - j * .3), -j] = 'W' if j < 3 else 's' if j < l * .8 else 'o' if j < l * 1.5 else 'r'
                sc.put(Cell(px, True), x, y, lift=u, shadow=False)
            else:
                b = a - (-4 + math.sqrt(16 + 1.4 * h)) / .7
                if b < 11: g = {(X, Y + abs(X) // 3): v for (X, Y), v in tongues(-4, 5, 11 - b, t, i, hot='sorr', gap=4).items()}; sc.put(Cell(bare(g), True), x, y, shadow=False)
                if b < 1: burnt(c, x, y, 4.5, 2.4, 32)
    c.each.append(d)
    for i in range(slabs): c.go(after(4 + 6 * i, slab(me, D, me.x + (-1) ** i * (28 + 13 * i), me.y + (6, -5, 2, 8, -8, 4)[i], i)))
    yield from wait(12)
    for i, f in enumerate(sorted(round_(me, r + 6), key=lambda f: abs(f.x - me.x))): c.go(D.up(f, 0, 7 * i))
def slab(me, D, x, y, i):                           # 3: the turf itself comes down, burning under its grass
    c = me.c; t0 = c.t; n = 11
    def d(sc, t):
        a = t - t0
        if a < n: u = 92 * (1 - (a / n) ** 1.5); sod(sc, x, y, 8 - i % 3, u, (-.3, .3)[i % 2], i); sc.put(Cell(bare(tongues(-6, 7, 15, t, i, hot='sorr', gap=4)), True), x, y, lift=u + 3, shadow=False)
    c.each.append(d); yield from wait(n); D.air.bang(x, y + 1, 9, .8, n=6, dur=12); c.jolt = 4; c.burst('turf', x, y, 2, 7, 2.6, lift=2.4, life=18)
