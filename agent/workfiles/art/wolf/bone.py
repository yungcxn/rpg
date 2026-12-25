# bone.py: the Giant's Bone in the wolf's teeth, both paws free: 1 a gnawed thigh, 2 a jaw with its tusks, 3 a whole spine, the skull at its end.
# a gnawed sharp, b head and paws, c buried (plans/form-wolf.txt 6). the bone is drawn here, not by beast.py: capsules seen from any side, laid before
# or behind him px by px, so a pose of his stays one picture however the bone turns
from scene import *
import numpy as np
# ---- capsules to px. a prim: (p0, p1, r0, r1, ramp dark to light, group), points (right, down the screen, near)
LIT = V(-.5, -.74, .45); LIT = LIT / np.linalg.norm(LIT)
def splat(prims, ink_=True):
    """-> {(x, y): (letter, near)}"""
    if not prims: return {}
    n = 3; x0 = math.floor(min(min(a[0] - r, b[0] - q) for a, b, r, q, *_ in prims)) - 2; x1 = math.ceil(max(max(a[0] + r, b[0] + q) for a, b, r, q, *_ in prims)) + 2
    y0 = math.floor(min(min(a[1] - r, b[1] - q) for a, b, r, q, *_ in prims)) - 2; y1 = math.ceil(max(max(a[1] + r, b[1] + q) for a, b, r, q, *_ in prims)) + 2; W, H = x1 - x0, y1 - y0
    ys, xs = np.mgrid[0:H * n, 0:W * n]; X = (xs + .5) / n + x0 - .5; Y = (ys + .5) / n + y0 - .5; best = np.full(X.shape, -1e9); val = np.zeros(X.shape); who = np.full(X.shape, -1)
    for i, (a, b, r0, r1, ramp, g) in enumerate(prims):
        dx, dy = b[0] - a[0], b[1] - a[1]; L = dx * dx + dy * dy; k = np.clip(((X - a[0]) * dx + (Y - a[1]) * dy) / L, 0, 1) if L > .01 else np.zeros(X.shape); r = r0 + (r1 - r0) * k; ex, ey = X - a[0] - dx * k, Y - a[1] - dy * k; q = r * r - ex * ex - ey * ey
        h = np.sqrt(np.maximum(q, 0)); z = a[2] + (b[2] - a[2]) * k + h; m = (q > 0) & (z > best); best[m] = z[m]; who[m] = i; val[m] = ((ex * LIT[0] + ey * LIT[1] + h * LIT[2]) / np.maximum(r, .3))[m]
    out, grp = {}, {}
    for y in range(H):
        for x in range(W):
            w = who[y * n:y * n + n, x * n:x * n + n].ravel(); on = w[w >= 0]
            if len(on) < 4: continue
            i = int(np.bincount(on).argmax()); s = w == i; v = val[y * n:y * n + n, x * n:x * n + n].ravel()[s].mean(); ramp = prims[i][4]; out[x + x0, y + y0] = (ramp[max(0, min(len(ramp) - 1, int((v + .55) / 1.35 * len(ramp))))], float(best[y * n:y * n + n, x * n:x * n + n].ravel()[s].mean())); grp[x + x0, y + y0] = prims[i][5]
    if not ink_: return out
    line = dict(out)
    for (x, y), (c, z) in out.items():
        for a, b in N4:
            q = (x + a, y + b)
            if q not in out: line[q] = ('k', max(z, line[q][1]) if q in line else z)
            elif 10 <= grp[x, y] < grp[q] < 40: line[x, y] = ('n' if c != 'k' else c, z)
            elif grp[q] != grp[x, y] and out[q][1] - z > 1.6: line[x, y] = ('k', z)
    return line
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
# ---- the three bones. local px: u from his teeth outward, v to the side of the teeth, w across both
RB = (dict(b='uosW', d='wuo', m='wr', t='osW'), dict(b='wueeW', d='wwu', m='wrr', t='sWW'), dict(b='nbyyW', d='knb', m='byW', t='yWW'))
REACH = (18, 27, 50); BUTT = (8, 6, 0)
def femur(st):
    R = RB[0]; P_ = [((-7, 0, 0), (13 if st == 0 else 11 if st == 1 else 8, 0, 0), 1.9, 1.7, R['b'], 0), ((-8, -1.6, .4), (-8, -1.6, .4), 2.7, 2.7, R['b'], 0), ((-8.4, 1.8, -.4), (-8.4, 1.8, -.4), 2.2, 2.2, R['b'], 0)]
    if st == 0: P_ += [((15, -2.0, .4), (15, -2.0, .4), 2.9, 2.9, R['b'], 0), ((15.2, 2.1, -.3), (15.2, 2.1, -.3), 2.7, 2.7, R['b'], 0), ((4, 1.4, 1), (6, 1.4, 1), .7, .5, R['d'], 0)]
    elif st == 1: P_ += [((10, -.9, 0), (16.5, -2.6, .3), 1.7, .4, R['b'], 0), ((10, .6, .6), (14, .8, .9), 1.3, .5, R['m'], 0), ((10, 1.2, 0), (18, 2.6, 0), 1.5, .3, R['b'], 0)]
    elif st == 3: P_ += [((7, -.6, 0), (10, -1.2, 0), 1.9, 1.3, R['b'], 0), ((8, .8, .6), (10.5, 1, .8), 1.2, .8, R['m'], 0)]
    else: P_ += [((7, -.4, 0), (24, .8, 0), 2.2, .35, 'osWW', 0), ((7, .9, 1), (13, 1.2, .9), .9, .4, R['m'], 0), ((6, -1.4, 0), (11, -4, .2), 1.1, .3, R['b'], 0)]
    return P_
def jaw_(st):
    R = RB[1]; P_ = [((-5, 6.5, -1), (-1, .5, 0), 2.0, 2.8, R['b'], 0), ((-5, 6.5, -1), (-8.5, 7.5, -1), 1.8, 1.3, R['b'], 0), ((-4, 7, -1), (-4, 10, -1), 1.5, .6, R['b'], 0), ((-1, -.5, 0), (10, .9, 0), 2.9, 2.7, R['b'], 0), ((10, .9, 0), (19, -.4, 0), 2.7, 2.9, R['b'], 0), ((4, -1.9, 1), (12, -1.2, 1), .8, .7, R['d'], 0)]
    for i, u in enumerate((3.0, 7.2, 11.4, 15.4)): P_ += [((u, 2.4, .2), (u + .7, 6.2 + (i % 2) * .9, .3), 1.9, .5, R['t'], 1 + i % 2)]
    P_ += [((2, 1.9, 1.5), (16.5, 2.0, 1.5), .9, .9, R['m'], 0)]
    if st == 0: P_ += [((19, -.4, 0), (22.5, -1.6, 0), 3.0, 2.3, R['b'], 0), ((18, 1.6, 1.2), (21, 6.6, 1.4), 1.7, 1.2, R['t'], 3), ((21, 6.6, 1.4), (25, 8.8, 1.2), 1.2, .35, R['t'], 3), ((21.5, .4, -1), (27, 3.2, -1), 1.5, .4, R['t'], 4)]
    elif st == 1: P_ += [((18, 1.6, 1.2), (20, 5.6, 1.4), 1.7, .9, R['t'], 3), ((19, -.8, 0), (27, -3.8, 0), 2.2, .35, R['b'], 0), ((19, 0, .5), (25, .6, .5), 1.8, .4, R['m'], 0), ((18, .5, 0), (27, 3.2, 0), 1.8, .3, R['b'], 0)]
    elif st == 3: P_ += [((18, -.6, 0), (20.5, -1.4, 0), 2.6, 1.5, R['b'], 0), ((18, .8, .8), (20.5, 1.4, 1), 1.6, 1.0, R['m'], 0)]
    else: P_ += [((17, -.4, 0), (36, 1.8, 0), 3.0, .4, 'ueWW', 0), ((16, .8, 1.2), (28, 1.8, 1.0), 1.2, .4, R['m'], 0), ((17, -1.5, 0), (23, -6, .3), 1.5, .3, R['b'], 0), ((17, 2, 0), (21, 5, .4), 1.4, .4, R['t'], 3)]
    return P_
def skull(st, gape=0, glow=1):                       # local: u to its nose, v to its jaw
    R = RB[2]; g = 'yWW' if glow else 'nb'; P_ = [((1, -1, 0), (4, -1, 0), 4.9, 4.4, R['b'], 0), ((5, .4, 0), (11.5, 1.2, 0), 3.3, 1.9, R['b'], 0)]
    for s in (-1, 1):
        P_ += [((5.2, -1.2, s * 3.3), (5.6, -.9, s * 3.5), 1.9, 1.9, 'kk', 5), ((5.4, -1.0, s * 4.6), (5.6, -1.0, s * 4.6), .95, .95, g, 5)]
        if st < 2 and not (st == 1 and s < 0): P_ += [((0, -3.5, s * 3), (-4.5, -8, s * 4.5), 1.9, 1.5, R['d'], 6), ((-4.5, -8, s * 4.5), (-1.5, -12.5, s * 5.2), 1.5, 1.1, R['d'], 6), ((-1.5, -12.5, s * 5.2), (5, -14, s * 5), 1.1, .35, R['b'], 6)]
        elif st == 1: P_ += [((0, -3.5, s * 3), (-2.5, -7, s * 4), 1.9, .7, R['d'], 6)]
        P_ += [((8 + i * 1.7, 2.6, s * 1.5), (8.1 + i * 1.7, 4.4, s * 1.5), .75, .4, 'WW', 0) for i in range(3)]
    if st == 3: P_ += [((0, -3.5, z * 3), (-2, -5.5, z * 3.6), 1.9, 1.2, R['d'], 6) for z in (-1, 1)] + [((3, -3.6, 0), (6, -4.6, 0), 2.0, 1.3, 'kbW', 6)]
    if st < 1: a = .18 + gape * .6; P_ += [((2, 2.6, 0), (2 + 9 * math.cos(a), 3.4 + 9 * math.sin(a), 0), 1.6, 1.2, R['b'], 7)]
    if st == 2: P_ += [((2, -4, 0), (12, -4.4, 0), 2.3, 1.7, R['d'], 6), ((12, -4.4, 0), (27, -1.5, 0), 1.7, .3, 'yWW', 6)]
    return P_
def axes(az, el, yaw, roll=0):
    """his az (0 ahead, + to his right) and el (+ up): the bone's three axes as (right, down the screen, near)"""
    a, e = math.radians(az), math.radians(el); ca, sa, ce, se = math.cos(a), math.sin(a), math.cos(e), math.sin(e); u = (-sa * ce, ca * ce, se); v = (-sa * se, ca * se, -ce); w = (-ca, -sa, 0)
    if roll: r = math.radians(roll); v, w = tuple(p * math.cos(r) + q * math.sin(r) for p, q in zip(v, w)), tuple(q * math.cos(r) - p * math.sin(r) for p, q in zip(v, w))
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw)); f = lambda p: (lambda vx, vy: (vx, vy * .25 - p[2], vy))(p[0] * c + p[1] * s, p[1] * c - p[0] * s); return f(u), f(v), f(w)
def laid(prims, at, A, k=1):
    t = lambda p: tuple(at[i] + (A[0][i] * p[0] + A[1][i] * p[1] + A[2][i] * p[2]) * k for i in range(3)); return [(t(a), t(b), r * k, q * k, ramp, g) for a, b, r, q, ramp, g in prims]
@functools.lru_cache(maxsize=4000)
def bonepx(level, st, az, el, roll, yaw): return splat(laid((femur if level == 1 else jaw_)(st), (0, 0, 0), axes(az, el, yaw, roll)))
# ---- him with it
class BK(Key):
    """a Key that also takes the bone to az, el, roll. how the bone goes: bhow. cut: it smears and hits. slack 0 to 1: how loose the spine hangs"""
    def __init__(s, pose, n, az=None, el=None, go=0, how='out', cut=False, bhow=None, roll=None, slack=None, **k): super().__init__(pose, n, go, how, **k); s.az, s.el, s.cut, s.bhow, s.roll, s.slack = az, el, cut, bhow or how, roll, slack
