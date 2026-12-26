# fall_play.py: he falls into the splash. his body, the tail and the turning fall are slash_play.drop's rows; from the frame he touches the ground on everything is new
from fall_kit import *
from fall_break import Break
from fall_crown import Crown
from fall_swell import Swell
from tail import both
from slash_play import cast, foe, off, cutat, live, go_, AIRC, RESTW, die, across, back_over, ringed, heat, send, whole, wheel
import dusk
KINDS = {'break': Break, 'crown': Crown, 'swell': Swell}
SIZE = lambda heat: float(np.interp(heat, (.6, 1.1, 1.8, 2.6), (.55, .75, 1, 1.2)))      # how bright the edges burn is how big it gets: ember, orange, gold, white
def struck(c, B, kind, n=9, far_=None):             # who stands where the splash has got to is thrown by it, the way it goes, and falls apart where he comes down; the swell carries them first
    met = {}; t0 = c.t; way = B.me.f if getattr(B, 'me', None) else 1
    def d(sc, t):
        k = t - t0; far = B.reach(k)
        for f in live(c):
            if f in met:
                if f.hp <= 0 and k - met[f] > (9 if f.big else 5) and f.lift <= 0: die(f, 1 if f.vx > 0 else -1)
                continue
            if k > (30 if kind == 'swell' else 14): continue      # it is over: who comes later walks through
            q = math.hypot(f.x - B.X, (f.y - B.Y) / D); w = 1 if f.x > B.X else -1
            if kind == 'swell': far = B.reach(k) - 8; f.lift = max(f.lift if f.stunned > 0 else 0, B.lift(f.x, f.y, t)); f.vu = 0      # it rides up on the turf, then the back throws it
            if far < 1 or q > far or (kind == 'swell' and B.L == 1 and w != way and q > 22): continue
            met[f] = k; f.hp -= n; f.hit(1.9 * w, .5 if f.y > B.Y + 6 else -.4, 0 if f.big else 4.4, 30, size=1.4)
    c.each.append(d)
def small(kind, c, T, me, X, L, n):                 # tapped: the same splash small, where the ends of the tail go in
    B = KINDS[kind](c, c.turf, X, 86, 2 if kind == 'crown' else 1, (.52, .62, .72)[L - 1] if kind == 'crown' else .72, me); struck(c, B, kind, n)
def leapt(c, me, T, L, kind, n=3): yield from leap_splash(c, me, T, L, lambda X: small(kind, c, T, me, X, L, n))
def leap_splash(c, me, T, L, blow):                 # slash_play.leap_, his rows as they are; the cleft and the fan are gone, the splash is there
    import slash_play as sp; a, b = sp.cleft, sp.fan; X = [0]; sp.cleft = lambda c_, x, y, l: X.__setitem__(0, x); sp.fan = lambda *q, **w: 0
    try: yield from sp.leap_(c, me, T, L, lambda: (setattr(c, 'stop', 0), blow(round(X[0]))))
    finally: sp.cleft, sp.fan = a, b
def heavy(kind, L):
    """light, light: the edges are gold. tapped: the leap, a small splash. held: up on his wings, down turning, the great one"""
    c, me, T = staged(L, 50); A, B, G, P = foe(c, 104, 73), foe(c, 112, 98), foe(c, 120, 86, True), foe(c, 188, 72); A.hp = B.hp = 4; G.hp = 7; N = [off(foe(c, 300, y, i == 3)) for i, y in enumerate((77, 98, 75, 88, 99))]; [setattr(f, 'hp', 2) for f in N]
    def hit(n, vx): return lambda: [cutat(c, f, 20 if vx < .7 else -40, n, vx) for f in ringed(c, me.x, me.y, 56)]
    def g():
        yield from enter(c, A, B, G, P, n=13); off(P); T.heat = .6
        for f, y in ((A, 76), (B, 96), (G, 88)): f.way = (60 if f is not G else 108, y); f.speed = .35
        strip.tap('light'); strip.say('his cuts light the edges of the tail'); yield from both(across(c, me, T, L, hit(1, .6)), heat(T, 1.1, 14))
        strip.tap('light'); yield from both(back_over(c, me, T, L, hit(1, .8)), heat(T, 1.8, 10))
        strip.tap('heavy'); strip.say('a leap, tail first: ' + dict(crown='earth and fire splash up', swell='the grass rolls away', **{'break': 'the ground breaks'})[kind]); go_(c, heat(T, 1.8, 2)); yield from leapt(c, me, T, L, kind)
        for f, x, wx, v in zip(N, (-14, -20, 214, 214, 224), (70, 60, 90, 90, 90), (1.15, 1.1, 1.95, 1.75, 1.75)): send(f, x, wx, f.y, v)
        strip.press('heavy', 2); strip.say('held: his wings keep him up there')
        yield from fallen(c, me, T, L, kind, SIZE(1.8), 4, pre=lambda: (strip.let('heavy'), strip.say('let go: he comes down turning')), after=lambda B: (strip.say(dict(crown='gold edges: a great splash', swell='gold edges: it rolls high and far', **{'break': 'gold edges: it breaks far and wide'})[kind]), go_(c, heat(T, .6, 16))))
        strip.stick(-1); yield from me.go(50 - me.x, 0, run=True, speed=1.7); strip.stick(); yield from me.turn('right', 1); T.heat = None; yield from me.stand(15 if L == 3 or kind == 'swell' else 12)
    return closing(c, g(), 230, 4)
