# w_held_look.py: how he stands with it. Blades: grass that leans to his hands and lights at the tips | thread() a spark that jumps | Hung: the slow
# ring of stones about his shoulders | chip() the small light a palm throws | look(level) one of him, look_all() the clip of all three.
from w_held_him import *
STONES = ("""...l...
..lgb..
.lbybn.
ybbbnnn
.bnnnk.
..nk...""", """....lg...
..lgglb..
lgybbbnn.
.ybbbnnnk
..bbnnnk.
...bnnk..
....nk...""", """.y..
ybn.
bnnk
.nk.""", """.lg...
lgyb..
gybbn.
.bbnnk
..bnnk
...nk.""", """y..
bnk
.nk""")
def stone(a, lit, n, x, y, cut=0):                   # cut: its two halves stand apart, light between them
    rows = STONES[n].split('\n'); w = max(map(len, rows)); px = {}
    for j, r in enumerate(rows):
        for i, c in enumerate(r):
            if c != '.': px[i - w // 2 + (0 if not cut else round(-cut if i - j * .5 < w * .3 else cut)), j - len(rows) // 2 + (round(cut * .4) if cut and i - j * .5 < w * .3 else 0)] = c
    q = {**{e: 'k' for e in ink(px)}, **px}
    if 0 < cut < 3: q.update({(round(j * .5 + w * .3 - w // 2 - .5) + e, j - len(rows) // 2): 'W' for j in range(-1, len(rows) + 1) for e in (0, 1)})
    print_(a, lit, q, x, y)
class Loose:                                         # blades drawn up by the root: one turns over his hand, or five go round him at rib height; pull 0 to 1 how fast
    def __init__(s, c, me, n, seed=1):
        s.c, s.me, s.n, s.pull = c, me, n, .3; s.a, s.sp = 0, 0; rnd = random.Random(seed); s.up = [-6 - 7 * i for i in range(n)]; s.home = [(rnd.uniform(12, 20) * (1 if i % 2 else -1), rnd.uniform(-3, 4)) for i in range(n)]; s.home[0] = (13, 2)
        c.back.append(lambda a, t: s.draw(a, t, False)); c.front.append(lambda a, t: s.draw(a, t, True)); s.last = -1
    def at(s, i):                                    # x, y, height, its turn, before him
        k = max(0, min(1, s.up[i] / 16)); k = k * k * (3 - 2 * k); hx, hy = s.home[i]; f = s.me.f; w = s.up[i]
        if s.n == 1: X, Y, U = 14, 1, 10 + 1.5 * math.sin(s.c.t * .13)
        else: A = i / s.n * math.tau + s.a; X, Y, U = math.cos(A) * 18, math.sin(A) * 6, 7 + 2 * math.sin(i * 2.6 + s.c.t * .08)
        tug = .8 * math.sin(s.c.t * 1.9) if -5 < w < 1 else 0; return s.me.x + f * lerp(hx, X, k) + tug, s.me.y + lerp(hy, Y, k), U * k, lerp(90, 90 + s.sp * (1 if i % 2 else -1) * 1.0 + i * 50, k)
    def go(s, i): s.up[i] = -34 - 6 * i
    def draw(s, a, t, before):
        if t != s.last: s.last = t; s.a += .05 + .16 * max(0, s.pull); s.sp += 7 + 16 * max(0, s.pull); s.up = [u + 1 for u in s.up]
        for i in range(s.n):
            x, y, up, ang = s.at(i)
            if s.up[i] < -8 or (y > s.me.y) != before: continue
            A = math.radians(ang); px = {}; L = 15 if s.n == 1 else (13, 8)[i % 2]
            for j in range(L + 1): e = j - L * .4; b = (3 if s.n == 1 else 1.8) * math.sin(j / L * math.pi); X, Y = round(math.cos(A) * e - math.sin(A) * b), round(-math.sin(A) * e - math.cos(A) * b); px[X, Y] = 'w' if j < 2 else 'n' if j < 4 else 'g'; px.setdefault((X, Y - 1), 'y' if j % 5 else 'W') if L * .3 < j < L * .8 else None
            if s.up[i] < 1: px = {p: c for p, c in px.items() if p[1] <= 2 and c not in 'uw'}
            print_(a, s.c.lit, px, x, y - up - 3)
            if up > 4: m = np.hypot((XX - x) / 3, (YY - y) / 1.1) < 1; a[m & (a == N['l'])] = N['g']
            if 0 < s.up[i] < 9: [a.__setitem__((int(min(H - 1, y - up + 2 + (s.up[i] - 1) * .6)), int(np.clip(x + d, 0, W - 1))), N['w']) for d in (-2, 1, 3)]
def thread(a, lit, p, q, seed, fat=False):           # a spark that jumps from p to q: white, sky under it, thick where it is born
    L = jag(*p, *q, .55, seed, 4); L_ = [(x, y + 1) for x, y in L]; trace(a, L_, 'b', 1, lit); trace(a, L[:max(2, len(L) // 2)], 'y', 2 if fat else 1, lit); trace(a, L, 'W', 1, lit)
def wisp(a, lit, x, y, r, L, t, f=1, seed=0):         # a small light in flight: a torn heart with hooks and three loose tongues behind it, never a rod
    u, dy = (x - XX) * f, YY - y; m = np.zeros((H, W), bool); v = np.zeros((H, W))
    for e, (l, o, w) in enumerate(((1, -.62, .5), (.45, .05, .5), (.74, .66, .42))):
        q = np.clip(u / (L * l), 0, 1); c = o * r * (1 - .5 * q) + r * .95 * np.sin(u / (r * 1.25) - t * .8 + e * 2.4) * q ** .7; h = r * w * (1 - q) ** 1.25 * (.45 + 1.1 * noise(u / 3.2 - t * 1.6, np.full_like(u, e * 5.0), seed + e)); torn = noise(u / 4 - t * 1.6, np.full_like(u, e * 9.0 + 3), seed) > .34 + .2 * q
        k = (u > -1) & (u < L * l) & (np.abs(dy - c) < h) & (torn | (u < r * .6)); m |= k; v = np.where(k, np.maximum(v, .95 - q * .9 - .3 * np.abs(dy - c) / np.maximum(h, .5)), v)
    lay_(a, lit, m, steps(v, 'nbyW', (.12, .3, .55)), 'n'); ball(a, lit, x, y, r, t * 1.6, 4, .95, 'n', seed)
def chip(c, me, w, dist, n=16, on=None, up=0):             # the light a palm throws: born at the hand, slow then fast, torn all its way
    x0, y0 = me.hand(0); y0 -= up; x0 += 6 * me.f; f = me.f; st = c.t % 7
    def g(a, k):
        head = dist * ((k + 1) / n) ** 1.35; wisp(a, c.lit, x0 + f * head, y0, w, min(head + 1, 9 + w * 5.5), c.t, f, st)
        if k == n - 1 and on: on(x0 + f * head, y0)
    c.lay(g, n)
def pop(c, x, y, size, seed=1):                      # where a small light ends: a torn star of unequal rays, its heart goes out first
    rnd = random.Random(seed); R_ = [(e / 9 * math.tau + rnd.uniform(-.25, .25), rnd.uniform(.5, 1.6), rnd.uniform(.16, .34)) for e in range(9)]
    def g(a, k):
        dx, dy = XX - x, YY - y; d = np.hypot(dx, dy) + 1e-6; th = np.arctan2(dy, dx); v = 1 - d / (size * .75); grow = (.8, 1.15, 1.3, 1.4, 1.45, 1.5)[k]
        for A, l, w in R_: o = np.abs((th - A + math.pi) % math.tau - math.pi); v = np.maximum(v, 1 - d / (size * l * grow) - o / w * (d / (size * l * grow)) ** .5 * .9)
        m = (v > 0) & (noise(XX / 2.6, YY / 2.6, seed) > (k - 2) * .24); lay_(a, c.lit, m, steps(v, 'byW', (.1, .3 + .06 * k)), 'n')
    c.lay(g, 6); c.burst('steel', x, me_y(c, y), me_y(c, y) - y, 5, 1.8, lift=1.5, shape='shard', rest=20, streak=0, life=20)
def me_y(c, y): return c.me.y
class Hung:                                          # unequal stones in a wide slow ring at the height of his shoulders, their shadows under them; one after the other breaks and another comes up
    KIND = ((1, 0), (4, .7), (3, 1.75), (2, 2.5), (0, 3.6), (4, 4.35), (3, 5.2))
    def __init__(s, c, me, r=27, up=17):
        s.c, s.me, s.r, s.up, s.gone = c, me, r, up, {}; s.pull = 1.0; c.back.append(lambda a, t: s.draw(a, t, False)); c.front.append(lambda a, t: s.draw(a, t, True))
    def at(s, i): n, A = s.KIND[i]; A += s.c.t * .022; return s.me.x + math.cos(A) * s.r * (1 + .12 * math.sin(i * 5)), s.me.y + math.sin(A) * 9, (9, 19, 30)[i % 3] + 1.6 * math.sin(s.c.t * .11 + i * 1.9)
    def draw(s, a, t, before):
        for i in sorted(range(len(s.KIND)), key=lambda i: s.at(i)[1]):
            x, y, up = s.at(i); n = s.KIND[i][0]
            if (y > s.me.y) != before: continue
            k = t - s.gone[i] if i in s.gone else None; up_ = up if k is None or k < 40 else up * min(1, (k - 40) / 26) ** .6
            if k is None or k < 9 or k > 40:
                w = (3.4, 4.2, 2.2, 3.2, 1.7)[n]; m = np.hypot((XX - x) / w, (YY - y - 1) / 1.3) < 1; a[m] = N['g']; m = np.hypot((XX - x) / (w * .6), (YY - y - 1) / .8) < 1; a[m] = N['n']; stone(a, s.c.lit, n, x, y - up_, 0 if k is None or k > 40 else min(4, 1 + k * .4))
    def broken(s, i):
        s.gone[i] = s.c.t; x, y, up = s.at(i); s.c.burst('stone', x, y, up, 9, 1.7, lift=1.2, shape='chip', rest=50, streak=0, life=50); return x, y - up
class Deed:                                          # one of him: he stands, his gimmick lives; then upright hands to the ribs, a spark, one light
    def __init__(s, c, x, y, level):
        s.c, s.level, s.drinks = c, level, 0; s.me = me = Holder(c, x, y, level); s.loose = Loose(c, me, (1, 5)[level - 1], 3 + level) if level < 3 else None; s.hung = Hung(c, me) if level == 3 else None; c.front.append(s.live)
    def heart(s): return s.me.ballat() if s.me.p.hands[0] == 'hold' else (s.me.x + 3 * s.me.f, s.me.y - 9)
    def live(s, a, t):
        holds = s.me.p.hands[0] == 'hold'; p = s.heart(); L = s.level; inrush(a, s.c.lit, *p, t, 9 + L, 14 + 6 * L, 5 + 3 * L, 2, keep=(s.me.x, s.me.y)) if s.drinks else None; every = ((26, 13, 15)[L - 1]) // (3 if holds else 1); k = (t + L * 4) % every; i = random.Random((t + L * 4) // every * 7).randrange(99)
        if s.level == 1:                             # a spark lives between his palms, at rest too
            X, Y = round(p[0]), round(p[1]); b = t // 3 % 4; print_(a, s.c.lit, {(0, 0): 'W', **({(1, 0): 'y'} if b != 2 else {}), **({(0, -1): 'W', (-1, 0): 'b'} if b == 1 else {(1, -1): 'y'} if b == 3 else {})}, X, Y)
        if k >= 4 or s.hung: return
        if True: j = i % s.loose.n; x, y, up, _ = s.loose.at(j); q = (x, y - up - 3) if s.loose.up[j] > 14 else None
        if q: thread(a, s.c.lit, (p[0] + math.copysign(5 if holds else 3, q[0] - p[0]), p[1] - 1), q, t // 2 * 5, L > 1 and k < 2)
    def act(s, wait, rest, load=16):                 # stands, holds, throws, stands
        me, c, L = s.me, s.c, s.level; yield from me.stand(wait); me.ball = 1; way = me.f; keys.say(('1: a spark between his palms', '2: the ball of two palms', '3: the stones listen')[L - 1]); keys.press('light', (1, 3, 5)[L - 1])
        def grow(i):
            n = min((1, 2, 4)[L - 1], 1 + i // 6)
            if n > me.ball or not i: keys.stage(n)
            me.ball = max(me.ball, n); me.flare = min(.6, i * .04) * (L > 1); me.gust = (.15 * L, .25 + .1 * L)
            if s.loose: s.loose.pull = min(1, .3 + i * .06)
        c.want = (0, .25, .95)[L - 1]; s.drinks = L > 1; yield from me.play(Key(CUP, 6, how='both')); yield from me.keep((9, 16, 24)[L - 1], fn=grow); s.drinks = 0; yield from me.play(Key(CUP.but(lean=-.16, sink=1), 4, how='out')); me.flare = 0; keys.let('light')
        me.smear = 'nf' if L > 1 else 'n'; me.p = PALM1 if L == 1 else PALM2; me.x += 2 * way; me.gust = (-1.2 - .3 * L, .2)
        chip(c, me, (2.4, 3.4, 5.2)[L - 1], (27, 36, 40)[L - 1], (13, 13, 12)[L - 1], lambda x, y: pop(c, x, y, (9, 14, 22)[L - 1], L)); c.burst('soul', me.x + 13 * way, me.y, 11, 5, 2, 0, 70, life=10); c.shake(L - 1) if L > 1 else None; c.want = 0; yield
        me.smear = ''
        if s.hung: s.hung.broken(min(range(7), key=lambda i: abs(s.hung.at(i)[0] - me.x - 22 * way) + abs(s.hung.at(i)[1] - me.y)))
        else:
            for i in range(s.loose.n):
                x, y, up, _ = s.loose.at(i)
                if (x - me.x) * way > 4: c.burst('turf', x, y, up, 5, 2.4, 0, 60, lift=.8, life=26, shape='leaf'); s.loose.go(i)
            s.loose.pull = .3
        yield from me.keep(3); yield from me.play(Key(me.p.but(lean=.1), 7, -2, 'both')); me.ball = 0; yield from me.settle(8); yield from me.stand(rest)
PALM1 = P['cross'].but(sink=0, near=(10, -10), far=(-3, -7), hands=('bear', 'palm'), feet=((-5, 0), (5, 0)), lean=.25); PALM2 = P['palms'].but(sink=1, lean=.3, near=(10, -11), far=(9, -11), feet=((-7, 0), (6, 0)))
def look(level):
    c = Air(seed=20 + level); d = Deed(c, 96, 84, level); c.lamp['b'] = lambda: (*d.heart(), (40, 52, 66)[level - 1]); return c.film(d.act(20, 60), n=90)
def look_all():
    c = Air(seed=27); D = [Deed(c, x, y, l) for x, y, l in ((22, 46, 1), (56, 104, 2), (112, 66, 3))]
    keys.say('he stands: it lives round him')
    for i, d in enumerate(D): c.lamp[i] = lambda d=d, i=i: (*d.heart(), 36 + 9 * i)
    return c.film(*(d.act(w, r) for d, w, r in zip(D, (3, 44, 88), (140, 100, 60))), n=160)
def inrush(a, lit, x, y, t, r0, r1, n=14, seed=0, keep=None):       # keep (x, y) he who stands there: nothing under his belt; what the ball draws in, from all sides: bent streaks, thin far out, thick and white where they go in
    for i in range(math.ceil(n)):
        k = (t * .05 + i * .618) % 1; A = i * 2.4 + 1.1 * k; A = A if not keep else math.pi * (1.14 + .66 * ((i * .618 + .4) % 1)) + .35 * k; R = r0 + (r1 - r0) * (1 - k) ** 1.1 * (.7 + .3 * hash_(i, 1, seed)); L = 5 + 13 * (1 - (R - r0) / (r1 - r0)); q = [(x + math.cos(A - e * .07) * (R + e * L / 4), y + math.sin(A - e * .07) * (R + e * L / 4) * .8) for e in range(5)]; big_ = i % 3 == 0 and n > 4
        if keep and any(Y > y + 4 for X, Y in q): continue
        trace(a, q, 'n', 2 if big_ else 1, lit); trace(a, q[:4], 'b', 2 if big_ else 1, lit); trace(a, q[:3], 'y', 2 if big_ else 1, lit); trace(a, q[:2], 'W', 2 if big_ else 1, lit)
