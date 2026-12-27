"""frost_levels: levels 1 and 3 of the light and the heavy of the three sets; each level is a deed of its own (level 2: frost_moves.py)"""
from frost_moves import *

def fast(f, x, y=None, v=1.): f.way = lambda: (x, f.y if y is None else y); f.speed = v
def regrow(q, to, n=16):
    a = q.full
    for i in range(n): q.full = lerp(a, to, ease01((i + 1) / n)); yield
def turned(me, way, n=7):
    """round to the other side in the easing of a blow"""
    strip.stick(1 if way == 'right' else -1); me.dir = way; yield from key(me, me.rest, n, 0, 0, 'both'); strip.stick()
def ends(me, x, d='right'):
    me.ant.mute = True
    strip.stick(1 if x > me.x else -1); yield from me.go(x - me.x, turn=False, speed=2. if abs(x - me.x) > 60 else 1.6 if abs(x - me.x) > 30 else 1.); me.dir != d and (yield from me.turn(d)); strip.stick(); me.x = x; me.calm = True

# ---- a
def a_light1(L):
    c, me, q = start(L, 'a', 74); q.full = .5; A = Cold(c, 116, 85)
    def g():
        strip.say('two twigs of frost'); yield from enter(c, A); walkers(A, me=me, stop=22)
        yield from blow(me, CHOP, lambda: (hits(me, reach(me, 48), 1., cold=1), grow(me, .68)), say='whom he touches goes cold, a twig grows'); yield from wait(6)
        yield from blow(me, SHOVE, lambda: (hits(me, reach(me, 56), 1.4, cold=1), grow(me, .84)), say='colder: he can hardly walk'); yield from home(me, 7); yield from wait(5)
        yield from blow(me, CHOP, lambda: (hits(me, reach(me, 62), .5, cold=3), grow(me, 1.), stiff(A)), 7, 4, 2, 'the third touch: stiff in ice'); yield from home(me, 8); yield from wait(7); strip.say('and the ice does not hold'); yield from wait(4); breaks(c, A)
        yield from wait(14); yield from regrow(q, .5, 12)
    return scene(c, g(), 150)
