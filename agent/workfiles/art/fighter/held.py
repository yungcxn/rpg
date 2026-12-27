# held.py: Held Behind Him. both hands cupped behind his hip, the ball grows there in five stages while the field goes dark; let go it flies
# (light), or runs out of both palms as a stream (heavy). he is small, it is not
from blaze import *
CUP = Pose(sink=2, lean=.12, near=(-11, -11), far=(-9, -13), hands='palm', feet=((-5, 0), (6, 0)), front=(1, 1, 1, 0)); CUP5 = CUP.but(sink=3, lean=.28, feet=((-7, 0), (7, 0)))
OUT_ = P['palms']; LEAN = P['palms'].but(sink=3, lean=.5, feet=((-9, 0), (6, 0)))
R = (0, 3.6, 5, 6.6, 8.6, 11); DARK = (0, .15, .35, .6, .95, 1.35)
class Holder(Lad):
    def __init__(s, c, x, y, level=3): super().__init__(c, x, y, level); s.r = 0; s.goal = 0; s.st = 0; s.body = c.mass(Mass(tear=.35, seed=4), 'ki'); c.front.append(s.show); c.lamp['ball'] = lambda: (*s.spot(), 16 + s.r * 5.5)
    def spot(s): x, y = s.palms(); return x - s.f * (1 + s.r * .8), y - .5
    def show(s, a, t):
        if s.r < .4: return
        x, y = s.spot(); r = s.r * (1 + .07 * math.sin(t * 1.3)); paint(a, orb(x, y, r, t, 2 if s.st < 4 else 3, .3, .55), 'ki', s.c.lit, (.02, .22, .4, .55, .72))
        if s.st == 5 and t % 3 == 0: q = jag(x, y, x + math.cos(t * 2.1) * 26, y + math.sin(t * 1.7) * 15 - 4, .5, t, 4); trace(a, q[1:], 'W', 1, s.c.lit)
    def tick(s):
        super().tick(); s.r += (s.goal - s.r) * .22
        if s.goal and s.c.t % 2 == 0: s.c.drawn_in(s.spot, 18 + s.st * 6, 1 + s.st // 3, 'yW', max(2, s.r))
        if s.st > 2 and s.c.t % 4 == 0: s.c.rise_('turf' if s.c.t % 8 else 'stone', s.x + random.uniform(-26, 26), s.y + random.uniform(-5, 6), 1, 1, 3, .9 + s.st * .12, 24)
    def load(s, key, top, each=9, last=10):
        keys.press(key, 5); yield from s.play(Key(CUP, 5, how='out'))
        for i in range(1, top + 1):
            s.st, s.goal = i, R[i]; s.c.want = DARK[i]; keys.stage(i); s.p = CUP.mix(CUP5, i / 5)
            if i > 2: s.c.ringout(s.x, s.y, 20 + i * 7, 8, 'g' if i < 4 else 'y')
            yield from s.keep(each if i < top else last, tremble=1 if i > 3 else 0)
    def gone(s): s.goal = s.r = 0; s.st = 0
def fly(c, me, r, st, y=None):                       # the ball on its way: slow, then fast, its tail as long as it is fast
    x, y0 = me.palms(); x += me.f * (r + 2); y = y or y0; f = me.f; v = 1.6; tail = c.mass(Mass(tear=.6, seed=9, drag=.9), 'ki', cuts=(.12, .34, .62, .9, 1.2)); on = [True]; at = [x]; c.lamp['shot'] = lambda: (at[0], y, 20 + r * 5) if on[0] else (0, 0, 1)
    c.lay(lambda a, k: paint(a, orb(at[0], y, r * (1 + .06 * math.sin(k)), k, 3, .32, .8, 1.12), 'ki', c.lit, (.02, .2, .36, .5, .66)) if on[0] else None, 170); burst_ = []; hit = set(); i = 0
    while on[0]:
        at[0] += v * f; v = min(7.5, v * 1.16); i += 1
        for _ in range(2 + (r > 6)): tail.add(at[0] - f * r * .5, y + random.uniform(-.7, .7) * r, r * random.uniform(.45, .8), -f * v * .1, random.uniform(-.3, .3), random.randint(8, 12) + int(r * .5), 0)
        if r > 6: c.turf(at[0], me.y + 1, 1, 1.6, 180 if f > 0 else 0); c.furrow(at[0] - 5 * f, at[0], me.y + 1, 2.4, i)
        for q in alive(c):
            if q in hit or abs(q.y - me.y) > 12 or abs(q.x - at[0]) > r + 6: continue
            hit.add(q)
            if q.big and r > 6:
                q.flash = 2; g0 = at[0]
                for k in range(15): at[0] += .9 * f; q.x += .9 * f; q.stunned = 9; q.shake = True; c.burst('spark', at[0] + f * 6, me.y, 9, 3, 3.4, 180 if f > 0 else 0, 150, lift=1.2, life=12); yield
                on[0] = False; boom(c, at[0] + 4 * f, y - 2, me.y, 1.7, up=1); q.wreck(3, 16, f); return
            if q.big: q.hit(4 * f, stun=20); on[0] = False; boom(c, at[0], y, me.y, .6); return
            if r > 6: black(c, q); c.stop = max(c.stop, 2); w = q; c.go(later(c, 3, lambda w=w: w.wreck(2.6, 12, f)))
            elif st > 1: q.wreck(1.8, 10, f); on[0] = st > 2
            else: q.hit(3.5 * f, up=2.4, spin=14 * f, stun=26, size=1.2); on[0] = False
            if not on[0]: boom(c, at[0], y, me.y, .42 + .08 * st); return
        if not -30 < at[0] < W + 30: on[0] = False
        yield
def later(c, n, g):
    for _ in range(n): yield
    g()
def beam(c, me, n=44, w=10, bow=None):               # the stream: he slides back under it, all in it is black, then gone
    f = me.f; x0 = [me.palms()[0]]; L = [4]; w_ = [w]; on = [True]; spray = c.mass(Mass(tear=.6, seed=6, drag=.92), 'ki', cuts=(.12, .34, .62, .9, 1.2)); y = [me.palms()[1]]; sx = me.x; bend_ = [0]
    def g(a, k):
        if on[0]: paint(a, stream(x0[0], x0[0] + f * L[0], y[0], w_[0], k, f, (lambda u: bend_[0] * u * u)), 'ki', c.lit, (.08, .24, .4, .54, .72)); paint(a, orb(x0[0] + 3 * f, y[0], w_[0] * .7, k, 3, .4, .9), 'ki', c.lit, (.05, .2, .32, .42, .55)) if w_[0] > w * .8 else None
    c.lay(g, n + 40); c.lamp['beam'] = lambda: (min(max(me.x, x0[0] + f * L[0] * .5), W), y[0], 90 + w_[0] * 4) if on[0] else (0, 0, 1); dead = {}
    for k in range(n):
        L[0] = min(230, L[0] + 5 + k * 3.2); me.x -= f * (.95 if k < 26 else .25); (x, yy) = me.palms(); x0[0] = x + f * 5; y[0] = yy; w_[0] = w * (min(1, .5 + k * .09) if k < n - 9 else max(.08, (n - k) / 9)) * (1 + .06 * math.sin(k * 1.9)); c.shake(2)
        if bow and k > bow[0]: bend_[0] += (bow[1] - bend_[0]) * .16
        if k % 2: c.furrow(me.x - 6, me.x + 6, me.y, 1.6, 3); c.turf(me.x - f * 7, me.y, 1, 1.8, 180 if f > 0 else 0)
        for j in range(3): u = random.uniform(8, min(L[0], 190)); s_ = random.choice((-1, 1)); spray.add(x0[0] + f * u, y[0] + bend_[0] * (u / L[0]) ** 2 + s_ * w_[0] * .8, random.uniform(2.5, 5), f * random.uniform(2, 5), s_ * random.uniform(.4, 1.6), 11, 0)
        if k == 11: c.furrow(x0[0] + f * 12, x0[0] + f * 190, me.y + 1, 3.6, 5, 'nng')
        if k % 3 == 0: c.rise_('stone', x0[0] + f * random.uniform(20, 150), me.y + random.uniform(4, 10), 1, 1, 6, 1.4, 22)
        for q in alive(c):
            d = (q.x - x0[0]) * f; yq = me.y + bend_[0] * (max(0, d) / L[0]) ** 2
            if 0 < d < L[0] and abs(q.y - yq) < w + 5 and q not in dead: dead[q] = k; black(c, q)
            if q in dead: q.x += f * (1.6 if q.big else 2.6)
            if q in dead and k - dead[q] == (17 if q.big else 9): q.wreck(3, 14, f)
        yield
    on[0] = False; me.gone(); st = c.mass(Mass(tear=.3, grain=7, seed=8, least=3.5), 'steam', vol=True)
    for i in range(26): u = random.uniform(34, 185); st.add(x0[0] + f * u, me.y - random.uniform(0, 7) + bend_[0] * .5 * (u / 200) ** 2, random.uniform(4.5, 12), f * random.uniform(0, .8), -random.uniform(.1, .7), random.randint(18, 46), 0, .012)
def fight():
    c = Air(seed=11); me = Holder(c, 62, GY); [crab(c, x, GY + dy, lambda x=x: (x - 28, GY), .22) for x, dy in ((134, 2), (156, -2))]; b = big(c, 186, GY, lambda: (158, GY), .3)
    def go():
        keys.say('light held: both hands behind him'); yield from me.stand(8); yield from me.load('light', 5, 10, 13); keys.let('light'); keys.say('let go: five stages, through all'); r = me.r; yield from me.play(Key(CUP5.but(near=(-3, -11), far=(-1, -12)), 1)); me.gone(); c.white(2, 3); c.want = .7; c.go(fly(c, me, 11, 5)); c.ringout(me.x, me.y, 46, 9)
        yield from me.play(Key(OUT_, 2, go=1), Key(LEAN, 6, go=-3)); yield from me.keep(24); c.want = 0; yield from me.settle(); yield from me.stand(9)
        a = crab(c, -8, GY, lambda: (me.x - 40, GY), 1.4); d = crab(c, -40, GY, lambda: (me.x - 60, GY), 1.5); keys.say('tapped: chips, as fast as he can'); yield from me.stand(16); keys.stick(-1); me.dir = 'left'
        for i in range(3): keys.tap('light'); yield from me.play(Key(CUP.but(near=(-6, -8), far=(-5, -10)), 2)); c.go(fly(c, me, 3.2, 1)); yield from me.play(Key((P['jab'] if i % 2 else OUT_).but(hands='palm'), 2, go=1), Key(P['guard'], 5))
        keys.stick(); yield from me.settle(); yield from me.stand(5); keys.stick(1); me.dir = 'right'; keys.say('heavy held: the same load'); [crab(c, W + 8 + i * 16, GY + dy, lambda x=128 + i * 17: (x, GY + dy), 1.5) for i, dy in enumerate((3, -4, 2))]; big(c, W + 40, GY + 1, lambda: (176, GY), 1.3)
        yield from me.load('heavy', 5, 9, 16); keys.let('heavy'); keys.say('let go: out of both palms'); yield from me.play(Key(CUP5.but(near=(-3, -11), far=(-1, -12)), 1)); me.goal = 0; me.r = 0; me.st = 0; c.white(3, 5); c.want = 1.5; me.p = LEAN; c.ringout(me.x, me.y, 60, 10)
        g = beam(c, me, 52, 11, (24, 13)); k = 0
        for _ in g:
            k += 1; me.calm = False; me.p = LEAN.but(sink=3 + (k % 2) * .5)
            if k == 22: keys.stick(0, 1); keys.say('the stick bends it'); crab(c, W + 4, GY + 14, lambda: (150, GY + 14), 1.5)
            yield
        keys.stick(); c.want = 0; keys.say(); yield from me.keep(8, OUT_.but(sink=2, lean=.3)); yield from me.settle(12); yield from me.stand(24)
    return c.film(go(), n=372)
SCENES = dict(fight=fight)
