# gallowshungry.py: the Gallows, c What Hangs There (plans/form-zombie.txt). The dead one is hungry: whoever it gets hold of it bites, and it stays wilder each time: that is the count, seen in how it thrashes.
# Light: swung into a foe, it clings and bites. Held: let down, it grabs around while he walks. Heavy: it drops, runs out on its rope, drags one back. Heavy held: hauled up with all it holds, let fall.
# 1 strangles: what it holds goes up with it. 2 her hair takes several. 3 leaps from foe to foe and winds its rope round them
from gallowsround import *
class Meal(Mob):
    """a foe with pieces bitten out of it: bites are holes in its own px, they stay"""
    def __init__(s, *a, **k): super().__init__(*a, **k); s.bites = []
    def cell(s):
        q = super().cell()
        if not s.bites: return q
        px = dict(q.px)
        for x, y, r in s.bites:
            x *= s.f
            for a in range(-6, 7):
                for b in range(-6, 7):
                    d = math.hypot(a, b) + .9 * abs(math.sin(math.atan2(b, a) * 4)); k = round(x) + a, round(y) + b      # the rim is scalloped: teeth
                    if k in px and d < r: del px[k]
                    elif k in px and d < r + 1: px[k] = 'k' if a + b < 2 else 'u'
        return Cell(px, q.glow)
