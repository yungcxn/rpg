# morph_crew.py: his dead crew in the change and at the gate (page pirate-morph): "Dressed", two dead sailors and a third hand put the
# coat, the pistol and the hat on him; "They Stand Aside", a hedge of dead arms that throws the man back and opens for his boots.
# the coat is the picked one from behind (man.py body 'up'), pistol and hat the picked px too: dressed, nothing jumps
from morph_kit import *
import man as puppet, tricorn as T
from swap import loosehat, tumble
F_ = T.F_; BEAT = 150; wait, line, joint = moves.wait, puppet.line, puppet.joint
@functools.lru_cache(maxsize=None)
def sprites():                                      # the game's own frames of him, all facings: {(move, facing, i): Cell}, feet on 0
    im = Image.open(f'{ROOT}/assets/pirate/tricorn_2.png').convert('RGBA'); let = {v: k for k, v in stage.RGB.items() if k != '.'}; rows_, out = [], {}
    for l in open(f'{ROOT}/assets/pirate/tricorn_2.txt'):
        m, f, i = l.split()[:3]
        if (m, f) not in rows_: rows_.append((m, f))
        if m in ('idle', 'walk'): c = im.crop((int(i) * 64, rows_.index((m, f)) * 64, int(i) * 64 + 64, rows_.index((m, f)) * 64 + 64)); out[m, f, int(i)] = Cell({(x - 32, y - 56): let[c.getpixel((x, y))[:3]] for x in range(64) for y in range(64) if c.getpixel((x, y))[3]}, True)
    return out
# ---- dead hands
def seg(px, a, b, c):
    n = max(1, round(math.hypot(b[0] - a[0], b[1] - a[1]) * 2)); [px.__setitem__((round(lerp(a[0], b[0], i / n)), round(lerp(a[1], b[1], i / n))), c) for i in range(n + 1)]
def claw(at, ang, curl=0.0, side=1, flat=0.0):      # three long bone fingers, dark between them, and a thumb; curl 1 a fist, flat 1 laid straight beside each other
    a = math.radians(ang); u = (math.cos(a), math.sin(a)); v = (-u[1] * side, u[0] * side); px = {}; P_ = lambda i, j: (at[0] + u[0] * i + v[0] * j, at[1] + u[1] * i + v[1] * j); w = 1 - flat
    for i in (0, .5, 1, 1.5, 2): seg(px, P_(i, -1.6 - .4 * (i > .6)), P_(i, 1.6 + .4 * (i > .6)), 'W')
    for j, l in ((-2, 3.4 + flat), (0, 4.6 + flat * 1.4), (2, 3.6 + flat)):
        l *= 1 - .62 * curl; b = a + j * .13 * w * side + side * .5 * curl; k = P_(2, j); m = k[0] + math.cos(b) * l * .55, k[1] + math.sin(b) * l * .55; b2 = b + side * (.9 * curl + .28 * w); seg(px, k, m, 'W')
        seg(px, m, (m[0] + math.cos(b2) * l * .5, m[1] + math.sin(b2) * l * .5), 'W' if j < 2 else 'y')
    if curl > .55: seg(px, P_(2, -2), P_(2, 2), 'y')
    b = a + side * math.radians(lerp(60, 85, curl)) * (1 - .55 * flat); t = P_(.4, 2); seg(px, t, (t[0] + math.cos(b) * 2.6, t[1] + math.sin(b) * 2.6), 'y'); return px
def bones(root, e, w, ang, curl, side, kind, flat=0.0):      # an arm out of the turf: rag or sleeve to the elbow, bare below, the hand
    lo, hi = {}, {}; line(hi, e, w, 2.4, 'Wy'); d = math.hypot(w[0] - e[0], w[1] - e[1]) or 1
    if kind == 0: line(lo, root, e, 2.6, 'Wy'); k = .55; line(lo, root, (lerp(root[0], e[0], k), lerp(root[1], e[1], k)), 4, 'wwk')
    else:
        line(lo, root, e, 4.4, ('nkk', 'wwk')[kind - 1]); q = min(.45, 4 / d); m = (lerp(e[0], w[0], q), lerp(e[1], w[1], q)); line(lo, e, m, 4, ('nkk', 'wwk')[kind - 1]); n = min(.62, 5.5 / d)
        line(lo, m, (lerp(e[0], w[0], n), lerp(e[1], w[1], n)), 4.6, 'ss')
    px = ink(hi) if kind == 0 else {}; px.update(ink(lo)) if kind == 0 else (px.update(ink(hi)), px.update(ink(lo))); px.update(ink(claw(w, ang, curl, side, flat))); return px
