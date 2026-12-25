# wings_parts.py: what the chapter wings is made of: his wings by level with poses of their own, gust, splash, flare, the dust devil. used by wings.py only
from arena import *
from wings_air import *
from red import leaf, lay, mass, mix
lerp2 = lambda a, b, k: tuple(lerp(p, q, k) for p, q in zip(a, b))
EX = dict(up=0., sweep=0., fsweep=0., low=0., gate=0., wrap=0., heat=0., glow=0.)
def K(pose, n, go=0, how='out', side=0): return Key({**EX, **pose}, n, go, how, side)
# wrist, then blade tips, from the shoulder, grown px; near and far wing, and his left half from the front
SIDE_ = dict(up=([(-5, -18), (3, -45), (-13, -43), (-26, -33)], [(6, -18), (18, -42), (6, -45), (-6, -40)]),
             sweep=([(19, -7), (45, 3), (41, 10), (31, 15)], [(21, -13), (46, -6), (43, 3), (36, 9)]),
             low=([(18, 1), (40, 9), (31, 14), (20, 15)], [(22, -3), (42, 3), (36, 8), (27, 11)]))
COVER = dict(gate=[(23, -12), (38, 4), (32, 13), (24, 17), (15, 18)], wrap=[(24, -12), (45, 5), (39, 13), (29, 17), (19, 18), (9, 17)])
FRONT_ = dict(up=[(12, -20), (17, -44), (28, -36), (32, -24)], sweep=[(15, 2), (24, 16), (18, 20), (11, 20)], low=[(16, 3), (25, 14), (18, 17), (11, 17)])
FCOVER = dict(gate=[(17, -12), (15, 12), (10, 17), (4, 19), (-1, 18)], wrap=[(21, -14), (22, 8), (17, 18), (10, 22), (4, 23), (-1, 22)])
def plus(p, q): return p[0] + q[0], p[1] + q[1]
def _leaf(a, b, wide, bow, tone, at):
    dx, dy = b[0] - a[0], b[1] - a[1]; d = math.hypot(dx, dy) or 1; nx, ny = -dy / d, dx / d; p = lambda u, r: (a[0] + dx * u + nx * bow * math.sin(math.pi * u), a[1] + dy * u + ny * bow * math.sin(math.pi * u), r * wide / 2)
    return mass([p(0, .6), p(.3, 1), p(.6, .8), p(.84, .44), p(1, .1)], tone, at, 7 if d < 12 else 26)
class Drake(Dragon):
    """him with his wings as the weapon; Key numbers of his own: up (raised), sweep and fsweep (near, far thrown ahead), low (pressed to the ground ahead), gate, wrap (shut before him), heat (light in the gaps 0 to 3), glow"""
    def __init__(s, c, x, y, level, dir='right'):
        super().__init__(c, x, y, level, dir, rest=dict(EX)); s.shapes.append(_posed); s.part('wing', _dress); s.part('wing', _covered); s.each_ = c.each.append(s._lives); s.shed = True; s.gaps = 0
    def play(s, *ks): s.m = {**EX, **s.m}; yield from super().play(*ks)
    def go(s, *a, **k): s.m = {**EX, **s.m}; yield from super().go(*a, **k)
    def spot(s, name):                              # the kit's spot() falls over a pose that is still of the other view when he has just turned
        if (s.dir in ('right', 'left')) != hasattr(s.p, 'trunk'): s.cell()
        return super().spot(name)
    def cell(s):                                    # a long blade laid with 7 points shows ribs of single px: finer, but only while the wings are not in one of the settled poses
        old = red.leaf; red.leaf = _leaf if s.m.get('fly', 0) > .1 or any(s.m.get(n, 0) > .02 for n in ('up', 'sweep', 'fsweep', 'low', 'gate', 'wrap')) else old
        try: return super().cell()
        finally: red.leaf = old
    def tip(s):                                     # where the near wing's longest blade ends, his own frame
        p, A = s.p, red.AGE[s.level]; q = p.cover[1] if getattr(p, 'cover', None) else p.tips[0]; return q[0] * A[0], q[1] * A[1]
    def _lives(s, sc, t):                           # dust out of the frayed edge, sparks off the veins
        if s.hidden or not s.shed or s.m['lift'] > 60: return
        busy = abs(s.vx) > .5; n = (4, 5, 3)[s.level - 1] - busy
        if t % n == 0 and s.dir in ('right', 'left'):
            q = s.world(s.spot(f'wing{random.choice((1, 2, 3))}')); hot = s.level == 3 or s.level == 2 and random.random() < .3
            if q[2] > 1: s.c.bit(q[0], q[1] - 1, q[2], -.25 * s.f + random.uniform(-.2, .2), 0, .1 if hot else -.05, .015 if hot else .05, 22, 'ember' if hot else 'dirt', shape='flake', sway=.3, rest=8, glow=hot)
def round_(p, q, k, c, d):                            # from p round c to q round d, over the top: a wing turns, it never shrinks through itself
    f = lambda v, o: (math.hypot(v[0] - o[0], v[1] - o[1]), (math.degrees(math.atan2(v[1] - o[1], v[0] - o[0])) + 270) % 360 - 270); (r, a), (s, b) = f(p, c), f(q, d); a -= 360 if a > 110 else 0; b -= 360 if b > 110 else 0; r, a = lerp(r, s, k), math.radians(lerp(a, b, k)); e = lerp2(c, d, k); return e[0] + r * math.cos(a), e[1] + r * math.sin(a)
