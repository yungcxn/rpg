# wings.py: chapter 3 of the dragon's weapons: his wings. a the top I whip, b under the wing, c three beats up. build.py wings
from wings_parts import *
tap, say, press, stage, let, stick = strip.tap, strip.say, strip.press, strip.stage, strip.let, strip.stick
def stage_(L, x=52, y=82, dir='right'): c = Stage(); me = Drake(c, x, y, L, dir); c.each.append(swath(me, ('uuw', 'ouw', 'sow')[L - 1])); me.kept = []; airy(c, L); plunge(c, me); return c, me
def foes(c, *P): return [Foe(c, x, y, big=len(b) > 0) for x, y, *b in P]
def hunt(me, *F, speed=.45, off=22):                                     # they walk at him, each to its own side of him
    for i, f in enumerate(F): f.speed = speed; f.way = lambda f=f, i=i: (me.x + (off + 9 * (i % 2)) * (1 if f.x > me.x else -1), me.y + (f.y - me.y) * .9)
def arms(L):
    c, me = stage_(L, 78, 84)
    def g():
        say(('frayed wings, dust in every beat', 'a hook at each wrist, holes that glimmer', 'broad blades, ember veins, the grass lies flat')[L - 1]); yield from me.stand(10); yield from me.play(K(dict(up=.35, low=.2, chest=(-1, 3), head=(-3, 4), hip=(0, 2), tail=.1, hot=1), 7, how='both'), K(dict(fly=1, beat=.8, trail=-.1, chest=(1, -2), head=(2, -6), hip=(0, 2), tail=.9, mane=.5, grin=1, hot=2, glow=1.3), 7, how='both')); c.puff_dust(me.x - 30, 85, 6 + L, -2, L); c.puff_dust(me.x + 24, 86, 4 + L, 2, L)
        yield from me.play(K(dict(fly=1, beat=.6, trail=.1, chest=(1, -1), head=(2, -5), hip=(0, 2), tail=1, mane=.6, grin=1, hot=2, glow=1.6), 14, how='both')); L > 1 and gust(c, me.x + 20, 84, 'right', 26 + 8 * L, L); L == 3 and gust(c, me.x - 20, 84, 'left', 40, L)
        yield from me.play(K(dict(sweep=.8, fsweep=.8, low=.3, chest=(3, 2), head=(3, 3), hip=(1, 0), tail=.6, hot=1.6, glow=.8), 3)); yield from me.settle(9)
        yield from me.go(30); yield from me.turn('left', 3); yield from me.go(-30, run=True); yield from me.turn('right', 3); yield from me.stand(8)
    return film(c, g())
# a -------------------------------------------------------------------------------------------------
def raised(me, D, most=3, text='', at=36):
    def do(): gust(me.c, me.x + 24 * me.f, me.y, me.dir, at - 16, me.level); D.append(Devil(me.c, me.x + at * me.f, me.y, me.level, most))
    tap('light'); text and say(text); yield from beat(me, do)
def whips(me, d, text='', v=5.2, wind=6):
    def do(): gust(me.c, me.x + 26 * me.f, me.y, me.dir, max(16, abs(d.x - me.x) - 14), me.level); d.whip(me.f, (d.y - me.y) * .02, v)
    tap('light'); text and say(text); yield from beat(me, do, wind)
def follow(me, d, far=44):
    need = d.x + d.vx * 8 - me.f * far - me.x
    if need * me.f > 4: stick(me.f); yield from me.go(need, run=abs(need) > 34, turn=False); stick()
def a_rule(L):
    c, me = stage_(L); a, = foes(c, (136, 82)); D = []; hunt(me, a, speed=.25)
    def g():
        yield from enter(c, a, n=18); yield from raised(me, D, 2, 'a beat raises a dust devil'); yield from me.stand(8); yield from whips(me, D[0], 'beaten again it grows and goes'); yield from me.stand(12); say('it carries the foe'); yield from me.stand(30); say('nobody beats it: it falls to a heap')
        while D[0].alive: yield
        a.stunned = 24; yield from me.stand(10)
    return film(c, g())
