# muzzle.py: the Iron Jaw worn round his head as a muzzle (page 2, the user 2026-12-24): three looks a b c of it; the jaw itself, its spring, smears and marks are trap.py's
from trap import *
import trap
HEAD = {1: P(), 2: P(), 3: P(tilt=-3)}
# the bows round his head, in px from the skull's middle. R ahead, W half as wide, H how high it arches, r how thick; teeth (place 0 cheek to 1 front, length)
BOW = {1: dict(R=14, W=6.4, H=7.5, r=1.05, ramp='uos', tooth='yWW', teeth=((.62, 3.4), (.97, 4.2))),
       2: dict(R=16, W=7.4, H=9, r=1.35, ramp='byW', tooth='yWW', teeth=((.42, 3), (.7, 4.4), (.97, 5))),
       3: dict(R=21, W=9, H=12, r=1.9, ramp='npi', tooth='eWW', teeth=((.4, 5), (.66, 7), (.97, 8)))}
def rake(c, x, y, up, l, ang=0, size=1.0, f=1):      # what the teeth leave on a body: three cuts of quite unequal length that fan out, thin at both ends, gone in five frames (trap.py's five even bars read as a striped worm beside his head)
    t0 = c.t; T = {1: 'Wso', 2: 'Wyb', 3: 'Wpn'}[l]; z = random.randrange(90)
    def d(sc, t):
        k = t - t0
        if k > 4: return
        px = {}; cut = (0, 0, .25, .5, .72)[k]
        for i, (long, fan, off) in enumerate(((1.0, 0, 0), (.55, 24, -5), (.7, -17, 5.5))):
            al = math.radians(ang + fan + 14 * (noise2(i, 8, z) - .5)); u_, v_ = math.cos(al), math.sin(al); L = (9 + 3 * l) * size * long * (.85 + .3 * noise2(i, 3, z))
            for s_ in range(round(L * 2)):
                g = s_ / 2 / L
                if g < cut or g > (.7 if k == 0 else 1): continue
                w = (.5 + .3 * l) * size * math.sin(math.pi * min(1, .06 + g * .94)); a = (g - .5) * L; b = off * size + 2.2 * math.sin(math.pi * g)
                for v in (-1.5, -.75, 0, .75, 1.5):
                    if abs(v) <= w: px[round((a * u_ - (b + v) * v_) * f), round(a * v_ + (b + v) * u_)] = T[0] if k < 2 or k < 4 and abs(v) < w * .5 else T[1] if k < 4 else T[2]
        sc.put(Cell(ink(px) if k < 3 else px, True), x, y + 3, lift=up, shadow=False, z=5)
    c.each.append(d)
