# w_kept_b.py: Steps. he stamps tables of rock out of the field and climbs them, each a storey higher (Tab); from high up he comes down harder: heel
# first, or on the last one. b_rule(): two storeys and down, then the same heel from the ground. b_fight(): the scenes.
from w_kept_a import *
from w_kept_shapes import TALL
HEEL = P['stamp'].but(sink=-3, lean=.05, near=(-8, -14), far=(8, -15), feet=((4, 3), (-4, -6))); TUCK = P['leap'].but(sink=-1, lean=.2, near=(-8, -11), far=(8, -12), feet=((-5, -5), (5, -6))); TH = 16
def pieces(c, x, y, seed=1, heat=1, far=1.0):        # a slab that broke: three of it, thrown, each lies alone, then the field takes it
    L = [(Rock(slab(w, w * .8, 6, seed + i), 24, 0, 0, heat, seed + i, 1), vx * far, vu, w) for i, (w, vx, vu) in enumerate(((15, -2.0, 3.0), (11, .7, 4.0), (13, 2.3, 2.6)))]
    def g(a, k):
        for i, (R, vx, vu, w) in enumerate(L):
            T = vu / .19; u = min(k, T); X = x + vx * (u + 3); Y = y + (i - 1) * 3 - vu * u + .19 * u * u; R.az = u * (9 - 6 * i) if k < T else R.az; d = max(0, k - 24 - i * 4) * .9
            if d < 11: R.draw(a, c, X, Y) if k < T else risen(a, c, R, X, Y - 2, d, Y + 4)
    c.lay(g, 80, back=True)
def halves(c, rock, x, y, gy, seed=1):               # a slab that struck lies whole for two frames, then opens along its own glowing break; the halves tip away left and right and sink
    az0 = rock.az * .3; stubs = random.Random(seed); o = stubs.uniform(-5, 5)
    def g(a, k):
        e = max(0, k - 2); d = 1.5 * e ** .75; tip = min(20, 1.9 * e); down = max(0, k - 13) * .8; jag = o + 7 * zig((YY - y) / 6, seed)
        if k < 2: rock.az = az0; rock.heat = 3; risen(a, c, rock, x, y, 0, gy + 6); return
        for w in (-1, 1):
            X = x + w * d; rock.az = az0 + w * tip; rock.heat = 2 if k < 12 else 1; z = (XX - X - jag) * w; m = (z > 0) & (YY < gy + 6 + 1.5 * (grain(3, 3, 5) - .5)); b = a.copy(); M = only(a, c, m, lambda q, s: rock.draw(q, s, X, y + down)); s = M & m & (z < 1.6); a[s] = NUM['W' if k < 8 else 'o' if k < 13 else 'r' if k < 20 else 'k']
    c.lay(g, 40, back=True)
