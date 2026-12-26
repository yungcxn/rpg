# shade_wing.py: chapter shade, him with the wings of sky set c on the play of sky set a: the coal in the cracks of his wing arms, the embers it sheds, the wind his wings make. used by shade.py only
import sky, sky_wing
from sky_air import *
import back
MANY = (12, 7, 4)                                  # frames from one ember to the next while he only breathes
W3 = lambda a, f, va=None, vf=None, /, **k: {**P(a, f, va, vf), 'stand': 0., 'fold': 0., 'tilt': 0., 'coal': 0., **k}      # a pose of a blow: the coal is dark in it
def cracks(px, lv, E, W, T, far, coal, t):          # crooked, wide enough to be seen at 1x, black at its rim: 1 at the wrist, 2 up the arm too, 3 out into the first finger
    glow_ = coal * (.72 + .28 * math.sin(t * .23 + far * 2)); hot = 's' if glow_ > .6 else 'o' if glow_ > .3 else 'r'; low = 'o' if glow_ > .45 else 'r' if glow_ > .2 else 'w'
    if far and lv < 3: return
    for i, (A, B, u, l) in enumerate(((E, W, .42, 6), (E, W, -.05, 5), (W, T[0], .08, 8))[:lv]):
        d = math.dist(A, B) or 1; ax, ay = (B[0] - A[0]) / d, (B[1] - A[1]) / d
        for j in range(-1, l + 1):
            s = (0, 1, 1, 0, -1, 0, 1, 0, 0)[(j + 3 * i) % 9]; x, y = A[0] + ax * (d * u + j) - ay * s, A[1] + ay * (d * u + j) + ax * s
            for n in (-1, 1, 0):
                p = math.floor(x - ay * n + .5), math.floor(y + ax * n + .5)
                if p in px: px[p] = 'k' if n or not 0 <= j < l else hot if 1 <= j <= l - 2 - (i > 0) else low
