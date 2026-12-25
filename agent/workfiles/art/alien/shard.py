# shard.py: the Shard, a black metal with the sheen of oil and no shape of its own, on casta the serpent: It Learns (plans/form-alien.txt, brief2)
import keys, moves, mob
from scene import *
from scene import alien, stage
def film(c, g):                                      # as long as its script runs, to the frame
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=300); c.sc._close(); return c.sc.frames[:end[0] if end else 300]
SL, SW = (1, 1.32, 1.62), (1, 1.2, 1.4)
def prof(*pts): return [tuple(lerp(a[j], b[j], (k - a[0]) / max(1e-6, b[0] - a[0])) for j in (1, 2)) for k in (i / 40 for i in range(41)) for a, b in [next((p, q) for p, q in zip(pts, pts[1:]) if k <= q[0] + 1e-9)]]
NONE = (2, 0, 0, 0, prof((0, 0, 0), (1, 0, 0)))
# a shape is three tongues: length, bow, degrees off the hand's line, root along it, half widths over and under
def shp(*t): return [*t, *[NONE] * (3 - len(t))]
SHAPES = dict(
    leaf=shp((18, -3.5, 0, 0, prof((0, .8, .8), (.3, 3.2, 2.4), (.62, 4.4, 3), (.85, 2.6, 1.6), (1, .2, .2)))),
    blade=shp((26, -6, 0, 0, prof((0, 1, 1), (.25, 2, 2.6), (.65, 2, 3.4), (.85, 1.2, 2), (1, .2, .2)))),
    claw=shp((20, -8, -9, 0, prof((0, 1.4, 1.4), (.45, 3, 2), (.8, 2, 1.4), (1, .2, .2))), (20, 8, 9, 0, prof((0, 1.4, 1.4), (.45, 2, 3), (.8, 1.4, 2), (1, .2, .2)))),
)
SHAPES['quick'] = shp((25, 5, 0, 0, prof((0, .9, .9), (.16, 1.5, 1.5), (.34, 4.4, 3.4), (.52, 2.9, 3), (.7, 3.6, 3.8), (.86, 1.6, 1.6), (1, .4, .4))))
FORMS = dict(one=shp((24, -6, 0, 0, prof((0, 1.2, 1.2), (.22, 3.6, 3), (.55, 5, 4.6), (.8, 3.6, 3), (1, .2, .2)))), fan=[(21, -3, -20, 0, prof((0, 1, 1), (.4, 4, 3.4), (.75, 3.4, 3), (1, .2, .2))), (24, 0, 0, 0, prof((0, 1.2, 1.2), (.5, 4.4, 4.4), (.8, 3, 3), (1, .2, .2))), (19, 3, 21, 0, prof((0, 1, 1), (.4, 3.4, 4), (.75, 2.8, 3.2), (1, .2, .2)))],
    crown=[(19, 6, -40, 0, prof((0, 1.4, 1.4), (.45, 3.8, 3.2), (1, .2, .2))), (24, 0, -2, 0, prof((0, 1.8, 1.8), (.4, 5, 5), (.7, 3, 3), (1, .2, .2))), (18, -6, 36, 0, prof((0, 1.4, 1.4), (.45, 3.2, 3.8), (1, .2, .2)))]); SHAPES.update(FORMS)
HOME = ('leaf', 'quick', 'one')
def mixed(A, B, k): return [tuple(lerp(a[j], b[j], k) for j in range(4)) + ([(lerp(p[0], q[0], k), lerp(p[1], q[1], k)) for p, q in zip(a[4], b[4])],) for a, b in zip(A, B)]
def oil(c, s, lv):                                   # the one place of its colour. drawn with k body, g sheen, l edge, W its brightest; s runs along the thing with time
    if c not in 'glW': return c
    q = math.sin(s * .15)
    if lv == 1: return 'b' if c == 'g' else 'y'
    if lv == 2: return ('p' if q > -.5 else 'b') if c == 'g' else 'p' if q > .75 else 'b' if q > .2 else 'y'
    return ('p' if q > -.35 else 'b') if c == 'g' else 'W' if s % 46 < 8 else 'b' if q > .1 else 'y'
def oiled(px, lv, t=0): return {(x, y): oil(c, x * .8 + y - t, lv) for (x, y), c in px.items()}
def tongue(level, at, ang, tg, t, big=1.0, loose=0.0, live=1.0, f=1, crease=0, edge=True, style=None, lag=0):
    """one tongue of the metal, px round his feet: a short leaf, a running blade, or one body of plates whose end floats"""
    L, bow, off, _, pf = tg; L *= SL[level - 1] * big; w = SW[level - 1] * big ** .8; bow *= SL[level - 1] * big; px = {}
    if L < 4 or max(p + q for p, q in pf) * w < .8: return px
    a = math.radians(ang + off); u, v = math.cos(a), math.sin(a); saw = level == 3 and not style and L > 14; nseg = 2 if saw and loose > .4 else 1; style = None if style == 'head' else style
    for sg in range(nseg):
        ox = oy = 0; k0, k1 = ((0, 1),) [0] if nseg == 1 else ((0, .8), (.8, 1))[sg]
        if sg: d = loose; g = t * .09; ox, oy = u * d * (2 + math.sin(g)), v * d * (2 + math.sin(g))
        A, B = max(0, k0 - .08), min(1, k1 + .08); wide = max(p + q for p, q in pf[int(A * 40):int(B * 40) + 1]) * w + abs(bow) + abs(lag) + 3; m = (k0 + k1) / 2 * L; R = math.ceil(math.hypot((k1 - k0) * L / 2 + 2, wide)); cx, cy = at[0] + u * m, at[1] + v * m; own = {}; c0 = bow * 4 * (k0 + k1) / 2 * (1 - (k0 + k1) / 2) + lag * ((k0 + k1) / 2) ** 2 / .6
        cx, cy = cx - v * c0 * .6, cy + u * c0 * .6
        for X in range(math.floor(cx - R), math.ceil(cx + R) + 1):
            for Y in range(math.floor(cy - R), math.ceil(cy + R) + 1):
                x, y = X - at[0], Y - at[1]; q = x * u + y * v; k = q / L
                if k < 0 or k > 1: continue
                z = -x * v + y * u - bow * 4 * k * (1 - k) - lag * k * k
                if level == 1: z -= live * 1.3 * math.sin(k * 7 - t * .5) * k
                if level == 2: z -= live * 1.2 * math.sin(k * 6 - t * .28) * k ** 1.5
                p, s_ = pf[min(40, int(k * 40))]; bulge = 1 + (.24 * live * math.sin(k * 12 - t * .33) if level == 2 else 0); p, s_ = p * w * bulge, s_ * w * bulge
                if level == 2 and k > .9 and p + s_ < 5: p = s_ = 1.5 * w * (.5 + .5 * live)     # a drop at its end
                if saw: h_ = (k * L / 8.5) % 1; p *= 1.12 + .3 * h_ * (k < .8); s_ *= 1.12
                if z < -p - .3 or z > s_ + .3: continue
                if nseg > 1 and not k0 <= k + z / L * .3 * (-1 if sg else -1) < k1 + (1 if sg else 0) and not (sg == 0 and k < .4): continue
                r = z / max(.8, s_ if z > 0 else p); lit = r * (u - v * .55 * f) / 1.05
                e_ = lit < (-.66 if level == 1 else -.5) or p + s_ < 3.2 and z <= -p + 1; b_ = math.sin(k * 9 - t * (.12, .4, .09)[level - 1] + r)
                if style: f_ = math.floor((r + 1) * 2.5) % 2; c = 'g' if f_ and k > .2 else 'k'; c = ('l', 'W', 'W')[level - 1] if k > .9 or f_ and b_ > .82 else c      # a sheet with folds in it
                elif level == 1: c = ('l' if b_ > -.35 else 'g') if e_ else 'g' if p + s_ > 4.5 and abs(lit - .55) < .16 else 'k'
                elif level == 2: c = ('W' if b_ > -.1 else 'l') if e_ else 'g' if abs(lit - .1 - .45 * b_) < .2 else 'k'
                else: h_ = (k * L / 8.5 + r * .25) % 1; c = 'W' if e_ else 'g' if saw and h_ < .17 and k < .8 or abs(lit - .6) < .12 else 'k'
                own[round(X + ox), round(Y + oy)] = oil(c, q - t * 1.1, level)
        px.update(ink(own) if edge else own)
    return px
