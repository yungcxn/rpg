# limbs_man.py: Five Limbs, fire. the wraps on fists and shins (1 grey linen, 2 singed over coals, 3 the wraps are flame), what burns on
# which limb, his burning cloth ends, his blows' fire. limbs: fist (his near one), elbow (the far arm's), shin (near leg), heel (far leg), head
from limbs_fire import *
FIST = {1: ('.WWy.\nWyWWo\nyWWyo\nWWyuo\n.ybb.', '.yyb.\nybyyu\nbyybu\nyybuu\n.bnn.'), 2: ('.WWk.\nWWkoy\nykoyy\nyyokb\n.byb.', '.yyk.\nyykob\nbkoyb\nbyrkb\n.bbn.'), 3: ('.nnw.\nnnwrw\nnwrww\nwwwrk\n.wkk.', '.nww.\nnwwrk\nwwrwk\nwkwrk\n.kkk.'),
    4: ('.nrw.\nnwosr\nrossw\nwrorw\n.wrk.', '.nrw.\nwwror\nrosrw\nwrork\n.wkk.')}      # 4: whatever burns, at every level: coal with the fire in its cracks
BAND = {1: ('WWy', 'yyb'), 2: ('WyyB', 'yybb'), 3: ('nnwk', 'nwwk'), 4: ('nnwk', 'nwwk')}; SEAM = {1: 'yb', 2: 'or', 3: 'rr', 4: 'so'}
def wound(a, b, w, level, far, t=0):                # a limb wound with cloth from a to b: slanting turns, at 2 black gaps with coals in them; 3, 4 no cloth is left: charred, one crack runs along it
    px = {}; bone(px, a, b, w, w, BAND[level][far].replace('B', 'b')); d = math.dist(a, b) or 1; u, v = (b[0] - a[0]) / d, (b[1] - a[1]) / d
    for (x, y), c in list(px.items()):
        q, o = (x - a[0]) * u + (y - a[1]) * v, (x - a[0]) * -v + (y - a[1]) * u; k = q + o * .8
        if level > 2:
            z = (0, 1, 1, 0, -1, -1)[int(q + 9) % 6]
            if abs(o - z * .9) < .6 and (level == 4 or int(q + 9) % 5): px[x, y] = SEAM[level][far] if (int(q) + t // 6) % 3 else 'or'[level == 3 or far]
        elif math.floor(k) % 4 == 0: px[x, y] = SEAM[level][far] if level != 2 else ('k' if noise2(int(k // 4), int(o + 9) // 2, 3) < .45 else 'os'[(t // 9 + int(k // 4)) % 3 == 0] if not far else 'ro'[(t // 9 + int(k // 4)) % 3 == 0])
    return px
TORN = (('..r..', '..r..', '.ro.r', '.oo.r', 'rosor', '.oso.'), ('.r...', '.ro..', '..or.', 'r.oor', 'roso.', '.oso.'), ('...r.', '..or.', '.ro..', '.oor.', 'roso.', '.sso.'), ('..r..', '.r...', '.oo.r', 'roo.r', '.osor', '.oso.'))
def torn(t, ph, tall=1, bow=0):                     # a torn tongue off a charred limb, drawn: thin, split, straight up; tall 1 or 2: 6 or 9 px; bow: px its tip is blown aside
    R = TORN[(t // 4 + ph) % 4]; R = R if tall < 2 else (R[0], R[1], R[1], R[2], R[3], R[3], R[4], R[5]); n = len(R); return {(x - 2 + round(bow * ((n - y) / n) ** 1.5), y - n + 1): c for y, r in enumerate(R) for x, c in enumerate(r) if c != '.'}
class Wraps(Gear):
    """fire: {limb: size 1..5}; hot: limbs whose wraps glow without fire; wind {limb: angle its fire is blown to}; ends: his cloth ends, a chain each"""
    REST = {2: (((-2, 3), (-4, 5), (-5, 5)), ((-1, 3), (0, 6), (1, 7)), ((-4, -1), (-7, 1), (-8, 1)), ((4, -2), (6, 0), (7, 0))), 3: (((-4, 1), (-7, -1), (-10, 1)), ((1, -4), (0, -8), (3, -11)), ((-4, -1), (-7, 0), (-11, -2)), ((3, -3), (4, -6), (7, -8)))}
    def __init__(s, level): s.level, s.t, s.fire, s.hot, s.wind, s.ends, s.grow, s.out_, s.pace, s.focus = level, 0, {}, set(), {}, None, {}, {}, {}, None
    def lit(s, limb): return limb in s.fire or limb in s.hot or limb == 'shin' and 'knee' in s.fire
    def blaze(s, limb, at): return move(licks(s.fire[limb] if s.focus in (None, limb) else min(1, s.fire[limb]), s.t, s.wind.get(limb, -90), 'fist elbow shin heel head knee'.split().index(limb), s.level, s.grow.get(limb, 1)), at[0] + s.out_.get(limb, (0, 0))[0] * 3, at[1] + s.out_.get(limb, (0, 0))[1] * 2) if limb in s.fire else {}
    def hand(s, at, ang, which, man):
        limb = 'fist' if which == 0 else ''; L = 4 if s.lit(limb) else s.level; q = {}; posed = man.p.near if which == 0 else man.p.far
        e = man.elbow[which]; d = math.dist(e, at) or 1; back = e if posed else (at[0] + (6 if which == 0 else -5), at[1] - (2 if which == 0 else 0)); far = which
        q.update(ink(wound(at, (lerp(back[0], at[0], .1), lerp(back[1], at[1], .1)), 3.4 if s.level > 1 else 3, L, far, s.t))); fist = stamp(FIST[L][far], at, ang)
        if s.level == 1: a = math.radians(ang + 180); n = (at[0] + math.cos(a) * 4, at[1] + math.sin(a) * 4 + 1); q.update(ink({(round(n[0]) - i, round(n[1]) + j): ('W' if i == 0 else 'y') if j < 4 else 'b' for j in range(1, 5) for i in (0, 1) if (i, j) != (0, 4)}))
        q.update(ink(fist))
        if which == 1 and s.lit('elbow') and posed: q.update(ink(wound((e[0] - 1, e[1]), (e[0] + 1, e[1]), 3.4, 4, 0, s.t)))
        return q
    def foot(s, at, ang, which, man):
        limb = ('shin', 'heel')[which]; L = 4 if s.lit(limb) else s.level; x, y = at; k = man.kneeat[which]; q = {}
        if man.p.feet and (y < -2.5 or man.p.roll):
            q.update(ink(wound((lerp(k[0], x, .12), lerp(k[1], y, .12)), (lerp(k[0], x, .8), lerp(k[1], y, .8)), 3.6, L, which, s.t)))
            if L > 2: q.update(ink(stamp('.wk\nnwk\nnrw\nwok\nnrk' if L == 3 else '.wk\nnok\nosr\nros\nwok', at, ang)))
            else: q.update(ink(stamp('.bn\nybn\nybn\nybn\nbnn' if not which else '.nn\nbnn\nbnn\nbnn\nnnn', at, ang)))
        else:
            x, y = round(x), round(y); q = {}; T = BAND[L][which].replace('B', 'b')
            q.update(ink({(x + i, y - 3 + j): (SEAM[L][which] if ((i + j * 2) % 5 == 0 if L < 3 else i == (0, 1, 0)[j] or L == 4 and (i, j) == (-1, 2)) else 'k' if L == 2 and (i + j * 2) % 5 == 1 else T[0] if i < 0 else T[1] if i < 1 else T[2]) for j in range(3) for i in range(-1 - (j > 0), 2)}))
        return q
    def under(s, man):
        out = {}; J = (*man.handat, *man.footat); k = man.kneeat[0]; x, y = man.footat[0]     # all fire stands behind him: he is never covered
        for l, at in dict(elbow=man.elbow[1], shin=(lerp(k[0], x, .8), lerp(k[1], y, .8) - 1), heel=(J[3][0], J[3][1] - 1), fist=J[0], knee=(k[0] - 1, k[1])).items(): out.update(ink(s.blaze(l, at)))
        for n in ((), (), (0, 1, 3), (0, 1, 2, 3))[s.level]:
            if s.level == 2:                         # singed ends: short, stiff, grey, black where they burnt, the hem still glows
                c = s.ends[n] if s.ends else [(J[n][0] + a, J[n][1] + b) for a, b in s.REST[2][n]]; a, b, d = J[n], c[0], c[1]; e = (lerp(b[0], d[0], .8), lerp(b[1], d[1], .8)); g = {}; bone(g, a, b, 2.4, 2.4, 'yb'); bone(g, b, e, 2.4, 1.4, 'bn'); x, y = round(e[0]), round(e[1]); g[x, y] = 'o'; g[x + (1 if e[0] > b[0] else -1), y] = 's' if (s.t // 6 + n) % 3 else 'r'; out.update(ink(g)); continue
            l = ('fist', 'far', 'shin', 'heel')[n]    # at 3 no wraps are left: a torn tongue off each limb, behind it, taller at rest than in a fight
            if l not in s.fire: a = s.wind.get(l, -90); q = J[n]; out.update(ink(move(torn(s.t, n, 2 if getattr(s, 'tall', 9) > 8 and n < 2 else 1, max(-5, min(5, math.cos(math.radians(a)) * 7))), q[0] + (-3, 2, -3, 3)[n], q[1] - (2 if n < 2 else 1))))
        if 'head' in s.fire: out.update(ink(s.blaze('head', (man.knot[0] + 4, man.knot[1] - 1))))
        return out
class Five(Him):
    """him in this style: me.light('shin', 2) sets a limb on fire, me.out('shin') puts it out in smoke; me.fx(fn, n, x, up, z) a fire of his blow"""
    def __init__(s, c, x, y, level): super().__init__(c, x, y, level, Wraps(level), tone='sor'); s.was = {}
    LIMBS = 'fist elbow shin heel head'.split()
    def joint(s, m, limb): return dict(fist=m.handat[0], far=m.handat[1], elbow=m.elbow[1], shin=(lerp(m.kneeat[0][0], m.footat[0][0], .8), lerp(m.kneeat[0][1], m.footat[0][1], .8)), heel=m.footat[1], head=m.crown, knee=m.kneeat[0])[limb]
    def tick(s):
        super().tick(); g = s.gear; g.t = s.c.t; g.tall = 9.5 if s.calm else 5.5; m = Man(s.look, s.live(), None); s.c.wind = -.12
        for l in (*s.LIMBS, 'far', 'knee'):                   # fire stands up and away from his body, but lags behind a quick limb
            q = s.joint(m, l); p = (s.x * s.f + q[0], q[1] - s.lift); o = s.was.get(l, p); s.was[l] = p; vx, vy = p[0] - o[0], p[1] - o[1]; u, v = q[0] - m.chest[0], q[1] - m.chest[1]; d = math.hypot(u, v) or 1; g.out_[l] = (u / d, min(.3, v / d)); g.pace[l] = lerp(g.pace.get(l, 0), math.hypot(vx, vy), .5)
            a = math.degrees(math.atan2(-1.6 - vy * .8, -vx * .8 - .12 + u / d * (.9 if l in g.fire else .3))); b = g.wind.get(l, -90); g.wind[l] = b + ((a - b + 180) % 360 - 180) * .6
            if l in g.grow and g.grow[l] < 1: g.grow[l] = min(1, g.grow[l] + .2)
            if l in g.fire and s.c.t % 5 == 0 and s.level > 1: w = s.at(q); s.c.rise_('ember', w[0], s.y, w[2] + 4, 1, 3, 1, 18, streak=2)
        n = s.c.t % 4; j = (*m.handat, *m.footat)[n]; w = s.at(j)      # what falls or rises off the wraps: lint, smoke and crumbs of coal, petals of flame
        if s.level == 1 and s.c.t % (11 if not g.fire else 6) == n: s.c.bit(w[0], s.y, w[2] + 2, -.3, 0, .35, .025, 34, 'WWyy', shape='shard', sway=.3, glow=False)
        elif s.level == 2 and s.c.t % 7 == n: s.c.bit(w[0] - 1, s.y, w[2] + 5, -.12, 0, .55, -.004, 24, 'nbyyb', shape='quill', sway=.3, glow=False); s.c.bit(w[0], s.y, w[2], random.uniform(-.3, .3), 0, .5, .08, 26, 'sorrw', shape='flake', rest=16)
        elif s.level == 3 and s.c.t % 3 == 0: s.c.bit(w[0] - 2, s.y - 2, w[2] + 5, s.c.wind * 2, 0, .75, -.012, 20, 'Wsoorr', shape='shard', sway=.4)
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
