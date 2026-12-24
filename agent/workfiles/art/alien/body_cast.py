import math
# body_cast.py: who holds the Shard, three looks: casta (a crescent head on one tail, his old shell split behind him), castb (one hole for a face, one more inside
# him who climbs out of his back), castc (cast in two halves that never shut right). parts/<name><level>_<facing>.txt, drawn eight times: part@i replaces part in beat i
import functools, os
import alien, scene, body
KINDS = ('casta', 'castb', 'castc')
alien.ROLE.update(cast='hang', climb='trunk', climbf='trunk', risen='trunk', other='head', half='head', seam='head', inner='head', mane='hang')
alien.TONES.update({(k, l): dict(arm='ouw', leg='ouw' if k != 'castb' else 'uuw', limb='sou', tip='s', skin='sou') for k in KINDS for l in (1, 2, 3)})
@functools.lru_cache(maxsize=None)
def drawn(kind, level, f):
    p = f'{alien.MINE}/parts/{kind}{level}_{f}.txt'; return alien.loose(p) if os.path.exists(p) else None
BEAT = [0]; _picked, _cell, _live = alien.picked, alien.cell, scene.Alien.live
def picked(kind, level, f):
    if kind not in KINDS: return _picked(kind, level, f)
    q = drawn(kind, level, f)
    if q is None: return None
    P, B, L = q; return {n: P.get(f'{n}@{BEAT[0]}', p) for n, p in P.items() if '@' not in n}, B, L
def cell(kind, level, f, p, *a, **k):
    if kind in KINDS: BEAT[0] = p.i % 8
    return _cell(kind, level, f, p, *a, **k)
def live(s):
    p = _live(s)
    if s.kind in KINDS and s.calm: p.i = s.c.t // 8       # slower than the others: 64 frames go round
    return p
alien.picked, alien.cell, scene.Alien.live = picked, cell, live
for k in KINDS: scene.REST[k] = scene.P(); scene.GAIT.setdefault(k, scene.GAIT['grey']); scene.LEAP.setdefault(k, scene.LEAP['grey'])      # shortcut: the grey one's walk and leap until step 2 picks a look
# ---- casta, the serpent: his body is one tube along a way in space, px (x, depth to the eye, height), from the neck to the tip of his tail. What he does only bends the way.
from scene import P, Key, EASE, lerp, Cell, ink, tentacle
CAM = (0, .7071, .7071); LIGHT = (-.62, .28, .73); PITCH = 4.0; LC = 17.0; STEP = .5
dot = lambda a, b: a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
cross = lambda a, b: (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def unit(a): m = math.sqrt(dot(a, a)); return (a[0] / m, a[1] / m, a[2] / m) if m > 1e-6 else (0, 0, 1)
def even(pts, step=STEP):                           # (x, y on the view, depth) smoothly joined, a place every half px of its length
    P3 = [(x, g, g - y) for x, y, g in pts]; Q = [P3[0], *P3, P3[-1]]; raw = []
    for a, b, c, d in zip(Q, Q[1:], Q[2:], Q[3:]):
        for i in range(24): t = i / 24; raw.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1, 2)))
    return spaced([*raw, P3[-1]], step)
def spaced(raw, step=STEP):
    out = [raw[0]]; left = step
    for a, b in zip(raw, raw[1:]):
        m = math.dist(a, b); at = 0
        while m - at >= left: at += left; k = at / m; out.append(tuple(lerp(p, q, k) for p, q in zip(a, b))); left = step
        left -= m - at
    return out
# x, y on the view, depth. He stands on a loop of himself, the tail comes out to one side; at level 3 it is long, stands up behind him and ends in a hand
REST = dict(right=((2.5, -19.5, 0), (.4, -15.5, 0), (-.6, -11.5, 0), (.8, -7.5, 0), (3.4, -4.2, 1), (1, -2, 1.6), (-3.5, -1.8, 1), (-8, -1.8, 0)),
            down=((0, -18, -3), (0, -14, -3), (0, -10, -3), (-.6, -6.8, -2.6), (-5, -4.8, -2), (-6.6, -3, 0), (-1.5, -1.9, 1), (4.5, -2, 0)))
