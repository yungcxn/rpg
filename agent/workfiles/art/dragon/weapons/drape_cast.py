# drape_cast.py: set b, The Mould: a wing comes down like a lid, whoever was under it stands there as a black cast, light in its cracks; his whole weight goes through what stands
from drape_wing import *
UP = dict(near=(-112, 14, -58, 16, -44, 30, -86, 32, -132, 27), far=(-104, 14, -52, 16, -38, 30, -80, 32, -126, 27))      # lifted high before it falls
LID = dict(near=(12, 13, -12, 17, 22, 30, 58, 27, 98, 23), far=(-22, 14, -8, 18, 26, 32, 62, 31, 100, 27))               # down over the place ahead: the arm goes out, the fingers down to the grass
class Cast:
    """a foe's own frame, stopped and gone black. born: the melt climbs it from the feet, then the skin shuts from the top down; heat 1..: how wide the cracks shine (it swells before it breaks)"""
    def __init__(s, c, foe, L): s.c, s.foe, s.L, s.t0, s.heat = c, foe, L, c.t, 1.; foe.cast = None; q = foe.cell(); s.px = {k: v for k, v in q.px.items() if v != ' '}; s.seed = fl(foe.x) % 17; foe.cast = s; foe.held_ = True; foe.vx = foe.vy = 0; s.top = min(b for _, b in s.px); J = joints_of(s.px, s.seed); s.memo = {q: d + 3 * (nz(np.array(q[0] * .13 + s.seed), np.array(q[1] * .16 + 5.)) < (.62, .55, .42)[L - 1]) for q, d in J.items()}; c.each.append(s.shine)
    def cell(s):
        a = s.c.t - s.t0; o = {}; h = -s.top or 1; wide = (.55, 1., 1.15)[s.L - 1] * s.heat; pulse = .5 + .5 * math.sin(s.c.t * .16 + s.seed)
        for (x, y), v in s.px.items():
            u = -y / h; rim = any((x + i, y + j) not in s.px for i, j in ((1, 0), (-1, 0), (0, 1))); top = (x, y - 1) not in s.px; d = s.memo[x, y]
            if u > a / 5 + .15: o[x, y] = v; continue
            if a < 13 and u < 1.15 - (a - 6) / 6: n = noise2(x // 2, y // 3 + a // 2, s.seed); o[x, y] = 'W' if n > .86 else 's' if n > .4 else 'o'; continue
            deep = (x, y + 1) not in s.px or (x + 1, y) not in s.px; edge = not rim and ((x, y - 2) not in s.px or (x - 1, y - 1) not in s.px)
            k = 'k' if v in 'kn' and not edge or deep else 'y' if edge else 'k' if rim else 'n' if v in 'Wseylob' else 'k'
            o[x, y] = ('s' if d < wide * .7 and s.L > 1 else 'o' if s.L > 1 or pulse > .4 else 'r') if d < wide and not top else 'r' if d < wide + .5 and not rim else k
        return Cell(o, True)
    def shine(s, sc, t):
        if s.foe.cast is s and not s.foe.hidden and s.L > 1: glow(sc, s.foe.x, s.foe.y + 1, (0, 10, 14)[s.L - 1] * min(2., s.heat), 1., 3, s.c)
    def crack(s, way=1, power=2.2, pool=None, spray=None):      # it bursts: large lumps of its own body fly the way of the blow, what was in it spills
        f = s.foe
        if f.hidden: return
        s.heat = 1.
        c = s.c; HIT(f, c); s.t0 -= 99
        for px, mx, my in parts(s.cell(), (6, 8, 10)[s.L - 1], s.seed): c.pieces.append(Piece(px, f.x + mx, f.y + random.uniform(-3, 4), -my, way * power * random.uniform(.6, 1.4) + mx * .04, random.uniform(-.5, .5), random.uniform(1., 2.6), spin=random.choice((-.2, .15, .2)), rest=30))
        f.hidden = True; f.cast = None; c.burst('ember', f.x, f.y, 9, (8, 14, 22)[s.L - 1], 2.4, 0 if way > 0 else 180, 120, lift=1.6, life=20)
        if spray: spray.crown(f.x, f.y, (4, 7, 10)[s.L - 1], 1.7, (1., 1.6, 2.1)[s.L - 1], 0 if way > 0 else 180, 200, up=1.5)
        if pool and s.L > 1: pool.pour(f.x + way * 3, f.y, (0, 5, 7)[s.L - 1], 5, 0 if way > 0 else 180, life=60)
def joints_of(px, seed): xs = [x for x, _ in px]; ys = [y for _, y in px]; X, Y = np.meshgrid(np.arange(min(xs), max(xs) + 2) * 1., np.arange(min(ys), max(ys) + 2) * 1.); J = joints(X + 40, Y + 60, seed + 1, 8.5, 6.5); return {(x, y): J[y - min(ys), x - min(xs)] for x, y in px}
def HIT(f, c): arena.HITS.append((len(c.sc.frames), 'big' if f.big else 'crab', c.foes.index(f)))
def shape_cast(L):
    """the melt climbs one, the skin shuts, light in the cracks; it breaks. 3: beside another it breaks that one too"""
    c = Stage(); c.me = SimpleNamespace(x=-90., y=60., f=1, level=L, dir='right', hidden=True, m=dict(lift=0.), vx=0, vy=0); p = Pool(c, 70, 4); s = Spray(c, 3, p); F = [Foe(c, 80, 74), Foe(c, 118, 80, True)] if L > 1 else [Foe(c, 100, 76)]; F += [Foe(c, 98, 92)] if L == 3 else []
    def g():
        yield from wait(8)
        for f in F: p.pour(f.x, f.y + 1, 5 + L, 5, life=46); Cast(c, f, L); yield from wait(7)
        yield from wait(38 - 7 * len(F) + 7)
        for i, f in enumerate(F):
            if i == 0 or L == 3: c.go(swell(f.cast, 8, lambda q=f.cast: q.crack(1, 1.6, p, s))); yield from wait(10)
        if L == 2: yield from wait(12); c.go(swell(F[1].cast, 8, lambda q=F[1].cast: q.crack(-1, 1.6, p, s)))
        yield from wait(60)
    c.run(g(), n=110); return cut(c, 110)
def swell(q, n, then):
    for i in range(n): q.heat = 1 + 1.6 * ((i + 1) / n) ** 2; yield
    then()
def threads(c, me, f, n=9, seed=1):                 # what still hangs between wing and cast when it lifts: it thins, sags, snaps in the middle
    t0 = c.t; rnd = random.Random(seed); K = [(rnd.uniform(-9, 9), rnd.uniform(-14, -5), rnd.uniform(.1, .95), rnd.uniform(.5, 1)) for _ in range(2)]
    def d(sc, t):
        k = (t - t0) / n; e = me.falls.edge.get(False) if me.falls.near else me.falls.edge.get(True)
        if k >= 1 or not e: return
        T = e[2]; px = {}
        for a, b, u, w in K:
            i = min(2, int(u * 3)); q = u * 3 - i; x1, y1 = me.x + me.f * lerp(T[i][0], T[i + 1][0], q), me.y + lerp(T[i][1], T[i + 1][1], q) - me.m['lift']; x0, y0 = f.x + a, f.y + b; N = fl(math.dist((x0, y0), (x1, y1))) + 1
            for j in range(N):
                v = j / N
                if abs(v - .5) < (k - .45) * w * 1.4: continue
                for z in range(1 + fl((3.4 - 2 * k) * abs(v - .5) * 2)): px[fl(lerp(x0, x1, v) + z), fl(lerp(y0, y1, v) + N * (.16 + .3 * k) * math.sin(v * math.pi))] = 's' if k < .5 else 'o' if k < .8 else 'r'
        sc.put(Cell(px, True), 0, 0, shadow=False, z=me.y + 2)
    c.each.append(d)
def lid(c, me, which, L, takes, n=8):               # up behind him, down in two frames, it stays, it lifts off slowly
    c.go(me.falls.to(n, 'both', **{which: UP[which]})); yield from me.play(Key(P(chest=(-5, -3), head=(-6, -5), hip=(-3, 2), tail=.4, hot=1), n, how='both')); c.go(me.falls.to(2, 'line', **{which: LID[which]})); yield from me.play(Key(P(chest=(6, 2), head=(-4, -9), hip=(2, 0), fn=(4, 0), hot=2), 2, 4, 'line'))
    c.thud(me.x + 34, me.y - 2, .8); c.jolt = 2; Q = [f for f in c.foes if not f.hidden and not f.cast and 12 < (f.x - me.x) * me.f < 54 and -13 < f.y - me.y <= 1]; [(HIT(f, c), Cast(c, f, L)) for f in Q]; takes and [takes(f) for f in Q]; yield from me.play(Key(P(chest=(6, 4), head=(-4, -7), hip=(2, 1), fn=(4, 0), hot=2), 7))
    [threads(c, me, f, 11, i + 2) for i, f in enumerate(Q)]; c.go(me.falls.to(7, 'into', **{which: UP[which]})); yield from me.play(Key(P(chest=(1, -1), head=(-2, -4)), 7, how='both')); yield from me.falls.home(8)
def sweep(c, me, n=5, k=1.):                        # the way of hip and tail over the grass: from behind him, past the viewer's side, through what stood ahead; thick in front, torn behind
    t0 = c.t; f = me.f; x0, y0 = me.x + 10 * f, me.y
    def d(sc, t):
        a = t - t0
        if a >= n + 6: return
        head = 185 - 215 * min(1, (a + 1) / 3); tail_ = 185 - 215 * max(0, (a - 1.5) / (n + 3)); px = {}
        for i in range(0, 200):
            v = i / 199; w = math.radians(lerp(tail_, head, v)); r = 7.5 * k * math.sin(min(1, v * 1.02) * math.pi * .86) ** .7
            for j in range(-fl(r), fl(r) + 1):
                x, y = x0 + f * (38 + j * .9) * math.cos(w), y0 + (13 + j * .55) * math.sin(w) - 5; q = nz(np.array(i * .06 + 3), np.array(j * .45 + a * .3))
                if q < (1 - v) * .75 + max(0, a - 2) * .07: continue
                px[fl(x), fl(y)] = 'W' if v > .9 and abs(j) < r * .5 and a < 3 else 's' if j > r * .7 and v > .5 else 'r' if j > -r * .3 and v > .3 else 'w'
        sc.put(Cell(ink(px), True), 0, 0, shadow=False, z=me.y + 3)
    c.each.append(d)
def pose_b(L):
    c, me = him(L, 44, 88); p = Pool(c, 80, 4); s = Spray(c, 3, p); F = [Foe(c, 72, 85), Foe(c, 94, 87), Foe(c, 128, 90), Foe(c, 74, 60)]; L_ = L
    def g():
        yield from wait(6); yield from lid(c, me, 'near', L, lambda f: p.pour(f.x, f.y + 1, 6, 4, life=50)); yield from me.settle(5); yield from wait(6)
        yield from me.play(Key(P(chest=(-6, 3), head=(-9, 0), hip=(-5, 4), tail=.8, swing=-1, hot=2), 8, how='both')); x = me.x; c.go(blow()); sweep(c, me)
        me.dir = 'up'; me.x = x + 8; yield from me.play(Key(P(chest=(0, 2), rump=3, hot=2), 1, how='line')); me.dir = 'left'; me.x = x + 20; yield from me.play(Key(P(hip=(-8, -1), chest=(2, 4), head=(3, 5), tail=.35, swing=-.6, hn=(-5, 0), hf=(-6, 0), hot=2), 1, how='line')); yield from me.play(Key(P(hip=(-9, -1), chest=(2, 4), head=(3, 5), tail=.25, hn=(-5, 0), hf=(-6, 0), hot=2), 4))
        me.dir = 'down'; yield from me.play(Key(P(chest=(0, 3), rump=-2), 2)); me.dir = 'right'; me.x = x + 14; yield from me.play(Key(P(chest=(5, 3), head=(6, 3), hip=(1, 2)), 4)); yield from me.settle(8); yield from wait(40)
    def blow():
        yield from wait(2); c.stop = 2; c.jolt = 3; [f.cast.crack(1, 3.4, p, s) for f in F[:2] if f.cast]; yield from wait(5); F[2].hit(2.4, 0, 2.4, 26)
    c.run(g(), n=110); return cut(c, 110)
BACK = dict(near=(172, 13, 166, 15, 178, 31, 196, 29, 214, 23))                                                          # the near wing low behind him, ready to be thrown
THRU = dict(near=(38, 13, 4, 17, -14, 31, 12, 30, 44, 25)); PAST = dict(near=(8, 12, -34, 16, -58, 31, -28, 30, 6, 25))   # through them along the grass, and out of it ahead and up
class Wake:
    """the way of the wing over the grass, from behind him past the viewer's side to 56 px ahead: black skin in front, the melt it drags behind it, torn at its hind end"""
    def __init__(s, c, me, k=1., life=9): s.c, s.x, s.y, s.f, s.k, s.t0, s.life, s.me = c, me.x, me.y, me.f, k, c.t, life, me; c.each.append(s.draw)
    def draw(s, sc, t):
        a = t - s.t0
        if a >= s.life: return
        head = (118, 28, 2)[min(a, 2)]; tail_ = 176 if a < 2 else 176 - 24 * (a - 1); px = {}
        for i in range(260):
            w = lerp(tail_, head, i / 259); v = i / 259; r = 11 * s.k * min(1, .25 + 1.1 * v) * (1 - .06 * max(0, a - 3))
            for j in range(-fl(r), fl(r) + 1):
                q = math.radians(w); x, y = 6 + (44 * s.k + j * .55) * math.cos(q), (13 + j * .8) * math.sin(q) - 6 - 5 * v; n = float(nz(np.array(i * .035 + 3), np.array(j * .3 + 7)))
                if n < (1 - v) * .55 + max(0, a - 2) * .1 or v < .05 + .2 * n: continue
                u = j / r; px[fl(x), fl(y)] = 'W' if v > .93 and u > -.2 and a < 3 else 's' if u > .45 - .3 * n else 'o' if u > .15 - .3 * n else 'r' if u > -.25 else 'k' if n > .4 else 'w'
        for q in [q for q in px if (q[0], q[1] + 1) not in px]: px[q] = 'k'
        sc.put(Cell({(x * s.f, y): v for (x, y), v in px.items()}, True), s.x, s.y, shadow=False, z=s.me.y - s.y + 4)
class Shard:
    """a piece of a cast that flies on: its own outline, fire inside, a short torn tail of embers; it goes through who stands in its way and lies black"""
    def __init__(s, c, px, x, y, up, vx, vy, vu, foes=(), touch=None): s.c, s.x, s.y, s.up, s.vx, s.vy, s.vu, s.px, s.t, s.foes, s.touch, s.done, s.lie, s.way = c, x, y, up, vx, vy, vu, px, 0, foes, touch, set(), 0, []; c.each.append(s.draw)
    def draw(s, sc, t):
        if s.lie > 20: return
        s.t += 1
        if s.lie: s.lie += 1
        else:
            s.way = [(s.x, s.y - s.up), *s.way][:5]; s.x += s.vx; s.y += s.vy; s.vu -= .24; s.up += s.vu
            if s.up <= 0:
                s.up = 0
                if s.vu < -1.2: s.vu *= -.4; s.vx *= .6; s.c.puff_dust(s.x, s.y, 5, .3 * (1 if s.vx > 0 else -1), 1)
                else: s.lie = 1
            for f in s.foes:
                if f not in s.done and not f.hidden and not getattr(f, 'cast', None) and abs(f.x - s.x) < 10 and abs(f.y - s.y) < 9 and s.up < 20 and abs(s.vx) > 1: s.done.add(f); s.touch(f, s)
            o = {}
            for (x0, y0), (x1, y1), i in zip(s.way, s.way[1:], (0, 1, 2)):      # one drawn out streak behind it, thick at the piece
                for j in range(12):
                    v = (i + j / 12) / 3; x, y = lerp(x0, x1, j / 12), lerp(y0, y1, j / 12); h = 2.6 * (1 - v)
                    for b in range(-fl(h), fl(h) + 1): o[fl(x), fl(y) + b - 2] = 'r' if abs(b) >= h - .8 or v > .6 else 'o' if v > .25 else 's'
            sc.put(Cell(o, True), 0, 0, shadow=False, z=s.y + 1)
        cool = s.lie / 20; px = {q: ('k' if v in 'so' and noise2(*q, 3) < cool * 1.4 else 'r' if v in 'so' and cool > .3 else v) for q, v in s.px.items() if s.lie < 11 or noise2(*q, 8) > (s.lie - 11) / 9}; low = max((y for _, y in s.px), default=0)
        sc.flat(Cell({(x, 0): 'g' for x, _ in s.px}), s.x, s.y + 1); sc.put(Cell(px, True), s.x, s.y - s.up - low * (s.up <= 0), shadow=False, z=s.y - s.c.me.y)
def shards(q, way, foes=(), touch=None, power=6.):     # a cast goes to pieces: three or four big black ones with fire in them, thrown the way of the blow, crumbs after them
    f, c = q.foe, q.c
    if f.hidden: return
    HIT(f, c); q.t0 -= 99; q.heat = 1.1; P_ = sorted(parts(q.cell(), 3 + f.big, q.seed), key=lambda p: -len(p[0]))
    for i, (px, mx, my) in enumerate(P_):
        big = {}                                    # its broken edge: one px more all round, angular, lit from inside
        for x, y in px: [big.setdefault((x + a, y + b), 'k') for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))]
        for (x, y), v in px.items(): big[x, y] = 'n' if v == 'k' and (x, y - 1) not in px else v
        Shard(c, big, f.x + mx, f.y + (i - 1) * 2.4, max(1, -my), way * power * (1.1 - .16 * i), (i - 1) * .22, 1.2 + .5 * i, [g for g in foes if g is not f], touch)
    f.hidden = True; f.cast = None; c.burst('ember', f.x, f.y, 9, 12, 2.6, 0 if way > 0 else 180, 90, lift=1.4, life=18)
