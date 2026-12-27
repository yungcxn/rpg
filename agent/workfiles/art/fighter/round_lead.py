# round_lead.py: what set b, Sticking, is made of: a palm laid on a shell stays on it, one torn ribbon from the palm to the shell, joined at both ends on every frame.
# Tie: one foe on one palm, led round him by an angle (0 right of him, 90 before him, 180 left, 270 behind), a distance and a height; the pose follows the angle
from round_play import *
from round_hold import *
T3 = dict(view='down', front=(1, 1, 1, 1))
B = dict(
    lay=S['lay'], r=S_(lean=.06, near=(20, -5), far=(-14, -6), feet=((-12, 0), (9, 0))),
    fr=S_(lean=.03, near=(15, -4), far=(17, -13), feet=((-12, 0), (10, 0)), elbow=(1, .5), **T3), fl=S_(lean=-.02, near=(-13, -3), far=(17, -12), feet=((-12, 0), (10, 0)), elbow=(-.6, .5), **T3),
    l=S_(lean=-.05, near=(-20, -9), far=(16, -11), feet=((-12, 0), (10, 0)), elbow=(-.4, .5), **T3), bl=S_(near=(-17, -14), far=(16, -10), elbow=(-.6, .6), view='up', front=(0, 1, 0, 0)), br=S_(near=(17, -14), far=(-15, -8), elbow=(.6, -.6), view='up', front=(0, 1, 0, 0)),
    # one on each palm: near is the left of the view, far the right
    two=S_(near=(-20, -9), far=(20, -9), elbow=(-.4, .4), feet=((-13, 0), (11, 0)), sink=-8, **T3), arch=S_(near=(-13, -20), far=(13, -20), elbow=(-.6, .6), feet=((-12, 0), (10, 0)), sink=-10, **T3), shut=S_(lean=.12, sink=-7, near=(20, -4), far=(20, -13), feet=((-15, 0), (10, 0)), elbow=(1, -.6)),
    over=S_(lean=-.04, near=(-5, -24), far=(15, -9), feet=((-12, 0), (9, 0)), elbow=(-.5, .6), sink=-10, **T3), slam=S_(lean=.26, sink=-5, near=(20, -1), far=(-16, -12), feet=((-17, 0), (10, 0)), hands=('palm', 'open'), knee=(-.2, -1)),
    down=S['down'].but(sink=-8, lean=.08, near=(24, 9), far=(-17, -13), feet=((-18, 0), (14, 0)), knee=(-.3, -1)),
    inch=S_(lean=.05, near=(20, -9), far=(-10, -7), feet=((-14, 0), (9, 0)), hands=('palm', 'fist')), inch_=S_(lean=.1, near=(21, -9), far=(-10, -8), feet=((-14, 0), (9, 0)), hands=('palm', 'fist')),
    # drawn in: he leans away from it, legs wide, both arms long, the foe an arm's length off
    draw=S_(lean=-.14, sink=-4, near=(24, -8), far=(23, -15), feet=((-19, 0), (13, 0)), elbow=(1, -1), knee=(-.8, -.3)), pull=S_(sink=-3, near=(-24, -8), far=(24, -8), elbow=(-.4, .4), feet=((-17, 0), (15, 0)), hands=('palm', 'palm'), **T3), top=S_(lean=.06, sink=-10, near=(21, -16), far=(-15, -10), feet=((-15, 0), (12, 0)), elbow=(-.6, -1), hands=('palm', 'open')), flat_=S_(lean=.08, sink=-9, near=(24, 11), far=(-17, -16), feet=((-19, 0), (15, 0)), knee=(-.3, -1), hands=('palm', 'open')),
    under=S_(lean=.12, sink=-6, near=(20, 11), far=(-15, -10), feet=((-17, 0), (12, 0)), knee=(-.3, -1), hands=('palm', 'open')), lift=S_(lean=.04, sink=-11, near=(17, -23), far=(-15, -6), feet=((-15, 0), (10, 0)), elbow=(1, -1), hands=('open', 'open')),
    both=S_(sink=-6, near=(-21, -8), far=(21, -8), elbow=(-.3, .3), feet=((-15, 0), (13, 0)), hands=('palm', 'palm'), **T3), out=S_(lean=.16, sink=-4, near=(23, -6), far=(-17, -14), feet=((-19, 0), (12, 0)), hands=('palm', 'open')), up=S_(lean=.16, sink=-10, near=(15, -21), far=(11, -17), feet=((-14, 0), (8, 0)), elbow=(1, 1), hands=('open', 'open')))
SECT = ((0, 'r'), (55, 'fr'), (115, 'fl'), (180, 'l'), (235, 'bl'), (305, 'br'), (360, 'r'))
def led(a):                                         # the pose that holds a foe at angle a
    a %= 360
    for (p, m), (q, n) in zip(SECT, SECT[1:]):
        if p <= a <= q: return B[m].mix(B[n], (a - p) / (q - p))
