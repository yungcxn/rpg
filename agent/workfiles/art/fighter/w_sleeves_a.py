# w_sleeves_a.py: The Very End, moving. a_rule: at its end it strikes, near it only brushes. a_fight: ends to all sides, the wheel, a bite taken, one
# crack, three loops and the horn from six steps away
from w_sleeves_move import *
def a_rule():
    c, me, (A, B) = start(2, 56); f = crab(c, 122, GY)
    def go():
        keys.say('it strikes only at its very end'); yield from dance(me, 16, .1); keys.stick(1); keys.tap('light')
        yield from lash(c, me, A, 1, 113, 9, lambda: struck(f, 1.3, 2.8, 14)); keys.stick(); f.way, f.speed = (lambda: (me.x + 22, GY)), 1.7
        yield from lull(c, me, 34, (), .1); f.way = None; keys.say('too close: the same blow'); keys.stick(1); keys.tap('light')
        def brush(): f.vx = .5; f.sq = .8; keys.say('too close: it only brushes'); grass_cut(c, 120, GY - 4, 5)
        yield from lash(c, me, A, 1, 121, 13, brush, hump=9, d=-6); f.sq = 1; A.to(slack(me, 1, 112), 8, .3); f.way, f.speed = (me.x + 15, GY), 1.2; yield from me.play(Key(P['cross'], 5)); f.way = None; c.stop = 2; yield from bite(c, me, f, -14); keys.stick()
        yield from lull(c, me, 8, (), .08); yield from end_calm(c, me, 40)
    return c.film(go(), n=128)
def horn_flies(c, at=(170, 52), to=(158, 34)):
    st = dict(k=0)
    def g(a, k):
        k = min(k, 26); x, y = 170 + 3.6 * k - .155 * k * k, 52 - 8 * k + .367 * k * k
        if k == 26: hole(a, 158, 34, 6, 2); lay_cell(a, c.lit, horn(-62), 160, 92)
        else: lay_cell(a, c.lit, horn(-50 + (k - 5) * 29), x, y)
        if k == 25: c.shake(3); c.turf(158, GY + 19, 5, 1.6)
    c.front.append(lambda a, t, t0=c.t: g(a, t - t0))
