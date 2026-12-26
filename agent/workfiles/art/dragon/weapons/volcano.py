"""the Volcano (chapter 5): three ways for the ground to rise. a the ridge of his back is basalt: pillars, and he leans on them. b his breast is crust over melt: he presses here,
it comes up there. c a crater on his back: the hill was him. the stone, turf and melt: volcano_rock.py, what he wears: volcano_arms.py"""
from volcano_play import *

# ---- step 1: each thing alone on the grass
def alone(L, rows, n=120):
    c = Stage(); me = Dragon(c, -90, 80, L); me.hidden = True; me.shadow_ = False; S = []; c.go = S.append; rows(c); return c.film(*S, n=n)
SIZE = {1: (6.5, 25), 2: (7.5, 31), 3: (8.5, 38)}
def shape_pillar(L):
    """one shoots up, stands, sinks; then the second blow's two, no two alike"""
    r, h = SIZE[L]
    def rows(c):
        def one(x, y, r, h, seed, w, lean=0, stand=50):
            p = Pillar(c, x, y, r, h, L, seed, lean, 0); p.stands = stand; yield from wait(w); yield from p.shoot()
            for i in range(stand):
                if L == 3 and i % 3 == 0 and i < 30: p.m = getattr(p, 'm', None) or Melt(c, 1.2); p.m.spurt(x + random.uniform(-6, 7), y + 3, 2, random.uniform(-.5, .5), .25, .8, 1.7, 16, .2)
                yield
            yield from p.sink()
        c.go(one(46, 84, r, h, 4, 4)); c.go(one(104, 82, r * .9, h * .78, 11, 12)); c.go(one(119, 88, r, h, 7, 15)); c.go(one(164, 86, r, h * 1.05, 9, 24, 32, 40))
    return alone(L, rows, 104)
def shape_fall(L):
    r, h = SIZE[L]; n = L + 2; S = (4, 11, 7, 2, 9)
    def rows(c):
        def g():
            A = [Pillar(c, 28 + i * (r * 2.9) + 2 * (i % 2), 80 + (0, 5, -1, 4, 1)[i], r * (1, .86, 1.08, .92, 1)[i], h * (.9, 1.05, .84, 1.12, .95)[i], L, S[i], 0, (6, -4, 5, -3, 2)[i], z=i * .1) for i in range(n)]
            for p in A: p.up = 1
            yield from wait(10); yield from topple(c, A, 2 + L); yield from wait(26); [c.go2(p.sink(20)) for p in A]; yield
        c.go2 = lambda q: c.scripts.append(q); c.go(g())
    return alone(L, rows, 110)
def shape_swell(L):
    def rows(c):
        def g(x, y, R, H, w, seed): yield from wait(w); c.jolt = 2 + L; heave(c, x, y, R, H, L, 16, seed); yield
        c.go(g(48, 82, 11 + 2 * L, 10 + 2 * L, 4, 3)); c.go(g(132, 80, 15 + 3 * L, 13 + 3 * L, 16, 5))
    return alone(L, rows, 70)
def shape_dome(L):
    def rows(c):
        R, H = (25, 30, 35)[L - 1], (20, 25, 30)[L - 1]
        def g(): yield from wait(3); h = heave(c, 100, 82, R, H, L, None, 5, 40, n=7 + L, grow=lambda k: ease01(k / 40)); yield from wait(52); h.out = True; fling(c, h, 2.6 + .3 * L); patch(c, 100, 82, R * .6, 44, L); c.jolt = 4; yield
        c.go(g())
    return alone(L, rows, 110)
def shape_slabs(L):
    def rows(c):
        def g(): yield from wait(5); c.jolt = 3 + L; slabs(c, 100, 80, (24, 30, 36)[L - 1], L, 34, 4, 4.5 + .5 * L); yield
        c.go(g())
    return alone(L, rows, 74)
def shape_lump(L):
    def rows(c):
        for i in range(L): Shot(c, (16, 84, 14), ((112, 152, 178)[i], (86, 78, 92)[i], 0), (52, 60, 46)[i], (30, 34, 36)[i], (4.6, 5.2, 5.8)[L - 1] * (1, .8, .9)[i], L, i + 1, 3 + i * 7)
    return alone(L, rows, 104)
def shape_erupt(L):
    def rows(c):
        def g(): yield from wait(5); cracks(c, 100, 90, 22, 6, 4, 60, 1, 5); yield from wait(5); h = heave(c, 100, 90, 15 + 3 * L, 9, L, None, 3, 3); fling(c, h, 2.6 + .4 * L); h.out = True; Column(c, 100, 90, L, 34, 2); patch(c, 100, 90, 15, 70, L); c.jolt = 5; yield
        c.go(g())
    return alone(L, rows, 84)
