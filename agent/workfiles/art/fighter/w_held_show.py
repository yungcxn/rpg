# w_held_show.py: the look clip: three men with it, each with foes of his own. 1 a ball the size of his fist between his palms, thrown, the crab goes over |
# 2 one as big as his head, blades and stones of the field circle him, it goes through one crab into the next | 3 one of his own height hangs before his
# palms, plates of night round a white heart; it opens on the big one. look(level) one of him, look_all() the clip. meteor() the torn light behind a thrown ball.
from w_held_play import *
def meteor(a, lit, x, y, r, L, t, f=1, seed=0, spin=2.0):        # a turning head, one torn body behind it that breaks into flecks: never forked
    u, dy = (x - XX) * f, YY - y; q = np.clip(u / max(1, L), 0, 1); run = u - t * 6; up = np.where(dy < 0, 1.0, 5.0); h = r * 1.12 * (1 - q) ** .7 * (.62 + .85 * noise(run / 6, up, seed)); c = .5 * r * q * np.sin(u / (r * 2.4) - t * .5); e = np.abs(dy - c) / np.maximum(h, .4)
    m = (u > -1) & (u < L) & (e < 1) & ((q < .4) | (noise(run / 4.5, dy / 2.6 + 9, seed + 3) > .24 + .42 * (q - .4))); lay_(a, lit, m, steps(1.12 - e * .62 - q * .62 - .16 * (dy > c) + .3 * (noise(run / 7, dy / 1.6, seed + 5) - .5), 'nbyW', (.16, .4, .68)), 'n'); ball(a, lit, x, y, r, t * spin * f, 4, .6, 'n', seed)
def sent(c, x0, x1, y0, y1, r, n, how=lambda q: q ** 1.4, f=1, on=None, tail=40, seed=1):      # a ball on its way as a meteor; on(x, y, q) every frame. a script
    st = dict(x=x0, y=y0); d = c.lay(lambda a, k: meteor(a, c.lit, st['x'], st['y'], r, min(tail, abs(st['x'] - x0) + r + 4), c.t, f, seed))
    for i in range(n): q = how((i + 1) / n); st.update(x=lerp(x0, x1, q), y=lerp(y0, y1, q)); on(st['x'], st['y'], q) if on else None; yield
    c.front.remove(d)
BLADE = ('..lg.', 'lggn.', 'gn...'), ('ll...', '.gg..', '..gn.'), ('..l..', '.gg..', '.gn..', '.n...')
def smash(c, x, y, size, seed=1, n=7):               # a ball goes into a foe: a small torn heart, splinters of light thrown on along its way, two back; no disc
    rnd = random.Random(seed); R_ = [(A + rnd.uniform(-.16, .16), l * rnd.uniform(.8, 1.15), w) for A, l, w in ((-.15, 1.5, .2), (.42, 1.1, .15), (-.72, 1.25, .17), (1.05, .7, .13), (-1.4, .95, .14), (2.3, .5, .16), (-2.4, .6, .14))]
    def g(a, k):
        dx, dy = XX - x, YY - y; d = np.hypot(dx, dy) + 1e-6; th = np.arctan2(dy, dx); v = 1 - d / (size * (.34, .4, .34, .26, .16, .1, .05)[k]) + .7 * (noise(XX / 3, YY / 3, seed) - .5); grow = (.75, 1, 1.12, 1.2, 1.25, 1.3, 1.32)[k]; torn = np.where((noise(XX / 2.4, YY / 2.4, seed + 4) > (k - 1.5) * .3) | (k < 2), 1, 0); born = 0
        for A, l, w in R_: L = size * l * grow; o = np.abs((th - A + math.pi) % math.tau - math.pi) * d; u = d / L; v = np.maximum(v, np.where((u > born) & (u < 1), 1 - o / np.maximum(.7, L * w * np.sin(np.pi * np.clip((u - born) / (1.02 - born), 0, 1) ** .6) * (1 - k * .11)), 0))
        lay_(a, c.lit, (v > 0) & (torn > 0), steps(v, 'nbyW', (.12, .34, .55)), 'n')
    c.lay(g, min(n, 6)); c.burst('soul', x, c.t * 0 + y + 9, 9, round(size * .5), 2.6, 0, 120, life=20); c.burst('steel', x, y + 9, 9, round(size * .3), 2.2, 0, 140, lift=2, shape='shard', rest=20, streak=0, life=26)