class Tie:                                          # one foe on one palm. a, r, up: where he leads it; the foe comes after on a spring and swings a little past where his hand stops
    def __init__(s, me, f, n=0, a=None):
        s.me, s.f, s.n, s.t, s.off, s.stage, s.rut = me, f, n, 0, 0, 1, None; s.a = s.fa = (0 if f.x > me.x else 180) if a is None else a; s.r = s.fr = abs(f.x - me.x); s.up = s.fu = 0; s.va = s.vr = s.vu = 0; s.strain = 0; s.club = False; s.stiff = 0; s.w = 3; s.bow = 0; f.grip = True; f.way = None; f.tok = object(); f.stunned = 0; s.hits = 0; s.x0 = f.x; s.k = .34; me.ties.append(s); s.free = False
    def spring(s, v, p, t): v = (v + (t - p) * s.k) * .6; return v, p + v
    def tick(s):
        f, me = s.f, s.me; s.t += 1
        if s.off: s.off += 1
        if s.free or f.hidden: return
        s.va, s.fa = s.spring(s.va, s.fa, s.a); s.vr, s.fr = s.spring(s.vr, s.fr, s.r); s.vu, s.fu = s.spring(s.vu, s.fu, s.up); t = math.radians(s.fa); x, y = me.x + s.fr * math.cos(t), me.y + s.fr * RY * math.sin(t); dx, dy = x - f.x, y - f.y; f.x, f.y, f.lift = x, y, max(0, s.fu); v = math.hypot(dx, dy)
        if s.strain:                                 # it runs, away from him, digs in and stays where it is: two torn ruts, clods behind it
            f.stunned = 0; f.dir = 'right' if f.x > me.x else 'left'; f.way = (0, 0); f.steps += 2; f.lean = .26 * f.f + .06 * math.sin(s.t * 1.9); f.turn = 0; f.y += (s.t % 4 < 2) * 1 - .5
            if s.rut is not f.tok: s.rut = f.tok; ruts(me.c, f, f.f, s.n, lambda: s.strain and not s.free)
            if s.t % 3 == 0: me.c.burst('dirt', f.x - 6 * f.f, f.y, 1, 3, 1.8, 180 if f.f > 0 else 0, 50, lift=1.6, shape='chip', rest=8, life=16, glow=False)
            if s.t % 3 == 1: draws(me.c, me, f, s.stage)
        elif v > 1.2 or f.lift > 2: f.stunned = 12; f.turn = clamp(dx * 3, -28, 28) if f.lift < 6 else f.turn + clamp(dx * 2, -18, 18); f.lean = clamp(-dx * .05, -.3, .3)
        else:
            f.turn *= .5; f.lean *= .6; f.stunned = 0; f.way = (0, 0); f.steps += (s.t % 2)
            if not f.big: f.dir = 'left' if f.x > me.x else 'right'
        if f.lift < 2 and v > .9: me.tracks.append((f.x - (4 if dx > 0 else -4), f.y + 1, me.c.t, s.t)); 
        if f.lift < 2 and v > 3 and s.t % 2: me.c.burst('dirt', f.x, f.y, 1, 2, 1.6, math.degrees(math.atan2(-dy, -dx)), 60, lift=1.4, shape='chip', rest=8, life=16, glow=False)
        if s.club and v > 2.5:
            for o in me.c.foes:
                if o is f or o.hidden or o.grip or getattr(o, 'done', 0) or abs(o.x - f.x) > 17 or abs(o.y - f.y) > 11 or abs(o.lift - f.lift) > 15: continue
                s.hits += 1; w = 1 if (dx if abs(dx) > 1.5 else o.x - me.x) > 0 else -1; clack(me.c, me.level, (f.x + o.x) / 2, max(f.y, o.y), 11 + f.lift * .5, w); halt(me.c, 2); me.c.jolt = 3; toss(me.c, o, w * (2.9 - s.hits % 2 * 1.1), 2.6 + s.hits % 2 * 1.3, 17, clamp(dy * .2, -.5, .5))
    def draw(s, sc, t):                              # the print on the shell, turned with it; the line from the palm to it when the palm is off it
        f, me = s.f, s.me
        if s.off > 6 or f.hidden or s.t < 2: return
        l = me.level; m = me._m or me.man(); h = m.handat[s.n]; H = (me.x + me.f * h[0], me.y - me.lift + h[1]); px, py = (-3 * f.f, 1) if not f.big else (0, -1); a = math.radians(f.turn); ca, sa = math.cos(a), math.sin(a); C = (f.x + px * ca - py * sa, f.y - f.lift - f.high * f.sq + px * sa + py * ca + f.lean * 2); d = 1 if C[0] > H[0] else -1; z = max(f.y, me.y if f.y > me.y - 3 else 0) + .8
        L = abs(f.x - H[0]) - f.w if abs(f.y - me.y) < 9 else math.dist(H, C) - f.w
        p = hand(l, d, round(f.turn / 15) * 15, min(1, (s.t - 1) / 3), t); X, Y = round(C[0]), round(C[1])
        sc.put(Cell({(x + X, y + Y - round(f.y + .3)): v for (x, y), v in p.items()}, True), 0, round(f.y + .3), shadow=False, z=.6)
        if (L < 6 or f.sq < .7) and not s.off or getattr(s, 'mute', False): return
        v = math.hypot(s.vr, math.radians(s.va) * s.fr); sag = 0 if s.strain else clamp(5 - v * .7, 0, 5) * (abs(C[1] - H[1]) < 24); q = line(l, (H[0] + d * 2, H[1]), C, sag, t, a=min(1, s.off / 5), tight=bool(s.strain))
        q = {(x, y): c for (x, y), c in q.items() if not (abs(x - me.x) < 11 and y > me.y - me.lift - 17)}      # never before his lap or his legs
        sc.put(Cell({(x, y - round(z)): c for (x, y), c in q.items()}, True), 0, round(z), shadow=False, z=.7)
    def let(s):                                      # the palm turns over: the ribbon comes off it and runs after the foe
        s.off = 1; s.free = True; s.f.grip = True; s.f.lean = 0
