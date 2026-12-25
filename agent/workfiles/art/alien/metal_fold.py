# metal_fold.py: the Draper's metal over the scenes of shard.py: one thin sheet, black outside (n k), gold within (s o). what it learns it is folded to: few large
# straight planes a mob, by hand (FORMS); shut narrow before the blow, on it open with a crack, black turns to gold from the hand out. wear(level) puts it on
import copy, functools, inspect, math, random
import shard, metal, scene, alien, body_fold
from scene import Cell, EASE, P, Key, curve, lerp, ink, soft, noise2, kept
from shard import SL
D = body_fold.D; KIND = 'fold'; HOMES = body_fold.HOMES
OVER = dict(n='s', k='o', b='W', s='s', o='o', W='W'); ZL = (.82, .92, 1.0)                                  # how large he folds it, by level
BACK_ = dict(s='n', o='k', W='b', n='s', k='o', b='s')
# ---- folded shapes: planes in px at level 2, x out of the hand, y across; 0 open, else what moves them
def mir(P_): return [(x, -y) for x, y in P_]
def turnd(P_, at, deg): a = math.radians(deg); u, v = math.cos(a), math.sin(a); return [(at[0] + (x - at[0]) * u - (y - at[1]) * v, at[1] + (x - at[0]) * v + (y - at[1]) * u) for x, y in P_]
def f_blade(o, t, m): return [([(0, -1.5), (9, -5), (32, -2.5), (38, 1), (10, .5)], 'n'), ([(0, 1.5), (9, 4), (30, 3), (38, 1), (10, .5)], 'k'), ([(9, 4), (30, 3), (38, 1), (16, 1.6)], 's')]
def f_grazer(o, t, m):                               # low as the beast itself: a long low bar carried over the grass, a row of short blades under it, its pale snout ahead
    d = m.get('drop', 7); s = 1.6 * math.sin(t * 1.5) if m.get('busy') else 0; X = [9 + 4.6 * i for i in range(5)]
    return [([(0, -1.6), (3, -1.6), (12, d - 3), (8, d - 1)], 'k'), ([(6, d), (10, d - 6), (24, d - 6), (33, d - 2), (33, d + 1), (6, d + 1)], 'n'), ([(24, d - 6), (33, d - 2), (33, d + 1), (26, d + 1)], 'W'), ([(6, d - 1), (26, d - 1), (26, d + 1), (6, d + 1)], 'k')] + [([(x - 2.2, d + 1), (x + 2.2, d + 1), (x + 3 + s * (1 if i % 2 else -1), d + 7)], 'so'[i % 2]) for i, x in enumerate(X)]
def f_crab(o, t, m):                                 # its claw: a broad palm, two hooked fingers, gold where they bite
    a = 9 + o; up = [([(13, -5), (21, -12), (29, -9), (34, 0), (27, -3), (20, -3)], 'n'), ([(20, -3), (27, -4), (34, 0), (26, -.5)], 's')]; lo = [([(13, 5), (20, 10), (28, 8), (32, 1), (26, 4), (19, 3)], 'k'), ([(19, 3), (26, 4), (32, 1), (26, 1.5)], 'o')]
    return [([(0, -2), (8, -3), (8, 3), (0, 2)], 'k'), ([(7, -4), (10, -6), (10, 6), (7, 4)], 's')] + [(turnd(q, (15, 3), a), c) for q, c in lo] + [(turnd(q, (15, -3), -a), c) for q, c in up] + [([(9, -5), (14, -8), (21, -4), (21, 0), (9, 0)], 'n'), ([(9, 0), (21, 0), (20, 4), (14, 7), (9, 5)], 'k')]
def f_collie(o, t, m):                               # a hound's head on its neck, ear up, jaws open
    return [([(0, -2), (7, -7), (12, 3), (8, 8), (0, 2)], 'k'), ([(3, -1), (8, -4), (10, 4), (6, 7)], 's'), ([(9, -9), (10, -17), (16, -9)], 's'), ([(12, -9), (10, -17), (17, -10)], 'n'), ([(7, -7), (12, -11), (20, -9), (21, -1), (11, 1)], 'n'), ([(20, -7), (32, -3.5), (31, -.5), (20, 0)], 'n'), ([(18, 0), (30, 0), (18, 3)], 'o'), ([(14, 1), (20, 2.5), (28, 3), (18, 6), (12, 4)], 'k'), ([(17, -6), (20, -5), (17, -4)], 'W')]
def f_kite(o, t, m): return [([(0, -1), (6, -1), (6, 1), (0, 1)], 'k'), ([(4, 0), (20, -14), (20, 0)], 'n'), ([(20, -14), (36, 0), (20, 0)], 's'), ([(4, 0), (20, 0), (20, 14)], 'k'), ([(20, 0), (36, 0), (20, 14)], 'o')]
def f_banger(o, t, m): return [([(0, -2), (20, -3.5), (20, 0), (0, 0)], 'n'), ([(0, 0), (20, 0), (20, 3.5), (0, 2)], 'k'), ([(17, -4), (20, -5), (20, 5), (17, 4)], 's'), ([(20, -4), (33, -12), (35, 0), (20, 0)], 'n'), ([(20, 0), (35, 0), (33, 12), (20, 4)], 'k'), ([(33, -12), (38, -6), (38, 0), (32, 0)], 's'), ([(32, 0), (38, 0), (38, 6), (33, 12)], 'o')]
def f_tripod(o, t, m):                               # three long feet out of one head, its eye in it
    leg = [([(5, -1.8), (36, 0), (5, 0)], 'n'), ([(5, 0), (36, 0), (5, 1.8)], 's')]; return [(turnd(q, (4, 0), 21), c.replace('s', 'o')) for q, c in leg] + [(turnd(q, (4, 0), -21), c) for q, c in leg] + leg + [([(-1, -4), (7, -5), (10, 0), (-1, 0)], 'n'), ([(-1, 0), (10, 0), (7, 5), (-1, 4)], 'k'), ([(2, 0), (4.5, -2.5), (7, 0), (4.5, 2.5)], 'W')]
def f_pigeonhole(o, t, m):                           # a box, its open front to us: a gold frame, two dark holes, a lid that claps
    H = lambda x: [([(x, -8), (x + 8, -8), (x + 8, 8), (x, 8)], 'k')] + ([] if m.get('lit') else [([(x + 4, 1), (x + 7, 4), (x + 4, 7), (x + 2, 4)], 's')]); lid = turnd([(8, -13), (32, -13), (31, -17), (9, -17)], (8, -13), -max(0, 12 + o))
    return [([(0, -1.6), (9, -3), (9, 3), (0, 1.6)], 'k'), ([(8, -12), (32, -12), (32, 12), (8, 12)], 's'), ([(8, 12), (32, -12), (32, 12)], 'o')] + H(11) + H(21) + [(lid, 'n')]
def f_ogre(o, t, m):                                 # its club: a thin grip, all the weight at the blunt end, studs
    return [([(x, y * .84) for x, y in q], c) for q, c in [([(22, -8), (24, -12), (27, -8)], 's'), ([(32, -10), (35, -14), (38, -9)], 's'), ([(24, 7), (27, 11), (30, 8)], 'o'), ([(34, 9), (38, 13), (39, 7)], 'o'), ([(41, -3), (46, -1), (41, 2)], 's'), ([(0, -1.5), (13, -2), (13, 0), (0, 0)], 'n'), ([(0, 0), (13, 0), (13, 2), (0, 1.5)], 'k'), ([(12, -2.6), (22, -8.6), (38, -10), (42, -5), (42, 1), (12, 1)], 'n'), ([(12, 0), (42, 1), (41, 6), (36, 9), (23, 7.6), (12, 2.6)], 'k'), ([(14, -3), (23, -8.6), (37, -9.6), (30, -4)], 's'), ([(9, -2.8), (12, -3), (12, 3), (9, 2.8)], 's')]]
