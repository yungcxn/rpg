# limbs.py: Five Limbs, fire. the wraps on fists and shins (1 grey linen, 2 singed over coals, 3 the wraps are flame), what burns on
# which limb, his burning cloth ends, his blows' fire. limbs: fist (his near one), elbow (the far arm's), shin (near leg), heel (far leg), head
from limbs_fire import *
FIST = {1: ('.WWy.\nWyWWo\nyWWyo\nWWyuo\n.ybb.', '.yyb.\nybyyu\nbyybu\nyybuu\n.bnn.'), 2: ('.uwn.\nunwso\nwnsow\nnsonn\n.wnn.', '.wnn.\nwnnon\nnnorn\nnornn\n.nnn.'), 3: ('.sso.\nsWWWs\nsWWso\nosoor\n.orr.', '.oor.\nossso\nossor\nrorrr\n.rrw.')}
BAND = {1: ('WWy', 'yyb'), 2: ('uwn', 'wnn'), 3: ('Wso', 'sor')}; SEAM = {1: 'yb', 2: 'or', 3: 'ro'}
def wound(a, b, w, level, far, t=0):                # a limb wound with cloth from a to b: slanting turns, at 2 the gaps glow, at 3 they run
    px = {}; bone(px, a, b, w, w, BAND[level][far]); d = math.dist(a, b) or 1; u, v = (b[0] - a[0]) / d, (b[1] - a[1]) / d
    for (x, y), c in list(px.items()):
        k = (x - a[0]) * u + (y - a[1]) * v + ((x - a[0]) * -v + (y - a[1]) * u) * .8
        if math.floor(k - (t * .3 if level == 3 else 0)) % 4 == 0: px[x, y] = SEAM[level][far] if level != 2 or noise2(x + t // 9, y, 3) < .7 else 'w'
    return px
class Wraps(Gear):
    """fire: {limb: size 1..5}; hot: limbs whose wraps glow without fire; wind {limb: angle its fire is blown to}; ends: his cloth ends, a chain each"""
    REST = {2: (((-2, 3), (-4, 5), (-5, 5)), ((-1, 3), (0, 6), (1, 7)), ((-4, -1), (-7, 1), (-8, 1)), ((4, -2), (6, 0), (7, 0))), 3: (((-4, 1), (-7, -1), (-10, 1)), ((1, -4), (0, -8), (3, -11)), ((-4, -1), (-7, 0), (-11, -2)), ((3, -3), (4, -6), (7, -8)))}
    def __init__(s, level): s.level, s.t, s.fire, s.hot, s.wind, s.ends, s.grow = level, 0, {}, set(), {}, None, {}
    def lit(s, limb): return limb in s.fire or limb in s.hot
    def blaze(s, limb, at): return move(licks(s.fire[limb], s.t, s.wind.get(limb, -90), 'fist elbow shin heel head'.split().index(limb), s.level, s.grow.get(limb, 1)), *at) if limb in s.fire else {}
    def hand(s, at, ang, which, man):
        limb = 'fist' if which == 0 else ''; L = 3 if s.lit(limb) else s.level; q = {}; posed = man.p.near if which == 0 else man.p.far
        e = man.elbow[which]; d = math.dist(e, at) or 1; back = e if posed else (at[0] + (6 if which == 0 else -5), at[1] - (2 if which == 0 else 0)); far = which
        q.update(ink(wound(at, (lerp(back[0], at[0], .1), lerp(back[1], at[1], .1)), 3.4 if s.level > 1 else 3, L, far, s.t))); fist = stamp(FIST[L][far], at, ang)
        if s.level == 1: a = math.radians(ang + 180); n = (at[0] + math.cos(a) * 4, at[1] + math.sin(a) * 4 + 1); q.update(ink({(round(n[0]) - i, round(n[1]) + j): ('W' if i == 0 else 'y') if j < 4 else 'b' for j in range(1, 5) for i in (0, 1) if (i, j) != (0, 4)}))
        q.update(ink(fist))
        if which == 1 and s.lit('elbow') and posed: q.update(ink(wound((e[0] - 1, e[1]), (e[0] + 1, e[1]), 3.4, 3, 0, s.t)))
        return q
    def foot(s, at, ang, which, man):
        limb = ('shin', 'heel')[which]; L = 3 if s.lit(limb) else s.level; x, y = at; k = man.kneeat[which]; q = {}
        if man.p.feet and (y < -2.5 or man.p.roll):
            q.update(ink(wound((lerp(k[0], x, .12), lerp(k[1], y, .12)), (lerp(k[0], x, .8), lerp(k[1], y, .8)), 3.6, L, which, s.t)))
            if L == 3 and which == 1 or s.level == 3: q.update(ink(stamp('.or\nsor\nWso\nWso\nsor', at, ang)))
            else: q.update(ink(stamp('.bn\nybn\nybn\nybn\nbnn' if not which else '.nn\nbnn\nbnn\nbnn\nnnn', at, ang)))
        else:
            x, y = round(x), round(y); q = {}; T = BAND[L][which]
            q.update(ink({(x + i, y - 3 + j): (SEAM[L][which] if (i + j * 2 + (s.t // 5 if L == 3 else 0)) % 5 == 0 else T[0] if i < 0 else T[1] if i < 1 else T[2]) for j in range(3) for i in range(-1 - (j > 0), 2)}))
        return q
    def under(s, man):
        out = {}; J = (*man.handat, *man.footat); k = man.kneeat[0]; x, y = man.footat[0]     # all fire stands behind him: he is never covered
        for l, at in dict(elbow=man.elbow[1], shin=(lerp(k[0], x, .55), lerp(k[1], y, .55) - 1), heel=(J[3][0], J[3][1] - 1), fist=J[0]).items(): out.update(ink(s.blaze(l, at)))
        for n in ((), (), (0, 1, 3), (0, 1, 2, 3))[s.level]:
            c = (s.ends[n] if s.ends else [(J[n][0] + a, J[n][1] + b) for a, b in s.REST[s.level][n]]); P_ = [J[n], *c]; F = Fire(s.t, n + 20)
            if s.level == 2:                         # singed ends: short, stiff, black, their hem still glows
                a, b, d = P_[0], P_[1], P_[2]; e = (lerp(b[0], d[0], .8), lerp(b[1], d[1], .8)); g = {}; bone(g, a, b, 2.4, 2.4, 'uwn'); bone(g, b, e, 2.4, 1.4, 'wn'); x, y = round(e[0]), round(e[1]); g[x, y] = 'o'; g[x + (1 if e[0] > b[0] else -1), y] = 's' if (s.t // 6 + n) % 3 else 'r'; out.update(ink(g)); continue
            for a, b, z in zip(P_, P_[1:], (0, 1, 2)):   # at 3 cloth of fire: it burns off toward its tip
                for i in range(9): q = (z + i / 8) / 3; F.add(lerp(a[0], b[0], i / 8), lerp(a[1], b[1], i / 8), 2.1 * (1 - q) ** .8 + .5, .95 - .7 * q)
            for i in (0, 1): g = -1 if (i + n) % 2 else 1; q = (s.t / 9 + i * .5 + n * .3) % 1; F.tongue((lerp(P_[i][0], P_[i + 1][0], q), lerp(P_[i][1], P_[i + 1][1], q)), -90 + g * (30 + 14 * q), 9 - 5 * q, 4.2 - 1.8 * q, .95 - .3 * q, .2, .1, -g * 30, i + n, .12)
            out.update(ink(F.out(3)))
        if 'head' in s.fire: out.update(ink(s.blaze('head', (man.knot[0] + 4, man.knot[1] - 1))))
        return out
class Five(Him):
    """him in this style: me.light('shin', 2) sets a limb on fire, me.out('shin') puts it out in smoke; me.fx(fn, n, x, up, z) a fire of his blow"""
    def __init__(s, c, x, y, level): super().__init__(c, x, y, level, Wraps(level), tone='sor'); s.was = {}
    def joint(s, m, limb): return dict(fist=m.handat[0], elbow=m.elbow[1], shin=(lerp(m.kneeat[0][0], m.footat[0][0], .5), lerp(m.kneeat[0][1], m.footat[0][1], .5)), heel=m.footat[1], head=m.crown)[limb]
    def tick(s):
        super().tick(); g = s.gear; g.t = s.c.t; m = Man(s.look, s.live(), None); s.c.wind = -.12
        for l in 'fist elbow shin heel head'.split():     # fire stands up, but lags behind a quick limb
            q = s.joint(m, l); p = (s.x * s.f + q[0], q[1] - s.lift); o = s.was.get(l, p); s.was[l] = p; vx, vy = p[0] - o[0], p[1] - o[1]; a = math.degrees(math.atan2(-1.6 - vy * .8, -vx * .8 - .12)); b = g.wind.get(l, -90); g.wind[l] = b + ((a - b + 180) % 360 - 180) * .6
            if l in g.grow and g.grow[l] < 1: g.grow[l] = min(1, g.grow[l] + .2)
            if l in g.fire and s.c.t % 5 == 0 and s.level > 1: w = s.at(q); s.c.rise_('ember', w[0], s.y, w[2] + 4, 1, 3, 1, 18, streak=2)
        n = s.c.t % 4; j = (*m.handat, *m.footat)[n]; w = s.at(j)      # what falls or rises off the wraps: lint, smoke and crumbs of coal, petals of flame
        if s.level == 1 and s.c.t % 11 == n * 3 - 1: s.c.bit(w[0], s.y, w[2] + 2, -.3, 0, .35, .025, 34, 'WWy', shape='leaf', sway=.3, glow=False)
        elif s.level == 2 and s.c.t % 7 == n: s.c.bit(w[0] - 1, s.y, w[2] + 5, -.12, 0, .55, -.004, 24, 'nbyyb', shape='quill', sway=.3, glow=False); s.c.bit(w[0], s.y, w[2], random.uniform(-.3, .3), 0, .5, .08, 26, 'sorrw', shape='flake', rest=16)
        elif s.level == 3 and s.c.t % 3 == 0: s.c.bit(w[0] - 2, s.y, w[2] + 3, s.c.wind * 2, 0, .75, -.012, 20, 'Wsoorr', shape='shard', sway=.4)
        J = (*m.handat, *m.footat)                   # his ends lag behind the limb they hang on
        if s.f != getattr(s, '_e', 0): s._E = None; s._e = s.f
        W = [[(s.x * s.f + J[n][0] + a, J[n][1] - s.lift + b + math.sin(s.c.t * .22 + n * 2 + j) * (.35 + .5 * j)) for j, (a, b) in enumerate(Wraps.REST[max(2, s.level)][n])] for n in range(4)]
        if not getattr(s, '_E', None): s._E = [[[x, y, 0, 0] for x, y in w] for w in W]
        for n in range(4):
            px, py = s.x * s.f + J[n][0], J[n][1] - s.lift
            for (tx, ty), q in zip(W[n], s._E[n]):
                q[2] = (q[2] + (tx - q[0]) * .22) * .72; q[3] = (q[3] + (ty - q[1]) * .22) * .72; q[0] += q[2]; q[1] += q[3]; d = math.hypot(q[0] - px, q[1] - py) or 1; k = min(1, 5 / d); q[0], q[1] = px + (q[0] - px) * k, min(-1, py + (q[1] - py) * k); px, py = q[0], q[1]
        g.ends = [[(q[0] - s.x * s.f, q[1] + s.lift) for q in ch] for ch in s._E]
    def light(s, limb, size=2): s.gear.fire[limb] = size; s.gear.grow[limb] = .2
    def out(s, limb):
        if s.gear.fire.pop(limb, None): x, y, u = s.at(s.joint(s.man(), limb)); s.c.puff(x, y, u + 2, 4, 'ybnn', 16, vu=.6)
    def fx(s, fn, n, x=0, up=0, z=.4, stay=False):       # fn(age) -> px, before (z > 0) or behind him; stay: where it was born
        t0 = s.c.t; at = (s.x, s.lift, s.f)
        def d(sc, t):
            k = t - t0
            if not 0 <= k < n: return
            X, L, f = at if stay else (s.x, s.lift, s.f); q = ink(fn(k))
            if q: sc.put(Cell({(a * f, b): c for (a, b), c in q.items()}, True), X + x * f, s.y, lift=L + up, shadow=False, z=z)
        s.c.each.append(d)
SCENES = {}; LEVELS = {}
