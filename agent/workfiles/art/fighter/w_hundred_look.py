# w_hundred_look.py: SCENES['look'], the three of The Hundred on one field, each strikes once in turn: 1 cloth fists that smoke, one straight | 2 coals
# in the wraps, a step drops one, an uppercut | 3 hands of flame, held: it rains fists, each greater, the last taller than he is. Worn: what burns on
# him as long as he lives; drop, lay_down, breath: small parts the other clips can use
import w_hundred as hd
from w_hundred_art import *
def fold(c, f, way=1, n=9):                          # it bends round what struck it, then its own weight straightens it
    def g(a, k): z = 1 - k / (n - 1); f.lean = (.4 if f.big else .75) * way * z; f.sq = 1 - (.06 if f.big else .2) * z
    c.lay(g, n)
def wait(n, fn):                                     # fn after n frames, from a script
    for _ in range(n): yield
    fn()
class Worn:
    """a man and what burns on him, at rest too: 1 a wisp off one fist, then the other | 2 embers in the wraps, a spark falls | 3 both hands are flames"""
    def __init__(s, c, x, y, level):
        s.c, s.level, s.big_ = c, level, 1.0; s.me = Lad(c, x, y, level, hd.Coals(level, c)); s.old = []; s.quiet = 0; c.front.append(s.draw)
    def draw(s, a, t):
        me, c, L = s.me, s.c, s.level; H_ = [me.hand(0), me.hand(1)]
        if L == 1 and not s.quiet: k = t % 34; n = t // 34 % 2; x, y = H_[n]; h = min(1, k / 9) * min(1, (34 - k) / 10) * 12; smoke(a, c.lit, x + me.f * 2, y - 3 - k * .12, h, 2.4, t, n + 3, 0, .25 * me.f) if h > 3 else None
        if L == 2 and t % 13 == 4: x, y = H_[t // 13 % 2]; c.burst('ember', x + me.f * 2, me.y + 1, max(1, me.y - y), 2, .5, 0, 180, lift=.5, life=16)
        if L == 3:
            if not me.calm and max(x for x, _ in H_) > me.x + 8:
              for n, (x, y) in enumerate(H_): lick(a, c.lit, x + me.f, y - 1, (3.0 + .5 * math.sin(t * .7 + n * 2)) * s.big_, 90 + 32 * me.f, 1, t + n * 5, n + 2, 2, 3.0)
            if t % 9 == 2: x, y = H_[t // 9 % 2]; c.burst('ember', x + me.f * 3, me.y + 1, max(1, me.y - y + 4), 1, .6, 0, 180, lift=1.0, life=20)
    def load(s, n, S=5.0, k0=0):                     # a fist of coal gathers round his own as he draws it back
        me = s.me; s.c.lay(lambda a, k: fist(a, s.c.lit, *me.hand(0), 2.5 + (S - 2.5) * (k + 1) / n, 0, me.f, s.c.t, .8, heat=-.2 + .3 * k / n, seed=2), n)
def drop(c, x, y, up, seed=1, vx=-.4):               # glowing flakes come off his wraps at chest height, turn over in the air and are burnt out before they land
    g_ = random.Random(seed * 7 + c.t); F = [(g_.uniform(-3, 3), g_.uniform(-3, 3), g_.uniform(-.5, .1) + vx, g_.uniform(0, 6), g_.randint(20, 32), i % 3) for i in range(9)]
    def g(a, k):
        for dx, dy, v, ph, life, big_ in F:
            z = k / life
            if z >= 1: continue
            X, Y = x + dx + v * k + 1.6 * math.sin(k * .35 + ph), y - up + dy - 7 * math.sin(min(1, z * 1.3) * math.pi) * .8 + max(0, up - 5) * z * z * .8; turn_ = math.sin(k * .5 + ph) > 0
            for (p, q), col in ({(0, 0): 'W' if z < .3 else 's', (1, 0): 's', (-1, 0 if turn_ else 1): 'r', (1, -1 if turn_ else 1): 'r', (2, -1 if turn_ else 0): 'r'} if big_ and z < .6 else {(0, 0): 's' if z < .7 else 'r', (1, 0 if turn_ else 1): 'r'}).items(): dot(a, X + p, Y + q, col, c.lit)
    c.lay(g, 33)
def lay_down(c, f, way=1, n=7, to=8):                # the big one goes over on its back, horn up, and lies there struck
    f.stunned = 999; f.grip = True; x = f.x
    def g(a, k): z = 1 - (1 - (k + 1) / n) ** 2; f.turn = 84 * way * z; f.x = x + to * z * way; f.lift = 5 * math.sin(math.pi * z)
    c.lay(g, n); c.each.append(lambda sc, t, t0=c.t: c.thud(f.x, f.y, 1.2) if t == t0 + n else None)
def breath(me, n, deep=.2):                          # he pants after it: hands on his knees, back up and down, smoke off the hot wraps, two puffs a hand ahead of him
    c = me.c; p = P['crouch'].but(sink=2, near=(5, -5), far=(7, -6), lean=.6, feet=((-5, 0), (5, 0))); t0 = c.t
    def g(a, k):
        for j, (x, y) in enumerate((me.hand(0), me.hand(1))): h = 13 * min(1, k / 6, (n + 6 - k) / 8); smoke(a, c.lit, x + me.f * (4 + 5 * j), y - 2 - k * .1, h, 2.6, c.t, 4 + j, 0, .2 * me.f) if h > 3 else None
    c.lay(g, n + 6)
    def at(i):
        z = math.sin(i * .62); me.p = p.but(lean=.6 + deep * z, sink=2 + (z > .2) - (z < -.5)); me.gust = (0, .25 * z)
        if i in (4, 14): c.puff(me.x + 19 * me.f, me.y + 1, 12, 3.6, 'WWyb', 13, vx=.6 * me.f)
    return me.keep(n, p, at)
def look():
    from w_hundred_play import clods, embers
    c = Air(seed=27); c.turf = clods(c); fire = Fire(c); marks = Prints(c); one, two, six = (Worn(c, x, y, L) for x, y, L in ((26, 40, 1), (18, 99, 2), (90, 72, 3))); f1, f2 = crab(c, 78, 40, lambda: (70, 40), .4), crab(c, 60, 99, None); f3, f4, f5 = crab(c, 184, 40, lambda: (160, 42), .35), crab(c, 180, 103, lambda: (158, 102), .35), big(c, 190, 76, lambda: (166, 76), .3); F = P['guard'].but(sink=0)
    for f in (f1, f2, f3, f4, f5): f.dir = 'left'; f.z = 900
    def act1():
        me = one.me; yield from me.stand(8); keys.say('1: a fist in smoking cloth'); keys.tap('light'); one.quiet = 1; one.load(7, 6); yield from me.play(Key(P['wind'].but(near=(-8, -10), sink=1, lean=-.2), 5, -2)); yield from me.keep(2); x, y = me.x + 14, me.y - 9; me.gust = (-.5, .4)
        def land(X, Y): f1.hit(2.0, 0, 1.8, 200, scrap=False); embers(c, f1, 6); fold(c, f1); f1.over.append(burnt(-3, -8, c.t, c)); c.shake(3); c.turf(X + 14, 42, 4, 2)
        fire.throw((x + 4, y), (f1.x - 21, y + 1), 6, 13.5, 3, 3, 7, land, push=5, tail=1.6); yield from me.play(Key(P['cross'].but(lean=.4, sink=0), 2, 6, how='into', smear='n')); yield from me.keep(7); one.quiet = 0
        yield from me.play(Key(P['guard'].but(sink=0, near=(7, -8), far=(4, -9)), 6, -4, how='both'))
        yield from me.keep(10, fn=lambda i: setattr(me, 'p', me.p.but(near=(7 + (1, -1)[i // 2 % 2], -8))))       # shakes the hot hand out
        yield from me.settle(8); yield from me.stand(200)
    def act2():
        me = two.me; yield from me.stand(34); keys.say('2: each step sheds embers'); drop(c, me.x + 3, me.y + 1, 8, 1); yield from me.go(9, .9); drop(c, me.x + 3, me.y + 2, 8, 2); yield from me.go(6, .9)
        keys.tap('light'); me.gust = (.2, .5); two.load(7, 7); yield from me.play(Key(P['crouch'].but(near=(-3, -3), far=(6, -9), sink=3, lean=.35), 6, 2)); yield from me.keep(1); x, y = me.x + 20, me.y - 6
        def land(X, Y): f2.hit(.12, 0, 4.2, 200, 17, scrap=False); embers(c, f2, 6); f2.over.append(burnt(-3, -8, c.t, c)); c.shake(4); c.burst('ember', X, me.y + 1, me.y - Y + 12, 12, 2.2, 0, 360, lift=1.8, life=26); c.stop = max(c.stop, 1); f2.flash = 1
        def up(X, Y, S, k):                          # it sits on the knuckles all the way up, turned over by them
            f2.lift = max(f2.lift, me.y - (Y - S) - 3); f2.stunned = 200; f2.turn = -14 * k; f2.vu = .4
        me.gust = (.1, -1.2); me.flare = .5; c.turf(x, me.y + 1, 7, 2.4); fire.throw((x, y), (me.x + 25, me.y - 25), 7, 13.5, 3, 4, 8, land, ang=-90, tail=1.5, how=1.2, carry=up, wings=62); yield from me.play(Key(P['upper'].but(near=(11, -15), far=(-4, -7), lean=.12), 2, 3, how='into', smear='n', lift=3)); yield from me.keep(6)
        drop(c, me.x + 40, me.y - 1, 28, 5, .3)
        yield from me.play(Key(P['guard'].but(sink=1), 6, how='both', lift=0)); me.flare = 0; yield from me.settle(8); yield from me.stand(200)
    def act3():
        me = six.me; yield from me.stand(14)
        for a_, b_ in (((7, -8), (3, -5)), ((3, -5), (8, -9)), ((7, -9), (4, -5)), ((3, -5), (7, -7))): yield from me.play(Key(F.but(near=a_, far=b_, lean=.06 * (a_[0] - 5)), 11, how='both'))      # he rolls his fists, the fire comes late
        yield from me.settle(6); yield from me.stand(16); keys.say('3: held, it rains fists'); keys.press('light', 3); c.want = .35; c.lamp['3'] = lambda: (140, 70, 96); yield from me.play(Key(P['wind'].but(near=(-8, -10), far=(8, -9), sink=1, lean=-.15), 6, -2)); keys.stage(1); me.flare = .4
        T = ((0, 5, 7.5, f5), (-1, -26, 8, f3), (1, 24, 8, f4), (0, -4, 9, f5), (-1, -30, 9.5, f3), (1, 28, 9.5, f4), (0, 3, 10.5, f5), (0, -5, 11.5, f5))
        for i, (side, dy, S, f) in enumerate(T):
            near_ = i % 2 == 0; p = (P['cross'] if near_ else P['jab']).but(sink=0, lean=.6 if near_ else .2); hx, hy = me.x + 15, me.y - 9; tx, ty = f.x - S - 8 + (8 if f.lift > 6 else 0), f.y - 9 - min(20, f.lift) + (dy if f is f5 else 0)
            def land(X, Y, f=f, S=S, i=i): fold(c, f); f.hit((1.7 if f.big else 1.15) + .1 * i, (0, -.5, .5)[(f is f3) + 2 * (f is f4)], 1.8 + .1 * i, 200, 11, scrap=False); embers(c, f, 6); f.over.append(burnt(-3 + i % 3, -8 - (i * 5 % 11 if f.big else 0), c.t, c)); c.shake(2)
            fire.throw((hx, hy), (tx, ty), 4.5, S, 5, 1, 3, land, tail=2.2); me.gust = (.35 if near_ else -.3, .6); yield from me.play(Key(p, 1, 1.5, how='into', smear='n' if near_ else 'f')); yield from me.keep(2); me.flare = .4 + .06 * i
            if i in (2, 5): keys.stage(2 + (i == 5)); keys.say('3: each is greater than the last') if i == 5 else None
        keys.let('light'); six.load(6, 9); me.flare = 1; me.gust = (-.5, .8); c.want = .6; yield from me.play(Key(P['wind'].but(near=(-9, -11), sink=2, lean=-.35), 5, -3, how='both')); yield
        def last(X, Y): f5.hit(3, 0, 0, 999, scrap=False); embers(c, f5, 6); f5.over.append(burnt(-2, -14, c.t, c)); lay_down(c, f5, 1, 8, 13); c.stop = 3; c.lay(lambda a, k: splash(a, c.lit, X + 20, me.y - 9, 26, 0, 8, 4, 80, k // 2), 8, back=True); c.shake(8); c.burst('ember', X + 16, 77, 10, 22, 3.6, 0, 200, lift=2.4, life=34); c.turf(X + 14, 78, 12, 3.4)
        t0 = c.t; x0 = me.x + 13; c.back.insert(0, lambda a, t: fan(a, c.lit, x0, 76, 66, 19, t, min(1, max(0, t - t0) / 5), max(.15, 1 - (t - t0) / 60), 3, heap=False))
        fire.throw((me.x + 18, me.y - 10), (f5.x - 24, me.y - 9), 9, 20, 4, 5, 9, last, push=15, tail=1.8, heat=.08, how=1.3); yield from me.play(Key(P['cross'].but(lean=.55, sink=0), 2, 6, how='into', smear='n')); yield from me.keep(12); c.want = 0
        for i, (dx, dy) in enumerate(((58, -11), (70, 10))): c.lay(lambda a, k, i=i, dx=dx, dy=dy: lick(a, c.lit, x0 + dx - 8, 77 + dy, (3.2 - .4 * (i % 2)) * min(1, (k + 1) / 4, max(.45, (60 - k) / 30)), 90 + 5 * i, 1, c.t + i * 4, i + 2), 60, back=True)
        me.flare = .4; yield from me.play(Key(P['crouch'].but(sink=1, near=(5, -4), far=(6, -5), lean=.55, feet=((-4, 0), (4, 0))), 6, -3, how='both')); me.flare = .1; yield from breath(me, 9); me.flare = 0; yield from me.settle(8); yield from me.stand(200)
    keys.say('fists of coal'); return c.film(act1(), act2(), act3(), n=168)
