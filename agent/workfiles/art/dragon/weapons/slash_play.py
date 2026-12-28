# slash_play.py: chapter 4: light and heavy of the three ways to slash, their holds in them. moves are film() tables (slash_rig.py), cuts from slash.py
from slash import *
import slash
from tail import foe, die, touched, both
def cast(L, mode, x=62, y=84): c, me, T = stage_(L, mode, x, y); c.bye = 0; closes(c, T); return c, me, T
def live(c): return [f for f in c.foes if not f.hidden]
def off(f): f.held_ = True; return f
def send(f, x, wx, wy, v=3.): f.x = x; f.held_ = False; f.way = (wx, wy); f.speed = v
def cutat(c, f, ang, n=1, vx=1.6, up=0, stun=26, size=1., way=1, p=1.9):      # struck by a cut; n: what it takes, who has no more falls apart under it
    if f.hidden: return
    f.hp -= n; f.hit(vx * way, 0, up, stun, cut=ang, size=size); f.hp <= 0 and die(f, way, p)
def ringed(c, X, Y, R, a0=-90, a1=80, r0=8):        # who stands under the drawn bend
    o = []
    for f in live(c):
        dx, dy = f.x - X, (f.y - Y) / DEEP; r = math.hypot(dx, dy); a = math.degrees(math.atan2(dy, dx)); r0 < r < R + 9 and (a0 <= a <= a1 or a0 <= a - 360 <= a1) and o.append(f)
    return o
class Ev(dict):                                     # the deeds of a film by frame, and one for every frame
    def __init__(s, d, every=None): super().__init__(d); s.every = every
    def __contains__(s, k): return True
    def __getitem__(s, k): return lambda: (dict.get(s, k, lambda: 0)(), s.every and s.every(k))
def heat(T, v, n=8):
    a = T.heat if T.heat is not None else .6
    def g():
        for i in range(n): T.heat = lerp(a, v, (i + 1) / n); yield
    return g()
def flares(T, v, n=9):                              # a stage is full: fire goes up off the edges and sinks
    for i in range(n): T.flare = v * min(1, (i + 1) / 2) * (1 - max(0, i - 2) / (n - 3)); yield
def go_(c, g): g = iter(g); c.each.append(lambda sc, t: next(g, None))
RESTW = (0, 0, -28, 54, 1)
def waves(c, me, L, r): w = getattr(c, 'wave', None); w and w(me, L, r)      # the ground answers his lights where a chapter lets it (fall_play.py staged)
# ---- a: It Does Not Stop
def across(c, me, T, L, hit):                       # round over the far side, past his head, down to our side; his hips go against it
    x, y = me.x, me.y; R = (48, 54, 60)[L - 1]
    def cut(): Cut(c, ringp(x + 2, y, R, -76, 66, 15, 7), L, y + 8, n=1, w=W3[L - 1], stay=(0, 2, 8)[L - 1], tip=T.tip); Scar(c, ringp(x + 2, y + 1, R, -60, 60, 0, 0), L, 1); T.flare = .8
    B = [(0, {}), (6, dict(yaw=16, x=-3, **LOWB), 'both'), (8, dict(yaw=2, x=-1, hip=(3, -2), chest=(0, 5), head=(0, 7), wing=.3), 'into'), (10, dict(yaw=-24, x=3, hip=(4, -3), chest=(3, 5), head=(5, 8), wing=.6, mane=.6), 'line'), (13, dict(yaw=-28, x=4, hip=(3, -1), chest=(2, 5), head=(4, 8), wing=.4), 'out'), (16, dict(yaw=-26, x=4, hip=(1, 1), chest=(0, 5), head=(1, 7), wing=.2), 'both')]
    W_ = [(0, RESTW), (6, (-40, -26, -16, 34, .95), 'both'), (8, (60, 0, 20, 4, 1.15), 'into'), (10, (168, 0, 34, -34, 1.5), 'line'), (12, (246, 0, 12, -6, 1.45), 'line'), (16, (258, 16, 4, 16, 1.2), 'out')]
    return film(me, T, B, W_, 17, {4: lambda: puffs(c, me.x - 12, me.y + 2, 9, -1, L, 18), 8: cut, 11: lambda: waves(c, me, L, R), 12: hit, 14: lambda: setattr(T, 'flare', .3)}, lag=1.4, turning=True)
def back_over(c, me, T, L, hit):                    # the swing turns: up from our side, over his head, to the far side behind him; quicker
    x, y = me.x - 3, me.y; R = (50, 57, 64)[L - 1]
    def cut(): Cut(c, ringp(x + 2, y, R, 62, -92, 3, 40), L, y + 9, w=W3[L - 1], side=-1, stay=(0, 3, 9)[L - 1], tip=T.tip); Scar(c, ringp(x + 2, y + 1, R, 58, 10, 0, 0), L, 1); T.flare = 1.
    B = [(0, dict(yaw=-26, hip=(1, 1), chest=(0, 5), head=(1, 7), wing=.2)), (3, dict(yaw=-32, x=-2, hip=(-1, 3), chest=(-2, 5), head=(-1, 8), wing=-.3), 'both'), (6, dict(yaw=10, x=2, hip=(3, -4), chest=(3, 6), head=(5, 9), wing=.6, mane=.6), 'line'), (9, dict(yaw=24, x=3, hip=(1, 1), chest=(0, 4), head=(0, 6), wing=.2), 'out'), (12, dict(yaw=-16, x=0, **LOWB), 'both')]
    W_ = [(0, (258, 16, 4, 16, 1.2)), (3, (270, 24, 2, 8, 1.1), 'both'), (5, (196, 0, 30, -20, 1.5), 'into'), (7, (110, 0, 52, -8, 1.5), 'line'), (9, (50, 0, 34, 6, 1.25), 'line'), (12, (14, 30, -22, 30, .95), 'out')]
    return film(me, T, B, W_, 13, {4: cut, 5: lambda: waves(c, me, L, R), 6: hit, 9: lambda: setattr(T, 'flare', .4)}, lag=1.3, turning=True)
