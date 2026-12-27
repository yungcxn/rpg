# kindle_heavy.py: the three heavies' clips. a Up With It: up on the ball, it comes down in pieces round him | b Round With It: he flies across on a heel of
# fire | c Down With It: into the ground, up again where the foes stand. each tapped, then held; a level opens another deed, not more of the same fire
from kindle_moves import *
TOP = {1: 1, 2: 3, 3: 5}
def held_(me, mode, top, till, hold=6): me.load(mode, top); yield from me.till(till, hold); letgo(me)
def a_heavy(L): return (a1, a2, a3)[L - 1]()
def a1():                                            # up, three pieces come down; held: higher, four, one on the foe that waited beyond
    c = Field(); me = Hero(c, 62, 86, 1); a = meat(c, 124, 86, lambda: (85, 86), .9)
    def go():
        yield from me.stand(12); keys.say('tap: up with it'); yield from me.wait(16); tapped(me); yield from me.gather('a', 1, 7); yield from rise(c, me, ((-26, 1, 0, 3), (24, 2, 1, -2), (40, 1, 2, 3))); keys.say('it comes down in pieces'); yield from ending_(me, 16)
        b = meat(c, 180, 86, lambda: (116, 86), 1.6); keys.say('held: lower, then higher'); yield from held_(me, 'a', 1, 1, 18); yield from rise(c, me, ((-34, 2, 0, 3), (-18, 1, 1, -3), (26, 1, 2, 4), (46, 3, 0, 0)), 24); keys.say('beside him it is still raining'); yield from ending_(me, 14); yield from ending(me, 20)
    return c.film(go(), n=186)
def ending_(me, n): me.kindle(); yield from me.settle(); yield from me.stand(n)
def a2():                                            # from both sides: up to the left, then three loads, the second palm, rain on both
    c = Field(); me = Hero(c, 92, 86, 2); a = meat(c, 40, 86, lambda: (me.x - 23, 86), 1.1)
    def go():
        yield from me.stand(4); keys.stick(1); yield from me.walk(10); me.dir = 'left'; keys.stick(-1); keys.say('it goes where he faces'); yield from me.wait(5); keys.stick(); tapped(me); yield from me.gather('a', 1, 5); yield from rise(c, me, ((-24, 2, 0, 2), (-42, 1, 1, -3), (20, 1, 1, 3), (36, 2, 2, -2)), 18); keys.say('both sides'); me.kindle(); yield from me.wait(4)
        meat(c, -6, 86, lambda: (me.x - 40, 86), 1.7); meat(c, 182, 86, lambda: (me.x + 25, 86), 1.7); b = meat(c, 206, 86, lambda: (me.x + 49, 86), 1.7); me.dir = 'right'; keys.say('held: three stages'); yield from held_(me, 'a', 3, 3, 8); keys.say('the other palm hits it again')
        yield from rise(c, me, ((-40, 3, 0, 0), (-24, 1, 2, 4), (-58, 1, 1, -3), (20, 1, 3, 4), (46, 3, 1, 0), (32, 2, 0, -4), (60, 2, 2, 3)), 12, True); me.kindle(); yield from me.wait(20); yield from ending(me, 22)
    return c.film(go(), n=192)
