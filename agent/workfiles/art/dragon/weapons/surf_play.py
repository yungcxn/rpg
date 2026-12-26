# surf_play.py: the big foe (2) and the fight (3) of chapter 7, surf.py. a big one stands 6 fires, a hard one counts two; it is never lifted
from surf_moves import *
def big(L, inside):
    c, me, st = start(L, 40); b = Foe(c, 106, 84, big=True); b.stands = 6
    def g():
        yield from enter(c, b, n=20); strip.say('the wave tears open at it, it stands'); at_him(b, me, 50, .45); yield from tears(c, me, 0, frees(c, me, 9, 20, 3, 1.6, up=7, hang=5)); yield from rest(me, 8); yield from old.slam(c, b, me)
        strip.say('the other paw: higher, it still stands'); yield from tears(c, me, 1, frees(c, me, 10, 29, 7, 1.7, up=8, hang=6, ahead=((30, -8), (42, 5)))); yield from rest(me, 14); b.stands = 6; b.speed = .15; yield from springs(c, me, 30); strip.press('light')
        if inside:
            strip.say('held: he runs it down inside the wave'); w = yield from closes(c, me, L, 26); strip.stick(1); yield from runs(c, me, w, ((30, 0),), .5, 1); strip.stick(); strip.let('light'); strip.say('let go: the wave shoves it on and breaks on it'); b.burns = max(getattr(b, 'burns', 0), 4); yield from digs(c, me, w, 36, False, 2.4)
        else:
            strip.say('held: the wave shoves even the big one'); w = yield from mount(c, me, L, 29); w.top = 40; strip.stick(1); yield from rides(c, me, w, ((28, 0),), 24); strip.stick(); strip.let('light'); strip.say('let go: over its head, and it falls on it'); b.burns = max(getattr(b, 'burns', 0), 4); yield from leaps(c, me, w)
        yield from fast(c, me, 40, v=5.)
    return film(c, g())
def a_big(L):
    """the wave bears it along, he goes over it, all of it falls on it from above"""
    return big(L, False)
def b_big(L):
    """he shoves it from inside the wave, digs in, the wave takes it on and breaks on it"""
    return big(L, True)
def fight(L, inside):
    c, me, st = start(L, 40); A, B = Foe(c, 96, 86), Foe(c, 119, 79); C, D, E, F, G = (Foe(c, 600, 84) for _ in range(5)); K = [Foe(c, 600, 80) for _ in range(3)]
    def held(way, path, n, end):
        strip.press('light')
        if inside: w = yield from closes(c, me, L, 27, wind=4); strip.stick(way, 1); yield from runs(c, me, w, path, .75, 2, .9); strip.stick(); strip.let('light'); strip.say(end); yield from digs(c, me, w, 35, True, 3.)
        else: w = yield from mount(c, me, L, 30, wind=4); w.top = 43; strip.stick(way, 1); yield from rides(c, me, w, path, n); strip.stick(); strip.let('light'); strip.say(end); yield from leaps(c, me, w, True)
    def g():
        yield from enter(c, A, B, n=11); strip.say('a claw, a wave'); yield from tears(c, me, 0, frees(c, me, 9, 20, 3, 2.2, up=7, hang=5, ahead=((42, -4),)), ready=5); yield from rest(me, 4 if inside else 3); strip.say('the other paw: it rides up on it'); yield from tears(c, me, 1, frees(c, me, 10, 30, 7, 3.9, True, up=7, hang=6, ahead=((30, 7),)), ready=4); yield from rest(me, 4 if inside else 3)
        swept(c); come(c, dict(zip((C, D, E), ((100, 78), (113, 92), (127, 82)))), 18); yield from springs(c, me, 28); strip.say('held: he runs in the wave' if inside else 'held: he leaps onto the wave'); yield from held(1, ((14, -8), (16, 14), (10, -6)), 16, 'it goes on without him, to both sides' if inside else 'over them, it breaks to both sides'); 
        come(c, {F: (70, 78), G: (52, 91)}, 20); yield from face(me, 'left'); strip.say('behind him: and back the same way'); yield from held(-1, ((18, 6), (18, -8)), 9, 'let go: he digs in, it goes on' if inside else 'let go: over their heads'); swept(c)
        come(c, dict(zip(K, ((146, 74), (150, 94), (20, 82)))), 18); yield from face(me, 'right'); strip.stick(1); yield from me.go(90 - me.x, 84 - me.y, run=True, speed=3. if inside else 5.); strip.stick(); strip.say('heavy held: both sides on him'); P = []
        def sends(k): q = Wave(c, (184, 12)[k], 84, 11, 32 + 2 * k, 11 + k, (-1, 1)[k], (2.5, 3.)[k] + .8 * (not inside)); q.push = True; P.append(q); c.go(q.rides(8, 10))
        yield from shut(c, me, 2, sends); n = 0
        while n < 30 and P[0].x - P[1].x > 62: n += 1; yield
        for q in P: q.gone = True
        c.flash = 2; yield from burst_(c, me, 50, 86); yield from fast(c, me, 40, v=6.); yield from wait(4 if inside else 2)
    return film(c, g())
def a_fight(L):
    """wave on wave, up on its back through all of them, back the same way, the heavy closes it"""
    return fight(L, False)
def b_fight(L):
    """the same field, run through from inside the wave"""
    return fight(L, True)