class Limb(Act):
    """a dead arm that grows out of the turf at x, y. want: wrist x, y, the hand's angle, curl, flat, which way the elbow goes; it follows as a spring; up 0..1 how far out"""
    def __init__(s, c, x, y, kind=0, side=1, want=(0, -18, -90, 0, 0, 1), up=1.0, z=0, rate=.3, damp=.6):
        super().__init__(c, {}, x, y, 'right'); s.kind, s.side, s.z, s.up, s.rate, s.damp = kind, side, z, up, rate, damp; s.holds = None; s.seed = random.random() * 9; s.sway = 0; s.shiver = 0; s.grope = 0; s.bone = 10.5; s.to(*want, snap=True)
        c.acts.append(s)
    def to(s, *q, snap=False):
        s.want = list(q)
        if snap: s.at, s.v = list(q), [0.0] * 6
    def tick(s):
        for i in range(6): s.v[i] = (s.v[i] + (s.want[i] - s.at[i]) * s.rate) * s.damp; s.at[i] += s.v[i]
    def wrist(s): w = reach((0, 0), (s.at[0], s.at[1]), 21); t = math.tau * s.c.t / BEAT; return w[0] + s.sway * math.sin(t * 4 + s.seed) + s.shiver * (s.c.t % 2), w[1] + s.sway * .6 * math.sin(t * 3 + s.seed * 2)
    def draw(s, sc):
        if s.hidden or s.up <= 0: return
        w = s.wrist(); e = joint((0, 0), w, s.bone, s.bone, s.at[5]); px = bones((0, 1), e, w, s.at[2], max(0, min(1, s.at[3] + s.grope * (.5 + .5 * math.sin(math.tau * s.c.t / BEAT * 6 + s.seed * 3)))), s.side, s.kind, max(0, min(1, s.at[4])))
        d = round((1 - s.up) * 24)
        if s.holds: px = {**s.holds(w), **px} if s.at[3] > .4 else {**px, **s.holds(w)}
        px = {(x, y + d): v for (x, y), v in px.items() if y + d <= 1 or s.up == 1}; hole = {(a, b): 'k' if (a / 4.6) ** 2 + (b / 1.8) ** 2 < .7 else 'w' for a in range(-5, 6) for b in range(-2, 3) if (a / 4.6) ** 2 + (b / 1.8) ** 2 < 1.15}
        sc.flat(Cell(hole, True), s.x, s.y + 1); sc.put(Cell(px, True), s.x, s.y, shadow=False, z=s.z)
def pit(c, x, y, r=9):                              # where one climbs out: the turf torn open, a black hole with a ragged lip; .k its width 0..1
    s = type('Pit', (), dict(k=0.0, x=x))()
    def d(sc, t):
        if s.k < .08: return
        px = {}
        for a in range(-r - 4, r + 5):
            for b in range(-5, 6):
                q = math.hypot(a / (r * s.k + .1), b / (3.3 * s.k + .1)) + (soft(a + round(x), b * 2, 3) - .5) * .45
                if q < 1.2: px[a, b] = 'k' if q < .62 else 'w' if b < 0 or q < .85 else 'u'
        sc.flat(Cell(px, True), x, y)
    c.each.append(d); return s
# ---- the two who dress him
class Mate(T.Dead):
    """a sailor of the flag (level 2) with empty hands, or what he hands over: .carry fn(hand) -> px"""
    def __init__(s, c, x, y, kind, f): super().__init__(c, x, y, kind, f, 2); s.carry = None; s.hail = False; s.rest = T.P(near=(6, -6), feet=F_(4, -4), lean=.04); s.p = s.rest; s.up = 0; s.hidden = True; s.trail = []; s.reach_ = 0
    def held_px(s, at, z): return s.carry(at) if s.carry else {}
    def cell(s):                                     # hail: the flat bone hand at the brow
        q = super().cell()
        if s.hail: d = round((1 - s.up) * 26); q.px.update({(x * s.f, y + d): v for (x, y), v in ink(claw((12, -13), -128, 0, -1, 1)).items() if y + d <= 0})
        return q
