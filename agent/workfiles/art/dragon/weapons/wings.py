# wings.py: chapter 3 of the dragon's weapons: his wings. a the top I whip, b under the wing, c three beats up. build.py wings
from wings_parts import *
tap, say, press, stage, let, stick = strip.tap, strip.say, strip.press, strip.stage, strip.let, strip.stick
def stage_(L, x=52, y=82, dir='right'): c = Stage(); me = Drake(c, x, y, L, dir); c.each.append(swath(me, ('rww', 'orw', 'sor')[L - 1])); me.kept = []; return c, me
def foes(c, *P): return [Foe(c, x, y, big=len(b) > 0) for x, y, *b in P]
def hunt(me, *F, speed=.45, off=22):                                     # they walk at him, each to its own side of him
    for i, f in enumerate(F): f.speed = speed; f.way = lambda f=f, i=i: (me.x + (off + 9 * (i % 2)) * (1 if f.x > me.x else -1), me.y + (f.y - me.y) * .9)
def arms(L):
    c, me = stage_(L, 78, 84)
    def g():
        yield from me.stand(18); yield from me.play(K(dict(wing=.8, chest=(0, -1), head=(-1, -2), flap=-2, hot=1), 9, how='both'), K(dict(wing=.95, chest=(0, 1), head=(1, 1), flap=2, hot=1.6, glow=.6), 5)); c.puff_dust(me.x - 12, 84, 6 + 2 * L, -1, L); L == 3 and pressed(c, me.x - 8, 84, 180, 34, 11, spread=60)
        yield from me.settle(9); yield from me.go(38); yield from me.turn('left', 3); yield from me.stand(6); yield from me.go(-38, run=True); yield from me.turn('right', 3); yield from me.stand(16)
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
        yield from enter(c, a, n=18); yield from raised(me, D, 2, 'a beat raises a dust devil'); yield from me.stand(8); yield from whips(me, D[0], 'beaten again it grows and goes'); yield from me.stand(18); say('it carries the foe'); yield from me.stand(26); say('nobody beats it: it falls to a heap')
        while D[0].alive: yield
        a.stunned = 24; yield from me.stand(26)
    return film(c, g())
def a_light(L):
    c, me = stage_(L, 36); D = []
    if L == 1:
        F = foes(c, (112, 84), (150, 79)); hunt(me, *F, speed=.3)
        def g():
            yield from enter(c, *F, n=18); yield from raised(me, D, 2, 'light: a small devil stands up'); yield from whips(me, D[0], 'light again: off it goes'); yield from follow(me, D[0], 34); yield from whips(me, D[0], 'the last beat throws it on', 4.4); yield from me.stand(14); D[0].power = 24; say('no beat: it staggers, it falls')
            while D[0].alive: yield
            yield from me.stand(16)
    elif L == 2:
        F = foes(c, (92, 86), (124, 78), (156, 90)); hunt(me, *F, speed=.35)
        def g():
            yield from enter(c, *F, n=18); yield from raised(me, D, 3, 'light: a devil stands up'); yield from whips(me, D[0], 'light: a size bigger', 3.0); yield from follow(me, D[0]); yield from whips(me, D[0], 'light: the third size', 2.2); yield from follow(me, D[0], 48); d = D[0]; d.fan = True; d.vx = 0; press('light'); say('light held: it stays and draws them in')
            def draw(i):
                for f in F:
                    if not f.grip and not f.hidden: f.x += 1.1 if f.x < d.x else -1.1; f.y += (d.y - f.y) * .05
            yield from fan(me, 34, draw); let('light'); say('let go: it drops who rides'); d.fan = False; d.power = 14; yield from me.settle(8)
            while d.alive: yield
            yield from me.stand(20)
    else:
        F = foes(c, (112, 84), (150, 78), (22, 90), (8, 78)); hunt(me, *F, speed=.3); me.x = 62
        def g():
            yield from enter(c, *F, n=18); yield from raised(me, D, 3, 'light: a devil stands up', 30); yield from whips(me, D[0], 'light: a size bigger', 1.6, 5); yield from whips(me, D[0], 'light: the third size burns', 2.0, 5); d = D[0]; stick(1, 1); say('round it, to its other side'); yield from me.go(26, 17, run=True); stick(1, 0); yield from me.go(d.x + 34 - me.x, 0, run=True); stick(0, -1); yield from me.go(0, d.y + 1 - me.y, turn=False); stick(); me.dir = 'left'; yield from whips(me, d, 'light: and back over the others', 7.4, 5); yield from me.stand(20); d.power = min(d.power, 22)
            while d.alive: yield
            yield from me.stand(14)
    return film(c, g())