class Tab:
    """a table of rock: comes up out of the field at x to a height, hangs, dips when he lands; drop(): it tips and goes down, land(s) is called on the frame it strikes"""
    def __init__(s, c, me, x, to, seed=2, w=42, n=9):
        s.c, s.me, s.x, s.to, s.w, s.n = c, me, x, to, w, n; s.gy = me.y; s.up = -7; s.k = 0; s.state = 'rise'; s.dip = 0; s.v = 0; s.rock = Rock(table(w, w * .56, TH, seed), 0, 0, 3, 2, seed + 3, 3); s.on = False; s.land = None; c.back.append(s.draw); c.scripts.append(s.run()); H_ = c.__dict__.setdefault('holes', {})
        if not getattr(c, 'heals', False) and x in H_: pass
        elif getattr(c, 'heals', False):             # in the long fight the field shuts again: 26 frames after the slab fell only turned sods are left
            H_[x] = s; s.end = None
            def g(a, k):
                s.end = c.t if s.end is None and s.state == 'gone' else s.end; e = -1 if s.end is None else c.t - s.end - 26; u = 1 if H_[x] is not s else ease(e / 20) if e > 0 else 0; k = min(1, (k + 1) / 3); warm(a, x, s.gy + 4, 26 * k if s.state in ('rise', 'hang') else 0)
                if u > 0: sods(a, x, s.gy + 5, w * .47, seed + 4)
                if u < 1: only(a, c, BAYS > (u - .6) * 2.4, lambda z, q: crater(z, x, s.gy + 5, w * .47, seed + 4, k=k * (1 - .9 * u), lit=q.lit))
            c.lay(g, None, back=True)
        else: H_[x] = s; lying(c, lambda a, k: (warm(a, x, s.gy + 4, 26 * k if s.state in ('rise', 'hang') else 0), crater(a, x, s.gy + 5, w * .47, seed + 4, k=k, lit=c.lit)))
        c.shake(5); c.dust(x - w / 2, s.gy + 3, 6, -1); c.dust(x + w / 2, s.gy + 3, 6, 1); [clod_(c, x + i * 13, s.gy, 3.6, i * 1.5, 3.4, i + 3) for i in (-1, 1)]; c.burst('stone', x, s.gy + 2, 6, 9, 2, 0, 360, lift=2.4, shape='chip', rest=30, streak=0, life=34)
    @property
    def top(s): return s.up + TH * .39 + 1
    def run(s):
        while s.state != 'gone':
            s.k += 1
            if s.state == 'rise': s.up = lerp(-7, s.to, 1 - (1 - min(1, s.k / s.n)) ** 3); s.state = 'hang' if s.k >= s.n else 'rise'
            elif s.state == 'hang': s.dip *= .82; s.up = s.to + math.sin(s.k * .14) * .8 - s.dip
            else:
                s.v += .85; s.up -= s.v; s.rock.az += 4 * s.way
                if s.up <= 3: s.state = 'gone'; s.c.back.remove(s.draw); s.c.shake(7); s.c.turf(s.x, s.gy + 3, 7, 2.6); s.c.dust(s.x - 14, s.gy + 3, 7, -1); s.c.dust(s.x + 14, s.gy + 3, 7, 1); s.c.stop = 2; halves(s.c, s.rock, s.x, s.gy - 3, s.gy, round(s.x)); flash_(s.c, s.x, s.gy - 5, 12, 4); s.land and s.land(s)
            if s.on: s.me.lift = s.top
            yield
    def drop(s, land=None, way=1): s.state = 'fall'; s.land = land; s.way = way; s.on = False; s.v = 1.5
    def draw(s, a, t):
        c = s.c; y = s.gy - s.up; f = s.up / 60; shade(a, s.x, s.gy + 5, s.w * (.5 - .1 * f), 6 - 2 * f, True) if s.up > 5 else None
        if s.up < 9: risen(a, c, s.rock, s.x, y, 0, s.gy + 7)
        else: s.rock.draw(a, c, s.x, y)
        if s.up > 10:
            for i in range(6): X = s.x - s.w * .36 + i * s.w * .145; n_ = 3 + (i * 7 % 4); [trace(a, [(X, y + 9), (X + (-1, 1)[i % 2], y + 9 + n_)], 'nk'[i % 2], 1) if i % 3 else clod(a, c, X, y + 9, 2.2, 180, i)]
        if s.state != 'fall' and s.up > 5:
            for i in range(4): k = (t * 1.0 + i * 9) % 34; Y = y + 9 + .16 * k * k; crumb(a, c, s.x + (i * 17 % 30) - 15, Y, 1.2 + i % 2, k * .3, 1 if k > 9 else 2, i) if Y < s.gy + 5 else None
def onto(c, me, b, n=9, high=9):                     # the leap onto the next one while it comes up
    l0, x0 = me.lift, me.x
    def way(i):
        u = (i + 1) / n; me.x = lerp(x0, b.x - 3, u); me.lift = lerp(l0, b.top, u) + 4 * high * u * (1 - u)
    me.p = TUCK; yield from me.keep(n, fn=way); b.on = True; b.dip = 5; c.shake(3); me.gust = (0, .9); c.burst('stone', b.x, me.y, b.up, 4, 1.4, 0, 360, lift=1, shape='chip', rest=10, streak=0, life=24); yield from me.play(Key(TALL.but(sink=0), 2, how='out'), Key(TALL, 4, how='both'))
def first(c, me, to, seed=2):                        # stamped up under him
    yield from me.play(Key(UP, 5, how='both')); yield from me.play(Key(DOWN, 2, how='into', smear='F')); b = Tab(c, me, me.x + 3, to, seed); b.on = True; me.gust = (0, -1.2); yield from me.play(Key(DOWN.but(sink=1), 3)); yield from me.play(Key(TALL, 7, how='both')); me._b = b
