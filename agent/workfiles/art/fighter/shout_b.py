# shout_b.py: The Shout, set b, Spent at Once: full after a kill (fill), me.leak empties him, empty he is slow and plain. its moves, then its scenes:
# line(): a step so quick he is a line; through(): the same, past all who stand on it; plain(): with no breath; roar_(): the mouths out of the ground;
# flick_(), erupt(): the late pebble; land(): the piece of field with a house on it
from shout_play import *
_t = man.torso
def torso_(level, view, i, bare): return (_t(level, 'up', i, bare)[0], _t(level, 'right', i, bare)[1]) if view == 'turned' else _t(level, view, i, bare)   # his back to us, his face to the foe
man.torso = torso_; FRONT['turned'] = (0, 0, 0, 1)
B.update(
    spin=Pose(sink=-7, lean=.02, near=(-12, -8), far=(9, -11), feet=((-3, 0), (22, -15)), view='turned', head=(1, -1)),                 # the heel, turned through
    low=Pose(sink=-4, lean=.36, near=(-14, -6), far=(9, -9), feet=((-15, 0), (7, 0)), view='right', head=(0, -1)),                      # before the step
    knee=Pose(sink=-9, lean=.06, near=(-14, -8), far=(6, -15), feet=((11, -13), (-5, 0)), knee=(1, -1), view='right', head=(0, -1)),
    scoop=Pose(sink=-5, lean=.24, near=(-14, -8), far=(24, -10), feet=((-16, 0), (8, 0)), hands=('fist', 'palm'), view='right', head=(0, -1)),   # the arm alone goes under it
    drop=Pose(sink=-6, lean=-.2, near=(-13, -13), far=(5, -15), feet=((-3, -9), (19, -4)), view='open', front=(1, 1, 0, 1)),             # down out of the air, the heel first
    bear=Pose(sink=-3, near=(-13, -20), far=(14, -20), feet=((-12, 0), (12, 0)), elbow=(1, -1), hands='palm', view='open', front=(1, 1, 1, 1)),    # its weight on bent arms
    after=Pose(sink=-5, lean=.16, near=(-21, -13), far=(23, -17), feet=((-20, 0), (14, 0)), hands='palm', view='right', head=(1, -2)),  # one long step after the throw, arms flung out
    open=Pose(sink=-9, near=(-21, -15), far=(22, -15), feet=((-12, 0), (12, 0)), elbow=(1, -1), hands='push', head=(1, -2), **V))
def on(me, key, fn):                                 # play a key; fn on its last frame, so that the foe is hurt on the frame the limb is there
    for i, _ in enumerate(me.play(key)):
        if i == key.n - 1: fn()
        yield
def fill(c, me):                                     # a kill: full at once. stones leap, his cloth flies
    me.want = 1; me.full = max(me.full, .8); me.blown = 1.3; me.fell = 0
    for r in me.rocks:
        if r.state != 'hung': r.x = me.x - me.f * abs(r.x0) * .8 if r.state == 'gone' else r.x; r.y = me.y + (-3 if r.i % 2 == 0 else 2) if r.state == 'gone' else r.y
        r.state = 'hung'; r.leap = 16
    c.burst('turf', me.x, me.y, 2, 6, 2, 90, 140, lift=2, shape='leaf', rest=8, glow=False)
def drawn(c, me, x0, f, d, up=0):                    # he was a line: his own colours drawn out along the way, and the grass parted
    L = me.level; y = me.y
    def fn(k):
        px = {}
        if k > 3: return
        l = d * (1, .8, .5, .25)[k]
        for h, w, T, s in ((-7, 5, AIR[L] if L > 1 else ('W', 'y', 'b', 'n'), 3), (-15, 3, ('r', 'r', 'w', 'w') if L > 1 else ('y', 'b', 'b', 'n'), 4), (-2, 2.4, ('b', 'n', 'n', 'n'), 6)): sheet(px, bez((-l - 4, h + 1), (-l / 2, h - 1), (-5, h)), lambda q, w=w: 1 + w * q, T, s + k, .6, holes=.2)
        return ink(px)
    put(c, fn, lambda: me.x, y, lambda: me.lift, -.6, 4, f); lie(c, furrow(d, L), x0 + f * d, y, 26, f) if me.lift < 4 else 0
