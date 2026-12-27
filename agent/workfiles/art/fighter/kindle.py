# kindle.py: The Kindled Palm, the fireball as a weapon: the light's clips. look, light, light_turn, light_big; the heavies' are in kindle_heavy.py
from kindle_play import *
TOP = {1: 1, 2: 3, 3: 5}
def end(me, n=17): keys.press('light', 0); keys.let('light'); yield from me.settle(); keys.stick(); keys.say(); yield from me.stand(n)
def look(L):                                         # stands, walks, runs, slips with it, stands; at the end it goes out into the open
    c = Field(); me = Kindler(c, {1: 34, 2: 44, 3: 36}[L], 64, L)
    if L == 3: g = Cell(bent(3)); c.each.append(lambda sc, t: sc.flat(Cell(bent(t)), me.x + 3 * me.f, me.y + 1))
    def go():
        yield from me.stand(14); keys.say({1: 'light held: one flame', 2: 'light held: up to three', 3: 'light held: up to five'}[L]); load_(me, TOP[L]); yield from me.wait(4 if L == 1 else 8)
        keys.stick(1); keys.say('he walks, runs and slips with it'); yield from me.walk({1: 22, 2: 20, 3: 22}[L]); yield from me.walk({1: 52, 2: 46, 3: 60}[L], 2.6, True)
        if L == 1: keys.stick(-1); yield from me.slip(-38); keys.stick(); yield from me.wait(12)
        if L == 2: keys.stick(-1); yield from me.slip(-40); yield from me.walk(-16, turn=False); keys.stick(); yield from me.wait(12)
        if L == 3: keys.stick(-1); me.dir = 'left'; yield from me.walk(-12, 2.6, True); yield from me.slip(-42); keys.stick(); yield from me.wait(9); me.dir = 'right'; yield from me.wait(8)
        keys.say('let go: it flies'); yield from let(c, me); keys.say(); yield from end(me)
    return c.film(go(), n={1: 118, 2: 126, 3: 154}[L])
def light(L): return (light1, light2, light3)[L - 1]()
def light1():
    c = Field(); me = Kindler(c, 66, 64, 1); a = crab(c, 138, 64, speed=.35)
    def go():
        keys.say('tap: a chip of fire'); yield from me.stand(10); yield from tap(c, me); yield from me.play(Key(held(0), 5)); yield from tap(c, me, 1); yield from me.play(Key(held(0), 5)); me.kindle(); keys.say('held: one flame'); load_(me, 1); yield from me.till(1, 11); keys.say('two blows, it burns'); yield from let(c, me); me.kindle(); yield from me.wait(14)
        keys.say('and from the left'); b = crab(c, 4, 64, lambda: (me.x - 34, 64), 1.1); keys.stick(-1); me.dir = 'left'; yield from me.wait(6); keys.stick(); yield from me.wait(12); load_(me, 1); yield from me.till(1, 9); yield from let(c, me); me.kindle(); keys.say('it needs no taps before'); yield from me.wait(18); me.dir = 'right'; yield from me.wait(4); yield from end(me, 18)
    return c.film(go(), n=168)
def light2():
    c = Field(); me = Kindler(c, 30, 64, 2); a = crab(c, 128, 64, speed=.3)
    def go():
        yield from me.stand(8); keys.say('he loads while he walks'); load_(me, 3); keys.stick(1); yield from me.walk(7); yield from me.walk(16, 2.6, True); keys.say('one: let go in the run'); yield from let(c, me, after=2, run=True); me.kindle()
        load_(me, 3); keys.say('he loads while he runs'); yield from me.walk(20, 2.6, True); b = crab(c, -2, 64, lambda: (me.x - 46, 64), 1.5); keys.stick(-1); me.dir = 'left'; yield from me.till(2, 7); keys.stick(); keys.say('two: one over, one under'); yield from let(c, me); me.kindle()
        load_(me, 3); keys.stick(-1); yield from me.walk(-26); keys.stick(); me.dir = 'right'; d = crab(c, 178, 64, speed=1); yield from me.till(3, 9); keys.say('three: the spearhead'); yield from let(c, me, after=6); me.kindle(); yield from me.wait(14)
        keys.say('taps in between'); e = crab(c, 178, 64, speed=1.4, weak=True); yield from me.wait(6); yield from tap(c, me); yield from tap(c, me, 1); me.kindle(); yield from me.wait(14); yield from end(me, 18)
    return c.film(go(), n=222)
