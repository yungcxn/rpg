# rise_a.py: set a, Higher Each Time. each blow a storey higher, he follows; what he leaves behind stays standing and strikes for him
from rise_play import *
def short(c, me, f, to=(3, 15), **k): yield from blow(c, me, 'short', f, **{**dict(go=4, ang=-62, to=to, turn=-60, seed=1, hang=12), **k})
def long(c, me, f, to=(14, 32), **k): yield from blow(c, me, 'long', f, **{**dict(go=13, wait=5, load='slide', back=-3, ang=-44, to=to, turn=150, hang=13), **k})
def leap(c, me, f, to=(4, 54), **k): yield from blow(c, me, 'leap', f, **{**dict(go=8, wait=4, load='turn', back=3, lift=8, ang=-80, to=to, carry=12, turn=330, seed=1, mid='up', hang=8), **k})
def a_light(level):
    c = Air(); me = Riser(c, 40, 84, level)
    def one():                                       # 1: honest: three blows on one foe, he goes up only once, and it comes down behind him
        f = Foe(c, 68, 84); keys.say('short: it goes straight up'); yield from me.stand(8); keys.stick(1); keys.tap('light'); yield from blow(c, me, 'scoop', f, go=4, ang=-75, to=(3, 26), turn=-60, hang=6, mid='down'); yield from me.settle(6)
        keys.say('short, long, leap: a storey each'); keys.tap('light'); yield from short(c, me, f); keys.tap('light'); yield from long(c, me, f); keys.tap('light'); yield from leap(c, me, f, to=(12, 50), die=1); keys.stick(); yield from down(c, me); yield from me.stand(2)
        g = Foe(c, 166, 84); walk(g, 100, None, 2.6); yield from rest(me, 44); yield from me.stand(2); keys.press('light', 1); keys.say('held: low under it, then straight up'); g.way = None; yield from slide(c, me, 40, g, up=30); keys.stage(1); keys.let('light'); yield from blow(c, me, 'under', g, go=4, wait=2, load='hook', ang=-90, to=(16, 40), hold=9, die=1, turn=200); yield from me.settle(); yield from me.stand(8); yield from rest(me, 44)
    def two():                                       # 2: opens with the long one; a flame stays under his foot and he climbs on: a fourth storey
        f = Foe(c, 78, 84); keys.say('long opens, a flame holds his foot'); yield from me.stand(10); keys.stick(1); keys.tap('light'); yield from long(c, me, f, to=(5, 22)); keys.tap('light'); yield from leap(c, me, f, to=(5, 42), carry=6, lift=6, wait=4)
        step(c, me, me.x, me.lift - 3, 0); keys.tap('light'); keys.say('off the flame, higher'); yield from blow(c, me, 'short', f, go=5, lift=24, wait=4, load='air', ang=-60, to=(5, 56), turn=160, carry=3); step(c, me, me.x, me.lift - 3, 1)
        keys.tap('light'); yield from blow(c, me, 'sky', f, go=8, lift=36, wait=4, load='air', ang=-75, to=(16, 62), turn=300, carry=4, size=1.3, die=1, hold=6); keys.stick(); yield from down(c, me, 9); a, b = Foe(c, 188, 81), Foe(c, 220, 87); walk(a, 84, None, 4); walk(b, 115, None, 4); yield from rest(me, 40); yield from me.stand(5); a.way = b.way = None; keys.press('light', 2); keys.stage(1); keys.say('held: under the first, up between two'); yield from slide(c, me, a.x - me.x - 6, a); keys.stage(2); keys.let('light')
        yield from blow(c, me, 'under', [b], go=8, wait=2, load='hook', ang=-90, to=(20, 40), hold=5, die=1); yield from me.play(Key(me.do('land'), 6, 0, 'both', '', 0)); keys.tap('light'); keys.say('one more fist takes the first')
        while a.lift > 24: yield
        yield from blow(c, me, 'long', [a], go=max(4, a.x - me.x - 24), wait=3, ang=-60, to=(16, 34), hang=2, hold=5, die=1); yield from me.settle(); yield from rest(me, 40)
    def three():                                     # 3: opens in the air; every blow leaves a step standing, the foe falls down the whole stair, step by step
        f = Foe(c, 62, 84); keys.say('he starts with the leap'); yield from me.stand(8); keys.stick(1); keys.tap('light'); yield from leap(c, me, f, go=4, to=(8, 34), carry=4, lift=6, wait=5); S = []
        for i, (n, l, a, to, tn) in enumerate((('long', 16, -46, (10, 46), 150), ('knee', 26, -60, (6, 56), -120), ('sky', 36, -75, (-10, 63), 340))):
            S.append((me.x, me.lift - 3)); step(c, me, me.x, me.lift - 3, i, 88 - i * 12); keys.tap('light'); keys.say('each blow leaves a step in the air') if i == 0 else 0
            yield from blow(c, me, n, f, go=11 if i < 2 else 6, lift=l, wait=4, load='air', ang=a, to=to, turn=tn, carry=2, limb='kneeat' if n == 'knee' else None, size=1 + i * .15, hold=4)
        keys.stick(); keys.say('it falls down his stair'); c.go(tumble(c, me, f, S[::-1])); yield from down(c, me, 8, 26); yield from me.stand(2)
        F = [Foe(c, x + 112, y) for x, y in ((76, 81), (106, 87), (136, 82))]; [walk(q, q.x - 112, None, 3.9) for q in F]; yield from me.stand(2); yield from rest(me, 38); yield from me.stand(3)
        for q in F: q.way = None
        keys.press('light', 3); keys.say('held: under all three, up go all'); yield from slide(c, me, F[2].x - me.x - 4, *F); keys.stage(3); keys.let('light'); yield from blow(c, me, 'under', (), go=2, wait=2, load='hook', lift=6, hold=4, carry=8); yield from down(c, me, 4, land=2, settle=False); yield from rest(me, 38)
    return film(c, {1: one, 2: two, 3: three}[level](), 9 if level == 3 else 15)
