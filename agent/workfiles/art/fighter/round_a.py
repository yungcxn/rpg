# round_a.py: set a, Turned Aside: look, a_light, a_heavy, a_big, a_fight. "I hit nobody. They hit each other."
# levels of a_light: 1 one is turned and leaves where the stick points | 2 shots too, and out all four ways | 3 three on it at once. a_heavy: 1 one is given back | 2 three wound up, given back in one | 3 the land goes with it, the ring lifts them
from round_turn import *
def look(level):
    c, me = begin(level, 52, 80, Stage)
    def go():
        keys.say(('he stands: chalk where his heel went round', 'water comes up out of the grass round him', 'a black flood with stones and leaves in it')[level - 1]); yield from me.stand(16); me.open(); [me.born(290) for _ in range(level - 1)]; [(setattr(q, 'low', True), setattr(q, 'r', (27, 36, 44)[q.k]), setattr(q, 'long', (215, 150, 100)[q.k])) for q in me.runs if level == 3]; me.sector = 'right'; yield from c.hold(26); me.drop(); yield from me.settle(); yield from me.stand(2)
        keys.stick(1); yield from me.go(22, pose=WALK); yield from me.go(38, 2.4, run=True, pose=GO); me.p = me.rest; yield from me.stand(3); keys.stick(-1); keys.say('the slip: the band runs under him'); yield from me.dash(-60 + 0, 10); keys.stick()
        yield
    return film(c, go(), 20, 140)
def done(c, *L):                                      # wait till these are gone
    for _ in range(60):
        if all(f.hidden for f in L): return
        yield
def point(me, out): me.out = out; keys.stick(*WAY[out])
def a_light(level):
    c, me = begin(level, (82, 80, 86)[level - 1]); H = c.hold; X, Y = me.x, me.y
    def one():                                       # once and a half round him, past his back; then taps: it rolls over its own shell into the next
        a, b = come(c, 178, X, 36), come(c, -10, 28, 48); keys.say('he waits: who runs in goes round him'); yield from me.stand(12); point(me, 'left'); keys.press('light', 1); me.open(); me.turns = 1; yield from until(lambda: me.turned); keys.stage(1); yield from done(c, a, b); keys.let('light'); me.drop(); me.turned = 0; keys.stick(); yield from me.settle()
        d, e = come(c, 190, X + 33, 17), come(c, 206, X + 80, 20); keys.say('a tap: over its own shell, into the next'); yield from me.stand(13); yield from tap(c, me, d, 'push', post=9); yield from me.settle(6)
        f, g = come(c, -20, X - 33, 15), come(c, -34, X - 68, 16); yield from me.stand(8); me.dir = 'left'; yield from me.stand(3); yield from tap(c, me, f, 'cross', post=9); yield from me.settle(6); yield from done(c, e, g); me.dir = 'right'
    def two():                                       # shots too, and out wherever the stick points
        a, b = come(c, 178, X, 20), come(c, -6, 50, 40, y=44); keys.say('held: it leaves where the stick points'); yield from me.stand(6); point(me, 'up'); keys.press('light', 2); me.open(); yield from until(lambda: me.turned); keys.stage(1); point(me, 'right'); yield from done(c, b)
        keys.say('shots swim round him like the rest'); g = come(c, 192, X + 62, 14); Shot(c, -14, Y, 5.5); yield from until(lambda: me.turned > 1); keys.stage(2); yield from done(c, g); keys.let('light'); me.drop(); me.turned = 0
        keys.stick(); keys.say('taps: palm, back hand, and low'); L = [come(c, 190, X + 33, 14), come(c, 210, X + 80, 17)]; yield from me.settle(); yield from me.stand(6); yield from tap(c, me, L[0], 'push', post=5, wait=4); M, N = come(c, -30, X - 33, 14), come(c, -46, X - 68, 18); yield from me.play(Key(S['right'], 7, 0, 'both')); me.dir = 'left'; yield from me.play(Key(S['right'], 2, 0, 'out'))
        yield from tap(c, me, M, 'cross', wait=5, post=5); q, r = come(c, 190, me.x + 33, 14), come(c, 210, X + 80, 18); yield from me.play(Key(S['right'], 7, 0, 'both')); me.dir = 'right'; yield from me.play(Key(S['right'], 3, 0, 'both')); yield from tap(c, me, q, 'low', wait=5, v=3.8, n=11, post=9); yield from me.settle(6)
    def three():                                     # three on it at once, let off one by one
        keys.say('held: three of them on it at once'); L = [come(c, 186, X, 24), come(c, -34, X, 32), come(c, 226, X, 36)]; B = [come(c, -30, 22, 46), come(c, 210, 152, 54)]; yield from me.stand(8); point(me, 'right'); keys.press('light', 3); me.open(); me.keep = True; me.hoard = 3
        yield from H(28); keys.stage(1); yield from H(9); keys.stage(2); keys.say('let go one by one, each into the next'); yield from H(5); keys.stage(3); loose(me, 0, 'left'); point(me, 'left'); yield from H(9); loose(me, 0, 'up'); point(me, 'up'); yield from H(9); loose(me, 0, 'right'); point(me, 'right'); yield from done(c, *L, *B)
        keys.let('light'); me.hoard = 0; me.drop(); me.turned = 0; keys.stick(); yield from me.settle(); a, b = come(c, 184, X + 33, 13), come(c, 204, X + 74, 18); keys.say('and a tap sends the last ones on'); yield from me.stand(9); yield from tap(c, me, a, 'low', v=3.8, n=11, post=6)
        d, e = come(c, -30, X - 32, 16), come(c, -46, X - 70, 18); yield from me.play(Key(S['right'], 8, 0, 'both')); me.dir = 'left'; yield from me.play(Key(S['right'], 3, 0, 'both')); yield from tap(c, me, d, 'rise', wait=6, v=1.9, n=14, post=9, hop=24); yield from me.settle(); yield from done(c, d, e); me.dir = 'right'
    return quiet(c, (one, two, three)[level - 1]())
