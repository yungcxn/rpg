# w_shout_c.py: In and Out. held he breathes in: straw, turf, foes come to him, heels first; what came hangs before his chest as a turning knot, the count. a breath
# of stillness, then out again with all of it, one way. too long, and they are there: it bites and the knot falls down. the big one only skids.
from w_shout_a import *
class Draw:                                          # the field runs to him: s.k 0 to 1 how strongly, s.r how far off it is taken
    def __init__(s, c, me): s.c, s.me, s.k, s.r, s.t, s.f = c, me, 0.0, 40, 0.0, 1; s.x = me.x + 16; s.bits = [(hash_(i, 1, 5), hash_(i, 2, 5), hash_(i, 3, 5)) for i in range(26)]; c.back.insert(0, s.ground); c.front.append(s.air)
    def ground(s, a, t):
        if s.k <= .02: return
        b = a if s.f > 0 else a[:, ::-1]; x = s.x if s.f > 0 else W - 1 - s.x; s.t += .11 * s.k; inward(b, x, s.me.y - 4, 5, s.r, min(1, s.k * 1.3), s.t, half=.8)
    def air(s, a, t):                                # long blades and straw, heads toward his chest
        if s.k <= .15: return
        X, Y = s.x + 2 * s.f, s.me.y - 9
        for i, (u, v, w) in enumerate(s.bits):
            if u > s.k: continue
            q = (v + t * (.018 + .014 * w)) % 1; d = 10 + s.r * .85 * (1 - q) ** .8; A = (w - .5) * 1.5 * (1 - .4 * q); x, y = X + math.cos(A) * d * s.f, Y + math.sin(A) * d * .62; straw(a, s.c.lit, x, y, round(4 + 7 * (1 - q)), math.degrees(math.atan2(Y - y, X - x)), 's' if i % 3 else 'W')
def drag(q, x1, n, then=None, how=ease):             # it slides heels first, a tail of dust behind it, its heels plough
    held(q); x0 = q.x; f = 1 if x1 > x0 else -1; q.dir = 'right' if f < 0 else 'left'; y = q.y; q.c.lay(lambda a, k: k < n + 18 and groove(a, x0 + (x1 - x0) * .9 * max(0, (k - n) / 18), x0 + (x1 - x0) * .9, y, 3, to=q.x if k < n else None), n + 18, back=True)
    def g():
        for i in range(n): k = how((i + 1) / n); q.x = lerp(x0, x1, k); q.lean = .5 * math.sin(min(1, k * 1.5) * math.pi / 2) * (1 if q.dir == 'right' else -1) * f * -1; q.lift = 0 if q.big else 2 * math.sin(k * math.pi); i % 3 == 1 and q.c.dust(q.x - 7 * f, q.y, 4, -f); yield
        then and then()
    q.c.scripts.append(g())
def pull(d, r, n):                                   # for n frames, eased
    k0, r0 = d.k, d.r
    for i in range(n): u = ease((i + 1) / n); d.k = lerp(k0, 1, u); d.r = lerp(r0, r, u); yield u
def fade(c, d, n=9):                                 # the draw dies down, never in one frame
    k0, r0 = d.k, d.r
    def g():
        for i in range(n): d.k = k0 * (1 - (i + 1) / n); d.r = r0 * (1 - .6 * (i + 1) / n); yield
        d.k = 0
    c.scripts.append(g())
