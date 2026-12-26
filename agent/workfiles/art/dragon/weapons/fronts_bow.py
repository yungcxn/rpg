# fronts_bow.py: the blade of set c, the Sickle: one whole bow of fire on the grass, thin, pointed at both ends, white where it cuts, combed back in rags where it was. cross: two of them as an X, the blast in it.
# Turned: the held one, the same length all through, turned step by step about his jaws, a burnt fan where it went. fly: a small one an end throws off
from fronts_pack import *
SQ = .46                                                 # how flat a circle lies on the grass
class Blade:
    """at(k) -> its ground line, k 0 .. 1 an array, (n, 2). tail .. head of it burns. back: the side its rags stream to, +1 the right hand of its way. W half as thick as it is, H how high it stands"""
    def __init__(s, c, at, W=4., H=9., seed=0, back=1, hard=False, cuts=True): s.c, s.at, s.W, s.H, s.seed, s.back, s.hard, s.cuts = c, at, W, H, seed, back, hard, cuts; s.tail = 0.; s.head = .06; s.gone = False; s.met = set(); s.way = 1; s.drag = 1.; s.mark = 0.; c.each.append(s.draw)
    def draw(s, sc, t):
        if s.gone or s.head - s.tail < .03: return
        c = s.c; k = np.linspace(s.tail, s.head, 130); P = s.at(k); D = np.gradient(P, axis=0); D[:, 1] /= SQ; D /= np.maximum(np.hypot(*D.T), 1e-6)[:, None]; B = np.stack([-D[:, 1], D[:, 0] * SQ], 1) * s.back; L = np.hypot(*np.diff(P, axis=0).T).sum()
        q = (k - s.tail) / (s.head - s.tail); q = np.sin(np.pi * np.clip(q, 0, 1) ** .85) ** .62; l = k * np.hypot(*np.diff(s.at(np.linspace(0, 1, 40)), axis=0).T).sum(); w, h = s.W * q * min(1, L / 34), s.H * q * min(1, L / 34); px = {}
        for v in np.linspace(1.3, 0, 26):               # from the rags to the edge, the edge last. every rag its own length, bent back along the blade
            m = l + 17 * v ** 1.6; m = m + 9 * vn(m / 13. + s.seed, np.full_like(m, 3.)); n = fl_(m / 8.6 + 40); f = m / 8.6 + 40 - n; own = RAG[(n * 7 + s.seed * 13) % 211]; e = (.5 + .34 * vn(m / 17. + 9 + s.seed, np.full_like(m, 1.))) * (.62 + own * own * 1.5) * (1 - np.abs(2 * f - .8 - .4 * own).clip(0, 1.3) ** 2 * .5) + .12 * np.sin(t * .55 + n * 2.1); X = P[:, 0] + B[:, 0] * w * 1.7 * s.drag * v; Y = P[:, 1] + B[:, 1] * w * 1.7 * s.drag * v - h * v ** 1.2
            z = v / np.maximum(e, .1) + .22 * (vn(l / 3.1 + v * 4 + 60, np.full_like(l, v * 3 + t * .3 + s.seed)) - .5)
            for x, y, u, o, i in zip(fl_(X), fl_(Y), z, v < e, q):
                if o: px[int(x), int(y)] = 'W' if u < .24 * i - .04 and c.lv > 1 else 's' if u < .2 + .2 * i else 'o' if u < .74 else 'r'
        for x, y, r in zip(P[:, 0], P[:, 1], w):        # the edge itself: solid from end to end
            for b in range(0, 1 + (r > .6 * s.W)): px[fl(x), fl(y) + b] = 'W' if c.lv > 1 and r > .72 * s.W else 's' if r > .3 * s.W else 'o'
        lo = {(a, b + 1): 'w' for a, b in px if (a, b + 1) not in px}; px = {**lo, **px}; G = {}
        y_ = P[:, 1]; lines = np.linspace(y_.min() - .1, y_.max(), 4)
        for (a, b), z in px.items(): i = int(np.abs(P[:, 0] - a).argmin()); G.setdefault(int(np.searchsorted(lines, y_[i])), {})[a, b] = z
        for i, g in G.items(): Y = lines[min(i, 3)]; sc.put(Cell({(a, b - fl(Y)): z for (a, b), z in g.items()}, True), 0, Y, shadow=False, z=1)
        for i in range(8, 130, 28): c.shine.lamp(P[i, 0], P[i, 1], 15 * q[i] + .1)
        if s.mark is not None and s.head - s.mark > .08: s.mark = s.head; x, y = P[-6]; c.shine.ash(x, y, 9, 2.6, 0, 60)
        t % 2 == 0 and c.rise_('ember', *P[(t * 37) % 120 + 5], 3, 1, 3, .8, 12)
        if s.cuts:
            for f in c.foes:
                if f not in s.met and not f.hidden and f.lift < 8 and np.hypot(P[:, 0] - f.x, (P[:, 1] - f.y) * 1.5).min() < 8: s.met.add(f); bite(c, f, s.way, s.hard)
    def runs(s, n=7, stay=4, out=7):                    # it runs out to its whole length, stands whole, then burns out from where it began
        for i in range(n): s.head = .06 + .94 * EASE['out']((i + 1) / n); yield
        yield from wait(stay)
        for i in range(out): s.tail = ((i + 1) / out) ** 1.4; yield
        s.gone = True
