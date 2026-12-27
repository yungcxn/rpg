# sleeves.py: Long Sleeves. cloth far longer than his arms; it strikes only where it ends.
# a, The Crack: each crack that lands lets a gathered fold off the arm, the next reaches further; a miss gathers it in.
# b, Folded In: each light lays a turn on the foe, the heavy pulls the cloth and spins that many turns out of it.
from sleeves_man import *
REACH = {3: 42, 2: 56, 1: 70, 0: 84}                 # by the folds still gathered
BACK = P['wind'].but(near=(-16, -9), far=(9, -9), lean=-.32, sink=3); THROW = P['cross'].but(near=(20, -10), far=(-9, -13), lean=.45, sink=3)
COIL = Pose(sink=4, lean=.1, view='left', near=(8, -5), far=(-13, -12), feet=((-3, 0), (6, 0))); OVER = Pose(sink=3, lean=.5, near=(-13, -13), far=(18, -7), feet=((-10, 0), (7, 0)))
HIGH = Pose(sink=-2, lean=-.35, view='up', near=(-8, -25), far=(5, -27), feet=((-6, -5), (4, -9))); DOWN = Pose(sink=5, lean=.55, near=(17, -5), far=(18, -10), hands='palm', feet=((-11, 0), (6, 0)))
LOW = Pose(sink=6, lean=.35, near=(17, -3), far=(-12, -8), feet=((-12, 0), (6, 0))); LEANB = Pose(sink=4, lean=-.5, near=(-10, -10), far=(-7, -12), feet=((9, 0), (-6, 0)))
def reel(c, go, most=250):                           # the clip ends where its script ends
    end = []
    def g(): yield from go; end.append(len(c.sc.frames))
    fr = c.film(g(), n=most); return fr[:end[0] if end else most]
KNEEL = Pose(sink=1, lean=-.04, near=(-13, -13), far=(14, -14), feet=((-9, 0), (4, 0))); WIDE = Pose(sink=2, view='down', near=(-15, -10), far=(16, -10), feet=((-8, 0), (8, 0))); HANG = Pose(sink=-2, view='down', near=(-10, -7), far=(10, -7), feet=((-4, 4), (3, 2)))
def ready(me, n=6): me.rest = DANCE; yield from me.play(Key(DANCE, n, how='both', lift=0))
def crack(c, me, kind, foe=None, R=None, push=2.2, size=.62):
    """one light: anticipation, the fold runs out, the end cracks on foe (or R px off on nothing); -> who was struck"""
    far = lambda dx: (abs(foe.x - me.x) - foe.w * .45 if foe else R) - dx
    def end(dx, **k): R_ = far(0); x = me.x + me.f * R_; g = near(c, x, me.y, 9) if foe else []; rip(c, x, me.y, k.get('up', 9), k.get('ang', 12), size * k.get('big', 1), me.level, me.f); [f.hit(push * me.f, 0, k.get('lift', .6), 18, spin=k.get('spin', 0), size=size + .3) for f in g]; return g
    if kind == 'flat': yield from me.play(Key(BACK, 6, -2)); me.cast(0, (far(0), 0, 9), 5, 12); yield from me.play(Key(THROW, 5, 4, 'into')); g = end(0); yield from me.play(Key(THROW.but(lean=.5), 5))
    elif kind == 'over':                             # a whole turn on his foot, the far sleeve comes down over it
        yield from me.play(Key(COIL, 5, 2)); yield from me.play(Key(COIL.but(view='up', lean=-.1, far=(-6, -24), near=(10, -6), feet=((-2, 0), (4, -4))), 3)); me.cast(1, (far(0), 0, 6), 5, 14, via=(far(0) * .45, 0, 46)); yield from me.play(Key(OVER, 5, 5, 'into')); g = end(0, up=8, ang=52, big=1.15); lash(c, me.x + me.f * far(0), me.y + 2, me.f, 9, me.level); yield from me.play(Key(OVER.but(sink=4), 5))
    elif kind == 'rise':                             # from low on the grass up under it: the launcher
        yield from me.play(Key(LOW.but(near=(-13, -2), far=(9, -8)), 6)); me.cast(0, (far(0), 0, 26), 5, -10, via=(far(0) * .8, 0, 1)); yield from me.play(Key(P['upper'].but(near=(13, -25), lean=-.2), 5, 3, 'into')); g = end(0, up=16, ang=-60, big=1.2, lift=5, spin=10); c.stop = 2; yield from me.play(Key(P['upper'].but(near=(12, -26), lean=-.3), 6))
    elif kind == 'double':                           # overhead twice: the first throws it up, the second meets it there
        yield from me.play(Key(COIL.but(view='up', far=(-8, -22)), 6, 2)); me.bow(1, (far(0) - 4, 0, 9), 5, open=.62); yield from me.play(Key(OVER, 5, 4, 'into')); g = end(0, ang=50, lift=5.4, spin=9); c.stop = 1; yield from me.play(Key(LEANB.but(near=(-10, -22), far=(10, -6)), 6, -1)); [setattr(f, 'grip', True) for f in g]
        h = g[0].lift + 9 if g else 30; me.bow(0, (far(0), 0, h), 5, hold=6, open=.6); yield from me.play(Key(HIGH.but(view='right', near=(17, -20), far=(-10, -10), lean=.2), 5, 3, 'into', lift=5)); [setattr(f, 'grip', None) for f in g]; [f.hit(3.6 * me.f, 0, -2, 30, spin=16, size=1.7) for f in g]; rip(c, me.x + me.f * far(0), me.y, h, 30, 1.4, me.level, me.f); c.stop = 2; c.jolt = 3; yield from me.play(Key(DOWN.but(sink=4), 6, 1, 'into', lift=0))
    else:                                            # off the ground, both at once, each one bow of cloth
        yield from me.play(Key(P['crouch'], 4), Key(HIGH, 6, 5, 'out', lift=10)); me.bow(0, (far(0), 4, 15), 5, open=.5, flat=.25); me.bow(1, (far(0) - 7, -2, 2), 5, open=.25, flat=.9); yield from me.play(Key(DOWN, 5, 5, 'into', lift=0)); g = end(0, big=1.7, ang=40, lift=3.4, spin=14); rip(c, me.x + me.f * (far(0) - 7), me.y + 1, 7, 40, size * 1.1, me.level, me.f); c.jolt = 3; c.stop = 2; c.thud(me.x, me.y, .7); yield from me.play(Key(DOWN.but(sink=4, lean=.4), 7))
    return g