class Knot:
    """what came hangs and turns at the height of his chest, 14 px ahead of him: blades, pebbles, rags of turf, foes; r its size is the count. drop(): it falls; go(): all of it leaves"""
    def __init__(s, c, me, rg): s.c, s.me, s.rg, s.r, s.want, s.foes, s.rags, s.t1, s.f, s.spin, s.still = c, me, rg, 0.0, 0.0, [], [], None, me.f, 0.0, 1.0; s.b = [tuple(hash_(i, j, 9) for j in range(5)) for i in range(110)]; c.front.append(s.draw); c.each.append(s.tick)
    def mid(s): return s.me.x + (14 + s.r) * s.f, s.me.y - 9 - s.r * .35
    def place(s, A, k): x, y = s.mid(); return x + math.cos(A + s.spin) * s.r * k, y + math.sin(A + s.spin) * s.r * k * .85
    def tick(s, sc, t):
        if s.t1 is not None: return
        s.r += (s.want - s.r) * .14; s.spin += .17 * s.still
        for q, A, k, t0, n, x0, y0, l0 in s.foes: u = ease((s.c.t - t0) / n); x, y = s.place(A, k); q.x = lerp(x0, x, u); q.y = lerp(y0, s.me.y + 2, u); q.lift = max(0, lerp(l0, s.me.y + 2 - y - q.high, u)); q.turn = (math.degrees(s.spin) + A * 57) * u; q.z = 1200
    def take(s, q, A=0.0, k=.85, n=9): held(q); q.lean = 0; s.foes.append((q, A, k, s.c.t, n, q.x, q.y, q.lift))
    def add(s, x, y, w, i, A, k, n=22, seed=1):          # a rag of turf flies in and turns with it
        r = s.rg.add(x, y, 0, w=w, seed=seed, vx=-1); r.spin = 5; b = s.c.t; s.rags.append(r)
        def to(r): u = ease((s.c.t - b) / n) ** 1.3; X, Y = s.place(A, k); return lerp(x, X, u), lerp(y, s.me.y + 1, u), lerp(0, s.me.y + 1 - Y, u) + 10 * math.sin(u * math.pi)
        r.to = to
    def draw(s, a, t):
        if s.r < 1.5 or s.t1 is not None and t - s.t1 > 13: return
        x, y = s.mid(); lit = s.c.lit; k = 0 if s.t1 is None else t - s.t1
        if s.t1 is not None: x, y = s.at_
        for i, (h, q, p, w, z) in enumerate(s.b[:round(14 + s.r * 4)]):
            A = i * 2.4 + s.spin * (1.25 - .5 * h); R = s.r * (.2 + .95 * h ** .7); C = 'n' if i % 5 == 0 else 'sslWgs'[i % 6]; L = round(4 + 5 * q + s.r * .2)
            if k: X, Y = x + math.cos(A) * R + s.f * k * (9 + 7 * p), y + math.sin(A) * R * (1 + k * .16) + k * .4; [straw(a, lit, X - s.f * j * 6, Y, 7, 0 if s.f > 0 else 180, C) for j in range(2)]; continue
            tilt = w * math.pi; fl = .25 + .75 * z; ph = A * (1 if i % 7 else -1); O = s.r * (.45 + .62 * h) * (1 + .1 * math.sin(t * .3 + i))      # each blade on a way of its own round the middle, so no wheel
            def at_(B): u, v = math.cos(B) * O, math.sin(B) * O * fl; return x + u * math.cos(tilt) - v * math.sin(tilt), y + (u * math.sin(tilt) + v * math.cos(tilt)) * .9
            X0, Y0 = at_(ph); X1, Y1 = at_(ph - .35); an = math.atan2(Y0 - Y1, X0 - X1) + (q - .5) * .9; L = round(L * (1 if i % 9 else 1.7))
            for j in range(L): X, Y = round(X0 - math.cos(an + j * .05) * j), round(Y0 - math.sin(an + j * .05) * j); 0 <= X < W and 0 <= Y < H and (a.__setitem__((Y, X), Z['n' if j > L - 2 else C]), lit.__setitem__((Y, X), True))
        crumbs(a, lit, [(x + math.cos(A) * s.r * R + s.f * k * 11, y + math.sin(A) * s.r * R * (.85 + k * .1), i % 3) for i in range(round(2 + s.r * .4)) for A, R in [(i * 2.1 - s.spin * -1.1, .55 + .5 * s.b[i][1])]])
    def go(s): s.at_ = s.mid(); s.t1 = s.c.t; [setattr(q[0], 'z', 0) for q in s.foes]; return [q[0] for q in s.foes]
    def drop(s):                                     # he is struck: it falls where it hung
        for r in s.rags: r.to = None; r.vx = r.vu = 0; r.stays = False
        x, y = s.mid(); s.t1 = s.c.t - 99; g = random.Random(3); s.c.burst('dirt', x, s.me.y, 9, 12, 1.5, 0, 180, lift=1.2, shape='leaf', rest=8); s.c.burst('stone', x, s.me.y, 9, 6, 1.4, lift=1.2, shape='chip', rest=30, streak=0, life=40)
        for i in range(6): s.rg.add(x + g.uniform(-9, 9), s.me.y + g.uniform(-3, 6), 9, g.uniform(-.7, .7), 0, .8, g.uniform(6, 10), 20 + i, stays=False)
