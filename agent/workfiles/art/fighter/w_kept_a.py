# w_kept_a.py: Kept Up. one stone, always the same drawn thing (Stone), goes from his foot into the air, into foes, into the ground. each touch in time
# heats all of it: grey, red, white, and it grows. a_rule(): two touches and through a crab, then the same kick on a cold one. a_fight(): the scenes.
from w_kept import *
from w_kept_shapes import star_, crumbs, burst_
from w_kept_look import CATCH, FLICK, BACK, KICK_, UP, DOWN, ease, gone
from ground import crater, scar
from w_kept_stone import keep, flakes
SIZE_ = (9.5, 11.5, 14.0); GLOWS = (0, 1.7, 3)
WAITS = P['guard'].but(sink=-2, lean=-.05, near=(-6, -7), far=(6, -8), feet=((-3, 0), (6, 0)))      # he looks after it
HIGH = P['high'].but(sink=-4, lean=-.6, near=(-7, -8), far=(4, -11), feet=((9, -18), (-2, 0)))
HEEL_ = P['stamp'].but(sink=-3, lean=.05, near=(-8, -14), far=(8, -15), feet=((4, 3), (-4, -6))); TUCK_ = P['leap'].but(sink=-1, lean=.1, near=(-8, -10), far=(7, -12), feet=((-3, -8), (4, -6)))
def later(c, n, fn):
    def g():
        for _ in range(n): yield
        fn()
    c.scripts.append(g())
