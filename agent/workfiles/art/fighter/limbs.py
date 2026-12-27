# limbs.py: Five Limbs, the scenes of the chapter. limbs_fire.py the elements, limbs_man.py his gear, limbs_moves.py his blows
from limbs_moves import *
STICK = dict(fist=(0, 0), elbow=(1, 0), shin=(0, 1), heel=(-1, 0), head=(0, -1))
def start(x, level, *foes, y=78, bounce=0):
    c = Stage(); me = Fighter(c, x, y, level, bounce); return (c, me, *[Foe(c, fx, y, big=b) for fx, b in foes])
def roll_(c, go, most=260):                          # the scene is as long as its script
    at = []
    def g(): yield from go(); at.append(len(c.sc.frames))
    return c.film(g(), n=most)[:at[0] if at else most]
def end(c, me, n=19):
    keys.stick(); me.snuff(True); yield from me.settle(8); yield from me.stand(n)
def crash(c, f, wait=2):                             # when it comes down it breaks
    for _ in range(wait): yield
    while f.lift > 0: yield
    smash(c, f, 1.8)
def tap(c, me, limb, foes, T=A, **k):                # his stick picks the limb, light strikes with it
    keys.stick(*STICK[limb]); keys.tap('light'); yield from strike(c, me, limb, T, foes, **k)
def look(level):
    c, me = start(34, level)
    def go():
        keys.say(('', 'grey wraps, ash flakes off them', 'singed wraps, coals glow in the gaps', 'the wraps are burnt off, the limbs charred')[level]); yield from me.stand(18); keys.stick(1); yield from me.go(34); yield from me.go(44, 2.4, True); keys.stick(); yield from me.stand(6); keys.stick(-1); keys.say('he slips, his front stays ahead'); yield from me.dash(-40); keys.stick(); yield from me.settle(); yield from me.stand(30)
    return roll_(c, go)
