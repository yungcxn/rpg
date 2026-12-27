# bolt.py: Three Steps. every kick is a bolt to the next foe; where he lands a print keeps burning blue, a thread runs from print to print.
# back on his first print the figure is closed: all the ground inside goes up. heavy held: he stamps, and it runs home by itself
from blaze import *
class Bolt(Lad):
    def __init__(s, c, x, y, level=3): super().__init__(c, x, y, level); s.prints = []; s.fire = c.mass(Mass(tear=.45, grain=3, seed=3, drag=.9), ('n', 'b', 'y', 'W', 'W'), back=True); c.back.append(s.show); s.power = 0; s.tail = c.mass(Mass(tear=.5, grain=4, seed=6, drag=.88), 'ki', cuts=(.12, .34, .6, .9, 1.2))
    def print_(s): s.prints.append((s.x, s.y + 1)); i = len(s.prints); s.c.lamp[f'p{i}'] = lambda q=(s.x, s.y): (*q, 30 + 20 * s.power) if s.prints else (0, 0, 1); s.c.mark(s.x, s.y + 1, 7, 'bny'); s.c.want = min(.75, .22 * i)
    def show(s, a, t):
        for x, y in s.prints:
            if t % 2 == 0: s.fire.add(x + random.uniform(-3, 3), y - 1, random.uniform(2.2, 3.4) + 2 * s.power, 0, -.45 - .5 * s.power, 12, 0, .04)
        for (p, q) in zip(s.prints, s.prints[1:]):       # the thread: it crawls, now and then it leaps up
            L = jag(*p, *q, .22 + .3 * s.power, t // 3 + int(p[0]), 7); trace(a, L, 'b', 2, None); trace(a, L, 'W' if t % 4 else 'y', 1, s.c.lit)
            for k in range(1 + int(3 * s.power)): j = random.randrange(len(L)); trace(a, jag(*L[j], L[j][0] + random.uniform(-7, 7), L[j][1] - random.uniform(4, 11), .5, t + j, 3), 'W', 1, s.c.lit)
KICK = P['fly'].but(lean=-.45, feet=((13, -8), (-3, -5))); HEELDOWN = P['axe']; ROUND = P['back'].but(lean=-.55)
def leap(c, me, x1, y1, q=None, pose=KICK, key='light', wind=4, hold=6):  # gone, a bolt where he went, there with his foot in it
    keys.tap(key) if key else None; me.dir = 'right' if x1 > me.x else 'left'; yield from me.play(Key(P['crouch'].but(sink=4), wind)); x0, y0 = me.x, me.y - 8; s_ = random.randrange(999); me.hidden = True; me.solid = False; c.ringout(me.x, me.y, 26, 6); Q = jag(x0, y0, x1, y1 - 9, .42, s_, 9); B = [jag(*Q[i], Q[i][0] + random.uniform(-24, 24), Q[i][1] + random.uniform(-22, 14), .55, s_ + i, 5) for i in range(1, len(Q) - 1, 2)]
    c.lay(lambda a, k: (bolt(a, c.lit, Q, k / 11, 'W', 'y', 'p', 5), [bolt(a, c.lit, b, .5 + k / 14, 'W', 'y', 'b', 2) for b in B if k < 6]), 11); c.lamp[f'l{c.t}'] = lambda t0=c.t: ((x0 + x1) / 2, (y0 + y1) / 2, 120) if c.t - t0 < 8 else (0, 0, 1); yield; me.x, me.y = x1, y1; me.lastx = x1; me.lasty = y1; me.trail.clear(); yield
    me.hidden = False; me.calm = False; me.p = pose; me.lift = 6; fx, fy = me.foot(0 if pose is not ROUND else 1); c.shake(4); c.white(1, 2)
    if q is not None and not q.hidden: star(c, fx, me.y, me.y - fy, 1.3, 0 if me.f > 0 else 180, 'Wyb'); q.hit(4.2 * me.f, up=1.8, spin=14 * me.f, stun=70, size=1.3); c.stop = 3; [c.lay(lambda a, k, u=u: bolt(a, c.lit, jag(q.x, q.y - 8 - q.lift, q.x + math.cos(u) * 17, q.y - 8 - q.lift + math.sin(u) * 13, .6, k // 2 + int(u * 9), 3), .5, 'W', 'y', 'b', 2), 7) for u in (random.uniform(0, 6), random.uniform(0, 6))]
    yield from me.keep(hold); yield from me.play(Key(P['guard'].but(sink=2), 3, lift=0)); me.print_(); c.shake(2); me.solid = True
def close(c, me):                                    # the figure is whole: its ground lights up from the rim, stands a moment, goes up as bolts
    q = me.prints[:]; cx = sum(p[0] for p in q) / len(q); cy = sum(p[1] for p in q) / len(q); inside = np.zeros((H, W), bool); j = len(q) - 1
    for i in range(len(q)):
        (xi, yi), (xj, yj) = q[i], q[j]; inside ^= ((yi > YY) != (yj > YY)) & (XX < (xj - xi) * (YY - yi) / ((yj - yi) or 1e-6) + xi); j = i
    far = np.where(inside, np.min([np.abs((YY - y0) * (x1 - x0) - (XX - x0) * (y1 - y0)) / (math.dist((x0, y0), (x1, y1)) or 1) for (x0, y0), (x1, y1) in zip(q, q[1:] + q[:1])], 0), 0); deep = far.max() or 1; victims = [f for f in alive(c) if inside[int(min(H - 1, max(0, f.y))), int(min(W - 1, max(0, f.x)))]]; c.lamp['fig'] = lambda t0=c.t: (cx, cy, 150) if c.t - t0 < 44 else (0, 0, 1)
    def ground(a, k):
        if k < 34: m = inside & (far < deep * min(1, (k + 1) / 9) + 1); n_ = noise(XX / 7 + k * .2, YY / 3.4 - k * .1, 7); z = 1 if k < 24 else (34 - k) / 10; a[m & (n_ < z)] = NUM['b']; a[m & (n_ < .62 * z)] = NUM['y']; a[m & (n_ < (.3 if k < 9 else .46) * z)] = NUM['W']; c.lit |= m
    c.lay(ground, 34, back=True); dust_ = c.mass(Mass(tear=.25, grain=8, seed=77, drag=.95, least=4), 'steam', vol=True, back=True); ys, xs = np.nonzero(inside); pick_ = random.Random(3)
    for k in range(46):
        if k < 9: me.power = k / 9
        if k == 9: c.white(4, 7); c.want = 1.2; [black(c, f) for f in victims]
        if 9 <= k < 28:
            c.shake(4)
            for _ in range(2 if k < 22 else 1):              # a bolt out of the ground, up and out of the view
                i = pick_.randrange(len(xs)); x, y = float(xs[i]), float(ys[i]); S = jag(x, y, x + pick_.uniform(-14, 14), -6, .5, pick_.randrange(9999), 9); w = pick_.choice((3, 5, 5, 7)); T = [jag(*S[z], S[z][0] + pick_.uniform(-24, 24), S[z][1] - pick_.uniform(4, 20), .5, z + i, 4) for z in range(1, len(S) - 1, 2)]
                c.lay(lambda a, n, S=S, w=w, T=T: (bolt(a, c.lit, S, n / 9, 'W', 'y', 'p', w), [bolt(a, c.lit, u, n / 7 + .25, 'W', 'y', 'b', 2) for u in T]), 9); c.turf(x, y, 1, 3); dust_.add(x, y - 2, pick_.uniform(6, 11), 0, -pick_.uniform(.2, .9), pick_.randint(22, 40), 0, .02)
                [c.rise_('soul' if pick_.random() < .5 else 'steel', x, y, 2, 1, 5, 1.8, 22) for _ in range(2)]
            for f in victims: f.lift += .9
        if k == 24: [f.wreck(3.4, 11, 1 if f.x > cx else -1) for f in victims]; me.prints = []; me.power = 0; c.shake(8); c.want = 0
        yield
    for i in range(0, len(xs), 47): c.mark(float(xs[i]), float(ys[i]), 4, 'nbg') if i % 2 else None
def fight():
    c = Air(seed=71); me = Bolt(c, 40, 88)
    def go():
        A = crab(c, 104, 50, lambda: (96, 52), .3); keys.say('light: a kick, a bolt to the next one'); yield from me.stand(14); me.print_(); yield from leap(c, me, 88, 50, A); keys.say('where he lands it keeps burning'); yield from me.keep(6); B = crab(c, W + 8, 74, lambda: (146, 74), 3.0); yield from me.keep(16)
        yield from leap(c, me, 132, 76, B, HEELDOWN); D = crab(c, 92, 118, lambda: (88, 78), 1.3); yield from me.keep(5); D2 = crab(c, 70, 118, lambda: (74, 80), 1.6); yield from me.keep(18); keys.stick(-1); keys.say('back on the first: it is closed'); yield from leap(c, me, 42, 88, None, KICK, wind=5); keys.stick()
        me.prints.pop(); me.x = 32; me.p = P['raise_'].but(near=(-8, -14), far=(8, -14)); me.dir = 'right'; yield from close(c, me); yield from me.settle(8); yield from me.stand(12)
        keys.say('light held: once round them'); me.x = 32; [crab(c, x0, y, lambda x=x, y1=y1: (x, y1), 1.9) for x0, y, x, y1 in ((W + 6, 60, 106, 72), (W + 20, 78, 122, 78), (-8, 60, 84, 80), (W + 30, 70, 98, 88))]; big(c, W + 14, 74, lambda: (112, 80), 1.9); yield from me.stand(22); keys.press('light', 3); yield from me.play(Key(P['crouch'].but(sink=4), 6)); me.print_()
        for i, (x, y) in enumerate(((70, 50), (134, 48), (172, 74), (126, 102), (66, 100))):
            yield from leap(c, me, x, y, None, (KICK, ROUND, HEELDOWN)[i % 3], None, 1, 2)
            if i in (0, 2, 4): keys.stage(i // 2 + 1)
        keys.let('light'); keys.say('heavy: he stamps, it runs home'); yield from me.play(Key(P['guard'], 3)); keys.tap('heavy'); yield from me.play(Key(P['stamp'].but(feet=((4, -10), (-2, 0)), near=(-9, -13), far=(8, -14)), 6)); yield from me.play(Key(P['guard'].but(sink=3), 1)); c.shake(5); c.ringout(me.x, me.y, 50, 8, 'y'); c.stop = 4; me.p = P['guard'].but(sink=2); me.calm = False; yield from close(c, me); keys.say(); yield from me.settle(10); yield from me.stand(36)
    return c.film(go(), n=392)
SCENES = dict(fight=fight)