KIND = {0: (B['line'], 30, 'f', (4, 1.6), 0), 1: (B['elbow'], 21, '', (3, 2.8), 1), 2: (B['spin'], 31, 'F', (4.6, 2.2), 1), 3: (B['knee'], 21, 'N', (.8, 5.4), 1), 4: (B['scoop'], 33, 'f', (1.6, 5.4), 1)}    # pose, reach, limb, throw, spark
def line(c, me, g, kind=0, die=True, wait=4, cost=.12, v=None, lift=None, hold=4):    # low, then there: he stops with the limb on the foe. kind 0 fist, 1 elbow, 2 a turn into the heel, 3 knee, rising, 4 a hand from below. lift: up there, in the air
    f = 1 if g.x > me.x else -1; me.dir = 'right' if f > 0 else 'left'; me.stones = 'back'; me.say = 'set'; p, r, sm, v0, n = KIND[kind]; v = v or v0; k = 0 if lift is None else lift
    p = p if lift is None else p.but(feet=((-12, -4), (5, -7))) if kind < 2 else p
    yield from me.play(Key(B['low'], wait, -2, 'both') if lift is None else Key(P['leap'], wait, 2, 'out', lift=lift)); x0 = me.x; d = max(4, abs(g.x - x0) - r); drawn(c, me, x0, f, d) if d > 12 else 0; me.solid = False; me.blown = 1.2
    def hit(): me.x = g.x - f * r; me.want -= cost; struck(c, me, g, v[0] * f, v[1], 15 * f, die, 2, n); fill(c, me) if die else 0
    yield from me.play(Key(B['line'] if kind != 2 else B['low'].but(view='down', lean=.1), 2, d * .85, 'line', sm or 'f', lift=lift)); yield from on(me, Key(p, 1, d * .15, 'line', sm or 'f', lift=lift), hit); yield from me.play(Key(p.but(lean=p.lean + .03), hold, 1, lift=lift)); me.solid = True
def through(c, me, F, x1, die, wait=5, kind=0):       # past all who stand on the line, each is struck as he passes; he stands beyond them
    f = 1 if x1 > me.x else -1; me.dir = 'right' if f > 0 else 'left'; me.stones = 'back'; yield from me.play(Key(B['low'], wait, -2, 'both')); x0 = me.x; d = abs(x1 - x0); drawn(c, me, x0, f, d); left = list(F); me.solid = False; me.blown = 1.25; p = B['line']; me.calm = False
    for i in range(5):
        me.p = p; me.smear = 'f'; me.x = lerp(x0, x1, ((i + 1) / 5) ** .9)
        for g in list(left):
            if (g.x - me.x) * f <= 24: left.remove(g); struck(c, me, g, (.5 if die else .9) * f, 4.2 if die else 1.4, (15 if die else 0) * f, die, 0, (0, 1, 4)[len(left) % 3])
        yield
    me.smear = ''; yield from me.play(Key(p.but(lean=.46, far=(20, -11)), 5, 2, 'out')); me.solid = True; fill(c, me) if die else 0
def plain(c, me, g, n=14):                           # no breath left: he walks, guard up, one plain fist, no streak, no stones; it is a kill, so he is full on that frame
    f = 1 if g.x > me.x else -1; me.dir = 'right' if f > 0 else 'left'; me.say = 'set'; me.want = 0; me.calm = False; d = max(0, abs((g.way or (g.x,))[0] - me.x) - 31); w = B['ready'].but(view='right', lean=.12, near=(-8, -8), far=(12, -9))
    for i in range(n): k = i // 5 % 2; h = math.sin(i % 5 / 5 * math.pi) * 2.5; me.p = w.but(sink=-5 + (i % 5 < 2), feet=((-9 + 3 * k, -h * k), (8 - 3 * k, -h * (1 - k)))); me.x += f * d / n; yield
    yield from me.play(Key(B['coil'], 6, -1, 'both'))
    def hit(): struck(c, me, g, 2.4 * f, 2, 12 * f, True, 2, 0); fill(c, me)
    yield from me.play(Key(B['coil'].mix(B['straight'], .55), 1, 0, 'line', 'f')); yield from on(me, Key(B['straight'], 1, 1), hit); yield from me.play(Key(B['straight'], 5, 1))
