"""aura_play: chapter 1, the clips. the first two lights are each aura's own: a Boots a paw flings plates of clay, b Low Tide a wave runs out, one before him, one behind, c the ground lets go in a pillar.
each leaves dust another way: a patches, b a flat strip, c pillars; so the bite finds another fire in each"""
from aura_moves import *
def film(c, g, n=330):                              # as dust.film; the second round of looped() is as long as the first to the frame, or the dust would not close
    n_ = START.get('n'); end = []; me = c.me
    if n_: START['n'] = START['last'] + 1           # held frames (c.stop) are frames, but no time: the dust counts time
    def whole():
        yield from me.stand(2); yield from g; [setattr(p, 'rest', 0) for p in c.pieces]; leave(c, 5.); yield from emptied(c, 22); yield from wait(max(0, min(6 if isinstance(me.aura, Boots) else 12, getattr(c, 'until', 0) - c.t))); yield from me.stand(3); end.append(len(c.sc.frames) + 1); ENDS['last'] = c.t
        if n_: yield from me.stand(60)
    c.run(whole(), n=n_ or n); c.sc._close(); return c.sc.frames[:n_ or (end[0] if end else n)]
def back(me, x, y):                                 # home; a few px he slides back while he settles
    d = (x - me.x) * me.f; [setattr(p, 'rest', min(p.rest, 6)) for p in me.c.pieces]
    if abs(d) < 15 and abs(me.y - y) < 2 and me.dir == 'right': yield from me.play(Key(me.rest, 6, d, 'both')); me.x, me.y = x, y; me.calm = True
    else: yield from me.home(x, y)