def whole(c, me, T, L, hit, end=()):                # once whole round, as the pose has it
    x, y = me.x + 2, me.y; R = (50, 56, 62)[L - 1]; d = 9
    def cut(): Cut(c, ringp(x, y, R, -112, 74, 13, 7), L, y + 8, w=W3[L - 1], side=1, stay=(0, 3, 8)[L - 1], grow=(.3, .62, .88, 1)); Scar(c, ringp(x, y + 2, R, -70, 66, 0, 0), L); c.lit(x + R, y, 40); T.flare = 1.
    B = [(0, dict(yaw=-16, **LOWB)), (1, dict(yaw=-14, **{**LOWB, 'chest': (0, 5)})), (6, dict(yaw=70, x=3, chest=(1, 4), head=(4, 6), wing=.25), 'into'), (11, dict(yaw=205, x=5, chest=(2, 3), head=(4, 6), wing=.55, mane=.6), 'line'), (16, dict(yaw=322, x=5, chest=(1, 4), head=(3, 6), wing=.5, mane=.4), 'line'), (20, dict(yaw=360, x=5, hip=(0, 2), chest=(3, 4), head=(3, 6), wing=.2), 'out'), (28, dict(yaw=360, x=0), 'both')]
    W_ = [(0, (14, 30, -22, 30, .95)), (6, (-14, -52, -6, 10, 1.1), 'into'), (11, (-6, -30, 0, 6, 1.28), 'line'), (16, (4, -8, 2, 12, 1.25), 'line'), (21, (0, 0, -10, 40, 1.1), 'out'), (28, RESTW, 'both')]
    return film(me, T, B, W_, 29, {1: lambda: puffs(c, me.x - 12, me.y + 2, 9, -1, L, 18), 5: lambda: puffs(c, me.x + 10, me.y + 2, 9, 1, L, 18), 10: cut, 13: lambda: waves(c, me, L, R), 14: hit, 17: lambda: puffs(c, me.x + 12, me.y + 2, 9, 1, L, 18), 20: lambda: setattr(T, 'flare', .2)}, lag=2., turning=True)
def wheel(c, me, T, L, turns, far, per=15, r=None):  # low, slowly on: the ends draw a torn cut each time they come past ahead
    R = r or (46, 52, 58)[L - 1]; n = 7 + turns * per; done_ = {}
    def every(k):
        if not 9 <= k < n: return
        x, y, _ = T.nodes()[-1]; a = math.degrees(math.atan2((y - me.y) / DEEP, x - me.x)); b = (a - done_.get('a', a)) % 360; done_['a'] = a
        for f in live(c):                           # whom the ends went over since the last frame
            if k - done_.get(f, -99) > 8 and b < 120 and (a - math.degrees(math.atan2((f.y - me.y) / DEEP, f.x - me.x))) % 360 <= b + 6 and 6 < math.hypot(f.x - me.x, (f.y - me.y) / DEEP) < R + 9: done_[f] = k; cutat(c, f, 12 - 30 * noise2(k, 3), 2, 2.4, 1.6, way=1 if f.x > me.x else -1)
        q = (k - 7) % per
        if q == 6: j = (k - 7) // per; Cut(c, ringp(me.x + 3, me.y, R + (0, 4, -3, 2)[j % 4], (-70, -100, -50, -84)[j % 4], (62, 40, 84, 70)[j % 4], (13, 8, 16, 6)[j % 4], (6, 12, 5, 9)[j % 4]), L, me.y + 8, n=1 + j % min(2, L), w=W3[L - 1], tip=T.tip, hold=1, die=8, stay=(0, 1, 5)[L - 1]); puffs(c, me.x - 8, me.y + 2, 7, -1, L, 16); j % 2 == 0 and waves(c, me, L, R)
    B = [(0, {}), (6, dict(yaw=-14, x=-2, **LOWB), 'both'), (10, dict(yaw=46, x=0, chest=(1, 4), head=(3, 6), wing=.3), 'into'), *[(k, dict(yaw=lerp(46, 360 * turns - 6, (k - 10) / (n - 11)) + (24 * math.sin(math.radians(lerp(46, 360 * turns - 6, (k - 10) / (n - 11)) - 215)) if 12 < k < n - 3 else 0), x=far * (k - 10) / (n - 11), chest=(1, 4), head=(3, 6), wing=.45, mane=.5), 'line') for k in (*range(13, n - 3, 2), n - 1)], (n + 3, dict(yaw=360 * turns, x=far + 2, hip=(0, 2), chest=(2, 4), head=(2, 5)), 'out'), (n + 8, dict(yaw=360 * turns, x=far), 'both')]
    W_ = [(0, RESTW), (6, (14, 30, -22, 30, .95), 'both'), (11, (-10, -46, -4, 8, 1.15), 'into'), (n, (-8, -30, 0, 6, 1.24), 'line'), (n + 5, (0, 0, -8, 40, 1.1), 'out'), (n + 9, RESTW, 'both')]
    return film(me, T, B, W_, n + 9, Ev({n: lambda: setattr(T, 'flare', .1)}, every), lag=2., turning=True)
def light_a(L):
    c, me, T = cast(L, 'a', 58, 82); A, B = foe(c, 104, 70), foe(c, 108, 95); G = foe(c, 112, 82, True); N = [off(foe(c, 300, y)) for y in (78, 92, 70, 88)]; A.hp = B.hp = 2; G.hp = 5 if L > 1 else 2; [setattr(f, 'hp', 2) for f in N]
    def g():
        yield from enter(c, A, B, G, n=15); [off(f) for f in (A, B, G)]; T.heat = .6
        def hit(n, vx, ang, up=0, sz=1.): return lambda: [cutat(c, f, ang, n, vx, up, size=sz) for f in ringed(c, me.x, me.y, 58)] and setattr(c, 'jolt', 2)
        strip.tap('light'); strip.say('the first one is slow'); yield from both(across(c, me, T, L, hit(1, .6, 20)), heat(T, 1.1, 14))
        strip.tap('light'); strip.say('on the beat: back over his head, quicker'); yield from both(back_over(c, me, T, L, hit(1, .8, -40, sz=1.2)), heat(T, 1.8, 10))
        if L > 1: strip.tap('light'); strip.say('on the beat again: once whole round'); yield from both(whole(c, me, T, L, hit(3, 2., 10, sz=1.8)), heat(T, 2.6, 12))
        if L == 3: strip.say('and on, as long as he keeps the beat'); strip.tap('light'); yield from both(across(c, me, T, L, hit(1, .6, 20)), heat(T, 3., 8)); strip.tap('light'); yield from back_over(c, me, T, L, hit(2, .8, -40, sz=1.4))
        for f, x, wx, wy in zip(N, (200, 236, 270, 334 if L == 2 else 300), (92, 100, 112, 116), (80, 92, 72, 86)): send(f, x + 14, wx, wy, 2.7)
        strip.press('light'); strip.say('held: it does not stop, and he walks'); strip.stick(1); yield from wheel(c, me, T, L, 5 if L < 3 else 4, 34, 14); strip.let('light'); strip.stick(-1); strip.say('let go, and the fire goes out'); yield from both(heat(T, .6, 8), me.go(58 - me.x, 0, run=True, speed=1.7)); T.heat = None; T.flare = 0; strip.stick(); yield from me.turn('right', 1)
    return closing(c, g(), 230, 6)