def maw(c, me, x, y, s, foes, k=1.0, ang=None, die=True, hold=4):    # out of the ground at his feet: turf lifts as two lips, the jaws rise and shut outward on who stands there. it does not travel. ang: turned that way for good (up and down the field)
    L = me.level; K = k * (1.12, .95, .84)[L - 1]; M = 9; A = (-84, -84, -82, -78, -72, -62, -48, -30, -14, -8)
    def jaw(t):
        if t < 2 or t > M + hold + 8: return
        a = ang if ang is not None else A[min(t, M)]; g = (2, 2, 2, 2, 2, 1.9, 1.8, 1.6, 1.1, 1.15 if foes and foes[0].big or L == 1 else .5)[min(t, M)] if t < M + hold else .8; up = min(9, (t - 1) * 1.6) if ang is None else 2
        q = jaws(L, K * min(1, .3 + .12 * t), t // 3 * 3, max(0, t - M - hold) / 8, g, a); q = q if L == 1 else ink(q); return {(a_, b - round(up)): v for (a_, b), v in q.items() if b - up <= 1}
    def lips(t):
        g = min(1, t / 4); px = {}
        for i, (n, w) in enumerate((('t1', -7), ('t2', 9))): q = ink(stone(n, False, w > 0)); px.update({(a, b): v for (a, b), v in at_(q, w * (.4 + .6 * g), 7 - 12 * g + max(0, t - M - hold) * 1.3).items() if b <= 1})
        return px
    put(c, jaw, x, y, 0, 4 if ang is None else 1, 40, s); put(c, lips, x, y, 0, 5 if ang is None else 2, M + hold + 9, s); lie(c, lambda t: {(a, b): v for (a, b), v in pit(L, min(9, t)).items() if math.hypot(a / 13, b / 5.5) < 1 + .3 * noise2(a, b, 2)}, x, y, 34); c.dust(x, y, 6, s)
    def go():
        for _ in range(M): yield
        c.jolt = 5; later(c, 2)
        for g in foes:
            g.way = None; g.tok = object(); g.hit(0, 0, 0, 60, scrap=False)
            if L > 1: g.crazed = min(1, g.crazed + .4)
        for i in range(hold):
            for g in foes: g.x += s * (.5 if g.big else 0) * (ang is None)
            yield
        for i, g in enumerate(foes):
            if ang is not None: gone(c, g, s)
            elif g.big: struck(c, me, g, 2.6 * s, 0, 0, die, 0, None)
            else: struck(c, me, g, (3.6 - .4 * i) * s, 2.4 + .5 * i, 13 * s, die, 0, None); g.flash *= L > 1
    c.go(go())
def roar_(c, me, right=(), left=(), up=(), down=(), wait=8, die=True, cost=1.0):   # the shout: chin up, chest out, he stands free in the middle
    me.stones = 'back'; me.say = 'set'; yield from me.play(Key(B['gather'].but(sink=-3), wait, 0, 'both')); f = me.f; me.tremble = 0
    for F, s in ((right, f), (left, -f)): maw(c, me, me.x + s * (25, 25, 33)[me.level - 1], me.y, s, F, 1.25 if F and F[0].big else 1, die=die) if F else 0
    for F, s in ((up, -1), (down, 1)): maw(c, me, F[0].x, F[0].y + 1, 1, F, .42 if s < 0 else .46, -90) if F else 0
    yield from me.play(Key(B['gather'].but(sink=-6), 3)); me.say = 'shout'; me.blown = 1; c.jolt = 3; yield from me.play(Key(B['open'], 2, 0, 'snap')); yield from me.play(Key(B['open'], 8)); me.say = 'set'; me.want = max(0, me.want - cost); yield from me.play(Key(B['open'].but(near=(-19, -10), far=(20, -10)), 8))
def flick_(c, me, X, foes=(), wait=20, die=True, hold=6, first=None, look=None):   # thumb and finger, the hand springs open; a pebble; a dent that grows; nothing; then the field opens. look: who bends over the dent
    L = me.level; f = me.f; me.stones = 'back'; yield from me.play(Key(B['flick'], hold, -1, 'both')); yield from me.play(Key(B['flung'], 1, 2, 'line', 'f')); x0 = me.x + f * 20; n = max(3, round(abs(X - x0) / 11)); me.want -= .2; t0 = c.t
    put(c, lambda k: pebble(L, k, 13) if k < n else None, lambda: lerp(x0, X, EASE['line'](min(1, (c.t - t0 + 1) / n))), me.y, lambda: 15 - 9 * min(1, (c.t - t0 + 1) / n), 5, n, f)
    def go():
        for _ in range(n - 1): yield
        c.dust(X, me.y, 4, -f); lie(c, lambda k: dent(L, round(k * 14 / wait)), X, me.y + 1, wait + 12)
        for i in range(wait):
            if look and not look.hidden and look.stunned <= 0 and i > 5: look.lean += ((.45 if (i // 7) % 2 else .2) * look.f - look.lean) * .3
            if i > wait - 7: c.rise_('dirt', X, me.y, 1, 1, 8, .8, 10, shape='chip', glow=False)
            yield
        erupt(c, me, X, foes, die)
    c.go(go()); yield from me.play(Key(B['flung'].but(near=(-15, -4)), 8))
def erupt(c, me, X, foes, die=True):                 # late and huge: the jaws stand up out of the ground, taller than he is, and shut over who stands there
    L = me.level; lie(c, lambda k: pit(L, k), X, me.y, 40); put(c, lambda t: burst(L, t, True, (2, 2, 1.7, 1.1, .5 + .5 * (L == 1), .5 + .4 * (L == 1), .9)[min(6, t)]), X, me.y + 1, 0, 3, 12); put(c, lambda t: burst(L, t, False), X, me.y + 1, 0, 4, 12); c.jolt = 6
    def go():
        F = [g for g in foes if not g.hidden and abs(g.x - X) < 30]
        for g in F: g.lean = 0; g.way = None; g.tok = object(); g.grip = True; g.hit(0, 0, 0, 40, scrap=False)
        for i in range(4): 
            for g in F: g.lift += 0 if g.big else (3, 4, 4, 3)[i]; g.x += (X + (g.x - X) * .5 - g.x) * .3; g.turn += 0 if g.big else 14
            yield
        c.jolt = 4
        for j, g in enumerate(F): g.crazed = .6 * (L > 1); g.grip = None; struck(c, me, g, 1.6 if g.big else (1.2 + j) * me.f, 0 if g.big else 4.6 + .6 * j, 17, die, 3 if j == 0 else 0, None); g.flash *= L > 1
        if F and die: fill(c, me)
    c.go(go())
    for q, x, u in upheaval(L, 2): c.pieces.append(Piece(ink(q), X + x * .5, me.y, 8, x * .06, .1, 3 + u * .035, g=.3, spin=.06, rest=8, z=2))
def land(c, me, g, n=26, others=(), die=True, late=False):       # a piece of the field comes out of the ground over him, bent arms, straight arms; thrown it stands on who was there and splits along its joints, the house goes last. late: the pebble in it goes off as it lands
    L = me.level; f = me.f; me.stones = 'back'; me.say = 'set'; z = (.74, 1, 1.32)[L - 1]; s = dict(x=f * 22, up=0, g=.3, on=True); under = 5.5 * z
    def held(): q = me.man().handat; return max(-q[0][1], -q[1][1]) + under + me.lift
    lie(c, lambda k: pit(L, min(9, k // 3)), me.x + f * 22, me.y, 58)
    def d(sc, t):
        if s['on']: sc.put(Cell({a: b for a, b in ruin(L, round(s['g'] * 8) / 8).items() if a[1] - s['up'] <= 1}, True), me.x + s['x'], me.y, lift=round(s['up']), shadow=False, z=.2 if s['up'] > 24 and abs(s['x']) < 9 else 3)
    c.each.append(d); yield from me.play(Key(B['low'].but(view='open', near=(-12, -2), far=(14, -2), feet=((-11, 0), (10, 0)), lean=0, sink=1, front=(1, 1, 1, 1)), 5, 0, 'both')); me.calm = False; p0 = me.p
    for i in range(n):
        k = EASE['both']((i + 1) / n); me.p = p0.mix(B['bear'], min(1, k * 1.15)); s.update(x=f * 22 * (1 - k), g=.3 + .7 * min(1, k * 1.25)); s['up'] = lerp(2, held(), k); me.tremble = int(i % 4 < 2)
        if i % 2: c.bit(me.x + s['x'] + random.uniform(-9, 9), me.y, max(0, s['up'] - 12), 0, 0, 0, .25, 18, 'dirt', shape='chip', glow=False)
        yield
    def follow(gen):
        for _ in gen: s['up'] = held(); yield
    me.say = 'shout'; yield from follow(me.play(Key(B['bear'].but(sink=0), 4, 0, 'both'), Key(B['raise_'], 4, 0, 'out'))); me.tremble = 0; yield from follow(me.play(Key(B['raise_'], 3), Key(B['raise_'].but(lean=-.12, sink=-5), 4, -2, 'both'))); X = g.x; a = me.x; u0 = s['up']; N = 7; me.say = 'set'; me.want = 0; me.blown = 1.2; rest = 8 * z
    for i in range(N): k = (i + 1) / N; me.p = B['raise_'].mix(B['after'], min(1, (i + 1) / 4)); me.x = a + f * 12 * min(1, k * 1.6); me.smear = 'nf' if i < 3 else ''; s.update(x=lerp(a, X, k ** 1.1) - me.x, up=lerp(u0, rest, k ** 2) + 7 * math.sin(k * math.pi)); yield
    me.smear = ''; s['on'] = False; c.jolt = 7; c.thud(X, me.y, 1.4); broken(c, me, X, rest, f); lie(c, pit(L, 9), X, me.y, 32); later(c, 3)
    if g.big: g.way = None; g.hit(0, 0, 0, 40, scrap=False); g.crazed = 1; g.lean = .5 * f; c.go(after(2, lambda: crushed(c, g, f)))
    else: g.way = None; g.hit(0, 0, 0, 30, scrap=False); g.crazed = .7; g.sq = .6; c.go(after(2, lambda: crushed(c, g, f)))
    for h in others:
        if not h.hidden: struck(c, me, h, 3 * f if (h.x - X) * f > 0 else -.3 * f, 3.2 if (h.x - X) * f > 0 else 5, 15 * f, die, 0, None)
    if late: c.go(after(6, lambda: erupt(c, me, X, others)))
    fill(c, me); yield from me.play(Key(B['after'].but(lean=.2), 8, 1, 'out'))
def crushed(c, g, f):                                # what stood under it comes out on both sides, before the rock
    if g.hidden: return
    P_ = parts(g.cell(), 9 if g.big else 6, 4); g.hidden = True
    for i, (px, mx, my) in enumerate(P_): w = 1 if (i % 3 or f < 0) == (f > 0) else -1; c.pieces.append(Piece(px, g.x + mx + 6 * w, g.y + 3, max(2, -my * .6), w * (1.7 + .35 * (i % 4)), .1, 1.6 + .3 * (i % 3), g=.3, spin=.12 * w, rest=6, z=6))
def after(n, fn):
    for _ in range(n): yield
    fn(); yield
def broken(c, me, X, up, f):                         # it stands in the ground 3 frames, its joints open over 8, the blocks lean out and sink; the house topples last
    L = me.level; F = field(L); t0 = c.t; way = (-1, -.15, 1, -.5, .6, 1.5)
    def d(sc, t):
        k = t - t0; o = max(0, min(8, k - 2)); sink = max(0, k - 12) * 1.5
        for i in (3, 4, 1, 0, 2, 5):
            q = F[i]; q = rot(Cell(q, True), way[i] * o * 2.2).px if o > 3 else q; dx = way[i] * o * 1.1 * (.8 + .3 * L); drop = max(0, o - 3) * (.9 if i != 1 else .5); q = {(a, b): v for (a, b), v in q.items() if b - up + drop + sink <= 2}
            if q: sc.put(Cell(q, True), X + dx, me.y, lift=round(up - drop - sink), shadow=False, z=3 + (i == 5))
        if k < 17:
            H = F[6]; e = max(0, k - 8); a = 86 * (e / 8) ** 2; y0 = max(b for _, b in H); x1 = max(a_ for a_, _ in H) if f > 0 else min(a_ for a_, _ in H); q = {(a_ - x1, b - y0): v for (a_, b), v in H.items()}; q = rot(Cell(q, True), a * f).px if e else q; low = max(0, o - 3) * .5 + (e / 8) ** 2 * max(0, up - y0 - 2)
            sc.put(Cell(q, True), X + x1 + e * f * .6, me.y, lift=round(up - y0 - low), shadow=False, z=5); s_[0] = (q, X + x1 + e * f * .6)
        if k == 17:
            q, x = s_[0]; c.dust(x + 8 * f, me.y, 8, f); c.thud(x + 8 * f, me.y, .8)
            for px, mx, my in parts(Cell({(a_, b - 1): v for (a_, b), v in q.items()}), 4 + L, 5): c.pieces.append(Piece(px, x + mx, me.y + 2, max(1, -my), .8 * f + mx * .05, .1, 1.2, g=.3, spin=.1 * f, rest=4, z=4))
    s_ = [None]; c.each.append(d)
def ahead_(c, me, d, n=14, y=None, big=False): x1 = me.x + d; return come(c, 186 if d > 0 else -10, x1, n, y or me.y, big)
def home(c, me, x):
    if abs(me.x - x) > 6: keys.stick(1 if x > me.x else -1); yield from me.dash(x - me.x)
    keys.stick(); me.dir = 'right'; yield from me.settle(5)
def spent(c, me, n=11, x=None):                      # it runs out: the stones fall one by one behind him
    me.want = .5; me.leak = .5 / n; yield from me.settle(4); yield from me.stand(n - 4); me.leak = 0; me.want = 0
def breath(c, me, n):                                # a last breath in, on the spot
    yield from me.play(Key(B['gather'].but(sink=-5), 5, 0, 'both')); me.tremble = 1; yield from me.play(Key(B['gather'].but(sink=-3), n, 0, 'both')); me.tremble = 0
def b_light(level):
    Y = 84 if level < 3 else 62; c = Stage(); me = Caller(c, (40, 40, 46)[level - 1], Y, level, 1.0); me.home = me.stones = 'back'; me.leak = .003; a0 = me.x
    def first():                                     # straight and back
        g = ahead_(c, me, 56); keys.say('full of breath he is so quick he is a line'); yield from me.stand(12); keys.stick(1); keys.tap('light'); yield from line(c, me, g, 0, wait=7); a = come(c, 184, 144, 11); b = come(c, -8, 44, 17); yield from me.settle(5); yield from me.stand(3)
        keys.tap('light'); yield from line(c, me, a, 1); keys.stick(-1); keys.tap('light'); yield from line(c, me, b, 2)
    def second():                                    # through three in one line, there and back
        F = [come(c, 176 + 28 * i, 74 + 27 * i, 13, Y + (2, -4, 1)[i]) for i in range(3)]; keys.say('three on one line: through them, and back'); yield from me.stand(12); keys.stick(1); keys.tap('light'); yield from through(c, me, F, 154, False, 7); yield from me.play(Key(B['ready'].but(view='down'), 4)); keys.stick(-1); keys.tap('light')
        yield from through(c, me, F, 38, True, 4); yield from me.play(Key(B['ready'], 4))
    def third():                                     # opens in the air, then from side to side
        g = ahead_(c, me, 52, 9); h = come(c, 200, 140, 24, Y + 2); keys.say('a hand under it, then a line in the air'); yield from me.stand(9); g.way = None; g.dir = 'left'; keys.stick(1); keys.tap('light'); yield from line(c, me, g, 4, die=False, wait=5); keys.tap('light')
        yield from me.play(Key(P['leap'], 5, 4, 'out', lift=20)); g.tok = object(); g.grip = True; g.turn = 200; yield from line(c, me, g, 0, wait=1, lift=max(12, g.lift - 8), v=(8, 2.4), hold=4); keys.tap('light'); me.blown = 1.2; h.way = None; x = h.x - 26 - me.x
        yield from me.play(Key(B['drop'], 3, x, 'line', 'F', lift=3)); struck(c, me, h, 3, 2, 14, True, 2, 2); fill(c, me); c.dust(me.x, Y, 6, 1); yield from me.play(Key(B['drop'].but(feet=((-6, 0), (17, -3))), 5, 1, lift=0)); b = come(c, -8, 42, 12, Y + 2); d = come(c, 188, 142, 21, Y + 2)
        yield from me.play(Key(B['ready'], 4)); keys.stick(-1); keys.tap('light'); yield from line(c, me, b, 2, wait=3); keys.stick(1); keys.tap('light'); yield from line(c, me, d, 1, wait=3)
    def shout():
        x = 88 if level > 1 else 62; keys.stick(1 if x > me.x else -1); yield from me.dash(x - me.x, 6); keys.stick(); me.dir = 'right'; o = 44 if level < 3 else 56; r = [ahead_(c, me, o, 17)]; l = [ahead_(c, me, -o, 17)] if level > 1 else []; r += [ahead_(c, me, 62, 19, Y - 5)] if level == 2 else []
        u = [come(c, 190, me.x + 2, 22, Y - 42)] if level > 2 else []; w = [come(c, -14, me.x - 2, 22, Y + 27)] if level > 2 else []; keys.press('light'); keys.say(('held: the shout, the ground bites before him', 'held: the shout, before him and behind him', 'held: the shout, the ground bites all round')[level - 1]); yield from breath(c, me, 6); yield from roar_(c, me, r, l, u, w, 6); keys.let('light')
    def go():
        yield from (first, second, third)[level - 1](); keys.stick(); keys.say('it leaks: at none left he is slow and plain'); f = 1 if me.x < 88 else -1; e = ahead_(c, me, 50 * f, 24); yield from spent(c, me, 17); keys.stick(f); keys.tap('light'); yield from plain(c, me, e, 10); keys.say('a kill, and he is full at once'); yield from me.play(Key(B['ready'], 6))
        yield from shout(); fill(c, me); yield from home(c, me, a0)
    return film(c, go(), tail=9)
def b_heavy(level):
    Y = 84; c = Stage(); me = Caller(c, 42, Y, level, 1.0); me.home = me.stones = 'back'; a0 = me.x
    def first():
        g = come(c, 160, 102, 18); keys.say('a pebble off the finger, a dent, nothing...'); yield from me.stand(12); keys.stick(1); keys.tap('heavy'); yield from flick_(c, me, 92, [g], 27, look=g); yield from me.settle(5); keys.say('...late, and huge'); yield from me.stand(26)
        b = come(c, 186, 118, 34); keys.press('heavy'); keys.say('held: a piece of the field over his head'); yield from land(c, me, b, 24); keys.let('heavy')
    def second():
        g, h = come(c, 160, 96, 18), come(c, 200, 142, 24); keys.say('two pebbles, they go off one by one'); yield from me.stand(12); keys.stick(1); keys.tap('heavy'); yield from flick_(c, me, 87, [g], 25, look=g, hold=5); keys.tap('heavy'); yield from flick_(c, me, 132, [h], 24, hold=5, look=h); yield from me.settle(5); yield from me.stand(20)
        b = come(c, 188, 120, 36, big=True); keys.press('heavy'); keys.say('held: a piece of the field, a house on it'); yield from land(c, me, b, 24); keys.let('heavy')
    def third():                                     # opens with the land over his head, the pebble is in it
        F = [come(c, 196, 124, 34), come(c, 166, 95, 36, Y - 7), come(c, 226, 153, 36, Y + 5)]; keys.stick(1); keys.press('heavy'); keys.say('held: the field, a pebble pressed into it'); yield from me.stand(3); yield from land(c, me, F[0], 22, F[1:], late=True); keys.let('heavy'); yield from me.settle(5); g = come(c, 188, 102, 20); h = come(c, 214, 146, 26)
        yield from me.stand(12); keys.tap('heavy'); keys.say('tapped: one now, one for later'); yield from flick_(c, me, 95, [g], 20, look=g, hold=5); keys.tap('heavy'); yield from flick_(c, me, 138, [h], 22, look=h, hold=5); yield from me.settle(5); yield from me.stand(16)
    def go(): yield from (first, second, third)[level - 1](); keys.stick(); yield from home(c, me, a0)
    return film(c, go(), tail=34 if level == 3 else 17)
def b_big(level):
    c = Stage(); me = Caller(c, 48, 84, level, 1.0); me.home = me.stones = 'back'; g = come(c, 140, 92, 20, big=True)
    def go():
        keys.say('the shout staggers it'); yield from me.stand(10); keys.press('light'); yield from breath(c, me, 5); yield from roar_(c, me, [g], [], wait=4, die=False, cost=.4); keys.let('light'); yield from me.settle(4)
        keys.stick(1); keys.tap('light'); keys.say('stunned, he is on it'); yield from line(c, me, g, 1, die=False); yield from me.play(Key(B['ready'], 4)); keys.stick(-1); yield from me.dash(44 - me.x); me.dir = 'right'; keys.stick(1); g.way = (116, 84); g.speed = .5; keys.press('heavy'); keys.say('held: the piece of land breaks it'); yield from land(c, me, g, 24); keys.let('heavy'); yield from home(c, me, 48)
    return film(c, go())
def b_fight(level):
    Y = 62; c = Stage(); me = Caller(c, 46, Y, level, 1.0); me.home = me.stones = 'back'; me.leak = .003; g = come(c, 130, 96, 10, Y + 2); h = come(c, 190, 138, 18, Y + 2)
    def go():
        keys.say('a pebble first, for later'); yield from me.stand(7); keys.stick(1); keys.tap('heavy'); F = []; yield from flick_(c, me, 118, F, 72, hold=5); keys.tap('light'); keys.say('fist, elbow, knee: he is a line'); yield from line(c, me, g, 0, wait=3); yield from line(c, me, h, 1, wait=3); l = come(c, -8, 50, 14, Y + 2); yield from me.play(Key(B['ready'], 5)); keys.stick(-1); keys.tap('light'); yield from line(c, me, l, 3, die=False, wait=4, v=(1.3, 5.6))
        F.append(come(c, 200, 122, 34, Y + 2, big=True)); keys.tap('light'); keys.say('up after it'); yield from me.play(Key(P['leap'], 5, 5, 'out', lift=20)); l.tok = object(); l.grip = True; l.turn = 200; yield from line(c, me, l, 0, wait=1, lift=max(14, l.lift - 8), v=(4, 1.5)); l.grip = None; yield from me.play(Key(B['load'].but(feet=((-9, 0), (7, 0))), 4, 2, 'into', lift=0)); c.dust(me.x, Y, 5, 1); me.dir = 'right'; keys.stick(1); yield from me.settle(5); keys.say('now the pebble goes off'); yield from me.stand(14)
        yield from me.settle(3); keys.say('it leaks: at none left he is slow and plain'); e = ahead_(c, me, 48, 20); yield from spent(c, me, 12); keys.tap('light'); yield from plain(c, me, e, 8); keys.say('full again: the shout on all four sides'); yield from me.play(Key(B['ready'], 4)); yield from me.dash(88 - me.x, 6)
        r, w, u, d = ahead_(c, me, 56, 16), ahead_(c, me, -56, 16), come(c, 190, me.x + 2, 19, Y - 42), come(c, -14, me.x - 2, 19, Y + 27); keys.press('light'); yield from breath(c, me, 6); yield from roar_(c, me, [r], [w], [u], [d], 4); keys.let('light'); fill(c, me); yield from home(c, me, 46)
    return film(c, go(), cap=230)
