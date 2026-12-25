# shape_e.py: what the Shard learns from beekeeper, skeleton, hag, three ideas each (scratch/alien/brief9.txt); a scene an idea, level 2; python3 build.py shape_e [regex]
import moves, shard, metal_scale as ms, scale, mob, keys, math, random
from shard import *
from shard import stage
from metal_scale import poly, build, fish, FORMS as F_
L2 = lambda n: shp((n / 1.32, 0, 0, 0, prof((0, 1, 1), (.5, 3, 3), (1, .2, .2))))
rad = math.radians
def disc(x, y, r, n=9, q=1.0, **k): return poly(*[(x + r * math.cos(i / n * math.tau), y + r * q * math.sin(i / n * math.tau)) for i in range(n)], **k)
def bare(g): return dict(g, bare=True)
def rod(a, b, w0, w1, **k):                          # a straight part from a to b, w0 to w1 half as wide
    d = math.dist(a, b) or 1; u, v = (b[0] - a[0]) / d, (b[1] - a[1]) / d; return poly((a[0] - v * w0, a[1] + u * w0), (b[0] - v * w1, b[1] + u * w1), (b[0] + v * w1, b[1] - u * w1), (a[0] + v * w0, a[1] - u * w0), **k)
UP = {'n': 'b', 'b': 'y', 'y': 'W'}
def paler(px): return {q: UP.get(v, v) for q, v in px.items()}
# ---- built of scales: rows of them across the way they grow, each second row half a scale aside, the running light over all
def sewn(M, t, hot=False, w=4.6, light=(46, .8)):    # M: px -> (along, across)
    o = ms.plates({q: a for q, (a, _) in M.items()}, t, hot, light); D_ = {'y': 'b', 'b': 'n', 'W': 'y'}
    for q, (a, z) in M.items():
        r = a // ms.PITCH; e = a / ms.PITCH - r; c = (z + (r % 2) * w / 2) % w
        if o[q] in 'yb' and c < 1 and e < .8: o[q] = D_[o[q]]
        elif o[q] == 'k' and c > 1.6 and c < w - .8 and e > .1: o[q] = 'n'
    return o
def patch(pts, at, ang, k, t, hot=False, bow=0.0, base=0.0, edge=True, w=4.6):       # a closed part of scales, its rows bowed
    a = rad(ang); u, v = math.cos(a), math.sin(a); fl = -1 if u < -.05 else 1; C = [(at[0] + k * (p * u - q * fl * v), at[1] + k * (p * v + q * fl * u)) for p, q in pts]; M = {}
    for X in range(math.floor(min(x for x, _ in C)), math.ceil(max(x for x, _ in C)) + 1):
        for Y in range(math.floor(min(y for _, y in C)), math.ceil(max(y for _, y in C)) + 1):
            if ms.inside(C, X + .01, Y + .01): dx, dy = X - at[0], Y - at[1]; p, q = dx * u + dy * v, (-dx * v + dy * u) * fl; M[X, Y] = (p - base - bow * q * q, q + 40)
    o = sewn(M, t, hot, w); return ink(o) if edge else o
def strip(P, w0, w1, t=0, hot=False, edge=True, light=(46, .8), base=0.0):      # a bowed part of scales along px P, w0 to w1 half as wide
    M = {}; s = base; T = sum(math.dist(a, b) for a, b in zip(P, P[1:])) or 1
    for a, b in zip(P, P[1:]):
        d = math.dist(a, b) or .01; u, v = (b[0] - a[0]) / d, (b[1] - a[1]) / d
        for i in range(math.ceil(d * 2) + 1):
            e = min(d, i / 2); w = lerp(w0, w1, min(1, (s - base + e) / T)); q = -w
            while q <= w: M.setdefault((math.floor(a[0] + u * e - v * q + .5), math.floor(a[1] + v * e + u * q + .5)), s + e); q += .5
        s += d
    o = ms.plates(M, t, hot, light); return ink(o) if edge else o
def bow_(P, n=5):                                    # a soft way through a few points
    o = [P[0]]
    for a, b, c, d in zip([P[0]] + P, P, P[1:], P[2:] + [P[-1]]):
        for i in range(1, n + 1): k = i / n; o.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * k + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * k * k + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * k ** 3) for j in (0, 1)))
    return o
def dab(o, at, a, k, L):
    for x, y, c in L: q = at_(at, a, k, x, y); o[round(q[0]), round(q[1])] = c
def hole(at, a, k, x, y, r): q = at_(at, a, k, x, y); return ink({(round(q[0]) + i, round(q[1]) + j): 'k' for i in range(-4, 5) for j in range(-4, 5) if math.hypot(i, j * 1.15) <= r * k})
# ---- the nine shapes in his hand
def at_(at, ang, k, p, q): a = rad(ang); fl = -1 if math.cos(a) < -.05 else 1; return at[0] + k * (p * math.cos(a) - q * fl * math.sin(a)), at[1] + k * (p * math.sin(a) + q * fl * math.cos(a))
def calm_(ang, k, more=0): return ms.calm(ang, k, more)
NEST = [(3, -1.6), (6, -4), (9, -8), (14, -10.4), (20, -11), (26, -9.4), (31, -5.6), (35, -.6), (32, 4.6), (27, 8.2), (21, 10), (15, 9.8), (10, 7.8), (6, 4), (3, 1.6)]
def f_nest(m, at, ang, k, t, hot):                   # a wild nest hung from its stem: a fat drop of scales, holes with gold in them, a bee that walks on it
    a = calm_(ang, .4) + 48; out = getattr(m, 'out', 0); o = {**strip([at_(at, a, k, -2, 0), at_(at, a, k, 6, 0)], 1.8 * k, 2.4 * k, t), **patch(NEST, at, a, k, t, hot, .03)}
    for x, y, r in ((13, -3.4, 3), (23.6, -4.6, 3.3), (18, 5, 3.4), (28.6, 3, 2.7)): o.update(hole(at, a, k, x, y, r)); q = at_(at, a, k, x, y); [o.__setitem__((round(q[0]) + i, round(q[1]) + j), 's' if i + j < 1 else 'o') for i in (-1, 0, 1) for j in (-1, 0, 1) if not out and abs(i) + abs(j) < 2 + (r > 3)]
    if not out: e = t * .05; q = at_(at, a, k, 19 + 10 * math.cos(e), 8 * math.sin(e)); f = {}; fish(f, q[0], q[1], a + math.degrees(e) + 90, 4, .2, 1.1, 'W'); o.update(ink(f))
    return o
CELLS = ((14, 0), (14, -10), (14, 10), (5.4, -5), (5.4, 5), (22.6, -5), (22.6, 5))
HEX = lambda x, y, r: [(x + r * math.cos(rad(60 * i)), y + r * math.sin(rad(60 * i))) for i in range(6)]
def f_comb(m, at, ang, k, t, hot):                   # a slab of comb: seven cells through it; a full one is gold, an empty one a hole
    n = getattr(m, 'full', 7); a = calm_(ang, .5, -4); at = at[0] + (2 if math.cos(rad(ang)) > 0 else -2), at[1] + 5; o = build([poly(*HEX(x, y, 6.4), base=(x, y)) for x, y in CELLS], at, a, k, t, hot)
    o.update(build([poly(*HEX(x, y, 3.9), tone='k' if i >= n else 's') for i, (x, y) in enumerate(CELLS)], at, a, k, t)); [o.__setitem__(tuple(round(v) for v in at_(at, a, k, x - 1, y - 1.2)), 'W') for x, y in CELLS[:n]]; return o
def f_bee(m, at, ang, k, t, hot):                    # a great bee's hinder end: two wings at its root, bands of gold between its scales, the long sting
    a = calm_(ang, .8); buzz = getattr(m, 'buzz', 0) or hot; o = {}
    for i, (w, l) in enumerate(((-128, 17), (-98, 19))):
        w = w + (24 * (-1) ** t if buzz else 5 * math.sin(t * .16 + i)); r = at_(at, a, k, 7, -5); f = 1 if math.cos(rad(a)) > -.05 else -1; b = rad(a + w * f); W_ = [(0, 0), (.3, -.2), (.7, -.26), (1, -.08), (.95, .1), (.6, .2), (.25, .12)]
        P = [(r[0] + k * l * (p * math.cos(b) - q * math.sin(b)), r[1] + k * l * (p * math.sin(b) + q * math.cos(b))) for p, q in W_]; M = {(X, Y): 'W' if (X + 2 * Y) % 5 and Y % 4 else 'y' for X in range(-60, 61) for Y in range(-70, 30) if min(p[0] for p in P) - 1 <= X <= max(p[0] for p in P) + 1 and ms.inside(P, X + .01, Y + .01)}; o.update(ink(M))
    o.update(strip([at_(at, a, k, 27, 0), at_(at, a, k, 34, .8), at_(at, a, k, 41, 2.6)], 2.2 * k, .4 * k, t, True)); o.update(patch([(0, -3), (5, -5.4), (9, -5), (10, 0), (9, 5), (4, 4.6), (0, 2.6)], at, a, k, t, hot, .05))
    G_ = [(9, -4), (13, -8), (19, -8.8), (25, -6.4), (30, -1.6), (30, 1.6), (25, 6), (19, 8), (13, 7), (9, 4)]; B = patch(G_, at, a, k, t, hot, .06); u, v = math.cos(rad(a)), math.sin(rad(a)); fl = -1 if u < -.05 else 1
    for (X, Y), c in B.items():
        p, q = ((X - at[0]) * u + (Y - at[1]) * v) / k, (-(X - at[0]) * v + (Y - at[1]) * u) * fl / k; e = (p + .05 * q * q - 13) % 7.4
        if c != 'k' and p > 11 and e < 2.7: B[X, Y] = 'W' if e > 1.6 and q < -3 else 's' if q < 3 else 'o'
    return {**o, **B}
def f_spine(m, at, ang, k, t, hot):                  # a backbone: knob on knob, each with its long thorn laid back, the last a point
    n = getattr(m, 'links', 8); a = rad(ang); fl = -1 if math.cos(a) < -.05 else 1; o = {}
    for i in reversed(range(8)):
        if i < n: o.update(link(at, ang, k, t, i, hot, 2.2 * math.sin(i * .8 - .4)))
    return o
def link(at, ang, k, t, i, hot=False, y=0.0, x0=None, s=1.0):      # one knob of it, i counted from the hand
    x = 2 + 4.9 * i if x0 is None else x0; g = (1.1 - .055 * i) * s; B = [(x - 2.4 * g, y - 3 * g), (x + 2.2 * g, y - 3.4 * g), (x + 2.6 * g, y + 2.6 * g), (x - 2 * g, y + 3 * g)]
    T = [(x - 1.6 * g, y - 2 * g), (x + 1.8 * g, y - 2.6 * g), (x - .8 * g, y - 8 * g), (x - 5.6 * g, y - 11.4 * g), (x - 3.8 * g, y - 6.4 * g)]; D_ = [(x - 1.4 * g, y + 2 * g), (x + 1.8 * g, y + 2 * g), (x - 1.6 * g, y + 6.6 * g)]
    o = build([poly(*T, tone='y' if not hot else 'W'), poly(*D_, tone='b')], at, ang, k, t); o.update(patch([(p, q) for p, q in B] if i < 7 else [(x - 2, y - 2.6), (x + 1, y - 2.4), (x + 7, y + .6), (x + 1, y + 2.4), (x - 2, y + 2)], at, ang, k, t, hot, 0, 1.4))
    q = at_(at, ang, k, x - 4.4 * g, y - 10 * g); i < 7 and o.__setitem__((round(q[0]), round(q[1])), 'W'); return o
