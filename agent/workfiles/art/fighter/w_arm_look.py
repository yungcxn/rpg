# w_arm_look.py: SCENES['look'], the three of The Tied Arm on one field, each strikes once in turn. Tame is the black arm as a living thing:
# beat() moves it from one stand to the next while he plays his own key, between them it breathes, twitches, opens its hand; Loose is the free end
from w_arm import *
from w_arm_shapes import GRIP, star_
from ground import crater, scar
EASE = dict(out=lambda t: 1 - (1 - t) ** 3, both=lambda t: t * t * (3 - 2 * t), **{'in': lambda t: t ** 2.4, 'in2': lambda t: t ** 1.35})
class Loose:                                         # the free end: every piece hangs on the one before, comes late and swings past
    def __init__(s, n, l, way, seed): s.n, s.l, s.way, s.seed, s.q, s.v = n, l, way, seed, None, None
    def step(s, p, t, wind=0):
        s.q = s.q or [(p[0] + i * s.l * .8, p[1] - i * s.l * .4) for i in range(s.n)]; s.v = s.v or [(0, 0)] * s.n; s.q[0] = p
        for i in range(1, s.n):
            o = s.q[i - 1]; w = polar(o, s.way + 34 * (-1) ** i + 26 * math.sin(t * .13 + i * 1.5 + s.seed) + wind * i * 20, s.l); vx, vy = s.v[i]; vx, vy = (vx + (w[0] - s.q[i][0]) * .2) * .74, (vy + (w[1] - s.q[i][1]) * .2) * .74; q = (s.q[i][0] + vx, s.q[i][1] + vy); d = math.dist(o, q) or 1; k = min(1, s.l * 1.15 / d); s.q[i] = (o[0] + (q[0] - o[0]) * k, o[1] + (q[1] - o[1]) * k); s.v[i] = (vx, vy)
        return s.q
