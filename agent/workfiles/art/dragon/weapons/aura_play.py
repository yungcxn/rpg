"""aura_play: chapter 1, the clips. the first two lights are each aura's own: a Boots a paw flings plates of clay, b Low Tide a wave runs out, one before him, one behind, c the ground lets go in a pillar.
each leaves dust another way: a patches, b a flat strip, c pillars; so the bite finds another fire in each"""
from aura_moves import *
def film(c, g, n=330, rest=None):                              # as dust.film; the second round of looped() is as long as the first to the frame, or the dust would not close
    n_ = START.get('n'); end = []; me = c.me
    if n_: START['n'] = START['last'] + 1           # held frames (c.stop) are frames, but no time: the dust counts time
    def whole():
        yield from me.stand(2); yield from g; [setattr(p, 'rest', 0) for p in c.pieces]; leave(c, 5.); yield from emptied(c, 12); yield from wait(rest or (3 if isinstance(me.aura, Boots) else 12)); yield from me.stand(3); end.append(len(c.sc.frames) + 1); ENDS['last'] = c.t
        if n_: yield from me.stand(60)
    c.run(whole(), n=n_ or n); c.sc._close(); return c.sc.frames[:n_ or (end[0] if end else n)]
def back(me, x, y):                                 # home; a few px he slides back while he settles
    d = (x - me.x) * me.f; [setattr(p, 'rest', min(p.rest, 6)) for p in me.c.pieces]
    if abs(d) < 15 and abs(me.y - y) < 2 and me.dir == 'right': yield from me.play(Key(me.rest, 6, d, 'both')); me.x, me.y = x, y; me.calm = True
    else: yield from me.home(x, y)
def dusts_(me, B): me.spits = getattr(me, 'spits', 0) + 1; [setattr(b, 'spit', me.spits) for b in B]
def cloud(me, D, i, own, paw=None):
    """the first two lights of all three: the cloud from his jaws as dust.py spits it, near, then far. with it goes what his aura does of its own; a foe wears one coat of a blow, whichever touches it"""
    air = D.air; play = me.play; mine = getattr(me, 'spits', 0) + 1
    def with_paw(*K, **k):                          # a: the paw goes with the head
        for q, at in zip(K, ((-3, 11), (13, 9))[:len(K)] if K[0].n == 7 else ()): q.pose[paw] = at
        return play(*K, **k)
    def goes(): [setattr(b, 'spit', mine) for b in air.B if b.T is None and b.kind == 'air' and not hasattr(b, 'spit')]; own(me, D, i, mine)
    if paw: me.play = with_paw
    yield from spit(me, air, (24, 52)[i % 2], coat=goes, back=6); me.play = play
def gets(D, o, mine):
    t = D.c.t; new = (id(o), mine) not in D.seen; D.seen[id(o), mine] = t
    if new: D.seen[id(o), 'coat'] = t; D.give(o)
    return new
