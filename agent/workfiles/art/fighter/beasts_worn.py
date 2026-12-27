# beasts_worn.py: set b's man: he wears one beast, its limbs grow out of his arms and feet, and it runs into the next one. wear() its strokes on his joints, Wearer the man, then his blows
from beasts_play import *
def sub(p, x, y): return p[0] + x, p[1] + y
def rest_neck(H): x, y = H; return [K((x - 2, y, 5), (x + 8, y - 2, 7), (x + 12, y - 11, 7), (x + 5, y - 19, 6.6), (x + 9, y - 27, 6), seed=3, run=0), K((x + 7, y - 28, 8), (x + 14, y - 32, 8.4), (x + 21, y - 30, 5.4), (x + 27, y - 26, 2), seed=8, run=0), K((x + 10, y - 25, 4.6), (x + 16, y - 21, 4), (x + 21, y - 17, 1.6), seed=2, run=0)]
def bite_neck(H, T, open=1): (x, y), (X, Y) = H, T; w = max(8, X - 16 - x); return [K((x - 3, y, 5), (x + w * .3, y + 4, 7), (x + w * .65, (y + Y) / 2 - 7, 7.4), (X - 14, Y - 3, 6.4), seed=3, run=0), K((X - 17, Y - 4, 9), (X - 10, Y - 8 - open, 9), (X - 3, Y - 7 - 2 * open, 6), (X + 3, Y - 3 - open, 2.4), seed=8, run=0), K((X - 15, Y, 5), (X - 8, Y + 4 + open, 4.6), (X, Y + 4 + open, 1.8), seed=2, run=0)]
CUT = ((.42, 2.6, 1, .7), (.54, 2.6, 1, .7), (.66, 2.4, 1, .7))
def hook(H, T=None, k=1): x, y = H; X, Y = T or (x + 17 * k, y - 5 * k); w = X - x; h = max(12 * k, 9 + (y - Y) * .5); top = min(y, Y) - h; return K((x - 1, y + 1, 6), (x + w * .14, y - (y - top) * .62, 5.4), (x + w * .5, top, 5), (x + w * .86, top + 2, 7.4), (x + w * 1.16, (top + Y) / 2, 5), (X, Y, 1.6), seed=6, dry=.8, split=.1, cuts=CUT)
def claws(H, T=None): x, y = H; X, Y = T or (x + 9, y + 2); w = X - x; return [K((x + (0, 3, 1)[i], y - 7 + i * 6, 4), (x + w * .5 + 2, (y + Y) / 2 - (10 if T else 9) + i * 7, 5 if T else 4.4), (X + (i == 1) * 3, Y - 7 + i * 7, 4 if T else 3), (X + 4 + (i == 1) * 2, Y - 2 + i * 7, 1), seed=1 + i, run=0) for i in range(3)]      # three short thick rakes, grass between them
def talons(E, H, k=1): (a, b), (x, y) = E, H; return [K((a, b, 4 * k), ((a + x) / 2 + 1, (b + y) / 2, 6 * k), (x + 1, y, 7 * k), (x + 3, y, 5 * k), seed=2, run=0)] + [K((x + 1, y - 2 + i * 3, 3.4 * k), (x + 5, y - 5 + i * 5, 4 * k), (x + 8, y - 3 + i * 5, 3 * k), (x + 9 - i, y + i * 5, 1), seed=1, run=0) for i in range(3)]      # at rest: a paw round his wrist, three short thick claws spread from it
def thin(L, v): return [K(*[(x, y, w * v) for x, y, w in q.pts], seed=q.seed, run=q.run, white=False) for q in L]
def jaw(m, X, Y, o, k=1): (ax, ay), (bx, by) = m.handat; h = lambda v: v * (.42 + .58 * o); return [K((bx - 3, by - 3, 6), (bx + 7, Y - h(27) * k, 12 * k), (X - 9, Y - h(30) * k, 14 * k), (X + 6 * k, Y - h(27) * k, 11 * k), (X + 17 * k, Y - h(17) * k, 4), seed=8, run=.1, white=False), K((ax - 1, ay, 5), (ax + 12, Y + h(13) * k, 8 * k), (X - 2, Y + h(14) * k, 8 * k), (X + 11 * k, Y + h(11) * k, 5), (X + 17 * k, Y + h(6) * k, 2), seed=2, run=.1, white=False), K((X + 7 * k, Y - h(24) * k, 5 * k), (X + 7 * k, Y - h(17) * k, 4 * k), (X + 5 * k, Y - h(9) * k, 1.2), seed=1, run=0, white=False), K((X + 3 * k, Y + h(12) * k, 4), (X + 4 * k, Y + h(6) * k, 1.2), seed=1, run=0, white=False)]
def coils(H, X, Y, n, wide=13, step=6, fat=6):              # a snake wound round a shell from the foot up; n how many turns are laid
    x, y = H; S = [K((x - 2, y, 5), (x + (X - x) * .4, y + 6, 6), (X - wide - 3, Y + 9, 6), (X - wide + 2, Y + 11, 5), seed=3, run=0)]
    for i in range(math.ceil(n)): v = Y + 8 - i * step; g = min(1, n - i); S.append(K((X - wide, v, 4), (X - wide + wide * .7 * g, v + 4, fat), (X - wide + wide * 1.4 * g, v + 3, fat), (X - wide + 2 * wide * g, v - 3, 3.4), seed=4 + i, run=0))
    if n >= 3: v = Y + 8 - n * step; S += [K((X + wide - 1, v + 2, 4), (X + 4, v - 4, 5), (X - 5, v - 7, 8), (X - 13, v - 6, 7), (X - 19, v - 2, 2), seed=8, run=0)]
    return S