def f_cobra(o, t, m):                                # a thin neck, its hood spread wide, gold inside; the narrow head low out of it, two fangs
    return [([(0, -1.6), (12, -2.4), (12, 2.4), (0, 1.6)], 'k'), ([(8, -1), (13, -13), (18, -15), (24, -11), (31, -3), (31, 0), (8, 0)], 'n'), ([(8, 0), (31, 0), (31, 3), (24, 11), (18, 15), (13, 13), (8, 1)], 'k'), ([(12, -2), (15, -11), (18, -12), (22, -9), (26, -2)], 's'), ([(12, 2), (26, 2), (22, 9), (18, 12), (15, 11)], 'o'),
        ([(25, -3), (29, -4.6), (34, -4), (39, -1.4), (39, 0), (25, 0)], 'n'), ([(25, 0), (39, 0), (39, 1.4), (34, 4), (29, 4.6), (25, 3)], 'k'), ([(30, -3), (33, -2.6), (30, -1)], 'W'), ([(33, 3), (36, 2.4), (36, 8)], 'W'), ([(36.5, 2), (39, 1), (39, 6)], 'W')]
CASE_ = [([(-3, -3), (3, -3), (3, 0), (1.5, 0), (1.5, -1.6), (-1.5, -1.6), (-1.5, 0), (-3, 0)], 'n'), ([(-9, 0), (9, 0), (9, 12), (-9, 12)], 'n'), ([(-9, 12), (0, 5), (9, 12)], 'k'), ([(-9, 0), (9, 0), (0, 7)], 's'), ([(0, 0), (9, 0), (0, 7)], 'o'), ([(-1.4, 5), (1.4, 5), (1.4, 8.4), (-1.4, 8.4)], 'W')]
def f_suit(o, t, m): return CASE_
def f_demon(o, t, m):                                # its wing for a blade: one long bone, three claws of skin under it
    return [([(1, 0), (14, -5), (11, 9)], 'k'), ([(14, -5), (11, 9), (17, 3)], 's'), ([(14, -5), (17, 3), (22, 10), (24, -7)], 'n'), ([(24, -7), (22, 10), (28, 2)], 's'), ([(24, -7), (28, 2), (33, 6), (33, -7)], 'k'), ([(33, -7), (33, 6), (37, -3)], 'o'), ([(0, -1.6), (14, -7.5), (31, -9.5), (43, -5), (30, -6.5), (14, -4), (0, 1.6)], 'n'), ([(12, -7), (13, -12), (17, -8)], 'n')]
FORMS = dict(blade=f_blade, grazer=f_grazer, crab=f_crab, collie=f_collie, kite=f_kite, banger=f_banger, tripod=f_tripod, pigeonhole=f_pigeonhole, ogre=f_ogre, cobra=f_cobra, suit=f_suit, demon=f_demon)
def fill(px, W_, c, al=None, along=None):            # one plane, straight edges, by the middles of its px
    ys = [y for _, y in W_]; n = len(W_)
    for Y in range(math.floor(min(ys)), math.ceil(max(ys)) + 1):
        X_ = sorted((b[0] - a[0]) * (Y - a[1]) / (b[1] - a[1]) + a[0] for a, b in zip(W_, W_[1:] + W_[:1]) if (a[1] > Y) != (b[1] > Y))
        for a, b in zip(X_[::2], X_[1::2]):
            for X in range(math.ceil(a - .35), math.floor(b + .35) + 1): px[X, Y] = c
def planes(form, at, ang, z=1.0, wide=1.0, over=None, o=0.0, t=0, m={}, f=1):
    """a shape at a px, turned by ang; wide: how far its folds stand open across (0 shut); over (0..1): gold has run this far from the hand, its front white"""
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); px = {}; L = max(x for q, _ in FORMS[form](0, 0, {}) for x, _ in q) * z
    for q, c in FORMS[form](o, t, m): fill(px, [(at[0] + x * z * u - y * z * wide * v, at[1] + x * z * v + y * z * wide * u) for x, y in q], c)
    if over is not None:
        for (x, y), c in list(px.items()):
            k = ((x - at[0]) * u + (y - at[1]) * v) / max(1, L); e = over * 1.25 - k + .06 * math.sin(((y - at[1]) * u - (x - at[0]) * v) * 1.7)
            if e > 0: px[x, y] = 'W' if e < .16 and over < 1 else OVER[c]
    else:
        for (x, y), c in list(px.items()):           # light on the upper folds: one px, only on black
            if c == 'n' and (x, y - 1) not in px and (x + y) % 23 > 2: px[x, y] = 'b'
    return px
# ---- a mob in the sheet
def smooth(S, px, n=2):
    for _ in range(n): S = {q for q in px if sum((q[0] + a, q[1] + b) in S for a in (-1, 0, 1) for b in (-1, 0, 1)) > sum((q[0] + a, q[1] + b) in px for a in (-1, 0, 1) for b in (-1, 0, 1)) / 2}
    return S
