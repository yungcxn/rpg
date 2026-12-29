# w_bolt_b.py: The Rope. a heavy burns a star under his foot, a second one hangs a rope between them; who is kicked into it hangs in it for a breath and comes
# back twice as fast. his leg has to be out by then. at last he runs into it himself and it shoots him across: he is the bolt.
from w_bolt_play import *
class Rope:                                          # one thin thread that hums while nobody is in it, two thick white strands while it is drawn; pull: where it is held, None: it swings out
    def __init__(s, c, F, A, B, seed=1): s.c, s.A, s.B, s.seed, s.pull, s.t0, s.swing, s.dead = c, A, B, seed, None, c.t, 9, None; s.ts = c.t; s.snap = 0; c.back.append(s.draw)
    def mid(s, y): u = (y - s.A[1]) / ((s.B[1] - s.A[1]) or 1); return s.A[0] + (s.B[0] - s.A[0]) * u
    def let(s, amp): s.pull = None; s.swing = amp; s.ts = s.c.t
    def way(s, x, y): (ax, ay), (bx, by) = s.A, s.B; sx = 1 if x > s.mid(y) else -1; return [(ax, ay)] + [(ax + (x - ax) * u ** .8, ay + (y - 6 - ay) * u) for u in (.4, .75, .94)] + [(x + 2 * sx, y)] + [(bx + (x - bx) * u ** .8, by + (y + 6 - by) * u) for u in (.94, .75, .4)] + [(bx, by)]
    def draw(s, a, t):
        e = t - s.t0; (ax, ay), (bx, by) = s.A, s.B
        if s.dead is not None and t - s.dead > 10: z = t - s.dead; track(a, on_seg_w([p for i, p in enumerate(crooked(ax, ay, bx, by, 14, .3, s.seed)) if hash_(i, 5, s.seed) > (z - 20) / 40], .8), s.seed, .15) if z < 60 else None; return
        k = 0 if s.dead is None else (t - s.dead + 3) / 14; L = min(1, (e + 1) / 4)
        if s.pull:
            x, y = s.pull; d = abs(x - s.mid(y)); q = s.way(x, y); cord(a, s.c.lit, q, 1.3 + min(1.5, d / 16), 2.5 + d / 14, 30, t, s.seed, tight=lambda u: max(0, 1 - abs(u - .5) * 4), k=k)
            for i in range(round(s.snap)):           # threads of it give: they whip off, back to the star they hang on
                g = random.Random(s.seed * 7 + i * 5 + t // 4); u = g.choice((.4, .75)); j = (1, 2, 6, 7)[(i + t // 4) % 4]; X, Y = q[j]; A = g.uniform(0, math.tau); bolt(a, s.c.lit, X, Y, X + math.cos(A) * 13, Y + math.sin(A) * 9, 1, t, i, 'violet', 9, .9, 0, .2)
        else:
            z = t - s.ts; o = s.swing * math.cos(z * 1.4) * math.exp(-z / 7); hum = 1.2 * math.sin(t * 1.9); q = [(ax + (bx - ax) * u * L + (o + hum - 5) * math.sin(math.pi * u), ay + (by - ay) * u * L) for u in (0, .17, .33, .5, .67, .83, 1)]
            if abs(o) > 3: cord(a, s.c.lit, q, 1.0 + min(1, abs(o) / 12), 2.0 + abs(o) / 6, 24, t, s.seed, k=k)
            else: light(a, s.c.lit, [(crooked_way(q, 12, .1, s.seed + t // 4), [1.0] * 99)], 'violet', 0, s.seed, k); u = (t * .06 + s.seed * .3) % 1.6; spark(a, s.c.lit, ax + (bx - ax) * u - 5 * math.sin(math.pi * u), ay + (by - ay) * u, -90 + 60 * math.sin(t), 6) if u < 1 and not k else None
def into(me, foe, rope, deep=26, n=6, hang=6, fn=None):      # the foe is thrown into it and draws it out; it creaks: threads snap, foe and rope tremble, both look at each other
    c = me.c; x0 = foe.x; l0 = foe.lift; m = rope.mid(foe.y - 8); s_ = 1 if m > x0 else -1; foe.grip = True; foe.stunned = 60; foe.z = 2000; k = max(2, round(abs(m - x0) / (5 if foe.big else 8)))
    if foe.big: c.furrow(m - 8 * s_, m + deep * s_, foe.y + 1, 2, 6)
    for i in range(k):
        u = 1 - (1 - (i + 1) / k) ** (1.6 if foe.big else 1); foe.x = lerp(x0, m, u); foe.turn += 14 * s_ * (not foe.big); foe.lift = 0 if foe.big else l0 + 3 * math.sin((i + 1) / k * 3); foe.lean = -.35 * s_ * foe.f * foe.big; c.dust(foe.x, foe.y, 3, s_) if foe.big and i % 2 else None; yield
    for i in range(n): u = 1 - (1 - (i + 1) / n) ** 2; foe.x = m + deep * u * s_; foe.lift = lerp(foe.lift, 5 * (not foe.big), .4); foe.turn = foe.turn * .6; rope.pull = (foe.x + 3 * s_, foe.y - foe.lift - (14 if foe.big else 9)); hitburst(c, foe.x + 6 * s_, foe.y - foe.lift - 8, 20, 0 if s_ > 0 else 180, 3, w=1.4) if i == 0 else None; c.shake(3) if i == 0 else None; fn(i) if fn else None; yield
    foe.dir = 'left' if me.x < foe.x else 'right'
    for i in range(hang): foe.x += .4 * s_; rope.snap = 1 + i / 5; foe.shake = True; rope.pull = (foe.x + 3 * s_ + (i % 2), foe.y - foe.lift - (14 if foe.big else 9)); yield
    foe.shake = False; rope.snap = 0
def back_(F, me, foe, rope, to, v=11.0, seed=5):     # it throws him: a bolt behind him, twice as fast
    c = me.c; s_ = 1 if to > foe.x else -1; X0 = foe.x; Y = foe.y - foe.lift - 8; rope.let(18 * s_); F.shine([(X0, foe.y), (to, foe.y)], 28, .8, 12)
    c.lay(lambda a, k: light(a, c.lit, tree(crooked(X0, Y, foe.x - 7 * s_, Y, 16, .9, seed + k // 2), 1.0, 2.6, seed + k // 2, .5, .14), 'violet', 0, seed, max(0, (k - 4) / 6)) if abs(foe.x - X0) > 14 and k < 10 and abs(foe.x - to) < abs(X0 - to) else None, 10, back=True)
    while abs(foe.x - to) > v: foe.x += v * s_; foe.turn += 40 * s_ * (not foe.big); yield
    foe.x = to
def kick_(me, foe, seed, cham=3, run_=True):         # the knee, two frames of it, then the sole on the foe
    keys.tap('light'); f = me.f; yield from me.play(Key(K['chamber'], cham, max(0, abs(foe.x - me.x) - (28 if foe.big else 24)) if run_ else 0, how='both')); yield
    foe.way = None; me.p = K['side' if foe.big else 'front']; struck(me, foe, f, (0, 0, 0, 0), seed); foe.stunned = 60; foe.lift = 0 if foe.big else 4; me.gust = (.8, .3); yield from me.keep(2)
def held_leg(me): keys.say('light held: his leg is out'); keys.press('light'); yield from me.play(Key(K['chamber'], 2, how='both')); yield; me.p = K['front']; me.gear.hot = 40
def met(me, foe, to, up=4.6, size=2):                # it comes back into the sole
    c = me.c; f = me.f; keys.let('light'); foe.grip = None; send(foe, to, up, 24 * f, 60, size); foe.lift = 5; me.gear.hot = 5; x, y = me.foot(0); hitburst(c, x + 5 * f, y, 34, 0 if f > 0 else 180, 9, w=2.4); c.shake(5); me.gust = (.8, .8); yield from me.keep(5)
def rule():
    random.seed(4); c = Air(seed=43); F = Field(c); F.life = 400; me = Lad(c, 140, 32, 2, Soles(2, c)); crackle(c, me, lambda: True, 7); A = crab(c, 142, 74, None); A.dir = 'left'
    def go():
        keys.say('heavy: a star under his foot'); keys.tap('heavy'); yield from heavy_(F, me, 2, 3); S0 = (146, 33); keys.stick(0, 1); keys.tap('heavy'); yield from step(F, me, 171, 101, -1, 'lift', None, [(141, 66)], 3, 2.4, 2, star=False, thru={A: (112, 78)}); yield from heavy_(F, me, 4, 4, False); keys.say('heavy again: a rope is hung'); R = Rope(c, F, S0, (165, 102), 3); keys.stick(0); A.stunned = 60; yield from me.play(Key(K['land'], 4, how='both'))
        while A.lift > 0: yield
        keys.stick(-1); keys.tap('light'); yield from step(F, me, 0, None, 1, 'front', A, [(120, 108), (90, 104)], 5, hit=(0, 0, 0, 0), star=False, hold=2); keys.stick(1); keys.say('light: who goes in comes back'); yield from into(me, A, R, 26, 6, 5); yield from held_leg(me); yield from back_(F, me, A, R, me.x + 24, 9); yield from met(me, A, (me.x + 25, A.y), 3.4)
        yield from upright(me, 4, 1); yield from me.settle(4)
        while A.lift > 0: yield
        yield from kick_(me, A, 8); keys.say('again, and his leg stays down'); yield from into(me, A, R, 26, 6, 3); yield from upright(me, 3, 0); keys.stick(0); yield from back_(F, me, A, R, me.x + 16, 9, 6); A.grip = None; A.turn = 0; A.hit(.5, 0, 1.6, 20, 0, size=1); R.dead = c.t; keys.say('it hits him, the rope is dead'); hitburst(c, me.x + 6, me.y - 9, 20, 180, 4)
        yield from felled(F, me, -20, 7); yield from me.settle(5); yield from me.stand(60)
    return c.film(go(), n=160)
def fight():
    random.seed(6); c = Air(seed=43); F = Field(c); F.life = 500; me = Lad(c, 142, 32, 3, Soles(3, c)); crackle(c, me, lambda: True, 5, 2); A = crab(c, 146, 74, None); A.dir = 'left'; B = crab(c, -6, 76, lambda: (52, 76), .9); C = crab(c, -30, 92, lambda: (82, 86), 1.15); G = big(c, 116, 140, lambda: (140, 100), .5)
    def go():
        keys.say('heavy, heavy: a rope'); keys.tap('heavy'); yield from heavy_(F, me, 2, 3); S0 = (148, 33); keys.stick(0, 1); keys.tap('heavy'); yield from step(F, me, 175, 102, -1, 'lift', None, [(146, 66)], 3, 2.4, 2, star=False, thru={A: (116, 78)}); yield from heavy_(F, me, 4, 4, False); R = Rope(c, F, S0, (169, 103), 3); A.stunned = 60; keys.stick(-1); yield from me.play(Key(K['land'], 3, how='both'))
        keys.tap('light'); yield from step(F, me, 0, None, 1, 'front', A, [(124, 108), (94, 104)], 5, hit=(0, 0, 0, 0), star=False, hold=2); keys.stick(1); keys.say('light: kick one into it'); yield from into(me, A, R, 28, 6, 7); yield from held_leg(me); yield from back_(F, me, A, R, me.x + 24, 13); B.way = lambda: (me.x - 46, 76); yield from met(me, A, (B.x, B.y), 4.4)
        A.vx = -abs(A.vx) if A.x > B.x else A.vx; yield from upright(me, 4, 0)
        while A.lift > 3 and abs(A.x - B.x) > 13: yield
        A.hit(.8, 0, 2, 40, 12); B.way = None; B.hit(-1.0, 0, 3.6, 40, -20, size=1.8); hitburst(c, B.x, B.y - 8, 28, 180, 11); c.shake(4); yield from me.settle(4); gone(A, 1.5, 7); me.dir = 'left'
        keys.say('and a rope on this side'); keys.stick(-1, -1); keys.tap('heavy'); yield from step(F, me, 66, 33, -1, 'lift', None, [(96, 52), (84, 34)], 12, 2.4, 1, star=False); yield from heavy_(F, me, 13, 3, False); gone(B, 1.4, 7); keys.stick(0, 1); keys.tap('heavy'); yield from step(F, me, 50, 103, -1, 'lift', None, [(56, 60), (50, 80)], 14, 2.4, 2, star=False); yield from heavy_(F, me, 15, 3, False); R2 = Rope(c, F, (60, 34), (44, 104), 8); yield from me.play(Key(K['land'], 2))
        keys.stick(1, -1); keys.tap('light'); yield from step(F, me, 0, None, -1, 'front', C, [(84, 96), (104, 92)], 16, hit=(0, 0, 0, 0), star=False, hold=2); keys.stick(-1); yield from into(me, C, R2, 24, 6, 4); yield from upright(me, 3, 0); me.dir = 'right'; keys.stick(1); keys.say('he looks away, his leg is down'); yield from me.stand(3); yield from back_(F, me, C, R2, me.x - 16, 11, 6); C.grip = None; C.turn = 0; C.hit(-.5, 0, 1.6, 26, 0, size=1); R2.dead = c.t; keys.say('it hits him, the rope is dead'); hitburst(c, me.x - 6, me.y - 9, 22, 0, 4)
        me.dir = 'left'; yield from felled(F, me, -10, 6, -99, 100); C.way = lambda: (me.x - 20, me.y); C.speed = .6
        G.way = lambda: (118, 84); G.speed = 1.1; keys.say('two stars, the rope again'); keys.stick(-1, -1); keys.tap('heavy'); yield from step(F, me, 66, 33, -1, 'lift', None, [(110, 40), (84, 34)], 22, 2.4, 1, star=False); yield from heavy_(F, me, 23, 3, False); keys.stick(0, 1); keys.tap('heavy'); yield from step(F, me, 50, 103, -1, 'lift', None, [(56, 60), (50, 80)], 24, 2.4, 2, star=False); yield from heavy_(F, me, 25, 3, False); R3 = Rope(c, F, (60, 34), (44, 104), 9); yield from me.play(Key(K['land'], 2)); gone(C, 1.4, 7) if C.stunned > 0 else None
        keys.stick(1); keys.tap('light'); keys.say('the big one too, on its heels'); yield from step(F, me, 0, None, 1, 'side', G, [(70, 104), (80, 104)], 26, hit=(0, 0, 0, 0), star=False, hold=3); G.stunned = 200; free = []
        def hang():
            yield from into(me, G, R, 14, 6, 0)
            i = 0; x0 = G.x
            while not free: i += 1; G.x = x0 + 1.5 * math.sin(i * .5); G.lean = .2 * math.sin(i * .35); R.snap = 1; R.pull = (G.x + 3 + i % 2, G.y - 14); G.stunned = 30; yield
        h = hang()
        def both(gen):
            for _ in gen: next(h, None); yield
        yield from both(upright(me, 3, 0)); keys.say('heavy held: into his own rope'); keys.press('heavy', 3); keys.stick(-1); yield from both(me.go(54 - me.x, 4.2, run=True)); gone(C, 1.4, 7)
        me.dir = 'right'; x0 = me.x; me.calm = False; deep_ = K['open'].but(lean=.7, sink=-5, feet=((-10, 0), (5, 0)), near=(-9, -12), far=(-7, -6))
        def draw_(i): u = 1 - (1 - min(1, (i + 1) / 20)) ** 2; me.x = lerp(x0, 26, u); R3.pull = (me.x - 5, me.y - 9); R3.snap = i / 7; me.flare = u; me.gust = (.5, .8 * u); keys.stage(min(3, 1 + i // 7)) if i % 7 == 0 else None; c.shake(2) if i % 7 == 0 else None; me.tremble = i > 12; c.want = .5 * u
        yield from both(me.keep(23, deep_, draw_)); c.want = 0; me.tremble = 0; keys.let('heavy'); keys.stick(1); keys.say('and he is the bolt'); X0, Y0 = me.x, me.y - 9; R3.let(-22); F.shine([(X0, me.y), (190, me.y)], 50, 1.2, 26, True); darkman(me); me.p = P['arrow'].but(head=(2, 0)); Y1 = G.y; y0 = me.y; me.y = Y1; free.append(1)
        def g(a, k): X = me.x - 6; light(a, c.lit, tree(crooked(X0 - 8, Y0, X, Y1 - 9, 34, .9, 3 + k // 2), 7.5 * (1 if k < 6 else .6), 1.8, 4 + k // 2, .6, .22), 'heavy', 0, 3 + k // 2, max(0, (k - 6) / 9))
        c.lay(g, 15, back=True); me.x = 84; yield; me.x = G.x - 16; bones(G); G.flash = 0; G.stunned = 60; c.white(3, 4); c.shake(10); hitburst(c, G.x, G.y - 13, 46, 0, 21, 'heavy', 2.6, 6, 330, back=True); yield; me.x = G.x + 14; yield; me.x = 184; yield; yield
        darkman(me, False); me.smear = ''; me.lastx = 183; me.p = K['open']; me.flare = 1; me.gust = (1.6, .8); R.dead = c.t; F.out(100, 999); F.hole(G.x, G.y + 1, 13, 4); c.turf(G.x, G.y, 10, 3)
        def after(i): setattr(G, 'xray', None) if i == 4 else None; G.sq = max(.72, 1 - i * .03); G.lean = -.4; G.shake = i < 10
        yield from me.keep(14, fn=after); G.shake = False; gone(G, 2.2, 14); keys.stick(0); yield from me.play(Key(K['land'], 7, how='both')); me.flare = .3; yield from me.keep(4); me.flare = 0; keys.say('come back here'); yield from me.settle(8); yield from me.stand(70)
    return c.film(go(), n=274)
SCENES = {'b_rule': rule, 'b_fight': fight}
