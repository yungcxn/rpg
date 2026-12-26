# magma_mane.py: the mane of b, on the strands of magma_hide.Hair (their swing): a crust along the crest of his neck; the melt wells up out of it and finds its way down over neck and shoulder. thrown it is one mass that tears at its end
from magma_hide import *
class Mane(Hair):
    """RUNS by level, side: (points, width, thrown: angle at the root, bend a part, length) no two alike. a point is (x, y, 'h' from the corner of his head | 't' from his shoulder); FRONT the same from the front, mirrored nowhere"""
    RUNS = {1: ((((0, 1, 'h'), (-6, -8, 't'), (-8, -1, 't'), (-5, 5, 't')), 2.5, (72, 30, 19)), (((-1, 6, 'h'), (1, -1, 't'), (3, 3, 't')), 1.6, (40, 22, 11))),
            2: ((((0, 1, 'h'), (-5, -10, 't'), (-9, -2, 't'), (-5, 6, 't'), (-7, 11, 't')), 3., (78, 31, 25)), (((0, 7, 'h'), (2, -1, 't'), (0, 5, 't'), (4, 9, 't')), 1.9, (44, 20, 16)), (((-6, 0, 'h'), (-12, -8, 't'), (-16, -2, 't')), 1.5, (104, 36, 19))),
            3: ((((1, 0, 'h'), (-6, -8, 't'), (-10, -1, 't'), (-6, 7, 't'), (-8, 16.5, 't')), 3.5, (80, 31, 31)), (((-1, 7, 'h'), (1, 0, 't'), (-1, 6, 't'), (4, 11, 't')), 2.3, (40, 18, 19)), (((-6, 1, 'h'), (-14, -6, 't'), (-18, 1, 't')), 1.8, (112, 38, 23)), (((3, 8, 'h'), (9, 1, 't'), (11, 8, 't'), (10, 17, 't')), 1.4, (18, 14, 15)))}
    lean = 1
    FRONT = {1: ((((-4, 1), (-8, 7), (-7, 15)), 2.1), (((5, 3), (8, 9)), 1.3)),
             2: ((((-4, 0), (-9, 8), (-8, 16), (-10, 22)), 2.6), (((5, 2), (9, 9), (8, 14)), 1.7), (((4, 13), (6, 17), (5, 22)), 1.2)),
             3: ((((-4, 0), (-11, 8), (-9, 16), (-12, 27)), 3.2), (((5, 2), (10, 8), (9, 17)), 2.2), (((-4, 13), (-5, 18), (-3, 22)), 1.3), (((9, 6), (13, 13), (12, 26)), 1.3))}
    def strands(s):
        me = s.me; L = me.level; full = .35 + .65 * me.full
        if me.p is None or hasattr(me.p, 'trunk') != (me.dir in ('right', 'left')): me.cell()
        p = me.p; side = me.dir in ('right', 'left'); sway = lambda i, j: (1 + j) * math.sin(me.i * math.tau / 60 + i * 1.9 - j * .6)
        for i, q in enumerate(s.RUNS[L] if side else s.FRONT[L]):
            if side: T = p.trunk[-1]; W = [(p.head[0] + a, p.head[1] + b) if o == 'h' else (T[0] + a, min(T[1] + b, -.5)) for a, b, o in q[0]]; A, B_, far = q[2]
            else: up = me.dir == 'up'; tx = getattr(p, 'turn', 0); W = [(a * (.6 if up else 1) + tx, p.head + b + 1) for a, b in q[0]]; A = B_ = far = 0
            D = [0]; [D.append(D[-1] + math.dist(a, b)) for a, b in zip(W, W[1:])]; seg = D[-1] / 5
            def at(d): j = max(j for j in range(len(W) - 1) if D[j] <= d or j == 0); k = (d - D[j]) / max(.1, D[j + 1] - D[j]); return lerp(W[j][0], W[j + 1][0], k), lerp(W[j][1], W[j + 1][1], k)
            Q = [at(seg * j) for j in range(5)] + [W[-1]]; v = max(0, min(1, s.throw)) if side else 0; way = []
            for j, (a, b) in enumerate(zip(Q, Q[1:])): r = math.degrees(math.atan2(a[1] - b[1], b[0] - a[0])) % 360; r = r - 360 if r > 300 else r; way.append(lerp(r - 40 * s.rise * (1 - v) * (j > 1 - (i == 2)), A - j * B_, v) + sway(i, j) * (.4 + v))
            yield i, W[0], lerp(seg * full, far / 5, v), q[1], way
    def curves(s):
        me = s.me; f = me.f if me.dir in ('left', 'right') else 1
        for i, root, seg, r, _ in s.strands():
            T = s.T.get(i)
            if T: ox, oy = root[0] - f * (T[0][0] - me.x), root[1] - me.m['lift'] - T[0][1]; yield i, r, crv([(f * (q[0] - me.x) + ox * (1 - j / 5), q[1] + me.m['lift'] + oy * (1 - j / 5), 1) for j, q in enumerate(T)], 9)
    def raster(s, i, r, C, M, grow=0., ends=0., torn=0., off_=1.):      # every px of a run: how deep, how wide there, how far down, which side
        n = len(C); far = 0.; v = max(0, min(1, s.throw)); tau = math.tau
        for j, (x, y, _) in enumerate(C):
            k = j / (n - 1); far += math.dist(C[j - 1][:2], (x, y)) if j else 0; a, b = C[max(0, j - 2)], C[min(n - 1, j + 2)]; dx, dy = b[0] - a[0], b[1] - a[1]; l = math.hypot(dx, dy) or 1; nx, ny = -dy / l, dx / l
            beat = ((far - s.c.t * 85 / s.turn_ - s.off + i * 5.3) % 17) / 17 * tau; w = lerp(r + grow, r * .3 + ends, k ** 1.3) * (.82 + .36 * noise2(fl(far / 4), i, 4)); o = 1.5 * math.sin(far * .36 + i * 2.1) * min(1, 2 * k) * (1 - v) * off_; x += nx * o; y += ny * o
            for a in range(-7, 8):
                for b in range(-7, 8):
                    X, Y = fl(x) + a, fl(y) + b; d = w - math.hypot(X - x, Y - y)
                    if d > -.3 and Y <= 0 and d > M.get((X, Y), (-9,))[0]:
                        side = (X - x) * nx + (Y - y) * ny
                        if not torn or d > torn * noise2(fl(far / 2.2), side > 0, i + 9): M[X, Y] = (d, w, far, side, k, beat, i)
    def fork(s, C, way=1, at=.42, wide=6.):         # a run parts from the one it came down with
        n = len(C); a = fl(n * at); return [(x + way * wide * (1 - math.cos(min(1, (j / (n * (1 - at)) * 1.6)) * math.pi / 2)), y - .1 * j, 1) for j, (x, y, _) in enumerate(C[a:a + fl(n * .42)])]
    def crust(s, big):                              # black shards along the crest, out of the hide, unlike, their foot lit by what wells up between them
        me = s.me; p = me.p; L = me.level; g = {}
        if me.dir not in ('right', 'left'): return g
        hx, hy = p.head; N = [(hx - 1, hy - .5, 1), (hx - 6, hy + .5, 1), *[(x - r * .75, y - r * .75, 1) for x, y, r in p.neck[:1]], (p.trunk[-1][0] - 9, p.trunk[-1][1] - 2.5, 1)]; C = crv(N, 9); n = len(C)
        for u, h, w, lean in ((.04, 3, 2.4, -.8), (.2, 6, 3, -.7), (.38, 4, 2.2, -.9), (.55, 7, 3.2, -.75), (.72, 4.5, 2.6, -1.), (.92, 5, 2.4, -1.1))[:(3, 4, 6)[L - 1]]:
            x, y, _ = C[min(n - 1, fl(u * n))]; h *= (.62, .8, 1.)[L - 1] * big
            for j in range(fl(h * 2) + 1):
                k = j / (h * 2); X, Y = x + lean * h * k, y - h * k * .8; W_ = w * (1 - k ** 1.4)
                for a in range(-4, 5): abs(a) <= W_ and g.__setitem__((fl(X) + a, fl(Y)), 'k' if a > -W_ + 1.2 or k > .7 else 'n' if noise2(fl(u * 50), j, 2) > .3 else 'w')
        for j, (x, y, _) in enumerate(C):
            for a in range(-1, 3): g.setdefault((fl(x), fl(y) + a), 'k')
        return g
    def px(s):
        side = s.me.dir in ('right', 'left'); L = s.me.level; o = {}; Q = list(s.curves()); v = max(0, min(1, s.throw)); h = s.me.heat; full = s.me.full; M = {}; R = {}; t = s.c.t
        side and o.update(s.crust(1.))
        for i, r, C in Q: s.raster(i, r, C, M, 3.1 - .4 * v if side else 2.2, .8 + 1. * v, 2.1 + 1.4 * v)
        rim = lambda c, M: any((c[0] + a, c[1] + e) not in M for a, e in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        for c, (d, w, far, sd, k, b, i) in M.items(): z = noise2(fl(far / 3), fl(sd / 1.6), i); o[c] = 'k' if rim(c, M) else 'n' if z > .84 and (c[0], c[1] - 2) not in M else 'w' if z > .7 else 'k'
        for i, r, C in Q:
            if i == 2 and v < .3: continue
            s.raster(i, r * (.58 + .55 * v) , C[:fl(len(C) * (1, .8, 1, 1)[i])], R, 0, .35 + 1.2 * v, .5 * v); i == 0 and L > 1 and s.raster(i, r * .4, s.fork(C, 1 if side else -1), R, 0, .3)
        for c, (d, w, far, sd, k, b, i) in R.items():
            if c not in M or rim(c, M) and k < .9 and v < .3: continue
            swell = math.sin(b); bridge = noise2(fl(far / 2.6), 7, i) > .8 and k > .15 and v < .5; z = .6 * min(1.4, d) + .5 * swell - .8 * k * (1 - .8 * v) + .5 * h + (.38 if side else .5) - 1.2 * max(0, .2 - k) / .2 * (1 - v)
            if v > .3:                              # thrown: long streaks, gold where it leans ahead, clots of the crust carried on its back
                N = soft(far * .55, sd * 1.7, i + 3); z = .28 + .4 * sd / max(1, w) * s.lean + 1.5 * (N - .5) + .3 * min(1, d / 2); bridge = False
                if N < .3 and k < .8 and d > .4 or k > .62 and noise2(fl(far / 2.6), fl(sd / 2.4), i) > .72: o[c] = 'k' if k < .8 else 'r'; continue
            o[c] = 'w' if bridge and sd > -.8 else 's' if z > .55 else 'o' if z > .05 else 'r'
        if side: hide = s.face(); o = {c: q for c, q in o.items() if c not in hide}; o.update(s.horns())
        return o
