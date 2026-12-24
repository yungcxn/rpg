# timber.py: the tree in his mouth, Timber and Root Ball in one rule (page 2, the user 2026-12-24): a Falls Both Ways, b Thrown Ahead, c It Rises Again. wood, foes and marks are tree.py's
from tree import *
import tree, functools
Q_ = beast.Q
@functools.lru_cache(maxsize=None)
def _mouth(lv, i, key, held): B, F = beast.skeleton(lv, i, held.p, 'right'); m = F.mouth; return float(m[0]), float(m[1]), float(m[2])
class _P:                                            # a pose as a cache key
    def __init__(s, p): s.p = p
    def __hash__(s): return 0
    def __eq__(s, o): return True
HOLD = (12, 15, 18)
class Bite(Woods):
    """the tree crosswise in his teeth, the roots ahead, the crown trails past his flank; both paws are free"""
    def __init__(s, c, x, y, lv, dir='right', load=0): super().__init__(c, x, y, lv, dir, 0, load, True); s.crows = getattr(s, 'crows', []); s.G = s.grip_()
    def home(s): lv = s.level; return ((0, 13, 16), az(s, 34) if s.dir in ('left', 'right') else 66, (9, 8, 7)[lv - 1], HOLD[lv - 1])
    def live(s):
        q = Pose(Wolf.live(s))
        if s.T: q.jaw = max(q.jaw, .45)
        return q
    def grip_(s): q = Wolf.live(s); return _mouth(s.level, s.breath % 8, q.key(), _P(q))
    def state(s): return (s.grip_(), s.az, s.el, s.gr, s.x, s.y, s.lift, beast.YAW[s.dir] + s.p.spin)
    def tick(s): super().tick(); s.G = s.grip_() if s.T else s.G
    def turned(s): g, a, e, r = s.home(); s.az, s.el, s.gr = a, e, r; s.old = (s.az - s.p.spin, s.el)
    def cell(s):
        px = dict(s.raw()); dep = px.pop(DEP, {}); place = None
        if s.T: tr, place = s.T.drawn(s.grip_(), s.az, s.el, s.yaw(), s.gr, -s.lift) if px else ({}, s.T.place(s.grip_(), s.az, s.el, s.yaw(), s.gr)); s.where['seats'] = [(s.x + a, s.lift - b + 1) for a, b in (place(*e)[:2] for z, e in s.seats_())]
        if s.T and px:
            hx, hy, hz = beast.screen(s.F.head.c, s.yaw()); f = -1 if s.F.yaw > 180 else 1; side = 30 <= s.F.yaw <= 330 and not 150 < s.F.yaw < 210; back_ = 150 <= s.F.yaw <= 210
            for q, (c_, z) in inkz(tr).items():
                u, v = (q[0] - hx) * f, q[1] - hy
                if q in px:
                    if not back_ and (v < 3 if side else v < 4) and abs(u) < 14 and v > -9 and math.hypot(u - (5 if side else 0), v + 1) < (8 if side else 8): continue      # eyes, brow and upper teeth stay before the wood
                    w = dep.get(q)
                    if w is not None and w > z + .8: continue
                    if w is None and back_: continue
                px[q] = c_
        for g in s.over: px.update(g(s))
        return Cell({q: s.tint.get(v, v) for q, v in px.items()} if s.tint else px, True)
    def settle(s, n=8):
        g, a, el, gr = s.home(); yield from s.play(K(s.rest, n, how='both', lift=0, az=a, el=el, gr=gr) if s.T else Key(s.rest, n, how='both', lift=0)); s.calm = True
def arms(l):
    c = Grove(176, 100); me = Bite(c, 62, 68, l)
    def s():
        yield from me.stand(22); yield from me.go(26); yield from me.go(24, run=True); yield from me.settle(4)
        for d in ('down', 'left', 'up'): me.dir = d; me.turned(); yield from me.stand(12)
        me.dir = 'left'; me.turned(); yield from me.go(-50, run=True); me.dir = 'right'; me.turned(); yield from me.settle(5); yield from me.stand(12)
    return film(c, s())
