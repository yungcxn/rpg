# rise_a.py: set a, Higher Each Time. each blow a storey higher, he follows; what he leaves behind stays standing and strikes for him
from rise_play import *
def short(c, me, f, to=(3, 15), **k): yield from blow(c, me, 'short', f, **{**dict(go=4, ang=-62, to=to, turn=-60, seed=1, hang=12), **k})
def long(c, me, f, to=(14, 32), **k): yield from blow(c, me, 'long', f, **{**dict(go=13, wait=5, load='slide', back=-3, ang=-44, to=to, turn=150, hang=13), **k})
def leap(c, me, f, to=(4, 54), **k): yield from blow(c, me, 'leap', f, **{**dict(go=8, wait=4, load='turn', back=3, lift=8, ang=-80, to=to, carry=12, turn=330, seed=1, mid='up', hang=8), **k})
def a_light(level):
    c = Air(); me = Riser(c, 40, 84, level)
    def one():                                       # 1: honest: three blows on one foe, he goes up only once, and it comes down behind him
        f = Foe(c, 68, 84); keys.say('short: it goes straight up'); yield from me.stand(10); keys.stick(1); keys.tap('light'); yield from short(c, me, f, hold=8); yield from me.settle(8); yield from me.stand(4)
        keys.say('short, long, leap: a storey each'); keys.tap('light'); yield from short(c, me, f); keys.tap('light'); yield from long(c, me, f); keys.tap('light'); yield from leap(c, me, f, to=(12, 50), die=1); keys.stick(); yield from down(c, me); yield from me.stand(2)
        g = Foe(c, 166, 84); walk(g, 100, None, 2.6); yield from rest(me, 44); yield from me.stand(2); keys.press('light', 1); keys.say('held: low under it, then straight up'); g.way = None; yield from slide(c, me, 32); keys.stage(1); keys.let('light'); yield from blow(c, me, 'under', g, go=4, wait=0, ang=-90, to=(16, 40), hold=9, die=1, turn=200); yield from me.settle(); yield from me.stand(8); yield from rest(me, 44)
    def two():                                       # 2: opens with the long one; a flame stays under his foot and he climbs on: a fourth storey
        f = Foe(c, 78, 84); keys.say('long opens, a flame holds his foot'); yield from me.stand(10); keys.stick(1); keys.tap('light'); yield from long(c, me, f, to=(5, 22)); keys.tap('light'); yield from leap(c, me, f, to=(5, 42), carry=6, lift=6, wait=4)
        step(c, me, me.x, me.lift - 3, 0); keys.tap('light'); keys.say('off the flame, higher'); yield from blow(c, me, 'short', f, go=5, lift=24, wait=4, load='air', ang=-60, to=(5, 56), turn=160, carry=3); step(c, me, me.x, me.lift - 3, 1)
        keys.tap('light'); yield from blow(c, me, 'leap', f, go=8, lift=36, wait=4, load='air', ang=-75, to=(16, 62), turn=300, carry=4, size=1.3, die=1, hold=6); keys.stick(); yield from down(c, me, 9); a, b = Foe(c, 160, 84), Foe(c, 178, 84); walk(a, 86); walk(b, 110); yield from rest(me, 40); yield from me.stand(18); a.way = b.way = None; keys.press('light', 2); keys.stage(1); keys.say('held: under the first, up between two'); a.tok = 0; yield from slide(c, me, 38, a); keys.stage(2); keys.let('light')
        yield from blow(c, me, 'under', [b], go=4, wait=0, ang=-90, to=(12, 44), hold=9, die=1); yield from me.settle(); yield from me.stand(8); yield from rest(me, 44)
    def three():                                     # 3: opens in the air; every blow leaves a step standing, the foe falls down the whole stair, step by step
        f = Foe(c, 62, 84); keys.say('he starts with the leap'); yield from me.stand(8); keys.stick(1); keys.tap('light'); yield from leap(c, me, f, go=4, to=(8, 34), carry=4, lift=6, wait=5); S = []
        for i, (n, l, a, to, tn) in enumerate((('long', 16, -46, (10, 46), 150), ('knee', 26, -60, (6, 56), -120), ('leap', 36, -75, (-10, 64), 340))):
            S.append((me.x, me.lift - 3)); step(c, me, me.x, me.lift - 3, i, 88 - i * 12); keys.tap('light'); keys.say('each blow leaves a step in the air') if i == 0 else 0
            yield from blow(c, me, n, f, go=11 if i < 2 else 6, lift=l, wait=4, load='air', ang=a, to=to, turn=tn, carry=2, limb='kneeat' if n == 'knee' else None, size=1 + i * .15, hold=4)
        keys.stick(); keys.say('it falls down his stair'); c.go(tumble(c, me, f, S[::-1])); yield from down(c, me, 8, 26); yield from me.stand(2)
        F = [Foe(c, x, 84) for x in (160, 174, 188)]; [walk(q, x, None, 2.8) for q, x in zip(F, (80, 100, 120))]; yield from me.stand(2); yield from rest(me, 38); yield from me.stand(3)
        for q in F: q.way = None
        keys.press('light', 3); keys.say('held: under all three, up go all'); yield from slide(c, me, F[2].x - me.x - 4, *F); keys.stage(3); keys.let('light'); yield from blow(c, me, 'under', (), go=2, wait=0, lift=6, hold=8, carry=8); [gone(c, q, 1) for q in F if q.lift > 200]; yield from down(c, me, 5); yield from me.stand(6); yield from rest(me, 44)
    return film(c, {1: one, 2: two, 3: three}[level]())
