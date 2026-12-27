# round_play.py: the moves of The Round Hands, set a, Turned Aside. nothing he does strikes: who comes is caught by the band, slides round him on it with its legs in the
# water and leaves where the stick points. Hands: him as an actor; he owns the running bands (one more for each he turned) and catches by himself while he stands guard.
# send(): off the band into the next; flood(): all of it given back; reel(): he turns the ring itself. a move is a generator (c, me, ..)
from round_man import *
from round_band import *
from round_shapes import dart, flow, torn_
from weights_play import gone, gone_big, Foe, put, lie
RID = 29                                            # how far out they ride
OUT = dict(left=115, up=182, right=278, down=358)   # where on the ring they leave it, by the stick
WAY = dict(left=(-1, 0), right=(1, 0), up=(0, -1), down=(0, 1))
WALK = S_(sink=-9, near=(13, -6), far=(17, -13), elbow=(1, 1)); GO = S_(sink=-9, lean=.26, near=(9, -4), far=(18, -9), elbow=(1, 1)); SLIDE = S_(sink=-3, lean=.22, near=(-15, -12), far=(19, -11), feet=((-16, 0), (12, 0)), knee=(-.2, -1), elbow=(1, 1))
def clamp(v, a, b): return max(a, min(b, v))
def film(c, gen, tail=17, cap=210):
    end = []
    def g():
        yield from gen
        for _ in range(60):                          # the end is when the last one lies
            if all(f.hidden for f in c.foes): break
            yield
        end.append(len(c.sc.frames))
        while True: yield
    cap = int(os.environ.get('CAP', cap)); fr = c.film(g(), n=cap); e = end[0] if end else cap; print(f'  scene over at {e}', file=sys.stderr); return fr[:min(cap, e + tail)]
def halt(c, n):                                     # the frame stands still one later, when what was struck has its own colours again
    def g(): c.stop = max(c.stop, n); yield
    c.go(g())
class Run:                                          # one band as it runs: born thin at his heel, its head hunts who rides it, it lies down when let go
    SP = 13
    def __init__(s, k, ph, seed): s.k, s.ph, s.seed, s.t, s.dying, s.rider, s.r = k, ph, seed, 0, 0, None, None
    def step(s):
        s.t += 1; s.dying += s.dying > 0; sp = s.SP - s.k * 2
        if s.rider: e = (s.rider.ang + 34 - s.ph) % 360; sp = s.rider.sp + (e * .3 if e < 200 else (e - 360) * .12)
        s.ph += sp
    def draw(s, me, sc):
        k = s.k; g = min(1, s.t / 7); d = max(0, 1 - s.dying / 9)
        if d <= 0: return
        first = me.turned < 1 or k == 0; r = (s.r or (25, 33, 42)[k]) * (.7 + .3 * EASE['out'](g)) * (1 + (1 - d) * .15); q = orbit(me.level, s.ph, s.seed, r, max(24, (230, 165, 125)[k] * g * d), k=(1, .75, .6)[k] * (.5 + .5 * g) * (.4 + .6 * d), n=(5, 4, 3)[k], high=d, run=s.t * .12,
            load=() if d < 1 else (((34, 'stone', 2.6), (150, 'leaf', 2)), ((60, 'leaf', 2),), ((40, 'stone', 2),))[k] if not s.r else ((30, 'stone', 3), (96, 'leaf', 2), (170, 'stone', 2.2)))
        sc.put(Cell(q[0], True), me.x, me.y, shadow=False, z=-4 - k); sc.put(Cell(q[1], True), me.x, me.y, shadow=False, z=RID * RY + 3 + k)
