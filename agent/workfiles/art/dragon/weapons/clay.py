# clay.py: the forepaws in red clay. a: he pots the foe and breaks him, b: a crust on himself, c: a hill that spits fire. helpers in clay_kit.py
from clay_kit import *
def arms(L):
    c = Stage(); me = him(c, 52, 80, L)
    def g():
        strip.say(('wet red clay to the elbow, it drips', 'baked plates, they crack and flake', 'dark glaze, it runs, fire in its cracks')[L - 1]); yield from me.stand(26)
        me.calm = False; yield from me.play(Key(dict(chest=(-1, -1), head=(1, 2), fn=(7, 9), hot=1.2), 7, how='both'), Key(dict(chest=(-1, -1), head=(2, 3), fn=(8, 8), hot=1.6), 6), Key(dict(chest=(1, 2), head=(2, 2), fn=(4, 0), hot=1), 2, how='into')); splat(c, me.x + me.spot('near')[0], me.y, 0, L, .7); clod(c, me.x + me.spot('near')[0], me.y + 1, 6, L, 60); yield from me.settle(8)
        strip.stick(1); yield from me.go(34); strip.say('he runs'); yield from me.go(40, run=True); strip.stick(); yield from me.act('halt'); yield from me.turn('down'); strip.say('he stands'); yield from me.stand(10); yield from me.turn('left', 2); strip.stick(-1); yield from me.go(52 - me.x, run=True); strip.stick(); yield from me.turn('right')
    return film(c, g())
def crew(c, me, L, *at, big=()):                    # who comes in: each walks to his place and then on at him
    F = [Mud(c, x, y, i in big, L, hp=2) for i, (x, y) in enumerate(at)]
    for f in F: f.base = f.speed = .22; f.hidden = f.grip = True; f.way = lambda f=f: (me.x + (35 if f.x > me.x else -35), f.y)
    return F
def start(L, x=52, y=80): c = Stage(); me = him(c, x, y, L); [c.each.append(smear(me, n, 5, 7, ('ouw', 'sou', 'Won')[L - 1])) for n in ('near', 'far')]; return c, me
def a_rule(L):
    c, me = start(L); f, = crew(c, me, L, (87, 80)); h = Mud(c, 260, 82, False, L)
    def g():
        strip.say('one foe, no clay on him'); yield from enter(c, f); yield from slap(me, L, 'fn', [f], say='a slap: clay on his feet'); yield from me.stand(12); yield from slap(me, L, 'ff', [f], say='another: to his belly'); yield from me.stand(12); yield from both(me, L, [f], say='both paws: he wears it whole'); yield from me.stand(16)
        yield from exhale(me, L, [f], 'heavy: hot breath bakes him stiff'); yield from me.stand(14); yield from smash(me, L, f, 'heavy again: he breaks like a pot'); yield from me.stand(24)
        h.x = W + 14; h.base = 2.4; h.way = lambda: (me.x + 30, 82); strip.say('one without clay'); yield from wait(44); h.base = 0; yield from exhale(me, L, [h], 'the breath alone: warm, no more'); h.stunned = 14; yield from me.stand(26)
    return film(c, g())
def a_light(L):
    c, me = start(L); F = crew(c, me, L, *(((87, 79), (105, 84)) if L == 1 else ((87, 77), (91, 91)) if L == 2 else ((87, 75), (90, 90), (108, 81)))); a, b = F[:2]
    def g():
        strip.say('two come at him' if L < 3 else 'three come at him'); yield from enter(c, *F)
        hit = {1: [a], 2: [a, b], 3: F}[L]; yield from slap(me, L, 'fn', [a], say='a slap: clay on his feet'); yield from slap(me, L, 'ff', [a] if L < 3 else [a, b], say='the other paw: it climbs')
        yield from both(me, L, hit, say=('both paws: he wears it whole', 'both paws splash the next one too', 'both paws: all in the splash wear it')[L - 1]); yield from me.stand(16)
        o = b if L < 3 else F[2]; yield from me.go(o.x - 35 - me.x, o.y - me.y); yield from knead(me, L, o, 'held: his paw works it in, coat by coat'); strip.say('clay makes them slow'); yield from me.stand(34)
    return film(c, g())