def dusts_(me, B): me.spits = getattr(me, 'spits', 0) + 1; [setattr(b, 'spit', me.spits) for b in B]
def fling(me, D, i):
    """a: a forepaw is drawn back and thrown out: its clay goes off it in plates, low and far; where they break dust lies, and the cake"""
    c = me.c; A = me.aura; f = me.f; leg = ('ff', 'fn')[i % 2]; strip.tap('light')
    yield from me.play(Key(dict(hip=(-2, 3), chest=(-4, -3), head=(-5, -4), wing=.4, tail=.3, **{leg: (-3, 11)}), 6, how='both'), Key(dict(hip=(1, 0), chest=(4, 2), head=(6, 3), wing=-.3, **{leg: (13, 9)}), 2, 4, 'line'))
    t0 = c.t; x0, y0 = me.x + 16 * f, me.y; c.jolt = 2; far = (24, 50)[i % 2]; P = [(far + 12 * j, (3, -4, 5, -1)[j], 5 + 1.6 * j) for j in range((2, 3, 4)[me.L - 1])]; down = set(); dusts_(me, []); mine = me.spits
    def d(sc, t):
        for j, (r, dy, n) in enumerate(P):
            k = (t - t0 + 1) / n
            if k <= 1:
                x, y, u = x0 + (r - 6) * k * f, y0 + 2 + dy * k, 10 * (1 - k) + (9 + 3 * j) * math.sin(k * math.pi); sc.flat(Cell({(p, 0): 'g' for p in range(-4, 5)}), x, y); view(sc, bare({(fl(x - f * q - f * 3), fl(y - u + q * .3 * (k - .4)) + z): 's' if z == 0 else 'u' for q in range(3, 15) for z in range(2 - q // 9) if noise2(q // 3, t, j) > .3}), y); sc.put(Cell(shard(0, 0, (t - t0) * 40 * f + 50 * j, 11 - j, 5.4, me.L, j), True), x, y, lift=u, shadow=False)
            elif j not in down:
                down.add(j); x, y = x0 + (r - 6) * f, y0 + 2 + dy; A.lie.append([x, y, t, random.randrange(99), 0]); B = D.air.puff(x, y, 6, 9.5, 0 if f > 0 else 180, 1.2, n=2, life=112); [setattr(b, 'spit', mine) for b in B]; c.burst('dirt', x, y, 3, 5, 2.2, lift=1.4, life=16, shape='flake', glow=True)
                for o in c.foes: not o.hidden and abs(o.x - x) < 13 and abs(o.y - y) < 9 and D.seen.get((id(o), ('spit', mine)), 0) == 0 and (D.seen.update({(id(o), ('spit', mine)): t, (id(o), mine): t, (id(o), 'coat'): t}), D.give(o), o.hit(.8 * f, stun=9, scrap=False))
    c.each.append(d); yield from me.play(Key(dict(chest=(3, 2.5), head=(5, 3), **{leg: (9, 2)}), 2), Key({}, 5, -2, 'both'))
def roll(me, D, i):
    """b: he shoves it off with his chest: the tide runs out as one long wave; the second goes off his tail, behind him. who it passes wears it; it leaves a flat strip"""
    c = me.c; f = me.f * (1 if i % 2 == 0 else -1); strip.tap('light')
    if i % 2 == 0: yield from me.play(Key(dict(hip=(-4, 3), chest=(-6, 3), head=(-7, 3), wing=.4, tail=.3), 6, how='both'), Key(dict(hip=(2, 1), chest=(6, 7), head=(9, 12), wing=-.4, tail=-.2, fn=(4, 0), ff=(6, 0)), 2, 5, 'line'))
    else: yield from me.play(Key(dict(hip=(3, -2), chest=(3, 4), head=(5, 6), tail=1.2, wing=.2), 6, how='both'), Key(dict(hip=(-4, 5), chest=(-3, -3), head=(-3, -4), tail=-.6, wing=.7), 2, -4, 'line'))
    t0 = c.t; x0, y0 = me.x + 10 * f, me.y; far = (54, 72, 84)[me.L - 1]; n = 15; met = set(); L_ = [0]; c.jolt = 2; me.aura.lead += f; dusts_(me, [])
    def d(sc, t):
        a = t - t0 + 1
        if a > n + 7: return
        k = min(1, a / n); h = far * (1 - (1 - k) ** 1.8); die = max(0, (a - n * .6) / (n * .4 + 7))
        for j, (dy, up, back) in enumerate(((-6, 11, 26), (1, 17, 36), (7, 9, 22))):
            lo, hi = sorted((x0 + f * max(-4, h - back), x0 + f * (h - 4 * (j != 1)))); g = surf(lo, hi, y0 + dy + 1, up * (1 - .85 * die), t * 2, j + 2, f, 0, (14, 3) if f > 0 else (3, 14)); sc.flat(Cell(streaks(g, j)), 0, 0); view(sc, g, y0 + dy + 1)
        while L_[0] + 11 < h: L_[0] += 11; b = D.air.add(x0 + f * L_[0], y0 + 2 * (L_[0] % 2) - 1, 4, 10.5, 5.5, kind='low', life=112, k=.72); b.fix = .3
        for o in c.foes:
            if not o.hidden and id(o) not in met and 0 < (o.x - x0) * f < h + 5 and abs(o.y - y0) < 13: met.add(id(o)); D.give(o); o.hit(1.2 * f, stun=9, scrap=False)
    if i % 2 and me.L > 1: [setattr(D.air.add(me.x + q, me.y + 1, 4, 10.5, 5.5, kind='low', life=104, k=.6), 'fix', .3) for q in (-12, 0, 12)]
    c.each.append(d); yield from me.play(Key(dict(chest=(4, 5), head=(7, 9), wing=-.2) if f == me.f else dict(chest=(-2, -1), tail=-.5, wing=.4), 3), Key({}, 5, -1 if f == me.f else 4, 'both'))
def let_go(me, D, i):
    """c: head to the grass, then torn up: a pillar of dust stands where the ground let go, near, then far"""
    c = me.c; f = me.f; strip.tap('light'); yield from me.play(Key(dict(hip=(-1, 2), chest=(3, 7), head=(8, 13), wing=-.3, tail=.2), 6, how='both'), Key(dict(hip=(-1, 0), chest=(-3, -5), head=(-3, -10), wing=.7, mane=.6, tail=.3), 2, how='line'))
    me.aura.pull = 1.; dusts_(me, []); S = [(36, 0), (62, -2)][i % 2:i % 2 + 1] + [(48, 9)] * (me.L == 3 and i % 2) + [(-34, 2)] * (me.L > 1 and i % 2)
    for j, (r, dy) in enumerate(S):
        x, y = me.x + r * f, me.y + dy; c.go(geyser(me, x, y, (34, 42, 50)[me.L - 1] - 6 * j + 5 * (i % 2), i + j, 20, D.air))
        for o in c.foes:
            if not o.hidden and abs(o.x - x) < 15 and abs(o.y - y) < 11: c.go(jerk(c, o, D))
    yield from me.play(Key(dict(chest=(-2, -4), head=(-3, -8), wing=.6, mane=.5), 5), Key({}, 5, how='both'))
def jerk(c, o, D):                                  # he stumbles over ground that is no longer there
    yield from wait(2); D.give(o); o.hit(0, stun=16, scrap=False)
    for i in range(8): o.lift = 4 * math.sin((i + 1) / 9 * math.pi); yield
    o.lift = 0
BLOW = dict(a=fling, b=roll, c=let_go)
SAY = dict(a=('a paw flings its clay: one coat of dust', 'the other paw, further', 'he stamps: it flies off all four, all round', 'a bite: the fire goes from cake to cake'),
    b=('the tide runs out before him: one coat', 'and off his tail, behind him', 'he shakes: it runs out all round and back', 'a bite: the fire runs low along the strip'),
    c=('the ground lets go before him: one coat', 'and further off, a second coat', 'he jerks up: it lets go all round', 'a bite: the pillars go up one by one'))
def to(me, f, dx, y, speed=.6): f.speed = speed; f.way = lambda: (me.x + dx, y)
def bite(me, air, D, kind, speed=2.6):
    """teeth before him; from 2 on what he wears round his feet takes the fire too, and with it all that hangs behind him"""
    c = me.c; yield from teeth(me, air, speed=speed, back=4)
    if me.L == 1: return
    if kind == 'a': c.go(cakes_burn(me, D, me.aura))
    else: c.go(aura_burns(me, D, me.aura, 14)); kind == 'c' and c.go(after(8, once(lambda: [air.light(b.x, b.y, 3, only=[b]) for b in air.B if b.T is None and b.kind == 'hang'])))
def light(kind):
    def go(L):
        S = dict(a=(52, ((94, 120), (120, 126), (146, 119), (196, 125), (-30, 124)), 1), b=(98, ((140, 119), (54, 125), (164, 126), (30, 119), (215, 122)), 1), c=(76, ((112, 121), (138, 119), (42, 124), (124, 131), (170, 125)), 1))[kind]
        n = (2, 3, 5)[L - 1]; c, me, air, F, D = lay(L, kind, S[0], 122, S[1][:n]); x0 = me.x
        first = F[:2 if L == 1 else 3]; late = F[len(first):]
        for f in late: f.hidden = True
        come(c, *first, n=30); W3 = [(f, f.x - x0, f.y) for f in first]
        def g():
            strip.say(SAY[kind][0]); yield from me.stand(14); yield from BLOW[kind](me, D, 0); strip.say(SAY[kind][1]); yield from BLOW[kind](me, D, 1)
            strip.say(SAY[kind][2]); yield from third(me, D, kind)
            if L == 3: strip.say('two clean ones come'); [bring(c, f, S[1][3 + i][0] if kind != 'a' else (150, 26)[i], f.y, 20, (1, -1)[i] if kind == 'a' else (-1, 1)[i]) for i, f in enumerate(late)]
            yield from me.stand(8 if L < 3 else 14); strip.say(SAY[kind][3]); yield from bite(me, air, D, kind)
            if L == 1: pass
            elif L == 2: strip.say('through all who wear it'); yield from wait(10)
            else:
                strip.say('three coats go up: the clean ones are dusted'); yield from wait(30); rest = [f for f in F if not f.hidden and D.of(f)]
                if rest: z = min(rest, key=lambda f: abs(f.x - me.x)); (z.x - me.x) * me.f < 0 and (yield from me.turn('left' if me.f > 0 else 'right', 1)); strip.say('and once more'); yield from throw(me, D, z); yield from wait(4)
            if kind == 'c' and L < 3: yield from wait((4, 3)[L - 1])      # what he drew up needs its time to stand again
            for f in F: f.stunned = min(f.stunned, 9)
            yield from back(me, x0, 122)
        return film(c, g())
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
def falls(me, D, r, n, slabs=0):                    # c let go: what hung comes down burning
    c, A = me.c, me.aura; A.fire = c.t; c.go(fire_falls(me, D, r, n, slabs)); yield from me.play(Key(dict(OUT, chest=(3, 5), head=(6, 9), hot=2), 2, how='line')); c.jolt = 5; c.stop = 2; yield from me.play(Key(dict(OUT, chest=(3, 5), head=(6, 10), hot=2), 14)); A.fire = None; A.spend(); me.tint = None
    yield from me.play(Key({}, 8, how='both')); me.calm = True
def c_ahead(me): return [f for f in me.c.foes if not f.hidden and 0 < (f.x - me.x) * me.f < 100 and abs(f.y - me.y) < 16]
def out(me, air, stages, each=13):                  # a held: the bank drawn in and breathed out, as drawn
    B = yield from draw_in(me, air, stages, each); [D_.give(f, 3) for D_ in (me.D,) for f in c_ahead(me)]; yield from blow_out(me, air, B, stages); me.tint = None; me.mane.hot = 0
def lit(me, D, kind):                               # heavy tapped: what he wears burns, and what it left
    yield from aim(me)
    if kind == 'a': me.c.go(cakes_burn(me, D, me.aura)); [me.c.go(D.up(f, 9, 6 + 7 * i)) for i, f in enumerate(sorted(round_(me, 66), key=lambda f: abs(f.x - me.x))) if D.of(f)]
    else: yield from aura_burns(me, D, me.aura)
    for b in D.air.B:
        if b.T is None: D.air.light(b.x, b.y, 3, only=[b])
    yield from me.play(Key({}, 6, how='both')); me.calm = True
def heavy(kind):
    def go(L):
        x0 = dict(a=(56, 50, 66), b=(92, 88, 100), c=(84, 100, 100))[kind][L - 1]
        S = dict(a=(((98, 120), (300, 124)), ((14, 121), (-9, 125), (300, 119), (300, 125, 1)), ((20, 120), (-2, 126), (150, 112), (300, 119), (300, 126))),
            b=(((132, 120), (46, 124), (300, 121)), ((54, 119), (124, 125), (300, 118), (300, 125, 1)), ((56, 119), (146, 124), (166, 118), (34, 125), (300, 122), (300, 120))),
            c=(((122, 121), (300, 119)), ((66, 118), (140, 119), (170, 127), (26, 126, 1)), ((66, 118), (138, 119), (166, 127), (32, 126), (104, 98), (92, 138))))[kind][L - 1]
        c, me, air, F, D = lay(L, kind, x0, 122, S); N = [f for f in F if f.x < 250]
        for f in F: f.hidden = f.x > 250
        come(c, *N, n=26)
        def a_():
            if L == 1:
                strip.say('clay on it, one coat'); yield from me.stand(10); yield from fling(me, D, 0); strip.say('a bite, and it goes up'); yield from lit(me, D, 'a'); bring(c, F[1], 118, 122, 26); strip.say('dust for the next one'); yield from fling(me, D, 1)
                strip.say('held: he draws it in, and lets go, lit'); yield from out(me, air, 1, 15); return
            strip.say('each step leaves a cake. who treads on it is dusted'); yield from me.stand(12); to(me, F[0], -36, 122, 2.2); to(me, F[1], -60, 124, 2.2); strip.stick(1); yield from me.go(44 if L == 2 else 60, run=L == 3)
            if L == 3: to(me, F[2], 12, 124, 1.5); strip.stick(0, -1); strip.say('3: they burn as he walks, all along his way'); yield from me.go(0, -18, run=True); strip.stick(-1); yield from me.go(-60, run=True); strip.stick(0, 1); yield from me.go(0, 18, run=True)
            strip.stick(); L == 2 and (yield from me.turn('left', 1)); strip.say('the fire runs from cake to cake'); yield from lit(me, D, 'a')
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
            if L == 1: bring(c, F[1], me.x + 44, 119, 24); yield from me.stand(10)
            else: [to(me, f, dx, f.y, 1) for f, dx in zip(F, (-46, 44, 72, -70, 8, -12))]
            strip.say('held: everything rises'); c.go(after(12, once(lambda: [c.go(lets_go(c, f, D, 30)) for f in round_(me, 90, 26)]))); yield from shut(me, 'c', L, 15 if L < 3 else 13); strip.say(('let go: it comes down burning', 'let go: it comes down burning', 'let go: the turf itself comes down burning')[L - 1]); yield from falls(me, D, (54, 78, 84)[L - 1], (20, 42, 54)[L - 1], 6 * (L == 3))
        def g(): yield from dict(a=a_, b=b_, c=c_)[kind](); yield from back(me, x0, 122)
        return film(c, g())
    return looped(go)
def rule_(L):
    """two walk at him; the paw's clay reaches one. they walk about, he bites: only the one in dust goes up"""
    c, me, air, F, D = lay(1, 'a', 52, 122, ((92, 118), (134, 127))); a, b = F; come(c, a, b, n=26)
    def g():
        strip.say('two of them. his clay reaches one'); yield from me.stand(14); yield from fling(me, D, 0); air.B.clear(); me.aura.lie.clear(); strip.say('it does no harm: it stays on him, ten seconds'); a.speed = b.speed = .9; a.way, b.way = lambda: (112, 126), lambda: (150, 116); yield from me.stand(24); a.way, b.way = lambda: (96, 124), lambda: (122, 117); yield from me.stand(22)
        strip.say('one bite, one spark: only the dusted one burns'); yield from throw(me, D, a); yield from wait(6); yield from back(me, 52, 122)
    return film(c, g())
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
        strip.say('dust, dust and dust: nobody is hurt yet'); yield from me.stand(12); yield from fling(me, D, 0); yield from fling(me, D, 1); yield from third(me, D, 'a'); air.B.clear()
        strip.say('he shakes: another weapon. the coats stay on'); A = me.aura; A.lie.clear(); c.burst('dirt', me.x + 6, me.y, 6, 26, 3.4, lift=2.2, life=24, shape='flake', glow=True)
        A.grow = 0.; [me.mane.__setattr__('goal', 0)]; A.full = 0.
        for i in range(8): w = 1 - 2 * (i % 2); yield from me.play(Key(dict(chest=(1, 1 + w * .5), head=(2 + 2 * w, 2 - 2 * w), wing=.3 + .25 * w, tail=.3 * w, mane=.5 * w), 2, how='line'))
        yield from me.play(Key({}, 5, how='both')); me.calm = True; yield from me.stand(8); strip.say('any fire will do: his breath'); strip.tap('light'); yield from me.play(Key(dict(UPS), 7, how='both'), Key(dict(OUT, chest=(5, 2), head=(9, 3), hot=2), 2, 2, 'line')); c.go(breath()); yield from me.play(Key(dict(OUT, chest=(5, 2), head=(9, 3), hot=2), 14), Key({}, 6, -2, 'both')); me.calm = True
        A.grow = .06; me.mane.goal = 1.; strip.say('and back: the clay grows again'); yield from back(me, 56, 122)
    return film(c, g())
swap = looped(swap_)
from aura_fights import big, fight
