# magma_mane.py: the mane of b, on the strands of magma_hide.Hair (their swing): black crust from the crest of his neck down its side, torn at its foot; thin runs of melt find their way down through it. thrown: the runs swing through under his throat and on ahead of his breast, three or four unlike strands that thin out and tear at the tip, none of them ever over the crest
from magma_hide import *
class Mane(Hair):
    """RUNS by level, side: (points, width, thrown: angle at the root (0 ahead, -90 down), bend a part, length) no two alike. a point is (x, y, 'h' from his nape | 't' from his shoulder); FRONT the same from the front, mirrored nowhere"""
    RUNS = {1: ((((-1, -2, 'h'), (-5, -5, 't'), (-7, 2, 't'), (-4, 8, 't')), 2.2, (-34, 8, 19)), (((1, 2, 'h'), (3, 2, 't'), (4, 7, 't')), 1.5, (-72, 10, 12))),
            2: ((((-2, -2, 'h'), (-3, -7, 't'), (-8, -1, 't'), (-4, 6, 't'), (-6, 13, 't')), 2.5, (-32, 7, 26)), (((1, 1, 'h'), (4, -1, 't'), (2, 6, 't'), (5, 11, 't')), 1.7, (-66, 9, 15)), (((-3, 0, 'h'), (-10, -5, 't'), (-14, 1, 't')), 1.4, (-108, 8, 13))),
            3: ((((-2, -3, 'h'), (-4, -6, 't'), (-9, 0, 't'), (-5, 7, 't'), (-8, 16.5, 't')), 2.8, (-34, 7, 30)), (((0, 2, 'h'), (2, 1, 't'), (0, 7, 't'), (4, 13, 't')), 1.9, (-68, 10, 17)), (((-5, -2, 'h'), (-12, -5, 't'), (-16, 3, 't')), 1.6, (-112, 8, 15)), (((2, 3, 'h'), (9, 2, 't'), (11, 8, 't'), (10, 17, 't')), 1.4, (-6, 1, 24)))}
    THROAT = (.62, .3, .0, .98)                          # where on the neck, shoulder .. nape, a run hangs from while it is thrown
    HANG = {1: ((.0, 3), (.3, 7), (.5, 5), (.68, 11), (.85, 7), (1., 3)), 2: ((.0, 3), (.25, 8), (.4, 6), (.55, 14), (.68, 9), (.82, 17), (1., 5)), 3: ((.0, 4), (.2, 10), (.33, 7), (.48, 18), (.58, 11), (.7, 22), (.82, 13), (.92, 18), (1., 6))}   # how far the black hangs down from the crest, brow .. shoulder
    FRONT = {1: ((((-4, 1), (-8, 7), (-7, 15)), 2.1), (((5, 3), (8, 9)), 1.3)),
             2: ((((-4, 0), (-9, 8), (-8, 16), (-10, 22)), 2.6), (((5, 2), (9, 9), (8, 14)), 1.7), (((4, 13), (6, 17), (5, 22)), 1.2)),
             3: ((((-4, 0), (-11, 8), (-9, 16), (-12, 27)), 3.2), (((5, 2), (10, 8), (9, 17)), 2.2), (((-4, 13), (-5, 18), (-3, 22)), 1.3), (((9, 6), (13, 13), (12, 26)), 1.3))}
    def strands(s):
        me = s.me; L = me.level; full = .35 + .65 * me.full
        if me.p is None or hasattr(me.p, 'trunk') != (me.dir in ('right', 'left')): me.cell()
        p = me.p; side = me.dir in ('right', 'left'); sway = lambda i, j: (1 + j) * math.sin(me.i * math.tau / 60 + i * 1.9 - j * .6)
        for i, q in enumerate(s.RUNS[L] if side else s.FRONT[L]):
            if side: T = p.trunk[-1]; H = p.neck[-1]; W = [(H[0] + a, H[1] + b) if o == 'h' else (T[0] + a, min(T[1] + b, -.5)) for a, b, o in q[0]]; A, B_, far = q[2]
            else: up = me.dir == 'up'; tx = getattr(p, 'turn', 0); W = [(a * (.6 if up else 1) + tx, p.head + b + 1) for a, b in q[0]]; A = B_ = far = 0
            D = [0]; [D.append(D[-1] + math.dist(a, b)) for a, b in zip(W, W[1:])]; seg = D[-1] / 5
            def at(d): j = max(j for j in range(len(W) - 1) if D[j] <= d or j == 0); k = (d - D[j]) / max(.1, D[j + 1] - D[j]); return lerp(W[j][0], W[j + 1][0], k), lerp(W[j][1], W[j + 1][1], k)
            Q = [at(seg * j) for j in range(5)] + [W[-1]]; v = max(0, min(1, s.throw)) if side else 0; way = []
            for j, (a, b) in enumerate(zip(Q, Q[1:])): r = math.degrees(math.atan2(a[1] - b[1], b[0] - a[0])) % 360; r = r - 360 if r > 60 else r; way.append(lerp(r - 40 * s.rise * (1 - v) * (j > 1 - (i == 2)), A + j * B_, v) + sway(i, j) * (.4 + v))
            g = s.THROAT[i]; yield i, (lerp(W[0][0], lerp(T[0], H[0], g), v), lerp(W[0][1], lerp(T[1], H[1], g) + 1.5, v)) if side else W[0], lerp(seg * full, far / 5, v), q[1], way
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
    until = 9999                                    # no drop after this frame: a clip that loops
    def step(s):                                    # a drop lets go of the end of a run, hisses on the grass and leaves a spot there that goes black
        me = s.me; wet, me.wet = getattr(me, 'wet', 1), 0; super().step(); me.wet = wet; n = (40, 24, 15)[me.level - 1]
        if not hasattr(s, 'spots'): s.spots = []; s.c.each.append(s.burnt)
        if s.c.t > s.until or me.i % n != n // 2 or not wet or not s.T or me.dir == 'up' or me.full <= .3 or abs(s.throw) > .4: return
        K = [k for k in s.T if s.T[k][-1][1] < -2 and k != 2]
        if K: q = s.T[K[fl(me.i / n) % len(K)]][-1]; me.drip.add(q[0], me.y + 1, -q[1], (.9, 1., 1.15)[me.level - 1], 0, 0, -.1, 1, cb=s.hiss)
    def hiss(s, p): c = s.c; s.spots.append((fl(p['x']), fl(p['y']), c.t)); c.puff(p['x'], p['y'] + 1, 1, 2.4, 'Wue', 11, vu=.35); c.burst('ember', p['x'], p['y'], 1, 2, .8, lift=1.1, life=9)
    def burnt(s, sc, t):
        s.spots = [q for q in s.spots if t - q[2] < 34]
        for x, y, t0 in s.spots:
            a = t - t0; w = 2 if 2 < a < 24 else 1; core = 's' if a < 3 else 'o' if a < 7 else 'r' if a < 12 else 'w' if a < 17 else 'k'
            sc.flat(Cell({(x + i, y + j): core if j == 0 and abs(i) < w else 'k' if a > 3 else 'r' for j, r in ((-1, w - 1), (0, w), (1, w - 1 - (a > 20))) for i in range(-r, r + 1 + (j == 0 and x % 2))}), 0, 0)
    def crest(s): p = s.me.p; T = p.trunk[-1]; return crv([*[(x - r * .55, y - r * .8, 1) for x, y, r in p.neck[::-1]], (T[0] - 9, T[1] - 2.5, 1)], 9)     # the upper edge of his neck, nape .. shoulder
    def crust(s, big):                              # black shards along the crest, out of the hide, unlike, their foot lit by what wells up between them
        me = s.me; p = me.p; L = me.level; g = {}
        if me.dir not in ('right', 'left'): return g
        C = s.crest(); n = len(C)
        for u, h, w, lean in ((.04, 3, 2.4, -.8), (.2, 6, 3, -.7), (.38, 4, 2.2, -.9), (.55, 7, 3.2, -.75), (.72, 4.5, 2.6, -1.), (.92, 5, 2.4, -1.1))[:(3, 4, 6)[L - 1]]:
            x, y, _ = C[min(n - 1, fl(u * n))]; h *= (.62, .8, 1.)[L - 1] * big
            for j in range(fl(h * 2) + 1):
                k = j / (h * 2); X, Y = x + lean * h * k, y - h * k * .8; W_ = w * (1 - k ** 1.4)
                for a in range(-4, 5): abs(a) <= W_ and g.__setitem__((fl(X) + a, fl(Y)), 'k' if a > -W_ + 1.2 or k > .7 else 'n' if noise2(fl(u * 50), j, 2) > .3 else 'w')
        for j, (x, y, _) in enumerate(C):
            for a in range(-1, 3): g.setdefault((fl(x), fl(y) + a), 'k')
        return g
    def mantle(s, v):                               # the black that hangs from the crest over the side seen: unlike tongues, torn at the foot, its folds a shade lighter
        me = s.me; p = me.p; L = me.level; g = {}; C = s.crest(); n = len(C); top = {}
        for j, (x, y, _) in enumerate(C): c = fl(x); (c not in top or y < top[c][0]) and top.__setitem__(c, (y, j / (n - 1)))
        us, hs = zip(*s.HANG[L])
        for x, (y, u) in top.items():
            z = noise2(x, L, 7); long = float(np.interp(u, us, hs)) * (1 - .45 * v) * (.8 + .4 * z) + 1.2 * math.sin(me.i * math.tau / 60 + x * .5); end = min(-1, y + long)
            for Y in range(fl(y), fl(end) + 1): k = (Y - y) / max(1, end - y); g[x, Y] = 'w' if noise2(fl(x / 1.6 + k * 2), fl(Y / 4), 5) > .84 and .15 < k < .9 else 'k'
        return g
    def px(s):
        side = s.me.dir in ('right', 'left'); L = s.me.level; o = {}; Q = list(s.curves()); v = max(0, min(1, s.throw)); h = min(1, s.me.heat); me_i = s.me.i; full = s.me.full; M = {}; R = {}; t = s.c.t
        side and (o.update(s.crust(1.)), o.update(s.mantle(v)))
        for i, r, C in Q: s.raster(i, r, C, M, 2.1 - 1.4 * v if side else 2.2, .9 + .4 * v, 1.6 + 1. * v)
        rim = lambda c, M: any((c[0] + a, c[1] + e) not in M for a, e in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        for c, (d, w, far, sd, k, b, i) in M.items(): z = noise2(fl(far / 3), fl(sd / 1.6), i); o[c] = 'k' if rim(c, M) else 'n' if z > .84 and (c[0], c[1] - 2) not in M else 'w' if z > .7 else 'k'
        for i, r, C in Q:
            if i == 2 and L < 3 and v < .3: continue
            s.raster(i, r * (.52 - .04 * v), C[:fl(len(C) * lerp((1, .8, 1, 1)[i], 1, v))], R, 0, .3 + .3 * v, .5 * v); i == 0 and L > 1 and v < .4 and s.raster(i, r * .36, s.fork(C, 1 if side else -1), R, 0, .3)
        for c, (d, w, far, sd, k, b, i) in R.items():      # orange in a dark red bed. gold only where it gathers: the lowest drop; when he draws it up (heat) the gold climbs from there
            if c not in M: continue
            swell = math.sin(b); bridge = noise2(fl(far / 2.6), 7, i) > .8 and .15 < k < .8 and v < .5; up = .93 - .85 * h - .35 * v; z = d + .35 * swell + .2 * h
            if v > .3 and k > .6 and noise2(fl(far / 2.2), fl(sd / 1.4), i + s.c.t // 2) > .8: o.pop(c, None); continue
            o[c] = 'w' if bridge else 's' if k > up and d > .35 + .4 * (h > .1) * (1 - k) and i in (0, 1, 3) else 'o' if z > .25 else 'w' if side and v < .4 else 'r'
        if v < .4:                                  # the drop at the end of a run, before it lets go
            for i, r, C in Q:
                if i == 2 or i == 1 and L < 3 and side: continue
                x, y, _ = C[-1]; b = .8 + .25 * math.sin(me_i * math.tau / 60 + i * 2) + .12 * L
                for a in range(-3, 4):
                    for e in range(-3, 4):
                        d = math.hypot(a * (1.9 if e < 0 else 1.2), e * (.55 if e < 0 else 1)); Y = fl(y) + e
                        if Y <= 0 and d <= b + 1: c = (fl(x) + a, Y); o[c] = 's' if d <= b * .75 else 'o' if d <= b else 'w' if o.get(c, 'k') in 'kw' else o[c]
        if side: horn = s.horns(); hide = s.face() | {(x + a, y + b) for x, y in horn for a in (-1, 0, 1) for b in (-1, 0, 1)}; o = {c: q for c, q in o.items() if c not in hide}     # his horn stands free of it, grass behind it
        return o
