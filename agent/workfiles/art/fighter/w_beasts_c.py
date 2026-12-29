# w_beasts_c.py: c, Out of the Blots. every blow is a wet brush and leaves ink on the grass (the count). heavy: he stamps, it runs together under the grass and
# a beast comes up, as big as there was ink: rat, hound, a tiger's face as big as a barn. held: a pool first, it runs ahead. "The more there were, the bigger it got."
from w_beasts_touch import *
from w_beasts_a import lad
G_ = P['guard'].but(sink=0); KICK = P['front'].but(sink=-1); HEEL = P['stamp']; DOWN = P['crouch'].but(sink=1, feet=((-5, 0), (5, 0)))
def hairs_(c, me, seed=1, high=20):                  # the brush of his foot: long wet hairs from low behind him up and ahead, the grass between
    f, x, y = me.f, me.x, me.y
    def g(a, k):
        e = (.55, 1, 1, .95, .9, .85)[k]; b = (0, .1, .3, .5, .68, .82)[k]; W_ = [(o, b + .03 * i, max(b + .08, e - .05 * abs(i - 2)), w * (1 - .12 * k)) for i, (o, w) in enumerate(((-6, 1.6), (-3, 3), (0, 3.6), (3, 2.4), (6, 1.2)))]
        I = Ink().pen(x, y, 1, f); hairs(I, [(-16, 3), (4, 5), (22, 0), (33, -10), (38, -high)], W_, seed, 1.0, cut=.15); I.stamp(a, c.lit)
    c.lay(g, 6)
def kick(c, me, M, q, vx, up, seed, r=9, dry=60, pose=KICK, dx=3):      # one light: a wind of 4, a kick of 2, the foe on that frame, its ink on the grass
    keys.tap('light'); yield from me.play(Key(P['wind'].but(sink=1), 4, how='both')); me.gust = (-.9, .5); hairs_(c, me, seed); yield from me.play(Key(pose, 2, dx * me.f, 'snap', 'n'))
    q.hit(vx * me.f, 0, up, 40, 24 * me.f if up else 0, scrap=False); burst(c, q.x + 6 * me.f, q.y - 14, 12, -25 if me.f > 0 else 205, seed=seed); M.add(q.x + 5 * me.f, q.y + 5 + seed % 3, r, seed, 0 if me.f > 0 else 180, dry); c.shake(4); c.stop = 2; yield from me.keep(5); yield from me.play(Key(G_, 5, -dx * me.f, 'both'))
def stamp_(c, me):
    keys.tap('heavy'); yield from me.play(Key(HEEL, 5, how='both')); yield from me.play(Key(DOWN, 2, how='into', smear='N')); me.gust = (0, 1.2); c.shake(5); c.ringout(me.x, me.y, 44, 9); c.dust(me.x + 8, me.y, 5, 1); c.dust(me.x - 8, me.y, 5, -1)
def beast(c, fn, q, x, gy, size, span, f=1, **k): return Ani(c, fn, q, x, gy, size, f, span=span, **k)
RAT = lambda I, q, t: rat2(I, q[0], q[1]); HOUND = lambda I, q, t: hound3(I, q[0], q[1], q[2], q[3])
def runs(b, dx, speed, step, gape=0, fn=None):
    n = max(1, round(abs(dx) / speed)); b.f = 1 if dx > 0 else -1
    for i in range(n): b.q = V(b.q[0] + step, gape, 0, 0)[:len(b.q)]; b.x += dx / n; b.up = max(0, 3 * math.sin(b.q[0])) * b.size; b.carry(); fn(i) if fn else None; yield
class Dabs(Blots):                                   # the rule's blots: each by itself, flat and wet, brushed out to one side, one light in it: they are counted
    def draw(s, a, t):
        for x, y, r, z, w, t0, d, k, to in s.q:
            if k >= 1: continue
            u = min(1, (t - t0 + 1) / 4); g = random.Random(z); I = Ink(); R = r * (.5 + .5 * u); [I.brush([(x + R * .2, y + o * R, R * .3), (x + R * (1 + l * .5 * u), y + o * R * 1.25, R * .22), (x + R * (1 + l * u), y + o * R * 1.4, .9)], dry=.5, split=.3, seam=None, seed=z + i, hair=1.2) for i, (o, l) in enumerate(((-.22, .4), (.02, .8), (.24, .55)))]
            m = (np.hypot(XX - x, (YY - y) * 2.5) < R * (.86 + .28 * noise(XX / 4, YY / 2, z))) | (I.p > 0); a[m] = NUM['k']; e = m & ~np.roll(m, -1, 0) & (XX < x + R); a[e] = NUM['n']
            for i in range(-4, 1): X, Y = round(x) + i, round(y - R * .16) + (i == -4); a[Y, X] = NUM['W']