def folds(me, n): me.gear.folds = max(0, n)
def wheel(c, me, level, dx=0, stages=None, T=13):           # he turns, the sleeves stand out as a wheel
    stages = stages or level; n = 16 + T * stages; hits = {}; R1 = {1: 31, 2: 36, 3: 40}[level]
    def reach(i, k): return 16 + (R1 - 16) * min(1, i / 9) if i < n - 5 else R1
    for i, a in enumerate(me.spin(n, 1.0 + stages, how='both', dx=dx, reach=reach, sink=0, arms=14, up=8)):
        for q in range(stages): keys.stage(q + 1) if i == 8 + q * T else None
        r = reach(i, 0)
        for f in c.foes:
            if f.hidden or i - hits.get(f, -99) < 14 or i < 6: continue
            dx_, dy_ = f.x - me.x, (f.y - me.y) / TILT; d = math.hypot(dx_, dy_)
            if d < r + 5: hits[f] = i; w = 1 if dx_ > 0 else -1; f.hit(3.4 * w, dy_ * .02, 2.6, 24, spin=12 * w, size=1); rip(c, f.x - 3 * w, f.y, 9, 12, .7, level, w); c.stop = 1
        if i % 4 == 0: th = random.random() * math.tau; c.burst('turf', me.x + math.cos(th) * r * .8, me.y + math.sin(th) * r * .45, 1, 2, 1.5, lift=1.6, shape='leaf', rest=24, glow=False); c.dust(me.x + math.cos(th) * r * .7, me.y + math.sin(th) * r * .4, 5, 1)
        yield
def home(me, x0):                                     # back to where the clip began, so that it loops
    d = x0 - me.x
    if abs(d) > 5: keys.stick(1 if d > 0 else -1); yield from me.dash(d, max(5, round(abs(d) / 6))); keys.stick()
    else: yield from me.play(Key(DANCE, 6, d, 'both'))
    me.rest = REST; yield from me.settle(); keys.say(); me.x = x0
def crab(c, x, y, tx=None, ty=None, speed=.6, dir='left'):
    f = Foe(c, x, y, dir=dir); f.speed = speed
    if tx is not None: f.way = (tx, ty if ty is not None else y)
    return f
def split(c, me, a, b, kind='hit'):                 # one before him, one behind: he opens his arms and both sleeves crack at once
    yield from me.play(Key(P['crouch'].but(view='down', near=(7, -12), far=(-7, -10)), 6)); L = [(j, f, 1 if f.x > me.x else -1) for j, f in ((0, b), (1, a))]; [me.cast(j, (f.x - me.x - w * 5, 0, 9), 4, 9, hold=6) for j, f, w in L]; yield from me.play(Key(WIDE, 4, 0, 'into'))
    for j, f, w in L: rip(c, f.x - w * 5, me.y, 9, 12, .9, me.level, w); f.hit(1.6 * w, 0, 2.4, 40, spin=0, size=1)
    c.stop = 2; c.jolt = 2; yield from me.play(Key(WIDE.but(sink=0, near=(-16, -12), far=(16, -12)), 8))
def a_light(level): return (crack_one, crack_two, crack_three)[level - 1]()
def crack_one():                                     # 1: two cracks and the turn; then the one miss of the whole chapter, then the plain wheel
    c = Stage(); me = Dancer(c, 52, 64, 1); a = Foe(c, 92, 64); folds(me, 3)
    def go():
        yield from me.stand(5); keys.say('the sleeve bites only at its very end'); keys.tap('light'); yield from crack(c, me, 'flat', a, push=1.9)
        folds(me, 2); keys.say('each hit lets out cloth: it reaches further'); yield from ready(me, 4); keys.tap('light'); yield from crack(c, me, 'rise', a, push=1.0); yield from ready(me, 5)
        folds(me, 1); keys.tap('light'); g = yield from crack(c, me, 'over', a, push=2.6); [kill(f, 1) for f in g]; folds(me, 0)
        b = crab(c, 184, 64, me.x + 21, speed=4.4); yield from ready(me, 14); keys.say('too near: it hangs slack, cloth gathered in'); keys.tap('light'); yield from me.play(Key(BACK, 6, -2)); b.way = None; me.drape(0, b, 5, 16); yield from me.play(Key(THROW.but(lean=.2, sink=1), 5, 0, 'into')); b.lean = .15; yield from me.play(Key(DANCE.but(near=(12, -9)), 9)); b.lean = 0; folds(me, 3); keys.stick(-1); yield from me.dash(-24, 7); keys.stick()
        d = crab(c, -10, 60, me.x - 24, 62, 2.4, 'right'); b.speed = 1.2; b.way = (me.x + 24, 66); yield from ready(me, 12); keys.press('light', 1); keys.say('held: he turns, the sleeves are a wheel'); yield from wheel(c, me, 1); keys.let('light'); [kill(f, 1 if f.x > me.x else -1) for f in (b, d)]; yield from home(me, 52); yield from me.stand(18)
    return reel(c, go())
