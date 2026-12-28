# shade_wing.py: chapter shade, the flight on the wyvern (12-28): his own wings are the weapon, one strikes while he stands on the other; blue fire in the cracks of his wing arms, the embers it sheds, the wind his wings make. used by shade.py only
import arena, him, sky
from sky_air import *
from shade_ground import *
from arena import COAT
arena.Each.blue = None                              # earth, grass and leather keep their colours: what burns is blue by hand
def lerp2(a, b, k): return lerp(a[0], b[0], k), lerp(a[1], b[1], k)
MANY = (12, 7, 4)                                  # frames from one ember to the next while he only breathes
HOME = 'home'                                      # this wing stands on the ground and bears him: his cloak, as at rest
def W3(a, f, va=None, vf=None, /, **k):
    """a pose of a blow, the coal is dark in it. near, far 1: that wing is thrown and goes by its numbers, HOME: it stays under him. open: how far he rears, only with both off the ground"""
    m = P(a if a is not HOME else (0, 0, 0, 0), f if f is not HOME else (0,) * 6, *((va, vf) if va is not HOME else ((0,) * 4, (0,) * 6))); n, r = a is not HOME, va is not HOME
    for on, u, v in ((n, 'wa', 'wf'), (r, 'va', 'vf')): on or [m.pop(q) for q in (u, v)]
    return {**m, 'near': float(n), 'far': float(r), 'tilt': 0., 'coal': 0., 'open': 1. if k.get('fly') else 0., **k}
RIM = lambda: 'n' if COAT == 'white' else 'k'
def cracks(px, lv, z, E, W, T, coal, t, far, skip):  # blue fire in his wing arm, crooked, two px wide, dark at its rim: 1 at the wrist, 2 up the arm too, 3 out along the first finger
    glow_ = coal * (.72 + .28 * math.sin(t * .23 + far * 2)); hot = 'W' if glow_ > .8 else 'y' if glow_ > .4 else 'b'; low = 'y' if glow_ > .6 else 'b'
    if far and lv < 3 or glow_ < .1: return
    for i, (A, B, u, l) in enumerate(((E, W, .4, 7), (E, W, -.02, 5), (W, T[0], .12, 9))[:lv]):
        d = math.dist(A, B) or 1; ax, ay = (B[0] - A[0]) / d, (B[1] - A[1]) / d; l = round(l * z)
        for j in range(-1, l + 1):
            s = (0, 1, 1, 0, -1, 0, 1, 0, 0)[(j + 3 * i) % 9] * .8; x, y = A[0] + ax * (d * u + j) - ay * s, A[1] + ay * (d * u + j) + ax * s
            for n in (-1, 1, 0):
                p = math.floor(x - ay * n + .5), math.floor(y + ax * n + .5)
                if p in px and not skip(p): px[p] = RIM() if n or not 0 <= j < l else hot if 1 <= j <= l - 2 else low
def claw(px, W, tip, l, far, skip, low=2):                 # a finger's end: a sickle of bone, black round it
    d = math.atan2(tip[1] - W[1], tip[0] - W[0]); o = {}; n = next((i for i in range(18) if (round(tip[0] - math.cos(d) * i), round(tip[1] - math.sin(d) * i)) in px), 99); tip = tip[0] - math.cos(d) * n, tip[1] - math.sin(d) * n      # half shut the skin ends before the bone does
    if n > 17: return
    for i in range(round(l) + 1): x, y = tip[0] + math.cos(d) * (i - 1), tip[1] + math.sin(d) * (i - 1); o[math.floor(x + .5), math.floor(y + .5)] = 's' if i < l * .4 or far else 'W'; i < l * .6 and o.setdefault((math.floor(x + .5 - math.sin(d)), math.floor(y + .5 + math.cos(d))), 'u' if i else 's')
    for p, c in o.items():
        if skip(p) or p[1] > low: continue
        px[p] = c; [px.setdefault((p[0] + i, p[1] + j), 'k') for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (p[0] + i, p[1] + j) not in o]