def a_heavy(L):
    c, me = start(L); F = crew(c, me, L, *(((87, 80), (108, 84)), ((87, 80), (128, 81), (146, 86)), ((87, 80), (106, 73), (111, 90)))[L - 1]); a, b = F[:2]
    def g():
        yield from enter(c, *F); yield from both(me, L, F if L == 3 else [a], n=2, say='both paws: clay on him')
        yield from exhale(me, L, F[:1], 'heavy: the breath bakes him')
        if L == 1: yield from smash(me, L, a, 'heavy again: his sherds cut the next')
        elif L == 2: yield from slap(me, L, 'fn', [a], say='a slap on the pot: it slides into them')
        else: c.go(leap(c, F[1:], 9)); yield from smash(me, L, a, 'his fire bakes the others too')
        yield from me.stand(8); G = crew(c, me, L, *((88, 80), (108, 80)) if L == 1 else ((88, 76), (92, 92), (110, 82)) if L == 2 else ((88, 74), (91, 92), (108, 82), (126, 75))); strip.say('more of them')
        for f in F: f.way = lambda f=f: (W + 40, f.y); f.base = 2
        yield from enter(c, *G)
        yield from both(me, L, G, n=2, say='clay on all of them')
        yield from kiln(me, L, G, (2, 3, 3)[L - 1], 'held: his breath becomes a kiln', 'let go: all of them crack at once'); yield from me.stand(26)
    return film(c, g())
def leap(c, K, n):                                  # level 3: the fire out of the broken one runs over to who still wears clay
    while c.foes[0].hidden is not True: yield
    yield from wait(5)
    for f in K: not f.hidden and f.clay and f.bake()
    yield from wait(n)
    for f in K:
        if not f.hidden and f.clay: f.crack(0, 6, 20); yield from wait(6)
# b: the crust
def b_start(L, x=70): c, me = start(L, x); crusted(me); return c, me
def b_rule(L):
    c, me = b_start(L); f, = crew(c, me, L, (105, 80)); f.hp = 9; f.base = .5
    def g():
        yield from enter(c, f); yield from slap(me, L, 'fn', [f], say='a blow: the clay sticks to him'); yield from me.stand(14); yield from slap(me, L, 'ff', [f], say='a second plate'); yield from me.stand(16)
        for i in range(2): strip.say('he is struck: the plate goes, not he' if not i else 'and its sherds fly at who struck'); f.x = min(f.x, me.x + 44); yield from strikes(f, me, L); yield from me.stand(18)
        strip.say('bare: now it hurts him'); f.x = min(f.x, me.x + 44); yield from strikes(f, me, L); yield from me.hurt(); yield from me.stand(16)
    return film(c, g())
def b_light(L):
    c, me = b_start(L, 84); a, b = crew(c, me, L, (119, 80), (49, 82)); a.hp = b.hp = 9; b.base = .3
    def g():
        yield from enter(c, a, b); n = 0
        for w in ('fn', 'ff'): yield from slap(me, L, w, [a], say='every blow sticks a plate to him')
        yield from both(me, L, [a], say='both paws: the third'); a.way = lambda: (me.x + 38, 82); strip.say('from behind: a plate takes it'); yield from strikes(b, me, L); yield from me.stand(8)
        yield from wallow(me, L, (2, 3, 3)[L - 1], 'held: he wallows, a plate a turn' if L < 3 else 'held: he wallows, two plates a turn'); strip.say(('three plates, and he is slow', 'four plates, baked, and he is slow', 'five plates of glaze, and he is slow')[L - 1]); yield from me.go(20, speed=.6); yield from me.stand(14)
    return film(c, g())