class Wings(sky.Sky):
    """coal 0 dark .. 1 breathing .. 2 blown bright. qa qf: his left wing seen from the front or behind. shed(n): embers out of the cracks"""
    def __init__(s, c, x, y, level, dir='right'):
        s.spots = []; s.air_ = []; s.due = 5
        super().__init__(c, x, y, level, 'c', dir); a, f = FRONT_['c']; s.home.update(coal=1., qa=tuple(map(float, a)), qf=tuple(map(float, f))); s.rest.update(s.home); s.m = dict(s.rest); c.each.append(s.embers)
    def cell(s):
        old, keep = sky_wing.paint, FRONT_['c']; s.spots = []; side = s.dir in ('right', 'left'); FRONT_['c'] = s.m.get('qa', keep[0]), s.m.get('qf', keep[1])
        def mine(px, set_, lv, root, a, f, end, far=False, t=0, *r, **k):
            old(px, set_, lv, root, a, f, end, far, t, *r, **k); E, W, T = bones(root, a, f, SPAN[lv - 1]); cracks(px, lv, E, W, T, far, s.m.get('coal', 1.), t); m = 1 if side or not s.spots else -1; s.spots.append([(q[0] * m, q[1]) for q in (E, W, *T)])
        own = back.wing; back.wing = lambda *a, **k: red.wing(*a, **k); sky_wing.paint = mine       # from behind too: sky.py left him his old mantle there
        try: return super().cell()
        finally: sky_wing.paint = old; back.wing = own; FRONT_['c'] = keep
    def out(s, q):                                  # a point of a wing in the world: x, height
        x, y = q; a = math.radians(s.m.get('tilt', 0)); y += 15; x, y = x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a) - 15; return s.x + s.f * x, s.m['lift'] - y
    def shed(s, n=1, vx=0., vu=.25, far=None, spread=.5):
        for i in range(n):
            if not s.spots: return
            K = s.spots[-1 if len(s.spots) < 2 else random.randrange(2)]; q = lerp2(K[0], K[1], random.uniform(.3, 1)) if s.level < 3 or random.random() < .6 else lerp2(K[1], K[2], random.uniform(0, .5)); x, up = s.out(q)
            s.air_.append([x, s.y, up, vx + random.uniform(-spread, spread), vu + random.uniform(-.2, .3), 0, random.randint(20, 34), random.randrange(99)])
    def sink(s, x, y, high):                        # one out of the sky, to the grass beside his shadow
        s.air_.append([x, y, high, random.uniform(-.25, .25), -1.7, 0, 200, random.randrange(99)])
    def embers(s, sc, t):
        random_ = random.getstate(); random.seed(t * 7 + s.level)
        if not s.hidden and s.m.get('coal', 1.) > .6 and s.m['lift'] < 2:
            s.due -= 1 + .8 * (abs(s.vx) + abs(s.vy) > .4)
            if s.due <= 0: s.shed(1 + (s.level > 2 and t % 3 == 0), -.35 * s.f + s.vx * .3); s.due = MANY[s.level - 1] * random.uniform(.6, 1.3)
        random.setstate(random_)
        for e in s.air_:
            e[6] = min(e[6], e[5] + max(1, getattr(s.c, 'END', 9999) - t))
            x, y, up, vx, vu, k, life, seed = e; sinks = life > 100; way = -.5 * s.f if not s.hidden else -.2; vx = vx * .93 + .07 * way + .1 * math.sin(k * .5 + seed); vu = vu * .95 + (.012 if not sinks else -.05) if not sinks or up > 3 else 0
            if sinks and up <= 0: e[6] = k + 9; e[2] = 0; vx = 0
            e[0] += vx; e[2] = max(0, up + vu); e[3], e[4], e[5] = vx, vu, k + 1; u = k / life if not sinks else .1 + .3 * (up < 14); v = math.hypot(vx, vu); n = 3 if v < .9 else 4 if v < 2 else 6
            if life - k <= 9 and s.air_ and up <= .1: u = .6 + .4 * (1 - (life - k) / 9)
            ramp = 'ssoorw' if u < .35 else 'soorrw' if u < .65 else 'orrwww' if u < .88 else 'wwwwww'; dx, dy = (vx / v, -vu / v) if v > .2 else (1, 0); o = {}
            for j in range(n if u < .85 else 1): o.setdefault((math.floor(-dx * j + .5), math.floor(-dy * j + .5)), ramp[j])
            if (seed % 3 == 0 or sinks) and u < .7: o.setdefault((0, 1) if abs(dx) > .5 else (1, 0), 'o' if sinks else 'r')
            (sc.flat if e[2] <= 0 and sinks else lambda *a: sc.put(*a, lift=e[2], shadow=False, z=3))(Cell(o, True), e[0], y)
        s.air_[:] = [e for e in s.air_ if e[5] < e[6]]