def a_light(level):
    order = {1: ('fist', 'fist', 'shin'), 2: ('elbow', 'shin', 'fist', 'heel'), 3: ('shin', 'fist', 'elbow', 'heel', 'head')}[level]; c, me, f = start(28 if level != 3 else 24, level, (64 if level != 3 else 60, 0))
    def go():
        keys.say('a new blow sets its limb on fire'); yield from me.guard(4); yield from me.ready(2 if level < 3 else 1)
        for i, l in enumerate(order):
            if i and l == order[i - 1]: keys.say('the same blow again lights nothing')
            elif i == 2 or level > 1 and i == 1: keys.say('stick down: the shin' if level == 1 else 'the stick picks the limb')
            last = i == len(order) - 1; yield from tap(c, me, l, [f], wind=6 if i == 0 else 5, hold=5 if i == 0 else 4, power=(4.4, 3.2, 2.7)[level - 1] if last else .8, up=1.6 if last else None); yield from me.guard((4 if i else 5) - level // 3)
        keys.stick(); keys.say('held: his list goes into the fireball'); yield from me.ready(3)
        up_ = []
        def last():
            if level == 3: up_.append(1); f.hit(.2, 0, 5.3, 60, 15); f.flash = 1; return
            smash(c, f, 2.4, 14); c.thud(f.x, f.y, 1.2); mark(c, crackle(.9), f.x - 4, f.y + 1, 44)
        yield from fireball(c, me, f, last, *((6, 4) if level < 3 else (4, 3))); keys.say('it strikes again, in his order'); yield from me.guard(3 if level == 3 else 6)
        if level == 3:
            while not up_: yield from me.ready(1)
            yield from me.ready(1); keys.stick(1); keys.say('and he is there when it comes down'); yield from me.dash(max(8, f.x - me.x - 24), 6); keys.stick()
            keys.tap('light'); yield from strike(c, me, 'heel', A, [f], wind=4, hold=5, lift=20, power=.95, up=1.4, spin=18, stop=3, big=True, far=26); c.go(crash(c, f))
        else: yield from me.ready(12 if level == 1 else 21)
        yield from end(c, me, 19 if level < 3 else 15)
    return roll_(c, go)
def a_heavy(level):
    first = {1: ('fist', 'shin'), 2: ('elbow', 'fist'), 3: ('head', 'shin', 'fist')}[level]; c, me, f, g = start(38, level, (74, 0), ((128, 110, 120)[level - 1], 0)); n = MAX[level]
    def go():
        yield from me.guard(4); keys.say('he lights ' + ('two', 'two', 'three')[level - 1] + ' limbs')
        for l in first: yield from tap(c, me, l, [f], wind=5 - level // 3, hold=3 - level // 3); yield from me.guard(3 - level // 3)
        keys.stick(); keys.tap('heavy'); keys.say('axe heel: a flame for each lit limb'); yield from axe(c, me, [f], second=g if level > 1 else None, hop=14 if level == 3 else 0)
        g.way = lambda: (me.x + 33, me.y); g.speed = 2; smash(c, f, 1.6); yield from me.guard(5)
        while abs(g.x - me.x) > 38: yield from me.ready(1)
        g.way = None; keys.press('heavy', n); keys.say('held: uppercut, a turn a lit limb')
        def count():
            for i in range(len(me.lit_)): keys.stage(i + 1); yield; yield
        c.go(count()); yield from rise(c, me, [g], (28, 32, 26)[level - 1], 11, fire=coiled(c, me, min(len(me.lit_), 3.2)), load=8)
        if level == 3: keys.say('at the top the heel sends it down'); yield from meteor(c, me, g); me.snuff(); yield from me.guard(4)
        else:
            me.gear.fire.clear(); me.lit_ = []; c.go(crash(c, g)); yield from fall(c, me)
        yield from me.guard(4); yield from me.ready(6) if level < 3 else iter(()); yield from end(c, me, 19 - level)
    return roll_(c, go)
def b_light(level):
    order = {1: ('shin', 'fist', 'elbow'), 2: ('fist', 'shin', 'elbow', 'heel'), 3: ('shin', 'fist', 'elbow', 'head', 'heel')}[level]; c, me, f, g = start(26, level, (60, 0), (132 if level < 3 else 150, 0), bounce=1)
    def go():
        yield from me.guard(4)
        if level == 1:
            keys.say('one fire. stop and it goes out'); g.hidden = True; keys.tap('light'); yield from hand(c, me, 'elbow', [f], hold=5); yield from me.ready(8); me.snuff(True); yield from me.ready(9)
        keys.say('it jumps to the next limb and grows')
        for i, l in enumerate(order): keys.stick(*STICK[l]); keys.tap('light'); last = i == len(order) - 1; yield from hand(c, me, l, [f], wind=6 if i == 0 else 4, hold=5 if i == 0 else 3, power=1.6 if last else .8, stop=1 + last)
        keys.stick(); keys.say({1: 'held: off the elbow, a fan, short and wide', 2: 'held: off the heel it runs low, through all', 3: 'held: he throws it, runs after it'}[level])
        if level == 3:
            got = []
            def on(x): got.append(x); x.hit(.6, 0, 0, 40); alight(c, x, 3, 90, 3)
            yield from thrown(c, me, [f if f.x > me.x + 30 else g], on=on, stay=1, sp=4.2); t = got[0] if got else g
            while not got: yield from me.ready(1)
            t = got[0]; keys.stick(1); d = t.x - me.x - 38; yield from me.dash(d, 7) if d > 8 else me.ready(2); keys.say('and takes it back with the next blow'); keys.tap('light')
            def back(): t.ablaze = 0; return (t.x, t.y, t.lift + 14)
            me.one = ('fist', 4); yield from hand(c, me, 'elbow', [t], back, 5, up=2.6, spin=6); keys.stick(0, 1); keys.tap('light'); yield from hand(c, me, 'shin', [t], power=.6, up=2.6); keys.stick(); keys.tap('light'); yield from hand(c, me, 'head', [t], power=2, stop=3, big=True, up=2.6); me.gear.fire.clear(); me.one = None; each(c, 12, lambda sc, k: lay_(sc, I(pierced(k, 3, 5)), t.x + 4, t.y, t.lift + 11, me.f, -.6)); q = f if t is g else g; q.hit(2.4, 0, 2, 30, 8) if abs(q.x - t.x) < 26 else None; c.go(crash(c, t)); c.go(crash(c, q))
        else: yield from thrown(c, me, [f, g], sp=3.6 if level == 1 else 4); c.go(crash(c, f)); c.go(crash(c, g, 6)) if level > 1 else None
        yield from me.guard(5); yield from me.ready(10); yield from end(c, me)
    return roll_(c, go)
def b_heavy(level):
    first = {1: ('fist', 'shin'), 2: ('elbow', 'fist'), 3: ('shin', 'fist')}[level]; second = {1: ('shin', 'fist'), 2: ('shin',), 3: ('elbow',)}[level]; c, me, f, g, h = start(34, level, (68, 0), (126, 0), (150, 0), bounce=1); h.hidden = level < 3
    def go():
        yield from me.guard(4); keys.say('the one fire grows, blow by blow')
        for l in first: keys.stick(*STICK[l]); keys.tap('light'); yield from hand(c, me, l, [f], wind=5, hold=3, power=.8)
        keys.stick(); keys.tap('heavy'); keys.say(('heavy: he stamps the fire into it', 'heavy: kicked in, it flies and lights others', 'heavy: headbutt, it bursts from inside')[level - 1])
        yield from stamped(c, me, [f], ('fist', 'heel', 'head')[level - 1], power=(1.6, 5.5, 2)[level - 1], n=44)
        def dies():
            for i in range((24, 30, 14)[level - 1]):
                if level == 2 and not g.hits and abs(f.x - g.x) < 19: g.hit(1, 0, 1.4, 20); g.flash = 1; alight(c, g, 3, 60, 2)
                yield
            if level == 3: each(c, 12, lambda sc, k, x=f.x: lay_(sc, I(splash(k, 3, 26)), x, me.y - 1, 0, 1, -.7)); mark(c, crackle(.9), f.x, f.y, 40); c.thud(f.x, f.y, 1); c.stop = 2
            smash(c, f, 1.7)
        c.go(dies()); yield from me.guard(5); g.speed = h.speed = 2.4
        if level > 1: yield from me.ready(4)
        g.way = lambda: (me.x + 33, me.y); h.way = lambda: (me.x + 47, me.y)
        while abs(g.x - me.x) > 36 or (level == 3 and abs(h.x - me.x) > 50): yield from me.ready(1)
        g.way = h.way = None
        for l in second: keys.stick(*STICK[l]); keys.tap('light'); yield from hand(c, me, l, [g], wind=5, hold=3, power=.6, up=0)
        h.x = min(h.x, g.x + 16); size = me.one[1] if me.one else 1; keys.stick(); keys.press('heavy', 3); keys.say(('held: the fire climbs him: heel, knee, fist', 'held: the fire climbs him: heel, knee, fist', 'held: heel, knee, fist, and both go up')[level - 1]); T = [g, h] if level == 3 else [g]
        yield from climb(c, me, T, (27, 32, 23)[level - 1], (9, 10, 8)[level - 1])
        if level == 3: keys.say('up there the fire goes to the heel'); yield from across(c, me, T); me.snuff(); [c.go(crash(c, q)) for q in T]
        else: alight(c, g, 2, 40, level); me.gear.fire.clear(); me.one = None; c.go(crash(c, g))
        yield from fall(c, me); yield from me.guard(4); yield from me.ready(6); yield from end(c, me)
    return roll_(c, go)
def a_fight(level):
    c, me, A_, B_, G = start(64, level, (118, 0), (14, 0), (196, 1)); B_.dir = 'right'; A_.way = lambda: (me.x + 31, me.y); A_.speed = 2.2
    def go():
        keys.say('five blows, five limbs, his own order'); yield from me.guard(4); yield from me.ready(6); A_.way = None
        yield from tap(c, me, 'fist', [A_], wind=4, hold=2, power=.6); B_.way = lambda: (me.x - 33, me.y); B_.speed = 1.6
        yield from tap(c, me, 'elbow', [A_], wind=4, hold=1, power=.7, up=4.4, spin=5); yield from tap(c, me, 'shin', [A_], wind=5, hold=3, power=2.4, up=.6, spin=14, lift=15, stop=2); c.go(crash(c, A_)); G.way = lambda: (me.x + 42, me.y); G.speed = 3.6
        B_.way = None; me.dir = 'left'; yield from tap(c, me, 'heel', [B_], wind=4, hold=3, power=2.2, up=2.4, spin=-12, stop=2); c.go(crash(c, B_)); keys.stick(); me.dir = 'right'
        yield from me.guard(3); keys.say('a blow taken puts the last one out'); hurt = []
        while abs(G.x - me.x) > 46: yield from me.ready(1)
        c.go(swing(c, G, me, lambda: hurt.append(1), 7, 31))
        while not hurt: yield from me.ready(1)
        me.out('heel'); me.lit_.remove('heel'); yield from taken(c, me, 20); G.way = None; keys.stick(1); d = G.x - me.x - 46; yield from (me.dash(d, 5) if d > 6 else me.guard(4)); keys.say('back in, he lights the rest')
        yield from tap(c, me, 'heel', [G], wind=4, hold=2, stop=2); yield from tap(c, me, 'head', [G], wind=5, hold=2, stop=2); keys.stick(-1); yield from me.dash(-44, 7); keys.stick(); keys.say('all five go into the fire')
        yield from fireball(c, me, G, lambda: finish(c, G, 1), 5, 3); keys.say('and strike again, in his order'); yield from me.guard(5); yield from me.ready(8); yield from end(c, me, 38)
    return roll_(c, go)
def b_fight(level):
    c, me, A_, B_, C_, G = start(56, level, (88, 0), (190, 0), (-14, 0), (196, 1), bounce=1); C_.dir = 'right'
    def go():
        keys.say('one fire, never let it rest'); yield from me.guard(4)
        for l, k in (('fist', {}), ('shin', dict(up=2.4)), ('heel', dict(power=2.2, up=2.2))):
            keys.stick(*STICK[l]); keys.tap('light'); yield from hand(c, me, l, [A_], wind=4, hold=1 + (l == 'heel'), power=k.pop('power', .6), **k)
            if l == 'fist': C_.way = lambda: (me.x - 33, me.y); C_.speed = 2.6; G.way = lambda: (me.x + 42, me.y); G.speed = 2.6
        c.go(crash(c, A_)); C_.way = None; me.dir = 'left'; keys.stick(0, -1); keys.tap('light'); yield from hand(c, me, 'head', [C_], wind=4, hold=2, power=1.8, up=2.4); c.go(crash(c, C_)); me.dir = 'right'
        keys.stick(); hurt = []; keys.say('struck, he drops it: it goes out'); 
        while abs(G.x - me.x) > 46: yield from me.ready(1)
        c.go(swing(c, G, me, lambda: hurt.append(1), 6, 31))
        while not hurt: yield from me.ready(1)
        me.snuff(True); yield from taken(c, me, 20); G.way = None; keys.stick(1); d = G.x - me.x - 44; yield from (me.dash(d, 5) if d > 6 else me.guard(3)); keys.say('from the start, faster')
        for l in ('fist', 'elbow'): keys.stick(*STICK[l]); keys.tap('light'); yield from hand(c, me, l, [G], wind=3, hold=1, power=.7)
        B_.y = 86; B_.way = lambda: (me.x + 31, me.y + (5 if B_.x > me.x + 40 else 0)); keys.stick(); keys.tap('heavy'); keys.say('heavy: all of it into the big one'); G.speed = 0; yield from stamped(c, me, [G], 'head', wind=4, n=90, power=5); B_.speed = 7; keys.stick(-1); yield from me.dash(-min(52, me.x - 52), 6); keys.stick(); keys.press('heavy', 1); keys.say('held: the uppercut takes the fire back')
        while B_.x - me.x > 36: yield from me.ready(1)
        B_.way = None; B_.y = me.y; def_ = lambda: (G.x, G.y, 16); G.ablaze = 0; me.one = ('head', 4); hop_(c, me, 'fist', 6, def_); c.go(pip()); yield from rise(c, me, [B_], 23, 11, False, sailed(c, me, 5), load=7); yield from across(c, me, [B_]); B_.vu = .2; B_.vx = 3.6
        c.go(through(c, B_, G, 1)); me.snuff(); keys.say('and kicks the small one through the big'); yield from kneel(c, me, 18, 6, 4); yield from me.guard(3); yield from end(c, me, 15)
    return roll_(c, go)
def a_big(level):
    c, me, G = start(68, level, (110, 1))
    def go():
        keys.say('one blow does not move it'); yield from me.guard(4); yield from me.ready(3); yield from tap(c, me, 'fist', [G], hold=4); keys.stick(); hurt = []; c.go(swing(c, G, me, lambda: hurt.append(1), 10)); yield from me.guard(4); yield from me.ready(3); keys.stick(-1); yield from me.dash(-26, 5); keys.say('he slips its blow and lights three more')
        while not hurt: yield from me.ready(1)
        yield from me.ready(5); keys.stick(1); yield from me.dash(max(10, G.x - me.x - 42), 6)
        for l in ('shin', 'elbow', 'heel'): yield from tap(c, me, l, [G], wind=4, hold=2, power=.6, up=0)
        keys.stick(-1); yield from me.dash(-59, 9); keys.stick(); keys.say('held: four blows with no gap between'); yield from fireball(c, me, G, lambda: finish(c, G, 1, 30), 5, 4); keys.say('that it does not stand'); yield from me.guard(5); yield from me.ready(22); yield from end(c, me)
    return roll_(c, go)
def b_big(level):
    c, me, G = start(46, level, (82, 1), bounce=1)
    def go():
        keys.say('it is not lifted: he feeds it the fire'); yield from me.guard(4)
        for l in ('fist', 'elbow'): keys.stick(*STICK[l]); keys.tap('light'); yield from hand(c, me, l, [G], wind=4, hold=2, power=.6)
        keys.stick(); keys.tap('heavy'); yield from stamped(c, me, [G], 'fist', wind=5, n=120, power=3); hurt = []; c.go(swing(c, G, me, lambda: hurt.append(1), 10)); yield from me.guard(4); yield from me.ready(3); keys.stick(-1); yield from me.dash(-26, 5); keys.stick(); keys.say('it burns on while he slips its blow')
        while not hurt: yield from me.ready(1)
        yield from me.ready(6); keys.stick(1); yield from me.dash(max(10, G.x - me.x - 42), 6); keys.say('the next blow takes the fire back, bigger')
        def back(): G.ablaze = 0; return (G.x, G.y, 18)
        me.one = ('fist', 2); keys.tap('light'); yield from hand(c, me, 'elbow', [G], back, 5, power=.6); keys.stick(0, 1); keys.tap('light'); yield from hand(c, me, 'shin', [G], wind=4, hold=2, power=.6, up=0); keys.stick(); keys.tap('heavy'); keys.say('and in again: the second time it breaks')
        def bursts():
            while not getattr(G, 'fed', 0): yield
            for _ in range(12): yield
            finish(c, G, 1, 30)
        c.go(bursts()); h0 = G.hits; st = stamped(c, me, [G], 'heel', wind=6, n=40, power=4)
        for _ in st: G.fed = G.hits > h0; yield
        yield from me.guard(5); yield from me.ready(16); yield from end(c, me)
    return roll_(c, go)
def pip():
    for _ in range(7): yield
    keys.stage(1)
import legs; legs.grow(Fighter)
SCENES = dict(look=look, a_light=a_light, a_heavy=a_heavy, b_light=b_light, b_heavy=b_heavy, a_fight=a_fight, b_fight=b_fight, a_big=a_big, b_big=b_big); LEVELS = dict(a_big=(2,), b_big=(2,), a_fight=(3,), b_fight=(3,))
