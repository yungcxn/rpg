# twister.py: chapter 3, the whirlwind: a two clubs (the wings), b the ruff, c the eye. step 1: shapes, arms, poses
from arena import *
from twister_air import *
from twister_arms import *
import twister_moves, twister_play, twister_ruff
class Bare(Dragon):
    def __init__(s, c): super().__init__(c, 20, 82, 1); s.hidden = True; s.steps_ = False
def done(c, g, n): c.run(g, n=n); c.sc._close(); return c.sc.frames[:n]
def sized(L): return dict(h=(40, 52, 64)[L - 1], r=(13, 18, 23)[L - 1], n=(8, 11, 13)[L - 1])
def shape_whirl(L):
    c = Stage(); Bare(c); w = Whirl(c, 78, 96, kind='wind', **sized(L)); c.each.append(w.draw); w.load(('blade', 'tuft'), 1 + 2 * L)
    def g():
        strip.say('it stands up, stands, leans as it goes, falls apart'); yield from wait(44)
        for i in range(26): w.vx = 1.5 * math.sin(math.pi * (i + 1) / 27) + .4; yield
        w.vx = 0; yield from wait(14); w.goal = 0
        for i in range(24): w.thin = i / 24; w.size += (1 - w.size) * .1; yield
    return done(c, g(), 110)
def shape_load(L):
    """what it takes up: 1 grass, 2 dust, 3 fire: the fire storm, taller by a half"""
    c = Stage(); Bare(c); k = ('grass', 'dust', 'fire')[L - 1]; q = dict(h=52, r=18, n=11); w = Whirl(c, 88, 100, **q); c.each.append(w.draw); w.load(('blade',), 3)
    def g():
        strip.say(('it takes up grass', 'it takes up dust and clods', 'it takes up fire')[L - 1]); yield from wait(22); w.load((('tuft', 'blade'), ('clod', 'crumb', 'clod'), ('ember', 'coal'))[L - 1], 9)
        for i in range(5): w.mix[i] = k; yield from wait(3)
        w.kind = k; w.rope = L == 3; w.mix = {}
        if L == 3: w.h, w.r, w.n = 78, 22, 11
        for i in range(64):
            L == 3 and i % 3 == 0 and c.burst('ember', w.x + rnd(2, 12), w.y, 30 + rnd(0, 40), 1, 2.2, rnd(-60, 60), 80, life=20)
            yield
    return done(c, g(), 104)
def shape_drill(L):
    c = Stage(); Bare(c); k = ('wind', 'dust', 'fire')[L - 1]; w = Drill(c, 46, 84, (78, 90, 104)[L - 1], (13, 16, 19)[L - 1], (8, 10, 11)[L - 1], k); w.high = (11, 13, 15)[L - 1]; c.each.append(w.draw); w.load((('blade', 'tuft'), ('clod', 'crumb'), ('coal', 'ember'))[L - 1], 5 + L)
    def g():
        strip.say('the whirl on its side')
        for i in range(56): i > 5 and i % 2 == 0 and scuffed(c, w.x + 14 + rnd(0, w.h * w.size - 16), w.y + rnd(-1, 3), 5, 24); yield
        w.goal = 0
        for i in range(20): w.thin = i / 14; w.size += (1 - w.size) * .12; w.x += 1.5; yield
    return done(c, g(), 80)
def shape_ring(L):
    c = Stage(); Bare(c); w = Ring(c, 100, 90, 34, L); w.kinds = ['wind', 'wind', 'wind'] if L < 3 else ['fire', 'wind', 'dust']; c.each.append(w.draw); w.riders = [[rnd(4, 20), rnd(0, TAU), rnd(.8, 1.2), rnd(.7, 1.3), 0, random.choice(('tuft', 'crumb', 'blade'))] for _ in range(2 + 2 * L)]
    def g(): strip.say('bands of wind round nobody'); yield from wait(66); w.goal = 0; yield from wait(20)
    return done(c, g(), 84)
def shape_gust(L):
    c = Stage(); Bare(c)
    def g():
        strip.say('the hard short gust')
        for i in range(3): yield from wait(3); gust(c, 50, 84, 1, L, 12, ('wind', 'wind', 'fire')[L - 1] if i == 2 else 'wind'); yield from wait(17)
    return done(c, g(), 62)