def crack_two():                                     # 2: he opens with the turn from above, far out, then both sleeves in the leap; the wheel walks
    c = Stage(); me = Dancer(c, 44, 64, 2); a = crab(c, 122, 58, 104, 63, .9); b = Foe(c, 128, 68); folds(me, 2)
    def go():
        yield from me.stand(7); keys.say('from above, a whole turn on his foot'); keys.tap('light'); yield from crack(c, me, 'over', a, push=2.4); a.way = None; folds(me, 1); yield from ready(me, 6); keys.say('and both at once: the row goes'); keys.tap('light')
        g = yield from crack(c, me, 'both', a, push=3); [f.hit(2.4, 0, 3, 20, spin=12, size=1) for f in (a, b) if f not in g and f.x - me.x < 100]; folds(me, 0); yield from ready(me, 4); [kill(f, 1) for f in (a, b)]
        b2 = crab(c, 190, 64, 87.9, 62.3, 4.2); keys.stick(-1); yield from me.dash(28 - me.x, 9); keys.stick(); d = crab(c, -14, 58, 1.5, 59.6, 1.6, 'right'); e = crab(c, 200, 70, 168.4, 69.9, 2.6); yield from ready(me, 12); b2.way = (53, 60); d.way = (4, 60); e.way = (55, 69)
        keys.press('light', 2); keys.say('held: he walks on inside the wheel'); yield from wheel(c, me, 2, 12); keys.let('light'); [kill(f, 1 if f.x > me.x else -1) for f in (b2, d, e)]; yield from home(me, 44); yield from me.stand(18)
    return reel(c, go())
def crack_three():                                   # 3: one on each side: both sleeves front and back, the double crack overhead, the wheel of four
    c = Stage(); me = Dancer(c, 88, 66, 3); a = Foe(c, 128, 66); b = Foe(c, 46, 66, dir='right'); folds(me, 1)
    def go():
        yield from me.stand(4); keys.say('one on each side: both sleeves crack at once'); keys.tap('light'); yield from split(c, me, a, b); folds(me, 0); yield from ready(me, 5); keys.say('overhead, twice: up it goes, and out'); keys.tap('light'); b.stunned = 50; g = yield from crack(c, me, 'double', a, push=.5); yield from ready(me, 5); [kill(f, 1) for f in g]
        b.speed = 2; b.way = (me.x - 26, 62); d = crab(c, 188, 60, me.x + 27, 61, 3.4); e = crab(c, 200, 72, me.x + 22, 73, 3.4); yield from ready(me, 16); keys.press('light', 3); keys.say('held: four cloths, nothing gets in'); yield from wheel(c, me, 3, -8, None, 9); keys.let('light'); [kill(f, 1 if f.x > me.x else -1) for f in (b, d, e)]; yield from home(me, 88); yield from me.stand(18)
    return reel(c, go())
def gather(c, me, n, kind):                          # the cloth is drawn in, low behind him, hips first
    yield from me.play(Key(LEANB.but(view='left', feet=((7, 0), (-6, 0))), n, -3, 'both'))
def great(c, me, level, foe=None, R=None):            # heavy: gathered and let go, one crack with all of him in it
    far = lambda: abs(foe.x - me.x) - foe.w * .45 if foe else R
    yield from me.play(Key(LEANB, 7, -4, 'both'), Key(LEANB.but(view='left', sink=5), 4, -1)); keys.say(('one crack, with all of him in it', 'one crack: it tears the air open', 'the second sleeve cracks into the tear')[level - 1])
    me.cast(0, (far(), 0, 11), 5, 20, via=(far() * .5, 0, 40), hold=7); yield from me.play(Key(DOWN.but(near=(20, -8), far=(-10, -14)), 5, 7, 'into')); x = me.x + me.f * far(); got = near(c, x, me.y, 11); rip(c, x, me.y, 11, 14, 1.0 + .3 * level, level, me.f, 12); lash(c, x - 6 * me.f, me.y + 3, me.f, 12 + 4 * level, level); c.stop = 2; c.jolt = 3
    [f.hit((2.6 + level) * me.f, 0, 3 + .6 * level, 34, spin=13, size=1.6) for f in got]; yield from me.play(Key(DOWN.but(near=(20, -8), far=(-10, -14), lean=.6), 8))
    if level == 3:
        me.cast(1, (far(), 0, 14), 5, 16, via=(far() * .5, 0, 44), hold=6); yield from me.play(Key(OVER.but(far=(18, -10)), 6, 6, 'into')); x2 = me.x + me.f * far(); rip(c, x2, me.y, 14, -50, 1.7, level, me.f, 12); c.stop = 2; [f.hit(3 * me.f, 0, 2, 20, size=2) for f in got]; yield from me.play(Key(OVER, 6))
    return got
