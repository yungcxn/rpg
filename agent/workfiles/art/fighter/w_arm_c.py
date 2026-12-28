# w_arm_c.py: c, Tied Together: the fist leaves a turn of the band round who it hits (tie), one band runs from it to all of them; run() what one feels all feel
from w_arm_play import *
from w_arm_shapes import RING
class Bound(Wild):
    def __init__(s, c, x, y, level): super().__init__(c, x, y, level, (24, -14), 20, 1, 1, None, 1, HOLD, .8, 0, (.68,) * 4 if level < 3 else (.8,) * 4); s.fist = 1; s.T = []; s.fan = 0; s.bands = s.cloth; s.taut = s.tt = s.wave = s.thick = 0; s.born = {}; c.back.append(s.under)
    def tie(s, f):
        if f in s.T: return
        s.T.append(f); s.born[f] = s.c.t; f.was = was = f.cell; h = 11 if f.big else 8
        def cell(): q = was(); return Cell(tied(q.px, h, .15, 1 if f.x > s.me.x else -1), q.glow)
        f.cell = cell; s.fl.add(f.x, f.y - 10, f.y, 5, 'r', 2, -90, 200, 2.6)
    def loosen(s):
        for f in s.T: f.cell = f.was
        s.T = []; s.fan = 0
    def span(s, a, i, t):                            # who is tied to the next one, the last to the fist: cloth that sags to the grass between blows, whips when it is new or a blow runs, stands straight only while it is pulled
        e = lambda f: (f.x, f.y - f.lift - (11 if f.big else 8)); f = s.T[i]; b = s.b; q = e(f); n = len(s.T); p = polar(polar(b.palm(), b.ang, 2 * s.z), b.ang + 90, (i - 1.5) * 4 * s.z * s.fan); o = p if i == n - 1 else e(s.T[i + 1]); o = (o[0] + (p[0] - o[0]) * s.fan, o[1] + (p[1] - o[1]) * s.fan)
        d = math.dist(o, q); age = t - s.born[f]; k = s.tt; low = max(f.y, s.me.y if i == n - 1 else s.T[i + 1].y) + 1; sag = (1 - k) * min(17, 4 + d * .16); wh = (7 * math.exp(-age / 7) + 5 * s.wave) * min(1, d / 40); P = []
        for j in range(9): u = j / 8; P.append((o[0] + (q[0] - o[0]) * u, min(low, o[1] + (q[1] - o[1]) * u + sag * 4 * u * (1 - u) + math.sin(u * 9 - t * .9) * math.sin(math.pi * u) * (wh + 1.1 * (1 - k)))))
        if d > 5: strip(a, P, 3.8 + s.thick, ((.36,), (.62,), (.45,), (.7,))[i % 4], i + 1, (0, 0))
    def under(s, a, t):                              # behind every body
        s.tt += (s.taut - s.tt) * .4; s.wave *= .82
        if s.b and s.T: L = np.zeros((H, W), int); [s.span(L, i, t) for i in range(len(s.T) - 1) if s.fan < .5]; lay(a, s.c, L)
    def cloth(s, a, t, b):
        if s.T: L = np.zeros((H, W), int); [s.span(L, i, t) for i in range(len(s.T)) if s.fan >= .5 or i == len(s.T) - 1]; lay(a, s.c, L)
    def run(s, vx, up, size=8, stun=22):             # the blow goes on along the cloth from the one he holds, a body every two frames
        s.taut = 1; s.wave = 1
        for i, f in enumerate(s.T[-2::-1]): f.hit(vx * (1 if f.x > s.me.x else -1), .1 * (-1) ** i, up, stun); bite(s.c, f.x, f.y - 11 - f.lift, size, i + 3); s.c.turf(f.x, f.y, 5, 2.4); s.fl.add(f.x, f.y - 10, f.y, 3, 'rs', 2.4, -90, 200); s.c.shake(3); s.wave = 1; yield from s.beat(2)
        s.taut = 0
    def punch(s, f, tie=True, vy=0, **k):
        w0 = f.way; f.way = None; g = jab(s, f, turn=False, **{'push': .9, 'up': 1, 'after': 6, **k}); n = f.hits
        for _ in g:
            if tie and f.hits > n:
                if f not in s.T: f.vy = vy
                s.tie(f)
            yield
        f.way = w0
