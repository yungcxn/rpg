"""the Paws (chapter 10): claws and pads, his own flesh. a It Stays Under Me: a broad paw set on a small foe. b It Strikes Again: burning prints, a burning sole comes down on each.
c The Carpet: digging claws pull the turf in, then rip it off. his feet: paws_feet.py, the prints: paws_print.py, the burning sole: paws_sole.py, the turf: paws_sod.py"""
from paws_print import *
from paws_sod import *
import paws_moves, paws_play, paws_under
def arms(kind):
    def go(L):
        """he stands, a paw lives; walks; from the front, from behind; home"""
        c = Stage(); me = Dragon(c, 74, 84, L, rest=stand(kind, L)); F = paws_under.FeetA(me) if kind == 'a' else Feet(me, kind); c.until = 118 * (kind != 'c'); live(c, me, F)
        def g(): yield from me.stand(36); yield from me.go(26, 0); yield from me.turn('down'); me.calm = kind == 'a'; yield from me.stand(12); yield from me.turn('up'); me.calm = kind == 'a'; yield from me.stand(6); yield from me.turn('left'); yield from me.go(-26, 0); yield from me.turn('right'); me.calm = kind == 'a'; yield from me.stand(8)
        return (paws_moves.film if kind == 'a' else film)(c, g(), 130)
    return go
def live(c, me, F):
    """what a paw does while he waits: a kneads, b turns the glowing sole and smokes, c taps the claws"""
    R = dict(me.rest)
    def d(sc, t):
        if F.kind == 'b': burns(c, me, F, sc, t)
        if not me.calm or me.dir not in ('left', 'right'): return
        u = 0 if getattr(c, 'over', 0) else t % 36
        if F.kind == 'a': k = math.sin(max(0, min(1, (u - 8) / 16)) * math.pi); me.rest['ff'] = (R['ff'][0] + k, 4.5 * k)
        if F.kind == 'b': F.heat = .5 + .4 * math.sin(u / 36 * math.tau); t % (22 - 5 * me.level) == 0 and c.rise_('ash', me.at('near')[0] + 2 * me.f, me.y, me.at('near')[2] + 3, 1, 3, .5, 20)
    c.each.append(d)
