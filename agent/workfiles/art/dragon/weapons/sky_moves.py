# sky_moves.py: what the three sets do, blow by blow, and the clips light and heavy, level 1 2 3; plan: agent/scratch/dragon/weapons/sky/plan.txt. big and fight: sky_play.py
import sky, sky_wing
from sky_air import *
W_ = lambda a, f, va=None, vf=None, /, **k: {**P(a, f, va, vf), 'stand': 0., 'fold': 0., 'tilt': 0., **k}
MOVES = {}; WHERE = {}
def scene(*levels):
    def put(f): MOVES[f.__name__] = f; WHERE[f.__name__] = levels; return f
    return put
def start(L, set_, x=58, y=126):
    c, me = sky.stage_(L, set_, x, y); airy(c, L)
    def last(n): me.i = -n; me.x, me.y = x, y; yield from Dragon.stand(me, n)      # film() ends with it: he breathes as in the first frame
    me.last = last; me.stand = last
    me.fast = []; [c.each.append(sheet(me, far, dict(a='Wuw', b='Wyn', c='uwk')[set_])) for far in (False, True)]
    return c, me
def sheet(me, far, tones, n=3):                     # what a wing that strikes leaves in the air: the way of its outer half over the last frames, one torn sheet, pale at its fore edge
    T = []
    def d(sc, t):
        if not me.smearing or me.hidden or far not in me.bone: T.clear(); return
        E, W, F = me.bone[far]; tip = W if me.set == 'a' else F[0]; v = .5 if me.set != 'b' else .74; inner = lerp(E[0], tip[0], v), lerp(E[1], tip[1], v); h = me.m['lift']; T.append([(me.x + me.f * a, b - h) for a, b in (tip, inner)]); del T[:-n - 1]
        if len(T) < 2 or math.dist(T[0][0], T[-1][0]) < 14: return
        A, B = [[q[:2] for q in crv([(*q[k], 1) for q in T], 8)] if len(T) > 2 else [q[k] for q in T] for k in (0, 1)]; q = poly([(a - me.x, b) for a, b in A + B[::-1]], tones[1]); m = len(A); px = {}
        for a, b in q:
            u = min(range(m), key=lambda i: (A[i][0] - me.x - a) ** 2 + (A[i][1] - b) ** 2); v = math.dist((a + me.x, b), A[u]); k = u / (m - 1)
            if soft(a * .7 + 60, b * .7 + 90, 3) < .25 + .75 * k - v * .012 and b <= 3: px[a, b] = tones[0] if v < 1.6 and k > .4 else tones[1] if k > .45 else tones[2]
        sc.put(Cell(px, True), me.x, me.y, shadow=False, z=.4)
    return d
def swing(me, *K): me.smear_on(); yield from me.play(*K); me.smear_off()
def strike(c, F, hard=1., way=None, up=0, wreck=0):  # wreck: how many pieces he breaks into
    for f in F:
        if f.hidden: continue
        w = way if way is not None else 1 if f.x > c.me.x else -1; f.hit(3.4 * hard * w, 0, up, 26, size=hard); c.hit_t = c.t
        if wreck: f.wreck(2.1, wreck, w)
    return F
def over(c, me, x, y=None, left=32, ease=3):                # after the last hit: he goes the few steps home while the grass, the wrecks and who still lives go; left frames after it the clip begins again
    c.END = getattr(c, 'hit_t', c.t) + left; y = me.y if y is None else y; c.until = 0; leave(c); strip.stick()
    def clear(sc, t):
        for p in c.pieces: p.rest = min(p.rest, p.lie + c.END - 2 - t) if p.down else -1 if t > c.END - 3 else p.rest
        for f in c.foes:
            if not f.hidden and -15 < f.x < 215: f.stunned = min(f.stunned, 4); f.speed = max(2.6, min(8, (min(abs(215 - f.x), abs(f.x + 15)) + 6) / max(1, c.END - 4 - t))); f.way = (240 if f.x > 100 else -40, f.y)
    c.each.append(clear); yield from me.play(Key({}, ease, how='both')); far = math.dist((x, y), (me.x, me.y)) > 5
    if math.dist((x, y), (me.x, me.y)) > 5: yield from me.go(x - me.x, y - me.y, run=math.dist((x, y), (me.x, me.y)) > 24)
    strip.say(); me.short = [0, 0]
    if me.dir != 'right': yield from me.turn('right', 1)
    yield from me.settle(8 if far else 1); me.stand = me.last
    while c.t < c.END - 6: yield
def hold_(me, n):                                   # contact: a frame of nothing, then a tremble
    for i in range(n): me.tremble = i % 2; yield
    me.tremble = 0
def look_about(F, c):                               # he is gone: they turn this way and that
    for i, f in enumerate(F): f.way = None; c.each.append(lambda sc, t, f=f, i=i: getattr(f, 'lost', 1) and f.stunned <= 0 and (t + 7 * i) % 19 == 0 and setattr(f, 'dir', 'left' if f.dir == 'right' else 'right'))