def light3():
    c = Field(); me = Kindler(c, 40, 62, 3); a = crab(c, 76, 52, lambda: (66, 58), .35)
    def go():
        yield from me.stand(6); keys.say('he loads and slips past'); load_(me, 5); keys.stick(1); yield from me.slip(86); keys.stick(-1); me.dir = 'left'; keys.say('one'); yield from me.till(1, 4); keys.stick(); yield from let(c, me, after=0); me.kindle()
        b = crab(c, -6, 64, lambda: (me.x - 60, 63), 1.5); load_(me, 5); keys.say('the next one'); yield from me.till(2, 7); keys.say('two'); yield from let(c, me, after=0); me.kindle()
        load_(me, 5); keys.say('the next one'); keys.stick(-1); yield from me.walk(-26); keys.stick(1); me.dir = 'right'; d = crab(c, 180, 62, lambda: (me.x + 46, 62), 1.5); yield from me.till(3, 6); keys.stick(); keys.say('three'); yield from let(c, me, after=0); me.kindle()
        load_(me, 5); keys.say('the next one'); keys.stick(-1); yield from me.walk(-12, turn=False); keys.stick(); e = crab(c, 180, 62, lambda: (154, 62), 1.3); yield from me.till(4, 7); keys.say('four: it goes dark'); yield from let(c, me, after=0); me.kindle()
        load_(me, 5); keys.say('the next one'); keys.stick(-1); yield from me.walk(-34, turn=False); keys.stick(); yield from me.till(4, 1); crab(c, 180, 62, lambda: (118, 62), 2.4); crab(c, 212, 62, lambda: (148, 62), 2.4); yield from me.till(5, 1); keys.say('five: he can hardly hold it'); yield from me.till(5, 12); keys.say('through one into the next'); yield from let(c, me); yield from me.settle(9); yield from me.stand(18); keys.say(); yield from me.stand(40)
    return c.film(go(), n=258)
def light_turn(L):
    c = Field(); me = Kindler(c, 88, 40, L); D = crab(c, 94, 97, lambda: (93, 93), .2); W = crab(c, 18, 60, lambda: (34, 60), .25)
    def go():
        yield from me.stand(4); keys.say('the same load down'); keys.stick(0, 1); me.view = 'down'; load_(me, 3); yield from me.wait(4); keys.stick(); yield from me.till(3, 3); yield from let(c, me, after=0); me.kindle()
        load_(me, 3); keys.stick(0, 1); yield from me.pace(20); keys.say('up'); keys.stick(0, -1); me.view = 'up'; U = crab(c, 88, 8, lambda: (92, 21), .8); yield from me.wait(4); keys.stick(); yield from me.till(3, 5); yield from let(c, me, after=0); me.view = 'right'; me.dir = 'left'; me.kindle()
        keys.say('and to the left'); keys.stick(-1); load_(me, 3); yield from me.wait(4); keys.stick(); yield from me.till(3, 4); yield from let(c, me, after=5); me.kindle(); yield from me.wait(6); me.dir = 'right'; yield from me.wait(4); yield from end(me, 22)
    return c.film(go(), n=166)
def light_big(L):
    c = Field(); me = Kindler(c, 54, 64, L); g = crab(c, 146, 64, lambda: (me.x + 44, 64), .5, big=True)
    def go():
        yield from me.stand(8); keys.say('taps do not stop a big one'); yield from tap(c, me); yield from tap(c, me, 1); me.kindle(); keys.say('so he loads three'); load_(me, 3); keys.stick(-1); yield from me.walk(-12, turn=False); keys.stick(); yield from me.till(3, 8); yield from let(c, me); keys.say('that staggers it'); me.kindle(); yield from me.wait(4)
        load_(me, 3); yield from me.till(3, 3); keys.say('time for a second'); yield from me.till(3, 8); g.doom = False; g.last = True; yield from let(c, me); me.kindle(); yield from me.wait(16); yield from end(me, 20)
    return c.film(go(), n=166)
import legs; legs.grow(Kindler)
SCENES = dict(look=look, light=light, light_turn=light_turn, light_big=light_big); LEVELS = dict(light_turn=(2,), light_big=(2,))
import kindle_heavy
SCENES.update(kindle_heavy.HEAVY); LEVELS.update(kindle_heavy.ONLY)
