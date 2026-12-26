# boxjaw.py: the Box, b The Nails made anew (the user 2026-12-25): only the box fights. It stands behind him on its chain in all four directions; light: arms out of it strike at most n foes he
# looks at; heavy: takes the nearest small one in, the lid shuts on it again and again, thrown out stiff with fear; held: the jaw goes on, for stamina. An arm has one length: a forearm, an upper arm
# that slides out of the dark behind the lid as far as it is needed, an elbow that stands up; the one that reaches furthest leaves highest and lies behind the others, so none cross
from scene import *
import coffin as K
from coffin import SIZE, solid_, spin
N = {1: 2, 2: 3, 3: 4}; BITES = {1: 2, 2: 3, 3: 4}; FEAR = {1: 1, 2: 2, 3: 3}; REACH = {1: 58, 2: 72, 3: 88}
UPPER, FORE = {1: 38, 2: 42, 3: 48}, {1: 24, 2: 29, 3: 35}
SKIN = {1: ('euw', 'w', 's'), 2: ('uwn', 'n', 's'), 3: ('Wsu', 's', 'k')}      # lit to dark, the joint, the nails: dead flesh, rotted flesh off the bone, bare bone
GREY = dict(r='b', o='y', s='W', u='b', w='n')       # stiff with fear: every warm colour gone out of it
FACE = dict(right=(.42, .91, 0), down=(0, 1, 0), up=(.3, -.95, 0))
def wide(L): return SIZE[L][1]
class Limb:
    """one arm: tip in the view (x, y down), goes there in n frames; open_ 1 spread fingers, 0 a fist"""
    def __init__(s, b, n): s.b, s.n = b, n; s.tip = b.mouth(n); s.open_ = .6; s.out = False; s.job = None; s.last = []; s.bow = 0      # bow: -1 the elbow keeps to the left, 1 to the right, 0 up
    def to(s, x, y, n, how='snap', open_=None): s.job = (s.tip, (x, y), n, 0, how, s.open_, s.open_ if open_ is None else open_); s.out = True
    def back(s, n=8): s.job = (s.tip, None, n, 0, 'both', s.open_, .1)
    def step(s):
        s.last.append(s.tip); del s.last[:-4]
        if not s.job: return
        a, p, n, i, how, o0, o1 = s.job; i += 1; t = EASE[how](i / n); q = p or s.b.mouth(s.n); s.tip = (lerp(a[0], q[0], t), lerp(a[1], q[1], t)); s.open_ = lerp(o0, o1, t); s.job = (a, p, n, i, how, o0, o1) if i < n else None
        if i >= n and p is None: s.out = False
    def px(s):
        L = s.b.L; a = s.b.mouth(s.n); b = s.tip; d = math.dist(a, b); F, U = FORE[L], UPPER[L]; lit, jn, nail = SKIN[L]; g = {}
        if d < 3: return g
        v = min(F + U - .5, d * ((1.3, 1.2) if L == 1 else (1.22, 1.13, 1.07, 1.03))[s.n] + 1)
        if v <= F + 2: el = None
        else: p, q = joint(a, b, max(1.5, v - F), F, 1), joint(a, b, max(1.5, v - F), F, -1); el = min(p, q, key=lambda e: e[1] if not s.bow else -e[0] * s.bow)
        W = {1: 4.4, 2: 4.8, 3: 4.6}[L]
        def limb(p, q, part):                        # flesh swells and thins, is torn at its edge; bone is a shaft between two knobs, two of them below the elbow
            m = math.dist(p, q); n = max(1, round(m * 2)); ux, uy = (q[0] - p[0]) / (m or 1), (q[1] - p[1]) / (m or 1); nx, ny = (-uy, ux) if ux >= 0 else (uy, -ux); bow = min(2.2, m * .06) * (-1 if part else 1)
            def at(t, k): o = bow * math.sin(t * math.pi) + k; return round(lerp(p[0], q[0], t) + nx * o), round(lerp(p[1], q[1], t) + ny * o)
            for i in range(n + 1):
                t = i / n; along = round(i / 2)
                if L < 3:
                    w = W * ((.78 + .3 * math.sin(math.pi * min(1, t * 1.15))) if not part else (1.06 * math.sin(math.pi * (.28 + .5 * t)) ** 1.2 if t < .6 else lerp(.84, .5, (t - .6) / .4))); w += (soft(along * 1.7, 0, s.n + 5 * part) - .5) * (1.0 if L == 1 else 2.0); k = -w / 2
                    bare = L == 2 and soft(along * .7, 9, 3 + s.n + part) > .64      # here it is off the bone
                    while k <= w / 2:
                        c = lit[0] if k < -w * .2 else lit[1] if k < w * .24 else lit[2]
                        if L == 1 and noise2(along, round(k), s.n) > .93: c = 'w'
                        if bare: c = 's' if abs(k) < 1 else 'n' if k > 0 else lit[2]
                        g[at(t, k)] = c; k += .5
                else:
                    knob = max(0, 1 - min(t, 1 - t) * m / 3.2); sh = (((-1.5 - knob * .3, 1.0), (1.5 + knob * .3, 1.0)) if part and .1 < t < .92 else ((0, 1.7 + 2.6 * knob),))
                    if part and .1 < t < .92: g[at(t, 0)] = 'k'
                    for o, w in sh:
                        k = -w / 2
                        while k <= w / 2: g[at(t, o + k)] = 'W' if k < 0 or w <= 1 and o < 0 else 's' if w <= 1 or k < w * .3 else 'u'; k += .5
                    if noise2(along // 3, 4, s.n + part) > .74: g[at(t, 2.4)] = 'n'; g[at(t, 1.4)] = 'n'      # sinew that still hangs on it
        if el:
            limb(a, el, 0)
            if L == 1: [g.__setitem__(q, 'n' if (q[0] + q[1]) % 4 else 'w') for q in list(g) if math.dist(q, a) < 12 + 5 * noise2(q[0], 3)]      # what is left of a sleeve, torn
            if L == 2: [g.__setitem__(q, 'n') for q in list(g) if math.dist(q, a) < 5 + 7 * noise2(q[0], 3)]
        limb(el or a, b, 1)
        if el:                                       # the elbow is a bone under skin
            for x in range(-2, 3):
                for y in range(-2, 3):
                    if math.hypot(x, y) < 2.3: g[round(el[0]) + x, round(el[1]) + y] = jn if x + y > 1 else 's' if L > 1 or x + y < -1 else lit[0]
        o = el or a; h = math.atan2(b[1] - o[1], b[0] - o[0]); R = {1: 5, 2: 6.5, 3: 8}[L]
        for x in range(-2, 3):
            for y in range(-2, 3):
                if math.hypot(x, y) <= (1.9 if L < 3 else 2.3): g[round(b[0] + x), round(b[1] + y)] = lit[0] if x + y < 0 else lit[1]
        for j, sp in enumerate((-1.05, -.36, .3, .95)):
            q = (b[0] + math.cos(h + sp * .3) * 1.5, b[1] + math.sin(h + sp * .3) * 1.5); k1 = h + sp * (.35 + .65 * s.open_); m = (q[0] + math.cos(k1) * R * .55, q[1] + math.sin(k1) * R * .55); k2 = k1 + (1.5 * (1 - s.open_) - .25) * (1 if sp < 0 else -1); e = (m[0] + math.cos(k2) * R * .55, m[1] + math.sin(k2) * R * .55)
            for u, w in ((q, m), (m, e)):
                n = max(1, round(math.dist(u, w) * 2)); [g.__setitem__((round(lerp(u[0], w[0], i / n)), round(lerp(u[1], w[1], i / n))), lit[0] if u is q else lit[1]) for i in range(n + 1)]
            g[round(e[0]), round(e[1])] = nail
        return g
class Jaw(Act):
    """the box: it stands behind him, comes along on its chain, lid open by `lid` degrees; what: the foe between its teeth"""
    def __init__(s, c, me):
        super().__init__(c, {}, 0, 0, 'right'); s.me = me; s.L = me.level; s.away = 0; s.lid = 0; s.tolid = None; s.rock = s.tilt = s.jump = 0; s.x, s.y = s.want(); s.limbs = [Limb(s, i) for i in range(N[s.L])]; s.what = None; s.shut_ = 0; s.moved = 0; s.near_ = 0; c.acts.append(s); c.box = s
    def want(s):
        m, w = s.me, wide(s.L); return {'right': (m.x - 15 - w - s.away, m.y - 3), 'left': (m.x + 15 + w + s.away, m.y - 3), 'down': (m.x - 5, m.y - 7), 'up': (m.x - 9 - w, m.y + 2)}[m.dir]
    @property
    def f(s): return -1 if s.me.dir == 'left' else 1
    def mouth(s, n=0):                               # where arm n leaves the dark, in the view: the first highest
        l = SIZE[s.L][0]; k = [.86, .72, .58, .46][n]; u = s.me.side_ == 'up'; return s.x + s.f * (2.5 if not u else 0) + math.sin(math.radians(s.tilt)) * l * k * s.f, s.y - l * k - s.jump - (3 if u else -1)
    def open(s, deg, n=5, how='both'): s.tolid = (s.lid, deg, n, 0, how)
    def tick(s):
        x, y = s.want(); dx, dy = x - s.x, y - s.y; k = .22; s.x += dx * k; s.y += dy * k; v = math.hypot(dx, dy) * k; s.moved += v; s.tilt = lerp(s.tilt, min(16, v * 11) * (1 if s.me.side_ == 'right' else .3) + (3 * math.sin(s.moved * .5) if v > .15 else 0) + s.rock, .4); s.rock *= .7; s.jump = max(0, s.jump * .6 - .2)
        if v > .25 and int(s.moved) % 4 == 0: s.c.burst('turf', s.x - 3 * s.f, s.y + 1, 0, 1, .6, 180 if s.f > 0 else 0, 60, lift=.7, shape='leaf', rest=12, glow=False)
        if v > .2 and s.moved - getattr(s, 'cut', -9) > 1.6: s.cut = s.moved; rut(s.c, s.x - s.f * wide(s.L) * .3, s.y + 1, s.L)
        if s.tolid: a, b, n, i, how = s.tolid; i += 1; s.lid = lerp(a, b, EASE[how](i / n)); s.tolid = (a, b, n, i, how) if i < n else None
        elif s.lid < 2 and s.c.t % 40 in (20, 21, 22): s.lid = (5, 3, 0)[s.c.t % 40 - 20]
        [l.step() for l in s.limbs]
    def draw(s, sc):
        L = s.L; l, w, *_ = SIZE[L]; r = math.radians(s.tilt); a = (math.sin(r), 0, math.cos(r)); n0 = FACE[s.me.side_]; d = sum(p * q for p, q in zip(a, n0)); n = K.unit(tuple(p - d * q for p, q in zip(n0, a))); R3 = lambda v: tuple(round(q, 2) for q in v); up = s.me.side_ == 'up'; lid = round(min(s.lid, 24 if up else 99) / 4) * 4
        body, low, _, dark = solid_(L, R3(a), R3(n), 60, True, 0, 0, None, True); lidpx = solid_(L, R3(a), R3(n), lid, False, 0, 0, 'lid', True)[0]; low = l / 2; rust = {1: {'b': 'w', 'y': 'u', 'i': 'u'}, 2: {'b': 'u', 'y': 'o', 'i': 'u'}, 3: {'i': 'u', 'y': 'n', 'b': 'n', 'W': 'b'}}[L]; cloth = lambda q: 'k' if (q[0] * 2 + q[1] // 3) % 5 == 0 or soft(*q, 11) > .66 else 'u' if soft(q[0] * 2, q[1], 4) > .78 else 'w'; body, lidpx = ({q: cloth(q) if v == 'p' else rust.get(v, v) for q, v in g_.items()} for g_ in (body, lidpx)); lidpx = {q: ('k' if (q[0] + round(q[1] * .12)) % 5 == 0 else 'b' if noise2(q[0] // 2, q[1] // 5, 3) > .8 else v) if up and v in 'nk' else v for q, v in lidpx.items()}; flip = (lambda g: {(-x, y): c for (x, y), c in g.items()}) if s.f < 0 else (lambda g: g); put = lambda g, z: sc.put(Cell({(x, math.floor(y - low + .5)): c for (x, y), c in g.items()}, True), s.x, s.y, lift=s.jump, shadow=False, z=z)
        sc.flat(Cell({(x, y): 'g' for x in range(-round(w) - 5, round(w) + 6) for y in range(-3, 5) if (x / (w + 3)) ** 2 + ((y - .5) / 3.2) ** 2 <= 1}), s.x, s.y); h = s.me.hand(0); p = s.me.world(h); q = (s.x + s.f * (w - 1), s.y, l * .55); P = curve([(p[0], p[1] - p[2]), ((p[0] + q[0]) / 2, max(p[1] - p[2], q[1] - q[2]) + 4), (q[0], q[1] - q[2])]); g = {}
        for i, (x, y) in enumerate(P): g[round(x - s.x), round(y - s.y)] = 'y' if i // 3 % 2 else 'b'
        arms = [(s.y + s.near_ + (.02 * i), q) for i, q in enumerate(s.limbs) if q.out]; arms.sort(key=lambda t: -abs(t[1].tip[0] - s.x) - abs(t[1].tip[1] - s.y))
        def limbs(z):
            for i, (_, q) in enumerate(arms):
                g_ = q.px(); sc.put(Cell(ink({(x - round(s.x), y - round(s.y)): c for (x, y), c in g_.items()}), True), round(s.x), s.y, shadow=False, z=z + i * .01)
                if len(q.last) > 3 and math.dist(q.last[0], q.tip) > 14: s.whip(sc, q, z + i * .01 - .005)
        if up: limbs(-.4)
        put(ink(flip(body)), 0)
        if not up:
            if s.what:                               # what sticks out between box and lid
                f = s.what; c_ = Cell(f.cell().px, True); c_ = squash(c_, .72 + .1 * (s.lid > 30), 1.06); jaw = 1 if s.lid > 24 else 0; sc.put(c_, s.x + s.f * (4 + jaw), s.y, lift=l * .42 + s.jump, shadow=False, z=.1)
        put(ink(flip(lidpx)), -.2 if up else .2 if s.lid < 24 else .15)
        if not up: limbs(.3 if s.me.side_ == 'right' else 12)
        sc.put(Cell(ink(g), True), s.x, s.y, shadow=False, z=.25)
    def whip(s, sc, q, z):                           # the way the hand came, a few torn threads
        a, b = q.last[0], q.tip; n = round(math.dist(a, b)); lit = SKIN[s.L][0]; g = {}
        for o in (-2, 1):
            for i in range(n): 
                if noise2(i // 3, o, s.c.t) < .25 + .6 * i / n: g[round(lerp(a[0], b[0], i / n) - s.x), round(lerp(a[1], b[1], i / n) - s.y) + o] = lit[1]
        sc.put(Cell(g, True), s.x, s.y, shadow=False, z=z)
def clack(b, hard=1.0):                              # the lid falls to
    c = b.c; b.shut_ = c.t; b.rock = -5 * hard; b.jump = 1.6 * hard; c.jolt = max(c.jolt, round(2 * hard)); c.dust(b.x + 7 * b.f, b.y, 4, b.f); c.burst('steel', b.x + b.f * 5, b.y, SIZE[b.L][0] * .5, round(4 * hard), 1.8, 0 if b.f > 0 else 180, 100, lift=1.4, shape='shard', rest=18, streak=0, life=16)
def mark(c, x, y, up, L, way):                       # four nails went through it: four torn cuts, one after the other
    t0 = c.t; T = {1: 'Wsu', 2: 'Wuw', 3: 'Wsk'}[L]
    def d(sc, t):
        k = t - t0
        if k > 6: return
        g = {}
        for j in range(4):
            n = round(8 + 2 * L); lo, hi = max(0, (k - 2 - j * .4) / 5) * n, min(1, (k + 1.4 - j * .3) / 2) * n
            for i in range(n):
                if lo <= i < hi: q = i / n; g[round((-n / 2 + i) * way + j * 1.2), round(-6 + j * 4 + q * q * 6 - 3)] = T[0] if k < 3 else T[1] if q > .4 else T[2]
        sc.put(Cell(ink(g) if k < 4 else g, True), x, y + 3, lift=up, shadow=False, z=6)
    c.each.append(d)
def stiff(c, f, n):                                  # fearshock: grey, not a move, a sign a stack over it; each stack runs out by itself
    f.tint = GREY; f.held_ = True; f.fear = n; f.fear0 = c.t
    def d(sc, t):
        if f.hidden or not f.fear: return
        if t - f.fear0 > 40: f.fear -= 1; f.fear0 = t
        if not f.fear: f.tint = None; f.held_ = False; return
        for i in range(f.fear): sc.put(Cell(ink({(x + i * 6 - f.fear * 3, y): v for y, r in enumerate(('WWW', 'nWn', 'WWW', '.y.')) for x, v in enumerate(r) if v != '.'}), True), f.x, f.y + 2, lift=(34 if f.big else 27) + max(0, f.lift), shadow=False, z=7)
    c.each.append(d)
def breath_bar(me):                                  # stamina, what the held jaw eats
    me.stam = 1.0; me.show = 0
    def d(sc, t):
        if not me.show: return
        n = round(15 * me.stam); sc.put(Cell({**{(x, y): 'k' for x in range(-1, 16) for y in (-1, 0, 1)}, **{(x, 0): 'l' if x < n else 'n' for x in range(15)}}, True), me.x - 7, me.y + 1, lift=-7, shadow=False, z=9)
    me.c.each.append(d)
PULL = P(sink=1, lean=-.16, head=(-1, 0), tilt=-6, near=(-7, -6), feet=((-3, 0), (3, 0))); GIVE = P(sink=2, lean=.32, head=(1, 1), tilt=12, near=(3, -7), feet=((-6, 0), (4, 0)))
def seen(me, r):                                     # who stands in the cone he looks at, the nearest first
    v = dict(right=(1, 0), left=(-1, 0), down=(0, 1), up=(0, -1))[me.dir]; out = []
    for f in me.c.foes:
        dx, dy = f.x - me.x, f.y - me.y; a = dx * v[0] + dy * v[1]; b = abs(dx * v[1]) + abs(dy * v[0])
        if not f.hidden and 0 < a <= r and b <= a * .8 + 8: out.append((math.hypot(dx, dy), f))
    return [f for _, f in sorted(out, key=lambda t: t[0])]
def light(me, b, power=1.0):
    L = b.L; c = b.c; T = seen(me, REACH[L] - 6)[:N[L]]; b.open(44, 5); c.go(clip_(me, PULL, GIVE)); yield from wait(3)
    # the highest arm to the highest foe: none cross
    far = sorted(T, key=lambda f: (f.y - me.y) / max(12, abs(f.x - b.x)) if me.side_ == 'right' else (f.x - b.x) * b.f); row = list(zip(b.limbs, far)); s = dict(right=1, left=-1).get(me.dir, 1)
    for q, f in row: q.tip = b.mouth(q.n); q.to(lerp(b.x, f.x, .3 + .05 * q.n), b.y - SIZE[L][0] - 12 + 8 * q.n, 4, 'out', 1)
    if not row: b.limbs[0].tip = b.mouth(0); b.limbs[0].to(me.x + 34 * me.f, me.y - 4, 6, 'both', 1)
    yield from wait(4)
    for i, (q, f) in enumerate(row): c.go(after(i * 2, hand_(b, q, f, power)))
    yield from wait(8 + 2 * len(row)); [q.back(8) for q in b.limbs if q.out]; yield from wait(5); b.open(0, 4, 'into'); yield from wait(4); clack(b, .7)
def clip_(me, *ps): yield from me.play(Key(ps[0], 5, how='both'), Key(ps[1], 4, how='into'), Key(ps[1], 9)); yield from me.settle(7)
def hand_(b, q, f, power):
    q.to(f.x - (3 if f.x > b.x else -3), f.y - f.high - f.lift - 1, 3, 'into', .9); yield; yield; yield
    w = 1 if f.x > b.me.x else -1; v = dict(down=1.6, up=-1.6).get(b.me.dir, 0); f.hit(0 if v else 1.8 * w * power, vy=v, up=1.5, stun=22); mark(b.c, f.x, f.y, f.high + 2, b.L, w); b.c.jolt = max(b.c.jolt, 2); q.open_ = .2
def fetch_(me, b, f):                                # heavy: one arm has it and brings it in
    L = b.L; q = b.limbs[0]; b.open(66, 5); c = b.c; c.go(clip_(me, PULL, GIVE)); yield from wait(4); q.tip = b.mouth(0); q.to(lerp(b.x, f.x, .4), b.y - SIZE[L][0] - 10, 4, 'out', 1); yield from wait(4); q.to(f.x, f.y - f.high - 3, 3, 'into', 1); yield from wait(3); q.open_ = .1; f.hit(0, stun=60, scrap=False); f.grip = True; c.jolt = 2; yield; yield
    x, y = f.x, f.y; b.away = 13 + 2 * L; mx, my = b.mouth(2); mx -= b.away * b.f * .8; n = 9; q.to(mx, my - 6, n, 'into', .1)
    for i in range(n): f.x = q.tip[0]; f.lift = max(0, f.y - q.tip[1] - f.high - 2); f.turn = -24 * b.f * (i / n); f.y = lerp(y, b.y + 1, i / n); yield
    f.hidden = True; f.turn = 0; f.stunned = 99; b.what = f; q.out = False
def bite(b, f, n=1, hard=1.0):
    for _ in range(n):
        b.open(12, 2, 'into'); yield; yield; clack(b, 1.1 * hard); f.flash = 2; f.sq = .9; L = b.L; c = b.c; h = SIZE[L][0] * .5; c.burst('spark', b.x + 6 * b.f, b.y + 1, h, 7 + 2 * L, 2.8, 0 if b.f > 0 else 180, 120, lift=1.6, life=14); c.stop = 1; yield; yield; yield; b.open(48, 4, 'out'); f.sq = 1; yield from wait(5)
def spit(me, b, f, stacks):
    b.open(74, 3, 'out'); yield; yield; b.what = None; b.away = 0; f.hidden = False; f.grip = None; f.x, f.y, f.lift = b.x + b.f * 14, me.y + 1, 14; f.hit(4.6 * b.f, up=2.2, stun=16, spin=16 * b.f); c = b.c; c.puff(b.x + 6 * b.f, b.y, 14, 6, {1: 'suuw', 2: 'pnnk', 3: 'bnnk'}[b.L], 20, vx=1.6 * b.f); stiff(c, f, stacks); me.c.go(clip_(me, PULL, GIVE)); yield from wait(12); b.open(0, 5, 'into'); yield from wait(5); clack(b)
def begin(level, x, y): c = Stage(); me = Zombie(c, x, y, level, held=None); return c, me, Jaw(c, me)
def crab(c, x, y, way=None, speed=.5, dir='left'): f = Foe(c, x, y, dir=dir); f.way = way; f.speed = speed; return f
def a_light(L):
    c, me, b = begin(L, 46, 66); F = [crab(c, 84, 58), crab(c, 91, 76), crab(c, 107, 62), crab(c, 118, 80)][:N[L] + (L < 3)]; F[-1].way = None
    def go():
        keys.say(f'light: its arms strike, at most {N[L]} foes'); yield from enter(c, *F); yield from me.stand(8); keys.tap('light'); yield from light(me, b); yield from me.stand(8); keys.say('only the box fights. he pulls the chain'); [setattr(f, 'way', lambda f=f, i=i: (me.x + 38 + 27 * (i // 2) + 8 * (i % 2), 58 + 17 * (i % 2))) for i, f in enumerate(F)]; keys.tap('light'); yield from light(me, b); yield from me.stand(6)
        keys.say('it comes along wherever he goes'); keys.stick(1); yield from me.go(16); keys.stick(); keys.tap('light'); yield from light(me, b, 1.3); [f.wreck(1.4, way=1) for f in F[:N[L]] if abs(f.x - me.x) < REACH[L] + 14]; keys.say(); yield from me.stand(8); keys.stick(-1); yield from me.go(-16, turn=False); keys.stick()
    return film(c, go())
def a_heavy(L):
    c, me, b = begin(L, 62, 66); f = crab(c, 108, 64); g = crab(c, 156, 74)
    def go():
        keys.say('heavy: it takes the nearest small one in'); yield from enter(c, f, g); yield from me.stand(8); keys.tap('heavy'); yield from fetch_(me, b, f); keys.say(f'the lid shuts on it, {BITES[L]} times'); yield from wait(4); yield from bite(b, f, BITES[L]); keys.say(f'thrown out, stiff with fear: {FEAR[L]} stack' + ('s' if L > 1 else '')); yield from spit(me, b, f, FEAR[L]); yield from me.stand(12)
        keys.say('stiff, it can not guard itself'); keys.stick(1); yield from me.go(12); keys.stick(); keys.tap('light'); yield from light(me, b, 1.2); yield from me.stand(4); f.fear and None; f.wreck(1.5, way=1); g.wreck(1.4, way=1) if L > 1 else None; keys.say(); yield from me.stand(6); keys.stick(-1); yield from me.go(62 - me.x, turn=False); keys.stick()
    return film(c, go())
def a_held(L):
    c, me, b = begin(L, 62, 66); breath_bar(me); f = crab(c, 108, 64); g = crab(c, 154, 68); n = {1: 4, 2: 5, 3: 6}[L]
    def go():
        keys.say('heavy held: the jaw does not stop'); yield from enter(c, f, g); yield from me.stand(8); keys.press('heavy'); me.show = 1; yield from fetch_(me, b, f); keys.say('each bite costs him stamina')
        for i in range(n):
            if i == 2: keys.stick(1); c.go(me.go(14, speed=.6))
            yield from bite(b, f, 1, 1 + .12 * i); me.stam -= 1 / n
        keys.stick(); keys.let('heavy'); keys.say('let go, or empty: thrown out'); yield from spit(me, b, f, FEAR[L])
        if L > 1: g.hit(2.6, up=2, stun=30); g.wreck(1.4, way=1)
        yield from me.stand(6); f.wreck(1.6, way=1); keys.say()
        for _ in range(12): me.stam = min(1, me.stam + 1 / 12); yield
        me.show = 0; keys.stick(-1); yield from me.go(62 - me.x, turn=False); keys.stick()
    return film(c, go())
def until_(q, n):                                     # till they stand where they are met
    while n and any(abs(f.way[0] - f.x) + abs(f.way[1] - f.y) > 4 for f in q): n -= 1; yield
def sides(L):
    c, me, b = begin(L, 88, 56); S = {'right': (44, 4), 'down': (4, 32), 'left': (-44, 4), 'up': (4, -28)}
    def go():
        for d, (x, y) in S.items():
            me.dir = d; keys.stick(*dict(right=(1, 0), left=(-1, 0), up=(0, -1), down=(0, 1))[d]); keys.say(dict(right='to the right', down='toward us: they reach past him', left='to the left', up='away from us')[d]); q = [crab(c, me.x + x, me.y + y, dir='left' if x > 0 else 'right'), crab(c, me.x + x * (1.25 if y == 4 else -4.5), me.y + y * (3.5 if y == 4 else 1), dir='left' if x > 0 else 'right')]
            [setattr(f, 'way', (f.x, f.y)) or setattr(f, 'speed', 3.2) for f in q]; [setattr(f, *dict(right=('x', 190 + 14 * i), left=('x', -14 - 14 * i), up=('y', -12), down=('y', 116))[d]) for i, f in enumerate(q)]; v = dict(right=(8, 0), left=(-8, 0), up=(0, -6), down=(0, 6))[d]; yield from me.go(*v); yield from until_(q, 24); yield from me.stand(3); [setattr(f, 'way', None) for f in q]; keys.tap('light'); yield from light(me, b); [f.wreck(1.3) for f in q]; yield from me.stand(4); yield from me.go(-v[0], -v[1], turn=False, speed=1.6)
        me.dir = 'right'; keys.stick(); keys.say(); yield from me.stand(16)
    return film(c, go())
def big(L):
    c, me, b = begin(L, 50, 66); f = Foe(c, 192, 66, True); f.way = lambda: (me.x + 34, 66); f.speed = 2
    def go():
        keys.say('too big to go in'); yield from me.stand(50); f.speed = .8; keys.tap('light'); yield from light(me, b); me.struck(-1); yield from me.stand(6); keys.say('heavy: the lid bites what comes near'); keys.tap('heavy'); f.way = None; q = b.limbs[0]; b.open(66, 5); c.go(clip_(me, PULL, GIVE)); yield from wait(4); q.tip = b.mouth(0); q.to(f.x - 6, f.y - 18, 5, 'into', 1); yield from wait(5); q.open_ = .1; x = f.x
        for i in range(10): f.x = lerp(x, b.x + 24, EASE['into']((i + 1) / 10)); q.tip = (f.x - 6, f.y - 18); me.x = lerp(50, 44, i / 9); me.y = 66 + 6 * (i + 1) / 10; f.stunned = 6; f.lean = -.2; yield
        q.back(5)
        for i in range(3): b.open(20, 2, 'into'); yield; yield; clack(b, 1.3); f.hit(0, stun=20); f.lean = -.24; yield; yield; b.open(56, 4, 'out'); yield from wait(5)
        f.lean = 0; f.hit(9, stun=40); stiff(c, f, 1); b.open(0, 5, 'into'); keys.say('one stack of fear, no more'); yield from wait(5); clack(b); yield from me.stand(20); f.wreck(1.8, way=1); keys.say(); yield from me.go(50 - me.x, 66 - me.y); me.dir = 'right'
    return film(c, go())
SCENES = dict(light=a_light, heavy=a_heavy, held=a_held, sides=sides, big=big); LEVELS = {'big': (2,)}
