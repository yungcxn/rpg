# round_turn.py: the mended shared pieces of The Round Hands (set a plays on them; set b: from round_turn import * after round_lead).
# Big: a banger that turns over in 3 frames and is never mirrored; its bell keeps off him. Small: runs in facing him and stays so till it is touched.
# Hands: catches; tap: palm, dent, and the foe bowls over its own shell; sweep: the ring born at his heel takes each on the frame its front is there;
# against: a second ring the other way; there_back: the shove that turns and comes back; broke: a banger in plates; quiet: the film ends calm
from round_play import *
import round_play as rp, weights_play as wp
FACE = 14                                             # px the bell keeps from his face
BIG_R = 48                                            # a big one rides that far out: before him it passes under his feet, behind him over his hat
def yaw(px, c, cut=-19):                              # the banger seen turned: c 1 bell to the right, 0 end on, -1 to the left. the horn is foreshortened, the body only turns its light
    w = max(.34, abs(c)); s_ = 1 if c >= 0 else -1; q = {(x * s_, y): v for (x, y), v in px.items() if y > cut}
    horn = {(x, y): v for (x, y), v in px.items() if y <= cut and v != 'k'}; out = {}
    if horn:
        lo, hi = min(x for x, _ in horn), max(x for x, _ in horn)
        for y in {y for _, y in horn}:
            for X in range(math.floor(lo * w), math.ceil(hi * w) + 1):
                v = horn.get((round(X / w), y))
                if v: out[X * s_, y] = v
        out = ink(out)
    q.update(out); return q
