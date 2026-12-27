# drape_low.py: set c, Low Over Them: he passes low over their heads, the sheets of his wings drag behind and below him like wet heavy cloth and lay a band of melt over whoever is under him
from drape_wing import *
from drape_light import Door
HELD = dict(near=(-168, 12, -136, 13, -176, 31, -200, 29, -224, 23), far=(-138, 13, -104, 14, -156, 32, -178, 29, -200, 24))      # level on the air, laid back: he is seen under and before them
HIGH_ = dict(near=(-140, 13, -92, 15, -138, 32, -166, 30, -196, 24), far=(-112, 13, -74, 15, -92, 32, -122, 30, -156, 24))
DOWN = dict(near=(-186, 12, -206, 12, -190, 30, -212, 28, -232, 22), far=(-174, 12, -190, 12, -170, 30, -190, 28, -212, 22))
class Wet:
    """the cloth: strands from the hind edge of each wing, every one with its own length and weight; long px at grow 1; loose: it has let go of him and falls as one"""
    N, M = 13, 9
    def __init__(s, c, me, long=30, seed=3): s.c, s.me, s.long, s.grow, s.seed, s.loose, s.S, s.fell, s.z = c, me, long, 0., seed, False, {}, None, None; s.cut, s.only, s.hold, s.trail = .93, None, False, 0; c.acts.append(s); c.each.append(s.lay)
    def draw(s, sc): pass
    def edge(s, far):
        me = s.me; e = me.falls.edge.get(far)
        if not e: return None
        P = e[2]; o = []
        for i in range(s.N): u = i / (s.N - 1) * (len(P) - 1) * s.cut; k = min(len(P) - 2, int(u)); q = u - k; o.append((me.x + me.f * lerp(P[k][0], P[k + 1][0], q), -lerp(P[k][1], P[k + 1][1], q) + me.m['lift']))
        return o
    def tick(s):
        if s.hold: return                           # a script leads it
        if s.grow <= .01 and not s.loose: s.S.clear(); return
        for far in (False, True):
            E = s.edge(far) if not s.loose else True
            if s.only is not None and far != s.only: s.S.pop(far, None); continue
            if not E or s.loose and far not in s.S: continue
            if far not in s.S: s.S[far] = [[[x, h - j * .3, x, h - j * .3] for j in range(s.M)] for x, h in E]
            for i, T in enumerate(s.S[far]):
                seg = s.long * s.grow * (.62 + .75 * noise2(i, far, s.seed)) / (s.M - 1)
                for j, q in enumerate(T):
                    if j == 0 and not s.loose: q[:] = [*E[i], *E[i]]; continue
                    vx, vh = q[0] - q[2], q[1] - q[3]; q[2], q[3] = q[0], q[1]; q[0] += vx * (.8 if q[1] > .5 else .3); q[1] += min(.4, vh * .82) - .95 - .15 * s.loose
                for _ in range(4):
                    for a, b in zip(T, T[1:]):
                        dx, dh = b[0] - a[0], b[1] - a[1]; d = math.hypot(dx, dh) or 1
                        if d > seg: k = (d - seg) / d; b[0] -= dx * k; b[1] -= dh * k
                for q in T: q[1] = min(T[0][1] + 1, max(0., q[1]))
        if s.loose and s.fell and all(q[1] <= 7 for S in s.S.values() for T in S for q in T): f, s.fell = s.fell, None; f([q[0] for S in s.S.values() for T in S for q in T]); s.loose = False; s.grow = 0.
    def drop(s, fell, half=37):                     # all that hung on both wings, one sheet, comes off him and down
        me = s.me; s.fell, s.loose, s.z = fell, True, 2; seg = s.long * s.grow * .8 / (s.M - 1); s.S = {False: [[[x, h - j * seg, x, h - j * seg + .4] for j in range(s.M)] for x, h in ((me.x + 4 + half * (2 * i / (s.N - 1) - 1), me.m['lift'] + 9 - 8 * abs(2 * i / (s.N - 1) - 1) ** 2 + 5 * noise2(i, 4)) for i in range(s.N))]}
    def feet(s): return [T[-1][0] for S in s.S.values() for T in S if T[-1][1] < 2.5]       # where it touches the grass now
    def lay(s, sc, t):
        warp = s.cut < .9 and s.S and not s.hold and not s.loose; warp and s.me.cell()
        for far in (True, False):
            S = s.S.get(far)
            if not S: continue
            if warp and s.edge(far): S = [[[p[0] + (e[0] - T[0][0]) * (1 - j / (s.M - 1)), max(0, p[1] + (e[1] - T[0][1]) * (1 - j / (s.M - 1)))] for j, p in enumerate(T)] for T, e in zip(S, s.edge(far))]      # where the wing is now, not a frame ago
            px = {}; y0 = s.me.y - (3 if far else 0) if s.z is None else s.me.y + 2
            for i, (A, B_) in enumerate(zip(S, S[1:])):
                for j in range(s.M - 1):
                    a, b, c_, d = A[j], B_[j], A[j + 1], B_[j + 1]; w = max(math.dist(a[:2], b[:2]), math.dist(c_[:2], d[:2])); h = max(math.dist(a[:2], c_[:2]), math.dist(b[:2], d[:2])); n, m = min(16, fl(w * 1.4) + 1), min(12, fl(h * 1.4) + 1) if s.z is None else fl(h * 1.5) + 5
                    for p in range(n):
                        for q in range(m):
                            u, v = p / n, q / m; x = lerp(lerp(a[0], b[0], u), lerp(c_[0], d[0], u), v); g = lerp(lerp(a[1], b[1], u), lerp(c_[1], d[1], u), v); U, V = i + u, (j + v) / (s.M - 1)
                            low = float(nz(np.array(U * .75 + 9 * far), np.array(s.seed * 1.))); end = .66 + .5 * low - (.16 if noise2(fl(U * 3), 7, far) > .8 else 0)
                            if V > end: continue                                                     # the lower edge: torn, no two ends alike
                            if .22 < V < .8 and float(nz(np.array(U * .8 + 50), np.array(V * 2.6 + 7 - t * .015))) > .8: continue      # a hole
                            if g < .8 and s.z is None: continue
                            wv = U * .3 + V * .22 + 5 * far + s.seed; fold = float(nz(np.array(wv), np.array(3.))) - float(nz(np.array(wv + .16), np.array(3.))); z = .52 + 1.1 * fold + .3 * (float(nz(np.array(U * .5), np.array(V * 1.6 - t * .03))) - .5) + .14 * (.5 - V) + .1 * s.me.heat - .1 * far; scale = float(nz(np.array(U * 1.1 + 30), np.array(V * 5.5 - t * .09)))
                            flat_ = 0 if s.z is None else fl((V - .45) * 14 * max(0., 1 - g / 14)); crust = float(nz(np.array(U * .62 + 40 + 7 * far), np.array(V * 2.3 - t * .035))) - .66 + .2 * V; px[fl(x), -fl(g) + flat_] = 'k' if scale > .82 or crust > .05 else 'w' if crust > .02 else 'r' if crust > -.02 else 's' if z > .6 else 'o' if z > .4 else 'r' if z > .24 else 'w'
            for q in [q for q in px if (q[0], q[1] + 1) not in px or (q[0] - 1, q[1]) not in px or (q[0] + 1, q[1]) not in px]: px[q] = 'k' if px[q] in 'wk' or (q[0], q[1] + 1) not in px else 'r' if px[q] == 'o' else px[q]
            K = getattr(s, 'crust', None); low = {(x, 0): 'g' for x, y in px if y > -26 and not (K and K.on(x, y0 + 1))}; low and sc.flat(Cell(low), 0, y0 + 1); sc.put(Cell(px, True), 0, y0, shadow=False, z=(-1.2 if far else 1.2) if s.z is None else s.z)