def a_light(L):
    c, me = stage_(L, 36); D = []
    if L == 1:
        F = foes(c, (112, 84), (150, 79)); hunt(me, *F, speed=.3)
        def g():
            yield from enter(c, *F, n=18); yield from raised(me, D, 2, 'light: a small devil stands up'); yield from whips(me, D[0], 'light again: off it goes'); yield from follow(me, D[0], 34); yield from whips(me, D[0], 'the last beat throws it on', 2.4); yield from me.stand(14); D[0].power = 24; say('no beat: it staggers, it falls')
            while D[0].alive: yield
            yield from me.stand(4)
    elif L == 2:
        F = foes(c, (92, 86), (124, 78), (156, 90)); hunt(me, *F, speed=.35)
        def g():
            yield from enter(c, *F, n=18); yield from raised(me, D, 3, 'light: a devil stands up'); yield from whips(me, D[0], 'light: a size bigger', 3.0); yield from follow(me, D[0]); yield from whips(me, D[0], 'light: the third size', 2.2); yield from follow(me, D[0], 48); d = D[0]; d.fan = True; d.vx = 0; press('light'); say('light held: it stays and draws them in')
            def draw(i):
                for f in F:
                    if not f.grip and not f.hidden: f.x += 1.1 if f.x < d.x else -1.1; f.y += (d.y - f.y) * .05
            yield from fan(me, 30, draw); let('light'); d.fan = False; me.dir = 'right'; yield from whips(me, d, 'one more: off with all of them', 10, 5)
            while d.x < 236: d.power = 60; yield
            for e in d.ride: e[0].hidden = True
            d.alive = False; d.gone = 0; yield from me.stand(2)
    else:
        F = foes(c, (112, 84), (150, 78), (22, 90), (8, 78)); hunt(me, *F, speed=.3); me.x = 62
        def g():
            yield from enter(c, *F, n=18); yield from raised(me, D, 3, 'light: a devil stands up', 30); yield from whips(me, D[0], 'light: a size bigger', 1.6, 5); yield from whips(me, D[0], 'light: the third size burns', 2.0, 5); d = D[0]; stick(1, 1); say('round it, to its other side'); yield from me.go(26, 17, run=True); stick(1, 0); yield from me.go(d.x + 34 - me.x, 0, run=True); stick(0, -1); yield from me.go(0, d.y + 1 - me.y, turn=False); stick(); me.dir = 'left'; yield from whips(me, d, 'light: and back over the others', 7.4, 5); yield from me.stand(12); say('and there it bursts'); d.boom = True; d.power = min(d.power, 5)
            while d.alive: yield
            yield from me.stand(2)
    return film(c, g())
def clap(me, d, text):                                                            # both wings come down on it, flat
    c = me.c; tap('heavy'); say(text); yield from me.play(K(dict(up=1, chest=(-4, -4), head=(-4, -6), hip=(-2, 3), tail=.2, grin=1, hot=1.6), 8, how='both')); me.smear_on(); yield from me.play(K(dict(up=.3, sweep=.7, fsweep=.7, chest=(3, 2), head=(3, 2), tail=.9, grin=1, hot=2, glow=1), 1, 5, 'line'), K(dict(low=1, fsweep=.4, chest=(5, 6), head=(5, 7), hip=(1, -1), tail=1, grin=1, hot=2, glow=1.2), 2, 5, 'line'))
    if d and d.alive:
        s = d.size; hot = 2 if d.hot else 0; x, y = d.x, d.y; d.clap(me.f); splash(c, x + 4 * me.f, y, 22 + 9 * s, 8 + 6 * s, hot, 18, clear=6); c.thud(x, y, .6 + .3 * s); burnt(c, x, y + 1, 9 + 4 * s); c.stop = 2 + (s > 2)
        for f in c.foes:
            if abs(f.x - x) < 24 + 9 * s and abs(f.y - y) < 18 and not f.hidden and f.lift < 4: w = 1 if f.x > me.x else -1; f.hit(5 * w, 0, 1.6, 20, size=1.5); f.big or c.go(falls(c, f))
    else:
        gust(c, me.x + 20 * me.f, me.y, me.dir, 40, me.level)
        for f in ahead(c, 62): f.hit(3.4 * me.f, 0, .8, 12, size=.5, scrap=False)
    yield from me.play(K(dict(low=1, fsweep=.4, chest=(5, 6), head=(5, 8), tail=.6, hot=1.6), 4)); me.smear_off(); yield from me.settle(9)
