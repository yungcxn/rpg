# sky_wing.py: the wings of chapter sky, drawn new on his settled body: an arm of bone and two or three fingers with wine leather between them. each set carries them another way:
# a the fist of the wing stands on the ground beside him, b one long blade laid back, c folded, quills along its hinder edge. used by sky.py only
from tall import *
from red import lay, poly, crv, wave
# a wing: wa, va = near, far arm (shoulder to elbow: degrees, px; elbow to wrist: degrees, px), wf, vf = its fingers (degrees, px) each. 0 ahead, -90 up, -180 back, -270 down
def P(a, f, fa=None, ff=None, **k): fa = fa or (a[0] + 6, a[1], a[2] + 5, a[3]); return dict(wa=tuple(map(float, a)), wf=tuple(map(float, f)), va=tuple(map(float, fa)), vf=tuple(map(float, ff or [v + 5 * (i % 2 == 0) for i, v in enumerate(f)])), **k)
REST_ = dict(
    a=(P((-32, 8, 64, 22), (-118, 27, -146, 21), (-30, 14, 60, 24), (-104, 30, -126, 22)), P((-32, 8, 64, 23), (-116, 31, -146, 25), (-30, 15, 58, 26), (-102, 35, -124, 26)), P((-32, 8, 64, 19), (-116, 34, -148, 28), (-30, 16, 58, 22), (-101, 39, -124, 29))),
    b=(P((-140, 12, -150, 9), (-178, 34, -196, 19)), P((-136, 12, -146, 11), (-173, 41, -196, 23)), P((-132, 12, -132, 12), (-160, 46, -192, 25))),
    c=(P((-160, 11, -78, 11), (-203, 25, -223, 23, -244, 17)), P((-158, 11, -76, 13), (-197, 29, -219, 26, -242, 20)), P((-156, 12, -78, 15), (-190, 31, -213, 29, -238, 23))))
FRONT_ = dict(a=((-30, 11, 70, 21), (-78, 27, -50, 24)), b=((-50, 11, -30, 9), (62, 30, 74, 19)), c=((-40, 11, -72, 12), (48, 25, 66, 23, 84, 18)))      # his left half, x outward
SPAN = (.8, .93, 1.)
def ray(p, a, l): a = math.radians(a); return p[0] + math.cos(a) * l, p[1] + math.sin(a) * l
def bones(root, a, f, z): E = ray(root, a[0], a[1] * z); W = ray(E, a[2], a[3] * z); return E, W, [ray(W, f[i], f[i + 1] * z) for i in range(0, len(f), 2)]
def limb(Q, tone='rwk', at=(-.2, -.85), n=9):       # x y radius, light from the upper left
    C = crv(Q, n) if len(Q) > 2 else [tuple(lerp(u, v, i / n) for u, v in zip(*Q)) for i in range(n + 1)]; o = {}
    for x in range(math.floor(min(c[0] - c[2] for c in C)), math.ceil(max(c[0] + c[2] for c in C)) + 1):
        for y in range(math.floor(min(c[1] - c[2] for c in C)), math.ceil(max(c[1] + c[2] for c in C)) + 1):
            d, a, b, r = min((math.hypot(x - a, y - b) / max(r, .5), a, b, max(r, .5)) for a, b, r in C)
            if d <= 1: l = (-(x - a) * .55 - (y - b) * .83) / max(r, 1); o[x, y] = tone[0] if l >= at[0] else tone[1] if l >= at[1] else tone[2]
    return o