def a3():                                            # it does not break up there where one sees it: it is gone, he lands and waits, then the sky comes down on all of them
    c = Field(); me = Hero(c, 40, 86, 3); a = meat(c, 84, 86, lambda: (84, 86), .5); d = meat(c, 176, 86, lambda: (150, 86), .4)
    def go():
        yield from me.stand(6); keys.say('low through, then up'); keys.stick(1); yield from me.slip(26); keys.stick(); tapped(me); yield from me.gather('a', 1, 4); yield from rise(c, me, ((-22, 2, 0, 3), (30, 2, 2, -3), (-36, 1, 1, -2), (44, 1, 1, 4), (22, 1, 3, 2)), 18); me.kindle(); yield from me.wait(3)
        x = 88; [meat(c, x0, 86 + y, (lambda dx=dx, y=y: (x + dx, 86 + y)), v) for x0, dx, y, v in ((-8, -30, 0, 1.0), (-34, -54, 3, 1.1), (200, 52, 3, 1.2))]; d.way = lambda: (x + 25, 86); d.speed = .8
        keys.say('held: five stages'); me.load('a', 5); keys.stick(1); yield from me.till(2, 3); keys.stick(); yield from me.till(5, 12); letgo(me); keys.say('and it is gone'); D = ((-30, 3, 7, 0), (52, 3, 3, 2), (-14, 1, 0, 6), (16, 1, 9, 6), (-54, 3, 0, 2), (34, 2, 12, -4), (-42, 2, 14, -5), (66, 2, 6, -3), (-66, 1, 11, 5), (22, 2, 16, -5))
        yield from rise(c, me, D, 60, False, 15); me.gear.load = None; me.mode = None; keys.say(); yield from me.play(Key(CALM, 6, 0, 'both')); keys.say('then the sky comes down'); yield from me.play(Key(CALM.but(near=(-14, -10), far=(14, -10)), 14, 0, 'both'), Key(CALM, 30, 0, 'both')); yield from ending(me, 22)
    return c.film(go(), n=208)
def b_heavy(L): return (b1, b2, b3)[L - 1]()
def b1():                                            # one turn and a half across; held: twice as far
    c = Field(); me = Hero(c, 36, 66, 1); a = meat(c, 96, 66, lambda: (82, 66), .5)
    def go():
        yield from me.stand(12); keys.say('tap: round with it'); yield from me.wait(8); tapped(me); keys.stick(1); yield from me.gather('b', 1, 7); yield from whirl(c, me, [(34, 0, 13)]); keys.stick(); keys.say('across, on a burning heel'); yield from ending_(me, 16)
        me.dir = 'left'; meat(c, 22, 66, lambda: (46, 66), .8); meat(c, 0, 66, lambda: (30, 66), .6); keys.say('held: he flies further'); yield from me.wait(4); yield from held_(me, 'b', 1, 1, 16); keys.stick(-1); yield from whirl(c, me, [(-44, 0, 22)], power=.7); keys.stick(); yield from ending_(me, 6); me.dir = 'right'; yield from ending(me, 22)
    return c.film(go(), n=178)
def b2():                                            # out of the run; held: the stick bends his way, down round one, up into the next
    c = Field(); me = Hero(c, 20, 58, 2); a = meat(c, 84, 58, lambda: (78, 58), .3)
    def go():
        yield from me.stand(4); keys.say('out of the run'); keys.stick(1); yield from me.walk(24, 2.6, True); tapped(me); yield from me.gather('b', 1, 4); yield from whirl(c, me, [(42, 0, 13)]); keys.stick(); me.kindle(); yield from me.wait(4)
        me.dir = 'left'; meat(c, -4, 80, lambda: (80, 80), 1.9); meat(c, -10, 40, lambda: (46, 44), 1.3); meat(c, -30, 62, lambda: (22, 60), .95); keys.say('held: three stages'); me.load('b', 3); keys.stick(1); yield from me.walk(28, turn=False); keys.stick(); yield from me.till(3, 9); letgo(me); keys.say('the stick bends his way'); keys.stick(-1, 1)
        for j, _ in enumerate(whirl(c, me, [(-26, 22, 10), (-30, -34, 13), (-22, 14, 11)], per=8, power=.7)): keys.stick(-1, (1, -1, 1)[0 if j < 10 else 1 if j < 23 else 2]) if j in (10, 23) else None; yield
        keys.stick(); yield from ending_(me, 6); me.dir = 'right'; keys.stick(1); keys.say(); yield from me.walk(16); keys.stick(); yield from ending(me, 20)
    return c.film(go(), n=196)
