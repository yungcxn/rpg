# was_b.py: set b, The Answer. who strikes him strikes what he was: he stands behind it. the heavy goes through, his back to it, and then it feels it.
# taken() he is hit and it was not him | went() (was_foe) he runs through them, and what stands there is only what was left of it: it does not know it yet
from was_thru import *
import was_hit
SEE = bool(os.environ.get('SEE'))
S.update(palm=S['hand'].but(near=(21, -2), lean=.28, feet=((8, 0), (-13, 0))), wind=S_(sink=-9, lean=-.1, near=(-15, -6), far=(11, -9), feet=((-9, 0), (5, 0)), elbow=(1, .4)),
    open_=S_(view='open', lean=0, near=(-19, 1), far=(18, 1), feet=((-5, 0), (5, 0)), sink=-12), bent=S_(sink=-6, lean=.42, near=(-17, -10), far=(-13, -15), feet=((-13, 0), (9, 0)), knee=(.2, .4)),
    out_=S_(sink=-13, lean=.08, near=(-17, -2), far=(-13, 4), feet=((8, -11), (-4, 1)), knee=(1, 0), front=(1, 0, 1, 0)),
    past=S_(sink=-8, lean=.4, near=(-18, -11), far=(-16, -4), feet=((14, -2), (-16, -3)), knee=(.5, .3)), low=S_(lean=-.26, near=(-15, -9), far=(-3, -13), feet=((20, -11), (-3, 0)), knee=(-.6, 0), front=(1, 0, 1, 0)), under=S_(view='open', lean=0, near=(-15, -2), far=(8, -3), elbow=(.8, -2.8), feet=((-10, 0), (8, 0))),
    heelup=S_(lean=.02, **BACK, feet=((-9, -5), (5, 0)), knee=(.3, -.2)), tread=S_(lean=.06, near=(-17, -4), far=(-14, 2), feet=((-9, 0), (6, 0)), sink=-10))
class Man2(Swift):
    """sunk: so far he still stands in the ink he comes up from"""
    sunk = 0
    def cell(s): q = super().cell(); return Cell({(x, y + round(s.sunk)): v for (x, y), v in q.px.items() if y + s.sunk <= 1}, q.glow) if s.sunk else q
class Mark:                                          # what a foe aims at: it says when it was struck
    def __init__(s, x, y): s.x, s.y, s.hit, s.f, s.hole = x, y, 0, 1, None
    def struck(s, way=1): s.hit = way
def new(level, x=48, y=64, seed=5): c = Lawn(seed=seed); me = Man2(c, x, y, level); me.pose_name = 'jab'; return c, me
def open_(me, n=5): me.pose_name = 'open_'; yield from me.play(Key(S['open_'], n, how='both'))
def comes(c, f, m, side, dist=29):                   # it walks up to him, stands off, and strikes with a leap
    f.way = lambda: (m.x + side * dist, f.y); yield from until(lambda: abs(f.x - m.x - side * dist) <= 3.5, 90); f.x = m.x + side * dist; f.way = None; f.dir = 'left' if side > 0 else 'right'; f.jab = c.t; yield from pause(6)
    for _ in range(2): f.x -= side * 3.5; yield
    if f.stunned <= 0 and not f.hidden: m.struck(-side)