trap.rake = rake
class Muzzle(Jaw):
    """the jaw hinged at his cheeks. kind a: above and below his snout, a mouth round his mouth; b: two halves that open to the sides; c: a mask, its upper half a plate that rides up over his brow"""
    def __init__(s, c, x, y, level, dir='right', kind='a'): super().__init__(c, x, y, level, dir); s.kind = kind; s.rest = HEAD[level]; s.p = s.rest; s.long = 4
    def A(s, x, f, u): h = s.F.head; return h.c + h.x * x + h.f * V(1, .9, 1) * f + h.u * u
    gape = .6                                        # how much of its opening is seen from the front or behind
    def aim(s): return unit(s.F.head.f)
    def root(s): return s.A(0, 0, -.5)
    def size(s): return s.big * s.peak * .92
    def arc(s, g, op, t):                            # a place on one half: g 1 upper (left), -1 lower (right); t 0 to 180 round it
        B = BOW[s.level]; k = s.size(); q = math.sin(math.radians(t)); w = math.cos(math.radians(t)); w = math.copysign(abs(w) ** .85, w); R, W, H = B['R'] * k, B['W'] * (.7 + .3 * k), B['H'] * (.6 + .4 * k); an = g * math.radians(36 * op * (1 if s.dir in ('left', 'right') else s.gape) - 9)
        f, u = R * q ** .85, g * H * math.sin(math.pi * q * .66); f, u = f * math.cos(an) - u * math.sin(an), u * math.cos(an) + f * math.sin(an); return s.A(w * W, f - 1.5, u - .8)
    def petals(s):                                   # b, the basket: bars from his cheeks that meet before his nose; wound they spread, each a toothed claw
        l = s.level; B = BOW[l]; k = s.size(); A = s.A; out = []; op = s.open; r = B['r']; n = 4 if l < 3 else 6; R = B['R'] * k; W = B['W'] * .95; ring = []
        for i in range(n):
            a = math.tau * (i + .5) / n; ca, sa = math.cos(a), math.sin(a); P_ = []
            for j in range(6):                       # along one bar, out from his cheeks and in again to the point
                t = j / 5; wide = W * (.95 + .35 * math.sin(math.pi * t)) * (1 - .88 * t ** 2.2); f = R * t - 1.5; th = math.radians(38 * op) * t ** .7; d = math.sin(th) * R * t; P_.append(A(ca * (wide + d), f * math.cos(th * .8), sa * (wide * .95 + d) - .8))
            for p, q, j in zip(P_, P_[1:], range(5)): out.append((p, q, r * (1.1 - .1 * j), r * (1 - .1 * j), B['ramp'], 'bow'))
            tip = unit(P_[5] - P_[4]); inw = -(s.F.head.x * ca + s.F.head.u * sa); out.append((P_[5], P_[5] + unit(tip + inw * .5) * (2.5 + 1.3 * l), r * .8, .3, B['tooth'], 'tooth'))
            for j in (() if l == 1 else (2, 4) if l == 2 else (2, 3, 4)): out.append((P_[j], P_[j] - inw * (1.6 + .8 * l) + s.F.head.f * 1.5, .7 + .15 * l, .3, B['tooth'], 'tooth'))
            ring.append((P_[1], P_[3]))
        for i in range(n):                           # the rings that bind the bars; they give way at the front as it opens
            p, q = ring[i], ring[(i + 1) % n]; out.append((p[0], q[0], r * .8, r * .8, B['ramp'], 'bow'))
            if op < .3: out.append((p[1], q[1], r * .7, r * .7, B['ramp'], 'bow'))
        return out
    def parts(s):
        l = s.level; B = BOW[l]; op = s.open; out = []; r = B['r']; A = s.A; ts = range(0, 181, 12)
        for g in (1, -1) if s.kind != 'b' else ():
            if s.kind == 'c' and g > 0:              # the plate: ribs from the brow to the edge that carries the teeth
                for t in (0, 30, 60, 90, 120, 150, 180):
                    e = s.arc(1, op, t); b = A(math.cos(math.radians(t)) * B['W'] * .8, -2.5 + 2 * math.sin(math.radians(t)), 5.5 + l * .4 + op * 2.5); m = e * .5 + b * .5 + s.F.head.u * (1 + .4 * l); q = {1: 'wuo', 2: 'nby', 3: 'knp'}[l] if t % 60 else {1: 'kwu', 2: 'knb', 3: 'kkn'}[l]; out += [(b, m, r + .8, r + 1, q, 'bow'), (m, e, r + 1, r + .2, q, 'bow')]
                if l > 1: b = A(0, 0, 6 + l + op * 3); out += [(b, b + s.F.head.u * (1 + l) - s.F.head.f * (3 + 2 * l), 1.5, .3, B['ramp'], 'bow')]
            lo = s.kind == 'c' and g < 0
            for t0, t1 in zip(ts, ts[1:]): out.append((s.arc(g, op, t0), s.arc(g, op, t1), r * (.85 if lo else 1), r * (.85 if lo else 1), B['ramp'], 'bow'))
            for q, L in B['teeth']:
                a = math.degrees(math.asin(q)); L = L * (.7 + .3 * s.size())
                for t in ((a,) if q > .95 and s.kind != 'b' else (a, 180 - a) if s.kind != 'b' else (a,)):
                    p = s.arc(g, op, t + (7 * g if q > .95 else 0)); w = (s.F.head.x if s.kind == 'b' else s.F.head.u) * -g; tip = p + unit(w - s.F.head.f * .25) * L; out.append((p, tip, .75 + .16 * l, .3, B['tooth'], 'tooth'))
            if l == 3:                               # thorns outward
                for t in (50, 130): p = s.arc(g, op, t); out.append((p, p + unit((s.F.head.x if s.kind == 'b' else s.F.head.u) * g - s.F.head.f * .5) * 4, 1.2, .3, 'kpi', 'bow'))
        if s.kind == 'b': out += s.petals()
        for g in (-1, 1):                            # hinge at the cheek, spring behind it, a strap round the nape
            h = A(g * B['W'] * .95, -1.5, -.8); out += [(h, h, r + .7, r + .7, B['ramp'], 'bow'), (h, A(g * 4.6, -4.5 - op * 1.5, 1), r * .7, r * .7, 'kny' if l > 1 else 'wuo', 'bow')]
        return [(V(p[0], p[1], max(p[2], .9)), V(q[0], q[1], max(q[2], .9)), *t) for p, q, *t in out]
    def wear(s, px):
        lay = cast(s.parts(), s.S); h = s.F.head; hx, hy, hz = s.S(h.c); yaw = s.F.yaw; back = 150 < yaw < 210; _, mask = s.face()
        if s.level == 3 and not back:                # breath and glow deep in it
            a = s.S(s.A(0, 12, -.5)); g = s.open * 2.6 + s.glow * .7
            for u in range(-6, 7):
                for v in range(-6, 7):
                    if math.hypot(u, v) + (soft(u + 20, v - s.c.t // 3, 4) - .5) * 2.2 < g: lay.setdefault((round(a[0]) + u, round(a[1]) + v), ('i' if math.hypot(u, v) < g * .6 else 'p', a[2] - 3))
        dep = dict(s.dep); face = hz + (-9 if back else 2.2 if s.kind != 'c' else 1)
        for q in mask: dep[q] = max(face, 99 if px.get(q) in ('s', 'o', 'y') and abs(q[1] - hy) < 5 else -99)
        if s.snapped is not None:
            k, op = s.snapped; sm = {}
            for j in range(16):                      # the bite's smear: both edges along their way
                t = j / 15
                if t < (k - 1) * .42: continue
                for g in (1, -1):
                    for a in (78, 90, 102):
                        x, y, z = s.S(s.arc(g, op * (1 - t), a))
                        if soft(round(x) + 40, round(y) + 40, 3) < .15 + t * .6 and j % 3: sm[round(x), round(y)] = ({1: 'uuoss', 2: 'bbyyW', 3: 'nppiW'}[s.level][min(4, int(t * 5))], z - 3)
            merge(px, sm, {q: 99 for q in mask}, None)
        merge(px, lay, dep)
    def gnash(s, lay): pass
    def tip(s, k=1.0): p = s.root() + s.aim() * BOW[s.level]['R'] * s.size() * k; x, y, _ = s.S(p); return s.x + x, s.y, -y + s.lift
    edge = ()
    def tick(s):
        s.F is None and s.raw(); super().tick(); E = []
        for g in (1, -1): x, y, z = s.S(s.arc(g, s.open, 90) if s.kind != 'b' else s.A(0, BOW[s.level]['R'] * .8, g * (3 + 8 * s.open))); E.append((s.x + x, s.y + y - s.lift))
        s.edge = (*s.edge[-6:], (s.c.t, bool(s.cut), *E))
    def sweep(s):                                    # two torn streaks the edges of the jaw leave, a tooth's scratch between them
        T = [q for q in s.edge if s.c.t - q[0] < 5]; l = s.level; o_ = {}; tone = {1: 'usW', 2: 'byW', 3: 'npi'}[l]; N = len(T) - 1
        for i, (a, b) in enumerate(zip(T, T[1:])):
            if not b[1]: continue
            for g in (2, 3):
                (x0, y0), (x1, y1) = a[g], b[g]; d = math.hypot(x1 - x0, y1 - y0); m = max(1, round(d * 1.5))
                if d < 1.5: continue
                nx, ny = -(y1 - y0) / d, (x1 - x0) / d
                for j in range(m + 1):
                    k = (i + j / m) / max(1, N); w = (.5 + .55 * l) * k; x, y = lerp(x0, x1, j / m), lerp(y0, y1, j / m); e = -w
                    while e <= w:
                        X, Y = round(x + nx * e), round(y + ny * e)
                        if soft(X + 60, Y + 60, 9) < .25 + k * .9: o_[X - round(s.x), Y - round(s.y)] = tone[2 if k > .7 and abs(e) < w * .5 else 1 if k > .35 else 0]
                        e += .5
        return {q: v for q, v in o_.items() if q[1] <= 3}
def look(kind):
    def fn(l):
        c = Stage(176, 100, seed=5); me = Muzzle(c, 42, 62, l, kind=kind)
        def s():
            yield from me.stand(14); me.breathes = False
            for n in range(1, (2, 3, 3)[l - 1] + 1): click(c, me, 1); yield from wait(7)
            me.notch = 0; me.to = .04; yield from me.blow(Key(P(HEAD[l], pitch=-12, chest=(0, -2, 1), jaw=1), 4)); me.snap(1.2); me.shed(3 + l); c.jolt = 1; yield from me.play(Key(P(HEAD[l], pitch=8, chest=(0, 3, -2)), 2), Key(me.rest, 7, how='both')); me.breathes = True; me.calm = True
            yield from me.go(26); yield from me.go(38, run=True); yield from me.settle(5)
            for d in ('down', 'left', 'up'):
                me.dir = d; yield from me.stand(6); click(c, me, 3) if d != 'up' else None; yield from wait(9); me.notch = 0; me.to = .04; me.snap(1); yield from wait(3)
            yield from me.go(-64, run=True); me.dir = 'right'; yield from me.settle(6); yield from me.stand(12)
        return film(c, s())
    return fn

# ---- his blows with the jaw on his head: from the neck, the whole back behind them
Sd = lambda **k: P(rf=(5, -9, 0), lf=(5, -3, 0), **k)
A1 = Sd(tilt=-4, twist=-26, squat=2, chest=(-2, -4, 0), head=(-3, -2, 1), look=-30, pitch=-6, rh=(7, 5, 1.8), lh=(7, 9, 1.8)); B1 = Sd(tilt=10, twist=30, chest=(3, 6, -3), head=(3, 3, -1), pitch=6, roll=10, rh=(8, 12, 1.8), lh=(8, 3, 1.8), jaw=1)
A2 = Sd(tilt=16, squat=4, chest=(0, 0, -6), pitch=22, head=(0, 0, -2), rh=(7, 6, 1.8), lh=(7, 8, 1.8)); B2 = Sd(tilt=-28, chest=(0, 3, 2), head=(0, 1, 3), pitch=-34, rh=(8, 8, 9), lh=(8, 10, 12), jaw=1, mane=1.5)
A3 = P(tilt=-36, chest=(0, -2, 2), head=(0, -1, 3), pitch=-20, rh=(8, 6, 16), lh=(8, 8, 19), rf=(5, -6, 0), lf=(5, -2, 0), mane=1.6, jaw=.6); B3 = Sd(tilt=22, squat=5, chest=(0, 6, -7), head=(0, 3, -2), pitch=20, rh=(8, 9, 1.8), lh=(8, 12, 1.8), jaw=1)
AIM = Sd(tilt=2, squat=6, chest=(0, -5, -6), head=(0, -1, 0), pitch=-4, rh=(7, 5, 1.8), lh=(7, 8, 1.8), mane=1.6, jaw=1)
SHOT = P(BOUND, tilt=8, jaw=1, pitch=-4, head=(0, 3, 0)); SHUT_ = P(REACH, tilt=18, pitch=10, head=(0, 2, 0)); BRAKE = Sd(tilt=4, squat=5, chest=(0, -2, -5), pitch=4, rh=(8, 12, 1.8), lh=(8, 14, 1.8))
def stage2(l, foes, x=44, y=72, kind='a', seed=5):
    c = Stage(176, 100, seed=seed); me = Muzzle(c, x, y, l, kind=kind); me.home = x; me.lim = 146; return c, me, [Mob(c, *f) for f in foes]
def most(me): return (2, 3, 3)[me.level - 1]
def dart(c, me, dx, dy=0, n=6, high=4, on=None, pose=SHOT, end=SHUT_, wind=4, aim=AIM):    # the flat long leap: coil, shot, landing; on(foe) for each he meets on the way
    if dx: me.dir = 'right' if dx > 0 else 'left'
    f = me.f; w = abs(dx); met_ = []; c.dust(me.x, me.y, 7, f); me.solid = False
    if wind: yield from me.blow(Key(aim, wind, -3))
    for i in range(n):
        k = lambda t: 1 - (1 - t) ** 1.6
        a = k((i + 1) / n) - k(i / n); yield from me.blow(Key(pose if i < n - 2 else end, 1, w * a, 'line', 'r', lift=high * math.sin(math.pi * (i + 1) / n), side=dy * a))
        for g in list(c.foes):
            if g in met_ or g.hidden or g.grip or abs(g.y - me.y) > 12: continue
            if abs(g.x - me.x) < 13 + (0 if (g.x - me.x) * f < 0 else BOW[me.level]['R'] * .7): met_.append(g); on(g) if on else None
    me.solid = True; me.lift = 0; c.dust(me.x + 6 * f, me.y, 7, -f); return met_
def snapon(c, me, k=.9, hang=2): x, y, u = me.tip(.7); me.snap(k, hang); burst_(c, me, x, y, u, .5, me.f, 0, False)
def lunge(c, me, i):                                 # the standing light: aside, up, down on it. every foe hit is a notch
    a, b = ((A1, B1), (A2, B2), (A3, B3))[i % 3]; keys.tap('light'); yield from me.blow(Key(a, 6, -2, lift=0)); yield from me.blow(Key(a.mix(b, .5), 1, 4, 'line', 'r'), Key(b, 1, 6, 'line', 'r')); got = met(c, me, 4, 14); w = me.f; me.snap(.95, 1)
    for j, g in enumerate(got):
        burst_(c, me, g.x - 3 * w, g.y, g.high, .7, w, (10, -60, 60)[i % 3]); g.flash = 0
        if i % 3 == 1 and not g.big: g.toss(12 * w, 0, 17, 13, 0)
        else: g.hit(1.1 * w, 0, 0, 24, size=.7); g.sq = .55 if i % 3 == 2 else 1
    if i % 3 == 2: c.thud(me.tip(.7)[0], me.y + 1, .7 + .2 * me.level); dents(c, me.tip(.7)[0], me.y + 2, me.level, .7)
    if got: c.stop = 1; click(c, me, 1)
    yield from me.blow(Key(b, 3, 1)); yield from me.blow(Key(b.mix(me.rest, .4), 3, how='both')); return got
def close(c, me, x, y, power=1.0): me.snap(1.25 + .08 * me.level, 4); me.notch = 0; me.to = .04; me.glow = 0; c.jolt = round(3 + 2 * power); dents(c, x, y + 2, me.level, .9 + .2 * power); burst_(c, me, x, y, 10, power, me.f, 0, False)
def rest_(c, me, n=7): yield from me.blow(Key(me.rest, n, how='both', lift=0))
def gone(c, g, f, i=0):                              # what a full bite does to a small one, by level
    l = c.me.level; g.grip = None; g.arc = None; g.lift = 0; g.turn = 0
    if g.big: leg(c, c.me, g); return
    if l < 2: g.toss(38 * f, (0, -8, 8)[i % 3], 18, 15)
    elif l < 3: (g.wreck(1.5, 7, f * 1.4) if i == 0 else g.toss(34 * f, (0, -8, 8)[i % 3], 16, 14))
    else: halved(c, g, f) if i % 2 == 0 else g.wreck(1.6, 7, f * 1.6)
# a) Through Them: a light is a leap through the foe to its far side
def pass_(c, me, g, wide=26, all_=False):
    keys.tap('light'); f = 1 if g.x > me.x else -1; keys.stick(f, 0); far = abs(g.x - me.x) + wide; d = f * far; d = max(20 - me.x, min(150 - me.x, d)); n0 = [0]
    def on(q):
        burst_(c, me, q.x, q.y, q.high, .7, f, (12, -40)[n0[0] % 2]); q.hit(-.6 * f, 0, 0 if q.big else 1.6, 26, size=.7); q.flash = 0; n0[0] += 1; click(c, me, 1); c.stop = 1
    yield from dart(c, me, d, (g.y - me.y) * .6, 6 if far < 70 else 8, 3, on); skid(c, me.x, me.y + 1, f, 20, .7); me.dir = 'left' if f > 0 else 'right'; keys.stick(); yield from me.blow(Key(BRAKE, 3, -4), Key(me.rest, 4, -2, 'both'))
def ram(c, me, far):                                 # light held: shut, head down, he runs them over; the stick bends his way
    keys.press('light'); me.breathes = False; hit_ = []; y0 = me.y; f = 1 if far > 0 else -1; me.dir = 'right' if f > 0 else 'left'; keys.stick(f, 0); n = round(abs(far) / 3.6)
    yield from me.blow(Key(P(AIM, jaw=0, pitch=18), 5, -3))
    for i in range(n):
        q = i / 2.0; G = RUN[int(q) % 6]; me.p = Pose(**{**G, 'pitch': 20, 'head': (0, 2, -3), 'jaw': 0}); me.x += far / n; me.y = y0 + 7 * math.sin(math.pi * 2 * i / n) * (1 if me.level > 1 else .4); keys.stick(f, (1 if math.cos(math.pi * 2 * i / n) > 0 else -1) if me.level > 1 and i % 6 == 0 else 0) if i % 6 == 0 else None
        for g in c.foes:
            if g not in hit_ and not g.hidden and abs(g.y - me.y) < 12 and 0 < (g.x - me.x) * f < 22: hit_.append(g); burst_(c, me, g.x, g.y, g.high, .6, f, -30); g.hit(1.5 * f, 0, 0, 24, size=.7) if g.big else g.toss(18 * f, (-14, 13)[len(hit_) % 2], 12, 13, .5); c.jolt = 2
        if i % 4 == 0: c.dust(me.x - 9 * f, me.y, 5, f)
        yield
    keys.let('light'); keys.stick(); me.breathes = True; yield from me.blow(Key(BRAKE, 3, 4)); yield from rest_(c, me)
def longbite(c, me, d):                              # heavy: as far as it is wound, and shut at the end
    n = me.notch; keys.tap('heavy'); f = 1 if d > 0 else -1; got = yield from dart(c, me, d, 0, 5 + n, 3 + 3 * n, None, wind=6); x, y, u = me.tip(.6); close(c, me, x, me.y, .5 + .35 * n); c.stop = n; got = [g for g in c.foes if not g.hidden and abs(g.y - me.y) < 14 and (abs(g.x - x) < 12 + 6 * n or g in got)]
    [gone(c, g, f, i) for i, g in enumerate(sorted(got, key=lambda g: abs(g.x - x)))]; yield from me.blow(Key(P(SHUT_, squat=5, tilt=14), 3, 3, lift=0), Key(BRAKE, 5, 2)); yield from rest_(c, me)
def haul(c, me, far):                                # heavy held: the run with the open jaw; what goes in comes out where he turns
    l = me.level; keys.press('heavy', most(me)); me.breathes = False; f = 1 if far > 0 else -1; me.dir = 'right' if f > 0 else 'left'
    for i in range(1, most(me) + 1): me.notch = i - 1; click(c, me, 1); keys.stage(i); yield from me.blow(Key(AIM, 5, -1))
    keys.stick(f, 0); out_ = []; step_ = me.go(far, run=True, speed=4.2, hold=dict(jaw=1, pitch=-4, head=(0, 2, 0)), turn=False)
    for _ in step_:
        for g in ahead(c, 22, 14, 2):
            if g in me.mouthful or g in out_: continue
            if g.big or len(me.mouthful) >= l: out_.append(g); burst_(c, me, g.x, g.y, g.high, .7, f); leg(c, me, g) if g.big else g.toss(26 * f, -10, 14); continue
            g.grip = True; me.mouthful.append(g); c.jolt = 2; burst_(c, me, g.x, g.y, g.high, .5, f); me.to = .3 + .25 * len(me.mouthful)
        yield
    keys.let('heavy'); keys.stick(-f, 0); yield from me.blow(Key(BRAKE, 3, 7), Key(P(A1, spin=0), 2, 3)); skid(c, me.x + 4 * f, me.y + 1, f, 38, 1.2)
    for i in range(4): yield from me.blow(Key(P(B1, spin=-45 * (i + 1) * 1, squat=4), 1, 0, 'line', 'r'))      # the turn throws them, his whole back behind it
    me.dir = 'left' if f > 0 else 'right'; me.p = P(B1, squat=4); held, me.mouthful = me.mouthful, []; x, y, u = me.tip(.8); [setattr(g, 'grip', None) for g in held]; close(c, me, x, me.y, .8)
    for i, g in enumerate(held): (halved(c, g, -f) if l == 3 and i == 0 else g.toss((44, 30, 58)[i % 3] * -f, (0, -9, 9)[i % 3], 17, 15))
    yield from me.blow(Key(BRAKE, 6)); me.breathes = True; yield from rest_(c, me)
# b) The Spring Throws Him: a notch is a leap
def off(c, me, dx, dy=0, last=False):                # light held: one notch let off: it slams shut and he is thrown where the stick points
    f = 1 if dx > 0 else -1; keys.stick(f, 0 if abs(dy) < 5 else 1 if dy > 0 else -1); n = me.notch; me.dir = 'right' if f > 0 else 'left'; x, y, u = me.tip(.4); me.snap(1.25, 2); kick(c, me, f); me.notch = n - 1; me.to = (.06, .38, .68, .98)[n - 1]
    def on(g): burst_(c, me, g.x, g.y, g.high, .9, f); c.jolt = 2; c.stop = 1; (g.hit(2 * f, 0, 0, 30, size=1) if g.big or me.level == 1 else g.toss(26 * f, 6 if len(c.foes) % 2 else -6, 15, 14)); g.flash = 0
    yield from dart(c, me, dx, dy, 5, 5, on, wind=2 if not last else 2, aim=P(AIM, chest=(0, -3, -4))); yield from me.blow(Key(BRAKE, 3, 1))
def kick(c, me, f, size=1.0):                        # what the spring throws back: torn sod and its own scrap, in a fan behind him
    c.jolt = max(c.jolt, 2); w = 180 if f > 0 else 0; c.burst('turf', me.x - 8 * f, me.y + 1, 2, round(9 * size), 3, w, 50, lift=2, shape='leaf', rest=18, glow=False); c.burst('dirt', me.x - 8 * f, me.y, 2, round(7 * size), 3.4, w, 40, lift=2.4, shape='chip', rest=18, glow=False); skid(c, me.x - 6 * f, me.y + 1, -f, round(20 * size), .8 * size); burst_(c, me, me.x + 8 * f, me.y, 12, .5 * size, -f, 0, False)
def burstleap(c, me, dx, stages=None):               # heavy: every notch at once; one long high leap and down with the jaw first
    n = me.notch; f = 1 if dx > 0 else -1; me.dir = 'right' if f > 0 else 'left'; keys.tap('heavy') if stages is None else None; yield from me.blow(Key(AIM, 6, -4)); me.snap(1.3, 2); kick(c, me, f, 1 + .3 * n); me.to = 1; w = abs(dx); me.solid = False; h = 8 + 9 * n
    N = 7 + 2 * n
    for i in range(N):
        t = (i + 1) / N; me.shut_ = 0 if i > 2 else me.shut_; pose = P(SHOT, tilt=-22, pitch=-24) if t < .45 else SHOT if t < .65 else P(SHOT, tilt=34, pitch=34, chest=(0, 2, -2)); yield from me.blow(Key(pose, 1, w / N, 'line', 'r', lift=h * 4 * t * (1 - t)))
    me.lift = 0; me.solid = True; x, y, u = me.tip(.5); close(c, me, x, me.y, .6 + .4 * n); c.thud(x, me.y + 1, .9 + .35 * n); c.stop = n; got = [g for g in c.foes if not g.hidden and abs(g.x - x) < 12 + 7 * n and abs(g.y - me.y) < 16]
    for i, g in enumerate(sorted(got, key=lambda g: abs(g.x - x))): gone(c, g, f if g.x >= x else -f, i)
    c.burst('dirt', x, me.y + 1, 2, 8 * n, 2.8, 90, 180, lift=3, shape='chip', rest=20, glow=False); yield from me.blow(Key(P(B3, squat=7), 5), Key(BRAKE, 4)); yield from rest_(c, me)
def dig(c, me, dx):                                  # heavy held: the lower half rammed into the sod, he leans on it: a notch a stage; let go
    keys.press('heavy', most(me)); me.breathes = False; f = 1 if dx > 0 else -1; me.dir = 'right' if f > 0 else 'left'; yield from me.blow(Key(A3, 5, 0)); yield from me.blow(Key(P(B3, pitch=26), 2, 2, 'line', 'r')); c.thud(me.tip(.7)[0], me.y + 1, .8); me.notch = 0
    for i in range(1, most(me) + 1): click(c, me, 1); keys.stage(i); c.jolt = 1; yield from me.blow(Key(P(B3, pitch=22 - 6 * i, squat=5 + i, tilt=20 - 3 * i, mane=1 + .3 * i), 7, 0, 'snap'))
    me.tremble = 1; yield from wait(5); me.tremble = 0; keys.let('heavy'); keys.stick(f, 0); yield from burstleap(c, me, dx, True); keys.stick(); me.breathes = True
# c) Hangs On: shut, it holds, and he swings on what it holds
def clamp(c, me, g, half=1, out=60, tap=True):       # heavy: he leaps on, it shuts, he is flung round it, his whole body the whip, and lets go where the stick points
    n = max(1, me.notch); f = 1 if g.x > me.x else -1; keys.tap('heavy') if tap else None; d = abs(g.x - me.x) - 15; yield from dart(c, me, max(4, d) * f, g.y - me.y, 4, 4, None, wind=5); x, y = g.x, g.y; me.snap(1.1, 2); me.shut_ = 0; me.to = me.open = .16; g.hit(.01, 0, 0, 60); g.flash = 0; burst_(c, me, x, y, g.high, .8, f); c.stop = 2; c.jolt = 2; R = 17 if not g.big else 23; g.held_ = True
    S_ = round((9 if not g.big else 11) * half); a0 = 180 if f > 0 else 0; got = []; me.solid = False; keys.stick(0, -1)
    for i in range(S_):                              # round it: hind legs off the ground, thrown wide
        t = (i + 1) / S_; a = math.radians(a0 + 180 * half * t * (1 if f > 0 else -1)); me.x = x + math.cos(a) * R * (1 + .25 * math.sin(math.pi * t)); me.y = y + math.sin(a) * R * .5; me.dir = 'right'; me.p = P(SHOT, tilt=6, jaw=0, spin=0); me.p.spin = -(math.degrees(math.atan2((y - me.y) * 2, x - me.x))); me.lift = 5 * math.sin(math.pi * t); me.cut = 'r'; g.x = x + math.cos(a) * -2; g.lean = .12 * math.cos(a)
        c.dust(me.x - (x - me.x) * .5, me.y, 4, 1) if i % 2 == 0 else None
        for q in c.foes:
            if q is not g and q not in got and not q.hidden and math.hypot(q.x - me.x, (q.y - me.y) * 1.4) < 24: got.append(q); w = 1 if q.x > x else -1; burst_(c, me, q.x, q.y, q.high, .8, w); q.hit(1.4 * w, 0, 0, 26, size=.8) if q.big else q.toss(26 * w, (q.y - y) * .5, 15, 14); q.flash = 0
        yield
    me.cut = ''; me.lift = 0; me.p = P(BRAKE); right = me.x > x; me.dir = 'left' if right else 'right'; w = 1 if right else -1; keys.stick(w, 0); close(c, me, x, y, .5 + .3 * n); c.stop = 1 + n; g.held_ = False
    gone(c, g, -w) if me.notch == 0 and not g.big and n > 1 else (leg(c, me, g) if g.big else g.toss(-26 * w, 0, 12, 13))
    yield from me.blow(Key(P(COIL, jaw=.5), 3, -2)); me.dir = 'right' if w > 0 else 'left'      # he kicks off it
    yield from dart(c, me, out * w, 0, 5, 7, None, wind=0); keys.stick(); me.solid = True; yield from me.blow(Key(BRAKE, 4, 2)); me.dir = 'left' if w > 0 else 'right'; yield from rest_(c, me, 5)
def shake(c, me, g):                                 # light held: held by the jaw it is shaken, a notch a shake, small ones let fly
    keys.press('light'); f = 1 if g.x > me.x else -1; me.dir = 'right' if f > 0 else 'left'; yield from me.blow(Key(AIM, 4, -2)); yield from me.blow(Key(B1, 2, max(2, abs(g.x - me.x) - 22), 'line', 'r')); me.snap(1, 1); me.shut_ = 0; me.to = me.open = .2; burst_(c, me, g.x, g.y, g.high, .6, f); big = g.big
    if not big: g.grip = True; me.mouthful = [g]
    for i in range(1 + me.level):
        q = P(A1, squat=4) if i % 2 == 0 else P(B1, squat=4); yield from me.blow(Key(q, 4, 0, 'both', 'r')); c.jolt = 1; me.shed(3); me.notch = min(most(me), me.notch + 1); me.glow = me.notch
        if big: g.lean = .14 * (1 if i % 2 else -1); g.stunned = 20; burst_(c, me, g.x - 6 * f, g.y, 6, .5, f)
        for q in c.foes:
            if q is not g and not q.hidden and abs(q.x - g.x) < 20 and abs(q.y - g.y) < 12: q.toss(20 * f, 6, 12, 12) if not q.big else q.hit(f)
    keys.let('light'); me.mouthful = []; me.to = (.06, .38, .68, .98)[me.notch]
    if not big: g.toss(30 * f, 0, 16, 14)
    yield from me.blow(Key(B2, 2, 2, 'line', 'r'), Key(B2, 3)); yield from rest_(c, me, 5)
def swingon(c, me, F):                               # heavy held: from one to the next as from branch to branch
    keys.press('heavy', len(F)); me.breathes = False
    for i, g in enumerate(F): keys.stage(i + 1); me.notch = 1; me.to = .8; yield from clamp(c, me, g, 1, 18, False)
    keys.let('heavy'); me.breathes = True
# ---- the clips: all four presses at every level, then one fight
def back_(c, me, spots, X, y=72): again(c, spots, 26); yield from home(c, me, X, y, 10)
def near_(me, F): return min((g for g in F if not g.hidden), key=lambda g: abs(g.x - me.x))
def more(c, me, *P_):                                # the next ones: who still stands is taken first, the rest walk in from the edges, who is over walks off
    out = []; live = [g for g in c.foes if not g.hidden and not g.big and not g.grip]
    for x, y in P_:
        g = min(live, key=lambda g: abs(g.x - x)) if live else None; g and live.remove(g); g = g or Mob(c, 188 if x > 88 else -12, y); g.way = (x, y); g.free = False; g.speed = max(1.6, abs(g.x - x) / 24); out.append(g)
    for g in live: g.seen = False; g.free = True; g.way = (-16 if g.x < me.x else 192, g.y); g.speed = 2.2
    return out
def a_play(l):
    X = 40; sp = ((88, 72), (118, 66)) if l < 3 else ((88, 72), (118, 66), (136, 80)); c, me, F = stage2(l, sp, X)
    def s():
        keys.say('light: he leaps through them, a notch each'); yield from me.stand(8); yield from pass_(c, me, F[0]); yield from pass_(c, me, near_(me, F)); yield from pass_(c, me, F[0], 30) if l > 1 else wait(2)
        keys.say(('heavy: the wider, the farther he bites', 'heavy: wound full, he bites that far', 'heavy: wound full, he bites through them')[l - 1]); g = near_(me, F); f = 1 if g.x > me.x else -1; me.dir = 'right' if f > 0 else 'left'; yield from longbite(c, me, max(22 - me.x, min(142 - me.x, (g.x - me.x) + 4 * f)))
        G = more(c, me, (84, 70), (112, 76)); keys.say('hold light: jaw shut, he runs them over'); yield from me.go(28 - me.x, 74 - me.y, 4.4, True); me.dir = 'right'; yield from me.stand(6); yield from ram(c, me, 100)
        H = more(c, me, *((92, 72), (70, 72), (50, 72))[:l]); keys.say('hold heavy: he takes them along and turns'); yield from me.stand(8); me.dir = 'left'; yield from haul(c, me, 40 - me.x)
        yield from back_(c, me, sp, X)
    return film(c, s())
def b_play(l):
    X = 44; sp = (((84, 72), (122, 66)), ((84, 72), (122, 64), (136, 80)), ((84, 72), (124, 64), (140, 80)))[l - 1]; c, me, F = stage2(l, sp, X)
    def s():
        keys.say('light: each foe hit winds the spring'); yield from me.stand(8); yield from to_(c, me, F[0], 30)
        for i in range(most(me)): yield from lunge(c, me, i); yield from to_(c, me, F[0], 28) if i < most(me) - 1 else wait(1)
        keys.say('hold light: a notch throws him, the stick aims'); keys.press('light'); T = sorted([g for g in F if not g.hidden], key=lambda g: abs(g.x - me.x))
        for i in range(me.notch): g = T[i % len(T)]; w = 1 if g.x > me.x else -1; yield from off(c, me, max(20 - me.x, min(148 - me.x, g.x - me.x + 14 * w)), max(-12, min(12, g.y - me.y)))
        keys.let('light'); keys.stick(); yield from rest_(c, me, 6)
        G = more(c, me, (100, 72), (118, 66), (116, 80)); yield from me.go(34 - me.x, 72 - me.y, 4.4, True); me.dir = 'right'; me.p = me.rest; keys.say('hold heavy: wound against the ground, let go'); yield from dig(c, me, 66)
        keys.say('heavy: all notches in one leap'); H = more(c, me, (46, 72), (30, 78)); me.notch = 0; click(c, me, most(me)); me.dir = 'left'; yield from me.stand(10); yield from burstleap(c, me, 40 - me.x); yield from back_(c, me, sp, X)
    return film(c, s())
def c_play(l):
    X = 44; sp = ((86, 72), (124, 66)) if l < 3 else ((86, 72), (124, 64), (118, 82)); c, me, F = stage2(l, sp, X)
    def s():
        keys.say('light: each foe hit winds the spring'); yield from me.stand(8); yield from to_(c, me, F[0], 30); yield from lunge(c, me, 0); yield from to_(c, me, F[0], 28); yield from lunge(c, me, 2)
        keys.say('heavy: it holds, he swings round and off'); yield from to_(c, me, F[0], 40); yield from clamp(c, me, F[0], 1, 34)
        g = near_(me, F); keys.say('hold light: he shakes what it holds'); yield from to_(c, me, g, 34); yield from shake(c, me, g)
        G = more(c, me, *((84, 70), (118, 74), (140, 70))[:max(2, l)]); keys.say('hold heavy: from one on to the next'); yield from me.go(40 - me.x, 72 - me.y, 4.4, True); me.dir = 'right'; me.p = me.rest; yield from me.stand(4); yield from swingon(c, me, G); yield from back_(c, me, sp, X)
    return film(c, s())
def fight(kind):
    def fn(l):
        sp = ((92, 72), (128, 64, True), (24, 82)); c, me, F = stage2(l, ((92, 72), (24, 82)), 58); B = Mob(c, 132, 66, True); B.dir = 'left'; F.append(B)
        def blow_(g): B.lean = -.1; yield from wait(2); me.dir = 'right'; yield from me.struck(-1, 11)
        def s():
            keys.say('a fight, level 3'); yield from me.stand(8); nears(B, me, 40, .5)
            if kind == 'a': yield from pass_(c, me, F[0]); yield from pass_(c, me, B, 30); keys.say('behind the big one, and back through'); yield from pass_(c, me, B, 34); keys.say('wound full: the long bite'); yield from longbite(c, me, 24 - me.x + 4); yield from me.go(16, -4, 3); yield from blow_(B); more(c, me, (84, 74), (70, 70)); keys.say('in they go, and out on the turn'); yield from haul(c, me, 64)
            if kind == 'b':
                yield from to_(c, me, F[0], 28); yield from lunge(c, me, 0); yield from to_(c, me, F[0], 28); yield from lunge(c, me, 1); yield from lunge(c, me, 2); click(c, me, 3); keys.say('three notches, three leaps'); keys.press('light')
                yield from off(c, me, B.x - me.x + 26, B.y - me.y); yield from off(c, me, B.x - me.x - 26, 4); yield from off(c, me, 30 - me.x, 80 - me.y); keys.let('light'); keys.stick(); yield from rest_(c, me, 4); me.dir = 'right'; yield from blow_(B); more(c, me, (100, 74), (112, 82)); keys.say('wound on the ground: down on all of them'); yield from dig(c, me, min(60, B.x - me.x - 16))
            if kind == 'c': yield from to_(c, me, F[0], 28); yield from lunge(c, me, 0); yield from lunge(c, me, 2); keys.say('it hangs on the big one: round to its back'); click(c, me, 3); yield from clamp(c, me, B, 1, 14); keys.say('and shakes it from behind'); yield from shake(c, me, B); yield from blow_(B) if me.x < B.x else me.struck(1, 11); G = more(c, me, (86, 74), (54, 72)); keys.say('from one on to the next'); yield from me.stand(8); yield from swingon(c, me, sorted(G, key=lambda g: abs(g.x - me.x)))
            B.way = (132, 66); B.speed = 1.6; B.dir = 'left'; again(c, ((92, 72), (24, 82))); yield from home(c, me, 58, 72, 12)
        return film(c, s())
    return fn
SCENES = {**{f'{k}_look': look(k) for k in 'abc'}, 'a_play': a_play, 'b_play': b_play, 'c_play': c_play, **{f'{k}_fight': fight(k) for k in 'abc'}}; LEVELS = {f'{k}_fight': (3,) for k in 'abc'}
