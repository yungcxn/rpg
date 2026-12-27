# shout.py: The Shout, the breath in the belly. a, Gathered: he gathers it, each blow spends a part | b, Spent at Once: full after a kill, it leaks.
# its air shout_air.py, its man shout_man.py, its moves shout_play.py, all of set b shout_b.py
from shout_b import *
Y = 84
def look(level):
    c = Stage(); me = Caller(c, 44, Y, level)
    def go():
        keys.say(('his breath lifts pebbles, the grass lies flat', 'his breath tears turf up, stones hang in it', 'his breath splits the rock, slabs hang in it')[level - 1]); yield from me.stand(20); me.say = 'shout'; c.jolt = 2; yield from me.play(Key(B['roar'], 2, 0, 'snap'), Key(B['roar'], 6)); yield from me.settle(); keys.stick(1); w = B['stand'].but(near=(-14, -3), far=(13, -4), view='right', lean=.08, elbow=(1, 1)); yield from me.go(24, pose=w); yield from me.go(44, 2.6, run=True, pose=w.but(lean=.24)); keys.stick(-1); yield from me.dash(-34); keys.stick(); yield from me.settle(); yield from me.stand(6); keys.stick(-1); yield from me.go(-34, 1.7, pose=w); keys.stick(); me.dir = 'right'; me.p = me.guard; yield from me.stand(6)
    return film(c, go(), 14)
def back(c, me, x):                                  # home, facing right
    if abs(me.x - x) > 6:
        f = 1 if x > me.x else -1; keys.stick(f); yield from me.dash((x - me.x)); keys.stick()
    me.dir = 'right'; yield from me.settle(5)
def lone(c, me, d, n=16, y=Y, big=False):               # a foe that comes from the edge to d px of him; d under 0: from behind the left edge
    x1 = me.x + d; return come(c, 186 if d > 0 else -10, x1, n, y, big)
def plunge(c, me, g, cost=.3):                       # up after a foe in the air, the hammer from above, it goes down into the mouth that opens in the grass
    f = me.f; me.stones = 'back'; me.say = 'set'; yield from me.play(Key(P['crouch'], 3), Key(P['leap'], 5, 10, 'out', lift=22)); g.tok = object(); g.grip = True; g.turn = 160; x0, u0 = g.x, g.lift; T = B['hammer'].but(far=(18, -4), feet=((-9, -3), (7, -5))); X = me.x + f * 30
    for i in range(4): me.p = P['leap'].mix(B['chop'].but(feet=((-8, -4), (6, -6))), (i + 1) / 4); me.lift = 22 + i; g.x, g.lift = lerp(x0, X, (i + 1) / 4), lerp(u0, 24, (i + 1) / 4); yield
    me.blown = 1.25; yield from me.play(Key(B['arc'].but(feet=((-8, -4), (6, -6))), 1, 1, 'line', 'f', lift=25), Key(T, 1, 1, 'line', 'f', lift=23)); me.want -= cost; air = me.want > -.3
    meet(c, me, g, 2, f, (X + 3 * f, 0), True); bitten(c, me, [g], X + 3 * f, me.y, 9, -90, f, 1.1); yield from me.play(Key(T, 4, 1, lift=20), Key(B['ready'].but(sink=-1), 5, 2, 'into', lift=0)); c.dust(me.x, me.y, 6, 1)
