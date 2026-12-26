"""stag_sky: the held heavy of the storm without a target: the clouds meet 60 px ahead of him the way he looks (Meet), their shadow is the aim. cloud and bolt are antlers_sky.py's; the shadow is the cloud's own shape laid on the grass"""
import antlers
from antlers import *
import stag_burn
FAR, BEAT, TOP_, OVER = 60, .15, .088, 52                    # px ahead of him; how quick the swing follows him; at most this much of a turn a frame (radians): 5 px on the ground
LOOKS = dict(right=0., down=math.pi / 2, left=math.pi, up=-math.pi / 2)
DIM = dict(W='y', y='b', b='n', n='n', s='u', o='u', u='w', w='w', r='w', e='u', i='p', R='w', c='n', p='n')      # who stands in it, a tone darker
class Meet(Bank):
    """the clouds as one, over a place that turns round with him. s.st 0 to 1: how far the stages have drawn it together"""
    def __init__(s, c, me, L):
        super().__init__(c, me.x, me.y, 5, (25, 36, 48)[L - 1], (11, 15, 20)[L - 1]); s.me = me; s.L = L; s.spin = 1; s.st = 0.; s.a = LOOKS[me.dir]; s.v = 0.; s.on = set(); s.fixed = None; s.past = []; s.place()
    def high(s): return OVER * max(0, math.sin(s.a)) ** 1.5      # before him it would hang on his feet: it goes over his head instead
    def place(s): s.x, s.y = s.fixed or (s.me.x + FAR * math.cos(s.a), s.me.y + FAR * math.sin(s.a))
    def swing(s):                                   # a weight on a string: it stays a beat behind, comes round over his front, and is slow at the end
        d = (LOOKS[s.me.dir] - s.a + math.pi) % math.tau - math.pi
        if abs(abs(d) - math.pi) < .3 and s.me.dir in ('left', 'right'): d = abs(d) if s.me.dir == 'left' else -abs(d)
        s.v += BEAT * BEAT * d - 2 * BEAT * s.v; s.v = max(-TOP_, min(TOP_, s.v)); s.a += s.v
        if abs(d) < .01 and abs(s.v) < .004: s.a, s.v = LOOKS[s.me.dir], 0.
    def shape(s, px):
        """px of the shadow, k how dark: the cloud's roll over each column gives its two rims; torn wide while they gather, drawn together stage by stage"""
        o = {}; wide = 1.24 - .3 * s.st; lo, hi = {}, {}
        for x, y in px: lo[x] = min(lo.get(x, 0), y); hi[x] = max(hi.get(x, -9), y)
        if not lo: return o
        x0, x1 = min(lo), max(lo); T = s.t; back = -R(s.v * 60)
        for X in range(R(x0 * wide), R(x1 * wide) + 1):
            x = R(X / wide); H = [-lo[q] for q in (x - 2, x - 1, x, x + 1, x + 2) if q in lo]
            if not H: continue
            h = sum(H) / len(H); e = max(0, 1 - (abs(X) / (x1 * wide + 1)) ** 2.4); b = (h * .5 + 1.5) * e ** .6; f = (h * .3 + 2.5 + 1.8 * noise2(x // 4, 3, s.seed)) * e ** .6
            for Y in range(-R(b) - 1, R(f) + 2):
                m = max(abs(X) / (x1 * wide + 1), -Y / (b + .1) if Y < 0 else Y / (f + .1)); n = float(da.vn((X + T * .12) / (7 - 2 * s.st), Y / 2.1 + 9, 3)); g = float(da.vn(X / 3.1 - T * .03, Y / 1.4, 6))
                if m + (.62 - .3 * s.st) * (1 - n) + .16 * g > .62 + .5 * min(1, s.full) + .16 * s.st: continue
                dark = .84 * s.st - .06 - m + .55 * (n - .5) + .14 * (g > .6); o[X + (back if abs(Y) > b * .5 and g > .45 else 0), Y] = dark
        return o
    def draw(s, sc, t):
        s.t += not s.hold; s.light = max(0, s.light - .34); s.swing(); s.place()
        if s.full < .08: s.on = set(); s.dim(); return
        px = vapour(s.t, s.seed, s.w, s.h, s.dark, s.full, s.way, s.spin, s.light, s.at); G = sc.ground.load(); o = {}; D = s.shape(px); X, Y = R(s.x), R(s.y); s.on = {(X + a, Y + b) for a, b in D}
        for (a, b), k in D.items():                 # it is a shadow: the grass is seen in it, each px a tone darker; in its heart the ground is dark and the blades are what is left of the light
            q = (X + a, Y + b)
            if 0 <= q[0] < sc.w and 0 <= q[1] < sc.h: tuft = G[q] == RGB['g']; o[a, b] = ('g' if tuft and noise2(q[0], q[1], 2) > .3 else 'n') if k > 0 else 'n' if tuft else 'g'
        sc.flat(Cell(o), X, Y); px and sc.put(Cell(px, True), X, Y, lift=s.up + s.high(), shadow=False, z=min(20, R(s.me.y) - Y - 1)); s.dim()
    def under(s): return [f for f in s.c.foes if not f.hidden and any((R(f.x) + a, R(f.y) + b) in s.on for a in (-3, 0, 3) for b in (-1, 1))]
    def dim(s):
        U = s.under() if s.on else ()
        for f in s.c.foes: f.tint = DIM if f in U and getattr(f, 'shock', 0) <= 0 else None
def stand_up(c, big):                               # antlers_sky.rise, but where the shadow lies: the blades in it stand on end, longer by the stage
    seed = 11; r = (17, 25, 34)[big.L - 1]
    def d(sc, t):
        k = big.st
        if k <= 0 or big.full < .5: return
        for j in range(26):
            a, q = noise2(j, 1, seed) * 6.283, noise2(j, 2, seed) ** .5; h = (2 + 7 * k) * (1.1 - q) * (.6 + .6 * noise2(j, 3, seed)) + (t + j) % 2 * .8 * k; px = {(R(math.sin(j) * v * .12 - big.v * v * 5), -v): 'g' for v in range(R(h))}
            if h > 5: px.update({(u + 1, v): 'w' for u, v in list(px)}); k > .6 and (t + j * 3) % 7 < 2 and px.update({(0, -R(h)): 'W', (0, -R(h) - 1): 's'})
            sc.put(Cell(px), big.x + math.cos(a) * q * r, big.y + math.sin(a) * q * r * .34, shadow=False)
    c.each.append(d)
def gather(c, big, C, n=20):                        # the clouds go to the place, wherever he looks by then
    for b in C:
        def g(b=b, x=b.x, y=b.y, u=b.up, o=(b.x - c.me.x) * .2):
            for i in range(n): k = EASE['both']((i + 1) / n); b.x, b.y, b.up = lerp(x, big.x + o, k), lerp(y, big.y, k), lerp(u, UP - 4 + big.high(), k); yield
            yield from b.to(12, full=0.)
        c.go(g())
def charged(c, me, big, n, L, sink=22, each=lambda i, k: None, word='the shadow draws together, darker by the stage'):      # antlers_play.charge, the shadow with it
    for i in range(n):
        if i == 1 and word: strip.say(word)
        for k, _ in enumerate(me.play(called(L, i, 14))):
            big.st = (i + (k + 1) / 14) / n; big.up = UP - sink * big.st; big.dark = 1 + big.st; big.spin = 1 + 1.5 * big.st; each(i, k)
            if k in (9, 11) and i: big.light = .3 + .3 * i; big.at = (-9, 11)[k > 9]
            yield
        strip.stage(i + 1); strike(c, lambda: tip(me), lambda: (big.x - big.w * .6, big.y, big.up + big.high() - 1), L, .2 + .1 * i, 6, 1, 4)
def called(L, i, n): return Key({**poses(L)['call'][1], 'chest': (-3 - i, -2 - 1.5 * i), 'head': (-4 - i, -5 - 2 * i), 'wing': .5 + .15 * i}, n, how='both')
def look_to(me, dir, L, i):                         # held, he turns on the spot: the head sinks, he comes round, it goes up again
    yield from me.play(Key({**me.m, 'head': (me.m['head'][0], me.m['head'][1] + 4), 'chest': (me.m['chest'][0], 1)}, 2)); me.dir = dir; yield from me.play(called(L, i, 5))
def falls(c, me, big, L, host=None):
    """the bolt goes into the shadow; who stands in it, and nobody else, is struck. he stays before it: from the front he is black in its light"""
    x, y = R(big.x), R(big.y); U = big.under(); big.fixed = (big.x, big.y); big.up += big.high(); me.struck_at = c.t; great(c, x, y, L, big, host); t0 = c.fell = c.t
    def fix(sc, t):
        F = len(sc.frames)
        if t - t0 < 3 and F in c.ink: kind, T, *q = c.ink[F]; c.ink[F] = (kind, set(T) - set(body(me)), *q)
        if t - t0 < 24 and me.dir == 'down': sc.put(me.cell(), me.x, me.y, lift=R(me.m['lift']), shadow=False, z=y - me.y + 22)
    c.each.append(fix); return U
def cools(c, me, home=None, late=0):                   # till the grass has it back
    yield from me.settle(9)
    if home: yield from me.turn(home)
    while c.t - c.fell < 31 + late: yield
def let_go(c, me, big, L, host=None, word='the great bolt', hit=lambda U: None):
    big.dark = 2; big.hold = True; yield from wait(8); big.hold = False; let('heavy'); me.smear_on(); yield from me.play(pose(me, 'earth', 3, 0, 'into', head=(8, 5), chest=(4, 4))); me.smear_off(); say(word); U = falls(c, me, big, L, host); big.st = 0; hit(U)
    for f in U:
        if f is host: continue
        f.hit(0, up=2.4, scrap=False, stun=20); c.go(after(3, one(lambda f=f: broken(c, f, 2.6))))