def c_rule():
    c = Air(seed=16); me = lad(c, 40, 86, 2); M = Dabs(c); R = lambda g: c.scripts.append(g); q = crab(c, 64, 86, None, .8); r = crab(c, 232, 74, lambda: (86, 86) if c.t > 11 else None, 6.2); at = {}
    ra = beast(c, RAT, (0, 0), 92, 90, .9, (-34, 24)); ho = beast(c, HOUND, (0, 0, 1, 0), 78, 92, .72, (-60, 50))
    def blow(f, vx, x, y, seed, go_=0, pose=KICK, n=3, w=3):  # a wind of 3 on the way to it, a kick of 2: the foot is on it on the flash; its ink lands ahead by itself
        keys.tap('light'); yield from me.play(Key(P['wind'].but(sink=1), w, go_, 'both')); me.gust = (-.9, .5); hairs_(c, me, seed); yield from me.play(Key(pose, 2, 3, 'snap', 'n')); f.hit(vx, 0, 0, 40, scrap=False); burst(c, f.x + 6, f.y - 12, 12, -25, seed=seed); M.add(x, y, 8, seed, 0, 200); c.shake(4); c.stop = 2; yield from me.keep(n)
    def rat_(): yield from M.pull(80, 95, 5); ra.x = 80; yield from ra.to(5, k=1); yield from runs(ra, max(6, meet(ra, (0, 0), NOSE, q)['dx']), 5, 1.1); q.hit(1.6, 0, 3.0, 60, 20, scrap=False); [later(c, i, lambda i=i: setattr(q, 'y', q.y - 4.6 + i * .3)) for i in range(11)]; burst(c, q.x + 3, 76, 7, -20); c.shake(2); later(c, 12, lambda: gone(q, 1.2, 7)); yield from ra.to(4); yield from ra.to(6, k=0)
    def hound_():
        yield from M.pull(me.x + 52, 95, 7); ho.x = me.x + 57; ho.gy = 94; yield from ho.to(7, k=1); yield from ho.to(2, (0, .9, 1, -4)); yield from ho.to(3, how='into', **meet(ho, (0, .7, 1, 14), MUZZLE, r, bend=3)); r.hit(.3, stun=999, scrap=False); r.z = 2000; fling(c, r.x, 77, 1, 4, 14); fling(c, r.x, 77, -1, 6, 9); c.shake(5); c.stop = 2; ho.holds = (r, lambda I, z: I.sub(24, -45 + z[3], 1.12, 6 + z[3] * .8).at(24, 9)); yield from ho.to(4, (0, .4, 1, 10)); yield from ho.to(6, fn=lambda i: (ho.q.__setitem__(3, 12 + 5 * math.sin(i * 2)), i % 2 == 0 and fling(c, r.x, 77, 1 if i % 4 else -1, i, 9))); yield from runs(ho, 150, 11, .85, .3); r.hidden = True; ho.holds = None; ho.k = 0
    def go():
        keys.say('a wet kick leaves one blot'); keys.stick(1); yield from me.keep(3, G_); yield from blow(q, 4.6, 82, 96, 3, 5, n=4); keys.say('heavy: one blot, a rat'); keys.stick(0); yield from stamp_(c, me); R(rat_()); yield from me.keep(4); yield from me.play(Key(G_, 6, how='both'))
        while r.x > me.x + 58: yield
        r.way = None; keys.say('three blows, three blots'); keys.stick(1)
        for i, s_ in enumerate((4, 5, 7)): yield from blow(r, (4.6, 4.6, 10.4)[i], (98, 125, 152)[i], (97, 95, 97)[i], s_, max(2, r.x - 23 - me.x), n=5 if i else 4, w=3 if i else 5)
        keys.say('heavy: three blots, a hound'); keys.stick(0); yield from stamp_(c, me); R(hound_()); yield from me.keep(6); yield from me.play(Key(G_, 8, -9, how='both')); yield from me.settle(5); yield from me.stand(90)
    return c.film(go(), n=130)