class Hands(Him):
    def __init__(s, c, x, y, level):
        super().__init__(c, x, y, level, tone={1: 'Wso', 2: 'Wyb', 3: 'pnk'}[level]); s.rest = s.p = S['stand']; s.runs, s.turned, s.guard, s.out, s.mark, s.sector, s.kn, s.riding = [], 0, False, 'left', None, None, 0, []; s.lick = 12; c.each.append(s.water)
    def man(s):
        p = s.live()
        if s.calm: d = (0, 0, 0, 1, 1, 1, 1, 0)[s.c.t // 6 % 8]; p = p.but(near=(p.near[0], p.near[1] + d), far=(p.far[0], p.far[1] + d))
        return Round(s.look, p, s.gear, s.chains if not s.calm else None)
    def settle(s, n=6): s.guard = False; yield from s.play(Key(s.rest, n, 0, 'both', lift=0)); s.p = s.rest; s.calm = True
    def dash(s, dx=40, n=8):                         # the slip: the band runs under him and carries him, his palms stay on who comes
        s.solid = False; back = (dx > 0) != (s.f > 0); w = 1 if dx > 0 else -1; L = s.level; t0 = s.c.t; x0 = s.x
        def lane(sc, t):
            k = t - t0
            if k < 16: h = s.x + w * 10; a = lerp(x0 - w * 12, h, clamp((k - 6) / 9, 0, .8)); q = flow(L, [(a - s.x, 2), ((a + h) / 2 - s.x, 4), (h - s.x, 1), (h + w * 5 - s.x, -4)], (.8, 3.4 * (1 - max(0, k - 9) / 9)), 4, tail=.6, head=.4, load=()); sc.put(Cell(q, True), s.x, s.y + 1, shadow=False, z=1)
        s.c.each.append(lane); yield from s.play(Key(SLIDE if not back else SLIDE.but(lean=-.02, feet=((-12, 0), (15, 0))), 2, 0), Key(SLIDE if not back else SLIDE.but(lean=-.02, feet=((-12, 0), (15, 0))), n, abs(dx) * (-1 if back else 1), smear=' ')); yield from s.play(Key(s.rest, 5, 0, 'both')); s.solid = True; s.calm = True
    # the bands
    def born(s, ph=None): s.runs.append(Run(len([r for r in s.runs if not r.dying]), 200 + 137 * len(s.runs) if ph is None else ph, 3 * len(s.runs) + 1))
    def drop(s): [setattr(r, 'dying', 1) for r in s.runs if not r.dying]
    def open(s, out=None):                           # light held: he plants his heel, the band is up, both palms wait
        s.guard = True; s.calm = False; s.out = out or s.out
        if not [r for r in s.runs if not r.dying]: s.born(150)
        s.c.burst('dirt', s.x - 9, s.y, 1, 4, 1.2, 180, 90, lift=1, shape='chip', rest=10, life=16, glow=False)
    def close(s): s.guard = False
    def water(s, sc, t):
        for r in s.runs: r.draw(s, sc)
        s.runs = [r for r in s.runs if r.dying < 10]
        if s.calm and not s.runs and abs(s.vx) < .1:       # at rest: the furrow his heel ploughs, and one low lick that runs round every 40 frames
            s.kn += 1; q = ring(s.level, 1, 24, s.level, a0=150, open_=clamp(330 - s.kn * 26, 60, 330)); s.mark = (s.x, s.y, q, s.kn); k = (s.kn - s.lick) % 44
            if s.kn > s.lick and k < 24: b = orbit(s.level, 150 + k * 15, 5, 24, 70 * math.sin(k / 23 * math.pi) + 8, k=.55, n=3, high=.4, load=()); sc.put(Cell(b[0], True), s.x, s.y, shadow=False, z=-6); sc.put(Cell(b[1], True), s.x, s.y, shadow=False, z=10)
        elif s.mark and s.kn: s.fade(); s.kn = 0
        if s.kn and s.mark: sc.flat(Cell(s.mark[2]), s.mark[0], s.mark[1])
    def fade(s):
        x, y, q, _ = s.mark; lie(s.c, lambda k: {p: v for p, v in q.items() if noise2(*p, 3) > k / 14}, x, y, 14); s.mark = None
    def tick(s):
        if s.guard: s.catch()
        for r in s.runs: r.step()
        super().tick()
    def catch(s):
        T = [f for f in s.c.foes + s.c.bolts if not f.hidden and not f.grip and not getattr(f, 'done', False) and f.stunned <= 0]
        for f in T:
            if math.hypot(f.x - s.x, (f.y - s.y) / RY) < RID + 5 and abs(f.lift) < 14 or getattr(f, 'bolt', False) and abs(f.x - s.x) < RID + 5: f.ang = math.degrees(math.atan2((f.y - s.y) / RY, f.x - s.x)); s.c.go(ride(s.c, s, f)); f.grip = True; s.riding.append(f); s.born(f.ang + 30) if s.hoard and len(s.riding) > 1 else None
        on = [f for f in s.riding]; near_ = on[-1] if on else min((f for f in T), key=lambda f: abs(f.x - s.x), default=None)
        if near_: a = near_.ang % 360 if near_ in on else (0 if near_.x > s.x else 180); want = 'right' if a < 42 or a > 318 else 'front' if a < 138 else 'left' if a < 222 else 'behind'
        else: want = s.sector or 'right'
        s.sector = want; s.p = s.p.mix(S[want], .55)
class Bolt:                                         # what is shot at him; on the band it swims round like the rest
    bolt = True; big = False; w = 6; high = 9; hidden = False; done = False; stunned = 0; grip = None
    def __init__(s, c, x, y, v, up=9): s.c, s.x, s.y, s.vx, s.vy, s.lift, s.ang, s.sp = c, x, y, v, 0, up, 0, 0; c.bolts.append(s); c.each.append(s.draw)
    def draw(s, sc, t):
        if s.hidden: return
        if not s.grip: s.x += s.vx; s.y += s.vy
        if not -20 < s.x < 196: s.hidden = True; return
        dx, dy = (s.vx, s.vy) if not s.grip else (-math.sin(math.radians(s.ang)), math.cos(math.radians(s.ang)) * RY); a = math.degrees(math.atan2(dy, dx)); q = {(x - 8, y - 2): v for (x, y), v in dart((0, 0)).items()}; q = {(-x, y): v for (x, y), v in q.items()} if abs(a) > 90 else q; a = a if abs(a) <= 90 else a - 180
        sc.flat(Cell({(x, 0): 'g' for x in range(-6, 7)}), s.x, s.y); sc.put(rot(Cell(q, True), round(a / 15) * 15) if abs(a) > 8 else Cell(q, True), s.x, s.y, lift=s.lift, shadow=False, z=.3)
def come(c, x, x1, n=30, big=False, y=None): y = c.me.y if y is None else y; f = Foe(c, x, y, big=big, dir='left' if x > x1 else 'right'); f.way = (x1, y); f.speed = abs(x - x1) / n; return f
def begin(level, x=88, y=76): c = Stage(); c.bolts = []; c.outward = True; me = Hands(c, x, y, level); return c, me
def spray(c, l, x, y, up, way, n=5, p=2.2):         # what comes off the band: drops, chalk, chips
    c.burst({1: 'dirt', 2: 'steel', 3: 'stone'}[l], x, y, up, n, p, way, 80, lift=1.6, shape={1: 'chip', 2: 'flake', 3: 'chip'}[l], rest=6, life=15, streak=0)
def ride(c, me, f, turns=0, sp=17, r=RID):          # it slides round him ON the band, legs in the sheet, and leaves where the stick points
    a = math.degrees(math.atan2((f.y - me.y) / RY, f.x - me.x)); f.ang = a; f.sp = sp; free = [q for q in me.runs if not q.rider and not q.dying]; run = min(free, key=lambda q: q.k) if free else None
    if run: run.rider = f; r = (RID, 35, 42)[run.k] if me.hoard else r
    end = OUT[me.out]
    while end - a < 60: end += 360
    end += turns * 360; r0 = math.hypot(f.x - me.x, (f.y - me.y) / RY); l0 = f.lift; i = 0; spray(c, me.level, f.x, f.y, 3, 0 if f.x < me.x else 180); big = f.big; sp = f.sp = sp * (.72 if big else 1)
    while f.ang < end or f in me.riding and me.hoard and not getattr(f, 'free', 0):
        if me.hoard:                                 # kept on it: they go round and round till each is let go
            if getattr(f, 'free', 0) == 1: f.free = 2; end = OUT[f.to]; end += 360 * math.ceil((f.ang + 20 - end) / 360)
        f.ang += sp * min(1, .6 + i * .15); i += 1; q = lerp(r0, r + (4 if big else 0), min(1, i / 4)); t = math.radians(f.ang); x, y = me.x + q * math.cos(t), me.y + q * RY * math.sin(t); f.dir = 'left' if x > f.x and not big else 'right' if not big else ('right' if x > me.x else 'left');      # a big one is turned so that its horn looks outward, its back to him
        f.x, f.y = x, y
        if not getattr(f, 'bolt', 0): f.stunned = 12; f.lift = lerp(l0, 1 + math.sin(i * 1.1) * .8, min(1, i / 3)); f.turn = 0 if big else (-14 if f.x < me.x else 14); f.lean = -.25 * (1 if math.sin(t) < 0 else -1) * (-1 if big else 1) * (.6 if big else 1)
        if i % 3 == 0: spray(c, me.level, x, y + 2, 2, math.degrees(t), 2, 1.4)
        yield
    if run: run.rider = None
    me.riding.remove(f); f.turn = f.lean = 0; out = getattr(f, 'to', me.out); me.turned += 1
    if me.hoard:
        if run: run.dying = 1                        # its ring goes off with it
    elif len([q for q in me.runs if not q.dying]) < min(3, me.turned) and me.keep: me.born(f.ang + 40)
    f.way = None; send(c, me, f, *WAY[out])
Hands.keep = True; Hands.hoard = 0
def loose(me, i, out): f = [f for f in me.riding if not getattr(f, 'free', 0)][i]; f.to = out; f.free = 1
def burst(c, kind, l, x, y, up, w=1):               # where one of them meets another: each its own drawing, two frames whole, then its torn pieces
    SP = dict(meet=[(-20, 12, 3.4, 5), (34, 9, 3, 3), (-75, 11, 3, 4), (160, 7, 2.6, 2), (110, 6, 2.4, 2)], row=[(-4, 21, 3.4, 6), (180, 10, 2.8, 3), (-52, 12, 3, 5), (48, 9, 2.6, 4)], high=[(-88, 20, 3.6, 5), (-50, 12, 3, 4), (-130, 13, 3, -4), (20, 7, 2.6, 2)], back=[(-12, 26, 4.4, 9), (22, 18, 4, 7), (-48, 20, 4, 8), (70, 11, 3.4, 5), (180, 9, 3, 3)])[kind]
    small = whirl([(a, round(n * .6), b * .8, d * .5) for a, n, b, d in SP], l); full = whirl(SP, l)
    def gone_(k):
        q = {}
        for a, n, b, d in SP: t = math.radians(a); u, v = math.cos(t), math.sin(t); q.update(band(l, [(u * n * z - v * d * z * z, v * n * z + u * d * z * z) for z in (.6 + k * .15, .85 + k * .15, 1.1 + k * .14, 1.25 + k * .12)], .5, b * (.6 - k * .13), round(a) % 9, tail=.5, split=2, slits=0, peel=0, head=.4))
        return q
    torn = [gone_(k) for k in range(3)]; put(c, lambda k: small if k == 0 else full if k == 1 else torn[k - 2] if k < 5 else {}, x, y + 2, up, 14, 6, w)
def toss(c, f, vx, up, spin=14, vy=0, n=80):        # struck by another: a frame white where it stands, two with the blow, then it flies and breaks where it comes down
    f.tok = tok = object(); f.done = True; f.way = None; f.hit(0, 0, 0, 30, size=.7, scrap=True); f.grip = True; w = 1 if vx >= 0 else -1
    def g():
        yield
        for _ in range(2): f.x += vx * .6; f.y += vy * .6; f.lift += up * .5; f.turn += spin * w * .4; yield
        u = up
        for i in range(n):
            f.x = clamp(f.x + vx, 14, 162); f.y += vy; f.lift += u; u -= .42; f.turn += spin * w; f.stunned = 20
            if f.lift <= 0: break
            yield
            if f.tok is not tok or f.hidden: return
        f.lift = 0; f.turn = 0; gone(c, f, w)
    c.go(g())
def shoved(c, me, f, w, d=22, brk=False):           # a big one that is run into: it gives a step, its plates ring; brk: it has had enough
    f.hit(0, 0, 0, 16, size=1.2); f.tok = object(); f.grip = True
    def g():
        yield; yield
        for i in range(10): f.x += w * d * .1 * (1.9 - i * .2); f.lean = .3 * w * (1 - i / 10); yield
        f.lean = 0; f.grip = None
        if brk: gone_big(c, f, w)
    c.go(g())
def send(c, me, f, dx, dy, v=6.5, n=26, hop=0):        # off the end of the band: a low slide over a slick; who stands in its way is what it was for
    f.grip = True; bolt = getattr(f, 'bolt', False); big = f.big; v = v * (1.25 if bolt else .8 if big else 1); f.tok = tok = object(); f.done = not big; l = me.level; x0, y0 = f.x, f.y; f.sent = True
    if bolt: f.vx, f.vy = dx * v, dy * v * .7
    def slick(k):
        if big or bolt or k > 13: return {}
        L = clamp((f.x - x0) * dx + (f.y - y0) * dy, 2, 60) * (1 - max(0, k - 7) / 8); return flow(l, [(-dx * L * z, -dy * L * z + 2 - 3 * (z < .05)) for z in (1, .6, .25, -.12)], (.6, 3), 7, tail=.6, head=.3, load=(), lip=-1 if l < 3 else .01)
    if big: n = 9; f.dir = 'left' if dx < 0 else 'right'
    t0 = c.t; c.each.append(lambda sc, t: sc.put(Cell(q, True), f.x, f.y, shadow=False, z=.4) if t - t0 < 14 and not f.hidden and (q := slick(t - t0)) else None)
    def g():
        w = dx or (1 if f.x < me.x else -1); hits = 0
        for i in range(n):
            u = v * (1 - (i / n) ** 2 * .75); f.x += dx * u; f.y += dy * u * .55; lane = (me.y + (3 if dx else 0), me.x + (RID if dy > 0 else -RID)); f.y += (lane[0] - f.y) * .16 * bool(dx); f.x += (lane[1] - f.x) * .16 * bool(dy)
            if not bolt: f.lift = 1.5 + math.sin(min(1, i / (11 if hop else 8)) * math.pi) * (hop or 3); f.stunned = 12; f.turn = 0 if big else 9 * w * min(3, i)
            for o in c.foes:
                if f.lift > 9 or o is f or o.hidden or o.grip or getattr(o, 'done', 0): continue
                if abs(o.x - f.x) < (o.w + f.w) * .86 and abs(o.y - f.y) < 9 and (o.x - f.x) * dx + (o.y - f.y) * dy >= -2:
                    hits += 1; X, Y = (f.x * .45 + o.x * .55), max(o.y, f.y); burst(c, ('meet', 'row', 'high')[min(2, hits - 1)] if not big else 'back', l, X, Y, 11, w); halt(c, 2); c.jolt = 2
                    if o.big: shoved(c, me, o, w, 12)
                    else: toss(c, o, dx * 2.6 if dx else 1.4 * w, 3.4 if dx else 2.4, 17, dy * .3)
                    if bolt: f.hidden = True; return
                    if not big: yield; yield; toss(c, f, -dx * 1.1 if dx else -1.5 * w, 3 if dx else 2.2, 13); return
            yield
            if f.x < 16 or f.x > 160 or f.y < 40: break
        if bolt: f.grip = None; return
        if big: f.lift = 0; f.lean = 0; f.grip = None; f.stunned = 10; f.sent = False; c.thud(f.x, f.y, .8); return
        f.lift = .1; toss(c, f, dx * 1.2, 2.2, 13)
    c.go(g())
def pushed(c, me, f, pose, w=None, wait=5, key='light', post=3, v=5.5, dy=0, hop=0):      # light: a soft push, one palm laid on, and it goes on sliding over a slick into the next
    w = w or me.f; keys.tap(key) if key else 0; P0 = dict(push=S['right'].but(lean=-.05, near=(-13, -10), far=(8, -13)), cross=S['right'].but(lean=-.04, far=(-6, -14), near=(9, -5)), low=S['low'].but(lean=.12, sink=-2, near=(-10, -3)), rise=S['low'].but(near=(4, 2), sink=-2))[pose]
    yield from me.play(Key(P0, wait, 0, 'both')); q = S[pose].near if pose != 'cross' else S[pose].far; go = clamp((f.x - me.x) * w - f.w - q[0] + 1, -8, 14); yield from me.play(Key(S[pose], 2, go, 'snap', 'n' if pose != 'cross' else 'f'))
    f.hit(0, 0, 0, 14, size=.5, scrap=False); f.tok = object(); f.grip = True; f.way = None; press_(c, me.level, me.x + w * (q[0] + 2), me.y, -q[1] + 8, w); yield; yield from me.play(Key(S[pose].but(near=(q[0] + 2, q[1])) if pose != 'cross' else S[pose].but(far=(q[0] + 2, q[1])), 2, 2, 'out')); send(c, me, f, w, dy, v, hop=hop); yield from me.play(Key(S[pose], post, 0, 'out'))
def press_(c, l, x, y, up, w): put(c, lambda k: dent(l, k, 7) if k < 4 else {}, x, y + 2, up, 15, 5, w)     # what a palm does to the air: a small dent, never a star
def flood(c, me, X, w=1, lift=1.0, n=17, riders=(), brk=True):     # heavy: the ring opens and runs out straight; one row of strands for each it was wound; who stands in it rides its crest and falls behind it
    l = me.level; N = max(1, min(3, me.turned)); me.runs.clear(); me.turned = 0; t0 = c.t; x0 = me.x; y0 = me.y; H = [0]; c.jolt = 4; got = []
    def head(k): return X * (EASE['out'](min(1, (k + 1) / 8)) * .92 + .08)
    def d(sc, t):
        k = t - t0
        if k > n + 5: return
        h = head(k); a = max(0, k - 7) / (n - 3); s0 = lerp(-20, h * .8, min(1, a)); e = clamp(1 - (k - n + 4) / 9, 0, 1); L = max(16, h - s0); up = min(1, h / 40) * e * lift
        ways = [([(s0, 2), (s0 + L * .2, 8), (s0 + L * .45, 9), (s0 + L * .75, 5), (h - 6, -1), (h, -13 * up), (h - 5, -24 * up)], 5, 4), ([(s0 + 8, -4), (s0 + L * .4, -7), (s0 + L * .72, -9), (h - 18, -17 * up), (h - 20, -31 * up)], 8, 3), ([(s0 + 4, 11), (s0 + L * .4, 14), (s0 + L * .7, 12), (h - 14, 4)], 11, 2)][:N]
        for i, (pts, seed, b) in reversed(list(enumerate(ways))):
            q = flow(l, [(x * w, y) for x, y in pts], (1.4 * e, ((6, 8.5, 10)[l - 1], 6, 4.5)[i] * (.35 + .65 * min(1, h / 50)) * (.25 + .75 * e)), seed, tail=clamp(.45 + a * .5, .4, .95), head=clamp(.3 + (1 - e) * .5, 0, .8), split=(6, 4, 3)[i], slits=(6, 4, 2)[i] + round(6 * a), peel=2 if e > .6 else 0, lip=-w,
                **({} if l < 3 or e < .7 else dict(load=((.35, 0, 'leaf', 2), (.55, .2, 'stone', 4), (.7, -.4, 'stone', 2.6), (.9, 0, 'stone', 3)) if i == 0 else ((.6, 0, 'stone', 3), (.8, 0, 'leaf', 2))))); sc.put(Cell(q, True), x0, y0 + 1, shadow=False, z=(4, -4, 8)[i])
    c.each.append(d)
    def g():
        for o in riders: got.append(o); carried(c, o, w, lambda: x0 + w * H[0], len(got))
        for k in range(n):
            h = head(k); H[0] = h
            for o in c.foes:
                if o.hidden or o in got or getattr(o, 'done', 0) and not o.stunned > 0: continue
                if 6 < (o.x - x0) * w < h + 6 and abs(o.y - y0) < 24:
                    got.append(o); burst(c, 'back' if len(got) == 1 else 'row' if len(got) == 2 else 'meet', l, o.x, max(o.y, y0), 12, w); halt(c, 2 if len(got) == 1 else 1); o.way = None
                    if o.big: shoved(c, me, o, w, 26, brk)
                    else: carried(c, o, w, lambda: x0 + w * H[0], len(got))
            yield
    c.go(g())
def carried(c, f, w, crest, i):                     # on the crest of it: white where it stands, two frames, then up on the head of the flood, turning, and off it
    f.tok = object(); f.done = True; f.hit(0, 0, 0, 40, size=.7); f.grip = True
    def g():
        yield; y1 = f.y
        for k in range(8): f.x += clamp(crest() + w * (4 - i * 9) - f.x, -11, 11); f.lift += (10 + 9 * (i % 3) - f.lift) * .3; f.turn += w * (20 + 4 * i); f.stunned = 20; yield
        f.lift = max(1, f.lift); u = 2.2 + .5 * (i % 3); 
        while f.lift > 0: f.x = clamp(f.x + w * (2.2 - .3 * i), 13, 163); f.lift += u; u -= .42; f.turn += w * 18; f.stunned = 20; yield
        f.lift = 0; f.turn = 0; gone(c, f, w)
    c.go(g())
def shove(c, me, X=None, w=None, riders=(), key='heavy', wait=7, brk=True, lift=1.0):       # heavy: he draws it in, one deep step, both palms, and all he turned is given back
    w = w or me.f; N = max(1, min(3, me.turned)); X = min(X or (46, 66, 82)[N - 1] + 6 * me.level, 156 - me.x if w > 0 else me.x - 20); keys.tap(key) if key else 0; me.guard = False
    yield from me.play(Key(S['draw'], wait, -4, 'both'), Key(S['draw'].but(sink=-5), 2, -1)); [setattr(r, 'r', None) for r in me.runs]; yield from me.play(Key(S['shove'], 2, 9, 'snap', 'nf')); flood(c, me, X, w, lift, brk=brk, riders=riders); lie(c, lambda k: {p: v for p, v in furrow(X + 6).items() if k < 24 or noise2(*p, 3) > (k - 24) / 14}, me.x, me.y + 3, 38, w)
    yield from me.play(Key(S['shove'].but(lean=.38), 2, 3, 'out'), Key(S['shove'], 7, 0, 'both'), Key(S['shove'].but(lean=.3, sink=-7), 5, -7, 'both'))
def furrow(n):                                      # what the flood leaves: torn turf along its way, two tones, never one line
    q = {}
    for j, (y, a, b) in enumerate(((0, 0, .8), (4, .12, 1), (8, .05, .62))):
        for x in range(round(14 + a * n), round(b * n)):
            if soft(x * .5, j * 9, 4) > .36: Y = y + round((soft(x * .25, j * 5, 8) - .5) * 4); q[x, Y] = 'w'; q[x, Y + 1] = 'g'
    return q
def reel(c, me, turns=1.0, out=None, top=17, high=0, r=44, key='heavy', hold=0, stages=1):   # heavy held: he turns the ring itself; who stands in it goes round, faster and faster, and out
    l = me.level; keys.press(key, stages) if key else 0; me.guard = False; L = [f for f in c.foes if not f.hidden and not getattr(f, 'done', 0)]; me.runs = [q for q in me.runs if not q.dying][:1]
    if not me.runs: me.born(200)
    R = me.runs[0]; R.rider = None; R.SP = 5; w0 = EASE['both']; steps = ('wide', 'left', 'behind', 'right', 'front')
    for i in range(9): me.p = me.p.mix(S['wide'].but(sink=-3), .4); me.calm = False; R.r = lerp(25, r, w0((i + 1) / 9)); yield
    on = []; a = 0; i = 0; full = turns * 360; stood = 0; m = 0
    while a < full or (hold and i < hold):
        R.SP = lerp(5, top, min(1, i / 16)); a += R.SP; i += 1; sec = ('wide', 'left', 'behind', 'right')[int(a // 90) % 4]; me.p = me.p.mix(S[sec].but(sink=-5 if sec != 'wide' else -6), .5)
        if stages > 1 and int(a / full * stages) + 1 > m and key: m = int(a / full * stages) + 1; keys.stage(min(m, stages))
        for f in L:
            if f in on or f.hidden: continue
            z = math.hypot(f.x - me.x, (f.y - me.y) / RY); th = math.degrees(math.atan2((f.y - me.y) / RY, f.x - me.x)) % 360
            if z < r + 22 and (R.ph - th) % 360 < 40: on.append(f); f.grip = True; f.way = None; f.ang = th; f.rr = z; f.hit(0, 0, 0, 30, size=.5, scrap=False); spray(c, l, f.x, f.y, 3, th, 5)
        for j, f in enumerate(on): f.ang += R.SP; lag = (R.ph - 24 - f.ang - (len(on) - 1 - j) * 300 / max(3, len(on))) % 360; f.ang -= min(R.SP * .55, (360 - lag) * .16) if lag > 12 else 0; f.rr += (r - f.rr) * .2; t = math.radians(f.ang); f.x, f.y = me.x + f.rr * math.cos(t), me.y + f.rr * RY * math.sin(t); f.lift += ((2 + high * min(1, a / full) * (.6 + .4 * math.sin(f.ang * .05))) - f.lift) * .2; f.turn = (f.turn + (8 if high else 0)) if high else (-16 if f.x < me.x else 16); f.stunned = 20; f.dir = 'left' if math.sin(t) < 0 else 'right'
        if i % 2 == 0: t = math.radians(R.ph); spray(c, l, me.x + r * math.cos(t), me.y + r * RY * math.sin(t), 3, R.ph, 2, 1.8)
        yield
    return on
def fling(c, me, on, end='out', key='heavy'):       # let go: each goes off along the way it was going; two that meet break on each other
    keys.let(key) if key else 0; R = me.runs[0]; R.dying = 1; me.turned = 0
    for i, f in enumerate(on):
        t = math.radians(f.ang + 35); v = math.cos(t) * 4.4; toss(c, f, v if abs(v) > 1.6 else math.copysign(1.6, v), 2.2 + .4 * (i % 3), 15, math.sin(t) * .7)
def hurt(c, me, f, dx=-10):                         # a blow taken: he gives ground on his feet, both palms still up
    keys.say('too early: that one gets through'); me.flash = 1; halt(c, 2); put(c, lambda k: whirl([(180, 9, 3, 3), (120, 7, 3, 2), (-110, 8, 3, 3)], 1) if k < 2 else {}, me.x + 8 * (1 if dx < 0 else -1), me.y + 2, 14, 14, 3); f.hit(0, 0, 0, 14, size=.4, scrap=False); yield from me.play(Key(S['right'].but(lean=-.1, sink=-6), 3, dx * me.f, 'out', ' '), Key(S['right'].but(sink=-6), 6, dx * .4 * me.f, 'out'))