def clap(me, d, text):                                                            # both wings come down on it, flat
    c = me.c; tap('heavy'); say(text); yield from me.play(K(dict(up=1, chest=(-4, -4), head=(-4, -6), hip=(-2, 3), tail=.2, grin=1, hot=1.6), 8, how='both')); me.smear_on(); yield from me.play(K(dict(up=.3, sweep=.7, fsweep=.7, chest=(3, 2), head=(3, 2), tail=.9, grin=1, hot=2, glow=1), 1, 5, 'line'), K(dict(low=1, fsweep=.4, chest=(5, 6), head=(5, 7), hip=(1, -1), tail=1, grin=1, hot=2, glow=1.2), 2, 5, 'line'))
    if d and d.alive:
        s = d.size; hot = 2 if d.hot else 0; x, y = d.x, d.y; d.clap(); splash(c, x, y, 14 + 8 * s, 8 + 7 * s, hot, 18, z=2); c.thud(x, y, .6 + .3 * s); [c.puff_dust(x + 9 * w, y + q, 7 + 2 * s, w * 3.5, me.level, long=1.7) for w in (-1, 1) for q in (0, 5)]; burnt(c, x, y + 1, 9 + 4 * s); c.stop = 2 + (s > 2)
        for f in c.foes:
            if f.big and abs(f.x - x) < 18 + 6 * s and not f.hidden: f.hit(5 * me.f, 0, 0, 20, size=1.5)
    else:
        gust(c, me.x + 20 * me.f, me.y, me.dir, 40, me.level)
        for f in ahead(c, 62): f.hit(3.4 * me.f, 0, .8, 12, size=.5, scrap=False)
    yield from me.play(K(dict(low=1, fsweep=.4, chest=(5, 6), head=(5, 8), tail=.6, hot=1.6), 4)); me.smear_off(); yield from me.settle(9)
def turned(me, d, stages, F, texts, hot=False):                                    # the devil comes to him and stands round him
    c = me.c; press('heavy', stages); say(texts[0]); yield from me.play(K(dict(wing=1, chest=(0, 4), head=(-1, 4), hip=(0, 3), tail=.2, hot=1.4), 6, how='both')); d.round = True; d.fan = True; d.vx = d.vy = 0; x0, y0 = d.x, d.y; u = [0]
    d.size = 1
    def each(i, st=1):
        u[0] += 1; q = EASE['both'](min(1, u[0] / 9)); d.x, d.y = lerp(x0, me.x, q), lerp(y0, me.y + 1, q)
        for f in F:
            if not f.grip and not f.hidden and not f.big: f.x += (1.0 + .4 * st) * (1 if f.x < me.x else -1); f.y += (me.y - f.y) * .06; f.stunned = max(f.stunned, 2)
        if i % 7 == 0: c.puff_dust(me.x + random.choice((-1, 1)) * (14 + 5 * st), me.y + 3, 7, random.choice((-2, 2)), me.level, life=13)
    for st in range(1, stages + 1):
        stage(st); d.size = st; d.hot = hot and st == 3; st > 1 and say(texts[min(st - 1, len(texts) - 1)]); yield from whirl(me, 15 if st < stages else 19, 3.4 - .7 * st, 2.9 - .7 * st, lambda i: each(i, st), u0=st)
    let('heavy'); say(texts[-1]); me.dir = 'right'; yield from me.play(K(dict(up=1, chest=(-1, -3), head=(0, -6), hip=(-1, 2), tail=1, grin=1, hot=2, glow=1.5), 2, how='line')); d.out(2.6, 4.2); d.alive = False; d.gone = 4; R = 26 + 8 * stages
    splash(c, me.x, me.y - 2, R, 20 + 8 * stages, 2 if d.hot else 0, 24, z=-20); splash(c, me.x, me.y + 9, R * .8, 8, 1 if d.hot else 0, 14, z=8); [c.puff_dust(me.x + 18 * w, me.y + 4, 12, 4 * w, me.level, 24, 1.8) for w in (-1, 1)]; c.thud(me.x, me.y, 1.4); burnt(c, me.x, me.y + 2, R * .75, 7); c.stop = 3; me.level == 3 and stages == 3 and setattr(c, 'flash', 1)
    for f in F:
        if f.big and abs(f.x - me.x) < R + 16: f.hit(6 * (1 if f.x > me.x else -1), 0, 0, 24, size=1.6)
    yield from me.play(K(dict(up=.9, sweep=.2, chest=(1, 2), head=(2, 0), hip=(0, 2), tail=.8, mane=.5, grin=1, hot=2, glow=1), 7)); yield from me.settle(10)