def overhead(c, me, T, L, X, hit, pre=None, fin=True, on={}):  # over his back and down; pre: rows that come before, at yaw 360 n
    y = me.y; b, w = pre or ([(0, {}), (5, dict(x=-3, hip=(-3, 4), chest=(-3, 3), head=(-5, 1), wing=-.4, fn=(-1, 0)), 'both')], [(0, RESTW), (5, (0, 0, -20, 40, .98), 'both')]); s = b[-1][0]; Y = b[-1][1].get('yaw', 0); t = lambda **k: dict(yaw=Y, **k)
    def fall(): down_(c, X, y, L, X - 78, tip=T.tip); T.flare = 1.2
    def land(): cleft(c, X, y, L); fin and Fin(c, X + 7, y, L); c.stop = 2; me.jolt = 3; T.flare = .7; hit()
    B = b + [(s + 4, t(x=1, hip=(2, -4), chest=(4, 5), head=(6, 8), wing=.7, lift=2, hn=(1, 2), hf=(2, 2)), 'both'), (s + 7, t(x=4, hip=(5, -5), chest=(5, 7), head=(8, 9), wing=-.5, mane=.7, hn=(3, 1), hf=(4, 1)), 'into'), (s + 14, t(x=4, hip=(4, -3), chest=(4, 7), head=(7, 9), wing=-.4), 'out'), (s + 21, t(x=1, hip=(0, 1), chest=(1, 3), head=(1, 3), fn=(-1, 2), hf=(-1, 2)), 'both'), (s + 28, t(), 'both')]
    W_ = w + [(s + 4.5, (0, 0, 74, 54, 1.05), 'both'), (s + 7.6, (0, 0, 132, 46, 1.52), 'into'), (s + 13, (0, 0, 132, 46, 1.5), 'both'), (s + 19, (0, 0, 96, 40, 1.05), 'both'), (s + 28, RESTW, 'both')]
    return film(me, T, B, W_, s + 29, {**on, s + 7: fall, s + 9: land, s + 17: lambda: setattr(T, 'flare', .2), s + 22: lambda: setattr(T, 'flare', 0)}, lag=2., turning=True, pins=((s + 6, (X - 14, 13, 0)), (s + 9, (X - 14, 13, 1), 'into'), (s + 13, (X - 14, 13, 1)), (s + 18, (X - 14, 13, 0), 'both')), opens=((0, (1,)), (s + 3, (.45,)), (s + 15, (.45,)), (s + 27, (1,))))
def aside(c, y, do):                                 # what breaks here flies up and down the view, off the way of the front
    n = len(c.pieces); do()
    for i, p in enumerate(c.pieces[n:]): p.vx *= .3; p.vy = (1.5 + .7 * abs(p.vy) + .5 * (i % 3)) * (1 if (p.y > y + 1 if abs(p.y - y) > 3 else i % 2) else -1)
def ran(c, x0, y, far, vx=2.2, n=2):                # whom the front of fire reaches as it runs
    seen = set(); t0 = c.t
    def d(sc, t):
        u = min(1, (t - t0) / 13); x = x0 + far * (1 - (1 - u) ** 1.7)
        if t - t0 < 15:
            for f in live(c):
                if f not in seen and x0 - 4 < f.x <= x + 6 and abs(f.y - y) < 11: seen.add(f); aside(c, y, lambda: cutat(c, f, 0, n, .5, 2., p=1.2))
    c.each.append(d)
def wound_up(c, me, T, L, X, hit):                  # by the stage against the swing; three turns in one breath, the last comes over and down
    W1, W2 = (18, 38)[:2]; D = 52; per = 11; e = D + 3 + 3 * per
    def stage(n): return lambda: (strip.stage(n), go_(c, heat(T, 1.2 + .9 * n, 6)), go_(c, flares(T, .7 + .4 * n)), [puffs(c, me.x + w * 11, me.y + 2, 6 + 2 * n, w, L, 18) for w in (-1, 1)], c.burst('turf', me.x + 6, me.y + 2, 1, 4, 1.6, lift=1.8, shape='leaf', rest=14, glow=False), setattr(me, 'jolt', 1.5))
    def turn(j): return lambda: (Cut(c, ringp(me.x + 4, me.y, (44, 52, 60)[j], (-104, -80, -112)[j], (50, 88, 70)[j], (18, 9, 13)[j], (7, 12, 5)[j]), L, me.y + 8, n=(1, 1, 2)[j], w=W3[L - 1] * (.95, 1.05, 1.15)[j], tip=T.tip, hold=2, die=9, stay=1 + j), setattr(T, 'flare', 1.2), j == 2 and Scar(c, ringp(me.x + 4, me.y + 1, 58, -60, 66, 0, 0), L, 1))
    def blow(j): return lambda: [cutat(c, f, 12 - 24 * j, 1 if not f.big else 2, .5, 0, size=1 + .3 * j) for f in ringed(c, me.x, me.y, (46, 54, 62)[j])]
    low = dict(hip=(-2, 4), chest=(-3, 5), head=(-2, 8), wing=-.5, mane=.5, fn=(2, 0), ff=(3, 0))
    b = [(0, {}), (8, dict(yaw=-16, x=-3, **low), 'both'), (W1, dict(yaw=-20, x=-4, **low), 'both'), (W1 + 5, dict(yaw=-28, x=-6, **{**low, 'hip': (-3, 5)}), 'both'), (W2, dict(yaw=-29, x=-6, **{**low, 'hip': (-3, 5)}), 'line'), (W2 + 4, dict(yaw=-38, x=-8, **{**low, 'hip': (-4, 6), 'chest': (-4, 6)}), 'both'), (D, dict(yaw=-40, x=-8, **{**low, 'hip': (-4, 6), 'chest': (-4, 6)}), 'line'), (D + 3, dict(yaw=30, x=-2, hip=(1, 0), chest=(1, 4), head=(4, 6), wing=.4), 'into'), (e, dict(yaw=1080, x=2, chest=(2, 3), head=(4, 6), wing=.6, mane=.7), 'line')]
    w = [(0, RESTW), (8, (20, 34, -20, 24, .95), 'both'), (W1, (24, 40, -18, 20, .95), 'line'), (W2, (32, 58, -16, 14, .92), 'both'), (D, (42, 76, -12, 6, .9), 'both'), (D + 4, (-10, -40, -4, 8, 1.15), 'into'), (e, (-6, -26, 2, 16, 1.28), 'line')]
    on = {W1: stage(1), W2: stage(2), D: lambda: (strip.let('heavy'), strip.say('let go: three turns, the last comes down'))}
    for j in range(3): on[D + 3 + j * per + 4] = turn(j); on[D + 3 + j * per + 7] = blow(j)
    yield from overhead(c, me, T, L, X, hit, (b, w), on=on)
