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
TIP = dict(right={1: ((-12.4, -1.7, 0), (-16.4, -2.8, 0), (-18.6, -5.6, 0)), 3: ((-13, -2.2, -1), (-18, -5, -2), (-20.6, -10.6, -2), (-21.2, -17.6, -3), (-19.8, -24.4, -3), (-16, -27.2, -3), (-13.6, -25, -3))},
           down={1: ((9.5, -2, -1), (14, -2.6, -1), (17, -5.4, -1)), 3: ((9.5, -2, -1), (15, -3.4, -2), (19.4, -8.4, -3), (20.4, -16.4, -4), (18.8, -24, -4), (15, -27.2, -4), (12.8, -25, -4))})
@functools.lru_cache(maxsize=None)
def rest(level, f, i=0):
    b = math.sin(i * math.tau / 8); q = 'right' if f == 'right' else 'down'; d = 1 if i in (4, 5, 6, 7) else 0
    A = [(x, y + d * (y < -12), g) for x, y, g in REST[q]]; T = [(x + (1.0 * b * min(1, (j + 1) / 4) if level > 2 else .9 * b * (j + 1) / 2), y + (.5 if level < 3 or j < 4 else 1) * (b if level < 3 or j < 4 else math.sin((i - 1.5) * math.tau / 8)), g) for j, (x, y, g) in enumerate(TIP[q][3 if level > 2 else 1])]
    W = even(A + T); return [(-x, g, h) for x, g, h in W] if f == 'up' else W
def girth(a, L, level):                             # thick at the waist, a whip at the end
    k = a / L; return lerp(5.6, 7.6, a / 9) if a < 9 else lerp(7.6, 5.6, (a - 9) / 13) if a < 22 else lerp(5.6, 1.6 if level < 3 else 2, ((a - 22) / max(1, L - 22)) ** .8)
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
CLAW = [r.split() for r in (           # it hangs over him from the wrist, palm down: spread, slack, closing
    '...ouu... ..oouuw. .oouuuww. .ou.uu.uw ou..uu..w ou..uu..w o...u...w s...u...s .s..s..s. ....s....',
    '...ouu... ..oouuw. .oouuuww. .ou.uu.uw .ou.uu.uw ou..uu..w o...u...w s...u..s. .s..s..s. ....s....',
    '...ouu... ..oouuw. .oouuuww. .ou.uu.uw .ou.uu.w. .ou.uu.w. .o..u..w. .s..u.s.. ..s.s.s.. ....s....')]
def grasp(W, i, open_=1.0):                         # the hand at the end of his tail: a narrow palm, a thumb and three long thin fingers; each feels the air in its own time
    a, b = W[-8], W[-1]; x, y = b[0], b[1] - b[2]; dx, dy = x - a[0], y - (a[1] - a[2]); m = math.hypot(dx, dy) or 1; dx, dy = dx / m, dy / m; dx *= 1 - .8 * max(0, -dy); m = math.hypot(dx, dy) or 1; dx, dy = dx / m, dy / m; nx, ny = (-dy, dx) if x < 0 else (dy, -dx); out = {}      # the thumb towards him
    if dy > -.75 and open_ == 1:
        X, Y = math.floor(x + .5), math.floor(y + .5); g = 1 if x < 0 else -1; rows = CLAW[(0, 0, 1, 2, 2, 1, 1, 0)[i % 8]]; 
        return {(X + (j - 4) * g, Y + r): c for r, row in enumerate(rows) for j, c in enumerate(row) if c != '.'}
    at = lambda u, v: (x + dx * u + nx * v, y + dy * u + ny * v)
    out.update(tentacle([at(-1, 0), at(1, 0), at(2.6, 0)], 2.6, 3.6, 'ouw', edge=False))
    for j, (v, far, long) in enumerate(((-1.1, -.22, 9), (.2, .02, 10.5), (1.6, .45, 9), (1.3, 1.25, 5))):
        w = math.sin(i * math.tau / 8 - j * 1.3); r = far * (.3 + .7 * open_) + .1 * w * open_; c = r + (.6 + .42 * w) * open_ * (1 if j < 3 else -.6); k = long * .56; u0 = 2.2 if j < 3 else .2
        p = u0 + k * math.cos(r), v + k * math.sin(r); q = p[0] + (long - k) * math.cos(c), p[1] + (long - k) * math.sin(c); out.update(tentacle([at(u0, v), at(*p), at(*q)], 1.2, .8, 'uuw', 's', edge=False))
    return out