def a_light(level):
    c = Stage(); me = Caller(c, (32, 54, 74)[level - 1], Y, level, 1.0)
    def first():                                     # 1: straight and heel, one foe at a time
        g = lone(c, me, 38, 16); keys.say('his fist lands, then the air bites from beyond'); yield from me.stand(13); keys.stick(1); keys.tap('light'); yield from blow(c, me, 'side', [g], wait=7); yield from me.settle(7); g = lone(c, me, 36, 16)
        yield from me.stand(15); keys.tap('light'); keys.say('each bite costs breath: the stones fall'); yield from blow(c, me, 'heel', [g], cost=.4); yield from me.settle(7); me.want = 0; g = lone(c, me, 38, 18)
        yield from me.stand(17); keys.tap('light'); keys.say('no breath left: only the fist, no bite'); yield from blow(c, me, 'side', [g], cost=0, die=False); yield from me.settle(5); keys.press('light'); keys.say('held: he gathers it again'); yield from gather(c, me, 17)
        keys.let('light'); keys.say('full again: both palms and a wide bite'); g.stunned = 0; g.way = None; yield from last([g], 1.2)
    def last(F, size, **k):
        yield from blow(c, me, 'twin', F, size=size, cost=.6, wait=4, hold=7, **k)
    def second():                                    # 2: the hammer from above on a juggled crab; bites from below, from beyond, from above
        g = lone(c, me, 36, 14); keys.say('a heel up, he leaps after it, the hammer'); yield from me.stand(12); keys.stick(1); keys.tap('light'); yield from me.play(Key(B['load'], 5, -2, 'both')); me.blown = 1.2; yield from me.play(Key(B['heel'], 2, 5, 'line', 'F')); struck(c, me, g, .5, 5.4, 16, False, 2, 1); yield from me.play(Key(B['heel'], 3, 1)); keys.tap('light')
        yield from plunge(c, me, g); h = lone(c, me, -38, 17, Y); yield from me.settle(5); yield from me.stand(7); yield from me.face(-1); keys.tap('light'); keys.say('the air bites from below, beyond, above'); yield from blow(c, me, 'side', [h]); q = lone(c, me, 38, 17, Y); yield from me.play(Key(B['ready'], 6)); yield from me.face(1); yield from me.stand(5); keys.tap('light'); yield from blow(c, me, 'heel', [q])
        F = [lone(c, me, 24, 36, Y - 5), lone(c, me, 54, 40, Y + 4)]; me.want = 0; yield from me.play(Key(B['ready'], 6, -14, 'both')); keys.press('light'); keys.say('held: he gathers it again'); yield from gather(c, me, 18); keys.let('light'); keys.say('full again: both palms, one bite takes two'); yield from last(F, 1.45)
    def third():                                     # 3: two bites at once; the last one throws the foe back to his fist
        g, h = lone(c, me, 39, 15), lone(c, me, -39, 15); keys.say('one foe a side: two fists, two bites'); yield from me.stand(13); keys.stick(1); keys.tap('light'); yield from blow(c, me, 'split', [g], both=[h], cost=.4, hold=6); yield from me.settle(6); q = lone(c, me, -37, 14)
        yield from me.stand(5); yield from me.face(-1); keys.tap('light'); yield from blow(c, me, 'heel', [q], cost=.3); F = [lone(c, me, 31, 36, Y - 5), lone(c, me, 61, 40, Y + 4)]; yield from me.play(Key(B['ready'], 6)); yield from me.face(1); yield from me.play(Key(B['ready'], 4, -7, 'both')); me.want = 0; keys.press('light'); keys.say('held: he gathers it again'); yield from gather(c, me, 18); keys.let('light'); yield from last(F, 1.5); e = lone(c, me, 38, 17)
        yield from me.settle(5); yield from me.stand(9); keys.tap('light'); keys.say('the last bite throws it back to his fist'); yield from blow(c, me, 'side', [e], spit=True, hold=3); yield from me.play(Key(B['draw'], 4, -7, 'both')); keys.tap('light')
        for _ in range(12):
            if (e.x - me.x) < 40: break
            yield
        e.tok = object(); e.grip = True; me.blown = 1.3; me.smear = 'n'; yield from me.play(Key(B['straight'].but(near=(24, -9), far=(-8, -9), front=(1, 0, 1, 0)), 2, 5, 'line', 'n')); e.x = me.x + 32; e.crazed = 1; struck(c, me, e, 4, 2, 18, True, 3, 0); yield from me.play(Key(me.p, 6, 1))
    def go():
        a = me.x; yield from (first, second, third)[level - 1](); me.want = 1; keys.stick(); yield from me.settle(6); yield from back(c, me, a)
    return film(c, go())