def a_heavy(L):
    c, me = stage_(L, 50); D = []
    if L == 1:
        F = foes(c, (110, 84), (154, 78)); hunt(me, *F, speed=.3)
        def g():
            yield from enter(c, *F, n=18); yield from raised(me, D, 2, 'light, light: a foe rides in it'); yield from whips(me, D[0], '', 4.4, 5); yield from me.stand(5); yield from follow(me, D[0], 36); yield from clap(me, D[0], 'heavy: he claps it flat'); yield from me.stand(12); F[1].hidden or setattr(F[1], 'speed', .7); yield from clap(me, None, 'no devil: only wind that shoves'); yield from me.stand(14)
    else:
        F = foes(c, (112, 85), (148, 78), (16, 88), *([(4, 76)] if L == 3 else [])); hunt(me, *F, speed=.35); me.x = 62 if L == 2 else 78
        def g():
            yield from enter(c, *F, n=18); yield from raised(me, D, 3, 'light, light: it is his size now'); yield from whips(me, D[0], '', 1.6, 5); yield from turned(me, D[0], L, F, ('heavy held: he turns himself', 'it stands round him, wider', 'the last stage: it burns')[:L] + ('let go: all of them fly',), L == 3); yield from me.stand(22)
    return film(c, g())
def a_big(L):
    c, me = stage_(L, 34); B, a, b = foes(c, (116, 82, 1), (90, 91), (146, 76)); D = []; hunt(me, B, a, b, speed=.32)
    def g():
        yield from enter(c, B, a, b, n=18); yield from raised(me, D, 3, 'too big to ride in it'); yield from whips(me, D[0], 'light: it grinds him and he slides', 2.6, 5); yield from follow(me, D[0]); yield from whips(me, D[0], '', 2.4, 5); yield from follow(me, D[0]); yield from whips(me, D[0], 'light: on, before he can stand', 2.0, 5); yield from follow(me, D[0], 38); yield from clap(me, D[0], 'heavy: flat, and the riders with it'); B.wreck(2.6, 20, 1); yield from me.stand(26)
    return film(c, g())
def a_fight(L):
    c, me = stage_(L, 36, 80); F = foes(c, (96, 84), (128, 76), (6, 88)); B = Foe(c, 260, 86, big=True); B.held_ = True; hunt(me, *F, speed=.4); D = []
    def g():
        yield from enter(c, *F, n=16); yield from raised(me, D, 3, 'he raises it'); yield from whips(me, D[0], 'he beats it on', 1.9, 5); yield from follow(me, D[0]); yield from whips(me, D[0], 'it burns', 1.2, 5); d = D[0]; say('one bites him from behind'); F[2].way = lambda: (me.x - 27, me.y + 3); F[2].speed = 1.5
        for i in range(14):
            if abs(F[2].x - me.x) < 31: break
            yield
        me.struck(1); yield from me.stand(5); say('he glides past it, to its other side'); stick(1); d.fan = True; F[2].speed = .5; yield from me.glide(); stick(); d.fan = False; yield from me.turn('left', 2); yield from whips(me, d, 'and beats it back over them', 3.6, 5); d.power = 80; stick(-1); yield from me.go(108 - me.x, run=True); stick(); B.x = 214; B.held_ = False; hunt(me, B, speed=1.2, off=34)
        yield from turned(me, d, 3, F + [B], ('heavy held: the devil and he are one', 'wider', 'wider yet', 'let go'), True); B.wreck(3, 24, 1 if B.x > me.x else -1); say('nobody rode it to the end'); yield from me.stand(18)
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
        yield from enter(c, a, n=18); yield from wait(14); tap('light'); say('a hook drags him in'); yield from hook(me, 'near', reach_(me)); yield from me.settle(6); tap('heavy'); say('the wings close. it is dark'); yield from shut(me, reach_(me, 46)); yield from throb(me, 30, 1.5); say('they open'); yield from thrown_open(me); yield from me.stand(12)
        tap('heavy'); say('nobody there: he hugs air'); yield from shut(me, lambda: []); yield from me.play(K(dict(wrap=1, chest=(3, 3), head=(-3, 6), tail=.3), 9)); yield from me.settle(14); yield from me.stand(16)
    return film(c, g())
