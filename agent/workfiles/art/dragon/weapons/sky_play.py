# sky_play.py: chapter sky, the big foe (level 2) and the fight (level 3) of each set, out of the blows of sky_moves.py. used by sky.py only
from sky_moves import *
PLAY = {}; AT = {}
def play(level):
    def put(f): PLAY[f.__name__] = f; AT[f.__name__] = (level,); return f
    return put
def club(c, o, me, s=None, wait_=0):                # the ogre's own blow: it winds up, the club comes down where he stood
    def go_():
        yield from wait(wait_); o.held_ = True; o.pose = 'wind'; yield from wait(13); o.pose = 'hit'; x = o.x + 30 * o.f; c.thud(x, o.y + 2, 1.3); clods(c, x, o.y + 2, 14, 4, .8, 3); c.jolt = 3
        yield from wait(12); o.pose = None; o.held_ = False
    c.each.append(run_(go_()))
def comes(F, at, v=1.8):
    for f, q in zip(F, at): f.way = q; f.speed = v; f.lost = 0
def bitten(c, me, foe):                             # one gets through: he takes it and goes on
    me.struck(1 if foe.x < me.x else -1, 1.2); foe.vx = -2.4 if foe.x < me.x else 2.4; foe.stunned = 5
@play(2)
def a_big(L):
    c, me = start(L, 'a', 66, 126); s = Up(c, me); o = Ogre(c, 150, 122)
    def g():
        yield from enter(c, o, n=30); o.way = (118, 122); o.speed = .8; strip.say('the ogre'); yield from wait(22); club(c, o, me, wait_=2); yield from s.rise('its club goes up. so does he'); strip.say('it strikes where he was'); yield from s.gone(14)
        o.way = None; strip.say('his shadow goes round behind it'); yield from s.steer(110, 113, 14); yield from s.steer(158, 122, 16, fray=.2); strip.say('light up there: a wing in its back'); yield from a_wing(c, me, s, -1)
        o.dir = 'right'; o.pose = 'wind'; o.held_ = True; strip.say('it turns. he is not there any more'); yield from s.steer(120, 134, 14, fray=.4); o.pose = 'toss'; yield from s.steer(76, 126, 16, fray=.6); o.pose = None
        strip.say('let go: both fists in front of it'); yield from a_drop(c, me, s, L, wreck=0, long=10); o.dir = 'left'; o.x = max(o.x, 118); strip.tap('light'); strip.say('and the next light, while it reels'); yield from a_slabs(c, me, L, 7, 12); yield from over(c, me, 66, 126)
    return film(c, g(), 280)
@play(2)
def b_big(L):
    c, me = start(L, 'b', 66, 126); s = Up(c, me); o = Ogre(c, 150, 122)
    def g():
        yield from enter(c, o, n=30); o.way = (116, 122); o.speed = .8; strip.say('the ogre'); yield from wait(20); strip.tap('light'); strip.say('light: the edge across its legs'); yield from b_near(c, me, L, 1.2)
        club(c, o, me, wait_=0); yield from s.rise('its club goes up. so does he'); strip.say('it strikes where he was'); yield from s.gone(8); yield from b_soar(c, me, s, 44, 128, 22, first=True)
        strip.say('light up there: right past its knees'); yield from b_dive(c, me, s, L, [o], 164, 14); o.x = min(o.x, 116); o.dir = 'right'; o.held_ = True; o.pose = 'wind'; strip.say('he must climb before the next'); yield from b_soar(c, me, s, 160, 128, 14, fray=.3, d=0); o.pose = 'toss'
        strip.say('and back again'); yield from b_dive(c, me, s, L, [o], 48, 14); o.pose = None; o.dir = 'left'; o.held_ = False; yield from b_soar(c, me, s, 64, 126, 12, fray=.5); strip.say('let go: edge first, and it is down'); yield from b_drop(c, me, s, L, wreck=12); yield from over(c, me, 66, 126)
    return film(c, g(), 280)
@play(2)
def c_big(L):
    c, me = start(L, 'c', 54, 126); s = Up(c, me); o = Ogre(c, 150, 122); Q = []; far = Cross(c, me, s)
    def g():
        yield from enter(c, o, n=30); o.way = (112, 122); o.speed = .6; strip.tap('light'); strip.say('the ogre wears what he looses'); yield from c_snap(c, me, Q, (o, (128, 131), o)); strip.tap('light'); yield from c_fan(c, me, Q, (o, (142, 114), o, (120, 134)), 7)
        yield from me.play(Key(sky.POSES['c'][0], 4, how='both')); club(c, o, me, wait_=0); yield from s.rise('its club goes up. so does he'); strip.say('it strikes where he was'); far.on = True; me.short = [6, 6]; yield from s.gone(14); yield from s.steer(108, 122, 18, fray=.1)
        strip.say('light up there: more of them'); rain(c, me, s, Q, [o], ((4, -4), (-18, 8), (6, 4), (22, 7)), far); yield from s.steer(110, 122, 16, fray=.25); yield from s.steer(64, 126, 14, fray=.4)
        strip.say('let go: first the feathers, then the bird'); yield from c_drop(c, me, s, L, far); yield from c_burst(c, me, Q, 90, gap=2, hard=1.2); c_under(Q, c); yield from over(c, me, 54, 126)
    return film(c, g(), 280)