def meal(c, x, y, way=None, speed=1.2, big=False, dir='left'): f = Meal(c, x, y, big, dir=dir); f.way = way; f.speed = speed; return f
def hull(fs, X, Y): return {(round(f.x) - X + x + e, round(f.y - f.lift) - Y + y) for f in fs for x, y in f.cell().px for e in (-1, 0, 1)}      # what is wound round them lies on them, never beside
class Maw:
    """what the hanged one has hold of. arms: the foe in its hands; locks: [foe, how far the hair has grown 0..1, seed]; tied: those its rope goes round; up: they hang with it and do not stand"""
    def __init__(s, me): s.me, s.c, s.W, s.L = me, me.c, me.ga.who, me.level; s.arms = None; s.locks = []; s.tied = []; s.up = False; s.count = 0; s.rake = False; s.T = []; s.at = None; me.maw = s; s.c.each.append(s.step)
    def all(s): return ([s.arms] if s.arms else []) + [q[0] for q in s.locks] + s.tied
    def take(s, f): s.arms = f; s.own(f)
    def own(s, f): f.held_ = True; f.vx = f.vy = f.vu = 0; f.spin = 0
    def lock(s, f): s.locks.append([f, 0.0, random.randrange(40)])
    def free(s):
        out = s.all(); s.arms = None; s.locks = []; s.tied = []; s.up = False; s.W.grab = None
        for f in out: f.held_ = False; f.sq = 1; f.shake = False; f.stunned = 26; f.lift = max(f.lift, .2); f.vu = 0
        return out
    def step(s, sc, t):
        me, c, W, L = s.me, s.c, s.W, s.L; w = me.f; n = s.count
        if n and not W.pin and not s.arms and W.grab is None and not W.hands:      # the count: fits, longer and closer together, at 3 it never rests; the rope and the post feel it
            on = t % (46, 28, 16)[n - 1] < (16, 18, 16)[n - 1]; W.wild += ((.5 + .2 * n) * on - W.wild) * .4
            if on and t % 5 == 0: W.push(random.choice((-1, 1)) * (.5 + .35 * n), random.uniform(-.4, .4), .3 * n)
            if on and n > 1 and t % 6 == 0: c.burst(('su', 'su', 'uw')[L - 1], *ga_view(me.ga.hook()), 1, .7, lift=.2, life=12, shape='flake', glow=False)
        x, y, z = W.mid(); neck = W.N[W.neck]
        if s.arms:
            f = s.arms; s.own(f); f.stunned = max(f.stunned, 12); W.look = w
            if s.up and not f.big: f.x += (x + 8 * w - f.x) * .6; f.y += (y * D - 1.5 - f.y) * .6; f.lift += (max(0, z - f.high * 1.1) - f.lift) * .6
            W.grab = (f.x - 3 * w, f.y / D + 2, f.lift + f.high + 2)
        if s.tied:
            for i, f in enumerate(s.tied):
                s.own(f); f.stunned = 12; a = i / len(s.tied) * math.tau + .6
                if s.up: f.x += (x + math.cos(a) * 9 - f.x) * .5; f.y += (y * D + math.sin(a) * 3 - 2 - f.y) * .5; f.lift += (max(0, z - 14 - 7 * (i % 2)) - f.lift) * .5
            q = s.tied; X = sum(f.x for f in q) / len(q); Y = max(f.y for f in q) + .5; up = sum(f.lift for f in q) / len(q); r = max(abs(f.x - X) for f in q) + 7; g = {}
            for j in range(3): h = 3 + j * 5; [g.__setitem__((i, round(-h + (i / r) ** 2 * -2 + i * .12 * (-1) ** j)), 'uuw'[i % 3]) for i in range(-round(r), round(r) + 1)]
            on_ = hull(q, round(X), round(Y - up)); sc.put(Cell({e: v for e, v in ink(g).items() if e in on_}, True), round(X), round(Y - up), shadow=False, z=1.5 + up)
        for i, q in enumerate(s.locks):
            f, k, seed = q; q[1] = min(1, k + .2)
            if q[1] >= 1:
                s.own(f); f.stunned = max(f.stunned, 12)
                if s.up and not f.big: a = (-1, 1, 0)[i % 3]; f.x += (x + a * 13 + 4 * w - f.x) * .4; f.y += (y * D - f.y) * .5; f.lift += (max(0, neck[2] - 17 - 5 * i - f.high) - f.lift) * .4
            s.hair(sc, f, q[1], seed, t)
        s.rakes(sc, t)
    def hair(s, sc, f, k, seed, t):                   # a lock as thick as a rope: strands that part and meet, wound tight round what it has
        X, Y = round(f.x), round(f.y); nx, ny = s.W.at(s.W.neck); a = nx - X, ny - 5 - Y; h = f.lift + f.high * (1 if not f.big else 1.5); b = 0, -h; d = math.dist(a, b) or 1; ux, uy = (b[0] - a[0]) / d, (b[1] - a[1]) / d; g = {}
        for j in range(4):
            o = (j - 1.5) * 1.5; n = max(4, round(d * 1.6 * k))
            for i in range(n):
                q = i / max(1, round(d * 1.6)); m = math.sin(q * math.pi); bow = (o * 1.3 + math.sin(q * 7 + t * .25 + seed + j) * 1.8 * (1.4 - k)) * m + (1 - k) * 6 * m * math.sin(seed); u, v = a[0] + ux * d * q - uy * bow, a[1] + uy * d * q + ux * bow + m * min(5, d * .1)
                for e in (0, 1): g[round(u), round(v) + e] = 'b' if j == 1 and (i // 3 + seed) % 4 == 0 and not e else 'n' if j % 3 else 'k'
        if k >= 1:
            r = f.w + 3; on_ = hull([f], X, Y)
            for j in range(2): y0 = -f.lift - f.high * (.45 + .75 * j) * (1.4 if f.big else 1); [g.update({q: 'n' if (i + j) % 6 else 'b' for e in ((0, 1) if abs(i) > r * .55 else (0,)) if (q := (i, round(y0 - (i / r) ** 2 * 2.5 + i * .2 * (-1) ** j) + e)) in on_}) for i in range(-round(r), round(r) + 1)]
        sc.put(Cell(ink(g), True), X, Y, shadow=False, z=1.7)
    def rakes(s, sc, t):                              # the smear of this set: fingers. four thin torn lines on the way the hands went
        W = s.W; a, b = W.at('hl'), W.at('hr'); s.T.append((t, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)) if s.rake else None); s.T = s.T[-6:]; tones = ('Wuw', 'uwn', 'euk')[s.L - 1]; g = {}
        for e in (1,):
            for i, (p, q) in enumerate(zip(s.T, s.T[1:])):
                if not p or not q: continue
                a, b = p[e], q[e]; d = math.dist(a, b)
                if d < 2.5: continue
                ux, uy = (b[0] - a[0]) / d, (b[1] - a[1]) / d; age = len(s.T) - 1 - i
                for j in (-1.5, -.5, .5, 1.5)[:4 - (s.L == 3)]:
                    if not abs(j) - .5 <= age - 1 <= (3, 4, 2, 3)[int(j + 1.5)]: continue
                    o = j * (2.6, 2.6, 1.9)[s.L - 1]; [g.__setitem__((round(a[0] + ux * m / 2 - uy * o), round(a[1] + uy * m / 2 + ux * o)), tones[min(2, (age - 1) // 2)]) for m in range(round(d * 2) + 1)]
        if g: X, Y = round(W.N['hip'][0]), round(max(s.me.y, W.mid()[1] * D)); sc.put(Cell(ink({(x - X, y - Y): v for (x, y), v in g.items()}), True), X, Y, shadow=False, z=3.5)
def pay(me, p, slack=1.06): W = me.ga.who; W.reel = max(.3, math.dist(me.ga.hook(), p) / (W.seg * W.n) * slack)      # as much rope as it takes to there
def on(me, f): L = me.level; return f.x - (5, 5, 2)[L - 1] * me.f, f.y / D + 2.5, f.lift + f.high * (1 if not f.big else 1.7) + (7, 7, 4)[L - 1]      # its neck when it sits on a foe
def leap(me, to_, n, high=0, how='both', each=None):  # its neck goes there in n frames, over a bow; hands first
    W = me.ga.who; a = W.N[W.neck][:]
    for i in range(n): b = to_() if callable(to_) else to_; q = EASE[how]((i + 1) / n); p = [lerp(a[e], b[e], q) for e in range(3)]; p[2] += high * math.sin(q * math.pi); W.pin = p; pay(me, p); each and each(i); yield
def bite(me, f, deep=1, keep=False):                  # head down into it, shut, and torn out backwards: the piece is gone and stays gone
    W, c, L, m = me.ga.who, me.c, me.level, me.maw; w = me.f; p = W.pin or None; n = m.count
    for i in range(2):
        if p: W.pin = [p[0] + 2.5 * w * (i + 1) / 2, p[1], p[2] - 2 * (i + 1)]
        yield
    r = (2.6, 3, 2.3)[L - 1] + .35 * n; k = len(f.bites); f.bites.append((((-3, 5, 0, -7, 8, 3)[k % 6]) * (1.3 if f.big else 1) * w * f.f, -f.high * ((1.25, 1.0, .6, .8, .5, 1.4)[k % 6]) * (1.5 if f.big else 1), r)); f.flash = 1; f.hits += deep; c.stop = 1 + (n > 1); c.jolt = max(c.jolt, 1 + n)
    c.burst('spark', f.x, f.y + 2, f.high + f.lift, 4 + 2 * n, 2.2, 180 if w > 0 else 0, 90, lift=1.8, life=13); c.burst('steel', f.x, f.y + 2, f.high + f.lift + 3, 2 + n, 1.8, 180 if w > 0 else 0, 80, lift=2.6, shape='shard', rest=20, streak=0, life=24)
    for i in range(3):
        if p: W.pin = [p[0] - (3, 4, 1)[i] * w, p[1], p[2] + (2, 3, 1)[i]]; pay(me, W.pin)
        if not f.big and not keep: f.x -= (1.2, .6, -.6)[i] * w
        f.lean = (.2, .12, 0)[i] * -w * (.5 if f.big else 1); yield
    if p: W.pin = p
def fed(me): me.maw.count = min(3, me.maw.count + 1)
def let(me, n=8, x=None):                             # off it, and back under the beam: the rope takes it home, it swings out by itself
    ga = me.ga; W = ga.who; a = W.N[W.neck][:]; r0 = W.reel; full = W.seg * W.n; W.hands = None; W.lead = 0
    for i in range(n): q = EASE['both']((i + 1) / n); h = ga.hook(); W.pin = [lerp(a[0], h[0], q), lerp(a[1], h[1], q), lerp(a[2], h[2] - full, q) + 3 * math.sin(q * math.pi)]; pay(me, W.pin, 1 + .06 * (1 - q)); yield
    W.pin = None; W.reel = 1; W.grab = None
def dead(me, f, limit=3, wait_=6, way=None): f.hits >= (99 if f.big else limit) and me.c.go(after(wait_, gone(f, way or me.f)))
def swing(me, f):                                     # the post goes back, then ahead, and the hanged one with open hands from below; the last bit it does by itself
    ga, W, m = me.ga, me.ga.who, me.maw; w = me.f; A = LV[me.level]['ang']; W.push(-1.3 * w, 0, 0)
    yield from to(me, P(sink=2, lean=-.24, head=(-1, 0), near=(3, -12), far=(0, -9), feet=((-4, 0), (4, 0))), 8, A + 18, 'both', -2); m.rake = True; W.wild = 1; W.push(2.6 * w, 0, .3); g = me.play(Key(P(sink=2.8, lean=.34, head=(1, 1), near=(9, -10), far=(6, -8), feet=((-6, 0), (5, 0))), 5, 5, 'into'))
    for i in range(5): next(g, None); ga.ang = lerp(A + 18, A - 14, EASE['into']((i + 1) / 5)); W.grab = (f.x, f.y / D + 1, f.high * 1.6) if f and i > 1 else None; W.push(.4 * w, 0, 0); yield
    next(g, None)
    if not f: W.push(2 * w, 0, .4); yield from wait(6); m.rake = False; W.wild = 0; return
    yield from leap(me, lambda: on(me, f), 4, 3, 'into'); m.take(f); m.rake = False; f.hit(1.2 * w, stun=20, size=.8); f.vx = 0; me.c.stop = 2; me.c.jolt = 3; me.c.dust(f.x + 6 * w, f.y, 5, w); W.wild = 0
def next_(me, f, r=46, but=()): q = [o for o in me.c.foes if o is not f and not o.hidden and o not in but and math.hypot(o.x - f.x, o.y - f.y) < r]; return min(q, key=lambda o: math.hypot(o.x - f.x, o.y - f.y)) if q else None
def light(me, f):
    ga, c, L, m = me.ga, me.c, me.level, me.maw; W = ga.who; A = LV[L]['ang']; w = me.f; keys.tap('light'); me.calm = False; yield from swing(me, f)
    if not f: yield from rest(me, 9); return
    if L == 1:                                        # it has it by the neck: up go both, its feet off the ground, and he shuts his hands
        yield from bite(me, f); W.pin = None; m.up = True; r0 = W.reel; g = me.play(Key(P(sink=2, lean=-.3, head=(-1, 0), near=(2, -13), far=(-1, -10), feet=((-6, 0), (5, 0))), 8, -5, 'out'))
        for i in range(8): next(g, None); q = EASE['out']((i + 1) / 8); ga.ang = lerp(A - 14, A + 12, q); W.reel = lerp(r0, .72, q); yield
        for i in range(1 + m.count):
            for e in range(6): f.sq = (1.12, 1.3, 1.38, 1.3, 1.15, 1.05)[e]; f.shake = e < 4; W.push(.5 * (-1) ** e, 0, 0); yield
            f.hits += 1; f.flash = 1; c.jolt = 2; c.burst('steel', f.x, f.y + 1, f.high + f.lift, 3, 1.5, lift=1.5, shape='shard', rest=18, streak=0, life=20)
        [q.hit(.8 * w, up=.5, stun=26, scrap=False) or dead(me, q, 3, 8) for q in m.free()]
    if L == 2:                                        # her hair goes on to the next and draws it in, against the first
        o = next_(me, f, 60); o and m.lock(o); yield from bite(me, f)
        if o:
            yield from wait(2); x0, y0 = o.x, o.y; s_ = 1 if o.x > f.x else -1; c.dust(o.x, o.y, 6, s_)
            for i in range(5): q = EASE['into']((i + 1) / 5); o.x = lerp(x0, f.x + 13 * s_, q); o.y = lerp(y0, f.y, q); o.lean = .25 * s_; yield
            o.lean = 0; c.stop = 2; c.jolt = 4; o.hits += 1; [c.burst('spark', (o.x + f.x) / 2, f.y + 2, 9, 9, 2.4, lift=1.5, life=14)]
        yield from bite(me, f); [q.hit((1.6 if q is f else 2.4) * w, (-.4, .5)[q is f], up=1.4, stun=26, scrap=False) or dead(me, q, 2, 9) for q in m.free()]
    if L == 3:                                        # it does not stay: from one to the next, a bite each, its rope behind it
        yield from bite(me, f, 2); seen = [f]
        while (o := next_(me, f, 60, seen)) and len(seen) < 3:
            [q.hit(-.6 * w, up=.6, stun=30, scrap=False) or dead(me, q, 2, 7) for q in m.free()]; m.rake = True; W.grab = (o.x, o.y / D, o.high); yield from leap(me, lambda: on(me, o), 6, 15); m.rake = False; m.take(o); c.dust(o.x, o.y, 5, w); o.stunned = 20; yield from bite(me, o, 2); seen.append(o); f = o
        [q.hit(.8 * w, up=.8, stun=30, scrap=False) or dead(me, q, 2, 8) for q in m.free()]
    fed(me); W.pin = W.pin and list(W.pin); c.go(let(me, 9)) if W.pin else setattr(W, 'grab', None); yield from rest(me, 12); W.reel = 1; W.wild = 0
def scuttle(me, goal, speed, near_=6, most=60, each=None):      # on its hands: one is set, the body is dragged after, the legs only trail; its nails tear the grass
    ga, c, L, m = me.ga, me.c, me.level, me.maw; W = ga.who; p = W.N[W.neck][:]; n = 0; step = (11, 11, 8)[L - 1]; walked = 0; W.pin = p[:]; W.hands = W.hands or {}; W.grab = None
    while n < most:
        g = goal(); d = math.hypot(g[0] - p[0], g[1] - p[1])
        if d <= near_: break
        ux, uy = (g[0] - p[0]) / d, (g[1] - p[1]) / d; q = (walked / step) % 1; v = min(d, speed * (.35 + 1.3 * math.sin(q * math.pi) ** 2)); p[0] += ux * v; p[1] += uy * v; p[2] += ((6.5, 6.5, 5)[L - 1] + 1.6 * math.sin(q * math.pi) - p[2]) * .5; walked += v
        k = int(walked / step); a, b = ('l', 'r') if k % 2 else ('r', 'l'); side = (-1 if a == 'l' else 1) * 3.4
        if n == 0 or k != getattr(W, 'k_', None): W.k_ = k; W.hands[a] = [p[0] + ux * step - uy * side, p[1] + uy * step + ux * side, .6]; W.hands.setdefault(b, W.hands[a]); n and c.burst('turf', p[0], p[1] * D + 1, 0, 3, 1.1, math.degrees(math.atan2(-uy, -ux)), 60, lift=1.1, shape='leaf', rest=16, glow=False); k % L == 0 and nails(c, W.hands[a], ux, uy, L)
        W.pin = p[:]; W.lead = min(1, W.lead + .34); W.N['hip'][2] = max(W.N['hip'][2], 3.2)
        if abs(ux) > .3: W.look = 1 if ux > 0 else -1
        pay(me, p, 1.12); n += 1; each and each(n); yield
def nails(c, at, ux, uy, L):                          # where a hand went in: four short furrows, gone after a while
    g = {}; m = math.hypot(ux, uy * D) or 1; a, b = ux / m, uy * D / m; seed = random.randrange(60)
    for j in range(4 - (L == 3)):                     # torn, no two alike: deep where the nail went in, a crumb here and there after it
        o = (j - 1.5) * 1.7 + (noise2(j, 1, seed) - .5) * 1.4; late = noise2(j, 2, seed) * 3; n = (6, 6, 4)[L - 1] * (.5 + noise2(j, 3, seed))
        for i in range(round(n)): x, y = round(-a * (i + late) - b * o + (noise2(i, j, seed) - .5) * 1.2 * abs(b)), round(-b * (i + late) + a * o + (noise2(i, j, seed) - .5) * 1.6 * abs(a)); (i < 2 or noise2(i, j + 9, seed) > .4) and g.__setitem__((x, y), 'w' if i < n * .5 else 'g')
    fx(c, 46, lambda k, sc: sc.flat(Cell({q: v for q, v in g.items() if noise2(*q, 3) > (k - 34) / 12}), at[0], at[1] * D))
def held(me, n, dx):                                  # light held: let down on the grass, it goes for whoever comes near its rope, and he walks on behind it
    ga, c, L, m = me.ga, me.c, me.level, me.maw; W = ga.who; A = LV[L]['ang']; w = me.f; keys.press('light'); keys.stick(w); me.calm = False; R = (40, 44, 54)[L - 1]; on_ = [True]; done = {}
    yield from to(me, P(sink=2.4, lean=.2, head=(1, 1), near=(8, -10), far=(5, -7), feet=((-5, 0), (4, 0))), 7, A - 14, 'both', reel=1.4); c.dust(W.mid()[0], me.y, 5, w); x0 = me.x; t0 = c.t
    def hunt():
        i = 0
        while on_[0]:
            h = ga.hook(); q = [f for f in c.foes if not f.hidden and not f.held_ and c.t - done.get(f, -99) > 16 and math.hypot(f.x - h[0], f.y / D - h[1]) < R and f.lift < 4]; f = min(q, key=lambda f: math.hypot(f.x - W.N[W.neck][0], f.y / D - W.N[W.neck][1])) if q else None
            if not f: i += 1; s_ = (-1) ** i; yield from scuttle(me, lambda: (ga.hook()[0] + 13 * w * s_, me.y / D + 8 * s_), (2.2, 2.4, 3.4)[L - 1], 4, 7); continue
            if L == 2 and (o := next_(me, f, 40)) and not o.held_ and o.lift < 4: m.lock(o)
            yield from scuttle(me, lambda: (f.x, f.y / D + 1), (3, 3.2, 5)[L - 1], 17, 16)
            if f.hidden: continue
            m.rake = True; W.hands = None; W.lead = 0; yield from leap(me, lambda: on(me, f), 3, 5, 'into'); m.rake = False; m.take(f); f.vx = 0; yield from bite(me, f, 1 + (L == 3)); L == 1 and (yield from bite(me, f))
            for q in m.free(): a = math.atan2(q.y - me.y, q.x - me.x - 26 * w); q.hit(1.8 * math.cos(a), .8 * math.sin(a), up=1.6, stun=24, spin=10 * w, scrap=False); done[q] = c.t; q.hits += L == 2; dead(me, q, 2, 9)
            W.N[W.neck][2] = min(W.N[W.neck][2], 12)
    H = hunt(); c.go(H)
    for i in range(n):
        s_ = i / 11 * math.tau; me.x += dx / n * (1 + .7 * math.sin(s_)); me.p = P(sink=2.4 + .5 * math.sin(s_), lean=.2 + .04 * math.sin(s_), head=(1, 1), near=(8, -10), far=(5, -7), feet=((-4 + 3 * math.cos(s_), 0), (3 - 3 * math.cos(s_), 0))); ga.ang = A - 14 + 1.5 * math.sin(s_); i % 11 == 0 and c.dust(me.x, me.y, 3, 1); yield
    on_[0] = False; keys.let('light'); keys.stick()
    while H in c.scripts: yield
    fed(me); c.go(let(me, 10)); yield from rest(me, 13); W.reel = 1
class Trail:
    """what is dragged tears the grass open: two rows of torn sods a foe, that close again"""
    def __init__(s, c, foes): s.c, s.px, s.on, s.F = c, {}, True, list(foes); s.last = {f: (f.x, f.y) for f in s.F}; c.each.append(s.step)
    def step(s, sc, t):
        for f in s.F if s.on else ():
            (x0, y0), s.last[f] = s.last[f], (f.x, f.y); n = max(1, round(abs(f.x - x0)))
            if abs(f.x - x0) < .4: continue
            for i in range(n + 1):
                x, y = round(lerp(x0, f.x, i / n)), lerp(y0, f.y, i / n)
                for o in (-1.6, 2.4):                 # sods, thrown up unevenly: a dark one, its lit edge, grass pressed flat round it
                    k = noise2(x, round(o * 9), 8); v = round(y + o + (noise2(x // 2, round(o * 5), 6) - .5) * 4.4)
                    if x % 2 or k > .72: continue
                    for a, b, tone in ((0, 0, 'w'), (1, 0, 'w' if k < .3 else 'g'), (0, 1, 'g'), (1, -1, 'u' if k < .2 else None), (-1, 0, 'g')): tone and (tone != 'g' or (x + a, v + b) not in s.px) and s.px.__setitem__((x + a, v + b), (tone, t))
        s.px = {q: v for q, v in s.px.items() if t - v[1] < 44 + 22 * noise2(q[0] // 2, q[1], 8)}
        if s.px: sc.flat(Cell({(x, y - 60): v for (x, y), (v, _) in s.px.items()}), 0, 60)
def fetch(me, far):                                   # heavy: it drops, runs out as far as the rope goes, and is hauled home with what it holds
    ga, c, L, m = me.ga, me.c, me.level, me.maw; W = ga.who; A = LV[L]['ang']; w = me.f; keys.tap('heavy'); me.calm = False
    yield from to(me, P(sink=0, lean=-.2, near=(3, -14), far=(0, -12), feet=((-4, 0), (4, 0))), 7, A + 12, 'both', -2, reel=.8); W.wild = 1; g = me.play(Key(P(sink=3.4, lean=.36, head=(1, 2), near=(9, -8), far=(6, -6), feet=((-6, 0), (5, 0))), 5, 4, 'into'))
    for i in range(5): next(g, None); ga.ang = lerp(A + 12, A - 18, EASE['into']((i + 1) / 5)); W.reel = 1 + i * .3; yield
    next(g, None); c.thud(W.mid()[0], me.y, .7); W.wild = 0; q = [f for f in c.foes if not f.hidden and 0 < (f.x - W.mid()[0]) * w and (f.x - me.x) * w < far and abs(f.y - me.y) < 14]; f = min(q, key=lambda f: abs(f.x - W.mid()[0])) if q else None
    yield from scuttle(me, (lambda: (f.x, f.y / D + 1)) if f else (lambda: (me.x + far * w, me.y / D)), (4, 4.4, 5.6)[L - 1], 20, 30)
    if f:
        m.rake = True; W.hands = None; W.lead = 0; W.grab = (f.x, f.y / D, f.high); yield from leap(me, lambda: on(me, f), 4, 9, 'into'); m.rake = False; m.take(f); f.hit(1.5 * w, stun=30); f.vx = 0; c.stop = 2; c.jolt = 4; yield from bite(me, f)
        if L == 2: [m.lock(o) for o in c.foes if o is not f and not o.hidden and math.hypot(o.x - f.x, o.y - f.y) < 44][:2]; yield from wait(6)
        if L == 3:
            seen = [f]
            while (o := next_(me, f, 50, seen)) and len(seen) < 3: m.tied.append(f); m.arms = None; m.rake = True; W.grab = (o.x, o.y / D, o.high); yield from leap(me, lambda: on(me, o), 6, 14); m.rake = False; m.take(o); yield from bite(me, o); seen.append(o); f = o
    H = m.all(); T = Trail(c, H); W.hands = None; W.lead = 0; W.N[W.neck][2] = max(4, W.N[W.neck][2]); off = {q: (q.x - W.N[W.neck][0], q.y - me.y) for q in H}; x0 = W.N[W.neck][0]; x1 = me.x + 34 * w
    for e in range(3):                                # hand over hand: three pulls, each a lurch of the whole lot
        g = me.play(Key(P(sink=3.4, lean=.3, head=(1, 1), near=(10, -9), far=(7, -7), feet=((-6, 0), (5, 0))), 3, 1, 'both'), Key(P(sink=3, lean=-.34, head=(-1, 0), near=(1, -12), far=(-2, -9), feet=((-7, 0), (5, 0))), 6, -1, 'out')); a, b = lerp(x0, x1, e / 3), lerp(x0, x1, (e + 1) / 3)
        for i in range(9):
            next(g, None); q = EASE['out'](max(0, i - 2) / 6); X = lerp(a, b, q); W.pin = [X, me.y / D + 2, 9 - 3 * math.sin(q * math.pi)]; pay(me, W.pin, 1.02); ga.ang = A - 18 + (14 + 4 * e) * (q if i > 2 else 1 - i / 3) * (1 if i > 2 or e else 0)
            for o in H: k = 1 - (e + q) / 3 * .55; o.x += (X + (abs(off[o][0]) * k + 7) * w * (1 if off[o][0] * w >= -6 else .8) - o.x) * .7; o.y += (me.y + off[o][1] * k - o.y) * .3; o.lean = -.22 * w * (3 <= i < 7)
            if i in (3, 5, 7) and H: o = H[i % len(H)]; c.burst('turf', o.x + 6 * w, o.y + 1, 0, 4, 1.5, 0 if w > 0 else 180, 60, lift=1.2, shape='leaf', rest=16, glow=False)
            yield
        c.jolt = 2
    T.on = False
    for o in H: o.lean = 0
    if H: yield from bite(me, H[0], 2); c.stop = 3; c.jolt = 6
    for i, o in enumerate(m.free()): o.hit(1.2 * w, up=1.2, stun=30, scrap=False); o.hits += 2; dead(me, o, 2, 2 + 3 * i)
    fed(me); c.go(let(me, 9)); yield from rest(me, 13); W.reel = 1; W.wild = 0
def drop(me, stages, G_):                             # heavy held: down among them, it takes 1, 2, 3; up they go notch by notch; let go
    ga, c, L, m = me.ga, me.c, me.level, me.maw; W = ga.who; A = LV[L]['ang']; w = me.f; keys.press('heavy', stages); me.calm = False; f = G_[0]
    yield from swing(me, f); yield from bite(me, f)
    if L == 2: [m.lock(o) for o in G_[1:]]; yield from wait(6)
    if L == 3:                                        # round them, twice, with its rope
        m.free(); [setattr(o, 'held_', True) or setattr(o, 'stunned', 60) for o in G_]; X = sum(o.x for o in G_) / 3; Y = sum(o.y for o in G_) / 3; m.rake = True; p0 = W.N[W.neck][:]; W.lead = 1
        for i in range(22):
            q = (i + 1) / 22; a = math.pi * 1.2 + q * math.tau * 2; r = lerp(27, 15, q); k = min(1, (i + 1) / 4); p = [X + math.cos(a) * r, Y / D + math.sin(a) * r * .8, 7 + 3 * abs(math.sin(a * 3))]; W.pin = [lerp(p0[e], p[e], k) for e in range(3)]; W.hands = {h: [p[0] - math.sin(a) * 9, p[1] + math.cos(a) * 8, 2 + 5 * ((i + (h == 'l') * 2) % 4 < 2)] for h in 'lr'}; W.look = 1 if -math.sin(a) > 0 else -1; pay(me, W.pin, 1.1)
            if i == 9: m.tied = list(G_)
            if i > 9: [setattr(o, 'x', o.x + (X + (o.x - X) * .5 - o.x) * .16) or setattr(o, 'y', o.y + (Y - o.y) * .08) for o in G_]
            i % 2 == 0 and c.burst('turf', p[0], p[1] * D + 1, 0, 2, 1, lift=1, shape='leaf', rest=14, glow=False); yield
        m.rake = False; W.hands = None; W.lead = 0; c.stop = 2; c.jolt = 4; [c.burst('spark', o.x, o.y, 9, 4, 2, lift=1.4, life=12) for o in G_]
    W.pin = None; m.up = True; r0 = W.reel; a0 = ga.ang
    for i in range(stages):                           # a notch a stage: he lets himself fall back on the post, it creaks
        q0, q1 = i / stages, (i + 1) / stages; g = me.play(Key(P(sink=1, lean=.06, near=(6, -13), far=(3, -10), feet=((-4, 0), (4, 0))), 4, 0, 'both'), Key(P(sink=3.6, lean=-.3 - .04 * i, head=(-1, 0), near=(2, -11 - i), far=(-1, -8 - i), feet=((-6, 0), (5, 0))), 7, -2, 'out'))
        for e in range(11): next(g, None); q = lerp(q0, q1, EASE['out'](max(0, e - 3) / 7)); ga.ang = lerp(a0, 92, q); W.reel = lerp(r0, (.6, .5, .4)[L - 1], q); W.wild = .5; W.push((-1) ** e * .3, 0, 0); yield
        o = m.all()[i % len(m.all())]; yield from bite(me, o, 1, True); keys.stage(i + 1); c.burst(('uw', 'su', 'wk')[L - 1], *ga_view(ga.hook()), 4, 1, lift=.6, life=16, shape='flake', glow=False)
    keys.let('heavy'); me.tremble = 1; yield from wait(3); me.tremble = 0; x1 = me.x + (46, 50, 52)[L - 1] * w; g = me.play(Key(P(sink=4, lean=.46, head=(1, 2), tilt=14, near=(9, -7), far=(7, -6), feet=((-6, 0), (6, 0))), 5, 6, 'into')); a = W.N[W.neck][:]; W.wild = 1; m.rake = True; H = m.all(); at = {o: (o.x - a[0], a[2] - o.lift) for o in H}; m.up = False
    for i in range(5):                                # all of it comes down on the one place
        next(g, None); q = ((i + 1) / 5) ** 2; ga.ang = lerp(92, A - 24, q); W.pin = [lerp(a[0], x1 - 6 * w, q), lerp(a[1], me.y / D + 2, q), lerp(a[2], 8, q) + 8 * math.sin(q * math.pi)]; pay(me, W.pin, 1.05)
        for o in H: o.x = W.pin[0] + lerp(at[o][0], 10 * w, q * .5); o.y += (me.y + 1 - o.y) * .4; o.lift = max(0, (W.pin[2] - at[o][1]) if i < 4 else 0)
        yield
    m.rake = False; X = x1; c.stop = 4; c.jolt = 7 + L; c.thud(X, me.y + 1, 1.2 + .3 * L); prints(c, X, me.y + 2, L)
    for i in range(4 + 2 * L): a = i / (4 + 2 * L) * math.tau; c.puff(X + math.cos(a) * 9, me.y + math.sin(a) * 4, 3, 3.4 + L * .6, ('uuwn', 'uwwn', 'uwnk')[L - 1], 20, vx=math.cos(a) * (1.1 + .25 * L), vy=math.sin(a) * .5, vu=.2)
    m.free(); [smash(o, w, 1.8 + .2 * L, 7) for o in H if not o.big]; [o.hit(1, stun=40, size=2) for o in H if o.big]
    for o in list(c.foes):
        d = math.hypot(o.x - X, (o.y - me.y) * 1.8)
        if not o.hidden and o not in H and d < 30 + 7 * L: v = 1 if o.x > X else -1; o.hit(2.4 * v, (o.y - me.y) * .06, up=2.2, spin=14 * v, stun=34, size=1.3); o.hits += 2; dead(me, o, 2, 12, v)
    if L == 2: lash(c, X, me.y + 1)
    m.count = 0; W.wild = 0; W.hands = {'l': [X - 8, me.y / D + 3, .5], 'r': [X + 7, me.y / D + 3, .5]}; yield from wait(12); W.hands = None; yield from to(me, P(sink=2, lean=.1, near=(7, -9), far=(4, -7), feet=((-5, 0), (4, 0))), 4, None, 'into'); c.go(let(me, 10)); yield from rest(me, 14); W.reel = 1
HAND = {1: ('...w..w....', '.w.w..w..w.', '.w.k..k..w.', '..kk.kk.k..', '..kkkkkkk..', 'w.kkkkkkk..', '.wkkkkkkw..', '...wkkkw...'), 3: ('.w.w..', '.k.k.w', 'w.kkk.', '..kkw.')}
def hand_(L, f=1, up=1):                              # a hand pressed in the ground, seen from above: fingers away from us, or toward us
    q = HAND[L]; w, h = len(q[0]) // 2, len(q) // 2; g = {((x - w) * f, (y - h) * up): v for y, r_ in enumerate(q) for x, v in enumerate(r_) if v != '.'}
    if L == 1: g.update({(x + e, y + d): 'u' for (x, y), v in list(g.items()) if v == 'k' for e, d in ((0, 1),) if (x + e, y + d) not in g})
    return g
def prints(c, x, y, L):                               # its mark. 1 two hands, driven in, and drawn back; 2 the hair burnt into the grass; 3 small hands that run outward from there, by themselves
    if L == 1:
        g = {}; [g.update(moved(hand_(1, s_), s_ * 12 + 2, 3 * (s_ > 0))) for s_ in (-1, 1)]; fx(c, 58, lambda k, sc: sc.flat(Cell({q: v for q, v in g.items() if soft(*q, 3) > (k - 40) / 18}), x, y))
    if L == 2:
        g = {}
        for i in range(11): a = i / 11 * math.tau + .3; r = 20 + 9 * noise2(i, 4); Q = curve([(0, 0), (math.cos(a) * r * .4, math.sin(a) * r * .2), (math.cos(a + .35) * r * .8, math.sin(a + .35) * r * .36), (math.cos(a + .2) * r, math.sin(a + .2) * r * .42)]); [g.__setitem__((round(u), round(v) + e), 'n' if e else 'k') for j, (u, v) in enumerate(Q) for e in ((0, 1) if j < len(Q) * .6 else (0,))]
        fx(c, 58, lambda k, sc: sc.flat(Cell({q: v for q, v in g.items() if math.hypot(q[0], q[1] * 2.3) < k * 9 and soft(*q, 3) > (k - 40) / 18}), x, y))
    if L == 3:
        for i in range(6):
            a = i / 6 * math.tau + .3
            for j in range(3): r = 13 + 11 * j; s_ = (-1) ** j; g = hand_(3, s_, -1 if math.sin(a) > 0 else 1); X, Y = x + math.cos(a) * r - math.sin(a) * 4 * s_, y + (math.sin(a) * r + math.cos(a) * 4 * s_) * .55; fx(c, 66 - 4 * j, lambda k, sc, g=g, X=X, Y=Y, j=j: sc.flat(Cell({q: v for q, v in g.items() if soft(*q, 3) > (k - 50 + 4 * j) / 16}), X, Y), 2 + 3 * j); c.go(after(2 + 3 * j, _puff(c, X, Y)))
def _puff(c, x, y): c.burst('turf', x, y, 0, 2, .7, lift=1.3, shape='leaf', rest=12, glow=False); yield
def lash(c, x, y):                                    # level 2: the hair whips up all round where she came down, and falls
    for i in range(7):
        a = i / 7 * math.tau + .4; r = 17 + 7 * noise2(i, 2)
        def d(k, sc, a=a, r=r, i=i):
            q = min(1, (k + 1) / 4); h = 17 * math.sin(min(1, k / 13) * math.pi); g = {}; Q = curve([(0, 0), (math.cos(a) * r * .5 * q, math.sin(a) * r * .22 * q - h), (math.cos(a) * r * q, math.sin(a) * r * .45 * q - h * .25), (math.cos(a + .3) * r * 1.25 * q, math.sin(a + .3) * r * .5 * q + 1)])
            for j, (u, v) in enumerate(Q): w = 1 + (j < len(Q) * .55) + (j < len(Q) * .25); [g.__setitem__((round(u), round(v) + e), 'b' if not e and j % 9 < 3 else 'n') for e in range(w)]
            sc.put(Cell(ink(g), True), x, y, shadow=False, z=math.sin(a) * 6)
        fx(c, 14, d)
def start(L, y=58): x = (54, 52, 46)[L - 1]; c, me, ga = ready(L, x, y); Maw(me); return c, me, ga, (x, y)
RUN = {1: 100, 2: 104, 3: 108}
def c(L):
    c, me, ga, X0 = start(L); m = me.maw; R = (58, 62, 60)[L - 1]; N = [meal(c, 194 + 24 * i, 60 + (0, -7, 9)[i], after_(me, R + (21, 21, 18)[L - 1] * i, (1, -6, 8)[i]), 2.4) for i in range(L)]
    def go():
        keys.say('light: it is hungry'); yield from me.stand(22); yield from light(me, N[0]); K = [meal(c, 186 + 20 * i, 59, after_(me, R + (21, 21, 18)[L - 1] * i, 1 + (0, -6, 8)[i]), 3) for i in range(1 + (L > 1))]; keys.say('and wilder with each one it gets'); yield from me.stand(20); yield from light(me, K[0])
        [meal(c, x, y, after_(me, dx, dy), s) for x, y, dx, dy, s in ((190, 52, 48, -5, 1.6), (198, 78, 40, 12, 1.5), (196, 40, 62, -9, 1.4), (220, 66, 60, 5, 1.6))[:1 + L]]; keys.say('light held: let down, it grabs around'); yield from me.stand(6); yield from held(me, 66, (12, 12, 10)[L - 1])
        m.count = 0; yield from home(me, *X0)
    return ended(c, go(), 320)
def c_run(L):
    c, me, ga, X0 = start(L); m = me.maw; F = [meal(c, 194 + 14 * i, 58 + (0, -8, 8)[i], (me.x + 92 + 14 * i, 59 + (0, -7, 7)[i]), 3) for i in range(L)]
    def go(): keys.say('heavy: it runs, and drags one back'); yield from me.stand(24); yield from fetch(me, RUN[L]); m.count = 0; yield from home(me, *X0)
    return ended(c, go(), 240)
def c_fall(L):
    c, me, ga, X0 = start(L, (62, 68, 74)[L - 1]); R = (56, 58, 62)[L - 1]; N = [meal(c, 192 + 18 * i, me.y + 2 + (0, -6, 9)[i], after_(me, R + (0, 19, 8)[i], 1 + (0, -6, 9)[i]), 2.6) for i in range(L)]
    def go():
        keys.say('heavy held: up with all it holds'); yield from me.stand(20); o = [meal(c, 190, me.y - 8, after_(me, 72, -6), 1.3), meal(c, 200, me.y + 14, after_(me, 64, 11), 1.3)][:1 + (L > 1)]; yield from drop(me, L, N); yield from home(me, *X0)
    return ended(c, go(), 260)
def c_big(L):                                         # too heavy to lift: she sits on its back, her hair has its arm, and what it strikes is itself
    c, me, ga, X0 = start(L); m = me.maw; f = meal(c, 194, 60, after_(me, 60, 2), 1.9, True)
    def go():
        keys.say('a big one: she climbs on its back'); yield from me.stand(26); f.way = None; keys.tap('light'); me.calm = False; yield from swing(me, f); W = ga.who; yield from bite(me, f); yield from leap(me, lambda: (f.x + 7 * -f.f, f.y / D + 2.5, 30), 8, 8); m.lock(f); yield from bite(me, f)
        for i in range(2):
            keys.tap('light'); keys.say('light: it strikes, her hair turns the blow')
            for e in range(7): f.lean = -.3 * f.f * EASE['out']((e + 1) / 7); W.pin = [f.x - 7 * f.f - 3 * f.f * (e + 1) / 7, f.y / D + 2.5, 30]; pay(me, W.pin); yield
            for e in range(3): f.lean = lerp(-.3, .34, (e + 1) / 3) * f.f; yield
            c.stop = 3; c.jolt = 5; f.flash = 2; f.hits += 2; c.burst('spark', f.x + 6 * f.f, f.y + 2, 14, 12, 2.8, lift=1.6, life=16); c.burst('steel', f.x + 6 * f.f, f.y + 2, 14, 6, 2, lift=2.4, shape='shard', rest=24, streak=0, life=26); yield from wait(4); f.lean = 0; W.pin = [f.x - 7 * f.f, f.y / D + 2.5, 30]; yield from bite(me, f)
        fed(me); fed(me); keys.say('heavy held: up, and down on its head'); keys.press('heavy', 2); m.free(); f.held_ = True; f.stunned = 60; a = W.N[W.neck][:]; A = LV[L]['ang']; g = me.play(Key(P(sink=3.4, lean=-.34, head=(-1, 0), near=(2, -13), far=(-1, -10), feet=((-6, 0), (5, 0))), 20, -3, 'both'))
        for i in range(20): next(g, None); q = EASE['both']((i + 1) / 20); ga.ang = lerp(A - 14, 88, q); h = ga.hook(); W.pin = [lerp(a[0], h[0], q), lerp(a[1], h[1], q), lerp(a[2], h[2] - 9, q)]; pay(me, W.pin); W.wild = 1; i in (9, 19) and keys.stage(1 + i // 10); f.stunned = 40; yield
        keys.let('heavy'); yield from wait(2); g = me.play(Key(P(sink=4, lean=.46, head=(1, 2), tilt=14, near=(9, -7), far=(7, -6), feet=((-6, 0), (6, 0))), 5, 6, 'into')); m.rake = True; a = W.N[W.neck][:]
        for i in range(5): next(g, None); q = ((i + 1) / 5) ** 2; ga.ang = lerp(88, A - 22, q); W.grab = (f.x, f.y / D + 1, 16); W.pin = [lerp(a[0], f.x - 4, q), lerp(a[1], f.y / D + 2.5, q), lerp(a[2], 24, q) + 10 * math.sin(q * math.pi)]; pay(me, W.pin); yield
        m.rake = False; c.stop = 5; c.jolt = 9; c.thud(f.x, f.y, 1.7); prints(c, f.x, f.y + 2, L); lash(c, f.x, f.y + 1); smash(f, 1, 2.2, 10); W.grab = None; m.count = 0; W.wild = 0; yield from wait(10); c.go(let(me, 10)); yield from rest(me, 14); W.reel = 1; yield from home(me, *X0)
    return ended(c, go(), 300)
SCENES = dict(c=c, c_run=c_run, c_fall=c_fall, c_big=c_big); LEVELS = dict(c_big=(2,))