SALUTE = T.P(near=(3, -4), far=(10, -11), feet=F_(3, -3), lean=-.05)
@functools.lru_cache(maxsize=None)
def coat_():                                        # his coat from behind, spread, without him: px round the middle of its collar
    B = {k: v for k, v in puppet.body('up', 2, Pose()).items() if -13 <= k[1] <= -1}; legs = {k for k in B if k[1] >= -1}
    return {(x, y + 12): ('w' if v in 'no' else v) for (x, y), v in B.items() if (x, y) not in legs}
def coat(wx=1.0, hy=1.0, wave=0.0, t=0, turn=0):    # flying: broader, longer, its hem in a wave
    P_ = coat_(); out = {}
    for x in range(-round(16 * wx), round(16 * wx) + 1):
        for y in range(-1, round(13 * hy) + 1):
            v = P_.get((round(x / wx), round(y / hy)))
            if v: out[x, y + round(wave * math.sin(x * .32 + t * .9) * y / 9)] = v
    out = puppet.tidy(out)
    return rot(Cell(out), turn).px if turn else out
@functools.lru_cache(maxsize=None)
def gun1(): return {k: v for k, v in ink(puppet.piece(picked(2, 'right')['gun1'])).items()}
class Worn(Both):
    """the man, the pirate, and the two between: whose 'coat' (the pirate's body, the man's head), 'hat' (the man's body, the pirate's head)"""
    mid = None; hands = True
    def headless(s, p):
        P_ = picked(2, 'right'); was = {n: P_.pop(n) for n in puppet.HEADED if n in P_}; ph, puppet.put_head = puppet.put_head, lambda *a: None
        try: return puppet.cell('right', 2, None, p).px
        finally: P_.update(was); puppet.put_head = ph
    def cell(s):
        if s.mid is None: return super().cell()
        if s.mid == 'coat':
            p = s.live(); px = s.headless(p); k = p.lean; dx, dy = round(p.head[0] + 12 * k) - 1, round(p.head[1] + p.sink) + BREATH[p.i % 8] + 1
            px = dict(px); px.update({(x + dx, y + dy): v for (x, y), v in men()['idle', 'right', 0].px.items() if y <= -15 or y == -14 and x >= -3 or y in (-13, -12) and x >= -2})
        else:
            m = men()[(*s.man[:1], 'right', s.man[1])].px; p = Pose(guns=0); P_ = picked(2, 'right'); own = {}; [own.update(puppet.piece(P_[n])) for n in ('face', 'hair')]; own = ink(own); puppet.put_head(own, 'right', 2, s.hat, p); dx, dy = s.off_
            px = {(x, y): v for (x, y), v in m.items() if y >= -13 + dy}; px.update({(x + 1 + dx, y - 1 + dy): v for (x, y), v in own.items()}); px = puppet.tidy(px)
        for g in s.over: px.update(g(s))
        return Cell(px, True)
    off_ = (0, 0)
def turf(c, x, y, r, n):                            # clods and grass, low, soon down
    for i in range(n): a = i * math.tau / n + random.uniform(-.2, .2); c.bit(x + math.cos(a) * r * .6, y + math.sin(a) * r * .25, 1, math.cos(a) * r * .07, math.sin(a) * r * .03, random.uniform(1.1, 2.2), .26, 20, 'uuuw' if i % 2 else 'lggg', shape='chip' if i % 2 else 'leaf', rest=5, glow=False)
def risen(c, m, p, n, top=1.0):
    m.hidden = False; m.calm = False; m.hail = False; kneel = T.P(sink=3, lean=.3, near=(9, -10), far=(8, -3), feet=F_(5, -5)); turf(c, m.x, m.y + 1, 12, 8)
    for i in range(n): k = (i + 1) / n; p.k = min(1, k * 2.5); m.up = top * (1 - (1 - k) ** 1.7) + .06 * math.sin(k * 3.1); m.p = kneel.mix(m.rest, ease(k * 1.3 - .3)); yield
    m.up = top; m.p = m.rest