def writes(c, me, level, foe, T=14):                          # heavy held: the loop, a size a stage; let go the crack runs along it and leaves the end
    n = 10 + T * level; a = 0; me.calm = False; p0 = me.p; up = Pose(sink=1, lean=-.12, near=(10, -20), far=(-12, -7), feet=((-7, 0), (6, 0)))
    for i in range(n):
        st = min(level, 1 + i // T); r = (10, 14, 18)[st - 1] if i % T > 4 or i < T or i >= T * level else (10, 14, 18)[st - 2] + (i % T) * .8; a += .30 + .04 * st; keys.stage(st) if i % T == 0 and i // T < level else None
        me.p = p0.mix(up.but(near=(10 + 3 * math.cos(a), -19 + 3 * math.sin(a)), view='right'), min(1, (i + 1) / 6)); me.loop(0, -a, r, 23 + r * .5, 12 + r * .7, 1.15)
        if level == 3: me.loop(1, -a + math.pi, r * .6, 23 + r * .5, 12 + r * .7, 1.0)
        if i % 5 == 0: c.burst('turf', me.x + me.f * (6 + r * math.cos(a)), me.y + 3, 1, 2, 1.4, lift=2, shape='leaf', rest=20, glow=False)
        yield
    keys.let('heavy'); yield from me.play(Key(BACK.but(near=(-8, -24), lean=-.35), 4, -3)); R = abs(foe.x - me.x) - foe.w * .5; me.cast(0, (R, 0, 12), 7, 26, via=(R * .5, 0, 30), hold=8); me.cast(1, (R - 4, -1, 12), 7, 22, via=(R * .5, 0, 26), hold=8) if level == 3 else None
    yield from me.play(Key(THROW.but(lean=.55, sink=4), 7, 7, 'into')); x = foe.x - me.f * foe.w * .5; c.stop = 3; c.jolt = 4; rip(c, x, me.y, 12, 12, 1.2 + .35 * level, level, me.f, 13); lash(c, x - 8 * me.f, me.y + 3, me.f, 20, level); [f.hit((2.4 + level) * me.f, 0, 3.4, 34, spin=14, size=1.6) for f in near(c, x, me.y, 12)]
    return Gale(c, x + 4 * me.f, me.y, 12, me.f, 90, .8 + .2 * level, level) if level > 1 else None
def cut(c, g, n, hit=None):                           # n frames: the flying slit strikes whom it passes
    for _ in range(n):
        for f in c.foes if g and not g.gone else ():
            if f not in g.met and not f.hidden and abs(f.x - g.x) < 9 and abs(f.y - g.y) < 11: g.met.append(f); f.hit(3.4 * g.way, 0, 3, 26, spin=12, cut=70, size=1.3); f.due = c.t + 9
        for f in c.foes: kill(f, 1) if getattr(f, 'due', None) == c.t else None
        yield
def a_heavy(level):
    c = Stage(); me = Dancer(c, 44, 64, level); a = Foe(c, 94, 64); folds(me, 1)
    def go():
        yield from me.stand(8); keys.say('he gathers the cloth in behind him'); keys.tap('heavy'); g = yield from great(c, me, level, a); yield from cut(c, None, 6); [kill(f) for f in g]
        yield from ready(me, 8); keys.stick(-1); yield from me.dash(-26, 6); keys.stick(); b = crab(c, 182, 64, me.x + 62, speed=2.4); d = crab(c, 206, 65, me.x + 84, speed=2.4); e = crab(c, 228, 63, me.x + 106, speed=2.4) if level > 1 else None
        keys.press('heavy', level); keys.say(('held: a loop, and the crack runs along it', 'held: a loop a stage, the crack runs along it', 'held: two loops, one crack runs along both')[level - 1]); g = yield from writes(c, me, level, b)
        keys.say(('it comes out at the very end', 'it leaves the cloth and flies on alone', 'it leaves the cloth and goes through them all')[level - 1]); yield from cut(c, g, 8); 
        for f in near(c, me.x + 80, me.y, 60): f.due = c.t + 4 if f.hits and not getattr(f, 'due', 0) else 0
        yield from cut(c, g, 12); yield from ready(me, 6); yield from cut(c, None, 6); [kill(f) for f in c.foes if f.hits]; yield from home(me, 44); yield from me.stand(20)
    return reel(c, go())
def bound(f, on=True):
    f.held_ = on; f.grip = True if on else None; f.shake = on; f.stunned = 9 if on else f.stunned; f.vx = 0
def bind(c, me, f, k):                                # b's light: the k-th turn of cloth is laid on it
    if k == 1:                                        # low along the grass, round its legs
        yield from me.play(Key(COIL.but(sink=6, far=(9, -4), near=(-13, -4), view='right'), 6, -2)); me.cast(0, (abs(f.x - me.x) - 7, 3, 6), 4, 7); yield from me.play(Key(LOW, 4, 5, 'into')); f.hit(0, 0, 0, 9, size=.6); bound(f); me.wrap(0, f, 1, 0, 1, 7); yield from me.play(Key(LOW.but(lean=.2, near=(14, -8)), 5))
    elif k == 2:                                      # a whole turn on his foot, the cloth goes with him
        me.wrap(0, f, 2, .5, 1, 11)
        for a in me.spin(12, 1, dx=-4, arms=12, up=10, sink=1): f.stunned = 9; yield
        f.hit(0, 0, 0, 9, size=.6); yield from me.play(Key(LEANB.but(near=(12, -11), feet=((6, 0), (-7, 0))), 4))
    else:                                             # over his own head, the other sleeve, the other way round
        yield from me.play(Key(HIGH.but(near=(12, -12)), 6, 4, 'out', lift=12)); f.stunned = 9; me.cast(1, (abs(f.x - me.x) - 5, -2, 15), 4, 12, via=(20, -2, 40)); yield from me.play(Key(OVER.but(near=(12, -10)), 4, 3, 'into', lift=0)); me.wrap(1, f, 1.3, 0, 1, 7, way=-1); f.hit(0, 0, 0, 9, size=.8); c.dust(me.x, me.y, 6, 1); yield from me.play(Key(OVER.but(near=(12, -10), lean=.2), 7))
    f.stunned = 9
def off(me, f): bound(f, False); f.shake = False; f.stunned = 20
def top(c, me, f, turns, end=True):                   # out of the cloth it comes spinning, a stretch a turn, into whoever stands there
    way = me.f; n = 9 + 6 * turns; twirl(c, f, n, min(3, turns), {1: 'Wyb', 2: 'Wyb', 3: 'Wip'}[me.level]); x0 = f.x; far = 25 * turns; done = []
    for i in range(n):
        f.x = x0 + way * far * EASE['out']((i + 1) / n); f.stunned = 9
        for g in c.foes:
            if g is not f and g not in done and not g.hidden and abs(g.x - f.x) < 15 and abs(g.y - f.y) < 12: done.append(g); g.hit(2.6 * way * (.4 if g.big else 1), (g.y - f.y) * .05, 4, 26, spin=14, size=1.3); star(c, (g.x + f.x) / 2, g.y, 9, .8, tones='Wsr' if me.level < 3 else 'Wip'); c.jolt = 2
        yield
    if end: kill(f, way); [kill(g, way) for g in done if not g.big]
def pull(c, me, f, turns, end=True):                  # b's heavy: hips first, then the whole man hauls the cloth back
    yield from me.play(Key(LOW.but(near=(15, -9), far=(11, -8)), 5, 2)); me.pull = 1.0; js = [j for j in (0, 1) if j in me.led]
    yield from me.play(Key(LEANB.but(near=(9, -10), far=(8, -11)), 3, -3)); [me.wrap(j, f, turns if j == 0 else 1.3, 1, .05, 5, hold=0, way=1 if j == 0 else -1) for j in js]; bound(f, False); f.shake = False; f.hit(0, 0, 0, 20, size=1.2); c.stop = 1; c.go(top(c, me, f, turns, end)); yield from me.play(Key(LEANB.but(view='left', near=(-3, -14), far=(-14, -8), lean=-.6), 5, -5, 'snap')); me.pull = 0.0; me.loose(); yield from me.play(Key(LEANB.but(view='left', near=(-6, -13), far=(-14, -7)), 6))
def zip_(c, me, f):                                   # the chain's end: he draws himself in along the cloth, the knee first
    yield from me.play(Key(LEANB.but(near=(11, -11), far=(9, -10)), 5, -3)); me.pull = 1.0; d = abs(f.x - me.x) - 15; yield from me.play(Key(P['flykick'].but(near=(6, -13), far=(-10, -14), feet=((15, -8), (-4, -6))), 5, d, 'into', 'N', lift=8)); off(me, f); me.loose(); me.pull = 0.0; f.hit(4.2 * me.f, 0, 3.2, 30, spin=15, size=1.5); rip(c, f.x - 6 * me.f, f.y, 11, 12, .9, me.level, me.f); c.stop = 2; c.jolt = 3; yield from me.play(Key(P['flykick'].but(lean=-.5, near=(-9, -15), far=(8, -15)), 5, 3)); yield from me.play(Key(DANCE.but(sink=4), 5, lift=0)); kill(f, me.f)
def round_(c, me, f, stages, had=0):                  # light held: he dances round it, every round is a turn more
    r = abs(f.x - me.x); T = ((18, 15, 12) if stages < 3 else (15, 12, 10))[:stages]; n = sum(T); me.calm = False; bound(f); y0 = f.y; me.wrap(0, f, had + stages, had / (had + stages) + .02, 1, n)
    for i in range(n):
        q = next(j for j in range(stages) if i < sum(T[:j + 1])); k = q + (i - sum(T[:q]) + 1) / T[q]; a = math.pi - math.tau * k; keys.stage(1 + q) if i == sum(T[:q]) else None; me.dir = 'right'; me.x = f.x + r * math.cos(a); me.y = y0 - 12 * math.sin(a); f.stunned = 9; w = i / 5 * math.pi; me.smear = 'NF'
        me.p = Pose(sink=1 + (i % 5 < 2), lean=.22 * math.sin(a), view=('right', 'up', 'left', 'down')[round(2 - a / (math.pi / 2)) % 4], near=(-12 * math.cos(a), -12), far=(9 * math.cos(a), -5), feet=((-4 + 5 * math.cos(w), min(0, 3 * math.sin(w))), (3 - 5 * math.cos(w), min(0, -3 * math.sin(w))))); me.deep = [3, -3]
        c.dust(me.x, me.y, 4, 1) if i % 6 == 0 else None; yield
    me.y = y0; me.x = f.x - r; me.smear = ''
def crush(c, me, f):                                  # let go: the cloth is drawn tight
    yield from me.play(Key(LOW.but(near=(14, -9), far=(10, -8)), 4)); me.pull = 1.0; yield from me.play(Key(LEANB.but(near=(8, -11), far=(6, -12), lean=-.6), 3, -4, 'snap')); f.sq = .8; f.hit(0, 0, 0, 20, size=1.8); rip(c, f.x, f.y, f.high, 90, 1.1, me.level); c.stop = 3; c.jolt = 3; yield from me.play(Key(LEANB.but(near=(8, -11), far=(6, -12), lean=-.65), 5)); f.sq = 1; off(me, f); me.pull = 0.0; me.loose()
def rises(c, me, level, T=13):                              # heavy held: the cloth stands under him, bent like a spring
    H = (20, 29, 37)[level - 1]; n = 8 + T * level; me.calm = False; yield from me.play(Key(P['crouch'].but(near=(-11, -3), far=(12, -3), view='down'), 5)); top_ = HANG
    p0 = me.p; c.dust(me.x, me.y, 9, 1); c.dust(me.x, me.y, 9, -1)
    for i in range(n + 8):
        st = min(level, 1 + i // T); keys.stage(st) if i % T == 0 and i // T < level else None; want = (20, 29, 37)[st - 1]; me.lift += (want - me.lift) * .22; me.p = p0.mix(top_.but(near=(-11 + math.sin(i * .3), -7), far=(11 + math.sin(i * .3), -7), view='down' if i % 26 < 17 else 'right'), min(1, (i + 1) / 6)); me.blades(min(1, .5 + i * .05), wide=25 + 2 * math.sin(i * .3)); yield
def falls(c, me, level, dx=14):                       # let go: he comes down turning, the cloths beat the ground round him
    keys.let('heavy'); l0 = me.lift; yield from me.play(Key(HIGH.but(view='down', feet=((-5, -7), (5, -7))), 4, 0, lift=l0 + 1)); x0 = me.x; me.loose()
    for i, a in enumerate(me.spin(9, 1.25, dx=dx, arms=13, up=14, how='line', reach=24)): me.lift = l0 * (1 - ((i + 1) / 9) ** 2); yield
    me.lift = 0; me.p = KNEEL; R = (30, 36, 40)[level - 1]; me.bow(1, (R, 2, 1), 3, 9, .4, .1); me.bow(0, (-R, 2, 1), 3, 9, .4, .1)
    if level == 3: me.bow(2, (-R * .62, -14, 1), 3, 9, .5, -.5); me.bow(3, (R * .62, -14, 1), 3, 9, .5, -.5)
    yield from me.play(Key(KNEEL.but(sink=2), 3)); c.jolt = 6; c.stop = 3; c.thud(me.x, me.y, 1.2)
    for w in (1, -1) if level > 1 else (1,): lash(c, me.x + w * (R - 14), me.y + 2, w, 18, level); rip(c, me.x + w * R, me.y, 10, 14, .9 + .3 * level, level, w, 12); c.dust(me.x + w * R, me.y, 9, w)
    got = [f for f in c.foes if not f.hidden and abs(f.x - me.x) < R + 9 and abs(f.y - me.y) < 16 and (level > 1 or f.x > me.x - 14)]
    for f in got: w = 1 if f.x > me.x else -1; f.hit(3 * w, 0, 4.2, 30, spin=14 * w, size=1.6)
    if level == 3: [Gale(c, me.x + w * R, me.y, 11, w, 60, 1.0, 3) for w in (1, -1)]
    yield from me.play(Key(KNEEL, 9)); return got
def b_light(level):
    c = Stage(); me = Dancer(c, 46, 64, level); a = Foe(c, 88, 64)
    def go():
        yield from me.stand(4); keys.say('each light lays one turn of cloth on it'); keys.tap('light'); yield from bind(c, me, a, 1); yield from me.play(Key(DANCE.but(near=(13, -9)), 3)); keys.tap('light'); yield from bind(c, me, a, 2)
        if level > 1: keys.tap('light'); yield from bind(c, me, a, 3)
        keys.tap('light'); keys.say(('the last: he draws himself in, foot first', 'the fourth: he draws himself in, foot first', 'the fourth: he draws himself in, foot first')[level - 1]); yield from zip_(c, me, a)
        keys.say(); b = crab(c, 184, 64, 106, speed=3.6); keys.stick(-1); yield from me.dash(-(me.x - 78), 8); keys.stick(); b.way = (106, 64); yield from ready(me, 7); b.way = None
        keys.press('light', level); keys.say(('held: he dances round it, that is a turn', 'held: he dances round it, a turn each time', 'held: three rounds, and it is a bundle')[level - 1]); yield from bind(c, me, b, 1); yield from me.play(Key(LOW.but(sink=3, lean=.1, near=(13, -9)), 5, max(-9, b.x - me.x - 24), 'both')); yield from round_(c, me, b, level, 1); keys.let('light'); keys.say('let go: he draws it tight'); yield from crush(c, me, b); yield from me.play(Key(LEANB, 3)); kill(b)
        yield from home(me, 46); yield from me.stand(18)
    return reel(c, go())
def b_heavy(level):
    c = Stage(); Y = 66 if level < 3 else 80; me = Dancer(c, 42, Y, level); a = Foe(c, 82, Y); b = Foe(c, 82 + 20 + 9 * level, Y - 3); d = Foe(c, 82 + 36 + 12 * level, Y + 3) if level > 1 else None
    def go():
        yield from me.stand(6); keys.tap('light'); keys.say('light: a turn on it'); yield from bind(c, me, a, 1)
        if level > 1: keys.tap('light'); keys.say('light: one more'); yield from bind(c, me, a, 2)
        if level > 2: keys.tap('light'); keys.say('light: and the third'); yield from bind(c, me, a, 3)
        keys.tap('heavy'); keys.say(('heavy: he pulls, it spins out into the next', 'heavy: two turns, it spins twice as far', 'heavy: three turns, it spins through all')[level - 1]); yield from pull(c, me, a, level); yield from ready(me, 4); keys.stick(1); yield from me.go(68 - me.x, 2.8, run=True); keys.stick(); keys.say()
        foes = [crab(c, 186, Y, 92 if level < 3 else 101, speed=2)] + ([crab(c, -14, Y + 1, 43 if level < 3 else 34, speed=2, dir='right'), crab(c, 208, Y - 2, 110, speed=2)] if level > 1 else [])
        keys.press('heavy', level); keys.say(('held: he stands up on his own sleeves', 'held: higher a stage, on bent cloth', 'held: as high as the cloth will bend')[level - 1]); yield from rises(c, me, level, (13, 13, 10)[level - 1]); keys.say(('let go: he comes down, one sleeve before him', 'let go: he comes down, a sleeve to each side', 'let go: four cloths beat the ground')[level - 1]); g = yield from falls(c, me, level, 0); [kill(f, 1 if f.x > me.x else -1) for f in g]
        yield from home(me, 42); yield from me.stand(18)
    return reel(c, go())
def look(level):
    c = Stage(); me = Dancer(c, 60, 66, level)
    def go():
        yield from me.stand(6); me.rest = DANCE; yield from ready(me, 8); yield from me.stand(34); keys.stick(1); yield from me.go(18); yield from me.go(34, 2.2, run=True); keys.stick(); yield from ready(me); yield from me.play(Key(DANCE, 8)); keys.stick(-1); yield from me.dash(60 - me.x, 9); keys.stick(); me.rest = REST; yield from me.settle(); yield from me.stand(24)
    return reel(c, go())
def struck(c, me, way, by=None):                      # a blow taken: he is thrown a step, his cloth goes with him
    me.flash = 2; star(c, me.x - way * 6, me.y, 10, .8, tones='Wso'); c.stop = 2; me.loose(); yield from me.play(Key(P['wind'].but(lean=-.55 * way * me.f, near=(-12, -16), far=(12, -15), head=(-2, 1)), 5, way * me.f * 12, 'out', 'N'), Key(DANCE.but(sink=5), 5, way * me.f * 3))
def a_big(level):
    c = Stage(); me = Dancer(c, 42, 64, level); b = Foe(c, 126, 64, big=True); b.speed = .8; folds(me, 0)
    def go():
        yield from me.stand(8); b.way = (me.x + 34, 64); yield from ready(me, 6); yield from me.play(Key(DANCE, 6)); keys.say('a big one: he stops it at every step'); keys.tap('light'); yield from crack(c, me, 'flat', b, push=9); yield from ready(me, 5); yield from me.play(Key(DANCE, 6))
        keys.tap('light'); yield from crack(c, me, 'over', b, push=10); yield from ready(me, 5); yield from me.play(Key(DANCE, 6)); keys.tap('light'); yield from crack(c, me, 'both', b, push=11, size=.8); yield from ready(me, 6); b.stunned = 40
        keys.press('heavy', 2); keys.say('and while it reels, the loop'); g = yield from writes(c, me, level, b); b.hit(6, 0, 0, 40, size=2); keys.say('the crack goes through its shell'); yield from cut(c, g, 9); kill(b, 1, 2.4); yield from ready(me, 6); yield from home(me, 42); yield from me.stand(18)
    return reel(c, go())
def b_big(level):
    c = Stage(); me = Dancer(c, 42, 64, level); b = Foe(c, 98, 64, big=True); b.speed = .9; d = crab(c, 190, 65, 126, speed=2)
    def go():
        yield from me.stand(8); b.way = (me.x + 38, 64); yield from ready(me, 6); yield from me.play(Key(DANCE, 12)); b.way = None; keys.say('a big one: the cloth goes over its eyes'); keys.tap('light'); yield from bind(c, me, b, 1); keys.tap('light'); yield from bind(c, me, b, 2)
        keys.say('it sees nothing and goes for its own'); b.grip = None; b.held_ = False; b.shake = False; b.stunned = 0; b.dir = 'right'; b.speed = 1.5; b.way = (106, 65); me.p = me.p.but(near=(15, -10)); x0 = me.x
        for i in range(24):
            me.p = LEANB.but(near=(13, -10), far=(9, -9), lean=-.35, feet=((8, 0), (-6, 0))); w = b.x - me.x; me.x += max(0, w - 50); c.dust(me.x + 6, me.y, 4, 1) if i % 4 == 0 and w > 48 else None
            if not d.hidden and d.x - b.x < 21 and not d.hits: d.hit(3.5, 0, 4, 30, spin=14, size=1.6); star(c, d.x - 6, d.y, 9, 1); c.stop = 2
            yield
        kill(d); keys.tap('heavy'); keys.say('heavy: the pull turns it round and round'); bound(b); yield from pull(c, me, b, 1, end=False); b.stunned = 60; b.shake = False; yield from ready(me, 6); keys.stick(1); yield from me.go(max(2, b.x - me.x - 50), 2.4); keys.stick(); b.stunned = 40
        keys.say('and dizzy it takes both sleeves'); keys.tap('heavy'); yield from crack(c, me, 'both', b, push=5, size=1.1); kill(b, 1, 2.4); yield from ready(me, 4); yield from home(me, 42); yield from me.stand(20)
    return reel(c, go())
def a_fight(level):
    c = Stage(); me = Dancer(c, 40, 66, level); a = Foe(c, 80, 66); folds(me, 2)
    def go():
        yield from me.stand(4); keys.tap('light'); keys.say('light, light, and under it'); yield from crack(c, me, 'flat', a, push=1.6); folds(me, 1); keys.tap('light'); yield from crack(c, me, 'over', a, push=1.2); keys.stick(0, -1); keys.tap('light'); folds(me, 0); yield from me.play(Key(DANCE, 3)); g = yield from crack(c, me, 'rise', a, push=.8)
        keys.stick(); keys.tap('light'); keys.say('up there both sleeves meet it'); a.grip = True; a.lift = max(a.lift, 24); yield from me.play(Key(HIGH, 5, 6, 'out', lift=17)); me.cast(0, (abs(a.x - me.x) - 3, 2, a.lift + 9 - me.lift + 14), 4, 12); me.cast(1, (abs(a.x - me.x) - 3, -2, a.lift + 6), 4, -12); yield from me.play(Key(OVER.but(near=(17, -15), feet=((-9, -7), (3, -8))), 4, 2, lift=18)); a.grip = None; a.hit(3.4, 0, -1.5, 30, spin=16, size=1.8); rip(c, a.x - 3, a.y, a.lift + 9, 20, 1.3, level); c.stop = 2; yield from me.play(Key(DOWN, 7, 3, 'into', lift=0)); kill(a)
        b = crab(c, -12, 66, me.x - 9, speed=3.4, dir='right'); d = crab(c, 184, 65, me.x + 48, 66, 4.4); e = crab(c, 204, 71, me.x + 34, 70, 2.2); keys.tap('light'); keys.say('one is kept off, one is at his back'); yield from me.play(Key(BACK, 6, -2)); me.cast(0, (d.x - me.x - 7, 0, 9), 5, 12); yield from me.play(Key(THROW, 5, 3, 'into')); rip(c, d.x - 4, me.y, 9, 12, .6, level); d.hit(1.2, 0, .6, 16, size=.8); d.way = (me.x + 34, 64); b.way = None; b.x = me.x - 15; folds(me, 3); yield from struck(c, me, 1)
        keys.press('light', 3); keys.say('held: the wheel takes all who came near'); yield from wheel(c, me, level, 0, 2, 5); keys.let('light'); [kill(f, 1 if f.x > me.x else -1) for f in (b, d, e) if f.hits]
        z = Foe(c, 196, 66, big=True); z.speed = 2.8; z.way = (132, 66); h = crab(c, 214, 65, 154, speed=2.8); keys.stick(-1); yield from me.dash(-(me.x - 50), 8); keys.stick(); keys.press('heavy', 3); keys.say('heavy, held: the great loop'); g = yield from writes(c, me, level, z, 7); z.hit(5, 0, 0, 40, size=2); keys.say('one crack, and it goes on through them'); yield from cut(c, g, 6); kill(z, 1, 2.6); yield from cut(c, g, 4); kill(h) if h.hits else None
        yield from home(me, 40); yield from me.stand(17)
    return reel(c, go())
def b_fight(level):
    c = Stage(); me = Dancer(c, 44, 66, level); a = Foe(c, 84, 66); b = Foe(c, 114, 63); d = Foe(c, 131, 69)
    def go():
        yield from me.stand(4); keys.tap('light'); keys.say('light: a turn. light: a turn'); yield from bind(c, me, a, 1); keys.tap('light'); yield from bind(c, me, a, 2); keys.tap('heavy'); keys.say('heavy: out it comes, into its own'); yield from pull(c, me, a, 2)
        e = crab(c, -14, 66, me.x - 13, speed=3.6, dir='right'); keys.say('one is at his back'); yield from me.play(Key(DANCE, 7)); e.way = None; e.x = me.x - 15; yield from struck(c, me, 1); h = crab(c, 188, 66, me.x + 40, speed=4)
        yield from me.play(Key(DANCE, 4)); h.way = None; keys.say('a sleeve for each side'); keys.tap('light'); yield from me.play(Key(P['crouch'].but(view='down', near=(6, -12), far=(-6, -10)), 5)); me.cast(0, (e.x - me.x + 6, 1, 7), 4, 8); me.cast(1, (h.x - me.x - 6, -1, 7), 4, 8); yield from me.play(Key(Pose(sink=3, view='down', near=(-15, -9), far=(16, -9), feet=((-8, 0), (8, 0))), 4)); [f.hit(0, 0, 0, 9, size=.8) for f in (e, h)]; [bound(f) for f in (e, h)]; me.wrap(0, e, 1.5, 0, 1, 7, way=-1); me.wrap(1, h, 1.5, 0, 1, 7); yield from me.play(Key(Pose(sink=2, view='down', near=(-15, -10), far=(16, -10), feet=((-8, 0), (8, 0))), 9))
        keys.tap('heavy'); keys.say('heavy: both are hauled in, and he is gone'); me.pull = 1.0; yield from me.play(Key(Pose(sink=5, view='down', near=(-12, -8), far=(12, -8), feet=((-8, 0), (8, 0))), 4)); x1, x2 = e.x, h.x; p0 = me.p
        for i in range(8): k = EASE['into']((i + 1) / 8); e.x = lerp(x1, me.x - 7, k); h.x = lerp(x2, me.x + 7, k); me.lift = 34 * EASE['out']((i + 1) / 8); me.p = p0.mix(Pose(sink=-1, view='down', near=(-9, -2), far=(9, -2), feet=((-5, -7), (5, -8))), min(1, i / 4)); yield
        [bound(f, False) for f in (e, h)]; [setattr(f, 'shake', False) for f in (e, h)]; me.loose(); me.pull = 0.0; e.hit(-2.2, 0, 3, 30, spin=-13, size=1.6); h.hit(2.2, 0, 3, 30, spin=13, size=1.6); star(c, me.x, me.y, 10, 1.3); c.stop = 3; c.jolt = 4
        z = Foe(c, 196, 66, big=True); z.speed = 2.4; z.way = (me.x + 50, 66); q = crab(c, -16, 66, me.x - 19, speed=2.6, dir='right'); keys.press('heavy', 3); keys.stage(1); keys.say('and stands above them on his sleeves')
        for i in range(40): me.lift += (25 - me.lift) * .2; me.p = HANG.but(near=(-11 + math.sin(i * .3), -7), far=(11 + math.sin(i * .3), -7)); me.blades(min(1, .4 + i * .08), wide=25 + 2 * math.sin(i * .3)); keys.stage(1 + i // 12) if i in (12, 24) else None; (kill(e, -1), kill(h, 1)) if i == 8 else None; yield
        keys.say('four cloths come down with him'); g = yield from falls(c, me, level, 16); [kill(f, 1 if f.x > me.x else -1, 2.4) for f in g]; yield from ready(me, 4); yield from home(me, 44); yield from me.stand(17)
    return reel(c, go())
import legs; legs.grow(Dancer)
SCENES = dict(look=look, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight); LEVELS = dict(a_big=(2,), b_big=(2,), a_fight=(3,), b_fight=(3,))
