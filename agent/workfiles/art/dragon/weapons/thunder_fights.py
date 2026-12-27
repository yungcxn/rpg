# thunder_fights.py: count (three lights, then the heavy begins at its third stage), big, fight, rule: clips of thunder.py
from thunder_play import *
def count(L):
    c, me, k = set_up(L, 90, 80); A, B, D, S = foe(c, 132, 82), foe(c, 46, 78), foe(c, 152, 77), foe(c, 188, 111); d = Dusk(c); n = min(3, L + 1)
    def g():
        yield from enter(c, A, B, D, S, n=26); A.way = B.way = D.way = S.way = None
        strip.stick(1); strip.tap('light'); strip.say('a blow that meets one lights a rib'); yield from shoulder(c, me); strip.tap('light'); strip.say('two are lit'); yield from hip(c, me)
        if L > 1:
            for f in (A, D): f.way = lambda: (me.x + 20, 79); f.speed = .8
            strip.tap('light'); strip.say('three are lit'); yield from breast(c, me, die=False)
        strip.stick(); yield from back_(me, 8, -4 if L > 1 else 6)
        for f in (A, B, D): f.way = lambda: (me.x, 81); f.speed = 2.3
        strip.press('heavy', 3); strip.say('so the heavy begins at its third step' if L > 1 else 'so the heavy begins at its second step'); w = yield from begins(c, me, d, 1. if L > 1 else .8); yield from stages(c, me, d, w, n, (0, 14, 29)); yield from great(c, me, d, w, False)
        strip.say('the great bolt takes the light out of the ribs'); clears(c, d, w); flee(c, S); yield from wait(3); yield from back_(me, 12, -3)
    return film(c, g(), 300)
def big(L):
    c, me, k = set_up(L, 84, 82); G, A, B = foe(c, 149, 90, True), foe(c, 40, 78), foe(c, 172, 76); d = Dusk(c)
    def g():
        yield from enter(c, G, A, B, n=26); G.way = A.way = B.way = None
        strip.stick(1); strip.tap('light'); strip.say('the wall only shoves a big one'); yield from shoulder(c, me); strip.stick(); yield from back_(me, 8, -8)
        G.stunned = 0; G.way = lambda: (me.x + 36, 83); G.speed = 1.7; strip.say('it comes on and strikes him')
        for _ in range(40):
            if G.x - me.x < 42: break
            yield
        G.way = None; G.vx = -4.5; yield; yield; c.burst('spark', me.x + 18, me.y, 14, 9, 2.4, 180, 90, lift=1.4, life=12); quake(c, 3); me.lit = max(0, me.lit - 1); yield from me.hurt(); yield from me.play(K(me.rest, 6, 0, 'both'))
        for f in (A, B): f.way = lambda: (me.x, 81); f.speed = 1.
        strip.press('heavy', 3); strip.say('the storm does not lift it, it holds it'); w = yield from begins(c, me, d, .55); G.tint = None; yield from stages(c, me, d, w, 1, (16, 16, 0)); strip.say('bolt after bolt goes into it'); yield from stages(c, me, d, w, 3, (0, 0, 30)); yield from great(c, me, d, w, False)
        G.grip = None; G.wreck(2.6, 22, 1); strip.say('the great bolt ends it'); clears(c, d, w); yield from wait(3); yield from back_(me, 14, 4)
    return film(c, g(), 300)
def fight(L):
    c, me, k = set_up(L, 92, 80); A, B, C_, E, F = foe(c, 134, 82), foe(c, 152, 77), foe(c, 46, 78), foe(c, 184, 84), foe(c, 26, 84); d = Dusk(c)
    def g():
        yield from enter(c, A, B, C_, E, F, n=22)
        for f in (A, B, C_, E, F): f.way = None
        strip.stick(1); strip.say('from both sides'); strip.tap('light'); yield from shoulder(c, me); strip.tap('light'); yield from hip(c, me)
        for f in (E, F): f.way = lambda: (me.x, 81); f.speed = 1.
        strip.press('light', 3); strip.say('the ring keeps them off'); yield from ring(c, me, (A, B, C_, E), 3, (4, 8, 5), False); strip.stick()
        yield from back_(me, 5); N = foe(c, -14, 82); N.way = lambda: (me.x - 30, 82); N.speed = 3.4; strip.say('one gets to him from behind')
        for _ in range(40):
            if me.x - N.x < 36: break
            yield
        N.way = None; N.vx = 4.; yield; yield; c.burst('spark', me.x - 16, me.y, 12, 8, 2.2, 0, 90, lift=1.4, life=12); quake(c, 2); me.lit = max(0, me.lit - 1); N.vx = -4.; yield from me.hurt()
        P = [foe(c, x, y) for x, y in ((-20, 78), (218, 84), (236, 77), (-38, 85))]
        for f in P: f.way = lambda f=f: (me.x + (34 if f.x > me.x else -34), f.y); f.speed = 1.9
        strip.stick(-1); me.dir = 'left'; strip.say('he turns on it'); strip.tap('light'); yield from breast(c, me); yield from back_(me, 6, -4)
        strip.press('heavy', 3); strip.say('all ribs lit: the whole storm at once'); G = foe(c, -26, 82, True); G.way = lambda: (me.x - 46, 83); G.speed = 2.; w = yield from begins(c, me, d, 1.); yield from stages(c, me, d, w, 3, (0, 0, 30)); yield from great(c, me, d, w, False)
        strip.stick(); strip.say('nobody is left'); clears(c, d, w); G.hidden or (setattr(G, 'grip', None), G.wreck(2.6, 20, 1)); yield from wait(3); yield from back_(me, 8); strip.stick(1); me.dir = 'right'; yield from me.stand(3); strip.stick()
    return film(c, g(), 330)
def rule(L):
    c, me, k = set_up(L, 92, 80); A = foe(c, 136, 82); d = Dusk(c)
    def g():
        yield from enter(c, A, n=16); A.way = None; strip.tap('light'); strip.say('it meets one: a rib is lit'); yield from shoulder(c, me); yield from back_(me, 9, -6); A.way = lambda: (134, 82); A.speed = 1.6; yield from me.stand(6)
        strip.press('heavy', 3); strip.say('that is one step of the storm'); w = yield from begins(c, me, d, .8); yield from stages(c, me, d, w, 2, (0, 9, 9)); yield from great(c, me, d, w, False); clears(c, d, w, 14); yield from wait(3); yield from back_(me, 10, -4)
        strip.tap('light'); strip.say('nobody there: no rib'); yield from shoulder(c, me); yield from back_(me, 8, -7)
    return film(c, g(), 170)
