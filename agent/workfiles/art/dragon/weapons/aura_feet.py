"""aura_feet: the dust round his feet, chapter 1, dry and pale: sand on the lit side, umber under it, dark only at the foot, grass between.
Boots: cuffs of dry clay cracked open round his shins, and the cast of his foot where he trod; Tide: blown sand, a hand high, that runs round his paws; Lifted: the ground goes up in torn curtains toward his mane"""
import arena, dust_air; arena.Each.blue = None      # his dust stays earth and sand; only its fire is blue, letter by letter
from dust import *
from stage import ink
dust_air.H = 150                                    # its clouds end at the lower edge of the kit's view: this chapter's is higher
LEGS = ('hfar', 'far', 'hnear', 'near')
def fl(v): return math.floor(v + .5)
class Own(Him):
    """he keeps his red at his own fire: what dust.py asks for as black is here three frames of light on the edge that looks at it"""
    @property
    def tint(s): return None
    @tint.setter
    def tint(s, v):
        if v: s.lit_at = s.c.t
    def cell(s):
        q = super().cell(); a = s.c.t - getattr(s, 'lit_at', -9)
        if not 0 <= a < 3: return q
        f = s.f if s.dir in ('left', 'right') else 0; px = dict(q.px)
        for x, y in q.px:
            if (x + f, y) not in q.px and noise2(x, y // 2, a) > .12 * a or f == 0 and (x, y + 1) not in q.px: px[x, y] = 'yyb'[a]
        return Cell(px, True)
Him = Own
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
def surf(x0, x1, y, high, t, seed=0, way=1, hot=0., ends=(9, 9), run=.0, long_=1.):
    """blown sand from x0 to x1 over the grass line y: crests of unequal height that lean the way they run, a pale back, umber under it, a broken dark foot. in the view"""
    px = {}; n = max(1, x1 - x0)
    for x in range(fl(x0), fl(x1) + 1):
        s = (x * way - run - t * .55) / long_ + seed * 17; env = min(1, (x - x0 + 1) / ends[0], (x1 - x + 1) / ends[1]) ** .7
        crest = float(vn(s / 8.5, seed + .5, 1)); fine = float(vn(s / 2.6, seed + 3.5, 2)); h = high * env * (.12 + 1.25 * crest + .3 * (fine - .5))
        foot = y + 1.6 * (float(vn(s / 11, seed + 7.5, 3)) - .5) * 2
        for u in range(max(0, math.ceil(h))):
            k = (u + 1) / max(1., h); q = (fl(x + way * k * k * 2.6), fl(foot - u)); body = float(vn((s + u * 1.5) / 6.5, u / 1.9 + seed * 5, 4))
            if body < .37 - .1 * k + .12 * (long_ - 1) or long_ > 1 and float(vn(x * way / 5.2 - t * .1, u / 1.6 + seed * 11, 9)) < .5 * (long_ - 1) or float(vn((s - u) / 13, u / 2.2 + seed * 3, 6)) < .3: continue
            px[q] = 's' if u + 1 >= h and fine > .36 or k > .42 and float(vn(s / 5.2, u / 1.7 + seed * 7, 8)) > .56 else 'w' if u == 0 or body < .5 - .16 * k else 'u'
            if hot and k > .7 and float(vn(s / 4.4, t * .06 + seed, 5)) > 1 - hot: px[q] = 'o'
    return bare(px, 5)
def streaks(px, seed=0): return {(x, y + 1): 'g' for x, y in px if (x, y + 1) not in px and (x, y + 2) not in px and noise2(x // 3, y, seed) > .3}
def curtain(x, y, wide, high, t, seed=0, to=0., thin=0., drop=0.):
    """dust going up: wide on the grass, torn into strands that rise and part, bent by `to` px toward him at its top. drop: how far it has fallen back"""
    px = {}
    for u in range(max(0, round(high * (1 - drop)))):
        k = u / high; w = wide * (.42 * (1 - k ** 4) + .58 * (1 - k) ** 2.2) + 1.2; cx = x + to * k ** 1.7 + 1.1 * math.sin(u * .22 - t * .09 + seed)
        for a in range(-math.ceil(w), math.ceil(w) + 1):
            if abs(a) > w * (.72 + .5 * noise2(a, u // 3, seed)): continue
            v = float(vn(a / 1.35 + seed * 9, (u - t * .55) / 11 + seed, 2)); rag = float(vn(a / 3. + 30, (u - t * .4) / 4. + seed * 3, 5))
            if v < .34 + .16 * k + thin or rag < .16 + .1 * k: continue
            px[fl(cx + a), fl(y - u)] = 'w' if u < 2 or v < .53 + .16 * k else 'u'
    return {q: 's' if v == 'u' and (q[0], q[1] - 1) not in px and noise2(q[0], q[1] // 2, seed) > .45 else v for q, v in bare(px, 4).items()}
def pillar(x, y, wide, high, t, seed=0, thin=0.):
    """ground let go: thin torn sheets of dry grit, each a few straight streaks, sand on the lit side, wide gaps between; the higher the thinner; over them grains that hang and drift, small stones, blades of grass"""
    px = {}; W_ = wide * 1.3; n = max(2, round(W_ * 2 / 7.5)); lead = int(noise2(seed, 1, 21) * n)
    for j in range(n):
        a = -W_ + (j + .5) * 2 * W_ / n + 2 * (noise2(j, seed, 22) - .5); top = high * (1 if j == lead else .5 + .32 * noise2(j, seed, 23)); step = 19; span = step * max(1, math.ceil(top / step)); v = .8 + .35 * noise2(j, seed, 24)
        for m in range(span // step):
            run = t * v + m * step + step * noise2(j, seed, 25); u = run % span; lap = int(run // span); k = u / max(1, top); z = j * 7 + m + lap * 31
            if k > 1 or noise2(z, 3, seed) < .3 * k * k + thin * 1.5: continue
            wd = max(1, fl((7.5 - 5.5 * k) * (.75 + .5 * noise2(z, 4, seed)))); long_ = lerp(12, 5, k); X = fl(x + a * (1 + .2 * k) - wd / 2); peak = noise2(z, 5, seed) * wd
            for q in range(wd):                     # a sheet: straight threads side by side, torn off at unlike heights, some missing
                if wd > 2 and noise2(q, z, seed + 1) < .2: continue
                e = abs(q - peak) / wd; hi = u + long_ * (1.1 - 1.3 * e) * (.5 + .7 * noise2(q, z, seed + 4)); lo = u - long_ * (.35 + .9 * noise2(q, z, seed + 3)); cut = lo + (hi - lo) * noise2(q, z, seed + 5)
                for U in range(max(0, fl(lo)), fl(hi)):
                    if wd > 2 and abs(U - cut) < 1.2: continue
                    px[X + q, fl(y) - U] = 's' if q == 0 and (wd > 1 or k < .8) or q < wd * .5 and U >= hi - 3 else 'w' if q > wd * .7 and U < u and wd > 2 else 'u'
    for i in range(3 + int(high) // 7):             # grains: they hang over it and drift
        k = .45 + .75 * noise2(i, seed, 31); X = x + (W_ + 5) * 2 * (noise2(i, seed, 32) - .5) + 2.4 * math.sin(t * .05 + i * 2.1); Y = y - high * k - 2 * math.sin(t * .06 + i)
        if noise2(i, seed, 33) > thin * 2.4: px[fl(X), fl(Y)] = 's' if i % 3 else 'u'; i % 4 == 0 and px.update({(fl(X) + 1, fl(Y)): 'u'})
    for i in range(2 + (high > 40)):                # stones, three px and a shadow side
        X = fl(x + W_ * 1.5 * (noise2(i, seed, 41) - .5) * 2); Y = fl(y - high * (.25 + .55 * noise2(i, seed, 42)) + 1.6 * math.sin(t * .07 + i * 2)); px.update({(X, Y): 's', (X + 1, Y): 'u', (X, Y + 1): 'u', (X + 1, Y + 1): 'w', **({(X + 2, Y): 'u', (X + 2, Y + 1): 'w'} if i % 2 else {})})
    for i in range(3 + (high > 40)):                # blades torn out: they turn over slowly
        X = x + W_ * 1.3 * (noise2(i, seed, 51) - .5) * 2; Y = y - high * (.15 + .75 * noise2(i, seed, 52)); g = t * .08 * (1 if i % 2 else -1) + i * 1.9
        for r in range(-2, 3): px[fl(X + r * math.cos(g)), fl(Y + r * math.sin(g))] = 'g'
    return px
def cracked(sc, x, y, w, seed=0, k=1.):
    """where the ground let go: the grass is cracked open, a thin jagged gap with side cracks, its edge stands up in blades. k: how far it is open"""
    px = {}; up = {}; w = max(1, fl(w * k))
    for X in range(-w, w + 1):
        Y = fl(2.6 * (float(vn(X / 3.1, seed + .5, 6)) - .5) * 2)
        if noise2(X, seed, 61) > .1 + .5 * max(0, abs(X) / w - .7): px[X, Y] = 'w'; abs(X) < w * .5 and noise2(X // 2, seed, 62) > .5 and px.update({(X, Y + 1): 'w'})
        if (X + seed) % 7 == 0 and abs(X) < w * .8:                     # a side crack
            f = 1 if noise2(X, seed, 63) > .5 else -1; px.update({(X + r * (1 if X > 0 else -1), Y + f * ((r + 1) // 2)): 'w' for r in range(1, 2 + fl(4 * noise2(X, seed, 64)))})
        if noise2(X, seed, 65) > .55: up.update({(X + (r > 1) * (1 if X > 0 else -1), Y - 1 - r): 'g' for r in range(1 + fl(2.4 * noise2(X, seed, 66)))})
    sc.flat(Cell({**{(X, Y + 1): 'g' for X, Y in px}, **px, **{q: v for q, v in up.items() if q not in px}}, True), x, y)
def print_(size, seed, way=1, flip=1.):
    """the cast of his foot in dry clay: flat and broad, a heel and three toes with the notch of a claw between them, cracked through so that grass is seen, one toe often gone. flip: 1 it lies, less: seen on its edge as it turns over"""
    claw = set(); k = (.6, .8, 1., 1.2)[size]; turn = .8 * (noise2(seed, 1, 5) - .5); gone = int(noise2(seed, 2, 5) * 4); px = {}; e = 2.1 / max(.25, abs(flip)); ca, sa = math.cos(turn), math.sin(turn); R = math.ceil(14 * k)
    P = [(-7 * k, -3 * k), (-5 * k, 4.4 * k), (.5 * k, .5 * k), (6 * k, -5 * k), (7.5 * k, 0), (6 * k, 5 * k)]; P = [(x + 2.4 * k * (noise2(i, 1, seed) - .5), y + 2.4 * k * (noise2(i, 2, seed) - .5)) for i, (x, y) in enumerate(P)]
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            a, b = x * way, y * e; a, b = a * ca + b * sa, b * ca - a * sa; rough = 3.4 * k * (noise2(x // 2, y, seed) - .5); on = math.hypot((a + 3.5 * k) / 7.5, b / 7.2) < k + rough * .11
            for i, g in enumerate((-.6, .02, .58)):
                l = (10, 12, 9.5)[i] * k * (.4 if i == gone else 1); c, d = a * math.cos(g) + b * math.sin(g), b * math.cos(g) - a * math.sin(g); on |= -1 < c < l + rough and abs(d) < 2.7 * k * (1.12 - .4 * c / l); i != gone and l + 1.6 < c < l + 1.6 + 2.6 * k and abs(d) < .9 and claw.add((x, y))
            if on: D = sorted((math.hypot(a - p, b - q), n) for n, (p, q) in enumerate(P)); px[x, y] = D[0][1]
    out = {q: 'w' for q in claw}                    # the claws' own marks, before the toes. a flat thing has no lit top and no belly: whole plates pale, one or two darker, a thin lip only where they end
    for (x, y), n in px.items():
        r, low = px.get((x + 1, y)), px.get((x, y + 1))
        if r is not None and r != n or low is not None and low != n:
            if noise2(x // 2, y, seed + 2) > .55: out[x, y] = 'w'
            continue
        out[x, y] = 'u' if low is None and noise2(x // 2, n, seed) > .25 or n in (seed % 6, seed // 6 % 6) else 's'
    return out
def flung(seed, a, way=1, size=2):                  # the cast in the air: it turns over and over, its underside dark, whole face, edge, whole face
    k = math.cos(a); return print_(size, seed, way, max(.42, k) * 1.4) if k > 0 else {q: 'u' if v == 's' else 'w' for q, v in print_(size, seed, way, max(.42, -k) * 1.6).items()}
def rain(x, y, wide, high, t, seed=0, to=0., drop=0.):
    """dust that falls upward: a low torn foot on the grass, over it short dashes that rise side by side, fewer the higher, each pale at its head"""
    px = dict(surf(x - wide - 2, x + wide + 2, y, 4.5, t, seed, 1 if to >= 0 else -1, ends=(5, 5)))
    for a in range(-wide, wide + 1, 2):
        for n in range(3):
            v = .45 + .4 * noise2(a, n, seed); span = high * (.55 + .5 * noise2(a, n, seed + 7)); u = (t * v + span * noise2(a, n, seed + 2) * 2) % (span * 1.5)
            if u > span or noise2(a, n, seed + 5) > .98 - .3 * abs(a) / wide or n and drop > .3: continue
            k = u / high; l = fl(8.5 - 5 * k); b = u * (1 - drop); X = fl(x + a + to * max(0, b / high) ** 1.6); two = noise2(a, n, seed + 9) > .45 and k < .75
            for i in range(l):
                if b - i > 0: px[X, fl(y - b + i)] = 's' if i < l * (.2 + .5 * (noise2(a // 4, n, seed + 4) > .5)) else 'u'; two and 0 < i < l - 1 and px.update({(X + 1, fl(y - b + i)): 'w' if i > 2 else 'u'})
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
        me = s.me; side = me.dir in ('left', 'right'); f = me.f; px = {}
        if not side: return                     # over a head without horns it would be one
        for j in range(n):
            nx, _, nu = me.at('nape'); T = s.chain('pq'[j], (nx - (7 + 6 * j) * f, nu - 5 - 4 * j), [(3, 3), (3, 4), (4, 4), (4, 3), (5, 2)][:5 - j], [(6, 2), (7, 2), (7, 2), (7, 1), (6, 1)][:5 - j]); C = gait.crv([(x, u) for x, u in T]); m = len(C)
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
        a = t - s.fire; return {(x, y): 'WybbnnW'[min(5, int(a * .32 + 2.2 * noise2(x // 2, y + a, 3)))] for x, y in g if noise2(x // 2, y // 2 + a, 6) > (a - 9) / 9}
class Boots(Aura):
    """a cuff of clay on each shin; each step leaves the cast of his foot: it lies there, and who treads on it wears it"""
    HIGH = (11, 13, 15)
    def set(s):
        me = s.me; s.lie = []; s.kicks = 0
        for part, legs in (('tail', LEGS[:2]), ('body', ('hnear',)), ('arm', ('near',))): me.part(part, lambda px, q, p, legs=legs: q.side and [s.leg(px, n) for n in legs])
        me.part('back', lambda px, q, p: q.side or [s.leg(px, n) for n in ('hnear', 'hfar')]); me.part('wing', lambda px, q, p: q.side or [s.leg(px, n) for n in ('near', 'far')]); s.step = me.step; me.step = s.trod
    def leg(s, px, n):
        hind, dark = n[0] == 'h', n[-3:] == 'far'
        if hind and s.L == 1: return
        x, y = s.me.posed.spot(n); side = s.me.dir in ('left', 'right'); t = s.k + 37 * LEGS.index(n); m = .66 if hind else 1; c_ = (t % 110) / 110 if s.me.calm else .5; grown = s.full * min(1, .5 + c_ * 4)
        X, Y, top = fl(x), fl(y), s.HIGH[s.L - 1] * m * min(1, grown); q = LEGS.index(n) * 7; g = {}; flare = (4, 4.4, 5)[s.L - 1]; lit = s.me.f if side else 1; out_ = lit * (-1 if hind else 1) if side else (1 if x > s.me.x else -1); row = (6, 5, 5)[s.L - 1] - hind
        if s.full < .4: return
        for d in range(-11, 12):                    # a cuff of clay he has cracked open: its shards lean out from the shin, course over course, on the side away from him; paw and claws stay free, over it the leg is his own red
            for u in range(3, math.ceil(top) + 3):
                w_ = 2.7 + ((u - 3) % row + 1) / row * (flare if d * out_ > 0 else 1.6); z = (d / w_ + 1) * (1.5 if s.L > 1 else 1.) + .25; j = math.floor(z); high = top * (.7 + .4 * noise2(j, q, 4)) + 3.4 - 3 * abs(z % 1 - .5)
                if abs(d) > w_ or u > high: continue
                crack = u > 4 and math.floor((d + 1) / w_ * (1.5 if s.L > 1 else 1.) + (1.5 if s.L > 1 else 1.) + .25) != j and abs(d + 1) <= w_
                g[X + d, Y - u] = ('o' if s.L == 3 and noise2(u // 2, t // 9, q) > .3 else 'w') if crack else ('u' if u > high - 1 else 'w') if dark else 's' if u > high - 1 or d * lit <= 1 - w_ else 'w' if (u - 3) % row == 0 or d * lit > w_ - 1.4 else 'u'
        red.lay(px, ink(g))
    def trod(s, x, y, size=1.):
        s.step(x, y, size); s.leaves(x, y)
    def leaves(s, x, y):                            # none on top of another: grass stays between them
        if not any(abs(x - q[0]) < 24 and abs(y - q[1]) < 8 and s.c.t - q[2] < 80 for q in s.lie): s.lie.append([x, y, s.c.t, random.randrange(99), 0]); s.lie = s.lie[(-10, -12, -22)[s.L - 1]:]
    def touch(s, f):
        for q in s.lie:
            if 6 < s.c.t - q[2] < 110 and abs(f.x - q[0]) < 7 and abs(f.y - q[1]) < 6 and f.lift < 2: q[4] = q[4] or s.c.t; return q[3], q[2]
        return None
    def draw(s, sc, t):
        s.lie = [q for q in s.lie if t - q[2] < 130 and t < START.get('n', 9999) - 14 + q[3] % 11]
        for x, y, t0, seed, hit in s.lie:
            a = t - t0; g = {q: v for q, v in print_((2, 1, 3, 2, 0, 1, 3)[seed % 7], seed, 1 if seed % 5 < 3 else -1).items() if noise2(q[0] // 2, q[1], seed + 1) > (a - 95) / 30}
            sc.flat(Cell({(p, q + 1): 'g' for p, q in g if (p, q + 1) not in g and noise2(p // 2, q, seed) > .5}), x, y); s.L == 3 and a < 60 and g.update({q: 'o' for q, v in g.items() if v == 'w' and noise2(q[0] // 2, q[1], seed + a // 7) > .45}); sc.flat(Cell(g, True), x, y)
            view(sc, {(fl(x) + p, fl(y) + q - u): 'g' for p, q in g if (p, q + 1) not in g and noise2(p, seed, 8) > .66 for u in range(-1, 1 + (p % 2))}, y + 1)      # it is half sunk: blades stand up before its lower edge
            if a < 14: view(sc, curtain(x, y, 4, 6, t, seed, to=-2, thin=.025 * a), y + 1)
class Tide(Aura):
    """blown sand round his paws, a hand high: it lies to his lee where he stands, runs ahead of him where he walks, and who stands in it is dusted"""
    BANDS = {1: ((-6, -31, 5, 5.5), (3, -33, 13, 7)), 2: ((-7, -30, 34, 6), (-3, -36, -8, 6), (2, -32, 35, 8), (6, -22, 25, 5)), 3: ((-9, -34, 42, 7), (-5, -44, -12, 7), (-3, 14, 49, 7), (2, -40, 47, 10), (7, -28, 38, 6))}
    REACH = (30, 32, 44)
    def set(s): s.run = 0.; s.out = 0.; s.wave = 0.
    def touch(s, f): r = s.REACH[s.L - 1] * s.full + s.out; return s.full > .5 and abs(f.x - s.me.x - s.lead * 5) < r + 3 and abs(f.y - s.me.y - 1) < 9 + s.out * .25 and f.lift < 3
    def draw(s, sc, t):
        me = s.me; f = me.f; side = me.dir in ('left', 'right'); s.run = (s.run + abs(s.lead) * .5) * (1 if me.mane.lives or s.c.t < START.get('n', 0) - 12 else .4); s.wave *= .9; high = 1 + s.wave; s.run = 0 if s.full < .3 else s.run * .84 if t > START.get('n', 9999) - 30 else s.run
        for i, (dy, a, b, h) in enumerate(s.BANDS[s.L]):
            far = min(1, s.out / 16) * (s.fire is None); h *= 1 - far * (1 if i in ((), (1,), (1, 2))[s.L - 1] else .42 if dy > 0 else .15)       # sent out it lies low, in few long runs with grass between: what hangs over it stays whole
            if h < 1: continue
            a, b = (a, b) if side else (a * .8, b * .8 if s.L > 1 else 24); a, b = a - s.out * (a < -10), b + s.out * (b > 10); m = s.lead * (5 if s.L > 1 else -4); a, b = (a, b) if f > 0 else (-b, -a); y = me.y + dy * (1 + s.out / 40) + s.side * 3 + 1
            g = surf(me.x + a * s.full + m, me.x + b * s.full + m, y, h * s.full * high, s.k, i + 1, f, (0, 0, .42)[s.L - 1], (12, 5) if f > 0 else (5, 12), s.run * (i + 3) / 4, 1 + .7 * far)
            sc.flat(Cell(streaks(g, i)), 0, 0); view(sc, s.paint(g, t), y); s.fire is not None and s.goes_up(sc, t, a, b, y, i)
    def goes_up(s, sc, t, a, b, y, i):              # five fires of unequal height on a band, the tall ones outside him; each its own time
        q = t - s.fire
        for j in range(4):
            k = (j + .5 + .5 * noise2(i, j, 4)) / 4.4; x = s.me.x + lerp(a, b, k) * 1.05; w = q - abs(x - s.me.x) / 11
            if not 0 < w < 15 or abs(x - s.me.x) < 13 and y > s.me.y: continue
            h = ((9, 14, 19)[s.L - 1] + 9 * noise2(j, i, 6)) * math.sin(min(1, w / 5) * math.pi / 2) * (1 - max(0, w - 6) / 9) * (.75 if abs(x - s.me.x) < 20 else 1.15); r = 4 + round(5 * noise2(i, j, 5))
            view(sc, {(fl(x) + X, fl(y) + Y - abs(X) // 2): v for (X, Y), v in bare(tongues(-r, r + 1, max(2, h), t, i * 5 + j, hot='Wybn' if w < 6 else 'ybnn', gap=5)).items()}, y + .2)
class Lifted(Aura):
    """the ground lets go: curtains of dust climb off the grass before him and at his flank, into the mane from below; grit hangs; at 3 the turf itself. a run drops it all"""
    ROOTS = {1: ((31, -4, 4, 31, -6), (8, 8, 9, 9, 2)), 2: ((34, -6, 6, 45, -8), (24, 9, 13, 14, -2), (-20, 9, 5, 24, 5), (-41, -4, 3, 13, 3)), 3: ((38, -8, 8, 58, -9), (50, 4, 4, 22, -3), (9, 11, 15, 12, 2), (-30, 8, 5, 36, 6), (-47, -6, 10, 17, 4))}
    GRIT = (4, 10, 13)
    def paint(s, g, t):                             # its grit glows as it burns: gold, orange, gone; no red
        if s.fire is None: return g
        a = t - s.fire; return {(x, y): 'Wyyyybb'[min(6, int(a * .36 + 2 * noise2(x // 2, y + a, 3)))] for x, y in g if noise2(x // 2, y // 2 + a, 6) > (a - 9) / 9}
    def set(s): s.up = 1.; s.P = [list(p) for p in START.get('P', ())] or [[s.me.x + r[0], s.me.y + r[1]] for r in s.ROOTS[s.L]]; s.x, s.y = s.me.x, s.me.y; s.pull = 0.; s.stands = []; s.lull = -99
    def touch(s, f):
        for q in s.stands:
            if abs(f.x - q['x']) < 11 and abs(f.y - q['y']) < 15: return q['t']
        return s.up > .6 and s.full > .5 and any(abs(f.x - x) < r[2] + 6 and abs(f.y - y) < 9 for (x, y), r in zip(s.P, s.ROOTS[s.L]))
    def draw(s, sc, t):
        me = s.me; L = s.L; fast = math.hypot(me.vx, me.vy); s.up += ((0 if fast > 1.7 else 1) - s.up) * (.4 if fast > 1.7 else .17); s.pull *= .9; ENDS.update(P=s.P)
        for i, (r, p) in enumerate(zip(s.ROOTS[L], s.P)):
            e = .5 if t > START.get('n', 9999) - 14 else .3 if fast > .3 else .2; k = 1 if me.dir in ('left', 'right') else .8; p[0] += (me.x + r[0] * me.f * k - p[0]) * e; p[1] += (me.y + r[1] - p[1]) * e; high = r[3] * s.full * (1 + s.pull) * (.3 if r[0] > 20 and t - s.lull < 44 else 1)
            g = rain(p[0], p[1], r[2], max(5, high), s.k, i + 1, r[4] * me.f - me.vx * 3, 1 - s.up); view(sc, s.paint(g, t), p[1] + (0 if r[1] > 0 else -3))
            foot = {(fl(p[0]) + a, fl(p[1]) + 1 + (noise2(a, i, 3) > .6)): 'g' for a in range(-r[2] - 2, r[2] + 3) if noise2(a // 2, i, 4) > .3}; sc.flat(Cell(foot), 0, 0)
        for i in range(s.GRIT[L - 1]):               # grit that hangs: broken chips over their shadows
            a, b, h = seed_(8, i, -32 - 5 * L, 34 + 5 * L), seed_(9, i, -8, 10), (seed_(11, i, 5, 22 + 5 * L) * (1 + s.pull) + 1.4 * math.sin(s.k * .06 + i * 1.7)) * s.up * s.full; x, y = me.x + a * me.f - me.vx * 5 * (1 + i % 3), me.y + b; w = (2, 3, 2, 3)[i % 4]
            q = {(X, Y): 's' if Y == 0 and X == 0 else 'u' if Y < 2 else 'w' for X in range(w) for Y in range(2 + (w > 3)) if not (X == w - 1 and Y == 0 or X == 0 and Y == 2 or X == 0 and Y == 0 and i % 2)}
            sc.flat(Cell({(j, 0): 'g' for j in range(w)}), x, y); sc.put(Cell(ink(q) if w > 3 else q, True), x, y, lift=h, shadow=False)
        if L > 1:                                   # the turf itself: sods torn off, grass above, earth and roots below; they fall when he runs
            if s.up < .3: s.x = me.x                # they have fallen: where he stops others come up
            s.x += (me.x - s.x) * .12; s.y += (me.y - s.y) * .12
            for i, (a, b, w, h) in enumerate(((-40, 3, 9, 13), (33, 11, 11, 7), (52, -6, 6, 24)) if L == 3 else ((41, 8, 8, 8),)): sod(sc, s.x + a, s.y + b, w, (h + 1.2 * math.sin(s.k * .07 + i * 2)) * s.up, (-.16, .12, -.2)[i], i, t)
def flames(w, tilt, hot, i, t):
    """what a falling clod drags behind it: few tongues of unlike length from under its edge, round its ends and up, all leaning back one way; gold, orange outside, red only where they end"""
    T = {}; way = -1 if tilt > 0 else 1; n = 3 + (w > 9); lead = 1 + i % (n - 2)
    for j in range(n):
        u = 2 * j / (n - 1) - 1; h = (w * (1.75 if j == lead else 1.15 - .3 * abs(u)) + 3) * (.35 + .65 * hot) * (.88 + .24 * noise2(j, t // 2, i)); foot = u * tilt * w + 2 - (abs(u) < .9); W_ = w * (.3 if j == lead else .22) + 1.2
        for r in range(-1, math.ceil(h) + 1):
            k = max(0, r) / h; x = u * (w - .5) + way * k ** 1.4 * w * .62 - u * k * w * .3 + 1.5 * k * math.sin(r * .42 - t * .8 + j * 2); wd = W_ * (1 - k) ** .7 * (.85 + .3 * math.sin(r * .5 - t * 1.1 + j))
            if k > 1: continue
            for a in range(math.ceil(-wd), math.floor(wd) + 1):
                e = abs(a) / max(.7, W_); v = 3 if k > .86 else 2 if e > .62 * (1 - k * .8) or k > .62 else 1 if k > .12 or e > .3 else 0; v = max(v, 1) if abs(u) > .8 else v; p = fl(x) + a, fl(foot) - r; T[p] = min(T.get(p, 9), v)
        if (t // 2 + j) % 3: y = h + 2 + (t + j * 3) % 5; T[fl(u * w * .7 + way * w * .7), fl(foot - y)] = T[fl(u * w * .7 + way * w * .7), fl(foot - y) - 1] = 2       # a torn off lick
    return {p: 'Wsor'[v] for p, v in T.items()}
def sod(sc, x, y, w, high, tilt, i=0, t=0, hot=0):
    """turf torn off the field: wide and thin, its grass still on it, its underside broken, roots and grit hanging down; the hole it left. hot: it burns, 0..1"""
    q = {}; hole = {}; T = []
    for X in range(-w, w + 1):
        z = fl(X * tilt); k = 1 - abs(X / w) ** 1.6; thick = 1 + fl(k * w * .52 * (.6 + .4 * math.sin(X / w * 2.6 + i * 2.1)) + 2 * k * noise2(X // 2, i, 3))
        for Y in range(thick): q[X, z + Y] = 'u' if Y < thick * .55 + .4 * noise2(X // 2, Y, i) else 'w'
        for u in range(fl(.8 + 3.2 * noise2(X, i, 8) * (.5 + .5 * k))): q[X + (u > 1 and X % 3 - 1), z - 1 - u] = 'g'
        for Y in (-1, 0, 1, 2):
            if math.hypot(X / w, (Y - .5) / 2.6) < .5 + .55 * noise2(X // 2, Y, i + 20): hole[X, Y] = 'w' if Y < 1 or noise2(X // 3, Y, i) > .4 else 'u'
    for j in range(3 + w // 3):                     # roots: a torn fringe, most of them short, the longest where the earth is thickest
        X = fl(w * lerp(-.8, .8, noise2(j, i, 11))); Y = max([v for a, v in q if a == X], default=0); way = (X / w) * .4 + 1.3 * (noise2(j, i, 12) - .5)
        for u in range(1 + fl(noise2(j, i, 13) ** 2 * (1 - abs(X / w)) * (2 + w * .55))) if high > 2.5 else (): q.setdefault((X + fl(u * way + .5 * math.sin(u * 1.2 + j * 2 + t * .09)), Y + 1 + u), 'w')
    sc.flat(Cell(hole, True), x, y)
    if hot: tilt *= 1.9; q = {(X, fl(X * tilt) + Y - fl(X * tilt / 1.9)): v for (X, Y), v in q.items()}
    if hot:                                         # the clod stays what it is; its lower rim glows, its grass is gone, its ends burn
        rim = {p for p in q if (p[0], p[1] + 1) not in q}; q = {p: 's' if p in rim and noise2(p[0] // 2, t // 2, i) > .3 else 'o' if p in rim or v == 'g' and noise2(p[0], p[1] + t // 2, 4) > .4 or abs(p[0]) > w - 2 else 'w' if v in 'gn' else v for p, v in q.items()}; T = flames(w, tilt, hot, i, t)
    if high <= .8: return
    r = max(3, w - fl(high * .06)); sc.flat(Cell({(X, Y + 1): 'g' for X in range(-r, r + 1) for Y in (0, 1) if abs(X) < r - Y * 2}), x, y)
    for j in range(2 + w // 3):                     # grit that drops off it all the while
        a = (t * .9 + 9 * noise2(j, i, 14) * 3) % 14; b = high - 5 - .5 * a - .09 * a * a; X = fl(lerp(-w * .8, w * .8, noise2(j, i + int((t * .9 + 27 * noise2(j, i, 14)) // 14), 15)))
        if b > 0: sc.put(Cell({(X, 0): 's', (X, -1): 's', (X, -2): 'o', **({(X + 1, 0): 's', (X, -3): 'o'} if j % 2 else {})} if hot else {(X, 0): 'u', **({(X + 1, 0): 'w'} if j % 2 else {})}, True), x, y, lift=b, shadow=False)
    if T: sc.put(Cell(T, True), x, y - .1, lift=high, shadow=False)
    sc.put(Cell(q, True), x, y, lift=high, shadow=False)
AURA = dict(a=Boots, b=Tide, c=Lifted)
def burnt(c, x, y, rx, ry=None, life=90, old=dust_air.burnt):
    """soot as the kit lays it, but the grass has it back before the clip begins again. on the tide few patches with grass between, never a belt"""
    if isinstance(c.me.aura, Tide):
        S = c.soot = [q for q in getattr(c, 'soot', []) if c.t - q[2] < 34]
        if any(abs(x - a) < 25 and abs(y - b) < 16 for a, b, _ in S): return
        S.append((x, y, c.t)); rx = (7, 11, 5, 9)[len(S) % 4]; ry = rx * .4
    u = getattr(c, 'until', 0); n = START.get('n'); old(c, x, y, rx, ry, min(life, 32) if n is None else max(4, min(life, 32, n - c.t - 1))); c.until = max(u, c.t + min(life, 22))
dust_air.burnt = burnt