def turned(me, d, stages, F, texts, hot=False, split=False):                                    # the devil comes to him and stands round him
    c = me.c; press('heavy', stages); say(texts[0]); yield from me.play(K(dict(wing=1, chest=(0, 4), head=(-1, 4), hip=(0, 3), tail=.2, hot=1.4), 6, how='both')); d.round = True; d.fan = True; d.vx = d.vy = 0; x0, y0 = d.x, d.y; u = [0]
    d.size = 1
    def each(i, st=1):
        u[0] += 1; q = EASE['both'](min(1, u[0] / 9)); d.x, d.y = lerp(x0, me.x, q), lerp(y0, me.y + 1, q)
        for f in F:
            if not f.grip and not f.hidden and not f.big: f.x += (1.0 + .4 * st) * (1 if f.x < me.x else -1); f.y += (me.y - f.y) * .06; f.stunned = max(f.stunned, 2)
        if i % 7 == 0: c.puff_dust(me.x + random.choice((-1, 1)) * (14 + 5 * st), me.y + 3, 7, random.choice((-2, 2)), me.level, life=13)
    for st in range(1, stages + 1):
        stage(st); d.size = st; d.hot = hot and st == 3; st > 1 and say(texts[min(st - 1, len(texts) - 1)]); yield from whirl(me, 15 if st < stages else 19, 3.4 - .7 * st, 2.9 - .7 * st, lambda i: each(i, st), u0=st)
    let('heavy'); say(texts[-1]); me.dir = 'right'; yield from me.play(K(dict(up=1, chest=(-1, -3), head=(0, -6), hip=(-1, 2), tail=1, grin=1, hot=2, glow=1.5), 2, how='line')); d.out(3.4, 3.2); d.alive = False; d.gone = 2; R = 28 + 7 * stages; two = []
    splash(c, me.x, me.y + 1, R * 1.25, 12 + 6 * stages, 0, 22, clear=30); c.thud(me.x, me.y, 1.2); c.stop = 3; split and setattr(c, 'flash', 1)
    for f in F:
        if not f.hidden and f.lift < 2 and abs(f.x - me.x) < R * 1.25 + 10: f.hit(6 * (1 if f.x > me.x else -1), 0, 1.4, 24, size=1.6); f.big or c.go(falls(c, f))
    if split:
        for w in (-1, 1): e = Devil(c, me.x + 30 * w, me.y + 2 * w, me.level); e.size = 2; e.z = 1.6; e.hot = True; e.power = 21; e.vx = 3.6 * w; e.boom = True; two.append(e)
    yield from me.play(K(dict(fly=1, beat=.7, trail=.1, chest=(1, 0), head=(2, -3), hip=(0, 2), tail=.8, mane=.5, grin=1, hot=2, glow=1), 9))
    if two: say('it splits: two run on without him'); yield from me.play(K(dict(fly=1, beat=.4, trail=.2, chest=(1, 1), head=(2, 0), hip=(0, 2), tail=.6, mane=.3, hot=1.6, glow=.8), 8, how='both'))
    yield from me.settle(9)
    while any(e.alive for e in two): yield
def a_heavy(L):
    c, me = stage_(L, 50); D = []
    if L == 1:
        F = foes(c, (110, 84), (154, 78)); hunt(me, *F, speed=.3)
        def g():
            yield from enter(c, *F, n=18); yield from raised(me, D, 2, 'light, light: a foe rides in it'); yield from whips(me, D[0], '', 4.4, 5); yield from me.stand(5); yield from follow(me, D[0], 36); yield from clap(me, D[0], 'heavy: he claps it flat'); yield from me.stand(12); F[1].hidden or setattr(F[1], 'speed', .7); yield from clap(me, None, 'no devil: only wind'); yield from me.stand(4)
    else:
        F = foes(c, *([(106, 85), (142, 78), (14, 88)] if L == 2 else [(128, 85), (164, 79), (28, 86), (190, 90)])); hunt(me, *F, speed=.35); me.x = 62 if L == 2 else 92
        def g():
            yield from enter(c, *F, n=18); yield from raised(me, D, 3, 'light, light: it is his size now'); yield from whips(me, D[0], '', 1.6, 5)
            if L == 3:
                for f, w in ((F[2], -1), (F[3], 1)): f.way = lambda f=f, w=w: (me.x + 74 * w, f.y); f.speed = .5
            yield from turned(me, D[0], L, F[:3] if L == 2 else F[:2], ('heavy held: he turns himself', 'it stands round him, wider', 'the last stage: it burns')[:L] + (('let go: all of them fly',) if L == 2 else ('let go',)), L == 3, L == 3); yield from me.stand(4)
    return film(c, g())