def wear(kind, m, l, T, s):                          # (behind him, before him, prints); T: what a limb reaches for, in his own px: 1 the far hand, 0 the near one, 'F' the far foot
    A, B = m.handat; a, b = m.shoulder; h = m.head; u, o, d = [], [], []; four_ = kind == 'four'
    if kind in ('crane', 'four'):
        for n, q, w in ((1, b, 1), (0, a, -1)): tip = T.get('w%d' % n) or ((q[0] + 37 * w, q[1] - 13) if not four_ else (q[0] + 34 * w, q[1] - 34)); u += [k for g in wing((q[0], q[1] - 1), tip, l) for k in (g if g is not None else [])]
        if not four_: u.append(K((h[0], h[1] - 7, 4.4), (h[0] + 1, h[1] - 15, 3.8), (h[0] + 5, h[1] - 21, 5), (h[0] + 10, h[1] - 20, 3.4), (h[0] + 23, h[1] - 15, 1.2), seed=2)); d.append(('rrr.\n.rrr', h[0] + 1, h[1] - 23, 0))      # its neck and beak over his head, the red crown
        if 'F' in T: x, y = m.footat[1]; X, Y = T['F']; o.append(K((x - 5, y - 5, 5), (x + 2, y - 1, 9), ((x + X) / 2 + 1, (y + Y) / 2, 6), (X, Y, 1.4), seed=5, run=0))
    if s.jaw: f, z, k = s.jaw; X, Y = s.loc((f, 0, 0)); o += thin(jaw(m, X, Y, z, k), .62 + .38 * min(1, z)); d.append(('rrr..\n..rrr', X - 14 * k, Y - (31 * k - 2) * (.42 + .58 * z) + 2, 1)); d.append(('WWW\nWWW\n.WW\n.WW\n..W', X + 5 * k, Y - (24 * k) * (.42 + .58 * z) + 11 * k, 1)); return u, o, d
    if s.wrap: f, n = s.wrap; X, Y = s.loc((f, 0, 0)); o += coils(B, X, Y, n, 14 if f.big else 13, 8 if f.big else 6.4, 4.6)
    elif kind in ('snake', 'four'):
        o += bite_neck(B, T[1]) if 1 in T else rest_neck(B); 1 in T or d.append(('....r\nrrrr.\n....r', B[0] + 20, B[1] - 22, 1))
        if 0 in T and not four_: o += bite_neck(A, T[0])
    if kind == 'tiger' or 'c1' in T:
        for n, H in ((1, B), (0, A)):
            q = T.get('c%d' % n, T.get(n)) if kind == 'tiger' else T.get('c%d' % n); E = m.elbow[n]; back = q[0] < 0 if q else H[0] < -4; z = -1 if back else 1; k = 1.35 if l == 1 else 1
            if q or kind == 'tiger': o += [v.at(0, 0, 1, 0, back) for v in (claws((z * H[0], H[1]), (z * q[0], q[1])) if q else talons((z * E[0], E[1]), (z * H[0], H[1]), k))]
    if kind in ('tiger', 'four'): d.append((HEADS['tiger'], h[0] - 5, h[1] - 7, 0))
    if kind in ('mantis', 'four'):
        if not four_: u.append(hook(B, T.get(1), 1.15))
        q = T.get(0); o.append(hook(A, q, .72) if not (q and q[0] < 0) else hook((-A[0], A[1]), (-q[0], q[1]), .95).at(0, 0, 1, 0, True))
        if not four_: x, y = h; u += [K((x + 2, y - 8, 1.8), (x + 5, y - 17, 1.6), (x + 14, y - 20, 1.2), seed=2), K((x - 1, y - 8, 1.8), (x - 1, y - 18, 1.6), (x + 5, y - 24, 1.2), seed=2)]; d.append(('.##.....##.\n####...####\n###########\n.#########.\n...#####...', x - 5, y - 6, 0))
    return u, o, d
