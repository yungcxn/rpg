# fire_kit.py: what the three sets of fire.py share: the stove in his chest, seams that count, his fire in his own shape, fronts, rings, columns, cold
from arena import *
NONE = dict(o='w', s='w', W='w')
_tongues = tongues
def tongues(x0, x1, high, t, seed=0, hot='Wsor', gap=5):
    """the kit's, with a torn round foot in place of its ruler line"""
    px = _tongues(x0, x1, high, t, seed, hot, gap); m, w = (x0 + x1) / 2, max(1, (x1 - x0) / 2); o = {}
    for x in range(round(x0), round(x1) + 1):
        n = round((1 - ((x - m) / w) ** 2) * 3.2 * soft(x * 1.7, seed + t // 5, seed) * 1.5) if (x, 0) in px else 0
        for j in range(1, n + 1): o[x, j] = hot[min(len(hot) - 1, (0 if j < n else 1) + (abs(x - m) > w * .6))]
        if abs(x - m) > w - 1.5: px.pop((x, 0), None)
    return {**px, **o}
def burnt(c, x, y, rx, ry=None, life=90, seed=None):
    """soot, torn at its rim: maroon, ink in flecks, no blue; one noise for the whole turf, so patches side by side run into one"""
    ry = ry or rx * .4; t0 = c.t; c.until = max(getattr(c, 'until', 0), t0 + life); px = {}; X, Y = round(x), round(y)
    for a in range(-round(rx) - 3, round(rx) + 4):
        for b in range(-round(ry) - 2, round(ry) + 3):
            m = math.hypot(a / rx, b / ry) + (soft(a + X, b + Y, 12) - .5) * .7
            if m < 1.05: px[a, b] = 'g' if m > .92 else 'k' if soft((a + X) * .8, (b + Y) * 1.6, 4) > .72 else 'w'
    c.each.insert(0, lambda sc, t: t - t0 < life and sc.flat(Cell({q: v for q, v in px.items() if t - t0 < life - 30 or noise2(q[0] + X, q[1] + Y, 3) > (t - t0 - life + 30) / 30}), X, Y))
class Him(Dragon):
    """arena's dragon, and a turn between side and front no longer asks a part of the pose it had before"""
    def spot(s, name):
        if hasattr(s.p, 'trunk') != (s.dir in ('right', 'left')): s.cell()
        return super().spot(name)
class Stove:
    """on: 0 out .. 1 burning. seams: how many count seams (set a) and how bright each is, None: no count. draws into him by me.part"""
    def __init__(s, me, on=1., count=0):
        s.me, s.on, s.count, s.lit = me, on, count, [0.] * count; s.swell = 0.; s.open = 0.; me.stove = s; me.part('arm', s.side); me.part('body', s.front); me.part('wing', s.cuts); me.under.append(s.haze); s.halt = False
    def beat(s): k = s.me.c.t % 26; return (0, .7, 1, .6, .2, .5, .8, .5, .2)[k] if k < 9 else 0.
    def warm(s, n=1):
        for i in range(s.count):
            if n and s.lit[i] < .5: s.lit[i] = 1.6; n -= 1
    @property
    def n(s): return sum(v > .5 for v in s.lit)
    def cool(s): s.lit = [0.] * s.count
    def side(s, px, q, p):
        if not q.side: return
        K = red.K; x, y = p.trunk[-1][0] * K[0], p.trunk[-1][1] * K[1]; s.cage(px, math.floor(x + .5), math.floor(y + .5), q.lv, 1)
    def front(s, px, q, p):
        if q.side or q.back: return
        K = red.K; s.cage(px, 0, math.floor((p.sh[1] + 2) * K[1] + .5), q.lv, 0)
    def cage(s, px, x, y, lv, side):
        b = s.beat() * s.on; h = s.on * (.55 + .45 * b) + s.swell; tone = lambda v: 'k' if v < .12 else 'w' if v < .3 else 'r' if v < .45 else 'o' if v < .75 else 's' if v < 1.15 else 'W'; t = s.me.c.t; g = {}
        if lv == 1:                                 # one crack across the breast, two px where it gapes
            way = ((4, -5, 0), (4, -4, 1), (3, -3, 1), (3, -2, 1), (4, -1, 1), (5, 0, 1), (4, 1, 1), (3, 2, 1), (4, 3, 1), (4, 4, 0), (5, 5, 0)) if side else ((-3, -3, 0), (-2, -2, 1), (-1, -1, 1), (-1, 0, 1), (0, 1, 1), (0, 2, 1), (1, 3, 0), (1, 4, 0))
            for i, (a, c, w) in enumerate(way):
                g[x + a, y + c] = tone(h * (.8 + .75 * w)); w and g.update({(x + a + 1, y + c): tone(h * (1.3 + .5 * b))})
                g.setdefault((x + a - 1, y + c), 'k'); g[x + a + 1 + w, y + c] = 'k' if w else 'w'
            px.update({q: v for q, v in g.items() if q in px or v not in 'kw'}); return
        rx, ry, cx, cy = ((5.4, 6.4, 4, 3) if lv == 2 else (6.4, 8.4, 5, 4)) if side else ((6, 5.5, 0, 3) if lv == 2 else (7, 7, 0, 4)); cx += x; cy += y
        for a in range(-9, 10):
            for c in range(-9, 10):
                d = math.hypot(a / rx, c / ry)
                if d > 1: continue
                if lv == 2:                         # bars: burnt ribs, bowed, the light between them, white never
                    u = (c + .10 * a * a * (1 if side else -.6) + (0 if side else abs(a) * .5)) % 3.4; g[cx + a, cy + c] = 'k' if d > .84 or u < 1.5 else tone(min(1.1, h * (1.25 - d * .75) + .1 * soft(a, c - t * .3, 4)))
                else:                               # a hole, fire stands in it, the heart hangs in the middle
                    v = 1.42 - d * .95 + .5 * (soft(a + 30, c + t * .7, 7) - .5); g[cx + a, cy + c] = 'k' if d > .72 + .3 * noise2(a // 2, c // 2, 4) else tone(max(.13, h * v) if s.on > .05 else .05)
        if lv == 3 and s.on > .3:
            r = 2.7 + 1 * b + s.swell
            for a in range(-4, 5):
                for c in range(-4, 5):
                    e = abs(a + (c < -1) * .8 * math.sin(t * .3)) / (r * (.75 if c < 0 else 1.1)) + abs(c) / (r * (1.7 if c < 0 else .8)) + (soft(a, c - t * .4, 11) - .5) * .4
                    if e < 1.15: g[cx + a, cy + c] = 'W'
        px.update(g)
        bone, back = 'w', 'w'; o = s.open
        if lv == 2:
            for i in range(0):                      # rib ends stand out of the breast
                yy = cy - 3 + i * 3.4; R = [(cx + rx - 2.4, yy, 1.3), (cx + rx + .6, yy + .4, 1), (cx + rx + 2.6, yy + 2.2, .3)] if side else None; s.hook(px, R, bone, back) if R else [s.hook(px, [(cx + m * (rx - 2), yy, 1.2), (cx + m * (rx + .5), yy + 1, .8), (cx + m * (rx + 1.6), yy + 2.6, .3)], bone, back) for m in (1, -1)]
            for i in range(3):
                yy = cy - 3 + i * 3.4; T = [(cx + rx - .5, yy), (cx + rx + .5, yy), (cx + rx + 1.5, yy + 1)] if side else [(m * (rx + e), yy + e) for m in (1, -1) for e in (0, 1)]
                for a, b_ in T: a, b_ = math.floor(a + .5), math.floor(b_ + .5); px[a, b_] = 's'; px.setdefault((a, b_ + 1), 'k'); px.setdefault((a + 1, b_), 'k'); px.setdefault((a, b_ - 1), 'k')
        else:
            for i in range(3):                      # they stand open: long hooks, out and forward
                yy = cy - 6 + i * 5; w = o * 2
                if side:
                    for a in range(-7, 7): y_ = math.floor(cy - 6.5 + i * 4.6 + .05 * (a + 5) ** 1.6 * 1.6 + .5) if a > -5 else math.floor(cy - 6.5 + i * 4.6 + .5); px[math.floor(cx + a + .5), y_] = 'k' if a < 5 else 'w'
                    for e in range(6 + round(w)): u = e / 5; X, Y = math.floor(cx + rx - 1.5 + e + .5), math.floor(cy - 4.4 + i * 4.6 + u * u * 3.4 - w * u + .5); px[X, Y] = 's' if e > 1 else 'u'; e < 4 and px.__setitem__((X, Y + 1), 'u'); [px.setdefault(n, 'k') for n in ((X, Y - 1), (X + 1, Y), (X, Y + 1), (X, Y + 2))]
                else: [s.hook(px, [(cx + m * 7, yy - 1, 1.3), (cx + m * (9 + w), yy + 1, 1.1), (cx + m * (7.5 + w * 1.4), yy + 3.6, .35)], bone, back, 's') for m in (1, -1)]
    def hook(s, px, P, bone, back, tip=None): old = red.K[:]; red.K[:] = 1, 1, 1; m = red.mass(P, bone + back + 'k', (.0, -.9), 8); red.K[:] = old; red.lay(px, m); tip and px.update({q: tip for q in m if math.dist(q, P[-1][:2]) < 3.4})
    def cuts(s, px, q, p):
        if not s.count or q.back: return
        K = red.K; T = p.trunk if q.side else None
        A = [(p.neck[1], 1), (p.trunk[-1], 0), (p.wrist, 2), (p.trunk[0], 0), (p.tail[1], 0)] if q.side else [((-p.sh[0], p.sh[1]), 0), ((p.sh[0], p.sh[1]), 0), ((-p.wrist[0], p.wrist[1] + 4), 0), ((p.wrist[0], p.wrist[1] + 4), 0), ((0, p.sh[1] - 4), 0)]
        for i in range(s.count):
            (x, y, *_), kind = A[(1, 3, 0, 2, 4)[i]]; x, y = math.floor(x * K[0] + .5), math.floor(y * K[1] + .5); v = s.lit[i] * (.9 + .25 * s.beat()); s.lit[i] > 1 and s.lit.__setitem__(i, max(1., s.lit[i] - .06))
            for j in range(-3, 4 + (q.lv > 2)):
                a = x + (j // 2 if kind != 2 else j) - (1 if kind != 2 else 0); c = y + (j if kind != 2 else j // 2); fat = abs(j) < 3; hot = 'W' if v > 1.12 and fat else 's' if v > .5 and fat else 'o' if v > .5 else 'k'
                for e, f in ((a, hot), (a + 1, hot if fat and v > .5 else 'k'), (a - 1, 'r' if v > .5 else 'w'), (a + 2, 'k' if v > .5 else None)):
                    if f and (e, c) in px: px[e, c] = f
    def haze(s, me):                                # 3: flames lick out of the hole and back along his breast
        if me.level < 3 or s.on < .4 or me.dir == 'up': return
        x, y = me.spot('chest'); x += 9 if me.dir in ('right', 'left') else 0; t = me.c.t; g = tongues(-6, 6, 8 + 5 * s.beat() + 8 * s.swell, t, 21, 'sor' if s.swell < .5 else 'Wso', 4); return ink({(math.floor(a + x + .5), math.floor(c + y - 2 + .5)): v for (a, c), v in g.items()})
def tremble(c, me, fn=lambda: 1):                   # level 3: the grass before him shakes in the heat, its tips turn pale
    def d(sc, t):
        if not fn() or me.dir in ('up', 'down'): return
        px = {}
        for i in range(-2, 9):
            for j in range(-3, 4):
                if noise2(i, j, 8) > .62: continue
                x, y = i * 4 + int(3 * noise2(i, j, 1)), j * 3; k = round(1.2 * math.sin(t * .55 + i * 1.3 + j)); f = noise2(i, j, 5)
                px[x, y] = 'g'; px[x + (k > 0) - (k < 0), y - 1] = 'g'; px[x + k, y - 2] = 'o' if f > .72 and t // 5 % 3 else 'g'
        sc.flat(Cell({(a * me.f, b): v for (a, b), v in px.items()}, True), me.x + 26 * me.f, me.y + 1)
    c.each.insert(0, d)
def life_of(c, me, st):                             # what falls off him at rest, by level: a crumb of ember, sparks between the bars, a licking flame
    def d(sc, t):
        if st.on < .4 or me.hidden: return
        x, y, up = me.world(me.spot('chest')); b = t % 26
        if me.level == 1 and b == 3: c.bit(x + 3 * me.f, y + 1, up - 3, .15 * me.f, 0, .3, .14, 22, 'soow', rest=14)
        if me.level == 2 and b in (2, 6, 14): c.bit(x + 7 * me.f, y + 1, up - 2, .5 * me.f, 0, .9, .06, 20, 'Wsoor', shape='flake', sway=.3)
        if me.level == 3 and t % 5 == 0: c.bit(x + random.uniform(4, 11) * me.f, y + 1, up + 2, .2 * me.f, 0, .9, -.01, 24, 'Wssor', shape='flake', sway=.35)
    c.each.append(d)
COLD = [{}, dict(s='W', u='b', r='b'), dict(s='W', u='b', r='b', o='y', w='n'), dict(s='W', u='y', o='W', w='b', n='b', b='y', r='y')]
def colder(f, n=1, most=3):                         # slowness on a foe, seen: blue, then pale, then rime; his legs with it
    f.cold = min(most, getattr(f, 'cold', 0) + n); f.tint = COLD[f.cold]; f.own = getattr(f, 'own', None) or f.speed; f.speed = f.own * (1, .6, .35, .12)[f.cold]
def frost(c, x, y, rx, ry, life=70, seed=0, way=0, slow=9):   # the grass goes stiff and pale from him outward, thaws the same way
    t0 = c.t; c.until = max(getattr(c, 'until', 0), t0 + life); P = []
    for a in range(-round(rx), round(rx) + 1, 3):
        for b in range(-round(ry), round(ry) + 1, 3):
            u, v = a + int(3 * noise2(a, b, seed)), b + int(3 * noise2(b, a, seed + 1)); d = math.hypot(u / rx, v / ry) + (noise2(a, b, 9) - .5) * .3
            if d < 1 and noise2(a, b, seed + 4) < .8: P.append((u, v, (u * way / rx + 1) / 2 if way else d, noise2(a, b, 6)))
    def d(sc, t):
        k = t - t0; px = {}
        if k >= life: return
        for u, v, at, f in P:
            if k < at * slow or k > life - 26 + (1 - f) * 26: continue
            h = 4 if f > .6 else 3; [px.__setitem__((u + (j * (1 if f > .7 else 0)) // 2, v - j), 'W' if j else 'y') for j in range(h)]; px[u + 1, v] = 'b'
        sc.flat(Cell(px, True), x, y)
    c.each.insert(0, d)
def steam(c, x, y, up=8, n=5, size=6, vu=1.0, ramp='WWyyb', z=3): [c.puff(x + random.uniform(-6, 6), y, up, size * random.uniform(.6, 1.1), ramp, random.randint(16, 28), vu=vu * random.uniform(.7, 1.3), vx=random.uniform(-.5, .5), wait=i // 2, z=z) for i in range(n)]
def drawn_out(c, f, me, n=16, seed=0, wide=1.):     # warmth leaves a foe and goes into him: a torn ribbon, pale at the foe, hot at his chest
    t0 = c.t; x0, y0, u0 = f.x, f.y, f.high + 4
    def d(sc, t):
        k = (t - t0) / n
        if k >= 1: return
        x1, y1, u1 = me.world(me.spot('jaws')); px = {}; a, b = max(0, k * 1.5 - .5), min(1, k * 1.5); m = 30
        for i in range(m):
            q = a + (b - a) * i / m; x = lerp(x0, x1, q); y = lerp(y0 - u0, y1 - u1, q) - math.sin(q * math.pi) * (9 + 4 * noise2(seed, 1)) + 2 * math.sin(q * 9 - t * .5 + seed); h = (1.7 * math.sin(math.pi * (i + 1) / (m + 1)) + .3) * wide
            for j in range(-3, 4):
                if abs(j) <= h: px[math.floor(x - x1 + .5), math.floor(y - y1 + j + .5)] = 's' if abs(j) < h * .6 else 'o'
        sc.put(Cell(ink(px), True), x1, y1, shadow=False, z=8)
    c.each.append(d)
def spikes(c, x, y, up, size=1., tones='WWsor', n=8, life=7, seed=None, z=6, fl=1.):       # a hit burst: uneven spikes round a torn middle, no circle; ground flat by fl
    t0 = c.t; seed = random.randrange(99) if seed is None else seed; A = [(i + noise2(i, 1, seed) * .7) / n * math.tau for i in range(n)]; R = [size * (9 + 11 * noise2(i, 2, seed)) for i in range(n)]
    def d(sc, t):
        k = t - t0
        if k >= life: return
        g = (.6, 1, 1.12, 1.18, 1.2, 1.2, 1.2, 1.2)[min(7, k)]; hole = max(0, k - 2) / life * 1.25; px = {}
        for a, r in zip(A, R):
            r *= g; m = max(4, round(r))
            for i in range(m + 1):
                q = i / m; w = (1 - q) * 3.4 * size * (1 - k / life * .7)
                if q < hole: continue
                for j in range(-4, 5):
                    if abs(j) <= w: X, Y = math.cos(a) * r * q - math.sin(a) * j, (math.sin(a) * r * q + math.cos(a) * j) * fl; px[math.floor(X + .5), math.floor(Y + .5)] = tones[min(len(tones) - 1, int(q * 2.2 + k * .55 + abs(j) * .3))]
        sc.put(Cell(ink(px) if k < life - 2 else px, True), x, y, lift=up, shadow=False, z=z)
    c.each.append(d)
def column(c, x, y, high=70, wide=11, life=34, tones='Wsor', seed=3, z=2):      # the air goes up: a twisted pillar, born from the ground, torn from its foot
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k >= life: return
        top = high * EASE['out'](min(1, (k + 1) / 7)); foot = high * EASE['into'](max(0, (k - life * .5) / (life * .5))) * 1.05; px = {}; fat = min(1, .45 + k / 7) * (1 - .35 * max(0, k - life * .5) / life)
        for h in range(int(foot), int(top)):
            u = h / high; w = wide * fat * (.72 + .95 * (1 - min(1, h / 12)) ** 2 + .3 * u + .16 * math.sin(h * .34 - t * .9)) * min(1, (top - h) / 9 + .12); mid = 2.8 * math.sin(h * .11 - t * .45) * u * 1.6
            for a in range(-round(w) - 3, round(w) + 4):
                v = abs(a - mid) / max(.5, w) + (soft(a + 50 + h * .35, h * .7 - t * 3.2, seed) - .5) * .75
                if v > 1: continue
                s = v * .95 + u * .32 + .28 * (soft(a * .7 + h * .5, h * .5 - t * 2.4, seed + 5) - .3); px[a, -h] = tones[max(0, min(len(tones) - 1, int(s * len(tones))))]
        if foot < 1:                            # it stands on a torn round foot
            b_ = wide * fat * 1.67
            for a in range(-round(b_), round(b_) + 1):
                for j in range(1, 6):
                    if (a / b_) ** 2 + (j / 5.5) ** 2 + (soft(a, j - t, seed) - .5) * .5 < 1: px[a, j] = tones[min(len(tones) - 1, 1 + int(abs(a) / b_ * 2))]
        sc.put(Cell(ink(px), True), x, y, shadow=False, z=z)
    c.each.append(d)
def ring(c, x, y, r0, r1, n, high=9, lv=2, out=6, fn=None, tones=None, flat=.42, how='out', gap=.0):
    """a low wall of flames on an oval, from r0 to r1 in n frames, torn; fn(foe) once for each it runs over. back half behind who stands in it, front half before"""
    t0 = c.t; seen = set(); tones = tones or ('sor', 'ssor', 'Wssoor')[lv - 1]; seed = random.randrange(50)
    def d(sc, t):
        k = t - t0
        if k >= n + out: return
        r = lerp(r0, r1, EASE[how](min(1, (k + 1) / n))); die = max(0, k - n + 1) / out; H = high * min(1, (k + 1) / 4) * (1 - die * .7)
        if k < n: 
            for f in c.foes:
                q = math.hypot(f.x - x, (f.y - y) / flat)
                if fn and f not in seen and not f.hidden and (q < r + 6 if r1 > r0 else q > r - 8 and q < r0 + 8): seen.add(f); fn(f)
        for back in (1, 0):
            px = {}; m = max(5, round(r * math.pi / 7.5))
            for i in range(m + 1):
                nn = noise2(i, back, seed); a = math.pi * (i + .5 * nn) / m * (-1 if back else 1); rr = r + 5 * (noise2(i, back + 7, seed) - .5); X, Y = math.cos(a) * rr, math.sin(a) * rr * flat
                if nn < .16 + die * .8 + gap: continue
                h = H * (.5 + 1.1 * noise2(i, back + 3, seed)) * (.75 + .5 * soft(i, t * .8, seed + 1)); lean = math.cos(a) * (3.5 if r1 > r0 else -3.5); row = {}; W_ = 4.2 * (1 - .5 * die) * (.8 + .5 * nn)
                for j in range(-2, max(2, round(h))):
                    u = max(0, j) / max(1, h); w = (W_ * (1 - u) ** .75 + .2) * (.75 if j < -1 else 1)
                    for e in range(-6, 7):
                        if abs(e) <= w: row[math.floor(X + lean * u * u + e + math.sin(j * .5 - t * .7 + i) * u * 1.4 + .5), math.floor(Y - j + .5)] = tones[min(len(tones) - 1, max(0, int((u * .8 + abs(e) / 7 + .4 * die) * len(tones) * .9)))]
                px.update(ink(row))
            sc.put(Cell(px, True), x, y, shadow=False, z=-r * flat * .7 if back else r * flat * .8)
    c.each.append(d)
class Blaze(Him):
    """his fire in his own shape: the same body and moves, drawn as flame. great: 0 or 1, it stands higher; fade: 0 whole .. 1 gone"""
    def __init__(s, c, me, x, y, dir='right'):
        super().__init__(c, x, y, me.level, dir); c.me = me; s.fade = 1.; s.great = 0.; s.shadow_ = False; s.hidden = True; s.steps_ = False; s.prints = []; s.lastp = -9
    def cell(s):
        base = super().cell()
        if not hasattr(s, 'great'): return base
        t = s.c.t; B = base.px; g = {}; lv = s.level; hot = ('sor', 'sor', 'Wso')[lv - 1]; top = {}; low = max([y for _, y in B] or [0])
        if s.great: k = 1 + .28 * s.great; xs = [x for x, _ in B]; ys = [y for _, y in B]; B = {(x, y): B[q] for x in range(math.floor(min(xs) * k), math.ceil(max(xs) * k) + 1) for y in range(math.floor(min(ys) * k), 3) for q in [(math.floor(x / k + .5), math.floor(y / k + .5))] if q in B}
        for (x, y), v in B.items(): top[x] = min(top.get(x, 9), y)
        for (x, y), v in B.items():
            n = sum((x + a, y + b) in B for a, b in ((2, 0), (-2, 0), (0, 2), (0, -2), (0, -4), (3, 1))); f = soft(x * .8 + 60, y * .7 + t * 1.3, 5)
            m = 0 if v == 'r' else 1 if v in 'wuoj' else 2; m = 1 if v in 'sW' and v != 'W' else m; m += (n < 6) * .6 + (f - .5) * 1.1; g[x, y] = hot[max(0, min(2, int(m + .35)))]
            if v == 'k' and n == 6: g[x, y] = 'r' if lv < 3 else 'o'
        for x, y in top.items():                    # its back is torn upward
            h = (5 + 3 * lv + 6 * s.great) * max(0, soft(x * .9 + 9, t * .8 + x * .1, 31) - .28) * 1.5
            for j in range(1, round(h) + 1): k = j / h; g.setdefault((x - s.f * round(k * k * 4), y - j), hot[min(2, int(k * 2.4 + .7))])
        if s.fade > 0: g = {q: v for q, v in g.items() if soft(q[0] + 7, q[1] + t * .9, 77) * .7 + .3 * (q[1] + 45) / 46 > s.fade}
        return Cell(ink(g), True)
    def tick(s):
        super().tick()
        if s.hidden: return
        s.c.t % 2 or s.c.rise_('ember', s.x, s.y + 1, 20, 1, 15, .9, 22, shape='flake')
        if abs(s.x - s.lastp) > 9 or (s.vy and s.c.t % 6 == 0): s.lastp = s.x; s.level > 1 and flames(s.c, s.x - 4 * s.f, s.y + 1, 5, 7 + 2 * s.level, 26 + 8 * s.level, s.level); burnt(s.c, s.x, s.y, 6 + s.level, 3, 80)
    def come(s, n=6, great=0):
        s.hidden = False; s.great = great
        for i in range(n): s.fade = 1 - (i + 1) / n; yield
    def gone(s, n=8):
        for i in range(n): s.fade = (i + 1) / n; yield
        s.hidden = True; s.great = 0
def flames(c, x, y, w, high, life, lv, z=-1):        # a patch that burns on the ground and dies from its rim
    t0 = c.t; seed = random.randrange(99)
    def d(sc, t):
        k = t - t0
        if k < life: g = min(1, (k + 1) / 4) * (1 - EASE['into'](k / life)); px = tongues(-w * (.4 + .6 * g), w * (.4 + .6 * g), high * g, t, seed, ('sor', 'sor', 'Wso')[lv - 1], 4); px and sc.put(Cell(ink(px), True), x, y, shadow=False, z=z)
    c.each.append(d)
class Front:
    """a low front of fire that creeps: x its middle, y0 y1 across the view, way 1 right -1 left. drives who stands before it, dies on black ground, goes up where it meets another"""
    ALL = []
    def __init__(s, c, x, y, way, L=17, v=.7, high=11, met=None, far=70, touch=None):
        s.c, s.x, s.y, s.way, s.L, s.v, s.high, s.t0, s.met, s.far, s.x0, s.dead, s.touch = c, x, y, way, L, v, high, c.t, met, far, x, None, touch; s.seed = random.randrange(99); s.lv = c.me.level; s.rush = 0.; s.turned = -99; c.fronts = getattr(c, 'fronts', []); c.fronts.append(s); c.each.append(s.draw); s.mark = x; s.hit = {}; s.black = [(x, x)]
    def turn(s, way): s.way = way; s.turned = s.c.t; s.x0 = s.x; s.v = .6; s.rush = 1.3
    def out(s): s.dead = s.c.t if s.dead is None else s.dead
    def draw(s, sc, t):
        c = s.c; k = t - s.t0
        if s.dead is not None and t - s.dead > 12: s in c.fronts and c.fronts.remove(s); return
        if s.dead is None:
            s.x += s.way * (s.v + s.rush) * min(1, k / 6); s.rush *= .93
            if abs(s.x - s.x0) > s.far: s.out()
            if abs(s.x - s.mark) > 5: s.mark = s.x; burnt(c, s.x - s.way * 7, s.y, 10, s.L * .9, 78)
            for f in c.foes:
                if f.hidden or f.lift > 0 or abs(f.y - s.y) > s.L + 3: continue
                d = (f.x - s.x) * s.way
                if -4 < d < 15:
                    f.x += s.way * min(s.v + s.rush + .2, max(0, 15 - d)) * (.75 if f.big else 1); f.dir = 'left' if s.way > 0 else 'right'; f.steps += 1
                    if f not in s.hit: s.hit[f] = t; f.hit(.6 * s.way, stun=12, size=.5, scrap=False); c.burst('ember', f.x - s.way * 7, f.y + 1, 7, 5, 1.6, 0 if s.way > 0 else 180, 80, life=16); s.touch and s.touch(f)
            for o in list(c.fronts):
                if o is not s and o.dead is None and o.way != s.way and s.way > 0 and abs(o.y - s.y) < 16 and abs(o.x - s.x) < 13 and s.met: s.out(); o.out(); s.met((s.x + o.x) / 2, (s.y + o.y) / 2); return
        die = 0 if s.dead is None else (t - s.dead) / 12; g = min(1, k / 7) * (1 - die); px = {}; tone = ('sor', 'sor', 'Wssor')[s.lv - 1]; fan = 1 + .5 * min(1, s.rush); spin = max(0, 1 - (t - s.turned) / 6)
        for b in range(-s.L, s.L + 1, 5):
            q = b / s.L; nn = noise2(b, 3, s.seed)
            if abs(q) > g + .1: continue
            X = -s.way * 9 * q * q * (1 - 2 * spin) + 3 * (nn - .5); h = (s.high + 4) * g * (1.1 - .45 * q * q) * fan * (.7 + .6 * noise2(b, t // 4, s.seed)) + .1; row = {}
            for j in range(-2, round(h)):
                u = max(0, j) / h; w = (4.6 * (1 - u) ** .8 * (.75 + .5 * soft(b, j * .8 - t * 1.4, s.seed)) + .3) * (.8 if j < 0 else 1); mid = s.way * j * .28 * (1 + min(.8, s.rush * .5)) + 1.6 * math.sin(j * .5 - t * .7 + b) * u
                for e in range(-6, 7):
                    if abs(e) <= w: row[math.floor(X + mid + e + .5), b - j] = tone[max(0, min(len(tone) - 1, int((u * .8 + abs(e) / 7 + .25 * nn) * len(tone) * .85)))]
            px.update(ink(row))
        px and sc.put(Cell(px, True), s.x, s.y, shadow=False, z=2)
        k % 4 == 0 and die == 0 and c.rise_('ember', s.x, s.y + random.uniform(-s.L, s.L), 8, 1, 4, .9, 18, shape='flake')
