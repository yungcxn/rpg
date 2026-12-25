# try_.py: the kit shown at work: every move of him, a claw, a bite, foes; copy from here. build.py try_
from arena import *
def moves(L):
    c = Stage(); me = Dragon(c, 60, 78, L); a = Foe(c, 150, 80); b = Foe(c, 172, 92, big=True); me.track('near')
    def g():
        strip.say('he stands, then walks'); yield from me.stand(20); strip.stick(1); yield from me.go(30); strip.stick()
        strip.tap('light'); strip.say('a claw'); yield from me.play(Key(dict(chest=(-2, 1), head=(-1, -1), fn=(-3, 8), hot=1), 6, how='both'), me.smear_on, Key(dict(chest=(2, 2), head=(2, 2), fn=(12, 7), hot=1.5), 2, 6, 'line'))
        for f in ahead(c, 40): f.hit(2, up=2); c.stop = 2
        yield from me.play(Key(dict(chest=(2, 3), head=(2, 3), fn=(11, 0)), 3)); me.smear_off(); yield from me.settle()
        strip.tap('heavy'); strip.say('a bite'); yield from me.play(Key(dict(chest=(-3, 1), head=(-4, -4), grin=1, wing=.3), 8, how='both'), Key(dict(chest=(3, 3), head=(8, 6), grin=1, hot=2, wing=-.3), 3, 8, 'into'), Key(dict(chest=(3, 3), head=(8, 7), hot=2, wing=-.3), 2)); yield from me.settle(10)
        strip.say('struck, turned, home by his glide'); me.struck(-1); yield from me.stand(16); yield from me.hurt(); yield from me.turn('left'); yield from me.stand(8); yield from me.glide(); yield from me.turn('right'); yield from me.go(60 - me.x, 78 - me.y, turn=False); yield from me.stand(20)
    a.speed = b.speed = .4; a.way = lambda: (me.x + 44, 80); c.each.append(smear(me, 'near')); return film(c, g())
SCENES = dict(moves=moves); LEVELS = {}
def shapes_(L):
    """a tail that is led by hand, a thing drawn into him, him gone out, seen from behind, fire on the ground"""
    c = Stage(); me = Dragon(c, 80, 80, L); u = [0.]; me.track('tail')
    def over_back(o, m, me):                        # the tail's rows bend up over his back: u 0 at rest, 1 above his neck
        if me.dir not in ('right', 'left') or not u[0]: return
        x0, y0, _ = o['tail'][0]; goal = [(x0, y0), (x0 - 8, y0 - 8), (x0 - 7, y0 - 20), (x0 + 2, y0 - 28), (x0 + 12, y0 - 26)]; o['tail'] = [(lerp(x, a, u[0]), lerp(y, b, u[0]), r) for (x, y, r), (a, b) in zip(o['tail'], goal)]
    me.shapes.append(over_back)
    def tip(px, q, p): x, y, _ = p.tail[-1]; K = red.K; red.lay(px, {(round(x * K[0]) + a, round(y * K[1]) + b): 's' for a in range(-1, 2) for b in range(-1, 2)})
    me.part('tail', tip)
    def g():
        strip.say('the tail over his back'); yield from me.stand(8); me.calm = False
        for i in range(10): u[0] = EASE['both']((i + 1) / 10); yield
        me.smear_on()
        for i in range(4): u[0] = 1 - EASE['into']((i + 1) / 4); yield
        me.smear_off(); yield from me.settle(); strip.say('gone out, from behind, fire'); me.tint = COAL; yield from me.stand(10); me.tint = None; me.dir = 'up'; yield from me.stand(10); me.dir = 'down'; burnt(c, 150, 82, 16); t0 = c.t
        c.each.append(lambda sc, t: t - t0 < 30 and sc.put(Cell(ink(tongues(-14, 14, 14, t, 3)), True), 150, 84, shadow=False)); yield from me.stand(34)
    c.each.append(smear(me, 'tail', 6)); return film(c, g())
SCENES['shapes_'] = shapes_
