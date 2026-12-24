# shard.py: the Shard, a leaf of his ship's skin with no fixed shape, on the grey body: Folded, It Learns, The Other Side (scratch/alien/brief.txt)
import keys
from scene import *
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
    leaf=shp((18, -3.5, 0, 0, prof((0, .8, .8), (.3, 3.2, 2.4), (.62, 3.4, 2.2), (.85, 1.8, 1.2), (1, .2, .2)))),
    sail=shp((19, 0, 0, 0, prof((0, 1, 1), (.3, 3.4, 3.4), (.88, 10.5, 10.5), (1, 8, 8)))),
    blade=shp((26, -6, 0, 0, prof((0, 1, 1), (.25, 2, 2.6), (.65, 2, 3.4), (.85, 1.2, 2), (1, .2, .2)))),
    needle=shp((36, 0, 0, 0, prof((0, 1, 1), (.12, 2.6, 2.6), (.2, 1.5, 1.5), (.7, 1.1, 1.1), (1, .3, .3)))),
    three=shp((36, 0, 0, 0, prof((0, 1, 1), (.12, 2.6, 2.6), (.2, 1.4, 1.4), (1, .3, .3))), (33, -3, -14, 0, prof((0, 1, 1), (.3, 1.4, 1.4), (1, .2, .2))), (33, 3, 14, 0, prof((0, 1, 1), (.3, 1.4, 1.4), (1, .2, .2)))),
    claw=shp((20, -8, -9, 0, prof((0, 1.4, 1.4), (.45, 3, 2), (.8, 2, 1.4), (1, .2, .2))), (20, 8, 9, 0, prof((0, 1.4, 1.4), (.45, 2, 3), (.8, 1.4, 2), (1, .2, .2)))),
    hammer=shp((27, 0, 0, 0, prof((0, .9, .9), (.52, 1.2, 1.2), (.56, 7.4, 6), (.92, 8, 6.6), (1, 6.6, 5)))),
    thorn=shp((29, -4, 0, 0, prof((0, 1, 1), (.18, 1.3, 1.3), (.24, 4.6, 1.2), (.3, 1.2, 1.2), (.42, 1.2, 5), (.48, 1.1, 1.1), (.6, 4.4, 1.1), (.66, 1, 1), (.78, .9, 3.4), (.84, .8, .8), (1, .2, .2))), (13, -3, -34, .34, prof((0, 1, 1), (.4, 1.2, 1.2), (1, .2, .2))), (13, 3, 32, .5, prof((0, 1, 1), (.4, 1.2, 1.2), (1, .2, .2)))))
SHAPES['quick'] = shp((25, 5, 0, 0, prof((0, .9, .9), (.16, 1.5, 1.5), (.34, 3.6, 2.6), (.52, 1.9, 2.2), (.7, 2.8, 3), (.86, 1.1, 1.2), (1, .4, .4))))
FORMS = dict(one=shp((26, -6, 0, 0, prof((0, .8, .8), (.25, 2.2, 2.4), (.6, 2.6, 3.4), (.85, 1.6, 2), (1, .2, .2)))), fan=[(24, -3, -24, 0, prof((0, .6, .6), (.6, 2.6, 2.6), (.85, 2, 2), (1, .2, .2))), (26, 0, 0, 0, prof((0, .8, .8), (.6, 3, 3), (.85, 2.2, 2.2), (1, .2, .2))), (22, 3, 25, 0, prof((0, .6, .6), (.6, 2.4, 2.4), (.85, 1.8, 1.8), (1, .2, .2)))],
    crown=[(21, 5, -52, 0, prof((0, .5, .5), (.5, 2.4, 2), (1, .2, .2))), (27, 0, -4, 0, prof((0, .5, .5), (.55, 2.2, 2.2), (1, .2, .2))), (20, -5, 44, 0, prof((0, .5, .5), (.5, 2, 2.4), (1, .2, .2)))]); SHAPES.update(FORMS)
HOME = ('leaf', 'quick', 'one')
def mixed(A, B, k): return [tuple(lerp(a[j], b[j], k) for j in range(4)) + ([(lerp(p[0], q[0], k), lerp(p[1], q[1], k)) for p, q in zip(a[4], b[4])],) for a, b in zip(A, B)]
DUSK = 'nnppiioosss'
def tongue(level, at, ang, tg, t, big=1.0, loose=0.0, live=1.0, f=1, crease=0, edge=True, style=None, lag=0):
    """one tongue of the metal, px round his feet: copper leaf, running mercury, or plates with a dusk in them that is not here"""
    L, bow, off, _, pf = tg; L *= SL[level - 1] * big; w = SW[level - 1] * big ** .8; bow *= SL[level - 1] * big; px = {}
    if L < 4 or max(p + q for p, q in pf) * w < .8: return px
    a = math.radians(ang + off); u, v = math.cos(a), math.sin(a); nseg = 2 if style == 'head' and level == 3 else max(2, round(L / 8.5)) if level == 3 and not style else 1; style = None if style == 'head' else style
    for sg in range(nseg):
        ox = oy = 0; k0, k1 = sg / nseg, (sg + 1) / nseg
        if level == 3: d = loose * (.4 + .6 * k1); g = sg * 2.4 + t * .09; ox, oy = u * d * sg * 1.1 + math.sin(g) * d * 1.3, v * d * sg * 1.1 + math.cos(g * 1.2) * d * 1.5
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
                if z < -p - .3 or z > s_ + .3: continue
                if level == 3 and nseg > 1:
                    kk = k + (z / L) * (.55 if sg % 2 else -.55)
                    if not (sg == 0 or kk >= k0 + .55 / L) or not (sg == nseg - 1 or kk < k1 - .55 / L): continue
                r = z / max(.8, s_ if z > 0 else p); lit = r * (u - v * .55 * f) / 1.05
                if style:                              # a sheet with folds in it: pleats of a sail, the keel of a petal
                    d_ = int(k * 7.5 + (r > .12) * 1.6 + .3 * math.sin(k * 9 - t * .3)) if style == 'petal' else int(k * 5 + (math.floor((r + 1) * 2.5) % 2) * 2.6); far_ = style == 'petal'
                    c = 'WseeeuuuwwW'[min(9, d_ + 2 if far_ else d_ + (2 if k < .9 else 0))] if level == 1 else ('WWWWWyyyb'[min(8, (0 if r < .12 else 5 if r < .62 else 8))] if far_ else 'WWyyb'[min(4, (math.floor((r + 1) * 2.5) % 2) * 2 + (k < .4) * 2)]) if level == 2 else 'WssooiipppnnW'[min(11, d_ if not far_ else 9 - min(9, d_ - (r > .12) * 3))]
                    if level == 1: c = ('e' if r < .1 else 'u' if r < .7 else 'w') if far_ else ('e', 'u')[math.floor((r + 1) * 2.5) % 2] if k > .35 else 'w'
                    if level == 1 and k > .88: c = 's'
                elif level == 1: c = 'e' if lit < -.35 else 'u' if lit < .5 else 'w'; c = 'w' if crease and abs(z - (0 if crease == 1 else (1.6 if int(k * 9) % 2 else -1.6))) < .5 and .1 < k < .85 and p + s_ > 4 else 's' if lit < -.35 and math.sin(k * 7 - t * .5) > .93 else c
                elif level == 2: m_ = lit + .5 * math.sin(k * 9 - t * .4); c = 'W' if m_ < .42 else 'y' if m_ < .95 else 'b'
                else:
                    j = (Y - cy) * .55 + 5 + math.sin(t * .05 + sg * 1.7) * 2; c = DUSK[max(0, min(10, int(j)))]
                    if lit < -.62: c = 'W'
                own[round(X + ox), round(Y + oy)] = c
        px.update(ink(own) if edge else own)
    return px
class Metal:
    """the thing itself: its shape now, on its way to the next; how loose its plates lie; its way through the air for the smear; what it sheds"""
    def __init__(s, c, level, shape='home'):
        shape = HOME[level - 1] if shape == 'home' else shape; s.c, s.level = c, level; s.now = SHAPES[shape]; s.name = shape; s.a = s.b = s.now; s.k = s.n = 1; s.big = 1.0; s.loose = s.toloose = 1.0; s.live = 1.0; s.open = 0; s.crease = 0; s.way = []; s.hot = 0; s.motes = []; s.hide = False; s.know = []; s.hold = None; s.twin = False; s.lag = s.lagv = s.gap = 0; s.olda = None; c.each.append(s.draw); c.metal = s; s.still = False
    def to(s, shape, n=5, big=None):
        shape = HOME[s.level - 1] if shape == 'home' else shape; s.a, s.b, s.k, s.n, s.name = s.now, SHAPES[shape], 0, max(1, n), shape; s.crease = dict(blade=1, needle=2, three=2).get(shape, 0); s.b0, s.b1 = s.big, s.big if big is None else big
        s.live = 1.0 if shape in ('leaf', 'quick', 'one', 'fan', 'crown', 'blade', 'needle', 'sail') else .25; s.toloose = dict(leaf=1, one=1, fan=1, crown=1.2, sail=.55, claw=.5, thorn=.5).get(shape, .15)
    def px(s, at, ang, f=1):
        if s.hide: return {}
        out = {}; t = s.c.t; a = math.radians(ang); r0 = 1 + (s.level == 3) * 2 + s.gap; hand = at; at = (at[0] + math.cos(a) * r0, at[1] + math.sin(a) * r0); L0 = s.now[0][0] * SL[s.level - 1] * s.big; a = math.radians(ang + s.now[0][2])
        if s.gap > .8:                                 # it hangs off his fingers by a thread of itself
            for k in range(8): q = k / 7; w = math.sin(q * math.pi) * 1.4 * math.sin(t * .8); out[round(lerp(hand[0], at[0], q) - math.sin(a) * w), round(lerp(hand[1], at[1], q) + math.cos(a) * w)] = 'uWs'[s.level - 1]
            out = ink(out)
        for i, g in reversed(list(enumerate(s.now))):
            q = (at[0] + math.cos(a) * L0 * g[3], at[1] + math.sin(a) * L0 * g[3]); g = (*g[:2], g[2] + (s.open * (-1 if i == 0 else 1) if s.name == 'claw' else 0), *g[3:]); out.update(tongue(s.level, q, ang, g, t + i * 5, s.big, s.loose, s.live, f, s.crease, True, 'pleat' if s.name == 'sail' and s.k > 2 and i == 0 else 'head' if s.name == 'hammer' and s.k > s.n * .5 else None, s.lag * L0))
        if s.know and s.name in (*FORMS, 'leaf', 'quick') and s.k > s.n * .6: out.update(s.marks(at, a, L0, ang, t))
        return out
    def marks(s, at, a, L0, ang, t):                 # what it has learnt stays on it: the newest shape is its end, the older ones sit as knots down the blade
        out = {}; g = s.now[0]; e = 1 / SL[s.level - 1]; w = (1, 1.15, 1.25)[s.level - 1]; bow = g[1] * SL[s.level - 1] * s.big
        for j, n in reversed(list(enumerate(reversed(s.know)))):
            r = (.9, .56, .3)[j]; z = bow * 4 * r * (1 - r) + s.lag * L0 * r * r; q = (at[0] + math.cos(a) * L0 * r - math.sin(a) * z, at[1] + math.sin(a) * L0 * r + math.cos(a) * z); b = math.degrees(a) + math.degrees(math.atan2(bow * 4 * (1 - 2 * r) + 2 * s.lag * L0 * r, L0)); k = w * (1 if j == 0 else .72)
            T = dict(claw=((11, -4, -38, (.4, 2.2, 2)), (11, 4, 38, (.4, 2, 2.2))) if j == 0 else ((7, -3, -80, (.4, 1.8, 1.8)), (7, 3, 80, (.4, 1.8, 1.8))), hammer=((10, 0, 0, (.6, 6.4, 5.4)),), thorn=tuple((8, 3, 78, (.3, 1.5, 1.5)) for _ in range(3)))[n]
            for i, (l, bw, off, mid) in enumerate(T):
                d = (i * 5 - 3) * k if n == 'thorn' else -4 if n == 'hammer' else 0; full = n == 'hammer'
                out.update(tongue(s.level, (q[0] + math.cos(math.radians(b)) * d, q[1] + math.sin(math.radians(b)) * d), b + off, (l * k * e, bw * k * e, 0, 0, prof((0, mid[1] if full else 1.4, mid[2] if full else 1.4), mid, (1, mid[1] * .9 if full else .3, mid[2] * .9 if full else .3))), t, 1, 0, 0, 1, 0, True, 'petal' if s.level == 3 else None))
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
                    k = (r - r0) / max(1, L - r0); c = ('e' if k > .7 and age < .5 else 'u' if age < .7 else 'w') if lv == 1 else ('W' if k > .35 and age < .6 else 'y' if age < .8 else 'b') if lv == 2 else ('W' if k > .86 and age < .4 else 'sssoooiipppnn'[min(12, int(age * 10 + (1 - k) * 5))])
                    px[X, Y] = c; r += .6
        if px: sc.put(Cell(ink({(x - round(me.x), y): c for (x, y), c in px.items() if y <= 1 + 5 * soft(x, 0, 4)}), True), me.x, me.y, shadow=False, z=.3)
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
        if s.lv == 1: px = {(a, b): c for (a, b), c in (({(0, 0): 'e', (1, 0): 'u', (0, 1): 'u', (1, 1): 'w', (2, 0): 'e'}, {(0, 0): 'e', (1, 0): 'u', (2, 0): 'w'}, {(0, 0): 'e', (0, 1): 'u', (1, 1): 'w', (-1, 0): 'e'}, {(0, 0): 'u', (0, 1): 'w'})[i if not s.down else 1]).items()}; px = px if q < .9 else {(0, 0): 'w'}
        elif s.lv == 2:
            if not s.down: px = {(0, -2): 'W', (0, -1): 'W', (-1, 0): 'W', (0, 0): 'W', (1, 0): 'y', (0, 1): 'y'} if s.vu < 0 else {(0, 0): 'W', (1, 0): 'y', (0, 1): 'y'}
            elif s.down < 6: px = {(a, 0): 'W' if a < 1 else 'y' for a in range(-3, 4)}
            else: h = s.down // 3 % 2; px = {(a, 0): 'y' for a in range(-1 - h, 2 + h)}; px.update({(a, -1): 'W' for a in range(-1, 1 + h)})
        else:
            a = math.radians(s.seed * 7 + s.t * 7); l = (3.5 + s.seed % 3) * (1 if q < .4 else 1.5 * (1 - q) + .1); px = {}
            for j in range(round(l * 2)): k = j / 2; px[round(math.cos(a) * k), round(math.sin(a) * k)] = 'Wsoip'[min(4, int(q * 5))] if j > l * .7 else 'soipn'[min(4, int(q * 5))]
        f = sc.flat if s.down and s.lv == 1 else None; cell = Cell(ink(px), True); f(cell, s.x, s.y) if f else sc.put(cell, s.x, s.y + 1, lift=s.up, shadow=False, z=s.z)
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
                while q <= h: px[round(math.cos(b) * r - math.sin(b) * q + bx), round(math.sin(b) * r + math.cos(b) * q + g)] = ('W' if k < .2 else 'e' if q < 0 else 'u' if k < .7 else 'w') if lv == 1 else ('W' if q < h * .4 else 'y') if lv == 2 else ('W' if m < .35 and k < .5 else 'soip'[min(3, int(k * 2.4 + m * 1.7))]); q += .5
                r += .5
        sc.put(Cell(ink(px), True), x, y + 1, lift=up, shadow=False, z=z)
    c.each.append(d); c.metal.spray(x, y, up, way, round((2, 3, 5)[lv - 1] * size), 2.2 * size ** .5, wide * .6)