TIP = dict(right={1: ((-12.4, -1.7, 0), (-16.4, -2.8, 0), (-18.6, -5.6, 0)), 3: ((-13, -1.8, -1), (-18.5, -2.4, -2), (-22.6, -5, -2), (-24, -8.6, -2), (-24.4, -12, -2))},
           down={1: ((9.5, -2.8, -1), (12, -5, -1), (11.8, -8, -1)), 3: ((10, -2, -1), (16, -2.2, -2), (20.6, -4.6, -2), (23, -8, -2), (23.6, -11.6, -2))})
@functools.lru_cache(maxsize=None)
def rest(level, f, i=0):
    b = math.sin(i * math.tau / 8); q = 'right' if f == 'right' else 'down'; d = 1 if i in (4, 5, 6, 7) else 0
    A = [(x, y + d * (y < -12), g) for x, y, g in REST[q]]; T = [(x + (1.3 if level > 2 else .9) * b * (j + 1) / 2 * (.6 if level > 2 else 1), y + .5 * b, g) for j, (x, y, g) in enumerate(TIP[q][3 if level > 2 else 1])]
    W = even(A + T); return [(-x, g, h) for x, g, h in W] if f == 'up' else W
def girth(a, L, level):                             # thick at the waist, a whip at the end
    k = a / L; return lerp(5.6, 7.6, a / 9) if a < 9 else lerp(7.6, 5.6, (a - 9) / 13) if a < 22 else lerp(5.6, 1.6 if level < 3 else 2.6, ((a - 22) / max(1, L - 22)) ** .8)
def tube(W, level, facing, heat=0.0, wide=1.0):
    """px of him along the way: plates on his back, dark scutes with hot seams on his belly, lit from the upper left, an ink line where he lies over himself"""
    n = len(W); L = (n - 1) * STEP; F = dict(right=(1, 0, 0), down=(0, 1, 0), up=(0, -1, 0))[facing]; S = []; B = F
    for i in range(n):
        a, b = W[max(0, i - 3)], W[min(n - 1, i + 3)]; T = unit(tuple(q - p for p, q in zip(a, b))); k = dot(B, T); B = unit(tuple(p - k * q for p, q in zip(B, T)))
        N = cross(T, CAM); N = unit(N) if dot(N, N) > .02 else (1, 0, 0); C = cross(N, T); C = C if dot(C, CAM) > 0 else tuple(-q for q in C); S.append((W[i][1] + W[i][2], i, N, C, B))
    px, own = {}, {}
    for _, i, N, C, B in sorted(S):
        a = i * STEP; w = girth(a, L, level) * wide / 2; x, g, h = W[i]; cx, cy = x, g - h; ux, uy = N[0], N[1] - N[2]; m = math.hypot(ux, uy) or 1; ux, uy = ux / m, uy / m
        for e in (-w - .8, w + .8):
            q = math.floor(cx + ux * e + .5), math.floor(cy + uy * e + .5)
            if q in own and abs(own[q] - a) > w * 2 + 3: px[q] = 'k'; own[q] = a
        v = -w
        while v <= w:
            t = v / w; c = math.sqrt(max(0, 1 - t * t)); d = tuple(p * t + r * c for p, r in zip(N, C)); s = dot(d, LIGHT); q = math.floor(cx + ux * v + .5), math.floor(cy + uy * v + .5); seam = a % PITCH < 1 and a > 1; belly = dot(d, B) > (.74 if facing == 'down' else .34) and a < (13 if facing == 'down' else 20)
            px[q] = ('r' if abs((a / 24 + heat) % 1 - .5) < .09 else 'k' if facing != 'down' else 'w') if belly and seam else ('w' if facing != 'down' else 'o' if t * (ux if abs(ux) > .5 else 1) < -.25 else 'u') if belly else 'w' if seam and L - a > 7 else 'o' if s > .58 else 'u' if s > -.12 else 'w'; own[q] = a; v += .4
    for x, y in {(x + i, y + j) for x, y in px for i, j in alien.N4} - set(px):
        N = [px[q] for q in ((x - 1, y), (x, y - 1), (x + 1, y), (x, y + 1)) if q in px]
        if len(N) > 2: px[x, y] = N[0]
    return px