def clack(c, l, x, y, up, w, h=7):                        # shell on shell: the air pressed out between them, a bowed wall to the far side, a small one back
    put(c, lambda k: {(a + 2, b): v for (a, b), v in dent(l, k, h).items()} if k < 4 else {}, x, y + 2, up + 3, 14, 5, w); c.burst('steel', x, y, up, 3, 2.4, 0 if w > 0 else 180, 90, lift=2, shape='shard', rest=16, streak=0, life=22)
def splash(c, l, x, y):                              # one thrown down on another: it goes out low to both sides over the grass
    def d(k):
        q = {}
        for w, n, h, u in ((1, 27, 3.4, 4), (-1, 22, 3, 7), (1, 17, 2.4, 11), (-1, 13, 2.2, 13)): a = 4 + k * 4; q.update(band(l, [(w * a, -1 - u * .2), (w * (a + n * .5), -u * .5 + 1), (w * (a + n), -u)], h * (1 - k * .16), .6, n, tail=.1 + k * .16, split=2, slits=k, peel=1, head=.5, lip=-w))
        return q
    put(c, lambda k: d(k) if k < 5 else {}, x, y + 3, 1, 9, 6)
class Sticky(Hands):
    def __init__(s, *a): s.ties, s.tracks = [], []; super().__init__(*a); s.lick = 1e9; s.c.each.append(s.cling)
    def tick(s):
        super().tick()
        for q in s.ties: q.tick()
        s.ties = [q for q in s.ties if q.off < 7 and not (q.f.hidden and not q.off)]
    def cling(s, sc, t):
        s.tracks = [q for q in s.tracks if t - q[2] < 40]
        for x, y, t0, k in s.tracks:
            if noise2(round(x), round(y), 4) > (t - t0) / 40: sc.flat(Cell({(-1, 0): 'w', (0, 0): 'w', (1, 0): 'g', (-1, 1): 'g', (0, 1): 'g', (3, 3): 'w' if k % 3 else 'g', (4, 3): 'g'}), x, y)
        for q in s.ties: q.draw(sc, t)
class Turf(Stage):                                  # what is thrown up is turf, no sparks and no yellow crumbs
    def dust(s, x, y, n=4, way=0): super().burst('turf', x, y, 1, n, 1.6, 0 if way > 0 else 180, 60, lift=1, shape='chip', rest=10, life=16, glow=False)
    def burst(s, kind, *a, **k): super().burst('turf' if kind in ('dirt', 'spark') else kind, *a, **{**k, **({'glow': False} if kind == 'spark' else {})})
class Led(Small): pass
def come(c, x, x1, n=30, big=False, y=None): y = c.me.y if y is None else y; f = (Bared if big else Led)(c, x, y, big=big, dir='left' if x > c.me.x else 'right'); f.way = (x1, y); f.speed = abs(x - x1) / n; return f
def begin_b(level, x=88, y=76): c = Turf(); c.bolts = []; c.outward = True; return c, Sticky(c, x, y, level)
# the moves
def wake(c, f, x0, y, w):                            # the grass lies flat in one lane from the palm to where the foe is
    H = [0]; free = [0]
    def d(k):
        if not f.hidden and k < 22: H[0] = max(H[0], round((f.x - x0) * w) - 4)
        return {(x, j + (i % 2)): 'g' for i, j in enumerate((-4, -1, 2)) for x in range(i * 3, H[0] - i * 4) if soft(x * .35, j * 9, 4) > .28 and noise2(x, j, 5) > (k - 24) / 12}
    lie(c, d, x0, y, 37, w)
def fly(c, f, *a, lane=True):
    toss(c, f, *a); f.flash = 0; m = c.me; w = 1 if a[0] >= 0 else -1
    if lane and f.lift < 12: wake(c, f, m.x + 22 * w, m.y, w)     # off, after a hit that was shown already: white once only
def lay(c, me, f, n=0, pose=None, wait=4, key='light', a=None):      # a palm laid ON the shell: no blow, the foe only finds that it can not get off
    keys.tap(key) if key else 0; w = 1 if f.x > me.x else -1; P1 = B[pose] if pose else B['r'] if w * me.f > 0 else B['l']; h = P1.near if n == 0 else P1.far
    P0 = P1.but(**{('near', 'far')[n]: (h[0] * .55, h[1] - 3)}, sink=P1.sink + 1); yield from me.play(Key(P0, wait, 0, 'both')); go = clamp((abs(f.x - me.x) - 28), -6, 14); yield from me.play(Key(P1, 2, go * w * me.f, 'snap', ' '))
    q = Tie(me, f, n, a); f.sq = .84; f.hits += 1; c.dust(f.x, f.y, 4, w); q.r = 29
    def g(): yield; yield; yield; f.sq = .93; yield; yield; f.sq = 1
    c.go(g()); yield; return q
