# element_ground.py: a2, the ground: a wide dark whirl made of what it tore up: sods, stones, roots, a fence post, slow and few outside, crumbs fast inside; a turned up pit stays. used by element.py
from element_kit import *
def tilts(px): return [turns(px, 36)[q % 36] for q in (0, 1, 2, 3, 2, 1, 0, -1, -2, -3, -2, -1)]      # a sod only rocks: its grass stays on top
THINGS = {n: (tilts if n[:3] == 'sod' else turns)(sprite(p)) for n, p in dict(
    sod='....l..g...l.g..../..g.gl.gl.gl.gg.l./.gglgllglllglglgg./kglllglgllglglgggk/kggkggkggggkggkggk/kskgkukgkukkgkukwk/.kusuukuuuwukuwwk./.kwuuyuuuwwuwwkk../..kwuuwwuwwwkwk.../...kwwkwwuwk.k..../...k.wk.kwk..k..../..w..k..w.k......./.....w...w.........',
    sodlet='...g.l.g.../.gglglggl../kglglgglggk/kskgkukgkwk/.kuuuwuwwk./..kwuwwkk../...kwk.k.../...w..k....',
    stone='...kkkk.../..kWWyybk../.kWWyybbbk./kWyyybbbnnk/kyyybbbnnnk/kybbbbnnnk./.kbbnnnnk../..kknnkk.../....kk....',
    slab='...kkkkkk../.kkyyybbk./kWyybbbbnk/kyybbnnnnk/.kbbnnnkk./..kkkkk....',
    root='u......../wu....uu./.wu..uw../..wuuw.../...wu..../..wuuw.../.wu..wuu./.w.....wu/w........',
    post='..kk../.ksuk./ksuuwk/ksuuwk/ksuuwk/ksuuwkkkkkk/ksuuwkssuuuk/ksuuwkuuuww/ksuuwkkkkk/ksuuwk/ksuuwk/ksuuwk/ksuuwkkkk/ksuuwkssuk/ksuuwkuuwwk/ksuuwkkkk/ksuuwk/ksuuwk/.kuuwk/.kuwk./..kuk./..kwk./...k..',
    clod='..kkk./.kuuwk/kuuwwk/kuwwk./.kkk..').items()}
THINGS.update({n: [turns(sprite(q), 40)[i % 40] for i in (0, 1, 2, 3, 3, 2, 1, 0, -1, -2, -2, -1)] for n, q in dict(      # turf as it is torn out: a thick head of grass, little earth under it
    turf='...g...g..g....g../.g.gg.ggg.gg..gg.g/.ggggggglggggggggg/ggglgggggggglgggggg/kggggkggggkgggkggk/kukgkuukgkuukkukwk/.kuuukuuuwukuuwwk./..kuukuuwwukwwkk../...kkuwwkuwwkk..../....k.wk..kw.k..../......w...k.......',
    tuft='..g..g.g../.gggggg.g/ggglggggg/kgggkgggk/kukgkuukk/.kuuwuwk./..kkwwk../...w.k...').items()})