def slide(c, me, dx, *under):                        # a runner's low line under what is swung at him; at 2 and 3 the fist takes along who stands there, one after the other
    yield from me.play(Key(me.do('load'), 4, -2, 'both')); p = me.do('slide'); me.smear = 'f'; me.wide = 2.6; n = 10 + len(under) * 2; x0 = me.x; q0 = me.p; hit = set(); me.solid = False
    for i in range(n):
        k = EASE['out']((i + 1) / n); me.p = q0.mix(p, min(1, (i + 1) / 3)); me.x = x0 + dx * k * me.f; i % 3 == 0 and crumbs(c, me, me.x - 14 * me.f, me.y, 1, 2)
        for j, f in enumerate(under):
            if f not in hit and me.x + 15 * me.f >= f.x - 6: hit.add(f); struck(c, me, f, -80, .9, j); loft(c, f, 8 + j * 3, 40 + j * 7, 11, 260, 7, 1, .5); keys.stage(j + 1)
        yield
    me.smear = ''; me.solid = True
def tumble(c, me, f, steps):                         # from step to step: each throws it on to the next one down
    f.tok = tok = object(); f.grip = True; yield from (None for _ in range(5))
    for i, (x, u) in enumerate(steps):
        x0, l0, a0 = f.x, f.lift, f.turn; n = 8
        for k in range(n):
            t = (k + 1) / n; f.x, f.lift, f.turn = lerp(x0, x + 2, t), lerp(l0, u + 7, t * t) + 5 * math.sin(t * math.pi) * (i > 0), a0 - 130 * t; f.stunned = 12; yield
        struck(c, me, f, 200 if i < len(steps) - 1 else -90, .8, i); c.stop = 1; yield
    x0, l0 = f.x, f.lift
    for k in range(9): t = (k + 1) / 9; f.x, f.lift, f.turn = x0 - 9 * t, l0 + 8 * math.sin(t * math.pi) - l0 * t * t, f.turn - 14; f.stunned = 12; yield
    c.thud(f.x, f.y, 1); gone(c, f, -1)
def great(c, me, f, life=60, to=(16, 60), post=None, lift=None, go=6, wait=7, **k):       # the great one: a deep load, one knee up, and the pillar stands where he left the ground
    L = me.level; lift = lift or (26, 30, 34)[L - 1]; yield from me.play(Key(me.do('load'), wait, -2, 'both')); x = me.x + 1 * me.f; me.post = Post(c, me, x, life, **{**dict(skip=[f] if f else []), **(post or {})}); crumbs(c, me, x, me.y, 2, 8); c.jolt = 3
    yield from blow(c, me, 'great', f or (), **{**dict(go=go, lift=lift, wait=0, ang=-58, to=to, size=1.35, stop=3, hold=8, carry=3, turn=260), **k})