class Up:
    """he is in the air: his shadow is what is steered. size, fray, on; up(), steer(), down()"""
    def __init__(s, c, me): s.c, s.me, s.x, s.y, s.size, s.head, s.fray, s.on, s.beat = c, me, me.x, me.y, .8, 0., 0., False, 0.; c.each.append(s.draw)
    def draw(s, sc, t): s.on and sc.flat(Cell(shade(s.me.set, s.size, s.head, s.beat, s.fray, t)), s.x + (t % 2 if s.fray > .25 else 0), s.y - 1)
    def rise(s, text='heavy held: one beat and he is off the ground'):
        me, c = s.me, s.c; strip.press('heavy'); strip.say(text)
        yield from me.play(Key(W_((-112, 13, -96, 18), (-150, 36, -178, 27), (-100, 13, -84, 18), (-142, 36, -170, 27), chest=(-2, 6), head=(-1, 6), hip=(0, 5), tail=-.3), 8, how='both'))
        yield from swing(me, Key(W_((-60, 13, 10, 17), (30, 36, 62, 27), (-50, 13, 0, 17), (22, 36, 50, 27), chest=(1, -4), head=(2, -7), hip=(0, -2), tail=.8, grin=1, lift=5), 2, how='into'))
        flat_grass(c, me.x, me.y, 46, 66); brush(c, me.x, me.y, 36, me.level); c.jolt = 3; me.shadow_ = False; s.on = True; s.x, s.y = me.x, me.y; s.size = .8; s.fray = 0; s.head = 0
        for i, h in enumerate((22, 48, 80, 118, 160)): me.m['lift'] = h; me.m['wa'] = (-60 - 9 * i, 13, 10 - 14 * i, 17); me.m['wf'] = (30 - 40 * i, 36, 62 - 40 * i, 27); me.m['vf'] = (22 - 40 * i, 36, 50 - 40 * i, 27); s.size = .8 - .045 * (i + 1); yield
        me.hidden = True
    def steer(s, x, y, n, fray=None, size=None, fn=None):
        x0, y0, f0, z0, h0 = s.x, s.y, s.fray, s.size, s.head; dx, dy = x - x0, y - y0; strip.stick((dx > 8) - (dx < -8), (dy > 5) - (dy < -5)); h1 = math.degrees(math.atan2(dy / FLAT, dx)) if abs(dx) + abs(dy) > 3 else h0; h1 += 360 * round((h0 - h1) / 360)
        for i in range(n):
            u = EASE['both']((i + 1) / n); s.x, s.y = lerp(x0, x, u), lerp(y0, y, u); s.head = lerp(h0, h1, min(1, (i + 1) / 8)); s.beat = .7 * math.sin(s.c.t * .45); s.me.x, s.me.y = s.x, s.y
            if fray is not None: s.fray = lerp(f0, fray, (i + 1) / n)
            if size is not None: s.size = lerp(z0, size, u)
            fn and fn(i); yield
        strip.stick()
    def fall(s, land, high=122, n=6, dir=None):     # let go: head first out of the upper edge, wings shut, he opens and pulls round over the last two frames; land: how he hits the ground
        me, c = s.me, s.c; strip.let('heavy'); me.dir = dir or me.dir; me.x, me.y = s.x, s.y; z = s.size; s.fray = 0; s.beat = 0; me.calm = False; me.black = False; h0 = me.m['lift'] if not me.hidden else high; me.shadow_ = False
        a = {**me.rest, **stoop()}; b = {**me.rest, **land, 'fly': 1, 'tilt': 24., 'hn': (-5, 3), 'hf': (-5, 3)}; t0 = me.m.get('tilt', 0) if not me.hidden else 78.
        for i in range(n):
            u = (i + 1) / n; q = {**a, **stoop(i)} if i < n - 2 else b if i == n - 2 else {**me.rest, **land}; q['lift'] = h0 * (1 - u ** 1.7) if i < n - 1 else 0
            if i < 2: q['tilt'] = lerp(t0, 78., (i + 1) / 2)
            me.m = q; me.hidden = False; s.size = lerp(z, .95, u); s.head = lerp(s.head, 0, .4); yield
        s.on = False; me.shadow_ = True
    def gone(s, n=12, dx=0, dy=0): yield from s.steer(s.x + dx, s.y + dy, n, size=.58)
def stoop(k=0.):                                        # a falcon's stoop: elbows bent, wrists out to both sides ahead of the shoulders, the fingers trail apart behind him, his tail between them; k: the air shakes the skin
    q, v = 7 * math.sin(k * 2.4), 7 * math.sin(k * 2.4 + 2)
    return W_((128, 11, 66, 15), (152 + q, 34, 176 - q, 26), (-118, 11, -44, 17), (-140 + v, 36, -168 - v, 27), fly=1, chest=(1, 1), head=(4, -2), hn=(-6, 2), hf=(-6, 2), fn=(-5, 3), ff=(-5, 3), tail=.1, tilt=78.)