OFF = (('turf', 'tuft', 'tuft', 'stone', 'tuft'), ('turf', 'stone', 'tuft', 'turf', 'root', 'tuft', 'stone', 'turf'), ('post', 'turf', 'tuft', 'slab', 'turf', 'tuft', 'root', 'turf', 'stone', 'tuft', 'turf', 'tuft'))
WHAT = (('sodlet', 'clod', 'sodlet'), ('sod', 'stone', 'root', 'sodlet', 'stone'), ('post', 'sod', 'slab', 'sod', 'root', 'stone', 'sodlet'))
class Ground(Kit):
    SAYS = {'let go: a storm of fire goes off ahead': 'let go: the ground itself goes off ahead', 'at three it takes fire off his veins': 'at three it tears the ground up', 'fire from his rims: it stands as high as the view': 'it tears up more: it stands as high as the view',
        'let go: they come down burning': 'let go: they come down, and stones on them', 'and both down: there it stands, and burns': 'and both down: there it stands, full of stones'}
    def beaten(s, P, L, h, t, sd, i, q):
        if s.L == 1 and i % 2: return rags(P, L, h * .6, t, sd, 'Wyb')
        rags(P, L, h * .8, t, sd, 'uwk', .35 + .3 * q); L and i < 1 + s.L and lay(P, THINGS[('sodlet', 'clod', 'stone', 'clod')[i]][(t + i * 5) % 12], *L[-1])
    def __init__(s, L): super().__init__(L); s.down = []
    def reach(s, k): return .78 + .55 * math.sin(k * 2.2) - .1 * k
    def whirl(s, w, sc, t):
        if w.size < .12 and not w.goal: return
        F, B = {}, {}; H = w.h * w.size * .8; R = w.r * 1.32 * w.size ** .7; L = s.L
        if not w.goal and w not in s.down: s.down.append(w); s.drops(w, H, R, t)
        for i in range(3 - L): thread(w, F, B, t, i + 1, lambda k: .5 + .5 * k, 1.1, .26)
        if s.goes(w): w.since = getattr(w, 'since', t); H *= (1 - .34 * min(1, (t - w.since + 1) / 9)) * (1 - .45 * w.thin); s.off(w, F, B, H, R, t)
        eye = getattr(w, 'eye', 0); off = s.goes(w); RR = (lambda k: s.girth(w, R, k, t)) if off else lambda k: R * (.66 + .34 * math.sin(k * 2.4 + .2))
        for near in (False, True):              # the earth itself: thin torn veils laid round a squat barrel, one sees through; let go they are wide and low
            X, U, K, A, Z = skin(w, t, RR, .42, .27, .3, near)
            if not len(X): continue
            q = A * 7; V = .62 * flow(q, K * 9 - t * .05, 7, 3) + .38 * flow(q * 3, K * 19, 21, 6); need = (.63, .575, .53)[L - 1] + (0 if near else .06) + .05 * K + .25 * np.clip((K - .74) / .26, 0, 1) + (.24 if off else .5) * w.thin - .12 * np.clip(1 - K / .15, 0, 1)
            for x, u, z, v, n0 in zip(X, U * .8 * (H / (w.h * w.size * .8)), Z, V, need + .015 * off):
                if v > n0: w.put(F, B, x, u, 1 if near else -1, 'w' if not near else 'u' if v > n0 + .13 and z > .3 else 'k' if v < n0 + .025 else 'w')
        for i in range(12 + 14 * L):            # crumbs, fast, close in: short dashes that climb
            v = .3 + .16 * noise2(i, 1); a = i * 1.9 - t * v; k = (i * .137 + t * .012 * (1 + noise2(i, 4))) % 1
            if noise2(i, 9) < w.thin or k > w.size: continue
            x, _ = w.axis(k); r = R * (.34 + .5 * k) * (.8 + .5 * noise2(i, 5)); z = math.sin(a)
            for e in range(2 + i % 3): b = a + e * .09; w.put(F, B, x + math.cos(b) * r, k * H * 1.08 - math.sin(b) * r * .28, z, 'kwuu'[min(3, e + (z > 0))])
        for x, y, z, n, g in s.big(w, H, R, t) if w.goal else (): (F if z >= 0 else B).update({(fl(x) + a, fl(-y) + b): c for (a, b), c in g.items() if fl(-y) + b < 4})
        put2(sc, w, F, B)
        if w.goal: s.pit(w, sc, t, R)
    storm = whirl
    def goes(s, w): return s.film == 'heavy_a' and (w.vx > 1 or hasattr(w, 'since'))
    def girth(s, w, R, k, t): return R * (.8 + .34 * math.sin(k * 2.9 + .3)) * (.86 + .34 * min(1, (t - w.since) / 14))
    def off(s, w, F, B, H, R, t):               # let go every sod hangs on the edge of a veil: behind each what crumbles off it on its way round
        for i, (x, y, z, n, g, a, r, x0, k) in enumerate(s.parts(w, H, R, t)):
            long = (22 if n == 'turf' else 15) + 7 * s.L
            for j in range(3, long):
                b = a + j * 1.15 / max(9, r); u = j / long; h = (4.4 if n == 'turf' else 2.8) * (1 - u) * (.5 + .9 * soft(j * .7, i * 5 + t * .2, 3))
                for e in range(-fl(h * .5), fl(h * .6) + 1):
                    if soft(j * .9 - t * .3, e * 1.3 + i * 7, 9) > .27 + .42 * u: w.put(F, B, x0 + math.cos(b) * r, k * H * 1.05 + 3 - math.sin(b) * r * .3 - 3 - e - 3 * u, math.sin(b), 'g' if e > h * .3 and u < .6 else 'k' if e < -h * .3 else 'u' if e > 0 and z > 0 else 'w')
    def parts(s, w, H, R, t):
        w.since = getattr(w, 'since', t); W_ = OFF[s.L - 1]; 
        for i, n in enumerate(W_):
            a = i * TAU * .382 + .4 * noise2(i, 6) - t * (.13 + .06 * noise2(i, 3)); k = (.1 + .86 * (i + .4) / len(W_)) * min(1, w.size * 1.1) + .04 * math.sin(t * .13 + i * 2); x, _ = w.axis(k); r = s.girth(w, R, k, t) * (1. + .1 * noise2(i, 8))
            yield x + math.cos(a) * r, k * H * 1.05 + 4 - math.sin(a) * r * .3, math.sin(a), n, THINGS[n][int(t * (.16 + .1 * noise2(i, 5)) * (1 if i % 3 else -1) + i * 5) % 12], a, r, x, k
    def big(s, w, H, R, t):
        if s.goes(w): yield from (q[:5] for q in s.parts(w, H, R, t)); return
        W_ = WHAT[s.L - 1]
        for i, n in enumerate(W_):
            v = .062 + .05 * noise2(i, 3); a = i * TAU / len(W_) * 1.02 + .5 * noise2(i, 6) - t * v * 1.5; k = (.2 + .68 * ((i * .618 + .5) % 1)) * min(1, w.size * 1.1) + .05 * math.sin(t * .11 + i * 2); x, _ = w.axis(k); r = R * s.reach(k) * (.86 + .24 * noise2(i, 8))
            yield x + math.cos(a) * r, k * H * 1.05 + 4 - math.sin(a) * r * .3, math.sin(a), n, THINGS[n][int(t * (.09 + .07 * noise2(i, 5)) * (1 if i % 3 else -1) + i * 5) % 12]
    def drops(s, w, H, R, t):                   # it lets go: each thing goes the way it was going, falls, lies and is taken by the grass
        go = s.goes(w)
        for x, y, z, n, g in s.big(w, H, R, t):
            def land(p, n=n, g=g): low = max(b for _, b in g); s.print_(p.x, p.y, {(a, b - low + 1): c for (a, b), c in g.items()}, 22 if n != 'post' else 26, 10); s.spray('dirt', p.x, p.y, 1, 3, 1.3, s.rnd(0, 360))
            s.add(w.x + x, w.y + z * 5, max(1, y), z * (2. if go else 1.1) + w.vx * .6, 0, s.rnd(-1.6, -.2) if go else s.rnd(.6, 1.8), .5 if go else .3, 60, lambda p, g=g: g, land, 2)
    def pit(s, w, sc, t, R):                    # its foot: a torn hole, dark, its near lip heaped with earth and turned grass; more on one side
        if s.n % 6 == 1: s.mark(s.c, w.x, w.y, R * .62, None, 38)
        D = {}; r = R * .72
        for i in range(9 + 2 * s.L):
            a = i * TAU / (9 + 2 * s.L) + .3 * noise2(i, 4); hi = (2.4 + 3.4 * noise2(i, 8)) * w.size * (1 + .3 * math.sin(t * .5 + i * 2)); wd = 2 + 3 * noise2(i, 9)
            if math.sin(a) < -.2: continue
            for e in range(-math.ceil(wd), math.ceil(wd) + 1):
                for j in range(int(hi * (1 - (e / (wd + 1)) ** 2) + .8)): D[fl(math.cos(a) * r + e), fl(math.sin(a) * r * .34 - j)] = 'g' if j > hi * .6 and i % 2 else 'u' if e < 0 and j else 'w'
        sc.put(Cell(D, True), w.x, w.y + 2, shadow=False, z=4)
    def ring(s, w, sc, t):                      # round him: a low wall of sods and stones, each its own size, and earth between them
        F, B = {}, {}; N = {1: ('sodlet', 'clod', 'stone'), 2: ('sod', 'stone', 'root', 'clod', 'sodlet'), 3: ('sod', 'slab', 'root', 'clod', 'sodlet', 'stone')}[s.L]
        for i in range(3):
            g = w.on[i]
            if g <= 0: continue
            up, rr, v, tilt, a0 = w.WAYS[i]; sg = 1 if v > 0 else -1; R0 = w.r * rr
            for j in range(int(110 * g)):
                u = j / 110; a = a0 + v * 1.1 * t - sg * u * 4.4; z = math.sin(a); R = R0 * (1 + .12 * u); x = math.cos(a) * R; y = up * .8 - z * R * .34 + tilt * x; h = (2 + 1.6 * s.L) * soft(u * 40, i * 7 + t * .1, 5) * (1 - .7 * u) * (.6 if z > 0 else 1.2)
                for e in range(int(h + .6)): soft(u * 60, e * 1.5 - t * .5, 8) > .36 and w.put(F, B, x, y + e, z, 'k' if e == 0 and z >= 0 else 'w' if z < 0 or e < h * .5 else 'u')
            for j, n in enumerate(N):
                if j / len(N) > g: continue
                a = a0 + v * 1.1 * t - sg * (.15 + j * 4.2 / len(N) + .4 * noise2(j, i)); z = math.sin(a); R = R0 * 1.04; x = math.cos(a) * R; y = max(2, up * .8 - z * R * .34 + tilt * x + 2 + 3 * noise2(i, j)); (F if z >= 0 else B).update({(fl(x) + p, fl(-y) + q): c for (p, q), c in THINGS[n][int(t * .2 + j * 5) % 12].items()})
        for D, dy in ((B, -3), (F, 4)): D and sc.put(Cell(D, True), w.x, w.y + dy, lift=dy, shadow=False, z=dy * 1.5)
        F and s.n % 9 == 0 and s.mark(s.c, w.x + s.rnd(-1, 1) * w.r, w.y + s.rnd(4, 11), 6, None, 34)
    def swath(s, me, name):                     # the way of a wrist: a spray of earth, clods in it, thick at the wrist, scattered behind
        def d(sc, t):
            P = s.way(me, name, sc, t); D = {}; n = len(P)
            for i, (x, y) in enumerate(P):
                k = (i + 1) / n; r = math.hypot(x - me.f * 6, y + 16) or 1; ux, uy = (x - me.f * 6) / r, (y + 16) / r
                for e in range(int((3 + 2 * s.L) * k ** .7)):
                    if soft(i * .9, e * 1.6 + t, 4) > .42 + .4 * (1 - k): D[fl(x + ux * (6 - e)), fl(y + uy * (6 - e))] = 'u' if e < 2 else 'w'
                if i % 11 == 6 and s.L > 1: lay(D, THINGS['clod'][(i + t) % 12], x + ux * 8, y + uy * 8)
            D and sc.put(Cell({q: v for q, v in D.items() if q[1] <= 3}, True), me.x, me.y, shadow=False, z=.3)
        return d
    def mark(s, c, x, y, rx, ry=None, life=40): # turned up turf: a hole with a far wall, sods over its rim
        px = {}; q = s.n; rx = max(3, rx)
        for a in range(-fl(rx * 1.3), fl(rx * 1.3) + 1):
            for b in range(-fl(rx * .5) - 1, fl(rx * .5) + 2):
                m = math.hypot(a / rx, b / (rx * .36 + 1)) + (soft(a * .8, b * 1.4, q) - .5) * .7
                if m < 1.15: px[a, b] = ('u' if b < 0 and m > .5 else 'k' if m < .5 else 'w') if m < .86 else 'g'
        s.print_(x, y, px, life)
    def scuff(s, c, x, y, r, life=44): s.mark(c, x, y, r * .8, None, min(life, 36))
    def spray(s, kind, x, y, up, n, power, way):
        for i in range(n): a = math.radians((way or 0) + s.rnd(-60, 60)); v = power * s.rnd(.3, .9); C = s.r.choice(('uw', 'wk', 'gu', 'yb')); s.add(x, y, max(.5, up), math.cos(a) * v, math.sin(a) * v * .3, s.rnd(.8, 2.2), .24, 40, lambda p, C=C: {(0, 0): C[0], (1, 0): C[0], (0, 1): C[1], (1, 1): 'k'}, lambda p, C=C: s.print_(p.x, p.y, {(0, 0): C[0], (1, 0): C[1]}, 14, 8))
    def sign(s, f, n):                          # stack, stun: stones lie on him: one, two, three, then he cannot move
        D = {}
        for i in range(s.L): lay(D, THINGS[('clod', 'clod', 'stone')[i]][(3 * i) % 12], (-4, 4, 0)[i], -f.high + (1, 2, -2)[i] - max(0, 6 - n) * 2)
        return D
