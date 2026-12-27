# blow.py: The One Blow. he stands still and the meadow with him; the blow is as big as the still. set a, Stand Still: a_light pokes that do not break
# it, held: the wait itself and what the hand lets go; a_heavy the blow, held: drawn back by stages. endings blow_a.py, moves blow_play.py, man blow_man.py
from blow_a import *
try: from blow_b import *                            # set b, Through
except ImportError: pass
Y = 70
def start(level, x, r=0): c = Meadow(); me = Waiter(c, x, Y, level); r and me.grow(r, .5); return c, me
def crab(c, x, y, to=None, v=1.6, dir=None): f = Sinker(c, x, y, dir=dir or ('left' if x > c.me.x else 'right')); to is not None and walk(f, to, None, v); return f
def look(level):                                     # it lives: the still grows, a step breaks it; walks, runs, slips
    c, me = start(level, 44)
    def go():
        keys.say(('one fist bound in grey cloth', 'the fist is black iron, needles lean to it', 'iron to the shoulder, cracked, light in it')[level - 1]); yield from me.stand(4); me.grow((26, 32, 38)[level - 1], 1.3); yield from me.stand(30); keys.stick(1); keys.say('one step and the still is gone'); yield from me.go(30); yield from me.go(42, 2.6, run=True); keys.stick(-1); yield from me.dash(-36); keys.stick(); yield from me.settle(4); yield from me.stand(3)
        me.dir = 'left'; keys.stick(-1); yield from me.go(-36, 1.8); keys.stick(); me.dir = 'right'
    return c.film(go(), 14)