CLAW = (3.4, 4.4, 5.4)                             # px of the first finger's; at rest 1 shows one, 2 two, 3 three
LOOSE = dict(stream=7., rise=6., flare=7.)          # he wears them loose: the fingers stand off him, the hem hangs clear of the grass
class Wings(Dragon):
    """his own wings are the weapon (12-28): near far 0 .. 1 how far each is thrown, by wa wf (near) va vf (far): shoulder to elbow, elbow to wrist, three fingers, degrees and px; the other one bears him. qa qf: his left wing seen from the front or behind.
    coal 0 dark .. 1 breathing .. 2 blown bright. spots: far and near wing, elbow, wrist, finger ends. shed(n): embers out of the cracks"""
    def __init__(s, c, x, y, level, dir='right'):
        s.spots = []; s.air_ = []; s.due = 5; s.short = [0, 0]; s.black = False; a, f = FRONT_['c']
        super().__init__(c, x, y, level, dir, rest={**REST_['c'][level - 1], 'near': 0., 'far': 0., 'tilt': 0., 'coal': 1., **LOOSE, 'qa': tuple(map(float, a)), 'qf': tuple(map(float, f))}); s.shapes.append(s._throw); s.part('tail', lambda px, q, p: q.side and s._mark(px, q, 0)); s.part('wing', s._wing); c.each.append(s.embers)
    def play(s, *ks): s.m = {**s.rest, **s.m}; yield from super().play(*ks)      # a settled gait knows nothing of his thrown wings
    def go(s, *a, hold=None, **k):
        def loose(m, i): m = {**m, **{n: m[n] + v * .7 for n, v in LOOSE.items()}}; return hold(m, i) if callable(hold) else {**m, **(hold or {})}
        yield from super().go(*a, hold=loose, **k)
    def _throw(s, r, m, me):
        side = s.dir in ('right', 'left'); g = lambda n: s.m.get(n, s.rest[n]); s.spots = []; s.sh = r.near.sh
        for a, on, u, v in ((r.far, 'far', 'va', 'vf'), (r.near, 'near', 'wa', 'wf')):
            him.throw(a, g(u if side else 'qa'), g(v if side else 'qf'), max(0., min(1., g(on))), s.body, side, s.m['lift'], a is r.near)
            s.spots.append((a.el, a.kn, *a.tips))
        s.neck_ = [*r.neck, *r.trunk]
    def _mark(s, px, q, i):
        E, W, *T = s.spots[i]; far = i == 0 and q.side; on = s.m.get(('far', 'near')[i], 0) > .3; over = q.side and W[0] > s.sh[0] + 5 and on
        skip = (lambda p: False) if over or far or q.back or not on else (lambda p: any(math.hypot(p[0] - x, p[1] - y) < r + .5 for x, y, r in s.neck_)); z = him.Z[s.body]
        cracks(px, s.level, z, E, W, T, s.m.get('coal', 1.), s.c.t, far, skip)
        R = getattr(q, 'ribs', {}).get((far, 1) if q.side else (False, (1, -1)[i]))
        for j, rib in enumerate(R[:1:-1] if R else ()): (on or j < s.level) and not (far and not on) and claw(px, rib[1], rib[2], CLAW[s.level - 1] - .6 * j, far, skip, 2 + s.m['lift'])
    def _wing(s, px, q, p): q.side or s._mark(px, q, 0); s._mark(px, q, 1)
    def cell(s):
        q = super().cell(); d = s.m.get('tilt', 0); q = tilted(q, d * s.f, 15) if abs(d) > 2 else q; return Cell({p: 'k' for p in q.px}, True) if s.black else q
    def out(s, q):                                  # a point of a wing in the world: x, height
        x, y = q; a = math.radians(s.m.get('tilt', 0)); y += 15; x, y = x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a) - 15; return s.x + s.f * x, s.m['lift'] - y
    def shed(s, n=1, vx=0., vu=.25, far=None, spread=.5):
        for i in range(n):
            if not s.spots: return
            K = s.spots[random.randrange(2) if s.level > 2 else 1]; q = lerp2(K[0], K[1], random.uniform(.3, 1)) if s.level < 3 or random.random() < .6 else lerp2(K[1], K[2], random.uniform(0, .5)); x, up = s.out(q)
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
            ramp = 'WWyybn' if u < .35 else 'Wyybbn' if u < .65 else 'ybbnnn' if u < .88 else 'nnnnnn'; dx, dy = (vx / v, -vu / v) if v > .2 else (1, 0); o = {}
            for j in range(n if u < .85 else 1): o.setdefault((math.floor(-dx * j + .5), math.floor(-dy * j + .5)), ramp[j])
            if (seed % 3 == 0 or sinks) and u < .7: o.setdefault((0, 1) if abs(dx) > .5 else (1, 0), 'y' if sinks else 'b')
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
        X, H = s.me.x + s.me.f * s.me.sh[0], s.me.m['lift'] - s.me.sh[1] + 4; V = [(math.hypot(x - X, h - H), math.atan2(h - H, x - X)) for x, h in Q]; o = [Q[0]]
        for (r0, a0), (r1, a1) in zip(V, V[1:]): g = (a1 - a0 + math.pi) % math.tau - math.pi; o += [(X + lerp(r0, r1, i / 8) * math.cos(a0 + g * i / 8), H + lerp(r0, r1, i / 8) * math.sin(a0 + g * i / 8)) for i in range(1, 9)]
        return o
    def loose(s):
        T = [q for q in (s.round_(Q[-5:]) for Q in s.T.values()) if sum(math.dist(a, b) for a, b in zip(q, q[1:])) > 12]; s.T = {}
        if T: X = sum(q[-1][0] for q in T) / len(T); wisps(s.c, T, s.me.y, s.me.level, s.c.t, 1 if X > s.me.x else -1)