def rag(c, x, y, d, l, seed): bake(c, lambda a: strip(a, [(x, y), polar((x, y), d, l * .5), polar(polar((x, y), d, l * .5), d + 50, l * .5)], 4.4, (.55,), seed, (1, 1)))
def rule():
    c = Air(seed=41); w = Bound(c, 40, 76, 2); me = w.me; A = crab(c, 92, 74); B = prowl(c, crab(c, 152, 84), 112, 8, 1); A.speed = B.speed = 1.3
    def act():
        keys.say('a light ties the one it hits'); yield from w.idle(5); yield from w.punch(A, push=.5); A.speed = 2.4; A.way = lambda: (72, 99); yield from w.idle(6); keys.say('the same band ties the next'); yield from w.beat(7, pose=P['dash'].but(near=(9, -9), far=(-4, -8), sink=1, lean=.4), go=48); B.way = None; yield from w.punch(B, push=.4); A.speed = 1.9; A.way = lambda: (62, 99); B.way = lambda: (me.x + 58, 82); yield from w.idle(9)
        keys.say('heavy on one: the other feels it'); keys.tap('heavy'); A.way = B.way = None; me.flare = .5; yield from w.punch(B, push=.5, up=2.6, wait=8, go=6, after=1, key=None)
        yield from w.run(.8, 3.6, 13, 30); yield from w.rest(7, go=-4); yield from w.idle(6); keys.say('now without the band'); [w.fl.add(f.x, f.y - 9, f.y, 8, 'r', 2.4, -90, 220, 3) for f in w.T]; [rag(c, x, 84, d, 11, 2 + d) for x, d in ((me.x + 22, 20), (me.x - 24, 160))]; w.loosen(); me.flare = 0; B.speed = 1.6; B.way = lambda: (me.x + 58, 82); yield from w.idle(9); keys.tap('heavy'); keys.say('only the one he hits feels it'); yield from w.punch(B, False, push=1.4, up=2.8, wait=8, key=None); B.way = lambda: (min(188, me.x + 70), 82); yield from w.idle(60)
    return c.film(act(), n=132)