def gone_(f, power=1.6, n=9, way=1):                 # its pieces do not stay as litter
    k = len(f.c.pieces); gone(f, power, n, way)
    for p in f.c.pieces[k:]: p.rest = min(p.rest, 8)
class Round:                                         # what the field gives him: stones and blades circle him at rib height, a wake of light behind each; go(): they follow the ball and fall
    def __init__(s, c, me, r=20):
        s.c, s.me, s.r = c, me, r; s.k = 1.0; s.q = [dict(A=i / 7 * math.tau, st=i % 2 == 0, n=(1, 0, 3, 1, 0, 2, 1)[i], up=(9, 13, 6, 16, 11, 7, 14)[i], fly=None) for i in range(7)]; s.pull = 0.0; c.back.append(lambda a, t: s.draw(a, t, False)); c.front.append(lambda a, t: s.draw(a, t, True))
    def at(s, q, A): R = s.r * (1 - .3 * s.pull) * (1 + .1 * math.sin(q['n'] * 5)); return s.me.x - 1 + math.cos(A) * R, s.me.y - q['up'] + math.sin(A) * R * .34
    def go(s):
        for q in s.q: x, y = s.at(q, q['A']); q['fly'] = [x, y, random.uniform(2.4, 4.6), random.uniform(-1.8, .2), 0]
    def draw(s, a, t, before):
        for q in s.q:
            if not before:
                q['A'] += .085 + .16 * s.pull
                if q['fly']:
                    z = q['fly']; z[4] += 1; low = z[1] >= s.me.y - 1
                    if not low: z[0] += z[2]; z[1] += z[3]; z[3] += .22; z[2] *= .97
                    if z[4] > 46: q['fly'] = None; q['new'] = 0
                q['new'] = min(1, q.get('new', 1) + .06)
            A = q['A']; z = q['fly']; k = q['new']; x, y = z[:2] if z else s.at(q, A)
            if not z and k < 1: y = lerp(s.me.y, y, k)
            if (z is None and math.sin(A) > 0 or bool(z)) != before: continue
            if not z and k > .6:                     # its wake lies on the way it came
                for e in range(9, 0, -1): X, Y = s.at(q, A - e * .075); trace(a, [(X, Y)] * 2, 'W' if e < 3 else 'y' if e < 6 else 'b', 1 + (e < 6 and q['st']), s.c.lit)
            if q['st']: stone(a, s.c.lit, q['n'], x, y)
            else: rows = BLADE[(t // 4 + q['n']) % 3]; px = {(i - 2, j - 1): c for j, r in enumerate(rows) for i, c in enumerate(r) if c != '.'}; print_(a, s.c.lit, {**{e: 'n' for e in ink(px)}, **px}, x, y)
UPRIGHT = CUP.but(lean=.02, feet=((-4, 0), (5, 0))); BEFORE = PUSH.but(sink=0, lean=.1, near=(8, -12), far=(8, -10), feet=((-5, 0), (6, 0)))
class One:                                           # level 1 and 2: the ball in his hands
    def __init__(s, c, x, y, level, foes):
        s.c, s.level = c, level; s.me = me = Holder(c, x, y, level); s.foes = [crab(c, x + d, y + e) for d, e in foes]; me.ball = s.full = (2, 5)[level - 1]; me.calm = False; me.p = UPRIGHT; s.ring = Round(c, me) if level == 2 else None; s.lit = True; c.front.append(s.sparks); c.lamp[f'one{level}'] = lambda: (*me.ballat(), 30 + 8 * level)
    def sparks(s, a, t):                             # the ball spits: a thread out of it over his shoulder or ahead of him, born thick, gone in four frames
        me = s.me
        if me.p.hands[0] != 'hold' or not s.lit: return
        every = (11, 14)[s.level - 1]; k = t % every; i = t // every; x, y = me.ballat()
        if k < 4: A = -(.5 + 1.9 * ((i * .618) % 1)); L = 9 + 3 * s.level + 2 * k; r = SIZE[me.ball - 1] + 1; thread(a, s.c.lit, (x + math.cos(A) * r, y + math.sin(A) * r), (x + math.cos(A) * L, y + math.sin(A) * L), i * 7 + k // 2, k < 2)
    def rest(s, n, load=False):
        me = s.me; me.calm = False
        for i in range(n): b = s.c.t // 9 % 2; me.p = UPRIGHT.but(near=(-3, -6), sink=(.4 if load else 0) + 0 * b); me.gust = (.1 * s.level * math.sin(s.c.t * .3), .12 * s.level + (.35 if load else 0)); me.flare = min(1, me.flare + .08) if load else max(0, me.flare - .08); yield
    def act(s, wait, say, stages):
        me, c, L = s.me, s.c, s.level; yield from s.rest(wait); keys.say(say); keys.press('light', stages)
        for n in range(1, stages + 1):
            keys.stage(n); x, y = me.ballat(); flare_(c, x, y, 7 + 2 * n + 2 * L, 1, 5, n, 1.0, True, True)
            for _ in s.rest((5, 7)[L - 1], True): s.ring and setattr(s.ring, 'pull', min(1, s.ring.pull + .06)); yield
        keys.let('light'); yield from let_go(c, me, PALM2 if L == 1 else LUNGE, (3, 5)[L - 1], (9, 14)[L - 1], 4, (1, 4)[L - 1]); s.lit = False; px, py = me.palms(); c.go(s.fly(px + 7, py)); s.ring and (s.ring.go(), setattr(s.ring, 'pull', 0)); me.ball = 1
        yield from recoil(c, me, (2, 6)[L - 1], (7, 12)[L - 1], PALM2 if L == 1 else LUNGE); yield from me.play(Key(UPRIGHT.but(sink=1), 9, how='both')); s.lit = True; me.flare = 0
        for n in range(1, s.full + 1): me.ball = n; x, y = me.ballat(); n > 1 and flare_(c, x, y, 5 + 2 * n, 1, 4, n, 1.0, True, True); yield from s.rest(8)
        yield from s.rest(200)
    def fly(s, x, y):
        c, me, F = s.c, s.me, s.foes
        if s.level == 1:
            f = F[0]; yield from sent(c, x, f.x - 9, y, f.y - 9, 4.4, 5, tail=30); smash(c, f.x - 6, f.y - 9, 21, 2); f.z = 2000; struck(f, 1.1, 0, 3.4, 60, 11, 1.1); c.stop = 2; c.shake(3); c.turf(f.x - 4, f.y, 5, 2); yield from wait_(20); c.turf(f.x, f.y, 4, 1.6); yield from wait_(8); gone_(f, 1.2, 8); return
        pts = line_(x + 6, F[1].x + 2, me.y + 2, lambda q: 0 * q); pl = Plough(c, pts, 1.5, 5, 6, .4, lambda a, k: laid(a, x, x + 8 + (F[1].x - x) * k, me.y + 2, 9, 7), .7, .5); done = []
        def on(X, Y, q):
            pl.k = max(pl.k, q); f = F[0]
            if not done and X > f.x - 11: done.append(1); struck(f, -.2, -.3, 4.2, 60, 15, 1.3); f.z = 2000; smash(c, f.x - 2, Y, 22, 5); c.stop = 2; c.shake(4)
        yield from sent(c, x, F[1].x - 6, y, F[1].y - 9, 7.6, 11, on=on, tail=62, seed=4); f = F[1]; f.z = 2000; struck(f, 1.7, 0, 3.4, 60, 12, 1.6); c.stop = 3; c.shake(6); X, Y = f.x - 5, f.y - 10; smash(c, X, Y, 31, 9, 7); c.turf(f.x, f.y, 10, 3); c.burst('soul', X, f.y, 10, 14, 3, life=24); yield from wait_(9); gone_(F[0], 1.4, 9, 0); yield from wait_(7); gone_(f, 1.6, 10)
ORDER = (10, 1, 7, 5, 4, 2, 8, 11, 9, 0, 6, 3)     # its plates in the order they come up to it
class Great:                                         # level 3: it hangs before his palms, as high as he is; plates of night round a white heart
    SEED = 2
    def __init__(s, c, x, y, d):
        s.c = c; s.me = me = Holder(c, x, y, 3); me.calm = False; me.p = BEFORE; s.r = 10.0; s.want = 10.0; s.open = .2; s.n = 0; s.on = 1.0; s.free = None; s.q = big(c, x + d, y + 1, lambda: (x + d - 14, y + 1), .22); s.load = Load(c, me, 3, at=s.at); c.lamp['load'] = lambda: (*s.at(), 34 + 2.4 * s.r); c.front.append(s.draw); s.gr = []
    def at(s):
        if s.free: return s.free
        x, y = s.me.palms(); return x + 5 + s.r * 1.06, min(y - .5, s.me.y - s.r - 1.5)
    def draw(s, a, t):
        s.r += (s.want - s.r) * .22
        if s.on <= .02: return
        x, y = s.at(); r = s.r * s.on * (1 + .035 * math.sin(t * .5)); k = s.open + .035 * math.sin(t * .23)
        if not s.free and s.r > 5: i = t // 5; [thread(a, s.c.lit, (x + math.cos(A) * r, y + math.sin(A) * r * .9), (x + math.cos(A) * (r + 6 + .4 * s.r), y + math.sin(A) * (r + 5 + .3 * s.r)), i * 3 + j, t % 5 < 2) for j in range(1 + (s.r > 10)) if t % 5 < 4 for A in (-2.6 + 2.2 * ((i * .618 + j * .5) % 1),)]
        ball(a, s.c.lit, x, y, r * .97, t * 1.5, 5, .34, 'n', 3); shell(a, s.c.lit, x, y, r * 1.12, k, t, s.SEED, 1, 'plates', ORDER[:s.n])
    def rest(s, n):
        me = s.me; me.calm = False
        for i in range(n): me.p = BEFORE; me.gust = (-.12 + .1 * math.sin(s.c.t * .3), .2); me.flare = max(0, me.flare - .06); yield
    def act(s, wait):
        me, c, q = s.me, s.c, s.q; y = me.y; yield from s.rest(wait); keys.say('3: a ball as high as he is'); keys.press('light', 5)
        for n, m in ((1, 5), (2, 5), (3, 6), (4, 6), (5, 9)): s.want = 10 + n * .85; s.open = .2; s.n = (0, 2, 3, 5, 6, 7)[n]; s.load.up(n); yield from s.load.stay(m, 0, BEFORE.but(sink=.6 * (n > 2), lean=.1 + .02 * n, feet=((-6 - n * .5, 0), (6, 0))))
        q.way = None; keys.let('light'); me.tremble = 0; me.gust = (1.2, .5); yield from me.play(Key(BEFORE.but(lean=-.22, sink=2, near=(3, -12), far=(3, -10), feet=((-9, 0), (5, 0))), 5, -2, 'out')); s.free = s.at(); me.calm = False; me.smear = 'nf'; me.p = LUNGE.but(lean=.2); me.x += 4; x0, y0 = s.free; s.free = (x0 + 5, y0); me.gust = (-1.6, .3); yield
        me.p = LUNGE; me.x += 3; me.flare = 1; me.gust = (-2.6, .6); s.load.off(1); s.load.at = me.palms; c.want = 1.25; c.lamp['load'] = lambda: (*(s.free or (150, y - 20)), 60); px, py = me.palms(); flare_(c, px + 5, py, 17, 1, 5, 7, 1.9, True); c.shake(6); c.dust(me.x - 9, y, 9, -1); c.go(s.fly(x0 + 9, y0)); s.free = (x0 + 9, y0); yield; me.smear = ''
        s.gr += [Groove(c, me.x + e, me.x + e - 15, y + o, 6 + abs(o)) for e, o in ((-9, 0), (7, 3))]; x1 = me.x
        for i in range(18): v = EASE['out']((i + 1) / 18); me.x = x1 - 15 * v; [setattr(g, 'k', v) for g in s.gr]; me.p = LUNGE.but(sink=2 + i % 2 * (i < 12)); me.gust = (-2.2 + .1 * i, .5); c.burst('turf', me.x - 9, y, 1, 3, 2, 180, 60, lift=1.8, shape='leaf', rest=20, life=28, glow=False) if i % 2 == 0 and i < 12 else None; yield
        yield from me.keep(8, fn=lambda i: setattr(me, 'gust', (-.6, .3))); c.want = 0; me.flare = .4; s.load.n = 0; yield from me.play(Key(BEFORE.but(sink=1), 10, how='both')); s.free = None; s.r = 1.0; s.want = 10.0; s.on = 1.0; s.open = .2; s.n = 0; yield from s.rest(200)
    def fly(s, x, y):                                # it swells as it goes, its plates part, on him it opens
        c, q, me = s.c, s.q, s.me; X = q.x - 13; pl = Plough(c, line_(x + 2, X + 26, me.y + 3, lambda v: 0 * v), 2, 8, 5, .35, lambda a, k: laid(a, x, x + 10 + (X + 26 - x) * k, me.y + 3, 18, 5), .9, .8); tl = c.lay(lambda a, k: trail_(a, c.lit, s.free[0], s.free[1], s.r, min(44, s.free[0] - x + 8), c.t), None, True)
        for i in range(7): v = ((i + 1) / 7) ** 1.5; s.free = (lerp(x, X, v), lerp(y, me.y - 21, v)); s.want = lerp(14, 26, v); s.r = s.want; s.open = .2 - .06 * v; s.n = 7 + i; pl.k = v; hit = s.free[0] + s.r * .8 > q.x - 9; hit and (setattr(q, 'z', 2000), setattr(q, 'grip', True), setattr(q, 'stunned', 99), setattr(q, 'lean', min(.3, q.lean + .12)), setattr(q, 'shake', True), setattr(q, 'x', q.x + .8)); c.burst('turf', s.free[0], me.y + 2, 1, 4, 2.2, 180, 80, lift=2, shape='leaf', life=26, glow=False); yield
        c.back.remove(tl); s.on = 0; c.white(2, 4); q.z = 2000; q.stunned = 99; q.grip = True; q.shake = True; q.lean = .3; Burst(c, X + 2, me.y - 22, me.y + 2, 37, 1, s.SEED, 13, (2, 7, 10)); c.want = .9; c.shake(10); x0 = q.x
        for i in range(14): q.x = x0 + 7 * EASE['out']((i + 1) / 14); q.lean = .3 + .012 * i; yield
        q.shake = False; gone_(q, 3, 18, 2); s.free = None
def trail_(a, lit, x, y, r, L, t):                   # the torn light it drags: long tongues of three lengths from its back half
    for j in range(7):
        o = (j - 3) / 3.4; l = L * (.5 + .5 * hash_(j, 3, 2)) * (1 - .3 * abs(o)); u = x - XX; q = np.clip(u / max(1, l), 0, 1); c = y + o * r * (.95 - .25 * q) + 1.5 * np.sin(u / 7 - t * .8 + j * 2); h = r * .2 * (1 - q) ** .8 * (.5 + noise(u / 5 - t * 1.4, np.full_like(u, j * 3.0), 3)); m = (u > 0) & (u < l) & (np.abs(YY - c) < h) & ((q < .5) | (noise(u / 5 - t * 1.3, np.full_like(u, j * 7.0), 6) > .4)); lay_(a, lit, m, steps(1.05 - q - .3 * (YY > c), 'nbyW', (.15, .35, .6)), 'n')
from w_held_c import Groove
def men(c): return [One(c, 26, 40, 1, ((46, 1),)), One(c, 25, 104, 2, ((40, 0), (68, 1))), Great(c, 106, 68, 82)]
def look(level):
    c = Air(seed=20 + level)
    if level == 3: d = Great(c, 62, 84, 78); return c.film(d.act(2), n=80)
    d = One(c, 60, 82, level, (((56, 0),), ((46, 0), (80, 1)))[level - 1]); return c.film(d.act(2, '', level), n=60)
def look_all():
    c = Air(seed=27); A, B, C_ = men(c); keys.say('1: a ball from his palms')
    return c.film(A.act(1, '1: a ball from his palms', 1), B.act(28, '2: through one into the next', 3), C_.act(66), n=165)
