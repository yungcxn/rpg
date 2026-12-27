# was_a.py: set a, Left Standing. a step out of a blow leaves himself there in his pose; the foe that strikes it has turned its back: his next blow lands double
from was_hit import *
SEE = bool(os.environ.get('SEE'))
def look(l):
    c, me = new(l, 50, 62)
    def go():
        yield from me.stand(8); keys.stick(1); keys.say('light on the balls of his feet'); yield from me.walk(88, speed=1.5); keys.say('gone, and still there'); yield from me.slip(144, 60, leave='walk'); keys.stick(); yield from me.stand(5)
        keys.stick(-1)
        if l > 1: yield from me.slip(112, 84, leave='stand', face='left'); keys.stick(); yield from me.stand(6); keys.stick(-1)
        else: yield from me.walk(118, 74, speed=1.4)
        if l > 2: yield from me.slip(62, 42, leave='jab', face='left'); yield from me.stand(4)
        yield from me.slip(46, 62, leave=None, face='left'); keys.say(('dust, that has not noticed yet', 'his rags, wound round nothing', 'his own shadow, got up')[l - 1]); yield from me.play(Key(me.rest.but(view='down'), 2), Key(me.rest, 2)); me.dir = 'right'; keys.stick()
        yield from me.walk(50, face='right'); yield from me.stand(10)
        for q in me.lefts: q.go(); yield from me.stand(4)
        yield from me.stand(80)
    keys.say('Where he was'); return c.film(go(), n=160)
def a_light(l):
    c, me = new(l, 46, 68); a = Crab(c, 98, 68, lambda: (73, 68))
    def go():
        yield from me.stand((13, 11, 3)[l - 1]); keys.tap('light'); keys.say('light: a blow and a step out of it'); yield from blow(me, 'cock', 'jab', a, 'tap', vx=1.5, hold=2, stun=9)
        L = yield from me.slip(112, 64, face='left', leave='jab'); c.go(lure(c, a, L)); keys.say('it strikes the one he left'); yield from me.walk(L.x + 21 + 27, 68, speed=1, face='left'); yield from until(lambda: a.fooled)
        if l == 3: grip(c, L, a); yield from pause(3)
        keys.tap('light'); keys.say(('and has turned its back: it lands twice', 'and has turned its back: it lands twice', 'his shadow holds on to it')[l - 1])
        if l == 1: c.go(after(L, 7)); yield from blow(me, 'coil', 'heel', a, 'heel', vx=5, up=2.8, spin=9, limb='F', second=True, hold=7, dist=20, going='stay', then=flown(c, a, 9, -1.6)); L = me.late1; L.dir = 'right'; me.lefts = [L]; yield from me.settle(5)
        if l == 2:
            yield from blow(me, 'cock', 'up', a, 'up', vx=.35, up=4.7, spin=5, limb='N', by=L, hold=5, dist=5, rise=22, going='back'); keys.tap('light'); keys.say('one more in the air, and one stays there')
            yield from me.play(Key(S['coil'], 2), Key(S['leap'], 4, -2, lift=17)); me.pose_name = 'fly'; c.go(hang(a, me.x - 31, 25, 3)); yield from blow(me, 'leap', 'fly', a, 'fly', n=(2, 1), wmove=0, vx=4.4, up=.6, spin=16, limb='N', lift=20, hold=2, then=flown(c, a, 8, -2)); me.leave('fly'); yield from me.slip(me.x + 26, 68, face='left', n=3)
        if l == 3:
            yield from blow(me, 'coil', 'heel', a, 'heel', vx=0, limb='F', hold=5, stun=60); L2 = yield from me.slip(132, 52, face='left', leave='heel', land=2); keys.tap('light'); a.gripped = True; grip(c, L2, a); keys.say('two hold on: it comes apart between them'); c.go(pull(L, L2))
            for q in (L, L2): q.hot = 8
            yield from me.play(Key(S['stamp0'], 5, how='both'), Key(S['stamp1'], 2, how='into')); c.go(torn(c, a, L, L2)); yield from me.play(Key(S['stamp1'].but(lean=.16), 5)); L2.go(); yield from me.settle(3)
        for q in me.lefts[1:]: q.go()
        yield from held(L)
    def held(L):
        crabs = [Crab(c, 172 + 13 * i, y, speed=2.5) for i, y in enumerate((68, 72, 66)[:max(2, l)])]; keys.press('light', l); keys.say('held: low, behind their backs'); X = L.x
        for i, f in enumerate(crabs): c.go(lure(c, f, L, 21 + 21 * i) if i == 0 else queue(c, f, L, 21 + 21 * i))
        def tick(i, n):
            me.long = 1 + i / n * .9
            for q in range(l):
                if i == round(n * (q + 1) / l) - 1: keys.stage(q + 1); c.dust(me.x, me.y, 6, -1)
        yield from (me.walk(X + 98, 45, speed=2.3, each=tick, low=-5) if l < 3 else stroll(me, X, tick)); yield from me.walk(X + (75, 86, 100)[l - 1], 69, speed=1.9, face='left', mark=False, low=-5); yield from until(lambda: crabs[0].fooled); keys.let('light'); last = crabs[-1]
        if l == 1:
            keys.say('let go: one blow, out of nowhere'); yield from me.play(Key(S['coil'], 4, 2, how='both')); c.go(bowl(c, last, crabs[0])); yield from blow(me, 'run', 'drive', last, 'knee', n=(1, 2), wmove=0, vx=4.4, up=.6, limb='N', hold=1)
            yield from me.play(Key(S['drive'], 5, 2)); yield from me.settle(6)
        if l == 2:
            keys.say('let go: down on one, and on to the next')
            yield from me.play(Key(S['coil'], 3), Key(S['leap'], 6, -(me.x - last.x) * -.62, lift=30)); yield from stomp(me, last, crabs[0]); yield from me.settle(5)
        if l == 3:
            keys.say('let go: all of them, on one knee'); yield from me.play(Key(S['coil'], 3, 2, how='both')); yield from carry(me, crabs, L); yield from me.settle(5)
        yield from me.stand(2 if l < 3 else 0); me.dir = 'left'; keys.say('and he is where he was'); L.go(); [q.go() for q in me.lefts]; yield from home(me, 46, 68); print(f'a_light_{l} done at', len(c.sc.frames)); yield from me.stand(30)
    keys.say('Left Standing'); return c.film(go(), n=270 if SEE else (188, 210, 210)[l - 1])