@play(3)
def a_fight(L):
    c, me = start(L, 'a', 92, 126); s = Up(c, me); A, B = Foe(c, 146, 124), Foe(c, 164, 130); C, D = Foe(c, -16, 122), Foe(c, -30, 129); N = [Foe(c, 216, 119), Foe(c, 232, 128), Foe(c, 250, 123, big=True)]
    def g():
        strip.say('from both sides'); comes((C, D), ((66, 124), (50, 129)), 1.7); yield from enter(c, A, B, n=20); comes((A, B), ((138, 124), (154, 129)), 1.2); strip.tap('light'); strip.say('one fist'); yield from a_fist(c, me, 1.4)
        strip.say('one gets at his flank'); bitten(c, me, C); strip.tap('light'); yield from a_paddle(c, me, L, 1.2, 4); me.dir = 'left'; C.way = (me.x - 42, 125); D.way = (me.x - 56, 129); strip.tap('light'); strip.say('round, and both fists'); yield from a_slabs(c, me, L, 7, 4)
        me.dir = 'right'; look_about(N, c); comes(N, ((106, 119), (124, 128), (152, 123)), 2.4); yield from s.rise('heavy held: up'); strip.say('they come to where he was'); yield from s.gone(8, -10); yield from s.steer(70, 112, 12); strip.say('light up there: a wing comes down'); s.y = 118; yield from a_wing(c, me, s, 1, 0, 30)
        strip.say('his shadow slips round them'); comes(N, ((118, 120), (134, 127), (150, 123)), 1.); yield from s.steer(60, 132, 10, fray=.3); yield from s.steer(76, 125, 10, fray=.5); strip.say('let go: the split runs under them all'); yield from a_drop(c, me, s, L, wreck=0, long=16)
        strip.press('light'); strip.say('and he walks it home'); yield from a_walk(c, me, L, 3, 14, 5); strip.let('light'); yield from over(c, me, 92, 126)
    return film(c, g(), 300)
@play(3)
def b_fight(L):
    c, me = start(L, 'b', 100, 124); s = Up(c, me); A, B = Foe(c, 148, 122), Foe(c, 166, 127); C = Foe(c, -16, 124); N = [Foe(c, -14, 117), Foe(c, -30, 121), Foe(c, -46, 116), Foe(c, 214, 130), Foe(c, 230, 127)]; Z = Foe(c, 250, 123, big=True)
    def g():
        strip.say('from both sides'); comes((C,), ((62, 126),), 1.5); yield from enter(c, A, B, n=20); strip.tap('light'); strip.say('one pass of the edge'); yield from b_near(c, me, L, 1.6, 4); strip.say('one gets at his flank'); C.way = (me.x - 26, 125); C.speed = 2.4; yield from wait(5); bitten(c, me, C)
        strip.tap('light'); strip.say('the low turn, all round him'); yield from b_turn(c, me, L, 4); look_about(N, c); comes(N, ((86, 117), (70, 121), (54, 116), (142, 130), (158, 127)), 2.2); yield from s.rise('heavy held: up'); yield from s.gone(8); strip.say('he hangs over them'); yield from b_soar(c, me, s, 38, 119, 26, first=True)
        strip.say('light up there: one lane'); yield from b_dive(c, me, s, L, N[:3], 146, 14, False, 4); strip.say('round low, and the other lane'); yield from b_low(c, me, s, 8, 9); yield from b_dive(c, me, s, L, N[3:], 52, 13, True, 4, False); comes((Z,), ((146, 123),), 3.); strip.say('up. one is left'); yield from b_soar(c, me, s, 76, 123, 16, fray=.4); yield from b_soar(c, me, s, 100, 123, 10, fray=.55)
        strip.say('let go: down he comes, edge first'); yield from b_drop(c, me, s, L, wreck=0); strip.tap('light'); strip.say('and once more through it'); yield from b_near(c, me, L, 1.6, 12); yield from over(c, me, 100, 124)
    return film(c, g(), 300)
@play(3)
def c_fight(L):
    c, me = start(L, 'c', 92, 124); s = Up(c, me); Q = []; far = Cross(c, me, s); A, B = Foe(c, 150, 121), Foe(c, 166, 129); C, D = Foe(c, -30, 122), Foe(c, -46, 128); Z = Foe(c, 226, 124, big=True); N = [Foe(c, 214, 119), Foe(c, 240, 130)]
    def g():
        strip.say('from both sides'); comes((C, D), ((20, 122), (4, 128)), 1.2); yield from enter(c, A, B, n=20); comes((A, B), ((138, 121), (152, 129)), .5); strip.tap('light'); strip.say('three quills'); yield from c_snap(c, me, Q, (A, (146, 114), B), n=6); strip.tap('light'); strip.say('three more'); yield from c_snap(c, me, Q, (A, (132, 132), B), True, 6)
        strip.press('light'); strip.say('held: the coat stands up. they touch it'); comes((C, D), ((me.x, 123), (me.x, 127)), 3.); comes((Z, *N), ((158, 124), (142, 118), (172, 130)), 1.2); yield from c_coat(c, me, 26); strip.let('light')
        yield from s.rise('heavy held: up'); look_about([f for f in c.foes if not f.hidden], c); far.on = True; me.short = [6, 6]; strip.say('a black cross, far up'); yield from s.gone(8); yield from s.steer(120, 112, 12); yield from s.steer(146, 122, 12, fray=.12); F = [A, B, Z, *N]
        strip.say('light up there: quills rain'); rain(c, me, s, Q, F, ((-6, -3), (-22, 8), (6, 4), (24, 7), (12, 2), (-14, -6)), far); yield from s.steer(150, 122, 16, fray=.3); yield from s.steer(100, 124, 14, fray=.45)
        strip.say('let go: first the feathers, then the bird'); yield from c_drop(c, me, s, L, far); yield from c_burst(c, me, Q, 100, gap=1); yield from hold_(me, 3); c_under(Q, c); yield from over(c, me, 92, 124)
    return film(c, g(), 300)