def a_big(L):
    c, me = stage_(L, 34); B, a, b = foes(c, (116, 82, 1), (90, 91), (146, 76)); D = []; hunt(me, B, a, b, speed=.32)
    def g():
        yield from enter(c, B, a, b, n=18); yield from raised(me, D, 3, 'too big to ride in it'); yield from whips(me, D[0], 'light: it grinds him and he slides', 2.6, 5); yield from follow(me, D[0]); yield from whips(me, D[0], '', 2.4, 5); yield from follow(me, D[0]); yield from whips(me, D[0], 'light: on, before he can stand', 2.0, 5); yield from follow(me, D[0], 38); yield from clap(me, D[0], 'heavy: flat, and the riders with it'); B.wreck(2.6, 20, 1); yield from me.stand(6)
    return film(c, g())
def a_fight(L):
    c, me = stage_(L, 36, 80); F = foes(c, (96, 84), (128, 76), (6, 88)); B = Foe(c, 260, 86, big=True); B.held_ = True; hunt(me, *F, speed=.4); D = []
    def g():
        yield from enter(c, *F, n=16); yield from raised(me, D, 3, 'he raises it'); yield from whips(me, D[0], 'he beats it on', 1.9, 5); yield from follow(me, D[0]); yield from whips(me, D[0], 'it burns', 1.2, 5); d = D[0]; say('one bites him from behind'); F[2].way = lambda: (me.x - 27, me.y + 3); F[2].speed = 1.5
        for i in range(14):
            if abs(F[2].x - me.x) < 31: break
            yield
        me.struck(1); yield from me.stand(5); say('he glides past it, to its other side'); stick(1); d.fan = True; F[2].speed = .5; yield from me.glide(); stick(); d.fan = False; yield from me.turn('left', 2); yield from whips(me, d, 'and beats it back over them', 3.6, 5); d.power = 80; stick(-1); yield from me.go(84 - me.x, run=True); stick(); B.x = 214; B.held_ = False; hunt(me, B, speed=1.2, off=34)
        B.way = lambda: (me.x + 66, 86); yield from turned(me, d, 3, F, ('heavy held: the devil and he are one', 'wider', 'it burns', 'let go'), True, True)
    return film(c, g())
# b -------------------------------------------------------------------------------------------------
def reach_(me, r=52, dy=12): return lambda: ahead(me.c, r, dy)
def blow_on(me, f, n=9):                                                             # a foe steps in and strikes the shut wings, is thrown back
    x = f.x; f.held_ = True; to = me.x + (39 + f.w * .4) * me.f
    for i in range(n): f.steps += 1; f.x = lerp(x, to, EASE['into']((i + 1) / n)); yield
def gated(me, stages, blows, texts):
    c = me.c; press('light'); say(texts[0]); yield from me.play(K(dict(gate=1, chest=(-1, 1), head=(-6, 1), hip=(-1, 2), tail=.3), 6, how='both')); n = 0
    for f in blows:
        yield from blow_on(me, f); n = min(3, n + 1); me.jolt = 1.5; f.hit(2.6 * me.f, 0, 1.2, 18, size=.8); f.held_ = False; c.burst('ember', me.x + 32 * me.f, me.y, 12, 8, 2.4, 0 if me.f > 0 else 180, 90, life=16); c.jolt = 2; n < 4 and say(texts[min(n, len(texts) - 1)]); yield from me.play(K(dict(gate=1, chest=(-4, 2), head=(-8, 2), hip=(-3, 2), tail=.6, heat=n + .4, hot=1), 2, -2), K(dict(gate=1, chest=(-1, 1), head=(-6, 1), hip=(-1, 2), tail=.3, heat=n), 6, 1))
    me.gaps = n; let('light')
def b_rule(L):
    c, me = stage_(L, 62); a, = foes(c, (118, 82)); hunt(me, a, speed=.5, off=28)
    def g():
        yield from enter(c, a, n=18); yield from wait(14); tap('light'); say('a hook drags him in'); yield from hook(me, 'near', reach_(me)); yield from me.settle(5); tap('heavy'); say('the wings close. it is dark'); yield from shut(me, reach_(me, 46)); yield from throb(me, 30, 1.5); say('they open'); yield from thrown_open(me); yield from me.stand(12)
        tap('heavy'); say('nobody there: he hugs air'); yield from shut(me, lambda: []); yield from me.play(K(dict(wrap=1, chest=(3, 3), head=(-3, 6), tail=.3), 9)); yield from me.settle(12); yield from me.stand(6)
    return film(c, g())
