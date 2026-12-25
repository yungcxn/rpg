# stander.py: the standing Candelabra, b Burning Down (the user 2026-12-25): taller than he is, pushed by its shaft on three claws. Long candles are cool and reach far, short ones hot and close: light tips
# it over them, held he pushes on and fire runs ahead, heavy rams it down with all its heat, heavy held the wax flows back up. Burning lumps of wax fly off and stick. Flames: tallow.py
from scene import *
from rot import *
from zombie import line
H = {1: 33, 2: 40, 3: 46}; FOOT = {1: 7, 2: 9, 3: 10}; LEN = {1: 8, 2: 8, 3: 8}; WAXT = {1: 'sso', 2: 'Wsu', 3: 'nkk'}; IRON = {1: 'ouw', 2: 'wnk', 3: 'uwk'}; STACK = {1: 1, 2: 2, 3: 3}
COOL, HOT = {1: 'sou', 2: 'sow', 3: 'sor'}, {1: 'sor', 2: 'Wsr', 3: 'Wsr'}; LUMP = {1: 'so', 2: 'Wu', 3: 'nk'}
WICK = {1: ((-11, 21), (1, 31), (10, 27)), 2: ((-16, 25), (-8, 32), (0, 38), (9, 30), (15, 24)), 3: tuple((18 * math.cos(q * math.tau / 8 + .2), 34 + 6 * math.sin(q * math.tau / 8 + .2)) for q in range(8))}
class Stand(Act):
    """x, y the middle of its claws; tilt degrees, + ahead, over the claw on that side; left 0..1 of its candles; out: no flames"""
    def __init__(s, c, me):
        super().__init__(c, {}, 0, 0, 'right'); s.me, s.L = me, me.level; s.tilt = s.vt = 0; s.left = 1.0; s.out = False; s.gap = (0, 14, 16, 15)[s.L]; s.free = True; s.x, s.y = me.x + s.gap * me.f, me.y - 2; s.moved = 0; s.lastx = s.x; s.v = 0; s.grab = True; s.flare = 0; c.acts.append(s); c.stand = s
    @property
    def f(s): return s.me.f
    @property
    def hot(s): return 1 - s.left
    def pt(s, v, u):                                 # a place of it (v ahead of the shaft, u up it) -> px round its foot in the view
        a = math.radians(s.tilt); p = FOOT[s.L] * (1 if s.tilt >= 0 else -1); x, y = v - p, u; return s.f * (p + x * math.cos(a) + y * math.sin(a)), -(y * math.cos(a) - x * math.sin(a))
    def wicks(s): n = LEN[s.L] * s.left + 1.5; return [s.pt(v, u + n) for v, u in WICK[s.L]]
    def kick(s, v): s.vt += v
    def tick(s):
        c, m = s.c, s.me
        if s.grab: s.x += (m.x + s.gap * m.f - s.x) * (.75 if m.side_ == 'right' else .4); s.y += (m.y + (-2 if m.dir != 'up' else -4) - s.y) * .5
        s.v = s.x - s.lastx; s.lastx = s.x; s.moved += abs(s.v)
        if s.free: s.vt += -s.tilt * .16 - s.v * m.f * .5; s.vt *= .8; s.tilt += s.vt
        s.flare *= .85
        if abs(s.v) > .25:
            if s.moved - getattr(s, 'cut', -9) > 1.8: s.cut = s.moved; rut(c, s.x + FOOT[s.L] * (1 if int(s.moved) % 2 else -1), s.y + 1, s.L)
            if int(s.moved) % 5 == 0: c.burst('dirt', s.x + FOOT[s.L] * (1 if s.v > 0 else -1), s.y + 1, 0, 2, .7, 0 if s.v > 0 else 180, 60, lift=.7, shape='chip', rest=20, glow=False)
        if c.t % 23 == 7 and not s.out: x, y = s.wicks()[c.t % len(WICK[s.L])]; c.burst(LUMP[s.L], s.x + x, s.y, max(1, -y - 3), 1, .2, lift=.1, shape='chip', rest=30, life=22, bounce=0, streak=0)
    def draw(s, sc):
        L, t = s.L, s.c.t; I, W = IRON[L], WAXT[L]; back, px, top = {}, {}, {}; P = s.pt; ln = lambda g, a, b, w, T: line(g, P(*a), P(*b), w, T); F = FOOT[L]
        sc.flat(Cell({(x, y): 'g' for x in range(-F - 4, F + 5) for y in range(-3, 5) if (x / (F + 3)) ** 2 + ((y - .5) / 3.4) ** 2 <= 1}), s.x, s.y)
        if abs(s.tilt) > 20: e = P(0, H[L]); sc.flat(Cell({(round(e[0] * q / 40) + a, b): 'g' for q in range(41) for a in range(-2, 3) for b in range(-1, 3)}), s.x, s.y)
        hub = {1: 17, 2: 20, 3: 30}[L]
        for v, d in ((-F, 0), (F, 0), (1, -3)):      # claws: a bent leg, a paw of three nails
            ln(px, (0, 8), (v * .75, 4), 2.4, I); ln(px, (v * .75, 4), (v, d), 2.4, I); q = P(v, d); [px.__setitem__((round(q[0]) + a, round(q[1])), I[0] if a < 0 else I[1]) for a in (-2, 0, 2)]
        if L < 3: ln(px, (0, 5), (0, H[L] - 2), 2.6 if L == 1 else 3.2, I); [ln(px, (-2, u), (2, u), 1.6, I) for u in (11, hub, hub + 7)]
        else:                                        # a trunk of black wax, it runs into the grass as roots
            for i in range(-3, 4): ln(px, (i * 1.1, 2), (i * .55, 31 + (i * 5 % 4)), 1.8, 'wnk' if i * s.f < -1 else 'nk' if i % 2 else 'k')
            for i, v in enumerate((-13, -8, 6, 12)): r = P(0, 3); e = P(v, 0 if s.tilt < 20 else 2); [line(px, a, b, 2.2, 'nk') for a, b in zip(curve([r, ((r[0] + e[0]) / 2, (r[1] + e[1]) / 2 - 2), e], 3), curve([r, ((r[0] + e[0]) / 2, (r[1] + e[1]) / 2 - 2), e], 3)[1:])]
            for i in range(3): ln(px, (-3 + 3 * i, 8 + 7 * i), (-2.4 + 2.6 * i, 14 + 7 * i), 1, 'w')
        if L < 3:
            for v, u in WICK[L]:
                if not v: continue
                kink = 3 * math.sin(v * 1.7) if L == 2 else 0; q = [P(0, hub - 2 + (abs(v) < 9) * 5), P(v * .55, hub - 5 + kink + (abs(v) < 9) * 5), P(v, u - 5), P(v, u)]; k = curve(q, 5); [line(px, a, b, 2, I[:2]) for a, b in zip(k, k[1:])]
        else:
            for q in range(24): a, b = (tuple((18 * math.cos(z * math.tau / 24), 34 + 6 * math.sin(z * math.tau / 24))) for z in (q, q + 1)); ln(back if q < 12 else px, a, b, 2.4, 'uwk')
            for v, u in ((-17, 33), (17, 33), (4, 28)):    # chains to its crown
                a, b = P(0, H[L] + 3), P(v, u); n = round(math.dist(a, b)); [top.__setitem__((round(lerp(a[0], b[0], i / n)), round(lerp(a[1], b[1], i / n) + 2 * math.sin(i / n * math.pi))), 'u' if i // 2 % 2 else 'k') for i in range(n)]
            ln(px, (0, 30), (0, H[L] + 3), 2.4, I)
        n = LEN[L] * s.left + 1.5; w = {1: 4.4, 2: 3.2, 3: 3.4}[L]; order = sorted(WICK[L], key=lambda q: -q[1])
        for i, (v, u) in enumerate(order):
            g = back if L == 3 and u > 34 else px; ln(g, (v, u), (v, u + n), w, W); ln(g, (v - w / 2 - .6, u), (v + w / 2 + .6, u), 1.8, I)
            if L == 2:                               # curtains of wax down to the grass; they swing after it
                for o in (-1.6, 0, 1.8):
                    l = (u - 1) * (.18 + .78 * noise2(int(v * 3 + o * 5), 4) ** 1.3); a = P(v + o, u); sw = -s.v * 1.5 - s.vt * .25 * s.f; m = max(1, round(l)); [g.__setitem__((round(a[0] + sw * (j / m) ** 2 * 3 + .9 * math.sin(j * .35 + v + o)), round(a[1] + j)), 'W' if o < 0 and j < m * .7 else 's' if j < m - 2 else 'u') for j in range(m) if a[1] + j < 1]
            elif L == 1:
                a = P(v + 1.5, u); [g.__setitem__((round(a[0]), round(a[1] + j)), 's' if j < 4 else 'o') for j in range(2 + int(5 * noise2(int(v), 6)))]
        z = 0 if s.tilt < 40 else .5; lx, ly = round(s.x), s.y
        if back: sc.put(Cell(ink(back), True), lx, ly, shadow=False, z=z - .1)
        if L == 1: px = {(a, b): 'w' if noise2(a // 2, b // 2, 7) > .84 else 'u' if v == 'o' and noise2(a, b // 2, 9) > .5 else v for (a, b), v in px.items()}      # eaten by rust
        sc.put(Cell(ink(px), True), lx, ly, shadow=False, z=z)
        if top: sc.put(Cell(ink(top), True), lx, ly, shadow=False, z=z + .05)
        if s.out: return
        for i, (x, y) in enumerate(s.wicks()):
            h = s.hot + s.flare; sc.put(Cell(ink(flame((7 if L < 3 else 6.5) * (1 + 1.1 * h), 1.9 * (1 + .55 * h), max(-.6, min(.6, -s.v * .16 - s.vt * .03 * s.f)), t + i * 4, (HOT if h > .5 else COOL)[L], i)), True), lx + round(x), ly, lift=-y + 1, shadow=False, z=z + (.1 if L < 3 or math.sin(i * math.tau / 8 + .2) < 0 else -.15))
        if t % 5 == 0 and s.hot > .4: x, y = s.wicks()[t % len(WICK[L])]; s.c.rise_('ember', s.x + x, s.y, -y + 6, 1, 1, 1, 18, shape='flake')
def crust(c, x, y, L): q = Cell(ink({(a, b): LUMP[L][1] if b else LUMP[L][0] for a in range(-2, 3) for b in range(2) if abs(a) < 2 + b})); fx(c, 20, lambda k, sc: sc.flat(q, x, y))
def clump(c, L, x, y, up, f=None, vx=1.5, vy=0):      # a lump of burning wax: flies, sticks to a foe or lies in the grass, eats a while, falls off as a cold crust
    st = dict(x=x, y=y, up=up, vu=1.8, t=0, on=None); seed = random.randrange(40); off = (random.uniform(-6, 6), random.uniform(3, 13)); n = 8; x0, y0, u0 = x, y, up; t0 = c.t; life = 46 + 14 * L
    def d(sc, t):
        k = t - t0
        if k > life + n: return
        if k <= n:                                   # drawn on its way, to who it was flung at or a little ahead
            q = k / n; tx, ty, tu = (f.x + off[0], f.y + 1, off[1] + f.lift) if f and not f.hidden else (x0 + vx * 14, y0 + vy * 14, 0); X, Y, U = lerp(x0, tx, q), lerp(y0, ty, q), lerp(u0, tu, q) + 9 * math.sin(q * math.pi)
            if k == n and f and not f.hidden: st['on'] = f; f.flash = 1; c.gob_(X, Y, U, L)
            st.update(x=X, y=Y, up=U)
        elif st['on']:
            g = st['on']; X, Y, U = g.x + off[0], g.y + 1, off[1] + g.lift
            if g.hidden: st['on'] = None; st['up'] = U; X, Y = st['x'], st['y']
            else:
                st.update(x=X, y=Y, up=U)
                if (k - n) % 16 == 15: g.flash = 1; c.burst('ember', X, Y, U, 3, 1.1, lift=1, life=12)
        else: X, Y, U = st['x'], st['y'], max(0, st['up'] - 2); st['up'] = U
        if k == life + n: crust(c, X, Y, L); c.burst(LUMP[L], X, Y, U, 3, .8, lift=.8, shape='chip', rest=20, streak=0); return
        r = 2.3 + .4 * L; px = {(a, b): LUMP[L][0] if a + b < 0 else LUMP[L][1] for a in range(-4, 5) for b in range(-3, 4) if math.hypot(a, b * 1.25) < r + (noise2(a, b, seed) - .5)}; px[1, round(r)] = LUMP[L][1]; s = 1 if k < life * .7 else max(.3, 1 - (k - life * .7) / (life * .4))
        sc.put(Cell(ink(flame(9 * s, 2.3 * s ** .5, -.1, t + seed, HOT[L], seed)), True), X, Y + .2, lift=U + 1, shadow=False, z=5.4); sc.put(Cell(ink(px), True), X, Y + .2, lift=U, shadow=False, z=5.5)
    c.each.append(d)
class Hall(Stage):
    def puff(s, x, y, up, r, ramp='ouwk', life=26, **k): super().puff(x, y, up, r * .8, {'sybn': 'uwnk', 'ybnk': 'wnkk'}.get(ramp, ramp), round(life * .8), **k)      # soot, not steam
    def gob_(s, x, y, up, L): s.burst(LUMP[L], x, y, up, 4, 1.2, lift=1, shape='chip', rest=22, life=18, bounce=0, streak=0)
PUSH = P(sink=1, lean=.3, tilt=6, near=(10, -10), far=(10, -13)); REST = lambda L: P(sink=.5, lean=.1, near=(9, -10), far=(9, -13))
def begin(L, x=44, y=64): c = Hall(); me = Zombie(c, x, y, L); me.rest = me.p = REST(L); return c, me, Stand(c, me)
def crab(c, x, y, way=None, speed=.6): f = Foe(c, x, y, dir='left' if x > c.me.x else 'right'); f.way = way; f.speed = speed; return f
def flung(s, n, foes):                                # each blow throws lumps off: first to who stands before it, the rest into the grass
    W = s.wicks()
    for i in range(n): x, y = W[(i * 2 + 1) % len(W)]; f = foes[i % len(foes)] if foes else None; clump(s.c, s.L, s.x + x, s.y, max(2, -y), f, s.f * random.uniform(.8, 2.4), random.uniform(-.6, .7))
def tip_(me, s, to, n, how='into'):
    s.free = False; a = s.tilt
    for i in range(n): s.tilt = lerp(a, to, EASE[how]((i + 1) / n)); yield
def under(me, s, deg, wide=11):                       # who its lit arms come down on
    a = math.radians(deg); far = FOOT[s.L] + (H[s.L] + 8) * math.sin(a); return [f for f in me.c.foes if not f.hidden and -4 < (f.x - s.x) * me.f < far + 8 and abs(f.y - me.y) < wide]
def shove(me, s, hard=1.0):                           # light: a push at the shaft, it goes over on them, hangs, rights itself
    c, L = me.c, me.level; keys.tap('light'); back = P(sink=1, lean=-.14, head=(-1, 0), tilt=-6, near=(7, -9), far=(8, -12), feet=((-4, 0), (3, 0))); into = P(sink=2, lean=.42, head=(1, 1), tilt=12, near=(11, -10), far=(11, -13), feet=((-6, 0), (5, 0)))
    c.go(tip_(me, s, -13, 7, 'out')); yield from me.play(Key(back, 7, -2)); deg = 50 + 4 * L; c.go(tip_(me, s, deg, 5, 'into')); yield from me.play(Key(into, 5, 8, 'into')); hit = under(me, s, deg); s.flare = .8; c.jolt = max(c.jolt, 2 + L)
    for f in hit: f.hit((1.4 + s.hot) * me.f, up=1.2 * (not f.big), stun=20); burn(c, f, STACK[L], HOT[L])
    flung(s, L + (s.hot > .4), hit); s.left = max(.12, s.left - .3); e = s.pt(0, H[L]); c.lit(s.x + e[0], me.y, 22 + 5 * L)
    yield from me.play(Key(into, 4)); s.free = True; s.vt = -7; yield from me.play(Key(me.rest, 10, -2, 'both')); me.calm = True
def onward(me, s, dx):                                # light held: he pushes on, it leans ahead, 1 2 3 fires run before it
    c, L = me.c, me.level; keys.press('light'); keys.stick(me.f); s.free = False; c.go(tip_(me, s, 26, 8, 'both')); seen = {}
    def run(o, n):
        x, y = s.x + me.f * (FOOT[L] + 8), me.y + 2 + o
        for i in range(n):
            fireground(c, x + me.f * 13 * i + random.uniform(-3, 3), y + random.uniform(-3.4, 3.4), random.uniform(3.5, 6.5), 1 + (i % 3 == 1), 30 + 2 * L + 3 * (i % 3), HOT[L], hit=lambda f: seen.get(f) or (seen.update({f: 1}), f.hit(1.2 * me.f, stun=16), burn(c, f, STACK[L], HOT[L]))); yield from wait(3)
    for j in range(2):
        for o in ((0,), (-6, 6), (-10, 0, 10))[L - 1]: c.go(run(o, 6))
        yield from me.go(dx / 2, speed=1.1, hold=dict(near=(11, -10), far=(11, -13), lean=.38), turn=False); s.left = max(.12, s.left - .18); s.flare = .5
    keys.let('light'); keys.stick(); s.free = True; s.vt = -3; me.p = me.rest; me.calm = True; yield from wait(5)
def ram(me, s):                                       # heavy: down on them whole, all the heat at once; he hauls it up dark
    c, L = me.c, me.level; keys.tap('heavy'); h = max(.25, s.hot); back = P(sink=1, lean=-.35, head=(-1, 0), tilt=-12, near=(7, -11), far=(7, -14), feet=((-5, 0), (3, 0))); down = P(sink=4, lean=.7, head=(2, 2), tilt=22, near=(11, -4), far=(11, -7), feet=((-7, 0), (6, 0)))
    c.go(tip_(me, s, -24, 10, 'out')); yield from me.play(Key(back, 10, -4)); s.flare = 1; yield; yield; c.go(tip_(me, s, 84, 5, 'into')); yield from me.play(Key(down, 5, 9, 'into')); hit = under(me, s, 84, 13); x = s.x + me.f * (FOOT[L] + H[L] * .72); c.stop = 3; c.thud(x, me.y, .8 + .5 * h); c.lit(x, me.y, 40 + 24 * h, 5)
    c.bang(x, me.y + 1, .45 + .5 * h, 4) if h > .5 else c.burst('ember', x, me.y, 4, 14, 2.6, lift=2, life=20); flung(s, 3 + L, [f for f in c.foes if not f.hidden and abs(f.x - x) < 50]); fireground(c, x, me.y + 2, 12 + 12 * h + 2 * L, round(6 + 9 * h) + L, 54, HOT[L], hit=lambda f: burn(c, f, 1, HOT[L])); s.out = True
    for f in hit: burn(c, f, 3, HOT[L]); f.hit(2.2 * me.f, up=2.4, stun=30, size=1.5); h > .5 and not f.big and c.go(after(6, gone(f, me.f)))
    s.left = .1; yield from me.play(Key(down, 9)); c.go(tip_(me, s, 0, 13, 'both')); yield from me.play(Key(P(sink=2, lean=-.2, near=(8, -11), far=(8, -14), feet=((-5, 0), (3, 0))), 9, -5, 'both'), Key(me.rest, 6, 0, 'both')); s.free = True; me.calm = True
    for i in range(3): e = s.wicks()[i % len(WICK[L])]; c.puff(s.x + e[0], s.y, -e[1] + 3, 3.5, 'ybnk', 26, vu=.6, wait=i * 4)
def gone(f, way): f.hidden or f.wreck(1.7, 11, way); yield
def drawup(me, s, stages):                            # heavy held: what ran off comes back over the grass, up its legs; it is long again, and lit
    c, L = me.c, me.level; keys.press('heavy', stages); src = [(f.x, f.y + 1, f) for f in c.foes if not f.hidden][:4]; seed = random.randrange(30); src += [(s.x + math.cos(i * 2.4 + seed) * (30 + 6 * i), me.y + math.sin(i * 2.4 + seed) * (11 + 2 * i), None) for i in range(6)]; n = 26 + 4 * stages; A, B = LUMP[L]; a0 = s.left
    def run(k, sc):
        g = {}
        for m, (x, y, _) in enumerate(src):
            e = EASE['both'](max(0, min(1, (k - m % 4 * 2) / (n - 9)))); q0 = max(0, e * 1.7 - .8)
            if e >= 1: continue
            for i in range(50):
                q = lerp(q0, e, i / 49); X, Y = lerp(x, s.x, q), lerp(y, me.y + 1, q) + math.sin(q * 5 + m * 2) * 3 * (1 - q); w = 1.4 + 1.9 * i / 49; b = -w
                while b <= w: g[round(X), round(Y + b * .7)] = A if b < 0 else B; b += .5
        if 9 < k < n - 2:                            # and up the shaft
            for i in range(4): u = (k * 1.7 + i * 11) % (H[L] - 4); p, q = s.pt(3 * math.sin(u * .3 + i), u); sc.put(Cell(ink({(a, b): A if a + b < 0 else B for a in range(-2, 3) for b in range(-2, 4) if math.hypot(a, b * .8) < 2.1}), True), s.x + p, s.y, lift=-q, shadow=False, z=.3)
        if g: sc.flat(Cell({**{(a, b + 1): 'k' for a, b in g if (a, b + 1) not in g}, **g}, True), 0, 0)
    fx(c, n, run); H_ = P(sink=3, lean=.18, near=(10, -6), far=(10, -9), feet=((-5, 0), (4, 0))); c.go(me.play(Key(H_, 9, 0, 'both')))
    for i in range(n):
        q = EASE['both'](max(0, (i - 6) / (n - 7))); s.left = lerp(a0, 1, q); me.tremble = i % 2 if i > 8 else 0; i % (n // stages) == n // stages - 1 and keys.stage(min(stages, i * stages // n + 1))
        for x, y, f in src:
            if f and not f.hidden: f.stunned = max(f.stunned, 4); f.x += (.8 if not f.big else .2) * (1 if s.x > f.x else -1) * (abs(f.x - s.x) > 24)
        yield
    me.tremble = 0; keys.let('heavy'); s.out = False; s.flare = 1.4; c.lit(s.x, me.y, 34 + 6 * L, 5); s.kick(5); [f.hit(1.6 * (1 if f.x > s.x else -1), up=1.4, stun=18) for _, _, f in src if f and not f.hidden]; yield from me.play(Key(me.rest, 8, 0, 'both')); me.calm = True
def back_(me, x, n=14): yield from me.go(x - me.x, speed=1.8, turn=False, hold=dict(near=(9, -10), far=(9, -13))) if abs(x - me.x) > 3 else iter(()); me.p = me.rest; me.calm = True; keys.stick(); keys.say(); yield from me.stand(n)
def arms(L):
    c, me, s = begin(L, 70); h = dict(near=(9, -10), far=(9, -13))
    def go():
        yield from me.stand(24); yield from me.go(22, hold=h, speed=1.1); yield from me.stand(10); me.dir = 'left'; yield from me.stand(12); yield from me.go(-22, hold=h, speed=1.2); yield from me.stand(8); me.dir = 'down'; me.p = me.rest = P(near=(-4, -8), far=(5, -8)); s.gap = 0; yield from me.stand(18)
        me.dir = 'right'; me.rest = me.p = REST(L); s.gap = (0, 14, 16, 15)[L]; yield from me.stand(6); yield from me.go(-2, hold=h, turn=False) if False else iter(()); yield from me.stand(14)
    return c.film(go(), n=126)
def a_light(L):
    c, me, s = begin(L); F = [crab(c, 90, 60, lambda: (me.x + 40, 60)), crab(c, 114, 67, lambda: (me.x + 64, 67))]; G = [crab(c, 999, y, None, 1.8) for y in (64, 50, 78)[:max(2, L)]]
    def go():
        keys.say('light: a push, it goes over on them'); yield from enter(c, *F); yield from me.stand(8); yield from shove(me, s); yield from me.stand(6); keys.say('each blow burns it shorter, and hotter'); yield from shove(me, s); yield from me.stand(4); keys.say('wax flies off, sticks to them and burns on'); yield from me.stand(24); [f.hidden or f.wreck(1.4, way=1) for f in F]
        for i, f in enumerate(G): f.x = 200 + 6 * i; f.way = (124 + 14 * (i > 0), f.y)
        yield from me.stand(34); keys.say(f'light held: he pushes on, {L} fire' + ('s run' if L > 1 else ' runs') + ' ahead'); yield from me.stand(8); yield from onward(me, s, 18); yield from me.stand(18); [f.hidden or f.wreck(1.5, way=1) for f in G]; yield from me.stand(8); keys.say(); yield from back_(me, 44, 4); keys.say('heavy held: long again'); yield from drawup(me, s, L); keys.say()
    return film(c, go())
def b_heavy(L):
    c, me, s = begin(L); F = [crab(c, 96, 59, lambda: (me.x + 42, 59)), crab(c, 120, 66, lambda: (me.x + 66, 66))]; G = [crab(c, 999, 62, None, 2.2), crab(c, 999, 88, None, 1.6)]
    def go():
        keys.say('two blows, and it is burnt short'); yield from enter(c, *F); yield from me.stand(4); yield from shove(me, s); yield from shove(me, s); yield from me.stand(6); keys.say('heavy: rammed down, all its heat at once'); yield from me.stand(8); yield from ram(me, s); yield from me.stand(6); keys.say('now it is out, and he has no fire'); [f.hidden or f.wreck(1.5, way=1) for f in F]
        G[0].x, G[0].way, G[1].x, G[1].way = 200, (112, 62), -14, (16, 88); yield from me.stand(42); keys.say('heavy held: the wax comes back to it'); yield from drawup(me, s, L); keys.say('long again, and lit'); yield from me.stand(10); [f.hidden or f.wreck(1.4, way=1 if f.x > me.x else -1) for f in G]; yield from me.stand(12); yield from back_(me, 44, 2)
    return film(c, go())
def big(L):
    c, me, s = begin(L); b = Foe(c, 128, 64, True); b.way = lambda: (me.x + 42, 64); b.speed = .8
    def go():
        keys.say('too heavy to throw, but it burns as well'); yield from enter(c, b); yield from me.stand(20); yield from shove(me, s); b.vx = 0; me.struck(-1); yield from me.stand(5); keys.say('every lump on it eats by itself'); yield from shove(me, s); yield from me.stand(4); yield from shove(me, s); yield from me.stand(6); keys.say('heavy: the last hand of candle, on its head'); yield from ram(me, s); b.wreck(1.9, way=1); yield from me.stand(12); keys.say('heavy held: long again'); yield from drawup(me, s, 2); yield from back_(me, 44, 2)
    return film(c, go())
SCENES = dict(arms=arms, light=a_light, heavy=b_heavy, big=big); LEVELS = {'big': (2,)}