def turned_(N, P, k, root): W = round_(N[0], P[0], k, root, root); return [W] + [plus(W, (lambda v: (v[0], v[1]))(round_((q[0] - N[0][0], q[1] - N[0][1]), (g[0] - P[0][0], g[1] - P[0][1]), k, (0, 0), (0, 0)))) for q, g in zip(N[1:], P[1:])]
RESTING = (((1.12, -4), (1.2, 4), (1.1, 8)), ((1.5, 26), (1.34, 12), (1.1, 0)), ((1.3, 34), (1.36, 16), (1.3, 2)))      # how he carries them: longer by, lifted by degrees: 1 they trail, 2 a raised hooked wing, 3 a fan
def turn2(x, y, z, a): a = math.radians(a) * (1 if x < 0 else -1); return z * (x * math.cos(a) - y * math.sin(a)), z * (x * math.sin(a) + y * math.cos(a))
def _posed(o, m, me):
    lv, g = me.level, m.get
    if 'off_wing' in o or 'trunk' in o:
        r = o['root']; N = [o['wrist'], *o['tips']]; F = o.get('off_wing') or [plus(N[0], (4, -1))] + [plus(q, (5, -2)) for q in N[1:]]; grow = (1.0, 1.1, 1.16)[lv - 1]; N = [N[0]] + [plus(N[0], ((q[0] - N[0][0]) * grow, (q[1] - N[0][1]) * (grow if q[1] < -8 else 1))) for q in N[1:]]
        for n, (a, b) in SIDE_.items():
            k, h = g(n, 0), g('fsweep' if n == 'sweep' else n, 0)
            z = (1.32, 1.14, 1)[lv - 1]; far_ = lambda T: [plus(r, T[0])] + [plus(r, plus(T[0], ((q[0] - T[0][0]) * z, (q[1] - T[0][1]) * (z if q[1] < 0 else 1)))) for q in T[1:]]
            if k: N = turned_(N, far_(a), k, r)
            if h: F = turned_(F, far_(b), h, r)
        T = COVER; o['off_wing'] = F
    else: r = o['sh'][:2]; N = [o['wrist'], *o['tips']]; T = FCOVER; N = _mixed(N, r, g, FRONT_)
    q = max(0, 1 - 3 * max(abs(g(n, 0)) for n in ('fly', 'wing', *EX) if n != 'heat' and n != 'glow'))
    if q and ('off_wing' in o or 'trunk' in o): N = [N[0]] + [lerp2(p, plus(N[0], turn2(p[0] - N[0][0], p[1] - N[0][1], *RESTING[lv - 1][i])), q) for i, p in enumerate(N[1:])]
    if lv == 3: N.append(plus(N[-1], ((N[-1][0] - N[-2][0]) * .55, (N[-1][1] - N[-2][1]) * .4)))
    k = max(g('gate', 0), g('wrap', 0)); o['cover'] = None
    if k > .02:
        P = T['wrap'] if g('wrap', 0) >= g('gate', 0) else T['gate']; n = len(P); base = N + [N[-1]] * (n - len(N)); C = [lerp2(p, plus(r, q), k) for p, q in zip(base, P)]
        if k > .3: o['cover'] = C; N = [r] * len(N); 
        else: N = C
        if 'root' in o and k > .3: o['off_wing'] = [plus(C[0], (3, -2))] + [plus(q, (4, -2)) for q in C[1:4]]
    o['wrist'], *o['tips'] = N; o['broad'] = o.get('broad', 1) * (1, 1.06, 1.2)[lv - 1]
def _mixed(N, r, g, T):
    for n, a in T.items():
        if g(n, 0): N = [lerp2(p, plus(r, q), g(n)) for p, q in zip(N, a)]
    return N
def spines(root, wrist, tips, s=1, bow=1.5):
    for i, tip in enumerate(tips):
        v = i / max(1, len(tips) - 1) * .75; a = mix(wrist, root, v); dx, dy = tip[0] - a[0], tip[1] - a[1]; d = math.hypot(dx, dy) or 1; nx, ny = -dy / d, dx / d; A = red.K
        yield i, d, (lambda u, off=0, a=a, dx=dx, dy=dy, nx=nx, ny=ny: (math.floor((a[0] + dx * u + nx * (bow * math.sin(math.pi * u) + off)) * s * A[0] + .5), math.floor((a[1] + dy * u + ny * (bow * math.sin(math.pi * u) + off)) * A[1] + .5)))
def dress(px, me, root, wrist, tips, s=1, bow=1.5, veins=True, covered=False):
    lv, t, A = me.level, me.c.t, red.K; warm = me.m['hot'] * .3 + me.m.get('glow', 0)
    for i, d, at in spines(root, wrist, tips, s, bow):
        if d < 5: continue
        if lv == 1:                                 # frayed: a tear in the edge, threads at the tip
            x, y = at(.62, 1.6); [px.__setitem__(q, 'k') for q in ((x, y), at(.54, .6)) if q in px]; x, y = at(1); wag = round(1.2 * math.sin(t * .22 + i * 1.7)); w_ = 1 if s > 0 else -1; g = {(x - w_, y + 1): 'r', (x - 2 * w_, y + 1): 'w', (x - 3 * w_, y + 2): 'w', (x - (4 + (wag > 0)) * w_, y + 2 + (wag >= 0)): 'u'}
            if y + 3 < 0: lay(px, g)
        if lv == 2 and i < 3:                       # holes, light behind them, they glimmer one after another
            x, y = at((.5, .56, .5)[i]); c = 'W' if warm > 1.4 else 'os'[math.sin(t * .16 - i * 1.6) + warm * .6 > .1]
            if all((x + a, y + b) in px for a in (-1, 2) for b in (-1, 2)): lay(px, {(x, y): c, (x + 1, y): c, (x + 2, y): 'o', (x, y + 1): 'o', (x + 1, y + 1): 'o'})
        if lv == 3 and veins:                       # a vein down each blade, the light runs out to the tip; the edge is whetted
            for j in range(3, 23):
                u = j / 24; q = at(u, .2); p_ = math.sin(t * .2 - u * 5 - i * .7) + warm * .7
                if px.get(q) in ('r', 'w'): px[q] = 'W' if p_ > 1.5 else 's' if p_ > .3 else 'o' if p_ > -.85 else 'u'
            for u in (.92, 1.): q = at(u); px[q] = 's'
    if me.gaps and not getattr(me.p, 'cover', None) and not covered:                      # what the gate took glows on between the folded blades, till it is spent
        for i, d, at in list(spines(root, wrist, tips, s, bow))[:me.gaps]:
            for j in range(9, 25):
                q = at(j / 24, 1.7); g_ = .5 + .5 * math.sin(t * .24 - j * .3 - i * 2)
                if q in px and d >= 5: px[q] = 'W' if g_ > .85 and j > 14 else 's' if g_ > .3 or j > 18 else 'o'
    if lv > 1:                                      # the hook at the wrist, 3 two of them
        x, y = wrist[0] * s, wrist[1]; dx, dy = (wrist[0] - root[0]) * s, wrist[1] - root[1]; d = math.hypot(dx, dy) or 1; dx, dy = dx / d * .7, dy / d * .7 - .55; way = 1 if s > 0 else -1; dx, dy = (.75 * way, .12) if covered else (dx, dy)
        lay(px, mass([(x, y, 1.9), (x + dx * 4, y + dy * 5, 1.7), (x + dx * 7 + way * 2, y + dy * 9, 1.2), (x + dx * 7 + way * 6.5, y + dy * 10, .5)], 'suw', (-.3, -1)))
        lv == 3 and lay(px, mass([(x + dx, y + dy * 2, 1.4), (x - dx * 2 - way * 3, y + dy * 5, 1.2), (x - way * 6, y + dy * 6, .4)], 'suw', (-.3, -1)))