CRANE = [(1, -3), (2.6, -8), (7, -11.6), (13, -12), (18, -9.4), (20.6, -4.6), (20, -.4), (18, 2), (17.4, 6), (8.6, 6), (7, 2.4), (3, 1.4)]
def f_skull(m, at, ang, k, t, hot, neck=True):       # a skull of pale scales on two joints of its neck: two deep eyes with a cold spark, the nose, teeth; it gapes as it strikes
    a = calm_(ang, .5, 6); g = 5 if hot else 0; o = {}; X = 7
    for i in range(2 if neck else 0): o.update(link(at, a, k * .8, t, i, hot, 0, 1 + 5 * i, .8))
    o.update(patch([(p + X, q + g * (p - 4) / 14) for p, q in ((8, 6), (17.6, 5.6), (16.6, 10), (10, 10.6), (7.6, 8.6))], at, a, k, t, True, 0, 2, w=6)); u, v = math.cos(rad(a)), math.sin(rad(a)); fl = -1 if u < -.05 else 1; B = patch([(p + X, q) for p, q in CRANE], at, a, k, t); D_ = {}
    for (x, y), c in B.items():                      # its scales run from the brow back over the crown
        if c == 'k' and any((x + i, y + j) not in B for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))): continue
        p, q = ((x - at[0]) * u + (y - at[1]) * v) / k - X, (-(x - at[0]) * v + (y - at[1]) * u) * fl / k; D_[x, y] = (30 + 1.05 * math.hypot((p - 13) * .8, q - 5) - .8, math.atan2(q - 5, p - 13) * 11 + 60)
    H_ = sewn(D_, t, False, 5.5, (60, .8)); B.update({q: {'n': 'b', 'k': 'n', 'g': 'y', 'b': 'y'}.get(c, c) if D_[q][1] < 60 + 14 or c != 'b' else c for q, c in H_.items()}); o.update(B)
    for x, y, r in ((10, -2.4, 3.1), (17, -2.4, 2.5)): q = at_(at, a, k, X + x, y); o.update({(round(q[0]) + i, round(q[1]) + j): 'k' for i in range(-4, 5) for j in range(-4, 5) if math.hypot(i, j * 1.05) <= r * k}); o[round(q[0]), round(q[1])] = 's'
    dab(o, at, a, k, [(X + 14, 1.4, 'k'), (X + 14, 2.4, 'k'), (X + 13.2, 2.4, 'k')]); [dab(o, at, a, k, [(X + x, 4.8, 'W'), (X + x + 1, 4.8, 'k'), (X + x, 5.8, 'W'), (X + x + 1, 5.8, 'k')]) for x in range(9, 17, 2)]; return o
def f_ribs(m, at, ang, k, t, hot):                   # a cage of ribs along a spine: four a side, bowed, open at the end
    a = calm_(ang, .7); g = getattr(m, 'gape', 0) + 1; o = {}
    for s in (-1, 1):
        for i, w in enumerate((9, 11.5, 12, 10)): x = 7 + 7.6 * i; P = [(x - 1, 0), (x, s * w * .7 * g), (x + 5, s * w * g), (x + 9, s * (w - 2.5) * g), (x + 11, s * (w - 5.5) * g)]; o.update(strip(bow_([at_(at, a, k, *p) for p in P]), 1.2 * k, .5 * k, t, hot or s < 0, base=x))
    return {**o, **strip([at_(at, a, k, 0, 0), at_(at, a, k, 35, 0)], 2.7 * k, 1.8 * k, t, hot)}
def f_hand(m, at, ang, k, t, hot):                   # an old hand, long joints, long nails; each finger folds by itself
    fo = getattr(m, 'fing', (0, 0, 0, 0)); a = ang; o = {}; H = lambda *p: [at_(at, a, k, *q) for q in p]
    for i, (r, w0, l1, l2) in enumerate((((11, 5), 52, 6, 6), ((16.5, 4), 24, 8, 8), ((17.5, 0), 4, 9, 9), ((16.5, -4), -15, 8.5, 8.5), ((13, -6.5), -38, 7, 7))):
        q = 0 if not i else fo[i - 1]; w = rad(w0 - 10 * q); j = (r[0] + math.cos(w) * l1 * (1 - .15 * q), r[1] + math.sin(w) * l1); w2 = w - rad(8 + 128 * q) if i else w - rad(50); e = (j[0] + math.cos(w2) * l2, j[1] + math.sin(w2) * l2); w3 = w2 - rad(10 + 34 * q); n = (e[0] + math.cos(w3) * 6.4, e[1] + math.sin(w3) * 6.4)
        o.update(ink({**strip(H(r, j), 2.2 * k, 1.8 * k, t, hot, False), **strip(H(j, e), 2.2 * k, 1.4 * k, t, hot, False, base=2)})); o.update(build([rod(e, n, 1.5, .4, tone='W')], at, a, k, t))
    o.update(patch([(6, -4), (12, -7.8), (17, -6.4), (18.6, 0), (16.4, 6), (10, 6), (6, 3.6)], at, a, k, t, hot, .03)); o.update(strip(H((-3, 0), (8, 0)), 2.6 * k, 3.4 * k, t, hot)); return o
def flick(px, x, y, h, t, dim=0.0):                  # her flame, cold: white heart, sand, a blue foot
    for j in range(max(2, round(h))):
        u = j / h; w = 2.9 * math.sin(math.pi * min(1, .3 + u * .7)) ** .8 * (1 - .5 * dim); s = 1.5 * math.sin(t * .55 + u * 3) * u
        for i in range(-3, 4):
            if abs(i - s) <= w: px[round(x + i), round(y - j)] = 'W' if abs(i - s) < w * .5 and u < .6 else 's' if u < .8 else 'o'
def f_candle(m, at, ang, k, t, hot):                 # a fat candle in a dish with a ring: wax runs down it, the flame stands up whatever he does
    a = calm_(ang, .5, -40) if not getattr(m, 'busy', 0) else ang; return candle(at, a, k, t, 1.0, hot)
def candle(at, a, k, t, left=1.0, hot=False, lit=1.0):
    L = 9 + 14 * left; o = strip([at_(at, a, k, -3, 0), at_(at, a, k, 5, 0)], 1.8 * k, 2 * k, t); o.update(patch([(3.6, -9.4), (7.4, -10.4), (7.4, 10.4), (3.6, 9.4)], at, a, k, t, hot, 0, 2)); o.update(patch([(7, -4.8), (L, -4.4), (L, 4.4), (7, 4.8)], at, a, k, t, True, -.04, 0))
    for y, l in ((-3.4, 8), (0, 4.4), (3.4, 10)): o.update(build([bare(rod((L + .4, y), (max(8, L - l), y), 1.2, 1.5, tone='W')) for _ in (0,)], at, a, k, t)); q = at_(at, a, k, max(8, L - l) - 1.4, y); o[round(q[0]), round(q[1])] = 'b'
    q = at_(at, a, k, L + 1, 0); f = {}; lit > .05 and flick(f, q[0], q[1], (11 + math.sin(t * .9) * 1.4) * lit, t); return {**o, **ink(f)}
def f_veil(m, at, ang, k, t, hot):                   # her veil, held by its crown: it falls in folds to a torn hem that swims
    a = ang if hot else 90 - 26; fall = cloth(27 * k, 4, 13 * k, t, hot); o = {}; u, v = math.cos(rad(a)), math.sin(rad(a))
    for (p, q), c in fall.items(): o[round(at[0] + p * u - q * v), round(at[1] + p * v + q * u)] = c
    for (x, y) in list(o):                           # turned px leave holes
        for d in ((1, 0), (0, 1)):
            q = (x + d[0], y + d[1])
            if q not in o and (x + 2 * d[0], y + 2 * d[1]) in o: o[q] = o[x, y]
    return ink(o)
def cloth(L, w0, w1, t, hot=False):                  # along, across -> tone: folds, and over them rows of small scales; a hem of points with holes in it
    o = {}
    for p in range(round(L) + 6):
        for q in range(-round(w1) - 3, round(w1) + 4):
            e = p / L; w = lerp(w0, w1, min(1, e) ** .7) * min(1, .45 + .2 * p) + 1.1 * math.sin(p * .5 - t * .3); hem = L + 3.4 * abs(math.sin(q * .55 + t * .1)) - .014 * q * q
            if abs(q) > w or p > hem: continue
            z = math.sin(q / max(3, w) * 5.6 + .7 * math.sin(p * .22 - t * .2)); f = (p + round(1.6 * z)) % 5; s = 1 + (z > -.55) + (z > .35) + hot - (f == 0); o[p, q] = 'k' if e > .7 and f == 2 and q % 4 == 1 else 'nbyWW'[max(0, min(4, s))]
    return o
SHAPE = dict(beekeeper_a=(f_nest, 30), beekeeper_b=(f_comb, 28), beekeeper_c=(f_bee, 40), skeleton_a=(f_spine, 40), skeleton_b=(f_skull, 27), skeleton_c=(f_ribs, 38), hag_a=(f_hand, 38), hag_b=(f_candle, 28), hag_c=(f_veil, 28))
for n_, (g_, l_) in SHAPE.items(): F_[n_] = g_; SHAPES[n_] = L2(l_)
def pick(key): kind = key[:-2]; F_[kind] = F_[key]; SHAPES[kind] = SHAPES[key]; return kind      # which of the three this mob's name means now
# ---- what all of them use
def again(c, key): keys.tap('heavy') if key else None; c.then and keys.say(c.then.pop(0))      # heavy, the second time, with the line that says what it does
def own(c, n, fn): t0 = c.t; c.each.append(lambda sc, t: fn(sc, t - t0) if 0 <= t - t0 <= n else None)
STONE = {**dict.fromkeys('nwpug', 'n'), **dict.fromkeys('rboi', 'b'), **dict.fromkeys('slyeW', 'y')}
def stone(px, k=1.0, t=0): ys = [y for _, y in px] or [0]; y0 = max(ys); h = y0 - min(ys) + 1; return {(x, y): v if v == 'k' or (y0 - y) / h > k + .1 * soft(x, y, 3) else 'W' if k < 1 and (y0 - y) / h > k - .09 else STONE.get(v, v) for (x, y), v in px.items()}
def freeze(f):                                       # looked at: it stands in the very frame it stood in, all colour gone from it, from the feet up
    if getattr(f, 'ice', None): return
    o, f.over = f.over, []; q = f.cell(); f.over = o; f.ice = dict(cell=q, k=0.0, on=True); real = f.cell
    def cell():
        i = f.ice
        if not i: return real()
        i['k'] = min(1.0, i['k'] + .25); return Cell(stone(i['cell'].px, i['k'], f.c.t), i['cell'].glow)
    f.cell = cell; f.was_way, f.way = f.way, None; f.held_ = True
def thaw(f):
    if not getattr(f, 'ice', None): return
    f.ice = None; f.held_ = False; f.flash = 1; f.c.burst('steel', f.x, f.y, f.high, 4, 1.6, -90, 200, lift=1.5, shape='shard', rest=10, streak=0, life=16)