def heavy_a(L):
    c, me, T = cast(L, 'a', 58, 84); X = 58 + (54, 62, 68)[L - 1]; G = foe(c, X + 4, 84, True); G.hp = 8; A, B = foe(c, X + 17, 78), foe(c, X + 25, 91); N = [off(foe(c, 300, y)) for y in (76, 92, 84)]; H = off(foe(c, 300, 84, True)); H.hp = 9; A.hp = B.hp = 2
    def g():
        yield from enter(c, G, A, B, n=15); [off(f) for f in (G, A, B)]; T.heat = 1.6
        def hit(n): return lambda: (aside(c, 84, lambda: [cutat(c, f, 80, n, .3, 0, size=2.) for f in near(c, X, 84, 13)]), ran(c, X + 7, 84, (26, 40, 54)[L - 1]))
        strip.tap('heavy'); strip.say('all of the swing into one: over and down'); yield from overhead(c, me, T, L, X, hit(9)); T.heat = .6
        for f, x, wx, wy in zip([*N, H], (214, 222, 240, 262), (96, 102, 116, X + 2), (77, 93, 84, 84)): send(f, x, wx, wy, 2.6)
        strip.press('heavy', 2); strip.say('held: he winds up against it, claws dug in'); yield from wound_up(c, me, T, L, X + 2, hit(9)); T.heat = None; yield from me.stand(2)
    return closing(c, g(), 230, 6)
# ---- b: Drawn
WAYS = {'over': lambda u: (lerp(-12, 0, u), 74 * (1 - u) ** .8 - 8 * u, 1.45), 'flat': lambda u: (76 * (1 - u) ** 1.3 - 10 * u, -8 * (1 - u), 1.5), 'below': lambda u: (64 * (1 - u) ** 1.5, -34 + 104 * u ** 1.4, 1.45)}      # the three ways out: over his back, flat along his near side, low and then up
def aim(T, me, x, vy, w=.9, way='over'): T.hand = [(a if me.f > 0 else 180 - a, e, st) for a, e, st in (WAYS[way](i / (T.N - 1)) for i in range(T.N))]; T.held = (x, me.y + (6 if way == 'flat' else 0), max(2, me.y - vy + (6 if way == 'flat' else 0)), w)
def sheath(T): T.hand = T.held = None
def lay_(c, me, L): puffs(c, me.x - 6 * me.f, me.y + 10, 7 + L, -me.f, L, 16); puffs(c, me.x + 14 * me.f, me.y + 11, 5 + L, me.f, L, 13)      # it is off the grass: dust where it lay
def home(c, me, T): T.flash = 2; me.jolt = 1.6; c.burst('spark', me.x + 26 * me.f, me.y + 9, 2, 4, 1.6, -40, 80, lift=1.4, life=9); c.burst('turf', me.x + 12 * me.f, me.y + 11, 1, 2, 1.2, lift=1.2, shape='leaf', rest=10, glow=False)
OUTB = dict(hip=(3, 5), chest=(4, 9), head=(6, 4), wing=.3, mane=.5, fn=(4, 0), ff=(6, 0)); LIE = {**LIES, 'chest': (-1, 12), 'head': (0, 8)}      # he hardly gets up for it
def cutb(c, me, L, q, hang=7, w=None, hit=None, great=None):      # one of his cuts before him: it is there, it hangs, it opens
    X, Y = me.x + 52 * me.f, me.y - 23; t0 = c.t; x0, y0, x1, y1 = q; l = math.dist(q[:2], q[2:]); x0, x1 = X + x0 * me.f, X + x1 * me.f; y0 += Y; y1 += Y; o = [False]
    Cut(c, bow((x0 + x1) / 2, (y0 + y1) / 2, math.degrees(math.atan2(y1 - y0, x1 - x0)), l, l * .05), L, me.y + 3, n=1, w=w or 1.6 + l * .058, until=lambda: o[0], lens=True, full=.85, side=1 if y1 > y0 else -1, grow=(.75, 1), die=8, hold=1, stay=(0, 2, 7)[L - 1])
    def d(sc, t):
        if t == t0 + 1: hit and hit()
        if t == t0 + hang: o[0] = True; c.lit(X, me.y, 34); great and great()
    c.each.append(d); return (x0, y0), (x1, y1)
def drawn(c, me, T, L, qs, hit=None, great=None, wind=5, way='over'):     # the crouch, out, as many cuts as he has ends, and he lies wound again
    yield from me.play(Key(LIE, wind, how='both')); me.smear_on(); T.smearing = True; lay_(c, me, L); T.flare = .6
    for i, q in enumerate(qs):
        a, b = cutb(c, me, L, q, 8 - i, hit=hit if i == 0 else None, great=great if i == 0 else None); a2 = (lerp(a[0], b[0], .5), lerp(a[1], b[1], .5)); aim(T, me, *a2, way=way); yield from me.play(Key(OUTB, 1, go=2 if not i else 0)); aim(T, me, *b, way=way); yield from me.play(Key(OUTB, 1))
        torn(c, [b, ((b[0] + me.x) / 2, min(a[1], b[1]) - 4), (me.x - 6, me.y - 24)] if way == 'over' else [b, ((b[0] + me.x) / 2 + 6, me.y + 2), (me.x + 2, me.y + 6)], L, me.y, 2.6) if i == len(qs) - 1 else None
    yield from me.play(Key(OUTB, 1)); sheath(T); T.flare = 0; yield from me.play(Key({**LIE, 'head': (2, 7)}, 5, go=-2, how='both')); T.smearing = False; home(c, me, T); yield; me.calm = True
def inspace(c, me, r=78, dy=17): return [f for f in live(c) if 14 < (f.x - me.x) * me.f < r + f.w * .5 and abs(f.y - me.y) < dy]
UP = (-6, 24, 14, -30); ACROSS = (-11, 13, 46, 8); STAR = ((-16, -28, 18, 15, -9), (34, 13, -14, -22, 8), (-15, 6, 44, -6, 7))      # none begins at his mouth
def homeward(me, T, x, speed=3.5):                    # the coil comes loose as he runs, and closes again
    T.mode = 'a'; w = 1 if x > me.x else -1; strip.stick(w); yield from me.go(x - me.x, 0, run=True, speed=speed); strip.stick(); T.mode = 'b'; me.dir != 'right' and (yield from me.turn('right'))