def fl_(v): return np.floor(np.asarray(v) + .5).astype(int)
RAG = np.array([noise2(i, 9, 4) for i in range(211)])
def arc(a, b, belly):                                   # a bowed line from a to b on the ground, its belly to the right hand of its way
    a, b = np.array(a, float), np.array(b, float); d = (b - a) / (1, SQ); n = np.array([-d[1], d[0] * SQ]) / (math.hypot(*d) or 1)
    return lambda k: a + (b - a) * np.asarray(k)[:, None] + n * (belly * np.sin(np.pi * np.asarray(k)))[:, None]
def cross(c, x, y, near=34, far=56, up=21, size=1., blast=None, tips=None, way=1):      # both bows run in from the sides, whole and thin on one frame, past each other: the X, then the blast in it
    Q = [Blade(c, arc((x - near * way, y + e * up * near / far * 1.15), (x + far * way, y - e * up), 5 * e * way), 4.2 * size, 14 * size, 3 + i * 5, e * way, True) for i, e in enumerate((1, -1))]
    Q[1].met = Q[0].met
    for i, q in enumerate(Q): q.way = way; c.go(after(2 * i, q.runs(6, 7 - 2 * i, 8)))
    yield from wait(11); c.jolt = 3 + (size > .9); c.stop = 2; blast and blast(); yield from wait(2)
    if tips: tips(Q)
def takes(c, x, y, r=32):                               # the blast takes all who stand about it, the nearest first, not all at once
    F = sorted((f for f in c.foes if not f.hidden and abs(f.x - x) < r and abs(f.y - y) < 21), key=lambda f: abs(f.x - x)); [c.go(after(1 + 5 * i, later(lambda f=f: bite(c, f, 1 if f.x > x else -1, True)))) for i, f in enumerate(F)]