def b_light(L):
    c, me = stage_(L, 58)
    F = foes(c, (112, 84), *([(150, 78)] if L > 1 else []), *([(168, 90)] if L > 2 else [])); hunt(me, *F, speed=.55, off=34)
    def g():
        yield from enter(c, *F, n=18); yield from wait(12); tap('light'); say('light: the near hook pulls'); yield from hook(me, 'near', reach_(me, 54)); tap('light'); say('light: the far hook pulls'); yield from hook(me, 'far', reach_(me, 54)); tap('light'); say('light: both, and away with him'); yield from hook(me, 'both', reach_(me, 54), last=True); yield from me.settle(8); yield from me.stand(12)
        yield from gated(me, 0, [F[i % len(F)] for i in range(L)], ('light held: the gate is shut', 'a blow lights the first gap', 'the second gap', 'all three gaps are lit')); 
        if L == 3: say('opened: the heat goes out ahead'); me.kept = []; yield from thrown_open(me, 44); [f.wreck(2, way=1) for f in ahead(c, 60, 16)]
        else: say('he opens, the heat is still in him'); yield from me.play(K(dict(wing=.8, chest=(0, 0), head=(0, -2), hot=2, glow=1.5), 6)); yield from me.settle(8)
        yield from me.stand(16 if L < 3 else 2)
    return film(c, g())
def late_one(me):                                                                    # who comes after the blast walks into what it left
    yield; f = Foe(me.c, 214, 84); f.speed = 3; f.way = lambda: (me.x + 34, 84); me.c.late_ = f
def burns_on(me):
    say('a strip of grass burns on, a late one walks in'); n = 0
    while not me.c.late_.hidden and n < 34: n += 1; yield
    yield from me.stand(2)
def b_heavy(L):
    c, me = stage_(L, 54)
    F = foes(c, (104, 84), *([(140, 78)] if L > 1 else [(160, 80)]), *([(126, 91)] if L > 2 else [])); hunt(me, *F, speed=.5, off=30)
    def g():
        yield from enter(c, *F, n=16); yield from wait(4)
        if L == 1:
            tap('light'); say('a hook, and he stands close'); yield from hook(me, 'near', reach_(me)); tap('heavy'); say('heavy: the wings close round him'); yield from shut(me, reach_(me, 44)); yield from throb(me, 22, 1.4); say('thrown open'); yield from thrown_open(me); yield from me.stand(2)
            press('heavy', 1); say('heavy held: longer, hotter'); F[1].speed = 2.4; yield from wait(2); yield from shut(me, reach_(me, 56)); yield from throb(me, 20, 1); stage(1); yield from throb(me, 20, 2); let('heavy'); say('let go: a breath of heat'); yield from thrown_open(me, 30, high=18); yield from me.stand(2); return
        yield from gated(me, 0, [F[0], F[1 % len(F)], F[2 % len(F)]][:L], ('the gate takes their blows', 'one gap', 'two gaps lit', 'three gaps lit')); yield from me.settle(4)
        for f in F: f.held_ = False; f.stunned = 0; f.speed = 1.2
        yield from wait(3); tap('light'); yield from hook(me, 'both', reach_(me, 72, 18), 4.6); press('heavy', L); say(('', 'heavy held: shut, with the heat in it', 'heavy held: three of them, shut in')[L - 1]); yield from shut(me, lambda: reach_(me, 66, 18)()[:L]); yield from throb(me, 6, 1)
        for st in range(1, L + 1): stage(st); st == L and say(('', 'the gaps glow, a stage a glow', 'no sound. it only shakes')[L - 1]); yield from throb(me, 9 if st < L else 18, st + .6)
        let('heavy'); say('let go: he throws them open'); L == 3 and c.go(after(5, iter([setattr(c, 'stop', 3)]))); L == 3 and (c.go(after(9, iter_(lambda: wingprint(c, me)))), c.go(late_one(me))); yield from thrown_open(me, (0, 60, 92)[L - 1], hold=10, high=(0, 26, 36)[L - 1]); [f.wreck(2.4, way=1) for f in ahead(c, 80, 16)]; yield from burns_on(me) if L == 3 else me.stand(4)
    return film(c, g())