def a_heavy(level):
    c = Air(); me = Riser(c, 40, 84, level)
    def one():                                       # 1: three sods hang where he left the ground, the next foe walks in under them
        me.x = 56; f = Foe(c, 82, 84); g = Foe(c, 172, 84); keys.say('heavy: the great one'); yield from me.stand(12); keys.stick(1); keys.tap('heavy'); walk(g, 62, None, 2); yield from great(c, me, f, 74, (18, 58), dict(times=1, to=(34, 14), die=1), die=1); yield from down(c, me, 7, -24, settle=False)
        keys.stick(); keys.say('what he tore up hangs, and strikes'); yield from me.settle(); yield from me.stand(36); h = Foe(c, 170, 84); walk(h, 76, None, 3); yield from rest(me, 48); yield from me.stand(8); h.way = None; keys.stick(1); keys.press('heavy', 2); keys.say('held: knee, then fist, in one breath'); yield from me.stand(3)
        yield from chain(c, me, h, ('knee', 'sky')); keys.let('heavy'); keys.stick(); yield from down(c, me); yield from rest(me, 56)
    def two():                                       # 2: it falls back on the pillar and is thrown again, and again
        me.x = 60; f = Foe(c, 86, 84); keys.say('heavy: the pillar stays'); yield from me.stand(10); keys.stick(1); keys.tap('heavy'); yield from great(c, me, f, 100, (-14, 62), dict(times=3, to=(1, 14), die=3, aim=62), go=5, hang=2, vx=0, turn=330); me.post.free(f); yield from down(c, me, 7, -28, settle=False); keys.stick(); keys.say('it falls on it and is thrown again'); yield from me.settle(); yield from me.stand(34)
        h = Foe(c, 170, 84); walk(h, 76, None, 3); yield from rest(me, 48); yield from me.stand(6); h.way = None; keys.stick(1); keys.press('heavy', 3); keys.say('held: knee, elbow, fist, one breath'); yield from me.stand(3); yield from chain(c, me, h, ('knee', 'elbow', 'sky')); keys.let('heavy'); keys.stick(); yield from down(c, me, 9); yield from rest(me, 60)
    def three():                                     # 3: two pillars, the foes go from one to the other; held, the sky itself
        me.x = 48; F = [Foe(c, 74, 84), Foe(c, -6, 84, dir='right')]; keys.say('heavy: a bolt that stays'); yield from me.stand(10); keys.stick(1); keys.tap('heavy'); walk(F[1], 46, None, 1); yield from great(c, me, F[0], 112, (24, 60), dict(to=(34, 14), turn=300, aim=98, die=2), hang=7, vx=0); p = me.post; keys.say('a second one: it never comes down')
        yield from down(c, me, 5, 38, settle=False, land=1); keys.tap('heavy'); me.x = 97; yield from great(c, me, F[0], 74, (-64, 60), dict(to=(-34, 14), turn=300, aim=49, die=2), go=4, wait=4, turn=-300, vx=0, hang=5, ang=-100); [w.free(F[0]) for w in (p, me.post)]
        yield from down(c, me, 7, 30, settle=False); keys.stick(); yield from me.settle(); me.dir = 'left'; yield from me.stand(25); h = Foe(c, 176, 84); me.dir = 'right'; walk(h, 80, None, 3.2); yield from rest(me, 48); yield from me.stand(4); h.way = None; keys.stick(1); keys.press('heavy', 4); keys.say('held: knee, elbow, fist, then the sky'); yield from me.stand(2)
        yield from chain(c, me, h, ('knee', 'elbow', 'short', 'sky')); keys.let('heavy'); keys.stick(); yield from down(c, me, 9, -24); yield from me.stand(2)
    return film(c, {1: one, 2: two, 3: three}[level]())
LINKS = dict(knee=dict(go=8, wait=4, ang=-55, turn=-70, limb='kneeat', gap=11), elbow=dict(go=7, wait=3, load='air', ang=-62, turn=120, limb='elbow', gap=11), short=dict(go=6, wait=3, load='air', ang=-62, turn=160), sky=dict(go=9, wait=5, load='air', ang=-60, turn=380, size=1.5, hold=10, stop=3))
def chain(c, me, f, names, die=1):                   # one breath: each joint of him a storey higher, the foe on the point of it. ends in the sky, one slanting line
    n = len(names); T = {2: (24, 58), 3: (18, 36, 62), 4: (16, 30, 44, 66)}[n]; H = {2: (2, 26), 3: (2, 14, 32), 4: (2, 12, 24, 38)}[n]
    for i, w in enumerate(names):
        last = i == n - 1
        if last and me.level == 3: me.post = Post(c, me, me.x, 34, 44, up=3, skip=c.foes)
        elif i and me.level > 1: step(c, me, me.x, max(3, me.lift - 3), i, 20)
        keys.stage(i + 1); yield from blow(c, me, w, f, **{**LINKS[w], **dict(lift=H[i], to=(12 if last else 6, T[i]), carry=3 if last else 1, hold=8 if last else 3, die=die if last else 0, load='load' if i == 0 else 'air')})

def a_big(level):                                    # the big one is not lifted: his pillar stands in its way, it runs into it; the second one breaks it
    c = Air(); me = Riser(c, 62, 84, level); b = Foe(c, 176, 84, big=True); s = Foe(c, 92, 84)
    def go():
        keys.say('too heavy to lift: leave a pillar in its way'); walk(b, 128, None, .8); yield from me.stand(12); keys.stick(1); keys.tap('heavy'); yield from great(c, me, s, 64, (30, 58), dict(turn=0, skip=[s]), die=1); walk(b, 50, None, 2.6); yield from down(c, me, 7, -30, settle=False); keys.stick(); yield from me.settle(5)
        n = b.hits
        while b.hits == n: yield
        b.way = None; keys.say('it runs into it and stands there, dazed'); b.lean = .2; yield from me.stand(10); keys.stick(1); keys.tap('light'); yield from long(c, me, b, go=max(6, b.x - me.x - 34), size=1.1); b.vx = 1; b.lean = .1; keys.tap('heavy'); keys.say('now the great one, close: that breaks it')
        c.go(breaks(c, b)); yield from great(c, me, b, 46, (0, 0), dict(skip=[b]), go=max(2, b.x - me.x - 18), wait=8, lift=2, carry=24, size=1.8, ang=-50); keys.stick(); yield from down(c, me, 9, -8); yield from me.stand(6); yield from rest(me, 62)
    return film(c, go())
