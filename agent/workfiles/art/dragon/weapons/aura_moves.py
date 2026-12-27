"""aura_moves: chapter 1 at play: who is dusted and by what (Dusted), the third light of the three auras, and what fire does to each aura; the clips: aura_play.py. the clouds, the bite, the draw and the blast are dust.py's, as drawn"""
from aura_coat import *
from tall import *
from dust import film
import arena, firedust
FIRE = dict(s='W', u='y', w='b', o='W')
def tongue(c, a, b, high=11, n=6, tones='Wybn'):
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
            S = {getattr(b, 'spit', 0) for b in s.air.B if b.T is None and b.kind in ('air', 'hang') and b.age > 5 and abs(f.x - b.x) < b.rx * .8 and abs(f.y - b.y) < 9}
            q = s.me.L > 1 and s.me.aura.touch(f)
            if q: S.add(('aura', q))
            for q in S:
                if t - s.seen.get((id(f), q), -99) > 9 and t - s.seen.get((id(f), 'coat'), -99) > 11: s.give(f); s.seen[id(f), 'coat'] = t
                s.seen[id(f), q] = t
    def struck(s, f, b):
        if b.thick or s.c.t - s.seen.get((id(f), 'fire'), -99) < 14: return
        s.seen[id(f), 'fire'] = s.c.t
        if s.of(f): s.c.go(s.up(f, 0))
        else: f.hit(4 * (1 if f.x >= s.me.x else -1), stun=20, scrap=False); f.singed = s.c.t
    def up(s, f, jumps=9, wait_=0):
        yield from wait(wait_); n = s.of(f); c = s.c
        if not n or f.hidden: return
        s.n[id(f)] = 0; f.wore = 0.; s.seen[id(f), 'fire'] = c.t + 6 * n * f.big; w = 1 if f.x >= s.me.x else -1; x, y = f.x, f.y
        near_ = sorted([o for o in c.foes if o is not f and not o.hidden and s.of(o) and math.hypot(o.x - x, (o.y - y) * 1.5) < 44], key=lambda o: abs(o.x - x))[:1 if s.me.L == 1 else 3] if jumps else []
        for i in range(n if f.big else 1):
            s.air.bang(x, y + 1, 7 + 9 * i * f.big, (.42 + .15 * n) if not f.big else .62, n=5, dur=11); f.singed = c.t; f.hit(((4.4, 3., 3)[n - 1] if not f.big else 3) * w, up=(0, 3., 2.)[n - 1], stun=(26, 44, 26)[n - 1], scrap=False); c.jolt = 2 + n; n == 2 and not f.big and c.go(lies(f, w))
            if f.big: f.hp -= 3; yield from wait(6)
        if n == 3 and not f.big or f.hp <= 0: broken(f, w, 3 if not f.big else 11)
        if n == 3 and s.me.L == 3:                  # 3: who goes up with three coats throws his dust on the clean ones
            for o in [o for o in c.foes if o is not f and not o.hidden and not s.of(o) and 0 < o.x < 200 and math.hypot(o.x - x, (o.y - y) * 1.5) < 86][:3]: cast(c, (x, y, 12), (o.x, o.y, 5)); c.go(after(11, once(lambda o=o: (s.give(o, 2), setattr(o, 'stunned', 8)))))
        yield from wait(3)
        for o in near_: s.of(o) and (tongue(c, (x, y, 9), (o.x, o.y, 6), 14, 9), c.go(s.up(o, jumps - 1, 9)))
def lies(f, w, n=16):                              # two coats: thrown over, on his back for a while, then up again and off, smoking
    a = 0
    while f.lift > 0 and a < 30: a += 1; f.turn = min(180, 20 * a) * w; yield
    for i in range(n): f.turn = 180 + 9 * math.sin(i * 1.1) * (i > 5); yield
    f.turn = 0; f.lift = max(f.lift, .1); f.vu = 1.2