def b_big(L):
    c, me = stage_(L, 52); B, a = foes(c, (124, 82, 1), (164, 78)); hunt(me, B, a, speed=.5, off=40)
    def g():
        yield from enter(c, B, a, n=18); yield from gated(me, 0, [B, B], ('the gate holds the big one too', 'his blow lights a gap', 'and the next one')); yield from me.settle(4); B.held_ = False; B.stunned = 8; yield from wait(4); press('heavy', 2); say('heavy held: only his front fits in'); x = B.x; yield from me.play(K(dict(up=1, chest=(-3, -2), head=(-3, -5), hip=(-2, 2), tail=.4, grin=1, hot=1.4), 6, max(0, x - me.x - 46), 'both'))
        yield from me.play(K(dict(wrap=1, chest=(4, 3), head=(-3, 7), hip=(1, 1), tail=1), 4, 6)); B.held_ = True; B.hit(0, 0, 0, 90, size=1.4); c.jolt = 3; B.shake = True; me.kept = []; yield from throb(me, 14, 1.4); stage(1); say('his next blow is held shut'); B.flash = 2; yield from throb(me, 14, 2.2); stage(2); B.flash = 2; yield from throb(me, 18, 3.4); B.shake = False; let('heavy'); say('let go: both blows back into him'); yield from thrown_open(me, 54); B.wreck(3, 22, 1); [f.wreck(2, way=1) for f in ahead(c, 70)]; yield from me.stand(6)
    return film(c, g())
def b_fight(L):
    c, me = stage_(L, 62); F = foes(c, (112, 86), (150, 80), (20, 84)); B = Foe(c, 260, 84, big=True); B.held_ = True; hunt(me, *F, speed=.6, off=32)
    def g():
        yield from enter(c, *F, n=16); tap('light'); say('hook, hook'); yield from hook(me, 'near', reach_(me, 56)); tap('light'); yield from hook(me, 'far', reach_(me, 56)); yield from me.settle(4); yield from me.turn('left', 2); tap('heavy'); say('the one behind him: shut in'); stick(-1); yield from shut(me, reach_(me, 56)); stick(); yield from throb(me, 18, 1.5); yield from thrown_open(me, hold=3); yield from me.turn('right', 2)
        B.held_ = False; B.x = 214; B.speed = 1.6; B.way = lambda: (me.x + 60, 84); yield from gated(me, 0, [F[0], F[1]], ('light held: the gate', 'a blow, a gap', 'a blow, a gap')); B.held_ = False; press('light'); yield from blow_on(me, B, 12); B.hit(3, 0, 0, 16); B.held_ = False; me.jolt = 3; c.jolt = 4; say('the big one lights the third'); yield from me.play(K(dict(gate=1, chest=(-5, 3), head=(-8, 3), hip=(-4, 3), tail=.7, heat=3.4, hot=2), 3, -5), K(dict(gate=1, chest=(-1, 1), head=(-6, 1), tail=.3, heat=3), 5)); let('light')
        for f in F: f.stunned = 0; f.speed = 1.5
        press('heavy', 3); say('heavy held: come here, all of you'); yield from shut(me, lambda: [f for f in ahead(c, 62, 18) if not f.big]); 
        for st in (1, 2, 3): stage(st); yield from throb(me, 12 if st < 3 else 18, st + .8)
        let('heavy'); say('let go'); c.go(after(5, iter([setattr(c, 'stop', 3)]))); c.go(after(9, iter_(lambda: wingprint(c, me)))); yield from thrown_open(me, 92, hold=9, high=36); yield from me.stand(2)
    return film(c, g())
# c -------------------------------------------------------------------------------------------------
def rises(me, step, text=''): tap('light'); text and say(text); yield from climb(me, step)
def c_rule(L):
    c, me = stage_(L, 90, 93); a, = foes(c, (124, 94)); hunt(me, a, speed=.6, off=8); aloft_shadow(me)
    def g():
        yield from enter(c, a, n=16); yield from wait(8); yield from rises(me, 1, 'one beat, one step up'); yield from hover(me, 12, 1); yield from rises(me, 2, 'his shadow is what he will hit'); a.speed = 1.3; yield from hover(me, 30, 2); tap('heavy'); say('heavy: he drops'); yield from drop(me, 2); yield from me.settle(8); yield from me.stand(10); tap('heavy'); say('from the ground: a short stamp'); yield from me.play(K(dict(chest=(-2, -4), head=(-2, -4), wing=.6, fn=(3, 6), ff=(3, 6)), 7, how='both'), K(dict(chest=(2, 4), head=(2, 5), wing=-.2, fn=(3, 0), ff=(3, 0)), 2)); crush(me, 0, 0); yield from me.settle(8); yield from me.stand(4)
    return film(c, g())