def a_light(level):
    c, me = start(level, 80); c.kept = level == 2
    def one():                                       # 1: he pokes to both sides, the still stays and grows; let go, the grass goes flat under them
        f = crab(c, 113, 69); keys.say('he stands still, so does the grass'); me.grow(26, 1.1); yield from me.stand(18); g = crab(c, -8, 69, 52, 2.3); keys.stick(1); yield from poke(c, me, 'jab', f, 5, 2, 6, deep=6); keys.say('pokes do not break it'); yield from me.stand(4)
        keys.stick(-1); yield from poke(c, me, 'heel', g, 30, 14, 13, 200, 1, deep=6); f.grip = None; f.stunned = 0; walk(f, 108, None, 2); yield from me.stand(6); keys.stick(1); yield from poke(c, me, 'toe', f, 40, 18, 14, 300, 1, deep=6); keys.stick(); me.grow(56, .66); yield from me.stand(8)
        keys.press('light', 1); keys.say('held: he waits, they come'); F = [crab(c, 186, 60, 127, 1.7), crab(c, -12, 77, 44, 1.7), crab(c, 212, 82, 135, 2.1)]; yield from me.stand(6); shot(c, me, -8, 57, 26, 5); yield from me.stand(34); keys.stage(1); keys.say('a shot stops at the edge'); yield from me.stand(14); keys.let('light'); keys.say('his hand opens: the grass lies flat'); yield from flat(c, me, F); yield from me.stand(8)
    def two():                                       # 2: who stands in the needles is held by them: thrown, caught, struck again
        f = crab(c, 114, 71); f.perch = 6; keys.say('the needles hold what stands in them'); me.grow(44, 1.8); yield from me.stand(10)
        for k in range(6): f.lift = k + 1; f.grip = True; yield
        keys.stick(1)
        for i, (n, w) in enumerate((('toe', 111), ('jab', 115), ('shove', 115))):
            yield from poke(c, me, n, f, 12, 3 + 2 * i, 5, 40 * i, 0, 3, 3); x0 = f.x; f.tok = object(); f.grip = True; i == 0 and keys.say('thrown back, it is caught again')
            for k in range(7): t = (k + 1) / 7; f.x = x0 + (w - x0) * t; f.lift = 6 * t; f.turn = f.turn * (1 - t); f.stunned = 8; yield
        yield from me.play(Key(GO, 2)); me.dir = 'left'; keys.say('the last one is a kick back'); yield from poke(c, me, 'heel', f, 34, 24, 15, 380, 1, 5, 4); f.perch = 0; keys.stick(); yield from me.play(Key(GO, 2)); me.dir = 'right'; yield from me.settle(4)
        keys.press('light', 2); keys.say('held: they walk in and stick fast'); F = [crab(c, 186, 63, 115, 2.4), crab(c, -14, 74, 45, 2.2)]; yield from me.stand(16); shot(c, me, -8, 60, 26, 5); keys.stage(1); yield from me.stand(18); me.grow(50, .8); keys.stage(2); yield from me.stand(8); keys.let('light'); keys.say('let go: the needles shoot up'); yield from spiked(c, me, F); yield from me.stand(6)
    def three():                                     # 3: what jumps at him stays in the air; he strikes them one by one, and nothing happens, till the dew falls
        keys.say('they jump, and hang in the air'); me.grow(44, 2.4); yield from me.stand(12); F = [crab(c, 172, 71), crab(c, -8, 72), crab(c, 190, 65)]; leap_in(c, me, F[0], 113, 6); yield from me.stand(6); leap_in(c, me, F[1], 50, 4); yield from me.stand(16)
        keys.stick(1); yield from poke(c, me, 'jab', F[0], mark=True, hold=3); leap_in(c, me, F[2], 127, 25); keys.say('each blow leaves its mark, no more'); keys.stick(-1); yield from poke(c, me, 'heel', F[1], mark=True, hold=3); keys.stick(1); yield from poke(c, me, 'toe', F[0], mark=True, hold=3); keys.stick(); yield from me.stand(5); keys.say('the dew falls: all land at once'); F[2].over = F[0].over; yield from falls(c, me, F); yield from me.stand(4)
        me.grow(50, 2); keys.press('light', 3); keys.say('held: four of them, and a shot'); G = [crab(c, 178, 64), crab(c, -10, 65), crab(c, 186, 78), crab(c, -10, 78)]; s = shot(c, me, 190, 68, 30, 6)
        for i, (g, x, u) in enumerate(zip(G, (116, 46, 126, 36), (17, 21, 4, 5))): leap_in(c, me, g, x, u, 13); yield from me.stand(7); i < 3 and keys.stage(i + 1)
        yield from me.stand(12); keys.let('light'); keys.say('let go: all fly back the way they came'); s.v = 7; yield from falls(c, me, G, True); yield from me.stand(8)
    return c.film({1: one, 2: two, 3: three}[level]())