def grasp(W, i, open_=1.0):                         # the hand at the end of his tail: a palm and three long fingers that shut and open
    a, b = W[-8], W[-1]; x, y = b[0], b[1] - b[2]; dx, dy = x - a[0], y - (a[1] - a[2]); m = math.hypot(dx, dy) or 1; dx, dy = dx / m, dy / m; nx, ny = -dy, dx; out = {}
    at = lambda u, v: (x + dx * u + nx * v, y + dy * u + ny * v)
    out.update(tentacle([at(-1, 0), at(1, 0), at(3, 0)], 3, 4.6, 'ouw', edge=False))
    for j, v in enumerate((-2, 0, 2)): o = open_ * (1 if (i + j * 3) % 8 > 2 else .55); out.update(tentacle([at(2.6, v * .8), at(5, v * (1 + .9 * o)), at(7.4 + (j == 1), v * (.6 + 1.1 * o))], 1.6, 1, 'ou', 's', edge=False))
    return out
SHOULDERS = dict(right=((2.5, -15.5), (4.5, -16)), down=((-3.5, -14), (3.5, -14)), up=((3.5, -14), (-3.5, -14)))
HANDS = dict(right=((11, -12), (9, -13)), down=((-11, -7), (10, -7)), up=((10, -7), (-11, -7)))        # where they are when nobody poses them
def bent(p, f): return ((p.lean * 13 if f == 'right' else 0) + p.head[0], p.sink + p.head[1])      # how far his neck is off its place
_arm = alien.arm
def arm(kind, level, f, hand, which, p):
    """flat plates for palms, a thumb below: the metal lies on them"""
    if kind != 'casta': return _arm(kind, level, f, hand, which, p)
    dx, dy = bent(p, f); s = SHOULDERS[f][which]; s = (s[0] + dx * .8, s[1] + dy * .8); h = alien.reach(s, hand, 17); far = which and f == 'right'; T = 'uww' if far else 'ouw' if f == 'right' else 'uuw'
    m = max(10, math.dist(s, h) * 1.05); e = alien.joint(s, h, m * .46, m * .54, p.elbow if f == 'right' else (1 if (which == 0) == (f == 'down') else -1)); px = tentacle([s, tuple(lerp(a, b, .6) for a, b in zip(s, e)), e, tuple(lerp(a, b, .4) for a, b in zip(e, h)), h], 3.6 if f == 'right' else 3, 2.4 if f == 'right' else 2, T, edge=False)
    m = math.dist(e, h) or 1; ux, uy = (h[0] - e[0]) / m, (h[1] - e[1]) / m
    if f == 'right':                                # seen from its edge: an upright plate
        nx, ny = (uy, -ux) if ux >= 0 else (-uy, ux)
        for r in range(-5, 10): v = r / 2; px[math.floor(h[0] + ux * (1.4 - abs(v - 1) * .12) + nx * v + .5), math.floor(h[1] + uy * 1.4 + ny * v + .5)] = 'o' if far else 's'; px[math.floor(h[0] + ux * .4 + nx * v * .8 + .5), math.floor(h[1] + uy * .4 + ny * v * .8 + .5)] = 'u' if far else 'o'
    else:                                           # turned to the eye: a broad plate, two slits for fingers
        g = 1 if h[0] > s[0] else -1; X, Y = round(h[0]), round(h[1]); rows = ('.sss.', 'sssso', 'ssoso', 'soouu') if f == 'down' else ('.ooo.', 'ouuuo', 'ououw', 'uuww.')
        for j, r in enumerate(rows):
            for i, c in enumerate(r):
                if c != '.': px[X + (i - 2) * (1 if g < 0 else 1), Y + j - 1] = c
        px[X - g * 3, Y] = 's' if f == 'down' else 'u'; px[X - g * 3, Y - 1] = 's' if f == 'down' else 'u'
    return ink(px), (math.floor(h[0] + .5), math.floor(h[1] + .5))
