# fronts.py: chapter 7, two fires: fire.py c_* with its heavies as they were, the light press anew. a the pack, b the breaker, c the sickle. fires and shine: fronts_fire.py
from fronts_fire import *
from fronts_pack import *
import fronts_moves as moves
import fronts_play as play
NS = gait.types.SimpleNamespace
def done(c, g, n): c.run(g, n=n); c.sc._close(); return c.sc.frames[:n]
def bare(L): c = Stage(); c.me = NS(x=-90., y=82., f=1, hidden=True, level=L); c.lv = L; Shine(c); return c
def start(L, x=60, y=82, on=1.):
    c = Stage(); c.lv = L; Shine(c); me = Shone(c, x, y, L); st = Stove(me, on, 0); L == 3 and tremble(c, me, lambda: st.on > .5 and not me.black); life_of(c, me, st); return c, me, st
def both(*G):
    G = list(G)
    while G: G = [q for q in G if next(q, 7) != 7]; yield
def arms(L):
    """his chest as it was; new: what its light does to him, to the turf, to who stands before him"""
    c, me, st = start(L, 62, 84); f = Lit(c, 138, 88)
    def g():
        strip.say(('one crack in his breast', 'bars, a fire behind them, his throat glows', 'an open breast, a white heart, the grass is lit')[L - 1]); yield from me.stand(34); strip.stick(1); yield from me.go(34); strip.stick()
        strip.say('it falls on the one before him'); yield from c.hold(26, lambda i: setattr(me, 'glow', .5 + .8 * math.sin(math.pi * i / 26))); strip.stick(-1); yield from me.turn('down'); yield from me.stand(10); yield from me.turn('left'); yield from me.go(-34); strip.stick(); yield from me.stand(60)
    return done(c, g(), 126)
def shape_pack(L):
    """it runs from tuft to tuft, lies down flat, and stands up tall. 2 two become one. 3 the great one lets small ones go to both sides"""
    c = bare(L); Glow(c); Y = [(58, 0, 74), (76, 5, 96), (96, 2, 60), (88, 9, 108), (68, 7, 118)][:L + 2]; z = 1.05 + .08 * L
    def g():
        yield from wait(3); R = [Hound(c, 24, y, 11 + 7 * i, z, w, y, f, 1, True) for i, (y, w, f) in enumerate(Y)]; yield from wait(56)
        for i, q in enumerate(R):
            if L > 1 and i == 3: continue
            L > 2 and i == 1 and setattr(q, 'landed', lambda q: q.hard and splits(q)); c.go(after(7 * i, later(lambda q=q, i=i: q.call(56, with_=R[3] if L > 1 and i == 1 else None))))
        yield from wait(80)
    return done(c, g(), 126)
def shape_breaker(L):
    """it rises, bends, breaks; the second rides up on it, higher"""
    c = bare(L); a = Wave(c, 52, 88, 7 + L, 16 + 2 * L, 3); b = Wave(c, 40, 88, 8 + L, 23 + 3 * L, 7, hard=True)
    def g(): yield from wait(3); yield from both(a.life(), after(24, b.life(10, 8, 5, 34))); yield from wait(60)
    return done(c, g(), 104)
def shape_sickle(L):
    """opens left, opens right, closes: where its ends meet it stands up"""
    c = bare(L); R = 27 + 3 * L
    def g():
        yield from wait(3); yield from Sickle(c, 100, 84, R, 13 + 2 * L, 2).sweep(150, 40); yield from wait(28); yield from Sickle(c, 100, 84, R, 13 + 2 * L, 5).sweep(40, 150); yield from wait(28); s = Sickle(c, 100, 84, R, 14 + 2 * L, 9); s.long, s.a0, s.left, s.right, s.high = 8, 58., 58., 58., 18 + 2 * L
        yield from s.sweep(192, 192, 17); lick(c, 100 + R * 1.1, 84, 3, 1.9, 22); yield from wait(70)
    return done(c, g(), 150)
def shape_shine(L):
    """what the light does: a fire runs between a small one and a big one; tufts, rims, shadows, the black it leaves"""
    c = bare(L); a = Lit(c, 78, 72); b = Lit(c, 128, 98, big=True); a.dir = 'right'
    def g(): yield from wait(3); q = Runner(c, 30, 86, 21, 1.25 + .1 * L, 0, 86, 130); yield from wait(150)
    return done(c, g(), 84)