# ---- shared: the roots strike, the tree is planted, struck, felled
def BW(me): return (17, 18, 22)[me.level - 1]
def pound_(me, go=8):                                # light 1: reared up, the root end down before him; earth stays in the roots
    c = me.c; T = me.T; lv = me.level; w = T.load; keys.tap('light'); e = ground_el(me, 16)
    yield from me.play(K(CROUCH, 4 + w // 2, -2, 'both', az=0, el=60, gr=BW(me)), K(UP, 4 + w, 0, 'both', az=0, el=100), K(UP, 1, 2, 'line', az=0, el=70, sweep=True, lift=2 + w), K(DOWN, 2, go, 'line', az=0, el=e, sweep=True, lift=0)); x = me.x + me.f * (tipd(me) - T.ball); slam(c, me, x, me.y + 1, .8 + .2 * w); T.fist = 1; c.jolt = 3 + 2 * w
    for f in near(c, x, me.y, 15 + 5 * w, 13): f.hit((1 if f.x >= x else -1) * (1.2 + w * .4), 0, 2.2 + w * .5, 24, 8)
    loads(me, x, me.y); T.fist = 0; yield from me.play(K(DOWN2, 5 + w, 0, 'both', az=0, el=e + 6))
def plough(me):                                      # light 2: from his flank round low, the roots plough and take more
    c = me.c; T = me.T; lv = me.level; w = T.load; keys.tap('light'); e = ground_el(me, 14)
    yield from me.play(K(SW0(me), 6 + w, -2, 'both', az=az(me, 118), el=8, gr=BW(me)), K(SW1(me), 4, 9, 'line', az=az(me, 0), el=e, sweep=True)); x = me.x + me.f * (tipd(me) - T.ball)
    for f in under(me, 5): clap(c, f.x, f.y, 8, lv, .9 + .12 * w); f.hit(me.f * (2.6 + .6 * w), 0, 2 + .4 * w, 24, me.f * 10)
    c.jolt = 3 + w; c.burst('dirt', x, me.y, 2, 8 + 3 * w, 2.4, 0 if me.f > 0 else 180, 90, lift=2, shape='chip', rest=14, glow=False); [furrow(c, x - me.f * k, me.y + 1, 2.2 + .4 * w, 36, 5) for k in (0, 9)]; yield from me.play(K(SW2(me), 3, 1, 'line', az=az(me, -30), sweep=True)); loads(me, x, me.y); yield from me.play(K(SW2(me), 4, 0, az=az(me, -36)))
def roll_(me, dx, speed=2.7):                        # light held: nose down, he rolls the ball on before him, it grows
    c = me.c; T = me.T; lv = me.level; keys.press('light'); me.dir = 'right' if dx > 0 else 'left'; keys.stick(me.f, 0); f = me.f; yield from me.play(K(CROUCH, 5, 0, 'both', az=0, el=-14, gr=BW(me))); x1 = me.x + dx; n = 0
    while (x1 - me.x) * f > speed:
        n += 1; q = n * speed / 3.8; i = int(q) % 6; me.calm = False; A, B = ({**G, 'chest': (0, 3, -4), 'tilt': 12, 'pitch': 10} for G in (WALK[i], WALK[(i + 1) % 6])); me.p = Pose(**A).mix(Pose(**B), q % 1); me.x += speed * f; me.az = 0; me.el = ground_el(me, 13); T.roll += f * speed / max(2, T.ball) * 57; x = me.x + f * (tipd(me) - T.ball)
        if n % 9 == 8 and T.load < lv: loads(me, x, me.y)
        for g in [g for g in under(me, 3, 12) if g.lift < 4 and g.stunned < 12]: g.hit(f * 2.4, random.choice((-.8, .8)), 1.8 + .4 * T.load if not g.big else 0, 20, f * 12); clap(c, g.x, g.y, 7, lv, .7)
        furrow(c, x - 5 * f, me.y + 1, 1.4 + .5 * T.load, 32, 4)
        if n % 2 == 0: c.burst('dirt', x + 4 * f, me.y, 1, 2, 1.4, 180 if f > 0 else 0, 140, lift=1.4, shape='chip', rest=10, glow=False)
        yield
    keys.let('light'); keys.stick()
def stand_(me, x=None, y=None, sunk=True):
    T = me.T; T.flip = False; T.roll = 0; st = Stand(me); st.x = me.x + 15 * me.f if x is None else x; st.y = me.y - 1 if y is None else y; st.z = -4 if sunk else T.ball * .9; return st
def plant_(me, sunk=True):                           # reared up, the roots swing under it, down
    c = me.c; lv = me.level; keys.tap('heavy'); yield from me.play(K(CROUCH, 4, -1, 'both', az=0, el=30, gr=BW(me)), K(UP, 5, 0, 'out', az=0, el=-40), K(UP, 1, 0, az=0, el=-70, lift=4), K(P(DOWN, tilt=6, pitch=0), 2, 2, 'line', az=0, el=-88, lift=0)); n = me.T.load; st = stand_(me, sunk=sunk); me.p = P(DOWN, tilt=8); slam(c, me, st.x, me.y + 1, .8 + .1 * n); st.shake = 3; c.jolt = 5 + n
    for f in near(c, st.x, me.y, 18 + 3 * n, 12): f.hit((1 if f.x > st.x else -1) * 2.4, 0, 2.4, 24, 9)
    yield from me.play(Key(P(DOWN2, tilt=8), 3, -3), Key(me.rest, 5, -2, 'both')); st.shake = 0
def shove(me, tap='heavy'):                          # his shoulder into the trunk
    c = me.c; st = me.st; keys.tap(tap) if tap else None; yield from me.play(Key(P(CROUCH, tilt=4), 5, -6, 'both'), Key(P(tilt=16, chest=(0, 6, -1), rh=(5, 4, 6), lh=(4, 14, 14), rf=(5, -14, 0), lf=(5, -8, 0), jaw=1, mane=2), 2, 10, 'line')); st.shake = 4; c.stop = 1; c.jolt = 4; clap(c, st.x, me.y, 14, me.level, .9); c.go(settle_back(me))
def take(me, load=0):                                # he bites it at the foot again and heaves it up
    c = me.c; st = me.st; tx = st.x - st.f * 14; f = st.f
    if abs(tx - me.x) > 4: yield from me.go(tx - me.x, st.y + 1 - me.y, speed=3.4, run=abs(tx - me.x) > 24)
    me.dir = 'right' if f > 0 else 'left'; yield from me.play(Key(P(CROUCH, pitch=24, jaw=1), 4, 2, 'both')); st.on = False; T = me.T = st.T; T.flip = True; T.notch = 0; T.fist = 0; T.load = load; me.st = None; me.az, me.el, me.gr = 180, 0, HOLD[me.level - 1]; me.old = (me.az, 0); dent(c, st.x, st.y + 1, max(2, me.level), .9); c.burst('dirt', st.x, st.y, 1, 5, 1.4, lift=1.8, shape='chip', rest=10, glow=False)
    h = me.home(); a = h[1]; yield from me.play(K(P(tilt=-16, pitch=-10), 4, -2, 'both', az=180 if a > 0 else -180, el=14), K(P(tilt=-6), 6, 0, 'both', az=a, el=h[2] + 14, gr=h[3])); yield from me.settle(5)
def load_out(me, n, x, up, f, far=62):               # the earth goes off, each lump hits where it lands
    c = me.c; lv = me.level; clap(c, x, me.y, up, lv, .8 + .15 * n, 0 if f > 0 else 180); c.burst('dirt', x, me.y, up, 8 + 3 * n, 3.2, 0 if f > 0 else 180, 80, lift=2, shape='chip', rest=12, glow=False)
    for i in range(1 + 2 * n): Rock(c, me, x, me.y + random.uniform(-2, 2), up, f * (12 + far * (i + .5) / (1 + 2 * n)), random.uniform(-9, 9), 2.6 + (i % 3) * .7 + n * .5, 15 + i % 4 * 2)
def crash_(me, n):                                   # the crown on all in its line: thrown by one load, crushed by more
    st = me.st; st.T.notch = max(1, n); crash(me, .85 + .1 * n); st.T.notch = 0
# a) Falls Both Ways
def fell(me, dirf=None):
    st = me.st; n = st.T.load; f = dirf or me.f; me.dir = 'right' if f > 0 else 'left'; keys.stick(f, 0); yield from shove(me); st.T.notch = n; yield from fall(me, f); st.shake = 0; x = st.x; crash_(me, n)
    if n: st.T.load = 0; st.T.fat = 0; load_out(me, n, x - f * 4, 10, -f, 30 + 16 * n)      # the foot comes out of the ground and slings its load back over him
    keys.stick(); yield from wait(9)
# b) Thrown Ahead
def hurl(me, far=None, held=False):
    c = me.c; T = me.T; n = T.load; lv = me.level; f = me.f; far = far or 34 + 16 * n; keys.tap('heavy') if not held else None; yield from me.play(K(SW2(me), 6 + n, -4, 'both', az=az(me, 150), el=0, gr=BW(me)), K(UP, 3, 7, 'line', az=az(me, 60), el=26, sweep=True, lift=2), K(P(UP, tilt=-12, chest=(0, 4, 0), jaw=1), 1, 3, 'line', az=0, el=36, sweep=True, lift=0)); x0, y0, u0 = me.spot(T.long * .4); T.flip = False; me.T = None; me.sweep = False; x1 = max(26, min(150, me.x + f * far)); N = 9 + n; h = 16 + 3 * n; c.jolt = 3 + n; hitn = []
    def fly(sc, t, k=[0]):
        k[0] += 1; t = k[0] / N
        if t > 1: return
        X, U, el = lerp(x0, x1, t), lerp(u0, 4, t) + 4 * h * t * (1 - t), (180 - 90 * t if f < 0 else 180 + (-90) * t); T.fat += (n - T.fat) * .4; q, place = T.drawn((0, 0, 0), 0, 180 - 90 * EASE['both'](t), 90 * f, 0); A = {}
        c.free = True; sc.put(Cell({a: v[0] for a, v in inkz(q).items()}, True), X, me.y - 1, lift=U, shadow=True, z=2); c.free = False
        for g in c.foes:
            if g not in hitn and not g.hidden and abs(g.x - X) < 12 and U < 18: hitn.append(g); clap(c, g.x, g.y, 9, lv, 1); g.hit(f * 3, 0, 2.6, 24, 10)
    c.each.append(fly); yield from me.play(Key(P(UP, tilt=-4, jaw=1, chest=(0, 4, -1)), 4, 1), Key(DOWN2, N - 4, 0, 'both')); me.T = T; st = stand_(me, x1, me.y - 1); slam(c, me, x1, me.y + 1, .9 + .2 * n); c.jolt = 6 + n; st.shake = 4
    for g in near(c, x1, me.y, 16 + 5 * n, 14): g.hit((1 if g.x > x1 else -1) * 2.6, 0, 2.6 + .3 * n, 26, 10)
    yield from me.play(Key(me.rest, 5, how='both')); st.shake = 0
def felled(me, f):                                   # he is at its foot and strikes it over, the load makes it heavy
    st = me.st; me.dir = 'right' if f > 0 else 'left'; tx = st.x - 13 * f
    if abs(tx - me.x) > 5: yield from me.go(tx - me.x, 0, speed=4.4, run=True)
    me.dir = 'right' if f > 0 else 'left'; keys.stick(f, 0); yield from shove(me); n = st.T.load; st.T.notch = n; yield from fall(me, f); st.shake = 0; crash_(me, n); keys.stick(); yield from wait(8)
# c) It Rises Again
def rises(me, n=9):                                  # the weight in its foot sets it up
    st = me.st; e = st.el
    for i in range(n): t = (i + 1) / n; st.el = lerp(e, 90, t * t * (3 - 2 * t)); st.z = st.T.ball * .9 * t; st.arc = []; yield
    me.c.thud(st.x, st.y, .8); st.shake = 3
def tumble(me, f, last=False):                       # one fall of it, to where it is struck; then it stands again, a load less
    st = me.st; n = st.T.load; st.shake = 4; st.T.notch = n; yield from fall(me, f, 11); st.shake = 0; crash_(me, max(1, n)); yield from wait(3)
    if not last: st.T.load = max(0, n - 1); me.c.burst('dirt', st.x, st.y, 3, 8, 2, 180 if f > 0 else 0, 90, lift=2, shape='chip', rest=12, glow=False); yield from rises(me); st.shake = 0
def knock(me, f):                                    # light on the standing tree: a claw blow sends it over
    st = me.st; tx = st.x - 13 * f
    if (st.x - me.x) * f < 0 or abs(tx - me.x) > 7:   # round to its other side
        g = 1 if tx > me.x else -1; yield from me.go((st.x - me.x) + 0, 9, speed=4, run=True); yield from me.go(tx - me.x, st.y + 1 - me.y, speed=4, run=True)
    me.dir = 'right' if f > 0 else 'left'; keys.stick(f, 0); keys.tap('light'); me.tone = ('Wyb', 'sou', 'Wpn')[me.level - 1]; yield from me.play(Key(RAKE_W, 4, -2, 'both'), Key(RAKE, 2, 5, 'line', 'r')); splinters(me.c, st.x, me.y, 9, me.level, 4, f, 1.6, 2.4); clap(me.c, st.x, me.y, 10, me.level, .9, 20); me.c.go(settle_back(me)); yield from tumble(me, f); keys.stick()
def ridden(me, stages):                              # heavy held: up into the crown, and it swings over to both sides under him till the load is used up
    c = me.c; st = me.st; L = LEN[me.level]; keys.press('heavy', stages); me.dir = 'right' if st.x > me.x else 'left'; f = me.f; yield from me.play(Key(P(CROUCH), 4, -1, 'both')); C = P(tilt=-52, rh=(2, 8, 28), lh=(2, 9, 18), rf=(3, 1, 3), lf=(3, 3, 9), jaw=.6, pitch=-10); D = P(C, rh=(2, 9, 18), lh=(2, 8, 28), rf=(3, 3, 9), lf=(3, 1, 3)); x0 = me.x
    for i in range(8): k = (i + 1) / 8; me.p = C.mix(D, .5 - .5 * math.cos(i * 1.3)); me.lift = L * .55 * k; me.x = lerp(x0, st.x - f * 6, min(1, k * 3)); st.shake = 2; yield
    for j in range(stages):
        keys.stage(j + 1); me.dir = 'right' if f > 0 else 'left'; keys.stick(f, 0); yield from fall(me, f, 10, True); crash_(me, max(1, st.T.load)); st.T.load = max(0, st.T.load - 1); me.lift = 5; yield from wait(3)
        if j < stages - 1:
            e = st.el
            for i in range(8): t = (i + 1) / 8; st.el = lerp(e, 90, t); st.z = st.T.ball * .9 * t; st.arc = []; r = L * .62; me.x = st.x + st.f * math.cos(RD(st.el)) * r; me.lift = math.sin(RD(st.el)) * r + 3; yield
            f = -f
    keys.let('heavy'); keys.stick(); yield from me.play(Key(P(LANDED, squat=5), 4, 0, lift=0)); me.lift = 0
# ---- clips
def film(c, g):
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=420); c.sc._close(); return c.sc.frames[:end[0] if end else 420]
def fresh(c, me, *P_):                               # who still stands walks off, the next ones come in; P_: place, in how many frames
    for g in c.foes:
        if not g.hidden and not g.big: g.last_ = False; g.way = (-20 if g.x < me.x else 198, g.y); g.speed = 2.4
    out = []
    for x, y, *k in P_: X = 186 if x > me.x else -10; g = Mob(c, X, y); g.way = (x, y); g.speed = max(.7, abs(X - x) / (k[0] if k else 24)); out.append(g)
    return out
def back_home(c, me, x, spots):
    me.dir = 'right' if x >= me.x else 'left'; me.turned(); fresh(c, me, *spots)
    if abs(x - me.x) > 3 or abs(me.y - 70) > 2: yield from me.go(x - me.x, 70 - me.y, speed=3.4, run=abs(x - me.x) > 18)
    me.x, me.y = x, 70; me.dir = 'right'; me.turned(); yield from me.settle(5); yield from me.stand(12)
def many(l, *q): return q[:min(len(q), 1 + l)]
def a_play(l):
    sp = many(l, (104, 70), (126, 66), (138, 75)); c = Grove(176, 100); me = Bite(c, 52, 70, l); F = [Mob(c, *q) for q in sp]
    def s():
        keys.say('light: pound, plough: earth loads the roots'); yield from me.stand(8); yield from pound_(me); yield from plough(me) if l > 1 else wait(1); yield from pound_(me, 4) if l > 2 else wait(1); keys.say('heavy: he plants it, load and all'); fresh(c, me, (me.x + 52, 71), (me.x - 26, 70)); yield from plant_(me); yield from wait(6)
        keys.say('again: the crown falls ahead, the load behind'); yield from fell(me); yield from wait(6); keys.say('hold light: he rolls it on and it grows'); yield from take(me); yield from me.go(-20, 0, 4) if me.x > 70 else wait(1); me.dir = 'right'; me.turned(); fresh(c, me, (me.x + 50, 70), (me.x + 72, 73)); yield from me.settle(3); yield from roll_(me, 38)
        keys.say('hold heavy: planted, climbed, ridden down'); yield from plant_(me); fresh(c, me, (me.x + 44, 70, 14), (me.x + 60, 74, 14), (me.x - 24, 68, 14)); keys.press('heavy', l); n = me.st.T.load; yield from ride(me, l); load_out(me, max(1, n), me.st.x - 4, 10, -1, 30 + 14 * n); me.st.T.load = 0; yield from wait(5); yield from take(me); yield from back_home(c, me, 52, sp)
    return film(c, s())
def b_play(l):
    sp = many(l, (92, 70), (128, 66), (138, 75)); c = Grove(176, 100); me = Bite(c, 40, 70, l); F = [Mob(c, *q) for q in sp]
    def s():
        keys.say('light: pound, plough: earth loads the roots'); yield from me.stand(8); yield from pound_(me); yield from plough(me) if l > 1 else wait(1); yield from me.settle(4); fresh(c, me, (me.x + 50 + 12 * l, 71), (me.x + 34, 69)); keys.say('heavy: he throws it, farther with each load'); yield from wait(6); yield from hurl(me)
        keys.say('it stands where it struck: he fells it back'); x = me.st.x; fresh(c, me, (x - 24, 70, 12), (x - 42, 72, 12)); yield from me.go(x + 16 - me.x if x < 140 else 156 - me.x, 0, speed=5, run=True); me.st.x = min(x, 142); yield from felled(me, -1)
        keys.say('hold light: he rolls it on and it grows'); yield from take(me); yield from me.go(34 - me.x, 0, 4.4, True); me.dir = 'right'; me.turned(); fresh(c, me, (78, 70), (104, 72)); yield from me.settle(4); yield from roll_(me, 30); keys.say('hold heavy: he flies with it, hanging on'); keys.press('heavy', l); fresh(c, me, (124, 70, 16), (138, 74, 16))
        for i in range(l): keys.stage(i + 1); yield from me.play(K(SW2(me), 5, -1, 'both', az=az(me, 130 + 10 * i), el=2, gr=BW(me)))
        keys.let('heavy'); yield from flown(me, 40 + 8 * l); yield from take(me); yield from back_home(c, me, 40, sp)
    return film(c, s())
def flown(me, far):                                  # thrown with him at its end: he lands with it, all his weight
    c = me.c; T = me.T; n = T.load; f = me.f; x0 = me.x; N = 11 + n; far = min(far, 138 - me.x); me.solid = False
    for i in range(N): t = (i + 1) / N; me.p = SHOTP if t < .6 else P(DOWN, tilt=10, rf=(4, -9, 9), lf=(4, -12, 10)); me.x = x0 + f * far * t; me.lift = (18 + 4 * n) * 4 * t * (1 - t); me.az = 0; me.el = lerp(30, -86, EASE['both'](t)); me.sweep = True; me.arc.append((c.t, me.sample(T, me.state()))); yield
    me.sweep = False; me.lift = 0; me.solid = True; st = stand_(me); slam(c, me, st.x, me.y + 1, 1.2 + .2 * n); c.jolt = 8; c.stop = 2; load_out(me, n, st.x, 8, f, 34); load_out(me, max(1, n - 1), st.x, 8, -f, 34)
    for g in near(c, st.x, me.y, 24 + 5 * n, 15): g.hit((1 if g.x > st.x else -1) * 3, 0, 3.2, 28, 10) if me.level < 3 or g.big else g.wreck(2)
    T.load = 0; yield from me.play(Key(P(DOWN2), 6, -2), Key(me.rest, 6, -2, 'both'))
SHOTP = P(BOUND, tilt=-6, jaw=1)
def c_play(l):
    sp = many(l, (100, 70), (124, 66), (136, 75)); c = Grove(176, 100); me = Bite(c, 52, 70, l); F = [Mob(c, *q) for q in sp]
    def s():
        keys.say('light: pound, plough: earth loads the roots'); yield from me.stand(8); yield from pound_(me); yield from plough(me) if l > 1 else wait(1); loads(me, me.x + 30, me.y) if l > 2 else None; keys.say('heavy: it stands on its own heavy ball'); yield from plant_(me, False); X = me.st.x; fresh(c, me, (X + 38, 71, 16), (X + 56, 68, 16), (X - 44, 71, 16)); yield from wait(8)
        keys.say('light: struck down, and it rises again'); yield from knock(me, 1)
        if l > 1: keys.say('as often as it was loaded, to any side'); fresh(c, me, (X - 40, 70, 10), (X - 54, 73, 10)); yield from knock(me, -1)
        me.st.T.load = 0
        keys.say('empty, it is felled for good'); me.dir = 'right' if me.st.x > me.x else 'left'; yield from shove(me); yield from tumble(me, me.f, True); yield from wait(6)
        keys.say('hold heavy: up, and it swings with him'); yield from take(me); me.T.load = l; me.T.fat = 0; loads(me, me.x + 20 * me.f, me.y); yield from me.go(76 - me.x, 0, 4, True); me.dir = 'right'; me.turned(); yield from plant_(me, False); X = me.st.x; fresh(c, me, (X + 36, 70, 14), (X - 36, 70, 14), (X + 52, 74, 14)); yield from ridden(me, l); yield from take(me); yield from back_home(c, me, 52, sp)
    return film(c, s())
def fight(k):
    def fn(l):
        sp = ((112, 70), (24, 72)); c = Grove(176, 100); me = Bite(c, 60, 70, l); F = [Mob(c, *q) for q in sp]; B = Mob(c, 140, 70, True); B.way = (118, 70); B.speed = .5
        def s():
            keys.say('a fight, level 3'); yield from me.stand(8); yield from pound_(me); yield from plough(me); keys.say({'a': 'loaded: planted, and struck over', 'b': 'loaded: thrown at the big one', 'c': 'loaded: it stands on its ball'}[k])
            if k == 'a': yield from plant_(me); fresh(c, me, (me.x - 28, 71, 14), (me.x - 48, 68, 16)); yield from fell(me); keys.say('the big one under it, the rest behind him'); yield from wait(8); yield from take(me); keys.say('and the other way'); yield from me.settle(2); yield from roll_(me, -30); G = fresh(c, me, (me.x - 44, 70, 16), (me.x - 60, 73, 16)); yield from plant_(me); yield from fell(me, -1)
            if k == 'b': yield from me.settle(4); B.way = None; B.x = min(B.x, 132); yield from hurl(me, max(40, B.x - me.x - 6)); fresh(c, me, (me.x + 16, 70, 10), (me.x - 20, 72, 14)); keys.say('after it, and back down over them'); yield from me.go(me.st.x + (14 if me.st.x < 120 else 10) - me.x, 0, 5, True); yield from felled(me, -1); yield from take(me); keys.say('and himself with it'); me.dir = 'left'; me.turned(); fresh(c, me, (me.x - 56, 70, 14), (me.x - 40, 74, 14)); me.T.load = 2; yield from me.play(K(SW2(me), 9, -1, 'both', az=az(me, 150), el=2, gr=BW(me))); yield from flown(me, 44)
            if k == 'c': yield from plant_(me, False); keys.say('down on the big one, up, down behind him'); yield from knock(me, 1); fresh(c, me, (me.x - 34, 70, 12), (me.x - 50, 73, 12)); yield from knock(me, -1); keys.say('and he rides the last of it'); me.st.T.load = 2; yield from ridden(me, 2)
            B.pin = min(B.pin, 6); yield from take(me); B.way = (140, 70); B.speed = 2; yield from back_home(c, me, 60, sp)
        return film(c, s())
    return fn
SCENES = dict(arms=arms, a_play=a_play, b_play=b_play, c_play=c_play, **{f'{k}_fight': fight(k) for k in 'abc'}); LEVELS = {f'{k}_fight': (3,) for k in 'abc'}
if __name__ == '__main__':
    from PIL import Image
    import stage; RG = {v: k for k, v in stage.BACK.items()}; o = Image.new('RGB', (4 * 91, 3 * 73), (255, 0, 255))
    for l in (1, 2, 3):
        for j, (d, ld) in enumerate((('right', 0), ('right', l), ('down', 0), ('left', 0))):
            c = Grove(176, 100); me = Bite(c, 60, 70, l, d, ld); me.turned(); me.T.fat = ld; im = Image.new('RGB', (90, 72), (138, 197, 76)); [im.putpixel((x + 45, y + 62), RG[v][:3]) for (x, y), v in me.cell().px.items() if 0 <= x + 45 < 90 and 0 <= y + 62 < 72]; o.paste(im, (j * 91, (l - 1) * 73))
    o.resize((o.width * 4, o.height * 4), 0).save(os.path.join(ROOT, 'agent/scratch/wolf/now.png'))
