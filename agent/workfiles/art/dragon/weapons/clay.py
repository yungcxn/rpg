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
def set_(F, **k): [setattr(f, n, v) for f in F for n, v in k.items()]; return F
def a_rule(L):
    c, me = start(L); f, = crew(c, me, L, (92, 80)); h, = crew(c, me, L, (92, 81))
    def g():
        strip.say('one foe, no clay on him'); yield from enter(c, f); yield from slap(me, L, 'fn', [f], say='a slap: clay on his feet'); yield from me.stand(8); yield from slap(me, L, 'ff', [f], say='another: to his belly'); yield from me.stand(8); yield from both(me, L, [f], say='both paws: he wears it whole'); yield from me.stand(12)
        yield from exhale(me, L, [f], 'heavy: hot breath bakes him stiff'); yield from me.stand(10); yield from smash(me, L, f, 'heavy again: he breaks like a pot'); strip.say('one without clay'); yield from enter(c, h); h.base = 0
        yield from exhale(me, L, [h], 'the breath alone: warm, no more'); h.stunned = 14; yield from me.stand(16)
    return film(c, g())
def a_light(L):
    c, me = start(L); F = crew(c, me, L, *(((92, 80), (118, 84)), ((92, 78), (116, 88), (134, 78)), ((92, 78), (112, 94), (134, 76)))[L - 1]); a, b = F[:2]
    def g():
        strip.say('two come at him' if L < 2 else 'three come at him'); yield from enter(c, *F)
        if L == 1:
            yield from slap(me, L, 'fn', [a], say='a slap: clay on his feet'); yield from slap(me, L, 'ff', [a], say='the other paw: it climbs'); yield from both(me, L, [a], say='both paws: he wears it whole'); yield from me.stand(6); yield from slap(me, L, 'fn', [a], say='too slow to get away', kill=True)
            b.way = lambda: (me.x + 38, me.y); yield from me.go(16, 3); yield from knead(me, L, b, 'held: a coat a stroke, and under'); yield from me.stand(10)
        elif L == 2:
            yield from slap(me, L, 'fn', [a], say='clay on the first'); yield from both(me, L, [a], n=2, say='and to his ears'); yield from exhale(me, L, [a], 'heavy: baked'); set_(F[1:], way=None); yield from me.stand(6); yield from slap(me, L, 'fn', [a], say='a slap on the pot: it slides'); strip.say('and bursts on whom it meets'); yield from me.stand(34)
        else:
            yield from both(me, L, F, n=2, say='both paws: the splash coats all three'); yield from me.stand(4); yield from knead(me, L, a, 'held: his hot paw bakes him in it', 'bake'); set_(F[1:], way=None); yield from me.stand(6); c.go(leap(c, a, F[1:], 7)); yield from slap(me, L, 'ff', [a], say='a slap: the pot slides into them'); strip.say('its fire bakes them, and they crack'); yield from me.stand(46)
    return film(c, g())
def a_heavy(L):
    c, me = start(L, 56); F = crew(c, me, L, *(((92, 74), (100, 92), (122, 79)), ((92, 78), (99, 97), (112, 78), (130, 80), (148, 77)), ((92, 80), (112, 67), (108, 95), (134, 80)))[L - 1]); a, b = F[:2]; wet = F if L == 3 else F[:2]
    def g():
        yield from enter(c, *F); set_(F[1:], way=None); yield from both(me, L, wet, n=3, say='both paws: clay on both' if L < 3 else 'both paws: clay on all of them'); yield from exhale(me, L, wet if L < 3 else [a], 'heavy: the breath bakes them' if L < 3 else 'heavy: the breath bakes one')
        if L == 3: c.go(leap(c, a, F[1:], 5, False))
        yield from smash(me, L, a, ('heavy again: his sherds cut the next', 'heavy again: they go through the row', 'he breaks, his fire bakes the others')[L - 1], **(dict(wide=36, reach=92, n=11) if L == 2 else dict(deal=False) if L == 3 else dict(wide=90, reach=52))); yield from me.stand((8, 8, 26)[L - 1])
        yield from rear(me, L, F[1:2] if L < 3 else F[1:], (2, 3, 3)[L - 1], 'held: he rears, higher and higher', 'down: the ground cracks him' if L < 3 else 'down: all of them crack at once'); yield from me.stand(16)
    return film(c, g())