def rule():
    random.seed(5); c = Air(seed=34); me = Shouter(c, 84, 82, 2); q = rule_foe(c, 178, 82); d = Draw(c, me); rg = Rags(c, True); kn = Knot(c, me, rg)
    def go():
        keys.say('in: it comes, heels first'); keys.press('heavy', 2); me.gust = (-.5, .1); yield from me.play(Key(IN, 5, how='both')); me.tremble = 1; c.want = .3; later(c, 6, lambda: drag(q, me.x + 44, 24, lambda: kn.take(q, .4)))
        for i, _ in enumerate(pull(d, 130, 33)): me.gust = (-.9, .1); me.flare = .5 * i / 38; me.hold = i / 38; kn.want = 15 * i / 33; i in (14, 30) and keys.stage(1 + i // 30); i in (6, 14, 21) and kn.add(me.x + 80, 72 + i, 9, i, i, .6, 16, i); yield
        keys.say('it hangs before him'); fade(c, d); me.gust = (0, .2); yield from me.keep(9); me.tremble = 0; keys.let('heavy'); keys.say('out: with all of it'); me.still = False; yield from me.play(Key(PUSH, 2, 6, 'snap', 'nf')); kn.go(); me.gust = (1.4, .6); c.shake(7); x, y = me.x, me.y; q.turn = 0; q.y = y; fold(q, 6.4, 1.8, 17, 2, 1.8); c.want = 0
        for r in kn.rags: r.to = None; r.vx = 4 + r.w * .1; r.vu = 1.5; r.stays = False
        stay(c, lambda a, k: (lane(a, x + 10, y, 7, x + 20 + 96 * out((k + 1) / 9), open_=.2, sh=.7, run=min(k, 20) * .1), torn(a, x + 58, y + 1, 32, 8, 11, k=.72 * min(1, (k + 1) / 6), open_=.6)), 22, True); later(c, 26, lambda: gone(q)); yield from me.keep(8); me.flare = me.hold = 0; yield from me.settle(7); me.dir = 'left'; me.still = True
        keys.say('out alone moves only grass'); r = crab(c, -28, 83, lambda: (me.x - 26, 83) if c.t > 29 else None, 2.8); r.dir = 'right'
        while me.x - r.x > 52: yield
        keys.tap('heavy'); r.speed = .8; yield from me.play(Key(WIND, 4, how='both'), Key(PUSH.but(lean=.35), 2, 2, 'snap', 'nf')); me.gust = (.5, .2); X = me.x - 12; c.lay(lambda a, k: (fan(a, X, 82, 54 * out((k + 1) / 6), 26, 180, seed=5, shine=.32, k=min(1, (20 - k) / 9)), [straw(a, None, X - 6 - k * (3 + i % 3) - 5 * i, 74 + 3 * i, 5, 180, 'sWl'[i % 3]) for i in range(6) if k < 13]), 20, back=True); r.stunned = 13
        for i in range(13): r.lean = .45 * math.sin(min(1, i / 12) * math.pi); yield
        r.lean = 0; yield from me.settle(7); yield from me.stand(200)
    return c.film(go(), n=130)
def fight():
    random.seed(8); c = Air(seed=39); me = Shouter(c, 74, 82, 3); d = Draw(c, me); rg = Rags(c, True); A = crab(c, 124, 82); B = crab(c, 14, 84); B.dir = 'right'; G = prowl(big(c, 226, 80), 182, 80, 5, .8); P1, P2 = prowl(crab(c, 222, 62), 146, 62, 4, 1.2), prowl(crab(c, 232, 102), 138, 102, 4, 1.3)
    def short(q, pose, sm, n=11, vx=2.4, up=3.0, load=WIND):      # the short breath: it comes, the fist waits for it
        me.dir = 'right' if q.x > me.x else 'left'; f = me.f; d.f = f; d.x = me.x + 14 * f; keys.tap('light'); drag(q, me.x + 23 * f, n + 2); d.k = 0; d.r = 30; yield from me.play(Key(IN, 3, how='both'))
        for i, _ in enumerate(pull(d, 70, n - 1)): me.gust = (-.7, .1); i == n - 4 and setattr(me, 'p', load); yield
        fade(c, d, 6); yield from me.play(Key(pose, 2, 3, 'snap', sm)); fold(q, vx * f, up, 14 * f); c.shake(4); me.gust = (1, .3); x = me.x + 12 * f; stay(c, lambda a, k: fan(a, x, me.y, 40 * out((k + 1) / 7), 26, 0 if f > 0 else 180, seed=int(x) % 8), 10, True); later(c, 22, lambda: gone(q)); yield from me.keep(7)
    def past(q, y, n, wait):                         # a small one slides heels first past him and is gone behind him
        def go_(): drag(q, 12, n, lambda: (setattr(q, 'grip', None), fold(q, -1.2, 1.6, -14, 0), later(c, 12, lambda: gone(q))), how=lambda t: t ** 1.3)
        q.way = None; later(c, wait, go_)
    def go():
        keys.say('light: it comes to the fist'); yield from me.stand(1); yield from short(A, CROSS, 'n', 9); yield from short(B, HEEL, 'N', 10, load=LOAD); yield from me.settle(6)
        keys.say('heavy: they come, he goes'); me.dir = 'right'; d.f = 1; d.x = me.x + 16; keys.tap('heavy'); G.way = None; past(P1, 62, 20, 6); past(P2, 102, 21, 9); yield from me.play(Key(IN, 5, how='both')); d.r = 40
        for _ in pull(d, 120, 12): me.gust = (-.6, .1); yield
        x0 = me.x; me.still = False; fade(c, d, 8); d.x = me.x + 16; c.lay(lambda a, k: [straw(a, None, me.x - 12 - 7 * i - k, me.y - 3 - 4 * (i % 4), 6 + 2 * k // 2, 180, 'sWl'[i % 3]) for i in range(min(7, k))], 12, back=True); yield from me.play(Key(P['fly'], 9, G.x - 24 - me.x, 'into', '', lift=5)); G.hit(0, 0, 0, 22, size=2.2); push_(G, 14, 14, .42); c.shake(8); c.stop = 3; me.gust = (1.2, .4); x = me.x; stay(c, lambda a, k: fan(a, x + 14, 82, 30 * out((k + 1) / 7), 34, seed=6), 10, True); yield from me.keep(5); yield from me.play(Key(P['crouch'], 4, -8, 'out', lift=0)); yield from me.settle(5); me.still = True
        keys.say('back, for a long breath'); yield from me.go(56 - me.x, 3.2, run=True); me.dir = 'right'; d.x = me.x + 16; prowl(G, 182, 80, 4, .6); keys.press('heavy', 3); keys.say('heavy held: in'); E = crab(c, 226, 86, lambda: (144, 84), 3.0); kn = Knot(c, me, rg); yield from me.play(Key(IN, 5, how='both')); d.r = 30; later(c, 7, lambda: drag(E, me.x + 24, 27, how=lambda t: t ** 1.4))
        for i, _ in enumerate(pull(d, 96, 26)): me.gust = (-.8, .1); me.tremble = 1; c.want = .3 * i / 20; me.hold = i / 26; kn.want = 11 * i / 26; i in (8, 15) and kn.add(me.x + 90, 70 + i, 8, i, i, .7, 14, i); i == 20 and keys.stage(1); yield
        yield from me.keep(9); keys.say('too long: it bites, all falls'); E.lean = 0; E.dir = 'left'; E.lift = 0
        for i in range(3): E.x -= 2; E.lift = 3 * math.sin((i + 1) / 3 * math.pi); yield
        me.tremble = 0; keys.let('heavy'); kn.drop(); me.flash = 3; c.stop = 4; c.shake(8); c.want = 0; me.hold = 0; fade(c, d, 8); E.grip = None; E.stunned = 26; E.x = me.x + 17; me.gust = (1.4, .5); yield from me.play(Key(P['hurt'], 3, -10, 'snap')); yield from me.play(Key(P['hurt'].but(sink=4, lean=.45, head=(1, 1), near=(3, -4), far=(4, -5)), 9, -4, 'out')); yield from poke(c, me, E, vx=2.6, up=2.6); later(c, 20, lambda: gone(E)); yield from me.keep(4); yield from me.settle(5)
        keys.say('again: in, till it is bare'); keys.press('heavy', 3); d.x = me.x + 18; d.r = 40; y = me.y; c.lamp['he'] = lambda: (me.x + 20, me.y - 10, 60); C, F, D = prowl(crab(c, 226, 50), 168, 50, 4, 2.4), prowl(crab(c, 240, 68), 186, 68, 4, 2.4), prowl(crab(c, 226, 104), 160, 104, 4, 2.4); kn = Knot(c, me, rg); G.way = None; yield from me.play(Key(IN, 6, how='both'))
        bare = stay(c, lambda a, k: [torn(a, 176 - 14 * i, 26 + 32 * i, 27 + 5 * i, 6.5, i + 3, k=.85 * min(1, max(0, (k - 12 - 8 * i) / 14)), open_=.4) for i in range(3)], 52, True)
        for i in range(8): h = hash_(i, 3, 4); later(c, 4 + 4 * i, lambda i=i, h=h: kn.add(200 - 9 * (i % 3), 20 + 12 * i, 13 + i * 5 % 9, i, i * 2.3, .55 + .45 * h, 20, i + 2))
        for i, (q, yy) in enumerate(((C, 56), (F, 74), (D, 100))): later(c, 5 + 5 * i, lambda q=q, i=i: (setattr(q, 'way', None), drag(q, me.x + 60, 20, lambda: kn.take(q, i * 2.1, .9, 10), how=lambda t: t ** 1.4)))
        later(c, 12, lambda: drag(G, me.x + 88, 34, lambda: setattr(G, 'lean', .3)))
        for i, _ in enumerate(pull(d, 170, 46)): u = i / 46; me.gust = (-1.1, .2 * math.sin(i)); me.flare = u; me.hold = u; me.tremble = 1; c.want = .65 * u; kn.want = 23 * u; i % 15 == 14 and (keys.stage(1 + i // 15), c.shake(3)); me.p = IN.but(sink=-1, lean=-.3 - .25 * u); yield
        keys.say('a breath of stillness'); me.tremble = 0; me.gust = (0, 0); fade(c, d, 8); kn.still = .35; yield from me.keep(10); keys.let('heavy'); keys.stick(1); keys.say('and out, all of it, one way'); me.still = False; yield from me.play(Key(PUSH, 2, 6, 'snap', 'nf')); me.gust = (1.8, .8); c.shake(12); c.want = .85; later(c, 1, lambda: c.white(3, 5)); b = c.t; x = me.x; kn.go()
        stay(c, lambda a, k: lane(a, x + 10, y - 4, 14, x + 30 + 190 * out((k + 1) / 8), open_=.55, sh=.8, bend=.15, run=min(k, 26) * .13), 28, True); ends = [(174, 14), (196, 28), (150, 36), (198, 52), (192, 94), (146, 98), (172, 72), (196, 108)]
        for i, r_ in enumerate(kn.rags):
            ex, ey = ends[i]; a0, w0 = r_.a, r_.w; sx, sy, su = r_.x, r_.y, r_.up
            def fly(r, ex=ex, ey=ey, a0=a0, sx=sx, sy=sy, su=su, i=i, w0=w0): u = min(1, (c.t - b) / (8 + i % 4)) ** 1.2; r.a = lerp(a0 % 180, 176 + 9 * (i % 3), u); r.f = lerp(30, (30, 150, 30)[i % 3], u); r.w = lerp(w0, 15 + i * 5 % 9, u); return lerp(sx, ex, u), lerp(sy, ey, u), lerp(su, 0, u) + 10 * math.sin(u * math.pi)
            r_.to = fly
        goal = {C: (170, 44), F: (182, 66), D: (172, 104)}; st = {q: (q.x, q.y, q.lift, q.turn % 360) for q in goal}; G.hit(0, 0, 0, 60, size=2); held(G); G.lean = 0; gx = G.x; [(held(q), setattr(q, 'flash', 3), setattr(q, 'sq', 1)) for q in goal]; stay(c, lambda a, k: groove(a, gx, G.x, 82, 5), 14)
        for i in range(12):
            for j, q in enumerate(goal): u = min(1, (i + 1) / (9 + j)) ** 1.2; q.x, q.y = lerp(st[q][0], goal[q][0], u), lerp(st[q][1], goal[q][1], u); q.lift = lerp(st[q][2], 0, u) + 14 * math.sin(u * math.pi); q.turn = lerp(st[q][3], 540, u)
            u = out((i + 1) / 12); G.x = lerp(gx, 158, u); G.lean = .4 * math.sin(u * math.pi); i % 3 == 0 and c.dust(G.x + 6, y, 5, 1); i == 9 and (c.shake(10), c.turf(182, 60, 8, 3, 180), c.turf(182, 94, 8, 3, 180)); yield
        topple(G, 1); yield from me.keep(4); c.want = 0; keys.stick(0); keys.say('i breathed in and they came'); me.flare = 0; yield from me.keep(3); yield from me.settle(10); me.hold = 0; me.still = True; yield from me.stand(200)
    return c.film(go(), n=315)
