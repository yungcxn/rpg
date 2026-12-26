# boulderhead_held.py: the Boulderhead's held heavy (the user 2026-12-26): set b's spin while held, wider each stage, then the pound smashes
# boulders out of the ground and throws them to all sides. the heads, the rig and the tapped crush are boulderhead.py's
import itertools
from arms import *
import keys, boulderhead as B, boulderhead_skin as K      # the skin puts its clothes on the rig; the look worn is b
from boulderhead import cue, turf, lay, bowl, sheds, crack_, gone, later, pick, rnd, DARKER, CUES
from show import Piece
from him import Cell, ink
K.LOOK[0] = 'b'
K.ink = lambda px: ink({q: v for q, v in px.items() if v}); _grain = K.grain
def grain(l, e, k, t, lane):                            # level 1: what trails the stone is torn in three, two streaks of field stone and an end of hemp, each as long as it likes
    if l > 1: return _grain(l, e, k, t, lane)
    w = .16 * math.sin(t * 1.9) + .3 * (noise2(int(t * 3), 3, 7) - .5); chip = noise2(int(t * 6), int((e + 1) * 4), 5)
    if -1 <= e < -.42 + w: return None if chip > .93 else 'W' if e < -.8 and k > .4 else 'y' if e < -.62 + w * .5 else 'b'
    if -.12 + w < e < .36 + w * .6: return None if k < .34 or chip > .88 else 'b' if e < .06 + w else 'n'
    if e > .62: return None if k < .5 and noise2(int(t * 2), 9) > .4 or chip > .85 else 's' if int(t * 5) % 2 else 'o'
K.grain = grain
_piece = Piece.draw
def flies(s, sc): r = s.rest; s.rest = r if s.down or getattr(s, 'hush', 0) else max(r, 14); _piece(s, sc); s.rest = r      # the kit hides a lump in the air when it is to lie under 14 frames: a broken foe was gone in one frame
Piece.draw = flies
# ---- a stone with volume: a body of cut faces, turned in space, seen from the game's slant (x right, y to the viewer, z up)
SY, SZ = .6, .8                                         # a px of ground depth and of height on the screen
LIGHT = (-.52, .18, .84)
def unit(*v): m = math.sqrt(sum(q * q for q in v)); return tuple(q / m for q in v)
@functools.lru_cache(maxsize=None)
def hull(kind, seed):                                   # faces (normal, distance, matter) and corners; the size is 1
    r = random.Random(seed * 7 + len(kind)); F = []
    if kind == 'slab':                                  # flat, five to seven broken sides, a thin skin of turf on one face, earth under the other
        n = r.choice((5, 6)); F = [((0, 0, 1), .27, 'cap'), ((0, 0, -1), .27, 'under')]
        for i in range(n): a = math.tau * (i + r.uniform(-.28, .28)) / n; F.append((unit(math.cos(a), math.sin(a), r.uniform(-.25, .25)), (.98 if abs(math.cos(a)) > .6 else .68) * r.uniform(.85, 1.08), 'edge'))
        F.append((unit(r.uniform(.4, .8), r.uniform(-.8, -.4), .7), .66, 'chip'))
    else:
        n = 11 if kind == 'fist' else 12; away = unit(-.8, .25, .3) if kind == 'big' else unit(.7, .3, -.6)      # broken blocks, longer than high; a clod of the field sits on one side
        for i in range(n):
            z = 1 - 2 * (i + .5) / n; a = i * 2.39996 + r.uniform(-.35, .35); q = math.sqrt(1 - z * z); v = unit(math.cos(a) * q, math.sin(a) * q, z + r.uniform(-.12, .12))
            F.append((v, r.uniform(.78, 1) * math.sqrt((1.1 * v[0]) ** 2 + (.92 * v[1]) ** 2 + (.8 * v[2]) ** 2), 'clod' if sum(p * q for p, q in zip(v, away)) > (.72 if kind == 'big' else .86) else 'rock'))
    P = []
    for (a, da, _), (b, db, _), (g, dg, _) in itertools.combinations(F, 3):
        x = (b[1] * g[2] - b[2] * g[1], b[2] * g[0] - b[0] * g[2], b[0] * g[1] - b[1] * g[0]); det = sum(p * q for p, q in zip(a, x))
        if abs(det) < 1e-6: continue
        y = (g[1] * a[2] - g[2] * a[1], g[2] * a[0] - g[0] * a[2], g[0] * a[1] - g[1] * a[0]); z = (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]); p = tuple((da * x[i] + db * y[i] + dg * z[i]) / det for i in range(3))
        if all(sum(m * q for m, q in zip(n, p)) <= d + 1e-6 for n, d, _ in F): P.append(p)
    return F, P
def turned(axis, a, yaw=0):                             # first round itself, then over the ground axis: rows of a 3x3
    ca, sa, cy, sy = math.cos(a), math.sin(a), math.cos(yaw), math.sin(yaw); x, y = axis; R = ((ca + x * x * (1 - ca), x * y * (1 - ca), y * sa), (x * y * (1 - ca), ca + y * y * (1 - ca), -x * sa), (-y * sa, x * sa, ca)); Y = ((cy, -sy, 0), (sy, cy, 0), (0, 0, 1))
    return tuple(tuple(sum(R[i][k] * Y[k][j] for k in range(3)) for j in range(3)) for i in range(3))