def b_light(L):
    c, me = stage_(L, 58)
    F = foes(c, (112, 84), *([(150, 78)] if L > 1 else []), *([(168, 90)] if L > 2 else [])); hunt(me, *F, speed=.55, off=34)
    def g():
        yield from enter(c, *F, n=18); yield from wait(12); tap('light'); say('light: the near hook pulls'); yield from hook(me, 'near', reach_(me, 54)); tap('light'); say('light: the far hook pulls'); yield from hook(me, 'far', reach_(me, 54)); tap('light'); say('light: both, and away with him'); yield from hook(me, 'both', reach_(me, 54), last=True); yield from me.settle(8); yield from me.stand(12)
        yield from gated(me, 0, [F[i % len(F)] for i in range(L)], ('light held: the gate is shut', 'a blow lights the first gap', 'the second gap', 'all three gaps are lit')); 
        if L == 3: say('opened: the heat goes out ahead'); me.kept = []; yield from thrown_open(me, 44); [f.wreck(2, way=1) for f in ahead(c, 60, 16)]
        else: say('he opens, the heat is still in him'); yield from me.play(K(dict(wing=.8, chest=(0, 0), head=(0, -2), hot=2, glow=1.5), 6)); yield from me.settle(10)
        yield from me.stand(16)
    return film(c, g())
def b_heavy(L):
    c, me = stage_(L, 54)
    F = foes(c, (104, 84), *([(140, 78)] if L > 1 else [(160, 80)]), *([(126, 91)] if L > 2 else [])); hunt(me, *F, speed=.5, off=30)
    def g():
        yield from enter(c, *F, n=18); yield from wait(10)
        if L == 1:
            tap('light'); say('a hook, and he stands close'); yield from hook(me, 'near', reach_(me)); tap('heavy'); say('heavy: the wings close round him'); yield from shut(me, reach_(me, 44)); yield from throb(me, 27, 1.4); say('thrown open'); yield from thrown_open(me); yield from me.stand(10)
            press('heavy', 1); say('heavy held: longer, hotter'); F[1].speed = 2; yield from wait(8); yield from shut(me, reach_(me, 56)); yield from throb(me, 20, 1); stage(1); yield from throb(me, 20, 2); let('heavy'); say('let go: a breath of heat'); yield from thrown_open(me, 30); yield from me.stand(14); return
        yield from gated(me, 0, [F[0], F[1 % len(F)], F[2 % len(F)]][:L], ('the gate takes their blows', 'one gap', 'two gaps lit', 'three gaps lit')); yield from me.settle(4)
        for f in F: f.held_ = False; f.stunned = 0; f.speed = 1.2
        yield from wait(7); tap('light'); yield from hook(me, 'both', reach_(me, 66, 18), 4.); press('heavy', L); say(('', 'heavy held: shut, with the heat in it', 'heavy held: three of them, shut in')[L - 1]); yield from shut(me, lambda: reach_(me, 66, 18)()[:L]); yield from throb(me, 9, 1)
        for st in range(1, L + 1): stage(st); st == L and say(('', 'the gaps glow, a stage a glow', 'no sound. it only shakes')[L - 1]); yield from throb(me, 14 if st < L else 18, st + .6)
        let('heavy'); say('let go: he throws them open'); L == 3 and c.go(after(5, iter([setattr(c, 'stop', 3)]))); yield from thrown_open(me, (0, 54, 84)[L - 1], hold=10); [f.wreck(2.4, way=1) for f in ahead(c, 80, 16)]; yield from me.stand(20)
    return film(c, g())
