# w_hundred_a.py: a, The Rain. held, a fist of fire for every blow, the fan of them wider the longer it lasts; heavy held, all in one, as big as a
# house. he cannot turn while it rains and he pants after it. each fist flies a straight lane: who stands in the lane is struck, else the grass
from w_hundred_play import *
LANE = (0, -.5, .5, -.95, .3, .95, -.8, .7, -.9, .15); FAR = (34, 0, 12, 22, 40, 8, 30, 48, 4, 18)
def lane(w, fire, marks, i, wide, S=8.5, R=118, push=1.5, up=1.6, on_hit=None):      # one fist of the rain
    c, me, s = w.c, w.me, w.me.f; near_ = i % 2 == 0; x, y = me.x + 15 * s, me.y - 9; X, dy = min(W - 10, max(10, me.x + s * (R - FAR[i % 10]))), wide * LANE[i % len(LANE)]; hit_ = None
    for f in sorted(alive(c), key=lambda f: abs(f.x - me.x)):
        u = (f.x - x) / (X - x)
        if 0 < u <= 1.05 and abs(f.y - me.y - (dy + 5) * u) < S + (12 if f.big else 7) and f.lift < 24: hit_ = f; break
    p, sm = swing(near_); me.gust = (.35 if near_ else -.3, .6)
    if hit_:
        f = hit_
        def land(x_, y_): struck(c, f, 0 if f.big else s * push, up, .06 * dy / 10, 45 if f.big else 22, i=i); c.shake(2); driven(c, f, s) if f.big else None; on_hit and on_hit(f)
        fire.throw((x, y), (f.x - s * (S + f.w * .6), f.y - 9 - min(16, f.lift)), 4.5, S, 5, 1, 5, land, f=s, tail=2.2)
    else:
        def ground_(x_, y_): marks.add(x_ + s * 4, y_ + 3, s, S); c.turf(x_, y_ + 4, 3, 1.8)
        fire.throw((x, y), (X, me.y + dy - 4), 4.5, S, 7, 0, 5, ground_, f=s, tail=2.2, burst=.7)
    yield from me.play(Key(p, 1, .6, how='into', smear=sm)); yield from me.keep(2)
def driven(c, G, s, d=6):                            # the big one steps back, its heels dig two grooves that close again
    G.way = None; x0, y = G.x, round(G.y); c.lay(lambda a, k: setattr(G, 'x', min(W - 26, G.x + s * d * (.4, .3, .2, .1)[k])), 4); c.turf(x0 + 5 * s, y + 1, 4, 2)
    def g(a, k):
        for j in (0, 1):
            for x in range(round(min(x0, x0 + s * d)) - 5 + 9 * j, round(max(x0, x0 + s * d)) - 3 + 9 * j):
                if noise(x / 3.0, j * 4.0, 5) > k / 36: [dot(a, x, y + 1 + 2 * j + q, v) for q, v in ((-1, 'g'), (0, 'n' if k < 26 else 'g'), (1, 'g'))]
    c.lay(g, 38, back=True)
