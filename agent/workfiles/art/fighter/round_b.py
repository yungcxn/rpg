# round_b.py: set b, Sticking: b_light, b_heavy, b_big, b_fight. a palm laid on a shell stays on; the foe goes where he goes
# levels of b_light: 1 one is led | 2 the led one is the club that sweeps the others | 3 one on each palm, led against each other. b_heavy: 1 one inch | 2 it goes through the first into the next | 3 through both, and to both sides
from round_a import done, until
from round_lead import *
def b_light(level):
    c, me = begin_b(level); H = c.hold; X, Y = me.x, me.y
    def two():
        a = come(c, 178, X + 29, 17); keys.say('a palm laid on stays on'); yield from me.stand(12); q = yield from lay(c, me, a); yield from H(7)
        b = come(c, -12, X - 36, 16, y=Y + 5); keys.say('the foe goes where he goes'); yield from lead(c, me, q, 50, 6, st=(0, 1), after=7); q.club = True; keys.say('and what it meets goes with it'); yield from lead(c, me, q, 172, 8, r=34, st=(-1, 0), after=5)
        d = come(c, 184, X + 38, 17); yield from H(11); q.club = False
        keys.say('over his head, onto the next one'); yield from overhead(c, me, q, d); keys.stick(); yield from me.settle()
        e = come(c, -12, X - 29, 14); yield from until(lambda: e.x > X - 36); me.dir = 'left'; keys.press('light', 2); q = yield from lay(c, me, e, key=None); keys.say('held: it can not get off'); yield from strains(c, me, q, 2, 14); keys.stage(1)
        g, h = come(c, 186, X + 42, 16, y=Y + 4), come(c, 206, X + 40, 24, y=Y - 12); yield from walkwith(c, me, q, 16); q.strain = 0; q.club = True
        keys.stage(2); keys.say('once round, and it clears the field'); me.dir = 'right'; me.p = B['l']; q.a = q.fa = 180; yield from lead(c, me, q, 180 - 380, 20, r=40, key=False, after=0, how='line'); keys.let('light'); q.let(); fly(c, e, -3.2, 3.2, 15, .3); yield from H(6); keys.stick(); yield from me.settle()
    def one():
        a = come(c, 178, X + 29, 20); keys.say('a palm laid on stays on'); yield from me.stand(16); q = yield from lay(c, me, a); yield from H(9)
        keys.say('the foe goes where he goes'); yield from lead(c, me, q, 180, 11, st=(-1, 0), after=12); yield from lead(c, me, q, 0, 11, st=(1, 0), after=9); keys.say('and down'); yield from press_down(c, me, q); keys.stick(); b = come(c, -12, X - 29, 22); yield from me.settle(); yield from until(lambda: b.x > X - 36); me.dir = 'left'; keys.press('light', 1); q = yield from lay(c, me, b, key=None); keys.say('held: it runs, and can not get off'); yield from strains(c, me, q, 1, 22); yield from walkwith(c, me, q, 13, .8); keys.stage(1); yield from H(5)
        keys.say('he lets go, and its own run throws it'); keys.let('light'); keys.stick(); q.let(); yield from me.play(Key(B['l'].but(near=(-17, -13)), 3, 0, 'out')); b.dir = 'left'; land(c, X, Y, 14, 50, 26, 4, w=-1, l=1); fly(c, b, -4.2, 2.6, 21); yield from H(12); me.dir = 'right'; yield from me.settle()
    def three():
        a, b = come(c, 180, X + 29, 18), come(c, -30, X - 29, 24); keys.say('one on each palm'); yield from me.stand(13); q = yield from lay(c, me, a, 1, 'two', a=-22); q.r = 41; q.strain = 1; yield from until(lambda: b.x > X - 32); z = yield from lay(c, me, b, 0, 'two', a=158); z.r = 41; z.strain = 1; yield from H(13)
        keys.say('and they are led against each other'); yield from clap(c, me, (z, q)); keys.stick(); yield from me.settle(); yield from H(6)
        a, b = come(c, 180, X + 29, 14), come(c, -30, X - 29, 22); yield from until(lambda: a.x < X + 40); keys.press('light', 3); q = yield from lay(c, me, a, 1, 'two', key=None, a=-22); q.r = 41; q.strain = 1; q.stage = 2; keys.stage(1); yield from until(lambda: b.x > X - 34); z = yield from lay(c, me, b, 0, 'two', key=None, a=158); keys.stage(2); z.strain = 1; z.stage = 3; keys.say('held: both run, and can not get off')
        d = come(c, 196, X + 44, 26); q.r = z.r = 44; yield from until(lambda: d.x < X + 66); keys.stage(3); yield from shut(c, me, z, q, d); keys.stick(); yield from me.settle()
    def go(): yield from {1: one, 2: two, 3: three}[level]()
    return film(c, go(), 18)
