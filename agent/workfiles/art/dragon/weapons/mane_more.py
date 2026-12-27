# mane_more.py: chapter mane, the big one (2), the fights (3) and the first rule alone (1). every way is fixed, as in mane_play
from mane_play import *
def lap(c, me, *W, speed=2.1):                      # he runs where the stick says, corner by corner
    for x, y in W:
        dx, dy = x - me.x, y - me.y; strip.stick((dx > 2) - (dx < -2), (dy > 2) - (dy < -2)); yield from me.go(dx if abs(dx) > 2 else 0, dy if abs(dy) > 2 else 0, run=True, speed=speed)
    strip.stick()
def shut(c, s, L, r, F, hold=5, fade=30):
    p = Pit(c, [*r.way, r.way[0]], L, 4, hold, s); p.fade = fade; [(setattr(q, 'gone', c.t + 40), setattr(q, 'life', 400), c.go(dies(q))) for q in (r, *getattr(r, 'kin', ()))]; c.go(doomed(c, s, p, F)); L == 3 and c.go(once_more(c, s, p)); return p
def neck(c, me, s, L, r, F, **k):                   # the heavy: his neck goes round, the two ends run together
    strip.tap('heavy'); c.go(rise(me, 0, 1, 7)); yield from toss(me, 7); me.hair.rise = 0; me.hair.throw = 1; c.go(ends(c, r, L, s)); c.go(after(5, iter_(lambda: shut(c, s, L, r, F, **k)))); yield from me.play(Key(dict(chest=(5, 3), head=(9, 5), hip=(2, 0), wing=-.3), 2), Key(dict(chest=(5, 3), head=(8, 6)), 5)); me.hair.throw = 0; yield from me.settle(6)
def pulled(c, me, s, k, L, p):                      # the heavy held of b
    strip.press('heavy', 3)
    for i in range(3): c.go(gap_(k, (.1, .25, .4)[i], (.25, .4, .7)[i])); yield from me.play(Key(dict(chest=(-3 - i, 3), head=(-2, 8), fn=(6, 6), hip=(-2, 0), wing=.1), 4), lambda: c.thud(me.x + 8 * me.f, me.y, .6), Key(dict(chest=(-4 - i, 4), head=(-3, 8), fn=(-4, 0), hip=(-3, 1), wing=.15), 4)); strip.stage(i + 1)
    strip.let('heavy'); yield from me.go(30, run=True, speed=1.25); yield from shell_off(c, me, s, L, p, k)
    yield from me.play(Key(dict(chest=(-5, 1), head=(-6, 0), hip=(-5, 4), fn=(8, 0), ff=(10, 0), hn=(5, 0), hf=(4, 0), wing=.35, tail=.8), 3, go=3), Key(dict(chest=(-4, 2), head=(-4, 1), hip=(-4, 3), fn=(6, 0), ff=(8, 0), wing=.2, tail=.5), 10)); yield from me.settle(8)
def knee(c, s, f, n=40):                            # it goes down on it: in to the knee, shaking, up again
    f.held_ = True
    for i in range(n): f.stunned = 20; f.sink = 8 * min(1, i / 5) * min(1, (n - i) / 8); f.shake = i % 6 < 3 and i < 24; f.vx = 0; yield
    f.sink = 0; f.held_ = False; f.shake = False
def room(me, b, d, low=False):                                 # he steps back till there is room for the next one
    n = max(5, fl(abs(b.x - d - me.x) / 3)); yield from me.play(Key(dict(chest=(-1, 3) if low else (-3, 1), head=(3, 9) if low else (-3, 1), hip=(-2, 1), fn=(4, 2), ff=(-2, 0), hn=(-3, 1)), n, go=b.x - d - me.x, how='both'))
