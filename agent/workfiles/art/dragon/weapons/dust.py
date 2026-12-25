# dust.py: chapter 1, the mane and the throat: three places for red dust: air (a the mill), foe (b only one of them), ground (c the way i walked). engine: dust_air.py
from dust_air import *
from dust_mane import *
def rope(n, ax): return [list(ax) for _ in range(n)]
class Him(Dragon):                                  # the kit's turn asks for a part of the new side before that side is built: built at once here
    def spot(s, name): hasattr(s.p, 'trunk') == (s.dir in ('left', 'right')) or s.cell(); return super().spot(name)
    def turn(s, dir, n=2):
        def to(d): s.dir = d; s.was = dict(s.m); s.cell()
        if {s.dir, dir} == {'left', 'right'}: to('down'); yield from s.play(Key({'chest': (0, 2), 'hip': (0, 1)}, n))
        to(dir); yield from s.play(Key(s.rest, n + 1))
    def home(s, x, y, dir='right'):                 # back to where the clip began, so it loops
        if math.hypot(x - s.x, y - s.y) > 6: strip.stick(1 if x > s.x + 3 else -1 if x < s.x - 3 else 0, 1 if y > s.y + 3 else -1 if y < s.y - 3 else 0); yield from s.turn('right' if x > s.x else 'left', 1); yield from s.go(x - s.x, y - s.y, run=True); strip.stick()
        if s.dir != dir: yield from s.turn(dir)
        if (s.x, s.y) != (x, y): yield from s.play(Key(s.rest, 4, (x - s.x) * WAYS[dir][0], 'both')); s.x, s.y = x, y