def burns(c, me, F, sc, t):
    """b: a lifted sole lights the grass at 2, at 3 smoke stands up where one comes down"""
    if me.level < 2 or me.hidden: return
    was = F.up or {}; F.up = {}
    for n in ('near', 'far', 'hnear', 'hfar'):
        x, y, u = me.at(n); u = F.up[n] = max(0, u - me.m['lift']) if me.dir in ('left', 'right') else me.m[dict(near='fn', far='ff', hnear='hn', hfar='hf')[n]][1]; big = n[0] != 'h'
        if u > 1.2: r = (6.5 + me.level) * (1 if big else .7); sc.flat(Cell({(a, b): 's' if math.hypot(a / r, b / r / .4) < .5 else 'o' for a in range(-round(r), round(r) + 1) for b in range(-round(r * .4), round(r * .4) + 1) if math.hypot(a / r, b / r / .4) + .9 * (soft(a * 1.3, b * 2, 3) - .5) < .85 + .12 * math.sin(t * .9 + 9 * big) and noise2((a + px_(x)) // 2, b, 4) > .3}, True), x + 1.5 * me.f, y)
        if me.level == 3 and u <= .7 < was.get(n, 0) and me.dir in ('left', 'right'):
            big and c.each.append(lambda sc, q, x=x + 16 * me.f, y=y, t0=t: q - t0 < 20 and sc.put(Cell(smoke(.8, 0, 0, q - t0, t0 % 7, (q - t0) / 24), True), x - (q - t0) * .15 * me.f, y, lift=2 + (q - t0) * .3, shadow=False, z=2))
# ---- step 1: each thing alone on the grass
def alone(rows, n=120):
    c = Stage(); me = Dragon(c, -90, 80, 1); me.hidden = True; me.shadow_ = False; S = []; c.go = S.append; rows(c); return c.film(*S, n=n)
def shape_under(L):
    """a: he sets the paw on a small one, never a leg without him"""
    c, me = paws_moves.begin('a', L, 60, 84, live); f = Foe(c, 100, 83)
    def g(): yield from wait(4); P = yield from paws_moves.pins(c, me, f); yield from wait(20); P.alive = False; paws_moves.broke(f, 1.4, 9, 1.); paws_moves.hole(c, f.x, f.y, 30); yield from paws_moves.home(me, 60)
    return paws_moves.film(c, g(), 118)
def shape_print(L):
    """b: into the grass, on a small one, on a big one; it glows, dims, goes"""
    R = (7.5, 9.5, 11.5)[L - 1]
    def rows(c):
        a, b = Foe(c, 100, 84), Foe(c, 158, 84, True)
        def g():
            yield from wait(4); Print(c, 34, 84, L); turf(c, 34, 84, R, 5 + 3 * L, 1); c.jolt = L; yield from wait(8); a.hit(1, 0, 0, 8); Print(c, 0, 0, L, on=a); yield from wait(8); b.hit(1, 0, 0, 8); Print(c, 0, 0, L, on=b)
        c.go(g())
    return alone(rows, 116)
def shape_fall(L):
    """b: prints of three depths, on each the burning sole"""
    R = (9, 11.5, 14)[L - 1]
    def rows(c):
        def g(x, y, k, w, s): p = Print(c, x, y, (1, 2, 3)[(k > .9) + (k > 1.1)], life=56); yield from wait(w); p.hot = .5; yield from fall(c, x, y, R * k, L, s)
        c.go(g(38, 84, .8, 8, 3)); c.go(g(92, 80, 1, 12, 5)); c.go(g(154, 86, 1.16, 16, 8))
    return alone(rows, 92)
def shape_sod(L):
    """c: jerked in folds, then the wave runs out under it, slabs, bare earth"""
    def rows(c):
        S = Sheet(c, 44 - 8 * L, 62, (90, 116, 140)[L - 1], (24, 31, 36)[L - 1], L)
        def g():
            yield from wait(4); yield from S.tear(S.n, 8)
            for i in range(1 + L): yield from S.jerk(9, (5, 7.5, 6, 8)[i], 10 + 13 * i, (8, 10, 8, 11)[i]); yield from wait(8)
            yield from S.rip(); yield from wait(4)
        c.go(g())
    return alone(rows, 120)
SHAPES = dict(shape_under=shape_under, shape_print=shape_print, shape_fall=shape_fall, shape_sod=shape_sod)
# ---- one blow of each: five key poses, black, then lit
POSES = dict(
    a=[dict(), dict(hip=(-2, 2), chest=(-4, -5), head=(-3, -3), fn=(4, 15), ff=(1, 0), wing=.3, tail=-.2), dict(hip=(0, 0), chest=(2, 0), head=(2, 3), fn=(12, 9), ff=(-1, 0), wing=-.1, tail=.3, grin=1),
       dict(hip=(3, -2), chest=(7, 5), head=(1, 8), fn=(13, 0), ff=(3, 0), hn=(-3, 0), hf=(-5, 0), wing=-.4, tail=.7, grin=1), dict(hip=(3, -1), chest=(6, 3), head=(4, 1), fn=(13, 0), ff=(3, 0), wing=-.1, tail=.3)],
    b=[dict(), dict(hip=(-3, 4), chest=(-4, -8), head=(-4, -7), fn=(9, 17), ff=(2, 0), tail=-.4, wing=.5, grin=1), dict(hip=(-3, 4), chest=(-3, -12), head=(-3, -9), fn=(10, 22), ff=(13, 19), tail=-.5, wing=.9, grin=1),
       dict(hip=(1, -3), chest=(5, 7), head=(5, 9), fn=(9, 0), ff=(14, 0), hn=(-3, 0), hf=(-4, 0), tail=1, wing=.7, flap=-2, grin=1), dict(hip=(0, 0), chest=(2, 3), head=(2, 3), fn=(7, 0), ff=(10, 0), tail=.4, wing=.3)],
    c=[dict(), dict(hip=(1, 0), chest=(6, 3), head=(6, 5), fn=(13, 7), ff=(17, 4), hn=(-3, 0), hf=(-5, 0), wing=-.3, tail=.5), dict(hip=(1, 1), chest=(7, 6), head=(5, 8), fn=(14, 0), ff=(18, 0), hn=(-3, 0), hf=(-5, 0), wing=-.5, tail=.6, grin=1),
       dict(hip=(-9, 5), chest=(-6, 5), head=(-5, 1), fn=(0, 0), ff=(4, 0), hn=(-3, 0), hf=(-6, 0), wing=.4, tail=-.5, grin=1), dict(hip=(-3, 2), chest=(-2, 2), head=(0, 0), fn=(1, 0), ff=(7, 0), wing=.1)])
def pose(kind):
    def f(L):
        c = Stage(); me = Dragon(c, 84, 88, L, rest=stand(kind, L)); Feet(me, kind); me.calm = False; me.steps_ = False
        def g():
            for black in (1, 0):
                me.tint = {k: 'k' for k in RGB if len(k) == 1} if black else None
                for q in POSES[kind]: me.m = {**(gait.REST if q else me.rest), **q}; yield from wait(3)
            me.m = dict(me.rest)
        return film(c, g(), 34)
    return f
SCENES = {**SHAPES, **{'arms_' + k: arms(k) for k in 'abc'}, **{'pose_' + k: pose(k) for k in 'abc'}}; LEVELS = {'pose_' + k: (2,) for k in 'abc'}
MOVES = {n: f(live) for n, f in paws_moves.MOVES.items()}; SCENES.update(MOVES); LEVELS.update({n: (1, 2, 3) for n in MOVES})
PLAY = {n: f(live) for n, f in paws_play.PLAY.items()}; SCENES.update(PLAY); LEVELS.update({n: (2,) if 'big' in n else (3,) if 'fight' in n else (1,) for n in PLAY})
SCENES.update({n: f(live) for n, f in paws_under.MOVES.items()})      # set a is all in paws_under.py