def b_big(L):
    c, me = stage_(L, 52); B, a = foes(c, (124, 82, 1), (164, 78)); hunt(me, B, a, speed=.5, off=40)
    def g():
        yield from enter(c, B, a, n=18); yield from gated(me, 0, [B, B], ('the gate holds the big one too', 'his blow lights a gap', 'and the next one')); yield from me.settle(4); B.held_ = False; B.stunned = 8; yield from wait(4); press('heavy', 2); say('heavy held: only his front fits in'); x = B.x; yield from me.play(K(dict(up=1, chest=(-3, -2), head=(-3, -5), hip=(-2, 2), tail=.4, grin=1, hot=1.4), 6, max(0, x - me.x - 46), 'both'))
        yield from me.play(K(dict(wrap=1, chest=(4, 3), head=(-3, 7), hip=(1, 1), tail=1), 4, 6)); B.held_ = True; B.hit(0, 0, 0, 90, size=1.4); c.jolt = 3; B.shake = True; me.kept = []; yield from throb(me, 14, 1.4); stage(1); say('his next blow is held shut'); B.flash = 2; yield from throb(me, 14, 2.2); stage(2); B.flash = 2; yield from throb(me, 18, 3.4); B.shake = False; let('heavy'); say('let go: both blows back into him'); yield from thrown_open(me, 54); B.wreck(3, 22, 1); [f.wreck(2, way=1) for f in ahead(c, 70)]; yield from me.stand(22)
    return film(c, g())
def b_fight(L):
    c, me = stage_(L, 62); F = foes(c, (112, 86), (150, 80), (20, 84)); B = Foe(c, 260, 84, big=True); B.held_ = True; hunt(me, *F, speed=.6, off=32)
    def g():
        yield from enter(c, *F, n=16); tap('light'); say('hook, hook'); yield from hook(me, 'near', reach_(me, 56)); tap('light'); yield from hook(me, 'far', reach_(me, 56)); yield from me.settle(4); yield from me.turn('left', 2); tap('heavy'); say('the one behind him: shut in'); stick(-1); yield from shut(me, reach_(me, 56)); stick(); yield from throb(me, 18, 1.5); yield from thrown_open(me, hold=3); yield from me.turn('right', 2)
        B.held_ = False; B.x = 214; B.speed = 1.6; B.way = lambda: (me.x + 60, 84); yield from gated(me, 0, [F[0], F[1]], ('light held: the gate', 'a blow, a gap', 'a blow, a gap')); B.held_ = False; press('light'); yield from blow_on(me, B, 12); B.hit(3, 0, 0, 16); B.held_ = False; me.jolt = 3; c.jolt = 4; say('the big one lights the third'); yield from me.play(K(dict(gate=1, chest=(-5, 3), head=(-8, 3), hip=(-4, 3), tail=.7, heat=3.4, hot=2), 3, -5), K(dict(gate=1, chest=(-1, 1), head=(-6, 1), tail=.3, heat=3), 5)); let('light')
        for f in F: f.stunned = 0; f.speed = 1.5
        press('heavy', 3); say('heavy held: come here, all of you'); yield from shut(me, lambda: [f for f in ahead(c, 62, 18) if not f.big]); 
        for st in (1, 2, 3): stage(st); yield from throb(me, 12 if st < 3 else 18, st + .8)
        let('heavy'); say('let go'); c.go(after(5, iter([setattr(c, 'stop', 3)]))); yield from thrown_open(me, 86, hold=12); B.wreck(3, 22, 1); yield from me.stand(18)
    return film(c, g())
# c -------------------------------------------------------------------------------------------------
def rises(me, step, text=''): tap('light'); text and say(text); yield from climb(me, step)
def c_rule(L):
    c, me = stage_(L, 90); a, = foes(c, (124, 84)); hunt(me, a, speed=.6, off=8); aloft_shadow(me)
    def g():
        yield from enter(c, a, n=16); yield from wait(8); yield from rises(me, 1, 'one beat, one step up'); yield from hover(me, 12, 1); yield from rises(me, 2, 'his shadow is what he will hit'); a.speed = 1.3; yield from hover(me, 30, 2); tap('heavy'); say('heavy: he drops'); yield from drop(me, 2); yield from me.settle(8); yield from me.stand(10); tap('heavy'); say('from the ground: a short stamp'); yield from me.play(K(dict(chest=(-2, -4), head=(-2, -4), wing=.6, fn=(3, 6), ff=(3, 6)), 7, how='both'), K(dict(chest=(2, 4), head=(2, 5), wing=-.2, fn=(3, 0), ff=(3, 0)), 2)); crush(me, 0, 0); yield from me.settle(10); yield from me.stand(16)
    return film(c, g())