def sunk(c, m, p, n):
    u = m.up; q = m.p; m.hail = False
    for i in range(n): k = (i + 1) / n; m.up = u * (1 - k ** 1.8); m.hidden = m.up < .1; m.p = q.mix(T.P(near=(5, -14), far=(6, -13), feet=F_(3, -3), sink=1), min(1, k * 2)); p.k = 1 if k < .7 else 1 - (k - .7) / .3; yield
    m.hidden = True
    for i in range(4): p.k = .3 - i * .1; yield
    p.k = 0
def _whole(level):
    c = Stage(128, 84, seed=5); me = Worn(c, 64, 62, 'tricorn', 2); X, Y = 64, 62; IN0 = 9
    L, R = Mate(c, X - 24, Y - 3, 0, 1), Mate(c, X + 30, Y - 4, 1, -1); c.me = me; pl, pr, ph = pit(c, L.x, L.y), pit(c, R.x, R.y), pit(c, X + 15, Y + 6, 6); pb, pc = pit(c, X + 21, Y - 3), pit(c, X - 21, Y - 3)
    H = Limb(c, X + 15, Y + 6, 1, 1, (0, -11, -90, 0, 0, 1), up=0, z=2); H.bone = 6.5; cape = []              # cape: [(px, x, y)] the coat on its way, over him
    hatpx, mid = loosehat('tricorn', 'right'); loose = []
    def flying(sc, t):
        for px, x, y, z in cape + loose: sc.put(Cell(px, True), X + x, Y, lift=-y, shadow=False, z=z)
    c.each.append(flying)
    def left():                                      # the coat
        yield from wait(IN0 + 1); yield from risen(c, L, pl, 8)
        P_ = T.P
        def way(i, n, a, b, wx, hy, turn, wave, z=1): return (coat(lerp(wx[0], wx[1], i / n), lerp(hy[0], hy[1], i / n), wave, c.t, lerp(*turn, i / n)), lerp(a[0], b[0], i / n), lerp(a[1], b[1], i / n), z)
        for i in range(3): cape[:] = [way(i, 2, (-22, -12), (-27, -20), (.45, .7), (.9, 1), (0, -25), 1, -4)]; L.p = L.rest.mix(P_(sink=2, lean=-.2, near=(-5, -14), far=(-2, -13), feet=F_(4, -6)), (i + 1) / 3); yield
        for i in range(3): cape[:] = [way(i + 1, 3, (-27, -20), (-3, -24), (.8, 1.15), (1.1, 1.3), (-25, 8), 2, 1)]; L.p = P_(sink=0, lean=.2, near=(10, -16), far=(9, -15), feet=F_(8, -6)); yield
        cape[:] = [(coat(1.1, 1.1, 0, c.t), -1, -11, 1)]; me.man = None; me.mid = 'coat'; me.guns = 0; me.calm = False; me.p = Pose(sink=3, lean=.12, feet=F_(5, -5)); turf(c, X, Y, 14, 9); c.jolt = 3; L.x = X - 20; pl.k = 1
        L.p = P_(sink=2, lean=.32, near=(12, -11), far=(11, -10), feet=F_(9, -6)); yield; yield
        cape[:] = [(coat(.85, 1, 0, c.t), -2, -11, 1)]; yield
        cape[:] = []; me.p = Pose(sink=2, lean=.08, tail=6); yield; me.p = Pose(sink=1, tail=3); yield
        for i in range(5): L.x = X - (21, 23, 25, 26, 27)[i]; L.p = L.p.mix(L.rest, .45); me.p = me.p.mix(Pose(), .4) if i < 2 else me.p; yield
    def startled():                                  # he hears it: a hop, a look to the left, to the right
        yield from wait(IN0 + 3)
        for h, d in ((2, 'right'), (3, 'left'), (1, 'left'), (0, 'left'), (0, 'left'), (0, 'left'), (0, 'right')): me.lift = h; me.dir = d; yield
    def right():                                     # the pistol
        yield from wait(IN0 + 2); yield from risen(c, R, pr, 9); P_ = T.P
        g = {(-x + 6, y + 8): v for (x, y), v in gun1().items()}; R.carry = lambda at: {(x + at[0], y + at[1]): v for (x, y), v in g.items()}
        yield from wait(6)
        for i in range(3): R.p = R.rest.mix(P_(sink=2, lean=-.25, near=(-3, -9), feet=F_(3, -7)), (i + 1) / 3); R.x = X + 30 - (0, 2, 5)[i]; yield
        R.x = X + 20; R.p = P_(sink=2, lean=.4, near=(13, -8), feet=F_(10, -8)); R.carry = None; me.guns = None; me.calm = False
        for i in range(4): me.p = Pose(sink=2, lean=-.3 + i * .05, head=(1, 1), feet=F_(4, -5), tail=2); me.x = X - (2, 2, 1, 1)[i]; yield
        for i in range(4): me.p = me.p.mix(Pose(), .5); me.x = X; R.p = R.p.mix(R.rest, .4); R.x = X + (23, 26, 29, 30)[i]; yield
    def hat():
        yield from wait(IN0 + 20); turf(c, H.x, H.y, 7, 5); H.holds = lambda w: {(x + round(w[0]), y + round(w[1]) - 9): v for (x, y), v in hatpx.items()}
        for i in range(6): k = (i + 1) / 6; H.up = 1 - (1 - k) ** 2; ph.k = min(1, k * 2) * .8; yield
        for i in range(2): me.p = Pose(sink=2, lean=.2 + .1 * i, near=(10, -9 - i), feet=F_(5, -4)); yield
        H.holds = None; H.to(0, -11, -90, 0, 0, 1)
        def held(x, y, roll=0, z=2): loose[:] = [(tumble(hatpx, 0, roll) if roll else hatpx, x, y, z)]
        held(10, -13, 20); me.p = Pose(sink=2, lean=.22, near=(11, -11), feet=F_(5, -4)); yield
        held(5, -14, 12); me.p = Pose(sink=2, lean=.2, near=(9, -13), far=(10, -13), head=(0, 2), feet=F_(5, -4)); yield
        me.mid = None; me.hat = None
        for i in range(2): held(4, -14, 0); me.p = Pose(sink=2, lean=.2, near=(9, -13), far=(10, -13), head=(0, 3), feet=F_(5, -4)); yield
        loose[:] = []; me.hat = 'tricorn'
        for q in (Pose(sink=2, lean=.12, near=(7, -14), head=(0, 1)), Pose(sink=0, lean=-.08, near=(8, -17), hat=(0, -1)), Pose(sink=0, near=(4, -10))): me.p = q; yield
        me.p = Pose(); me.calm = True
    def after_():                                    # they salute, sink
        yield from wait(IN0 + 36)
        for m in (L, R): m.p = m.rest
        for i in range(3): [setattr(m, 'p', m.rest.mix(T.P(near=(10, -9), feet=F_(3, -3), lean=.05), (i + 1) / 3)) for m in (L, R)]; yield
        for m in (L, R): m.p = T.P(near=(3, -8), far=(5, -5), feet=F_(3, -3), lean=.16); c.burst('bone', m.x + 4 * m.f, m.y + 1, 9, 4, 1.3, lift=1, life=9)      # a fist to the ribs and a bowed head, never raised hands round him
        H.to(0, -8, -90, .9, 0, 1); yield from wait(7)
        c.go(sunk(c, L, pl, 7)); c.go(sunk(c, R, pr, 7)); yield from wait(2)
        for i in range(6): H.up = 1 - ((i + 1) / 6) ** 2; ph.k = .8 * (1 - (i / 6) ** 3); yield
        H.up = 0; ph.k = 0
    def back():
        P_ = T.P; yield from wait(IN0 + 56); me.calm = False
        L.x = X - 21; c.go(risen(c, L, pc, 5, .62)); R.x = X + 21; R.y = Y - 3; c.go(risen(c, R, pb, 5, .62))
        for i in range(5): me.p = Pose().mix(Pose(near=(-9, -12), far=(10, -12), lean=-.04), ease((i + 1) / 3)); yield
        for m in (L, R): m.p = P_(near=(12, -12), far=(11, -11), lean=.35, feet=F_(4, -4))
        yield; yield
        me.guns = 0; g = {(-x + 6, y + 8): v for (x, y), v in gun1().items()}; R.carry = lambda at: {(x + at[0], y + at[1]): v for (x, y), v in g.items()}; R.p = P_(near=(4, -14), lean=-.2, feet=F_(4, -4))
        me.p = Pose(near=(-9, -12), far=(10, -12), lean=.12); yield
        cape[:] = [(coat(1.05, 1.05, 0, c.t), -1, -12, 1)]; me.man = ('idle', 0); me.mid = 'hat'; yield; yield
        L.p = P_(near=(4, -14), far=(3, -13), lean=-.2, feet=F_(4, -4)); c.go(sunk(c, R, pb, 7))
        for q in ((1.1, 1.2, -9, -17, -12), (.9, 1.2, -17, -17, -30), (.6, 1.1, -22, -10, -20)): cape[:] = [(coat(q[0], q[1], 2, c.t, q[4]), q[2], q[3], -4 if q[2] < -20 else 1)]; yield
        c.go(sunk(c, L, pc, 7)); turf(c, H.x, H.y, 7, 4)
        def down():
            for i in range(6): cape[:] = [({(x, y): v for (x, y), v in coat(.5, 1, 1, c.t).items() if y - 10 + i * i * .6 <= -4}, -21, -10 + i * i * .6, -4)]; yield
            cape[:] = []
        c.go(down()); H.holds = None; H.to(0, -8, -90, 0, 0, 1, snap=True)
        def up_():
            for i in range(5): H.up = 1 - (1 - (i + 1) / 5) ** 2; ph.k = .8 * min(1, (i + 1) / 3); yield
        c.go(up_())
        for i, m in enumerate((('carry', 0), ('carry', 1))): me.man = m; me.off_ = (0, i); yield
        me.mid = None; me.hat = 'tricorn'
        for x, y, r in ((3, -17, 8), (5, -14, 20), (9, -14, 30)): loose[:] = [(tumble(hatpx, 0, r), x, y, 2)]; me.man = ('carry', 0); yield
        me.man = ('throw', 1)
        for x, y, r in ((12, -13, 20), (14, -10, 8)): loose[:] = [(tumble(hatpx, 0, r), x, y, 2)]; yield
        loose[:] = []; H.holds = lambda w: {(x + round(w[0]), y + round(w[1]) - 6): v for (x, y), v in hatpx.items()}; H.v[1] = 3; me.man = ('idle', 0); yield; yield
        H.to(0, -8, -90, .9, 0, 1)
        for i in range(7): H.up = 1 - ((i + 1) / 7) ** 2; ph.k = .8 * (1 - (i / 7) ** 3); me.x = X + ((0, 1, -1, 1, -1, 0, 0)[i]); yield
        H.up = 0; ph.k = 0; me.x = X
    return c.film(left(), startled(), right(), hat(), after_(), back(), n=100)