alien.arm = arm
# ---- his way: he takes no step. The upright part glides dead level, and the tail writes a wave into the grass that stays where it lies: he runs along it. Running he sinks and stretches out over it.
HEAD_SIDE = ((7, 0), (6, -4), (2, -7), (-5, -7.6), (-13, -5.4), (-21, -1), (-12, -2), (-5, -1.4), (0, 1.6), (5, 2))
HEAD_TOP = ((5, 0), (4, 5), (0, 10), (-6, 14.5), (-11, 17), (-8, 10), (-4, 5), (-5, 0), (-4, -5), (-8, -10), (-11, -17), (-6, -14.5), (0, -10), (4, -5))
def filled(pts):
    out = set(); n = len(pts)
    for y in range(math.floor(min(q[1] for q in pts)), math.ceil(max(q[1] for q in pts)) + 1):
        for x in range(math.floor(min(q[0] for q in pts)), math.ceil(max(q[0] for q in pts)) + 1):
            odd = False
            for (a, b), (c, d) in zip(pts, pts[1:] + pts[:1]):
                if (b > y) != (d > y) and x < (c - a) * (y - b) / (d - b) + a: odd = not odd
            if odd: out.add((x, y))
    return out
def planes(m, T, lit=2, dark=2): return {(x, y): T[0] if (x - 1, y - lit) not in m else T[2] if (x + 1, y + dark) not in m else T[1] for x, y in m}
def round_(pts): return [(q[0], q[1]) for q in alien.curve(list(pts) + [pts[0]], 4)][:-1]
class Way:
    """where he pours: a way over the land, px (x, y of the land, height); at: px of it his neck has reached"""
    def __init__(s, pts, at, v): s.pts, s.at, s.v = pts, at, v
    def body(s, L): i = max(0, min(len(s.pts) - 1, round(s.at / STEP))); return [s.pts[max(0, i - j)] for j in range(L)]
def seen(s, pts): return [((x - s.x) * s.f, y - s.y, h - s.lift - s.hover) for x, y, h in pts]      # land -> his frame
def neck(W, W0): return W[0][0] - W0[0][0], (W[0][1] - W[0][2]) - (W0[0][1] - W0[0][2])
def way_now(s, p, f, level, i):                     # his body as it lies: at rest, bent by the pose, or along what he went
    W0 = rest(level, f, i); dx, dy = bent(p, f); u = s.slide if s else 0; W = W0
    if abs(dx) + abs(dy) > .01: W = [(x + dx * max(0, 1 - j * STEP / LC) ** 1.15, g, h - dy * max(0, 1 - j * STEP / LC) ** 1.15) for j, (x, g, h) in enumerate(W0)]
    if u > .02 and s.trail:
        n = len(W0); c = round((LC - 4) / STEP); base = W[c]; end = s.trail[-1][2]; T = []; j = len(s.trail) - 1; amp = (3 if f == 'right' else 5.4) * (1.25 if s.fast else 1); long = 24 if s.fast else 18
        for m in range(n - c):
            D = end - 2 - m * STEP
            while j > 1 and s.trail[j - 1][2] > D: j -= 1
            a, b = s.trail[j - 1], s.trail[j]; q = (D - a[2]) / max(.01, b[2] - a[2]); X, Y = lerp(a[0], b[0], q), lerp(a[1], b[1], q); vx, vy = b[0] - a[0], b[1] - a[1]; v = math.hypot(vx, vy) or 1; o = amp * min(1, m * STEP / 9) * math.sin(D * math.tau / long); lift = max(0, (m - (n - c) * .55) * STEP * .85) if level > 2 and not s.fast else 0
            T.append(((X - s.x - vy / v * o) * s.f, Y - s.y + vx / v * o - 1, 2.4 + lift))
        k = min(12, len(T)); T = [tuple(lerp(b, t, EASE['both'](min(1, m / k))) for b, t in zip((base[0], base[1], max(2.4, base[2] - m * .5)), t)) for m, t in enumerate(T)]
        W = [w if j < c else tuple(lerp(a, b, u) for a, b in zip(w, T[j - c])) for j, w in enumerate(W)]
    return W
