# pair.py: Fire and Frost. his near hand burns, his far hand freezes; light throws them in turn, and each leaves its mark on foe and field.
# heavy: he claps both together: where fire and frost meet the whole field goes up in steam, and who has had both cracks
from blaze import *
class Two(Lad):
    def __init__(s, c, x, y, level=3):
        super().__init__(c, x, y, level); s.size = [1.0, 1.0]; s.fire = c.mass(Mass(tear=.45, grain=4, seed=3, drag=.9), 'fire'); s.ice = c.mass(Mass(tear=.35, grain=4, seed=7, drag=.9), 'frost'); s.on = [True, True]; s.big = [0, 0]; s.goal = 0; s.g = 0
        c.front.append(s.show); [c.lamp.__setitem__(n, lambda n=n: (*s.hand(n), 26 + s.g * 40)) for n in (0, 1)]
    def tick(s):
        super().tick(); s.g += (s.goal - s.g) * .1; t = s.c.t; back = s.vx * .35
        for n, m in enumerate((s.fire, s.ice)):
            x, y = s.hand(n)
            if not s.on[n]: continue
            r = 2.6 + 5.0 * s.g; x += s.out(n); m.add(x + random.uniform(-1, 1) * r * .4, y - 1, r * random.uniform(.8, 1.15), -back + random.uniform(-.25, .25), -.5 if n == 0 else .1, random.randint(8, 13) + round(s.g * 8), 0, .05 + .05 * s.g if n == 0 else -.012)
            if n == 1 and t % 4 == 0: s.c.bit(x, s.y, s.y - y, random.uniform(-.4, .4) - back, 0, .1, .05, 16, 'steel')
            if n == 0 and t % 5 == 0: s.c.rise_('ember', x, s.y, s.y - y, 1, 2, .9, 18)
    def out(s, n): return 0 if s.g < .1 else (-1 if s.hand(n)[0] < s.x else 1) * 7 * s.g
    def show(s, a, t):
        for n in (0, 1):
            if s.on[n] and s.g > .15: x, y = s.hand(n); x += s.out(n); paint(a, orb(x, y, 2 + 6 * s.g, t * (1 if n else -1), 2, .3, .6), ('fire', 'frost')[n], s.c.lit, (.02, .22, .4, .55, .72))
def spikes(c, x, y, n=9, w=22, h=22, f=1, life=60, lean=.5):      # ice out of the ground: long prisms, a lit face, a dark face, no two alike
    q = [(x + (i / max(1, n - 1) - .5) * 2 * w + random.uniform(-2, 2), y + random.uniform(-4, 5), h * random.uniform(.5, 1.1) * (1 - .45 * abs(i / max(1, n - 1) - .5) * 2), random.uniform(-.25, .25) + lean * f * .5, random.uniform(2, 3.6), i % 4) for i in range(n)]; t0 = c.t
    def cellof(hh, ln, wd, k):
        px = {}
        for j in range(round(hh)):
            u = j / hh; ww = wd * (1 if u < .6 else (1 - u) / .4)
            for i in range(-round(ww), round(ww) + 1): px[round(i + ln * j), -j] = 'W' if i < -ww * .2 else 'y' if i < ww * .5 else 'b'
        return Cell(ink_n(px), True)
    C = [cellof(hh, ln, wd, 0) for _, _, hh, ln, wd, _ in q]
    def d(sc, t):
        k = t - t0
        for (sx, sy, hh, ln, wd, wait), cl in zip(q, C):
            j = k - wait
            if j < 0 or j > life: continue
            up = min(1, (j + 1) / 3) if j < life - 6 else (life - j) / 6; cut = round(hh * (1 - up)); sc.put(Cell({(a, b + cut): v for (a, b), v in cl.px.items() if b + cut <= 0}, True), sx, sy, shadow=False)
    c.each.append(d); c.mark(x, y, w + 4, 'yyW'); c.lay(lambda a, k: None, 1)
def ink_n(px): out = dict(px); [out.setdefault((x + a, y + b), 'n') for x, y in px for a, b in N4]; return out
def cast(c, me, n, big_=False):                      # a throw: fire runs and spreads, frost runs low and stands up as spikes
    x, y = me.hand(n); f = me.f; v = 3.4; m = c.mass(Mass(tear=.5, grain=5, seed=5 + n, drag=.88), ('fire', 'frost')[n], cuts=(.1, .28, .5, .74, 1.0)); x += 5 * f; k = 0; c.lamp[f'c{c.t}'] = lambda: (x, y, 46) if -20 < x < W + 20 else (0, 0, 1); hit = False
    while -20 < x < W + 20 and not hit:
        x += v * f; v = min(6.5, v * 1.13); k += 1; [m.add(x - f * i * 2, y + random.uniform(-2, 2), random.uniform(4, 6) * (1.1 - i * .12), -f * .5, random.uniform(-.5, .3), 10 - i, 0, .05 if n == 0 else 0) for i in range(4)]
        m.add(x + f * 2, y, 6.5, f * v * .5, 0, 2, 5)
        if n == 1 and k % 2: c.mark(x, me.y + 1, 6, 'yWy')
        if n == 0 and k % 2: c.mark(x, me.y + 1, 5, 'nng')
        for q in alive(c):
            if abs(q.x - x) < 9 and abs(q.y - me.y) < 11 and not hit: hit = True; land(c, me, q, n, f, m)
        yield