def lead(c, me, q, a, n=8, r=None, up=0, key=True, st=None, pose=None, after=5, how='both'):      # light again: round him, by the stick; the hand is there first and stops hard, the foe comes after
    keys.tap('light') if key else 0; keys.stick(*st) if st else 0; me.calm = False; a0, r0, u0 = q.a, q.r, q.up; r = r or q.r
    for i in range(n):
        k = EASE[how]((i + 1) / n); q.a, q.r, q.up = lerp(a0, a, k), lerp(r0, r, k) + math.sin(k * math.pi) * (4 if up == 0 else 0), lerp(u0, up, k); P = pose(k) if pose else led(q.a); me.p = me.p.mix(P, .75) if i < n - 1 else P; yield
    for _ in range(after): yield
def press_down(c, me, q, key=True):                  # light, down: led to the ground before him; the shell goes flat into the grass under his palm
    f = q.f; keys.tap('light') if key else 0; keys.stick(0, 1); w = 1 if f.x > me.x else -1; me.p = B['r'] if w * me.f > 0 else me.p; me.dir = 'right' if w > 0 else 'left'
    q.up = 13; q.r = 33; yield from me.play(Key(B['r'].but(near=(17, -17), sink=-10, lean=.0), 5, 0, 'both')); q.k = .8; q.up = 0; q.r = 35; yield from me.play(Key(B['down'], 2, 3, 'snap', 'n')); q.fu = q.vu = 0; f.lift = 0; f.sq = .42; f.turn = 0; f.hit(0, 0, 0, 20, size=.6, scrap=False); c.thud(f.x, f.y, 1.2); halt(c, 3); crater(c, me.level, f.x, f.y)
    for i in range(9): q.va = q.vr = q.vu = 0; f.turn = 0; f.lean = 0; f.stunned = 20; yield
    q.let(); f.done = True; gone(c, f, w); yield from me.play(Key(B['down'].but(sink=-5), 5, 0, 'both'))
def crater(c, l, x, y):                              # the grass pressed out from under it, to all sides, unlike lengths
    R = random.Random(l); S_1 = [(a + R.uniform(-9, 9), R.uniform(8, 15)) for a in range(0, 360, 24)]
    def d(k):
        px = {}
        for i, (a, n) in enumerate(S_1):
            u, v = math.cos(math.radians(a)), math.sin(math.radians(a)) * RY; e = n * min(1, .5 + k * .2)
            for j in range(9, round(9 + e)): px[round(u * j), round(v * j)] = ('W' if l > 1 else 's') if k < 3 and j > 6 + e else 'g'; px.setdefault((round(u * j), round(v * j) + 1), 'g')
        return {p: v for p, v in px.items() if k < 26 or noise2(*p, 2) > (k - 26) / 14}
    lie(c, d, x, y, 40)
def gale(c, l, x, y, w, L=70, n=7, seed=3, keep=34): # the land behind what was struck lies flat: combed strokes that shoot out along the blow in a widening wedge; it stands up again from him outward
    n = (17, 13, 13)[l - 1] if n > 3 else n; L = min(L, (170 - x) if w > 0 else x - 6); sp = (2.0, 2.6, 2.8)[l - 1]; R = random.Random(seed + l); rows = [(j, (j - (n - 1) / 2), R.uniform(0, 14), L * R.uniform(.62, 1) * (1 - .3 * abs(j - (n - 1) / 2) / n), R.uniform(-.6, .6)) for j in range(n)]
    def d(k):
        px = {}; g = EASE['out'](min(1, (k + 1) / 5)); T = {1: 'su', 2: 'Wb', 3: 'kw'}[l]
        for j, v, a, e, o in rows:
            e = a + (e - a) * g; back = a + max(0, k - keep) * 5
            for i in range(round(back), round(e)):
                z = i / L; Y = round(v * (sp * .55 + sp * .9 * z) + o + soft(i * .16, j * 9, seed) * 2 - 1)
                if soft(i * .4, j * 7, 9) < .22: continue
                px[i, Y] = 'g'; px.setdefault((i + 2, Y + 1), 'g') if i % 9 < 6 else None
                if j % 2 == 0 and i > e - 9 - 4 * (k < 5) and k < 12: px[i, Y] = T[0]
                elif l > 1 and j % 3 == 1 and i % 23 < 9: px[i, Y] = T[1]
            if j in (0, 1, n - 2, n - 1) and k < keep + 4:      # sods torn up along its edge
                for i in range(round(a) + 8 + j * 3 % 7, round(e), 19): Y = round(v * (sp * .55 + sp * .9 * i / L) + o) + (2 if v > 0 else -2); px.update({(i + p, Y + r): c_ for p, r, c_ in ((0, -1, 'g'), (1, -1, 'g'), (-1, 0, 'w'), (0, 0, 'n'), (1, 0, 'w'), (2, 0, 'n'), (0, 1, 'n'))})
        return px
    lie(c, d, x, y, keep + round(L / 5) + 1, w); c.burst('turf', x + w * 14, y, 3, 7 + 3 * l, 4.4, 0 if w > 0 else 180, 34, lift=1.2, shape='leaf', rest=16, life=24, glow=False)
    if l == 3: c.burst('stone', x + w * 14, y, 3, 5, 4, 0 if w > 0 else 180, 30, lift=1.6, shape='chip', rest=14, life=26, streak=0)
