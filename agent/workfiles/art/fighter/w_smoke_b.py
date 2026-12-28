# w_smoke_b.py: Only Smoke. struck while light is held he was smoke: it tears off the horn, he stands behind it. rule(): with and without. fight(): through the
# big one, held for nothing he stands thin and coughs, then the whole field in smoke (sea(): few long masses along one wind), blows in it, and it clears at once
from w_smoke_play import *
from w_smoke_a import leap_
BANKS = ((-4, 3), (21, 4), (46, 5), (71, 6), (95, 7))
def swell(a, lit, y0, t, seed, k=1.0, holes=(), h=31):       # one long mass of it: a slow back, drawn out along the wind, long gaps where the grass is seen
    w = Win(-6, y0 - 34, W + 6, y0 + h + 30); u = w.X - t * (.55 + .06 * seed); Y = w.Y + (w.X - W / 2) * .13; wx, wy = swirl(w, 24, t, seed); u = u + wx * 7; Y = Y + wy * 4.5; n1 = noise(u / 58 + seed * 7, np.full_like(u, t * .008), seed); n2 = noise(u / 25 + seed * 3, np.full_like(u, t * .02 + 5), seed + 2)
    crest = y0 + 15 * (1 - n1) + 5 * (.5 - n2) + (1 - k) * 12; low = y0 + h * (.75 + .55 * noise((u + wx * 6) / 40 + 3, np.full_like(u, t * .01 + 2), seed + 5)) + 9 * noise(u / 13, Y / 6, seed + 6) - 4; d = Y - crest; F = np.minimum(np.minimum(d, 9), (low - d * .1 - Y) * .7) - (1 - k) * 14 * noise(u / 30, Y / 8, seed + 8)
    F = F - 13 * np.clip(.33 - noise(u / 47 + 20, np.full_like(u, seed * 3.3 + t * .006), seed + 9), 0, 1) * 3; age = np.clip((d - 9) / h, 0, 1) * .8
    for x, y, rx, ry in holes: e = np.hypot((w.X + wx * 3 - x) / rx, (w.Y + wy * 3 - y) / ry); F = np.minimum(F, (e - 1) * min(rx, ry) * .6)
    tone(w, F, 12 * np.sqrt(np.clip(d, 0, 17) / 17), age, 2.6, t * .6, seed, dict(ramp='nbyW', gate=.58), np.clip(d / h, 0, 1) * .55 + .05, .6, 3.6, 0, .55); w.stamp(a, lit)
def sea(a, lit, t, k=1.0, holes=(), rows=BANKS): [swell(a, lit, y, t, s, min(1, max(0, k * 2.2 - abs(i - 2) * .0 - (4 - i) * .3)), holes) for i, (y, s) in enumerate(rows) if k * 2.2 - (4 - i) * .3 > .02]
def look_out(a, lit, x, y, S, t, seed, f=1):         # two eyes in it that open, look, shut
    q = (t + seed * 23) % 70 / 70
    if q < .72 and a[min(H - 1, max(0, round(y))), min(W - 1, max(0, round(x)))] in (NUM['n'], NUM['b'], NUM['y'], NUM['W']): w = Win(x - 7 * S, y - 6 * S, x + 7 * S, y + 6 * S); u = min(1, q / .1, (.72 - q) / .1); night(w, x, y, S * (.5 + .5 * u)); eyes(w, x + .3 * S * f + 1.2 * math.sin(t * .1 + seed), y + .2 * S, S, f, shut=1 - u, wide=1.25); w.stamp(a, lit)