def b_heavy(L):
    c, me = b_start(L, 90); F = crew(c, me, L, (128, 80), (54, 84), (140, 92)); [setattr(f, 'hp', 3) for f in F]
    def g():
        c.go(after(12, enter(c, *F, n=26))); yield from wallow(me, L, (2, 3, 3)[L - 1] + (L == 1), 'light held: he takes the earth on'); strip.say('they come from both sides'); yield from me.stand(6); yield from shake(me, L, 'heavy: all of it off, all round him'); yield from me.stand(4)
        for f in F: f.way = lambda f=f: (W + 40 if f.x > me.x else -40, f.y); f.base = 2.4
        G = crew(c, me, L, (126, 79), (54, 83)); [setattr(f, 'hp', 2) for f in G]; c.go(after(44, enter(c, *G, n=36))); yield from wallow(me, L, (2, 3, 3)[L - 1] + (L == 1), 'light held: once more')
        yield from fired(me, L, (2, 3, 3)[L - 1], 'held: he bakes it on himself', ('baked: each plate stands a blow more', 'baked hard: each stands a blow more', 'full: they burst, the fire behind them')[L - 1])
        if L < 3: yield from strikes(G[0], me, L); yield from me.stand(6); G[1].x = max(G[1].x, me.x - 46); yield from strikes(G[1], me, L); strip.say('and it is still on him')
        yield from me.stand(24)
    return film(c, g())
# c: the fire hill
SPOTS = {1: [(22, 0), (38, 4)], 2: [(22, -2), (38, 6), (54, -3)], 3: [(20, -5), (28, 9), (42, 1), (56, -7), (62, 7)]}
def heap_(me, h, L, n=3, say=()):
    MODE['c'] = lambda me, L, F, x: h.grow(); me.mode = 'c'
    for i in range(n): yield from (slap(me, L, ('fn', 'ff')[i % 2], [], say=say[i] if i < len(say) else None) if i < 2 else both(me, L, [], say=say[i] if i < len(say) else None))
def stoke(me, h, L, say=None, spots=None):
    c = me.c; strip.tap('heavy'); say and strip.say(say); yield from me.play(Key(dict(hip=(-1, 2), chest=(-3, 1), head=(-4, 1), hot=2, wing=.5), 7, how='both')); breath(c, me, 9, max(20, abs(h.x - me.x) - 26), 5, min(3, L), 3); yield from me.play(Key(dict(chest=(1, 5), head=(3, 8), grin=1, hot=2, wing=-.2), 3), Key(dict(chest=(1, 6), head=(4, 9), grin=1, hot=2, wing=-.1), 4)); h.spit(spots or SPOTS[L]); yield from me.play(Key(dict(chest=(1, 5), head=(3, 7), hot=1.5), 5), Key({}, 8, how='both'))
def c_rule(L):
    c, me = start(L, 48); h = Hill(c, 82, 82, L); f, = crew(c, me, L, (120, 86)); f.hp = 2; f.way = lambda: (102, 86); f.base = .1
    def g():
        yield from me.stand(6); yield from heap_(me, h, L, 3, ('a slap: a heap of earth', 'another: it grows', 'both paws: a hill, three sizes')); yield from enter(c, f); f.x = 120
        yield from stoke(me, h, L, 'heavy: he breathes into its foot'); strip.say('it throws fire where the shadows lie'); yield from me.stand(40); h.size = 0; strip.say('no hill: he only scorches the grass'); yield from me.stand(12); strip.tap('heavy'); breath(c, me, 9, 30, 5, 1, 2); burnt(c, me.x + 46, me.y + 2, 10); yield from me.play(Key(dict(chest=(1, 5), head=(3, 8), grin=1, hot=2), 5), Key({}, 12, how='both')); yield from me.stand(14)
    return film(c, g())
def c_light(L):
    c, me = start(L, 44); h = Hill(c, 78, 82, L); F = crew(c, me, L, *((116, 84), (134, 82), (150, 86))[:1 + L]); [setattr(f, 'hp', 1) for f in F]
    for f in F: f.way = lambda f=f: (h.x + 24, f.y)
    def g():
        yield from me.stand(6); yield from heap_(me, h, L, 3, ('he heaps up earth', 'it grows', 'three slaps, three sizes')); strip.say('it stands in their way'); yield from enter(c, *F); yield from me.stand(16)
        G = gutter(c, h, L, 50 + 14 * L); strip.press('light'); strip.say('held: he digs a gutter from its foot'); y0 = me.y; yield from me.go(8, 9, turn=False)
        for i in range(3):
            yield from me.play(Key(dict(fn=(12, 6), chest=(2, 2), head=(1, 2)), 4, how='both'), Key(dict(fn=(0, 0), chest=(-2, 4), head=(0, 4), tail=.5, swing=3), 4, how='into')); c.burst('dirt', me.x + 30, me.y - 4, 2, 8, 2.4, 0, 70, lift=2, shape='chip', rest=20, glow=False)
            for _ in range(5): G['dug'] = min(50 + 14 * L, G['dug'] + (50 + 14 * L) / 15); yield
        strip.let('light'); h.hot = 1.; G['t'] = c.t; h.size = 2; strip.say('there the fire runs'); yield from me.go(-8, -9, turn=False); yield from me.stand(46)
    return film(c, g())