def sweep(c, me, far=False, seed=3):               # what a wing that goes across leaves for a moment: its own leather, torn into strips along its way, darker and thinner the older, one line of wind on each finger end
    T = []; t0 = c.t; at = [3, -24]
    def d(sc, t):
        if me.spots and t - t0 < 3: K = me.spots[0 if far else 1]; X0, Y0 = me.sh[0], me.sh[1] - 4; at[:] = X0, Y0; T.append([(math.hypot(x - X0, y - Y0), math.degrees(math.atan2(y - Y0, x - X0))) for x, y in (K[1], *K[2:])])
        if t - t0 > 4 or len(T) < 2: return
        px = {}; N = 0; late = max(0, t - t0 - 2); H = max(q[1] for q in T[-1][1:]); lo = min(q[1] for q in T[0][1:]); span = max(1, H - lo)
        for a, b in zip(T, T[1:]):
            a0, a1 = min(q[1] for q in a[1:]), max(q[1] for q in b[1:]); r0, r1 = max(q[0] for q in a[1:]), max(q[0] for q in b[1:]); i0, i1 = a[0][0], b[0][0]; ends_ = [(u[0], v[0]) for u, v in zip(a[1:], b[1:])]; n = max(1, round(abs(a1 - a0) * r1 / 45))
            for i in range(n):
                g = lerp(a0, a1, i / n); k = (i + .5) / n; age = (H - g) / span; R = lerp(r0, r1, k); I = lerp(i0, i1, k) + 5; ca, sa = math.cos(math.radians(g)), math.sin(math.radians(g)); keep = .16 + .8 * age ** .8 + .24 * late
                for j in range(round(max(0, R - I) * 2)):
                    r = I + j / 2; v = noise2(math.floor(r / 1.8), 4, seed) * .62 + .38 * noise2(math.floor(r / 1.8), math.floor(g / 9), seed)
                    if v < keep: continue
                    x, y = math.floor(at[0] + ca * r + .5), math.floor(at[1] + sa * r + .5)
                    if y < 0: px[x, y] = 'k' if v - keep < .07 or age > .7 else 'r' if r > R - 9 and age < .45 and not late else 'w'
                for m, (u, v) in enumerate(ends_[:1 + me.level]):
                    r = lerp(u, v, k); x, y = math.floor(at[0] + ca * r + .5), math.floor(at[1] + sa * r + .5)
                    if y < 0 and age < (.8, .5, .62)[m % 3] - .2 * late and noise2(round(g / 6), m, seed) > .2 + .3 * late: px[x, y] = 'W' if age < .4 else 'y'
        if COAT == 'white': px = {p: dict(k='b', w='y').get(v, v) for p, v in px.items()}
        sc.put(Cell(px, True), me.x, me.y, shadow=False, z=.3)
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