def inch(c, me, f, w=None, q=None, key='heavy', still=7, L=70, n=7, thru=(), v=5.2, up=2.6, stay=False, post=10, brk=True):      # heavy: one inch. the palm does not draw back; the shell caves, the land behind it lies flat, and only then it flies
    w = w or (1 if f.x > me.x else -1); keys.tap(key) if key else 0; l = me.level; d = 'right' if w > 0 else 'left'
    if q: q.r = 28 if f.big else 29; q.up = 0; q.a = 0 if w > 0 else 180 if q.fa > 0 else -180; q.k = .5; q.strain = 0
    if me.dir != d: me.dir = d; me.p = B['r'].but(near=(17, -9))
    yield from me.play(Key(B['inch'], 3, 0, 'out'), Key(B['inch'].but(sink=-8), still - 3, 0, 'both')); q and q.let(); f.grip = True; f.lean = 0; f.turn = 0; f.lift = 0; gap = abs(f.x - me.x) - (4 if f.big else f.w) - 21; me.p = B['inch_']; me.x += clamp(gap + 1, -2, 6) * w; c.dust(me.x - 14 * w, me.y, 5, -w)
    f.hit(0, 0, 0, 30, size=1, scrap=False); f.sq = 1.22 if not f.big else 1.1; f.lean = .3 * w; f.tok = object(); f.way = None; put(c, lambda k: dent(l, k, 7) if k < 3 and not f.big else {}, me.x + w * 24, me.y + 2, 15, 14, 6, w); gale(c, l, f.x + w * 8, me.y, w, L, n); c.jolt = 5; halt(c, 5)
    for o in thru: o.grip = True; o.way = None; o.tok = object(); o.hit(0, 0, 0, 30, size=.6, scrap=False); o.sq = 1.16; o.lean = .3 * w
    yield
    for _ in range(2): f.x += 1.5 * w * (not stay); [setattr(o, 'x', o.x + 2.5 * w) for o in thru]; yield
    f.lean = 0; f.sq = 1
    for i, o in enumerate(thru): o.sq = 1; o.lean = 0; fly(c, o, w * (v + 1.3 - i * .9), up * .75 + i * .9, 15 + i * 4) if not o.big else gone_big(c, o, w)
    if f.big: c.go(front_out(c, f, w))
    elif stay:
        def g():
            for i in range(11): f.sq = .8; f.stunned = 30; f.lean = .06 * (i % 2); yield
            gone(c, f, w)
        c.go(g())
    else: fly(c, f, w * v, up, 17)
    me.p = B['inch_']
    for _ in range(post): yield
def drawin(c, me, L, stages=1, key='heavy', breath=8):   # heavy held: they bolt, the line goes tight, and he leans away and drags them back over the grass; each stage it bends from further off
    keys.press(key, stages) if key else 0; one = len(L) == 1; w = 1 if L[0].f.x > me.x else -1
    if one: me.dir = 'right' if w > 0 else 'left'
    P = B['draw'] if one else B['pull']; R0 = [(q, 50 if one else 47) for q in L]
    for q, r in R0: q.strain = 1; q.k = .3; q.r = r; q.f.tok = object()
    yield from me.play(Key(P.but(lean=.1 * one, sink=-7), 6, 0, 'both')); N = stages * breath
    for i in range(N):
        k = (i + 1) / N; st = i // breath + 1; lean = -.06 - .12 * k
        if i % breath == 0: land(c, me.x, me.y, 30 + 6 * st, 38 + 14 * st, 18 + 6 * st, st, inn=True, keep=breath + 8, l=me.level); me.x -= 0
        for q, r in R0: q.r = lerp(r, 36, EASE['both'](k)) + (i % 6 < 2) * 2.5; q.stage = st + 1
        me.p = me.p.mix(P.but(lean=lean * one, sink=P.sink + k * 2 + (i % 6 < 2) * .8), .5); yield
        if (i + 1) % breath == 0: keys.stage(st)
    for q, _ in R0: q.strain = 0; q.f.sq = .84; q.r = 34
    yield; yield
def wind(c, me, n):                                 # the grass and what lies in it goes toward him while he breathes in
    def g():
        for i in range(n):
            if i % 2 == 0: w = 1 if i % 4 else -1; c.burst('turf', me.x + w * (34 + i % 7 * 3), me.y + (i * 5 % 13) - 5, 1, 1 + (me.level > 1), 1.9, 180 if w > 0 else 0, 14, lift=.5, shape='leaf', rest=2, life=15, glow=False)
            yield
    c.go(g())