def glint(c, x, y, r, n=3, tone='s'):               # the grass answers: tufts of light on the side of the fire, broken, never an even ellipse
    t0 = c.t; seed = random.randrange(99)
    def d(sc, t):
        k = t - t0
        if k < n: q = r * .55 * (1 - .25 * k); sc.flat(Cell({(a, b): tone for a in range(-round(q * 1.5), round(q * 1.5) + 1) for b in range(-2, 6) if math.hypot(a / 1.3, (b - 1) * 2.6) < q * (.5 + .8 * noise2(a // 3, 1, seed)) and noise2(a // 2, b, seed) > .45 + .4 * abs(a) / q}, True), x, y)
    c.each.append(d)
def scene(L, x=60, y=80, dir='right', on=None, foes=()):
    c = Stage(); c.lit = lambda *a, **k: glint(c, *a, **k); me = Him(c, x, y, L, dir); F = [Foe(c, *f[:2], big=len(f) > 2) for f in foes]; me.mane = Mane(c, me, L); air = Air(c, L, on); return c, me, air, F
def arms(L):
    c, me, air, _ = scene(L, 66)
    def g():
        strip.say(('dust hangs in his mane and trickles', 'it smoulders at his jaws and creeps over the grass', 'a mane of dust and embers, a lit throat')[L - 1]); yield from me.stand(40); strip.stick(1); strip.say('he walks'); yield from me.go(44); strip.stick(); yield from me.turn('down'); yield from me.stand(22); strip.say('he runs'); strip.stick(-1); yield from me.turn('left', 1); yield from me.go(-44, run=True); strip.stick(); yield from me.turn('right')
        me.x = 66
        yield from me.stand(12)
    c.run(g(), n=128); c.sc._close(); return c.sc.frames

def film(c, g, n=330):                              # the kit's, with a shorter way out
    end = []
    def whole(): yield from c.me.stand(2); yield from g; [setattr(p, 'rest', 0) for p in c.pieces]; leave(c, 5.); yield from emptied(c, 22); yield from (None for _ in range(max(0, min(12, getattr(c, 'until', 0) - c.t)))); yield from c.me.stand(3); end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
def come(c, *F, n=34, edge=None):                   # each past the edge now, then to where it stood in n frames
    for i, f in enumerate(F):
        x, y = f.x, f.y; far = f.w + 8; e = edge if edge is not None else -1 if x < c.me.x else 1; f.x = (-far if e < 0 else W + far) + e * 17 * sum(1 for q in F[:i] if (q.goes[0] < c.me.x) == (x < c.me.x)); f.goes = (x, y); f.speed = abs(f.x - x) / n; f.way = lambda f=f: f.goes; f.dir = 'right' if e < 0 else 'left'
def bring(c, f, x, y, n=30, edge=1): f.hidden = False; f.x, f.y = x, y; come(c, f, n=n, edge=edge)
def claws(c, x, y, f=1, l=11):                      # three torn cuts aslant, the grass takes them back
    t0 = c.t; px = {}
    for j in range(3):
        for i in range(l - 2 * (j == 1)):
            if noise2(i, j, 4) > .12: a, b = (i - l // 2) * f + j * 2, math.floor(j * 3 - 3 + i * .3); px[a, b] = 'w' if 1 < i < l - 3 else 'u'; 2 < i < l - 4 and px.__setitem__((a, b + 1), 'g')
    c.each.append(lambda sc, t: t - t0 < 44 and sc.flat(Cell({q: v for q, v in px.items() if noise2(*q, 9) > (t - t0 - 20) / 24}), x, y))
def broken(f, way=1., n=3):                         # a foe goes: thrown far off the fire, not into it
    if f.hidden: return
    c = f.c; f.stunned = 0; shatter(c, f, n if f.big else 3, 2.2 if not f.big else 2.4, None, 3.1, 4 if not f.big else 5, 3, way * (3.4 if not f.big else 2.2)); c.burst('ember', f.x, f.y, f.high, 8, 2.4, lift=1.5, life=18)
BLACK = dict(r='w', w='k', u='w', s='o', o='r')     # he stands black before his own fire: his eyes and teeth stay
def spark(c, x, y, up, size=1.):                    # struck: a forked star of three frames
    t0 = c.t; r = random.Random(t0); rays = [(a + r.uniform(-14, 14), r.uniform(6, 11) * size) for a in range(0, 360, 60)]
    def d(sc, t):
        k = t - t0
        if k > 3: return
        px = {}
        for a, n in rays:
            q = math.radians(a); X = Y = 0.; m = n * (.7, 1, .9, .6)[k]
            for i in range(round(m)):
                if i == round(m * .5): q += .7 * (1 if a % 120 else -1)
                X += math.cos(q); Y += math.sin(q)
                if i >= (0, 0, 2, 5)[k]: p = math.floor(X + .5), math.floor(Y + .5); px[p] = 'W' if i < m * .55 else 's'; i < m * .4 and px.setdefault((p[0], p[1] + 1), 's')
        sc.put(Cell(ink(px), True), x, y + 14, lift=up + 14, shadow=False, z=6)
    c.each.append(d); c.burst('ember', x, y, up, round(6 * size), 2.2, lift=1, life=14); c.lit(x, y, 16 * size)
UPS = dict(hip=(-2, 2.5), chest=(-3.5, -.5), head=(-5, -4), wing=.45, tail=.35, mane=.35, hot=1); OUT = dict(hip=(1, 0), chest=(4, 3.5), head=(8, 7), wing=-.35, tail=-.1, mane=-.15, grin=1, hot=1.6)
def spit(me, air, reach=20, r=13, low=False, tap=True, coat=None, back=7):
    c = me.c; tap and strip.tap('light'); yield from me.play(Key({**UPS, **(dict(chest=(-4, 2), head=(-4, 0)) if low else {})}, 7, how='both'), Key({**OUT, 'head': (8, 9) if low else (8, 5)}, 2, 3, 'line')); x, y, u = me.at('jaws'); dx, dy = WAYS[me.dir]; me.mane.full *= .55
    B = air.puff(x + dx * reach * .55, me.y + dy * (reach * .6 + 12), 5 if low else 9, r, (0 if dx > 0 else 180) if dx else 90 * dy, reach * .075, life=112, h=r * .42 if low else None); c.burst('dirt', x, me.y + 1, u, 7, 2.6, (0 if dx > 0 else 180) if dx else 90 * dy, 46, lift=.5, life=16, shape='flake', glow=True)
    yield; coat and coat(); yield from me.play(Key({**OUT, 'head': (7, 7), 'chest': (3.5, 4)}, 3), Key({}, back, -3, 'both')); me.spits = getattr(me, 'spits', 0) + 1; [setattr(b, 'spit', me.spits) for b in B]; return B
def teeth(me, air, tap=True, speed=5.5, back=7):
    """he snaps: one spark; the dust before him takes it or it dies"""
    c = me.c; tap and strip.tap('heavy'); yield from me.play(Key(dict(UPS, grin=1, head=(-4, -2)), 6, how='both'), Key(dict(OUT, head=(7, 3)), 2, 3, 'line'), Key(dict(OUT, grin=0, head=(8, 4), hot=2), 1)); x, y, u = me.at('jaws'); dx, dy = WAYS[me.dir]; spark(c, x + 3 * dx, y, u + 1, .9); got = air.light(x, me.y + dy * 12, speed, near_=22); air.last = got; me.L > 1 and got and joints(me, air, got); yield from me.play(Key(dict(OUT, grin=0, head=(8, 5), hot=2), 3), Key(dict(chest=(-2, 1), head=(-3, -1), wing=.5 * bool(got), hot=2), min(5, back), -2), Key({}, back, -1, 'both'))
def blown(me, up=2.5, kill=True):                   # what a fire does to a foe; thick dust only smoulders round it
    def on(f, b):
        if b.thick: return
        w = 1 if f.x >= me.x else -1; f.hit(2.4 * w if not f.big else 15 * w, up=up, stun=26 if not f.big else 34, scrap=False)
        if f.big: f.hp -= 3; f.hp > 0 and me.c.go(skid(me.c, f))
        if (kill and not f.big) or f.hp <= 0: broken(f, w, 3 if not f.big else 11)
    return on
def skid(c, f):                                     # it is shoved: its feet tear the turf
    t0 = c.t; P = {}
    def d(sc, t):
        if t - t0 < 40: sc.flat(Cell({q: v for q, v in P.items() if noise2(q[0] // 2, q[1], 9) > (t - t0 - 16) / 24}, True), 0, 0)
    c.each.append(d)
    for i in range(9):
        for a, b in ((-6, 1), (4, -1)):
            for j in range(-3, 3):
                x, y = math.floor(f.x + a + j), math.floor(f.y + b + noise2((int(f.x) + j) // 3, a, 5) * 2.4 - .7)
                if noise2(x // 2, y, a & 7) > .34: P[x, y] = 'w' if noise2(x // 2, y, 3) > .4 else 'n'; P.setdefault((x, y + 1), 'g')
        i % 2 or c.burst('turf', f.x, f.y, 1, 3, 1.4, lift=1.4, life=14); yield
def joints(me, air, got):                           # 2: where one cloud hangs on the next it bangs of its own
    S = sorted({b.spit for b in got if hasattr(b, 'spit')}); P = [[b for b in got if getattr(b, 'spit', None) == q] for q in S]
    for A, B in zip(P, P[1:]):
        x = (max(b.x for b in A) + min(b.x for b in B)) / 2 if me.f > 0 else (min(b.x for b in A) + max(b.x for b in B)) / 2; T = max(me.c.t, min(b.T for b in B)); me.c.go(after(max(0, round(T - me.c.t)), column(me, air, x, me.y)))
def column(me, air, x, y, k=1.):
    for i in range(4): air.bang(x, y, 6 + 9 * i, k * (1.05 - .16 * i), n=3, dur=15); me.c.jolt = 4; yield
def second(me, air, B, n=2, late=20):
    """3: the first bang throws up what had settled: it hangs a moment and goes off, bigger, back over the whole ground and over him"""
    c = me.c; yield from wait(late - 2); x0, x1 = min(min(b.x for b in B), me.x - 38 if me.f > 0 else 999), max(max(b.x for b in B), me.x + 38 if me.f < 0 else 0); y = me.y; N = [air.add(lerp(x0, x1, i / 7), y + random.uniform(-3, 4), 3, 15, 12, vup=random.uniform(1.4, 2.6), life=70) for i in range(8)]; [setattr(b, 'age', 12) for b in N]; c.jolt = 3
    for i in range(12): c.burst('dirt', lerp(x0, x1, random.random()), y, 1, 1, .5, lift=2.4, life=20, shape='flake')
    yield from wait(18); me.tint = BLACK; got = air.light(max(b.x for b in N) if me.f > 0 else min(b.x for b in N), y, 9, only=N, ex=1.95, dur=17); c.flash = 1; c.jolt = 6; yield from wait(18); me.tint = None
def draw_in(me, air, stages, each=17):
    """held: he draws breath, the bank and the small ones in it slide to his jaws, packed; -> how much he has"""
    c = me.c; strip.press('heavy', stages); yield from me.play(Key(dict(hip=(-1, 1.5), chest=(-1, 3), head=(4, 7), grin=1, wing=.25, mane=.2, hot=1), 7, how='both')); L_ = [b for b in air.B if b.T is None and b.kind == 'air']; me.mane.hot = 1
    for i in range(stages * each):
        x, y, u = me.at('jaws'); k = i / (stages * each); q = i % each; i % each == each - 1 and strip.stage(i // each + 1); x += 13 * me.f
        for b in L_: b.age = min(b.age, 14); v = min(4., 1 + .09 * i); d = x - b.x; b.x += max(-v, min(v, d * .09)); b.y += (me.y - b.y) * .05; b.up += (u - 1 - b.up) * .07; near_ = abs(d) < 26; b.r += ((12 if near_ else 14) - b.r) * .05; b.h0 += (9.5 - b.h0) * .04
        for f in c.foes:
            if not f.hidden and not f.big and abs(f.x - x) < 90 and abs(f.y - me.y) < 14 and (f.x - me.x) * me.f > 0 and i > 6: f.stunned = 3; d = x + me.f * (8 + 13 * (c.foes.index(f) % 4)) - f.x; f.x += max(-2.4, min(2.4, d * .07)); f.y += (me.y - f.y) * .02; c.t % 6 == 0 and c.dust(f.x, f.y, 4, -me.f)
        if i % 2: a = random.uniform(24, 74); c.bit(x + me.f * a, me.y + random.uniform(-5, 5), random.uniform(2, 20), -me.f * a * .055, 0, 0, 0, 15, 'uwr', streak=4, at=None)
        me.tremble = int(k > .4); me.m = {**me.m, 'chest': (-1 - 3 * k, 3 - 2.5 * k), 'mane': .2 + .9 * k, 'wing': .25 + .5 * k, 'hot': 1 + k, 'hip': (-1 - k, 1.5 + k)}; me.calm = False; yield
    me.tremble = 0; return L_
def blow_out(me, air, L_, stages):
    c = me.c; strip.let('heavy'); yield from me.play(Key(dict(chest=(-5, -1), head=(-3, -1), grin=1, wing=.9, mane=1.2, hot=2, hip=(-3, 2)), 4, how='out')); [air.B.remove(b) for b in L_ if b in air.B]; x, y, u = me.at('jaws'); far = 34 + 26 * stages; me.tint = BLACK if me.L == 3 else None
    for i in range(7 + 4 * stages): k = (i + .5) / (7 + 4 * stages); b = air.add(x + me.f * (4 + far * k * .72), me.y + random.uniform(-6, 7) * k, lerp(u, 11, k), 9 + 8 * k, 7 + 7 * k, vx=me.f * 5 * k, life=60); b.age = 20; b.step(c); b.T = c.t + 1 + k * 9; b.ex, b.dur, b.fire = 1.5 + .12 * stages, 13 + stages, 900 + c.t
    me.L > 1 and [c.go(after(7 + 5 * i, column(me, air, x + me.f * (far * .72 + (i + 1 - me.L // 2) * 22 - 14), me.y, .9 + .22 * i))) for i in range(1 if me.L == 2 else 3)]; spark(c, x, y, u, 1.2); c.stop = 2; c.jolt = 4; me.L == 3 and setattr(c, 'flash', 1); yield from me.play(Key(dict(OUT, wing=1, chest=(5, 4), head=(9, 6), hot=2), 2, 4, 'line'), Key(dict(OUT, wing=.8, chest=(3, 4), hot=2), 9, -7), Key(dict(chest=(-1, 2), head=(0, 4), grin=1, wing=.3, hot=1), 8), Key({}, 8, 0, 'both')); me.tint = None; me.mane.hot = 0; me.calm = True
def pour(me, air, dx, dy=0, r=10):
    """light held: he walks and it runs off his mane, a wall behind him"""
    last = [me.x, me.y]
    for i, _ in enumerate(me.go(dx, dy, hold=lambda m, i: {**m, 'mane': .5 + .4 * math.sin(i * .9), 'head': (m['head'][0], m['head'][1] + 1.5 * math.sin(i * .9))})):
        if math.hypot(me.x - last[0], (me.y - last[1])) > 9: air.add(me.x - me.f * 14, me.y - 2 + random.uniform(-2, 2), 9, r, 8, life=130, vup=.4).age = 9; last = [me.x, me.y]
        me.mane.full = max(.4, me.mane.full - .03); yield
def aims(me, *F, gap=17, off=30, sp=.55):           # they walk at him and stop before him
    for i, f in enumerate(F): f.speed = sp; f.way = lambda f=f, i=i: (me.x + (1 if f.x > me.x else -1) * (off + gap * i), f.y)
def stay(*F):
    for f in F: f.way = lambda f=f: (f.x, f.y)
def smack(f, me, hard=1.):                          # a foe that is near strikes: its own wind up is its walk and one step in
    w = 1 if me.x > f.x else -1; f.held_ = True
    for i in range(5): f.x -= w * .6; yield
    for i in range(3): f.x += w * 4; yield
    me.struck(w * me.f if False else w, hard); f.x -= w * 3; yield from wait(8); f.held_ = False
def a_rule(L):
    c, me, air, F = scene(L, 46, 82, foes=((112, 84),)); air.on = blown(me); a, = F; come(c, a, n=40)
    def g():
        strip.say('teeth without dust: a spark, nothing'); yield from teeth(me, air, back=4); strip.say('dust, still thick on the ground'); yield from spit(me, air, 40, 14, back=4); strip.say('it only smoulders, no harm done'); yield from teeth(me, air, back=4); yield from me.stand(3)
        strip.say('once more. now he lets it rise'); yield from spit(me, air, 40, 14, back=5); yield from me.stand(11); strip.say('thin dust goes off'); yield from teeth(me, air); yield from me.stand(2)
    return film(c, g())
def a_light(L):
    c, me, air, F = scene(L, 40, 80, foes=((112, 80), (129, 85), (146, 78))[:min(3, 1 + L)]); air.on = blown(me); come(c, *F, n=46); z = Foe(c, 300, 81); z.hidden = True
    def g():
        strip.say('one cloud. the next hangs on to it'); yield from spit(me, air, 24); yield from spit(me, air, 52); L == 2 and (yield from spit(me, air, 80, 15)); strip.say('he waits till it hangs thin'); yield from me.stand(12); strip.say('one bite, the fire takes all of it'); yield from teeth(me, air); got = air.last
        if L == 3: bring(c, z, 122, 84, 26); strip.say('it throws up what had settled: again'); yield from second(me, air, got, late=14)
        yield from me.stand(6 if L < 3 else 0); z_(c, z); strip.press('light'); strip.say('held: it pours off him, a wall'); strip.stick(1, 0); bring(c, z, me.x - 9, 81, 38, -1); yield from pour(me, air, (56, 50, 42)[L - 1]); strip.stick(); strip.let('light'); yield from me.turn('left'); yield from me.stand((8, 5, 2)[L - 1]); strip.say('who follows him stands in it'); yield from teeth(me, air, back=5)
        yield from me.home(40, 80)
    return film(c, g())
def z_(c, z): z.hp = 9; z.vx = z.vy = z.vu = z.lift = 0; z.stunned = 0; return z
def a_heavy(L):
    c, me, air, F = scene(L, 38, 80, foes=((108, 80), (125, 86), (142, 77), (159, 83))[:1 + L]); air.on = blown(me, 3.2); come(c, *F, n=44)
    def g():
        strip.say('dust over the field'); yield from spit(me, air, 40, 13); yield from spit(me, air, 68, 14); yield from me.stand(6)
        strip.say('held: he draws it in, and them with it'); B = yield from draw_in(me, air, L); strip.say('all of it before his jaws'); yield from wait(6); strip.say(('let go: blown out thin, and lit', 'let go: and a bang at its far end', 'let go: the whole field goes up')[L - 1]); yield from blow_out(me, air, B, L); yield from me.stand(6)
        yield from me.home(38, 80)
    return film(c, g())
def a_big(L):
    c, me, air, F = scene(L, 40, 80, foes=((108, 82, 1),)); air.on = blown(me, 0); z = F[0]; z.hp = 99; come(c, z, n=44)
    def g():
        strip.say('a big one: dust round its legs'); yield from spit(me, air, 34, 14); yield from spit(me, air, 62, 15); stay(z); yield from me.stand(10); strip.say('it goes off and shoves it back'); yield from teeth(me, air); yield from me.stand(8)
        z.speed = 2; z.way = lambda: (76, 80); strip.say('it comes: he walks round it, pouring'); strip.press('light'); strip.stick(1, -1); yield from pour(me, air, 44, -10); strip.stick(1, 1); yield from pour(me, air, 40, 10); strip.stick(); strip.let('light'); yield from me.turn('left'); yield from me.stand(8); strip.say('now it stands in the wall: it breaks'); z.hp = 3; yield from teeth(me, air); yield from me.home(40, 80)
    return film(c, g())
def a_fight(L):
    c, me, air, F = scene(L, 138, 80, 'left', foes=((70, 78), (53, 85), (36, 80), (172, 83), (104, 82, 1))); air.on = blown(me, 3.); big, back = F[4], F[3]; back.hidden = big.hidden = True; big.hp = 3; come(c, *F[:3], n=44)
    def g():
        strip.say('he fills the field'); yield from spit(me, air, 26); bring(c, back, 168, 83, 22, 1); yield from spit(me, air, 54, 14); strip.say('struck from behind, he does not turn'); c.go(smack(back, me)); yield from me.stand(5)
        strip.say('one bite'); yield from teeth(me, air); strip.say('the second bang runs back over him'); yield from second(me, air, air.last, late=12); strip.stick(-1); strip.say('a low glide through his smoke'); yield from me.glide(); strip.stick(); bring(c, big, 92, 82, 34, 1); yield from me.turn('right')
        strip.say('a big one. dust in its way'); yield from spit(me, air, 34, 14); c.go(smack(big, me, 1.4)); strip.say('he draws it all in'); B = yield from draw_in(me, air, 2, 15); strip.say('and breathes out'); yield from blow_out(me, air, B, 2)
        yield from me.home(138, 80, 'left')
    return film(c, g())
class Coats:
    """b: dust on the foe: the more, the redder he is, and as many plumes blow off him"""
    def __init__(s, c, me, air): s.c, s.me, s.air = c, me, air; s.n = {}; s.at = {}; [dusted(f, s.of, me.L) for f in c.foes]
    def of(s, f): return s.n.get(id(f), 0)
    def give(s, f, n=1):
        if f.hidden: return
        s.n[id(f)] = min(3, s.of(f) + n); s.at[id(f)] = s.c.t; s.c.burst('dirt', f.x, f.y + 1, 7, 7, 1.5, lift=1, life=16, shape='flake', glow=True)
    def up(s, f, reach, jumps=99, hop=8, k=1.):           # his coats go off; the blast throws its fire at the nearest who is dusted
        c, L, me = s.c, s.me.L, s.me; n = s.of(f)
        if not n or f.hidden: return
        s.n[id(f)] = 0; f.was_ = 0.; x, y = f.x, f.y; w = 1 if x >= me.x else -1; near_ = sorted([o for o in c.foes if o is not f and not o.hidden and math.hypot(o.x - x, (o.y - y) * 1.5) < reach], key=lambda o: abs(o.x - x))
        for i in range(n if f.big else 1):
            s.air.bang(x + (i - (n - 1) / 2) * 9 * f.big, y + 1, 8 + 4 * f.big, ((.62 + .17 * n) if not f.big else .8 + .1 * i) * k); f.hit((1.8 if not f.big else 3) * w, up=2, stun=24, scrap=False); f.hp -= 3 if f.big else 9
            if f.big: c.jolt = 3; yield from wait(8)
        if f.hp <= 0: broken(f, w, 3 if not f.big else 11)
        go_ = [o for o in near_ if s.of(o)]
        for o in go_[:1 if L == 1 else 3]:
            if jumps: s.air.bang(x, y, 9, .5, n=4, way=math.degrees(math.atan2(o.y - y, o.x - x)))
        if L == 3: [(s.give(o, 2), o.hit(.8 * (1 if o.x > x else -1), up=1, stun=12, scrap=False)) for o in near_ if not s.of(o)]
        yield from wait(hop)
        if jumps: [c.go(s.up(o, reach, jumps - 1, hop)) for o in go_[:1 if L == 1 else 3]]
def set_b(L, *a, **k): c, me, air, F = scene(L, *a, **k); return c, me, air, F, Coats(c, me, air)
def dusts(me, air, K, reach=46, dy=13):                    # the light: low, all in it get a coat
    c = me.c; hit_ = lambda: [K.give(f) for f in ahead(c, reach, dy)]; B = yield from spit(me, air, reach * .62, 13, low=True, coat=hit_)
    for b in B: b.life = 26
def shakes(me, air, K, n=30, r=40):
    c = me.c; strip.press('light')
    for i in range(n):
        k = math.sin(math.pi * min(1, i / n * 1.05)) ** .6; w = math.sin(i * 1.45); me.calm = False; me.m = {**me.rest, 'chest': (1.6 * w * k, 2 * k), 'head': (3.4 * math.sin(i * 1.45 - .9) * k, 2 + 2.5 * math.cos(i * 1.45) * k), 'mane': .5 + .8 * math.sin(i * 1.45 - .5) * k, 'flap': 3.5 * math.sin(i * 1.45 - 1.2) * k, 'wing': .3 * k, 'swing': 4 * math.sin(i * 1.45 - 2) * k, 'tail': .3 * k, 'hip': (0, 1.5 * k)}
        if i % 3 == 0 and 4 < i < n - 6: a = i * 2.4; b = air.add(me.x + math.cos(a) * 12, me.y - 3 + math.sin(a) * 5, 14, 10, 7, vx=math.cos(a) * 3, vy=math.sin(a) * 1.2, life=26, vup=-.8)
        if i in (10, 20): [K.give(f) for f in near(c, me.x, me.y, r, 18)]
        yield
    strip.let('light'); me.mane.full *= .4; yield from me.settle(5)
def bites(me, air, K, reach=44, jumps=99, go=9):
    """the bite with a spark: the first before him goes up, the rest by itself"""
    c = me.c; strip.tap('heavy'); yield from me.play(Key(dict(UPS, grin=1, head=(-5, -3)), 7, how='both'), Key(dict(OUT, grin=1, head=(10, 9), chest=(5, 4)), 3, go, 'into')); T = sorted(ahead(c, 34, 13), key=lambda f: abs(f.x - me.x)); x, y, u = me.at('jaws'); spark(c, x + 2 * me.f, y, u, .9); c.stop = 2
    if T:
        if K.of(T[0]): c.go(K.up(T[0], reach, jumps))
        else: T[0].hit(2 * me.f, up=1.5)
    yield from me.play(Key(dict(OUT, grin=0, head=(10, 9), chest=(5, 4), hot=2), 3), Key(dict(chest=(-3, 1), head=(-3, -2), wing=.6, hot=1.5), 6, -go * .6), Key({}, 7, -go * .4, 'both'))
def ember_run(me, air, K, way, stages, reach=44):
    """held: an ember between his teeth, he runs past them; who he brushes is lit and goes up behind his tail"""
    c = me.c; done = set(); trail = []; strip.press('heavy', stages); yield from me.play(Key(dict(UPS, grin=1), 8, how='both')); me.mane.hot = 1; x, y, u = me.at('jaws'); c.burst('ember', x - 4 * me.f, y, u, 5, 1.6, lift=1, life=14)
    def lick(sc, t):
        jx, jy, ju = me.at('jaws'); trail.append((jx - 5 * me.f, ju + 2)); del trail[:-22]; n = len(trail); px = {}
        for i, (a, b_) in enumerate(trail):     # a thread of smoke, behind his head, torn at its old end
            j = n - i
            if j < 3 or noise2((t - j) // 2, 3, 5) < j / 22 - .25: continue
            x_, y_ = math.floor(a + .5), -math.floor(b_ + j * .8 + 1.4 * math.sin(j * .5 - t * .3) + .5); [px.__setitem__((x_ + e, y_ + g), 'u' if g == 0 else 'w') for e in (0, 1) for g in (0, 1)]
        sc.put(Cell(px, True), 0, me.y - .7, lift=-.7, shadow=False); fl = t // 3 % 3; q = {(-6, 0): 'o', (-5, 0): 's' if fl else 'o', (-4, 0): 'o' if fl == 2 else 's', (-5, -1): 'o', (-6, 1): 'r'}; sc.put(Cell({(a * me.f, b_): v for (a, b_), v in q.items()}, True), math.floor(jx + .5), me.y + .7, lift=math.floor(ju + .5) + .7, shadow=False)
    c.each.append(lick); n = sum(max(abs(a), abs(b)) for a, b in way); d = 0
    for dx, dy in way:
        strip.stick((dx > 0) - (dx < 0), (dy > 3) - (dy < -3))
        for _ in me.go(dx, dy, run=True, hold=lambda m, i: {**m, 'head': (4, 3), 'hot': 2}):
            d += math.hypot(me.vx, me.vy); q = min(stages, int(d / n * stages) + 1); strip.LOG[-1][1:] != ('stage', q) and strip.stage(q)
            for f in near(c, me.x + 14 * me.f, me.y, 13, 24):
                if id(f) not in done and K.of(f): done.add(id(f)); f.stunned = 12; spark(c, f.x, f.y, 10, .7); c.go(after(8, K.up(f, reach + 6 * stages, 99, k=.85 + .2 * stages)))
            yield
    c.each.remove(lick); strip.stick(); strip.let('heavy'); yield from me.act('halt'); me.mane.hot = 0; me.calm = True
def b_rule(L):
    c, me, air, F, K = set_b(L, 42, 80, foes=((78, 82), (105, 78))); a, b = F; come(c, a, b, n=20)
    def g():
        strip.say('a bite on a clean one: only a bite'); yield from me.stand(14); yield from bites(me, air, K); a.way = lambda: (80, 82); yield from me.stand(8); strip.say('dust on both: it lies on their backs'); yield from dusts(me, air, K, 76); yield from me.stand(6); strip.say('he lights the first. it lights the other'); yield from bites(me, air, K); yield from me.stand(10); yield from me.home(42, 80)
    return film(c, g())
def b_light(L):
    c, me, air, F, K = set_b(L, 70, 80, foes=((104, 82), (121, 76), (28, 84), (139, 82))[:max(2, L + 1)]); come(c, *F, n=30)
    def g():
        yield from me.stand(16); strip.say('dust on them: a coat'); yield from dusts(me, air, K, 60); strip.say('held: he shakes, a coat for all around'); yield from shakes(me, air, K, 30 + 4 * L, 46 + 6 * L); yield from me.stand(5); strip.say(('one is lit: it lights one more', 'one is lit: it goes through all of them', 'one is lit: who is clean gets dusted')[L - 1]); yield from bites(me, air, K, 44 if L < 3 else 52, 1 if L == 1 else 99); yield from me.stand(16)
        rest = [f for f in F if not f.hidden]
        if rest:
            f = min(rest, key=lambda f: abs(f.x - me.x)); f.x < me.x and (yield from me.turn('left')); strip.say('the one that is left'); f.way = lambda: (me.x + me.f * 34, me.y); f.speed = 1.4; yield from me.stand(6); K.of(f) or (yield from dusts(me, air, K)); yield from bites(me, air, K); yield from me.stand(12)
        yield from me.home(70, 80)
    return film(c, g())
def b_heavy(L):                                     # he runs past above the row; the blasts stand behind his tail. 1 each by itself, 2 each throws its fire to the row below, 3 they powder who comes late, and it goes on without him
    c, me, air, F, K = set_b(L, 36, 70, foes=((80, 90), (106, 88), (132, 91), (93, 104), (119, 104))[:(2, 5, 3)[L - 1]]); late = [Foe(c, x, y) for x, y in ((100, 104), (126, 104))] if L == 3 else []; [dusted(f, K.of, L) for f in late]; [setattr(f, 'hidden', True) for f in late]; come(c, *F, n=30)
    def g():
        yield from me.stand(12); strip.say('he powders the row'); yield from dusts(me, air, K, 70, dy=36); yield from dusts(me, air, K, 100, dy=36); strip.say('held: an ember in his teeth'); [bring(c, f, *q, 30, 1) for f, q in zip(late, ((100, 104), (126, 104)))]
        c.go(after(12, iter_(lambda: strip.say(('he runs past: who he brushes is lit', 'each one throws its fire to the next row', 'the blasts dust who comes late: they go too')[L - 1])))); yield from ember_run(me, air, K, [((92, 112, 112)[L - 1], 0)], L, 40)
        if L == 3: yield from wait(4); [c.go(after(6 * i, K.up(f, 40, 99, k=1.3))) for i, f in enumerate(late)]
        yield from me.stand(18); yield from me.home(36, 70)
    return film(c, g())
def iter_(fn): fn(); yield
def b_big(L):
    c, me, air, F, K = set_b(L, 44, 80, foes=((86, 82, 1), (124, 78))); z, a = F; z.hp = 9; come(c, z, a, n=32)
    def g():
        yield from me.stand(22); strip.say('three coats on the big one'); yield from dusts(me, air, K, 50); yield from dusts(me, air, K, 90); strip.say('it strikes, he keeps on'); c.go(smack(z, me, 1.4)); yield from me.stand(8); yield from dusts(me, air, K, 50); yield from me.stand(4); strip.say('it goes up three times on the spot'); yield from bites(me, air, K, 60); yield from me.stand(34); yield from me.home(44, 80)
    return film(c, g())
def b_fight(L):
    c, me, air, F, K = set_b(L, 66, 78, foes=((100, 80), (117, 74), (32, 82), (15, 76), (112, 88, 1))); z = F[4]; z.hp = 9; z.hidden = True; come(c, *F[:4], n=28)
    def g():
        strip.say('they come from both sides'); yield from me.stand(24); c.go(smack(F[0], me)); strip.say('he shakes it over all of them'); yield from shakes(me, air, K, 36, 60); strip.say('lights one, it lights the next'); yield from bites(me, air, K, 40); yield from me.turn('left'); strip.stick(-1); strip.say('and the other side'); yield from bites(me, air, K, 40); strip.stick(); bring(c, z, 112, 98, 34, 1); yield from me.turn('right')
        strip.say('a big one: he dusts it'); yield from dusts(me, air, K, 74, dy=20); yield from dusts(me, air, K, 74, dy=20); K.n[id(z)] = 3; strip.say('held: past it, the ember in his teeth'); yield from ember_run(me, air, K, [(78, -2)], 3); strip.say('it goes up behind him'); yield from me.stand(14); yield from me.turn('left'); strip.stick(-1); strip.say('and he is gone through the smoke'); yield from me.glide(); strip.stick(); yield from me.home(66, 78)
    return film(c, g())
class Line:
    """c: from the last heap on his mane trickles a line wherever he walks. fire runs back along it and bursts each heap"""
    def __init__(s, c, me, air): s.c, s.me, s.air = c, me, air; s.on = False; s.P = []; s.heaps = []; c.each.append(s.lay); air.on = s.struck; s.high = 0
    def lay(s, sc, t):
        me = s.me
        if not s.on: return
        q = (me.x, me.y + 1); a = s.P[-1]; d = math.dist(a, q)
        for i in range(int(d / 2.4)): k = (i + 1) * 2.4 / d; x, y = lerp(a[0], q[0], k), lerp(a[1], q[1], k); s.air.add(x + random.uniform(-.7, .7), y + random.uniform(-1.1, 1.1), .5, 2.7 * random.uniform(.6, 1.45), 1.7 * random.uniform(.7, 1.3), kind='line', life=250, k=1.28); s.P.append((x, y))
    def heap(s, x, y, r=8.5):
        s.air.add(x, y, r * .35, r, r * .62, kind='heap', life=290, k=1.3); s.heaps.append((x, y, r)); s.P.append((x, y)); s.on = True
    def struck(s, f, b):
        w = 1 if f.x >= b.x else -1
        if b.kind == 'line' and f.big: f.hit(0, scrap=False, stun=8); return
        f.hit((1 if b.kind == 'line' else 2.4) * w * (2 if f.big else 1), up=1 if b.kind == 'line' else 3, stun=20, scrap=False); f.hp -= 3 if b.kind != 'line' else 0
        if b.kind != 'line' and not f.big or f.hp <= 0: broken(f, w, 3 if not f.big else 11)
    def light(s, speed=5., high=1.):                # struck at his feet; each heap bursts as the fire gets there
        c, me, air = s.c, s.me, s.air; s.on = False; q = s.P[-1]; G = air.light(q[0], q[1], speed, near_=26)
        for b in G: b.ex, b.dur = (1.5 + .75 * high, 11 + 2 * high) if b.kind == 'line' else (1.7, 14)
        for b in G:
            if b.kind == 'heap': c.go(after(max(0, round(b.T - c.t)), s.boom(b.x, b.y, b.r / 8.5 * (.9 + .12 * high))))
        s.P, s.heaps = [], []; return max([b.T for b in G] + [c.t])
    def boom(s, x, y, k): s.air.bang(x, y, 7, k, n=7); s.c.jolt = max(s.c.jolt, 4); s.c.thud(x, y, .7 * k); yield
def set_c(L, *a, **k): c, me, air, F = scene(L, *a, **k); return c, me, air, F, Line(c, me, air)
def heaps(me, air, W_, far=30, r=8.5):
    c = me.c; dx, dy = WAYS[me.dir]; put = lambda: (W_.heap(me.x + dx * (far + 8), me.y + dy * far, r), c.burst('dirt', me.x + dx * (far + 8), me.y + dy * far, 3, 8, 1.6, lift=1.2, life=16, shape='chip', glow=True)); B = yield from spit(me, air, far * .5, 8, low=True, coat=put)
    for b in B: b.life = 20
def scrapes(me, air, W_, n=4, drag=8):
    """held: paw out, down, dragged home: claw after claw one great heap grows before him"""
    c = me.c; f = me.f; strip.press('light'); W_.on = False; h = None; hx = me.x + 25 * f
    for i in range(n):
        a = 'fn' if i % 2 == 0 else 'ff'; yield from me.play(Key({a: (14, 9), 'chest': (4, -1), 'head': (4, 0), 'wing': .35, 'mane': .4}, 4 if drag > 7 else 3, how='both'), Key({a: (16, 0), 'chest': (6, 4), 'head': (6, 7)}, 2, 0, 'line')); claws(c, hx + 8 * f, me.y + 1 + i % 2 * 2, f, 13)
        if h is None: W_.heap(hx, me.y + 1, 3.5); W_.on = False; h = air.B[-1]; h.age = 9
        for k in range(drag):                       # the drag: the powder comes with the paw, the heap takes it
            q = k / (drag - 1); me.m = {**me.m, a: (lerp(16, 3, q), 0), 'chest': (lerp(6, -2, q), 4 - q), 'head': (lerp(6, 0, q), 7 - 2 * q)}; h.r += (1.9 / 8 + .02 * i) * 8 / drag * (1.5 if drag < 8 else 1); h.up = h.r * .35; k < 6 and [c.bit(hx + f * lerp(15, 5, q) + random.uniform(-3, 3), me.y + random.uniform(-2, 3), 1, -f * random.uniform(.8, 2), 0, random.uniform(.4, 1.5), .16, 14, 'uuw', shape='chip', rest=5, bounce=0, glow=True) for _ in range(3)]; yield
    strip.let('light'); W_.heaps[-1] = (h.x, h.y, h.r); W_.P.append((h.x, h.y)); W_.on = True; yield from me.settle(4)
def strikes(me, W_, stages=0):
    """a claw in the ground at his own feet; held: he blows on the fire, it runs faster and stands higher"""
    c = me.c; f = me.f; strip.press('heavy', stages) if stages else strip.tap('heavy'); yield from me.play(Key(dict(chest=(-3, -2), head=(-3, -4), fn=(7, 11), wing=.5, mane=.4, hot=1), 8, how='both'), Key(dict(chest=(3, 4), head=(5, 7), fn=(9, 0), wing=-.2, hot=2), 2, 0, 'line')); q = W_.P[-1] if W_.P else (me.x, me.y)
    for i in range(6): W_.air.add(lerp(q[0], me.x + 13 * f, i / 5), me.y + 1, .5, 3, 1.7, kind='line', life=250, k=1.35)
    W_.P.append((me.x + 13 * f, me.y + 1)); spark(c, me.x + 14 * f, me.y, 3, 1.1); claws(c, me.x + 15 * f, me.y + 2, f); c.stop = 2
    if not stages: return W_.light(4.6, 1.)
    me.mane.hot = 1
    for i in range(stages):
        for j in range(10):
            me.m = {**me.m, 'head': (6 + math.sin(j * .7), 9), 'chest': (3 - 2 * math.sin(j / 9 * math.pi), 5), 'grin': 1, 'mane': .3 + .3 * i + .2 * math.sin(j), 'wing': .2 + .2 * i}; x, y, u = me.at('jaws'); a = random.uniform(-.5, .5); c.bit(x, me.y + 1, max(2, u), me.f * 1.2 + a, a * .4, -.5, 0, 10, 'sorw', streak=5); j % 3 == 0 and c.rise_('ember', me.x + 14 * f, me.y, 3, 1 + i, 4, 1.1, 16); j == 9 and strip.stage(i + 1); yield
    strip.let('heavy'); spark(c, me.x + 14 * f, me.y, 3, 1.4); me.mane.hot = 0; return W_.light(6.5 + 2 * stages, 1 + .8 * stages)
def watches(me, T, more=20): yield from me.play(Key(dict(chest=(-1, 0), head=(-1, -2), wing=.35, hot=1.5), 6, how='both'), Key(me.rest, 7, how='both')); me.calm = True; yield from me.stand(max(0, round(T - me.c.t)) + more)
def way_(me, W_, *D, run=False):
    for dx, dy in D: strip.stick((dx > 2) - (dx < -2), (dy > 2) - (dy < -2)); yield from me.go(dx, dy, run=run)
    strip.stick()
def fills(c, me, air, W_, T, on_=None):             # 3: the line is closed: what is inside goes up whole, from its rim to its middle
    P = W_.ring; mx, my = sum(p[0] for p in P) / len(P), sum(p[1] for p in P) / len(P); yield from wait(max(0, round(T - c.t) - 4)); c.flash = 1; c.jolt = 6; fid = 5000 + c.t; me.tint = BLACK
    for i in range(16):
        a = i / 16 * math.tau * 3; k = 1 - i / 16; q = min(P, key=lambda p: abs(math.atan2((p[1] - my) * 2.2, p[0] - mx) - ((a + math.pi) % math.tau - math.pi))); air.bang(lerp(mx, q[0], k * .75), lerp(my, q[1], k * .7), 8, .95 + .6 * (1 - k), n=2, dur=22, fire=fid, t=c.t + i * .35)
    yield from wait(24); me.tint = None
def c_rule(L):
    c, me, air, F, W_ = set_c(L, 58, 80, foes=((96, 82),)); a, = F; a.hidden = True
    def g():
        strip.say('a claw without a heap: a spark, nothing'); T = yield from strikes(me, W_); yield from watches(me, T, 0); air.B.clear(); W_.P.clear(); strip.say('a heap. from there it trickles off him'); bring(c, a, 96, 82, 44); yield from heaps(me, air, W_, 34); yield from me.turn('left'); yield from way_(me, W_, (-24, 0), run=True); yield from me.turn('right'); yield from me.stand(8); strip.say('the fire goes back the way he came'); T = yield from strikes(me, W_); yield from watches(me, T, 4); yield from me.home(58, 80)
    return film(c, g())
def c_light(L):
    c, me, air, F, W_ = set_c(L, 58, 74, foes=((104, 78), (121, 85), (138, 77), (112, 90))[:1 + L]); come(c, *F, n=(48, 80, 84)[L - 1])
    def g():
        if L < 3:
            strip.say(('a heap, and the line from it', 'a heap, a second, all on one line')[L - 1]); yield from heaps(me, air, W_, 36)
            if L == 1: yield from me.turn('left'); yield from way_(me, W_, (-18, 4)); yield from me.turn('right'); yield from me.stand(10)
            else: yield from way_(me, W_, (18, 10), run=True); yield from heaps(me, air, W_, 40); yield from me.turn('left'); yield from way_(me, W_, (-36, -2), run=True); yield from me.turn('right')
            strip.say(('one strike: it runs home and bursts', 'one strike: heap after heap')[L - 1]); T = yield from strikes(me, W_); yield from watches(me, T, 2 if L == 1 else -4); yield from me.home(58, 74)
        for f in F if L < 3 else (): f.hidden or setattr(f, 'way', None)
        strip.say('held: he rakes one great heap together'); yield from scrapes(me, air, W_, 3, (8, 6, 6)[L - 1])
        if L < 3: z = Foe(c, 0, 76); bring(c, z, me.x + 27, 78, 20); yield from way_(me, W_, (-14, 0)); me.dir = 'right'; me.cell(); yield from me.stand(2); strip.say('and lights it when they stand on it'); T = yield from strikes(me, W_); yield from watches(me, T, 0)
        else:
            W_.ring = [(84, 74), (142, 70), (156, 82), (140, 94), (92, 95), (74, 84)]; strip.say('he draws a line round the place'); yield from way_(me, W_, (40, -4), (46, 2), (10, 14), (-20, 9), (-52, 0), (-32, -8), (2, -9), (6, -4), run=True); W_.P.append((84, 75)); me.dir = 'right'; me.cell()
            strip.say('closed: all that is inside goes up'); T = yield from strikes(me, W_); c.go(fills(c, me, air, W_, T)); yield from watches(me, T, 18)
        yield from me.home(58, 74)
    return film(c, g())
def c_heavy(L):
    c, me, air, F, W_ = set_c(L, 58, 74, foes=((102, 77), (122, 84), (142, 78), (160, 86))[:1 + L]); come(c, *F, n=(50, 66, 78)[L - 1])
    def g():
        strip.say('heaps, and the way between them'); yield from heaps(me, air, W_, 38); L > 1 and (yield from heaps(me, air, W_, 62)); L > 2 and (yield from heaps(me, air, W_, 92)); yield from me.turn('left'); yield from way_(me, W_, (-20, 4)); yield from me.turn('right'); yield from me.stand((14, 8, 2)[L - 1])
        strip.say('held: he blows on the spark'); T = yield from strikes(me, W_, L); strip.say(('it runs faster and stands higher', 'it cuts through who stands on the line', 'a wall of fire runs his way back')[L - 1]); yield from watches(me, T, 12); yield from me.home(58, 74)
    return film(c, g())
def c_big(L):
    c, me, air, F, W_ = set_c(L, 58, 72, foes=((104, 82, 1),)); z = F[0]; z.hp = 6; come(c, z, n=90)
    def g():
        strip.say('he leads the line past it, twice'); yield from heaps(me, air, W_, 42); yield from way_(me, W_, (26, -4), (46, 4), (8, 18), run=True); yield from me.turn('left'); yield from way_(me, W_, (-62, 2), run=True); W_.heap(me.x + 18, me.y, 9.5); c.burst('dirt', me.x + 18, me.y, 4, 8, 1.6, lift=1.2, life=16, shape='chip', glow=True); yield from way_(me, W_, (-22, -8)); yield from me.turn('right'); strip.say('one strike: both heaps, both its sides'); T = yield from strikes(me, W_, 2); yield from watches(me, T, 14); yield from me.home(58, 72)
    return film(c, g())
def c_fight(L):
    c, me, air, F, W_ = set_c(L, 56, 72, foes=((125, 80), (142, 76), (131, 90), (114, 85), (108, 82, 1))); z = F[4]; z.hp = 6; z.hidden = True; come(c, *F[:4], n=56)
    def g():
        strip.say('a heap before them'); yield from heaps(me, air, W_, 32); strip.say('he glides past, the line with him'); strip.stick(1); yield from me.glide(); strip.stick(); strip.say('down, and back below them'); W_.ring = [(88, 72), (146, 70), (164, 82), (146, 96), (92, 96), (76, 84)]; yield from way_(me, W_, (2, 22), (-68, 2), run=True); c.go(smack(F[2], me)); yield from way_(me, W_, (-24, -10), (4, -10), (12, -4), run=True); W_.P.append((88, 73)); me.dir = 'right'; me.cell()
        strip.say('the line is closed'); T = yield from strikes(me, W_); c.go(fills(c, me, air, W_, T)); yield from watches(me, T, 10); bring(c, z, 122, 80, 52); strip.say('a big one: two heaps under its nose'); yield from heaps(me, air, W_, 40, 10); yield from heaps(me, air, W_, 60, 10); yield from me.turn('left'); yield from way_(me, W_, (-22, 4), run=True); yield from me.turn('right'); strip.say('held: he blows, and it breaks'); T = yield from strikes(me, W_, 2); yield from watches(me, T, 14); yield from me.home(56, 72)
    return film(c, g(), n=340)
SCENES = {n: looped(globals()[n]) for n in ['arms'] + [s + '_' + k for s in 'abc' for k in ('rule', 'light', 'heavy', 'big', 'fight')]}; LEVELS = {s + '_' + k: l for s in 'abc' for k, l in (('rule', (1,)), ('big', (2,)), ('fight', (3,)))}
