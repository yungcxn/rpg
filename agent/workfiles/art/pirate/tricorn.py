# tricorn.py: the skull tricorn, the captain: a slow match, b boarding party, c the colours (plans/form-pirate.txt 1)
from moves import *
LEVELS = {f'{s}_{k}': (n,) for s in 'abc' for k, n in (('big', 2), ('fight', 3))}
def film(c, g):                                      # as long as its script runs, to the frame
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=330); c.sc._close(); return c.sc.frames[:end[0] if end else 330]
# what the three sets share: a blade that also swings flat round him, foes that rock when struck, thin smoke
class Cap(Him):
    """flat 0..1: how far the blade's round lies down onto the ground's plane, so a level cut shortens as it comes past him"""
    flat = to = 0
    def scr(s, ang, flat=None): a = math.radians(ang); x, y = math.cos(a), math.sin(a) * (1 - .66 * (s.flat if flat is None else flat)); return math.degrees(math.atan2(y, x)), math.hypot(x, y)
    def tip(s, r=None, which=0):
        h = s.hand(which); a, k = s.scr(s.ang if which == 0 else s.ang2, None if which == 0 else 0); a = math.radians(a); r = (s.reach_ if r is None else r) * k; return h[0] + math.cos(a) * r, h[1] + math.sin(a) * r
    def tick(s):
        s.flat += (s.to - s.flat) * .55; n = len(s.trail); super().tick()
        if s.weapon and s.reach_: s.trail[-1] += (s.flat,)
    def swept(s, n=4):
        out_, T, segs = {}, s.trail[-n:], []
        if len(T) < 2 or not (T[-1][5] or T[-2][5]): return out_
        for a, b in zip(T, T[1:]):
            if not (b[5] or a[5]) or a[6] != b[6]: continue
            m = max(6, int(abs(b[4] - a[4]) * s.reach_ / 34))
            for j in range(m): k = j / m; segs.append((lerp(a[0], b[0], k) - s.x, lerp(a[2], b[2], k), (lerp(a[3][0], b[3][0], k), lerp(a[3][1], b[3][1], k)), *s.scr(lerp(a[4], b[4], k), lerp(a[7], b[7], k))))
        for i, (dx, up, h, ang, sh) in enumerate(segs):
            k = (i + 1) / len(segs); a = math.radians(ang); r1 = s.reach_ + .5; r0 = lerp(r1 - 1, s.base, k ** 1.6); r = r0
            while r <= r1:
                w = (r - r0) / max(1, r1 - r0); y = round(h[1] + math.sin(a) * r * sh - up); r += .5
                if y <= 3: out_[round(dx * s.f + h[0] + math.cos(a) * r * sh), y] = s.tone[0] if k > .5 and w > .62 else s.tone[1] if k > .3 and w > .25 else s.tone[2]
        return out_
    flag = None                                      # with the colours in his fists the pole turns 23 degrees a frame at most, but in a smear; the cloth goes behind him
    def play(s, *keys):
        if not s.flag: yield from super().play(*keys); return
        for k in keys:
            if k.smear or k.ang is None: yield from super().play(k); continue
            a, q = s.ang, copy.copy(k); q.ang = None
            for i, _ in enumerate(super().play(q)): e = (i + 1) / k.n; s.ang += max(-23, min(23, lerp(a, k.ang, .5 * e + .5 * EASE['both'](e)) - s.ang)); yield
    def cell(s):
        q = super().cell()
        if s.flag and s.weapon:
            w, s.weapon = s.weapon, None; b = super().cell().px; s.weapon = w
            for x, y in s.flag.cloth:
                if (x * s.f, y) in b: q.px[x * s.f, y] = b[x * s.f, y]
        return q
    def dash(s, dx=44, n=9):
        if not s.flag: yield from super().dash(dx, n); return
        s.solid = False; s.c.dust(s.x, s.y, 7, s.f); s.dir = 'right' if dx > 0 else 'left'
        yield from s.play(Key(P(sink=2, lean=.1, near=(3, -12), far=(6, -15), feet=((3, 0), (-6, 0))), 2, -84), Key(P(sink=3, lean=.5, tail=10, plait=-4, near=(3, -11), far=(7, -14), feet=((10, -1), (-11, -3))), n, -126, abs(dx) * .9), Key(P(sink=3, lean=-.12, near=(5, -12), far=(8, -16), feet=((7, 0), (-5, 0))), 4, -84, abs(dx) * .1)); s.solid = True; s.c.dust(s.x + 4 * s.f, s.y, 5, -s.f)
class Mob(Foe):                                      # the shared foe, but a blow rocks it and it swings back; a big one most of all
    lv = 0
    def hit(s, vx=1.5, *a, **k):
        super().hit(vx, *a, **k)
        if s.big: s.vx = vx * .5; s.lv += max(-.15, min(.15, vx * .04)); s.sq = .9
        elif not s.vu: s.lv += max(-.2, min(.2, vx * .07))
    def tick(s): super().tick(); s.lean += s.lv * s.f * 0 + s.lv; s.lv = (s.lv - s.lean * .22) * .74; s.sq += (1 - s.sq) * .3 if not s.held_ else 0
    def cell(s): k = s.lean; s.lean = k if abs(k) > .02 else 0; q = super().cell(); s.lean = k; return q
    def wreck(s, power=1.8, n=11, way=0):            # into few lumps that lie a moment, a wisp, no cloud
        if s.hidden: return
        s.stunned = 0; s.sq = 1; s.lean = 0; shatter(s.c, s, n, power, None, 1.9, 26, 3, way); s.c.burst('ember', s.x, s.y, s.high, 9, 2.4, lift=1.5, life=16); s.c.puff(s.x, s.y, s.high, 5, 'Wyyb', 13, vu=.5)
    def nears(s, me, gap=20, speed=.45, dy=0): s.way = lambda: (me.x + (gap if s.x > me.x else -gap), me.y + dy); s.speed = speed; return s
def meet(test, most=16):                              # till they are near, never longer than a breath
    for _ in range(most):
        if test(): return
        yield
def close(c, me, gap=27, speed=1.7, most=44, run=False, hold=None, lo=36, hi=132):     # he goes to the nearest before him till the blow will land
    d = lambda: min(((f.x - me.x) * me.f for f in c.foes if not f.hidden and (f.x - me.x) * me.f > 0 and abs(f.y - me.y) < 14), default=99); g = me.go(120 * me.f, speed, run, hold)
    for i in range(most):
        if d() <= gap: return
        if lo < me.x + 2 * me.f < hi and next(g, 1) is None: yield
        else: me.p = hold or me.rest; me.calm = not hold; yield
def butt(G, me, far=0):                             # a big one rams: draws back, throws its head at him; a blow taken
    G.way = None; G.held_ = True
    for i in range(9): G.lean = -.02 * i * G.f; G.lv = 0; yield
    x = G.x; far = max(8, abs(me.x - G.x) - 20)
    for i in range(4): G.x += far / 4 * G.f; G.lean = .3 * G.f; yield
    G.c.dust(x, G.y, 7, -G.f); G.held_ = False
    if abs(me.x - G.x) < 30 and me.solid: me.struck = G.f
HURT = P(sink=1, lean=-.42, near=(-3, -14), far=(6, -15), head=(-1, 0), hat=(-2, -4), feet=((8, -3), (-3, 0)), plait=4)
def taken(c, me, far=16):
    me.dir = 'right' if me.struck < 0 else 'left'; me.flash = 2; me.to = 0; c.stop = 3; c.jolt = 5; X, Y, U = me.world((5, -10)); c.hit(X, Y, U, 180 if me.f > 0 else 0, False, 7, 3)
    yield from me.play(Key(HURT, 2, -110, -far * .5, 'line'), Key(P(sink=4, lean=.12, near=(4, -4), far=(-6, -5), feet=((8, 0), (-8, 0)), hat=(0, -1)), 8, me.restang, -far * .5)); c.dust(me.x + 7 * me.f, me.y, 8, me.f)
def thin(c, n0, keep=.5, r=.7, life=.6, z=None):     # of the smoke just made, a part, smaller and sooner gone
    new = c.puffs[n0:]; new = new[:max(1, round(len(new) * keep))]
    for p in new: p.r *= r; p.life = max(8, round(p.life * life)); p.z = p.z if z is None else z
    c.puffs[n0:] = new
def pick(level, kind):                               # a: short, broad, a saw back at 2, a clipped gold point at 3; b: long, slim, bent like a wave
    L = {'hanger': (15, 17, 18), 'sabre': (19, 21, 23)}[kind][level - 1]; hang = kind == 'hanger'
    def fn(u, v):
        if -3.5 <= u < 0 and abs(v) <= .9: return 'u' if hang else 'n'
        if 0 <= u < 1.6: return 's' if abs(v) <= 3 - (not hang) * .6 else None
        if -3 <= u < 0 and 1.6 < v <= 3: return 's' if u > -2.4 else 'o'
        if not 1.6 <= u <= L: return
        k = u / L
        if hang:
            v += 1.6 * k * k; w = 1.7 + 1.3 * k if k < .74 else 3.2 * (1 - k) / .26; lo = -w if k < .74 else -w * .4
            if level > 1 and k < .72 and int(u) % 4 == 0 and v < -w + 1.2: return
            return None if v > w or v < lo else 'W' if v > w - 1.3 else 's' if level == 3 and abs(v + .5) < .7 and .12 < k < .8 else 'y' if v > lo + 1.1 else 'b'
        v += 7.5 * k * k - 2.4 * k; w = 1.35 * min(1, (1 - k) * 6 + .3) + (.9 if level > 1 and .62 < k < .8 else 0)
        if level == 3 and .8 < k < .9 and -3.4 < v < -w: return 'y'
        return None if abs(v) > w else 'W' if v > -.1 else 'y' if level < 3 or int(u) % 3 else 'g'
    return (lambda at, ang, sh=1: ink(shape(lambda u, v: fn(u / max(.3, sh), v), ang, (L + 2, 6), at))), L
def arm_him(me, level, kind): w, L = pick(level, kind); me.weapon = lambda at, ang: w(at, *me.scr(ang)); me.reach_ = L; me.base = 4; me.tone = ('W', 'y', 'b') if kind == 'hanger' else ('W', 'y', 'n')
def jab(c, me, l=26, y=0, tone='Wyb', w=2.6):        # a thrust's own smear: a long thorn that thins from behind
    t0 = c.t; X, Y, U = me.world(me.tip()); f = me.f
    def d(sc, t):
        k = t - t0
        if k > 3: return
        a0 = k * l * .26; sc.put(Cell(ink({((-l + i) * f, j): tone[0] if abs(j) < 1 and i > l * .5 else tone[1] if i > l * .35 else tone[2] for i in range(round(a0), l) for j in range(-3, 4) if abs(j) <= w * (i / l) ** 1.3 * (1 - k * .22) and i < l - abs(j) * 2}), True), X, Y + 1, lift=U + y, shadow=False, z=2)
    c.each.append(d)
def struck(c, me, reach, dy, fn, back=0):            # everybody the blow meets
    got = ahead(c, reach, dy, back); [fn(f) for f in got]; c.jolt = max(c.jolt, 2 if got else 0); c.stop = max(c.stop, 2 if got else 0); return got