def _dress(px, q, p):
    if getattr(p, 'cover', None): return
    if q.side: dress(px, q.me, p.root, p.wrist, p.tips)
    else:
        for s in (1, -1): dress(px, q.me, (p.sh[0], p.sh[1] - 2), p.wrist, p.tips, s, 1.)
def _covered(px, q, p):
    if not getattr(p, 'cover', None): return
    me = q.me; W, *T = p.cover; heat = me.m.get('heat', 0); t = me.c.t
    for s in ((1,) if q.side else (1, -1)):
        root = p.root if q.side else (p.sh[0], p.sh[1] - 2); red.wing(px, q, root, W, T, 8.4 * (1, 1.05, 1.1)[q.lv - 1], 2.2, s=s, turned=s > 0 and not q.side); dress(px, me, root, W, T, s, 2.2, veins=False, covered=True)
        S = list(spines(root, W, T, s, 2.2))
        for j, (a, b) in enumerate(zip(S, S[1:])):  # the gaps between the blades: lit ones burn
            k = min(1, heat - j)
            if k <= .05: continue
            top = .62 - .42 * k + .12 * soft(t * .5, j * 7); lit = {}
            for u in range(round(top * 40), 41):
                u /= 40; x0, y0 = a[2](u); x1, y1 = b[2](u); x, y = (x0 + x1) / 2, math.floor((y0 + y1) / 2 + .5); w = min(1.4, .3 + (u - top) * 4 * k * (.75 + .5 * soft(j * 9, y * .5 - t * .9, 3)))
                for e in range(-math.ceil(w), math.ceil(w) + 1):
                    if abs(e) <= w: lit[math.floor(x + e + .5), y] = 'W' if abs(e) < w * .4 and k > .5 and u > top + .16 else 's' if abs(e) < w * .8 else 'o'
            lay(px, {v: n for v, n in lit.items() if v[1] < 1})
        for a in S[:min(len(S), math.ceil(heat) + 1)] if heat > .05 else ():      # a dark blade on both sides of every lit gap: so they are counted
            for u in range(14, 41):
                x, y = a[2](u / 40)
                for e in (-1, 0, 1):
                    if (x + e, y) in px and y < 1: px[x + e, y] = 'n' if e == -s else 'k'