AZ0 = (24, 18, 150); EL0 = (-24, -16, 0)
CARRY = P(head=(0, .5, -1.5), jaw=.3)
class Bone(Wolf):
    N = 11; GAP = 4.1
    def __init__(s, c, x, y, level, dir='right'):
        super().__init__(c, x, y, level, dir, rest=CARRY); s.az, s.el, s.roll = AZ0[level - 1], EL0[level - 1], 0; s.st = 0; s.held = True; s.slack = 1; s.cut = False; s.way = []; s.reach = REACH[level - 1]; s.ch = None; s.gape = 0; s.sway = 0; s.sv = 0; s.pulse = 0; s.hop = 0; s.mute = False; s.tone = ('Wso', 'Wer', 'Wyb')[level - 1]; s.long = 4; s.bk = 0; s.prev = None; s.glow = 1; s.loose = None
    @property
    def yaw(s): return round((beast.YAW[s.dir] + s.p.spin) % 360 / 5) * 5 % 360
    def sgn(s): return -1 if s.dir == 'left' else 1
    def mouth(s): s.raw(); x, y, n = s.F.S(s.F.mouth); return x + 1.5 * s.f * (s.dir in ('left', 'right')), y + 1.5 - s.lift, n
    def vec(s, az, el, r): u = axes(az * s.sgn(), el, s.yaw)[0]; return u[0] * r, u[1] * r, u[2] * r
    def tip(s, r=None):                              # px on the stage of the bone's outer end: x, y of the ground below, height
        if s.level == 3 and s.ch: a, b, n = s.ch[-1]; return a, s.y + (n - s.y * 4) * .25, max(0, b)
        m = s.mouth(); v = s.vec(s.az, s.el + s.sway, r or s.reach); return s.x + m[0] + v[0], s.y, -(m[1] + v[1])
    def play(s, *ks):
        for k in ks:
            k = copy.copy(k); k.go = min(k.go, max(0, 126 - s.x if s.f > 0 else s.x - 34)) if k.go > 0 and s.dir in ('left', 'right') else k.go      # the view is his field
            a = (s.az, s.el, s.roll, s.slack); s.cut = getattr(k, 'cut', False); b = [getattr(k, n, None) for n in ('az', 'el', 'roll', 'slack')]; how = EASE[getattr(k, 'bhow', k.how)]
            for i, _ in enumerate(super().play(k)):
                t = how((i + 1) / k.n); s.az, s.el, s.roll, s.slack = (p if q is None else lerp(p, q, t) for p, q in zip(a, b)); yield
            s.cut = False
    def settle(s, n=7):
        i = s.level - 1; s.az = (s.az + 180) % 360 - 180; s.el = (s.el + 180) % 360 - 180; yield from s.play(BK(s.rest, n, AZ0[i], EL0[i], how='both', lift=0, roll=0, slack=1)); s.calm = True
    def tick(s):
        super().tick(); v = -(s.vx * s.f) * 2.2 - s.sway * .22; s.sv = (s.sv + v * .35) * .8; s.sway = max(-22, min(22, s.sway + s.sv)) if not s.cut else s.sway * .5
        if s.level == 3: s.chain()
        m = s.mouth(); now = (s.x + m[0], s.y + m[1], s.az, s.el, s.dir, s.yaw)
        if s.held and s.cut and s.level < 3 and s.prev and s.prev[4] == s.dir:
            q = s.prev; dy = (now[5] - q[5] + 180) % 360 - 180; n = max(6, round(abs(now[2] - q[2]) / 2.5 + abs(now[3] - q[3]) / 2.5 + abs(dy) / 2.5))
            for j in range(1, n + 1):
                k = j / n; u = axes(lerp(q[2], now[2], k) * s.sgn(), lerp(q[3], now[3], k), q[5] + dy * k)[0]; s.way.append((s.c.t + k, lerp(q[0], now[0], k), lerp(q[1], now[1], k), u))
        s.way = [w for w in s.way if s.c.t + 1 - w[0] < (4, 5, 5)[s.level - 1]]; s.prev = now
    # the spine: a rope of vertebrae pinned to his teeth; slack 1 it drapes along his near flank to the grass, 0 it is cast along az, el, each knot later than the last
    drag, tow = .86, 0                               # how long it swings on; game/bone_moves.py hang
    def chain(s):
        m = s.mouth(); M = (s.x + m[0], -m[1], s.y * 4 + m[2]); N, G = s.N, s.GAP; f = s.f; hist = s.__dict__.setdefault('hist', []); hist.append((s.az, s.el, s.yaw)); del hist[:-14]
        if s.dir in ('left', 'right'): D = [(M[0] - f * min(i, 9) * G * .97 - f * max(0, i - 9) * G * .8, None, s.y * 4 + 11 + 1.5 * math.sin(i * .6 + s.c.t * .05)) for i in range(N + 1)]; H = [M[1], M[1] - 1.5, M[1] - 2.0, M[1] - 2.5, M[1] - 4, M[1] - 6.5, M[1] - 9.5, M[1] - 13, 6, 4.5, 4, 4, 4]
        else: w = 1; D = [(s.x + (M[0] - s.x) * (1 - i / N) + w * (9 + 9 * min(1, i / 4)) * min(1, i / 3), None, s.y * 4 + (6 if s.dir == 'down' else 14) - (i * 2.4 if s.dir == 'down' else -i * 2.4)) for i in range(N + 1)]; H = [M[1] - i * 2.2 for i in range(N + 1)]
        if s.ch is None or not s.held and s.loose is None: s.ch = [(a, max(1.5, h), n) for (a, _, n), h in zip(D, H)]; s.cv = [(0, 0, 0)] * (N + 1)
        if s.loose: return
        old = s.ch; new = [M]
        # h above adds only the true height part: u[1] is down the screen with a quarter of the nearness in it
        x, h, n = M; reach = []
        for i in range(1, N + 1):
            az, el, yw = hist[max(0, len(hist) - 1 - round(i * .22))]; el = el if el <= 60 else 60 + (el - 60) * (.25 + 1.9 * i / N); u = axes(az * s.sgn(), el, yw)[0]; x, h, n = x + u[0] * G, h - (u[1] - u[2] * .25) * G, n + u[2] * G; reach.append((x, max(1.2, h), n))
        cast = 1 - s.slack
        for i in range(1, N + 1):
            a, b, v = old[i], s.cv[i], D[i]; pull = .10 + .16 * (1 - i / N) + s.tow; q = [a[j] + b[j] * s.drag for j in range(3)]; q[1] -= .55 * pull / (pull - s.tow)
            t = (v[0], max(1.5, H[i]) + (1.2 * math.sin(s.c.t * .4 + i) if abs(s.vx) > 1 else 0), v[2]); q = [q[j] + (t[j] - q[j]) * pull for j in range(3)]
            q = [lerp(q[j], reach[i - 1][j], cast ** .5) for j in range(3)]
            p = new[-1]; d = math.dist(q, p) or 1; g = G * (1 + .25 * cast); q = [p[j] + (q[j] - p[j]) * g / d for j in range(3)]; q[1] = max(1.4 if i < N else 4.6, q[1]); new.append(tuple(q))
        s.cv = [tuple(max(-9, min(9, a[j] - b[j])) for j in range(3)) for a, b in zip(new, old)]; s.ch = new
        s.trailed = (s.__dict__.get('trailed', []) + [(s.c.t, new)])[-6:]
    def chainpx(s, ch=None, x=None, y=None):
        ch = ch or s.ch; x = s.x if x is None else x; y = s.y if y is None else y; R = RB[2]; P_ = []; Q = [(a - x, -h + (n - y * 4) * .25, n - y * 4) for a, h, n in ch]; t = s.c.t
        for i in range(len(Q) - 1):
            a, b = Q[i], Q[i + 1]; k = i / (len(Q) - 1); r = 1.5 + .75 * math.sin(k * 2.6 + .4); d = math.dist(a[:2], b[:2]) or 1; u, v = (b[0] - a[0]) / d, (b[1] - a[1]) / d; nx, ny = (v, -u) if -u * s_up(u) < 0 else (-v, u); c = [(p + q) / 2 for p, q in zip(a, b)]; e = .4
            lit = ((t * .45 - i) % 14) < 2.2 or s.pulse > 0; P_ += [((c[0] - u * e, c[1] - v * e, c[2]), (c[0] + u * e, c[1] + v * e, c[2]), r + .3, r + .3, 'yWWW' if lit else R['b'], 10 + i), ((c[0] + nx, c[1] + ny, c[2]), (c[0] + nx * (r + 3.2) - u * 2, c[1] + ny * (r + 3.2) - v * 2, c[2]), .9, .35, R['b'], 10 + i), ((b[0], b[1], b[2] - .3), (b[0], b[1], b[2] - .3), 1.15, 1.15, 'WW' if lit else 'nn', 40)]
        a, b = Q[-3], Q[-1]; dx, dy, dz = (q - p for p, q in zip(a, b)); L = math.sqrt(dx * dx + (dy - dz * .25) ** 2 + dz * dz) or 1; u = (dx / L, dy / L, dz / L); flat = math.hypot(u[0], u[1]) or 1; side = 1 if u[0] >= 0 else -1; v = (-u[1] / flat * side, u[0] / flat * side, 0); w = (0, 0, 1)
        if s.st == 2: v = tuple(-q for q in v) if False else v
        return splat(P_ + laid(skull(s.st, s.gape, s.glow), b, (u, v, w), .95))
    def px(s):                                       # the bone, round his feet
        if s.level == 3: return s.chainpx() if s.ch else {}
        m = s.mouth(); e = round((s.el + s.sway) / 5) * 5; q = bonepx(s.level, s.st, round(s.az / 5) * 5 * s.sgn(), e, round(s.roll / 15) * 15 * s.sgn(), s.yaw); ox, oy, on = round(m[0]), round(m[1] - s.hop), m[2]
        return {(x + ox, y + oy): (c, z + on) for (x, y), (c, z) in q.items()}
    def smearpx(s):                                  # where it went: 1 a coarse torn swath, 2 one furrow a tooth in the air, 3 the light it leaves
        near, far = {}, {}; l = s.level
        if l == 3 or len(s.way) < 3: return near, far
        T = s.way; n = len(T); R = s.reach * (.65 if s.st == 3 else 1) + (6 if s.st == 2 else 0)
        for i, (t, x, y, u) in enumerate(T):
            k = (i + 1) / n; out = near if u[2] > -.35 else far
            if l == 1:
                r = lerp(R - 2, R * .45, k ** 1.3)
                while r <= R + 1:
                    w = (r - R * .4) / (R * .6); X, Y = round(x + u[0] * r - s.x), round(y + u[1] * r - s.y); r += .5
                    if soft(X + 50, Y + 50, 4) < .62 - k * .75: continue
                    out[X, Y] = ('W' if w > .82 else 's' if w > .5 else 'o') if k > .55 else 's' if w > .7 else 'u'
            else:
                for j, (q, wd) in enumerate(((.97, 2.2), (.8, 1.5), (.65, 1.4), (.5, 1.2))):
                    h = wd * k ** .6
                    if k < .1 + .16 * j: continue
                    r = R * q - h
                    while r <= R * q + h: out[round(x + u[0] * r - s.x), round(y + u[1] * r - s.y)] = ('W' if k > .5 else 'e' if k > .25 else 'r') if j == 0 else ('e' if k > .6 else 'r' if k > .3 else 'w'); r += .5
        return tuple({q: c for q, c in g.items() if q[1] <= s.low} for g in (near, far))
    low = 7                                          # how far below his feet it is still seen
    def draw(s, sc):
        if s.hidden: return
        if beast.DRY is not None or not s.held: super().draw(sc); s.ghosts(sc) if beast.DRY is None and s.level == 3 and s.held else None; return
        q = s.px(); cut = -3 if s.level == 3 or s.dir == 'down' else 1.2; back = {p: c for p, (c, z) in q.items() if z < cut and p[1] <= 6}; front = {p: c for p, (c, z) in q.items() if z >= cut and p[1] <= 6}; sm = s.smearpx()
        if s.level == 3: s.ghosts(sc)
        for g, z in zip(sm, (.7, .1)):
            if g: sc.put(Cell(rim(g, 'k' if s.level == 1 else 'w'), True), s.x, s.y, shadow=False, z=z)
        if s.flash > 0: front, back = ({p: 'W' if v != 'k' else 'k' for p, v in g.items()} for g in (front, back))
        if back: sc.put(Cell(back, True), s.x, s.y, shadow=False, z=.2)
        super().draw(sc)
        if front: sc.put(Cell(front, True), s.x, s.y, shadow=False, z=.75)
        if s.held and not s.hop and s.dir in ('left', 'right') and abs(s.p.spin) < 30: sc.put(Cell(s.fangs(), True), s.x + (s.c.t % 2) * s.tremble, s.y, shadow=False, z=.76)
    def fangs(s): m = s.mouth(); x, y = round(m[0]), round(m[1]); f = s.f; return {(x - f, y - 2): 'W', (x - f, y - 1): 'W', (x + 2 * f, y - 2): 'W', (x + 2 * f, y - 1): 'W', (x, y + 1): 'W', (x + f, y - 2): 'k', (x - f * 2, y - 1): 'k'}
    def ghosts(s, sc):
        for px, z in zip(s.ghostpx(), (.65, .1)):
            if px: sc.put(Cell(ink(px), True), s.x, s.y, shadow=False, z=z)
    def ghostpx(s):                                  # the spine cast: the bones it was a frame ago stay as torn blue light. (before him, behind him)
        if s.slack > .6 or s.mute or not s.__dict__.get('trailed'): return {}, {}
        T = [q for q in s.trailed if s.c.t - q[0] < 5]; near, far = {}, {}
        for a, b in zip(T, T[1:]):
            for i in range(5, s.N + 1):
                p, q = a[1][i], b[1][i]; d = math.hypot(q[0] - p[0], q[1] - p[1]); age = (s.c.t - b[0]); wd = (.8 + 2.6 * (i / s.N) ** 2) * (1 - age * .2)
                if d < 5: continue
                for j in range(round(d) + 1):
                    k = j / d; v = lerp(p[2], q[2], k) - s.y * 4; X, Y = lerp(p[0], q[0], k) - s.x, -lerp(p[1], q[1], k) + v * .25; e = -wd; px = near if v > 0 else far
                    if soft(round(X) + 80, round(Y) + 80, 6) < age * .13: continue
                    while e <= wd: px[round(X), round(Y + e)] = 'W' if age < 1 and i > 9 and abs(e) < 1 else 'y' if age < 2 and i > 7 else 'b' if age < 3 else 'n'; e += .5
        return tuple({q: c for q, c in px.items() if q[1] <= s.low} for px in (near, far))
def s_up(u): return 1 if u >= 0 else -1
def film(c, g, most=230):
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=most); c.sc._close()
    if not end: print('cut off at', most)
    return c.sc.frames[:end[0] if end else most]
# ---- what flies, what it leaves, what it does to a foe
def lies(c, x, y, fn, life=42, seed=None, f=0):      # a mark on the ground: fn(a, b) -> letter in a box of 26 x 7, gone from its rim in torn pieces, f: the way it was drawn, the old end first
    t0 = c.t; sd = random.randrange(99) if seed is None else seed; px = {(a, b): v for a in range(-26, 27) for b in range(-7, 8) if (v := fn(a, b))}
    c.each.append(lambda sc, t: sc.flat(Cell({q: v for q, v in px.items() if soft(q[0] + sd, q[1] * 2 + sd, 7) + q[0] * f * .016 > (t - t0 - life * .45) / life * 2}), x, y) if t - t0 < life else None)
def furrows(sd, f, size, rows, pal):                 # torn into the turf, each its own bend and length, crumbs thrown to its rim
    n = lambda a, b: soft(a + sd, b * 1.5 + sd, sd); L = [(y0, bend, (x0 + 3 * noise2(j, sd)) * size, (x1 - 4 * noise2(j, sd + 5)) * size, w) for j, (y0, bend, x0, x1, w) in enumerate(rows)]
    def fn(a, b):
        u = a * f; best = None
        for j, (y0, bend, x0, x1, w) in enumerate(L):
            if not x0 <= u <= x1: continue
            k = (u - x0) / (x1 - x0); h = w * math.sin(min(1, k * 1.15 + .08) * math.pi) ** .6 * (.55 + .9 * n(a * 1.3, j * 7)); d = b - (y0 + bend * (u / 13) ** 2 + 1.1 * math.sin(u * .33 + j * 2 + sd))
            if abs(d) < h: return pal[0]
            if -h - 1.3 < d < 0 and n(a * 1.9, j * 5 + 3) > .42: best = pal[1]
            elif abs(d) < h + 1.4 and n(a, j * 9 + 4) > .5: best = best or pal[2]
        return best
    return fn
def mark(c, l, x, y, f=1, size=1.0):                 # 1 a dent, chips in it. 2 what the teeth tore, each its own way. 3 one deep bent furrow, the grass beside it pale with cold
    sd = random.randrange(99); n = lambda a, b: soft(a + sd, b + sd, sd)
    if l == 1: lies(c, x, y, lambda a, b: (lambda d: 'w' if d < .55 else 'u' if d < .8 else 'g' if d < 1.1 else None)(math.hypot(a / 8 / size, b / 2.8 / size) + (n(a, b) - .5) * .7), f=f)
    elif l == 2: lies(c, x, y, furrows(sd, f, size, ((-3.4, 1.3, -9, 8, 1.0), (-.4, .5, -13, 13, 1.5), (3.0, -.9, -6, 11, 1.1)), 'wug'), f=f)
    else: g = furrows(sd, f, size, ((0, -1.4, -18, 16, 1.9), (3.2, -.6, -5, 12, .9)), 'nbg'); lies(c, x, y, lambda a, b: g(a, b) or ('y' if g(a, b + 1) in ('n', 'b') and n(a * 2, b) > .56 else None), 42, f=f)
def wall(c, l, x0, x1, y, high=11):                  # the earth a long weight throws up along its side: low by the root, high at the end, torn, two tones
    t0 = c.t; sd = random.randrange(99); lit, dark, edge = (('s', 'u', 'w'), ('e', 'u', 'w'), ('y', 'b', 'n'))[l - 1]; f = 1 if x1 > x0 else -1; n = abs(round(x1 - x0)) + 10
    def d(sc, t):
        k = t - t0
        if k > 17: return
        px = {}; g = (.45, .85, 1, 1, .96, .9)[min(k, 5)] * (1 if k < 6 else 1 - (k - 5) * .045); drift = max(0, k - 3) * .35
        for i in range(-3, n):
            q = max(0, min(1, i / n)); h = high * g * (.22 + .78 * q ** 1.5) * (.35 + 1.15 * soft(i * .8 + sd, 3, sd)) * min(1, (n - i) / 5)
            for b in range(math.floor(h) + 1):
                m = soft(i * .9 + sd + 40, b * 1.2 + sd - k * .5, sd + 1)
                if m < (k - 5) * .085 or (k > 2 and b > h * .5 and m < .34): continue
                px[i * f, -b - round(drift * (b / max(1, h)))] = lit if b > h * .5 and m > .3 or m > .74 else dark
        if px: sc.put(Cell(rim(px, edge) if k < 9 else px, True), x0, y, shadow=False, z=-1)
    c.each.append(d)
def thorns(c, l, x, y, f, n=6, step=12, fn=None):    # the broken points stand up out of the ground, one after the other, and sink again
    t0 = c.t; sd = random.randrange(99); T = [(x + f * step * i + 4 * noise2(i, sd), y + (-4, 3, -1, 4, -3, 1, 3)[i % 7], 10 + 13 * noise2(i, sd + 3) + 5 * (i % 3 == 1), 2 + round(i * 1.3)) for i in range(n)]
    def d(sc, t):
        for i, (a, b, h, w) in enumerate(T):
            k = t - t0 - w
            if k == 0:
                c.burst('dirt', a, b, 1, 3, 1.8, lift=2, shape='chip', rest=16, glow=False)
                for g in list(c.foes):
                    if fn and not g.hidden and abs(g.x - a) < 13 and abs(g.y - b) < 12: fn(g)
            if not 0 <= k <= 17: continue
            H = h * ((.5, .95, 1.12, 1)[k] if k < 4 else 1 if k < 10 else 1 - (k - 9) / 8.5); q = {}
            for dx, sc_, lean in ((0, 1, .3), (-4, .5, -.25), (4, .62, .6)):
                for r in range(round(H * sc_) + 1): m = r / max(1, h * sc_); hw = 2.5 * sc_ ** .5 * max(0, 1 - m) ** .8; [q.__setitem__((round((dx + r * lean) * f) + e, -r), ('W' if e * f < hw * .2 and m > .25 else 'y' if m > .12 else 'b') if l == 3 else ('W' if m > .35 else 'e')) for e in range(-3, 4) if abs(e) <= hw]
            sc.flat(Cell({(u, v): 'w' for u in range(-8, 9) for v in range(-2, 3) if math.hypot(u / 8, v / 2.4) + (soft(u + sd, v + i, sd) - .5) * .7 < .85}), a, b); sc.put(Cell(rim(q, 'n' if l == 3 else 'w'), True), a, b, shadow=False, z=-.5)
    c.each.append(d)