FLY = P(hip=(-2, -2.5), chest=(4, .5), head=(6, 3), tail=1., hot=2, fn=(-4, 5), ff=(-6, 5), hn=(-9, 5), hf=(-11, 5), fly=1)
def passing(c, me, wet, pool, far, high=17, n=15, seen=None):       # crouch, one beat, low over them, down on his feet; the band is laid where the cloth drags
    L = me.level; c.go(me.falls.to(7, 'both', **HIGH_)); c.go(grown(wet, 1., 9)); yield from me.play(Key(P(hip=(-1, 3.4), chest=(-3, 4.4), head=(-3, 1), hot=1), 7, how='both')); c.go(me.falls.to(3, 'snap', **DOWN)); c.puff_dust(me.x - 8 * me.f, me.y, (8, 10, 13)[L - 1], -me.f, L); x0 = me.x; last = [x0 - 6]
    c.go(after(4, me.falls.to(5, 'both', **HELD)))
    for i in range(n):
        k = (i + 1) / n; u = .5 * k + .5 * (1 - (1 - k) ** 2); me.x = x0 + me.f * far * u; me.m = {a: v if not isinstance(v, tuple) else tuple(v) for a, v in {**me.rest, **FLY}.items()}; me.m['lift'] = high * min(1, k * 3.4) ** .6 * min(1, (1 - k) * 4.5) ** .7; me.m['bank'] = .1 * math.sin(i * .5)
        x = me.x - me.f * (10 + 14 * (1 - k))
        while (x - last[0]) * me.f > 7: last[0] += 7 * me.f; q = pool.rnd; w = (3.5, 7, 9.5)[L - 1]; [pool.pour(last[0] + q.uniform(-4, 4), me.y + d * w * q.uniform(.35, 1), (2.8, 4.6, 5.8)[L - 1] * q.uniform(.7, 1.25), (1, 2, 2)[L - 1], grow=6, spread=1.4) for d in ((1,) if L == 1 and q.random() < .5 else (-1, 1))]; seen and seen(last[0])
        yield
    c.thud(me.x + 4, me.y, .9); yield from me.play(Key(P(hip=(1, 3), chest=(3, 4), head=(2, 2), hot=1, lift=0, fly=0), 3)); c.go(grown(wet, 0., 12)); c.go(me.falls.home(9)); yield from me.settle(9)