def b_heavy(level):
    c, me = begin_b(level, (88, 80, 80)[level - 1]); H = c.hold; X, Y = me.x, me.y
    def one():
        a = come(c, 178, X + 28, 20); keys.say('heavy: the palm does not draw back'); yield from me.stand(15); q = yield from lay(c, me, a, key='heavy'); yield from H(3); yield from inch(c, me, a, 1, q, key=None, L=64, n=6); keys.say('one inch: the land behind it lies flat'); yield from H(16); yield from me.settle(); yield from H(5)
        b = come(c, -12, X - 29, 20); yield from until(lambda: b.x > X - 37); me.dir = 'left'; keys.say('held: both palms draw it in'); q = yield from lay(c, me, b, key=None); yield from drawin(c, me, [q], 1, breath=24); keys.say('and out, along the grass'); keys.stick(-1); yield from outlow(c, me, q); keys.stick(); me.dir = 'right'; yield from me.settle()
    def two():
        nonlocal X
        a = come(c, 178, X + 28, 18); keys.say('one stands before the others'); yield from me.stand(12); b, d = come(c, 190, X + 47, 14, y=Y - 7), come(c, 214, X + 63, 22, y=Y + 6); q = yield from lay(c, me, a, key='light'); yield from until(lambda: d.x < X + 66); keys.say('one inch goes through it, into them'); yield from inch(c, me, a, 1, q, L=78, n=7, thru=(b, d), stay=True); yield from H(7); yield from me.settle(); yield from H(3)
        yield from me.go(11, 1.8); X = me.x; e = come(c, -12, X - 29, 18); yield from until(lambda: e.x > X - 37); me.dir = 'left'; keys.say('held: it digs in, and comes'); q = yield from lay(c, me, e, key=None); yield from drawin(c, me, [q], 2, breath=11); g = come(c, -14, X - 57, 9, y=Y - 1); keys.say('and up, and down on the next one'); keys.stick(-1, -1); yield from outup(c, me, q, g); keys.stick(); yield from until(lambda: g.sq < .5); yield from H(4); me.dir = 'right'; yield from me.settle()
    def three():
        a = come(c, 178, X + 29, 16); keys.say('one is led, and more come up'); yield from me.stand(12); q = yield from lay(c, me, a, key='light'); b, d = come(c, -14, X - 33, 24, y=Y + 8), come(c, 192, X + 70, 22, y=Y - 8); q.r = 38; q.strain = 1; yield from until(lambda: d.x < X + 74)
        keys.say('the inch goes straight down'); yield from down_inch(c, me, q, (d, b)); yield from me.settle(); yield from H(3)
        a, b = come(c, 180, X + 29, 16), come(c, -16, X - 29, 18); yield from until(lambda: a.x < X + 36); q = yield from lay(c, me, a, 1, 'two', key=None); yield from until(lambda: b.x > X - 32); z = yield from lay(c, me, b, 0, 'two', key=None); keys.say('held: both dig in, and both come'); yield from drawin(c, me, [z, q], 3, breath=11)
        keys.say('and out, to both sides at once'); yield from outboth(c, me, z, q); yield from me.settle()
    def go(): yield from {1: one, 2: two, 3: three}[level]()
    return film(c, go(), 18)