def jerks(c, me, also=lambda i: 0, r=84): return lambda i, p, a: (also(i), [jerk(c, f, a, i, .9 if i % 2 else 1.1) for f in inspace(c, me, r)])
def starred(c, me, T, L, great): C = STAR[-L:] if L == 2 else STAR; yield from storming(c, me, T, L, jerks(c, me), jerks(c, me), great, C=C, every=3, wind=5, still=(3, 3, 3))
def light_b(L):
    c, me, T = cast(L, 'b', 60, 84); A, B, G = foe(c, 106, 77), foe(c, 114, 92), foe(c, 127, 83, True); A.hp = B.hp = 3; G.hp = 5; N = [off(foe(c, 300, y)) for y in (82, 94, 74, 86)]; [setattr(f, 'hp', 1) for f in N]
    def g():
        yield from enter(c, A, B, G, n=15); [off(f) for f in (A, B, G)]
        def hit(ang, n=0): return lambda: [cutat(c, f, ang, n, .3, 0, 20, .7) for f in inspace(c, me)]
        def great(ang, n, vx=1.): return lambda: ([cutat(c, f, ang, n, vx, 0, 20, 1.5) for f in inspace(c, me)], setattr(c, 'jolt', 2))
        T.heat = .4; strip.tap('light'); strip.say('he has hardly moved, and there is a cut'); yield from drawn(c, me, T, L, [UP], hit(-68), great(-68, 1, .4), way='below'); yield from wait(4)
        T.heat = 1.; strip.tap('light'); strip.say('one across: it hangs, then it opens'); yield from drawn(c, me, T, L, [ACROSS], hit(-6), great(-6, 1, .4), way='flat'); yield from wait(4)
        if L > 1: T.heat = 1.6; strip.tap('light'); strip.say(('', 'then as many as he has ends', 'then as many as he has ends')[L - 1]); yield from starred(c, me, T, L, great(6, 3, 2.)); yield from wait(8)
        T.heat = 1.; strip.press('light'); strip.stick(1); strip.say('held: he creeps. who comes too near is cut'); W_ = me.go(34, 0, speed=.34, hold=dict(chest=(0, 8), head=(2, 6), wing=-.6, hip=(0, 6)))
        for f, x, wy in zip(N, (212, 246, 278, 312), (83, 93, 75, 86)): send(f, x, 40, wy, 1.7)
        left_ = 0; i = 0; Q = ((-14, 18, 20, -20), (-20, -6, 30, 12), (-2, -28, 12, 24), (-20, 14, 26, -12)); k = 0; END = 96
        while k < END:
            if next(W_, 0) == 0 and k > 90: break
            R = [f for f in live(c) if 0 < f.x - me.x < 66 and f.stunned <= 0]
            if R and left_ <= -5:
                f = R[0]; q = Q[i % 4]; dx = f.x - me.x - 52; q = (q[0] + dx, q[1], q[2] + dx, q[3]); i += 1; left_ = 4; off(f); T.smearing = True; lay_(c, me, L)
                def fell(f=f, a=math.degrees(math.atan2(q[3] - q[1], q[2] - q[0]))): f.hp = 1; cutat(c, f, a, 1, 1.6, 0, 20, 1.3)
                a, b = cutb(c, me, L, q, 8, hit=lambda f=f: f.hit(.2, 0, 0, 20, scrap=False), great=fell); aim(T, me, *a)
            elif left_ == 3: aim(T, me, *b)
            elif left_ == 1: sheath(T); T.smearing = False
            elif left_ == -3: home(c, me, T)
            left_ -= 1; k += 1; yield
        sheath(T); strip.let('light'); strip.stick(); strip.say('and he lies as if nothing had been'); T.heat = .6; yield from me.settle(8); yield from wait(6); T.heat = None
    return closing(c, g(), 230, 6)
def storming(c, me, T, L, hit=None, each=None, great=lambda: 0, C=None, every=None, wind=7, still=(10, 9, 8)):      # the space before him cut to pieces, one cut at a time; he lies again and nothing moves; they open in their order
    o = storm(c, me.x + 56 * me.f, me.y - 11, L, me.y + 2, C and [(x0 * me.f, y0, x1 * me.f, y1, b * me.f) for x0, y0, x1, y1, b in C], every); o.on = hit; yield from me.play(Key({**LIE, 'chest': (-3, 12)}, wind, how='both')); T.flare = 0; T.gone = True; lay_(c, me, L)
    h = (me.x - 13 * me.f, me.y - 9); torn(c, [h, (me.x - 6 * me.f, me.y - 32), (me.x + 24 * me.f, me.y - 34)], L, me.y, 3.)
    for _ in o.g(): s_ = 1 if o.i % 2 else -1; me.m = {**gait.REST, **OUTB, 'hip': (3 + 1.6 * s_, 5 - 1.2 * s_), 'chest': (4 - s_, 9 + .8 * s_), 'swing': s_}; yield
    torn(c, [(me.x + 26 * me.f, me.y + 5), (me.x + 6 * me.f, me.y + 7), (me.x - 12 * me.f, me.y + 1)], L, me.y + 9, 3.); T.gone = False; sheath(T); T.P = [list(T.goal(i)) for i in range(T.N)]; T.lain = 0; yield from me.play(Key(LIES, 6, how='both')); home(c, me, T); yield from wait(still[L - 1]); yield from o.opens(lambda i, p, a: (each and each(i, p, a), setattr(T, 'flash', 1), setattr(me, 'jolt', .8)), great); yield from wait(4)
def through(c, me, T, L, N):                       # still, the glow fills; he is on the far side, a line behind him; a breath; it opens from its old end
    far = (94, 100, 112)[L - 1]; yield from me.play(Key({**LIE, 'head': (-1, 9)}, 10, how='both'))
    for s in (1, 2):
        for k in range(17): T.gleam = (k + 1) / 15; T.heat = lerp(.5 + 1.2 * (s - 1), .5 + 1.2 * s, k / 16); yield
        strip.stage(s); T.flash = 2; me.jolt = 1; c.burst('spark', me.x + 14, me.y + 5, 3, 5, 1.4, -40, 120, lift=1.3, life=10)
    T.gleam = 0; [off(f) for f in N]; yield from wait(3); K = [f for f in N if not f.big]; K and (setattr(min(K, key=lambda f: abs(f.x - me.x)), 'jabt', c.t)); yield from wait(6); strip.let('heavy'); strip.say('let go: he is on the far side, one line behind him'); x0, y = me.x, me.y; o = [False] * 3; f = me.f; X = x0 - 3 * f
    yield from me.play(Key({**LIE, 'hip': (-4, 8), 'chest': (-4, 12)}, 3, how='both')); puffs(c, x0 - 10, y + 2, 12, -1, L, 22); T.hand = [(180 if f > 0 else 0, 8 * u, 1.3) for u in (i / (T.N - 1) for i in range(T.N))]; T.flare = 1; RUN = dict(hip=(3, 3), chest=(6, 7), head=(9, 4), wing=-.8, mane=1, fn=(8, 3), ff=(10, 2), hn=(-6, 2), hf=(-8, 1)); me.steps_ = False
    for k in range(3): yield from me.play(Key(RUN, 1, go=far / 3, how='line')); [torn(c, [(me.x - (far / 3 + 26) * f, y - h), (me.x - 12 * f, y - h - 1)], L, y, w) for h, w in ((21, 2.4), (13, 3.), (6, 2.))]
    for i, q in enumerate(((0, 0, .5, 1, 1, 0), (.04, 6, .22, 7, .46, 4), (.5, -5, .74, -6, 1.04, -3))[:L]): Cut(c, [(X + f * far * q[j], y - 12 - q[j + 1]) for j in (0, 2, 4)], L, y + 2, n=1, w=(4.2, 2.8, 2.8)[i], side=-f, until=lambda i=i: o[i], lens=True, full=.6, grow=(1,), hold=3, die=12, hot=1.6, stay=(0, 4, 10)[L - 1])
    [f.hit(0, 0, 0, 40, scrap=False) for f in N]; yield from me.play(Key(dict(hip=(-2, 2), chest=(-1, 5), head=(1, 6), wing=.6, fn=(4, 0), ff=(5, 0)), 4, go=4, how='out')); me.steps_ = True; puffs(c, me.x + 12, y + 2, 11, 1, L, 20); sheath(T); T.flare = 0; yield from me.play(Key(LIES, 9, how='both')); T.flash = 2; strip.say('a breath, and the line opens'); yield from wait(3)
    Scar(c, [(X, y + 2), (X + f * far / 2, y + 1), (X + f * far, y + 2)], L, 1); c.jolt = 3
    for i in range(L): o[i] = True; c.lit(X + f * far * (i + .5) / L, y, 40); [cutat(c, e, 0, 9, 1.2 * (1 if e.big else -.4), 0, 20, 2.) for e in N if (e.x - X) * f / far < (i + 1) / L + .1]; yield from wait(2)