def lerp2(a, b, k): return lerp(a[0], b[0], k), lerp(a[1], b[1], k)
# the wind --------------------------------------------------------------------------------------------
def strip_(c, Q, y, lv, seed=1, life=12, run=24, wide=1., z=2, to=0., keep=12):
    """a torn strip of air off a wing end: it leaves along the way the end went, is bent over to where the wind goes (to, radians, 0 right) and runs out low; its hind end is eaten first. Q: (x, height) oldest first"""
    t0 = c.t; C = list(Q); D = [math.dist(u, v) for u, v in zip(C, C[1:])]
    while len(C) > 2 and sum(D) > keep: C.pop(0); D.pop(0)
    C = [lerp2(u, v, i / n) for u, v in zip(C, C[1:]) for n in [max(1, round(math.dist(u, v)))] for i in range(n)] + C[-1:]; (ax, ay), (bx, by) = C[-min(5, len(C))], C[-1]; a = math.atan2(by - ay, bx - ax); go = (to - a + math.pi) % math.tau - math.pi
    if keep < 13: go = max(-.7, min(.7, go * 2)); a = to - go; z = -3      # a beat's wind lies down at once: it never curls
    n0 = len(C)
    for i in range(round(run)): u = min(1, i / (9 if keep > 12 else run)); q = C[-1]; v = a + go * u * u * (3 - 2 * u) + .1 * math.sin(i * .25 + seed); C.append((q[0] + math.cos(v), max(1 + seed % 3, q[1] + math.sin(v))))
    L = len(C) - 1; thick = [wide * (.5 + 1.1 * soft(i * .35, seed * 5, seed)) for i in range(L + 1)]
    def d(sc, t):
        k = t - t0
        if k >= life or L < 8: return
        head = L * (.45 + .55 * EASE['out'](min(1, (k + 1) / (life * .7)))); tail = L * (k / life) ** 1.4; px = {}
        for i, (x, h) in enumerate(C):
            if not tail <= i <= head: continue
            u = (i - tail) / max(1, head - tail); w = thick[i] * math.sin(math.pi * min(1, .12 + .8 * u)) * (1.1 - .5 * k / life)
            if u < .55 and soft(i * .5 + 3, seed * 9 + k * .15, seed) < .62 * (1 - u) + .2 * k / life - .1: continue
            X, Y = math.floor(x + .5), math.floor(-h + .5)
            low = h < 6                               # high up a pale hair, low down it combs the grass flat and carries crumbs of earth: never white on the grass
            if low: (i * 7 + seed) % 5 and px.setdefault((X, Y), 'n' if (i + seed) % 9 < 2 else 'g'); (i + 3 * seed) % 11 < 1 + lv // 2 and px.setdefault((X, Y - 2 - i % 2), 'u')
            else: [px.setdefault((X, Y + j), 'W') for j in range(1 + (w > 1.25))]
        sc.put(Cell({p: v for p, v in px.items() if p[1] <= 2}, True), 0, y, shadow=False, z=z)
    c.each.append(d)
class Tips:
    """follows the finger ends while me.smearing or .on is set, and lets a strip go off each as they stop"""
    def __init__(s, c, me): s.c, s.me, s.T, s.on, s.run, s.to, s.keep = c, me, {}, False, 26, None, 5; c.each.append(s.step)
    def step(s, sc, t):
        me = s.me
        if (me.smearing or s.on) and not me.hidden:
            for w, K in enumerate(me.spots):
                for i, q in enumerate(K[2:2 + me.level]): s.T.setdefault((w, i), []).append(me.out(q))
        elif s.T: s.loose()
    def cock(s): s.T = {(w, i): [s.me.out(q)] for w, K in enumerate(s.me.spots) for i, q in enumerate(K[2:2 + s.me.level])}      # a blow: its strip begins where the ends hung before it
    def way(s, Q): return s.to if s.to is not None else 0. if Q[-1][0] > s.me.x else math.pi      # away from him
    def round_(s, Q):                               # between two frames an end goes round the shoulder, not straight
        X, H = s.me.x, s.me.m['lift'] + 25; V = [(math.hypot(x - X, h - H), math.atan2(h - H, x - X)) for x, h in Q]; o = [Q[0]]
        for (r0, a0), (r1, a1) in zip(V, V[1:]): g = (a1 - a0 + math.pi) % math.tau - math.pi; o += [(X + lerp(r0, r1, i / 8) * math.cos(a0 + g * i / 8), H + lerp(r0, r1, i / 8) * math.sin(a0 + g * i / 8)) for i in range(1, 9)]
        return o
    def loose(s):
        for (w, i), Q in s.T.items():
            Q = s.round_(Q[-5:]); l = sum(math.dist(a, b) for a, b in zip(Q, Q[1:]))
            if l > 12: strip_(s.c, Q, s.me.y, s.me.level, 3 * w + i + 1, 10 + s.me.level + i, s.run * (1 - .22 * i) * (.7 + .1 * s.me.level), .5 + .4 * s.me.level, to=s.way(Q), keep=s.keep)
        s.T = {}