def hold(me, p, n, ang=None, how='both', go=0): yield from me.play(Key(p, n, go, how, ang=ang))
def rows(c, x0, x1, y, f=1, life=30):                # heels dragged through the turf
    s = c.t
    def d(sc, k): sc.flat(Cell({(round(x), j): 'n' if j in (-1, 3) and soft(x, j, s) < .6 else 'g' for x in range(round(min(x0, x1)), round(max(x0, x1)) + 1) for j in (-2, -1, 2, 3) if soft(x * .7, j, s) > k / life * 1.1 - .1}, True), 0, y)
    own(c, life, d)
# ---- hag a: the hand. he turns his back, it beckons
def hag_a(c, me, m, heavy=False, S_=1.0, key='auto'):
    m.fing = [0, 0, 0, 0]
    if not heavy:
        def rake():
            for f in reach_(c, m, 6)[:2]: bite(c, f, me.f * 2.6, 1.2, .9, way=30, wide=60, dmg=2); [slashmark(c, f, 58, 8 - abs(j)) for j in (0,)]
        yield from blow(me, m, -104, 22, go=near_to(me, c, m, 3), key='light' if key else None, on_=rake); return
    d0 = me.dir; far = 'left' if me.f > 0 else 'right'; keys.tap('heavy') if key else None
    keys.stick(-1 if me.f > 0 else 1); yield from turned(me, m, far, False); keys.stick(); HID = P(sink=2.5, lean=.2, near=(-12, -18), head=(1, 1), feet=((-4, 0), (4, 0)), hang=G(16)); T = [f for f in c.foes if not f.hidden and 0 < (me.x - f.x) * me.f < 104 and abs(f.y - me.y) < 26]
    [(freeze(f), setattr(f, 'stop', 38 + 9 * i)) for i, f in enumerate(sorted(T, key=lambda f: abs(f.x - me.x)))]; yield from hold(me, HID, 6, 226); yield from wait(3)
    for i in range(3):                               # a finger folds: they come a step, and stand
        for q in range(4): m.fing[i] = m.fing[3] * 0 + (q + 1) / 4; me.p = HID.mix(P(sink=3.4, lean=.26, near=(-9, -19), head=(2, 1)), (q + 1) / 4); me.ang = 226 + 3 * q; yield
        for f in T: c.go(comes(c, me, f, i))
        for q in range(9): me.p = me.p.mix(HID, .22); me.ang += (226 - me.ang) * .3; yield
    m.fing = [1, 1, 1, 0]; yield from wait(2); keys.stick(1 if d0 == 'right' else -1)      # he turns round into them
    me.face('down'); me.p = P(sink=3, near=(6, -14)); me.ang = 40; m.fing = [.4] * 4; yield
    me.p = P(sink=3, near=(-4, -14)); me.ang = 130; m.fing = [0] * 4; yield
    me.face(d0); me.p = P(sink=4, lean=-.1, near=(4, -17), hang=G(-20)); me.ang = -84; m.big = 1.15; m.olda = -84; m.way.clear(); yield; me.smearing = True
    for q in range(3): me.p = me.p.mix(out_((20, -11), .4, 40), (.45, .7, 1)[q]); me.ang = (-52, -8, 30)[q]; me.x += me.f * (2, 4, 4)[q]; yield
    keys.stick(); c.jolt = 5
    for f in T:
        if abs(f.x - me.x) < 66: thaw(f); f.life_ = 9; rake3(c, f); bite(c, f, me.f * 6.4, 3.0, 1.0, way=20, wide=90, stun=40, dmg=1, jolt=5, star=False); not f.big and c.go(crash(c, f))
    scarred(c, me.x + me.f * 36, me.y + 2, me.f); me.smearing = False; yield from hold(me, me.p, 5, 34); m.big = 1.0; yield from me.settle(8)
def rake3(c, f):                                     # four nails through it at once: thin, gone in five frames, the foe is seen under them
    x, y, up = f.x, f.y, f.high + f.lift
    def d(sc, k):
        px = {}; a, b = ((-1, .1), (-.8, .8), (-.2, 1), (.3, 1), (.7, 1))[k]
        for j in range(4):
            for i in range(-11, 12):
                if a <= i / 11 <= b: px[round(i * .8 + j * 4.6 - 7), round(i * .75 - j * 1.4)] = 'W' if k < 3 else 's'; k < 3 and abs(i) < 6 and px.__setitem__((round(i * .8 + j * 4.6 - 7), round(i * .75 - j * 1.4) + 1), 'W')
        sc.put(Cell(px, True), x, y + 2, lift=up, shadow=False, z=6)
    own(c, 4, d)
def scarred(c, x, y, f, l=20):                             # four furrows, bowed
    def d(sc, k): sc.flat(Cell({(round(i * f), round(j * 5 - 8 + i * .12 + 2 * math.sin(i / 34 * 3.1))): 'n' if (i + j) % 7 else 'w' for j in range(4) for i in range(-18 + j * 2, 18 - j) if abs(i) < l * (1 - max(0, k - 22) / 26)}, True), x, y)
    own(c, 46, d)
def comes(c, me, f, i):                              # one step: colour back in it for as long as it moves, its heels drag; then stone again
    gap = abs(f.x - me.x); step = max(0, min(20 if not f.big else 15, gap - getattr(f, 'stop', 40))); f.ice['cell'] = mob.frames(f.kind, 'walk')[i % 2].flip() if f.f < 0 and f.kind in mob.PACKED else f.ice['cell']; x0 = f.x; w = (.1, .34, .34, .16, .06); tr = [(x0, f.ice['cell'])]; f.ice['k'] = -.5; s = 1 if me.x > f.x else -1
    def d(sc, k):                                    # where it stood: scales swim out of its outline after it
        px = {}; e = k / 9
        for q in range(9): y = -3 - q * f.high * .24; fish(px, s * (6 + step * e * .8 + 3 * math.sin(q * 2.4)) - s * 8 * (1 - e), y + math.sin(q + k), 0 if s > 0 else 180, 1 + 6 * (1 - e), q + k * .5, 1.4 * (1 - e * .7))
        k < 9 and sc.put(Cell(ink(px), True), x0, f.y - 1, shadow=False, z=-1)
    step > 4 and own(c, 9, d)
    for q in w: f.x += s * step * q; f.y += (me.y - f.y) * (.1 if abs(me.y - f.y) > 9 else 0); f.ice and f.ice.update(k=-.5); yield
    step > 4 and rows(c, x0, f.x, f.y, s); f.ice and f.ice.update(k=0.0); f.shake = 1; yield; yield; f.shake = 0
def slashmark(c, f, ang, l): scene.slashmark(c, f, ang, l)
import scene
# ---- the swarm: single bees in the air, each on a round of its own, drawn long on the way, a knot where it stays; each has its shadow on the grass
def tiny(t, i, f=1, big=False):                      # one bee, 6 px: gold and dark bands, a white sting, wings that blink
    o = {(-2, -1): 's', (-1, -1): 'k', (0, -1): 's', (1, -1): 'n', (2, -1): 'y', (-2, 0): 'o', (-1, 0): 'k', (0, 0): 'o', (1, 0): 'k', (2, 0): 'b', (-3, 0): 'W'}; o.update({(a, -2 - j): 'W' for j in range(2 if (t + i) % 2 else 1) for a in (-1 - j, 0 - j, 1)}); return ink({(x * f, y): v for (x, y), v in o.items()})
class Bees:                                          # it goes where it is sent and stays there; who stung is gone
    def __init__(s, c, x, y, up, n=19): s.c, s.x, s.y, s.up, s.n, s.on = c, x, y, up, n, True; s.trail = [(x, y, up)] * 24; s.r = (8, 5, 6); s.now = list(s.r); s.jit = 1.0; s.t0 = c.t; c.each.append(s.draw)
    def spot(s, i, t):
        q = i * 2.399; X, Y, U = s.trail[-1 - min(23, round(i * .7))]; g = 1 - .3 * (i % 3) / 2; w = .19 + .05 * (i % 4); a, b, h = s.now; p = q + t * w; f = lambda p: (X + a * g * math.cos(p), Y + b * g * math.sin(p * 1.3 + q), max(3, U + h * g * math.sin(p * 1.7 + q * 2))); x, y, u = f(p); x1, y1, u1 = f(p + w); far = s.trail[-1 - min(23, round(i * .7))][0] - s.trail[-2 - min(22, round(i * .7))][0]
        return x, y, u, math.degrees(math.atan2(-(u1 - u) + (y1 - y), x1 - x + far))
    def draw(s, sc, t):
        if not s.on: return
        s.trail.append((s.x, s.y, s.up)); del s.trail[:-24]; s.now = [a + (b - a) * .25 for a, b in zip(s.now, s.r)]; sh = {}; B = [(s.spot(i, t), i) for i in range(s.n)]; x0, y0 = round(s.x), round(s.y)
        for (x, y, u, a), i in B: [sh.__setitem__((round(x) - x0 + j, round(s.y + (y - s.y) * .8) - y0 + h), 'n' if h == 0 and abs(j) < 2 and len(B) > 5 and u < 30 else 'g') for j in range(-3, 4) for h in (-1, 0, 1) if abs(j) + 2 * abs(h) < 4]
        sc.flat(Cell(sh, True), x0, y0)
        for (x, y, u, a), i in B: sc.put(Cell(tiny(t, i, 1 if math.cos(rad(a)) >= 0 else -1), True), x, y + (4 if i % 3 else -4), lift=u + (4 if i % 3 else -4), shadow=False, z=3 if i % 3 else 0)
    def to(s, x, y, up, r=(14, 5, 10), top=5.2):
        x0, y0, u0 = s.x, s.y, s.up; d = math.hypot(x - x0, y - y0); n = max(6, round(d / top)); s.r = (6, 3, 5)
        for i, k in enumerate(flat(d, n, 'both', top + 1.6)): w = math.sin(math.pi * k); s.x, s.y, s.up = lerp(x0, x, k), lerp(y0, y, k) + 3 * math.sin(math.tau * k), lerp(u0, up, k) + 6 * w; i > n - 4 and setattr(s, 'r', r); yield
        s.r = r
    def stay(s, n, every=6):                         # who is under it is stung again and again; each sting costs it a bee
        for i in range(n):
            if i % every == 1:
                for f in s.c.foes:
                    if not f.hidden and abs(f.x - s.x) < 15 and abs(f.y - s.y) < 10: s.n = max(8, s.n - 2); s.stung(f, i)
            s.up += .5 * math.sin(i * .5); yield
    def stung(s, f, i): sg = -1 if f.x < s.x else 1; bite(s.c, f, sg * 1.5, .9, .8, stun=22, dmg=1, star=False); f.ill = 60; s.c.burst('poison', f.x, f.y, f.high * 1.4, 3, 1.7, lift=1.4); pinned(f, i)
def pinned(f, i):                                    # a sting that stays in: a white splinter with its dark sac
    w = 3 if not f.big else 5; x, y = round(((i * 5) % 7 - 3) * w / 3), -round(f.high * (.45 + .2 * ((i * 3) % 5))); f.over.append(lambda s: {(x, y): 'W', (x + 1, y - 1): 'W', (x + 2, y - 2): 'b', (x + 3, y - 3): 'k', (x + 2, y - 3): 'k', (x + 3, y - 2): 'k'})
