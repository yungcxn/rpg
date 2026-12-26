"""frost_horn: the five heads of the frost antlers, at 1 2 3, from the side and from the front or behind.
Head(me, look): his own horns go, the ice stands in their place and tilts as he lowers his head; full 0 .. 1 how much has grown, bare he has cast it, tilt degrees more ahead.
all numbers: x ahead (from the front: outward), y up is minus, from the root of the horn"""
from frost_ice import *
crv = gait.crv

EYE = {1: (3, 9), 2: (4, 0), 3: (6, 4)}               # of his head's upper left corner, seen from the side
FAR = dict(W='y', y='b', b='n'); COLD = {'o': 'y'}
APART = dict(far=dict(b=(7, 2, 24), d=(0, 0, 4)), near=dict(b=(-3, 2, -16)))      # how far the two of one head stand apart, ahead, down, tilt
class Pen:
    """turns and mirrors what is drawn from the root of one antler"""
    def __init__(s, x, y, tilt=0., f=1): s.x, s.y, s.f = x, y, f; q = math.radians(tilt); s.c, s.s = math.cos(q), math.sin(q); s.tilt = tilt
    def at(s, p): x, y = p[0], p[1]; return s.x + s.f * (x * s.c - y * s.s), s.y + x * s.s + y * s.c
    def ang(s, a): return a - s.tilt if s.f > 0 else 180 - (a - s.tilt)

# ---- a: hoar on a small bare tree: every twig carries needles of ice on the one side the wind came from. rows of a twig: x, y, thickness; the last of them grow last
WIND = 24
RIME = {1: [[(0, 0, 1.5), (-4, -7, 1.2), (-3, -15, .7)], [(-4, -6, 1), (4, -12, .6)], [(-4, -9, .9), (-9, -13, .6)]],
        2: [[(0, 0, 1.8), (-6, -8, 1.5), (-7, -18, 1), (-2, -27, .7)], [(-4, -6, 1.3), (5, -11, 1), (11, -18, .7)], [(-6, -10, 1.1), (-14, -15, .9), (-17, -23, .6)], [(-6, -15, 1), (3, -21, .6)], [(3, -10, .9), (12, -11, .6)]],
        3: [[(0, 0, 2.2), (-8, -9, 1.9), (-10, -21, 1.4), (-5, -33, .8)], [(-5, -6, 1.6), (7, -12, 1.3), (14, -22, .7)], [(-8, -11, 1.5), (-20, -16, 1.2), (-27, -26, .7)], [(-9, -17, 1.2), (3, -25, .9), (6, -33, .6)], [(6, -12, 1.1), (17, -13, .9), (24, -19, .6)], [(-10, -22, 1.1), (-18, -30, .8), (-17, -37, .6)], [(-19, -16, 1), (-30, -17, .6)]]}
