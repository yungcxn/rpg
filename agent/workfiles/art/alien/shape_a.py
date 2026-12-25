# shape_a.py: what the Shard learns of the berserker, the cursed swordsman and the mecha, three ideas each (brief9): their shapes in scales, their light
# and heavy, a strip an idea; python3 build.py shape_a '<regex>'. a key an idea (berserker_a); on the stage the learnt mob's kind stays berserker
import math, random
import shard, metal_scale as ms, scale, mob, body_scale
from scene import stage, Cell, EASE, P, Key, ink, lerp, soft, noise2, wait, shatter
from shard import SHAPES, SKILL, Mob, bite, blow, film, flat, prof, quiet, sod, splash, scar, G, out_
from metal_scale import FORMS, build, poly, calm, fish
keys = shard.keys; cos = lambda a: math.cos(math.radians(a)); sin = lambda a: math.sin(math.radians(a))
def on(at, a, p, q=0): return at[0] + cos(a) * p - sin(a) * q, at[1] + sin(a) * p + cos(a) * q
def edge(o, at, ang, k, A, B, c='W', fl=1):          # a bright line on a form, places as poly has them
    for i in range(61): q = on(at, ang, k * lerp(A[0], B[0], i / 60), k * fl * lerp(A[1], B[1], i / 60)); o[round(q[0]), round(q[1])] = c
def side(ang): return -1 if cos(ang) < -.05 else 1
# ---- the berserker's: a the great axe, b an axe with a head at either end, c an axe a hand
def f_axe(m, at, ang, k, t, hot):                    # one long haft, one bearded head; every blow that landed stands up on its back as a barb and lies red across the blade
    n = getattr(m, 'mad', 0); fl = side(ang); S = -1 if fl < 0 and getattr(m, 'round', 0) else 1; b0 = -4 if getattr(m, 'round', 0) else -9; barbs = [poly((22 + 6 * i, -3), (21 + 6 * i, -13), (28 + 6 * i, -3), tone='W' if hot else 'y') for i in range(n)]
    mir = lambda g: dict(g, pts=[(x, y * S) for x, y in g['pts']], base=(g['base'][0], g['base'][1] * S), to=g['to'] * S); fl *= S
    red = [poly((21 - i * 1.5, 13 - 4.6 * i), (38 - i * .5, 13 - 4.6 * i), (39, 15.6 - 4.6 * i), (22 - i * 1.5, 15.6 - 4.6 * i), tone='r') for i in range(n)]
    o = build([mir(g) for g in [poly((b0, -1.4), (33, -1.4), (33, 1.4), (b0, 1.4), tone='w'), *barbs, poly((23, -4), (35, -4), (36, 3), (42, 12), (38, 17), (29, 19), (20, 16), (15, 10), (24, 4), base=(29, -4), to=90)]], at, ang, k, t, hot)
    for g in red: o.update({q: c for q, c in build([dict(mir(g), bare=1)], at, ang, k, t).items() if o.get(q, 'k') != 'k'})
    for a, b in (((41, 12), (38, 16)), ((38, 16), (29, 18)), ((29, 18), (20, 15))): edge(o, at, ang, k, a, b, 'W', fl)
    for i in (3, 8, 13): edge(o, at, ang, k, (i, -1), (i + 2, 1), 'r', fl)
    return o
def hatchet(at, ang, k, t, hot=False):
    fl = side(ang); o = build([poly((-6, -1.2), (24, -1.2), (24, 1.2), (-6, 1.2), tone='w'), poly((16, -3), (25, -4), (27, 2), (32, 9), (27, 14), (16, 14), (11, 9), (17, 3), base=(20, -3), to=90)], at, ang, k, t, hot)
    edge(o, at, ang, k, (31, 9), (27, 13), 'W', fl); edge(o, at, ang, k, (27, 13), (16, 13), 'W', fl); edge(o, at, ang, k, (3, -1), (5, 1), 'r', fl); return o
def f_twin(m, at, ang, k, t, hot):                   # one haft, a head at either end: what he deals ahead he deals behind; it is held in its middle
    o = {}; fl = side(ang); H = lambda s: [poly((s * 11, -2), (s * 22, -3), (s * 25, 4), (s * 29, 9), (s * 23, 15), (s * 12, 14), (s * 8, 9), (s * 13, 4), base=(s * 18, -3), to=90)] if s > 0 else [poly((-11, 2), (-22, 3), (-25, -4), (-29, -9), (-23, -15), (-12, -14), (-8, -9), (-13, -4), base=(-18, 3), to=-90)]
    o = build([poly((-25, -1.3), (25, -1.3), (25, 1.3), (-25, 1.3), tone='w'), *H(1), *H(-1)], at, ang, k, t, hot)
    for s in (1, -1): edge(o, at, ang, k, (s * 28, s * 9), (s * 23, s * 14), 'W', fl); edge(o, at, ang, k, (s * 23, s * 14), (s * 12, s * 13), 'W', fl)
    for i in (-4, 0, 4): edge(o, at, ang, k, (i, -1), (i + 1, 1), 'r', fl)
    return o
