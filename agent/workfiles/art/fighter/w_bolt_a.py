# w_bolt_a.py: The Figure. he kicks from star to star, a thread ties them; back on the first the outline he ran is the cut: that one plate of lawn goes up,
# earth at its sides, light under it, throws who stands on it, tilts and falls back. a stamp before that burns only along the thread.
from w_bolt_play import *
def edges(q): return on_seg(list(q) + [q[0]])
def cut_way(q, seed=1): return [p for i, e in enumerate(edges(q)) for p in crooked(*e[0], *e[1], 12, .15, seed + i)[:-1]]       # the edge of the figure as the ground tears: the corners he ran, small teeth between
def lifted(a, lit, q, up, tilt, glow, t=0, seed=1, thick=9):   # the plate: its grass as it was, up px high, tilt px a px of width; below its near edge earth, below that light
    m = ground.poly(q); cx = sum(x for x, _ in q) / len(q); bare = a.copy(); n = noise(XX / 3, YY / 2, seed); fl = noise(XX / 2.6, YY / 4 - t * .6, seed + 2); e = ground.grow(m) & ~m
    ray = noise(XX / 1.25, YY / 14 + t * .7, seed + 4); a[m] = Z['k']; a[m & (fl < glow * .55)] = Z['n']; a[m & (ray < glow * .44)] = Z['p']; a[m & (ray < glow * .3)] = Z['W']
    if lit is not None and glow > .2: lit |= m
    top = np.zeros((H, W), bool); side = np.zeros((H, W), bool)
    for X in np.nonzero(m.any(0))[0]:
        ys = np.nonzero(m[:, X])[0]; d = max(0, round(up + tilt * (X - cx)))
        for y in ys:
            if 0 <= y - d: a[y - d, X] = bare[y, X]; top[y - d, X] = True
        y1 = ys[-1] - d
        for j in range(1, min(d, thick + (X * 7 // 3) % 4) + 1):
            if 0 <= y1 + j < H: a[y1 + j, X] = Z['n' if j < 3 or n[y1 + j, X] > .5 else 'k']; side[y1 + j, X] = True
        if d > thick + 3 and glow > .3 and X % 3 and y1 + thick + 3 < H: a[y1 + thick + 2 + (X * 5) % 3, X] = Z['i']
    stones = side & (noise(XX / 2.4, YY / 1.6, seed + 5) > .8); a[stones] = Z['b']; rim = top & ~np.roll(top, -1, 0); a[rim & (n > .3)] = Z['g']; far = top & ~np.roll(top, 1, 0); a[far] = Z['g']; edge = ground.grow(top | side) & ~(top | side) & ~m; a[edge] = Z['k']
    roots = np.roll(side, 1, 0) & ~side & (XX % 7 == seed % 7); a[roots] = Z['g']
    if lit is not None and glow > .2: lit |= top | side | edge
    a[e & ~edge & ~top & ~side & (n < glow)] = Z['p']
def scar(a, q, t, k=0.0):                            # what stays: the same corners, a thin torn line, whole grass inside; k: how much still glows
    m = ground.poly(q); near = m & ~np.roll(m, -1, 0); ed = (m & ~(np.roll(m, 1, 1) & np.roll(m, -1, 1) & np.roll(m, 1, 0))) | near; n = noise(XX / 4, YY / 3, 6); a[np.roll(ed, 1, 0) & ~m & (n > .4)] = Z['g']; a[ed & (n > .16)] = Z['n']; a[np.roll(near, -1, 0) & m & (n > .3)] = Z['n']; a[near & (n > .3)] = Z['k']
    if k > .05: a[ed & (n < .7 * k)] = Z['p']; a[ed & (n < .4 * k)] = Z['i']
def erupt(F, q, foes, seed=1, high=40, dark=True, up=18, land=None):               # 4 frames it runs round, then the plate goes up, tilts, hangs, falls back; -> the generator, he stands. land: where who was on it comes down
    c = F.c; t0 = c.t + 4; way = cut_way(q, seed); cx = sum(x for x, _ in q) / len(q); wide_ = max(x for x, _ in q) - min(x for x, _ in q); F.shine(list(q) + [q[0]], 40, 1.1, 30, dark); per = [((p[0] + r[0]) / 2 if u else p[0], (p[1] + r[1]) / 2 if u else p[1], u) for p, r in edges(q) for u in (0, 1)]
    def at(e):
        if e < 7: u = 1 - (1 - (e + 1) / 7) ** 2.6; return up * u, 0
        if e < 16: u = (e - 7) / 9; return up * (1 + .12 * math.sin(u * math.pi)), .16 * u * u * (3 - 2 * u)
        u = min(1, (e - 15) / 7); return up * max(0, 1 - u ** 2.2), .16 * (1 - u ** 3)
    def back(a, t):
        e = t - t0
        if e == 0: F.threads.clear()
        if e < 0: S = way + way[:1]; m = max(2, round(len(S) * (e + 5) / 4)); light(a, c.lit, [(S[:m], [2.0] * m)], 'violet', 0, t // 2); return
        glow = 1 if e < 14 else max(0, 1 - (e - 14) / 10); z = min(1, (e + 1) / 3) * max(0, 1 - max(0, e - 12) / 9)
        if z > .1: [climb(a, c.lit, x, y, high * (1.3 if not u else .6) * z, t, i + 3, 2.9 if not u else 1.6, (-.16, .1, .14, -.1)[i % 4]) for i, (x, y, u) in enumerate(per) if y < 74]
        if e < 23: lifted(a, c.lit, way, *at(e), glow, t, seed)
        else: scar(a, way, t, max(0, 1 - (e - 23) / 30))
        if 24 < e < 90: [wisp(a, x, y, round(min(e - 22, 12)), t, i * 7) for i, (x, y, u) in enumerate(per) if u]
    def front(a, t):
        e = t - t0; z = min(1, (e + 1) / 3) * max(0, 1 - max(0, e - 8) / 9)
        if e >= 0 and z > .1: [climb(a, c.lit, x, y, high * (.8 if not u else .35) * z, t, i + 11, 2.2 if not u else 1.2, (-.2, .1, .16)[i % 3]) for i, (x, y, u) in enumerate(per) if y >= 74]
    c.back.append(back); c.front.append(front)
    def go(me, pose='stamp', stay=26):
        me.p = K[pose]; me.gear.hot = 0; me.flare = .4; yield from me.keep(4); c.shake(9); me.flare = .8; me.gust = (-1.2, 1.2)
        if dark: c.white(2, 3)
        for i, p in enumerate(q): c.turf(p[0], p[1], 4, 3)
        for i, f in enumerate(foes):
            if f.hidden: continue
            f.way = None; to = land[i] if land else (cx + (-1) ** i * (wide_ * .5 + 22), f.y)
            if f.big: f.grip = True; f.stunned = 99; f.flash = 2; f.from_ = f.x, f.y, to
            else: send(f, to, 5.4 - i % 3 * .5, (-1) ** i * 17, 60, 1.8); f.lift = 8; f.z = 2000
        def fn(i):
            for f in foes:
                if f.big and not f.hidden:           # it rides up on the plate, on one knee, and slides off its low side
                    h, k = at(i); x0, y0, to = f.from_; u = max(0, min(1, (i - 9) / 11)); f.x = lerp(x0, to[0], u * u); f.y = lerp(y0, to[1], u); f.lift = max(0, h + k * (f.x - cx)) * (1 - u ** 4); f.lean = -.35 * min(1, i / 5) - .25 * u; f.sq = .88; f.z = 0; f.stunned = 40
            if i == 22: c.shake(6); [c.dust(x, y, 5) for x, y, _ in per]
            me.flare = .8 if i < 14 else max(0, .8 - (i - 14) / 14)
        yield from me.keep(stay, fn=fn)
        for f in foes: f.grip = None if f.big else f.grip
    return go
def thread_burns(F, me, p, q, n=16):                 # he stamps: the fire runs back along the thread, nothing else
    c = me.c; me.gear.hot = 0; me.p = K['stamp']; c.shake(3); me.gust = (.3, .6); F.shine([p, q], 22, .5, n)
    def g(a, k): S = crooked(*p, *q, 14, .5, 5 + k // 2); m = max(2, round(len(S) * min(1, (k + 1) / 4))); o = min(m - 2, max(0, round(len(S) * (k - 6) / 9))); light(a, c.lit, tree(S[o:m], 1.6, 3.0, 3 + k // 2, .5, .2), 'violet', 0, k // 2, max(0, (k - 7) / 8)); hitburst_(a, c, S[m - 1], k) if k < 5 else None
    c.lay(g, n, back=True)
def hitburst_(a, c, p, k): strike(a, c.lit, *p, 12, -90, 220, 5, k, 4 + k // 2, 'violet', 1.4)
def rule():
    random.seed(4); c = Air(seed=43); F = Field(c); F.life = 130; me = Lad(c, 22, 52, 2, Soles(2, c)); crackle(c, me, lambda: True, 7); A = crab(c, 92, 74, None); A.dir = 'left'; Q = [(53, 75), (136, 44), (139, 98)]
    def go():
        keys.say('a kick, it burns a star'); keys.stick(1); keys.tap('light'); yield from me.stand(2); yield from step(F, me, 0, 74, 1, 'front', A, [(30, 60), (44, 62)], 2, hit=(0, 0, 2.4, 12), to=(97, 45)); yield from upright(me, 4, 3); yield from me.settle(4)
        while A.lift > 2: yield
        keys.stick(1, -1); keys.tap('light'); keys.say('a thread ties star to star'); yield from step(F, me, 0, 43, -1, 'side', A, [(70, 34), (100, 18)], 3, hit=(0, 0, 2.5, 12), to=(97, 60)); yield from upright(me, 4, 2); yield from me.settle(4)
        while A.lift > 2: yield
        keys.stick(0); keys.tap('heavy'); keys.say('heavy: the thread burns'); yield from me.play(Key(K['lift'], 5, how='both')); thread_burns(F, me, me.last, (53, 75)); yield; yield; A.hit(0, 0, 0, 40, 0); hitburst(c, A.x, A.y - 5, 22, -90, 5); send(A, (100, 97), 2.6, 14, 60); yield from me.keep(6); yield from me.play(Key(K['land'], 4, how='both')); yield from me.settle(4)
        while A.lift > 2: yield
        keys.stick(0, 1); keys.tap('light'); keys.say('one more star'); yield from step(F, me, 0, 97, -1, 'front', A, [(150, 60), (146, 80)], 4, hit=(0, 0, 2.4, 12), to=(104, 74)); yield from upright(me, 4, 2); yield from me.settle(4)
        while A.lift > 2: yield
        keys.say('back on the first: it goes up'); keys.stick(-1, -1); keys.tap('light'); yield from step(F, me, 38, 74, -1, 'stamp', None, [(110, 108), (70, 100)], 6, star=False); me.dir = 'right'; F.tie(Q[2], Q[0], 6); yield from erupt(F, Q, [A], 3, 34, False, 16, [(174, 78)])(me, 'stamp', 24)
        keys.stick(0); yield from me.settle(8); yield from me.stand(40)
    return c.film(go(), n=146)
def fight():
    random.seed(9); c = Air(seed=43); F = Field(c); me = Lad(c, 24, 70, 3, Soles(3, c)); crackle(c, me, lambda: True, 5, 2); A = crab(c, 88, 76, lambda: (me.x + 20, 76), .5); B = crab(c, 140, 58, lambda: (112, 58), .3); D = crab(c, 22, 108, lambda: (66, 76), 0); G = big(c, 214, 84, lambda: (146, 80), .8)
    Q = [(55, 98), (68, 46), (160, 42), (178, 96)]
    def go():
        keys.say('light: the next step, a kick'); keys.stick(1); keys.tap('light'); yield from step(F, me, 0, 76, 1, 'front', A, [(30, 38), (40, 54), (52, 40)], 2, hold=5, hit=(1.5, .1, 3.8, 18), first=True); yield from upright(me, 4, 4); A.way = lambda: (84, 104); A.speed = .8; D.speed = .9
        keys.stick(1, -1); keys.tap('light'); yield from step(F, me, 0, None, 1, 'side', B, [(70, 50), (78, 66), (86, 40)], 3, hold=5, hit=(1.7, .1, 4.2, 22)); keys.say('a thread ties star to star'); yield from upright(me, 4, 3); B.way = lambda: (132, 42); B.speed = .7; yield from me.settle(4); me.dir = 'left'
        while D.y > 100: yield
        keys.stick(0); keys.tap('heavy'); keys.say('heavy: the thread burns'); yield from me.play(Key(K['lift'], 6, how='both')); p, q = me.last, (48, 77); thread_burns(F, me, p, q); yield; yield; D.way = None; D.hit(-.4, .3, 4.6, 40, -18, size=1.6); D.lift = 3; hitburst(c, D.x, D.y - 6, 24, -90, 5)
        yield from me.keep(6); yield from me.play(Key(K['land'], 4, how='both')); me.dir = 'right'; keys.stick(1); keys.say('the big one gives nothing')
        keys.tap('light'); yield from step(F, me, 0, None, 1, 'side', G, [(110, 34), (106, 52), (116, 44)], 5, hold=4, hit=(.6, 0, 0, 0)); G.stunned = 0; yield from me.play(Key(K['chamber'], 3, how='both')); G.lean = -.35; yield; yield; G.lean = .3; G.x = lerp(G.x, me.x + 23, .5); yield; G.lean = .55; G.x = me.x + 21
        keys.stick(0); keys.say('it hits back: his stars die'); A.way = lambda: (84, 98); D.way = lambda: (96, 46); D.speed = 2.2; B.way = lambda: (132, 43); B.speed = 1.2; G.way = lambda: (150, 95); G.speed = .8
        def rest_(): yield from felled(F, me, -8, 10)
        for i, _ in enumerate(rest_()):
            if i == 9: G.lean = 0
            yield
        keys.say('light held: he runs a round'); keys.press('light', 4); me.flare = .2; R = ((A, 97, 1, 'front', [(80, 84), (60, 78)], (-1, 1), 4), (D, 46, 1, 'side', [(40, 70), (50, 58)], (0, -1), 3), (B, 42, -1, 'heel', [(100, 26), (140, 20)], (1, 0), 1), (G, 95, -1, 'side', [(196, 60), (194, 76)], (0, 1), 0))
        for i, (f, y, s_, kick, pts, st, rest) in enumerate(R):
            f.x, f.y = f.x, y; f.way = None; keys.stick(*st); yield from step(F, me, 0, y, s_, kick, f, pts, 11 + i, 2.4 + .2 * i, (3, 2, 1, 0)[i], hold=(4, 2, 1, 1)[i], hit=(.5 * s_, 0, 2.6, 8), r=34, cham=(2, 2, 1, 1)[i]); f.stunned = 99; keys.stage(i + 1); me.flare = .2 * (i + 2)
            if rest: yield from upright(me, 2, 0) if kick != 'heel' else me.play(Key(K['chamber'], 1))
        Q[:] = [(A.x - 39, 98), (D.x - 39, 47), (B.x + 39, 43), (G.x + 43, 96)]
        keys.stick(-1); keys.say('back on the first: it goes up'); keys.let('light'); yield from step(F, me, Q[0][0] - 15, 98, -1, 'lift', None, [(160, 112), (124, 110), (96, 111)], 17, 3.0, 1, star=False, r=40); me.dir = 'right'; F.tie(Q[3], Q[0], 6)
        yield from erupt(F, Q, [D, B, A, G], 5, 50, True, 19, [(60, 34), (196, 60), (112, 108), (172, 106)])(me, 'stamp', 30)
        yield from me.play(Key(K['land'], 6, how='both')); [gone(f, 1.6, 8) for f in (A, B)]; yield from me.keep(4); gone(D, 1.4, 7); keys.stick(0); keys.say('i ran round them once'); yield from me.settle(8); gone(G, 2.2, 14); yield from me.stand(80)
    return c.film(go(), n=226)
SCENES = {'a_rule': rule, 'a_fight': fight}