def b3():                                            # shut in: it clears both sides; held: there, back, and the last turn kicks it off his heel through one into the next
    c = Field(); me = Hero(c, 84, 66, 3); a = meat(c, 128, 66, lambda: (me.x + 24, 66), .9); b = meat(c, 40, 66, lambda: (me.x - 24, 66), .9)
    def go():
        yield from me.stand(8); keys.say('shut in'); yield from me.wait(8); tapped(me); yield from me.gather('b', 1, 4); yield from whirl(c, me, [(7, 0, 15)], per=7); me.kindle(); yield from me.wait(3)
        meat(c, 184, 66, lambda: (134, 66), 1.0); keys.say('held: five stages'); me.load('b', 5); keys.stick(-1); yield from me.till(3, 6); keys.stick(); meat(c, 206, 66, lambda: (146, 66), 1.0); meat(c, -8, 66, lambda: (42, 66), 1.1); yield from me.till(5, 11); letgo(me); keys.say('there'); keys.stick(1); w = whirl(c, me, [(44, 0, 17), (-68, 0, 23), (12, 0, 10)], 10, 7, True, .7)
        for j, _ in enumerate(w):
            if j == 17: keys.stick(-1); keys.say('and back')
            if j == 18: meat(c, 196, 66, lambda: (122, 66), 2.0); meat(c, 226, 66, lambda: (150, 66), 2.0)
            if j == 40: keys.stick(1); keys.say('the last turn lets it go')
            yield
        keys.stick(); me.kindle(); yield from me.wait(10); yield from ending(me, 30)
    return c.film(go(), n=212)
def c_heavy(L): return (c1, c2, c3)[L - 1]()
def c1():                                            # one fire; held: his palm stays down, the ball runs on
    c = Field(); me = Hero(c, 32, 74, 1); a = meat(c, 104, 74, lambda: (90, 74), .4)
    def go():
        yield from me.stand(12); keys.say('tap: down with it'); yield from me.wait(4); tapped(me); yield from me.gather('c', 1, 7); yield from slam(c, me, ((30, 26),)); keys.say('it comes up further on'); yield from me.play(Key(KNEEL, 12)); yield from risen(c, me); yield from ending_(me, 8)
        meat(c, 184, 74, lambda: (134, 74), 1.1); keys.say('held: it stays under there'); yield from me.gather('c', 1, 7); m = yield from slam(c, me, ((74, 36),), False); me.mode = 'c'; me.t0 = c.t; me.top = 1; keys.press('heavy', 1); yield from me.till(1, 24); letgo(me); m.let(); keys.say('until he lets it'); yield from risen(c, me, 8); yield from ending(me, 28)
    return c.film(go(), n=172)
def under_(c, me, stops, top, till, hold):          # held: in it goes, a stage is another place where the ground lights up
    keys.press('heavy', top); yield from me.gather('c', me.stage or 1, 6); m = yield from slam(c, me, stops, False); me.stage = 0; me.mode = 'c'; me.t0 = c.t; me.top = top; yield from me.till(till, hold); letgo(me); return m
def c2():                                            # he gives ground first; three walk away from him; held: three wait, then all at once
    c = Field(); me = Hero(c, 70, 74, 2); a = meat(c, 118, 74, lambda: (me.x + 26, 74), .8); b = meat(c, 178, 74, lambda: (118, 74), .7)
    def go():
        yield from me.stand(6); keys.say('back, and down with it'); yield from me.wait(4); keys.stick(-1); yield from me.slip(-42); keys.stick(); a.way = lambda: (74, 74); tapped(me); yield from me.gather('c', 1, 5); yield from slam(c, me, ((24, 18), (49, 26), (74, 34))); keys.say('three, one after the other'); yield from me.play(Key(KNEEL, 22)); yield from risen(c, me); me.kindle(); yield from me.wait(4)
        for x0, x1, v in ((180, 84, 1.9), (204, 112, 1.9), (228, 140, 1.9)): meat(c, x0, 74, (lambda x1=x1: (x1, 74)), v)
        keys.say('held: three places wait'); m = yield from under_(c, me, ((34, 30), (62, 40), (90, 26)), 3, 3, 14); keys.say('all at once'); m.let(); yield from risen(c, me, 10); yield from ending(me, 28)
    return c.film(go(), n=196)