def outboth(c, me, z, q, key='heavy'):
    l = me.level; keys.let(key); yield from me.play(Key(B['pull'].but(sink=-7), 2, 0), Key(B['both'], 2, 0, 'snap'))
    for t, w in ((z, -1), (q, 1)):
        f = t.f; t.let(); f.x = me.x + w * 31; f.hit(0, 0, 0, 30, size=1, scrap=False); f.sq = 1.25; f.lean = .3 * w; f.tok = object(); f.x = me.x + w * 32; put(c, lambda k: dent(l, k, 13) if k < 4 else {}, me.x + w * 25, me.y + 2, 15, 14, 6, w); gale(c, l, me.x + w * 38, me.y, w, 58, 8, seed=3 + w)
    land(c, me.x, me.y, 16, 58, 34, 6, l=l); c.jolt = 6; halt(c, 5); yield
    for _ in range(2): z.f.x -= 2; q.f.x += 2; yield
    for t, w in ((z, -1), (q, 1)): t.f.sq = 1; t.f.lean = 0; fly(c, t.f, 4.2 * w, 2.8 + (w > 0) * .9, 16)
    for _ in range(16): yield
def b_big(level):
    c, me = begin_b(level, 104); H = c.hold; Y = me.y
    def go():
        b = come(c, 216, 60, 46, big=True); keys.say('the big one can not be led off its feet'); yield from me.stand(8); yield from until(lambda: b.x < me.x + 42); keys.tap('light'); me.calm = False; me.p = B['r'].but(near=(19, -9)); keys.say('he goes along with its run, and round'); q = yield from ridden(c, me, b, -1, 58, 34); q.free = False; q.a = q.fa = 180; q.r = q.fr = abs(b.x - me.x); b.stunned = 0; yield from H(6)
        keys.say('where the run ends: one inch, in its back'); yield from inch(c, me, b, -1, q, still=8, L=60, n=9); yield from H(16); keys.stick(); me.dir = 'right'; yield from me.settle(8)
    return film(c, go(), 18)