@functools.lru_cache(maxsize=600)
def _cast(items):                                    # few large straight planes: gold where the mob was light, black where it was dark; its eyes and teeth stay
    px = dict(items); LU = metal.LUM; val = {q: LU.get(v, 60) for q, v in px.items()}; V = sorted(v for q, v in val.items() if px[q] != 'k'); hi = V[len(V) * 3 // 5] if V else 0; hi = max(hi, V[len(V) // 4] + 1 if V else 0); S = smooth({q for q in px if val[q] >= hi}, px, 3); M = metal.marks(px); Q = sorted(px); Q0 = min(y for _, y in Q) * .55; n = max(4, min(11, len(Q) // 62)); seeds = [Q[0]]
    while len(seeds) < n: seeds.append(max(Q[::3], key=lambda q: min(math.dist(q, s) for s in seeds)))
    seeds = [(x + .3 * i, y - .2 * i) for i, (x, y) in enumerate(seeds)]; cell = {q: min(range(n), key=lambda i: math.dist(q, seeds[i])) for q in Q}; out = {}
    for x, y in Q:
        c = cell[x, y]; g = (x, y) in S; lit_ = c % 2 == 0; tone = ('s' if lit_ else 'o') if g else ('n' if lit_ else 'k')
        if (x, y) in M: tone = 'W'
        elif g and px[x, y] == 'k' and y < Q0 and metal.line(px, (x, y)): tone = 'k'
        elif not g and tone == 'n' and ((x, y - 1) not in px or cell.get((x, y - 1), c) != c): tone = 'b'
        elif g and tone == 'o' and cell.get((x - 1, y), c) != c: tone = 's'
        out[x, y] = tone
    return out
def whole(px):                                       # a sheet spans the gaps under what it lies on
    out = dict(px)
    for x, y in list(px):
        for n in range(2, 8):
            if (x + 1, y) in px: break
            if (x + n, y) in px: [out.setdefault((x + i, y), 'k') for i in range(1, n)]; break
    return out
def cast(px, level=1, t=0, seams=True, up=0.0): return dict(_cast(tuple(sorted(px.items())))) if px else {}
def cling(px):                                       # wet on it: black, every edge of the thing drawn through it as a ridge
    out = {}; LU = metal.LUM
    for (x, y), v in px.items():
        ridge = v == 'k' and metal.line(px, (x, y)); top = (x, y - 1) not in px or (x - 1, y) not in px and (x, y + 1) in px
        out[x, y] = 'b' if ridge and (x + 1, y + 1) in px else 'b' if top and v != 'k' else 'n' if LU.get(v, 60) > 95 or v == 'k' and not ridge and (x, y - 1) in px and px[x, y - 1] != 'k' else 'k'
    return out
OIL = dict(k='k', g='n', l='s', W='W')
def oil(c, s, lv): return OIL.get(c, c)
def oiled(px, lv, t=0): return {q: OIL.get(c, c) for q, c in px.items()}
def tongue(level, at, ang, tg, t, big=1.0, loose=0.0, live=1.0, f=1, crease=0, edge=True, style=None, lag=0):    # the sail on its line, or one pleat that stands up: a plane in the light, a plane in the dark
    z = SL[level - 1] / 1.32 * big; out = {}
    if style == 'pleat': out = planes('kite', at, ang, ZL[level - 1] * big * tg[0] / 21, .75 + .25 * math.sin(t * .5), None)
    else:
        L = tg[0] * SL[level - 1] * big; w = max([a for a, b in tg[4]]) * z * 1.3 + .6
        if L < 3: return {}
        a = math.radians(ang); u, v = math.cos(a), math.sin(a); X = lambda x, y: (at[0] + x * u - y * v, at[1] + x * v + y * u); fill(out, [X(0, -w), X(L, 0), X(0, .2)], 's'); fill(out, [X(0, 0), X(L, 0), X(0, w)], 'n' if L > 9 else 'k')
    return ink(out) if edge else out
# ---- what he holds
def model(m, name, at, ang, z, me=None, wide=1.0, over=None, o=0.0):
    st = dict(busy=getattr(m, 'busy', 0), lit=getattr(m, 'lit', 0)); t = m.c.t
    if name == 'collie' and getattr(m, 'away', 0) or name == 'suit' and getattr(m, 'away', 0): return {}
    if name == 'collie': ang = max(-24, min(20, ((ang + 180) % 360 - 180) * .5))
    if name == 'grazer': ang = max(-14, min(12, ((ang + 180) % 360 - 180) * .3)); st['drop'] = max(0, min(8, (-8 - at[1]) / z))
    if name == 'suit': w = getattr(m, 'swing', 0); ang = (ang - 90) * w + (6 * math.sin(t * .1)) * (1 - w)
    px = planes(name, at, ang, z, wide, over, o, t, st)
    if name == 'demon' and getattr(m, 'lit', 0) or name == 'demon' and wide > .9:
        a = math.radians(ang); fl = {}
        for i in range(max(1, m.lit)): x, y = ((41, -6), (33, 4), (22, 8))[i]; h = 5 + t // 3 % 2 if not m.lit or getattr(m, "cold", 99) < 5 else 9 + 1.2 * m.level; shard.flame(fl, at[0] + (x * math.cos(a) - y * math.sin(a)) * z, at[1] + (x * math.sin(a) + y * math.cos(a)) * z, h, t, i * 2)
        px.update(ink(fl))
    if name == 'banger' and st['busy']: a = math.radians(ang); shard.flame(px, at[0] + 35 * z * math.cos(a), at[1] + 35 * z * math.sin(a) + 3, 6 + t % 3, t)
    return ink(px)
def px(s, at, ang, f=1):
    if s.hide or s.name in HOMES and s.k >= s.n: return {}
    z = ZL[s.level - 1] * s.big; k = s.k / s.n; name = s.name; was = getattr(s, 'was', name)
    if name in HOMES and was not in FORMS: return {}
    hot = s.c.me.smearing or s.hot > 0
    if getattr(s, 'hott', -1) != s.c.t: s.hott = s.c.t; s.run = min(1.0, getattr(s, 'run', 0) + .4) if hot else getattr(s, 'run', 0); s.cold = 0 if hot else getattr(s, 'cold', 99) + 1; s.run = 0 if s.cold > 9 else s.run; s.swing = lerp(getattr(s, 'swing', 0), 1 if hot or abs(ang - 0) > 95 else 0, .5)
    over = None if s.cold > 9 else s.run if s.cold < 4 else max(.01, 1 - (s.cold - 3) / 6); wide = 1.0 if s.cold > 14 else 1.18 if s.cold < 3 else 1.0
    if s.shut and not hot: wide = .55
    if was != name and k < 1:                        # one shape folds flat, the next opens out of it
        old = was if was in FORMS else 'blade'; new = name if name in FORMS else 'blade'; crack = k >= .45 and getattr(s, 'cracked', None) != (name, was); s.cracked = (name, was) if k >= .45 else None
        if crack and name in FORMS and not s.hide: a = math.radians(ang); X = at[0] + 16 * math.cos(a); Y = at[1] + 16 * math.sin(a); [s.motes.append(Mote(s.level, s.c.me.x + s.c.me.f * X, s.c.me.y + 1, max(1, s.c.me.lift - Y), 1.6 * j * s.c.me.f, 0, 1.2)) for j in (-1, 1)]
        if k < .45 and was in FORMS: return ink(planes(old, at, ang, z * (1 - k * .5), 1 - k * 2, None, 0, s.c.t)) if not (old == 'collie' and s.away) else {}
        q = max(.12, (k - .4) / .6); w = 1.22 * math.sin(math.pi * .7 * q) if name in FORMS else 1 - q; e = planes(new, at, ang if new != 'suit' else 0, z * (.6 + .4 * q), w, min(.99, q * 1.1) if name in FORMS else None, 0, s.c.t)
        if q < .45 and name in FORMS and new != 'suit': a = math.radians(ang); [e.__setitem__((round(at[0] + math.cos(a) * r), round(at[1] + math.sin(a) * r)), 'W') for r in range(3, round(34 * z * (.6 + .4 * q)))]
        return ink(e)
    if name in HOMES: return {}
    return model(s, name, at, ang, z, None, wide, over, s.open)
def packet(n, at, ang, gold=False, long=17):         # a shape shut: its own folds laid on each other, a flat blade of the sheet; the next one wears its gold side out
    n = n if n in FORMS else 'blade'; L = max(max(abs(x) for x, _ in q) for q, _ in FORMS[n](0, 0, {})); s = n == 'suit'; return ink(planes(n, at, ang - 90 * s, long / (12 if s else L), .5 if s else .3, 1.0 if gold else None))
def small(m, n, at, ang, k, o=0): n = n if n in FORMS else 'blade'; z = ZL[m.level - 1] * k * 1.08; m_ = m.lit; m.lit = 0; b = m.busy; m.busy = 0; back = math.cos(math.radians(ang)) < -.05; o = model(m, n, (0, 0) if back else at, 180 - ang if back else ang, z, o=o); o = {(round(at[0] - x), round(at[1] + y)): c for (x, y), c in o.items()} if back else o; m.lit = m_; m.busy = b; return o
def to(s, shape, n=5, big=None):
    was = s.name; _to(s, shape, n, big); s.was = was if s.name != was else getattr(s, 'was', was) if s.k < s.n and False else s.name
def shed(s, x, y, up, vx, vy, vu, n=1, z=2):         # nothing falls from him at rest
    if vx or vy or vu: _shed(s, x, y, up, vx, vy, vu, n, z)
# ---- scraps of leaf: each rocks down on the air, black side, gold side; lies a moment, is taken by the wind
class Mote:
    def __init__(s, lv, x, y, up, vx, vy, vu, z=2): s.lv, s.x, s.y, s.up, s.vx, s.vy, s.vu, s.z = lv, x, y, up, vx, vy, vu, z; s.t = 0; s.seed = random.randrange(99); s.down = 0; s.life = 80; s.big = s.seed % 3
    def step(s, me):
        s.t += 1; s.z = -12 if abs(s.x - me.x) < 17 and s.up > 16 else 2      # never before his face
        if s.down: s.down += 1; s.life = s.t if s.down > 12 + s.seed % 9 else s.life; return
        w = math.sin(s.t * .3 + s.seed); s.x += s.vx + w * 1.1 * min(1, s.t / 8); s.y += s.vy; s.up += s.vu; s.vx *= .88; s.vy *= .88; s.vu = max(-.75 + .5 * abs(w), s.vu - .24) if s.vu < 0 or s.t > 3 else s.vu * .8
        if s.up <= 0: s.up = 0; s.down = 1
    def draw(s, sc):
        w = math.sin(s.t * .3 + s.seed) if not s.down else .4; l = 2.2 + s.big * .9 - max(0, s.down - 9) * .2; c = math.cos(s.t * .3 + s.seed); a = w * .7; q = {}
        if l < .8: return
        u, v = math.cos(a), math.sin(a); h = .5 + 1.2 * abs(c) * (not s.down); fill(q, [(-l * u - h * v, -l * v + h * u), (l * u - h * v, l * v + h * u), (l * u + h * v, l * v - h * u), (-l * .4 * u + h * v, -l * .4 * v - h * u)], 's' if c > 0 or s.down else 'n'); q = q or {(0, 0): 's'}; q[min(q)] = 'o' if c > 0 or s.down else 'b'
        sc.put(Cell(ink(q), True), s.x, s.y + 1, lift=s.up, shadow=False, z=s.z)
# ---- its way through the air: one broad band that turns over: gold ahead, thin where it turns, black behind
def draw(s, sc, t):
    for m in s.motes: m.draw(sc)
    W = s.way
    if len(W) < 2 or not any(q[5] for q in W[1:]): return
    me = s.c.me; px = {}; n = len(W); S = []
    for i in range(1, n):
        if not W[i][5]: continue
        A, B = W[i - 1], W[i]; st = max(2, round(max(math.radians(abs(B[2] - A[2])) * max(B[3], 22) * 1.3 / .6, math.hypot(B[0] - A[0], B[1] - A[1]) / .6)))
        for j in range(st): q = (j + 1) / st; S.append((*(lerp(A[k], B[k], q) for k in range(4)), (n - i - q) / 3.0))
    S = [S[i] for i in range(0, len(S), 3)] + S[-1:]; was = None
    for x, y, a, L, age in S:                        # straight pieces side by side, so that its edges are clean
        if age >= 1: was = None; continue
        r_ = math.radians(a); u, v = math.cos(r_), math.sin(r_); L = max(L, 22); turn = .4; g = min(1, abs(age - turn) / .2); hw = L * .17 * (.12 + .88 * math.sin(g * math.pi / 2)) * (1 if age < turn else 1 - max(0, age - .62) / .4); mid = L * (.84 + .1 * age); now = [(x + u * (mid + hw * e), (lambda b: b if b < 0 else b * .28)(y + v * (mid + hw * e))) for e in (-1, -.2, .66, 1)]
        if was:
            for e, c in enumerate(('o', 's', 'W' if age < .3 else 's') if age < turn else ('k', 'n', 'b')): fill(px, [was[e], was[e + 1], now[e + 1], now[e]], 'W' if age < .05 else c)
        was = now
    if px: sc.put(Cell(ink({(x - round(me.x), y): c for (x, y), c in px.items() if y <= 2}), True), me.x, me.y, shadow=False, z=.3)
# ---- where it bites: a fan of pleats cracks open out of the wound, turns from gold to black and shuts to one side
def splash(c, x, y, up, way=0, size=1.0, wide=200, n=None, z=3):
    c.wounds = [w for w in getattr(c, 'wounds', []) if c.t - w[0] < 3]; near_ = sum(abs(w[1] - x) < 12 for w in c.wounds); c.wounds.append((c.t, x))
    if near_: return
    lv = c.metal.level; t0 = c.t; R = random.Random(t0 + round(x)); n = (4, 5, 6)[lv - 1] + (wide > 220); wide = min(300, wide); T = [((i + .5) / n - .5, R.uniform(.72, 1.12) * (15, 17, 19)[lv - 1] * size ** .8) for i in range(n)]; N = 11; side = 1 if c.me.f > 0 else -1
    def d(sc, t):
        q = t - t0
        if q >= N: return
        op = (.55, 1, 1.04, 1)[q] if q < 4 else 1 - ((q - 3) / (N - 3)) ** 1.6; ln = (.7, 1.1, 1.05, 1)[q] if q < 4 else 1 - .3 * (q - 3) / (N - 3); r0 = 0 if q < 3 else 3 * (q - 2) ** .8; px = {}; shut = (1 - op) * .5 * side
        for i, (k, l) in sorted(enumerate(T), key=lambda v: abs(v[1][0])):
            a = way + (k * op + shut) * wide; h = wide / n * .5 * (.35 + .65 * op); h = min(h, 24); A = lambda e, r: (math.cos(math.radians(e)) * r, math.sin(math.radians(e)) * r); l = l * ln; tone = ('W', 's') if q < 1 else ('s', 'o') if q < 5 - i % 2 else ('n', 'k') if i % 2 else ('s', 'n')
            fill(px, [A(a, r0), A(a - h, l * .66), A(a, l + r0)], tone[0]); fill(px, [A(a, r0), A(a, l + r0), A(a + h, l * .66)], tone[1])
        px = ink(px); me = c.me; px = body_fold.clear(px, me, x - me.x, y + 1 - up - me.y); sc.put(Cell(px, True), x, y + 1, lift=up, shadow=False, z=z if q < 2 else -8)      # two frames before the foe, then behind it: who is struck is seen
    c.each.append(d); c.metal.spray(x, y, up, way, max(1, round((2, 3, 4)[lv - 1] * size)), 2.6 * size ** .5, wide * .6)
def scar(c, x, y, l=12, f=1, life=38):               # a crease pressed into the turf: hard straight folds that meet, one side of each in shade; they ease out from their ends
    t0 = c.t; R = random.Random(t0 * 3 + round(x)); w = l * .8; pts = [(-w, R.uniform(-1, 2)), (-w * .35, R.uniform(-4, -2)), (w * .25, R.uniform(1, 3)), (w, R.uniform(-3, 0))]; S_ = list(zip(pts, pts[1:])) + [(pts[1], (pts[1][0] + R.uniform(-2, 3), pts[1][1] + 6)), (pts[2], (pts[2][0] + R.uniform(-3, 2), pts[2][1] - 6))]
    def d(sc, t):
        k = (t - t0) / life
        if k >= 1: return
        px = {}
        for i, (a, b) in enumerate(S_):
            m = max(2, round(math.dist(a, b) * 1.5)); e = 1 - max(0, k * 1.25 - .25)
            for j in range(m + 1):
                q = j / m
                if abs(q - .5) * 2 > e: continue
                X, Y = round(lerp(a[0], b[0], q)), round(lerp(a[1], b[1], q)); px.setdefault((X, Y + 1), 'g'); px.setdefault((X + 1, Y + 1), 'g'); i < 3 and px.setdefault((X, Y + 2), 'g'); px[X, Y] = 'n' if k < .45 and i < 3 else 'w' if k < .7 else 'g'
        sc.flat(Cell(px, True), x, y)
    c.each.append(d); c.burst('turf', x, y, 1, 3 + l // 5, 1.5, 180 if f < 0 else 0, 120, lift=1.5, shape='leaf', rest=16, glow=False)
# ---- level 3: his pleats let themselves out behind him, one long strip in sharp folds, and hold the first shape at its end
def older(me):
    m = me.c.metal; k = [n for n in m.know if n != m.name][::-1]; u = me.lash
    if len(k) < 2 or me.level < 3 or me.load < .06 or me.side_ == 'up' or abs(u) < .02: return {}
    p = me.live(); g = body_fold.go_(p, me.side_)(-16); r = (-5 + g[0], -16 + g[1]); q = min(1, abs(u) / .28); rest = (-20, -24); to = (me.tailto[0], -me.tailto[1]); v = max(0, u); e = (lerp(rest[0], to[0], v), lerp(rest[1], to[1], v) - (8 * math.sin(math.pi * v) if v < 1 else 0)); e = (lerp(r[0], e[0], q), lerp(r[1], e[1], q)); n = 5; px = {}; L = math.dist(r, e) or 1; vx, vy = (e[0] - r[0]) / L, (e[1] - r[1]) / L; h = max(2, 5.5 - L * .07); P0 = [(lerp(r[0], e[0], i / n) - vy * h * (1 if i % 2 else -1) * .5, lerp(r[1], e[1], i / n) + vx * h * (1 if i % 2 else -1) * .5) for i in range(n + 1)]
    for i, (a, b) in enumerate(zip(P0, P0[1:])): w = 2.1; fill(px, [(a[0] - vy * w - vx * .5, a[1] + vx * w), (b[0] - vy * w, b[1] + vx * w), (b[0] + vy * w, b[1] - vx * w), (a[0] + vy * w, a[1] - vx * w)], 'nsk'[i % 2 if i % 4 < 3 else 2])
    return {**ink(px), **(m.kept(k[1], e, lerp(205, 180, v), .6) if u > .45 else packet(k[1], e, lerp(225, 180, v)))}
def shut_(me):                                       # what he holds shut now, the next one first; while he throws the sheet the one of his hand is shut too
    m = me.c.metal; k = [n for n in m.know if n != m.name][::-1]; return ([m.name] if getattr(m, 'thrown', 0) and m.name in m.know else []) + k
def hip(me):                                         # the next shape shut at his hip as a blade in its sheath; it leaves for the hand as the other comes back from it
    def d(p, f):
        m = me.c.metal; K = shut_(me); side = f == 'right'; g = body_fold.go_(p, f)(-13); at = (-1 + g[0], -13 + g[1]) if side else (4, -13 + g[1]); ang = 148 if side else 62; out = {}; k = m.k / m.n; was = getattr(m, 'was', m.name)
        if m.hide and not getattr(m, 'thrown', 0) and not K: return {}
        two = K[:2] if me.level < 3 or len(K) > 2 else K[:1]
        for i, n in reversed(list(enumerate(two))):
            q = 1.0; here = n
            if not i and k < 1 and was in m.know and was != m.name and m.name in FORMS: q = 1 - k / .45 if k < .45 else (k - .45) / .55; here = m.name if k < .45 else n
            h = me.hand() if q < 1 else at; e = (lerp(h[0], at[0], q), lerp(h[1], at[1], q)); out.update(packet(here, e, lerp(me.ang if side else ang, ang, q) + (24 if side else -30) * i, not i))
        return out
    return d
def pleat(me):                                       # the first shape is one pleat more in his fan, the longest, black
    def d(at, wide): K = shut_(me); return packet(K[-1], at, -(100 + 35 * wide), False, 29) if len(K) > 1 else {}
    return d
def sash(me):                                        # level 2: what is left of the sheet falls straight from his hip behind the thigh to the grass, black, its hem turned
    def d(p, f):
        m = me.c.metal
        if m.hide and not getattr(m, 'thrown', 0): return {}
        a = body_fold.go_(p, f)(-13); s = max(-7, min(7, me.soft)); w = math.sin(me.c.t * .09) * .5
        return ink(D_folds([(-5 + a[0], -14 + a[1]), (-6 + s * .3 + w, -8), (-6 + s * .7 + w, -1)], 3, 6, me.c.t, (.86,), False))
    return d
D_folds = body_fold.folds

# ---- light held: how it learns. he gathers the sheet, throws it over the mob; it clings, every edge of it shows; he pulls it taut and snaps it off; it stands there creased
# as the mob, folds over once, folds down once, and is a packet that flies into his hand and opens as the shape
def learn(c, me, m, f, quick=True):
    keys = shard.keys; keys.press('light', 1); n0, n1, n2, n3, n4 = (4, 4, 5, 2, 5) if quick else (6, 5, 7, 4, 7); way_, f.way = f.way, None; f.stunned = 70; f.vx = f.vy = 0; side = 1 if me.x < f.x else -1; me.f == side or None
    raw = {(x * (f.f if f.f < 0 else 1), y): v for (x, y), v in shard.cellof(f.kind).px.items()}; y0 = min(y for _, y in raw); xs = [x for x, _ in raw]; x0, x1 = min(xs), max(xs); w = (x1 - x0) / 2; mid = (x0 + x1) / 2; gap = abs(f.x - me.x); want = max(34, min(56, 24 + w + 6)); st = dict(phase=0, k=0.0, taut=0); t0 = c.t
    hand = lambda: (lambda h: (me.x + me.f * h[0], me.y, h[1] - me.lift))(me.hand())
    def flying(sc, t):                               # the sheet in the air: from his hand, broad, its gold underside to us as it turns over the mob
        if st['phase'] > 2: return
        hx, hy, hz = hand(); k = st['k']; dy = f.y - me.y; px = {}
        if not st['phase']: g = min(1, (t - t0) / n0); X = hx - me.x; sc.put(Cell(ink(body_fold.folds([(X, hz), (X - side * 7, hz + 5 + 3 * g), (X - side * (10 + 7 * g), min(-1, hz + 11)), (X - side * (15 + 10 * g), -1)], 4, 7, t, (.55,), True)), True), me.x, me.y, shadow=False, z=-.2); return
        if st['phase'] == 1: end = (lerp(hx - side * 14, f.x + side * (w + 4), EASE['out'](k)), lerp(hz + 8, y0 + dy - 7, k) - 13 * math.sin(math.pi * k)); mid_ = (lerp(hx, end[0], .5), min(hz, end[1]) - 9 * k - 1); W = [(hx, hz), mid_, end]; px = body_fold.folds([(a - me.x, b) for a, b in W], 5, 8 + 13 * k, t, (.35, 1.4))
        else:                                        # it comes down over it: a loose hem ahead of what clings
            top = y0 + dy; Y = lerp(top - 3, dy - 1, k); o = 5 * (1 - k) + 2; a, b = f.x - me.x + mid - w - o, f.x - me.x + mid + w + o; h = 9 - 4 * k; X = lambda q: lerp(a, b, q); low_ = lambda q, e=0: min(dy + 2, Y + h + e)
            fill(px, [(X(.04), Y - 2), (X(.4), Y - 4), (X(.36), low_(0, -1)), (X(-.03), low_(0, 2))], 'n'); fill(px, [(X(.4), Y - 4), (X(.7), Y - 4), (X(.72), low_(0, 1)), (X(.36), low_(0, -1))], 'k'); fill(px, [(X(.7), Y - 4), (X(.96), Y - 2), (X(1.03), low_(0, 0)), (X(.72), low_(0, 1))], 'n'); fill(px, [(X(-.03), low_(0, 2)), (X(.16), low_(0, .6)), (X(.03), Y + h * .25)], 's'); fill(px, [(X(.84), low_(0, .6)), (X(1.03), low_(0, 0)), (X(.98), Y + h * .2)], 'o')
        sc.put(Cell(body_fold.clear(ink({(round(x * me.f), y): v for (x, y), v in px.items()}), me) if me.f > 0 else ink(px), True), me.x, max(me.y, f.y) + 2, lift=max(me.y, f.y) + 2 - me.y, shadow=False, z=3)
    def skin(s):
        o, s.over = s.over, []; px = s.cell().px; s.over = o; Y = lerp(y0 - 3, 2, st['k'] if st['phase'] == 2 else 1); q = {a: v for a, v in cling(whole(px)).items() if a[1] <= Y}
        if st['phase'] == 3:                         # taut: it is pulled to a point toward his hand
            b = min((x for x, y in px if y < y0 * .45), default=-6) if me.x < s.x else max((x for x, y in px if y < y0 * .45), default=6); T = {}; g = st['taut']; hx, hy, hz = hand(); e = (lerp(b, hx - s.x, g), lerp(y0 * .72, hz + me.y - s.y, g)); fill(T, [(b + side * 6, y0 + 1), (e[0], e[1] - 1), (b + side * 3, y0 * .6)], 'n'); fill(T, [(b + side * 3, y0 * .6), (e[0], e[1] - 1), (e[0], e[1] + 1), (b + side * 5, y0 * .32)], 's'); q = {**{p: v for p, v in ink(T).items() if (s.x + p[0] - me.x) * side > 9}, **q}
        return q
    G = shard.G; c.each.append(flying); m.hide = True; m.thrown = 1; low = (-9, -11)
    yield from me.play(Key(P(sink=3, lean=-.14, near=low, far=(13, -17), head=(-1, 0)), n0, (gap - want) * .5, 'both', ang=-60))
    st['phase'] = 1; R_ = P(sink=3, lean=.26, near=(15, -23), far=body_fold.BEHIND, head=(3, 1), feet=((-8, 0), (6, 0)))
    for i in range(n1): st['k'] = (i + 1) / n1; yield from me.play(Key(R_, 1 if i else 1, (gap - want) * .5 / n1, 'line', ang=-30)) if i > 1 else me.play(Key(me.p.mix(R_, .6), 1, (gap - want) * .5 / n1, 'line'))
    st['phase'] = 2; st['k'] = 0; f.over.append(skin); f.shake = 1; splash(c, f.x, f.y, f.high * 1.2, -90, .01, 40) if 0 else None
    for i in range(n2): st['k'] = EASE['out']((i + 1) / n2); f.stunned = 60; yield from me.play(Key(P(sink=3.5, lean=.24, near=(16, -19 + i * .8), far=body_fold.BEHIND, head=(3, 1.5), feet=((-8, 0), (6, 0))), 1))
    keys.stage(1); st['phase'] = 3; c.jolt = 1; B_ = P(sink=4, lean=-.2, near=(12, -20), far=body_fold.BEHIND, head=(-2, 1), feet=((-9, 0), (6, 0)))
    for i in range(n3 + 2): st['taut'] = min(1, (i + 1) / 2); yield from me.play(Key(B_, 1, -1, 'both'))
    f.over.remove(skin); f.shake = 0; X0, Y0 = f.x, f.y; t1 = c.t; Q = cast(whole(raw)); off = side * -min(22, w + 9); nf = 4; tot = n4 + 2 * nf + 4; to = [0, 0, 0]; cx = mid; hgt = -y0; scar(c, X0 + off, Y0 + 2, round(w) + 4, -side, 40); c.jolt = 3; m.spray(X0, Y0, hgt * .6, 180 if side > 0 else 0, 3, 2, 120)
    def double(sc, t):
        k = t - t1
        if k >= tot: return
        out = {}; go = EASE['out'](min(1, (k + 1) / 3)); X = X0 + off * go; a = max(0, min(1, (k - n4) / nf)); b = max(0, min(1, (k - n4 - nf) / nf)); e = max(0, (k - n4 - 2 * nf) / 4); H = hgt / 2
        th = math.cos(math.pi * EASE['both'](a)); tv = math.cos(math.pi * EASE['both'](b)); far = {}
        for (x, y), v in Q.items():
            u, z = (x - cx) * side, y + H            # u > 0: the half that lies farther from him folds over to him
            if k < 1: v = 'W' if v in 'so' else 's' if v == 'n' else v
            elif k < 2 and v in 'bn': v = 's' if v == 'b' else v
            if a and u > 0: u *= th; v = BACK_[v] if th < 0 else v
            if b and z < 0: z *= tv; v = BACK_[v] if tv < 0 else v
            (far if (a and th < 0 and (x - cx) * side > 0 or b and tv < 0 and y + H < 0) else out)[round(cx + u * side), round(z - H)] = v
        out.update(far)
        if 0 < a < 1 and abs(th) < .5: [out.__setitem__((round(cx), y), 'W') for y in range(y0 + 2, 0) if (round(cx), y) in out or (round(cx) + 1, y) in out]      # the crease as it takes
        Y = Y0
        if e:                                        # the packet: a small square of it, over and over, to his hand
            s = 6.5 - 2 * e; r = k * 1.1; out = {}; pts = [(math.cos(r + i * math.pi / 2) * s, math.sin(r + i * math.pi / 2) * s * .8) for i in range(4)]; fill(out, pts[:3], 's' if k % 2 else 'n'); fill(out, [pts[2], pts[3], pts[0]], 'o' if k % 2 else 'k'); px_ = lerp(X + cx, to[0], e); py_ = lerp(Y0 - H * .5, to[1] + me.y, e) - 8 * math.sin(math.pi * e); sc.put(Cell(ink({(round(x), round(y)): v for (x, y), v in out.items()}), True), px_, me.y + 2, lift=me.y + 2 - py_, shadow=False, z=3); return
        sc.flat(Cell({(x + round(cx), y): 'g' for x in range(-22, 23) for y in range(-2, 4) if (x / max(4, w * (1 - .5 * a))) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}), X, Y); sc.put(Cell(ink(out), True), X, Y + 1, shadow=False, z=2)
    c.each.append(double); yield from me.play(Key(P(sink=4, lean=-.34, near=(5, -23), far=body_fold.BEHIND, head=(-3, 1), feet=((-10, 0), (7, 0))), 2, -3, 'snap'))
    for i in range(tot - 2):
        h = me.hand(); to[:] = [me.x + me.f * h[0], h[1], 0]; f.stunned = 8; j = i + 2; a = P(sink=1, lean=-.08, near=(9, -21 + (j > n4) * 2), far=body_fold.BEHIND) if j < n4 else P(sink=1, lean=.02, near=(13, -18 if j < n4 + nf else -14), far=body_fold.BEHIND); yield from me.play(Key(me.p.mix(a, .35), 1, 0, 'line', ang=-30))
        if i == tot - 6: m.know = ([q for q in m.know if q != f.kind] + [f.kind])[-m.level:]
        if i == tot - 4: m.now = shard.SHAPES[f.kind]; m.big = 1.0; m.to(f.kind, 5, 1.0); m.was = 'one'; m.hide = False; m.thrown = 0
    keys.let('light'); f.way = way_
# ---- the shell he rolls in: he folds himself up in the sheet, a many cornered thing of flat planes, gold where they turn to the light; points stand out where two folds meet
CORN = [(1.08, .0), (.86, .17), (1.12, .36), (.9, .58), (1.04, .8)]
def shell(c, me, m, R, st):
    H = {(x + 5, y + 28): v for (x, y), v in alien.piece(body_fold.drawn(me.level, 'right')[0]['head'], body_fold.drawn(me.level, 'right')[2], 0).items() if x > -7}; was = [me.x, me.f]
    def ball(sc, t):
        if not st['on']: return
        if abs(me.x - was[0]) > .8: was[1] = 1 if me.x > was[0] else -1
        was[0] = me.x; k = min(1, st['k']); a0 = st['a']; far = {}; px = {}; f = me.f; n = len(CORN); P_ = [(math.cos(q * math.tau + a0) * R * r, math.sin(q * math.tau + a0) * R * r - R) for r, q in CORN]; hub = (0, -R)
        for i in range(n):                           # it shuts leaf by leaf from behind him
            j = i if f > 0 else n - 1 - i
            if (j + .5) / n > k: continue
            a, b = P_[i], P_[(i + 1) % n]; e = ((a[0] + b[0]) / 2 * .6 + ((a[1] + b[1]) / 2 + R)) / R; mid = CORN[i][1] * math.tau + a0 + .62; o_ = (math.cos(mid) * R * 1.02, math.sin(mid) * R * 1.02 - R); fill(px, [hub, a, o_, b], 'n' if e < .2 else 'k'); w = CORN[i][1] * math.tau + a0
            i % 2 == 0 and fill(px, [a, o_, b, (math.cos(mid) * R * .66, math.sin(mid) * R * .66 - R)], 's' if e < .3 else 'o')
            if k >= 1 and i in (1, 3): fill(far, [(math.cos(w - .3) * R * .8, math.sin(w - .3) * R * .8 - R), (math.cos(w - .22) * (R + 6), math.sin(w - .22) * (R + 6) - R), (math.cos(w + .4) * R * .9, math.sin(w + .4) * R * .9 - R)], 's' if i == 1 else 'n')
        if k >= 1:
            [far.update(small(m, 'crab', (math.cos(w) * (R - 3), math.sin(w) * (R - 3) - R), math.degrees(w), e, 20)) for w, e in ((a0 + .4, .66), (a0 + 2.2, .5))]
        face = ink({(round(x * was[1]), math.floor(y - R + .5)): v for (x, y), v in H.items()}) if k > .5 else {}
        sc.flat(Cell({(x, y): 'g' for x in range(-15, 16) for y in range(-2, 4) if (x / 13) ** 2 + ((y - .5) / 2.8) ** 2 <= 1}), me.x, me.y); sc.put(Cell({**ink(far), **ink(px), **face}, True), me.x, me.y, lift=me.lift, shadow=False, z=1)
    return ball
# ---- the hound let loose: long and low over the grass, the head it has in his hand far ahead, its tail short and down
def dog(c, m, at, face, run, bite_=False):
    z = ZL[m.level - 1] * .92; w = run * .75; px = {}; b = math.sin(w) * 1.4
    leg = lambda x, y, a, l, v: fill(px, [(x - 2.2, y), (x + 2.2, y), (x + math.sin(a) * l + 1, y + math.cos(a) * l), (x + math.sin(a) * l - 1, y + math.cos(a) * l)], v)
    leg(5, -8 + b, math.sin(w + .5) * .95, 8, 'k'); leg(-10, -8 - b, -math.sin(w + .6) * .95, 8, 'k')
    fill(px, [(-12, -12 - b), (-20, -8 - b), (-19, -6 - b), (-11, -8 - b)], 's'); fill(px, [(-14, -11 - b), (-9, -14 - b), (3, -13 + b), (9, -16 + b), (11, -9 + b), (3, -7 + b), (-5, -9), (-12, -7 - b)], 'n'); fill(px, [(-12, -7 - b), (-5, -9), (3, -7 + b), (11, -9 + b), (4, -5 + b), (-5, -7)], 'o')
    leg(7, -8 + b, math.sin(w) * .95, 8, 'n'); leg(-10, -9 - b, -math.sin(w) * .95, 9, 'n')
    for (x, y), v in planes('collie', (4, -13 + b), -2, .66).items(): px[x, y] = v
    q = ink({(round(x * z), round(y * z)): v for (x, y), v in px.items()}) if z > .97 else ink({(X, Y): px[round(X / z), round(Y / z)] for X in range(-24, 34) for Y in range(-28, 3) if (round(X / z), round(Y / z)) in px})
    c.t and c.sc.put(Cell({(x * (1 if face > 0 else -1), y): v for (x, y), v in q.items()}, True), at[0], at[1], lift=at[2] if len(at) > 2 else 0, shadow=True, z=1)
def cone(c, me, m, S_=1.0, far=58):                  # the blast: the horn's folds shoot out as one fan of long pleats, white, gold, black, and tear to scraps
    t0 = c.t; h = me.hand(); m.lag = m.lagv = 0; x, y, up = me.x + me.f * (h[0] + m.len() + 3), me.y + 1, -h[1]; f = me.f; L = far * S_ ** .5 * 1.05; n = 7; R = random.Random(t0); T = [((i + .5) / n - .5, R.uniform(.78, 1.05)) for i in range(n)]
    def d(sc, t):
        k = t - t0
        if k > 10: return
        px = {}; g = (.45, .85, 1, 1.04, 1.06)[k] if k < 5 else 1.06; r0 = (0, 0, 3, 9, 16, 24, 32, 40, 47, 53, 57)[k]; op = (.5, .85, 1, 1, 1, .95, .85, .72, .6, .5, .4)[k]
        for i, (q, l) in enumerate(T):
            a = q * 50 * (.75 + .25 * op); h_ = 50 / n * .62 * op; A = lambda e, r: (math.cos(math.radians(e)) * r * f, math.sin(math.radians(e)) * r); tone = ('W', 's') if k < 2 else ('s', 'o') if k < 4 + (i % 3) else ('n', 'k') if i % 2 else ('s', 'n'); E = L * l * g
            if E < r0 + 5: continue
            fill(px, [A(a, r0 + 2 * (i % 2)), A(a - h_, lerp(r0, E, .76)), A(a, E)], tone[0]); fill(px, [A(a, r0 + 2 * (i % 2)), A(a, E), A(a + h_, lerp(r0, E, .76))], tone[1])
        sc.put(Cell(ink(px), True), x, y, lift=up, shadow=False, z=5)
    c.each.append(d); m.spray(x + 18 * f, y, up, 0 if f > 0 else 180, 9, 4.6, 50); c.jolt = 6; [c.burst('turf', x + (14 + 13 * i) * f, y + (i % 3 - 1) * (4 + 2 * i), 1, 3, 2.4, 0 if f > 0 else 180, 50, lift=1.4, shape='leaf', rest=16, glow=False) for i in range(4)]
def CASE(lv, t=0): o = {}; [fill(o, q, c) for q, c in CASE_]; return {(x, y - 1): c for (x, y), c in ink(o).items() if y > -4}
def tether(W, t):                                    # the kite's line: a narrow strip of the sheet, black and gold by turns
    L = [(a, b) for a, b in W[::4]] + [W[-1]]; return ink(body_fold.folds(L[:1] + L[1:-1:2] + L[-1:], 2.4, 2.4, t, (.2, .4, .6, .8)))
def eye_ring(px, r, t, blink):                       # what the eye looks at: a square that folds in on itself, corner on corner, closer with every count
    px = {}; a0 = t * .05
    for j in range(4):
        a = a0 + j * math.pi / 2; X = lambda e, q: (math.cos(e) * r * q, math.sin(e) * r * q * .46); fill(px, [X(a, 1.05), X(a + .5, .8), X(a, .62)], 'W' if blink else 's'); fill(px, [X(a, 1.05), X(a, .62), X(a - .5, .8)], 'W' if blink else 'n')
    return ink(px)
# ---- him on the stage: with nothing learnt he stands as drawn, the sheet in his hands; with a shape in his hand the other arm lies on his back, or holds the one before
HELD = dict(right=((12, -15), -26), down=((-12, -10), -118), up=((12, -9), -62))
class Cast(shard.Cast):
    def side3(s): return s.side_
    def _known(s): m = getattr(s.c, 'metal', None); return bool(m and m.know)
    @property
    def rest(s): g = s.side_; return P(near=HELD[g][0]) if s._known() else s._norm(P())
    @rest.setter
    def rest(s, v): pass
    @property
    def restang(s): return HELD[s.side_][1]
    @restang.setter
    def restang(s, v): pass
    def _norm(s, p):
        g = 'down' if s.side_ == 'down' else 'right'; know = s._known(); m = getattr(s.c, 'metal', None); H = body_fold.HAND[g][s.level]
        if p.near is not None and p.far is not None: return p
        p = copy.copy(p); p.near = p.near if p.near is not None else HELD[s.side_][0] if know else H[0]
        if p.far is None: p.far = H[1] if not know and not (m and (m.hide or m.name not in HOMES)) else body_fold.BEHIND if g == 'right' else (6, -6)
        return p
    @property
    def p(s): return s._p
    @p.setter
    def p(s, v): s._p = s._norm(v) if hasattr(s, 'c') else v
    def play(s, *ks):                                # far leaps are even strides, never one jump of a frame
        for k in ks:
            k.pose = s._norm(k.pose); g = k.go
            if abs(g) > 12 and k.n < 7 and s.side_ == 'right':
                k = copy.copy(k); k.go = 0; x = s.x; i = 0
                for _ in super().play(k): i += 1; s.x = x + g * s.f * i / k.n; yield
            else: yield from super().play(k)
    def tick(s): super().tick(); m = s.c.metal; s.z = -7 if s.smearing or m.hot > 0 or getattr(m, 'cold', 99) < 8 else 0; s.back_ = sash(s) if s.level == 2 and m.know else None; s.hip_ = hip(s) if s.level > 1 and m.know else None; s.pleat_ = pleat(s) if s.level > 2 and m.know else None
    def go(s, dx, dy=0, run=False, hold=None, ang=None, **k):
        if not s._known() and hold is None: yield from super(shard_cast, s).go(dx, dy, run=run, hold={}, **k); return
        yield from super().go(dx, dy, run, hold or dict(near=(12, -14 if run else -15)), (-10 if run else -22) if ang is None else ang, **k)
    def face(s, d):
        s.dir = d
        if not s._known(): s._p = s.rest
shard_cast = shard.Cast
class Metal(shard.Metal): shut = False
_to, _shed = shard.Metal.to, shard.Metal.shed
Metal.px, Metal.to, Metal.shed, Metal.draw = px, to, shed, draw
_stage = shard.stage_
def stage_(*a, **k):
    c, me, m, F = _stage(*a, **k); m.kept = lambda n, at, ang, k: small(m, n, at, ang, k); me.off = lambda *a: {}; me.p = me.rest; me.ang = me.restang; return c, me, m, F
def patched(name, *subs):                            # a scene's own function with a line of its drawing changed, ours alone
    q = inspect.getsource(getattr(shard, name))
    for a, b in subs: assert a in q, (name, a); q = q.replace(a, b)
    d = {}; exec(q, shard.__dict__, d); return d[name]
def echo(m, me, pos, st, up, L, t):                  # where it was: two of itself, shut narrower the older, gold then black
    G_ = {}
    for j in (2, 1): u, v = pos(min(78, st['a'] + 15 * j), st['r']); G_.update({q: 'ko'[j == 1] if c in 'nk' else 'nso'[j - 1 if j == 2 else 1] for q, c in ink(planes('kite', ((u - me.x) * me.f - 6, v - me.y - up), (st['a'] + 15 * j) * .5, ZL[m.level - 1] * .8 / j ** .5, .7 / j)).items()})
    return {q: 'k' if any((q[0] + a, q[1] + b) not in G_ for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) else c for q, c in G_.items()}
OWN = dict(dog=dog, oil=oil, oiled=oiled, cast=cast, Mote=Mote, splash=splash, scar=scar, older=older, learn=learn, small=small, shell=shell, cone=cone, tongue=tongue, CASE=CASE, Cast=Cast, Metal=Metal, stage_=stage_, TETHER=tether, EYE_RING=eye_ring, ECHO=echo,
    kite=patched('kite', ("[line_.__setitem__((round(p), round(q)), 'W' if i % 7 < 2 else 'k') for i, (p, q) in enumerate(way)]", 'line_.update(TETHER(way, t))'), ('(17 if a > 0 else 15) * r', '(11 if a > 0 else 13) * r'), ('up = 11', 'up = 19'), ('me.y + 1 + (8 if y > me.y + 4 else 0), shadow=False, z=1)', 'me.y, lift=me.lift, shadow=False, z=1 + (8 if y > me.y + 4 else 0))'),
        ('soft(q_[0], q_[1], t + j) > .4 + .14 * j', 'False'), ('**line_, **px}', '**ECHO(m, me, pos, st, up, T[0], t), **line_, **px}')),
    arms=patched('arms', ("[[], ['crab'], ['grazer', 'crab']][level - 1]", '[]')),
    tripod=patched('tripod', ('sc.flat(Cell(px, True), tx, me.y)', 'sc.flat(Cell(EYE_RING(px, r, t, blink), True), tx, me.y)'), ("c.lit(tx, me.y, 30, 4, 'W')", 'None')))
def wear(level):
    """puts him and his sheet on the scenes of shard.py; returns what stood there before, for off()"""
    was = {n: shard.__dict__.get(n) for n in (*OWN, 'WHO', 'SKILL', 'STANCE')}; shard.__dict__.update(OWN); shard.WHO = KIND; shard.SKILL = {**shard.SKILL, 'kite': OWN['kite'], 'tripod': OWN['tripod']}; shard.STANCE = {g: (P(near=HELD[g][0]), HELD[g][1]) for g in HELD}; return was
def off(was): shard.__dict__.update(was)