def a_heavy(level):
    c, me = begin(level, (72, 80, 74)[level - 1]); H = c.hold; X, Y = me.x, me.y
    def turned(n, w=-1, T=20, gap=9): return [come(c, X + w * (100 + i * gap * 5), X, T + i * gap) for i in range(n)]
    def one():
        L = turned(1, 1, T=26); b = come(c, -20, X - 48, 40); keys.say('one is turned: one band runs round him'); yield from me.stand(8); point(me, 'left'); keys.press('light'); me.open(); yield from done(c, *L); keys.let('light'); me.guard = False; keys.stick(1)
        d, e = come(c, 184, X + 42, 16), come(c, 206, X + 58, 20, y=Y - 9); keys.say('heavy: he gives it back in one shove'); yield from me.play(Key(S['right'], 12, 0, 'both')); yield from shove(c, me); yield from me.settle(8); yield from done(c, d, e)
        a, b = come(c, 196, X + 42, 27), come(c, -56, X - 42, 36, y=Y + 3); keys.stick(); keys.say('held: he turns the ring, once round'); yield from me.stand(16); on, R = yield from sweep(c, me, [a, b], 1.0); let_go(c, me, on, R); yield from me.play(Key(S['wide'], 4, 0, 'out')); yield from me.settle(8)
    def two():
        L = turned(2, T=18, gap=11); b = [come(c, 196, X + 62, 38), come(c, 236, X + 62, 58)]; keys.say('each one turned is a band more'); yield from me.stand(6); point(me, 'right'); keys.press('light', 2); me.open()
        for i, f in enumerate(L): yield from until(lambda i=i: me.turned > i); keys.stage(i + 1)
        yield from done(c, *b); keys.let('light'); me.guard = False; me.sector = None; d = [come(c, 190, X + 48, 18), come(c, -40, X - 50, 32, y=Y + 3), come(c, 210, X + 62, 22, y=Y - 10)]; keys.say('heavy: there and back, past him'); yield from me.play(Key(S['right'], 12, 0, 'both')); yield from there_back(c, me, X=60, behind=62); yield from me.settle(8); yield from done(c, *d); me.dir = 'right'
        a, e = come(c, 204, me.x + 42, 27), come(c, -60, me.x - 42, 38, y=Y - 4); keys.stick(); keys.say('held: the ring goes round and takes them'); yield from me.stand(16); on, R = yield from sweep(c, me, [a, e], 1.0, stages=2); b = come(c, -34, me.x - 40, 8, y=Y + 3); keys.say('and the second turn against the first')
        yield from against(c, me, on, R, b); yield from me.play(Key(S['front'].but(sink=-4), 3, 0, 'out'), Key(S['wide'], 9, 0, 'both')); yield from me.settle(8)
    def three():
        L = turned(3, 1, T=18, gap=10); b = [come(c, -30, 22, 40)]; keys.say('stones and leaves go round with them'); yield from me.stand(4); point(me, 'left'); keys.press('light', 3); me.open()
        for i, f in enumerate(L): yield from until(lambda i=i: me.turned > i); keys.stage(i + 1)
        keys.stick(1); yield from done(c, *L, *b); d = [come(c, 186 + i * 18, X + 46 + i * 15, 15 + i, y=Y + (0, -11, 8)[i]) for i in range(3)]; keys.let('light'); me.guard = False; keys.say('and the land is given back with them'); yield from me.play(Key(S['right'], 10, 0, 'both')); yield from shove(c, me, wait=8, lift=1.25); yield from me.settle(8); yield from done(c, *d)
        d = [come(c, 200, X + 42, 26), come(c, -50, X - 42, 34), come(c, 250, X + 42, 42, y=Y + 6), come(c, -90, X - 40, 50, y=Y - 7)]; keys.stick(); keys.say('held: it lifts them off the grass'); yield from me.stand(15); on, R = yield from sweep(c, me, d, 3.0, stages=3, high=18); keys.say('let go'); let_go(c, me, on, R); c.jolt = 4; yield from me.play(Key(S['wide'], 4, 0, 'out')); yield from me.settle(8)
    return quiet(c, (one, two, three)[level - 1]())