def heavy_b(L):
    c, me, T = cast(L, 'b', 50, 84); G = foe(c, 117, 84, True); A, B = foe(c, 97, 75), foe(c, 103, 95); G.hp = 9; A.hp = B.hp = 2; N = [off(foe(c, 300, y, i == 2)) for i, y in enumerate((82, 87, 84))]
    def g():
        yield from enter(c, G, A, B, n=15); [off(f) for f in (G, A, B)]; T.heat = 1.2
        strip.tap('heavy'); strip.say('a storm of cuts, each another way'); yield from storming(c, me, T, L, jerks(c, me), jerks(c, me, lambda i: i or strip.say('he lies again, and one after the other they open')), lambda: [cutat(c, f, 0, 9, 1.6, 0, 20, 2.) for f in inspace(c, me)]); T.heat = .5; yield from wait(14)
        for f, x, wx in zip(N, (268, 280, 292), (92, 101, 112)): send(f, x, wx, f.y, 3.4); f.hp = 2
        strip.press('heavy', 2); strip.say('held: quite still, the glow gets brighter'); yield from through(c, me, T, L, N)
        T.heat = .6; yield from wait(10 - 2 * L); T.heat = None; yield from homeward(me, T, 50)
    return closing(c, g(), 230, 3)
# ---- c: Over and Under
def under(c, me, T, L, hit, more=0):                # low past his near side, then up out of the grass before him, over his back and home
    x, y = me.x, me.y; r = (48, 54, 60)[L - 1]
    def cut(): Cut(c, [(x + 2 + math.cos(math.radians(a)) * r, y - 18 - math.sin(math.radians(a)) * r * .92) for a in range(-24, 74, 2)], L, y + 4, w=W3[L - 1], side=-1, tip=T.tip, stay=(2, 5, 11)[L - 1], hold=(2, 4, 7)[L - 1]); Scar(c, [(x + r - 14, y + 5), (x + r - 2, y + 4), (x + r + 8, y + 1)], L, 1); c.lit(x + r, y, 30); T.flare = 1.
    B = [(0, {}), (6, dict(x=-3, hip=(-2, 4), chest=(-3, 4), head=(-3, 7), wing=-.4, mane=.4), 'both'), (9, dict(x=2, hip=(4, -3), chest=(1, 6), head=(3, 9), wing=.2), 'into'), (12, dict(x=4, hip=(2, 3), chest=(3, -4), head=(3, -6), wing=.7, grin=1, fn=(3, 4), ff=(4, 5)), 'line'), (15, dict(x=3, hip=(1, 4), chest=(1, -2), head=(1, -4), wing=.5, grin=1, fn=(1, 1), ff=(2, 2)), 'out'), (22 + more, {}, 'both')]
    W_ = [(0, RESTW), (6, (-20, -34, -26, 26, .95), 'both'), (8, (-110, -30, -6, 2, 1.2), 'into'), (9.6, (-176, 0, 0, 2, 1.45), 'line'), (12, (-180, 0, 44, 24, 1.4), 'line'), (14, (-180, 0, 84, 30, 1.2), 'line'), (22 + more, (-180, 0, 208, -54, 1), 'both')]
    return film(me, T, B, W_, 23 + more, {8: lambda: puffs(c, me.x + 12, me.y + 2, 8, 1, L, 16), 10: cut, 12: hit, 17: lambda: setattr(T, 'flare', .2)}, lag=1.4)
def flip(c, me, T, L, first, last, tap=lambda: 0):   # pose_c, frame for frame
    return slash.flipped(c, me, T, L, {21: first, 29: tap, 38: last})
def hammer(c, me, T, L, W):                         # it stands over him and comes down: [(px ahead, px to our side, fn)]
    P = 15; s = 9; B = [(0, {}), (s, dict(x=-2, hip=(-1, 2), chest=(-1, 3), head=(-1, 4), wing=.3), 'both')]; w = [(0, RESTW), (s, (0, 0, 84, 40, 1), 'both')]; on = {}; x, y = me.x, me.y; pin = [(0, (x + W[0][0] - 12, 11, 0, y + W[0][1]))]
    for i, (dx, dy, fn) in enumerate(W):
        k = s + i * P; a = math.degrees(math.atan2(dy / DEEP, dx + 12)) ; v = dict(turn=0, yaw=0)
        B += [(k + 3, dict(x=0, hip=(2, -4), chest=(3, 5), head=(5, 7 - dy * .15), wing=.6), 'both'), (k + 5.5, dict(x=3, hip=(4, -4), chest=(4, 7), head=(7, 9 + dy * .08), wing=-.4, mane=.6), 'into'), (k + 9, dict(x=3, hip=(3, -2), chest=(3, 6), head=(6, 8), wing=-.3), 'out'), (k + P, dict(x=0, hip=(-1, 1), chest=(0, 3), head=(0, 4), wing=.3), 'both')]
        w += [(k + 2.5, (a * .7, 0, 78, 50, 1.05), 'both'), (k + 5.6, (a, 0, 134, 40, 1.45), 'into'), (k + 9, (a, 0, 132, 42, 1.4), 'both'), (k + P, (a * .3, 0, 88, 40, 1), 'both')]
        pin += [(k + 3.5, (x + dx - 12, 11, 0, y + dy), 'line'), (k + 6.6, (x + dx - 12, 11, 1, y + dy), 'into'), (k + 9.5, (x + dx - 12, 11, 1, y + dy)), (k + P - 1, (x + dx - 12, 11, 0, y + dy), 'both')]
        def fall(dx=dx, dy=dy, i=i): h = (36, 42, 48)[L - 1]; X, Y = x + dx, y + dy; Cut(c, [(lerp(x + dx * .15 - 6, X, math.sin(u * math.pi / 2) ** .9), lerp(y, Y, u) - h * (1 - (1 - math.cos(u * math.pi / 2)) ** 1.05)) for u in (j / 30 for j in range(31))], L, Y + 1, n=1 + (i % 2 and L > 1), w=W3[L - 1], tip=T.tip, stay=(0, 2, 8)[L - 1], die=9); T.flare = 1.
        def land(dx=dx, dy=dy, fn=fn): cleft(c, x + dx, y + dy, max(1, L - 1)); c.jolt = 2; me.jolt = 2; T.flare = .4; fn()
        on[k + 5] = fall; on[k + 7] = land
    n = s + len(W) * P; B.append((n + 12, {}, 'both')); w.append((n + 12, RESTW, 'both')); on[n] = lambda: (strip.let('light'), strip.say('let go: it sinks back'), setattr(T, 'flare', 0))
    return film(me, T, B, w, n + 13, on, lag=1.8, pins=pin, opens=((0, (1,)), (5, (.6,)), (n, (.6,)), (n + 10, (1,))))