def queue(c, f, l, dist): f.fooled = False; f.way = lambda: (l.x + dist, f.y); yield
def bowl(c, a, b):                                   # one thrown into the other: they meet, both go
    yield from until(lambda: a.vx != 0, 12); yield from until(lambda: a.x - b.x < 17, 12); a.vx *= .3; c.go(sent(c, b, -1, 'tap', vx=-3.4, up=2.4, spin=-9, then=flown(c, b, 9, -1.4))); yield from pause(3); c.go(breakup(c, a, -.6))
def gone(L): yield; L.go()
def after(q, n): yield from pause(n); q.go()
def stroll(me, X, tick): yield from me.walk(X + 62, 42, speed=2.4, low=-5, each=lambda i, n: tick(i, 2 * n)); yield from me.walk(X + 98, 44, speed=2.4, low=-5, each=lambda i, n: tick(i + n, 2 * n))
def pull(L, L2):
    for i in range(9): L.dx = -7 * EASE['hang']((i + 1) / 9); L2.dx = 7 * EASE['hang']((i + 1) / 9); yield
def torn(c, a, L, L2):                               # both shadows pull: it comes apart between them
    a.gripped = False; a.hit(0, 0, 0, 20, scrap=False); a.flash = 2; yield
    c.stop = 4; c.jolt = 4; spill(c, a, 1, 'heel', 3); spill(c, a, -1, 'bowl', 3); yield
    q = a.cell(); a.hidden = True
    for s in (-1, 1): h = {p: v for p, v in q.px.items() if (p[0] + p[1] * .3 + 3) * s > 0}; h = ink({(x - s * 5, y + 8): v for (x, y), v in h.items()}); c.pieces.append(Bitten(h, a.x + s * 5, a.y, 8, s * 2.6, .1 * s, 2.4, spin=.12 * s, rest=8, bounce=.2))
    c.burst('steel', a.x, a.y, 10, 9, 2.4, lift=2.2, shape='shard', rest=10, streak=0, life=22); [q.struck(1 if q.x > a.x else -1) for q in (L, L2)]
def stomp(me, a, b):                                 # from above on the first, off it onto the second
    c = me.c; yield from me.play(Key(S['drop'], 2, 0, how='line', lift=24), Key(S['drop'], 2, me.x - a.x - 3, how='into', lift=17, smear='NF')); a.sq = .8; c.go(contact(c, a, 0, 0, 0, 3, jolt=3)); spill(c, a, 1, 'down'); yield from me.play(Key(S['drop'], 2, 0, lift=14)); a.sq = .62; c.go(breakup(c, a, 1.2, 1))
    yield from me.play(Key(S['leap'], 5, -11, lift=24), Key(S['fly'], 2, max(2, me.x + 11 - b.x - 28), how='line', smear='N', lift=9)); s = me.f; c.go(contact(c, b, 3.8 * s, 2.2, -14, 4, jolt=4, then=flown(c, b, 8, -1.8))); spill(c, b, s, 'bowl'); yield from me.play(Key(S['fly'], 4, 3, lift=7), Key(S['skid'], 3, 6, lift=0))