def b_fight(level):
    c, me = begin_b(level); H = c.hold; X, Y = me.x, me.y
    def go():
        a, b = come(c, 178, X + 29, 12), come(c, -20, X - 37, 18, y=Y + 4); keys.say('a palm laid on'); yield from me.stand(5); q = yield from lay(c, me, a, wait=3); yield from H(3); q.club = True; keys.say('and the foe is his hand'); yield from lead(c, me, q, 172, 9, r=34, st=(-1, 0), after=2); d = come(c, 190, X + 46, 12); yield from H(1); q.club = False; e = come(c, -34, X - 10, 28); yield from overhead(c, me, q, d)
        keys.stick(); f = come(c, 200, X + 34, 26); yield from me.play(Key(me.rest, 4, 0, 'both')); yield from until(lambda: e.x > me.x - 27); e.way = (me.x - 29, Y); me.dir = 'left'; yield from hurt(c, me, e, -5); keys.say('both on his palms now'); me.p = B['two']; e.way = None
        z = yield from lay(c, me, e, 0, 'two', wait=3, a=158); z.r = 38; z.strain = 1; me.dir = 'right'; me.p = B['two']; f.way = (me.x + 29, Y); yield from until(lambda: f.x < me.x + 34); q = yield from lay(c, me, f, 1, 'two', wait=3, a=-22); q.r = 38; z.strain = q.strain = 1; yield from H(1); big = come(c, -76, me.x + 40, 34, big=True); big.speed = 3.4; g = come(c, 214, 142, 34, y=Y - 3); yield from clap(c, me, (z, q), apart=8)
        keys.stick(); keys.say('the big one runs: he goes along'); me.dir = 'left'; me.p = B['r'].but(near=(16, -10)); yield from until(lambda: big.x > me.x - 47); keys.tap('light'); q = yield from ridden(c, me, big, 1, 122, 40, hit=(g,), v=3.4); keys.stick(1)
        keys.press('heavy', 3); keys.say('where its run ends he takes one breath'); q.free = False; q.r = q.fr = abs(big.x - me.x); q.a = q.fa = 0; wind(c, me, 11)
        for i in range(9):
            me.p = B['r'].but(near=(19, -6), sink=-8 + i * .2); big.stunned = 0
            if i % 3 == 2: keys.stage(i // 3 + 1)
            yield
        keys.let('heavy'); keys.say('one inch'); keys.stick(0, -1); yield from from_below(c, me, big, q); keys.stick(); yield from me.settle(8)
    return film(c, go(), 17, 230)
def overhead(c, me, q, d):                          # light, up: it goes over his head in one bow and comes down on the next one
    f = q.f; keys.tap('light'); keys.stick(1, -1); me.calm = False; x0 = q.fr * math.cos(math.radians(q.fa)); q.k = .62; x1 = d.way[0] - me.x - 3; q.a = q.fa = 0; q.va = 0; q.r = q.fr = x0; q.vr = 0; n = 11; yield from me.play(Key(B['l'].but(sink=-4, near=(-18, -5)), 4, 0, 'both'))
    for i in range(n):
        k = (i + 1) / n; k = k * k * (2.2 - 1.2 * k); q.r = lerp(x0, x1, k); q.up = math.sin(min(1, k * .93 + .02) * math.pi) * 36 + 6; P = B['l'].mix(B['over'], min(1, k * 2.2)) if k < .5 else B['over'].mix(B['slam'], (k - .5) * 2); me.p = me.p.mix(P, .8); yield
    q.fr = x1; q.fu = q.up = 9; q.vr = q.vu = 0; me.p = B['slam']; d.hit(0, 0, 0, 20, size=.8, scrap=False); d.sq = .55; d.grip = True; d.way = None; d.tok = object(); d.done = True; splash(c, me.level, d.x, d.y); c.thud(d.x, d.y, 1.3); halt(c, 3); crater(c, me.level, d.x, d.y); f.turn = 170; yield
    for i in range(3): q.va = 0; f.turn = 170; yield
    q.let(); gone(c, d, 1); fly(c, f, 2.2, 3.4, 14); yield from me.play(Key(B['slam'], 8, 0, 'out'))
def strains(c, me, q, stage, n):                     # light held: the line is tight, it digs in and tears two ruts; he leans away from it and gives nothing
    w = 1 if q.f.x > me.x else -1; q.strain = 1; q.stage = stage; q.f.tok = object(); q.k = .3; P = (B['r'] if w * me.f > 0 else B['l']).but(lean=-.1, sink=-5, near=(24, -8), feet=((-17, 0), (13, 0))); land(c, me.x, me.y, 28, 44 + 10 * stage, 22, stage, inn=True, keep=n, l=me.level)
    for i in range(n): k = min(1, i / 6); q.r = lerp(29, 46, k) - (i % 7 < 2) * 3; me.p = me.p.mix(P.but(sink=P.sink + (i % 7 < 2) * .8), .4); yield
def walkwith(c, me, q, dx, speed=1.1):              # he walks; it runs the other way on the spot and comes along behind him
    keys.stick(1 if dx > 0 else -1); q.a = q.fa = 180 if dx > 0 else 0; q.r = 42; yield from me.go(dx, speed, pose=S_(sink=-9, near=(-19, -9), far=(16, -12), elbow=(-.5, .8)))
    me.p = S_(near=(-19, -9), far=(16, -12), elbow=(-.5, .8)); me.calm = False
SCENES = dict(b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight)