class Tame:
    def __init__(s, c, x, y, level, z, stand, pose, hand=0, wraps=(), end=(4, 8, -20), digits=Beast.OPEN):
        s.c, s.level, s.z, s.st, s.rest, s.pose, s.n, s.wraps, s.digits = c, level, z, stand, stand, pose, hand, wraps, digits; s.me = Lad(c, x, y, level, Tied()); s.me.gear.fistless = (hand == 0, hand == 1); s.me.p = pose; s.me.calm = False; s.end = Loose(*end, level); s.live = 1.0; s.paw = None; s.b = None; c.front.append(s.draw)
    def draw(s, a, t):
        E, Wr, ang, g = s.st; L = s.level; n = lambda k, v=9.: (float(noise(np.array(t / v), np.array(k * 7. + L), 3)) - .5) * 2 * s.live; tw = 7 * n(5, 3.) if t // 16 % 3 == 1 else 0
        dg = tuple((A[0], A[1] + (B[1] - A[1]) * g + 9 * n(i + 1, 5.), A[2] + (B[2] - A[2]) * g + 7 * n(i + 1, 4.), A[3] + (B[3] - A[3]) * g) for i, (A, B) in enumerate(zip(s.digits, GRIP)))
        s.b = b = grown(s.me, (E[0] + n(1) * L * .7, E[1] + n(2) * L * .7), (Wr[0] + n(3) * L, Wr[1] + n(4) * L), ang + tw + 5 * n(6), s.z, s.n, level=L, digits=dg, wraps=s.wraps, thorns=float(L > 1), heat=.8 + .2 * n(8)); q = s.end.step(polar(b.W, b.ang + 150, 3 * s.z), t, n(9) * .4); P = np.zeros((H, W), int); strip(P, q, (4, 4.4, 5)[L - 1], (.5, .68), L + 2, loose=True)
        lay(a, s.c, P); lay(a, s.c, join(b))
        if t % (19, 13, 9)[L - 1] == 0: u, v = b.tips[t % 4]; s.c.burst('ember', u, s.me.y, max(0, s.me.y - v), 1 + L // 2, .7, 270, 60, lift=.9, life=18)
        if L > 1 and t % 11 == 4: s.c.burst('smoke' if 'smoke' in RAMP else 'steel', b.E[0], s.me.y, s.me.y - b.E[1] + 6, 1, .6, 270, 60, lift=.6, life=16)
    def beat(s, n, st, how='both', pose=None, go=0, fn=None):
        A = s.st; m = s.me.play(Key(pose, n, go, 'into' if how == 'in' else how)) if pose else s.me.keep(n)
        for i in range(n):
            k = EASE[how]((i + 1) / n); s.st = tuple((A[j][0] + (st[j][0] - A[j][0]) * k, A[j][1] + (st[j][1] - A[j][1]) * k) if j < 2 else A[j] + (st[j] - A[j]) * k for j in range(4)); next(m, None); fn(i) if fn else None; yield
    def idle(s, n):                                  # small life: 1 its fingers dig, 2 the hand opens and he presses it down, 3 it paws the ground
        t = 0
        while n > 0:
            R = s.rest; m = min(n, (9, 9, 8)[s.level - 1]); k = t % 3; E, Wr, a, g = R; q = R
            if s.level == 1: q = (E, (Wr[0] + (0, 2, 1)[k], Wr[1] + (0, -3, 1)[k]), a - (0, 26, -6)[k], (0, .5, 0)[k])
            if s.level == 2: q = (E, (Wr[0] + (0, 1, -1)[k], Wr[1] + (0, -4, 5)[k]), a + (0, -8, 22)[k], (.75, 0, .5)[k]); s.me.gust = ((-.2, .3), (-.5, .7), (0, 0))[k]
            if s.level == 3: q = (E, (Wr[0] + (0, 5, -5)[k], Wr[1] + (0, -9, 1)[k]), a + (0, -30, 12)[k], (0, .1, .2)[k])
            p = s.pose.but(lean=s.pose.lean + (0, -.08, .06)[k], sink=(0, -1, 0)[k] if s.level > 1 else 0); yield from s.beat(m, q, 'in' if s.level == 3 and k == 2 else 'both', p); n -= m; t += 1
            if s.level == 3 and k == 2 and m == 8: s.scratch()
        s.st = s.st
    def scratch(s):
        for i, (u, v) in enumerate(s.b.tips[1:]):
            q = [(u - 1, v), (u + 5, v + 1), (u + 12, v)]; s.groove(q, 3, i + s.c.t)
        s.c.turf(s.b.tips[2][0], s.b.tips[2][1], 3, 1.4)
    def groove(s, q, w, seed, n=1, off=None):        # it opens behind the claw and stays
        t0 = s.c.t
        def g(a, t): k = min(1, (t - t0 + 1) / n); p = curve(q, 2); trench(a, p[:max(3, round(len(p) * k))], w, seed, off)
        s.c.back.append(g)
def rakes(c, L, n=5):                                # claws in the air: (points, width) each, then they tear open from their thin end and are gone
    def g(a, k):
        P = np.zeros((H, W), int); [tear(P, q, w * (1, 1, .85, .6, .4, .25)[k], i + 2, .45, 5 if k < 3 else 3) for i, (q, w) in enumerate(L)]
        if k > 1: P[noise(XX / 3, YY / 2, 5) < (k - 1) * .22] = 0
        lay(a, c, P)
    c.lay(g, n)
def hit(c, x, y, r, seed): c.lay(lambda a, k: star_(a, c, x, y, r * (1, 1.25, .8)[k], seed), 3)
def look():
    c = Air(seed=27); G = P['guard'].but(sink=0, lean=0, feet=((-3, 0), (4, 0)))
    one = Tame(c, 22, 40, 1, .64, ((4, 0), (10, 1), 60, 0), G.but(near=(9, -5), far=(8, -8)), end=(4, 8, -25), wraps=((1, .3, 3.6, .4), (1, .75, 3.6, -.3)), digits=((1, 62, -22, 10), (-1, -46, 18, 11), (-.1, -6, 10, 13), (1, 30, 4, 12)))
    two = Tame(c, 17, 97, 2, .74, ((14, 1), (21, -10), -56, .3), G.but(near=(10, -8), far=(10, -11), lean=-.2, hands=('fist', 'palm')), wraps=((1, .5, 3.4, .4),), end=(4, 9, -5))
    six = Tame(c, 92, 64, 3, .98, ((14, -27), (44, -21), 74, 0), P['wide'].but(sink=0, near=(7, -7), far=(15, -11), feet=((-5, 0), (4, 0))), 1, ((0, .6, 4, .3), (1, .8, 4.4, .3)), (4, 11, -25), ((1, 44, -12, 15), (-1, -40, 12, 16), (-.35, -12, 10, 19), (.45, 14, -4, 18)))
    f1, f2, f3, f4 = crab(c, 70, 40, None), crab(c, 86, 97, None), crab(c, 195, 90, lambda: (187, 79), .5), crab(c, 196, 57, lambda: (194, 57), .5)
    for f in (f1, f2, f3, f4): f.dir = 'left'
    def act1():
        s, me = one, one.me; yield from s.idle(9); keys.say('1: a burnt arm in red cloth'); keys.tap('light'); yield from s.beat(6, ((-2, -6), (2, -14), -70, .3), 'out', G.but(near=(4, -11), far=(9, -7), lean=-.25, sink=1)); me.gust = (-1, .2)
        yield from s.beat(2, ((11, -3), (20, -2), 12, 0), 'in', P['cross'].but(near=(11, -9), far=(-4, -7), sink=0), 5); x, y = s.b.at[0]; rakes(c, [([(x + 14, y - 15 + q), (x + 24, y - 12 + q), (x + 33, y - 2 + q)], w) for q, w in ((0, 4), (9, 5))], 4); f1.hit(1.0, 0, 2.4, 40, 9); hit(c, f1.x - 6, y - 1, 6, 3); c.burst('ember', x + 22, me.y, 9, 9, 2.2, 0, 70, lift=1, life=20); s.groove([(x + 14, me.y + 2), (x + 26, me.y + 3), (x + 40, me.y + 1)], 3, 4, 3); c.shake(2)
        yield from s.beat(3, ((11, -2), (21, 0), 20, .1), 'out'); yield from s.beat(13, s.rest, 'both', s.pose, -5); yield from s.idle(200)
    def act2():
        s, me = two, two.me; yield from s.idle(43); keys.say('2: the claw is black and wants out'); keys.tap('light'); yield from s.beat(7, ((8, -12), (6, -32), -120, .5), 'out', G.but(near=(6, -14), far=(8, -8), lean=-.45, sink=1)); me.gust = (-1.6, .4); me.flare = .4; s.end.way = 200; s.end.l = 13
        yield from s.beat(2, ((13, -9), (34, -5), 10, 0), 'in', P['cross'].but(near=(11, -10), far=(-4, -8), sink=0), 9); x, y = s.b.at[0]; me.smear = ''; rakes(c, [([(x + 42, y - 18 + q), (x + 57, y - 16 + q), (x + 70 + i * 3, y - 6 + q)], w) for i, (q, w) in enumerate(((0, 5), (8, 7), (17, 6)))], 6); f2.hit(1.7, .1, 2.8, 60, 14); hit(c, f2.x - 8, y - 2, 9, 4); c.shake(4); c.turf(x + 62, me.y, 8, 2.6)
        for i, (dy, w) in enumerate(((-3, 5), (4, 6))): s.groove([(x + 34, me.y + dy), (x + 58, me.y + dy + 2), (x + 78 + 6 * i, me.y + dy - 1)], w, i + 5, 3)
        c.burst('blood' if 'blood' in RAMP else 'ember', x + 50, me.y, 12, 8, 2.4, 0, 80, lift=1, life=20); yield from s.beat(4, ((14, -8), (37, -3), 14, .1), 'out'); s.end.way = -5
        def shorter(i): s.end.l += (9 - s.end.l) * .15; me.flare *= .8
        yield from s.beat(15, s.rest, 'both', s.pose, -9, shorter); s.end.l = 9; me.flare = 0; yield from s.idle(200)
    def act3():
        s, me = six, six.me; yield from s.idle(80); keys.say('3: longer than he is tall'); keys.tap('light'); me.flare = .8; me.gust = (-.4, 1)
        yield from s.beat(9, ((9, -22), (28, -31), -46, .45), 'out', s.pose.but(sink=-2, lean=-.1, near=(9, -10), far=(14, -15), feet=((-4, 0), (4, -1)))); yield from s.beat(3, ((8, -23), (24, -33), -58, .3), 'out'); me.gust = (-2.4, .6)
        yield from s.beat(3, ((20, -26), (49, -12), 46, 0), 'in', P['cross'].but(near=(9, -8), far=(14, -10), view='down', sink=0, lean=.3, feet=((-8, 0), (5, 0))), 6); T = s.b.tips; c.shake(9)
        rakes(c, [([(T[i][0] - 34, T[i][1] - 52), (T[i][0] - 8, T[i][1] - 34), (T[i][0] + 2, T[i][1] - 3)], w) for i, w in ((1, 8), (2, 10), (3, 8))], 5); hx, hy = s.b.palm(); t0 = c.t; c.back.append(lambda a, t: (crater(a, hx + 8, 77, 19, 7, k=(t - t0 + 1) / 3), scar(a, hx + 8, 77, 19, 7, 4) if t > t0 + 1 else None)); _ = [c.lay(lambda a, k, A=A, z=z: sod(a, hx + 6 + math.cos(A) * (18 + 9 * EASE['out'](min(1, k / 5)) * z), 75 + math.sin(A) * (8 + 5 * z), (3 + 4 * z) * min(1, (k + 1) / 2) * min(1, (14 - k) / 6), .8 * math.cos(A)), 14) for A, z in ((.3, .9), (1.1, .5), (1.9, 1), (2.8, .6), (3.5, .9), (5.9, .7))]; c.turf(hx + 6, 75, 16, 4.2)
        for f, v in ((f3, .7), (f4, -.7)): f.hit(.2 if v > 0 else -.5, v * .7, 4.4, 90, 13)
        hit(c, f3.x - 4, f3.y - 10, 12, 5); hit(c, f4.x - 5, f4.y - 8, 9, 6); c.burst('ember', hx, 77, 8, 16, 3.4, lift=2.4, life=30); yield from s.beat(3, ((20, -25), (49, -11), 48, .1), 'out')
        for i, (u, v) in enumerate(T[1:]): s.groove([(u - 2, v), (u + 8, v + 1), (u + 19 - i * 4, v)], 7 - i, i + 3, 7, (None, .85, None)[i])
        def run(i): me.gust = (-1.6, .4); c.dust(me.x - 4, me.y, 4, 1) if i % 2 == 0 else None; c.turf(s.b.tips[2][0], s.b.tips[2][1], 3, 2.4)
        yield from s.beat(8, ((19, -22), (56, -12), 42, .15), 'out', P['wide'].but(sink=2, near=(8, -9), far=(15, -10), lean=-.2, feet=((-3, 0), (9, 0))), 6, run)
        def calm(i): me.flare *= .86
        yield from s.beat(18, s.rest, 'both', s.pose, -12, calm); me.flare = 0; yield from s.idle(200)
    keys.say('it is his, and it is not his'); return c.film(act1(), act2(), act3(), n=140)