def scar(c, x, y, l=12, f=1, life=38):              # what it leaves in the turf: a torn furrow; a wet film that draws together; cut grass with splinters standing in it, going out
    lv = c.metal.level; t0 = c.t; R = random.Random(t0 * 3 + round(x)); S_ = [(round((i / l - .5) * l * 1.5 + R.uniform(-1, 1)), R.randint(-2, 2), R.randint(2, 4), R.uniform(.4, 1), R.random()) for i in range(round(l * .8))]
    def d(sc, t):
        px = {}; up = {}
        for a, b, n, e, q in S_:
            k = (t - t0) / life / e
            if k >= 1: continue
            if lv == 2: a = round(a * (1 - k * .6)); [px.__setitem__((a + i, b // 2), 'W' if i < n - 2 and k < .6 else 'y') for i in range(n + 1)]; px[a, b // 2 + 1] = 'b' if k < .5 else 'g'
            else:
                [px.__setitem__((a + i * f, b + (i > 1)), 'g' if q > .5 or k > .6 else 'w') for i in range(n)]; px[a, b + 1] = 'g'
                if lv == 3 and q < .3 and k < .8: [up.__setitem__((a + (h > 2), b - h), 'Wsoip'[min(4, h // 2 + int(k * 3))]) for h in range(round(6 * (1 - k)) + 1)]
        sc.flat(Cell(px, True), x, y) if px else None; sc.put(Cell(ink(up), True), x, y, shadow=False, z=-1) if up else None
    c.each.append(d); c.burst('turf', x, y, 1, 4 + l // 4, 1.6, 180 if f < 0 else 0, 120, lift=1.6, shape='leaf', rest=16, glow=False); c.burst('dirt', x, y, 1, l // 5, 1.4, lift=1.7, shape='chip', rest=14, glow=False)
class Mob(Foe):                                     # the shared foe with ground of its own, a blow rocks it
    rock = 0; keep = 25; free = False; act_ = None; life_ = 5
    def __init__(s, c, x, y, big=False, *a, **k): super().__init__(c, x, y, big, *a, **k); s.life_ = 99 if big else 5
    def strike(s, on=None, back=9, hold=6):         # a big one's blow, out of the frames it has: it leans far back, falls forward on it
        s.held_ = True; w, s.way = s.way, None; x = s.x
        for i in range(back + 3 + hold + 6):
            if s.hidden: return
            if s.stunned <= 0 or i > back + 3: s.act_ = -.3 * EASE['both']((i + 1) / back) if i < back else lerp(-.3, .5, (i - back + 1) / 3) if i < back + 3 else .5 if i < back + 3 + hold else .5 - .08 * (i - back - 2 - hold)
            if back <= i < back + 3: s.x += 3 * s.f
            if i == back + 2: s.c.thud(s.x + 14 * s.f, s.y, .8); on() if on else None
            yield
        s.act_ = None; s.held_ = False; s.way = w
    def tick(s):
        super().tick(); s.rock *= .8; s.lean = s.rock if abs(s.rock) > .04 else 0
        if s.act_ is not None: s.lean = s.act_ * s.f
        if s.grip or s.hidden: return
        me = s.c.me; dx = s.x - me.x
        if abs(dx) < 19 and abs(s.y - me.y) < 9 and me.solid: s.x += (1 if dx >= 0 else -1) * min(2.5, 19 - abs(dx))
        for o in s.c.foes:
            if o is s or o.hidden or o.grip: continue
            dx, dy = s.x - o.x, s.y - o.y; r = s.keep + 5 * (s.big or o.big); d = math.hypot(dx, dy * 1.7)
            if d < r: k = (r - d) * .12; s.x += (1 if dx >= 0 else -1) * k; s.y += (1 if dy >= 0 else -1) * k * .4
        s.free = s.free and not 14 < s.x < 162
        if not s.free: s.x = max(10, min(166, s.x)); s.y = max(40, min(92, s.y))
    def hit(s, vx=1.5, *a, **k): k.setdefault('scrap', False); super().hit(vx, *a, **k); s.rock = max(-.5, min(.5, vx * (.09 if s.big else .14)))
    def seek(s, gap=26, dy=0, speed=.5): me = s.c.me; s.way = lambda: (me.x + (gap if s.x > me.x else -gap), me.y + dy); s.speed = speed; return s
    def scrap(s, way=1):
        if s.hidden: return
        s.stunned = 0; s.flash = 0; shatter(s.c, s, 4, 1.8, None, 1.5, 15, 3, way * 1.3); s.c.burst('steel', s.x, s.y, s.high, 5, 2.2, 0 if way > 0 else 180, 120, lift=2.2, shape='shard', rest=16, streak=0, life=22); s.c.burst('ember', s.x, s.y, s.high, 5, 2, lift=1.5, life=14)
STANCE = dict(right=(P(near=(8, -9)), -56), down=(P(near=(-10, -8)), -112), up=(P(near=(10, -8)), -68))
class Grey(Alien):
    def tick(s): super().tick(); s.c.metal.tick(s)
    def go(s, dx, dy=0, run=False, hold=None, ang=None, **k):       # the metal is carried low and ahead, off his face
        a = (-34 if run else -48) if ang is None else ang; hold = hold or dict(near=(10, -8))
        for _ in super().go(dx, dy, run=run, hold=hold, **k): s.ang += max(-9, min(9, (a - s.ang) * .3)); yield
    def stand_(s, m, n):                             # waits with what he holds as it is
        yield from s.play(Key(P(sink=1, near=(10, -10), hang=G(6)), n, how='both', ang=-30))
    def face(s, d): s.dir = d; s.rest, s.restang = STANCE['right' if d == 'left' else d]
def stage_(level, foes=(), x=46, y=70, shape='home', seed=5):
    c = Stage(seed=seed); m = Metal(c, level, shape); me = Grey(c, x, y, 'grey', level, 'right', STANCE['right'][0], lambda at, a, me: m.px(at, a, me.f), lambda at, a, me: m.px(at, 180 - me.ang, me.f) if m.twin else {}, ang=STANCE['right'][1])
    F = [Mob(c, *f) for f in foes]; [f.seek() for f in F]
    for i in range(24): m.c.t += 1; m.tick(me)
    m.way.clear(); return c, me, m, F
G = lambda t, **k: dict(feelers=dict(turn=t, wave=k.get('w', 2), far=k.get('far', 1)), spur=dict(turn=t * .6))
def calm(p, k=.6):                                 # his arm does not swing it: the hand stays out before him and moves a little, the metal does the way
    q = copy.copy(p); q.near = (lerp(p.near[0], 10, k), lerp(p.near[1], -13, k)) if p.near else None; q.lean = p.lean * .6; return q
def blow(me, m, shape, a0, a1, pre=P(), hit=P(), n=(6, 3, 3, 6), go=4, on=None, big=None, key='light', back=-3, end=None):
    """one deed of the metal: it changes on the way back, strikes along a0 to a1, hangs, comes home; a small move of his fingers sends it"""
    keys.tap(key) if key else None; pre, hit = calm(pre), calm(hit, .45); m.to(shape, n[0], big); yield from me.play(Key(pre, n[0], back, 'both', ang=a0, lift=1.5)); d = (go - back) / n[1]; x = me.x
    for i in range(n[1]):
        t = ((i + 1) / n[1]) ** 1.4; me.smearing = True; me.p = pre.mix(hit, t); me.ang = lerp(a0, a1, t); me.x = x + me.f * (go - back) * t; yield
    if on: on()
    me.smearing = False; a2 = a1 + (a1 - a0) * .06; yield from me.play(Key(hit, n[2], 1, ang=a2, lift=0)); yield from me.play(Key(end or me.rest, n[3], how='both', ang=me.restang)) if n[3] else ()
def struck_by(c, reach, dy=14, back=0): return ahead(c, reach, dy, back)
def bite(c, f, vx=2.4, up=0, size=1.0, high=None, way=None, wide=150, stun=18, scrap=False, spin=0, jolt=2, dmg=1, star=True):
    s = 1 if vx >= 0 else -1; h = high if high is not None else f.high; splash(c, f.x - s * 3, f.y, h + f.lift, way if way is not None else (0 if s > 0 else 180), size, wide) if star else None; f.hit(vx, 0, up, stun, spin); f.hits += dmg - 1; c.jolt = max(c.jolt, jolt); f.scrap(s) if scrap or f.hits >= f.life_ else None
# ---- the weapon itself
def arms(level):
    c, me, m, _ = stage_(level, x=50, y=72)
    def turn(d, n=5): me.face(d); yield from me.play(Key(me.rest, n, ang=me.restang)); me.calm = True
    def go():
        yield from me.stand(14); yield from me.go(24, speed=1.6); yield from me.settle(4)
        yield from me.go(48, run=True); yield from me.settle(5); yield from turn('left'); yield from me.stand(4); yield from turn('down'); yield from me.stand(9)
        me.face('right'); me.dir = 'left'; yield from me.go(-72, run=True); me.face('right'); m.still = True; m.to('home', 6); yield from me.settle(5); yield from me.stand(4)
    return film(c, go())
def home(c, me, m, x=46, y=70, rest=16):              # back where the loop began, the metal as it was
    keys.stick(); d = x - me.x; m.know = []; m.to('home', 9, 1.0)
    if abs(d) > 3 or abs(y - me.y) > 3: keys.stick(1 if d > 0 else -1); yield from me.go(d, y - me.y, run=abs(d) > 20, turn=abs(d) > 3); keys.stick()
    if m.level == 3: m.to('one', 9, 1.0); m.still = True
    me.face('right'); yield from me.settle(7); yield from me.stand(rest)
def turned(me, m, d): me.face(d); yield from me.play(Key(me.rest, 4, how='both', ang=me.restang))
# ---- a: Folded. each light folds the metal once more: a sail that shoves, a blade that cuts, a needle that goes through; the heavy lets it all out
FOLD = ('home', 'sail', 'blade', 'needle')
LOW, OPEN_ = P(sink=2, lean=-.12, near=(-3, -13), feet=((-4, 0), (4, 0)), hang=G(-10)), P(sink=1, lean=.24, near=(13, -11), feet=((-6, 0), (5, 0)), hang=G(26, far=1.1))
def fold1(c, me, m, scrap=False):
    def on():
        for f in struck_by(c, 14 + m.len()): bite(c, f, 2.7, .9, .8, wide=200)
        c.burst('turf', me.x + me.f * 20, me.y, 1, 9, 2.6, 0 if me.f > 0 else 180, 70, lift=.9, shape='leaf', rest=16, glow=False); c.dust(me.x + me.f * 22, me.y, 7, me.f)
    yield from blow(me, m, 'sail', -112, 4, LOW, OPEN_, (6, 3, 3, 0), 3, on)
def fold2(c, me, m, scrap=False):
    def on():
        for f in struck_by(c, 14 + m.len()): bite(c, f, 1.4, 2.6, .9, way=-70, spin=9, scrap=scrap)
        scar(c, me.x + me.f * 24, me.y + 3, 14, me.f)
    yield from blow(me, m, 'blade', 66, -58, P(sink=3, lean=.14, near=(5, -5), hang=G(4)), P(sink=-1, lean=-.05, near=(9, -17), feet=((-4, 0), (3, -1)), hang=G(34, far=1.15)), (5, 3, 3, 0), 6, on)
def fold3(c, me, m, scrap=False):                    # level 1 one needle through one; 2 its hook brings the far one to his hand and the fold back cuts it; 3 three needles to three places
    got = []
    def on():
        for i, f in enumerate(sorted(struck_by(c, 14 + m.len(), 26 if m.level > 2 else 12), key=lambda f: abs(f.x - me.x))[:1 if m.level == 1 else 3]): bite(c, f, 2.2 if m.level != 2 else 0, .6, .9, wide=50, scrap=scrap, star=i < 3); got.append(f)
        c.burst('turf', me.x + me.f * m.len(), me.y, 1, 5, 1.6, 0 if me.f > 0 else 180, 60, lift=.9, shape='leaf', rest=12, glow=False)
    yield from blow(me, m, 'three' if m.level == 3 else 'needle', 3, 0, P(sink=2, lean=-.2, near=(-7, -12), hang=G(-14)), P(sink=1, lean=.3, near=(15, -11), feet=((-8, 0), (5, 0)), hang=G(38, far=1.15)), (6, 2, 4, 0), 6, on, back=-4)
    if m.level == 2 and got and not got[0].big:
        f = got[-1]; f.grip = True; x0 = f.x; q = me.p; m.hot = 7
        for i in range(8): t = EASE['both']((i + 1) / 8); me.p = q.mix(P(sink=2, lean=-.08, near=(6, -13), hang=G(-16)), t); m.big = 1 - .5 * t; f.x = lerp(x0, me.x + me.f * 33, t); f.rock = -.4 * me.f; f.stunned = 12; scar(c, f.x + me.f * 6, f.y + 2, 6, -me.f, 24) if i % 3 == 0 else None; yield
        f.grip = None; m.big = 1; f.life_ = 1; yield from blow(me, m, 'blade', -100, 34, P(sink=0, near=(8, -17), hang=G(-10)), P(sink=2, lean=.1, near=(12, -10), hang=G(30)), (4, 3, 3, 0), 1, lambda: [bite(c, f, me.f * 2, 1.4, .9)] + [scar(c, f.x, me.y + 3, 12, me.f)], back=-1, key=None)
def carry(c, me, m, far, most, speed=2.0, big=1.0):           # light held: the needle stays out, he goes a row through; let go, it swings them over his head and off behind him
    keys.press('light'); m.to('needle', 5, big); yield from me.play(Key(P(sink=1, near=(6, -12)), 5, -2, ang=0)); on = []; keys.stick(me.f); tip = lambda: 13 + m.len()
    for _ in me.go(far * me.f, speed=speed, hold=dict(near=(14, -11)), ang=0):
        for f in sorted(c.foes, key=lambda f: abs(f.x - me.x)):
            if f in on or f.hidden or f.big or len(on) >= most: continue
            if 8 < (f.x - me.x) * me.f < tip() and abs(f.y - me.y) < 14: on.append(f); f.grip = True; bite(c, f, 0, 0, .6, wide=60, way=0 if me.f > 0 else 180, jolt=1)
        on.sort(key=lambda f: -abs(f.x - me.x))
        for i, f in enumerate(on): f.x += (me.x + me.f * (tip() - 9 - 18 * i) - f.x) * .4; f.y += (me.y - 1 - f.y) * .5; f.lift += (3 + 1.5 * math.sin(c.t * .7 + i * 2) - f.lift) * .3; f.stunned = 6; f.rock = -.16 * me.f
        if c.t % 4 == 0 and on: scar(c, me.x + me.f * 16, me.y + 3, 6, me.f, 24)
        yield
    keys.let('light'); keys.stick(); yield from me.play(Key(P(sink=3, lean=.06, near=(12, -8)), 4, how='both', ang=12)); me.smearing = True; n = 7
    r = [(f.x - me.x) * me.f - 12 for f in on]
    for i in range(n):
        t = ((i + 1) / n) ** 1.3; me.p = P(sink=2 - 3 * t, lean=-.14 * t, near=(lerp(12, 4, t), lerp(-8, -21, t)), hang=G(30 * t)); me.ang = 12 - 180 * t; a = math.radians(me.ang)
        for f, q in zip(on, r): f.x = me.x + me.f * (lerp(12, 4, t) + math.cos(a) * q); f.lift = max(0, lerp(8, 21, t) - math.sin(a) * q - 6); f.turn = me.ang * me.f
        yield
    me.smearing = False
    for j, f in enumerate(on): f.grip = None; f.lift = max(1, f.lift); f.hit(-me.f * (2.2 + .8 * (len(on) - 1 - j)), 0, 1.0, 26, 9); f.hits = 9; c.go(lands(c, f, -me.f))
    m.to('blade', 4, 1.0); yield from me.play(Key(P(sink=1, near=(6, -17), hang=G(-8)), 4, ang=-120), Key(me.rest, 7, how='both', ang=me.restang)); return on
def lands(c, f, way):                                # it breaks where it comes down
    while f.lift > 0: yield
    splash(c, f.x, f.y, 6, -90, .7, 200); c.jolt = max(c.jolt, 3); f.scrap(way * .4)
PETAL = lambda w, L=22, bow=0: (L, bow, 0, 0, prof((0, .5, .5), (.35, w, w), (.7, w * .9, w * .9), (1, .2, .2)))
def bloom(c, me, m, n, size, at, a0=0, wide=360, life=(4, 5, 7), flat=1.0, start=4, w=3.4, spin=0, delay=0, bud=0, wait_=0):       # the metal lets go of its folds: petals out of one place, open, stand, shut; bud: how far they stay open for wait_ frames
    t0 = c.t + delay; f = me.f; tot = sum(life) + wait_; lv = m.level; R = random.Random(c.t); jit = [R.uniform(.86, 1.12) for _ in range(n)]; full = abs(wide) >= 360
    def lay(front):
        def g(me_):
            t = c.t - t0
            if t < 0 or t >= tot: return {}
            k = EASE['out'](min(1, (t + 1.4) / life[0])) if t < life[0] else 1 + .05 * math.sin((t - life[0]) * 1.3) if t < life[0] + life[1] else 1 - EASE['into'](min(1, (t - life[0] - life[1]) / life[2])); k = max(bud, k); out = {}
            for i in sorted(range(n), key=lambda i: math.sin(math.radians(a0 + (i + .5) / n * wide)) if full else -abs(i - n / 2)):
                a = a0 + spin * k + ((i + .5) / n * wide if full else ((i + .5) / n - .5) * wide * min(1, .25 + k)); u, v = math.cos(math.radians(a)), math.sin(math.radians(a)) * flat
                if full and (v >= -.02) != front: continue
                l = 22 * size * k * jit[i] * math.hypot(u, v); b = math.degrees(math.atan2(v, u)); q = (at[0] + u * start, at[1] + v * start)
                out.update(tongue(lv, q, b, (l / SL[lv - 1], 3 * k * (1 if i % 2 else -1), 0, 0, PETAL(w * size ** .6 * (.55 + .45 * k))[4]), c.t + i * 4, 1, 0, .4, 1, 0, True, 'petal'))
            return out
        return g
    F_, B_ = lay(True), lay(False); me.over.append(F_); me.under.append(B_) if full else None; return lambda: ([me.over.remove(F_), me.under.remove(B_) if full else None])
def unfold(c, me, m, folds, key='heavy'):            # heavy: everything it was folded under, at once, ahead of him
    keys.tap(key) if key else None; yield from me.play(Key(P(sink=3, lean=-.12, near=(5, -11), feet=((-5, 0), (4, 0)), hang=G(-18, far=.9)), 7, -3, 'both', ang=0)); lv = m.level; size = (.62, .8, 1.02, 1.16)[folds] * SL[lv - 1]; m.hot = 2; yield from me.play(Key(P(sink=1, lean=.2, near=(12, -12), feet=((-8, 0), (6, 0)), hang=G(34, far=1.2)), 2, 5, 'line', ang=0))
    m.hide = True; end = bloom(c, me, m, (3, 3, 4, 5)[folds] + (lv > 1), size, (13, -10), 0, (70, 100, 125, 140)[folds], (3, 6, 6), .8, 2, 3.0, bud=.25); r = 16 + 22 * size; c.jolt = 3 + folds; hitn = 0
    for f in sorted(struck_by(c, r, 20, 4), key=lambda f: abs(f.x - me.x)): bite(c, f, 3.0 + folds * .5, 1.4 + folds * .5, .8 + .2 * folds, wide=110, spin=10, stun=24, dmg=folds + 2, star=hitn < 1); hitn += 1
    for i in range(1 + folds): scar(c, me.x + me.f * (20 + i * 10), me.y + (4, -3, 6, 0)[i], 10, me.f)
    c.stop = 2 if folds > 1 else 0; yield from me.play(Key(P(sink=2, lean=.1, near=(11, -12), feet=((-8, 0), (6, 0)), hang=G(44, far=1.25)), 9, -2)); m.now = SHAPES['needle']; m.big = .4; m.to('home', 7, 1.0); yield from me.play(Key(P(sink=1, near=(10, -11), hang=G(8)), 5, 0, 'both', ang=-30)); m.hide = False; end(); yield from me.play(Key(me.rest, 6, how='both', ang=me.restang))
def peak(c, white=False): c.jolt = 6; c.flash = 2 if white else 0; c.stop = 3; yield
def flowered(c, me, r, stages):                      # who stands in it when it opens
    got = []
    for f in sorted(c.foes, key=lambda f: abs(f.x - me.x)):
        if f.hidden or math.hypot(f.x - me.x, (f.y - me.y) * 2) > r + 8: continue
        got.append(f); s = 1 if f.x > me.x else -1; bite(c, f, s * (2.4 + stages * .4), 2 + stages * .4, 1.0, wide=120, spin=12 * s, stun=30, dmg=3 + 2 * stages, star=len(got) < 3, jolt=5)
    for i in range(6): a = i * 1.05 + .3; scar(c, me.x + math.cos(a) * r * .75, me.y + math.sin(a) * r * .34, 12, 1 if math.cos(a) > 0 else -1)
def flower(c, me, m, stages, folds=0, key='heavy', each=9, second=None):   # heavy held: it is folded over his head, smaller and harder, then opens round him and shuts; level 3 shuts to buds and opens again, wider and turned
    lv = m.level; keys.press(key, stages) if key else None; m.to('needle', 8, .8); UP = P(sink=-1, near=(5, -24), far=(1, -22), feet=((-2, 2), (2, 3)), hang=G(-24, w=3, far=1.15)); yield from me.play(Key(P(sink=3, near=(7, -13), hang=G(-10)), 4, ang=-70), Key(UP, 7, how='both', lift=5, ang=-88))
    for q in range(stages):
        keys.stage(q + 1) if key else None; m.to('needle', 4, .8 - .14 * (q + 1)); splash(c, me.x + me.f * 5, me.y, 40 + 4 * q, -90, .4, 300, 5); c.burst('turf', me.x, me.y, 0, 7, 2.2 + q * .5, None, 360, lift=.5, shape='leaf', rest=10, glow=False)
        yield from me.play(Key(UP, each if q < stages - 1 else each - 2, lift=6 + 2 * q, how='both')); me.tremble = 1 if q == stages - 1 else 0
    keys.let(key) if key else None; me.tremble = 0; m.to('blade', 3, .62); DOWN = lambda h, t: P(sink=h, near=(9, -8), far=(-5, -5), feet=((-7, 0), (6, 0)), hang=G(t, far=1.2)); yield from me.play(Key(DOWN(5, 48), 4, how='into', lift=0, ang=66, smear=True)); m.to('needle', 2, .3)
    size = (1.05, 1.05, .92)[lv - 1] * SL[lv - 1] * (.72 + .12 * stages + .05 * folds); n = 6 + stages; fl = (.52, .5, .44)[lv - 1]; L = (4, 7, 7) if lv < 3 else (4, 6, 5); end = [bloom(c, me, m, n, size, (0, -2), 12, 360, L, fl, 10, 3.0, 14, bud=.25 if lv == 3 else 0, wait_=4 if lv == 3 else 0)]; r = 8 + 22 * size
    c.go(after(1, peak(c, lv == 3))); flowered(c, me, r, stages); c.thud(me.x, me.y, 1.1)
    if lv == 3:
        c.go(after(3, second())) if second else None; yield from me.play(Key(DOWN(4, 40), 8), Key(DOWN(5, 10), 11, how='both')); end.append(bloom(c, me, m, n + 1, size * 1.18, (0, -2), 32, 360, (4, 7, 6), fl, 10, 2.7, -14)); flowered(c, me, r * 1.18, stages); c.jolt = 6; c.stop = 2; yield from me.play(Key(DOWN(4, 52), 11), Key(P(sink=2, near=(8, -10), hang=G(12)), 6, how='both', ang=-20))
    else: yield from me.play(Key(DOWN(4, 56), 11), Key(P(sink=2, near=(8, -10), hang=G(12)), 7, how='both', ang=-20))
    m.to('home' if lv < 3 else 'one', 6, 1.0); [e() for e in end]; yield from me.play(Key(me.rest, 7, how='both', ang=me.restang))
def comer(c, x, y, gap, dy=0, speed=2.0): f = Mob(c, x, y); f.free = True; f.seek(gap, dy, speed); f.life_ = 3; return f
def a_light(level):
    lv = level - 1; X = 36; c, me, m, F = stage_(level, [[(72, 71), (150, 84)], [(72, 71), (124, 72), (156, 90)], [(76, 71), (112, 58), (116, 84)]][lv], x=X); [setattr(f, 'way', None) for f in F[1:]]
    def go():
        keys.say('each light folds the metal once more'); yield from me.stand(8); yield from fold1(c, me, m); yield from me.stand_(m, 5); F[0].life_ = 1 if level == 3 else 5; yield from fold2(c, me, m); yield from me.stand_(m, 4)
        keys.say(('the third: a needle, it goes far', 'the third: a needle, it hooks the far one in', 'the third: three needles to three places')[lv]); F[0].life_ = 1; F.extend([comer(c, 188, 74, 104, 4, 2.4)] if level == 3 else []); yield from fold3(c, me, m); yield from me.stand_(m, 5); m.still = level == 3; m.to('home' if level < 3 else 'one', 8); yield from me.settle(7)
        G_ = [f for f in F if not f.hidden][-level:]
        while len(G_) < level: G_.append(comer(c, 190 + 18 * len(G_), 74, 0))
        for i, f in enumerate(G_): f.stunned = 0; f.speed = 1.9; f.free = True; f.way = lambda i=i: (me.x + 44 + 17 * i, me.y + (0, -4, 4)[i])
        yield from me.stand((7, 10, 14)[lv]); keys.say(('hold light: he walks one through', 'hold light: he walks two of them through', 'hold light: he walks all three through')[lv]); [setattr(f, 'way', None) for f in G_]; yield from carry(c, me, m, 46 if level < 3 else 38, level); keys.say('let go: over his head and off behind him'); yield from me.stand(12); yield from home(c, me, m, X)
    return film(c, go())
def a_heavy(level):
    lv = level - 1; X = (62, 62, 66)[lv]; c, me, m, F = stage_(level, [[(100, 71)], [(100, 71), (136, 60)], [(104, 71), (138, 58)]][lv], x=X); F[-1].seek(40, -5, .7) if level > 1 else None
    def pair(): comer(c, me.x - 84, me.y + 5, 27, 3, 4.2); comer(c, me.x + 84, me.y - 3, 27, -3, 4.2); yield
    def go():
        keys.say('the more folds, the bigger it opens'); yield from me.stand(5); yield from fold1(c, me, m); yield from fold2(c, me, m); yield from (fold3(c, me, m) if level == 3 else blow(me, m, 'needle', 3, 0, P(sink=2, near=(2, -12)), P(sink=1, lean=.2, near=(14, -12), hang=G(30)), (6, 2, 3, 0), 4, lambda: [bite(c, f, 1, .4, .8, wide=50) for f in struck_by(c, 14 + m.len(), 12)[:1]], back=-3) if level > 1 else me.stand_(m, 1)); yield from me.stand_(m, 3); keys.say(('heavy: two folds open at once', 'heavy: three folds open at once', 'heavy: three folds open at once')[lv]); [setattr(f, 'life_', 1) for f in F]; yield from unfold(c, me, m, min(3, level + 1))
        yield from me.go(X + 16 - me.x, 0, turn=False) if me.x > X + 24 else (); yield from me.settle(4); comer(c, -14, 76, 26, 3, 1.8); comer(c, 190, 68, 26, -2, 1.8); yield from me.stand(14)
        keys.say(('hold heavy: it opens all round him', 'hold heavy: folded twice, wider all round him', 'hold heavy: it opens, shuts, opens wider')[lv]); m.still = level == 3; yield from flower(c, me, m, level, each=9 if level < 3 else 5, second=pair); yield from me.stand(2); yield from home(c, me, m, X)
    return film(c, go())
def inside(c, me, m, f):                             # the needle is in it: the sheet opens between its plates
    t0 = c.t; lv = m.level
    def g(b):
        k = min(1, (c.t - t0) / 4); k = k if c.t - t0 < 13 else max(0, 1 - (c.t - t0 - 13) / 5); out = {}
        for i, a in enumerate((-168, -128, -86, -48, -10, 28, 150)): L = (17, 21, 24, 20, 18, 11, 11)[i] * k * SL[lv - 1]; u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); out.update(tongue(lv, (u * 6, -12 + v * 6), a, (L / SL[lv - 1], 2 * k, 0, 0, PETAL(2.6 * k + .4)[4]), c.t + i * 3, 1, 0, .4, 1, 0, True, 'petal'))
        return out
    f.over.append(g); c.stop = 3; c.jolt = 6; f.stunned = 40; f.flash = 2; f.shake = 1; c.burst('steel', f.x, f.y, 14, 8, 2.6, None, 360, lift=2, shape='shard', rest=16, streak=0, life=24); yield from wait(17); f.shake = 0; f.over.clear()
def a_big(level):
    c, me, m, (f,) = stage_(level, [(104, 70, True)]); f.speed = .4
    def go():
        keys.say('a sail only slides off its plates'); yield from me.stand(10); yield from fold1(c, me, m); yield from me.stand_(m, 5); yield from fold2(c, me, m); yield from me.stand_(m, 5); keys.say('but the needle finds the gap and stays in'); f.way = None
        keys.tap('light'); m.to('needle', 6); yield from me.play(Key(P(sink=2, lean=-.2, near=(-7, -12), hang=G(-14)), 7, f.x - me.x - 54, 'both', ang=0)); IN = P(sink=1, lean=.3, near=(15, -12), feet=((-8, 0), (5, 0)), hang=G(38, far=1.15)); yield from me.play(Key(IN, 2, 9, 'line', ang=0, smear=True)); bite(c, f, 1, 0, .7, way=180, wide=90, stun=60); c.stop = 1; yield from me.play(Key(IN, 12, 2)); keys.say('heavy: all of it opens inside the plates')
        keys.tap('heavy'); me.tremble = 1; f.stunned = 60; yield from me.play(Key(P(sink=3, lean=.12, near=(13, -12), feet=((-8, 0), (5, 0)), hang=G(8)), 9)); me.tremble = 0; m.to('leaf', 3); yield from me.play(Key(P(sink=0, lean=-.1, near=(10, -14), hang=G(50, far=1.25)), 2, -2)); yield from inside(c, me, m, f); f.scrap(1); c.jolt = 5; splash(c, f.x, f.y, 12, -90, 1.5, 300, 9); scar(c, f.x, f.y + 2, 20); c.dust(f.x, f.y, 10, 1); m.to('home', 8)
        yield from me.settle(9); yield from me.stand(12); yield from home(c, me, m)
    return film(c, go())
def a_fight(level):
    c, me, m, F = stage_(level, [(110, 71), (134, 58)], x=72); A, B = F; B.seek(48, -7, .5); big = Mob(c, 200, 71, True); big.free = True; big.speed = 1.2; big.way = None; big.life_ = 12
    def pair(): comer(c, me.x - 88, me.y + 6, 27, 4, 4.4); comer(c, me.x + 88, me.y + 8, 27, 6, 4.4); yield
    def go():
        keys.say('folds: sail, blade, three needles'); yield from fold1(c, me, m); yield from fold2(c, me, m); yield from fold3(c, me, m); keys.say('heavy lets three folds out at once'); A.life_ = B.life_ = 1; q = [comer(c, -30 - 22 * i, 72, 0, 0, 1.7) for i in range(2)]
        for i, f in enumerate(q): f.way = lambda i=i: (me.x - 44 - 20 * i, me.y + 1 - 3 * i)
        yield from unfold(c, me, m, 3); m.still = True; keys.stick(-1); me.face('left'); keys.say('hold light: he walks two of them through'); big.speed = 2.2; big.way = lambda: (me.x + 40, 71); yield from carry(c, me, m, 16, 2, 2.4, .8)
        me.face('right'); big.way = lambda: (me.x + 33, 71); big.speed = 2.6
        while big.x > me.x + 36: yield
        big.way = None
        def hurt(): c.go(me.struck(-1, 10)); c.jolt = 4; c.stop = 1; splash(c, me.x + 5, me.y, 16, 180, .7, 120)
        keys.say('a blow taken'); yield from big.strike(hurt, back=5, hold=3); big.way = None; keys.say('hold heavy: it opens, shuts, opens wider'); yield from flower(c, me, m, 3, each=3, second=pair); yield from home(c, me, m, 72, rest=15)
    return film(c, go())
# ---- b: It Learns. the metal takes the shape of what it is laid on and strikes with it from then on
def tooth(k): return ((k - .055, 1.1, 1.3), (k - .02, 1.2, 7.4), (k + .015, 1.1, 5.5), (k + .045, 1.1, 1.3))
SHAPES['thorn'] = shp((35, 3, 0, 0, prof((0, 1, 1), (.12, 1.6, 1.6), *tooth(.3), *tooth(.46), *tooth(.62), *tooth(.78), *tooth(.94), (1, .4, .4))))      # a comb of five hooks
SHAPES['arch'] = shp((27, -9, 14, 0, prof((0, 1.2, 1.2), (.4, 2.2, 2.2), (.8, 2.6, 2.6), (1, 3.4, 3.4))))
def coat(px, k, T, seed=0):                          # the metal runs down over a thing from its top, in drips, a bright rim ahead of it
    ys = [y for _, y in px]; a, b = min(ys), max(ys); out = {}
    for (x, y), v in px.items():
        q = (y - a) / max(1, b - a) - (k * 1.5 - .35 * soft(x * 1.6, seed, 2) - .1)
        if q > 0 or v == 'k': continue
        out[x, y] = T[0] if q > -.12 or (x + y) % 9 < 2 else T[1] if x + y * .6 < (a + b) * .3 else T[2]
    return out
COAT = ('seu', 'WWy', 'Wsi')
def learn(c, me, m, f, name, say=None):              # light held: the metal bows over, touches it, runs down over it as a skin, and comes off in its shape
    keys.press('light', 1); f.way_, f.way = getattr(f, 'way', None), None; gap = abs(f.x - me.x); far = 24 * SL[m.level - 1]; big = max(.6, min(1, (gap - 12) / far)); m.to('arch', 6, big); want = 12 + far * big; ON = P(sink=1, lean=.1, near=(12, -13), hang=G(14)); k_ = [0.0]; T = COAT[m.level - 1]
    yield from me.play(Key(P(sink=0, near=(8, -17), hang=G(-8)), 6, (gap - want) * .5, 'both', ang=-62), Key(ON, 4, (gap - want) * .5, 'both', ang=-24 if not f.big else -34)); f.shake = 1; c.jolt = 1; splash(c, f.x, f.y, f.high * 1.6, -90, .5, 160)
    def skin(s): o, s.over = s.over, []; px = s.cell().px; s.over = o; return coat(px, k_[0], T)
    f.over.append(skin)
    for i in range(11): k_[0] = (i + 1) / 9; f.stunned = 24; yield from me.play(Key(P(sink=1 + i % 2 * .5, lean=.12, near=(12, -13 - i % 3 * .5), hang=G(16, w=3)), 1))
    keys.stage(1); keys.let('light'); f.over.remove(skin); f.shake = 0; m.to(name, 7, 1.0); m.know = [q for q in m.know if q != name] + [name]; splash(c, f.x - me.f * 4, f.y, f.high + 6, -90, .6, 200); yield from me.play(Key(P(sink=0, lean=-.1, near=(8, -17), hang=G(-16)), 7, -3, ang=-58)); f.way = f.way_; f.stunned = max(f.stunned, 8)
def nearest(c, me): q = [f for f in c.foes if not f.hidden and (f.x - me.x) * me.f > 0 and abs(f.y - me.y) < 16]; return min(q, key=lambda f: abs(f.x - me.x)) if q else None
def claw_(c, me, m, big=None, key='light', snap=False):       # it opens, reaches, shuts on one, lifts it and flings it
    keys.tap(key) if key else None; m.to('claw', 6, big); m.open = 0; S_ = big or 1; f0 = nearest(c, me); d0 = (f0.x - me.x) * me.f - (15 + 20 * SL[m.level - 1] * S_ * .74) - 11 if f0 else 0; d0 = max(-26, 24 - me.x if me.f > 0 else -26, min(34, d0))
    for i in range(7): me.p = me.p.mix(P(sink=2, lean=-.08, near=(6, -14), hang=G(-12)), .35); m.open = 24 * (i + 1) / 7; me.ang += (0 - me.ang) * .4; me.x += me.f * d0 / 7; yield
    R = P(sink=1, lean=.2, near=(15, -11), feet=((-7, 0), (5, 0)), hang=G(34, far=1.1)); me.p = R; me.x += 6 * me.f; m.hot = 1; yield; me.x += 5 * me.f; got = struck_by(c, 15 + m.len(), 14 * S_ ** .5); got.sort(key=lambda f: abs(f.x - me.x)); f = got[0] if got else None; m.open = 8; yield; m.open = -5; c.jolt = 2 + 2 * (S_ > 1)
    if f: bite(c, f, 0, 0, .7 * S_ ** .5, wide=300, stun=40)
    if f and not f.big and not f.hidden:
        f.grip = True; hold_ = lambda r: (setattr(f, 'x', me.x + me.f * (15 + math.cos(math.radians(me.ang)) * m.len() * r)), setattr(f, 'y', me.y + .5), setattr(f, 'lift', max(0, 6 - math.sin(math.radians(me.ang)) * m.len() * r)))
        for i in range(4 if not snap else 8): hold_(.72); f.stunned = 30; me.tremble = snap; f.sq = 1 + .05 * i * snap; yield
        me.tremble = 0; f.sq = 1
        if snap: f.grip = None; f.lift = 0; c.stop = 2; halves(c, f, .5, 1.1, 8, 'W', 12); splash(c, f.x, f.y, 10, -90, 1.1, 260); m.open = -9; c.jolt = 5; yield from me.play(Key(R, 6, -2))
        else:
            me.smearing = True
            for i in range(6): me.p = me.p.mix(P(sink=0, lean=-.05, near=(9, -18), hang=G(40, far=1.2)), .3); me.ang = -96 * ((i + 1) / 6) ** 1.5; hold_(.72); f.turn = -20 * i * me.f; yield
            for i in range(3): me.ang = -96 + 84 * (i + 1) / 3; me.p = me.p.mix(R, .5); hold_(.74); yield
            me.smearing = False; m.open = 26; f.grip = None; f.hit(4.2 * me.f, 0, .8, 26, 14); f.hits += 1; hit_ = [False]
            for i in range(9):                       # who it is flung into is struck on the frame they meet
                me.p = me.p.mix(R, .5); o = [q for q in c.foes if q is not f and not q.hidden and abs(q.x - f.x) < 15 and abs(q.y - f.y) < 16]; m.open = max(0, 26 - 4 * i)
                if o and not hit_[0]: hit_[0] = True; bite(c, o[0], 2.6 * me.f, 1.2, .8, dmg=2); f.scrap(me.f)
                yield
            f.scrap(me.f)
    elif f: yield from me.play(Key(R, 5))
    yield from me.play(Key(P(sink=1, near=(9, -11), hang=G(8)), 5, how='both', ang=-40)); m.open = 0
def ring(c, x, y, r, n=11):                          # the turf jumps away from a blow, clods first, unevenly
    for i in range(n): a = i / n * math.tau + random.uniform(-.2, .2); c.burst('dirt' if i % 3 == 0 else 'turf', x + math.cos(a) * r * .5, y + math.sin(a) * r * .2, 1, 2, 2.2, math.degrees(a), 30, lift=1.8, shape='chip' if i % 3 == 0 else 'leaf', rest=18, glow=False)
def hammer_(c, me, m, big=None, key='light'):        # he glides back till the head will come down on the foe's middle; up slowly, hangs, drops
    S_ = big or 1; L = 27 * SL[m.level - 1] * S_; f0 = nearest(c, me); reach_ = 13 + L * .8; step = (f0.x - me.x) * me.f - reach_ if f0 else 0; lo, hi = ((24 - me.x, 150 - reach_ - me.x) if me.f > 0 else (me.x - 160, me.x - 24 - reach_)); step = max(max(lo, -46), min(24, min(hi, step)))
    def on():
        x = me.x + me.f * (13 + m.len() * .8); ring(c, x, me.y, 14 * S_); scar(c, x, me.y + 2, round(11 * S_), me.f); c.thud(x, me.y, .7 * S_); c.jolt = 3 + 3 * (S_ > 1); c.stop = 2 if S_ > 1 else 1
        for f in c.foes:
            if not f.hidden and abs(f.x - x) < 11 * S_ + (9 if f.big else 6) and abs(f.y - me.y) < 14 * S_ ** .5: f.x += (x - f.x) * .5 if abs(f.x - x) < 14 else 0; bite(c, f, me.f * .5 if abs(f.x - x) < 9 else (2.4 if f.x > x else -2.4), .4 + S_, .8 * S_ ** .5, 4, wide=170, stun=30, dmg=3 if S_ == 1 else 6); c.go(flat(f))
    low = math.degrees(math.asin(min(1, 8 / L))); yield from blow(me, m, 'hammer', -122 if S_ == 1 else -106, low, P(sink=-1, lean=-.2, near=(0, -20 if S_ == 1 else -12), feet=((-3, 1), (4, 2)), hang=G(-20, w=3)), P(sink=4, lean=.26, near=(12, -7), feet=((-8, 0), (6, 0)), hang=G(46, far=1.2)), (9 if S_ == 1 else 15, 3, 5, 0), step, on, big, key, back=step - 4)
    yield from me.play(Key(P(sink=1, near=(9, -11), hang=G(8)), 6, how='both', ang=-40))
def flat(f):
    for q in (.5, .5, .55, .7, .9, 1.12, 1.05, 1): f.sq = q if not f.big else 1 - (1 - q) * .35; yield
def thorn_(c, me, m, big=None, key='light'):         # a comb of hooks laid down over the grass behind them and drawn in: the row slides to his feet
    S_ = big or 1; keys.tap(key) if key else None; m.to('thorn', 6, big); yield from me.play(Key(P(sink=1, lean=-.06, near=(8, -17), hang=G(-14)), 8 if S_ == 1 else 11, how='both', ang=-70)); OUT = P(sink=2, lean=.24, near=(15, -10), feet=((-7, 0), (6, 0)), hang=G(36, far=1.15)); yield from me.play(Key(OUT, 3, 4, 'line', ang=2, smear=True)); r = 16 + m.len(); got = sorted(struck_by(c, r, 17 * S_ ** .5), key=lambda f: abs(f.x - me.x))[:3]; [bite(c, f, 0, 0, .6, stun=30, wide=100, star=j < 2) for j, f in enumerate(got)]
    x0 = [f.x for f in got]; y0 = [f.y for f in got]; m.hot = 14; scar(c, me.x + me.f * r * .8, me.y + 3, 12, -me.f); yield from me.play(Key(OUT, 2)); n = 13; xm = me.x
    for i in range(n):
        t = EASE['both']((i + 1) / n); me.p = OUT.mix(P(sink=3, lean=-.16, near=(3, -9), feet=((-5, 0), (8, 0)), hang=G(-30, far=1.1)), t); me.ang = 2 + 3 * t; me.x = xm - me.f * 16 * t; m.big = (S_) * (1 - .3 * t)
        for j, f in enumerate(got):
            if not f.big: f.x = lerp(x0[j], xm + me.f * (8 + 18 * j), t); f.y = lerp(y0[j], me.y + (1, -4, 5)[j], t); f.stunned = 24; f.rock = -.35 * me.f
            if i % 4 == j: scar(c, f.x + me.f * 9, f.y + 2, 8, -me.f, 28)
        yield
    m.hot = 0; yield from me.play(Key(P(sink=1, near=(9, -12), hang=G(8)), 6, how='both', ang=-46)); m.big = 1
SKILL = dict(claw=claw_, hammer=hammer_, thorn=thorn_)
def cut_(c, me, m):
    def on(): [bite(c, f, me.f * 1.6, .8, .7) for f in struck_by(c, 14 + m.len())[:2]]
    yield from blow(me, m, 'blade', 60, -48, P(sink=2, near=(3, -6), hang=G(2)), P(lean=.1, near=(12, -14), hang=G(28)), (5, 3, 3, 5), 7, on)
class Bush(Foe):                                     # a dead thorn bush, only to be learnt from
    big = True; high = 9; w = 9; hidden = False
    def __init__(s, c, x, y): Act.__init__(s, c, {}, x, y, 'left'); s.big = False; s.high = 8; s.w = 9; s.way = None; s.stunned = 0; s.shake = 0; s.lift = 0; s.sway = 0; s.over = []; c.acts.append(s)
    def tick(s): s.sway *= .85
    def hit(s, *a, **k): s.sway = .3
    def cell(s):
        px = {}
        for i, (a, l) in enumerate(((-150, 13), (-118, 18), (-84, 21), (-55, 17), (-28, 12))): px.update(tongue(1, (0, 0), a + s.sway * 20 * math.sin(s.c.t), (l, 4 if a < -90 else -4, 0, 0, TWIG), 0, 1, 0, 0, 1))
        px = {q: {'e': 'u', 'u': 'w', 's': 'u'}.get(v, v) for q, v in px.items()}
        for g in s.over: px.update(g(s))
        return Cell(px, True)
    def draw(s, sc): sc.put(s.cell(), s.x + s.shake * (s.c.t % 2), s.y)
TWIG = prof((0, 1, 1), (.18, 1.3, 1.3), (.24, 4.6, 1.2), (.3, 1.2, 1.2), (.42, 1.2, 5), (.48, 1.1, 1.1), (.6, 4.4, 1.1), (.66, 1, 1), (.78, .9, 3.4), (.84, .8, .8), (1, .2, .2))
def b_light(level):
    lv = level - 1; X = (46, 40, 70)[lv]; c, me, m, F = stage_(level, [[(88, 70), (132, 88)], [(82, 70), (152, 70, True)], [(150, 73), (134, 54)]][lv], x=X); bush = Bush(c, 26, 71) if level == 3 else None
    if level == 3: [setattr(f, 'way', None) for f in F]
    if level == 2: F[1].speed = .15
    def go():
        yield from me.stand(6)
        if level == 1: keys.say('on its own: a plain blade'); yield from cut_(c, me, m); yield from me.stand(3)
        if level < 3: keys.say('hold light on a crab: it takes its claw'); yield from learn(c, me, m, F[0], 'claw'); keys.say(('a claw now: it grabs one, it flings it', 'a claw now: it flings one into the big one')[lv]); yield from claw_(c, me, m)
        if level == 1: yield from me.stand_(m, 4); F[1].seek(34, 0, 1.6); yield from wait(12); keys.say('each light grabs the next one'); yield from claw_(c, me, m)
        if level == 2: keys.say('laid on the big one it takes its hammer'); F[1].way = None; yield from learn(c, me, m, F[1], 'hammer'); F[1].stunned = 40; F[1].way = None; keys.say('a hammer now, on its own head'); F[1].life_ = 1; yield from hammer_(c, me, m); F[1].stunned = 30
        if level == 3:
            keys.stick(-1); yield from turned(me, m, 'left'); keys.say('hold light on a bush: it learns the thorns'); yield from learn(c, me, m, bush, 'thorn'); keys.stick(1); yield from turned(me, m, 'right'); [f.seek(56 + 17 * i, (0, -4, 5)[i], 1.1) for i, f in enumerate(F)]; keys.say('a comb of thorns: it rakes both to his feet'); yield from me.stand_(m, 9); keys.stick(); [setattr(f, 'way', None) for f in F]; yield from thorn_(c, me, m)
            q = sorted(F, key=lambda f: abs(f.x - me.x)); [setattr(f, 'stunned', 60) for f in F]; keys.say('hold light on a crab: the claw as well'); yield from learn(c, me, m, q[0], 'claw'); [setattr(f, 'stunned', 60) for f in F]; q[1].life_ = 1; keys.say('it flings one through the other'); yield from claw_(c, me, m)
        yield from me.stand_(m, 4); m.still = True; m.to('one' if level == 3 else 'home', 8); keys.say(('at rest its end stays a claw', 'at rest: its end a hammer, below it the claw', 'at rest: its end a claw, below it the thorns')[lv]); yield from me.settle(8); yield from me.stand(16 if level < 3 else 10); yield from home(c, me, m, X)
    return film(c, go())
def b_heavy(level):
    lv = level - 1; K = [('claw',), ('claw', 'hammer'), ('hammer', 'thorn', 'claw')][lv]; c, me, m, F = stage_(level, [[(94, 70), (150, 86)], [(110, 70), (140, 54)], [(118, 70), (150, 60), (150, 82)]][lv]); m.know = list(K); [setattr(f, 'way', None) for f in F[1:]]; X = me.x
    if level == 3: X = me.x = me.lastx = 58; F[1].x = 160; F[2].x = 156
    def go():
        yield from me.stand(8 if level < 3 else 4); keys.say('heavy: the shape he holds, huge, for one blow'); last = K[-1]; F[0].way = None; yield from (claw_(c, me, m, 1.6, 'heavy', True) if last == 'claw' else hammer_(c, me, m, 1.45, 'heavy')); m.to('home', 8, 1.0); yield from me.settle(8); d = X - me.x
        if abs(d) > 4: yield from me.go(d, 0, turn=False); yield from me.settle(5)
        new = [Mob(c, 190, 74)] if level < 3 else []; [setattr(q, 'free', True) for q in new]; Q = F[1:] + new; gaps = ((52, 0), (70, 5), (87, -4)) if level == 3 else ((46, 0), (56 + 12 * level, 3)); [f.seek(*gaps[i], 2.4) for i, f in enumerate(Q[:len(gaps)])]
        m.still = level == 3; keys.say(('hold heavy: huge twice, it bites two', 'hold heavy: all it has learnt, one by one', 'hold heavy: all three, one after the other')[lv]); keys.press('heavy', max(1, level)); m.to('one' if level == 3 else 'home', 6, .8); UP = P(sink=-1, near=(9, -21), hang=G(-22, w=3, far=1.1)); yield from me.play(Key(UP, 8, how='both', ang=-86, lift=4)); order = K if level < 3 else ('thorn', 'claw', 'hammer')
        for q in range(level): keys.stage(q + 1); m.to(order[q], 5, .7); splash(c, me.x + me.f * 9, me.y, 40, -90, .4, 260, 5); yield from me.play(Key(UP, 8 if level < 3 else 5, lift=5 + q))
        keys.let('heavy'); yield from me.play(Key(P(sink=2, near=(9, -14)), 3, how='into', lift=0, ang=-60)); [setattr(f, 'life_', 1 if level < 3 else 3) for f in Q]
        if level == 3: yield from thorn_(c, me, m, 1.15, None); [setattr(f, 'stunned', 70) for f in Q]; yield from claw_(c, me, m, 1.2, None, True); yield from hammer_(c, me, m, 1.2, None)
        elif level == 2: yield from claw_(c, me, m, 1.4, None, True); [setattr(f, 'way', None) for f in Q]; yield from hammer_(c, me, m, 1.4, None)
        else: yield from claw_(c, me, m, 1.45, None, True); [f.seek(40, 0, 2.4) for f in Q]; yield from claw_(c, me, m, 1.45, None, True)
        yield from me.stand_(m, 3); yield from home(c, me, m, X)
    return film(c, go())
def b_big(level):
    c, me, m, (f,) = stage_(level, [(110, 70, True)], x=50); f.speed = 1.4; f.way = lambda: (me.x + 31, 70)
    def hurt(): c.go(me.struck(-1, 12)); c.jolt = 4; c.stop = 2; splash(c, me.x + 4, me.y, 16, 180, .8, 130)
    def go():
        keys.say('it hits him once'); yield from me.stand(6); yield from me.play(Key(P(near=(7, -11), hang=G(6)), 10, how='both', ang=-104)); yield from wait(5); yield from f.strike(hurt, back=8, hold=5); f.way = None; me.calm = False; keys.say('hold light: the metal takes its hammer'); yield from learn(c, me, m, f, 'hammer'); f.way = None; f.stunned = 40; keys.say('light: now he has a hammer too'); yield from hammer_(c, me, m); f.stunned = 60; yield from me.stand_(m, 6)
        keys.say('heavy: its own hammer, on its head, huge'); f.life_ = 1; yield from hammer_(c, me, m, 1.45, 'heavy'); yield from me.stand_(m, 8); yield from home(c, me, m, 50)
    return film(c, go())
def b_fight(level):
    c, me, m, (A,) = stage_(level, [(94, 69)], x=50); big = Mob(c, 186, 70, True); big.free = True; big.speed = 1.3; big.way = lambda: (max(me.x + 52, 112), 70)
    def go():
        keys.say('it learns the claw from a crab'); yield from learn(c, me, m, A, 'claw'); yield from claw_(c, me, m); keys.say('the hammer from the big one'); keys.stick(1); d = big.x - me.x - 50
        if d > 6: yield from me.go(d, run=True)
        keys.stick(); C = Mob(c, -12, 74); C.free = True; C.seek(40, 0, 1.7); yield from learn(c, me, m, big, 'hammer'); big.stunned = 80; big.way = None; me.face('left'); keys.stick(-1); keys.say('and turns it on whoever comes from behind'); C.life_ = 1; yield from hammer_(c, me, m); keys.stick(); me.face('right'); B = Mob(c, 190, 80); B.free = True; B.speed = 1.6; B.way = lambda: (big.x - 20, 71)
        keys.say('hold heavy: both, huge, one after the other'); big.stunned = 0; keys.press('heavy', 2); m.to('home', 5, .8); UP = P(sink=-1, near=(9, -21), hang=G(-22, w=3, far=1.1)); yield from me.play(Key(UP, 6, how='both', ang=-86, lift=5))
        for q, n in enumerate(('claw', 'hammer')): keys.stage(q + 1); m.to(n, 4, .7); splash(c, me.x + me.f * 9, me.y, 40, -90, .4, 260, 5); yield from me.play(Key(UP, 4, lift=6 + q))
        keys.let('heavy'); yield from me.play(Key(P(sink=2, near=(9, -14)), 3, how='into', lift=0, ang=-60)); yield from claw_(c, me, m, 1.25, None, True); big.life_ = 1; big.stunned = 40; yield from hammer_(c, me, m, 1.25, None); yield from home(c, me, m, 50, 70, 15)
    return film(c, go())
# ---- c: The Other Side. a glass set upright in the grass; behind it he himself, turned round, does what he does
OTHER = (dict(W='s', y='e', b='u', n='w', p='w', i='e'), dict(y='W', b='y', n='b', p='y', s='W', i='y'), dict(y='s', b='o', n='p', p='n', W='W'))
def chip(lv, L, R):                                  # a piece of the glass: a sharp flat shard, lit on one half
    a0 = R.uniform(0, math.tau); C = [(math.cos(a0 + a) * L * r, math.sin(a0 + a) * L * r) for a, r in ((0, 1), (2.2 + R.uniform(-.3, .3), .5), (3.3, .75), (4.5 + R.uniform(-.3, .3), .45))]; px = {}; T = ('euw', 'Wyb', 'siw')[lv - 1]
    for x in range(-round(L) - 1, round(L) + 2):
        for y in range(-round(L) - 1, round(L) + 2):
            if all((b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0]) >= -.6 * math.dist(a, b) for a, b in zip(C, C[1:] + C[:1])): px[x, y] = T[0 if x * math.sin(a0) - y * math.cos(a0) > .8 else 1 if x + y < L * .7 else 2]
    return ink(px)
SPLIT = (((-.95, .84), (-.45, .77), (-.2, .8), (.2, .64), (.8, .56)), ((.3, .99), (.12, .87), (.3, .74), (-.12, .6), (-.05, .44)), ((.98, .82), (.5, .77), (.28, .68), (-.4, .58), (-.95, .46)))
class Glass(Act):
    """a broad leaf of the metal: drops in edge on, turns its face to us; his dark shape moves in it; every blow that cracks it is a long split through its upper half. twin: a second one at his back"""
    def __init__(s, c, x, y, twin=False):
        super().__init__(c, {}, x, y, 'right'); s.age = 0; s.cracks = []; s.gone = s.lone = s.busy = False; s.ring = 0; s.front = True; s.twin = twin; s.hurt = 0; s.H = (32, 37, 43)[c.metal.level - 1]; c.acts.insert(0, s); c.glasses = getattr(c, 'glasses', []) + [s]
    @property
    def ready(s): return not s.gone and s.age >= 9
    def ox(s): return 2 * s.x - s.c.me.x
    def of(s): return s.c.me.f if s.twin else -s.c.me.f
    def tick(s): s.age += 1; s.ring = max(0, s.ring - 1); s.hurt = max(0, s.hurt - 1)
    def crack(s):
        if len(s.cracks) < 3: s.cracks.append(s.c.t); s.ring = 6; s.c.metal.spray(s.x, s.y, s.H * .7, -90, 2, 1.5, 160)
    def half(s, r, t):
        lv = s.c.metal.level
        if lv == 1: w = prof_at(r, (0, 1.6), (.09, 2), (.22, 6.5), (.45, 9.2), (.7, 8.8), (.88, 5.4), (1, .8)); return -w + .7 * math.sin(r * 25), w + .7 * math.sin(r * 19 + 2), 4 * r ** 4
        if lv == 2: w = prof_at(r, (0, 4), (.05, 2.6), (.17, 5.5), (.4, 9.2), (.66, 9.8), (.86, 7.4), (.95, 4.6), (1, 2)); return -w + .8 * math.sin(r * 9 - t * .2), w + .8 * math.sin(r * 8 + t * .17), 0
        w = prof_at(r, (0, 1.6), (.1, 3), (.24, 7.6), (.5, 10.4), (.78, 10), (.9, 6.4), (1, 1)); return -w, w * (1 if r < .8 else .7), 0
    def image(s): m = s.c.metal; h, m.hide = m.hide, True; q = s.c.me.cell().px; m.hide = h; return q
    def draw(s, sc):
        c = s.c; lv, t, me = c.metal.level, c.t, c.me
        if s.gone: return
        n = s.age; up = max(0, (2 - n) * 9); o = max(.16, EASE['out'](min(1, (n - 3) / 6))) if n > 3 else .16; H = s.H; img = s.image() if o > .5 and not me.hidden else {}; far = abs(me.x - s.x); z_ = lerp(.86, .58, min(1, far / 50)); ofx = max(-5, min(5, (me.x - s.x) * .07)); px = {}; wob = math.sin(t * 2.3) * 1.4 if s.ring > 1 else 0
        for i in range(H + 1):
            r = i / H; a, b, sh = s.half(r, t); sh += wob * r
            for X in range(-15, 16):
                x = (X - sh) / o
                if not a <= x <= b: continue
                e = min(x - a, b - x); Y = -i
                if lv == 3 and o > .6:                 # plates: seams between them, each breathes a little
                    g = (i + X * (.5 if i % 28 < 14 else -.6)) % 15
                    if g < 1 and i > 5: px[X, Y] = 'k'; continue
                w = (i + x * 1.7 - t * (.05, .3, .1)[lv - 1]) % 19; v = img.get((round((x - ofx) / z_ * (1 if s.twin else -1)), round(-(i - H * .17) / z_)))
                if e < 1.1: q = ('s' if x < 0 else 'e', 'W', 'W' if x < 0 else 's')[lv - 1]
                elif v: q = ('w' if v in 'knbpw' else 'u', 'n' if v in 'knpw' else 'b', 'n' if v in 'knbwp' else 'p')[lv - 1]
                elif lv == 1: q = 's' if w < 3 else 'e' if w < 13 or e > 5 else 'u'
                elif lv == 2: q = 'W' if w < 11 else 'y'
                else: q = 'W' if w < 1.2 else 'oosssoooiiip'[min(11, int(r * 10 + (w > 13)))]
                if s.ring > 4 and v is None and w < 9: q = 'W'
                px[X, Y] = q
        ol = ink(px); f = {(x, y): 'g' for x in range(-13, 16) for y in range(-2, 5) if ((x - 1) / 12) ** 2 + ((y - 1) / 3) ** 2 + soft(x, y, 4) * .5 < 1.1}; f.update({(x, y): 'w' if abs(x) < 6 else 'g' for x in range(-9, 10) for y in range(-1, 3) if (x / 8) ** 2 + ((y - .5) / 1.8) ** 2 + soft(x + 9, y, 6) * .7 < 1.05}); sc.flat(Cell(f), s.x, s.y); sc.put(Cell(ol, True), s.x, s.y, lift=up, shadow=False, z=-12)
        cr = {}
        for j, t0 in enumerate(s.cracks):
            P_ = [(x * 10.5, -y * H) for x, y in SPLIT[j]]; new = t - t0; line_ = [p for a, b in zip(P_, P_[1:]) for p in [(lerp(a[0], b[0], k / 12), lerp(a[1], b[1], k / 12)) for k in range(12)]]
            for x, y in line_[:round(len(line_) * min(1, (new + 1) / 3))]:
                X, Y = round(x + wob), round(y)
                if (X, Y) in ol: cr[X, Y] = 'W' if new < 3 else 'k'; cr.setdefault((X, Y + 1), 'k' if new < 3 else 'W' if lv > 1 else 's')
        if cr: sc.put(Cell({q: v for q, v in cr.items() if q in ol}, True), s.x, s.y, shadow=False, z=5 if s.front else -11)
        if not s.ready or me.hidden or s.lone or s.busy: return
        m = c.metal; tw, m.twin = m.twin, False; px = {(x if s.twin else -x, y): OTHER[lv - 1].get(v, v) for (x, y), v in me.cell().px.items()}; m.twin = tw
        if s.hurt > 0: px = {q: 'W' if v != 'k' else 'k' for q, v in px.items()}
        sc.flat(Cell({(x, y): 'g' for x in range(-9, 10) for y in range(-2, 4) if (x / 9) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}), s.ox(), me.y); sc.put(Cell(px, True), s.ox(), me.y, lift=me.lift + me.hover, shadow=False, z=.4)
    def other(s): return Cell({(x if s.twin else -x, y): OTHER[s.c.metal.level - 1].get(v, v) for (x, y), v in s.c.me.cell().px.items()}, True)
    def fall(s, n=7, power=.5):                      # the other goes with his glass: splits run over him, then he comes apart in the same shards
        c = s.c; h, c.metal.hide = c.metal.hide, True; lumps = parts(s.other(), 9, 5); c.metal.hide = h; x, y, up, t0 = s.ox(), c.me.y, c.me.lift + c.me.hover, c.t; s.lone = True
        def d(sc, t):
            k = t - t0
            if k < n:
                for px, mx, my in lumps: q = 1 + .16 * k / n; sc.put(Cell({p: 'W' if v == 'k' and k < 2 else v for p, v in px.items()}, True), x + mx * q, y, lift=up - my * q, shadow=False, z=.4)
        c.each.append(d); R = random.Random(8); c.go(after(n, once(lambda: [c.pieces.append(Piece(px, x + mx * 1.15, y + R.uniform(-3, 3), up - my * 1.15, mx / 12 * power + R.uniform(-.2, .2), R.uniform(-.2, .3), R.uniform(0, 1) * power, spin=R.choice((-.12, .12, 0)), rest=15, bounce=0)) for px, mx, my in lumps])))
    def drop(s):                                     # the glass alone falls to pieces where it stands
        c = s.c; s.fall(); lv = c.metal.level; R = random.Random(4); t0 = c.t
        def g():
            yield from wait(5); s.gone = True; splash(c, s.x, s.y, 14, -90, .8, 240); scar(c, s.x, s.y + 2, 14)
            for i in range(7): c.pieces.append(Piece(chip(lv, R.uniform(3, 6), R), s.x + R.uniform(-7, 7), s.y + R.uniform(-3, 4), R.uniform(6, s.H - 4), R.uniform(-.9, .9), R.uniform(-.2, .3), R.uniform(0, 1), spin=R.choice((-.15, .15)), rest=15, bounce=0))
        c.go(g())
def once(fn): fn(); yield
def prof_at(r, *pts): a, b = next((p, q) for p, q in zip(pts, pts[1:]) if r <= q[0] + 1e-9); return lerp(a[1], b[1], (r - a[0]) / (b[0] - a[0]))
def standing(c): return [g for g in getattr(c, 'glasses', []) if g.ready]
def other_smear(c):                                  # what the metal does in the air it does there too
    m = c.metal; own = m.draw
    def d(sc, t):
        class Two:
            def __init__(_, g): _.g = g
            def put(_, cell, x, y, **k): sc.put(cell if _.g.twin else cell.flip(), (_.g.ox() + x - c.me.x) if _.g.twin else _.g.ox() + (c.me.x - x), y, **k)
            def flat(_, *a, **k): pass
        class Back:                                  # the blade at his back
            def put(_, cell, x, y, **k): sc.put(cell.flip(), 2 * c.me.x - x, y, **k)
            def flat(_, *a, **k): pass
        keep, m.motes = m.motes, []
        if not c.me.hidden: [own(Two(g), t) for g in standing(c) if not (g.lone or g.busy)]; own(Back(), t) if m.twin and c.me.p.far else None
        m.motes = keep
    c.each.append(d)
def both(c, me, reach, fn, dy=14, crack=True):       # his blow and the other's: who stands between is struck from two sides; that is what splits the glass
    for g in standing(c) or [None]:
        n = 0
        for f in list(c.foes):
            if f.hidden or abs(f.y - me.y) > dy: continue
            s = -me.f if g and g.twin else me.f; a = -2 <= (f.x - me.x) * s <= reach + f.w * .6; b = g and -2 <= (f.x - g.ox()) * -s <= reach + f.w * .6
            if g and g.twin and (f.x - me.x) * s < 0 or a is False and not b: continue
            fn(f, a, bool(b), s); n += bool(a and b)
        if n and crack: g.crack()
def pinch(c, f, a, b, me, push=2.2, up=.8, size=.8, s=1):
    d = s if a else -s; bite(c, f, 0 if a and b else d * push, up, size * (.7 if a and b else .8), dmg=2 if a and b else 1, wide=70, stun=22, way=180 if d > 0 else 0)
    if a and b: splash(c, f.x + 5 * s, f.y, f.high, 0 if s > 0 else 180, size * .7, 70); c.go(thin(f))
def thin(f):
    for q in (1.3, 1.35, 1.2, 1.08, 1): f.sq = q if not f.big else 1 + (q - 1) * .4; yield
def set_glass(c, me, m, far, key='heavy', two=False):  # heavy: one leaf lets itself drop off his fingers ahead of him, stands edge on, turns its face to us
    keys.tap(key) if key else None; m.to('blade', 6, .9); yield from me.play(Key(P(sink=0, near=(11, -18), hang=G(-12)), 7, how='both', ang=-86, lift=2)); g = Glass(c, me.x + me.f * far, me.y); h = [g]; m.to('home', 3, .45); c.each.append(lead(c, me, g))
    if two: h.append(Glass(c, me.x - me.f * far, me.y, True))
    yield from me.play(Key(P(sink=2, lean=.1, near=(13, -8), hang=G(26, far=1.1)), 3, 0, 'into', ang=-20, lift=0))
    for q in h: scar(c, q.x, q.y + 2, 14, me.f); c.thud(q.x, q.y, .6); splash(c, q.x, q.y, 4, -90, .5, 170)
    for f in c.foes:
        for q in h:
            if abs(f.x - q.x) < 13 and abs(f.y - q.y) < 12: bite(c, f, 3.2 if f.x > q.x else -3.2, 1.6, .8)
    m.to('home' if not two else 'one', 8, .7 if two else 1.0); yield from me.play(Key(P(sink=0, near=(10, -13), hang=G(-8)), 5, how='both', ang=-50)); yield from me.play(Key(me.rest, 4, how='both', ang=me.restang)); return g
def lead(c, me, g):                                  # the leaf's way from his fingers to the turf
    t0 = c.t; lv = c.metal.level; x0, h0 = me.x + me.f * 13, 34
    def d(sc, t):
        k = t - t0
        if k > 4: return
        px = {}; T = ('eu', 'Wy', 'so')[lv - 1]
        for i in range(24):
            q = i / 24
            if q > (k + 1) / 3 or q < (k - 1) / 4: continue
            x, y = lerp(x0, g.x, q) - g.x, -lerp(h0 + 12 * math.sin(q * math.pi), g.H * .5, q); w = 1 + 2 * q
            for j in range(-round(w), round(w) + 1): px[round(x), round(y) + j] = T[j > 0]; px[round(x) + 1, round(y) + j] = T[j > 0]
        if px: sc.put(Cell(ink(px), True), g.x, g.y, shadow=False, z=3)
    return d
BACK_ = dict(cut=((-7, -9), (-12, -14)), over=((-3, -20), (-13, -9)), thrust=((-2, -12), (-14, -11)))
def c_cut(c, me, m, i=0, key='light', on=None):
    fn = on or (lambda: both(c, me, 14 + m.len(), lambda f, a, b, s: pinch(c, f, a, b, me, s=s))); tw = lambda n: dict(far=BACK_[n][0]) if m.twin else {}; th = lambda n: dict(far=BACK_[n][1]) if m.twin else {}
    sz = .7 if m.twin else None
    if i == 0: yield from blow(me, m, 'blade', 62, -50, P(sink=2, near=(3, -6), hang=G(2), **tw('cut')), P(lean=.1, near=(12, -14), hang=G(28), **th('cut')), (6, 3, 4, 0), 1, fn, back=-2, key=key, big=sz)
    elif i == 1: yield from blow(me, m, 'blade', -122, 24, P(sink=-1, lean=-.15, near=(-2, -21), hang=G(-14), **tw('over')), P(sink=2, lean=.26, near=(13, -9), feet=((-7, 0), (5, 0)), hang=G(36), **th('over')), (6, 3, 4, 0), 1, fn, back=-2, key=key, big=sz)
    else: yield from blow(me, m, 'needle', 2, 0, P(sink=2, lean=-.2, near=(-7, -12), hang=G(-14), **tw('thrust')), P(sink=1, lean=.3, near=(15, -11), feet=((-8, 0), (5, 0)), hang=G(38, far=1.15), **th('thrust')), (6, 2, 5, 0), 2, fn, back=-3, key=key, big=sz and .56)
def skewer(c, me, m):                                # level 2, the third light: his needle and the other's go through one foe, lift it, pull it apart
    got = []
    for f in c.foes: f.hits = 0
    def on(): both(c, me, 14 + m.len(), lambda f, a, b, s: (pinch(c, f, a, b, me, 0, 0, .6, s), got.append(f) if a and b and not f.big else None))
    yield from c_cut(c, me, m, 2, on=on)
    if not got: return
    f = min(got, key=lambda f: abs(f.x - standing(c)[0].x)); f.grip = True; standing(c)[0].front = False; c.go(after(24, once(lambda: [setattr(g, 'front', True) for g in c.glasses]))); R = P(sink=0, lean=.1, near=(13, -14), feet=((-6, 0), (5, 0)), hang=G(30, far=1.15)); x = f.x
    for i in range(8): f.lift = 15 * EASE['both']((i + 1) / 8); f.stunned = 9; f.x = x + (i % 2) * 1; me.p = me.p.mix(R, .3); me.ang = -14 * (i + 1) / 8; yield
    me.smearing = True; halves(c, f, .4, .9, 8, 'W', 10, off=-10); splash(c, f.x, f.y, 24, -90, 1.0, 280); c.jolt = 3; c.stop = 2; m.to('blade', 2)
    for i in range(3): me.ang = -14 + 20 * (i + 1); me.p = me.p.mix(P(sink=2, lean=-.08, near=(6, -9), hang=G(-6)), .5); yield
    me.smearing = False; yield from me.play(Key(P(sink=1, near=(9, -10), hang=G(6)), 5, how='both', ang=-30))
SHAPES['horns'] = shp((19, 7, -64, 0, prof((0, 1.6, 1.6), (.4, 2.4, 2.2), (.8, 1.4, 1.3), (1, .2, .2))), (13, -5, 62, 0, prof((0, 1.6, 1.6), (.4, 2, 2.2), (.8, 1.2, 1.3), (1, .2, .2))))
HOLD = P(sink=1, lean=.08, near=(12, -11), hang=G(10))
def press(c, me, m, g, gap=22, key='light'):         # light held: the metal bends into a wide crescent before him; he walks to the glass, the other comes to meet him, foes are caught between
    keys.press(key); m.to('horns', 5); yield from me.play(Key(HOLD, 6, ang=0)); keys.stick(me.f); w = 25; n = 0
    for _ in me.go((abs(g.x - me.x) - gap) * me.f, speed=1.5, hold=dict(near=(12, -11)), ang=0):
        n += 1; shove(c, me, g, w)
        if n % 8 == 0: both(c, me, w + 4, lambda f, a, b, s: pinch(c, f, a, b, me, .3, 0, .6, s), crack=False)
        yield
    keys.let(key); keys.stick()
def shove(c, me, g, w):
    for f in c.foes:
        if f.hidden or f.big or abs(f.y - me.y) > 14: continue
        for x, d in ((me.x, me.f), (g.ox(), -me.f)):
            q = (f.x - x) * d
            if 0 < q < w: f.x += min(3, w - q) * d; f.stunned = max(f.stunned, 5); f.rock = .2 * d
        f.x += (g.x - f.x) * .1
def draw_in(c, me, m, to=25):                        # level 3, light held: he stands still and draws both glasses in, the two others come with them
    keys.press('light'); m.to('horns', 5, .62); yield from me.play(Key(P(sink=1, near=(12, -12), far=(-12, -12), hang=G(-10, w=3)), 6, how='both', ang=0, lift=2)); G_ = standing(c); far = abs(G_[0].x - me.x); n = 15
    for i in range(n):
        q = lerp(far, to, EASE['both']((i + 1) / n)); me.tremble = 0
        for g in G_:
            s = -1 if g.twin else 1; g.x = me.x + s * q
            if i % 3 == 0: scar(c, g.x + s * 5, g.y + 2, 8, s, 26); c.dust(g.x, g.y, 3, -s)
            for f in c.foes:
                if not f.hidden and (f.x - me.x) * s > 0: f.x += (me.x + s * (q + 1) - f.x) * .3; f.stunned = 6; f.rock = -.2 * s; f.shake = i > 8
        if i in (9, 14): both(c, me, 34, lambda f, a, b, s: pinch(c, f, a, b, me, 0, 0, .6, s), crack=False)
        yield
    [setattr(f, 'shake', 0) for f in c.foes]; keys.let('light')
def pour(c, me, m, g, n=8):                          # both run into the glass and out on the far side: two long bodies, head first, that cross in it
    x0, x1 = me.x, g.ox(); t0 = c.t; lv = m.level; T = OTHER[lv - 1]; own = ('pnbybs', 'pnbyns', 'pnnbns')[lv - 1]; y0 = me.y; m.hide = True; q0 = me.cell().px; heads = [{(x, y + 20): v for (x, y), v in q0.items() if y < -13}, {(-x, y + 20): T.get(v, v) for (x, y), v in q0.items() if y < -13}]; IN = {**{v: 'n' for v in 'knpwb'}, **{v: 'b' for v in 'yWsieou'}} if lv < 3 else {**{v: 'n' for v in 'knpwb'}, **{v: 'p' for v in 'yWsieou'}}
    def d(sc, t):
        k = t - t0
        if k >= n: return
        if k == n - 1:                               # drawn up again out of it, broad and low
            for a, px, sg in ((x1, q0, -1), (x0, {q: T.get(v, v) for q, v in q0.items()}, 1)): sc.put(Cell(squash(Cell({(x * sg, y): v for (x, y), v in px.items()}, True), 1.3, .72).px, True), a, y0, shadow=False, z=3)
            return
        q_ = (k + 1) / n; head, tail = EASE['both'](min(1, q_ * 1.1)), max(0, (q_ - .3) / .7) ** 1.6 * .78; fat, end = max(0, 1 - k / 3), max(0, (k - n + 3) / 3)
        for who, (a, b) in enumerate(((x0, x1), (x1, x0))):
            px = {}; N = 110; tall = lambda u: lerp(24, 11, EASE['both'](u)) if who == 0 else lerp(11, 24, EASE['both'](u)); w_ = lambda u: 2.4 * math.sin(u * 11 + who * 3 + k * .5)
            for i in range(N + 1):
                q = i / N; u = lerp(tail, head, q); x = lerp(a, b, u); h = lerp(tall(u) + w_(u), 13, max(fat * (1 - q), end * q)); w = max(5.6 * math.sin(math.pi * (.1 + .8 * q ** .8)), 11 * fat * (1 - q) ** 2, 11 * end * q ** 3); j = -w
                while j <= w:
                    X, Y = round(x - g.x), round(-h + j)
                    if q > .35 or soft(X, Y, 5) < .25 + q * 2.2: v = own[min(5, int((j + w) / (2 * w + .01) * 6))]; px[X, Y] = T.get(v, v) if who else v
                    j += .5
            px = ink(px); hx, hy = round(lerp(a, b, head) - g.x), round(-tall(head) - w_(head)); s_ = (1 if b > a else -1) * me.f * (1 if who == 0 else -1)
            if end < .7: px.update({(hx + x * s_, hy + y): v for (x, y), v in heads[who].items()})
            sc.put(Cell({(x, y): IN.get(v, v) if abs(x) < 8 and -g.H * .85 < y < -g.H * .2 else v for (x, y), v in px.items() if y < 3}, True), g.x, y0, shadow=False, z=3 + who * .1)
    c.each.append(d)
def trade(c, me, m, g, key='heavy'):                 # heavy on a standing glass: he is over there now, and the other stands where he stood
    keys.tap(key) if key else None; yield from me.play(Key(P(sink=2, lean=.24, near=(13, -13), far=(11, -10), hang=G(-16, w=3)), 4, 2, 'both', ang=-30)); pour(c, me, m, g); x = g.ox(); f = me.f; me.hidden = True; g.busy = True; m.hide = True; me.solid = False
    for i in range(8):
        if i in (2, 5): g.ring = 6; splash(c, g.x, g.y, 17, 0 if i == 2 else 180, .6, 100)
        yield
    me.x = me.lastx = x; me.dir = 'left' if f > 0 else 'right'; m.way.clear(); me.hidden = g.busy = m.hide = False; me.solid = True; me.p = P(sink=4, lean=-.1, near=(9, -8), feet=((-6, 0), (6, 0)), hang=G(44, far=1.2)); me.ang = -40; m.to('one' if m.level == 3 else 'home', 5, 1.0); m.still = True; m.big = .3; c.dust(me.x, me.y, 6, -me.f); c.dust(g.ox(), me.y, 6, me.f)
def tears(c, g, n):                                  # the glass goes: large shards to both sides, clear of the two, flat on the grass, soon gone
    lv = c.metal.level; R = random.Random(3 + n)
    for i in range(4 + n // 2):
        s = 1 if i % 2 else -1; c.pieces.append(Piece(chip(lv, R.uniform(5, 7 + n), R), g.x + s * R.uniform(2, 8), g.y + R.uniform(-5, 7), R.uniform(8, g.H), s * R.uniform(.5, 1.3) * (1 if s * (g.x - c.me.x) > 0 else .5), (-1) ** (i // 2) * R.uniform(.5, .9), R.uniform(.3, 1.6), spin=R.choice((-.2, .2, .15)), rest=15, bounce=0))
def clap(c, me, m, g, stages):                       # heavy held: the two reach through and clap the glass between them
    keys.press('heavy', stages); m.to('three' if m.level == 3 else 'claw', 8, 1.0); W_ = P(sink=2, lean=-.12, near=(8, -15), hang=G(-24, w=3, far=1.1)) if m.level == 3 else P(sink=2, lean=-.2, near=(4, -15), hang=G(-24, w=3, far=1.1))
    up = -66 if m.level == 3 else -34; m.b1 = .86 if m.level == 3 else 1; yield from me.play(Key(W_, 8, -max(0, 42 - abs(g.x - me.x)), how='both', ang=up)); g.ring = 7
    for q in range(stages): keys.stage(q + 1); g.crack(); m.open = 8 * (q + 1); yield from me.play(Key(W_, 7, -2 if q else 0)); me.tremble = q == stages - 1
    keys.let('heavy'); me.tremble = 0; m.open = 0; d = max(3, abs(g.x - me.x) - 22 - m.len() * .55); yield from me.play(Key(P(sink=1, lean=.32, near=(15, -12), feet=((-8, 0), (5, 0)), hang=G(40, far=1.2)), max(3, round(d / 7)), d, 'line', ang=-4, smear=True)); lv = m.level; n = len(g.cracks); g.fall(3, 1.6); g.gone = True; c.jolt = 6; c.stop = 3; c.flash = 1 if lv == 3 else 0; r = 24 + 8 * n
    burst_(c, g, n); tears(c, g, n)
    for f in list(c.foes):
        if not f.hidden and abs(f.x - g.x) < r and abs(f.y - g.y) < 20: bite(c, f, (3.4 if f.x > g.x else -3.4), 2.4, .8, stun=30, dmg=2 + n, star=False, spin=10)
    scar(c, g.x, g.y + 3, 22, 1); scar(c, g.x + 18, g.y - 3, 10, 1); scar(c, g.x - 17, g.y + 5, 10, -1); yield from me.play(Key(P(sink=2, lean=.16, near=(13, -11), feet=((-8, 0), (5, 0)), hang=G(52, far=1.25)), 9, -2)); m.to('home', 8, 1.0); yield from me.settle(8)
def burst_(c, g, n):                                 # the burst itself: a torn star of the glass, long to both sides, gone in 8 frames, behind who is struck
    t0 = c.t; lv = c.metal.level; R = random.Random(n); T = [(a + R.uniform(-7, 7), l * (22 + 6 * n) * R.uniform(.85, 1.1)) for a, l in ((-168, 1), (-140, .8), (-112, .75), (-84, .9), (-60, .7), (-34, .85), (-10, 1), (14, .7), (164, .7))]
    def d(sc, t):
        k = (t - t0) / 8
        if k > 1: return
        px = {}
        for a, l in T:
            b = math.radians(a) + .5 * math.sin(a); o, e = l * k ** 1.2 * .85, l * (1 - (1 - k) ** 3) + 3; w = 4.2 * (1 - k * .8); r = o
            while r <= e:
                q = (r - o) / max(1, e - o); h = w * (1 - q) + .4; j = -h
                b2 = b - .45 * math.sin(a) * q
                while j <= h: px[round(math.cos(b2) * r - math.sin(b2) * j), round(math.sin(b2) * r + math.cos(b2) * j)] = ('W' if q < .4 and k < .3 else 'seu'[min(2, int(q * 1.5 + k * 2))]) if lv == 1 else ('W' if j < h * .3 else 'yb'[k > .5]) if lv == 2 else 'Wsoip'[min(4, int(q * 2.4 + k * 3))]; j += .5
                r += .5
        sc.put(Cell(ink(px), True), g.x, g.y, lift=16, shadow=False, z=-11)
    c.each.append(d)
def c_stage(level, foes, **k): c, me, m, F = stage_(level, foes, x=k.pop('x', 46), **k); other_smear(c); return c, me, m, F
def at(c, x, dy=0): return lambda: (x, c.me.y + dy)
D_ = (40, 44, 48)                                    # how far ahead of him the glass stands: where the two blades meet
def c_light(level):
    lv = level - 1; X = 46 if level < 3 else 88; D = D_[lv] if level < 3 else 33; c, me, m, F = c_stage(level, [[(124, 71), (110, 92)], [(126, 71), (108, 92)], [(118, 42), (58, 92)]][lv], x=X); gx = X + D
    if level < 3: F[0].way = at(c, gx + 2); F[0].speed = 1.1; F[1].way = at(c, gx + 18, 9); F[1].speed = .5
    else: [setattr(f, 'way', None) for f in F]; F[0].speed = F[1].speed = 1.5; [setattr(f, 'life_', 9) for f in F]
    def go():
        x0 = me.x; yield from me.stand(4); keys.say('a glass in the grass: behind it he stands again' if level < 3 else 'a glass ahead, one behind: three of him'); m.twin = level == 3; m.still = level == 3; g = yield from set_glass(c, me, m, D, two=level == 3); F[0].way = at(c, gx + 1); F[1].way = at(c, X - D - 1) if level == 3 else F[1].way; yield from me.stand(3 if level < 3 else 9)
        keys.say(('light: he cuts, the other cuts', 'light: he cuts, the other cuts', 'light: he strikes ahead and behind at once')[lv]); yield from c_cut(c, me, m, 0); yield from me.stand_(m, 5); yield from c_cut(c, me, m, 1); yield from me.stand_(m, 5)
        if level == 2: keys.say('third: both needles through one, then apart'); yield from skewer(c, me, m); yield from me.stand_(m, 4)
        if level == 3:
            yield from c_cut(c, me, m, 2); yield from me.stand_(m, 4); keys.say('hold light: he draws both glasses in'); yield from draw_in(c, me, m); [setattr(f, 'life_', 1) for f in F]; keys.say('and all three cut'); yield from c_cut(c, me, m, 1, None)
        else: keys.say('hold light: he walks in, the other meets him'); F[1].way = at(c, gx - 3, 4); yield from press(c, me, m, g, 26 if level == 1 else 30); F[1].life_ = 1; F[1].stunned = 12; yield from c_cut(c, me, m, 1, None)
        yield from me.stand_(m, 5); m.to('home' if level < 3 else 'one', 8, 1.0); keys.say('the glass falls, and the other with it'); [q.drop() for q in c.glasses]; m.twin = False; yield from me.settle(8); yield from me.stand(8); yield from home(c, me, m, x0)
    return film(c, go())
def crab_blow(c, f, me, g):                          # a small one's leap at him; whoever stands there takes it
    def on():
        g.hurt = 3; g.crack(); splash(c, g.ox() + g.of() * 6, me.y, 13, 0 if g.of() > 0 else 180, .7, 150); c.jolt = 3
    return f.strike(on, back=16, hold=5)
def shard_cuts(c, me, m, spots):                     # level 3: three shards of it stand in the grass, he is in each, and each cuts once more
    t0 = c.t; lv = m.level; R = random.Random(2)
    def d(sc, t):
        k = t - t0
        for i, (x, y, f, foe) in enumerate(spots):
            q = k - i * 4
            if q < 0 or q > 30: continue
            H = 19; h = H * min(1, (q + 1) / 3) if q < 24 else H * (30 - q) / 6; px = {}
            for r in range(round(h)):
                w = 5.5 * (1 - abs(r / H - .4) * 1.1); lean_ = f * r * .22
                for X in range(-7, 12):
                    e = X - lean_
                    if abs(e) <= w: px[X, -r] = 's' if w - abs(e) < 1.1 and e < 0 else 'n' if abs(e + .5 * math.sin(q * .5)) < 2.2 - abs(r - 9) * .12 and 3 < r < 15 else 'ooiipp'[min(5, r // 3)]
            sc.flat(Cell({(a, b): 'w' if abs(a) < 4 else 'g' for a in range(-7, 8) for b in range(-1, 3) if (a / 6) ** 2 + (b / 1.6) ** 2 + soft(a, b, i) * .6 < 1.1}), x, y); sc.put(Cell(ink(px), True), x, y, shadow=False, z=-1) if px else None
            if 9 <= q < 14:                          # the blade out of it
                a = {}; v = q - 9
                for j in range(40):
                    u = j / 39
                    if u < (v - 1) / 4 or u > (v + 1.4) / 2.4: continue
                    an = math.radians(lerp(-120, 20, u)); w = 3 * math.sin(math.pi * min(1, u + .08)); r = 16
                    while r < 16 + w + 1: a[round(math.cos(an) * r * f + f * 3), round(math.sin(an) * r * .8) - 9] = 'W' if v < 2 else 'so'[r > 17]; r += .5
                if a: sc.put(Cell(ink(a), True), x, y, shadow=False, z=4)
    c.each.append(d)
    for i in range(3 * 4 + 12):
        for j, (x, y, f, foe) in enumerate(spots):
            if i == j * 4 + 1: scar(c, x, y + 2, 9, f, 26)
            if i == j * 4 + 11 and foe and not foe.hidden: foe.life_ = 1; bite(c, foe, 2.2 * f, 1.5, .9)
        yield
def c_heavy(level):
    lv = level - 1; D = D_[lv]; X = 46; gx = X + D; c, me, m, F = c_stage(level, [[(128, 71), (150, 80)], [(128, 71), (-14, 80)], [(130, 71), (152, 82), (-14, 80)]][lv], x=X); F[0].way = at(c, gx + 2); F[0].speed = 1.1; F[1].way = at(c, gx + 18, 9); F[1].speed = .6; F[0].life_ = 9
    if level > 1: F[-1].free = True; F[-1].way = None; F[-1].speed = 1.5
    def go():
        A = F[0]; yield from me.stand(4); keys.say('heavy: a leaf of it stands up as a glass'); g = yield from set_glass(c, me, m, D); yield from me.stand(3); keys.say('struck from both sides: the glass splits'); yield from c_cut(c, me, m, 0); yield from me.stand_(m, 4)
        if level == 2:
            A.way = at(c, X + 25); A.stunned = 0; A.speed = 1.4; yield from me.stand(9); keys.say('heavy: they trade, the other takes the blow'); A.way = None; A.dir = 'left'; c.go(crab_blow(c, A, me, g)); yield from wait(5); yield from trade(c, me, m, g); yield from me.stand_(m, 5); A.way = None; F[1].way = at(c, gx - 16, 9); yield from c_cut(c, me, m, 1); yield from me.stand_(m, 3)
        else: yield from c_cut(c, me, m, 1); yield from me.stand_(m, 4)
        keys.say(('hold heavy: they clap it and it bursts', 'hold heavy: more splits, a greater burst', 'hold heavy: three splits, the greatest burst')[lv]); F[1].speed = 1.6; F[1].way = at(c, gx + (17 if level != 2 else -16), 9); [setattr(f, 'life_', 1) for f in F[:2]]
        if level == 3: c.go(after(34, once(lambda: setattr(F[2], 'way', at(c, 22, 10)))))
        yield from clap(c, me, m, g, level)
        if level == 3: late = Mob(c, 190, 66); late.free = True; late.way = at(c, 146, -3); late.speed = 1.5; keys.say('he is in every shard: each cuts once more'); yield from shard_cuts(c, me, m, [(42, 84, -1, F[2]), (112, 82, 1, None), (128, 68, 1, late)])
        yield from me.stand(4); yield from home(c, me, m, X)
    return film(c, go())
def echo(c, g, f):                                   # its own blow comes back at it out of the glass
    t0 = c.t; T = OTHER[c.metal.level - 1]; T = {**T, 'o': 'y', 'r': 'b', 's': 'W', 'u': 'y', 'w': 'b'} if c.metal.level == 2 else {**T, 'o': 'i', 'r': 'p', 'u': 'p'}
    def d(sc, t):
        k = (t - t0) / 13
        if k > 1: return
        q = f.cell(); px = {(-x, y): T.get(v, v) for (x, y), v in q.px.items() if k < .6 or soft(x, y, 3) > (k - .6) * 2.4}; side = 1 if f.x > g.x else -1; sc.put(Cell(px, True), g.x + side * lerp(-4, 9, EASE['out'](min(1, k * 2.5))), f.y + 1, shadow=False, z=2)
    c.each.append(d)
def answer(c, g, f, me): g.crack(); echo(c, g, f); f.act_ = None; f.stunned = 34; bite(c, f, (3 if f.x > g.x else -3) * 2, 0, 1.0, stun=34, wide=120, jolt=4)
def c_big(level):
    D = 55; c, me, m, (f,) = c_stage(level, [(150, 70, True)], x=40); f.way = None
    def go():
        yield from me.stand(5); keys.say('heavy: the glass stands between him and it'); g = yield from set_glass(c, me, m, D); f.speed = 1.2; f.way = (g.x + 22, 71); yield from me.stand(10); keys.say('it strikes the glass: its own blow comes back')
        for i in range(2):
            yield from f.strike(lambda: answer(c, g, f, me), back=9, hold=2); f.way = (g.x + 22, 71)
            if i == 0: keys.say('light: the other cuts it in the back'); yield from c_cut(c, me, m, 0); yield from me.play(Key(me.rest, 5, how='both', ang=me.restang)); me.calm = True; keys.say('again: its own blow comes back')
        f.way = None; f.stunned = 60; keys.say('hold heavy: they clap it, all of it bursts'); f.life_ = 1; yield from clap(c, me, m, g, 2); yield from me.stand(8); yield from home(c, me, m, 40)
    return film(c, go())
def c_fight(level):
    D = 44; X = 46; c, me, m, (A, B) = c_stage(level, [(128, 71), (150, 81)], x=X); gx = X + D; A.way = at(c, gx + 2); A.speed = 1.2; B.way = at(c, gx + 19, 9); B.speed = .7; big = Mob(c, -30, 74, True); big.free = True; big.way = None; big.life_ = 2
    def go():
        yield from me.stand(4); keys.say('who stands between them is struck twice'); g = yield from set_glass(c, me, m, D); yield from me.stand(2); yield from c_cut(c, me, m, 0); A.life_ = 1; yield from c_cut(c, me, m, 1); keys.say('hold light: they close in on the next one'); B.speed = 1.6; B.way = at(c, gx + 1, 3); big.way = lambda: (me.x - 25, 74); big.speed = 2.1; yield from press(c, me, m, g, 32); B.life_ = 1; yield from c_cut(c, me, m, 2, None)
        yield from trade_fight(c, me, m, g, big)
        yield from me.stand(2); keys.stick(-1); yield from me.dash(-58); keys.stick(); yield from home(c, me, m, X)
    return film(c, go())
def trade_fight(c, me, m, g, big):
    yield from me.play(Key(P(sink=1, near=(10, -10), hang=G(6)), 5, how='both', ang=-40)); big.way = at(c, g.x - 13, 3); big.x = min(big.x, me.x - 25); big.dir = 'right'; c.go(crab_blow(c, big, me, g)); big.speed = 1.3; keys.say('heavy: they trade, the other takes the blow'); yield from wait(5); yield from trade(c, me, m, g); yield from me.stand_(m, 12); keys.say('hold heavy: they clap it over the big one'); yield from clap(c, me, m, g, 3)
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight, c_light=c_light, c_heavy=c_heavy, c_big=c_big, c_fight=c_fight); LEVELS = {'a_big': (2,), 'a_fight': (3,), 'b_big': (2,), 'b_fight': (3,), 'c_big': (2,), 'c_fight': (3,)}