def c3():                                            # five walk; held: it runs out to both sides of him, the field goes quiet, five fires stand
    c = Field(); me = Hero(c, 26, 76, 3); a = meat(c, 92, 76, lambda: (80, 76), .3); b = meat(c, 150, 76, lambda: (126, 76), .3)
    def go():
        yield from me.stand(6); keys.say('five walk away from him'); tapped(me); yield from me.gather('c', 1, 6); yield from slam(c, me, ((14, 14), (34, 24), (55, 18), (76, 32), (98, 22))); yield from me.play(Key(KNEEL, 24)); yield from risen(c, me, 2); keys.stick(1); yield from me.walk(18); yield from me.walk(28, 2.6, True); keys.stick()
        for x0, x1, y, v in ((-6, 34, 0, .9), (-34, 14, 2, 1.4), (184, 114, 0, 1.5), (206, 138, 1, 1.9)): meat(c, x0, 76 + y, (lambda x1=x1, y=y: (x1, 76 + y)), v)
        keys.say('held: it runs both ways'); m = yield from under_(c, me, ((22, 40), (-56, 32), (46, 30), (-80, 22), (66, 20)), 5, 5, 6); me.p = me.p.but(sink=4)
        keys.say('five places wait'); yield from me.play(Key(KNEEL.but(sink=4, lean=.16, head=(0, 0)), 9)); keys.say('all at once'); m.let(); c.jolt = 7; yield from risen(c, me, 14); yield from ending(me, 26)
    return c.film(go(), n=208)
def a_big(L):                                        # it does not go up; what comes down finds it
    c = Field(); me = Hero(c, 66, 86, L); g = meat(c, 132, 86, lambda: (me.x + 28, 86), .8, big=True)
    def go():
        yield from me.stand(8); keys.say('a big one does not go up'); yield from me.wait(14); tapped(me); yield from me.gather('a', 1, 6); yield from rise(c, me, ((22, 2, 0, 0), (-24, 1, 1, 3), (38, 1, 2, -3)), 18, go=2); me.kindle(); keys.say('but it all comes down on it'); keys.stick(-1); yield from me.walk(-16, turn=False); keys.stick(); yield from me.wait(3)
        g.way = lambda: (me.x + 29, 86); me.load('a', 3); keys.say('held: seven pieces'); yield from me.till(3, 10); letgo(me); g.stunned = 60; yield from rise(c, me, ((24, 3, 0, 0), (36, 2, 3, 2), (28, 3, 10, 0), (-22, 2, 1, 3), (32, 3, 18, 0), (-38, 1, 2, -3), (54, 1, 1, 4)), 12, True, go=2); me.kindle(); g.last = True; g.doom = False; g.need = 4; yield from me.wait(20); yield from ending(me, 24)
    return c.film(go(), n=182)
def b_big(L):                                        # it stops him in the air: he stays and turns against it, each turn a blow, then the ball goes off his heel into it
    c = Field(); me = Hero(c, 38, 66, L); g = meat(c, 130, 66, lambda: (92, 66), .7, big=True)
    def go():
        yield from me.stand(8); keys.say('one turn does not stop it'); yield from me.wait(12); tapped(me); yield from me.gather('b', 1, 6); yield from whirl(c, me, [(14, 0, 14)]); me.kindle(); keys.stick(-1); yield from me.walk(-18, turn=False); keys.stick()
        g.way = lambda: (88, 66); me.load('b', 3); keys.say('held: he turns against it'); yield from me.till(3, 9); letgo(me); keys.stick(1); g.stunned = 50
        for j, _ in enumerate(whirl(c, me, [(22, 0, 9), (22, 0, 26)], 10, 7, True, 1.1)):
            if j == 30: keys.say('and leaves it the ball')
            if j == 33: g.last = True; g.doom = False
            yield
        keys.stick(); me.kindle(); yield from me.wait(12); yield from ending(me, 26)
    return c.film(go(), n=198)