def c_light(L):
    c, me = stage_(L, 86); F = foes(c, (118, 84), *([(52, 80)] if L > 1 else []), *([(148, 90)] if L > 2 else [])); hunt(me, *F, speed=.5, off=12); aloft_shadow(me); top = (2, 3, 3)[L - 1]
    def g():
        yield from enter(c, *F, n=16); yield from wait(6); yield from rises(me, 1, 'light: a beat, a step up'); yield from hover(me, 6, 1); yield from rises(me, 2, 'light: he presses them outward'); yield from hover(me, 5, 2)
        if top == 3: yield from rises(me, 3, 'light: the third step'); 
        for f in F: f.speed = 1.1
        press('light'); say('light held: he hangs, they cannot reach'); stick(1); yield from hover(me, 34 if L < 3 else 26, top, 30 if L < 3 else 40); stick(-1 if L > 1 else 0)
        if L > 1: yield from hover(me, 40, top, -44 if L == 2 else -56, 6)
        stick(); let('light')
        if L == 3: say('his shadow leaves embers where it was'); [c.each.append(smoulder(c, me.x + x, me.y + 2)) for x in (12, 26, 42)]
        else: say('let go: he comes down softly')
        for i in range(10): me.m['lift'] = lerp(top * STEP, 0, EASE['both']((i + 1) / 10)); me.m['beat'] = -.6 * math.sin(i * .6); yield
        c.puff_dust(me.x - 10, me.y, 8, -1, L); c.puff_dust(me.x + 10, me.y, 8, 1, L); yield from me.settle(9); yield from me.stand(16)
    return film(c, g())
def smoulder(c, x, y): t0 = c.t; burnt(c, x, y, 9, 4, 60); return lambda sc, t: t - t0 < 26 and sc.put(Cell(ink(tongues(-7, 7, 7 * math.sin((t - t0 + 2) / 28 * math.pi), t, 5)), True), x, y, shadow=False)
def c_heavy(L):
    c, me = stage_(L, 78); F = foes(c, (112, 84), *([(150, 80)] if L < 3 else [(134, 78), (30, 88)])); hunt(me, *F, speed=.6, off=6); aloft_shadow(me)
    def g():
        yield from enter(c, *F, n=16); yield from rises(me, 1, 'two beats, two steps'); yield from hover(me, 4, 1); yield from rises(me, 2); F[0].speed = 1.5; yield from hover(me, 16, 2)
        if L == 1: tap('heavy'); say('heavy: he drops on them'); yield from drop(me, 2); yield from me.settle(8); yield from rises(me, 1, 'one step only'); F[1].speed = 1.6; yield from hover(me, 18, 1); tap('heavy'); say('is a smaller blow'); yield from drop(me, 1); yield from me.settle(8); yield from me.stand(16); return
        yield from rises(me, 3, 'the third step'); yield from hover(me, 6, 3); press('heavy', L); say('heavy held: out of the view'); yield from vanish(me, 3); me.hidden = True
        T = [F[1]] if L == 2 else [F[1], F[2]]; ax = [me.x, me.y]; me.aim = tuple(ax); say('only his shadow, the stick moves it')
        def seek(f, n, st):
            stage(st); me.dark = st > 1; stick(1 if f.x > ax[0] else -1)
            for i in range(n): ax[0] += max(-3.2, min(3.2, (f.x - ax[0]) * .25)); ax[1] += (f.y - ax[1]) * .12; me.aim = tuple(ax); yield
            stick()
        for st in range(1, L + 1): me.strike = (40, 33, 26)[st - 1]; yield from seek(T[0], 11, st)
        me.hidden = False; let('heavy'); say('let go: head first'); me.dir = 'right'; yield from dive(me, ax[0], ax[1], 2 if L == 3 else 1)
        if L == 3:
            say('who he lands on throws him up again'); yield from me.play(K(dict(fly=1, beat=1, chest=(0, 2), hip=(0, 2), lift=0, hot=2), 4)); me.dir = 'left'; me.strike = 29; stick(-1); x = me.x; to = T[1].x
            T[1].speed = .4; yield from climb(me, 3, False, 2); yield from hover(me, 12, 3, to - me.x, T[1].y - me.y); stick(); tap('heavy'); yield from drop(me, 3, 1)
        yield from me.settle(9); yield from me.stand(18)
    return film(c, g())
