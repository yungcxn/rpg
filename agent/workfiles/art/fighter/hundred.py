# hundred.py: The Hundred. light held is a rain of fists of fire, a fan that widens as long as he keeps it; heavy held gathers them all: one fist
# as big as a house. tapped: one fist, a comet
from blaze import *
SMALL = ('..rooo..', '.rosssr.', 'rossWWWr', 'rosssrrr', 'rossWWWr', '.rosrrr.', '..rrrr..')
def knuckles(cx, cy, S, k, f=1, up=0):               # a fist seen from its side: four fingers rolled in, the back of the hand, the thumb over them; numbers of letters, 0 none
    u, v = (XX - cx) * f / S, (YY - cy) / S
    if up: u, v = -(YY - cy) / S * up, (XX - cx) / S
    out = np.zeros((H, W), int); lick = noise(u * 5 + k * .55 + 30, v * 6 + 30, 4); fine = noise(u * 13 + k * .9 + 30, v * 11 + 60, 6)
    def cap(x0, y0, x1, y1, r): q = np.clip(((u - x0) * (x1 - x0) + (v - y0) * (y1 - y0)) / ((x1 - x0) ** 2 + (y1 - y0) ** 2 + 1e-9), 0, 1); return np.hypot(u - x0 - q * (x1 - x0), v - y0 - q * (y1 - y0)) - r
    def lay(d, l, seam=.05):                         # heat inside, a red seam where one part lies on the next, its rim eaten by the fire
        m = d < .05 * (fine - .5); q = l + .5 * (lick - .5) + .25 * (fine - .5); tone = np.select([q > .74, q > .45, q > .16, q > -.12], [NUM['W'], NUM['s'], NUM['o'], NUM['r']], NUM['w']); out[m] = tone[m]; out[m & (d > -max(seam, 1.1 / S))] = NUM['r']
    d = cap(-.95, .06, -.45, .02, .27); d = np.where(u < -.55 - .45 * lick, 9, d); lay(d, .1 + u * .5 + .3); lay(cap(-.36, -.08, -.02, -.07, .42), .42 - v * .55 + u * .3)
    for i in range(4): y = -.37 + i * .225; x = .30 + .05 * (i in (1, 2)) - .05 * (i == 3); lay(cap(.06, y, x, y, .14), .78 - (v - y) * 2.6 - .07 * i)
    lay(cap(-.22, .30, .12, .20, .13), .55 - (v - .25) * 2.6); return out
def stampin(a, out, lit): m = out > 0; a[m] = out[m]; lit[m] = True
class Rain(Lad):
    def __init__(s, c, x, y, level=3): super().__init__(c, x, y, level); s.shots = []; s.tail = c.mass(Mass(tear=.5, grain=4, seed=5, drag=.86), 'fire', cuts=(.12, .3, .52, .78, 1.1)); c.front.append(s.show); s.warm = 0; c.lamp['fists'] = lambda: (s.x + s.f * 34, s.y - 10, 30 + 60 * min(1, len(s.shots) / 6))
    def throw(s, ang, far=70, n=0, v=11):
        x, y = s.hand(n); a = math.radians(ang); s.shots.append([x + s.f * 5, y, math.cos(a) * v * s.f, math.sin(a) * v, 0, far / v, ang])
    def show(s, a, t):
        for q in list(s.shots):
            q[4] += 1; k = q[4] / q[5]; q[0] += q[2] * (1 - .35 * k); q[1] += q[3] * (1 - .35 * k)
            for i in range(3): s.tail.add(q[0] - q[2] * i * .33 - s.f * 3, q[1] - q[3] * i * .33, random.uniform(3.2, 4.6) - i * .4, q[2] * .12, q[3] * .12 - .1, random.randint(5, 9), 0, .03)
            for y, r in enumerate(SMALL):
                for x, ch in enumerate(r):
                    X, Y = round(q[0]) + (x - 4) * s.f, round(q[1]) + y - 3
                    if ch != '.' and 0 <= X < W and 0 <= Y < H: a[Y, X] = NUM[ch]; s.c.lit[Y, X] = True
            hit = next((f for f in alive(s.c) if abs(f.x - q[0]) < 11 and abs(f.y - f.lift - f.high - q[1]) < 13), None)
            if hit or q[4] >= q[5]:
                s.shots.remove(q); [s.tail.add(q[0], q[1], random.uniform(3, 5), math.cos(j) * 1.6, math.sin(j) * 1.6, 8, 0) for j in range(6)]
                if hit: star(s.c, q[0], s.y, s.y - q[1], .8, math.degrees(math.atan2(q[3], q[2]))); hit.hit(2.2 * s.f if not hit.big else 5 * s.f, up=.9, stun=20, size=.7, scrap=False); hit.dents = getattr(hit, 'dents', 0) + 1; s.c.stop = max(s.c.stop, 1 if hit.big else 0)
