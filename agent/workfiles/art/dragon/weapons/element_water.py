# element_water.py: b1, water: a spout on its side: long smooth strands that run the whole way and wind round each other, foam on their backs, drops flung off; then rain, a wet shine, puddles. used by element.py
from element_kit import *
GOB = [{(0, 0): 'W', (1, 0): 'y', (0, 1): 'y', (1, 1): 'b', (2, 1): 'n', (1, 2): 'n'}, {(0, 0): 'W', (0, 1): 'y', (1, 1): 'b', (0, 2): 'b', (1, 3): 'n'}, {(0, 0): 'W', (1, 0): 'W', (2, 0): 'y', (1, 1): 'b', (2, 1): 'b', (3, 1): 'n'}]
class Water(Kit):
    SAYS = {'his rims are hot: what turns in it burns': 'what turns in it is water now', 'let go: a gust of fire, and they in it': 'let go: a wave, and they in it', 'open again: the fire goes on to the next': 'open again: the water goes on to the next',
        'the heavy takes them off their feet, and his fire': 'the heavy takes them off their feet, under water', 'and the last one, burning': 'and the last one, drenched', 'and it takes fire off his rims': 'and it turns to nothing but water', 'let go: a drill of flame, and they in it': 'let go: a spout of water, and they in it'}
    def __init__(s, L): super().__init__(L); s.over = []
    def strand(s, D, P, wide, t, seed, back=False, foam=1.):         # a smooth cord of water along P (x, y): light on its back, dark below, foam in uneven caps
        n = len(P)
        for i, (x, y) in enumerate(P):
            u = i / max(1, n - 1); w = wide(u); c = fl(w)
            if c < 1: continue
            cap = max(0, math.sin(i * .33 - t * .9 + seed * 2) + .7 * math.sin(i * .13 + seed)) * foam * min(1.6, w * .4); top = fl(y - w / 2)
            for e in range(c): D[fl(x), top + e] = ('b' if e < c * .5 else 'n') if back else 'y' if e < c * .3 and c > 1 else 'b' if e < c * .7 or c == 1 else 'n'
            if not back:
                for e in range(fl(cap) + 1): D[fl(x), top - e] = 'W'
                w > 2.5 and D.setdefault((fl(x), top + c), 'n')
    def rope(s, N, F, w, t, Lp):                # at 1 and 2: no body, only cords laid round each other, two thin ones, then three thick ones: they cross again and again, foam on each crest that breaks off into drops
        go = w.way; n, rr, wt, turn = ((2, .5, 3.1, 8.), (3, .68, 5.6, 8.6))[s.L - 1]; m = int(Lp * (1.03 if go > 0 else .97))
        for i in range(n):
            run, near = [], None; wi = wt * (1., .72, .86)[i]; cut = 1. if go > 0 else (1., .84, .92)[i]
            for j in range(3, m + 1):
                k = j / Lp; a = i * TAU / n + k * turn + .5 * math.sin(k * 5 + i * 2) - t * .36 * go; z = math.sin(a); gone = w.thin * 1.2 > (k if go > 0 else 1 - k) or k > cut; y = -w.mid(k) - math.cos(a) * w.rad(k) * rr; side = z > -.12
                if side != near or gone or j == m:
                    if len(run) > 3: s.cord(N if near else F, run, wi, t, i * 3 + int(run[0][0]) // 9, near, Lp, go)
                    run = [] if gone else run[-1:]; near = side
                if not gone: run.append((j, y, abs(z), w.rad(k) / w.R))
    def cord(s, D, Q, wi, t, seed, near, Lp, go):
        n = len(Q)
        for i, (x, y, z, big) in enumerate(Q):
            k = x / Lp; u = i / (n - 1); h = wi * (.45 + .55 * z) * (.62 + .5 * big) * min(1, (1.05 - k) * (7 if go > 0 else 3.6), k * 9 + .3) * (1 if near else .62) + (.7 if near else .4) * (soft(i * .8 - t * .7 * go, seed) - .5); c = fl(h)
            if c < 1: continue
            top = fl(y - h / 2); X = fl(x); foam = near and (0 if go > 0 else .25 * k) + .35 * math.sin(u * math.pi) + soft(x * .55 - t * 1.1 * go, seed, 5)
            for e in range(c): D[X, top + e] = ('b' if e < c * .4 else 'n') if not near else 'y' if e < c * .28 and c > 2 else 'b' if e < c * .66 or c < 2 else 'n'
            if not near: continue
            c > 3 and D.setdefault((X, top + c), 'k' if s.L > 1 and soft(x * .7 - t, seed, 2) > .5 else 'n')
            if foam > .52:
                for e in range(1 + (foam > .8) + (foam > 1.05)): D[X, top - e] = 'W'
            elif c > 2 and foam > .4: D[X, top] = 'W'
            if foam > .72 and noise2(X + t // 2 * go, seed) > .72: d = 3 + int(4 * noise2(X, t // 2, seed)); D[X - go * d // 2, top - d] = 'W'; D[X - go * d // 2 + 1, top - d] = 'y'; d > 4 and D.update({(X - go * d // 2, top - d + 1): 'b'})
            for e in range(int(max(0, soft(x * .5 - t * .9 * go, seed, 11) - .3) * (8, 15)[s.L - 1] * z)):      # what hangs from it and is dragged along: thin torn glass, slanted, its lower edge in drops
                q = soft((x + e * go) * .8 - t * .9 * go, e * .6, seed + 7)
                if q > .3 + .035 * e: D.setdefault((X - go * (e // 2), top + c + e), 'y' if q > .86 else 'b' if q > .6 else 'n')
    def bore(s, w, sc, t):
        if not w.goal:
            if w not in s.over: s.over.append(w); s.rain(w)
            if w.thin > .9: return
        N, F = {}, {}; Lp = w.h * w.size; n = (3, 4, 5)[s.L - 1]; go = w.way; end = 1.03
        if s.L < 3: s.rope(N, F, w, t, Lp); n = 0
        J, Kk = np.meshgrid(np.arange(0, max(2, fl(Lp * 1.02))), np.arange(-46, 47)); kj = np.arange(J.shape[1]) / Lp; Rj = np.array([w.rad(k) * (1.02 + .1 * math.sin(k * 15 - t * .5 * go)) for k in kj]); Mj = np.array([w.mid(k) for k in kj]); e = Kk / Rj[None, :]; inside = np.abs(e) <= 1; a = np.arccos(np.clip(e, -1, 1)); k_ = J / Lp      # its body: dark glass, the turn seen in it as long slanted lights
        q = a / TAU * 6 + k_ * 5.2 - t * .345 * go; v = .7 * flow(q, k_ * 4 - t * .12 * go, 6, 9) + .3 * flow(q * 2, k_ * 9 - t * .2 * go, 12, 12); broke = not w.goal and go > 0; rest = .42 * w.thin + .9 * w.thin * flow(k_ * 11 + 3, Kk / 6. + 9, 64, 23) if broke else w.thin * 1.25 - (k_ if go > 0 else 1 - k_) * .9; cover = (.7, .47, .2)[s.L - 1] + np.maximum(0, rest) + .5 * np.maximum(0, np.abs(e) - .82) + (.8 * np.maximum(0, k_ - .9) if go > 0 else np.maximum(0, k_ - .5 - .25 * flow(Kk / 5. + t * .3, k_ * 3, 64, 21)) * 4)
        for r, c in zip(*np.nonzero(inside & (v > cover))) if s.L > 2 and (go > 0 or w.thin < .6) else (): d = v[r, c]; F[int(J[r, c]), fl(-Mj[c] + broke * w.thin ** 2 * 11) + int(Kk[r, c])] = 'k' if e[r, c] > .55 and d < .6 else 'b' if .55 < d < .62 else 'n'
        for i in range(22 if s.L > 2 else 0):    # the sheet between them: thin lines of flow, all one way, dark behind, sky blue before
            p = i * .618 + t * .03 * go; k0 = p % 1; no = i + 31 * math.floor(p); a0 = noise2(no, 2) * TAU
            for j in range(int(Lp * (.1 + .2 * noise2(no, 4)))):
                k = k0 + j / Lp; a = a0 + k * 5.4 - t * .36 * go; z = math.sin(a)
                if broke and noise2(no, j // 5, 7) < w.thin * 1.3: continue
                if k > (1 if go > 0 else .86) or not broke and (k if go > 0 else 1 - k) < w.thin * 1.2: continue
                if z < .1: continue
                y = fl(-w.mid(k) - math.cos(a) * w.rad(k) * .9); (N if z > .1 else F)[j + fl(k0 * Lp), y] = 'b' if z > .1 else 'n'; z < 0 and F.update({(j + fl(k0 * Lp), y + 1): 'n'})
        for i in range(n):
            off = i * TAU / n; run = {0: [], 1: []}; last = None; m = int(Lp * (end if go > 0 else (.92, .78, .97, .84, .72)[i])); wt = (1.7, 3.6, 5.6)[s.L - 1] * (1.3, .6, 1., .45, .8)[i]
            near = None
            for j in range(4, m + 1):
                k = j / Lp; a = off + k * 5.4 - t * .36 * go; z = math.sin(a); R = w.rad(k); gone = soft(j * .16 + i * 5, i * 3, 17) < w.thin * 1.05 if broke else w.thin * 1.2 > (k if go > 0 else 1 - k); y = -w.mid(k) - math.cos(a) * R * .94 + (broke and w.thin ** 2 * (9 + 7 * (i % 3)) + 4 * w.thin * math.sin(j * .3 + i * 2))
                if (z > 0) != near or gone or j == m:
                    if near is not None and len(run_) > 2: run[near].append(run_)
                    run_ = run_[-1:] if near is not None and run_ and not gone else []; near = z > 0
                if not gone: run_.append((j, y, abs(z), R))
            for side in (0, 1):
                for Q in run[side]: s.strand(N if side else F, [q[:2] for q in Q], lambda u: (wt * (.35 + .65 * math.sin(math.pi * u) ** .5) * (.55 + .6 * Q[min(len(Q) - 1, int(u * len(Q)))][3] / w.R)) * (1 if side else .6), t, i * 3, not side, 1. if s.L > 1 else .5)
        if s.L > 1 and w.thin < .4 and w.size > .5:     # where it strikes, or where it is drawn from: a crown of water, bent arms of four lengths
            x0, y0 = (Lp, -w.lo) if go > 0 else (Lp * .98, -w.lo)
            for m, a in enumerate((-70, -35, 5, 40, -100)[:2 + s.L]):
                p = (t * .09 + m * .31) % 1; l = (13, 17, 12, 8, 9)[m] * (.5 + .5 * s.L / 3); b = math.radians(a)
                for j in range(int(l * p), int(l * min(1, p * 2.2))): q = j / l; x, y = x0 + math.cos(b) * j, y0 + math.sin(b) * j + 9 * q * q; N[fl(x), fl(y)] = 'W'; N[fl(x), fl(y) + 1] = 'y' if q > .5 else 'b'; q < .5 and N.update({(fl(x), fl(y) + 2): 'n'})
        if w.thin < .5 and w.size > .4:          # foam torn off its front edge and its back: shreds that slide backward and fall behind
            for m in range(2 + 3 * s.L):
                p = t * .07 + m * .41; u = p % 1; b = math.floor(p); l = 3 + 6 * noise2(m, b, 2) * (.5 + .25 * s.L); f0 = m % 3 != 2; k = (1.03 - .3 * u if f0 else .75 * noise2(b, m, 4) + .1) if go > 0 else noise2(b, m, 4) * .8 + .15; R = w.rad(k); x, y = Lp * k + (4 * (1 - u) if f0 and go > 0 else 0), -w.mid(k) - R * (.4 + .9 * noise2(m, b, 6)) - 5 * u + 9 * u * u
                for j in range(int(l * (1 - .6 * u))): [N.__setitem__((fl(x - go * j), fl(y - 1.5 * math.sin(j * .5) + e)), 'W' if not e else 'y') for e in range(1 + (j < l * .45 and j > 0))]
        if s.L > 2 and not w.goal and go > 0:   # it breaks along its whole length: gobs and foam out of every cord, down to the puddles
            own = s.r; s.r = random.Random(s.n)      # its own dice: what comes later stays as it was
            for _ in range(9): k = s.rnd(.03, 1.); s.drop(w.x + w.f * Lp * k, w.y + s.rnd(-3, 5), max(2, w.mid(k) + s.rnd(-.8, 1.) * w.rad(k)), w.f * s.rnd(.1, 1.1), s.rnd(-.4, 1.2)); s.P[-1].land = None
            s.r = own
        hx, hy = w.me.brow; hx -= w.me.collar[0]; N = {q: v for q, v in N.items() if q[1] <= 1 and not (q[0] < hx + 13 and abs(q[1] - hy) < 9)}; F = {q: v for q, v in F.items() if q[1] <= 0}
        for D, z in ((F, -3), (N, 3)): D and sc.put(Cell({(w.f * a, b): v for (a, b), v in D.items()}, True), w.x, w.y + (1 if z > 0 else -1), lift=1 if z > 0 else -1, shadow=False, z=z)
        if w.size > .5 and w.goal:
            for _ in range(1 + (s.L > 1 and s.n % 2)):       # drops, off its rim, outward
                k = s.rnd(.15, 1); up = s.r.random() < .7; R = w.rad(k); s.drop(w.x + w.f * Lp * k, w.y + s.rnd(-1, 4), max(1, w.mid(k) + (R if up else -R * .4)), w.f * go * s.rnd(.2, 1.4), s.rnd(.8, 2.3) if up else .2)
            s.n % 3 == 0 and s.wet(w.x + w.f * Lp * s.rnd(.2, 1.), w.y + s.rnd(-1, 4), s.rnd(4, 8), 30)
    def gust(s, P, L, wide, t, m, g):           # the points of the ruff strike, a sheet of water goes out: a cord with a foam front, glass hanging under it in shreds
        if len(L) < 4: return
        for q, off in ((1, 0), (0, math.pi)) if s.L < 3 else (): run = [(x, y + (1. + 1.3 * s.L) * math.sin(i * .17 - t * .8 + m + off) * math.sin(math.pi * i / len(L)) ** .6, .35 + .65 * math.sin(math.pi * i / len(L)), .8) for i, (x, y) in enumerate(L)]; s.cord(P, run, (2.4 + 1.3 * s.L) * (1 - .05 * g) * (1, .7)[q], t, m * 3 + q, not q, L[-1][0] * 1.12 + 1, 1)
        for i, (x, y) in enumerate(L if s.L > 2 else ()):
            u = i / len(L); h = wide * (.55 + .4 * s.L) * math.sin(math.pi * (.12 + u * .6)) * (1 - .05 * g) + 3 * soft(i * .35 - t, m, 5)
            for e in range(1, fl(h)): soft(i * .4 - t * .8, e * 1.1 + m * 9, 4) > .3 + .34 * e / h - .06 * s.L + .3 * max(0, .3 - u) and P.__setitem__((fl(x), fl(y) + e), 'b' if soft(i * .3 - t * .9, e * 2.4 + m, 6) > .56 else 'n')
        if s.L > 2: s.strand(P, L, lambda u: (1.1 + .7 * s.L) * math.sin(math.pi * min(1, .1 + u * .7)) * (1 - .05 * g), t, m * 3, False, .8)
        x, y = L[-1]
        for j in range(4 + 2 * s.L): a = -1.9 + j * .42; l = 3 + 6 * noise2(j, m + int(g), 5) + 1.5 * s.L; [P.__setitem__((fl(x + math.cos(a) * q), fl(y + 1 + math.sin(a) * q * .8 + q * q * .05)), 'W' if q < l * .7 else 'y') for q in range(int(l))]
    def licks(s, D, P, t, tall, lean=0.):       # round the shut ribs: water pressed out between them, short bent jets that break into gobs
        for m, (x, y) in enumerate(P):
            a = -1.57 + (m - len(P) / 2 + .5) * .5; l = tall * (.55 + .5 * soft(t * .7, m * 9, 3))
            for j in range(int(l)): q = j / l; X, Y = x + math.cos(a) * j, y + math.sin(a) * j + 9 * q ** 2.4; D.update({(fl(X), fl(Y)): 'W' if q > .6 or j % 5 == t % 5 else 'y', (fl(X) + 1, fl(Y)): 'b'}); q < .6 and D.setdefault((fl(X) + 1, fl(Y) + 1), 'n')
            lay(D, GOB[m % 3], X, Y + (t + m * 3) % 6)
    def drop(s, x, y, up, vx, vu, life=60):
        i = s.r.randrange(3); big = s.r.random() < .25 + .1 * s.L
        def look(p): return GOB[i] if big else {(0, 0): 'W', (-fl(p.vx * .8), fl(p.vu)): 'y', (-fl(p.vx * 1.4), fl(p.vu * 1.6)): 'b'}
        def land(p): s.r.random() < .5 and [s.P.append(Bitty(p.x, p.y, 1, q * s.rnd(.4, .9), 0, s.rnd(.7, 1.3), .25, 9, lambda p: {(0, 0): 'W'})) for q in (-1, 1)]; big and s.wet(p.x, p.y, 3, 26)
        s.add(x, y, up, vx, 0, vu, .24, life, look, land)
    def rain(s, w):                             # it lets go all at once: what it held comes down along its whole way and lies there
        for i in range(14 + 10 * s.L): k = s.rnd(.05, 1.1); s.drop(w.x + w.f * w.h * k, w.y + s.rnd(-4, 5), max(2, w.mid(k) + s.rnd(-.9, 1.3) * w.rad(min(1, k))), w.f * w.way * s.rnd(0, .8), s.rnd(-.5, 2.2))
        for i in range(1 + s.L): s.wet(w.x + w.f * w.h * (.25 + .75 * i / (s.L + 1)) + s.rnd(-4, 4), w.y + s.rnd(0, 4), s.rnd(7, 8 + 2 * s.L), 38, True)
    def wet(s, x, y, r, life, pool=False):      # wet grass: short lying glints; a puddle: dark water with a broken edge, the sky in it
        px = {}; q = s.n + len(s.M)
        for a in range(-fl(r * 1.3), fl(r * 1.3) + 1):
            for b in range(-3, 4):
                m = math.hypot(a / r, b / (r * .28 + .6)) + (soft(a, b * 2, q) - .5) * .8
                if pool and m < .9: px[a, b] = 'n' if b < 0 and m > .45 or m > .72 else 'y' if soft(a * .7, b * 3, q + 1) > .66 else 'b'
                elif m < 1.1 and soft(a * 1.2, b * 4, q + 2) > .52: px[a, b] = 'g' if pool or soft(a * .8, b * 5, q + 3) < .68 else 'y'
        s.print_(x, y, px, life, 12)
    def wheel(s, w, sc, t):                     # what turns in his ruff: gobs of water on two smooth cords, one more for every pull: the count
        if not w.E and not w.hot or w.me.dir not in ('right', 'left') or w.me.m.get('shut', 0) > .05: return
        D = {}
        for m in range(min(3, 1 + len(w.E) // 5) if w.E else 0): a0 = t * w.v * (1, .8, 1.2)[m] + m * 2.2; P = [w.me.rim(a0 + i / 40 * (2.4, 2., 1.5)[m], (.86, .55, .98)[m]) for i in range(41)]; [D.update({(fl(x) + 5, fl(y) + e): s.CORD[e]}) for i, (x, y) in enumerate(P) for e in range(fl(1 + 2.4 * math.sin(math.pi * i / 40)))]
        for i, e in enumerate(w.E): x, y = w.me.rim(e[0], lerp(1.8, e[1], min(1, e[4] / 7))); lay(D, s.gob(i, t), x + 5, y)
        s.onwheel(w, sc, D)
    CORD = 'Wybn'
    def gob(s, i, t): return GOB[i % 3]
    def onwheel(s, w, sc, D): hx, hy = w.me.brow; D = {k: v for k, v in D.items() if not (hx - 5 < k[0] < hx + 14 and abs(k[1] - hy) < 7) and k[1] <= 0}; sc.put(Cell({(w.me.f * a, b): v for (a, b), v in D.items()}, True), w.me.x, w.me.y + 1, lift=1 + w.me.m['lift'], shadow=False, z=w.me.z + 1)
    def spray(s, kind, x, y, up, n, power, way): [s.drop(x, y, max(1, up), math.cos(math.radians((way or 0) + s.rnd(-40, 40))) * power * s.rnd(.4, .9), s.rnd(.3, 1.8)) for _ in range(n)]
    def mark(s, c, x, y, rx, ry=None, life=40): s.wet(x, y, rx, life, True)
    def scuff(s, c, x, y, r, life=44): s.wet(x, y, r, min(life, 32))
    def sign(s, f, n):                          # stack, drenched: water runs down him and drips
        D = {}
        for i in range(1 + s.L):
            x = (-5, 3, 0, 6)[i]; u = (n * .11 + i * .37) % 1; y = -f.high + 2 + fl(u * (f.high + 1)); D[x, y] = 'W'; D[x, y - 1] = 'y'; u > .3 and D.update({(x, y - 2): 'b'})
        return D
