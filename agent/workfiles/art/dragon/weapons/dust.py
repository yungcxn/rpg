# dust.py: chapter 1, the mane and the throat: three places for red dust: air (a the mill), foe (b only one of them), ground (c the way i walked). engine: dust_air.py
from dust_air import *
def rope(n, ax): return [list(ax) for _ in range(n)]
class Mane:
    """the leading part. 1 locks heavy with dust that trickle; 2 two ribbons of smoulder from the corners of his jaws, a lit seam down the throat; 3 a cloak of dust with embers, the throat glows through.
    full: how much is on him, 1 at rest, 0 spent; it comes back by itself"""
    def __init__(s, c, me, L):
        s.c, s.me, s.L = c, me, L; s.full = 1.; s.goal = 1.; s.N = {}; s.hot = 0; s.trail = L; side_ = lambda px, q, p: q.side and s.body(px, q, p); me.part('arm', side_); me.part('body', lambda px, q, p: q.side or s.body(px, q, p)); me.part('head', s.head); c.each.append(s.draw); s.drops = []
    def body(s, px, q, p):                          # drawn into him: locks (1), the throat (2, 3)
        me, t = s.me, s.c.t; K = red.K
        if q.back: return
        if s.L == 1 and s.full > .15:
            for i in range(5 if q.side else 6):
                if q.side: a = i / 4; x, y = lerp(p.neck[-1][0] + 3.5, p.trunk[-1][0] + .5, a), lerp(p.neck[-1][1] + 3, p.trunk[-1][1] + 4, a); ln = (7, 10, 12, 10, 7)[i]
                else: x = (-10, -7, -3, 3, 7, 10)[i]; y = p.sh[1] + (1 if abs(x) > 5 else 5); ln = (7, 10, 9, 8, 11, 7)[i]
                sw = 1.3 * math.sin(t * .16 + i * 1.3) - me.m['head'][0] * .25 - me.vx * me.f * 1.3 + (1.5 - i * .6) * q.side; e = (x + sw, y + ln * (.4 + .6 * s.full)); red.lay(px, red.leaf((x, y), e, (5.4 if q.side else 4.2), .8, 'uuw' if i % 2 else 'uwk', (-.3, -.7)))
                for a_, b_, c_ in ((0, 0, 'u'), (1, 0, 'u'), (0, 1, 'w'), (1, 1, 'w'), (2, 0, 'w'), (-1, 0, 'u')) if i in (1, 2, 3) else (): px[round(e[0] * K[0]) + a_, round(e[1] * K[1]) + b_ - 1] = c_
        if s.L > 1:
            beat = .5 + .5 * math.sin(t * .13); T = 'os' if s.L == 2 else 'sW'; hot = max(s.hot, .35 + .4 * beat)
            if q.side:
                C = gait.crv([(p.trunk[-1][0] + 3.5, p.trunk[-1][1] + 4), (p.neck[1][0] + 1.5, p.neck[1][1] + 3), (p.neck[2][0] + 1, p.neck[2][1] + 3)])
                for i, (x, y, *_) in enumerate(C): x, y = round(x * K[0]), round(y * K[1]); wide = s.L == 3; [px.__setitem__((x + a, y + b), T[1] if hot > .55 + .5 * abs(i / len(C) - (t * .035) % 1.4) else T[0]) for a, b in (((0, 0), (1, 0), (0, 1), (-1, 0)) if wide else ((0, 0), (0, 1))) if px.get((x + a, y + b)) in tuple('rwus')]
            else:
                y0 = round((p.sh[1] - 1) * K[1])
                for j in range(3 if s.L == 2 else 4):
                    for a in range(-3 + j // 2, 4 - j // 2): px.get((a, y0 + j * 2)) in tuple('rwuksn') and px.__setitem__((a, y0 + j * 2), T[1] if abs(a) < 2 and hot > .4 + .12 * j else T[0])
    def head(s, px, q, p):                          # 2: the corners of the jaws smoulder; 3: the gullet is lit between the teeth
        if s.L < 2 or q.back: return
        x, y = s.me.spot('jaws') if s.me.p is not None else (0, 0); fl = s.c.t // 4 % 3
        P = {(-6, 0): 'o', (-5, 0): 's', (-7, -1): 'o'} if q.side else {(-5, -1): 'o', (-4, 0): 's', (5, -1): 'o', (4, 0): 's'}
        for (a, b), c in P.items(): px[round(x) + a, round(y) + b] = 'W' if s.L == 3 and c == 's' and fl == 0 else c
    def follow(s, key, targets, lag):
        T = s.N.setdefault(key, [list(q) for q in targets])
        for i, (q, g) in enumerate(zip(T, targets)):
            k = lag(i); far = math.hypot(g[0] - q[0], g[1] - q[1])
            if far > 60: q[:] = g
            q[0] += (g[0] - q[0]) * k; q[1] += (g[1] - q[1]) * k; q[2] += (g[2] - q[2]) * k
        return T
    def draw(s, sc, t):
        me, c = s.me, s.c; s.full += (s.goal - s.full) * .07; f = me.f; side = me.dir in ('left', 'right'); jx, jy, ju = me.at('jaws'); nx, ny, nu = me.at('nape')
        if me.hidden: return
        if s.L == 1:
            for i in range(3):                      # it runs off the locks in threads and lies under him
                if (t * 2 + i * 13) % 37 < 3 + 13 * s.full: x = nx + f * (8 - i * 5) if side else nx + (i - 1) * 6; c.bit(x + random.uniform(-.7, .7), me.y + (1 if side else 2) + random.uniform(-1.5, 2), max(3, nu - 13), 0, 0, -.5, .09, 24, 'uuw', shape=random.choice(('flake', 'chip', 'dot')), rest=random.randrange(12, 40), bounce=0, glow=True)
        if s.L == 2:
            B = []                                  # heavy smoke falls out of the corners of his jaws, lands and creeps back over the grass
            for w in ((1,) if side else (-1, 1)):
                for i in range(13):
                    u = (t * .021 + i / 13 + (w < 0) * .06) % 1; fall = min(1, u / .42); on_ = max(0, (u - .36) / .64); q = [jx - f * (3 + fall + 26 * on_ ** .9) if side else jx + w * (5 + 2 * fall + 17 * on_ ** .8), me.y - (1 if side else 2), ju * (1 - fall ** 1.7) + 1 + 1.5 * on_]; k = (w, i); o = s.N.setdefault(k, list(q))
                    if u < .03: o[:] = q
                    lag = .7 - .5 * on_; o[0] += (q[0] - o[0]) * lag; o[1] = q[1]; o[2] += (q[2] - o[2]) * .8; b = Blob(*o, 0, kind='fix'); b.rx = (1.9 + 2.2 * fall + 2.6 * on_) * (.35 + .65 * s.full); b.ry = b.rx * (1.2 - .55 * on_); b.k = 1.4 - .6 * on_; B.append(b)
            wh, _ = mass(B, t, 2, .5, (DARK, INK, UMB), .2); z = me.y - .6; sc.put(Cell(wh, True), 0, z, lift=z, shadow=False)
            t % 9 == 0 and c.rise_('ember', jx - f * 6 if side else jx + random.choice((-9, 9)), me.y + 1, 5, 1, 4, .6, 22)
        if s.L == 3:
            B = []; g = []
            for j in range(4):                      # four folds from the nape over the back, each hangs down behind him to the grass
                for i in range(5):
                    if side: x = nx - f * (j * 7.5 - 1 + i * (1.6 + j * 1.5)); u = nu + 12 - j * 1.6 - i * (3.8 + j * 1.3)
                    else: x = nx + (j - 1.5) * 13 + (j - 1.5) * i * 1.6; u = nu + 11 - abs(j - 1.5) * 3 - i * 7
                    g.append((x + 1.2 * math.sin(t * .11 + i * .8 + j), me.y - 1, max(1.5, u)))
            for (x, y, u), k in zip(s.follow('cloak', g, lambda i: (.62, .42, .3, .22, .17)[i % 5]), range(20)): b = Blob(x, y, u, (7.4 - .3 * (k % 5)) * (.4 + .6 * s.full), kind='fix'); b.rx, b.ry, b.k = b.r, b.r * .95, 1.12 - .07 * (k % 5); B.append(b)
            wh, _ = mass(B, t, 3, .7, (DARK, INK, UMB), .1); sc.put(Cell(wh, True), 0, me.y - 1.2, lift=me.y - 1.2, shadow=False); t % 5 == 0 and c.rise_('ember', me.x - f * random.uniform(6, 28), me.y, random.uniform(12, 30), 1, 3, .5, 24)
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
def scene(L, x=60, y=80, dir='right', on=None, foes=()):
    c = Stage(); me = Him(c, x, y, L, dir); F = [Foe(c, *f[:2], big=len(f) > 2) for f in foes]; me.mane = Mane(c, me, L); air = Air(c, L, on); return c, me, air, F
def arms(L):
    c, me, air, _ = scene(L, 60)
    def g():
        strip.say(('dust hangs heavy in his mane and trickles', 'it smoulders at the corners of his jaws', 'a cloak of dust and embers, a lit throat')[L - 1]); yield from me.stand(34); strip.stick(1); strip.say('he walks'); yield from me.go(34); strip.say('he runs'); yield from me.go(40, run=True); strip.stick(); yield from me.act('halt'); yield from me.stand(8); me.dir = 'down'; yield from me.stand(14)
    c.run(g(), n=126); c.sc._close(); return c.sc.frames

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
def spit(me, air, reach=20, r=13, low=False, tap=True, coat=None):
    c = me.c; tap and strip.tap('light'); yield from me.play(Key({**UPS, **(dict(chest=(-4, 2), head=(-4, 0)) if low else {})}, 7, how='both'), Key({**OUT, 'head': (8, 9) if low else (8, 5)}, 2, 3, 'line')); x, y, u = me.at('jaws'); dx, dy = WAYS[me.dir]; me.mane.full *= .55
    B = air.puff(x + dx * reach * .55, me.y + dy * (reach * .6 + 12), 5 if low else 9, r, (0 if dx > 0 else 180) if dx else 90 * dy, reach * .075, life=112, h=r * .42 if low else None); c.burst('dirt', x, me.y + 1, u, 7, 2.6, (0 if dx > 0 else 180) if dx else 90 * dy, 46, lift=.5, life=16, shape='flake', glow=True)
    yield; coat and coat(); yield from me.play(Key({**OUT, 'head': (7, 7), 'chest': (3.5, 4)}, 3), Key({}, 7, -3, 'both')); return B
def teeth(me, air, tap=True, speed=5.5):
    """he snaps: one spark; the dust before him takes it or it dies"""
    c = me.c; tap and strip.tap('heavy'); yield from me.play(Key(dict(UPS, grin=1, head=(-4, -2)), 6, how='both'), Key(dict(OUT, head=(7, 3)), 2, 3, 'line'), Key(dict(OUT, grin=0, head=(8, 4), hot=2), 1)); x, y, u = me.at('jaws'); dx, dy = WAYS[me.dir]; spark(c, x + 3 * dx, y, u + 1, .9); got = air.light(x, me.y + dy * 12, speed, near_=22); air.last = got; yield from me.play(Key(dict(OUT, grin=0, head=(8, 5), hot=2), 3), Key(dict(chest=(-2, 1), head=(-3, -1), wing=.5 * bool(got), hot=2), 5, -2), Key({}, 7, -1, 'both'))
def blown(me, up=2.5, kill=True):                   # what a fire does to a foe
    def on(f, b):
        w = 1 if f.x >= me.x else -1; f.hit(2.4 * w if not f.big else 6 * w, up=up, stun=26, scrap=False)
        if f.big: f.hp -= 1 + 2 * (not b.thick)
        if (kill and not b.thick and not f.big) or f.hp <= 0: f.wreck(2.2, 13 if not f.big else 18, w * .8)
    return on
def second(me, air, B, n=2, late=20):
    """3: the first bang throws up what had settled: it hangs a moment and goes off, bigger, back over the whole ground and over him"""
    c = me.c; yield from wait(late); x0, x1 = min(b.x for b in B) - 40 * (me.f > 0), max(b.x for b in B) + 40 * (me.f < 0); y = me.y; N = [air.add(lerp(x0, x1, i / 7), y + random.uniform(-3, 4), 3, 15, 12, vup=random.uniform(1.4, 2.6), life=70) for i in range(8)]; c.jolt = 3
    for i in range(12): c.burst('dirt', lerp(x0, x1, random.random()), y, 1, 1, .5, lift=2.4, life=20, shape='flake')
    yield from wait(18); me.tint = BLACK; got = air.light(max(b.x for b in N) if me.f > 0 else min(b.x for b in N), y, 9, only=N, ex=1.95, dur=17); c.flash = 1; c.jolt = 6; yield from wait(26); me.tint = None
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
    spark(c, x, y, u, 1.2); c.stop = 2; c.jolt = 4; me.L == 3 and setattr(c, 'flash', 1); yield from me.play(Key(dict(OUT, wing=1, chest=(5, 4), head=(9, 6), hot=2), 2, 4, 'line'), Key(dict(OUT, wing=.8, chest=(3, 4), hot=2), 9, -7), Key(dict(chest=(-1, 2), head=(0, 4), grin=1, wing=.3, hot=1), 8), Key({}, 8, 0, 'both')); me.tint = None; me.mane.hot = 0; me.calm = True
def pour(me, air, dx, dy=0, r=10):
    """light held: he walks and it runs off his mane, a wall behind him"""
    last = [me.x, me.y]
    for i, _ in enumerate(me.go(dx, dy, hold=lambda m, i: {**m, 'mane': .5 + .4 * math.sin(i * .9), 'head': (m['head'][0], m['head'][1] + 1.5 * math.sin(i * .9))})):
        if math.hypot(me.x - last[0], (me.y - last[1])) > 9: air.add(me.x - me.f * 14, me.y - 2 + random.uniform(-2, 2), 9, r, 8, life=130, vup=.4); last = [me.x, me.y]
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
    c, me, air, F = scene(L, 42, 82, foes=((136, 84), (112, 84))); air.on = blown(me); a, b = F; b.x = 230; b.hidden = True
    def g():
        strip.say('teeth without dust: one spark, nothing'); yield from teeth(me, air); yield from me.stand(8); strip.say('a cloud, still thick: it only smoulders'); yield from spit(me, air, 44, 14); c.go(enter(c, a)); yield from teeth(me, air); yield from me.stand(26)
        strip.say('another one. he waits till it hangs thin'); yield from spit(me, air, 44, 14); a.way = lambda: (112, 84); a.speed = .8; yield from me.stand(24); strip.say('thin dust goes off'); yield from teeth(me, air); yield from me.stand(20); yield from me.home(42, 82)
    return film(c, g())
def a_light(L):
    c, me, air, F = scene(L, 40, 80, foes=((132, 80), (149, 85), (166, 78), (118, 84))[:1 + L]); air.on = blown(me)
    def g():
        late = F[3] if L == 3 else None; late and setattr(late, 'x', 260); c.go(enter(c, *F[:3], n=70)); strip.say('one cloud, two: they hang together'); yield from spit(me, air, 22); yield from spit(me, air, 48); L > 1 and (yield from spit(me, air, 72, 15)); yield from me.stand(16); strip.say('one bite, the fire takes all of it'); yield from teeth(me, air); got = air.last
        if L == 3: strip.say('it throws up what had settled: again'); late.x = 214; late.speed = 2.1; late.way = lambda: (118, 84); yield from second(me, air, got)
        yield from me.stand(14); strip.press('light'); strip.say('held: it pours off him, a wall'); strip.stick(1, 0); z = Foe(c, -14, 81); z.speed = 1.5; z.way = lambda: (66, 81); yield from pour(me, air, 62 if L < 3 else 74); strip.stick(); strip.let('light'); yield from me.turn('left'); yield from me.stand(6); strip.say('who follows him stands in it'); yield from teeth(me, air); yield from me.stand(20)
        yield from me.home(40, 80)
    return film(c, g())
def a_heavy(L):
    c, me, air, F = scene(L, 38, 80, foes=((112, 80), (129, 86), (146, 77), (163, 83))[:1 + L]); air.on = blown(me, 3.2)
    def g():
        c.go(enter(c, *F, n=60)); strip.say('dust over the field'); yield from spit(me, air, 40, 13); yield from spit(me, air, 66, 14); L > 1 and (yield from spit(me, air, 92, 15)); yield from me.stand(10)
        strip.say('held: he draws it in, and them with it'); B = yield from draw_in(me, air, L); strip.say('full: thick dust before his jaws'); yield from wait(8); strip.say('let go: blown out thin, and lit'); yield from blow_out(me, air, B, L); yield from me.stand(16); yield from me.home(38, 80)
    return film(c, g())
def a_big(L):
    c, me, air, F = scene(L, 40, 80, foes=((112, 82, 1),)); air.on = blown(me, 0); z = F[0]; z.hp = 9
    def g():
        c.go(enter(c, z, n=44)); strip.say('a big one: dust round its legs'); yield from spit(me, air, 34, 14); yield from spit(me, air, 60, 15); yield from me.stand(8); aims(me, z, off=60); strip.say('it goes off and shoves it from its spot'); yield from teeth(me, air); yield from me.stand(14)
        z.speed = .8; z.way = lambda: (68, 73); strip.say('it comes: he walks round, pouring'); strip.press('light'); strip.stick(1, -1); me.dir = 'right'; yield from pour(me, air, 40, -14); strip.stick(1, 1); yield from pour(me, air, 34, 14); strip.stick(); strip.let('light'); yield from me.turn('left'); yield from me.stand(6); strip.say('now it stands in the wall'); yield from teeth(me, air); yield from me.stand(16)
        stay(z); yield from spit(me, air, 30, 14); yield from spit(me, air, 44, 14); yield from me.stand(12); strip.say('and once more: it breaks'); z.hp = 1; yield from teeth(me, air); yield from me.stand(12); yield from me.home(40, 80)
    return film(c, g())
def a_fight(L):
    c, me, air, F = scene(L, 60, 80, foes=((130, 76), (147, 84), (164, 78), (18, 84), (120, 82, 1), (150, 78))); air.on = blown(me, 3.); big, late = F[4], F[5]; big.hp = 6
    for f in (big, late, F[3]): f.home = f.x; f.x = 260
    def come(f, x, y, sp): f.x = -16 if x < me.x else 216; f.speed = sp; f.way = lambda: (x, y)
    def g():
        c.go(enter(c, *F[:3], n=50)); strip.stick(1); strip.say('he walks in and fills the field'); yield from me.go(14); strip.stick(); yield from spit(me, air, 26); come(F[3], me.x - 30, 82, 1.1); yield from spit(me, air, 54, 14); strip.say('struck from behind, he does not turn'); c.go(smack(F[3], me)); yield from me.stand(12)
        strip.say('one bite'); yield from teeth(me, air); strip.say('the second bang takes the one behind'); yield from second(me, air, air.last); come(big, 150, 82, 1.6); yield from me.stand(4); strip.stick(1); strip.say('a low glide through his smoke'); yield from me.glide(); strip.stick(); me.x = min(me.x, 168); come(late, 60, 78, 1.8); late.x = 20
        yield from me.turn('left'); strip.say('from the other side'); yield from spit(me, air, 34, 14); yield from spit(me, air, 60, 15); strip.say('he draws them all in'); B = yield from draw_in(me, air, 3, 15); yield from wait(5); strip.say('and breathes out'); big.hp = 3; yield from blow_out(me, air, B, 3); yield from me.stand(12)
        yield from me.home(60, 80)
    return film(c, g(), n=420)
COAT = ({}, dict(y='u', W='e', i='u'), dict(y='u', W='e', b='w', n='w', i='u'), dict(y='r', W='u', b='r', n='w', o='r', s='o', i='r', e='u'))
class Coats:
    """b: dust on the foe: the more, the redder he is, and as many plumes blow off him"""
    def __init__(s, c, me, air): s.c, s.me, s.air = c, me, air; s.n = {}; c.each.append(s.draw); s.at = {}
    def of(s, f): return s.n.get(id(f), 0)
    def give(s, f, n=1):
        if f.hidden: return
        s.n[id(f)] = min(3, s.of(f) + n); f.tint = COAT[s.of(f)]; s.at[id(f)] = s.c.t; s.c.burst('dirt', f.x, f.y + 1, 7, 7, 1.5, lift=1, life=16, shape='flake', glow=True)
    def draw(s, sc, t):
        for f in s.c.foes:
            n = s.of(f)
            if f.hidden or not n: continue
            w = 1 if f.vx > .1 or f.dir == 'left' else -1; B = []; high = 17 if f.big else 12; grow = min(1, (t - s.at[id(f)] + 3) / 8)
            for i in range(n):
                x0 = (i - (n - 1) / 2) * 7
                for j in range(4): b = Blob(f.x + x0 + w * (j * 1.7) + math.sin(t * .2 + i * 2 - j * .8) * j * .5, f.y, f.lift + high + j * 3.4 * grow, 0, kind='fix'); b.rx = 3.3 - .45 * j; b.ry = 3.1 - .3 * j; b.k = 1.42 - .09 * j; B.append(b)
            wh, _ = mass(B, t, s.me.L, .6); sc.put(Cell(wh, True), 0, f.y - .4, lift=f.y - .4, shadow=False)
    def up(s, f, reach, jumps=99, hop=8):           # his coats go off; the blast throws its fire at the nearest who is dusted
        c, L, me = s.c, s.me.L, s.me; n = s.of(f)
        if not n or f.hidden: return
        s.n[id(f)] = 0; f.tint = None; x, y = f.x, f.y; w = 1 if x >= me.x else -1; near_ = sorted([o for o in c.foes if o is not f and not o.hidden and math.hypot(o.x - x, (o.y - y) * 1.5) < reach], key=lambda o: abs(o.x - x))
        for k in range(n if f.big else 1):
            s.air.bang(x + (k - (n - 1) / 2) * 9 * f.big, y + 1, 8 + 4 * f.big, (.62 + .17 * n) if not f.big else .8 + .1 * k); f.hit((1.8 if not f.big else 3) * w, up=2, stun=24, scrap=False); f.hp -= 3 if f.big else 9
            if f.big: c.jolt = 3; yield from wait(8)
        if f.hp <= 0: f.wreck(2., 12 if not f.big else 18, w * .5)
        go_ = [o for o in near_ if s.of(o)]
        for o in go_[:1 if L == 1 else 3]:
            if jumps: s.air.bang(x, y, 9, .5, n=4, way=math.degrees(math.atan2(o.y - y, o.x - x)))
        if L == 3: [(s.give(o, 2), o.hit(.8 * (1 if o.x > x else -1), up=1, stun=12, scrap=False)) for o in near_ if not s.of(o)]
        yield from wait(hop)
        if jumps: [c.go(s.up(o, reach, jumps - 1, hop)) for o in go_[:1 if L == 1 else 3]]
def set_b(L, *a, **k): c, me, air, F = scene(L, *a, **k); return c, me, air, F, Coats(c, me, air)
def dusts(me, air, K, reach=46):                    # the light: low, all in it get a coat
    c = me.c; hit_ = lambda: [K.give(f) for f in ahead(c, reach, 13)]; B = yield from spit(me, air, reach * .62, 13, low=True, coat=hit_)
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
    """held: an ember between his teeth; who he brushes is lit"""
    c = me.c; done = set(); trail = []; strip.press('heavy', stages); yield from me.play(Key(dict(UPS, grin=1), 8, how='both')); me.mane.hot = 1; x, y, u = me.at('jaws'); spark(c, x, y, u)
    def lick(sc, t):
        jx, jy, ju = me.at('jaws'); trail.append((jx, ju)); del trail[:-9]; B = []
        for i, (a, b_) in enumerate(trail): b = Blob(a, me.y, b_ + (len(trail) - i) * .5, 0, kind='fix'); b.rx = 1.6 + i * .42; b.ry = 1.4 + i * .3; b.T = t - 3 - (len(trail) - i) * 1.1; b.ex, b.dur = 1.1, 15; B.append(b)
        w, _ = mass(B, t, 3, .2); sc.put(Cell(w, True), 0, me.y + .7, lift=me.y + .7, shadow=False)
    c.each.append(lick); n = sum(max(abs(a), abs(b)) for a, b in way); d = 0
    for dx, dy in way:
        strip.stick((dx > 0) - (dx < 0), (dy > 3) - (dy < -3))
        for _ in me.go(dx, dy, run=True, hold=lambda m, i: {**m, 'head': (4, 3), 'hot': 2}):
            d += math.hypot(me.vx, me.vy); q = min(stages, int(d / n * stages) + 1); strip.LOG[-1][1:] != ('stage', q) and strip.stage(q)
            for f in near(c, me.x + 14 * me.f, me.y, 17, 17):
                if id(f) not in done and K.of(f): done.add(id(f)); c.go(K.up(f, reach + 6 * stages, 99)); c.stop = 1
            yield
    c.each.remove(lick); strip.stick(); strip.let('heavy'); yield from me.act('halt'); me.mane.hot = 0; me.calm = True
def b_rule(L):
    c, me, air, F, K = set_b(L, 42, 80, foes=((78, 82), (105, 78))); a, b = F
    def g():
        strip.say('a bite on a clean one: only a bite'); yield from enter(c, a, b); yield from bites(me, air, K); a.way = lambda: (80, 82); yield from me.stand(14); strip.say('dust on both: a coat, a plume'); yield from dusts(me, air, K, 76); yield from me.stand(6); strip.say('he lights the first. it lights the other'); yield from bites(me, air, K); yield from me.stand(24); yield from me.home(42, 80)
    return film(c, g())
def b_light(L):
    c, me, air, F, K = set_b(L, 70, 80, foes=((104, 82), (121, 76), (34, 84), (139, 82))[:2 + L - (L == 1)])
    def g():
        yield from enter(c, *F, n=32); strip.say('dust on them: a coat, a plume'); yield from dusts(me, air, K, 60); L > 1 and (yield from dusts(me, air, K, 60)); strip.say('held: he shakes, a coat for all around'); yield from shakes(me, air, K, 30 + 6 * L, 46 + 6 * L); yield from me.stand(6); strip.say(('red is ready: the first lights one more', 'red is ready: it goes through all of them', 'red is ready: who is clean gets dusted')[L - 1]); yield from bites(me, air, K, 44 if L < 3 else 52, 1 if L == 1 else 99); yield from me.stand(18)
        rest = [f for f in F if not f.hidden]
        if rest:
            f = min(rest, key=lambda f: abs(f.x - me.x)); f.x < me.x and (yield from me.turn('left')); strip.say('the one that is left'); f.way = lambda: (me.x + me.f * 34, me.y); f.speed = 1.4; yield from me.stand(14); K.of(f) or (yield from dusts(me, air, K)); yield from bites(me, air, K); yield from me.stand(16)
        yield from me.home(70, 80)
    return film(c, g())
def b_heavy(L):
    c, me, air, F, K = set_b(L, 40, 80, foes=((82, 82), (108, 76), (130, 84), (152, 78))[:1 + L])
    def g():
        yield from enter(c, *F, n=34); strip.say('he powders the row'); yield from dusts(me, air, K, 96); L > 1 and (yield from dusts(me, air, K, 120)); strip.say('a bite: only the first one is lit'); yield from bites(me, air, K, 40, 0 if L == 1 else 1 if L == 2 else 2); yield from me.stand(8); left = [f for f in F if not f.hidden]
        for i, f in enumerate(left): f.way = lambda i=i: (100 + 24 * i, 80); f.speed = 1
        for i, f in enumerate(F[:2]): f.hidden = False; f.stunned = 0; f.hp = 9; f.x = 216 + 20 * i; f.speed = 2.6; f.way = lambda i=i: (124 + 22 * (i + len(left) - 1), 78 + 5 * i)
        yield from me.stand(24); yield from dusts(me, air, K, 130); strip.say('held: an ember in his teeth, he runs'); yield from ember_run(me, air, K, [(24, 9), (48 + 12 * L, 0)], L); strip.say('who he brushed is lit'); yield from me.stand(14); yield from me.home(40, 80)
    return film(c, g())
def b_big(L):
    c, me, air, F, K = set_b(L, 44, 80, foes=((86, 82, 1), (124, 78))); z, a = F; z.hp = 9
    def g():
        yield from enter(c, z, a, n=36); strip.say('three coats on the big one'); yield from dusts(me, air, K, 50); yield from dusts(me, air, K, 90); strip.say('it strikes, he keeps on'); c.go(smack(z, me, 1.4)); yield from me.stand(8); yield from dusts(me, air, K, 50); yield from me.stand(6); strip.say('it goes up three times on the spot'); yield from bites(me, air, K, 60); yield from me.stand(40); yield from me.home(44, 80)
    return film(c, g())
def b_fight(L):
    c, me, air, F, K = set_b(L, 90, 80, foes=((124, 78), (141, 84), (52, 82), (34, 76), (150, 80, 1), (60, 84))); z, l = F[4], F[5]; z.hp = 9
    for f in (z, l): f.x = 270
    def g():
        yield from enter(c, *F[:4], n=36); strip.say('they are on both sides'); c.go(smack(F[0], me)); yield from me.stand(9); strip.say('he shakes it over all of them'); yield from shakes(me, air, K, 40, 62); strip.say('lights one'); yield from bites(me, air, K, 40); z.speed = 1.7; z.way = lambda: (150, 80); yield from me.turn('left'); l.x = -20; l.speed = 1.2; l.way = lambda: (26, 78); strip.say('and the other side'); yield from bites(me, air, K, 40); strip.stick(-1); yield from me.turn('right'); strip.stick()
        strip.say('the big one: he dusts it'); yield from dusts(me, air, K, 74); yield from dusts(me, air, K, 74); yield from dusts(me, air, K, 74); strip.say('held: with the ember round it'); yield from ember_run(me, air, K, [(24, 9), (46, 0)], 3); yield from me.stand(16); yield from me.home(90, 80)
    return film(c, g(), n=420)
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
        if b.kind != 'line' and not f.big or f.hp <= 0: f.wreck(2.1, 13 if not f.big else 18, w * .5)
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
def scrapes(me, air, W_, n=4):
    """held: claw after claw he rakes one great heap together before him"""
    c = me.c; strip.press('light'); far = 40; W_.on = False; W_.heap(me.x + far * me.f, me.y, 5); W_.on = False; h = air.B[-1]
    for i in range(n):
        a = 'fn' if i % 2 == 0 else 'ff'; yield from me.play(Key({a: (11, 6), 'chest': (3, 2), 'head': (3, 5), 'wing': .3}, 4, how='both'), Key({a: (13, 0), 'chest': (4, 4), 'head': (4, 7)}, 2)); c.gouge(me.x + 24 * me.f, me.y + 1 + i % 2, 0, 12); c.burst('dirt', me.x + 24 * me.f, me.y, 2, 9, 2.4, 0 if me.f > 0 else 180, 50, lift=1.3, life=18, shape='chip', glow=True); h.r += 2.6; h.up = h.r * .35; h.h0 = h.r * .66; yield from me.play(Key({a: (0, 1), 'chest': (-1, 2), 'head': (1, 4)}, 4))
    strip.let('light'); W_.heaps[-1] = (h.x, h.y, h.r); W_.P.append((h.x, h.y)); W_.on = True; yield from me.settle(5)
def strikes(me, W_, stages=0):
    """a claw in the ground at his own feet; held: he blows on the fire, it runs faster and stands higher"""
    c = me.c; f = me.f; strip.press('heavy', stages) if stages else strip.tap('heavy'); yield from me.play(Key(dict(chest=(-3, -2), head=(-3, -4), fn=(7, 11), wing=.5, mane=.4, hot=1), 8, how='both'), Key(dict(chest=(3, 4), head=(5, 7), fn=(9, 0), wing=-.2, hot=2), 2, 0, 'line')); q = W_.P[-1] if W_.P else (me.x, me.y)
    for i in range(6): W_.air.add(lerp(q[0], me.x + 13 * f, i / 5), me.y + 1, .5, 3, 1.7, kind='line', life=250, k=1.35)
    W_.P.append((me.x + 13 * f, me.y + 1)); spark(c, me.x + 14 * f, me.y, 3, 1.1); c.gouge(me.x + 15 * f, me.y + 1, 0, 10); c.stop = 2
    if not stages: return W_.light(4.6, 1.)
    me.mane.hot = 1
    for i in range(stages):
        for j in range(10):
            me.m = {**me.m, 'head': (6 + math.sin(j * .7), 9), 'chest': (3 - 2 * math.sin(j / 9 * math.pi), 5), 'grin': 1, 'mane': .3 + .3 * i + .2 * math.sin(j), 'wing': .2 + .2 * i}; x, y, u = me.at('jaws'); a = random.uniform(-.5, .5); c.bit(x, me.y + 1, max(2, u), me.f * 1.2 + a, a * .4, -.5, 0, 10, 'sorw', streak=5); j % 3 == 0 and c.rise_('ember', me.x + 14 * f, me.y, 3, 1 + i, 4, 1.1, 16); j == 9 and strip.stage(i + 1); yield
    strip.let('heavy'); spark(c, me.x + 14 * f, me.y, 3, 1.4); me.mane.hot = 0; return W_.light(6.5 + 2 * stages, 1 + .8 * stages)
def watches(me, T, more=20): yield from me.play(Key(dict(chest=(-1, 0), head=(-1, -2), wing=.35, hot=1.5), 6, how='both'), Key(me.rest, 7, how='both')); me.calm = True; yield from me.stand(max(0, round(T - me.c.t)) + more)
def way_(me, W_, *D):
    for dx, dy in D: strip.stick((dx > 2) - (dx < -2), (dy > 2) - (dy < -2)); yield from me.go(dx, dy)
    strip.stick()
def fills(c, me, air, W_, T, on_=None):             # 3: the line is closed: what is inside goes up whole, from its rim to its middle
    P = W_.ring; mx, my = sum(p[0] for p in P) / len(P), sum(p[1] for p in P) / len(P); yield from wait(max(0, round(T - c.t) - 4)); c.flash = 1; c.jolt = 6; fid = 5000 + c.t; me.tint = BLACK
    for i in range(16):
        a = i / 16 * math.tau * 3; k = 1 - i / 16; q = min(P, key=lambda p: abs(math.atan2((p[1] - my) * 2.2, p[0] - mx) - ((a + math.pi) % math.tau - math.pi))); air.bang(lerp(mx, q[0], k * .75), lerp(my, q[1], k * .7), 8, .95 + .6 * (1 - k), n=2, dur=22, fire=fid, t=c.t + i * .35)
    yield from wait(24); me.tint = None
def c_rule(L):
    c, me, air, F, W_ = set_c(L, 58, 80, foes=((110, 80),)); a, = F
    def g():
        strip.say('a claw without a heap: a spark, nothing'); T = yield from strikes(me, W_); yield from watches(me, T, 2); air.B.clear(); strip.say('a heap. from there it trickles off him'); yield from heaps(me, air, W_, 34); yield from me.turn('left'); yield from way_(me, W_, (-24, 0)); a.x = 216; a.speed = 1.6; a.way = lambda: (100, 82); yield from me.turn('right'); yield from me.stand(30); strip.say('the fire goes back the way he came'); T = yield from strikes(me, W_); yield from watches(me, T, 22); yield from me.home(58, 80)
    a.x = 300; return film(c, g())
def c_light(L):
    c, me, air, F, W_ = set_c(L, 60, 72, foes=((112, 78), (129, 84), (146, 76), (95, 86))[:1 + L])
    def g():
        for f in F: f.x += 110
        aim = [f.x - 110 for f in F]
        for f, x in zip(F, aim): f.speed = .85; f.way = lambda f=f, x=x: (x, f.y)
        strip.say(('a heap, and the line from it', 'a heap, a second, a third on his way', 'he draws a line round the place')[L - 1]); yield from heaps(me, air, W_, 36)
        if L == 1: yield from me.turn('left'); yield from way_(me, W_, (-16, 6)); yield from me.turn('right'); yield from me.stand(62)
        if L == 2: yield from way_(me, W_, (20, 12)); yield from heaps(me, air, W_, 38); yield from me.turn('left'); yield from way_(me, W_, (-34, 6)); yield from me.turn('right'); yield from heaps(me, air, W_, 26)
        if L == 3: W_.ring = [(98, 72), (150, 70), (160, 82), (140, 93), (92, 93), (76, 84)]; yield from way_(me, W_, (38, -4), (52, 2), (12, 14), (-24, 9), (-50, 0), (-20, -8), (6, -10), (14, -3)); W_.P.append((98, 73)); me.dir = 'right'; me.cell()
        strip.say(('one strike: it runs home and bursts', 'one strike: heap after heap', 'closed: all that is inside goes up')[L - 1]); T = yield from strikes(me, W_); L == 3 and c.go(fills(c, me, air, W_, T)); yield from watches(me, T, 26); yield from me.home(60, 72)
        for f in F: f.hidden or setattr(f, 'way', None)
        strip.say('held: he rakes one great heap together'); yield from scrapes(me, air, W_, 3 + L); yield from way_(me, W_, (-14, 0)); z = Foe(c, 216, 74); z.speed = 1.9; z.way = lambda: (104, 74); me.dir = 'right'; me.cell(); yield from me.stand(18); T = yield from strikes(me, W_); yield from watches(me, T, 20); yield from me.home(60, 72)
    return film(c, g(), n=400)
def c_heavy(L):
    c, me, air, F, W_ = set_c(L, 58, 74, foes=((106, 76), (126, 84), (146, 78), (164, 86))[:1 + L])
    def g():
        for f in F: h = f.x; f.x += 120; f.speed = .95; f.way = lambda f=f, h=h: (h, f.y)
        strip.say('heaps, and the way between them'); yield from heaps(me, air, W_, 38); L > 1 and (yield from heaps(me, air, W_, 62)); L > 2 and (yield from heaps(me, air, W_, 92)); yield from me.turn('left'); yield from way_(me, W_, (-20, 6)); yield from me.turn('right'); yield from me.stand((62, 22, 8)[L - 1])
        strip.say('held: he blows on the spark'); T = yield from strikes(me, W_, L); strip.say(('it runs faster and stands higher', 'it cuts through who stands on the line', 'a wall of fire runs his way back')[L - 1]); yield from watches(me, T, 30); yield from me.home(58, 74)
    return film(c, g())
def c_big(L):
    c, me, air, F, W_ = set_c(L, 60, 72, foes=((150, 80, 1),)); z = F[0]; z.hp = 6; z.x = 230; z.speed = .8; z.way = lambda: (106, 82)
    def g():
        strip.say('he leads the line past it, twice'); yield from heaps(me, air, W_, 40); yield from way_(me, W_, (26, -2)); yield from way_(me, W_, (44, 4), (6, 14)); yield from me.turn('left'); yield from way_(me, W_, (-60, 4)); yield from heaps(me, air, W_, -20, 11) if False else wait(1); W_.heap(me.x + 18, me.y, 9.5); c.burst('dirt', me.x + 18, me.y, 4, 8, 1.6, lift=1.2, life=16, shape='chip', glow=True); yield from way_(me, W_, (-20, -4)); yield from me.turn('right'); strip.say('one strike: both heaps, both its sides'); T = yield from strikes(me, W_, 2); yield from watches(me, T, 40); yield from me.home(60, 72)
    return film(c, g())
def c_fight(L):
    c, me, air, F, W_ = set_c(L, 60, 72, foes=((112, 80), (129, 76), (118, 88), (104, 72), (150, 82, 1))); z = F[4]; z.hp = 6
    def g():
        for f in F[:4]: h = f.x; f.x += 104; f.speed = .9; f.way = lambda f=f, h=h: (h, f.y)
        z.x = 250; strip.say('a heap before them'); yield from heaps(me, air, W_, 34); strip.say('he glides over them, the line with him'); strip.stick(1); yield from me.glide(); strip.stick(); strip.say('down, and back below them'); W_.ring = [(94, 72), (150, 70), (166, 80), (150, 94), (96, 94), (80, 84)]; yield from way_(me, W_, (4, 20), (-66, 2)); c.go(smack(F[2], me)); yield from way_(me, W_, (-22, -8), (6, -11), (10, -3)); W_.P.append((94, 73)); me.dir = 'right'; me.cell()
        strip.say('the line is closed'); T = yield from strikes(me, W_); c.go(fills(c, me, air, W_, T)); yield from watches(me, T, 26); z.x = 216; z.speed = 1.5; z.way = lambda: (124, 82); strip.say('a big one: heaps under its nose'); yield from heaps(me, air, W_, 40, 10); yield from heaps(me, air, W_, 56, 10); yield from me.turn('left'); yield from way_(me, W_, (-22, 4)); yield from me.turn('right'); strip.say('held: he blows it over there'); T = yield from strikes(me, W_, 3); yield from watches(me, T, 30); yield from me.home(60, 72)
    return film(c, g(), n=420)
SCENES = {n: globals()[n] for n in ['arms'] + [s + '_' + k for s in 'abc' for k in ('rule', 'light', 'heavy', 'big', 'fight')]}; LEVELS = {s + '_' + k: l for s in 'abc' for k, l in (('rule', (1,)), ('big', (2,)), ('fight', (3,)))}
