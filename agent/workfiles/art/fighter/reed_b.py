# reed_b.py: set b, Shot From Himself. coiled low over both feet, then off: knee, heels, shoulder, flat ahead, down on it. every landing presses the turf deeper, the next bound goes further
from reed_a import *
def coil(c, me, deep=1, n=5, go=0): pressed(c, me.x + go * me.f, me.y + 1, 7 + 3 * deep); yield from me.play(Key(Q['start'].but(hip=(-3, -8 + min(2, deep * .6))), n, go, 'both', lift=0))
def bound(c, me, name, kw=None, deep=1, n=5, who=None, far=46, lift=5, stop=1, size=.7, down=True):     # one bound: off the dent, the limb ahead, down into the next coil
    yield from coil(c, me, deep, n); leaves_ground(c, me); j = dict(bound='k', heels='N', ram='s')[name]; lift = dict(bound=1, ram=1).get(name, lift); m = 3 if deep < 3 else 4
    yield from hits(c, me, Q[name], j, kw or dict(vx=2.6 + deep * .3, up=1.6, stun=34, spin=0), who=who, lo=6, hi=far, lift=lift, n=m, how='line', ang=10, size=size, stop=stop, hold=3, w=.8, bow=4 + 2 * deep)
    if down: yield from me.play(Key(Q['stride'], 4, 2, 'into', 'n', lift=0)); c.dust(me.x - 8 * me.f, me.y, 4 + deep, -me.f); c.dust(me.x + 8 * me.f, me.y, 4 + deep, me.f)
def spring(c, me, s, n):                                 # the air behind him is pressed together like a leaf of steel: it stands bent from his heels to his nape
    t0 = c.t; h = (0, 34, 50, 66)[s]; r = (0, 21, 25, 29)[s]; done = {}
    def d(sc, t):
        k = t - t0
        if k >= n: return
        i = k // 4 % 3; q = done.setdefault(i, Cell({(a * me.f, b): v for (a, b), v in wind(ring(-100 - h, -100 + h, r, (0, -16)), (0, 3, 4.5, 6)[s], me.level, .05, 1, 0, 3 + i * 2, 1, CLAWS[:1], 0, .8).items()}, True)); sc.put(q, me.x, me.y, shadow=False, z=-.8)
    c.each.append(d)
def loaded(c, me, stages, each=11, key='light'):         # held: he sinks into the turf stage by stage, trembling
    keys.press(key, stages); me.held = key
    for i in range(stages):
        yield from me.play(Key(Q['start'].but(hip=(-3 - i, -8.5 + i), feet=((-15 - i, 0), (9 + i, 0))), 5, 0, 'both')); keys.stage(i + 1); pressed(c, me.x - 2 * me.f, me.y + 1, 10 + 5 * i); spring(c, me, i + 1, each); c.dust(me.x - 15 * me.f, me.y, 3 + i, -me.f); me.tremble = i > 0
        for _ in range(each - 5 if i < stages - 1 else each): yield
    me.tremble = 0
def shot(me, w): return max(12, abs(w.x - me.x) - 43)      # how far he flies so that his fist stops in it
def past(me, w): return abs(w.x - me.x) + 32              # how far he flies so that he lands behind it
def arrow(c, me, dist, kw=None, most=2, n=7, up=3, low=0, ends='draw2'):      # off, flat ahead: his fist parts the air, it lies torn round him; whom he goes through flies up behind him, on the frame his fist is there
    leaves_ground(c, me); f = me.f; p0 = as_bow(me.p); x0 = me.x; seen = []; me.smear = 'n'; me.calm = False; c.dust(x0 - 10 * f, me.y, 9, -f); me.got = seen; A = Q['arrow'] if not low else Q['arrow'].but(near=(25, -21 + low), hip=(-5, -14 + low * .4))
    for k in range(n):
        t = EASE['out']((k + 1) / n) * .35 + .65 * (k + 1) / n; me.p = p0.mix(A, min(1, .6 + k * .4)); me.x = x0 + dist * t * f; me.lift = up
        film(c, me.x + f * 34, me.y, [lambda k=k: shaft(k, me.level, 34 + 6 * me.level, 10 + me.level, 3)], up + 20 - low, f, 1, -.6)
        for w in alive(c):
            if w not in seen and len(seen) < most and abs(w.y - me.y) < 14 and (w.x - x0) * f > 0 and (w.x - me.x) * f - w.w < (28 if ends == 'stride' else 31): seen.append(w); struck(c, me, w, kw or dict(vx=1.4, up=4.6, stun=50, spin=13), 0, .8, (w.x - f * w.w * .8, w.y, 9) if low else None); c.stop = 1
        yield
    yield from me.play(Key(Q[ends], 4, 9, 'out', 'n', lift=0)); film(c, me.x - 4 * f, me.y, [furrow(16, 0), furrow(16, 1)], 0, f, (18, 8), 0, True); c.dust(me.x + 10 * f, me.y, 7, f); yield from me.play(Key(Q['draw1' if ends == 'stride' else 'draw2'], 5 if ends == 'stride' else 4, 2)); me.smear = ''