def slide(c, me, dx, *under, up=44):                 # the low run under what is swung at him, another leg drawn every 2 frames; who stands there is scooped up by the fist, one after the other, and thrown on
    yield from me.play(Key(me.do('load'), 3, -2, 'both')); me.calm = False; me.solid = False; hit = []; k = 0; x1 = me.x + dx * me.f; g = me.gear
    while (x1 - me.x) * me.f > 0:
        me.p = run(k // 2); me.x += 3.6 * me.f; k += 1; g.torch = (0, 12); k % 3 == 1 and crumbs(c, me, me.x - 14 * me.f, me.y, 1, 3); yield
        for j, f in enumerate(under):
            if f in hit or (f.x - me.x) * me.f > 24: continue
            hit.append(f); keys.stage(len(hit)); f.tok = object(); f.grip = True; low = run(k // 2).but(far=(17, -4)); top = Q['scoop'][0]; me.smear = 'f'; me.x = f.x - 22 * me.f; g.hot = 4; me.p = low; struck(c, me, f, -80, .9, j, 'short'); yield
            later(c, 1); g.hot = 4; yield
            for a in (.5, 1): me.p = low.mix(top, a); me.x += 2 * me.f; g.hot = 4; x, _, u = me.at(me.man().handat[1]); f.x, f.lift, f.turn = x + 5 * me.f, max(0, u - 3), 30 * a * me.f; f.stunned = 12; yield
            me.smear = ''; loft(c, f, (6 + j * 4) * me.f, up + j * 6, 9, 220 * me.f, 5, 0 if len(under) == 1 else 1, .5); yield
    me.solid = True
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
def great(c, me, f, life=60, to=(16, 60), post=None, lift=None, go=6, wait=6, **k):       # the great one: a deep load, one knee up, and the pillar stands where he left the ground
    lift = lift or (26, 30, 34)[me.level - 1]
    def rise(): x = me.x; me.post = Post(c, me, x, life, **{**dict(skip=[f] if f else []), **(post or {})}); crumbs(c, me, x, me.y, 2, 8); c.jolt = 3; me.up and me.up()
    yield from blow(c, me, 'great', f or (), **{**dict(go=go, lift=lift, wait=wait, back=-2, ang=-58, to=to, size=1.25, stop=2, hold=7, carry=3, turn=260, rise=rise), **k})
def a_heavy(level):
    c = Air(); me = Riser(c, 40, 84, level)
    def one():                                       # 1: three sods hang where he left the ground, the next foe walks in under them
        me.x = 56; f = Foe(c, 82, 84); g = Foe(c, 172, 84); keys.say('heavy: the great one'); yield from me.stand(12); keys.stick(1); keys.tap('heavy'); walk(g, 62, None, 2); yield from great(c, me, f, 74, (18, 58), dict(times=1, to=(34, 14), die=1), die=1); yield from down(c, me, 7, -24, settle=False)
        keys.stick(); keys.say('what he tore up hangs, and strikes'); yield from me.settle(); yield from me.stand(8); h = Foe(c, 170, 84); walk(h, 76, None, 3); yield from rest(me, 48); yield from me.stand(8); h.way = None; keys.stick(1); keys.press('heavy', 2); keys.say('held: knee, then fist, in one breath'); yield from me.stand(3)
        yield from chain(c, me, h, ('knee', 'sky')); keys.let('heavy'); keys.stick(); yield from down(c, me, 7, 24); yield from me.stand(10); yield from rest(me, 48)
    def two():                                       # 2: it falls back on the pillar and is thrown again, and again
        me.x = 60; f = Foe(c, 86, 84); keys.say('heavy: the pillar stays'); yield from me.stand(10); keys.stick(1); keys.tap('heavy'); yield from great(c, me, f, 100, (-14, 62), dict(times=3, to=(1, 14), die=3, aim=62), go=5, hang=2, vx=0, turn=330); me.post.free(f); yield from down(c, me, 7, -28, settle=False); keys.stick(); keys.say('it falls on it and is thrown again'); yield from me.settle(); yield from me.stand(10)
        h = Foe(c, 170, 84); walk(h, 76, None, 3); yield from rest(me, 48); yield from me.stand(6); h.way = None; keys.stick(1); keys.press('heavy', 3); keys.say('held: knee, elbow, fist, one breath'); yield from me.stand(3); yield from chain(c, me, h, ('knee', 'elbow', 'sky')); keys.let('heavy'); keys.stick(); yield from down(c, me, 8, 24); yield from me.stand(8); yield from rest(me, 48)
    def three():                                     # 3: two pillars, the foes go from one to the other; held, the sky itself
        me.x = 48; F = [Foe(c, 74, 84), Foe(c, -6, 84, dir='right')]; keys.say('heavy: a bolt that stays'); yield from me.stand(10); keys.stick(1); keys.tap('heavy'); walk(F[1], 58, None, 1.9); yield from great(c, me, F[0], 72, (24, 48), dict(to=(34, 5), turn=300, aim=98, die=2), hang=7, vx=0); p = me.post; keys.say('a second one: it never comes down')
        yield from down(c, me, 5, 38, settle=False, land=1); keys.tap('heavy'); me.x = 97; yield from great(c, me, F[0], 44, (-64, 52), dict(to=(-34, 5), turn=300, aim=49, die=2), go=4, wait=4, turn=-300, vx=0, hang=5, ang=-100); [w.free(F[0]) for w in (p, me.post)]
        yield from down(c, me, 7, 30, settle=False, land=2); keys.stick(); [c.go(lands(c, q)) for q in F]; h = Foe(c, 226, 84); walk(h, 80, None, 4.6); yield from me.settle(5); me.dir = 'right'; yield from rest(me, 48); yield from me.stand(7); h.way = None; keys.stick(1); keys.press('heavy', 4); keys.say('held: knee, elbow, fist, then the sky'); yield from me.stand(2)
        yield from chain(c, me, h, ('knee', 'elbow', 'short', 'sky')); keys.let('heavy'); keys.stick(); yield from down(c, me, 9, -24); yield from me.stand(19)
    return film(c, {1: one, 2: two, 3: three}[level]())
LINKS = dict(knee=dict(go=8, wait=4, ang=-55, turn=-70, limb='kneeat', gap=11), elbow=dict(go=7, wait=3, load='air', ang=-62, turn=120, limb='elbow', gap=11), short=dict(go=6, wait=3, load='air', ang=-62, turn=160), sky=dict(go=9, wait=4, load='air', ang=-60, turn=380, size=1.3, hold=8, stop=2, vx=0, hang=4))
def chain(c, me, f, names, die=1):                   # one breath: each joint of him a storey higher, the foe on the point of it. ends in the sky, one slanting line
    def back():                                      # it falls back on the pillar he left, once
        yield from (None for _ in range(12)); P = me.post; P.free(f); n = P.n
        for _ in range(26):
            if P.n > n or f.hidden: return
            f.x += (P.x - f.x) * .16; yield
    n = len(names); T = {2: (24, 58), 3: (18, 36, 62), 4: (16, 30, 44, 66)}[n]; H = {2: (2, 26), 3: (2, 14, 32), 4: (2, 12, 24, 38)}[n]
    for i, w in enumerate(names):
        last = i == n - 1
        if last: x = me.x; me.up = lambda: (setattr(me, 'post', Post(c, me, x, 60, (36, 42, 46)[me.level - 1], up=3, times=1, die=1, to=(26, 8), skip=c.foes)), c.go(back()))
        elif i and me.level > 1: step(c, me, me.x, max(3, me.lift - 3), i, 20)
        keys.stage(i + 1); yield from blow(c, me, w, f, **{**LINKS[w], **dict(lift=H[i], to=(-16 if last else 6, T[i] - 4 * last), carry=3 if last else 1, hold=8 if last else 3, die=0, rise=me.up if last else None, load='load' if i == 0 else 'air')})

def a_big(level):                                    # the big one is not lifted: his pillar stands in its way, it runs into it; the second one breaks it
    c = Air(); me = Riser(c, 62, 84, level); b = Foe(c, 176, 84, big=True); s = Foe(c, 92, 84)
    def go():
        keys.say('too heavy to lift: leave a pillar in its way'); walk(b, 128, None, .8); yield from me.stand(12); keys.stick(1); keys.tap('heavy'); yield from great(c, me, s, 64, (30, 58), dict(turn=0, skip=[s]), die=1); walk(b, 50, None, 2.6); yield from down(c, me, 7, -30, settle=False); keys.stick(); yield from me.settle(5)
        n = b.hits
        while b.hits == n: yield
        b.way = None; keys.say('it runs into it and stands there, dazed'); b.lean = .2; yield from me.stand(10); keys.stick(1); keys.tap('light'); yield from long(c, me, b, go=max(6, b.x - me.x - 34), size=1.1); b.vx = 1; b.lean = .1; keys.tap('heavy'); keys.say('now the great one, close: that breaks it')
        c.go(breaks(c, b)); yield from great(c, me, b, 22, (0, 0), dict(skip=[b]), go=max(2, b.x - me.x - 18), wait=8, lift=2, carry=24, size=1.8, ang=-50); keys.stick(); yield from down(c, me, 9, -8); yield from me.stand(6); yield from rest(me, 62)
    return film(c, go())
def lands(c, f):                                     # no pillar left under it: it breaks on the grass
    while f.lift > 1 and not f.hidden: yield
    if not f.hidden: c.thud(f.x, f.y, .8); gone(c, f, 1)
def caught(c, f):                                    # it breaks on the pillar it was thrown at
    n = f.hits
    while f.hits == n: yield
    yield; yield; yield; gone(c, f, -1)
def a_fight(level):
    c = Air(); me = Riser(c, 46, 84, level); A, B, C, D = Foe(c, 76, 84), Foe(c, -30, 84, dir='right'), None, Foe(c, 236, 84, big=True)
    def go():
        keys.say('a chain, a storey each'); yield from me.stand(2); walk(B, 40, None, .8); keys.stick(1); keys.tap('light'); yield from long(c, me, A, to=(5, 24), wait=4); keys.tap('light'); yield from leap(c, me, A, to=(4, 42), lift=8, carry=5, wait=4); step(c, me, me.x, me.lift - 3, 0, 40); keys.tap('light'); yield from blow(c, me, 'knee', A, go=6, lift=22, wait=3, load='air', ang=-60, to=(3, 54), turn=-120, limb='kneeat', hold=3, hang=12)
        step(c, me, me.x, me.lift - 3, 1, 40); keys.tap('heavy'); keys.say('cancelled into the great one'); me.post = P1 = Post(c, me, me.x + 2, 100, 46, aim=me.x + 3, die=2, skip=[A]); yield from blow(c, me, 'great', A, go=5, lift=36, wait=4, load='air', ang=-60, to=(26, 62), turn=300, size=1.4, stop=2, hold=6, die=1); keys.stick(); yield from down(c, me, 7, -26, settle=False, land=2)
        keys.say('one comes from behind and strikes him'); walk(B, me.x - 13, None, 3)
        while B.x < me.x - 17: yield
        B.way = None; me.flash = 2; c.stop = 3; c.jolt = 3; B.vx = -1.6; B.stunned = 8; yield from me.play(Key(Q['fall'][0].but(lean=.3, near=(-15, -17), far=(15, -10)), 5, 10, 'out')); yield from me.play(Key(me.do('land'), 5)); walk(D, 134, None, 4.5); me.dir = 'left'; keys.stick(-1); keys.tap('light'); keys.say('up with it, onto the pillar')
        yield from blow(c, me, 'long', B, go=max(4, me.x - B.x - 26), wait=4, load='slide', back=-3, ang=-70, to=(-(P1.x - B.x), 58), turn=-300, hang=2, vx=0); c.go(caught(c, B)); keys.stick(); yield from me.settle(5); me.dir = 'right'
        while D.x > 168: yield
        keys.stick(1); keys.press('light', 3); keys.say('held: low through all of it'); yield from slide(c, me, max(16, 92 - me.x)); keys.stage(3); keys.let('light'); yield from blow(c, me, 'under', (), go=1, wait=2, load='hook', hold=2)
        while D.x > 138: yield
        D.way = None
        keys.press('heavy', 3); keys.say('held: long, short, and then the sky'); d = D.x - me.x - 34
        for i, (n, l) in enumerate((('long', 0), ('short', 2))):
            keys.stage(i + 1); yield from blow(c, me, n, D, go=max(1, d) if i == 0 else 1, lift=l, wait=4, hold=3, ang=-20, stop=1); D.vx = .1; D.lean = .08 * (i + 1)
        keys.stage(3); me.want = None; yield from me.play(Key(me.do('air'), 6, -8, 'both', '', 10)); Post(c, me, D.x + 17, 26, 62, 3, skip=c.foes); keys.let('heavy'); c.go(breaks(c, D)); yield from blow(c, me, 'sky', D, go=8, lift=34, wait=0, ang=-60, size=1.6, hold=8, stop=2, carry=4); keys.stick()
        yield from down(c, me, 9, -46); yield from rest(me, 48)
    return film(c, go())