def light_c(L):
    c, me, T = cast(L, 'c', 64, 86); A, B = foe(c, 110, 82), foe(c, 118, 90); G = off(foe(c, 300, 85, True)); A.hp = B.hp = 4; G.hp = 5; N = [off(foe(c, 300, y)) for y in (86, 70, 101)]
    def g():
        yield from enter(c, A, B, n=14); [off(f) for f in (A, B)]
        def thrown(): [cutat(c, f, -70, 1, .1, (5.6 if L > 1 else 4.2) + .3 * i, 60, 1.2) for i, f in enumerate(f for f in live(c) if 24 < f.x - me.x < 66)]
        strip.tap('light'); strip.say('under: it comes up out of the grass'); yield from under(c, me, T, L, thrown, -4)
        def first(): [cutat(c, f, -60, 1, .1, 4.4 + .4 * i, 60, 1.6) for i, f in enumerate(f for f in live(c) if f.x < 150 and not f.big)]
        def last():
            [cutat(c, f, 80, 9, 1., 0, size=2.) for f in live(c) if 30 < f.x - me.x < 86]
            for f, x, wx, wy in zip(N, (212, 232, 246), (114, 104, 106), (86, 69, 102)): send(f, x, wx, wy, 3.2)
        if L == 1: strip.tap('light'); strip.say('and over: it comes down on them'); yield from overhead(c, me, T, L, 114, last, fin=False)
        else: strip.tap('light'); strip.say('again: he goes over himself with it'); yield from flip(c, me, T, L, first, last, lambda: (strip.tap('light'), strip.say('and over: it comes down on them')))
        strip.press('light'); strip.say('held: it stands over him and hammers')
        def at(dx, dy): return lambda: [cutat(c, f, 80, 9, .8, 0, size=1.5) for f in live(c) if abs(f.x - 64 - dx) < 15 and abs(f.y - 86 - dy) < 9]
        yield from hammer(c, me, T, L, [(50, 0, at(50, 0)), (40, -17, at(40, -17)), (42, 16, at(42, 16))]); yield from me.stand(6)
    return closing(c, g(), 230, 6)
def fan(c, X, Y, L, A, hit=None):                   # from where the ends stand in the turf cuts run out over the grass, no two alike
    for i, (a, r0, r1) in enumerate(A):
        q = math.radians(a); P = [(X + math.cos(q) * r + math.sin(q) * 5 * math.sin((r - r0) / (r1 - r0) * 2.4 + i), Y + math.sin(q) * r * DEEP - 1) for r in range(r0, r1, 2)]; Cut(c, P, L, Y + math.sin(q) * r1 * DEEP, n=1, w=(3.4, 4., 4.4)[L - 1] * (.4 + .6 * min(1, (r1 - r0) / 46)), side=-1 if math.cos(q) > 0 else 1, grow=(.25, .5, .75, .92, 1), hold=2, die=10, stay=(0, 3, 8)[L - 1], late=(0, 2, 1, 0, 3, 1, 2)[i], hot=.5 + .6 * min(1, (r1 - r0) / 46), z=.6); Scar(c, P, L, 1)
FANS = {1: ((-14, 4, 34), (24, 3, 26)), 2: ((-40, 6, 24), (-22, 3, 54), (13, 8, 30), (30, 3, 44)), 3: ((-64, 6, 24), (-38, 3, 48), (-24, 10, 32), (9, 3, 62), (47, 5, 34))}
def fanned(c, X, Y, n, r=48, back=False): [cutat(c, f, 0, n, 2., 2.4, size=1.6, way=1 if f.x > X - 4 else -1) for f in live(c) if math.hypot(f.x - X, (f.y - Y) / DEEP) < r + 6 and (back or f.x > X - 10)]
AIRC = dict(fly=1, hn=(2, 3), hf=(4, 4), fn=(-1, 4), ff=(0, 5), mane=.4)
def leap_(c, me, T, L, hit):                       # up, the tail bent ahead under him, all of him onto the ends
    X = me.x + 50
    def leap(): [puffs(c, me.x + w * 8, 86, 10, w, L, 20) for w in (-1, 1)]; T.flare = .8
    def stab_(): cleft(c, X, 86, L); fan(c, X, 87, L, FANS[L]); c.stop = 2; me.jolt = 3; T.flare = 1.; hit()
    B1 = [(0, {}), (8, dict(x=-3, hip=(-3, 6), chest=(-3, 4), head=(-4, 5), wing=-.4), 'both'), (10, dict(x=-2, hip=(-2, 3), chest=(-2, -2), head=(-3, -4), wing=.4), 'line'), (15, dict(x=8, lift=24, roll=-8, beat=.9, chest=(1, -1), head=(4, 2), **AIRC), 'out'), (18, dict(x=13, lift=27, roll=-24, beat=1, chest=(0, 0), head=(4, 1), **AIRC), 'both'), (21, dict(x=16, lift=15, roll=-18, beat=.9, chest=(0, 1), head=(4, 3), **AIRC), 'into'), (25, dict(x=16, lift=13, roll=-14, beat=.5, chest=(0, 1), head=(4, 4), **AIRC), 'both'), (29, dict(x=17, hip=(0, 5), chest=(1, 6), head=(3, 8), wing=.5, hang=.5), 'into'), (36, dict(x=10, fn=(1, 2), hf=(1, 2), chest=(0, 2)), 'both'), (44, dict(x=0), 'both')]
    W1 = [(0, RESTW), (8, (0, 0, -30, 34, .95), 'both'), (13, (-60, -20, -30, 10, 1.1), 'into'), (17, (-180, 0, -84, 74, 1.1), 'line'), (21, (-180, 0, -74, 44, 1.35), 'into'), (26, (-180, 0, -72, 46, 1.3), 'line'), (31, (-100, 0, -10, 10, 1.1), 'both'), (38, (-10, 0, -24, 40, 1), 'both'), (44, RESTW, 'both')]
    yield from film(me, T, B1, W1, 45, {10: leap, 21: stab_, 28: lambda: setattr(T, 'flare', .2), 29: lambda: ([puffs(c, me.x + w * 11, 86, 10, w, L, 20) for w in (-1, 1)], c.thud(me.x, 85, 1))}, lag=1.4, pins=((17, (X - 8, 4, 0)), (21, (X - 8, 4, 1), 'into'), (26, (X - 8, 4, 1)), (29, (X - 8, 4, 0), 'both')), opens=((10, (1,)), (17, (1.2,)), (21, (.6,)), (30, (1,))))