def bee_a(c, me, m, heavy=False, S_=1.0, key='auto', at=()):      # light: the nest swung; heavy: what is in it goes through the air where the stick sends it, and again, and home
    if not heavy: yield from blow(me, m, 104, -6, P(sink=3, lean=-.3, near=(1, -14), hang=G(-20)), None, (6, 4, 3, 6), near_to(me, c, m, 2), key='light' if key else None, on_=lambda: [(bite(c, f, me.f * 3.2, 1.4, .8, way=-20, wide=160), setattr(f, 'ill', 40)) for f in reach_(c, m, 6)[:1]]); return
    keys.tap('heavy') if key else None; yield from hold(me, P(sink=3, lean=-.25, near=(6, -15), hang=G(-18)), 6, -60, go=-2); me.tremble = 1; yield from wait(3); me.tremble = 0; yield from me.play(Key(out_((18, -14)), 3, 4, 'snap', ang=0, smear=True)); h = me.hand(); s = Bees(c, me.x + me.f * (h[0] + 20), me.y, -h[1] + 4); m.out = 1; LOOK = P(sink=1.5, lean=.05, near=(14, -12))
    for i, (x, y, sx, sy, n) in enumerate(at):
        if i: again(c, key); c.go(hold(me, out_((18, -13 + 3 * sy)), 5, 10 * sy))
        keys.stick(sx, sy); yield from s.to(x, y, 15); keys.stick(); c.go(hold(me, LOOK, 8, -20)); yield from s.stay(n)
    h = me.hand(); yield from s.to(me.x + me.f * (h[0] + 14), me.y, -h[1] - 4, (3, 2, 2), 6.4); s.on = False; m.out = 0; splash(c, s.x, me.y, 12, 0, .4, 160); yield from me.play(Key(P(sink=2.5, lean=-.12, near=(11, -12)), 3, -2, 'out', ang=-32)); yield from me.settle(6)
class Swarm:                                         # loose scales on their way over the turf or home, a small tight school
    def __init__(s, c, x, y, up): s.c, s.x, s.y, s.up, s.rx, s.ry, s.head, s.on = c, x, y, up, 3, 3, 1, True; s.trail = [(x, y, up)] * 12; c.each.append(s.draw)
    def draw(s, sc, t):
        if not s.on: return
        s.trail.append((s.x, s.y, s.up)); del s.trail[:-12]; px = {}; sh = {}
        for i in range(12):
            X, Y, U = s.trail[-1 - i // 2]; x = X - s.x + s.rx * math.sin(i * 2.4 + t * .3); y = s.ry * math.cos(i * 1.9 + t * .37); o = {}; fish(o, x, y - U + s.up, (0 if s.head >= 0 else 180) + 22 * math.sin(i + t * .5), 6 if i < 7 else 4.4, i + t * .25, 1.5); px.update(ink(o)); sh.update({(round(x) + a, round(y * .3) + b): 'g' for a in range(-3, 4) for b in (0, 1)})
        sc.flat(Cell(sh, True), s.x, s.y); sc.put(Cell(px, True), s.x, s.y + 1, lift=s.up, shadow=False, z=1)
    def to(s, x, y, up, rx, ry, top=4.2):
        x0, y0, u0, a, b = s.x, s.y, s.up, s.rx, s.ry; T = flat(math.hypot(x - x0, y - y0), max(6, round(math.hypot(x - x0, y - y0) / top)), 'both', top + 1.4); s.head = 1 if x > x0 else -1
        for i, k in enumerate(T): w = math.sin(math.pi * k); s.x, s.y, s.up, s.rx, s.ry = lerp(x0, x, k), lerp(y0, y, k), lerp(u0, up, k) + 3 * w, lerp(a, rx, k) + 6 * w, lerp(b, ry, k) - 2 * w; yield
def cellpx(full, g, hot=False, t=0):                 # one cell of the wall, seen from the front, g of it up; full gold, else a hole one sees through as dark
    o = build([poly(*[(x, y - 9 * g) for x, y in HEX(0, 0, 9.6 * g)], base=(-10, 0))], (0, 0), 0, 1, t, hot); o.update(build([poly(*[(x, y - 9 * g) for x, y in HEX(0, 0, 5.8 * g)], tone='s' if full else 'k')], (0, 0), 0, 1, t))
    if full and g > .8: o.update({(-3, -12): 'W', (-2, -12): 'W', (-3, -11): 'W', (1, -5): 'o', (2, -5): 'o', (2, -6): 'o', (0, -4): 'o'})
    return o
class Wall:                                          # five cells of comb across the way: a full one holds the first who runs into it, then it is a hole
    def __init__(s, c, x, y, f): s.c, s.x, s.y, s.f, s.on = c, x, y, f, True; s.C = [dict(dy=d, dx=-abs(d) ** 1.6 * .07, g=0.0, full=True, who=None) for d in (0, -11, 11, -22, 22)]; s.hot = False; c.each.append(s.draw)
    def draw(s, sc, t):
        if not s.on: return
        for q in s.C:
            if q['g'] <= .05: continue
            x, y = s.x + s.f * q['dx'], s.y + q['dy']; sc.flat(Cell({(i, j): 'g' for i in range(-10, 13) for j in (-1, 0, 1, 2)}), x, y); sc.put(Cell(cellpx(q['full'], q['g'], s.hot, t + q['dy']), True), x, y, shadow=False, z=.5 if q['who'] else 0)
    def rise(s):
        for i in range(9): [q.update(g=max(0, min(1.12 if i - 1.5 * j < 4 else 1, (i + 1 - 1.5 * j) / 3))) for j, q in enumerate(s.C)]; i in (1, 4) and sod(s.c, s.x, s.y, 12, 5); yield
        [q.update(g=1) for q in s.C]
    def watch(s, *F):
        while s.on:
            for f in F:
                if f.hidden or f.grip: continue
                for q in s.C:
                    if q['full'] and abs(f.x - s.x - s.f * q['dx']) < 9 and abs(f.y - s.y - q['dy']) < 7: q.update(full=False, who=f); f.grip = True; f.way = None; f.x, f.y = s.x + s.f * q['dx'] + 7 * s.f, s.y + q['dy'] - 1; f.stunned = 99; honeyed(f); s.c.jolt = 1; splash(s.c, f.x, f.y, 9, 180 if s.f < 0 else 0, .4, 120); s.c.go(tugs(f)); break
            yield
def tugs(f):                                         # it pulls, the honey holds
    while f.grip and not f.hidden: f.shake = f.c.t % 14 < 6; f.stunned = 99; yield
    f.shake = 0
def bee_b(c, me, m, heavy=False, S_=1.0, key='auto', run=()):     # light: its edge; heavy: a wall of comb across the way; heavy again: every cell that holds one stings it
    m.full = getattr(m, 'full', 7)
    if not heavy: yield from blow(me, m, 40, -8, P(sink=3, lean=-.2, near=(5, -12), hang=G(-14)), None, (6, 3, 3, 6), near_to(me, c, m, 0), key='light' if key else None, on_=lambda: [bite(c, f, me.f * 3.4, .8, .9, way=0, wide=90) for f in reach_(c, m, 6)[:1]]); return
    keys.tap('heavy') if key else None; yield from hold(me, P(sink=3, lean=-.2, near=(8, -18), hang=G(-16)), 7, -64, go=-2); yield from me.play(Key(P(sink=5, lean=.36, near=(19, -5), head=(1, 2), feet=LUNGE, hang=G(28)), 3, 6, 'into', ang=26, smear=True)); w = Wall(c, me.x + me.f * 42, me.y + 1, me.f); m.hide = True; c.jolt = 3; c.go(w.rise()); c.go(w.watch(*[f for f, *_ in run])); yield from wait(4); c.go(hold(me, P(sink=1, near=(12, -13)), 8, -26, go=-6))
    for f, d, v, n in run: f.way = (me.x + 22, w.y + d); f.speed = v; f.y = f.y; yield from wait(n)
    f = run[-1][0]; i = 0
    while f.x - me.x > 27 and i < 40: i += 1; yield  # the last finds the hole the first has left, and is through
    f.way = None; hit_ = []; c.go(f.strike(lambda: hit_.append(1), 5, 8)); yield from wait(6); splash(c, me.x + 6, me.y, 12, 180, .7, 120); c.go(after(5, shoved(f, 13 * me.f, 7))); c.jolt = 3; me.flash = 2; yield from me.play(Key(P(sink=4, lean=-.3, near=(8, -14), head=(-3, 1), feet=((-7, 0), (5, 0)), hang=G(-26)), 3, -9, 'snap', ang=-20)); yield from hold(me, P(sink=3, lean=-.1, near=(10, -14)), 5, -30)
    again(c, key); c.go(hold(me, P(sink=3, lean=-.24, near=(12, -20), head=(-2, 0), hang=G(-20)), 5, -40)); w.hot = True
    for i in range(4): [q.update(g=1 + .06 * (i + 1)) for q in w.C if q['who']]; yield
    for q in sorted(w.C, key=lambda q: q['dy']):     # each cell that holds one drives its stings through it
        o = q['who']
        if not o: continue
        o.grip = None; o.honey = 0; o.stunned = 0; o.life_ = 1; needles(c, w.x + me.f * q['dx'], o.y + 1, me.f); bite(c, o, me.f * 4.4, 2.4, 1.0, dmg=4, jolt=4); o.ill = 60; yield; yield
    yield from wait(4); w.on = False; held_ = sum(1 for q in w.C if q['who']); m.full = 7 - held_; h = me.hand(); [c.go(flown(c, w.x + me.f * q['dx'], w.y + q['dy'], 9, me.x + me.f * (h[0] + 12), me.y, -h[1] - 4, 9 + j, q['full'])) for j, q in enumerate(w.C)]; yield from wait(8); m.hide = False; m.big = .3; m.to(m.name, 5, 1.0); yield from me.play(Key(P(sink=2.5, lean=-.12, near=(11, -13)), 3, -1, 'out', ang=-30))
def flown(c, x, y, up, x1, y1, u1, n, full):         # a cell on its way home
    def d(sc, i): k = EASE['both'](min(1, (i + 1) / n)); g = 1 - .45 * k; sc.flat(Cell({(a, 0): 'g' for a in range(-6, 7)}), lerp(x, x1, k), lerp(y, y1, k)); sc.put(Cell({(a, b + round(9 * g)): v for (a, b), v in cellpx(full, g, False, c.t).items()}, True), lerp(x, x1, k), lerp(y, y1, k), lift=lerp(up, u1, k) + 7 * math.sin(math.pi * k), shadow=False, z=2)
    own(c, n - 1, d); yield
def needles(c, x, y, f):                             # a hand of stings out of a cell, white, bowed apart, then torn
    def d(sc, k):
        px = {}
        for i in range(5):
            a = rad((i - 2) * 13); l = (16, 26, 28, 24, 16, 8)[k]; r0 = (0, 2, 7, 13, 12, 7)[k]
            for r in range(r0, l): w = 1.6 * (1 - (r - r0) / max(1, l - r0)); [px.__setitem__((round(f * r * math.cos(a)), round(r * math.sin(a) + j)), 'W' if k < 3 else 'y') for j in (-1, 0, 1) if abs(j) <= w]
        sc.put(Cell(ink(px), True), x, y + 2, lift=10, shadow=False, z=6)
    own(c, 5, d)


def honeyed(f):                                      # drips of it on who is held
    if getattr(f, 'honey', None) is not None: return
    f.honey = 1
    def g(s):
        o = {}; t = s.c.t; k = 1.5 if s.big else 1
        if not s.honey: return o
        for i, (x, y, l) in enumerate(((-4, -1.15, 5), (1, -.9, 7), (4, -.55, 5))): d = (t * .12 + i * 3) % 6; [o.update({(round(x * k) + a, round(y * s.high) + j): 's' if a == 0 or j < 2 else 'o'}) for j in range(round(l + d * .5)) for a in ((-1, 0, 1) if j < 2 or j > l - 2 else (0,))]
        return ink(o)
    f.over.append(g)

def bee_c(c, me, m, heavy=False, S_=1.0, key='auto', way=(), after_=None):      # light: the sting; heavy: he runs, bees stay in the air where he ran; heavy again: all of them fly the way he went
    if not heavy: yield from blow(me, m, 34, 2, P(sink=3, lean=-.26, near=(1, -13), hang=G(-18)), out_((21, -13), 0, 34), (6, 3, 3, 6), near_to(me, c, m, 4), key='light' if key else None, on_=lambda: [(bite(c, f, me.f * 2.4, .6, .8, way=0, wide=70), setattr(f, 'ill', 60), pinned(f, 3)) for f in reach_(c, m, 6)[:1]]); return
    keys.tap('heavy') if key else None; m.buzz = 1; yield from hold(me, P(sink=4, lean=-.26, near=(9, -14), feet=((-7, 0), (5, 0)), hang=G(-20)), 6, -10, go=-3); S = dict(P=[], on=True, k=-1.0)
    def d(sc, t):
        if not S['on']: return
        if S['k'] < 0 and (not S['P'] or math.hypot(me.x - S['P'][-1][0], me.y - S['P'][-1][1]) > 5.6): S['P'].append((me.x, me.y, t))
        for i, (x, y, b) in enumerate(S['P']):       # each hovers where he was, its shadow under it
            if S['k'] > i - 1 or abs(x - me.x) < 9: continue
            u = 11 + 5 * math.sin(i * 2.4) + 1.6 * math.sin(t * .22 + i); sc.flat(Cell({(j, h): 'g' if h else 'n' for j in range(-3, 4) for h in (0, 1) if abs(j) + h < 4}), x, y); X = x + 2 * math.sin(t * .17 + i * 2)
            sc.put(Cell(tiny(t, i), True), X, y + 1, lift=u, shadow=False, z=1)
    c.each.append(d); stuck = {}
    def mire(sc, t):                                 # who steps on one that waits is stung by it: a flash, a shake, and he wades from there on
        for f in c.foes:
            u, last = stuck.setdefault(id(f), (set(), -99)); f.shake = 1 if t - last < 5 and not f.hidden else 0 if t - last == 5 else f.shake
            if S['k'] >= 0 or f.hidden or f.lift > 0: continue
            if u: f.speed = .3 if t - last < 5 else 2.4
            on = {i for i, (x, y, _) in enumerate(S['P']) if abs(x - f.x) < 7 and abs(y - f.y) < 6 and abs(x - me.x) >= 9}
            if on and t - last > (7 if on - u else 10): i = min(on - u or on); u |= on; stuck[id(f)] = (u, t); f.speed = .3; f.flash = 3; pinned(f, i); c.burst('poison', f.x, f.y, f.high * 1.2, 2, 1.4, lift=1.2)
    c.each.append(mire)
    for dx, dy, sx, sy in way: keys.stick(sx, sy); yield from me.go(dx, dy, speed=4.3, run=True)
    keys.stick(); after_ and after_(); yield from turned(me, m, 'left' if me.f > 0 else 'right'); yield from wait(3); again(c, key); yield from hold(me, P(sink=4, lean=-.2, near=(8, -19), hang=G(-20)), 4, -74); c.go(hold(me, P(sink=2.5, lean=-.1, near=(10, -18), hang=G(-14)), 10, -66)); Q = S['P']; got = set(); n = 13; c.jolt = 2
    def rush(sc, k):                                 # one after the other they are off, faster and faster, a stream with a white head
        e = ((k + 1) / n) ** 1.35 * len(Q); S['k'] = e
        for j in range(16):
            i = e - j * .42
            if not 0 <= i < len(Q) - 1: continue
            a, b = Q[int(i)], Q[int(i) + 1]; g = i - int(i); x, y = lerp(a[0], b[0], g), lerp(a[1], b[1], g); w = math.sin(j * 2.4) * (2 + .35 * j); o = {}; fish(o, 0, 0, math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])) + 8 * math.sin(j * 1.9), max(4, 11 - .5 * j), 0, 1.9, 'W' if j < 3 else 's' if j % 4 == 1 else 'y' if j < 9 else 'b'); sc.flat(Cell({(q, 0): 'g' for q in range(-4, 5)}), x, y); sc.put(Cell(ink(o), True), x, y + 3, lift=11 + w, shadow=False, z=4)
        for f in c.foes:
            for i in range(max(0, int(e) - 3), min(len(Q), int(e) + 1)):
                if id(f) not in got and not f.hidden and abs(f.x - Q[i][0]) < 7 and abs(f.y - Q[i][1]) < 11: got.add(id(f)); s = 1 if Q[min(i + 1, len(Q) - 1)][0] >= Q[max(0, i - 1)][0] else -1; f.life_ = 3; f.life_ = 9; bite(c, f, -s * .9, 3.4, .8, stun=40, way=0 if s > 0 else 180, wide=70, dmg=1, jolt=4); c.go(crash(c, f)); f.ill = 60; sod(c, f.x, f.y, 8, 5)
    own(c, n - 1, rush); yield from wait(n); S['on'] = False; m.buzz = 0; splash(c, me.x + me.f * 20, me.y, 12, 180 if me.f < 0 else 0, .5, 120); yield from wait(9)