# ---- the hedge of arms
class Goer(Both):
    """seen from behind: the man's or the pirate's own frames"""
    pic = None
    def cell(s): return s.pic
    def walk(s, him, y1, v):
        n = 0
        while s.y - y1 > v: s.y -= v; n += 1; s.pic = sprites()['walk', 'up', int(n / 2.5) % 8] if him else men()['move', 'up', int(n * v / 2.6) % 6]; yield
        s.y = y1; s.pic = sprites()['idle', 'up', 0] if him else men()['idle', 'up', 0]
@functools.lru_cache(maxsize=None)
def bush():                                         # the land's own dark bush
    return Image.open(f'{ROOT}/assets/land.png').convert('RGBA').crop((49, 166, 105, 208))
def thicket(g):                                     # the two masses: bush before bush, their shade on the lawn to the right and below
    p = g.load(); B = bush(); spots = [(x + (r % 2) * 9 - 6 * (abs(x) > 99), y) for r, y in enumerate((-32, -16, 0, 16, 27)) for x in (-49, -11, 111, 149)]; m = Image.new('L', g.size, 0); [m.paste(255, (x, y), B.getchannel('A')) for x, y in spots]
    q = m.load()
    for x in range(g.width):
        for y in range(g.height):
            if any(0 <= x - i and 0 <= y - i // 2 and q[x - i, y - i // 2] for i in range(1, 9)): p[x, y] = stage.RGB['g']
    [g.paste(B, s, B) for s in spots]
ROOTS = ((-1, 54, 1, 8, 19, 1, -65), (6, 56, 0, 13, 15, -1, -100), (15, 58, 2, 11, 17, 1, -75), (2, 61, 1, 18, 9, -1, -45), (10, 63, 0, 14, 11, 1, -110), (16, 65, 1, 14, 6, -1, -35))      # from the thicket's edge inward, row, sleeve, where the wrist hangs, the elbow, the hand
def _aside(level):
    cuts = []
    c = Stage(176, 100, seed=5); thicket(c.sc.ground); me = Goer(c, 88, 90, 'tricorn', 2); arms_ = []; M = men()
    for g in (1, -1):
        for i, (dx, y, kind, wx, wy, b, _) in enumerate(ROOTS): a = Limb(c, 88 - g * (28 - dx), y + (g < 0), (kind + (g < 0)) % 3, g); a.g, a.i = g, i; arms_.append(a)
    def shut(a, snap=False): _, _, _, wx, wy, b, h = ROOTS[a.i]; a.to(a.g * wx, -wy - 2 * (a.g < 0), h if a.g > 0 else -180 - h, .12, 0, b * a.g, snap=snap); a.grope = .3; a.sway = 1.6; a.shiver = 0; a.z = 0; a.rate, a.damp = .3, .6
    def aim(a, x, h, ang, curl): a.to(x - a.x, me.y - a.y - h, ang, curl, 0, -a.g)
    [shut(a, True) for a in arms_]; by = {(a.g, a.i): a for a in arms_}
    grab = by[1, 5], by[-1, 5], by[-1, 2]
    def play():
        me.man = None; me.pic = M['idle', 'up', 0]; yield from wait(6); yield from me.walk(False, 73, 1.3)
        for a in arms_: a.sway = .5; a.to(a.want[0] - a.g * 7, a.want[1] - 5, a.want[2], 0, 0, a.want[5]); a.rate, a.damp, a.grope = .35, .6, 0
        yield from wait(4)
        for a in arms_: a.rate, a.damp = .6, .62; a.z = 0; a.to(a.g * 18, -8 if a.i % 2 else -14, 30 if a.g > 0 else 150, .3, 0, ROOTS[a.i][5] * a.g)
        for a, (x, h, ang) in zip(grab, ((80, 8, 20), (96, 8, 160), (90, 20, 150))): a.z = 24; aim(a, x, h, ang, .2)
        yield from wait(2); me.pic = M['hurt', 'up', 0]; [setattr(a, 'at', a.want[:]) for a in grab]; [a.want.__setitem__(3, 1) for a in grab]; 
        for i in range(5): me.x = 88 + (1, -1)[i % 2] * 1.4; me.lift = min(5, i * 1.6); [aim(a, x + me.x - 88, h + me.lift, ang, .9) for a, (x, h, ang) in zip(grab, ((80, 8, 20), (96, 8, 160), (90, 20, 150)))]; yield
        me.x = 88; [(a.to(a.g * (3 - a.i % 3), -19, -75 if a.g > 0 else -105, 0, 0, a.g), setattr(a, 'z', 0)) for a in grab]; y0 = me.y
        for i in range(9): k = (i + 1) / 9; me.y = lerp(y0, 93, k); me.lift = 5 + 12 * math.sin(k * math.pi * .9) - 5 * k; yield
        me.lift = 0; turf(c, me.x, me.y, 13, 9); c.jolt = 3; [shut(a) for a in arms_]
        for q in (M['lift', 'up', 0],) * 6 + (M['hurt', 'up', 0],) * 2: me.pic = q; yield
        me.pic = M['idle', 'up', 0]; yield from wait(3)
        cuts.append(c.t); c.bits.clear(); me.pic = sprites()['idle', 'up', 0]; me.y = 92; [shut(a, True) for a in arms_]; yield from wait(2); yield from me.walk(True, 74, 1.3)       # the cut
        for a in arms_: a.sway = .5; a.to(a.want[0] - a.g * 7, a.want[1] - 5, a.want[2], 0, 0, a.want[5]); a.rate, a.damp, a.grope = .35, .6, 0
        yield from wait(4); feel = by[1, 5], by[-1, 5]
        for a in arms_: a.rate, a.damp = .6, .62; a.to(a.g * 14, -14 if a.i % 2 else -17, 20 if a.g > 0 else 160, .3, 0, ROOTS[a.i][5] * a.g)
        for a, x in zip(feel, (75, 101)): a.z = 24; aim(a, x, 0, 10 if a.g > 0 else 170, .2); a.want[5] = a.g; a.damp = .48
        yield from wait(3)
        for i in range(9): [aim(a, x + (0, 1, 2, 2, 1, 1, 0, 1, 1)[i] * a.g, (0, 0, 1, 1, 0, 0, 0, 1, 0)[i], 10 if a.g > 0 else 170, (.8, .8, .2, .2, .9, .9, .2, .9, .9)[i]) or a.want.__setitem__(5, a.g) for a, x in zip(feel, (75, 101))]; yield
        for a in arms_: a.sway = 0; a.rate, a.damp = .6, .6; a.to(a.g * (4 + a.i % 3), -(15, 17, 13, 16, 14, 12)[a.i], 75 if a.g > 0 else 105, .35, 0, -a.g); a.shiver = 1      # wrists drop, hands hang: a bow, never rows of straight arms
        for i in range(7):
            if i == 5: [setattr(a, 'shiver', 0) for a in arms_]
            if i > 2: [setattr(a, 'z', 0) for a in arms_]
            yield
        c.go(salutes()); yield from wait(9)
        for n in range(3): [(a.to(-a.g * (19, 17, 20, 18, 20, 19)[a.i], -(8, 5, 4, 6, 2, 1)[a.i], 175 if a.g > 0 else 5, .3, 0, a.g), setattr(a, 'rate', .16), setattr(a, 'damp', .74)) for a in arms_ if (2, 1, 0, 1, 1, 0)[a.i] == n]; yield from wait(2)
        c.go(closes()); yield from me.walk(True, 40, 1.35)
    def closes():                                    # behind him they grow together again; one still salutes, his neighbour pulls him down
        yield from wait(15); late, pal = by[-1, 0], by[-1, 2]
        for n in range(3): [shut(a) for a in arms_ if (0, 1, 2, 1, 1, 2)[a.i] == n and a not in (late, pal)]; yield from wait(3)
        late.to(3, -18, -100, .1, 0, 1); late.rate = .3; shut(pal); yield from wait(4); w = late.x - pal.x
        pal.rate = .5; pal.grope = 0; pal.z = 3; pal.to(w, -17, -70, .1, 0, -1); yield from wait(3); pal.to(w, -17, -70, 1, 0, -1); yield from wait(2)
        for k in (.3, .8, 1): late.rate = .5; late.to(-8 * k, -20 + 6 * k, -100 - 50 * k, .2, 0, -1); pal.to(w - 7 * k, -17 + 6 * k, -70, 1, 0, -1); yield from wait(2)
        shut(late); shut(pal)
    S = Mate(c, 126, 79, 1, -1); hole = pit(c, 126, 79, 9)
    def salutes():
        yield from risen(c, S, hole, 6, .72); yield
        S.p = SALUTE; S.hail = True; c.burst('bone', S.x + 5 * S.f, S.y + 1, 9, 4, 1.3, lift=1, life=9); yield from wait(34); yield from sunk(c, S, hole, 7)
    def again(): yield from wait(BEAT - 5); cuts.append(c.t); [shut(a, True) for a in arms_]; c.bits.clear(); S.hidden = True; hole.k = 0; me.y = 90; me.pic = M['idle', 'up', 0]; yield
    fr = c.film(play(), again(), n=BEAT); dark = {stage.RGB[a]: stage.RGB[stage.NIGHT[a]] for a in stage.NIGHT if a != '.'}; lut = lambda im: _dim(im, dark)
    for t in cuts:                                   # a cut: two steps into the dark, two out
        for i, n in ((t - 2, 1), (t - 1, 3), (t, 3), (t + 1, 1)):
            for _ in range(n): fr[i] = lut(fr[i])
    return fr
def _dim(im, table):
    o = im.convert('RGB'); o.putdata([table.get(q, q) for q in o.getdata()]); return o
SCENES = dict(dressed_whole=_whole, aside=_aside); LEVELS = dict(dressed_whole=(2,), aside=(2,))