def coil(c, me, n=8):
    c.go(me.falls.to(n, 'both', **BACK)); yield from me.play(Key(P(chest=(-7, 3), head=(-6, 2), hip=(-5, 4), tail=.7, hot=2, fn=(-2, 0)), n, how='both'))
def backhand(c, me, foes, touch, L=2, n=8, k=1.):       # the wing itself, from low behind through all that stands ahead: x 10..58, y -12..8 of his feet; he looks where he strikes
    yield from coil(c, me, n); x = me.x; Wake(c, me, k); me.falls.heat = 1; c.go(me.falls.to(2, 'line', **THRU)); yield from me.play(Key(P(chest=(9, 4), head=(6, 3), hip=(3, 1), tail=-.2, fn=(5, 0), hn=(-3, 0), hot=2), 2, 6, 'line'))
    Q = [f for f in foes if f.cast and 8 < (f.x - me.x) * me.f < 60 and -15 < f.y - me.y < 9]; c.jolt = 4; c.stop = 3; c.thud(me.x + 30 * me.f, me.y, 1.1); [shards(f.cast, me.f, foes, touch) for f in Q]
    [(f.hit(3.2 * me.f, 0, 1.8, 26), setattr(f, 'coat', .5)) for f in foes if not f.hidden and not f.cast and 8 < (f.x - me.x) * me.f < 60 and -15 < f.y - me.y < 9]
    c.go(me.falls.to(4, 'out', **PAST)); yield from me.play(Key(P(chest=(10, 2), head=(8, -2), hip=(4, 1), tail=-.3, fn=(6, 0), hn=(-4, 0), hot=2), 4, 2)); yield from wait(4)
    c.go(me.falls.home(9)); yield from me.settle(9)
def pose_b(L):
    c, me = him(L, 44, 88); p = Pool(c, 80, 4); s = Spray(c, 3, p); F = [Foe(c, 74, 85), Foe(c, 94, 88), Foe(c, 142, 90), Foe(c, 78, 58)]
    def touch(f, q): f.hit(2.4, 0, 2.2, 26); f.coat = .5; c.go(after(8, (dead(f) for _ in (0,))))
    def g(): yield from wait(6); yield from lid(c, me, 'near', L, lambda f: p.pour(f.x, f.y + 1, 4, 3, life=50)); yield from wait(4); yield from backhand(c, me, F, touch, L); yield from wait(60)
    c.run(g(), n=110); return cut(c, 110)