def c_light(L):
    c, me = stage_(L, 86, 93); F = foes(c, (118, 94), *([(52, 90)] if L > 1 else []), *([(148, 100)] if L > 2 else [])); hunt(me, *F, speed=.5, off=12); aloft_shadow(me); top = (2, 3, 3)[L - 1]
    def g():
        yield from enter(c, *F, n=16); yield from wait(6); yield from rises(me, 1, 'light: a beat, a step up'); yield from hover(me, 6, 1); yield from rises(me, 2, 'light: he presses them outward'); yield from hover(me, 5, 2)
        if top == 3: yield from rises(me, 3, 'light: the third step'); 
        for f in F: f.speed = 1.1
        press('light'); say('light held: he hangs, they cannot reach'); stick(1); yield from hover(me, 34 if L < 3 else 26, top, 30 if L < 3 else 40); stick(-1 if L > 1 else 0)
        if L > 1: yield from hover(me, 40, top, -44 if L == 2 else -56, 6)
        stick(); let('light')
        if L == 3: say('his shadow leaves embers where it was'); [smoulder(c, me.x + x, me.y + 1, i) for i, x in enumerate((22, 43, 62))]
        else: say('let go: he comes down softly')
        for i in range(10): me.m['lift'] = lerp(top * STEP, 0, EASE['both']((i + 1) / 10)); me.m['beat'] = -.6 * math.sin(i * .6); yield
        for f in c.foes:
            if not f.hidden and abs(f.x - me.x) < 46 and abs(f.y - me.y) < 20: f.hit(3.6 * (1 if f.x >= me.x else -1), 0, 1.2, 18, size=.6)
        splash(c, me.x, me.y + 1, 36, 9, 0, 12); yield from me.settle(8); yield from me.stand(4)
    return film(c, g())
def smoulder(c, x, y, i=0):                                                           # embers let fall by his shadow: broken patches, who stands there burns
    def each(px, py, w):
        for f in c.foes:
            if not f.hidden and f.stunned < 6 and abs(f.x - px) < w + 7 and abs(f.y - py) < 8: f.hit(1.5 * (1 if f.x >= px else -1), 0, 1.4, 20, size=1); f.big or c.go(falls(c, f))
    patches(c, [(x, y + (2, -3, 4)[i % 3], (5, 3, 6)[i % 3], (.9, .5, 1.2)[i % 3], 2 * i), (x + (9, 7, 11)[i % 3], y + (-2, 3, 1)[i % 3], (2, 4, 2)[i % 3], (.5, .8, .6)[i % 3], 3 + 2 * i)], 9, 30, each)
def c_heavy(L):
    c, me = stage_(L, 78, 93); F = foes(c, (112, 94), *([(150, 90)] if L < 3 else [(134, 88), (30, 98)])); hunt(me, *F, speed=.6, off=6); aloft_shadow(me)
    def g():
        yield from enter(c, *F, n=16); yield from rises(me, 1, 'two beats, two steps'); yield from hover(me, 4, 1); yield from rises(me, 2); F[0].speed = 1.8; yield from hover(me, 16 if L == 1 else 10, 2)
        if L == 1: tap('heavy'); say('heavy: he drops on them'); yield from drop(me, 2); yield from me.settle(8); yield from rises(me, 1, 'one step only'); F[1].speed = 2.2; yield from hover(me, 22, 1); tap('heavy'); say('is a smaller blow'); yield from drop(me, 1); yield from me.settle(8); yield from me.stand(2); return
        yield from rises(me, 3, 'the third step'); yield from hover(me, 3, 3); press('heavy', L); say('heavy held: out of the view'); yield from vanish(me, 3); me.hidden = True
        T = [F[1]] if L == 2 else [F[1], F[2]]; ax = [me.x, me.y]; me.aim = tuple(ax); say('only his shadow, the stick moves it')
        def seek(f, n, st):
            stage(st); me.dark = st > 1; stick(1 if f.x > ax[0] else -1)
            for i in range(n): ax[0] += max(-3.2, min(3.2, (f.x - ax[0]) * .25)); ax[1] += (f.y - ax[1]) * .12; me.aim = tuple(ax); yield
            stick()
        for st in range(1, L + 1): me.strike = (40, 33, 26)[st - 1]; yield from seek(T[0], 11, st)
        me.hidden = False; let('heavy'); say('let go: he falls, wings shut'); me.dir = 'right'; yield from dive(me, ax[0], ax[1], 2 if L == 3 else 0)
        if L == 3:
            say('who he lands on throws him up again'); yield from me.play(K(dict(fly=1, beat=1, chest=(0, 2), hip=(0, 2), lift=0, hot=2), 4)); me.dir = 'left'; me.strike = 29; stick(-1); x = me.x; to = T[1].x
            T[1].speed = .4; yield from climb(me, 3, False, 2); yield from hover(me, 12, 3, to - me.x, T[1].y - me.y); stick(); tap('heavy'); yield from drop(me, 3, 1)
        yield from me.settle(9); yield from me.stand(2)
    return film(c, g())