def c_heavy(L):
    c, me = start(L, 44); h = Hill(c, 78, 82, L); hs = [h] + [Hill(c, x, y, L) for x, y in ((112, 74), (142, 86))[:L - 1]]; F = crew(c, me, L, *((h.x + dx + 2, h.y + dy) for dx, dy in SPOTS[L][:3])); [setattr(f, 'hp', 1) for f in F]
    for f in F: f.base = .04
    def g():
        yield from me.stand(4); yield from heap_(me, h, L, 3, ('he heaps up earth',)); yield from enter(c, *F, n=30); yield from stoke(me, h, L, 'heavy: it throws what he breathes in'); yield from me.stand(28)
        up = lambda: (h.grow(), [c.go(after(4 + 5 * i, (o.grow(2 + (L == 3)) for _ in (0,)))) for i, o in enumerate(hs[1:])]); MODE['c'] = lambda *a: up(); yield from both(me, L, [], say=('both paws put back what it lost', 'both paws: a second one behind it', 'both paws: two more behind it')[L - 1]); G = crew(c, me, L, *((108, 88), (126, 78)) if L == 1 else ((100, 90), (124, 84), (140, 72))); [setattr(f, 'hp', 1) for f in G]; [setattr(f, 'base', .04) for f in G]
        c.go(enter(c, *G, n=40)); n = (2, 3, 3)[L - 1]; strip.press('heavy', n); strip.say('held: he keeps blowing, it swells'); yield from me.play(Key(dict(hip=(-2, 3), chest=(-3, 1), head=(-4, 0), hot=2, wing=.8), 8, how='both'), Key(dict(chest=(1, 5), head=(3, 8), grin=1, hot=2, wing=.2), 3))
        for i in range(n):
            breath(c, me, 15, 12, 3.5 + i, min(3, i + 1), 3); strip.stage(i + 1)
            for j in range(17): h.swell = min(1, (i + (j + 1) / 17) / n); h.hot = 1.; me.m = {**me.m, 'chest': (1 + i * .5, 5 + j // 3 % 2), 'wing': .2 + .2 * i + .1 * (j // 3 % 2)}; me.tremble = i > 1; yield
        me.tremble = 0; strip.let('heavy'); strip.say('let go: it blows its top off'); h.blow()
        for i, o in enumerate(hs[1:]): c.go(after(9 + 8 * i, (o.blow() for _ in (0,))))
        yield from me.play(Key(dict(chest=(-4, 0), head=(-5, -3), hot=2, wing=1, tail=.8), 3, -3), Key({}, 12, how='both')); yield from me.stand(34)
    return film(c, g())
def a_big(L):
    c, me = start(L, 56, 84); f, = crew(c, me, L, (96, 84), big=(0,)); f.hp = 9; f.way = lambda: (96, 84)
    def g():
        yield from enter(c, f, n=34); yield from slap(me, L, 'fn', [f], say='he is too big to wear it whole'); yield from both(me, L, [f], n=2, say='clay to his knees is enough'); yield from exhale(me, L, [f], 'heavy: his legs are baked to the ground'); f.baked = 170
        strip.say('he cannot turn: walk round behind him'); strip.stick(1, -1); yield from me.go(22, -16, run=True); strip.stick(1); yield from me.go(52, 0, run=True); strip.stick(0, 1); yield from me.go(6, 16, run=True); strip.stick(); yield from me.turn('left')
        yield from me.go(f.x + 36 - me.x, f.y - me.y, turn=False); yield from smash(me, L, f, 'heavy: from behind, into the baked leg'); f.stunned = 40; f.dir = 'right'; yield from me.stand(12); strip.say('and he bleeds sherds'); yield from me.stand(16); f.wreck(1.6, 14, -1); yield from me.stand(20)
    return film(c, g())
def a_fight(L):
    c, me = start(L, 50); F = crew(c, me, L, (85, 80), (103, 87), (104, 72)); B, = crew(c, me, L, (106, 80), big=(0,)); B.hp = 9; a, b, d = F
    def g():
        yield from enter(c, *F); yield from both(me, L, F, n=2, say='clay on all three'); yield from exhale(me, L, [a], 'one is baked'); yield from slap(me, L, 'fn', [a], say='and shoved into the others'); [f.clay and not f.hidden and f.bake() for f in F]; yield from wait(6)
        for f in F: not f.hidden and f.crack(1, 6)
        strip.say('a big one: he glides past it'); c.go(enter(c, B, n=26)); B.way = lambda: (106, 80); yield from me.stand(6); strip.stick(1); c.go(slide(me, -16, 26)); yield from me.glide(); strip.stick(); yield from me.turn('left'); B.dir = 'left'
        yield from me.go(max(B.x + 38, me.x) - me.x or .1, B.y - me.y, turn=False); me.dir = 'left'; B.dir = 'right'; yield from slap(me, L, 'fn', [B], say='slap, slap'); yield from both(me, L, [B], n=2); yield from kiln(me, L, [B], 3, 'held: the kiln', 'let go'); B.hidden or B.wreck(2, 15, -1); fireball(c, B.x, B.y, 1.7, 8, 16); yield from me.stand(22)
    return film(c, g())
def slide(me, dy, n):
    for i in range(n): me.y += dy / n; yield
def b_big(L):
    c, me = b_start(L, 78); f, = crew(c, me, L, (122, 82), big=(0,)); f.hp = 9; f.base = .5; f.way = lambda: (me.x + 42, 82)
    def g():
        yield from wallow(me, L, 3, 'light held: he armours himself first'); strip.say('the big one comes'); yield from enter(c, f, n=34)
        for t in ('its blow breaks a plate, not him', 'and the sherds break its stand'): strip.say(t); yield from strikes(f, me, L); yield from slap(me, L, 'fn', [f], say='he answers, and has it back')
        yield from fired(me, L, 3, 'held: bakes them hard', 'let go'); strip.say('now its blow does nothing'); yield from strikes(f, me, L); yield from me.stand(4); yield from shake(me, L, 'heavy: and all of it in its face'); f.wreck(1.8, 14, 1); yield from me.stand(18)
    return film(c, g())
def b_fight(L):
    c, me = b_start(L, 92); F = crew(c, me, L, (128, 80), (55, 84), (140, 90)); B, = crew(c, me, L, (136, 82), big=(0,)); B.hp = 9; B.way = lambda: (me.x + 42, 82); [setattr(f, 'hp', 1) for f in F]
    def g():
        yield from enter(c, *F[:2]); yield from slap(me, L, 'fn', [F[0]], say='a blow, a plate'); yield from slap(me, L, 'ff', [F[0]]); strip.say('struck from behind: sherds go back'); yield from strikes(F[1], me, L); c.go(after(8, enter(c, F[2]))); yield from wallow(me, L, 3, 'held: he wallows, two plates a turn'); yield from shake(me, L, 'heavy: off with it'); yield from me.stand(4)
        strip.say('bare, and the big one comes'); strip.stick(1); yield from me.go(46, run=True); strip.stick(-1); yield from me.turn('left'); yield from me.glide(); strip.stick(); yield from me.turn('right'); strip.stick(1); yield from me.go(44, run=True); strip.stick(); c.go(enter(c, B, n=40)); yield from wallow(me, L, 3, 'held: five plates'); B.way = lambda: (me.x + 42, 82); strip.say('one is lost, one goes back'); yield from strikes(B, me, L); yield from fired(me, L, 3, 'held: the fire under them', 'let go: he goes off'); B.wreck(2.2, 15, 1); yield from me.stand(24)
    return film(c, g())
def c_big(L):
    c, me = start(L, 50, 82); h = Hill(c, 84, 84, L); f, = crew(c, me, L, (110, 80), big=(0,)); f.hp = 9; f.way = lambda: (110, 80)
    def g():
        yield from me.stand(4); yield from heap_(me, h, L, 2, ('he builds in its way', 'and higher')); yield from enter(c, f, n=34); yield from heap_(me, h, L, 1, ('right under its nose',)); yield from stoke(me, h, L, 'heavy: it stands where the lumps fall', [(26, -4), (34, 2), (24, 3)]); yield from me.stand(14); yield from both(me, L, [], say='put back what it lost')
        strip.press('heavy', 3); strip.say('held: it swells'); yield from me.play(Key(dict(chest=(1, 5), head=(3, 8), grin=1, hot=2, wing=.4), 8, how='both'))
        for i in range(3):
            breath(c, me, 13, 14, 4 + i, i + 1, 3); strip.stage(i + 1)
            for j in range(15): h.swell = (i + (j + 1) / 15) / 3; h.hot = 1.; me.m = {**me.m, 'chest': (1 + i * .5, 5 + j // 3 % 2), 'wing': .4 + .2 * i}; yield
        strip.let('heavy'); strip.say('let go: the hill goes up in its face'); h.blow(); f.wreck(2.4, 16, 1.2); yield from me.play(Key(dict(chest=(-4, 0), head=(-5, -3), hot=2, wing=1, tail=.8), 3, -3), Key({}, 12, how='both')); yield from me.stand(26)
    return film(c, g())
def c_fight(L):
    c, me = start(L, 46, 78); h = Hill(c, 80, 80, L); o1, o2 = Hill(c, 112, 70, L), Hill(c, 142, 86, L); F = crew(c, me, L, (102, 76), (109, 90), (122, 82)); B, = crew(c, me, L, (122, 84), big=(0,)); B.hp = 9; B.way = lambda: (120, 84); [setattr(f, 'hp', 1) or setattr(f, 'base', .05) for f in F]
    def g():
        c.go(after(20, enter(c, *F, n=34))); yield from heap_(me, h, L, 3, ('he heaps', 'and heaps', 'a hill between him and them')); yield from stoke(me, h, L, 'heavy: fire falls on them'); yield from me.stand(12)
        strip.say('round it, and two more'); MODE['c'] = lambda *a: (h.grow(), o1.grow(3), c.go(after(5, (o2.grow(3) for _ in (0,))))); yield from both(me, L, [], say='both paws: two more behind it'); c.go(enter(c, B, n=30)); G = crew(c, me, L, (102, 92), (146, 70)); [setattr(f, 'hp', 1) or setattr(f, 'base', .05) for f in G]; c.go(enter(c, *G, n=34)); strip.stick(-1); yield from me.turn('left'); yield from me.go(-12, run=True); strip.stick(); yield from me.turn('right'); strip.stick(1); yield from me.go(46 - me.x + .1, run=True); strip.stick()
        strip.press('heavy', 3); strip.say('held: all three swell'); yield from me.play(Key(dict(chest=(1, 5), head=(3, 8), grin=1, hot=2, wing=.4), 8, how='both'))
        for i in range(3):
            breath(c, me, 13, 14, 4 + i, i + 1, 3); strip.stage(i + 1)
            for j in range(15):
                for q in (h, o1, o2): q.swell = (i + (j + 1) / 15) / 3; q.hot = 1.
                me.m = {**me.m, 'chest': (1 + i * .5, 5 + j // 3 % 2), 'wing': .4 + .2 * i}; me.tremble = i > 1; yield
        me.tremble = 0; strip.let('heavy'); strip.say('let go: one lights the next'); h.blow(); c.go(after(9, (o1.blow() for _ in (0,)))); c.go(after(18, ((o2.blow(), B.hidden or B.wreck(2.4, 16, 1)) for _ in (0,)))); yield from me.play(Key(dict(chest=(-4, 0), head=(-5, -3), hot=2, wing=1, tail=.8), 3, -3), Key({}, 12, how='both')); yield from me.stand(34)
    return film(c, g())
SCENES = {n: globals()[n] for n in 'arms a_rule a_light a_heavy a_big a_fight b_rule b_light b_heavy b_big b_fight c_rule c_light c_heavy c_big c_fight'.split()}; LEVELS = dict(a_rule=(1,), b_rule=(1,), c_rule=(1,), a_big=(2,), b_big=(2,), c_big=(2,), a_fight=(3,), b_fight=(3,), c_fight=(3,))