class Big(wp.Foe):
    def __init__(s, *a, **k): super().__init__(*a, **k); s.look_ = s.f; s.want = None
    def cell(s):
        h = BANG('hurt'); w = BANG('walk'); on = s.stunned > 0; q = h[0] if on else w[s.steps // 4 % len(w)] if s.way is not None and not s.held_ or s.want is not None else w[0]
        q = Cell(yaw(q.px, s.look_, -18 if on else -19)); q = bend(q, s.lean) if s.lean else q; return squash(q, 2 - s.sq, s.sq) if s.sq != 1 else q
    def tick(s):
        super().tick(); g = s.f if s.want is None else s.want; s.look_ += clamp(g - s.look_, -.5, .5)      # three frames between one side and the other
        if s.want is not None: s.dir = 'right' if s.look_ >= 0 else 'left'
class Small(wp.Foe):                                  # it runs in facing him; it never turns its back by itself
    def tick(s):
        d = s.way() if callable(s.way) else s.way
        if d and not s.grip: s.speed = min(s.speed, max(.6, math.hypot(d[0] - s.x, d[1] - s.y)))
        super().tick(); m = s.c.me
        if not s.grip and s.stunned <= 0 and abs(m.x - s.x) > 8: s.dir = 'right' if m.x > s.x else 'left'
def come(c, x, x1, n=30, big=False, y=None): y = c.me.y if y is None else y; f = (Big if big else Small)(c, x, y, big=big, dir='left' if x > c.me.x else 'right'); f.way = (x1, y); f.speed = abs(x - x1) / n; return f
def quiet(c, gen, cap=290):                           # till the last piece is gone, his lick has run out and he has stood 16 frames
    end = [0]
    def g():
        yield from gen
        for _ in range(60):
            if all(f.hidden for f in c.foes): break
            yield
        for i in range(70):
            if i > 18 and (c.me.kn <= c.me.lick or (c.me.kn - c.me.lick) % 44 >= 25): break
            yield
        end[0] = len(c.sc.frames)
        while True: yield
    cap = int(os.environ.get('CAP', cap)); fr = c.film(g(), n=cap); print('  over at', end[0], file=sys.stderr); return fr[:end[0] or cap]
class Ring(Run):                                      # a band whose width is eased, that can run the other way (rev) and lies low behind him
    rev = False; low = False; long = 215; wide = 1.0
    def __init__(s, *a): super().__init__(*a); s.now = None
    def draw(s, me, sc):
        if s.r is None and not s.low: return super().draw(me, sc)
        t = s.r or (25, 33, 42)[s.k]; s.now = t if s.now is None or s.low else s.now + (t - s.now) * .35; d = max(0, 1 - s.dying / 9); g = min(1, s.t / 5)
        if d <= 0: return
        ph = 180 - s.ph if s.rev else s.ph; q = orbit(me.level, ph, s.seed, s.now * (1 + (1 - d) * .15), max(24, s.long * g * d), k=s.wide * (.55 + .45 * g) * (.4 + .6 * d), high=d * .5, run=s.t * .12, back=.22, load=() if d < 1 else LOAD); q = ({p: v for p, v in q[0].items() if abs(p[0]) > 13 + 5 * soft(p[1] * 1.3, s.t // 3, 7)}, q[1])      # torn open behind him: never a yoke
        for i, z in ((0, -5), (1, 8 if s.low else 11)): sc.put(Cell({(-x, y): v for (x, y), v in q[i].items()} if s.rev else q[i], True), me.x, me.y, shadow=False, z=z)
LOAD = ((30, 'stone', 3), (62, 'leaf', 2), (96, 'leaf', 2), (124, 'leaf', 2), (150, 'stone', 2.2), (172, 'leaf', 2), (196, 'leaf', 2))
class Shot(Bolt):                                     # pale shaft, red feathers; on the band it lies on the outer lip and lights it behind itself
    ART = ('rr............', '.rro.......WW.', 'WsWsWsWsWsWsWWW', 'usususususussWW', '.rro.......ss.', 'rr............')
    def draw(s, sc, t):
        if s.hidden: return
        if not s.grip: s.x += s.vx; s.y += s.vy
        if not -20 < s.x < 196: s.hidden = True; return
        dx, dy = (s.vx, s.vy) if not s.grip else (-math.sin(math.radians(s.ang)), math.cos(math.radians(s.ang)) * RY); a = math.degrees(math.atan2(dy, dx)); q = ink({((x - 7) * (-1 if abs(a) > 90 else 1), y - 2): v for y, r in enumerate(s.ART) for x, v in enumerate(r) if v != '.'}); a = a if abs(a) <= 90 else a - 180 * (1 if a > 0 else -1)
        if s.grip:
            m = s.c.me; lit = {}
            for i in range(8, 62):
                th = math.radians(s.ang - i); r = RID + 9
                for j in range(2 if i < 40 else 1): lit[round(r * math.cos(th)), round(r * RY * math.sin(th)) + j] = 'W' if i < 44 else 'y'
            for side in (0, 1): sc.put(Cell(ink({p: v for p, v in lit.items() if (p[1] > 0) == bool(side)}), True), m.x, m.y, shadow=False, z=15 if side else -8)
        sc.flat(Cell({(x, 0): 'g' for x in range(-6, 7)}), s.x, s.y); sc.put(rot(Cell(q, True), round(a / 15) * 15) if abs(a) > 8 else Cell(q, True), s.x, s.y, lift=s.lift if not s.grip or s.y > s.c.me.y else 1, shadow=False, z=16 if s.grip and s.y > s.c.me.y else -7 if s.grip else .3)      # behind him at his belt, never before his face
class Hands(rp.Hands):
    turns = 0
    def born(s, ph=None): s.runs.append(Ring(len([r for r in s.runs if not r.dying]), 200 + 137 * len(s.runs) if ph is None else ph, 3 * len(s.runs) + 1))
    def catch(s):
        for f in s.c.foes + s.c.bolts:
            if f.hidden or f.grip or getattr(f, 'done', 0) or f.stunned > 0 or abs(f.lift) >= 14: continue
            d = math.hypot(f.x - s.x, (f.y - s.y) / RY); bolt = getattr(f, 'bolt', 0)
            if d < (BIG_R + 2 if f.big else RID + 6) or bolt and abs(f.x - s.x) < RID + 9:
                f.ang = math.degrees(math.atan2((f.y - s.y) / RY, f.x - s.x)); f.grip = True; s.riding.append(f); s.born(f.ang + 30) if s.hoard and len(s.riding) > 1 else None; s.c.go((ride_big if f.big else ride_small)(s.c, s, f))
        on = s.riding; T = [f for f in s.c.foes + s.c.bolts if not f.hidden and not f.grip and not getattr(f, 'done', 0)]; q = on[-1] if on else min(T, key=lambda f: abs(f.x - s.x), default=None)
        if q: a = q.ang % 360 if q in on else (0 if q.x > s.x else 180); want = sector(a)
        else: want = s.sector or 'right'
        s.sector = want; s.p = s.p.mix(S[want], .55)
def sector(a): a %= 360; return 'right' if a < 42 or a > 318 else 'front' if a < 138 else 'left' if a < 222 else 'behind'
class Grass(Stage):                                 # no bright sparks under a flying foe: turf
    def dust(s, x, y, n=4, way=0): super().burst('turf', x, y, 1, n, 1.6, 0 if way > 0 else 180, 60, lift=1, shape='leaf', rest=10, life=16, glow=False)
    def burst(s, kind, *a, **k): super().burst('turf' if kind == 'spark' else kind, *a, **{**k, **({'glow': False, 'shape': 'leaf'} if kind == 'spark' else {})})
def begin(level, x=88, y=76, on=Grass): c = on(); c.bolts = []; c.outward = True; me = Hands(c, x, y, level); return c, me
def ride_small(c, me, f):                             # as ride; before him it keeps to the outer edge, off his legs
    for _ in ride(c, me, f, turns=0 if me.hoard else me.turns, r=RID + (9 if getattr(f, 'bolt', 0) else 0)):
        if f.y > me.y: f.y = me.y + (f.y - me.y) * 1.4
        yield
def ride_big(c, me, f):                               # the band reaches its feet, drags them from under it, it stumbles, is turned over by it, and goes round on the outer edge, bell outward
    run = next((q for q in me.runs if not q.dying), None) or (me.born(f.ang), me.runs[-1])[1]; run.rider = f; run.r = BIG_R - 4; f.way = None; f.sp = 0; f.want = 1 if math.cos(math.radians(f.ang)) > 0 else -1; a0 = f.ang; end = OUT[me.out]
    while end - a0 < 60: end += 360
    if me.out in ('left', 'right'): end = a0 + 180 + (12 if me.out == 'left' else 8)
    w = -f.want; f.stunned = 16; spray(c, me.level, f.x, f.y, 3, 90, 7, 3); c.burst('dirt', f.x, f.y, 1, 8, 2.2, 90, 160, lift=1.6, shape='chip', rest=20, life=22, glow=False); c.jolt = 2
    for i in range(5): f.lean = -.42 * w * math.sin((i + 1) / 6 * math.pi); f.x += w * (1.2, .4, -.6, -1, -.6)[i]; f.lift = (0, 2, 3, 1, 0)[i]; f.stunned = 9; f.sp = (2, 4, 6, 9, 11)[i]; yield
    f.lean = 0; i = 0
    while f.ang < end:
        f.sp = min(17, 9 + i * 1.6); f.ang += f.sp; i += 1; t = math.radians(f.ang); u, v = math.cos(t), math.sin(t); k = min(1, i / 4); X, Y = me.x + BIG_R * u, me.y + (27 if v > 0 else 23) * v; f.x += (X - f.x) * k; f.y += (Y - f.y) * k
        f.want = u; f.look_ = u if abs(u) > .1 else .1; f.steps += 2; f.stunned = 9; f.lean = -.2 * v; f.lift = 1 + math.sin(i * 1.4)
        if i % 2 == 0: spray(c, me.level, f.x, f.y + 2, 2, math.degrees(t), 3, 1.6)
        yield
    run.rider = None; run.r = None; me.riding.remove(f); me.turned += 1; w = 1 if math.cos(math.radians(f.ang)) > 0 else -1; f.want = None; f.dir = 'right' if w > 0 else 'left'; f.sent = True; me.born(f.ang + 40) if len([q for q in me.runs if not q.dying]) < 2 else None; f.lift = 0
    for i in range(10):                               # carried on by its own weight, over who stands there
        f.x += w * 2.6 * (1 - i / 11); f.y += (me.y - f.y) * .3; f.lean = .16 * w; f.stunned = 6
        for o in c.foes:
            if o is not f and not o.hidden and not o.grip and not getattr(o, 'done', 0) and abs(o.x - f.x) < 24 and abs(o.y - f.y) < 11 and (o.x - f.x) * w > 0: sods(c, o.x, o.y, w); halt(c, 2); toss(c, o, w * .9, 4.2, 15, -.5)
        yield
    f.lean = 0; f.grip = None; f.stunned = 4; c.thud(f.x, f.y, .7)
def sods(c, x, y, w, n=7): c.burst('dirt', x, y, 3, n, 2.6, 0 if w > 0 else 180, 110, lift=2.4, shape='chip', rest=22, life=26, glow=False)
def rut(c, f, x0, y, n):                              # the turf a rolling shell tears: broken strokes in two tones, a sod here and there; it grows with the foe and closes again
    t0 = c.t; w = 1 if f.x >= x0 else -1; H = [0]
    def d(k):
        H[0] = max(H[0], round(abs(f.x - x0))) if k < n else H[0]; q = {}
        for u in range(0, H[0]):
            for j, z in ((0, 5), (3, 11), (-2, 23)):
                v = soft(u * .45, j * 7, z)
                if v > .5 and noise2(u, j, 3) > (k - n - 8) / 20: q[u, j] = 'w' if v > .62 else 'g'; q[u, j + 1] = 'g'
            if u % 13 == 6 and k < n + 14: q.update({(u + a, b - 1): v for a, b, v in ((0, 0, 'g'), (1, 0, 'g'), (0, 1, 'u'), (1, 1, 'w'), (2, 1, 'w'))})
        return q
    s_ = [0]
    def lay(k): return d(k)
    c.go(_later(lambda: lie(c, lay, x0, y, n + 28, 1 if f.x > x0 else -1)))
def _later(fn): yield; yield; fn()
def bowl(c, me, f, w, v=3.0, n=13, hop=0, spins=2, dy=0):     # it tips over the palm, rolls twice over its own shell, the turf torn behind it, and bowls into the next, which goes over
    f.tok = tok = object(); f.done = True; f.grip = True; f.way = None; x0, y0 = f.x, f.y
    def g():
        rut(c, f, x0, y0 + 1, n) if not hop else None
        for i in range(n + 5):
            u = v * (1.25 - .5 * i / n); f.x += w * u; f.y += dy; f.turn = w * 360 * spins * EASE['out'](min(1, (i + 1) / n)) * .55 + w * 360 * spins * min(1, (i + 1) / n) * .45; f.stunned = 20
            f.lift = math.sin(min(1, (i + 1) / n) * math.pi) * hop if hop else 1 + abs(math.sin((i + 1) / n * math.pi * 3)) * 5 * (1 - i / (n + 6))
            if i % 3 == 0 and not hop: c.burst('dirt', f.x - 7 * w, f.y, 1, 2, 1.8, 180 if w > 0 else 0, 60, lift=1.6, shape='chip', rest=16, life=18, glow=False)
            for o in c.foes:
                if o is f or o.hidden or o.grip or getattr(o, 'done', 0): continue
                if abs(o.x - f.x) < 17 and abs(o.y - f.y) < 10 and (o.x - f.x) * w > 0 and f.lift < 16:
                    f.x = o.x - 15 * w; sods(c, (f.x + o.x) / 2, o.y, w); halt(c, 2); c.jolt = 2; over(c, o, w); yield; yield; toss(c, f, -w * .9, 2.6, 12); return
            yield
            if f.x < 14 or f.x > 162: break
        f.lift = .1; toss(c, f, w * .7, 1.8, 12)
    c.go(g())
def over(c, o, w):                                   # run into from the side: it tips over its far legs, once over, on its back, and breaks there
    o.hit(0, 0, 0, 30, size=.6, scrap=False); o.done = True; o.grip = True; o.way = None; o.tok = object()
    def g():
        yield; yield
        for i in range(8): o.turn = w * 190 * EASE['into']((i + 1) / 8) ** .6; o.lift = math.sin((i + 1) / 8 * math.pi) * 9; o.x = clamp(o.x + w * 1.6, 12, 164); o.stunned = 20; yield
        c.thud(o.x, o.y, .7); sods(c, o.x, o.y, w, 4); yield; yield; yield; o.turn = 0; o.lift = 0; gone(c, o, w)
    c.go(g())
def tap(c, me, f, pose, w=None, wait=5, key='light', post=5, **k):     # light: one palm laid ON the shell, a dent in the air round it, the shell gives, and over it goes
    w = w or me.f; keys.tap(key) if key else 0; hand = 'far' if pose == 'cross' else 'near'; P0 = dict(push=S['right'].but(lean=-.05, near=(-13, -10), far=(8, -13)), cross=S['right'].but(lean=-.04, far=(-6, -14), near=(9, -5)), low=S['low'].but(lean=.12, sink=-2, near=(-10, -3)), rise=S['low'].but(near=(4, 2), sink=-2))[pose]
    yield from me.play(Key(P0, wait, 0, 'both')); q = getattr(S[pose], hand); go = clamp((f.x - me.x) * w - f.w + 2 - q[0], -9, 20); yield from me.play(Key(S[pose], 2, go, 'snap', 'f' if pose == 'cross' else 'n'))
    f.grip = True; f.done = True; f.way = None; f.hit(0, 0, 0, 14, size=.4, scrap=False); f.sq = 1.22; put(c, lambda i: dent(me.level, i, 8) if i < 4 else {}, me.x + w * (q[0] + 1), me.y + 2, -q[1] + 8, 15, 5, w); halt(c, 1); yield; f.lean = .3 * w
    deep = S[pose].but(**{hand: (q[0] + 3, q[1])}, lean=S[pose].lean + .06); yield from me.play(Key(deep, 2, 3, 'out')); f.sq = 1; f.lean = 0; bowl(c, me, f, w, **k); yield from me.play(Key(deep, post, 0, 'out'))
def sweep(c, me, L, turns=1.0, r=44, top=21, high=0, stages=1, key='heavy', ph=170, most=None):
    """heavy held: the band is born at his heel and sweeps outward; each of L goes on the frame its front is there, turned by it. he turns with it, a step ahead. -> (who is on it, the ring)"""
    keys.press(key, stages) if key else 0; me.guard = False; me.calm = False; [setattr(q, 'dying', 1) for q in me.runs if not q.dying]; R = Ring(0, ph, 7); R.low = True; R.SP = 0; R.r = 13; me.runs.append(R); on = []; a = i = m = 0; full = turns * 360
    while a < full or (len(on) < len(L) and i < (most or 60)):
        sp = lerp(11, top, min(1, i / 9)); a += sp; i += 1; R.ph += sp; R.r = lerp(13, r, EASE['both'](min(1, i / 11))); turn_with(me, R.ph + 46)
        if stages > 1 and int(a / full * stages) + 1 > m and key: m = min(stages, int(a / full * stages) + 1); keys.stage(m)
        [setattr(q, 'dying', 1) for q in me.runs if q is not R and not q.dying]
        for f in L:
            if f in on or f.hidden: continue
            z = math.hypot(f.x - me.x, (f.y - me.y) / RY); th = math.degrees(math.atan2((f.y - me.y) / RY, f.x - me.x)) % 360
            if z < R.r + 13 and (R.ph + 12 - th) % 360 < sp + 16: takes(c, me, f, th, z); on.append(f)
        carry(me, on, R, sp, r, high * min(1, a / full))
        if i % 2 == 0: t = math.radians(R.ph); spray(c, me.level, me.x + R.r * math.cos(t), me.y + R.r * RY * math.sin(t), 3, R.ph, 2, 1.8)
        yield
    return on, R
def turn_with(me, a, sink=-5): me.p = me.p.mix(S[sector(a)].but(sink=sink), .55)
def takes(c, me, f, th, z): f.grip = True; f.way = None; f.ang = th; f.rr = z; f.hit(0, 0, 0, 30, size=.5, scrap=False); f.done = True; spray(c, me.level, f.x, f.y, 3, th, 7, 2.8); sods(c, f.x, f.y, 1 if f.x > me.x else -1, 4)
def seat(me, f, high=0, d=1):
    t = math.radians(f.ang); f.x, f.y = me.x + f.rr * math.cos(t), me.y + f.rr * (.5 if math.sin(t) > 0 else RY) * math.sin(t); f.lift += (2 + high * (.6 + .4 * math.sin(f.ang * .05)) * (1 - .85 * max(0, math.sin(t))) - f.lift) * (.2 if math.sin(t) < 0 else .45); f.stunned = 20; f.dir = 'left' if math.sin(t) * d < 0 else 'right'; f.turn = f.turn + 8 if high else (-16 if f.x < me.x else 16) * d
def carry(me, on, R, sp, r, high):
    n = len(on)
    for j, f in enumerate(on):
        f.ang += sp; lag = (R.ph - 24 - f.ang - (n - 1 - j) * 300 / max(3, n)) % 360; f.ang -= min(sp * .55, (360 - lag) * .16) if lag > 12 else 0; f.rr += (r - f.rr) * .2; seat(me, f, high)
def against(c, me, on, R, b, n=15, r=44):             # the second turn runs against the first: a new band the other way takes b; before him they meet and break on each other
    keys.stage(2); Q = Ring(0, 292, 11); Q.low = Q.rev = True; Q.SP = 0; Q.r = 13; Q.long = 170; me.runs.append(Q); goal = [70 - 48 * j for j in range(len(on))]; go = []; got = False; b.rr = r
    for f, g in zip(on, goal): e = (g - f.ang) % 360; go.append(e + (360 if e < 110 else 0))
    A0 = [f.ang for f in on]
    for i in range(n):
        k = (i + 1) / n; Q.ph = 292 - 182 * EASE['both'](k) ** .9 - 6; Q.r = lerp(13, r, min(1, (i + 1) / 7)); turn_with(me, Q.ph - 46, -4); R.ph += go[0] / n
        for f, a, g in zip(on, A0, go): f.ang = a + g * k; f.rr += (r - f.rr) * .3; seat(me, f)
        th = math.degrees(math.atan2((b.y - me.y) / RY, b.x - me.x)) % 360
        if not got and Q.ph <= th + 12: got = True; takes(c, me, b, th, math.hypot(b.x - me.x, (b.y - me.y) / RY)); i0, a0 = i, th
        if got: b.ang = lerp(a0, 110, (i - i0 + 1) / (n - i0)); b.rr += (r - b.rr) * .4; seat(me, b, 0, -1)
        yield
    X, Y = me.x, me.y + 21; burst(c, 'meet', me.level, X, Y, 9); halt(c, 3); c.jolt = 4; R.dying = Q.dying = 1; keys.let('heavy'); me.turned = 0; sods(c, X, Y, 1); sods(c, X, Y, -1); a = on[0]
    toss(c, a, 3.6, 2.8, 17); toss(c, b, -3.6, 2.8, 17)
    for f in on[1:]: toss(c, f, 3.4, 3.6, 14, -.9)
def there_back(c, me, X=58, w=1, behind=62, key='heavy'):     # heavy at 2: the shove goes out, turns where the stick points and comes back past him: ahead and behind with one
    keys.tap(key); me.guard = False; keys.stick(w); yield from me.play(Key(S['draw'], 7, -4, 'both'), Key(S['draw'].but(sink=-5), 2, -1)); [setattr(q, 'dying', 1) for q in me.runs]; yield from me.play(Key(S['shove'], 2, 9, 'snap', 'nf')); l = me.level; x0, y0, t0 = me.x, me.y, c.t; me.turned = 0; c.jolt = 3
    W = walk([(14, 1), (X * .55, 0), (X - 8, -3), (X + 4, 3), (X - 6, 12), (X * .5, 15), (0, 16), (-behind * .55, 13), (-behind, 5), (-behind - 8, 0)], 1); N = len(W); got = []; T = 24; at = lambda k: clamp(int(N * (EASE['out'](min(1, (k + 1) / 10)) * .36 if k < 9 else lerp(.359, 1, ((k - 8) / (T - 9)) ** 1.15))), 6, N - 1)
    def d(sc, t):
        k = t - t0
        if k > T + 8: return
        e = clamp(1 - (k - T) / 8, 0, 1); h = at(min(k, T - 1)); a = max(0, h - round((58 if 6 < k < 13 else 92) * min(1, (k + 2) / 7) * (.25 + .75 * e))); P_ = [W[round(a + (h - a) * z / 6)] for z in range(7)]; up = (11 if k < 9 else 15) * e * min(1, k / 3); x, y = P_[-1]; g = 1 if W[h][0] >= W[max(0, h - 3)][0] else -1
        for i, (seed, wd, o, hd) in enumerate(((5, 8.5, 0, 1), (8, 5, 5, .7))):
            pts = [(px, py + o * (1 - j / 6)) for j, (px, py) in enumerate(P_[:-1])] + [(x - 2 * g, y - up * .6 * hd), (x - 5 * g, y - up * 1.5 * hd)]; q = flow(l, [(px * w, py) for px, py in pts], (1.6 * e, wd * (.3 + .7 * e)), seed, tail=clamp(.5 + (1 - e) * .45, .4, .95), head=.3 + .4 * (1 - e), split=5 - i, slits=5, peel=2 if e > .7 else 0, lip=-w * g if k < 9 else w); lo = {p: v for p, v in q.items() if p[1] > 7}; hi = {p: v for p, v in q.items() if p[1] <= 7}
            sc.put(Cell(hi, True), x0, y0, shadow=False, z=-3 + i if k > 9 else 2 + i); sc.put(Cell(lo, True), x0, y0, shadow=False, z=17 + i)
    c.each.append(d)
    def g():
        for k in range(T):
            hx, hy = W[at(k)]; dx = 1 if k < 9 else -1
            for o in c.foes:
                if o.hidden or o in got or getattr(o, 'done', 0): continue
                if abs(o.x - x0 - hx * w) < 15 and (k > 11 or (o.x - x0) * w > 0):
                    got.append(o); burst(c, 'back' if k < 9 else 'row', l, o.x, max(o.y, y0), 11, dx * w); halt(c, 2); toss(c, o, dx * w * (1.8 if len(got) != 2 else 1.1), 4.2 if len(got) != 2 else 5, 16, 0 if len(got) != 2 else -.4)
            yield
    c.go(g()); yield from me.play(Key(S['shove'].but(lean=.38), 2, 3, 'out'), Key(S['shove'], 5, 0, 'both')); keys.stick(-w)
    yield from me.play(Key(S['front'].but(sink=-6, far=(21, -7)), 4, -5, 'both')); me.dir = 'left' if w > 0 else 'right'; yield from me.play(Key(S['cross'].but(lean=.04, sink=-6), 3, 0, 'out'), Key(S['cross'].but(lean=.26, far=(22, -8)), 3, 3, 'snap', 'f'), Key(S['cross'].but(lean=.22, far=(21, -8)), 9, 0, 'out'))
def broke(c, b, w=1, up=0):                          # a big one breaks: cracks for three frames, then six thin plates, navy and rust, and the horn in two; all of it gone 12 frames later
    if b.hidden: return
    q = dict(b.cell().px); b.hidden = True; b.tok = object(); b.grip = None; x0, y0, l0, t0 = b.x, b.y, b.lift + up, c.t; f = b.f; R = random.Random(4); P = {}
    for (x, y), v in q.items(): n = ('bell' if x * f > 4 else 'pipe') if y <= -19 else (y > -7) * 4 + (y > -13) * 2 * (y <= -7) + (x + (noise2(y // 2, 3) - .5) * 4 > 1); P.setdefault(n, {})[x, y] = v
    TO = dict(o='n', s='b', e='b', u='n', w='k'); FLY = {'bell': (3.0, 4.6, 14), 'pipe': (-.9, 4.0, -13), 0: (1.0, 3.4, -11), 1: (2.9, 3.0, 12), 2: (.5, 2.4, 9), 3: (2.2, 2.0, 10), 4: (-.2, 1.0, 0), 5: (1.4, .9, 6)}; B = {}
    for n, r in P.items(): mx, my = round(sum(x for x, _ in r) / len(r)), round(sum(y for _, y in r) / len(r)); B[n] = (mx, my, Cell(ink({(x - mx, y - my): (TO.get(v, v) if n in (0, 3) else v) for (x, y), v in r.items() if n in ('bell', 'pipe') or (x * 2 + y * 3) % 11 > 2}), True))
    def d(sc, t):
        k = t - t0
        if k < 3: px = {p: 'k' if abs(p[0] * w + p[1] * .5 + 7 + (noise2(p[1] // 2, 7) - .5) * 6) < 1.2 * (k + 1) or v == 'k' else 'W' if k == 0 and v in 'oue' else v for p, v in q.items()}; sc.put(Cell(px, True), x0 + (k % 2) * w, y0, lift=l0, shadow=False, z=6); return
        j = k - 3
        if j > 26: return
        for n, (mx, my, cell) in B.items():
            vx, vu, spin = FLY[n]; h = l0 - my; T = (vu + math.sqrt(vu * vu + .84 * h)) / .42; i = min(j, T); a = round(spin * i * w / 15) * 15; r = rot(cell, a) if a else cell; e = max((j - T) / 7, (j - 17) / 8)
            if e > 0: r = Cell({p: v for p, v in r.px.items() if noise2(p[0] // 2, p[1] // 2, 3) > e}, True)
            sc.put(r, x0 + mx + vx * i * w, y0 + 1, lift=max(3, h + vu * i - .21 * i * i), shadow=False, z=5)
    c.each.append(d); c.thud(x0, y0, 1.1); c.jolt = 5
_old = rp.gone_big
rp.gone_big = lambda c, b, w=1, **k: broke(c, b, w) if isinstance(b, Big) else _old(c, b, w, **k)
def let_go(c, me, on, R, key='heavy'):               # each off along the way it was going
    keys.let(key) if key else 0; R.dying = 1; me.turned = 0
    for i, f in enumerate(on): t = math.radians(f.ang + 35); v = math.cos(t) * 4.4; low = f.y > me.y + 8; m = 3.4 if low else 1.6; toss(c, f, v if abs(v) > m else math.copysign(m, v), 1.0 if low else 2.2 + .4 * (i % 3), 15, math.sin(t) * .7)
def at_it(c, me, on, R, b, n=6, slow=17):                     # the ring slows; each is let go as it comes round before him, at another place of the big one: its feet, its back, its crown; the last breaks it
    AIM = ((11, 1, 'low'), (12, 9, 'cross'), (4, 24, 'rise')); w = -1 if b.x < me.x else 1; q = list(on); k = 0; sp = 21; pose = None; me.dir = 'left' if w < 0 else 'right'; wait = 0
    def go(f, i):
        x0, y0, l0 = f.x, f.y, f.lift; dx, up, _ = AIM[i]; X = b.x - w * (dx + 5)
        for j in range(n): t = (j + 1) / n; f.x = lerp(x0, X, t); f.y = lerp(y0, b.y + 1, t); f.lift = lerp(l0, up, t) + math.sin(t * math.pi) * (3, 6, 12)[i]; f.turn += w * 40; f.stunned = 20; yield
        b.hit(0, 0, 0, 40, size=.6, scrap=False); sods(c, b.x, b.y, w, 5) if i == 0 else c.burst('steel', X, b.y, up + 8, 6, 2.6, 0 if w < 0 else 180, 120, lift=2, shape='shard', rest=8, streak=0, life=14); halt(c, 2 + (i == 2)); c.jolt = 2 + i; b.done = True
        yield; yield; f.turn = 0; gone(c, f, -w)      # it breaks ON the big one
        if i == 2: broke(c, b, w); return
        for j in range(6): b.lean = w * (-.34, .4)[i] * math.sin((j + 1) / 7 * math.pi); b.x += w * (.3, .9)[i]; b.stunned = 12; yield
        b.lean = 0
    while q:
        sp = max(slow, sp - 1.5); R.ph += sp; wait -= 1; b.stunned = max(b.stunned, 6)
        for f in on:
            if f in q: f.ang += sp; f.rr += (44 - f.rr) * .2; seat(me, f, 5)
        f = min(q, key=lambda f: (105 - f.ang) % 360 if (f.ang - 105) % 360 > sp + 2 else -1)
        if (f.ang - 105) % 360 <= sp + 2 and wait <= 0: q.remove(f); c.go(go(f, k)); pose = AIM[k][2]; k += 1; wait = 6
        me.p = me.p.mix(S[pose] if pose else S['front'], .55); yield
    R.dying = 1; keys.let('heavy'); me.turned = 0; yield from me.play(Key(S['rise'].but(lean=.3), 3, 3, 'out'), Key(S['rise'], 12, 0, 'out'))
def hurt(c, me, f, dx=9):                            # a blow taken: a dent at his guard, no star; he gives ground on his feet, both palms still up. dx: where to on the view
    keys.say('too early: that one gets through'); me.flash = 1; halt(c, 2); w = 1 if dx > 0 else -1; put(c, lambda k: dent(1, k, 7) if k < 4 else {}, me.x - 9 * w, me.y + 2, 14, 14, 5, w); f.hit(0, 0, 0, 14, size=.4, scrap=False); yield from me.play(Key(S['right'].but(lean=-.1, sink=-6), 3, dx * me.f, 'out', ' '), Key(S['right'].but(sink=-6), 6, dx * .4 * me.f, 'out'))