def a_fight():
    c, me, R = start(3, 70, .1); A, B, A2, B2 = R; f1, f2, f3 = crab(c, 168, GY - 2), crab(c, 12, GY + 2), crab(c, 200, GY + 4); big_ = Horned(c, 226, GY + 2, True); big_.way = None
    foes = [f1, f2, f3]; to_him = lambda f, gap=20: (lambda: (me.x + gap * (1 if f.x > me.x else -1), GY + (f.y - GY)))
    for f, s in zip(foes, (.8, .3, .7)): f.way, f.speed = to_him(f), s
    peak = [(56, 0, 7), (86, 0, 5), (117, 0, 18), (128, 0, 44), (110, 0, 67), (85, 0, 64), (72, 0, 42), (84, 0, 20), (112, 0, 11), (138, 0, 24), (158, 0, 27)]; wide = lambda q: 3 + 4.6 * math.sin(min(1, q * 1.25) * math.pi * .62) - 3.6 * max(0, q - .8) / .2
    fell = [(56, 0, 8), (72, 0, 3), (100, -4, .5), (76, 6, .5), (106, 13, .5), (82, 22, .5), (100, 27, 1), (115, 20, 8), (122, 10, 24), (128, 4, 39), (140, 2, 45), (152, 0, 38), (155, 0, 25)]
    def go():
        keys.say('he turns, the cloth follows'); yield from dance(me, 24, .12); keys.tap('light'); keys.stick(1); keys.say('light: the wave runs out')
        x = f1.x - 8; yield from lash(c, me, A, 1, x, 10, lambda: struck(f1, 1.5, 2.6, 14)); keys.tap('light'); keys.stick(-1); x = f2.x + 8
        yield from lash(c, me, B, -1, x, 10, lambda: struck(f2, -.3, 3.0, -14), wind=6); keys.tap('light'); keys.stick(1); keys.say('third light: both ends'); f2.stunned = 40
        L = f2.x + 9; yield from lash(c, me, A, 1, f3.x - 9, 10, lambda: (struck(f3, 1.4, 2.6, 14), struck(f2, -.2, 2.2, -10)), both=(B, L, 9), wind=8); keys.stick(); f1.stunned = f3.stunned = 0
        for f, s in ((f1, 1.9), (f3, 2.1), (f2, 1.1)): f.speed = s
        keys.press('light', 1); keys.say('light held: the wheel'); free(me); home(B, 10); home(A, 10); f1.way = to_him(f1, 34); f3.way = to_him(f3, 34); f2.stunned = 200; f2.way = None
        yield from dance(me, 14, .16)
        for r, q in ((A, 54), (B, 48), (A2, 40), (B2, 36)): r.to(spiral(me, {A: -1.57, B: 1.57, A2: -.75, B2: 2.4}[r], q, lambda q, t: 9 + 3 * S(q * 6 - t * .4), 1.1, 9), 9, .4)
        keys.stage(1); c.marks += [(me.x, 0, 46, 200, 340, 2.2), (me.x, 0, 50, 20, 150, 2.4)]
        def wheel(i):
            for r in (A, B):
                x, d, u = r.end()
                for f in (f1, f3):
                    if not f.hidden and f.stunned <= 0 and f.lift <= 0 and math.hypot(f.x - x, f.y - GY - d) < 17: X, Y = r.screen(); crack(c, X, Y, 9, 0, 5); struck(f, 2.6 * (1 if f.x > me.x else -1), 3.2, 20, 34) if f.hits < 1 else f.wreck(1.6, 11, 1 if f.x > me.x else -1); spray(c, X, Y, 6, i); c.shake(3)
        g = dance(me, 34, .42)
        for i, _ in enumerate(g): wheel(i); me.gust = (.5, .3); yield
        keys.let('light'); [home(r, 18) for r in R]; f1.way = f3.way = None; f2.stunned = 0; f2.x, f2.way, f2.speed = max(f2.x, 20), (lambda: (me.x - 14, GY)), 3.0; keys.say('one is inside: no end there'); free(me); yield from dance(me, 16, .1)
        f2.way = None; turn_to(me, -1); me.p = P['guard']; c.stop = 2; f2.x = min(f2.x, me.x - 14); f2.dir = 'right'; yield from bite(c, me, f2, 12); keys.stick(1); c.dust(me.x, GY, 6, -1)
        yield from me.slip(28, 8); turn_to(me, -1); keys.stick(-1); keys.tap('heavy'); keys.say('heavy: one crack')
        def kill(): gap(c, f2.x, GY - 10); f2.wreck(1.6, 12, -1)
        yield from lash(c, me, B, -1, f2.x + 6, 11, kill, size=19, wind=8, hump=16, hold=7); keys.stick(); home(B); free(me); big_.x = 214; big_.way, big_.speed = (176, GY + 2), 1.0
        g = dance(me, 200, .2); x0 = me.x; keys.press('heavy', 3); keys.say('heavy held: loop on loop'); c.want = .55; ring = [34, 38, 44]; [r.to(spiral(me, b, 22, lambda q, t: 14 + 14 * q, 1.4, 9), 12, .4) for r, b in ((A2, -.75), (B2, 2.4), (B, 1.57))]
        for i in range(57):
            if i % 19 == 0:
                n = i // 19; A.to(spiral(me, -1.57, (30, 36, 41)[n], lambda q, t, n=n: 8 + (3, 9, 26)[n] * q ** 2 + 5 * S(q * 6 - t * .2) * q, (2.6, 4.6, 6.6)[n], 5, flat=.9), 15, .5, 5, w=lambda q, n=n: 2.8 + (1.2 + .8 * n) * q); c.marks.append((40, 0, 30 + 8 * n, (200, 20, 100)[n], (340, 150, 250)[n], 2)); me.spin = (.2, .26, .32)[n]
            if i % 19 == 14: keys.stage(i // 19 + 1); me.flare = (i // 19 + 1) / 3; c.ringout(me.x, GY, 40 + 8 * n, 8, 'g'); c.shake(1 + n)
            me.x = lerp(x0, 38, ease(min(1, i / 40))); me.gust = (.5, .4); next(g); me.spin = (.2, .26, .32)[i // 19]; yield
        keys.let('heavy'); keys.stick(1); keys.say('the crack runs along it'); turn_to(me, 1); big_.way = None; [r.to(behind(me, 1, low=i * 5), 9, .3) for i, r in enumerate((B, B2))]; A2.to(lambda t: [None] + [(me.x + 8, 3, 6), (me.x + 15, 6, 3), (me.x + 19, 12, 2)], 9)
        yield from me.play(Key(P['wind'], 6, -3, 'both')); A.to(lambda t: [None] + peak, 13, .55, 10, w=wide, nib=55, look=dict(lining='bbn'), tip='none'); A.fold = (12, 48); A.bar = False; me.gust = (-1.4, .5); yield from me.play(Key(P['cross'].but(near=(4, -8), far=(12, -10)), 3, 5, 'snap')); yield from me.keep(10); wave_run(c, A, 9, 4.5); yield from me.keep(9)
        c.lay(lambda a, k: crack_star(a, c.lit, 164, GY - 27, 22 * (1, 1, 1, 1, 1, .98, .96, .94, .9, .8, .66, .5, .3)[k], 11, ang=-.35), 13); spray(c, 166, GY - 27, 18, 3, 4.6); big_.bare = True; big_.stunned = 99; big_.lean = .3; big_.vx = .9; horn_flies(c); c.stop = 5; c.shake(8); keys.say('its horn, from six steps away'); c.ringout(164, GY, 46, 9); me.flare = 1
        yield from me.keep(11); c.want = 0; A.bar = True; A.to(lambda t: [None] + fell, 15, .35, 0, w=lambda q: 3 + 2.6 * q, nib=lambda q: 78 - 72 * min(1, max(0, (q - .66) * 7)) + 180 * (q > .72), look={}); c.marks += [(96, 4, 62, 10, 80, 3), (96, 4, 54, 120, 160, 2), (96, 4, 50, 220, 320, 2.4)]; me.flare = 0; big_.lean = .15
        yield from me.play(Key(P['guard'].but(sink=0, near=(5, -8), far=(9, -11)), 8, how='both'), Key(P['guard'].but(sink=0, near=(5, -8), far=(9, -11)), 14)); A.fold = (10, 60); keys.stick(); keys.say(''); [home(r, 24, .3) for r in R]; free(me); yield from dance(me, 14, .07); yield from end_calm(c, me, 60)
    return c.film(go(), n=380)
def gap(c, x, y, L=15, n=22):                        # what a crack leaves in the air: a slit of night that closes from its ends
    sd = c.t; q0 = jag(x - L, y + 7, x + L, y - 8, .3, sd, 5)
    def g(a, k):
        m = np.zeros((H, W), bool); w = 3.2 * (1 - k / n)
        for i, (X, Y) in enumerate(q := list(dots(q0))): h = w * math.sin(clip(((i / len(q)) - .5) * (1 + k / n * 1.4) + .5) * math.pi); m |= (np.abs(XX - X) < .8) & (np.abs(YY - Y) <= h) if h > .4 else False
        a[edge(m)] = NUM['i' if k % 6 < 4 else 'W']; a[m] = NUM['k']; a[m & (hash_(XX.astype(np.int64), YY.astype(np.int64), 4) < .1)] = NUM['s']; c.lit |= m
    c.lay(g, n)