def land(c, me, q, n, f, m):
    had = getattr(q, 'had', set()); q.had = had | {n}
    if len(q.had) == 2:                              # both: it cracks
        c.white(2, 4); boom(c, q.x, me.y - 8, me.y, .95, ('fire', 'frost')[n], mark='ybn' if n else 'nwg'); q.wreck(3, 16, f); return
    if n == 0: [m.add(q.x + random.uniform(-6, 6), me.y - random.uniform(0, 16), random.uniform(5, 8), f * random.uniform(0, 1.6), -.6, random.randint(12, 20), 0, .07) for _ in range(12)]; q.hit(1.6 * f, stun=60, size=1.4); c.go(aflame(c, q, 70)); c.shake(3)
    else: spikes(c, q.x + 2 * f, me.y + 2, 6, 11, 17, f, 44); q.hit(.6 * f, stun=70); q.tint = {'o': 'y', 'u': 'b', 'r': 'b', 's': 'W', 'w': 'n', 'e': 'W', 'i': 'y'}; c.burst('steel', q.x, me.y, 8, 9, 2.4, lift=2); c.shake(3)
def aflame(c, q, n):
    m = c.mass(Mass(tear=.5, grain=4, seed=21), 'fire')
    for i in range(n):
        if q.hidden: return
        if i % 2 == 0: m.add(q.x + random.uniform(-6, 6), q.y - random.uniform(2, 10) - q.lift, random.uniform(3, 5.5), 0, -.4, 12, 0, .07)
        yield
def burn_(c, x, y, n):                                # what the fire leaves standing: a torn flame in the grass that dies down
    m = c.mass(Mass(tear=.5, grain=4, seed=int(x)), 'fire', back=True); c.mark(x, y + 1, 10, 'nng'); c.go(iter_(n, lambda i: m.add(x + random.uniform(-9, 9), y - 1, random.uniform(3, 6) * (1 - .6 * i / n), 0, -.7, 13, 0, .06)))
def iter_(n, g):
    for i in range(n): g(i); yield
def meet(c, me, S=1.0):                              # the clap: both run into each other, a white seam, then the field is steam
    x, y = me.palms(); f = me.f; cx = x + 10 * f; c.white(4, 7); c.want = 0; n = 40; st = c.mass(Mass(tear=.25, grain=9, seed=31, drag=.93, least=5), 'steam', vol=True); wave = [0]; dead = set()
    def seam(a, k):                                  # fire goes over, frost goes under, they are wound into each other as they run
        L = 260 * (1 - (1 - min(1, k / 13)) ** 2); q = max(0, (k - 14) / 16); u = (XX - x) * f; yc = y - 3 + (5 + 5 * np.clip(u / 90, 0, 1)) * np.sin(u / 13 - k * .55) * np.clip(u / 24, 0, 1)
        for s_, ramp in ((-1, 'fire'), (1, 'frost')):
            h = (11 + 13 * noise((u - k * 8) / 13, np.full_like(u, 3.0 + s_), 6)) * np.clip(u / 26 + .25, 0, 1) * S; v = (YY - yc) * s_ / np.maximum(h, 1); F = np.where((u > -2) & (u < L - 26 * noise(YY / 5, np.full_like(u, k * .3), 8)) & (v > -.12), 1.1 - np.abs(v) + 1.15 * (noise((u - k * 6) / (5.5 if s_ < 0 else 8), (YY + (k * 3 if s_ < 0 else 0)) / (8 if s_ < 0 else 5), 5 + s_) - .5) - q * (.3 + 1.7 * noise(u / 12, YY / 9 + k * .2, 9)), 0); paint(a, F, ramp, c.lit)
        w = np.abs(YY - yc) < 2.2 * (1 - q); a[w & (u > 0) & (u < L)] = NUM['W']
    c.lay(seam, 32); c.lamp['meet'] = lambda: (cx + 50 * f, y, 200)
    for k in range(n):
        front = 11 * k
        if 15 < k < 27:
            for _ in range(2): u = random.uniform(6, min(170, front + 10)); st.add(x + f * u, me.y - random.uniform(0, 10), random.uniform(11, 18), f * random.uniform(.2, 1.4), -random.uniform(.3, 1.3), random.randint(36, 60), 0, .012)
            c.shake(2)
        if k in (5, 9, 13, 17): spikes(c, x + f * (30 + (k - 5) * 9), me.y + 9, 6, 13, 19, f, 78 - k); burn_(c, x + f * (24 + (k - 5) * 9), me.y - 7, 70 - k)
        for q in alive(c):
            if q not in dead and 0 < (q.x - x) * f < front and abs(q.y - me.y) < 24: dead.add(q); black(c, q); c.go(later(c, 6 + len(dead) * 2, lambda q=q: (q.wreck(3, 16, f), c.shake(4))))
        yield
