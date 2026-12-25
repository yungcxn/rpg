# lastone.py: the release of the Lure's coat, The Last One. let go, the skins run up him into one lamp over his hand, a sun; he goes dark and heaves it out where the stick
# says; every foe in its light walks to it; it is tugged under like a float; the greatest of the beast comes up with it in its throat.
# 1 clear water: it takes the bait 2 gold: the sun bursts in its throat, fire out of both gills 3 the deep: the light of the land goes out, veins of it run under the grass, no foe is too big
import moves, keys
from lure3 import *
STEP = dict(zip('.kwnrugolspbiyeW', '.kknwwnugonnpnub')); STEP['b'] = 'n'
ONCE = dict(zip('.kwnrugolspbiyeW', '.kknwwnugonnpbuy'))
SUNR = (8.5, 9.5, 11); SIZE = (1.5, 1.4, 1.25); CALLS = (72, 200, 400)
CROUCH = P(sink=5, lean=.16, head=(1, 3), tilt=8, near=(5, -8), far=(8, -7), feet=((-7, 0), (6, 0)))
RAISE = P(sink=0, lean=-.08, head=(-1, 0), tilt=-12, near=(4, -29), far=(8, -26), feet=((-6, 0), (5, 0)))
BEAR = P(sink=4, lean=-.14, head=(-1, 2), tilt=-10, near=(3, -27), far=(8, -24), feet=((-8, 0), (7, 0)))
WIND = P(sink=5, lean=-.42, head=(-3, 1), tilt=-14, near=(-8, -23), far=(1, -27), feet=((-9, 0), (6, -1)))
HEAVE = P(sink=4, lean=.46, head=(4, 2), tilt=12, near=(16, -9), far=(15, -14), feet=((-10, 0), (9, 0)))
ANGLE = P(sink=5, lean=.24, head=(3, 1), tilt=5, near=(15, -8), far=(4, -5), feet=((-8, 0), (7, 0)))
TUGGED = P(sink=6, lean=.44, head=(5, 3), tilt=12, near=(18, -3), far=(6, -4), feet=((-10, 0), (8, 0)))
HOOKED = P(sink=3, lean=-.36, head=(-3, 0), tilt=-12, near=(3, -27), far=(9, -22), feet=((-5, 0), (9, 0)))
FIST = P(sink=4, lean=.1, head=(1, 2), tilt=4, near=(9, -14), far=(11, -12), feet=((-7, 0), (6, 0)))
NOISE = {(x, y): soft(x * .45, y * .8, 11) - .5 for x in range(400) for y in range(110)}
# the light of the land: one torn pool of it is left, round the sun; r its reach, deep how many steps the rest goes down
def gloom(c):
    g = c.gl = dict(x=88, y=70, r=300., deep=0); sc = c.sc; at = stage.BACK; D1 = {RGB[k]: RGB[v] for k, v in ONCE.items() if k != '.'}; RGB_ = RGB; day = sc.ground
    def close():
        if sc.now is None: return
        if g['deep'] == 0 or g['r'] > 290: sc.ground = day; return type(sc)._close(sc)
        r, deep, gx, gy = max(.1, g['r']), g['deep'], g['x'], g['y']; o = c.t // 3; W_ = .5
        lvl = {(x, y): 0 if (d := math.hypot(x - gx, (y - gy) * 1.7) / r + NOISE[x + o, y] * (.34 if r > 12 else 0)) < 1 else 1 if d < 1 + W_ or deep < 2 else 2 for x in range(sc.w) for y in range(sc.h)}
        im = day.copy(); p = im.load()
        for q, n in lvl.items():
            for _ in range(n): p[q] = D1[p[q]]
        sc.ground = im.copy()                        # a jolt shows the land as dark as it is
        def lay(cell, x, y):
            for (dx, dy), v in cell.px.items():
                q = x + dx, y + dy; n = lvl.get(q)
                if n is None: continue
                if not cell.glow:
                    for _ in range(n): v = ONCE[v]
                p[q] = RGB_[v]
        for cell, x, y in sc.now['flat']: lay(cell, x, y)
        for _, _, cell, x, y, lift, _ in sorted(sc.now['fig'], key=lambda t: t[:2]): lay(cell, x, y - lift)
        for cell, x, y in sc.now['over']: lay(cell, x, y)
        sc.frames.append(im); sc.now = None
    sc._close = close; return g
def reach(c, r, n, how='both'):
    g = c.gl; a = g['r']
    for i in range(n): g['r'] = lerp(a, r, EASE[how]((i + 1) / n)); yield