def face(I, up, shut, s=.84):                        # the great face: how far it is out of the pool (0 to 1), how far its mouth is shut. origin where the pool lies
    x, gy = I.x, I.y; y = gy + 46 * s - up * 88 * s; tiger_front(I.pen(x, y, s)); d = round(shut * 23 * s)
    if d: r0 = round(y + 17 * s); q = I.p.copy(); n = H - r0 - d; m = np.zeros((H, W), bool); m[r0:H - d] = (np.abs(XX - x) < 46 * s)[r0:H - d]; q2 = np.zeros_like(q); q2[:H - d] = q[d:]; low = m & (YY > y + 17 * s + (1 - shut) * 20 * s); I.p[low] = q2[low]
    if shut >= .99: I.pen(x, y, s); I.fill([(-29, 9), (0, 12), (29, 9), (26, 22), (0, 25), (-26, 22)], 'k', None); I.brush([(-25, 13, 1), (-12, 16, 2), (0, 14, 2), (12, 16, 2), (25, 13, 1)], 'W', 1, 0, None); [I.fill([(f * 10, 15, C_), (f * 15, 15, C_), (f * 12, 25, C_)], 'W', None) for f in (-1, 1)]      # its lips are shut, two fangs stay out
    I.p[YY > gy + 3 * np.sin(XX / 5)] = 0; return y