def heel(c, me, x, n, hit, high=6):                  # off the slab, hangs, heel first down
    l0, x0 = me.lift, me.x; me.p = HEEL.but(lean=-.1)
    def up(i): u = (i + 1) / 7; me.x = lerp(x0, lerp(x0, x, .45), u); me.lift = l0 + high * (1 - (1 - u) ** 2)
    yield from me.keep(7, fn=up); me.p = HEEL; me.smear = 'N'; x1, l1 = me.x, me.lift
    def dn(i): u = (i + 1) / n; me.x = lerp(x1, x, u); me.lift = l1 * (1 - u * u)
    yield from me.keep(n, fn=dn); me.smear = ''; me.lift = 0; hit(); yield from me.play(Key(DOWN, 2, how='snap')); yield from me.keep(6)
def b_rule():
    c = Air(seed=41); me = Lad(c, 40, 88, 2, Slate(2)); c.lamp['h'] = lambda: (me.x, me.y - me.lift - 10, 50); q = crab(c, 150, 88, lambda: (142, 88), .1); r = crab(c, 226, 88, lambda: (188, 88) if c.t > 66 else None, 1.2)
    def deep(): q.hit(1.6, 0, 4.6, 60, 28, size=2.4); q.z = 2000; lying(c, lambda a, k: (warm(a, 138, 92, 40 if c.t < 96 else 0), crater(a, 138, 92, 27, 3, k=k, lit=c.lit), scar(a, 138, 92, 27, 3, 6))); c.turf(138, 90, 12, 3.2); c.shake(10); c.stop = 3; c.ringout(138, 90, 60, 10); flash_(c, 144, 84, 17, 5); c.dust(120, 91, 8, -1); c.dust(156, 91, 8, 1); later(c, 9, lambda: gone(q, 2.4, 14))
    def small(): r.hit(1.3, 0, 0, 7, size=.6, scrap=False); r.lean = .3; later(c, 6, lambda: setattr(r, 'lean', 0)); lying(c, lambda a, k: crater(a, 178, 92, 7, 5, k=k, lit=c.lit)); c.dust(176, 90, 4, 1); c.shake(2)
    def go():
        yield from me.stand(5); keys.say('a stamp: one storey up'); keys.tap('light'); c.want = .25; yield from first(c, me, 19); yield from me.keep(3)
        keys.say('and one more'); keys.stick(1); keys.tap('light'); yield from me.play(Key(UP.but(sink=-2), 3, how='both')); b = Tab(c, me, 91, 40, 5); me._b.on = False; yield from onto(c, me, b, 10); keys.stick(0); yield from me.keep(4)
        keys.say('high up: he comes down hard'); keys.tap('heavy'); b.on = False; b.dip = 4; me.gust = (.4, 1.4); yield from heel(c, me, 134, 5, deep); me._b.drop(way=-1); later(c, 5, lambda: b.drop(way=1)); c.want = 0; yield from me.play(Key(WAITS, 7, how='both')); yield from me.keep(9)
        keys.say('from the ground: a small dent'); keys.stick(1); yield from me.go(18, 1.5); me.calm = False; keys.tap('heavy'); yield from me.play(Key(UP, 5, how='both')); yield from heel(c, me, 173, 3, small, 7); keys.stick(0); yield from me.settle(6); yield from me.stand(40)
    return c.film(go(), n=136)

