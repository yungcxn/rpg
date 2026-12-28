# w_arm_a.py: a, A Turn Looser: rule and fight
from w_arm_play import *
def rule():
    c = Air(seed=21); w = Wild(c, 54, 78, 2, rel=(24, -12), turns=3, size=(.5, .62, .75, .9)); me = w.me; f = crab(c, 104, 80); f.dir = 'left'
    def act():
        keys.say('three turns of cloth hold it'); yield from w.idle(9)
        for i, t in enumerate(('a light that lands: a turn off', 'looser: the arm is longer', 'the last turn is off')): keys.say(t); f.way = None; yield from jab(w, f, push=(1.4, 1.5, 1.7)[i], up=1.4); prowl(c, f, (58, 70, 86)[i], 1, 3); f.speed = .8; yield from w.idle(2)
        keys.say('heavy reaches as far as it is loose'); f.way = None; yield from heavy(w, f.x + 2, f.y, [f], power=3, up=3.4, stun=20); yield from w.rest(8, go=-4); prowl(c, f, 88, 1, 3); f.speed = 2.2
        keys.say('light held: he binds it again'); yield from bind(w, 14); yield from w.idle(5)
        keys.say('bound, the same heavy falls short'); yield from heavy(w, me.x + 45, 80, (), 7, go=4); f.way = None; f.vu = 2; f.lift = .1; f.dir = 'left'; yield from w.rest(6, go=-2); prowl(c, f, 84, 1, 3); yield from w.idle(60)
    return c.film(act(), n=130)