def small(q): p = q.at(); x, y, _ = flat(q)[0]; p.pts = [(x, y, 1)] * 9; return p
def run_(P, Q, k):                                  # strokes P run into strokes Q; what has no partner grows out of its root or dries back into it
    n = max(len(P), len(Q)); P = list(P) + [small(q) for q in Q[len(P):]]; Q = list(Q) + [small(p) for p in P[len(Q):]]; return [blend(p, q, k) for p, q in zip(P, Q)][:n]
# the four stances: tall, still, each known by its black shape
W_ = dict(elbow=(1, -1), knee=(-.3, -.4))
ST = dict(snake=S_(sink=-10, lean=.05, near=(-13, -4), far=(15, -9), feet=((-9, 0), (6, 0)), hands=('fist', 'spear'), **W_), crane=S_(view='down', sink=-11, far=(18, -20), near=(-18, -20), feet=((-3, 0), (5, 0)), elbow=(-.4, .4), knee=(-.3, -.3), hands='beak', front=(1, 1, 1, 1)),
    tiger=S_(sink=-9, lean=.08, near=(-15, -5), far=(16, -8), feet=((-12, 0), (9, 0)), hands='claws', **W_), mantis=S_(sink=-10, lean=.05, near=(15, -3), far=(10, -19), feet=((-10, 0), (7, 0)), elbow=(1, 1), knee=(-.3, -.4), hands='sickle'), four=S_(sink=-11, lean=.02, near=(-15, -7), far=(16, -10), feet=((-11, 0), (9, 0)), hands=('sickle', 'spear'), **W_))
class Wearer(Inker):
    def __init__(s, c, x, y, level): super().__init__(c, x, y, level); s.kind, s.T, s.wrap, s.jaw, s.k, s.n, s.old, s.now = None, {}, None, None, 1, 1, ([], []), ([], [])
    def loc(s, t):
        if len(t) == 2: return t
        f, dx, dy = t; return (f.x - s.x) * s.f + dx, f.y - f.lift - f.high + dy - s.y + s.lift
    def turn(s, n): s.old = s.now; s.k, s.n = 0, n
    def reach(s, fr=2, /, **T): s.T = {{'n': 0, 'f': 1}.get(k, k): v for k, v in T.items()}; s.turn(fr)
    def back(s, n=4): s.T = {}; s.wrap = s.jaw = None; s.turn(n)
    def be(s, kind, n=8): s.kind = kind; s.T = {}; s.rest = ST.get(kind, S['stand']); s.turn(n); x, y, u = s.at(s.man().chest); spray(s.c, s.level, x, y, u + 6, 3 + 2 * s.level, -90); return s.play(Key(s.rest, n, 0, 'both'))
    def tick(s): super().tick(); s.k = min(1, s.k + 1 / s.n)
    def dash(s, dx=40, n=8):
        s.solid = False; s.c.dust(s.x, s.y, 6, s.f); q = s.rest; back = (dx > 0) != (s.f > 0); yield from s.play(Key(q.but(sink=q.sink + 2), 2), Key(q.but(sink=-6, lean=-.08 if back else .22, feet=((-14, 0), (9, 0)), view='right'), n, abs(dx) * (-1 if back else 1), smear='n'), Key(q, 3)); s.solid = True
    def draw(s, sc):
        m = s.man(); u, o, d = wear(s.kind, m, s.level, {k: s.loc(v) for k, v in s.T.items()}, s) if s.kind else ([], [], []); k = EASE['both'](s.k)
        if s.k < 1: u, o = run_(s.old[0], u, k), run_(s.old[1], o, k)
        s.now = u, o; P = [{}, {}]
        for q, L in zip(P, (u, o)): [q.update(k_.draw(s.level)) for k_ in L if max(p[2] for p in k_.pts) > 1.1]
        if s.k > .7: [P[w].update(dab(t, x, y, s.level)) for t, x, y, w in d]
        if NIGHT[0]: P = [lit_rim(q) for q in P]
        put_ = lambda q, z: q and sc.put((lambda e: e.flip() if s.f < 0 else e)(Cell(q, True)), s.x, s.y, lift=s.lift, shadow=False, z=z)
        put_(P[0], -.5); super().draw(sc); put_(P[1], 3)