def grown(wet, v, n):
    a = wet.grow
    for i in range(n): wet.grow = lerp(a, v, EASE['both']((i + 1) / n)); yield
LONG = (15, 28, 38)
def shape_low(L):
    """1 a thin band under short strands, 2 sheets and a broad one, 3 the longest: it sets black at once, what is under it is under it"""
    c, me = him(L, 34, 88); me.wet = False; pool = Pool(c, (54, 66, 74)[L - 1], 5, (1, 1, 1.7)[L - 1]); wet = Wet(c, me, LONG[L - 1]); F = [Foe(c, 92, 88)]
    def seen(x):
        for f in F:
            if abs(f.x - x) < 5 and not f.hidden and f.coat < 1: f.hit(.3, 0, 0, 40); f.coat = 1.; f.sink = (0, 2, 6)[L - 1]; c.go(after(22, iter_(lambda: dead(f))))
    c.run(whole_(lambda: passing(c, me, wet, pool, (74, 88, 98)[L - 1], seen=seen)), n=100); return cut(c, 100)
def iter_(fn): fn(); yield
def whole_(fn): yield from wait(5); yield from fn(); yield from wait(200)
def pose_c(L):                                      # over two of them; then straight up on one beat, and all that hung on him comes down at once
    c, me = him(L, 30, 97); me.wet = False; pool = Pool(c, 80, 5); wet = Wet(c, me, 28); s = Spray(c, 4, pool); F = [Foe(c, 74, 97), Foe(c, 94, 96), Foe(c, 84, 70), Foe(c, 128, 95), Foe(c, 158, 97)]
    def seen(x):
        for f in F[:2]:
            if abs(f.x - x) < 5 and not f.hidden and f.coat < 1: f.hit(.3, 0, 0, 40); f.coat = 1.; f.sink = 2; c.go(after(20, iter_(lambda f=f: dead(f))))
    def splash(X):
        c.jolt = 4; a, b = min(X), max(X); [pool.pour(lerp(a, b, k), 97 + d, r, 4) for k, d, r in ((.08, 1, 6), (.3, -4, 8), (.36, 4, 7), (.55, 0, 10), (.75, -3, 8), (.93, 2, 6))]; s.crown((a + b) / 2, 97, 12, 2.6, 1.9, up=1.5); [s.spout(lerp(a, b, k), 98, (k - .5) * 2.4, 0, u, 2.2, 8) for k, u in ((.05, 3.4), (.3, 5.2), (.62, 4.6), (.95, 3.7))]
        for f in F[2:]:
            if not f.hidden and a - 8 < f.x < b + 8 and abs(f.y - 97) < 10: f.hit(1.4 * (1 if f.x > me.x else -1), 0, 0, 40); f.coat = 1.; f.sink = 4; c.go(after(12, iter_(lambda f=f: dead(f, 1 if f.x > me.x else -1))))
    def g():
        yield from wait(5); yield from passing(c, me, wet, pool, 104, seen=seen); yield from wait(8); c.go(me.falls.to(9, 'both', **HIGH_)); c.go(grown(wet, 1.25, 12)); yield from me.play(Key(P(hip=(-1, 4), chest=(-3, 5), head=(-3, 1), hot=2), 9, how='both')); c.go(me.falls.to(3, 'snap', **DOWN)); c.thud(me.x, me.y, 1.3)
        yield from me.play(Key(P(hip=(0, 1), chest=(2, -3), head=(3, -3), fn=(2, 6), ff=(3, 6), hn=(-3, 3), hf=(-4, 3), tail=-.3, lift=34, fly=1, hot=2), 6, how='out')); c.go(me.falls.to(4, 'both', near=(-150, 13, -112, 14, -156, 33, -182, 31, -210, 25), far=(-84, 13, -58, 15, -40, 33, -12, 31, 20, 26))); yield from wait(5); wet.drop(splash)
        for i in range(12): me.m['lift'] = 34 + 2 * math.sin(i * .4); yield
        c.go(me.falls.home(9)); yield from me.play(Key(P(hip=(0, 3), chest=(1, 4), head=(1, 3), lift=0, fly=0), 6, how='into')); c.thud(me.x, me.y, 1.2); yield from me.settle(8); yield from wait(200)
    c.run(g(), n=130); return cut(c, 130)