def later(c, n, *F, run=28):                        # they come when his first cloud has hung in the open for a while
    c0 = c.t
    for f in F: f.hidden = True
    c.each.append(lambda sc, t: t == c0 + n and ([setattr(f, 'hidden', False) for f in F], come(c, *F, n=run)))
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
        P = [(vx, vy, vu, i) for i, (vx, vy, vu) in enumerate(((3.1, .3, 1.7), (2.4, -.7, 2.6), (3.6, .8, 1.), (1.2, 1.1, 2.9), (-1.6, 1., 2.7), (-3., .1, 2.1), (-3.9, .5, 1.1), (-2.3, -.8, 2.8), (3.4, .2, 3.1), (-3.2, -.2, 3.)))][:(5, 6, 7)[me.L - 1]]; laid = set()
        def d(sc, t):
            a = t - t0 + 1
            for vx, vy, vu, i in P:
                u = vu * a - .17 * a * a; land = vu / .17; b = min(a, land); x, y = x0 + vx * b, y0 + 2 + vy * b
                if a >= land and i not in laid: laid.add(i); A.leaves(x, y); c.jolt = max(c.jolt, 1)
                if a < land:
                    g = flung(i, a * .55 + i * 1.3, 1 if vx > 0 else -1, (3, 1, 2, 0)[i % 4]); sc.flat(Cell({(p, 1): 'g' for p in range(-3, 4)}), x, y); sc.put(Cell(g, True), x, y, lift=max(0, u) + 1, shadow=False)
            if a < 20:
                for w in (-1, 1): r = 8 + 54 * EASE['out'](a / 20); view(sc, surf(x0 + w * r - 16, x0 + w * r + 16, y0 + 2 + w, 9 * (1 - a / 23), t * 2, 4 + w, w, ends=(5, 5)), y0 + 3)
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
def geyser(me, x, y, high, seed=0, n=22, stand=0):
    """the ground there lets go: thin torn sheets of grit shoot up, behind all that stands on the field. stand: it stays so many frames, a coat for who steps in, and can be lit"""
    c = me.c; t0 = c.t; w = 5 + high // 9; S = dict(x=x, y=y, high=high, t=t0, gone=None); n = stand or n; out_ = 14 if stand else n * .45; stand and me.aura.stands.append(S)
    def d(sc, t):
        a = t - t0 + 1
        if S['gone'] is None and (a > n or stand and me.aura.up < .3 and a < n - out_): S['gone'] = t if a > n else None; a = n if a > n else a; S['cut'] = S.get('cut', 0) + 1
        if S['gone'] is not None: S in me.aura.stands and me.aura.stands.remove(S); return
        fall = min(1, max(0, (a - n + out_) / out_, S.get('cut', 0) / 12)); k = EASE['out'](min(1, a / 6)) * (1 + .05 * math.sin(a * .2 + seed))
        if fall >= 1: S['gone'] = t
        y > me.y + 8 or view(sc, pillar(x, y, w * .8, high * k * (1 - .3 * fall), 2.6 * min(a, 8) + .8 * max(0, a - 8), seed, thin=.55 * fall), 0, z=-2)     # before him only the crack: a sheet would stand on his paws
        cracked(sc, x, y + 1, w + 4, seed, min(1, a / 4) * (1 - .6 * fall))
    c.each.append(d); c.jolt = max(c.jolt, 2); c.burst('turf', x, y, 2, 7, 2.4, lift=2.8, life=18)
    yield
def stands_burn(me, D, first=1, gap=5):             # the pillars take the fire one by one, from him outward: each goes up as tall as it stood
    A = me.aura
    for i, S in enumerate(sorted(getattr(A, 'stands', ()), key=lambda q: abs(q['x'] - me.x))): me.c.go(after(first + gap * i, tall_fire(me, D, S)))
def tall_fire(me, D, S):
    if S['gone'] is not None: return
    S['gone'] = me.c.t; c = me.c; c.jolt = 5
    for f in c.foes: not f.hidden and D.of(f) and abs(f.x - S['x']) < 15 and abs(f.y - S['y']) < 18 and c.go(D.up(f, 9, 2))
    for j in range(max(3, round(S['high'] / 11))): D.air.bang(S['x'], S['y'] + 1, 6 + 10 * j, 1.05 - .13 * j, n=3, dur=12); yield
def coats(me, D, r, speed):
    for f in sorted(round_(me, r), key=lambda f: abs(f.x - me.x)): me.c.go(after(max(1, round((abs(f.x - me.x) - 14) / speed)), iter((D.give(f),)) if False else once(lambda f=f: (D.give(f), setattr(f, 'stunned', 8)))))
    yield