# the sun: his own lamp swollen, the slit of its eye in it. 1 a drop, water runs off it 2 petals of fire 3 black arms with gold ends
def corona(l, r, t, k=1.0, fall=0.0):
    px = {}
    if l == 1:
        for j in range(6):
            a = j / 6 * 6.28 + .5 + .1 * math.sin(t * .2 + j); n = r * (.42 + .2 * math.sin(t * .33 + j * 2)) * k; x, y = math.cos(a) * r * .9, math.sin(a) * r * .9
            for i in range(round(n * 2)): m = i / max(1, n * 2); w = 2.4 * (1 - m); [px.__setitem__((round(x + math.cos(a) * i / 2 + u), round(y + math.sin(a) * i / 2 + 3 * m * m)), 'y' if m < .5 else 'W') for u in (range(-round(w), round(w) + 1))]
    elif l == 2:                                   # it burns: all its flames are drawn up and back, the highest over its crown
        for j in sorted(range(9), key=lambda j: abs(j - 4) % 2):
            v = (j - 4) / 4; a = -1.57 + v * 2.2; n = r * (1.75 - 1.05 * abs(v) + .4 * math.sin(t * .55 + j * 2.4)) * k * (1 if j % 2 == 0 else .7); x, y = math.cos(a) * r * .72, math.sin(a) * r * .72; W = r * .44
            for i in range(round(n * 2)):
                m = i / max(1, n * 2); b = a + (-1.57 - a) * min(1, m * 1.5 + .2) + .5 * math.sin(m * 5 - t * .5 + j); x += math.cos(b) * .5; y += math.sin(b) * .5; w = W * (1 - m) ** .8
                for u in range(-math.ceil(w), math.ceil(w) + 1):
                    if abs(u) <= w: q = round(x + u), round(y); c_ = 's' if m < .42 and abs(u) < w * .6 else 'o' if m < .75 else 'r'; px[q] = c_ if px.get(q) != 's' else 's'
    else:
        for j in range(11):
            a = j / 11 * 6.28 + .2 + .16 * math.sin(t * .11 + j * 1.9); n = r * ((1.3, .85)[j % 2] + .28 * math.sin(t * .23 + j * 2.4)) * k; x, y = math.cos(a) * r * .8, math.sin(a) * r * .8; s_ = 1 if j % 2 else -1
            for i in range(round(n * 2)):
                m = i / max(1, n * 2); b = a + s_ * 1.3 * m * m + .3 * math.sin(m * 5 - t * .3 + j); x += math.cos(b) * .5; y += math.sin(b) * .5; w = max(.6, r * .23 * (1 - m) ** .7)
                for u in range(-math.ceil(w), math.ceil(w) + 1):
                    for v in range(-math.ceil(w), math.ceil(w) + 1):
                        if math.hypot(u, v) <= w: px[round(x + u), round(y + v)] = 's' if m > .72 else 'b' if m < .5 and math.hypot(u + 1, v + 1) < w * .5 else 'k'
    return px
