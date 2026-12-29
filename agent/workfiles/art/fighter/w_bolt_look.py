# w_bolt_look.py: SCENES['look'], his three levels on one field, a crab each, the third a big one too. 1 iron nails: a spark a step, a thin white fork out of
# the heel | 2 one step is a bolt: he is gone, the way is lit, he is there with the leg in the foe, twice | 3 three steps, the third out of the sky
from w_bolt_play import *
def fork(c, x, y, f, up, seed): c.lay(lambda a, k: bolt(a, c.lit, x + 4 * f, y, x + (12 + 9 * min(3, k + 1)) * f, y + up, 1.3, 0, seed + k // 2, 'white', 10, .8, .8, .35, 0, max(0, (k - 3) / 7)), 9, back=True); hitburst(c, x + 4 * f, y, 14, 0 if f > 0 else 180, seed, 'white', .9, 5)
def script_one(c, F, me):
    A = crab(c, me.x + 62, me.y, lambda: (me.x + 25, me.y), .5); keys.say('1: iron nails, a spark a step'); keys.stick(1); i = 0
    for _ in me.go(24, 2.4):
        if i % 4 == 1: tapspark(c, me.x + 5, me.y + 1, 5 + i * .35, i)
        i += 1; yield
    keys.stick(0); keys.tap('light'); yield from me.play(Key(K['chamber'], 4, how='both')); me.gust = (-.8, .2); me.p = K['front']; x, y = me.foot(0); A.hit(1.7, 0, 2.5, 30, 20, size=1.4); A.lift = 3; A.turn = 14; fork(c, x, y, 1, 9, 9); c.shake(2); yield from me.keep(5); yield from me.play(Key(K['chamber'], 4, how='both')); yield from upright(me, 4, 1); yield from me.settle(5)
    A.way = lambda: (me.x + 24, me.y); A.speed = 1.6; yield from me.stand(2)
    while A.x - me.x > 28 or A.lift > 0: yield
    A.way = None; me.dir = 'left'; yield from me.play(Key(K['heel'].but(feet=((-6, -10), (1, 0)), lean=.8), 3, how='both')); yield; me.p = K['heel']; x, y = me.foot(0); A.hit(2.4, 0, 2.7, 40, 26, size=1.6); A.lift = 3; A.turn = 16; fork(c, x, y, 1, -14, 4); c.shake(2); yield from me.keep(4); yield from upright(me, 4, 2); yield from me.settle(5); yield from me.stand(6); gone(A, 1, 5); yield from me.stand(200)
def script_two(c, F, me):
    A = crab(c, me.x + 58, me.y + 1, lambda: (me.x + 48, me.y + 1), .3); yield from me.stand(28); keys.say('2: one step is a bolt'); keys.stick(1); keys.tap('light')
    yield from step(F, me, 0, me.y, -1, 'front', A, [(me.x + 20, me.y - 40), (me.x + 60, me.y - 40)], 6, hold=5, hit=(-1.3, 0, 3.4, 14), first=True); keys.stick(0); yield from upright(me, 4, 2); yield from me.settle(4); keys.stick(-1); keys.tap('light')
    yield from step(F, me, 0, me.y, 1, 'side', A, [(70, me.y - 34), (50, me.y - 34)], 8, hold=6, hit=(1.8, 0, 4.6, 28)); keys.stick(0); yield from upright(me, 4, 4); yield from me.settle(5); gone(A, 1.4, 7); yield from me.stand(200)
def script_three(c, F, me):
    A = crab(c, 184, 40, None); D = crab(c, 134, 131, lambda: (134, 95), .5); D.dir = 'left'; G = big(c, 176, 90, None); me.flare = .2; yield from me.keep(69, me.rest, lambda i: (setattr(me, 'calm', True), setattr(me.gear, 'bones', i % 26 in (12, 13, 15)), setattr(me, 'flare', .2 + .15 * math.sin(i * .3)))); me.gear.bones = False
    keys.say('3: three steps, the last down'); keys.press('light', 3); me.flare = .6; keys.stick(1, -1); keys.stage(1)
    yield from step(F, me, 0, None, 1, 'side', A, [(me.x + 6, 40), (me.x + 12, 34)], 7, 2.6, 4, 5, (.9, 0, 2.8, 22), first=True, r=30); yield from upright(me, 3, 1); keys.stick(-1, 1); keys.stage(2); me.flare = .8
    yield from step(F, me, 0, None, 1, 'heel', D, [(130, 50), (100, 60)], 8, 3.0, 3, 5, (1.2, 0, 3.0, 18), r=34); yield from me.play(Key(K['heel'].but(feet=((-6, -10), (1, 0)), lean=.7), 2)); me.dir = 'right'; gone(D, 1.2, 6); keys.stick(1, -1); yield from me.play(Key(K['lift'], 4, how='both')); me.flare = 1; yield from me.keep(3); gone(A, 1.2, 6); keys.stage(3); X0, Y0 = me.x, me.y; me.hidden = True
    c.lay(lambda a, k: light(a, c.lit, tree(crooked(X0, Y0 - 6, X0 + 6, -8, 24, 1, 3 + k // 2), 3, 2, 3 + k // 2, .6, .2), 'violet', .1, 3, max(0, (k - 3) / 4)), 7, back=True); F.shine([(X0, Y0), (X0 + 2, 20)], 34, 1, 10); yield; yield; yield; yield; keys.let('light')
    me.x, me.y = G.x - 62, G.y; me.lift = 78; me.lastx, me.lastlift = me.x, 78; me.dir = 'right'; me.hidden = False; darkman(me); me.p = K['fly']; me.gust = (-1.2, 1); F.shine([(120, 30), (150, 84), (G.x, G.y)], 54, 1.2, 26, True); c.white(5, 0)
    def ride(a, k):                                  # the bolt he rides: fat where it leaves the sky, thin at his back
        x, y = me.scr(me.man().crown) if k < 9 else end; z = max(0, (k - 7) / 8); light(a, c.lit, tree(crooked(62, -16, x - 2, y + 6, 34, 1.0, 40 + k // 2 * 3), 9 * (1 - .5 * z), 2.2, 40 + k // 2 * 3, .6, .3), 'heavy', 0, 40 + k // 2 * 3, z)
    c.lay(ride, 15, back=True); yield; me.x, me.lift = G.x - 45, 42; yield; me.x, me.lift = G.x - 27, 5; me.lastx = me.x - 4; end = me.scr(me.man().crown); bones(G); G.hit(.4, 0, 0, 60, size=2.2); G.flash = 0; G.sq = .8; G.lean = .3; x, y = me.foot(0); hitburst(c, x + 4, y, 46, 14, 21, 'heavy', 2.4, 6, 260, back=True); F.hole(G.x - 4, G.y + 2, 20, 3); c.shake(9); c.white(3, 4); c.turf(G.x, G.y, 9, 3.2); c.ringout(G.x, G.y, 52, 10)
    def after(i): G.sq = min(1, .8 + i * .02); G.shake = i < 14; setattr(G, 'xray', None) if i == 6 else None; darkman(me, False) if i == 3 else None
    yield from me.keep(9, fn=after); yield from me.play(Key(K['chamber'], 2, lift=2, how='both')); G.shake = False; me.flare = .5; yield from me.play(Key(K['land'], 5, lift=0, how='both')); keys.stick(0); gone(D, 1.2, 6); G.lean = -.5; G.sq = .8; yield from me.keep(3); gone(G, 2, 14); yield from me.settle(8); yield from me.keep(8, me.rest, lambda i: (setattr(me, 'calm', True), setattr(me, 'flare', .3 * (1 - i / 8)))); me.flare = 0; yield from me.stand(200)
def look_all():
    random.seed(11); c = Air(seed=43); F = Field(c); M = [Lad(c, x, y, l, Soles(l, c)) for x, y, l in ((22, 36, 1), (24, 97, 2), (124, 68, 3))]; crackle(c, M[1], lambda: True, 7); crackle(c, M[2], lambda: True, 5, 2); return c.film(script_one(c, F, M[0]), script_two(c, F, M[1]), script_three(c, F, M[2]), n=156)
SCENES = {'look': look_all}