def was_smoke(c, me, f, x1, y1=None, n=11, seed=11, thru=False):      # what stood there was smoke: it hangs on the horn and tears off it, runs round the foe, and he comes out of it at x1
    px, x0, y0, f0 = me.man().px, me.x, me.y, me.f; y1 = y0 if y1 is None else y1; me.hidden = True; d = 1 if x1 > x0 else -1; low = -9 if thru else 3
    c.lay(lambda a, k: husk(a, c.lit, px, x0 + 2.2 * d * min(k, 5), y0, f0, .16 + .8 * k / 13, c.t, seed, (20 * d * f0, -7), max(0, .42 - k * .09)), 13, back=not thru)
    if not thru: land(c, lerp(x0, f.x, .62), f.y - (22 if f.big else 10), 15 if f.big else 11, 0 if d > 0 else 180, 100, 6, seed, 'sky', 18, back=True)
    way = [(x0, y0 - 12), (lerp(x0, f.x, .6), y0 + low - 3), (f.x, f.y + low), (lerp(f.x, x1, .5), lerp(f.y, y1, .5) + low - 3), (x1, y1 - 9)]
    def run(a, k): u = min(1, (k + 1) / 7); v = max(0, (k - 5) / 9); q = [w for w in arc_(way)]; Q = q[int(len(q) * v * .9):max(3, int(len(q) * u))]; len(Q) > 2 and math.dist(Q[0], Q[-1]) > 6 and home(a, c.lit, Q[::3] + [Q[-1]], 7, 2.2, c.t, seed, 'sky', 3, .3 + .4 * v)
    c.lay(run, 14)
    yield from me.keep(4); me.x, me.y = x1, y1; me.dir = 'left' if d > 0 else 'right'; me.p = P['wind'].but(sink=0); me.lastx = x1; px1 = me.man().px; c.lay(lambda a, k: husk(a, c.lit, px1, x1, y1, me.f, .8 - .8 * (k + 1) / (n - 4), c.t, seed + 1, (16, 3)), n - 4); yield from me.keep(n - 4); me.hidden = False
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
def strike(c, me, p, fs, n=4, go=5, r=9, **k):
    yield from me.play(Key(P['wind'].but(sink=0), n, -2, how='both')); me.smear = 'f' if p == 'jab' else 'n'; yield from me.play(Key(P[p].but(sink=min(0, P[p].sink)), 2, go))
    for f in fs: blow(c, f, **{**dict(vx=1.5 * me.f, stun=16, stop=2, shake=4), **k}); land(c, f.x + 5 * me.f, f.y - f.lift - (20 if f.big else 13), r, -50 if me.f > 0 else 230, 60, 5, 4, 'sky', 13)
    yield from me.keep(3); me.smear = ''
def rule():
    c = Air(seed=43); me = Lad(c, 76, 84, 2, Rags(2)); ankles(c, me, 2); G = big(c, 134, 84, lambda: (118, 84), .8); H_ = [0]; smokes(c, me, lambda: H_[0])
    def go():
        yield from me.stand(2); keys.say('light held: he waits for it'); keys.press('light', 1); H_[0] = 1; yield from me.play(Key(P['guard'].but(sink=0), 6, how='both')); keys.stage(1); c.scripts.append(rams(c, G, -14)); yield from me.keep(8)
        keys.say('struck: he was only smoke'); c.shake(3); G.stunned = 20; c.scripts.append(iter_(12, lambda i: setattr(G, 'lean', .42 * -1 * (1 - i / 12)))); yield from was_smoke(c, me, G, G.x + 27); H_[0] = 0; keys.let('light'); keys.say('and he stands behind it'); yield from me.keep(4)
        yield from strike(c, me, 'cross', [G], 5, 4, 12, vx=-7, stun=22, stop=3, shake=7); G.lean = -.3; after(c, 8, lambda: setattr(G, 'lean', 0)); yield from me.settle(8); yield from me.stand(8); G.way = lambda: (me.x - 34, 84); G.speed = 1.0
        yield from me.stand(12); keys.say('light not held'); G.way = None; c.scripts.append(rams(c, G, me.x - 15 - G.x, 6)); yield from me.stand(9); G.stunned = 8; keys.say('then it was him'); c.shake(5); land(c, me.x - 6, 72, 7, -60, 70, 4, 3, 'dust', 9); yield from ouch(c, me, 20); G.lean = 0; G.way = lambda: (104, 84); yield from me.play(Key(P['guard'].but(sink=0), 5, how='both')); yield from me.settle(8); yield from me.stand(60)
    return c.film(go(), n=122)
def iter_(n, fn):
    for i in range(n): fn(i + 1); yield