def outlow(c, me, q, key='heavy'):                  # and out: along the grass, it ploughs its own furrow and breaks at the end of it
    f, w = q.f, me.f; keys.let(key) if key else 0; yield from me.play(Key(B['out'].but(lean=.1, near=(14, -4)), 2, 0), Key(B['out'], 2, clamp(abs(f.x - me.x) - f.w - 21, 0, 14), 'snap', 'n')); f.hit(0, 0, 0, 40, size=.8, scrap=False); f.sq = 1.1; f.done = True; f.tok = object(); q.free = True; f.grip = True; c.jolt = 4; halt(c, 3); x0 = f.x; land(c, me.x + 6 * w, me.y, 14, 46 + 8 * me.level, 26, 5, l=me.level); wake(c, f, me.x + 22 * w, me.y, w);
    lie(c, lambda k: {p: v for p, v in furrow(max(12, abs(f.x - x0) + 8)).items() if k < 32 or noise2(*p, 3) > (k - 32) / 14}, x0 - 8 * w, me.y + 3, 46, w)
    def g():
        yield; f.sq = 1
        for i in range(12):
            f.x = clamp(f.x + w * 8 * (1 - i / 14), 20, 156); f.lift = 2 + math.sin(i / 12 * math.pi) * 4; f.turn += 24 * w; f.stunned = 20
            if i == 1: q.off = 1
            if i % 2: c.burst('dirt', f.x - 6 * w, f.y, 1, 3, 2, 180 if w > 0 else 0, 70, lift=2, shape='chip', rest=12, life=18, glow=False)
            yield
        f.turn = 0; f.lift = 0; c.thud(f.x, f.y, 1.1); gone(c, f, w)
    c.go(g()); yield from me.play(Key(B['out'].but(lean=.24), 2, 2, 'out'), Key(B['out'], 9, 0, 'both'))
def outup(c, me, q, o=None, key='heavy', x1=None):  # and up: over the land, and down on the next one
    f, w = q.f, me.f; keys.let(key) if key else 0; yield from me.play(Key(B['draw'].but(sink=-6), 2, 0), Key(B['up'], 2, 11, 'snap', 'nf')); f.hit(0, 0, 0, 40, size=.8, scrap=False); f.sq = 1.3; f.done = True; q.free = True; f.grip = True; c.jolt = 4; halt(c, 3); land(c, me.x + 10 * w, me.y, 14, 60, 28, 5, l=me.level); c.thud(f.x, f.y, .8); x0 = f.x; T = 31; x1 = x1 or (o.x if o else f.x + 34 * w)
    def g():
        yield; f.sq = 1.12
        for i in range(T):
            k = (i + 1) / T; f.x = lerp(x0, x1, k); f.lift = 4 * 49 * k * (1 - k) + 9 * (1 - k) + 8 * k * bool(o); f.turn += 13 * w; f.stunned = 20; f.sq = 1
            if i == 3: q.off = 1
            yield
        if o and not o.hidden:                       # edge on, and the lower one goes into the turf under it
            f.turn = 90 * w; o.hit(0, 0, 0, 40, size=.8, scrap=False); o.grip = True; o.way = None; o.done = True; o.tok = object(); f.z = 2; land(c, o.x, o.y, 9, 34, 22, 8, keep=16, l=me.level); sods(c, o.x, o.y, 1, 8); sods(c, o.x, o.y, -1, 8); c.thud(o.x, o.y, 1.4); c.jolt = 5
            for i in range(12):
                o.sq = (.7, .5, .4)[min(2, i)]; o.stunned = 20; f.lift = (6, 2, 0)[min(2, i)]; f.x = o.x; f.y = o.y + 1; f.turn = 90 * w + (6 * math.sin(i * 2) if i > 3 else 0); f.stunned = 20
                if i == 0: halt(c, 3)
                yield
            gone(c, o, w); yield; yield; gone(c, f, w)
        else: f.lift = 0; f.turn = 0; c.thud(f.x, f.y, 1.2); gone(c, f, w)
    c.go(g()); yield from me.play(Key(B['up'].but(near=(15, -22)), 10, 0, 'both')); yield from me.play(Key(me.rest, 7, -5, 'both'))
