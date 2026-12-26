# surf_claw.py: chapter 7, surf.py: the forepaw that claws. me.claw = {'near' | 'far': (x, y, way, spread)}: the hand's place in his own frame (feet 0, up minus), degrees its three claws point (0 ahead, -90 up, 90 down), how far they
# stand apart. While a paw is in it, that foreleg is drawn here instead of in red.py: shoulder, elbow, hand, claws; me.claw_out: the hand once more before the fire
from surf_ride import *
import red
REACH = {1: (12.5, 11.5), 2: (15., 13.), 3: (16., 14.)}
_leg = red.leg
def leg(px, P, q, foot, far=False, front=False, s=1):       # the four roots differ by their radius: 4.2 the near foreleg, 3.2 the far one
    me = getattr(q, 'me', None); C = getattr(me, 'claw', None); n = {4.2: 'near', 3.2: 'far'}.get(P[0][2]) if q.side else None
    if C and n in C:
        me.root_[n] = P[0][:2]
        if n == 'far': px.update(arm(me, n)[0])
        return
    _leg(px, P, q, foot, far, front, s)
red.leg = leg
def stroke(P, r):                                   # a tapered px body along P. -> px set
    o = set(); m = len(P)
    for i in range(m - 1):
        for u in np.linspace(0, 1, int(math.dist(P[i], P[i + 1]) * 3) + 2): x, y = lerp(P[i][0], P[i + 1][0], u), lerp(P[i][1], P[i + 1][1], u); R = lerp(r[i], r[i + 1], u); o |= {(a, b) for a in range(fl(x - R), fl(x + R) + 2) for b in range(fl(y - R), fl(y + R) + 2) if (a - x) ** 2 + (b - y) ** 2 <= R * R + .1}
    return o
def arm(me, n):
    """-> the whole arm, the hand and claws alone"""
    L = me.level; x, y, way, wide = me.claw[n]; far = n == 'far'; K = red.AGE[L]; sx, sy = me.root_[n][0] * K[0], me.root_[n][1] * K[1]; a, b = REACH[L]; d = max(.1, math.dist((sx, sy), (x, y))); k = max(1, d / (a + b) * 1.01); a, b = a * k, b * k
    u = (a * a - b * b + d * d) / (2 * d); h = math.sqrt(max(0, a * a - u * u)); ex, ey = (x - sx) / d, (y - sy) / d; e = 1 if y < sy + 4 else -1; E_ = sx + ex * u - ey * h * e, sy + ey * u + ex * h * e       # raised: the elbow hangs under it; down: it stands up behind it
    z = (.86, 1., 1.08)[L - 1]; q = math.radians(way); f = math.cos(q), math.sin(q); g = -f[1], f[0]; px = {}; tone = 'wwk' if far else 'rwk'
    def solid(S, light, fill, dark, D):              # one closed body, light from the upper left
        o = {}
        for p in S:
            up = (p[0], p[1] - 1) not in S or (p[0] - 1, p[1]) not in S; dn = (p[0] + 1, p[1]) not in S or (p[0], p[1] + 1) not in S; o[p] = light if up and not dn else dark if dn else fill
            for c in ((1, 0), (-1, 0), (0, 1), (0, -1)): r = p[0] + c[0], p[1] + c[1]; r in S or D.__setitem__(r, 'k')
        return o
    ring = {}; A = solid(stroke([(sx, sy), E_, (x - f[0] * 2, y - f[1] * 2)], (4.7 * z, 3.7 * z, 2.7 * z)), 'w' if far else 'o' if L == 3 else 'r', 'w' if far else 'r', 'k' if far else 'w', ring); px = {**ring, **A}; [px.__setitem__(p, v) for j in (0, 1) for p, v in plate(sx, sy, *E_, x, y, j, A, L, far)]
    ring = {}; hand = {}
    if wide > .05:
        for i in (-1, 0, 1):                         # three hooked claws, the middle one longest: bone, white at the point, hot at the root
            q_ = q + math.radians(i * 33 * wide); l = (5.6, 7.2, 8.2)[L - 1] * (1 if i == 0 else .85); r0 = x + f[0] * 2.2 * z + g[0] * i * 2.9 * z, y + f[1] * 2.2 * z + g[1] * i * 2.9 * z; m_ = r0[0] + math.cos(q_) * l * .6, r0[1] + math.sin(q_) * l * .6; t_ = q_ + .95; T = m_[0] + math.cos(t_) * l * .45, m_[1] + math.sin(t_) * l * .45; S = stroke([r0, m_, T], (1.35 * z, 1., .3))
            for p in S:
                v = math.dist(p, r0) / l; hand[p] = 'W' if v > .5 else 's' if v > .12 else 'o'
                for c in ((1, 0), (-1, 0), (0, 1), (0, -1)): ring.setdefault((p[0] + c[0], p[1] + c[1]), 'k')
    S = stroke([(x - f[0] * 1.5 - g[0] * 1.6 * z, y - f[1] * 1.5 - g[1] * 1.6 * z), (x + f[0], y + f[1]), (x - f[0] * 1.5 + g[0] * 1.6 * z, y - f[1] * 1.5 + g[1] * 1.6 * z)], (2.2 * z, 2.9 * z, 2.2 * z)); r2 = {}; B = solid(S, 'r' if far else 'o' if L > 1 else 'r', 'r', 'w', r2)
    out = {**ring, **{p: v for p, v in r2.items() if p not in hand}, **hand, **{p: v for p, v in B.items()}}; cut = lambda o: {p: v for p, v in o.items() if p[1] <= 2}; px.update(out); return cut(px), cut(out)