def blades(c, x, y, n, ang=0., spread=180., power=1.6, R=12, up=1.4, seed=1):      # grass torn off and carried away from him: it turns, drops, lies a moment
    t0 = c.t; B = [(math.radians(ang + ((i + noise2(i, 1, seed)) / n - .5) * 2 * spread), power * (.5 + .8 * noise2(i, 2, seed)), up * (.4 + noise2(i, 3, seed)), i) for i in range(n)]
    S = ({(0, 0): 'g', (1, 0): 'g', (2, -1): 'g', (3, -1): 'n'}, {(0, 0): 'n', (0, -1): 'g', (1, -2): 'g'}, {(0, 0): 'g', (1, 1): 'g', (2, 1): 'n'}, {(0, 0): 'g', (0, 1): 'g', (-1, 2): 'n'})
    def d(sc, t):
        k = t - t0
        for a, v, vu, i in B:
            air = max(4, vu / .06); u = min(k, air)
            if k > min(air + 8 + 6 * noise2(i, 6, seed), ends(c, t0, 999)): continue
            go = R + v * (1 - .955 ** u) / .045; h = max(0, vu * u - .03 * u * u); q = S[0 if k >= air else (k // 3 + i) % 4]; (sc.flat if h <= 0 else lambda *z: sc.put(*z, lift=h, shadow=False, z=1))(Cell(q), x + math.cos(a) * go, y + math.sin(a) * go * ELL)
    c.each.append(d)
def torn_ring(c, x, y, R, lv, life0=58, seed=5):    # he goes up and the grass round him is ripped open: rags of turf, near and far, no two alike, torn from the inside out; the sods lie turned over at their outer end
    t0 = c.t; P_ = {}; n = 4 + 2 * lv
    for i in range(n):
        a = math.tau * (i + .8 * noise2(i, 1, seed)) / n; r0 = R * (.62 + .55 * noise2(i, 2, seed)); l = R * (.14 + .2 * noise2(i, 3, seed)) * (.7 + .15 * lv); w = 4 + 4.5 * noise2(i, 4, seed); bend_ = (noise2(i, 5, seed) - .5) * .3
        for q in range(round(l) + 1):
            u = q / l; half = w * max(0, 1 - u) ** .5 * min(1, .35 + u * 3)
            for j in range(-math.ceil(half * 2), math.ceil(half * 2) + 1):
                if abs(j / 2) > half * (.35 + 1. * soft(q * 1.9 + 9 * i, j * 1.3, seed)) or noise2(q // 2 + 7 * i, j // 3, seed) > .84: continue
                ca, sa = math.cos(a + bend_ * u), math.sin(a + bend_ * u); p = math.floor(x + ca * (r0 + q) - sa * j / 2 + .5), math.floor(y + (sa * (r0 + q) + ca * j / 2) * ELL + .5); P_[p] = ('k' if u < .3 and abs(j) < half * 1.4 else 'u' if noise2(p[0] // 2, p[1], 2) > .74 else 'w', r0 + q, noise2(p[0] // 2, p[1], seed))
        for j in range(-round(w), round(w) + 1):      # the lip: blades laid outward
            for q in range(2 + round(4 * noise2(j, i, seed))): b = a + bend_ + j * .9 / (r0 + l); p = math.floor(x + math.cos(b) * (r0 + l * .8 + q) + .5), math.floor(y + math.sin(b) * (r0 + l * .8 + q) * ELL + .5); P_.setdefault(p, ('g', r0 + l + q, noise2(j, 9, seed)))
    def d(sc, t):
        k = t - t0; life = ends(c, t0, life0)
        if k >= life: return
        up = max(0, (k - life + 20) / 20); g = R * 1.8 * EASE['out'](min(1, (k + 1) / 5)); sc.flat(Cell({p: v if up < .35 or v == 'g' else 'g' for p, (v, r, m) in P_.items() if r < g and m >= up}), 0, 0)
    c.each.append(d); c.until = max(getattr(c, 'until', 0), t0 + life0)
def gust(c, me, x, y, R, f, power=1.):              # one beat: the grass goes down away from him, further behind, and what is loose flies with it
    lv = me.level; flat_grass(c, x, y, R, 56, 3, 0. if f > 0 else math.pi); blades(c, x, y, 3 + 4 * lv, 0 if f > 0 else 180, 175, 1.3 * power, R * .45, 1.1, lv); lv > 1 and brush(c, x, y, R * .85, lv, 2 * lv)