def turned(px, tilt): return {(x + 1, y - 17): c for (x, y), c in scene.rot(Cell({(x - 1, y + 17): c for (x, y), c in px.items()}), tilt).px.items()} if tilt else px
def serpent(level, f, p, held=None, off=None, under=None, over=None):
    s = NOWHO[0]; i = p.i % 8; out = dict(under or {}); W0 = rest(level, f, 0)
    if s and s.flow: out.update(poured(s, level, f)); out.update(over or {}); return Cell(ink(out), True)
    W = way_now(s, p, f, level, i); still = W is rest(level, f, i); P_, B, L = picked('casta', level, f); dx, dy = neck(W, rest(level, f, i)); lay = []
    for n, q in P_.items():
        role = alien.ROLE[n]
        if n in p.hide or role == 'near' and p.near is not None or role == 'far' and p.far is not None: continue
        if n == 'body':
            if still: px = alien.piece(q, L, i)
            else: px = tube(W, level, f, s.c.t / 48 if s else 0); px = {**ink(px), **ink(grasp(W, i))} if level > 2 and 'claw' not in p.hide else ink(px) if f == 'up' else px
        else:
            px = alien.moved(alien.piece(q, L, i), dx, dy)
            if n == 'head': px = turned(alien.moved(px, p.lean * 1.5, 0), p.tilt)
            if n == 'cast':
                h = p.hang.get('cast', p.hang.get('all')) or {}; t, d = h.get('turn', 0) - h.get('drag', 0) * 1.6 * (f == 'right'), max(-8, min(8, h.get('drag', 0) * .5)) * (f != 'right')
                if f == 'right' and (t or d): px = alien.warp(px, (round(-3 + dx), round(-17 + dy)), t, h.get('far', 1), 0, 0, d)
                elif t or d:
                    for m in (1, -1): half = {(x * m, y): c for (x, y), c in px.items() if (x + .5) * m < 0}; half = alien.warp(half, (round(-3 + dx * m), round(-17 + dy)), t - d * 2, h.get('far', 1)); lay.append((q['z'], {(x * m, y): c for (x, y), c in half.items()}))
                    continue
        lay.append((q['z'], px))
    for which, hand, thing in ((1, p.far, off), (0, p.near, held)):
        if hand is None: continue
        limb, at = arm('casta', level, f, hand, which, p); g = {**limb, **(thing(at) if thing else {})}; g.update({q: c for q, c in limb.items() if math.dist(q, at) < 2.6 and c != 'k'}); lay.append((1 if f == 'up' else (-.5 if which else 7) if f == 'right' else 7, g))
    own = {}
    for _, px in sorted(lay, key=lambda v: v[0]): own.update(px)
    out.update(ink(own)); out.update(over or {}); return Cell(out, True)