def house(c, me, S=40, f=1):                         # the one: it comes out of the fire behind his own, slow, then through everybody
    hx, hy = me.hand(0); x = [hx + 9 * f]; y = hy; v = 3.4; m = c.mass(Mass(tear=.55, grain=7, seed=9, drag=.9), 'fire', back=True, cuts=(.1, .34, .8, 1.5, 2.6)); trail = c.mass(Mass(tear=.95, grain=5, seed=19, drag=.9), 'fire', cuts=(.12, .4, .95, 1.9, 3.2)); k = 0; on = [True]; sz = [S * .18]; dead = set(); c.lamp['house'] = lambda: (x[0], y, 150) if x[0] < W + 60 else (0, 0, 1)
    c.lay(lambda a, j: stampin(a, knuckles(x[0], y, sz[0], j, f), c.lit) if on[0] else None, 90)
    while on[0]:
        k += 1; v = min(11, v * (1.05 if k < 7 else 1.22)); x[0] += v * f; sz[0] += (S - sz[0]) * .2; y += (me.y - 22 - y) * .2
        for i in range(9 if k > 7 else 2): j = random.uniform(-1, 1); trail.add(x[0] - f * sz[0] * random.uniform(.5, 1.25), y + j * sz[0] * .42, sz[0] * random.uniform(.13, .3), -f * v * .12, random.uniform(-.5, .3), random.randint(10, 18), 0, .06)
        for i in range(5): m.add(x[0] + f * random.uniform(-.3, .55) * sz[0], y + random.choice((-1, 1)) * sz[0] * random.uniform(.4, .62), sz[0] * random.uniform(.2, .32), -f * v * .5, random.uniform(-.9, 0), random.randint(9, 14), 0, .05)
        c.furrow(x[0] - v * f - 2, x[0], me.y + 2, 5, k, 'nng'); c.mark(x[0], me.y + 2, 10, 'nng'); c.turf(x[0], me.y + 2, 3, 3, 180 if f > 0 else 0); c.shake(4)
        for q in alive(c):
            if q not in dead and (q.x - x[0]) * f < sz[0] * .7 and (q.x - me.x) * f > 0: dead.add(q); black(c, q); c.stop = 3; c.go(later(c, 5, lambda q=q: q.wreck(3.6, 18, f)))
        for q in dead:
            if not q.hidden: q.x = x[0] + f * sz[0] * .75
        if (x[0] - W * .5 * (1 + f)) * f > 50: on[0] = False
        yield
def later(c, n, g):
    for _ in range(n): yield
    g()