class Metal:
    """the thing itself: its shape now, on its way to the next; how loose its plates lie; its way through the air for the smear; what it sheds"""
    def __init__(s, c, level, shape='home'):
        shape = HOME[level - 1] if shape == 'home' else shape; s.c, s.level = c, level; s.now = SHAPES[shape]; s.name = shape; s.a = s.b = s.now; s.k = s.n = 1; s.big = 1.0; s.loose = s.toloose = 1.0; s.live = 1.0; s.open = 0; s.crease = 0; s.way = []; s.hot = 0; s.motes = []; s.hide = False; s.know = []; s.hold = None; s.twin = False; s.lag = s.lagv = s.gap = 0; s.olda = None; c.each.append(s.draw); c.metal = s; s.still = False
    def to(s, shape, n=5, big=None):
        shape = HOME[s.level - 1] if shape == 'home' else shape; s.a, s.b, s.k, s.n, s.name = s.now, SHAPES[shape], 0, max(1, n), shape; s.crease = dict(blade=1, needle=2, three=2).get(shape, 0); s.b0, s.b1 = s.big, s.big if big is None else big
        s.live = 1.0 if shape in ('leaf', 'quick', 'one', 'fan', 'crown', 'blade', 'needle', 'kite') else .25; s.toloose = dict(leaf=1, one=1, fan=1, crown=1.2, kite=.5, crab=.5).get(shape, .15)
    def px(s, at, ang, f=1):
        if s.hide: return {}
        out = {}; t = s.c.t; a = math.radians(ang); r0 = 1 + (s.level == 3) * 2 + s.gap; hand = at; at = (at[0] + math.cos(a) * r0, at[1] + math.sin(a) * r0); L0 = s.now[0][0] * SL[s.level - 1] * s.big; a = math.radians(ang + s.now[0][2])
        if s.gap > .8:                                 # it hangs off his fingers by a thread of itself
            for k in range(8): q = k / 7; w = math.sin(q * math.pi) * 1.4 * math.sin(t * .8); out[round(lerp(hand[0], at[0], q) - math.sin(a) * w), round(lerp(hand[1], at[1], q) + math.cos(a) * w)] = oil('l', k, s.level)
            out = ink(out)
        for i, g in reversed(list(enumerate(s.now))):
            q = (at[0] + math.cos(a) * L0 * g[3], at[1] + math.sin(a) * L0 * g[3]); g = (*g[:2], g[2] + (s.open * (-1 if i == 0 else 1) if s.name in ('crab', 'pigeonhole') else 0), *g[3:]); out.update(tongue(s.level, q, ang, g, t + i * 5, s.big, s.loose, s.live, f, s.crease, True, 'pleat' if s.name == 'kite' and s.k > 2 and i == 0 else 'head' if s.name in ('ogre', 'banger') and s.k > s.n * .5 else None, s.lag * L0))
        if s.name in EXTRA and s.k > s.n * .55: out.update(EXTRA[s.name](s, at, ang + math.degrees(s.lag) * .7, L0, f))
        return out
    def len(s): return max(g[0] for g in s.now) * SL[s.level - 1] * s.big
    def tick(s, me):
        if s.k < s.n: s.k += 1; e = EASE['both'](s.k / s.n); s.now = mixed(s.a, s.b, e); s.big = lerp(s.b0, s.b1, e)
        if not s.still and s.name in FORMS and s.k >= s.n and s.c.t % 34 == 0 and s.level == 3: s.to(('one', 'fan', 'crown')[s.c.t // 34 % 3], 13)      # the storm never settles on one shape
        s.loose += (s.toloose - s.loose) * .3; h = me.hand(); av = me.ang - (me.ang if s.olda is None else s.olda); s.olda = me.ang; u = math.sin(math.radians(me.ang)); aim = max(-.42, min(.42, -math.radians(av) * 1.5 + me.vx * me.f * u * .055)); s.lagv = (s.lagv + (aim - s.lag) * .42) * .7; s.lag = max(-.42, min(.42, s.lag + s.lagv)); s.lag = 0 if abs(s.lag) < .012 and abs(s.lagv) < .01 else s.lag; s.gap += ((3.2 if me.smearing or s.hot > 0 else 0) - s.gap) * (.6 if me.smearing else .16); wa = me.ang + math.degrees(s.lag) * .7; h = (h[0] + math.cos(math.radians(me.ang)) * s.gap, h[1] + math.sin(math.radians(me.ang)) * s.gap)
        s.way.append((me.x + me.f * h[0], h[1] - me.lift - me.hover, wa if me.f > 0 else 180 - wa, s.len(), me.y, me.smearing or s.hot > 0)); s.hot -= 1; del s.way[:-7]
        if not s.hide and s.c.t % (13, 11, 5)[s.level - 1] == 0: r = s.len() * random.uniform(.45, 1); a = math.radians(s.way[-1][2]); s.shed(s.way[-1][0] + math.cos(a) * r, me.y + .5, -(s.way[-1][1] + math.sin(a) * r), 0, 0, 0)
        for m in s.motes: m.step(me)
        s.motes = [m for m in s.motes if m.t < m.life]
    def shed(s, x, y, up, vx, vy, vu, n=1, z=2):
        for _ in range(n): s.motes.append(Mote(s.level, x, y, max(1, up), vx, vy, vu, z))
    def spray(s, x, y, up, way, n, power=2.4, wide=80):
        for i in range(n): a = math.radians(way + (i / max(1, n - 1) - .5) * wide + random.uniform(-8, 8)); p = power * random.uniform(.6, 1.2); s.shed(x, y, up, math.cos(a) * p, math.sin(a) * p * .3, 1 - math.sin(a) * p * .7 + random.uniform(0, .8))
    def draw(s, sc, t):
        for m in s.motes: m.draw(sc)
        W = s.way
        if len(W) < 2 or not any(q[5] for q in W[1:]): return
        px = {}; n = len(W); lv = s.level; me = s.c.me
        for i in range(1, n):
            if not W[i][5]: continue
            A, B = W[i - 1], W[i]; d = abs(B[2] - A[2]); st = max(2, round(max(math.radians(d) * B[3] / .8, math.hypot(B[0] - A[0], B[1] - A[1]) / 1.5)))
            for j in range(st):
                q = (j + 1) / st; age = (n - 1 - i + 1 - q) / 3
                if age >= 1: continue
                x, y, a, L = (lerp(A[m], B[m], q) for m in range(4)); a = math.radians(a); r0 = L * lerp((.74, .74, .8)[lv - 1], .94, age ** .6); r = r0
                if lv == 3 and (math.degrees(a) + x) % 15 < 3.5 and age > .1: r0 = r = L * .93
                while r <= L * (1 - .1 * age):
                    X, Y = round(x + math.cos(a) * r), round(y + math.sin(a) * r)
                    if lv == 1 and age > .3 and soft(X, Y, 3) < age * .9 or lv == 2 and age > .25 and soft(X * .8, Y * .8, 7) < age * 1.05 - .08 or lv == 3 and age > .45 and soft(X, Y, 9) < age * .8: r += .6; continue
                    k = (r - r0) / max(1, L - r0); c = ('l' if k > .7 and age < .3 else 'g' if k > .5 and age < .7 else 'k') if lv == 1 else ('W' if k > .62 and age < .5 else 'g' if k > .3 and age < .8 else 'k') if lv == 2 else ('W' if k > .8 and age < .5 else 'l' if k > .55 and age < .7 else 'g' if k > .3 else 'k')
                    px[X, Y] = c; r += .6
        if px: px = oiled(px, lv, t); sc.put(Cell(ink({(x - round(me.x), y): c for (x, y), c in px.items() if y <= 1 + 5 * soft(x, 0, 4)}), True), me.x, me.y, shadow=False, z=.3)
class Mote:                                         # what it sheds: a scale of tarnish that flutters; a drop that falls flat and crawls home; a splinter that turns over and thins away
    def __init__(s, lv, x, y, up, vx, vy, vu, z=2): s.lv, s.x, s.y, s.up, s.vx, s.vy, s.vu, s.z = lv, x, y, up, vx, vy, vu, z; s.t = 0; s.seed = random.randrange(99); s.life = (34, 46, 26)[lv - 1] + s.seed % 9; s.down = 0
    def step(s, me):
        s.t += 1
        if s.down:
            s.down += 1
            if s.lv == 2 and s.down > 8: d = me.x - s.x; s.x += max(-1.7, min(1.7, d * .14)); s.y += (me.y - s.y) * .08; s.life = s.t if abs(d) < 5 else s.life
            return
        s.x += s.vx + (math.sin(s.t * .4 + s.seed) * .5 if s.lv == 1 else 0); s.y += s.vy; s.up += s.vu; s.vx *= .93; s.vy *= .93
        s.vu = max(-.7, s.vu - .16) if s.lv == 1 else s.vu - .3 if s.lv == 2 else s.vu * .9 + .03
        if s.up <= 0 and s.lv < 3: s.up = 0; s.down = 1; s.life = s.t + ((10, 26)[s.lv - 1])
    def draw(s, sc):
        q = s.t / s.life; i = (s.t // 4 + s.seed) % 4
        if s.lv == 1: px = {(a, b): 'kgk'[(a + b + i) % 3] for a, b in (((0, 0), (1, 0), (0, 1), (1, 1), (2, 0)), ((0, 0), (1, 0), (2, 0)), ((0, 0), (0, 1), (1, 1), (-1, 0)), ((0, 0), (0, 1)))[i if not s.down else 1]}; px = px if q < .9 else {(0, 0): 'k'}
        elif s.lv == 2:
            if not s.down: px = {(0, -2): 'W', (0, -1): 'W', (-1, 0): 'W', (0, 0): 'W', (1, 0): 'g', (0, 1): 'k'} if s.vu < 0 else {(0, 0): 'W', (1, 0): 'g', (0, 1): 'k'}
            elif s.down < 6: px = {(a, 0): 'W' if a < 0 else 'g' for a in range(-3, 4)}
            else: h = s.down // 3 % 2; px = {(a, 0): 'k' for a in range(-1 - h, 2 + h)}; px.update({(a, -1): 'W' for a in range(-1, 1 + h)})
        else:
            a = math.radians(s.seed * 7 + s.t * 7); l = (3.5 + s.seed % 3) * (1 if q < .4 else 1.5 * (1 - q) + .1); px = {}
            for j in range(round(l * 2)): k = j / 2; px[round(math.cos(a) * k), round(math.sin(a) * k)] = 'WWllg'[min(4, int(q * 5))] if j > l * .6 else 'llggk'[min(4, int(q * 5))]
        f = sc.flat if s.down and s.lv == 1 else None; cell = Cell(ink(oiled(px, s.lv, s.t)), True); f(cell, s.x, s.y) if f else sc.put(cell, s.x, s.y + 1, lift=s.up, shadow=False, z=s.z)
def splash(c, x, y, up, way=0, size=1.0, wide=200, n=None, z=3):     # where it bites: bent copper petals, a crown of mercury, a star of dusk splinters
    lv = c.metal.level; t0 = c.t; R = random.Random(t0 + round(x)); n = n or (5, 6, 6)[lv - 1]; T = [(way + ((i + .5) / n - .5) * wide + R.uniform(-9, 9), R.uniform(.6, 1.1) * (11, 14, 15)[lv - 1] * size) for i in range(n)]
    def d(sc, t):
        k = (t - t0) / (7, 8, 9)[lv - 1]
        if k > 1: return
        px = {}
        for j, (a, l) in enumerate(T):
            b = math.radians(a); o, e = l * k ** 1.3 * .9, l * (1 - (1 - k) ** 3); w = (2.3, 2.1, 2.7)[lv - 1] * size ** .5 * (1 - k * .75); r = o
            while r <= e:
                m = (r - o) / max(1, e - o); h = w * (math.sin(m * math.pi) if lv == 1 else (.45 + .9 * (m > .7)) if lv == 2 else (1 - m)); bx = math.sin(b) * 2.5 * m * m if lv == 1 else 0; g = lv == 2 and m * m * l * k * .35 or 0; q = -h
                while q <= h: px[round(math.cos(b) * r - math.sin(b) * q + bx), round(math.sin(b) * r + math.cos(b) * q + g)] = 'W' if k < .16 else ('l' if q < 0 and k < .6 else 'g' if k < .5 else 'k') if lv == 1 else ('l' if q < -h * .2 else 'g' if m < .6 else 'k') if lv == 2 else ('l' if q < -h * .35 else 'g' if m < .45 else 'k'); q += .5
                r += .5
        sc.put(Cell(ink(px if k < .16 else oiled(px, lv, t)), True), x, y + 1, lift=up, shadow=False, z=z)
    c.each.append(d); c.metal.spray(x, y, up, way, round((2, 3, 5)[lv - 1] * size), 2.2 * size ** .5, wide * .6)
def scar(c, x, y, l=12, f=1, life=38):              # what it leaves in the turf: a torn furrow; a wet film that draws together; cut grass with splinters standing in it, going out
    lv = c.metal.level; t0 = c.t; R = random.Random(t0 * 3 + round(x)); S_ = [(round((i / l - .5) * l * 1.5 + R.uniform(-1, 1)), R.randint(-2, 2), R.randint(2, 4), R.uniform(.4, 1), R.random()) for i in range(round(l * .8))]
    def d(sc, t):
        px = {}; up = {}
        for a, b, n, e, q in S_:
            k = (t - t0) / life / e
            if k >= 1: continue
            if lv == 2: a = round(a * (1 - k * .6)); [px.__setitem__((a + i, b // 2), 'k' if i < n - 2 and k < .7 else 'g') for i in range(n + 1)]; px[a, b // 2 + 1] = 'g'
            else:
                [px.__setitem__((a + i * f, b + (i > 1)), 'g' if q > .5 or k > .6 else 'w') for i in range(n)]; px[a, b + 1] = 'g'
                if lv == 3 and q < .3 and k < .8: [up.__setitem__((a + (h > 2), b - h), oil('WWlgk'[min(4, h // 2 + int(k * 3))], h * 3 + a, 3)) for h in range(round(6 * (1 - k)) + 1)]
        sc.flat(Cell(px, True), x, y) if px else None; sc.put(Cell(ink(up), True), x, y, shadow=False, z=-1) if up else None
    c.each.append(d); c.burst('turf', x, y, 1, 4 + l // 4, 1.6, 180 if f < 0 else 0, 120, lift=1.6, shape='leaf', rest=16, glow=False); c.burst('dirt', x, y, 1, l // 5, 1.4, lift=1.7, shape='chip', rest=14, glow=False)
# ---- the shapes it learns: tongues of metal, and what sits on them (EXTRA), so each is that mob's own thing
W3 = lambda *p: prof(*p)
SHAPES.update(
    arch=shp((27, -9, 14, 0, prof((0, 1.2, 1.2), (.4, 2.2, 2.2), (.8, 2.6, 2.6), (1, 3.4, 3.4)))),
    grazer=shp((21, 0, 0, 0, prof((0, 1, 1), (.2, 1.8, 1.8), (.9, 2, 2), (1, 1, 1)))),
    crab=SHAPES['claw'], collie=shp((9, 3, 0, 0, prof((0, .9, .9), (1, .6, .6)))),
    banger=shp((24, 0, 0, 0, prof((0, 3.4, 3.4), (.12, 4, 4), (.3, 3, 3), (.62, 3, 3), (.8, 4.4, 4.4), (.95, 7.6, 7.6), (1, 7, 7)))),
    tripod=shp((25, 0, 0, 0, prof((0, 2.4, 2.4), (.12, 2.8, 2.8), (.3, 1.5, 1.5), (1, .5, .5))), (24, -3, -19, 0, prof((0, 1.6, 1.6), (.5, 1.5, 1.5), (1, .4, .4))), (24, 3, 19, 0, prof((0, 1.6, 1.6), (.5, 1.5, 1.5), (1, .4, .4)))),
    kite=shp((21, 0, 0, 0, prof((0, 1, 1), (.3, 3.4, 3.4), (.88, 11, 11), (1, 8, 8)))),
    pigeonhole=shp((23, 0, -23, 0, prof((0, 2.4, 2.4), (.78, 2.4, 2.4), (.8, 2.4, 6), (1, 2.4, 6))), (23, 0, 23, 0, prof((0, 2.4, 2.4), (.78, 2.4, 2.4), (.8, 6, 2.4), (1, 6, 2.4)))),
    ogre=shp((28, 0, 0, 0, prof((0, 1.8, 1.8), (.1, 1.2, 1.2), (.36, 1.6, 1.6), (.5, 4.4, 4), (.6, 7.4, 6.6), (.9, 7.8, 7), (1, 5, 4.6)))),
    cobra=shp((17, -5, 0, 0, prof((0, 1.4, 1.4), (.3, 2, 2), (.5, 6.4, 6), (.72, 8.4, 7.6), (.9, 5.4, 5), (1, 2.4, 2.4)))),
    suit=shp((9, 0, 0, 0, prof((0, .9, .9), (1, .7, .7)))),
    demon=shp((26, -5, 0, 0, prof((0, 1, 1), (.18, 1.4, 2), (.3, 1.6, 7), (.38, 1.8, 2.6), (.52, 1.8, 7), (.6, 1.8, 2.4), (.75, 1.6, 5.4), (.83, 1.2, 1.6), (1, .2, .2)))))
for n_ in ('tripod', 'crab', 'pigeonhole'): SHAPES[n_] = [(t[0], *t[1:]) for t in SHAPES[n_]]
RANK = dict(k=0, n=0, w=1, g=1, r=2, b=1, p=2, u=2, i=3, o=3, l=3, y=3, s=4, e=4, W=4)
def cast(px, level, t=0):                            # any drawn thing as his metal: black, its lit edges green, its brightest px the glint of the level
    out = {}
    for (x, y), v in px.items():
        q = RANK.get(v, 1); edge = px.get((x, y - 1), 'k') == 'k' or px.get((x - 1, y), 'k') == 'k'; band = level > 1 and (x * .7 + y - t * .8) % 26 < 3
        out[x, y] = 'k' if v == 'k' else oil('l' if q > 3 or q > 1 and edge else 'g' if q > 2 or q and edge or band else 'k', x * .8 + y - t, level)
    return out
def cellof(kind, what='walk', i=0):
    if kind in ('crab', 'banger'): q = (CRAB if kind == 'crab' else BANG)(what); return q[i % len(q)]
    q = mob.frames(kind, what); return q[i % len(q)]
def cutout(kind, what, x0, x1, y0, y1, at): return {(x - at[0], y - at[1]): v for (x, y), v in cellof(kind, what).px.items() if x0 <= x <= x1 and y0 <= y <= y1}
def lay(px, at, ang=0, flip=False):                  # a small drawn thing at a px, turned
    px = {(x, -y if flip else y): v for (x, y), v in px.items()}; px = rot(Cell(px), ang).px if abs(ang) > 4 else px; return {(round(x + at[0]), round(y + at[1])): v for (x, y), v in px.items()}
def on(at, ang, r, z=0): a = math.radians(ang); return at[0] + math.cos(a) * r - math.sin(a) * z, at[1] + math.sin(a) * r + math.cos(a) * z
def flame(px, x, y, h, t, seed=0, tones='Wsor'):     # a tongue of fire, its foot at x, y
    w = h * .36
    for j in range(-1, round(h) + 1):
        k = max(0, j) / h; b = w * (math.sin(min(1, k * 1.5 + .28) * math.pi * .72)) * (1 - k ** 2); o = math.sin(t * .55 + seed + j * .5) * 1.7 * k
        for i in range(-round(b) - 1, round(b) + 2):
            if abs(i) <= b + .3: q = abs(i) / max(.7, b) * .55 + k * .75; px[round(x + i + o), round(y - j)] = tones[min(3, int(q * 3.4))]
    return px
def x_shears(m, at, ang, L, f):                      # a bar of blades, every other one runs to and fro
    out = {}; n = (4, 4, 5)[m.level - 1]; run = 1.6 * math.sin(m.c.t * (1.5 if m.busy else .2))
    for i in range(n): q = on(at, ang, L * (.2 + .8 * i / (n - 1)) + (run if i % 2 else -run), -1); out.update(tongue(m.level, q, ang - 68 + 5 * i, (8.6 + i * .8, -1.6, 0, 0, prof((0, 2.4, 2.4), (.5, 1.9, 1.9), (1, .2, .2))), 0, m.big, 0, 0, f))
    return out
def x_hound(m, at, ang, L, f):
    if m.away: return {}
    q = on(at, ang, L); return lay(cast(cutout('collie', 'walk', -30, 30, -30, 0, (6, 0)), m.level, m.c.t), (max(q[0], at[0] + 8) + 4, 1))
def x_horn(m, at, ang, L, f): q = on(at, ang, L - 1); e = on(at, ang, L * .1, -4); out = {}; [out.__setitem__(tuple(round(v) for v in on(q, ang, 0, z / 2)), 'k' if abs(z) < 9 else oil('l', z, m.level)) for z in range(-13 - m.level, 14 + m.level)]; return flame(out, e[0], e[1], 3 + m.c.t % 3 + 4 * m.busy, m.c.t)
def x_lens(m, at, ang, L, f): q = on(at, ang, 2); return ink({(round(q[0] + i), round(q[1] + j)): 'W' if i + j < 0 else 'y' if i + j < 2 else 'b' for i in range(-2, 3) for j in range(-2, 3) if i * i + j * j < 7})
def x_studs(m, at, ang, L, f):                       # spikes out of the club's head
    out = {}; w = SW[m.level - 1]
    for r, z in ((.62, -7), (.78, -7.6), (.92, -6.6), (.66, 6.2), (.84, 6.8), (1.02, 0)):
        for j in range(4): q = on(at, ang, L * r, (z + (j if z > 0 else -j if z < 0 else 0)) * w); q = on(q, ang, j if not z else 0); out[round(q[0]), round(q[1])] = oil('W' if j > 2 else 'l' if j else 'g', r * 40, m.level); j < 2 and out.setdefault((round(q[0]) + 1, round(q[1])), 'k')
    return ink(out)
def x_snake(m, at, ang, L, f): return lay(cast(cutout('cobra', 'hit', 1, 22, -36, -21, (6, -27)), m.level, m.c.t), on(at, ang, L * .95, -2), ang + 8 if ang > -40 else -20)
def x_case(m, at, ang, L, f):
    if m.away: return {}
    return lay(CASE(m.level, m.c.t), on(at, ang, L), ang - 90 if m.busy else 0)
def CASE(lv, t=0): q = cast(cutout('suit', 'walk', -7, 9, -13, -2, (1, -13)), lv, t); x0, x1, y0 = min(x for x, _ in q), max(x for x, _ in q), min(y for _, y in q); c = (x0 + x1) // 2; q.update(ink({**{(c + i, y0 - 3): oil('l', i, lv) for i in range(-3, 4)}, **{(c + i, y0 - j): oil('g', i, lv) for i in (-3, 3) for j in (1, 2)}})); q.update({(x, y0 + 4): 'k' for x in range(x0, x1 + 1)}); q.update({(c + i, y0 + 4 + j): 'yW'[lv > 2] for i in (-1, 0) for j in (0, 1)}); return q
def x_fire(m, at, ang, L, f):
    out = {}
    if not m.lit: q = on(at, ang, L * .86, 1); flame(out, *q, 5 + m.c.t // 3 % 2, m.c.t)      # a pilot light: it is a blade that takes fire
    for i in range(m.lit): q = on(at, ang, L * (.92 - .3 * i), 1); flame(out, *q, 8 + 1.5 * m.level, m.c.t, i * 2)
    return ink(out)
EXTRA = dict(grazer=x_shears, collie=x_hound, banger=x_horn, tripod=x_lens, ogre=x_studs, cobra=x_snake, suit=x_case, demon=x_fire)
import body_cast
_way = body_cast.way_now
def way_now(s, p, f, level, i):                      # our own bends in his tail: the arch opened by the shape that hangs in its hand, and out behind him or in under him
    W = _way(s, p, f, level, i)
    if not s or s.lying or not (s.load or s.lash): return W
    n = len(W); c = round(n * .42); R = W[c]; g = 1 if W[-1][0] > 0 else -1; out = W[:c]
    for j in range(c, n):
        u = (j - c) / (n - 1 - c); w = W[j]
        for X, H, B, k in ((28 * g, 17, 15, .82 * s.load), (*s.tailto, 6, s.lash)): w = tuple(lerp(a, b, k) for a, b in zip(w, (lerp(R[0], X, u), lerp(R[1], 0, u), lerp(R[2], H, u) + B * math.sin(math.pi * u))))
        out.append(w)
    return out
body_cast.way_now = way_now
Alien.lash = Alien.load = 0; Alien.tailto = (-36, 9)
def tailblow(c, me, m, after_=0):                    # level 3: a light, and the oldest shape strikes by itself who stands behind him
    k = [n for n in m.know if n != m.name][::-1]; q = [f for f in c.foes if not f.hidden and not f.grip and -72 < (f.x - me.x) * me.f < -14 and abs(f.y - me.y) < 16]
    if me.level < 3 or len(k) < 2 or not q: return
    yield from wait(after_); f = max(q, key=lambda f: (f.x - me.x) * me.f); me.tailto = (-34, 9)
    for i in range(5): me.lash = -.3 * EASE['both']((i + 1) / 5); yield
    x = (f.x - me.x) * me.f + 21; me.tailto = (max(-44, min(-20, x)), 10)
    for i in range(3): me.lash = lerp(-.3, 1.04, ((i + 1) / 3) ** 1.5); yield
    bite(c, f, -me.f * 3.4, 1.8, .9, 7, dmg=2, jolt=3, stun=24)
    for i in range(4): yield
    for i in range(8): me.lash = 1 - EASE['both']((i + 1) / 8); yield
    me.lash = 0
def older(me):                                       # a hand more each level, a shape more: the one before in the far hand, the first hangs from the hand of his tail
    m = me.c.metal; k = [n for n in m.know if n != m.name][::-1]
    if len(k) < 2 or me.level < 3 or me.flow: return {}
    x, y = body_cast.palm(me); u = max(0, min(1, me.lash)); g = 1 if x > 0 else -1; return m.kept(k[1], (x - 2 * u, y - 4 - 3 * u), lerp(90 - 28 * g, 178, u), .62)
# ---- foes: the game's own frames, never turned or bent
class Mob(mob.Mob):
    keep = 22; carry = None; flee = False; free = False; life_ = 5; act_ = None; burn = 0; ill = 0
    def __init__(s, c, x, y, kind='crab', dir='left'):
        if kind in ('crab', 'banger'): Foe.__init__(s, c, x, y, kind == 'banger', dir); s.kind, s.show = kind, None
        else: super().__init__(c, x, y, kind, dir)
        s.life_ = 99 if s.big else 5; s.over.append(s.sick); s.gone = False
    def cell(s): return Foe.cell(s) if s.kind in ('crab', 'banger') else super().cell()
    def sick(s, _=None):                             # its stacks as the game shows them: flames on the body, purple drops
        out = {}; t = s.c.t
        for i in range(s.burn): flame(out, (-4, 4, 0)[i] * (1.5 if s.big else 1), -s.high * (.5, .8, 1.25)[i], 8 + 3 * i, t, i * 2.1)
        out = ink(out)
        for i in range(3 if s.ill > 0 else 0): k = (t * .7 + i * 7) % 18; out.update({(round(math.sin(i * 2.4 + 1) * 7) + a, round(-s.high * 1.3 + k)): v for a, v in ((0, 'i'), (1, 'p'))})
        return out
    def strike(s, on_=None, back=11, go=7):          # its own blow: wind up and hit frames, or it draws back and comes
        s.held_ = True
        for i in range(back + 14):
            if s.hidden: return
            s.show = None if s.kind in mob.ON_SHEET or s.kind in ('crab', 'banger') else 'wind' if i < back else 'hit'; s.shake = 3 < i < back; s.x += -.5 * s.f if i < back else go / 2 * s.f if i < back + 2 else 0
            if i == back + 1: on_() if on_ else None
            yield
        s.show = None; s.held_ = False; s.shake = 0
    def tick(s):
        super().tick(); s.turn = s.lean = 0; s.sq = 1; s.ill -= 1
        if s.big and s.way is not None and s.c.me.solid: s.dir = s.dir if s.free else 'right' if s.c.me.x > s.x else 'left'      # a big one never turns its back on him
        if s.ill > 0 or s.burn: s.stunned = max(s.stunned, 1) if s.c.t % 9 < 3 else s.stunned
        if s.carry and s.grip: s.carry()
        if s.grip or s.hidden: return
        me = s.c.me; dx = s.x - me.x; w = 22 + 6 * s.big
        if abs(dx) < w and abs(s.y - me.y) < 9 and me.solid: s.x += (1 if dx >= 0 else -1) * min(2.5, w - abs(dx))
        for o in s.c.foes:
            if o is s or o.hidden or o.grip: continue
            dx, dy = s.x - o.x, s.y - o.y; r = s.keep + 5 * (s.big or o.big); d = math.hypot(dx, dy * 1.7)
            if d < r: k = (r - d) * .12; s.x += (1 if dx >= 0 else -1) * k; s.y += (1 if dy >= 0 else -1) * k * .4
        if s.flee: s.hidden = s.x > 200 or s.x < -24; return
        s.free = s.free and not 14 < s.x < 162
        if not s.free: s.x = max(14, min(162, s.x)); s.y = max(44, min(92, s.y))
    def hit(s, vx=1.5, vy=0, up=0, stun=14, spin=0, *a, **k): k.setdefault('scrap', False); super().hit(vx, vy, up, stun, 0, *a, **k)
    def seek(s, gap=30, dy=0, speed=.8): me = s.c.me; s.way = lambda: (me.x + (gap if s.x > me.x else -gap), me.y + dy); s.speed = speed; return s
    def scrap(s, way=1):
        if s.hidden: return
        s.stunned = 0; s.flash = 0; shatter(s.c, s, 5, 1.7, None, 1.6, 26, 3, way * 1.1); s.c.burst('steel', s.x, s.y, s.high, 4, 2.2, 0 if way > 0 else 180, 120, lift=2.2, shape='shard', rest=16, streak=0, life=22)
WHO = 'casta'                                        # metal.py puts one of its three here
STANCE = dict(right=(P(near=(13, -11)), -50), down=(P(near=(-11, -8)), -112), up=(P(near=(11, -8)), -68))
G = lambda t, **k: dict(cast=dict(turn=-t * .5))
LUNGE = ((-7, 0), (8, 0))                            # the step of a blow: his trunk stays up, his head over the front foot; the arm and the metal go far
def out_(near, low=0, hang=30): return P(sink=1.5 + 2 * low, lean=.16 + .12 * low, near=near, head=(3 - low, -2 + 1.5 * low), feet=LUNGE, hang=G(hang))
# ---- his head never jumps. a way is told by the px his head goes: what the pose pushes it (hx) and what his feet go
STRIKE = {1: (8,), 2: (7.5, 11.8), 3: (7, 11.8, 11.6), 4: (5, 7.9, 11.8, 11.6), 5: (4, 7.5, 11.5, 11.8, 11.5), 6: (4, 6.5, 7.9, 11.5, 11.8, 11.5), 7: (3.5, 6, 7.9, 7.9, 11.5, 11.8, 11.5), 8: (3.5, 5.5, 7.5, 7.9, 7.9, 11.5, 11.8, 11.5)}      # out of the crouch slow, then three fast frames, held on contact
SOFT = 5.8                                           # all else: px a frame at most
def hx(p): k = p.lean if p.lean < .3 else .3 + (p.lean - .3) * .4; return 15 * .85 * k + p.head[0]
def hy(p): return p.sink + p.head[1]
def need(D, n=1): return next((i for i in range(n, 9) if sum(STRIKE[i]) >= abs(D)), 8) if n < 9 else n      # frames a blow of D px wants
SHORT = {1: (1,), 2: (.3, .7), 3: (.12, .25, .63), 4: (.05, .11, .24, .6)}       # a way under 24 px is no lunge: it gathers, then the last frame is the blow, up to 15 px, his trail in it
def short(D, n): return abs(D) < 24 and n in SHORT
def struck_in(D, n, far=False): q = STRIKE[n] if far or not short(D, n) else SHORT[n]; g = sum(q); return [sum(q[:i + 1]) / g for i in range(n)]
def flat(D, n, how, top=SOFT):                       # an eased way of D px in n frames, its fast middle cut down to top px and what is cut laid on its slow ends
    n = max(n, math.ceil(abs(D) / 7.3 - .01)); top = max(top, abs(D) / n); e = [EASE[how]((i + 1) / n) for i in range(n)]; w = [b - a for a, b in zip([0] + e, e)]; top = top / max(1e-6, abs(D))
    if max(w) <= top: return e
    for _ in range(30): over = sum(max(0, q - top) for q in w); room = [i for i, q in enumerate(w) if q < top - 1e-6]; w = [min(q, top) for q in w]; w = [q + over / len(room) * (i in room) for i, q in enumerate(w)] if room else w
    g = sum(w); return [sum(w[:i + 1]) / g for i in range(n)]
class Cast(Alien):
    def tick(s): super().tick(); m = s.c.metal; m.tick(s); s.load += ((s.level > 2 and sum(n != m.name for n in m.know) > 1) - s.load) * (1 if s.c.t < 3 else .25)
    def go(s, dx, dy=0, run=False, hold=None, ang=None, **k):       # the metal is carried low and ahead, off his face
        a = (-14 if run else -36) if ang is None else ang; hold = hold or dict(near=(14, -7 if run else -9))
        p0 = s.p; i = 0
        for _ in super().go(dx, dy, run=run, hold=hold, **k):
            s.ang += max(-9, min(9, (a - s.ang) * .3)); i += 1
            if not s.asis and i < 12: s.p = p0.mix(s.p, i / 12)
            yield
    asis = False                                     # the scenes the user took px for px
    def play(s, *ks):                                # as Alien.play, but the way of his head is even: a blow (snap, or into with a smear) by STRIKE, a wind-up before it gives it the frames it wants, all else by flat
        if s.asis or s.side_ != 'right': yield from super().play(*ks); return
        way = []; q = s.p
        for k in ks: way.append(k.go + hx(k.pose) - hx(q)); q = k.pose
        hits = [(k.how in ('snap', 'reach') or k.how == 'into' and k.smear) and k.go >= 0 and D > 0 for k, D in zip(ks, way)]; N = [need(D, k.n) if h else k.n for k, h, D in zip(ks, hits, way)]
        for i in range(1, len(ks)):
            if hits[i] and not hits[i - 1]: N[i - 1] = max(3, N[i - 1] - (N[i] - ks[i].n)) if N[i - 1] > 3 else N[i - 1]
        for k, h, D, n in zip(ks, hits, way, N):
            fast = k.how in ('snap', 'reach'); T = struck_in(D, n, k.how == 'reach') if h and n < 9 else flat(D, n, 'out' if fast else k.how, 11.5 if fast else SOFT); a, x, y, l0, g0, g1 = s.p, s.x, s.y, s.lift, s.ang, s.ang2; s.calm = False; s.smearing = k.smear
            for t in T:
                s.p = a.mix(k.pose, t); s.x = x + k.go * t * s.f; s.y = y + k.side * t
                if k.ang is not None: s.ang = lerp(g0, k.ang, t)
                if k.ang2 is not None: s.ang2 = lerp(g1, k.ang2, t)
                if k.lift is not None: s.lift = lerp(l0, k.lift, t)
                yield
            s.smearing = False
    def stand_(s, m, n): yield from s.play(Key(P(sink=1, near=(13, -11)), n, how='both', ang=-34))
    def face(s, d): s.dir = d; s.rest, s.restang = STANCE['right' if d == 'left' else d]
    def live(s):                                     # the shape before the newest lies in his far hand, low
        p = super().live(); m = s.c.metal
        if s.level > 1 and s.side_ == 'right' and not p.far and not s.flow and any(n != m.name for n in m.know): q = max(0, min(1, (p.lean - .04) / .2)); p.far = (lerp(15, -7, q), -4 - 2 * q)
        return p
def stage_(level, foes=(), x=46, y=70, shape='home', seed=5):
    c = Stage(seed=seed); m = Metal(c, level, shape); m.busy = m.away = 0; m.lit = 0
    m.kept = lambda n, at, ang, k: cast(rot(Cell(cutout('collie', 'walk', 3, 16, -18, -6, (9, -12))), 0).px, level) and lay(cast(cutout('collie', 'walk', 3, 16, -18, -6, (4, -10)), level), at) if n == 'collie' else lay(cast(cutout('suit', 'walk', -7, 9, -13, -2, (1, -13)), level), at) if n == 'suit' else small(m, n, at, ang, k)
    def far(at, a, me): k = [n for n in m.know if n != m.name][::-1]; return m.kept(k[0], at, 8 if at[0] > 5 else 172, .62) if k and level > 1 else {}
    me = Cast(c, x, y, WHO, level, 'right', STANCE['right'][0], lambda at, a, me: m.px(at, a, me.f), far, ang=STANCE['right'][1]); me.under.append(older); me.shade = 12
    F = [Mob(c, *f) for f in foes]
    for i in range(24): m.c.t += 1; m.tick(me)
    m.way.clear(); return c, me, m, F
def small(m, n, at, ang, k):
    out = {}; L0 = SHAPES[n][0][0] * SL[m.level - 1] * k; b, m.big = m.big, k
    for i, g in reversed(list(enumerate(SHAPES[n]))): out.update(tongue(m.level, at, ang, g, 0, k, 0, 0, 1, 0, True, 'pleat' if n == 'kite' else None))
    if n in EXTRA and n != 'demon': out.update(EXTRA[n](m, at, ang, L0, 1))
    m.big = b; return out
def blow(me, m, a0, a1, pre=None, hit=None, n=(6, 3, 3, 6), go=5, on_=None, big=None, key='light', back=-3, shape=None):
    """one deed of the metal: back, along a0 to a1, hangs, comes home. He strikes as a snake does: neck and hand shoot out together"""
    if key == 'light': me.c.go(tailblow(me.c, me, m, 2))
    keys.tap(key) if key else None; pre = pre or P(sink=2, lean=-.2, near=(12, -17), head=(-2, 0), hang=G(-16)); hit = hit or out_((20, -14), 0, 34); D = hx(hit) - hx(pre) + go - back; N = need(D, n[1]); n0 = max(3, n[0] - N + n[1])
    m.to(shape or m.name, n0, big) if shape or big else None; yield from me.play(Key(pre, n0, back, 'both', ang=a0 if a0 < 90 else a0 - 360)); me.ang = m.olda = a0; b1 = m.big; x = me.x
    for i, t in enumerate(struck_in(D, N)): u = t if short(D, N) else max(0, (i + 1 - N + n[1]) / n[1]) ** 1.4; me.p = pre.mix(hit, t); me.ang = lerp(a0, a1, u); me.smearing = me.ang < 60 and u > 0; m.big = b1 * (1 - .5 * max(0, math.sin(math.radians(me.ang))) * (a0 > 90)); me.x = x + me.f * (go - back) * t; yield      # he is on his way before the arm whips
    m.big = b1; on_() if on_ else None; me.smearing = False; yield from me.play(Key(hit, n[2], 1, ang=a1 + (a1 - a0) * .06)); yield from me.play(Key(me.rest, n[3], how='both', ang=me.restang)) if n[3] else ()
def bite(c, f, vx=2.4, up=0, size=1.0, high=None, way=None, wide=150, stun=18, jolt=2, dmg=1, star=True, vy=0):
    s = 1 if vx >= 0 else -1; h = high if high is not None else f.high; splash(c, f.x - s * 3, f.y, h + f.lift, way if way is not None else (0 if s > 0 else 180), size, wide) if star else None; f.hit(vx, vy, up, stun); f.hits += dmg - 1; c.jolt = max(c.jolt, jolt); f.scrap(s) if f.hits >= f.life_ else None
def reach_(c, m, more=0, dy=14): return sorted(ahead(c, 16 + m.len() + more, dy), key=lambda f: abs(f.x - c.me.x))
def first(c, dy=16): me = c.me; q = [f for f in c.foes if not f.hidden and (f.x - me.x) * me.f > 0 and abs(f.y - me.y) < dy]; return min(q, key=lambda f: abs(f.x - me.x)) if q else None
def near_to(me, c, m, more=0):                       # how far he shoots forward so that the thing's end meets who stands ahead
    f = first(c); return max(2, min(26, (f.x - me.x) * me.f - 14 - m.len() * .8 - more)) if f else 6
def sod(c, x, y, r, n=9):                            # the turf jumps away, unevenly
    for i in range(n): a = i / n * math.tau + random.uniform(-.2, .2); c.burst('dirt' if i % 3 == 0 else 'turf', x + math.cos(a) * r * .5, y + math.sin(a) * r * .2, 1, 1, 2, math.degrees(a), 30, lift=1.8, shape='chip' if i % 3 == 0 else 'leaf', rest=16, glow=False)
def coat(px, k, T, seed=0):                          # the metal runs down over a thing from its top, in drips, a bright rim ahead of it
    ys = [y for _, y in px]; a, b = min(ys), max(ys); return {(x, y): T[0] if (y - a) / max(1, b - a) - (k * 1.5 - .35 * soft(x * 1.6, seed, 2) - .1) > -.12 else v for (x, y), v in cast(px, T[1], seed).items() if (y - a) / max(1, b - a) - (k * 1.5 - .35 * soft(x * 1.6, seed, 2) - .1) <= 0 and v}
def learn(c, me, m, f, quick=True):
    """light held: the metal bows onto a mob, runs down over it as a skin; the skin steps off it, whole, in the mob's own shape, and pours into his hand"""
    keys.press('light', 1); n0, n1, n2, n3 = (3, 3, 3, 7) if quick else (6, 4, 7, 12); way, f.way = f.way, None; f.stunned = 40; f.vx = f.vy = 0; gap = abs(f.x - me.x); far = 24 * SL[m.level - 1]; up_ = f.y - f.high * 1.5 - (me.y - 14); big = max(.55, min(1.15, math.hypot(gap - 16, up_) / far)); m.to('arch', n0, big); want = 16 + math.sqrt(max(60, (far * big) ** 2 - up_ ** 2)); k_ = [0.0]; aim = max(-68, math.degrees(math.atan2(up_, want - 16)) - 10); T = ('yyW'[m.level - 1], m.level)
    yield from me.play(Key(P(sink=1, lean=-.1, near=(10, -18), hang=G(-10)), n0, (gap - want) * .5, 'both', ang=min(-62, aim - 24)), Key(P(sink=2, lean=.24, near=(16, -14), head=(2, 1), feet=((-5, 0), (6, 0)), hang=G(20)), n1, (gap - want) * .5, 'both', ang=aim)); f.shake = 1; c.jolt = 1; splash(c, f.x, f.y, f.high * 1.6, -90, .5, 160)
    def skin(s): o, s.over = s.over, []; px = s.cell().px; s.over = o; return coat(px, k_[0], T)
    f.over.append(skin)
    for i in range(n2): k_[0] = (i + 1) / (n2 - 1.5); f.stunned = 24; yield from me.play(Key(P(sink=2 + i % 2 * .6, lean=.24, near=(16, -14), head=(2, 1 + i % 2 * .5), feet=((-5, 0), (6, 0)), hang=G(20)), 1))
    f.over.remove(skin); f.shake = 0; keys.stage(1); Q = {(x * (f.f if f.f < 0 else 1), y): v for (x, y), v in cellof(f.kind).px.items()}; Q = cast(Q, m.level); x0, y0 = f.x, f.y; t0 = c.t; n = n3; m.hide = True; to = [0, 0]
    def double(sc, t):                               # its shape in his metal: one step off the mob, then head first into the hand
        k = (t - t0) / n
        if k >= 1: return
        off = 12 * min(1, k * 2.4); out = {}
        for (x, y), v in Q.items(): u = max(0, min(1, (k - .42) * 2.6 - .7 * soft(x * .7, y * .7, 5))); u = u * u; out[round(lerp(x0 - me.f * off + x, to[0], u) - me.x), round(lerp(y + 1 + y0 - me.y, to[1], u))] = v
        sc.put(Cell(out, True), me.x, me.y + 1, shadow=False, z=2)
    c.each.append(double); p0 = me.p
    for i in range(n):
        h = me.hand(); to[:] = [me.x + me.f * h[0], h[1]]; yield from me.play(Key(p0.mix(P(sink=1, lean=-.12 * min(1, i / 6), near=(13, -13), hang=G(-10)), min(1, (i + 1) / 4)), 1, -.5, 'line', ang=lerp(me.ang, -40, min(1, (i + 1) / 3)))); f.stunned = 6
        if i == n - 5: m.know = ([q for q in m.know if q != f.kind] + [f.kind])[-m.level:]; m.now = SHAPES[f.kind]; m.big = .3; m.to(f.kind, 6, 1.0); m.hide = False
    keys.let('light'); f.way = way
# ---- one function a mob: light, heavy. S_: how huge
def drops_in(c, f, me, r=16): splash(c, f.x, f.y, f.high, 0 if me.f > 0 else 180, .7, 300)
def grazer(c, me, m, heavy=False, S_=1.0, key='auto'):          # shears: two snips low; heavy: he lies down and mows a strip ahead
    LOW = out_((19, -7), 1, 20)
    if not heavy:
        keys.tap('light') if key else None; m.busy = 1; A = P(sink=3, lean=.05, near=(9, -9)); d = near_to(me, c, m, 4) + 2; e = need(d + hx(LOW) - hx(A), 3) - 3; yield from me.play(Key(A, max(3, 5 - e), -2, 'both', ang=-8))
        for q in range(2):
            yield from me.play(Key(LOW, 3, d if not q else 6, 'snap', ang=8 - 14 * q, smear=True)); [bite(c, f, me.f * 1.4, 0, .6, 5, dmg=1 + q) for f in reach_(c, m)[:2]]; mown(c, me.x + me.f * 30, me.y, 14); yield from me.play(Key(LOW, 3, -1))
        m.busy = 0; yield from me.settle(6); return
    keys.tap('heavy') if key else None; m.busy = 1; m.to('grazer', 7, 1.25 * S_); A = P(sink=5, lean=-.1, near=(6, -7), hang=G(-14)); yield from me.play(Key(A, 8, -8, 'both', ang=4)); got = []; far = min(64, (136 - me.x) if me.f > 0 else me.x - 40)
    for i in range(16):
        t = EASE['both']((i + 1) / 16); w = EASE['both'](i / 16); me.going = 3; me.fast = True; me.x += me.f * far * (t - w); w_ = i * .9; me.p = A.mix(P(sink=5.5, lean=.45, near=(18, -5), head=(0, i % 2 * .6), feet=((-2 - 7 * math.sin(w_), -3.5 * max(0, math.cos(w_))), (3 + 7 * math.sin(w_), -3.5 * max(0, -math.cos(w_)))), hang=G(40)), min(1, (i + 1) / 4)); me.ang = 5; tip = me.x + me.f * (18 + m.len() * .7)
        if i % 2: mown(c, tip, me.y, 11); c.burst('turf', tip, me.y - 4, 3, 2, 2.4, -90, 60, lift=2.2, shape='leaf', rest=20, glow=False); c.burst('turf', tip, me.y + 4, 3, 2, 2.4, 90, 60, lift=2.2, shape='leaf', rest=20, glow=False)
        for f in reach_(c, m, 2, 15):
            if f not in got: got.append(f); bite(c, f, me.f * 2, 2.6, .9, 6, vy=1.5 if f.y >= me.y else -1.5, dmg=3)
        yield
    m.busy = 0; m.to('grazer', 6, 1.0); yield from me.settle(8)
def mown(c, x, y, l, life=64):                       # shorn grass: two tones in rows, stubble, gone unevenly
    t0 = c.t; s = random.randrange(99)
    def d(sc, t):
        k = (t - t0) / life
        if k < 1: sc.flat(Cell({(i, j): 'g' if (j + 20) % 4 < 2 else 'w' if (i * 3 + j) % 7 == 0 else 'g' for i in range(-l // 2 - 1, l // 2 + 2) for j in range(-8, 9) if (j + 20) % 4 < 2 and soft(i + s, j, s) > k * 1.1 + .12 * (abs(j) > 5) or (i * 3 + j) % 11 == 0 and k < .5}, True), x, y)
    c.each.append(d)
def crab(c, me, m, heavy=False, S_=1.0, key='auto'):            # a claw that grabs and flings; heavy: a shell shuts round him, he rolls and rebounds
    if heavy: yield from roll(c, me, m, S_, key); return
    keys.tap('light') if key else None; f0 = first(c); d0 = max(-20, min(30, (f0.x - me.x) * me.f - 18 - m.len() * .8)) if f0 else 4
    A = P(sink=2, lean=-.18, near=(7, -14), hang=G(-14)); R = out_((19, -12)); w = max(3, 9 - need(d0 + hx(R) - hx(A), 3))
    for i in range(w): me.p = me.p.mix(A, .4 if w > 4 else .55); m.open = 24 * (i + 1) / w; me.ang += (0 - me.ang) * .5; yield
    yield from me.play(Key(R, 3, d0, 'snap', ang=0, smear=True)); got = reach_(c, m, 2); f = got[0] if got else None; m.open = 4; yield; m.open = -5
    if f: bite(c, f, 0, 0, .7, wide=300, stun=40)
    if f and not f.big and not f.hidden:
        f.grip = True; hold_ = lambda: (setattr(f, 'x', me.x + me.f * (17 + math.cos(math.radians(me.ang)) * m.len() * .72)), setattr(f, 'y', me.y + .5), setattr(f, 'lift', max(0, 6 - math.sin(math.radians(me.ang)) * m.len() * .72)))
        for i in range(4): hold_(); f.stunned = 30; yield
        me.smearing = True
        for i in range(6): me.p = me.p.mix(P(sink=0, lean=-.2, near=(9, -18), hang=G(-20)), .3); me.ang = -96 * ((i + 1) / 6) ** 1.5; hold_(); f.stunned = 30; yield
        for i in range(3): me.ang = -96 + 84 * (i + 1) / 3; me.p = me.p.mix(R, .5); hold_(); yield
        me.smearing = False; m.open = 26; f.grip = None; yield from thrown(c, me, f, 4.4)
    yield from me.settle(5); m.open = 0
def thrown(c, me, f, v, n=11, up=.8):                 # who flies strikes whom he meets; both are hurt on that frame
    f.hit(v * me.f, 0, up, 30); f.lift = max(f.lift, 6)
    for i in range(n):
        o = [q for q in c.foes if q is not f and not q.hidden and abs(q.x - f.x) < 14 + 4 * q.big and abs(q.y - f.y) < 16]
        if o: bite(c, o[0], 2.6 * me.f, 1, 1.0, dmg=2); c.stop = 2; f.scrap(-me.f * .4); break
        yield
    f.hits += 2
def crash(c, f, way=1):                              # thrown, it breaks where it comes down
    for i in range(44):
        yield
        if f.hidden: return
        if i > 2 and f.lift <= 0: break
    sod(c, f.x, f.y, 8, 5); f.scrap(way)
def shell(c, me, m, R, st):                          # plates that shut over him from the tail to the head, two claws and four legs left outside
    def ball(sc, t):
        if not st['on']: return
        px = {}; k = min(1, st['k']); lv = me.level; a0 = st['a']; far = {}
        if k >= 1:
            for i in (1, 2, 4, 5): w = i / 6 * math.tau + a0; far.update({(round(math.cos(w) * (R + j) + (j > 3) * math.sin(w) * -1.6), round(math.sin(w) * (R + j) - R + (j > 3) * math.cos(w) * 1.6)): 'g' if j < 3 else 'l' for j in range(7)})
            far = ink(oiled(far, lv, t))
            for i in (0, 3): w = i / 6 * math.tau + a0; far.update(small(m, 'crab', (math.cos(w) * (R - 1), math.sin(w) * (R - 1) - R), math.degrees(w), .5))
        for x in range(-22, 23):
            for y in range(-44, 3):
                u, v = x / R, (y + R) / R; r = math.hypot(u, v)
                if r > 1 or (math.degrees(math.atan2(v, u * me.f)) - 180) % 360 > 360 * k + 2: continue
                w = math.atan2(v, u) - a0 + r * 1.1; q = (w / math.tau * 6) % 1; lit = u * .55 + v * .8
                px[x, y] = 'k' if q < .16 or r < .16 else 'l' if lit < -.5 and q > .45 else 'g' if lit < .15 and .25 < q < .7 or q > .9 and lit < .5 else 'k'
        sc.flat(Cell({(x, y): 'g' for x in range(-15, 16) for y in range(-2, 4) if (x / 13) ** 2 + ((y - .5) / 2.8) ** 2 <= 1}), me.x, me.y); sc.put(Cell({**far, **ink(oiled(px, lv, t))}, True), me.x, me.y, lift=me.lift, shadow=False, z=1)
    return ball
def shut(c, me, m, st, n=6):
    m.hide = True; me.solid = False; me.tailto = (1, 7); c.each.append(shell(c, me, m, st['R'], st)); p0 = me.p; C = P(sink=6, lean=-.05, head=(-3, 5), near=(4, -9), hang=G(-10))
    for i in range(n): me.lash = (i + 1) / n; st['k'] = (i + 1) / n; me.p = p0.mix(C, (i + 1) / n); yield
    me.hidden = True
def opened(c, me, m, st, n=5):
    me.lift = 0; me.hidden = False; me.p = P(sink=6, head=(-3, 5), near=(4, -9))
    for i in range(n): st['k'] = 1 - (i + 1) / n; me.lash = 1 - (i + 1) / n; yield
    st['on'] = False; me.lash = 0; me.solid = True; m.hide = False
def roll(c, me, m, S_, key):                         # heavy: he rolls and rebounds from one to the next
    keys.tap('heavy') if key else None; R = 12.5 * (.96, 1.04, 1.16)[me.level - 1]; st = dict(a=0.0, k=0.0, on=True, R=R); yield from me.play(Key(P(sink=4, lean=-.1, near=(8, -9), hang=G(-10)), 4, -3, 'both', ang=-60)); yield from shut(c, me, m, st)
    v = 0; way = me.f; got = []; bounces = 0
    for i in range(44):
        v = min(6, v + 1.2) if not bounces else v * .975
        if i % 3 == 0 and me.lift < 1: c.burst('turf', me.x - way * 9, me.y, 1, 3, 2, 180 if way > 0 else 0, 60, lift=1.6, shape='leaf', rest=16, glow=False); scar(c, me.x - way * 6, me.y + 2, 7, way, 24)
        me.x += way * v; st['a'] += way * v / R; me.lift = max(0, me.lift + me.vz_) if bounces else 0; me.vz_ = me.vz_ - .5 if bounces else 0; hit_ = [f for f in c.foes if not f.hidden and f not in got and abs(f.x - me.x) < R + f.w * .7 and abs(f.y - me.y) < 14]; wall = me.x > 146 and way > 0 or me.x < 30 and way < 0
        for f in hit_: bite(c, f, way * 2.4, 0, .9, 9, dmg=2, jolt=4)
        if hit_ or wall: got = hit_; way = -way; bounces += 1; me.vz_ = 2.2; me.lift = .1; v = max(3.6, v * .86); c.stop = 1
        if bounces > 2 and v < 3.3 or i > 40: break
        yield
    yield from opened(c, me, m, st); yield from me.settle(7)
def hooks(c, me, m, turn_=128, end=86):               # heavy held: its claws catch whom it rolls over; they go round with it till the shell springs open
    R = 15.5; st = dict(a=0.0, k=0.0, on=True, R=R); yield from shut(c, me, m, st); v = 0; way = 1; got = []; keys.stick(1)
    def carried(f, b): return lambda: (setattr(f, 'x', me.x + math.cos(st['a'] + b) * (R + 5)), setattr(f, 'lift', max(0, R + math.sin(-st['a'] - b) * (R + 5) - f.high)), setattr(f, 'y', me.y + (2 if math.cos(st['a'] + b) > 0 else -1)), setattr(f, 'stunned', 12), setattr(f, 'flash', 0))
    for i in range(70):
        if way > 0 and me.x > turn_ - 16: way = -1; keys.stick(-1)
        v = max(-4, min(4.6, v + way * .7)); me.x += v; st['a'] += v / R
        if i % 3 == 0: scar(c, me.x - way * 6, me.y + 2, 10, way, 30); c.burst('turf', me.x, me.y, 1, 3, 2, 180 if way > 0 else 0, 60, lift=1.6, shape='leaf', rest=16, glow=False)
        for f in c.foes:
            if not f.hidden and not f.grip and f not in got and abs(f.x - me.x) < R + 6 and abs(f.y - me.y) < 15: got.append(f); splash(c, f.x, f.y, f.high, 0, .6, 300); f.grip = True; f.carry = carried(f, math.atan2(-(R - f.high) * 0 + .2, f.x - me.x) - st['a']); c.jolt = 2
        if way < 0 and me.x < end + 10: break
        yield
    keys.stick()
    for i in range(6): v *= .6; me.x += v; st['a'] += v / R; me.tremble = 1; yield
    me.tremble = 0; c.stop = 2; c.jolt = 6; splash(c, me.x, me.y, R, -90, 1.7, 340); sod(c, me.x, me.y, 20, 12)
    for f, (vx, vy, up) in zip(sorted(got, key=lambda f: f.x), ((-3.8, .3, 2.6), (2.2, -1, 3), (3.8, .8, 2.4), (3, 0, 3))): f.grip = None; f.carry = None; f.lift = max(f.lift, 8); f.hit(vx, vy, up, 40); c.go(crash(c, f, 1 if vx > 0 else -1))
    yield from opened(c, me, m, st); yield from me.settle(8)
Cast.vz_ = 0
def dog(c, m, at, face, run, bite_=False):            # the hound out of his hand, running: the game's own collie frames, cast
    q = cast(cellof('collie', 'walk', run // 2).px, m.level, c.t); q = {(x if face > 0 else -x, y): v for (x, y), v in q.items()}; c.t and c.sc.put(Cell(q, True), at[0], at[1], lift=at[2] if len(at) > 2 else 0, shadow=True, z=1)
def collie(c, me, m, heavy=False, S_=1.0, key='auto', N=22, at_=None):          # light: the hound is let go, nips, is back; heavy: it runs round them all and drives them to one heap
    st = dict(at=(me.x + 30 * me.f, me.y + 1), f=me.f, n=0); draw = lambda sc, t: dog(c, m, st['at'], st['f'], st['n']) if m.away else None; c.each.append(draw); keys.tap('heavy' if heavy else 'light') if key else None
    c.go(tailblow(c, me, m, 2)) if not heavy and key else None; yield from me.play(Key(P(sink=3, lean=-.2, near=(12, -14), hang=G(-14)), 6 if N > 20 else 3, -3, 'both', ang=-50)); m.away = 1; PT = out_((20, -14), 0, 24); c.go(me.play(Key(PT, 3, 4, 'snap', ang=-10)))
    def to(x, y, n, how='line', hop=0):
        x0, y0 = st['at'][:2]; st['f'] = 1 if x >= x0 else -1
        for i in range(n): t = EASE[how]((i + 1) / n); st['at'] = (lerp(x0, x, t), lerp(y0, y, t), hop * math.sin(math.pi * t)); st['n'] += 1; i % 3 == 0 and c.burst('turf', st['at'][0] - 8 * st['f'], st['at'][1], 1, 1, 1.4, 180 if st['f'] > 0 else 0, 60, lift=1, shape='leaf', rest=12, glow=False); yield
    if not heavy:
        f = first(c); tx = f.x - 16 * me.f if f else me.x + 60 * me.f; yield from to(tx, f.y + 1 if f else me.y, max(4, round(abs(tx - st['at'][0]) / 7)), 'into', 5)
        if f: bite(c, f, me.f * 1.2, 0, .8, dmg=2, stun=24); yield from wait(4); bite(c, f, -me.f * 1.4, 0, .5, stun=20)
    else:
        F = [f for f in c.foes if not f.hidden and (f.x - me.x) * me.f > 0 and not (f.big and N < 16)]; cx = at_ or min(120, max(56, sum(f.x for f in F) / max(1, len(F)))); cy = me.y; P0 = [(f.x, f.y) for f in F]
        for i in range(N):
            t = (i + 1) / N; a = -math.pi * .8 + math.tau * (1.5 if N > 20 else 1.1) * t if me.f > 0 else -.2 - math.tau * (1.5 if N > 20 else 1.1) * t; r = lerp(46, 21, EASE['both'](t)); x, y = cx + math.cos(a) * r, cy + math.sin(a) * r * .46; st['f'] = 1 if x > st['at'][0] else -1; u = min(1, i / 4); st['at'] = (lerp(st['at'][0], x, u), lerp(st['at'][1], y, u)); st['n'] += 1; scar(c, *st['at'][:2], 5, st['f'], 22) if i % 3 == 0 else None
            for j, f in enumerate(F):
                k = EASE['both'](min(1, t * 1.25)); f.stunned = 10; n = len(F); g = (j - (n - 1) / 2) * 15; f.x, f.y = lerp(P0[j][0], cx + (g if not f.big else 0), k), lerp(P0[j][1], cy + (0, 7, -6)[j % 3], k); f.shake = t > .6
            yield
        yield from to(cx, cy + 3, 5, 'into', 12); c.stop = 2; [setattr(f, 'shake', 0) for f in F]; [bite(c, f, (1 if f.x >= cx else -1) * .8, 1.8, 1.0 * S_, dmg=3, jolt=5, stun=26) for f in F]; sod(c, cx, cy, 16)
    def home_(): yield from to(me.x + 34 * me.f, me.y + 1, max(5, round(abs(st['at'][0] - me.x - 34 * me.f) / 6)), 'both', 4); m.away = 0; c.each.remove(draw)
    if N < 20: c.go(home_()); return
    yield from home_(); yield from me.settle(6)
def cone(c, me, m, S_=1.0, far=58):                   # the blast: a torn cone of black shot with green in it, fire only at the mouth
    t0 = c.t; h = me.hand(); m.lag = m.lagv = 0; x, y, up = me.x + me.f * (h[0] + m.len() - 1), me.y + 1, -h[1]; f = me.f; seed = random.randrange(99); L_ = (26, 44, far, far, far - 4, far - 10)
    def d(sc, t):
        k = t - t0
        if k > 5: return
        px = {}; L = L_[k] * S_ ** .5
        for a in range(0, round(L) + 1):
            w = 4 + a * .34
            for b in range(-round(w) - 2, round(w) + 3):
                e = abs(b) / w + (soft(a * .5 + seed - k * 3, b * 1.3, seed) - .5) * .8 * (a / L + .25); lead = a / L + abs(b) / w * .25
                if e > 1 or lead > 1 or a < (k - 3) * 15 + soft(b, k, 4) * 8: continue
                px[a * f, b] = ('W' if e < .4 else 's' if e < .7 else 'o') if a < 13 and k < 3 else oil('l' if lead > .86 and e < .6 else 'l' if e < .2 and k < 4 else 'g' if e < .5 else 'k', a, me.level)
        sc.put(Cell(ink(px), True), x, y, lift=up, shadow=False, z=5)
    c.each.append(d); c.lit(x + 20 * f, y, 34); c.cloud_(x + 8 * f, y, up, round(9 * S_), 6, 'ybnk', way=0 if f > 0 else 180, power=3, life=26, spread=34, z=4); m.spray(x + 10 * f, y, up, 0 if f > 0 else 180, 8, 4.5, 44); c.jolt = 6
def banger(c, me, m, heavy=False, S_=1.0, key='auto'):          # the horn: a shove with its mouth; heavy: the cone out of it, it throws him back
    if not heavy: yield from blow(me, m, -30, 2, go=near_to(me, c, m, 9), key='light' if key else None, on_=lambda: [bite(c, f, me.f * 4.4, .6, .9, way=0 if me.f > 0 else 180, wide=280, stun=20) for f in reach_(c, m, 4)[:2]]); return
    keys.tap('heavy') if key else None; m.busy = 1; m.to('banger', 10, 1.15 * S_); f0 = first(c, 24); room = 16 + 24 * SL[m.level - 1] * 1.15 * S_ + 12; step = max(24 - me.x if me.f > 0 else me.x - 152, min(0, (f0.x - me.x) * me.f - room)) if f0 else -4; A = P(sink=4, lean=-.18, near=(11, -13), far=(17, -9), hang=G(-10)); yield from me.play(Key(A, 9, step, 'both', ang=-6)); me.tremble = 1; yield from me.play(Key(A, 6, ang=0)); me.tremble = 0; cone(c, me, m, S_)
    for f in ahead(c, 16 + m.len() + 62 * S_ ** .5, 26): bite(c, f, me.f * 5, 2, .9, stun=30, dmg=4, jolt=6, star=f is first(c))
    c.stop = 2; m.busy = 0; yield from me.play(Key(P(sink=5, lean=-.3, near=(10, -13), far=(15, -9), hang=G(-20)), 3, -3, 'line', ang=0)); m.to('banger', 8, 1.0); yield from me.play(Key(P(sink=2, lean=-.5, near=(10, -18), hang=G(-40)), 4, -12 if me.f < 0 else -max(2, min(12, me.x - 34)), 'snap', ang=-24), Key(P(sink=3, lean=-.2, near=(12, -14)), 6, -2, ang=-30)); yield from me.settle(6)
def tripod(c, me, m, heavy=False, S_=1.0, key='auto'):          # three legs stab at once; heavy: it stands on them, its eye counts three, then the burst under its look
    if not heavy: yield from blow(me, m, -44, 4, go=near_to(me, c, m), key='light' if key else None, on_=lambda: [(bite(c, f, me.f * 2, 0, .6), splash(c, f.x - 3 * me.f, f.y, 3, 0, .4, 200), splash(c, f.x - 3 * me.f, f.y, f.high * 2, 0, .4, 200)) for f in reach_(c, m, 2)[:2]]); return
    keys.tap('heavy') if key else None; yield from me.play(Key(out_((19, -10), 1, 0), 6, 2, 'both', ang=30)); m.away = 1; m.hide = True; Q = cast(cellof('tripod').px, m.level); x, y = me.x + 26 * me.f, me.y + 1; tx = max(24, min(152, me.x + 74 * me.f)); st = dict(k=0, n=0, on=1); splash(c, x, y, 3, -90, .5, 200); c.thud(x, y, .3)
    def d(sc, t):
        if not st['on']: return
        sc.put(Cell(Q, True), x, y); n = st['n']; blink = st['k'] < 3; sc.put(Cell(ink({(i, j): 'W' if blink or i + j < 0 else 'y' for i in range(-3, 4) for j in range(-3, 4) if i * i + j * j < (11 if blink else 6)}), True), x + me.f * 3, y + 1, lift=23, shadow=False, z=1)
        r = (26, 20, 14, 10)[n]; px = {}
        for i in range(-r, r + 1):                   # its look on the grass, narrower with every count
            for j in range(-r // 2, r // 2 + 1): q = math.hypot(i, j * 2.2) / r; px.update({(i, j): 'W' if blink and q > .8 else 'k'} if .8 < q < 1 and (math.degrees(math.atan2(j, i)) + t * 4) % 60 < 38 else {(i, j): 'y'} if q < .8 and kept(i, j, .22 + .2 * n) else {})
        sc.flat(Cell(px, True), tx, me.y)
    c.each.append(d); W = P(sink=2, lean=.1, near=(12, -15), hang=G(-6))
    for n in range(3):
        st['n'] = n; st['k'] = 0
        for i in range(7): st['k'] += 1; me.p = me.p.mix(W, .3); yield
    st['n'] = 3; st['k'] = 0; yield; c.stop = 2
    for a in (-90, -30, 210): splash(c, tx, me.y, 8, a, 1.7 * S_, 150)
    sod(c, tx, me.y, 18); c.scorch(tx, me.y, 0) if 0 else scar(c, tx, me.y + 3, 24, me.f, 50); c.jolt = 6; c.lit(tx, me.y, 30, 4, 'W')
    for f in c.foes:
        if not f.hidden and abs(f.x - tx) < 26 and abs(f.y - me.y) < 14: bite(c, f, 2 if f.x >= tx else -2, 2.4, .8, stun=30, dmg=4, star=False)
    yield from wait(5); st['on'] = 0; m.hide = False; m.away = 0; splash(c, x, y, 10, -90, .6, 240); yield from me.settle(7)
def kite(c, me, m, heavy=False, S_=1.0, key='auto', carry=False):            # the sail scoops one up; heavy: out on its line it sweeps all before him off
    if not heavy: yield from blow(me, m, 16, -38, go=near_to(me, c, m), key='light' if key else None, on_=lambda: ([bite(c, f, me.f * 2.6, 3.2, .7, way=-70, wide=120) for f in reach_(c, m, 2)[:2]], gust(c, me, -30, 20))); return
    keys.tap('heavy') if key else None; yield from me.play(Key(P(sink=4, lean=-.3, near=(11, -18), head=(-2, 0), hang=G(-24)), 8, -4, 'both', ang=-110)); m.hide = True; st = dict(a=78.0, on=1, r=.3); got = []; T = SHAPES['kite'][0]; hold_ = out_((19, -14), 0, 20)
    def pos(a, r=1): return me.x + me.f * (16 + 46 * r * math.cos(math.radians(a))), me.y + (17 if a > 0 else 15) * r * math.sin(math.radians(a))
    def d(sc, t):
        if not st['on']: return
        x, y = pos(st['a'], st['r']); h = me.hand(); h = (h[0], h[1] - (9 if y > me.y + 4 else 1)); a = st['a'] * .5; X = (x - me.x) * me.f; up = 11; line_ = {}; way = curve([h, (lerp(h[0], X, .5), lerp(h[1], y - me.y - up, .5) + 3), (X - 9, y - me.y - up)]); [line_.__setitem__((round(p), round(q)), 'W' if i % 7 < 2 else 'k') for i, (p, q) in enumerate(way)]
        px = tongue(m.level, (X - 10, y - me.y - up), a, (T[0] * .95 * S_, 0, 0, 0, T[4]), t, 1, 0, 1, 1, 0, True, 'pleat')
        for j in (1, 2): u, v = pos(min(78, st['a'] + 13 * j), st['r']); [px.setdefault(q_, 'g' if j == 1 else 'k') for q_ in tongue(m.level, ((u - me.x) * me.f - 10, v - me.y - up), a + 6 * j, (T[0] * .95 * S_, 0, 0, 0, T[4]), t, 1, 0, 1, 1, 0, False, 'pleat') if soft(q_[0], q_[1], t + j) > .4 + .14 * j]
        sc.put(Cell({(p * me.f, q): v for (p, q), v in {**line_, **px}.items()}, True), me.x, me.y + 1 + (8 if y > me.y + 4 else 0), shadow=False, z=1); sc.flat(Cell({(i, j): 'g' for i in range(-9, 10) for j in range(-2, 3) if (i / 9) ** 2 + (j / 2.4) ** 2 < 1}), x, y)
    c.each.append(d)
    for i in range(17):
        t = (i + 1) / 17; st['a'] = 78 - 156 * EASE['both'](t); st['r'] = min(1, .3 + i / 5); me.p = me.p.mix(hold_, .4); x, y = pos(st['a'])
        for f in c.foes:
            if f.hidden or f in got or (f.x - me.x) * me.f < 8: continue
            if math.degrees(math.atan2((f.y - me.y) / 24, max(1, ((f.x - me.x) * me.f - 16)) / 46)) > st['a'] - 8 and abs(f.x - me.x) < 90 and carry and not f.big:
                if st['a'] > -24: j = len(got); got.append(f); f.grip = True; splash(c, f.x, f.y, f.high, -40, .7, 160); c.jolt = 3; f.carry = lambda f=f, j=j: (setattr(f, 'x', lerp(f.x, pos(st['a'])[0] + (6, -8, 0)[j % 3], .6)), setattr(f, 'y', lerp(f.y, pos(st['a'])[1] + (2, 0, -3)[j % 3], .6)), setattr(f, 'lift', lerp(f.lift, (5, 12, 20)[j % 3], .4)), setattr(f, 'stunned', 12))
            elif math.degrees(math.atan2((f.y - me.y) / 24, max(1, ((f.x - me.x) * me.f - 16)) / 46)) > st['a'] - 8 and abs(f.x - me.x) < 90: got.append(f); bite(c, f, me.f * 5, 3, .8, stun=26, dmg=2, vy=-1); f.x += me.f * 3
        if i % 3 == 0: gust(c, me, st['a'] * .5, 30, x, y)
        if carry and st['a'] < -24 and any(f.grip for f in got):
            c.stop = 1; c.jolt = 4
            for j, f in enumerate(q for q in got if q.grip): f.grip = f.carry = None; f.hit(me.f * (2.7, 1.5, .3)[j % 3], (.2, -.5, .6)[j % 3], (2.4, 3, 3.6)[j % 3], 40); c.go(crash(c, f, me.f))
        yield
    yield from me.play(Key(me.p.mix(P(sink=1, lean=-.1, near=(11, -17)), .4), 1)); st['on'] = 0; m.hide = False; yield from me.settle(8)
def gust(c, me, ang, l, x=None, y=None):             # wind seen by what it carries: leaves and bowed grass
    x, y = (me.x + 34 * me.f, me.y) if x is None else (x, y); c.burst('turf', x, y, 4, 5, 3, (0 if me.f > 0 else 180), 50, lift=1.4, shape='leaf', rest=14, glow=False, sway=.4)
def pigeonhole(c, me, m, heavy=False, S_=1.0, key='auto'):      # an open V: a small one is caught and kept in it; heavy: spat out again, hard
    keys.tap('heavy' if heavy else 'light') if key else None
    if not heavy or not m.lit:
        A = P(sink=2, lean=-.16, near=(8, -13), hang=G(-10)); R = out_((19, -11), 0, 24); f = first(c); w = max(3, 9 - need((max(-8, min(28, (f.x - me.x) * me.f - 17 - m.len() * .8)) if f else 6) + hx(R) - hx(A), 3))
        for i in range(w): me.p = me.p.mix(A, .4 if w > 4 else .55); m.open = 10 * (i + 1) / w; me.ang += (0 - me.ang) * .5; yield
        f = first(c); yield from me.play(Key(R, 3, max(-8, min(28, (f.x - me.x) * me.f - 17 - m.len() * .8)) if f else 6, 'snap', ang=2, smear=True))
        if f and not f.big: bite(c, f, 0, 0, .7, wide=300, stun=60); f.grip = True; m.lit = 1; m.meal = f; f.carry = lambda: (lambda h, a: (setattr(f, 'x', me.x + me.f * (h[0] + math.cos(a) * m.len() * .8)), setattr(f, 'lift', max(0, -h[1] - math.sin(a) * m.len() * .8 - f.high)), setattr(f, 'y', me.y - .5), setattr(f, 'stunned', 12)))(me.hand(), math.radians(me.ang)); f.carry()
        elif f: bite(c, f, me.f * 2, 0, .8, wide=300)
        m.open = -17; c.jolt = 2; yield; m.open = -13; yield from me.play(Key(P(sink=1, near=(13, -12)), 6, -3, 'both', ang=-18)); 
        if heavy: yield from me.settle(5)
        return
    f = m.meal; yield from me.play(Key(P(sink=4, lean=-.3, near=(10, -13), head=(-2, 0), hang=G(-24)), 8, -4, 'both', ang=-24)); me.tremble = 1; yield from wait(3); me.tremble = 0; m.open = 14; yield from me.play(Key(out_((20, -14)), 2, 5, 'snap', ang=0, smear=True)); f.grip = f.carry = None; f.x, f.y, f.lift = me.x + me.f * (14 + m.len()), me.y, 8; m.lit = 0; splash(c, f.x, f.y, 11, 0 if me.f > 0 else 180, 1.0, 70); c.jolt = 3; f.life_ = 1; yield from thrown(c, me, f, 7, 13, .4); f.scrap(me.f) if not f.hidden else None; m.open = 0; yield from me.settle(6)
def ogre(c, me, m, heavy=False, S_=1.0, key='auto'):            # the club comes from behind, low, and knocks one away; heavy: it ploughs in and the crack runs on
    LOW = out_((19, -13), .3); BK = P(sink=3, lean=-.36, near=(-2, -13), head=(-3, 1), hang=G(-30))
    if not heavy: yield from blow(me, m, 165, -20, BK, LOW, (8, 4, 4, 7), near_to(me, c, m), key='light' if key else None, on_=lambda: [(bite(c, f, me.f * 5, 2.4, 1.1, way=-30, wide=170, stun=26, dmg=2, jolt=4), f.big and c.go(shoved(f, 30 * me.f, 9))) for f in reach_(c, m, 4)[:2]]); return
    room = lambda f: (f.x - me.x) * me.f - (16 if f.big else 9) - 24 - m.len()      # the club lands on free ground before who stands there, the crack runs in under him
    keys.tap('heavy') if key else None; m.to('ogre', 9, 1.25 * S_); f0 = first(c); L_ = max(g[0] for g in SHAPES['ogre']) * SL[m.level - 1] * 1.25 * S_; need = room(f0) + m.len() - L_ if f0 else 8; back_ = max(7, min(40, 4 - need, (me.x - 26) if me.f > 0 else 150 - me.x)); yield from me.play(Key(P(sink=5, lean=-.25, near=(6, -8), head=(-3, 1), hang=G(-24)), 9, -back_, 'both', ang=2)); me.tremble = 1; yield from wait(2); me.tremble = 0; me.smearing = True; f0 = first(c); DOWN = out_((20, -7), 2.2, 40); yield from me.play(Key(DOWN, 3, max(3, min(15, room(f0))) if f0 else 15, 'into', ang=9, smear=True)); x0 = me.x + me.f * (16 + m.len()); far = (150 - x0) if me.f > 0 else x0 - 26; far = min(78, far); c.go(crack(c, me, x0, me.y + 2, far, S_)); c.jolt = 5; sod(c, x0, me.y, 12); yield from wait(3); yield from me.play(Key(out_((19, -9), 1, 0), 9 if key else 4, 0, 'both', ang=12)); m.to('ogre', 8 if key else 3, 1.0); yield from me.settle(8 if key else 2)
def shoved(f, dx, n):                                 # a big one is driven back over the grass, upright
    for i in range(n): f.x += dx * (EASE['out']((i + 1) / n) - EASE['out'](i / n)); i % 3 == 0 and f.c.burst('turf', f.x, f.y, 0, 2, 1.2, 180 if dx > 0 else 0, 60, lift=.8, shape='leaf', rest=14, glow=False); yield
def heaved(c, f, way):                                # the crack comes under him: up he goes whole; is it his end he breaks in the air
    last = f.hits + 4 >= f.life_; f.life_ += 99 * last; bite(c, f, way * (.4 if last else 1.2), 0 if last else 4, 1.0, 4, -90, 140, 28, 4, 4)
    if not last: return
    f.grip = True
    for i in range(8): f.lift = 18 * EASE['out']((i + 1) / 8); f.flash = 2 if i < 3 or i > 5 else 0; yield
    c.jolt = 4; f.grip = False; f.scrap(way)
def crack(c, me, x0, y, far, S_=1.0):                 # the ground tears away from him, step by step, black teeth stand up out of it, then it shuts
    n = round(far / 6); R = random.Random(c.t); T = [(x0 + me.f * 6 * i, y + (-1) ** i * R.uniform(1.2, 2.9), R.uniform(.7, 1.25) * (9 + 9 * i / n) * S_, R.uniform(-22, 22)) for i in range(n + 1)]; t0 = c.t; got = []
    def d(sc, t):
        px = {}
        for i, (x, yy, h, a) in enumerate(T):
            k = t - t0 - i * .8
            if k < 0 or k > 44: continue
            a2 = T[min(n, i + 1)]; w = (2.2 if k < 30 else 1.2) * (1 - .4 * i / n) * (.45 if i % 3 == 0 else 1)
            for q in range(7): u = q / 6; [px.__setitem__((round(lerp(x, a2[0], u) - x0), round(lerp(yy, a2[1], u) - y + j)), 'k' if j < w - 1 else 'w') for j in range(-1, round(w) + 1)]
            if k < 22: g = min(1, (k + 1) / 2.5) * (1 if k < 13 else max(0, 1 - (k - 13) / 9)); sc.put(Cell(tongue(me.level, (0, 1), -90 + a + 14 * me.f, (h * g / SL[me.level - 1], 0, 0, 0, prof((0, 3, 3), (.5, 2.2, 2.2), (1, .2, .2))), 0, 1, 0, 0), True), x, yy + 1, shadow=False) if g > .2 else None
        sc.flat(Cell(px, True), x0, y) if px else None
    c.each.append(d)
    for i in range(round(n * .8) + 2):
        q = x0 + me.f * 6 * i / .8; i % 2 == 0 and sod(c, q, y, 7, 5); c.jolt = max(c.jolt, 2)
        for f in c.foes:
            if not f.hidden and f not in got and (abs(f.x - q) < 11 + f.w * .4 or i == 0 and 0 < (f.x - me.x) * me.f < (q - me.x) * me.f) and abs(f.y - y) < 14: got.append(f); c.go(heaved(c, f, me.f))
        yield
def cobra(c, me, m, heavy=False, S_=1.0, key='auto'):           # a neck with a hood: it bites as he does, venom stays in; heavy: a glob, where it lands a pool
    if not heavy:
        def sting():
            for f in reach_(c, m, 12)[:1]: bite(c, f, me.f * .8, 0, .7, wide=90); f.ill = 60 * (f.kind not in ('cobra', 'suit'))
        yield from blow(me, m, -84, -4, go=near_to(me, c, m, 9), key='light' if key else None, on_=sting); return
    keys.tap('heavy') if key else None; yield from me.play(Key(P(sink=3, lean=-.3, near=(12, -17), head=(-3, 0), hang=G(-24)), 9, -4, 'both', ang=-84)); yield from me.play(Key(out_((19, -15), 0, 26), 3, 6, 'snap', ang=-22, smear=True)); x0, y0, u0 = me.x + me.f * (24 + m.len()), me.y, 24; x1 = max(26, min(146, me.x + me.f * 78)); t0 = c.t; n = 12
    def glob(sc, t):
        k = (t - t0) / n
        if k <= 1:
            for j in range(3): q = max(0, k - j * .07); r = (4.2, 3, 1.8)[j]; sc.put(Cell(ink({(a, b): 'W' if a + b < -r * .7 and not j else 'i' if a + b < 1 else 'p' for a in range(-5, 6) for b in range(-5, 6) if math.hypot(a, b) < r}), True), lerp(x0, x1, q), y0 + 1, lift=lerp(u0, 0, q) + 22 * math.sin(math.pi * q), shadow=j == 0, z=3 - j)
    c.each.append(glob); c.go(after(3, me.settle(9))); yield from wait(n); pool(c, x1, y0 + 1, 21 * S_, 58); c.burst('poison', x1, y0, 2, 10, 2.6, lift=2.2); yield from wait(3)
def pool(c, x, y, r, life):                          # venom on the grass: a torn puddle, dark rim, blisters that burst; who stands in it is ill
    t0 = c.t; s = random.randrange(99)
    def d(sc, t):
        k = t - t0
        if k > life: return
        g = min(1, (k + 1) / 5) * (1 if k < life - 16 else (life - k) / 16) * r; px = {}
        for i in range(-round(r) - 2, round(r) + 3):
            for j in range(-round(r / 2) - 1, round(r / 2) + 2):
                q = math.hypot(i, j * 2.2) / max(1, g) + (soft(i * .6 + s, j, s) - .5) * .5
                if q < 1: px[i, j] = 'w' if q > .84 else 'p' if q > .5 or soft(i + k * .3, j * 2, 7) > .5 else 'i'
        for b in range(4): w = (k + b * 9) % 26; a = b * 2.3 + (k + b * 9) // 26; X, Y = round(math.cos(a) * g * .55), round(math.sin(a) * g * .22); px.update({(X + i, Y + j - 1): 'W' if i + j < 0 else 'i' for i in range(-1, 2) for j in range(-1, 2) if abs(i) + abs(j) < 2} if w < 12 else {(X + i, Y - 1): 'W' for i in (-2, 2)} if w < 15 else {})
        sc.flat(Cell(px, True), x, y)
        for f in c.foes:
            if f.kind not in ('cobra', 'suit') and not f.hidden and abs(f.x - x) < g + 2 and abs(f.y - y) < g * .6 + 3:
                if f.ill < 50: f.hit(0, 0, 0, 10); f.hits += k > 6
                f.ill = 62
    c.each.append(d)
def suit(c, me, m, heavy=False, S_=1.0, key='auto'):            # the case swung on its arm; heavy: set down and opened, a cloud he can stand in and they cannot
    if not heavy: yield from blow(me, m, 150, -14, P(sink=3, lean=-.3, near=(1, -14), hang=G(-20)), None, (6, 4, 3, 6), near_to(me, c, m, 4), key='light' if key else None, on_=lambda: [bite(c, f, me.f * 3.4, 1.4, .9, way=-20, wide=200, dmg=2) for f in reach_(c, m, 10)[:1]]); return
    keys.tap('heavy') if key else None; yield from me.play(Key(P(sink=4.5, lean=.3, near=(18, -4), head=(2, 1), feet=LUNGE), 7, 2, 'both', ang=40)); m.away = 1; x, y = me.x + 24 * me.f, me.y + 4; t0 = c.t; Q = {(x_, y_ - 11): v for (x_, y_), v in CASE(m.level).items()}; c.thud(x, y, .3); N = 38
    def d(sc, t):
        k = t - t0
        if k > N: return
        o = min(1, k / 4) if k < N - 6 else (N - k) / 6; low = {q: v for q, v in Q.items() if q[1] > -6}; lid = {(q[0], round(-5 - (q[1] + 5) * -o - 6 * o)): v for q, v in Q.items() if q[1] <= -6}; mouth = {(i, -6): 'i' if (i + t // 3) % 3 else 'W' for i in range(-6, 6)} if o > .5 else {}; sc.put(Cell(ink({**lid, **low, **mouth}), True), x, y)
        if k > 3 and k < N - 14:
            for _ in range(2): a = random.random() * math.tau; r = random.uniform(8, 36) * S_ ** .5 * min(1, k / 9); X, Y = lerp(x, me.x + 12 * me.f, .6) + math.cos(a) * r, me.y + math.sin(a) * r * .36; c.puff(X, Y, 5 + 4 * random.random(), random.uniform(4, 7.5), 'Wiipp', 20, vu=.12, z=-1 if Y < me.y + 9 else 2)
        if k % 9 == 8:
            for f in c.foes:
                if f.kind not in ('cobra', 'suit') and not f.hidden and abs(f.x - me.x - 10 * me.f) < 42 * S_ ** .5 and abs(f.y - me.y) < 20: f.hit(.5 if f.x > me.x else -.5, 0, 0, 12); f.hits += 1; f.ill = 40; f.scrap(1) if f.hits >= f.life_ else None
    c.each.append(d); yield from me.play(Key(P(sink=1, lean=-.06, near=(12, -14)), 8, 6, 'both', ang=-60)); yield from me.play(Key(P(sink=0, near=(9, -18), head=(0, -1)), 14, 2, 'both')); yield from me.play(Key(P(sink=1, near=(12, -14)), N - 26, 0, 'both')); m.away = 0; splash(c, me.x + 20 * me.f, me.y, 10, -90, .5, 200); yield from me.settle(6)
def demon(c, me, m, heavy=False, S_=1.0, key='auto'):           # each blow with harm lights a flame on the blade and leaves one on the foe; heavy: all of them thrown
    if not heavy:
        n = m.lit; A = ((-100, 14), (26, -48), (-96, 10))[n % 3]
        def burn():
            q = reach_(c, m, 2)[:2]; [(bite(c, f, me.f * (1.2 if n < 2 else 2.6), 0, .7, dmg=1), setattr(f, 'burn', min(3, f.burn + (f.kind not in ('demon', 'banger')))), c.burst('ember', f.x, f.y, f.high, 6, 2.2, lift=1.6, life=14)) for f in q]; m.lit = min(3, m.lit + 1) if q else m.lit
        yield from blow(me, m, *A, n=(3, 3, 2, 0 if n < 2 else 5), go=near_to(me, c, m) if n == 0 else 4, on_=burn, key='light' if key else None); return
    keys.tap('heavy') if key else None; yield from me.play(Key(P(sink=4, lean=-.34, near=(11, -18), hang=G(-24)), 7, -4, 'both', ang=-112)); k0 = m.lit or 1
    for i in range(k0):
        yield from me.play(Key(out_((20, -14)), 2, 3, 'snap', ang=-4, smear=True)); m.lit = max(0, m.lit - 1); c.go(hurled(c, me, (0, 5, -5)[i], S_)); yield from me.play(Key(P(sink=3, lean=-.1, near=(10, -16)), 4, -2, 'both', ang=-70)) if i < k0 - 1 else wait(3)
    yield from me.settle(8)
def hurled(c, me, dy, S_=1.0):                        # a flame along the stick, its head first, till it meets one
    x, y, f = me.x + me.f * 38, me.y + dy, me.f; st = [1]; t0 = c.t
    def d(sc, t):
        if not st[0]: return
        px = {}
        for a in range(-16, 7):
            for b in range(-6, 7):
                q = math.hypot(a / (6 if a > 0 else 17), b / (5.4 * (1 + min(0, a) / 26))); q += (soft(a * .8 + t * 2.2, b * 1.2, 3) - .4) * .6 * (a < 2)
                if q < 1: px[a * f, b] = 'W' if q < .34 else 's' if q < .56 else 'o' if q < .82 else 'r'
        sc.put(Cell(ink(px), True), st[1], y, lift=12, shadow=True, z=2)
    st.append(x); c.each.append(d)
    for i in range(18):
        st[1] += f * 6; c.rise_('ember', st[1] - 8 * f, y, 12, 1, 2, .5, 14); o = [q for q in c.foes if not q.hidden and abs(q.x - st[1]) < q.w + 4 and abs(q.y - y) < 14]
        if o or not 8 < st[1] < 168:
            st[0] = 0
            if o: q = o[0]; q.burn = min(3, q.burn + (q.kind not in ('demon', 'banger'))); bite(c, q, f * 2, 1, .7, dmg=2, star=False); c.muzzle(q.x - 8 * f, q.y, q.high, 0, .8, f); c.burst('ember', q.x, q.y, q.high, 12, 2.8, lift=2, life=20)
            return
        yield
SKILL = dict(grazer=grazer, crab=crab, collie=collie, banger=banger, tripod=tripod, kite=kite, pigeonhole=pigeonhole, ogre=ogre, cobra=cobra, suit=suit, demon=demon)
def home(c, me, m, x=46, y=70, rest=10):             # back where the loop began; what he has learnt stays in his hands
    keys.stick(); d = x - me.x; e = 0; m.lit = 0; me.lash = 0; m.to(m.name, 6, 1.0)
    if abs(d) > 3 or abs(y - me.y) > 3:
        keys.stick(1 if d > 0 else -1); e = (yield from turned(me, m, 'right' if d > 0 else 'left', False)) or 0 if abs(d) > 3 else 0; yield from me.go(d, y - me.y, run=abs(d) > 20, turn=abs(d) > 3, speed=5 if abs(d) > 70 else 1.4); keys.stick()
    if me.dir != 'right': e += (yield from turned(me, m, 'right')) or 0; rest = max(1, rest - (rest > 2) - e)
    else: yield from me.play(Key(me.rest, 5, (x - me.x) * me.f, 'both', lift=0, ang=me.restang, ang2=me.restang2)); me.p = me.rest; me.calm = True      # to the px where the loop began
    yield from me.stand(rest)
def turned(me, m, d, rest=True):                     # over the front view, never mirrored in a frame: he leans back over his feet, is seen from the front, leans out the other way; rest: into his stance, or he goes on from there
    across = me.dir in ('left', 'right') and d in ('left', 'right') and d != me.dir
    if me.asis or not across:
        if across: me.face('down'); me.p = me.rest; me.ang = -112; yield; yield
        if me.asis or rest or d != me.dir: me.face(d); yield from me.play(Key(me.rest, 4, how='both', ang=me.restang))
        return
    A = P(sink=1.5, lean=-.22, head=(-3, 0), near=(8, -11), hang=G(-8)); far = m.len() > 27; gone = getattr(m, 'vis', 1) < .3; n = 1 if gone else 2 + far; w = 12 * me.f; m.folds = [[.24], [.79, .52, .26], [.72, .46]][0 if gone else 1 if far else 2] + ([.28, .28, .26, .45, .62, .77, .9] if far else [.4, .4, .46, .74])      # what he holds closes towards the hand, swings through before his belly, opens on the other side; a long one takes a frame more
    yield from me.play(Key(A, n, how='both' if n > 2 else 'line', ang=54)); me.face('down'); me.p = P(sink=1, near=(-2 + w / 4, -14)); me.ang = 90 - w; yield; me.p = P(sink=1, near=(-2 - w / 4, -14)); me.ang = 90 + w; yield; me.face(d); me.p = A; me.ang = 54; yield
    if rest: yield from me.play(Key(me.rest, 3 + gone, how='both', ang=me.restang))
    return n - 1 - rest                              # frames more than a turn had: a rest gives them back
def know(m, *n): m.know = list(n); m.now = m.a = m.b = SHAPES[n[-1]]; m.name = n[-1]; m.to(n[-1], 1); m.k = 1; m.olda = None
def arms(level):                                     # it rests in his palm; every level a hand more to hold a shape
    c, me, m, _ = stage_(level, x=50, y=72); m.know = [[], ['crab'], ['grazer', 'crab']][level - 1]; me.asis = True
    def go():
        yield from me.stand(13); yield from me.go(26, speed=1.6); yield from me.settle(4); yield from me.go(42, run=True); yield from me.settle(5); yield from turned(me, m, 'left'); yield from me.stand(8); yield from turned(me, m, 'down'); yield from me.stand(11)
        me.face('right'); me.dir = 'left'; yield from me.go(-68, run=True); me.face('right'); m.still = True; m.to('home', 6); yield from me.settle(5); yield from me.stand(4)
    return film(c, go())
# ---- the gallery: each mob learnt, its light, its heavy. who else stands there, what is said
CAST_ = dict(                                        # who teaches: where, whence it comes; who else; is it the long way to learn; what is said
    grazer=((86, 74), (104, 82), ((126, 66, 'grazer'), (108, 60, 'crab')), 'hold light on a grazer: a row of shears', 'light: two snips, low', 'heavy: he bends low and mows a strip'),
    crab=((84, 68), (92, 84), ((122, 72, 'grazer'),), 'hold light on a crab: its claw', 'light: it grabs one and flings it', 'heavy: its shell shuts, he rolls and rebounds'),
    collie=((90, 66), (128, 58), ((120, 80, 'grazer'), (142, 66, 'kite')), 'hold light on a collie: a hound of metal', 'light: it runs out, nips, comes back', 'heavy: it drives them all to one heap'),
    kite=((82, 58), (96, 46), ((104, 82, 'crab'), (120, 64, 'grazer')), 'hold light on a kite: its sail', 'light: the sail scoops one up', 'heavy: out on its line it sweeps all off'),
    banger=((90, 70), (98, 70), ((124, 82, 'crab'), (130, 58, 'grazer')), 'hold light on a banger: its horn', 'light: the mouth of it shoves', 'heavy: the blast, a cone, it throws him back'),
    tripod=((92, 66), (100, 58), ((116, 76, 'crab'), (134, 62, 'grazer')), 'hold light on a tripod: three legs, an eye', 'light: three legs stab at once', 'heavy: the eye counts three, then the burst'),
    pigeonhole=((84, 52), (92, 48), ((112, 76, 'crab'), (142, 72, 'grazer')), 'hold light on a pigeonhole: a jaw of boards', 'light: it shuts on a small one and keeps it', 'heavy: it spits it out again'),
    ogre=((86, 70), (86, 70), ((136, 78, 'crab'), (152, 66, 'grazer')), 'hold light on an ogre: its club', 'light: a blow from behind, low', 'heavy: he drives it in, the crack runs on'),
    cobra=((84, 54), (96, 50), ((98, 74, 'crab'), (126, 74, 'grazer')), 'hold light on a cobra: hood and fang', 'light: it bites, the venom stays in', 'heavy: a glob, where it lands a pool'),
    suit=((88, 70), (92, 64), ((118, 80, 'crab'), (124, 60, 'grazer')), 'hold light on a suit: its case', 'light: the case, swung', 'heavy: poison to all but him and the suit'),
    demon=((84, 54), (92, 50), ((94, 74, 'crab'), (122, 68, 'grazer'), (142, 74, 'kite')), 'hold light on a demon: a blade for fire', 'light: each blow lights a flame on it', 'heavy: he throws as many as are lit'))
GOES = ('pigeonhole', 'cobra', 'demon', 'tripod')              # what these teach is tried on others, they make off
def gallery(kind):
    def scene_(level):
        (tx, ty), (fx, fy), more, *say = CAST_[kind]; c, me, m, F = stage_(level, [(fx, fy, kind), *more], x=40); X = me.x; T = F[0]; T.way = (tx, ty); T.speed = 2.6 if kind == 'collie' else 1.6
        for f in F: f.life_ = 7 if f.big else 5 if kind == 'demon' else 4
        def go():
            keys.say(say[0]); yield from me.stand(4); T.show = 'wind' if kind in mob.PACKED else None; yield from wait(3 if kind != 'collie' else 8); yield from learn(c, me, m, T, kind != 'ogre'); T.show = T.way = None; keys.say(say[1])
            if kind in GOES: T.free = T.flee = True; T.stunned = 0; T.way = (210, 46); T.speed = 2.2; yield from me.play(Key(me.rest, 2 if kind == 'demon' else 4, 11 if kind == 'tripod' else 0, 'both', ang=me.restang, ang2=me.restang2)); me.p = me.rest; me.calm = True      # the legs reach one 50 px off: a step nearer first
            if kind == 'pigeonhole': F[1].seek(44, 4, 2.4); yield from wait(7); F[1].way = None
            for _ in range(3 if kind == 'demon' else 1): yield from SKILL[kind](c, me, m)
            d = X - me.x
            keys.say(say[2]); yield from me.play(Key(P(sink=1, near=(13, -12)), 5, d * me.f if abs(d) > 2 else 0, 'both', ang=me.restang)); [setattr(f, 'way', None) for f in F if not f.flee]
            if kind == 'suit': F[1].way, F[2].way = (78, 80), (92, 60); [(setattr(f, 'speed', 2), setattr(f, 'life_', 2)) for f in F[1:]]
            yield from SKILL[kind](c, me, m, True); m.to(kind, 5, 1.0); keys.stick(); x0 = me.x; c.go(back(me, x0, X, 10)); yield from me.settle(9); yield from me.stand(8)
        return film(c, go())
    return scene_
def back(me, x0, x1, n=5):
    for t in flat(x1 - x0, n, 'both', 5.2): me.x = lerp(x0, x1, t); yield
def quiet(F): [setattr(f, 'way', None) for f in F]
def a_light(level):                                  # 1 one shape; 2 a shape a hand, they strike in turn; 3 the first is in the hand of his tail and strikes behind him
    c, me, m, F = stage_(level, [[(92, 70), (134, 82, 'grazer')], [(90, 70, 'kite'), (142, 76, 'collie')], [(124, 60, 'kite')]][level - 1], x=(44, 44, 80)[level - 1]); X = me.x; quiet(F)
    if level == 3: know(m, 'grazer', 'collie')
    def comes(x, y, kind, gap, dy=0, speed=2.4): f = Mob(c, x, y, kind, 'left' if x > 90 else 'right'); f.free = True; f.life_ = 4 if level == 1 else 1; f.seek(gap, dy, speed); return f
    def go():
        yield from me.stand(6)
        if level == 1:
            keys.say('nothing learnt: a plain blade'); yield from blow(me, m, 26, -44, go=8, shape='blade', on_=lambda: [bite(c, f, me.f * 1.2, 0, .7) for f in reach_(c, m, 8)[:1]]); m.to('home', 5); yield from wait(4)
            keys.say('hold light on a crab: it learns the claw'); yield from learn(c, me, m, F[0], False); yield from me.settle(6); F[1].seek(52, 2, 1.2); keys.say('light: the claw grabs it and flings it'); yield from crab(c, me, m); yield from wait(4); G_ = comes(186, 74, 'crab', 40, 0, 2.2); G_.life_ = 1; F[1].seek(44, 0, 1.6); yield from wait(18); keys.say('each light grabs the next one'); yield from crab(c, me, m)
        elif level == 2:
            keys.say('hold light on a kite: it learns the sail'); yield from learn(c, me, m, F[0]); yield from me.settle(4); keys.say('light: the sail scoops it up'); F[0].life_ = 1; yield from kite(c, me, m); F[1].seek(44, 0, 2.4); yield from wait(10); F[1].way = None
            keys.say('the sail goes to his other hand'); yield from learn(c, me, m, F[1]); yield from me.settle(4); quiet(F); A = comes(186, 70, 'grazer', 44, 0, 3); F[1].life_ = 1; yield from wait(8)
            keys.say('light: the hound out of one hand'); yield from collie(c, me, m); keys.say('light again: the sail out of the other'); m.to('kite', 5); A.seek(36, 0, 2); yield from me.settle(3); yield from kite(c, me, m); m.to('collie', 6)
        else:
            keys.say('a third shape: the first goes behind him'); yield from learn(c, me, m, F[0]); yield from me.settle(3); quiet(F); F[0].life_ = 1; A = comes(-14, 72, 'crab', 44, 1, 3); yield from wait(15)
            keys.say('light: the sail ahead, the first behind'); yield from kite(c, me, m); quiet([A]); yield from wait(4); keys.say('one press, and two are struck'); B = comes(-12, 72, 'grazer', 42, 0, 3.2); E_ = comes(186, 70, 'crab', 42, 0, 3.2); yield from wait(20); quiet([B, E_]); yield from kite(c, me, m); yield from wait(6)
        yield from me.stand(4); yield from home(c, me, m, X)
    return film(c, go())
def called(c, me, m, order):                         # heavy held: he draws up, the metal runs through all it holds, one a stage
    keys.press('heavy', len(order)); UP = P(sink=0, lean=-.14, near=(13, -19), head=(-2, -1), hang=G(-20)); yield from me.play(Key(UP, 6, how='both', ang=-76))
    for i, n in enumerate(order): keys.stage(i + 1); m.to(n, 3, .8); splash(c, me.x + me.f * 16, me.y, 34, -90, .5, 260, 5); yield from me.play(Key(UP, 8 if len(order) == 1 or i == len(order) - 1 else 4))
    keys.let('heavy'); yield from me.play(Key(P(sink=3, near=(12, -14)), 3, how='into', ang=-50))
def a_heavy(level):                                  # tap and held are two deeds: 1 rebounds | its claws catch, the shell flings; 2 the sail | herded, then carried off; 3 the blast | herded, thrown up, blown off
    K = [('crab',), ('collie', 'kite'), ('collie', 'ogre', 'banger')][level - 1]; X = (74, 44, 62)[level - 1]; c, me, m, F = stage_(level, [[(126, 70), (22, 73, 'grazer')], [(100, 82, 'grazer'), (108, 60, 'crab')], [(108, 64, 'collie'), (126, 80, 'kite')]][level - 1], x=X); know(m, *K); quiet(F)
    for f in F: f.life_ = 2
    def go():
        yield from me.stand(4 if level > 2 else 6); keys.say(('heavy: he rolls, from one to the next', 'heavy: the newest, the sail sweeps all off', 'heavy: the newest, the blast')[level - 1]); yield from SKILL[K[-1]](c, me, m, True)
        if abs(X - me.x) > 3: yield from me.go(X - me.x, 0, turn=False, run=True)
        yield from me.settle(3); new = [Mob(c, 186 + 14 * i, (72, 64, 78)[i], k) for i, k in enumerate((('grazer', 'crab', 'collie'), ('crab', 'kite', 'grazer'), ('crab', 'grazer', 'collie'))[level - 1])]
        for i, f in enumerate(new): f.free = True; f.seek(((34, 54, 74), (48, 70, 92), (46, 66, 88))[level - 1][i], ((1, -4, 5), (3, -10, 10), (2, -9, 9))[level - 1][i], 4); f.life_ = 99
        yield from wait(6); keys.say(('hold heavy: now its claws catch', 'hold heavy: all he holds, in turn', 'hold heavy: all three, in turn')[level - 1]); yield from called(c, me, m, K); quiet(new); [setattr(f, 'free', False) for f in new]
        if level == 1: keys.say('they go round with him, then it springs open'); yield from hooks(c, me, m, 140, 88)
        if level > 1: keys.say(('', 'the hound heaps them', 'the hound heaps them')[level - 1]); m.to('collie', 2); yield from collie(c, me, m, True, 1, None, 17, me.x + (64 if level == 2 else 74))
        if level == 2: m.to('kite', 4); keys.say('the sail carries the heap away'); yield from kite(c, me, m, True, 1.25, None, True)
        if level == 3: m.to('ogre', 4); keys.say('the crack throws them up'); yield from ogre(c, me, m, True, 1, None); keys.say('and the blast takes them out of the air'); m.to('banger', 4); [setattr(f, 'life_', 1) for f in new]; yield from banger(c, me, m, True, 1.2, None)
        yield from home(c, me, m, X)
    return film(c, go())
def a_big(level):                                    # the banger: it drives him back, then its own horn, then its own blast
    c, me, m, (f,) = stage_(level, [(124, 70, 'banger')], x=74); X = 74; f.speed = 1.5
    def hurt(): c.jolt = 5; c.stop = 2; splash(c, me.x + 10, me.y, 13, 180, 1.0, 150); c.go(driven())
    def driven():                                    # a body length back over the grass, the loop drags, the neck is thrown
        me.flash = 2; H = P(lean=-.42, head=(-4, 2), tilt=-16, near=(6, -16), far=(9, -11), hang=dict(all=dict(drag=7)))
        for i in range(12): d = 26 * (EASE['out']((i + 1) / 12) - EASE['out'](i / 12)); me.p = me.p.mix(H, .35); me.x -= d; me.ang += (-70 - me.ang) * .3; i % 3 == 0 and scar(c, me.x + 6, me.y + 2, 8, -1, 30); yield
        yield from me.play(Key(P(sink=4, lean=-.1, near=(11, -14), hang=G(-12)), 5, how='both', ang=-50))
    def go():
        keys.say('its horn drives him back'); c.go(f.strike(hurt, 9, 36)); yield from me.stand(10); yield from wait(20); me.calm = False; keys.say('hold light: the metal learns the horn'); f.way = lambda: (me.x + 48, 70); yield from wait(3); yield from learn(c, me, m, f, False); f.way = None; f.stunned = 6; keys.say('light: he shoves it back'); yield from banger(c, me, m)
        f.way = lambda: (me.x + 50, 70); f.speed = 1.8; keys.say('it comes again'); yield from wait(14); f.way = None; keys.say('heavy: its own blast, and it is gone'); f.life_ = 1; yield from banger(c, me, m, True, 1.1); yield from home(c, me, m, X)
    return film(c, go())
def a_fight(level):                                  # three shapes, an ogre; the leap past it, a fourth shape, all of them on it
    X = 42; c, me, m, F = stage_(level, [(82, 70, 'crab')], x=X); know(m, 'grazer', 'collie', 'demon'); quiet(F); F[0].life_ = 3; X = me.x
    def tries(O):                                    # it has turned and winds up again; the hound gets it before the club falls
        O.tried = True; yield from wait(12); O.show = 'wind'
        while O.tried: O.stunned = 0; O.shake = c.t % 4 < 2; yield
        yield from wait(4); O.shake = 0; O.show = None; bite(c, O, -1.2, 0, 1.0, stun=40, jolt=3)
    def go():
        yield from me.stand(4); keys.say('light: a flame a blow, and one behind him'); A = Mob(c, -12, 72, 'grazer', 'right'); A.free = True; A.life_ = 2; A.seek(42, 0, 2.2); O = Mob(c, 214, 70, 'ogre'); O.free = True; O.life_ = 99; O.speed = 4; O.way = lambda: (max(84, me.x + 40), 70)
        yield from demon(c, me, m); yield from demon(c, me, m); A.way = None; yield from demon(c, me, m); yield from me.settle(3)
        for _ in range(24):
            if O.x < me.x + 48: break
            yield
        O.way = None; O.free = False; keys.say('the ogre swings, and he is behind it'); c.go(O.strike(None, 9, 3)); keys.stick(1); yield from wait(3); m.hide = True; yield from me.dash(128 - me.x); m.hide = False; keys.stick(-1); yield from turned(me, m, 'left')
        keys.stick(); keys.say('hold light: he takes its club'); yield from learn(c, me, m, O); O.way = None; O.dir = 'right'; c.go(tries(O)); B = [Mob(c, -14, 62, 'crab', 'right'), Mob(c, -26, 82, 'grazer', 'right')]
        for i, b in enumerate(B): b.free = True; b.life_ = 3; b.way = (56 - 20 * i, (62, 80)[i]); b.speed = 3.4
        keys.say('hold heavy: all three, on it'); yield from called(c, me, m, ('collie', 'demon', 'ogre')); quiet(B); [setattr(b, 'life_', 1) for b in B]; m.to('collie', 2); O.tried = False; yield from collie(c, me, m, True, .8, None, 12, O.x - 42); m.to('demon', 3); m.lit = 3; c.go(shoved(O, 50 - O.x, 26)); yield from demon(c, me, m, True, 1.1, None); m.lit = 0; O.life_ = 1; m.to('ogre', 3); keys.say('the crack ends it'); yield from ogre(c, me, m, True, .8, None); yield from home(c, me, m, X, 70, 6)
    return film(c, go())
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, **{f'learn_{k}': gallery(k) for k in CAST_}); LEVELS = {'a_big': (2,), 'a_fight': (3,), **{f'learn_{k}': (2,) for k in CAST_}}