def fight():
    c = Air(seed=52); w = Bound(c, 78, 68, 3); me = w.me; A = prowl(c, crab(c, 126, 62), 46, -8, 3); B = prowl(c, crab(c, 152, 94), 72, 24, 3); D = crab(c, 24, 74); E = prowl(c, big(c, 194, 62), 112, -6, 3); G = prowl(c, crab(c, 168, 32), 92, -36, 3); F4 = (A, B, D, E, G); _ = [setattr(f, 'speed', 1.2) for f in F4]; me.dir = 'left'; w.ang = 20
    def act():
        keys.say('the cloth is the weapon'); yield from w.idle(5); yield from w.punch(D); prowl(c, D, -50, 5, 2); w.turn(1); keys.say('each light ties one more'); yield from w.punch(A, push=.8, after=5, vy=-2.2); A.speed = 2.2; prowl(c, A, 26, -38, 2); yield from w.punch(B, go=10); prowl(c, B, 58, 18, 2); yield from w.rest(4)
        keys.say('three on one band'); yield from w.idle(6); keys.tap('heavy'); _ = [setattr(f, 'way', None) for f in w.T]; keys.say('heavy: it runs along the cloth'); me.flare = .5; yield from w.punch(B, push=.5, up=3, wait=7, after=1, key=None); yield from w.run(.3, 3.4, 12); A.vy = -.3; prowl(c, D, -50, 5, 2); prowl(c, A, 34, -36, 2); prowl(c, B, 48, 20, 2); yield from w.rest(6); yield from w.idle(3)
        B.way = None; keys.say('it bolts, and he hangs on it too'); w.mine = [B]; B.dir = 'right'; B.vx, B.vu, B.lift, B.stunned = 2.7, 2.4, .1, 16; w.taut = 1; me.gust = (-3, .6); hold = lambda: (B.x - 42, B.y - 16 - B.lift)
        yield from w.beat(4, at=hold, ang=8, how='out', pose=P['cross'].but(near=(12, -10), far=(-5, -9), lean=.6), go=5, live=.2); c.dust(me.x, me.y, 5, 1); yield from w.beat(6, at=hold, ang=8, how='out', pose=P['arrow'].but(near=(13, -10), far=(-2, -13), roll=4), go=20, lift=9, live=.2); yield from w.beat(5, at=hold, ang=10, pose=P['guard'].but(sink=3, lean=.6, near=(11, -6), far=(6, -2), feet=((-9, 0), (3, 0))), go=8, lift=0, how='in', sweep=False); c.dust(me.x + 6, me.y, 7, 1); c.turf(me.x + 6, me.y, 6, 2.4); c.shake(4); w.taut = 0; w.mine = []; prowl(c, A, 6, -40, 2); prowl(c, B, 2, 32, 2); B.speed = 2.4; prowl(c, E, 58, -4, 2); prowl(c, D, -62, 5, 2); yield from w.beat(6, pose=HOLD); yield from w.idle(5)
        keys.say('the big one goes on it as well'); yield from w.punch(E, push=.5, up=0, go=6); keys.say('and four feel one blow'); keys.tap('heavy'); yield from w.punch(E, push=.4, up=0, wait=7, after=1, key=None); yield from w.run(.3, 2.6, 11); yield from w.rest(5); keys.press('light'); w.taut = 1; keys.say('light held: he pulls it tight'); R = ((-36, 5), (-16, 25), (18, 26), (38, 6)); O_ = (D, B, A, E); X = 122; T0 = {f: (f.x, f.y) for f in O_}
        for i, f in enumerate(O_): f.way = None; w.mine.append(f)
        def tug(k0, k1, n=14, back=False):
            def fn(i):
                k = EASE['both']((i + 1) / n); me.gust = (-.6, .4); w.mine = list(O_)
                for f, (dx, dy) in zip(O_, R): q = k0 + (k1 - k0) * k; x, y = T0[f]; f.x = x + (X + dx - x) * q; f.y = y + (72 + dy - y) * q; f.stunned = 12; f.lean = .15 * (1 if x > X else -1); f.dir = ('right' if dx > 0 else 'left') if back else 'left' if dx > 0 else 'right'; c.dust(f.x, f.y, 2, 1) if i % 4 == 0 else None
            return fn
        yield from w.beat(12, rel=(14, -20), ang=-10, bow=1, pose=HOLD.but(lean=-.55, feet=((-6, 0), (6, 0))), go=62 - me.x, fn=tug(0, .7, 12)); keys.let('light'); keys.press('heavy', 3); keys.say('heavy held: round and round'); me.flare = .7; w.mine = list(O_)
        G.speed = 2; G.way = lambda: (194, 26); up = HOLD.but(lean=-.4, near=(9, -11)); tg = tug(.7, 1, 6)
        def first(i): w.fan = min(1, (i + 1) / 5); tg(i)
        yield from w.beat(6, at=(X - 14, 27), ang=62, z=1.3, bow=.72, how='out', pose=up, fn=first, live=.6); keys.stage(1); warm(c, X, 84, 28, 20); yield from w.beat(9, at=(X - 14, 26), live=.7, fn=lambda i: [setattr(f, 'stunned', 12) for f in O_])
        for n, sc in enumerate((.66, .34)):          # a turn round the wrist: they come heels first, furrows before them, the bands short and thick
            T0.update({f: (f.x, f.y) for f in O_}); R1 = [(dx * sc, 14 + (dy - 14) * sc) for dx, dy in ((-36, 5), (-16, 25), (18, 26), (38, 6))]; R = tuple(R1); [groove(c, [T0[f], ((T0[f][0] + X + d[0]) / 2, (T0[f][1] + 73 + d[1]) / 2), (X + d[0], 73 + d[1])], 5, i + 7 * n, 8) for i, (f, d) in enumerate(zip(O_, R))]; go_ = tug(0, 1, 8, True); w.thick = 1.3 * (n + 1); w.turns = 2 + n; me.gust = (1, 1); [setattr(f, 'shake', True) for f in O_]
            def fn(i, n=n):
                go_(i); c.shake(2 + n)
                for f, d in zip(O_, (-16, 12, -12, 9)): f.turn += (d * (n + 1) * (1 + n * .5) - f.turn) * .3
            yield from w.beat(8, at=(X - 12, 25 + 2 * n), ang=62 + 200 * 0, live=.8 + n, fn=fn); keys.stage(n + 2); w.fl.add(X, 46, 90, 8, 'rs', 2.4, -90, 260, 3)
        t0 = c.t; keys.say('all into one knot')
        def knot(a, t):                              # the bundle: cloth round and round it, out of it legs, claws and a trumpet; its seams go white
            L = np.zeros((H, W), int); k = min(1, (t - t0 + 1) / 5); sw = 1 + .05 * math.sin(t * 1.7) + .012 * (t - t0)
            for j, (y0, tilt, r_, n0) in enumerate(((60, 6, 14, 0), (77, 6, 17, .1), (68, -8, 18, .2))):
                r1 = r_ * sw; m = max(3, round(9 * min(1, max(.05, k * 1.3 - n0)))); q = [(X + r1 * math.cos(math.pi * (1 - v / 8)), y0 + tilt * (v / 4 - 1) + 5.5 * math.sin(math.pi * v / 8)) for v in range(m)]; strip(L, q, 4.4, ((.4,), (.62,), (.25,))[j], j + 4, (0, 0))
                if t - t0 > 6: trace(L, [(x, y + 1) for x, y in q[1:-1]], 'W' if (t + j) % 3 else 's', 1)
            lay(a, c, L)
        c.front.insert(0, knot); [setattr(f, 'z', -1) for f in ()]; yield from w.beat(12, at=(X - 12, 24), live=2, fn=lambda i: ([setattr(f, 'stunned', 12) for f in O_], c.shake(3)))
        c.front.remove(knot); keys.let('heavy'); me.gust = (-2, 1); me.flare = 1; c.front.insert(0, knot); yield from w.beat(3, at=(X - 12, 46), ang=74, z=1.3, how='in', sweep=False, pose=P['cross'].but(near=(11, -10), far=(-4, -8), lean=.45, sink=0)); c.stop = 2; yield; c.front.remove(knot); w.loosen(); w.thick = 0; w.turns = 1; dent(c, X - 5, 82, 30, 11, 0, 6); c.white(3, 4); c.shake(11); bite(c, X - 4, 80, 18, 4); warm(c, X, 84, 30, 14); c.turf(X - 4, 82, 22, 4.2); keys.say('the knot bursts')
        t1 = c.t; tf = random.Random(8); SO = [(tf.uniform(0, TAU), tf.uniform(.8, 1.35), tf.uniform(2.5, 6)) for _ in range(15)]; opens(c, lambda a, k: [sod(a, X - 5 + math.cos(A) * 36 * v * (.6 + .4 * k), 82 + math.sin(A) * 15 * v * (.6 + .4 * k), z * k, .9 * math.cos(A)) for A, v, z in SO], 4)      # the ring of torn turf, c's own mark
        for f, v, u, sp in zip(O_, ((-2.6, -.3), (-2.3, .5), (2.2, .3), (5, .2)), (5, 4.6, 6, 0), (-16, 13, 17, 0)): f.shake = False; f.lean = 0; f.turn = 0; f.hit(v[0], v[1], u, 300, sp)
        E.sq = .8; w.mine = []; scare(c, X, 90); g = random.Random(3); RG = [(X + g.uniform(-20, 20), 60 - g.uniform(0, 20), g.uniform(-3, 3), -g.uniform(1.5, 3.6), g.uniform(0, 360), g.uniform(12, 17), 92 + g.uniform(-22, 12)) for _ in range(9)]
        def rags(a, k):
            for j, (x, y, vx, vy, d, l, gy) in enumerate(RG):
                y1 = y + vy * k + .11 * k * k; K_ = min(k, 40)
                if y1 > gy: k1 = (-vy + math.sqrt(max(0, vy * vy + .44 * (gy - y)))) / .22; y1 = gy; K_ = min(k, k1)
                u = (x + vx * K_, y1); A_ = d + 15 * K_; q = polar(u, A_, l * .55); strip(a, [u, q, polar(q, A_ + (50, -60)[j % 2], l * .5)], 4.6, (.55,), j + 3, (1, 1))
        c.lay(rags, None, back=True); G.speed = 1.1; G.way = lambda: (me.x + 60, 48); yield from w.beat(9, at=(X - 12, 51)); keys.say('what one felt, all felt'); yield from w.beat(8, rel=(30, -34), ang=20, z=1, pose=HOLD.but(lean=-.3), how='both'); me.flare = .2; yield from w.rest(9, ang=30, g=1, z=.8); me.flare = 0; yield from w.idle(6); keys.say('one is left, and one strip'); yield from w.punch(G, push=.5, up=1.6); G.way = lambda: (158, 50); keys.say('i tied it to the small one'); yield from w.idle(12)
        G.way = None; w.taut = 1; me.gust = (.6, .4); yield from w.beat(4, rel=(16, -20), pose=HOLD.but(lean=-.5, near=(6, -11)), how='out', go=-3); G.vx, G.vu, G.lift, G.stunned, G.lean = -2.2, 1.6, .1, 20, .4; c.dust(G.x, G.y, 5, 1); w.taut = 0; keys.say('it bows'); yield from w.beat(8, rel=(24, -16), pose=HOLD); G.sq = .78; G.stunned = 0; yield from w.idle(90)
    return c.film(act(), n=304)
