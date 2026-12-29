# w_smoke_b.py: Only Smoke. struck while light is held he was smoke: it tears off the horn, he stands behind it. rule(): with and without. fight(): through the
# big one, held for nothing he stands thin and coughs, then the whole field in smoke (sea(): few long masses along one wind), blows in it, and it clears at once
from w_smoke_play import *
from w_smoke_a import leap_
G_ = G
EDGE = np.maximum(np.abs(XX - W / 2) / (W / 2), np.abs(YY - H / 2) / (H / 2) * .95); B16 = np.tile(BAYER, (H // 4 + 1, W // 4 + 1))[:H, :W]
def lumps_(n, size, seed):                           # billows of it: one great ball and seven small ones round its head, each: x, y, r, balls, number
    g = random.Random(seed); return [(g.uniform(0, W + 80), (i + .5) / n * (H + 26) - 2 + g.uniform(-7, 7), R, [(180 + j * 30 + g.uniform(-13, 13), g.uniform(.36, .68)) for j in range(7)], i + seed) for i in range(n) for R in (g.uniform(*size),)]
LUMPS = lumps_(8, (17, 25), 4) + lumps_(11, (6, 11), 8)
def billow(a, lit, x, y, R, S, i, t, wx, wy, low=0):      # one of them: it rolls, lit from the upper left, its foot is lost in the rest
    F = np.full((H, W), -9.0); Z_ = np.zeros((H, W)); s = 1 if i % 2 else -1
    for u, v, r in [(0, 0, R)] + [(math.cos(A) * R * 1.12, math.sin(A) * R * .5 + q * R * .1, q * R * (1 + .07 * math.sin(t * .09 + i + j * 2))) for j, (A, q) in enumerate((math.radians(A + s * (t * .5 % 30)), q) for A, q in S)]:
        x0, x1, y0, y1 = max(0, int(x + u - r) - 3), min(W, int(x + u + r) + 4), max(0, int(y + v - r) - 3), min(H, int(y + v + r) + 4)
        if x0 >= x1 or y0 >= y1: continue
        d2 = r * r - (wx[y0:y1, x0:x1] - x - u) ** 2 - ((wy[y0:y1, x0:x1] - y - v) * 1.15) ** 2; z = np.where(d2 > 0, np.sqrt(np.maximum(d2, 0)) - (R * .25 if r == R else 0), -9); F[y0:y1, x0:x1] = np.maximum(F[y0:y1, x0:x1], z); Z_[y0:y1, x0:x1] = np.maximum(Z_[y0:y1, x0:x1], z)
    Z_ = blur(Z_, 3); gy, gx = np.gradient(Z_); foot = (wy - y) / (R * .5) - .9 * (noise(XX / 9 + i, YY / 5, i) - .3); m = (F > 0) & (foot < .6) & ~((foot > .15) & ((XX + YY) % 2 < 1)); l = (gx * .55 + gy * .95 + .25) / np.sqrt(gx * gx + gy * gy + 1) - .6 * np.clip(EDGE - .5, 0, 1) - np.clip(foot + .2, 0, 1) * .5 - low
    a[m] = np.array([Z[c] for c in 'nbyW'])[((l > -.3) * 1 + (l > .3) * 1 + (l > .97) * 1)[m]]
    if lit is not None: lit[m] = True
def sea(a, lit, t, k=1.0, figs=(), out=0.0, mid=(104, 58)):       # the whole field in smoke: dark at the edges, slow billows in two sizes, thin where grass is seen. k 0 to 1: it comes in from all sides; out 0 to 1: torn away from
    w = Win(0, 0, W, H); e, g = swirl(w, 30, t, 3); X, Y = XX + e * 3.5 - t * .25, YY + g * 3.5; far = np.hypot(XX - mid[0], (YY - mid[1]) * 1.5) / 128      # the middle. figs: (y, draw) of who stands in it, each between the billows
    d = .65 * noise(X / 40 + 31, Y / 24, 15) + .35 * noise(X / 14 + 3, Y / 9, 16) + .4 * EDGE - 1.15 * (1 - k) + .5 * (1 - k) * EDGE; d = np.where(far < out * 1.25 + .25 * (noise(X / 9, Y / 7, 5) - .5) * (out > 0), 0, d); f = .62 * noise(X / 44 + 3, Y / 26 + t * .006, 5) + .26 * noise(X / 19 + 9, Y / 12, 6) + .12 * noise(X / 8, Y / 6, 7) - .5 * np.clip(EDGE - .42, 0, 1)
    m = (d > .33) | ((d > .25) & (B16 > .5)); a[m] = np.where(f > .27, Z['b'], Z['n'])[m]
    if lit is not None: lit[m] = True
    e, g = swirl(w, 11, t, 3); wx, wy = XX + blur(e, 3) * .3, YY + blur(g, 3) * .3; q = []
    for x, y, R, S, i in LUMPS:
        x = (x - t * (.16 + 2.6 / R)) % (W + 80) - 40; side = max(abs(x - W / 2) / (W / 2), abs(y - H / 2) / (H / 2)); come = min(1, max(0, (k - .75 * (1 - min(1, side))) / .25)); dx, dy = x - mid[0], (y - mid[1]) * 1.5; n = math.hypot(dx, dy) or 1; x += dx / n * out * 110; y += dy / n * out * 70; r = R * EASE_(come) * (1 - .45 * out)
        if r > 3: q.append((y + r * .3, lambda x=x, y=y, r=r, S=S, i=i: billow(a, lit, x, y, r, S, i, t, wx, wy, .3 if i % 5 == 0 else 0)))
    [fn() for _, fn in sorted(q + [(y + 11, fn) for y, fn in figs], key=lambda v: v[0])]
def EASE_(u): return u * u * (3 - 2 * u)
def shade_in(a, lit, px, x, y, line, f=1, cap=None, white=False):      # who stands in the smoke: a black shape from line px over the ground up; cap: what lies over it (px over his feet) keeps its colours
    for (u, v), c in px.items():
        X_, Y_ = round(x + u * f), round(y + v)
        if v < -line - 1.5 * math.sin(u * .9 + x) and 0 <= X_ < W and 0 <= Y_ < H: a[Y_, X_] = Z[scene.PALE.get(c, 'W') if white else c if cap is not None and v < -cap and c in 'ruoWs' else 'k']; lit[Y_, X_] = True
def look_out(a, lit, x, y, S, t, seed, f=1, open_=None):      # two eyes in it that open, look, shut: two slits, the smoke a little darker about them, no hole
    q = (t + seed * 23) % 70 / 70; u = max(0, min(1, q / .1, (.72 - q) / .1)) if open_ is None else open_
    if u > .1:
        w = Win(x - 9 * S, y - 7 * S, x + 9 * S, y + 7 * S); wx, wy = swirl(w, 7 * S, t, seed); d = np.hypot((w.X - x + wx * 1.2 * S) / (6.4 * S), (w.Y - y + wy * S) / (3.6 * S)); w.put((d < u) | ((d < 1.35 * u) & w.check), 'n'); v = Win(x - 9 * S, y - 7 * S, x + 9 * S, y + 7 * S); eyes(v, x + 1.2 * math.sin(t * .1 + seed), y, S * 1.1, f, shut=1 - u, wide=1.1); m = v.p > 0; w.p[spread(m)] = Z['k']; w.p[m] = v.p[m]; w.stamp(a, lit)
def was_smoke(c, me, f, x1, y1=None, n=11, seed=11, thru=False):      # what stood there was smoke: his cap and cloth are seen a while, the rest tears off from where it was struck, runs round the foe, and he comes out of it at x1
    px, x0, y0, f0 = me.man().px, me.x, me.y, me.f; y1 = y0 if y1 is None else y1; me.hidden = True; d = 1 if x1 > x0 else -1; low = -9 if thru else 3
    c.lay(lambda a, k: husk(a, c.lit, px, x0 + 1.6 * d * min(k, 5), y0, f0, .08 + .86 * (k / 13) ** 1.3, c.t, seed, (22 * d * f0, -6), max(0, .5 - max(0, k - 3) * .06), d), 13, back=not thru)
    if not thru: land(c, x0 + 6 * d, y0 - 13, 7, 180 if d > 0 else 0, 80, 5, seed, 'sky', 12, back=True)
    way = [(x0, y0 - 12), (lerp(x0, f.x, .6), y0 + low - 3), (f.x, f.y + low), (lerp(f.x, x1, .5), lerp(f.y, y1, .5) + low - 3), (x1, y1 - 9)]
    def run(a, k): u = min(1, (k + 1) / 7); v = max(0, (k - 5) / 9); q = [w for w in arc_(way)]; Q = q[int(len(q) * v * .9):max(3, int(len(q) * u))]; len(Q) > 2 and math.dist(Q[0], Q[-1]) > 6 and home(a, c.lit, Q[::3] + [Q[-1]], 6, 2.2, c.t, seed, 'sky', 3, .3 + .4 * v)
    c.lay(run, 14)
    yield from me.keep(4); me.x, me.y = x1, y1; me.dir = 'left' if d > 0 else 'right'; me.p = P['wind'].but(sink=0); me.lastx = x1; px1 = me.man().px; c.lay(lambda a, k: husk(a, c.lit, px1, x1, y1, me.f, .75 - .75 * (k + 1) / (n - 4), c.t, seed + 1, (16, 3), min(.5, .1 * k), d), n - 4); yield from me.keep(n - 4); me.hidden = False
def arc_(q): return [(lerp(a[0], b[0], j / 8), lerp(a[1], b[1], j / 8)) for a, b in zip(q, q[1:]) for j in range(8)] + [q[-1]]
def rams(c, f, dx, wind=5, n=3):                     # the big one draws its horn back and rams dx
    f.way = None; s = 1 if dx > 0 else -1
    for i in range(wind): f.lean = -.22 * s * (i + 1) / wind; yield
    x0 = f.x
    for i in range(n): u = ((i + 1) / n) ** 1.5; f.lean = lerp(-.22, .42, u) * s; f.x = x0 + dx * u; yield
def smokes(c, me, on):                               # light held: his edges are already smoke
    def g(a, t):
        if on() and not me.hidden: husk(a, c.lit, me.man().px, me.x, me.y - me.lift, me.f, .3, t, 5, (-11, -6))
    c.back.append(g)
def rule():
    c = Air(seed=43); me = Lad(c, 76, 84, 2, Rags(2)); ankles(c, me, 2); G = big(c, 126, 84, lambda: (118, 84), .8); H_ = [0]; smokes(c, me, lambda: H_[0])
    def go():
        keys.say('light held: he waits for it'); keys.press('light', 1); H_[0] = 1; yield from me.play(Key(P['guard'].but(sink=0), 5, how='both')); keys.stage(1); G.way = None; c.scripts.append(rams(c, G, me.x + 24 - G.x)); yield from me.keep(8)
        keys.say('struck: he was only smoke'); c.shake(3); G.stunned = 20; c.scripts.append(iter_(12, lambda i: setattr(G, 'lean', .42 * -1 * (1 - i / 12)))); yield from was_smoke(c, me, G, G.x + 29); H_[0] = 0; keys.let('light'); keys.say('and he stands behind it'); yield from me.keep(6)
        keys.tap('light'); yield from punch(c, me, [G], 'cross', 5, 7, 12, vx=-6, stun=22, stop=3, shake=7); G.lean = -.3; after(c, 8, lambda: setattr(G, 'lean', 0)); yield from me.settle(7); G.way = lambda: (me.x - 40, 84); G.speed = 1.2; yield from me.stand(9)
        keys.say('light not held'); G.way = None; G.dir = 'right'; c.scripts.append(rams(c, G, me.x - 22 - G.x, 6)); yield from me.stand(9); G.stunned = 8; keys.say('then it was him'); c.shake(5); land(c, me.x - 5, 74, 7, -60, 70, 4, 3, 'dust', 9); yield from ouch(c, me, 20); G.lean = 0; G.way = lambda: (104, 84); G.speed = .5; yield from me.play(Key(P['guard'].but(sink=0), 5, how='both')); yield from me.settle(7); yield from me.stand(60)
    return c.film(go(), n=112)
def iter_(n, fn):
    for i in range(n): fn(i + 1); yield
def fight():
    c = Air(seed=43); me = Lad(c, 100, 84, 3, Rags(3)); ankles(c, me, 3); A = crab(c, 134, 85); B = crab(c, 44, 58); C = crab(c, 56, 104); G = big(c, 226, 80); G.speed = 1.6; H_ = [0]; smokes(c, me, lambda: H_[0]); prowl(c, B, lambda: (52, 60), 9, .5); prowl(c, C, lambda: (52, 102), 8, .6, ph=3); c.lamp['he'] = lambda: (me.x, me.y - 12, 40)
    T = dict(k=0.0, on=False, out=0.0, eyes=[], he=1.0, lost=set()); inside = []; SINK = {}; a_ = [None]
    def field_(a, t):
        if not T['on']: return
        q = []; a_[0] = a; b_ = T['bang'](t) if T.get('bang') else None; q += [b_] if b_ else []
        def body(o, px, x, y, line, f, cap=None, white=False): q.append((y + (8 if o is not G or o in SINK else 0), lambda: shade_in(a, c.lit, px, x, y, line, f, cap, white) if T['out'] < .4 and c.lit[min(H - 1, max(0, round(y - 7))), min(W - 1, max(0, round(x)))] else None))
        for o in (B, C, G):
            u = SINK.get(o, 0)
            if u < 1: body(o, o.cell().px, o.x, o.y - o.lift + 30 * u * u, (9 if o.big else 5) + 30 * u * u, 1, white=o.flash > 1)      # its feet are lost in it; struck it goes down
        if T['he'] < 1 and T['k'] > .6: u = T['he']; body(me, me.man().px, me.x, me.y + 24 * u, 8 + 24 * u, me.f, 15)
        q += [(s.y - 3, lambda s=s: s.draw(a, t)) for s in inside]; sea(a, c.lit, t, T['k'], q, T['out'])
        if T['out']: corners(a, c.lit, .25 + .75 * T['out'], t, 3) if T['out'] > .45 else None; return
        if T.get('jolt', 0) > .5: a[:] = np.roll(a, round(T['jolt'] * (-1) ** t * .6), 0); T['jolt'] *= .7      # the smoke shakes, not the picture: no grass at its edge
        for e in T['eyes']: e[5] = min(1, max(0, e[5] + (.2 if e[6] else -.25))); look_out(a, c.lit, *e[:3], t, e[3], e[4], e[5])
    c.front.append(field_)
    def eye(x, y, S, sd, f=1): e = [x, y, S, sd, f, 0.0, True]; T['eyes'].append(e); return e
    def shape(x, y, S, f, seed, look='night'): s = Shade(c, x, y, S, 'guard', f, look, (-8, -6), 1, seed, shadow=False, eye=1.3, legs=False); c.back.remove(s.draw); inside.append(s); return s
    def under(o, turn): SINK[o] = 0; o.stunned = 400; c.scripts.append(iter_(17, lambda i: (SINK.__setitem__(o, max(0, i - 3) / 14), setattr(o, 'turn', turn * i / 17))))      # who is struck goes down in it
    def he(v, n): v0 = T['he']; return iter_(n, lambda i: T.__setitem__('he', lerp(v0, v, EASE['both'](i / n))))
    def spray(o, r, f=1): t0 = c.t; X, Y, y = o.x + 3 * f, o.y - (17 if o.big else 8), o.y; T['bang'] = lambda t: (y + 7, lambda: burst(a_[0], c.lit, X, Y, r, -90 + 30 * f, (t - t0) / 20, 125, 9, 5, 'sky', t)) if t - t0 < 20 else None      # behind who is struck: he is black before it
    def deed(o, side, S, pose, p, turn, sd, r, x, y, e):      # one blow in it: eyes open beside the foe, his cap comes up there, the smoke behind him strikes with him
        me.x, me.y, me.dir = o.x - side * 25, o.y + 2, 'right' if side > 0 else 'left'; me.p = P['guard'].but(sink=0); g = G_[pose]['near'][1][0]; s = shape(o.x - side * (g * S + 16), y, S, side, sd); e[6] = False; c.scripts.append(he(0, 6)); yield from s.to(8, 'rear', 'both', thin=0); me.p = P['wind'].but(sink=0); yield from s.to(3, None, 'line', fy=-3)
        o_ = me.play(Key(P[p].but(sink=min(0, P[p].sink)), 3, max(0, gap(me, o, p) if p != 'raise_' else 0)))
        for _ in s.to(3, pose, 'in', x=o.x - side * (g * S - 4) + x, fx=-24): next(o_, None); yield
        blow(c, o, 0, stun=400, stop=2); T['jolt'] = 3; X, Y = s.fist_at(); spray(o, r, side); under(o, turn); return s
    def go():
        keys.say('light held, and it bites'); keys.press('light', 1); H_[0] = 1; me.p = P['guard'].but(sink=0); me.calm = False; yield; keys.stage(1); leap_(c, A, me.x + 13, 85, 7, 8); yield from me.keep(7); c.shake(3); A.stunned = 30; yield from was_smoke(c, me, A, A.x + 27); H_[0] = 0; keys.let('light'); keys.say('he was smoke, he is behind it')
        keys.tap('light'); yield from punch(c, me, [A], 'jab', 2, 5, vx=-2.2, stun=22); keys.tap('light'); yield from punch(c, me, [A], 'cross', 3, 6, vx=-2, stun=22); keys.tap('light'); yield from punch(c, me, [A], 'upper', 4, 8, 9, vx=-1.6, up=4.6, stun=60, spin=-22, stop=3, shake=7); ends(c, A, 15); G.way = lambda: (158, 84); G.speed = 2.6; yield from me.play(Key(P['guard'].but(sink=0), 6, how='both')); yield from me.stand(3); me.dir = 'right'; yield from me.stand(3)
        keys.say('heavy: through it, as smoke'); keys.tap('heavy'); yield from me.play(Key(P['wind'].but(sink=0, lean=-.3), 7, -5, how='both')); me.flare = .8; me.gust = (-1, .8); yield from me.play(Key(P['dash'], 4, max(6, G.x - 30 - me.x), how='in' if 'in' in scene.EASE else 'into')); G.way = None; after(c, 4, lambda: (blow(c, G, .6, stun=60, stop=3, shake=8), setattr(G, 'sq', .82)))
        def joints(a, k):                            # it comes out of its joints: thin jets that run up, curl over and tear off
            u = k / 30
            for i, (dx, dy, an) in enumerate(((-8, -25, 215), (8, -21, -30), (-6, -9, 176), (6, -6, 6))): w = Win(G.x - 50, G.y - 66, G.x + 50, G.y + 14); l = (24, 19, 13, 20)[i] * EASE['out'](min(1, k / 12)) + 9 * u; F, Z_ = bones(w, lock(G.x + dx + math.cos(math.radians(an)) * 12 * max(0, u - .3), G.y + dy - 10 * max(0, u - .3), (3.0, 2.2, 1.9, 2.4)[i] * min(1, (k + 1) / 3) * (1 - u * .4), an - 26 * u * (1 if i % 2 else -1), l, (90 + 260 * u) * (-1 if i % 2 else 1), c.t, i)); F, Z_, age = drift(w, F, Z_, (math.cos(math.radians(an)) * 8 * u, -14 * u), c.t, i, 5, 1.0 + u, 7); tone(w, F, Z_, np.maximum(age, u * .6), .9, c.t, i, 'sky', 0, .5, 1, max(0, u - .25) * 1.2); w.stamp(a, c.lit)
        prowl(c, B, lambda: (98, 86), 4, 1.3); after(c, 5, lambda: c.lay(joints, 30)); yield from was_smoke(c, me, G, G.x + 29, 88, 12, 21, True); me.flare = 0; after(c, 24, lambda: setattr(G, 'sq', 1)); yield from me.play(Key(P['guard'].but(sink=0), 4, how='both')); yield from me.keep(4)
        keys.say('light held, and nobody comes'); keys.press('light', 1); H_[0] = 1; y0 = me.y; x0 = me.x; w = me.go(-54, 2.8, pose=P['guard'].but(sink=0)); prowl(c, G, lambda: (166, 72), 6, .5)
        for _ in w: me.y = lerp(y0, 98, min(1, (x0 - me.x) / 26)); yield
        keys.stage(1); yield from me.keep(3); H_[0] = 0; keys.let('light'); keys.say('held for nothing: thin, open'); me.tint = dict(k='n'); thin = lambda a, k: husk(a, c.lit, me.man().px, me.x, me.y, me.f, .3 + .5 * (k % 14) / 14, c.t, 8, (-13, -13)); c.lay(thin, 21, back=True)
        me.dir = 'left'; prowl(c, B, lambda: (me.x - 30, me.y - 1), 2, 2.4); bent = P['guard'].but(sink=-1, lean=.75, near=(5, -5), far=(7, -6), feet=((-5, 0), (3, 0)))      # he bends over his long legs, hands on his knees, and coughs once: his shoulders jump, smoke goes off his back
        yield from me.play(Key(bent, 6, how='both')); me.gust = (.4, 1.2); land(c, me.x + 7, me.y - 17, 5, -50, 60, 4, 9, 'sky', 14, back=True); yield from me.play(Key(bent.but(lean=1.0, sink=0), 2), Key(bent, 4, how='both'))
        leap_(c, B, me.x - 14, me.y, 6); yield from me.keep(6); me.tint = None; B.stunned = 8; land(c, me.x - 4, me.y - 9, 6, 0, 70, 4, 3, 'dust', 10); yield from ouch(c, me, 10); prowl(c, B, lambda: (58, 60), 5, 1.4); prowl(c, C, lambda: (56, 100), 4, .9); prowl(c, G, lambda: (160, 80), 4, .7)
        keys.say('heavy held: all in smoke'); keys.press('heavy', 3); me.dir = 'right'; c.want = .5; T['on'] = True; me.flare = .6; hold = P['raise_'].but(near=(-9, -13), far=(10, -14), sink=0); yield from me.play(Key(hold, 8, how='both'))
        def grope(f, x, y): f.way = None; X, Y = f.x, f.y; c.scripts.append(iter_(20, lambda i: (setattr(f, 'x', lerp(X, x, i / 20)), setattr(f, 'y', lerp(Y, y, i / 20)), setattr(f, 'stunned', 60))))
        def grow(i):
            T['k'] = min(1, T['k'] + 1 / 36); me.gust = (.5 * math.sin(i * .4), .4)
            if i % 12 == 11: keys.stage(i // 12 + 1); c.shake(2)
            if i == 3: [grope(f, x, y) for f, x, y in ((B, 74, 58), (C, 98, 103), (G, 158, 80))]
            if i == 22: T['he'] = 0; me.z = 500
            if i == 26: c.scripts.append(he(1, 9))
        yield from me.keep(36, fn=grow); [setattr(f, 'stunned', 400) for f in (B, C, G)]; keys.say('only eyes and blows are seen'); E = [eye(42, 40, 1.9, 1), eye(182, 34, 1.5, 2, -1)]; yield from me.keep(5); eye(28, 96, 1.4, 5)
        s = yield from deed(B, 1, 1.8, 'cross', 'cross', 70, 3, 13, 0, B.y + 9, E[0]); yield from me.keep(6); c.scripts.append(s.to(10, None, 'line', thin=1, fx=-34)); c.scripts.append(he(1, 7)); E.append(eye(134, 98, 1.9, 7, -1)); yield from me.keep(9)
        s = yield from deed(C, -1, 1.9, 'slam', 'palms', -60, 6, 15, 0, C.y + 6, E[2]); yield from me.keep(6); c.scripts.append(s.to(10, None, 'line', thin=1, fx=-34)); c.scripts.append(he(1, 7)); yield from me.keep(7)
        for e in T['eyes']: e[6] = False
        me.x, me.y, me.dir = G.x - 32, G.y + 9, 'right'; me.p = P['guard'].but(sink=0); me.flare = 1; s = shape(96, 98, 2.0, 1, 9); gx, gy = G.x, G.y; yield from s.to(9, 'rear', 'both', S=2.6, thin=0, y=100, x=88); c.scripts.append(he(0, 6)); yield from s.to(6, None, 'line', fy=-3); me.p = P['stamp'].but(near=(-4, -19), far=(6, -12)); yield from s.to(3, None, 'line'); o = me.play(Key(P['cross'].but(lean=.6), 3, gap(me, G, 'cross')))
        for _ in s.to(3, 'over', 'in', x=gx - 25 * 2.6 - 1, y=gy + 7, fx=-24): next(o, None); yield
        X, Y = s.fist_at(); blow(c, G, 0, stun=400, stop=5); T['jolt'] = 7; G.sq = .8; spray(G, 25); t0 = c.t; c.back.insert(0, lambda a, t: (ground.crater(a, gx + 2, gy + 3, 21, 5, k=(t - t0 + 1) / 3), ground.scar(a, gx + 2, gy + 3, 21, 5, 4))); under(G, 20); yield from me.keep(14)
        keys.let('heavy'); keys.say('then it clears at once'); c.want = 0; me.gust = (0, 1.4); flutter(c, me, 24, 1, .9); c.scripts.append(me.play(Key(P['wide'].but(sink=0, near=(-9, -7), far=(10, -7)), 3, how='out'))); c.scripts.append(s.to(7, None, 'in', thin=1, fx=-70, fy=-26, x=s.x - 26))
        for f, tn in ((B, 170), (C, 200)): f.turn = tn; f.lift = 1; f.grip = True
        G.turn, G.sq = 24, .86; me.z = 1500
        for i in range(10): T['out'] = (i + 1) / 10; yield
        c.lay(lambda a, k: corners(a, c.lit, 1 + .5 * k / 16, c.t, 3), 16); T['on'] = False
        c.shake(2); yield from me.keep(8); me.flare = 0; yield from me.settle(9); yield from me.stand(80)
    return c.film(go(), n=350)
if __name__ == '__main__':                           # the smoke alone, as it comes, stands and goes, two foes and he in it -> roll.png
    g0 = nums(Air(43).sc.ground); C = []; g1 = np.where(B16 < .55, DIM[g0], g0); c = Air(seed=43); q = crab(c, 60, 58); G = big(c, 150, 74); px = Man(3, P['cross'].but(sink=0)).px
    for t, k, o_ in ((10, .3, 0), (24, .65, 0), (42, 1, 0), (60, 1, 0), (78, 1, 0), (96, 1, 0), (98, 1, .3), (100, 1, .7)):
        a = g1.copy(); L = np.zeros((H, W), bool); figs = [(58, lambda: shade_in(a, L, q.cell().px, 60, 58, 5)), (74, lambda: shade_in(a, L, G.cell().px, 150, 74, 9)), (90, lambda: shade_in(a, L, px, 104, 90, 9, 1, 16))]
        sea(a, L, t, k, figs, o_); [look_out(a, L, x, y, S, 40, sd, f) for x, y, S, sd, f in ((26, 30, 1.6, 1, 1), (184, 96, 1.9, 2, -1))] if k == 1 and not o_ else None; C.append(a)
    o = Image.new('RGB', (4 * 210, 2 * 114)); [o.paste(Image.fromarray(PAL[a]), (i % 4 * 210, i // 4 * 114)) for i, a in enumerate(C)]; z = Image.new('RGB', (840, 684)); z.paste(o, (0, 0)); z.paste(o.crop((420, 0, 840, 228)).resize((840, 456), 0), (0, 228)); z.save(f'{OUT}/smoke/roll.png')
