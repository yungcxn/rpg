# arm_moves.py: what both sets of the tied arm share: his two stances, a blow (wind, strike, contact, held), rags of cloth that fly off and lie, the whip of the loose end, the hand out of the ground
from arm import *
AT = {1: (3, -10), 2: (-14, -5), 3: (-19, -3)}       # where the bound arm hangs in a fight
def bp(level, pose, arm=None, **k): d = dict(far=pose.far, curl=62, spread=.7); d.update(k); return q(pose, arm or AT[level], **d)
LOW = {1: AT[1], 2: (-15, -4), 3: (-20, -2)}          # and where, when he stands tall
SIDE = lambda L: bp(L, Pose(sink=-2 + (L < 2), lean=-.14, head=(1, -1), feet=((-7, 0), (6, 0))), LOW[L], far=(15, -13), hands='palm')      # a: tall, turned sideways, the arm behind him, the free hand open ahead
CLUTCH = lambda L: bp(L, Pose(sink=-(L > 1), lean=0, head=(1, -1), feet=((-5, 0), (5, 0))), LOW[L], far=(6, -9), hold=True)          # b: upright, his hand on it
def ready(me, pose, n=5, wait=0):                    # into the stance and living in it
    yield from me.play(Key(pose, n, 0, 'both', lift=0))
    for i in range(wait): me.p = pose.but(sink=pose.sink + (me.c.t % 14 > 7), curl=pose.curl + 14 * math.sin(me.c.t * .3)); yield
def gap(me, foe, d): return max(-8, min(22, (foe.x - me.x) * me.f - d))       # px to go so that it stands d ahead of him
def meet(me, foe, d, pose, most=40):                 # he waits in his stance till it is near enough
    for i in range(most):
        if abs(foe.x - me.x) <= d: return
        me.calm = False; me.p = pose.but(sink=pose.sink + (me.c.t % 14 > 7), curl=pose.curl + 14 * math.sin(me.c.t * .3)); yield
def crush(f, n=8):                                   # it breaks where it is, in the air too
    c = f.c; k = len(c.pieces); u = f.lift; f.turn = 0; f.high += u; f.wreck(n=n); f.high -= u
    for p_ in c.pieces[k:]: p_.up += u
def doom(f, n=12, k=5):                              # struck to death: it flies on n frames, then breaks
    t0 = f.c.t; f.way = None; f.stunned = n + 40
    def d(sc, t):
        if t - t0 >= n and not f.hidden: crush(f, k)
    f.c.each.append(d)
def lane(a, y, n):                                  # he or a foe goes over to another depth of the grass, n frames
    c = a.c; y0 = a.y; i = [0]
    def d(sc, t):
        if i[0] < n: i[0] += 1; a.y = lerp(y0, y, EASE['both'](i[0] / n))
    c.each.append(d)
def turnto(me, x): me.dir = 'right' if x > me.x else 'left'
def blow(me, wind, hit, foe, d, smear, n=(5, 2, 5), fly=(1.6, 0, 1.4), stun=20, spin=0, size=1.0, stop=1, mark=.8, part=None, lift=None, more=None, end=None, rip=0, then=None):
    """wind back, go so far that the foe is d px ahead, strike; the frame after the smear is the contact: all named foes fly, then he holds. then() on contact"""
    c = me.c; d += 5 * foe.big; yield from me.play(Key(wind, n[0], -1.5, 'both', lift=0 if lift is None else lift * .4)); me.rip = rip
    yield from me.play(Key(hit, n[1], gap(me, foe, d), 'snap', smear, lift=lift)); me.rip = 0; me.smear = smear if smear != ' ' else ''
    for f in [foe] + list(more or ()):
        f.hit(fly[0] * me.f, fly[1], fly[2], stun, spin * me.f, size=size)
        if mark: star(c, f.x - me.f * (f.w - 3), f.y, f.lift + f.high + 1, mark, 0 if me.f > 0 else 180)
    then() if then else None; c.stop = max(c.stop, stop); yield from me.play(Key(end or hit, n[2], 1.5))
class Rag:                                          # a turn of the cloth torn off: it tumbles, lies folded, is gone in 30 frames
    def __init__(s, c, x, y, up, vx, vu=1.8, l=9): s.c, s.x, s.y, s.up, s.vx, s.vu, s.l, s.t, s.a = c, x, y, up, vx, vu, l, 0, random.uniform(0, 6); s.down = 0; c.each.append(s)
    def __call__(s, sc, t):
        s.t += 1
        if s.up > 0: s.x += s.vx; s.vx *= .94; s.vu -= .2; s.vu = max(s.vu, -1.5); s.up += s.vu; s.a += .3
        else: s.down += 1
        if s.down > 30: return
        g = RAGS[int(s.a * 1.3) % 4] if s.up > 0 else RAGS[4]; px = {(x - 5, y - 2): v for y, r in enumerate(g.split()) for x, v in enumerate(r) if v != '.'}
        if s.up > 0: sc.put(Cell(ink(px) if s.t < 60 else px, True), s.x, s.y, lift=s.up, shadow=False, z=2)
        else: sc.flat(Cell({q_: v for q_, v in px.items() if s.down < 18 or kept(*q_, (30 - s.down) / 12)}), s.x, s.y)
