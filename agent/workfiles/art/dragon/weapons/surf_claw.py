# surf_claw.py: chapter 7, surf.py: the forepaw that claws. me.claw = {'near' | 'far': (x, y, way, spread)}: the hand's place from its shoulder (ahead, down), degrees its three claws point (0 ahead, -90 up, 90 down), how far they
# stand apart. While a paw is in it, that foreleg is drawn here instead of in red.py: shoulder, elbow, hand, claws; me.claw_out: the hand once more before the fire
from surf_ride import *
import red
SEG = {1: 8.2, 2: 8.7, 3: 9.2}
_leg = red.leg
def leg(px, P, q, foot, far=False, front=False, s=1):       # the four roots differ by their radius: 4.2 the near foreleg, 3.2 the far one
    me = getattr(q, 'me', None); C = getattr(me, 'claw', None); n = {4.2: 'near', 3.2: 'far'}.get(P[0][2]) if q.side else None
    if C is not None and n: me.root_[n] = P[0][:2]
    if C and n in C:
        if n == 'far': px.update(arm(me, n)[0])
        return
    _leg(px, P, q, foot, far, front, s)
red.leg = leg
def hand(me, n):
    """-> x, y of the wrist in his own frame, how far it stands in the turf 0 .. 1. never further from the shoulder than the leg he stands on is long"""
    x, y, way, _ = me.claw[n]; rx, ry = me.root_[n]; p = min(1, max(0, (way - 62) / 14)); x, y = rx + x, lerp(ry + y, -4.5, p); d = math.dist((x, y), (rx, ry)); r = 2 * SEG[me.level] * .97
    if d > r: x, y = (rx + (x - rx) * r / d, ry + (y - ry) * r / d) if p < .5 else (rx + math.sqrt(max(1, r * r - (y - ry) ** 2)), y)
    return x, y, p
def arm(me, n):
    """-> the whole foreleg, the hand and claws alone: shoulder, elbow, wrist as thick as the leg that stands, scales across it, hooks. raised: the elbow hangs beside the breast, the hand bends down from the wrist; in the turf: elbow up, five hooks in"""
    L = me.level; _, _, way, wide = me.claw[n]; far = n == 'far'; sx, sy = me.root_[n]; x, y, p = hand(me, n); a = SEG[L]; d = max(1., math.dist((sx, sy), (x, y))); ex, ey = (x - sx) / d, (y - sy) / d; h = math.sqrt(max(0, a * a - d * d / 4)); e = -1 + 2 * p
    E_ = sx + ex * d / 2 + ey * h * e, sy + ey * d / 2 - ex * h * e; z = (.94, 1., 1.06)[L - 1]; tone = 'wwk' if far else 'rwk'; J = [(sx, sy, 4.2), (*E_, 3.3), (x, y, 2.5)]; C = [tuple(lerp(u, v, i / 8) * (z if j == 2 else 1) for j, (u, v) in enumerate(zip(A, B))) for A, B in zip(J, J[1:]) for i in range(9)]
    A = red.mass(C, tone, (-.1, -.9) if far else red.BODY[L], raw=True); px = {}
    def ring(o, S): [o.setdefault((q[0] + i, q[1] + j), 'k') for q in S for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (q[0] + i, q[1] + j) not in S]
    ring(px, A); px.update(A)
    for (u, v), m in ((((sx, sy), E_), 1), ((E_, (x, y)), 1 + L)):       # scales: rows across the leg, a dark notch, a lit edge under it
        l = math.dist(u, v) or 1; gx, gy = (v[0] - u[0]) / l, (v[1] - u[1]) / l
        for i in range(m):
            k = (i + .8) / (m + .6) * l
            for r in np.arange(-4, 4.1, .4):
                q = fl(u[0] + gx * (k - abs(r) * .35) - gy * r), fl(u[1] + gy * (k - abs(r) * .35) + gx * r); w = fl(q[0] + gx * 1.2), fl(q[1] + gy * 1.2); q in A and A[q] != 'k' and px.__setitem__(q, 'k' if far else 'w'); w in A and A[w] in 'rw' and px.__setitem__(w, 'r' if far else 'o' if L > 1 else 'r')
    if L > 1: S = red.mass([(E_[0] - ex * 1, E_[1], 1.7), (E_[0] - 2.5 * ex + ey * 2.6 * e, E_[1] - ex * 2.6 * e, 1.1), (E_[0] - 4.5 * ex + ey * 4.4 * e, E_[1] - ex * 4.2 * e, .5)], 'suw' if not far else 'uww'); o = {}; ring(o, S); px = {**o, **px, **{q: v for q, v in S.items() if q not in A}}      # a spur at the elbow
    q = math.radians(way * (1 - p) + 70 * p); f = math.cos(q), math.sin(q); g = -f[1], f[0]; hook, out = {}, {}; l = (5.4, 6.6, 7.6)[L - 1]
    if wide > .05 and p < .6:
        for i in (-1, 0, 1):                         # bone hooks, bent back toward him: the middle one longest
            q_ = q + math.radians(i * 30 * wide - 18); m = l * (1 if i == 0 else .86); r0 = x + f[0] * 2.4 + g[0] * i * 2.7, y + f[1] * 2.4 + g[1] * i * 2.7; m_ = r0[0] + math.cos(q_) * m * .62, r0[1] + math.sin(q_) * m * .62; t_ = q_ + 1.15; hook.update({w: 'u' if v == 'k' else v for w, v in red.mass([(*r0, 1.5), (*m_, 1.15), (m_[0] + math.cos(t_) * m * .5, m_[1] + math.sin(t_) * m * .5, .4)], 'ssu', (.1, -.6)).items()})
        ring(out, hook)
    B = red.mass([(x - g[0] * 1.5, y - g[1] * 1.5, 2.7 * z), (x + f[0] * 1.3, y + f[1] * 1.3, 3. * z), (x + g[0] * 1.5, y + g[1] * 1.5, 2.7 * z)] if p < .6 else [(x - 2, -3.2, 2.5 * z), (x + 1, -3.8, 2.8 * z), (x + 4, -2.8, 2.2 * z)], tone, red.BODY[L] if not far else (-.1, -.9)); o = {}; ring(o, B); out.update({w: v for w, v in o.items() if w not in hook}); out.update(hook); out.update(B)
    for i in (-1, 0, 1): w = fl(x + f[0] * 1.6 + g[0] * i * 2.3), fl(y + f[1] * 1.6 + g[1] * i * 2.3); p < .6 and w in out and out.__setitem__(w, 'o' if not far else 'r')
    if p >= .6:                                      # in the turf: five dark hooks, earth between them
        for i in range(5): X = fl(x - 3.4 * z + i * 2 * z); out.update({(X, -3): 's', (X, -2): 'u', (X, -1): 'k', (X, 0): 'k', (X + 1, 1): 'k', (X + 1, 0): 'w', (X + 1, -1): 'w', (X + 1, -2): 'k'}); L > 1 and i % 2 and out.__setitem__((X + 1, 1), 'o')
    px.update(out); cut = lambda o: {p: v for p, v in o.items() if p[1] <= 2}; return cut(px), cut(out)