def fight():
    c = Air(seed=43); me = Lad(c, 100, 84, 3, Rags(3)); ankles(c, me, 3); A = crab(c, 134, 85); B = crab(c, 44, 58); C = crab(c, 56, 104); G = big(c, 226, 80); G.speed = 1.6; H_ = [0]; smokes(c, me, lambda: H_[0]); prowl(c, B, lambda: (46, 56), 9, .5); prowl(c, C, lambda: (52, 102), 8, .6, ph=3); c.lamp['he'] = lambda: (me.x, me.y - 12, 40)
    T = dict(k=0.0, on=False, out=0.0); inside = []
    def field_(a, t):
        if not T['on']: return
        up = lambda f: (f.x, f.y - f.lift - (21 if f.big else 11), 15, 13); H2 = [up(f) for f in (B, C, G) if not f.hidden] + [(me.x, me.y - 21, 13, 12)]
        if T['out']: u = T['out']; H2.append((104, 56, 20 + 150 * u, 10 + 84 * u)); sea(a, c.lit, t, 1, H2); corners(a, c.lit, .25 + .75 * u, t, 3); return
        H2 += [(*s.fist_at(), 11 * s.S, 8 * s.S) for s in inside if s.thin < .5]; [swell(a, c.lit, y, t, s, K, H2) for i, (y, s) in enumerate(BANKS) if i < 4 and (K := min(1, T['k'] * 2.2 - (4 - i) * .3)) > .02]; [s.draw(a, t) for s in inside]; [swell(a, c.lit, y, t, s, K, H2) for i, (y, s) in enumerate(BANKS) if i > 3 and (K := min(1, T['k'] * 2.2 - (4 - i) * .3)) > .02]
        if T['k'] > .8: [look_out(a, c.lit, x, y, S, t, sd, f) for x, y, S, sd, f in ((22, 30, 1.6, 1, 1), (186, 98, 1.9, 2, -1), (112, 22, 1.4, 0, 1), (28, 84, 1.3, 4, 1), (192, 38, 1.3, 5, -1))]
    c.front.append(field_)
    def shape(x, y, S, f, seed, look='night'): s = Shade(c, x, y, S, 'guard', f, look, (-8, -6), 1, seed, shadow=False, eye=1.5, legs=False); c.back.remove(s.draw); inside.append(s); return s
    def hung(f, turn, up):                           # struck in it: the smoke holds it up until it goes
        y0 = f.lift
        def g():
            for i in range(9): f.lift = lerp(y0, up, EASE['out']((i + 1) / 9)); f.turn = turn * (i + 1) / 9; yield
            while not T['out'] >= .8: f.lift = up + 1.5 * math.sin(c.t * .13 + turn); yield
            f.grip = None; f.vu = -.2; f.spin = 0
        f.grip = True; f.stunned = 400; f.vx = f.vy = f.vu = 0; c.scripts.append(g())
    def go():
        keys.say('light held, and it bites'); keys.press('light', 1); H_[0] = 1; me.p = P['guard'].but(sink=0); me.calm = False; yield; keys.stage(1); leap_(c, A, me.x + 13, 85, 7, 8); yield from me.keep(7); c.shake(3); A.stunned = 30; yield from was_smoke(c, me, A, A.x + 27); H_[0] = 0; keys.let('light'); keys.say('he was smoke, he is behind it')
        keys.tap('light'); yield from strike(c, me, 'jab', [A], 2, 5, vx=-2.2, stun=22); keys.tap('light'); yield from strike(c, me, 'cross', [A], 3, 13, vx=-2, stun=22); keys.tap('light'); yield from strike(c, me, 'upper', [A], 4, 12, 13, vx=-1.6, up=4.6, stun=60, spin=-22, stop=3, shake=7); ends(c, A, 15); G.way = lambda: (158, 84); G.speed = 2.6; yield from me.play(Key(P['guard'].but(sink=0), 6, how='both')); yield from me.stand(6); me.dir = 'right'; yield from me.stand(5)
        keys.say('heavy: through it, as smoke'); keys.tap('heavy'); yield from me.play(Key(P['wind'].but(sink=0, lean=-.3), 7, -5, how='both')); me.flare = .8; me.gust = (-1, .8); yield from me.play(Key(P['dash'], 4, max(6, G.x - 30 - me.x), how='in' if 'in' in scene.EASE else 'into')); G.way = None; after(c, 4, lambda: (blow(c, G, .6, stun=60, stop=3, shake=8), setattr(G, 'sq', .82)))
        def joints(a, k):                            # it comes out of its joints
            u = k / 34
            for i, (dx, dy, an) in enumerate(((-11, -26, 205), (10, -20, -38), (-9, -8, 168), (9, -5, 8))): w = Win(G.x - 50, G.y - 66, G.x + 50, G.y + 14); F, Z_ = bones(w, lock(G.x + dx * .7, G.y + dy, (3.6, 2.6, 2.4, 3)[i] * min(1, k / 4) * (1 - u * .5), an, (26, 17, 13, 20)[i] * min(1, k / 7), 190 * (1 if i % 2 else -1), c.t, i)); tone(w, F, Z_, np.full(F.shape, u * .7), 1.0, c.t, i, 'sky', 0, .5, 1, max(0, u - .4)); w.stamp(a, c.lit)
        after(c, 5, lambda: c.lay(joints, 34)); yield from was_smoke(c, me, G, G.x + 29, 88, 12, 21, True); me.flare = 0; after(c, 24, lambda: setattr(G, 'sq', 1)); yield from me.play(Key(P['guard'].but(sink=0), 6, how='both')); yield from me.keep(6)
        keys.say('light held, and nobody comes'); keys.press('light', 1); H_[0] = 1; y0 = me.y; x0 = me.x; w = me.go(-104, 2.8, pose=P['guard'].but(sink=0)); G.stunned = 0; prowl(c, G, lambda: (166, 72), 6, .4)
        for _ in w: me.y = lerp(y0, 100, min(1, (x0 - me.x) / 26)); yield
        keys.stage(1); prowl(c, C, lambda: (30, 74), 6, .8); yield from me.keep(3); H_[0] = 0; keys.let('light'); keys.say('held for nothing: thin, open'); me.tint = dict(k='n', w='b', n='b', r='y', u='y', o='y', g='b', p='b', s='W', l='y'); cough = P['crouch'].but(lean=.65, sink=1); thin = lambda a, k: husk(a, c.lit, me.man().px, me.x, me.y, me.f, .35 + .5 * (k % 12) / 12, c.t, 8, (-9, -13)); c.lay(thin, 22, back=True)
        me.dir = 'left'; prowl(c, B, lambda: (me.x - 34, me.y - 4), 3, 2.0)
        for i in range(2): yield from me.play(Key(cough, 5, how='both')); me.gust = (0, .8); yield from me.play(Key(P['guard'].but(sink=0, lean=.3), 5, how='both'))
        leap_(c, B, me.x - 15, me.y, 6); yield from me.keep(6); me.tint = None; B.stunned = 8; land(c, me.x - 4, me.y - 9, 8, 0, 70, 4, 3, 'dust', 10); yield from ouch(c, me, 22); prowl(c, B, lambda: (58, 62), 5, 1.0); prowl(c, C, lambda: (44, 100), 4, .9); prowl(c, G, lambda: (158, 78), 4, .7); yield from me.play(Key(P['guard'].but(sink=0), 6, how='both'))
        keys.say('heavy held: all in smoke'); keys.press('heavy', 3); me.dir = 'right'; c.want = .5; T['on'] = True; me.z = 900; me.flare = .6; hold = P['raise_'].but(near=(-9, -13), far=(10, -14), sink=0); yield from me.play(Key(hold, 8, how='both'))
        def grope(f, x, y): f.way = None; X, Y = f.x, f.y; c.scripts.append(iter_(24, lambda i: (setattr(f, 'x', lerp(X, x, i / 24)), setattr(f, 'y', lerp(Y, y, i / 24)), setattr(f, 'stunned', 9))))
        def grow(i): T['k'] = min(1, T['k'] + 1 / 42); (i % 14 == 13) and (keys.stage(i // 14 + 1), c.shake(2)); i in (12,) and [grope(f, x, y) for f, x, y in ((B, 58, 56), (C, 60, 106), (G, 162, 82))]; me.gust = (.5 * math.sin(i * .4), .4)
        yield from me.keep(42, fn=grow); [setattr(f, 'stunned', 300) for f in (B, C, G)]; keys.say('only eyes and blows are seen'); yield from me.keep(8)
        for f, dx, S, p, tw, sd in ((B, -1, 1.7, 'cross', 150, 3), (C, -1, 1.7, 'upper', 200, 6)):
            r = 17 * S + 6; s = shape(f.x - r + 16, f.y + 8, S, 1, sd); s.x = f.x - r - 4; yield from s.to(7, 'rear', 'both', thin=0); yield from s.to(3, p, 'in', x=f.x - r + (4 if p == 'upper' else 0), fx=-24); blow(c, f, .4, stun=400, stop=2, shake=6); hung(f, tw, 11); X, Y = s.fist_at(); c.lay(lambda a, k, X=X, Y=Y: burst(a, c.lit, X + 8, Y - 2, 15, -30, k / 18, 70, 6, 5, 'sky', c.t), 18); leave(c, f.x - 12, f.y, 1.1, p, 1, sd, 4); yield from me.keep(5); c.scripts.append(s.to(12, None, 'line', thin=1, fx=-34)); yield from me.keep(5)
        s = shape(100, 98, 2.1, 1, 9); G.x0 = G.x; me.flare = 1; yield from s.to(12, 'rear', 'both', S=2.6, thin=0, y=100, x=92); yield from s.to(4, None, 'line', fy=-3); yield from s.to(3, 'over', 'in', x=G.x - 25 * 2.6 + 3, y=G.y + 12, fx=-24); X, Y = s.fist_at(); blow(c, G, .3, stun=400, stop=5, shake=12); G.sq = .72; c.lay(lambda a, k: burst(a, c.lit, X + 25, Y + 2, 24, -22, k / 24, 56, 7, 8, 'sky', c.t), 24); t0 = c.t; c.back.insert(0, lambda a, t: (ground.crater(a, G.x0 + 2, G.y + 3, 21, 5, k=(t - t0 + 1) / 3), ground.scar(a, G.x0 + 2, G.y + 3, 21, 5, 4))); c.turf(X, G.y, 10, 3.2); yield from me.keep(10); c.scripts.append(s.to(12, None, 'line', thin=1, fx=-40)); yield from me.keep(7)
        keys.let('heavy'); keys.say('then it clears at once'); c.want = 0; me.gust = (0, 1.4); flutter(c, me, 24, 1, .9); c.scripts.append(me.play(Key(P['wide'].but(sink=0, near=(-9, -7), far=(10, -7)), 3, how='out')))
        for i in range(10): T['out'] = (i + 1) / 10; yield
        c.lay(lambda a, k: corners(a, c.lit, 1 + .5 * k / 16, c.t, 3), 16); T['on'] = False; me.z = 1500; G.turn = 24; c.shake(3); yield from me.keep(14); me.flare = 0; yield from me.settle(9); yield from me.stand(80)
    return c.film(go(), n=380)
if __name__ == '__main__':
    g0 = nums(Air(43).sc.ground); C = []; b = np.tile(BAYER, (28, 52))[:H, :W]; g1 = np.where(b < .55, DIM[g0], g0)
    for i in range(8): a = g1.copy(); t = 40 + i * 6; hs = ((60, 66, 15, 14), (150, 54, 17, 16)); sea(a, None, t, 1 if i > 1 else (.4, .7)[i], hs); [look_out(a, None, x, y, S, t, sd, f) for x, y, S, sd, f in ((24, 32, 1.5, 1, 1), (176, 92, 1.8, 2, -1), (110, 20, 1.3, 0, 1))]; C.append(a)
    o = Image.new('RGB', (4 * 210, 2 * 114)); [o.paste(Image.fromarray(PAL[a]), (i % 4 * 210, i // 4 * 114)) for i, a in enumerate(C)]; o.resize((1260, 342), 0).save(f'{OUT}/smoke/roll.png')