def whole_(px):                                     # no lone px, no pin holes
    out = {q: v for q, v in px.items() if sum((q[0] + a, q[1] + b) in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 1}
    for x, y in list(out):
        q = (x + 1, y)
        if q not in out and (x + 2, y) in out: out[q] = out[x, y]
    return out
def falls(c, f, late=0):                            # who was in the air breaks where he lands
    yield; yield
    while f.lift > 0 or f.grip: yield
    yield from wait(late); f.wreck()
class Devil:
    """a dust devil that is a spinning top. size 1 to 3, whip(dx, dy) makes it grow and go, small foes ride in it; fan: it stays; claps flat: clap(); round: it stands round him"""
    H = (0, 17, 30, 44); R = (0, 7, 12, 17)
    def __init__(s, c, x, y, lv, most=3):
        s.c, s.x, s.y, s.lv, s.most = c, x, y, lv, most; s.size, s.z = 1, .2; s.vx = s.vy = 0.; s.p = 0.; s.power = 60; s.ride = []; s.alive = True; s.gone = 0; s.fan = False; s.round = False; s.lean = 0.; s.wait = {}; c.each.append(s.draw); s.seed = random.randrange(99); s.hot = False; s.boom = False
        c.puff_dust(x - 4, y, 7, -1, 1); c.puff_dust(x + 4, y, 7, 1, 1)
    def whip(s, dx, dy=0, v=5.2, grow=1):
        s.size = min(s.most, s.size + grow); s.vx, s.vy = dx * v, dy * v * .6; s.power = 74; s.hot = s.lv == 3 and s.size == 3; s.c.puff_dust(s.x, s.y, 6 + 2 * s.size, -dx or 1, s.lv, life=16)
    @property
    def r(s): z = min(2.999, max(0, s.z)); i = int(z); return lerp(s.R[i], s.R[i + 1], z - i) * (1.9 + .24 * s.z if s.round else 1)
    @property
    def h(s): z = min(2.999, max(0, s.z)); i = int(z); return lerp(s.H[i], s.H[i + 1], z - i) * (1.1 if s.round else 1)
    def take(s, f): f.hit(s.vx * .3, 0, 0, 20, scrap=True); f.grip = s; s.ride.append([f, (s.ride[0][1] + len(s.ride) * 2.1) if s.ride else 0., 0, f.x - s.x])
    def out(s, power=3.2, up=3.6, kill=True):
        for i, (f, a, n, _) in enumerate(s.ride): f.grip = None; w = 1 if f.x >= s.x else -1; f.z = 0; f.vx = w * power; f.vy = (.5, -.5, 0)[i % 3]; f.vu = up; f.lift = max(1, f.lift); f.stunned = 40; kill and s.c.go(falls(s.c, f))
        s.ride = []
    def clap(s, f=1):                               # flat: one ahead, one aside, never one stack
        for i, (g, *_) in enumerate(s.ride): w = (1, 1, -1)[i % 3] * f; g.grip = None; g.z = 0; g.x = s.x + (16, 5, -14)[i % 3] * f; g.y = s.y + (-3, 7, 4)[i % 3]; g.vx = (4.4, 2.3, -3.4)[i % 3] * f; g.vy = (-.5, 1.1, .5)[i % 3]; g.vu = (2.2, 2.9, 2.5)[i % 3]; g.lift = max(8, min(16, g.lift)); g.stunned = 40; s.c.go(falls(s.c, g))
        s.ride = []; s.alive = False; s.gone = 3
    def step(s):
        s.p += (.09 + .028 * s.z) * (1.5 if s.power > 50 else 1 if s.power > 20 else .5); s.z += (s.size - s.z) * .25; s.x += s.vx; s.y += s.vy; s.vx *= .93; s.vy *= .93; s.lean += (s.vx * 1.6 - s.lean) * .2
        if not s.fan and not s.round: s.power -= 1
        if s.power <= 0 and s.boom: s.out(2.2, 3.); splash(s.c, s.x, s.y, 30, 20, 1, 16, clear=4); burnt(s.c, s.x, s.y + 1, 14, 5, 50); s.alive = False; s.gone = 2; return
        if s.power <= 0: s.out(1.2, 1.2, False); s.alive = False; s.gone = 14; s.c.puff_dust(s.x - 5, s.y, 9, -1, 1); s.c.puff_dust(s.x + 5, s.y, 9, 1, 1)
        for f in s.c.foes:
            if f.hidden or f.grip or s.wait.get(f, 0) > s.c.t: continue
            if abs(f.x - s.x) < s.r + f.w * .55 and abs(f.y - s.y) < 12:
                w = 1 if f.x >= s.x - s.vx * 2 else -1
                if f.big: f.hit(4.5 * w if abs(s.vx) > 1 or s.round else 1.6 * w, 0, 0, 12, size=.7); s.wait[f] = s.c.t + 9; s.vx *= .35; s.boom and s.c.go(after(4, iter_(lambda f=f: f.wreck(3, 24, w))))
                elif s.size >= 2 and f.lift < 2: s.take(f)
                else: f.hit(2.4 * w, .3, 1.4, 12, size=.7); s.wait[f] = s.c.t + 14
        for e in s.ride:
            f = e[0]; e[1] += .34; e[2] += 1; u = min(1, e[2] / 6); up = s.h * (.3 + .13 * (s.ride.index(e) % 3) + .06 * math.sin(e[1] * .5)) * u; f.x = s.x + s.lean * .4 + lerp(e[3], math.cos(e[1]) * (s.r * .75 + 6 if not s.round else max(42, s.r + 6)), u); si = math.sin(e[1]); f.y = s.y + (.01 if not s.round else lerp(0, 5 + 9 * si, u)); f.lift = up if not s.round else lerp(up, 9 - 8 * si, u); f.z = (4 if si > 0 else -3) if not s.round else (6 if si > 0 else -9); f.dir = 'left' if math.sin(e[1]) > 0 else 'right'; f.stunned = 12
        if s.c.t % 4 == 0: s.c.burst('ember' if s.hot else 'dirt', s.x, s.y, 1, 2, 1.8, 90, 360, lift=1.1, life=14, shape='chip', streak=0, glow=s.hot)
        if abs(s.vx) + abs(s.vy) > 1.2 and s.c.t % 2 == 0: s.hot and noise2(s.c.t, 3, s.seed) < .4 or (burnt if s.hot else scuffed)(s.c, s.x + random.uniform(-3, 3), s.y + 1 + random.uniform(-3, 3), random.uniform(3, 9) if s.hot else 3 + s.size)
    def draw(s, sc, t):
        if s.alive: s.step()
        elif s.gone <= 0: return
        else: s.gone -= 1; s.z *= .8
        H, R = s.h, s.r; back, front = {}, {}; tired = max(0, 1 - s.power / 30) if not s.fan and not s.round else 0; turns = 1.5 + .45 * s.z
        for b in range(0, round(H) + 4):
            k = b / max(1, H); r = (R * (.2 + .95 * k ** .85) if not s.round else R * (.86 + .3 * k)) * (1 + .13 * math.sin(b * .8 + s.p * 9)); ox = s.lean * k + (1.2 + 3.6 * tired) * math.sin(s.p * 4 + k * 3.4) * k
            for a in range(-math.ceil(r), math.ceil(r) + 1):
                u = a / max(.6, r)
                if abs(u) > 1 or s.round and k <= .13 and noise2(math.floor((a - s.p * 40) / 5), b, s.seed) < .62: continue
                th = math.asin(max(-1, min(1, u))) / math.tau; w = k * turns; wide = (.62 if not s.round else .42) - .2 * tired; f = soft(th * 14 + s.p * 9 + 50, b * .6, s.seed); tear = max(0, k - .72) * 1.5
                x = math.floor(a + ox + .5); A = (w - th + s.p + (u * u) * .06) % 1; B = (w + th + .5 + s.p) % 1
                if A < wide - tear * f * .9 - (.18 if f < .25 else 0):
                    g = A / wide; (back if s.round and k > .13 else front)[x, -b if not s.round else math.floor((7 if k <= .13 else -7) * (1 - u * u) ** .5 - b + 2.5 * f)] = _heat(k + .25 * f - .1 * (g < .4) + .22 * s.round + .5 * (s.round and k <= .13)) if s.hot and (not s.round or f > .5 - .3 * (k < .2)) else 'o' if s.lv > 1 and f > (.74, .66)[s.lv - 2] and g < .4 else 'u' if g < .62 + .3 * (f - .5) else 'w'
                elif B < wide - tear and not (s.round and f < .4): back.setdefault((x, -b if not s.round else math.floor(-7 * (1 - u * u) ** .5 - b + 2.5 * f)), 'o' if s.hot and B < .12 else 'w')
        front = whole_(front); back = whole_(back)
        if back: sc.put(Cell(ink(back) if s.hot and not s.round else back, True), s.x, s.y - 6 * s.round, lift=-6 * s.round, shadow=False, z=-4 if s.round else -2)
        if front: sc.put(Cell(ink(front) if s.hot and not s.round else front, True), s.x, s.y + 1 + 5 * s.round, shadow=False, z=3)
        sc.flat(Cell({(a, b): 'g' for a in range(-round(R) - 2, round(R) + 3) for b in range(-2, 4) if (a / (R + 1)) ** 2 + (b / 3.) ** 2 < 1}), s.x, s.y)
def _heat(k): return 'W' if k < .24 else 's' if k < .5 else 'o' if k < .9 else 'u'
def scuffed(c, x, y, r, life=44):                    # turf ground off where it danced
    t0 = c.t; seed = random.randrange(99); px = {(a, b): 'u' if soft(a, b, seed) > .62 else 'g' for a in range(-round(r), round(r) + 1) for b in (-1, 0, 1) if soft(a + 7, b * 2, seed) > .3 + .4 * abs(a) / r}; c.until = max(getattr(c, 'until', 0), t0 + life)
    c.each.append(lambda sc, t: t - t0 < life and sc.flat(Cell({q: v for q, v in px.items() if t - t0 < life - 14 or noise2(*q, seed) > (t - t0 - life + 14) / 14}), x, y))

# ---- his deeds
def beat(me, do, wind=7, go=4, back=8, reach=None):                    # both wings raised, thrown ahead: do() on the frame they are ahead
    c = me.c; yield from me.play(K(dict(up=1, chest=(-3, -1), head=(-4, -3), hip=(-1, 1.5), tail=.3, mane=.2, hot=1), wind, how='both')); me.smear_on()
    yield from me.play(K(dict(up=.35, sweep=.65, fsweep=.6, chest=(2, 1), head=(1, 1), hip=(1, 0), tail=.6, hot=1.6, glow=.5), 2, go * .6, 'line')); do()
    yield from me.play(K(dict(sweep=.8, fsweep=.8, low=.3, chest=(4, 3), head=(4, 4), hip=(1, 0), tail=.8, hot=2, glow=1), 1, go * .4)); yield from me.play(K(dict(sweep=.35, fsweep=.35, low=.7, chest=(4, 4), head=(4, 5), hip=(1, 0), tail=.5, hot=1.5), 4)); me.smear_off(); yield from me.settle(back)
def fan(me, n, each=None):                                             # both wings beat small and fast before him, one after the other
    for i in range(n):
        u = math.sin(i * .9); q = min(1, (i + 1) / 5); a = me.m if i == 0 else None; m = {**EX, **gait.REST, 'sweep': .62 + .3 * u, 'fsweep': .62 - .3 * u, 'low': .15, 'chest': (2, 1 + u), 'head': (0, -1 - .6 * u), 'tail': .3, 'hot': 1.2, 'swing': 2 * math.sin(i * .3)}; me.calm = False; me.breath = (0, 0)
        if i < 5: m = {k: tuple(lerp(p, r, q) for p, r in zip(me.m.get(k, v), v)) if isinstance(v, tuple) else lerp(me.m.get(k, 0.), v, q) for k, v in m.items()}
        me.m = m; i % 6 == 2 and me.c.puff_dust(me.x + 26 * me.f, me.y + 2, 5, me.f, me.level, life=11); each and each(i); yield
def whirl(me, n, slow=3.0, fast=1.6, each=None, u0=0):                 # he turns himself, wings open: four views, faster and faster
    D = ('right', 'down', 'left', 'up'); u = u0
    for i in range(n):
        me.calm = False; me.breath = (0, 0); u += 1 / lerp(slow, fast, i / n); me.dir = D[int(u) % 4]; side = me.dir in ('right', 'left'); me.m = {**EX, **gait.REST, 'fly': .85, 'beat': .12 * math.sin(i * .8) - .05 * side, 'trail': .1, 'chest': (0, 1), 'head': (2, 2), 'tail': .8, 'hot': 2, 'glow': 1.2, 'mane': .3, 'fn': (0, 2 * (i % 4 < 2)), 'hn': (0, 2 * (i % 4 > 1))}; each and each(i); yield
def hook(me, which, foes, pull=3.0, last=False):                        # one wing or both reach out and rake in, whoever hangs on the hook comes along
    c = me.c; a, b = which in ('near', 'both'), which in ('far', 'both'); up = dict(up=.7 if a else .15, sweep=0, fsweep=0); side = 1 if which == 'near' else -1 if which == 'far' else 0
    yield from me.play(K(dict(up, chest=(-3, 0), head=(-3, -2 + side), hip=(-1, 1), tail=.2, hot=1), 6, how='both')); me.smear_on(); yield from me.play(K(dict(sweep=a * 1., fsweep=b * 1., chest=(4, 2), head=(3, 2), hip=(1, 0), tail=.7, hot=1.7, glow=.6), 2, 5, 'line'))
    for f in foes(): f.hit(-me.f * min(pull, max(0, ((f.x - me.x) * me.f - 34 - f.w * .4) / 5)) if not last else 2.5 * me.f, (me.y - f.y) * .06, .8 if not last else 3, 20, cut=-30 if a else 30, size=1 + .4 * last); c.stop = 2 if last else 1
    yield from me.play(K(dict(sweep=a * .55, fsweep=b * .55, low=.35 * a, chest=(1, 3), head=(0, 3), hip=(0, 1), tail=.4, hot=1.4), 5, -2)); me.smear_off()
def iter_(fn): fn(); yield
def shut(me, inside, throbs=2, go=9, stages=0, after_=None):              # the wings close round who stands there
    c = me.c; yield from me.play(K(dict(up=1, chest=(-3, -2), head=(-3, -5), hip=(-2, 2), tail=.4, grin=1, hot=1.4), 7, how='both')); yield from me.play(K(dict(gate=.5, wrap=.55, sweep=.4, chest=(3, 1), head=(0, 2), tail=.8, heat=0), 2, go * .7, 'line'), K(dict(wrap=1, chest=(4, 3), head=(-3, 7), hip=(1, 1), tail=1, heat=0), 2, go * .3)); T = inside()
    for f in T: f.hit(0, 0, 0, 10); f.held_ = True; f.x, f.y = me.x + 25 * me.f, me.y - 1; f.hidden = True
    if T: c.jolt = 3; c.puff_dust(me.x + 14 * me.f, me.y, 8, -me.f, me.level); c.puff_dust(me.x + 36 * me.f, me.y, 8, me.f, me.level)
    me.kept = T
def throb(me, n, heat, hop=1.0):                                          # inside it goes on: light comes and goes in the gaps, the leather jumps
    base = dict(wrap=1, chest=(4, 3), head=(-3, 7), hip=(1, 1), tail=1)
    for i in range(n):
        u = max(0, math.sin(i / 9 * math.pi * 2 - .6)) ** .7; j = (i % 9 in (2, 3)); me.calm = False; me.m = {**gait.REST, **EX, **base, 'heat': heat * (.45 + .55 * u), 'chest': (4 + 2 * j * hop, 3 - 1.5 * j * hop), 'hip': (1, 1 + j), 'hot': u * 2, 'tail': 1 - .3 * u, 'swing': 3 * math.sin(i * .7), 'glow': u}; me.tremble = 1 if j else 0
        if i % 9 == 2: me.c.burst('ember', me.x + 25 * me.f, me.y, 2, 3 + round(2 * heat), 1.8, 90, 360, lift=.8, life=14); me.c.puff_dust(me.x + (38 if i % 2 else 12) * me.f, me.y + 1, 5, me.f if i % 2 else -me.f, me.level, life=12); me.c.jolt = max(me.c.jolt, 2 if me.kept else 0)
        yield
    me.tremble = 0
def thrown_open(me, L=0, power=3.0, hold=8, high=30):                              # both wings off again; L px of fire come out
    c = me.c; yield from me.play(K(dict(wrap=1, chest=(1, 4), head=(-4, 7), hip=(-1, 2), tail=.6, heat=3 if L else 0, hot=2), 3, -2)); yield from me.play(K(dict(up=.9, sweep=.35, fsweep=.1, chest=(1, -3), head=(1, -7), hip=(-1, 2), tail=.9, mane=.5, grin=1, hot=2, glow=1.4), 2, 0, 'line'))
    for i, f in enumerate(me.kept): f.hidden = False; f.held_ = False; f.x += (0, 9, -7)[i % 3] * me.f; f.y += (0, 4, -4)[i % 3]; f.wreck(power + .6, way=me.f)
    if L: x, y, f_ = me.x + 22 * me.f, me.y, me.f; blaze(c, x, y - 4, f_, L, high, 17, z=-.8, roots=(4, 11, 19)[:max(1, me.gaps or 3)]); [c.go(after(4 + 2 * i, iter_(lambda i=i: burnt(c, x + f_ * L * (.16 + .25 * i), y + (1, 4, 0, 3)[i], L * (.1, .16, .12, .08)[i], 3.4, 50)))) for i in range(4)]
    if L > 40:                                        # all who stand in the blast
        for f in ahead(c, L + 14, 18):
            if f not in me.kept: f.held_ = True; c.go(after(2, iter_(lambda f=f: f.hit(3 * me.f, 0, 1.4, 20, size=1.4)))); c.go(after(7, iter_(lambda f=f: f.wreck(3, 24 if f.big else 12, way=me.f))))
    me.gaps = 0
    me.kept = []; yield from me.play(K(dict(up=1, chest=(-1, -4), head=(0, -8), hip=(-1, 2), tail=.7, mane=.6, grin=1, hot=2, glow=1.2), hold)); yield from me.settle(9)
STEP = 12
def aloft_shadow(me):                                                     # what lies under him is what he will hit: a dragon's shadow, sharp and dark the higher he is
    c = me.c; me.shadow_ = True; me.strike = 0; me.aim = None
    def d(sc, t):
        h = me.m['lift']; me.shadow_ = h < 3
        if h < 3: return
        R = me.strike or 14; x, y = me.aim or (me.x, me.y); w = .9 + .1 * math.sin(t * .5); px = {}
        for a in range(-round(R), round(R) + 1):
            for b in range(-round(R * .42) - 1, round(R * .42) + 2):
                q = abs(a) / R; e = b / (R * .42); wing_ = (1 - q) * .75 + .25 * abs(math.sin(q * 9.4)) * (q > .3); lead = -.55 + q * .9
                if -.8 + q * .6 - .2 * (q < .1) <= e <= -.05 + wing_ * w + .25 * max(0, 1 - q / .14): px[a, b] = 'k' if me.dark > 1 else 'n' if h > 60 or me.dark else 'g'
        rim_ = {p: 'g' if (h > 60 or me.dark) and any((p[0] + i, p[1] + j) not in px for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))) else v for p, v in px.items()}; sc.flat(Cell(rim_), x, y)
    me.dark = False; c.each.append(d)