def bow(a, b, k): m = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2; dx, dy = b[0] - a[0], b[1] - a[1]; return (m[0] - dy * k, m[1] + dx * k)       # the middle of a line, k of its length off it
def edge(a, b, c, n=8): return [((1 - t) ** 2 * a[0] + 2 * t * (1 - t) * c[0] + t * t * b[0], (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * c[1] + t * t * b[1]) for t in (i / n for i in range(n + 1))]
def leather(W, T, end, deep=.42):                   # between the fingers and home to the body; its hinder edge hangs in bows
    Q = [W, T[0]]
    for a, b in zip(T, T[1:] + [end]): m = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2; Q += edge(a, b, (lerp(m[0], W[0], deep), lerp(m[1], W[1], deep)))[1:]
    return Q
def quill(p, a, l, lv, bend=0.):                    # black, its end bone; two px thick where it is thickest
    q = ray(p, a, l); C = edge(p, q, bow(p, q, bend), 24); o = {}
    for i, (x, y) in enumerate(C):
        k = i / 24; X, Y = math.floor(x + .5), math.floor(y + .5); o[X, Y] = 'W' if k > .93 else 's' if k > .78 else 'n' if .2 < k < .6 else 'k'
        if .12 < k < .7: n = (0, 1) if abs(math.cos(math.radians(a))) > .7 else (1, 0); o.setdefault((X + n[0], Y + n[1]), 'k')
    return o
def horn(o, at, a, lv, far):                        # the fist of set a: a slab across the arm, wider than long, never round: 1 a flat stump, 2 cloven with a studded brow, 3 a hammer: dark horn, a hard white edge, worn face. the thumb claw over it
    x, y = at; r = math.radians(a); ca, sa = math.cos(r), math.sin(r); R = lambda u, v: (x + ca * u - sa * v, y + sa * u + ca * v)
    B = ([(-2.4, -2), (-1.8, 4.4), (2.6, 5), (3, -4.6), (-.6, -4.8)], [(-2.6, -2), (-2.2, 5), (3.6, 6.2), (3.8, 1.6), (1, .4), (4.2, -.8), (3.8, -5.8), (-1.2, -6)],
         [(-2.6, -3), (-3, 7), (4.4, 8), (4.8, 3), (3.6, 0), (5, -7.6), (-2.6, -8.4)])[lv - 1]; q = poly([R(u, v) for u, v in B], 'u')
    for i, j in q:
        u, v = (i - x) * ca + (j - y) * sa, -(i - x) * sa + (j - y) * ca; l = -(i - x) * .5 - (j - y) * .8
        q[i, j] = ('u' if u < -1.2 else 'k') if far else ('W' if u < -1 or abs(v) > 6 and u < 2 else 'w' if u < 2.6 else 'k') if lv > 2 else 'W' if u < .4 and l > -2.5 else 'u' if u < 1.8 else 'w'
    lay(o, q)
    if not far: [o.__setitem__(p, 'k') for v in ((-1,), (-2, 2), (-3, 2))[lv - 1] for p in line_(R(-.4, v), R(3.6, v * 1.2))]      # its knuckles
    c = R(-3, -2); lay(o, limb([(*c, 1.4), (*ray(c, a - 112, 3 + lv), 1.1), (*ray(ray(c, a - 112, 3 + lv), a - 74, 1.5 + .7 * lv), .4)], 'uwk' if far else 'WWu'))
def line_(a, b): n = max(1, round(max(abs(a[0] - b[0]), abs(a[1] - b[1])))); return [(math.floor(lerp(a[0], b[0], i / n) + .5), math.floor(lerp(a[1], b[1], i / n) + .5)) for i in range(n + 1)]
def paint(px, set_, lv, root, a, f, end, far=False, t=0, stir=0., stand=0., short=0, z=None, fold=0.):
    """one wing in px, facing right. short: quills gone from it; stand 1: they stand up"""
    z = z or SPAN[lv - 1]; E, W, T = bones(root, a, f, z); T = [(x, y + stir * (1 - i * .35)) for i, (x, y) in enumerate(T)]; skin = 'k' if far else 'w'; o = {}; bone_ = 'wkk' if far else 'uwk' if set_ == 'a' else 'rwk'; deep = (.5, .44, .4)[lv - 1]
    if set_ == 'b': return blade(px, lv, root, E, W, T, end, far)
    if set_ == 'c': bristles(px, lv, W, E, T, end, far, t, stand, short, z)
    if set_ == 'a': F = lerp(W[0], E[0], fold), lerp(W[1], E[1], fold); T = [(F[0] + x - W[0], F[1] + y - W[1]) for x, y in T]; fist, W = W, F; end = lerp(E[0], root[0], .8) - 3 * fold, lerp(E[1], root[1], .8) + 5 * fold       # folded its fingers lie back to the elbow: the arm before it is bare
    q = poly(leather(W, T, end, deep), skin)
    if not far:                                     # light on the leather: each field pale along the finger over it
        for u, v in zip(T, T[1:] + [end]):
            for p in poly([W, u, (lerp(u[0], v[0], .3), lerp(u[1], v[1], .3))], 'u'): p in q and kept(p[0], p[1], .5) and q.__setitem__(p, 'u')
    if set_ == 'a' and lv == 1: q = {p: v for p, v in q.items() if not (math.dist(p, T[1]) < 8 and noise2(p[0] // 2, p[1] // 2, 4) < .3)}
    lay(px, q)
    for i, tip in list(enumerate(T))[::-1]: m = bow(W, tip, .05); lay(px, limb([(*W, 1.7), (*m, 1.5 + .15 * lv), (*tip, .5)], bone_, (.25, -.8) if set_ == 'a' else (-.05, -.8)))
    if set_ == 'a':
        arm = 'wkk' if far else 'uwk'; lay(px, limb([(*root, 3), (*E, 2.6)], 'rwk' if not far else arm)); lay(px, limb([(*E, 2.9), (*bow(E, fist, -.05), 1.7), (*fist, 1.6 + .2 * lv)], arm, (.35, -.7))); d = math.radians(a[2] - 90); cd, sd = math.cos(d), math.sin(d)
        for k, h in ((.1, 7.5), (.42, 5.5), (.66, 6.5))[:(0, 3, 2)[lv - 1]]: x, y = lerp(E[0], fist[0], k), lerp(E[1], fist[1], k); lay(px, limb([(x + cd * 2.4, y + sd * 2.4, 1.3), (x + cd * h + sd * 2, y + sd * h - cd * 2, .4)], 'uwk' if far else 'WWu'))      # spurs up the arm, leaning back: they break its outline
        horn(px, fist, lerp(a[2], 90, .8 * fold), lv, far)      # set on the ground it lies flat
    else: lay(px, limb([(*root, 3), (*E, 2.4)], 'rwk' if not far else bone_)); lay(px, limb([(*E, 2.6), (*W, 1.9 + .2 * lv)], bone_))
    if set_ == 'a': return
    x, y = W; lay(px, limb([(x, y, 1.2), (x + 2.6, y - 3.4 - lv * .6, .4)], 'uuw' if far else 'ssu'))
belly = lambda u: (.55 + .45 * min(1, u * 3.2)) * (1 - max(0, (u - .3) / .7) ** 1.35)
def blade(px, lv, root, E, W, T, end, far):         # set b: one long finger with an edge before it, a short one that holds the leather
    A, B = T; crook = (.03, .07, .17)[lv - 1] * (-1 if (A[0] - W[0]) * (B[1] - W[1]) - (A[1] - W[1]) * (B[0] - W[0]) > 0 else 1); up = edge(W, A, bow(W, A, -crook), 30); thick = (7, 7.5, 6)[lv - 1]; C = [B, ((W[0] + B[0]) / 2, (W[1] + B[1]) / 2)]
    dx, dy = A[0] - W[0], A[1] - W[1]; l = math.hypot(dx, dy) or 1; n = (-dy / l, dx / l); n = n if (B[0] - W[0]) * n[0] + (B[1] - W[1]) * n[1] > 0 else (-n[0], -n[1])
    low = [(x + n[0] * thick * belly(i / 30), y + n[1] * thick * belly(i / 30)) for i, (x, y) in enumerate(up)]
    q = poly([W, ((W[0] + B[0]) / 2 + n[0] * 0, (W[1] + B[1]) / 2), B, *edge(B, end, (lerp((B[0] + end[0]) / 2, W[0], .4), lerp((B[1] + end[1]) / 2, W[1], .4)))[1:]], 'k' if far else 'w'); lay(px, q)
    lay(px, limb([(*W, 1.6), (*bow(W, B, .05), 1.5), (*B, .5)], 'wkk' if far else 'rwk', (-.05, -.8)))
    q = poly(up + low[::-1], 'k' if far else 'w')
    if not far: q.update({p: 'u' for p in poly(up + [(lerp(a, c, .55), lerp(b, d, .55)) for (a, b), (c, d) in zip(up, low)][::-1], 'u') if p in q and lv > 1})
    lay(px, q); e = {}
    for i, (u, v) in enumerate(zip(up, up[1:])):
        for p in line_(u, v): e[p] = ('u' if lv < 3 else 's') if far else ('s', 'W', 'W')[lv - 1]; lv > 1 and i < 24 and e.setdefault((p[0] + math.floor(n[0] + .5), p[1] + math.floor(n[1] + .5)), 'u' if far else ('s', 's', 'y')[lv - 1])
    lay(px, e)
    if lv == 2:                                     # bites out of it, uneven, each a step deep
        for k, w in ((.3, 1), (.55, 2), (.8, 1)):
            for i in range(-w, w + 1): x, y = up[min(30, round(k * 30) + i)]; [px.__setitem__((math.floor(x + n[0] * j + .5), math.floor(y + n[1] * j + .5)), 'k') for j in range(-1, w + 2 - abs(i))]
    lay(px, limb([(*root, 3), (*E, 2.3)], 'wkk' if far else 'rwk')); lay(px, limb([(*E, 2.4), (*W, 2)], 'wkk' if far else 'rwk')); lay(px, limb([(*W, 1.5), (*ray(W, math.degrees(math.atan2(-dy, -dx)), 4 + lv), .4)], 'uuw' if far else 'ssu'))
COUNT = (4, 7, 11)
def bristles(px, lv, W, E, T, end, far, t, stand, short, z):
    """set c: quills rooted along the hind finger edges and the arm, longest in the middle, never even"""
    n = COUNT[lv - 1]; way = [E, W, T[0], T[1]] if lv == 3 else [W, T[0], T[1]]
    for i in range(n):
        if i % n < short: continue
        k = (i + .5) / n; m = len(way) - 1; j = min(m - 1, int(k * m)); u = k * m - j; a, b = way[j], way[j + 1]
        if j == m - 1: p = (lerp(W[0], T[1][0], .35 + .6 * u), lerp(W[1], T[1][1], .35 + .6 * u))
        else: p = lerp(a[0], b[0], u), lerp(a[1], b[1], u)
        base = math.degrees(math.atan2(T[0][1] - W[1], T[0][0] - W[0])); d = base + lerp(-14, 26, k) + (noise2(i, 3, 7) - .5) * 16 + stand * lerp(62, 10, k) * (1 if math.cos(math.radians(base)) < 0 else -1); l = (9 + 7 * noise2(i, 9, 2)) * (.82, .95, 1.05)[lv - 1] * (1 + .15 * stand)
        if lv == 2 and i == 4 and not far: d += 24 + 9 * math.sin(t * .21); p = p[0], p[1] + 2       # the loose one
        lay(px, quill(p, d, l, lv, .06))
def tilted(q, deg, up):                             # the whole of him turned in the air, nose down: quarters as they are, the rest by three shears, so no px is lost or doubled
    n = round(deg / 90); a = math.radians(deg - 90 * n); T, S = -math.tan(a / 2), math.sin(a); o = {}; R = lambda v: math.floor(v + .5)
    for (x, y), v in q.px.items():
        y += up
        for _ in range(n % 4): x, y = -y, x
        x += R(T * y); y += R(S * x); x += R(T * y); o[x, y - up] = v
    return Cell(o, q.glow)
class Sky(Dragon):
    """him with the wings of a set as his weapon. Key(dict(W[set]['name'], chest=..), n): wa wf va vf are numbers of his pose like any other. stand: his quills. short: how many are gone from each wing"""
    def __init__(s, c, x, y, level, set_, dir='right'): s.set = set_; s.short = [0, 0]; s.bone = {}; s.black = False; s.home = {**REST_[set_][level - 1], 'stand': 0., 'tilt': 0., 'fold': float(set_ == 'a')}; super().__init__(c, x, y, level, dir, rest=dict(s.home))
    def cell(s):
        old = red.wing
        def mine(px, q, root, wrist, tips, wide, bow_, far=False, s_=1, turned=False, **k):
            s_ = k.get('s', s_); A = red.AGE[s.level]; m = s.m if 'wa' in s.m else {**s.home, **s.m}; n_ = len(gait.moves('idle', s.level)); stir = 1.7 * math.sin(math.tau * (s.i % n_) / n_ * max(1, round(n_ / 34)) + far) if s.calm else 0; t = s.c.t; r = (root[0] * A[0], root[1] * A[1])
            w_, f_ = (m['va'], m['vf']) if far else (m['wa'], m['wf']); s.bone[far] = bones(r, w_, f_, SPAN[s.level - 1])
            if s.dir in ('right', 'left'): mid = m['hip'][0] * .5 + m['chest'][0] * .5; paint(px, s.set, s.level, r, m['va'] if far else m['wa'], m['vf'] if far else m['wf'], ((-9 + mid + 4 * far) * A[0], (-13 + m['hip'][1]) * A[1]), far, t, stir, m.get('stand', 0), s.short[far], fold=m.get('fold', 0))
            else:
                g = {}; a, f = FRONT_[s.set]; a = m.get('front', (a, f))[0] if 'front' in m else a; paint(g, s.set, s.level, (abs(r[0]), r[1]), a, f, (7 * A[0], -11 * A[1]), False, t, stir, m.get('stand', 0), s.short[far], fold=m.get('fold', 0)); px.update({(x * s_, y): v for (x, y), v in g.items()})
        red.wing = mine
        try: q = super().cell()
        finally: red.wing = old
        q = tilted(q, s.m.get('tilt', 0) * s.f, 15) if abs(s.m.get('tilt', 0)) > 2 else q; return Cell({p: 'k' for p in q.px}, True) if s.black else q
    def go(s, dx, dy=0, run=False, hold=None, **k):
        keep = {n: s.home[n] for n in ('wa', 'wf', 'va', 'vf', 'stand', 'fold')}
        def h(m, i):
            if s.set == 'a':                        # on his wrists like a bat: one fist lifts and swings ahead while the other bears him
                w = dict(keep)
                for n, o_ in (('wa', 0), ('va', math.pi)): u = i * (.62 if run else .3) + o_; v = keep[n]; w[n] = (v[0] - 5 * max(0, math.cos(u)), v[1], v[2] - 13 * math.sin(u), v[3] - 6 * max(0, math.cos(u)))
                return {**m, **w}
            b = math.sin(i * (.9 if run else .42)); w = {n: v if n in ('stand', 'fold') else tuple(q + (2.2 * b * (1 if n[0] == 'w' else -1) if j % 2 == 0 else 0) for j, q in enumerate(v)) for n, v in keep.items()}; m = {**m, **w}; return hold(m, i) if callable(hold) else {**m, **(hold or {})}
        yield from super().go(dx, dy, run, h, **k)
