# w_shout_b.py: Twice. every blow comes a second time by itself, a stride on and some frames later: he once more, of standing grass. near is his, far is the
# echo's, who stands where both land bursts. held they stand and wait; let go they strike one by one, and the last is as high as the field.
from w_shout_a import *
from w_shout_echo import *
def blow(c, me, near_, far_=(), pose=CROSS, sm='n', load=4, wind=WIND, ahead=36, wait=18, size=1.5, vx=.6, up=1.4, key='light', strong=1.0, reach=20, keep=4, own=None, fan_=44):      # his blow, then the echo a stride on; far_: who stands there; own: what his own blow does to the near one
    q = near_; f = me.f
    if q: yield from poke(c, me, q, key, pose, vx, up, sm, reach, 20, 4, load, wind); f = me.f; own and own(q)
    else: keys.tap(key); yield from me.play(Key(wind, load, how='both'), Key(pose, 2, 3, 'snap', sm)); me.gust = (.8, .2); stay(c, lambda a, k, x=me.x + 12 * f, y=me.y: fan(a, x, y, 18 * out((k + 1) / 6), 22, 0 if f > 0 else 180, seed=5, near=3), 9, True)
    def hit_(X):
        for z in far_:
            if z.hidden: continue
            if z.hits and z is q: fold(z, 1.2 * f, 4.4, 17 * f, 4, 2); later(c, 6, lambda z=z: gone(z, 2.8, 16)); c.shake(8)
            elif z.big: z.hit(0, 0, 0, 18, size=1.6); push_(z, 9 * f, 12, .3 * f)
            else: fold(z, 2.2 * f, 3.2, 15 * f); later(c, 20, lambda z=z: gone(z))
    g = Ghost(c, pose, sm or 'e', me.x + ahead * f, me.y, f, wait - 1, size, hit_=hit_, strong=strong, from_=me.x + 14 * f, seed=int(me.x) % 7 + 3, fan_=fan_, half=26 if fan_ > 30 else 18); yield from me.keep(keep); return g
def rule():
    random.seed(4); c = Air(seed=33); me = Shouter(c, 52, 82, 2); A = rule_foe(c, 80, 82); B = rule_foe(c, 127, 82); C = crab(c, 214, 108, lambda: ((me.x + 30, 108) if C.x > me.x + 44 and C.y > 100 else (me.x + 27, 82)) if c.t > 8 else None, 3.8); C.dir = 'left'
    def go():
        keys.say('the near one: his fist'); yield from me.stand(1); yield from blow(c, me, A, [B], vx=.12, up=1.1); yield from me.settle(6); keys.say('then his echo, a stride on'); gone(A); yield from me.stand(8)
        while C.x - me.x > 29 or c.t < 44: yield
        keys.say('one that is hit by both'); C.way = None; yield from blow(c, me, C, [C], strong=1.8, size=1.6, own=lambda q: (setattr(q, 'vx', 0), setattr(q, 'vu', 0), setattr(q, 'spin', 0), setattr(q, 'lift', 0), push_(q, me.x + 73 - q.x, 13, .4), setattr(q, 'stunned', 40))); yield from me.keep(8); yield from me.settle(7); keys.say('bursts'); yield from me.stand(200)
    return c.film(go(), n=98)