# ---- skeleton
def flung(c, x, y, up, x1, y1, n, turn, high, S):    # two knobs of the spine on their way, turning evenly; high over the heads, then they lie
    S.update(x=x, y=y, up=up, a=0)
    for i in range(n): k = (i + 1) / n; S.update(x=lerp(x, x1, k), y=lerp(y, y1, k), up=lerp(up, 2, k) + high * math.sin(math.pi * k ** .8), a=turn * (i + 1)); yield
    S['up'] = 2; S['lies'] = c.t; c.burst('turf', x1, y1, 1, 4, 1.6, -90, 160, lift=1.6, shape='leaf', rest=14, glow=False)
def knobs(ang, hot=False, n=4):                      # a piece of the backbone by itself: a short row of round knobs, a stub of a thorn on each, a gap between each two
    a = rad(ang); u, v = math.cos(a), math.sin(a); o = {}; A, B, N = ('W', 'y', 'b') if hot else ('y', 'b', 'n')
    for i in range(n):
        p = (i - (n - 1) / 2) * 5.6; q = -1.2 * math.cos(p * .16); x, y = p * u - q * v, p * v + q * u; px = {}
        for e in range(6): d = 2 + e * .7; [px.__setitem__((round(x + (-.4 * e - w) * u + d * v), round(y + (-.4 * e - w) * v - d * u)), 'W' if e > 3 else A) for w in ((0, 1) if e < 3 else (0,))]
        px[round(x - 3.2 * v), round(y + 3.2 * u)] = N
        for X in range(-3, 4):
            for Y in range(-3, 4):
                if X * X + Y * Y <= 6.3: px[round(x) + X, round(y) + Y] = 'W' if (X, Y) == (-1, -1) else A if X + Y < -1 else N if X + Y > 1 else B
        o.update(ink(px))
    return o
def bone_(c, S, i):                                  # a piece: four knobs in a row, its shadow under it at every height
    def d(sc, t):
        if not S['on'] or 'a' not in S: return
        w = 9 if S['up'] < 12 else 7; sc.flat(Cell({(a, b): 'n' if b == 0 and abs(a) < w - 2 else 'g' for a in range(-w, w + 1) for b in (-1, 0, 1, 2) if abs(a) + 2 * abs(b) < w + 1}), S['x'], S['y'] + 1)
        a = S['a'] if S['up'] > 3 else round(S['a'] / 180) * 180 + (12, -14, 8, -10)[i]; o = {}
        if S.get('fast'): [o.update(ink({k: 'W' if j > 1 else 'y' for k in [(round(-S['fast'] * (j * 5 + q)), round((j - 1) * 2.4 * (1 if q % 2 else -1)))] for _ in (0,)})) for j in (1, 2, 3) for q in range(4)]
        o.update(knobs(a, S.get('hot', False)))
        sc.put(Cell(o, True), S['x'], S['y'] + 2, lift=S['up'] + 3, shadow=False, z=3 if S['up'] > 3 else 0)
    c.each.append(d)
def skel_a(c, me, m, heavy=False, S_=1.0, key='auto', at=()):      # light: the spine brought down; heavy: it goes to pieces that lie behind them; heavy again: home through them, one after another, knob on knob
    if not heavy: yield from blow(me, m, -118, 14, go=near_to(me, c, m, 2), key='light' if key else None, on_=lambda: [(bite(c, f, me.f * 2.6, 0, 1.0, way=60, wide=150, dmg=2, jolt=4, stun=24), sod(c, f.x, f.y, 9, 6)) for f in reach_(c, m, 6)[:1]]); return
    keys.tap('heavy') if key else None; yield from hold(me, P(sink=4, lean=-.34, near=(3, -19), hang=G(-24)), 8, -130, go=-4); yield from me.play(Key(out_((20, -15)), 3, 5, 'snap', ang=-30, smear=True)); h = me.hand(); B = [dict(on=True) for _ in at]; m.links = 0; m.hide = True; splash(c, me.x + me.f * 30, me.y, 20, -30, .5, 100)
    for i, (x, y) in enumerate(at): bone_(c, B[i], i); c.go(after(2 * i, flung(c, me.x + me.f * (h[0] + 6 + 7 * i), me.y, -h[1] + 5 * i, x, y, 14, 25.7, 24, B[i])))
    yield from hold(me, me.p, 4); yield from hold(me, P(sink=1, near=(13, -12)), 8, -26); yield from wait(9)
    again(c, key); CALL = P(sink=3, lean=-.24, near=(12, -20), head=(-2, 0), hang=G(-20)); c.go(hold(me, CALL, 6, -34, go=-3))
    for i in range(6): [b.update(up=3.5 + i * 1.5, a=b['a'] + (7 if j % 2 else -7) * (-1) ** i) for j, b in enumerate(B)]; yield
    def comes_(j, b):
        X, Y, U, a = b['x'], b['y'], b['up'], b['a']; b['hot'] = True; got = set(); h = me.hand(); x1, y1, u1 = me.x + me.f * (h[0] + 6 + 8 * j), me.y, -h[1] + 4 * j; n = max(7, round(abs(X - x1) / 10))
        for i in range(n):
            k = ((i + 1) / n) ** 1.3; b.update(x=lerp(X, x1, k), y=lerp(Y, y1, k), up=lerp(U, u1, k), a=a - 24 * (i + 1), fast=-me.f)
            for f in c.foes:
                if not f.hidden and id(f) not in got and abs(f.x - b['x']) < 9 and abs(f.y - b['y']) < 9: got.add(id(f)); bite(c, f, -me.f * (.7 if not f.big else 6), 3.2, .9, way=180 if me.f > 0 else 0, wide=90, dmg=3, jolt=3, stun=99, vy=0 if f.big else math.copysign(1.5, f.y - me.y)); f.big and c.go(reels(f, 60)); sod(c, f.x, f.y, 7, 4)
            yield
        b['on'] = False; m.links = 2 * (j + 1); m.hide = False; m.big = 1.0; c.jolt = 1; me.ang -= 7; splash(c, x1, me.y, u1, 180, .3, 100); landed.append(1)
    landed = []; [c.go(after(7 * j, comes_(j, b))) for j, b in enumerate(B)]
    while len(landed) < len(B): me.ang += (-34 - me.ang) * .3; yield
    m.links = 8; yield from me.play(Key(P(sink=3.5, lean=-.2, near=(8, -13)), 3, -3, 'out', ang=-30)); yield from me.settle(7)
