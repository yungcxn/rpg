# surf_claw.py: chapter 7, surf.py: the wing arm that claws. me.claw = {'near' | 'far': (x, y, way, spread)}: the wrist's place from its shoulder (ahead, down), degrees its three claws point (0 ahead, -90 up, 90 down), how far they
# stand apart. While a claw is in it, that arm is off the ground (knuckle.led), its fingers stream behind, and three hooks of bone stand at the wrist; me.claw_out: the hand once more before the fire
from surf_ride import *
from knuckle import led, SPAN
import red
HOME_ = dict(near=(1., 13.), far=(3., 13.))         # where the wrist stands when it bears him
def raised(y, p): return y - (13 if y < 3 else 5) * (1 - p) * min(1, max(0, (11 - y) / 6))      # the plays were written for a short foreleg: an arm goes up as high as his chin and ahead of it: at the snout the hand is a ball he bites
def hand(me, n):
    """-> x, y of the wrist in his own frame, how far it stands in the turf 0 .. 1. never further from the shoulder than the arm is long"""
    x, y, way, _ = me.claw[n]; rx, ry = me.root_[n]; z = SPAN[me.body]; p = min(1, max(0, (way - 62) / 14)); high = min(1, max(0, (11 - y) / 6)) * (1 - p); x, y = rx + (x + 4 * p + 8 * high) * z, lerp(ry + (raised(y, p) + 9 * high) * z, -4., p); d = math.dist((x, y), (rx, ry)); r = 25 * z
    if d > r: x, y = (rx + (x - rx) * r / d, ry + (y - ry) * r / d) if p < .5 else (rx + math.sqrt(max(1, r * r - (y - ry) ** 2)), y)
    return x, y, p
def off_ground(me, n): x, y, *_ = me.claw[n]; return min(1., math.dist((x, y), HOME_[n]) / 7)
def lifts(r, m, me):                                # a shape: the arms that claw leave the ground
    if me.dir not in ('right', 'left'): return
    for a, n in ((r.far, 'far'), (r.near, 'near')):
        me.root_[n] = a.sh[:2]
        if n in me.claw: x, y, p = hand(me, n); dx, dy = x - a.sh[0], y - a.sh[1]; led(a, math.degrees(math.atan2(-dy, dx)), math.hypot(dx, dy) / SPAN[me.body], off_ground(me, n), me, True, n == 'near', .5 * (1 - p), lerp(172, 142, p))
HIDE = dict(violet=('nnk', 'nkk'), white=('Wyb', 'yyb')); EDGE = dict(violet='p', white='W')      # dark as his arm, lit along the upper edge only
def arm(me, n):
    """-> the forearm and the hand, the hand and claws alone, both as they are seen, for before the fire: raised three hooks bent down from the wrist, in the turf five of them in"""
    L = me.level; _, _, way, wide = me.claw[n]; far = n == 'far'; x, y, p = hand(me, n); z = SPAN[me.body] * (.95, 1.02, 1.08)[L - 1]; sx, sy = me.root_[n]; tone = HIDE[me.coat][far]; on = off_ground(me, n); E_ = (sx + x) / 2 + 1, min(sy, (sy + y) / 2) - 5 * z
    def ring(o, S): [o.setdefault((q[0] + i, q[1] + j), 'k') for q in S for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (q[0] + i, q[1] + j) not in S]
    A = red.mass([(*E_, 2.6 * z), ((E_[0] + x) / 2, (E_[1] + y) / 2, 2.4 * z), (x, y, 2.2 * z)], tone, (-.05, -.8)); px = {}; ring(px, A); px.update(A)
    q = math.radians(way * (1 - p) + 70 * p); f = math.cos(q), math.sin(q); g = -f[1], f[0]; hook, out = {}, {}; l = (5.6, 7., 8.4)[L - 1] * z
    if wide * on > .05 and p < .6:
        for i in (-1, 0, 1):                         # bone hooks, bent back toward him: the middle one longest
            q_ = q + math.radians(i * 30 * wide - 18); m = l * (1 if i == 0 else .86) * min(1, .3 + on); r0 = x + f[0] * 2.4 + g[0] * i * 2.7, y + f[1] * 2.4 + g[1] * i * 2.7; m_ = r0[0] + math.cos(q_) * m * .62, r0[1] + math.sin(q_) * m * .62; t_ = q_ + 1.15; hook.update({w: 'u' if v == 'k' else v for w, v in red.mass([(*r0, 1.5), (*m_, 1.15), (m_[0] + math.cos(t_) * m * .5, m_[1] + math.sin(t_) * m * .5, .4)], 'ssu', (.1, -.6)).items()})
        ring(out, hook)
    B = red.mass([(x - g[0] * 1.5, y - g[1] * 1.5, 2.7 * z), (x + f[0] * 1.3, y + f[1] * 1.3, 3. * z), (x + g[0] * 1.5, y + g[1] * 1.5, 2.7 * z)] if p < .6 else [(x - 2, -3.2, 2.5 * z), (x + 1, -3.8, 2.8 * z), (x + 4, -2.8, 2.2 * z)], tone, (-.1, -.8)); far or B.update({(a, b): EDGE[me.coat] for a, b in B if (a, b - 1) not in B}); o = {}; ring(o, B); out.update({w: v for w, v in o.items() if w not in hook}); out.update(hook); out.update(B)
    if p >= .6:                                      # in the turf: five dark hooks, earth between them
        for i in range(5): X = fl(x - 3.4 * z + i * 2 * z); out.update({(X, -3): 's', (X, -2): 'u', (X, -1): 'k', (X, 0): 'k', (X + 1, 1): 'k', (X + 1, 0): 'w', (X + 1, -1): 'w', (X + 1, -2): 'k'})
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
    me.shapes.append(lifts); show_ = lambda n: lambda px, q, p: q.side and n in me.claw and off_ground(me, n) > .4 and px.update(arm(me, n)[1]); me.part('tail', show_('far')); me.part('head', show_('near'))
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
