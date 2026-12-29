# fire_kit.py: what the three sets of fire.py share: the stove in his chest, seams that count, his fire in his own shape, fronts, rings, columns, cold
from arena import *
from fire_air import *
NONE = dict(o='w', s='w', W='w')
class Him(Dragon):
    """arena's dragon, and a turn between side and front no longer asks a part of the pose it had before"""
    def spot(s, name):
        if s.h is None or s.h.dir != s.dir: s.cell()
        return super().spot(name)
    ash = None                                      # 0 .. 1: his own fire runs through the crust from the tail to the brow, behind it he is red again
    def cell(s):
        q = super().cell()
        if s.ash is None or not q.px: return q
        xs = [x * s.f for x, _ in q.px]; at = lerp(min(xs) - 4, max(xs) + 6, s.ash); g = {}
        for (x, y), v in q.px.items(): d = x * s.f - at + 5 * (soft(x, y, 8) - .5); g[x, y] = v if d < -4 else ('W' if d > -1.5 else 's') if d < 0 and v != 'k' else 'o' if d < 1.5 and v != 'k' else COAL.get(v, v)
        return Cell(g, True)
class Stove:
    """on: 0 out .. 1 burning. seams: how many count seams (set a) and how bright each is, None: no count. draws into him by me.part"""
    def __init__(s, me, on=1., count=0):
        s.me, s.on, s.count, s.lit = me, on, count, [0.] * count; s.swell = 0.; s.open = 0.; me.stove = s; me.part('body', s.side); me.part('body', s.front); me.part('wing', s.cuts); me.under.append(s.haze); s.halt = False; s.off = 0; s.wait = []; s.thump = 0.
    @property
    def now(s): return s.me.c.t + s.off                 # his fire's own clock: film() winds it so that the last frame meets the first
    def beat(s): k = s.now % 26; return (0, .7, 1, .6, .2, .5, .8, .5, .2)[k] if k < 9 else 0.
    def warm(s, n=1):
        for i in range(s.count):
            if n and s.lit[i] < .5 and i not in [q for _, q in s.wait]: s.wait.append((s.me.c.t + 9 * len(s.wait), i)); n -= 1      # one after another, each with a beat of his chest
    @property
    def n(s): return sum(v > .5 for v in s.lit) + len(s.wait)
    def cool(s): s.lit = [0.] * s.count; s.wait = []
    def kindle(s):
        while s.wait and s.wait[0][0] <= s.me.c.t: s.lit[s.wait.pop(0)[1]] = 1.9; s.thump = 1.; s.me.c.burst('ember', s.me.x, s.me.y + 1, 22, 5, 1.7, 90, 120, lift=1.3, life=16)
        s.thump = max(0., s.thump - .16)
    def side(s, px, q, p):
        if not q.side: return
        K = red.K; x, y = p.trunk[-1][0] * K[0], p.trunk[-1][1] * K[1]; s.cage(px, math.floor(x + .5), math.floor(y + .5), s.me.level, 1)
    def front(s, px, q, p):
        if q.side or q.back: return
        K = red.K; s.cage(px, 0, math.floor((p.sh[1] + 2) * K[1] + .5), s.me.level, 0)
    def cage(s, px, x, y, lv, side):
        b = s.beat() * s.on; h = s.on * (.55 + .45 * b) + s.swell + s.thump; tone = lambda v: 'k' if v < .12 else 'n' if v < .3 else 'p' if v < .45 else 'b' if v < .75 else 'y' if v < 1.15 else 'W'; t = s.now; g = {}
        if lv == 1:                                 # the weapon's level, not the body's. one crack across the breast, two px where it gapes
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
            for i in range(3):                      # they stand open: from the side short ends, long hooks are a second mouth on his breast
                yy = cy - 6 + i * 5; w = o * 2
                if side:
                    for a in range(-7, 7): y_ = math.floor(cy - 6.5 + i * 4.6 + .05 * (a + 5) ** 1.6 * 1.6 + .5) if a > -5 else math.floor(cy - 6.5 + i * 4.6 + .5); px[math.floor(cx + a + .5), y_] = 'k' if a < 5 else 'w'
                    for e in range(3 + round(w)): u = e / 5; X, Y = math.floor(cx + rx - 1.5 + e + .5), math.floor(cy - 4.4 + i * 4.6 + u * u * 3.4 - w * u + .5); px[X, Y] = 's' if e > 1 else 'u'; e < 4 and px.__setitem__((X, Y + 1), 'u'); [px.setdefault(n, 'k') for n in ((X, Y - 1), (X + 1, Y), (X, Y + 1), (X, Y + 2))]
                else: [s.hook(px, [(cx + m * 7, yy - 1, 1.3), (cx + m * (9 + w), yy + 1, 1.1), (cx + m * (7.5 + w * 1.4), yy + 3.6, .35)], bone, back, 's') for m in (1, -1)]
    def hook(s, px, P, bone, back, tip=None): old = red.K[:]; red.K[:] = 1, 1, 1; m = red.mass(P, bone + back + 'k', (.0, -.9), 8); red.K[:] = old; red.lay(px, m); tip and px.update({q: tip for q in m if math.dist(q, P[-1][:2]) < 3.4})
    def cuts(s, px, q, p):
        if not s.count or q.back: return
        K = red.K; T = p.trunk if q.side else None
        A = [(p.neck[1], 1), (p.trunk[-1], 0), (p.wrist, 2), (p.trunk[0], 0), (p.tail[1], 0)] if q.side else [((-p.sh[0], p.sh[1]), 0), ((p.sh[0], p.sh[1]), 0), ((-p.wrist[0], p.wrist[1] + 4), 0), ((p.wrist[0], p.wrist[1] + 4), 0), ((0, p.sh[1] - 4), 0)]
        for i in range(s.count):
            (x, y, *_), kind = A[(1, 3, 0, 2, 4)[i]]; x, y = math.floor(x * K[0] + .5), math.floor(y * K[1] + .5); v = s.lit[i] * (.95 + .2 * s.beat()); s.lit[i] > 1 and s.lit.__setitem__(i, max(1., s.lit[i] - .05))
            for j in range(-4, 5 + (q.lv > 1)):
                a = x + (j // 2 if kind != 2 else j) - (1 if kind != 2 else 0); c = y + (j if kind != 2 else j // 2); on = v > .5; fat = -3 < j < 4; hot = ('W' if abs(j) < 3 or v > 1.2 else 's') if on else 'k' if abs(j) < 4 else None
                for e, f in ((a, hot), (a + 1, ('W' if v > 1.2 and fat else 's' if fat else 'k') if on else hot and 'k'), (a - 1, ('s' if v > 1.4 else 'o') if on and fat else 'k' if on else hot and 'w'), (a + 2, 'k' if on else None)):
                    if f and (e, c) in px: px[e, c] = f
    def haze(s, me):                                # 3: flames lick out of the hole and back along his breast
        if me.level < 3 or s.on < .4 or me.dir == 'up': return
        x, y = (getattr(me, 'posed', None) or me).spot('chest'); x += 9 if me.dir in ('right', 'left') else 0; t = s.now; g = tongues(-6, 6, 8 + 5 * s.beat() + 8 * s.swell, t, 21, 'ybp' if s.swell < .5 else 'Wyb', 4); return ink({(math.floor(a + x + .5), math.floor(c + y - 2 + .5)): v for (a, c), v in g.items()})
def tremble(c, me, fn=lambda: 1):                   # level 3: the grass before him shakes in the heat, its tips turn pale
    def d(sc, t):
        if not fn() or me.dir in ('up', 'down'): return
        t = me.stove.now % 48; px = {}
        for i in range(-2, 9):
            for j in range(-3, 4):
                if noise2(i, j, 8) > .62: continue
                x, y = i * 4 + int(3 * noise2(i, j, 1)), j * 3; k = round(1.2 * math.sin(t * math.tau / 12 + i * 1.3 + j)); f = noise2(i, j, 5)
                px[x, y] = 'g'; px[x + (k > 0) - (k < 0), y - 1] = 'g'; px[x + k, y - 2] = 'o' if f > .72 and t // 4 % 3 else 'g'
        sc.flat(Cell({(a * me.f, b): v for (a, b), v in px.items()}, True), me.x + 26 * me.f, me.y + 1)
    c.each.insert(0, d)
def life_of(c, me, st):                             # what falls off him at rest, by level: a crumb of ember, sparks between the bars, a licking flame
    def d(sc, t):
        st.kindle(); t = st.now
        if st.on < .4 or me.hidden: return
        x, y, up = me.world(me.spot('chest')); b = t % 26; q = st.beat() * st.on
        if me.level == 1 and q > .3 and me.dir != 'up':            # the beat lights the grass under his breast
            X = round(me.x + (13 * me.f if me.dir in ('left', 'right') else 0)); sc.flat(Cell({(a * me.f, e): 's' if m < .5 else 'o' for a in range(-7, 17) for e in range(-3, 7) for m in [math.hypot((a - 3) / 13, (e - 1) / 5) + 1.1 * (noise2((a * me.f + X) // 2, e, 3) - .35)] if m < .25 + .75 * q}, True), X, round(me.y))
        if me.level == 1 and b == 3: c.bit(x + 3 * me.f, y + 1, up - 3, .15 * me.f, 0, .3, .14, 22, 'ybbn', rest=14)
        if me.level == 2 and b in (2, 6, 14): c.bit(x + 7 * me.f, y + 1, up - 2, .5 * me.f, 0, .9, .06, 20, 'Wybbn', shape='flake', sway=.3)
        if me.level == 3 and t % 5 == 0: c.bit(x + random.uniform(4, 11) * me.f, y + 1, up + 2, .2 * me.f, 0, .9, -.01, 24, 'Wyybn', shape='flake', sway=.35)
    c.each.append(d)
COLD = [{}, dict(s='W', u='b', r='b'), dict(s='W', u='b', r='b', o='y', w='n'), dict(s='W', u='y', o='W', w='b', n='b', b='y', r='y')]
def colder(f, n=1, most=3):                         # slowness on a foe, seen: blue, then pale, then rime; his legs with it
    f.cold = min(most, getattr(f, 'cold', 0) + n); f.tint = COLD[f.cold]; f.own = getattr(f, 'own', None) or f.speed; f.speed = f.own * (1, .6, .35, .12)[f.cold]
def frost(c, x, y, rx, ry, life=70, seed=0, way=0, slow=9):   # rime: whole tufts stand stiff and white, in torn patches of three sizes, from him outward, and thaw the same way
    t0 = c.t; c.until = max(getattr(c, 'until', 0), t0 + life); P = []; n = max(3, round(rx * ry / 26)); S = [((noise2(i, 1, seed) * 2 - 1) * rx * .85, (noise2(i, 2, seed) * 2 - 1) * ry * .8, (4.5, 7, 10)[i % 3], (2.2, 3, 3.8)[i % 3]) for i in range(n)]
    for b in range(-round(ry) - 3, round(ry) + 4, 2):
        for a in range(-round(rx) - 8, round(rx) + 9, 2):
            u = a + b // 2 % 2; m = min(math.hypot((u - p) / r, (b - q) / s) for p, q, r, s in S) + .6 * (noise2(u, b, seed + 4) - .5)
            if m < 1 and noise2(u, b, seed + 8) < .82: P.append((u, b, (u * way / rx + 1) / 2 if way else math.hypot(u / rx, b / ry), noise2(u, b, 6), m))
    def d(sc, t):
        k = max(t - t0, life - 26 + t - getattr(c, 'heal', 9999)); px = {}
        if k >= life: return
        for u, v, at, f, m in P:
            if k < at * slow or k > life - 26 + (1 - m * .6 - f * .4) * 26: continue
            px[u, v] = px[u + 1, v] = 'b' if m > .55 else 'y'; px[u, v - 1] = 'y'; px[u + (f > .75), v - 2] = 'W'
            if f > .5: px[u + (f > .75), v - 3] = 'W'
        sc.flat(Cell(px, True), x, y)
    c.each.insert(0, d)
def spikes(c, x, y, up, size=1., tones='WWsor', n=8, life=7, seed=None, z=6, fl=1.):       # a hit: a torn splash, leaning off the blow, broken open from its middle and gone in shreds. never a star
    t0 = c.t; seed = random.randrange(60) if seed is None else seed % 60; r = 13.5 * size; w = 1 if c.me and x >= c.me.x else -1; R = math.ceil(r * 1.7); X, Y = np.meshgrid(np.arange(-R, R + 1), np.arange(-R, R + 1)); A = np.arctan2(Y, X)
    lob = vn(np.cos(A) * 1.9 + seed, np.sin(A) * 1.9 + seed * 2.); N = vn(X / 4.2 + seed, Y / 3.2 + seed); M = vn(X / 1.9, Y / 1.7 + seed)
    def d(sc, t):
        k = t - t0
        if k >= life: return
        g = r * (.62, .95, 1.1, 1.18, 1.22)[min(4, k)]; q = np.hypot(X - w * (2 + k) * size, Y / fl) / (g * (.5 + .85 * lob)); hole = max(0, k - 1.5) / life; ok = (q + (N - .5) * 1.7 + (M - .5) * .5 < .95) & (q >= hole * 1.25 * (.6 + .8 * N)) & (N * .6 + M * .4 > hole * .85); v = q * .5 + k * .12 + (N - .5) * 1.5 - .3 * w * X / g + .15; T = len(tones)
        px = {(int(X[a, b]), int(Y[a, b])): tones[max(0, min(T - 1, int(v[a, b] * T * .85)))] for a, b in np.argwhere(ok)}
        for p in [p for p in px if sum((p[0] + a, p[1] + b) in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) < 1]: del px[p]
        px and sc.put(Cell(px, True), x, y, lift=up, shadow=False, z=z)
    c.each.append(d)
LIT, BODY = ['oos', 'sso', 'WWs'], ['rrww', 'orrw', 'sorr']     # his fire's lines and body by level, hot to cold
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
            tall = -y / (44 * (1 + .28 * s.great)); cold = tall * 1.3 + (soft(x * .5 + 31, y * .35 + t * 1.3, 21) - .5) * 1.6
            if v in 'ke': g[x, y] = LIT[lv - 1][max(0, min(2, int(cold * 2.2 + .3)))]       # his black lines are the light
            else: g[x, y] = BODY[lv - 1][max(0, min(3, int(cold * 2.2 + .5 + (v in 'wnu') - (v in 'soW'))))]
        if lv == 3 and s.dir in ('left', 'right'):  # white hot, but the eye and the line of the jaw stay his
            R = red.OPEN.split() if s.m['grin'] > .5 else red.HEAD.split(); bx, by = s.spot('brow'); hx, hy = bx - len(R[0]) * .4, by - 1; k = 1 + .28 * s.great
            for r, row in enumerate(R):
                for i, v in enumerate(row):
                    if v in 'keE' and 0 < i < len(row) - 1 and '.' not in row[i - 1:i + 2] and (i > 7 and r in ((8, 9, 10) if len(R) > 12 else (6, 7)) or 4 < i < 9 and 2 < r < 6):
                        for a in range(math.floor((hx + i) * k + .5), math.floor((hx + i + 1) * k + .5)):
                            for b in range(math.floor((hy + r) * k + .5), math.floor((hy + r + 1) * k + .5)): (a * s.f, b) in g and g.__setitem__((a * s.f, b), 'W')
        side = s.dir in ('left', 'right'); brow = s.spot('brow')[0] * (1 + .28 * s.great) - 9 if side else 99
        for x, y in top.items():                    # its back is torn upward, the head is not
            if x * s.f > brow: continue
            h = (7 + 4 * lv + 6 * s.great) * max(0, soft(x * .42 + 9, t * .55, 31) - .34) * 2.6 * .95
            for j in range(1, round(h) + 1): k = j / h; g.setdefault((x - s.f * round(k * k * 9), y - j), 'sor'[min(2, int(k * 2.6 + .5))])
        feet = {q for q in g if q[1] > -5 and soft(q[0] * 1.2, q[1] + t * 1.6, 55) < .42}; g = {q: v for q, v in g.items() if q not in feet}
        if s.fade > 0: g = {q: v for q, v in g.items() if soft(q[0] + 7, q[1] + t * .9, 77) * .7 + .3 * (q[1] + 45) / 46 > s.fade}
        edge = {}                                   # no black line round a flame: a red one, dark only below, open above
        for x, y in g:
            for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                q = x + a, y + b
                if q not in g and (b == 1 or b == 0 and soft(q[0], q[1] + t, 17) > .3): edge[q] = 'u' if b == 1 else 'r'
        return Cell({**edge, **g}, True)
    def tick(s):
        super().tick()
        if s.hidden: return
        s.c.t % 2 or s.c.rise_('ember', s.x, s.y + 1, 20, 1, 15, .9, 22, shape='flake')
        if abs(s.x - s.lastp) > 9 or (s.vy and s.c.t % 6 == 0): s.lastp = s.x; s.n_ = getattr(s, 'n_', 0) + 1; q = noise2(s.n_, 3, 8); o = (-5, 3, -1, 6)[s.n_ % 4]; s.level > 1 and q > .28 and flames(s.c, s.x - 4 * s.f, s.y + o, 3 + 5 * q, 5 + 6 * noise2(s.n_, 4, 8) + s.level, round(16 + 36 * noise2(s.n_, 5, 8)), s.level); burnt(s.c, s.x, s.y + o * .8, 6 + s.level, 3, 64)
    def come(s, n=6, great=0):
        s.hidden = False; s.great = great
        for i in range(n): s.fade = 1 - (i + 1) / n; yield
    def gone(s, n=8):
        for i in range(n): s.fade = (i + 1) / n; yield
        s.hidden = True; s.great = 0
class Front:
    """a low front of fire that creeps: a bowed, broken line of clumps, y its middle, way 1 right -1 left. it drives who stands before it, burns at half height over black ground, goes up where it meets another.
    horns: its two ends run ahead and shut round who stands before it"""
    def __init__(s, c, x, y, way, L=17, v=.7, high=8, met=None, far=70, touch=None, horns=0):
        s.c, s.x, s.y, s.way, s.L, s.v, s.high, s.t0, s.met, s.far, s.x0, s.dead, s.touch = c, x, y, way, L, v, high, c.t, met, far, x, None, touch; s.seed = random.randrange(99); s.lv = c.me.level; s.rush = 0.; s.turned = -99; c.fronts = getattr(c, 'fronts', []); c.fronts.append(s); c.each.append(s.draw); s.mark = x; s.hit = {}; s.horns = horns; s.bow = -20.; s.food = {}
        s.K = []; b = -L; i = 0
        while b < L: s.K.append((b, 4 * (noise2(i, 1, s.seed) - .5), (.5, .7, .95, 1.25)[int(noise2(i, 2, s.seed) * 3.99)], i)); b += 4. + 4.4 * noise2(i, 3, s.seed); i += 1
    def turn(s, way): s.way = way; s.turned = s.c.t; s.x0 = s.x; s.v = .6; s.rush = 1.3; s.hit = {}
    def out(s): s.dead = s.c.t if s.dead is None else s.dead
    def bowed(s, b): q = b / s.L; return s.way * s.bow * q * q
    def draw(s, sc, t):
        c = s.c; k = t - s.t0; flip = max(0, 1 - (t - s.turned) / 7)
        if s.dead is not None and t - s.dead > 16: s in c.fronts and c.fronts.remove(s); return
        if s.dead is None:
            s.x += s.way * (s.v + s.rush) * min(1, k / 6) * (1 - flip); s.rush *= .93
            if s.horns and k > 10: s.bow = min(s.horns, s.bow + 1.6)
            if abs(s.x - s.x0) > s.far: s.out()
            if abs(s.x - s.mark) > 6:
                s.mark = s.x
                for b, o, h, i in s.K: noise2(i, round(s.x), 5) > .14 and burnt(c, s.x + s.bowed(b) + o - s.way * 7, s.y + b, 9.5, 3.8, 96)
            for f in c.foes:
                if f.hidden or f.lift > 0 or abs(f.y - s.y) > s.L + 3: continue
                d = (f.x - s.x - s.bowed(f.y - s.y)) * s.way
                gone = (t + c.foes.index(f) * 2) % 8 < 4      # it backs off before the fire: four frames of steps, four it stands and looks at it
                if -4 < d < 19:
                    f.x += s.way * (min(2 * (s.v + s.rush) + .3, max(0, 19 - d)) if gone or d < 9 else 0) * (.75 if f.big else 1); f.dir = 'left' if s.way > 0 else 'right'; f.steps += 2 * gone
                    if f not in s.hit: s.hit[f] = t; f.hit(.6 * s.way, stun=12, size=.5, scrap=False); c.burst('ember', f.x - s.way * 7, f.y + 1, 7, 5, 1.6, 0 if s.way > 0 else 180, 80, life=16); s.touch and s.touch(f)
            for o in list(c.fronts):
                if o is not s and o.dead is None and o.way != s.way and s.way > 0 and abs(o.y - s.y) < 16 and abs(o.x - s.x) < 13 and s.met: s.out(); o.out(); s.met((s.x + o.x) / 2, (s.y + o.y) / 2); return
        die = 0 if s.dead is None else (t - s.dead) / 16; g = min(1, (k + 2) / 8); tone = ('sor', 'sor', 'Wsor')[s.lv - 1]; T = []
        for b, o, h, i in sorted(s.K):
            if abs(b / s.L) > g + .15: continue
            X = s.bowed(b) + o; f = s.food[i] = lerp(s.food.get(i, 1), .5 if onblack(c, s.x + X, s.y + b) else 1, .3); H = s.high * h * f * (1 - .25 * (b / s.L) ** 2) * (1 - .65 * flip); lean = s.way * (2 + 5 * min(1.2, s.rush)) * (1 - 2 * (flip > .5))
            T += [(X - s.way * (2.8 + 2 * noise2(i, 8, s.seed)), b - .6, H * .5, 2., lean * .5), (X, b, H, 2.7, lean), (X + s.way * 2.8, b + .5, H * (.3 + .3 * noise2(i, 7, s.seed)), 1.8, lean)]
        px = burn(T, t, s.seed, tone, die, .45); px and sc.put(Cell(px, True), s.x, s.y, shadow=False, z=2)
        k % 5 == 0 and die == 0 and c.rise_('ember', s.x, s.y + random.uniform(-s.L, s.L), 8, 1, 4, .9, 18, shape='flake')
