# beasts_worn.py: set b's man: he wears one beast, its limbs grow out of his arms and feet, and it runs into the next one. wear() its strokes on his joints, Wearer the man, then his blows
from beasts_play import *
def sub(p, x, y): return p[0] + x, p[1] + y
class Print:                                         # a print of the brush that lives like a stroke: it comes, moves, dries and climbs. E the eye
    def __init__(s, text, x, y): s.text, s.x, s.y, s.pts = text, x, y, [(x, y, 9)]
    def draw(s, l, grow=1, gone=0):
        q = dab(s.text.replace('E', HEART[l]), s.x, s.y, l); g = max(gone, 1 - grow) if grow < 1 or gone else 0
        if l == 1: q = {p: 'k' if c == 'n' and (p[0], p[1] + 1) not in q else c for p, c in q.items()}      # the thin ink's edge below
        return {(x, y - round(gone * gone * 10 * noise2(x // 2, 5, 3))): c for (x, y), c in q.items() if not g or noise2(x // 2, y // 2, 11) > g * 1.1 - .08}
VIPER = {0: """
......#####.......
...##########.....
.#######E#######..
#########E########
##################
##########....####
#######........##.
.############.....
...###########....
......######......""", 1: """
.....######.......
...##########.....
.#######EE######..
#########E########
##################
###########..#####
########......#.##
######........#..#
#######...........
.#########........
...############...
.....###########..
.........######...""", 2: """
....#######.......
..###########.....
.######EE#######..
#########E########
##################
##############.###
.####.....####....
.################.
...##############.
......########...."""}
def tongue(x, y): return Print('....r\nrrrr.\n....r', x, y)
def rest_neck(H): x, y = H; x += 3; return [K((x, y, 5), (x + 7, y + 1, 7), (x + 14, y - 4, 7.6), (x + 13, y - 12, 7), (x + 9, y - 19, 7), (x + 12, y - 25, 7), seed=3, run=0), Print(VIPER[0], x + 7, y - 24), tongue(x + 24, y - 26)]      # out of his fist, low, and up ahead of him
def bite_neck(H, T, open=1): (x, y), (X, Y) = H, T; x += 3; w = max(4, X - 15 - x); return [K((x, y + 1, 5), (x + w * .3, y + 5, 7), (x + w * .65, (y + Y) / 2 + 1, 7.4), (X - 12, Y - 1, 7), seed=3, run=0), Print(VIPER[open], X - 14, Y + 6)]
CUT = ((.42, 2.6, 1, .7), (.54, 2.6, 1, .7), (.66, 2.4, 1, .7))
def hook(H, T=None, k=1): x, y = H; X, Y = T or (x + 17 * k, y - 5 * k); w = X - x; h = max(12 * k, 9 + (y - Y) * .5); top = min(y, Y) - h; return K((x - 1, y + 1, 6), (x + w * .14, y - (y - top) * .62, 5.4), (x + w * .5, top, 5), (x + w * .86, top + 2, 7.4), (x + w * 1.16, (top + Y) / 2, 5), (X, Y, 1.6), seed=6, dry=.8, split=.1, cuts=CUT)
def claws(H, T=None): x, y = H; X, Y = T; return [K((x + 2, y - 2 + i * 2, 3.4), ((x + X) / 2 + 1, (y + Y) / 2 - 8 + i * 6, 4.8), (X + (i == 1) * 3 - 1, Y - 8 + i * 7, 4), (X + 3 + (i == 1) * 2, Y - 3 + i * 7, 1), seed=1 + i, run=0) for i in range(3)]      # three rakes out of his fist, grass between them
def talons(H, k=1): x, y = H; return [K((x + 1, y - 2 + i * 2, 3 * k), (x + 4 + (i == 1), y - 6 + i * 5.5, 3.6 * k), (x + 8 + (i == 1) * 2, y - 5 + i * 5.5, 3 * k), (x + 10 + (i == 1) * 2, y - 1 + i * 5.5, 1), seed=1, run=0) for i in range(3)]      # at rest: three short claws spread from his fist
def spurs(F, z, T=None): x, y = F; X, Y = T or (x + 10 * z, y - 2); return [K((x + 1 * z, y - 5 + i * 2, 2.4), ((x + X) / 2 + 1 * z, (y + Y) / 2 - 8 + i * 5, 3.2), (X + (i == 1) * 2 * z, Y - 6 + i * 5, 2.8), (X + 2 * z, Y - 3 + i * 5, 1), seed=1, run=0) for i in range(3)]      # the same on his boots, low over the grass
PELT = """
......#..........#................
....####........####..............
....#####..##..#####..............
....###############...............
....#################.............
...#######c###c#########..........
..#######c###c####EE######........
..######c###c#####.EE#######......
.#######c##########.#########....
.##############################...
.##############################...
##############################....
###########..........#########....
#########.............#..#.###....
#######..................#...#....
######............................
#######...........................
.######...........................
..####............................
...###............................
.....#............................"""
def feelers(h): x, y = h; return [K((x + 2, y - 8, 1.8), (x + 5, y - 17, 1.6), (x + 14, y - 20, 1.2), seed=2), K((x - 1, y - 8, 1.8), (x - 1, y - 18, 1.6), (x + 5, y - 24, 1.2), seed=2), Print('.##.....##.\n####...####\n###########\n.#########.\n...#####...', x - 5, y - 6)]
def craneneck(h, fly): x, y = h; return [K((x - 3, y - 6, 4.4), (x - 5, y - 11, 3.6), (x, y - 15, 3.2), (x + 7, y - 16, 3.4), seed=2), K((x + 8, y - 16, 5), (x + 12, y - 16, 4.6), (x + 16, y - 15, 2.8), (x + 30, y - 11, 1), seed=2), Print('.rrr\nrrrr', x + 7, y - 18)] if fly else [K((x - 3, y - 6, 4.4), (x - 5, y - 13, 3.6), (x - 2, y - 20, 3.2), (x + 2, y - 25, 3.4), seed=2), K((x + 2, y - 27, 5), (x + 7, y - 27, 4.6), (x + 11, y - 26, 2.8), (x + 25, y - 23, 1), seed=2), Print('.rrr\nrrrr', x + 1, y - 29)]      # straight up out of his collar, the beak far off the wings
def thin(L, v): return [K(*[(x, y, w * v) for x, y, w in q.pts], seed=q.seed, run=q.run, white=False) for q in L]
def jaw(m, X, Y, o, k=1): (ax, ay), (bx, by) = m.handat; h = lambda v: v * (.42 + .58 * o); return [K((bx + 4, by - 4, 6), (bx + 7, Y - h(27) * k, 12 * k), (X - 9, Y - h(30) * k, 14 * k), (X + 6 * k, Y - h(27) * k, 11 * k), (X + 17 * k, Y - h(17) * k, 4), seed=8, run=.1, white=False), K((ax + 4, ay + 1, 5), (ax + 12, Y + h(13) * k, 8 * k), (X - 2, Y + h(14) * k, 8 * k), (X + 11 * k, Y + h(11) * k, 5), (X + 17 * k, Y + h(6) * k, 2), seed=2, run=.1, white=False), K((X + 7 * k, Y - h(24) * k, 5 * k), (X + 7 * k, Y - h(17) * k, 4 * k), (X + 5 * k, Y - h(9) * k, 1.2), seed=1, run=0, white=False), K((X + 3 * k, Y + h(12) * k, 4), (X + 4 * k, Y + h(6) * k, 1.2), seed=1, run=0, white=False)]
def coils(H, X, Y, n, wide=13, step=6, fat=6):              # a snake wound round a shell from the foot up; n how many turns are laid
    x, y = H; S = [K((x + 3, y, 5), (x + 3 + (X - x) * .3, y + 5, 6), (X - wide - 3, Y + 9, 6), (X - wide + 2, Y + 11, 5), seed=3, run=0)]
    for i in range(math.ceil(n)): v = Y + 8 - i * step; g = min(1, n - i); S.append(K((X - wide, v, 4), (X - wide + wide * .7 * g, v + 4, fat), (X - wide + wide * 1.4 * g, v + 3, fat), (X - wide + 2 * wide * g, v - 3, 3.4), seed=4 + i, run=0))
    if n <= 2.9: S.append(Print(VIPER[0], X - wide + 2 * wide * g - 4, v + 3))      # its head leads the winding
    if n > 2.9: v = Y + 8 - n * step; S += [K((X - wide, v + 3, 4), (X - wide + 5, v - 4, 5), (X - 2, v - 6, 6), seed=8, run=0), Print(VIPER[0], X - 5, v), tongue(X + 12, v - 2)]
    return S
def feathers(at, tip, l, up=1): return [k for g in wing(at, tip, l, up) for k in g]
def mirror(L): return [q.at(0, 0, 1, 0, True) for q in L]
def wear(kind, m, l, T, s):                          # limb -> (before him, its strokes); T: what a limb reaches for, in his own px: 1 the far hand, 0 the near one, w0 w1 a wing, F the far foot, c0 c1 a boot's claws. limbs: R L arms, W0 W1 wings, H head, F foot, C0 C1 boots
    A, B = m.handat; a, b = m.shoulder; h = m.head; o = {}
    if s.jaw: f, z, k = s.jaw; X, Y = s.loc((f, 0, 0)); o['R'] = True, thin(jaw(m, X, Y, z, k), .62 + .38 * min(1, z)) + [Print('rrr..\n..rrr', X - 14 * k, Y - (31 * k - 2) * (.42 + .58 * z) + 2), Print('WWW\nWWW\n.WW\n.WW\n..W', X + 5 * k, Y - (24 * k) * (.42 + .58 * z) + 11 * k)]; return o
    if kind == 'crane':
        for n, q, w in ((1, b, 1), (0, a, -1)): t = T.get('w%d' % n); o['W%d' % n] = False, feathers((q[0], q[1] - 1), t or (q[0] + 33 * w, q[1] + 7), l, 1 if t else 1.1)
        o['H'] = False, craneneck(h, s.lift > 7)
        if 'F' in T: x, y = m.footat[1]; X, Y = T['F']; o['F'] = True, [K((x + 1, y - 2, 6), (x + 4, y - 1, 7), ((x + X) / 2 + 2, (y + Y) / 2, 5), (X, Y, 1.4), seed=5, run=0)]
    if kind == 'four':
        q = T.get('w0'); o['W0'] = False, feathers((a[0], a[1] - 1), q or (a[0] - 36, a[1] - 10), l)
        o['H'] = True, feelers(h)
        for n, z in ((0, -1), (1, 1)): o['C%d' % n] = True, spurs(m.footat[n], z, T.get('c%d' % n))
        o['L'] = True, [hook((A[0] + 1, A[1]), T.get(0) or (A[0] + 19, A[1] + 4), .8)]
    if s.wrap: f, n = s.wrap; X, Y = s.loc((f, 0, 0)); o['R'] = True, coils(B, X, Y, n, 14 if f.big else 13, 8 if f.big else 6.4, 4.6)
    elif kind in ('snake', 'four'): o['R'] = True, bite_neck(B, T[1], s.shut) if 1 in T else rest_neck(B)
    if kind == 'tiger':
        for n, H, w in ((1, B, 'R'), (0, A, 'L')): q = T.get(n); back = q[0] < 0 if q else H[0] < -4; z = -1 if back else 1; v = claws((z * H[0], H[1]), (z * q[0], q[1])) if q else talons((z * H[0], H[1]), 1.3 if l == 1 else 1); o[w] = True, mirror(v) if back else v
        o['H'] = True, [Print(PELT, h[0] - 13, h[1] + 8)]
    if kind == 'four': o = {w: q for w, q in o.items() if w in s.only}
    if kind == 'mantis':
        q = T.get(0); o['R'] = False, [hook(B, T.get(1), 1.15)]; o['L'] = True, [hook(A, q, .72)] if not (q and q[0] < 0) else mirror([hook((-A[0], A[1]), (-q[0], q[1]), .95)]); o['H'] = True, feelers(h)
    return o
def small(q): p = q.at(); x, y, _ = flat(q)[0]; p.pts = [(x, y, 1)] * 9; return p
def run_(P, Q, k):                                  # strokes P run into strokes Q; what has no partner grows out of its root or dries back into it; a print goes along
    A, B = ([q for q in L if isinstance(q, Stroke)] for L in (P, Q)); a, b = ([q for q in L if isinstance(q, Print)] for L in (P, Q)); n = max(len(A), len(B)); A = list(A) + [small(q) for q in B[len(A):]]; B = list(B) + [small(p) for p in A[len(B):]]
    return [blend(p, q, k) for p, q in zip(A, B)][:n] + ([Print((q if k >= .5 else p).text, lerp(p.x, q.x, k), lerp(p.y, q.y, k)) for p, q in zip(a, b)] + (b[len(a):] if k > .5 else []))
# the four stances: tall, still, each known by its black shape
W_ = dict(elbow=(1, -1), knee=(-.3, -.4))
ST = dict(snake=S_(sink=-10, lean=.03, near=(-14, -4), far=(21, -14), feet=((-9, 0), (6, 0)), hands='fist', elbow=(1, 1), knee=(-.3, -.4)), crane=S_(view='down', sink=-11, far=(18, -15), near=(-18, -15), feet=((-3, 0), (5, 0)), elbow=(-.4, .4), knee=(-.3, -.3), hands='beak', front=(1, 1, 1, 1)),
    tiger=S_(sink=-9, lean=.08, near=(-16, -4), far=(17, -6), feet=((-12, 0), (9, 0)), hands='fist', **W_), mantis=S_(sink=-10, lean=.05, near=(17, -9), far=(10, -19), feet=((-10, 0), (7, 0)), elbow=(1, 1), knee=(-.3, -.4), hands='sickle'), four=S_(sink=-11, lean=.02, near=(19, -10), far=(15, -24), feet=((-12, 0), (10, 0)), hands='fist', elbow=(1, 1), knee=(-.3, -.4)))
class Wearer(Inker):
    def __init__(s, c, x, y, level): super().__init__(c, x, y, level); s.how, s.born, s.fresh, s.only = {}, set(), False, (); s.kind, s.T, s.wrap, s.jaw, s.k, s.n, s.old, s.now, s.dry, s.shut, s.like = None, {}, None, None, 1, 1, {}, {}, [], 1, {}
    def loc(s, t):
        if len(t) == 2: return t
        f, dx, dy = t; return (f.x - s.x) * s.f + dx, f.y - f.lift - f.high + dy - s.y + s.lift
    def turn(s, n): s.old, s.like, s.fresh = s.now, s.how, True; s.k, s.n = 0, n
    def reach(s, fr=2, /, **T): s.shut = 1; s.T = {{'n': 0, 'f': 1}.get(k, k): v for k, v in T.items()}; s.turn(fr)
    def back(s, n=4): s.T = {}; s.wrap = s.jaw = None; s.turn(n)
    def be(s, kind, n=8): s.kind = kind; s.T = {}; s.rest = ST.get(kind, S['stand']); s.turn(n); x, y, u = s.at(s.man().chest); spray(s.c, s.level, x, y, u + 6, 3 + 2 * s.level, -90); return s.play(Key(s.rest, n, 0, 'both'))
    def tick(s): super().tick(); s.k = min(1, s.k + 1 / s.n)
    def dash(s, dx=40, n=8):
        s.solid = False; s.c.dust(s.x, s.y, 6, s.f); q = s.rest; back = (dx > 0) != (s.f > 0); yield from s.play(Key(q.but(sink=q.sink + 2), 2), Key(q.but(sink=-6, lean=-.08 if back else .22, feet=((-14, 0), (9, 0)), view='right'), n, abs(dx) * (-1 if back else 1), smear='n'), Key(q, 3)); s.solid = True
    # the snake waits till his fist is out ahead, at his chest: lower it grows out of his lap: never a stroke before his mouth
    def limbs(s, m): return wear(s.kind, m, s.level, {k: s.loc(v) for k, v in s.T.items()}, s) if s.kind else {}
    def draw(s, sc):                                 # a limb runs into the next beast's limb; the snake never does, it grows out of his fist; what is no more dries and climbs
        m = s.man(); new = s.limbs(m); how = {k: 'snake' if k == 'R' and (s.kind in ('snake', 'four') or s.jaw or s.wrap) else s.kind if k == 'H' else 'any' for k in new}; k = EASE['into' if s.n == 2 else 'both'](s.k); l = s.level
        if s.fresh: s.fresh = False; s.born = {w for w in new if s.like.get(w) != how[w]}; s.dry += [[z, L, 0, 7] for w, (z, L) in s.old.items() if w in s.born or w not in new]
        P = {False: {}, True: {}}; now = {}
        for z, L, j, n in s.dry: [P[z].update(q.draw(l, 1, min(1, (j + 1) / n))) for q in L]
        s.dry = [[z, L, j + 1, n] for z, L, j, n in s.dry if j + 1 < n]
        for w, (z, L) in new.items():
            if s.k < 1 and w not in s.born: L = run_(s.old[w][1], L, k)
            now[w] = z, L; n = len(L); [P[z].update(ink_(q, l, 1 if s.k >= 1 or w not in s.born else max(0, min(1, (k if w != 'R' or how[w] != 'snake' or s.jaw else max(0, k - .5) * 2) * (n + .6) - i)), w)) for i, q in enumerate(L)]
        s.now, s.how = now, how
        for z, q in P.items():
            if q: q = lit_rim(q) if NIGHT[0] else q; e = Cell(q, True); sc.put(e.flip() if s.f < 0 else e, s.x, s.y, lift=s.lift, shadow=False, z=3 if z else -.5)
            if not z: super().draw(sc)
def ink_(q, l, g, w): return {} if g <= 0 or max(p[2] for p in q.pts) <= 1.1 else q.draw(l, g) if l > 1 or w != 'R' or isinstance(q, Print) else q.draw(l, g, 0, .84)
def change(c, me, kinds, n=11, hit=None):           # light held: the ink on him runs from one beast into the next, a stage each
    keys.press('light', len(kinds))
    for i, k in enumerate(kinds): yield from me.be(k, n); keys.stage(i + 1); yield from c.hold(3)
    keys.let('light')
def strike(c, me, f, p0, p1, kind, T, reach=40, to=(8, 0), load=5, hold=3, n=14, turn=0, die=0, lift=0, ang=0, up=0, tap='light', after=4, push=3):       # load, step in, the beast's limb goes out, touches, two frames with it, let go
    tap and keys.tap(tap); yield from me.play(Key(p0, load, -2, 'both')); go = (f.x - me.x) * me.f - reach - 6 * f.big; fr = max(2, math.ceil(abs(go) / 11)); yield from me.play(Key(p1, fr, go, 'line', 'n', lift=lift)); me.smear = 'n'; f.tok = object(); f.grip = f.grip or not f.big; me.reach(2, **{k: (f, *v) for k, v in T.items()}); yield
    bitten(c, me, f, kind, ang); me.smear = ''; yield; me.shut = 2
    yield from drag(c, me, f, push, up); big_or(c, me, f, to, n, turn, die); yield from me.play(Key(me.p, hold, 1)); me.back(after)
def snake1(c, me, f, to=(6, 0), **k): return strike(c, me, f, ST['snake'].but(lean=-.08, far=(16, -13), sink=-8), S['thrust'].but(lean=.16, far=(22, -14), near=(-14, -5), elbow=(1, 1), hands='fist', sink=-6), 'snake', dict(f=(-7, 0)), 54, to, **k)
def crane1(c, me, f, to=(6, 34), **k): return strike(c, me, f, ST['crane'].but(near=(-14, -26), far=(12, -28)), S_(sink=-9, lean=.12, far=(19, -13), near=(-17, -19), feet=((-10, 0), (8, 0)), elbow=(-.4, .4), hands='beak'), 'crane', dict(w1=(-7, 0)), 50, to, **{**dict(n=30, turn=360, up=3, ang=-30), **k})
def tiger1(c, me, f, to=(10, 0), **k): return strike(c, me, f, ST['tiger'].but(sink=-10, lean=-.08, far=(9, -27), near=(-14, -10)), S['rake'].but(near=(-13, -7), elbow=(1, -1), far=(19, -13)), 'tiger', dict(f=(-6, -1)), 48, to, **k)
def mantis1(c, me, f, to=(-4, 5), **k): return strike(c, me, f, ST['mantis'].but(lean=.14, far=(19, -20)), S['pull'].but(far=(18, -17), near=(12, -8), elbow=(1, 1), sink=-8), 'mantis', dict(f=(5, -2)), 40, to, **{**dict(push=-4), **k})
def wring(c, me, f, turns=3, die=1, dx=26):         # the snake's second blow: round the shell from the foot up, then it wrings
    keys.tap('light'); f.tok = object(); f.grip = True; f.turn = 0; f.stunned = 60; d = (f.x - me.x) * me.f - 42; me.wrap = (f, .2); me.turn(3); c.go(me.play(Key(S['thrust'].but(far=(21, -13), near=(-13, -6), elbow=(1, 1), sink=-7, lean=.12, hands='fist'), 5, d, 'out')))
    for j in range(12): me.wrap = (f, .2 + (turns - .2) * (j + 1) / 12); f.lift = max(0, f.lift - 1); yield
    yield from c.hold(3); c.go(me.play(Key(S['pull'].but(sink=-8, lean=-.06, near=(-14, -7), far=(16, -13), hands='fist'), 3, -3, 'snap'))); bitten(c, me, f, 'snake'); f.sq = 1.25; yield
    c.stop = 2; c.jolt = 3
    for j in range(6): f.sq = (1.3, 1.36, 1.3, 1.36, 1.3, 1.2)[j]; f.lean = (.2, -.2, .15, -.15, .1, 0)[j]; yield
    me.back(4); f.sq = 1; f.lean = 0; toss(c, f, dx * me.f, 12, 14, 500, die)
def beak(c, me, f, die=1, tap='light', high=32, reach=24, over=True):       # the crane's second blow: up on both wings, the kick is the beak, it pins the foe from above
    keys.tap(tap); c.go(me.play(Key(S['stand'].but(view='right', sink=-8, near=(-15, -22), far=(14, -23), feet=((-6, -4), (6, -7)), hands='beak'), 7, (f.x - me.x) * me.f - reach, 'out', 'N', lift=high))); me.reach(6, w0=(-40, -36), w1=(40, -36)); yield from c.hold(9); me.T = {}
    f.tok = object(); f.grip = True; d = S_(view='right', lean=-.05, sink=-9, feet=((-5, -8), (13, 1)), far=(12, -25), near=(-16, -22), elbow=(-.5, .5), knee=(-1, -.3), hands='beak'); me.reach(4, F=(f, 1, -4)); me.smear = 'F'; yield from me.play(Key(d, 3, 6, 'into', 'F', lift=max(17, f.lift + 17))); bitten(c, me, f, 'crane', 60); f.sq = .75; yield
    c.stop = 3; c.jolt = 4; c.thud(f.x, f.y, 1.1); f.lift = max(0, f.lift - 8); f.sq = .6; yield; f.sq = .5; yield from c.hold(5); f.sq = .7; gone(c, f) if die else None; me.back(5); c.go(me.play(Key(ST['crane'], 9, -14, 'both', 'N', lift=0))); yield from c.hold(9)
def tear(c, me, fr, fl, die=1, tap='light', to=24):  # the tiger's second blow: both hands at once, one ahead, one behind
    keys.tap(tap); yield from me.play(Key(S_(view='down', sink=-10, far=(5, -24), near=(-5, -24), feet=((-9, 0), (9, 0)), elbow=(-1, 1), hands='claws', front=(1, 1, 1, 1)), 5, 0, 'both')); F = [f for f in (fr, fl) if f]; d0 = me.dir
    for f in F: f.tok = object(); f.grip = True; f.way = None
    short(me, 'f' if fr else '', 'n' if fl else ''); me.p = me.p.mix(S['tear'].but(far=(19, -12), near=(-19, -12), sink=-8), .6); yield
    me.p = S['tear'].but(far=(19, -12), near=(-19, -12), sink=-8, lean=0)
    me.reach(1, **{k: (f, x, 0) for k, f, x in (('f', fr, -5), ('n', fl, 5)) if f})
    for f in F: sd = 1 if f.x > me.x else -1; me_dir(me, sd, lambda: bitten(c, me, f, 'tiger'))
    yield
    c.stop = 2; c.jolt = 3
    for _ in (0, 1):
        for f in F: f.x += 4 * (1 if f.x > me.x else -1)
        yield
    for i, f in enumerate(F): sd = 1 if f.x > me.x else -1; toss(c, f, to * sd, 12 + 6 * i, 14, 500 * sd, die)
    yield from c.hold(4); me.back(4)
def short(me, *K_): m = me.man(); me.reach(2, **{k: (m.handat[k == 'f'][0] + (6 if k == 'f' else -6), m.handat[k == 'f'][1]) for k in K_ if k})
def limb(c, me, f, kind, p, T, sd, to, dx=0):         # one of the four limbs strikes its own foe, the others stay as they are
    f.stunned = 30; me.solid = False; yield from me.play(Key(p, 3, dx, 'into')); me.solid = True; me.reach(2, **T); yield; me_dir(me, sd, lambda: bitten(c, me, f, kind, -20 if kind == 'crane' else 0)); yield; me.shut = 2
    c.stop = 2; c.jolt = 2
    for _ in (0, 1): f.x += 2 * sd * (not f.big); yield
    big_or(c, me, f, (0, 0), 0, 0, 0) if f.big else toss(c, f, *to, 13, 420 * sd, 1); yield; me.back(3); c.go(me.play(Key(ST['four'], 3, 0, 'both'))); yield
def me_dir(me, sd, fn): d = me.dir; me.dir = 'right' if sd > 0 else 'left'; fn(); me.dir = d
def cross(c, me, f, die=1, to=(22, 6), tap='light', lift=0, load=4):         # the mantis' second blow: two hooks from two sides, the foe between them, even out of the air
    keys.tap(tap); yield from me.play(Key(ST['mantis'].but(view='down', lean=0, near=(-15, -22), far=(17, -23), elbow=(-.6, .6), front=(1, 1, 1, 1)), load, 0, 'both'))
    while lift and f.lift > 38: yield                # it comes down, he goes up to it: his hooks do not grow after it
    lift = lift and max(lift, f.lift - 9)
    go = (f.x - me.x) * me.f - 38; f.tok = object(); f.grip = True; yield from me.play(Key(S['shear'].but(sink=-8), max(2, math.ceil(abs(go) / 11)), go, 'line', 'n', lift=lift)); me.reach(2, f=(f, -13, -8), n=(f, -14, 3)); yield; me.reach(1, f=(f, 5, -3), n=(f, -5, 4))
    bitten(c, me, f, 'mantis', 0, 1.1); yield
    c.stop = 2; c.jolt = 3; me.reach(3, f=(f, -7, 5), n=(f, 6, -4)); me.p = S['shear'].but(sink=-7, far=(14, -9), near=(17, -17)); yield from c.hold(3); toss(c, f, to[0] * me.f, to[1], 12, 700, die); yield from c.hold(4); me.back(5)
    if lift: yield from me.play(Key(ST['mantis'], 6, 0, 'into', lift=0)); c.thud(me.x, me.y, .7)
def bite_both(c, me, F, k=1, die=1, tap='heavy', shake=0):      # heavy, the snake's kill: the jaws grow out of both his arms, the foe between them, and shut
    tap and keys.tap(tap); f = F[0]; d = (f.x - me.x) * me.f - 48 * k ** .5; 
    for j, _ in enumerate(me.play(Key(S['jaws'].but(sink=-8, lean=.08, far=(14, -24), near=(16, -9)), 7, d, 'both'))):
        if j == 5: me.jaw = (f, .8, k); me.turn(5)    # his arm is ahead of him first: born on its way the lower jaw grows out of his lap
        yield
    for j in range(5): me.jaw = (f, .8 + .4 * EASE['out']((j + 1) / 5), k); yield
    yield from c.hold(4); me.p = S['jaws'].but(sink=-6, far=(18, -24), near=(20, -10)); me.jaw = (f, .75, k); yield
    me.jaw = (f, 0, k); [(setattr(q, 'way', None), bitten(c, me, q, 'snake', 0, 1.2)) for q in F]; yield
    c.stop = 3; c.jolt = 5; [setattr(q, 'sq', .72) for q in F]; yield from c.hold(4)
    for j in range(shake):                           # lifted in the jaws and shaken, he stands firm
        for q in F: q.lift = 14 * min(1, (j + 1) / 5); q.lean = .25 * (-1) ** (j // 2)
        yield
    for q in F: q.sq = 1; q.lean = 0; q.big and burst_big(c, q)
    if any(q.big for q in F): yield from c.hold(4)
    me.jaw = (Spot(f.x, f.y, f.lift, f.high), 1, k); [toss(c, q, (24 + 8 * i) * me.f, 14 + 8 * i, 14, 500, die) if not q.big else None for i, q in enumerate(F)]; yield from c.hold(5); me.back(5)
def rise_behind(c, me, kind, k, n=12, dx=-34):       # heavy held: the same beast stands up half a body behind him and a row upstage, grass between
    x, y = me.x + dx * me.f, me.y - 32; S_1, D = beast(kind, x, y, k, me.f); I = Ink(c, me.level, S_1, y, n, D, -.6, True); I.at, I.k_ = (x, y), k; shadow(c, lambda j: None if I.dead or I.gone > .4 or j < 4 or I.off else I.at, 14); I.off = 0; return I
def rush(c, me, I, f, kind):                         # it comes past behind him as one smear of the brush, wet ahead and dry at its tail, stands upstage of the foe and strikes beside him: its limbs keep their length
    (x, y), k, s = I.at, I.k_, me.f; tig = kind == 'tiger'; X, Y = f.x - (37 * k if tig else 17) * s, me.y - (24 if tig else 28); I.off = 1; I.dabs = []; I.grow = 0; I.seq = False; W = 27 if tig else 15; d9 = I.head = beast('leap' if tig else kind, 0, 0, k, s)[1][:1]
    for u, v in ((.55, 0), (1.05, .5)):
        a, b = x + (X - x) * u + 22 * k * s, x + (X - x) * v - 20 * k * s; p, q = y + (Y - y) * u, y + (Y - y) * v; I.S = [Stroke((a - 8 * s, p - 19 * k, W * k), ((a * 2 + b) / 3, (p * 2 + q) / 3 - 21 * k, W * k), (b, q - 17 * k, W * .7 * k), seed=5, dry=.12, split=.6, hairs=3.4, part=2.4)]; I.dabs = [(m, x + (X - x) * u + g - 13 * s, p + h + 2) for m, g, h in d9]; I.dep = me.y - 16; yield
    I.S, I.dabs = beast('leap' if tig else kind, X, Y, k, s); I.at = X, Y; h = f.y - f.lift - f.high; a, b = X + 15 * k * s, Y - 18 * k
    if tig: I.S[3] = K(*[(X + u * k * s, Y + v * k, w * k) for u, v, w in ((-15, -17, 7), (-25, -15, 6), (-35, -17, 5), (-46, -13, 4))], seed=7, dry=.5, split=.4)
    if tig: I.S[1:3] = [K((a, b, 7 * k), ((a + f.x) / 2 + (4 - i * 6) * s, (b + h) / 2 - 4 + i * 5, 6 * k), (f.x - (2 + i * 7) * s, h - 4 + i * 5, 4.6 * k), seed=5 + i, run=0) for i in (0, 1)]; I.dabs = I.dabs[:1]
    else:
        a, b = X + 5 * k * s, Y - 26 * k; g = lambda *p, **o: Stroke(*[(X + u * k * s, Y + v * k, w * k) for u, v, w in p], **o)
        I.S[0] = g((-3, -17, 6), (-9, -16, 7), (-16, -11, 5), (-21, -5, 1.6), seed=4, dry=.6, split=.2); I.S[5] = g((-4, -16, 2.2), (-8, -20, 2.2), (-10, -10, 2), (-13, 0, 2), seed=7, dry=1, split=0)      # its hind end hangs steep, clear of his feelers
        for i, d in ((0, 6), (1, -6)): e = a + (15 + 5 * (1 - i)) * s, b - 7 + i * 8; I.S[2 + i] = K((a, b + i * 3, 3.6), ((a + e[0]) / 2, (b + e[1]) / 2, 4.4), (*e, 5), (e[0] + 2 * s, e[1] + 3, 5), (f.x + (d + 2) * s, h - 8, 4.4), (f.x + d * s, h + 2, 1.4), seed=6, cuts=((.6, 2.2, 1, .7), (.72, 2.2, 1, .7)) if s > 0 else ())
    yield
def together(c, me, I, kind, F, p1, T, reach=38, die=1, to=15):    # his blow and its blow are one moment
    f = F[0]; keys.let('heavy'); go = (f.x - me.x) * me.f - reach - 6 * f.big; [setattr(q, 'way', None) for q in F]; yield from me.play(Key(ST[me.kind].but(sink=-10, lean=-.06), 4, -2)); c.go(me.play(Key(p1, 3, go + 2, 'line', 'n'))); g = F[-1]; c.go(rush(c, me, I, g, kind)); yield; yield; yield; me.reach(1, **{k: (f, *v) for k, v in T.items()})
    [bitten(c, me, q, kind, 0, 1.25) for q in F]; yield
    c.stop = 3; c.jolt = 5; c.thud(f.x, f.y, 1.3)
    for _ in (0, 1): [setattr(q, 'x', q.x + 4 * me.f) for q in F if not q.big]; yield
    [toss(c, q, (to + 7 * i) * me.f, 16 + 10 * i, 14, 500, die) for i, q in enumerate(F) if not q.big]; yield from c.hold(6); me.back(5)