SHOULDERS = dict(right=((2.5, -15.5), (4.5, -16)), down=((-3.5, -14), (3.5, -14)), up=((3.5, -14), (-3.5, -14)))
HANDS = dict(right=((11, -12), (9, -13)), down=((-6, -7), (4, -11)), up=((4, -8), (-9, -8)))        # where they are when nobody poses them
def bent(p, f): return ((p.lean * 13 if f == 'right' else 0) + p.head[0], p.sink + p.head[1])      # how far his neck is off its place
_arm = alien.arm
def arm(kind, level, f, hand, which, p):
    """flat plates for palms, a thumb below: the metal lies on them"""
    if kind != 'casta': return _arm(kind, level, f, hand, which, p)
    dx, dy = bent(p, f); s = SHOULDERS[f][which]; s = (s[0] + dx * .8, s[1] + dy * .8); h = alien.reach(s, hand, 17); far = which and f == 'right'; T = 'uww' if far else 'ouw' if f == 'right' else 'uuw'
    m = max(10 if f == 'right' else 8.2, math.dist(s, h) * 1.05); e = alien.joint(s, h, m * .46, m * .54, p.elbow if f == 'right' else (1 if (which == 0) == (f == 'down') else -1)); px = tentacle([s, tuple(lerp(a, b, .6) for a, b in zip(s, e)), e, tuple(lerp(a, b, .4) for a, b in zip(e, h)), h], 3.6 if f == 'right' else 3, 2.4 if f == 'right' else 2, T, edge=False)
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
HEAD_TOP = ((9.4, 0), (8.6, 2.6), (4.6, 4.8), (-1, 5), (-7, 4.6), (-14, 5.6), (-20, 8.6), (-15, 1.4), (-9, -2.6), (-2, -4.6), (4.6, -4.4), (8.6, -2.4))      # from above: a long skull, its one horn swept to a side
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
    def __init__(s, pts, at, v): s.pts, s.at, s.v, s.start = pts, at, v, at
    def body(s, L): i = max(0, min(len(s.pts) - 1, round(s.at / STEP))); return [s.pts[max(0, i - j)] for j in range(L)]
def seen(s, pts): return [((x - s.x) * s.f, y - s.y, h - s.lift - s.hover) for x, y, h in pts]      # land -> his frame
def neck(W, W0): return W[0][0] - W0[0][0], (W[0][1] - W[0][2]) - (W0[0][1] - W0[0][2])
ARCH = 33.0
@functools.lru_cache(maxsize=None)
def arch_(k):                                       # px (ahead, height) of the end of his tail; k: how fast he goes, it leans back and low
    way = even([(lerp(x, u, k), lerp(-y, -v, k), 0) for (x, y), (u, v) in zip(((0, 0), (-4.4, 4), (-6, 11), (-4.6, 18.4), (-.4, 22), (3.4, 20)), ((0, 0), (-6, 1.6), (-12, 5.6), (-13, 11.6), (-8, 15.4), (-4, 14.6)))]); return [(x, h) for x, _, h in way]
def arch(n, k): W = arch_(round(k * 8) / 8); return [W[min(len(W) - 1, round(i * (len(W) - 1) / max(1, n - 1)))] for i in range(n)]
def on_trail(R, j, D):
    j = min(j, len(R) - 1)
    while j < len(R) - 1 and R[j][2] < D: j += 1
    while j > 1 and R[j - 1][2] > D: j -= 1
    a, b = R[j - 1], R[j]; q = min(1, (D - a[2]) / max(.01, b[2] - a[2])); return lerp(a[0], b[0], q), lerp(a[1], b[1], q)