def pose_a(L):                                      # a: the second, wider flash: who stands behind another is not touched. then shut, dark; let go: day out of his wings
    from drape_light import flash, DOOR
    from drape_wing import AJAR
    c, me = him(L, 40, 86); d = Dusk(c); door = Door(c, me, d); F = [Foe(c, 92, 78), Foe(c, 116, 74), Foe(c, 100, 98), Foe(c, 150, 88, True), Foe(c, 178, 90)]; back = P(chest=(-4, 3), head=(-6, 2), hip=(-3, 3), hot=1); out = P(chest=(4, -4), head=(1, -5), hip=(1, 1), hot=2)
    def g():
        yield from wait(4); yield from me.play(Key(back, 7, how='both')); c.go(me.falls.to(3, 'snap', **DOOR)); c.go(me.play(Key(out, 2, 3, 'line'))); yield from wait(1); yield from flash(c, me, door, 66, 28, 6, .85, lambda f: (f.hit(1.5, 0, .8, 30, scrap=False), setattr(f, 'char', .7), [c.puff(f.x, f.y, 8 + i * 4, 3.4, 'Wybn', 22, vu=.5, wait=i * 3) for i in range(3)]))
        c.go(me.falls.home(8)); yield from me.settle(8); yield from wait(6)
        c.go(me.falls.to(8, 'both', **AJAR)); c.go(d.to(1, 12)); yield from me.play(Key(P(chest=(-5, 5), head=(-7, 4), hip=(-3, 4), hot=2), 10, how='both')); 
        for i in range(14): me.heat = i / 13; me.tremble = i > 6; yield
        me.tremble = 0; c.go(me.falls.to(3, 'snap', **DOOR)); c.go(me.play(Key(out, 2, 4, 'line'))); door.reach, door.half, door.hot, door.seed = 112, 34, .95, 9
        for k in (.6, 1.): door.k = k; me.falls.white = k; yield
        c.jolt = 3; H_ = [f for f in F if not f.hidden and door.lit(f)]; [(f.hit(0, 0, 0, 40, scrap=False), setattr(f, 'char', 1.)) for f in H_]; yield from wait(6); door.burn(9, None, 70); yield from wait(9)
        for i in range(8): k = 1 - (i + 1) / 8; door.hot = .9 * k; door.k = k and .7 + .3 * k; me.falls.white = me.heat = k; d.k = k; i == 3 and [f.wreck(1.6, 5, .8) for f in H_]; yield
        c.go(me.falls.home(9)); yield from me.settle(9); yield from wait(200)
    c.run(g(), n=130); return cut(c, 130)