def arms(set_):
    say = dict(a=('bone through the wrist, a broken spur', 'more knuckles, plates down the arm', 'black horn, embers in the cracks'), b=('ragged flaps stand off his neck', 'a whole ring of ribs, with holes', 'two rings that turn against each other'), c=('slits gape behind the foreleg', 'hard lips, one opens after the other', 'plates that stand off him, light inside'))[set_]
    def fn(L):
        c = Stage(); me = Beast(c, 66, 86, L, set_)
        def ends(sc, t):                                            # he ends as he began: breath, sway, wind
            if t < 108: return
            me.closing = t > 114; k = me.i % len(gait.moves('idle', L)); me.i += (k > 1) - (k == 1)
        c.each.append(ends)
        def spin(n):
            for i in range(n): me.m['spin'] = me.rest['spin'] = (me.m.get('spin', 0) + .11) if L == 3 else 0; yield
        def g():
            strip.say(say[L - 1]); yield from me.stand(26); strip.stick(1); yield from me.go(26); strip.stick()
            show = dict(a=dict(chest=(-2, -1), ca=100, cr=21, fa=-10, fr=29, fold=.5), b=dict(chest=(1, 0), head=(2, 0), ruff=1., grin=1), c=dict(chest=(0, 1), gill=1., mane=.6))[set_]
            yield from me.play(K({**me.rest, **show}, 6, how='both')); yield from spin(22); me.m['spin'] = me.rest['spin'] = 0; yield from me.play(K(me.rest, 7, how='both')); me.m = dict(me.rest); me.calm = True; yield from me.turn('left'); strip.stick(-1); yield from me.go(-26); strip.stick(); yield from me.turn('right'); yield from me.stand(4)
        return done(c, g(), 126)
    return fn
def blow(set_, *ks):
    def fn(L):
        c = Stage(); me = Beast(c, 84, 90, L, set_); me.tint = {v: 'k' for v in RGB if v != '.'}; me.calm = False
        def g():
            for p, go, *way in ks: me.dir = (way or ['right'])[0]; yield from me.play(K(p, 3, go, 'both')); yield from wait(3)
        return done(c, g(), len(ks) * 6)
    return fn
# a: both down on the ground. b: the ruff bursts open at them. c: he throws his rump round
pose_a = blow('a', (dict(chest=(0, 1), head=(0, 1)), 0), (dict(hip=(-2, 3), chest=(-4, -5), head=(-3, -7), ca=108, cr=22, fa=88, fr=24, fold=.7, tail=.5, fn=(3, 7), ff=(4, 8)), -2), (dict(hip=(0, 1), chest=(2, -3), head=(1, -1), ca=48, cr=27, fa=38, fr=29, fold=.9, tail=.8, fn=(5, 5), ff=(6, 5), grin=1), 3), (dict(hip=(3, -3), chest=(5, 4), head=(1, 4), ca=-28, cr=26, fa=-12, fr=29, fold=.6, tail=1, grin=1), 4), (dict(hip=(1, -1), chest=(3, 2), head=(2, 0), ca=30, cr=17, fa=40, fr=18, fold=.2, tail=.4), -2))
pose_b = blow('b', (dict(head=(-1, 1), ruff=.05), 0), (dict(hip=(-2, 0), chest=(-5, 1), head=(-9, -3), ruff=0., wing=.4, tail=.4), -2), (dict(hip=(1, 0), chest=(3, 1), head=(6, 2), ruff=.8, spin=.3, grin=1, wing=-.4, tail=.2), 4), (dict(hip=(2, -1), chest=(5, 2), head=(10, 3), ruff=1.1, spin=.6, grin=1, wing=-.7, tail=-.4, fn=(5, 0)), 3), (dict(chest=(1, 1), head=(3, 1), ruff=.5, spin=.4), -3))
pose_c = blow('c', (dict(), 0), (dict(hip=(0, 2), chest=(-3, 2), head=(-6, 3), tail=-.6, gill=.3), -1), (dict(hip=(2, -4), chest=(-2, 4), head=(-5, 7), hn=(3, 5), hf=(4, 6), tail=.6, gill=1., wing=.5), 2, 'up'), (dict(hip=(-5, -5), chest=(0, 3), head=(-2, 5), hn=(-6, 5), hf=(-7, 7), tail=1., swing=1., gill=1., wing=.9, grin=1), -8, 'left'), (dict(hip=(2, 1), chest=(0, 1), head=(-2, 1), tail=.3, gill=.5), 0))
SCENES = dict(arms_a=arms('a'), arms_b=arms('b'), arms_c=arms('c'), pose_a=pose_a, pose_b=pose_b, pose_c=pose_c, shape_whirl=shape_whirl, shape_load=shape_load, shape_drill=shape_drill, shape_ring=shape_ring, shape_gust=shape_gust); LEVELS = dict(pose_a=(2,), pose_b=(2,), pose_c=(2,))
SCENES.update(twister_moves.MOVES)
SCENES.update(twister_play.PLAY); LEVELS.update(big_a=(2,), big_b=(2,), big_c=(2,), fight_a=(3,), fight_b=(3,), fight_c=(3,))
SCENES.update(twister_ruff.RUFF)