def way_now(s, p, f, level, i):                     # his body as it lies: at rest, bent by the pose, or along what he went
    W0 = rest(level, f, i); dx, dy = bent(p, f); u = s.slide if s else 0; W = W0
    if abs(dx) + abs(dy) > .01: W = [(x + dx * max(0, 1 - j * STEP / LC) ** 1.15, g, h - dy * max(0, 1 - j * STEP / LC) ** 1.15) for j, (x, g, h) in enumerate(W0)]
    if u > .02 and s.trail:
        n = len(W0); c = round((LC - 4) / STEP); d_ = n - round(ARCH / STEP) if level > 2 else n; base = W[c]; end = s.trail[-1][2]; T = []; j = len(s.trail) - 1; amp = (3 if f == 'right' else 5.4) * (1.25 if s.fast else 1); long = 24 if s.fast else 18
        for m in range(n - c):
            D = end - 2 - m * STEP
            while j > 1 and s.trail[j - 1][2] > D: j -= 1
            X, Y = on_trail(s.trail, j, D); (x1, y1), (x2, y2) = on_trail(s.trail, j, D - 5), on_trail(s.trail, j, D + 5); vx, vy = x2 - x1, y2 - y1; v = math.hypot(vx, vy) or 1; o = amp * min(1, m * STEP / 9) * math.sin(D * math.tau / long)
            T.append((X - vy / v * o, Y + vx / v * o - 1, 2.4))
        for m in range(1, len(T)):                  # each link follows the one before: he never comes apart in a turn
            a, b = T[m - 1], T[m]; g = math.dist(a, b); T[m] = b if g < STEP * 1.5 else tuple(lerp(p, q, STEP * 1.5 / g) for p, q in zip(a, b))
        if level > 2:                               # the end of it stands up and hangs its hand over him, wherever he goes
            r = d_ - c; B = T[r]; q = T[max(0, r - 24)]; vx, vy = q[0] - B[0], q[1] - B[1]; v = math.hypot(vx, vy) or 1; vx, vy = vx / v, vy / v; A_ = arch(n - d_, s.haste); T[r:] = [(B[0] + vx * p + (17 if vy < 0 else 14) * vy * s.f * min(1, h / 12) * (1 if j < len(A_) * .62 else max(.78 if vy < 0 else .68, 1 - (j / len(A_) - .62) * 1.4)), B[1] + vy * p * (1 - .7 * abs(vy)), B[2] + h) for j, (p, h) in enumerate(A_)]      # up and down the view it bows out to a side, never a pole
        T = [((x - s.x) * s.f, y - s.y, h) for x, y, h in T]
        k = min(12, len(T)); T = [tuple(lerp(b, t, EASE['both'](min(1, m / k))) for b, t in zip((base[0], base[1], max(2.4, base[2] - m * .5)), t)) for m, t in enumerate(T)]
        side = level > 2 and f != 'right'; stay = lambda j: lerp(1, .22, EASE['both'](min(1, (j - c) / (d_ - c)))) if side else 1      # straight up or down the view the arch stays out beside him as at rest, never a pole behind his head
        W = [w if j < c else tuple(lerp(a, b, u * stay(j)) for a, b in zip(w, T[j - c])) for j, w in enumerate(W)]
    return W
def turned(px, tilt): return {(x + 1, y - 17): c for (x, y), c in scene.rot(Cell({(x - 1, y + 17): c for (x, y), c in px.items()}), tilt).px.items()} if tilt else px
def whole(px):                                      # no grass through the small gaps of a heap
    out = dict(px); done = set()
    for q in {(x + i, y + j) for x, y in px for i, j in alien.N4} - set(px):
        if q in done: continue
        hole, todo = {q}, [q]
        while todo and len(hole) < 7:
            x, y = todo.pop()
            for i, j in alien.N4:
                if (x + i, y + j) not in px and (x + i, y + j) not in hole: hole.add((x + i, y + j)); todo.append((x + i, y + j))
        done |= hole
        if len(hole) < 7: out.update(dict.fromkeys(hole, 'w'))
    return out