def c_fight():
    c = Air(seed=41); me = lad(c, 66, 88, 3); M = Blots(c); T = {}; at = lambda k: k in T; R = lambda g: c.scripts.append(g); c.back.append(lambda a, t: alive_(a, me, t, c.lit) if me.calm else None)
    A = crab(c, 96, 88); Bb = crab(c, 4, 88, lambda: (36, 88), 1.5); C = crab(c, 226, 66, lambda: (150, 70), 1.0); G = big(c, 224, 90, lambda: (me.x + 18, 90) if at('G') else None, 2.2); D = crab(c, -14, 88, lambda: (30, 88) if at('D') else None, 2.0); E = crab(c, 226, 60, lambda: (187, 70) if at('E') else None, 2.6)
    ra = beast(c, RAT, (0, 0), 92, 92, .95, (-34, 24)); ho = beast(c, HOUND, (0, 0, 1, 0), 60, 94, .8, (-60, 50), seal_=(-8, -28)); pool = dict(x=0, r=0, k=0); big_ = dict(up=0, shut=0, x=150, lean=0); line = []
    def under(a, t):
        if line: I = Ink(); I.brush([(x, y, 4 + (i % 3)) for i, (x, y) in enumerate(line)], dry=.75, split=.4, seam=None, seed=4, hair=1.3) if len(line) > 1 else None; k = (t - T.get('dry', 9999)) / 45; base = a.copy(); I.stamp(a); k >= 0 and crackle(a, base, min(1, k))
        if pool['r'] > 1:
            x, r = pool['x'], pool['r']; puddle(a, x, 97, r, 11, t)
    def rises(a, t):
        if big_['up'] > 0: I = Ink().pen(big_['x'], 100); y = face(I, big_['up'], big_['shut']); I.rim(); I.stamp(a, c.lit); big_['up'] > .9 and seal(a, big_['x'] + 1, y - 21, 1, c.lit); big_['y'] = y
    c.back.append(under); c.front.append(rises)
    def rat_(): yield from M.pull(84, 93, 7); ra.x = 84; yield from ra.to(6, k=1); yield from runs(ra, meet(ra, (0, 0), NOSE, C)['dx'], 6.5, 1.1, fn=lambda i: setattr(ra, 'gy', 92 - min(20, i * 2.2))); C.hit(.5, stun=60, scrap=False); C.lean = .2; burst(c, C.x + 3, 58, 8, -20); c.shake(2); yield from ra.to(10, fn=lambda i: (setattr(C, 'lean', .2 * math.sin(i)), ra.q.__setitem__(0, i * .5))); C.lean = 0; C.hit(2.4, 0, 2.6, 60, 20, scrap=False); later(c, 10, lambda: gone(C)); yield from ra.to(8, k=0)
    def tiger_():
        x0 = me.x + 12; yield from M.pull(x0, 97, 14); pool['x'] = x0
        for i in range(12): pool['r'] = 24 * EASE['out']((i + 1) / 12); yield
        T['pool'] = 1; X = max(138, G.x)
        for i in range(20): u = EASE['both']((i + 1) / 20); pool['x'] = x0 + (X - x0) * u; pool['r'] = 24 + 28 * u; G.held_ = u > .1; G.lean = .1 * math.sin(i) * u; G.x += (X - G.x) * .15 * (u > .1); i % 6 == 0 and c.dust(pool['x'] + 20, 98, 4, 1); yield
        T['under'] = 1; big_['x'] = X; G.held_ = True
        for i in range(14): big_['up'] = .30 * EASE['out']((i + 1) / 14); G.lift = 6 * u; G.lean = .1 * math.sin(i); G.stunned = 9; G.z = 2000; yield
        while not at('let'): yield
        G.hit(0, stun=999, scrap=False); G.grip = True; c.shake(10); c.turf(X - 40, 99, 9, 3); c.turf(X + 34, 99, 9, 3); l0 = G.lift
        for i in range(8): big_['up'] = .30 + .70 * EASE['out']((i + 1) / 8); y = 100 + 46 * .84 - big_['up'] * 88 * .84; G.lift += (max(0, 90 - (y + 36)) - G.lift) * .6; G.lean = .15; yield
        yield; yield
        for i in range(3): big_['shut'] = (i + 1) / 3; yield
        G.hidden = True; storm(c, X, 92, 62); c.stop = 4; c.shake(12); c.ringout(X, 98, 64, 10); burst(c, X - 12, 74, 20, 200, 60, 12, 6); burst(c, X + 12, 74, 20, -20, 60, 6, 6); c.burst('steel', X, 91, 20, 8, 2.2, lift=2.4, shape='shard', rest=40, streak=0, life=40); T['ate'] = 1
        for i in range(8): big_['x'] = X + 2.4 * math.sin(i * 1.4); yield
        big_['x'] = X
        for i in range(18): big_['up'] = 1 - EASE['into']((i + 1) / 18); pool['r'] = 52 - 14 * (i + 1) / 18; yield
        c.back.append(lambda a, t: horn(a, X - 6, 98, 8))
        for i in range(22): pool['r'] = 38 * (1 - (i + 1) / 22); yield
    def hound_():                                    # what is left of the ink: a hound, it brings him the last one
        B4 = [q for q in M.q if not q[7]]; yield from M.pull(me.x + 44, 95, 9, B4); ho.x = me.x + 63; ho.gy = 95
        yield from ho.to(8, k=1, fn=lambda i: setattr(ho, 'gy', 95 - 2.4 * (i + 1))); yield from ho.to(4, how='into', **meet(ho, (0, .7, 1, 12), MUZZLE, E, bend=3)); E.hit(.3, stun=999, scrap=False); E.z = 2000; fling(c, E.x, E.y - 9, 1, 4, 14); fling(c, E.x, E.y - 9, -1, 6, 9); c.shake(4); c.stop = 2; ho.holds = (E, lambda I, z: I.sub(24, -45 + z[3], 1.12, 6 + z[3] * .8).at(24, 9)); yield from ho.to(7, (0, .4, 1, 9))
        for i in range(8): ho.q[3] = 10 + 5 * math.sin(i * 2); i % 3 == 0 and fling(c, E.x, E.y - 9, 1 if i % 2 else -1, i, 9); ho.carry(); yield
        yield from runs(ho, 190, 10, .85, .3); E.hidden = True; ho.holds = None; ho.k = 0
    def melted(P_, k): I = Ink(); I.p = P_; return I.run(k * 1.5, 3, 40).p
    def go():
        keys.say('a wet kick leaves ink'); keys.stick(1); yield from kick(c, me, M, A, 2.6, 3.4, 3); later(c, 4, lambda: gone(A))
        me.dir = 'left'; keys.stick(-1)
        while Bb.x < 32: yield
        yield from kick(c, me, M, Bb, 2.2, 3.4, 4, dry=20, dx=6); later(c, 3, lambda: gone(Bb)); me.dir = 'right'
        keys.say('heavy: little ink, a rat'); keys.stick(0); yield from stamp_(c, me); R(rat_()); yield from me.keep(6); yield from me.play(Key(G_, 7, how='both')); T['G'] = 1
        keys.say('light held: a wet foot, a line'); keys.stick(1); keys.press('light', 1); line.append((me.x + 4, 93)); yield from me.play(Key(P['low'].but(feet=((-5, 0), (9, 0))), 5, how='both')); keys.stage(1); y0 = me.y
        for i in range(20): me.x += 1.9; i % 3 == 0 and line.append((me.x + 9, 93 + 1.6 * math.sin(i * .7))); me.air = (.4, 0); i % 5 == 0 and burst(c, me.x + 12, 92, 5, -30, 40, i, 3); yield
        keys.let('light'); T['dry'] = c.t + 60; G.speed = .7; keys.say('it slows him down'); yield from me.play(Key(P['dash'].but(lean=-.4), 7, -14, 'out')); yield from me.play(Key(G_, 5, how='both')); keys.stick(0)
        G.speed = 2.2      # it wades: ink flies off its feet at every step, it leans into it
        while G.x - me.x > 24: G.lean = -.12 * math.sin(c.t * .5); c.t % 5 == 0 and burst(c, G.x - 6, 92, 8, 200 if c.t % 2 else 250, 45, c.t, 4); yield
        G.held_ = True; G.lean = -.25; yield from me.keep(5); G.lean = .35; G.x -= 6; me.flash = 3; c.stop = 3; c.shake(9); keys.say('he is hit, and the ink dries'); me.gust = (-1.8, .6); [q.__setitem__(6, -30) for q in M.q]; T['dry'] = c.t; yield from me.play(Key(P['hurt'], 3, -8, 'snap')); G.lean = 0; yield from me.play(Key(P['hurt'].but(sink=2), 7, -5, 'out')); yield from me.play(Key(G_, 5, how='both')); T['D'] = 1
        keys.say('more blows, more ink'); keys.stick(1); yield from me.play(Key(P['dash'], 4, max(0, G.x - 33 - me.x), 'both')); G.held_ = False; G.way = None
        for s_ in (5,): yield from kick(c, me, M, G, 7, 0, s_, 10, 160, dx=9)
        me.dir = 'left'; keys.stick(-1)
        while D.x < me.x - 34 and D.x < 26: yield
        yield from kick(c, me, M, D, 2.4, 3.4, 7, 9, 160, dx=min(8, max(3, me.x - D.x - 26))); later(c, 3, lambda: gone(D)); me.dir = 'right'; keys.stick(1); yield from me.play(Key(P['dash'], 5, max(0, G.x - 33 - me.x), 'both')); yield from kick(c, me, M, G, 7, 0, 8, 12, 160, P['high'].but(sink=-1), 3); T['E'] = 1; keys.stick(0); keys.say('heavy: three blots, a hound'); yield from stamp_(c, me); R(hound_()); yield from me.play(Key(G_, 6, -15, how='both')); keys.say('and more blows'); keys.stick(1)
        for s_ in (11,): yield from me.play(Key(P['dash'], 4, max(0, G.x - 33 - me.x), 'both')); yield from kick(c, me, M, G, 5, 0, s_, 13, 160, dx=4)
        keys.stick(0)
        keys.say('heavy held: it runs together'); keys.press('heavy', 3); yield from me.play(Key(HEEL, 6, how='both')); yield from me.play(Key(DOWN, 2, how='into', smear='N')); c.shake(6); c.ringout(me.x, 88, 50, 9); me.flare = .4; R(tiger_()); yield from me.play(Key(P['raise_'], 9, -16, 'both'))
        while not at('pool'): yield
        keys.stage(1); keys.stick(1); keys.say('a pool, it goes where he points'); yield from me.play(Key(P['palms'].but(sink=1, lean=.2, hands='point'), 8, -18, 'both'))
        while not at('under'): me.gust = (.1, .5); yield
        keys.stage(2); me.flare = .8; yield from me.keep(9, tremble=1); keys.stage(3); yield from me.keep(4, tremble=1); keys.let('heavy'); keys.say('up: a tiger as big as a barn'); T['let'] = 1; me.gust = (-1.2, 1.6); me.flare = 1; yield from me.play(Key(P['raise_'].but(hands='claw'), 3, -3, 'snap')); yield from me.keep(9); yield from me.play(Key(P['clap'], 3, how='into')); me.gust = (-1.6, .8); yield from me.play(Key(P['low'].but(lean=.4), 3, -5, 'snap')); yield from me.keep(8); me.flare = .3
        yield from me.play(Key(G_, 9, how='both')); keys.stick(0); me.flare = 0; keys.say('the more, the bigger it got'); yield from me.settle(6); yield from me.stand(200)
    return c.film(go(), n=380)