def heap(c, me, n, up=False):                        # he falls out of his own outline: from the head down, every row onto the heap under it; or stands up out of it so
    Q = {(x * me.f, y): v for (x, y), v in me.cell().px.items() if v != '.'}; x0, y0 = me.x, me.y
    def d(sc, i):
        k = (i + 1) / n; k = 1 - k if up else k; o = {}
        for (x, y), v in Q.items():
            q = max(0, min(1, k * 1.9 - .9 * (1 + y / 40) - .25 * soft(x, y, 3))); q *= q
            if q < .1 or (x + 2 * y) % 3: o[round(x * (1 - .25 * q)), round(lerp(y, -1 - 9 * max(0, 1 - abs(x) / 17) * noise2(x, y), q))] = v if q < .1 else 'nbnyb'[(x + y * 2) % 5]
        s = {}; e = max(0, k * 1.6 - .6); [fish(s, 15 * e * math.sin(j * 2.4), -2 - (8 * noise2(j, 3)) * (1 - abs(math.sin(j * 2.4))), 180 * noise2(j, 5), 7, .4 * math.sin(j + i * .4), 1.6) for j in range(round(16 * e))]; sc.put(Cell(ink({**o, **ink(s)}), True), x0, y0, z=1)
    own(c, n - 1, d)
def skel_b(c, me, m, heavy=False, S_=1.0, key='auto', far=84, foes=(), kicker=None, kick=0):       # light: the skull bites; heavy: thrown over them; he falls to a heap and stands up where it lies; struck as it lies it is knocked on, and he stands up late and hurt
    if not heavy: yield from blow(me, m, -70, 0, go=near_to(me, c, m, 6), key='light' if key else None, on_=lambda: [bite(c, f, me.f * 2.6, .6, .8, wide=120, dmg=2) for f in reach_(c, m, 8)[:1]]); return
    keys.tap('heavy') if key else None; yield from hold(me, P(sink=4, lean=-.3, near=(3, -16), hang=G(-22)), 7, -120, go=-3); yield from me.play(Key(out_((19, -17)), 3, 3, 'snap', ang=-24, smear=True)); f_ = me.f; h = me.hand(); x0, y0, u0, x1 = me.x + f_ * (h[0] + 14), me.y, -h[1] + 2, me.x + f_ * far; m.hide = True; S = dict(on=True, x=x0, up=u0)
    def d(sc, t):
        if not S['on']: return
        q = f_skull(m, (-19, 1), 0, 1, t, S['up'] > 3 and t % 6 < 3, False); q = {(x * f_, y): v for (x, y), v in q.items()}; sc.flat(Cell({(a, b): 'n' if b == 0 and abs(a) < 6 else 'g' for a in range(-9, 10) for b in (-1, 0, 1, 2) if abs(a) + 2 * abs(b) < 10}), S['x'], y0); sc.put(Cell(q, True), S['x'], y0 + 1, lift=S['up'] + 5 + 2, z=2, shadow=False)
    c.each.append(d); [c.go(after(j * 3, f.strike(None, 10, 7))) for j, f in enumerate(foes)]
    for i in range(13): k = (i + 1) / 13; S.update(x=lerp(x0, x1, k), up=lerp(u0, 0, k ** 1.5) + 2 * math.sin(math.pi * k)); i < 4 and setattr(me, 'p', me.p.mix(P(sink=2, near=(12, -14)), .3)); i == 4 and (heap(c, me, 9), setattr(me, 'hidden', True)); yield
    c.thud(x1, y0, .5); s = Swarm(c, me.x, me.y, 3); s.rx, s.ry = 10, 3
    if kicker:
        kicker.dir = 'left' if x1 < kicker.x else 'right'; c.go(kicker.strike(None, 8, 6)); c.go(s.to(lerp(me.x, x1, .7), y0, 3, 10, 3, 6.4)); yield from wait(11); c.jolt = 4; w = -1 if x1 < kicker.x else 1; splash(c, x1, y0, 8, 180 if w < 0 else 0, .9, 100); x2 = x1 + kick; m.hot = 0
        for i in range(8): k = EASE['out']((i + 1) / 8); S.update(x=lerp(x1, x2, k), up=9 * abs(math.sin(math.pi * k * 1.5)) * (1 - k)); yield
        x1 = x2
    yield from s.to(x1, y0, 3, 10, 3, 6.6); s.on = False; me.x = x1; me.p = me.rest; me.ang = me.restang; S['on'] = False; heap(c, me, 8, True); sod(c, x1, y0, 14, 9); c.jolt = 4 if not kicker else 1
    if not kicker:
        splash(c, x1, y0, 10, -90, 1.0, 170)
        for f in c.foes:
            if not f.hidden and abs(f.x - x1) < 48 and abs(f.y - y0) < 19: w = 1 if f.x > x1 else -1; bite(c, f, w * 4.4, 2.4, .8, way=0 if w > 0 else 180, dmg=3)
    yield from wait(7); me.hidden = False; m.hide = False; m.big = .3; m.to(m.name, 5, 1.0); m.way.clear()
    if kicker: me.flash = 2; splash(c, me.x, me.y, 16, 90, .4, 160); yield from me.play(Key(P(sink=7, lean=.3, near=(12, -5), head=(1, 4), feet=((-6, 0), (4, 0)), hang=G(26)), 5, 0, 'out', ang=36)); yield from wait(4)
    else: yield from wait(1)
def cage(k, dy, sq=0.0, t=0, hot=False):                        # a pair of ribs of scales out of the turf, k open 0 .. shut 1, seen from the front
    o = {}
    for s in (-1, 1): w = lerp(25, 13, k) - sq; o.update(strip(bow_([(s * 5, 1), (s * lerp(15, 14, k), lerp(0, -4, k)), (s * w, lerp(-5, -13, k)), (s * lerp(29, 9 - sq, k), lerp(-12, -22, k)), (s * lerp(28, 1, k), lerp(-18, -26, k))]), 1.5, .5, t, hot or dy >= 0))
    return o
def skel_c(c, me, m, heavy=False, S_=1.0, key='auto', prey=None):       # light: the ribs shut on one; heavy: set in the turf, open, they shut on who treads there; heavy again: home, and what they held is broken
    if not heavy:
        def shut_():
            for f in reach_(c, m, 6)[:1]: bite(c, f, me.f * .8, 0, .8, wide=280, dmg=2, stun=24)
        A = P(sink=2, lean=-.2, near=(5, -14), hang=G(-14)); keys.tap('light') if key else None; d0 = near_to(me, c, m, 5)
        for i in range(7): m.gape = .5 * (i + 1) / 7; me.p = me.p.mix(A, .4); me.ang += (-6 - me.ang) * .4; yield
        yield from me.play(Key(out_((20, -13)), 3, d0, 'snap', ang=0, smear=True)); m.gape = -.45; shut_(); c.jolt = 3; yield from wait(5); m.gape = 0; yield from me.settle(6); return
    keys.tap('heavy') if key else None; yield from hold(me, P(sink=3, lean=-.2, near=(8, -18), hang=G(-16)), 7, -70, go=-2); yield from me.play(Key(P(sink=6, lean=.4, near=(19, -3), head=(1, 2), feet=LUNGE, hang=G(30)), 4, 6, 'into', ang=44, smear=True)); x, y = me.x + me.f * 56, me.y + 2; m.hide = True; S = dict(k=0.0, g=0.0, on=True, sq=0); sod(c, x, y, 16, 9); c.jolt = 3
    def d(sc, t):
        if not S['on']: return
        px = {(i, j): 'k' if e < .5 else 'n' for i in range(-15, 16) for j in range(-7, 8) for e in [math.hypot(i / 15, j / 7) + .5 * (soft(i, j, 5) - .5)] if e < .8 * S['g']}; sc.flat(Cell(px, True), x, y)
        for dy in (-7, 0, 7): q = {(a, b): v for (a, b), v in cage(S['k'], dy, S['sq'], t, S.get('hot', False)).items() if b > -30 * S['g']}; sc.put(Cell({(a, round(b + 28 * (1 - S['g']))): v for (a, b), v in q.items() if b + 28 * (1 - S['g']) <= 1}, True), x, y + dy, shadow=False, z=0)
    c.each.append(d)
    for i in range(6): S['g'] = EASE['out']((i + 1) / 6); yield
    c.go(hold(me, P(sink=1, near=(12, -12)), 8, -26, go=-6)); prey.way = (x, y); prey.speed = 1.9; i = 0
    while math.hypot(prey.x - x, prey.y - y) > 5 and i < 40: i += 1; yield
    prey.way = None; prey.x, prey.y = x, y
    for i in range(4): S['k'] = (.12, .42, .84, 1)[i]; S['hot'] = i > 0; i == 2 and (bite(c, prey, 0, 0, .8, 14, -90, 260, 60, 4, 2)); yield
    prey.stunned = 60; sod(c, x, y, 14, 7); prey.shake = 1
    S['hot'] = False
    for i in range(13): S['sq'] = max(0, 1.5 * math.sin(i * .7)); prey.x = x; prey.stunned = 60; yield
    again(c, key); c.go(hold(me, P(sink=3, lean=-.26, near=(11, -19), hang=G(-22)), 5, -44, go=-3))
    for i in range(5): S['sq'] = 1.1 * i; yield
    prey.shake = 0; S['on'] = False; c.jolt = 5; prey.life_ = 1; bite(c, prey, 0, 0, 1.0, wide=360, dmg=3); s = Swarm(c, x, y, 12); s.rx, s.ry = 11, 7; m.big = .3; h = me.hand(); yield from s.to(me.x + me.f * (h[0] + 8), me.y, -h[1] - 2, 5, 4, 5.6); s.on = False; m.hide = False; m.to(m.name, 5, 1.0); yield from me.settle(8)
