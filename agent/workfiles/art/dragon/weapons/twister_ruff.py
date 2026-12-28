# twister_ruff.py: set b of chapter 3, the ruff: its wind (open torn bands hung from the rim), what turns in it, the shut ruff, and all of its clips. used by twister.py only
from twister_play import *
TONE = dict(wind='Wybn', dust='suwk', grass='lggk', fire='uwkk')
def ribbon(px, P, wide, C, t, seed, tear=.2, up=1):    # a torn band along the points P: its crest on the side up, holes in it, its tail (P[0]) in rags
    n = len(P)
    for i in range(n):
        a, b = P[max(0, i - 2)], P[min(n - 1, i + 2)]; dx, dy = b[0] - a[0], b[1] - a[1]; d = math.hypot(dx, dy) or 1; nx, ny = dy / d * up, -dx / d * up; u = i / max(1, n - 1); w = wide(u)
        if w < .4: continue
        for j in range(max(1, round(w * 1.4))):
            q = (j + .5) / max(1, round(w * 1.4)); e = (.5 - q) * w
            if soft(i * .3 - t * .4, j * 1.5, seed) < tear * (.5 + 1.6 * (1 - u) ** 2) + .15 * (q > .75) or w > 4.2 and .2 < q and soft(i * .09 + seed * 5, j * 1.9, seed + 3) < .3: continue
            px[math.floor(P[i][0] + nx * e + .5), math.floor(P[i][1] + ny * e + .5)] = C[0] if q < .3 and u > .3 and w > 1.6 else C[1] if q < .66 else C[2]
def licks(D, P, t, tall, lean=0.):                      # tongues of fire from each point of P, unlike in height, split and torn at the top
    for i, (x, y) in enumerate(P):
        hi = tall * (.45 + .75 * soft(t * .55 + i * 5, i * 7, 9)) * (1.25, .7, 1., .55)[i % 4]; wide = (3.4, 2.2, 2.8, 1.8)[i % 4]
        for j in range(int(hi)):
            q = j / hi; w = wide * (1 - q) ** .7 * (.55 + 2 * min(q, .25)); X = x + 1.8 * math.sin(j * .45 - t * .8 + i * 2) * q + lean * q * hi
            for e in range(-math.ceil(w), math.ceil(w) + 1):
                if abs(e) <= w and (q < .4 or soft(e * 2 + i, j * .8 - t, i) > .25): D[math.floor(X + e + .5), math.floor(y - j + .5)] = 'W' if abs(e) < w * .4 and q < .35 else 's' if abs(e) < w * .7 and q < .65 else 'o' if q < .85 else 'r'
class Last:                                             # moved after him and before anybody is drawn: who hangs in his ruff keeps up with it
    def __init__(s, c, me, fn): s.me, s.fn = me, fn; c.acts.append(s)
    def tick(s): s.fn()
    def draw(s, sc): pass
