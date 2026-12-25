# candlelights.py: the standing Candelabra's light tap anew, three rival ideas (the user 2026-12-25: "the light hits are a bit boring have more ideas there"): a The Flames Leap (he rams the foot down, the
# flames leave the wicks, run the wax that lies there from foe to foe and come home), b Wax All Round (he hauls it round on its foot, burning wax falls in a ring as wide as its candles are long), c Felled
# (full length like a tree, low round over the grass, torn up again with all its fire). Look, carry, held and heavies are stander.py's
from stander import *
import inspect, stander as S
exec(inspect.getsource(S.clump).replace('46 + 14 * L', '40 + 8 * L'))      # its lump, out a little sooner, so that three taps in a row leave the foe seen
COST = .22; REACH = {1: 58, 2: 60, 3: 62}; WAY = {1: 'sou', 2: 'Wsu', 3: 'unk'}; FLAT = {1: 100, 2: 101, 3: 77}
SPOT = {L: [(v, 0, u) for v, u in WICK[L]] if L < 3 else [(v, -(u - 34) * 3, 34) for v, u in WICK[L]] for L in WICK}
class Lamp(Stand):
    """stander.py's stand in the round: yaw degrees it is turned on its foot, tilt it leans to az (0 right, 90 toward the view, 180 left), up px off the ground, fan 0..1 its curtains stand out, away the wicks whose
    flame has left, smear frames its flames draw a way behind them, loose the wheel when it is off its trunk (level 3)"""
    def __init__(s, c, me): s.face = me.f; s.yaw = 0; s.az = None; s.up = 0; s.fan = 0; s.away = {}; s.smear = 0; s.T = []; s.loose = None; s.pull = None; super().__init__(c, me); s.fires = []
    @property
    def f(s): return s.face
    def p3(s, v, w, u):                              # -> x, y in the view, depth, all round its foot
        a = math.radians(s.yaw); X, Y = s.face * v * math.cos(a) - w * math.sin(a), s.face * v * math.sin(a) + w * math.cos(a); z = math.radians(s.az if s.az is not None else 0 if s.face > 0 else 180); ca, sa = math.cos(z), math.sin(z)
        al, ac = X * ca + Y * sa, Y * ca - X * sa; t = math.radians(s.tilt); p = FOOT[s.L] * (1 if s.tilt >= 0 else -1); q = p + (al - p) * math.cos(t) + u * math.sin(t); h = u * math.cos(t) - (al - p) * math.sin(t)
        X, Y = q * ca - ac * sa, q * sa + ac * ca; return X, Y * lerp(1 / 3, .5, min(1, abs(math.sin(t)))) - h, Y
    def pt(s, v, u): return s.p3(v, 0, u)[:2]
    def spots(s):
        if s.loose: return [s.rim(q) for q in range(8)]
        n = LEN[s.L] * s.left + 1.5; return [s.p3(v, w, u + n) for v, w, u in SPOT[s.L]]
    def rim(s, q, r=15): W = s.loose; a = q * math.tau / 8 + W['a']; return W['x'] - s.x + r * W['wide'] * math.cos(a), W['y'] - s.y - r - 1 + r * math.sin(a), 1
    def wicks(s): return [q[:2] for q in s.spots()]
    def tick(s):
        c, m = s.c, s.me
        if s.grab: g = (m.x + s.gap * s.face, m.y - 2) if s.pull is None else s.pull(); s.x += (g[0] - s.x) * .75; s.y += (g[1] - s.y) * .5
        s.v = s.x - s.lastx; s.lastx = s.x; s.moved += abs(s.v)
        if s.free: s.vt += -s.tilt * .16 - s.v * s.face * .5; s.vt *= .8; s.tilt += s.vt
        s.flare *= .85; s.smear -= 1; s.T.append([(s.x + x, s.y + y - s.up) for x, y, _ in s.spots()]) if s.smear > 0 else s.T.__delitem__(slice(0, 2)); del s.T[:-6]
        if abs(s.v) > .25 and s.up < 1 and s.moved - getattr(s, 'cut', -9) > 1.8: s.cut = s.moved; rut(c, s.x + FOOT[s.L] * (1 if int(s.moved) % 2 else -1), s.y + 1, s.L)
        if s.smear > 0 and s.up < 1 and c.t % 2 == 0: a = math.radians(s.yaw + 120 * (c.t % 3)); rut(c, s.x + FOOT[s.L] * math.cos(a), s.y + 1 + 3 * math.sin(a), s.L)
    def draw(s, sc):
        L, t, F = s.L, s.c.t, FOOT[s.L]; I, W = IRON[L], WAXT[L]; back, px, top = {}, {}, {}; P = s.p3; ln = lambda g, a, b, w, T: line(g, a[:2], b[:2], w, T); r = lambda q: (math.floor(q[0] + .5), math.floor(q[1] + .5)); lx, ly = round(s.x), s.y; hub = {1: 17, 2: 20, 3: 30}[L]
        k_ = max(.7, 1 - s.up * .04); sc.flat(Cell({(x, y): 'g' for x in range(-F - 4, F + 5) for y in range(-3, 5) if (x / (F + 3) / k_) ** 2 + ((y - .5) / 3.4) ** 2 <= 1}), s.x, s.y); e = P(0, 0, H[L]); gy = e[2] * .5
        if abs(s.tilt) > 20: sc.flat(Cell({(round(e[0] * q / 40) + a, round(gy * q / 40) + b): 'g' for q in range(41) for a in range(-2, 3) for b in range(-1, 3)}), s.x, s.y)
        for v, w, d in ((-F, 0, 0), (F, 0, 0), (1, 9, 0)): ln(px, P(0, 0, 8), P(v * .75, 0, 4), 2.4, I); q = P(v, w, d); ln(px, P(v * .75, 0, 4), q, 2.4, I); [px.__setitem__((round(q[0]) + a, round(q[1])), I[0] if a < 0 else I[1]) for a in (-2, 0, 2)]
        if L < 3: ln(px, P(0, 0, 5), P(0, 0, H[L] - 2), 2.6 if L == 1 else 3.2, I); [ln(px, P(-2, 0, u), P(2, 0, u), 1.6, I) for u in (11, hub, hub + 7)]
        else:
            for i in range(-3, 4): ln(px, P(i * 1.1, 0, 2), P(i * .55, 0, 31 + (i * 5 % 4)), 1.8, 'wnk' if i * s.face < -1 else 'nk' if i % 2 else 'k')
            for i, v in enumerate((-13, -8, 6, 12)):
                a = P(0, 0, 3)[:2]; b = P(v, 0, 0 if s.tilt < 20 else 2)[:2]; K = curve([a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 - 2), b], 3); [line(px, p, q, 2.2, 'nk') for p, q in zip(K, K[1:])]
            for i in range(3): ln(px, P(-3 + 3 * i, 0, 8 + 7 * i), P(-2.4 + 2.6 * i, 0, 14 + 7 * i), 1, 'w')
        far = lambda q: q[2] - e[2] < -2.5
        if L < 3:
            for v, w, u in SPOT[L]:
                if not v: continue
                kink = 3 * math.sin(v * 1.7) if L == 2 else 0; k = curve([q[:2] for q in (P(0, 0, hub - 2 + (abs(v) < 9) * 5), P(v * .55, 0, hub - 5 + kink + (abs(v) < 9) * 5), P(v, 0, u - 5), P(v, 0, u))], 5); g = back if far(P(v, 0, u)) else px; [line(g, a, b, 2, I[:2]) for a, b in zip(k, k[1:])]
        elif not s.loose:
            for q in range(24): a, b = (P(18 * math.cos(z * math.tau / 24), -18 * math.sin(z * math.tau / 24), 34) for z in (q, q + 1)); ln(back if (a[2] + b[2]) / 2 < e[2] else px, a, b, 2.4, 'uwk')
            for v, w, u in ((-17, 3, 34), (17, 3, 34), (4, 18, 34)):
                a, b = P(0, 0, H[L] + 3), P(v, w, u); n = max(1, round(math.dist(a[:2], b[:2]))); [top.__setitem__((round(lerp(a[0], b[0], i / n)), round(lerp(a[1], b[1], i / n) + 2 * math.sin(i / n * math.pi))), 'u' if i // 2 % 2 else 'k') for i in range(n)]
            ln(px, P(0, 0, 30), P(0, 0, H[L] + 3), 2.4, I)
        else:                                        # off its trunk: it stands on its rim and rolls, the chain pays out behind it
            for q in range(24): a, b = (s.rim(z / 3) for z in (q, q + 1)); ln(px, a, b, 2.6, 'uwk')
            for q in range(0, 8, 2): ln(px, s.rim(q), s.rim(q, 3), 1.4, 'wk')
            a, b = P(0, 0, H[L]), (s.loose['x'] - s.x, s.loose['y'] - s.y - 16); n = max(1, round(math.dist(a[:2], b))); sag = max(1, 9 - n * .12); [top.__setitem__((round(lerp(a[0], b[0], i / n)) + j, round(lerp(a[1], b[1], i / n) + sag * math.sin(i / n * math.pi))), 'y' if i // 2 % 2 else 'n') for i in range(n) for j in (0, 1)]
            ln(px, P(0, 0, 28), P(0, 0, H[L]), 2.4, I)
        n = LEN[L] * s.left + 1.5; wd = {1: 4.4, 2: 3.2, 3: 3.4}[L]
        for v, w, u in sorted(SPOT[L], key=lambda q: P(*q)[2] * 9 - q[2] if s.yaw % 360 or s.az is not None else -q[2] + q[1]):
            if s.loose: break
            b = P(v, w, u); c_ = P(v, w, u + n); g = back if far(b) else px; ln(g, b, c_, wd, W); ln(g, P(v - wd / 2 - .6, w, u), P(v + wd / 2 + .6, w, u), 1.8, I)
            if L == 2:
                R = math.hypot(b[0], b[2]) or 1; ox, oy = (b[0] / R, b[2] / R * .4) if s.fan > .05 else (0, 0)
                for o in (-1.6, 0, 1.8):
                    l = (u - 1) * (.18 + .78 * noise2(int(v * 3 + o * 5), 4) ** 1.3); a = P(v + o, w, u); sw = -s.v * 1.5 - s.vt * .25 * s.face; m = max(1, round(l)); fa = s.fan
                    for j in range(m):
                        X = a[0] + sw * (j / m) ** 2 * 3 + .9 * math.sin(j * .35 + v + o) + ox * fa * j; Y = a[1] + j * (1 - .72 * fa * (1 - .5 * j / m)) + oy * fa * j
                        if Y < b[2] * .45 + 1: g[round(X), round(Y)] = 'W' if o < 0 and j < m * .7 else 's' if j < m - 2 else 'u'; fa > .3 and g.__setitem__((round(X), round(Y) + 1), 'u')
            elif L == 1: a = P(v + 1.5, w, u); [g.__setitem__((round(a[0]), round(a[1] + j)), 's' if j < 4 else 'o') for j in range(2 + int(5 * noise2(int(v), 6)))]
        fw = max(0, gy) if abs(s.tilt) > 30 else 0; z = 0 if s.tilt < 40 else .5; put = lambda g, z, x=0, y=0: sc.put(Cell(ink(g), True), lx + x, ly + fw, lift=fw + s.up - y, shadow=False, z=z)
        if s.T and len(s.T) > 1: s.streak(sc)
        if back: put(back, z - .1)
        if L == 1: px = {(a, b): 'w' if noise2(a // 2, b // 2, 7) > .84 else 'u' if v == 'o' and noise2(a, b // 2, 9) > .5 else v for (a, b), v in px.items()}
        put(px, z)
        if top: put(top, z + .05)
        for i, (x, y, d) in enumerate(s.spots()):
            if i in s.away: continue
            h = min(s.hot + s.flare, 9 if abs(s.tilt) < 40 else .45); w = max(-.6, min(.6, -s.v * .16 - s.vt * .03 * s.face)); put(flame((7 if L < 3 else 6.5) * (1 + 1.1 * h), 1.9 * (1 + .55 * h), w, t + i * 4, (HOT if h > .5 else COOL)[L], i), z + (.1 if L < 3 or not d - e[2] < 0 else -.15), round(x), y - 1)
        if t % 5 == 0 and s.hot > .4 and not s.away: x, y = s.wicks()[t % len(WICK[L])]; s.c.rise_('ember', s.x + x, s.y, -y + 6, 1, 1, 1, 18, shape='flake')
    def streak(s, sc):                               # where its flames went: bands of fire, torn at the tail
        g = {}; T = {1: 'sor', 2: 'sor', 3: 'Wor'}[s.L]
        for i in range(len(s.T[0])):
            K = curve([q[i] for q in s.T[-5:]], 22); N = len(K)
            if math.dist(K[0], K[-1]) < 6 or s.L == 3 and i % 2: continue
            for j, (x, y) in enumerate(K):
                k = (j + 1) / N; h = (1.1 + .5 * (s.L > 1)) * k ** .7
                for b in range(-3, 4):
                    if abs(b) <= h and (k > .5 or soft(x + i * 5, y + b, 3) < k * 1.5): g[round(x - s.x), round(y - s.y) + b] = T[0] if k > .7 and abs(b) < h * .5 else T[1] if k > .35 else T[2]
        if g: sc.put(Cell(ink(g), True), s.x, s.y, shadow=False, z=.45)
def begin(L, x=60, y=62): c = Hall(); me = Zombie(c, x, y, L); me.rest = me.p = REST(L); me.home = x; return c, me, Lamp(c, me)
def come(c, x, y, spot, n=26, last=9, big=False):     # from the edge to a place of its own, there in n frames; dies of its last-th blow
    f = Foe(c, x, y, big, dir='left' if x > c.me.x else 'right'); f.way = spot; f.speed = math.dist((x, y), spot) / n; f.last = last; f.got = 0; return f
def strike(me, s, f, vx, vy=0, up=1.6, wax=True, stun=24, dead=5):
    c, L = me.c, me.level; f.hit(vx, vy, up=0 if f.big else up, stun=stun, size=1 + .4 * s.hot); burn(c, f, max(0, STACK[L] - getattr(f, 'burning', 0)) or 1 * f.big, HOT[L]); f.got += 1; c.stop = max(c.stop, 1)
    if wax and c.t - getattr(f, 'waxed', -99) > 60 - 40 * f.big: f.waxed = c.t; clump(c, L, f.x, f.y, f.high, f)
    if f.got >= f.last: c.go(after(dead, gone(f, 1 if vx > 0 else -1)))
def calm(me, s): s.away = {}; s.free = True; me.p = me.rest; me.calm = True; me.tremble = 0
def grow(me, s, n=20):                                # left alone it draws its own wax up again
    a = s.left
    for i in range(n):
        s.left = lerp(a, 1, EASE['both']((i + 1) / n)); me.x += max(-.4, min(.4, me.home - me.x)) if me.calm else 0
        if i % 3 == 0: u = random.uniform(3, H[s.L] * .7); q = s.pt(0, u); s.c.rise_(LUMP[s.L], s.x + q[0], s.y, -q[1], 1, 3, 1.1, 12, shape='chip')
        yield
def about(me, s, n=10):                               # he hauls it round to his other side, behind his back
    x0, y0, f0 = s.x, s.y, s.face; s.grab = False; s.free = False; t0 = s.tilt; me.dir = 'left' if f0 > 0 else 'right'
    for i in range(n): q = EASE['both']((i + 1) / n); s.x = lerp(x0, me.x - s.gap * f0, q); s.y = me.y - 2 - 5 * math.sin(q * math.pi); s.tilt = lerp(t0, 0, q) - 9 * math.sin(q * math.pi); s.face = -f0 if q > .5 else f0; me.p = P(sink=2, lean=-.2 + .35 * q, near=(-7 + 16 * q, -9), far=(-6 + 15 * q, -11), feet=((-3, 0), (4, 0))); yield
    s.grab = True; s.free = True; me.p = me.rest; me.calm = True

# a: the flames run where wax lies
class Way:                                            # wax spilt over the grass from its foot or from a foe: a way for fire
    def __init__(s, c, L, x, y, ang, long): s.c, s.L, s.x, s.y, s.ang, s.long = c, L, x, y, ang, long; s.n = 0; s.t0 = c.t; s.seed = random.randrange(60); s.lit = {}; s.life = 96; s.back = None; c.each.append(s.draw); c.web.append(s)
    def at(s, d): a = math.radians(s.ang); o = (soft(d * .35, 3, s.seed) - .5) * 9 * min(1, d / 12); return s.x + math.cos(a) * d - math.sin(a) * o * .4, s.y + math.sin(a) * d * .5 + abs(math.cos(a)) * o * .5
    def draw(s, sc, t):
        k = t - s.t0; s.n = s.long * (1 - EASE['both'](min(1, (t - s.back) / 22))) if s.back else s.n
        if k > s.life + 24 or s.back and t - s.back > 22: s in s.c.web and s.c.web.remove(s); return
        A, B, D = WAY[s.L]; g = {}; dry = max(0, (k - s.life) / 24)
        for d in range(round(s.n)):
            x, y = s.at(d); w = .8 + 1.5 * soft(d * .7, 1, s.seed) + 1.3 * (d > s.long - 5) * (s.n >= s.long - 1) + (d % 17 < 4) * .8
            for b in range(-3, 4):
                if abs(b) <= w and noise2(d, b, s.seed) >= dry: g[round(x - s.x), round(y - s.y) + b] = A if b < 0 else B
        if g: sc.flat(Cell({**{(a, b + 1): D for a, b in g if (a, b + 1) not in g}, **g}, True), s.x, s.y)
        for d, t1 in s.lit.items():
            q = t - t1
            if 0 <= q < 20: x, y = s.at(d); tongue(sc, x, y + 1, 0, (5 + 4 * noise2(d, 2)) * min(1, (q + 1) / 3) * (1 if q < 10 else (20 - q) / 10), 1.8, t, d, HOT[s.L], .3)
def flames(me, s):                                    # draws those that are under way: a tongue leaning into its way, a tail of what it was
    def d(sc, t):
        for i, h in s.away.items():
            if not h: continue
            x, y, up = h[-1]; k = 1 + .7 * s.hot; px = {}; K = curve([(q[0] - x, q[1] - q[2] - y + up - 3) for q in h[-4:]], 16) if len(h) > 1 else []; N = len(K)
            K = [q for q in K if math.hypot(q[0], q[1] + 3) < 15]; N = len(K)
            for j, (p, q) in enumerate(K):
                z = (j + 1) / N; r = 2.2 * z ** 1.3
                for m in range(-3, 4):
                    if abs(m) <= r and (z > .55 or soft(p + x, q + m + y, 4) < z * 1.6): px[round(p), round(q) + m] = HOT[s.L][1] if z > .5 else 'o' if z > .25 else 'r'
            v = h[-1][0] - h[-2][0] if len(h) > 1 else 0; px.update(flame(9 * k, 2.4 * k ** .5, max(-.7, min(.7, -v * .08)), t + i * 3, HOT[s.L], i)); sc.put(Cell(ink(px), True), x, y + 1, lift=up, shadow=False, z=1 + i * .01)
    return d
TURN = {1: (0,), 2: (-34, 30), 3: (-38, 0, 38)}
def front(me, s, ids, x, y, ang, long, met, home, deep=0):      # a pack of flames down one way: who stands on it is struck, his wax spills on, and they run on from him
    c, L = me.c, me.level; old = [w for w in c.web if math.dist((w.x, w.y), (x, y)) < 7 and abs((w.ang - ang + 180) % 360 - 180) < 9]; w = max(old, key=lambda w: w.long) if old else None
    if w and w.long >= long: long = w.long; w.t0 = c.t - 8
    else: w = Way(c, L, x, y, ang, long)
    H_ = []; d = 0; trail = list(home)
    while d < long:
        d = min(long, d + 10); w.n = max(w.n, d); X, Y = w.at(d); H_.append((X, Y, 7 * abs(math.sin(d / 19 * math.pi)))); trail.append((X, Y)); [w.lit.__setitem__(z, c.t) for z in range(int(max(0, d - 10)) // 8 * 8, int(d), 8)]
        for k, i in enumerate(ids): s.away[i] = H_[:max(1, len(H_) - k)][-6:]
        yield
        for f in c.foes:
            if f.hidden or f in met or abs(f.x - X) > 8 or abs(f.y - Y) > 7: continue
            met.append(f); way = 1 if math.cos(math.radians(ang)) >= 0 else -1; strike(me, s, f, .9 * way, up=1.7 + .5 * s.hot)
            for q in range(2 if not f.big else 13):     # up on it; on a big one round and round it, and each bites
                for k, i in enumerate(ids): z = q * .9 + k * math.tau / len(ids); s.away[i] = [*s.away[i], (f.x + (7 if f.big else 3) * math.cos(z), f.y + 1 + 2 * math.sin(z), f.lift + (5 + q * 1.6 if f.big else f.high + 3 + q))][-6:]
                if f.big and q % 4 == 3: f.flash = 1; c.burst('ember', f.x, f.y + 1, 6 + q, 4, 1.4, lift=1.2, life=12)
                yield
            if deep < (3, 2, 2)[L - 1] and not f.big:
                A = TURN[L][:len(ids)]; G = [ids[j::len(A)] for j in range(len(A))]
                for a, g in list(zip(A, G))[1:]: c.go(front(me, s, g, f.x, f.y, ang + a, long * .62, met, trail, deep + 1))
                yield from front(me, s, G[0], f.x, f.y, ang + A[0], long * .62, met, trail, deep + 1); return
            d = long; break
    back = trail[::-1]; drag = [f for f in met if L == 3 and not f.hidden and not f.big and abs(f.x - trail[-1][0]) < 26 and not getattr(f, 'drawn', 0) == s.blow]
    for f in sorted(drag, key=lambda f: abs(f.x - s.x)): f.drawn = s.blow; w = 1 if f.x > s.x else -1; m = sum(1 for g in c.foes if g is not f and getattr(g, 'drawn', 0) == s.blow and (g.x > s.x) == (w > 0)); f.goal = (s.x + 30 if w > 0 else me.x - 24) + w * 17 * m
    for q in range(0, len(back), 2 if len(back) > 7 else 1):                  # home the same way; at level 3 the black wax comes with them, and who sticks in it
        X, Y = back[q]
        for k, i in enumerate(ids): s.away[i] = [*s.away[i], (X, Y, 3 + 3 * (q % 2))][-6:]
        for f in drag:
            dx = f.goal - f.x if (f.goal - f.x) * (f.x - s.x) < 0 else 0
            f.vx *= .3
            if abs(dx) > 3: f.vx = max(-8, min(8, dx * .6)); f.stunned = max(f.stunned, 8); c.t % 2 or rut(c, f.x, f.y, 3)
        yield
    for f in drag: f.vx *= .2
    for k, i in enumerate(ids): c.go(rise(s, i, X, Y, k))
def rise(s, i, X, Y, late):                           # up the shaft and onto its wick
    yield from wait(late // 2); n = 5
    for q in range(1, n + 1): x, y = s.wicks()[i]; k = q / n; s.away[i] = [*s.away.get(i, []), (lerp(X, s.x + x, k), lerp(Y, s.y, k), lerp(3, -y, EASE['out'](k)) + 3 * math.sin(k * math.pi))][-6:]; yield
    s.away.pop(i, None); s.flare = max(s.flare, .7); x, y = s.wicks()[i]; s.c.burst('ember', s.x + x, s.y, -y, 2, 1, lift=1, life=10)
def leap(me, s, n=0, on=False):                                 # light: up with it, and all of him down on its foot
    c, L = me.c, me.level; keys.tap('light'); s.blow = c.t; s.free = False; hi = 6 + 2 * n; m = 7 + n
    up = (P(sink=0, lean=-.12, tilt=-5, near=(9, -13), far=(9, -15), feet=((-3, 0), (3, 0))), P(sink=1, lean=-.34, head=(-1, 0), tilt=-12, near=(7, -13), far=(7, -15), feet=((-5, 0), (2, 0))), P(sink=0, lean=-.05, head=(0, -1), tilt=-14, near=(8, -17), far=(8, -18), feet=((-2, 0), (2, 0))))[n]
    dn = (P(sink=3, lean=.3, head=(1, 1), tilt=14, near=(10, -6), far=(10, -9), feet=((-4, 0), (4, 0))), P(sink=3, lean=.55, head=(1, 2), tilt=20, near=(11, -7), far=(11, -9), feet=((-7, 0), (4, 0))), P(sink=4, lean=.62, head=(2, 3), tilt=26, near=(11, -3), far=(11, -6), feet=((-8, 0), (5, 0))))[n]
    a = s.tilt; b = (-3, -16, 0)[n]
    def lift():
        for i in range(m): q = EASE['out']((i + 1) / m); s.up = hi * q; s.tilt = lerp(a, b, q); yield
    c.go(lift()); yield from me.play(Key(up, m, -1)); yield
    for i in range(3): q = EASE['into']((i + 1) / 3); s.up = hi * (1 - q); s.tilt = lerp(b, 0, q); me.p = up.mix(dn, q); yield
    s.up = 0; c.stop = 2; c.thud(s.x, s.y + 1, .7 + .2 * n); c.jolt = max(c.jolt, 3 + n); N = len(WICK[L]); W = s.wicks(); foot = (s.x, s.y + 2); ids = list(range(N)); s.away = {i: [(s.x + x, s.y, -y)] for i, (x, y) in enumerate(W)}; s.left = max(.12, s.left - COST)
    for q in range(1, 5):                             # they jump off the wicks
        k = q / 4
        for i, (x, y) in enumerate(W): s.away[i].append((lerp(s.x + x, foot[0] + 6 * s.face, k), lerp(s.y, foot[1], k), lerp(-y, 0, k * k) + 7 * math.sin(k * math.pi)))
        yield
    c.lit(s.x, s.y, 26 + 6 * L); long = REACH[L] * (.36 + .64 * (s.left + COST)); A = {1: (0,), 2: (0, 180), 3: (0, 180)}[L]; G = [ids] if L == 1 else [ids[:N * 3 // 5 + 1], ids[N * 3 // 5 + 1:]]; met = []
    for a, g in zip(A, G): c.go(front(me, s, g, *foot, a if s.face > 0 else 180 - a, long * (1 if a == 0 else .9), met, [foot]))
    for i in range(70):
        me.tremble = i % 2 * (i > 6); yield
        if not s.away: break
    me.tremble = 0; s.kick(3); s.free = True
    if on: return
    yield from me.play(Key(P(sink=0, lean=-.15, head=(-1, 0), tilt=-7, near=(8, -11), far=(8, -14)), 3, 0, 'out'), Key(me.rest, 5, (0, 1, 1)[n] - 0, 'both')); calm(me, s)

# b: hauled round on its foot
def drop(me, s, x, y, up, tx, ty, r=5, n=9, met=None):  # a burning lump on its way: who it comes down on has it, else the grass burns there
    c, L = me.c, me.level; seed = random.randrange(40)
    def fly(k, sc):
        q = (k + 1) / n; X, Y, U = lerp(x, tx, q), lerp(y, ty, q), lerp(up, 0, q ** 1.6) + 7 * math.sin(q * math.pi); vx, vy = (tx - x) / n, (ty - y) / n + (up / n - 7 * math.cos(q * math.pi) * math.pi / n); px = {}
        for j in range(12): z = j / 12; w = 2.6 * (1 - z); [px.__setitem__((round(-vx * z * 1.6), round(-vy * z * 1.6) + b), HOT[L][0] if z < .25 else 'o' if z < .6 else 'r') for b in range(-round(w), round(w) + 1)]
        px.update({(a, b): LUMP[L][0] if a + b < 0 else LUMP[L][1] for a in range(-2, 3) for b in range(-2, 3) if a * a + b * b < 5.5}); sc.put(Cell(ink(px), True), X, Y, lift=U + 1, shadow=False, z=.5)
    fx(c, n, fly)
    def land():
        yield from wait(n); on = [f for f in c.foes if not f.hidden and abs(f.x - tx) < 10 and abs(f.y - ty) < 7 and (met is None or f not in met)]; c.burst(LUMP[L], tx, ty, 1, 4, 1.1, lift=1, shape='chip', rest=18, life=14, bounce=0, streak=0)
        for f in on[:1]: met is not None and met.append(f); strike(me, s, f, 1.3 * (1 if f.x > s.x else -1), up=1.6, dead=6); return
        s.fires.append((tx, ty, c.t + 50)); fireground(c, tx, ty, r, 2 + (r > 5), 50 + random.randrange(12), HOT[L], hit=lambda f: getattr(f, 'burning', 0) or burn(c, f, 1, HOT[L]))
    c.go(land())
def round_(me, s, turns=1, carry=0, n=17):            # light: he hangs his weight on the shaft and it comes round; carry: it takes him along, half way about it
    c, L = me.c, me.level; keys.tap('light'); s.grab = False; s.free = False; side = 1 if me.x < s.x else -1; q0 = 180 if side > 0 else 0; r = abs(me.x - s.x); my = me.y; y0 = s.y; met = []; K = {1: 6, 2: 12, 3: 18}[L]
    wind = P(sink=1, lean=.2, head=(1, 0), tilt=8, near=(11, -11), far=(10, -13), feet=((-3, 0), (5, 0))); haul = P(sink=3, lean=-.5, head=(-2, 1), tilt=-14, near=(9, -9), far=(9, -11), feet=((-1, 0), (7, 0)))
    big = [f for f in c.foes if f.big and not f.hidden and abs(f.x - s.x) < 40]; m = 9 if big else 7; c.go(yawed(s, -84 if big else -26, m)); yield from me.play(Key(wind, m, 0, 'out')); s.left = max(.12, s.left - COST); R = 24 + 44 * (s.left + COST); a = s.yaw; done = 0; W = len(WICK[L])
    if big: yield from jam(me, s, big[0], haul, a); return
    for i in range(n):
        t = (i + 1) / n; q = EASE['both'](t) if turns == 1 else EASE['both'](t ** .85); s.yaw = lerp(a, 360 * turns, q); s.smear = 4; s.fan = math.sin(min(1, t * 1.15) * math.pi) ** .6 if t < .87 else s.fan * .7; s.flare = .5
        if L == 3: s.tilt = 23 * math.sin(t * math.pi) ** .5; s.az = s.yaw
        if carry:
            z = math.radians(q0 + 180 * q); me.x = s.x + math.cos(z) * r; me.y = my + math.sin(z) * 9; d = (q0 + 180 * q) % 360; me.dir = 'right' if 130 < d < 235 else 'down' if 235 <= d < 305 else 'left' if d >= 305 or d < 50 else 'up'; me.p = haul if me.dir in ('right', 'left') else P(sink=2, near=(-3, -6) if me.dir == 'down' else (3, -9), far=(3, -6) if me.dir == 'down' else (-3, -9), tilt=0)
            if i % 2: c.dust(me.x, me.y, 4, 1 if math.sin(z) > 0 else -1); rut(c, me.x, me.y, 2)
        else: me.p = wind.mix(haul, EASE['out'](min(1, t * 2.4)))
        while done < K and .12 + .62 * done / K < q:     # each lump leaves when an arm points where it goes
            d = 360 * done / K + (0 if s.face > 0 else 180); z = math.radians(d); j = min(range(W), key=lambda j: -math.cos(z) * s.spots()[j][0] - math.sin(z) * s.spots()[j][2]); x, y, _ = s.spots()[j]; R_ = R * (.94 + .12 * noise2(done, turns)); drop(me, s, s.x + x, s.y, max(4, -y), s.x + math.cos(z) * R_, s.y + 3 + math.sin(z) * R_ * .44, 5 + (L == 3) + 1.5 * s.hot, 8, met); done += 1
        for f in c.foes if L > 1 else ():               # 2 its curtains, 3 the rim of its wheel come low over who is near
            if not f.hidden and f not in met and any(math.hypot(s.x + x * 1.25 - f.x, (s.y + d * .45 - f.y) * 1.6) < 11 for x, _, d in s.spots()): met.append(f); strike(me, s, f, 2.6 * (1 if f.x > s.x else -1), up=2, dead=7)
        yield
    s.yaw = 0; s.az = None; s.fan = 0; s.tilt = 0 if L == 3 else s.tilt; c.thud(s.x, s.y + 1, .4)
    if carry: me.dir = 'right' if side < 0 else 'left'; me.x = s.x - r * (1 if side < 0 else -1); me.y = my
    s.vt = 3; s.free = True; yield from me.play(Key(P(sink=2, lean=.25, head=(1, 1), tilt=12, near=(9, -9), far=(9, -11), feet=((-5, 0), (4, 0))), 5, 0, 'out'), Key(me.rest, 6, 0, 'both')); calm(me, s); s.grab = side < 0 or not carry
def yawed(s, to, n, how='out'):
    a = s.yaw
    for i in range(n): s.yaw = lerp(a, to, EASE[how]((i + 1) / n)); yield
def jam(me, s, f, haul, a):                            # the big one stops it dead: all the wax that would have gone round goes on it
    c, L = me.c, me.level; p0 = me.p
    for i in range(6): t = (i + 1) / 6; s.yaw = lerp(a, 6, t * t); s.tilt = 15 * t * t; s.fan = t; s.smear = 4; me.p = p0.mix(haul, t); yield
    s.smear = 0; c.stop = 3; strike(me, s, f, 1.4, stun=20); me.struck(-1); c.jolt = 5; f.shake = True
    for i in range(16):
        s.yaw = 6 - 6 * (i % 4 < 2); s.tilt = 15 + i * .4; me.tremble = i % 2; s.flare = .8; s.fan = max(.4, 1 - i * .05)
        if i % 4 == 0: x, y = s.wicks()[(i // 4 * 2 + 1) % len(WICK[L])]; clump(c, L, s.x + x, s.y, max(4, -y), f)
        if i % 5 == 2: f.flash = 1; c.burst('ember', f.x - 9, f.y + 1, 16, 5, 1.6, 180, 120, lift=1.6, life=14)
        yield
    f.shake = False; me.tremble = 0; f.stunned = 16; p1 = me.p
    for i in range(9): t = EASE['both']((i + 1) / 9); s.yaw = lerp(6, 0, t); s.tilt = 21 * (1 - t); s.fan = .4 * (1 - t); me.p = p1.mix(me.rest, t); yield
    s.yaw = s.fan = 0; s.grab = True; calm(me, s)

# c: felled, swept, torn up
def bed(me, s, x, y, r=5, n=2, life=58): s.fires.append((x, y, me.c.t + life - 8)); fireground(me.c, x, y, r, n, life, HOT[s.L], hit=lambda f: getattr(f, 'burning', 0) or burn(me.c, f, 1, HOT[s.L]))
def fell(me, s):                                      # light 1: it leans, it hangs, it goes
    c, L = me.c, me.level; keys.tap('light'); s.free = False; s.grab = False; s.fires.clear(); push = P(sink=3, lean=.5, head=(1, 1), tilt=14, near=(10, -11), far=(10, -14), feet=((-8, 0), (3, 0))); let = P(sink=2, lean=.22, head=(1, 1), tilt=16, near=(9, -4), far=(9, -6), feet=((-5, 0), (5, 0)))
    s.az = 0 if s.face > 0 else 180; c.go(tip_(me, s, 13, 9, 'both')); yield from me.play(Key(push, 9, 0, 'out')); yield; big = [f for f in c.foes if f.big and not f.hidden and 0 < (f.x - s.x) * s.face < 60]; to = 47 if big else FLAT[L]; a, y0 = s.tilt, s.yaw; n = 8 if not big else 6
    for i in range(n): t = EASE['into']((i + 1) / n); s.tilt = lerp(a, to, t); s.yaw = lerp(y0, 82 if L < 3 and not big else 0, t); s.smear = 4; me.p = push.mix(let, t); yield
    W = s.spots(); e = s.p3(0, 0, H[L]); x1 = s.x + e[0]; f_ = s.face; c.stop = 3; long = s.left; s.left = max(.12, s.left - COST); s.flare = 1; c.jolt = 5 + L
    if big: strike(me, s, big[0], 1.2 * f_, stun=26); [clump(c, L, s.x + x, s.y, -y, big[0]) for x, y, _ in W[1:4]]; c.lit(x1, s.y, 30); yield from me.play(Key(let, 4)); return
    c.thud(x1, s.y + 2, .9 + .1 * L); c.thud(s.x + e[0] * .5, s.y + 1, .5); c.lit(x1, s.y, 34 + 4 * L, 4)
    for f in c.foes:
        if not f.hidden and -4 < (f.x - s.x) * f_ < abs(e[0]) + 14 and abs(f.y - s.y) < 11: strike(me, s, f, .7 * f_, .5 * (1 if f.y > s.y else -1), up=2)
    for x, y, d in W[::(1, 2, 3)[L - 1]]: bed(me, s, s.x + x, s.y + (d * .5 if L < 3 else 2), 4.5, 1)
    if L < 3:                                          # what was still long flies on: a row ahead of it
        for i in range(round(1 + 2 * long)): drop(me, s, x1, s.y, 7, x1 + f_ * (13 + 11 * i), s.y + 2 + (0 if L == 1 else (-1, 1, 0)[i % 3] * 3), 5, 5 + 2 * i, None)
        for i in range(4): s.tilt = FLAT[L] - (5, 3, 1, 0)[i]; yield
    else: yield from roll(me, s, x1, 12 + 24 * long)
    yield from me.play(Key(let, 4))
def roll(me, s, x1, far):                              # level 3: the wheel jumps off its trunk, rolls on as far as its chain lets it, and comes back
    c = me.c; f_ = s.face; y = s.y + 2; s.loose = W = dict(x=x1, y=y, a=0, wide=.3); met = []; n = 13; r = 15
    for i in range(2 * n):
        t = (i + 1) / n; k = EASE['out'](t) if t <= 1 else 1 - EASE['into'](t - 1); nx = x1 + f_ * (far * k); W['a'] += (nx - W['x']) / r; W['x'] = nx; W['wide'] = min(1, .3 + i * .25, .3 + (2 * n - 1 - i) * .25); s.smear = 3
        if i % 2 == 0 and t < 1.05: bed(me, s, nx, y + 1, 5, 2, 62)
        for f in c.foes:
            if not f.hidden and (f, t > 1) not in met and abs(f.x - nx) < 15 and abs(f.y - y) < 10 and (f.got == 0 or t > 1 or len(met) == 0 or all(m[0] is not f for m in met)): met.append((f, t > 1)); strike(me, s, f, (1.6 if t <= 1 else -1.2) * f_, 1.1 * (1 if f.y > y else -1), up=2.2)
        if i == n: c.jolt = 4; me.struck(1)
        yield
    s.loose = None; s.T.clear(); c.thud(x1, y, .5)
def upright(me, s, n=13):                              # no second press: he hauls it up again, slowly
    a, y0 = s.tilt, s.yaw; p = me.p; pull = P(sink=3, lean=-.45, head=(-1, 1), tilt=-10, near=(9, -9), far=(9, -11), feet=((0, 0), (7, 0)))
    for i in range(n): t = EASE['both']((i + 1) / n); s.tilt = lerp(a, 0, t); s.yaw = lerp(y0, 0, t); me.p = p.mix(pull, min(1, t * 2.5)); yield
    s.az = None; s.yaw = 0; s.grab = True; c = me.c; c.thud(s.x, s.y + 1, .3); yield from me.play(Key(me.rest, 6, 0, 'both')); calm(me, s)
def sweep(me, s):                                     # light 2: low round over the grass, he is the post it turns on
    c, L = me.c, me.level; keys.tap('light'); f0 = s.face; g = P(sink=4, lean=.3, head=(1, 2), tilt=14, near=(9, -4), far=(9, -6), feet=((-5, 0), (5, 0))); yield from me.play(Key(g, 5, 0, 'out')); haul = P(sink=4, lean=-.4, head=(-1, 1), tilt=-8, near=(9, -5), far=(9, -7), feet=((-2, 0), (7, 0))); y0 = s.y; a0 = 0 if f0 > 0 else 180
    for i in range(4): s.az = a0 + (i % 2) * 2; me.p = g.mix(haul, (i + 1) / 4); me.tremble = i % 2; yield
    me.tremble = 0; n = 15; s.left = max(.12, s.left - COST); met = []; caught_ = []; R = s.gap + FOOT[L] + H[L] + 6; mx = me.x
    for i in range(n):
        t = (i + 1) / n; q = EASE['both'](t ** 1.25); az = a0 + 180 * q * f0; s.az = az; me.x = mx + 22 * f0 * q; z = math.radians(az); s.x = me.x + math.cos(z) * s.gap; s.y = me.y - 2 + math.sin(z) * s.gap * .5; s.smear = 4; s.flare = .5; d = az % 360; me.dir = 'right' if d < 48 else 'down' if d < 132 else 'left'; me.p = haul if me.dir != 'down' else P(sink=3, near=(-3, -4), far=(3, -4))
        if i % 2: e = s.p3(0, 0, H[L] - 6); bed(me, s, s.x + e[0], s.y + e[2] * .5, 4.5, 1 + (L > 1), 62 - i); c.burst('turf', s.x + e[0], s.y + e[2] * .5, 1, 4, 1.8, lift=1.4, shape='leaf', rest=14, glow=False)
        for f in c.foes:
            if f.hidden or f in met: continue
            b = math.degrees(math.atan2((f.y - me.y) * 2, f.x - me.x)) % 360; r = math.hypot(f.x - me.x, (f.y - me.y) * 2)
            if r < R + 10 and abs((b - az + 180) % 360 - 180) < 13:
                met.append(f)
                if L == 2 and r > 28 and not f.big: strike(me, s, f, .1, up=0, stun=40); caught_.append((f, r))
                else: strike(me, s, f, -1.2 * math.sin(z) + .4 * math.cos(z), .4 * math.cos(z), up=2, dead=7); bed(me, s, f.x + 2 * math.cos(z), f.y + 1, 5, 2, 64)
        for f, r in caught_: w = math.radians(az + 9); f.x = me.x + math.cos(w) * r; f.y = me.y + math.sin(w) * r * .5; f.vx = f.vy = 0; f.lift = 2; f.stunned = 40; f.turn = 0
        yield
    s.face = -f0; s.yaw = 82 if L < 3 else 0; c.thud(s.x + s.p3(0, 0, H[L])[0], s.y + 2, .5); s.y = me.y - 2; me.dir = 'left' if f0 > 0 else 'right'; s.hooked = [f for f, _ in caught_]; yield from me.play(Key(P(sink=4, lean=.2, head=(1, 2), tilt=12, near=(9, -4), far=(9, -6), feet=((-4, 0), (5, 0))), 4))
def tear(me, s, big=None):                            # light 3: up with it, and every fire that lies there goes up as well
    c, L = me.c, me.level; keys.tap('light'); f_ = s.face; low = P(sink=4, lean=.4, head=(1, 2), tilt=18, near=(10, -3), far=(10, -5), feet=((-4, 0), (6, 0))); pull = P(sink=2, lean=-.6, head=(-2, 0), tilt=-20, near=(8, -12), far=(8, -14), feet=((1, 0), (8, 0))); yield from me.play(Key(low, 7, 0, 'out')); me.tremble = 1; yield; yield; me.tremble = 0
    a, y0 = s.tilt, s.yaw; s.left = max(.12, s.left - COST); n = 7; met = []; live = [q for q in s.fires if q[2] > c.t] if not big else []; hook = list(getattr(s, 'hooked', []))
    for i in range(n):
        t = EASE['into']((i + 1) / n); s.tilt = lerp(a, -14, t); s.yaw = lerp(y0, 0, t); s.smear = 5; s.flare = 1.4; me.p = low.mix(pull, t)
        for f in hook: e = s.p3(0, 0, H[L] - 4); f.x = s.x + e[0]; f.lift = max(1, -e[1]); f.stunned = 30
        if i == 3:
            c.jolt = 5 + L; c.lit(s.x, s.y, 44, 6)
            for j, (x, y, _) in enumerate(live): pillar(c, L, x, y, j % 4, 1 + .12 * L)
            for f in c.foes:
                if not f.hidden and f not in met and f not in hook and (any(abs(f.x - x) < 11 and abs(f.y - y) < 10 for x, y, _ in live) or 0 < (f.x - s.x) * f_ < H[L] + 14 and abs(f.y - s.y) < 9): met.append(f); strike(me, s, f, .8 * (1 if f.x > me.x else -1), up=3.4, dead=8)
        yield
    for f in hook: f.y += 1; strike(me, s, f, -3.2 * f_, up=2.6, dead=11, stun=40); f.spin = 20 * f_
    s.hooked = []; s.fires.clear(); s.az = None; s.yaw = 0; c.stop = 2; s.vt = 2; s.free = True; yield from me.play(Key(pull, 6)); c.thud(s.x, s.y + 1, .6); s.grab = True; yield from me.play(Key(me.rest, 9, 0, 'both')); calm(me, s)
def pillar(c, L, x, y, wait_, size):                  # a fire goes up: tall, thin, torn off its ground
    seed = random.randrange(40); n = 17
    def d(k, sc): t = k / n; h = (30 * size) * math.sin(min(1, t * 1.9) * math.pi / 2) * (1 if t < .5 else 1 - (t - .5) * 1.2); sc.put(Cell(ink(flame(max(4, h), 4.2 * (1 - .6 * t), .05, c.t + seed, HOT[L], seed)), True), x, y + 1, lift=max(0, t - .45) * 40, shadow=False, z=.6)
    fx(c, n, d, wait_); c.burst('ember', x, y, 6, 4, 1.2, lift=3, life=22)

def rest_(me, s, n=24): keys.say('heavy held, as before: long again'); yield from me.stand(3); [setattr(w, 'back', me.c.t + (0 if abs(w.x - s.x) > 9 else 6)) for w in getattr(me.c, 'web', ())]; yield from drawup(me, s, me.level); yield from me.stand(8); keys.say()
def foes_(c, *Q): return [come(c, *q) for q in Q]
def a(L):
    c, me, s = begin(L, 60 if L > 1 else 66, 70); c.web = []; c.each.append(flames(me, s)); X, Y = me.x, me.y
    def go():
        keys.say('light: he rams its foot down'); foes_(c, (198, Y, (X + 50, Y), 26, 1)); yield from me.stand(27); yield from leap(me, s, 0); keys.say('the flames run the wax, and come home')
        if L == 1: foes_(c, (198, 60, (X + 40, Y - 2), 24, 2), (202, 66, (X + 74, Y + 2), 24, 2), (-20, 62, (X - 48, Y), 34, 1))
        if L == 2: foes_(c, (198, 60, (X + 42, Y), 24, 3), (204, 42, (X + 66, Y - 12), 24, 3), (204, 84, (X + 68, Y + 11), 24, 3), (-20, 62, (X - 30, Y), 34, 2))
        if L == 3: foes_(c, (198, 60, (X + 48, Y), 24, 3), (204, 42, (X + 72, Y - 13), 24, 3), (204, 84, (X + 74, Y + 12), 24, 3), (-20, 62, (X - 32, Y), 26, 3))
        yield from me.stand(20 if L > 1 else 14); keys.say(('who is hit spills wax: they run on from it', 'who is hit spills wax two ways: they fork', 'coming home, the black wax drags them in')[L - 1]); yield from me.stand(8); yield from leap(me, s, 0, True)
        if L == 1: yield from about(me, s); keys.say('shorter: not as far, but hotter')
        else: keys.say('shorter: not as far, but hotter')
        yield from leap(me, s, 1, True)
        if L == 1: yield from about(me, s)
        keys.say('old wax still lies: they run that as well'); yield from leap(me, s, 2); yield from me.stand(8); yield from rest_(me, s)
    return film(c, go())
def b(L):
    c, me, s = begin(L, 74, 62 if L < 3 else 65); X, Y = s.x, me.y; at = [0]
    def go():
        keys.say('light: he hauls it round on its foot'); foes_(c, (198, Y, (X + 66, Y + 3), 26, 1)); yield from me.stand(27); yield from round_(me, s); keys.say('its wax falls in a ring, and burns there'); 
        foes_(c, (198, 48, (X + 57, Y + 3), 26, 2), (-20, 68, (X - 57, Y + 3) if L == 1 else (X - 50, Y + 14), 30, 3), *(((198, 84, (X + 29, Y + 25), 34, 3),) if L > 1 else ()), *(((-20, 40, (X - 44, Y - 14), 36, 2),) if L > 2 else ()))
        yield from me.stand(32); yield from round_(me, s); F = [f for f in c.foes if not f.hidden]
        for f in F: f.way = lambda f=f: (X + (1 if f.x > X else -1) * (24 + 44 * at[0]), Y + 3) if L == 1 else (X + (38 if f.x > X else -31 - 3 * (f.y > Y + 6)), Y + (12 if f.y > Y + 6 else -8 if f.y < Y - 5 else 2)); f.speed = 1.3; f.stunned = 6
        at[0] = s.left
        keys.say('shorter: the next ring falls closer'); yield from me.stand(12); yield from round_(me, s, 1, 1, 18); at[0] = s.left; keys.say(('it takes him along, dead weight that he is', 'its curtains fly out and whip who is near', 'its wheel dips: the rim burns who is near')[L - 1]); yield from me.stand(8); yield from round_(me, s, 2, 1, 25); yield from me.stand(8); yield from rest_(me, s)
    return film(c, go())
def c_(L):
    c, me, s = begin(L, 54, 62); X, Y = me.x, me.y
    def go():
        keys.say('light: he fells it like a tree'); foes_(c, (198, 57, (X + 58, Y - 1), 26, 1)); yield from me.stand(27); yield from fell(me, s); keys.say(('a row of fire where the candles strike', 'a row of fire where the candles strike', 'its wheel rolls on, as far as its chain')[L - 1]); yield from wait(4)
        foes_(c, (198, 52, (X + (52 if L < 3 else 60), Y - 3), 24, 2 if L < 3 else 3), (204, 60, (X + 76, Y + 2), 24, 2), (130, 114, (X + 35, Y + 25), 30, 2), (-20, 60, (X - 34, Y + 2), 34, 2)); yield from upright(me, s); yield from me.stand(8); keys.say('again, and it lies: press on'); yield from me.stand(6); yield from fell(me, s); keys.say(('then low round over the grass', 'its arms rake up whom they catch', 'then low round, wheel and all')[L - 1]); yield from sweep(me, s); keys.say('torn up: every fire goes up with it'); yield from tear(me, s); yield from me.stand(6); yield from about(me, s, 11); yield from back_(me, X, 2); keys.say('heavy held, as before: long again'); yield from drawup(me, s, L); yield from me.stand(10); keys.say(); yield from me.stand(6)
    return film(c, go())
def abig(L):
    c, me, s = begin(L, 60, 70); c.web = []; c.each.append(flames(me, s)); X = me.x
    def go():
        b = come(c, 200, 64, (X + 50, 71), 40, 9, True); keys.say('too heavy to throw'); yield from me.stand(42); yield from leap(me, s, 0); keys.say('so the flames climb it, each one bites'); yield from me.stand(8); me.struck(-1); yield from leap(me, s, 1); keys.say('every blow leaves more wax on it'); yield from me.stand(6); b.last = 3; yield from leap(me, s, 2); yield from me.stand(10); yield from rest_(me, s)
    return film(c, go())
def bbig(L):
    c, me, s = begin(L, 74, 60); X = s.x
    def go():
        b = come(c, 200, 62, (X + 27, 61), 40, 9, True); keys.say('too heavy: it stops the stand dead'); yield from me.stand(42); yield from round_(me, s); keys.say('all the wax for the ring goes on it'); yield from me.stand(8); me.struck(-1); yield from round_(me, s); yield from me.stand(8); b.last = 3; yield from round_(me, s); yield from me.stand(10); yield from rest_(me, s)
    return film(c, go())
def cbig(L):
    c, me, s = begin(L, 60, 60); X = me.x
    def go():
        b = come(c, 200, 60, (X + 47, 59), 40, 9, True); keys.say('too big to fell: it falls on its back'); yield from me.stand(42); yield from fell(me, s); yield from wait(6); keys.say('he leans on: it burns there'); yield from lean_(me, s, b); keys.say('torn up under its chin'); b.last = 3; yield from tear(me, s, b); yield from me.stand(8); yield from rest_(me, s)
    return film(c, go())
def lean_(me, s, b):                                  # light 2 on a big one: he puts his weight on the foot end, it grinds down its back
    c, L = me.c, me.level; keys.tap('light'); s.left = max(.12, s.left - COST); p = P(sink=3, lean=.62, head=(2, 2), tilt=20, near=(11, -10), far=(11, -12), feet=((-8, 0), (3, 0))); yield from me.play(Key(P(sink=1, lean=-.1, near=(8, -9), far=(8, -11), feet=((-5, 0), (3, 0))), 6, -1), Key(p, 4, 3, 'into')); strike(me, s, b, .6 * s.face, stun=30); c.stop = 2; b.shake = True; t0 = s.tilt
    for i in range(22):
        s.tilt = t0 + 9 * EASE['both'](i / 21) + (i % 4 < 2); s.flare = .9; me.tremble = i % 2; b.sq = 1 - .1 * EASE['both'](min(1, i / 8))
        if i % 6 == 1: x, y = s.wicks()[i // 6 % 5]; clump(c, L, s.x + x, s.y, max(4, -y), b); b.flash = 1; c.burst('ember', s.x + x, s.y + 2, -y, 5, 1.8, lift=1.5, life=14)
        yield
    b.shake = False; b.sq = 1; me.tremble = 0
SCENES = dict(a=a, b=b, c=c_, a_big=abig, b_big=bbig, c_big=cbig); LEVELS = {'a_big': (2,), 'b_big': (2,), 'c_big': (2,)}