# ---- hag b, c
def hag_b(c, me, m, heavy=False, S_=1.0, key='auto', at=None, blows=()):       # light: the dish of it, hot wax; heavy: thrown over them, it burns behind them and their shadows fall long to his feet; what he does to a shadow is done to who throws it
    if not heavy: yield from blow(me, m, 80, -20, P(sink=3, lean=-.2, near=(5, -12), hang=G(-14)), None, (6, 3, 3, 6), near_to(me, c, m, 2), key='light' if key else None, on_=lambda: [(bite(c, f, me.f * 3, .8, .8, dmg=2), c.burst('ember', f.x, f.y, f.high, 7, 2, lift=1.6, life=16)) for f in reach_(c, m, 6)[:1]]); return
    keys.tap('heavy') if key else None; yield from hold(me, P(sink=4, lean=-.32, near=(4, -17), hang=G(-22)), 8, -112, go=-4); yield from me.play(Key(out_((20, -16)), 3, 5, 'snap', ang=-70, smear=True)); h = me.hand(); x0, u0 = me.x + me.f * (h[0] + 4), -h[1]; x, y = at; m.hide = True; S = dict(left=1.0, g=0.0, lit=.7, on=True, x=x0, y=me.y, up=u0, k=0); c.jolt = 1; T = [f for f in c.foes if not f.hidden]; cut = {}; dusk = lambda a, b: 'k' if (a + b) % 2 else 'g'
    def long_(f): return min(62 * (1.15 if f.big else 1), (f.x - f.vx - me.x) * me.f - 22) if abs(f.y - me.y) < 8 and id(f) not in cut else cut.get(id(f), (0, 62))[1]      # who stands on his own line: his shadow ends before his hand
    def d(sc, t):
        if not S['on']: return
        g = 34 * S['g'] * (1 + .04 * math.sin(t * .7)); X, Y = S['x'], S['y']; px = {}
        if g > 3:
            for i in range(-38, 39):
                for j in range(-18, 19):
                    e = math.hypot(i, j * 2.1) / g + (soft(i * .5 + t * .12, j, 7) - .5) * .16
                    if e < .5 and (i + j) % 2 == 0 or e < 1 and i % 4 == 0 and (j + i // 4 % 2 * 2) % 4 == 0: px[i, j] = 's'
            sc.flat(Cell(px, True), X, Y)
            for f in T:
                if f.hidden: continue
                L = long_(f); o, (u, v) = shadow_of(f, X, Y, L * S['g']); q = cut.get(id(f)); w = {}
                for (a, b), c_ in o.items():
                    r = math.hypot(a, b / .8)
                    if q is not None:                 # torn: four rents run up it to its feet, white where they open
                        e = c.t - q[0]; edge = L - 8 * e; rent = (b - a * v / (u or 1) + 40) % 5 < 2
                        if r > L + 14 - 5 * e or rent and r > edge + 12: continue
                        w[a, b] = 'W' if rent and r > edge else dusk(a, b); continue
                    w[a, b] = dusk(a, b)
                sc.flat(Cell(w, True), f.x, f.y)
        sc.flat(Cell({(a, b): 'g' for a in range(-7, 8) for b in (-1, 0, 1)}), X, Y); sc.put(Cell(candle((0, 0), -90, 1, t, S['left'], False, S['lit']), True), X, Y, lift=2 + S['up'])
    c.each.append(d); n = 15; c.go(hold(me, P(sink=1, near=(12, -14)), 12, -30))
    for i in range(n): k = (i + 1) / n; S.update(x=lerp(x0, x, k), y=lerp(me.y, y, k), up=lerp(u0, 0, k) + 30 * math.sin(math.pi * k), lit=.6); yield
    c.jolt = 2; sod(c, x, y, 9, 5); S['up'] = 0; m.hide = False; m.to('home', 5, 1.0)
    for i in range(9): S['g'] = EASE['out']((i + 1) / 9); S['lit'] = .7 + .3 * S['g']; yield
    yield from wait(5)
    for b, (f, dy) in enumerate(blows):              # he claws the grass at his feet, where the shadow lies
        keys.tap('light') if key else None; o_, (u_, v_) = shadow_of(f, x, y, long_(f)); r_ = max(6, (f.x - me.x - me.f * 30) / max(.3, -u_ * me.f)); ys = f.y + v_ * r_ - me.y; keys.stick(0, dy); yield from me.play(Key(P(sink=3, lean=-.24, near=(4, -20), head=(-1, 0), hang=G(-20)), 5, -2, 'both', ang=-118)); X = me.x
        L_ = long_(f); yield from nailed(c, me, m, me.play(Key(P(sink=6.5, lean=.4, near=(17, max(-9, min(2, -4 + ys * .5))), head=(1, 3), feet=LUNGE, hang=G(30)), 3, 4, 'into', ang=30 + 2.2 * ys, smear=True))); keys.stick(); cut[id(f)] = (c.t, L_); scarred(c, me.x + me.f * 30, me.y + ys, me.f, 12); sod(c, me.x + me.f * 30, me.y + ys, 9, 6); c.jolt = 3; yield from wait(4)
        f.life_ = 9; rake3(c, f); bite(c, f, me.f * (3.6 if not f.big else 9), 2.6, .9, stun=60, dmg=1, jolt=5, star=False); not f.big and c.go(crash(c, f)); f.big and c.go(reels(f, 40)); c.burst('steel', f.x, f.y, f.high, 6, 2.2, 0, 140, lift=2, shape='shard', rest=20, streak=0, life=22)
        for i in range(4): S['left'] = max(.1, S['left'] - .1); S['lit'] = (.4, .7, .9, 1)[i]; yield
    c.go(hold(me, P(sink=1, near=(13, -12)), 6, -30))
    for i in range(6): S['lit'] = 1 - (i + 1) / 6; S['g'] = 1 - ((i + 1) / 6) ** 2; yield
    c.puff(x, y, 14, 4, 'yybb', 22, vu=.5); m.to(m.know[-1], 1); m.big = .3; m.hide = True; S['on'] = False; h = me.hand(); s = Swarm(c, x, y, 5); s.rx, s.ry = 6, 4; yield from s.to(me.x + me.f * (h[0] + 6), me.y, -h[1], 4, 3, 7); s.on = False; m.hide = False; m.to(m.know[-1], 5, 1.0); yield from me.settle(6)
def nailed(c, me, m, g):                             # a claw comes down: no school of scales after it, four thin white lines, one a nail
    W = []
    def d(sc, k):
        px = {}
        for q, (x, y, a, L, t) in enumerate(W):
            if q == 0 or c.t - t > 1: continue
            X, Y, A, M, _ = W[q - 1]; n = max(2, round(abs(a - A) * L / 50))
            for i in range(n):
                e = (i + 1) / n; r = rad(lerp(A, a, e))
                if c.t - t and e < .5: continue
                for j in range(4): l = lerp(M, L, e) * (1.04 - .15 * j); px[round((lerp(X, x, e) + l * math.cos(r)) * me.f), round(lerp(Y, y, e) + l * math.sin(r))] = 'W' if not c.t - t else 'y'
        px and sc.put(Cell(px, True), me.x, me.y, shadow=False, z=5)
    own(c, 14, d)
    for _ in g: h = me.hand(); m.way.clear(); W.append((h[0], h[1], me.ang, m.len(), c.t)); yield
    m.way.clear()
def reels(f, n):                                     # struck through and through: it stays on its feet, and sways
    for i in range(n): f.stunned = 30; f.shake = i < 8; yield
HEAD = dict(hurt=(-2.8, -41), wind=(2.4, -39), hit=(5.1, -42), walk0=(4.1, -42), walk1=(5.1, -43))      # the sackman's crown, px from his feet, a pose
def veiled(f):                                       # the veil over a head: it goes with it in every pose, its hem swims behind
    f.v = dict(k=0.0, on=True, x=0.0)
    def g(s):
        if not s.v['on']: return {}
        x, y = HEAD['hurt' if s.stunned > 0 else s.show or f'walk{s.steps // 4 % 2}']; x = x * s.f; s.v['x'] += (x - s.v['x']) * .5; o = cloth(20, 6, 10, s.c.t); return ink({(round(lerp(x, s.v['x'], min(1, p / 16))) + q, y - 3 + p): v for (p, q), v in o.items()})
    f.over.insert(0, g)
def hag_c(c, me, m, heavy=False, S_=1.0, key='auto', on_=None, near_=()):       # light: the veil cracked like a wet cloth; heavy: thrown over a head: blind, it strikes who stands nearest, him too if he stays
    if not heavy: yield from blow(me, m, -150, 6, P(sink=3, lean=-.3, near=(1, -18), hang=G(-20)), None, (7, 3, 3, 6), near_to(me, c, m, 0), key='light' if key else None, on_=lambda: [bite(c, f, me.f * 2.8, 1, .9, way=20, wide=120, dmg=2) for f in reach_(c, m, 8)[:1]]); return
    keys.tap('heavy') if key else None; yield from hold(me, P(sink=4, lean=-.34, near=(0, -19), hang=G(-24)), 8, -150, go=-4); yield from me.play(Key(out_((20, -17)), 3, 5, 'snap', ang=-30, smear=True)); h = me.hand(); m.hide = True; f = on_; f.way = None; S = dict(on=True); x0, y0 = me.x + me.f * (h[0] + 6), h[1] - 4; hx_, hy_ = HEAD['walk0']; x1, y1 = f.x + f.f * hx_, hy_ - 3; n = max(7, round(abs(x1 - x0) / 5.4)); c.go(after(3, hold(me, P(sink=1, near=(12, -13)), 7, -26)))
    def d(sc, k):                                    # open like a hand on its way, it falls shut over the head
        u = (k + 1) / n; w = math.sin(math.pi * min(1, u * 1.05)); o = {}
        for (p, q), v in cloth(18, 5 + 6 * w, 10 + 5 * w, c.t).items(): a = rad(lerp(-20, 90, u ** 1.6)); o[round((p * math.cos(a) - q * math.sin(a)) * me.f), round(p * math.sin(a) + q * math.cos(a))] = v
        for (a, b) in list(o):
            if (a + 1, b) not in o and (a + 2, b) in o: o[a + 1, b] = o[a, b]
            if (a, b + 1) not in o and (a, b + 2) in o: o[a, b + 1] = o[a, b]
        sc.flat(Cell({(a, b): 'g' for a in range(-9, 10) for b in (-1, 0, 1)}), lerp(x0, x1, u), f.y); sc.put(Cell(ink(o), True), lerp(x0, x1, u), f.y + 3, lift=-(lerp(y0, y1, u) - 9 * math.sin(math.pi * u)), shadow=False, z=3)
    own(c, n - 1, d); yield from wait(n); veiled(f); f.stunned = 6; f.shake = 1; c.jolt = 2; yield from wait(6); f.shake = 0; f.dir = 'left' if me.x < f.x else 'right'; f.free = True; w = -1 if me.x < f.x else 1
    def rush(gap, x):                                # it gropes a step or two towards whom it hears
        while abs(f.x - x) > gap: f.x += 2.4 * (1 if x > f.x else -1); f.steps += 1; f.way = None; yield
    yield from rush(38, me.x); c.go(swings(f, lambda: (sod(c, f.x + w * 26, f.y, 10, 7), setattr(c, 'jolt', 3)))); yield from wait(4); keys.stick(-me.f); yield from me.play(Key(P(sink=4, lean=-.3, near=(9, -14), head=(-2, 1), feet=((-7, 0), (6, 0)), hang=G(-26)), 5, -20, 'out', ang=-30)); keys.stick(); c.go(hold(me, P(sink=1.5, near=(12, -13)), 8, -26)); yield from wait(6)
    for o in near_:                                  # he is away: now they are nearest
        f.dir = 'right' if o.x > f.x else 'left'; w = 1 if o.x > f.x else -1; o.way = None; yield from rush(24, o.x)
        def lands(o=o, w=w): o.life_ = 9; bite(c, o, w * 5, 2.8, .8, dmg=1, jolt=5, star=False); scene.slashmark(c, o, 40 * w, 12); c.go(crash(c, o, w)); sod(c, o.x, o.y, 9, 6)
        yield from swings(f, lands)
    x, y = f.x, f.y; f.v['on'] = False; f.stunned = 50; s = Swarm(c, x, y, f.high * 2); s.rx, s.ry = 9, 7; h = me.hand(); yield from s.to(me.x + me.f * (h[0] + 6), me.y, -h[1], 4, 3, 8); s.on = False; m.hide = False; m.big = .3; m.to(m.name, 5, 1.0)
def shadow_of(f, x, y, L):                           # its own outline laid long on the grass, away from the flame at x, y
    px = f.cell().px; u, v = f.x - x, (f.y - y) * 1.6; d = math.hypot(u, v) or 1; u, v = u / d, v / d * .62; H = max(1, -min(b for _, b in px)); o = {}
    for r in range(0, round(L)):
        g = 1 + .5 * r / L
        for b in range(-26, 27):
            q = (round(b / g * (1 if abs(u) > .3 else 1)), -round(r / L * H))
            if q in px: X, Y = round(u * r + (0 if abs(u) > .5 else b)), round(v * r + b * .42 * (1 if u < 0 else -1)); o[X, Y] = 'n'
    return o, (u, v)
def swings(f, on_, back=8, go=6, n=7):               # a blow of its own, its last frame held short
    f.held_ = True
    for i in range(back + n):
        if f.hidden: return
        f.show = 'wind' if i < back else 'hit'; f.shake = 2 < i < back - 1; f.x += -.5 * f.f if i < back else go / 2 * f.f if i < back + 2 else 0; i == back + 1 and on_(); yield
    f.show = None; f.held_ = False; f.shake = 0
SKILL_ = dict(beekeeper_a=bee_a, beekeeper_b=bee_b, beekeeper_c=bee_c, skeleton_a=skel_a, skeleton_b=skel_b, skeleton_c=skel_c, hag_a=hag_a, hag_b=hag_b, hag_c=hag_c)
# ---- the course: he comes, is learnt, one light, the heavy. T the teacher; its cast and what each scene does with them
TELL = dict(hag='hold light on a hag', beekeeper='hold light on a beekeeper', skeleton='hold light on a skeleton')
AT = dict(hag=((92, 66), (102, 64)), beekeeper=((86, 66), (98, 62)), skeleton=((80, 68), (94, 66)))
def gallery_(key, more, say, play, x=40, seed=5):
    def scene_(level):
        kind = pick(key); (tx, ty), (fx, fy) = AT[kind]; c, me, m, F = stage_(level, [(fx, fy, kind), *more], x=x, seed=seed); X = me.x; T = F[0]; T.way = (tx, ty); T.speed = 1.6; m.fing = [0] * 4
        for f in F: f.life_ = 9 if f.big else 4
        def go():
            c.then = list(THEN.get(key, ())); keys.say(TELL[kind] + ': ' + say[0]); yield from me.stand(4); T.show = 'wind'; yield from wait(3); yield from learn(c, me, m, T); T.show = T.way = None; keys.say(say[1]); yield from play(c, me, m, F, X, say); m.to(kind, 5, 1.0); keys.stick(); c.go(back(me, me.x, X, 10)); yield from me.settle(9); yield from me.stand(7)
        return film(c, go())
    return scene_
THEN = dict(beekeeper_a=('heavy again: and on, where he points now',), beekeeper_b=('heavy again: it stings all it holds',), beekeeper_c=('heavy again: they fly the way he ran',), skeleton_a=('heavy again: home, through them',), skeleton_c=('heavy again: it breaks who is in it',))
def ready(me, m, X, n=5): d = X - me.x; yield from me.play(Key(P(sink=1, near=(13, -12)), n, d * me.f if abs(d) > 2 else 0, 'both', ang=me.restang))
def off(T): T.free = T.flee = True; T.stunned = 0; T.way = (214, 44); T.speed = 2.4      # the teacher has shown it and makes off
def near_of(f, x, y, v=2.2): f.way = (x, y); f.speed = v
def p_hag_a(c, me, m, F, X, say):
    off(F[0]); near_of(F[1], X + 48, 72, 2.6); yield from wait(14); F[1].way = None; yield from hag_a(c, me, m); near_of(F[1], X + 84, 84, 3); near_of(F[2], X + 88, 58, 1.4); near_of(F[3], X + 99, 72, 1.6); keys.say(say[2]); yield from ready(me, m, X, 12); yield from wait(4); yield from hag_a(c, me, m, True)
def p_hag_b(c, me, m, F, X, say):
    off(F[0]); near_of(F[1], X + 48, 72, 2.6); yield from wait(12); F[1].way = None; yield from hag_b(c, me, m); F[0].speed = 4; near_of(F[1], X + 56, 83, 3); near_of(F[2], X + 68, 73, 3); near_of(F[3], X + 121, 63, 2.4); keys.say(say[2]); yield from ready(me, m, X, 9); yield from hag_b(c, me, m, True, at=(X + 101, 74), blows=((F[1], 1), (F[2], 0)))
def p_hag_c(c, me, m, F, X, say):
    off(F[0]); near_of(F[1], X + 48, 74, 2.6); yield from wait(7); F[1].way = None; yield from hag_c(c, me, m); near_of(F[1], X + 88, 82, 3); near_of(F[3], X + 60, 68, 2.4); F[0].speed = 4; keys.say(say[2]); yield from ready(me, m, X, 6); yield from hag_c(c, me, m, True, on_=F[3], near_=(F[1], F[2]))
def p_bee_a(c, me, m, F, X, say):
    off(F[0]); near_of(F[1], X + 48, 74, 2.6); yield from wait(12); F[1].way = None; yield from bee_a(c, me, m); near_of(F[1], X + 78, 88, 3); near_of(F[2], X + 86, 56, 2); F[1].life_, F[2].life_ = 3, 3; keys.say(say[2]); yield from ready(me, m, X, 9); c.go(after(16, moves_off(F[2], X + 98, 82))); yield from bee_a(c, me, m, True, at=((X + 80, 55, 1, -1, 11), (X + 88, 84, 1, 1, 27)))
def moves_off(f, x, y): f.way = (x, y); f.speed = 2.6; yield
def p_bee_b(c, me, m, F, X, say):
    off(F[0]); near_of(F[1], X + 48, 74, 2.6); yield from wait(12); F[1].way = None; yield from bee_b(c, me, m); near_of(F[1], X + 92, 74, 3); near_of(F[2], X + 104, 62, 2); near_of(F[3], X + 112, 74, 2); keys.say(say[2]); yield from ready(me, m, X, 9); yield from bee_b(c, me, m, True, run=((F[1], 0, 3, 5), (F[2], -11, 2.8, 5), (F[3], 0, 3.2, 1))); yield from ready(me, m, X, 3); F[3].life_ = 1; yield from bee_b(c, me, m)
def p_bee_c(c, me, m, F, X, say):
    off(F[0]); near_of(F[1], X + 48, 74, 2.6); yield from wait(12); F[1].way = None; yield from bee_c(c, me, m); near_of(F[1], X + 50, 60, 2.4); near_of(F[2], X + 74, 56, 2); keys.say(say[2]); yield from ready(me, m, X, 8)
    def chase(f, g, dy):                             # each comes after him as he has run by
        f.keep = 12
        while me.x < f.x + 12: yield
        f.way = lambda: (me.x - g, me.y + dy); f.speed = 4.4
        for _ in range(44):
            yield
            if f.lift > 0: break
        f.way = None
    c.go(chase(F[1], 70, 0)); c.go(chase(F[2], 50, 1)); yield from bee_c(c, me, m, True, way=((34, 19, 1, 1), (68, 0, 1, 0)))
    keys.stick(-1, -1); yield from me.go(-30, 60 - me.y, speed=4.6, run=True); keys.stick(-1); yield from me.go(X - me.x, 70 - me.y, speed=4.6, run=True); keys.stick(); yield from turned(me, m, 'right')
def p_skel_a(c, me, m, F, X, say):
    off(F[0]); near_of(F[1], X + 48, 74, 2.6); yield from wait(12); F[1].way = None; yield from skel_a(c, me, m); near_of(F[1], X + 62, 78, 2); near_of(F[2], X + 72, 60, 2); near_of(F[3], X + 92, 74, 2); [setattr(f, 'life_', 9) for f in F]; F[1].life_ = 1; keys.say(say[2]); yield from ready(me, m, X, 8); yield from skel_a(c, me, m, True, at=((X + 88, 87), (X + 106, 50), (X + 120, 76), (X + 122, 59)))
def p_skel_b(c, me, m, F, X, say):
    off(F[0]); near_of(F[2], X + 58, 54, 3); near_of(F[1], X + 48, 74, 2.6); yield from wait(8); F[1].way = None; yield from skel_b(c, me, m); near_of(F[1], X + 40, 84, 4); near_of(F[2], X + 40, 55, 4); F[1].life_ = F[2].life_ = 3; near_of(F[3], X + 80, 44, 2); keys.say(say[2]); yield from ready(me, m, X, 5); quiet(F[1:3]); yield from skel_b(c, me, m, True, foes=F[1:3], far=92); near_of(F[3], X + 55, 69, 3)
    keys.say(say[3]); yield from turned(me, m, 'left'); yield from skel_b(c, me, m, True, far=56, kicker=F[3], kick=X - (me.x - 56)); yield from turned(me, m, 'right')
def p_skel_c(c, me, m, F, X, say):
    yield from skel_c(c, me, m); off(F[0]); keys.say(say[2]); yield from ready(me, m, X, 8); yield from skel_c(c, me, m, True, prey=F[1])
PLAY = dict(
    beekeeper_a=gallery_('beekeeper_a', [(116, 82, 'crab'), (140, 56, 'imp')], ('its nest', 'light: the nest, swung', 'heavy: the swarm goes where he points'), p_bee_a),
    beekeeper_b=gallery_('beekeeper_b', [(116, 84, 'crab'), (146, 58, 'imp'), (156, 76, 'crab')], ('its comb', 'light: the edge of it', 'heavy: a wall, each full cell holds one'), p_bee_b),
    beekeeper_c=gallery_('beekeeper_c', [(116, 82, 'crab'), (130, 54, 'imp'), (150, 48, 'banger')], ('a bee', 'light: its sting', 'heavy: he runs, his bees stay behind'), p_bee_c),
    skeleton_a=gallery_('skeleton_a', [(112, 82, 'crab'), (130, 58, 'imp'), (146, 74, 'banger')], ('its spine', 'light: the spine, brought down', 'heavy: over them, to pieces'), p_skel_a),
    skeleton_b=gallery_('skeleton_b', [(112, 82, 'crab'), (122, 52, 'imp'), (116, 45, 'banger')], ('a skull', 'light: the skull bites', 'heavy: he gets up where the skull lies', 'heavy: if they kick it, he gets up hurt'), p_skel_b),
    skeleton_c=gallery_('skeleton_c', [(150, 74, 'crab')], ('its ribs', 'light: the ribs shut on it', 'heavy: a cage, for who treads there'), p_skel_c),
    hag_a=gallery_('hag_a', [(126, 82, 'crab'), (142, 56, 'imp'), (156, 72, 'banger')], ('her hand', 'light: her nails, drawn down', 'heavy: his back to them, it calls them'), p_hag_a),
    hag_b=gallery_('hag_b', [(126, 84, 'crab'), (142, 56, 'banger'), (158, 58, 'imp')], ('her candle', 'light: the dish, hot wax', 'heavy: he claws their shadows'), p_hag_b),
    hag_c=gallery_('hag_c', [(126, 84, 'crab'), (156, 62, 'imp'), (140, 60, 'sackman')], ('her veil', 'light: the veil cracks', 'heavy: blind, it strikes who is nearest'), p_hag_c))
shard.SKILL.update(SKILL_); shard.SCENES.update(PLAY)
SCENES = {n: scale.on(n) for n in PLAY}; LEVELS = {n: (2,) for n in PLAY}