def home(me, x): keys.stick(-1); yield from me.dash(x - me.x, 9); yield from me.settle(4); keys.stick()
def a_heavy(level):
    x0 = (38, 40, 36)[level - 1]; c, me = start(level, x0)
    def one():                                       # 1: the longer he stood the farther it goes; it stands at the furrow's end and tips over
        f = crab(c, 78, 69); keys.say('heavy: the blow, as big as the still'); me.grow(24, 1.2); yield from me.stand(18); keys.stick(1); keys.tap('heavy'); yield from draw_back(me, 0, 6); yield from the_blow(c, me, [f], 34, 9, take=driven(c, me), go=10, size=.8, drive=1, offs=(-2,)); yield from home(me, x0)
        keys.press('heavy', 2); me.grow(44, 1); G = [crab(c, 190, 69, 78, 2.6), crab(c, 226, 65, 97, 3)]; keys.say('held: he draws back, it grows'); yield from draw_back(me, 0, 10); yield from me.play(Key(DRAW[0].but(sink=-8.4), 10, how='both')); keys.stage(1); shot(c, me, 184, 60, 26, 5); yield from draw_back(me, 1, 10); keys.stage(2); yield from me.play(Key(DRAW[1].but(sink=-7.4), 14, how='both')); keys.let('heavy'); keys.stick(1); keys.say('now it goes twice as far')
        yield from the_blow(c, me, G, 62, 12, take=driven(c, me), go=12, size=1.15, hold=10, drive=1, offs=(-2,)); yield from home(me, x0); yield from me.stand(8)
    def two():                                       # 2: ink and snow for three frames, then the row goes with the land
        f, g = crab(c, 80, 71), crab(c, 112, 66); keys.say('heavy: the needles follow the fist'); me.grow(36, 1.7); yield from me.stand(16); keys.stick(1); keys.tap('heavy'); yield from draw_back(me, 1, 7); yield from the_blow(c, me, [f, g], 62, 11, go=12, take=swept_on(c, me)); yield from home(me, x0)
        keys.press('heavy', 3); me.grow(62, 1.3); G = [crab(c, 186, 71, 78, 2.7), crab(c, 218, 65, 104, 2.9), crab(c, 250, 76, 130, 3)]; keys.say('held: three stages, they line up')
        for i in range(3): yield from draw_back(me, i, 10); keys.stage(i + 1); i == 1 and shot(c, me, 184, 58, 28, 5, keep=True); yield from me.play(Key(DRAW[i].but(sink=DRAW[i].sink + .7), 8, how='both'))
        keys.let('heavy'); keys.stick(1); keys.say('one blow for the whole row'); yield from the_blow(c, me, G, 112, 16, go=12, inkn=3, size=1.2, hold=12, take=swept_on(c, me), up=1.3, torn=0); yield from home(me, x0); yield from me.stand(8)
    def three():                                     # 3: the land opens only when he stands again
        f = crab(c, 78, 71); keys.say('heavy: he strikes'); me.grow(40, 2.2); yield from me.stand(14); keys.stick(1); keys.tap('heavy'); yield from draw_back(me, 1, 6)
        def held(q, i, cut): q.grip = True; q.tok = object(); q.lean = -.2
        yield from the_blow(c, me, [f], go=12, cut=False, take=held, hold=5); keys.stick(); me.mode = 'grow'; me.r = 0; yield from opens(c, me, [f], 60, 13, 6, f.x - 14, 0); yield from home(me, x0)
        keys.press('heavy', 3); me.grow(66, 1.6); G = [crab(c, 182, 70), crab(c, 190, 63), crab(c, 200, 77), crab(c, 200, 68)]; keys.say('held: they jump and hang in a row')
        for i in range(3): leap_in(c, me, G[i], (80, 104, 128)[i], (4, 16, 7)[i], 14); yield from draw_back(me, i, 9); keys.stage(i + 1); i == 1 and leap_in(c, me, G[3], 150, 18, 14); yield from me.play(Key(DRAW[i].but(sink=DRAW[i].sink + .7), 5, how='both'))
        keys.let('heavy'); keys.stick(1); yield from the_blow(c, me, [G[0]], go=12, inkn=3, cut=False, take=held, hold=2, size=1.2); keys.stick(); me.mode = 'grow'; me.r = 0; yield from opens(c, me, G, 124, 20, 5, G[0].x - 14); yield from home(me, x0)
    return c.film({1: one, 2: two, 3: three}[level]())
def a_big(level):                                    # it wades into the needles, slower and slower, and stands before the drawn fist
    c, me = start(level, 48); b = Sinker(c, 166, Y, big=True)
    def go():
        keys.say('too heavy to push: let it come'); me.grow(56, 1.1); walk(b, 40, None, 1.5); yield from me.stand(26); keys.press('heavy', 3)
        for i in range(3):
            keys.say('each step in the needles is slower') if i == 0 else 0; b.speed = (1.1, .75, .4)[i]
            for _ in draw_back(me, i, 11): yield
            keys.stage(i + 1); n = 0
            while n < 9 or i == 2 and b.x > 96: n += 1; me.p = DRAW[i].but(sink=DRAW[i].sink + .7 * math.sin(n / 5)); n % 6 == 0 and c.burst('turf', b.x - 6, b.y, 3, 2, 1.2, 180, 60, lift=1, shape='leaf', rest=3, glow=False); yield
        b.way = None; keys.let('heavy'); keys.stick(1); keys.say('one blow: it goes in and out of its back'); yield from big_ends(c, me, b); keys.stick(); yield from me.stand(20); yield from home(me, 48)
    return c.film(go())