RADIUS = (15, 21, 29, 40)
def climb(me, step, push=True, n=5):                                        # one beat, one step higher; who is below is pressed outward
    c = me.c; h0 = me.m['lift']; low_ = h0 < 2; yield from me.play(K(dict(fly=1, beat=1, trail=-.15, chest=(0, 3 if low_ else 1), hip=(0, 3 if low_ else 0), head=(0, -2), tail=.1, lift=max(0, h0 - 2), hot=1), n + 2 * low_, how='both')); me.strike = RADIUS[step]
    for i in range(4):
        for f in c.foes:
            if push and i == 1 and not f.hidden and abs(f.x - me.x) < RADIUS[step] + 14 and abs(f.y - me.y) < 16: w = 1 if f.x >= me.x else -1; f.hit((3.4 + step * .5) * w, .4 if f.y > me.y else -.4, 1.2, 16, size=.6)
        if i == 1: gust(c, me.x, me.y, 'right', 26 + 8 * step, me.level, 1, .8); gust(c, me.x, me.y, 'left', 26 + 8 * step, me.level, 1, .8); c.puff_dust(me.x, me.y, 8 + 2 * step, 1, me.level)
        yield from me.play(K(dict(fly=1, beat=1 - 2 * EASE['out']((i + 1) / 4), trail=.3, chest=(1, -1), head=(1, 1), tail=.7, hot=1.7, glow=.8, fn=(-1, 1), ff=(-1, 1), hn=(-3, 0), hf=(-3, 0), lift=lerp(h0, step * STEP, EASE['out']((i + 1) / 4))), 1, how='line'))