POSES = dict(
    a=[dict(hip=(-3, 5), chest=(-5, -5), head=(-4, -3), wing=.5, tail=.5, fn=(1, 16), ff=(3, 1), hn=(1, 0), hf=(2, 0), mane=.4, hot=1),
       dict(hip=(2, 0), chest=(6, 4), head=(5, 6), wing=-.5, tail=-.2, fn=(17, 1), ff=(1, 0), hn=(-5, 0), hf=(-4, 0), grin=1, hot=2),
       dict(hip=(0, 3), chest=(0, -5), head=(2, -4), wing=.2, tail=.2, fn=(6, 0), ff=(11, 15), hn=(-1, 0), hf=(-2, 0), hot=1),
       dict(hip=(-5, 7), chest=(-4, -11), head=(-3, -7), wing=.9, tail=.7, fn=(8, 19), ff=(12, 21), hn=(0, 0), hf=(-1, 0), mane=.5, hot=2),
       dict(hip=(4, -4), chest=(8, 7), head=(7, 9), wing=-.8, tail=1, fn=(18, 0), ff=(20, 0), hn=(-6, 0), hf=(-7, 0), grin=1, hot=2)],
    b=[dict(hip=(-6, 5), chest=(-9, 6), head=(-8, 2), wing=.3, tail=-.3, fn=(-3, 0), ff=(-2, 0), hn=(-2, 0), hf=(-1, 0), hot=1),
       dict(hip=(1, 0), chest=(7, 9), head=(3, -1), wing=-.4, tail=.2, fn=(9, 1), ff=(4, 0), hn=(-7, 0), hf=(-10, 0), hot=2),
       dict(hip=(-7, 6), chest=(-10, 9), head=(-11, 5), wing=.7, tail=-.5, fn=(-4, 0), ff=(-2, 0), hn=(1, 0), hf=(2, 0), hot=1),
       dict(hip=(5, -3), chest=(12, 9), head=(9, 0), wing=-1, tail=.7, fn=(17, 3), ff=(20, 2), hn=(-13, 1), hf=(-16, 2), lift=2, grin=1, hot=2),
       dict(hip=(3, 3), chest=(8, 10), head=(8, 7), wing=.6, tail=.3, fn=(12, 0), ff=(15, 0), hn=(-3, 0), hf=(-6, 0), grin=1, hot=2)],
    c=[dict(hip=(-2, 2), chest=(-5, 3), head=(-14, 10), wing=.2, tail=.4, fn=(-1, 0), ff=(4, 0), hn=(0, 0), hf=(1, 0), hot=1),
       dict(hip=(1, 0), chest=(3, 5), head=(8, 12), wing=-.4, tail=-.4, fn=(7, 0), ff=(3, 0), hn=(-3, 0), hf=(-2, 0), grin=1, hot=2),
       dict(hip=(2, 1), chest=(5, -3), head=(9, -9), wing=-.6, tail=-.5, fn=(8, 0), ff=(9, 3), hn=(-4, 0), hf=(-5, 0), grin=1, hot=2),
       dict(hip=(-4, 4), chest=(-5, -7), head=(-11, -11), wing=.8, tail=.6, fn=(5, 7), ff=(9, 9), hn=(0, 0), hf=(1, 0), mane=.6, hot=2),
       dict(hip=(3, 0), chest=(8, 6), head=(11, 13), wing=-.8, tail=.9, fn=(12, 0), ff=(14, 0), hn=(-6, 0), hf=(-8, 0), grin=1, hot=2)])
def pose(name):
    def f(L):
        c, me, st = start(L, 92, 88, 0.); me.calm = False; me.steps_ = False; me.glow = 1.
        def g():
            for black in (True, False):
                me.black = black; st.on = 0. if black else 1.; strip.say('one blow, five key poses' if black else 'the same, lit')
                for q in POSES[name]: me.m = {**gait.REST, **q}; yield from wait(3)
        return done(c, g(), 30)
    return f
SCENES = dict(**{n: getattr(play, n) for n in ('a_big', 'b_big', 'c_big', 'a_fight', 'b_fight', 'c_fight') if hasattr(play, n)}, **{n: getattr(moves, n) for n in ('a_light', 'a_heavy', 'b_light', 'b_heavy', 'c_light', 'c_heavy')}, arms=arms, shape_pack=shape_pack, shape_breaker=shape_breaker, shape_sickle=shape_sickle, shape_shine=shape_shine, **{'pose_' + n: pose(n) for n in POSES}); LEVELS = {**{a + '_big': (2,) for a in 'abc'}, **{a + '_fight': (3,) for a in 'abc'}, **{'pose_' + n: (2,) for n in POSES}, }