SHAPES = dict(shape_pillar=shape_pillar, shape_fall=shape_fall, shape_swell=shape_swell, shape_dome=shape_dome, shape_slabs=shape_slabs, shape_lump=shape_lump, shape_erupt=shape_erupt)

# ---- what he wears
NAMES = dict(a='the ridge of his back is basalt', b='breast and belly: crust over melt', c='a crater on his back')
def arms(set_):
    def f(L):
        c = Stage(); me = Dragon(c, 72, 92, L); wear(me, set_)
        def g():
            strip.say(NAMES[set_]); yield from me.stand(22); yield from me.turn('down'); yield from me.stand(16); yield from me.turn('left'); yield from me.stand(6); yield from me.turn('up'); yield from me.stand(16); yield from me.turn('right'); yield from me.stand(22)
        return film(c, g(), 130)
    return f

# ---- one blow of each, five key poses, black, then lit
POSES = dict(
    a=[dict(), dict(hip=(-3, 3), chest=(-6, 3), head=(-7, 3), fn=(-2, 0), ff=(-1, 0), hn=(-1, 0), hf=(-2, 0), tail=.1, wing=-.3), dict(hip=(1, 1), chest=(3, 1), head=(-1, 5), fn=(4, 3), ff=(5, 0), hn=(-3, 0), hf=(-5, 0), tail=.5, wing=-.5),
       dict(hip=(5, -2), chest=(9, 3), head=(3, 11), fn=(9, 0), ff=(7, 0), hn=(-6, 0), hf=(-9, 0), tail=.9, wing=-.6, grin=1), dict(hip=(3, 0), chest=(6, 1), head=(6, 0), fn=(7, 0), ff=(5, 0), hn=(-3, 0), hf=(-4, 0), tail=.4)],                      # a shoulder against stone: his skull tucked aside
    b=[dict(), dict(hip=(-2, 3), chest=(-3, -7), head=(-4, -8), fn=(3, 9), ff=(5, 11), tail=-.3, wing=.5, grin=1), dict(hip=(0, -2), chest=(2, 5), head=(3, -1), fn=(8, 0), ff=(10, 0), hn=(-2, 0), hf=(-2, 0), tail=.7, wing=.6),
       dict(hip=(0, 5), chest=(2, 10), head=(4, 7), fn=(10, 0), ff=(12, 0), hn=(-3, 0), hf=(-3, 0), tail=1, wing=.9, flap=-1), dict(hip=(0, 2), chest=(0, 4), head=(1, 2), fn=(5, 0), ff=(6, 0), tail=.3, wing=.3)],                                     # his breast flat on the turf, elbows out
    c=[dict(), dict(hip=(-1, 5), chest=(0, 1), head=(1, -2), hn=(1, 0), hf=(1, 0), tail=-.4), dict(hip=(1, -4), chest=(1, 4), head=(2, 7), fn=(3, 0), ff=(4, 0), hn=(-3, 5), hf=(-4, 6), tail=.6, wing=.3),
       dict(hip=(3, -10), chest=(2, 6), head=(3, 12), fn=(3, 0), ff=(5, 0), hn=(-7, 12), hf=(-10, 14), tail=1, wing=.6, grin=1), dict(hip=(0, 2), chest=(0, 0), head=(0, -2), tail=.2)])                                                                   # rump over his head: the crater points ahead
def pose(set_):
    def f(L):
        c = Stage(); me = Dragon(c, 80, 92, L); A = wear(me, set_); me.calm = False; me.steps_ = False
        def g():
            for black in (1, 0):
                me.tint = {k: 'k' for k in RGB if len(k) == 1} if black else None; A.still = bool(black)
                for q in POSES[set_]: me.m = {**gait.REST, **q}; yield from wait(3)
            me.m = dict(me.rest)
        return film(c, g(), 34)
    return f
SCENES = {**MOVES, **SHAPES, **{'arms_' + s: arms(s) for s in 'abc'}, **{'pose_' + s: pose(s) for s in 'abc'}}; LEVELS = {**{n: (2,) if n.endswith('big') else (3,) if n.endswith('fight') else (1,) if n.endswith('rule') else (1, 2, 3) for n in MOVES}, **{'pose_' + s: (2,) for s in 'abc'}}