def lying(c, fn, n=3): c.lay(lambda a, k: fn(a, min(1, (k + 1) / n)), None, back=True)      # broken ground that opens over n frames and stays
class Stone:
    """the kept one. p on the screen, gy the ground under it, heat 0 1 2; fly(to, n, high, gy, end): a throw that hangs at its top; run() goes to film()"""
    def __init__(s, c, me): s.c, s.me = c, me; s.p = (0, 0); s.gy = me.y; s.heat = 0; s.r = SIZE_[0]; s.big = 1.0; s.leg = None; s.spin = 0; s.old = []; s.seen = False; s.wake = 0; s.sunk = None; s.lie = False; s.turn_ = 12; c.front.append(s.draw)
    def home(s): return s.me.x + (9 + .75 * s.r) * s.me.f, s.me.y - max(8, .7 * s.r)
    def fly(s, to, n, high=0, gy=None, end=None, wake=0, turn=12): s.leg = [s.p, to, 0, n, high, s.gy, s.me.y if gy is None else gy, end]; s.wake = wake; s.lie = False; s.turn_ = turn * (1 if (to or s.home())[0] >= s.p[0] else -1)
    def run(s):
        while True:
            if s.leg:
                p0, p1, k, n, high, g0, g1, end = s.leg; p1 = p1 or s.home(); k += 1; s.leg[2] = k; u = k / n; s.p = (lerp(p0[0], p1[0], u), lerp(p0[1], p1[1], u) - 4 * high * u * (1 - u)); s.gy = lerp(g0, g1, u); s.spin += s.turn_
                if k >= n:
                    s.leg = None
                    if end: end()
            s.r += (SIZE_[s.heat] * s.big - s.r) * .45; s.old = (s.old + [(*s.p, s.wake)])[-15:]
            if not s.leg: s.wake = 0
            yield
    def draw(s, a, t):
        if not s.seen: return
        c = s.c; x, y = s.p; up = max(0, s.gy - y); W_ = [q for q in s.old if q[2]]
        if s.heat: warm(a, x, s.gy + 1, (0, 17, 30)[s.heat] * max(.35, 1 - up / 90) * s.big, 's')
        if s.sunk is None: shade(a, x + 2, s.gy + 2, s.r * max(.35, .85 - up / 110), 2.2, up < 20)
        if len(W_) > 1:
            q = [(p[0], p[1]) for p in W_]; pts = [(lerp(m[0], n[0], j / 6), lerp(m[1], n[1], j / 6)) for m, n in zip(q, q[1:]) for j in range(6)]; w = s.old[-1][2] or W_[-1][2]; trail(a, c, pts, .8, s.r * .62 * w, GLOWS[s.heat] * .3, GLOWS[s.heat], 5, .42)
            if s.heat: flakes(a, c, pts, s.r, t, s.heat)
        g = lambda a, c: keep(a, c, x, y, s.r, s.heat, s.spin, t)
        g(a, c) if s.sunk is None else only(a, c, YY < s.sunk + 1.5 * (noise(XX / 3, np.zeros_like(XX), 4) - .5), g)
    def rise(s, n, high):                            # out of the field before his foot
        c, me = s.c, s.me; x = me.x + 17 * me.f; s.p = (x, me.y + 4); s.gy = me.y; s.sunk = me.y + 2; s.seen = True; s.heat = 0; s.r = SIZE_[0] * s.big; s.fly(None, n, high); lying(c, lambda a, k: (crater(a, x, me.y + 4, 11, 3, k=k, lit=c.lit), scar(a, x, me.y + 4, 11, 3, 3))); later(c, 2, lambda: setattr(s, 'sunk', None))
        c.turf(x, me.y + 2, 7, 2.2); c.shake(4); c.dust(x, me.y + 1, 7, me.f); [c.lay(lambda a, k, i=i: clod(a, c, x + (i - 1) * 1.6 * (k + 3), me.y - (2.9 - .4 * abs(i - 1)) * k + .2 * k * k, 3.4 - i * .5, k * 16, i), 13) for i in (0, 2)]
    def touch(s, n, high, heat=None):                # his foot under it in time: a broken ring in the grass, crumbs, it is hotter
        c, me = s.c, s.me; h0 = s.heat; s.heat = min(2, s.heat + 1) if heat is None else heat; s.p = s.home(); s.fly(None, n, high); x = me.x + 13 * me.f; c.ringout(x, me.y + 1, 22 + 7 * s.heat, 8, 'W'); c.burst('stone', x, me.y, 6, 5, 1.7, 0, 180, lift=1.8, shape='chip', rest=40, streak=0, life=34); c.shake(2 + s.heat)
        if s.heat > h0 or s.heat == 2: c.burst('ember', x, me.y, 7, 6 + 5 * s.heat, 2.2, 0, 360, lift=2.2, life=18); X, Y = s.p; c.lay(lambda a, k: burst_(a, c, X, Y + 5, (5, 8, 5)[k] + s.heat, 4, 6), 3, back=True)
def lamps(c, s): c.lamp['stone'] = lambda: (*s.p, (1, 40, 62)[s.heat] * s.big); c.lamp['him'] = lambda: (s.me.x, s.me.y - 10, 34)
def stamp_(c, me, s, n=15, high=14): yield from me.play(Key(UP, 6, how='both')); yield from me.play(Key(DOWN, 2, how='into', smear='F')); me.gust = (-.8, .8); s.rise(n, high); yield from me.keep(3); yield from me.play(Key(WAITS, n - 5, how='both'))
def touches(c, me, s, n, high, heat=None): s.touch(n, high, heat); me.gust = (0, .9); yield from me.play(Key(FLICK, 2, how='out')); yield from me.play(Key(WAITS, n - 5, how='both')); yield from me.play(Key(CATCH, 2, how='both'))
def crash(c, s, x, y, r, kick=0, seed=2): lying(c, lambda a, k: (crater(a, x, y, r, seed, kick=kick, k=k, lit=c.lit), scar(a, x, y, r, seed, 4))); c.turf(x, y, 6, 2.6)
def flash_(c, x, y, r, seed=3): c.lay(lambda a, k: burst_(a, c, x, y, r * (.7, 1, .8, .5)[k], seed, 8), 4)
def bed(c, x0, x1, y, r=30, seed=6): X = (x0 + x1) / 2; lying(c, lambda a, k: crater(a, lerp(x0 + 8, X, k), y, r * k, seed, sq=4.6, kick=1, k=k, lit=c.lit), 4)
def sods(a, x, y, r, seed, sq=2.5):                  # what is left of a hole when the field has shut it: flat turned turf
    d = np.hypot(XX - x, (YY - y) * sq) / r + .5 * (noise(XX / 3, YY / 2, seed) - .5); m = (d < .9) & (grain(3.4, 1.7, seed + 3) > .45); a[m & (a == NUM['l'])] = NUM['g']; a[(d < .66) & (grain(3.4, 1.5, seed + 1) < .27)] = NUM['n']