def hover(me, n, step, dx=0, dy=0, each=None):                               # he hangs there on slow beats
    x, y = me.x, me.y
    for i in range(n):
        u = math.tau * i / 16; b = math.cos(u + math.pi); q = min(1, (i + 1) / 4); m = {**EX, **gait.REST, 'fly': 1., 'beat': .75 * b, 'trail': .3 * math.sin(u), 'lift': step * STEP + 1.6 * math.sin(u - .6), 'chest': (.5, 0), 'head': (1, 2 - b), 'tail': .45 + .2 * b, 'swing': 2 * math.sin(u * .5), 'hot': 1 + .6 * b, 'fn': (-1, 1), 'ff': (-1, 1), 'hn': (-3, 0), 'hf': (-3, 0), 'head': (2, 3)}
        me.m = {k: tuple(lerp(p, r, q) for p, r in zip(me.m.get(k, v), v)) if isinstance(v, tuple) else lerp(me.m.get(k, 0.), v, q) for k, v in m.items()}; me.calm = False; me.x = x + dx * EASE['both']((i + 1) / n); me.y = y + dy * EASE['both']((i + 1) / n)
        if i % 16 == 11: me.c.puff_dust(me.x - 8, me.y, 6, -1, me.level, life=12); me.c.puff_dust(me.x + 8, me.y, 6, 1, me.level, life=12)
        each and each(i); yield