def heatline(c, x0, y0, f):                          # what the hold does to the ground: a crack runs to a foe's feet and burns there, so it jumps
    q = jag(x0, y0, f.x - 6, f.y + 1, .3, c.t, 6); n = len(q)
    def g(a, k):
        for j in range(min(n - 1, 1 + k * (n // 3 + 1))):
            if j / n > (k - 9) / 7: trace(a, q[j:j + 2], 'g', 3); trace(a, q[j:j + 2], 'k' if k > 8 else 'r', 1, c.lit if k < 9 else None); k < 7 and j % 2 and trace(a, q[j:j + 2], 's', 1, c.lit)
    c.lay(g, 17, back=True)
def rule():
    c, w, me, fire, marks = start(2, 36, 82, 31, 45); f = crab(c, 138, 45, lambda: (138 + 5 * math.sin(c.t / 6), 45), .5); f.dir = 'left'
    def go():
        keys.say('one stands beside his way'); yield from me.stand(6); keys.say('light held: it rains fists'); keys.press('light', 3); c.want = .3; c.lamp['r'] = lambda: (100, 74, 90); w.load(6, 6); yield from me.play(Key(P['wind'].but(near=(-8, -10), sink=1, lean=-.15), 6, -2, how='both'))
        for i in range(19):
            z = min(2, i // 6)
            if i in (0, 6, 12): keys.stage(z + 1); keys.say(('narrow at first', 'the longer, the wider', 'and now it reaches him')[z]); me.flare = .25 * (z + 1)
            if i == 11: f.dir = 'left'; f.vu, f.lift = 1.8, .1
            yield from lane(w, fire, marks, i, (4, 17, 32)[z], 8 + z, R=128, push=1.9, up=2.6, on_hit=lambda f: setattr(f, 'z', 900))
        keys.let('light'); c.want = 0; keys.say('after it he has to pant'); me.flare = 0; yield from me.play(Key(P['crouch'].but(sink=1, near=(5, -4), far=(6, -5), lean=.55, feet=((-4, 0), (4, 0))), 4, how='both')); f.stunned = min(f.stunned, 6); f.way = lambda: (138, 45); f.speed = 2.0; yield from breath(me, 15); yield from me.settle(4)
        keys.say('only a tap: one, straight ahead'); f.dir = 'left'
        def past(X, Y): marks.add(X + 5, Y + 5, 1, 9); c.turf(X, 84, 4, 2)
        yield from straight(w, fire, None, 9, True, 5, 6, (156, 76), past, burst=.7); yield from me.play(Key(P['guard'].but(sink=0), 5, -3, how='both')); keys.say('it stands where it stood'); yield from me.settle(6); yield from me.stand(60)
    return c.film(go(), n=130)
class House:
    """all of them in one: S grows by stages as small ones fly into its back, trembles, leaves slowly and takes along who stands before it"""
    def __init__(s, w, fire): s.w, s.fire = w, fire; s.S = 5.0; s.want = 11.0; s.ax = w.me.x + 26; s.go = None; s.eat = 0; s.x = w.me.x + 34; s.y = 0; s.on = []; s.trod = None; s.fly = 0; c = w.c; c.front.append(s.draw); c.scripts.append(s.run()); c.lamp['house'] = lambda: (s.x, s.y, 30 + 2.2 * s.S)
    def run(s):
        w, me, c = s.w, s.w.me, s.w.c; t = 0
        while s.eat < 1:
            t += 1; s.S += (s.want - s.S) * .3
            if s.go is None: s.x += (s.ax + s.S * 1.05 - s.x) * .3; s.y = me.y + 7 - s.S + .8 * math.sin(t * .35)
            else:
                k = min(1, s.go[1] / s.go[2]); s.x = lerp(s.go[0], s.go[3], k ** 2.1); s.go[1] += 1
                for f in alive(c):
                    if f not in s.on and f.x < s.x + s.S * .96 + 7 and f.x > me.x + 20 and abs(f.y - 8 - s.y) < s.S + 16: s.on.append(f); s.take(f)
                for f in s.on: f.x = min(W - 6, max(f.x, s.x + s.S * .82 + (0 if f.big else 3))); f.stunned = 99
                if s.go[1] % 3 == 0: c.dust(s.x, me.y + 8, 7, 1); c.turf(s.x + s.S * .5, me.y + 8, 3, 2.4); c.shake(3)
                if k >= 1: s.eat += 1 / 11
            yield
    def bite(s, *_): s.want = min(43, s.want + 1.95); s.S += 1.4; s.w.c.shake(2)      # one more has gone into it: it swells at once
    def take(s, f): c = s.w.c; f.hit(0, 0, 0, 99); f.grip = True; f.z = 2000 if f.big else 900; x0 = f.lift; c.lay(lambda a, k: s.eat or (setattr(f, 'turn', (24 if f.big else 50 * (1 if f.y > 78 else -1)) * min(1, k / 6)), setattr(f, 'lift', max(x0, min(6, k * 1.5)))), 30); c.shake(4); fold(c, f)
    def draw(s, a, t):
        if s.eat < 1: j = (t % 2) * (s.S > 30 and s.go is None); fist(a, s.w.c.lit, s.x + j, s.y, s.S, 0, 1, t, 1.35, seed=4, eat=s.eat, heat=.06 * (s.S > 30))
def fight():
    c, w, me, fire, marks = start(3, 40, 80, 27, 45); A, B = crab(c, 88, 80), crab(c, 126, 70, lambda: (108, 78), .5); C = crab(c, 176, 88, lambda: (138, 84), .8); G = big(c, 236, 80, None, .7); D = crab(c, 232, 44); E = crab(c, 234, 112); F = crab(c, -20, 92)
    def on_(f): c.stop = max(c.stop, 0)
    def tow():                                       # heavy: one straight, the last ones hang behind it, it carries off who it meets
        keys.tap('heavy'); keys.say('heavy: the last ones go along'); w.load(7, 9); me.gust = (-.6, .5); yield from me.play(Key(P['wind'].but(near=(-9, -11), sink=2, lean=-.3), 6, -3, how='both')); yield; x, y = me.x + 18, me.y - 10; took = []
        def carry(X, Y, S, k):
            for f in (B, C):
                if f not in took and not f.hidden and f.x < X + S + 6: took.append(f); struck(c, f, 0, 0, 0, 99); f.grip = True; c.shake(5); c.stop = 1; f.flash = 1
            for f in took: f.x = X + S + (2 if f is B else 12); f.lift = 6; f.turn = 24
        def end(X, Y):
            c.shake(7); c.turf(X, 86, 10, 3)
            for i, f in enumerate(took): f.grip = None; f.vx, f.vu, f.spin = 2.0 + i, 3.4 - i, 16; dies(c, f, 11 + 3 * i)
        fire.throw((x, y), (164, y), 9, 16, 9, 2, 7, end, tail=2.0, carry=carry, how=1.1, push=6); me.gust = (1.4, .6)
        for i, (dx, dy) in enumerate(((-4, -12), (-6, 9), (-9, -3))): fire.throw((x + dx, y + dy * .4), (132 + dx * 2, y + dy), 5, 7.5, 10 + i, 0, 5, tail=2.2, how=1.1, burst=0)
        yield from me.play(Key(P['cross'].but(lean=.55, sink=0), 2, 7, how='into', smear='n')); yield from me.keep(9)
    def go():
        keys.say('light: a fist of fire each'); yield from straight(w, fire, A, 9, True, 4, 4, None, lambda *_: (struck(c, A, 1.6, 1.4), c.shake(3)), hold=2); yield from straight(w, fire, A, 10.5, False, 4, 4, None, lambda *_: (struck(c, A, 1.6, 3.4, -.5, 60), c.shake(4), dies(c, A, 13)), hold=3)
        yield from tow(); prowl(c, G, 74, 0, 3, 1.5); prowl(c, D, 100, -30, 5, 2.4); prowl(c, E, 92, 25, 5, 2.4); yield from me.play(Key(P['guard'].but(sink=0), 6, -4, how='both')); yield from me.keep(9)
        keys.say('held: it rains, and it widens'); keys.press('light', 3); c.want = .35; c.lamp['r'] = lambda: (112, 74, 96); w.load(6, 6); yield from me.play(Key(P['wind'].but(near=(-8, -10), sink=1, lean=-.15), 6, -2, how='both')); prowl(c, G, 70, 0, 2, 2.2)
        for i in range(22):
            z = min(2, i // 7)
            if i in (0, 7, 14): keys.stage(z + 1); me.flare = .3 * (z + 1); c.want = (.35, .5, .65)[z]
            if i == 12: F.way = lambda: (me.x - 14, me.y + 3); F.speed = 2.1
            if i == 15: keys.say('he cannot turn while it rains')
            yield from lane(w, fire, marks, i, (5, 20, 33)[z], (8.5, 9.5, 10.5)[z], push=(1.2, 1.4, 1.6)[z])
            if abs(F.x - me.x) < 19: break
        F.way = None; F.dir = 'right'; F.vx, F.vu, F.lift = .5, 1.6, .1; yield; yield; keys.let('light'); keys.say('bitten from behind'); me.flash = 3; me.flare = .8; c.shake(7); c.stop = 2; c.want = 0; me.gust = (1.6, .5); yield from me.play(Key(P['hurt'].but(lean=.35), 3, 7, 'snap')); F.vx = -2.6; F.stunned = 6; me.flare = 0; prowl(c, F, -40, 4, 3, 1.6); yield from breath(me, 17)
        prowl(c, G, 128, 0, 5, .8); prowl(c, D, 126, -30, 9, 1.4); prowl(c, E, 122, 24, 9, 1.4); me.dir = 'left'; F.way = None; keys.stick(-1); keys.say('that one first'); yield from straight(w, fire, F, 11, True, 4, 3, None, lambda *_: (struck(c, F, -2.6, 3.0, 0, 60), c.shake(5), dies(c, F, 12)), hold=4); keys.stick(0); me.dir = 'right'
        yield from me.play(Key(P['guard'].but(sink=0), 5, 0, how='both')); yield from me.go(30 - me.x, 1.6, turn=False); me.calm = False; keys.say('heavy held: all of them in one'); keys.press('heavy', 3); h = House(w, fire); c.want = .5
        for i in range(22):
            z = min(2, i // 6)
            if i in (0, 6, 12): keys.stage(z + 1); c.want = (.5, .75, .95)[z]; me.flare = .35 + .3 * z; c.shake(3 + 2 * z); [heatline(c, h.x + h.S, 82, f) for f in alive(c)] if z else None; later(c, 3, lambda z=z: scare(c, h.x + 40, 80, 60 + 10 * z, (), 1.2)) if z else None
            if i == 13: keys.say('as big as a house')
            if i == 7: rim_light(me)
            if i % 4 == 3: c.lay(lambda a, k, i=i: smoke(a, c.lit, me.x - 5 + i % 3, me.y - 17 - k * .5, 10 * min(1, k / 4, (18 - k) / 6), 2.2, c.t, i, 0, -.5) if 1 < k < 17 else None, 18)
            if i < 17:                               # the small ones stream out of both hands into its wrist; each blow shoves him back on his heels
                near_ = i % 2 == 0; p, sm = swing(near_); hx, hy = me.x + 13, me.y - 9; me.gust = (-.7 - .4 * z, .7); fire.throw((hx, hy), (h.ax + 3 + h.S * .12, h.y + h.S * .62 * LANE[i % 10]), 5, 6 + z, 4, 0, 3, h.bite, tail=2.6, burst=.9); yield from me.play(Key(p.but(lean=.45, sink=1), 1, 0, how='into', smear=sm)); yield from me.keep(2); me.x -= .55
            else: yield from me.play(Key(P['palms'].but(sink=3, lean=.75, feet=((-11, 0), (3, 0))), 3, -.8, how='both')); me.tremble = 1; c.turf(me.x - 8, me.y + 1, 2, 1.6, 150)
        me.tremble = 0; keys.let('heavy'); keys.say('it leaves slowly'); x0 = me.x + 22; h.go = [h.x, 0, 27, 150]; me.gust = (-2, .8); me.flare = 1; c.shake(8); q = [0, 0]
        def road(a, t): q[0] = max(q[0], min(1, (h.x + h.S * .6 - x0) / 142)); q[1] += h.eat > 0; fan(a, c.lit, x0, 82, 142, 27, t, q[0], max(.2, 1 - q[1] / 90), 3)
        c.back.insert(0, road); yield from me.play(Key(P['palms'].but(sink=1, lean=.55), 2, 5, how='into')); yield from me.keep(24, fn=lambda i: setattr(me, 'gust', (-1.1 + .5 * math.sin(i), .5)))
        rim_light(me, None); c.stop = 3; c.lay(lambda a, k: splash(a, c.lit, h.x + h.S * .9, 60, 34, 0, 9, 4, 75, k // 2), 8, back=True); c.shake(10); c.turf(180, 82, 14, 3.6); c.burst('ember', 178, 80, 14, 24, 3.4, 180, 200, lift=2.6, life=34); keys.say('')
        for f in h.on: f.grip = None if not f.big else True; f.vx, f.vu, f.spin = (-.8, 4.4, 14) if f is D else (-.6, 3.6, -14), 0, 0
        for f in (D, E): f.vx, f.vu, f.spin, f.turn = -.7, 4.0, 13, 0; f.lift = max(f.lift, 1); f.stunned = 99; dies(c, f, 15 if f is D else 19)
        lay_down(c, G, 1, 8, 2); G.z = 900; yield from me.keep(6); c.want = 0
        for i, (dx, dy) in enumerate(((84, -18), (108, 14), (126, -6))): c.lay(lambda a, k, i=i, dx=dx, dy=dy: lick(a, c.lit, x0 + dx, 83 + dy, (3.4 - .4 * (i % 2)) * min(1, (k + 1) / 4, (46 - k) / 20), 90 + 5 * i, 1, c.t + i * 4, i + 2), 46, back=True)
        me.flare = .3; yield from me.play(Key(P['crouch'].but(sink=1, near=(5, -4), far=(6, -5), lean=.55, feet=((-4, 0), (4, 0))), 6, -3, how='both')); keys.say('spent: he lost count'); yield from breath(me, 26); me.flare = 0; yield from me.settle(8); yield from me.stand(90)
    return c.film(go(), n=346)