def plough(me, n, v, got, gap=13, off=56, low=44):
    """head down he walks on: who is before the antlers is walked along"""
    c = me.c
    for i in range(n):
        yield from key(me, {**SHOVE[1][0], **STRIDE[i // 3 % 4]}, 1, v, low, 'line')
        for f in reach(me, off):
            if f not in got: got.append(f); hits(me, [f], .1, 0, 8, .8, cold=1); f.front = 6
        for j, f in enumerate(got): f.stunned = 8; f.dir = 'left' if me.f > 0 else 'right'; f.x += (me.x + (off - 4 + gap * j) * me.f - f.x) * .6 if (f.x - me.x) * me.f < off - 4 + gap * j else 0; f.held_ = i % 4 > 1
        i % 4 or spray(c, me.x + 36 * me.f, me.y + 1, -me.f, .9)
        if i % 7 == 3: rime(c, me.x + 18 * me.f, me.y + 1, 17, 6, 60, i, way=me.f, thick=1.2)
def a_light3(L):
    c, me, q = start(L, 'a', 54, 92); q.full = .45; A, B, C, D = Cold(c, 104, 89), Cold(c, 122, 95), Cold(c, 8, 91), Cold(c, 148, 90, big=True)
    def g():
        strip.say('few boughs on it'); yield from enter(c, A, B, C, D); A.way = B.way = D.way = None; walkers(C, me=me, stop=24)
        yield from blow(me, CHOP, lambda: (hits(me, reach(me, 60), .5, cold=1), grow(me, .62)), say='every one he touches is a bough more'); yield from turned(me, 'left')
        def up(): hits(me, reach(me, 56), .8, 4, 40, 1.3, cold=3); grow(me, .8); c.go(lands(c, C))
        yield from blow(me, SCOOP, up, 7, 3, 2); yield from turned(me, 'right'); got = []
        strip.press('light', 3); strip.say('light held: head down, he walks them along'); yield from key(me, SHOVE[0][0], 7, -5, 34); strip.stick(1)
        for i in range(3): strip.stage(i + 1); grow(me, .87 + .065 * i); yield from plough(me, 11, 1.6, got)
        strip.let('light'); strip.stick(); strip.say('let go: up, all of them, stiff'); [(stiff(f), setattr(f, 'front', 0)) for f in got]; yield from key(me, SCOOP[0][0], 3, 0, 40)
        me.smear_on(); yield from key(me, SCOOP[1][0], 2, 6, 34, 'line'); c.stop = 3; c.flash = 1
        for j, f in enumerate(got):
            f.held_ = False; HITS.append((len(c.sc.frames), 'big' if f.big else 'small', c.foes.index(f))); cut(c, f.x, f.y, 9, 1, 1.4)
            if f.big: f.vx = 2.2; f.held_ = True
            else: f.hit(.5 + 1.1 * j, 0, 5.4 - .5 * j, 40, scrap=False); c.go(lands(c, f))
        yield; yield from key(me, SCOOP[2][0], 3, 0, SCOOP[2][1]); me.smear_off(); yield from wait(20)
        for f in got: f.big and thaws(f)
        yield from home(me, 8); strip.say('the more of them, the bigger he is'); D.held_ = False; c.go(regrow(q, .45, 34)); yield from ends(me, 54)
    return scene(c, g(), 199)
def thaws(f, n=22):
    a = f.skin; f.held_ = False; f.stunned = 8; f.speed = 3.; f.front = 0; f.way = lambda: (270 if f.x > f.c.me.x else -70, f.y)
    def g():
        for i in range(n): f.skin = a * (1 - (i + 1) / n); yield
    f.c.go(g())
def a_heavy1(L):
    c, me, q = start(L, 'a', 70, 87); A = Cold(c, 108, 86)
    def g():
        yield from enter(c, A); A.way = None; strip.tap('heavy'); strip.say('heavy: one side goes into the ground')
        yield from key(me, REAR, 9, -4, -34); yield from key(me, REAR, 2, 0, -36, 'line'); me.smear_on(); yield from key(me, SLAM, 2, 8, 34, 'line'); me.smear_off(); x = A.x - 1
        c.thud(x, me.y, .6); thicket(c, x, me.y + 1, L, 1, 46); c.stop = 2; hits(me, [A], .1, 0, 6, 1.); stiff(A); A.front = 1; yield; yield from wait(3)
        q.half = True; strip.say('it stays there and holds him'); yield from key(me, TORN, 6, -6, -14); yield from home(me, 8); yield from wait(12)
        yield from blow(me, CHOP, lambda: breaks(c, A), 7, 5, 2, 'the other side breaks him'); yield from home(me, 8); strip.say('it grows again'); q.half = False; q.full = .4; yield from regrow(q, 1., 20)
    return scene(c, g(), 133)
def a_heavy3(L):
    c, me, q = start(L, 'a', 54, 93); A, B, D, C, E = Cold(c, 96, 89), Cold(c, 114, 98), Cold(c, 140, 92, big=True), Cold(c, -60, 93), Cold(c, 163, 95)
    def g():
        yield from enter(c, A, B, D, E); A.way = B.way = D.way = E.way = None; strip.press('heavy', 3); strip.say('heavy held: both sides, higher by the stage')
        for i in range(3): strip.stage(i + 1); yield from key(me, dict(REAR, chest=(-4 - i, -5 - 3 * i), head=(-5 - i, -6 - 3 * i), fn=(3, 7 + 3 * i), ff=(2, 3 + 3 * i), wing=.4 + .25 * i), 8, -1, -18 - 4 * i)
        strip.let('heavy'); me.smear_on(); yield from key(me, SLAM, 2, 12, 34, 'line'); me.smear_off(); c.flash = 1; c.stop = 3; q.bare = True; strip.say('a wood of ice runs out ahead'); X = [me.x + 40, me.x + 84]
        def wood():
            for i, x in enumerate(X):
                c.thud(x, me.y, .9 - .2 * i); thicket(c, x, me.y + 1 - 2 * i, L, 1, 68 - 6 * i, 2 + i); F = [f for f in near(c, x + 6, me.y, 27, 13) if not f.held_ and f is not C]; hits(me, F, .1, 0, 6, 1.2); [(stiff(f), setattr(f, 'front', 3)) for f in F]; yield from wait(6)
        c.go(wood()); yield; yield from wait(5); yield from key(me, TORN, 6, -10, -8); fast(C, 12, v=3.); yield from home(me, 6); strip.say('now he is bare: only his skull is left')
        yield from turned(me, 'left', 6); yield from wait(3); yield from blow(me, SHOVE, lambda: hits(me, reach(me, 44), 2.2, 0, 26, .6), 6, 3, 1, None); C.way = None; yield from turned(me, 'right', 7)
        q.bare = False; q.full = .35; strip.say('till they have grown again'); yield from regrow(q, 1., 14); strip.tap('light')
        yield from key(me, SHOVE[0][0], 7, -6, 30); strip.say('and then through all of it'); me.smear_on(); got = []; yield from key(me, SHOVE[1][0], 2, 8, 40, 'line')
        for i in range(16):
            yield from key(me, {**SHOVE[1][0], **STRIDE[i // 2 % 4]}, 1, 5.4 if i < 13 else 2, 40, 'line')
            for f in reach(me, 46):
                if f in got: continue
                got.append(f); c.stop = 1 + f.big; f.big or breaks(c, f)
                if f.big: hits(me, [f], 7, 0, 12, 1.6); thaws(f)
        me.smear_off(); yield from home(me, 8); C.speed = 3; C.way = lambda: (-70, C.y); yield from ends(me, 54)
    return scene(c, g(), 195)

# ---- b
def b_light1(L):
    c, me, q = start(L, 'b', 60, 86); frozen(c); A = Cold(c, 104, 85)
    def g():
        yield from enter(c, A); A.way = None; yield from blow(me, SCOOP2, lambda: shovel(me, L, 1.25, 40), 7, 4, 2, 'light: ice under his feet, and a shove'); yield from home(me, 7); strip.say('on ice nobody stops'); yield from wait(16)
        fast(A, 102, v=3.4); yield from wait(24); yield from blow(me, SCOOP2, lambda: shovel(me, L, 1.25, 34), 7, 4, 2, 'again: this time he breaks'); yield from home(me, 8); yield from wait(12)
    return scene(c, g(), 171)
def ram(me, n, v, got, low=46, last=None):
    c = me.c; me.smear_on()
    for i in range(n):
        yield from key(me, {**GLIDE, 'head': (9, 8 - i % 2)}, 1, v * (1 if i < n - 4 else .55), low, 'line'); i % 2 or spray(c, me.x - 12 * me.f, me.y + 1, -me.f, 1.1); i % 3 or spray(c, me.x + 14 * me.f, me.y + 2, -me.f, .8)
        for f in reach(me, 52):
            if f not in got: got.append(f); f.grip = True; f.front = 6; f.flash = 2; HITS.append((len(c.sc.frames), 'big' if f.big else 'small', c.foes.index(f))); cut(c, f.x - 4 * me.f, f.y, 8, me.f, 1.4); c.stop = 1 + f.big
        for j, f in enumerate(got):
            f.stunned = 12; a = me.x + (56 + 12 * j) * me.f; f.x = a if (a - f.x) * me.f > 0 else f.x
    me.smear_off()
    for j, f in enumerate(got):
        f.grip = None; f.hit((8 if f.big else 2.2 + .8 * j) * me.f, 0, 4.4 + .4 * j, 40, scrap=False); f.lies = 1; f.big or c.go(lands_soft(c, f))
BRAKE = dict(hip=(-3, 2), chest=(-4, -1), head=(-3, -3), wing=.7, tail=.5, fn=(8, 0), ff=(9, 0))
def b_light3(L):
    c, me, q = start(L, 'b', 98, 86); frozen(c); A, B, C, D, E = Cold(c, 146, 84), Cold(c, 176, 88), Cold(c, 52, 87), Cold(c, 252, 86, big=True), Cold(c, -60, 85)
    def g():
        yield from enter(c, A, B, C); A.way = B.way = C.way = None; yield from blow(me, SCOOP2, lambda: shovel(me, L, .72, 112), 7, 4, 2, 'light: ice on the one side'); yield from turned(me, 'left')
        fast(D, 172, v=2.2); yield from blow(me, SCOOP2, lambda: shovel(me, L, .72, 104), 6, 4, 2, 'ice on the other'); fast(E, 26, v=2.4); yield from turned(me, 'right')
        strip.press('light', 3); strip.say('light held: his breath joins them'); yield from key(me, dict(hip=(-2, 1), chest=(-2, -3), head=(-3, -4), wing=.5, tail=-.2, jaw=1.), 7, -3, -14)
        breath(c, lambda: me.at('jaws'), 1, 20, 52, 1.1)
        for i in range(3): strip.stage(i + 1); i == 1 and lay(c, me.x + 4, me.y + 1, L, 1, .62, 66); yield from key(me, dict(hip=(0, 0), chest=(3, 4), head=(5, 6 + i), wing=.2, tail=.3, jaw=1.), 7, 0, 10)
        strip.let('light'); strip.say('one floor, and he goes all the length of it'); D.way = E.way = None; yield from turned(me, 'left', 4); yield from key(me, SHOVE[0][0], 7, -8, 30); yield from ram(me, 8, 5.4, [])
        yield from key(me, BRAKE, 4, 4, 0); yield from turned(me, 'right', 5); yield from key(me, SHOVE[0][0], 6, -4, 30); yield from ram(me, 15, 6., []); D.way = lambda: (270, D.y); D.speed = 3.
        yield from key(me, BRAKE, 5, 6, 0); yield from home(me, 7); yield from ends(me, 98)
    return scene(c, g(), 226)
def b_heavy1(L):
    c, me, q = start(L, 'b', 56, 87); frozen(c); A = Cold(c, 104, 86)
    def g():
        yield from enter(c, A); A.way = None; yield from blow(me, SCOOP2, lambda: (lay(c, me.x + 64, me.y, L, 1, 1.6, 44), spray(c, me.x + 34, me.y + 1, 1, 1.2), hits(me, reach(me, 46), .9, 0, 40, .7)), 7, 4, 1, 'light: first the floor'); yield from home(me, 7)
        strip.tap('heavy'); strip.say('heavy: he slides on it himself'); yield from key(me, SHOVE[0][0], 9, -8, 34); yield from ram(me, 12, 4.6, []); strip.say('off the ice he stops. the other does not')
        yield from key(me, BRAKE, 5, 5, 0); yield from home(me, 8); yield from ends(me, 56)
    return scene(c, g(), 144)
def b_heavy3(L):
    c, me, q = start(L, 'b', 44, 88); frozen(c); A, B, D, C, E = Cold(c, 92, 86), Cold(c, 118, 92), Cold(c, 146, 86, big=True), Cold(c, -90, 87), Cold(c, -112, 91)
    def g():
        yield from enter(c, A, B, D); A.way = B.way = D.way = None
        yield from blow(me, SCOOP2, lambda: (lay(c, me.x + 58, me.y, L, 1, 1.2, 96), spray(c, me.x + 34, me.y + 1, 1, 1.4), hits(me, reach(me, 48), .8, 0, 30)), 7, 5, 2, 'light: the floor'); yield from home(me, 6)
        fast(C, 88, v=2.6); fast(E, 68, v=2.6); strip.press('heavy', 3); strip.say('heavy held: he digs in, further back')
        for i in range(3): strip.stage(i + 1); yield from key(me, dict(SHOVE[0][0], hip=(-6 - i, 4 + i), chest=(-8 - i, 5 + i), head=(-8 - i, 8 + i), tail=-.4 - .2 * i, wing=.3 - .3 * i), 7, -4, 32 + 3 * i); spray(c, me.x - 14, me.y + 1, -1, .5 + .25 * i)
        strip.let('heavy'); strip.say('the whole length, with all who stand on it'); yield from ram(me, 17, 6.2, []); D.way = lambda: (270, D.y); D.speed = 3.; c.flash = 1
        yield from key(me, BRAKE, 5, 5, 0); strip.tap('heavy'); strip.say('and back, over the same ice'); yield from turned(me, 'left', 5); C.way = E.way = None; yield from key(me, dict(SHOVE[0][0], hip=(-8, 6), chest=(-9, 7)), 7, -5, 36)
        yield from ram(me, 14, 5.4, []); yield from key(me, BRAKE, 5, 4, 0); yield from home(me, 7); yield from ends(me, 44)
    return scene(c, g(), 198)

# ---- c
def c_light1(L):
    c, me, q = start(L, 'c', 64, 86); A = Cold(c, 112, 85)
    def g():
        yield from enter(c, A); walkers(A, me=me, stop=36); yield from blow(me, STAB, lambda: (sticks(me, L, reach(me, 66), .1, 1.2), stuck(A, L), c.go(alone_(c, L, A))), 6, 4, 2, 'light: a stab. one lance stays in him'); yield from home(me, 7)
        strip.say('ice grows out of it, he goes slower'); strip.stick(-1); yield from me.go(-12, turn=False); strip.stick()
        while A.bloom and A.bloom.grow < .82: yield
        strip.say('one was enough')
        while not A.hidden: yield
        yield from wait(16); yield from regrow(q, 1., 8); yield from ends(me, 64)
    return scene(c, g(), 184)
def flowers(c, L, F, gap=9):
    """overgrown they stand; one after the other they break of it"""
    for f in F: f.way = None; f.held_ = True; f.bloom and setattr(f.bloom, 'grow', max(f.bloom.grow, .98))
    yield from wait(5)
    for f in F: f.bloom.ring = 1; yield from wait(gap - 2); bursts(c, L, f, not f.big); c.stop = 1 + f.big; yield from wait(2)
def c_light3(L):
    c, me, q = start(L, 'c', 46, 87); A, B, D = Cold(c, 108, 82), Cold(c, 136, 95), Cold(c, 166, 85, big=True)
    def g():
        yield from enter(c, A, B, D); fast(A, 100, v=.4); fast(B, 126, v=.4); fast(D, 156, v=.4)
        yield from blow(me, STAB, lambda: sticks(me, L, reach(me, 70, dy=5), .1), 6, 3, 2, 'light: a lance in the one'); yield from home(me, 6); yield from blow(me, RAKE, lambda: sticks(me, L, reach(me, 120), .12, .6), 7, 4, 2, 'the next across all three'); yield from home(me, 6)
        strip.press('light', 3); strip.say('light held: he breathes on what sticks'); yield from key(me, dict(hip=(-3, 1), chest=(-4, -3), head=(-5, -5), wing=.5, tail=-.2, jaw=1.), 7, -4, -14); breath(c, lambda: me.at('jaws'), 1, 26, 78, 1.25); F = [f for f in (A, B, D) if f.bloom]
        for i in range(3):
            strip.stage(i + 1); k = key(me, dict(hip=(1, 0), chest=(3, 3), head=(5, 4 + i), wing=.2, tail=.3, jaw=1.), 9, 1, 8)
            for _ in k: [setattr(f.bloom, 'grow', min(1, f.bloom.grow + .03)) for f in F]; yield
        strip.let('light'); strip.say('it grows while one looks. they stand as flowers'); yield from home(me, 8); yield from flowers(c, L, sorted(F, key=lambda f: f.x)); yield from wait(3); thaws(D); yield from regrow(q, 1., 10); yield from ends(me, 46)
    return scene(c, g(), 195)
def shake(c, me, n, say):
    strip.tap('heavy'); strip.say(say); yield from key(me, dict(hip=(-2, 3), chest=(-3, -4), head=(-4, -7), wing=.7, tail=-.3, fn=(-4, 3), hf=(-4, 2)), 7, -8, -16); F = [f for f in c.foes if f.bloom and not f.hidden]
    for f in F: f.bloom.ring = 1
    for i in range(n): me.ant.ring = 5; s_ = 1 if i // 2 % 2 else -1; me.m['head'] = (-4 + 3.5 * s_, -7 + (i // 2 % 3)); me.m['mane'] = .5 * s_; me.ant.tilt = -16 + 9 * s_; yield
    me.ant.ring = 0; yield from key(me, dict(hip=(2, 0), chest=(4, 3), head=(6, 5), wing=.9, tail=.6, grin=1.), 2, 4, 10, 'line'); c.stop = 2; return F
def c_heavy1(L):
    c, me, q = start(L, 'c', 58, 86); A, B = Cold(c, 104, 85), Cold(c, 134, 90)
    def g():
        yield from enter(c, A, B); A.way = B.way = None; yield from blow(me, STAB, lambda: sticks(me, L, [A], .3, 1.), 6, 4, 2, 'light: a lance in the first'); yield from home(me, 7); yield from wait(18)
        F = yield from shake(c, me, 14, 'heavy: he shakes his head, they ring'); strip.say('the ice bursts out of him'); yield from row(c, L, F, lambda f: True, 1.); yield from home(me, 8); fast(B, 100, v=1.5); strip.say('who has none in him walks on'); yield from wait(16)
        B.way = None; yield from blow(me, STAB, lambda: hits(me, [B], 3.4, 0, 20, .8), 6, 3, 1); fast(B, 270, v=3.4); yield from home(me, 8); yield from regrow(q, 1., 8)
    return scene(c, g(), 181)
def mist(c, me, n):
    """what falls off the lances: long torn threads that go round him low and slow, more by the stage; let go it is blown out ahead. gives a dict: k how thick, go when it leaves"""
    s = dict(k=0., go=None); t0 = c.t; T = [(noise2(i, 1), noise2(i, 2), noise2(i, 3), i) for i in range(74)]
    def d(sc, t):
        u = 0 if s['go'] is None else (t - s['go']) / 16
        if u >= 1: return
        px, eye = {}, me.at('brow')
        for a, b, l, i in T:
            if i / 74 > s['k'] * (1 - .6 * u): continue
            y = -2 - round(34 * b ** 1.25) + round(6 * u * b * 4); wide = 40 - 9 * b; x = (a * 2 * wide + (t - t0) * (.35 + .5 * l)) % (2 * wide) - wide + 8 + 120 * u ** .8 * (.4 + .6 * l); m = round((10 + 17 * l) * (1 + u))
            for j in range(m):
                w = abs(j / m - .4) * 1.7; yy = y + round(1.6 * math.sin(j * .22 + i + t * .06))
                if soft(j + i * 7 + t // 2, i, 3) < .25 + .3 * w + .5 * u: continue
                px[round(x + j - m / 2), yy] = 'W' if w < .7 else 'y'
                if w < .45: px.setdefault((round(x + j - m / 2), yy + 1), 'y')
        sc.put(Cell(px, True), me.x, me.y, shadow=False, z=5)
        if s['k'] > .6 and not u: sc.put(Cell({(a, b): v for a, b, v in [(a, b, 'n' if (a / 6) ** 2 + (b / 3.4) ** 2 > .55 else 'k') for a in range(-6, 7) for b in range(-3, 4) if (a / 6) ** 2 + (b / 3.4) ** 2 <= 1] + [(-3, 0, 'W'), (-2, 0, 'W'), (-2, -1, 'y'), (2, 0, 'W'), (3, 0, 'W'), (3, -1, 'y')]}, True), eye[0] + 7 * me.f, me.y, lift=eye[2] - 3, shadow=False, z=6)
    c.each.append(d); return s
def c_heavy3(L):
    c, me, q = start(L, 'c', 44, 87); A, B, D, C = Cold(c, 102, 81), Cold(c, 126, 96), Cold(c, 154, 84, big=True), Cold(c, 262, 96)
    def g():
        yield from enter(c, A, B, D); A.way = B.way = D.way = C.way = None
        yield from blow(me, RAKE, lambda: sticks(me, L, reach(me, 120), .2, .8), 7, 4, 2, 'light: a lance in each'); yield from home(me, 7); strip.press('heavy', 3); strip.say('heavy held: white fog falls off the lances'); m = mist(c, me, 60); fast(C, 180, v=2.4)
        for i in range(3):
            strip.stage(i + 1); q.ring = 2 + i
            for j, _ in enumerate(key(me, dict(hip=(-2 - i, 2 + i), chest=(-3 - i, 3), head=(-4 - i, 4 + i), wing=.3 - .2 * i, tail=-.2), 11, -1, -6)): m['k'] = (i + (j + 1) / 11) / 3; [setattr(f.bloom, 'grow', min(1, f.bloom.grow + .008)) for f in (A, B, D) if f.bloom]; yield
        yield from wait(4); strip.let('heavy'); strip.say('let go: it goes out over them'); m['go'] = c.t; me.smear_on(); q.ring = 5; yield from key(me, dict(RAKE[1][0], wing=.9, jaw=1., grin=1.), 3, 9, 14, 'line'); me.smear_off(); c.flash = 1; c.stop = 3; q.ring = 0
        for f in (A, B, D, C): f.bloom or stuck(f, L, .5)
        def full():
            for i in range(10): [setattr(f.bloom, 'grow', min(1, f.bloom.grow + .09)) for f in (A, B, D, C) if f.bloom]; yield
        c.go(full()); rime(c, me.x + 92, me.y, 62, 11, 76, 4, way=1); yield from wait(14); strip.say('and every one in it is a flower of ice'); yield from home(me, 9)
        yield from wait(5); yield from flowers(c, L, [A, B, D, C], 8); yield from wait(4); thaws(D); yield from regrow(q, 1., 10); yield from ends(me, 44)
    return scene(c, g(), 206)
def pick(n): return lambda L: MOVES[n](L) if L == 2 else globals()[f'{n}{L}'](L)
LEVELLED = {n: pick(n) for n in MOVES}