def bursts(c, x, y, size=1., n=19):                     # the blast in the X: it goes up where they cross and out along the four arms, one tongue leads, the ends torn
    t0 = c.t; c.burst('ember', x, y, 4, 12, 2.6, 270, 170, lift=2.2, life=20)
    def d(sc, t):
        k = (t - t0) / n
        if k >= 1: return
        g = min(1, (t - t0 + 1) / 3); m = lambda i: noise2(i, t // 3, 6); S = []
        for i, (a, x1, y1, x2, y2, w, h) in enumerate(((0, -3, -22, 7, -52, 6.5, 1.5), (-5, -13, -13, -11, -33, 4.6, 1.3), (6, 15, -9, 21, -26, 4.4, 1.25), (-7, -19, 5, -33, 7, 3.6, 1.2), (7, 21, 5, 39, 9, 3.8, 1.2), (-4, -18, -7, -30, -13, 3.2, 1.1), (5, 22, -5, 37, -14, 3., 1.1))):
            z = size * g; S.append(((a * z, 1, w * z), (x1 * z, y1 * z, w * .8 * z), ((x2 + 5 * m(i)) * z, (y2 - 6 * m(i + 9)) * z, .5), h))
        px = fire(S, t, 3, HOT[c.lv - 1], max(0, k * 1.7 - .7), 1.1); px and sc.put(Cell(px, True), x, y, shadow=False, z=2); k < .8 and c.shine.lamp(x, y, 34 * size)
    c.each.append(d); c.shine.ash(x, y, 13 * size, 4 * size, 0, 60)
class Turned:
    """held: hilt at his jaws, L long all through. A: the angles it is turned to, each one step of n frames; whoever its step goes over is cut on the frame it stands on him"""
    def __init__(s, c, x, y, L=78, size=1., seed=4, way=1): s.c, s.x, s.y, s.L, s.way, s.n = c, x, y, L, way, 0; s.a = 38.; s.fan = {}; s.size = size; s.blade = b = Blade(c, s.at, 5 * size, 15 * size, seed, 1, True, False); b.mark = None; b.head = 1.; c.each.insert(1, s.burnt)
    def on(s, r, a): q = np.radians(a); return np.stack([s.x + s.way * r * np.cos(q), s.y + r * SQ * np.sin(q)], -1)
    def at(s, k): k = np.asarray(k); return s.on(5 + (s.L - 5) * k, s.a + 21 * np.sin(np.pi * k ** .9))      # bowed back in the middle, the tip goes first
    def lag(s, r): return 21 * math.sin(math.pi * min(1, max(0, (r - 5) / (s.L - 5))) ** .9)
    def seen(s, f): d = (f.x - s.x) * s.way, (f.y - s.y) / SQ; r = math.hypot(*d); return r, math.degrees(math.atan2(d[1], d[0])) - s.lag(r)
    def turns(s, steps=7, n=3, each=None, to=-52., F=()):     # F: the steps move so that one stands on each of them
        A = list(np.linspace(s.a, to, steps + 1)[1:])
        for f in F: g = s.seen(f)[1]; i = int(np.abs(np.array(A) - g).argmin()); A[i] = g
        for i, a in enumerate(A):
            was = s.a; s.blade.drag = 2.6
            for j in range(n):
                if j == 0: s.a = lerp(was, a, .5)
                elif j == 1: s.a = a; s.blade.drag = 1.7; s.sears(was, a); each and each((i + 1) / len(A)); s.cut(was, a)
                else: s.blade.drag = 1.
                yield
    def sears(s, a, b):
        for r in np.arange(16, s.L + 1, .8):
            z = 21 * math.sin(math.pi * ((r - 5) / (s.L - 5)) ** .9)
            for g in np.arange(min(a, b), max(a, b), .8): x, y = s.on(r, g + z); s.fan.setdefault((fl(x), fl(y)), (s.c.t, .62 * float(vn(np.array(r / 2.6 + 30), np.array(g / 34. + 9))) + .38 * float(vn(np.array(r / 7. + 3), np.array(g / 9. + 40))) + .34 * (r / s.L - .62)))
    def cut(s, a, b):
        for f in s.c.foes:
            r, g = s.seen(f)
            if not f.hidden and f not in s.blade.met and r < s.L + 9 and min(a, b) - 1 <= g <= max(a, b) + 1: s.blade.met.add(f); bite(s.c, f, s.way, True); f.vy = -.9
    def burnt(s, sc, t):                                # lines of soot along the way of its tip, they cool and tear
        o = {}
        for q, (t0, p) in s.fan.items():
            k = t - t0 + max(0, t - getattr(s.c, 'heal', 9999)) * 3
            if k > (1 if p < .4 else 4 if p < .47 else 8 if p < .54 else 18 + 170 * (p - .54)): continue
            o[q] = 's' if k < 1 + 5 * (p - .3) else 'o' if k < 2 + 9 * (p - .3) else 'r' if k < 9 or k < 22 and p > .7 else 'k' if p > .62 else 'w'
        o and sc.flat(Cell(o, True), 0, 0)
    def out(s, n=6):
        for i in range(n): s.blade.tail = ((i + 1) / n) ** 1.3 * .98; yield
        s.blade.gone = True
def fly(c, x, y, vx, vy=0., R=15, seed=0, n=15, size=.8, hard=True):      # 3: a small bow, edge ahead, that flies on along the grass
    p = [x, y]; w = 1 if vx > 0 else -1; at = lambda k: np.stack([p[0] + w * R * .75 * (np.cos((np.asarray(k) - .5) * 2.7) - .3), p[1] - w * R * .8 * np.sin((np.asarray(k) - .5) * 2.7)], -1); b = Blade(c, at, 4 * size, 12 * size, seed, 1, hard); b.mark = None; b.way = w; b.head = 1.; b.drag = 1.7
    for i in range(n):
        p[0] += vx * (1 - .5 * i / n); p[1] += vy * (1 - .5 * i / n); i % 3 == 0 and c.shine.ash(p[0], p[1], 8, 2.4, 0, 50)
        if i > n - 6: b.tail += .08; b.head -= .08
        yield
    b.gone = True
def side(c, me, e, both=True, R=36, off=60, n=8, size=1., tip=None, W=None):       # a tap: the bow runs from his breast down one side of them, e -1 the far one
    X, Y = me.x + off * me.f, me.y; a0, a1 = (-26 if both else 8), 150
    def at(k): q = np.radians(a0 + (a1 - a0) * np.asarray(k)); return np.stack([X - me.f * np.cos(q) * R * 1.08, Y + e * np.sin(q) * R * .5], -1)
    b = Blade(c, at, 5.2 * size, 13 * size, 2 + (e > 0) * 5, -me.f); b.way = me.f; c.go(b.runs(n, 3, 9)); tip and c.go(after(n - 1, later(lambda: tip(*at([1.])[0])))); return b