def bides(me, cond, most=90):                        # he stands open and breathes, the cloth at his ankles stirs
    b = me.p
    for i in range(most):
        if cond(): return
        me.p = b.but(i=i // 5, lean=b.lean + .03 * math.sin(i * .3), sink=b.sink + (i % 16 > 9)); me.long = 1.1 + .25 * math.sin(i * .35); yield
class Him_:                                          # him as a thing that is struck: what spill() asks of a foe
    big = False; sq = 1; w = 9
    def __init__(s, me): s.x, s.y, s.lift = me.x, me.y, me.lift + 8
def taken(me, m, x=None, y=None, face=None, n=3, arc=0):    # struck, and it is seen: white, a px back, two px back; only then what stands there is dust, rags, shadow, opens on its far side and tears; he is elsewhere
    c = me.c; way = m.hit; me.flash = 2; me.x += way; c.jolt = 2; yield
    me.flash = 0; me.x += 2 * way; me.p = S['open_'].but(lean=.16 * way * me.f, sink=-10); c.stop = 3; yield
    L = me.leave('open_', born=-4); L.dir = 'right' if way < 0 else 'left'; L.struck(way); L.hot = 0; L.hole = (-way * L.f, c.t) if m.hole else None; spill(c, Him_(me), way, 'bowl', size=.75, level=0 if me.level == 1 else None); c.go(goes(L, 5))
    if x is not None: yield from me.slip(x, y, face=face, n=n, land=2, arc=arc)
    return L
def goes(L, n): yield from pause(n); L.go()
def side_(me, f, d=27, y=None, n=3, land=1, s=None): s = s or (1 if f.x > me.x else -1); yield from me.slip(f.x + s * d, me.y if y is None else y, face='left' if s > 0 else 'right', n=n, land=land)      # to its other side
def hop(me, f, side, lift, pose, wind='leap', d=24, vx=0, last=False):      # one blow in the air from one side of it, and he is off to the other
    c = me.c; x = f.x + side * d; Q = S[pose].but(lean=-.08, head=(2, -2)) if pose == 'kick' else S[pose]; me.dir = 'left' if side > 0 else 'right'; me.pose_name = pose; me.calm = False
    x0, l0 = me.x, me.lift; me.smear = 'X'
    for i in range(3): t = (i + 1) / 3; me.p = S['run'].but(i=i) if i < 2 else S[wind]; me.x = lerp(x0, x + side * 5, t); me.lift = lerp(l0, lift, t) + 5 * math.sin(math.pi * t); yield
    me.smear = ''; limb = dict(palm='n', elbowed='f', kick='N', knee='N', fly='N').get(pose, 'f'); me.p = S[wind].mix(Q, .5); me.smear = limb; me.x = x + side * 2; yield
    me.p = Q; me.x = x - side; struck_(c, f, 60); f.flash = 2; f.x -= side * 2; c.stop = max(c.stop, 2); yield
    me.smear = ''; f.turn = -side * 14; f.x -= side; spill(c, f, -side, dict(knee='tap', kick='fly', fly='bowl')[pose], size=.85); yield; yield
def comes_up(me, n=6): me.firm = True; yield from me.play(Key(S['bent'], 2, 5, how='out'), Key(S['bent'].but(lean=.36), 2, 1), Key(S['firm'], n, how='both', lift=0)); me.p = me.rest; me.calm = True      # out of the run up to his whole height, his back to them
def heeldown(me, fs, n=4):                            # his heel: the turf jumps under it and, in the same frame, under each of them
    me.calm = False; yield from me.play(Key(S['firmup'], n, how='both')); clods(me.c, me.x - 10 * me.f, me.y, 5, 1, -me.f)
    for i, f in enumerate(fs): clods(me.c, f.x, f.y + 2, 7, 3 + i, 0, 1.15 + .35 * f.big)
    yield from me.play(Key(S['firmdown'], 1, how='into')); me.c.dust(me.x - 5 * me.f, me.y, 4, -me.f)
def home(me, x=48, y=64):
    if abs(me.x - x) > 40: yield from me.slip(x, y, face='right', land=2)
    else: yield from me.walk(x, y, speed=2, face='right', mark=False)
    me.dir = 'right'
def b_light(l):
    c, me = new(l, (74, 48, 60)[l - 1], (66, 66, 76)[l - 1])
    def one():                                       # 1: the rule alone, slowly: it hit him. it did not
        a = Crab(c, 136, 66, speed=1.6); m = Mark(me.x, 66); keys.press('light', 1); keys.say('light held: he stands open'); c.go(comes(c, a, m, 1)); yield from open_(me, 7); yield from bides(me, lambda: m.hit); keys.stage(1); keys.say('it hits him')
        yield from taken(me, m, a.x + 28, 65, 'left'); keys.say('it did not: he stands behind it'); yield from me.stand(5); keys.let('light'); keys.say('let go: one blow'); yield from blow(me, 'wind', 'palm', a, 'heel', n=(5, 1), vx=5, up=1.6, spin=10, limb='n', hold=6, then=flown(c, a, 9, -1.4)); yield from me.settle(5)
        b = Crab(c, -6, 66, speed=2.4, dir='right'); b.way = lambda: (me.x - 27, 66); yield from me.walk(104, 66, speed=.8, face='left'); yield from until(lambda: abs(b.x - me.x + 27) < 4); keys.tap('light'); keys.say('light: a blow, and he is on its other side'); yield from blow(me, 'wind', 'palm', b, 'tap', n=(4, 1), vx=.5, limb='n', hold=2, stun=24)
        yield from side_(me, b, 27, 65); yield from me.stand(2); keys.tap('light'); yield from blow(me, 'cock', 'low', b, 'fly', n=(4, 1), vx=3.4, up=3.6, spin=11, limb='N', hold=5, then=flown(c, b, 10, -1.5)); yield from me.settle(5); keys.say('and never where it looks'); yield from me.stand(3); yield from home(me, 74, 66)
    def two():
        a = Crab(c, 104, 66, speed=1.6); a.way = lambda: (77, 66); yield from me.stand(8); yield from until(lambda: abs(a.x - 77) < 4); keys.tap('light'); keys.say('light: a blow, and he is on its other side'); yield from blow(me, 'wind', 'palm', a, 'tap', n=(4, 1), vx=.5, limb='n', hold=2, stun=24); a.way = None
        yield from side_(me, a, 27, 65); yield from me.stand(1); keys.tap('light'); yield from blow(me, 'cock', 'low', a, 'up', n=(3, 1), vx=.4, up=5.3, spin=8, limb='N', hold=1, stun=60); yield from me.play(Key(S['up'], 2, 0, how='line')); yield from side_(me, a, 17, 65, s=-1); keys.tap('light'); keys.say('it comes down on his elbow'); yield from me.play(Key(S['wind'], 3, how='both')); yield from until(lambda: a.vu < 0 and a.lift < 38, 24)
        me.calm = False; a.turn = 0; a.vx = a.vu = a.spin = 0; a.grip = True; a.lift = 32; a.x = me.x + 17 * me.f; me.p = S['wind'].mix(S['under'], .6); yield                        # he is under it; its shell lies on the point of his elbow
        a.lift = 27; me.p = S['under']; c.go(give(c, a, me.f, down=True)); yield
        me.lift = 1; a.lift = 28; yield
        me.lift = 3; a.lift = 30; me.p = S['under'].but(sink=-13); yield
        c.go(free(c, a, me.f, vx=4.8, up=1.6, spin=16, kind='up', then=flown(c, a, 9, 1.6))); d = Crab(c, -34, 66, speed=2.6, dir='right'); b = Crab(c, 199, 66, speed=2.7); m, k = Mark(82, 66), Mark(82, 66); d.way = lambda: (53, 66); b.way = lambda: (111, 66); yield from me.play(Key(S['under'].but(sink=-13), 3, 0, how='out', lift=5), Key(S['under'].but(sink=-10), 3, 0, how='into', lift=0)); yield from me.settle(4)
        yield from me.walk(82, 66, speed=2.4); keys.press('light', 2); keys.say('held: he stands open, for both of them'); yield from open_(me, 6); c.go(comes(c, b, m, 1)); c.go(comes(c, d, k, -1)); yield from bides(me, lambda: m.hit or k.hit); m.hit = m.hit or k.hit; keys.stage(1)
        L = yield from taken(me, m, None); d.x += 2; b.x -= 2; keys.stage(2); yield from me.slip(d.x - 30, 64, face='right', n=3, land=3); keys.say('they strike what he was, and each other')
        for f in (d, b): struck_(c, f, 30); f.flash = 1; f.grip = None; c.burst('steel', f.x, f.y, 12, 3, 1.6, lift=1.6, shape='shard', rest=8, streak=0, life=16)
        yield from me.stand(6); me.y = 65; keys.let('light'); keys.say('let go: one into the other')
        yield from blow(me, 'coil', 'heel', d, 'knee', n=(5, 1), vx=5.4, up=.8, spin=6, limb='F', hold=1); c.go(bowl_(c, d, b)); yield from me.play(Key(S['heel'].but(lean=-.36), 8, 1)); yield from me.settle(6); yield from me.stand(2); yield from home(me, 48, 66)
    def three():
        a = Crab(c, 118, 76, speed=1.8); a.way = lambda: (87, 76); yield from me.stand(9); yield from until(lambda: abs(a.x - 87) < 4); a.way = None; keys.tap('light'); keys.say('light: from one side, from the other'); yield from blow(me, 'wind', 'under', a, 'up', n=(3, 1), vx=0, up=3.6, limb='f', hold=1, stun=90, size=.8)
        c.go(hang(a, 88, 12, 3)); yield from pause(1); keys.tap('light'); yield from hop(me, a, 1, 8, 'knee'); a.lift = 19; keys.tap('light'); keys.say('it never comes down between them'); yield from hop(me, a, -1, 14, 'kick'); a.lift = 24; keys.tap('light'); yield from hop(me, a, 1, 18, 'fly')
        keys.tap('light'); me.smear = 'X'; yield from me.play(Key(S['leap'], 3, 21, lift=35, smear='X')); a.lift = 19; yield from me.play(Key(S['drop'], 3, 2, how='into', lift=30, smear='F')); a.grip = None; a.turn = 0; struck_(c, a, 60); a.flash = 2; c.stop = 3; c.jolt = 4; yield; a.sq = .8; a.lift = 17; spill(c, a, 1, 'down', size=.9); spill(c, a, -1, 'tap', size=.8); yield
        for i in range(3): a.lift = max(0, a.lift - 7); me.lift = a.lift + 15; yield
        a.lift = 0; a.grip = None; a.sq = .5; c.jolt = 5; cracked(c, 3, a.x, a.y + 2, 22); c.go(breakup(c, a, -.8, 1.2)); yield from me.play(Key(S['leap'], 5, 13, lift=17), Key(S['skid'], 4, 9, lift=0, how='into')); yield from me.settle(5); me.dir = 'right'; yield from me.walk(90, 66, speed=1.6, face='right')
        fs = [Crab(c, 186, 66, speed=3.6), Crab(c, -6, 66, speed=3.6, dir='right'), Crab(c, 118, 116, speed=1.7)]; ms = [Mark(90, 66) for _ in fs]; keys.press('light', 3); keys.say('held: three of them, and he stands open'); yield from open_(me, 6); [c.go(comes(c, f, m, s, d)) for f, m, s, d in zip(fs[:2], ms, (1, -1), (30, 30))]; c.go(below(c, fs[2], ms[2])); yield from bides(me, lambda: sum(1 for m in ms if m.hit) == 3); m = ms[0]; keys.stage(1)
        yield from taken(me, m, None); keys.stage(3); me.hidden = True; keys.say('they tear a shadow'); pond(c, me, 24); [c.go(shies(f, me)) for f in fs]; yield from pause(12); keys.let('light'); keys.say('let go: he comes up out of it'); yield from rise(me, fs); yield from me.stand(4); yield from home(me, 60, 70)
    keys.say('The Answer'); return c.film(told(c, f'b_light_{l}', (one, two, three)[l - 1]()), n=290 if SEE else (170, 182, 208)[l - 1])
def bowl_(c, a, b, kind='fly', vx=3.8, up=2.6, brk=9):      # one thrown into the other, along his blow: shell on shell, both give, both go
    s = c.me.f; yield from until(lambda: a.vx != 0, 12); yield from until(lambda: abs(a.x - b.x) < 17, 14); a.vx = a.vu = a.spin = 0; a.x = b.x - 15 * s; c.go(sent(c, b, s, kind, vx=vx, up=up, spin=9 * s, stop=3, then=flown(c, b, brk, 1.5 * s))); c.dust((a.x + b.x) / 2, a.y, 6, s)
    yield from pause(4); c.go(breakup(c, a, .9 * s))
def below(c, f, m, d=24):                            # the third comes from the front of the view: a body's length under him, its leap ends at his feet
    f.way = lambda: (m.x + 4, m.y + d); yield from until(lambda: abs(f.x - m.x - 4) + abs(f.y - m.y - d) <= 3.5, 90); f.way = None; f.jab = c.t; yield from pause(6)
    for _ in range(2): f.y -= 3; yield
    if f.stunned <= 0 and not f.hidden: m.struck(-1)
def shies(f, me):                                    # it was not him: they draw back from what lies there
    a, b = f.x - me.x, f.y - me.y; w = (0, 9) if abs(a) < 12 else (10 * (1 if a > 0 else -1), 0); x0, y0 = f.x, f.y; yield from pause(3)
    for i in range(5): t = EASE['out']((i + 1) / 5); f.x, f.y = x0 + w[0] * t, y0 + w[1] * t; f.steps += 2; yield
def pond(c, me, n):                                  # what they tore is a hole in the grass now, and the hole is his outline: cap, open arms, both legs; two points are awake in it
    t0 = c.t; x0, y0 = me.x, me.y + 7; Q = {(x, -y): v for (x, y), v in lying(3, 'open_').items()}; top = min(y for _, y in Q)
    def d(sc, t):
        k = t - t0
        if k > n: return
        q = min(1, (k + 1) / 5) * min(1, max(0, (n - k) / 6)); px = {(x, y): 'k' for x, y in Q if soft(x * .5 + 20, y * .8 + 40 + (t // 4) * .15, 4) < q * 1.05}
        rim = {(x, y + 1): 'g' for x, y in px if (x, y + 1) not in px}; px.update(rim)
        if 4 < k < n - 6: px.update({(1, top + 8): 'r', (2, top + 8): 'r', (5, top + 9): 'r'})
        sc.flat(Cell(px, True), x0, y0)
    c.each.append(d)
def spread(c, x0, y0):                               # the ink breaks open outward, two and two to a side: nothing of it under him
    t0 = c.t; st = ((.55, 0), (1, 0), (1.08, 0), (1.12, .35), (1.16, .65), (1.2, .9))
    def d(sc, t):
        if t - t0 >= len(st): return
        k, o = st[t - t0]; px = {}
        for n, (x, y, h, w) in enumerate(((-21, -4, 24, 9), (21, -5, 26, 9), (-25, 4, 14, 8), (25, 4, 15, 8))): tongue(px, x * (.8 + .25 * k), y, h * k, w * (1 - o * .6), x * .62, FIRE[3], n)
        if o: px = {p: v for p, v in px.items() if soft(p[0] * .8, p[1] * .8 + 9, 3) < 1.1 - o * .75}
        sc.put(Cell(ink(px), True), x0, y0 + 3, lift=3, shadow=False, z=5)
    c.each.append(d)
def rise(me, fs, top=15, set_=5):                            # up out of the ink between them, his knee first, his arms behind him, and they fly to every side
    c = me.c; me.hidden = False; me.calm = False; me.p = S['out_']; me.sunk = 26; yield
    me.sunk = 9; me.p = S['out_']; yield
    me.sunk = 0; me.lift = 5
    for i, f in enumerate(sorted(fs, key=lambda f: f.x)): s = 1 if f.x > me.x else -1; c.go(contact(c, f, s * (3.1 + i * .6), 3.6 + i, 11 * s, 5 if i == 0 else 0, jolt=5, then=flown(c, f, 8 + i * 2, 1.4 * s, 1.1)))
    spread(c, me.x, me.y + 2); yield
    yield from me.play(Key(S['out_'], 5, 0, lift=top), Key(S['out_'].but(lean=0), 1 if not set_ else 3, 0, lift=top + 2), Key(S['leap'], 3 if not set_ else 4, 0, lift=12, how='both'), Key(S['stand'].but(sink=-8), 3, 0, how='into', lift=0)); c.dust(me.x + 5, me.y, 6, 1); c.dust(me.x - 5, me.y, 6, -1); yield from me.settle(set_) if set_ else pause(0)
def cracked(c, level, x, y, L=24, n=36):             # the turf splits and closes again
    t0 = c.t; px = crack(level, 3, L)
    c.each.append(lambda sc, t: sc.flat(Cell({p: v for p, v in px.items() if t - t0 < n - 12 or soft(p[0], p[1] * 2, 3) > (t - t0 - n + 12) / 12}, True), x, y) if t - t0 < n else None)
class Torn:
    """3: the shadow of a foe, drawn out of its feet along the band to his heel; it lies there and is trodden on"""
    def __init__(s, c, f, to, wait=0): s.c, s.x, s.y, s.x0, s.y0, s.to, s.t, s.dead, s.seed = c, f.x, f.y, f.x, f.y, to, -wait, None, round(f.x); q = f.cell().px; s.px = {(a, b) for a in range(-26, 30) for b in range(-1, 14) if (round((a - b * .9) / 1.2), round(-b / .55)) in q}; s.w = 1 if to[0] > f.x else -1; c.each.append(s.draw)
    def draw(s, sc, t):
        s.t += 1; k = EASE['both'](max(0, min(1, s.t / 11)))
        if s.dead is not None: s.dead += 1
        if (s.dead or 0) > 10 or s.t < 0: return
        x, y = lerp(s.x0, s.to[0], k), lerp(s.y0, s.to[1], k); st = 1 + .5 * math.sin(math.pi * k); d = s.dead or 0; q = {}
        for a in range(-60, 61):
            for b in range(-2, 24):
                if (round(a / (st + d * .12)), round((b + d * .2) / (1 + d * .08))) in s.px: q[a, b] = 'k'
        if s.t < 3: q = {p: v for p, v in q.items() if soft(p[0] * .6, p[1] * .9, s.seed) < (.45, .62, .8)[int(s.t)]}      # it comes loose over three frames
        if d: q = {p: v for p, v in q.items() if soft(p[0] * 1.3, p[1] * 1.6, s.seed) > d * .1}
        lo = max((b for _, b in q), default=6)
        if s.t > 8 and not d: q.update({(lx + g * (i + j), lo - 3 + i * 2 + u): 'k' for lx, g in ((-12, -1), (-5, -1), (6, 1), (13, 1)) for i in range(3) for j in range(2) for u in (0, 1)})      # four legs: it is a crab's
        if not d and s.t > 2: q.update({(-3, 4): 'r', (-2, 4): 'r', (3, 3): 'r'})
        sc.flat(Cell(q, True), x, y + 1)
def spikes(c, f, w, i=0, up=3.6, ang=0, size=1, stop=4, brk=8, way_=0): f.grip = None; f.shake = 0; c.go(contact(c, f, .25 * w, up, 9 * (-1) ** i, stop, stun=60, push=1, jolt=4, then=flown(c, f, brk, way_, 1.1))); fx(c, 'heel', f.x + 3 * w, f.y, f.high + f.lift + 2, 3, ang, w < 0, size)      # 3: where the heel goes into its shadow, out of the foe it comes
def crash(c, fs):                                    # two of the tops meet in the grass between them; the third runs over both
    a, m, b = fs; X = [(f.x, f.y, f.lift) for f in fs]; mx, my = 116, 70
    for i in range(7):
        t = EASE['into']((i + 1) / 7)
        for f, (x, y, up), g in ((a, X[0], 1), (m, X[1], -1)): f.x, f.y, f.lift = lerp(x, mx + 9 * g, t), lerp(y, my - g, t), up * (1 - t); c.dust(f.x + 6 * g, f.y, 3, g) if i % 2 else None
        b.lift = X[2][2] * (1 - t); b.x = X[2][0] - 3 * t; yield
    c.jolt = 3; clods(c, mx, my + 2, 7, 4, 0, 1.2); a.whirl = m.whirl = None
    c.go(sent(c, a, 1, 'fly', n=2, vx=4.4, up=3, spin=12, stop=3, jolt=5, then=loose(c, a, 6, 1.8)), sent(c, m, -1, 'tap', n=2, vx=-1.7, vy=.6, up=2.2, spin=-11, stop=0, size=.8, then=loose(c, m, 8, -1)))
    for i in range(12): t = (i + 1) / 12; b.x, b.y, b.lift = lerp(X[2][0] - 3, 116, t), lerp(X[2][1], my - 6, t), 31 * math.sin(t * math.pi); yield      # over both, and down where they met
    clods(c, b.x, b.y + 2, 5, 6); b.whirl = None; c.go(sent(c, b, 1, 'heel', n=2, vx=1, up=2.8, spin=12, stop=2, size=.8, then=loose(c, b, 7, .8))); yield
def b_heavy(l):
    c, me = new(l, 48, 66); a = Crab(c, 104, 66, speed=1.6); a.way = lambda: (88, 66)
    def go():
        yield from me.stand(7); yield from until(lambda: abs(a.x - 88) < 4); keys.tap('heavy'); keys.say('heavy: he goes through it'); yield from me.play(Key(S['cock'], 6, -2, how='both'))
        if l == 1:
            yield from went(me, [a], 142, 66); yield from comes_up(me); keys.say('what was left of it does not know yet'); yield from me.stand(9); yield from heeldown(me, [a]); me.p = S['firmdown']; keys.say('it turns to look for him'); c.go(dusts(c, a)); yield from pause(12); yield from me.settle(5); yield from me.stand(6)
        elif l == 2:                                 # through it, back, and through it: strips round nothing, and one end is loose
            yield from went(me, [a], 142, 66); keys.say('through it, and back, and through it'); yield from me.play(Key(S['cock'], 2)); me.lefts[-1].go(); yield from went(me, [a], 40, 74, leave=False); yield from me.play(Key(S['cock'], 2)); yield from went(me, [a], 142, 62, leave=False); yield from comes_up(me, 5); keys.say('strips round nothing: it does not know yet'); yield from me.stand(7); yield from heeldown(me, [a]); me.p = S['firmdown']; keys.say('one end comes loose'); c.go(unwinds(c, a, 1)); yield from pause(16); yield from me.settle(4); yield from me.stand(2)
        else:
            T = Torn(c, a, (118, 69), 4); yield from went(me, [a], 142, 66); keys.say('and takes its shadow along'); yield from comes_up(me); keys.say('pale, no shadow: it does not know yet'); yield from me.stand(8); me.dir = 'left'; keys.say('he treads on what he took'); yield from me.play(Key(S['stamp0'], 5, 6, how='both')); clods(c, me.x + 12 * me.f, me.y, 5, 1, 0, 1, 1); yield from me.play(Key(S['stamp1'], 2, 5, how='into')); T.dead = 0; cracked(c, 3, T.to[0], T.to[1], 14, 24); c.jolt = 3; spikes(c, a, -1, up=3.2, ang=0, size=1.05, way_=-.8); yield from me.play(Key(S['stamp1'], 9)); yield from me.settle(5)
        yield from held()
    def held():
        me.dir = 'left'; W = {1: ((-6, 62, 112, 62), (-22, 70, 76, 70)), 2: ((-6, 60, 121, 61), (74, 116, 93, 71), (-22, 64, 66, 62)), 3: ((-6, 56, 122, 56), (100, 116, 103, 74), (-28, 58, 84, 57), (30, 116, 65, 74))}[l]; T0 = (36, 30, 34)[l - 1]
        fs = [Crab(c, x, y, speed=max(.8, (math.dist((x, y), (X, Y)) - 2) / T0), dir='right') for x, y, X, Y in W]      # they come in one stride, each into its place in the same moment
        yield from me.walk(146, 66, speed=1.9, face='left'); keys.press('heavy', l); keys.say('held: he waits for them to walk into one line')
        for f, w in zip(fs, W): f.way = lambda w=w: w[2:]
        yield from me.play(Key(S['wind'], 8, -2, how='both')); there = lambda: sum(1 for f, w in zip(fs, W) if math.dist((f.x, f.y), w[2:]) < 5); n0 = c.t; got = 0; p = me.p
        while there() < len(fs) and c.t - n0 < 50:
            i = c.t - n0; me.p = p.but(i=i // 4, lean=p.lean - min(.12, i * .004), sink=p.sink + (i % 14 > 8)); me.long = 1.2 + i * .012
            if got < l - 1 and i >= (got + 1) * 8: got += 1; keys.stage(got); c.dust(me.x + 7, me.y, 6, 1)
            yield
        keys.stage(l); c.dust(me.x + 7, me.y, 8, 1); keys.let('heavy'); keys.say('let go: one way, through all of them'); X = (30, 32, 28)[l - 1]; T = [Torn(c, f, (X + 18 + 9 * (i // 2) - 5 * (i % 2), 64 + (i % 2) * 7), 2 + i) for i, f in enumerate(fs)] if l == 3 else []; fs[1].arm = 0 if l == 1 else None; yield from went(me, fs, X, 66)
        yield from comes_up(me); keys.say(('it is only what was left of them', 'three of them, wound round nothing', 'four of them, and four shadows at his heel')[l - 1]); yield from me.stand((9, 7, 11)[l - 1])
        if l == 1:                                   # the far one turns to look, and falls; the near one saw it
            yield from heeldown(me, fs); me.p = S['firmdown']; keys.say('one turns to look for him'); c.go(dusts(c, fs[0])); yield from pause(9); c.go(turns(fs[1], 5)); yield from me.settle(5); keys.say('the other lifts its claw'); yield from pause(3); yield from lifts(c, fs[1]); yield from me.stand(14)
        if l == 2:                                   # one heel, three tops, each at its own speed, and into each other
            yield from heeldown(me, fs); me.p = S['firmdown']; keys.say('three loose ends, three tops'); [c.go(spins(c, f, v, .5, n, w, h, to_)) for f, v, n, w, h, to_ in zip(fs, (.62, .95, -.78), (22, 18, 20), (0, 3, 1), (6, 2, 11), ((148, 55), (106, 83), (62, 57)))]; yield from pause(14); yield from me.settle(4); yield from pause(3)
            keys.say('he does not look round'); yield from crash(c, fs); c.go(soon(c, 5)); yield from me.settle(4); yield from me.stand(6)
        if l == 3:
            me.dir = 'right'; yield from me.play(Key(S['stamp0'], 7, 4, how='both', lift=3)); keys.say('one heel for all four'); clods(c, me.x + 12 * me.f, me.y, 5, 1, 0, 1, 1); yield from me.play(Key(S['stamp1'], 2, 5, how='into', lift=0)); c.jolt = 6; cracked(c, 3, X + 26, 70, 30, 40)
            for q in T: q.dead = 0
            for i, f in enumerate(fs): f.shake = 0; spikes(c, f, 1, i, up=0, ang=(-8, 6, -4, 10)[i], size=(.8, 1, .85, 1.05)[i], stop=5 if i == 0 else 0, brk=5 + i * 2, way_=(.9, .7, .5, .6)[i])
            c.go(soon(c, 5)); yield from me.play(Key(S['stamp1'].but(lean=.18), 12)); yield from me.settle(5)
        me.dir = 'right'; yield from me.stand(4); yield from home(me, 48, 66)
    keys.say('The Answer'); return c.film(told(c, f'b_heavy_{l}', go()), n=290 if SEE else (210, 218, 192)[l - 1])
S.update(fall=S_(sink=-11, lean=-.14, near=(-15, -14), far=(-12, -17), feet=((7, 2), (-6, -10)), knee=(.4, .9), front=(1, 0, 1, 0)), hollow=S['low'].but(feet=((20, -15), (-3, 0))))
def axe(me, b, up=19):                               # from above: he comes down feet first, head up, on its back; the heel lies on the shell a frame, then all his weight
    c = me.c; me.calm = False; me.pose_name = 'fall'; yield from me.play(Key(S['cock'], 4, -2, how='both')); s = me.f; tx = 9; x1 = b.x - s * (tx + 2); x0 = me.x
    for i in range(5): t = (i + 1) / 5; me.x = lerp(x0, x1, EASE['out'](t)); me.lift = 27 * EASE['out'](t); me.p = S['leap'].mix(S['fall'], t); me.smear = 'X' if i < 3 else ''; yield
    yield
    for i in range(2): me.lift = (24, up)[i]; me.smear = 'N'; me.p = S['fall']; yield
    me.smear = ''; struck_(c, b, 20); c.stop = 3; c.jolt = 4; b.flash = 1; yield
    b.sq = .86; me.lift = up - 3; b.flash = 0; yield
def nearer(me, y, n=4):                               # he went round far behind the horn; now he is close at its back
    y0 = me.y
    for i in range(n): me.y = lerp(y0, y, EASE['both']((i + 1) / n)); me.p = S['stand'].but(i=i, sink=-10); yield
def b_big(l):
    c, me = new(l, 52, 66); b = Crab(c, 108, 66, big=True, speed=2.6); b.high = 14; b.w = 10; K = Cut(c, b)
    def strikes(m, side, d=35): b.way = lambda: (m.x + side * d, 66); yield from until(lambda: abs(b.x - m.x - side * d) < 4, 60); b.dir = 'left' if side > 0 else 'right'; m.f = me.f; yield from gore(c, b, m, run=10)
    def go():
        m = Mark(me.x, 66); yield from me.stand(3); keys.press('light', 2); keys.say('held: he stands open, for a big one'); yield from open_(me, 6); c.go(strikes(m, 1)); yield from bides(me, lambda: m.hit); keys.stage(2); keys.say('all its weight, and he was not there'); yield from taken(me, m, b.x + 34, 52, 'left', arc=-14); yield from nearer(me, 65); keys.let('light'); keys.say('one blow: it stands, and stays torn open')
        yield from axe(me, b); K.open(1); spill(c, b, me.f, 'down', size=.9); c.dust(b.x - 6, b.y, 6, -1); c.dust(b.x + 6, b.y, 6, 1); yield from me.play(Key(S['fall'], 3, 0)); b.sq = 1; b.grip = None; yield from me.play(Key(S['leap'], 5, -12, lift=6, how='line'), Key(S['skid'], 3, -7, lift=0, how='into')); yield from me.settle(3); me.y = 66; b.lean = 0; b.dir = 'right'
        yield from me.walk(b.x + 38, 66, speed=2.6, face='left'); n = Mark(me.x, 66); keys.press('light', 2); yield from open_(me, 4); n.x = me.x; keys.say('it turns round, and strikes again'); c.go(strikes(n, -1)); yield from bides(me, lambda: n.hit); keys.stage(2); yield from taken(me, n, b.x - 34, 52, 'right', arc=-14); yield from nearer(me, 65); keys.let('light'); keys.say('one more, from behind: it opens wider')
        c.go(when(b, opens(K, 2))); yield from blow(me, 'cock', 'hollow', b, 'heel', n=(4, 1), vx=2, limb='N', hold=5, stun=60, size=.9); yield from me.settle(4); b.lean = 0; me.y = 66
        keys.tap('heavy'); keys.say('heavy: he goes through it'); yield from me.play(Key(S['cock'], 7, -7, how='both')); X = min(152, b.x + 54); yield from went(me, [b], X, 66, kind='big'); yield from comes_up(me); keys.say('half of it hangs in rags: it does not know yet'); yield from me.stand(11); yield from heeldown(me, [b]); me.p = S['firmdown']; keys.say('it means to take one more step')
        yield from steps_on(c, b); c.jolt = 5; spill(c, b, 1, 'last', size=.85); spill(c, b, -1, 'tap', size=.8); cracked(c, 2, b.x, b.y + 2, 24); c.go(fallapart(c, b, -1, 5), soon(c)); yield from pause(6); yield from me.settle(6); keys.say('it hit him twice. it did not'); yield from me.stand(15); yield from was_hit.home(me, 52, 66)
    keys.say('The Answer: against a big one'); return c.film(told(c, 'b_big', go()), n=290 if SEE else 210)
def opens(K, k): K.open(k); yield
def after(n, fn): yield from pause(n); fn(); yield
class Risen:
    """the super: his own shadow, half as tall again as he, gets up behind the big one, and it is the one that answers"""
    K = 1.32
    def __init__(s, c, x, y, f): s.c, s.x, s.y, s.f, s.t, s.g, s.pose, s.gone, s.fist, s.foe = c, x, y, f, 0, 0, S['stand'], None, None, None; c.each.append(s.draw)
    def draw(s, sc, t):
        s.t += 1
        if s.gone is not None: s.gone += 1
        if (s.gone or 0) > 13: return
        q = left(3, s.pose, seed=4, t=t // 4 % 8, lying=False); g = max(.06, s.g); o = {}; K = s.K; xs = [a for a, _ in q]; top = min(b for _, b in q)
        for a in range(round(min(xs) * K) - 34, round(max(xs) * K) + 35):
            for b in range(round(top * K) - 1, 4):
                v = q.get((round((a - b * (1 - g) * .8 * -1) / K), round(b / g / K)))
                if v and not (s.gone and soft(a * .8, b * .9 + s.gone, 4) < s.gone / 12): o[a * s.f, b] = v
        if s.g >= 1 and not s.gone:                 # its two points: a wide one, a small one lower and further ahead
            for ex, ey, w, h in ((2, -30, 4, 2), (6, -28, 2, 2)):
                y = round((min(b for _, b in q) + 42 + ey) * K) if 0 else round(max((b for (a, b), v in q.items() if v == 'r'), default=ey) * K) - (2 if w == 4 else 0); x0 = max((a for (a, b), v in q.items() if v == 'r'), default=5) - (4 if w == 4 else 0); o.update({(round(x0 * K) * s.f + i * s.f, y + j): 'r' for i in range(w) for j in range(h)})
        n = min(1, s.t / 5) * (1 - (s.gone or 0) / 14); sc.flat(Cell({(a, d): 'k' for a in range(-24, 25) for d in range(-5, 7) if math.hypot(a, d * 2.9) < 21 * (.7 + .4 * soft(a, d + t * .2, 2)) * n}, True), s.x, s.y); sc.put(Cell(o, True), s.x, s.y, shadow=False, z=-6); s.arm(sc) if s.fist and not s.gone else None
    def arm(s, sc):                                  # the arm that strikes, whole: nothing is torn out of it. fist: where it is (world x, height, its elbow's height); what is inside the foe is not seen
        m = Quick(3, s.pose, Bare(3)); K = s.K; f = s.f; X, H, E = s.fist; a = (s.x + f * (m.chest[0] + 2) * K, (m.chest[1] - 2) * K); h = (X, -H); e = ((a[0] + h[0]) / 2 - f * 2, (a[1] + h[1]) / 2 - E); A = {}; bone(A, a, e, 7, 6, 'kkkk'); bone(A, e, (h[0] - f * 4, h[1]), 6, 4.5, 'kkkk'); A = {k: 'k' for k in A}
        for i in range(-4, 4):
            for j in range(-4, 4):
                if (i + .5) ** 2 / 14 + (j + .5) ** 2 / 13 <= 1.05: A[round(X) + i, round(-H) + j] = 'k'
        for j in (-2, 0, 2): A[round(X) + 3 * f - (f > 0), round(-H) + j] = 'w'                          # knuckles; a turn of his red cloth at the wrist
        for j in range(-3, 4): p = (round(X) - 5 * f, round(-H) + j); q = (p[0] - f, p[1]); A.update({r: v for r, v in ((p, 'r'), (q, 'w')) if r in A})
        A.update({(x, y): 'w' for x, y in list(A) if (x, y - 1) not in A and (x, y + 1) in A})      # a breath of red on its upper edge: black before black
        b = s.foe
        if b:
            near = [k for k in A if (k[0] - b.x) * f > -7]; A = {k: v for k, v in A.items() if not -5 < (k[0] - b.x) * f < 5}
            if (X - b.x) * f > -5: A.update({(round(b.x - 5 * f), round(-H) + j): 'k' for j in range(-5, 6)}); A.update({(round(b.x - 4 * f), round(-H) + j): 'W' for j in (-5, -4, 5)})
            if (X - b.x) * f > 5: A.update({(round(b.x + 5 * f), round(-H) + j): 'k' for j in range(-5, 6)}); A.update({(round(b.x + 4 * f), round(-H) + j): 'W' for j in (-5, -4, 5)})
        sc.put(Cell(A, True), 0, s.y, shadow=False, z=5 if b else -5)
    def reach(s, fist, n, how='both', dx=0, pose=None):
        a, x, p = s.fist, s.x, s.pose
        for i in range(n): k = EASE[how]((i + 1) / n); s.fist = tuple(lerp(u, v, k) for u, v in zip(a, fist)); s.x = x + dx * k; s.pose = p.mix(pose, k) if pose else p; yield
    def to(s, pose, n, how='both', dx=0):
        a, x = s.pose, s.x
        for i in range(n): k = EASE[how]((i + 1) / n); s.pose = a.mix(pose, k); s.x = x + dx * k; yield
def hurt(c, me, B, m):                               # this once it is he: the horn at his belt, white, two px back, dust out of his far side
    c.go(gore(c, B, m, back=4, run=10)); yield from until(lambda: m.hit); me.calm = False; me.dir = 'left'; me.p = S['skid'].but(lean=-.12, near=(-15, -9), far=(-12, -4)); me.flash = 2; me.x += 1; yield
    me.flash = 0; me.x += 2; c.stop = 3; c.jolt = 3; yield
    spill(c, Him_(me), 1, 'bowl', level=1, size=.7); yield
def b_fight(l):
    Y = 70; c, me = new(l, 46, Y); a = Crab(c, 82, Y, speed=2.2); a.way = lambda: (76, Y)
    def go():
        yield from me.stand(4); yield from until(lambda: abs(a.x - 76) < 4); a.way = None; keys.tap('light'); keys.say('a blow, and he is behind it'); yield from blow(me, 'wind', 'palm', a, 'tap', n=(4, 1), vx=.4, limb='n', hold=1, stun=40); yield from side_(me, a, 27, Y - 1)
        keys.tap('light'); yield from blow(me, 'cock', 'low', a, 'up', n=(3, 1), vx=0, up=4.4, limb='N', hold=1, stun=90, size=.8); me.y = Y; c.go(hang(a, a.x, 19, 5)); keys.tap('heavy'); keys.say('through it, while it hangs'); yield from me.play(Key(S['coil'], 2, -8, how='both'), Key(S['leap'], 3, -4, lift=26)); T = Torn(c, a, (54, Y + 3), 3); yield from went(me, [a], 38, Y); yield from comes_up(me, 4); keys.say('pale, no shadow: it does not know yet'); yield from me.stand(3); fs = [Crab(c, 184, Y + 5, speed=3.6), Crab(c, -46, Y - 5, speed=3.4, dir='right')]; ms = [Mark(80, Y) for _ in fs]; [c.go(comes(c, f, m, s)) for f, m, s in zip(fs, ms, (1, -1))]; me.dir = 'right'; yield from me.play(Key(S['stamp0'], 4, 3, how='both'), Key(S['stamp1'], 2, 4, how='into')); T.dead = 0; c.jolt = 3; cracked(c, 3, T.to[0], T.to[1], 14, 24); spikes(c, a, 1, up=1.8, size=1, stop=3, brk=8, way_=1.4); a.vx = 4.6; yield from me.play(Key(S['stamp1'], 6)); me.p = S['tread']; me.dir = 'right'
        yield from me.walk(80, Y, speed=2.8, face='right'); keys.press('light', 3); keys.say('held: he stands open for two'); yield from open_(me, 5); yield from bides(me, lambda: ms[0].hit and ms[1].hit); keys.stage(1); yield from taken(me, ms[0], None); keys.stage(3); me.hidden = True; pond(c, me, 18); [c.go(shies(f, me)) for f in fs]; yield from pause(8); keys.let('light'); keys.say('it was a shadow. he comes up out of it')
        B = Crab(c, -14, Y - 1, big=True, speed=3.8, dir='right'); B.high = 14; B.w = 10; B.way = lambda: (45, Y - 1); yield from rise(me, fs, set_=0); me.dir = 'left'
        keys.say('and once it was him'); m = Mark(me.x, Y); m.f = -1; yield from until(lambda: abs(B.x - 45) < 4); yield from hurt(c, me, B, m)
        x0 = me.x; me.smear = 'X'; gs = [Crab(c, 0, 0, dir='right') for _ in range(2)]; N = 23      # he is thrown to the far side; they come after him, each to its place in one stride, and that is one line
        for f, (x, y, X, Y_) in zip(gs, ((26, 118, 59, Y + 7), (-20, Y - 9, 73, Y - 9))): f.x, f.y, f.speed = x, y, math.dist((x, y), (X, Y_)) / N; f.way = lambda X=X, Y_=Y_: (X, Y_)
        B.way = lambda: (107, Y - 1); B.speed = (107 - B.x) / N; B.stunned = 0
        for i in range(8): me.x = x0 + (144 - x0) * EASE['out']((i + 1) / 8); c.dust(me.x - 8, me.y, 4, -1); yield
        me.smear = ''; yield from me.play(Key(S['wind'], 3, how='both')); keys.press('heavy', 3); keys.say('held: they walk after him, into one line')
        for i in range(12): me.p = S['wind'].but(i=i // 4, lean=S['wind'].lean - i * .008); me.long = 1.2 + i * .03; keys.stage(1 + i // 5) if i % 5 == 0 else None; c.dust(me.x + 7, me.y, 4, 1) if i % 5 == 0 else None; yield
        keys.let('heavy'); keys.say('through all of it, his back to it'); order = [B, gs[1], gs[0]]; ts = [Torn(c, f, (B.x + 34, Y - 1 + i), 2 + i) for i, f in enumerate(order)]; yield from went(me, order, 34, Y); T = Risen(c, B.x + 37, Y - 3, -1); yield from comes_up(me, 4); keys.say('his shadow has got up behind it')
        for i in range(8): T.g = EASE['both']((i + 1) / 8); [setattr(q, 'dead', 0) for q in ts] if i == 5 else None; yield
        T.fist = (T.x - 6, 34, 0); yield from T.reach((T.x + 21, 31, -7), 5, dx=2, pose=S['jab'].but(far=(-6, -12), near=(-15, -8), lean=-.16, elbow=(0, 1))); yield from pause(3)      # its arm is seen first, drawn back over its shoulder
        T.foe = B; yield from T.reach((B.x + 8, 15, 5), 2, 'into', -5, S['jab'].but(lean=.3)); [f.lives() for f in order]; c.go(give(c, B, -1, n=2, stop=4)); keys.say('and answers for him'); yield
        yield from T.reach((B.x - 2, 15, 4), 2, 'line', -1); yield from T.reach((B.x - 19, 15, 2), 1, 'line', -1); spill(c, B, -1, 'last', size=.85); c.jolt = 6; cracked(c, 3, B.x, B.y + 2, 34, 34)
        for f, v, w in ((gs[1], .5, .5), (gs[0], .3, .3)): c.go(sent(c, f, 1, 'up', vx=v, up=4, spin=12, stop=0, size=.8, then=flown(c, f, 7, w, 1.2)))
        me.p = S['stand']; me.calm = True; yield from pause(8); B.grip = None; c.go(fallapart(c, B, -1, 3), soon(c)); T.foe = None; yield from T.reach((T.x + 2, 24, 0), 4, dx=8); T.fist = None; T.gone = 0; yield from me.stand(8); me.dir = 'right'; yield from me.walk(46, Y, speed=2, face='right', mark=False)
    keys.say('The Answer: the whole of it'); return c.film(told(c, 'b_fight', go()), n=300 if SEE else 240)
def told(c, name, g): yield from g; print(name, 'done at', len(c.sc.frames)); yield from c.me.stand(40)
SCENES_B = dict(b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight)