def big_a(L):
    c, me, s = scene(L, 61); d = me.drag = Drag(c, me, L, s); b = Foe(c, 100, 84, big=True); b.speed = .8; F = [b]
    def g():
        strip.say('a big one does not fly'); yield from come(c, me, 40, b, n=20); b.way = (92, 84); strip.stick(1); strip.press('light'); strip.say('he runs right round it'); d.on = True; yield from lap(c, me, (134, 61), (134, 94), (66, 94)); d.on = False; strip.let('light'); yield from lead(c, me, 38)
        strip.say('heavy: the ring shuts'); yield from neck(c, me, s, L, d.rope, F, hold=10); yield from me.stand(6); strip.say('it sinks to the knee and burns'); yield from me.stand(26)
        strip.say('while it hangs there he strikes'); d.new(); b.y = 84; strip.tap('light'); d.on = True; me.heat = .6; yield from me.play(Key(dict(chest=(-5, 3), head=(-6, 5), hip=(-4, 3), wing=-.5, tail=.6), 7, go=-3, how='both')); c.thud(me.x - 8, me.y, .8)
        c.go(through(c, 7, 27, 12, lambda f: (f.hit(6, 0, 0, 40, size=1.8), splash(c, s, f, me, 1.2), setattr(c, 'stop', 3)))); yield from me.play(Key(dict(chest=(7, 4), head=(3, 7), hip=(4, 0), wing=-1, tail=.3, fn=(9, 2), ff=(12, 4), hn=(-9, 1), hf=(-6, 2)), 5, go=36, how='line'), Key(dict(chest=(8, 4), head=(4, 6), hip=(3, 0), wing=-.9, fn=(7, 0), ff=(9, 0)), 4, go=2)); me.heat = 0; d.on = False; d.rope.gone = c.t + 14; yield from me.settle(8); yield from me.stand(10); b.held_ = False; yield from off(c, me, -1)
    return film(c, g(), 280)
def big_b(L):
    c, me, s = scene(L, 86); k = Coat(c, me, ()); p = Pool(c, 60, 3); b = Foe(c, 82, 86, big=True); b.speed = .6
    def g():
        strip.say('a ram moves it a step'); yield from come(c, me, 42, b, n=20)
        for i in range(3): yield from room(me, b, 46); strip.tap('light'); yield from ram(c, me, s, k, i); i == 1 and strip.say('every ram that lands is a plate more')
        strip.say('its blow breaks a plate'); b.held_ = True; b.way = (me.x + 22, 86); yield from wait(3); me.struck(-1, 1.4); i = max(k.on); fling(c, k, me, (i,), -1); k.on.discard(i); yield from me.stand(8); strip.stick(-1); yield from me.turn('left', 1); yield from me.go(42 - me.x, run=True, speed=2.); strip.stick(1); yield from me.turn('right', 1); yield from wait(3); strip.stick(); k.on |= set(ORDER[:MOST[L]])
        strip.say('held: his skin goes on alone'); n = b.hits; c.go(falls(n)); yield from pulled(c, me, s, k, L, p); strip.say('it breaks at its knee'); yield from me.stand(26); bare_(me, False); me.full = .1; c.go(full(me, 1, 16)); yield from off(c, me, -1)
    def falls(n):
        while b.hits < n + 2: yield
        yield from wait(3); c.thud(b.x, b.y, 1.4); yield from knee(c, s, b, 44)
    return film(c, g(), 280)
def big_c(L):
    c, me, s = scene(L, 86); p = Pool(c, 60, 3); P = Points(me); b = Foe(c, 98, 87, big=True); b.speed = .5
    def g():
        strip.say('hot: the weight lies on it'); yield from come(c, me, 36, b, n=20); b.held_ = True; strip.tap('light'); yield from throw(c, me, s, p, 1); strip.tap('light'); yield from throw(c, me, s, p, 2); strip.say('heavy: set at once'); strip.tap('heavy'); me.heat = 1; yield from me.play(Key(dict(chest=(-4, -5), head=(-7, -7), hip=(-1, 2), wing=.6), 7, how='both')); c.go(sets(me, P, 3)); glassed(c, b, 4, 24); me.heat = 0; yield from me.play(Key(dict(chest=(5, 5), head=(6, 7), hip=(1, 0), wing=-.8), 2)); c.thud(me.x + 10, me.y, 1.2); yield from me.play(Key(dict(chest=(5, 5), head=(6, 7), hip=(1, 0), wing=-.6), 4)); yield from me.settle(6)
        strip.say('a point stays in it with each thrust')
        for i in range(3): yield from room(me, b, 70, True); strip.tap('light'); yield from thrust(c, me, s, P)
        yield from room(me, b, 58, True); strip.say('all the rest at once'); strip.tap('heavy'); yield from shiver(c, me, s, P, L); c.go(knee(c, s, b, 30)); yield from me.stand(18); yield from off(c, me, -1)
    return film(c, g(), 280)