def breaks(c, b, wait=3):                            # it comes apart right after the next blow that touches it, not later
    n = b.hits
    def g():
        while b.hits == n: yield
        for _ in range(wait): yield
        gone_big(c, b)
    return g()
def gone_big(c, b):
    if b.hidden: return
    b.tok = object(); shatter(c, b, 12, 1.7, dict(e='u', o='w', s='u', i='w'), 1.6, 3, 3, 1.4); c.jolt = 4; c.thud(b.x, b.y, 1.3)
def a_fight(level):
    c = Air(); me = Riser(c, 46, 84, level); A, B, C, D = Foe(c, 76, 84), Foe(c, -30, 84, dir='right'), Foe(c, 176, 84), Foe(c, 230, 84, big=True)
    def go():
        keys.say('a chain, a storey each'); yield from me.stand(5); walk(B, 40, None, .8); keys.stick(1); keys.tap('light'); yield from long(c, me, A, to=(5, 24), wait=4); keys.tap('light'); yield from leap(c, me, A, to=(4, 42), lift=8, carry=5, wait=4); step(c, me, me.x, me.lift - 3, 0, 40); keys.tap('light'); yield from blow(c, me, 'knee', A, go=6, lift=22, wait=3, load='air', ang=-60, to=(3, 54), turn=-120, limb='kneeat', hold=3, hang=12)
        step(c, me, me.x, me.lift - 3, 1, 40); keys.tap('heavy'); keys.say('cancelled into the great one'); me.post = P1 = Post(c, me, me.x + 2, 112, 46, aim=me.x + 3, die=2, skip=[A]); yield from blow(c, me, 'great', A, go=5, lift=36, wait=4, load='air', ang=-60, to=(26, 62), turn=300, size=1.4, stop=3, hold=6, die=1); keys.stick(); yield from down(c, me, 7, -26, settle=False, land=2)
        keys.say('one comes from behind and strikes him'); walk(B, me.x - 13, None, 3)
        while B.x < me.x - 17: yield
        B.way = None; me.flash = 2; c.stop = 3; c.jolt = 3; B.vx = -1.6; B.stunned = 8; yield from me.play(Key(Q['fall'][0].but(lean=.3, near=(-15, -17), far=(15, -10)), 5, 10, 'out')); yield from me.play(Key(me.do('land'), 5)); walk(C, 95, None, 4); walk(D, 126, None, 4); me.dir = 'left'; keys.stick(-1); keys.tap('light'); keys.say('up with it, onto the pillar')
        yield from blow(c, me, 'long', B, go=max(4, me.x - B.x - 26), wait=4, load='slide', back=-3, ang=-70, to=(-(P1.x - B.x), 58), turn=-300, hang=2, vx=0); B.thrown = 0; keys.stick(); me.dir = 'right'; yield from me.settle(4)
        while C.x > 104: yield
        keys.stick(1); keys.press('light', 3); keys.say('held: low through all of it'); C.way = None; x = C.x; yield from slide(c, me, max(20, C.x - me.x - 2), C); keys.stage(3); keys.let('light'); yield from blow(c, me, 'under', (), go=1, wait=0, hold=2); D.way = None
        keys.press('heavy', 3); keys.say('held: knee, elbow, and then the sky'); d = D.x - me.x - 26;
        for i, (n, l) in enumerate((('knee', 0), ('elbow', 9))):
            keys.stage(i + 1); yield from blow(c, me, n, D, **{**LINKS[n], **dict(go=max(1, d) if i == 0 else 1, lift=l, wait=4 if i == 0 else 3, hold=3, load='load' if i == 0 else 'air', ang=-20)}); D.vx = .1; D.lean = .08 * (i + 1); step(c, me, me.x, me.lift - 3, i, 24) if i else 0
        keys.stage(3); me.want = None; yield from me.play(Key(me.do('air'), 6, -3, 'both', '', 14)); Post(c, me, D.x - 2, 26, 62, 3, skip=c.foes); Post(c, me, D.x - 36, 20, 34, 3, skip=c.foes); keys.let('heavy'); c.go(breaks(c, D)); yield from blow(c, me, 'sky', D, go=8, lift=34, wait=0, ang=-60, size=1.9, hold=9, stop=4, carry=4); keys.stick()
        yield from down(c, me, 9, -34); yield from rest(me, 48)
    return film(c, go())
