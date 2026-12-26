# twister_air.py: the wind of chapter 3: torn ribbons that turn round an axis (Whirl: standing, lying as a drill, round him), the hard gust, what goes round in it. used by twister.py only
from arena import *
from wings_air import *
TAU = math.tau
# crest, body, under, behind, by what it took up
AIR = dict(wind='Wybn', grass='Wgnn', dust='suuw', fire='souw')
VEIL = dict(wind='bnn', grass='bgn', dust='uwu', fire='wwu')      # the body between the bands: lit side, dark side and rims, behind
BITS = dict(wind='yW', grass='gg', dust='uw', fire='os')
def rnd(a, b): return random.uniform(a, b)
class Band:                                         # one torn strip of wind: born short, runs long, thins and is gone; the next one is another
    def __init__(s, k, wide, slow, seed): s.k, s.a, s.t, s.seed = k, rnd(0, TAU), 0, seed; s.long = rnd(.34, .8) * TAU * (1 if k < .72 else .42); s.w = wide; s.v = slow; s.life = rnd(15, 34); s.r = rnd(.88, 1.34); s.tilt = rnd(-.16, .3); s.tip = rnd(0, TAU); s.out = rnd(.1, .6)
class Whirl:
    """x, y its foot; h high, r wide above, n bands; axis(k) -> x, up, along x, along up; gain(k) -> radius share; kind wind grass dust fire; size grows from 0; open: how flat one sees its rings"""
    def __init__(s, c, x, y, h, r, n, kind='wind', turn=.3, seed=1, open_=.3):
        s.c, s.x, s.y, s.h, s.r, s.n, s.kind, s.turn, s.open = c, x, y, h, r, n, kind, turn, open_; s.size = .05; s.goal = 1; s.lean = 0; s.leaning = .16; s.bow = [0.] * 12; s.vx = 0; s.ph = rnd(0, 9); s.bands = []; s.riders = []; s.mix = {}; s.thin = 0; s.foot = True; s.rope = kind == 'fire'; s.seed = seed; s.next = 0; s.lying = False
    def axis(s, k):                                 # it leans, and its middle hangs behind its foot, unevenly
        t = s.c.t + s.ph; h = s.h * s.size; q = min(11, k * 11); i = min(10, int(q)); lag = lerp(s.bow[i], s.bow[i + 1], q - i)
        return s.leaning * h * k * k + lag + (3.2 * math.sin(k * 3.6 - t * .13) + .9 * math.sin(k * 8 + t * .09)) * min(1, k * 3) * (h / 50), h * k
    def gain(s, k): return .2 + .42 * k + .4 * k ** 2.4 + .16 * max(0, 1 - k / .14) + .05 * math.sin(k * 7 + s.ph + s.c.t * .07)
    def at(s, k, a, r=1.):
        x, u = s.axis(k); x2, u2 = s.axis(k + .04); dx, du = x2 - x, u2 - u; d = math.hypot(dx, du) or 1; dx /= d; du /= d; R = s.gain(k) * s.r * s.size ** .7 * r; z = math.sin(a); c = math.cos(a)
        return x + du * c * R - dx * z * R * s.open, u - dx * c * R - du * z * R * s.open, z, R
    def step(s):
        s.size += (s.goal - s.size) * .16; s.x += s.vx; s.bow = [b - s.vx * .55 * (i / 11) for i, b in enumerate(s.bow)]; s.bow = [b * .86 for b in s.bow]
        if s.goal: 
            want = max(2, round(1.35 * s.n * min(1, s.size + .25)))
            while len(s.bands) < want:              # the height where it is emptiest, and not quite there
                K = [rnd(.04, 1) for _ in range(5)]; k = max(K, key=lambda k: min([abs(k - b.k) for b in s.bands], default=1)); s.next += 1
                s.bands.append(Band(k, rnd(.5, 1.) * (1.25 if s.next % 3 == 0 else .75 if s.next % 3 == 1 else .42), rnd(.7, 1.4) * (1.5 - .75 * k), s.next * 7 + s.seed))
        for b in s.bands: b.t += 1; b.a -= s.turn * b.v; b.k += .0035
        s.bands = [b for b in s.bands if b.t < b.life]
        for e in s.riders: e[1] -= s.turn * e[3]; e[0] = min(.97, e[0] + e[4])
    def put(s, F, B, x, u, z, c, over=False):
        q = (math.floor(x + .5), -math.floor(u + .5)); (F if z >= 0 else B)[q] = c
    def draw(s, sc, t):
        s.step()
        if s.size < .1 and not s.goal: return
        F, B = {}, {}; H = s.h * s.size; fire = s.kind == 'fire'
        s._veil(F, B, t)
        if s.rope: s._rope(F, B, t)
        for b in sorted(s.bands, key=lambda b: b.k):
            age = b.t / b.life; grow = min(1, b.t / 5) * min(1, (1 - age) * 3.2); C = AIR[s.mix.get(b.seed % 5, s.kind)]; long = b.long * (.35 + .65 * min(1, b.t / 7)); R = s.gain(min(1, b.k)) * s.r * s.size ** .7; thick = max(1., b.w * (1.7 + 7.2 * s.gain(min(1, b.k))) * (H / 62) ** .6) * grow; m = max(8, int(long * R * 1.5))
            for i in range(m + 1):
                v = i / m; a = b.a + v * long; body = math.sin(math.pi * v ** .62) ** .8; w = thick * body * (.75 + .5 * soft(v * long * 9 + 40, b.k * 30, b.seed)); far = 1 + b.out * max(0, v - .55) * 2 * b.k
                x, u, z, _ = s.at(b.k + b.tilt * .16 * math.sin(a + b.tip) + (.05 + .3 * b.tip / TAU if s.lying else .035) * v, a, b.r * far)
                if w < .45 or soft(v * long * 6, b.t * .25, b.seed + 3) < .2 * (1 + age) + s.thin * .5: continue
                n = max(1, round(w))
                for j in range(n):
                    q = (j + .5) / n; hole = n > 3 and soft(v * long * 5 + b.t * .5, j * 1.4, b.seed + 9) < .27
                    if hole: continue
                    lit = z * .4 - math.cos(a) * .55; c = C[3] if z < 0 and (n < 3 or q > .3) else C[2] if z < 0 else C[0] if q < .34 and lit > -.05 and n > 1 else C[2] if q > .72 or lit < -.35 else C[1]
                    if n == 1: c = C[1] if z >= 0 else C[3]
                    s.put(F, B, *((x + (w / 2 - j) * s.f, u + (w / 2 - j) * .3) if s.lying else (x, u + w / 2 - j)), z, c)
        P = BITS[s.kind]
        for k, a, r, v, up, kind in s.riders:       # clods and tufts, their own small shapes, before and behind it
            x, u, z, _ = s.at(k, a, r); X, U = math.floor(x + .5), -math.floor(u + .5); g = CHIPS[kind]; i = int(a * 1.7) % 2; D = {(X + (y if i else x_), U + (x_ if i else y)): c for x_, y, c in g}; (F if z >= 0 else B).update(D)
        if B: sc.put(Cell(B, True), s.x, s.y, shadow=False, z=-3)
        if F: sc.put(Cell(F, True), s.x, s.y + 1, shadow=False, z=3)
        if s.foot: s._foot(sc, t)
    def _veil(s, F, B, t):                          # what is between the bands: long torn streaks, the heights in uneven blocks that turn at their own speeds, thick at both rims where one looks along it
        H = s.h * s.size; V = VEIL[s.kind]; n = max(4, int(H * 1.15))
        for i in range(n):
            k = i / n; blk = math.floor(k * 7 + .8 * math.sin(k * 9 + s.ph)); v = 1.3 - .7 * k + .45 * noise2(blk, 3, s.seed); R = s.gain(k) * s.r * s.size ** .7; m = max(5, int(R * 4.4)); top = max(0, (k - .7) / .3)
            for j in range(m):
                a = TAU * j / m; z = math.sin(a); rim = abs(math.cos(a)); g = soft((a + s.turn * v * t) % TAU * max(2.2, R * .42), i * .85 - (7 * math.sin(a / 2) if s.lying else 0), blk * 5 + s.seed)
                if g < (.5 if z < 0 else .6) - (.1 if s.lying else .2) * rim ** 3 - (.03 if s.lying else .16) * (1 - k) + .24 * top + (max(0, .3 - k) if s.lying else 0) + s.thin * .6: continue
                x, u, z, _ = s.at(k, a, .93); s.put(F, B, x, u, z, V[2] if z < 0 else V[1] if rim > .8 or math.cos(a) > .45 else V[0])
    def _rope(s, F, B, t):                          # the flame wound up inside: a thick strand that climbs round and frays into tongues above
        for i in range(0, 150):
            k = i / 150
            if k > min(1, s.size * 1.05): break
            for m, (off, wide) in enumerate(((0., 1.), (2.5, .55))):
                a = -t * .36 - k * 7.4 + off + .5 * math.sin(k * 6 + m); x, u, z, R = s.at(k * .92, a, .3 + .12 * math.sin(k * 13 - t * .3)); w = wide * (1.3 + 5 * k * (1.25 - k)) * (.35 + 1.2 * soft(k * 44 - t * .9, m * 9, 5)); top = max(0, k - .7) / .3
                if soft(k * 40 - t * 1.1, m * 7 + 3, 8) < top * .75: continue
                for dx in range(-math.ceil(w), math.ceil(w) + 1):
                    d = abs(dx + .3) / max(.6, w)
                    if d <= 1: s.put(F, B, x + dx, u + (1 - d) * 3 * k, z, ('W' if d < .3 and k < .4 else 's' if d < .7 and k < .86 else 'o') if z >= 0 else 'r' if d > .5 else 'o')
    def _foot(s, sc, t):                            # torn sheets of turf thrown out where it stands, more on the side it leans from
        D, G = {}, {}; r = (3 + s.r * .42) * s.size ** .6; tone = {'wind': 'gg', 'grass': 'gl', 'dust': 'uw', 'fire': 'sw'}[s.kind]
        for i in range(5):
            u = ((t * .075 + i * .37 + s.ph) % 1); a = i * 2.3 + math.floor(t * .075 + i * .37 + s.ph) * 1.9; X, Y = math.cos(a) * r * (.5 + .9 * u), math.sin(a) * r * .32 * (.5 + .9 * u); h = 5.5 * math.sin(math.pi * u ** .7) * (.6 + .4 * s.size)
            for d in range(-5, 6):
                w = h * (1 - (d / 5.5) ** 2) * (.4 + .9 * soft(d * 2 + i * 9, t * .4, i))
                for j in range(int(w)):
                    if soft(d * 2, j * 2 - t * .6, i + 4) > .3 + .35 * u: D[math.floor(X + d * (.6 + .5 * u) + .5), math.floor(Y - j + .5)] = tone[0] if j > w * .45 else tone[1]
        R = r * .95
        for x in range(-math.ceil(R), math.ceil(R) + 1):
            for y in range(-3, 4):
                if (x / R) ** 2 + (y / (R * .3 + 1)) ** 2 < .55 + .6 * soft(x * 1.5 + t * .3, y * 3, 2): G[x, y] = 'w' if s.kind in ('dust', 'fire') and soft(x * 2, y * 4, 9) > .62 else 'g'
        sc.flat(Cell(G), s.x, s.y); D and sc.put(Cell(D, True), s.x, s.y + 2, shadow=False, z=4)
    def load(s, kinds, n):
        for i in range(n): s.riders.append([rnd(.05, .8), rnd(0, TAU), rnd(1., 1.4), rnd(.45, .95), rnd(0, .004), random.choice(kinds)])