def once(fn): fn(); yield
def lets_go(c, f, D, n=26):
    t0 = c.t; x, y = f.x, f.y; f.held_ = True
    def d(sc, t):
        a = t - t0
        if a < n: k = EASE['out'](min(1, a / 7)); view(sc, rain(x, y + 4, 12, 34 * k + 4, t * 1.6, 3, 0, max(0, (a - 16) / 10)), y + 4); cracked(sc, x, y + 2, 13, 5, min(1, (a + 1) / 4) * (1 - max(0, a - 18) / 12))
    c.each.append(d); c.burst('turf', x, y, 2, 6, 2, lift=2.4, life=18); yield from wait(4); D.give(f)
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
def cakes_burn(me, D, A, B=()):                     # a: from cake to cake, back along his way; where the cloud B has gone up they are gone with it
    c = me.c; Q = sorted(A.lie, key=lambda q: abs(q[0] - me.x)); done = set(); A.lie[:] = [q for q in A.lie if not any(abs(q[0] - b.x) < b.rx * .8 for b in B)]; Q = [q for q in Q if q in A.lie]
    for x, y, t0, seed, hit in Q:
        if done and min(abs(x - o) for o in done) < 6: continue
        if abs(x - me.x) < 15: continue
        done.add(x); D.air.bang(x, y + 1, 6, .62, n=5, dur=9); A.lie[:] = [q for q in A.lie if abs(q[0] - x) > 6]
        for f in c.foes: not f.hidden and D.of(f) and abs(f.x - x) < 10 and c.go(D.up(f, 9, 2))
        yield from wait(3)