class Bore:
    """the whirl on its side, hung from the ruff's rim: open torn bands round nothing, the grass seen between them. way 1 out of him, narrow where it bores; -1 into him, narrow in the ruff.
    L long, R its wide end, tip its narrow one, lo the height of its far end; x y hi follow him; at() is what Ride asks"""
    def __init__(s, c, me, L, R, n=7, kind='wind', way=1, tip=2., lo=9, mix=()): s.c, s.me, s.h, s.R, s.n, s.kind, s.way, s.tip, s.lo, s.mix = c, me, L, R, n, kind, way, tip, lo, mix; s.size = .3; s.goal = 1; s.thin = 0; s.B = []; s.riders = []; s.next = 0; s.f = me.f; s.turn = .42; s.gap = 0; s.hang(); c.each.append(s.draw)
    def hang(s):
        if s.goal: q = s.me.collar; s.x, s.y, s.hi = s.me.x + s.f * q[0], s.me.y, -q[1]
    def rad(s, k): k = max(0, min(1.1, k)); return (lerp(s.R, s.tip, k ** .8) if s.way > 0 else lerp(s.tip, s.R, k ** .85)) * (1 + .1 * math.sin(k * 9 - s.c.t * .4 * s.way))
    def mid(s, k): return lerp(s.hi, s.lo, max(0, min(1, k)) ** .75) + 1.4 * math.sin(k * 6 - s.c.t * .3 * s.way) * k
    def at(s, k, a, r=1.): R = s.rad(k) * r; return s.f * (s.h * s.size * k + math.sin(a) * R * .3), s.mid(k) + math.cos(a) * R, math.sin(a), R
    def tipx(s): return s.x + s.f * s.h * s.size
    def load(s, kinds, n):
        for i in range(n): s.riders.append([rnd(.05, .95), rnd(0, TAU), rnd(.8, 1.15), rnd(.7, 1.3), random.choice(kinds)])
    def step(s):
        s.hang(); s.size += (s.goal - s.size) * (.24 if s.goal else .06)
        while s.goal and len(s.B) < s.n: k = max([rnd(-.02, .9) for _ in range(6)], key=lambda k: min([abs(k - b[0]) for b in s.B], default=1)); s.next += 1; s.B.append([k, rnd(-.9, -.1), 0, rnd(10, 18), rnd(.55, .85) * TAU, rnd(.2, .32), (1.5, .6, 1.1, .45, .85)[s.next % 5], s.next, rnd(.8, 1.3)])
        for b in s.B: b[2] += 1; b[0] += s.way * .022 * b[8]; b[1] += .07 * b[8]
        s.B = [b for b in s.B if b[2] < b[3]]
        for e in s.riders: e[0] = (e[0] + s.way * .025 * e[3]) % 1; e[1] -= .33 * e[3]
    def draw(s, sc, t):
        s.step()
        if not s.goal and s.thin >= 1: return
        N, F = {}, {}; hot = s.kind == 'fire'; Lp = s.h * s.size
        for k0, a0, age, life, long, dk, w0, no, v in sorted(s.B, key=lambda b: b[0]):
            g = min(1, (age + 1) / 4) * min(1, (life - age) / 5); C = TONE[s.mix[no % len(s.mix)] if s.mix else s.kind]; m = int(long * s.R * 1.6) + 4; near, far = [], []
            for i in range(m + 1):
                u = i / m * g; k = k0 + (u - .5) * dk
                if not -.02 <= k <= 1.04: continue
                x, h, z, R = s.at(k, a0 + u * long); (near if z > -.25 else far).append((i, abs(x) * (1 if x * s.f > 0 else -1), -h, R))
            for S, D, thick, C_ in ((near, N, 1., C), (far, F, .5, C[2] * 3)):
                run = []
                for q in S + [None]:
                    if q and (not run or q[0] - run[-1][0] == 1): run.append(q); continue
                    if len(run) > 3: R = run[len(run) // 2][3]; w = (1.6 + (6 - 1.6 * hot) * R / max(s.R, 1)) * w0 * thick * (1 - .6 * s.thin); ribbon(D, [r[1:3] for r in run], lambda u: w * math.sin(math.pi * min(1, .08 + u * .9)) ** .7, C_, t, no * 7, .13 + .6 * s.thin, -1)
                    run = [q] if q else []
        for m, (sg, long, w0) in enumerate(((1, .3, 3.6), (-1, .24, 3.), (1, .2, 2.6))):      # what holds it together: long shreds off the rim, along its back and its belly
            o = (t * .045 + m * .37) % 1.25 - .15; o = o if s.way > 0 else 1 - o - long; w1 = w0 * math.sin(math.pi * max(0, min(1, (t * .045 + m * .37) % 1.25 / 1.25))); K_ = [o + long * i / 40 for i in range(41)]; K_ = [k for k in (K_ if s.way > 0 else K_[::-1]) if -.02 <= k <= 1.02]; len(K_) > 9 and ribbon(N, [(Lp * k, -s.mid(k) - sg * s.rad(k) * (1.02 + .22 * math.sin((k - o) / long * 3.1))) for k in K_], lambda u: w1 * math.sin(math.pi * u ** .8) ** .6 * (1 - .5 * s.thin), TONE[s.kind], t, m * 11, .2 + .6 * s.thin, sg * s.way)
        if s.way > 0 and not hot and s.thin < .4:         # where it bores: a point of three shreds that wind round each other
            for m in range(3): ribbon(N, [(Lp * .86 + 13 * i / 24, -s.lo + math.sin(i / 5 - t * .9 + m * 2.1) * 4.5 * (1 - i / 26)) for i in range(25)], lambda u: 2.4 * (1 - .6 * u), 'WWy' if m else 'yyb', t, m * 3, .12, 1)
        if hot: s._flame(N, F, t, Lp)
        for k, a, r, v, kind in s.riders:
            x, h, z, R = s.at(k, a, r); X, Y = math.floor(abs(x) + .5), math.floor(-h + .5); s.thin < .6 and (N if z > 0 else F).update({(X + p, Y + q): c for p, q, c in CHIPS[kind]})
        hx, hy = s.me.brow; hx -= s.me.collar[0]                                  # never over his face
        N = {q: v for q, v in N.items() if q[1] <= 1 and not (q[0] < hx + 13 and abs(q[1] - hy) < 9)}; F = {q: v for q, v in F.items() if q[1] <= 0}
        fl = lambda D: Cell({(s.f * a, b): v for (a, b), v in D.items()}, True); F and sc.put(fl(F), s.x, s.y - 1, lift=-1, shadow=False, z=-3); N and sc.put(fl(N), s.x, s.y + 1, lift=1, shadow=False, z=3)
        if s.goal: s._turf(sc, t, Lp)
    def _flame(s, N, F, t, Lp):                          # the rope of fire inside, tongues torn off its top, a burst of them at the tip
        for i in range(int(Lp * 1.06)):
            k = i / Lp; R = s.rad(k)
            if k < .1 and i % 2: continue
            for m, (off, w0) in enumerate(((0, 1.), (2.6, .6))):
                h = s.mid(k) + math.cos(k * 9 - t * .7 + off) * R * .36; w = w0 * (1.4 + 6 * min(1, k * 4) * (1.12 - k)) * (.55 + .9 * soft(k * 40 - t * 1.1, m * 9, 5))
                for j in range(-math.ceil(w), math.ceil(w) + 1):
                    q = abs(j) / max(.6, w)
                    if q <= 1: F[i, math.floor(-h + j + .5)] = 'W' if q < .35 else 's' if q < .7 else 'o'
        for i in range(7):
            u = (t * .07 + i * .39) % 1; k = (.16 + .27 * i) % .95; x = Lp * k + 3; h0 = s.mid(k) + s.rad(k) * .7; hi = (5 + 8 * ((i * 5) % 4) / 3) * math.sin(math.pi * u ** .6)
            for j in range(int(hi)):
                q = j / hi; w = 2.6 * (1 - q) ** .7 * (1.2 if i % 3 else .8)
                for e in range(-math.ceil(w), math.ceil(w) + 1):
                    if abs(e) <= w and soft(e * 2, j - t * .8, i) > .2 + .3 * u: N[math.floor(x - q * q * 7 + e - 6 * u + .5), math.floor(-h0 - j - 5 * u + .5)] = 's' if abs(e) < w * .4 and q < .6 else 'o' if q < .8 else 'r'
        for i, a in enumerate((-58, -24, 8, 34, 66)):
            l = (8, 13, 16, 11, 7)[i] * (.6 + .7 * soft(t * .9, i * 7, 3)) * s.size; a = math.radians(a)
            for j in range(int(l)):
                q = j / l; w = 2.4 * (1 - q)
                for e in range(-2, 3):
                    if abs(e) <= w: N[math.floor(Lp + math.cos(a) * j - math.sin(a) * e + .5), math.floor(-s.lo - math.sin(a) * j - math.cos(a) * e + .5)] = 'W' if q < .3 else 's' if q < .62 else 'o'
    def _turf(s, sc, t, Lp):                             # the grass laid flat along it, tufts combed its way; plates of it go up where it is low
        G, D = {}, {}
        for a in range(8, int(Lp) + 4):
            for b in range(-5, 7):
                if noise2(a // 6, b, 4) > .5 + .3 * abs(b) / 6 and (a - s.way * t * 2) % 7 < 5: G[a, b] = 'g'
        for i in range(5):
            u = (t * .08 + i * .29) % 1; j = math.floor(t * .08 + i * .29); X = Lp * (.45 + .55 * noise2(i, j, 4)) - s.way * 6 * u; hi = 11 * math.sin(math.pi * u) * (.5 + .7 * noise2(i, j, 9))
            for a in range(2 + int(4 * noise2(j, i, 3))):
                for b in range(3): D[math.floor(X + a + .5), -math.floor(hi - b + a * .4 * (1 if i % 2 else -1) + .5)] = 'gwk'[b]
        fl = lambda D, g: Cell({(s.f * a, b): v for (a, b), v in D.items()}, g); sc.flat(fl(G, False), s.x, s.y + 1); D and sc.put(fl(D, True), s.x, s.y + 2, shadow=False, z=4)
def ebbs(w, n=10):
    w.goal = 0
    for i in range(n): w.thin = (i + 1) / n; yield
def puffs(c, me, kind='wind', reach=52, far=1.):
    """the gust: three torn sheets of unequal length off the rim, one after the other, the foe seen between them; the grass lies flat under them"""
    t0 = c.t; f = me.f; q = me.collar; x0, y0 = me.x + f * q[0], me.y; hi, R = -q[1], q[3]; seed = random.randrange(99); lv = me.level; C = TONE[kind] if kind != 'fire' else 'Wsor'; hx, hy = me.brow; hx -= q[0]
    S = [(.95, 24, .74, 9.5, 0), (-.05, 11, 1., 8., 1), (-.8, 6, .88, 6.5, 1.6), (.5, 33, .5, 5., 2.6)][:3 + (lv > 1)]
    def d(sc, t):
        n = t - t0
        if n > 12: return
        G = {}; far_ = (reach + 6 * lv + 14) * far
        for m, (r, h1, long, wide, late) in enumerate(S):
            g = n - late * .8
            if g < 0: continue
            head = min(1, .4 + g * .2); tail = max(0, (g - 3) * .115); P = {}; h0 = hi + r * R
            if tail >= head: continue
            L = far_ * long; pts = []
            for i in range(int(L * tail), int(L * head)):
                u = i / L; bow = 7 * math.sin(u * 5.4 + m * 2 - n * .4) * u ** .6 * (.8 if m == 2 else 1); pts.append((i, -max(1.5, lerp(h0, h1, u ** .7) + bow)))
            if head > .95 and len(pts) > 4:              # its front curls over
                x, y = pts[-1]; pts += [(x + 5 * math.sin(a / 6), y - (1 if m != 2 else -.2) * (5 - 5 * math.cos(a / 6))) for a in range(1, 17)]
            ribbon(P, pts, lambda u: wide * (.25 + .75 * math.sin(math.pi * min(1, u * .86 + .06))) * (1 - .05 * g), C, t, seed + m, .1 + .05 * max(0, g - 3), 1)
            P = {k: v for k, v in P.items() if k[1] <= 1 and not (k[0] < hx + 13 and abs(k[1] - hy) < 8)}; P and sc.put(Cell({(f * a, b): v for (a, b), v in P.items()}, True), x0, y0 + 1, lift=1, shadow=False, z=(3, -3, 4, -3)[m])
        if kind == 'fire' and 1 < n < 11:                # low tongues run along under the sheets
            P = {}; X = far_ * min(1, .3 + n * .12); licks(P, [(X * (1 - .17 * i) - 4 * (i % 2), 0) for i in range(5)], t, 15 * min(1, (12 - n) / 5), .4); sc.put(Cell({(f * a, b): v for (a, b), v in P.items() if a > 22}, True), x0, y0 + 2, shadow=False, z=3)
        old = max(0, (n - 6) / 6); X = far_ * min(1, .3 + n * .12)
        for a in range(14, int(X)):
            for b in range(-6, 7):
                if noise2(a // 7, b, seed) > .42 + .4 * old + .02 * abs(b) and (a + b) % 7 < 5: G[a, b] = 'g'
        sc.flat(Cell({(f * a, b): v for (a, b), v in G.items()}), x0, y0 + 1)
        if n in (1, 3, 5): c.burst('dirt' if n != 3 else 'stone', x0 + f * X * .8, y0, 3, 2 + lv, 2.4, 0 if f > 0 else 180, 60, lift=2., shape='chip', rest=20, streak=0, life=18)
        if kind == 'fire' and n < 8: c.burst('ember', x0 + f * X * .7, y0, rnd(4, 26), 2, 2.4, 0 if f > 0 else 180, 60, life=16)
    c.each.append(d)
LIT = {n: {(x, y): v for y, l in enumerate(p.split()) for x, v in enumerate(l) if v != '.'} for n, p in dict(clod='.g.l.g.. klgggglk kssuuuuk .kuuwkk. ..kwk...', sod='..kkk.. .kglgkk kssuuuk kuuwwk. .kkwuk. ...kk..', crumb='kkk.. ksukk kuuwk .kkkk', tuft='l..l.g .lkgg. klggk. .kggk. ..kk..', coal='.kok. kosok kkokk .kkk.', ember='.o. oso oWs .o.').items()}      # as in CHIPS, larger and lit: they stand before dark hide
class Load:
    """what turns in the open ruff: clods, tufts, embers on the wheel of the rim, each a turn of its own; n of them, more as it grows: the count"""
    def __init__(s, c, me): s.c, s.me, s.E, s.v, s.hot = c, me, [], .3, False; c.each.append(s.draw)
    def add(s, kinds, n):
        for i in range(n): s.next = getattr(s, 'next', 0) + 1; s.E.append([s.next * 2.4 + rnd(-.3, .3) + s.c.t * s.v, (1.1, .84, 1.18, .95, 1.03)[s.next % 5], rnd(.92, 1.08), random.choice(kinds), 0])
    def draw(s, sc, t):
        if not s.E and not s.hot or s.me.dir not in ('right', 'left') or s.me.m.get('shut', 0) > .05: return
        D = {}; n = min(3, 1 + len(s.E) // 5)
        for m in range(n if s.E else 0):                 # the wind they turn in: torn arcs, unlike each other
            a0 = t * s.v * (1, .8, 1.2)[m] + m * 2.2; ribbon(D, [s.me.rim(a0 + i / 40 * (2., 1.7, 1.3)[m], (.86, .55, .98)[m]) for i in range(41)], lambda u: (4.4, 3.4, 3.)[m] * u ** .5, TONE['fire'].replace('u', 's').replace('w', 'o', 1) if s.hot else 'Wybn', t, m * 5, .14, -1)
        D = {(a + 5, b): v for (a, b), v in D.items()}
        for e in s.E:
            e[0] += s.v * e[2]; e[4] += 1; x, y = s.me.rim(e[0], lerp(1.8, e[1], min(1, e[4] / 7))); x, y = math.floor(x + 3.5), math.floor(y - 1.5); D.update({(x + a, y + b): c for (a, b), c in LIT[e[3]].items()})
        if s.hot: licks(D, [(a + 5, b) for a, b in (s.me.rim(q, .9) for q in (-.2, .35, .9, 1.7, 2.3, 3.))], t, 13)
        hx, hy = s.me.brow; D = {k: v for k, v in D.items() if not (hx - 5 < k[0] < hx + 14 and abs(k[1] - hy) < 7) and k[1] <= 0}; sc.put(Cell({(s.me.f * a, b): v for (a, b), v in D.items()}, True), s.me.x, s.me.y + 1, lift=1 + s.me.m['lift'], shadow=False, z=s.me.z + 1)
class Jaws:
    """the ruff shut ahead of him: its ribs swing forward past his face, bend at the knuckle and bite whoever is there from above and below, their points cross like teeth, he hangs half out of it; m shut .1 wide open round it .. 1 shut. the far ribs are drawn behind who is in it, the near ones before him; the hide between them is rags at their foot, he is seen the whole time"""
    RIBS = ((.45, 1., .5, .95), (.98, .8, 0, .9), (1.45, .5, 0, .6), (2.1, .7, 0, .8), (2.8, .92, .2, .8), (3.8, .74, .3, 1.), (4.5, .5, 0, .8), (5.1, .74, 0, 1.2), (5.7, .84, .3, 1.15))      # where, how long, how it bows when it bites (0: it does not, it stands off as a spine), how far it stands off there
    def __init__(s, c, me): s.c, s.me, s.foe, s.hot, s.bit = c, me, None, False, 0; c.each.append(s.draw); Last(c, me, s.step)
    def frame(s): x0, y0, x1, y1 = s.me.nape; dx, dy = x1 - x0, y1 - y0; d = math.hypot(dx, dy) or 1; return x1 - dx / d * 7, y1 - dy / d * 7, dx / d, dy / d
    def pt(s, a, t, l=1., e=.5, h=1.):
        x, y, dx, dy = s.frame(); q = max(0, min(1, s.me.m['shut'])); big = (1, 1.06, 1.12)[s.me.level - 1]; wide = 7 + 17 * t ** .8
        if e: go = lerp(37, 38, q) * t * l * big; r = lerp(wide, lerp(7, 14 * h, t / .2) if t < .2 else lerp(14 * h, -9 * l, ((t - .2) / .8) ** (.9 + e)), q) * big      # out from the collar, then all in to one place and past each other
        else: go = lerp(37, 15 * h, q) * t * l * big; r = lerp(wide, 6 + 21 * h * t ** 1.3, q) * big
        go += math.sin(a) * r * .3; return x + dx * go + dy * r * math.cos(a), y + dy * go - dx * r * math.cos(a)
    def grab(s, foe): s.foe = foe; foe.grip = s; foe.stunned = 99; s.k = 0; s.bit = 4; s.p0 = foe.x, foe.lift; s.where()
    def where(s):
        x, y, dx, dy = s.frame(); o = 20.5 + s.me.level; s.k += 1; q = min(1, s.k / 3); X = s.me.x + s.me.f * (x + dx * o); U = max(0, -(y + dy * o) - 9 + s.me.m['lift']); s.foe.x = lerp(s.p0[0], X, q); s.foe.lift = lerp(s.p0[1], U, q); s.foe.y = s.me.y; s.foe.z = 1.5
    def step(s):
        if s.foe: s.me.cell(); s.where(); s.foe.flash = 0      # held he is never a white ball: the points flash
    def let(s, vx, up, vy=0): f = s.foe; s.foe = None; f.grip = None; f.z = 0; f.hit(vx, vy, up, 40); f.lift = max(1, f.lift); return f
    def draw(s, sc, t):
        me = s.me
        if me.m.get('shut', 0) <= .05 or me.dir not in ('right', 'left'): return
        N, F = {}, {}; R = s.RIBS; lv = me.level; cage = s.foe is not None; hx, hy = me.brow; q = max(0, min(1, me.m['shut'])); s.bit -= 1
        for i, (a, l, e, h) in enumerate(R):             # the hide between two ribs: rags, no two alike; shut it holds at their foot only
            b, l2, e2, h2 = R[(i + 1) % 9]; b += TAU if b < a else 0; z = math.sin((a + b) / 2); k = lerp(1, .8, q); in_ = (.56, .4, .24, .5, .4, .36, .52, .46, .5)[i] * k; A = lambda t: s.pt(a, t, l, e, h); B = lambda t: s.pt(b, t, l2, e2, h2); M = lambda v, t: mix(A(t), B(t), v)
            lay(F if z < 0 else N, poly([A(.02), A(.3 * k), A(.78 * k), M(.22, in_ + .1), M(.36, in_ * .7), M(.5, in_ + .16 * (i % 2)), M(.7, in_ * .6), B(.62 * k), B(.3 * k), B(.02)], 'w' if z < 0 or i % 2 else 'u'))
        for i, (a, l, e, h) in sorted(enumerate(R), key=lambda v: math.sin(v[1][0])):      # the ribs themselves: bone, thick to the knuckle, drawn out to a point
            D = F if math.sin(a) < 0 else N; C = [(*s.pt(a, u, l, e, h), lerp(1.5, .4, u) if not e else lerp(1.6, .5, u)) for u in [.1 + .9 * v / 30 for v in range(31)]]
            if e and q > .3:                              # what is left of the hide on it: rags that stand off its back, swept to the root
                for j, (u, w) in enumerate((((.12, 5.), (.28, 5.6)) if D is N else ((.2, 3.6),))): w *= .7 + .6 * noise2(i, j, 4); p, p_ = s.pt(a, u, l, e, h), s.pt(a, u + .15, l, e, h); g = math.dist(p, p_) or 1; t_ = (p_[0] - p[0]) / g, (p_[1] - p[1]) / g; o_ = 1 if math.cos(a) > 0 else -1; lay(D, poly([p_, p, (p[0] + (t_[1] * o_ - t_[0] * .8) * w, p[1] + (-t_[0] * o_ - t_[1] * .8) * w)], 'w' if D is F or j % 2 else 'u'))
            o = mass(C, 'uwk' if D is F else 'suw', (.15, -.5), raw=True)
            if s.bit > 0: o = {p: 'W' if v != 'k' and math.dist(p, C[0][:2]) > math.dist(C[0][:2], C[17][:2]) else 'u' if v == 's' else v for p, v in o.items()}
            elif s.hot: o = {p: 'W' if g > .75 else 'y' if g > .62 else 'b' if g > .5 else v for p, v in o.items() for g in (soft(p[0] * .5 + p[1] * .3, t * .6, i * 7),)}
            elif D is N: o = {p: 'u' if v == 's' and math.dist(p, C[0][:2]) < math.dist(C[0][:2], C[12][:2]) else v for p, v in o.items()}
            lay(D, o)
        if s.hot and cage: licks(F, [s.pt(a, u) for a, u in ((.3, .5), (5.9, .72), (.1, .9), (3.5, .6), (6.1, .4))], t, 17); licks(N, [s.pt(a, u) for a, u in ((2.6, .5), (1.4, .82), (2.9, .75))], t, 10)
        keep = lambda q: not (hx - 3 < q[0] < hx + 10 and abs(q[1] - hy) < 5); N = {q: v for q, v in N.items() if keep(q) or v in 'sW'}
        fl = lambda D: Cell({(me.f * a, b): v for (a, b), v in D.items() if b - me.m['lift'] <= 2}, True); up = me.m['lift']; sc.put(fl(F), me.x, me.y, lift=up, shadow=False, z=-1); sc.put(fl(N), me.x, me.y + 1, lift=1 + up, shadow=False, z=me.z + 4)
PULL = dict(hip=(-3, 1), chest=(0, 3), head=(5, 6), ruff=1.05, face=1., grin=1, tail=.3)
OUT = dict(hip=(2, 1), chest=(5, 3), head=(9, 6), ruff=1.1, face=1., grin=1, tail=-.6)
WIDE = dict(hip=(1, 0), chest=(5, 2), head=(8, 5), ruff=1.1, face=1., shut=.1, grin=1, tail=-.4)
def blast(c, me, go=5, kind='wind', far=1., n=6):        # light: the ribs swing forward, their points touch first, the gust goes out between them
    strip.tap('light'); yield from me.play(K(dict(hip=(-2, 1), chest=(-5, 1), head=(-9, -2), ruff=.1, tail=.4), n, -2, 'both'), K(WIDE, 2, go, 'snap')); puffs(c, me, kind, far=far)
def opens(me, n=3): yield from me.play(K({**OUT, 'head': (5, 3), 'chest': (3, 1), 'hip': (0, 0)}, n))
class Heels:
    """a foe in the pull: braced on its heels, it slides to x over the grass and digs two furrows; now and then it gets a step back"""
    def __init__(s, c, foe, x, v=1.6, late=0): s.c, s.foe, s.x, s.v, s.n, s.on = c, foe, x, v, -late, True; c.each.append(s.step)
    def step(s, sc, t):
        if not s.on: return
        f = s.foe; s.n += 1
        if s.n < 0: return
        f.grip = s; f.way = None; f.stunned = 0 if s.n % 17 > 5 else 6; g = s.x() if callable(s.x) else s.x; w = 1 if g < f.x else -1; f.dir = 'left' if w > 0 else 'right'; d = abs(f.x - g)
        if d > 1:
            v = s.v * min(1, (s.n + 1) / 8) * (1.35 if s.n % 17 > 5 else -.25 if s.n % 17 > 2 else .4); v = min(v, d); f.x -= w * v
            if v > .8:
                s.n % 3 == 0 and furrow(s.c, f.x + w * f.w * .4, f.y, w); s.n % 4 == 0 and s.c.burst('dirt', f.x - w * f.w * .7, f.y + 1, 1, 2, 1.6, 180 if w > 0 else 0, 50, lift=1.5, shape='chip', rest=12, streak=0, life=14)
    def let(s, vx, up=0, vy=0): s.on = False; s.foe.grip = None; s.foe.stunned = 0; s.foe.hit(vx, vy, up, 40)
def furrow(c, x, y, w, life=52):
    t0 = c.t; seed = random.randrange(99); px = {(a, b + (a > 2)): 'u' if (b + a) % 3 == 0 else 'g' if noise2(a, b, seed) > .3 else 'w' for a in range(-3, 4) for b in (-2, 2) if noise2(a, b, seed + 1) > .22}
    c.each.append(lambda sc, t: t - t0 < life and sc.flat(Cell({q: v for q, v in px.items() if t - t0 < life - 14 or noise2(*q, seed) > (t - t0 - life + 14) / 14}), x, y))
class Taken:
    """a small one in the pull: off its feet, round and round down the narrow way, and then in the wheel of the ruff"""
    def __init__(s, c, me, w, foe, k=None, a=3.): s.c, s.me, s.w, s.foe, s.a, s.n, s.on = c, me, w, foe, a, 0, True; s.k = k or min(1, abs(foe.x - w.x) / (w.h * w.size)); s.p0 = foe.x, foe.lift; foe.grip = s; foe.stunned = 99; Last(c, me, s.step)
    def step(s):
        if not s.on: return
        s.me.cell(); s.w.hang(); s.n += 1; s.k -= .03 + .002 * s.n; f = s.foe; s.a -= .24; q = min(1, s.n / 8)
        if s.k > .12: x, u, z, _ = s.w.at(s.k, s.a, .6); X = s.w.x + x
        else: a, b = s.me.rim(-s.a, .8); X = s.me.x + s.me.f * (a + 12); u = -b; z = -1 if b < s.me.collar[1] - 2 else 1      # over the top it goes behind the ruff
        f.x = lerp(s.p0[0], X, q) if q < 1 else f.x + max(-6, min(6, X - f.x)); U = max(0, u - 6); f.lift = lerp(s.p0[1], U, q) if q < 1 else f.lift + max(-6, min(6, U - f.lift)); f.y = s.me.y; f.z = 2 if z > -.2 else -3.5; f.dir = 'right' if math.cos(s.a) > 0 else 'left'
    def off(s): s.on = False; return s.foe
def light_b(L):
    c, me = set_up('b', L, 56 if L == 1 else 40); A = Foe(c, 120 if L == 1 else 104, 88); B = L > 1 and Foe(c, 137, 87); J = Jaws(c, me); ld = Load(c, me)
    def g():
        strip.say('the ruff bursts open: points, then a gust'); yield from enter(c, *[f for f in (A, B) if f], n=24); yield from blast(c, me, 6, far=.8 if L > 1 else 1.); A.hit(2., 0, 0, 24); c.jolt = 2; yield from wait(2); yield from opens(me); yield from wait(3)
        strip.say('again, he is shoved a step on' if L == 1 else 'again: it blows him into the next one'); yield from blast(c, me, A.x - 58 - me.x, far=1.); A.hit(2.2 if L == 1 else 5.4, 0, 0 if L == 1 else 1.6, 60); c.jolt = 2
        if L > 1:
            i = 0
            while A.x < B.x - 15 and i < 12: i += 1; yield
            A.hit(.4, 0, 0, 70); B.hit(2.4, 0, 1.2, 70); c.jolt = 4; B.stunned = 90
        yield from opens(me); yield from wait(4)
        strip.say('the third shuts on his head' + ('', '', ' and burns him')[L - 1]); d = A.x - 47 - me.x; yield from me.go(d * .6, speed=1.3, hold=dict(ruff=.6, head=(2, 2))) if d > 14 else wait(0); d = A.x - 47 - me.x; strip.tap('light')
        yield from me.play(K({**WIDE, 'chest': (3, 3), 'head': (2, 3)}, 4, d * .3, 'both'), K({**WIDE, 'chest': (6, 4), 'head': (10, 7), 'shut': .06}, 2, d * .7, 'into')); yield; J.grab(A); A.hit(0, 0, 0, 90); c.jolt = 4; yield from me.play(K({**WIDE, 'chest': (4, 4), 'head': (8, 7), 'shut': 1, 'grin': 0}, 2, how='line')); yield from wait(3)
        arc = lambda P, n=1: [K(dict(chest=(-1 - i * .4, -1 - i), hip=(-1, 1), head=h, shut=1, ruff=1., grin=0, tail=.5), n, how='line') for i, h in enumerate(P)]
        if L == 1:
            yield from me.play(*arc(((7, 1), (4, -5), (0, -10), (-5, -14), (-11, -15), (-17, -12)))); J.hot = False; yield from me.play(K(dict(chest=(-4, -4), hip=(-1, 2), head=(-19, -9), shut=.1, ruff=1., grin=1, tail=.5), 2)); J.let(-3.6, 1.8); c.scripts.append(falls(c, A)); c.jolt = 2; yield from wait(2); yield from me.play(K(dict(chest=(1, 0), head=(0, -2), ruff=1.05, grin=1), 5)); yield from wait(3)
        if L == 2:
            yield from me.play(*[K({**k.pose, 'bend': .3 + .25 * i}, 1, how='line') for i, k in enumerate(arc(((8, 1), (7, -3), (4, -6), (1, -7))))]); yield; dx = B.x - 47 - me.x; yield from me.play(K(dict(hip=(0, -1), chest=(1, -5), head=(6, -7), bend=.7, shut=1, ruff=1., tail=0.), 2, dx * .4, 'line'), K(dict(hip=(2, 0), chest=(6, 2), head=(11, 6), shut=1, ruff=1., tail=-.5), 2, dx * .6, 'line')); J.let(0, 0); A.wreck(1.6, 6); B.hit(0, 0, 0, 9); B.wreck(2., 6, 1); c.jolt = 6; c.thud(B.x, 88, 1.4); yield; yield; yield from me.play(K({**WIDE, 'head': (8, 5), 'shut': .1}, 3)); yield from wait(3); strip.say('and down with him on the other')
        if L == 3:
            J.hot = True; ld.hot = False; yield from me.play(K(dict(hip=(-2, 1), chest=(-3, -2), head=(-1, -3), shut=1, ruff=1., tail=.4), 6, -4, 'both'))
            for i in range(10):
                if i % 2 == 0: A.flash = 1 if i % 4 == 0 else 0; singed(c, A, 4); c.burst('ember', A.x, A.y, A.lift + 8, 3, 2.2, 270, 80, life=16)
                me.m['head'] = (-1 + i % 2, -3); yield
            strip.say('open again: the fire goes on to the next'); strip.tap('light'); dx = B.x - 66 - me.x; yield from me.play(K({**WIDE, 'shut': .08}, 2, dx, 'snap')); puffs(c, me, 'fire', far=1.1); J.hot = False; J.let(3.4, 1.2); A.wreck(2.2, 6, 1); [burnt(c, me.x + 40 + 15 * i, 87 + i % 2 * 3, 8 - i, None, 34) for i in range(4)]; yield; yield; singed(c, B, 9); B.hit(2., 0, 2.2, 30); c.jolt = 5; c.scripts.append(falls(c, B)); yield from wait(3); yield from opens(me, 4); yield from wait(4)
        yield from me.play(K(me.rest, 7, how='both'))
    return film(c, g())
def fills(c, ld, sp, n, kinds, every=5, tops=.3):      # the count: more and more turns in the ruff, and it turns faster
    for i in range(n):
        if i % every == 0: ld.add(kinds, 1)
        sp.v = ld.v = min(tops, sp.v + .004); yield
def spills(c, me, ld, n=10, hot=False):                 # all that turned goes out ahead
    for i in range(n): c.burst('dirt' if i % 3 else 'stone', me.x + me.f * (me.collar[0] + 22), me.y, rnd(8, 34), 1, rnd(2.6, 4.2), 0 if me.f > 0 else 180, 50, lift=rnd(.6, 2.4), shape='chip', rest=24, streak=0, life=26)
    hot and c.burst('ember', me.x + me.f * 40, me.y, 20, 9, 3.4, 0 if me.f > 0 else 180, 60, life=20); ld.E.clear(); ld.hot = False
def held_b(L):
    c, me = set_up('b', L, 46); A = Foe(c, 132, 89); B = L > 1 and Foe(c, 160, 86); D = L > 2 and Foe(c, 176, 92); F = [f for f in (A, B, D) if f]; ld = Load(c, me); sp = Turns(c, me); Jaws(c, me)
    def g():
        yield from enter(c, *F, n=26); strip.say('held: he draws in, and they slide to him' if L > 1 else 'held: he draws in, and it slides to him'); strip.press('light', L); yield from me.play(K(PULL, 7, how='both')); sp.v = ld.v = .14
        w = Bore(c, me, 104 + 14 * (L > 1), 17 + L, 6 + L, 'wind', -1, 5, 13, ('wind', 'wind', 'grass')); w.load(('tuft', 'blade'), 5 + L); H = [Heels(c, f, (lambda i=i: me.x + 58 + 17 * i), 1.9, 5 + 3 * i) for i, f in enumerate(F)]; ld.add(('tuft',), 1); T = 26 - 3 * (L - 1)
        for st in range(L):
            if st == 1: strip.say('he backs off and they have to come'); c.scripts.append(me.go(-12, turn=False, speed=.45, hold=lambda m, i: {**m, **{n: v for n, v in PULL.items() if n not in ('hip',)}, 'spin': me.m.get('spin', 0)}))
            if st == 2: ld.hot = True; w.mix = ('wind', 'fire', 'wind'); strip.say('his rims are hot: what turns in it burns'); ld.add(('ember', 'coal'), 3); [burnt(c, me.x + 30 + 9 * i, 88 + i % 2 * 2, 5, None, 40) for i in range(2)]
            yield from fills(c, ld, sp, T, (('tuft', 'crumb', 'sod'), ('clod', 'sod', 'tuft'), ('ember', 'coal', 'clod'))[st], 4); strip.stage(st + 1)
            for h in H[:st + 1]: h.foe.hit(0, 0, 0, 5)                          # who is at the points has them in him
        if L == 1: yield from fills(c, ld, sp, 16, ('clod', 'sod'), 4); A.hit(0, 0, 0, 5); yield from wait(6)
        c.scripts.append(ebbs(w, 8)); strip.say(('let go: it all goes out again', 'let go: it all goes out again, and they with it', 'let go: a gust of fire, and they in it')[L - 1]); yield from me.play(K({**PULL, 'chest': (-3, 2), 'head': (0, 4), 'ruff': .8}, 4, how='both')); strip.let('light'); yield from me.play(K({**WIDE, 'spin': me.m['spin']}, 2, 5, 'snap')); puffs(c, me, 'fire' if L == 3 else 'wind', far=1.15); spills(c, me, ld, 8 + 4 * L, L == 3); sp.v = 0; c.jolt = 3 + L; L == 3 and [burnt(c, me.x + 40 + 16 * i, 87 + i % 2 * 3, 8 - i, None, 34) for i in range(5)]
        for i, h in enumerate(H): h.let((3.2, 2.7, 3.)[i], (2., 1.5, 2.3)[i], (0, -.25, .2)[i]); L == 3 and singed(c, h.foe, 6); c.scripts.append(falls(c, h.foe))
        yield from wait(3); yield from opens(me); yield from wait(8); me.m['spin'] = 0; yield from me.play(K(me.rest, 7, how='both'))
    return film(c, g())
def heavy_b(L):
    c, me = set_up('b', L, 46); A = Foe(c, 112, 89); B = L > 2 and Foe(c, 140, 86); G = L > 1 and later(c, True); ld = Load(c, me); sp = Turns(c, me)
    def g():
        strip.say('tapped: a short drill along the ground'); yield from enter(c, *[f for f in (A, B) if f], n=24); strip.tap('heavy'); yield from me.play(K(dict(hip=(-2, 1), chest=(-5, 1), head=(-8, 0), ruff=.3, tail=.4), 6, -2, 'both'), K(OUT, 2, 4, 'snap')); sp.v = .3; w = Bore(c, me, 66, 17, 7, 'wind', 1, 2, 9); w.size = .6; w.load(('blade', 'tuft'), 3); c.jolt = 2
        for i in range(12):
            if i in (2, 8): A.hit(2.4, 0, 0, 16); c.jolt = 2
            i % 3 == 0 and scuffed(c, w.x + rnd(24, 62), 89, 4, 30); yield
        c.scripts.append(ebbs(w, 6)); sp.v = 0; yield from me.play(K({**PULL, 'spin': 0.}, 7, how='both')); strip.say('held: ground and grass come in and turn' if L == 1 else 'held: ground, grass and foe come in and turn'); strip.press('heavy', L); sp.v = ld.v = .16; me.m['spin'] = 0
        w = Bore(c, me, 106, 18 + L, 7 + L, 'wind', -1, 6, 13, ('wind', 'wind', 'dust')); w.load(('tuft', 'clod', 'blade', 'crumb'), 7 + L); N = []; T = 26 - 4 * (L - 1); L == 1 and N.append(Heels(c, A, me.x + 66, 1.5)); L > 1 and comes(c, G, 164, 88, 50)
        for st in range(L):
            if L > 1 and st < 2: f = (A, B)[st]; f and N.append(Taken(c, me, w, f, a=3. + st * 2))
            if st == 2: strip.say('and it takes fire off his rims'); ld.hot = True; w.mix = ('fire', 'wind', 'fire')
            yield from fills(c, ld, sp, T, (('tuft', 'clod', 'crumb'), ('clod', 'sod', 'tuft'), ('ember', 'coal'))[st], 4); strip.stage(st + 1)
        if L == 1: yield from fills(c, ld, sp, 10, ('clod',), 4)
        c.scripts.append(ebbs(w, 7)); strip.say(('let go: it all goes out as a drill', 'let go: it all goes out, and he with it', 'let go: a drill of flame, and they in it')[L - 1]); yield from me.play(K({**PULL, 'hip': (-4, 2), 'chest': (-4, 2), 'head': (-1, 4), 'spin': me.m['spin'] + .8}, 5, -2, 'both')); strip.let('heavy'); sp.v = .42; yield from me.play(K({**OUT, 'spin': me.m['spin'] + .8}, 2, 4, 'into')); n = len(ld.E); spills(c, me, ld, 4); c.jolt = 5
        d = Bore(c, me, (92, 100, 104)[L - 1], 20 + 1.5 * L, 8 + L, 'fire' if L == 3 else 'wind', 1, 2.4, 10, ('wind', 'dust', 'wind')[:0 if L == 3 else 3]); d.size = .55; d.load(('clod', 'tuft', 'crumb') if L < 3 else ('coal', 'ember', 'clod'), 6 + n // 2); R = []; tip = lambda: d.tipx()
        L == 1 and N[0].let(0, 0); 
        for t_ in N if L > 1 else (): R.append(Ride(c, d, t_.off(), .14 + .16 * len(R), 1.5, .97, .042, .5))
        L > 1 and c.scripts.append(me.go(8 * (L - 1), speed=.35, hold=lambda m, i: {**m, **OUT, 'spin': me.m.get('spin', 0)}))
        for i in range(24 + 12 * (L > 1)):
            if L == 3 and i % 5 == 2: burnt(c, d.x + rnd(26, d.h * d.size), 89, rnd(5, 10), None, 44)
            if i % 2 == 0: scuffed(c, d.x + rnd(20, d.h * d.size), 89, 5, 40)
            if L == 1 and i == 1: A.hit(0, 0, 0, 40); R.append(Ride(c, d, A, .55, 1.5, .97, .02, .55))
            for j, r_ in enumerate(R):
                if r_.on and i == (18 + 4 * (L == 1), 25)[j]: r_.let(2.6, 2.6); c.scripts.append(falls(c, r_.foe))
            if L > 1 and i in (6, 12, 18, 24, 30): G.way = None; G.hit(4.4 if L == 2 else 2.8, 0, 0, 20); G.dir = 'left'; c.jolt = 3; sheds(c, G, 4); L == 3 and singed(c, G, 5)
            yield
        if L == 3: G.hit(0, 0, 0, 9); G.wreck(2.4, 8, 1); c.jolt = 6
        sp.v = 0; c.scripts.append(ebbs(d, 10)); yield from me.play(K(dict(ruff=.9, face=1., chest=(1, 2), head=(1, 4), spin=me.m['spin']), 6, how='both')); me.m['spin'] = 0; yield from me.play(K(me.rest, 6, how='both'))
    return film(c, g())
def big_b(L):
    c, me = set_up('b', L, 66); G = Foe(c, 128, 88, big=True); ld = Load(c, me); sp = Turns(c, me); Jaws(c, me)
    def g():
        strip.say('a gust: it leans on it and comes on'); yield from enter(c, G, n=26); yield from blast(c, me, 4); G.hit(4., 0, 0, 10); c.jolt = 2; yield from opens(me); yield from wait(3); walk_to(G, 112, 88, 1.7); yield from me.play(K(me.rest, 6, how='both')); yield from lunge(c, G, me)
        G.hit(0, 0, 0, 12, scrap=False); yield from me.play(K(dict(chest=(-4, -2), head=(-6, -1), hip=(-2, 2), ruff=.2, fn=(4, 6), ff=(5, 5), wing=.5), 5, (32 - me.x) * .6, 'line'), K(dict(chest=(-3, 3), head=(-3, 3), hip=(-2, 0), ruff=.4), 5, (32 - me.x) * .4)); G.stunned = 0
        strip.say('so he breathes in: it digs in its heels and slides'); strip.press('heavy', 2); yield from me.play(K({**PULL, 'spin': 0.}, 6, how='both')); sp.v = ld.v = .16; w = Bore(c, me, 104, 20, 9, 'wind', -1, 6, 14, ('wind', 'wind', 'dust')); w.load(('tuft', 'clod', 'blade', 'crumb'), 9); G.x = max(G.x, me.x + 66); H = Heels(c, G, me.x + 52, .75)
        for st in range(2): yield from fills(c, ld, sp, 17, (('tuft', 'clod', 'crumb', 'sod'), ('clod', 'sod'))[st], 3); strip.stage(st + 1)
        c.scripts.append(ebbs(w, 6)); strip.say('and bores it back the whole way'); yield from me.play(K({**PULL, 'hip': (-4, 2), 'chest': (-4, 2), 'head': (-1, 4), 'spin': me.m['spin'] + .8}, 5, -2, 'both')); strip.let('heavy'); H.on = False; G.grip = None; G.way = None; sp.v = .42; yield from me.play(K({**OUT, 'spin': me.m['spin'] + .8}, 2, 4, 'into')); spills(c, me, ld, 5); c.jolt = 5
        d = Bore(c, me, 74, 23, 9, 'wind', 1, 2.4, 12, ('wind', 'dust', 'wind')); d.size = .55; d.load(('clod', 'tuft', 'crumb'), 11); c.scripts.append(me.go(46, speed=.62, hold=lambda m, i: {**m, **OUT, 'chest': (5, 3 + (i // 9 % 2)), 'spin': me.m.get('spin', 0)}))
        for i in range(60):
            G.dir = 'left'; G.stunned = 20; tip = d.tipx() + 5; dx = max(0, min(5. if i < 8 else 2.4, tip - G.x)); G.x += dx; dx > .3 and i % 3 == 0 and furrow(c, G.x - 7, 89, -1); i % 2 == 0 and scuffed(c, d.x + rnd(20, d.h * d.size), 89, 5, 40)
            if i % 9 == 4: G.hit(0, 0, 0, 20); sheds(c, G, 4 + i // 9); c.jolt = 2 + (i > 20)
            if G.x > 174 or i > 48: break
            yield
        c.jolt = 6; G.hit(0, 0, 0, 9); G.wreck(2.4, 8, 1); sp.v = 0; c.scripts.append(ebbs(d, 9)); yield from wait(5); yield from me.play(K(dict(ruff=.9, face=1., chest=(1, 2), head=(1, 4), spin=me.m['spin']), 5, how='both')); me.m['spin'] = 0
    return film(c, g())
def fight_b(L):
    c, me = set_up('b', L, 78); A, B = Foe(c, 138, 88), Foe(c, 18, 90); D, E, F, G = later(c), later(c), later(c), later(c, True); ld = Load(c, me); sp = Turns(c, me); J = Jaws(c, me)
    def g():
        yield from enter(c, A, B, n=26); strip.say('gusts to both sides'); yield from blast(c, me, reach(me, A, 58), n=5); A.hit(2.2, 0, 0, 60); c.jolt = 2; yield from opens(me, 2); side(me, B); yield from blast(c, me, reach(me, B, 58), n=5); B.hit(-1., 0, 0, 60); c.jolt = 2; yield from opens(me, 2)
        strip.say('it shuts on his head, and over he goes'); strip.tap('light'); d = reach(me, B, 47); yield from me.play(K({**WIDE, 'chest': (3, 3), 'head': (2, 3)}, 3, d * .3, 'both'), K({**WIDE, 'chest': (6, 4), 'head': (10, 7), 'shut': .06}, 2, d * .7, 'into')); yield; J.grab(B); B.hit(0, 0, 0, 90); c.jolt = 4; yield from me.play(K({**WIDE, 'chest': (4, 4), 'head': (8, 7), 'shut': 1, 'grin': 0}, 2, how='line')); yield from wait(2)
        yield from me.play(*[K(dict(chest=(-1 - i * .4, -1 - i), hip=(-1, 1), head=h, shut=1, ruff=1., grin=0, tail=.5), 1, how='line') for i, h in enumerate(((7, 1), (4, -5), (0, -10), (-5, -14), (-11, -15), (-17, -12)))], K(dict(chest=(-4, -4), hip=(-1, 2), head=(-19, -9), shut=.1, ruff=1., grin=1, tail=.5), 2)); J.let(4., 1.6); c.scripts.append(falls(c, B)); comes(c, D, 118, 60, 14, 226); walk_to(A, 146, 90, 1.2); yield from me.play(K(dict(chest=(1, 0), head=(0, -2), ruff=1.05, grin=1), 4)); side(me, D)
        strip.say('one gets at him from above'); yield from me.play(K(dict(ruff=1., chest=(0, 0), grin=1), 4)); D.way = None; x0, y0 = D.x, D.y
        for i in range(6): D.x = lerp(x0, me.x + 26, (i + 1) / 6); D.y = lerp(y0, 84, (i + 1) / 6); D.lift = 7 * math.sin(math.pi * (i + 1) / 6); yield
        D.lift = 0; me.struck(-1, 1.5); c.jolt = 4; D.hit(2.6, .3, 1.6, 30); yield from me.play(K(dict(chest=(-4, 1), head=(-6, 2), hip=(-2, 0), ruff=.3), 5, 42 - me.x)); A.stunned = 0
        strip.say('held: he draws them in over the grass'); strip.press('light', 2); yield from me.play(K({**PULL, 'spin': 0.}, 5, how='both')); sp.v = ld.v = .16; w = Bore(c, me, 116, 20, 9, 'wind', -1, 6, 13, ('wind', 'wind', 'grass')); w.load(('tuft', 'clod', 'blade'), 8); H = [Heels(c, D, me.x + 60, 2.), Heels(c, A, me.x + 78, 2., 3)]
        yield from fills(c, ld, sp, 15, ('tuft', 'clod', 'sod'), 3); strip.stage(1); yield from fills(c, ld, sp, 12, ('clod', 'sod'), 3); strip.stage(2); strip.let('light'); strip.say('the heavy takes them off their feet, and his fire'); strip.press('heavy', 2); N = []; comes(c, G, 166, 88, 34)
        for st in range(2):
            h = H[st]; h.on = False; N.append(Taken(c, me, w, h.foe, a=3. + st * 2)); ld.hot = st == 1; w.mix = ('fire', 'wind', 'fire') if st else w.mix; yield from fills(c, ld, sp, 15, ('coal', 'ember', 'sod'), 3); strip.stage(st + 1)
        c.scripts.append(ebbs(w, 6)); strip.say('then he points his neck'); yield from me.play(K({**PULL, 'hip': (-4, 2), 'chest': (-4, 2), 'head': (-1, 4), 'spin': me.m['spin'] + .8}, 5, -2, 'both')); strip.let('heavy'); sp.v = .42; yield from me.play(K({**OUT, 'spin': me.m['spin'] + .8}, 2, 4, 'into')); spills(c, me, ld, 5); c.jolt = 6
        d = Bore(c, me, 104, 25, 11, 'fire', 1, 2.4, 11); d.size = .55; d.load(('coal', 'ember', 'clod'), 12); R = [Ride(c, d, t_.off(), .14 + .16 * i, 1.5, .97, .042, .5) for i, t_ in enumerate(N)]; c.scripts.append(me.go(22, speed=.4, hold=lambda m, i: {**m, **OUT, 'spin': me.m.get('spin', 0)}))
        for i in range(38):
            if i % 5 == 2: burnt(c, d.x + rnd(26, d.h * d.size), 89, rnd(5, 10), None, 44)
            for j, r_ in enumerate(R):
                if r_.on and i == (17, 24)[j]: r_.let(2.6, 2.6); c.scripts.append(falls(c, r_.foe))
            if d.tipx() > G.x - 6: G.way = None; G.x = min(176, G.x + .7); G.stunned = 20; G.dir = 'left'; i % 3 == 0 and furrow(c, G.x - 7, 89, -1)
            if i in (7, 13, 19, 25, 31): G.hit(0, 0, 0, 20); sheds(c, G, 5); singed(c, G, 6); c.jolt = 3
            yield
        c.jolt = 6; G.hit(0, 0, 0, 9); G.wreck(2.4, 8, 1); sp.v = 0; c.scripts.append(ebbs(d, 10)); comes(c, E, 34, 90, 13, -26); yield from me.play(K(dict(ruff=.7, face=1., chest=(1, 2), head=(1, 4), spin=me.m['spin']), 7, how='both')); me.m['spin'] = 0; side(me, E); strip.say('and the last one, burning'); yield from me.go(88 - me.x, turn=False, speed=2.1, hold=dict(ruff=.5, head=(-2, 1)))
        yield from blast(c, me, reach(me, E, 58), 'fire'); [burnt(c, me.x - 36 - 14 * i, 88 + i % 2 * 3, 8 - i, None, 34) for i in range(3)]; E.hit(-3., 0, 1.8, 30); singed(c, E, 9); c.jolt = 3; c.scripts.append(falls(c, E)); yield from wait(3); yield from opens(me); yield from me.play(K(me.rest, 6, how='both')); me.dir = 'right'
    return film(c, g())
RUFF = dict(light_b=light_b, held_b=held_b, heavy_b=heavy_b, big_b=big_b, fight_b=fight_b)
