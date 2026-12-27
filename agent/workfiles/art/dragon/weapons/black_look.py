# black_look.py: four places for the black fire on him, his face his own. a horns, b seams, c ridge, d his shadow. all fire is drawn in his own frame (right, feet at 0), its time goes round in 128 frames
from black_fire import *
OX, OY = 100, 92                                    # where his feet are on a Sheet
def rows_(): return [Sheet(), Sheet()]                # the hind row and the front one, each with a rim of its own, so that licks stay licks
def dark(q, t, gap=.34):
    t = 12 * math.sin(math.tau * t / 128) if not isinstance(q, list) else t
    if isinstance(q, list): o = {p: 'y' if v == 'W' else v for p, v in dark(q[0], t, gap).items()}; o.update(dark(q[1], t, gap)); return o
    return {(a - OX, b - OY): v for (a, b), v in cut(folds(q.black(t, 'W', gap), t), 5).items()}
def tail_of(P, a, b, n): C = red.crv(P); m = len(C) - 1; return [C[fl(m * lerp(a, b, i / max(1, n - 1)))] for i in range(n)]
class Black_(Dragon):
    """kind a b c d. air: how the fire lies, 0 stands up, 1 blown flat back (follows his speed by itself, springs back late); fire: 0 out .. 1 as ever .. more: flares; breath64: 0..1 as he breathes"""
    leap = 0; rate = 1.
    def __init__(s, c, x, y, level, kind, dir='right', rest=None):
        s.kind = kind; s.air = 0.; s.pushed = 0.; s.fire = 1.; s.way_ = []
        s.parts = {}; super().__init__(c, x, y, level, dir, rest); s.part('head', s._scaled); s.shapes.append(s._throat); s.cell()
        s.shadow_ = kind != 'd'
    swell = 0.                                      # 0..1.5 the breath he holds: throat and breast fill
    def _throat(s, o, m, me):
        g = s.swell
        if g > .02 and s.side: (a, b, r), (a1, b1, r1), (a2, b2, r2) = o['neck']; o['neck'] = [(a + .8 * g, b + .3 * g, r + .7 * g), (a1 + 1.1 * g, b1 + .8 * g, r1 + 2.3 * g), (a2 + .4 * g, b2 + .9 * g, r2 + 1. * g)]; x, y, r = o['trunk'][-1]; o['trunk'][-1] = (x + .5 * g, y, r + .6 * g)
    def _scaled(s, px, q, p):                       # where his parts are once his age has shrunk him: z.horn z.neck .. in px
        K = red.K; k = lambda P: [(x * K[0], y * K[1], r * K[2]) for x, y, r in P]; z = gait.types.SimpleNamespace(horn=k(p.horn), tail=k(p.tail), h=q.h, b=q.b)
        if q.side: z.neck, z.trunk, z.head = k(p.neck), k(p.trunk), (round(p.head[0] * K[0]), round((p.head[1] - q.h) * K[1]))
        else: z.head = round((round(p.head) - q.h) * K[1]); z.sh = (p.sh[0] * K[0], (p.sh[1] - q.b) * K[1], p.sh[2] * K[2])
        s.z_ = z
    @property
    def now(s): return s.c.t * s.rate + s.leap
    def tick(s):
        super().tick(); v = abs(s.vx) + abs(s.vy); go = min(1, v / 3.4) * (1 if s.vx * s.f >= 0 else -.5); s.pushed += (go - s.air) * .16; s.pushed *= .66; s.air += s.pushed; s.way_.append((s.x, s.y, s.f)); del s.way_[:-4]
    @property
    def side(s): return s.dir in ('right', 'left')
    def lick(s, q, i, x, y, long, wide, lean=0., stand=-96., flat=-172., shed=True):
        """one flame on him at x y: stands, or is blown back; lean: degrees aside. it swings, and its tip goes off on its own"""
        q = q[i % 2] if isinstance(q, list) else q; t = s.now; long *= s.fire * (1 + .13 * math.sin(math.tau * t * (4, 5, 3)[i % 3] / 128 + i * 2.1)) * (1 + .15 * max(0, s.air)); wide *= min(1.1, .3 + .7 * s.fire)
        if long < 2: return
        way = lerp(stand + lean, flat + lean * .3, max(-.12, min(1.06, s.air))) if s.side else -90 + lean; k = t * (6, 8, 7)[i % 3] / 128 / .06; back = -1 if s.side else 1
        plume(q, x + OX, y + OY, wide, long, k, i * 1.7, bend=(9 * (1 - max(0, s.air)) * back), wave=30 - 12 * max(0, s.air) if s.side else 19, way=way)
        if shed:
            u = (t * (3, 4, 5)[i % 3] / 128 + i * .37) % 1; v = math.radians(way + 14 * back * (1 - s.air)); d = long * (.82 + .7 * u); flame(q, x + OX + math.cos(v) * d, y + OY + math.sin(v) * d, math.degrees(v), long * .34 * (1 - u) ** .6 + 2, wide * .5 * (1 - u) ** .5, .3, 20 * back, 20, i)
    # a: horns and crest
    def cell(s):
        keep = s.under, s.over; s.under = []; s.over = []; c = super().cell(); s.under, s.over = keep; s.seams = set(gait.detail.HOT); s.top = {}
        if s.kind == 'd' or s.fire < .05 or not hasattr(s, 'z_'): return c
        o = {(x * s.f, y): v for (x, y), v in c.px.items()}
        for x, y in o: s.top[x] = min(s.top.get(x, 0), y)
        under, over = dict(a=s._horns, b=s._cracks, c=s._ridge)[s.kind](o); g = dict(under); g.update(o); g.update(over); return Cell({(x * s.f, y): v for (x, y), v in g.items()}, True)
    def _horns(s, o):                               # the horn itself is black, snow on its upper edge; the brow under it is lit pale
        L = s.level; z = s.z_; q = rows_(); C = red.crv(z.horn); m = len(C) - 1; from_ = (.5, .04, .0)[L - 1]; up = -z.h if s.side else z.head
        for f in ((1,) if s.side else (1, -1) if s.dir == 'down' else ()):
            on = {}
            for (x, y), v in o.items():
                if v in 'suwo' and y < C[0][1] + up + 3 and (not s.side or x < z.head[0] + 5 or y < z.head[1] + 1):
                    d, i = min((math.hypot(x - a * f, y - b - up) - r_, i) for i, (a, b, r_) in enumerate(C))
                    if d < 1.2 and i / m >= from_: on[x, y] = 1
            for x, y in on: o[x, y] = 'W' if (x, y - 1) not in on and soft(x * .7, y * .7, 3) > .36 else 'k'
        if L > 1 and s.dir != 'up':
            x0, y0 = z.head if s.side else (0, z.head)
            for (x, y), v in list(o.items()):
                if v == 'r' and o.get((x, y - 1), 'k') in 'kW' and (2 <= x - x0 <= 13 and -1 <= y - y0 <= 5 if s.side else abs(x) < 8 and -1 <= y - y0 <= 4) and noise2(x, y, 4) > .35: o[x, y] = 'e'
        if s.side:
            H = tail_of(z.horn, .1, .95, 4); R = {1: ((3, 11, 2.6), (2, 8, 2.4)), 2: ((3, 18, 3.4), (2, 17, 3.6), (1, 14, 3.4)), 3: ((3, 25, 4.), (2, 22, 4.2), (1, 18, 3.8), (0, 11, 2.8))}[L]
            for i, (j, ln, wd) in enumerate(R): x, y, _ = H[j]; s.lick(q, i, x, y + up + 1, ln, wd, (-56 if L == 1 else -36) - 5 * i)
            if L == 3: [s.lick(q, i + 4, x - r_ - 6, y - r_ - 5, (13, 15, 14, 11)[i], 3., -46) for i, (x, y, r_) in enumerate(tail_of(z.trunk[1:] + z.neck, .30, .92, 4))]      # every point of the crest down to the shoulders
        else:
            H = tail_of(z.horn, .25, .9, 3)
            for i, f in enumerate((-1, 1)):
                for j, ln, wd in {1: ((2, 11, 2.2), (1, 7, 2.)), 2: ((2, 24, 2.5), (1, 16, 2.5), (0, 9, 2.2)), 3: ((2, 30, 2.9), (1, 22, 3.), (0, 13, 2.6))}[L]: x, y, _ = H[j]; s.lick(q, j + i, x * f, up + y + 1, ln * (1 if i else .82), wd, 30 + 7 * j if i else 4 + 5 * j)
            if L == 3: [s.lick(q, 6 + i, x, z.sh[1] - 5, 12, 3., 14) for i, x in enumerate((-13, 13))]
        d = dark(q, s.now); return ({}, d) if s.dir == 'up' else (d, {})
    # b: the cracks
    def _lines(s):                                  # the cracks of his hide: from, over, to
        z = s.z_; L = s.level
        if s.side:
            N, T = red.crv(z.neck), red.crv(z.trunk); n = lambda u, a: (lambda C: (C[0] + a * C[2] * .8, C[1] + a * C[2] * .3))(N[fl(u * (len(N) - 1))]); g = lambda u, a, d=0: (lambda C: (C[0] + a, C[1] + d))(T[fl(u * (len(T) - 1))])
            return [(n(.95, .5), n(.62, .1), n(.3, .7))] + [(g(1, 1, -4), g(1, -3, 1), g(1, 1, 7)), (n(.6, -.7), n(.4, -.2), n(.2, -.6))] * (L > 1) + [(g(.62, -1, -5), g(.6, -5, 0), g(.62, -1, 6)), (g(.2, -1, -4), g(.2, -5, 1), g(.1, 1, 6))] * (L > 2)
        hy, sy = z.head, z.sh[1]; return [((-1, hy + 14), (3, sy + 3), (-1, -8))] + [((-7, sy - 2), (-10, sy + 2), (-7, sy + 8)), ((7, sy - 2), (11, sy + 2), (7, sy + 8))] * (L > 1) + [((-14, sy - 5), (-17, sy + 2), (-15, sy + 9)), ((14, sy - 5), (18, sy + 2), (15, sy + 9))] * (L > 2)
    def _cracks(s, o):
        t = s.now; L = s.level; z = s.z_; S = s._lines(); P = []; puff = .5 + .5 * math.sin(math.tau * t / 64); R = (1.5, 1.8, 2.1)[L - 1] + .7 * puff; at_ = lambda S_, w: [(1 - w) ** 2 * S_[0][j] + 2 * w * (1 - w) * S_[1][j] + w * w * S_[2][j] for j in (0, 1)]
        for S_ in S: P += [at_(S_, k / 12) for k in range(13)]
        P = np.array(P); D = {}
        for (x, y), v in o.items():
            if v == 'k' or (s.side and (x > z.head[0] + 1 and y < z.head[1] + 12 or y > -4)) or (s.dir == 'down' and abs(x) < 9 and y < z.head + 14): continue
            if v in 'os' and ((x, y) in s.seams or v == 'o'): D[x, y] = 'k'; continue
            d = float(np.hypot(P[:, 0] - x, P[:, 1] - y).min()) + (soft(x * .9, y * .9, 6) - .5) * 3.4
            if d < R: D[x, y] = 'k'
            elif d < R + 1 and v in 'ruos': D[x, y] = 'n' if soft(x, y, 9) > .5 else 'w'
        o.update(D)
        if s.side:                                  # each lick is laid over the one behind it: neck, shoulder, flank, haunch, longer as he breathes out, one after the other
            g = {}
            for i, (n, w, ln, wd, lean) in enumerate({1: ((0, .45, 17, 3.2, -28),), 2: ((1, .45, 22, 3.7, -40), (0, .3, 21, 3.6, -22)), 3: ((4, .5, 15, 2.6, -66), (3, .35, 24, 3.1, -46), (1, .3, 27, 3.4, -26), (0, .3, 19, 2.9, -6))}[L]):
                q = Sheet(); x, y = at_(S[n], w); s.lick(q, i, x, y, ln * (.78 + .34 * math.sin(math.tau * t / 64 - .8 * i)) * (1 + (.45, .35, .3)[L - 1] * max(0, s.air)), wd * (1 - .12 * max(0, s.air) * (L > 2)), lean, flat=(-186, -164, -148, -128)[i] if L > 2 else (-164, -148)[i]); g.update({p_: 'k' if v == 'W' and p_[1] > y - wd * .6 and math.hypot(p_[0] - x, p_[1] - y) < wd * 1.8 else v for p_, v in dark(q, t, .28).items()})
            return {}, g
        q = rows_()                                 # from the front and behind they stand up off his shoulders, past his head
        for i, (x, y, ln, wd, lean) in enumerate({1: ((-6, 1, 19, 3., -8), (7, 1, 18, 3., 16)), 2: ((-9, 1, 29, 4., -10), (10, 1, 27, 4., 18)), 3: ((-10, 0, 33, 4.4, -6), (11, 0, 31, 4.4, 14), (-17, 0, 25, 3.8, -14), (18, 0, 25, 3.8, 24))}[L]): s.lick(q, i, x, z.sh[1] + y - 4, ln * (.78 + .34 * math.sin(math.tau * t / 64 - .8 * i)), wd, lean)
        d = dark(q, t, .28); return (d, {}) if s.dir == 'down' else ({}, d)
    # c: the comb down his back
    def _ridge(s, o):
        L = s.level; z = s.z_; q = rows_()
        if s.dir == 'right' or s.dir == 'left':
            nx = (z.neck[-1][0] - 3, -1, 3)[L - 1]; x0 = (-7, -20, -18)[L - 1]; n = (4, 5, 6)[L - 1]
            for i in range(n):
                u = i / (n - 1); x = lerp(x0, nx, u); y = min((s.top.get(fl(x) + d, 0) for d in (-1, 0, 1)), default=0); h = (7 + 3.4 * L) * (.55 + .75 * math.exp(-((u - .55) / .30) ** 2)); s.lick(q, i, x + 1, y + 4 - 3 * max(0, s.air), h, 2.3 + .4 * L, -10 + 8 * (u - .5), shed=i % 2 == 1 and i < n - 1)
            if L == 3:
                A = red.crv(z.tail); [s.lick(q, 8 + i, *A[fl(k * (len(A) - 1))][:2], h, w, -10) for i, (k, h, w) in enumerate(((.35, 9, 2.8), (.68, 9, 2.8)))]; x, y, r_ = A[-1]; s.lick(q, 15, x, y + 2, 19, 4.2, -4); s.lick(q, 16, x + 2, y + 2, 12, 3.4, 6)
            return dark(q, s.now), {}
        if s.dir == 'down':                         # from the front only its height behind his head is seen, and the torch
            for i, (x, h, w) in enumerate({1: ((-3, 10, 2.8), (1, 13, 3.2), (4, 8, 2.6)), 2: ((-5, 14, 3.2), (0, 21, 4.), (5, 15, 3.4)), 3: ((-9, 13, 3.2), (-4, 21, 4), (1, 28, 4.6), (6, 20, 4), (10, 12, 3))}[L]): s.lick(q, i, x, z.head + 5, h, w, 7)
        if L == 3: x, y, r_ = z.tail[-1]; s.lick(q, 9, x if s.dir == 'down' else -x, y + 1, 15, 3.8, 8)
        if s.dir == 'down': return dark(q, s.now), {}
        y0, y1 = z.head + 7, (z.head + 13, -14, -9)[L - 1]; n = (2, 4, 6)[L - 1]
        for i in range(n): s.lick(q, i, .8 * math.sin(i * 2.3), lerp(y0, y1, i / (n - 1)), (8, 13, 17)[L - 1] * (1 - .4 * i / n), 2.6 + .3 * L, 7)
        return {}, dark(q, s.now)
    # d: his shadow
    def draw(s, sc):
        if s.kind == 'd' and s.fire > .05 and not s.hidden: s._shadow(sc)
        super().draw(sc)
    def _shadow(s, sc):
        t = s.now; L = s.level; g = s.fire; x0, y0, f = s.way_[0] if s.way_ else (s.x, s.y, s.f); side = s.side; rx, ry = ((21, 7), (25, 8.5), (29, 10))[L - 1] if side else ((17, 7), (20, 8.5), (24, 10))[L - 1]; cx = x0 - (3 * f if side else 0); o = {}
        for a in range(-fl(rx) - 5, fl(rx) + 6):
            for b in range(-fl(ry) - 3, fl(ry) + 4):
                m = math.hypot(a / rx, b / ry); e = m + (1.0 * max(0, a / rx - .2) if L == 3 and side else 0) + (nz(np.array(a * .22 + 9 + math.cos(math.tau * t / 128)), np.array(b * .4 + 2 * math.sin(math.tau * t / 64))) - .5) * .30
                if e < .92 * min(1, g): o[a, b] = 'n' if e > .74 and soft(a, b, 5) > .5 else 'k'
                elif e < 1.05 * min(1, g): o[a, b] = 'g'
        sc.flat(Cell(o, True), cx, y0); lean = max(0, s.air)
        n = (6, 7, 9)[L - 1]
        for back in (1, 0):
            q = Sheet()
            for i in range(n):
                v = math.pi * (i + .5) / n; a, b = -math.cos(v) * rx * .92, math.sin(v) * ry * .8 * (-1 if back else 1); mid = math.sin(v)
                h = (7, 12, 13)[L - 1] * (.7 + .5 * rnd(i, 4 + back)) if back or L == 1 else (4, 5, 6)[L - 1] * (.6 + .6 * rnd(i, 9))
                if back and L == 3: h = (16 + 25 * mid ** 1.5) * (1 - .35 * lean) * (.86 + .28 * rnd(i, 6)) if side else 14 + 26 * mid ** 1.5
                if L == 3 and side: h *= (.75, 1.4, .5, 1.35, .45, .95, 0, 0, 0)[i] if back else (1.9, 0, .8, 0, 0, 0, 0, 0, 0)[i]
                elif L == 3 and back: h *= (.7, 1.1, .6, 1.25, .8, 1.15, .55, 1, .6)[i]
                if not back and i % 3 != 1: continue
                if h < 3: continue
                s.lick(q, i + 20 * back, a * (1 if f > 0 or not side else 1), b, h, (2.5, 3.2, 3.2 if not back else 5.8)[L - 1], 10 if side else 8, stand=-94, flat=-150, shed=i % 2 == 0)
            d = dark(q, t, .34); d = {(x * f if side else x, y): v if back or v != 'W' or y < ry * .5 - 3 else 'n' for (x, y), v in d.items()}; sc.put(Cell(d, True), cx, y0, shadow=False, z=-ry - 1 if back else ry * .9)