def clap(c, me, L, key='light', apart=0):                    # both palms up: the two are led against each other over his head
    keys.tap(key) if key else 0; keys.stick(0, -1); 
    for q in L: q.strain = 0; q.k = .5; q.a = 0 if q.f.x > me.x else 180
    yield from me.play(Key(B['two'].but(sink=-3, near=(-18, -3), far=(18, -3)), 5, 0, 'both')); n = 9
    for i in range(n):
        k = EASE['into']((i + 1) / n); u = EASE['both']((i + 1) / n); me.p = me.p.mix(B['two'].mix(B['arch'], u), .8)
        for q in L: q.r = lerp(29, 21 if apart else 8, k) + math.sin(u * math.pi) * 9; q.up = 42 * u
        yield
    for i in range(apart):                           # they hang there apart, their legs run on nothing
        for q in L: q.r = 21 if i < apart - 3 else 14; q.f.stunned = 0; q.f.way = (0, 0); q.f.steps += 3; q.f.turn = 7 * math.sin(i * 1.7 + q.n * 2); q.f.lean = 0
        yield
    yield
    a, b = sorted((q.f for q in L), key=lambda f: f.x); y = me.y
    for q in L: q.fu = q.up = 42; q.vu = q.vr = 0; q.fr = q.r = 10 if apart else 8; q.f.hit(0, 0, 0, 40, size=1.1, scrap=False); q.f.sq = 1.15
    put(c, lambda k: {**{(a_ + 9, b_): v for (a_, b_), v in dent(me.level, k, 3).items()}, **{(-9 - a_, b_): v for (a_, b_), v in dent(me.level, k, 3).items()}} if k < 4 else {}, me.x, y + 2, 53, 14, 5); c.jolt = 5; halt(c, 3); yield; yield; yield
    for q, w in ((q, -1 if q.f is a else 1) for q in L): q.f.sq = 1; q.let(); fly(c, q.f, 2.2 * w, 1.6 + (w > 0) * .8, 14)
    yield from me.play(Key(B['arch'], 6, 0, 'out'))
def shut(c, me, qn, qf, o, key='light'):            # the two are led round to one side and shut on a third like the wings of a door
    keys.let(key) if key else 0; keys.stick(1); qn.strain = qf.strain = 0; qn.a = qn.fa = 180; qf.a = qf.fa = 0; n = 10; keys.say('and shut on the third like a door')
    for i in range(n): k = EASE['both']((i + 1) / n); qn.a, qf.a = lerp(180, 48, k), lerp(0, -48, k); qn.r = qf.r = lerp(34, 42, k); me.p = me.p.mix(B['two'].mix(B['shut'].but(lean=-.02), k), .8); yield
    yield; yield
    for i in range(3): qn.a, qf.a = 48 - 14 * (i + 1), -48 + 13 * (i + 1); me.p = me.p.mix(B['shut'], .8); yield
    o.way = None; o.grip = True; o.tok = object()
    for f in (o, qn.f, qf.f): f.hit(0, 0, 0, 30, size=.7, scrap=False)
    o.sq = 1.3; clack(c, me.level, o.x + 9, o.y + 9, 12, 1, 3); c.jolt = 5; halt(c, 3); yield; yield; yield; o.sq = 1; fly(c, o, 3.6, 2.6, 16); yield from me.play(Key(B['shut'], 4, 0, 'out')); qf.let(); fly(c, qf.f, .5, 5.0, 14, -.5); yield from me.play(Key(B['shut'], 4, 0, 'out')); qn.let(); fly(c, qn.f, -1.5, 2.6, 15, .9); yield from me.play(Key(B['shut'], 7, 0, 'out'))
def front_out(c, f, w):                             # struck in its back: its front goes out ahead in plates, the horn breaks off and flies on before them, then what is left falls apart
    shed(c, f, lambda x, y: y <= -19, w * 4.6, 3.4, 15 * w, n=20); yield
    shed(c, f, lambda x, y: x > 0 and y > -10, w * 3.4, 1.2, 12 * w, n=16); shed(c, f, lambda x, y: x > 0 and y > -19, w * 2.7, 3.0, -11 * w, n=18); c.burst('stone', f.x + 8 * w, f.y, 10, 7, 4, 0 if w > 0 else 180, 40, lift=1.6, shape='chip', rest=12, life=20, streak=0)
    for i in range(8): f.x += w * (1.4 - i * .15); f.lean = .3 * w * math.cos(i * .5); f.stunned = 20; yield
    f.lean = 0; broke(c, f, w)
def down_inch(c, me, q, near_, key='heavy'):        # heavy at 3: the inch goes straight down. the shell goes flat as a plate, the land lies flat all round, and who stood on it is thrown off it
    f = q.f; keys.tap(key); keys.stick(0, 1); me.calm = False; w = me.f; q.strain = 0; q.r = 33; q.a = 0 if w > 0 else 180; yield from me.play(Key(B['top'], 6, 0, 'both')); yield from me.play(Key(B['top'].but(sink=-9), 3, 0, 'both')); me.p = B['flat_']; q.r = q.fr = 32; q.vr = q.vu = q.va = 0; q.fu = q.up = 0; f.tok = object(); f.hit(0, 0, 0, 40, size=1, scrap=False); f.sq = .45; f.lift = 0; l = me.level; c.jolt = 8; c.thud(f.x, f.y, 1.5); X, Y = f.x, f.y
    land(c, X, Y, 13, 60, 40, 3, keep=26, grow=4, l=l); land(c, X, Y, 10, 38, 26, 9, keep=20, grow=3, l=l); halt(c, 5); [sods(c, X + 20 * i, Y, i, 9) for i in (-1, 1)]
    for o in near_: o.way = None; o.grip = True; o.tok = object(); o.stunned = 40
    yield; f.sq = .36; yield
    def off(o, i):
        for _ in range(i * 4): o.stunned = 40; yield
        v = 1 if o.x > X else -1; fly(c, o, v * (3.1 - i * .7), 4.6 + i * .7, 15, 0, lane=False)
    for i, o in enumerate(near_): c.go(off(o, i))
    for i in range(16): q.va = q.vr = q.vu = 0; f.turn = 0; f.lean = 0; f.stunned = 20; me.p = B['flat_'].but(sink=-10 if i > 2 else -9); yield
    q.let(); gone(c, f, w); yield from me.play(Key(B['flat_'].but(sink=-10, lean=.02), 6, 0, 'both'))