RAGS = ('r.......ww rrw...www. ..wwwww...', '..rr...... rwww...... ..wwwr..w. ....wwwww. ......w.ww', '.....rr... ...wwr.... w.www..... wwww...... .ww.......', 'rw........ .wwwww..w. .....wwww. .......ww.', '..ww....... wwwwww.www. .kk.wwwkwww .....kk.kk.')       # it turns over in the air: light side, dark side; the last lies
def rag(me, n=1):                                   # off his arm, away behind him
    m = me.man(); x, y, u = me.at(m.B[1])
    for i in range(n): Rag(me.c, x, y - 2 + i * 2, max(3, u), -me.f * random.uniform(.8, 1.9), random.uniform(1.2, 2.4), 8 + me.level)
def whip(me, k, n=13, a0=200, a1=-8, seg=3.0):       # the loose end as a whip: its root turns first, the tip comes late and stretches; k 0 to 1.4; angles: 0 ahead, 90 up
    def pts(a):
        P_ = [a]
        for i in range(n): e = max(0, min(1, (k - i * .035) * 1.0)); th = math.radians(lerp(a0, a1, e * e * (3 - 2 * e))); P_.append((P_[-1][0] + math.cos(th) * seg, min(-me.lift * 0 + me.lift - 1, P_[-1][1] - math.sin(th) * seg)))
        return P_
    me.lash = pts