def c_big(L):
    c, me = stage_(L, 70); B, a = foes(c, (124, 84, 1), (160, 78)); hunt(me, B, a, speed=.55, off=8); aloft_shadow(me)
    def g():
        yield from enter(c, B, a, n=16); yield from rises(me, 1, 'the big one still reaches him'); yield from hover(me, 5, 1); yield from rises(me, 2); B.speed = 1.6; yield from hover(me, 14, 2); say('his blow costs a step'); me.struck(-1); c.burst('spark', me.x + 8, me.y, 26, 7, 2.4, 180, 90); yield from me.play(K(dict(fly=1, beat=.4, chest=(-4, 0), head=(-5, -4), tail=1, grin=1, lift=STEP, hot=2), 5, -8)); yield from hover(me, 6, 1); yield from rises(me, 2, 'up again, over him'); yield from hover(me, 5, 2, 12); yield from rises(me, 3); yield from hover(me, 14, 3, B.x - me.x, B.y - me.y - 1); tap('heavy'); say('heavy: three steps, on his back'); yield from drop(me, 3, 1); B.wreck(3, 24); yield from me.settle(9); yield from me.stand(18)
    return film(c, g())
def c_fight(L):
    c, me = stage_(L, 98); F = foes(c, (142, 84), (170, 78), (52, 88)); B = Foe(c, 260, 86, big=True); B.held_ = True; hunt(me, *F, speed=.65, off=10); aloft_shadow(me)
    def g():
        yield from enter(c, *F, n=14); yield from rises(me, 1, 'up'); yield from rises(me, 2); F[0].speed = 1.5; yield from hover(me, 14, 2, 140 - me.x); tap('heavy'); say('and down'); yield from drop(me, 2, 1); B.held_ = False; B.x = 214; hunt(me, B, speed=1.1, off=20); yield from me.settle(5); say('he glides out of their ring'); stick(-1); yield from me.turn('left', 2); yield from me.glide(); stick(); yield from me.turn('right', 2)
        yield from rises(me, 1, 'three beats'); yield from rises(me, 2); yield from rises(me, 3); press('heavy', 3); say('heavy held: gone'); yield from vanish(me, 3); me.hidden = True; ax = [me.x, me.y]; live_ = [f for f in F if not f.hidden]; T = min(live_, key=lambda f: abs(f.x - 100)) if live_ else B
        for st in (1, 2, 3):
            stage(st); me.dark = st > 1; me.strike = (40, 34, 28)[st - 1]; stick(1 if T.x > ax[0] else -1)
            for i in range(9): ax[0] += max(-5, min(5, (T.x - ax[0]) * .3)); ax[1] += (T.y - ax[1]) * .15; me.aim = tuple(ax); yield
        stick(); let('heavy'); say('all they saw was his shadow'); me.hidden = False; me.dir = 'right'; c.flash = 1; yield from dive(me, ax[0], ax[1], 2); say('thrown up again, on to the big one'); me.dark = False; yield from climb(me, 3, False, 3); stick(1); yield from hover(me, 12, 3, B.x - me.x, B.y - me.y - 1); stick(); tap('heavy'); yield from drop(me, 3, 2); B.wreck(3, 24); yield from me.settle(9); yield from me.stand(18)
    return film(c, g())
SCENES = {n: globals()[n] for n in ('arms', 'a_rule', 'a_light', 'a_heavy', 'a_big', 'a_fight', 'b_rule', 'b_light', 'b_heavy', 'b_big', 'b_fight', 'c_rule', 'c_light', 'c_heavy', 'c_big', 'c_fight')}
LEVELS = {**{f'{s}_rule': (1,) for s in 'abc'}, **{f'{s}_big': (2,) for s in 'abc'}, **{f'{s}_fight': (3,) for s in 'abc'}}