def hole(c, x, y, r, seed=2, kick=0, life=40, cracks=4, heat=0):       # broken ground that opens over 3 frames, and after its life shuts to a flat scar
    def g(a, k):
        u = ease((k - life) / 22); heat and k < life and warm(a, x, y, r * 1.7 * min(1, k / 3)); k > life and sods(a, x, y, r, seed)
        if u < 1: only(a, c, BAYS > (u - .6) * 2.4, lambda z, q: (crater(z, x, y, r, seed, kick=kick, k=min(1, (k + 1) / 3) * (1 - .9 * u), lit=q.lit), cracks and u < .2 and scar(z, x, y, r, seed, cracks)))
    c.lay(g, None, back=True)
def smoke_(c, x, y, n=26, every=4): later(c, 0, lambda: [later(c, i * every, lambda: c.puff(x + random.uniform(-5, 5), y, 9, random.uniform(2, 3.6), 'Wyyb', 22, vu=.5)) for i in range(n // every)])
def a_rule():
    c = Air(seed=31); me = Lad(c, 52, 80, 2, Slate(2)); s = Stone(c, me); lamps(c, s); q = crab(c, 142, 80, lambda: (126, 80), .22); r = crab(c, 220, 70, lambda: (132, 79) if c.t > 97 else None, 4.2)
    def through(): q.hit(2.6, 0, 2.6, 30, 30, size=2.2); q.z = 2000; flash_(c, q.x - 3, 70, 13); c.stop = 2; c.shake(8); later(c, 3, lambda: gone(q, 2.6, 14)); s.fly((186, 80), 4, 0, 84, land, 1.0)
    def land(): s.sunk = 86; bed(c, 148, 196, 85, 26); c.shake(6); smoke_(c, 186, 82); later(c, 26, lambda: setattr(s2, 'cool', 1)); c.dust(196, 84, 6, 1)
    s2 = type('N', (), {})()
    def go():
        yield from me.stand(5); keys.say('he stamps out a stone'); keys.tap('light'); yield from stamp_(c, me, s)
        keys.say('touched in time: red'); keys.tap('light'); c.want = .25; yield from touches(c, me, s, 16, 25)
        keys.say('touched again: white'); keys.tap('light'); c.want = .6; yield from touches(c, me, s, 18, 33)
        keys.say('white goes through'); keys.stick(1); keys.tap('heavy'); s.fly(None, 5, 3); yield from me.play(Key(BACK, 4, how='both')); me.gust = (-1.6, .5); me.flare = .6; yield from me.play(Key(KICK_, 2, 2, 'snap', 'N')); s.fly((q.x - 4, 72), 3, 0, None, through, 1.0); c.dust(me.x + 8, me.y, 6, 1)
        yield from me.keep(7); me.flare = 0; keys.stick(0); c.want = 0; yield from me.play(Key(WAITS, 7, how='both'))
        z = Stone(c, me); c.scripts.append(z.run()); keys.say('not touched: it falls'); keys.tap('light'); yield from me.play(Key(UP, 5, how='both')); yield from me.play(Key(DOWN, 2, how='into', smear='F')); s.big = 1.0; z.rise(13, 9); z.leg[1] = (me.x + 17, me.y - 5); z.leg[7] = lambda: (c.shake(3), c.dust(me.x + 17, me.y, 5, 1), z.fly((me.x + 19, me.y - 5), 5, 1.4))
        yield from me.keep(3); yield from me.play(Key(WAITS, 8, how='both')); yield from me.keep(9)
        keys.say('the same kick: cold, it bounces'); keys.stick(1); keys.tap('heavy'); yield from me.play(Key(BACK, 4, how='both')); me.gust = (-.8, .3); yield from me.play(Key(KICK_, 2, 1, 'snap', 'N'))
        def back(): r.lean = .3; r.vx = 1.1; r.stunned = 14; c.shake(2); c.burst('stone', r.x - 9, r.y, 7, 5, 1.6, 180, 90, lift=1.4, shape='chip', rest=60, streak=0, life=60); later(c, 5, lambda: setattr(r, 'lean', 0)); z.fly((r.x - 27, me.y - 5), 11, 5, None, lambda: z.fly((r.x - 36, me.y - 5), 8, 1, turn=8))
        z.fly((r.x - 13, me.y - 9), 6, 2, None, back); yield from me.keep(5); yield from me.play(Key(WAITS, 6, how='both')); yield from me.settle(7); yield from me.stand(30)
    def cools():
        while not hasattr(s2, 'cool'): yield
        s.heat = 1; yield
    return c.film(go(), s.run(), cools(), n=140)

def struck(c, s, q, vx, up, r=9, seed=3, spin=26): q.hit(vx, 0, up, 60, spin, size=1.4 + s.heat * .5); flash_(c, s.p[0] + (3 if vx > 0 else -3), s.p[1], r, seed); c.shake(4 + 2 * s.heat); c.stop = max(c.stop, 2)
def a_fight():
    c = Air(seed=36); me = Lad(c, 74, 80, 3, Slate(3)); s = Stone(c, me); lamps(c, s); T = {}; at = lambda k: c.t >= T.get(k, 9999)
    A = crab(c, 146, 82, lambda: (126, 82), .3); B = crab(c, 184, 56, lambda: (166, 58), .3); C = crab(c, -8, 92, lambda: (38, 90), .75); G = big(c, 222, 80, lambda: (140, 80) if at('G') and not at('hold') else (146 + 8 * (s.heat == 2), 80) if at('hold') else None, 1.1)
    D = crab(c, 222, 100, lambda: (176 + 10 * (s.heat == 2), 104) if at('hold') else None, 1.6); E = crab(c, 100, -12, lambda: (98, 42 - 9 * (s.heat == 2)) if at('hold') else None, 1.5); F = crab(c, 120, 142, lambda: (98 + 10 * (s.heat == 2), 105) if at('hold') else None, 1.2)
    def light():                                     # off A, off B, home
        def a_(): struck(c, s, A, 1.6, 3.8); lying(c, lambda a, k: crater(a, 131, 84, 8, 4, k=k, lit=c.lit)); s.fly((B.x - 5, B.y - 9), 11, 26, B.y, b_, .8); later(c, 18, lambda: gone(A))
        def b_(): struck(c, s, B, 1.4, 3.6, 10, 5); s.fly(None, 17, 30, me.y, None, .7); later(c, 18, lambda: gone(B))
        s.fly((A.x - 8, 72), 4, 1, None, a_, .9)
    def drop():                                      # from high above onto C
        def d(): C.hit(-1.8, .2, 3.4, 60, -24, size=2.2); C.z = 2000; crash(c, s, 40, 92, 17, -.3, 5); flash_(c, 40, 82, 15, 6); c.stop = 3; c.shake(9); c.dust(28, 92, 7, -1); c.dust(52, 92, 7, 1); later(c, 9, lambda: gone(C, 2, 12)); s.fly(None, 16, 30, me.y, None, .8)
        s.p = (44, -34); s.gy = 92; s.fly((40, 84), 6, -8, 92, d, 1.2)
    def back():                                      # the big one leans in and gives it back
        G.lean = -.28; G.vx = .5; G.flash = 2; G.stunned = 16; c.shake(4); flash_(c, s.p[0] + 2, s.p[1], 9, 7); c.stop = 2; s.fly((G.x - 14, 66), 4, 0)
        def give(): G.lean = .42; c.shake(4); later(c, 9, lambda: setattr(G, 'lean', 0)); s.fly((me.x + 6, me.y - 13), 4, 0, None, ouch, 1.3)
        later(c, 5, give)
    def ouch():
        T['ouch'] = c.t; later(c, 6, lambda: setattr(s, 'heat', 0)); me.flash = 3; c.stop = 3; c.shake(9); flash_(c, s.p[0] + 5, s.p[1], 10, 2); c.burst('stone', *s.p[:1], me.y, 14, 9, 2.2, 0, 200, lift=2, shape='chip', rest=60, streak=0, life=50); s.fly((me.x + 6, me.y - 13), 3, 0, None, lambda: s.fly((me.x + 1, me.y - 6), 13, 14, None, lambda: (c.shake(2), c.dust(s.p[0], me.y, 5, 1))))
    def on(q, dx, dy, n, high, then, w=1.0):          # it flies to the edge of a foe and strikes there
        s.fly((q.x + dx * (s.r + q.w * .6), q.y - q.high + dy * (s.r + 3)), n, high, q.y, then, w)
    def rocks(k, way): G.flash = 2; G.stunned = 24; G.lean = way * k; c.shake(5); c.stop = max(c.stop, 1); flash_(c, G.x - way * 9, 66, 11, 5); G.x += way * 3; later(c, 9, lambda: setattr(G, 'lean', 0) if G.stunned < 20 else None)
    def knock(q, vx, k): struck(c, s, q, vx, 3.4, 12, k); s.big += .08; x, y = q.x, q.y; lying(c, lambda a, z: crater(a, x, y + 2, 9, k, k=z, lit=c.lit)); later(c, 12, lambda: gone(q, 2, 12))
    spot = lambda: (me.x + 16 * me.f, me.y - 27)
    def volley():                                    # three kicks: off the big one onto E, home | off it onto D, home | down through it, over F and under his foot
        def one(): rocks(.4, 1); on(E, .6, .7, 7, 6, lambda: (knock(E, -1.4, 4), s.fly((108, 53), 10, 14, 80, lambda: T.__setitem__('k2', c.t), .8)))
        on(G, -1, 0, 4, 0, one)
    def second():
        def two(): rocks(.45, 1); on(D, -.3, -.9, 6, 12, lambda: (knock(D, 1.4, 6), s.fly((128, 42), 16, 22, 80, lambda: T.__setitem__('k3', c.t), .8)))
        on(G, -1, -.3, 3, 0, two)
    def third(): s.big = 1.45; on(G, -.8, 0, 3, 0, thru, 1.3)
    def thru():
        x = G.x; c.white(2, 4); c.shake(12); G.hit(5, 0, 0, 60, size=3); flash_(c, G.x - 4, 66, 22, 4); G.lean = .3; lying(c, lambda a, k: (warm(a, x + 2, 84, 30 if c.t < T['fell'] + 30 else 0), crater(a, x + 2, 85, 19, 8, kick=1, k=k, lit=c.lit), scar(a, x + 2, 85, 19, 8, 5))); T['fell'] = c.t; [clod_(c, x - 8 + i * 9, 80, 4.4 - i % 2, (i - 1.5) * .8, 4.2 - i * .3, i, i) for i in range(4)]
        for i in range(1, 8): later(c, i, lambda i=i: (setattr(G, 'lean', .3 + .09 * i), setattr(G, 'x', G.x + 2.4), setattr(G, 'lift', 0)))
        later(c, 9, lambda: gone(G, 3.2, 22)); on(F, .7, -.8, 9, 10, lambda: (knock(F, -1.3, 7), s.fly((me.x + 24, me.y - 3), 15, 34, me.y + 2, land, .9)), 1.1)
    def land(): s.sunk = me.y + 4; T['land'] = c.t; c.shake(9); c.stop = 2; X = s.p[0]; c.turf(X, me.y + 3, 9, 3); c.dust(X + 12, me.y + 2, 7, 1); lying(c, lambda a, k: (crater(a, X, me.y + 4, 22, 9, k=k, lit=c.lit), scar(a, X, me.y + 4, 22, 9, 6))); smoke_(c, X + 8, me.y - 10, 60, 6)
    def cool():
        while not at('land'): yield
        while c.t < T['land'] + 40: s.big += (1.3 - s.big) * .05; yield
        s.heat = 1; c.burst('ember', s.p[0], me.y + 4, 8, 5, 1.2, 0, 360, lift=1.6, life=20)
    def go():
        yield from me.stand(1); keys.say('one stone, three crabs'); keys.tap('light'); yield from me.play(Key(UP, 4, how='both')); yield from me.play(Key(DOWN, 2, how='into', smear='F')); me.gust = (-.8, .8); s.rise(9, 13); yield from me.play(Key(WAITS, 7, how='both'))
        keys.say('kicked: off one, off the next'); keys.stick(1); keys.tap('light'); s.fly(None, 4, 2); yield from me.play(Key(BACK, 3, how='both')); me.gust = (-1.4, .4); yield from me.play(Key(KICK_, 2, 2, 'snap', 'N')); light(); c.dust(me.x + 6, me.y, 5, 1); yield from me.keep(9); yield from me.play(Key(WAITS, 7, -2, 'both')); yield from me.keep(15, WAITS); yield from me.play(Key(CATCH, 3, how='both'))
        keys.say('touched in time: red'); keys.tap('light'); c.want = .25; yield from touches(c, me, s, 13, 22)
        me.dir = 'left'; keys.say('light held: up, very high'); keys.stick(-1); keys.press('light', 2); s.fly(None, 3, 2); yield from me.play(Key(WAITS, 3, how='both')); me.gust = (0, -1.6); s.fly((me.x - 8, -46), 10, 0, None, None, .9, 20); c.ringout(me.x - 12, me.y, 40, 9); c.shake(4); yield from me.play(Key(HIGH, 2, 0, 'snap', 'N')); yield from me.keep(4); keys.stage(1); T['up'] = c.t; s.p = (44, -46)
        c.lay(lambda a, k: shade(a, 41, 93, 5 + k * .55, 2 + k * .16, True), 22, back=True); yield from me.play(Key(WAITS, 7, how='both')); keys.stage(2); yield from me.keep(8); keys.let('light'); keys.stick(0); drop(); yield from me.keep(6); me.gust = (.9, .9); T['G'] = c.t; yield from me.keep(14)
        me.dir = 'right'; s.leg[1] = (me.x + 15, me.y - 8); yield from me.play(Key(WAITS, 4, how='both')); yield from me.play(Key(CATCH, 3, how='both')); keys.say('big ones give it back'); s.touch(16, 24, 1); yield from me.play(Key(FLICK, 2), Key(WAITS, 11, how='both'))
        keys.stick(1); keys.tap('heavy'); yield from me.play(Key(BACK, 3, how='both')); yield from me.play(Key(KICK_, 2, 2, 'snap', 'N')); s.fly((G.x - 12, 68), 5, 1, None, back, 1); keys.stick(0); yield from me.keep(6); yield from me.play(Key(WAITS, 3, how='both'))
        while not at('ouch'): yield
        keys.say('that hurt, and it went cold'); me.gust = (-1.8, .6); yield from me.play(Key(P['hurt'], 3, -13, 'snap')); yield from me.play(Key(P['hurt'].but(sink=2, lean=-.2), 6, -8, 'out')); yield from me.keep(4); yield from me.play(Key(WAITS, 8, how='both')); T['hold'] = c.t
        keys.say('heavy held: again, from cold'); keys.press('heavy', 3); x = s.p[0] - 15; yield from me.go(x - me.x, 1.6); me.calm = False; yield from me.play(Key(CATCH.but(feet=((-2, 0), (9, -1))), 3, how='both'))
        for i, (n, h, w) in enumerate(((16, 24, .3), (17, 32, .6), (18, 38, .9))): c.want = w; me.flare = .3 * i; s.big = 1 + .18 * max(0, i - 1); yield from touches(c, me, s, n, h, i); keys.stage(i + 1); rim(me) if i else None
        keys.say('the volley'); keys.let('heavy'); keys.stick(1); s.fly(None, 5, 3); yield from me.play(Key(BACK, 4, how='both')); me.gust = (-2, .6); me.flare = 1; yield from me.play(Key(KICK_, 2, 2, 'snap', 'N')); volley(); c.dust(me.x + 8, me.y, 8, 1); yield from me.keep(4); keys.say('he runs under it'); yield from me.go(92 - me.x, 3.2, run=True); me.calm = False; me.dir = 'right'; me.p = BACK
        while not at('k2'): yield
        keys.say('and gives it a new kick'); keys.tap('light'); second(); me.gust = (-1.4, -1); yield from me.play(Key(HIGH, 2, 0, 'snap', 'N')); yield from me.keep(4); keys.stick(0); yield from me.play(Key(WAITS, 6, how='both')); yield from me.play(Key(P['crouch'], 5, how='both')); yield from me.play(Key(TUCK_, 6, 9, 'out', lift=20))
        while not at('k3'): me.lift += .3 * math.sin(c.t); yield
        keys.say('each one hotter, each one harder'); keys.tap('light'); third(); me.gust = (-2.4, .6); yield from me.play(Key(P['fly'].but(feet=((14, -9), (-2, -5))), 2, 2, 'snap', 'N')); yield from me.keep(4); yield from me.play(Key(WAITS, 6, 2, 'into', lift=0)); c.dust(me.x, me.y, 6, -1); yield from me.play(Key(P['guard'].but(sink=0, lean=.25), 4))
        yield from me.play(Key(WAITS, 6, how='both'))
        while not at('land'): yield
        keys.say('home, under his foot'); keys.tap('heavy'); X = s.p[0]; TOP = 13; on_ = P['guard'].but(sink=-3, lean=.08, near=(-7, -7), far=(8, -11), feet=((-5, 3), (5, 0)))
        yield from me.play(Key(P['crouch'], 2)); yield from me.play(Key(HEEL_, 5, (X - me.x) * .8, 'out', lift=TOP + 15)); yield from me.play(Key(HEEL_, 3, X - me.x, 'into', 'N', lift=TOP)); me.gust = (0, 1.8); c.shake(8); c.stop = 2; c.ringout(X, me.y + 3, 56, 10); c.turf(X, me.y + 3, 8, 2.6); c.dust(X - 18, me.y + 3, 6, -1); c.dust(X + 18, me.y + 3, 6, 1); c.burst('ember', X, me.y + 4, 12, 12, 2.4, 0, 360, lift=2.4, life=22)
        s.p = (s.p[0], s.p[1] + 3); yield from me.play(Key(on_.but(sink=1, lean=.25), 2), Key(on_, 6, how='both')); keys.say('one stone, through all of them'); c.want = .2; me.over = []; yield from me.keep(14, on_); me.flare = 0; c.want = 0
        yield from me.keep(90, on_, lambda i: setattr(me, 'p', on_.but(sink=-3 + .5 * math.sin(i * .16), far=(8, -11 + .6 * math.sin(i * .16 - 1)))))
    return c.film(go(), s.run(), cool(), n=372)
def clod_(c, x, y, r, vx, vy, seed, wait=0):         # a piece of the field thrown, falls and is grass again
    def g(a, k):
        k -= wait
        if k >= 0 and (Y := y - vy * k + .2 * k * k) < y + 3: clod(a, c, x + vx * k, Y, r, k * 15, seed)
    c.lay(g, 44, back=True)