def fight():
    c = Air(seed=43); me = Rain(c, 56, GY); a = crab(c, 126, GY, lambda: (me.x + 34, GY), .5)
    A = lambda n, ang=0: (P['cross'] if n == 0 else P['jab']).but(near=(14, -10 + ang * .12) if n == 0 else (-5, -8), far=(-4, -9) if n == 0 else (14, -10 + ang * .12), lean=.35, sink=1.5)
    def tap(n, ang=0, far=80): keys.tap('light'); yield from me.play(Key(P['wind'] if n == 0 else P['guard'].but(far=(-3, -9), near=(6, -9)), 2)); me.throw(ang, far, n); yield from me.play(Key(A(n, ang), 1, go=2, smear='nf'[n])); yield from me.keep(5)
    def rain(n, w0, w1, stages=3):                   # a fist every other frame, left and right hand, the fan opens
        for i in range(n):
            w = lerp(w0, w1, i / n); ang = (((i * 5) % 7) / 6 - .5) * w - 3; me.throw(ang, 84 + 26 * i / n, i % 2); me.throw(ang * -.6 - 4, 70 + 30 * i / n, 1 - i % 2, 9) if i % 3 else None; me.p = A(i % 2, ang); me.calm = False; me.smear = 'nf'[i % 2]; c.want = .75 * i / n
            if i % (n // stages) == n // stages - 1: keys.stage((i + 1) // (n // stages)); c.shake(4)
            if i % 4 == 0: me.x -= me.f * .8; c.dust(me.x - 6 * me.f, me.y, 4, me.f); c.mark(me.x + me.f * random.uniform(30, 90), me.y + random.uniform(-3, 5), 5, 'nng')
            yield; yield
        me.smear = ''
    def go():
        keys.say('light: a fist of fire each'); yield from me.stand(14); yield from tap(0); yield from tap(1); yield from tap(0, -4); [q.wreck(2, 12, 1) for q in alive(c)]; yield from me.play(Key(P['guard'], 4)); yield from me.keep(5); yield from me.settle(5)
        keys.say('light held: a rain of them'); [crab(c, W + 6 + i * 15, GY + dy, lambda x=x, dy=dy: (x, GY + dy), 2.0) for i, (x, dy) in enumerate(((112, 3), (128, -5), (146, 4), (160, -2)))]; yield from me.stand(16); keys.press('light', 3); yield from me.play(Key(P['wind'].but(sink=2), 4))
        def fall():
            while True:
                [q.wreck(2.4, 13, 1) for q in alive(c) if getattr(q, 'dents', 0) > (9 if q.big else 5)]; yield
        c.go(fall()); yield from rain(33, 8, 62); keys.let('light'); c.want = 0; yield from me.keep(5, P['cross']); [q.wreck(2.4, 13, 1) for q in alive(c)]; yield from me.settle(8); yield from me.stand(12)
        keys.say('heavy held: all of them in one'); [crab(c, W + 6 + i * 15, GY + dy, lambda x=x, dy=dy: (x, GY + dy), 1.7) for i, (x, dy) in enumerate(((130, 5), (150, -5)))]; big(c, W + 30, GY, lambda: (168, GY), 1.7); keys.press('heavy', 3); wind = P['wind'].but(near=(-9, -11), lean=-.3, sink=3, feet=((-7, 0), (6, 0))); yield from me.play(Key(wind, 5))
        glow = c.mass(Mass(tear=.45, grain=5, seed=33), 'fire', back=True, cuts=(.12, .36, .8, 1.5, 2.6)); c.lamp['wind'] = lambda: (*me.hand(0), 40 + 25 * st[0]); st = [0]; inn = []
        c.lay(lambda a, k: stampin(a, knuckles(me.hand(0)[0] - 4 - st[0] * 2.4, me.hand(0)[1] - st[0] * 2.2, 5 + st[0] * 4.6, k, 1), c.lit) if st[0] and not inn else None, 90)
        for i in range(3):
            for j in range(15):
                hx, hy = me.hand(0); r = 4 + i * 4
                for _ in range(2 + i): th = random.uniform(0, math.tau); glow.add(hx - 4 - i * 3 + math.cos(th) * r, hy - i * 2 + math.sin(th) * r * .8, random.uniform(3, 4.5 + i * 1.4), -.3, -.5, 13, 0, .05)
                if j % 2 == 0: c.drawn_in(lambda: (me.hand(0)[0] - 5, me.hand(0)[1] - 3), 40 + i * 12, 1, 'so', 7 + i * 3)
                if j == 8: st[0] = i + 1; keys.stage(i + 1); c.want = .4 + .4 * i; c.shake(3); c.ringout(me.x, me.y, 30 + i * 14, 9, 'sso'[i])
                yield from me.keep(1, wind, tremble=1 if i else 0)
        yield from me.keep(10, wind, tremble=1); keys.let('heavy'); keys.say('as big as a house'); inn.append(1); c.white(3, 8); c.want = 1.1; c.go(house(c, me)); yield from me.play(Key(P['cross'].but(lean=.6, sink=2), 2, go=4, smear='n')); yield from me.keep(26); c.want = 0; keys.say(); yield from me.play(Key(P['guard'], 6)); yield from me.keep(6); yield from me.settle(8); yield from me.stand(34)
    return c.film(go(), n=352)
SCENES = dict(fight=fight)