def crush(me, step, hot, dy=17):                                              # he lands: all under the shadow
    c = me.c; R = RADIUS[step]; got = [f for f in c.foes if not f.hidden and abs(f.x - me.x) <= R + f.w * .5 and abs(f.y - me.y) <= dy]; splash(c, me.x, me.y + 1, R * 1.35 + 6, 12 + step * 5, 0, 16 + 2 * step, clear=18 + 4 * step); hot and [c.go(after(3, iter_(lambda q=q: blaze(c, me.x + q * R * .75, me.y - 2, q, R * (.95 if q > 0 else .7), 13 if q > 0 else 9, 14, z=-4)))) for q in (-1, 1)]; c.thud(me.x, me.y, .6 + .3 * step); crater(c, me.x, me.y - 1, R * .95 + 9, step)
    for f in c.foes:
        if f not in got and not f.hidden and not f.grip and abs(f.x - me.x) <= R * 1.35 + 8 and abs(f.y - me.y) <= 20: f.hit((3.6 if step else 1.6) * (1 if f.x >= me.x else -1), 0, 1.4 + .5 * step, 18 + 5 * step, size=.7)
    for f in got: w = 1 if f.x >= me.x else -1; f.y = min(f.y, me.y - 6) if abs(f.x - me.x) < 24 else f.y; f.hit(3 * w, .3, 0, 20, size=1.3); f.big and step < 3 or f.wreck(3, 20 if f.big else 9, way=w)      # who is under him breaks where he stands
    c.stop = 2 + (step > 2); return got
def drop(me, step, hot=0):                                                       # wings up, he falls on them
    h = me.m['lift']; yield from me.play(K(dict(fly=1, beat=1.0, trail=.1, chest=(-1, -2), head=(-1, -4), tail=1, lift=h + 4, grin=1, hot=2, glow=1), 6, how='out')); n = 2 + (step > 1); yield from me.play(K(dict(fly=1, beat=1, trail=.2, chest=(2, 2), head=(3, 5), tail=1, lift=2, grin=1, hot=2, glow=1.4), n, how='into')); me.m['lift'] = 0
    me.got = crush(me, step, hot); yield from me.play(K(dict(wing=.9, flap=3, chest=(1, 5), head=(3, 7), hip=(0, 4), tail=.9, mane=.4, grin=1, hot=2, glow=1, fn=(3, 0), ff=(3, 0)), 2), K(dict(wing=.7, chest=(0, 4), head=(2, 5), hip=(0, 3), tail=.3, hot=1.4), 5))