def a_heavy(level):
    c = Stage(); me = Caller(c, (32, 36, 30)[level - 1], Y, level, 1.0)
    def half(): g = lone(c, me, 58, 18); yield from me.stand(13); keys.tap('heavy'); keys.say('half a breath, half a wave'); yield from wave(c, me, [g], k=.62, D=22, cost=.5); yield from me.settle(5)
    def first():
        g = come(c, 150, 104, 16); keys.say('both palms: the wave is as long as his breath'); yield from me.stand(13); keys.stick(1); keys.tap('heavy'); yield from wave(c, me, [g]); yield from me.settle(5); yield from half(); me.want = 1
        F = [come(c, 190, 96, 34), come(c, 214, 124, 38, Y - 5)]; keys.press('heavy', 1); yield from gather(c, me, 16); keys.say('held: he leans in and walks it'); keys.stage(1); yield from walked(c, me, F, 5); keys.let('heavy')
    def second():                                    # opens walked: one stays in its teeth, at the end it is spat at the next
        F = [come(c, 190, 100, 34), come(c, 204, 158, 50)]; keys.say('held: he walks the wave, one in its teeth'); yield from me.stand(4); keys.stick(1); keys.press('heavy', 2); yield from gather(c, me, 14); keys.stage(1); c.go(later_(30, lambda: keys.stage(2))); yield from walked(c, me, F[:1], 4, keep=True, spat=F[1]); keys.let('heavy'); keys.say('its lips close, then it spits the crab out'); yield from me.settle(8); keys.stick(-1)
        me.want = 1; me.dir = 'left'; x, y = me.x, me.y; me.solid = False; me.calm = False; me.stones = 'back'
        for i in range(12): k = EASE['both']((i + 1) / 12); me.p = B['line'].but(lean=.3, near=(-12, -7), far=(11, -8), feet=((-14 + 6 * (i // 3 % 2), -1), (9 - 6 * (i // 3 % 2), 0))); me.blown = 1; me.x, me.y = lerp(x, 36, k), lerp(y, Y, k); yield
        me.solid = True; me.dir = 'right'; keys.stick(1); G = [come(c, 190, 92, 20), come(c, 216, 120, 22, Y - 6)]; yield from me.settle(5); yield from me.stand(10); keys.tap('heavy'); keys.say('tapped: it shuts on one, then on the next'); yield from wave(c, me, G); yield from me.settle(5); yield from me.stand(8)
    def third():                                     # opens with the wave that carries three along
        F = [come(c, 150 + 28 * i, 82 + 27 * i, 17 + 2 * i, Y - (0, 9, 1)[i]) for i in range(3)]; keys.say('full: the wave carries three in its mouth'); yield from me.stand(12); keys.stick(1); keys.tap('heavy'); yield from wave(c, me, F, D=50, take=True); yield from me.settle(6); yield from me.stand(12)
        G = [come(c, 186, 92, 34), come(c, 212, 120, 38, Y - 6), come(c, 236, 146, 62, Y)]; keys.press('heavy', 3); me.want = 1; yield from gather(c, me, 14); keys.say('held: he walks it, then throws it off'); keys.stage(1); yield from walked(c, me, G, 5, throw=True, keep=True); keys.stage(3); keys.let('heavy')
    def go():
        a = me.x; yield from (first, second, third)[level - 1](); me.want = 1; yield from me.settle(5); yield from back(c, me, a)
    return film(c, go())
def later_(n, fn):
    for _ in range(n): yield
    fn(); yield
def a_big(level):
    c = Stage(); me = Caller(c, 44, Y, level, 1.0); g = come(c, 126, 86, 18, big=True)
    def go():
        keys.say('fist and bite only crack it'); yield from me.stand(17); keys.stick(1); keys.tap('light'); yield from blow(c, me, 'side', [g], die=False, hold=7); yield from me.play(Key(B['ready'], 6, -15, 'both')); yield from me.settle(4); keys.tap('heavy'); keys.say('the wave stops at it and shoves it a furrow'); yield from wave(c, me, [g], k=.7, D=20, die=False); yield from me.settle(5)
        g.way = (me.x + 66, Y); g.speed = .6; keys.press('heavy', 2); keys.say('held: walked, the mouth never lets go'); yield from gather(c, me, 18); keys.stage(1); yield from walked(c, me, [g], 6, big=g); keys.let('heavy'); me.want = 1; yield from me.settle(6); yield from back(c, me, 30)
    return film(c, go())
def a_fight(level):
    c = Stage(); me = Caller(c, 50, Y, level, 1.0); g = come(c, 118, 88, 10)
    def go():
        keys.say('straight, heel, the air bites from beyond'); yield from me.stand(8); keys.stick(1); keys.tap('light'); yield from blow(c, me, 'side', [g], wait=4, hold=4); g1 = lone(c, me, 36, 13); yield from me.play(Key(B['ready'], 8)); keys.tap('light')
        yield from me.play(Key(B['load'], 4, -2, 'both')); me.blown = 1.2; yield from me.play(Key(B['heel'], 2, 5, 'line', 'F')); struck(c, me, g1, .5, 5.4, 16, False, 2, 1); yield from me.play(Key(B['heel'], 3, 1)); keys.tap('light'); keys.say('up after it, the hammer from above'); yield from plunge(c, me, g1)
        l = lone(c, me, -26, 11); b = come(c, 200, 118, 60, big=True); yield from me.settle(4); keys.say('one gets through: he gives ground, not way'); yield from me.stand(3); yield from taken(c, me, l); keys.stick(-1); keys.tap('light'); yield from blow(c, me, 'side', [l], wait=3, cost=.3); yield from me.play(Key(B['ready'], 5)); yield from me.dash(34 - me.x) if me.x > 44 else me.stand(1)
        yield from me.face(1); r = come(c, 206, 143, 24, Y - 6); keys.press('heavy', 3); keys.say('held: he gathers and walks the wave'); yield from gather(c, me, 6); keys.stage(1); b.way = None; yield from walked(c, me, [b, r], 4, throw=True, big=b); keys.stage(3); keys.let('heavy'); me.want = 1; yield from me.settle(5); yield from back(c, me, 50)
    return film(c, go(), cap=230)
def taken(c, me, l):                                 # the blow he takes: white one frame, upright he slides back, his heel digs in, he faces it
    f = 1 if l.x > me.x else -1; l.way = None; l.lean = .4 * f; l.x = me.x + f * 19; me.flash = 1; c.jolt = 3; spark(c, me, me.x + f * 8, me.y, 14, 4, -f); me.dir = 'right' if f > 0 else 'left'; me.blown = 1; me.want -= .1; lie(c, furrow(15, me.level), me.x - f * 16, me.y, 34, -f); p = B['ready'].but(view='right', lean=.2, near=(-11, -5), far=(12, -13), feet=((-17, 0), (6, 0)), head=(0, -1))
    yield from me.play(Key(p, 2, -8)); l.lean = 0; yield from me.play(Key(p, 4, -9)); c.dust(me.x - f * 14, me.y, 6, f)
SCENES = {k: v for k, v in list(globals().items()) if k in ('look', 'a_light', 'a_heavy', 'b_light', 'b_heavy', 'a_big', 'b_big', 'a_fight', 'b_fight')}
LEVELS = dict(a_big=(2,), b_big=(2,), a_fight=(3,), b_fight=(3,))