def fight():
    random.seed(12); c = Air(seed=38); me = Shouter(c, 102, 84, 3); rg = Rags(c, True); A = crab(c, 129, 84); B = crab(c, 178, 85); C = crab(c, 25, 84); C.dir = 'right'; G = prowl(big(c, 224, 56), 198, 54, 6, .5); D = crab(c, 236, 104, lambda: (178, 100) if c.t > 78 else None, 2.6); E = crab(c, -40, 104, lambda: ((me.x - 32, 106) if E.x < me.x - 46 else (me.x - 27, 84)) if c.t > 34 else None, 3.4); E.dir = 'right'; thrown = lambda q: push_(q, me.x + 73 * me.f - q.x, 13, .4 * me.f)
    def own(q): q.vx = q.vu = q.spin = q.lift = 0; q.stunned = 40; thrown(q)
    def go():
        keys.say('light: his fist, then the echo'); yield from me.stand(1); yield from blow(c, me, A, [B], vx=.3, up=1.6); later(c, 12, lambda: gone(A)); yield from me.play(Key(STANCE, 3, how='both')); me.dir = 'left'; yield from blow(c, me, None, [C], pose=ELBOW, sm='', load=5); yield from me.keep(4); yield from me.settle(5)
        keys.say('heavy: the heel, thrown into it')
        while me.x - E.x > 31 or E.y > 92: yield
        E.way = None; yield from blow(c, me, E, [E], pose=HEEL, sm='N', wind=LOAD, size=1.6, key='heavy', strong=1.8, own=own); yield from me.keep(10); yield from me.settle(5); me.dir = 'right'
        while D.x > 181: yield
        keys.say('it is late: a quick one is gone'); D.way = None; later(c, 9, lambda: (setattr(D, 'way', lambda: (me.x + 38, 104) if D.x > me.x + 42 else (me.x + 19, 86)), setattr(D, 'speed', 4.6))); g = yield from blow(c, me, None, [], keep=6); yield from me.settle(4)
        while D.x > me.x + 22 or D.y > 92: yield
        keys.say('it bites, the echo hits grass'); me.flash = 3; c.stop = 3; c.shake(8); D.way = None; D.vx = .8; D.stunned = 34; me.gust = (-1.2, .4); yield from me.play(Key(P['hurt'], 3, -9, 'snap'), Key(P['hurt'].but(sink=3, lean=-.05), 8, -3, 'out')); yield from me.settle(4)
        yield from blow(c, me, D, [D], own=own, fan_=22, strong=1.2); yield from me.keep(3); G.way = None; prowl(G, 158, 82, 3, 1.0); F, K = prowl(crab(c, 226, 107), 140, 108, 2, 2.2), prowl(crab(c, 226, 46), 132, 46, 2, 2.2); yield from me.slip(30 - me.x, 10); me.dir = 'right'
        keys.say('light held: they stand and wait'); keys.press('light', 3); held_ = []; y0 = me.y; c.lamp['he'] = lambda: (me.x, me.y - 10, 40)
        for i, (po, sm, X, y) in enumerate(((ELBOW, '', 104, 45), (HEEL, 'N', 100, 109), (CROSS, 'n', 118, 77))):
            y1 = me.y; go_ = Key(WIND.but(feet=((-8, 0), (6, -2))), 5, 0, 'both'); s = me.play(go_)
            for j, _ in enumerate(s): me.y = lerp(y1, y, ease((j + 1) / 5)); yield
            yield from me.play(Key(LOAD if sm == 'N' else WIND, 3, how='both'), Key(po, 2, 2, 'snap', sm)); me.gust = (.8, .2); c.shake(2 + i); keys.stage(i + 1); held_.append(Ghost(c, po, sm or 'e', X, y + 1, 1, size=1.25, reach_=1.7, hold=True, dash=13, strong=1.3, seed=4 + i, stand=3, fan_=34, half=20)); me.hold = (i + 1) / 3; c.want = .22 * (i + 1); yield from me.keep(3)
        keys.let('light'); keys.say('heavy held: all of them'); keys.press('heavy', 2)
        def load(i): me.flare = min(1, i / 10); me.gust = (-.8, .2); i in (5, 11) and (keys.stage(1 + i // 6), c.shake(3)); c.want = .75
        yield from me.play(Key(IN, 4, how='both')); yield from me.keep(12, fn=load, tremble=1); me.tremble = 0; keys.let('heavy'); yield from me.play(Key(CROSS, 2, 4, 'snap', 'n')); me.gust = (1.4, .6); c.shake(5)
        def strike(q, vy):
            def h(X):
                if q.big: q.hit(0, 0, 0, 40, size=2); push_(q, -8, 10, .3); q.stunned = 60
                else: q.hit(-.2, vy, 3.0, 60, 8, size=1.4); c.stop = max(c.stop, 2)
            return h
        for g_, q, vy in zip(held_, (K, F, G), (.8, -.6, 0)): q.way = None; q.x = max(q.x, g_.fist[0] + q.w - 2); g_.hit_ = strike(q, vy); g_.go = c.t + 4; yield from me.keep(6)
        keys.say('the last comes from over there'); far = Ghost(c, CROSS, 'n', 188, 102, -1, 17, 2.6, 1.45, stays=False, run=46, seed=8, from_=230, stand=7, fray=16); c.shake(6); yield from me.play(Key(STANCE, 2, how='both')); yield from me.go(112 - me.x, 5.6, run=True); yield from me.play(Key(WIND.but(sink=2, lean=-.3), max(2, far.go - c.t - 3), how='both')); X = 138; yield from me.play(Key(CROSS.but(near=(13, -11)), 2, 6, 'snap', 'n'))
        c.stop = 4; c.shake(12); c.white(4, 5); c.want = .5; me.flare = 1; me.gust = (1.8, 1); b = c.t; c.lay(lambda a, k: seam(a, c.lit, X, -14, 124, min(1, (k + 2) / 4), ease((k - 7) / 15), c.t), 24); stay(c, lambda a, k: k > 21 and parted(a, X, -14, 124), 24, True)
        for q, vx, up in ((K, -1.5, 5.6), (F, 1.9, 5.2)): q.x = X + (8 if vx > 0 else -8); q.stunned = 0; fold(q, vx, up, 14 * (1 if vx > 0 else -1), 0, 2)
        G.hit(0, 0, 0, 60, size=2.2); G.x = X + 6; topple(G, 1, n=16); c.turf(X, 80, 14, 4, 0); c.turf(X, 80, 14, 4, 180); yield from me.keep(8); keys.say('the second one was not even me'); c.want = .25; yield from me.keep(10); me.flare = 0; c.want = 0; me.hold = 0; gone(K); gone(F); yield from me.settle(9); yield from me.stand(200)
    return c.film(go(), n=334)
