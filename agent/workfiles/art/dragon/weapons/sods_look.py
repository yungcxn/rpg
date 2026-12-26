# sods_look.py: what the ground weapon of chapter 3 is made of: Funnel (the whirl), Sheet (a light blow), Surge (the heavy), Dent (where a club lands), Prop (what stands about). used by sods.py
from whirl_look import *
import math
C_ = np.array(list('.kwugls'))                  # letters as numbers: 0 nothing 1 black 2 dark earth 3 lit earth 4 grass 5 grass in the light 6 gold (roots at 3)
def rim_(D, S=((1, 0), (-1, 0), (0, -1))): return {**{(x + a, y + b): 'k' for x, y in D for a, b in S if (x + a, y + b) not in D}, **D}
def cells(M, x0, y0): return {(int(i) + x0, int(j) + y0): C_[M[j, i]] for j, i in zip(*np.nonzero(M))}
class Funnel:                                   # narrow foot, twice as wide above; m strips of turf wound round it, each of plates: lit before it, dark behind, the black core between
    def __init__(s, c, K, x, y, L):
        s.c, s.K, s.x, s.y, s.L = c, K, x, y, L; s.size, s.thin, s.goal, s.vx, s.t, s.lean = .05, 0., 1., 0., 0, 0.; s.full = 1.; s.h = (48, 60, 70)[L - 1]; s.r = (11, 13.5, 16)[L - 1]; s.w = .3; s.S = []; c.each.append(s.draw)
    def axis(s, k): return s.r * .72 * math.sin(s.t * .13 - k * 1.7) * k ** 1.15 + s.lean * 22 * k ** 1.3      # it sways as it turns, its head behind its foot
    def draw(s, sc, t):
        s.t += 1; s.x += s.vx; s.size = min(1, s.size + .085) if s.goal else s.size
        if not s.goal: s.thin = min(1, s.thin + .085); s.lean = min(1.3, s.lean + .13)
        if s.thin >= 1: return s.c.each.remove(s.draw)
        s.full += (s.goal - s.full) * .1 if s.goal else 0; H = s.h * s.size * s.full * (1 - .3 * s.thin); R = s.r * s.size ** .5 * s.full; Wd = int(R * 3.9 + 34 * abs(s.lean)) + 6; tl = .34 * math.sin(s.t * .13 - 1.7) + .12; sl = s.t * .17
        X, V = np.meshgrid(np.arange(-Wd, Wd + 1), np.arange(int(H + R * 1.4) + 4, -int(R) - 3, -1)); ks = np.linspace(-.2, 1.4, 81); ax_ = np.array([s.axis(max(0, k)) for k in ks]); T = s.t * s.w; m = 2; pitch = (30, 34, 38)[s.L - 1]
        def wall(sign, fat):                    # the skin before (1) or behind (-1) as seen: height on it, how far round, on it or not
            u = V.astype(float)
            for _ in range(4): k = np.clip(u / max(H, 1), 0, 1.1); r = R * (.5 + 1.5 * k ** 1.3 + .16 * np.exp(-k * 15)) * fat; dx = X - np.interp(k, ks, ax_); e = dx / r; q = np.sqrt(np.clip(1 - e * e, 0, 1)); u = V + sign * .24 * r * q + tl * k * dx
            A = np.arcsin(np.clip(e, -1, 1)); return u, k, A if sign > 0 else math.pi - A, (np.abs(e) < 1) & (u >= 0) & (u <= H * (.98 - .3 * sm((A - T) * 1.1 + 60, k * 0, 3) - .2 * (1 - np.cos(A - sl)) * .5)), e
        def strips(u, A):                       # which strip, where across it (0 low, 1 its grass), which plate, where along it
            a = A - T; z = (u + pitch * a / TAU) / (pitch / m); n = np.floor(z); c = z - n; p = a * 1.25 + n * .37 + .16 * (c - .5); i = np.floor(p); f = p - i; fatb = .57 + .3 * vn(i, n, 7); edge = .2 * (sm(a * 7 + 90, n * 5, 2) - .5)
            return c / (fatb + edge), f, vn(i, n * 3, 9), sm(a * 5 + 70, u * .45, 5), i
        M = np.zeros(X.shape, int); u, k, A, on, _e = wall(-1, 1.06); c, f, i, g, _ = strips(u, A); back = on & (c < 1) & (f > .1) & (u < H * .86)
        uf, kf, Af, onf, ef = wall(1, .74); M[onf | on & (abs(_e) < .8) & (u < H * .74)] = 1; M[back] = np.where((c > .72) & (g > .4), 4, np.where(g > .34, 2, 1))[back]; M[onf & (uf < H * .7)] = 1
        u, k, A, on, e = wall(1, 1.24); c, f, i, g, pl = strips(u, A); on &= np.abs(e) < .8 + .2 * i + .12 * (g - .5); li = np.cos(A + .65) + .25 * (i - .5); on &= (c < 1 + .3 * (vn(np.floor((A - T) * 11), pl, 6) > .6) * k) & (f > .07 + .1 * i) & (g > s.thin * 1.15)
        top = c > .56 + .2 * (g - .5); P = np.where(top, np.where((li > .72) & (c > .74), 5, 4), np.where(c < .14, 1, np.where((li > .5) & (g > .36) | (f > .9) & (li > .2), 3, np.where(g < .2, 1, 2))))
        if s.L == 3: P = np.where(~top & (np.abs(c - .36) < .07) & (g > .5) & (li > .3), 6, P)
        P = np.where((f < .17) | (e > .8), np.minimum(P, 2), P); M[on] = P[on]; M[(vn(X // 3, V // 2 + s.t, 4) < s.thin * 1.1) & (M < 3)] = 0
        sc.put(Cell(rim_({(x, -y): q for (x, y), q in cells(M[::-1], -Wd, int(V.min())).items()}), True), s.x, s.y, shadow=False, z=0); s.foot(sc, R); s.strips(sc, H, R, tl)
        if s.t % 7 == 1: s.K.mark(s.c, s.x, s.y, s.r * 1.25, None, 40)
        if s.t % (3, 2, 2)[s.L - 1] == 0 and s.goal: a = s.K.rnd(0, 6.2); s.K.add(s.x + math.cos(a) * s.r * 1.5, s.y + math.sin(a) * 5, s.K.rnd(4, H * .9), math.sin(a) * 2.6, 0, .9, .16, 18, lambda p, c=s.K.r.choice(('uw', 'gg', 'wk')): {(0, 0): c[0], (1, 0): c[0], (0, 1): c[1], (1, 1): c[1]})
    def strips(s, sc, H, R, tl):                    # strips of turf peel off its upper half: held by the front end, the loose end drawn out behind and wide; then they let go, fly on, break
        N = (2, 3, 4)[s.L - 1]
        if s.goal and s.size > .7 and s.t % (13, 10, 8)[s.L - 1] == 0 and len(s.S) < N: s.n = getattr(s, 'n', 0) + 1; s.S.append([0, (s.S[-1][1] - 1.5) if s.S else 2., (.8, .42, .62)[s.n % 3], None, (1.15, .7, .9)[s.n % 3]])
        for S in s.S[:]:
            S[0] += 1; i, A, k, off, big = S; hold = 15
            if off is None and s.goal and (i < hold or math.cos(A) < .7): S[1] += .24; i = min(i, hold)
            else:
                if off is None: r = R * (.5 + 1.5 * k ** 1.3) * 1.16; S[3] = off = [s.x + s.axis(k), H * k, math.cos(A) * 3.6 if s.goal else 3.4, 1.2 if s.goal else .2, 0]; S[0] = i = max(i, hold)
                off[0] += off[2]; off[1] += off[3]; off[3] -= .22; off[4] += 1
            o = max(0, i - hold); g = min(1, i / 8); D, E = {}, {}; rr = R * (.5 + 1.5 * k ** 1.3) * 1.16; n = int((17 + 4 * s.L) * g * big); bx, bz = math.sin(A), math.cos(A); front = bz > -.2 or o > 0
            if o > 13: s.S.remove(S); continue
            for e in np.arange(-3, n, .2):                   # a flat rag of turf: broad where it holds, torn into two fingers behind, plates with gaps
                v = max(0, e) / max(1, n); cu = A - 1.15 * v; ro = rr * (1 + .5 * v * g); x = math.sin(cu) * ro; y = (math.cos(cu) * ro - bz * rr) * .27 - 8 * v + 2 * v * v + tl * k * x * .8 + 1.6 * math.sin(v * 5 - s.t * .5) * v; W_ = (4.5 + 1.1 * s.L) * big * (1 - .55 * v)
                if noise2(int(e // 5), int(k * 90), 5) < o / 13 - .12: continue
                lo = -W_ * .8 - 2 * noise2(int(e // 2), 3, int(k * 60)); hi = W_ + 5 * noise2(int(e // 2), 7, int(k * 60)) - 2; slot = v > .45 and 1
                for b in range(fl(lo), fl(hi) + 1):
                    m = noise2(int((e + 9) // 3), b // 2, int(k * 70))
                    if slot and abs(b - 1) < 3.4 * (v - .35) * W_ * .3 or e % 7 < .9 and b > lo + 3: continue
                    c = ('l' if front and m > .6 and b > lo + 2 else 'g') if b < lo + 2 + W_ * .45 else 'k' if b < lo + 3 + W_ * .45 else ('u' if m > .5 and front else 'w'); (D if front else E)[fl(x), fl(y) + b] = c
            X, up = (s.x + s.axis(k), H * k) if off is None else off[:2]; D and sc.put(Cell(rim_(D), True), X, s.y, lift=max(2, up - bz * rr * .27), shadow=False, z=1); E and sc.put(Cell(rim_(E), True), X, s.y, lift=max(2, up - bz * rr * .27), shadow=False, z=-1)
            if o == 9: throw(s.K, X + math.sin(A) * rr, s.y + 4, max(4, up), ('sodlet', 'sod', 'turf')[s.L - 1], S[3][2] * .7, .2, life=40, lie=8)
    def foot(s, sc, R):                         # strips of turf come up off the meadow and run in to its foot, the ground under them bare
        G, F = {}, {}; n = 3 + s.L
        for i in range(n):
            a = i * TAU / n + .6 * noise2(i, 2) + s.t * .07; p = (s.t * .045 + noise2(i, 5)) % 1; r0 = R * (3.3 - 2.2 * p)
            for e in range(16):
                b = a - e * .05; r = r0 + e * .9; x, y = math.cos(b) * r, math.sin(b) * r * .34; hi = 7 * p * (1 - e / 16) * (1 - s.thin); wd = 2 if e < 12 else 1
                for q in range(-wd, wd + 1): G[fl(x), fl(y) + q] = 'w' if q < 1 else 'k'; F[fl(x), fl(y - hi) + q - 1] = 'g' if q < 1 else 'u' if q == 1 else 'k'
        if s.thin < .5: sc.flat(Cell(G, True), s.x, s.y); sc.flat(Cell(F, True), s.x, s.y)
class Prop(Thing):                              # as Thing, but its way round is wide and slanting, it is big before the whirl and small behind it, and it can grow back
    SM = {}
    def torn(s, w, r, k, v, tilt=.0): super().torn(w, r, k, v); s.v = abs(v); s.tilt = tilt
    def back(s, n=16):                          # the grass brings it back
        while s.state == 'in': yield
        s.state = 'stands'; s.w = None; s.draw in s.c.each or s.c.each.append(s.draw)
        for i in range(n): s.grow = (i + 1) / n; yield
    def small(s, i, q):
        if q > .97: return s.T[i]
        if (s.n, i, q) not in Prop.SM: src = s.T[i]; X = [x for x, _ in src]; Y = [y for _, y in src]; Prop.SM[s.n, i, q] = {(x, y): src[fl(x / q), fl(y / q)] for x in range(fl(min(X) * q) - 1, fl(max(X) * q) + 2) for y in range(fl(min(Y) * q) - 1, fl(max(Y) * q) + 2) if (fl(x / q), fl(y / q)) in src}
        return Prop.SM[s.n, i, q]
    def at(s): return s.c_
    def draw(s, sc, t):
        if s.state == 'stands':
            if s.grow >= 1: return super().draw(sc, t)
            dn = fl((1 - s.grow) * (3 - min(y for _, y in s.px))); q = {(x, y + dn): c for (x, y), c in s.px.items() if y + dn <= 2}      # up out of the ground, whole
            return q and (sc.flat(Cell(q), s.x, s.y) if s.n in ('tall', 'flower') else sc.put(Cell(q, True), s.x, s.y, shadow=False, z=0))
        w = s.w; s.t += 1; s.a -= s.v; e = EASE_(min(1, s.t / 12)); R = w.r * s.r * 2.1; X = lerp(s.p0[0], (math.cos(s.a) + .4) * R, e); Y = lerp(s.p0[1], math.sin(s.a) * R * .27, e); up = lerp(0, w.h * s.k + s.tilt * math.cos(s.a), e) + s.cy * (1 - e); near = math.sin(s.a)
        s.c_ = w.x + w.axis(s.k) * e * .5 + X, w.y + Y, max(up, s.cy * .8); i = int(s.t * .13 * s.slow) % 12; q = 1. if near > -.25 or e < 1 else .85 if near > -.7 else .7
        sc.put(Cell(s.small(i, q), True), *s.c_[:2], lift=s.c_[2], shadow=False, z=(-40 if math.cos(s.a) < -.35 else 9 if Y > 0 else -9) * e)
        if e > .6 and Y > 0: sc.flat(Cell({(x, y): 'g' for x in range(-6, 7) for y in range(-1, 2) if abs(x) + 2 * abs(y) < 7}), *s.c_[:2])
        if s.t < 16 or s.n == 'tree': s.t % 2 == 0 and s.K.add(s.c_[0], s.c_[1], s.c_[2] - 4, s.K.rnd(-.4, .4), 0, 0, .2, 24, lambda p: {(0, 0): 'u', (1, 0): 'w', (0, 1): 'k'})
class Sheet:                                    # one light blow: a thick sheet of turf peeled along the way of the club, its front end high and breaking over; three broad pieces; falls apart ahead
    def __init__(s, c, K, x, y, a0, a1, L, rx=46, ry=11, G=(.4, .8, 1.), high=None, f=1, hold=4, z=0): s.c, s.K, s.x, s.y, s.a0, s.a1, s.L, s.rx, s.ry, s.G, s.f, s.hold, s.z = c, K, x, y, a0, a1, L, rx, ry, G, f, hold, z; s.high = high or (24, 32, 38)[L - 1]; s.t = 0; c.each.append(s.draw)
    def mass(s, g, i, out):
        L = s.L; A = s.a0 + (s.a1 - s.a0) * g; way = abs(math.radians(A - s.a0)) * s.rx; n = int(way * 2.6) + 8; h0 = s.high * (.6 + .4 * g); nv = int(h0 * 2.6); u, v = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, nv), indexing='ij'); a = np.radians(s.a0 + (A - s.a0) * u)
        w = u * way; jag = 5 * (sm(v * 6, v * 0, 3) - .5); C = .36 * way + jag + 7 * v, .7 * way - jag + 9 * v; pc = (w > C[0]) * 1 + (w > C[1]) * 1; gap = np.minimum(abs(w - C[0]), abs(w - C[1])) < .9 + .1 * i + 6 * out
        f = np.where(pc == 0, w / C[0], np.where(pc == 1, (w - C[0]) / (C[1] - C[0]), (w - C[1]) / np.maximum(way - C[1], 1)))      # along one piece: each has its own rising edge
        h = h0 * (np.array((.2, .46, .7))[pc] + np.array((.42, .42, .5))[pc] * np.clip(f, 0, 1) ** 1.3) * (.94 + .12 * sm(w / 4, w * 0, 4)) * (1 - .8 * out * np.array((1., .85, .7))[pc]); deep = np.minimum(9, h * .42); px_ = (1 - v) * h; over = np.clip(1 - px_ / deep, 0, 1); b3 = np.clip((u - .45) / .55, 0, 1) ** 1.5
        up = np.minimum(v * h, h - deep) + deep * np.sin(over * 2.5) * .8 * (1 - .5 * over * b3); lx = (2 + 4 * u) * v ** 1.6 + 10 * b3 * v ** 2.6 + (1 + 4 * b3) * over + out * np.array((5, 9, 15))[pc] * (.3 + .7 * v)
        X = np.cos(a) * s.rx + lx; Y0 = np.sin(a) * s.ry; Y = Y0 - up + 3 * over ** 2 + out * 3
        g1 = sm(w * .32, v * h0 * .3, 11); g2 = sm(w * .9, v * h0 * .8, 12); fr = sm(w * .8, w * 0, 14)
        lip = over > .12 + .25 * (g2 - .5); P = np.where(lip, np.where((over > .34) & (over < .5) & (g2 > .42), 5, 4), np.where(v * h < 2 + 2 * g1, 1, np.where(over > 0, 1, np.where((g1 > .52) & (v > .22) | (abs(np.sin(w * .28 + v * 5)) < .1), 3, np.where(g2 < .18, 1, 2)))))
        if L == 3: P = np.where((abs(np.sin(w * .16 + v * 3.2)) < .07) & ~lip & (v > .15), 6, P)
        ok = (w < way - 7 * sm(v * 7, v * 0, 41)) & (over < .6 + .6 * fr) & ~(gap & (v > .1)) & (sm(w * .3, v * 5, 21) > 1.05 * np.clip(.42 - u, 0, 1) * (1.2 - v * .2) * 1.9 * (v > .2)) & (g1 * .7 + g2 * .3 > out * 1.05 - .16)
        B = np.where(gap & (v > .1) & (v < .7) & (out < .4), 1, 0); o = np.lexsort((v.ravel(), Y0.ravel())); XX, YY, PP, OK = (q.ravel()[o] for q in (X, Y, np.where(ok, P, B), ok | (B > 0))); XX, YY = np.floor(XX[OK] + .5).astype(int), np.floor(YY[OK] + .5).astype(int); PP = PP[OK]
        x0, y0 = XX.min(), YY.min(); M = np.zeros((YY.max() - y0 + 1, XX.max() - x0 + 1), int); M[YY - y0, XX - x0] = PP
        e = M.copy(); hole = (M == 0); hole[1:-1, 1:-1] &= (M[1:-1, :-2] > 0) & (M[1:-1, 2:] > 0) | (M[:-2, 1:-1] > 0) & (M[2:, 1:-1] > 0); hole[[0, -1]] = hole[:, [0, -1]] = False; e[hole] = np.maximum(np.roll(M, 1, 0), np.roll(M, 1, 1))[hole]; D = cells(e, int(x0), int(y0))
        for q in range(0, n, 3):                # blades stand on it and hang over its front
            if ok[q, -1 - nv // 5] and vn(np.array(q), np.array(1), 31) > .35 and out < .6: x, y = X[q, int(nv * .78)], Y[q, int(nv * .78)]; [D.setdefault((fl(x + b * .7), fl(y - b)), 'g') for b in range(1, 3 + q % 3 + 4 * (q > n * .72 and q % 2))]
        return rim_(D), math.cos(math.radians(A)) * s.rx, math.sin(math.radians(A)) * s.ry
    def draw(s, sc, t):
        i = s.t; s.t += 1; n = len(s.G); g = s.G[min(i, n - 1)]; out = max(0, (i - n - s.hold) / 8)
        if out >= 1: return s.c.each.remove(s.draw)
        D, ex, ey = s.mass(g, i, out); s.e = ex, ey; sc.put(Cell({(x * s.f, y): c for (x, y), c in D.items()}, True), s.x, s.y, shadow=False, z=s.z + max(ey, 0) + 4 if s.a0 > 0 else s.z - 4)
        if i == n - 1: s.furrow(); s.flung(ex, ey)
        if i == n + s.hold + 2: s.flung(ex + 8, ey, late=True)
    def furrow(s):
        P = [(math.cos(a) * s.rx, math.sin(a) * s.ry, u) for u in np.linspace(0, 1, 90) for a in [math.radians(s.a0 + (s.a1 - s.a0) * u)]]; D = {}
        for j, (x, y, u) in enumerate(P):
            if u < .15 or noise2(j // 5, 3) < .5 - .8 * u: continue
            lo, hi = -1 - fl(2.4 * noise2(j // 4, 7)), 2 + fl(3 * noise2(j // 3, 8) * u + u)
            for b in range(lo, hi): D[fl(x * s.f), fl(y) + b] = 'k' if b < lo + 2 else 'u' if noise2(j // 2, b, 5) > .6 else 'w'
        E = {(x, y + 1): 'g' for x, y in D if (x, y + 1) not in D and noise2(x, y) > .3}; s.K.print_(s.x, s.y, {**E, **D}, 56)
    def flung(s, ex, ey, late=False):           # roots and stones ahead of it, then the sods
        N = (('sodlet',), ('turf', 'sodlet'), ('turf', 'sodlet', 'sod'))[s.L - 1] if late else (('clod', 'root'), ('stone', 'root', 'clod'), ('stone', 'root', 'clod', 'stone'))[s.L - 1]
        for i, n in enumerate(N): throw(s.K, s.x + (ex + 9) * s.f, s.y + ey + (i - 1) * 4, (6 if late else 15) + 4 * (i % 3), n, s.f * ((1.2 if late else 2.7) + 1.3 * (i * .618 % 1)), (1.1 if late else 1.6) + .5 * (i % 3), life=50, lie=10)
class Dent:                                     # a club has landed: the turf broken inward, plates on edge round a black hole, they sink
    def __init__(s, c, K, x, y, r=13, life=44): s.c, s.K, s.x, s.y, s.r, s.t, s.life = c, K, x, y, r, 0, life; c.each.append(s.draw); s.lay()
    def lay(s):
        D = {}; r = s.r
        for a in range(-r - 5, r + 6):
            for b in range(-r, r + 1):
                m = math.hypot(a, b * 2.3) / r; th = math.atan2(b * 2.3, a); seg = (th / TAU * 7) % 1; m += .16 * (noise2(int((th + 4) * 4), 3) - .5)
                if m < 1.1: D[a, b] = 'k' if m < .4 or seg < .1 and m < 1.05 else ('w' if m < .62 else 'u' if b < 0 else 'w') if m < .74 else 'g'
        s.K.print_(s.x, s.y, D, s.life)
    def draw(s, sc, t):
        s.t += 1; k = min(1, s.t / 2) * (1 if s.t < 9 else max(0, 1 - (s.t - 9) / 6)); B, F = {}, {}
        if s.t > 15: return s.c.each.remove(s.draw)
        for i in range(7):                      # each plate leans out from the hole, its broken edge up
            a = TAU * (i + .5) / 7; x, y = math.cos(a) * s.r * .95, math.sin(a) * s.r * .42; hi = (7 + 4 * noise2(i, 4)) * k; E = B if y < 0 else F
            for q in range(-4, 5):
                for v in range(int(hi * (1 - abs(q) / 7)) + 1): E[fl(x + q - math.sin(a) * 0 + math.cos(a) * v * .6), fl(y - v + q * .25 * math.cos(a))] = 'g' if v > hi * .55 - 1 and y > 0 or v > hi * .8 else 'u' if q < 1 else 'w'
        B and sc.put(Cell(rim_(B), True), s.x, s.y, shadow=False, z=-7); F and sc.put(Cell(rim_(F), True), s.x, s.y, shadow=False, z=6)

class Surge:                                    # the heavy: all of the whirl laid down ahead: a breaking wall of turf as high as he is, three broad pieces deep, it runs, breaks over and lies. what it carries rolls in it
    def __init__(s, c, K, x, y, L, go=None, high=None, load=(), n=18, hit=True): s.c, s.K, s.x, s.y, s.L, s.n, s.t = c, K, x, y, L, n, 0; s.go = go or (56, 74, 92)[L - 1]; s.high = high or (32, 40, 46)[L - 1]; s.load = list(load); s.hit = hit; s.was = set(); s.X = x; c.each.append(s.draw)
    def layer(s, h, t, sd, out):
        lg = int(h * 1.3); x, v = np.meshgrid(np.arange(-lg, int(h * .62) + 4), np.arange(0, int(h * 1.08) + 3)); a = x + 0.; H = h * (1 - .5 * out)
        back = H * np.clip((a + lg) / lg, 0, 1) ** .85 * (.8 + .26 * sm((a + t * 2.2) / 9 + 40, a * 0, sd)); R = H * .56; ahead = H * np.sqrt(np.clip(1 - (a / R) ** 2, 0, 1)) ** .9; topy = np.where(a < 0, back, ahead)
        hx, hy = H * .37, H * .34; hollow = ((a - H * .4) / (hx + 2 * sm(v * .3, a * 0, sd))) ** 2 + ((v - H * .36) / hy) ** 2 < 1; hollow |= (a > H * .3) & (v < H * .52 - 4 * sm(a * .5 + t * .4, a * 0, sd + 4)); hollow |= (a > H * (.16 + .1 * sm(v * .6, a * 0, sd + 5))) & (v < H * .3)
        on = (v <= topy) & ~hollow; d = topy - v; g1 = sm((a + t * 2.4) * .2 + 90, v * .3, sd); g2 = sm((a + t * 2.4) * .7 + 90, v * .8, sd + 1); thick = 3 + 4 * g2 + 4 * np.clip(a / R + .3, 0, 1); fl_ = np.sin((d * .42 + a * .1) + 2.4 * g1)
        near_h = ((a - H * .4) / (hx + 4)) ** 2 + ((v - H * .36) / (hy + 3.5)) ** 2 < 1
        P = np.where(d < thick, np.where((d > 1) & (d < 3) & (g2 > .5), 5, 4), np.where(d < thick + 1.6, 1, np.where(near_h, 1, np.where(fl_ > .5, 3, np.where(fl_ < -.72, 1, 2))))); P = np.where(v < 2 + 2 * g2, 1, P)
        if s.L == 3: P = np.where((abs(fl_) < .13) & (d > thick + 2) & ~near_h, 6, P)
        on &= sm((a + t * 2) * .28 + 70, v * .28, sd + 7) > np.clip(-a / lg - .45, 0, 1) * 1.6; on &= g1 * .6 + g2 * .4 > out * 1.15 - .2
        D = cells((P * on)[::-1], -lg, -int(v.max())); 
        for q in range(-lg // 2, int(R) - 3):              # blades on its back, streaming behind; roots out of the lip
            if out < .5 and noise2(q + t * 2, sd) > .82: yy = topy[0, q + lg]; [D.setdefault((q - fl(b * .8), -fl(yy + b * .7)), 'g') for b in range(1, 4 + q % 3)]
        for q in (.3, .42, .52):
            if out < .4: [D.__setitem__((fl(H * q + math.sin(e * .9 + t * .5)), -fl(H * .74 - e)), 'u') for e in range(int(5 + 5 * noise2(int(q * 50), sd)))]
        return rim_(D)
    def draw(s, sc, t):
        i = s.t; s.t += 1; N = s.n; u = min(1, (i + 1) / N); s.X = X = s.x + s.go * (1 - (1 - u) ** 1.6); out = max(0, (i - N) / 10); up = min(1, .5 + i * .17)
        if out >= 1: return s.c.each.remove(s.draw)
        for j, (dy, dx, hk) in enumerate(((-9, 2, .9), (0, 6, 1.), (9, -1, .84))): D = s.layer(s.high * hk * up, i + j * 3, 5 + 6 * j, out); sc.put(Cell(D, True), X + dx + out * 7, s.y + dy, shadow=False, z=4)
        for j, q in enumerate(s.load if i < N else ()):          # rolls: over the crest, down ahead, under, up behind; seen whole on the near side
            a = 1.2 - i * .3 - j * TAU / max(1, len(s.load)); big = q.n in ('tree', 'fence'); e = min(1, i / 6); q.c_ = lerp(q.c_[0], X + 4 + math.cos(a) * s.high * .42, e), s.y + (13 if math.sin(a * .5 + j) > -.4 or big else -4), lerp(q.c_[2], s.high * .52 + math.sin(a) * s.high * .36, e); sc.put(Cell(q.T[int(i * .7 + j * 3) % 12], True), *q.c_[:2], lift=q.c_[2], shadow=False, z=5)
        for f in s.c.foes if s.hit else ():
            if not f.hidden and -6 < f.x - X < s.high * .5 + 5 and abs(f.y - s.y) < 17 and i <= N:
                if f not in s.was: s.was.add(f); f.hit(3.4, 0, 2.6, 60); s.c.jolt = 4
                elif not f.big: f.x = max(f.x, X + s.high * .3)
        if i < N:
            for j in range((i + s.L) % 3 > 0): throw(s.K, X + s.high * .5, s.y + s.K.rnd(-12, 12), s.high * s.K.rnd(.3, .9), ('sodlet', 'stone', 'root', 'tuft')[(i + j) % 4], s.K.rnd(2.6, 4.6) * (1 if s.load else .35), s.K.rnd(0, 1.6), life=26, lie=14)
        if i < N: s.bare(X - s.high * .5, i, N)
        if i == N:
            for j in range(4 + 2 * s.L): throw(s.K, X + 12 + s.K.rnd(-4, 12), s.y + s.K.rnd(-14, 14), 12 + s.K.rnd(0, 14), ('turf', 'sod', 'sodlet', 'stone', 'root')[j % 5], s.K.rnd(.8, 3.2) * (1 if s.load else .5), s.K.rnd(.4, 1.8), life=60, lie=22)
            [f.wreck(2., 7, 1) for f in s.was if s.hit and not f.big]
            for j, q in enumerate(sorted(s.load, key=lambda q: q.big)): s.c.scripts.append(s.leaves(q, j * 3))
    def leaves(s, q, n):                        # one after the other they are flung on, the heaviest last
        d = lambda sc, t: sc.put(Cell(q.T[int(t * .5) % 12], True), *q.c_[:2], lift=q.c_[2], shadow=False, z=6); s.c.each.append(d)
        for i in range(n): q.c_ = q.c_[0] + 1.4, q.c_[1], max(8, q.c_[2] - .6); yield
        s.c.each.remove(d)
        q.state = 'gone'; p = throw(s.K, q.c_[0], min(100, q.c_[1]), max(8, q.c_[2]), None, 3. - .5 * (q.big > 1.3), 1.8, 90, q.T, 24); q.lying = p
        while p in s.K.P:
            for f in s.c.foes: not f.hidden and f not in s.was and abs(f.x - p.x) < 13 and abs(f.y - p.y) < 13 and p.up < 24 and (s.was.add(f), f.hit(2.8, 0, 1.8, 40), f.big or f.wreck(1.8, 6, 1))
            yield
    def bare(s, x, i, N): s.K.print_(x, s.y, {(a, b): 'k' if b < -8 + 3 * noise2(a, i) else 'w' if noise2(a + i * 5, b, 2) > .25 else 'u' for a in range(-4, 5) for b in range(-13, 14) if abs(b) < (5 + 8 * noise2((a + i * 4) // 3, 1)) * math.sin(math.pi * (i + 1.4) / (N + 2)) ** .5 and noise2((a + i * 5) // 3, b // 2, 8) > .12}, 46)
