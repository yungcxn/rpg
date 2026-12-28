# w_pair_look.py: how the three wear Fire and Frost (w_pair.py), on one field. the grass by his fire hand singes, by his cold hand it whitens, as long as
# he stands. pyre(), ice(): a fire, a clump of needles that is born, stands and goes; Ground: what stays | Bits: embers and splinters | One: a man and his deed
from w_pair import *
OPEN = Pose(view='down', sink=0, near=(-13, -14), far=(14, -12), hands='palm', feet=((-3, 0), (4, 0)))
PULL = Pose(view='down', sink=2, near=(-9, -9), far=(9, -8), hands='palm', feet=((-5, 0), (6, 0))); PART = Pose(view='down', sink=0, near=(-13, -11), far=(14, -11), hands='palm', feet=((-6, 0), (7, 0)))
HOT1 = P['cross'].but(sink=0, near=(12, -11), far=(-3, -7), hands='palm', feet=((-6, 0), (5, 0))); COLD1 = P['jab'].but(sink=1, near=(-4, -8), far=(11, -8), hands='palm'); BOTH2 = P['palms'].but(sink=1, lean=.3, near=(10, -13), far=(10, -6), hands='palm', feet=((-7, 0), (6, 0)))
def env(k, life, up=4):                              # 0 to 1 and a little over, stands, then sinks slowly
    return 0 if k < 0 or k >= life else 1.15 * ((k + 1) / up) ** .7 if k < up else 1.15 - .15 * min(1, (k - up) / 4) if k < life * .5 else max(0, 1 - ((k - life * .5) / (life * .5)) ** 1.4)
class Bits:                                          # what flies off it: embers climb, splinters fall and lie a while
    def __init__(s, c): s.c, s.b = c, []; c.front.append(s.draw)
    def add(s, hot, x, y, vx, vy, life, size, gy): s.b.append([hot, x, y, vx, vy, life, size, gy, 0])
    def spray(s, hot, x, y, n, power, gy, way=0, seed=1):
        r = random.Random(seed)
        for i in range(n): g = math.radians(r.uniform(20, 160) + way); v = power * r.uniform(.5, 1.1); s.add(hot, x + r.uniform(-4, 4), y, math.cos(g) * v, -math.sin(g) * v, r.randint(14, 30), r.choice((0, 0, 1, 1, 2)) if i % 3 == 0 else r.randint(0, 1), gy + r.uniform(-3, 4))
    def draw(s, a, t):
        for q in s.b:
            q[8] += 1; q[1] += q[3]; q[2] += q[4]; q[3] *= .93; q[4] = q[4] * .93 - .045 if q[0] else q[4] + .16
            if not q[0] and q[2] > q[7]: q[2], q[3], q[4] = q[7], 0, 0
        s.b = [q for q in s.b if q[8] < q[5]]
        for w, g in ((True, embers), (False, flakes)): g(a, s.c, [(q[1], q[2], q[6] if q[8] < q[5] * .6 else 0) for q in s.b if q[0] == w])