FLAT = ('....s.s..', '.oos.s...', 'ooooossss', '.ooo.....', '..s.sss..', '.s.......'), ('.oo..', 'ooos.', 'o.o.s', 's.s.s', 's..s.')      # his hand on the grass, fingers apart; slack from the wrist
def propped(neck_, hand, lift):                      # lying and rising: a thin arm bent at a high elbow, its hand flat on the grass; lift: how far it is off the grass again
    x, y = neck_; X, Y = hand; s = (x + 1, y + 3.5); e = (lerp(s[0], X, .62) + 1, min(s[1], Y) - lerp(min(5, 1.5 + max(0, Y - s[1]) * .25), 1, lift)); g = FLAT[lift > .3]
    px = ink(tentacle([s, tuple(lerp(a, b, .7) for a, b in zip(s, e)), e, tuple(lerp(a, b, .3) for a, b in zip(e, hand)), (X, Y - 1)], 3.4, 2, 'ouw', edge=False)); f = {(math.floor(X + .5) + i - 1, math.floor(Y + .5) + j - 2 + (lift > .3)): c for j, r in enumerate(g) for i, c in enumerate(r) if c != '.'}
    return {**px, **ink(f)}
def serpent(level, f, p, held=None, off=None, under=None, over=None):
    s = NOWHO[0]; i = p.i % 8; out = dict(under or {}); W0 = rest(level, f, 0)
    if s and s.flow: out.update(whole(poured(s, level, f))); out.update(over or {}); return Cell(ink(out), True)
    W = way_now(s, p, f, level, i); still = W is rest(level, f, i); P_, B, L = picked('casta', level, f); dx, dy = neck(W, rest(level, f, i)); lay = []; u_ = 0 if not s else max(s.slide, 1 - s.back) if s.lying else s.slide
    for n, q in P_.items():
        role = alien.ROLE[n]
        if n in p.hide or role == 'near' and p.near is not None or role == 'far' and p.far is not None: continue
        if n == 'body':
            if still: px = alien.piece(q, L, i)
            else: px = tube(W, level, f, s.c.t / 48 if s else 0); px = {**ink(px), **ink(grasp(W, i))} if level > 2 and 'claw' not in p.hide else ink(px) if f == 'up' else px
        else:
            den = n == 'cast' and level > 2; px = alien.moved(alien.piece(q, L, i), dx * (.5 if den else 1), dy * (lerp(.25, .8, u_) if den else 1))
            if n == 'head': px = turned(alien.moved(px, p.lean * 1.5, 0), p.tilt)
            if n == 'cast':
                h = p.hang.get('cast', p.hang.get('all')) or {}; t, d = h.get('turn', 0) - h.get('drag', 0) * 1.6 * (f == 'right'), max(-8, min(8, h.get('drag', 0) * .5)) * (f != 'right')
                if level > 2: t *= .4; d *= .5       # it lies in his coil
                if f == 'right' and (t or d): px = alien.warp(px, (round(-3 + dx), round((-17 if level < 3 else -9) + dy)), t, h.get('far', 1), 0, 0, d)
                elif t or d: g = -1 if (f == 'up') != (level > 2) else 1; px = alien.warp({(x * g, y): c for (x, y), c in px.items()}, (round(-5 + dx * g), round((-14 if level < 3 else -7) + dy)), t - d * 2, h.get('far', 1)); px = {(x * g, y): c for (x, y), c in px.items()}
                if level > 2 and u_ > 0 and f != 'right': px = alien.moved(px, (-4.4 if f == 'down' else 4.4) * u_, -2 * u_)      # off the ground he carries it close
        lay.append((q['z'], px))
    for which, hand, thing in ((1, p.far, off), (0, p.near, held)):
        if hand is None: continue
        if s and s.lying and thing is None and s.prop is not None: lay.append((P_['head']['z'] - .1, propped((W[0][0], W[0][1] - W[0][2]), hand, s.prop))); continue
        limb, at = arm('casta', level, f, hand, which, P(lean=0, sink=0, head=(dx, dy), elbow=p.elbow) if s and s.lying else p); g = {**limb, **(thing(at) if thing else {})}; g.update({q: c for q, c in limb.items() if math.dist(q, at) < 2.6 and c != 'k'}); lay.append((1 if f == 'up' else (-.5 if which else 7) if f == 'right' else 7, g))
    own = {}
    for _, px in sorted(lay, key=lambda v: v[0]): own.update(px)
    out.update(whole(ink(own)) if s and s.lying else ink(own)); out.update(over or {}); return Cell(out, True)