def from_below(c, me, b, q, key=None):              # the big one, once: the palm goes in under its hem and it leaves the ground; it breaks up there
    w = 1 if b.x > me.x else -1; l = me.level; me.dir = 'right' if w > 0 else 'left'; b.grip = True; b.way = None; q.let(); b.grip = True; yield from me.play(Key(B['under'], 6, abs(b.x - me.x) - 30, 'both')); yield from me.play(Key(B['under'].but(sink=-5), 3, 0, 'both')); me.x = b.x - w * 28; me.p = B['under'].but(near=(21, 0), sink=-4); b.hit(0, 0, 0, 60, size=1, scrap=False); b.sq = .88; b.done = True; b.tok = object()
    put(c, lambda i: {(y, -x): v for (x, y), v in dent(l, i, 12).items()} if i < 4 else {}, b.x - 4 * w, me.y + 2, 4, 15, 5); land(c, b.x - 8 * w, me.y, 14, 62, 38, 6, keep=30, grow=4, l=l); c.jolt = 8; c.thud(b.x, me.y, 1.5); halt(c, 5); sods(c, b.x, me.y, 1, 9); sods(c, b.x, me.y, -1, 9); yield; yield
    x0 = b.x; b.sq = 1.1; T = 12
    for i in range(T):
        k = (i + 1) / T; me.p = me.p.mix(B['lift'], .6); b.lift = 40 * EASE['out'](k); b.x = x0 + 9 * w * k; b.lean = .3 * w * k; b.stunned = 40; b.sq = lerp(1.1, 1, k)
        if i % 2 and i < 9: c.burst('dirt', b.x + (i * 7 % 17 - 8), me.y, b.lift, 2, .8, 270, 40, lift=0, shape='chip', rest=12, life=18, glow=False)
        if i == 8: shed(c, b, lambda x, y: y <= -19, w * 2.0, 2.6, 14 * w, n=24)
        yield
    for i in range(4): b.stunned = 40; yield
    b.lean = 0; broke(c, b, w); yield from me.play(Key(B['lift'], 11, 0, 'out'))
def ridden(c, me, b, w, x1, stop, hit=(), v=2.5):          # the big one: a palm on its chest does not hold it; he goes along with its run, backward on his feet, steps round it, and stands behind it where the run ends
    me.dir = 'right' if w < 0 else 'left'; me.p = B['r']; me.calm = False; q = Tie(me, b, 0, 0 if w < 0 else 180); q.free = True; b.way = None; i = 0; b.stunned = 0; gone_ = 0; D = 45
    while abs(b.x - x1) > 1.2 and i < 70 or gone_ and gone_ < 1:
        i += 1; far = abs(b.x - x1); u = clamp(far * .15, 1, v); b.x += u * w; b.stunned = 0; b.way = (0, 0); b.steps += 1 + (u > 2); b.want = w; b.lean = .1 * w * min(1, u / 2)
        if i % 3 == 0: c.dust(b.x - 8 * w, b.y, 4, -w)
        for o in hit:
            if not o.hidden and not getattr(o, 'done', 0) and abs(o.x - b.x) < 27: clack(c, me.level, (o.x + b.x) / 2, o.y, 12, w); halt(c, 2); c.jolt = 4; toss(c, o, 2.6 * w, 3.8, 16)
        if far > stop and not gone_: me.x += clamp(b.x + w * D - me.x, -5, 5); k = i / 5 * math.pi; me.p = B['r'].but(lean=-.02, sink=-7, feet=((-12 + math.cos(k) * 5, min(0, -math.sin(k) * 3)), (9 - math.cos(k) * 5, min(0, math.sin(k) * 3)))); me.tracks.append((me.x + 6 * w, me.y + 1, c.t, i))
        else:                                        # the step round, behind it, his head over it, in thirteen frames
            gone_ = min(1, gone_ + 1 / 13); t = (gone_ * .5 + EASE['both'](gone_) * .5) * math.pi; me.x = b.x + w * lerp(D, 32, gone_) * math.cos(t); me.y = b.y - 38 * min(1, math.sin(t) * 1.25); me.smear = ' '; q.mute = .1 < gone_      # grass between his feet and the horn, and no line hangs down from him over it
            me.p = (B['r'] if gone_ < .3 else S_(near=(13, -3) if gone_ < .5 else (-13, -3), far=(17, -8), feet=((-11, -2 * (gone_ < .6)), (10, 0)), elbow=(-.5, .5), **T3) if gone_ < .7 else B['r']); 
            if gone_ >= .7: me.dir = 'left' if w < 0 else 'right'
        yield
    q.mute = False; me.smear = ''; me.x = b.x - w * 32; me.y = b.y; me.dir = 'left' if w < 0 else 'right'; b.lean = 0; b.want = w; b.way = None; me.p = B['r']; b.grip = True; return q