def a_big(level):                                    # it can not be thrown: its own run goes past him on the band, into its friends, and leaves its back to him
    c, me = begin(level, 84, 70); H = c.hold; X, Y = me.x, me.y
    def go():
        b = come(c, 206, X, 40, big=True); a = come(c, -14, X - 68, 34); keys.say('it can not be thrown: its run goes round him'); yield from me.stand(10); point(me, 'left'); keys.press('light', 2); me.open(); yield from until(lambda: me.turned); keys.stage(1); yield from H(16)
        me.guard = False; me.dir = 'left'; keys.say('no palm moves it'); yield from me.play(Key(S['right'].but(lean=.1, near=(-13, -10), far=(8, -13)), 9, me.x - b.x - b.w - 23, 'both'), Key(S['push'], 2, 4, 'snap', 'n')); put(c, lambda i: dent(level, i, 7) if i < 4 else {}, b.x + b.w + 2, Y + 2, 20, 15, 5, -1); halt(c, 1); yield
        yield from me.play(Key(S['push'].but(lean=.14), 9, 0), Key(S['right'], 8, me.x - X + 8, 'both')); me.dir = 'right'; b.stunned = 0; me.sector = 'left'; me.open()
        keys.say('it turns and comes again: a band more'); point(me, 'right'); b.stunned = 0; b.dir = 'right'; b.way = (me.x, Y); b.speed = 2.6; yield from until(lambda: me.turned > 1); keys.stage(2); keys.let('light'); me.guard = False; b.way = None
        keys.say('its back is to him: all its runs given back'); yield from me.play(Key(S['right'], 5, 0, 'both')); yield from shove(c, me, w=1, wait=9); yield from me.settle(8); keys.stick(); yield from done(c, a, b); yield from H(6)
    return quiet(c, go())