def fight():
    c = Air(seed=9); w = Wild(c, 88, 74, 3, turns=3); me = w.me
    B = crab(c, 146, 74); A = prowl(c, crab(c, 24, 78), -62, 3); C = prowl(c, crab(c, 182, 94), 64, 5, 2); D = prowl(c, crab(c, 162, 34), 60, -38); E = big(c, 206, 74); E.way = lambda: (me.x + 90, 76); E.speed = .8
    for f in (A, C, D): f.speed = .9
    def drag():                                      # all off: nails in the ground, it runs, he flies flat behind it
        fly = P['arrow'].but(lean=1.0, near=(13, -11), far=(4, -7), feet=((-13, -9), (-12, -6)), sink=-1, head=(2, -1), roll=6); hit_ = set(); me.flare = 1; y0 = me.y; w.mine = [B, C, D, E]; X1 = E.x - 34; z = 1.3
        def rake_(i):
            me.gust = (-2.6, .7); X = max(u for u, _ in w.tips); c.turf(X - 8, y0 + 8, 3, 3.2); c.shake(3); w.fl.add(X - 14, y0 - 2, y0 + 10, 2, 'ksr', 2.6, 200, 80, 3)
            if me.x + 26 < X: c.dust(me.x + 14, y0 + 5, 2, -1)
            for f in (B, C, D):
                if f not in hit_ and f.x < X + 6: hit_.add(f); f.way = None; f.hit({B: 1.7, C: .5, D: 2.4}[f], {B: -1.5, C: .5, D: -.9}[f], 5, 300, 17 if f is C else -19); bite(c, f.x, f.y - 9, 11, int(f.x)); warm(c, f.x, f.y + 6, 24, 8)
        yield from w.beat(3, at=(me.x + 44, y0 - 24), ang=40, g=0, z=z, how='in', pose=fly, go=6, lift=9, arc=20, bow=.8, sweep=False); w.claws(12, 6, fr=(-50, -44)); c.shake(8); c.turf(me.x + 78, y0 + 8, 9, 3)
        x0 = me.x + 62; x2 = E.x + 6; plough(c, w, [([(x0 + d, y0 + dy), ((x0 * 2 + x2) / 3, y0 + dy + 3), ((x0 + x2 * 2) / 3, y0 + dy - 1), (x2, y0 + dy + 2)], v, i + 4) for i, (d, dy, v) in enumerate(((6, -10, 7), (0, 6, 10), (12, 17, 8)))], 30); w.mine = [B, C, D, E]
        yield from w.beat(2, at=(me.x + 46, y0 - 23), ang=42, how='out', go=0, fn=rake_)
        yield from w.beat(12, at=(X1, y0 - 26), ang=36, g=.05, z=1.36, how='in2', go=X1 - 76 - me.x, lift=16, fn=rake_, bow=.42, sweep=False); E.way = None; E.hidden = True; X0 = E.x
        w.grab = dict(px=lambda: foe_px(True, 'hurt', 0, True), dx=5, dy=10, gy=y0 + 6); c.shake(10); bite(c, X0 - 4, y0 - 12, 17, 5); warm(c, X0, y0 + 8, 30, 14); keys.say('the big one it grips, he hangs on')
        yield from w.beat(2, at=(X0 - 30, y0 - 27), g=.35, how='out', lift=18); c.white(2, 3); dent(c, X0 + 4, y0 + 8, 24, 5, .8)
        yield from w.beat(7, at=(X0 - 18, y0 - 24), ang=48, g=.35, how='out', go=6, lift=12, fn=lambda i: (c.turf(X0 + 2 + i, y0 + 6, 5, 3.4), c.shake(5))); c.shake(8); w.fl.add(X0 + 2, y0 - 6, y0 + 6, 14, 'ksr', 3.6, -90, 170, 3.4)
        w.grab = None; E.hidden = False; E.x, E.y, E.stunned, E.vx, E.sq = X0 + 3, y0 + 7, 300, .6, .8; E.hits += 1; w.mine = []
    def act():
        keys.say('it is tied, it does not like it'); yield from w.idle(5); keys.say('each light that lands: a turn off'); yield from jab(w, B, push=2.6, up=2.6); prowl(c, B, 92, -32); w.turn(-1); A.way = None; yield from jab(w, A, push=2.2, up=3, spin=14, after=4); prowl(c, A, -60, 6)
        w.turn(1); keys.say('two off: through the cloth, far'); C.way = E.way = None; yield from heavy(w, max(C.x + 6, E.x - 14), 78, [C, E], 8, power=3); scare(c, 158, 60, (C, E)); yield from w.rest(6); prowl(c, C, 66, 24); E.way = lambda: (me.x + 104, 76); prowl(c, B, 80, -36); prowl(c, D, 46, -40)
        w.turn(-1); keys.say('loose and it misses: he is pulled'); A.speed = 1.6; A.way = lambda: (18, 86); X = me.x - 44; yield from jab(w, None, X, 74, go=10); c.turf(X - 4, 82, 8, 2.6); groove(c, [(X + 12, 80), (X, 82), (X - 14, 81)], 6, 4, 3); A.dir = 'right'; A.way = None; A.vx, A.vu, A.lift, A.stunned = -1.2, 2.2, .1, 6; c.dust(me.x, me.y, 6, 1)
        yield from w.beat(6, at=(X + 4, 66), bow=.3, ang=20, g=.2, z=.95, how='out', pose=P['arrow'].but(near=(13, -8), far=(4, -5), roll=8), go=9, lift=5); w.beat; yield from w.beat(4, at=(X + 4, 68), pose=P['guard'].but(sink=3, lean=.55, near=(10, -6), far=(4, -2), feet=((-9, 0), (3, 0))), lift=0, how='out'); w.mine = [A]; hold = w.beat(11, at=(X + 6, 67), ang=26, g=.35, live=.6)
        for _ in gored(w, A, 1.4): next(hold, None); yield
        w.mine = []; keys.say('and that has its price'); yield from w.beat(6, rel=(20, -18), ang=10, pose=P['hurt'].but(near=(9, -9), far=(-3, -9), lean=.6, sink=2), go=9, how='out', lift=0); prowl(c, A, -42, 24); w.turn(1)
        keys.say('light held: he binds it again'); E.way = lambda: (me.x + 52, 76); E.speed = 1.6; yield from bind(w, 16); yield from w.idle(4); prowl(c, B, 98, -34); prowl(c, C, 66, 25); prowl(c, D, 56, -40); E.way = None; keys.say('and all of it off again')
        for i in range(3): yield from jab(w, E, push=.5, up=0, wait=4, after=4, go=4)
        keys.press('heavy', 3); keys.say('heavy held: nothing holds it now'); me.gust = (0, 1); me.flare = .4; Y = me.y; B.way, C.way, D.way, E.way = [lambda q=q: q for q in ((118, Y - 7), (134, Y + 13), (150, Y - 16), (178, Y + 3))]; _ = [setattr(f, 'speed', 1.9) for f in (B, C, D, E)]
        for i in range(3):
            keys.stage(i + 1); me.flare = .4 + .3 * i; w.fl.add(*w.b.E, me.y, 5, 'rks', 2.6, -90, 200, 3); warm(c, me.x - 12, me.y + 3, 12 + 8 * i, 9); c.shake(1 + i); yield from w.beat(7, rel=(-14 - 3 * i, -18 - 3 * i), ang=(-120, -112, -128)[i], g=(.7, .3, 0)[i], z=1 + .08 * i, how='out', bow=-.5, pose=WIND.but(lean=(.1, .3, .45)[i], sink=(0, 1, 2)[i]), go=(62 - me.x) / (3 - i), live=.8 + .5 * i, fn=lambda i: setattr(me, 'gust', (-.4, .9)))
        keys.let('heavy'); w.endl = 13; yield from drag(); me.flare = .6; keys.say('three seconds free. now he has it')
        for i in range(3): yield from w.beat(7, rel=((26, -26), (30, -14), (24, -22))[i], ang=(-10, 44, -10)[i], g=(.1, .5, .4)[i], z=1.14 - .05 * i, bow=1, how='both', pose=HOLD.but(lean=(-.5, -.35, -.5)[i], near=(9, -10), feet=((-5, 0), (6, 0))), go=-1, lift=0, live=1, fn=lambda i: (c.dust(me.x + 6, me.y, 2, 1) if i % 3 == 0 else None)); me.flare *= .7
        A.speed = 1.5; A.way = lambda: (me.x - 44, 78); yield from bind(w, 14, 2, False); me.flare = 0; w.turn(-1); keys.say('one is left'); A.way = None; yield from jab(w, A, push=.7, up=4.4, spin=15, wait=6, turn=False); A.stunned = 300; keys.say('the field is its handwriting'); yield from w.beat(8, rel=(17, -3), ang=62, g=.7, pose=TAME, bow=1); yield from w.beat(90, live=.6)
    return c.film(act(), n=290)