def change(c, me, kinds, n=11, hit=None):           # light held: the ink on him runs from one beast into the next, a stage each
    keys.press('light', len(kinds))
    for i, k in enumerate(kinds): yield from me.be(k, n); keys.stage(i + 1); yield from c.hold(3)
    keys.let('light')
def strike(c, me, f, p0, p1, kind, T, reach=40, to=(8, 0), load=5, hold=3, n=14, turn=0, die=0, lift=0, ang=0, up=0, tap='light', after=4, push=3):       # load, step in, the beast's limb goes out, touches, two frames with it, let go
    tap and keys.tap(tap); yield from me.play(Key(p0, load, -2, 'both')); go = (f.x - me.x) * me.f - reach - 6 * f.big; fr = max(2, math.ceil(abs(go) / 11)); yield from me.play(Key(p1, fr, go, 'line', 'n', lift=lift)); me.smear = 'n'; f.tok = object(); f.grip = f.grip or not f.big; me.reach(2, **{k: (f, *v) for k, v in T.items()}); yield
    bitten(c, me, f, kind, ang); me.smear = ''; yield
    yield from drag(c, me, f, push, up); big_or(c, me, f, to, n, turn, die); yield from me.play(Key(me.p, hold, 1)); me.back(after)
def snake1(c, me, f, to=(6, 0), **k): return strike(c, me, f, ST['snake'].but(lean=-.1, far=(8, -14), sink=-8), S['thrust'].but(far=(20, -14), near=(-13, -6), elbow=(1, -1), hands=('fist', 'spear'), sink=-6), 'snake', dict(f=(-7, 0)), 46, to, **k)
def crane1(c, me, f, to=(6, 34), **k): return strike(c, me, f, ST['crane'].but(near=(-14, -26), far=(12, -28)), S_(sink=-9, lean=.12, far=(19, -13), near=(-17, -19), feet=((-10, 0), (8, 0)), elbow=(-.4, .4), hands='beak'), 'crane', dict(w1=(-7, 0)), 46, to, **{**dict(n=30, turn=360, up=3, ang=-30), **k})
def tiger1(c, me, f, to=(10, 0), **k): return strike(c, me, f, ST['tiger'].but(sink=-10, lean=-.08, far=(9, -27), near=(-14, -10)), S['rake'].but(near=(-13, -7), elbow=(1, -1), far=(19, -13)), 'tiger', dict(f=(-6, -1)), 36, to, **k)
def mantis1(c, me, f, to=(-4, 5), **k): return strike(c, me, f, ST['mantis'].but(lean=.14, far=(19, -20)), S['pull'].but(far=(18, -17), near=(12, -8), elbow=(1, 1), sink=-8), 'mantis', dict(f=(5, -2)), 40, to, **{**dict(push=-4), **k})
def wring(c, me, f, turns=3, die=1, dx=26):         # the snake's second blow: round the shell from the foot up, then it wrings
    keys.tap('light'); f.tok = object(); f.grip = True; f.turn = 0; f.stunned = 60; d = (f.x - me.x) * me.f - 38; me.wrap = (f, .2); me.turn(3); c.go(me.play(Key(S['thrust'].but(far=(19, -9), near=(-13, -8), elbow=(1, -1), sink=-7, lean=.16, hands=('fist', 'spear')), 5, d, 'out')))
    for j in range(12): me.wrap = (f, .2 + (turns - .2) * (j + 1) / 12); f.lift = max(0, f.lift - 1); yield
    yield from c.hold(3); c.go(me.play(Key(S['pull'].but(sink=-8, lean=-.04, near=(-14, -9), far=(15, -16), hands='fist'), 3, -3, 'snap'))); bitten(c, me, f, 'snake'); f.sq = 1.25; yield
    c.stop = 2; c.jolt = 3
    for j in range(6): f.sq = (1.3, 1.36, 1.3, 1.36, 1.3, 1.2)[j]; f.lean = (.2, -.2, .15, -.15, .1, 0)[j]; yield
    me.back(4); f.sq = 1; f.lean = 0; toss(c, f, dx * me.f, 12, 14, 500, die)