def surf_burns(me, D, stages, f=None):
    """b: the tide let go: one closed front of fire, a hand high as it leaves his feet, 30 px where it breaks. it runs under who stands there and past him: one sheet behind him, a lower one before him; the bangs are in its wake"""
    c = me.c; t0 = c.t; f = f or me.f; x0 = me.x + 4 * f; far = (70, 108, 134)[stages - 1]; n = (22, 26, 28)[stages - 1]; H = (23, 31, 36)[stages - 1]; met = set(); seed = 3 + (f > 0)
    def d(sc, t):
        a = t - t0 + 1; k = min(1, a / n); head = far * (1 - (1 - k) ** 1.45)
        if a > n + 12: return
        rise = min(1, .3 + .8 * k / .5) * (1 - .55 * max(0, a - n) / 12); cut = 1.25 * max(0, (a - n * .7) / (n * .3 + 12))
        for dy, high, late, back in ((-3, H, 0, 46), (5, H * .62, 3, 52)):
            def tall(x, high=high, late=late, back=back):
                p = head - late - (x - x0) * f
                return 0 if p < 0 or (x - x0) * f < -2 else high * rise * min(1, .2 + p / 8) * max(0, 1 - max(0, p - 7) / back) ** .8 * (.72 + .5 * float(vn((x * f - head * .6) / 7, seed + dy, 2)))
            lo, hi = sorted((x0 - 3 * f, x0 + f * head)); px = {}
            for (x, y), v in firedust.tongues(fl(lo), fl(hi), tall, t, seed + dy, hot=.34, cut=cut).items():
                h = -y / (high * rise); px[x + fl(f * (7 * h * h + 5 * float(vn(y / 3.2, t * .35 + dy, 6)) - 2) * max(0, 1 - (head - (x - x0) * f) / 26)), fl(me.y + dy) + y + fl(4.6 * float(vn(x / 5.5, dy + t * .05, 3)) - 1)] = arena.BLUE.get(v, v)       # it leans over the way it runs
            sc.flat(Cell({(x, y + 1): 'g' for x, y in px if (x, y + 1) not in px and y > me.y + dy - 3 and noise2(x // 3, y, seed) > .3}), 0, 0); view(sc, px, me.y + dy)
        if a < n: c.lit(x0 + f * (head + 8), me.y + 5, 13)
        if a in (7, 14, 22): burnt(c, x0 + f * head * .8, me.y + 1, 9, 5, 34)
        for z in c.foes:
            if not z.hidden and id(z) not in met and 0 < (z.x - x0) * f < head and abs(z.y - me.y) < 14: met.add(id(z)); D.n[id(z)] = min(3, 1 + stages); z.stunned = max(z.stunned, 9); c.go(D.up(z, 0, 6))
    c.each.append(d)
def clod(sc, x, y, u, size, t, i=0):
    """a lump of the field that falls burning, straight down: dark below, its fire torn off upward"""
    r = (1.3, 2.3, 4.)[size]; long_ = (6, 12, 22)[size]; px = {}; R = math.ceil(r)
    for j in range(long_):
        k = j / long_; w = (r + .6) * (1 - k) ** .8; sway = fl(1.3 * k * math.sin(j * .5 - t * .9 + i))
        for X in range(-R - 1, R + 2):
            if abs(X) <= w and noise2(X, (j + t * 2) // 3, i) > .15 + .5 * k: px[X + sway, -j - R // 2] = 's' if k < .3 and abs(X) < w * .7 else 'o' if k < .8 else 'r'
    for X in range(-R, R + 1):
        for Y in range(-R, R + 1):
            if math.hypot(X, Y * 1.2) <= r + .8 * (noise2(X, Y, i) - .5): px[X, Y] = 'W' if Y >= r - 1.2 and size and X % 2 else 'o' if noise2(X, Y + t // 2, i + 3) > .74 else 'w' if X > 0 or Y > 0 else 'u'
    sc.flat(Cell({(X, 0): 'g' for X in range(-R - 1, R + 2)}), x, y); sc.put(Cell(px, True), x, y, lift=u, shadow=False)
def fire_falls(me, D, r=78, n=16, H=None):                   # c: what hung comes down burning: small ones all over, not on him, and a great one on each who is there; with H: the sods come down after them
    c = me.c; t0 = c.t; P = []; T = [] if H else sorted(round_(me, r + 6), key=lambda f: abs(f.x - me.x))
    for i in range(n): P.append([me.x + (1 if i % 2 else -1) * lerp(20, r, noise2(i, 1, 3)), me.y + lerp(-13, 14, noise2(i, 2, 3)), i * 15 / n, i % 3 == 0, None])
    for i, f in enumerate(T): P.append([f.x, f.y + 1, 3 + 6 * i, 2, f])
    def d(sc, t):
        for i, q in enumerate(P):
            x, y, w, size, f = q; a = t - t0 - fl(w)
            if a < 0: continue
            if f and a < 9 and not f.hidden: q[0] = x = f.x
            if a < 12: clod(sc, x, y, 104 * (1 - (a / 12) ** 1.35), int(size), t, i)
            elif a == 12:
                if f: c.go(D.up(f, 0)); D.air.bang(x, y, 7, .8, n=5, dur=12); c.jolt = 5; c.burst('turf', x, y, 2, 6, 2.4, lift=2.4, life=16)
                else: i % 2 and burnt(c, x, y, 5, 2.4, 32)
            elif a < 20 and not f: sc.put(Cell(bare({(X, Y + abs(X) // 3): v for (X, Y), v in tongues(-3 - size, 4 + size, 21 - a - 3 * (not size), t, i, hot='yybb', gap=4).items()}), True), x, y, shadow=False)
    c.each.append(d)
    if H: H['t'] = c.t + (10 if n else 0)
    yield from wait(1)
def heave(me, D, S, n=20, first=8, gap=6):
    """held: the turf itself is torn out and hangs over who stands there: S = [x, y, w, foe]. let go (H['t'] is set) it comes down on him burning, lies a moment, and goes up, from the dragon outward"""
    c = me.c; H = dict(t=None); t0 = c.t + first; S = sorted(([*q, 0., None] for q in S), key=lambda q: abs(q[0] - me.x))
    def d(sc, t):
        for i, q in enumerate(S):
            x, y, w, f, u, land = q; a = t - t0 - 4 * i
            if a < 0 or land and t - land > 7: continue
            if a == 0: c.jolt = 3; c.burst('turf', x, y, 2, 9, 2.6, lift=3, life=20)
            if f and not f.hidden and H['t'] is None: q[0] += (f.x - q[0]) * .3; q[1] = f.y + 2
            if H['t'] is None or t <= H['t'] + gap * i: u = (46 + 6 * (i % 2)) * EASE['out'](min(1, a / n)) + 1.3 * math.sin(t * .13 + i * 2)
            elif not land: b = t - H['t'] - gap * i; u = max(0, u - 2.5 - 1.3 * b)
            q[4] = u; fire = 0 if H['t'] is None else min(1, .4 + max(0, t - H['t'] - gap * i + 5) / 8) * (t > H['t'] + gap * i - 6)
            if not land and H['t'] is not None and u <= 0:
                q[5] = t; c.jolt = 6; c.thud(x, y, 1.2); c.burst('turf', x, y, 2, 12, 3, lift=2.8, life=20); f and not f.hidden and setattr(f, 'stunned', 12); c.go(after(6, goes_off(me, D, q[0], q[1], w, f)))
            sod(sc, q[0], q[1], w, max(.9, u) if not land else 2, (-.12, .1, -.08, .14)[i % 4], i + 1, t, fire)
    c.each.append(d); return H
def goes_off(me, D, x, y, w, f):
    c = me.c; c.jolt = 6; D.air.bang(x, y + 1, 9, .7 + w / 26, n=6, dur=13); burnt(c, x, y, w, w * .4, 34)
    if f and not f.hidden: D.n[id(f)] = max(2, D.of(f)); c.go(D.up(f, 0))
    yield