def b_start(L, x=70): c, me = start(L, x); crusted(me); return c, me
def b_rule(L):
    c, me = b_start(L); f, h = crew(c, me, L, (108, 80), (112, 80)); f.hp = 9; f.base = .5; h.base = .5
    def g():
        yield from enter(c, f); yield from slap(me, L, 'fn', [f], say='a blow: the clay sticks to him'); yield from me.stand(8); yield from slap(me, L, 'ff', [f], say='a second plate'); yield from me.stand(10)
        f.hp = 2; strip.say('he is struck: the plate goes, not he'); f.x = min(f.x, me.x + 46); yield from strikes(f, me, L); yield from me.stand(18); strip.say('and its sherds fly at who struck'); f.x = min(f.x, me.x + 48); yield from strikes(f, me, L); yield from me.stand(8)
        strip.say('bare: now it hurts him'); yield from enter(c, h); h.x = min(h.x, me.x + 46); yield from strikes(h, me, L); yield from me.hurt(); yield from me.stand(8)
    return film(c, g())
def b_light(L):
    c, me = b_start(L, 92); a, b, d, e = crew(c, me, L, (130, 80), (54 if L < 3 else 40, 82), (140, 88), (40, 80)); set_((a, b, d, e), hp=9, base=.3)
    def g():
        yield from enter(c, a, *((b,) if L != 2 else ())); yield from slap(me, L, 'fn', [a], say='every blow sticks a plate to him')
        if L < 3: yield from slap(me, L, 'ff', [a], say='he goes after it: the second')
        yield from both(me, L, [a], say='both paws: one more')
        if L == 1: b.hp = 1; b.x = max(b.x, me.x - 46); strip.say('from behind: a plate takes it, he pays'); yield from strikes(b, me, L); yield from me.stand(6); a.hp = 1; a.way = lambda: (me.x + 34, 80); yield from wallow(me, L, 2, 'held: he wallows, a plate a turn'); strip.say('three plates, and he is slow')
        elif L == 2: set_((a, b, d), hp=1); a.way = lambda: (me.x + 34, 80); c.go(enter(c, b, d)); b.way = lambda: (me.x - 34, 82); b.base = 2.6; yield from me.stand(34); yield from wallow(me, L, 3, 'held: he wallows, a wave to each side'); strip.say('who stood there lies in it')
        else: a.hp = 1; b.hp = 9; b.x = 40; b.way = None; a.way = lambda: (me.x + 34, 80); yield from wallow(me, L, 2, 'held: he wallows, two plates a turn'); b.hp = 1; b.way = lambda: (me.x - 46, 82); b.base = 2.6; yield from me.stand(8); yield from hit_(me, L, b); strip.say('his sherds lie there and burn'); e.y = b.y; e.way = lambda: (me.x - 30, b.y); yield from enter(c, e, v=3.2); e.base = 1.4; yield from me.stand(12)
        yield from me.go(14, speed=.6); yield from me.stand(8)
    return film(c, g())