def tread(c, me, w, top=30, n=6, kw=None, kill=True, size=.8, wide=0, clear=0):   # up, and down on it with both heels
    if me.lift < 2: yield from coil(c, me, 1, 5); leaves_ground(c, me)
    x = me.x; me.dir = 'right' if w.x >= me.x - 2 else 'left'; h = w.high * 2 - 5; P_ = way(me, [Q['rise']], 'F', abs(w.x - x) * .6, top); yield from me.play(Key(Q['rise'], n, abs(w.x - x) * .6, 'out', 'n', lift=top)); sheet(c, me, way(me, [Q['tread']], 'F', abs(w.x - me.x), h, -2), 3, .8)
    yield from me.play(Key(Q['tread'], 3, abs(w.x - me.x), 'into', 'n', lift=h)); w.hit(**{**dict(vx=0, up=0, stun=30, size=.6), **(kw or {})}); w.flash = 1; land(c, w.x, w.y, w.high * 2, 90, me.level, size); c.stop = 2; c.go(squashed(c, w)); pressed(c, w.x, w.y + 1, 12 + wide); yield from me.play(Key(Q['tread'].but(hip=(-3, -9)), 3))
    if kill: c.go(flown(c, w, 5, clear))
def off(c, me, go=26, top=26): yield from me.play(Key(Q['rise'], 5, go * .5, 'out', 'n', lift=max(top, me.lift + 5)), Key(Q['start'], 6, go * .5, 'into', 'n', lift=0)); c.thud(me.x, me.y, .5); pressed(c, me.x, me.y + 1, 12)
def shot_up(c, me, turns, top=36, key='heavy', x=None):  # up out of the turf, turning, drawn; he hangs there drawn like a bow; then down where the stick points
    keys.let(key); leaves_ground(c, me); film(c, me.x, me.y, [lambda k=k: rift(k, 1, 4) for k in range(6)], 0, 1, 2, -.7, inked=True); l0 = me.lift; N = turns * 4 * 2; views = ('right', 'down', 'left', 'up'); x0 = me.x; me.calm = False; me.smear = 'n'; p0 = as_bow(me.p)
    for k in range(N):
        t = EASE['out']((k + 1) / N); v = views[(k // 2 + 1) % 4]; r = Q[{'right': 'turn1', 'down': 'turn2', 'left': 'turn3', 'up': 'turn4'}[v]]; r = r.but(feet=((-5, 3), (5, 0)), hip=(0, -12)); me.p = r if k > 1 else p0.mix(r, .6); me.lift = top * t
        if k % 2 == 0 and k < N - 2: a, b = whirl(90 * (k // 2 + 1) % 360, me.level, 200, .1 + .3 * k / N, 22); film(c, me.x, me.y, [{**a, **b}], me.lift - 6, me.f, 2, -.7, inked=True)
        yield
    me.smear = ''
def dive(c, me, x, size=1, most=9, kw=None, r=34, big=1.0): # down on both heels, the turf bursts open under him
    me.dir = 'right' if x >= me.x else 'left'; g = abs(x - me.x); sheet(c, me, way(me, [Q['tread']], 'F', g, 0, 0), 4, 1.3, claws=CLAWS); yield from me.play(Key(Q['tread'], 4, g, 'into', 'n', lift=0))
    l = me.level; film(c, me.x, me.y + 3, [lambda k=k: rift(k, l) for k in range(6)], 0, 1, (1, 3, 4, 2, 2, 2), -.7, inked=True); pressed(c, me.x, me.y + 1, 18 + 4 * l); film(c, me.x, me.y, [lambda k=k: burst(k, -90, l, .9 * big) for k in (0, 1, 2)], 4, 1, (1, 3, 3), -.6); c.thud(me.x, me.y, .8 + .15 * l); c.stop = 2 + (l == 3)
    me.got = [w for w in alive(c) if abs(w.x - me.x) < r + w.w]
    for w in me.got:
        s = 1 if w.x >= me.x else -1; w.hit(**{**dict(vx=2.4 * s, up=4.4, stun=50, spin=11 * s, size=.6), **(kw or {})}); w.flash = 1; land(c, w.x - s * w.w * .8, w.y, 5, -50, l, .42, s)
    yield from me.play(Key(Q['start'], 3, 0, 'out', 'n'), Key(Q['start'], 9))
def thrown(c, me, d=34):                                 # struck out of the air: thrown back upright, he comes down on both feet and slides
    land(c, me.x + me.f * 14, me.y, me.lift + 18, 180, 1, .8, me.f); c.stop = 2; yield from me.play(Key(Q['rise'].but(near=(6, -24), far=(13, -22), a=(12, 16), elbow=(1, 1)), 6, -d * .55, 'out', 'n', lift=16), Key(Q['start'], 5, -d * .3, 'into', 'n', lift=0)); film(c, me.x + 12 * me.f, me.y, [furrow(14, 0), furrow(14, 1)], 0, me.f, (22, 8), 0, True); c.thud(me.x, me.y, .4); yield from me.play(Key(Q['start'], 5, -d * .15, 'out', 'n'))