def dive(me, x, y, hot=2, step=3, n=3):                                           # one still beat, the grass under his shadow goes down; then he is through the view in 3 frames, wings shut
    c = me.c; me.dark = 2; R = me.strike; me.hidden = True; still = [f for f in c.foes if not f.hidden and not f.held_]
    for f in still: f.held_ = True
    laid(c, x, y, R * 1.7 + 8, 30, 16, run=6)
    for i in range(7): me.strike = R * (1 - .3 * EASE['both']((i + 1) / 7)); me.aim = (x, y); yield
    for f in still: f.held_ = False
    me.hidden = False; me.x, me.y = x, y; P = dict(wing=-1, chest=(3, 4), head=(5, 8), hip=(-2, -5), tail=1, hot=2, glow=1.5); me.falling = True; me.calm = False
    for h in (92, 46, 10): me.m = {**EX, **gait.REST, **P, 'lift': h}; yield
    me.falling = False; me.aim = None; me.dark = False
    me.m = {**me.m, 'wing': .2, 'lift': 0, 'fly': 1., 'beat': .75, 'trail': 0., 'chest': (2, 6), 'head': (4, 9), 'hip': (0, 5), 'fn': (4, 0), 'ff': (5, 0), 'hn': (-2, 0), 'hf': (-3, 0), 'grin': 1.}; laid(c, me.x, me.y, 74, 34, 40, run=10); me.got = crush(me, step, hot); c.jolt = 7
    yield from me.play(K(dict(fly=1, beat=.45, chest=(2, 6), head=(4, 8), hip=(0, 5), tail=1, mane=.6, grin=1, hot=2, glow=1.5, fn=(4, 0), ff=(5, 0), hn=(-2, 0), hf=(-3, 0)), 7), K(dict(wing=1, chest=(1, 4), head=(3, 5), hip=(0, 3), tail=.5, grin=1, hot=1.8, glow=1), 7, how='both'))
def vanish(me, step):                                                             # up and out of the view
    h = me.m['lift']; yield from me.play(K(dict(fly=1, beat=1, trail=-.1, chest=(0, 1), tail=0, lift=h - 3, hot=1.6), 5, how='both')); gust(me.c, me.x, me.y, 'right', 40, me.level, 1); gust(me.c, me.x, me.y, 'left', 40, me.level, 1)
    yield from me.play(K(dict(fly=1, beat=-1, trail=.4, chest=(1, -3), head=(1, -4), tail=.9, lift=h + 22, hot=2, hn=(-4, 0), hf=(-4, 0)), 4), K(dict(fly=1, beat=.8, trail=-.2, chest=(1, -3), head=(1, -4), tail=.7, lift=h + 40, hot=2, hn=(-4, 0), hf=(-4, 0)), 4), K(dict(fly=1, beat=-1, trail=.4, chest=(1, -3), head=(1, -4), tail=1, lift=h + 110, hot=2, hn=(-4, 0), hf=(-4, 0)), 6, how='into'))
def enter(c, *F, n=34):                                                            # the kit's, but from 9 px further out: no claw in the first frame
    from arena import enter as e_; import arena; old = arena.W; g = e_(c, *F, n=n); arena.W = old + 9
    try: next(g)
    finally: arena.W = old
    for f in F: f.x -= 9 * (f.x < 0)
    yield; yield from g
def film(c, g, n=380):                                                            # the kit's film, but he goes back to where he began while the last ones leave
    me = c.me; x0, y0, d0 = me.x, me.y, me.dir; end = []; done = [False]
    def home():
        me.hidden = False; me.gaps = 0
        if abs(me.x - x0) + abs(me.y - y0) > 1.5: yield from me.turn('right' if x0 > me.x else 'left', 1) if (x0 > me.x) != (me.dir == 'right') else (); yield from me.go(x0 - me.x, y0 - me.y, run=abs(x0 - me.x) > 30, turn=False); me.x, me.y = x0, y0
        if me.dir != d0: yield from me.turn(d0, 2)
        me.calm or (yield from me.settle(5)); done[0] = True
    def whole():
        yield from g; leave(c, 4.6); c.go(home()); n = 40
        while n and any(-4 < p.x < 204 and p.lie <= p.rest and p.y < 116 for p in c.pieces) or n > -40 and any(not f.hidden and -15 < f.x < 215 for f in c.foes) or not done[0] or n > 0 and getattr(c, 'until', 0) > c.t:
            for p in c.pieces: p.rest = min(p.rest, max(0, p.lie) + 6)
            n -= 1; yield
        me.x, me.y = x0, y0; me.i = 48 - 4; yield from me.stand(4); end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]

def swath(me, tones='sow', n=3):                                                   # the leather's own way through the air: the outer half of the blade, swept, torn where it is old
    T = []
    def d(sc, t):
        p, A = me.p, red.AGE[me.level]
        if me.smearing and me.dir in ('right', 'left') and hasattr(p, 'tips'):
            for w in ((p.wrist, p.tips[0]), (p.off_wing[0], p.off_wing[1])): T.append((t, w is not None and len(T) % 2, me.x, [(me.x + me.f * q[0] * A[0], q[1] * A[1] - me.m['lift']) for q in w], me.y))
        T[:] = [q for q in T if t - q[0] < n]; px = {}
        for side in (1, 0):
            R = [q for q in T if q[1] == side]
            for (t0, _, _, (a, b), _), (t1, _, _, (e, f), _) in zip(R, R[1:]):
                if math.dist(b, f) < 5: continue
                old = (t - t1) / n; N = max(8, round(math.dist(b, f) * 1.5)); M = 22; ang = lambda o, q: math.atan2(q[1] - o[1], q[0] - o[0]); a0, a1 = ang(a, b), ang(e, f); a1 += math.tau if a1 - a0 < -math.pi else -math.tau if a1 - a0 > math.pi else 0; r0, r1 = math.dist(a, b), math.dist(e, f)
                for i in range(N + 1):
                    k = i / N; o = lerp2(a, e, k); w = lerp(a0, a1, k); r = lerp(r0, r1, k)
                    for j in range(M + 1):
                        u = .76 + .27 * j / M; x, y = math.floor(o[0] + math.cos(w) * r * u - me.x + .5), math.floor(o[1] + math.sin(w) * r * u + .5); late = old + (1 - k) / n
                        if y > 3 or soft(j * .55 + 3, side * 9, 4) < late * 1.1 + (1 - u) * .7 - .1: continue
                        px[x, y] = tones[0] if u > .93 and late < .5 else tones[1] if late < .45 else tones[2]
        px = whole_(px); px and sc.put(Cell(px, True), me.x, me.y, shadow=False, z=-.5)
    return d