def c_big(L):                                        # it walks over the fires; so all three come up under it
    c = Field(); me = Hero(c, 34, 76, L); g = meat(c, 124, 76, lambda: (92, 76), .5, big=True)
    def go():
        yield from me.stand(8); keys.say('one by one it bears them'); yield from me.wait(4); tapped(me); yield from me.gather('c', 1, 6); yield from slam(c, me, ((22, 16), (44, 24), (68, 30))); yield from me.play(Key(KNEEL, 24)); yield from risen(c, me); me.kindle(); g.way = lambda: (98, 76); keys.say('held: all three to one place'); yield from me.wait(6)
        m = yield from under_(c, me, ((44, 30), (62, 46), (52, 34)), 3, 3, 16); keys.say('at once it does not'); g.last = True; m.let(); yield from risen(c, me, 10); yield from ending(me, 30)
    return c.film(go(), n=176)
def over_(me, n, hold=4): yield from me.till(n, hold); me.t0 = None; keys.let('light'); tapped(me)       # the light's load, on its way into the heavy
def a_fight(L):                                      # chips, the load goes up with him, a blow taken, then the sky
    c = Field(); me = Hero(c, 70, 86, L); a = meat(c, 132, 86, lambda: (me.x + 40, 86), .5, weak=True)
    def go():
        yield from me.stand(4); keys.say('chips keep one off'); yield from chips(c, me, 1); d = meat(c, 182, 86, lambda: (me.x + 25, 86), 4.2); b = meat(c, -8, 86, lambda: (me.x - 28, 86), 1.4); load_(me, 5); keys.say('he loads two'); yield from over_(me, 2, 9); keys.say('and takes them up with him')
        yield from me.gather('a', 2, 5); yield from rise(c, me, ((-30, 2, 0, 0), (24, 1, 1, 4), (42, 2, 2, -3), (-46, 1, 1, 3), (58, 1, 0, 3)), 14, True); me.kindle(); h = meat(c, 190, 86, lambda: (me.x + 13, 86), 3.4); yield from me.wait(9); keys.say('a blow taken'); yield from me.hurt(-1); h.way = lambda: (me.x + 27, 86); h.speed = 1; yield from me.wait(2)
        x = me.x + 8; G = meat(c, 200, 86, lambda: (x + 62, 86), 1.3, big=True); meat(c, -14, 87, lambda: (x - 34, 87), .9); keys.say('held: five stages'); me.load('a', 5); yield from me.till(5, 3); letgo(me); keys.say('gone'); G.last = True
        yield from rise(c, me, ((-34, 3, 2, 1), (54, 3, 0, 0), (16, 1, 8, 6), (66, 2, 5, 0), (-16, 1, 7, 6), (30, 3, 10, -4), (60, 3, 13, 0), (-52, 2, 11, -4), (22, 2, 15, 5), (-26, 2, 17, 5)), 60, False, 13); me.mode = None; me.drop(); keys.say(); yield from me.play(Key(CALM, 6, 0, 'both')); keys.say('the sky comes down'); yield from me.play(Key(CALM.but(near=(-14, -10), far=(14, -10)), 12, 0, 'both'), Key(CALM, 14, 0, 'both')); yield from ending(me, 20)
    return c.film(go(), n=230)