FLY = dict(sliver=(((0, 0), (1, 0), (2, 0), (3, 1)), ((0, 0), (1, 1), (1, 2), (2, 3)), ((0, 0), (0, 1), (0, 2), (1, 3)), ((0, 1), (1, 1), (2, 0), (3, 0))), drop=(((0, 0), (0, 1), (1, 1), (0, 2)),) * 4, tooth=(((0, 0), (1, 0), (0, 1), (1, 1), (1, 2)), ((0, 0), (0, 1), (1, 0), (1, 1), (2, 0)), ((1, 0), (0, 1), (1, 1), (0, 2), (1, 2)), ((0, 1), (1, 1), (2, 1), (1, 0), (2, 0))))
class Fly(Piece):                                    # one drawn thing on an arc: a sliver of bone, a drop, a tooth
    def __init__(s, kind, ramp, x, y, up, vx, vu, vy=0, rest=7, **k): s.kind, s.ramp, s.n = kind, ramp, random.randrange(4); super().__init__({}, x, y, up, vx, vy, vu, rest=rest, **k)
    def draw(s, sc):
        if s.lie > s.rest: return
        q = FLY[s.kind][(s.n + (s.t - s.lie) // 3) % 4]; p = {a: s.ramp[min(len(s.ramp) - 1, (s.t - s.lie) // 9 + (i > 1))] for i, a in enumerate(q)} if s.lie < s.rest * .6 else {a: s.ramp[-1] for a in q[:2]}
        if s.down: p = {(a, b // 2): v for (a, b), v in p.items()}
        sc.put(Cell(rim(p, 'w' if s.ramp[-1] != 'b' else 'n') if s.lie < 4 else p, True), s.x, s.y, lift=s.up, shadow=False, z=s.z)
def rim(px, e='k'): return {**{(x + a, y + b): e for x, y in px for a, b in N4}, **px}
def chips(c, l, x, y, up, n=5, way=0, power=2.2, lift=2.0, spread=50, z=2):
    kinds = ((('sliver', 'Wsou'),), (('drop', 'rrw'), ('tooth', 'Wse'), ('drop', 'rrw')), (('sliver', 'Wyyb'),))[l - 1]
    for i in range(n): a = math.radians(way + random.uniform(-.5, .5) * spread); p = power * random.uniform(.5, 1.2); k = kinds[i % len(kinds)]; c.pieces.append(Fly(*k, x, y + random.uniform(-1, 1), max(0, up), math.cos(a) * p, lift * random.uniform(.4, 1.2) - math.sin(a) * p * .5, random.uniform(-.3, .3), z=z, g=.24))
def wisp(c, x, y, up, vx=0, life=20, size=1.0, z=2, vu=.5):         # cold light that lets go of the bone: a drop with a bent tail, it thins and tears
    t0 = c.t; sd = random.random() * 6
    def d(sc, t):
        k = t - t0; q = k / life
        if q >= 1: return
        H = 7 * size * min(1, .4 + q * 4) * (1 - q * .4); px = {}
        for r in range(round(H) + 1):
            m = r / max(1, H); w = 1.7 * size * math.sin(min(1, .25 + m * 1.1) * math.pi) ** .8 * (1 - q * .7) if m < .7 else .3; o = math.sin(k * .5 + sd - r * .6) * m * 1.7
            if q > .5 and abs(m - .5) < (q - .45) * .6: continue
            for i in range(-3, 4):
                if abs(i) <= w: px[round(o) + i, -r] = 'W' if m < .4 and abs(i) < w * .6 and q < .5 else 'y' if m < .65 and q < .7 else 'b'
        sc.put(Cell(rim(px, 'n') if q < .75 else px, True), x + vx * k * (1 - q * .4), y, lift=up + vu * k, shadow=False, z=z)
    c.each.append(d)
def burst_(c, l, x, y, up, way=0, size=1.0, z=5):         # the blow itself where it lands: 1 bone cracks open, 2 two rows of teeth shut, 3 cold light breaks out in shards
    t0 = c.t; sd = random.randrange(50); u, v = math.cos(math.radians(way)), math.sin(math.radians(way))
    def d(sc, t):
        k = t - t0
        if k > 5: return
        px = {}; R = (5, 9, 11, 11, 10, 8)[k] * size
        if l == 2:
            size_ = size * .72; gap = (8, 6.5, 4.5, 3.2, 3.8, 5.5)[k]
            for sg in (-1, 1):
                for i in range(-3, 4):
                    h = (5.4 - abs(i) * .7) * size_ * (1 if k < 4 else .6); cx = i * 3.2 * size_
                    for j in range(round(h) + 1):
                        w = 1.7 * (1 - j / (h + 1)) * size_
                        for e in range(-1, 2):
                            if abs(e) <= w: a, b = cx + e, sg * (gap * .8 + h - j - i * i * .3 * size_ + 1); px[round(a * u - b * v), round(a * v + b * u)] = ('W' if e < 1 else 'e') if k < 4 else 'r'
        else:
            for i in range(9 if l == 3 else 7):
                a = i / (9 if l == 3 else 7) * math.tau + noise2(i, sd) * .7; L = R * (.55 + .9 * noise2(i, sd + 9)) * (1.25 if math.cos(a - math.radians(way)) > .3 else .8); s0 = max(0, (k - 2.2) / 3.4) * L
                r = s0
                while r < L:
                    w = (1.9 if l == 1 else 1.5) * (1 - r / L) * (1 if k < 4 else .6); e = -w
                    while e <= w: px[round(math.cos(a) * r - math.sin(a) * e), round((math.sin(a) * r + math.cos(a) * e) * .85)] = ('W' if r < L * .5 and k < 3 else 's' if r < L * .8 else 'o') if l == 1 else ('W' if r < L * .55 and k < 4 else 'y' if r < L * .85 else 'b'); e += .5
                    r += .5
        sc.put(Cell(rim(px, 'w' if l < 3 else 'n'), True), x, y + 4, lift=up, shadow=False, z=z)
    c.each.append(d); chips(c, l, x, y, up, round((4, 4, 3)[l - 1] * size), way, 2.6, 2.2, 90)
    if l == 3: [wisp(c, x + random.uniform(-7, 7), y, up + random.uniform(-3, 5), math.cos(math.radians(way)) * random.uniform(.2, 1.4), 18, 1, 3) for _ in range(round(2 * size))]
def quake(c, l, x, y, size=1.0, puffs=True):                     # a great weight comes down: clods in a torn crown, dust low to both sides, the level's mark
    mark(c, l, x, y, c.me.f, size); c.thud(x, y, .8 * size); t0 = c.t; sd = random.randrange(50); tones = ('uwg', 'uwr', 'ybn')[l - 1]
    def d(sc, t):
        k = t - t0
        if k > 9: return
        px = {}
        for i in range(-4, 5):
            a = i / 4 * 1.25; L = (6, 11, 14, 15, 14, 12, 10, 8, 6, 4)[k] * size * (.6 + .6 * noise2(i, sd)); bx = i * 3.2 * size * (1 + k * .06); s0 = max(0, (k - 3) / 7) * L; r = s0
            while r < L:
                w = 2.0 * size ** .5 * (1 - r / L); e = -w
                while e <= w: px[round(bx + math.sin(a) * r + e), round(-r * math.cos(a) * .85 + (k > 4) * (k - 4) * .8)] = (tones[0] if e < 0 else tones[1]) if r < L * .75 else tones[2] if l < 3 else 'W'; e += .5
                r += .5
        sc.put(Cell(rim(px, 'k' if l < 3 else 'n'), True), x, y - 1, shadow=False, z=-1)
    c.each.append(d); [c.puff(x + sg * 11 * size, y, 3, 5 * size ** .5, 'Wyyb' if l == 3 else 'sssu' if l == 1 else 'eeuw', 15, vx=sg * 1.4, z=2) for sg in (-1, 1) if puffs]
class Mob(Foe):                                      # the shared foe, but a blow rocks it, scrap flies clear, and each keeps 18 px of its own
    lv = 0; pin = None; aloft = False
    def nears(s, gap=20, speed=.5, dy=0): s.way = lambda: (s.c.me.x + (gap if s.x > s.c.me.x else -gap), s.c.me.y + dy); s.speed = speed; return s
    def took(s, l, vx=1.5, up=0, way=0, size=1.0, vy=0, stun=16, spin=0, high=None):
        if s.hidden: return
        s.hit(vx, vy, up, stun, spin, scrap=False); burst_(s.c, l, s.x - (4 if vx > 0 else -4), s.y + 1, (s.high if high is None else high) + s.lift, way, size); s.lv += max(-.2, min(.2, vx * .07)); s.sq = .85
        if s.big: s.vx = vx * .45; s.c.burst('steel', s.x, s.y + 1, s.high + 6, 2, 1.8, 0 if vx > 0 else 180, 90, lift=2, shape='shard', rest=20, streak=0, life=22)
    def tick(s):
        if s.pin:
            q = s.pin(); s.flash -= 1; s.stunned = 9
            if q: s.x, s.y, s.lift = q
            return
        if s.aloft: s.vu = 0; s.vx *= .6
        elif s.lift > 6 and abs(s.vu) < 1.5: s.vu += .2
        super().tick(); s.vu = 0 if s.aloft else s.vu; s.lean += s.lv; s.x = min(158, s.x) if s.vx > .5 and s.x < 176 else max(10, s.x) if s.vx < -.5 and s.x > 0 else s.x
        if s.vu > 1.5 and s.lift > 4 and not s.hidden and s.c.t % 2 == 0: streak(s.c, s.c.me.level, s.x, s.y, s.lift, s.vu)
        s.lv = (s.lv - s.lean * .22) * .74; s.sq += (1 - s.sq) * .3; s.lean = 0 if abs(s.lean) < .02 and abs(s.lv) < .01 else s.lean
        if s.lift <= 0 and not s.hidden:
            for o in s.c.foes:
                d = s.x - o.x; m = 18 + 5 * (s.big or o.big)
                if o is not s and not o.hidden and o.lift < 6 and abs(d) < m and abs(s.y - o.y) < 9: s.x += (1 if d > 0 or (d == 0 and id(s) > id(o)) else -1) * min(1.0, (m - abs(d)) * .3) * (.3 if s.big else 1)
    def wreck(s, power=2.0, n=9, way=0):
        if s.hidden: return
        k = len(s.c.pieces); s.stunned = 0; s.sq = 1; s.lean = 0; shatter(s.c, s, min(n, 8), power, None, 1.9, 13, 3, way); s.c.burst('ember', s.x, s.y, s.high + s.lift, 8, 2.4, lift=1.5, life=15)
        for p in s.c.pieces[k:]: p.up += s.lift; p.z = -1 if abs(p.x - s.c.me.x) < 14 else 0
def flung(vx=5, up=2.6, l=1, size=1.0, way=-25): return lambda f: f.took(l, vx * f.c.me.f, up, way if f.c.me.f > 0 else 180 - way, size, spin=14 * f.c.me.f)
class Beast(Bone):                                   # his blows: what the drawn bone meets on its way is hit, once a blow
    fn = None
    def tick(s):
        super().tick(); c = s.c
        if s.level == 3 and s.held and s.ch and not s.hidden:
            if c.t % 5 == 0: k = random.choice((3, 5, 7, 9, 12)); a, h, n = s.ch[min(k, s.N)]; wisp(c, a, s.y + (n - s.y * 4) * .25, h + 1, random.uniform(-.15, .15), 18, .7)
            a, h, n = s.ch[-1]
            if h < 7 and abs(s.cv[-1][0]) > 1 and c.t % 4 == 0: x, y = a, s.y + (n - s.y * 4) * .25; lies(c, x, y + random.uniform(-1.2, 1.2), furrows(random.randrange(99), 1, .5, ((0, random.uniform(-2, 2), -9, 9, 1.5),), 'nbg'), 34)
            s.gape = .3 + .3 * math.sin(c.t * .12) if not s.cut else 1
        if s.level < 3 and s.held and not s.hidden and c.t % (23, 13)[s.level - 1] == 0: x, y, h = s.tip(s.reach * (.5, .85)[s.level - 1]); c.pieces.append(Fly('sliver' if s.level == 1 else 'drop', 'sou' if s.level == 1 else 'rrw', x, y + 1, h - 2, random.uniform(-.3, .3), .3, z=2, rest=16))
        if s.cut and s.fn and s.held:
            pts = [(w[1] + w[3][0] * r, w[2] - s.y + w[3][1] * r, w[3][2] * r) for w in s.way if s.c.t + 1 - w[0] < 2 for r in (s.reach * .35, s.reach * .7, s.reach + (7 if s.st == 2 else 1))] if s.level < 3 else [(a, -h + (n - s.y * 4) * .25, n - s.y * 4) for a, h, n in s.ch[3:]]
            for f in c.foes:
                if f.hidden or f in s.met: continue
                if any(abs(px - f.x) < f.w + 3 and abs(s.y + v * .25 - f.y) < 10 and -4 < (-py + v * .25) - f.lift < f.high * 2 + 5 for px, py, v in pts): s.met.append(f); s.fn(f)
    def swing(s, fn, *ks): s.fn, s.met = fn, []; yield from s.play(*ks); s.fn = None
    def snap(s, n=6):                                # the bone gives: what is broken off it flies, he turns what is left about in his teeth
        x, y, h = s.tip(s.reach * .8); chips(s.c, s.level, x, y, h, n, 0 if s.f > 0 else 180, 2.4, 2.4, 120); s.c.pieces.append(Fly('sliver', 'Wsou' if s.level == 1 else 'Weeu' if s.level == 2 else 'Wyyb', x, y, h, s.f * 1.5, 3, z=2))
    def sharper(s, to=None):
        was = s.st; s.st = min(2, s.st + 1) if to is None else to
        if s.st != was: s.snap(5); s.pulse = 6
# ---- his poses: what the neck throws, the back starts
COIL = P(tilt=4, twist=-34, chest=(3, -3, -2), head=(3, -2, 0), squat=2, rh=(9, 4, 2), lh=(6, 9, 2), rf=(5, -8, 0), lf=(5, -2, 0), jaw=.3, tail=(3, 4))
THROW = P(tilt=10, twist=30, chest=(-3, 4, -2), head=(-3, 3, -1), rh=(7, 13, 2), lh=(9, 5, 2), rf=(5, -10, 0), lf=(5, -3, 0), jaw=.3, tail=(5, -5))
COIL2 = P(tilt=2, twist=34, chest=(-4, -2, -1), head=(-4, -1, 1), squat=1, rh=(6, 10, 2), lh=(9, 3, 2), rf=(5, -4, 0), lf=(5, -8, 0), jaw=.3, tail=(3, -4))
THROW2 = P(tilt=8, twist=-28, chest=(4, 4, -1), head=(4, 3, 0), rh=(9, 5, 2), lh=(7, 14, 2), rf=(5, -3, 0), lf=(5, -10, 0), jaw=.3, tail=(5, 5))
REAR = P(tilt=-38, chest=(0, -2, 1), head=(0, -3, 2), pitch=-25, rh=(8, 8, 15), lh=(8, 9, 18), rf=(5, -3, 0), lf=(5, -7, 0), jaw=.3, mane=1.5, tail=(-2, 0))
SLAM = P(tilt=20, chest=(0, 4, -6), head=(0, 4, -5), pitch=20, squat=4, rh=(9, 11, 2), lh=(9, 12, 2), rf=(5, -9, 0), lf=(5, -6, 0), jaw=.4, tail=(9, 0))
CROUCH = P(tilt=9, squat=6, chest=(0, -5, -5), head=(0, -3, -2), rh=(8, 8, 2), lh=(8, 9, 2), rf=(6, -3, 0), lf=(6, -1, 0), jaw=.3, tail=(2, 0), mane=1.4)
STAB = P(BOUND, jaw=.3, head=(0, 4, 0))
DUG = P(tilt=12, squat=5, chest=(0, 2, -7), head=(0, 2, -4), rh=(11, 11, 2), lh=(11, 12, 2), rf=(8, -8, 0), lf=(8, -6, 0), jaw=.3, tail=(5, 0), mane=1.4)
GNAW = P(tilt=14, squat=4, chest=(0, 1, -6), head=(0, 1, -4), pitch=15, rh=(4, 17, 3), lh=(4, 14, 3), rf=(7, -7, 0), lf=(7, -5, 0), jaw=.3, tail=(2, 0), mane=1.8)
def side1(me, fn, go=8, n=7):                        # from his near side across, flat and low
    me.c.dust(me.x - 6 * me.f, me.y, 5, me.f); yield from me.play(BK(COIL, n, 118, 44, -3, 'both', roll=70, slack=0))
    yield from me.swing(fn, BK(THROW, 4, -58, -16, go, 'line', True, 'both', roll=80, slack=0)); yield from me.play(BK(THROW, 4, -84, -8, 2))
def side2(me, fn, go=8, n=6):                        # back again from the far side, rising
    yield from me.play(BK(COIL2, n, -118, -26, -1, 'both', roll=-60, slack=0)); yield from me.swing(fn, BK(THROW2, 4, 58, 40, go, 'line', True, 'both', roll=-80, slack=0)); yield from me.play(BK(THROW2, 4, 78, 44, 1))
def chop(me, fn, go=10, n=8, size=1.0):              # up on his hind legs, the bone goes over his head and down
    yield from me.play(BK(REAR, n, 0, 142 if me.level < 3 else 112, -2, 'both', roll=0, slack=0), BK(REAR, 2, 0, 150 if me.level < 3 else 118)); yield from me.swing(fn, BK(SLAM, 4, 0, -26, go, 'into', True, 'into', slack=0)); x, y, h = me.tip(); quake(me.c, me.level, x, me.y + 2, size); me.c.stop = 2; yield from me.play(BK(SLAM, 5, 0, -26))
def lunge(me, fn, far=30, n=6, air=5, land=True):    # a long flat leap, the bone straight before him: what stands in its line is run through
    i = me.level - 1; far = max(8, min(far, (122, 112, 88)[i] - me.x if me.f > 0 else me.x - (40, 48, 66)[i])); yield from me.play(BK(CROUCH, n, 6, 10, -4, 'both', roll=0, slack=0)); me.c.dust(me.x - 8 * me.f, me.y, 9, me.f); me.solid = False
    me.c.burst('dirt', me.x - 8 * me.f, me.y, 1, 8, 2.4, 180 if me.f > 0 else 0, 50, lift=1.8, shape='chip', rest=20, glow=False)
    yield from me.swing(fn, BK(STAB, 2, 0, -3, far * .3, 'line', True, lift=5, slack=0), BK(STAB, air, 0, -4, far * .6, 'line', True, lift=4), BK(LANDED, 2, 0, -6, far * .1, 'line', True, lift=0)); me.solid = True
    if land: me.c.dust(me.x + 8 * me.f, me.y, 9, -me.f); mark(me.c, me.level, me.x + 4 * me.f, me.y + 2, me.f); yield from me.play(BK(LANDED, 4, 0, -10, 4))
def a_hit(me, sharpen=True):                         # the rule of a: blunt it throws them, chipped it cuts, sharp it goes through; each hit that lands sharpens
    st, l = me.st, me.level
    def fn(f):
        w = 0 if me.f > 0 else 180
        if f.big and st < 2: f.took(l, 3 * me.f, 0, w, .8, high=20); me.az -= 0
        elif st == 0: f.took(l, 4.4 * me.f, 2.2, w - 25 * me.f, 1, spin=16 * me.f, stun=24)
        elif st == 1: f.took(l, 2.6 * me.f, 0, w, 1); slashmark(me.c, f, 24 * me.f, 13)
        else: f.took(l, 1.5 * me.f, 0, w, 1.25, high=16 if f.big else None); thrust_(me.c, l, f, me.f)
        f.hp -= (1, 2, 4)[st]
        if f.hp <= 0 and not f.big: f.wreck(2.4, way=me.f * 1.5)
        if sharpen: me.sharper()
    return fn
def thrust_(c, l, f, way):                           # run through: the spike's own light comes out at the back
    t0 = c.t; pal = ('Wso', 'Wer', 'Wyb')[l - 1]; big = f.big
    def d(sc, t):
        k = t - t0
        if k > 5: return
        px = {}; L = (12, 22, 25, 25, 24, 22)[k]; s0 = max(0, k - 2) * 7
        for i in range(s0, L + 1):
            for j, (sl, w0) in enumerate(((0, 2.6), (.34, 1.4), (-.34, 1.4))):
                m = i / L; w = w0 * (1 - m) ** .8 * min(1, m * 6 + .3); L2 = 1 if j == 0 else .7
                if m > L2: continue
                e = -w
                while e <= w: px[round((i + 3) * way), round(i * sl + e)] = pal[0] if m < .55 else pal[1] if m < .8 else pal[2]; e += .5
        sc.put(Cell(rim(px, 'w' if l < 3 else 'n'), True), f.x, f.y + 3, lift=f.lift + (16 if big else 9), shadow=False, z=4)
    c.each.append(d)
HX = (36, 36, 50)                                    # where he stands: the spine behind him needs the room
def stub(me): me.snap(8); me.st = 3; me.pulse = 0    # the point is gone: a stump, and it stays one till he has turned it round
def mend(me):                                        # 1 and 2: thrown up with a jerk of the head, it turns over, he has it by the other end. 3: the light runs down the spine and stands up as horns
    c = me.c; l = me.level
    if l < 3:
        yield from me.play(BK(P(CROUCH, squat=3), 3, 10, -30, 0, 'both', roll=0)); up = P(REAR, tilt=-16, pitch=-30, jaw=.8, rh=(7, 9, 5), lh=(7, 10, 6))
        for i in range(10):
            k = (i + 1) / 10; me.calm = False; me.p = me.p.mix(up, .5); me.hop = 15 * 4 * k * (1 - k); me.az = 0; me.el = -30 + 360 * k + 14 * k
            if i == 5: me.st = 0
            if i % 2: x, y, h = me.tip(); streak_(c, l, me.x + me.mouth()[0], y, -me.mouth()[1] + me.hop, me.el, me.reach * .9)
            yield
        me.hop = 0; me.el = -16; m = me.mouth(); chips(c, l, me.x + m[0], me.y, -m[1], 3, -90, 1.2, 1.2, 120); yield from me.play(BK(P(DIP, squat=2), 2, AZ0[l - 1], EL0[l - 1] - 14))
    else:
        me.pulse = 9; yield from me.play(BK(P(CROUCH, squat=3), 5, 150, 0, 0, 'both', roll=0, slack=.8)); a, h, n = me.ch[-1]; me.st = 0; me.pulse = 6
        [wisp(c, a + d, me.y + 2, h + 4 + abs(d), d * .05, 20, 1.2, 3) for d in (-6, 0, 6)]; chips(c, 3, a, me.y + 2, h + 6, 4, -90, 1.6, 1.8, 120); yield from me.play(BK(P(REAR, tilt=-12, rh=None, lh=None), 4, 150, 14, slack=.6))
def snapped(me):                                     # the point meets the ground: it breaks there and a piece of it stays standing in the turf
    c = me.c; l = me.level; x, y, h = me.tip(); x = max(10, min(166, x)); stub(me); c.stop = max(c.stop, 2); c.jolt = 3; mark(c, l, x, me.y + 2, me.f, .8); t0 = c.t; f = me.f
    q = {k: v[0] for k, v in splat([((0, 2, 0), (-5 * f, -11, 0), 1.9, .4 if l < 3 else .5, RB[l - 1]['b'], 0)]).items() if k[1] <= 0}
    c.each.append(lambda sc, t: sc.put(Cell({(a, b + max(0, (t - t0 - 22) // 2)): v for (a, b), v in q.items() if b + max(0, (t - t0 - 22) // 2) <= 0}, True), x, me.y + 2, shadow=False, z=.5) if t - t0 < 44 else None); c.burst('dirt', x, me.y + 2, 1, 6, 1.8, lift=2, shape='chip', rest=18, glow=False)
def gnaw(me, n, upto=2, rain=None):                  # he lies over it, both paws on it, and grinds it down: a jerk of the head each 5 frames
    c = me.c; l = me.level; yield from me.play(BK(GNAW, 7, 14, 0, 0, 'both', roll=0, slack=0 if l < 3 else .25)); per = n // max(1, upto - me.st) if upto > me.st else n; t0 = 0
    for i in range(n):
        q = i % 5; w = Pose(GNAW); w.head = (1.5 * (1 if i % 10 < 5 else -1), 1 + (2 if q < 2 else -1), -4 + (2 if q < 2 else 0)); w.jaw = 1 if q < 2 else .3; w.pitch = 15 if q > 1 else 0; me.p = me.p.mix(w, .6); me.tremble = q == 2
        if q == 2:
            m = me.mouth(); x, h = me.x + m[0] + 7 * me.f, -m[1]; c.burst('spark' if l < 3 else 'soul', x, me.y + 1, h, 5 + l, 2.6, 0 if me.f > 0 else 180, 90, lift=1.8, life=12); chips(c, l, x, me.y + 1, h, 2 + (l > 1), -40 if me.f > 0 else 220, 2.4, 2.4, 60)
            if rain: rain(i)
        if (i + 1) % per == 0 and me.st < upto: me.sharper(); (i + 1) % per == 0 and keys.stage(me.st)
        yield
    me.tremble = 0
def come(c, me, gap=34, most=30):                     # low and still, a step at a time, till one is in reach
    d = lambda: min(((f.x - me.x) * me.f for f in c.foes if not f.hidden and (f.x - me.x) * me.f > 0 and abs(f.y - me.y) < 14 and f.lift <= 0), default=99); g = me.go(60 * me.f, speed=.9)
    for _ in range(most):
        if d() <= gap or next(g, 1) is not None: return
        yield
def home(me, y, x=None, speed=4.4):
    x = x or HX[me.level - 1]; leave(me.c)
    if abs(x - me.x) > 6: me.dir = 'right' if x > me.x else 'left'; yield from me.go(x - me.x, y - me.y, speed, run=True)
    me.y = y; me.dir = 'right'; yield from me.stand(16)
def a_light(l):
    c = Stage(176, 100); X = HX[l - 1]; me = Beast(c, X, 72, l); A = Mob(c, X + 62, 72, hp=4); B = Mob(c, X + 112, 75, hp=4); A.nears(28, .9); B.nears(74, .6); r = (32, 36, 40)[l - 1]; D = Mob(c, -30, 73); D.hidden = True
    def s():
        keys.say('blunt it only throws them, and chips'); yield from me.stand(6); yield from come(c, me, r); keys.tap('light'); yield from side1(me, a_hit(me), 5, 6); yield from me.settle(5)
        A.nears(46, 1.0); B.nears(66, 1.0); keys.say('hold: he gnaws it sharp, it stays sharp'); keys.press('light', 1); yield from gnaw(me, (20, 22, 24)[l - 1], 2, rain=(lambda i: [f.took(3, 2.4, 0, 0, .6, stun=8) for f in ahead(c, 50, 9)]) if l == 3 else None); keys.let('light'); yield from me.settle(5)
        keys.say('sharp: it goes right through'); A.nears(34, 1.6); B.nears(54, 1.6); yield from come(c, me, 40, 16); keys.tap('light')
        if l == 1: yield from lunge(me, a_hit(me), 16, 5, 2)
        else: yield from lunge(me, a_hit(me), 40, 6, 5)
        if l == 3 and not B.hidden: keys.tap('light'); yield from side2(me, a_hit(me), 2, 5)
        yield from me.settle(5); back(D, max(-8, me.x - 78), 73, 9); D.way = (me.x - 44, 73); D.speed = 2.2; me.dir = 'left'; keys.stick(-1); yield from me.stand(8)
        D.way = (-30, 73); D.speed = 3.2; keys.say('but a miss breaks the point off'); keys.tap('light'); yield from lunge(me, a_hit(me), max(8, min(26, me.x - 62)), 5, 3, land=False); yield from me.play(BK(LANDED, 2, 0, -34)); snapped(me); keys.stick(); yield from me.play(BK(LANDED, 6, 0, -20)); D.hidden = D.x < -14
        keys.say(('he turns it round: the blunt end again', 'he turns it round: the blunt end again', 'the light closes it: blunt horns again')[l - 1]); yield from mend(me); yield from me.settle(5); yield from home(me, 72)
    return film(c, s(), 250)
def back(f, x, y, hp=9, gap=None, speed=1.0):       # another of them comes in from the side
    f.hidden = False; f.hp = hp; f.x, f.y, f.vx, f.vy, f.stunned, f.lift, f.turn, f.spin, f.vu, f.pin = x, y, 0, 0, 0, 0, 0, 0, 0, None
    if gap: f.nears(gap, speed)
    return f
def meet_(c, me, gap=32, most=22, speed=2.2, run=False):       # he steps up till the bone will reach
    g = me.go(90 * me.f, speed=speed, run=run); d = lambda: min(((f.x - me.x) * me.f for f in c.foes if not f.hidden and (f.x - me.x) * me.f > 0 and abs(f.y - me.y) < 12), default=99)
    for _ in range(most):
        if d() <= gap or me.x * me.f > (122 if me.f > 0 else -44) or next(g, 1) is not None: return
        yield
def whirl(me, turns, fn, per=10, end=None):          # all fours dug in, head and bone go round, he with them; the clods fly
    c = me.c; me.fn, me.met = fn, []; s0 = me.p.spin
    for i in range(round(turns * per)):
        k = (i + 1) / (turns * per); a = 360 * turns * EASE['both'](k) if turns < 2 else 360 * turns * (k ** 1.25); q = Pose(DUG); q.spin = -a % 360 if me.f > 0 else a % 360; me.p = q; me.az, me.el, me.slack, me.cut = 50, -4 + 5 * math.sin(i * .5), 0, True; me.roll = 80
        if i % per == per // 2: me.met = []
        if i % 2 == 0: b = random.uniform(0, math.tau); c.burst('turf', me.x + math.cos(b) * 11, me.y + math.sin(b) * 4, 1, 2, 2.0, math.degrees(b), 40, lift=1.8, shape='leaf', rest=14, glow=False)
        if i % 5 == 0: c.dust(me.x + math.cos(i) * 12, me.y + 2, 6, 1 if math.cos(i) > 0 else -1)
        yield
    me.cut = False; me.fn = None; me.p = Pose(me.p, spin=0)
def a_heavy(l):
    c = Stage(176, 100); X = HX[l - 1]; me = Beast(c, X, 76, l); A = Mob(c, X + 48, 76, hp=9); B = Mob(c, X + 84, 78, hp=9); A.nears(28, .9); B.nears(60, .6); r = (32, 36, 40)[l - 1]
    def s():
        keys.say('two hits make it sharp'); yield from me.stand(4); yield from come(c, me, r, 14); keys.tap('light'); yield from side1(me, a_hit(me), 4, 5); B.nears(28, 2.0); yield from come(c, me, r, 14); keys.tap('light'); yield from side2(me, a_hit(me), 3, 5); yield from me.settle(4)
        row = [f for f in c.foes if not f.hidden]
        for i, f in enumerate(sorted(row, key=lambda f: f.x)): f.way = None; f.y = lerp(f.y, me.y, .6); f.vx = 0
        keys.say(('heavy: through all of them, it breaks', 'heavy: through, and the teeth shut behind', 'heavy: through, and the points stand up')[l - 1]); keys.tap('heavy'); hit = a_hit(me, False); got = []
        def through(f): f.hp = 1 if l == 1 else 9; hit(f); got.append(f); f.stunned = 30; f.vx *= .3; c.stop = max(c.stop, 1)
        x0 = me.x; yield from lunge(me, through, 74, 7, (6, 6, 7)[l - 1], land=False); me.c.dust(me.x + 8 * me.f, me.y, 9, -me.f); stub(me); c.stop = 2; yield from me.play(BK(LANDED, 3, 0, -8, 2))
        if l == 2: [(burst_(c, 2, f.x, f.y + 2, 9, 90, 1.5, -9 if abs(f.x - me.x) < 24 else 5), f.wreck(2.4)) for f in got]; c.jolt = 4
        if l == 3: thorns(c, 3, x0 + 16, me.y + 1, me.f, 6, 13, lambda f: (f.took(3, 0, 2, -90, 1), f.wreck(2.4)))
        yield from me.play(BK(LANDED, 5, 0, -10)); keys.say('blunt again. hold heavy: he whirls it'); yield from mend(me); me.dir = 'left'; T = [back(Mob(c, 0, 0), x, y, 9, 25, 1.7) for x, y in ((-6, 75), (188, 79), (10, 81))[:1 + l if l < 3 else 3]]
        yield from me.go(88 - me.x, speed=2.8) if me.x > 92 else wait(1); keys.press('heavy', l); yield from me.play(BK(DUG, 6, 50, 20, 0, 'both', slack=0, roll=80))
        def round_(f): v = 1 if f.x > me.x else -1; f.took(l, 6 * v, 2.2, 0 if v > 0 else 180, 1, spin=14 * v, stun=20); me.st < 2 and me.sharper(); f.hp -= 4; f.hp <= 0 and f.wreck(2.4, way=2 * v)
        for i in range(l): keys.stage(i + 1); yield from whirl(me, 1, round_, (13, 11, 9)[l - 1])
        keys.let('heavy'); keys.say('let go: down it comes, and breaks'); me.dir = 'right'; X2 = lambda: me.tip()[0]
        yield from chop(me, a_hit(me, False), 3, 5, (.8, 1.2, 1.4)[l - 1]); x = X2(); snapped(me)
        if l == 3: thorns(c, 3, me.x + 26, me.y + 2, 1, 4, 13, lambda f: (f.took(3, 0, 2, -90, 1), f.wreck(2.4))); thorns(c, 3, me.x - 22, me.y + 2, -1, 3, 13, lambda f: (f.took(3, 0, 2, -90, 1), f.wreck(2.4)))
        yield from me.play(BK(SLAM, 6, 0, -20)); yield from mend(me); yield from me.settle(4); yield from home(me, 76)
    return film(c, s(), 270)
def streak(c, l, x, y, up, v):                       # the air torn behind a thing thrown up: three bent strokes that thin from below
    t0 = c.t; pal = ('su', 'er', 'yb')[l - 1]; f = random.choice((-1, 1))
    def d(sc, t):
        k = t - t0
        if k > 5: return
        px = {}
        for j, L in ((-5, .7), (0, 1.1), (5, .8)):
            n = round(v * 2.2 * L * (1 - k / 7))
            for i in range(n): px[j + round(f * math.sin(i * .4 + j) * .8), 4 + i] = pal[0] if i < n * .5 else pal[1]
        sc.put(Cell(px, True), x, y, lift=up, shadow=False, z=-1)
    c.each.append(d)
# ---- b head and paws: bone and paws keep a foe in the air by turns, each touch throws it higher; the bone brings it down as hard as it flew high
DIP = P(tilt=16, squat=4, chest=(0, 1, -5), head=(0, 1, -5), pitch=15, rh=(8, 9, 2), lh=(8, 10, 2), rf=(5, -7, 0), lf=(5, -4, 0), jaw=.3, tail=(6, 0))
TOSS = P(tilt=-26, chest=(0, 2, 2), head=(0, 1, 4), pitch=-30, rh=(9, 9, 8), lh=(9, 10, 9), rf=(5, -6, 0), lf=(5, -2, 0), jaw=.3, tail=(-3, 0), mane=1.5)
PAW_W = P(tilt=2, twist=-34, squat=2, rh=(10, -4, 3), lh=(8, 9, 2), chest=(0, -1, -2), rf=(5, -8, 0), lf=(5, -2, 0), jaw=.3, tail=(4, 4))
PAW = P(tilt=-30, twist=34, rh=(1, 14, 31), lh=(9, 3, 8), chest=(0, 3, 2), head=(3, -2, 0), pitch=-15, rf=(5, -8, 0), lf=(5, 0, 0), jaw=.3, mane=1.5)
PAW2_W = P(tilt=-6, twist=30, lh=(10, -2, 6), rh=(6, 9, 8), chest=(0, 0, 0), rf=(5, -5, 0), lf=(5, -6, 0), jaw=.3, tail=(4, -4))
PAW2 = P(tilt=-32, twist=-34, lh=(1, 14, 31), rh=(9, 3, 10), chest=(0, 3, 3), head=(-2, -2, 0), pitch=-15, rf=(5, 0, 0), lf=(5, -8, 0), jaw=.3, mane=1.8)
TOP = (19, 30, 41, 48)                              # how high each touch sends it
def rise(gain): return math.sqrt(2.25 + .84 * max(0, gain - 5))
def lifts(me, top, n=0): return lambda f: (f.took(me.level, .9 * me.f if not f.lift else .25 * me.f, rise(top - f.lift), -80, .8 + n * .12, stun=60, spin=(9 + 4 * n) * me.f), setattr(f, 'way', None)) if not f.big else f.took(me.level, 2 * me.f, 0, -60, .9, high=20)
def scoop(me, top, n=0, go=7, w=6, jump=0):
    top -= 5 * (me.level == 3 and n > 0); e = 82 if me.level < 3 else 30 if n == 0 else 12; yield from me.play(BK(DIP, w, 24, -62 if n == 0 else -30, 1, 'both', roll=0, slack=0)); n == 0 and me.c.dust(me.x + 12 * me.f, me.y, 6, me.f); yield from me.swing(lifts(me, top, n), BK(TOSS, 3, 0, e, go, 'line', True, 'both', slack=0, lift=jump)); yield from me.play(BK(TOSS, 2, 0, e + 14, slack=0 if me.level < 3 else .2, lift=0))
def claw_up(me, top, n=0, left=False, go=5, w=4, jump=0):
    a, b, hand = (PAW2_W, PAW2, 'l') if left else (PAW_W, PAW, 'r'); me.thick = 1.5; me.tone = ('Wso', 'Wer', 'Wyb')[me.level - 1]; az = 150 if me.level == 3 else -100 if left else 100
    yield from me.play(BK(a, w, az, 10 if me.level == 3 else 30, 1, 'both', slack=.9 if me.level == 3 else None)); k = lifts(me, top, n)
    yield from me.play(BK(b, 2, go=go, how='line', smear=hand, lift=jump))
    for f in ahead(me.c, 36, 12): (k(f) if not f.big else f.took(me.level, 2 * me.f, 0, 0 if me.f > 0 else 180, .8, high=20)) if f.lift > 0 or f.big else None
    yield from me.play(BK(b, 2, go=1, smear=hand), BK(b, 2, lift=0))
def leap_up(me, top, n):                              # 3: after it with a bound, both paws at once
    me.solid = False; me.thick = 1.8; me.tone = 'Wyb'; yield from me.play(BK(CROUCH, 4, 150, 0, 1, 'both', slack=.9)); me.c.dust(me.x, me.y, 7, me.f); up = P(tilt=-44, rh=(5, 11, 32), lh=(5, 12, 33), chest=(0, 2, 3), pitch=-35, jaw=1, rf=(5, -12, -2), lf=(5, -9, 0), mane=1.8)
    yield from me.play(BK(P(up, tilt=-20, rh=(8, 2, 10), lh=(8, 2, 12)), 2, how='line', lift=10), BK(up, 2, go=4, how='line', smear='rl', lift=19)); [lifts(me, top, n)(f) for f in ahead(me.c, 36, 12) if f.lift > 0]; yield from me.play(BK(up, 2, go=1, smear='rl', lift=18), BK(LANDED, 4, how='into', lift=0)); me.solid = True; me.c.dust(me.x, me.y, 7, -me.f)
def apex(me, f, most=16):                             # under it, eyes on it, till it hangs at the top of its flight
    for _ in range(most):
        d = f.x - me.x - 21 * me.f; me.x += max(-2.2, min(2.2, d * .35))
        if f.hidden or f.lift <= 0 or f.vu < .7: return
        yield
def spike(me, f, n, w=5, throw=True):                            # up after it: the bone meets it where it hangs, and both come down as one
    c = me.c; l = me.level; me.solid = False; c.dust(me.x, me.y, 8, me.f); f.aloft = True; f.spin *= .3; node = 6; tip = lambda: (lambda q: (q[0], q[1]))((me.ch[node][0], me.ch[node][1]) if l == 3 and me.ch else me.tip(me.reach * .9)[::2])
    lift = max(0, min(26 if l < 3 else 5, f.lift + 9 - (42, 47, 46)[l - 1])); go = (f.x - me.x) * me.f - (24, 30, 28)[l - 1]; yield from me.play(BK(REAR, w, 0, 120 if l < 3 else 105, go, 'out', roll=0, lift=lift, slack=0)); q = REAR.mix(SLAM, .3); me.fn, me.met = (lambda g: None), []
    yield from me.play(BK(q, 2, 0, (42, 38, 30)[l - 1], 0, 'line', True, 'line', lift=lift, slack=0)); f.aloft = False; f.spin = 0; x, h = tip(); ox, oh = f.x - x, f.lift - (h - 9); burst_(c, l, f.x, me.y + 2, f.lift + 9, 60, 1 + .1 * n); c.stop = 2; t0 = c.t
    f.pin = lambda: (lambda k, p: (min(162, max(14, p[0] + ox * k)), me.y + 1, max(0, p[1] - 9 + oh * k)))(max(0, 1 - (c.t - t0) / 5), tip()); f.sq = .8
    yield from me.play(BK(SLAM, 5, 0, -34 if l < 3 else -12, 4, 'into', True, 'into', lift=0, slack=0)); me.fn = None; f.pin = None; f.lift = 0; f.vx = f.vu = 0; me.solid = True
    size = .75 + .25 * n; quake(c, l, f.x, me.y + 2, size); burst_(c, l, f.x, me.y + 2, 6, -90, .8 + .2 * n); c.stop = 1 + min(2, n); f.wreck(1.4 + .5 * n); way = me.f
    if l == 3: [quake(c, 3, f.x + d * way, me.y + 2 + e, .7) for d, e in ((-15, 5), (24, -3))]
    for g in c.foes:
        d = g.x - f.x
        if not g.hidden and g is not f and abs(d) < 18 + 15 * size and abs(g.y - me.y) < 14: s_ = 1 if d > 0 else -1; g.took(l, (1.8, 3.4, .8)[l - 1] * s_, (0, 2.6, 5.0 if throw else 1.5)[l - 1], (0 if d > 0 else 180, 0 if d > 0 else 180, -90)[l - 1], (.6, .9, 1)[l - 1], spin=(0, 14, 10)[l - 1] * s_, stun=30)
    yield from me.play(BK(SLAM, 4 + n, 0, -30 if l < 3 else -10))
def juggle(me, f, n, say=True):                       # n touches, bone and paw by turns, each at the top of its flight
    for i in range(n):
        if i: yield from apex(me, f)
        if say: keys.tap('light')
        was = f.hits; low = f.lift
        yield from (scoop(me, TOP[i], i, 4 if i == 0 else 1, 6 if i == 0 else 3, 0 if i == 0 else 4) if i % 2 == 0 else leap_up(me, TOP[i] - 6, i) if i == 3 else claw_up(me, TOP[i], i, False, 2, 3, 0 if me.level < 3 else 3))
        if beast.DRY is None and (f.hits == was or f.lift <= 0): print(f'juggle {i}: hits {f.hits - was} low {low:.0f} lift {f.lift:.0f} dx {f.x - me.x:.0f}')
    yield from apex(me, f)
def weave(me, n, side=11):                            # left and right through them in flat bounds, the head thrown to the other side each time
    c = me.c; y0 = me.y
    for i in range(n):
        s_ = 1 if i % 2 == 0 else -1; far = min(30, 146 - me.x) if me.f > 0 else min(30, me.x - 30); b = BOUND if me.level < 3 else Pose(BOUND, rf=(6, -14, 9), lf=(6, -16, 9)); keys.stick(me.f, s_)
        def fn(f, s_=s_): f.took(me.level, 1.2 * me.f, 0 if f.big else 3.6, -60, .8, spin=12 * me.f, stun=30, vy=-s_ * .6)
        c.dust(me.x - 6 * me.f, me.y, 6, me.f); yield from me.play(BK(COIL if s_ > 0 else COIL2, 3, 110 * s_, 24, 2, 'both', roll=70 * s_, slack=0))
        yield from me.swing(fn, BK(Pose(b, jaw=.3), 3, 20 * s_, -4, far * .55, 'line', True, side=y0 + s_ * side * .5 - me.y, lift=6), BK(THROW if s_ > 0 else THROW2, 3, -80 * s_, 10, far * .45, 'line', True, side=0, lift=0)); mark(c, me.level, me.x, me.y + 1, me.f, .6)
    keys.stick()
class Toss:                                          # the bone high in the air, turning; its shadow on the grass tells where it comes down
    def __init__(s, me, n, top=46): s.me, s.n, s.top, s.t = me, n, top, 0; m = me.mouth(); s.x0, s.h0 = me.x + m[0], -m[1]; me.held = False; me.c.each.append(s.draw); me.loose = True; me.rest = Pose()
    def draw(s, sc, t):
        me = s.me
        if me.held: return
        s.t += 1; k = min(1, s.t / s.n); h = s.h0 + 4 * s.top * k * (1 - k); x = s.x0 + (me.x + me.f * 17 - s.x0) * k; a = s.t * (24, 21, 17)[me.level - 1]
        if beast.DRY is not None: return
        if me.level < 3: q = bonepx(me.level, me.st, 0, round(a / 10) * 10 % 360, 0, 90)
        else: r = math.radians(a); N = me.N; q = me.chainpx([(me.x + math.cos(r + i * .3) * (4 + i * 1.5) * (1 if i else 0), 30 + math.sin(r + i * .3) * (4 + i * 1.5), me.y * 4) for i in range(N + 1)]); q = {(u, v + 30): c for (u, v), c in q.items()}
        R = 6 + (me.level > 2) * 4; sc.flat(Cell({(u, v): 'g' for u in range(-R, R + 1) for v in range(-2, 3) if (u / R) ** 2 + (v / 2.4) ** 2 <= 1}), x, me.y + 2); sc.put(Cell({p: c[0] for p, c in q.items()}, True), x, me.y, lift=h, shadow=False, z=3)
        if s.t % 2 == 0: b = math.radians(a); streak_(me.c, me.level, x, me.y, h, a, me.reach * (.8 if me.level < 3 else .4))
def streak_(c, l, x, y, up, a, r):                    # torn air off the end of a thing that turns
    t0 = c.t; pal = ('sou', 'eer', 'yyb')[l - 1]
    def d(sc, t):
        k = t - t0
        if k > 4: return
        px = {}
        for i in range(10 - k * 2): b = math.radians(-a + 8 + i * 7 + k * 6); px[round(math.cos(b) * r), round(math.sin(b) * r)] = pal[min(2, i // 3)]; px[round(math.cos(b) * (r - 1)), round(math.sin(b) * (r - 1))] = pal[min(2, i // 3 + 1)] if i < 6 - k else pal[2]
        sc.put(Cell(px, True), x, y, lift=up, shadow=False, z=2.9)
    c.each.append(d)
def bothpaws(me, f, blows, big=False):                # the bone goes up; till it is back it flies from paw to paw, and the bone comes down as the last blow
    c = me.c; yield from me.play(BK(DIP, 5, 10, -50, 0, 'both', slack=0), BK(TOSS, 3, 0, 90 if me.level < 3 else 60, 2, 'line', slack=0)); T = Toss(me, blows * 6 + 8, (30, 26, 14)[me.level - 1]); me.thick = 1.7; me.tone = ('Wso', 'Wer', 'Wyb')[me.level - 1]; at = [21, 8, 0]; goal = [21, 8, 0]
    if not f.big: f.held_ = True; f.spin = 0; f.pin = lambda: (me.x + at[0] * me.f, me.y + 1 + at[2], at[1])
    def fly():
        for j in range(3): at[j] += (goal[j] - at[j]) * .42
    up_ = dict(tilt=-30, mane=1.8, jaw=1, pitch=-10)
    for i in range(blows):
        l = i % 2; a, b = ((P(None, **{**up_, 'twist': -30, 'rh': (11, 4, 27), 'lh': (5, 13, 10)}), P(None, **{**up_, 'tilt': -14, 'twist': 34, 'rh': (-1, 17, 9), 'lh': (9, 3, 20), 'chest': (0, 3, 0)})) if not l else (P(None, **{**up_, 'twist': 30, 'lh': (11, 4, 27), 'rh': (5, 13, 10)}), P(None, **{**up_, 'tilt': -14, 'twist': -34, 'lh': (-1, 17, 9), 'rh': (9, 3, 20), 'chest': (0, 3, 0)})))
        for j, _ in enumerate(me.play(BK(a, 3, how='out'), BK(b, 3, go=1.2, how='line', smear='l' if l else 'r'))): fly(); yield
        if not f.hidden: f.flash = 1; f.sq = .8; burst_(c, me.level, f.x, f.y + 1, f.lift + 9, (40, -40)[l], .7); f.hits += 1; goal[:] = ((32, 5, 5), (17, 22, -4))[l]; f.turn += 0 if f.big else (50, -70)[l]; f.lv += (.12, -.1)[l] if f.big else 0
    for _ in me.play(BK(P(tilt=-40, pitch=-45, jaw=1, chest=(0, -2, 2), rh=(9, 6, 14), lh=(9, 7, 16), mane=1.8), 5, how='both')): goal[:] = (24, 20, 0); fly(); yield
    while T.t < T.n - 1: fly(); yield
    me.held = True; me.loose = None; me.rest = CARRY; me.az, me.el, me.slack = 0, 115, 0; me.ch = None; me.pulse = 8; m = me.mouth(); chips(c, me.level, me.x + m[0], me.y, -m[1], 4, -90, 1.6, 1.5, 120); me.pulse = 3
    f.held_ = False; f.turn = 0
    if f.big: yield from chop(me, lambda g: g.took(me.level, 3 * me.f, 0, 0 if me.f > 0 else 180, 1.4, high=22, stun=40), 6, 2, 1.3)
    else: f.pin = None; f.lift = at[1]; yield from spike(me, f, 1 + (me.level + 1) // 2, 3, False)
def b_light(l):
    c = Stage(176, 100); X = HX[l - 1]; me = Beast(c, X, 78, l); A = Mob(c, X + 50, 78, hp=9); B = Mob(c, X + 108, 80, hp=9); A.nears(24, .9); B.nears(80, .4)
    def s():
        keys.say('the bone throws it up'); yield from me.stand(6); yield from come(c, me, 27, 20)
        for i, _ in enumerate(juggle(me, A, 1 + l)): i == 18 and keys.say(('the paw sends it higher, it never lands', 'paw, bone: higher each time, never down', 'paw, bone, both paws: it never lands')[l - 1]); yield
        yield from me.settle(5); keys.say('no more touch: it falls, the height is lost'); yield from until_(lambda: A.lift <= 0, 30); yield from me.stand(8)
        A.stunned = 0; A.nears(36, 1); T = [A, B, back(Mob(c, 0, 0), 190, 74, 9)][:max(2, l)]; [f.nears(34 + 26 * i, 1.4) for i, f in enumerate(sorted(T, key=lambda f: f.x))]; keys.say('hold: he bounds through, all of them fly'); keys.press('light', l); yield from me.go(-10, 0, 2, turn=False) if me.x > HX[l - 1] + 8 else me.stand(3)
        for i in range(l): keys.stage(i + 1); yield from weave(me, 2) if i == 0 else weave(me, 1)
        keys.let('light'); yield from me.settle(6); yield from home(me, 78)
    return film(c, s(), 250)
def b_heavy(l):
    c = Stage(176, 100); X = HX[l - 1]; me = Beast(c, X, 78, l); A = Mob(c, X + 48, 78, hp=9); B = Mob(c, X + 84, 81, hp=9); A.nears(24, .9); B.nears((46, 48, 50)[l - 1], .5); C = None if l < 3 else Mob(c, X + 112, 74); C and C.nears(68, .6); B0 = [B]
    def s():
        keys.say('up it goes'); yield from me.stand(4); yield from come(c, me, 27, 20); yield from juggle(me, A, l); keys.say(('heavy: met at the top, driven down', 'heavy: the higher, the harder it comes down', 'heavy: so hard that the next ones go up')[l - 1]); keys.tap('heavy'); yield from spike(me, A, l); yield from me.settle(5)
        B = B0[0]; leave(c)
        if B.hidden or B.x > 150 or l > 1: B = back(Mob(c, 0, 0), 186, 78, 9)
        B.nears(24, 2.2); keys.say('hold: the bone goes up, both paws work'); yield from me.go(-14, 0, 2, turn=False) if me.x > HX[l - 1] + 12 else me.stand(3); yield from come(c, me, 28, 30); keys.press('heavy', l); B.way = None; g = bothpaws(me, B, 2 + l)
        for i, _ in enumerate(g): i in (12, 24, 34) and keys.stage(min(l, (i + 10) // 11)); i == 26 and keys.say('and comes back as the last blow'); yield
        keys.let('heavy'); yield from me.settle(6); yield from home(me, 78)
    return film(c, s(), 250)
# ---- c buried: the bone goes into the ground, he fights over it on bare claws; what is struck onto the place feeds what lies there
GR = (dict(b='uosW', d='wuo'), dict(b='ueeWW', d='wwu'), dict(b='nbyyW', d='knb'))
# ---- the giant at 3: he lies under the land. nothing of him shows but his brow: turf still on it, the holes of his eyes half in the ground
BW, BH = 60, 36
@functools.lru_cache(maxsize=400)
def browpx(up, sd=3):
    """up 0 to 1: how far the brow has heaved out. px round the middle of the ground line before it: a hump of turf first, then it tears and the bone looks out"""
    n = lambda x, y, k=0: soft(x + 90, y + 90, sd + k); px = {}; d = round((1 - up) * (BH + 3)); bone = {}
    dome = lambda x: -BH * max(0, 1 - (abs(x + 2) / BW) ** 2.3) ** .8 - 2.2 * (n(x, 0) - .5) - (2.5 * math.exp(-((x - 19) / 9) ** 2) + 2 * math.exp(-((x + 24) / 10) ** 2))
    front = lambda x: 5.5 * math.cos(x / BW * 1.5) - 1 + 2.4 * (n(x, 9, 2) - .5)
    def hole(x, y):                                  # the eye holes: drawn down to the bridge of the nose, the outer end hangs; <1 inside
        s = 1 if x > 0 else -1; a = (x - s * 22) * s; b = y + 6.8 + a * .2; return (abs(a / (12.5 if a > 0 else 11.5)) ** 2.3 + abs(b / (9 if b < 0 else 14)) ** 2.3) ** (1 / 2.3) + (n(x, y, 4) - .5) * .2
    for x in range(-BW - 2, BW + 3):
        top = dome(x); lip = min(-1, top + 8 + 7 * (n(x, 3, 1) - .5) - 3 * math.exp(-((x + 4) / 16) ** 2) + 14 * (abs(x) / BW) ** 4); ground = front(x)
        for y in range(math.floor(top), 8):
            Y = y + d
            if Y > ground: break
            if y < lip:                              # the turf on his brow: grass, its roots, earth hanging from the torn edge
                q = y - top; e = lip - y; c = 'g' if q < 1 else 'w' if e < 1.6 else 'u' if e < 2.8 and n(x, y, 6) > .35 else 'g' if (x * .5 + q * .9 > 9 + 5 * n(x, y, 2) and x > -8) or (int(x + 90) % 9 in (1, 4, 6) and int(y + 60) % 8 < 3 + int(x) % 2 and q > 2) else 'l'
            else:
                h = hole(x, y); s = 1 if x > 0 else -1; nose = abs(x + .5) + 1.4 < 2 + (y + 7) * .62 and y > -6
                rim_ = hole(x, y + 2.6)              # the brow over the hole bulges: its edge catches the light, under it all is dark
                light = .78 - (x + 12) / BW * .3 - abs(x) / BW * .35 + (n(x, y, 3) - .5) * .35 - max(0, y + 7) * .035
                if h < 1: c = 'k' if h < .84 or y > -9 else 'n'
                elif nose: c = 'k'
                elif rim_ < 1 and y < -2: c = 'W' if light > .3 else 'y'
                elif y < lip + 1.4: c = 'n'          # the shade of the turf
                else: c = 'W' if light > .8 else 'y' if light > .47 else 'b' if light > .2 else 'n'
                crack = abs((x + 9) - (y + 24) * .5 - 2.4 * math.sin(y * .7)) < .55 and y < -9 or abs((x - 41) + (y + 14) * .7 - 1.5 * math.sin(y)) < .5 and y > -14
                if c in 'Wyb' and crack: c = 'n'
                if y - lip < 1.8 + 2.6 * (n(x * 2.2, 5, 5) > .72): c = 'w' if n(x * 2.2, 5, 5) > .72 else c      # roots
                bone[x, Y] = 1
            px[x, Y] = c
    if not px: return {}
    line = dict(px)
    for (x, y), c in px.items():
        for a, b in ((1, 0), (-1, 0), (0, -1)):
            if (x + a, y + b) not in px and y + b < 1: line[x + a, y + b] = 'w' if n(x, y, 7) < .55 or c in 'wu' else 'g'
    xs = {x for x, y in bone}; reach = max((abs(x) for x, _ in px), default=0)
    for x in range(-reach - 1, reach + 2):           # the earth it pushes up before it
        g = front(x); h = (.6 + 5.4 * n(x * 1.3, 2, 9) ** 1.6) * min(1, .4 + up) * (1.15 - (abs(x) / (reach + 4)) ** 2)
        for y in range(round(g - h * .7), round(g + h * .6) + 1): line[x, y] = 'u' if y < g - h * .25 and n(x, y, 10) > .4 else 'w' if y < g + h * .35 or n(x, y, 11) > .5 else 'g'
    return line
class Grave:
    """the place: the bone's end stands out of the mound. fed: 1 a hand comes up and shuts, 2 ribs too, 3 the skull. up: each part's height 0 to 1, shut 0 to 1"""
    def __init__(s, me, x, y): s.me, s.c, s.x, s.y, s.l = me, me.c, x, y, me.level; s.fed = 0; s.up = [0, 0, 0]; s.shut = [0, 0, 0]; s.gone = False; s.shake = 0; s.seed = random.randrange(99); s.age = 0; me.c.each.append(s.draw); s.arm = None; s.ext = 1; s.curl = 0; s.e = me.f
    def feed(s, f=None):                             # what the foe loses runs into the ground
        s.shake = 8; s.fed = min(s.l, s.fed + 1); [chips(s.c, s.l, s.x + d, s.y, 2, 2, -90, 1.4, 2.2, 80) for d in (-8, 8)]; return s.fed - 1
    def rise(s, i, n=7, to=1):                       # part i comes up out of the ground, or goes back under
        c = s.c; a = s.up[i]; c.thud(s.x, s.y, .7) if to else None
        for k in range(n):
            s.up[i] = lerp(a, to, EASE['out' if to else 'both']((k + 1) / n)); s.shake = 3
            if k % 3 == 0: c.burst('dirt', s.x, s.y, 2, 4, 1.8, lift=2, shape='chip', rest=20, glow=False)
            if i == 2: s.heave(k)
            yield
    def heave(s, k):                                 # the land goes up behind them: sods roll off his brow, cold comes out of the holes
        c = s.c; X, Y = s.x + 14 * s.e, s.y - 33; c.jolt = max(c.jolt, 2); a = (-1, 1)[k % 2]
        c.burst('dirt', X + a * random.uniform(10, 52), Y + 3, 0, 3, 1.6, 90, 120, lift=.8, shape='chip', rest=20, glow=False); c.burst('turf', X + a * random.uniform(38, 58), Y + 3, 2, 3, 1.6, 90, 160, lift=1.4, shape='leaf', rest=20, glow=False)
        if k % 3 == 1: c.dust(X + a * 48, Y + 4, 7, a)
    def take(s, i, foes):                            # part i comes up round them, stands, shuts, crushes; it stays up afterwards. his brow shakes them off their feet, then hand and ribs shut at once
        c, l = s.c, s.l
        for f in foes: f.held_ = True; dx = max(-9, min(9, f.x - s.x)); f.pin = lambda f=f, dx=dx: (s.x + dx + (c.t % 2) * (s.shut[min(i, 1)] > .3), s.y + 1, 5 + 4 * s.up[i] if not f.big else 0)
        yield from s.rise(i, 7 if i < 2 else 11); yield from wait(3); yield from s.close(foes, .9 + .15 * i, 1.6 + .4 * i)
    def close(s, foes, size=1.0, power=1.8):
        c, l = s.c, s.l; on = [j for j in (0, 1) if s.up[j] > .5]
        for k in range(3): [s.shut.__setitem__(j, (k + 1) / 3) for j in on]; yield
        c.stop = 2; c.jolt = 4
        for f in foes: f.pin = None; f.held_ = False; burst_(c, l, f.x, s.y + 2, 10, -90, size); f.big and f.took(l, 0, 0, -90, 1, stun=60); f.big or f.wreck(power)
        yield from wait(3)
        for k in range(8): [s.shut.__setitem__(j, 1 - .6 * EASE['both']((k + 1) / 8)) for j in on]; yield
    def sink(s, n=8, parts=(0, 1, 2)):
        a = list(s.up)
        for k in range(n): [s.up.__setitem__(j, a[j] * (1 - EASE['both']((k + 1) / n))) for j in parts]; yield
    def prims(s):
        R = GR[s.l - 1]; P_ = []; H, B, D = s.up; m_ = 1.18 if s.l == 3 else 1
        if H > .02:
            q = s.shut[0]
            for j, (bx, z) in enumerate(((-13, 4), (-7, -5), (2, -7), (10, -4), (14, 5))):
                bx *= m_; L = (.8, 1, 1.08, 1, .85)[j] * m_; y0 = z * .25 + (1 - H) * 34; kx, ky = bx * 1.25 * (1 - q * .15), y0 - 11 * L; tx, ty = bx * (1.0 - .75 * q), ky - 10 * L * (1 - q * .55); ex, ey = bx * (.7 - .6 * q), ty - 5 * L * (1 - q * 1.5)
                P_ += [((bx, y0 + 3, z), (kx, ky, z), 2.1, 1.7, R['b'], 1 + j), ((kx, ky, z), (kx, ky, z), 2.3, 2.3, R['b'], 1 + j), ((kx, ky, z), (tx, ty, z), 1.6, 1.4, R['b'], 1 + j), ((tx, ty, z), (tx, ty, z), 1.9, 1.9, R['b'], 1 + j), ((tx, ty, z), (ex, ey, z), 1.4, .5, R['b'], 1 + j)]
        if B > .02:
            q = s.shut[1]
            for sg in (-1, 1):
                for j, z in enumerate((-16, -4, 8)):
                    y0 = z * .25 + (1 - B) * 42; o = 5 * s.e; a = [(o + sg * (17 + j), y0 + 3, z), (o + sg * (25 + j - 3 * q), y0 - 12, z), (o + sg * (21 - 5 * q), y0 - 25 + 2 * j, z), (o + sg * (9 - 8 * q), y0 - 32 + 3 * j + 5 * q, z)]; P_ += [(u, v, r, r2, R['b'], 20 + j * 2 + (sg > 0)) for u, v, r, r2 in zip(a, a[1:], (2.3, 2.1, 1.7), (2.1, 1.7, .5))]
        return P_
    def draw(s, sc, t):
        if s.gone or beast.DRY is not None: return
        s.shake -= 1; s.age += 1; g = min(1, s.age / 6); sd = s.seed; jx = (t % 2) * (s.shake > 0); w = 13 + 5 * max(s.up)
        m = {(a, b): ('k' if v > .92 else 'u' if b < -h * .35 and v < .8 else 'w') for a in range(-20, 21) for b in range(-7, 6) for h in [5] if (v := math.hypot(a / w / g, b / (6 if b < 0 else 4.4) / g) + (soft(a + sd, b * 2 + sd, sd) - .5) * .35) < 1}
        sc.flat(Cell({(a + e, b + f): 'g' for a, b in m for e, f in N4}), s.x, s.y); sc.flat(Cell({p: ('n' if s.l == 3 and v == 'u' else v) for p, v in m.items()}), s.x, s.y)
        if not s.me.held and not s.me.loose == 'air':
            q = bonepx(s.l, 0, 0, round((-112 + 4 * math.sin(t * .15) + 4 * jx) / 4) * 4, 0, 90) if s.l < 3 else splat([((-i * 1.2, -i * 4.1 + 7, 0), (-i * 1.2, -i * 4.1 + 7, 0), 2.3, 2.3, 'yWWW' if (t // 3 - i) % 9 < 2 else RB[2]['b'], 10 + i) for i in range(6)] + [((-i * 1.2, -i * 4.1 + 7, 0), (-i * 1.2 - 5, -i * 4.1 + 5, 0), .9, .4, RB[2]['b'], 10 + i) for i in range(6)])
            up = 9 if s.l < 3 else 0; sc.put(Cell({(a, b - up): c for (a, (b)), (c, _) in q.items() if b - up <= 0}, True), s.x + jx, s.y, shadow=False, z=.3)
        if s.up[2] > .02:
            X, Y = s.x + 14 * s.e, s.y - 33; sc.put(Cell(browpx(round(s.up[2] * 24) / 24), True), X, Y, shadow=False, z=-6)
            if s.up[2] > .8 and t % 7 == 0: a = random.choice((-1, 1)); wisp(s.c, X + a * random.uniform(40, 56), Y + 3, 0, a * .15, 22, .9, 1, .3)
        P_ = s.prims()
        if P_:
            q = splat(P_); [sc.put(Cell({p: c for p, (c, z) in q.items() if (z >= 3) == n and p[1] <= (2 if n else 0)}, True), s.x + jx, s.y, shadow=False, z=9 if n else -9) for n in (0, 1)]
        if s.l == 3 and t % 6 == 0: wisp(s.c, s.x + random.uniform(-12, 12), s.y, 2, 0, 24, 1)
        if s.arm is not None: s.giant(sc, s.arm)
    def giant(s, sc, a):                             # the giant's arm, a in degrees from the ground before him, 90 straight up. ext: how much of it is out of the ground. at 3 the hand alone is as big as he is
        R = GR[s.l - 1]['b']; f = s.e; r = math.radians(max(0, a)); u, v = math.cos(r) * f, -math.sin(r); n = (-v, u); k = (.72, .86, .94)[s.l - 1]; w = (.9, 1.1, 1.5)[s.l - 1]; L = 70; off = (1 - s.ext) * L; sy = lerp(.55, 1, math.sin(r)); P_ = []
        def at(d, o=0, up=0): d = max(0, d - off) * k; o *= w * f * k; return u * d + n[0] * o, v * d + n[1] * o * sy - 2 - up * math.cos(r), o * .2 * (1 if a < 40 else 0)
        def bone_(d0, o0, d1, o1, r0, r1, g, up0=0, up1=0):
            if d1 - off > 0: P_.append((at(d0, o0, up0), at(d1, o1, up1), r0 * w ** .7, r1 * w ** .7, R, g))
        W0 = 34 if s.l < 3 else 24; bone_(0, 0, W0 - 8, -.6, 2.4, 1.9, 1); bone_(0, 2.6, W0 - 8, 3.6, 1.9, 1.6, 2); bone_(W0 - 9, -.8, W0 - 6, 3, 2.5, 2.3, 3); q = s.curl
        for j, (o, len_) in enumerate(((-8.6, .82), (-3.6, 1), (1.4, .96), (6.0, .8))):
            a0, a1, a2, a3 = W0 - 2, W0 + 12, W0 + 12 + 13 * len_, W0 + 12 + 24 * len_ - 7 * q; bone_(a0, o * .38, a1, o * .85, 1.6, 1.4, 4 + j, 0, 3); bone_(a1 - .2, o * .85, a1 + .2, o * .85, 1.95, 1.95, 4 + j, 3, 3); bone_(a1, o * .85, a2, o * 1.1, 1.35, 1.2, 4 + j, 3, 5); bone_(a2 - .2, o * 1.1, a2 + .2, o * 1.1, 1.6, 1.6, 4 + j, 5, 5); bone_(a2, o * 1.1, a3, o * 1.1, 1.2, .4, 4 + j, 5, -1)
        bone_(W0 - 3, 3, W0 + 8, 11.5, 1.6, 1.3, 9, 0, 2); bone_(W0 + 8, 11.5, W0 + 17, 12, 1.3, .4, 9, 2, -1)
        if P_: sc.put(Cell({p: c for p, (c, z) in splat(P_).items() if p[1] <= (3 if a > 30 else 9)}, True), s.x, s.y + 3, shadow=False, z=2)
DIG = P(tilt=20, squat=3, chest=(0, 2, -5), head=(0, 1, -4), pitch=20, rh=(5, 15, 2), lh=(6, 9, 6), rf=(7, -7, 0), lf=(7, -5, 0), jaw=.3, tail=(8, 0), mane=1.6)
DIG2 = P(DIG, rh=(6, 7, 6), lh=(5, 15, 2), twist=10)
def digs(me, n, x=None):                             # both paws by turns, the earth goes out behind him
    c = me.c
    for i in range(n): yield from me.play(BK((DIG, DIG2)[i % 2], 3, how='line', smear='')); X = me.x + 15 * me.f; c.burst('dirt', X, me.y + 1, 2, 7, 3.0, 180 if me.f > 0 else 0, 46, lift=3.0, shape='chip', rest=22, glow=False); c.burst('turf', X, me.y + 1, 2, 3, 2.2, 180 if me.f > 0 else 0, 60, lift=2.4, shape='leaf', rest=20, glow=False); c.dust(X, me.y + 1, 5, -me.f)
def bury(me):
    c = me.c; yield from me.play(BK(REAR, 6, 0, 70 if me.level < 3 else 120, 0, 'both', roll=0, slack=0), BK(SLAM, 3, 0, -82, 2, 'into', slack=0)); x = me.x + 25 * me.f; c.thud(x, me.y, .9); c.stop = 2; me.held = False; me.loose = 'in'; me.rest = Pose(); me.grave = G = Grave(me, x, me.y); yield from digs(me, 4); return G
def rakes(me, i, fn, go=6, h=2):                     # bare paws, quick: right, left, both
    c = me.c; me.thick = 1.3 + .2 * i; me.tone = ('Wso', 'Wer', 'Wyb')[me.level - 1]; me.long = 4 + me.level
    a, b, sm = ((P(tilt=-14, twist=-30, rh=(10, -3, 21), lh=(7, 9, 3), chest=(0, -2, 0), rf=(5, -8, 0), lf=(5, -2, 0), jaw=.3), P(tilt=8, twist=32, rh=(-1, 18, 8), lh=(9, 3, 3), chest=(0, 4, -1), rf=(5, -10, 0), lf=(5, 1, 0), jaw=1), 'r'), (P(tilt=-10, twist=30, lh=(10, -3, 20), rh=(7, 9, 3), chest=(0, -1, 0), rf=(5, -2, 0), lf=(5, -8, 0), jaw=.3), P(tilt=8, twist=-32, lh=(-1, 18, 8), rh=(9, 3, 3), chest=(0, 4, -1), rf=(5, 1, 0), lf=(5, -10, 0), jaw=1), 'l'), (REAR, P(tilt=16, chest=(0, 5, -4), rh=(3, 19, 3), lh=(3, 20, 3), rf=(5, -11, 0), lf=(5, -9, 0), jaw=1, tail=(9, 0)), 'rl'))[i % 3]
    yield from me.play(Key(a, (5, 3, 5)[i % 3], -1, 'both'), Key(b, 3, go + 2, 'line', sm)); [fn(f) for f in ahead(c, 32, 12)]; yield from me.play(Key(b, 3, 2, smear=sm))
def onto(me, G, far=None):                            # struck toward the place: it lands on the mound
    def fn(f):
        d = G.x - f.x; n = 12; f.took(me.level, d / n / .8, 2.4, 0 if me.f > 0 else 180, .8, spin=0, stun=30); f.way = None
        if f.big: f.vx = max(-2.5, min(2.5, d * .14))
    return fn
def off_(me, d=13):                                   # the ground gives: he springs back from it
    me.c.dust(me.x, me.y, 6, me.f); yield from me.play(BK(P(CROUCH, jaw=1), 2, how='line'), BK(P(tilt=-10, rh=(7, 10, 7), lh=(7, 11, 9), rf=(5, -9, 2), lf=(5, -6, 3), jaw=1, mane=1.8), 3, go=-d, how='line', lift=4), BK(P(LANDED, mane=1.8), 2, go=-2, lift=0))
def stamp(me, G):                                    # the bone in the ground and heavy tapped: both paws on the mound, what stands out of it shuts once more and goes under
    c = me.c; G.e = me.f; yield from me.play(BK(P(REAR, jaw=.8), 6, how='both', lift=5), BK(P(SLAM, jaw=1), 3, go=4, how='into', lift=0)); c.thud(G.x - 8 * me.f, G.y, 1); c.stop = 1; T = [f for f in near(c, G.x, G.y, 22, 14)]
    for f in T: f.held_ = True; f.pin = lambda f=f, dx=max(-9, min(9, f.x - G.x)): (G.x + dx, G.y + 1, 5 if not f.big else 0)
    c.go(G.close(T, 1.1)); yield from me.play(BK(P(SLAM, jaw=1), 4)); yield from off_(me, 6); c.go(G.sink(8, (0, 1)))
def pull(me, G, fn, say=None):                       # he takes the bone in his teeth and tugs; what lies there has hold of the other end; it comes up, falls with his blow and claws back under what it lay on
    c = me.c; l = me.level; me.dir = 'right' if G.x > me.x else 'left'; G.e = me.f; yield from me.go(G.x - 27 * me.f - me.x, G.y - me.y, 2.4, turn=False) if abs(G.x - 27 * me.f - me.x) > 3 else wait(1); TUG = P(tilt=-6, squat=6, chest=(0, -4, -2), head=(0, -1, -3), rh=(9, 14, 2), lh=(9, 15, 2), rf=(7, -2, 0), lf=(7, 0, 0), jaw=.4, mane=1.8, tail=(3, 0))
    yield from me.play(BK(P(DIG, jaw=.6), 5, how='both')); keys.press('heavy', l); c.go(G.sink(8, (0, 1))); me.mute = True
    for i in range(l):
        if l == 3 and i: c.go(G.rise(2, 7, (0, .5, 1)[i]))
        for k in range(2): me.tremble = 1; yield from me.play(BK(P(TUG, tilt=-6 - 7 * k, look=8 * (k % 2)), 3, go=-1.2, how='both')); G.shake = 6; c.burst('dirt', G.x, G.y, 2, 4 + 2 * i, 2, lift=2.4, shape='chip', rest=20, glow=False); c.dust(me.x + 8 * me.f, me.y, 5, -me.f)
        keys.stage(i + 1); c.jolt = 2
    me.tremble = 0; keys.let('heavy'); say and keys.say(say); c.thud(G.x, G.y, 1.2); me.held = True; me.loose = None; me.rest = CARRY; me.ch = None; me.az, me.el, me.slack, me.roll = 0, 0, 0, 0; me.pulse = 9; f_ = me.f; G.arm, G.ext, G.curl = 96, .1, 0; hand = lambda: G.x + f_ * 60
    yield from both_(me.play(BK(REAR, 8, 0, 125 if l < 3 else 108, -8, 'both')), (setattr(G, 'ext', .1 + .9 * EASE['out'](k / 8)) or setattr(G, 'arm', 96 - k * .8) or (k % 2 and c.burst('dirt', G.x, G.y, 3, 4, 2, lift=2.6, shape='chip', rest=20, glow=False)) for k in range(1, 9)))
    yield from me.play(BK(REAR, 3 + (l == 3), 0, 132 if l < 3 else 114)); me.fn = None; yield from both_(me.play(BK(SLAM, 5, 0, -30 if l < 3 else -12, 4, 'into', True, 'into')), (setattr(G, 'arm', 90 * (1 - (k / 5) ** 2.2)) for k in range(1, 6)))
    G.arm = 0; R = (49, 59, 66)[l - 1]; c.stop = 3; c.flash = 1 if l == 3 else 0; c.jolt = 6; T = [f for f in c.foes if not f.hidden and -8 < (f.x - G.x) * f_ < R + 8 and abs(f.y - G.y) < 14]; wall(c, l, G.x + 8 * f_, G.x + R * 1.05 * f_, G.y - 4, (9, 12, 15)[l - 1]); quake(c, l, G.x + R * .8 * f_, G.y + 3, .8 + .15 * l, False)
    if l == 1: [fn(f) for f in T]; yield from me.play(BK(SLAM, 6, 0, -30))
    else:
        for f in T: f.took(l, 0, 0, -90, 1.0, stun=60); f.way = None; f.sq = .6
        yield from me.play(BK(SLAM, 6, 0, -30 if l < 3 else -12)); me.calm = False; drag = [(f, (f.x - G.x) * f_) for f in T if not f.big]; [fn(f) for f in T if f.big]
        for f, d in drag: f.pin = lambda f=f, d=d: (G.x + f_ * max(0, d - (1 - G.ext) * R), G.y + 1 + (c.t % 2), 0)
        for k in range(13):                          # the fingers hook into the turf and all of it goes back under, with what it holds
            G.curl = min(1, (k + 1) / 3); G.ext = 1 - EASE['into'](max(0, k - 1) / 11) ** .8; x = G.x + f_ * R * G.ext
            if k % 3 == 1: mark(c, l, x - 12 * f_, G.y + 3, -f_, .8); c.burst('dirt', x, G.y + 2, 2, 3, 2, 0 if f_ > 0 else 180, 80, lift=2, shape='chip', rest=16, glow=False)
            for f, d in drag:
                if not f.hidden and d - (1 - G.ext) * R < 7: f.pin = None; burst_(c, l, G.x + 4 * f_, G.y + 2, 8, -90, .9); f.wreck(2.0); c.jolt = 3
            if k == 3 and l == 3: c.go(G.sink(12))
            yield
        for f, d in drag: f.pin = None; f.hidden or f.wreck(2)
    n0 = 7 if l == 1 else 1; me.mute = False
    for k in range(n0): G.ext = 1 - (k + 1) / n0; yield
    G.arm = None; t0 = c.t; c.each.append(lambda sc, t: setattr(G, 'gone', True) if t - t0 == 12 and not G.gone else None); chips(c, l, G.x, G.y, 4, 4, -90, 1.6, 2.2, 100)
def both_(a, b):
    for _ in a: next(b, 0); yield
def c_light(l):
    c = Stage(176, 100); X = HX[l - 1]; me = Beast(c, X, 82, l); me.held = False; me.loose = 'in'; me.rest = me.p = Pose(); G = Grave(me, 96, 83); G.age = 9; me.grave = G; A = Mob(c, 118, 82, hp=9); B = Mob(c, 172, 84, hp=9); A.nears(28, 1.2); B.nears(100, .4)
    def s():
        keys.say('the bone lies buried, his paws are free'); yield from me.stand(6); T = [A, B][:2 if l > 1 else 1]; yield from me.go(G.x - 46 - me.x, 0, 2) if me.x < G.x - 50 else wait(1)
        for i, f in enumerate(T):
            f.nears(26, 2.4); yield from until_(lambda: f.x - me.x < 32, 34)
            if i == 0 and l == 1: keys.tap('light'); yield from rakes(me, 0, lambda f: f.took(l, .4, 0, 0, .6, stun=20), 1)
            keys.tap('light'); yield from rakes(me, 1 + (i + l) % 2, onto(me, G), 1); yield from until_(lambda: abs(f.x - G.x) < 14, 8); keys.say(('struck onto it, it feeds: a hand', 'the next one: ribs')[i]); k = G.feed(); c.go(G.take(k, [f])); yield from me.settle(8)
        yield from me.stand(12); c.go(G.sink(9)); keys.say('hold: he digs it out without a blow'); yield from me.go(G.x - 27 - me.x, 83 - me.y, 2, turn=False); keys.press('light', l); W = [back(Mob(c, 0, 0), 190 + 22 * i, 84 - 3 * i) for i in range(1 + (l == 3))]
        for w in W: w.way = None
        G.fed = l
        for i in range(l):
            yield from digs(me, 2); c.go(G.rise(i, 7 if i < 2 else 12)); keys.stage(i + 1)
            if i == l - 1:
                for j, w in enumerate(W): w.way = (G.x + 8 * j + 2, 84); w.speed = 5
            yield from digs(me, 1)
        if l == 3: keys.say('three deep: the land itself looks up')
        yield from off_(me); yield from until_(lambda: W[0].x < G.x + 12, 26); on = [w for w in W if abs(w.x - G.x) < 28]
        for w in on: w.took(l, 0, 0, -90, .6, stun=30)
        keys.let('light'); keys.say('let go: all that is up shuts at once'); yield from G.close(on, 1.2, 2.2); yield from me.stand(8 if l < 3 else 14); c.go(G.sink(12)); yield from me.settle(5); yield from home(me, 82)
    return film(c, s(), 290)
def until_(test, most=30):
    for _ in range(most):
        if test(): return
        yield
def c_heavy(l):
    c = Stage(176, 100); X = HX[l - 1]; me = Beast(c, X, 82, l); A = Mob(c, 122, 82, hp=9); B = Mob(c, 158, 84, hp=9); A.nears(62, .3); B.nears(92, .3)
    def s():
        keys.say('heavy: he buries the bone'); yield from me.stand(5); yield from me.go((22, 20, 12)[l - 1]); keys.tap('heavy'); G = yield from bury(me); yield from me.settle(3); keys.say('struck onto it, it feeds: a hand'); A.way = (G.x + 2, 83); A.speed = 2.0; yield from until_(lambda: A.x < G.x + 14, 40); keys.tap('light'); yield from rakes(me, 0, onto(me, G), 1); G.feed(); c.go(G.take(0, [A])); yield from me.settle(6); B.way = (G.x + 3, 83); B.speed = 2.6
        yield from me.stand(5); D = back(Mob(c, 0, 0), 186, 80); E_ = back(Mob(c, 0, 0), 206, 85)
        if l > 1: yield from until_(lambda: B.x < G.x + 10, 20); keys.say('heavy again: what stands out shuts'); keys.tap('heavy'); yield from stamp(me, G); yield from me.settle(3)
        else: B.way = (G.x + 24, 83)
        D.way = (G.x + (46 if l == 1 else 34), 82); D.speed = 1.8; E_.way = (G.x + 58, 86); E_.speed = 1.8; E_.hidden = l == 1; keys.say('hold heavy: he tugs, something holds on'); yield from pull(me, G, lambda f: (f.took(l, 1.5, 1, -90, 1.1), f.wreck(2.4)), ('let go: a dead hand falls with his blow', 'let go: it falls, and claws them under', 'let go: it falls, and claws them under')[l - 1]); yield from me.settle(6); yield from home(me, 82)
    return film(c, s(), 260)
# ---- the big one: too heavy to lift, tie or throw
class Big(Mob):
    def __init__(s, c, x, y): super().__init__(c, x, y, big=True)
    def ram(s):                                      # draws back, throws its horn at him
        me = s.c.me; s.way = None; s.dir = 'left' if me.x < s.x else 'right'
        for i in range(8): s.lean = -.02 * i * s.f; s.lv = 0; yield
        far = max(6, abs(me.x - s.x) - 26); s.c.dust(s.x, s.y, 7, -s.f)
        for i in range(4): s.x += far / 4 * s.f; s.lean = .28 * s.f; s.lv = 0; yield
        if abs(me.x - s.x) < 34 and abs(me.y - s.y) < 10: s.c.stop = 2; s.c.jolt = 4; burst_(s.c, me.level, me.x - 6 * s.f, me.y + 1, 16, 0 if s.f > 0 else 180, .8); me.hurt = True
def struck_(me, way):
    me.flash = 2; me.az, me.el = AZ0[me.level - 1], EL0[me.level - 1]; yield from me.play(BK(P(HURT, jaw=.5), 2, None, 40, way * me.f * 6, 'snap'), BK(P(HURT, jaw=.5), 5, go=way * me.f * 5)); yield from me.settle(5)
def lodged(f, l, far=1):                              # the broken spike stays in its flank, seen
    f.over.append(lambda f: {(q[0] - 10 * far, q[1] - 13): c[0] for q, c in splat([((0, 0, 0), (-13 * far, -5, 0), 1.0, 1.9, RB[l - 1]['b'], 0), ((-1 * far, 1, 1), (-1 * far, 4, 1), .8, .4, 'rr', 1)]).items()})
def falls(f, power=2.2): f.took(f.c.me.level, 0, 0, -90, 1.2, high=20); f.wreck(power, 14)
def a_big(l):
    c = Stage(176, 100); me = Beast(c, 36, 72, l); G = Big(c, 118, 74); G.nears(36, .8)
    def s():
        keys.say('blunt: it barely feels it'); yield from me.stand(6); yield from come(c, me, 42, 24); keys.tap('light'); yield from side1(me, a_hit(me), 2, 6); yield from me.settle(4)
        yield from both_(G.ram(), wait(20)); yield from struck_(me, -1); keys.say('but each hit chips the bone, and it stays so'); G.way = None; yield from come(c, me, 42, 20); keys.tap('light'); yield from side2(me, a_hit(me), 3); yield from me.settle(5); yield from me.stand(3)
        keys.say('sharp, it finds the gap in the plates'); yield from me.go(-12, 0, 2, turn=False); keys.tap('light'); yield from lunge(me, a_hit(me, False), G.x - me.x - 44, 6); yield from me.settle(4); yield from me.go(-12, 0, 2, turn=False)
        keys.tap('heavy'); keys.say('heavy: in to the root, the point stays in'); yield from lunge(me, lambda f: (a_hit(me, False)(f), lodged(f, l)), G.x - me.x - 36, 8); stub(me); c.stop = 3; G.stunned = 60
        def reel():
            for v in (.26, -.2, .3): G.lv += v; G.vx = 1.1 * abs(v) * 4; c.dust(G.x + 6, G.y, 5, 1); c.burst('ember', G.x - 9, G.y + 1, 14, 3, 1.8, 180, 60, lift=1, life=12); yield from wait(8)
            falls(G)
        c.go(reel()); yield from me.settle(5); yield from me.stand(5); keys.say('he turns the stump round: blunt again'); yield from mend(me); yield from me.settle(4); yield from until_(lambda: G.hidden, 16); yield from me.stand(3); yield from home(me, 72)
    return film(c, s(), 260)
def past(me, G, side=-1):                             # a flat bound round behind it, he lands on its other side and faces it
    c = me.c; x1 = G.x + 38 * me.f; d = (x1 - me.x) * me.f; y = me.y; c.dust(me.x, me.y, 8, me.f); me.solid = False; f = me.f; x0 = me.x
    yield from me.play(BK(CROUCH, 4, 30, 10, 0, 'both', slack=0))
    for i in range(9): k = (i + 1) / 9; me.p = me.p.mix(P(BOUND, jaw=.3), .6); me.x = x0 + d * f * k; me.y = y + side * 13 * math.sin(k * math.pi); me.lift = 8 * math.sin(k * math.pi); yield
    me.lift = 0; me.solid = True; me.y = y; c.dust(me.x, me.y, 8, -f); me.dir = 'left' if f > 0 else 'right'; me.ch = None; yield from me.play(BK(LANDED, 3, 0, 0))
def b_big(l):
    c = Stage(176, 100); me = Beast(c, 36, 78, l); G = Big(c, 98, 80); G.nears(38, .3)
    def s():
        keys.say('too heavy to throw up'); yield from me.stand(6); yield from come(c, me, 38); keys.tap('light'); yield from scoop(me, 0, 0, 3); yield from me.settle(4); G.way = None
        keys.say('so he takes turns round it: bone, paw'); keys.stick(1, -1); yield from past(me, G); keys.stick(); keys.tap('light'); yield from claw_up(me, 0, 1, False, 6); G.dir = 'right'; keys.stick(-1, -1); yield from past(me, G); keys.stick(); keys.tap('light'); yield from scoop(me, 0, 2, 4, 4); yield from me.settle(5); keys.say('hold heavy: both paws at it, the bone last'); keys.press('heavy', 2); yield from both_(bothpaws(me, G, 4), iter([None] * 10 + [keys.stage(1)] + [None] * 12)); keys.stage(2); keys.let('heavy')
        yield from me.settle(5); yield from me.stand(6); falls(G); yield from me.stand(6); yield from home(me, 78)
    return film(c, s(), 260)
def c_big(l):
    c = Stage(176, 100); me = Beast(c, 36, 82, l); G = Big(c, 150, 84); G.nears(70, .4)
    def s():
        keys.say('he buries it in its way'); yield from me.stand(4); yield from me.go(16, speed=2); keys.tap('heavy'); R = yield from bury(me); yield from me.settle(4); G.way = (R.x + 2, 83); G.speed = 3; keys.say('it steps on it: the hand has its leg'); yield from until_(lambda: G.x < R.x + 16, 40); keys.tap('light'); yield from rakes(me, 0, onto(me, R), 0); R.feed(); G.way = None; yield from both_(R.take(0, [G]), me.settle(8)); G.held_ = True
        keys.say('each blow at it feeds the ground: ribs'); keys.tap('light'); yield from rakes(me, 2, onto(me, R), 0); R.feed(); yield from both_(R.take(1, [G]), me.settle(8))
        keys.say('hold heavy: and the arm falls on it'); yield from pull(me, R, lambda f: falls(f, 2.8)); yield from me.settle(5); yield from home(me, 82)
    return film(c, s(), 260)
# ---- a whole fight, level 3
def leave(c):                                       # who is left has seen enough
    for f in c.foes:
        if not f.hidden and not f.pin: f.held_ = False; f.way = (f.x + (160 if f.x > c.me.x + 6 else -160), f.y); f.speed = 2.4
def field(c, *spots): return [Mob(c, x, y) for x, y in spots]
def a_fight(l):
    c = Stage(176, 100, seed=8); me = Beast(c, 50, 74, l); A, B, C = field(c, (112, 74), (-14, 76), (172, 77)); B.hp = 2; A.nears(30, .8); B.nears(60, .5); C.nears(76, .5); G = Big(c, 226, 76); G.nears(74, .8)
    def s():
        yield from me.stand(6); keys.say('blunt: thrown. chipped: cut'); yield from meet_(c, me, 40, 20, 3, run=True); keys.tap('light'); yield from side1(me, a_hit(me), 4, 6); me.dir = 'left'; B.nears(30, 2.2); yield from come(c, me, 40, 12); keys.stick(-1); keys.tap('light'); yield from side2(me, a_hit(me), 4, 5); keys.stick(); yield from me.settle(4)
        keys.say('sharp: heavy goes through them all'); keys.stick(1); me.dir = 'right'; keys.tap('heavy')
        def through(f): f.hp = 4; a_hit(me, False)(f); f.big and lodged(f, l)
        yield from lunge(me, through, 62, 6, 6); stub(me); thorns(c, 3, me.x - 30, me.y + 2, 1, 3, 13, lambda f: f.big or (f.took(3, 0, 2, -90, 1), f.wreck(2.4))); yield from me.settle(4); keys.stick(); yield from both_(G.ram(), wait(16)); yield from struck_(me, -1) if abs(me.x - G.x) < 40 else wait(1)
        keys.say('blunt now. clear of it, he gnaws a new point'); G.way = None; [f.hidden or f.wreck(2) for f in (A, C) if f.x < me.x]; keys.stick(-1); yield from me.dash(-44); me.dir = 'right'; keys.stick(); me.st = 3; G.nears(44, .5); keys.press('light', 2); yield from gnaw(me, 16, 2); keys.let('light'); T = [back(Mob(c, 0, 0), x, y, 9, 25, 2.4) for x, y in ((-10, 72), (8, 80), (190, 82))]
        keys.say('and the whole spine goes round'); keys.press('heavy', 3); yield from me.play(BK(DUG, 6, 50, 20, 0, 'both', slack=0, roll=80))
        def round_(f): v = 1 if f.x > me.x else -1; f.took(l, 5 * v, 0 if f.big else 2.4, 0 if v > 0 else 180, 1, spin=14 * v, stun=20); f.hp -= 5; f.hp <= 0 and not f.big and f.wreck(2.4, way=2 * v)
        for i in range(3): keys.stage(i + 1); yield from whirl(me, 1, round_, 9 - i)
        keys.let('heavy'); keys.say('let go: down on the big one, the point breaks'); me.dir = 'right'; G.way = None; yield from chop(me, lambda f: f.took(l, 2, 0, 0, 1.4, high=20) if f.big else f.wreck(2.4), 10, 5, 1.6); snapped(me); thorns(c, 3, me.x + 26, me.y + 2, 1, 5, 12, lambda f: f.big or f.wreck(2.4)); yield from me.play(BK(SLAM, 5, 0, -20)); falls(G, 3) if not G.hidden else None
        yield from mend(me); yield from me.settle(4); yield from home(me, 74, 50)
    return film(c, s(), 270)
def b_fight(l):
    c = Stage(176, 100, seed=8); me = Beast(c, 50, 78, l); A, B, C = field(c, (108, 78), (158, 82), (-24, 76)); A.nears(26, .8); B.nears(74, .6); C.nears(72, .5); G = Big(c, 196, 80); G.nears(92, .5)
    def s():
        yield from me.stand(1); keys.say('bone, paw, bone: it never lands'); yield from meet_(c, me, 28, 16, 3, run=True); yield from juggle(me, A, 3); keys.say('heavy: down, and the next ones go up'); keys.tap('heavy'); yield from spike(me, A, 3); yield from me.settle(4)
        D = back(Mob(c, 0, 0), -12, 82, 9, 46, 2.0); B.nears(52, 1.4); C.nears(28, 2.0); keys.say('hold: bounds, through the lot of them'); yield from me.go(max(0, 96 - me.x), 0, 4.6, run=True) if me.x < 90 else wait(1); me.dir = 'left'; keys.stick(-1); yield from until_(lambda: C.x > me.x - 40, 10); keys.press('light', 3); yield from weave(me, 2); keys.stage(2); me.dir = 'right'; yield from weave(me, 1); keys.stage(3); keys.let('light'); keys.stick(); yield from me.settle(4)
        [f.wreck(2) for f in c.foes if not f.big and not f.hidden and f.lift <= 0 and abs(f.x - me.x) < 14]; leave(c); G.nears(38, 3.6); yield from until_(lambda: G.x - me.x < 46, 24); yield from both_(G.ram(), wait(16)); yield from struck_(me, -1) if abs(me.x - G.x) < 40 else wait(1); G.way = None; leave(c); G.way = None; keys.say('too heavy to throw: both paws, then the bone'); yield from meet_(c, me, 36, 12, 3); keys.press('heavy', 3); yield from both_(bothpaws(me, G, 3), iter([None] * 8 + [keys.stage(1)] + [None] * 10)); keys.stage(3); keys.let('heavy'); falls(G, 3)
        yield from me.settle(4); yield from home(me, 78, 50)
    return film(c, s(), 270)
def c_fight(l):
    c = Stage(176, 100, seed=8); me = Beast(c, 50, 82, l); A, B, C = field(c, (124, 82), (176, 85), (-20, 82)); A.nears(62, .6); B.nears(90, .5); C.nears(200, .5); G = Big(c, 204, 84); G.nears(100, .5)
    def s():
        yield from me.stand(4); keys.say('here he will fight'); yield from me.go(14, 0, 4, run=True); keys.tap('heavy'); R = yield from bury(me); A.nears(26, 2.6); yield from until_(lambda: A.x - me.x < 34, 20); keys.say('whoever he strikes onto it feeds it'); keys.tap('light'); yield from rakes(me, 0, onto(me, R), 1); yield from until_(lambda: abs(A.x - R.x) < 14, 8); R.feed(); c.go(R.take(0, [A])); yield from me.settle(4)
        C.x = 4; C.nears(28, 2.8); G.way = (R.x + 14, 83); G.speed = 3; keys.stick(-1); me.dir = 'left'; yield from until_(lambda: me.x - C.x < 36, 14); keys.tap('light'); yield from rakes(me, 1, lambda f: (f.took(l, -4, 1.5, 180, .8), f.wreck(2, way=-2)), 1); keys.stick(1); me.dir = 'right'; yield from me.settle(3); keys.stick()
        yield from until_(lambda: G.x < R.x + 18, 20); G.way = None; yield from both_(G.ram(), wait(16)); yield from struck_(me, -1); B.nears(84, 1); G.held_ = True; G.x = min(G.x, R.x + 16); c.go(R.sink(6, (0,))); keys.say('hold light: he digs, and all of it wakes'); yield from me.go(R.x - 27 - me.x, 0, 3, turn=False) if abs(R.x - 27 - me.x) > 3 else wait(1); keys.press('light', 3)
        for i in range(3): c.go(R.rise(i, 6 if i < 2 else 10)); keys.stage(i + 1); yield from digs(me, 2)
        keys.let('light'); c.go(R.close([G], 1.3)); yield from off_(me); yield from me.stand(3); G.held_ = True; G.way = None
        T = [back(f, x, y) for f, x, y in ((A, 190, 82), (B, 206, 86))]; T[0].way, T[1].way = (R.x + 38, 82), (R.x + 57, 85); T[0].speed = T[1].speed = 2.2; keys.say('hold heavy: and down it comes on all'); yield from pull(me, R, lambda f: falls(f, 3) if f.big else f.wreck(2.4)); yield from me.settle(5); yield from home(me, 82, 50)
    return film(c, s(), 280)
def arms(l):
    c = Stage(176, 100); me = Beast(c, 50 if l == 3 else 40, 72, l)
    def s():
        yield from me.stand(22); yield from me.go(34); yield from me.go(40, run=True); yield from me.stand(6)
        for d in ('down', 'left', 'up', 'right'): me.dir = d; yield from me.stand(7)
        me.dir = 'left'; yield from me.go((50 if l == 3 else 40) - me.x, run=True, speed=3.8); me.dir = 'right'; yield from me.stand(16)
    return film(c, s())
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, b_light=b_light, b_heavy=b_heavy, c_light=c_light, c_heavy=c_heavy, a_big=a_big, b_big=b_big, c_big=c_big, a_fight=a_fight, b_fight=b_fight, c_fight=c_fight); LEVELS = {'a_big': (2,), 'b_big': (2,), 'c_big': (2,), 'a_fight': (3,), 'b_fight': (3,), 'c_fight': (3,)}