def rime_(P, L, t, full, front, off=False):
    boughs = RIME[L]; n = full * len(boughs); young = len(boughs) - 1 - (t // 40) % (3 if L > 1 else 2); wind = math.radians(WIND if front or P.f > 0 else 180 - WIND) + math.radians(P.tilt * .3); wood, fringe = {}, {}
    for i, B in enumerate(boughs):
        e = min(1, max(0, n - i)) * (.3 + .7 * ease01((t % 40) / 28) if i == young else 1); C = [(*P.at(q), q[2]) for q in crv(B, 10)]; C = C[:max(2, round(len(C) * e))]
        if e < .1: continue
        wood.update(red.mass(C, 'Wyb', (.1, -.7), raw=True)); last = None; k = 0
        for j, (x, y, r) in enumerate(C):
            if last and math.dist(last, (x, y)) < 2.6 and j < len(C) - 1 or j < 4 and not i: continue
            a, b = C[max(0, j - 1)], C[min(len(C) - 1, j + 1)]; way = math.atan2(a[1] - b[1], b[0] - a[0]); q = wind; k += 1; last = (x, y)
            if abs(math.sin(way - q)) < .5: q = way + (.75 if math.sin(q - way) >= 0 else -.75)
            h = (2.6 + L) * (.55 + .75 * noise2(k, i, L)) * (.7 + .5 * j / len(C)) * min(1, e * 1.3)
            for d, z in ((0, 1), (.7, .6)) if j == len(C) - 1 else ((0, 1),): fringe.update(stroke((x + math.cos(q + d), y - math.sin(q + d) + 1), (x + math.cos(q + d) * (h * z), y - math.sin(q + d) * h * z + 1), 'y')); fringe.update(stroke((x, y), (x + math.cos(q + d) * (r + h) * z, y - math.sin(q + d) * (r + h) * z), 'W'))
    if off: return [(wood, 'n')]
    return [(wood, 'k'), ({q: v for q, v in fringe.items() if q not in wood}, None)]

# ---- b: clear ice broken off a glacier: a wall of blocks that stand side by side on a short neck, broken off square above and below, no finger, no point. a block: its corners; the first two: the neck, the clear one
SLAB = {1: [[(-2, 1), (-4, -5), (5, -6), (3, 1)], [(-5, -5), (-9, -15), (0, -21), (3, -5)], [(3, -5), (4, -11), (12, -14), (10, -6)]],
        2: [[(-3, 1), (-5, -7), (7, -8), (3, 1)], [(-7, -7), (-13, -21), (-2, -29), (2, -7)], [(2, -7), (2, -15), (12, -21), (11, -7)], [(-7, -7), (-10, -14), (-17, -12), (-14, -6)]],
        3: [[(-3, 1), (-6, -8), (8, -9), (4, 1)], [(-8, -8), (-15, -25), (-2, -36), (2, -8)], [(2, -8), (1, -18), (12, -27), (13, -8)], [(-8, -8), (-12, -18), (-22, -17), (-18, -7)], [(13, -8), (13, -14), (22, -17), (19, -8)]]}
def slab_(P, L, t, full, front, below):
    k = .35 + .65 * full; parts = []; r5 = lambda z: math.floor(z + .5); thin = lambda x: x * .8 + (0, 6, 11, 14)[L] if front else x
    for i, B in enumerate(SLAB[L]):
        V = [P.at((thin(x) * k, (y + (4 if front and i else 0)) * k)) for x, y in B]; g = fill(V, 'y'); X = set(g); mx = sum(x for x, _ in V) / len(V); lo = P.y - 6 * k
        for (x, y) in X:
            v = (x - mx) * P.f
            if (x - P.f, y) not in X or (x - 2 * P.f, y) not in X and L > 1: g[x, y] = 'b'
            if (x + P.f, y) not in X or (x + 2 * P.f, y) not in X and y < lo: g[x, y] = 'W'
            if not i: g[x, y] = 'b'
            if (x, y - 1) not in X or (x, y - 2) not in X and L > 1: g[x, y] = 'W'
        if i == 1:                                    # the clear one: what lies behind it is seen, darker
            for (x, y) in X:
                if g[x, y] == 'y' and (x, y) in below: g[x, y] = dict(r='b', u='b', w='n', k='n', n='n').get(below[x, y], 'b')
        for (x, y) in X:                              # one glare over all of them, hard edged
            if g[x, y] == 'y' and ((x - P.x) * P.f + (y - P.y) * .8 + 60 - (0 if t % 60 > 24 else t % 60)) % 24 < (2.4 if L < 3 else 3.4): g[x, y] = 'W'
        if L > 1 and i == 1:                            # a crack runs down, stands, heals
            q = (t + 27 * i) % 60; run = min(1, q / 10) if q < 42 else 0; top = min(X, key=lambda p: p[1]); x = top[0] + 2 * P.f
            for y in range(top[1], top[1] + round(run * (9 + 5 * L))): x += (0, P.f, 0, -P.f, -P.f, 0, P.f)[(y - top[1]) % 7] * (y % 2); (x, y) in X and g.__setitem__((x, y), 'n')
        if L > 1 and i == 1:          # bubbles the ice shut in
            cx, cy = r5(mx), r5(sum(y for _, y in V) / len(V)); [(cx + a * P.f, cy + b) in X and g.__setitem__((cx + a * P.f, cy + b), 'W') for a, b in ((-1, 5), (0, 6), (-1, 6), (1, 8), (1, 0))]
        parts.append(g)
    return parts

# ---- c: lances of clear ice, straight, hung close. where along the brow, angle, length, width
LANCE = {1: [(-3, 74, 11, 3), (-1, 57, 18, 3.6), (0, 30, 13, 3.4), (1, 12, 20, 3.6)],
         2: [(-5, 88, 13, 3.2), (-4, 70, 24, 4), (-3, 61, 15, 3.4), (-2, 40, 21, 4), (-1, 31, 31, 4.6), (0, 21, 16, 3.4), (1, 4, 26, 4), (-6, 112, 9, 3)],
         3: [(-8, 116, 14, 3.6), (-7, 92, 21, 4.2), (-6, 80, 34, 5), (-5, 71, 19, 3.8), (-3, 54, 40, 5.4), (-2, 45, 25, 4.2), (-1, 29, 31, 4.8), (0, 17, 43, 5.4)]}
DROPS = {1: [], 2: [(4, .7, 5), (4, .84, 3), (31, .7, 5)], 3: [(17, .62, 7), (54, .72, 6)]}
def lance_(P, L, t, full, front, ring=0, off=False):
    parts = []; n = full * len(LANCE[L]); tips = {}
    for i, (x, ang, l, w) in enumerate(LANCE[L]):
        e = min(1, max(0, n - i)); shake = ring * (1 if (t + i) % 2 else -1)
        if e < .1 or off and L > 1 and ang < 36: continue
        q = math.radians(P.ang((ang if not front else ang * .62 - 4) + shake)); a = P.at((x * .7, 0 if x > -4 else 1)); b = (a[0] + math.cos(q) * l * e, a[1] - math.sin(q) * l * e); g = shard(a, b, w, 'Wyb', belly=.16); tips[ang] = (a, b)
        if (t + i * 7) % 60 < 6: u = ((t + i * 7) % 60) / 6; g.update({q: 'W' for q in stroke((lerp(a[0], b[0], u * .9) - 1, lerp(a[1], b[1], u * .9)), (lerp(a[0], b[0], u * .9 + .1) + 1, lerp(a[1], b[1], u * .9 + .1)), 'W') if q in g})
        parts.append(g)
    if not front:
        for ang, u, l in DROPS[L]:
            if ang in tips: a, b = tips[ang]; m = (lerp(a[0], b[0], u), lerp(a[1], b[1], u)); parts.insert(0, shard(m, (m[0], m[1] + l * full), 2.6, 'Wyb', belly=.1))
    return parts

# ---- d: thin black horns water ran down from and froze: a curtain. horn: root to tip; the strands hang from it, from u to u, lengths
FALL = {1: ([(0, 0, 1.6), (-4, -9, 1.5), (-12, -12, 1.2), (-19, -10, .9), (-23, -13, .4)], ((.34, 5, 3), (.45, 17, 4.6), (.54, 9, 3.2), (.9, 5, 2.6))),
        2: ([(0, 0, 1.8), (-4, -14, 1.7), (-14, -20, 1.4), (-25, -17, 1), (-31, -21, .4)], ((.31, 7, 3), (.4, 23, 5.6), (.47, 13, 4), (.64, 10, 3.4), (.71, 18, 4.6), (.89, 8, 3))),
        3: ([(0, 0, 2), (-3, -17, 1.9), (-14, -27, 1.6), (-29, -25, 1.3), (-39, -19, .9), (-46, -23, .4)], ((.27, 10, 3.4), (.35, 34, 6.6), (.41, 21, 4.6), (.46, 9, 3.4), (.6, 28, 5.8), (.66, 14, 4), (.77, 9, 3), (.83, 20, 4.6), (.9, 6, 3)))}
def fall_(P, L, t, full, front, off=False):
    horn, S = FALL[L]; C = crv([(x * (.72 if front else 1), y, r) for x, y, r in horn], 9); C = [(-x if front else x, y, r) for x, y, r in C]; at = lambda u: C[round(u * (len(C) - 1))]; hang = []; whole = .62 if front and P.f < 0 and L > 1 else 1      # the one side broke off once
    for i, (v, l, w) in enumerate(S):
        if v > whole: continue
        x, y, r = at(v); a = P.at((x, y)); l = l * full * (1 if i else 1); g = shard((a[0], a[1]), (a[0] - P.f * .6, a[1] + l), w, 'Wyb' if i % 3 else 'WWy', belly=.5); hang.append(g)
        u = ((t + i * 23) % 60) / 22
        if u < 1 and L > 1: g.update({q: 'W' for q in ((math.floor(a[0]), math.floor(a[1] + l * u * .8)), (math.floor(a[0]) + 1, math.floor(a[1] + l * u * .8)), (math.floor(a[0]), math.floor(a[1] + l * u * .8) + 1)) if q in g})
    body = {}; [body.update(red.mass([(*P.at((x, y)), r) for x, y, r in C[:round(len(C) * whole)]], 'bnk', (.25, -.5), raw=True))]
    return [body] if off else [*hang[::2], *hang[1::2], body]

# ---- e: dead wood with hair ice: silk that grows out of it, combed back by the wind. wood: boughs; locks: from bough, where, length, how it falls
HAIR = {1: ([[(0, 0, 1.3), (-2, -7, 1.1), (2, -14, .9), (0, -22, .5)], [(-1, -6, 1), (6, -11, .8), (7, -16, .4)]], [(0, .42, 13, 1.1), (0, .66, 17, .75)]),
        2: ([[(0, 0, 1.6), (-3, -9, 1.4), (1, -18, 1), (-2, -26, .4)], [(-3, -8, 1.1), (6, -14, .8), (7, -20, .4)], [(0, -16, .9), (-7, -22, .4)]], [(0, .3, 15, 1.2), (0, .62, 25, .8), (2, 1, 20, .45), (1, .9, 14, .9)]),
        3: ([[(0, 0, 1.9), (-4, -10, 1.7), (0, -21, 1.3), (-4, -31, .9), (-1, -38, .4)], [(-3, -9, 1.3), (7, -16, .9), (9, -24, .4)], [(-1, -19, 1.1), (-11, -26, .8), (-13, -33, .4)]], [(0, .24, 20, 1.25), (0, .55, 32, .9), (1, .95, 18, 1), (2, .9, 25, .6), (0, .97, 29, .4)])}
def hair_(P, L, t, full, front):
    """few locks, each its own: broad where it leaves the wood, one hair at its end; sky and wood between them"""
    boughs, locks = HAIR[L]; C = [crv(b, 7) for b in boughs]; out = []; wood = {}
    for i, (b, u, l, drop) in enumerate(locks):
        x, y, _ = C[b][round(u * (len(C[b]) - 1))]; a = P.at((x, y)); l *= full * (.72 if front else 1); g = {}; n = max(1, round(l)); way = -1 if not front or i % 2 else -.5; wide = 1.6 + .55 * L
        for j in range(n):
            v = j / n; bow = -3 * math.sin(min(1, v * 1.5) * math.pi) * (1.2 - drop * .7) + drop * l * .62 * v ** 1.6 + math.sin(t * math.tau / 40 - v * 5 + i * 1.7) * 2.4 * v; w = wide * (1 - v) ** .7
            for k in range(-math.floor(w), math.floor(w) + 1): g[math.floor(a[0] + way * j + .5), math.floor(a[1] + bow + k + .5)] = 'W' if k < -w * .3 or v > .75 else 'b' if k > w * .45 else 'y'
        out.append((g, 'k'))
    for b in C: wood.update(red.mass([(*P.at((x, y)), r) for x, y, r in b], 'uwk', (.3, -.9), raw=True))
    return [*out, wood]

def lay_(px, g, tone={}):
    """one part over what is there, in ink; an open gap of a px or two between its own px is filled in shade, else the body's red shows through it"""
    g, edge = g if isinstance(g, tuple) else (g, 'k'); red.lay(px, {k: tone.get(v, v) for k, v in g.items()}, ink=edge)
def swept(px):
    """a lone px of ink within the ice would be taken for hide by red.clean and turn red"""
    for (x, y), c in list(px.items()):
        if c == 'k' and all(px.get((x + a, y + b), 'k') not in 'rwuk' for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b): px[x, y] = 'n'
class Head:
    """what lives in it goes round in 120 frames"""
    def __init__(s, me, look):
        s.me, s.look, s.full, s.bare, s.tilt, s.ring, s.out, s.half = me, look, 1., False, 0., 0, True, False; me.shapes.append(s.hornless); me.part('back', s.far); me.part('head', s.near); me.part('crest', s.both); me.tint = COLD; me.ice = s; s.body = me.cell; me.cell = s.behind; me.steps_ = False; s.trod, s.prints = {}, []; me.c.each.append(s.breathes)
    def hornless(s, o, m, me): x, y, r = o['horn'][0]; o['horn'] = [(x, y + (3 if me.dir in ('left', 'right') else 5), .3)] * 3
    def drawn(s, P, front=False, below=None, off=False):
        L, t = s.me.level, s.now()
        if s.bare or s.half and not off: return [red.mass([(*P.at((0, 1)), 1.8), (*P.at((-1, -3)), 1.4)], 'Wyb', raw=True)]
        return dict(a=lambda: rime_(P, L, t, s.full, front, off and not s.half), b=lambda: slab_(P, L, t, s.full, front, below or {}), c=lambda: lance_(P, L, t, s.full, front, s.ring, off), d=lambda: fall_(P, L, t, s.full, front, off), e=lambda: hair_(P, L, t, s.full, front))[s.look]()
    def lean(s): return s.tilt + 4.5 * max(-2, s.me.live()['head'][1])
    span = 0; mute = False      # mute: on the last way home his paws leave no frost, so that the clip ends as it began
    def now(s): n = len(s.me.c.sc.frames); return round(n * 120 * max(1, round(s.span / 120)) / s.span) if s.span else s.me.c.t       # span: the clip's length, so that it ends as it began
    def close(s): return 1 - min(1, max(0, s.lean() / 62))     # lowered to strike the two lie together, one broad blade, the far one only a rim
    def far(s, px, q, p):
        if q.side: x, y = round(p.head[0]) + (6, 7, 9)[q.lv - 1], round(p.head[1]) + (4, 2, 1)[q.lv - 1]; ax, ay, more = APART['far'].get(s.look, (0, 0, 9)); k = s.close(); more *= k; ax, ay = (lerp(2, ax, k), lerp(-5, ay, k)) if s.look == 'b' else (ax, ay); [lay_(px, g, FAR) for g in s.drawn(Pen(x + ax, y + ay, s.lean() + more), off=True)]
    def near(s, px, q, p):
        """his face stays before the ice: from the eye on nothing lies over it"""
        if not q.side: return
        hx, hy = round(p.head[0]), round(p.head[1]) - q.h; a, b = EYE[q.lv]; face = {(x, y): v for (x, y), v in px.items() if x >= hx + a - 2 and y >= hy + b - 2 and y < hy + b + 14}
        ax, ay, more = APART['near'].get(s.look, (0, 0, 0)); k = s.close(); more *= k; ax, ay = ax * k, ay * k; [lay_(px, g) for g in s.drawn(Pen(hx + (3, 4, 5)[q.lv - 1] + ax, hy + (6, 4, 3)[q.lv - 1] + ay, s.lean() + more), below=dict(px))]; px.update(face); swept(px)
    def both(s, px, q, p):
        hx, hy = round(getattr(p, 'turn', 0)), round(p.head) - q.h
        for f in (-1, 1): [lay_(px, g) for g in s.drawn(Pen(hx + 4 * f, hy + 3, dict(a=16, b=(26, 8, 8)[q.lv - 1], c=0, d=0, e=8)[s.look], f), True, dict(px), off=s.half and f < 0)]
        swept(px)
    def behind(s):
        """from behind: his own horns are gone here too, the ice stands on the back of his skull"""
        q = s.body(); me = s.me
        if me.dir != 'up': return q
        px = dict(q.px); x, y = me.spot('brow'); x, y = round(x), round(y); gold = [p for p, v in px.items() if v in 'soiue' and abs(p[0] - x) < 9 and p[1] < y + 9]; seen = set(gold)
        while gold: a, b = gold.pop(); new = [n for n in ((a + i, b + j) for i in (-1, 0, 1) for j in (-1, 0, 1)) if n not in seen and px.get(n) in tuple('soiue')]; seen.update(new); gold += new
        for p in seen: px[p] = 'r' if abs(p[0] - x) < 5 else px.pop(p) and None
        px = {p: v for p, v in px.items() if v}; near_ = lambda p, w: any(px.get((p[0] + i, p[1] + j), 'k') != 'k' for i in range(-w, w + 1) for j in range(-w, w + 1))
        px = {p: v for p, v in px.items() if v != 'k' or p[1] > y + 12 or near_(p, 1)}
        for f in (-1, 1): [lay_(px, g, FAR if s.look == 'a' and f > 0 else {}) for g in s.drawn(Pen(x + 3 * f, y + 3, dict(a=16, b=(26, 8, 8)[me.level - 1], c=0, d=0, e=8)[s.look], f), True, {}, off=s.half and f < 0)]
        return Cell(px, True)
    def breathes(s, sc, t):
        """what leaves his nose falls and lies along the grass, once in 40 frames; where a paw comes down the grass goes stiff"""
        me = s.me; q = s.now() % 40; up_ = {n: me.m[n][1] > .8 for n in ('hn', 'hf', 'fn', 'ff')}
        if not me.hidden and me.m['lift'] < 1 and me.level > 1 and not s.mute:
            for n, name in (('hn', 'hnear'), ('hf', 'hfar'), ('fn', 'near'), ('ff', 'far')):
                if s.trod.get(n) and not up_[n]: a = me.spot(name); s.prints.append((me.x + me.f * a[0], me.y + (-2 if name[-3:] == 'far' else 1), t, len(s.prints)))
        s.trod = up_; s.prints = [p for p in s.prints if t - p[2] < 34]
        for x, y, t0, i in s.prints: e = grown(t - t0, 4) * (1 - ease01((t - t0 - 24) / 9)); e > .2 and sc.put(Cell(stiff_tuft(0 if me.level < 3 or i % 2 else 1, e, i), True), x, y, shadow=False, z=-1)
        if q > 32 or me.hidden or me.dir == 'up' or not s.out: return
        x, y, up = me.at('jaws'); g = {}; z = (.6, .8, 1)[me.level - 1]; f = me.f if me.dir != 'down' else 1
        for i, (d, far) in enumerate(((0, 9), (3, 14), (7, 6))[:me.level + 1]):
            v = (q - d) / 12
            if v <= 0 or v > 1.9: continue
            u = min(1, v); on = max(0, v - 1); hx, hy = 1 + 5 * u + far * EASE['out'](min(1, on / .9)) + i, -(up - 1) * (1 - u ** 1.8) + i * 2 - 2; l = round((3 + 6 * u + 3 * on) * z)
            for j in range(l):                          # a thread each: along its fall while it falls, flat when it lies
                w = j / l; b = hy - j * (1.1 * (1 - u) + (.35 if u < 1 else 0)) + math.sin(j * .5 + i) * .6
                if noise2(j // 2, i, 9) > on * .8: g[round(hx - j * (.55 if u < 1 else 1)), round(min(b, 2))] = 'W' if w < .55 else 'y'
        sc.put(Cell({(a * f, b): v for (a, b), v in g.items()}, True), x, y, shadow=False, z=2)