def fight_a(L):
    c, me, s = scene(L, 60); d = me.drag = Drag(c, me, L, s); F = [Foe(c, 88, 60), Foe(c, 76, 84), Foe(c, 98, 88), Foe(c, 118, 80), Foe(c, 176, 98, big=True), Foe(c, 20, 100, dir='right'), Foe(c, 184, 62)]
    def g():
        strip.say('a dash through the first'); yield from come(c, me, 34, *F); strip.stick(1); strip.tap('light'); d.on = True; yield from dash(c, me, s, 48, 0); strip.say('held: right round the three'); strip.press('light'); yield from lap(c, me, (138, 60), (138, 100), (58, 100)); d.on = False; strip.let('light'); yield from lead(c, me, 38)
        strip.say('heavy: shut'); yield from neck(c, me, s, L, d.rope, F[1:4]); strip.say('it glows, and goes up once more'); yield from me.stand(6); F[5].way = lambda: (me.x - 26, me.y); F[5].speed = 1.4; yield from me.stand(18); strip.say('one behind him'); strip.stick(-1); yield from me.turn('left', 1); d.new(); strip.tap('light'); d.on = True; yield from dash(c, me, s, 12, 0); d.on = False; d.rope.gone = c.t + 30; strip.stick(); yield from me.settle(6); yield from me.turn('right', 1)
        strip.say('the last ones are out in the open'); d.new(); strip.stick(1); F[4].way = (152, 98); F[6].way = (116, 98); F[6].speed = 1.6; yield from me.go(56 - me.x, run=True, speed=2.); strip.tap('light'); d.on = True; yield from dash(c, me, s, 44, 0); strip.tap('light'); yield from dash(c, me, s, 22, 0, True); d.on = False; d.rope.gone = c.t + 20; yield from me.settle(8); yield from me.stand(6); yield from off(c, me)
    return film(c, g(), 300)
def fight_b(L):
    c, me, s = scene(L, 84); k = Coat(c, me, ()); p = Pool(c, 60, 3); F = [Foe(c, 84, 84), Foe(c, 22, 86, dir='right'), Foe(c, 140, 82), Foe(c, 158, 90), Foe(c, 138, 62), Foe(c, 178, 85, big=True), Foe(c, 152, 109)]; F[1].speed = 1.
    def g():
        strip.say('shoulder, hip: his skin sets'); yield from come(c, me, 46, *F[:5]); strip.tap('light'); yield from ram(c, me, s, k, 0); strip.tap('light'); yield from ram(c, me, s, k, 1); F[1].way = lambda: (me.x - 36, 85); F[1].speed = 2.4; strip.say('one from behind: a plate for a blow'); yield from me.stand(12); me.struck(1, 1.3); i = max(k.on); fling(c, k, me, (i,), -1); k.on.discard(i); yield from wait(4); strip.stick(-1); yield from me.turn('left', 1); strip.tap('light'); yield from ram(c, me, s, k, 2); F[1].way = (-70, 85)
        strip.stick(1); yield from me.turn('right', 1); strip.stick(); strip.say('heavy: all of them, ahead'); strip.tap('heavy'); c.go(gap_(k, .1, .95)); yield from me.play(Key(dict(chest=(-6, 1), head=(-9, 1), hip=(-3, 2), wing=.4, tail=.7), 9, how='both')); slough(c, k, me); shed(c, me, s); k.on.clear(); bare_(me); yield from me.play(Key(dict(chest=(7, 4), head=(8, 8), hip=(4, -2), wing=-.8, tail=-.4), 2)); c.thud(me.x + 10, me.y, 1.); yield from me.play(Key(dict(chest=(2, 1), head=(0, 0), hip=(-3, 3), wing=.3, tail=.6), 3, go=-3), Key(dict(chest=(2, 3), head=(3, 5), hip=(-2, 2), wing=-.2), 4, go=-1)); yield from me.settle(8)
        strip.say('bare: he keeps away'); strip.stick(-1); yield from me.turn('left', 1); yield from me.go(42 - me.x, run=True, speed=1.9); strip.stick(1); yield from me.turn('right', 1); yield from wait(3); strip.stick(); F[5].x = 214; F[5].way = (132, 85); F[5].speed = 2.; bare_(me, False); me.full = .1; c.go(full(me, 1, 16)); yield from me.stand(16)
        k.on |= set(ORDER[:8]); [k.new.__setitem__(j, c.t) for j in k.on]; strip.say('held: the whole beast goes, and bites'); yield from pulled(c, me, s, k, L, p); yield from me.stand(24); bare_(me, False); yield from off(c, me, -1)
    return film(c, g(), 300)