def carry(me, fs, L):                                # three on one knee, through the shadow, and off
    c = me.c; got = []; hold = 0; s = me.f; me.p = S['drive']; me.smear = 'N'
    for i in range(40):
        me.x += 5.4 * s; me.p = S['drive'].but(i=i // 3); me.long = 1.7; me.calm = False
        for f in reversed(fs):
            if f not in got and (f.x - me.x) * s < 20 + 7 * len(got): got.append(f); f.hit(0, 0, 0, 60, scrap=False); f.flash = 2; f.way = None; spill(c, f, s, 'tap', 3, .8); c.jolt = 2; f.gripped = False; hold = 2
        for j, f in enumerate(got): f.x = me.x + s * (20 + 7 * j); f.lift = 3 + j * 3; f.vu = 0; f.turn = -10 * j
        if i % 2 == 0: c.dust(me.x - 6 * s, me.y, 5, -s)
        yield
        hold -= 1
        if hold == 0: c.stop = 2
        if got and len(got) == len(fs) and (me.x - L.x) * s > -40: break
    me.smear = ''; L.go(); yield from me.play(Key(S['heel'].but(lean=-.5), 2, 2, how='line', smear='F')); spill(c, got[-1], s, 'knee', 3)
    for j, f in enumerate(got): f.lift = 2; c.go(contact(c, f, s * (4.2 + j * .5), 2.4 + j * .8, -10 - 4 * j, 4 if j == 0 else 0, jolt=5, then=flown(c, f, 7 + j * 2, -1 - j * .3)))
    yield from me.play(Key(S['heel'], 5, 3))
def rush(me, foes, l, cx=90, cy=64, rx=44, ry=21, n=30, marks=None):      # the ring: once round them, faster and faster, one left at every mark, home again
    c = me.c; me.calm = False; me.solid = False; marks = marks or {1: (.27, .52), 2: (.18, .42, .70), 3: (.157, .342, .63, .81)}[l]; todo = list(marks); names = ['heel', 'jab', 'fly', 'elbowed', 'jab'] if l > 1 else ['run', 'cock']; got = 0; out = []
    W = Wake(c, l, me.x, me.y, 0, 3)
    for i in range(n):
        q = (i + 1) / n; q = q * q * (2.2 - 1.2 * q); a = math.pi + q * math.tau; x0 = me.x; me.x, me.y = cx + rx * math.cos(a), cy + ry * math.sin(a); me.dir = 'right' if me.x > x0 else 'left'; me.smear = 'X'; me.p = S['run'].but(i=i, feet=((11 * math.cos(i * .9), -4 - 2 * math.sin(i * .9)), (-12 * math.cos(i * .9), -4 + 2 * math.sin(i * .9)))); W.to(me.x, me.y, 0, me.trace())
        for f in foes: f.dir = 'right' if me.x > f.x else 'left'
        if todo and q >= todo[0]: todo.pop(0); L = me.leave(names[len(out) % 5]); L.dir = 'right' if L.x < cx else 'left'; L.at = math.atan2(L.y - cy, L.x - cx); out.append(L); got += 1; c.dust(me.x, me.y, 5, -1 if me.f > 0 else 1); keys.stage(round(got * l / len(marks)))
        if i % 3 == 0: c.dust(me.x, me.y, 3, -me.f)
        yield
    me.smear = ''; me.dir = 'right'; me.solid = True; yield from me.play(Key(S['skid'], 2), Key(me.rest, 3, how='both')); return out
def lunge(L, x, y, n=3, back=3):                     # a left one finishes: it leans back a hair, is there, stays in its blow
    x0, y0 = L.x, L.y; s = 1 if x > x0 else -1
    for i in range(back): L.x = x0 - s * (i + 1); yield
    x1 = L.x; L.hot = n + 12
    for i in range(n): t = EASE['into']((i + 1) / n); L.x, L.y = lerp(x1, x, t), lerp(y0, y, t); L.c.dust(L.x, L.y, 2, -s); yield
def ringbell(c, me):                                 # he stamps: the one time he lets it ring
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k < 13: sc.put(Cell({(x + round(math.sin(k * 1.2) * 2), y): v for (x, y), v in bell(k).items()}, True), me.x - 13 * me.f, me.y + 1, lift=2, shadow=False, z=5)
    c.each.append(d); c.floor(Cell(press(me.level, me.f)), me.x, me.y); c.dust(me.x + 6, me.y, 7, 1); c.dust(me.x - 6, me.y, 7, -1); c.jolt = 2
def a_heavy(l):
    c, me = new(l, 46, 66); a = Crab(c, 98, 66, lambda: (73, 66))
    def stamp(): yield from me.play(Key(S['stamp0'], 5, how='both'), Key(S['stamp1'], 2, how='into')); rings(c, me)
    def go():
        yield from me.stand(10); keys.tap('light'); keys.say('light leaves one of him standing'); yield from blow(me, 'cock', 'jab', a, 'tap', vx=1.2, hold=2, stun=12)
        L = yield from me.slip(118, 64, face='left', leave='jab')
        if l == 1:
            c.go(lure(c, a, L)); yield from me.walk(98, 66, speed=1.1); yield from until(lambda: a.fooled); keys.tap('heavy'); keys.say('heavy: his bell rings, both finish the blow'); yield from stamp(); yield from blow(me, 'coil', 'heel', a, 'cross', n=(3, 1), limb='F', by=L, keep='drive', dist=13, vx=.2, up=5.2, spin=13, jolt=4, hold=8, then=flown(c, a, 11, 0, 1)); L.go(); yield from me.settle(5)
        if l == 2:
            yield from until(lambda: a.stunned <= 0); keys.tap('light'); keys.say('one more, in the air'); yield from me.play(Key(S['coil'], 2), Key(S['leap'], 4, -4, lift=20)); me.pose_name = 'fly'; yield from blow(me, 'leap', 'fly', a, 'fly', n=(1, 1), wmove=0, vx=0, limb='N', lift=9, hold=1, stun=60); me.leave('fly', lift=24).x = a.x + 28
            yield from me.slip(130, 70, face='left', n=3); keys.tap('heavy'); keys.say('heavy: his bell rings, all finish at once'); yield from stamp(); A = me.lefts[-1]; c.go(lunge(A, a.x + 3, a.y - 1, 3, 3)); c.go(drop_to(A, 15, 4)); yield from blow(me, 'cock', 'drive', a, 'down', n=(4, 1), limb='N', by=L, keep='heel', dist=12, vx=0, jolt=5, hold=8, stun=60, then=flat(c, a)); c.floor(Cell(crack(2, 3, 20)), a.x, a.y + 2); [q.go() for q in me.lefts]; yield from me.settle(5)
        if l == 3:
            keys.tap('light'); a.stunned = 90; yield from blow(me, 'coil', 'heel', a, 'tap', n=(3, 1), vx=0, limb='F', hold=1, stun=90); keys.tap('light'); L2 = me.leave('heel'); yield from me.play(Key(S['leap'], 5, me.x - a.x - 1, lift=21, smear='X'), Key(S['drop'], 2, how='into', lift=17, smear='F')); a.sq = .8; c.go(contact(c, a, 0, 0, 0, 2, stun=90)); spill(c, a, 1, 'down', 3, .7); yield from me.play(Key(S['drop'], 2)); a.sq = 1; L3 = me.leave('drop', lift=19); yield from me.slip(141, 72, face='left')
            keys.tap('heavy'); keys.say('heavy: his bell rings, they go through it'); yield from stamp(); c.go(through(c, a, (L3, L, L2))); yield from me.play(Key(S['stamp1'].but(lean=.16), 12)); yield from me.settle(4); yield from me.stand(5)
        me.lefts = []; yield from ring()
    def ring():
        yield from home(me, 24, 66); keys.press('heavy', l); keys.say('held: he runs a ring of them')
        W = ((172, 62, 84, 61), (180, 70, 99, 67), (92, 114, 86, 70), (104, 0, 103, 58)) if l == 3 else ((172, 62, 80, 60), (180, 72, 93, 69), (178, 54, 106, 61))[:1 if l == 1 else 3]; fs = [Crab(c, x0, y0, lambda x=x, y=y: (x, y), speed=2.8) for x0, y0, x, y in W]
        yield from me.play(Key(S['cock'], 9, -2, how='both')); me.x = 24; lefts = yield from rush(me, fs, l, cx=90, cy=68, rx=66, ry=19, marks={1: (.13, .58), 2: (.13, .27, .52), 3: (.13, .29, .5)}[l]); keys.let('heavy'); keys.say(('let go: one kicks it to the other', 'let go: the rags bind them, he strikes', 'let go: the ring closes, and swallows them')[l - 1]); yield from me.play(Key(S['stamp0'], 5, how='both'), Key(S['stamp1'], 2, how='into')); rings(c, me, lefts)
        for f in fs: f.way = None; f.z = 0
        yield from pause(5)
        if l == 1:
            f, (A, B) = fs[0], lefts; c.go(kicks(c, A, f, 'kick', 'fly', vx=2.6, up=2.2, spin=-10, stun=60)); yield from until(lambda: f.vx > 1, 20); yield from until(lambda: f.lift <= 0, 20); f.vx = 0; yield from kicks(c, B, f, 'heel', 'up', n=3, vx=-2.1, up=3.9, spin=13, stun=60, jolt=5, then=loose(c, f, 10, -1.5, 1.2)); yield from pause(9)
        if l == 2:
            c.go(bind(c, (lefts[0], lefts[2]), fs, 92, 65)); yield from pause(13); m = fs[1]; w = fs[0]; c.go(when(w, sent(c, m, 1, 'tap', vx=3.2, up=4.4, spin=11, stun=60, then=flown(c, m, 10, .8)), sent(c, fs[2], 1, 'heel', vx=4.4, up=2.4, spin=-13, stun=60, then=flown(c, fs[2], 8, 1.4))))
            yield from blow(me, 'run', 'drive', w, 'knee', n=(3, 4), wmove=6, limb='N', vx=1.8, up=5.4, spin=-9, jolt=5, stun=60, hold=9, then=flown(c, w, 12, .3)); c.floor(Cell(crack(3, 5, 26)), 92, 68)
        if l == 3: c.go(swallow(c, fs, 90, 65, lefts)); yield from pause(16)
        yield from me.settle(5)
        if l == 3: yield from me.stand(2)
        [q.go() for q in lefts]; yield from (home(me) if me.x > 60 else me.walk(46, 66, speed=1.5, face='right', mark=False)); print(f'a_heavy_{l} done at', len(c.sc.frames)); yield from me.stand(30)
    keys.say('Left Standing'); return c.film(go(), n=290 if SEE else (228, 228, 210)[l - 1])
def drop_to(A, up, n=2):
    yield from pause(2); l0 = A.lift
    for i in range(n): A.lift = lerp(l0, up, (i + 1) / n); yield
def flat(c, f): f.sq = .55; yield; f.sq = .45; yield from pause(3); yield from breakup(c, f, 0, 1.2)
def through(c, a, Ls):                               # one after the other, straight through it to the other side; each lifts it a little more
    for i, L in enumerate(Ls):
        L.hot = 30; x0, y0 = L.x, L.y; s = 1 if a.x > x0 else -1; x1, y1 = 2 * a.x - x0, min(2 * a.y - y0, a.y - 2); L.pose = 'drive'; L.dir = 'right' if s > 0 else 'left'
        air = L.lift; hx, hy = (a.x + 1, a.y) if air else (a.x - s * 20, a.y); hl = 17 if air else 0
        if air: x1, y1, L.pose = x0, y0, 'drop'
        for k in range(2): L.x -= 0 if air else s; L.lift += 1 if air else 0; yield
        for k in range(2): t = (.35, .68)[k]; L.x, L.y, L.lift = lerp(x0, hx, t), lerp(y0, hy, t), lerp(air, hl, t); yield
        L.lift = hl; L.x, L.y = hx, hy - 1; c.go(contact(c, a, 0, 0, 0, 2 if i < 2 else 4, jolt=2 + i)); spill(c, a, s, ('down', 'tap', 'last')[i], 3, .8 + .1 * i); yield; yield
        if i == 2: c.go(contact(c, a, s * .6, 3.4, 14, 0, then=flown(c, a, 8, .4 * s, 1.5)))
        a.lift = 4 + 4 * i; a.vu = 0; a.grip = True if i < 2 else None
        for k in range(3): t = (k + 1) / 3; L.x, L.y, L.lift = lerp(hx, x1, t), lerp(hy, y1, t), hl * (1 - t); yield
        L.go(); yield from pause(3)
@functools.lru_cache(maxsize=40)
def inkcrown_(size, open_):                          # the grass gives up ink: black tongues, only their torn edges red, no two alike
    q = burst_('crown', 3, 0, size, False, open_, None); out = {}
    for x, y in q:
        rim = sum((x + a, y + b) not in q for a, b in N4); n = soft(x * .7 + 30, y * .45 + 60, 8); out[x, y] = 'r' if rim and n > .56 else 'w' if (rim and n > .4) or ((x - 1, y) not in q and n > .3) else 'k'
    return out
def inkcrown(c, x, y):
    t0 = c.t; steps = [(q, 0) for q in (.35, .6, .85, 1, 1.04, 1.02, 1, .97)] + [(1, o) for o in (.2, .5, .8)]
    def d(sc, t):
        k = t - t0
        if 0 <= k < len(steps): sc.put(Cell(inkcrown_(round(1.35 * steps[k][0], 2), steps[k][1]), True), x, y + 3, lift=3, shadow=False, z=5)
    c.each.append(d)
def swallow(c, fs, x, y, lefts):                     # 3: the ink of the ring runs together under them, stands up round them, and takes them down
    t0 = c.t; [c.go(contact(c, f, 0, 0, 0, 3 if i == 0 else 0, jolt=4, stun=90)) for i, f in enumerate(fs)]; f = None
    def d(sc, t):
        k = t - t0
        if k > 34: return
        r = 26 * min(1, k / 6) if k < 24 else 26 * (1 - (k - 24) / 10); px = {(a, b): 'k' if math.hypot(a, b * 2.3) < r * (.82 + .3 * soft(a * .7, b * 1.2 + k * .2, 3)) else None for a in range(-32, 33) for b in range(-14, 15)}; sc.flat(Cell({q: v for q, v in px.items() if v}, True), x, y + 2)
        for q in lefts:
            if k < 24 and not q.dead: n = 26; sc.flat(Cell({(round(lerp(q.x, x, i / n) - x + math.sin(i * .6 + t * .3)) + e, round(lerp(q.y, y, i / n) - y + math.cos(i * .8) * .8)): 'k' for i in range(n + 1) for e in (0, 1)}, True), x, y + 1)
    c.each.append(d); yield from pause(5); inkcrown(c, x, y + 4); c.jolt = 5; yield from pause(2)
    for f in fs: f.grip = True
    base = {f: f.cell() for f in fs}
    for i in range(12):
        for f in fs: f.sunk = 22 * EASE['into']((i + 1) / 12); f.x += (x - f.x) * .05; f.stunned = 50
        yield
    for f in fs: f.hidden = True
    c.burst('steel', x, y, 4, 12, 2.6, lift=3, shape='shard', rest=8, streak=0, life=24); c.burst('feather', x, y, 6, 12, 2.2, lift=2, shape='shard', life=22); c.thud(x, y, .8)
def a_big(l):
    c, me = new(l, 46, 66); b = Crab(c, 116, 66, lambda: (82, 66), big=True, speed=1.9); b.high = 14
    def turn(L, side): b.fooled = False; yield from until(lambda: b.stunned <= 0); b.dir = 'right' if side < 0 else 'left'; b.way = lambda: (L.x + side * 35, L.y); yield from until(lambda: abs(b.x - L.x - side * 35) < 3); yield from gore(c, b, L, run=10); b.fooled = True
    def go():
        yield from me.stand(12); yield from until(lambda: abs(b.x - 82) < 4); b.way = None; keys.tap('light'); keys.say('a big one does not budge'); yield from blow(me, 'cock', S['jab'].but(far=(20, -7)), b, 'tap', vx=.6, hold=3, stun=8); me.pose_name = 'jab'
        L = yield from me.slip(132, 62, face='left', leave='jab'); c.go(turn(L, 1)); keys.say('but it strikes the one he left'); yield from me.walk(L.x + 25 + 32, 66, speed=1.1, face='left'); yield from until(lambda: b.fooled)
        keys.tap('light'); keys.say('its back is open: twice'); yield from blow(me, 'coil', 'heel', b, 'heel', vx=1.5, limb='F', second=True, dist=32, hold=6, stun=8, then=gone(L))
        M = yield from me.slip(56, 43, face='right', leave='heel'); b.lean = 0; c.go(turn(M, -1)); keys.say('it turns round, and is wrong again'); b.speed = 2.6; yield from me.play(Key(S['stand'], 3, how='both')); L.go(); me.lefts = [M]; yield from me.walk(b.x - 34, 58, speed=1, face='right'); yield from until(lambda: b.fooled)
        keys.tap('light'); yield from me.play(Key(S['coil'], 2), Key(S['leap'], 4, 0, lift=17)); me.y = 66; me.pose_name = 'fly'; yield from blow(me, 'leap', S['fly'].but(feet=((20, -11), (-5, -10))), b, 'fly', n=(1, 1), wmove=0, vx=.8, limb='N', lift=13, second=True, dist=30, hold=5, stun=60); A = me.leave('fly', lift=24); A.x -= 6
        yield from me.slip(me.x - 22, 69, face='right', n=3); keys.tap('heavy'); keys.say('heavy: all of them, from every side'); b.lean = 0; yield from me.play(Key(S['stamp0'], 6, how='both'), Key(S['stamp1'], 2, how='into')); rings(c, me)
        yield from pause(4); c.go(lunge(A, b.x - 3, b.y - 1, 3, 3)); c.go(drop_to(A, 22, 4)); me.y = 67; yield from blow(me, 'coil', 'drive', b, 'last', n=(4, 2), limb='N', by=M, keep='heel', dist=10, vx=0, jolt=6, hold=9, stun=60, then=fallapart(c, b, 1, 9)); c.go(soon(c)); c.floor(Cell(crack(3, 3, 24)), b.x, b.y + 2); A.go(); yield from me.settle(5); [q.go() for q in me.lefts]; keys.say('it never hit him once'); yield from me.walk(46, 66, speed=1.2, face='right'); print('a_big done at', len(c.sc.frames)); yield from me.stand(70)
    keys.say('Left Standing: against a big one'); return c.film(go(), n=290 if SEE else 210)
def cuts(c, b, out):                                 # what the shadows cut stays on it, one over the other
    def d(sc, t):
        for t0, ang in out:
            k = t - t0; px = {}; hot = k < 3 or (b.flash > -3 and len(out) == 2 and b.torn); L = 10 if hot else 8; lens(px, (-math.cos(math.radians(ang)) * L, -math.sin(math.radians(ang)) * L), ang, 0, 2 * L * min(1, (k + 1) / 3), 3 if hot else 2.2, 'krw' if hot else 'kkw'); sc.put(Cell(ink(px), True), b.x, b.y + 2, lift=17, shadow=False, z=4) if not b.hidden else None
    c.each.append(d)
def pierce(c, b, L, ang, last=False):                # one shadow, straight through it, and it stands on the other side
    x0, y0 = L.x, L.y; s = 1 if b.x > x0 else -1; L.pose = 'drive'; L.dir = 'right' if s > 0 else 'left'; L.hot = 20; x1, y1 = b.x + s * min(24, abs(b.x - x0)), min(2 * b.y - y0, b.y - 2)
    L.x -= 2 * s; yield; L.x -= s; yield
    L.x, L.y = lerp(x0, b.x - 24 * s, .6), lerp(y0, b.y, .6); yield
    L.x, L.y = b.x - 22 * s, b.y - 1; b.stunned = 90; c.go(contact(c, b, 0, 0, 0, 2 if not last else 4, jolt=3, stun=90, push=0)); yield; spill(c, b, s, ('tap', 'bowl', 'fly', 'last')[len(c.sc.frames) % 3 if not last else 3], 3); yield
    for k in range(3): t = (k + 1) / 3; L.x, L.y = lerp(b.x - 22 * s, x1, t), lerp(b.y, y1, t); yield
    yield from pause(0 if last else 2); L.go(); home_(c, c.me, [L])
def home_(c, me, Ls):                                # the shadows lie down and run back to his feet over the grass
    P = [(q.x, q.y) for q in Ls]; t0 = c.t
    def d(sc, t):
        k = (t - t0) / 12
        if k > 1: return
        for j, (x, y) in enumerate(P):
            e = EASE['both'](min(1, k * 1.25)); f = EASE['both'](max(0, k * 1.25 - .25)); n = 40; sc.flat(Cell({(round(lerp(x, me.x, f + (e - f) * i / n) - me.x + math.sin(i * .5 + j) * 1.5) + a, round(lerp(y, me.y, f + (e - f) * i / n) - me.y) + q): 'k' for i in range(n + 1) for a in (0, 1) for q in (0, 1) if i > 5 or q}, True), me.x, me.y)
    c.each.append(d)
def a_fight(l):
    c, me = new(l, 50, 66); a = Crab(c, 114, 66, lambda: (77, 66), speed=2.6); e = Crab(c, 4, 68, None, speed=2.2, dir='right'); b = Crab(c, 184, 62, None, big=True, speed=1.7); b.high = 14
    def go():
        yield from me.stand(9); keys.tap('light'); keys.say('one of him stays'); yield from blow(me, 'cock', 'jab', a, 'tap', n=(3, 1), vx=1.2, hold=2, stun=6)
        L = yield from me.slip(102, 63, face='left', leave='jab', land=2); c.go(lure(c, a, L)); e.fooled = False; e.way = lambda: (L.x - 21, 68); yield from until(lambda: a.fooled); c.go(e.bite(L)); grip(c, L, a, 14); keys.tap('light'); keys.say('it holds on, he comes from behind')
        yield from blow(me, 'cock', 'up', a, 'up', n=(4, 1), vx=.35, up=4.7, spin=5, limb='N', second=True, dist=3, rise=22, hold=6); grip(c, L, e, 60); keys.tap('light'); yield from me.play(Key(S['coil'], 2), Key(S['leap'], 4, -2, lift=17)); me.pose_name = 'fly'; c.go(hang(a, me.x - 31, 25, 3)); yield from blow(me, 'leap', 'fly', a, 'fly', n=(2, 1), wmove=0, vx=4.6, up=.6, spin=16, limb='N', lift=20, hold=2, then=flown(c, a, 5, -1)); A = me.leave('fly'); b.way = lambda: (128, 64)
        keys.tap('heavy'); keys.say('his bell: they finish it'); yield from me.play(Key(S['stamp0'], 4, 8, lift=0, how='into'), Key(S['stamp1'], 2)); rings(c, me); c.go(lunge(A, e.x + 5, e.y - 1, 3, 3)); c.go(drop_to(A, 14, 4)); b.way = lambda: (me.x + 27, 64); b.speed = 2.4; yield from me.play(Key(S['stamp1'].but(lean=.16), 3)); e.gripped = False
        L.pose = 'heel'; yield from give(c, e, -1); c.go(passes(c, e, L, -1, 22, 'cross', vx=-1.2, up=5, spin=-12, jolt=4, then=flown(c, e, 9, -1.2, 1))); A.go(); yield from me.settle(4); yield from until(lambda: abs(b.x - me.x) < 32, 24); [q.go() for q in me.lefts]; me.lefts = []
        keys.say('once he stands a breath too long'); b.way = None; b.dir = 'left'
        for i in range(5): b.lean = -.16 * (i + 1) / 5; me.p = S['stand'].but(lean=.03 - i * .01, i=i // 3); yield
        for i in range(2): b.lean = lerp(-.16, .4, (i + 1) / 2); b.x -= 1; yield
        me.calm = False; me.p = S['skid'].but(lean=-.3, view='right'); me.flash = 1; yield; c.stop = 3; me.flash = 0; yield
        x0 = me.x
        for i in range(9): me.x = x0 + (50 - x0) * EASE['out']((i + 1) / 9); c.dust(me.x + 8, me.y, 4, 1); me.smear = 'X'; yield
        me.smear = ''; c.go(b.upright(4, 8)); yield from ring()
    def ring():
        yield from me.play(Key(S['stand'].but(sink=-9, lean=.1), 2, how='both')); keys.press('heavy', l); keys.say('held: the ring'); cx, cy = 104, 64; b.way = lambda: (104, 62); b.speed = 1.4; rx = cx - me.x; fs = [Crab(c, 98, 116, lambda: (117, 71), speed=2.6), Crab(c, 178, 56, lambda: (126, 57), speed=2.8)]
        Ls = yield from rush(me, [f for f in fs], l, cx=cx, cy=66, rx=rx, ry=20, n=20, marks=(.13, .5)); b.way = None; keys.let('heavy'); me.dir = 'left'; keys.say('he does not even look'); yield from me.play(Key(S['stamp0'], 4, 14, how='both'), Key(S['stamp1'], 2, how='into')); rings(c, me); me.p = S['stand']; me.calm = True
        for f in fs: f.way = None
        out = []; b.torn = False; cuts(c, b, out); 
        for j, (q, an) in enumerate(((Ls[0], 38), (Ls[1], 140))):
            c.go(pierce(c, b, q, an, j == 1)); yield from pause(4); out.append((c.t, an))
            f = fs[j]; c.go(contact(c, f, 4 + j, 2.6, 12, 0, then=flown(c, f, 7, 1.4))); spill(c, f, 1, 'tap', 3)
            yield from pause((8, 2)[j])      # the banger is seen, cut once, before the next
        yield from pause(3); b.torn = True; b.stunned = 90; c.go(contact(c, b, 0, 0, 0, 5, jolt=6, stun=60, push=0, then=fallapart(c, b, 1, 5))); c.go(soon(c)); c.floor(Cell(crack(3, 3, 26)), b.x, b.y + 2); me.lefts = []; keys.say('and his shadow is his own again'); yield from me.stand(4); me.dir = 'right'; yield from me.walk(50, 66, speed=2, face='right', mark=False); print('a_fight done at', len(c.sc.frames)); yield from me.stand(70)
    keys.say('Left Standing: the whole of it'); return c.film(go(), n=300 if SEE else 230)