def fling(me, D, i): yield from cloud(me, D, i, plates, ('ff', 'fn')[i % 2])
def roll(me, D, i): yield from cloud(me, D, i, wave)
def let_go(me, D, i): yield from cloud(me, D, i, pillars)
def plates(me, D, i, mine):
    """a: a forepaw is thrown out: its clay flies on past the cloud in plates; each lies as a print"""
    c = me.c; A = me.aura; f = me.f; t0 = c.t; x0, y0 = me.x + 10 * f, me.y; c.jolt = 2; far = (48, 80)[i % 2]; P = [(far + 13 * j, (5, -4, 7)[j], 7 + 1.6 * j) for j in range((1, 2, 3)[me.L - 1])]; down = set()
    def d(sc, t):
        for j, (r, dy, n) in enumerate(P):
            k = (t - t0 + 1) / n
            if k <= 1: x, y, u = x0 + r * k * f, y0 + 2 + dy * k, 10 * (1 - k) + (15 + 4 * j) * math.sin(k * math.pi); sc.flat(Cell({(p, 0): 'g' for p in range(-4, 5)}), x, y); view(sc, bare({(fl(x - f * q - f * 3), fl(y - u + q * .3 * (k - .4)) + z): 's' if z == 0 else 'u' for q in range(3, 15) for z in range(2 - q // 9) if noise2(q // 3, t, j) > .3}), y); sc.put(Cell(flung(j, (t - t0) * .75 + j, f, 3 - j % 2 * 2), True), x, y, lift=u, shadow=False)
            elif j not in down:
                down.add(j); x, y = x0 + r * f, y0 + 2 + dy; A.leaves(x, y); c.burst('dirt', x, y, 3, 5, 2.2, lift=1.4, life=16, shape='flake', glow=True)
                for o in c.foes: not o.hidden and abs(o.x - x) < 13 and abs(o.y - y) < 10 and gets(D, o, mine) and o.hit(.8 * f, stun=9, scrap=False)
    c.each.append(d)
def wave(me, D, i, mine):
    """b: the tide runs out under the cloud as one long wave; the second goes off his tail, behind him. who it passes wears it; it leaves a flat strip"""
    c = me.c; f = me.f * (1 if i % 2 == 0 else -1); t0 = c.t; x0, y0 = me.x + 10 * f, me.y; far = (54, 72, 84)[me.L - 1]; n = 15; met = set(); L_ = [0]; me.aura.lead += f
    def d(sc, t):
        a = t - t0 + 1
        if a > n + 7: return
        k = min(1, a / n); h = far * (1 - (1 - k) ** 1.8); die = max(0, (a - n * .6) / (n * .4 + 7))
        for j, (dy, up, back) in enumerate(((-6, 11, 26), (1, 17, 36), (7, 9, 22))):
            lo, hi = sorted((x0 + f * max(-4, h - back), x0 + f * (h - 4 * (j != 1)))); g = surf(lo, hi, y0 + dy + 1, up * (1 - .85 * die), t * 2, j + 2, f, 0, (14, 3) if f > 0 else (3, 14)); sc.flat(Cell(streaks(g, j)), 0, 0); view(sc, g, y0 + dy + 1)
        while L_[0] + 11 < h: L_[0] += 11; b = D.air.add(x0 + f * L_[0], y0 + 2 * (L_[0] % 2) - 1, 4, 10.5, 5.5, kind='low', life=112, k=.72); b.fix = .3
        for o in c.foes:
            if not o.hidden and id(o) not in met and 0 < (o.x - x0) * f < h + 5 and abs(o.y - y0) < 13: met.add(id(o)); gets(D, o, mine) and o.hit(1.2 * f, stun=9, scrap=False)
    if i % 2 and me.L > 1: [setattr(D.air.add(me.x + q, me.y + 1, 4, 10.5, 5.5, kind='low', life=104, k=.6), 'fix', .3) for q in (-12, 0, 12)]
    c.each.append(d)
def pillars(me, D, i, mine):
    """c: under the cloud the ground lets go: a pillar of dust goes up through it, near, then far"""
    c = me.c; f = me.f; me.aura.pull = 1.; me.aura.lull = c.t
    for j, (r, dy) in enumerate([(44, 0), (76, -2)][i % 2:i % 2 + 1] + [(58, 9)] * (me.L == 3 and i % 2) + [(-34, 2)] * (me.L > 1 and i % 2)):
        x, y = me.x + r * f, me.y + dy; c.go(after(3 + 3 * j, geyser(me, x, y - 8, (46, 52, 58)[me.L - 1] - 8 * j + 5 * (i % 2), i + j, stand=104)))
        for o in c.foes:
            if not o.hidden and abs(o.x - x) < 15 and abs(o.y - y) < 11: c.go(jerk(c, o, D, mine))
def fades(air, n=20): [setattr(b, 'life', min(b.life, b.age + n)) for b in air.B]
def wall(me, air, D, F, far, still):
    """light held, all three: it pours off his mane as he walks, a wall as dust.py draws it; who runs after him wears a coat more for each stretch of it, and the bite takes them"""
    c = me.c; strip.press('light'); strip.say('light held: it pours off his mane, a wall'); strip.stick(1, 0); n0 = getattr(me, 'spits', 0) + 1; n = 0; gap = 32 if isinstance(me.aura, Tide) else 25
    x1 = me.x + far + 9 * me.f - 34; c0 = c.t; late = 26 if isinstance(me.aura, Tide) else 18
    def runs(sc, t):                                # they come once the fire behind him is out, and are in the wall when he has turned
        if t == c0 + late:
            for i, f in enumerate(F):
                new = f.hidden or f.x < 0; f.hidden = False; me.D.seen[id(f), 'fire'] = t + 5; f.x = -14 - gap * i if new else f.x; to(me, f, -34 - gap * i, (121, 127, 117)[i], max(1.7, (x1 - gap * i - f.x) / (far * .72 + 16 - late)))
    c.each.append(runs)
    for _ in pour(me, air, far):
        for b in list(air.B):
            if b.T is None and b.kind == 'air' and not hasattr(b, 'spit'):
                b.spit = n0 + n // 2; n += 1
                for up, r in ((8, 11), (17, 9.5), (26, 7.5)): h = air.add(b.x + random.uniform(-3, 3), b.y - 1, up, r, 8.5, kind='hang', life=130, vup=1.1); h.fix = .45; h.spit = b.spit
        yield
    yield from me.go(7 * me.f)                      # clear of it: it stands by itself, as high as he is
    me.spits = n0 + n // 2; strip.stick(); strip.let('light'); yield from me.turn('left'); yield from me.stand(still); strip.say('who follows him stands in it'); yield from teeth(me, air, back=2)
    for f in F: f.stunned = min(f.stunned, 8); f.speed = 5; f.way = (-70, f.y)
def strikes(z, me):                         # the big one: a step back, it leans back, one long step in, the blow; it stands off again
    w = 1 if me.x > z.x else -1; z.held_ = True
    for i in range(11): z.x -= w * (1.1 if i < 7 else 0); z.lean = -w * min(.34, i * .05); yield
    x = z.x; near = me.x - w * 23; z.z = 3
    for i in range(3): z.x = lerp(x, near, (i + 1) / 3); z.lean = w * (.1, .3, .34)[i]; yield
    me.struck(w, 1.2); me.c.jolt = 4; me.c.each.append(star(near + w * 20, me.y + 3, 23, me.c.t)); yield from wait(3)
    for i in range(6): z.x -= w * (5 - .7 * i); z.lean = w * .2 * (1 - i / 5); yield     # it stands off again
    z.lean = 0; z.held_ = False; z.z = 0
def star(x, y, u, t0):                      # where the horn meets his breast: a burst of straight splinters, white, then gold, gone in five frames
    def d(sc, t):
        a = t - t0
        if 0 <= a < 5: view(sc, {(fl(x + math.cos(g) * r), fl(y - u + math.sin(g) * r)): 'W' if a < 2 else 's' for j in range(8) for g in (j * math.pi / 4 + .3,) for r in range(1 + 2 * a, (6, 9, 10, 11, 11)[a] - 3 * (j % 2))}, y, z=5)
    return d
def jerk(c, o, D, mine):                            # he stumbles over ground that is no longer there
    yield from wait(4); gets(D, o, mine); o.hit(0, stun=16, scrap=False)
    for i in range(8): o.lift = 4 * math.sin((i + 1) / 9 * math.pi); yield
    o.lift = 0
BLOW = dict(a=fling, b=roll, c=let_go)
SAY = dict(a=('a cloud from his jaws, clay off his paw: one coat', 'the next, further', 'he stamps: it flies off all four, all round', 'a bite: the fire goes from print to print'),
    b=('a cloud, and under it the tide runs out: one coat', 'the next, and the tide off his tail', 'he shakes: it runs out all round and back', 'a bite: the fire runs low along the strip'),
    c=('a cloud, and the ground under it lets go: one coat', 'the next, further off', 'he jerks up: it lets go all round', 'a bite: the pillars go up one by one'))
def to(me, f, dx, y, speed=.6): f.speed = speed; f.way = lambda: (me.x + dx, y)
def bite(me, air, D, kind, speed=2.6):
    """teeth before him; from 2 on what he wears round his feet takes the fire too, and with it all that hangs behind him"""
    c = me.c; kind == 'c' and c.go(after(12, once(lambda: stands_burn(me, D)))); yield from teeth(me, air, speed=speed, back=4)
    if me.L == 1: return
    if kind == 'a': c.go(after(6, cakes_burn(me, D, me.aura, air.last)))
    else: c.go(aura_burns(me, D, me.aura, 14))
def light(kind):
    def go(L):
        S = dict(a=(42, ((110, 119), (134, 127), (158, 118))), b=(74, ((140, 119), (24, 125), (166, 126))), c=(62, ((126, 121), (151, 117), (20, 124))))[kind]
        n = min(3, L + 1); x0 = S[0]; c, me, air, F, D = lay(L, kind, x0, 122, S[1][:n] + ((x0 - 28, 125), (x0 - 44, 118))[:1 + (L == 3)]); first = F[:n]; late = F[n:]
        for f in late: f.hidden = True
        later(c, 26, *first)
        def g():
            strip.say(SAY[kind][0]); yield from me.stand(14); yield from BLOW[kind](me, D, 0); strip.say(SAY[kind][1]); yield from BLOW[kind](me, D, 1)
            strip.say(SAY[kind][2]); yield from third(me, D, kind)
            if L == 3: strip.say('two clean ones come'); [bring(c, f, f.x, f.y, 20, -1) for f in late]
            yield from me.stand(8 if L < 3 else 14); strip.say(SAY[kind][3]); yield from bite(me, air, D, kind)
            if L == 3: strip.say('three coats go up: the clean ones are dusted'); yield from wait(8)
            for f in first: f.stunned = min(f.stunned, 9); not f.hidden and off_(f, by=60, speed=1.2 if c.t - getattr(f, 'singed', -99) < 60 else 1.6)
            yield from wall(me, air, D, late, (45, 39, 31)[L - 1] - 6 * (kind == 'c'), (9, 8, 7)[L - 1]); yield from me.home(x0, 122)
        return film(c, g(), rest=(1, 2, dict(a=5, b=1, c=9)[kind])[L - 1])
    return looped(go)
def throw(me, D, z):                                # a bite at one who wears it, near him: the spark leaps on him
    c = me.c; strip.tap('heavy'); yield from me.play(Key(dict(UPS, grin=1, head=(-4, -2)), 6, how='both'), Key(dict(OUT, head=(7, 3), hot=2), 2, 3, 'line')); x, y, u = me.at('jaws'); spark(c, x + 3 * me.f, y, u + 1, .9); D.of(z) and (tongue(c, (x, y, u), (z.x, z.y, 6), 9, 6), c.go(D.up(z, 9, 5))); yield from me.play(Key(dict(OUT, head=(8, 4), hot=2), 5), Key({}, 5, -3, 'both')); me.calm = True
def shut(me, kind, stages, each=14):               # b, c held: the aura is drawn in, or it rises, stage by stage
    c, A = me.c, me.aura; strip.press('heavy', stages); n = stages * each
    yield from me.play(Key(dict(hip=(-2, 3), chest=(-3, 4), head=(-3, 6), wing=.4, mane=.4, hot=1) if kind == 'b' else dict(hip=(0, 2), chest=(1, 5), head=(4, 9), wing=.2, hot=1), 7, how='both')); A.grow = 0. if kind == 'b' else .05; A.full = 1.
    for i in range(n):
        k = (i + 1) / n
        if kind == 'b': A.out = 42 * min(1, i / 5) * (1 - k) ** .8; A.full = 1 if k < .7 else A.full * .95; A.wave = 1.5 * k
        else: A.pull = max(A.pull, (1.4, 2.2, 2.6)[me.L - 1] * EASE['out'](k)); me.m = {**me.m, 'chest': (1 - 4 * k, 5 - 10 * k), 'head': (4 - 8 * k, 9 - 18 * k), 'wing': .2 + .7 * k, 'mane': .9 * k, 'hot': 1 + k}
        me.tremble = int(k > .5); (i + 1) % each == 0 and strip.stage((i + 1) // each); me.calm = False; yield
    me.tremble = 0; strip.let('heavy'); me.tint = BLACK
def surfs(me, D, stages, both=False):               # b let go: the surf, at 3 to both sides
    A = me.aura; A.out = A.full = 0.; A.grow = .05; yield from me.play(Key(dict(OUT, chest=(5, 4), head=(9, 8), wing=.9, hot=2), 2, 4, 'line')); surf_burns(me, D, stages); both and surf_burns(me, D, stages, -me.f); me.c.jolt = 5; me.c.stop = 2; me.L == 3 and setattr(me.c, 'flash', 1)
    yield from me.play(Key(dict(OUT, chest=(5, 4), head=(9, 7), wing=.7, hot=2), 12)); me.tint = None; yield from me.play(Key({}, 8, -4, 'both')); me.calm = True
def falls(me, D, r, n, H=None, hold=26):                    # c let go: what hung comes down burning
    c, A = me.c, me.aura; A.fire = c.t; c.go(fire_falls(me, D, r, n, H)); yield from me.play(Key(dict(OUT, chest=(3, 5), head=(6, 9), hot=2), 2, how='line')); c.jolt = 5; c.stop = 2; yield from me.play(Key(dict(OUT, chest=(3, 5), head=(6, 10), hot=2), 14 if not H else hold)); A.fire = None; A.spend(); me.tint = None
    yield from me.play(Key({}, 8, how='both')); me.calm = True
def c_ahead(me): return [f for f in me.c.foes if not f.hidden and 0 < (f.x - me.x) * me.f < 100 and abs(f.y - me.y) < 16]
def out(me, air, stages, each=13):                  # a held: the bank drawn in and breathed out, as drawn
    B = yield from draw_in(me, air, stages, each); [D_.give(f, 3) for D_ in (me.D,) for f in c_ahead(me)]; yield from blow_out(me, air, B, stages); me.tint = None; me.mane.hot = 0
def lit(me, D, kind):                               # heavy tapped: what he wears burns, and what it left
    yield from aim(me)
    if kind == 'a': me.c.go(cakes_burn(me, D, me.aura)); [me.c.go(D.up(f, 9, 6 + 7 * i)) for i, f in enumerate(sorted(round_(me, 66), key=lambda f: abs(f.x - me.x))) if D.of(f)]
    else: kind == 'c' and stands_burn(me, D); yield from aura_burns(me, D, me.aura)
    for b in D.air.B:
        if b.T is None: D.air.light(b.x, b.y, 3, only=[b])
    yield from me.play(Key({}, 6, how='both')); me.calm = True
def heavy(kind):
    def go(L):
        x0 = dict(a=(56, 50, 66), b=(92, 88, 100), c=(84, 100, 100))[kind][L - 1]
        S = dict(a=(((98, 120), (300, 124)), ((14, 121), (-9, 125), (300, 119), (300, 125, 1)), ((20, 120), (-2, 126), (150, 112), (300, 119), (300, 126))),
            b=(((132, 120), (300, 121)), ((54, 119), (124, 125), (300, 118), (300, 125, 1)), ((56, 119), (146, 124), (166, 118), (34, 125), (300, 122), (300, 120))),
            c=(((122, 121), (300, 119)), ((66, 118), (140, 119), (174, 127), (26, 126, 1)), ((66, 118), (138, 119), (300, 124), (300, 119), (300, 122))))[kind][L - 1]
        c, me, air, F, D = lay(L, kind, x0, 122, S); N = [f for f in F if f.x < 250]
        for f in F: f.hidden = f.x > 250; f.hp = 3 if f.big and kind == 'c' else f.hp
        come(c, *N, n=26)
        def a_():
            if L == 1:
                strip.say('clay on it, one coat'); yield from me.stand(10); yield from fling(me, D, 0); strip.say('a bite, and it goes up'); yield from lit(me, D, 'a'); bring(c, F[1], 118, 122, 26); strip.say('dust for the next one'); yield from fling(me, D, 1)
                strip.say('held: he draws it in, and lets go, lit'); yield from out(me, air, 1, 15); return
            strip.say('each step leaves a print. who treads on it is dusted'); yield from me.stand(12); to(me, F[0], -36, 122, 2.2); to(me, F[1], -60, 124, 2.2); strip.stick(1); yield from me.go(44 if L == 2 else 60, run=L == 3)
            if L == 3: to(me, F[2], 12, 124, 1.5); strip.stick(0, -1); strip.say('3: they burn as he walks, all along his way'); yield from me.go(0, -18, run=True); strip.stick(-1); yield from me.go(-60, run=True); strip.stick(0, 1); yield from me.go(0, 18, run=True)
            strip.stick(); L == 2 and (yield from me.turn('left', 1)); strip.say('the fire runs from print to print'); yield from lit(me, D, 'a')
            for f in F[:2]: to(me, f, -160, f.y, 2)
            yield from me.turn('right', 1); strip.say('dust for the next ones'); X = me.x; bring(c, F[-2], X + 50, 118, 20); bring(c, F[-1], X + 74, 125, 26); yield from fling(me, D, 1); strip.say('held: he draws it in, and the small ones with it'); yield from out(me, air, L, 12)
        def b_():
            strip.say('who stands in the tide is dusted' if L > 1 else 'the tide runs over it'); yield from me.stand(14 if L == 1 else 24)
            if L == 1: yield from roll(me, D, 0)
            else: to(me, F[0], -31, 119, .9); to(me, F[1], 33, 125, .9); yield from me.stand(16)
            strip.say('a bite, and the tide itself burns'); yield from lit(me, D, 'b')
            if L == 3: to(me, F[2], 50, 118, 1.4); to(me, F[3], -46, 125, 1.4)
            bring(c, F[-1] if L == 1 else F[2] if L == 2 else F[-2], me.x + (52 if L < 3 else 74), 121, 24); L == 2 and (bring(c, F[3], me.x + 80, 126, 28)); L == 3 and bring(c, F[-1], me.x - 72, 120, 24, -1); yield from me.stand(4)
            strip.say('held: the tide is drawn in under him'); yield from shut(me, 'b', L, 14 if L < 3 else 13); strip.say(('let go: it rolls out burning', 'let go: it rolls out as a burning surf', 'let go: the surf breaks to both sides')[L - 1]); yield from surfs(me, D, L, L == 3)
        def c_():
            strip.say('where the ground lets go they are dusted'); yield from me.stand(12 if L == 1 else 24)
            if L == 1: yield from let_go(me, D, 0)
            else: to(me, F[0], -36, 118, .8); to(me, F[1], 38, 119, .8); yield from me.stand(8)
            strip.say('a bite, and all that hangs goes off'); yield from lit(me, D, 'c')
            if L == 1: to(me, F[0], 190, 126, 2.4); bring(c, F[1], me.x + 44, 119, 24); yield from me.stand(10)
            elif L == 2: [to(me, f, dx, f.y, 1) for f, dx in zip(F, (-44, 42, 74, -74))]
            else: [to(me, f, dx, f.y, 2) for f, dx in zip(F, (-170, 170))]; bring(c, F[2], me.x + 40, 125, 24); bring(c, F[3], me.x + 76, 118, 30); bring(c, F[4], me.x - 50, 122, 26, -1); yield from me.stand(8)
            strip.say(('held: the turf under its feet is torn out', 'held: the ground lets go, wide', 'held: the turf itself, over each of them')[L - 1]); H = heave(me, D, [[me.x + 44, 121, 10, F[1]]] if L == 1 else [[f.x, f.y, w, f] for f, w in zip(F[2:], (13, 11, 14))]) if L != 2 else None; L == 2 and [c.go(after(6 + 5 * i, geyser(me, me.x + p, me.y + q, h, i, stand=62))) for i, (p, q, h) in enumerate(((26, -9, 46), (-30, -7, 54), (60, -10, 58), (-62, -9, 44)))]; c.go(after(12, once(lambda: [c.go(lets_go(c, f, D, 30)) for f in round_(me, 90, 26)]))); yield from shut(me, 'c', L, 15 if L < 3 else 13); strip.say(('let go: it comes down on it, burning', 'let go: fire falls all round him', 'let go: fire falls, then the turf, then all goes up')[L - 1]); L == 2 and stands_burn(me, D, 12, 5); yield from falls(me, D, (54, 78, 84)[L - 1], (0, 20, 12)[L - 1], H)
        def g(): yield from dict(a=a_, b=b_, c=c_)[kind](); yield from back(me, x0, 122)
        return film(c, g(), rest={'b1': 19, 'c1': 2, 'c2': 30, 'a3': 7}.get(kind + str(L)))
    return looped(go)
def rule_(L):
    """two walk at him; the paw's clay reaches one. they walk about, he bites: only the one in dust goes up"""
    c, me, air, F, D = lay(1, 'a', 52, 122, ((92, 118), (148, 127))); a, b = F; come(c, a, b, n=26)
    def g():
        strip.say('two of them. his clay reaches one'); yield from me.stand(14); yield from fling(me, D, 0); fades(air); me.aura.lie.clear(); strip.say('it does no harm: it stays on him, ten seconds'); a.speed = b.speed = .9; a.way, b.way = lambda: (112, 126), lambda: (150, 116); yield from me.stand(24); a.way, b.way = lambda: (96, 124), lambda: (122, 117); yield from me.stand(22)
        strip.say('one bite, one spark: only the dusted one burns'); yield from throw(me, D, a); yield from wait(6); yield from back(me, 52, 122)
    return film(c, g(), rest=12)
rule = looped(rule_)
def swap_(L):
    """dust first, another weapon then: he shakes the clay off, his breath lights the coats he left on them"""
    c, me, air, F, D = lay(2, 'a', 56, 122, ((98, 120), (124, 126), (152, 118))); come(c, *F, n=28)
    def breath():
        for i in range(16):
            x, y, u = me.at('jaws')
            for k in ((i * .37) % 1 * .35, min(1, i / 7) * (.45 + .55 * ((i * .61) % 1))): b = air.add(x + 5 + 74 * k, me.y + 5 * k * math.sin(i * 2.4), lerp(u, 8, k), 4 + 7 * k, 3.5 + 6 * k, vx=3 * me.f, life=60); b.age = 20; b.step(c); b.T = c.t + 1 + k * 5; b.ex, b.dur, b.fire = 1.3, 9, 700
            i % 3 == 0 and c.lit(x + 30 + 3 * i, me.y + 2, 16); yield
    def g():
        strip.say('dust, dust and dust: nobody is hurt yet'); yield from me.stand(12); yield from fling(me, D, 0); yield from fling(me, D, 1); yield from third(me, D, 'a'); fades(air)
        strip.say('he shakes: another weapon. the coats stay on'); A = me.aura; A.lie.clear(); c.burst('dirt', me.x + 6, me.y, 6, 26, 3.4, lift=2.2, life=24, shape='flake', glow=True)
        A.grow = 0.; [me.mane.__setattr__('goal', 0)]; A.full = 0.
        for i in range(8): w = 1 - 2 * (i % 2); yield from me.play(Key(dict(chest=(1, 1 + w * .5), head=(2 + 2 * w, 2 - 2 * w), wing=.3 + .25 * w, tail=.3 * w, mane=.5 * w), 2, how='line'))
        yield from me.play(Key({}, 5, how='both')); me.calm = True; yield from me.stand(8); strip.say('any fire will do: his breath'); strip.tap('light'); yield from me.play(Key(dict(UPS), 7, how='both'), Key(dict(OUT, chest=(5, 2), head=(9, 3), hot=2), 2, 2, 'line')); c.go(breath()); yield from me.play(Key(dict(OUT, chest=(5, 2), head=(9, 3), hot=2), 14), Key({}, 6, -2, 'both')); me.calm = True
        A.grow = .06; me.mane.goal = 1.; strip.say('and back: the clay grows again'); yield from back(me, 56, 122)
    return film(c, g(), rest=12)
swap = looped(swap_)
from aura_fights import big, fight