def a_fight(level):
    c, me = begin(level, 92, 71); H = c.hold; X, Y = me.x, me.y
    def go():
        a, b, d = come(c, 186, X, 22), come(c, -14, X - 58, 26), come(c, 230, X + 58, 44); keys.say('he stands, and lets them come'); yield from me.stand(5); point(me, 'left'); keys.press('light', 3); me.open(); yield from until(lambda: me.turned); keys.stage(1); point(me, 'right'); Shot(c, 0, Y, 6); yield from until(lambda: me.turned > 1); keys.stage(2)
        keys.let('light'); me.guard = False; keys.stick(); me.drop(); e, g = come(c, 192, X + 35, 8), come(c, 214, X + 62, 12); keys.say('a palm under it, and once more in the air'); yield from me.play(Key(S['right'], 5, 0, 'both')); h = come(c, -30, me.x - 36, 30); yield from launch(c, me, e)
        me.dir = 'left'; keys.say('a palm too early: that one gets through'); h.way = lambda: (me.x - 24, me.y); h.speed = 4; yield from until(lambda: h.x > me.x - 62); keys.tap('light'); yield from me.play(Key(S['push'].but(near=(17, -12)), 3, 0, 'snap', 'n'), Key(S['push'], 2, 0)); h.speed = 7; yield from until(lambda: h.x > me.x - 28); yield from hurt(c, me, h, 9); me.dir = 'right'; me.turned = 0; h.way = (18, Y); h.speed = 3.4; h.stunned = 0; h.grip = None
        big = come(c, 200, me.x, 22, big=True); yield from me.play(Key(S['right'], 4, X - me.x, 'both')); point(me, 'left'); keys.press('light', 2); keys.say('the big one goes round, over its own'); me.open(); yield from until(lambda: me.turned); keys.stage(2); L = [come(c, 200, me.x + 42, 12, y=Y - 5), come(c, 216, me.x + 42, 21, y=Y + 6), come(c, 236, me.x + 42, 30, y=Y - 3)]; yield from H(3)
        keys.let('light'); me.guard = False; big.way = None; big.done = True; keys.stick(); keys.say('then he turns the ring itself'); on, R = yield from sweep(c, me, L, 1.25, stages=3, high=10, top=23); keys.say('and lets them go at it, one by one'); keys.stick(-1); yield from at_it(c, me, on, R, big, slow=30); keys.stick(); yield from me.settle(4); me.dir = 'right'
    return quiet(c, go(), 230)
def launch(c, me, f):                               # the one that is thrown up: a palm under it, it hangs; the other palm meets it in the air and it goes into the next
    keys.tap('light'); yield from me.play(Key(S['low'].but(near=(4, 2), sink=-2), 5, 0, 'both')); q = S['rise'].near; yield from me.play(Key(S['rise'], 2, clamp(f.x - me.x - f.w - q[0] + 1, -8, 12), 'snap', 'n')); f.hit(0, 0, 0, 40, size=.6, scrap=False); f.tok = object(); f.grip = True; f.way = None; put(c, lambda i: {(y, -x): v for (x, y), v in dent(me.level, i, 8).items()} if i < 4 else {}, f.x, me.y + 2, 3, 15, 5); sods(c, f.x, me.y, 1, 5); halt(c, 2); yield
    up = S['rise'].but(near=(17, -24), sink=-10)
    for i in range(9): f.lift = 20 * EASE['out']((i + 1) / 9); f.turn = -360 * EASE['out']((i + 1) / 9); me.p = me.p.mix(up if i < 4 else S['right'].but(lean=-.08, near=(-12, -14), far=(10, -18)), .5); yield
    keys.tap('light'); hi = S['push'].but(near=(19, -21), lean=.12, sink=-10); yield from me.play(Key(hi, 2, clamp(f.x - me.x - f.w - 18, -6, 8), 'snap', 'n')); f.hit(0, 0, 0, 40, size=.5, scrap=False); press_(c, me.level, me.x + 22, me.y, 29, 1); halt(c, 2); yield; yield; l0 = f.lift
    def g():
        T = [o for o in c.foes if o is not f and not o.hidden and not o.grip and 0 < o.x - f.x < 60]; o = T[0]; x0 = f.x
        for i in range(8): k = (i + 1) / 8; f.x = lerp(x0, o.x - 9, k); f.lift = lerp(l0, 7, k * k); f.turn += 22; yield
        burst(c, 'row', me.level, o.x - 5, me.y, 12); halt(c, 2); toss(c, o, 2.2, 3.4, 16); yield; yield; toss(c, f, .5, 3, 13)
    c.go(g()); yield from me.play(Key(hi, 7, 0, 'out'))
def until(fn):
    for _ in range(70):
        if fn(): return
        yield
SCENES = dict(look=look, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight)