def later(c, n, g):
    for _ in range(n): yield
    g()
HOLD = Pose(view='down', sink=1, near=(-10, -11), far=(10, -11), hands='palm', feet=((-4, 0), (4, 0))); HOLD2 = HOLD.but(near=(-10, -16), far=(10, -16), sink=0)
def fight():
    c = Air(seed=23); me = Two(c, 58, GY); a = crab(c, 122, GY, lambda: (me.x + 40, GY), .3); b = crab(c, 170, GY + 1, lambda: (me.x + 62, GY), .4)
    THROW = lambda n: P['cross'].but(hands='palm') if n == 0 else P['jab'].but(hands='palm')
    def throw(n, wind=3):
        keys.tap('light'); yield from me.play(Key(P['wind'].but(hands='palm') if n == 0 else P['guard'].but(near=(4, -9), far=(-3, -11), lean=-.1, hands='palm'), wind)); me.on[n] = False; c.go(cast(c, me, n)); yield from me.play(Key(THROW(n), 2, go=2, smear='nf'[n])); yield from me.keep(5); me.on[n] = True
    def go():
        keys.say('light: one hand burns, one freezes'); yield from me.stand(12); yield from throw(0); yield from me.play(Key(P['guard'], 3)); yield from me.keep(6); yield from throw(1); keys.say('who has had both cracks'); yield from me.play(Key(P['guard'], 4)); yield from me.keep(14)
        yield from throw(1); yield from me.play(Key(P['guard'], 3)); yield from me.keep(5); yield from throw(0); yield from me.play(Key(P['guard'], 4)); yield from me.keep(12); yield from me.settle(); yield from me.stand(6)
        keys.say('light held: a wall of each'); keys.press('light', 3); d = crab(c, -8, GY, lambda: (30, GY), .9); e = crab(c, W + 8, GY, lambda: (me.x + 34, GY), 1.5); me.dir = 'right'; yield from me.play(Key(HOLD, 5)); me.goal = .45
        for i in range(3): yield from me.keep(6); keys.stage(i + 1); c.want = .2 + i * .15
        keys.let('light'); yield from me.play(Key(P['stamp'].but(view='down', near=(-10, -13), far=(10, -13), hands='palm'), 3), Key(HOLD.but(sink=3, near=(-10, -5), far=(10, -5)), 2)); me.goal = 0; c.white(1, 3); c.shake(6); c.want = 0; wall(c, me); yield from me.keep(26); yield from me.settle(); yield from me.stand(8)
        keys.say('heavy held: he brings them near'); [crab(c, W + 10 + i * 18, GY + dy, lambda x=112 + i * 20, dy=dy: (x, GY + dy), 1.6) for i, dy in enumerate((3, -5, 4))]; big(c, W + 46, GY, lambda: (172, GY), 1.4); keys.press('heavy', 3); yield from me.play(Key(HOLD, 5)); me.goal = 1
        for i in range(3): yield from me.keep(12, HOLD.mix(HOLD2, i / 2), tremble=1 if i else 0); keys.stage(i + 1); c.want = .5 + .4 * i; c.ringout(me.x, me.y, 34 + 12 * i, 9, 'yos'[i])
        yield from me.keep(12, HOLD2, tremble=1); keys.let('heavy'); keys.say('and claps'); yield from me.play(Key(P['wide'].but(view='right', lean=-.2), 3)); yield from me.play(Key(P['clap'].but(lean=.4, sink=2), 1, smear='nf')); me.goal = me.g = 0; me.on = [False, False]; me.fire.b, me.ice.b = [], []; c.go(meet(c, me))
        yield from me.play(Key(P['clap'].but(lean=.45, sink=2), 18, go=-9)); yield from me.keep(16); me.on = [True, True]; keys.say(); yield from me.settle(12); yield from me.stand(36)
    return c.film(go(), n=360)
def wall(c, me):                                     # both hands into the ground: fire runs away on one side, ice on the other
    def side(f, n):
        m = c.mass(Mass(tear=.55, grain=6, seed=40 + n, drag=.94), 'fire', cuts=(.1, .27, .46, .68, .95)) if n == 0 else None; c.lamp[f'w{n}'] = lambda k=[0]: (me.x + 40 * f, me.y - 8, 100)
        for i in range(9):
            x = me.x + f * (14 + i * 9)
            if n == 0: [m.add(x + random.uniform(-4, 4), me.y - j * 3, 8 - j * .9, 0, -.9 - j * .25, random.randint(14, 26), 0, .06) for j in range(6)]; c.mark(x, me.y + 1, 9, 'nng')
            elif i % 2 == 0: spikes(c, x, me.y + 2, 5, 9, 16 + i * 2, f, 40 - i)
            for q in alive(c):
                if (q.x - x) * f < 6 and (q.x - me.x) * f > 0: black(c, q) if n == 0 else None; c.go(later(c, 3, lambda q=q: q.wreck(2.4, 13, f)))
            yield; yield
    c.go(side(-1, 0)); c.go(side(1, 1))
SCENES = dict(fight=fight)