def c_big(L):
    c, me = stage_(L, 70, 93); B, a = foes(c, (124, 94, 1), (160, 88)); hunt(me, B, a, speed=.55, off=8); aloft_shadow(me)
    def g():
        yield from enter(c, B, a, n=16); yield from rises(me, 1, 'the big one still reaches him'); yield from hover(me, 5, 1); yield from rises(me, 2); B.speed = 1.6; yield from hover(me, 14, 2); say('his blow costs a step'); me.struck(-1); c.burst('spark', me.x + 8, me.y, 26, 7, 2.4, 180, 90); yield from me.play(K(dict(fly=1, beat=.4, chest=(-4, 0), head=(-5, -4), tail=1, grin=1, lift=STEP, hot=2), 5, -8)); yield from hover(me, 6, 1); yield from rises(me, 2, 'up again, over him'); yield from hover(me, 5, 2, 12); yield from rises(me, 3); yield from hover(me, 14, 3, B.x - me.x, B.y - me.y - 1); tap('heavy'); say('heavy: three steps, down on him'); yield from drop(me, 3, 0); B.wreck(3, 24); yield from me.settle(9); yield from me.stand(2)
    return film(c, g())
def c_fight(L):
    c, me = stage_(L, 96, 93); F = foes(c, (142, 94), (170, 91), (60, 98)); B = Foe(c, 260, 96, big=True); B.held_ = True; hunt(me, *F, speed=.65, off=10); aloft_shadow(me)
    def g():
        yield from enter(c, *F, n=14); yield from rises(me, 1, 'up'); yield from rises(me, 2); F[0].speed = 1.5; yield from hover(me, 11, 2, 140 - me.x); tap('heavy'); say('and down'); yield from drop(me, 2, 1); B.held_ = False; B.x = 214; B.speed = 1.1; B.way = lambda: (156, 95); yield from me.settle(4); say('he glides out of their ring'); stick(-1); yield from me.turn('left', 2); yield from me.glide(); stick(); yield from me.turn('right', 2)
        yield from rises(me, 1, 'three beats'); yield from rises(me, 2); yield from rises(me, 3); press('heavy', 3); say('heavy held: gone'); yield from vanish(me, 3); me.hidden = True; ax = [me.x, me.y]; live_ = [f for f in F if not f.hidden]; T = min(live_, key=lambda f: abs(f.x - 100)) if live_ else B
        for st in (1, 2, 3):
            stage(st); me.dark = st > 1; me.strike = (40, 34, 28)[st - 1]; stick(1 if T.x > ax[0] else -1)
            for i in range(8): ax[0] += max(-5, min(5, (T.x - ax[0]) * .3)); ax[1] += (T.y - ax[1]) * .15; me.aim = tuple(ax); yield
        stick(); let('heavy'); say('all they saw was his shadow'); me.hidden = False; me.dir = 'right'; c.flash = 1; yield from dive(me, ax[0], ax[1], 2); say('thrown up again, on to the big one'); me.dark = False; yield from climb(me, 3, False, 3); stick(1); yield from hover(me, 12, 3, B.x - 14 - me.x, B.y - me.y - 1); stick(); tap('heavy'); yield from drop(me, 3, 2); B.wreck(3, 24); yield from me.settle(9); yield from me.stand(2)
    return film(c, g())
SCENES = {n: globals()[n] for n in ('arms', 'a_rule', 'a_light', 'a_heavy', 'a_big', 'a_fight', 'b_rule', 'b_light', 'b_heavy', 'b_big', 'b_fight', 'c_rule', 'c_light', 'c_heavy', 'c_big', 'c_fight')}
LEVELS = {**{f'{s}_rule': (1,) for s in 'abc'}, **{f'{s}_big': (2,) for s in 'abc'}, **{f'{s}_fight': (3,) for s in 'abc'}}