def rakes(me, n):                                   # the way his three claws went through the air: three thin torn lines, white at the claw
    T = []
    def d(sc, t):
        if me.smearing and n in me.claw and n in me.root_: x, y, _ = hand(me, n); T.append((me.x + me.f * x, y - me.m['lift'], me.claw[n][2], me.f, t))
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
    x, y, p = hand(me, n); q = math.radians(me.claw[n][2]); return me.x + me.f * (x + 6 * math.cos(q) * (1 - p) + 2 * p), me.y + (-4 if n == 'far' else 2), max(0, -(y + 6 * math.sin(q))) * (1 - p)
def clawed(c, me):
    """once a clip: he can claw"""
    me.claw = {}; me.root_ = {}; me.claw_out = False
    me.part('arm', lambda px, q, p: q.side and 'near' in me.claw and px.update(arm(me, 'near')[0]))
    for n in ('near', 'far'): c.each.append(rakes(me, n))
    def out(sc, t):                                 # the hand before the fire it tore up; at 2 its claws shed embers, at 3 they burn
        if not me.claw or me.hidden or me.dir not in ('right', 'left'): return
        for n in me.claw:
            a, h = arm(me, n); g = lambda o: {(x * me.f, y): v for x, y, v in ((*p, v) for p, v in o.items())}; me.claw_out and sc.put(Cell(g(h if n == 'far' else {p: v for p, v in a.items() if p[1] > hand(me, n)[1] - 7} | h), True), me.x, me.y, lift=round(me.m['lift']), shadow=False, z=14)
            X, Y, H = tips(me, n); hot = me.claw[n][3] > .5
            if hot and c.lv > 1 and H > 8 and t % (5 - c.lv) == 0: c.burst('ember', X, Y, H, 2, .7, 90 if me.f > 0 else 90, 120, lift=.8, life=14)
            if hot and c.lv > 2 and H > 14: way = me.claw[n][2]; x, y, _ = hand(me, n); q = math.radians(way); px = fire([((x + 7 * math.cos(q + i * .5), y + 7 * math.sin(q + i * .5), 1.5), (x + 5 * math.cos(q + i * .5) - 2, y - 6 + 7 * math.sin(q + i * .5), 1.3), (x - 6 - 3 * noise2(i + 1, t // 3, 3), y - 11 - 5 * noise2(i + 1, t // 3, 4), .4), 1.2) for i in (-1, 0, 1)], t, 3, HOT[2], 0, .9, False); px and sc.put(Cell(g(px), True), me.x, me.y, lift=round(me.m['lift']), shadow=False, z=.2)
    c.each.append(out)
def claws(me, *steps):
    """steps: (Key, {paw: (x, y, way, spread)}): the pose and the hands go together, each hand from where it is (from the foot when it was down)"""
    for K, H in steps:
        A = {}
        for n in H:
            if n not in me.claw: me.claw[n] = (1. + 2 * (n == 'far'), 13., 60., .1)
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