def hit_(me, L, f): f.x = max(f.x, me.x - 46) if f.x < me.x else min(f.x, me.x + 46); strip.say('struck: glass and fire go back'); yield from strikes(f, me, L)
def b_heavy(L):
    c, me = b_start(L, 90); F = crew(c, me, L, (128, 80), (52, 84), (142, 91)); G = crew(c, me, L, (128, 79), (52, 83)); set_(F + G, hp=1)
    def g():
        c.go(enter(c, *F)); n = (2, 3, 3)[L - 1]; yield from me.stand(6); set_(F, hp=9); yield from wallow(me, L, n, 'light held: he takes the earth on'); strip.say('they come from both sides'); yield from me.stand(8); set_(F, hp=1); yield from shake(me, L, 'heavy: all of it off, all round him')
        c.go(after(14, enter(c, *G))); set_(G, hp=9); yield from wallow(me, L, n, 'light held: once more'); yield from fired(me, L, n, 'held: he bakes it on himself', ('baked: each plate stands a blow more', 'baked hard, and hot to touch', 'full: they burst, the fire behind them')[L - 1])
        if L < 3:
            for f in G: f.hp = 1; f.x = max(f.x, me.x - 46) if f.x < me.x else min(f.x, me.x + 46); yield from strikes(f, me, L); L == 2 and fireball(c, f.x, f.y, .9); yield from me.stand(5)
            strip.say('and it is still on him' if L < 2 else 'who strikes it burns, and it stays on')
        yield from me.stand(20)
    def due():
        while me.tint is None: yield
        [f.hidden or f.wreck(2, 5, 1 if f.x > me.x else -1) for f in G]
    L == 3 and c.each.append(lambda sc, t, q=[0]: me.tint and not q[0] and (q.__setitem__(0, 1), [f.hidden or f.wreck(2, 5, 1 if f.x > me.x else -1) for f in G]))
    return film(c, g())
SPOTS = {1: [(24, 0), (40, 4)], 2: [(24, -2), (40, 6), (56, -3)], 3: [(22, -5), (30, 9), (44, 1), (58, -7), (64, 7)]}
def heap_(me, h, L, n=3, say=(), more=()):
    def up(*a): h.grow(2 if n == 2 and h.size else 1); a[2] is BOTH and [me.c.go(later(4 + 5 * i, o.grow, 3)) for i, o in enumerate(more)]
    MODE['c'] = lambda me, L, F, x: up(me, L, F); me.mode = 'c'
    for i in range(n): last = i == n - 1; yield from (slap(me, L, ('fn', 'ff')[i % 2], NONE, say=say[i] if i < len(say) else None) if not last else both(me, L, BOTH, say=say[i] if i < len(say) else None))
class _L(list): pass
NONE, BOTH = _L(), _L()
def stoke(me, h, L, say=None, spots=None):
    c = me.c; strip.tap('heavy'); say and strip.say(say); yield from me.play(Key(dict(hip=(-1, 2), chest=(-3, 1), head=(-4, 1), hot=2, wing=.5), 7, how='both')); breath(c, me, 9, max(24, abs(h.x - me.x) - 26), 5, min(3, L), 3); yield from me.play(Key(dict(chest=(1, 5), head=(3, 8), grin=1, hot=2, wing=-.2), 3), Key(dict(chest=(1, 6), head=(4, 9), grin=1, hot=2, wing=-.1), 4)); h.spit(spots or SPOTS[L]); yield from me.play(Key(dict(chest=(1, 5), head=(3, 7), hot=1.5), 5), Key({}, 8, how='both'))