def beak(c, me, f, die=1, tap='light', high=30, reach=24, over=True):       # the crane's second blow: up on both wings, the kick is the beak, it pins the foe from above
    keys.tap(tap); c.go(me.play(Key(S['stand'].but(view='right', sink=-8, near=(-15, -22), far=(14, -23), feet=((-6, -4), (6, -7)), hands='beak'), 7, (f.x - me.x) * me.f - reach, 'out', 'N', lift=high))); me.reach(6, w0=(-40, -36), w1=(40, -36)); yield from c.hold(9); me.T = {}
    f.tok = object(); f.grip = True; d = S_(view='right', lean=-.05, sink=-9, feet=((-5, -8), (13, 1)), far=(12, -25), near=(-16, -22), elbow=(-.5, .5), knee=(-1, -.3), hands='beak'); me.reach(2, F=(f, 1, -4)); me.smear = 'F'; yield from me.play(Key(d, 3, 6, 'into', 'F', lift=max(17, f.lift + 17))); bitten(c, me, f, 'crane', 60); f.sq = .75; yield
    c.stop = 3; c.jolt = 4; c.thud(f.x, f.y, 1.1); f.lift = max(0, f.lift - 8); f.sq = .6; yield; f.sq = .5; yield from c.hold(5); f.sq = .7; gone(c, f) if die else None; me.back(5); c.go(me.play(Key(ST['crane'], 9, -14, 'both', 'N', lift=0))); yield from c.hold(9)
def tear(c, me, fr, fl, die=1, tap='light', to=24):  # the tiger's second blow: both hands at once, one ahead, one behind
    keys.tap(tap); yield from me.play(Key(S_(view='down', sink=-10, far=(5, -24), near=(-5, -24), feet=((-9, 0), (9, 0)), elbow=(-1, 1), hands='claws', front=(1, 1, 1, 1)), 5, 0, 'both')); F = [f for f in (fr, fl) if f]; d0 = me.dir
    for f in F: f.tok = object(); f.grip = True; f.way = None
    me.reach(2, **{k: (f, x, 0) for k, f, x in (('f', fr, -5), ('n', fl, 5)) if f}); me.p = me.p.mix(S['tear'].but(far=(19, -12), near=(-19, -12), sink=-8), .6); yield
    me.p = S['tear'].but(far=(19, -12), near=(-19, -12), sink=-8, lean=0)
    for f in F: sd = 1 if f.x > me.x else -1; me_dir(me, sd, lambda: bitten(c, me, f, 'tiger'))
    yield
    c.stop = 2; c.jolt = 3
    for _ in (0, 1):
        for f in F: f.x += 4 * (1 if f.x > me.x else -1)
        yield
    for i, f in enumerate(F): sd = 1 if f.x > me.x else -1; toss(c, f, to * sd, 12 + 6 * i, 14, 500 * sd, die)
    yield from c.hold(4); me.back(4)
def me_dir(me, sd, fn): d = me.dir; me.dir = 'right' if sd > 0 else 'left'; fn(); me.dir = d
def cross(c, me, f, die=1, to=(22, 6), tap='light', lift=0, load=4):         # the mantis' second blow: two hooks from two sides, the foe between them, even out of the air
    keys.tap(tap); yield from me.play(Key(ST['mantis'].but(view='down', lean=0, near=(-15, -22), far=(17, -23), elbow=(-.6, .6), front=(1, 1, 1, 1)), load, 0, 'both')); go = (f.x - me.x) * me.f - 34; f.tok = object(); f.grip = True; yield from me.play(Key(S['shear'].but(sink=-8), max(2, math.ceil(abs(go) / 11)), go, 'line', 'n', lift=lift)); me.reach(2, f=(f, 5, -3), n=(f, -5, 4)); yield
    bitten(c, me, f, 'mantis', 0, 1.1); yield
    c.stop = 2; c.jolt = 3; me.reach(3, f=(f, -7, 5), n=(f, 6, -4)); me.p = S['shear'].but(sink=-7, far=(14, -9), near=(17, -17)); yield from c.hold(3); toss(c, f, to[0] * me.f, to[1], 12, 700, die); yield from c.hold(4); me.back(5)
    if lift: yield from me.play(Key(ST['mantis'], 6, 0, 'into', lift=0)); c.thud(me.x, me.y, .7)