def b_fight(L):                                      # loads as he runs, over to the heel, a blow taken, then there and back and off through two
    c = Field(); me = Hero(c, 28, 66, L); a = meat(c, 110, 66, lambda: (96, 66), .3); b = meat(c, 178, 66, lambda: (120, 66), .8)
    def go():
        yield from me.stand(4); keys.say('he loads in the run'); load_(me, 5); keys.stick(1); yield from me.walk(8); yield from me.walk(30, 2.6, True); yield from over_(me, 3, 3); keys.say('three go over to his heel'); yield from me.gather('b', 3, 5); w = whirl(c, me, [(44, 0, 19)], power=.7)
        for j, _ in enumerate(w):
            if j == 6: h = meat(c, -10, 66, lambda: (me.x - 13, 66), 3.4)
            yield
        keys.stick(); me.dir = 'left'; me.kindle(); keys.say('a blow taken')
        yield from me.wait(3)
        while me.x - h.x > 17: yield from me.wait(1)
        yield from me.hurt(1); h.way = lambda: (me.x - 34, 66); h.weak = True; keys.say('chips give him room'); yield from me.wait(2); yield from chips(c, me, 1)
        meat(c, -8, 66, lambda: (66, 66), 1.4); meat(c, -40, 66, lambda: (40, 66), 1.6); keys.say('held: five stages'); me.load('b', 5); yield from me.till(5, 5); letgo(me); keys.say('there'); keys.stick(-1)
        for j, _ in enumerate(whirl(c, me, [(-56, 0, 20), (24, 0, 12)], 10, 7, True, .7)):
            if j == 8: [meat(c, x0, 66, (lambda x1=x1: (x1, 66)), 2.4) for x0, x1 in ((190, 132), (212, 150))]
            if j == 20: keys.stick(1); keys.say('and back')
            if j == 23: me.dir = 'right'
            if j == 29: keys.say('off his heel, through both')
            yield
        keys.stick(); me.kindle(); yield from me.wait(4); yield from ending(me, 20)
    return c.film(go(), n=230)
def c_fight(L):                                      # chips, three at the one that comes, a blow taken, then five on both sides with a big one among them
    c = Field(); me = Hero(c, 60, 76, L); a = meat(c, 128, 76, lambda: (me.x + 44, 76), .5, weak=True)
    def go():
        yield from me.stand(4); keys.say('chips, then he loads'); yield from chips(c, me); [meat(c, x0, 76, (lambda x1=x1: (x1, 76)), 2.2) for x0, x1 in ((198, 116), (226, 142))]; load_(me, 5); yield from over_(me, 3, 5); keys.say('three go down, three come up'); yield from me.gather('c', 3, 5); yield from slam(c, me, ((18, 18), (41, 34), (64, 28))); yield from me.play(Key(KNEEL, 12))
        h = meat(c, -12, 76, lambda: (me.x - 13, 76), 3.6); yield from risen(c, me, 5); keys.say('a blow taken'); yield from me.wait(4); yield from me.hurt(1); h.way = lambda: (me.x - 30, 76); h.speed = 1; keys.stick(1); yield from me.slip(16); keys.stick()
        x = me.x + 24; meat(c, -20, 77, lambda: (x - 72, 77), 1.4); G = meat(c, 200, 76, lambda: (x + 26, 76), 1.6, big=True); keys.say('held: it runs both ways'); m = yield from under_(c, me, ((24, 46), (-55, 34), (46, 28), (-80, 26), (8, 18)), 5, 5, 6); G.last = True
        keys.say('five places wait'); yield from me.play(Key(KNEEL.but(sink=4, lean=.16, head=(0, 0)), 9)); keys.say('all at once'); m.let(); c.jolt = 7; yield from risen(c, me, 14); yield from ending(me, 28)
    return c.film(go(), n=230)
HEAVY = dict(a_heavy=a_heavy, b_heavy=b_heavy, c_heavy=c_heavy, a_big=a_big, b_big=b_big, c_big=c_big, a_fight=a_fight, b_fight=b_fight, c_fight=c_fight); ONLY = dict(a_big=(2,), b_big=(2,), c_big=(2,), a_fight=(3,), b_fight=(3,), c_fight=(3,))
