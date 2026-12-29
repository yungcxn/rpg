# w_blow_a.py: Stand Still. the ring in which nothing moves grows as long as he stands, and the blow is as wide as it. a_rule(): a small ring, a wide ring, a step.
# a_fight(): six come; pokes do not break it, a bite does; then the long calm and the one blow, the only whole page of ink.
from w_blow_play import *
def hitting(s, pose, n0=4, back=BACK_, go=2, gust=(.6, .4)): me = s.me; later(s.c, n0 - 2, s.drain); yield from me.play(Key(back, n0, how='both')); me.gust = gust; yield from me.play(Key(pose, 2, go, 'snap'))
WAIT = Pose(sink=0, lean=-.1, near=(-9, -11), far=(8, -8), feet=((-4, 0), (4, 0)), front=(1, 1, 1, 0))      # tall and still, the fist drawn back
SHORT = [WAIT.but(near=(-6, -10)), WAIT.but(near=(-12, -13), lean=-.15), WAIT.but(near=(-13, -18), lean=-.25, feet=((-6, 0), (5, 0)))]
PAGE = BLOW.but(sink=0, lean=.35, near=(16, -11), far=(-9, -8), feet=((-11, 0), (9, 0)))
FISTS = ('.bbbbb.\nnkbkbkk\nnkkkkkk\nkkkkkkk\nkkkkkkk\n.kkkkk.', '.bWbbb.\nnkWkbkk\nnkkWkkk\nkkkkWWk\nkkWWkkW\n.Wkkkk.')
def iron(k):                                         # the fist drawn back, in three stages: black and square | a crack of white light through it | the light stands out of it
    def g(s):
        x, y = (round(q) for q in s._m.handat[0]); n = k(); x += 2 if s.smear or s.p.near[0] > 0 else -2; o = {(x - 3 + i, y - 3 + j): c for j, r in enumerate(FISTS[n > 1].split('\n')) for i, c in enumerate(r) if c != '.'}
        if n > 2:
            for m, (i, j, u, v) in enumerate(((-1, -4, -.25, -1), (4, 1, 1, .15), (-3, 3, -.8, .7), (1, -4, .5, -1))): o.update({(x + round(i + u * q), y + round(j + v * q)): 'W' if q < 4 else 'y' for q in range(4 + (s.c.t // 3 + m) % 4)})
        return o
    return g
def a_rule():
    s = Field(2, 52, 78, 44, r=20); c, me = s.c, s.me; s.top = 66; q = Shy(c, 128, 79); q.way = lambda: (124 + 3 * math.sin(c.t / 7), 79); s.rate = .1
    def hop(q, x): q.stunned = 8; fly_(q, x, 8, 5)
    def go():
        keys.say('his blow is as big as the ring'); yield from me.stand(6); keys.tap('heavy'); yield from hitting(s, BLOW, 5); s.reach(); c.shake(3); yield from me.keep(6); yield from me.settle(6)
        s.at = (me.x, me.y); s.fall = s.pull = None; s.r = 12.0; s.rate = 1.75; keys.say('he stands still: it grows'); yield from me.stand(24); q.held_ = True; yield from me.stand(8)
        keys.tap('heavy'); keys.say('the same blow, a wide ring'); yield from hitting(s, BLOW, 6); s.reach(); c.shake(8); c.stop = 2; struck(c, q, 188, 15, 17, 400); me.flare = .5; yield from me.keep(10); me.flare = 0; yield from me.settle(6)
        p = Shy(c, 264, 79); p.way = lambda: (me.x + max(24, s.r + 14), 79); p.speed = 3.4; s.at = (me.x, me.y); s.fall = s.pull = None; s.r = 12.0; s.rate = 2.4; yield from me.stand(18); keys.say('one step: the ring is gone'); keys.stick(1); s.lose(); yield from me.go(12, 1.5); keys.stick(0); yield from me.stand(1)
        while p.x > me.x + 28: yield
        p.held_ = True
        keys.tap('heavy'); keys.say('now it is only a poke'); yield from hitting(s, BLOW, 5, go=0); p.hit(0, 0, 0, 7, size=.5, scrap=False); p.lean = -.2; p.x += 3; later(c, 6, lambda: setattr(p, 'lean', 0)); yield from me.keep(8); yield from me.settle(6); yield from me.stand(60)
    return c.film(go(), n=168)
def a_fight():
    s = Field(3, 72, 76, 45, r=24); c, me = s.c, s.me; s.top = 40; s.rate = .22; X = me.x
    A = Shy(c, 92, 78); B = Shy(c, 52, 77); B.held_ = True; C = Shy(c, 206, 70, speed=1.3); C.way = lambda: (X + s.r + (4 if c.t > 40 else 60), 77); D = Shy(c, -36, 88, speed=1.1); A.held_ = True
    def go():
        keys.say('light: a poke, the ring stays'); yield from me.stand(3); keys.tap('light'); yield from me.play(Key(READY, 4, how='both'), Key(JAB, 2, 0, 'snap', 'f')); struck(c, A, 134, 12, 11, 330, wait=6); c.shake(2); yield from me.keep(5); yield from me.play(Key(READY, 4, how='both'))
        keys.tap('light'); keys.stick(-1); me.dir = 'left'; yield from me.play(Key(READY, 4, how='both'), Key(JAB, 2, 0, 'snap', 'f')); struck(c, B, 8, 11, 10, 300, -1, 5); c.shake(2); yield from me.keep(5); keys.stick(0); me.dir = 'right'; yield from me.settle(5); me.x = X
        s.rate = .7; yield from me.stand(17); keys.say('heavy: as big as the ring'); keys.tap('heavy'); yield from hitting(s, BLOW, 5, go=0); s.reach(); c.shake(6); c.stop = 2; struck(c, C, 186, 14, 16, 420, seed=8); yield from me.keep(11); D.way = lambda: (X - 27, 77); D.speed = 2.6; yield from me.settle(6)
        s.fall = s.pull = None; s.r = 9.0; s.rate = .8; yield from me.stand(11)
        while D.x < X - 30: yield
        yield from bitten()
        yield from me.settle(8); s.at = (me.x, me.y); s.fall = s.pull = None; s.r = 6.0; s.top = 52; s.rate = .9; keys.say('light held: the fist, drawn back'); keys.press('light', 3); D.way = (X - 22, 77); D.speed = .8; me.dir = 'left'; me.calm = False; st = [0]; me.over = [iron(lambda: st[0])]
        for j in range(3): st[0] = j + 1; D.held_ = j > 0; keys.stage(j + 1); c.shake(j); me.gust = (.4 * j, .3 * j); yield from me.play(Key(SHORT[j], 4, how='both')); yield from me.keep(6, tremble=int(j == 2))
        D.x = X - 22; D.held_ = True; keys.let('light'); me.gust = (.7, .3); yield from me.play(Key(P['cross'].but(sink=0, near=(12, -10)), 2, 0, 'snap', 'n')); struck(c, D, 10, 15, 22, 700, -1, 5, size=1.6); c.shake(6); c.stop = 2; yield from me.keep(7); me.over = []; me.dir = 'right'; yield from me.settle(6); keys.say('again. he does not move'); come(); yield from me.stand(30)
        keys.say('heavy held: he waits'); keys.press('heavy', 3); me.calm = False; yield from me.play(Key(WAIT, 12, how='both')); s.top = 60; s.rate = .3
        def g(i):
            if i % 10 == 0: keys.stage(1 + i // 10)
            me.flare = min(.8, i / 40)
        yield from me.keep(30, fn=g); keys.say('the first one strikes'); L = [q for q in six if q.leaps]
        for q in L: q.held_ = True; q.grip = True; q.stunned = 0
        x0 = [q.x for q in L]
        for i in range(8):
            u = (i + 1) / 8
            for j, q in enumerate(L): w = 1 if q.x > X else -1; q.x = lerp(x0[j], me.x + 23 * w, ease(u)); q.lift = 17 * math.sin(u * 2.45); q.turn = -20 * w * u
            G.x -= .9; G.lean = .3 * u; yield
        yield from me.keep(7); s.drain(); yield; keys.let('heavy'); me.gust = (.6, .4); me.over = [stretched(5)]; yield from me.play(Key(PAGE, 2, 0, 'snap')); s.blow(); T = [(q, q.x, q.lift, 1 if q.x > X else -1) for q in six if q is not G]; gx = G.x
        for q in six: q.hit(0, 0, 0, 200, size=1, scrap=False); q.grip = True; q.flash = 0; q.turn += 40; q.lift += 5
        G.turn = 0; G.lift = 0
        def f(i):
            i == 11 and setattr(me, 'over', []); s.cuts(); G.x = lerp(gx, 183, 1 - (1 - min(1, (i + 1) / 24)) ** 2.4); G.lean = .42 * (1 - i / 40); me.gust = (.8, .1) if i < 8 else (0, 0); me.flare = max(0, .8 - i / 14)
            for j, (q, x, l, w) in enumerate(T): v = 6.5 + 1.7 * j; q.x = x + w * v * (i + 1); q.lift = l + (9 + 3 * (j % 2)) * math.sin(min(1, i / 16) * 2.2) * 1.4; q.turn += 31 * w; q.hidden = not -16 < q.x < 224
        yield from me.keep(27, fn=f); keys.say(''); yield from me.keep(12); G.lean = .3; yield from me.keep(4); fall(); yield from me.keep(16); keys.say('he had not moved until then'); yield from me.settle(10); yield from me.stand(100)
    def bitten():
        x = D.x; D.grip = True; D.held_ = True
        for i in range(6): u = (i + 1) / 6; D.x = lerp(x, X - 14, u); D.lift = 9 * math.sin(u * 2.7); D.turn = 16 * u; yield
        keys.say('bitten: the ring is gone'); me.flash = 3; s.lose(); c.shake(5); c.stop = 2; me.gust = (1.2, .3); yield from me.play(Key(HURT.but(lean=.5, near=(5, -10), far=(8, -6)), 3, 7)); fly_(D, X - 42, 9, 7, -16); D.held_ = False; D.way = lambda: (X - s.r - 18 + 3 * math.sin(c.t / 6), 80); D.speed = .8; yield from me.keep(7)
    six = []; G = None
    def come():
        nonlocal G
        for j, (x, y, w, sp, lp) in enumerate(((222, 38, 1, 1.6, 0), (228, 108, 1, 1.5, 0), (224, 72, 1, 1.9, 1), (-36, 54, -1, 1.5, 0))): q = Shy(c, x, y, speed=sp); q.leaps = lp; q.way = lambda q=q, y=y, w=w, j=j: (me.x + w * (s.r + 15 + 9 * (j % 2) + 4 * math.sin(c.t / 7 + j * 2)), lerp(y, me.y, .2)); six.append(q)
        G = Shy(c, 240, 86, True, speed=1.2); G.leaps = 0; G.way = lambda: (max(150, me.x + s.r + 50) + 3 * math.sin(c.t / 11), 82); six.append(G)
    def fall():
        def g():
            for i in range(11): G.turn = 84 * (i / 10) ** 2.4; G.lift = 0; yield
            c.shake(3); c.dust(G.x + 12, G.y, 7, 1); c.dust(G.x - 8, G.y, 5, -1); spent(c, G, 1, 6)
        c.scripts.append(g())
    def after(a, t):
        if s.e >= 0: x, y = s.at; k = min(1, s.e / 14); laid(a, lambda X_: min(40, 3 + max(0, X_ - x - 12) ** .8 * 1.05), x + 12, W + 4, y - 3, 5, lips=9); groove(a, x + 66, 176, G.y - 5, 4.2, 4, k); groove(a, x + 60, 186, G.y + 4, 5.2, 9, k); heap(a, 194, G.y + 4, 3, 4) if k == 1 else None
    s.marks.append(after); return c.film(go(), n=354)
