"""aura_feet: the dust round his feet, chapter 1, dry and pale: sand on the lit side, umber under it, dark only at the foot, grass between.
Boots: plates of dry clay that stand off shin and paw; Tide: blown sand, a hand high, that runs round his paws; Lifted: the ground goes up in torn curtains toward his mane"""
import dust_air
from dust import *
from stage import ink
dust_air.H = 150                                    # its clouds end at the lower edge of the kit's view: this chapter's is higher
LEGS = ('hfar', 'far', 'hnear', 'near')
def fl(v): return math.floor(v + .5)
def view(sc, px, depth, z=0.): px and sc.put(Cell(px, True), 0, round(depth), lift=round(depth), shadow=False, z=z)
def bare(px, least=4):                              # no loose crumbs: what hangs together by less than `least` px goes
    todo = set(px); out = {}
    while todo:
        S = [todo.pop()]; G = [S[0]]
        while S:
            x, y = S.pop()
            for q in ((x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)):
                if q in todo: todo.remove(q); S.append(q); G.append(q)
        if len(G) >= least: out.update({q: px[q] for q in G})
    return out
def surf(x0, x1, y, high, t, seed=0, way=1, hot=0., ends=(9, 9), run=.0):
    """blown sand from x0 to x1 over the grass line y: crests of unequal height that lean the way they run, a pale back, umber under it, a broken dark foot. in the view"""
    px = {}; n = max(1, x1 - x0)
    for x in range(fl(x0), fl(x1) + 1):
        s = x * way - run - t * .55 + seed * 17; env = min(1, (x - x0 + 1) / ends[0], (x1 - x + 1) / ends[1]) ** .7
        crest = float(vn(s / 8.5, seed + .5, 1)); fine = float(vn(s / 2.6, seed + 3.5, 2)); h = high * env * (.12 + 1.25 * crest + .3 * (fine - .5))
        foot = y + 1.6 * (float(vn(s / 11, seed + 7.5, 3)) - .5) * 2
        for u in range(max(0, math.ceil(h))):
            k = (u + 1) / max(1., h); q = (fl(x + way * k * k * 2.6), fl(foot - u)); body = float(vn((s + u * 1.5) / 6.5, u / 1.9 + seed * 5, 4))
            if body < .37 - .1 * k or float(vn((s - u) / 13, u / 2.2 + seed * 3, 6)) < .3: continue
            px[q] = 's' if k > .7 or body > .66 else 'w' if u == 0 and body < .56 else 'u'
            if hot and k > .7 and float(vn(s / 4.4, t * .06 + seed, 5)) > 1 - hot: px[q] = 'o'
    return bare(px, 5)
