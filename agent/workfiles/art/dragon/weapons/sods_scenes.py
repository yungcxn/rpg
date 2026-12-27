# sods_scenes.py: the scenes of Two Clubs: Ground that show the rule: big, fight, rule. used by sods.py
from sods_play import *
def hide(*F): [setattr(f, 'hidden', True) for f in F]
def turns_(m, f):                               # a big one in the whirl: never lifted, held and turned at its foot, what goes round strikes it
    w = m.w; f.grip = True; f.way = lambda: None; a = 0.; x0, y0 = f.x, f.y; i = 0
    while w.goal: i += 1; e = min(1, i / 8); a += .17; f.x = lerp(x0, w.x + 9 * math.cos(a), e); f.y = lerp(y0, w.y + 7 + 3 * math.sin(a), e); f.dir = 'right' if math.sin(a) < 0 else 'left'; f.steps += 1; f.shake = i % 6 < 3; f.z = 12; f.stunned = min(f.stunned, 8); yield
    f.shake = False
def felled(m, f, s):                            # the front takes it along, on its feet, and throws it down
    while s in [getattr(d, '__self__', None) for d in m.c.each] and s.t <= s.n:
        if f in s.was or f.x < s.X + 12: f.x = max(f.x, s.X + 12); f.stunned = 20; f.dir = 'left'
        yield
    f.grip = None; f.wreck(2.2, 16, 1); m.c.jolt = 5
def big(L):
    c, me, k = set_up(L, 34); m = Meadow(c, k, me, L, ('tall', 134, 98), ('flower', 76, 104), ('rock', 96, 60), ('bush', 140, 72), ('fence', 160, 82), ('tall', 90, 66)); E = Foe(c, 90, 91, big=True); A = Foe(c, 176, 98); D = Foe(c, 180, 40); hide(E, A, D)
    def g():
        strip.say('too heavy to go up'); yield from comes(c, E, D); D.speed = .45; D.way = lambda: (172 if c.t // 36 % 2 else 190, 40); E.way = lambda: (me.x + 52, 91); yield from blow1(m); yield from me.play(K({**me.rest, 'chest': (3, 1)}, 6, -4, 'both')); yield from blow2(m); yield from me.play(K({**me.rest, 'chest': (2, 1)}, 6, -4, 'both'))
        strip.press('light', 2); strip.say('held: the whirl holds it and turns it'); yield from raises(m, None); c.scripts.append(turns_(m, E)); m.lean(); m.take((2, 1), (0, 3), (1, 5), (5, 8)); yield from feeds(m, 18); strip.stage(1); strip.say('what goes round in it strikes it'); m.take((3, 1), (4, 8)); m.w.goal = 1.14; yield from feeds(m, 18, 18); strip.stage(2); yield from feeds(m, 22, 36)
        strip.let('light'); strip.say('and the front throws it down'); c.scripts.append(after(12, comes(c, A, n=30))); yield from slam(m, 'heavy'); s = off(m); c.scripts.append(felled(m, E, s)); D.speed = 2.6; D.way = lambda: (260, 40); yield from wait(22); yield from me.play(K(me.rest, 12, -7, 'both')); strip.say(); me.calm = True; yield from m.again()
    return film(c, g())
def fight(L):
    c, me, k = set_up(L, 82); m = Meadow(c, k, me, L, ('tall', 130, 98), ('flower', 84, 104), ('rock', 100, 60), ('bush', 146, 74), ('fence', 168, 84), ('tree', 180, 68), ('sunflower', 160, 104)); C = Foe(c, 37, 90); A, B, D, E, F = Foe(c, 78, 90), Foe(c, 100, 84), Foe(c, 128, 104), Foe(c, 150, 92), Foe(c, 170, 86); G = Foe(c, 187, 100); hide(A, B, C, D, E, F, G)
    def g():
        strip.say('one from the left'); c.scripts.append(comes(c, C, n=20)); yield from wait(14); strip.stick(-1); yield from me.turn('left', 2); strip.stick(); yield from blow1(m); yield from me.play(K({**me.rest, 'chest': (3, 1)}, 4, -3, 'both')); c.scripts.append(comes(c, A, B, D, n=30)); yield from blow2(m, 2)
        strip.stick(-1); strip.say('he walks on, they come from behind'); yield from me.go(37 - me.x, 0, speed=1.5); strip.stick(); yield from me.stand(5); me.struck(-1, 1.); c.jolt = 3; strip.say('one gets to him'); yield from wait(4)
        strip.stick(1); yield from me.turn('right', 2); strip.stick(); yield from blow1(m); yield from me.play(K({**me.rest, 'chest': (3, 1)}, 5, -3, 'both')); yield from blow2(m); yield from me.play(K({**me.rest, 'chest': (2, 1)}, 4, -3, 'both'))
        strip.press('light', 2); strip.say('light, held: they go round with the lawn'); yield from raises(m, None); m.lean(); m.take((0, 1), (1, 3), (2, 6)); yield from feeds(m, 10); strip.stage(1); m.take((3, 1), (6, 5)); c.scripts.append(comes(c, E, F, n=26)); yield from feeds(m, 12, 10); strip.stage(2)
        strip.let('light'); strip.press('heavy', 2); strip.say('heavy, held: fence and tree too'); m.w.goal = 1.2; m.take((4, 1), (5, 6)); yield from feeds(m, 12, 22); strip.stage(1); yield from feeds(m, 14, 34); strip.stage(2); c.scripts.append(comes(c, G, n=26)); yield from feeds(m, 6, 48)
        strip.let('heavy'); strip.say('and all of it goes off ahead'); yield from slam(m, None, 3); off(m, 80, 53); yield from wait(12); yield from me.play(K(me.rest, 8, -7, 'both')); strip.say(); c.scripts.append(m.again(gap=11)); yield from me.stand(16)
    return film(c, g())
def rule(L):
    c, me, k = set_up(L, 34); m = Meadow(c, k, me, L, ('tall', 128, 98), ('flower', 80, 102), ('rock', 88, 48)); A = Foe(c, 160, 92); hide(A)
    def g():
        strip.say('heavy, nothing in it: a low front, not far'); c.scripts.append(comes(c, A, n=24)); yield from wait(3); yield from slam(m, 'heavy'); off(m); yield from wait(12); yield from me.play(K(me.rest, 8, -7, 'both'))
        strip.say('the third light: a whirl, it takes things'); yield from raises(m); m.lean(); m.take((0, 1), (1, 2), (2, 4)); yield from me.play(K(me.rest, 9, -7, 'both')); me.calm = True; yield from me.stand(4)
        strip.say('heavy again: higher, twice as far'); yield from slam(m, 'heavy'); off(m); yield from wait(16); yield from me.play(K(me.rest, 8, -7, 'both')); me.calm = True; strip.say(); yield from m.again(gap=8)
    return film(c, g())
