# shade_wing.py: chapter shade, him with the wings of sky set c on the play of sky set a: the coal in the cracks of his wing arms, the embers it sheds, the wind his wings make. used by shade.py only
import sky, sky_wing
from sky_air import *
from shade_ground import *
import back
def lerp2(a, b, k): return lerp(a[0], b[0], k), lerp(a[1], b[1], k)
MANY = (12, 7, 4)                                  # frames from one ember to the next while he only breathes
W3 = lambda a, f, va=None, vf=None, /, **k: {**P(a, f, va, vf), 'stand': 0., 'fold': 0., 'tilt': 0., 'coal': 0., 'open': 0., **k}      # a pose of a blow: the coal is dark in it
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
def spread_(px, lv, root, a, f, end):               # the far wing at the bottom of a beat, seen from its hollow side: three fingers, the leather full of air between them, home to the shoulder and the flank
    E, W, T = bones(root, a, f, SPAN[lv - 1]); Q = [root, E, W, T[0]]
    for u, v, deep in zip(T, T[1:] + [end], (.24, .2, .3)): m = (u[0] + v[0]) / 2, (u[1] + v[1]) / 2; Q += edge(u, v, (lerp(m[0], W[0], 2 * deep), lerp(m[1], W[1], 2 * deep)), 12)[1:]
    q = poly(Q, 'k'); L_ = [T[0], T[1], T[2], end]
    for i, (u, v) in enumerate(zip(L_, L_[1:])):    # each field: black at the finger over it, wine where it bellies out, one worn light at its deepest
        for lo, hi, c, k in ((.3, .97, 'w', 1), (.55, .8, 'u', .4)):
            for p in poly([W, lerp2(u, v, lo), lerp2(u, v, hi)], c): far_ = math.dist(p, W) / (math.dist(lerp2(u, v, .5), W) or 1); p in q and (c == 'w' and far_ > .2 or .3 < far_ < .72 and kept(p[0], p[1], k)) and q.__setitem__(p, c)
    lay(px, q)
    for tip in T[::-1]: m = bow(W, tip, -.07); lay(px, limb([(*W, 1.7), (*m, 1.5), (*tip, .7)], 'rwk', (-.45, -.95))); d = math.atan2(tip[1] - m[1], tip[0] - m[0]); lay(px, limb([(*tip, .9), (tip[0] + 3 * math.cos(d), tip[1] + 3 * math.sin(d), .3)], 'Wsk'))
    lay(px, limb([(*root, 3), (*E, 2.4)], 'rwk')); lay(px, limb([(*E, 2.5), (*W, 1.9)], 'rwk')); lay(px, limb([(*W, 1.2), (W[0] + 2.6, W[1] - 3.4 - lv * .6, .4)], 'ssu'))
def stuck(px, W, T, far):                           # a finger end that goes into the ground: its pale claw stands in the turf, black round it, before the skin
    for (x, y) in T[::-1]:
        if y < 1.5 or W[1] > -6: continue
        k = (0 - W[1]) / (y - W[1]); X = lerp(W[0], x, k); d = (x - W[0]) / (y - W[1])
        for j in range(-5, 2):
            i = math.floor(X + d * j + .5); w = 2 if j < -2 else 1
            for a in range(-1, w + 1): px[i + a, j] = 'k' if a in (-1, w) or j > 0 else ('u' if j < -3 else 's' if not far else 'u') if a else ('s' if far or j < -3 else 'W')
class Wings(sky.Sky):
    """coal 0 dark .. 1 breathing .. 2 blown bright. qa qf: his left wing seen from the front or behind. shed(n): embers out of the cracks"""
    def __init__(s, c, x, y, level, dir='right'):
        s.spots = []; s.air_ = []; s.due = 5
        super().__init__(c, x, y, level, 'c', dir); a, f = FRONT_['c']; s.home.update(coal=1., open=0., qa=tuple(map(float, a)), qf=tuple(map(float, f))); s.rest.update(s.home); s.m = dict(s.rest); c.each.append(s.embers)
    def cell(s):
        old, keep = sky_wing.paint, FRONT_['c']; s.spots = []; side = s.dir in ('right', 'left'); FRONT_['c'] = s.m.get('qa', keep[0]), s.m.get('qf', keep[1])
        def mine(px, set_, lv, root, a, f, end, far=False, t=0, *r, **k):
            spread_(px, lv, root, a, f, end) if far and side and s.m.get('open', 0) > .4 else old(px, set_, lv, root, a, f, end, far, t, *r, **k); E, W, T = bones(root, a, f, SPAN[lv - 1]); cracks(px, lv, E, W, T, far, s.m.get('coal', 1.), t); side and s.m['lift'] < 1 and abs(s.m.get('tilt', 0)) < 2 and stuck(px, W, T, far); m = 1 if side or not s.spots else -1; s.spots.append([(q[0] * m, q[1]) for q in (E, W, *T)])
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
# the wind --------------------------------------------------------------------------------------------
def combed(c, x, y, f, lv, seed, life, run):       # low wind: it is not seen, only the grass it lays along its way and the blades it carries
    t0 = c.t; C = []; h = 0.
    for i in range(run): h += .5 * math.sin(i * .25 + seed); C.append((math.floor(x + i * f), math.floor(h * .35)))
    def d(sc, t):
        k = t - t0
        if k >= life: return
        px = {}
        for i, (X, Y) in enumerate(C):
            if run * (k / life) ** 1.4 <= i <= run * (.45 + .55 * EASE['out'](min(1, (k + 1) / (life * .7)))) and (i * 7 + seed) % 5: px[X, Y] = 'n' if (i + seed) % 9 < 2 else 'g'; (i + 3 * seed) % 11 < 1 + lv // 2 and px.setdefault((X, Y - 3 - i % 2), 'g')
        sc.flat(Cell(px), 0, y)
    c.each.append(d)