def streaks(px, seed=0): return {(x, y + 1): 'g' for x, y in px if (x, y + 1) not in px and (x, y + 2) not in px and noise2(x // 3, y, seed) > .3}
def curtain(x, y, wide, high, t, seed=0, to=0., thin=0., drop=0.):
    """dust going up: wide on the grass, torn into strands that rise and part, bent by `to` px toward him at its top. drop: how far it has fallen back"""
    px = {}
    for u in range(max(0, round(high * (1 - drop)))):
        k = u / high; w = wide * (1 - k) ** .75 + 1.2; cx = x + to * k ** 1.7 + 1.1 * math.sin(u * .22 - t * .09 + seed)
        for a in range(-math.ceil(w), math.ceil(w) + 1):
            if abs(a) > w * (.72 + .5 * noise2(a, u // 3, seed)): continue
            v = float(vn(a / 1.35 + seed * 9, (u - t * .55) / 11 + seed, 2)); rag = float(vn(a / 3. + 30, (u - t * .4) / 4. + seed * 3, 5))
            if v < .43 + .2 * k + thin or rag < .24: continue
            px[fl(cx + a), fl(y - u)] = 'w' if u < 2 and v < .55 else 's' if v > .6 - .1 * k and a < w * .55 else 'u'
    return bare(px, 4)
def shard(cx, cy, ang, long_, wide, lv, seed=0, line=True):
    """a plate of dry clay: straight broken edges, one long point; its upper edge pale, its face umber"""
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); px = {}; R = math.ceil(long_) + 1
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            p, q = x * u + y * v, -x * v + y * u; k = p / long_
            if not -.5 <= k <= .5: continue
            top = wide * (.5 - .32 * (k + .5) ** 1.6 + .12 * (noise2(math.floor(k * 4), 1, seed) - .5)); low = wide * (.5 - .6 * max(0, k + .1))
            if -top <= q <= low: px[fl(cx) + x, fl(cy) + y] = 's' if (y * 1.0 + x * .5) < -wide * .16 else 'u'
    for q in [q for q in px if (q[0], q[1] + 1) not in px and (q[0] + 1, q[1]) not in px]: px[q] = 'w'
    return ink(px) if line else px
def rain(x, y, wide, high, t, seed=0, to=0., drop=0.):
    """dust that falls upward: a low torn foot on the grass, over it short dashes that rise side by side, fewer the higher, each pale at its head"""
    px = dict(surf(x - wide - 2, x + wide + 2, y, 4.5, t, seed, 1 if to >= 0 else -1, ends=(5, 5)))
    for a in range(-wide, wide + 1, 2):
        for n in range(3):
            v = .45 + .4 * noise2(a, n, seed); span = high * (.55 + .5 * noise2(a, n, seed + 7)); u = (t * v + span * noise2(a, n, seed + 2) * 2) % (span * 1.5)
            if u > span or noise2(a, n, seed + 5) > .98 - .3 * abs(a) / wide or n and drop > .3: continue
            k = u / high; l = fl(8.5 - 5 * k); b = u * (1 - drop); X = fl(x + a + to * max(0, b / high) ** 1.6); two = noise2(a, n, seed + 9) > .45 and k < .75
            for i in range(l):
                if b - i > 0: px[X, fl(y - b + i)] = 's' if i < l * .6 else 'u'; two and 0 < i < l - 2 and px.update({(X + 1, fl(y - b + i)): 'u' if i > 2 else 's'})
    return px
class Shed(Mane):
    """his mane as it is; what it let lie and creep on the grass is gone: there the aura is"""
    def creep(s, *a): pass
    def draw(s, sc, t):
        n = START.get('n')
        if n and not s.me.calm and t > n - 80: s.me.i = START.get('i', 0) - (n - s.c.t)      # while he moves his breath is set so that the clip ends on the one it began with
        s.lies = -1.; super().draw(sc, t)
    def plume(s, sc, t, n):
        """what the wind takes off neck and shoulders: thin rags that go up, pale above, gone before they are past the hips"""
        me = s.me; side = me.dir in ('left', 'right'); f = me.f if side else 0; px = {}
        for j in range(n):
            nx, _, nu = me.at('nape'); T = s.chain('pq'[j], (nx + (3 - 7 * j) * f + (0 if side else 8 * j - 4), nu + 4 - 3 * j), [(3, 3), (3, 4), (4, 4), (4, 3), (5, 2)][:5 - j], [(6, 2), (7, 2), (7, 2), (7, 1), (6, 1)][:5 - j]); C = gait.crv([(x, u) for x, u in T]); m = len(C)
            for i, (x, u, *_) in enumerate(C):
                q = i / m; thick = 1 + (q < .7) + (n == 2 and .1 < q < .5)
                if q > s.full + .1 or soft((i - t * .8) / 1.4, j * 9, 8) < .22 + .42 * q: continue
                Y = -fl(u + math.sin(i * .3 - t * .2 + j * 2) * 1.5 * q)
                for b in range(thick): px[fl(x), Y + b] = 's' if b == 0 else 'u'
                if s.L == 3 and (i - t // 2 + j * 9) % 15 < 2: px[fl(x), Y] = 'o'
        sc.put(Cell(bare(px, 4), True), 0, me.y + .6, lift=.6, shadow=False)
    def threads(s, sc, t, *a): s.plume(sc, t, 1)
    def veil(s, sc, t, *a): s.plume(sc, t, 2)
class Aura:
    """on(foe): is he touched by it; full: 1 it is there, 0 it is spent and grows again; way: +-1 the side it lies to"""
    def __init__(s, c, me): s.c, s.me, s.L = c, me, me.level; s.full = 1.; s.grow = .05; s.t0 = 0; s.lead = s.side = 0.; s.fire = None; s.k = 0; s.set(); c.each.append(s.tick)
    def set(s): pass
    def tick(s, sc, t):
        me = s.me; s.k = me.mane.clock; s.full = min(1., s.full + s.grow); e = .13 if abs(me.vx) + abs(me.vy) > .2 else .28; s.lead += (me.vx - s.lead) * e; s.side += (me.vy - s.side) * e
        if t > START.get('n', 9999) - 16: s.full = min(1., s.full + .07)
        if t > START.get('n', 9999) - 9: s.lead *= .5; s.side *= .5
        if not me.hidden: s.draw(sc, t)
    def spend(s): s.full = 0.
    def paint(s, g, t):                             # lit: it burns where it lay, torn, and dies
        if s.fire is None: return g
        a = t - s.fire; return {(x, y): 'WsoorrW'[min(5, int(a * .32 + 2.2 * noise2(x // 2, y + a, 3)))] for x, y in g if noise2(x // 2, y // 2 + a, 6) > (a - 9) / 9}
class Boots(Aura):
    """a cake of clay on shin and paw; each step breaks one off: it lies there, and who treads on it wears it"""
    HIGH = (11, 13, 15); WIDE = (6.5, 7.5, 9)
    HORNS = {1: ((6, -8, -52, 9, 4.4), (6.5, -3, -24, 6, 3.6)), 2: ((6, -10, -58, 11, 4.8), (7, -4, -30, 8, 4), (-6, -7, -128, 7, 3.6)), 3: ((6, -13, -62, 13, 5.4), (8, -7, -40, 10, 4.6), (7.5, -2, -14, 7, 3.8), (-7, -9, -128, 9, 4))}
    def set(s):
        me = s.me; s.lie = []; s.kicks = 0
        for part, legs in (('tail', LEGS[:2]), ('body', ('hnear',)), ('arm', ('near',))): me.part(part, lambda px, q, p, legs=legs: q.side and [s.leg(px, n) for n in legs])
        me.part('back', lambda px, q, p: q.side or [s.leg(px, n) for n in ('hnear', 'hfar')]); me.part('wing', lambda px, q, p: q.side or [s.leg(px, n) for n in ('near', 'far')]); s.step = me.step; me.step = s.trod
    def leg(s, px, n):
        hind, dark = n[0] == 'h', n[-3:] == 'far'
        if hind and s.L == 1: return
        x, y = s.me.spot(n); side = s.me.dir in ('left', 'right'); t = s.k + 37 * LEGS.index(n); m = .66 if hind else 1; c_ = (t % 110) / 110 if s.me.calm else .5; grown = s.full * min(1, .5 + c_ * 4)
        X, Y, h, w = fl(x), fl(y), s.HIGH[s.L - 1] * m, s.WIDE[s.L - 1] * (.8 if hind else 1)
        for (a, b), v in list(px.items()):          # the crust: his own leg, its red gone under dry plates; claws and black lines stay
            u = Y - b; d = a - X
            if v not in 'rw' or not 2 < u < h - 2.5 * noise2(a // 2, 1, 7) or abs(d) > w or s.full < .4: continue
            c = 'u' if v == 'r' else 'w'; plate = (d + 2 * (u // 4) + 20) % 5
            px[a, b] = c if dark else 'k' if s.L > 1 and plate == 0 and v == 'r' and u % 4 else 's' if v == 'r' and (plate < 3 or u > h - 4) else c
            if s.L == 3 and px[a, b] == 'k': px[a, b] = 'o' if noise2(u // 2, t // 9, 3) > .3 else 's'
        for i, (dx, dy, ang, l, q) in enumerate(s.HORNS[s.L]):          # and stands off it in shards; one breaks off and drops
            if hind and (i or s.L < 3) or n == 'near' and i == 1 and s.L < 3 or grown < .4: continue
            o = max(0, c_ - .86) * 70 * (i == 0); g = shard(x + dx * m + (o * .5 if dx > 0 else -o * .5), y + dy * m + o * .9, ang + o * 6, l * (.8 if hind else 1) * min(1, grown), q, s.L, i)
            red.lay(px, g)
    def trod(s, x, y, size=1.):
        s.step(x, y, size); s.lie.append([x, y, s.c.t, random.randrange(99), 0]); s.lie = s.lie[(-16, -20, -44)[s.L - 1]:]
    def touch(s, f):
        for q in s.lie:
            if 6 < s.c.t - q[2] < 110 and abs(f.x - q[0]) < 7 and abs(f.y - q[1]) < 6 and f.lift < 2: q[4] = q[4] or s.c.t; return q[3], q[2]
        return None
    def draw(s, sc, t):
        s.lie = [q for q in s.lie if t - q[2] < 130 and t < START.get('n', 9999) - 14 + q[3] % 11]
        for x, y, t0, seed, hit in s.lie:
            a = t - t0; g = {}
            for i in range((3, 3, 4)[s.L - 1]):
                if a > 90 + 9 * i: continue
                g.update(shard((-6, 5, 0, -1, 9)[i] + 2 * noise2(i, 1, seed), (1, 2, -2, 4, -1)[i], (-14, 24, -58, 8, -40)[i] + 20 * noise2(i, 2, seed), (9, 8, 7, 6, 6)[i] + 2 * noise2(i, 3, seed), (4.6, 4, 4.4, 3.4, 3.4)[i], s.L, seed + i, i < 1))
            sc.flat(Cell({(p, q + 1): 'g' for p, q in g}), x, y); s.L == 3 and a < 60 and g.update({q: 'o' for q, v in g.items() if v == 'u' and noise2(q[0] // 2, q[1], seed + a // 7) > .6}); sc.flat(Cell(g, True), x, y)
            if a < 26: view(sc, curtain(x, y, 5, 9, t, seed, to=-2, thin=.012 * a), y + 1)
class Tide(Aura):
    """blown sand round his paws, a hand high: it lies to his lee where he stands, runs ahead of him where he walks, and who stands in it is dusted"""
    BANDS = {1: ((-6, -31, 5, 5.5), (3, -33, 13, 7)), 2: ((-7, -30, 34, 6), (-3, -36, -8, 6), (2, -32, 35, 8), (6, -22, 25, 5)), 3: ((-9, -34, 42, 7), (-5, -44, -12, 7), (-3, 14, 49, 7), (2, -40, 47, 10), (7, -28, 38, 6))}
    REACH = (30, 32, 44)
    def set(s): s.run = 0.; s.out = 0.; s.wave = 0.
    def touch(s, f): r = s.REACH[s.L - 1] * s.full + s.out; return s.full > .5 and abs(f.x - s.me.x - s.lead * 5) < r + 3 and abs(f.y - s.me.y - 1) < 9 + s.out * .25 and f.lift < 3
    def draw(s, sc, t):
        me = s.me; f = me.f; side = me.dir in ('left', 'right'); s.run = (s.run + abs(s.lead) * .5) * (1 if me.mane.lives or s.c.t < START.get('n', 0) - 12 else .4); s.wave *= .9; high = 1 + s.wave; s.run = 0 if s.full < .3 else s.run * .84 if t > START.get('n', 9999) - 30 else s.run
        for i, (dy, a, b, h) in enumerate(s.BANDS[s.L]):
            a, b = (a, b) if side else (a * .8, b * .8 if s.L > 1 else 24); a, b = a - s.out * (a < -10), b + s.out * (b > 10); m = s.lead * (5 if s.L > 1 else -4); a, b = (a, b) if f > 0 else (-b, -a); y = me.y + dy * (1 + s.out / 40) + s.side * 3 + 1
            g = surf(me.x + a * s.full + m, me.x + b * s.full + m, y, h * s.full * high, s.k, i + 1, f, (0, 0, .42)[s.L - 1], (12, 5) if f > 0 else (5, 12), s.run * (i + 3) / 4)
            sc.flat(Cell(streaks(g, i)), 0, 0); view(sc, s.paint(g, t), y); s.fire is not None and s.goes_up(sc, t, a, b, y, i)
    def goes_up(s, sc, t, a, b, y, i):              # five fires of unequal height on a band, the tall ones outside him; each its own time
        q = t - s.fire
        for j in range(4):
            k = (j + .5 + .5 * noise2(i, j, 4)) / 4.4; x = s.me.x + lerp(a, b, k) * 1.05; w = q - abs(x - s.me.x) / 11
            if not 0 < w < 15 or abs(x - s.me.x) < 13 and y > s.me.y: continue
            h = ((9, 14, 19)[s.L - 1] + 9 * noise2(j, i, 6)) * math.sin(min(1, w / 5) * math.pi / 2) * (1 - max(0, w - 6) / 9) * (.75 if abs(x - s.me.x) < 20 else 1.15); r = 4 + round(5 * noise2(i, j, 5))
            view(sc, {(fl(x) + X, fl(y) + Y): v for (X, Y), v in bare(tongues(-r, r + 1, max(2, h), t, i * 5 + j, hot='Wsor' if w < 6 else 'sorr', gap=5)).items()}, y + .2)
class Lifted(Aura):
    """the ground lets go: curtains of dust climb off the grass before him and at his flank, into the mane from below; grit hangs; at 3 the turf itself. a run drops it all"""
    ROOTS = {1: ((31, -4, 4, 31, -6), (8, 8, 9, 9, 2)), 2: ((34, -6, 6, 45, -8), (24, 9, 13, 14, -2), (-20, 9, 5, 24, 5), (-41, -4, 3, 13, 3)), 3: ((38, -8, 8, 58, -9), (50, 4, 4, 22, -3), (9, 11, 15, 12, 2), (-30, 8, 5, 36, 6), (-47, -6, 10, 17, 4))}
    GRIT = (4, 10, 13)
    def set(s): s.up = 1.; s.P = [list(p) for p in START.get('P', ())] or [[s.me.x + r[0], s.me.y + r[1]] for r in s.ROOTS[s.L]]; s.x, s.y = s.me.x, s.me.y; s.pull = 0.
    def touch(s, f): return s.up > .6 and s.full > .5 and any(abs(f.x - x) < r[2] + 6 and abs(f.y - y) < 9 for (x, y), r in zip(s.P, s.ROOTS[s.L]))
    def draw(s, sc, t):
        me = s.me; L = s.L; fast = math.hypot(me.vx, me.vy); s.up += ((0 if fast > 1.7 else 1) - s.up) * (.4 if fast > 1.7 else .17); s.pull *= .9; ENDS.update(P=s.P)
        for i, (r, p) in enumerate(zip(s.ROOTS[L], s.P)):
            e = .5 if t > START.get('n', 9999) - 14 else .3 if fast > .3 else .2; k = 1 if me.dir in ('left', 'right') else .8; p[0] += (me.x + r[0] * me.f * k - p[0]) * e; p[1] += (me.y + r[1] - p[1]) * e; high = r[3] * s.full * (1 + s.pull)
            g = rain(p[0], p[1], r[2], max(5, high), s.k, i + 1, r[4] * me.f - me.vx * 3, 1 - s.up); view(sc, s.paint(g, t), p[1] + (0 if r[1] > 0 else -3))
            foot = {(fl(p[0]) + a, fl(p[1]) + 1 + (noise2(a, i, 3) > .6)): 'g' for a in range(-r[2] - 2, r[2] + 3) if noise2(a // 2, i, 4) > .3}; sc.flat(Cell(foot), 0, 0)
        for i in range(s.GRIT[L - 1]):               # grit that hangs: broken chips over their shadows
            a, b, h = seed_(8, i, -32 - 5 * L, 34 + 5 * L), seed_(9, i, -8, 10), (seed_(11, i, 5, 22 + 5 * L) * (1 + s.pull) + 1.4 * math.sin(s.k * .06 + i * 1.7)) * s.up * s.full; x, y = me.x + a * me.f - me.vx * 5 * (1 + i % 3), me.y + b; w = (2, 3, 2, 5)[i % 4]
            q = {(X, Y): 's' if Y == 0 and X < w - 1 else 'u' for X in range(w) for Y in range(2 + (w > 3)) if not (X == w - 1 and Y == 0 or X == 0 and Y == 2 or X == 0 and Y == 0 and i % 2)}
            sc.flat(Cell({(j, 0): 'g' for j in range(w)}), x, y); sc.put(Cell(ink(q) if w > 3 else q, True), x, y, lift=h, shadow=False)
        if L > 1:                                   # the turf itself: sods torn off, grass above, earth and roots below; they fall when he runs
            if s.up < .3: s.x = me.x                # they have fallen: where he stops others come up
            s.x += (me.x - s.x) * .12; s.y += (me.y - s.y) * .12
            for i, (a, b, w, h) in enumerate(((-38, 4, 7, 11), (-9, 12, 4, 4), (27, 10, 8, 8), (44, -3, 5, 23), (-24, -9, 3, 27)) if L == 3 else ((40, 7, 6, 9),)): sod(sc, s.x + a, s.y + b, w, (h + 1.2 * math.sin(s.k * .07 + i * 2)) * s.up, (-.28, .3, -.2, .34, -.3)[i], i)
def sod(sc, x, y, w, high, tilt, i=0):
    """a slab broken off aslant: flat, one end thick, its lower edge snapped, blades of grass on it; the hole it left under it"""
    q = {}; hole = {}
    for X in range(-w, w + 1):
        z = math.floor(X * tilt + .5); thick = 1 + round(1.6 * (.5 + .5 * X / w * (1 if i % 2 else -1)) + 1.7 * noise2(X // 2, i, 3))
        for Y in range(thick + 2): q[X, z + Y] = 'l' if Y < 1 else 'g' if Y < 2 else 'u' if X < 1 + Y else 'w'
        if noise2(X, i, 8) > .55: q[X, z - 1] = 'g'
        if abs(X) < w - 1: hole[X, fl(X * tilt * .3)] = 'w'; hole[X, fl(X * tilt * .3) + 1] = 'u' if noise2(X // 2, i, 2) > .5 else 'w'
    sc.flat(Cell(hole, True), x, y)
    if high > .8: sc.flat(Cell({(X, Y + 1): 'g' for X in range(-w, w + 1) for Y in (0, 1)}), x, y); sc.put(Cell(ink(q), True), x, y, lift=high, shadow=False)
AURA = dict(a=Boots, b=Tide, c=Lifted)
def burnt(c, x, y, rx, ry=None, life=90, old=dust_air.burnt):
    """soot as the kit lays it, but the grass has it back before the clip begins again"""
    u = getattr(c, 'until', 0); n = START.get('n'); old(c, x, y, rx, ry, min(life, 32) if n is None else max(4, min(life, 32, n - c.t - 1))); c.until = max(u, c.t + min(life, 32))
dust_air.burnt = burnt