def times(M, v): return tuple(sum(m * q for m, q in zip(r, v)) for r in M)
SKIN = dict(fist='ybbnk', slab='ybbnn', big='ybnnk')
@functools.lru_cache(maxsize=9000)
def rock_(kind, seed, R, axis, a, yaw, cap):            # px round the middle, and how high the middle lies over the ground
    F, P = hull(kind, seed); M = turned(axis, a, yaw); clod_ = set(); G = [(times(M, n), d * R, m, i) for i, (n, d, m) in enumerate(F)]; px = {}; W = math.ceil(R * 1.25) + 1; tones = SKIN[kind]
    C = [(n[0], n[1] * SY - n[2] * SZ, n[1] * SZ + n[2] * SY, d, m, sum(p * q for p, q in zip(n, LIGHT)), i) for n, d, m, i in G]
    for x in range(-W, W + 1):
        for y in range(-W, W + 1):
            f = 1e9; g = 1e9; b = -1e9; top = nxt = None
            for q in C:
                if q[2] > 1e-6:
                    z = (q[3] - q[0] * x - q[1] * y) / q[2]
                    if z < f: g, nxt, f, top = f, top, z, q
                    elif z < g: g, nxt = z, q
                elif q[2] < -1e-6: b = max(b, (q[3] - q[0] * x - q[1] * y) / q[2])
                elif q[0] * x + q[1] * y > q[3]: f = -1e9
            if f < b or top is None: continue
            l = top[5]; m = top[4]; w = (x * .5 + y * .8) / R; e = soft(x + 40 + seed * 3 + top[6] * 9, y + 40, seed) - .5; k = l - w * .22 + e * .22; edge = nxt is not None and g - f < 1.15 and R > 4
            k = l - w * .3 + e * .3 - .06 if m == 'rock' else k; t = 0 if k > .86 else 1 if k > .5 else 2 if k > .05 else 3 if k > -.45 else 4
            if edge and l > nxt[5] + .1 and l > .35: t = max(0, t - 1)
            v = 'W' if edge and kind != 'fist' and l > nxt[5] + .25 and l > .6 and nxt[4] == 'rock' and noise2((x + y) // 3, top[6] + nxt[6], seed) > .4 else tones[t]      # planes, their upper edges lit white
            if m == 'cap':
                blade = noise2(x + seed, (y + x // 2) // 2, 6)
                v = 'u' if g - f < 1.3 and e < .1 else cap[1] if blade > .8 or k < .3 else 'l' if blade < .16 and k > .5 else cap[0]
            elif m == 'clod': v = 'o' if e > .3 and k > .3 else 'u' if k + e * .7 > -.05 else 'w'
            elif m == 'under': v = 'ouwk'[1 if k > .35 else 2 if k > -.6 else 3] if e < .22 else 'n'
            elif m == 'edge' and kind == 'slab' and abs(e) < .07: v = 'n'
            elif kind == 'big' and m == 'rock' and abs(soft(x * .8 + 60 + top[6] * 5, y * .8 + 60, seed + 4) - .5) < .022 and v in 'by': v = 'n'
            if m == 'clod': clod_.add((x, y))
            px[x, y] = v
    if kind != 'slab':                                  # the light lies on its upper left rim, broken
        for x, y in [q for q, v in px.items() if v in 'yb' and (q[0], q[1] - 1) not in px and q[0] < R * .35]:
            if noise2(x // 2, seed, 6) > .3: px[x, y] = 'W'
    if kind == 'big':                                   # torn sod hangs on the clod's upper rim only
        for x, y in clod_:
            d = next((i for i in range(4) if (x, y - i - 1) not in px), 9)
            if d < 1 + 2.2 * noise2(x, seed, 8): px[x, y] = cap[0] if d or x % 3 else cap[1]
        for x, y in list(clod_):
            if (x, y - 1) not in px and noise2(x, seed, 5) > .6: px[x, y - 1] = cap[0]
    h = max(1, -min(times(M, p)[2] for p in P) * R); return px, h
def roots_(kind, seed, R, axis, a, yaw):                # torn roots: out of its under side, hanging a little
    if kind == 'fist': return {}
    r = random.Random(seed + 5); M = turned(axis, a, yaw); px = {}
    for i in range(3 if kind == 'slab' else 4 if R > 7 else 2):
        g = r.uniform(0, math.tau); z = -.27 if kind == 'slab' else -.62; q = r.uniform(.5, .8); L = r.randint(3, 5) + (2 if kind == 'big' else 0) if R > 7 else 2; n = unit(math.cos(g) * .8, math.sin(g) * .8, -.6); p = [math.cos(g) * q * R, math.sin(g) * q * R, z * R]
        for j in range(L * 2): t = j / 2; w = math.sin(t * .9 + i) * .8; X, Y, Z = times(M, tuple(p[k] + n[k] * t + (w if k == i % 2 else 0) for k in range(3))); Z -= t * t * .05; px[round(X), round(Y * SY - Z * SZ)] = 'u' if j < L else 'w'
    return px
def stone3(kind, seed, R, axis, a, yaw=0, cap='gn'):
    a = round(a / math.tau * 28) % 28 * math.tau / 28; yaw = round(yaw / math.tau * 20) % 20 * math.tau / 20; R = round(R * 2) / 2; axis = (round(axis[0], 1), round(axis[1], 1)); axis = unit(*axis, 0)[:2]
    px, h = rock_(kind, seed, R, axis, a, yaw, cap); return ink({**roots_(kind, seed, R, axis, a, yaw), **px}), h * SZ
# ---- the ground: every mark closes from its rim inward
CLOSE = dict(k='w', w='u', u='u')
def mark(c, px, x, y, life=80, grow=None):              # px: {at: (tone, keep 0 rim .. 1 heart)}; grow: {at: frame it opens}
    t0 = c.t; x, y = round(x), round(y); life *= getattr(c, 'brief', 1); last = [None, None]; rim = {(a, b): turf(c, x + a, y + b) for a, b in px}; heal = lambda q, h: h * .85 + .15 * soft(q[0] + 50, q[1] * 2 + 50, 7)
    def d(sc, t):
        k = t - t0; e = max(0, (k - life * .6) / (life * .4))
        if e >= 1: return
        if grow and k < 30 or e > 0 or last[1] is None: last[1] = Cell({q: v if e <= 0 or heal(q, h) > e + .16 else CLOSE.get(v, v) if heal(q, h) > e + .07 else rim[q] for q, (v, h) in px.items() if (not grow or grow.get(q, 0) <= k) and (e <= 0 or heal(q, h) > e)})
        sc.flat(last[1], x, y)
    if not hasattr(c, 'low'): lay(c, {}, 0, 0, 1)
    c.low.append(d)
def pit(c, x, y, R, way, deep=1, life=80):              # where a stone was torn out: a dark hole, its far wall seen, broken open the way the stone went, turf torn round it
    px = {}; sd = rnd.randrange(90); W = R * 1.15; H = W * .5; ca, sa = math.cos(way), math.sin(way)
    for a in range(-round(W * 2.2), round(W * 2.2) + 1):
        for b in range(-round(H * 2.4), round(H * 2.4) + 1):
            g = math.atan2(b / H, a / W); open_ = max(0, math.cos(g - math.atan2(sa, ca))) ** 6 * .55; q = math.hypot(a / W, b / H) / (.72 + .5 * soft(20 + math.cos(g) * 6, 20 + math.sin(g) * 6, sd) + open_)
            if q > 1.28: continue
            if q > 1: v = turf(c, x + a, y + b) if soft(a, b, sd) > .32 else 'u' if b > 0 else None
            elif b < -H * .28 and q > .5: v = 'u' if q > .82 and noise2(a // 2, 3, sd) > .3 else 'w'
            elif q > .84 and b > 0: v = 'u'
            else: v = 'k' if deep > .6 else 'w' if q < .62 else 'u'
            if v: px[a, b] = (v, max(0, 1 - q / 1.28))
    mark(c, px, x, y, life)
def crater(c, l, x, y, k=1, life=60):                    # where the pound went in: a torn bowl, deep under the stone, its far wall seen; it closes from the rim like every other mark
    px = {}; sd = rnd.randrange(90); W = pick(l, 11, 14, 19) * k; H = W * .5
    for a in range(-round(W * 1.5), round(W * 1.5) + 1):
        for b in range(-round(H * 1.7), round(H * 1.7) + 1):
            g = math.atan2(b / H, a / W); q = math.hypot(a / W, b / H) / (.68 + .36 * soft(20 + math.cos(g) * 7, 20 + math.sin(g) * 7, sd) + .3 * noise2(round(math.cos(g) * 5), round(math.sin(g) * 5), sd)); v = turf(c, x + a, y + b) if 1 < q < 1.2 and soft(a, b, sd) > .3 else 'k' if q < .72 and b < H * .2 + 2 * noise2(a // 2, 4, sd) else 'u' if .8 < q <= 1 and b > 0 and noise2(a // 3, b // 2, sd) > .2 else 'w' if q <= 1 else None
            if v: px[a, b] = (v, max(0, 1 - q / 1.2))
    mark(c, px, x, y, pick(l, 56, 66, 84))
def scar(c, x, y, R, way, L=9, life=60):                # where a slab skipped: a short furrow cut into the turf, its lip thrown up ahead
    px = {}; sd = rnd.randrange(90); ca, sa = math.cos(way), math.sin(way) * .6
    for i in range(-L, L + 1):
        w = R * .42 * (1 - (i / (L + 1)) ** 2) ** .6 * (.7 + .5 * soft(i + 20, 9, sd))
        for j in range(-round(w * 2), round(w * 2) + 1):
            j /= 2; p = round(ca * i - math.sin(way) * j), round(sa * i + ca * j * .6); q = abs(j) / max(.1, w)
            v = turf(c, x + p[0], y + p[1]) if q > .8 else 'u' if i > L * .45 or j > 0 and q > .4 else 'k' if q < .3 and i > -L * .3 else 'w'
            if p not in px or q < 1 - px[p][1]: px[p] = (v, 1 - q)
    mark(c, px, x, y, life)
SPLITS = (((-6, 40, 0), (34, 21, .15), (-70, 11, .06)), ((12, 54, 0), (-34, 30, .2), (66, 19, .08), (158, 9, 0)), ((-8, 72, 0), (27, 44, .16), (-54, 27, .07), (104, 17, .03), (-141, 11, 0)))     # way against his own, how long, where on the first it leaves
def fissures(c, l, P, face, cap):                       # the loved cracks: one long one ahead of him, the others leave it at odd places, forked, bent, unequal; plates of turf stand up along them
    x0, y0 = P; px = {}; grow = {}; sd = rnd.randrange(90); plates = []; speed = pick(l, 9, 12, 14)
    def run(x, y, tx, ty, w0, w1, start, fork=0, seed=0):
        L = math.hypot(tx - x, (ty - y) / .6); n = max(2, round(L)); ang = 0; ox = oy = 0; nx, ny = -(ty - y) / .6 / L, (tx - x) / L
        for i in range(n + 1):
            k = i / n; side = (soft(i * .55 + seed * 11, seed * 5, sd) - .5) * 2; zig = ((i // 5 + seed) % 2 * 2 - 1) * 1.3; off = (side * 11 * math.sin(math.pi * min(1, k * 1.05)) + zig * min(1, k * 4)) * min(1, L / 34); X, Y = lerp(x, tx, k) + nx * off, lerp(y, ty, k) + ny * off * .6; w = lerp(w0, w1, k) * (.75 + .5 * noise2(i // 3, seed, sd)); t = start + i / speed
            for a in range(-math.ceil(w) - 1, math.ceil(w) + 2):
                for b in range(-math.ceil(w * .7) - 1, math.ceil(w * .7) + 2):
                    q = math.hypot(a / (w + .01), b / (w * .7 + .01)); p = round(X + a - x0), round(Y + b - y0)
                    v = 'k' if q <= .72 else ('u' if b > 0 else 'w') if q <= 1 else turf(c, X + a, Y + b) if q < 1.7 and noise2(p[0], p[1], sd) > .35 else None
                    if v is None: continue
                    h = 1 - min(1, q / 1.7); o = px.get(p)
                    if o is None or h > o[1]: px[p] = (v, h, .4 * h + .6 * (1 - k) * (.6 if fork == 0 else 1))
                    grow[p] = min(grow.get(p, 99), t)
            if fork and i in (round(n * .5), round(n * .78))[:pick(l, seed % 2, 1, 1 + seed % 2)] and L > 20: g = math.atan2((ty - y) / .6, tx - x) + (1 if (i + seed) % 2 else -1) * rnd.uniform(.6, 1.1); m = L * rnd.uniform(.3, .6) * (1 - k * .4); run(X, Y, X + math.cos(g) * m, Y + math.sin(g) * m * .6, w * .7, .4, t, 0, seed * 3 + i)
            if l > 1 and i in (round(n * .8), round(n * .45))[:l - 1] and L > 16 and math.hypot(X - c.me_[0], Y - c.me_[1]) > 17 and abs(X - x0) > 14 and noise2(i, seed, sd) > .3: plates.append((X, Y + 1, t + .5, rnd.uniform(4.5, 6) + l * .5, rnd.choice((-1, 1)), rnd.randrange(9)))
    a0 = {'right': 0, 'left': 180, 'up': -90, 'down': 90}[face]; far = SPLITS[l - 1][0][1]
    for i, (g, m, k) in enumerate(SPLITS[l - 1]):
        g = math.radians(a0 + (-g if face == 'left' else g)); q = math.radians(a0 + (-1 if face == 'left' else 1) * SPLITS[l - 1][0][0]); X, Y = x0 + math.cos(q) * far * k, y0 + math.sin(q) * far * k * .6; w = pick(l, 1.4, 1.9, 2.5) * (1 if i == 0 else .72 - .1 * i); run(X, Y, X + math.cos(g) * m, Y + math.sin(g) * m * .6, w, .4, far * k / speed, m > 20, i)
    W = pick(l, 12, 15, 20); mark(c, {q: (v[0], v[2]) for q, v in px.items() if v[0] in 'kwu' and v[0] != 'u' or math.hypot(q[0] / W, q[1] / W * 2) > 1}, x0, y0, pick(l, 62, 74, 96), grow); t0 = c.t
    def up(sc, t):                                       # a plate of turf heaved up on its edge, its earth below it, sinks back
        k = t - t0
        for X, Y, w, n, side, s in plates:
            j = k - w; end = 16 + s
            if j < 0 or j > end: continue
            q, h = stone3('slab', s, n, (0, 1), side * .5, s, cap); out = h * 2.1 * min(1, (j + 1) / 2) * min(1, (end - j) / 6) + (j == 2); q = {(a, b): v for (a, b), v in q.items() if b + 2 * h - out <= h * .7}
            if len(q) > 6: sc.put(Cell(q), X, Y, lift=out - h, shadow=False, z=-1)
    c.each.append(up)
def sod(cap, n=3):                                      # a torn tuft of turf with its earth and a root
    px = {}
    for a in range(-n, n + 1):
        h = 1 + (noise2(a, n, 3) > .5)
        for b in range(-1, h + 1): px[a, b] = (cap[0] if noise2(a, b, n) > .3 else cap[1]) if b < 0 or b == 0 and a % 2 else 'u' if b < h else 'w'
    px[0, 3] = 'w'; px[1, 4] = 'u'; return ink(px)
def clods(c, cap, x, y, n, way=None, power=1.6, lift=2.2, wide=100):    # what flies when turf tears: sods, clods, crumbs
    for i in range(n // 4): a = (way if way is not None else rnd.uniform(0, math.tau)) + math.radians(rnd.uniform(-.5, .5) * wide); p = power * rnd.uniform(.5, 1.2); c.pieces.append(Piece(sod(cap, 2), x + rnd.uniform(-4, 4), y + rnd.uniform(-1, 2) - 9 * getattr(c, 'bare_', 0), 2, math.cos(a) * p, math.sin(a) * p * .5, lift * rnd.uniform(.7, 1.25), g=.27, spin=rnd.choice((-.2, .16, .22)), rest=rnd.randint(6, 14)))
    c.burst('uuww', x, y, 2, max(1, round(n * .6)), power * 1.1, math.degrees(way or 0), 360 if way is None else wide * 1.5, lift=lift * .8, shape='chip', rest=8, streak=0, life=20, glow=False); getattr(c, 'bare_', 0) or c.burst(cap[0] * 2 + cap[1], x, y, 2, max(1, n // 3), power * 1.2, math.degrees(way or 0), 360 if way is None else wide * 1.5, lift=lift, shape='quill', rest=16, streak=0, life=24, glow=False)
class Lay:                                              # the grass the turning stone lays down: strands combed the way it went, in bands of unequal length
    def __init__(s, r): s.r, s.c, s.p, s.swept = r, r.c, {}, set(); lay(s.c, {}, 0, 0, 1); s.c.low.append(s.d)
    def tick(s):
        r, c = s.r, s.c; H = r.h; pts = [(H.x + a, H.y + b, z) for a, b, z in r.sub[::2]]
        for i, ((x, y, z), (x1, y1, _)) in enumerate(zip(pts, pts[1:])):
            g = math.atan2((y1 - y) / .6, x1 - x)
            for w in range(-2, 3):
                if noise2(round(x) + w * 7, round(y), c.t) < .45: continue
                a, b = x + w * 2.2 * math.cos(math.atan2(y - H.y, x - H.x)), y + w * 1.5 * math.sin(math.atan2(y - H.y, x - H.x)) + 2; n = rnd.randint(3, 6); v = turf(c, a, b); v = DARKER.get(v, v) if w == 1 else v; e = g - .35 - .06 * w; life = rnd.randint(26, 46)
                for q in range(n): s.p[round(a + math.cos(e) * q), round(b + math.sin(e) * q * .6)] = (v, c.t, life + q * 2)
        for p in c.pieces:                              # what lies in the stone's way is swept out
            if p.up < 9 and p not in s.swept and any(abs(p.x - x) < r.r + 3 and abs(p.y - y) < 7 for x, y, _ in pts[::2]): s.swept.add(p); g = math.atan2((p.y - H.y) / .6, p.x - H.x); v = rnd.uniform(1.6, 3); p.vx, p.vy, p.vu, p.down, p.lie, p.rest = math.cos(g) * v, math.sin(g) * v * .6, rnd.uniform(1, 2.2), False, 0, 8
        if c.t % 2 == 0 and pts: x, y, z = pts[-1]; g = math.atan2(y - H.y, x - H.x); c.burst(turf(c, x, y) * 3, x, y, 2, 2, 1.7, math.degrees(g), 70, lift=1.3, shape='quill', rest=10, streak=0, life=18, glow=False)
    def d(s, sc, t):
        s.p = {q: v for q, v in s.p.items() if t - v[1] < v[2]}
        if s.p: sc.flat(Cell({q: v[0] for q, v in s.p.items()}), 0, 0)
# ---- what is thrown
def thrown(r, f, vx, vy, up, spin=14, kill=True, size=1):          # a foe goes the way of what struck it, lands on its own spot, breaks there
    c = r.c
    if f.hidden: return
    f.hit(vx, vy, up, 40, spin=spin if vx >= 0 else -spin, scrap=False); f.flash = 2; cue(c, 'thrown'); f.z = 3; t0 = c.t
    if f.big: f.vx, f.vy = vx * 1.25, vy * .3; f.stunned = max(14, f.stunned); c.dust(f.x, f.y, 6, -1 if vx > 0 else 1); return
    f.way = None; f.stunned = 200; st = [None]
    def w(sc, t):
        if f.hidden: return
        f.x = min(200, max(-24, f.x)); f.y = max(14, f.y)
        if st[0] is None and t - t0 > 4 and f.lift <= 0: st[0] = t; cue(c, 'lands'); c.dust(f.x, f.y, 6, 1); c.dust(f.x, f.y, 6, -1); scar(c, f.x, f.y, 8, 0, 6, 40)
        if st[0] is not None and kill and t - st[0] == 4: gone(c, f, vx * .25)
    c.each.append(w)
def crumble(c, f, low):                                 # what lies there sinks into lumps, they roll a little apart and are gone
    q = f.cell(); f.hidden = True; f.stunned = 0
    for px, mx, my in parts(q, 9, 5): c.pieces.append(Piece(px, f.x + mx, f.y + 1 + (mx % 5) - 2, max(0, -my - low), mx * .035, rnd.uniform(-.1, .25), rnd.uniform(.2, .9), rest=15 + abs(mx) % 6))
    c.dust(f.x - 6, f.y + 1, 8, -1); c.dust(f.x + 6, f.y + 1, 8, 1); clods(c, 'uo', f.x, f.y, 6, None, 1.2, 1.2)
def topple(r, f, d):                                     # the big one: it reels, its knees go, it falls on its side, lies, and only then breaks up
    if getattr(f, 'down_', False): return
    c = r.c; f.down_ = True; f.way = None; t0 = c.t; f.stunned = 99; low = f.high - f.w * .8
    def w(sc, t):
        k = t - t0
        if f.hidden: return
        f.stunned = 99
        if k <= 9: f.lean = d * .34 * math.sin(k / 9 * math.pi * .75); f.vx = d * (1.7 if k % 5 < 3 else .4); k in (4, 8) and c.dust(f.x + d * 6, f.y + 1, 5, d)
        elif k <= 25:
            j = min(1, (k - 9) / 4); f.vx = 0; f.sq = 1 - .3 * j * j + (.05 if k in (14, 15) else 0); f.lean = lerp(.24, -.16, min(1, (k - 9) / 7)) * d + (0 if k < 19 else d * (k - 19) * .05)
            if k == 13: cue(c, 'knees'); c.jolt = max(c.jolt, 3); [c.dust(f.x + s * 7, f.y + 1, 7, s) for s in (-1, 1)]; clods(c, CAP.get(c.place, 'gn'), f.x, f.y + 1, 6, None, 1.3, 1.6)
        elif k <= 34:
            j = min(1, (k - 25) / 8) ** 2; f.turn = d * 84 * j; f.sq = lerp(.7, .9, j); f.lean = d * .14 * (1 - j); f.lift = -low * j; f.vx = d * 1.1 * (j < 1)
            if k == 33: cue(c, 'falls'); c.jolt = max(c.jolt, 6); [c.dust(f.x + s * q, f.y + 2, 9, s) for s in (-1, 1) for q in (5, 13)]; clods(c, CAP.get(c.place, 'gn'), f.x, f.y + 2, 9, None, 1.8, 2)
        elif k == 35: f.lift = -low + 1.5
        elif k == 36: f.lift = -low
        elif k == 46: f.vx = 0; crumble(c, f, low); cue(c, 'breaks')
    c.each.append(w)
def outward(r, v=2, up=2.4, kill=True):                 # the spin's own blow: away from him on that side, whichever it is
    def f_(f):
        cue(r.c, 'contact'); dx, dy = f.x - r.h.x, (f.y - r.h.y) / .6; m = math.hypot(dx, dy) or 1; dx, dy = dx / m, dy / m * .6; crack_(r.c, r.l, f.x - dx * 5, f.y + 2, f.high + f.lift, .9, 4); sheds(r.c, r.l, f.x - dx * 4, f.y + 1, f.high * .7, 6, 2.2, math.degrees(math.atan2(dy, dx)), 120, 1.4, life=18); r.freeze(1)
        thrown(r, f, dx * v, dy * v, up, kill=kill)
    return f_
PERSP = lambda c, y, y0: min(1.32, max(.74, 1 + (y - y0) * .0095))    # nearer to us is larger
CAP = dict(heath='pn', sand='ou', beach='ou', harbour='bn')      # the skin of the ground a stone carries with it
class Boulder:
    """a stone in the ground: it shows its crown while he spins, is torn out by the pound, flies turning, hits, bounces, lies or breaks
    bend: px it drifts off its line; rutted: 0 no rut .. 1 a whole one; first: how far the rounds must be before its crown shows, 9 never. way: degrees, 0 right, 90 to the viewer. hops: (share of the way, height, frames); a hop of height 0 rolls. end: lie, break, lean, stand"""
    def __init__(s, r, kind, seed, R, x, y, way, D, hops, wait=0, end='lie', rest=30, turns=1.0, yaw=0, lean=0, bend=0, rutted=0, first=.0):
        s.r, s.c, s.l, s.kind, s.seed, s.R0, s.D, s.hops, s.wait, s.end, s.rest, s.turns, s.yaw, s.lean, s.bend, s.rutted, s.first = r, r.c, r.l, kind, seed, R, D, hops, wait, end, rest, turns, yaw, lean, bend, rutted, first; s.x, s.y = s.x0, s.y0 = x, y; s.way = math.radians(way); s.dx, s.dy = math.cos(s.way), math.sin(s.way); s.y00 = r.h.y; s.solid = False
        s.cap = CAP.get(s.c.place, 'gn'); s.a = 0.0; s.spun = 0.0; s.up = 0; s.mode = 'ground'; s.show = -9.; s.want = -9.; s.k = 0; s.met = set(); s.i = 0; s.s0 = 0; s.on = True; s.trail = []; s.held = None; s.vx = s.vy = 0; s.R = R * PERSP(s.c, y, s.y00); s.track = {}; r.c.acts.append(s); lay(s.c, {}, 0, 0, 1); s.c.low.append(s.rut)
    def aim(s, way): s.way = math.radians(way); s.dx, s.dy = math.cos(s.way), math.sin(s.way)
    def swell(s, k): s.want = -9. if k < s.first else s.R * (.1 + .45 * k) * (.35 + .9 * noise2(s.seed, 5)); s.hop = 1; s.ph = rnd.uniform(0, 3)          # how far its crown looks out
    def tear(s): s.mode = 'tear'; s.k = -s.wait
    def speed(s): f, h, n = s.hops[min(s.i, len(s.hops) - 1)]; return s.D * f / n
    def tick(s):
        c = s.c
        if not s.on: return
        s.k += 1
        if s.mode == 'ground':
            s.show += (s.want - s.show) * .35 if s.want > 0 else 0
            if s.want > 0 and c.t % 7 == s.seed % 7: clods(c, s.cap, s.x, s.y, 2, None, .8, 1.3)
            return
        if s.mode == 'tear':
            if s.k == 0: cue(c, 'tears'); clods(c, s.cap, s.x0, s.y0, pick(s.l, 5, 8, 12), s.way, pick(s.l, 1.5, 1.7, 1.9), pick(s.l, 1.8, 2.4, 2.9)); pit(c, s.x0, s.y0, s.R, s.way, 1, pick(s.l, 60, 66, 84)); c.jolt = max(c.jolt, s.l + 1); [c.puff(s.x0 + rnd.uniform(-5, 5), s.y0, 2, rnd.uniform(2, 3) + s.l * .6, 'uuww', 12, vx=s.dx * .8, vu=.35, z=2) for _ in range(s.l)]
            if s.k >= 0:
                n = pick(s.l, 1, 2, 4); s.show = lerp(max(0, s.show), s.R * 2, min(1, (s.k + 1) / n)); s.a += .12
                s.strike()
                if not s.on: return
                if s.k >= n - 1: s.mode = 'fly'; s.k = 0; s.i = 0; s.s0 = 0; s.lift0 = 2
            return
        if s.mode == 'fly':
            f, h, n = s.hops[s.i]; t = min(1, s.k / n); e = t if h or s.i < len(s.hops) - 1 else 1 - (1 - t) ** 2; q = s.s0 + s.D * f * e; ox, oy = s.x, s.y; u = s.bend * (q / s.D) ** 2; s.x, s.y = s.x0 + s.dx * q - s.dy * u, s.y0 + (s.dy * q + s.dx * u) * .6; s.up = 4 * h * t * (1 - t); s.R = s.R0 * PERSP(c, s.y, s.y00)
            s.vx, s.vy = s.x - ox, s.y - oy; s.a = s.turns * math.tau * (s.done() + f * e) + (.12 if s.l > 1 else 0); s.spun += .2 * s.yaw
            s.trail.append((s.x, s.y, s.up + s.R * .7, c.t)); s.strike()
            if h == 0 or s.up < 1.2: s.press()
            if s.k % 3 == 0 and s.up > 2: c.burst('uuww', s.x, s.y, s.up, 1, .5, lift=.2, shape='chip', rest=8, streak=0, life=16, glow=False)
            if s.k >= n and s.on:
                s.s0 = q; s.i += 1; s.k = 0; s.drop(); last = s.i >= len(s.hops)
                if h: s.land(last)
                if last and s.on: s.rested()
            return
        if s.mode == 'rest':
            s.a += (s.fin - s.a) * .4
            if s.k > s.rest: s.fall_apart()
    def done(s): return sum(q[0] for q in s.hops[:s.i])
    def drop(s):
        if s.held and not s.held.hidden: f = s.held; f.lift = max(2, f.lift); f.spin = 0; thrown(s.r, f, s.dx * 3.2, s.dy * 1.6, 2.8, 16)
        s.held = None
    def rested(s): s.mode = 'rest'; s.k = 0; s.up = 0; s.fin = s.turns * math.tau * sum(q[0] for q in s.hops) + s.lean; cue(s.c, 'stands' if s.end == 'stand' else 'lies'); s.end == 'break' and s.fall_apart(); s.l == 3 and s.R0 > 7 and (setattr(s.c, 'jolt', max(s.c.jolt, 2)), s.c.dust(s.x + s.dx * s.R, s.y + 2, 6, 1 if s.dx > 0 else -1))
    def land(s, last):
        c = s.c; cue(c, pick(s.l, 'patter', 'skip', 'thud')); m = s.R / 9
        if s.l == 2: scar(c, s.x, s.y, s.R, s.way, round(s.R * .8), 46); clods(c, s.cap, s.x, s.y, 5, s.way, 1.6, 1.7, 70)
        else: pit(c, s.x, s.y, s.R * .8, s.way, .5, 70); clods(c, s.cap, s.x, s.y, pick(s.l, 2, 0, 7), s.way, 1.3, pick(s.l, 1.2, 0, 2), 120)
        c.dust(s.x, s.y + 1, round(3 + 4 * m), -1); c.dust(s.x, s.y + 1, round(3 + 4 * m), 1); c.jolt = max(c.jolt, pick(s.l, 1, 2, 4 if s.R0 > 7 else 1))
    def press(s):                                       # rolling: the turf under it is pressed and torn
        if s.l < 3: return
        g = math.atan2(s.vy / .6, s.vx); n = max(1, round(math.hypot(s.vx, s.vy)))
        for i in range(n):
            s.ran = getattr(s, 'ran', 0) + 1; e = soft(s.ran * .22 + 20, s.seed * 7, s.seed)
            if e > .28 + .55 * s.rutted: continue            # it hopped there: no rut
            X, Y = s.x - s.vx * i / n, s.y - s.vy * i / n; w = s.R * (.2 + .42 * noise2(s.ran // 3, s.seed) + .2 * e)
            for j in range(-round(w * 2), round(w * 2) + 1): j /= 2; q = abs(j) / w; p = round(X - math.sin(g) * j), round(Y + math.cos(g) * j * .6 + 1); m = soft(p[0], p[1] * 2, s.seed); q < .6 + .5 * noise2(p[0], p[1], 3) and s.track.setdefault(p, ('w' if m > .66 else 'u' if m > .47 else turf(s.c, *p), s.c.t, 1 - q))
        s.c.t % 2 == 0 and clods(s.c, s.cap, s.x - s.dx * s.R * .6, s.y, 1, s.way + math.pi, .9, 1.2)
    def rut(s, sc, t):
        s.track = {q: v for q, v in s.track.items() if t - v[1] < 26 + 34 * v[2]}
        if s.track: sc.flat(Cell({q: v[0] for q, v in s.track.items()}), 0, 0)
    def on_(s, f):                                      # what is seen to touch, touches: px of the stone that lie on the foe
        px, h = s.cell(); top = s.show if s.mode == 'tear' else 99; Y = s.y - s.up - h + (2 * h - top if s.mode == 'tear' else 0); q = f.cell().px; dx, dy = round(s.x - f.x), round(Y - f.y + f.lift)
        return sum((a + dx, b + dy) in q for a, b in px if s.mode != 'tear' or b + 2 * h - top <= h) > 5
    def strike(s):
        c = s.c
        if s.held: f = s.held; f.x, f.y, f.lift, f.turn = s.x + s.dx * 5, s.y + 1, s.up + s.R * .5, f.turn + 14; f.vx = f.vy = f.vu = 0; f.stunned = 40
        for f in list(c.foes):
            if f in s.met or f.hidden or getattr(f, 'flying', False) or getattr(f, 'down_', False): continue
            if abs(f.x - s.x) > 34 or abs(f.y - s.y) > 17 or not s.on_(f): continue
            s.met.add(f); cue(c, 'stone-hit'); v = max(2.2, math.hypot(s.vx, s.vy / .6)); crack_(c, s.l, f.x - s.dx * 4, f.y + 2, f.high + f.lift, .8 + .15 * s.l, 4); c.burst('uuww', f.x, f.y, f.high, 6, 2, math.degrees(s.way), 120, lift=1.5, shape='chip', rest=12, streak=0, life=20); s.r.freeze(1)
            if f.big:
                f.stones = getattr(f, 'stones', 0) + 1; f.flash = 2; f.hits += 1; f.stunned = 22; f.vx, f.vy = s.dx * pick(s.l, 2, 3.6, 5), s.dy * .5
                if f.stones >= getattr(f, 'bears', 3): topple(s.r, f, 1 if s.dx > 0 else -1)
                if s.l < 3: s.fall_apart(); return
                s.hops = list(s.hops[:s.i]) + [(s.hops[s.i][0] * s.k / s.hops[s.i][2], 0, s.k)]; continue
            f.flying = True
            if s.l == 2 and s.i < len(s.hops) - 1 and s.k < s.hops[s.i][2] - 1: s.held = f; f.way = None; f.flash = 2
            else: g = s.D / 20 + 1.2; thrown(s.r, f, s.dx * max(g, v * pick(s.l, .75, 1, 1.35)), s.dy * max(g, v) * .7, pick(s.l, 2.4, 3, 4), 15)      # it goes ahead of the stone, never on its face
            if s.l == 1: s.fall_apart(); return
    def cell(s, a=None): return stone3(s.kind, s.seed, s.R, (-s.dy, s.dx), s.a if a is None else a, s.spun, s.cap)
    def fall_apart(s):
        if not s.on: return
        s.drop(); s.on = False; c = s.c; cue(c, 'breaks'); px, h = s.cell(); fly = s.mode == 'fly'
        for q, mx, my in parts(Cell(px), pick(s.l, 3, 5, 10 if s.R0 > 7 else 5), s.seed): c.pieces.append(Piece(q, s.x + mx, s.y + rnd.uniform(-2, 3), max(0, h - my), mx * pick(s.l, .2, .16, .09) + s.dx * fly, rnd.uniform(-.4, .5), rnd.uniform(.6, 2) if fly or s.l < 3 else rnd.uniform(-.2, .9), spin=.12, rest=rnd.randint(6, 13)))
        c.burst('Wybn', s.x, s.y, h, pick(s.l, 4, 7, 12), 1.5, lift=1.4, shape='chip', rest=12, streak=0, life=22); c.dust(s.x, s.y, 5, 1); c.dust(s.x, s.y, 5, -1); s.l == 3 and s.R0 > 7 and [c.puff(s.x + rnd.uniform(-8, 8), s.y + 1, rnd.uniform(1, 8), rnd.uniform(3, 5), 'yubw', 16, vx=rnd.uniform(-.5, .5), vu=.15, z=2) for _ in range(4)]
    def draw(s, sc):
        if not s.on: return
        c = s.c
        if s.mode == 'ground' and s.want <= 0: return
        px, h = s.cell(); R = s.R; X, Y = s.x, s.y
        if s.mode in ('ground', 'tear'):
            if s.mode == 'tear' and s.k < 0: pass
            hop = abs(math.sin(c.t * .8 + s.ph)) * (1.2 + .5 * s.l) if s.mode == 'ground' else 0; sink = 2 * h - s.show - hop; j = (c.t % 2) if s.mode == 'ground' and s.show > R * .5 else 0
            px = {(a + j, b): v for (a, b), v in px.items() if b + sink <= h + R * .34 * math.sqrt(max(0, 1 - (a / (R * 1.1)) ** 2)) - R * .3}
            W = R * 1.2; g = {}
            for a in range(-round(W) - 2, round(W) + 3):
                for b in range(-round(W * .5) - 1, round(W * .5) + 2):
                    q = math.hypot(a / W, b / (W * .45)) + (soft(a + 30, b * 2 + 30, s.seed) - .5) * .5
                    if q < 1: g[a, b] = 'w' if q < .72 else 'w' if b < 0 else 'u'
                    elif q < 1.22: g[a, b] = s.cap[0]
            s.mode == 'ground' and s.show > 1 and sc.flat(Cell(g), X, Y)
            if px: sc.put(Cell(px), X, Y, lift=h - sink, shadow=False, z=0)
            return
        w = R * (1 - min(.4, s.up * .012)); sc.flat(Cell({(a, b): s.cap[0] if s.up > 1 else 'k' for a in range(-round(w), round(w) + 1) for b in range(-6, 7) if (a / w) ** 2 + (b / (w * .36)) ** 2 <= 1}), X, Y + 1)
        T = [q for q in s.trail if c.t - q[3] < 4]; lane = {}
        if s.mode == 'fly' and s.i == 0:
            for (x0, y0, z0, a), (x1, y1, z1, _) in zip(T, T[1:]):
                n = max(1, round(math.hypot(x1 - x0, y1 - z1 - y0 + z0)))
                for i in range(n):
                    k = 1 - (c.t - a - i / n) / 4; e = R * (.08 + .55 * k); vx, vy = x1 - x0, y1 - z1 - y0 + z0; m = math.hypot(vx, vy) or 1
                    for q in range(-math.ceil(e), math.ceil(e) + 1):
                        if abs(q) <= e and k > .2 + .8 * noise2(q, s.seed) and noise2(round(lerp(x0, x1, i / n)), round(lerp(y0 - z0, y1 - z1, i / n)) + q, s.seed) > .3: lane[round(lerp(x0, x1, i / n) - vy / m * q - X), round(lerp(y0 - z0, y1 - z1, i / n) + vx / m * q - Y)] = 'u' if q < e * .3 else 'w'
            if lane: sc.put(Cell(lane), X, Y, shadow=False, z=-1)
        j = (c.t % 2) if s.mode == 'rest' and s.end == 'stand' and s.k > s.rest - 7 else 0; dig = s.R * .16 if s.mode == 'rest' and s.l > 1 else 0
        if dig: px = {(a, b): v for (a, b), v in px.items() if b <= h - dig + R * .2 * math.sqrt(max(0, 1 - (a / R) ** 2))}
        sc.put(Cell({(a + j, b): v for (a, b), v in px.items()}), X, Y, lift=s.up + h - dig, shadow=False, z=.4)
# ---- the move
T1 = ((1, 5, 38, 3, 6, 46, ((.62, 6, 9), (.28, 3, 6), (.1, 0, 5)), 0, 'lie', 24, 1.6), (2, 4, 31, -7, -13, 58, ((.6, 11, 12), (.4, 4, 8)), 1, 'break', 0, 2), (3, 5.5, 23, 15, 49, 40, ((.7, 9, 11), (.3, 3, 6)), 3, 'lie', 30, 1.3),
      (4, 5, 2, 19, 100, 11, ((.7, 4, 6), (.3, 0, 5)), 9, 'lie', 18, .6), (5, 4, -25, 13, 151, 42, ((.6, 9, 10), (.3, 3, 6), (.1, 0, 4)), 2, 'lie', 34, 1.4), (6, 5.5, -32, 0, 184, 28, ((.7, 6, 9), (.3, 2, 6)), 6, 'break', 0, 1), (7, 3.5, -20, -13, 216, 50, ((.6, 15, 14), (.4, 4, 8)), 4, 'lie', 18, 2))
SKIP = lambda a, b, c, n: ((.44, a, n), (.31, b, n - 2), (.2, c, n - 3), (.05, 0, 4)); FLOP = ((.75, 5, 8), (.25, 0, 5))      # skips and slides; or only turns over beside its hole
T2 = {'right': ((1, 9.5, 41, 0, -12, 42, SKIP(11, 7, 3, 9), 1, 27, 2, 1, 0, 3, .0), (4, 7, 31, -14, -34, 56, SKIP(15, 8, 3, 11), 0, 22, 2, 1, 0, -5, .6), (3, 11, 22, 18, 50, 38, SKIP(12, 7, 3, 10), 5, 25, 2, 0, .35, 6, .0),
                (5, 7.5, -15, 20, 124, 11, FLOP, 11, 20, .5, 0, .1, 0, 9), (6, 10, -34, 9, 152, 40, SKIP(12, 7, 3, 9), 2, 24, 2, 0, -.4, 5, .3), (2, 8, -19, -15, 249, 38, SKIP(17, 8, 3, 12), 8, 18, 2, 1, 0, 4, .6)),
      'up': ((1, 9.5, 21, -27, -36, 46, SKIP(11, 7, 3, 9), 1, 30, 2, 1, 0, 4, .0), (4, 7, 10, -41, -62, 36, SKIP(15, 8, 3, 11), 0, 18, 2, 1, 0, 0, 9), (3, 10.5, -33, -9, 187, 34, SKIP(12, 7, 3, 10), 5, 28, 2, 0, .4, 5, .0),
             (5, 7.5, -17, 15, 118, 10, FLOP, 11, 18, .5, 0, .1, 0, 9), (6, 10, 33, 2, 21, 34, SKIP(10, 6, 3, 9), 3, 28, 2, 0, -.4, -4, .3), (2, 8, -21, -31, 232, 34, SKIP(15, 8, 3, 11), 7, 18, 2, 1, 0, 4, .6)),
      'down': ((1, 10.5, 23, 29, 28, 44, SKIP(11, 7, 3, 9), 1, 26, 2, 1, 0, 4, .0), (4, 8, -11, 33, 116, 26, SKIP(13, 7, 3, 10), 0, 18, 2, 1, 0, 0, 9), (3, 9.5, 32, 2, -11, 40, SKIP(12, 7, 3, 10), 5, 26, 2, 0, .4, -5, .0),
               (5, 7, 18, -13, -58, 10, FLOP, 11, 18, .5, 0, .1, 0, 9), (6, 9, -35, -2, 176, 38, SKIP(12, 7, 3, 9), 3, 26, 2, 0, -.4, 4, .3), (2, 9, -26, 16, 143, 48, SKIP(15, 8, 3, 11), 6, 18, 2, 1, 0, 4, .6))}
T3 = ((1, 11.5, 31, 20, 37, 36, ((.34, 9, 9), (.18, 3, 5), (.48, 0, 15)), 2, 29, .87, 0, 6, .9, .0), (3, 9, 45, -3, -6, 32, ((.4, 11, 10), (.2, 3, 5), (.4, 0, 13)), 0, 33, 1.1, 0, -5, .35, .6), (6, 10.5, -36, 3, 172, 26, ((.36, 10, 10), (.18, 3, 5), (.46, 0, 16)), 8, 25, 1.1, 0, -6, .55, .0),
      (5, 7, -9, -20, 262, 24, ((.6, 15, 14), (.25, 4, 6), (.15, 0, 6)), 5, 3, 1.1, 0, 0, 0, .6), (4, 8.5, -13, 21, 118, 9, ((1, 0, 13),), 15, 24, .2, 0, 0, 0, .3), (2, 5, 38, -14, -27, 50, ((.55, 21, 15), (.25, 5, 7), (.2, 0, 6)), 3, 16, 2.1, 0, 0, 0, 9))
def field_(r):                                          # what lies in the ground there: two close together, a wide gap, one that only tips out of its hole. from the middle between him and the blow
    l, f = r.l, r.f; look = r.face in ('up', 'down'); cx, cy = r.h.x + (0 if look else 10 * f), r.h.y; way = lambda w: w if f > 0 else 180 - w
    if l == 1: return [Boulder(r, 'fist', q[0], q[1], cx + q[2] * f, cy + q[3], way(q[4]), *q[5:], first=(.0, .6, .0, .6, .4, 9, .6)[i]) for i, q in enumerate(T1)]
    if l == 2: return [Boulder(r, 'slab', q[0], q[1], cx + q[2] * f, cy + q[3], way(q[4]), q[5], q[6], q[7], 'lie', *q[8:12], bend=q[12] * f, first=q[13]) for q in T2[r.face if look else 'right']]
    return [Boulder(r, 'big', q[0], q[1], cx + q[2] * f, cy + q[3], way(q[4]), q[5], q[6], q[7], 'stand', q[8], q[9], 0, q[10], q[11] * f, q[12], q[13]) for q in T3]
WIDE = ((26, 33), (26, 31, 36), (26, 30, 34, 38))       # how far out the stone goes, round by round
def held(r, stages=None, ink_=False, tail=12, hold=9, short=0, ways={}, say=None):          # set b's spin as it was shown, then the pound
    c, l = r.c, r.l; n = stages or l; p = B.PACE[l - 1]; W = WIDE[l - 1]; keys.press('heavy', l); c.bare_ = l == 3; F = field_(r); [setattr(q, 'rest', max(3, q.rest - short)) for q in F]; [F[i].aim(w) for i, w in ways.items()]; grass = Lay(r); hit = outward(r, 2.3, 2.6)
    def each(i): return lambda q: (grass.tick(), setattr(r.h, 'lean', r.h.lean * (1.1 + .22 * i)))
    def swell(k): [q.swell(k) for q in F]; hops(r, [q for q in F if q.want > 0], k)
    yield from B.lead(r)
    for i in range(n):
        B.pass_(r, .9 + .2 * i); swell((i + 1) / (n + 1)); yield from B.orbit(r, 1, p[1] + 5 * i, p[1] + 6 + 5 * i, W[i], r.r + 2 + 5 * i, cut=hit, wide=.66 + .08 * i, each=each(i)); keys.stage(i + 1); cue(c, 'stage'); c.dust(r.h.x, r.h.y + 2, 6, 1); c.dust(r.h.x, r.h.y + 2, 6, -1)
    B.pass_(r, 1.4); swell(1); yield from B.orbit(r, 1, p[2], p[3], W[-1], r.r + 11, cut=hit, wide=.85, each=each(n)); keys.let('heavy'); yield from B.over(r)
    def on():
        x, y = r.at(); c.me_ = (r.h.x, r.h.y); c.flash = 2 * ink_; keep, B.bowl = B.bowl, crater; B.slam(r, 1.15, ring=False, stop=pick(l, 1, 2, 3)); B.bowl = keep; c.jolt = pick(l, 5, 7, 9); fissures(c, l, (x, y), r.face, F[0].cap); say and keys.say(say); [q.tear() for q in F]; cue(c, 'pound')
        [thrown(r, f, (f.x - r.h.x) / 14, (f.y - y) / 12, 3.4) for f in c.foes if not f.hidden and not f.big and not getattr(f, 'flying', 0) and abs(f.x - x) < r.r + f.w * .7 and abs(f.y - y) < 11]
    yield from B.fall(r, 36 if r.face == 'up' else 28, 6, on, cut=lambda f: f.big and thrown(r, f, 2.4 * r.f, 0, 0), strike=3, hold=hold); yield from r.move('boulderhead_slam', 3, tail)
def hops(r, F, k):                                      # the small stones round the holes jump as he comes past
    c = r.c
    for q in F:
        for _ in range(1 if noise2(q.seed, round(k * 9), 4) > .35 else 0):
            g = rnd.uniform(0, math.tau); x, y = q.x + math.cos(g) * (q.R + 4), q.y + math.sin(g) * (q.R * .5 + 3)
            if abs(x - r.h.x) < 9 and -22 < y - r.h.y < 3: continue
            c.pieces.append(Piece(stone3('fist', rnd.randrange(8), rnd.choice((1.5, 2, 2.5)), (1, 0), rnd.uniform(0, 6))[0], x, y, 0, rnd.uniform(-.3, .3), rnd.uniform(-.1, .1), 1.2 + 1.3 * k, g=.28, spin=.1, rest=12, bounce=.6, wait=rnd.randrange(7)))
# ---- scenes
def march(r, f, dx, dy, n, arc=0):                      # a foe walks to its spot beside where he stands now and is there in n frames, never waiting on the way; arc: px it swings out
    c = r.c; X, Y = r.h.x + dx, r.h.y + dy; S = (f.x, f.y); t0 = c.t; f.hidden = False; f.way = lambda: None; f.path = me = object(); L = math.hypot(X - S[0], Y - S[1]) or 1
    def w(sc, t):
        if f.hidden or f.stunned > 0 or f.way is None or f.path is not me: return
        k = min(1, (t - t0) / n); a = arc * math.sin(math.pi * k); x, y = lerp(S[0], X, k) - (Y - S[1]) / L * a, lerp(S[1], Y, k) + (X - S[0]) / L * a * .6
        if abs(x - f.x) > .2: f.dir = 'right' if x > f.x else 'left'
        f.x, f.y = x, y; f.steps += 1
        if k >= 1: f.way = None; f.dir = 'right' if f.x < r.h.x else 'left'
    c.each.append(w)
def swept(c, n):                                         # what the crush broke lies flat a moment and is gone before the next thing begins; later every thud makes the rubble hop, so it has its time and no more
    t0 = c.t
    def w(sc, t):
        for p in c.pieces:
            if t - t0 < n: p.rest = min(p.rest, 7); p.hush = 1
            if p.t - p.wait > (17 if getattr(p, 'hush', 0) else 22) and not getattr(p, 'over_', 0): p.over_ = 1; p.down = True; p.up = 0; p.lie = max(p.lie, p.rest - 7)
        for b in c.bits:
            if t - t0 < n: b.rest = min(getattr(b, 'rest', 0) or 0, 4)
    c.each.append(w)
def held_heavy(level):
    c = Field2(); X = 72; r = B.Rig(c, X, 56, level); A = Mob(c, X + 42, 56, 'crab'); A.way = lambda: (r.h.x + 32, 57); A.speed = .5; S = pick(level, ((26, 2, 'imp', 30, 2),), ((26, 2, 'imp', 30, 2), (178, 60, 'crab', 34, 1)), ((26, 2, 'imp', 30, 2), (178, 60, 'crab', 36, 1)))
    N = pick(level, (('skeleton', 192, 70, 70, 3, 9), ('wolf', -12, 84, -48, 13, 6), ('crab', 160, 112, 48, 31, -8)), (('skeleton', 206, 70, 79, -3, 12), ('wolf', -26, 92, -56, 18, 8), ('crab', 170, 120, 56, 39, -10)), (('skeleton', 208, 74, 78, 0, 14), ('wolf', -30, 38, -60, 4, 16), ('crab', 182, 116, 76, 35, -12), ('imp', 40, -16, -1, -33, 8)))
    T = pick(level, 36, 54, 65)
    def go():
        keys.say('TAPPED: THE CRUSH'); yield from r.stand(8); keys.tap('heavy'); swept(c, pick(level, 46, 52, 56)); yield from B.a_tap(r); keys.say(pick(level, 'HELD: ROUND, THEN DOWN', 'HELD: TWO ROUNDS, WIDER', 'HELD: THREE ROUNDS, EACH WIDER')); near_ = [Mob(c, r.h.x + s * 60, 58, k, dir=d) for s, k, d in ((-1, 'imp', 'right'), (1, 'crab', 'left'))[:pick(level, 1, 2, 2)]]
        for f, s, w in zip(near_, (-1, 1), pick(level, (24, 34), (30, 40), (35, 43))): march(r, f, s * 28, -13 if s < 0 else 7, w)
        G = [Mob(c, x, y, k, dir='right' if x < 88 else 'left') for k, x, y, *_ in N]; [march(r, f, dx, dy, T, arc) for f, (_, _, _, dx, dy, arc) in zip(G, N)]
        yield from r.home(8); [gone(c, f) for f in (A,) if not f.hidden]; yield from r.stand(pick(level, 6, 10, 13)); yield from held(r, say=pick(level, 'FIST STONES FLY TO ALL SIDES', 'SLABS SKIP TWICE OVER THE GRASS', 'BOULDERS ROLL, STAND, FALL APART')); yield from r.home(9); yield from r.stand(pick(level, 44, 58, 67))
    return B.reel(c, go(), 210)
def held_big(level):
    c = Field2(ground='heath'); r = B.Rig(c, 58, 56, level); a = Mob(c, 128, 58, 'ogre'); a.speed = 1.3; a.bears = 2; a.way = lambda: (r.h.x + 33, 58)
    def go():
        keys.say('THE CRUSH: ITS KNEES GIVE'); yield from r.stand(10); keys.tap('heavy'); swept(c, 50); yield from B.a_tap(r); yield from r.home(8); keys.say('EVERY ROUND PUSHES IT'); again = lambda n: (setattr(a, 'stunned', 0), march(r, a, 34, 8, n)); again(16); [later(c, q, lambda: again(7)) for q in (8, 24, 32)]; yield from r.stand(8)
        yield from held(r, ways={2: 12}, say='THE SLABS BREAK IT DOWN'); yield from r.home(9); yield from r.stand(58)
    return B.reel(c, go(), 210)
def held_updown(level):
    c = Field2(); c.brief = .7; swept(c, 0); r = B.Rig(c, 84, 76, level, dir='up'); a = Mob(c, 44, -14, 'crab', dir='right'); a2 = Mob(c, 176, 20, 'imp')
    def go():
        keys.say('LOOKING UP'); march(r, a, 0, -40, 50, 6); march(r, a2, 44, -37, 48, 8); yield from r.stand(4); yield from held(r, 2, tail=3, hold=6, short=20, say='THE SLABS FLY, SMALLER AWAY FROM US'); yield from r.home(5)
        yield from r.stand(8); keys.say('LOOKING DOWN'); yield from r.go(dy=-34, run=True); r.face = r.h.dir = 'down'; keys.stick(0, 1); d, e = Mob(c, 40, 116, 'crab', dir='right'), Mob(c, 186, 88, 'skeleton'); march(r, d, 0, 37, 42); march(r, e, 49, 40, 48, 8); yield from r.stand(4); keys.stick(); yield from r.stand(3)
        yield from held(r, 2, tail=6, hold=7, short=16, say='THE SLABS FLY, LARGER TOWARD US'); yield from r.home(7); yield from r.stand(46)
    return B.reel(c, go(), 210)
def held_fight(level):
    c = Field2(ground='wheat'); r = B.Rig(c, 62, 58, level); W = [Mob(c, 104, 58, 'crab'), Mob(c, 136, 62, 'wolf')]; W[0].way = lambda: (r.h.x + 30, 58); W[1].way = lambda: (r.h.x + 62, 60)
    def go():
        swept(c, 96); keys.say('A STONE JUMPS UP, THE NEXT SENDS IT'); yield from r.stand(4)
        for f in (B.a1, B.a2): keys.tap('light'); yield from f(r)
        g = Mob(c, 172, 64, 'crab'); march(r, g, 30, 1, 20); keys.say('THE CRUSH'); keys.tap('heavy'); yield from B.a_tap(r); yield from r.home(5); big = Mob(c, 188, 60, 'ogre'); big.bears = 1; march(r, big, 52, 4, 48); I = Mob(c, -8, 52, 'imp', dir='right'); march(r, I, -12, -8, 26)
        N = [Mob(c, x, y, k, dir=d) for k, x, y, d in (('skeleton', -12, 66, 'right'), ('wolf', 150, 112, 'left'), ('crab', 60, -6, 'left'))]; [march(r, f, dx, dy, 62) for f, (dx, dy) in zip(N, ((-34, 5), (68, 31), (4, -34)))]
        yield from r.roll_(18, 9); keys.say('HELD: EACH ROUND WIDER'); yield from held(r, ink_=True, tail=8, short=8, say='THE FIELD FLIES TO ALL SIDES'); yield from r.home(9); yield from r.stand(64)
    return B.reel(c, go(), 230)
SCENES = dict(held_heavy=held_heavy, held_big=held_big, held_updown=held_updown, held_fight=held_fight)
LEVELS = dict(held_big=(2,), held_updown=(2,), held_fight=(3,))