def sun(l, r, t, k=1.0, look=0.0, sy=1.0, slit=1.0):
    A, B, C, D = INKS[l]; px = rim(corona(l, r, t, k), EDGE[l]) if k > 0 else {}; R = math.ceil(r + 2); ry = r * sy; rx = r / sy ** .5
    for x in range(-R - 2, R + 3):
        for y in range(-R - 3, R + 4):
            h = math.hypot(x / rx, y / ry); e = 1 + .07 * math.sin(math.atan2(y, x) * 3 + t * .25)
            if h > e: continue
            lens = abs(x - look * r * .3) < r * .2 * slit * (1 - (y / (ry * .72)) ** 2) if abs(y) < ry * .72 else False; m = h + .25 * ((x + y) / r)
            if l == 3:
                g = math.atan2(y, x - look * r * .3); fib = noise2(round(g * 7), 3, 1); u = abs(x - look * r * .3) / r; px[x, y] = 'k' if h > e - 1.15 / r or lens else 'k' if h > .84 and fib < .35 else 'o' if h > .8 else 'W' if m < .42 or h < .5 else 'o' if fib > .66 and h > .58 else 's'
                continue
            if l == 2: fib = noise2(round(math.atan2(y, x - look * r * .3) * 6), t // 5, 2); px[x, y] = 'k' if h > e - 1 / r or lens else 'W' if h < .46 + .12 * fib else 's' if h < .7 + .16 * fib else 'o' if h < .9 else 'r'; continue
            px[x, y] = 'k' if h > e - 1.15 / r or lens else 'W' if math.hypot(x + r * .42, y + r * .45) < r * .24 or h < .4 and abs(x) < r * .45 else 'b' if m > .82 or h > .66 and x + y > 0 else 'y'
    return px
class Sun:
    """on: drawn; x y up its middle; r its size; k its corona; floor: it stands in the grass and is cut by it"""
    def __init__(s, c): s.c = c; s.x = s.y = s.up = 0; s.r = 0; s.k = 0; s.on = True; s.sy = 1; s.look = 0; s.slit = 1; s.z = 8; s.glow = 0; s.hist = []; c.each.append(s.draw)
    def draw(s, sc, t):
        if not s.on or s.r < 1.5: return
        c, l = s.c, s.c.lu.l; s.hist.append((s.x, s.up - s.y)); del s.hist[:-6]; X, U = round(s.x), round(s.up)
        if s.glow > 4: c.lu.blades(sc, s.x, s.y + 2, round(s.glow), t)
        q = max(0, 1 - s.up / 60); sc.flat(Cell({(a, b): 'n' if l == 3 else 'g' for a in range(-14, 15) for b in range(-3, 5) if (a / (s.r * (.6 + .5 * q))) ** 2 + ((b - .5) / 3.2) ** 2 <= 1}, l == 3), s.x, s.y)
        if len(s.hist) > 3 and math.dist(s.hist[-1], s.hist[-3]) > 7: s.tail(sc, t)
        px = {p: v for p, v in sun(l, s.r, t, s.k, s.look, s.sy, s.slit).items() if p[1] <= U + 1}; sc.put(Cell(px, True), s.x, s.y, lift=U, shadow=False, z=s.z)
        if t % (4 if l > 1 else 7) == 0: c.rise_('Wyb' if l == 1 else 'Wso' if l == 2 else 'ssb', s.x, s.y, max(4, s.up), 1, round(s.r + 5), .8, 16)
    def tail(s, sc, t):                             # the way it flew: a torn body of its own light, wide at the sun
        H = [(a - s.x, -(b - s.up + s.y)) for a, b in s.hist]; way = curve(H); N = len(way); px = {}; A, B, C, D = INKS[s.c.lu.l]
        for i, (x, y) in enumerate(way):
            m = (i + 1) / N; w = s.r * .8 * m ** 1.2
            for a in range(-math.ceil(w), math.ceil(w) + 1):
                for b in range(-math.ceil(w), math.ceil(w) + 1):
                    h = math.hypot(a, b)
                    if h <= w and soft(x + a + 40, y + b + 40, t) > (1 - m) * .75: v = h / max(1, w); px[round(x + a), round(y + b)] = ('W' if v < .4 else B if v < .7 else C if v < .9 else 'br'[s.c.lu.l - 1]) if s.c.lu.l < 3 else ('s' if v < .35 else 'b' if v < .55 else 'k')
        sc.put(Cell(rim({p: v for p, v in px.items() if p[1] <= s.up}, EDGE[s.c.lu.l]), True), s.x, s.y, lift=s.up, shadow=False, z=s.z - .2)
def shade(c, S):                                     # he goes dark, the side of him the sun sees keeps a thin edge of it
    me = c.me; cell = me.cell; q = c.shade = dict(k=0); T = {'b': 'n', 'n': 'k', 's': 'b', 'o': 'n', 'W': 'y', 'y': 'b', 'e': 'b', 'r': 'n', 'u': 'n', 'i': 'b'}; E = 'yss'[c.lu.l - 1]; F = 'boo'[c.lu.l - 1]
    def f():
        o = cell()
        if q['k'] <= 0: return o
        dx, dy = S.x - me.x, -(S.up - 14) + (S.y - me.y); m = math.hypot(dx, dy) or 1; dx, dy = round(1.3 * dx / m), round(1.3 * dy / m); px = {}
        for p, v in o.px.items():
            v2 = T.get(v, v) if q['k'] >= 1 else v
            if v != 'k' and q.get('lit', 1) and o.px.get((p[0] + dx, p[1] + dy), 'k') == 'k' and ((p[0] + 2 * dx, p[1] + 2 * dy) not in o.px): v2 = E if soft(p[0], p[1], 4) > .34 else F
            px[p] = v2
        return Cell(px, True)
    me.cell = f; return q
def climb(c, n, frames):                             # the skins run up him, torn from the feet, a bright edge where they part
    l = c.lu.l; A, B, C, D = INKS[l]; t0 = c.t; c.on['n'] = 0; c.on['show'] = 0.; me = c.me; m = min(6.2, 1.9 + n * 1.25) + .8; I = math.ceil(m)
    ring = sorted((math.hypot(a, b * .9), a, b) for a in range(-I, I + 1) for b in range(-I - 1, I + 1) if (a or b) and math.hypot(a, b * .9) < m * 1.2)
    def d(sc, t):
        k = (t - t0 + 1) / frames
        if k >= 1.15: return
        q = me.cell().px; top = min(y for _, y in q); line_ = 3 + (top - 5) * k; xs = {}; px = {}
        for (x, y) in q:
            if y > -1 or all((x + a, y + b) in q for a, b in N4): continue
            for h, a, b in ring:
                p = x + a, y + b
                if p not in q and h < xs.get(p, 99): xs[p] = h
        for (x, y), h in xs.items():
            u = y - line_ - 5 * (soft(x * .8, t * .6, 3) - .5)      # above the line it is still whole
            if u > 0 or y >= 2: continue
            e = m * (.45 + .75 * soft(x * .9, y * .7 + t * 1.6, 4)) * (1.25 if u > -6 else 1)
            if h >= e: continue
            v = e - h; px[x, y] = A if u > -3 or v < 1.2 else (B if h > 1.5 else C) if l < 3 else ('k' if h < 2 else 'b' if h < 3.4 else 'n')
        if px: sc.put(Cell(low(rim(px, EDGE[l] if l < 3 else 'n'), 2), True), me.x, me.y, lift=me.lift, shadow=False, z=-1)
        if t % 2 == 0: c.burst(FLY[l], me.x, me.y, max(3, -line_), 2, 1.1, lift=1.5, life=12, streak=3)
    c.each.append(d)
# the beast, its drawing as it is: only what the sun lights in it is lit
class Great(Beast):
    sun = None; heat = 1.0
    def draw(s, sc, t):
        if not s.on: return
        l = s.l; m = lambda p: {(a * s.f, b): v for (a, b), v in p.items()}
        if s.swell > 0: px, s.top = turf(l, s.R, s.swell, t, s.seed); sc.flat(Cell(px), s.x, s.y)
        if s.hole > 0: px, lip = pit(l, s.R, s.hole, t, s.seed); sc.flat(Cell(px, l == 3), s.x, s.y); sc.put(Cell(lip, l == 3), s.x, s.y, shadow=False, z=s.R * .36 + 1.2)
        if s.up <= 0: return
        b, fr = fish(l, round(s.op), round(s.up, 2), t // 2 * 2 % 126, round(s.gill, 1), s.look, s.lit, s.size); b, fr = m(b), m(fr)
        for _ in (0, 1):                             # drawn this large its skin has pinholes: closed
            fr.update({(x, y): 'k' for x, y in {(a + i, d_ + j) for a, d_ in fr for i, j in N4} if (x, y) not in fr and (x, y) not in b and sum((x + i, y + j) in fr for i, j in N4) > 2})
        if s.sun: b, fr = s.lights(b, fr, t)
        sc.put(Cell(b, True), s.x + s.dx, s.y, shadow=False, z=-s.R * .36 - 1); sc.put(Cell(fr, True), s.x + s.dx, s.y, shadow=False, z=s.R * .36 + .6)
    def lights(s, b, fr, t):
        l = s.l; X, H, r = s.sun; h = s.heat; a_, f_ = {}, {}
        for (x, y), v in b.items():
            d = math.hypot(x - X, (y + H)) + 7 * (soft(x, y - t * .8, 3) - .5); a_[x, y] = 'W' if d < r * .8 else 's' if d < r + 6 * h else 'o' if d < r + 11 * h else 'r' if d < r + 15 * h and l != 1 else 'w' if d < r + 20 * h else 'k'
            if l == 1: a_[x, y] = {'s': 'y', 'o': 'b', 'w': 'n'}.get(a_[x, y], a_[x, y])
        for (a, c_), v in sun(l, r + 1, t, 0, .6 * math.sin(t * .5)).items() if s.op > 12 else ():       # the sun itself, held in its mouth
            q = round(X + a), round(-H + c_)
            if q in b: a_[q] = v
        G = {1: {'b': 'y', 'n': 'b', 'y': 'W', 'k': 'n'}, 2: {'w': 'r', 'u': 'o', 'o': 's', 's': 'W', 'n': 'u', 'b': 'o'}, 3: {'k': 'w', 'n': 'u', 'b': 'o', 's': 'W'}}[l]
        for (x, y), v in fr.items():
            d = math.hypot(x - X, (y + H) * .9) + 6 * (soft(x, y, 5) - .5); w = v
            if (v == 'r' or v == 'w' and l == 3) and d < r + 26 * h: w = 'W' if d < r * .8 else ('y' if l == 1 else 's') if d < r + 5 * h else ('b' if l == 1 else 'o') if d < r + 11 * h else 'n' if l == 1 else 'r' if d < r + 17 * h else 'w'
            elif d < r * .95 * h: w = G.get(v, v) if d > r * .5 * h else G.get(G.get(v, v), v)
            f_[x, y] = w
        return a_, f_
def veins(c, x, y, R, n=9, seed=3, tone='Wsow'):      # the light under the land: cracks run out from the place, forked, dark lipped; q['k'] how far, q['w'] how wide open, q['lit']
    q = dict(k=0., w=1., lit=1., on=True); ways = []
    def way(g, n_, x0, y0, w, s, a0):
        P_ = []; X, Y = x0, y0; a = g
        for i in range(round(n_)): a = g + 1.5 * (soft(i * .55, s * 7, seed) - .5) + (.5 if (i // 7 + s) % 2 else -.5) * .7; X += math.cos(a); Y += math.sin(a) * .5; P_.append((X, Y, w * (1 - i / n_) ** .8, a0 + i))
        ways.append(P_); return P_
    for j in range(n):
        g = j / n * 6.28 + .35 * (noise2(j, seed) - .5); L_ = R * (.75 + .5 * noise2(j, 2, seed)); P_ = way(g, L_, 0, 0, 2.5, j, 0)
        for m in (.4, .66): i = int(L_ * m); way(g + (.8 if (j + (m > .5)) % 2 else -.8), L_ * .34, P_[i][0], P_[i][1], 1.5, j + 20, i)
    full = max(p[3] for W in ways for p in W)
    def d(sc, t):
        if not q['on'] or q['k'] <= 0: return
        lip, core, hot = {}, {}, {}; top = c.beast.top if getattr(c, 'beast', None) and c.beast.on and c.beast.swell > 0 else lambda a: 0
        for W in ways:
            for X, Y, w, i in W:
                if i > q['k'] * full: break
                w = w * q['w'] * min(1, (q['k'] * full - i) / 5 + .3); up = top(X) if abs(X) < c.beast.R * .99 else 0 
                if w < .35: continue
                a, b = round(X), round(Y - up)
                for u in range(-round(w) - 1, round(w) + 2):
                    for v in range(-1, 2):
                        h = math.hypot(u, v * 1.6)
                        if h <= w + .9: lip[a + u, b + v] = 'k'
                        if h <= w and q['lit'] > .5: core[a + u, b + v] = tone[1] if h > w * .5 or w < 1.2 else tone[0]
                        elif h <= w and q['lit'] > 0: core[a + u, b + v] = tone[2] if q['lit'] > .25 else tone[3]
        sc.flat(Cell({**lip, **core}, True), x, y)
    c.each.append(d); return q
def jets(c, b, power=1.0, n=14):                     # what the sun does in its throat: out of both gills it is blown, bent up, torn from the root. 1 water 2 fire
    l = c.lu.l; t0 = c.t; A, B, C, D = INKS[l]; s0 = random.randrange(99); W0 = BEAST[l][1] * b.size; H0 = b.high() * .55; L_ = (30, 44, 44)[l - 1] * power; c.jolt = max(c.jolt, 5)
    def d(sc, t):
        k = (t - t0) / n
        if k >= 1: return
        for f in (1, -1):
            if l == 1 and k < .6 and t % 2 == 0: c.burst('WWyyb', b_.x + f * W0 * .8, b_.y + 8, H0, 7, 1.5, 0 if f > 0 else 180, 50, lift=2.4 - 2 * k, life=16, streak=6)      # water
            if l == 2:                               # out along the ground in three beats, each a fire of its own, the outer ones lower
                for j, (o, h, w) in enumerate(((5, 36, 10), (20, 28, 10), (34, 17, 8))):
                    q = k * 1.35 - j * .13
                    if 0 < q < 1 and abs(b_.x + f * (W0 + o) - c.me.x) > 24: sc.put(Cell(rim(tongues(q, h, 2, f * 1.3, s0 + j * 7 + (f > 0), w), 'k'), True), b_.x + f * (W0 + o), b_.y + 1 - j, shadow=False, z=b_.R * .36 + 2 - j)
    b_ = b
    c.each.append(d); hit_ = set()
    for i in range(n):
        for o in c.foes:
            if l > 1 and o not in hit_ and not o.hidden and not o.grip and abs(o.y - b.y) < 20 and W0 * .5 < abs(o.x - b.x) < W0 + L_ * min(1, i / 4 + .4): hit_.add(o); f = 1 if o.x > b.x else -1; sting(c, o, inside(c, o, 3.4 * f), up=2.8, stun=40, size=1.2); o.call = o.way = None; o.burn = l if not o.big else 0; o.doom = 0 if o.big else 20
        yield
def clods(c, x, y, n): c.burst('dirt', x, y, 1, n, 1.7, lift=1.9, shape='chip', rest=20, glow=False); c.burst('turf', x, y, 1, n, 1.9, lift=1.5, shape='leaf', rest=16, glow=False); c.jolt = max(c.jolt, 3)
def left(c, x, y, l, R):                             # what is left of it. 1 a pool the sky lies in 2 a crown of low fire on the lip, going out one by one
    t0 = c.t; s0 = random.randrange(99); life = (34, 28)[l - 1]
    def d(sc, t):
        k = (t - t0) / life
        if k >= 1: return
        if l == 1:
            px = {}; r = R * .85 * (1 - k ** 2)
            for a in range(-round(r), round(r) + 1):
                for b in range(-round(r * .4), round(r * .4) + 1):
                    h = math.hypot(a, b * 2.7) / max(1, r) + .75 * (soft(a * .45 + s0, b * .8, 3) - .5)
                    if h < 1: px[a, b] = 'n' if h > .86 else 'y' if (b * 3 + int(3 * math.sin(a * .22 + t * .16))) % 9 == 0 else 'W' if (a + b * 5 + t // 3) % 23 < 3 and b % 3 == 0 else 'b'
            sc.flat(Cell(rim(px, 'g'), True), x, y); return
        for j in range(5):
            g = (.35, 1.25, 2.5, 3.6, 5.5)[j]; q = min(1, max(0, k * 1.5 - noise2(j, s0) * .5))
            if q < .72: sc.put(Cell(rim({**tongues(.15 + .1 * math.sin(t * .5 + j), (17, 11, 15, 9, 13)[j] * (1 - q), 2, 0, j + t // 4, 4)}, 'w'), True), x + math.cos(g) * R * .8, y + math.sin(g) * R * .3, shadow=False, z=0)
    c.each.append(d)
def bites(c, S, x, y, f=1, big_hold=9, V=None, ends=None):      # it comes: the land swells over the light, it breaks it with the sun in its throat, shuts, swallows light and all, sinks
    l = c.lu.l; z = SIZE[l - 1]; b = Great(c, x, y, f, z); c.beast = b; R = b.R; J = BEAST[l][0] * z; hi = b.high(); g = c.gl; on = []
    def catch():
        for o in c.foes:
            if o not in on and not o.hidden and not o.grip and abs(o.x - x) < R + (6 if l < 3 else 9) and abs(o.y - y) < max(16, R * .5): on.append(o); o.grip = b
    if V: V = c.V = veins(c, x, y, 84); c.go(_grow(V, 9))
    for i in range(8):
        b.swell = EASE['into']((i + 1) / 8) * .6 + (i + 1) / 8 * .4; catch()
        for o in on: o.shake = i > 2; o.lift = b.top(o.x - x) * (1 - .3 * abs(o.y - y) / R)
        if i % 2: c.burst('dirt', x + random.uniform(-R, R) * .7, y, 3, 2, 1.2, lift=1.6, shape='chip', rest=10, glow=False)
        c.jolt = max(c.jolt, 1 + i // 4); yield
    small = [o for o in on if not o.big]; big = [o for o in on if o.big]; b.swell = 0; spill(c, x, y, l, (14, 18, 26)[l - 1], (1.2, 1.3, 1.5)[l - 1]); ripple(c, x, y, R * .9, R * 1.7, 15, 3 + l); c.jolt = 7; X = R * .06 * f
    if V: c.go(_gone(V, 9))
    for o in on: o.shake = False; o.vu = 0; o.stunned = 99; o.at0 = (o.x, o.y, o.lift)
    for j, o in enumerate(sorted(small, key=lambda o: o.x)): o.to = (j - (len(small) - 1) / 2) * 12
    def lit_(k, w=0): b.sun = (X, lerp(-J * .3, hi + J * .3, k), SUNR[l - 1] - 2); g['x'], g['y'] = x, y - 46; g['r'] = max(g['r'], 60 * k) if g['deep'] else g['r']
    if l == 3 and small:
        for i, _ in enumerate(tossed(b, small, big, [], 42)): lit_(EASE['out'](min(1, (i + 1) / 6))); b.op *= .87; [setattr(o, 'lift', min(o.lift, o.y - 17)) for o in small]; yield
    else:
        for i in range(9):
            k = EASE['out'](min(1, (i + 1) / 6)); b.up = lerp(.12, 1, k); b.op = 42 if i < 8 else 20; b.hole = min(1, .55 + i * .15); h = lerp(-J * .8, hi, k); lit_(k)
            for o in small: x0, y0, u = o.at0; m = min(1, (i + 1) / 5); o.x, o.y, o.lift = lerp(x0, x + o.to, m), lerp(y0, y, m), max(u, h + J * (1.02 if i < 5 else (1, .94, .82, .6)[i - 5]))
            for o in big: x0, y0, u = o.at0; o.x, o.y, o.lift = lerp(x0, x, k), lerp(y0, y, k), lerp(u, hi + J * .5, k)
            yield
    def shut(): c.stop = max(c.stop, 3); c.jolt = 7; h = hi + J * .55; c.burst(FLY[l], x, y + 2, h, 14 + 4 * l, 3.2, lift=1.8, life=18, streak=5); c.burst('dirt', x, y + 2, h * .5, 6, 2, lift=1.5, shape='chip', rest=14, glow=False)
    [setattr(o, 'hidden', True) for o in small]
    if big:
        b.op = 30; shut(); [setattr(o, 'flash', 3) for o in big]; yield
        for i in range(big_hold): b.op = 29 + 3 * (i // 3 % 2); s_ = math.sin(i * .9) * 2.4; b.dx = s_; [(setattr(o, 'x', x + s_), setattr(o, 'shake', True), setattr(o, 'stunned', 99)) for o in big]; b.heat = 1 + .15 * math.sin(i); yield
        b.dx = 0; b.op = 35; yield
        [o.wreck(1.9, 11, .9 if x >= c.me.x else -.9) if l == 3 else None for o in big]
    b.op = 0; b.heat = 1.9; shut(); yield
    h0 = b.sun[1]; n = 12
    for i in range(n):                              # the light goes down its throat, the gills open on it
        k = i / (n - 1); b.sun = (X, lerp(h0, hi * .45, EASE['both'](min(1, k * 1.5))), lerp(SUNR[l - 1] - 2, 6, k)); b.gill = min(1, k * 3) * (1 if i < n - 3 else (.8, .55, .35)[i - n + 3]); b.heat = 1.9 - .16 * i if i < 5 else 1 + .2 * math.sin(i * 1.3) * (l > 1); b.up = 1 - .02 * (i in (1, 2, 5)); b.op = (0, 6, 3, 0, 0, 0, 0, 0, 5, 2, 0, 0)[i]
        if i == 6 and l < 3: c.go(jets(c, b))
        if i == 6: b.heat = 1.6; c.jolt = max(c.jolt, 4)
        yield
    for i in range(9):
        k = EASE['into']((i + 1) / 9); b.up = max(.01, 1 - k); b.gill = 0; b.sun = (X, lerp(hi * .45, -J, k), 6); b.hole = 1 if i < 6 else 1 - .28 * (i - 5)
        if i == 5 and ends: c.go(ends())
        if i == 6: ripple(c, x, y, R * 1.1, R * .3, 12, 3); clods(c, x, y, 7)
        yield
    b.up = 0; scar(c, x, y, l, R, 34); left(c, x, y, l, R) if l < 3 else 0; b.on = False
def _grow(V, n):
    for i in range(n): V['k'] = EASE['out']((i + 1) / n); V['w'] = .7 + .9 * ((i + 1) / n) ** 2; yield
def _gone(V, n):
    for i in range(n): V['w'] = 1.6 * (1 - (i + 1) / n); V['lit'] = 1 - i / n; yield
    V['on'] = False
SEATS = ((-1, 0), (1, 0), (-.72, -1.15), (.72, -1.15))
def ring_(P_, q, r):                                # each a place of its own round it, none before it
    free = list(SEATS)
    for o in sorted(q, key=lambda o: -o.big): o.lured(P_, r); o.seat = min(free, key=lambda s: math.hypot(P_.x + s[0] * r - o.x, 1.4 * (P_.y + s[1] * 12 - o.y))); free.remove(o.seat); o.stare = 5; o.speed = 2.3 if not o.big else 1.9
def last(c, dx, y, line='let go: his skins run into one lamp', tugs=None, walk=20, stand=6, late=None, big_hold=8):
    """from the frame heavy is let go. dx: how far ahead of him it is set down, on line y"""
    me, lu = c.me, c.lu; l = lu.l; n = c.on['n']; X0 = me.x; keys.let('heavy'); keys.say(line); keys.stage(0); S = c.sun = Sun(c); q = shade(c, S); g = gloom(c) if not hasattr(c, 'gl') else c.gl; g['deep'] = l - 1; g['r'] = 299. if l == 1 else 230.; f = me.f; x = me.x + dx * f; tugs = tugs or (1, 2, 2)[l - 1]
    yield from me.play(Key(CROUCH, 5, how='both')); beat = (9, 7, 5)[l - 1]; N = beat * l; climb(c, max(1, n), N); top = [0, 0]
    def hand(): X, Y, U = me.world(me.hand(0)); return X + 2 * f, U
    S.y = me.y; S.r = 0
    def lampin(L, i):                              # each lamp leaves its place, goes round behind his head and into the hand
        x0, u0 = lu.home(L.i); L.out = True; L.want = 1; L.y = me.y
        for j in range(beat): k = EASE['both']((j + 1) / beat); X, U = hand(); L.x = lerp(x0, X, k) - f * 9 * math.sin(k * math.pi); L.up = lerp(u0, U + 6, k) + 6 * math.sin(k * math.pi); yield
        L.hide = True; r1 = SUNR[l - 1] * (i + 1) / l; r0 = S.r; q['k'] = (i + 1) / l; c.burst(FLY[l], S.x, S.y, S.up, 7 + 2 * l, 2.4, lift=1.5, life=14, streak=4); c.jolt = max(c.jolt, 2 + i)
        for a in (.75, 1.3, 1.12, 1): S.r = lerp(r0, r1, a) if a <= 1 else r1 * a; yield
    def hold():                                    # it rides on his hand and weighs on it
        while S.held:
            X, U = hand(); S.x += (X - S.x) * .7; S.up += (U + S.r * .9 + 2 - S.up) * .7; S.y = me.y; S.k = min(1, S.k + .06) if S.r > 4 else 0; S.glow = S.r * 2.2; g['x'], g['y'] = S.x, S.y - 8; yield
    S.held = True; S.x, S.up = hand(); c.go(hold())
    yield from both(me.play(Key(RAISE, N - 3, how='both'), Key(BEAR, 7, how='out')), *(after(i * beat, lampin(L, i)) for i, L in enumerate(lu.lamps)), reach(c, (299, 105, 74)[l - 1], N + 4, 'both'))
    keys.stick(f); keys.say('it is heavy: he heaves it where he aims'); yield from me.play(Key(WIND, 6, -2, 'both')); S.held = False; x0, u0, y0 = S.x, S.up, S.y; r_ = S.r
    def fly():
        m = 12
        for i in range(m):
            k = (i + 1) / m; S.x = lerp(x0, x, 1 - (1 - k) ** 1.7); S.y = lerp(y0, y, k); S.up = lerp(u0, r_ - 2, k ** 3.4) + 17 * math.sin(min(1, k * 1.05) * math.pi) ** .8 * (1 - k * .4); S.sy = 1 + .12 * (k > .7); g['x'], g['y'] = S.x, S.y - 6; S.glow = r_ * 2.2; yield
        S.up = r_ - 2; c.thud(x, y, 1.5); ripple(c, x, y, 10, 40, 14, 3 + l); c.jolt = 5; mark(c, x, y, 26, l, 40); c.burst(FLY[l], x, y, 5, 12, 2.6, lift=1.6, life=16, streak=4)
        for a in (.72, .82, 1.1, 1): S.sy = a; S.up = r_ * a - 2; yield
    P_ = Lamp(9); P_.x, P_.y, P_.up, P_.out = x, y, 10, True
    def called(): ring_(P_, [o for o in c.foes if o is not late and not o.hidden and not o.doom and abs(o.x - x) < CALLS[l - 1]], (27, 30, 36)[l - 1])
    c.go(after(7, once(called)))
    if late: c.go(after(8, once(lambda: (setattr(late, 'call', None), setattr(late, 'speed', 1.9), setattr(late, 'way', (x + 46, y + 2))))))
    yield from both(me.play(Key(HEAVE, 2, 6, 'snap'), Key(HEAVE, 6), Key(ANGLE, 6, how='both')), after(1, fly())); keys.stick(); keys.say(('who sees it turns and walks to it', 'every foe in its light walks to it', 'all lights go out, all walk to the last')[l - 1])
    def fishes(m):                                 # he waits as one with a line out does, his hand over the grass; the sun rides the grass
        for i in range(m): w = math.sin(i * .28); me.calm = False; me.p = ANGLE.mix(P(sink=6, lean=.28, head=(3, 2), tilt=7, near=(16, -7), far=(5, -5), feet=((-8, 0), (7, 0))), .5 + .5 * w); S.up = r_ - 2 + 1.4 * math.sin(i * .3); S.look = .8 * math.sin(i * .16); g['r'] += ((299, 88, 52)[l - 1] - g['r']) * .12; yield
    yield from fishes(walk)
    def tug(d, m):                                 # something takes it, lets go: it dips as a float does, his hand with it
        u = S.up; ripple(c, x, y, 34, 9, 7, 2); c.jolt = max(c.jolt, 2)
        yield from both(me.play(Key(TUGGED, 2, how='snap'), Key(ANGLE, m, how='both')), dips(u, d, m))
    def dips(u, d, m):
        for i in range(2 + m): S.up = u - d * (.7, 1)[i] if i < 2 else lerp(u - d, u, EASE['both']((i - 1) / m)); S.slit = .5 if i < 4 else 1; yield
    keys.say('something takes the bait')
    for i in range(tugs):
        yield from tug(6 + 3 * i, 4)
        if l == 3 and i == tugs - 1: yield from fishes(2)
    u = S.up; c.go(me.play(Key(TUGGED, 3, 3, 'snap'), Key(TUGGED, 7), Key(HOOKED, 3, -5, 'snap'), Key(HOOKED, 7), Key(FIST, 2, 2, 'snap'), Key(FIST, 13)))
    for i in range(3):
        k = EASE['into']((i + 1) / 3); S.up = lerp(u, -r_ - 14, k); g['r'] = lerp(g['r'], .1, (i + 1) / 3) if l == 3 else g['r']; S.k = 1 - .5 * k; yield
    S.on = False; clods(c, x, y, 9); q['lit'] = l < 3
    keys.say(('the greatest of the deep has it', 'the sun bursts in its throat', 'the greatest there is: none too big' if any(o.big and not o.hidden for o in c.foes) else 'the greatest there is has taken it')[l - 1])
    def fired():
        yield from wait(20); q['lit'] = 1
    c.go(fired()); S.x, S.y, S.up = x, y, 40; 
    def day():                                     # the land gets its light back, he his lamps
        q['k'] = 0; yield from reach(c, 299, 10, 'into')
    def back_(i, L): L.x, L.y, L.up, L.hist = x, y, 1, []; L.hide = False; c.burst(FLY[l], x, y, 2, 6, 1.6, lift=1.8, life=12, streak=3); yield from back(c, L, 10); c.burst(FLY[l], me.x, me.y, 24, 5, 1.6, lift=1.3, life=12, streak=3)
    def ends(): keys.say('and the light comes back to him'); c.go(day()); c.go(me.play(Key(REST_, 12, (X0 - me.x) * f, 'both'))); yield from both(*(after(3 * i, back_(i, L)) for i, L in enumerate(lu.lamps)))
    yield from bites(c, S, x, y, -1 if f > 0 else 1, big_hold=big_hold, V=l == 3, ends=ends); yield from until(lambda: not any(L.out for L in lu.lamps), 30); me.x = X0; me.p = me.rest; me.calm = True; yield from me.stand(stand)
def calls(c, Q, n=10, gap=5):                        # home, the three over each other
    me = c.me; pull = lambda i, L: after(gap * i, one_(i, L, L.x, L.y))
    def one_(i, L, x, y): c.go(back(c, L, n, True)); yield from stream(c, x, y, n + 1, 1 if i % 2 == 0 else -1, burns=True); keys.stage(i + 1)
    yield from both(me.play(Key(OPEN, 6, how='both'), Key(GATHER, 9, how='both'), Key(GATHER, 2)), *(pull(i, L) for i, L in enumerate(Q)))
def coat_scene(level):
    c, me, lu = start(level, (40, 40, 40)[level - 1], 74, seed=21); fs = [Prey(c, *q) for q in (((96, 66, 'collie'), (142, 90, 'crab')), ((96, 72, 'collie'), (128, 58, 'crab'), (158, 92, 'grazer'), (206, 84, 'crab')), ((88, 74, 'collie'), (128, 52, 'crab'), (80, 100, 'kite'), (164, 74, 'grazer')))[level - 1]]
    c.keep = level == 2
    def go():
        [o.nears(40, .3) for o in fs]; Q = yield from spread(c, (((86, 74),), ((82, 72), (112, 66)), ((76, 75), (110, 56), (66, 97)))[level - 1], ('his lamp runs out as bait', 'his lamps run out as bait', 'his lamps run out as bait')[level - 1], 3); gather(*zip(fs, Q)); yield from rest(c, 4); yield from me.stand((14, 5, 0)[level - 1])
        keys.press('heavy', level); keys.say('heavy held: he calls the light home, a coat' if level == 1 else 'heavy held: he calls them home, a coat'); [(setattr(o, 'call', None), setattr(o, 'way', None)) for o in fs]; yield from calls(c, Q)
        if level == 1: yield from hands(c, 14)
        else: keys.say('who comes near is thrown and costs a skin'); come(c, fs[0], speed=3.2); fs[0].stunned = min(fs[0].stunned, 4); yield from until(lambda: c.on['n'] < level, 40); yield from hands(c, (3, 5, 3)[level - 1])
        yield from last(c, line='let go: the skin runs into the one lamp' if level == 1 else 'let go: his skins run into one lamp', dx=(72, 60, 66)[level - 1], y=(82, 84, 83)[level - 1], walk=(14, 13, 8)[level - 1], stand=16, late=fs[3] if level == 2 else None)
    return whole(c, go())
def fight_scene(level):
    c, me, lu = start(level, 42, 74, seed=25); a, b, d, k = Prey(c, 92, 80, 'collie'), Prey(c, 116, 58, 'grazer'), Prey(c, 160, 90, 'banger'), Prey(c, 100, -16, 'kite')
    def go():
        d.nears(108, .4); a.nears(30, .5); b.nears(30, .5); k.speed = .8; Q = yield from spread(c, ((96, 74), (104, 60), (78, 90)), 'his lamps run out, they walk to them', 2); a.lured(Q[0]); b.lured(Q[0]); yield from rest(c, 3); e = Prey(c, -18, 96, 'crab'); e.way = (20, 96); e.speed = 1.2
        keys.tap('heavy'); keys.say('heavy: what stands there is swallowed'); T = Lamp(9); T.x, T.y, T.up, T.out = 98, 74, 19, True; c.go(rise(c, T, f=1, hold=1)); yield from me.play(Key(OPEN, 8, how='both'), Key(LIFT, 5), Key(LIFT, 5), Key(SHUT, 2, 1, 'snap'), Key(SHUT, 7))
        keys.press('heavy', 3); keys.say('heavy held: he calls them home, a coat'); k.way = (92, 34)
        def pull(i, L): yield from until(lambda: not L.hide, 40); x, y = L.x, L.y; c.go(back(c, L, 8, True)); yield from stream(c, x, y, 9, 1 if i % 2 == 0 else -1, burns=True); keys.stage(int(c.on['n']))
        yield from both(me.play(Key(OPEN, 6, how='both'), Key(GATHER, 8, how='both'), Key(GATHER, 2)), *(after(3 * i, pull(i, L)) for i, L in enumerate(Q[::-1]))); yield from hands(c, 1)
        yield from last(c, 66, 83, walk=5, stand=16, tugs=1, big_hold=5)
    return whole(c, go())
SCENES = dict(coat=anew(coat_scene), fight=anew(fight_scene)); LEVELS = {'fight': (3,)}