CHIPS = dict(clod=[(0, 0, 'u'), (1, 0, 'u'), (2, 0, 'w'), (0, 1, 'w'), (1, 1, 'w'), (2, 1, 'k'), (1, -1, 'u')], tuft=[(0, 0, 'g'), (1, -1, 'g'), (2, -1, 'g'), (1, 0, 'k'), (3, -2, 'l'), (0, 1, 'k')], crumb=[(0, 0, 'w'), (1, 0, 'k'), (0, -1, 'u')], blade=[(0, 0, 'g'), (1, 0, 'g'), (2, -1, 'l')], ember=[(0, 0, 's'), (1, 0, 'o'), (0, 1, 'r')], coal=[(0, 0, 'k'), (1, 0, 'o'), (0, -1, 's'), (1, -1, 'o'), (-1, 0, 'k')])
class Drill(Whirl):
    """the whirl on its side: x, y under his neck, its torn mouth behind, its narrow end boring ahead; f his way. three bands of unequal width wound one way round a dark core: only their near side is drawn, so nothing crosses"""
    WIDE = (.62, .3, .46, .24)                      # of each turn, from the mouth on
    def __init__(s, c, x, y, long, r, n, kind='wind', f=1, seed=1): super().__init__(c, x, y, long, r, n, kind, .42, seed, .34); s.f = f; s.lying = True; s.foot = False; s.high = 11; s.p = 0.
    def axis(s, k):
        t = s.c.t; h = s.h * s.size; return s.f * h * k, s.high - 6.5 * k + (1.8 * math.sin(k * 5 - t * .34) + .8 * math.sin(k * 11 + t * .2)) * k
    def gain(s, k): return (.16 + .84 * (1 - max(0, min(1, k))) ** .8) * (1 + .1 * math.sin(k * 9 - s.c.t * .3 + s.ph))
    def width(s, k): return s.gain(k) * s.r * s.size ** .7
    def draw(s, sc, t):
        s.step(); s.p += s.turn * .2
        if s.size < .1 and not s.goal: return
        F, B = {}, {}; L = s.h * s.size; hot = s.kind == 'fire'; C = dict(wind='Wybn', grass='lgwk', dust='suwk', fire='soww')[s.kind]; m = max(4, round(L))
        for i in range(-6, m):
            k = i / m; x, u = s.axis(k); R = s.width(max(0, k)); H = math.ceil(R * 1.25)
            for v in range(-H, H + 1):
                q = v / max(1, R); aq = abs(q)
                if i < 7 and i < 13 * soft(v * .7, t * .35, s.seed + 8) - 6 or aq > 1.25: continue
                a = math.asin(max(-1, min(1, q))); p = 2.9 * max(0, k) ** 1.15 - a / math.pi * (.95 - .3 * k) + s.p * -1 + 40; turn = math.floor(p); g = p - turn; wide = s.WIDE[turn % 4] * (1 - .7 * s.thin); wide *= .8 + .5 * soft(a * 4 + 20, turn * 7, s.seed); lip = .16 * soft(a * 3 + 9, turn * 5, 2)
                if g < wide:                        # a band: it stands out past the core, its front edge light, its hind end in rags
                    e = g / wide
                    if aq > 1 + lip + .1 * (e > .5) or soft(i * .8, v * 1.1 + t * .3, s.seed + 4) < (.42 * (1 - e) ** 2 + s.thin * .6): continue
                    top = q > .1; c = C[0] if e > 1 - 1.5 / max(3, wide * L / 2.9) and q > -.75 else C[1] if e > (.2 if top else .45 if q > -.5 else .75) else C[2]
                    s.put(F, B, x, u + v, 1, c)
                elif aq < .9 and soft((i + v * .8) * .3 - t * .5, v * .9, s.seed + 2) > .2 + .14 * k + .6 * s.thin + .3 * aq ** 4: s.put(F, B, x, u + v, -1, C[3] if soft((i + v) * .22 - t * .4, v * 1.3, 6) < .42 or q < -.55 else C[2])      # the core: dark, long streaks, holes
        for i in range(3 + s.n // 3):               # shreds torn off its rim, blown back
            w = (t * .06 + i * .37) % 1; k = (.12 + .23 * i) % .9; x, u = s.axis(k); R = s.width(k) * (1.05 + .5 * w); sg = -1 if i % 3 == 1 else 1; n = int((13 if hot else 9) * math.sin(math.pi * w))
            for e in range(n):
                for j in range(1 + (hot and e < n * .6)): s.put(F, B, x + s.f * (e - 6 * w - 4), u + sg * (R + (n - e) * .35 + j), sg, C[1] if e > n * .5 else C[2])
        if s.goal and s.size > .5:                  # the turf goes up on both sides of its way: plates of it, dark below
            for i in range(6):
                w = (t * .085 + i * .29) % 1; j = math.floor(t * .085 + i * .29); X = L * (.18 + .8 * noise2(i, j, 4)); hi = 10 * math.sin(math.pi * w) * (.6 + .6 * noise2(i, j, 9)); wd = 3 + int(4 * noise2(j, i, 3))
                for a in range(wd):
                    for b in range(3): F[math.floor(s.f * (X - 7 * w + a) + .5), -math.floor(hi - b + a * .4 * (1 if i % 2 else -1) + .5)] = 'gwk'[b]
        for k, a, r, v, up, kind in s.riders:
            x, u = s.axis(k); R = s.width(k) * r; z = math.sin(a); X, U = math.floor(x + math.cos(a) * 2 + .5), -math.floor(u + math.cos(a) * R + .5); (F if z >= 0 else B).update({(X + p, U + o): c for p, o, c in CHIPS[kind]})
        B = {q: v for q, v in B.items() if q[1] <= 0}; F = {q: v for q, v in F.items() if q[1] <= 1}
        if B: sc.put(Cell(B, True), s.x, s.y, shadow=False, z=-3)
        if F: sc.put(Cell(F, True), s.x, s.y + 1, shadow=False, z=3)
class Ring(Whirl):
    """bands of wind that turn round him: x, y his feet; n of them, each at its own height, width and speed; every one a bundle of torn strands, open somewhere"""
    WAYS = ((9, 1., .19, .12, 0), (20, .84, -.27, -.2, 2.2), (3, 1.2, .14, .06, 4.1))
    def __init__(s, c, x, y, r, n, kind='wind'): s.c, s.x, s.y, s.r, s.n, s.kind = c, x, y, r, n, kind; s.on = [0.] * 3; s.riders = []; s.goal = n; s.kinds = [kind] * 3; s.loose = 0
    def draw(s, sc, t):
        F, B = {}, {}
        for i in range(3):
            s.on[i] = max(0, min(1, s.on[i] + (.09 if i < s.goal else -.09)))
            if s.on[i] <= 0: continue
            up, rr, v, tilt, a0 = s.WAYS[i]; C = AIR[s.kinds[i]]; g = s.on[i]
            for j, (dh, dr, long, wide, off) in enumerate(((0, 1., 4.1, 4.4, 0), (4.2, .95, 2.3, 2.2, .9), (-3.4, 1.07, 2.9, 1.7, -.5), (1.5, 1.13, 1.2, 1.3, 2.6))):
                L = long * g; m = int(L * s.r * rr * 1.5) + 2; sg = 1 if v > 0 else -1; wide *= (1.45, 1.1, 1.)[min(2, max(0, s.goal - 1))]
                for q in range(m):
                    u = q / m; a = a0 + off + v * t * (1 + .12 * j) - sg * u * L; z = math.sin(a); R = s.r * rr * dr * (1 + .16 * u + .04 * math.sin(a * 3 + t * .1)); w = 1.6 * wide * math.sin(math.pi * u ** .42) * (.25 + 1.25 * soft(u * L * 2.6 + 9, j * 5, i + 3)); R *= 1 + .1 * (soft(u * L * 1.7, j * 6 + 2, i + 8) - .5)
                    if w < .5 or soft(u * L * 7 - t * .3, j * 4 + i * 9, 6) < .12 + .26 * u or soft(u * L * 2.1, j * 4 + i * 9, 12) < .3: continue
                    x = math.cos(a) * R; y = up + dh + 1.6 * math.sin(a * 2 + t * .07 + i) + 3.4 * math.sin(u * L * 1.9 + j * 2) - z * R * .34 + tilt * x; n = max(1, round(w))
                    for e in range(n):
                        k = (e + .5) / n; c = C[3] if z < 0 and k > .3 else C[2] if z < 0 else C[0] if k < .36 and u < .6 else C[2] if k > .7 or u > .8 else C[1]
                        if n > 2 and soft(u * L * 5, e * 2 + t * .2, j + 20) < .25: continue
                        s.put(F, B, x, max(-9, y + w / 2 - e), z, c)
        for i in range(3):                          # what each band took up: grass, crumbs, a clod, in clumps, and a rag of dust low behind them
            if s.on[i] < .5: continue
            up, rr, v, tilt, a0 = s.WAYS[i]
            for q in range(7):
                h = noise2(q, i, 31); a = a0 + v * t * (.9 + .25 * h) - q * .37 - (2.1 if q > 3 else 0) * (1 if v > 0 else -1); R = s.r * rr * (.9 + .3 * h); z = math.sin(a); X, Y = math.floor(math.cos(a) * R + .5), math.floor(-(up + 7 * h - 3 - z * R * .34 + 2 * math.sin(t * .2 + q)) + .5); (F if z >= 0 else B).update({(X + p, Y + o): c for p, o, c in CHIPS[('tuft', 'blade', 'crumb', 'tuft', 'clod', 'tuft', 'crumb')[q]]})
            for q in range(26):
                a = a0 + v * t - (.4 + q * .045) * (1 if v > 0 else -1); R = s.r * rr * (1.04 + .1 * soft(q * .5, i, 3)); z = math.sin(a); hi = 5 * math.sin(math.pi * q / 26) * soft(q * .8 + t * .2, i * 5, 9)
                for o in range(int(hi * 1.2)): soft(q * .35, o * 1.1 - t * .3, 17 + i) > .45 and (F if z >= 0 else B).setdefault((math.floor(math.cos(a) * R + .5), math.floor(z * R * .34 - o + .5)), 'l' if o > hi * .7 else 'u' if soft(q * .3, o, 40 + i) > .62 else 'g')
        for e in s.riders:
            e[1] += .19 * e[3]; a = e[1]; z = math.sin(a); X, Y = math.floor(math.cos(a) * s.r * e[2] + .5), math.floor(-(e[0] - z * s.r * e[2] * .34) + .5); (F if z >= 0 else B).update({(X + p, Y + q): c for p, q, c in CHIPS[e[5]]})
        if B: sc.put(Cell(B, True), s.x, s.y - 3, lift=-3, shadow=False, z=-6)
        if F: sc.put(Cell(F, True), s.x, s.y + 4, lift=4, shadow=False, z=6)
def gust(c, x, y, f=1, lv=1, up=9, kind='wind', reach=58):
    """the hard short one, 12 frames: air that tears itself up off the ground: three torn sheets, one behind the other, each a steep front with its rags blown back; clods fly, the grass lies flat behind it"""
    t0 = c.t; C = AIR[kind]; seed = random.randrange(99); S = ((0, 1., 0), (-9, .62, 3), (-15, .85, -3))
    def d(sc, t):
        n = t - t0
        if n > 12: return
        go = 1 - (1 - min(1, (n + 1) / 9)) ** 2.4; X = 10 + (reach + 8 * lv) * go; old = max(0, (n - 5) / 7); G = {}
        for m, (off, tall, dy) in enumerate(S[:2 + (lv > 1)]):
            P = {}; hi = (9 + (11 + 3 * lv) * go) * tall * (1 - .4 * old); x0 = X + off
            for v in range(math.ceil(hi)):
                q = v / hi; front = x0 - 7 * q + 6 * (soft(v * .5, n * .5 + m * 9, seed) - .5); long = (7 + 21 * go) * (.45 + .8 * soft(v * .9, m * 11 + 3, seed + 1)) * (1 - .45 * q)
                for e in range(math.ceil(long)):
                    r = e / long
                    if soft(e * .35 + n * .8, v * 1.3 + m * 7, seed + 5) < .02 + .55 * r ** 1.5 + .45 * old: continue
                    P[math.floor(front - e), -math.floor(v + e * .16 + .5)] = C[0] if e < 1 and m == 0 else C[1] if e < 2.5 else C[2] if r < .55 else C[3]
            P and sc.put(Cell({(f * a, b): v for (a, b), v in P.items()}, True), x, y + dy, shadow=False, z=4 - m)
        for a in range(6, int(X) + 3):              # flat blades, all one way, in tufts
            for b in range(-6, 6):
                if a // 7 * 7 < X - 4 and noise2(a // 7, b, seed) > .45 + .35 * old and (a + b) % 7 < 5: G[a, b] = 'g' if (a + b) % 7 < 4 else 'l'
        sc.flat(Cell({(f * a, b): v for (a, b), v in G.items()}), x, y + 1)
        if n in (1, 3, 5, 7): c.burst('stone' if n % 4 == 1 else 'dirt', x + f * X, y, 2, 2 + lv, 2.4, 0 if f > 0 else 180, 70, lift=2.2, shape='chip', rest=22, streak=0, life=20)
    c.each.append(d)
def scuffed(c, x, y, r, life=44):                    # turf ground off where it danced
    t0 = c.t; seed = random.randrange(99); px = {(a, b): 'u' if soft(a, b, seed) > .62 else 'g' for a in range(-round(r), round(r) + 1) for b in (-1, 0, 1) if soft(a + 7, b * 2, seed) > .3 + .4 * abs(a) / r}
    c.each.append(lambda sc, t: t - t0 < life and sc.flat(Cell({q: v for q, v in px.items() if t - t0 < life - 14 or noise2(*q, seed) > (t - t0 - life + 14) / 14}), x, y))