def fight_c(L):
    c, me, s = scene(L, 86); p = Pool(c, 60, 3); P = Points(me); F = [Foe(c, 92, 86), Foe(c, 108, 84), Foe(c, 10, 87, dir='right'), Foe(c, 168, 86), Foe(c, 186, 88), Foe(c, 196, 42)]; F[5].speed = .25; F[5].way = (182, 40); F[3].speed = F[4].speed = .1
    def g():
        strip.say('while it is hot: far'); yield from come(c, me, 48, *F); strip.tap('light'); yield from throw(c, me, s, p, 1); strip.stick(-1); strip.say('and behind him, where the stick says'); yield from me.turn('left', 1); strip.tap('light'); yield from throw(c, me, s, p, 0); strip.stick(1); yield from me.turn('right', 1); strip.stick(); strip.say('from above, and it sets'); strip.tap('light'); yield from throw(c, me, s, p, 2); c.go(sets(me, P)); yield from me.stand(10)
        strip.say('a thrust. the point stays in it, and runs hot'); strip.tap('light'); yield from thrust(c, me, s, P); yield from me.stand(8); strip.say('held: they run into the rest'); strip.press('light'); [setattr(f, 'way', lambda f=f: (me.x + 10, me.y)) or setattr(f, 'speed', 2.8) for f in F[3:5]]; yield from me.play(Key(dict(chest=(-2, 5), head=(2, 6), hip=(-3, 2), wing=-.3), 5, how='both'))
        for i in range(24):
            for f in F[3:5]:
                if f.stunned <= 0 and f.x - me.x < TIP[L]: f.hit(4.6, 0, 1.4, 60, size=1.4); me.jolt = 2.5; n = nxt(P); n is not None and (P.broken.add(n), inside_(c, s, f))
            yield
        strip.let('light'); strip.say('heavy: the neck strikes the ground'); strip.tap('heavy'); yield from shiver(c, me, s, P, L); strip.say('and it is soft again'); strip.tap('light'); yield from throw(c, me, s, p, 1); yield from me.stand(6); yield from off(c, me, -1)
    return film(c, g(), 300)
def rule_a(L):
    c, me, s = scene(L, 63); d = me.drag = Drag(c, me, L, s); F = [Foe(c, 92, 84), Foe(c, 152, 84)]
    def round_(say): d.new(); strip.press('light'); strip.say(say); d.on = True; yield from lap(c, me, (116, 63), (116, 95), (72, 95), speed=1.7); d.on = False; strip.let('light'); yield from lead(c, me, 46, 1.9)
    def g():
        yield from come(c, me, 52, *F, n=16); yield from round_('his way is a rope'); strip.say('heavy: it shuts, the ground goes'); yield from neck(c, me, s, L, d.rope, F[:1], fade=20); yield from me.stand(12); yield from lap(c, me, (46, 63), (60, 63)); yield from round_('nobody in it'); strip.say(''); yield from neck(c, me, s, L, d.rope, [], hold=2, fade=18); yield from off(c, me, -1)
    return film(c, g(), 230)
MORE = dict(big_a=big_a, big_b=big_b, big_c=big_c, fight_a=fight_a, fight_b=fight_b, fight_c=fight_c, rule_a=rule_a); SHOWN = {**{n: (2,) for n in ('big_a', 'big_b', 'big_c')}, **{n: (3,) for n in ('fight_a', 'fight_b', 'fight_c')}, 'rule_a': (1,)}