def drop(c, me, T, L):                             # beats of the wings hold him by the stage; down, turning, the cuts run out all round him
    H = (14, 21, 28); D = 62; b = 12
    def leap(): [puffs(c, me.x + w * 8, 86, 10, w, L, 20) for w in (-1, 1)]; T.flare = .8
    def beat(k): u = (k % b) / b; return math.cos(u * math.tau)
    B2 = [(0, {}), (8, dict(x=-2, hip=(-3, 6), chest=(-3, 4), head=(-4, 5), wing=-.4), 'both'), (10, dict(x=0, hip=(-2, 3), chest=(-2, -2), head=(-3, -4), wing=.4), 'line')]
    for i in range(9): k = 14 + i * b / 2; s_ = min(2, (0, 0, 1, 1, 1, 2, 2, 2, 2)[i]); B2.append((k, dict(x=6 + 2.6 * i, lift=H[s_] * (.8 if i == 0 else 1) + (2 if i % 2 else -2), beat=.95 if i % 2 == 0 else -.8, chest=(2, -1), head=(5, 0), roll=-6, **AIRC), 'both'))
    XX = lambda: me.x + 4
    B2 += [(D, dict(x=27, lift=30, roll=-4, beat=1, chest=(1, 0), head=(4, 1), **AIRC), 'both'), (D + 3, dict(x=28, lift=31, yaw=-30, beat=1, chest=(1, 1), head=(3, 6), **AIRC), 'both'), (D + 14, dict(x=32, lift=0, yaw=716, beat=.4, chest=(1, 2), head=(3, 7), **AIRC), 'into'), (D + 16, dict(x=32, yaw=720, hip=(0, 6), chest=(1, 7), head=(3, 9), wing=.6, hang=.7), 'out'), (D + 21, dict(x=32, yaw=720, hip=(2, 1), chest=(3, 6), head=(5, 8), wing=.3, hang=.4), 'both'), (D + 25, dict(x=32, yaw=720, hip=(1, 1), chest=(2, 4), head=(3, 5)), 'both'), (D + 32, dict(x=32, yaw=720), 'both')]
    W2 = [(0, RESTW), (8, (0, 0, -30, 34, .95), 'both'), *[(15 + 6 * i, (0, 14 if i % 2 else -10, -100 - 6 * (i % 2), 40 - 3 * i + 10 * (i % 2), (.72, .64, .58)[L - 1]), 'both') for i in range(7)], (D - 7, (0, 8, -104, 34, (.76, .68, .62)[L - 1]), 'both'), (D, (0, 6, -30, 70, .85), 'both'), (D + 4, (-6, -10, 26, 26, 1.), 'both'), (D + 8, (-12, -40, 14, -8, 1.2), 'into'), (D + 11, (-4, -14, 22, 10, 1.25), 'line'), (D + 13, (0, 0, 78, 50, 1.1), 'line'), (D + 14.8, (0, 0, 132, 46, 1.4), 'into'), (D + 21, (0, 0, 132, 46, 1.38), 'both'), (D + 26, (0, 0, 96, 40, 1.05), 'both'), (D + 32, RESTW, 'both')]
    def wings(): puffs(c, me.x - 12, 88, 6, -1, L, 14); puffs(c, me.x + 12, 88, 6, 1, L, 14)
    def spin(j): return lambda: (Cut(c, ringp(me.x, 86, (36, 44)[j], (-150, -100)[j], (60, 120)[j], min(12, me.m['lift'] * .5), 3), L, 85, n=1, w=W3[L - 1], tip=T.tip, hold=1, die=8, stay=0, hot=.6, z=-1), setattr(T, 'flare', 1.2))
    AT = 46
    def down(): x = me.x; cleft(c, x + AT, 87, L); fan(c, x, 88, L, [(14, 26, 72), (160, 28, 66), (38, 26, 44), (-24, 30, 58), (204, 30, 48), (118, 22, 40)][:(4, 5, 6)[L - 1]]); [puffs(c, x + w * 27, 82, 8, w, L, 18) for w in (-1, 1)]; c.thud(x, 86, 1.4); c.stop = 3; me.jolt = 3; fanned(c, x, 86, 9, 56, True); T.flare = .6      # who stands farther out is struck as the cuts get there
    def up(n): return lambda: (strip.stage(n), setattr(T, 'flash', 2), wings())
    yield from film(me, T, B2, W2, D + 29, {10: leap, 14: wings, 26: up(1), 38: wings, 44: up(2), 56: wings, D: lambda: (strip.let('heavy'), strip.say('let go: down he comes, turning')), D + 7: spin(0), D + 11: spin(1), D + 16: down, D + 22: lambda: setattr(T, 'flare', 0)}, lag=2., turning=True, pins=((D + 13, (me.x + 32 + AT - 14, 13, 0)), (D + 16, (me.x + 32 + AT - 14, 13, 1), 'into'), (D + 21, (me.x + 32 + AT - 14, 13, 1)), (D + 26, (me.x + 32 + AT - 14, 13, 0), 'both')), opens=((10, (1,)), (26, (1.15,)), (44, (1.3,)), (D, (1.3,)), (D + 8, (.6,)), (D + 22, (.45,)), (D + 31, (1,))))
def heavy_c(L):
    c, me, T = cast(L, 'c', 50, 86); G = foe(c, 104, 85, True); A, B = foe(c, 128, 74), foe(c, 132, 97); G.hp = 6; A.hp = B.hp = 2; N = [off(foe(c, 300, y, i == 2)) for i, y in enumerate((76, 99, 87, 72))]
    def g():
        yield from enter(c, G, A, B, n=15); [off(f) for f in (G, A, B)]; x0 = me.x; X = x0 + 50
        strip.tap('heavy'); strip.say('a leap, tail first, his whole weight on it'); yield from leap_(c, me, T, L, lambda: fanned(c, X, 86, 9))
        for f, x, wx in zip(N, (-146, 224, 246, 262), (27, 129, 137, 125)): send(f, x, wx, f.y, 2.4); f.hp = 2
        strip.press('heavy', 2); strip.say('held: up, his wings hold him there'); yield from drop(c, me, T, L); T.flare = 0; strip.stick(-1); yield from me.go(50 - me.x, 0, run=True, speed=4.4); strip.stick(); yield from me.turn('right', 1)
    return closing(c, g(), 230, 1)