def bite_both(c, me, F, k=1, die=1, tap='heavy', shake=0):      # heavy, the snake's kill: the jaws grow out of both his arms, the foe between them, and shut
    tap and keys.tap(tap); f = F[0]; d = (f.x - me.x) * me.f - 48 * k ** .5; me.jaw = (f, .5, k); me.turn(6); yield from me.play(Key(S['jaws'].but(sink=-8, lean=.08, far=(14, -24), near=(15, -3)), 7, d, 'both'))
    for j in range(5): me.jaw = (f, .5 + .7 * EASE['out']((j + 1) / 5), k); yield
    yield from c.hold(4); me.p = S['jaws'].but(sink=-6, far=(19, -18), near=(19, -8)); me.jaw = (f, .55, k); yield
    me.jaw = (f, 0, k); [(setattr(q, 'way', None), bitten(c, me, q, 'snake', 0, 1.2)) for q in F]; yield
    c.stop = 3; c.jolt = 5; [setattr(q, 'sq', .72) for q in F]; yield from c.hold(4)
    for j in range(shake):                           # lifted in the jaws and shaken, he stands firm
        for q in F: q.lift = 14 * min(1, (j + 1) / 5); q.lean = .25 * (-1) ** (j // 2)
        yield
    for q in F: q.sq = 1; q.lean = 0
    me.jaw = (Spot(f.x, f.y, f.lift, f.high), 1, k); [toss(c, q, (24 + 8 * i) * me.f, 14 + 8 * i, 14, 500, die) if not q.big else None for i, q in enumerate(F)]; yield from c.hold(5); me.back(5)
def rise_behind(c, me, kind, k, n=12, dx=-16):       # heavy held: the same beast stands up behind him, a body's width upstage
    x, y = me.x + dx * me.f, me.y - 32; S_1, D = beast(kind, x, y, k, me.f); I = Ink(c, me.level, S_1, y, n, D, 0, True); I.at, I.k_ = (x, y), k; shadow(c, lambda j: None if I.dead or I.gone > .4 or j < 4 else I.at, 16); return I
def paw(c, me, I, f, n=2):                           # it strikes what he strikes, over his head
    x, y = I.at; k = I.k_; S_1, D = beast('tiger', x, y, k, me.f); s = me.f; X, Y = f.x, f.y - f.lift - f.high; a, b = x + 15 * k * s, y - 18 * k; S_1[1:3] = [K((a - 3 * s, b, 8), ((a * 2 + X) / 3, min(b, Y) - 12, 8), ((a + 2 * X) / 3 + 4 * s, (b + Y) / 2 - 8, 7), (X - 2 * s, Y - 5, 5), seed=5, run=0), *S_1[2:3]]; return I.bend(S_1, n, 0, D, 'line')
def together(c, me, I, kind, F, p1, T, reach=36, die=1, to=24):    # his blow and its blow are one moment
    f = F[0]; keys.let('heavy'); go = (f.x - me.x) * me.f - reach - 6 * f.big; [setattr(q, 'way', None) for q in F]; yield from me.play(Key(ST[me.kind].but(sink=-10, lean=-.06), 4, -2)); c.go(me.play(Key(p1, 3, go + 2, 'line', 'n'))); yield; me.reach(2, **{k: (f, *v) for k, v in T.items()}); g = F[-1]; c.go(paw(c, me, I, g, 2) if kind == 'tiger' else hooks(c, me, I, [f, g] if g is not f else [f], 2) if kind == 'mantis' else neck(c, me, I, g, 2)); yield; yield
    [bitten(c, me, q, kind, 0, 1.25) for q in F]; yield
    c.stop = 3; c.jolt = 5; c.thud(f.x, f.y, 1.3)
    for _ in (0, 1): [setattr(q, 'x', q.x + 4 * me.f) for q in F if not q.big]; yield
    [toss(c, q, (to + 7 * i) * me.f, 16 + 10 * i, 14, 500, die) for i, q in enumerate(F) if not q.big]; yield from c.hold(6); me.back(5)