class Hand:
    """the animal out of the ground: run() digs from his hole to x1, up() bursts out, th 0 upright, 90 laid down to the right; foe in its grip moves with it"""
    def __init__(s, me, x0, x1, y): s.me, s.c, s.L, s.x0, s.x1, s.y = me, me.c, me.level, x0, x1, y; s.f = 1 if x1 > x0 else -1; s.n = s.h = s.th = 0; s.curl = 20; s.spread = 1.2; s.foe = None; s.old = 0; s.out = False; s.seed = random.randrange(99); s.t0 = me.c.t; s.closed = None; s.long = {1: 22, 2: 29, 3: 34}[s.L]; me.c.each.append(s)
    def tip(s): a = math.radians(s.th); r = s.h; return math.sin(a) * r, math.cos(a) * r * .95
    def __call__(s, sc, t):
        c = s.c; w = abs(s.x1 - s.x0) - 6
        if s.closed is not None and t - s.closed > 34: return
        fade = 1 if s.closed is None else 1 - max(0, t - s.closed - 14) / 20; thin = lambda px: px if fade >= 1 else {q_: v for q_, v in px.items() if kept(*q_, fade)}
        sc.flat(Cell(thin(hole(6, 2))), s.x0, s.y)
        g = furrow(min(w, s.n), s.L if s.old == 0 else 1, s.seed, s.old > 0)
        if g:
            g = g if s.f > 0 else {(-x, y): v for (x, y), v in g.items()}; ce = Cell(thin(g if s.old else g)); sc.flat(ce, s.x0 + 5 * s.f, s.y) if s.old else sc.put(ce, s.x0 + 5 * s.f, s.y, shadow=False, z=-1)
        if s.out: sc.flat(Cell(thin(hole(11 if s.L > 1 else 8, 5))), s.x1, s.y)
        if s.h > 2: s.arm(sc)
    def arm(s, sc):
        L = s.L; tx, tu = s.tip(); w1 = FAT[L][1] + 2 * (L == 1); h = (tx, -tu); d = math.hypot(tx, tu) or 1; k = math.radians(s.th); bow = 4.5 * math.sin(k) + (2.4 if L == 3 else 1.4); el = (tx * .5 + bow * math.cos(k) * .9, -tu * .5 - abs(bow) * math.sin(abs(k)) * 1.3); out = {}; lay = lambda x: out.update(ink(x)); ang = math.degrees(math.atan2(h[1] - el[1], h[0] - el[0])); foot = (0, 3)
        if L == 3: [lay(spike({}, (lerp(a[0], b[0], k_), lerp(a[1], b[1], k_)), ang + 135 * w_, 7, 3, 'nk')) for a, b, k_, w_ in ((foot, el, .5, -1), (foot, el, .9, 1), (el, h, .35, -1), (el, h, .65, 1))]
        lay(flesh({}, foot, el, w1 + 2.4, w1 + 1.4, .3, hide(L, 0 if L != 2 else 1))); lay(flesh({}, el, h, w1 + 1.8, w1 + .2, .5, hide(L, 1))); b = Beast.__new__(Beast); b.p = Q(spread=s.spread, curl=s.curl); b.paw(out, h, ang, L, True)
        cutoff = lambda px: {q_: c for q_, c in px.items() if q_[1] <= 2 - abs(q_[0]) * .12 or abs(q_[0]) > 9 and q_[1] < 5}
        sc.put(Cell(cutoff(out), True), s.x1, s.y, shadow=False, z=-.6 if s.foe else 1)
        if s.foe:                                    # its fingers close over what it holds, from below and from both sides
            fr = {}; T = HIDE[L]; rot_ = lambda p: (h[0] + p[0] * math.cos(k) - p[1] * math.sin(k), h[1] + p[0] * math.sin(k) + p[1] * math.cos(k)); z = {1: .75, 2: .95, 3: 1.1}[L]
            if L == 1: g = {}; flesh(g, rot_((-5.5, -1.5)), rot_((5.5, -1.5)), 3.4, 3.4, .8, hide(1, 2)); fr.update(ink(g))      # its palm seen under what it carries
            for a_, b_, c_ in (((-3, 0), (-11, -4), (-9, -13)), ((3, 0), (11, -4), (9, -13)), ((0, 0), (-4, -5), (-3, -9))):
                a_, b_, c_ = (rot_((p[0] * z, p[1] * z)) for p in (a_, b_, c_)); g = {}; flesh(g, a_, b_, 2.8 * z, 2.4 * z, 0, lambda u, v: T[0] if v > .2 else T[1]); flesh(g, b_, c_, 2.4 * z, 1.6 * z, 0, lambda u, v: T[0] if v > .2 else T[1]); fr.update(ink(g))
                if L > 1: fr.update(ink(spike({}, c_, math.degrees(math.atan2(c_[1] - b_[1], c_[0] - b_[0])) + (25 if a_[0] < b_[0] else -25) * -1, 4, 2, CLAW[L] * 2)))
            sc.put(Cell(cutoff(fr), True), s.x1, s.y, shadow=False, z=3)
    def carry(s):                                    # the foe hangs in the palm
        if s.foe: tx, tu = s.tip(); k = math.radians(s.th); s.foe.x = s.x1 + tx + math.sin(k) * 8; s.foe.lift = max(0, tu + math.cos(k) * 7 - s.foe.high * .3); s.foe.turn = s.th * .8; s.foe.stunned = 9; s.foe.grip = True
    def run(s, speed=6):
        w = abs(s.x1 - s.x0) - 6
        while s.n < w: s.n = min(w, s.n + speed); s.c.burst('dirt', s.x0 + s.f * (s.n + 5), s.y, 3, 2, 1.2, lift=1.6, shape='chip', rest=14, glow=False); yield
    def up(s, foe=None, n=4, big=False):
        s.out = True; s.old = 1; s.c.thud(s.x1, s.y, 1.2); s.t0 = s.c.t
        for i in range(n):
            s.h = s.long * EASE['out']((i + 1) / n)
            if i == 1 and foe: foe.hit(0, 0, 0, 40, size=1.4); s.c.stop = 2; s.foe = None if big else foe
            s.carry(); yield
    def swing(s, th, n, how='into'):
        a = s.th
        for i in range(n): s.th = lerp(a, th, EASE[how]((i + 1) / n)); s.carry(); yield
    def drop(s, vx=0, up=0, spin=0):
        if s.foe: f = s.foe; s.foe = None; f.grip = None; f.turn = 0; f.hit(vx, 0, up, 26, spin); return f
    def down(s, n=6, take=False):
        h = s.h
        for i in range(n):
            s.h = h * (1 - (((i + 1) / n) ** 1.6 if take else EASE['into']((i + 1) / n))); s.carry()
            if s.foe and take: f = s.foe; u = s.h + 4 - 26 * ((i + 1) / n) ** 2; f.lift = max(0, u); f.sunk = max(0, -u)
            yield
        if s.foe and take: s.foe.hidden = True; s.foe = None
        s.h = 0; s.closed = s.c.t; s.c.thud(s.x1, s.y, .5)
def knocked(me, by, way, far=1):                            # a blow taken: folded round it, thrown, over his back and up again
    L = me.level; c = me.c; me.flash = 2; star(c, me.x - 6 * way, me.y, 12, 1, 0 if way > 0 else 180, 'srw'); c.stop = 2; b = -way * me.f; me.gust = (0, 0)
    yield from me.play(Key(bp(L, Pose(sink=2, lean=.5 * b, feet=((4 * b, -2), (9 * b, -2))), (12 * b, -12), far=(13 * b, -6), curl=10, spread=1.3), 3, -9 * b * far, 'snap', ' ', lift=6), Key(bp(L, Pose(roll=-75 * b, feet=((-3, 0), (4, -3))), (-8, -20), far=(8, -18), curl=20), 4, -10 * b * far, 'line', ' ', lift=5), Key(bp(L, Pose(roll=-88 * b, feet=((-3, 0), (4, -1))), (-10, -16), far=(9, -14), curl=30), 2, -3 * b * far, 'into', lift=1)); c.thud(me.x, me.y, .9); yield from me.play(Key(me.p, 3, -2 * b)); me.p = me.p.but(roll=me.p.roll)