def split(c, x, y, l, lv, life0=30, f=1, seed=4, slope=0.):    # the turf tears open away from a blow: one thin crooked gap, brown on its near lip, a sod or two stood up beside it; it shuts again
    t0 = c.t; J = random.Random(seed); Y = 0.; w0 = 1. + .35 * lv; R = []
    for i in range(round(l)):
        if i % 3 == 0: go = J.choice((-.8, -.35, 0, .35, .8)) + slope
        Y += go; R.append((Y, w0 * (1 - i / l) ** .6 * (.45 + .9 * soft(i * .7, 3, seed))))
    twigs = [(i, J.choice((-1, 1)), J.randint(3, 6)) for i in range(5, round(l) - 3) if J.random() < .1]; sods = [(i, J.randint(2, 4), J.randint(2, 3)) for i in range(3, round(l * .7), J.randint(8, 11))]
    def d(sc, t):
        k = t - t0; life = ends(c, t0, life0); px = {}
        if k >= life: return
        s = min(1, (life - k) / 12); n = min(len(R), 7 * (k + 1))
        for i, (v, w) in enumerate(R[:n]):
            a, b = math.floor(v - w * s + .5), math.floor(v + w * s * .6 + .5)
            if w * s < .3: noise2(i, 2, seed) > .5 and px.setdefault((i * f, a), 'g'); continue
            for j in range(a, b + 1): px[i * f, j] = 'k'
            if soft(i * .6, 5, seed) > .35: px[i * f, b + 1] = 'u'
        for i, q, m in twigs:
            if i < n and s > .5: [px.setdefault(((i + j // 2 + 1) * f, round(R[i][0] + q * (R[i][1] + j * .6))), 'k') for j in range(1, m)]
        for i, w, h in sods:
            if i < n and s > .4: [px.__setitem__(((i + a) * f, math.floor(R[min(i + a, len(R) - 1)][0] - R[i][1]) - j), 'g' if j == h else 'u') for a in range(w) for j in range(1, h + 1 - (a == w - 1))]
        sc.flat(Cell(px), x, y)
    c.each.append(d); c.until = max(getattr(c, 'until', 0), t0 + life0)
def paddle(c, x, y, f, lv): clods(c, x + 14 * f, y + 1, 15, 4, .7, 5); brush(c, x + 14 * f, y, 20, lv, 4); c.thud(x + 14 * f, y, 1.); c.jolt = 2
# a ---------------------------------------------------------------------------------------------------
SLAM = W_((-22, 16, 42, 28), (-96, 38, -124, 27), (-14, 17, 36, 30), (-86, 38, -112, 27), chest=(5, 3), head=(3, 2), hip=(3, -3), tail=1, grin=1)
LAND_A = W_((-22, 16, 47, 24), (-96, 38, -124, 27), (-14, 17, 42, 25), (-86, 38, -112, 27), chest=(4, 6), head=(3, 6), hip=(2, 4), tail=1, grin=1)
def a_fist(c, me, hard=1.1, wreck=0):               # the near wing strikes across
    yield from me.play(Key(W_((-150, 13, -176, 23), (-206, 34, -232, 25), (-30, 15, 62, 20), (-102, 35, -124, 26), chest=(-4, 0), head=(-4, 0), hip=(-3, 1), tail=.4, fn=(2, 3)), 7))
    yield from swing(me, Key(W_((-60, 13, -50, 25), (-120, 34, -146, 25), (-40, 15, 66, 20), (-110, 35, -130, 26), chest=(3, 0), head=(2, 0), tail=.7, grin=1), 1), Key(W_((2, 14, 22, 27), (-74, 34, -100, 25), (-50, 15, 70, 20), (-120, 35, -140, 26), chest=(5, 1), head=(3, 0), hip=(2, 0), tail=.9, grin=1), 2, go=3, how='into'))
    strike(c, ahead(c, 58), hard, wreck=wreck); c.jolt = 2; yield from hold_(me, 3); yield from me.play(Key(W_((-10, 14, 60, 24), (-90, 34, -116, 25), chest=(3, 1), tail=.5), 5, how='both'))
def a_paddle(c, me, L, hard=.8, wreck=0):           # the far one comes down flat
    yield from me.play(Key(W_((-30, 12, 66, 22), (-120, 32, -146, 25), (-96, 15, -84, 24), (-120, 38, -150, 28), chest=(-2, -4), head=(-2, -5), hip=(-1, 1), tail=.3, ff=(2, 6)), 8))
    yield from swing(me, Key(W_((-30, 12, 66, 22), (-130, 32, -156, 25), (-50, 16, -24, 27), (-64, 38, -92, 28), chest=(3, -1), head=(2, 0), tail=.8, grin=1), 1), Key(W_((-30, 12, 66, 22), (-134, 32, -160, 25), (-8, 16, 28, 30), (14, 32, -14, 26), chest=(6, 3), head=(4, 3), hip=(3, -1), tail=1, grin=1, ff=(4, 0)), 2, go=4, how='into'))
    strike(c, ahead(c, 74), hard, up=2.2, wreck=wreck); paddle(c, me.x + 34 * me.f, me.y, me.f, L); yield from hold_(me, 4); yield from me.play(Key(W_((-30, 12, 66, 22), (-116, 31, -146, 25), chest=(2, 0), tail=.4), 6, how='both'))
def a_slabs(c, me, L, n=9, wreck=0):                # both fists: the turf splits, 1 it only bursts under them, 2 one gap, 3 it forks
    f = me.f; yield from me.play(Key(sky.POSES['a'][1], n), Key({}, 2)); yield from swing(me, Key(sky.POSES['a'][2], 2, go=5, how='into'), Key(SLAM, 2, go=5, how='into'))
    F = ahead(c, 50 if L > 1 else 58); strike(c, F, 1.5, f, 3.4); splits(c, me.x + 34 * f, me.y + 2, L, f, wreck, F); clods(c, me.x + 38 * f, me.y + 2, 18 + 4 * L, 3 + L, 1. + .1 * L); c.thud(me.x + 36 * f, me.y, 1.2 + .2 * L); c.jolt = 3 + L; c.stop = 1 + (L > 1)
    [g.wreck(1.8, wreck, f) for g in F] if wreck else None; yield from hold_(me, 6)
RUN = ([(0, 0, 0, 16, 0.)], [(0, 0, 0, 44, 0.)], [(0, 0, 0, 32, 0.), (4, 30, -4, 28, -.24), (9, 27, 4, 30, .26)])      # when, where it begins, how long, whither: at 3 it forks, one after the other
def splits(c, x, y, L, f=1, wreck=0, hit=()):       # the gap runs, and whom it reaches is thrown off it to the side it is not on
    hit = set(hit)
    def one(n, a, b, l, sl, i):
        yield from wait(n); x0, y0 = x + a * f, y + b; split(c, x0, y0, l, L, f=f, seed=(4, 8, 11)[i], slope=sl)
        for k in range(round(l / 7) + 1):
            for g in c.foes:
                u = (g.x - x0) * f
                if not g.hidden and g not in hit and -6 < u < min(l + 6, 7 * k + 9) and abs(g.y - y0 - sl * u) < 9: hit.add(g); strike(c, [g], 1.3, f, 3.4, wreck if g.hits and not g.big else 0); g.vx = .5 * f; g.vy = (-.25, -.3, .3)[i]
            yield
    [c.each.append(run_(one(*q, i))) for i, q in enumerate(RUN[L - 1])]
def a_walk(c, me, L, n=3, go=12, wreck=0):          # held: he goes on his fists, each step a blow
    f = me.f; up_ = W_((-86, 15, -14, 24), (-126, 38, -152, 27), (-14, 16, 58, 25), (-96, 37, -120, 27), chest=(1, -1), head=(1, -2), hip=(0, 1), tail=.4, fn=(3, 4)); dn = W_((-18, 16, 50, 27), (-100, 38, -126, 27), (-30, 15, 70, 23), (-104, 37, -126, 27), chest=(4, 3), head=(3, 2), hip=(2, -1), tail=.8, grin=1)
    flip = lambda q: {**q, 'wa': q['va'], 'wf': q['vf'], 'va': q['wa'], 'vf': q['wf'], 'fn': q.get('ff', (0, 0)), 'ff': q.get('fn', (0, 0))}
    for i in range(n):
        g = flip if i % 2 else dict; yield from me.play(Key(g(up_), 6, go=go * .4, how='both')); yield from swing(me, Key(g(dn), 2, go=go * .6, how='into'))
        x = me.x + 38 * f; last = i == n - 1; F = ahead(c, 47); [strike(c, [g], 1.5, f, 2.6, 0 if g.big and not last else wreck) for g in F]; clods(c, x, me.y + (1 if i % 2 == 0 else -3), 17, 3, .9, i + 2); split(c, x + 2 * f, me.y + (3 if i % 2 == 0 else -4), 13, 1, 20, f, 5 + i, .2 if i % 2 == 0 else -.2)
        c.thud(x, me.y, 1.2); c.jolt = 3 + i; yield from hold_(me, 3 + last)
def a_wing(c, me, s, f, wreck=0, reach=24):         # up there: one wing comes down out of the sky where the shadow is, for a few frames he is in the view
    strip.tap('light'); me.dir = 'right' if f > 0 else 'left'; me.calm = False; me.hidden = False; K = sky.POSES['a_sky']; me.shadow_ = False; me.x, me.y = s.x, s.y; me.m = {**me.rest, **K[0], 'lift': 120., 'tilt': 40.}
    yield from me.play(Key({**K[1], 'lift': 50, 'tilt': 22.}, 3, how='into')); yield from swing(me, Key({**K[2], 'lift': 26, 'tilt': 0.}, 2, how='into'))
    x = s.x + 26 * f; strike(c, near(c, x, s.y, reach, 12), 1.3, f, 1.6, wreck); clods(c, x, s.y + 2, 16, 5, .9); c.thud(x, s.y, 1.2); split(c, x - 2 * f, s.y + 3, 24, 1, f=f); c.jolt = 3; yield from hold_(me, 3)
    yield from me.play(Key({**K[3], 'tilt': -14.}, 4), Key({**K[4], 'lift': 100, 'tilt': -30.}, 4, how='into'), Key({**K[4], 'lift': 165, 'tilt': -30.}, 2)); me.hidden = True
def a_drop(c, me, s, L, dir='right', wreck=4, long=0):     # he lands beside them, both fists ahead
    yield from s.fall(LAND_A, dir=dir); f = me.f; F = ahead(c, 56 + long, 18, 14); [strike(c, [g], 1.7, None, 3.6, 0 if g.big and L > 2 else wreck) for g in F]; sky.fall(c, s.x, s.y, 'a', L, 0 if f > 0 else 180); c.stop = 2 + (L > 1)
    if L > 2: splits(c, s.x + 40 * f, s.y + 3, L, f, 0, F)
    yield from hold_(me, 6)
def bitten(c, me, foe): me.struck(1 if foe.x < me.x else -1, 1.2); foe.vx = -2.4 if foe.x < me.x else 2.4; foe.stunned = 5      # one gets through: he takes it
def gather(F, at): [setattr(f, 'way', q) for f, q in zip(F, at)]
@scene(1, 2, 3)
def a_light(L):
    c, me = start(L, 'a', (62, 58, 46)[L - 1]); A, B, C = Foe(c, 104, 126), Foe(c, 122, 131), Foe(c, 138, 124, big=True); D = [Foe(c, 184, 128)] if L > 2 else []
    def g():
        strip.say('they come'); yield from enter(c, A, B, C, *D, n=24); strip.tap('light'); strip.say('light: the near wing strikes across'); gather((A, B, C), ((me.x + 44, 126), (me.x + 60, 131), (me.x + (74 if L < 3 else 88), 124))); yield from a_fist(c, me, 1.1, 3 if L > 2 else 0)
        if L > 1: strip.tap('light'); strip.say('the far one comes down flat like a paddle'); yield from a_paddle(c, me, L)
        if L < 3: strip.tap('light'); strip.say('then both fists' + (': the turf splits' if L > 1 else ' at once')); yield from a_slabs(c, me, L, wreck=4); yield from over(c, me, 62 if L < 2 else 58); return
        strip.press('light'); strip.say('then both fists, and he keeps it held'); D[0].way = (152, 129); D[0].speed = 1.1; yield from a_slabs(c, me, L, 8, 3); strip.say('he goes on his fists: each step a blow'); D[0].way = (114, 128); D[0].speed = 2.2; C.way = (142, 123); C.speed = 1.; yield from a_walk(c, me, L, 3, 14, 3); strip.let('light'); yield from over(c, me, 46, left=30)
    return film(c, g(), 230)
@scene(1, 2, 3)
def a_heavy(L):
    x0 = (66, 104, 88)[L - 1]; c, me = start(L, 'a', x0, 124); s = Up(c, me)
    F = [lambda: [Foe(c, 118, 121), Foe(c, 138, 127)], lambda: [Foe(c, 52, 121), Foe(c, 36, 127), Foe(c, 150, 125, big=True)], lambda: [Foe(c, 48, 120), Foe(c, 34, 126), Foe(c, 132, 119), Foe(c, 150, 129), Foe(c, 166, 124, big=True)]][L - 1]()
    def g():
        yield from enter(c, *F, n=24); yield from s.rise(); look_about(F, c); strip.say('nobody there. only his shadow')
        if L < 2:
            gather(F, ((94, 121), (112, 127))); yield from s.gone(14, -8); strip.say('it goes where he is steered'); yield from s.steer(34, 112, 16); yield from s.steer(62, 124, 18, fray=.12)
            strip.say('let go: he drops where it lies'); yield from a_drop(c, me, s, L); yield from over(c, me, x0, 124); return
        yield from s.gone(12, -4); strip.say('it goes where he is steered'); yield from s.steer(76, 122, 18, fray=.12); strip.say('light up there: a wing comes down'); yield from a_wing(c, me, s, -1, 4)
        strip.say('it cost him breath: the shadow frays'); L > 2 and gather(F[2:], ((122, 119), (138, 129), (154, 124))); yield from s.steer(*((106, 125) if L < 3 else (74, 124)), 22 if L < 3 else 14, fray=.46)
        strip.say('let go: he drops where it lies'); yield from a_drop(c, me, s, L, wreck=4 if L < 3 else 0)
        if L > 2: strip.press('light'); strip.say('and on, on his fists'); gather(F[2:], ((126, 121), (140, 128), (154, 124))); yield from a_walk(c, me, L, 3, 14, 3); strip.let('light')
        yield from over(c, me, x0, 124)
    return film(c, g(), 230)
FLOP = [W_((-152, 14, -112, 17), (-124, 36, -160, 26), (-34, 14, -64, 17), (-50, 36, -14, 26), fly=1, chest=(-1, 2), head=(-3, 8), hn=(3, 4), hf=(4, 2), fn=(2, 5), ff=(4, 3), tail=-.6),       # nothing carries him: belly first, a wing blown up on either side
        W_((-146, 15, 172, 17), (-184, 38, -200, 30), (-112, 14, -52, 17), (-22, 34, 14, 26), chest=(3, 8), head=(9, 8), hip=(0, 6), tail=-.7)]                                               # and he lies: neck out along the grass, one wing flat behind him, the other fell open over his back
@scene(1)
def a_rule(L):                                      # the breath is out: the shadow is eaten from its tips, he falls though the key is still down
    c, me = start(L, 'a', 84, 124); s = Up(c, me); F = [Foe(c, 132, 121), Foe(c, 150, 128)]
    def g():
        yield from enter(c, *F, n=16); yield from s.rise('heavy held: up'); look_about(F, c); yield from s.gone(6, -4); strip.say('up there he has no bar: watch his shadow'); yield from s.steer(44, 114, 16, fray=.3); yield from s.steer(66, 128, 14, fray=.62)
        strip.say('its wings go first. then nothing is left'); gather(F, ((126, 120), (142, 128))); yield from s.steer(84, 124, 14, fray=1.); h = 122
        s.on = False; strip.say('out of breath: he falls, let go or not'); me.x, me.y = 84, 124; me.dir = 'right'; me.calm = False; me.shadow_ = False; me.hidden = False; n = 6
        for i in range(n): u = (i + 1) / n; q = 9 * math.sin(i * 2.2); me.m = {**me.rest, **FLOP[0], 'wf': (-124 - q, 36, -160 + q, 26), 'vf': (-50 + q, 36, -14 - q, 26), 'lift': h * (1 - u ** 1.6), 'tilt': (-26, -16, -4, 8, 14, 8)[i]}; yield
        me.m = {**me.rest, **FLOP[1]}; me.shadow_ = True; clods(c, 84, 124, 22, 5, .8); brush(c, 84, 124, 30, 1); c.thud(84, 124, 1.6); c.jolt = 4; c.stop = 2; F[0].way = (112, 122); F[0].speed = 1.6; yield from wait(3); strip.let('heavy'); yield from wait(8)
        strip.say('and lies open for half a second'); bitten(c, me, F[0]); c.hit_t = c.t; yield from wait(8); yield from me.play(Key(W_((-140, 14, 60, 22), (-119, 38, -142, 25), chest=(1, 4), head=(4, 8), hip=(0, 2), tail=-.3), 6, how='both'), Key({}, 6, how='both')); yield from over(c, me, 84, 124, left=36, ease=1)
    return film(c, g(), 150)
# b ---------------------------------------------------------------------------------------------------
FAR = lambda q, k: {**q, 'wa': k['wa'], 'wf': k['wf'], 'va': q['wa'], 'vf': q['wf']}
def b_near(c, me, L, hard=1.3, wreck=0):
    K = sky.POSES['b']; f = me.f; yield from me.play(Key(K[1], 8)); yield from swing(me, Key(K[2], 1), Key(K[3], 2, go=6, how='into')); swathe(c, [(me.x + 6 * f, me.y + 1), (me.x + 40 * f, me.y + 1), (me.x + 78 * f, me.y - 6)], L, 3, 6, 80)
    strike(c, ahead(c, 74), hard, f, 1.6, wreck); c.jolt = 2; yield from hold_(me, 3); yield from swing(me, Key(K[4], 4, go=2)); yield from me.play(Key(K[0], 6, how='both'))
def b_far(c, me, L, hard=1.3, wreck=0):
    K = sky.POSES['b']; f = me.f; yield from me.play(Key(FAR(K[1], K[0]), 7)); yield from swing(me, Key(FAR(K[2], K[0]), 1), Key({**FAR(K[3], K[0]), 'va': (4, 13, 12, 14), 'vf': (-2, 48, 38, 22)}, 2, go=5, how='into'))
    swathe(c, [(me.x + 74 * f, me.y - 12), (me.x + 40 * f, me.y - 9), (me.x + 4 * f, me.y - 9)], L, 3, 5, 74, 8); strike(c, ahead(c, 74), hard, f, 2.4, wreck); c.jolt = 2; yield from hold_(me, 4); yield from me.play(Key(K[0], 6, how='both'))
def b_turn(c, me, L, wreck=0):                      # low, right round, wings spread all the way: over his front, over his back
    K = sky.POSES['b']; f = me.f; low = W_((10, 13, 22, 14), (8, 48, 48, 22), (170, 13, 165, 14), (172, 46, 150, 22), chest=(1, 5), hip=(0, 4), grin=1); yield from me.play(Key({**K[1], 'chest': (-3, 4), 'head': (-2, 3), 'hip': (0, 4)}, 8))
    keep = sky_wing.FRONT_['b']; sky_wing.FRONT_['b'] = ((-10, 13, 24, 14), (12, 44, 46, 22)); me.m = {**me.rest, **low}; A, B = ('right', 'left') if f > 0 else ('left', 'right')
    for i, w in enumerate((A, A, 'down', 'down', B, B, 'up', 'up', A, A)):
        me.dir = w
        if i == 1: swathe(c, [(me.x + 58 * f, me.y + 3), (me.x + 24 * f, me.y + 12), (me.x - 22 * f, me.y + 12), (me.x - 60 * f, me.y + 2)], L, 3, 6, 66, 9); strike(c, [g for g in near(c, me.x + 40 * f, me.y, 34, 14) if g.stunned < 20], 1.3, f, 2.4, wreck)
        if i == 4: strike(c, [g for g in near(c, me.x - 38 * f, me.y, 34, 14) if g.stunned < 24], 1.4, -f, 2.4, wreck); c.jolt = 3
        if i == 6: swathe(c, [(me.x - 48 * f, me.y - 5), (me.x - 14 * f, me.y - 13), (me.x + 40 * f, me.y - 9)], L, 3, 4, 60, 12)
        yield
    sky_wing.FRONT_['b'] = keep; yield from me.play(Key(K[4], 4)); yield from me.play(Key(K[0], 5, how='both'))
RUN_B = W_((-4, 13, 12, 14), (3, 47, 36, 22), (-120, 13, -132, 13), (-160, 42, -186, 22), chest=(2, 3), head=(3, 2), hip=(1, 1), tail=.7, grin=1)
def b_run(c, me, L, dx, wreck=0):                   # held: the near blade down in the turf, he runs and it cuts beside him
    f = 1 if dx > 0 else -1; me.dir = 'right' if f > 0 else 'left'; yield from me.play(Key(RUN_B, 6, how='both')); n = max(8, round(abs(dx) / 4.4)); C = swathe(c, [(me.x + 20 * f, me.y + 6), (me.x + 40 * f + dx * .5, me.y + 7), (me.x + 44 * f + dx, me.y + 5)], L, n, 8, 80, 4)
    hit = set(); W0 = {k: RUN_B[k] for k in ('wa', 'wf', 'va', 'vf')}
    def go_(): yield from Dragon.go(me, dx, 0, True, lambda m, i: {**m, **W0, 'stand': 0., 'fold': 0., 'tilt': 0., 'grin': 1, 'chest': (m['chest'][0] + 2, m['chest'][1] + 2)})
    for _ in go_():
        F = [g for g in ahead(c, 50, 12) if g not in hit]; hit.update(F); strike(c, F, 1.3, f, 2.8, wreck); F and setattr(c, 'jolt', 2); yield
def glide(me, c, i, h=48, d=1, turn=0.):            # he hangs over his shadow: a slow beat, his weight goes with it, nose into the way he glides
    b = math.sin(c.t * .27); k = math.cos(c.t * .27); me.m = {**me.rest, **W_((-150 + 12 * b, 12, -170 + 16 * b, 12), (-206 + 26 * b, 46, -222 + 32 * b, 24), (-80 - 10 * b, 13, -52 - 12 * b, 14), (-30 - 24 * b, 44, -70 - 28 * b, 24), fly=1, chest=(1, -1.5 * k), head=(3, 2 + 1.5 * k), hn=(-5, 2 + b), hf=(-5, 2 - b), fn=(-3, 4), ff=(-3, 4), tail=.3 + .4 * b), 'lift': h - 4 * k, 'tilt': 11. * d - 5 * b}
def b_soar(c, me, s, x, y, n, fray=None, first=False, d=1):
    s.me.dir = 'right' if x >= s.x else 'left'; me.black = True; me.hidden = False; me.calm = False; me.shadow_ = False
    yield from s.steer(x, y, n, size=.64, fray=fray, fn=lambda i: glide(me, c, i, 50 + (74 * (1 - EASE['out'](min(1, (i + 1) / 12))) if first else 0), d if n > 9 else 0))
DIVE_B = W_((38, 13, 66, 14), (62, 42, 104, 22), (-120, 13, -130, 14), (-160, 42, -186, 22), fly=1, chest=(3, 3), head=(4, 5), hn=(-6, 2), hf=(-6, 2), fn=(-3, 5), ff=(-3, 5), tail=.8, grin=1)
def b_dive(c, me, s, L, F, x1, n=15, up=True, wreck=0, down=True, hard=1.2):       # one lane at knee height, right through: they go up behind him. up: he climbs again; down: he comes from high
    strip.tap('light'); x0 = s.x; f = 1 if x1 > x0 else -1; me.dir = 'right' if f > 0 else 'left'; me.black = False; me.shadow_ = False; m0 = dict(me.m); h0 = m0['lift'] if down else 16; hit = set(); strip.stick(f, 0); y = s.y
    for i in range(n):
        u = (i + 1) / n; a, b = min(1, u / .3), max(0, (u - .72) / .28); h = lerp(h0, 16, EASE['both'](a)) + (34 * EASE['into'](b) if up else 0); me.x = s.x = lerp(x0, x1, u); me.y = s.y; q = min(1, (i + 1) / 4)
        me.m = {k: tuple(lerp(v_, w_, q) for v_, w_ in zip(v, DIVE_B[k])) if k in DIVE_B and isinstance(v, tuple) else lerp(v, DIVE_B[k], q) if k in DIVE_B else v for k, v in m0.items()}; me.m['lift'] = h; me.m['tilt'] = (30 * math.sin(math.pi * a) if down else 0) - (24 * math.sin(math.pi * b * .6) if up else 0); s.size = .64 + .3 * (1 - (h - 16) / 34); s.head = 0 if f > 0 else 180
        if i == 3: swathe(c, [(x0 + 30 * f, y + 2), ((x0 + x1) / 2, y + 3), (x1 + 14 * f, y)], L, max(6, n - 6), 8, 80, 8 + f)
        if a >= 1 and b < .6:
            G = [g for g in F if g not in hit and not g.hidden and (me.x + 8 * f - g.x) * f > 0 and abs(g.y - y) < 10 and (g.x - x0) * f > -4]; hit.update(G); strike(c, G, .5 * hard, -f, 3.8, wreck); G and setattr(c, 'jolt', 2)
        yield
    strip.stick()
def b_low(c, me, s, n=8, dy=0):                     # at the end of a dive he whips round low, no climb: the blade never leaves the grass
    f = me.f; A, B = ('right', 'left') if f > 0 else ('left', 'right'); keep = sky_wing.FRONT_['b']; sky_wing.FRONT_['b'] = ((-10, 13, 24, 14), (12, 44, 46, 22)); y = s.y; x = s.x
    for i in range(n): u = (i + 1) / n; me.dir = A if u < .3 else 'down' if u < .75 else B; s.x = me.x = x + 8 * f * math.sin(math.pi * u); s.y = me.y = y + dy * u; me.m = {**me.rest, **DIVE_B, 'lift': 14 + 4 * math.sin(math.pi * u)}; yield
    sky_wing.FRONT_['b'] = keep
LAND_B = W_((10, 13, 24, 14), (10, 48, 50, 22), (-120, 12, -120, 12), (-150, 42, -176, 24), chest=(4, 6), head=(3, 5), hip=(2, 4), tail=1, grin=1)
def b_drop(c, me, s, L, dir='right', wreck=4):
    yield from s.fall(LAND_B, dir=dir); f = me.f; F = ahead(c, 82, 16, 12); strike(c, F, 1.6, None, 3, wreck); swathe(c, [(me.x - 18 * f, me.y + 5), (me.x + 24 * f, me.y + 5), (me.x + 76 * f, me.y + 1)], L, 3, 9, 70, 5); print_(c, me.x, me.y, 'b', L, 66, head=0 if f > 0 else 180); clods(c, me.x - 10 * f, me.y, 26, 6, 1.2); c.thud(me.x, me.y, 1.8); c.jolt = 5; c.stop = 3; yield from hold_(me, 6)
@scene(1, 2, 3)
def b_light(L):
    x0 = (74, 92, 84)[L - 1]; c, me = start(L, 'b', x0); A, B = Foe(c, x0 + 50, 124), Foe(c, x0 + 100, 129); R = [Foe(c, x0 - 52, 126)] if L > 1 else []; D = [Foe(c, x0 + 98, 122, big=True)] if L > 1 else []; E = [Foe(c, 14, 122, big=True)] if L > 2 else []
    def g():
        yield from enter(c, A, B, *R, *D, *E, n=26); strip.tap('light'); strip.say('light: the edge goes through them'); yield from b_near(c, me, L, 1.6, 4); gather((B,), ((me.x + 50, 128),)); B.speed = 1.6
        [setattr(q, 'way', (me.x + 66, 122)) or setattr(q, 'speed', .9) for q in D]; strip.tap('light'); strip.say('the far one, back the other way'); yield from b_far(c, me, L, 1.6, 4 if L < 2 else 0)
        if L < 2: yield from over(c, me, x0); return
        gather(R, ((me.x - 40, 126),)); R[0].speed = 1.4; strip.tap('light'); strip.say('one low turn: those behind him too'); yield from b_turn(c, me, L, 4)
        if L > 2: gather(E, ((me.x - 62, 124),)); late = Foe(c, me.x - 104, 128); late.way = (me.x - 80, 128); strip.press('light'); strip.say('held: the blade stays down and he runs'); yield from b_run(c, me, L, x0 - 8 - me.x, 4); strip.let('light')
        yield from over(c, me, x0)
    return film(c, g(), 230)
@scene(1, 2, 3)
def b_heavy(L):
    x0 = (54, 112, 104)[L - 1]; c, me = start(L, 'b', x0, 122); s = Up(c, me)
    F = [lambda: [Foe(c, 100, 124), Foe(c, 122, 119), Foe(c, 142, 125)], lambda: [Foe(c, 66, 124), Foe(c, 48, 119), Foe(c, 30, 125), Foe(c, 160, 122, big=True)], lambda: [Foe(c, 60, 116), Foe(c, 42, 121), Foe(c, 152, 128), Foe(c, 170, 133), Foe(c, 26, 129), Foe(c, 184, 121, big=True)]][L - 1]()
    def g():
        yield from enter(c, *F, n=24); yield from s.rise(); look_about(F, c); strip.say('gone'); yield from s.gone(10); strip.say('then he hangs high over his shadow')
        if L < 2:
            gather(F, ((92, 124), (110, 119), (128, 125))); yield from b_soar(c, me, s, 104, 122, 20, first=True); yield from b_soar(c, me, s, 160, 122, 16, fray=.1); strip.say('light up there: he dives and mows one lane'); yield from b_dive(c, me, s, L, F, 60, 15, False, 4)
            strip.let('heavy'); s.on = False; me.shadow_ = True; clods(c, me.x, me.y, 18, 4, .8); c.thud(me.x, me.y, 1.); yield from me.play(Key({**LAND_B, 'fly': 0., 'lift': 0., 'tilt': 0., 'hn': (0, 0), 'hf': (0, 0), 'fn': (0, 0), 'ff': (0, 0)}, 3, go=6, how='out')); yield from hold_(me, 3); yield from over(c, me, x0, 122); return
        yield from b_soar(c, me, s, 36, 122 if L < 3 else 119, 26, first=True); strip.say('light up there: he dives and mows one lane'); yield from b_dive(c, me, s, L, F, 146 if L < 3 else 148, 15, L < 3, 4)
        if L > 2:
            strip.say('no climb between: round, and back again'); gather(F[2:4], ((132, 129), (112, 132))); yield from b_low(c, me, s, 8, 11); yield from b_dive(c, me, s, L, F, 38, 14, True, 4, False)
        else: strip.say('up again on the other side')
        gather([F[-1]], ((146, 122),)); F[-1].speed = 1.2; yield from b_soar(c, me, s, 102, 122, 16, fray=.4); strip.say('let go: down he comes, edge first'); yield from b_drop(c, me, s, L); yield from over(c, me, x0, 122)
    return film(c, g(), 230)
# c ---------------------------------------------------------------------------------------------------
SNAP = W_((-24, 13, -34, 15), (-60, 34, -30, 32, 6, 24), (-140, 12, -20, 12), (-170, 25, -184, 23, -200, 18), stand=1., chest=(4, 2), head=(1, -3), hip=(2, -1), tail=1, fn=(4, 0), grin=1)
def run_(g): return lambda sc, t: next(g, None) and None
def loose(c, me, Q, wait_, x, y, a=0., foe=None, up=22, frm=None, hard=.6):      # one quill goes; whom it meets wears it, it sticks out of him
    def go_():
        yield from wait(wait_); f = me.f; x0, y0 = frm or (me.x + 30 * f, me.y - 2); to = (round(foe.x - 5 * f), round(foe.y)) if foe else (x, y); q = quill_out(c, x0, y0, up, to, me.level, a); q.foe = foe; Q.append(q); yield from wait(5)
        if foe and not foe.hidden:
            q.gone = True; strike(c, [foe], hard); lv = me.level; b = 28 + 20 * noise2(len(Q), 2, 3); h = min(38, foe.high + len(Q) * 7 % 24) if foe.high > 20 else foe.high + len(Q) % 3 * 2 - 1
            c.each.append(lambda sc, t: q.foe and not foe.hidden and sc.put(Cell({(i * f, j): v for (i, j), v in dart(b, lv).items()}, True), foe.x - 5 * f, foe.y, lift=foe.lift + h, shadow=False, z=2))
        elif foe: q.foe = None
    c.each.append(run_(go_()))
def c_snap(c, me, Q, at, far=False, n=7):           # one wing snaps open; at: a foe or a place in the turf for each quill
    K = sky.POSES['c']; k = K[0]; w = (lambda q: {**q, 'wa': k['wa'], 'wf': k['wf'], 'va': q['wa'], 'vf': q['wf']}) if far else dict
    yield from me.play(Key(w(K[1]), n)); yield from swing(me, Key(w(K[2]), 1), Key(w(SNAP), 2, go=3, how='into')); me.short[far] = min(6, me.short[far] + len(at))
    for i, q in enumerate(at): loose(c, me, Q, i, *((0, 0) if isinstance(q, Foe) else q), foe=q if isinstance(q, Foe) and not q.hidden else None)
    c.jolt = 1; yield from hold_(me, 5); yield from me.play(Key(k, 6, how='both'))
def c_fan(c, me, Q, at, n=9):
    K = sky.POSES['c']; yield from me.play(Key(K[1], n)); yield from swing(me, Key(K[2], 1), Key({**SNAP, 'wf': (-52, 34, -24, 32, 10, 24), 'va': (-40, 13, -50, 15), 'vf': (-84, 34, -56, 32, -26, 24), 'chest': (6, 1)}, 2, go=5, how='into')); me.short = [6, 6]
    for i, q in enumerate(at): loose(c, me, Q, i // 2, *((0, 0) if isinstance(q, Foe) else q), foe=q if isinstance(q, Foe) and not q.hidden else None, hard=1.)
    c.jolt = 2; yield from hold_(me, 7)
def c_burst(c, me, Q, R=62, last=None, gap=2, hard=1.4):    # driven in by his weight, the near ones first, one after the other: each its own bang; whom it leaves is thrown off him
    I = sorted([q for q in Q if abs((q.foe.x if q.foe else q.to[0]) - me.x) < R and not (q.gone and not q.foe)], key=lambda q: abs((q.foe.x if q.foe else q.to[0]) - me.x))
    for i, q in enumerate(I):
        f = q.foe; q.foe = None; end = i == len(I) - 1
        if f and not f.hidden: q.to = (round(f.x), round(f.y)); burst(c, q, me.level, i); strike(c, [f], hard, up=2.6, wreck=0 if any(p.foe is f for p in I[i + 1:]) or last is not None and f in last else 4)
        elif not f: q.deep += 3; burst(c, q, me.level, i); strike(c, [g for g in near(c, *q.to, 15, 9) if g.stunned < 24], .8, up=1.6)
        c.jolt = 3; yield from wait(gap + (end or i % 2))
    for q in I: Q.remove(q)
def c_under(Q, c):                                  # what stuck too far off is lost: it goes under
    def d(sc, t):
        for j, q in enumerate(Q): q.deep += .9 if t - t0 > j else 0; q.gone = q.gone or q.deep > 19 or t > c.END - 3
    t0 = c.t; c.each.append(d)
class Cross:
    """c up there: small and black, high over his shadow, and he grows as he sinks"""
    def __init__(s, c, me, up): s.c, s.me, s.up, s.on, s.h, s.z = c, me, up, False, 98., .44; c.each.append(s.draw)
    def draw(s, sc, t): s.on and sc.put(Cell(above('c', s.z, s.up.head if abs(s.up.head) > 8 else -24, .8 * math.sin(t * .3), s.me.level), True), s.up.x, s.up.y, lift=s.h, shadow=False, z=5)
    def come(s, n=4):
        for i in range(n): s.h = 98 - 4 * i; s.z = .46 + .07 * i; yield
        s.on = False
def rain(c, me, s, Q, F, at, far):                  # two at a time out of the cross
    strip.tap('light')
    for i, (dx, dy) in enumerate(at):
        foe = min((f for f in F if not f.hidden), key=lambda f: abs(f.x - s.x - dx) + abs(f.y - s.y - dy), default=None); on = foe and i % 2 == 0 and abs(foe.x - s.x - dx) < 14
        loose(c, me, Q, i // 2 * 3, round(s.x + dx), round(s.y + dy), foe=foe if on else None, up=far.h - 6, frm=(s.x + dx * .3, s.y + dy))
UP_C = W_((-122, 12, -104, 13), (-126, 34, -146, 32, -166, 24), (-104, 13, -80, 14), (-96, 33, -72, 30, -50, 22), stand=1., chest=(1, 4), head=(1, 1), hip=(0, 4), tail=.3, grin=1)
DOWN_C = W_((-128, 16, -192, 17), (-220, 34, -244, 30, -268, 22), (-50, 16, 8, 17), (38, 36, 60, 31, 82, 23), stand=1., chest=(3, 5), head=(3, 2), hip=(1, 5), tail=1, grin=1)
RISE_C = [Key({**DOWN_C, 'wa': (-122, 16, -178, 17), 'wf': (-214, 34, -240, 30, -264, 22), 'va': (-58, 16, -4, 17), 'vf': (32, 36, 56, 31, 80, 23), 'chest': (0, 1), 'head': (-1, -2), 'hip': (0, 2), 'tail': .4}, 9, how='both'),
          Key(W_((-120, 14, -140, 15), (-166, 36, -190, 32, -214, 24), (-72, 14, -40, 15), (-20, 35, 6, 31, 34, 23), stand=1., chest=(-3, -5), head=(-2, -7), hip=(-1, 0), tail=.7, grin=1), 8, how='both')]      # he stands up over them, breast and head first, the wings come out of the turf
def c_drop(c, me, s, L, far, dir='right'):          # he lands beside them, both wings go down flat to both sides
    yield from far.come(); me.short = [4, 4]; yield from s.fall(UP_C, high=78, n=5, dir=dir); f = me.f; clods(c, s.x, s.y, 14, 3, .7, 5); c.thud(s.x, s.y, .9); c.jolt = 2; yield
    yield from swing(me, Key(DOWN_C, 2, how='into')); G = near(c, s.x, s.y, 46, 14); strike(c, G, .5, up=1.6); print_(c, s.x, s.y, 'c', L, 60, head=0 if f > 0 else 180); brush(c, s.x, s.y, 46, L)
    for q in (-1, 1): clods(c, s.x + 36 * q, s.y + 2, 12, 2 + L // 2, .9, 4 + q)
    c.thud(s.x, s.y, 1.8); c.jolt = 5; c.stop = 3; yield from hold_(me, 5)
def c_rise(c, me, Q, *a, **k):                      # they burst while he gets up
    b, r_ = c_burst(c, me, Q, *a, **k), me.play(*RISE_C); go = [b, r_]
    while go: go = [g for g in go if next(g, go) is not go]; yield
def c_coat(c, me, n=20):                            # held: wings shut before him, the whole coat up: who touches it is stuck
    yield from me.play(Key(W_((-150, 12, -26, 12), (-172, 27, -188, 24, -206, 18), (-118, 12, -48, 13), (-128, 25, -150, 24, -172, 19), stand=1., chest=(-1, 4), head=(-2, 4), hip=(0, 3), tail=.2, grin=1), 6, how='both')); me.short = [0, 0]
    for i in range(n):
        me.m['stand'] = 1. + .12 * math.sin(i * .9)
        for g in [g for g in near(c, me.x, me.y, 34, 12) if g.stunned <= 0]: strike(c, [g], 1.5, up=2.2, wreck=4 if g.hits > 1 or not g.big else 0); me.struck(-1 if g.x > me.x else 1, .4); burst(c, types_(to=(round(g.x), round(g.y)), gone=0), me.level, i)
        yield
@scene(1, 2, 3)
def c_light(L):
    x0 = (52, 46, 84)[L - 1]; c, me = start(L, 'c', x0); A, B = Foe(c, x0 + 66, 122), Foe(c, x0 + 82, 130); C = Foe(c, x0 + 100, 125, big=True) if L > 1 else None; Q = []; N = [Foe(c, 14, 124), Foe(c, -2, 129)] if L > 2 else []
    def g():
        yield from enter(c, *[f for f in (A, B, C, *N) if f], n=26); gather([f for f in (A, B, C) if f], ((x0 + 60, 122), (x0 + 76, 130), (x0 + 92, 125)))
        for f in (A, B, C): f and setattr(f, 'speed', .4)
        strip.tap('light'); strip.say('light: a wing snaps open, ' + ('two' if L < 2 else 'three') + ' quills go'); yield from c_snap(c, me, Q, (A, (x0 + 66, 116), B)[:1 + L])
        if L > 1: strip.tap('light'); strip.say('the other wing'); yield from c_snap(c, me, Q, (C, (x0 + 100, 133), (x0 + 78, 117)), True, 6)
        strip.tap('light'); strip.say('both: a fan. what sticks, stays out there'); yield from c_fan(c, me, Q, (A, B, C, (x0 + 112, 118), (x0 + 92, 112), (x0 + 106, 136)) if L > 1 else (A, B, (x0 + 84, 118), (x0 + 74, 134)))
        if L > 2:
            for f in N: f.way = (me.x, f.y); f.speed = 2.6
            C.way = (me.x + 26, 125); C.speed = 1.6; A.way = B.way = (150, 126); strip.press('light'); strip.say('held: the coat stands up. touch it'); yield from c_coat(c, me, 26); strip.let('light')
        c_under(Q, c); yield from over(c, me, x0)
    return film(c, g(), 230)
@scene(1, 2, 3)
def c_heavy(L):
    x0 = (64, 96, 98)[L - 1]; c, me = start(L, 'c', x0, 122); s = Up(c, me); Q = []; far = Cross(c, me, s)
    F = [lambda: [Foe(c, 126, 119), Foe(c, 144, 127)], lambda: [Foe(c, 138, 118), Foe(c, 154, 126), Foe(c, 170, 119, big=True)], lambda: [Foe(c, 50, 118), Foe(c, 32, 126), Foe(c, 144, 118), Foe(c, 158, 127), Foe(c, 174, 120, big=True)]][L - 1]()
    def g():
        yield from enter(c, *F, n=24)
        if L < 2: strip.tap('light'); strip.say('first a light: two quills stick'); [setattr(f, 'speed', .5) for f in F]; gather(F, ((108, 119), (124, 127))); yield from c_snap(c, me, Q, (F[0], (104, 128)))
        yield from s.rise('heavy held: off the ground'); look_about(F, c); strip.say('gone. then a black cross, far up'); yield from s.gone(8); far.on = True
        if L < 2:
            gather(F[1:], ((108, 129),)); yield from s.steer(48, 114, 14); yield from s.steer(68, 122, 14, fray=.12); strip.say('let go: beside them, and both burst'); yield from c_drop(c, me, s, L, far); yield from c_rise(c, me, Q, gap=3)
        elif L < 3:
            gather(F, ((128, 118), (142, 126), (156, 119))); yield from s.steer(136, 121, 20, fray=.1); strip.say('light up there: quills rain about his shadow'); rain(c, me, s, Q, F, ((-10, -4), (8, 6), (6, 5), (-24, 8)), far); yield from s.steer(140, 121, 13, fray=.2)
            rain(c, me, s, Q, F, ((16, -3), (-8, -7), (-10, 1), (24, 9)), far); yield from s.steer(140, 121, 13, fray=.3); yield from s.steer(100, 122, 12, fray=.4); strip.say('let go: he lands beside them, one by one they burst'); yield from c_drop(c, me, s, L, far); yield from c_rise(c, me, Q)
        else:
            gather(F, ((60, 118), (44, 126), (136, 118), (150, 127), (164, 120))); yield from s.steer(54, 121, 14, fray=.1); strip.say('light up there: quills rain, here and there'); rain(c, me, s, Q, F, ((6, -3), (-14, 8), (-10, 5), (14, 6)), far); yield from s.steer(58, 121, 10, fray=.16)
            yield from s.steer(146, 121, 18, fray=.24); rain(c, me, s, Q, F, ((-10, -3), (12, 8), (4, 6), (-20, 7), (18, -1), (-4, -8)), far); yield from s.steer(146, 121, 14, fray=.34); yield from s.steer(100, 122, 12, fray=.42)
            strip.say('let go: he lands between, both sides burst'); yield from c_drop(c, me, s, L, far); yield from c_rise(c, me, Q, 90, gap=1)
        c_under(Q, c); yield from over(c, me, x0, 122, left=30, ease=9)
    return film(c, g(), 230)