def b_fight():
    c = Air(seed=46); c.heals = True; Y = 92; me = Lad(c, 48, Y, 3, Slate(3)); c.lamp['h'] = lambda: (me.x, me.y - me.lift - 10, 56); T = {}; at = lambda k: c.t >= T.get(k, 9999)
    A = crab(c, 100, Y, lambda: (80, Y) if not at('A') else None, 1.5); B = crab(c, 200, 96, lambda: (124, 95) if at('B') else (170, 96), .8); G = big(c, 226, Y, lambda: (71, Y) if at('G') and not at('fell') else ((176, 90) if at('ride') else (200, 90)) if at('up') else None, 1.7); C = crab(c, 226, 102, lambda: (188, 102) if at('ride') else None, 2.6); D = crab(c, -30, 98, lambda: (24, 98) if at('ride') else None, 3.4)
    def bump(): A.hit(1.7, 0, 2.6, 30, 0, size=1); T['A'] = c.t; c.burst('stone', 72, Y, 8, 5, 1.6, 0, 120, lift=1.4, shape='chip', rest=20, streak=0, life=24)
    def under(q): return lambda b: (q.hit(1.5, 0, 3.4, 60, 24, size=2), later(c, 9, lambda: gone(q, 2, 12)))
    def deep(x, r_, q): hole(c, x, Y + 5, r_, 3, 0, 44, 5); c.turf(x, Y + 3, 12, 3.2); c.shake(10); c.stop = 3; c.ringout(x, Y + 3, 60, 10); flash_(c, x + 6, Y - 4, 17, 5); q.hit(2.2, 0, 4.2, 60, 28, size=2.4); later(c, 9, lambda: gone(q, 2.4, 14))
    def hail(b, q, n):                               # gravel off the slab he runs on
        def g(a, k):
            for i in range(14):
                j = k - i * 2.2
                if 0 < j and (y := Y - b.to + 8 + .3 * j * j) < Y + 6: crumb(a, c, b.x + (i * 23 % 36) - 18, y, 1.6 + i % 3 * .8, j * .4, 2 if j < 8 else 1, i)
        c.lay(g, n + 14); [later(c, z, lambda z=z: (q.hit((z % 3 - 1) * .5, 0, 1.2, 12, 0, size=.8, scrap=False), c.dust(b.x + z % 9, Y + 3, 3, 1))) for z in range(9, n + 6, 5)]
    def ride(x):                                     # the last one: up out of sight, over on its corner, down with him on its edge
        R = Rock(slab(60, 50, 16, 5), 20, 30, 0, 3, 8, 4, 1.4, -34); s = NS_(y=Y - 40, split=0, t=None, x=me.x)
        def dr(a, t):
            if s.t is not None:
                e = c.t - s.t; h = 3 if e < 22 else 2 if e < 40 else 1 if e < 62 else 0; f = 1 if e < 30 else max(.45, 1 - (e - 30) / 50); warm(a, x, Y + 2, 70 * min(1, e / 3) * (1 if e < 20 else max(.01, 1 - (e - 20) / 50))); crater(a, x, Y + 4, 34, 11, k=(e + 1) / 3, lit=c.lit); head = 20 + 90 * ease(e / 7)
                only(a, c, np.abs(XX - x) < head, lambda z, q: [rift(z, q, p, w * f, 1, h, i) for i, (p, w) in enumerate((([(x, Y), (x - 32, Y - 6), (x - 54, Y - 2), (x - 86, Y - 10)], 11), ([(x, Y), (x + 38, Y - 10), (x + 62, Y - 8), (x + 92, Y - 14)], 10), ([(x + 6, Y + 2), (x + 26, Y + 12), (x + 46, Y + 10)], 9)))]); R.heat = h
                only(a, c, YY < Y + 5 + 2 * (grain(3, 3, 5) - .5), lambda z, q: R.draw(z, q, x, s.y + max(0, e - 58) * 1.3) if e < 110 else None)
            else: s.k = getattr(s, 'k', 0) + 1; z_ = min(1, (s.k + 1) / 7); shade(a, x, Y + 4, s.r, s.r * .28, True); R.draw(a, c, s.x, s.y, z_) if s.y > -40 else None
        s.r = 8; c.back.append(dr); return s, R
    def stamp3(first_, x, to, seed): return Tab(c, me, x, to, seed)
    def go():
        yield from me.stand(4); keys.say('one storey up'); keys.tap('light'); c.want = .2; later(c, 9, bump); yield from first(c, me, 17); yield from me.keep(5)
        b1 = me._b; keys.say('the next, the last one falls'); keys.stick(1); keys.tap('light'); yield from me.play(Key(UP.but(sink=-2), 3, how='both')); b2 = Tab(c, me, 104, 33, 5); b1.on = False; T['B'] = c.t; yield from onto(c, me, b2, 10); keys.stick(0); A.vx = 0; A.stunned = 0; A.vx = max(-4, min(0, (72 - A.x) / 5)); b1.drop(under(A)); yield from me.keep(9)
        keys.say('light held: gravel'); keys.press('light', 2); hail(b2, B, 26)
        for i in range(26):
            me.step = None; me.p = TALL.but(lean=.15, feet=((4 * math.cos(i * 1.4), -abs(3 * math.sin(i * 1.4))), (-4 * math.cos(i * 1.4), -abs(3 * math.cos(i * 1.4))))); b2.dip = 1 + i % 2; keys.stage(1 + i // 13) if i in (12, 25) else None; yield
        keys.let('light'); yield from me.play(Key(TALL, 4, how='both')); keys.say('heavy: down, heel first'); keys.tap('heavy'); b2.on = False; b2.dip = 4; bx = min(max(B.x - 10, 138), 152); yield from heel(c, me, bx, 5, lambda: deep(bx + 2, 20, B)); b2.drop(way=-1); yield from me.play(Key(WAITS, 6, how='both')); T['G'] = c.t; me.dir = 'left'
        yield from me.go(48 - me.x, 2.6, run=True); me.dir = 'right'; me.calm = False; keys.say('it strikes the lowest slab'); keys.tap('light'); yield from first(c, me, 17); b = me._b; T['go'] = c.t
        while G.x > 80 and c.t < T['go'] + 24: yield
        G.lean = .3; yield from me.keep(3); G.lean = -.4; later(c, 8, lambda: setattr(G, 'lean', 0)); flash_(c, 71, Y - 15, 10, 3); b.rock.heat = 3; c.burst('stone', 70, Y, 14, 8, 2, 0, 180, lift=1.6, shape='chip', rest=24, streak=0, life=28); c.shake(5); yield; b.on = False; b.drop(way=-1); T['fell'] = c.t; me.flash = 2; me.gust = (-1.4, 1); yield from me.play(Key(P['hurt'], 6, -14, 'line', lift=0)); c.dust(me.x, Y, 6, -1); yield from me.play(Key(P['hurt'].but(sink=2), 7, -4)); G.vx = 2.2; yield from me.play(Key(WAITS, 6, how='both')); T['up'] = c.t
        keys.say('heavy held: all the way up'); keys.press('heavy', 3); c.want = .5; yield from first(c, me, 17, 7); B_ = [me._b]; keys.stage(1)
        for i, (x, to, k) in enumerate(((104, 33, 5), (150, 48, 1))): keys.stick(1); yield from me.play(Key(UP.but(sink=-2), 3, how='both')); n_ = Tab(c, me, x, to, k); B_[-1].on = False; yield from onto(c, me, n_, 10); B_.append(n_); keys.stage(i + 2); c.want = .7 + .2 * i; rim(me, 's', 0)
        yield from me.play(Key(UP.but(sink=-2), 5, how='both')); keys.let('heavy'); keys.stick(0); keys.say('he rides the last one down'); B_[-1].on = False; tx = 146; s, R = ride(tx); T['ride'] = c.t; me.flare = .6; me.gust = (0, -2); x0, l0 = me.x, me.lift; me.p = TALL
        [later(c, (16, 6, 3)[i], lambda b=b, i=i: b.drop(under(D) if i == 0 else None, way=-1)) for i, b in enumerate(B_)]
        for i in range(8): u = (i + 1) / 8; s.y = lerp(Y - 50, -34, u * u); me.lift = Y - s.y + 3 + 6 * u; s.r = 8 + 2 * i; R.az += 3; yield
        me.x = s.x = tx; yield from me.keep(9, fn=lambda i: setattr(s, 'r', 24 + i)); R.ax, R.az = 66, 26
        for i in range(5): u = (i + 1) / 5; s.y = lerp(-36, Y - 30, u ** 1.6); me.lift = Y - s.y + 15; yield
        s.t = c.t; c.white(2, 4); c.shake(14); me.gust = (.1, 2); G.hit(3, 0, 0, 80, size=3); G.z = 2000; C.hit(1.8, .3, 3, 60, 26, size=2); later(c, 16, lambda: gone(G, 3, 20)); later(c, 12, lambda: gone(C, 2, 12)); c.ringout(tx, Y, 90, 12); [clod_(c, tx + i * 24, Y - 6, 5, i * 1.3, 4.6, i + 5) for i in (-2, -1, 1, 2)]; pieces(c, tx - 26, Y - 2, 9, 2, 1.3)
        yield from me.keep(26); keys.say('up the stairs, down with them'); c.want = 0; me.flare = 0; me.over = []; me.dir = 'left'; l0 = me.lift; x0 = me.x
        def hop(i): u = (i + 1) / 13; me.x = lerp(x0, 78, u); me.lift = l0 * (1 - u) + 40 * u * (1 - u)
        me.p = TUCK; yield from me.keep(13, fn=hop); me.lift = 0; c.dust(me.x, Y, 6, -1); me.dir = 'right'; yield from me.play(Key(DOWN, 2), Key(WAITS, 5)); yield from me.settle(7); yield from me.stand(60)
    return c.film(go(), n=380)
from types import SimpleNamespace as NS_