def a_fight(level):                                  # the whole style: poked, juggled, one blow taken, the wait with all round him, one blow for all
    c, me = start(level, 70); me.grow(42, 2.4)
    def go():
        f = crab(c, 130, 71, 105, 2.8); keys.say('he waits'); yield from me.stand(10); keys.stick(1); yield from poke(c, me, 'jab', f, 6, 8, 7, 0, 0, 2); g = crab(c, -10, 72, 39, 3); yield from me.stand(1)
        f.tok = object(); f.grip = True; x = me.x + 20; f.x += (x - f.x) * .5; yield from me.play(Key(PRE['toe'], 3)); f.x = me.x + 30; keys.say('up it goes, and stays up there'); yield from poke(c, me, 'toe', f, 6, 0, 2, 0, 0, 2); f.over = []; leap_in(c, me, f, 104, 24, 9, 6); keys.stick(-1); yield from poke(c, me, 'heel', g, 36, 16, 14, 260, 1, 3)
        h = crab(c, 172, 68, 112, 6); keys.stick(); keys.say('one gets through: the still breaks'); yield from me.stand(7); h.way = None; x0 = h.x
        for k in range(5): h.x = x0 + (me.x + 17 - x0) * (k + 1) / 5; h.lift = 9 * math.sin((k + 1) / 5 * 2.6); h.lean = .2; yield
        me.flash = 1; me.go_('fall'); f.grip = None; c.burst('spark', me.x + 9, me.y, 18, 6, 2.2, 180, 100, lift=1.4, life=12); fly(c, h, 38, 10, 10, 0, 0); f.y = 72; f.lean = 0; yield from me.play(Key(W_(sink=-8, lean=-.2, near=(-17, -3), far=(9, -7), feet=((-13, 0), (6, 0))), 3, -16), Key(W_(sink=-9, lean=-.05, feet=((-12, 0), (8, 0))), 4)); yield from me.settle(4)
        h.lean = 0; h.grip = None; h.tok = object(); keys.stick(1); keys.tap('heavy'); f.stunned = h.stunned = 0; walk(h, 122, 66, 2); walk(f, 103, 72, 2); yield from draw_back(me, 1, 5); yield from the_blow(c, me, [f, h], 50, 11, go=8, take=swept_on(c, me), hold=2); yield from home(me, 37)
        b = Sinker(c, 190, Y, big=True); walk(b, 80, None, 3.2); me.grow(66, 2.6); keys.press('heavy', 3); keys.say('he stands. all of them come'); G = [crab(c, 182, 60), crab(c, 190, 68), crab(c, 200, 80)]; s = shot(c, me, 186, 52, 40, 6)
        for i in range(3):
            leap_in(c, me, G[i], (112, 142, 122)[i], (17, 20, 5)[i], 14); yield from draw_back(me, i, 8); keys.stage(i + 1)
            if i == 2: keys.say('the dew hangs, nothing moves')
            for n in range(3 + 8 * (i == 2)): me.p = DRAW[i].but(sink=DRAW[i].sink + .7 * math.sin(n / 5)); yield
        b.way = None; b.held_ = True; keys.let('heavy'); keys.stick(1); keys.say('the one blow'); yield from fan3(c, me, G, b); yield from home(me, 70); keys.say('he waits')
    return c.film(go(), 28, 230)
SCENES = {k: v for k, v in globals().items() if k in ('look', 'a_light', 'a_heavy', 'b_light', 'b_heavy', 'a_big', 'b_big', 'a_fight', 'b_fight')}
LEVELS = dict(a_big=(2,), b_big=(2,), a_fight=(3,), b_fight=(3,))