def poured(s, level, f):                            # in the leap: every part of him goes the way his hands went first
    W = seen(s, s.flow.body(len(rest(level, f)))); a, b = W[0], W[5]; T = unit(tuple(p - q for p, q in zip(a, b))); nx, ny = a[0], a[1] - a[2]; out = {}; body_ = tube(W, level, f, s.c.t / 48, .92); ahead = 5 + 9 * s.reach_; T_ = (T[0], T[1] - T[2])
    if level > 2: body_ = {**ink(body_), **ink(grasp(W, s.c.t // 2, .3))}
    if f == 'right':
        up = min(.35, math.atan2(T[2], T[0])) if T[0] > -.2 or T[2] < 0 else .35; c, v = math.cos(up), -math.sin(up); at = lambda q: (nx + q[0] * c - q[1] * v, ny + q[0] * v + q[1] * c); H = planes(filled([at(q) for q in round_(HEAD_SIDE)]), 'sou')
        for i in range(12): x, y = at((.5 + i / 2, -1.6 - (i > 7) * .5)); H[math.floor(x + .5), math.floor(y + .5)] = 'k'
        for i in range(4): x, y = at((2.5 + i / 2, -.4)); H[math.floor(x + .5), math.floor(y + .5)] = 's'
        for w in (1, 0): q = at((ahead, 3 - w * 3)); r = at((-3, 3)); l = tentacle([r, at((ahead * .5, 4 - w)), q], 3.2, 2.4, 'uww' if w else 'ouw', edge=False); l.update({(math.floor(q[0] + c * u - v * z + .5), math.floor(q[1] + v * u + c * z + .5)): 'o' if w else 's' for u in (0, .8) for z in (-1.6, -.8, 0, .8, 1.6)}); out.update(ink(l)) if w else body_.update(ink(l))
        if level > 1: S = 1 if level < 3 else 1.2; C = planes(filled([at(q) for q in round_([(x * S, y * S) for x, y in ((-3, -2), (-7, -9), (-15, -11), (-25, -7), (-17, -3), (-9, 0))])]), 'uww', 1, 1); [C.update({tuple(math.floor(e + .5) for e in at((-19 + j / 2, -9.6))): 'r'}) for j in range(7)] if level > 2 else None; out.update(ink(C))
    else:
        g = 1 if f == 'down' else -1; far = max(.45, abs(T_[1])); at = lambda q: (nx + q[1], ny + (q[0] * far + 1) * g); H = planes(filled([at(q) for q in round_(HEAD_TOP)]), 'sou')
        if f == 'down':
            for m in (1, -1): H.update({(math.floor(nx + m * (j + .5)), math.floor(ny + 1.5 * far - (j - 2) * .5 + e + .5)): 'k' for e in (0,) for j in range(2, 6)})
        else: H.update({(round(nx), round(ny - j)): 'w' for j in range(-3, 5)})
        for m in (1, -1): q = (nx + m * (6 - 2 * s.reach_), ny + g * ahead * far); l = tentacle([(nx + m * 3, ny - g * 2), (nx + m * 7, ny + g * ahead * .45), q], 3, 2.4, 'ouw' if m < 0 else 'uuw', edge=False); l.update({(math.floor(q[0] + i + .5), math.floor(q[1] + j + .5)): 's' for i in (-1.5, -.5, .5, 1.5) for j in (-1, 0, 1)}); out.update(ink(l))
        if level > 1:
            S = 1 if level < 3 else 1.2
            for m in (1, -1): C = planes(filled([(nx + m * y * S, ny + g * x * S * far) for x, y in ((-2, 3), (-5, 10), (-10, 12), (-16, 9), (-15, 5), (-8, 2))]), 'uww', 1, 1); C.update({(round(nx + m * (5 + j) * S), round(ny - g * (14 - j) * S * far)): 'r' for j in range(3)} if level > 2 else {}); out.update(ink(C))
    if f == 'up': return {**ink(H), **out, **ink(body_)} if T[2] > .3 else {**out, **ink(body_), **ink(H)}
    return {**out, **ink(body_), **ink(H)}
NOWHO = [None]; _castcell, _init, _tick, _acell, _hand = alien.cell, scene.Alien.__init__, scene.Alien.tick, scene.Alien.cell, scene.Alien.hand
def cell(kind, level, f, p, held=None, off=None, under=None, over=None):
    if kind != 'casta': return _castcell(kind, level, f, p, held, off, under, over)
    BEAT[0] = p.i % 8; return serpent(level, f, p, held, off, under, over)
alien.cell = cell
def init(s, *a, **k): _init(s, *a, **k); s.slide, s.trail, s.fast, s.flow, s.reach_, s.lying = 0.0, [], False, None, 0, False
def acell(s):
    if s.kind != 'casta': return _acell(s)
    was = NOWHO[0]; NOWHO[0] = s
    try: return _acell(s)
    finally: NOWHO[0] = was
def tick(s):
    x, y = s.lastx, s.lasty; _tick(s)
    if s.kind != 'casta': return
    m = math.hypot(s.x - x, s.y - y); d = dict(right=(1, 0), left=(-1, 0), down=(0, 1), up=(0, -1))[s.dir]
    if not s.trail or m > 24: s.trail = [(s.x - d[0] * 70, s.y - d[1] * 70, 0.0), (s.x, s.y, 70.0)]
    elif m > .05: s.trail.append((s.x, s.y, s.trail[-1][2] + m)); del s.trail[:-90]
    on = m > .5 and s.going > 0; s.going -= 1; s.slide = min(1, s.slide + .14) if on else max(0, s.slide - .11)
    if not s.slide: s.fast = False
def hand(s, which=0):
    p = s.live()
    if s.kind != 'casta' or (p.far if which else p.near): return _hand(s, which)
    x, y = HANDS[s.side_][which]; dx, dy = bent(p, s.side_); return round(x + dx), round(y + dy)
scene.Alien.__init__, scene.Alien.tick, scene.Alien.cell, scene.Alien.hand, scene.Alien.going = init, tick, acell, hand, 0
def gait(s, n, q, k, run):
    s.going = 3; s.fast = run; b = math.sin(q * math.tau / (24 if run else 18)); side = s.side_ == 'right'; g = -1 if s.dir == 'up' else 1
    if run: s.c.burst('ember', s.x - 12 * s.f * side, s.y - 8 * g * (not side), 1, 1, .5, 90, 60, lift=.8, life=9) if n % 5 == 0 else None
    if side: return dict(sink=(6.5 if run else 1.5) * k, lean=((.62 if run else .16)) * k, head=(.6 * b * k, 0), near=(lerp(12, 1 + b, k), lerp(-12, -5, k)) if run else None, hang=dict(cast=dict(turn=(-26 if run else -8) * k + 3 * b)))
    return dict(sink=(5 if run else 1.5) * k, head=((2.2 if run else 1.4) * b * k, 0), near=(lerp(-11, -10 + b, k) * g, lerp(-7, -4 - 3 * (g < 0), k)) if run else None, far=(lerp(10, 9 + b, k) * g, lerp(-7, -4 - 3 * (g < 0), k)) if run else None, hang=dict(cast=dict(turn=(16 if run else 5) * k + 3 * b)))
scene.GAIT['casta'] = gait
def heat(s, way, a, b, n=7):                        # the grass and the air keep his way: a torn streak that cools
    t0 = s.c.t; pts = way.pts[max(0, round(a / STEP)):max(0, round(b / STEP))]
    def d(sc, t):
        k = (t - t0) / n
        if k >= 1 or not pts: return
        sc.put(Cell({(round(x - s.x), round(y - s.y - h + j)): 'so'[k > .3] if j == 0 and k < .6 else 'u' for i, (x, y, h) in enumerate(pts) for j in (-1, 0, 1) if scene.soft(i * .5, j * 4, t0) > (.2 if j == 0 else .42) + k * .6}, True), s.x, s.y, shadow=False, z=.3)
    s.c.each.append(d)
def pour(s, d, v=(1, 0)):                           # his leap: he presses down, his hands strike out, and all of him runs after them through one arc, down along the grass and up again
    x0, y0, l, f, side = s.x, s.y, s.level, s.f, s.side_; g = v[1]; s.calm = False; s.slide = 0; hide = s.rest.hide
    for i, q in enumerate((3, 6, 7, 7)): s.p = P(sink=q, lean=-.12 * (i + 1) * (not g) / 2, head=(0, 0), near=(5 - i, -9) if not g else None, hang=dict(cast=dict(turn=5 * i)), hide=hide); yield
    s.c.dust(s.x - 4 * f, s.y, 6, f); land = lambda X, Y, W: [(X + x * f, Y + z, h) for x, z, h in W]; A = way_now(s, s.p, side, l, 0); Z = rest(l, side); foot = round((LC + (11 if not g else 4)) / STEP); e = Z[foot]; n0 = A[0]; dx, dy = x0 + d * v[0] * f, y0 + d * g
    p, q = land(x0, y0, [n0])[0], land(dx, dy, [e])[0]; top = 23; m = lambda k: tuple(lerp(a, b, k) for a, b in zip(p, q)); arc = [p, (*m(.16)[:2], top - 2), (*m(.42)[:2], top + 1), (*m(.7)[:2], top - 7), (*m(.9)[:2], 5), q]
    raw = land(x0, y0, A[::-1]) + [r for a, b, c, e_ in zip([arc[0], *arc], arc, arc[1:], [*arc[2:], arc[-1]]) for r in (tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - e_[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + e_[j]) * t ** 3) for j in (0, 1, 2)) for t in (i / 16 for i in range(16)))] + land(dx, dy, Z[foot::-1])
    pts = spaced(raw); start = (len(A) - 1) * STEP; end = (len(pts) - 1) * STEP; way = Way(pts, start, v); s.flow = way; n = 13; was = start; L = (len(Z) - 1) * STEP
    for i in range(n):
        t = (i + 1) / n; k = 1 - (1 - t) ** 1.7; way.at = lerp(start, end, k); s.reach_ = min(1, (i + 1) / 2) * (1 if t < .75 else max(0, (1 - t) * 4)); s.x, s.y = lerp(x0, dx, k), lerp(y0, dy, k); heat(s, way, was - L, way.at - L); s.shade = 9
        if i in (6, 7): s.c.dust(q[0], q[1], 5, f); body.turf_(s, 1)
        was = way.at; yield
    lie = seen(s, way.body(len(Z))); s.flow = None; s.x, s.y = dx, dy; s.trail = []; s.lying = lie; s.back = 0.0
    for i in range(6): s.back = EASE['both']((i + 1) / 6); b = math.sin(i * 1.1) * (1 - i / 6); s.p = P(sink=1.6 * b, head=(1.2 * b, 0), hang=dict(cast=dict(turn=8 * b)), hide=hide); yield
    s.lying = False; s.p = s.rest; s.calm = True
scene.LEAP['casta'] = pour
_way = way_now
def way_now(s, p, f, level, i):
    W = _way(s, p, f, level, i)
    return [tuple(lerp(a, b, s.back) for a, b in zip(q, w)) for q, w in zip(s.lying, W)] if s and s.lying else W
# a blow taken: the loop holds the ground, all above it is thrown back like a sprung blade and rings itself still
_struckc = scene.Alien.struck
def struck(s, way=-1, n=14):
    if s.kind != 'casta': yield from _struckc(s, way, n); return
    s.flash = 2; s.calm = False; x = s.x; side = s.side_ == 'right'; g = 1 if s.dir != 'up' else -1; body.bits(s.c, s.x + 5 * s.f, s.y, 14, 'souw', 6, 180 if s.f > 0 else 0)
    for i in range(n):
        w = math.exp(-i * .22); q = math.cos(i * 1.05) * w * min(1, (i + 1) / 2); s.x = x + way * s.f * 5 * (1 - (1 - (i + 1) / n) ** 2.6) * side
        s.p = P(sink=4.4 * abs(q), lean=.8 * way * q * side, head=((0 if side else 3 * math.sin(i * 1.05) * w), 0), tilt=11 * way * q * side, hang=dict(cast=dict(turn=-20 * q)), near=(lerp(11, 6, w), lerp(-12, -19, w)) if side and i < n - 3 else None, hide=s.rest.hide); yield
    s.p = s.rest; s.calm = True
scene.Alien.struck = struck
def take(s, way=-1): yield from struck(s, way, 24)
def hurl(s, way=-1):                                       # thrown: he goes as a loose chain, falls link by link into a heap, lies, and the neck draws itself up out of it
    x, y, l = s.x, s.y, s.level; body.bits(s.c, x + 6, y, 15, 'souw', 12); s.calm = False; W = rest(l, 'right'); n = len(W); A = [(x + p * s.f, y + g, h) for p, g, h in W]; heap = lambda j: (x - 40 + 11 * math.cos(j * .155) * (1 - j / n * .35), y - 1 + 4.6 * math.sin(j * .155) * (1 - j / n * .3), 2.4 + 2.2 * (j < 34))
    s.lying = seen(s, A); s.back = 0; s.limp = True
    for i in range(24):
        X = x - 40 * (1 - (1 - min(1, (i + 1) / 20)) ** 1.8); s.x = X; pts = []
        for j, a in enumerate(A): t = max(0, min(1, (i + 1 - j * .11) / 13)); u = 1 - (1 - t) ** 1.6; b = heap(j); pts.append((lerp(a[0], b[0], u), lerp(a[1], b[1], u), lerp(a[2], b[2], t ** 1.6) + 15 * math.sin(math.pi * t) * (1 - .4 * j / n)))
        s.lying = seen(s, pts); s.p = P(tilt=-16 * min(1, i / 5) * (1 if i < 14 else max(.0, 1 - (i - 14) / 6)), near=(-2, -4) if i > 3 else (4, -16), hang=dict(cast=dict(turn=14 * math.sin(i * .5)))); s.c.thud(s.x, s.y, .6) if i in (15, 19) else None; yield
    for i in range(14): s.p = P(near=(4, 0), hang=dict(cast=dict(turn=10))); yield
    low = s.lying
    for i in range(18): u = (i + 1) / 18; s.back = 0; T = rest(l, 'right', 0); s.lying = [tuple(lerp(a, b, EASE['both'](max(0, min(1, u * 1.5 - .5 * j / n)))) for a, b in zip(q, w)) for j, (q, w) in enumerate(zip(low, T))]; s.p = P(near=(lerp(4, 11, u), lerp(0, -12, u)) if u < .9 else None, hang=dict(cast=dict(turn=10 * (1 - u)))); yield
    s.lying = False; b = 0
    for i in range(7): b = math.sin(i * 1.2) * (1 - i / 7); s.p = P(sink=1.4 * b, lean=.06 * b); yield
    s.p = s.rest; s.calm = True
body.TAKE['casta'], body.HURL['casta'] = take, hurl