def pyre(c, x, y, h, life, wait=0, seed=1, lean=0, bits=None):
    def g(a, k):
        e = env(k - wait, life)
        if e > .06: flames(a, c, [(X, Y, H_ * e, w * (.5 + .5 * e), l * e, p) for X, Y, H_, w, l, p in fire(x, y, h, 3 + (h > 24) + (h > 40), lean, seed)], c.t, .2)
        if bits and k >= wait and e > .5 and (k + seed) % 5 == 0: bits.add(True, x + (seed * 7 + k) % 9 - 4, y - h * .7 * e, lean * .03, -.7, 20, k // 5 % 2, 0)
    c.lay(g, wait + life, back=True)
def ice(c, x, y, l, life, wait=0, seed=1, lean=90, bits=None):
    N = clump(x, y, l, 5 + round(l / 9), 1.7 + l * .035, seed, 78, lean, 5 + l * .16)
    def g(a, k):
        e = env(k - wait, life)
        if e > .1: needles(a, c, [(X, Y, L * e, d, w * (.4 + .6 * min(1, e)), b if e > .8 else 0) for X, Y, L, d, w, b in N])
        if bits and k - wait == round(life * .55): bits.spray(False, x, y - l * .5, 4, 1.0, y + 3, 0, seed)
    c.lay(g, wait + life, back=True)
class Ground:                                        # a place that is burnt or white: it runs out in n frames and stays, a little less
    def __init__(s, c, hot, x, y, rx, ry, n=8, wait=0, seed=1, rest=.7): s.c, s.hot, s.q, s.n, s.wait, s.rest = c, hot, area(x, y, rx, ry, seed, 29, .4), n, wait, rest; c.back.insert(0, s.draw); s.t0 = c.t
    def draw(s, a, t):
        k = (t - s.t0 - s.wait + 1) / s.n
        if k <= 0: return
        F = s.q - .95 * (1 - min(1, k)) ** 1.6; F = F * (1 if k < 4 else max(s.rest, 1 - (k - 4) * .06)); singe(a, s.c, F, (2, 5)) if s.hot else rime(a, s.c, F, (3, 8))
class One:
    def __init__(s, c, x, y, level, bits):
        s.c, s.level, s.bits = c, level, bits; s.me = Lad(c, x, y, level, Hands(level)); s.me.p = s.me.rest = Pose(view='down'); s.fire = s.cold = 0.0; s.q = [area(x + e * (17 + 2 * level), y + 1, 8 + 3 * level, 3.5 + level, level + (e > 0), 9 + 2 * level, .4) for e in (-1, 1)]; c.back.append(s.ground); c.front.append(s.held)
    def ground(s, a, t):                             # at rest: grass that singes on one side of him, whitens on the other; it breathes
        L, me, c = s.level, s.me, s.c; b = .5 + .5 * math.sin(t * .11 + L); singe(a, c, s.q[0] - .3 + .15 * b, (2, 4)); rime(a, c, s.q[1] - .1 - .22 * b, (2, 4 + L)); x, y = me_home(s)
        T = [(x - 17 - 2 * L + dx, y + dy, hh * (.35 + .65 * max(0, math.sin(t * .13 + p)) ** .7), 1.6 + hh * .1, -1, p) for dx, dy, hh, p in ((0, 1, 7 + 2 * L, 0), (-7, 0, 5 + 2 * L, 2.2), (6, 4, 4 + 2 * L, 4))[:L]]; flames(a, c, [q for q in T if q[2] > 2.2], t, .2)
        if L > 1: needles(a, c, clump(x + 21 + 2 * L, y + 1, (5 + 2 * L) * (.7 + .3 * b), 4, 1.6, L, 80, 86, 4))
        if t % (17 - 4 * L) == L: s.bits.add(True, x - 18 - 2 * L + t % 7 - 3, y - 6, .05, -.45, 16 + 3 * L, t // 3 % 2, 0)
    def held(s, a, t):
        me, c, L = s.me, s.c, s.level; f = me.f
        if s.fire > .05:
            x, y = me.hand(0); e = s.fire
            if L == 2: ribbon(a, c, [(x - 1, y - 1, 1.2), (x - 8 * e, y - 6 * e, 3 * e), (x - 13 * e, y - 17 * e, 4.6 * e), (x - 5 * e, y - 27 * e, 4.6 * e), (x + (3 + 2 * math.sin(t * .4)) * e, y - 38 * e, 1)], t, 'fire', 1, 3)
            else: h = (25, 0, 40)[L - 1] * e; flames(a, c, [(x - 1, y - 1, h, h * .17, -h * .2, 1), (x - 4, y - 1, h * .5, h * .1, -h * .22, 3), (x + 2, y - 1, h * .36, h * .08, h * .02, 5)], t, .2)
        if s.cold > .05:
            x, y = me.hand(1); fall(a, c, x + 1, y, me.y + 3, t, 1, round((9, 12, 16)[L - 1] * s.cold), 13)
            if L == 3: needles(a, c, [(x + 1 + dx, y - 1, l * s.cold, d, 1.9) for dx, l, d in ((0, 24, 78), (2, 17, 52), (-1, 13, 104))])
def me_home(s): return s.home if hasattr(s, 'home') else setattr(s, 'home', (s.me.x, s.me.y)) or s.home
def grow(s, n, fire=1.0, cold=1.0):                  # his palms come alive over n frames
    def fn(i): k = min(1, (i + 1) / n); s.fire, s.cold = max(s.fire, fire * k ** .8), max(s.cold, cold * k ** .8); s.me.gust = (.12, .15 + .2 * k); s.me.flare = .16 * s.level * k
    return fn
def split(s, foe, n, bits):                          # who had both comes apart, a white crack first, and goes to ash and to snow
    foe.was = 'both'; foe.stunned = 999; foe.flash = 2; bits.spray(True, foe.x - 6, foe.y - 12, 5 + 2 * s.level, 1.6 + .3 * s.level, foe.y, 40, 3); bits.spray(False, foe.x + 6, foe.y - 12, 5 + 2 * s.level, 1.6 + .3 * s.level, foe.y, -40, 4)
    def g(a, k):
        foe.gap = min(7 if foe.big else 5, k * .8); foe.dust = max(0, (k - 26) / 20)
        if foe.dust >= 1: foe.hidden = True
    s.c.lay(g, 50)
def one_(s, foe):                                    # 1: a hand and then the other, each small and honest
    c, me, bits = s.c, s.me, s.bits; yield from me.stand(3); keys.say('1: one palm burns, one is cold'); yield from me.play(Key(OPEN, 5)); yield from me.keep(6, fn=grow(s, 6)); keys.tap('light')
    yield from me.play(Key(HOT1.but(near=(-6, -13), lean=-.1), 4, how='both')); s.fire = 0; me.smear = 'n'; me.p = HOT1; me.x += 2; me.gust = (-1.2, .2); x0, y0 = me.hand(0); x1 = foe.x - 9
    def fly(a, k): u = min(1, (k + 1) / 4); comet(a, c, lerp(x0 + 12, x1, u), y0 + 1, 2, 6.5, 10 + 18 * u, c.t, 2)
    c.lay(fly, 4); yield; me.smear = ''; yield from me.keep(3)
    foe.hit(1.4, stun=99, scrap=False); foe.was = 'hot'; foe.stunned = 999; Ground(c, True, foe.x - 6, foe.y + 1, 17, 6, 6, 0, 4); pyre(c, foe.x - 9, foe.y + 1, 25, 34, 0, 3, -3, bits); bits.spray(True, foe.x - 5, foe.y - 8, 7, 1.7, foe.y); c.shake(2); yield from me.keep(4)
    keys.tap('light'); yield from me.play(Key(COLD1.but(far=(2, -8), lean=-.05), 3, how='both')); s.cold = 0; me.smear = 'f'; me.p = COLD1; me.x += 2; me.gust = (-1, .1); x, y = me.x + 15, me.y + 3; path = [(x, y, 2), (x + 10, y + 3, 4), (foe.x - 4, y + 4, 5), (foe.x + 12, y + 1, 4)]; end = [0]
    def run(a, k): low(a, c, path, c.t, (4, 12), 4, 11, 30, min(1, (k + 1) / 5)) if k < 26 else low(a, c, path, c.t, (4, 12 - 9 * min(1, (k - 26) / 10)), 4, 11, 30, 1)
    c.lay(run, 38, back=True); yield; me.smear = ''; yield from me.keep(3)
    split(s, foe, 0, bits); ice(c, foe.x + 14, foe.y + 1, 25, 36, 0, 5, 74, bits); Ground(c, False, foe.x + 10, foe.y + 2, 24, 8, 6, 0, 6); c.shake(3); yield from me.keep(9); yield from me.settle(8); yield from me.stand(200)
def two_(s, foe):                                    # 2: both wraps at once, over and under, to one place
    c, me, bits = s.c, s.me, s.bits; yield from me.stand(37); keys.say('2: over and under, both at once'); keys.press('light', 2); yield from me.play(Key(OPEN, 5)); keys.stage(1); yield from me.keep(9, fn=grow(s, 9)); keys.stage(2); c.want = .25; yield from me.play(Key(PULL, 4, how='both')); keys.let('light')
    s.fire = s.cold = 0; me.smear = 'nf'; me.p = BOTH2; me.x += 3; me.gust = (-1.6, .3); x0, y0 = me.hand(0); way = smooth([(x0 + 6, y0 - 1, 1), (x0 + 20, y0 - 20, 1), (x0 + 42, y0 - 27, 1), (foe.x - 6, foe.y - 20, 1), (foe.x - 8, foe.y - 2, 1)]); n = len(way)
    def over(a, k): hi = min(1, (k + 1) / 5); lo = max(0, (k - 2) / 6); I = [int(lerp(lo, hi, i / 5) * (n - 1)) for i in range(6)]; ribbon(a, c, [(way[i, 0], way[i, 1], w) for i, w in zip(I, (1, 4, 6.5, 8, 7, 2))], c.t, 'fire', 1, 3) if hi - lo > .15 else None
    x, y = me.x + 15, me.y + 4; path = [(x, y, 2), (x + 14, y + 4, 6), (x + 32, y + 4, 7), (foe.x + 4, y + 2, 7), (foe.x + 18, y - 2, 5)]
    def under_(a, k): low(a, c, path, c.t, (5, 22 if k < 26 else 22 - 16 * min(1, (k - 26) / 14)), 5, 14, 30, min(1, (k + 1) / 5))
    c.lay(over, 8); c.lay(under_, 44, back=True); c.shake(3); yield; me.smear = ''; yield from me.keep(4)
    foe.hit(1.2, stun=99, scrap=False); split(s, foe, 0, bits); Ground(c, True, foe.x - 12, foe.y + 1, 26, 8, 6, 0, 4); Ground(c, False, foe.x + 12, foe.y + 2, 28, 9, 6, 1, 6); [pyre(c, foe.x + dx, foe.y + dy, h, 40 - w, w, i + 3, -5, bits) for i, (dx, dy, h, w) in enumerate(((-13, 1, 44, 0), (-25, 3, 22, 3)))]; [ice(c, foe.x + dx, foe.y + dy, l, 42 - w, w, i + 5, 90 - dx, bits) for i, (dx, dy, l, w) in enumerate(((14, 0, 38, 0), (22, 4, 18, 3)))]
    c.shake(5); c.want = 0; yield from me.keep(12); yield from me.settle(8); yield from me.stand(200)
def three_(s, foes):                                 # 3: he parts his hands, and the field itself takes sides
    c, me, bits = s.c, s.me, s.bits; yield from me.stand(76); foes[0].way, foes[1].way = (117, 84), (185, 90); foes[0].speed, foes[1].speed = 2.1, 1.5; keys.say('3: held, the field takes sides'); keys.press('light', 3); yield from me.play(Key(OPEN, 5)); c.want = .75; g = grow(s, 18)
    yield from me.keep(18, fn=lambda i: (g(i), keys.stage(1 + i // 7) if i % 7 == 0 else None)); yield from me.play(Key(PULL, 5, how='both')); keys.let('light'); s.fire = s.cold = .4; me.smear = 'nf'; me.p = PART; me.gust = (0, 1.2); me.flare = 1; c.white(1, 3); c.shake(8); x, y = me.x, me.y
    Ground(c, True, x - 39, y + 3, 32, 15, 7, 0, 3, .8); Ground(c, False, x + 38, y + 3, 32, 16, 7, 0, 4, .8)
    for i, (dx, dy, h, w) in enumerate(((-33, -5, 22, 0), (-34, -3, 66, 1), (-46, -6, 48, 3), (-29, 11, 17, 2), (-55, 8, 26, 4), (-42, 14, 13, 5))): pyre(c, x + dx, y + dy, h, 41 - w, w, i + 2, 5, bits)
    for i, (dx, dy, l, w) in enumerate(((32, -5, 26, 0), (35, -3, 64, 1), (46, -6, 42, 3), (21, 14, 11, 2), (50, 14, 15, 4))): ice(c, x + dx, y + dy, l, 43 - w, w, i + 3, 92 - dx * .25, bits)
    yield; me.smear = ''; yield
    for f, k in zip(foes, ('hot', 'cold')): f.hit(-1.0 if k == 'hot' else .5, stun=99, scrap=False); f.was = k; f.stunned = 999; bits.spray(k == 'hot', f.x, f.y - 8, 9, 2.0, f.y, 0, 5)
    s.fire = s.cold = 0; c.want = .5; yield from me.keep(22, tremble=0, fn=lambda i: setattr(me, 'gust', (.3 * math.sin(i * .9), .7 - i * .03))); c.want = 0; me.flare = .3; yield from me.settle(9); me.flare = 0; yield from me.stand(200)
def look():
    c = Air(seed=27); bits = Bits(c); A, B, C = (One(c, x, y, l, bits) for x, y, l in ((31, 42, 1), (31, 98, 2), (154, 78, 3))); F = [Two(c, 80, 42), Two(c, 84, 96, True), Two(c, 152, 136, way='right'), Two(c, 224, 96)]; keys.say('fire on one side, frost on one'); c.lamp['3'] = lambda: (154, 60, 62)
    for q in F: q.z = 1100
    return c.film(one_(A, F[0]), two_(B, F[1]), three_(C, F[2:]), n=168)