FLAY = dict(n='w', b='r', g='r', y='e', l='o', i='r', p='r')
def flayed(c, me, m):                                # bare: dark red as he is; the hide comes back from the feet up, and with it he is slow again: m.bare 1 .. 0
    if getattr(me, 'cell_', None): return
    me.cell_ = me.cell; hold, off = me.held, me.off; own = [set()]
    def h(at, a, me_): q = hold(at, a, me_); own[0] = set(q); return q
    def cell():
        q = me.cell_(); u = getattr(m, 'bare', 0)
        if u <= 0: return q
        Q = {(-x if me.f < 0 else x, y) for x, y in own[0]}; Y = [y for x, y in q.px if (x, y) not in Q]; a, b = min(Y), max(Y); line_ = a + (b - a + 2) * u; px = {}
        for (x, y), v in q.px.items(): d = y - line_ + 2 * noise2(x // 2, 0, 3); px[x, y] = v if (x, y) in Q or d > 0 else 'W' if d > -1.6 and u < .98 and v != 'k' else FLAY.get(v, v)
        return Cell(px, q.glow)
    me.held = h; me.cell = cell
def f_pair(m, at, ang, k, t, hot): return {} if getattr(m, 'axes', 2) < 1 else hatchet(at, ang, k, t, hot)
# ---- the cursed one's: a the bare blade, b the blade in its sheath, c the arm bound in seals
def f_blade(m, at, ang, k, t, hot):                  # thin, bowed, longer with each cut; a cord on its hilt
    l = getattr(m, 'long', 1); n = 9; mid = [(6 + 40 * l * i / n, -5 * math.sin(math.pi * .62 * i / n) * l ** .5) for i in range(n + 1)]; w = lambda i: 1.7 * (1 - (i / n) ** 4) + .1; fl = side(ang)
    o = build([poly(*[(x, y - .6 * w(i)) for i, (x, y) in enumerate(mid)], *[(x, y + 1.2 * w(i)) for i, (x, y) in reversed(list(enumerate(mid)))])], at, ang, k, t, hot)
    for i in range(n): edge(o, at, ang, k, (mid[i][0], mid[i][1] + 1), (mid[i + 1][0], mid[i + 1][1] + 1), 'W' if i % 4 or hot else 'y', fl)
    o.update(build([poly((-7, -1.4), (6, -1.4), (6, 1.4), (-7, 1.4), tone='r'), poly((5, -4), (8, -4), (8, 4), (5, 4), tone='s')], at, ang, k, t)); return {**cord(on(at, ang, -7 * k), t), **o}
def cord(q, t, l=9): return ink({(round(q[0] - 1.2 * math.sin(t * .13 + j * .5) * j / l), round(q[1] + j)): 'r' for j in range(l)})
SLANT = -27
def f_sheath(m, at, ang, k, t, hot):                 # his hand lies on a long hilt; the sheath itself hangs behind his legs (sheath_); drawn: the blade
    d = getattr(m, 'drawn', 0); fl = side(ang); o = {}
    if d: n = 8; l = getattr(m, 'long', 1); mid = [(6 + 38 * l * i / n, -4.5 * math.sin(math.pi * .6 * i / n)) for i in range(n + 1)]; w = lambda i: 1.6 * (1 - (i / n) ** 4) + .1; o = build([poly(*[(x, y - .6 * w(i)) for i, (x, y) in enumerate(mid)], *[(x, y + 1.2 * w(i)) for i, (x, y) in reversed(list(enumerate(mid)))])], at, ang, k, t, True); [edge(o, at, ang, k, (mid[i][0], mid[i][1] + 1), (mid[i + 1][0], mid[i + 1][1] + 1), 'W', fl) for i in range(n)]; a, g = ang, -5
    else: a = SLANT + ang * .3; g = 0
    o.update(build([poly((g - 1, -4.4), (g + 2, -4.4), (g + 2, 4.4), (g - 1, 4.4), tone='s'), poly((g + 2, -1.6), (g + 15, -2), (g + 15, 1.6), (g + 2, 1.6), tone='n')] if not d else [poly((-9, -1.5), (4, -1.5), (4, 1.5), (-9, 1.5), tone='n'), poly((3, -4.2), (6, -4.2), (6, 4.2), (3, 4.2), tone='s')], at, a, k, t)); [edge(o, at, a, k, ((g + 4 if not d else -7) + 3 * i, -1), ((g + 6 if not d else -5) + 3 * i, 1), 'r', fl) for i in range(4)]
    return {**cord(on(at, a, 14 * k if not d else -9 * k), t, 8), **o}
def sheath_(me, m):                                  # behind him, slant, its tail turned up, a cold rim along its back; bared by m.slit px, white between its mouth and the hilt
    def g(me_):
        if m.vis < .5: return {}
        h = me.hand(); a = SLANT + me.ang * .3 * (not m.drawn); q = (3 + me.p.lean * 12, -9 + me.p.sink * .7) if m.drawn else on(h, a, -1 - m.slit); n = 10; w = lambda i: 2.6 - .9 * (i / n) ** 3; mid = [(-34 * i / n, -6 * (i / n) ** 2) for i in range(n + 1)]
        o = build([poly(*[(x, y - w(i)) for i, (x, y) in enumerate(mid)], *[(x, y + w(i)) for i, (x, y) in reversed(list(enumerate(mid)))], base=(-34, 0))], q, a, 1, m.c.t)
        for i in range(n): edge(o, q, a, 1, (mid[i][0], mid[i][1] - w(i) + .4), (mid[i + 1][0], mid[i + 1][1] - w(i) + .6), 'y')
        for x in (-1, -9, -11): edge(o, q, a, 1, (x, -2.4), (x, 2.2), 's' if x == -1 else 'r')
        if m.slit > .5 and not m.drawn: o.update(ink({tuple(round(v) for v in on(q, a, j / 2, p)): 'W' if p else 'y' for j in range(round(2 * m.slit) + 3) for p in (-1, 0, 1)}))
        return o
    return g
def slip(at, ang, l, w, t, signs=0, big=0):          # one paper: two rows of pale scales with a dark rim, a red sign; big: strokes a blow, as wide as the paper
    o = build([poly((0, -w), (l, -w), (l, w), (0, w), base=(0, 0))], at, ang, 1, t); o = {q: 'k' if c == 'k' and any((q[0] + a, q[1] + b) not in o for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) else 'y' if c in 'kn' else 'W' for q, c in o.items()}
    if not big: [edge(o, at, ang, 1, (l * a, b * w), (l * a_, b_ * w), 'r') for a, b, a_, b_ in ((.18, -.55, .82, -.1), (.5, .55, .82, .55))]
    for i in range(signs): u = .24 + .26 * i; [edge(o, at, ang, 1, (l * u + d, -w * .55), (l * u + d + (1 if i % 2 else -1), w * .55), 'r') for d in (0, .7)]
    return o
def f_seals(m, at, ang, k, t, hot):                  # his forearm bound in a band; from his fist a chain of papers, folded to and fro like a bolt; m.whip: how far each lags behind the one before
    o = {}; n = getattr(m, 'papers', 4); w_ = getattr(m, 'whip', 0); fl = side(ang); q = on(at, ang, 1); a = ang; L = []
    for i in range(n): z = (32 if i % 2 else -32) * (1 - abs(w_) * .7) + w_ * -30 * i + 5 * math.sin(t * .16 - i * 1.1) * (not hot); b = a + fl * z; L.append((q, b)); q = on(q, b, 9 * k)
    for i, (p, b) in reversed(list(enumerate(L))): o.update(slip(p, b, 9.6 * k, (3.4, 3.2, 3, 2.6, 2.4)[min(4, i)] * k, t + i * 6))
    root = (0, -13); o.update(ink(ms.plates({(X, Y): math.dist((X, Y), root) for X in range(-4, 40) for Y in range(-34, 6) for u in [max(0, min(1, ((X - root[0]) * (at[0] - root[0]) + (Y - root[1]) * (at[1] - root[1])) / max(1, math.dist(at, root) ** 2)))] if u > .3 and math.dist((X, Y), (lerp(root[0], at[0], u), lerp(root[1], at[1], u))) < 2.6 + u}, t, hot))) if math.dist(at, root) > 5 else None
    for u in (.45, .7, .95): p = (lerp(root[0], at[0], u), lerp(root[1], at[1], u)); [o.__setitem__((round(p[0] + i * .5), round(p[1] + j)), 'W' if j < 2 else 'y') for i in (-1, 0, 1) for j in range(-3, 4)]; o[round(p[0]), round(p[1])] = 'r'
    return o
STONE = dict(o='y', r='w', s='W', e='W', i='W', u='W', g='W', l='W', p='w', b='w', y='W', n='w')
def stone(px):                                       # pale stone: white planes, their low and left edges in shade, what was dark stays dark
    dark = lambda x, y: px.get((x, y), 'k') in 'kn'; return {(x, y): 'y' if v in 'gu' and (dark(x, y + 1) or dark(x, y + 2) or dark(x - 1, y)) else STONE.get(v, v) for (x, y), v in px.items()}
# ---- the mecha's: a a sword in the hand and three behind him, b the blade that heats, c two swords crossed, a lens between
def sword(at, ang, k, t, hot=False, l=36, w=1.9):    # straight, slant at its end, a square guard, a long dark grip
    o = build([poly((5, -w), (l - 5, -w), (l, w * .8), (5, w * .8), base=(6, 0)), poly((4, -3.4), (6.4, -3.4), (6.4, 3.4), (4, 3.4), tone='o'), poly((-6, -1.2), (4, -1.2), (4, 1.2), (-6, 1.2), tone='n')], at, ang, k, t, True); edge(o, at, ang, k, (7, w * .7), (l - 3, w * .7), 'W' if hot else 'y', side(ang)); return o
BACK = (((-5, -15), -136), ((-5, -15), -153), ((-5, -14), -170)); UP = (((-9, -21), -98), ((-9, -20), -117), ((-10, -19), -136), ((-10, -18), -155))
def f_swords(m, at, ang, k, t, hot): return {} if getattr(m, 'four', (-1,) * 4)[3] >= 0 else sword(at, ang, k, t, hot, 40)
def swords_(me, m):                                  # behind him: three hang in a fan off his shoulders; each that is called stands up out of it; m.four: -1 at rest, 0 .. 1 rising, 2 gone, -2 .. -1 coming home
    def g(me_):
        o = {}
        if m.vis < .5: return o
        for i in (3, 2, 1, 0):
            u = m.four[i]
            if u >= 2 or i == 3 and u < 0: continue
            (p, a), (q, b) = BACK[i] if i < 3 else (me.hand(), me.ang), UP[i]; e = EASE['both'](max(0, min(1, u))); X, Y = lerp(p[0], q[0], e), lerp(p[1], q[1], e) + me.p.sink * .6; a = lerp(a, b, e); s = sword((X, Y), a, lerp(.8, .95, e), m.c.t + i * 9, u >= 0, 38); o.update(ms.part(s, (X, Y), a, min(1, u + 2), m.c.t) if u < -1 else s)
        return o
    return g
HOT = (None, dict(n='w', b='r', y='o', W='s'), dict(n='r', b='o', y='s', W='W', k='w'), dict(n='s', b='W', y='W', W='W', k='o'))
def f_hot(m, at, ang, k, t, hot):                    # one narrow straight blade; as it heats, fin after fin springs open along its back, and the heat runs from the guard to its point
    h = getattr(m, 'heat', 0); fl = side(ang); L = 47; o = {}; u, v = cos(ang), sin(ang)
    for i in range(4):
        e = max(0, min(1, h * 1.5 - i * .9)); b = 13 + 8 * i
        if e > .05: o.update(build([poly((b, -1), (b + 5.5, -1), (b + 4.5 - 6 * e, -2 - 8 * e), (b - .5 - 7 * e, -2 - 6.5 * e), base=(b, 0), to=-120)], at, ang, k, t + 4 * i, hot))
    o.update(build([poly((-10, -1.5), (5, -1.5), (5, 1.5), (-10, 1.5), tone='n'), poly((8, -2.2), (L - 6, -2.2), (L, 2.6), (8, 2.6), base=(8, 0))], at, ang, k, t, hot))
    if h > 0:
        for q, c in list(o.items()):
            p = ((q[0] - at[0]) * u + (q[1] - at[1]) * v) / k; z = h * 1.2 - .5 * p / L + .3 * (noise2(q[0] // 2, q[1] // 2, t // 3) - .5)
            if p > 7 and z >= .6: o[q] = HOT[min(3, max(1, round(z)))].get(c, c)
    o.update(build([poly((4, -5.5), (8, -5.5), (8, 5.5), (4, 5.5), tone='s')], at, ang, k, t)); edge(o, at, ang, k, (10, 2), (L - 2, 2), 'W', fl); return o
def f_cross(m, at, ang, k, t, hot):                  # their hilts low and high in his two hands, the blades cross ahead of him; the lens sits where they cross
    a = calm(ang, .4); s = getattr(m, 'spread', 0); fl = side(ang); X = on(at, a, 13 * k); o = {}; w = lerp(38, 10, s) if s >= 0 else 38 - 34 * s
    if getattr(m, 'fell', 0): return sword(on(at, ang, 3), ang, k, t, hot, 40, 2.2)      # the other stands in the turf
    for q in (1, -1): b = a + fl * q * w; o.update(sword(on(X, b, -15 * k), b, k, t, hot, 44, 2.2))
    L = {(round(X[0]) + i, round(X[1]) + j): ('W' if getattr(m, 'lens', 0) or i + j < 0 else 'o' if i + j < 2 else 'r') for i in range(-3, 4) for j in range(-3, 4) if i * i + j * j < 9}; o.update(ink(L)); return o
MINE = dict(berserker_a=(f_axe, 34), berserker_b=(f_twin, 27), berserker_c=(f_pair, 24), cursed_a=(f_blade, 33), cursed_b=(f_sheath, 20), cursed_c=(f_seals, 31), mecha_a=(f_swords, 34), mecha_b=(f_hot, 38), mecha_c=(f_cross, 31))
for n_, (g_, l_) in MINE.items(): FORMS[n_] = g_; SHAPES[n_] = shard.shp((l_, 0, 0, 0, prof((0, 1, 1), (1, 1, 1))))
for n_ in ('berserker', 'cursed', 'mecha'): SHAPES[n_] = SHAPES[n_ + '_a']; FORMS[n_] = FORMS[n_ + '_a']
# ---- how each is held at rest: his pose, the thing's angle, the other hand's
HOLD = dict(berserker_a=((13, -9), -30), berserker_b=((13, -9), -34), berserker_c=((14, -8), -24), cursed_a=((13, -8), -24), cursed_b=((13, -10), 0), cursed_c=((14, -11), -12), mecha_a=((14, -9), -14), mecha_b=((14, -9), -30), mecha_c=((14, -11), -14))
def take(me, m, key):                                # the pose of it; two axes want his other hand too
    h, a = HOLD[key]; me.rest = P(near=h, far=(-10, -13)) if key == 'berserker_c' else P(near=h); me.restang = a; me.restang2 = -138
    if key == 'berserker_c': me.off = lambda at, a2, me_: {} if m.hide else hatchet(at, a2, .92, m.c.t, me.smearing2)
    me.smearing2 = False
    if key == 'cursed_b': me.under.append(sheath_(me, m))
    if key == 'mecha_a': m.four = [-1] * 4; me.under.append(swords_(me, m))
def each(g, fn):                                     # beside every frame of a move
    for i, _ in enumerate(g): fn(i); yield
def ramp(m, name, a, b, n, how='both'): return lambda i: setattr(m, name, lerp(a, b, EASE[how](min(1, (i + 1) / n))))
def ahead_(c, x0, x1, dy=14): me = c.me; return sorted([f for f in c.foes if not f.hidden and x0 <= (f.x - me.x) * me.f <= x1 and abs(f.y - me.y) < dy], key=lambda f: abs(f.x - me.x))
def glint(c, at, r=6, n=6):                          # a cold star, born small, gone thin; at(): px on the view
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k >= n: return
        l = r * (.5, 1, .85, .6, .4, .25)[min(5, k)]; px = {}
        for a in range(4): w = math.pi / 2 * a + .5 * k / n; [px.__setitem__((round(math.cos(w) * j / 2), round(math.sin(w) * j / 2)), 'W' if j < l * 1.4 else 'y') for j in range(round(l * 2) + 1)]
        x, y = at(); sc.put(Cell(ink(px), True), x, c.me.y + 14, lift=c.me.y + 14 - y, shadow=False, z=6)
    c.each.append(d)
def lone(c, me, fn, z=1, dy=0, front=True):          # a thing of its own beside him, px of his frame; it never covers his face
    def d(sc, t):
        px = fn(t)
        if px: sc.put(Cell(body_scale.clear_at(px, me, 0, -me.lift) if front else px, True), me.x, me.y + dy, lift=dy, shadow=False, z=z)
    c.each.append(d); return d
def arcs(px, a0, a1, r0, r1, sq, cy, t, seed=0):     # the way of a heavy head round him: white at its front, rows of scales behind, torn at its end
    n = max(2, round(abs(a1 - a0) * r1 / 70)); f = 1 if a1 > a0 else -1
    for i in range(n + 1):
        k = i / n; a = lerp(a0, a1, k)
        for j in range(7):
            u = j / 6; r = lerp(r0 + (r1 - r0) * .5 * (1 - k), r1, u); x, y = cos(a) * r, sin(a) * r * sq + cy
            if noise2(i, j, seed) < (1 - k) * 1.1 - .12: continue
            if k > .86: [px.__setitem__((round(x) + p, round(y) + q), 'W') for p in (0, 1) for q in (0, 1)]
            elif i % 3 == j % 3: fish(px, x, y, math.degrees(math.atan2(cos(a) * sq * f, -sin(a) * f)), 3.5 + 3.5 * k, .3 + 2.2 * (1 - k) * noise2(j, i, 4), 1.6)
def swipe(c, me, a0, a1, r0, r1, sq=1.0, at=(8, -10), n=2, life=6, z=3, dy=9, front=True, tone='W', wide=150):      # the way of one blow: it runs from a0 to a1 in n frames, white at its front, scales behind it, thin at its tail, then it breaks up from there
    t0 = c.t; f = 1 if a1 > a0 else -1; x0, y0 = me.x, me.y; S = 1.0
    def d(sc, t):
        k = t - t0; px = {}
        if k > life: c.each.remove(d); return
        A = lerp(a0, a1, min(1, (k + 1) / n)); B = A - f * min(abs(A - a0), wide) * (1 if k < n else max(0, 1 - (k - n + 1) / (life - n + 1))); m = max(2, round(abs(A - B) * r1 / 60))
        for i in range(m + 1):
            u = i / m; a = lerp(B, A, u); w = (r1 - r0) * math.sin(math.pi * min(1, .1 + .62 * u)) ** 1.2; p, q = cos(a), sin(a) * sq
            for j in range(max(1, round(w)) + 1):
                r = r1 - j; X, Y = at[0] + p * r, at[1] + q * r
                if k < n + 1 and (u > .8 or j < 2 and u > .35): px[round(X), round(Y)] = tone; px[round(X), round(Y) + 1] = tone
                elif j % 4 == 1 and i % 3 == j // 4 % 3 and noise2(i, j, 5) > .12 * k: fish(px, X, Y, math.degrees(math.atan2(cos(a) * sq * f, -sin(a) * f)), 3.5 + 3 * u, .5 * k + .25 * j * (1 - u), 1.6)
        x = {(x_ + (x0 - me.x) * me.f, y_ + y0 - me.y): v for (x_, y_), v in ink(px).items()}; x = body_scale.clear_at(x, me, 0, -me.lift) if front else x
        x and sc.put(Cell(x, True) if me.f > 0 else Cell(x, True).flip(), me.x, me.y + dy, lift=dy, shadow=False, z=z)
    c.each.append(d)
# ---- berserker a: every blow that lands makes the next one quicker, till the axe has him
def berserker_a(c, me, m, heavy=False, S_=1.0, key='auto'):
    n = min(3, m.mad)
    if not heavy:                                    # down from above; back across, low, out of where it lies; and at once over again
        def lands():
            q = ahead_(c, 4, 58); x = me.x + me.f * 44; sod(c, x, me.y, 6 + 2 * n, 6); scar(c, x, me.y + 1, 8 + 3 * n, me.f, 40); c.jolt = 2 + n
            for f in q[:2]: bite(c, f, me.f * (1.6 + n), 0, .7 + .2 * n, dmg=1 + n, jolt=2 + n)
            m.mad = min(3, m.mad + 1) if q else 0
        keys.tap('light') if key else None; A, H, a0, a1, n0, n1, n2, g = (((P(sink=3, lean=-.24, near=(4, -20), head=(-2, 0), hang=G(-20)), out_((19, -10), 1, 34), -122, 26, 9, 3, 4, 10)), (P(sink=5, lean=.06, near=(12, -5), head=(0, 2), hang=G(-10)), P(sink=1, lean=.02, near=(18, -20), head=(1, -1), feet=((-7, 0), (8, 0)), hang=G(-30)), 74, -58, 4, 3, 1, 5), (P(sink=2, lean=-.06, near=(14, -21), head=(-1, 0), hang=G(-24)), out_((20, -9), 1, 40), -76, 34, 1, 2, 3, 6))[min(2, n)]
        yield from me.play(Key(A, n0, -3 if n < 2 else 0, 'both', ang=a0)); yield from me.play(Key(H, n1, g, 'out' if n1 > 2 else 'line', ang=a1, smear=True)); lands(); yield from me.play(Key(H, n2, 1, ang=a1 + (4 if a1 > a0 else -4))); return
    keys.tap('heavy') if key else None; turns = max(1, n); W = P(sink=5, lean=-.2, near=(-4, -9), head=(-2, 1), hang=G(-20)); yield from me.play(Key(P(sink=4, lean=-.1, near=(8, -7), head=(-1, 0)), 4, -2, 'both', ang=60), Key(W, 5, -3, 'both', ang=140)); m.hide = True; m.vis = 0; m.round = 1
    st = dict(a=140.0, old=[140.0], got=set()); x0 = me.x; grip = lambda a: (cos(a) * 10, -8 + sin(a) * 4)
    def axe(front):
        def g(t):
            a = st['a']; s = sin(a)
            if (s >= -.05) != front: return {}
            G_ = grip(a); o = f_axe(m, G_, a, lerp(.8, 1, abs(cos(a))), t, True); r = (cos(a) * 3 - 4 * (abs(cos(a)) < .5), -14 + s)
            for q in ((-3 if abs(cos(a)) < .7 else 0, 0), (3 if abs(cos(a)) < .7 else 1, 1)): o.update(ink(ms.own_limb([(r[0] + q[0], r[1] + q[1], 2.6), ((r[0] + G_[0]) / 2 + q[0], (r[1] + G_[1]) / 2 + 2, 2.2), (G_[0] + cos(a) * q[1] * 5, G_[1] + s * q[1] * 5, 2.4)])))
            return o
        return g
    def way(front):
        def g(t):
            px = {}; O = st['old']
            for p, q in zip(O, O[1:]):
                age = (O[-1] - q) / 150; lo, hi = p, q
                if (sin((lo + hi) / 2) >= 0) == front and age < 1: arcs(px, lo, hi, 24 + 8 * age, 42, .66, -7, t, int(lo)) if age < .35 else [fish(px, cos(w) * (40 + 5 * age), sin(w) * 28 - 7 + 2 * age, math.degrees(math.atan2(cos(w) * .66, -sin(w))), 6 - 4 * age, w * .3 + t * .4, 1.5) for w in range(int(lo), int(hi), 13)]
            return ink(px)
        return g
    D = [lone(c, me, axe(True), 2, 9), lone(c, me, axe(False), -2, -9, False), lone(c, me, way(True), 1, 8), lone(c, me, way(False), -3, -10, False)]; N = [11, 9, 8][3 - turns:] if turns < 3 else [11, 9, 8]
    for i, n_ in enumerate(N):
        a0 = st['a']; full = 360 if i < len(N) - 1 else 360 + 265 - 360 if False else 360
        for j in range(n_):
            u = (j + 1) / n_; e = u ** (1.7 if i == 0 else 1); st['a'] = a0 + full * e; st['old'] = (st['old'] + [st['a']])[-9:]; w = st['a'] % 360; d = 'right' if w < 45 or w >= 315 else 'down' if w < 135 else 'left' if w < 225 else 'up'
            if d != me.dir: me.face(d)
            me.p = P(sink=4 + (j % 3 == 0), lean=-.2, near=(abs(grip(w)[0]), grip(w)[1]), feet=((-6, 0), (7, 0))) if d in ('left', 'right') else P(sink=3 + (j % 3 == 0), near=grip(w)); me.x += .35; me.calm = False
            if j % 3 == 0: X, Y = me.x + cos(w) * 38, me.y + sin(w) * 17; sod(c, X, Y, 5, 4); scar(c, X, Y, 6, 1, 46)
            for f in c.foes:
                r = math.degrees(math.atan2((f.y - me.y) / .5, f.x - me.x)) % 360; b = (w - r) % 360
                if not f.hidden and math.hypot(f.x - me.x, (f.y - me.y) / .5) < 54 + f.w * .5 and b < full * 1.7 / n_ and (i, f) not in st['got']:
                    st['got'].add((i, f)); last = i == len(N) - 1; s = 1 if f.x > me.x else -1; bite(c, f, s * (2.8 if last else .5), 3 if last else 1.2, .8 + .2 * i, vy=.8 * (1 if f.y > me.y else -1) * last, dmg=2, jolt=3 + i)
            yield
        m.mad = max(0, m.mad - 1)        # each turn eats one of its marks
    [c.each.remove(d) for d in D]; me.face('right'); take(me, m, 'berserker_a'); m.hide = False; m.vis = 1; m.round = 0; m.way.clear(); m.mad = 0; me.p = P(sink=5, lean=.1, near=(4, -8), head=(0, 2)); me.ang = m.olda = 140
    DOWN = P(sink=6, lean=.34, near=(17, -9), head=(3, 5), feet=((-8, 0), (7, 0)), hang=G(30)); yield from me.play(Key(P(sink=4, lean=-.05, near=(13, -8)), 3, 1, 'line', ang=62)); yield from me.play(Key(DOWN, 3, 4, 'into', ang=26)); x = me.x + 46; sod(c, x, me.y, 8, 8); scar(c, x, me.y + 1, 13, 1, 50); c.jolt = 4; m.spray(x, me.y, 8, -90, 9, 2.4, 160)
    yield from me.play(Key(DOWN, 5)); TUG = P(sink=5, lean=-.12, near=(20, -8), head=(-3, 2), feet=((-9, 0), (8, 0)), hang=G(-20))      # it sits in the turf: one pull and it stays, a second and it is out
    yield from me.play(Key(TUG, 4, -2, 'out', ang=24), Key(DOWN, 4, 2, 'both', ang=26)); c.jolt = 1; sod(c, x, me.y, 4, 3); yield from me.play(Key(TUG, 3, -3, 'out', ang=23)); sod(c, x, me.y, 9, 9); c.jolt = 2; yield from me.play(Key(P(sink=2, lean=-.22, near=(14, -14), head=(-3, 0), hang=G(-26)), 4, -3, 'out', ang=-44)); yield from me.settle(7)
# ---- berserker b: an axe with two heads: the hind one is for himself: his hide flies off him into all around; red, each light is two blows, till it has grown back
def berserker_b(c, me, m, heavy=False, S_=1.0, key='auto'):
    flayed(c, me, m); red = m.bare > 0
    if not heavy:                                    # half a turn of the haft: one head comes up from below, red the other head follows over it
        keys.tap('light') if key else None; i = m.turnn = getattr(m, 'turnn', 0) + 1; low = P(sink=5, lean=.08, near=(13, -9), head=(1, 2), hang=G(-10)); up = P(sink=1, lean=.06, near=(20, -16), head=(1, -1), feet=((-7, 0), (8, 0)), hang=G(-24)); over = out_((21, -11), .6, 40); got = []
        def hits(d): q = ahead_(c, 2, 50); [bite(c, f, me.f * (1.4 if red else 2), 1.2 * (d and not red), .5 if red else .8, dmg=1, jolt=3, star=not red or d) for f in q[:2]]; scar(c, me.x + 34, me.y + 1, 8, me.f, 34); return q
        def sweeps(): swipe(c, me, 80, -44, 26, 40, 1, (14, -12), 2, 6)
        if red: m.way.clear(); me.ang = m.olda = me.ang + 180
        yield from me.play(Key(low, 2 if red else 7, 0 if red else -3, 'both', ang=74 if red else 62)); sweeps(); yield from me.play(Key(up, 3, 5 if red else 9, 'out', ang=-46, smear=True)); hits(1)
        if red: m.way.clear(); me.ang = m.olda = me.ang + 180; swipe(c, me, 92, -6, 26, 40, 1, (14, -12), 2, 6); yield from me.play(Key(over, 3, 5, 'out', ang=-12, smear=True)); hits(0); yield from me.play(Key(over, 1, 0, ang=-20)); return      # the haft goes on round: the other head is below by now and comes up the same way
        yield from me.play(Key(up, 4, 0, ang=-56)); yield from me.settle(8); return
    keys.tap('heavy') if key else None; A = P(sink=2, lean=-.34, near=(12, -21), head=(-4, 0), feet=((-7, 0), (6, 0)), hang=G(-30)); yield from me.play(Key(A, 8, -4, 'both', ang=-96)); yield from wait(2)
    B = P(sink=6, lean=.3, near=(8, -10), head=(3, 4), feet=((-8, 0), (7, 0)), hang=G(26)); yield from me.play(Key(B, 2, 4, 'into', ang=-14, smear=True)); t0 = c.t; me.flash = 2; c.jolt = 6; m.bare = 1.0; R = random.Random(3); T = []
    for i in range(22): w = i / 22 * 360 + R.uniform(-7, 7); d = R.uniform(.72, 1.12); T.append((w, 50 * d, 25 * d, R.uniform(7, 15), R.randrange(4)))
    sod(c, me.x, me.y, 12, 12); [c.burst('blood', me.x, me.y, 12, 3, 2.6, a, 60, lift=2) for a in (0, 90, 180, 270)]
    def hide(sc, t):                                 # the hide: rags of scales, thrown out low, they stand in the turf; then they swim home, and he is shut again
        k = t - t0
        for i, (w, rx, ry, h, n) in enumerate(T):
            out = min(1, (k + 1) / 7); e = 1 - (1 - out) ** 2.2; back = max(0, min(1, (k - 14 - 1.6 * i) / 13)); q = e * (1 - back * back * (3 - 2 * back)); X, Y = t0x + (cos(w) * rx) * q + (me.x - t0x) * back, t0y + (sin(w) * ry) * q + (me.y - t0y) * back; up = 10 * (1 - e) + h * math.sin(math.pi * out) + 4 * math.sin(math.pi * back)
            if back >= 1: continue
            gone = 0 if i % 2 == 0 and cos(w) < .3 else max(0, k - 7 - i % 3)      # what fell before him goes down into the grass, what lies behind him comes home
            if gone > 4: continue
            px = {}; a = math.degrees(math.atan2(sin(w) * .5, cos(w))) + (180 if back > 0 else 0); lie = out >= 1 and back <= 0
            for j in range(3 if n else 5): fish(px, -(j // 2) * 4 * cos(a) + (j % 2) * 3.4 * -sin(a), -(j // 2) * 4 * sin(a) + (j % 2) * 3.4 * cos(a), a, 9 if k < 7 else 7 - 1.4 * gone, 0 if lie else k * .5 + i, 2.2 if k < 7 else 1.8, 'W' if k < 2 else None)
            if k < 6: [fish(px, -cos(a) * (8 + 4 * j), -sin(a) * (8 + 4 * j), a, 7 - j, .4 * j, 1.4, 'r' if j % 2 else None) for j in range(3)]
            sc.put(Cell(body_scale.clear_at(ink(px), me, X - me.x, Y - up - me.y), True), X, Y, lift=max(0, up), shadow=out < 1, z=1)
    t0x, t0y = me.x, me.y; c.each.append(hide)
    for f in c.foes:
        if not f.hidden and math.hypot(f.x - me.x, (f.y - me.y) / .5) < 52 + f.w * .4: s = 1 if f.x > me.x else -1; f.way = None; bite(c, f, 5 * s, 2.8, 1.1, vy=.7 * (1 if f.y > me.y else -1), dmg=3, jolt=6, stun=24)
    def heals():
        for i in range(62): m.bare = 1 if i < 12 else 1 - (i - 12) / 50; i % 4 == 0 and i < 40 and c.burst('blood', me.x + R.uniform(-5, 5), me.y, 12, 1, .8, 90, 60, lift=.4, life=12); yield
        m.bare = 0; c.each.remove(hide); glint(c, lambda: (me.x + 6, me.y - 20), 8)
    c.go(heals()); ROAR = P(sink=2, lean=-.26, near=(17, -13), far=(10, -8), head=(-2, -2), feet=((-9, 0), (8, 0)), hang=G(-36)); yield from me.play(Key(ROAR, 5, 0, 'snap', ang=-20)); me.rest_ = me.rest; yield from me.play(Key(ROAR, 3))
# ---- berserker c: an axe a hand; one is thrown and drinks where it sticks; he goes after it and tears it out through all beside
def berserker_c(c, me, m, heavy=False, S_=1.0, key='auto'):
    if not heavy:                                    # two short ones, right after each other: the near axe down, the far axe across from the other side
        keys.tap('light') if key else None; A = P(sink=2, lean=-.2, near=(9, -20), far=(-6, -17), head=(-2, 0), hang=G(-16)); B = P(sink=3, lean=.18, near=(20, -11), far=(-3, -20), head=(2, -1), feet=((-7, 0), (8, 0)), hang=G(30)); C_ = P(sink=4, lean=.22, near=(9, -6), far=(23, -12), head=(3, 0), feet=((-7, 0), (8, 0)), hang=G(34))
        yield from me.play(Key(A, 6, -3, 'both', ang=-104, ang2=-130)); swipe(c, me, -84, 34, 16, 30, 1, (16, -10), 2, 5); m.way.clear(); yield from me.play(Key(B, 3, 8, 'snap', ang=22, ang2=-150)); [bite(c, f, me.f * 2, 0, .7, jolt=3) for f in ahead_(c, 4, 50)[:1]]; yield from me.play(Key(B, 2, 0, ang=30))
        swipe(c, me, 96, -26, 18, 34, .8, (16, -9), 2, 6); me.smearing2 = True; me.ang2 = 70; yield from me.play(Key(C_, 3, 6, 'snap', ang=52, ang2=-14)); [bite(c, f, me.f * 2.6, 0, .9, dmg=2, jolt=3) for f in ahead_(c, 4, 54)[:1]]; scar(c, me.x + 36, me.y + 1, 9, me.f, 36); me.smearing2 = False; yield from me.play(Key(C_, 4, 0, ang2=-20)); yield from me.settle(8); return
    keys.tap('heavy') if key else None; yield from me.play(Key(P(sink=4, lean=-.32, near=(3, -19), far=(12, -9), head=(-3, 1), hang=G(-24)), 8, -4, 'both', ang=-138, ang2=-30)); T_ = P(sink=3, lean=.24, near=(22, -14), far=(-6, -11), head=(3, -1), feet=((-7, 0), (8, 0)), hang=G(34)); m.way.clear(); me.p = me.p.mix(T_, .55); me.ang = -70; me.ang2 = -80; me.x += 3; yield
    m.axes = 0; s = dict(x=me.x + 34, a=-20.0, on=None, lies=0, up=15, drunk=0); y = me.y
    def fly(sc, t):
        if s.get('off'): return
        px = {}; f = s['on']; still = f or s['lies']; X, Y = (f.x - 9, f.y + 1) if f else (s['x'], y)
        if not still:                                # it turns over and over: its own ring of cut air behind it, the head white
            for i in range(1, 11): w = s['a'] - i * 15; r = 15 - .3 * i; fish(px, cos(w) * r - i * 1.8, sin(w) * r, w + 90, 7 - .5 * i, i * .25, 2.2 - .12 * i)
            px = ink(px)
        a = -8 + 3 * math.sin(t * 1.4) * (s['drunk'] < 3) if f else 128 if s['lies'] else s['a']; at = (-15, -5) if f else (13, -17) if s['lies'] else (-11 * cos(a), -11 * sin(a)); px.update(hatchet(at, a, .92, t, not still))
        for i in range(s['drunk']): o = build([dict(poly((13 - i, 11 - 4 * i), (29, 11 - 4 * i), (29, 13.4 - 4 * i), (13 - i, 13.4 - 4 * i), tone='r'), bare=1)], at, a, .92, t); px.update({q: v for q, v in o.items() if px.get(q, 'k') != 'k'})
        sc.put(Cell(px, True), X, Y, lift=s['up'], shadow=not still, z=2)
    c.each.append(fly); q = []
    for i in range(10):
        q = [f for f in c.foes if not f.hidden and abs(f.y - y) < 14 and -6 < s['x'] + 8 - f.x + f.w * .5 < 12]
        if q: break
        s['x'] += 7.5; s['a'] += 40; i % 3 == 0 and c.burst('turf', s['x'], y, 1, 2, 1, 180, 60, lift=1, shape='leaf', rest=12, glow=False); me.ang2 += (-138 - me.ang2) * .4; me.p = me.p.mix(T_, .5) if i < 4 else me.p.mix(P(sink=3, lean=.12, near=(17, -10), far=(-8, -12), hang=G(14)), .2); yield
    F = q[0] if q else None; C_ = P(sink=6, lean=.24, near=(13, -7), far=(-9, -10), head=(1, 3), feet=((-8, 0), (5, 0)), hang=G(12))
    if F:
        s['on'] = F; s['a'] = 0; s['up'] = F.high; bite(c, F, .8, 0, .9, stun=90, dmg=1, jolt=4); F.stunned = 90; key and keys.say('it drinks as long as it sticks')
        for j in range(3): yield from me.play(Key(C_, 5, 0, 'both')); s['drunk'] += 1; F.flash = 1; [c.burst('blood', F.x - 8, F.y, F.high, 3, 1.4, a, 50, lift=1.4, life=16) for a in (110, 200)]
        yield from wait(2)
    else: s['lies'] = 1; s['up'] = 0; sod(c, s['x'], y, 9, 9); scar(c, s['x'], y + 1, 11, 1, 60); c.jolt = 2; key and keys.say('it met nobody: one axe till he has it back'); yield from me.play(Key(C_, 14, 0, 'both'))
    key and (keys.say('heavy again: torn out through all beside') if F else None, keys.tap('heavy')); fx = F.x if F else s['x'] + 26; go = fx - me.x - 38; yield from me.play(Key(P(sink=7, lean=.3, near=(9, -5), far=(-6, -9), head=(1, 3), feet=((-4, 0), (3, 0))), 5, -3, 'both', ang2=-140)); x0 = me.x; n = max(6, math.ceil((go + 3) / 8.5)); c.dust(me.x, me.y, 7, 1)
    for i in range(n): u = (i + 1) / n; me.x = x0 + (go + 3) * u; me.lift = 8 * math.sin(math.pi * u); me.p = P(sink=2, lean=lerp(.5, .2, u), near=(20, -12), far=(-8, -14), head=(3, 0), feet=((-10 * (1 - u) - 4, -5 * (1 - u)), (7 * u, -6 * (1 - u)))); me.ang2 = lerp(-140, -120, u); yield
    me.lift = 0; HOLD_ = P(sink=5, lean=.2, near=(20, -11), far=(-6, -16), head=(1, 1), feet=((-7, 0), (8, 0))); yield from me.play(Key(HOLD_, 3)); s['off'] = 1; m.axes = 2; m.vis = 1; m.new = 1; me.ang = m.olda = -8 if F else 60; d = s['drunk']; m.mad = d
    if F: F.shake = 1
    yield from me.play(Key(P(sink=6, lean=.02, near=(17, -9), far=(-7, -14), head=(0, 2), feet=((-9, 0), (8, 0))), 5, -4, 'both', ang=0)); OUT = P(sink=2, lean=-.2, near=(17, -21), far=(-10, -13), head=(-2, -1), feet=((-9, 0), (8, 0)), hang=G(-30)); X = me.x + 30; R_ = 34 + 6 * d
    if F: F.shake = 0; F.stunned = 0
    swipe(c, me, 160, -110, 14 + 3 * d, 26 + 4 * d, .62, (28, -10), 3, 8, 3, 9, True, 'W', 260); d > 2 and swipe(c, me, 150, -100, 14 + 3 * d, 17 + 3 * d, .62, (28, -10), 3, 6, 3, 10, True, 'r', 200); m.way.clear(); yield from me.play(Key(OUT, 3, -2, 'snap', ang=-72, ang2=-150))
    for f in [f for f in c.foes if F and not f.hidden and math.hypot(f.x - X, (f.y - me.y) / .55) < R_]: sx = 1 if f.x >= X - 8 else -1; bite(c, f, sx * 3, 3, 1.0, vy=.9 * ((f.y > me.y) - (f.y < me.y)), dmg=1 + d, jolt=5)
    sod(c, X, me.y, 12, 12); scar(c, X, me.y + 2, 16, 1, 46); me.smearing2 = False; yield from me.play(Key(OUT, 6, 0, ang=-76)); m.mad = 0; yield from me.settle(9)
# ---- cursed a: the bare blade: three cuts along the ground, each further; a cut that meets nobody turns on him
def cursed_a(c, me, m, heavy=False, S_=1.0, key='auto'):
    if not heavy:                                    # a thrust: drawn back past his hip, straight out, a white needle
        keys.tap('light') if key else None; A = P(sink=5, lean=-.16, near=(3, -9), head=(-2, 1), hang=G(-18)); H = out_((24, -12), .3, 34); yield from me.play(Key(A, 7, -4, 'both', ang=-3)); t0 = c.t; x0 = me.x; y0 = me.y
        def needle(sc, t):
            k = t - t0; px = {}
            if k > 6: c.each.remove(needle); return
            a, b = 26 + 12 * max(0, k - 1), 26 + 48 * min(1, (k + 1) / 2)
            for x in range(round(a), round(b)): w = 2.2 * math.sin(math.pi * min(1, (x - a) / max(1, b - a) * .8 + .1)) * (1 - .1 * k); [px.__setitem__((x, round(-11 + j)), 'W' if k < 3 and abs(j) < 1.4 else 'y' if j < 0 else 'b') for j in range(-round(w), round(w) + 1)]
            for j in range(6): fish(px, a - 6 + 7 * j, -11 + (-1) ** j * (4 + k * .8), 0, 6 - .6 * k, j + k * .5, 1.4)
            sc.put(Cell(body_scale.clear_at(ink(px), me, x0 - me.x, 0), True), x0, y0 + 8, lift=8, shadow=False, z=3)
        c.each.append(needle); m.way.clear(); yield from me.play(Key(H, 2, 13, 'snap', ang=-2)); [bite(c, f, me.f * 1.8, 0, .7) for f in ahead_(c, 4, 60)[:1]]; m.way.clear(); yield from me.play(Key(H, 5, 1)); yield from me.settle(8); return
    # his cuts lie on the ground: the hand stays before his chest, the point runs round, a: where on the ground, the blade shorter where it points at us or away
    def lay(w, l): return math.degrees(math.atan2(.46 * sin(w), cos(w))), l * math.hypot(cos(w), .46 * sin(w))
    for i, (w0, w1, l, far) in enumerate(((104, -52, 1.15, 58), (-84, 50, 1.65, 82), (98, -40, 2.2, 108))):
        keys.tap('heavy') if key else None; l0, g0 = m.long, me.ang; up = w0 < 0; A = P(sink=5 + i, lean=-.14, near=(12, -15) if up else (9, -8), head=(-2, i * .6), hang=G(-18)); n = (7, 7, 9)[i]; a0, k0 = lay(w0, l); yield from each(me.play(Key(A, n, -2 - i, 'both', ang=a0)), ramp(m, 'long', l0, k0, n))
        H = out_((21, -12), .5 + i * .4, 36); p0 = me.p; x0 = me.x; N = 3 + (i > 0); go = 7 + 3 * i; swipe(c, me, w0, w1, 30 * l, 7 + 40 * l, .46, (14, -11), N, N + 5, 3, 12, wide=170)
        for j in range(N): u = 1 - (1 - (j + 1) / N) ** 1.6; me.p = p0.mix(H, min(1, u * 1.2)); me.x = x0 + go * u; me.ang, m.long = lay(lerp(w0, w1, u), l); m.olda = me.ang; m.way.clear(); yield
        q = [f for f in ahead_(c, 4, far, 20)]; x = me.x + 14 + 38 * l; [scar(c, me.x + 14 + cos(w) * 38 * l, me.y + sin(w) * 16 * l, 8 + i, 1, 46) for w in (w0 * .45, 0, w1 * .7)]; i and sod(c, x, me.y, 6, 6)
        for f in q[-2:]: bite(c, f, 2.4 + .8 * i, 1.2 * i, .8 + .15 * i, vy=(-1.6, 1.4, 0)[i], dmg=9 if not f.big else 2, jolt=3 + i)
        if q: t1 = c.t; D = lone(c, me, lambda t, t1=t1: ink({(round(X) + p, round(Y)): 'r' for v in range(12) for X, Y in [on(me.hand(), me.ang, 8 + (t - t1) * 7 * l - v)] if X > 14 for p in (0, 1)}) if t - t1 < 7 else {}, 3, 9)      # it drinks: red runs up the steel, and it is longer
        yield from me.play(Key(H, 5 + i, 0, ang=me.ang + (3 if w1 > w0 else -3))); q and c.each.remove(D)
        if not q:                                    # it must have blood: it turns red from its point down, then he pays
            C_ = P(sink=3, lean=-.16, near=(18, -9), head=(-3, 1), hang=G(-24)); keys.say('a cut into the air: it takes his blood'); t0 = c.t; l1 = m.long
            def drink(t):                            # it comes home red from the point down, climbs his arm, and his blood runs back into the steel
                k = t - t0; px = {}; e = me.hand(); A_ = me.ang + math.degrees(m.lag) * .7; L = 7 + 40 * m.long; r = lerp(L, 6, min(1, k / 8)); fade = max(0, (k - 24) / 8)
                for j in range(round(r), round(L * (1 - fade))): i_ = (j - 6) / max(1, L - 6); px.update({tuple(round(v) for v in on(e, A_, j, o - 5 * math.sin(math.pi * .62 * i_) * m.long ** .5)): 'r' for o in (0, 1)})
                for j in range(12):
                    u = (k - 7 - j * .8) / 8
                    if 0 < u < 1: X, Y = lerp(e[0], 2, u), lerp(e[1], -13, u) + 2 * math.sin(u * 7 + j); px.update({(round(X) + p, round(Y) + q_): 'r' for p in (0, 1, 2) for q_ in (0, 1)})
                return ink(px)
            D = lone(c, me, drink, 3, 9); yield from each(me.play(Key(C_, 9, -3, 'both', ang=-12)), ramp(m, 'long', l1, 1.2, 9)); yield from wait(3); flayed(c, me, m); m.bare = 1; me.flash = 2; c.jolt = 5; [c.burst('blood', me.x, me.y, 13, 5, 2.4, a, 50, lift=2, life=20) for a in (30, 150, 90)]; KN = P(sink=8, lean=.3, near=(16, -7), head=(2, 6), feet=((-6, 0), (4, 0)), hang=G(30)); yield from each(me.play(Key(KN, 5, -4, 'both', ang=16)), ramp(m, 'bare', .9, .4, 5))
            for j in range(13): m.bare = max(0, .4 - j * .05); m.long = lerp(1.2, 1, j / 12); me.p = KN.mix(P(sink=8.6, lean=.32, near=(16, -7), head=(2, 6.6), feet=((-6, 0), (4, 0)), hang=G(30)), .5 - .5 * math.cos(j * .8)); me.tremble = int(j < 8); yield
            me.tremble = 0; m.bare = 0; c.each.remove(D); break
    yield from each(me.settle(10), ramp(m, 'long', m.long, 1, 9))
# ---- cursed b: the sheath: drawn in one step through them all; they fall as it goes home
def cursed_b(c, me, m, heavy=False, S_=1.0, key='auto'):
    if not heavy:                                    # the hilt, sheath and all, up into the belly
        keys.tap('light') if key else None; A = P(sink=5, lean=-.16, near=(5, -8), head=(-2, 1), hang=G(-18)); H = out_((22, -13), .3, 34); yield from me.play(Key(A, 7, -4, 'both', ang=0)); m.way.clear(); yield from me.play(Key(H, 3, 15, 'snap', ang=-10)); q = ahead_(c, 2, 56)[:1]
        for f in q: bite(c, f, me.f * 2, 0, .8, 9, stun=26, dmg=1, jolt=3); f.big and c.go(shard.shoved(f, 14 * me.f, 9)); f.show = None
        c.burst('dirt', me.x + 34, me.y, 9, 4, 2, 0, 50, lift=1); yield from me.play(Key(H, 5, 1)); yield from me.settle(8); return
    keys.tap('heavy') if key else None; A = P(sink=7, lean=.16, near=(10, -8), head=(1, 4), feet=((-9, 0), (6, 0)), hang=G(16)); yield from me.play(Key(A, 8, -5, 'both', ang=10)); yield from each(me.play(Key(A, 7)), ramp(m, 'slit', 0, 5, 6)); glint(c, lambda: (me.x + 13, me.y - 9), 8); yield from wait(3)
    m.drawn = 1; m.slit = 0; m.vis = m.new = 1; FAR = 112; q = [f for f in c.foes if not f.hidden and me.x < f.x < me.x + FAR and abs(f.y - me.y) < 15]; x0 = me.x; me.solid = False; L = dict(x=x0, t=None); quiet(q)
    def cut(sc, t):                                  # the way of the edge: a hair in the air, a row of thin scales that hang where it went; at the click they drop
        a, b = x0 + 16, L['x']; k = 0 if L['t'] is None else t - L['t']; px = {}
        if b - a < 4 or k > 12: return
        for x in range(round(a), round(b), 2):
            u = (x - a) / (b - a); y = -14 + 6 * (u - .5) + 1.5 * math.sin(math.pi * u); r = noise2(x, 3, 5)
            if L.get('hot') or r > .35: px[round(x - a), round(y + k * k * .12 * (.6 + r))] = 'W'; px[round(x - a) + 1, round(y + k * k * .12 * (.6 + r))] = 'W' if (x + t) % 23 < 5 or L.get('hot') else 'y'
        sc.put(Cell(ink(px) if L.get('hot') else px, True), a, me.y + 20, lift=20, shadow=False, z=4)
    def marked(f):                                   # on each the line of the cut, over his own body; he has not felt it yet
        s = 1 if f.y > me.y else -1
        def g(o): return {} if L['t'] else {(i, round(-o.high * .9 + s * i * .35) + j): 'W' if j == 0 else 'r' for i in range(-round(o.w * .9), round(o.w * .9) + 1) for j in (0, 1) if j == 0 or i % 3}
        return g
    c.each.append(cut); S = (6, 9, 11.8, 11.8, 11.8, 11.8, 11.8, 11.8, 11.5, 8); H = P(sink=5, lean=.5, near=(23, -9), head=(4, 2), feet=((-12, -1), (9, 0)), hang=G(44)); far = FAR / sum(S); c.dust(me.x, me.y, 8, 1); L['hot'] = 1; me.ang = m.olda = -10; done = set()
    for i, d in enumerate(S):
        me.p = A.mix(H, min(1, (i + 1) / 3)); me.ang = lerp(-10, -4, min(1, (i + 1) / 3)); me.x += d * far; L['x'] = me.x - 14; i % 2 == 0 and scar(c, me.x, me.y + 2, 8, 1, 50)
        for f in q:
            if f not in done and f.x < me.x: done.add(f); f.over.append(marked(f)); f.stunned = 0; f.held_ = True
        yield
    L['hot'] = 0; E = P(sink=6, lean=.12, near=(20, -16), head=(1, 3), feet=((-10, 0), (8, 0)), hang=G(20)); yield from me.play(Key(E, 5, 2, 'out', ang=-62)); keys.say('they fall as he sheathes it'); yield from wait(5)
    # the blade comes round low before him, over the back of his hand, its point to the mouth of the sheath
    for w, l in ((-40, 1), (4, .95), (52, .7), (100, .55), (140, .6)): me.p = me.p.mix(P(sink=5, lean=.02, near=(21, -13), head=(-1, 1), feet=((-9, 0), (8, 0)), hang=G(4)), .4); me.ang = m.olda = w; m.long = l; m.way.clear(); yield
    m.long = 1; m.drawn = 0; m.slit = 15; me.ang = m.olda = 4; IN = P(sink=4, lean=.02, near=(12, -9), head=(0, 1), feet=((-8, 0), (7, 0))); yield from each(me.play(Key(IN, 9, 0, 'both', ang=2)), ramp(m, 'slit', 15, 4, 9)); yield from wait(5); m.slit = 0; me.p = me.p.mix(P(sink=6, lean=.06, near=(10, -8), head=(0, 3)), .8); glint(c, lambda: (me.x + 11, me.y - 9), 9, 7); L['t'] = c.t; me.solid = True; me.anchor = 1
    for f in q: f.held_ = False; bite(c, f, .8, 2.6, 1.2, dmg=9 if not f.big else 6, wide=300, jolt=6, stun=30); scar(c, f.x, f.y + 1, 9, 1, 46); [c.burst('blood', f.x, f.y, f.high, 3, 2.4, a, 40, lift=1.6, life=18) for a in (20, 160)]
    yield from me.play(Key(P(sink=6, lean=.06, near=(10, -8), head=(0, 3)), 8, ang=2)); yield from me.settle(6); c.each.remove(cut)
# ---- cursed c: the seals: a paper on a foe and he is stone; all blows are written on it; torn off, they come at once and he flies
def cursed_c(c, me, m, heavy=False, S_=1.0, key='auto'):
    s = m.seal
    if not heavy:                                    # a back hand: the chain lags behind his arm, then cracks straight; the second one the other way
        up = (s['n'] if s else 0) % 2; keys.tap('light') if key else None; A = P(sink=3, lean=-.2, near=(6, -18) if up else (5, -7), head=(-2, 0), hang=G(-18)); H = out_((22, -14), 0, 34); a0, a1 = (-116, 6) if up else (64, -16)
        yield from each(me.play(Key(A, 4 if s else 7, -3, 'both', ang=a0)), ramp(m, 'whip', 0, 1.2 if up else -1.2, 4 if s else 7)); swipe(c, me, a0 * .7, a1, 26, 36, .8, (16, -12), 2, 5); m.way.clear(); yield from each(me.play(Key(H, 3, 5 if s else 11, 'snap', ang=a1)), ramp(m, 'whip', m.whip, -.25 if up else .25, 3)); m.way.clear()
        for f in ahead_(c, 2, 62)[:1]:
            if s and s['f'] is f: s['n'] += 1; s['hot'] = c.t; f.shake = 1; c.jolt = 2; [c.burst('stone', f.x + 8 * a, f.y, f.high * .7, 2, 1.4, 90 - 60 * a, 50, lift=1.4, shape='chip', rest=20, streak=0, life=20) for a in (-1, 1)]; slash_on(c, f, a1 + (30 if up else -30))
            else: bite(c, f, me.f * 1.6, 0, .7)
        yield from each(me.play(Key(H, 3, 0, ang=a1)), ramp(m, 'whip', m.whip, 0, 3))
        if s: s['f'].shake = 0
        else: yield from me.settle(7)
        return
    keys.tap('heavy') if key else None
    if not s:                                        # the open hand, flat, from his breast; the last paper of the chain goes
        A = P(sink=5, lean=-.24, near=(4, -13), head=(-2, 1), hang=G(-20)); H = out_((24, -14), .2, 34); yield from me.play(Key(A, 8, -4, 'both', ang=-20)); m.way.clear(); yield from me.play(Key(H, 2, 9, 'snap', ang=-4)); m.papers = 3; g = dict(x=me.x + 48); y = me.y
        def leaf(sc, t): px = {}; [fish(px, -8 - 6 * i, 2 * math.sin(i + t), 0, 6 - .7 * i, i * .8 + t * .5, 1.4) for i in range(1, 6)]; px = ink(px); px.update(slip((-6, 0), 8 * math.sin(t * 1.3), 13, 3.6, t)); sc.put(Cell(px, True), g['x'], y, lift=15, shadow=True, z=2)
        c.each.append(leaf); f = None
        for _ in range(20):
            q = [f for f in c.foes if not f.hidden and abs(f.y - y) < 13 and abs(f.x - g['x']) < f.w]
            if q: f = q[0]; break
            g['x'] += 6.5; yield
        c.each.remove(leaf)
        if not f: m.papers = 4; yield from me.settle(9); return
        f.way = None; f.held_ = True; s = m.seal = dict(f=f, n=0, t=c.t, hot=-9); f.flash = 2; c.jolt = 3; f.life_ += 50; f.stunned = 0; body = f.cell
        def cell():                                  # the grey climbs him from his feet; then not a hair of him moves
            q = s.setdefault('still', body()); k = (c.t - s['t']) / 7; Y = [y_ for _, y_ in q.px]; edge_ = max(Y) - (max(Y) - min(Y) + 1) * k; hard = s.setdefault('hard', stone(q.px)); px = {(X, Y_): hard[X, Y_] if Y_ > edge_ else v for (X, Y_), v in q.px.items()}
            for i in range(s['n']): px.update({(round(X), round(Y_)): 'k' for j in range(16 + 4 * i) for X, Y_ in [((-1) ** i * (4 + j * .55) + 2 * noise2(j // 3, i, 6), -f.high * 1.1 + 3 * i + j * .7 * (-1) ** (j // 4))] if (round(X), round(Y_)) in px})
            l = 17; big = min(1, (c.t - s['t'] + 1) / 3); px.update(slip((-1, -f.high * 1.5), 90 + 3 * (c.t - s['hot'] < 4) * math.sin(c.t * 2), l * big, 5, c.t, s['n'], 1)); return Cell(px, True)
        f.cell = cell; yield from me.play(Key(H, 5, 0)); yield from me.settle(6); return
    f = s['f']; n = s['n']; me.p = me.p; A = P(sink=2, lean=.16, near=(23, -13), head=(2, 0), feet=((-6, 0), (7, 0)), hang=G(18)); yield from me.play(Key(A, 6, 3, 'both', ang=-6)); t0 = c.t; del f.cell; st = dict(rip=0)
    def pull(t):                                     # the band is taut from his fist to the paper; it tears, and is home in his chain
        k = t - t0; h = me.hand(); a, b = (f.x - me.x, f.y - me.y - f.high * 1.1), (h[0] + 6, h[1] - 1); px = {}
        if k < 6: [px.__setitem__((round(lerp(b[0], a[0], j / 60)), round(lerp(b[1], a[1], j / 60) + math.sin(j * .4 + t * 2) * .7)), 'W' if j % 6 else 'r') for j in range(61)]
        elif k < 13: u = (k - 5) / 8; px.update(slip((lerp(a[0], b[0], u), lerp(a[1], b[1], u) - 14 * math.sin(math.pi * u)), 90 + 150 * u, 17, 5, t, n, 1))
        return ink(px)
    still = s['still']; f.cell = lambda: Cell({**stone(still.px), **slip((-1, -f.high * 1.5), 90 + 4 * math.sin(c.t * 2.4), 17, 5, c.t, n, 1)}, True) if c.t - t0 < 6 else type(f).cell(f); D = lone(c, me, pull, 3, 14, False)
    yield from me.play(Key(P(sink=5, lean=-.2, near=(14, -14), head=(-2, 1), feet=((-9, 0), (7, 0)), hang=G(-20)), 6, -3, 'into', ang=-20)); del f.cell; m.seal = None; me.p = me.p.mix(P(sink=4, lean=-.34, near=(3, -18), head=(-4, 0), feet=((-9, 0), (8, 0)), hang=G(-34)), .8); me.ang = -70; f.held_ = False; x0 = f.x
    for i in range(n): slash_on(c, f, (-34, 28, -82)[i % 3], 24, 7)
    c.wounds = []; splash(c, f.x, f.y, f.high, 0, 1.8, 300); f.flash = 3; c.jolt = 7; f.shake = 1; [c.burst('stone', f.x, f.y, f.high, 5, 3, a, 60, lift=2, shape='chip', rest=40, streak=0, life=30) for a in (20, 90, 160)]; yield; yield; yield
    f.shake = 0; f.grip = True; got = set(); v = 3 + 2.1 * n; m.papers = 4; scar(c, x0, f.y + 1, 14, 1, 50); sod(c, x0, f.y, 9, 9); REC = P(sink=4, lean=-.2, near=(8, -16), head=(-2, 0), feet=((-9, 0), (8, 0)), hang=G(-24)); p0 = me.p
    def wake(sc, t):
        w = {}
        for j in range(12): fish(w, -9 - 5 * j, (j % 4 - 1.5) * (4 + .5 * j), 0, 9 - .6 * j, .2 * j + t * .3, 1.7)
        sc.put(Cell(ink(w), True), f.x, f.y - 1, lift=f.lift + f.high, shadow=False, z=1)
    c.each.append(wake)
    for i in range(13):
        f.x += min(11, v); v *= .83; f.lift = 0 if f.big else 5 + 5 * math.sin(math.pi * min(1, i / 11)); f.stunned = 9; me.p = p0.mix(REC, min(1, i / 8)); i % 2 or scar(c, f.x - 6, f.y + 1, 8, 1, 50)
        for o in c.foes:
            if o is not f and not o.hidden and o not in got and abs(o.x - f.x) < 18 + o.w * .4 and abs(o.y - f.y) < 17: got.add(o); bite(c, o, 4, 3.2, 1.1, vy=1.1 * (1 if o.y > f.y else -1), dmg=2 + n, jolt=5)
        if f.x > 158 or v < 2: break
        yield
    [slash_on(c, f, (-34, 28, -82)[i % 3], 24, 5) for i in range(n)]; c.each.remove(wake); c.each.remove(D); f.grip = None; f.lift = 0; f.vx = f.vy = 0; f.stunned = 30; f.shake = 1; c.go(falls(c, f, 3)); yield from me.settle(9)
def falls(c, f, n, way=.25):                         # a big one that dies: he shakes where he stands, then lies in parts
    for i in range(n): f.vx = 0; yield
    if not f.hidden: f.shake = 0; f.flash = 0; f.stunned = 0; x, y = f.x, f.y; shatter(c, f, 13, 1.6, None, 1.1, 26, 3, way); c.jolt = 5; sod(c, x, y, 14, 9); c.burst('steel', x, y, f.high, 5, 2, lift=2, shape='shard', rest=20, streak=0, life=22)
def slash_on(c, f, a, l=17, n=5):                    # a blow laid over him: a white sliver, bowed, thin at both ends
    t0 = c.t; f_ = f
    def d(sc, t):
        k = t - t0; px = {}
        if k >= n: c.each.remove(d); return
        for i in range(-l, l + 1):
            w = 2.4 * (1 - (i / l) ** 2) * (1 - k / n)
            for j in range(-3, 4):
                if abs(j) <= w: X, Y = on((0, 0), a, i, j - 3 * (1 - (i / l) ** 2)); px[round(X), round(Y)] = 'W'
        sc.put(Cell(ink(px), True), f_.x, f_.y + 3, lift=f_.high + f_.lift + 3, shadow=False, z=6)
    c.each.append(d)
# ---- mecha a: a tap a sword, they stand up behind him with a click; then they come down in a row before him, the last raised first, each a step further, and pin whom they meet
def mecha_a(c, me, m, heavy=False, S_=1.0, key='auto'):
    if not heavy:                                    # one long sweep over the ground, from behind him round to the far side
        keys.tap('light') if key else None; lay = lambda w: math.degrees(math.atan2(.42 * sin(w), cos(w))); A = P(sink=6, lean=-.1, near=(6, -7), head=(-1, 2), hang=G(-18)); H = out_((21, -11), .8, 34); yield from me.play(Key(A, 7, -3, 'both', ang=lay(122))); p0 = me.p; x0 = me.x; m.way.clear(); swipe(c, me, 118, -40, 32, 45, .42, (13, -9), 3, 7, 3, 12)
        for j in range(3): u = (.45, .85, 1)[j]; me.p = p0.mix(H, u); me.x = x0 + 9 * u; me.ang = m.olda = lay(lerp(122, -40, u)); m.way.clear(); yield
        [bite(c, f, me.f * 1.8, 0, .8, vy=-.6, dmg=2, jolt=3) for f in ahead_(c, 4, 56, 18)[:3]]; scar(c, me.x + 42, me.y + 1, 9, me.f, 36); scar(c, me.x + 26, me.y + 12, 8, me.f, 36); yield from me.play(Key(H, 5, 1, ang=lay(-44))); yield from me.settle(8); return
    n = getattr(m, 'want', 4); up = [0, 1, 2, 3][:n]
    for i in up:                                     # his arm flings each up behind him; click, a glint on its point
        keys.tap('heavy') if key else None; m.four[i] = 0; T1 = P(sink=2, lean=-.16, near=(6, -19), head=(-1, 0), hang=G(-16 - 6 * i)); T0 = P(sink=5, lean=.04, near=(13, -11), head=(0, 2), hang=G(-10))
        yield from each(me.play(Key(T1, 2, -1, 'out')), ramp(m_four(m, i), 'v', 0, 1, 2)); q, b = UP[i]; glint(c, lambda q=q, b=b: (me.x + q[0] + cos(b) * 36, me.y + q[1] + sin(b) * 36), 6); c.jolt = 1; yield from me.play(Key(T0, 3 if i < n - 1 else 4, 0, 'both'))
    DOWN = P(sink=6, lean=.26, near=(21, -7), head=(3, 3), feet=((-8, 0), (9, 0)), hang=G(34)); W = P(sink=1, lean=-.26, near=(5, -23), head=(-3, 0), feet=((-8, 0), (6, 0)), hang=G(-30)); yield from me.play(Key(W, 4, -3, 'both')); x0, y0 = me.x, me.y; out = []
    def one(s):
        def d(sc, t):
            k = t - s['t']; q, b = UP[s['i']]
            if k < 0: return
            X1 = s['X']; dy = s['dy']
            if k < 5:                                # over his head in one bow, its point turning down
                px = {}
                for j in (3, 2, 1, 0):
                    u = max(0, min(1, (k + 1 - j * .33) / 5)); e = u ** 1.3; x, h = lerp(q[0], X1, e), lerp(-q[1], 36, e) + 9 * math.sin(math.pi * e); a = lerp(b, 88 + s['a'], e)
                    if j: [fish(px, x + cos(a) * r, -h + sin(a) * r, a - 90, 7 - j, .3 * j, 1.7) for r in range(6, 38, 5)]
                    else: px = ink(px); px.update({w: 'W' if v in 'yb' and k > 1 else v for w, v in sword((x, -h), a, .95, t, True, 38).items()})
                sc.put(Cell(px, True), x0, y0 + dy + 1, lift=-0, shadow=False, z=3)
            else:                                    # it stands in the turf, shivers, and is gone home, scale by scale from the hilt
                w = s['a'] + (6 * math.sin(k * 2.4) * math.exp(-.35 * (k - 5))); g = 1 if s['off'] is None else 1 - (t - s['off']) / 9
                if g <= 0: return
                a = 90 + w; tip = (0, 4); at = (tip[0] - cos(a) * 36, tip[1] - sin(a) * 36); px = {p_: v for p_, v in sword(at, a, .95, t, k < 9, 38).items() if p_[1] < 1 + (p_[0] % 3 == 0)}; sc.put(Cell(ms.part(px, (0, 0), -90, g, t), True), x0 + X1, y0 + dy, shadow=False, z=1)
        return d
    for j, i in enumerate(reversed(up)):
        s = dict(i=i, t=c.t + 1, X=26 + 23 * j, dy=(3, -4, 3, -4)[j], a=(7, -6, 8, -5)[j], off=None); out.append(s); s['d'] = one(s); c.each.append(s['d']); m.four[i] = 2
        def lands(s=s, j=j):
            yield from wait(5); x, y = x0 + s['X'], y0 + s['dy']; sod(c, x, y, 7, 7); scar(c, x, y + 1, 9, 1, 50); c.jolt = 4 + j // 2
            for f in c.foes:
                if not f.hidden and abs(f.x - x) < 11 + f.w * .5 and abs(f.y - y) < 12: f.way = None; dies = f.big and f.hits + 3 >= f.life_; f.life_ += 50 * dies; f.big and s.update(f=f, dies=dies or s.get('dies')); bite(c, f, 0 if f.big else .6, 0, .5 if j > 1 else .8, dmg=3, jolt=5 + j // 2, stun=34, star=not f.big); f.shake = f.big
        c.go(lands()); yield from me.play(Key(DOWN if j == 0 else P(sink=6 - j % 2 * 1.5, lean=.26 - .05 * (j % 2), near=(21, -7 - 3 * (j % 2)), head=(3, 3), feet=((-8, 0), (9, 0)), hang=G(34)), 3 if j else 4, 2 if j == 0 else 0, 'snap'))
    yield from me.play(Key(DOWN, 13 if any(s.get('dies') for s in out) else 9))
    for f in {id(s['f']): s['f'] for s in out if s.get('f')}.values(): f.shake = 0; c.go(falls(c, f, 1)) if any(s.get('dies') for s in out if s.get('f') is f) else None
    for s in out: s['off'] = c.t; m.four[s['i']] = -2; c.go(each(wait(9), ramp(m_four(m, s['i']), 'v', -2, -1, 9)))
    m.new = 0; yield from me.settle(10); [c.each.remove(s['d']) for s in out]
class m_four:                                        # one place of m.four as an attribute, for ramp
    def __init__(s, m, i): object.__setattr__(s, 'q', (m, i))
    def __setattr__(s, _, v): s.q[0].four[s.q[1]] = v
# ---- mecha b: the blade heats by itself, plate after plate; struck at white it goes through all before him; held too long it boils over on him
def fan_fire(c, me, a0, a1, R, sq, at, n=3, life=12):      # a half moon of heat over the ground: white at the edge that runs, sand, orange, red behind it, torn; it rots to smoke from its tail
    t0 = c.t; x0, y0 = me.x, me.y; f = 1 if a1 > a0 else -1
    def d(sc, t):
        k = t - t0; px = {}
        if k > life: c.each.remove(d); return
        A = lerp(a0, a1, min(1, (k + 1) / n)); m = round(abs(A - a0) * R / 40)
        for i in range(m + 1):
            a = lerp(a0, A, i / max(1, m)); back = abs(A - a) / 150 + max(0, k - n) * .13; w = R * .52 * max(0, 1 - back * .75) * (.55 + .45 * min(1, i / max(1, m) * 3))
            for j in range(round(w)):
                z = j / max(1, w) * .75 + back * .7 + (soft(a * .5, j * .8 + k * 3, 3) - .5) * .75
                if z < 1: r = R - j; X, Y = round(at[0] + cos(a) * r), round(at[1] + sin(a) * r * sq); px[X, Y] = 'W' if z < .3 else 's' if z < .55 else 'o' if z < .8 else 'r'
        sc.put(Cell(body_scale.clear_at(ink(px) if k < life - 3 else px, me, x0 - me.x, 0), True), x0, y0 + 12, lift=12, shadow=False, z=3)
    c.each.append(d)
def mecha_b(c, me, m, heavy=False, S_=1.0, key='auto'):
    if not heavy:                                    # up from below, edge first
        keys.tap('light') if key else None; A = P(sink=6, lean=.04, near=(8, -5), head=(0, 3), hang=G(-10)); H = P(sink=0, lean=.04, near=(20, -20), head=(2, -2), feet=((-7, 0), (8, 0)), hang=G(-30)); yield from me.play(Key(A, 7, -3, 'both', ang=78)); m.way.clear(); swipe(c, me, 74, -62, 34, 48, 1, (13, -11), 2, 6)
        yield from me.play(Key(H, 3, 10, 'out', ang=-60)); [bite(c, f, me.f * 1.2, 2.4, .8, dmg=2, jolt=3) for f in ahead_(c, 4, 58)[:1]]; scar(c, me.x + 38, me.y + 1, 9, me.f, 36); m.way.clear(); yield from me.play(Key(H, 5, 0, ang=-66)); yield from me.settle(8); return
    keys.tap('heavy') if key else None; go = getattr(m, 'go', 25); G0 = P(sink=5, lean=-.12, near=(18, -11), head=(-3, 2), feet=((-9, 0), (6, 0)), hang=G(-20)); yield from me.play(Key(G0, 6, -3, 'both', ang=-68)); tip = lambda u: (me.x + me.hand()[0] + cos(me.ang) * 46 * u, me.y, -me.hand()[1] - sin(me.ang) * 46 * u)
    for i in range(30):
        if i == go: break
        h = m.heat = min(3, (i + 1) / 8); q = int(h); me.p = P(sink=5 + .35 * h + .3 * math.sin(i * .8), lean=-.12 - .03 * h, near=(18, -11), head=(-3, 2 + .3 * h), feet=((-9, 0), (6, 0)), hang=G(-20 - 6 * h)); me.tremble = int(i > 24)
        if i in (8, 16, 23): c.jolt = 1 + q; x, y, u = tip(.3 * q); [c.burst('ember', x, y, u, 3 + 2 * q, 2, a, 50, lift=1.4, life=16) for a in (150, 40)]; i == 23 and (glint(c, lambda: (tip(.7)[0], me.y - tip(.7)[2]), 11, 7), c.lit(me.x + 22, me.y + 2, 34, 5))
        if i % (5 - q) == 0 and i > 5: x, y, u = tip(.35 + .5 * noise2(i, 1)); c.puff(x - 5, y, u + 3, 2.4 + q, 'WWyyb', 15, vx=-.5, vu=.9)
        yield
    me.tremble = 0; hot = m.heat
    if go is not None:                               # struck: how hot it was is how far it goes
        R = 40 + 9 * hot; keys.tap('heavy') if key else None; yield from me.play(Key(P(sink=3, lean=-.28, near=(9, -21), head=(-4, 0), feet=((-9, 0), (6, 0)), hang=G(-32)), 4, -3, 'both', ang=-112)); H = out_((22, -10), 1.2, 44); p0 = me.p; x0 = me.x; m.way.clear(); lay = lambda w: math.degrees(math.atan2(.46 * sin(w), cos(w))); fan_fire(c, me, -86, 74, R, .46, (14, -9))
        for j in range(3): u = (.4, .8, 1)[j]; me.p = p0.mix(H, u); me.x = x0 + 11 * u; me.ang = m.olda = lay(lerp(-86, 72, u)); m.way.clear(); yield
        c.jolt = 7
        for f in c.foes:
            if not f.hidden and -6 < f.x - me.x < R + 14 and abs(f.y - me.y) < 26: f.way = None; f.burn = 2; bite(c, f, 2.6, 1.8, .9, vy=.5 * (1 if f.y > me.y else -1), dmg=9 if hot > 2.5 else 3, jolt=7)
        for w in (-60, -25, 10, 45): X, Y = me.x + 14 + cos(w) * R * .8, me.y + sin(w) * R * .4; c.scorch(X, Y, 7); [c.burst('ember', X, Y, 2, 4, 2.4, 20, 90, lift=1.8, life=22)]; c.puff(X, Y, 4, 5, 'WWyyb', 24, vu=.6, wait=3 + int(w) % 4)
        yield from each(me.play(Key(H, 8, 1)), ramp(m, 'heat', hot, .9, 8)); yield from each(me.settle(10), ramp(m, 'heat', .9, 0, 9)); m.heat = 0; return
    keys.say('too long: it boils over on him'); me.flash = 3; c.jolt = 6; h = me.hand(); X = me.x + h[0] + 8; [c.puff(X + 14 * noise2(i, 1) - 7, me.y + 1, 14 + 16 * noise2(i, 2), 5 + 5 * noise2(i, 3), 'WWyyb', 20 + int(10 * noise2(i, 4)), vx=3.4 * noise2(i, 5) - 2.2, vu=.4 + 1.6 * noise2(i, 6), wait=i // 4) for i in range(13)]; [c.burst('ember', X, me.y, 22, 6, 3, a, 80, lift=2, life=22) for a in (30, 150, 270)]; c.scorch(me.x + 16, me.y + 1, 12); m.heat = 1.2
    O = P(sink=7, lean=-.36, near=(12, -5), far=(-8, -5), head=(-4, 5), feet=((-4, 0), (10, 0)), hang=G(-36)); yield from me.play(Key(O, 4, -9, 'snap', ang=38))
    for i in range(9): me.p = O.mix(P(sink=7.6, lean=-.3, near=(12, -4), far=(-8, -4), head=(-3, 6), feet=((-4, 0), (10, 0)), hang=G(-24)), .5 - .5 * math.cos(i * .6)); m.heat = max(0, 1.2 - i * .1); me.tremble = int(i < 7); i % 4 == 0 and i < 13 and c.puff(me.x + 4 * (i % 3), me.y + 1, 16, 4, 'WWyyb', 18, vu=.8); yield
    me.tremble = 0; m.heat = 0; yield from me.settle(9)
# ---- mecha c: two swords crossed: a blow that lands on them goes out again as a cross, through him and all behind
def mecha_c(c, me, m, heavy=False, S_=1.0, key='auto'):
    if not heavy:
        keys.tap('light') if key else None; A = P(sink=3, lean=-.18, near=(9, -13), head=(-2, 0), hang=G(-18)); H = out_((21, -13), 0, 34); yield from each(me.play(Key(A, 7, -3, 'both', ang=-14)), ramp(m, 'spread', 0, -.7, 7)); swipe(c, me, -52, 28, 34, 42, 1, (16, -12), 2, 5); swipe(c, me, 52, -28, 34, 42, 1, (16, -12), 2, 5); m.way.clear(); yield from each(me.play(Key(H, 3, 10, 'snap', ang=0)), ramp(m, 'spread', -.7, 2.5, 3, 'line')); m.way.clear(); [bite(c, f, me.f * 2, 0, .9, dmg=2, jolt=3) for f in ahead_(c, 4, 58)[:1]]; scar(c, me.x + 34, me.y + 1, 8, me.f, 36)      # they cut through each other and stand open on the far side
        yield from me.play(Key(H, 5, 1)); m.spread = .22; yield from each(me.settle(8), ramp(m, 'spread', .22, 0, 8)); return
    keys.tap('heavy') if key else None; H = P(sink=5, lean=-.1, near=(15, -14), head=(-2, 2), feet=((-9, 0), (6, 0)), hang=G(-20)); m.struck = None; yield from each(me.play(Key(H, 5, -2, 'both', ang=0)), ramp(m, 'spread', 0, -.25, 5)); m.lens = 1; glint(c, lambda: (me.x + 29, me.y - 14), 8)
    for i in range(16):
        if m.struck: break
        me.p = P(sink=5 + .3 * math.sin(i * .6), lean=-.1, near=(15, -14), head=(-2, 2), feet=((-9, 0), (6, 0)), hang=G(-20)); yield
    if not m.struck:                                 # nobody struck: they spring apart, he stands open
        m.lens = 0; keys.say('nobody struck: he stands open'); O = P(sink=7, lean=-.3, near=(9, -4), far=(-9, -6), head=(-4, 5), feet=((-9, 0), (6, 0)), hang=G(-34)); m.fell = 1; t0 = c.t; h = me.hand(); x0 = me.x; back = [None]; glint(c, lambda: (x0 + 29, me.y - 14), 9, 5); c.burst('spark', x0 + 29, me.y, 14, 8, 2.4, 90, 160, lift=1.4, life=14)
        def falls(sc, t):                            # one is sprung out of his hand, turns over once and stands in the turf before him
            k = t - t0; e = min(1, k / 9); g = 1 if back[0] is None else 1 - (t - back[0]) / 8
            if g <= 0: return
            a = lerp(-52, 448, e) if k < 9 else 88 + 6 * math.sin(k * 2) * math.exp(-.3 * (k - 9)); mid = (lerp(24, 42, e), lerp(-20, -15, e) - 26 * math.sin(math.pi * e)); q = on(mid, a, -20); px = {p: v for p, v in sword(q, a, 1, t, k < 9, 40).items() if k < 9 or p[1] < 2}
            if k == 9: sod(c, x0 + 42, me.y, 6, 5); scar(c, x0 + 42, me.y + 1, 8, 1, 40); c.jolt = 2
            sc.put(Cell(ms.part(px, (42, 0), -90, g, t), True), x0, me.y + 1, lift=1, shadow=False, z=2)
        c.each.append(falls); yield from me.play(Key(O, 4, -6, 'snap', ang=18)); c.dust(me.x, me.y, 6, -1)
        for i in range(16): me.p = O.mix(P(sink=7.6, lean=-.22, near=(10, -4), far=(-9, -5), head=(-3, 6), feet=((-9, 0), (6, 0)), hang=G(-24)), .5 - .5 * math.cos(i * .6)); me.tremble = int(i < 5); yield
        me.tremble = 0; back[0] = c.t; yield from me.play(Key(P(sink=4, lean=.1, near=(17, -9), head=(1, 1)), 6, 3, 'both', ang=-14)); yield from wait(2); m.fell = 0; m.new = .3; c.each.remove(falls); m.spread = -.6; yield from each(me.settle(9), ramp(m, 'spread', -.6, 0, 9)); return
    f = m.struck; c.jolt = 6; X0 = me.x + 29; glint(c, lambda: (X0, me.y - 14), 14, 8); f.held_ = True; p0 = me.p
    for i in range(4):                               # steel on steel: they lean on each other
        [c.burst('spark', X0, me.y + 2, 14, 5, 3.4, a, 30, lift=1, life=14) for a in (-35, 45, 140)]; me.p = p0.mix(P(sink=7, lean=-.2, near=(13, -13), head=(-3, 3), feet=((-10, 0), (6, 0)), hang=G(-26)), (i + 1) / 4); me.x -= .7; m.lens = i % 2 == 0; f.show = 'hit'; f.held_ = True; yield
    m.lens = 1; f.held_ = False; f.show = None; f.shake = 0; f.stunned = 30; yield from each(me.play(Key(P(sink=6, lean=-.2, near=(11, -13), head=(-3, 2), feet=((-9, 0), (6, 0)), hang=G(-26)), 4, -3, 'out')), ramp(m, 'spread', -.25, -.9, 4)); yield from wait(1); g = dict(x=X0 + 13, k=0); got = set()
    def cross(sc, t):                                # the cross itself, as tall as he: two bowed blades of scales, white at their front, torn behind
        k = g['k']; px = {}; z = .4 + 1.0 * (1 - (1 - min(1, k / 11)) ** 1.6); n = 25
        if k <= 0: return
        for s in (1, -1):
            for i in range(n + 1):
                u = i / n * 2 - 1; x, y = u * 13 * z + 4.5 * (1 - u * u), s * u * 21 * z
                if k > 9 and noise2(i // 2, s + 2, 3) < (k - 9) / 8: continue
                for j in (3, 2, 1): noise2(i, j, t) > .35 and i % 2 == 0 and fish(px, x - 5.5 * j, y * (1 - .05 * j), 0, 7.5 - j, j * .6 + i, 1.5)
                px.update({(round(x) + p, round(y) + q): 'W' if p > -2 else 'y' for p in range(-3, 2) for q in (0, 1)})
        sc.put(Cell(ink(px), True), g['x'], me.y + 10, lift=25, shadow=False, z=4)
    c.each.append(cross); S = P(sink=3, lean=.26, near=(23, -13), head=(4, 0), feet=((-9, 0), (9, 0)), hang=G(40)); c.go(each(wait(3), ramp(m, 'spread', -.9, 1, 3, 'into')))
    def goes():
        for i in range(18):
            g['k'] += 1; g['x'] += 7.4 if i < 13 else 4
            z = .4 + min(1, i / 11)
            if i % 2 == 0 and i < 15: [(scar(c, g['x'] - 2, me.y + 1 + s * 8 * z, 6 + round(3 * z), 1, 50), c.burst('dirt', g['x'], me.y + s * 8 * z, 2, 3, 2.2, 160, 60, lift=1.8, shape='chip', rest=16, glow=False)) for s in (1, -1)]
            for o in c.foes:
                if not o.hidden and o not in got and abs(o.x - g['x']) < 10 + o.w * .5 and abs(o.y - me.y) < 17: got.add(o); bite(c, o, 2.8, 1.6, 1.2, vy=.5 * ((o.y > me.y) - (o.y < me.y)), dmg=9, jolt=6)
            yield
        c.each.remove(cross)
    c.go(goes()); yield from me.play(Key(S, 3, 9, 'snap', smear=True)); m.lens = 0; yield from me.play(Key(S, 7, 1)); yield from each(me.settle(9), ramp(m, 'spread', 1, 0, 9))
# ---- the strips: the mob comes, light held learns it, a light, the heavy, back where he began
STATE = dict(bare=0, turnn=0, mad=0, round=0, axes=2, long=1, drawn=0, slit=0, papers=4, whip=0, heat=0, spread=0, fell=0, lens=0, seal=None, struck=None)
def come(c, x, y, kind, to, speed=2.6, life=4): f = Mob(c, x, y, kind, 'left' if x > to[0] else 'right'); f.free = True; f.way = to; f.speed = speed; f.life_ = life; return f
def go_to(f, x, y, speed=2.0): f.way = (x, y); f.speed = speed
def off(t, speed=3.4, y=44): t.free = t.flee = True; t.stunned = 0; t.way = (220, y); t.speed = speed      # the teacher goes, the grass is free for the heavy
def course(key, X, T, more, say, act, leave=False, Y=70, off=(212, 46), pace=2.4):
    kind, fn = key[:-2], SKILL[key]
    def scene_(level):
        ms.wear(level); ms.LOOP[0] = 115;         SHAPES[kind], FORMS[kind], SKILL[kind] = SHAPES[key], FORMS[key], fn; (tx, ty), (fx, fy) = T; c, me, m, F = shard.stage_(level, [(fx, fy, kind), *more], x=X, y=Y); [setattr(m, n, v) for n, v in STATE.items()]; t = F[0]; t.way = (tx, ty); t.speed = 1.6
        for f in F: f.life_ = 99 if f.big else 4
        def end():
            yield from me.play(Key(me.rest, 4, how='both', ang=me.restang, ang2=me.restang2)); d = X - me.x
            if abs(d) > 44: keys.stick(1 if d > 0 else -1); yield from shard.turned(me, m, 'right' if d > 0 else 'left', False) or (); yield from me.go(d, Y - me.y, run=True, speed=5); keys.stick(); yield from shard.turned(me, m, 'right')
            elif abs(d) > 1: c.go(shard.back(me, me.x, X, max(10, round(abs(d) / 3))))
            yield from me.settle(max(9, round(abs(d) / 3) if abs(d) <= 44 else 9)); yield from me.stand(8)
        def go():
            keys.say(say[0]); yield from me.stand(4); t.show = 'wind'; yield from wait(3); yield from shard.learn(c, me, m, t, True); t.show = t.way = None; take(me, m, key); keys.say(say[1])
            if leave: t.free = t.flee = True; t.stunned = 0; t.way = off; t.speed = pace
            yield from me.play(Key(me.rest, 5, 0, 'both', ang=me.restang, ang2=me.restang2)); yield from act(c, me, m, F, lambda *a, **k: fn(c, me, m, *a, **k), say[2:]); yield from end()
        return film(c, go())
    return scene_
def act_ba(c, me, m, F, do, say):
    yield from do(); yield from do(); go_to(F[1], me.x + 32, 82, 3); go_to(F[2], me.x + 44, 50, 3); come(c, -14, 62, 'skeleton', (12, 62), 3); yield from do(); keys.say(say[0]); off(F[0], 4); yield from wait(3); yield from do(True)
def act_bb(c, me, m, F, do, say):
    yield from do(); keys.say(say[0]); off(F[0]); go_to(F[1], me.x + 32, 79, 3.4); F[1].life_ = 3; F[2].life_ = 7; go_to(F[2], me.x + 58, 64, 2); come(c, -14, 62, 'crab', (me.x - 28, 64), 3); G_ = come(c, 196, 72, 'skeleton', (156, 74), 1.6, 5); yield from do(True); keys.say(say[1]); go_to(G_, 160, 74, 2); yield from do(); yield from do(); yield from do(); yield from do(); yield from wait(3)
def act_bc(c, me, m, F, do, say):
    O = come(c, 196, 70, 'ogre', (116, 68), 2.4, 5); yield from do(); off(F[0], 4.4, 40); go_to(F[1], 130, 88, 2.4); go_to(F[2], 136, 52, 2); keys.say(say[0]); yield from me.play(Key(me.rest, 7, -10, 'both')); yield from do(True)
def act_bcm(c, me, m, F, do, say): off(F[0], 4); quiet(F[1:]); yield from wait(8); keys.say(say[0]); yield from do(True)
SKILL.update(berserker_a=berserker_a, berserker_b=berserker_b, berserker_c=berserker_c)
B_ = ((92, 66), (100, 62)); M_ = ((124, 84, 'crab'), (136, 54, 'crab')); L_ = 'hold light on a berserker: '
SCENES = dict(berserker_a=course('berserker_a', 50, ((98, 60), (106, 58)), M_, (L_ + 'its great axe', 'light: each blow that lands: faster', 'heavy: a turn for each blow landed'), act_ba, Y=62),
    berserker_b=course('berserker_b', 40, B_, M_, (L_ + 'its two-headed axe', 'light: one head, from below', 'heavy: into himself: his hide flies off', 'red: each light is two blows, till it is back'), act_bb, Y=66),
    berserker_c=course('berserker_c', 36, ((90, 67), (98, 64)), M_, (L_ + 'both axes', 'light: one axe, then the other', 'heavy: an axe thrown, it stays in one'), act_bc), berserker_c_miss=course('berserker_c', 36, ((90, 67), (98, 64)), ((60, 50, 'crab'), (150, 50, 'crab')), (L_ + 'both axes', 'heavy: an axe thrown, it stays in one', 'heavy: an axe thrown, it stays in one'), act_bcm))
LEVELS = {n: (2,) for n in SCENES}
def act_ca(c, me, m, F, do, say): F[1].life_ = 15; go_to(F[1], 82, 74, 5); go_to(F[2], 118, 62, 4); come(c, 200, 58, 'skeleton', (168, 74), 1.6); yield from wait(5); yield from do(); keys.say(say[0]); quiet(F[1:]); go_to(F[1], 92, 72, 2); yield from do(True)
def act_cb(c, me, m, F, do, say): yield from do(); keys.say(say[0]); off(F[0], 4.6, 40); go_to(F[1], 62, 74, 2.6); go_to(F[2], 118, 74, 2); F[3].life_ = 6; F[3].keep = 8; go_to(F[3], 88, 64, 3); come(c, 60, 40, 'skeleton', (74, 48), .8); yield from wait(4); yield from do(True)
def act_cc(c, me, m, F, do, say):
    F[1].life_ = 99; go_to(F[1], 96, 71, 1.6); yield from do(); keys.say(say[0]); off(F[0], 4.6, 40); go_to(F[1], 86, 71, 2); go_to(F[2], 128, 80, 1); go_to(F[3], 140, 62, 1); yield from do(True); keys.say('each blow is written on it'); f = m.seal['f']; yield from me.play(Key(me.rest, 4, max(0, f.x - 52 - me.x), 'both')); yield from do(); yield from do(); yield from do(); keys.say('heavy again: torn off, all at once'); quiet(F[2:]); yield from do(True)
def act_ma(c, me, m, F, do, say):
    off(F[0], 4, 40); F[1].life_ = F[2].life_ = 5; go_to(F[1], me.x + 42, 82, 3); yield from do(); go_to(F[1], me.x + 25, 82, 3); go_to(F[2], me.x + 50, 73, 3); come(c, 192, 80, 'crab', (me.x + 74, 82), 3.2, 3); O = come(c, 214, 74, 'ogre', (me.x + 100, 74), 3, 3); keys.say(say[0]); m.want = 2; yield from do(True); keys.say(say[1]); m.want = 4; go_to(O, me.x + 92, 74, 2); yield from do(True)
def act_mb(c, me, m, F, do, say):
    off(F[0], 4, 40); F[1].life_ = 99; go_to(F[1], me.x + 42, 74, 3); yield from do(); F[1].life_ = 4; go_to(F[1], me.x + 48, 82, 1.4); go_to(F[2], me.x + 40, 52, 2.4); come(c, 200, 70, 'ogre', (me.x + 66, 66), 3.4, 3); keys.say(say[0]); m.go = 25; yield from do(True); come(c, 190, 74, 'skeleton', (me.x + 66, 72), 1.8); keys.say(say[1]); m.go = None; yield from do(True)
def act_mc(c, me, m, F, do, say):
    off(F[0], 4, 40); F[1].life_ = 5; go_to(F[1], me.x + 40, 76, 3); yield from do(); keys.say(say[0]); f = come(c, 196, 69, 'ogre', (me.x + 44, 69), 4, 5); go_to(F[1], me.x + 72, 84, 2); go_to(F[2], me.x + 92, 60, 2); yield from wait(9)
    def foe(): yield from wait(5); f.way = None; yield from f.strike(lambda: setattr(m, 'struck', f), 10, 8)
    c.go(foe()); yield from do(True); quiet(F); come(c, 196, 74, 'skeleton', (me.x + 70, 72), 2); yield from do(True)
SKILL.update(cursed_a=cursed_a, cursed_b=cursed_b, cursed_c=cursed_c, mecha_a=mecha_a, mecha_b=mecha_b, mecha_c=mecha_c); C_ = ((84, 66), (94, 62)); D_ = ((120, 82, 'crab'), (138, 56, 'crab')); M1 = ((104, 68), (114, 62)); M2 = ((132, 84, 'crab'), (142, 56, 'crab')); K_ = 'hold light on a cursed one: '; N_ = 'hold light on a mecha: '
SCENES.update(cursed_a=course('cursed_a', 36, C_, D_, (K_ + 'its blade', 'light: a thrust', 'heavy: three cuts, each reaches further'), act_ca, True, Y=66, pace=3.6), cursed_b=course('cursed_b', 30, ((80, 66), (90, 62)), ((104, 88, 'crab'), (152, 82, 'crab'), (126, 58, 'ogre')), (K_ + 'its sheath', 'light: the hilt, in the belly', 'heavy: one step through all of them'), act_cb), cursed_c=course('cursed_c', 30, ((80, 66), (90, 62)), ((126, 72, 'ogre'), (150, 84, 'crab'), (158, 58, 'crab')), (K_ + 'its seals', 'light: the band of papers cracks', 'heavy: who wears the paper is stone'), act_cc),
    mecha_a=course('mecha_a', 42, ((100, 72), (110, 68)), ((128, 86, 'crab'), (140, 60, 'crab')), (N_ + 'four swords', 'light: a long low sweep', 'heavy, twice: two swords come down', 'heavy, four times: four, and further'), act_ma, Y=77), mecha_b=course('mecha_b', 46, M1, M2, (N_ + 'the hot blade', 'light: up from below', 'heavy: it heats. at white: heavy', 'heavy, and waited too long'), act_mb), mecha_c=course('mecha_c', 46, M1, M2, (N_ + 'crossed swords', 'light: they shut on one', 'heavy: a blow on them flies on as a cross'), act_mc))
LEVELS = {n: (2,) for n in SCENES}