def fallen(c, me, T, L, kind, size=1., hover=3, fwd=26, short=0, pre=lambda: 0, after=lambda B: 0):
    """leap, some beats in the air, the fall, the splash under him"""
    H = 28; S = 14 + hover * 6; d = c.dusk; out = []
    def leap(): [puffs(c, me.x + w * 8, 86, 10, w, L, 20) for w in (-1, 1)]; T.flare = .8
    def wings(): [puffs(c, me.x + w * 12, 88, 6, w, L, 14) for w in (-1, 1)]
    B2 = [(0, {}), (8, dict(x=-2, hip=(-3, 6), chest=(-3, 4), head=(-4, 5), wing=-.4), 'both'), (10, dict(x=0, hip=(-2, 3), chest=(-2, -2), head=(-3, -4), wing=.4), 'line')]
    B2 += [(14 + i * 6, dict(x=6 + 14 * i / max(1, hover), lift=H * (.72, .86, .94, 1, 1, 1)[min(5, i)] + (2 if i % 2 else -2), beat=.95 if i % 2 == 0 else -.8, chest=(2, -1), head=(5, 0), roll=-6, **AIRC), 'both') for i in range(hover)]
    B2 += [(S, dict(x=21, lift=30, roll=-4, beat=1, chest=(1, 0), head=(4, 1), **AIRC), 'both'), (S + 3, dict(x=22, lift=31, yaw=-30, beat=1, chest=(1, 1), head=(3, 6), **AIRC), 'both'), (S + 14, dict(x=26, lift=0, yaw=716, beat=.4, chest=(1, 2), head=(3, 7), **AIRC), 'into'), (S + 16, dict(x=26, yaw=720, hip=(0, 6), chest=(1, 7), head=(3, 9), wing=.6, hang=.7), 'out'), (S + 24, dict(x=26, yaw=720, hip=(2, 1), chest=(3, 6), head=(5, 8), wing=.3, hang=.4), 'both'), (S + 32, dict(x=26, yaw=720, hip=(1, 1), chest=(2, 4), head=(3, 5)), 'both'), (S + 42, dict(x=26, yaw=720), 'both')]
    W2 = [(0, RESTW), (8, (0, 0, -30, 34, .95), 'both'), *[(15 + 6 * i, (0, 14 if i % 2 else -10, -100 - 6 * (i % 2), 40 - 3 * i + 10 * (i % 2), (.72, .64, .58)[L - 1]), 'both') for i in range(hover - 1)], (S, (0, 6, -30, 70, .85), 'both'), (S + 4, (-6, -10, 26, 26, 1.), 'both'), (S + 8, (-12, -40, 14, -8, 1.2), 'into'), (S + 11, (-4, -14, 22, 10, 1.25), 'line'), (S + 13, (0, 0, 78, 50, 1.1), 'line'), (S + 14.8, (0, 0, 132, 46, 1.4), 'into'), (S + 24, (0, 0, 132, 46, 1.38), 'both'), (S + 32, (0, 0, 96, 40, 1.05), 'both'), (S + 42, RESTW, 'both')]
    def spin(j): return lambda: (Cut(c, ringp(me.x, 86, (36, 44)[j], (-150, -100)[j], (60, 120)[j], min(12, me.m['lift'] * .5), 3), L, 85, n=1, w=W3[L - 1], tip=T.tip, hold=1, die=8, stay=0, hot=.6, z=-1), setattr(T, 'flare', 1.2))
    def down(): B = KINDS[kind](c, c.turf, round(me.x + 6), round(me.y), L, size, me); out.append(B); struck(c, B, kind); T.flare = .6; after(B)
    def bursts(): d.light(me.x, 74, 66, 4); go_(c, d.to(0, 14)); me.jolt = 3
    if short: B2, W2 = ([(S + 16 + (q[0] - S - 16) * .56 if q[0] > S + 16 else q[0], *q[1:]) for q in K] for K in (B2, W2))      # up again at once
    AT = 46; pin = me.x + fwd + AT - 14; B2 = [(k, {**p, 'x': p['x'] * fwd / 26} if k >= 14 and 'x' in p else p, *h) for k, p, *h in B2]
    yield from film(me, T, B2, W2, S + 44 - short, {10: leap, 14: wings, 26: wings, **{q: (lambda i=i: lambda: (strip.stage(i + 1), setattr(T, 'flash', 2)))() for i, q in enumerate((20, S - 5) if hover > 3 else (20,))}, S: lambda: (pre(), T.__setattr__('flash', 2)), S + 4: lambda: go_(c, d.to(1, 10)), S + 7: spin(0), S + 11: spin(1), S + 15: down, S + 15 + HOLD: bursts, S + 26: lambda: setattr(T, 'flare', 0)}, lag=2., turning=True, pins=((S + 13, (pin, 13, 0)), (S + 16, (pin, 13, 1), 'into'), (S + 24 - short // 4, (pin, 13, 1)), (S + 30 - short // 2, (pin, 13, 0), 'both')), opens=((10, (1,)), (S, (1.3,)), (S + 8, (.6,)), (S + 30, (.45,)), (S + 41, (1,))))
def light(L):
    """slash_play.light_a as it is. its foes walk in on ways of their own, one stands beside it and lives"""
    c, me, T = staged(L, 58, 82, 'a'); A, B, G, P = foe(c, 108, 72), foe(c, 116, 94), foe(c, 124, 84, True), foe(c, 180, 60); A.hp = B.hp = 2 if L < 3 else 3; G.hp = 3 if L < 3 else 6; N = [off(foe(c, 300, y)) for y in (78, 94, 70, 86)]; [setattr(f, 'hp', 2) for f in N]
    def g():
        yield from enter(c, A, B, G, P, n=15); off(P); T.heat = .6
        for f, y in ((A, 76), (B, 92), (G, 84)): f.way = (40, y); f.speed = .4
        def hit(n, vx, ang, up=0, sz=1.): return lambda: [cutat(c, f, ang, n, vx, up, size=sz) for f in ringed(c, me.x, me.y, 58)] and setattr(c, 'jolt', 2)
        strip.tap('light'); strip.say('the first cut is slow: the edges go orange'); yield from both(across(c, me, T, L, hit(1, .6, 20)), heat(T, 1.1, 14))
        strip.tap('light'); strip.say('back over his head: gold' if L > 1 else 'back over his head, quicker: gold'); yield from both(back_over(c, me, T, L, hit(1, .8, -40, sz=1.2)), heat(T, 1.8, 10))
        if L > 1: strip.tap('light'); strip.say('once whole round: white'); yield from both(whole(c, me, T, L, hit(3, 2., 10, sz=1.8)), heat(T, 2.6, 12))
        if L == 3: strip.say('and on, as long as he keeps the beat'); strip.tap('light'); yield from both(across(c, me, T, L, hit(1, .6, 20)), heat(T, 3., 8)); strip.tap('light'); yield from back_over(c, me, T, L, hit(2, .8, -40, sz=1.4))
        for f, v in zip(N, (2.6, 1.9, 1.45, 1.1)): send(f, 214, 40, f.y, v)
        strip.press('light'); strip.say('held: it does not stop, and he walks'); strip.stick(1); yield from wheel(c, me, T, L, 5 if L < 3 else 4, 34, 14); strip.let('light'); strip.stick(-1); strip.say('let go, and the fire goes out'); yield from both(heat(T, .6, 8), me.go(58 - me.x, 0, run=True, speed=1.7)); T.heat = None; T.flare = 0; strip.stick(); yield from me.turn('right', 1); yield from me.stand(8)
    return closing(c, g(), 230, 6)
def size(L, kind='crown'):
    """the same fall four times; only the fire on the edges is another"""
    c, me, T = staged(L, 88); F = [foe(c, x, y) for x, y in ((60, 79), (134, 90), (46, 84), (148, 80), (178, 94))]; [setattr(f, 'hp', 2) for f in F]
    def g():
        yield from enter(c, *F, n=12); [off(f) for f in F]
        for i, (h, text) in enumerate(((.6, 'the edges only glow: a small splash'), (1.1, 'one cut before it, orange: bigger'), (1.8, 'two cuts, gold: bigger again'), (2.6, 'three cuts, white: as big as it gets'))):
            T.heat = h if i == 0 else T.heat; strip.say(text); strip.press('heavy'); yield from both(fallen(c, me, T, L, kind, SIZE(h), 0, 0, 14, pre=lambda: strip.let('heavy')), heat(T, h, 8))
        T.heat = None; yield from me.stand(33)
    return closing(c, g(), 230, 4)
def staged(L, x, y=84, mode='c'): c, me, T = cast(L, mode, x, y); c.turf = Turf(c); c.dusk = dusk.Dusk(c); return c, me, T
def pose(kind, L):
    c, me, T = staged(L, 72); F = [foe(c, 138, 74), foe(c, 144, 94), foe(c, 62, 92), foe(c, 56, 72), foe(c, 128, 86, True)]; [setattr(f, 'hp', 2) for f in F]; F[4].hp = 6; far = foe(c, 184, 80); T.heat = 2.6
    def g():
        yield from enter(c, *F, far, n=14); [off(f) for f in (*F, far)]; strip.press('heavy', 2); strip.say('held in the air by his wings')
        yield from fallen(c, me, T, L, kind, pre=lambda: (strip.let('heavy'), strip.say('let go: he comes down turning'))); yield from me.stand(15 if L == 3 or kind == 'swell' else 12); strip.stick(-1); yield from me.go(72 - me.x, 0, run=True, speed=2.); strip.stick(); yield from me.turn('right', 1)
    return closing(c, g(), 200, 6)