def swell(me, L, hs, n, say, end, k=14):
    c = me.c; strip.press('heavy', n); strip.say(say); yield from me.play(Key(dict(hip=(-2, 3), chest=(-3, 1), head=(-4, 0), hot=2, wing=.8), 7, how='both'), Key(dict(chest=(1, 5), head=(3, 8), grin=1, hot=2, wing=.2), 3))
    for i in range(n):
        breath(c, me, k - 2, 20, 3.5 + i, min(3, i + 1), 3); strip.stage(i + 1)
        for j in range(k):
            for h in hs: h.swell = min(1, (i + (j + 1) / k) / n); h.hot = 1.
            me.m = {**me.m, 'chest': (1 + i * .5, 5 + j // 3 % 2), 'wing': .2 + .2 * i + .1 * (j // 3 % 2)}; me.tremble = i > 1; yield
    me.tremble = 0; strip.let('heavy'); strip.say(end); hs[0].blow(len(hs) == 1)
    for i, o in enumerate(hs[1:]): c.go(later(9 + 9 * i, o.blow, i == len(hs) - 2))
    yield from me.play(Key(dict(chest=(-4, 0), head=(-5, -3), hot=2, wing=1, tail=.8), 3, -3), Key({}, 12, how='both'))
def c_rule(L):
    c, me = start(L, 44); h = Hill(c, 88, 82, L); f, = crew(c, me, L, (112, 83)); f.hp = 1; f.way = None
    def g():
        yield from me.stand(4); yield from heap_(me, h, L, 3, ('a slap: a heap of earth', 'another: it grows', 'both paws: a hill, three sizes')); yield from enter(c, f); f.way = None
        yield from stoke(me, h, L, 'heavy: he breathes into its foot'); strip.say('fire falls where the shadows lie'); yield from me.stand(34); h.size = 0; strip.say('no hill: he only scorches the grass'); yield from me.stand(8); strip.tap('heavy'); breath(c, me, 9, 34, 7, 1); burnt(c, me.x + 46, me.y + 2, 10, life=50); yield from me.play(Key(dict(chest=(1, 5), head=(3, 8), grin=1, hot=2), 5), Key({}, 12, how='both')); yield from me.stand(14)
    return film(c, g())
def c_light(L):
    c, me = start(L, 40, 72); h = Hill(c, 82, 84, L); o = Hill(c, 156, 86, L); long = (54, 50, 58)[L - 1]; F = crew(c, me, L, *(((128, 86), (147, 88)), ((126, 77), (128, 95), (146, 76), (148, 96)), ((178, 80), (176, 96)))[L - 1]); set_(F, hp=1, way=None)
    def g():
        yield from me.stand(4); yield from heap_(me, h, L, 3, ('he heaps up earth', 'it grows', 'three sizes' if L < 3 else 'and one more, far out'), (o,) if L == 3 else ()); G = [gutter(c, h, L, long, q, end=(lambda: (setattr(o, 'hot', 1.), setattr(o, 'swell', 1), c.go(after(9, (o.blow() for _ in (0,)))))) if L == 3 else None) for q in ((0,), (-8, 10), (0,))[L - 1]]
        strip.press('light'); strip.say(('held: his claw drags a furrow from it', 'held: with both claws, two furrows', 'held: a furrow from hill to hill')[L - 1]); c.each.append(lambda sc, t: [q.update(dug=max(q['dug'], min(long, me.x + 27 - h.x - 11))) for q in G])
        yield from me.go(h.x + 11 + long - 27 - me.x, 0, hold=lambda m, i: {**m, 'fn': (10, 0), 'chest': (1, 4), 'head': (1, 5)}, speed=1.5); strip.let('light'); c.go(enter(c, *F)); yield from me.go(-44, -4, run=True, turn=False); yield from me.stand((14, 20, 14)[L - 1]); h.hot = 1.; [q.update(t=c.t) for q in G]; strip.say(('there the fire runs', 'the fire parts, and finds both', 'the fire runs over, and lights it')[L - 1]); yield from me.stand((44, 44, 54)[L - 1]); h.size = 0; yield from me.stand(8)
    return film(c, g())
def c_heavy(L):
    c, me = start(L, 40); h = Hill(c, 84, 82, L); hs = [h] + [Hill(c, x, y, L) for x, y in ((126, 72), (160, 90))[:L - 1]]; F = crew(c, me, L, *((h.x + dx, h.y + dy) for dx, dy in (SPOTS[L][:3] if L < 3 else SPOTS[3][1:4]))); G = crew(c, me, L, *((112, 86), (130, 78)) if L == 1 else ((106, 88), (146, 82)) if L == 2 else ((108, 86), (143, 80), (182, 86))); set_(F + G, hp=1, way=None)
    def g():
        c.go(enter(c, *F)); yield from me.stand(8); yield from heap_(me, h, L, 2, ('he heaps up earth', 'both paws: a hill between them')); yield from me.stand(6); yield from stoke(me, h, L, 'heavy: it throws what he breathes in'); yield from me.stand(20); c.go(enter(c, *G))
        yield from heap_(me, h, L, 1, (('both paws put back what it lost', 'both paws: a second one behind it', 'both paws: two more behind it')[L - 1],), hs[1:]); yield from me.stand(8); yield from swell(me, L, hs, (2, 3, 3)[L - 1], 'held: he keeps blowing, it swells' if L < 3 else 'held: all three swell', 'let go: it blows its top off' if L < 2 else 'let go: one lights the next'); yield from me.stand(26)
    return film(c, g())
def a_big(L):
    c, me = start(L, 52, 84); f, = crew(c, me, L, (94, 84), big=(0,)); f.hp = 9; f.way = lambda: (94, 84)
    def g():
        yield from enter(c, f); strip.say('its blow is worse than his'); yield from strikes(f, me, L); yield from both(me, L, [f], n=3, say='clay to its knees is enough'); yield from exhale(me, L, [f], 'heavy: its legs are baked to the ground'); f.baked = 400
        strip.say('it cannot turn: round behind it'); strip.stick(1, -1); yield from me.go(22, -15, run=True); strip.stick(1); yield from me.go(56, 0, run=True); strip.stick(0, 1); yield from me.go(4, 15, run=True); strip.stick(); yield from me.turn('left'); f.glow_ = .5
        yield from slap(me, L, 'fn', [], say='from behind'); f.cracks = .8; HITS.append((c.t, 'big', 0)); splat(c, f.x + 8, f.y, 10, L, .8); yield from rear(me, L, [f], 2, 'held: he rears over it', 'and down: it goes to sherds', way=1, n=12); yield from me.stand(18)
    def end(sc, t, q=[0]):
        if f.cracks == 0 and t > 120 and not f.baked and not f.hidden: f.wreck(2.2, 12, -1)
    c.each.append(end); return film(c, g())
def a_fight(L):
    c, me = start(L, 50); F = crew(c, me, L, (90, 80), (110, 95), (114, 68)); B, = crew(c, me, L, (112, 80), big=(0,)); G = crew(c, me, L, (76, 88), (140, 74)); B.hp = 9; a = F[0]
    def g():
        yield from enter(c, *F); yield from both(me, L, F, n=2, say='clay on all three'); set_(F, way=None); yield from exhale(me, L, [a], 'one is baked'); c.go(leap(c, a, F[1:], 6)); yield from slap(me, L, 'fn', [a], say='and shoved into the others'); c.go(enter(c, B, G[1])); B.way = lambda: (112, 80); yield from me.stand(22)
        strip.say('a big one: he glides past it'); strip.stick(1); c.go(slide(me, -17, 26)); yield from me.glide(); strip.stick(); yield from me.turn('left'); c.go(slide(me, 15, 12)); G[1].hidden or c.go(after(2, (cut(G[1], 1) for _ in (0,)))); G[1].hp = 1; me.y -= 0; c.go(enter(c, G[0])); B.dir = 'left'
        yield from both(me, L, [B], n=3, say='from behind: clay on its back'); yield from exhale(me, L, [B], 'baked to the ground'); B.baked = 200; yield from rear(me, L, [B], 3, 'held: he rears', 'down', way=2, n=12, reach=60); B.hidden or B.wreck(2, 12, -1); yield from me.stand(18)
    return film(c, g())
def slide(me, dy, n):
    for i in range(n): me.y += dy / n; yield
def b_big(L):
    c, me = b_start(L, 78); f, = crew(c, me, L, (122, 82), big=(0,)); f.hp = 9; f.base = .5; f.way = lambda: (me.x + 42, 82)
    def g():
        c.go(enter(c, f)); yield from me.stand(6); yield from wallow(me, L, 3, 'light held: he armours himself first'); strip.say('the big one comes'); yield from me.stand(6)
        strip.say('its blow breaks a plate, not him'); yield from strikes(f, me, L); yield from slap(me, L, 'fn', [f], say='he answers, and has it back')
        yield from fired(me, L, 3, 'held: bakes them hard', 'let go'); strip.say('now its blow does nothing'); yield from strikes(f, me, L); yield from me.stand(4); f.x = min(f.x, me.x + 48); yield from shake(me, L, 'heavy: and all of it in its face'); f.wreck(1.8, 12, 1); yield from me.stand(16)
    return film(c, g())
def b_fight(L):
    c, me = b_start(L, 88); F = crew(c, me, L, (126, 80), (50, 84), (140, 90)); B, = crew(c, me, L, (150, 82), big=(0,)); B.hp = 9; set_(F, hp=9)
    def g():
        yield from enter(c, *F[:2], v=3.4); yield from slap(me, L, 'fn', [F[0]], say='a blow, a plate'); c.go(enter(c, F[2])); F[1].hp = 2; F[1].x = max(F[1].x, me.x - 46); strip.say('struck from behind: glass goes back'); yield from strikes(F[1], me, L); yield from wallow(me, L, 2, 'held: he wallows, two plates a turn'); set_(F, hp=1); yield from shake(me, L, 'heavy: off with it')
        strip.say('bare, and the big one comes'); c.go(enter(c, B)); B.way = lambda: (me.x + 44, 82); yield from me.stand(8); yield from wallow(me, L, 3, 'held: five plates')
        yield from fired(me, L, 3, 'held: the fire under them', 'let go: he goes off'); B.wreck(2.2, 12, 1); yield from me.stand(18)
    return film(c, g())
def c_big(L):
    c, me = start(L, 42, 82); h = Hill(c, 84, 84, L); f, = crew(c, me, L, (112, 82), big=(0,)); f.hp = 9; f.way = None
    def g():
        yield from me.stand(4); c.go(enter(c, f)); yield from heap_(me, h, L, 3, ('he builds in its way', 'and higher', 'right under its nose')); yield from me.stand(8); yield from stoke(me, h, L, 'heavy: it stands where the lumps fall', [(28, -4), (36, 2), (24, 4)]); f.way = None; yield from me.stand(16); yield from heap_(me, h, L, 1, ('put back what it lost',)); yield from swell(me, L, [h], 3, 'held: it swells', 'let go: the hill goes up in its face'); f.hidden or f.wreck(2.4, 12, 1.2); yield from me.stand(24)
    return film(c, g())
def c_fight(L):
    c, me = start(L, 40, 80); h = Hill(c, 82, 82, L); o = [Hill(c, 116, 66, L), Hill(c, 166, 92, L)]; F = crew(c, me, L, (112, 91), (126, 83), (140, 75)); B, = crew(c, me, L, (148, 78), big=(0,)); G = crew(c, me, L, (110, 92), (184, 74)); set_(F + G, hp=1, way=None); B.hp = 9; B.way = None
    def g():
        c.go(enter(c, *F)); yield from me.stand(6); yield from heap_(me, h, L, 3, ('he heaps', 'and heaps', 'a hill between him and them')); yield from stoke(me, h, L, 'heavy: fire falls on them'); yield from me.stand(12); c.go(enter(c, B, *G)); yield from heap_(me, h, L, 1, ('both paws: two more behind it',), o)
        strip.say('its blow falls short: he is gone'); strip.stick(-1); yield from me.turn('left'); yield from me.go(-14, run=True); strip.stick(); yield from me.turn('right'); strip.stick(1); yield from me.go(44 - me.x, run=True); strip.stick()
        yield from swell(me, L, [h] + o, 3, 'held: all three swell', 'let go: one lights the next', 13); B.hidden or B.wreck(2.4, 12, 1); yield from me.stand(30)
    return film(c, g())
SCENES = {n: globals()[n] for n in 'arms a_rule a_light a_heavy a_big a_fight b_rule b_light b_heavy b_big b_fight c_rule c_light c_heavy c_big c_fight'.split()}; LEVELS = dict(a_rule=(1,), b_rule=(1,), c_rule=(1,), a_big=(2,), b_big=(2,), c_big=(2,), a_fight=(3,), b_fight=(3,), c_fight=(3,))