class Tips:
    """follows the finger ends while me.smearing or .on is set, and lets the wind go off them as they stop"""
    def __init__(s, c, me): s.c, s.me, s.T, s.on = c, me, {}, False; c.each.append(s.step)
    def step(s, sc, t):
        me = s.me
        if (me.smearing or s.on) and not me.hidden:
            for w, K in enumerate(me.spots):
                for i, q in enumerate(K[2:2 + me.level]): s.T.setdefault((w, i), []).append(me.out(q))
        elif s.T: s.loose()
    def cock(s): s.T = {(w, i): [s.me.out(q)] for w, K in enumerate(s.me.spots) for i, q in enumerate(K[2:2 + s.me.level])}      # a blow: its strip begins where the ends hung before it
    def round_(s, Q):                               # between two frames an end goes round the shoulder, not straight
        X, H = s.me.x, s.me.m['lift'] + 25; V = [(math.hypot(x - X, h - H), math.atan2(h - H, x - X)) for x, h in Q]; o = [Q[0]]
        for (r0, a0), (r1, a1) in zip(V, V[1:]): g = (a1 - a0 + math.pi) % math.tau - math.pi; o += [(X + lerp(r0, r1, i / 8) * math.cos(a0 + g * i / 8), H + lerp(r0, r1, i / 8) * math.sin(a0 + g * i / 8)) for i in range(1, 9)]
        return o
    def loose(s):
        T = [q for q in (s.round_(Q[-5:]) for Q in s.T.values()) if sum(math.dist(a, b) for a, b in zip(q, q[1:])) > 12]; s.T = {}
        if T: X = sum(q[-1][0] for q in T) / len(T); wisps(s.c, T, s.me.y, s.me.level, s.c.t, 1 if X > s.me.x else -1)
def sweep(c, me, far=False, seed=3):               # what a wing that goes across leaves for a moment: its own leather, torn into strips along its way, darker and thinner the older, one line of wind on each finger end
    T = []; t0 = c.t
    def d(sc, t):
        if me.spots and t - t0 < 3: K = me.spots[-1 if len(me.spots) < 2 or not far else 0]; h = me.m['lift']; T.append([(math.hypot(x - 3, y + 24), math.degrees(math.atan2(y + 24, x - 3))) for x, y in (K[1], *K[2:])])
        if t - t0 > 4 or len(T) < 2: return
        px = {}; N = 0; late = max(0, t - t0 - 2); H = max(q[1] for q in T[-1][1:]); lo = min(q[1] for q in T[0][1:]); span = max(1, H - lo)
        for a, b in zip(T, T[1:]):
            a0, a1 = min(q[1] for q in a[1:]), max(q[1] for q in b[1:]); r0, r1 = max(q[0] for q in a[1:]), max(q[0] for q in b[1:]); i0, i1 = a[0][0], b[0][0]; ends_ = [(u[0], v[0]) for u, v in zip(a[1:], b[1:])]; n = max(1, round(abs(a1 - a0) * r1 / 45))
            for i in range(n):
                g = lerp(a0, a1, i / n); k = (i + .5) / n; age = (H - g) / span; R = lerp(r0, r1, k); I = lerp(i0, i1, k) + 5; ca, sa = math.cos(math.radians(g)), math.sin(math.radians(g)); keep = .16 + .8 * age ** .8 + .24 * late
                for j in range(round(max(0, R - I) * 2)):
                    r = I + j / 2; v = noise2(math.floor(r / 1.8), 4, seed) * .62 + .38 * noise2(math.floor(r / 1.8), math.floor(g / 9), seed)
                    if v < keep: continue
                    x, y = math.floor(3 + ca * r + .5), math.floor(sa * r - 24 + .5)
                    if y < 0: px[x, y] = 'k' if v - keep < .07 or age > .7 else 'r' if r > R - 9 and age < .45 and not late else 'w'
                for m, (u, v) in enumerate(ends_[:1 + me.level]):
                    r = lerp(u, v, k); x, y = math.floor(3 + ca * r + .5), math.floor(sa * r - 24 + .5)
                    if y < 0 and age < (.8, .5, .62)[m % 3] - .2 * late and noise2(round(g / 6), m, seed) > .2 + .3 * late: px[x, y] = 'W' if age < .4 else 'y'
        sc.put(Cell(px), me.x, me.y, shadow=False, z=.3)
    c.each.append(d)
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
def gust(c, me, x, y, R, f, power=1.):              # one beat: the grass goes down away from him, further behind, and what is loose flies with it
    lv = me.level; flat_grass(c, x, y, R, 56, 3, 0. if f > 0 else math.pi); blades(c, x, y, 3 + 4 * lv, 0 if f > 0 else 180, 175, 1.3 * power, R * .45, 1.1, lv)