def shell_on(W, level, side):                        # in the leap the shell lies flat along his neck, a plate that follows its bend
    a, b, lo, hi = (12, 44, .6, 5.2) if side else (22, 54, -3.6, 3.6); top, low, mid = [], [], []
    for j in range(a, b + 1, 2):
        x, g, h = W[j]; u, v = W[j - 3], W[j + 3]; dx, dy = u[0] - v[0], (u[1] - u[2]) - (v[1] - v[2]); m = math.hypot(dx, dy) or 1; nx, ny = dy / m, -dx / m; k = (j - a) / (b - a); e = min(1, k * 4, 1.6 - k)
        if side and ny > 0: nx, ny = -nx, -ny
        o = (-1.4 if (j // 2) % 4 == 0 and k > .6 else 0); top.append((x + nx * (hi + o) * e, g - h + ny * (hi + o) * e)); low.append((x + nx * lo * e, g - h + ny * lo * e)); mid.append((x + nx * (hi + lo) * .52, g - h + ny * (hi + lo) * .52))
    px = planes(filled(top + low[::-1]), 'uww', 1, 1)
    if level > 2:
        for c in (.38, .62):
            i = round(c * (len(mid) - 1)); p, q = mid[i], mid[i + 1]; dx, dy = q[0] - p[0], q[1] - p[1]; m = math.hypot(dx, dy) or 1
            for z in (-1, 0, 1, 2): px[math.floor(p[0] + dx / m * z + .5), math.floor(p[1] + dy / m * z + .5)] = 'r' if z in (0, 1) else 'k'
    return ink(px)
def rounded(W, far, k):                             # the kinks of a way ironed out over far places to each side; k: how much of it
    n = len(W); add = [(0, 0, 0)]
    for q in W: add.append(tuple(a + b for a, b in zip(add[-1], q)))
    def at(i): m = min(far, i, n - 1 - i); return tuple(lerp(w, (b - a) / (2 * m + 1), k) for w, a, b in zip(W[i], add[i - m], add[i + m + 1]))
    return [at(i) for i in range(n)]
def poured(s, level, f):                            # in the leap: every part of him goes the way his hands went first
    W = seen(s, s.flow.body(len(rest(level, f)))); w = s.flow
    if level > 2 and f != 'right': W = rounded(rounded(W, 46, k := max(0, min(1, (w.at - w.start) / 10, ((len(w.pts) - 1) * STEP - w.at) / 20))), 16, k)
    a, b = W[0], W[5]; T = unit(tuple(p - q for p, q in zip(a, b))); nx, ny = a[0], a[1] - a[2]; out = {}; body_ = tube(W, level, f, s.c.t / 48, .92); ahead = 5 + 9 * s.reach_; T_ = (T[0], T[1] - T[2])
    if level > 2: body_ = {**ink(body_), **ink(grasp(W, s.c.t // 2, .3))}
    if f == 'right':
        up = min(.35, math.atan2(T[2], T[0])) if T[0] > -.2 or T[2] < 0 else .35; c, v = math.cos(up), -math.sin(up); at = lambda q: (nx + q[0] * c - q[1] * v, ny + q[0] * v + q[1] * c); H = planes(filled([at(q) for q in round_(HEAD_SIDE)]), 'sou')
        for i in range(12): x, y = at((.5 + i / 2, -1.6 - (i > 7) * .5)); H[math.floor(x + .5), math.floor(y + .5)] = 'k'
        for i in range(4): x, y = at((2.5 + i / 2, -.4)); H[math.floor(x + .5), math.floor(y + .5)] = 's'
        for w in (1, 0):                            # one hand above his jaw and one below it, wide apart, open
            X, V = ahead - 5 * w, lerp(2, -8, s.reach_) if w else lerp(4, 6.6, s.reach_); q = at((X, V)); r = at((-4, 1)); l = tentacle([r, at((ahead * .4, V * .85)), q], 3.2, 2.2, 'uww' if w else 'ouw', edge=False)
            for z in (-1, 0, 1): l.update(tentacle([tuple(q), at((X + 4.4 - abs(z), V + z * 2.6))], 1.4, 1, 'uuu' if w else 'oos', 'o' if w else 's', edge=False))
            out.update(ink(l)) if w else body_.update(ink(l))
        if level > 1: body_.update(shell_on(W, level, True))
    else: return winding(s, level, f, W, body_)
    return {**out, **ink(body_), **ink(H)}
def winding(s, level, f, W, body_):                 # up and down the view: he winds from side to side, seen from above; near the end his head is the one he stands with
    g = 1 if f == 'down' else -1; nx, ny = W[0][0], W[0][1] - W[0][2]; q = W[9]; hx, hy = nx - q[0], ny - q[1] + q[2]; m = math.hypot(hx, hy) or 1; hx, hy = hx / m * .62, hy / m * .62 + g * .5; m = math.hypot(hx, hy) or 1; ux, uy = hx / m, hy / m
    way = s.flow; left = (len(way.pts) - 1) * STEP - way.at; body_ = ink(body_)
    if left < 20 or way.at - way.start < 24:
        P_, B, L = picked('casta', level, f); dx, dy = neck(W, rest(level, f, 0)); part = lambda n: ink(alien.moved(alien.piece(P_[n], L, 0), dx, dy)) if n in P_ else {}
        arms = {**part('armL'), **part('armR')}; den = part('cast') if level < 3 else alien.moved(part('cast'), -5 * g, -4); return {**den, **body_, **part('head'), **arms} if f == 'down' else {**arms, **body_, **den, **part('head')}
    at = lambda u, v: (nx + ux * u - uy * v, ny + uy * u + ux * v); dot_ = lambda u, v: tuple(math.floor(e + .5) for e in at(u, v)); side_ = -1 if s.f < 0 else 1; H = planes(filled([at(q[0], q[1] * side_) for q in round_(HEAD_TOP)]), 'sou'); H = {**ink(planes(filled([at(*q) for q in round_(((13, 0), (11.6, 1.8), (6, 3.6), (0, 3), (0, -3), (6, -3.6), (11.6, -1.8)))]), 'uww')), **ink(H)}; C, A = {}, {}      # the jaw lies under the skull
    for z in range(9): H[dot_(-2 - z, (.8 + z * .34) * side_)] = 'u'
    for v in (1, -1):
        for z in range(6): H[dot_(5 - z * .7, v * (1.6 + z * .34))] = 'k'       # his shut eyes, two slits that run back
    lead = 1 if ux * g > 0 else -1; r = s.reach_
    for v in (1, -1):
        far, out_ = (15, 7) if v == lead else (7, 13); e, h = at(far * .3 * r - 1, v * (out_ + 3) * .85), at(lerp(-3, far, r), v * out_); l = tentacle([at(-5, v * 2), e, h], 3, 2, 'ouw' if v < 0 else 'uuw', edge=False)
        T = 'so' if f == 'down' else 'ou'; m = math.dist(e, h) or 1; ax, ay = (h[0] - e[0]) / m, (h[1] - e[1]) / m; to = lambda a, b: (h[0] + ax * a - ay * b, h[1] + ay * a + ax * b); l.update(tentacle([to(-1, 0), to(1.5, 0)], 4.4, 4.4, T[0] * 2 + T[1], edge=False))
        for b in (-1, 0, 1): l.update(tentacle([to(1.5, b * 1.6), to(5 - abs(b), b * (1.6 + 1.6 * r))], 1.2, 1, T[0] * 3, edge=False))      # flat, three fingers apart
        A.update(ink(l))
    if level > 1: body_.update(shell_on(W, level, False))
    return {**A, **body_, **C, **H}
NOWHO = [None]; _castcell, _init, _tick, _acell, _hand = alien.cell, scene.Alien.__init__, scene.Alien.tick, scene.Alien.cell, scene.Alien.hand
def cell(kind, level, f, p, held=None, off=None, under=None, over=None):
    if kind != 'casta': return _castcell(kind, level, f, p, held, off, under, over)
    BEAT[0] = p.i % 8; return serpent(level, f, p, held, off, under, over)
alien.cell = cell
def init(s, *a, **k): _init(s, *a, **k); s.slide, s.trail, s.fast, s.flow, s.reach_, s.lying, s.haste, s.prop = 0.0, [], False, None, 0, False, 0.0, None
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
    s.haste = max(0, min(1, s.haste + (.12 if s.fast and on else -.12)))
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
    if g: turn = lambda k, x, h: (x0 - g * x * f, lerp(y0, dy, k), h); arc = [p, turn(.06, 9, 21), turn(.24, 15, 16), turn(.44, 2, 13), turn(.62, -13, 11), turn(.84, -14, 5), q]      # two wide bends, the second runs into the loop he stands on
    raw = land(x0, y0, A[::-1]) + [r for a, b, c, e_ in zip([arc[0], *arc], arc, arc[1:], [*arc[2:], arc[-1]]) for r in (tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - e_[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + e_[j]) * t ** 3) for j in (0, 1, 2)) for t in (i / 16 for i in range(16)))] + land(dx, dy, Z[foot::-1])
    pts = spaced(raw); start = (len(A) - 1) * STEP; end = (len(pts) - 1) * STEP; way = Way(pts, start, v); s.flow = way; n = 13; was = start; L = (len(Z) - 1) * STEP
    for i in range(n):
        t = (i + 1) / n; k = 1 - (1 - t) ** 1.7; way.at = lerp(start, end, k); s.reach_ = min(1, (i + 1) / 2) * (1 if t < .75 else max(0, (1 - t) * 4)); s.x, s.y = lerp(x0, dx, k), lerp(y0, dy, k); heat(s, way, was - L, way.at - L); s.shade = 9
        if i in ((11, 12) if g else (6, 7)): s.c.dust(q[0], q[1], 5, f); body.turf_(s, 1)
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
    s.lying = seen(s, A); s.back = 0; s.limp = True; s.prop = 1
    for i in range(24):
        X = x - 40 * (1 - (1 - min(1, (i + 1) / 20)) ** 1.8); s.x = X; pts = []
        for j, a in enumerate(A): t = max(0, min(1, (i + 1 - j * .11) / 13)); u = 1 - (1 - t) ** 1.6; b = heap(j); pts.append((lerp(a[0], b[0], u), lerp(a[1], b[1], u), lerp(a[2], b[2], t ** 1.6) + 15 * math.sin(math.pi * t) * (1 - .4 * j / n)))
        s.lying = seen(s, pts); s.p = P(tilt=-16 * min(1, i / 5) * (1 if i < 14 else max(.0, 1 - (i - 14) / 6)), near=(s.lying[0][0] + 12 + 2 * math.sin(i * .6), min(1, s.lying[0][1] - s.lying[0][2] + lerp(-7, 8, min(1, i / 16)))), hang=dict(cast=dict(turn=14 * math.sin(i * .5)))); s.prop = 1 - EASE['both'](max(0, min(1, (i - 11) / 6))); s.c.thud(s.x, s.y, .6) if i in (15, 19) else None; yield
    for i in range(14): s.p = P(near=(s.lying[0][0] + 13, 1), hang=dict(cast=dict(turn=10))); yield
    low = s.lying
    for i in range(18):
        u = (i + 1) / 18; up = EASE['both'](max(0, (u - .5) / .4)) if u < .9 else 1; s.prop = up; s.back = 0; T = rest(l, 'right', 0); s.lying = [tuple(lerp(a, b, EASE['both'](max(0, min(1, u * 1.5 - .5 * j / n)))) for a, b in zip(q, w)) for j, (q, w) in enumerate(zip(low, T))]; s.p = P(near=(lerp(low[0][0] + 13, 12, up), lerp(1, -10, up)) if u < .9 else None, hang=dict(cast=dict(turn=10 * (1 - u)))); yield
    s.lying = False; s.prop = None; b = 0
    for i in range(7): b = math.sin(i * 1.2) * (1 - i / 7); s.p = P(sink=1.4 * b, lean=.06 * b); yield
    s.p = s.rest; s.calm = True
body.TAKE['casta'], body.HURL['casta'] = take, hurl
def palm(s):                                        # level 3: under the hand of his tail, which hangs palm down: (x, y) round his feet; what it holds points down from here
    W = way_now(s, s.live(), s.side_, s.level, s.live().i % 8); return W[-1][0], W[-1][1] - W[-1][2] + 7