def plate(sx, sy, ex, ey, x, y, j, A, L, far):          # scales across the forearm: a dark notch, a lit edge above it
    if far or L < 2 and j: return []
    o = []; u = (.35, .65)[j]; cx, cy = lerp(ex, x, u), lerp(ey, y, u); d = math.dist((ex, ey), (x, y)) or 1; gx, gy = -(y - ey) / d, (x - ex) / d; ax, ay = (x - ex) / d, (y - ey) / d
    for r in np.arange(-3, 3.1, .5): p = fl(cx + gx * r - ax * abs(r) * .4 + .5), fl(cy + gy * r - ay * abs(r) * .4 + .5); q = fl(p[0] + ax * 1.2 + .5), fl(p[1] + ay * 1.2 + .5); p in A and o.append((p, 'w')); q in A and A[q] == 'r' and L > 1 and o.append((q, 'o'))
    return o
def rakes(me, n):                                   # the way his three claws went through the air: three thin torn lines, white at the claw
    T = []
    def d(sc, t):
        if me.smearing and n in me.claw: T.append((me.x + me.f * me.claw[n][0], me.claw[n][1] - me.m['lift'], me.claw[n][2], me.f, t))
        while T and t - T[0][4] > 3: T.pop(0)
        if len(T) < 2: return
        px = {}
        for i in (-1, 0, 1):
            P = [(x + f * 8 * math.cos(math.radians(w + i * 33)), y + 8 * math.sin(math.radians(w + i * 33))) for x, y, w, f, _ in T]; C = gait.crv([(x - me.x, y + 0.) for x, y in P], 12); m = len(C)
            for j, (x, y) in enumerate(C):
                k = (j + 1) / m * (1 - .3 * (t - T[-1][4]))
                if noise2(j // 4, i, n == 'far') > .35 + 1.3 * k: continue
                for r in ((0, 1) if k > .45 else (0,)): px[fl(x), fl(y) + r] = 'W' if k > .72 else 's' if k > .5 else 'o' if k > .3 else 'r'
        sc.put(Cell({p: v for p, v in px.items() if p[1] <= 2}, True), me.x, me.y, shadow=False, z=13)
    return d
def tips(me, n):                                    # in the world: x, y of the ground under the claws, height
    x, y, way, _ = me.claw[n]; q = math.radians(way); return me.x + me.f * (x + 6 * math.cos(q)), me.y + (-4 if n == 'far' else 2), -(y + 6 * math.sin(q))
def clawed(c, me):
    """once a clip: he can claw"""
    me.claw = {}; me.root_ = {}; me.claw_out = False
    me.part('arm', lambda px, q, p: q.side and 'near' in me.claw and px.update(arm(me, 'near')[0]))
    for n in ('near', 'far'): c.each.append(rakes(me, n))
    def out(sc, t):                                 # the hand before the fire it tore up; at 2 its claws shed embers, at 3 they burn
        if not me.claw or me.hidden or me.dir not in ('right', 'left'): return
        for n in me.claw:
            a, h = arm(me, n); g = lambda o: {(x * me.f, y): v for x, y, v in ((*p, v) for p, v in o.items())}; me.claw_out and sc.put(Cell(g(h if n == 'far' else {p: v for p, v in a.items() if p[1] > me.claw[n][1] - 9} | h), True), me.x, me.y, lift=round(me.m['lift']), shadow=False, z=14)
            X, Y, H = tips(me, n); hot = me.claw[n][3] > .5
            if hot and c.lv > 1 and H > 8 and t % (5 - c.lv) == 0: c.burst('ember', X, Y, H, 2, .7, 90 if me.f > 0 else 90, 120, lift=.8, life=14)
            if hot and c.lv > 2 and H > 14: x, y, way, _ = me.claw[n]; q = math.radians(way); px = fire([((x + 7 * math.cos(q + i * .5), y + 7 * math.sin(q + i * .5), 1.5), (x + 5 * math.cos(q + i * .5) - 2, y - 6 + 7 * math.sin(q + i * .5), 1.3), (x - 6 - 3 * noise2(i + 1, t // 3, 3), y - 11 - 5 * noise2(i + 1, t // 3, 4), .4), 1.2) for i in (-1, 0, 1)], t, 3, HOT[2], 0, .9, False); px and sc.put(Cell(g(px), True), me.x, me.y, lift=round(me.m['lift']), shadow=False, z=.2)
    c.each.append(out)
def claws(me, *steps):
    """steps: (Key, {paw: (x, y, way, spread)}): the pose and the hands go together, each hand from where it is (from the foot when it was down)"""
    for K, H in steps:
        A = {}
        for n in H:
            if n not in me.claw: x, y = me.spot(n); me.claw[n] = (x, y - 3, 70., .1)
            A[n] = me.claw[n]
        g = me.play(K); i = 0
        while True:
            u = EASE[K.how]((i + 1) / K.n)
            for n in H: me.claw[n] = tuple(lerp(a, b, u) for a, b in zip(A[n], H[n]))
            try: next(g)
            except StopIteration: break
            i += 1; yield
        for n in H: me.claw[n] = tuple(map(float, H[n]))
def drops(me): me.claw.clear(); me.claw_out = False