F_ = lambda a, b: ((a, 0), (b, 0))
# a. fuses hang out under the hat's brim, behind him, before his face, and from the plait's end: a landed cut lights one, a shot takes one
FUSE = (((-7, -17), (-13, -20), (-18, -16)), ((7, -17), (12, -20), (14, -15)), ((-6, -5), (-12, -1), (-16, -5)))
class Match:
    def __init__(s, me, full): s.me, s.full, s.n, s.born, s.out = me, full, 0, [-99] * 3, [-99] * 3; me.over.append(s.draw); me.c.each.append(s.smoke)
    def light(s):
        if s.n < s.full: s.born[s.n] = s.me.c.t; s.n += 1; me = s.me; x, y = s.at(s.n - 1); me.c.burst('ember', me.x + me.f * x, me.y + 1, -y + me.lift, 6, 1.5, lift=.9, life=11)
    def take(s):
        if s.n: s.n -= 1; s.out[s.n] = s.me.c.t; x, y = s.at(s.n); s.me.c.puff(s.me.x + s.me.f * x, s.me.y, -y + s.me.lift, 2.4, 'Wyb', 11, vu=.8, vx=(-.5, .3, -.5)[s.n] * s.me.f, z=-1)
    def way(s, i):                                   # root, bend and end; the end lags behind what he does
        p = s.me.live(); a, b, e = FUSE[i]; h = p.head[0] + 12 * p.lean * (1 if i < 2 else .5); v = p.sink + p.head[1] + BREATH[p.i % 8]; k = max(-3, min(3, s.me.pl + p.plait * .5))
        return [(q[0] + h + k * w, q[1] + v - abs(k) * w * .4) for q, w in ((a, 0), (b, .5), (e, 1))]
    def at(s, i): x, y = s.way(i)[2]; return round(x), round(y)
    def draw(s, me):
        px, hot = {}, {}
        for i in range(s.full):
            a, b, e = s.way(i); x, y = s.at(i); lit = i < s.n; age, gone = me.c.t - s.born[i], me.c.t - s.out[i]; j = (me.c.t // 2 + i) % 3
            for k in range(13): k /= 12; q = tuple(round((1 - k) ** 2 * a[d] + 2 * k * (1 - k) * b[d] + k * k * e[d]) for d in (0, 1)); px[q] = 'o' if sum(q) % 3 else 'u'
            if lit: hot.update({(x + u, y + v): 'r' if v == 2 or (v == 1 and j == 0) else 'o' for u, v in ((0, -1), (1, -1), (-1, 0), (2, 0), (-1, 1), (2, 1), (0, 2), (1, 2))}); hot.update({(x, y): 'W', (x + 1, y): 'W', (x, y + 1): 'W' if j else 's', (x + 1, y + 1): 's'})
            else: px[x, y] = 'w'
            if (lit and age < 6) or gone < 3: r = (3, 5, 4, 3, 2, 2)[age] if lit else (5, 4, 2)[gone]; hot.update({(x + u * n, y + v * n): 'W' if n < r - 1 else 's' for u, v in N4 for n in range(r)})
        p = me.live(); u, v = round(p.head[0] + 12 * p.lean) + round(p.hat[0]), round(p.head[1]) + round(p.sink) + BREATH[p.i % 8] + round(p.hat[1]); worn = hat('tricorn', me.look, 'right')[0]
        return {(x, y): q for (x, y), q in ink({**px, **hot}).items() if (x - u, y - v) not in worn}      # the hat stays as picked: nothing is drawn on it
    def smoke(s, sc, t):                             # one thread of smoke a fuse: so many threads, so many shots
        me = s.me
        for i in range(s.n):
            x, y = s.at(i); px = {}; h = min(12, (t - s.born[i]) // 2)
            for j in range(h): a = -round(j * (.35, .3, .75)[i] + math.sin(j * .7 - t * .22 + i * 2) * 1.1 * j / 6); px[a * me.f, -j] = 'W' if j < h - 3 or (j + t // 3) % 2 else 'y'; px.setdefault((a * me.f - me.f, -j), 'y' if j < 5 else 'W') if j < 7 else None
            sc.put(Cell(px, True), me.x + me.f * x, me.y - 1, lift=-y + 3 + me.lift, shadow=False, z=-1)
def drawn(big=False): return lambda at, ang: pistol(at, ang, big)
SETA = P(near=(5, -7), far=(9, -7), feet=F_(4, -4), lean=.03)
def match_stage(level, foes, x=46):
    c = Stage(seed=3 + level); me = Cap(c, x, 66, 'tricorn', level); arm_him(me, level, 'hanger'); me.rest = me.p = SETA; me.restang = me.ang = -58; me.restang2 = me.ang2 = 20; me.offhand = drawn(); me.guns = level
    m = Match(me, level); return c, me, m, [Mob(c, *f) for f in foes]
def lights(c, me, m, push=1.2, reach=27, ang=0, up=0, size=1):
    got = struck(c, me, reach, 11, lambda f: f.hit(push * me.f, 0, up, 16, 0, ang * me.f if ang else 1, size))
    for f in got: m.light()                           # a wide cut into two lights two
    return got
def draw_cut(c, me, m, n=(5, 2, 2, 4), go=5):        # out of the hip, level, past his front
    me.to = 1; yield from me.play(Key(P(sink=3, lean=.12, near=(-8, -8), far=(-3, -9), feet=F_(3, -6), head=(0, 1)), n[0], 168, -1), Key(P(sink=2, lean=.24, near=(10, -10), far=(-7, -8), feet=F_(9, -7)), n[1], 0, go, 'line', True)); lights(c, me, m, ang=8)
    yield from me.play(Key(P(sink=2, lean=.16, near=(8, -13), far=(-8, -8), feet=F_(9, -7)), n[2], -52, 1, 'out', True), Key(P(sink=1, lean=.1, near=(6, -14), far=(-7, -8), feet=F_(8, -6)), n[3], -70)); me.to = 0
def hack(c, me, m, n=(4, 2, 2, 5), go=5, on=None):            # the shoulder behind it, short, down onto the head
    yield from me.play(Key(P(sink=0, lean=-.16, near=(1, -20), far=(6, -9), feet=((7, -3), (-5, 0))), n[0], -128, 1), Key(P(sink=4, lean=.36, near=(10, -9), far=(-7, -5), feet=F_(11, -8)), n[1], 14, go, 'line', True)); lights(c, me, m, .8, ang=62, size=1.4); on() if on else None
    yield from me.play(Key(P(sink=4, lean=.34, near=(9, -7), far=(-7, -5), feet=F_(11, -8)), n[2], 20), Key(P(sink=3, lean=.26, near=(8, -7), far=(-6, -5), feet=F_(10, -7)), n[3], 12))
def gut(c, me, m, n=(4, 2, 4)):                      # the point, from below
    yield from me.play(Key(P(sink=3, lean=.05, near=(-6, -6), far=(8, -10), feet=F_(5, -7), elbow=-1), n[0], -4, -2), Key(P(sink=3, lean=.42, near=(11, -9), far=(-8, -10), feet=F_(12, -9)), n[1], -8, 8, 'line')); jab(c, me, 24); lights(c, me, m, 1.6, 29, 4); yield from me.play(Key(P(sink=3, lean=.38, near=(11, -9), far=(-8, -10), feet=F_(12, -9)), n[2], -8, 1))
def fire(c, me, m, big=False, lane=92, power=5, hit=None, ang=0, up=1.8, pierce=False):
    assert m.n, 'a shot without a lit fuse'
    X, Y, U = me.world(me.tip(9, 1)); n0 = len(c.puffs); c.muzzle(X, Y, U, ang, 1.45 if big else 1.05, me.f); thin(c, n0, .5, .7, .6, -1); c.jolt = max(c.jolt, 5 if big else 3); m.take(); c.stop = 2; me.guns = max(0, me.guns - 1); done = []
    if not big: c.each.append(streak(c, X, Y, U, me.f, ang))
    for f in sorted(c.foes, key=lambda f: abs(f.x - me.x)):
        if f.hidden or (f.x - me.x) * me.f < 4 or abs(f.x - me.x) > lane or abs(f.y - me.y) > (18 if big else 9): continue
        f.hit(power * me.f, (f.y - me.y) * .08 * big, up, 26, 11 * me.f, None, 1.7 + big); done.append(f); hit(f) if hit else None
        if not (big or pierce): break
    yield; yield; return done
def streak(c, x, y, up, f, ang):                     # the ball's way, seen two frames
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k < 3: sc.put(Cell({(round(i * f), round(i * math.tan(math.radians(ang)))): 'W' if k == 0 else 's' if k == 1 else 'y' for i in range(16 + k * 12, 34 + k * 14) if (i + k) % 7 or k == 0}, True), x, y, lift=up, shadow=False, z=2)
    return d
def dropped(c, me):                                  # an empty one is let fall
    X, Y, U = me.world(me.hand(1)); me.offhand = None; c.pieces.append(Piece(pistol((0, 0), 0), X, Y - 5, U, -2.4 * me.f, -.2, 1.4, .5, .34, 14, z=-1))
AIMED = P(sink=2, lean=.12, near=(-8, -9), far=(11, -11), feet=F_(7, -6))
def shoot(c, me, m, big=False, back=5, n=5, ang=0, **k):    # the match touched to the lock, then the shot; thrown back by it
    me.offhand = drawn(big); yield from me.play(Key(P(sink=2, lean=-.08, near=(-7, -10), far=(0, -15), feet=F_(5, -5), head=(0, 1)), n, -180, 0, ang2=-70), Key(AIMED, 2, -180, 2, 'line', ang2=ang), Key(AIMED, 2 + 2 * big, -180, ang2=ang)); got = yield from fire(c, me, m, big, ang=ang, **k)
    yield from me.play(Key(P(sink=1, lean=-.34 - .1 * big, near=(-9, -8), far=(5, -18), feet=((8, -2 - big), (-5, 0)), hat=(-1, -2)), 2, -180, -back * .5, 'line', ang2=-68), Key(P(sink=3, lean=-.1, near=(-9, -7), far=(5, -13), feet=F_(8, -7)), 4 + 3 * big, -180, -back * .5, ang2=-50)); c.dust(me.x + 7 * me.f, me.y, 5 + 3 * big, me.f); return got
def crossed(c, me, m, big=False, back=8, **k):       # both hands, wrist over wrist, two barrels in one breath
    w = me.weapon; me.weapon, r = drawn(), me.reach_; me.reach_ = 0; me.offhand = drawn(big); X_ = P(sink=3, lean=.1, near=(9, -9), far=(10, -13), feet=F_(8, -7)); yield from me.play(Key(P(sink=2, lean=-.12, near=(-2, -13), far=(3, -15), feet=F_(5, -5), head=(0, 1)), 5, -60, ang2=-60), Key(X_, 3, -9, 2, 'line', ang2=9), Key(X_, 2, -9, ang2=9))
    yield from fire(c, me, m, False, ang=-7, **k); yield from me.play(Key(P(sink=2, lean=-.12, near=(7, -11), far=(9, -13), feet=F_(8, -6)), 3, -40, -back * .3, 'line', ang2=5)); yield from fire(c, me, m, big, ang=5, **k)
    yield from me.play(Key(P(sink=1, lean=-.42, near=(3, -17), far=(5, -19), feet=((9, -3), (-5, 0)), hat=(-1, -3)), 2, -70, -back * .5, 'line', ang2=-75), Key(P(sink=3, lean=-.06, near=(4, -11), far=(6, -13), feet=F_(8, -7)), 6, -60, -back * .5, ang2=-60)); c.dust(me.x + 7 * me.f, me.y, 8, me.f)
    X, Y, U = me.world(me.hand(0)); c.pieces.append(Piece(pistol((0, 0), 0), X, Y - 6, U, -2.9 * me.f, -.3, 1.2, .5, .3, 14, z=-1)); me.weapon, me.reach_ = w, r; me.trail = []
def again(c, me, m, level): me.guns = level; me.offhand = drawn(); me.ang2 = 60
def wall(c, x, y, f=1):                              # the great gun's smoke stands like a wall behind the man who comes out of it
    for i in range(15): c.puff(x + random.uniform(-10, 10), y - 7 + i % 3, 2 + (i % 6) * 5, random.uniform(4, 7) - (i % 6) * .4, 'Wyyb', random.randint(16, 26), vx=(.2 + .12 * (i % 6)) * f, vu=.2, wait=i // 5, z=-3)
def thrown(f, m=1): f.hit(4.6 * m, 0, 2.6, 34, 12, None, 1.5)
def few(n=1, power=2.2, lumps=13, way=1.5):          # of all a blast meets only the first n break, the rest are thrown and come back
    left = [n]
    def h(f):
        if left[0] and not f.big: left[0] -= 1; f.wreck(power, lumps, way)
    return h
LEV = P(sink=1, lean=.04, near=(-7, -8), far=(11, -11), feet=F_(4, -4)); KICK = P(sink=1, lean=-.34, near=(-9, -8), far=(5, -18), feet=((8, -2), (-5, 0)), hat=(-1, -2))
def a_light(level):
    c, me, m, fs = match_stage(level, ((88, 66), (150, 64), (166, 71))[:2 + (level > 1)], 54); fs[0].nears(me, 22); fs[1].nears(me, 30, .3, -2); [f.nears(me, 40, .3, 5) for f in fs[2:]]
    def run():
        yield from me.stand(5); yield from close(c, me); yield from draw_cut(c, me, m); yield from hack(c, me, m)
        if level == 1: yield from shoot(c, me, m)
        elif level == 2: yield from crossed(c, me, m, hit=few(1, 1.6, 11, .8))
        else: yield from gut(c, me, m, (3, 2, 2)); yield from shoot(c, me, m, n=4, power=4, up=2.6); yield from shoot(c, me, m, n=3, power=4, up=3, ang=-6); yield from shoot(c, me, m, True, 12, 4, hit=few()); wall(c, me.x + 14, 66)
        dropped(c, me); yield from me.settle(6); again(c, me, m, level); [f.nears(me, 22 + (20 if level == 1 else 11) * i, 1.5 + .9 * (level > 2), (-2, 7)[i]) for i, f in enumerate(sorted((f for f in fs if not f.hidden), key=lambda f: f.hits)[:2])]
        yield from close(c, me, 28, 1.1); yield from draw_cut(c, me, m, (4, 2, 2, 3), 3)
        if level == 2 and m.n < 2: yield from hack(c, me, m)
        me.offhand = drawn(level == 3); [setattr(f, 'speed', .4) for f in fs]; yield from me.play(Key(LEV, 5, 180, 0, ang2=0)); yield from me.go(-14 + 4 * (level > 2), 1.2, hold=LEV, turn=False); yield from me.go(6 - 2 * (level > 2), .9, hold=LEV)      # levelled while he walks
        if level == 3: yield from fire(c, me, m, True, hit=few()); wall(c, me.x + 15, 66)
        else: yield from fire(c, me, m, pierce=level == 2, hit=few(1, 1.6, 11, .8) if level == 2 else None)
        yield from me.play(Key(KICK, 2, 172, -3 * level, 'line', ang2=-68), Key(P(sink=2, lean=-.05, near=(-8, -7), far=(6, -12), feet=F_(7, -6)), 6, 172, -2 * level, ang2=-50)); dropped(c, me); yield from me.settle(7); again(c, me, m, level); yield from me.stand(10)
    return film(c, run())
def volley(c, me, m, level):                         # heavy: every lit fuse at once; thrown back a step a shot
    k = few(1, 1.8, 11, me.f)
    if m.n == 1: yield from shoot(c, me, m, False, 14, 7, hit=lambda f: thrown(f, me.f))
    elif m.n == 2: yield from crossed(c, me, m, False, 20, hit=k)
    elif m.n > 2: yield from crossed(c, me, m, False, 14, power=3, up=2); yield from shoot(c, me, m, True, 24, 3, hit=few(1, 2.5, 13, 2 * me.f)); wall(c, me.x + 22 * me.f, me.y, me.f)
    dropped(c, me) if me.offhand else None
def about(c, me, m, level, hush=7, doomed=None):                          # heavy held: he lets them close in, then answers all sides at once
    low = P(sink=5, lean=.04, near=(-6, -7), far=(6, -7), feet=F_(8, -8), head=(0, 2)); w, r = me.weapon, me.reach_; me.offhand = drawn(level == 1 and False); me.to = 0
    yield from me.play(Key(low, 6, 178, how='both', ang2=-20))
    for i in range(hush): me.tremble = i > 2; X, Y, U = me.world(m.at(i % m.n)); c.burst('ember', X, Y, U, 1, 1.4, lift=1, life=12); yield
    me.tremble = 0; wide = P(sink=2, lean=0, near=(-12, -11), far=(12, -11), feet=F_(8, -8), tail=5); kill = lambda f: None if f.big else f.wreck(2.4, 8, 1.9 * (1 if f.x > me.x else -1))
    if level == 1:                                   # one: over the shoulder, without a look
        me.dir = 'left'; yield from me.play(Key(P(sink=2, lean=-.1, near=(-9, -8), far=(11, -12), feet=F_(7, -7), tail=8), 3, 176, 0, 'line', ang2=0)); yield from fire(c, me, m, hit=lambda f: thrown(f, -1)); yield from me.play(Key(P(sink=1, lean=-.32, near=(-9, -8), far=(5, -18), feet=((8, -2), (-5, 0))), 3, 176, -7, 'line', ang2=-60), Key(SETA, 7, -58, -5, ang2=-20)); dropped(c, me); me.dir = 'right'; return
    me.weapon, me.reach_ = drawn(), 0; yield from me.play(Key(wide, 3, 180, 0, 'line', ang2=0)); two = (X, Y, U) = me.world(me.tip(9, 0)); n0 = len(c.puffs); c.muzzle(X, Y, U, 0, 1.05, -me.f); thin(c, n0, .5, .7, .6, -1); c.each.append(streak(c, X, Y, U, -me.f, 0)); m.take(); back_ = sorted((f for f in c.foes if not f.hidden and f.x < me.x), key=lambda f: -f.x)[:1]
    [(f.hit(-5, 0, 2, 26, -11, None, 1.7), kill(f)) for f in back_]; yield from fire(c, me, m, hit=None if level == 2 else kill); yield from me.play(Key(P(sink=1, lean=0, near=(-9, -18), far=(9, -18), feet=F_(6, -6), hat=(0, -3)), 3, 235, 0, 'line', ang2=-58), Key(P(sink=3, lean=0, near=(-8, -12), far=(8, -12), feet=F_(7, -7)), 5, 220, ang2=-40))
    if level == 3:                                   # the last between his own boots: it lifts him, the ground goes out to all sides
        me.weapon = None; me.offhand = drawn(True); yield from me.play(Key(P(sink=5, lean=.08, near=(-3, -9), far=(3, -11), feet=F_(9, -9), head=(0, 2)), 7, ang2=88)); m.take(); burst_ring(c, me.x, me.y, 1.25); c.flash = 1; c.stop = 4; c.jolt = 7
        for f in list(c.foes):
            if not f.hidden and abs(f.x - me.x) < 66 and abs(f.y - me.y) < 34: s_ = 1 if f.x > me.x else -1; f.hit(5 * s_, (f.y - me.y) * .1, 4.4, 34, 14 * s_, None, 2); f.wreck(2.6, 12, 1.8 * s_) if not f.big or f is doomed else f.__setattr__('lv', .2 * s_)
        yield from me.play(Key(P(sink=0, lean=-.2, near=(-8, -17), far=(8, -18), feet=((6, 3), (-5, 2)), hat=(0, -5), tail=6), 7, ang2=-60, lift=26), Key(P(sink=0, lean=.05, near=(-8, -15), far=(8, -15), feet=((5, 2), (-5, 0)), hat=(0, -5)), 7, ang2=-30, lift=0, how='into')); c.thud(me.x, me.y, .7); yield from me.play(Key(P(sink=5, lean=.14, near=(2, -4), far=(7, -5), feet=F_(9, -8)), 4, ang2=10))
    me.weapon, me.reach_ = w, r; me.trail = []; me.ang = 200; dropped(c, me)
def burst_ring(c, x, y, R):                          # tongues of fire along the ground, open in the middle where he stands
    t0 = c.t; c.scorch(x, y, 17 * R); c.lit(x, y, 58 * R, 6); c.thud(x, y, 1.2)
    def d(sc, t):
        k = t - t0
        if k > 8: return
        px = {}; r1 = (16, 27, 36, 42, 45, 46, 46, 45, 43)[k] * R; r0 = (4, 9, 16, 24, 31, 36, 39, 41, 41)[k] * R
        for a in range(-round(r1 * 1.3), round(r1 * 1.3) + 1):
            for b in range(-round(r1 * .6), round(r1 * .6) + 1):
                e = math.hypot(a, b * 2.5); th = math.atan2(b * 2.5, a); w = .84 + .3 * abs(math.sin(th * 5.5 + .4)) ** 2 + (soft(a, b * 2, 4) - .5) * .2
                if r0 < e < r1 * w and soft(a + 3, b * 2 + k, 9) > (k - 4) * .16: q = (e - r0) / max(1, r1 * w - r0); px[a, b] = 'W' if q < .4 and k < 3 else 's' if q < .6 and k < 5 else 'o' if q < .85 and k < 7 else 'r'
        sc.flat(Cell(ink(px) if k < 6 else px, True), x, y)
    c.each.append(d); c.burst('ember', x, y, 5, 26, 4.6, lift=1.8, life=26); c.burst('dirt', x, y, 2, 18, 3, lift=3.2, shape='chip', rest=30, glow=False, life=34)
    for a in (.35, 2.6, 3.9, 5.6):                   # smoke stays at four places, each a torn heap low on the ground
        for i, r in enumerate((6, 4.5, 3.5)): c.puff(x + math.cos(a) * 30 * R + (i - .7) * 7, y + math.sin(a) * 13 * R + i % 2, 1 + (i == 0) * 2, r * (.8 + .25 * math.sin(a * 5)), 'Wyyb', 17 - 3 * i, vx=math.cos(a) * 1.4, vu=.12, wait=4, z=-1 if math.sin(a) < 0 else 2)
def a_heavy(level):
    c, me, m, fs = match_stage(level, ((96, 66), (138, 61) if level < 3 else (105, 73), (150, 62))[:level], 62); [f.nears(me, 24 + (13 if level < 3 else 9) * i, .35, (0, -5 if level < 3 else 7, -5)[i]) for i, f in enumerate(fs)]
    def run():
        yield from me.stand(4); yield from close(c, me)
        for g in (draw_cut, hack, gut)[:level]:
            if m.n < level: yield from g(c, me, m)
        yield from volley(c, me, m, level); me.dir = 'right'
        for f in fs:
            if f.x > 176: f.hidden = True
        A, B = Mob(c, 176, 66), Mob(c, -12, 66, dir='right'); A.nears(me, 22, 2 + .7 * (level > 2)); B.nears(me, 27, 1.5); left_ = [f for f in fs if not f.hidden]; [f.nears(me, 40, 1, (-7, 8, 8)[i]) for i, f in enumerate(left_)]
        if level == 3: C = Mob(c, 186, 73); C.nears(me, 27, 2.8, 6)
        yield from me.settle(5); again(c, me, m, level); yield from close(c, me, 26, 1.5, hi=96)
        for g in (draw_cut, hack, gut)[:level]:
            if m.n < level: yield from g(c, me, m, (3, 2, 1, 3) if g is not gut else (3, 2, 3))
        if level == 1: A.nears(me, 52, 1.7)
        yield from about(c, me, m, level, 7 - 4 * (level > 2)); yield from me.settle(6); again(c, me, m, level); yield from me.stand(10)
    return film(c, run())
def a_big(level):
    c, me, m, (G,) = match_stage(level, ((104, 66, True),), 40); G.nears(me, 30, .4)
    def deep(): G.hit(3, stun=30, size=2.4); G.lv += .16; c.stop = 4; c.jolt = 6
    def run():
        yield from me.stand(8); yield from me.go(22, 2); yield from draw_cut(c, me, m); yield from hack(c, me, m)
        yield from crossed(c, me, m, False, 12, power=6); G.way = None; G.stunned = 70; G.lv += .14; c.jolt = 5; c.burst('steel', G.x - 6, G.y + 1, 18, 9, 2.6, 180, 160, lift=2.4, shape='shard', rest=40, streak=0, life=30); dropped(c, me); c.go(reel(G, 34)); yield from me.settle(5)      # two in its breast: it stands open
        yield from me.dash(G.x - me.x - 30, 6); yield from hack(c, me, m, (8, 2, 3, 4), 8, deep); yield from gut(c, me, m, (5, 2, 6)); yield from me.settle(7); again(c, me, m, 2); yield from me.stand(10)
    return film(c, run())
def reel(G, n):                                      # knocked off its guard: it rocks on its feet
    for i in range(n):
        if i % 11 == 0: G.lv += .07 * (1 if i % 22 else -1); G.c.dust(G.x + (8 if i % 22 else -8), G.y, 4, 1 if i % 22 else -1)
        yield
def a_fight(level):
    c, me, m, fs = match_stage(level, ((108, 66), (-4, 68, False, 'right'), (166, 66, True), (-30, 60, False, 'right'), (206, 74)), 52); A, B, G, D, E = fs; A.nears(me, 22, .7); B.nears(me, 30, .8); G.nears(me, 60, .5)
    def run():
        yield from me.stand(4); yield from close(c, me, 28, 2.8, run=True); yield from draw_cut(c, me, m, (4, 2, 2, 3)); yield from hack(c, me, m, (4, 2, 2, 2)); me.dir = 'left'; me.offhand = drawn(); A.nears(me, 26, .9)      # two lit: one for the one behind him
        yield from me.play(Key(LEV, 4, 180, ang2=0)); yield from me.go(-5, 1.2, hold=LEV); yield from fire(c, me, m, hit=lambda f: f.wreck(1.7, 9, -1.4)); yield from me.play(Key(KICK, 2, 180, -3, 'line', ang2=-68), Key(LEV, 3, 180, -2, ang2=-40)); dropped(c, me); me.dir = 'right'; me.offhand = drawn()
        yield from close(c, me, 27); yield from gut(c, me, m, (4, 2, 3)); A.wreck(1.6, 9, .9); G.nears(me, 30, 2.4); yield from me.settle(4); yield from close(c, me, 54, 1.4, hi=86); yield from butt(G, me); yield from taken(c, me)      # a blow taken
        G.way = None; D.nears(me, 24, 1.6, -4); E.nears(me, 22, 2.2, 3); yield from crossed(c, me, m, False, 10, power=6); G.stunned = 14; G.lv += .14; again(c, me, m, 3)      # heavy: both fuses into its breast
        yield from me.dash(min(20, max(8, G.x - me.x - 29)), 6); G.nears(me, 26, 2.2); yield from close(c, me, 27, 1.6, hi=106); yield from draw_cut(c, me, m, (4, 2, 2, 2), 4); yield from hack(c, me, m, (4, 2, 1, 2), 3)
        if m.n < 3: yield from gut(c, me, m, (3, 2, 3))
        yield from about(c, me, m, 3, 3, G); yield from me.settle(7); again(c, me, m, 3); yield from me.stand(10)
    return film(c, run())
# b. the drowned: a cut calls one up behind him, white boy, dark pikeman, broad bosun; his order spends them
def art(text, ax): L = [l for l in text.split('\n') if l.strip()]; return {(x - ax, y - len(L) + 1): c for y, r in enumerate(L) for x, c in enumerate(r) if c not in '. '}
CREW = dict(boy=(art("""
.........W
.nnnn....W
nnnnnn..WW
nyyyyy..Wy
nykyky..o.
.yyyyy.yy.
..ykk..y..
.WWWWWyy..
yWWyWW....
y.WWWW....
y.WWyW....
..nn.nn...
..y..y....
..y..y....""", 4), art("""
..nnnn........
.nnnnnn.......
.nyyyyy.......
.nykyky.......
..ykkk........
yyWWWWyyyoWWWW
..WWyWW...yy..
..WWWWW.......
.nnn.nnn......
yy.....yy.....""", 4)), pike=(art("""
..............W
.............WWW
.............yWy
..............b
....yy........o
...yyyy.......o
..yyyyyy......o
.WyyyyyyW.....o
...kWkW.......o
...WWWW.......o
...WkkW.......o
..nnnnnn......o
.nnbnnnnyyyyyyyo
.nnbnnnn......o
.nnbnnnb......o
.bnbnnn.......o
.ynbnnn.......o
..nnnnnn......o
..nnn.nnn.....o
..bb...bb.....o
..bb...bb.....o
..yy...yy.....o""", 5), art("""
....yy..................
...yyyy.................
..yyyyyy................
.WyyyyyyW...............
...kWkW.................
...WWWW.................
...WkkW.................
..nnnnnn..............W.
.nnbnnyyoooooooooooooyWWW
yynbnnnn..............W.
oonnnnn.................
..nnnnnnn...............
.nnn..nnnn..............
bbb.....bbb.............
yy.......yyy............""", 5)), bosun=(art("""
.....yyyyy.......
....yyyyyyy....WWW
....ykykyyy...WWWWW
....yyyyyyy...WyyoW
....WWWkWWW...Wy.o.
.yyyWWWWWWWyyy...o.
yyyyyWWWWWyyyyy..o.
yyWyyyWWWyyyWyyy.o.
yy.byyyWyyyb.yyyyo.
yyy.byyyyyb...yyyy.
.yy.ggggggg......o.
.yy.nnnnnnn......o.
....nnnnnnn......o.
....nnn.nnn......o.
....bbb.bbb......o.
....bb...bb........
...yyy...yyy.......""", 7), art("""
......yyyyy..........
.....yyyyyyy.........
.....yykykyy....WW...
.....yyyyyyy...WWWW..
..yyyWWWkWWWyyooyWWWW
.yyyyWWWWWWWyyyooWWWWW
yyyyyyWWWWWyyy..yWWWW
yybyyyyWWWyyb..WWWW..
yyy.byyyWyyb....WW...
.....ggggggg.........
.....nnnnnnnn........
....nnnn..nnnn.......
...bbb......bbb......
..yyy........yyy.....""", 8)))
def pool(c, x, y, r=11, n=26):                       # fog that lies on the grass, torn, never higher than a boot
    t0 = c.t; seed = random.randrange(99)
    def d(sc, t):
        k = (t - t0) / n
        if k > 1: return
        R = max(1, r * EASE["out"](min(1, k * 3))); X, Y = (x(), y()) if callable(x) else (x, y)
        sc.flat(Cell({(a, b): 'W' if b < -R * .1 and q < .55 else 'y' for a in range(-round(R), round(R) + 1) for b in range(-round(R * .4), round(R * .4) + 1) for q in (math.hypot(a / R, b / R * 2.5) + (soft(a + seed, b * 2 - t // 3, 7) - .5) * .7,) if q < 1 - k * .45 and kept(a + round(X), b + round(Y), 1.5 - q - k * .9)}, True), X, Y)
    c.each.append(d)
class Sailor(Act):
    def __init__(s, c, me, kind, back, dy): super().__init__(c, {}, me.x - back * me.f, me.y + dy, me.dir); s.kind, s.me, s.back, s.dy = kind, me, back, dy; s.age = 0; s.state = 'wait'; s.lean = 0; s.pace = .13; s.glow = False; c.acts.append(s); pool(c, s.x, s.y, 13); [c.puff(s.x + d, s.y, 3, 4, 'Wyb', 14, vx=d * .07, vu=.1) for d in (-7, 7)]
    @property
    def f(s): return -1 if s.dir == 'left' else 1
    def tick(s):
        s.age += 1
        if s.state != 'wait': return
        s.vx = (s.me.x - s.back * s.me.f - s.x) * s.pace; s.x += s.vx; s.y += (s.me.y + s.dy - s.y) * s.pace; s.dir = s.me.dir; s.lean = max(-.2, min(.2, s.vx * .06 * s.f))
    def cell(s):
        q = CREW[s.kind][s.state == 'strike']; up = EASE['out'](min(1, s.age / 11)); H = -min(y for _, y in q); down = round((1 - up) * (H + 1)); t = s.c.t; bob = s.state == 'wait' and (t + s.back) // 13 % 2; px = {}
        for (x, y), v in q.items():
            Y = y + down + (bob and y < -5)
            if Y > 0 or (Y > -3 and s.state == 'wait' and noise2(x + t // 5, Y, 3) < .4): continue
            px[x - round(Y * s.lean), Y] = 's' if v == 'k' and (s.glow or s.state != 'wait') and y < -8 else v
        out_ = ink(px); return Cell({p: v for p, v in out_.items() if p[1] <= 0} if s.f > 0 else {(-x, y): v for (x, y), v in out_.items() if y <= 0}, True)
    def draw(s, sc):
        if s.hidden: return
        sc.flat(Cell({(x, y): 'W' if (x + s.c.t // 6) % 5 < 2 else 'y' for x in range(-8, 9) for y in range(-1, 3) if (x / 8) ** 2 + (y / 2.2) ** 2 <= 1 and kept(x, y, .62)}, True), s.x, s.y + 1); sc.put(s.cell(), s.x, s.y + 1, lift=s.lift, shadow=False, z=-1)
    def smear(s):                                    # what he strikes with leaves its own mark: a short stab, a long one, a falling arc
        f, X, Y = s.f, s.x, s.y; t0 = s.c.t; k_ = s.kind; tip, up, l, w = dict(boy=(13, 5, 15, 1.8), pike=(23, 6, 26, 1.6), bosun=(16, 8, 0, 0))[k_]
        def d(sc, t):
            k = t - t0
            if k > 3: return
            if l: px = {((tip - l + i) * f, j): 'W' if i > l * .4 else 'y' for i in range(round(k * l * .28), l + 3) for j in range(-2, 3) if abs(j) <= w * (i / l) ** 1.2 and i < l + 3 - abs(j) * 2}
            else: px = {(round((3 + math.cos(a) * r) * f), round(math.sin(a) * r)): 'W' if r > 16 - 2 * (1 - k * .2) else 'y' for n in range(k * 9, 41) for a in (math.radians(-125 + n * 3.4),) for r in (18 - i * .5 for i in range(round(9 * (n / 40) * (1 - k * .15))))}
            sc.put(Cell(ink(px), True), X, Y + 1, lift=up, shadow=False, z=2)
        s.c.each.append(d)
    def storm(s, power=4, pick_=0):                  # runs at a foe of his own, strikes once, is fog again
        live = sorted((f for f in s.c.foes if not f.hidden and (f.x - s.x) * s.f > 0 and not getattr(f, 'meant', 0)), key=lambda f: abs(f.x - s.x)); aim = live[0] if live else None
        if aim: aim.meant = 1
        s.state = 'run'; v = 1.2; x0 = s.x; far = dict(boy=13, pike=25, bosun=18)[s.kind]
        while abs(s.x - x0) < 120 and not (aim and abs(aim.x - s.x) < far):
            v = min(5, v * 1.3); s.x += v * s.f; past = (s.x - s.me.x) * s.f > 12; lane = s.me.y + dict(boy=9, pike=-10, bosun=13)[s.kind]; s.y += ((aim.y + 1 if aim and past else lane) - s.y) * .45; s.lean = .26; s.lift = abs(math.sin(s.x * .22)) * 3
            if s.c.t % 3 == 0: s.c.ghost(s, 'y', 5); s.c.puff(s.x - 5 * s.f, s.y, 2, 2.6, 'Wyb', 9)
            yield
        s.lift = 0; s.lean = 0; s.state = 'strike'; s.x += 4 * s.f; s.smear(); s.c.stop = 2; s.c.jolt = 4 if s.kind == 'bosun' else 2
        if aim: aim.hit(power * s.f, 0, 1.8, 26, 10 * s.f, 12, 1.6); aim.wreck(2, 11, 1.3 * s.f) if not aim.big and (s.kind != 'boy' or s.me.level > 2) else None
        yield from wait(9); s.fade()
    def fade(s):
        q = s.cell(); s.hidden = True; x, y, t0 = s.x, s.y, s.c.t
        s.c.each.append(lambda sc, t: sc.put(Cell({(a + round((t - t0) * (.5 + noise2(b, 1)) * s.f), b): 'W' if v in 'Wy' else 'y' for (a, b), v in q.px.items() if soft(a, b + (t - t0), 5) > (t - t0) * .1}, True), x, y, lift=1 + (t - t0) * .8, shadow=False, z=-1) if t - t0 < 9 else None); pool(s.c, x, y, 10, 14)
KINDS = ('boy', 'pike', 'bosun'); SPOT = ((24, -12), (31, 11), (49, -2))
SETB = P(near=(6, -9), far=(-6, -6), feet=F_(5, -4), lean=-.02)
def crew_stage(level, foes, x=66):
    c = Stage(seed=9 + level); me = Cap(c, x, 66, 'tricorn', level); arm_him(me, level, 'sabre'); me.rest = me.p = SETB; me.restang = me.ang = -78; me.crew = []; return c, me, [Mob(c, *f) for f in foes]
def crew(me): return [q for q in me.crew if q.state == 'wait' and not q.hidden]
def calls(c, me, push=1.2, reach=27, ang=0, up=0, size=1, back=0):
    got = struck(c, me, reach, 13, lambda f: f.hit(push * (1 if f.x > me.x else -1), 0, up, 16, 0, ang or 1, size), back); have = [q.kind for q in me.crew if not q.hidden]
    if got and len(have) < me.level: i = next(i for i in range(3) if KINDS[i] not in have); me.crew.append(Sailor(c, me, KINDS[i], *SPOT[i]))
def lunge(c, me, n=(5, 2, 5), push=1.2):                       # a fencer's long point, the free hand thrown back
    yield from me.play(Key(P(sink=2, lean=-.14, near=(-4, -13), far=(6, -12), feet=F_(3, -8)), n[0], -8, -3), Key(P(sink=4, lean=.3, near=(12, -11), far=(-10, -13), feet=F_(14, -9)), n[1], 2, 11, 'line')); jab(c, me, 30, 0, 'Wyn', 2.2); calls(c, me, push, 36, 3); yield from me.play(Key(P(sink=4, lean=.28, near=(12, -11), far=(-10, -13), feet=F_(14, -9)), n[2], -2, 1))
def wheel(c, me, n=(4, 4, 5), push=1.2):                       # all the way round him, level, the coat after it
    me.to = 1; yield from me.play(Key(P(sink=2, lean=-.05, near=(9, -10), far=(-4, -9), feet=F_(5, -6)), n[0], 40, 0), Key(P(sink=2, lean=.12, near=(9, -12), far=(-9, -11), feet=F_(-6, 8), tail=9, plait=-4), n[1], -318, 5, 'line', True)); calls(c, me, push, 33, 6, back=29)
    yield from me.play(Key(P(sink=2, lean=.08, near=(8, -12), far=(-9, -9), feet=F_(8, -7), tail=5), n[2], -352, 1, 'out', True)); me.ang += 360; me.to = 0; me.trail = []
def hew(c, me, n=(8, 2, 6), push=3.4):                         # both hands over his head, hung, then into the turf
    yield from me.play(Key(P(sink=0, lean=-.3, near=(-3, -22), far=(-1, -20), feet=((7, -4), (-6, 0)), hat=(0, -1)), n[0], -160, 0, 'hang'), Key(P(sink=5, lean=.42, near=(11, -7), far=(9, -6), feet=F_(13, -9)), n[1], 14, 8, 'line', True)); calls(c, me, push, 35, 70, 1.4, 1.8); X, Y, U = me.world(me.tip()); c.gouge(X - 3, me.y + 2, 0, 13); c.thud(X, me.y + 1, .6); yield from me.play(Key(P(sink=5, lean=.4, near=(10, -6), far=(8, -5), feet=F_(13, -9)), n[2], 15))
def glint(c, x, y, up, n=6):
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k < n: r = (2, 5, 7, 5, 3, 1)[k]; sc.put(Cell(ink({**{(a, 0): 'W' for a in range(-r, r + 1)}, **{(0, a): 'W' for a in range(-r, r + 1)}, (1, 1): 's', (-1, -1): 's', (1, -1): 's', (-1, 1): 's'}), True), x, y + 3, lift=up, shadow=False, z=7)
    return d
def raised(c, me, n=7): yield from me.play(Key(P(sink=0, lean=-.1, near=(2, -21), far=(-8, -7), feet=F_(4, -5)), n, -90)); c.each.append(glint(c, *me.world(me.tip()))); [setattr(q, 'glow', True) for q in crew(me)]
SENT = P(sink=3, lean=.34, near=(12, -12), far=(-10, -11), feet=F_(12, -9))
def order(c, me, stay=6):                                    # heavy: the blade up, then at them; each goes for his own
    yield from raised(c, me); yield from wait(2); go = crew(me); [c.go(after(4 * i, q.storm(4.6))) for i, q in enumerate(go)]; yield from me.play(Key(SENT, 3, -4, 5, 'line', True), Key(SENT, stay + 3 * len(go), -2)); yield from me.settle(6)
RANK = dict(boy=(-28, 8), pike=(-3, 14), bosun=(-19, -14))
def rank(c, me, broken=None, walk=14, held=11):                  # light held: they come past him, form up at his point and strike with him, once; they stay
    yield from raised(c, me, 6); go = crew(me)
    for q in go: q.home = (q.back, q.dy); (q.back, q.dy), q.pace = RANK[q.kind], .24
    yield from me.go(walk, 1.1, hold=P(near=(2, -21), far=(-8, -7), sink=1, lean=.05), turn=False); yield from me.play(Key(P(sink=2, lean=-.2, near=(-5, -20), far=(4, -12), feet=F_(4, -8)), 4, -120)); yield from me.play(Key(SENT, 2, 4, 7, 'line', True))
    for q in go: q.state = 'strike'; q.x += 6 * q.f; q.smear()
    calls(c, me, 4.6, 40, 5, 2.6, 2); c.jolt = 4; [(f.hit(4.4 * me.f, 0, 2.8, 30, 12, None, 1.4), broken(f) if broken else None) for f in sorted(ahead(c, 60, 22), key=lambda f: abs(f.x - me.x))]; yield from me.play(Key(SENT, held, 6, 2))
    for q in go: q.state = 'wait'; q.back, q.dy = q.home; q.pace = .1; q.glow = False
@functools.lru_cache(maxsize=None)
def hull_(n):                                        # a longboat seen a little from above: (its far rim and dark inside, its near planks), a high stem with a skull on it
    L = 26 + 9 * n; far, near_ = {}, {}
    for x in range(L):
        k = x / L; up = 10 * max(0, (k - .74) / .26) ** 2 + 4 * max(0, (.14 - k) / .14) ** 1.5; top = round(-8 - up); low = 0 if .1 < k < .82 else -round(8 * (abs(k - .46) - .36) / .18); wide = round(6.5 * max(0, 1 - ((k - .46) / .46) ** 4) ** .6)
        for y in range(top - wide, top): far[x - L + 8, y] = 'y' if y == top - wide else 'o' if y == top - wide + 1 and wide > 3 else 'w' if x % 9 == 4 else 'k' if y > top - wide + 3 else 'n'
        for y in range(top, low + 1):
            q = y - top
            if 1 < q < 6 and L * .3 < x < L * .3 + 5 and noise2(x, y, 2) < .7: continue
            near_[x - L + 8, y] = 'y' if q == 0 else 'o' if q == 1 else 'n' if q % 3 == 0 else 'b' if (x * 5 + q // 3) % 9 else 'g'
    near_.update({(x, y): 'o' if x == 6 else 'u' if x == 5 else 'n' for x in (5, 6, 7) for y in range(-15, -11)})
    for (a, b), v in {(0, 0): 'W', (1, 0): 'W', (2, 0): 'W', (0, 1): 'k', (1, 1): 'W', (2, 1): 'k', (0, 2): 'W', (1, 2): 'W', (2, 2): 'W', (1, 3): 'W', (2, 3): 'W', (-1, 0): 'W', (-1, 1): 'W', (-1, 2): 'y', (0, -1): 'W', (1, -1): 'W'}.items(): near_[a + 6, b - 20] = v
    return far, near_, L
class Boat(Act):                                     # comes up through the ground, runs his line, goes under again
    def __init__(s, c, me, men, x, y): super().__init__(c, {}, x, y, 'right'); s.men, s.me, s.n, s.v, s.up, s.had = men, me, len(men), 0, 0, set(); c.acts.append(s)
    def cell(s):
        far, h, L = hull_(s.n); t = s.c.t; px = dict(ink(far))
        for i, k in enumerate(s.men):                # they sit sunk to the waist between the two rims
            x0 = -L + 17 + i * 12 + (5 if k == 'bosun' else 0); row = round(math.sin(t * .5) * 2); q = CREW[k][0]; top = -min(y for _, y in q); seen = dict(boy=12, pike=16, bosun=14)[k]
            px.update(ink({(x + x0 + row, y + top - seen - 7): 's' if v == 'k' and y + top < 6 else v for (x, y), v in q.items() if y + top < seen and (x < 8 or k == 'bosun')}))
        px.update(ink(h))
        for i in range(s.n): x0 = -L + 21 + i * 11; a = math.radians(58 + 34 * math.sin(t * .5)); [px.update({(x0 + round(-math.cos(a) * r), -8 + round(math.sin(a) * r)): 's' if r < 9 else 'W', (x0 + round(-math.cos(a) * r), -7 + round(math.sin(a) * r)): 'k'}) for r in range(13)]
        d = round((1 - s.up) * 30); return Cell({(x, y + d): v for (x, y), v in px.items() if y + d <= 1 - (noise2(x, t // 3, 6) > .5)}, True)
    def draw(s, sc):
        if not s.hidden: sc.put(s.cell(), s.x, s.y, lift=round(math.sin(s.c.t * .35)), shadow=False, z=0)
    def run(s, far):
        c = s.c; L = hull_(s.n)[2]; X = lambda: s.x - L * .4
        for i in range(12): s.up = EASE['out']((i + 1) / 12); pool(c, X() + random.uniform(-L / 2, L / 2), s.y + random.uniform(-2, 3), 12, 16) if i % 2 == 0 else None; c.jolt = 1; c.burst('dirt', s.x - random.uniform(0, L), s.y, 1, 3, 1.4, lift=2, shape='chip', rest=14, glow=False); yield
        x0 = s.x
        while s.x - x0 < far:
            s.v = min(5.4, s.v * 1.22 + .25); s.x += s.v
            if c.t % 2 == 0: pool(c, s.x - L, s.y + 1, 9, 14); c.burst('turf', s.x + 6, s.y + 1, 2, 3, 2, 200, 70, lift=2.2, shape='leaf', rest=10, glow=False); c.burst('dirt', s.x + 6, s.y + 1, 2, 3, 2, 200, 90, lift=2.6, shape='chip', rest=16, glow=False); c.puff(s.x + 7, s.y + 1, 3, 4, 'WWy', 9, vx=-1.5, vu=.8, z=1)
            for f in near(c, s.x + 6, s.y, 10, 15):
                if id(f) in s.had: continue
                s.had.add(id(f)); f.hit(5.2, (f.y - s.y) * .12, 4.2, 34, 15, 10, 2); c.stop = 2; c.jolt = 6; f.wreck(2.4, 12, 2) if s.n > 1 and not f.big else None
                if f.big: s.v *= .3
            yield
        for i in range(9): s.up = 1 - (i + 1) / 9; s.x += s.v * (1 - i / 9); pool(c, s.x - 10, s.y, 13, 14) if i % 3 == 0 else None; yield
        s.hidden = True
def launch(c, me, far, ride=False, landed=None):                  # heavy held: the blade in the ground, they man a boat; level 3 he stands in its bow
    go = crew(me); yield from me.play(Key(P(sink=0, lean=-.1, near=(5, -20), far=(2, -19), feet=F_(5, -5)), 7, 90, how='both'), Key(P(sink=6, lean=.2, near=(8, -13), far=(6, -12), feet=F_(8, -8), head=(0, 1)), 2, 90, 0, 'into')); c.thud(me.x + 8, me.y, .7); c.jolt = 3; me.hold_ = True
    for q in go: q.fade()
    b = Boat(c, me, [q.kind for q in go], me.x + (14 if ride else -8), me.y - (0 if ride else 13)); c.go(b.run(far)); yield from wait(4 if ride else 12); me.ang -= 0
    if ride:
        me.solid = False; me.z = 2; HEAD = P(sink=2, lean=.3, near=(12, -14), far=(-9, -9), feet=((8, -4), (-6, 0)), tail=8, plait=-4); dx = -4
        yield from me.play(Key(P(sink=0, lean=-.05, near=(2, -21), far=(-8, -12), feet=F_(5, -5)), 8, -90, 6, 'out', lift=12)); g = me.play(Key(HEAD, 5, -8, 0, 'out', True)); on_ = True
        while not b.hidden and b.up > .95:
            next(g, None); me.x = b.x + dx; me.lift = 12 + round(math.sin(c.t * .35)); me.p.tail = 9; yield
        x = me.x; yield from me.play(Key(P(sink=0, lean=-.1, near=(6, -18), far=(-8, -16), feet=((7, 2), (-4, 1)), hat=(0, -4), tail=7), 6, -60, 4, 'out', lift=17), Key(P(sink=5, lean=.2, near=(9, -5), far=(-8, -6), feet=F_(10, -8)), 5, 8, 5, 'into', lift=0)); c.thud(me.x, me.y, .7); landed() if landed else None; me.solid = True; me.z = 0; yield from wait(3)
    else: yield from me.play(Key(SENT, 3, -4, 4, 'line', True), Key(SENT, 16, -2))
CUTS = (lunge, wheel, hew)
def b_light(level):
    c, me, fs = crew_stage(level, ((90, 66), (150, 64), (164, 73))[:2 + (level > 1)], 50); fs[0].nears(me, 26); [f.nears(me, 60 + 14 * i, .3, (-3, 8)[i]) for i, f in enumerate(fs[1:])]
    def run():
        yield from me.stand(5); yield from close(c, me, 30)
        for g in CUTS[:max(2, level)]: yield from g(c, me)
        yield from me.settle(6); [f.nears(me, 46 + 7 * i, 1.4, (-1, 9, -9)[i]) for i, f in enumerate(fs)]; yield from close(c, me, 58, 1.2); yield from rank(c, me, few(1, 1.7, 9, 1.4) if level > 1 else None); yield from me.settle(7); yield from me.stand(10)
    return film(c, run())
def b_heavy(level):
    c, me, fs = crew_stage(level, ((90, 66), (132, 57), (148, 74))[:level], 54); [f.nears(me, 26 + 22 * i, .3, (0, -9, 9)[i]) for i, f in enumerate(fs)]
    def run():
        yield from me.stand(4); yield from close(c, me, 30)
        T = {lunge: (3, 2, 3), wheel: (3, 4, 2), hew: (5, 2, 3)}
        for i, g in enumerate(CUTS[:level]): yield from g(c, me, T[g] if level > 1 else (4, 2, 5), 4.2 if i == level - 1 else 1.2)
        new = [Mob(c, 200 + 14 * i, 66 + (0, -9, 8)[i]) for i in range(level)]; [f.nears(me, 84 + 20 * i, 2.2, (0, -9, 9)[i]) for i, f in enumerate(new)]
        yield from me.settle(3); yield from order(c, me, 4)
        for f in fs:
            if f.x > 160: f.hidden = True
        [f.nears(me, 27 + 22 * i, 2.8, (0, -9, 9)[i]) for i, f in enumerate(new)]; [f.nears(me, 62, 1.2, -5) for f in fs if not f.hidden]
        if me.x > 74: yield from me.go((62 if level < 3 else 46) - me.x, 3.2, True); me.dir = 'right'
        yield from close(c, me, 32, 1.6, hi=78 if level < 3 else 62)
        for g in CUTS[:level]: yield from g(c, me, T[g])
        yield from me.settle(2); yield from launch(c, me, (78, 84, 36)[level - 1], level == 3); yield from me.settle(6); yield from me.stand(10)
    return film(c, run())
def clamber(c, q, G, dx, up, n):                     # they hang on a big one
    q.state = 'run'; q.glow = True; x, y = q.x, q.y
    for i in range(12): k = (i + 1) / 12; q.x, q.y, q.lift = lerp(x, G.x + dx, k), lerp(y, G.y + 1, k), up * k + 44 * k * (1 - k); yield
    G.held_ = True; G.hit(1.4 * q.f, stun=2); G.lv = .1 * (1 if dx < 0 else -1); c.jolt = 3
    for i in range(n): q.x = G.x + dx + G.lean * 9; q.lean = .22 * (1 if dx < 0 else -1) + G.lean; G.lv += .035 * math.sin(i * .55) * (dx < 0); c.dust(G.x, G.y, 4, 1 if i % 2 else -1) if i % 12 == 5 else None; yield
    q.lift = 0; q.fade()
def b_big(level):
    c, me, (G,) = crew_stage(level, ((116, 66, True),), 62); G.nears(me, 30, .4)
    def run():
        yield from me.stand(8); yield from me.go(14, 2); yield from lunge(c, me); yield from wheel(c, me); yield from me.play(Key(SETB, 6, -78, -15)); yield from raised(c, me); G.way = None
        for q, a in zip(crew(me), ((-7, 13), (14, 3))): c.go(clamber(c, q, G, *a, 50))
        yield from me.play(Key(SENT, 3, -4, 5, 'line', True), Key(SENT, 12, -2)); yield from wheel(c, me, (3, 4, 3)); yield from lunge(c, me, (4, 2, 4)); G.lv += .1; yield from hew(c, me, (9, 2, 7)); G.lv += .16; c.stop = 4; c.jolt = 6; yield from wait(3); G.held_ = False; G.vx = 4; yield from me.settle(7); yield from me.stand(10)
    return film(c, run())
def b_fight(level):
    c, me, fs = crew_stage(level, ((104, 66), (150, 60), (-22, 70, False, 'right'), (180, 66, True), (216, 76)), 48); A, B, D, G, E = fs; A.nears(me, 26, .6); B.nears(me, 50, .7, -8); G.nears(me, 78, .7)
    def run():
        yield from me.stand(4); yield from close(c, me, 32, 2.8, run=True); yield from lunge(c, me, (4, 2, 3)); yield from wheel(c, me, (3, 4, 2)); A.nears(me, 44, 1.2, 6); yield from rank(c, me, few(1, 1.7, 9, 1.4), 8, 7); G.nears(me, 30, 2.8); yield from me.settle(4)      # held: one blow of them all
        yield from close(c, me, 56, 1.6, hi=92); yield from butt(G, me); q = crew(me)[-1]; q.fade(); yield from taken(c, me)      # the blow taken costs him a man
        G.nears(me, 44, .9); E.nears(me, 38, 2, 8); D.nears(me, 26, 1.3, 3); [f.nears(me, 60, 1.2, -9) for f in (A, B) if not f.hidden]; yield from lunge(c, me, (4, 2, 2)); yield from order(c, me, 2)      # heavy: each his own
        me.dir = 'left'; yield from close(c, me, 32, 2.4, run=True, lo=58)
        yield from lunge(c, me, (3, 2, 2)); yield from wheel(c, me, (3, 4, 2), 3); D.wreck(1.8, 9, -1.4); me.dir = 'right'; [f.nears(me, 56 + 20 * i, 1.6, (0, -8, 8)[i]) for i, f in enumerate(f for f in (G, A, B, E) if not f.hidden)]; yield from me.settle(3); yield from launch(c, me, 54, True, lambda: (G.hit(4, size=2), G.wreck(2.4, 13, 1.8))); yield from me.settle(6); yield from me.stand(10)
    return film(c, run())
# c. the black flag: its cloth is a net of px that trails what the pole does; the skull fills with every hit
SKULL = ('.WWWWW.', 'WWWWWWW', 'WkkWkkW', 'WkkWkkW', 'WWWkWWW', '.WWWWW.', '.WkWkW.')
class Flag:
    """on his pole or planted; wind (x, y) is where the cloth streams to, full 0..1 how much of the skull is lit"""
    def __init__(s, c, level): s.c, s.level, s.full, s.wx, s.wy, s.L, s.W, s.H = c, level, 0, -1, .4, (28, 30, 33)[level - 1], (15, 20, 23)[level - 1], (11, 11, 13)[level - 1]; s.last = None; s.hot = 0; s.way, s.side, s.seen, s.cloth = 180, 1, -9, ()
    def follow(s, top, still=.2):
        if s.last: vx, vy = top[0] - s.last[0], top[1] - s.last[1]; s.wx += (-vx * .32 - .95 - s.wx) * .3; s.wy += (-vy * .3 + still - s.wy) * .3
        s.last = top; s.hot -= 1
    def streams(s, ang):                             # where to: it turns 25 degrees a frame, and never lies along the pole, edge on
        turn = lambda q: (q + 180) % 360 - 180
        if s.c.t != s.seen: s.seen = s.c.t; s.way += max(-25, min(25, turn(math.degrees(math.atan2(s.wy, s.wx)) - s.way)))
        q = turn(s.way - ang - 180); s.side = (1 if q > 0 else -1) if 60 < abs(q) < 150 else s.side; s.way = s.way if abs(q) > 48 else ang + 180 + 48 * s.side; q = math.radians(s.way); return math.cos(q), math.sin(q)
    def px(s, at, ang, back=8, grow=1.0):
        a = math.radians(ang); u, v = math.cos(a), math.sin(a); out_ = {}
        for i in range(-back * 2, s.L * 2): r = i / 2; out_[at[0] + round(u * r), at[1] + round(v * r)] = 'o' if i % 9 == 0 else 'u'
        for r in range(s.L, s.L + 4): out_[at[0] + round(u * r), at[1] + round(v * r)] = 'W' if r > s.L + 1 else 's'
        for j in (-1, 1): out_[at[0] + round(u * s.L - v * j), at[1] + round(v * s.L + u * j)] = 's'
        wx, wy = s.streams(ang); t = s.c.t; thin_ = u * wy - v * wx; more = max(0, 8 / s.H - abs(thin_)) * (1 if thin_ > 0 else -1); W = max(2, s.W * grow); cloth = {}; n = max(1, math.hypot(s.wx, s.wy))
        for q in range(int(W * 2)):
            i = q / 2; k = i / W; wave = math.sin(i * .52 - t * .55 * min(1.6, n)) * 2.4 * k; dip = math.cos(i * .52 - t * .55 * min(1.6, n))
            for j2 in range(s.H * 2):
                j = j2 / 2; r = s.L - 1 - j; edge = s.H * (.5 if s.level > 1 else .3)
                if k > .72 and (abs(j - s.H / 2) < (k - .72) * 22 if s.level > 1 else (int(j) % 4 < 2 and k > .86)): continue
                if noise2(int(i), int(j), 4) < (k - .8) * 1.2: continue
                x, y = at[0] + u * r + wx * i - wy * wave * .5, at[1] + v * r + wy * i + (wx * -wave if abs(wx) > .3 else wave * .3) + k * k * 2
                x -= wy * (j - s.H / 2) * more * min(1, i / 3); y += wx * (j - s.H / 2) * more * min(1, i / 3)      # over the tip it opens like a fan
                sx, sy = int(i - W * .2), int(j - (s.H - 7) / 2); c = 'n' if dip > .55 else 'k'
                if 0 <= sx < 7 and 0 <= sy < 7 and SKULL[sy][sx if u * wy - v * wx > 0 or True else 6 - sx] == 'W': c = ('W' if dip < .7 else 'y') if (6 - sy) / 7 < s.full or s.hot > 0 else 'b'
                elif s.level == 3 and j in (0, .5, s.H - 1, s.H - .5): c = 'r'
                cloth[round(x), round(y)] = c
        s.cloth = [q for q in ink(cloth) if q not in out_]
        return ink({**out_, **cloth}) if v > -.2 else ink({**cloth, **out_})
class Planted(Act):
    def __init__(s, c, flag, x, y): super().__init__(c, {}, x, y, 'right'); s.flag, s.age, s.lean = flag, 0, 0; c.acts.append(s)
    def tick(s):
        if s.hidden: return                          # torn out, its wind no longer moves the cloth
        s.age += 1; s.flag.follow((s.x + math.sin(s.c.t * .1) * 2, s.y), .15); s.lean *= -.8; s.flag.wx = min(1.2 + .3 * math.sin(s.c.t * .13), -.4 + s.age * .4)
    def cell(s): return Cell({q: v for q, v in s.flag.px((0, 2), -90 + s.lean * 9, 0).items() if q[1] <= 1}, True)
    def draw(s, sc):
        if not s.hidden: sc.flat(Cell({(x, y): 'g' for x in range(-5, 6) for y in range(-1, 3) if abs(x) + abs(y) * 2 < 6}), s.x, s.y); sc.put(s.cell(), s.x, s.y, shadow=False, z=-4)
def hood(foe):                                       # the cloth stays on its head: a rag with two eyes in it
    t0 = foe.c.t; top = -13 if not foe.big else -22
    def d(f):
        px = {}
        for x in range(-7, 8):
            for y in range(0, 10 - abs(x) // 2 + (x * 5 + foe.c.t // 5) % 3): px[x, top + y] = 'n' if (x + y // 3 + foe.c.t // 6) % 5 == 0 else 'k'
        for q, v in {(-3, 3): 'W', (-2, 3): 'W', (2, 3): 'W', (3, 3): 'W', (-3, 4): 'W', (2, 4): 'W', (-1, 6): 'W', (1, 6): 'W'}.items(): px[q[0], top + q[1]] = v
        return px
    foe.over.append(d)
def blind(c, foe):                                   # walks into the others
    r = random.Random(foe.x); goal = [(foe.x + 20, foe.y + 6)]
    def way():
        if c.t % 26 == 0: goal[0] = (foe.x + r.choice((-26, 24, 20)), 66 + r.uniform(-12, 12))
        return goal[0]
    foe.way = way; foe.speed = .9
def gust(c, x, y, r, n=14):                          # one breath of wind along the ground: the grass lies down in a wave that runs out from the pole
    t0 = c.t; R = random.Random(c.t); S_ = [(i * math.tau / 26 + R.uniform(-.1, .1), R.uniform(-5, 3), R.randint(4, 7)) for i in range(26)]
    def d(sc, t):
        k = (t - t0) / n
        if k > 1: return
        px = {}; q0 = 9 + (r - 9) * (1 - (1 - k) ** 1.7)
        for a, o, l in S_:
            q = q0 + o; bx, by = math.cos(a) * q, math.sin(a) * q * .42; f = 1 if bx > 0 else -1
            if k > .7 and int(a * 9) % 3 < (k - .7) * 10: continue
            for i in range(round(l * (1 - k * .3))): px[round(bx + i * f), round(by - max(0, 1.6 - i * .7))] = 'g'; px.setdefault((round(bx + i * f), round(by - max(0, 1.6 - i * .7)) + 1), 'g' if i < 2 else 'l')
        sc.flat(Cell(px, True), x, y)
    c.each.append(d)
def streak_(c, x, y, up, f, l, v, n=13):             # a torn ribbon of wind: thick in front, its tail frays, its head turns up into a hook
    t0 = c.t; w0 = random.uniform(0, 6)
    def d(sc, t):
        k = t - t0
        if k >= n: return
        q = k / n; L = l * min(1, .4 + k / 4) * (1 - max(0, q - .55) * 1.5); px = {}
        for i in range(round(L)):
            u = i / max(1, L); yy = round(math.sin(i * .28 + w0) * 1.3 - (max(0, u - .8) * 5) ** 2 * 3)
            if u < q * .9 and (i // 3) % 2: continue
            px[round(i - L) * f, yy] = 'W'
            if .2 < u < .9: px[round(i - L) * f, yy + 1] = 'W' if .45 < u < .8 and q < .6 else 'y'
            if .45 < u < .8: px[round(i - L) * f, yy + 2] = 'y'
        sc.put(Cell(px, True), x + f * (v * k + 8), y, lift=up + q * 3, shadow=False, z=-2)
    c.each.append(d)
def gale(c, s, level, wide=1.0):                     # while the flag stands: ribbons off the cloth to both sides, waves in the grass, torn blades of it
    R = random.Random(4); n = 0; reach_ = (40, 52, 60)[level - 1] * wide
    while not s.hidden:
        if n % 9 == 0: gust(c, s.x, s.y, reach_, 15)
        if n % (5, 3, 2)[level - 1] == 0: f = 1 if R.random() < .55 else -1; l = R.randint(12, 17) + 3 * level; streak_(c, s.x, s.y + R.choice((-9, -4, 1, 6)), R.randint(2, 20), f, l, (reach_ - l * .4) / 13)
        if level > 1 and n % 5 == 2: f = R.choice((-1, 1)); c.burst('turf', s.x + f * R.randint(10, 24), s.y + R.randint(-6, 7), 2, 2, 2.6, 0 if f > 0 else 180, 30, lift=1.1, shape='leaf', rest=8, glow=False, life=18)
        n += 1; yield
def shadow_skull(c, x, y, t0, n=46):                 # flat on the ground, 60 px wide, it opens from the middle and thins
    def d(sc, t):
        k = t - t0
        if k > n: return
        g = EASE['out'](min(1, k / 9)); px = {}
        for a in range(-40, 41):
            for b in range(-17, 18):
                if math.hypot(a / 40, b / 17) > g: continue
                e = math.hypot(a / 40, b / 17); u_, v_ = a / 23, (b + 2) / 11.5
                bone = math.hypot(u_, v_ * 1.1 + .12) < .92 or (abs(u_) < .56 and .3 < v_ < 1.12 and not (v_ > .8 and int(a + 40) % 6 < 2)); hollow = math.hypot((abs(a) - 9.5) / 6.6, (b + 2) / 3.9) < 1 or (abs(a) < 3 - (b < 4) * 1.4 and 2 < b < 6)
                W_ = bone and not hollow
                if W_: px[a, b] = 'l' if False else None
                elif kept(a + round(x), b + round(y), 1.15 - e * .55 - max(0, k - n + 12) / 12): px[a, b] = 'n' if e < .93 else 'g'
        sc.flat(Cell({q: v for q, v in px.items() if v}), x, y)
    return d
FLY = P(near=(7, -12), far=(9, -17), feet=F_(4, -4))
def bear(me, fl): me.flag = fl; me.weapon = lambda at, ang: held_(fl, at, *me.scr(ang)); me.reach_, me.base, me.tone = fl.L, 13, ('k', 'n', 'r' if fl.level == 3 else 'b'); me.rest = FLY; me.restang = -68; me.trail = []; fl.last = None; fl.wx, fl.wy = -.9, .2
def held_(fl, at, ang, sh): L0 = fl.L; fl.L = max(12, round(L0 * sh)); px = fl.px(at, ang); fl.L = L0; return px
class Bearer:                                        # keeps the cloth streaming behind the pole's end
    def __init__(s, me, flag): s.me, s.flag = me, flag; bear(me, flag); me.c.each.append(s.tick)
    def tick(s, sc, t):
        if s.me.reach_ == s.flag.L: x, y, u = s.me.world(s.me.tip()); s.flag.follow((x * s.me.f, y - u))
def flag_stage(level, foes, x=46):
    c = Stage(seed=20 + level); me = Cap(c, x, 68, 'tricorn', level); fl = Flag(c, level); Bearer(me, fl); me.p = FLY; me.ang = -68; return c, me, fl, [Mob(c, *f) for f in foes]
def fills(c, me, fl, push=2, reach=36, dy=14, up=0, wrap=False, back=0, ang=0, size=1):
    got = struck(c, me, reach, dy, lambda f: f.hit(push * (1 if f.x > me.x else -1), 0, up, 16, 0, ang or 1, size), back)
    if got: fl.full = min(1, fl.full + (.5, .34, .26)[fl.level - 1]); fl.hot = 4
    if got and wrap and not got[0].big and not got[0].hidden: hood(got[0]); blind(c, got[0])
def mow(c, me, fl, n=(6, 3, 4), wrap=False):         # level across, both hands, the cloth after it like a wing
    a = me.ang; yield from me.play(Key(P(sink=0, lean=-.04, near=(1, -22), far=(5, -19), feet=F_(4, -5)), 3, max(-128, a - 66)))
    for i, _ in enumerate(me.play(Key(P(sink=2, lean=-.12, near=(-8, -12), far=(-3, -14), feet=F_(3, -8)), max(4, n[0] - 3), -188, -1))): me.to = i > 1; yield
    me.ang += 360; me.trail = [(*q[:4], q[4] + 360, *q[5:]) for q in me.trail]; yield from me.play(Key(P(sink=3, lean=.26, near=(9, -12), far=(4, -12), feet=F_(11, -8)), n[1], 6, 7, 'line', True)); fills(c, me, fl, 2, wrap=wrap, ang=6); yield from me.play(Key(P(sink=3, lean=.2, near=(8, -13), far=(3, -13), feet=F_(11, -8)), n[2], -26, 1, 'out', True)); me.to = 0
def lift_(c, me, fl, n=(3, 3, 5), wrap=True):        # out of the low end up over his shoulder: the cloth goes over the foe's head
    yield from me.play(Key(P(sink=4, lean=.2, near=(6, -8), far=(-1, -9), feet=F_(9, -8)), n[0], 8, 1), Key(P(sink=1, lean=-.02, near=(6, -18), far=(0, -14), feet=((9, -1), (-7, 0))), 1, -20, 1, 'line', True)); fills(c, me, fl, 1.2, 41, wrap=wrap, ang=-70); yield from me.play(Key(P(sink=1, lean=-.02, near=(6, -18), far=(0, -14), feet=((9, -1), (-7, 0))), n[1] - 1, -84, 2, 'line', True)); yield from me.play(Key(P(sink=0, lean=-.16, near=(0, -19), far=(-5, -14), feet=((8, -1), (-7, 0))), n[2], -118, 0, 'out', True))
def lance(c, me, fl, n=(6, 2, 6), go=13, wrap=False, push=3.4):
    yield from me.play(Key(P(sink=2, lean=-.15, near=(-7, -10), far=(4, -12), feet=F_(3, -8), elbow=-1), n[0], -5, -3), Key(P(sink=4, lean=.4, near=(9, -11), far=(3, -11), feet=F_(14, -10)), n[1], 0, go, 'line')); jab(c, me, 34, 0, 'Wyn', 2.4); fills(c, me, fl, push, 44, wrap=wrap, up=1.2, size=1.5); yield from me.play(Key(P(sink=4, lean=.36, near=(9, -11), far=(3, -11), feet=F_(14, -10)), n[2], -1, 2))
def whirl(c, me, fl, turns=1, hit=None, lead=4, first=None):     # over his head and round, the whole cloth open, the coat turning with it
    me.to = 1; yield from me.play(Key(P(sink=3, lean=0, near=(4, -15), far=(-2, -15), feet=F_(6, -7)), lead, 30, 0, 'line', True)); a = me.ang; n = 8
    for k in range(turns):
        for i in range(n):
            q = i / n; me.play_ = None; yield from me.play(Key(P(sink=1 + 2 * (i % 4 > 1), lean=.06 * math.cos(q * math.tau), near=(3 * math.cos(q * math.tau), -22), far=(-3 * math.cos(q * math.tau), -20), feet=F_(7 * math.cos(q * math.tau) + 1, -7 * math.cos(q * math.tau)), tail=7), 1, a - 360 * (k + (i + 1) / n), 1 if k == 0 else .5, 'line', True))
            if i == n - 2 and k < turns - 1 and first: first()
            if i == n - 2 and k == turns - 1: hit() if hit else fills(c, me, fl, 2.4, 40, 16, 1, back=38, ang=5); gust(c, me.x, me.y, 40, 10)
    me.ang = a; yield from me.play(Key(P(sink=3, lean=.12, near=(7, -13), far=(1, -13), feet=F_(9, -8)), 4, a - 34, 1, 'out', True)); me.to = 0
def torn(c, x, y, l=10, way=-1, life=30):            # what his run or the pole does to the turf: grass laid flat, a few clods, uneven, soon up again
    t0 = c.t; R = random.Random(round(x * 13) + t0); S_ = [(R.uniform(-l, l) * R.uniform(.3, 1), R.randint(-3, 3), R.randint(2, 4), R.random(), R.uniform(.35, 1) * life) for _ in range(round(l * .9))]
    def d(sc, t):
        px = {}
        for a, b, n, q, end in S_:
            k = (t - t0) / end
            if k >= 1: continue
            n = n if k < .6 else n - 1; a = round(a)
            for i in range(n): px[a + i * way, b - (i > 1)] = 'g'
            if q < .3 and k < .7: px[a, b] = 'w'; px[a - way, b] = 'w' if q < .15 else 'g'; px[a, b + 1] = 'g'
        sc.flat(Cell(px), x, y) if px else None
    c.each.append(d)
def charge(c, me, fl, far, level):                   # light held: he runs with the colours up, the point before him; the farther, the harder
    arms = P(sink=2, near=(3, -10), far=(8, -12), lean=.34); yield from me.play(Key(P(sink=3, lean=.1, near=(-2, -11), far=(5, -13), feet=F_(5, -7)), 6, -20), Key(P(sink=2, lean=.24, near=(3, -10), far=(8, -12), feet=F_(7, -7)), 3, -5)); had = set()
    for i, _ in enumerate(me.go(far, 2.8 + .5 * level, True, arms, False)):
        if i % 4 == 0: torn(c, me.x - 5, me.y + 1, 7); c.burst('turf', me.x - 6, me.y, 1, 4, 2, 180, 60, lift=1.6, shape='leaf', rest=14, glow=False)
        for f in ahead(c, 40, 16):
            if id(f) in had: continue
            had.add(id(f)); f.over = []; f.hit(5.4, (f.y - me.y) * .14, 2.2, 28, 12, 4, 1.8); c.stop = 2; c.jolt = 4; fl.full = 1; fl.hot = 5; f.wreck(2.1, 11, 1.7) if level > 1 and len(had) == 1 and not f.big else None
        yield
    yield from me.play(Key(P(sink=4, lean=-.18, near=(1, -10), far=(6, -14), feet=((10, -1), (-6, 0)), hat=(1, 0)), 7, -30, 8)); c.dust(me.x + 8, me.y, 9, 1); torn(c, me.x + 7, me.y + 1, 9, 1)
def plant(c, me, fl, level):                         # heavy: into the ground, both hands, his weight on it
    yield from me.play(Key(P(sink=0, lean=-.1, near=(4, -21), far=(6, -17), feet=F_(5, -5)), 8, -90), Key(P(sink=5, lean=.24, near=(8, -9), far=(6, -6), feet=F_(9, -6)), 3, -90, 3, 'into')); me.weapon = None; me.reach_ = 0; fl.last = None; fl.wx, fl.wy = -.4, .5; s = Planted(c, fl, me.x + 9, me.y + 1); s.lean = 1; c.thud(s.x, s.y, 1.1); c.stop = 2; c.jolt = 5; c.go(gale(c, s, level)); return s
def driven(f, x, level, far=38):                     # its wind: the first gust throws them back to where it ends; there they lean into it and slide on the spot
    r = random.randrange(16); w = 1 if f.x > x else -1
    def way():
        d = abs(f.x - x); f.dir = 'left' if w > 0 else 'right'; f.steps += 1; n = f.c.t + r
        if d < far - 1: f.vx += .5 * w; f.lv += .022 * w; f.c.dust(f.x, f.y, 4, w) if n % 5 == 0 else None
        elif d > far + 5: return x + w * far, f.y
        else: f.lv -= .012 * w; f.vx += (.42 if n % 16 < 4 else -.13) * w; f.c.dust(f.x + 4 * w, f.y, 3, w) if n % 16 == 2 else None
    f.way = way; f.speed = .5
def tear(c, me, fl, s, level, on):                   # out again with the turf on it, and down on them
    me.weapon = None; me.reach_ = 0; me.dir = 'right'; yield from me.play(Key(P(sink=5, lean=.14, near=(s.x - me.x, -8), far=(s.x - me.x - 2, -5), feet=F_(8, -5)), 6)); s.hidden = True; bear(me, fl); me.ang = -90; clods(c, s.x, s.y)
    yield from me.play(Key(P(sink=0, lean=-.24, near=(-2, -21), far=(3, -20), feet=((8, -3), (-6, 0)), hat=(0, -1)), 4, -128, 0, 'out', True), Key(P(sink=5, lean=.4, near=(10, -11), far=(5, -10), feet=F_(13, -9)), 2, -4, 9, 'line', True)); on(); c.jolt = 6; c.stop = 3; X, Y, U = me.world(me.tip()); c.thud(X - 5, me.y + 1, .8); torn(c, X - 6, me.y + 2, 13, 1); yield from me.play(Key(P(sink=5, lean=.36, near=(9, -10), far=(4, -9), feet=F_(13, -9)), 7, 2))
def clods(c, x, y): c.burst('dirt', x, y, 1, 14, 2.2, lift=3, shape='chip', rest=30, glow=False); c.burst('turf', x, y, 1, 9, 2.4, lift=2.4, shape='leaf', rest=24, glow=False); c.floor(Cell({(a, b): 'w' for a in range(-3, 4) for b in range(-1, 2) if abs(a) + abs(b) * 2 < 4}), x, y); c.jolt = 5
def hoisted(c, me, fl, s, level, fs, n=22, doomed=None):          # heavy held: he keeps his fist on the pole, the cloth climbs and opens, nothing comes near; let go: round
    me.dir = 'right'; me.weapon = None; me.reach_ = 0; [(setattr(f, 'stunned', 0), driven(f, s.x, level, min(47, max(36, abs(f.x - s.x) + 10)))) for f in fs if not f.hidden]; yield from me.play(Key(P(sink=2, lean=.02, near=(s.x - me.x, -17), far=(s.x - me.x - 1, -12), feet=F_(7, -5), tail=3), 6)); live = [f for f in fs if not f.hidden]; L0, W0 = fl.L, fl.W; fl.hot = 0
    if level == 3: fl.full = 1; c.each.append(shadow_skull(c, s.x + 8, 70, c.t, n + 12)); c.jolt = 4
    for i in range(n):
        fl.W = W0 + round(6 * ease(i / 9)); fl.L = L0 + round(3 * ease(i / 9)); fl.hot = 2; me.p.tail = 5 + 3 * math.sin(i * .6)
        for f in live:
            if level < 3 or f.big: f.stunned = 0; f.lean = max(-.26, min(.26, f.lean))
            else: f.stunned = 0; f.vx *= .3; f.held_ = True; f.sq = lerp(1, .7, min(1, i / 5)); f.tint = {'o': 'u', 'y': 'b', 'W': 'y', 's': 'o'}
        yield
    fl.W, fl.L = W0, L0; s.hidden = True; bear(me, fl); me.ang = -90; clods(c, s.x, s.y)
    def round_():
        doomed.wreck(2.4, 13, 1.6) if doomed and not doomed.hidden and abs(doomed.x - me.x) < 60 else None; breaks = few((0, 1, 2)[level - 1], 2.3, 10, 1.5)
        for f in sorted(live, key=lambda f: abs(f.x - me.x)):
            if f.hidden or abs(f.x - me.x) > fl.L + fl.W * .5 + 13: continue
            w = 1 if f.x > me.x else -1; f.held_ = False; f.tint = None; f.over = []; f.sq = 1; f.way = None; f.hit((3, 4, 5)[level - 1] * w, 0, 3.4, 32, 13 * w, 8, 2); breaks(f)
        c.stop = 3; c.jolt = 6
    def first():                                     # the first turn beats them flat where they kneel, the second lifts them
        for f in live:
            if not f.hidden and abs(f.x - me.x) < fl.L + fl.W * .5 + 13: f.hit(.8 if f.x > me.x else -.8, stun=8, size=.8); f.tint = None; f.held_ = True; f.sq = .5
        c.stop = 1; c.jolt = 3
    yield from whirl(c, me, fl, 1 + (level == 3), round_, 3, first)
def blade_on(me, level): me.flag = None; w, L = pick(level, 'hanger'); me.weapon = lambda at, ang: w(at, *me.scr(ang)); me.reach_, me.base, me.tone = L, 4, ('W', 'y', 'b'); me.rest = P(near=(5, -7), far=(-5, -6), feet=F_(4, -4), lean=.03); me.restang = -50; me.ang = -100
def quick(c, me, fl, k):                             # his own steel, short and fast while the flag stands
    yield from (me.play(Key(P(sink=2, lean=.05, near=(1, -17), far=(-6, -7), feet=F_(6, -6)), 2, -110), Key(P(sink=3, lean=.3, near=(10, -9), far=(-8, -8), feet=F_(10, -8)), 2, 16, 4, 'line', True)) if k % 2 == 0 else me.play(Key(P(sink=3, lean=.2, near=(3, -6), far=(-6, -7), feet=F_(7, -7), elbow=-1), 2, 40), Key(P(sink=2, lean=.2, near=(10, -14), far=(-8, -8), feet=F_(10, -8)), 2, -50, 3, 'line', True)))
    for f in ahead(c, 25, 12)[:2]: f.hit(1.1, 0, 0, 12, 0, 50 if k % 2 == 0 else -40); fl.full = min(1, fl.full + .15); fl.hot = 3; c.jolt = 1
    yield from wait(2)
def c_light(level):
    c, me, fl, fs = flag_stage(level, ((90, 67), (146, 61), (156, 76)), 44); fs[0].nears(me, 32); fs[1].nears(me, 56, .3, -6); fs[2].nears(me, 60, .3, 7)
    def run():
        yield from me.stand(8); yield from mow(c, me, fl)
        if level > 1: yield from lift_(c, me, fl)
        if level > 2: yield from whirl(c, me, fl)
        yield from lance(c, me, fl, wrap=level == 1); yield from me.settle(8); yield from me.stand(6); yield from charge(c, me, fl, max(20, 116 - me.x), level); yield from me.settle(7); yield from me.stand(10)
    return film(c, run())
def c_heavy(level):
    c, me, fl, fs = flag_stage(level, ((98, 61), (110, 75), (-8, 68, False, 'right')), 58); fs[0].nears(me, 32, .4, -6); fs[1].nears(me, 38, .4, 7)
    def run():
        fl.full = .2; yield from me.stand(6); yield from mow(c, me, fl, (5, 3, 3)); s = yield from plant(c, me, fl, level); [driven(f, s.x, level, 37) for f in fs]; blade_on(me, level); yield from me.play(Key(me.rest, 4, -60)); yield from me.go(max(4, min(f.x for f in fs[:2]) - 22 - me.x), 2.6, True, me.rest, False)
        for k in range((3, 4, 4)[level - 1]): yield from quick(c, me, fl, k)
        yield from me.settle(3); yield from me.go(s.x - 9 - me.x, 2.8, True, me.rest, True); yield from tear(c, me, fl, s, level, lambda: [f.hit(3.6, 0, 2.6, 28, 11, 60, 1.8) for f in ahead(c, 48, 16)]); yield from me.settle(6)
        fs.append(Mob(c, 182, 66)); fs[2].nears(me, 34, 1.7); [f.nears(me, 34 + 10 * i, 1.3, (-7, 8)[i]) for i, f in enumerate(fs[:2])]; fs[3].nears(me, 40, 1.7); yield from me.go(88 - me.x, 2.2) if me.x > 92 else me.stand(6); me.dir = 'right'; s = yield from plant(c, me, fl, level); yield from hoisted(c, me, fl, s, level, fs); yield from me.settle(7); yield from me.stand(10)
    return film(c, run())
def c_big(level):
    c, me, fl, (G,) = flag_stage(level, ((104, 67, True),), 40); G.nears(me, 38, .4); boot = P(sink=1, lean=-.3, near=(-4, -13), far=(2, -15), feet=((14, -9), (-3, 0)))
    def run():
        yield from me.stand(8); yield from me.go(14, 1.8); yield from mow(c, me, fl); yield from lift_(c, me, fl, wrap=False); hood(G); G.way = None; c.go(groping(G, me)); yield from me.settle(4); yield from me.dash(9, 5); yield from lance(c, me, fl, (6, 2, 5), 7, push=5); G.lv += .1
        yield from me.play(Key(P(sink=3, lean=-.05, near=(-6, -11), far=(0, -14), feet=((4, -4), (-5, 0))), 6, -104), Key(boot, 2, -112, 5, 'line')); G.hit(6, stun=28, size=2.2); G.lv += .14; G.vx = 5; c.stop = 4; c.jolt = 6; G.over = []; yield from me.play(Key(boot, 6, -112)); yield from me.settle(7); yield from me.stand(10)
    return film(c, run())
def groping(G, me):                                  # blind: it turns, runs its horn at nothing
    for k in range(3):
        G.dir = 'right' if k % 2 == 0 else 'left'; G.lv += .06 * G.f; yield from wait(4); x = G.x
        for i in range(5): G.x += (1.6 if k < 2 else .4) * G.f; G.steps += 2; yield
        G.c.dust(G.x, G.y, 6, -G.f)
    G.dir = 'left'
def c_fight(level):
    c, me, fl, fs = flag_stage(level, ((104, 64), (132, 70), (180, 67, True), (-26, 72, False, 'right'), (-44, 61, False, 'right')), 36); A, B, G, D, E = fs; A.nears(me, 34, .6, -4); B.nears(me, 30, .3, 3); G.nears(me, 80, .7)
    def run():
        yield from me.stand(4); yield from charge(c, me, fl, 34, 1); A.nears(me, 60, 1, -6); yield from me.settle(2); B.speed = .9; yield from close(c, me, 36, 1.5, hi=86); yield from mow(c, me, fl, (4, 3, 3)); yield from lift_(c, me, fl); G.nears(me, 38, 2.6); yield from me.settle(4)      # one walks blind
        yield from meet(lambda: G.x - me.x < 56, 24); yield from butt(G, me); yield from taken(c, me, 24); D.nears(me, 32, 1.7, 3); yield from lance(c, me, fl, (4, 2, 3), 7); s = yield from plant(c, me, fl, 3); [driven(f, s.x, 3, 40) for f in (A, B)]; G.nears(me, 26, .3); D.nears(me, 38, 1.9, 5); E.nears(me, 44, 2, -6); blade_on(me, 3); yield from me.play(Key(me.rest, 3, -60)); yield from me.go(max(4, G.x - me.x - 24), 2.8, True, me.rest, False)
        for k in range(3): yield from quick(c, me, fl, k)
        yield from me.dash(s.x - 9 - me.x, 5) if me.x - s.x > 8 else me.go(min(-1.5, s.x - 9 - me.x), 2.8); me.dir = 'right'; [f.nears(me, 34, 1.4, d) for f, d in ((A, -6), (B, 9))]; D.nears(me, 27, 2, 5); E.nears(me, 34, 2, -7); yield from hoisted(c, me, fl, s, 3, fs, 19, G); yield from me.settle(7); yield from me.stand(10)
    return film(c, run())
SCENES = {n: globals()[n] for n in (f'{s}_{k}' for s in 'abc' for k in ('light', 'heavy', 'big', 'fight'))}
