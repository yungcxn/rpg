# reed_moves.py: the poses of The Drawn Bow and what his blows need; the scenes that string them: reed.py. his head is up and his eyes ahead in every one
from reed_gear import *
PALM = ('palm', 'palm')
Q = dict(                                               # near is the drawn fist, far the one ahead
    stance=Bow((0, -11), (2, 4), (-6, -11), (14, -20), ((-7, 0), (6, 0)), 0, 10),
    # a: an archer's draw, three depths: the lunge longer and lower, the fist further back, the chest opener, the horn more bent
    draw1=Bow((0, -10), (4, 6), (-3, -19), (18, -23), ((-11, 0), (8, 0)), 0, 10, bent=.35, elbow=((-12, -20), 1), trunk='down'),
    draw2=Bow((-1, -8), (6, 4), (-11, -20), (20, -21), ((-15, 0), (11, 0)), 0, 10, bent=.65, elbow=((-18, -17), 1), trunk='down', front=(0, 1, 1, 0)),
    draw3=Bow((-2, -6), (8, 2), (-12, -18), (20, -18), ((-18, 0), (13, 0)), 0, 10, bent=1, elbow=((-19, -15), 1), trunk='down', front=(0, 1, 1, 0)),
    low=Bow((-3, -5), (40, 52), (-9, -13), (22, -12), ((-18, 0), (13, 0)), 0, 10, bent=1, elbow=((-15, -10), 1), trunk='down', front=(0, 1, 1, 0), tail=-92, tilt=-54),
    loose=Bow((3, -10), (38, 44), (28, -17), (-3, -14), ((-13, 0), (13, 0)), 4, 13, bent=0, tail=-90),
    whip=Bow((-4, -12), (10, 52), (21, -17), (-6, -17), ((-5, 0), (5, 0)), 8, 13, bent=0),
    heel=Bow((-3, -13.5), (-10, -16), (-12, -19), (-2, -18), ((-21, -14), (4, 0)), 0, 10, view='left', trunk='left', tail=70, knee=(1, -1), bent=.3, elbow=((-5, -14), (4, -15))),
    wheel=Bow((1, -14), (-8, -2), (-15, -19), (9, -26), ((23, -23), (-2, 0)), 0, 11, tail=-95, knee=(-1, 1), bent=.2),
    skyward=Bow((0, -15), (-8, 0), (-17, -20), (-9, -29), ((13, -36), (-2, 0)), 0, 11, tail=-95, knee=(-1, 1), bent=.2, front=(0, 0, 1, 0)),
    turn1=Bow((0, -9), (4, 4), (-19, -15), (19, -19), ((-13, 0), (11, 0)), 0, 10, bent=.6, trunk='down'),
    turn2=Bow((0, -9), (-6, -4), (-19, -12), (18, -20), ((-12, 0), (11, 1)), 0, 10, view='down', bent=.4),
    turn3=Bow((0, -9), (-4, -4), (19, -15), (-19, -19), ((13, 0), (-11, 0)), 0, 10, view='left', bent=.6, trunk='down', tail=82, knee=(1, 1), elbow=(-1, -1)),
    turn4=Bow((0, -9), (6, 4), (-19, -19), (19, -19), ((-13, 1), (13, 0)), 0, 10, view='right', trunk='up', bent=.4),
    away=Bow((0, -11), (-4, -6), (-15, -19), (17, -19), ((-11, 1), (11, 0)), 0, 10, view='left', trunk='up', bent=.4, tail=70),
    palms=Bow((4, -10), (22, 28), (23, -13), (22, -20), ((-15, 0), (12, 0)), 0, 12, tail=-90, bent=0, hands=PALM),
    lifts=Bow((0, -12), (4, 8), (-10, -33), (10, -36), ((-10, 0), (8, 0)), -4, 12, tail=-40, bent=.6, hands=PALM, front=(0, 0, 1, 0), elbow=((-12, -25), 1)),
    pulls=Bow((5, -10), (26, 34), (-13, -15), (24, -13), ((-15, 0), (12, 0)), 0, 12, tail=-95, bent=0, hands=('fist', 'palm')),
    elbow=Bow((4, -10), (16, 16), (5, -18), (-9, -15), ((-15, 0), (12, 0)), 0, 10, bent=.1, elbow=((15, -18), 1), tail=-90),
    fold=Bow((1, -10), (10, 10), (-2, -15), (13, -18), ((-13, 0), (10, 0)), 0, 10, bent=.2, elbow=((-10, -16), 1)),
    raised=Bow((1, -13), (4, 6), (-13, -20), (12, -25), ((7, -8), (-3, 0)), 0, 11, bent=.4, knee=((11, -17), 1), front=(0, 0, 1, 0)),
    shoved=Bow((-3, -10), (4, 8), (4, -17), (9, -15), ((-15, 0), (9, 0)), 0, 11, bent=.4, tail=80),
    # b: coiled low over both feet, fists drawn back, head up; off, knee, both heels, flat, down on it
    start=Bow((-3, -8), (34, 22), (-16, -13), (-10, -20), ((-15, 0), (9, 0)), 0, 11, tail=-80, bent=.9, elbow=((-15, -20), 1)),
    slip=Bow((1, -8), (36, 30), (-12, -17), (21, -18), ((-18, -1), (13, 0)), 2, 11, tail=-92, bent=.8, elbow=((-14, -19), 1)),
    ready=Bow((-2, -9), (22, 18), (-13, -16), (12, -21), ((-12, 0), (8, 0)), 0, 10, tail=-75, bent=.6, elbow=((-14, -20), 1)),
    ram=Bow((1, -11), (56, 50), (-13, -16), (-7, -10), ((-15, -3), (-4, -1)), 6, 12, True, tail=-92, bent=.1, size=.7),
    rise=Bow((0, -17), (4, 6), (-9, -18), (9, -26), ((-3, -4), (4, -8)), 0, 11, tail=-10, bent=.5, size=.8, elbow=((-13, -23), 1)),
    bound=Bow((-2, -20), (26, 34), (-12, -27), (14, -28), ((4, -8), (-17, -10)), 6, 11, True, knee=((11, -18), -1), tail=-95, bent=.3, size=.7),
    heels=Bow((-3, -24), (14, 22), (-15, -31), (10, -37), ((15, -13), (14, -9)), 4, 11, True, tail=-60, bent=.3, size=.6, front=(0, 1, 1, 1)),
    arrow=Bow((-5, -14), (68, 58), (25, -21), (9, -17), ((-20, -6), (4, -6)), 2, 13, True, knee=(-1, (6, -13)), elbow=(1, 1), tail=-88, bent=0, size=.6),
    tread=Bow((-3, -10), (24, 30), (-15, -13), (-11, -20), ((-4, 0), (8, 0)), 0, 11, tail=-10, bent=.8, size=.8, knee=((4, -8), (12, -8)), elbow=((-10, -20), (-6, -19))),
    stride=Bow((1, -11), (18, 14), (-10, -16), (12, -19), ((-12, 0), (9, 0)), 0, 11, tail=-85, bent=.4),
)
JOINT = dict(n=lambda m: m.handat[0], e=lambda m: m.elbow[0], N=lambda m: m.footat[0], b=lambda m: (m.head[0] + 5, m.head[1] - 1), k=lambda m: m.kneeat[0], s=lambda m: m.on_spine(.8, 5), F=lambda m: m.footat[1])
def film(c, x, y, seq, up=0, f=1, per=2, z=4, flat_=False, inked=False, wait=0):     # drawn things one after another, each per frames (one number or one each)
    t0 = c.t + wait; per = per if isinstance(per, tuple) else (per,) * len(seq); at = [i for i, n in enumerate(per) for _ in range(n)]; done = {}
    def d(sc, t):
        k = t - t0
        if not 0 <= k < len(at): return
        i = at[k]
        if i not in done: q = seq[i]() if callable(seq[i]) else seq[i]; q = {(a * f, b): v for (a, b), v in q.items()}; done[i] = Cell(q if flat_ or inked else ink(q), True)
        sc.flat(done[i], x, y) if flat_ else sc.put(done[i], x, y, lift=up, shadow=False, z=z)
    c.each.append(d)
def way(me, poses, j, go, l1, bow=0):                   # where that limb goes from here through those poses, seen from where he is now
    A = me.p; out = []; N = len(poses)
    for i in range(3 * N + 1):
        u = i / 3; n = min(N - 1, int(u)); t = u - n; T = i / (3 * N); q = JOINT[j](Body(me.look, ([A] + poses)[n].mix(poses[n], t))); out.append((q[0] + go * T, q[1] - lerp(me.lift, l1, T) - bow * math.sin(T * math.pi)))
    return out
def sheet(c, me, P, n=2, w=1.0, z=-1, seed=None, claws=None, lo=0):      # one torn sheet along that way: its lip is on the limb at every frame; then it is eaten from the tail
    l = me.level; W = {1: 4, 2: 7, 3: 10}[l] * w; seed = seed or c.t % 7 + 1; side = 1 if P[-1][0] > P[0][0] else -1
    S = [(lo, .97 if n < 3 else (i + 1) / n, 0) for i in range(n)] + [(lerp(q, 1, lo), 1, e) for q, e in ((.06, .12), (.2, .3), (.4, .5), (.55, .7))]
    film(c, me.x, me.y, [lambda q=q: wind(P, W, l, q[0], q[1], q[2], seed, side, claws or CLAWS[:l]) for q in S], 0, me.f, 1 if l == 1 else (1,) * n + (1, 2, 2, 1), z, inked=True)
def land(c, x, y, up, ang, level, size=.8, f=1):      # the burst stands behind the foe, only a white fleck on the place of contact lies over it
    film(c, x, y, [lambda k=k: burst(k, ang, level, size) for k in (0, 1, 2)], up, f, (1, 3, 3), -.5); film(c, x, y, [burst(0, 0, 1, .45)], up, f, 2, 6)
def pressed(c, x, y, l=17): film(c, x, y, [dent(1, l), dent(2, l)], 0, 1, (14, 22), 0, True)
def leaves_ground(c, me): film(c, me.x, me.y, [clods(k, me.level) for k in range(8)], 0, 1, 1, .2); pressed(c, me.x, me.y + 1, 9)
def alive(c): return [f for f in c.foes if not f.hidden]
def struck(c, me, w, kw, ang=0, size=.8, at=None):
    s = 1 if w.x >= me.x else -1; k = dict(kw); k['vx'] = k.get('vx', 1.5) * s; k['spin'] = k.get('spin', 0) * s; w.hit(**{**dict(size=.6), **k}); w.flash = 1; land(c, *(at or (w.x - s * w.w * .7, w.y, w.lift + w.high)), ang, me.level, size, s)
def hits(c, me, pose, j, kw=None, who=None, lo=-6, hi=22, mid=(), ang=0, size=.8, stop=2, hold=5, lift=None, reach=12, n=2, w=1.0, z=-1, how='snap', bow=0, tail=0):
    """one blow: from the pose he is in through mid to pose, limb j goes to the nearest foe, the sheet of wind along its way; the contact frame, held a px further. gives whom it met"""
    q = who if who is not None else [f for f in alive(c) if abs(f.y - me.y) < 14]; m = JOINT[j](Body(me.look, pose)); side = 1 if m[0] >= 0 else -1; q = [f for f in q if (f.x - me.x) * me.f * side > 0 and not f.hidden]; l1 = me.lift if lift is None else lift
    g = min(((f.x - me.x) * me.f - side * f.w * 1.15 - m[0] for f in q), key=abs) if q else 8; g = max(lo, min(hi, g)); N = len(mid) + 1; poses = [*mid, pose]
    sheet(c, me, way(me, poses, j, g, l1, bow), n * N, w, z, lo=tail); l0 = me.lift
    for i, p in enumerate(poses): yield from me.play(Key(p, n, g / N, 'line' if N > 1 and i < N - 1 else how, 'n', lift=lerp(l0, l1, (i + 1) / N)))
    x = me.x + me.f * m[0]; got = [f for f in q if abs(f.x - x) <= f.w * 1.3 + reach]
    for f in got: struck(c, me, f, kw or {}, ang, size)
    if got: c.stop = stop
    me.got = got; yield from me.play(Key(pose, 1, side), Key(pose.but(hip=(pose.hip[0], pose.hip[1] + .5)), hold))
def room(c, me, want=36, most=12, side=1):              # how far he draws back so that the next foe is at arm's length
    q = [(f.x - me.x) * me.f * side for f in alive(c) if (f.x - me.x) * me.f * side > 0 and abs(f.y - me.y) < 14 and abs(f.lift - me.lift) < 14]; return -side * max(0, min(most, want + 0 - min(q))) if q else 0
def shoved(c, me, d=18):                                # struck: shoved back over the grass on planted feet, both fists at his chest, his head up; at once back in the lunge
    land(c, me.x + me.f * 16, me.y, 18, 180, 1, .8, me.f); film(c, me.x + 6 * me.f, me.y, [furrow(d, 0), furrow(d, 1)], 0, me.f, (24, 10), 0, True); c.stop = 2; c.dust(me.x - 14 * me.f, me.y, 7, -me.f)
    yield from me.play(Key(Q['shoved'], 1, 0, 'out', 'n'), Key(Q['shoved'], 2, -d * .6, 'out', 'n'), Key(Q['shoved'], 2, -d * .2, 'line', 'n'), Key(Q['draw1'], 3, -d * .2, 'out', 'n'))
def pivot(me, n=3, view='turn2'):                       # round on his feet; away: his back to it, his eyes on it
    yield from me.play(Key(Q[view], n, 0, 'both')); me.dir = 'right' if me.dir == 'left' else 'left'
    if view == 'away': me.p = Q['turn4']
def squashed(c, w, to=.62, back=1.0, n=8):
    for i in range(n): w.sq = lerp(to, back, EASE['out'](max(0, i - 1) / (n - 2))); yield
    w.sq = back
def slain(c, w, power=1.6, way=0):                     # it breaks; its pieces are gone before the clip begins again. way: they fly to that side, out of his next step
    if w.hidden: return
    w.over = []; w.stunned = 0; n = len(c.pieces); shatter(c, w, 4, power * .75, None, 1.9, 9, 3, 0)
    for p in c.pieces[n:]: p.vx, p.vy = (way * (1.6 + abs(p.vx)), p.vy * .5 - .5) if way else (p.vx * .8, p.vy)
    c.burst('ember', w.x, w.y, w.high + w.lift, 9, 2.2, lift=1.5, life=20); c.rags(w.x, w.y, w.high + w.lift); w.hidden = True; c.foes.remove(w) if w in c.foes else None
def butt(c, w, me, n=16, over=False, go=5):                  # the big one: draws back, then its whole head comes; a script beside his. over: it throws itself, the horn goes over him who lies low
    s = -1 if w.x > me.x else 1; w.held_ = True; w.dir = 'left' if s < 0 else 'right'
    for i in range(n): w.lean = -s * .3 * EASE['out']((i + 1) / n); w.shake = i > n - 5; w.vu, w.lift = (3.1, .1) if over and i == n - 6 else (w.vu, w.lift); yield
    w.shake = False; x = w.x
    for i in range(3): w.lean = s * .4; w.x = x + s * (7 if over else go) * (i + 1); yield
    None if over else c.thud(w.x + s * 12, w.y, .7)
    for i in range(12): w.lean *= .8; w.x -= s * .6; yield
    w.lean = 0; w.held_ = False
class Drawn(Reed):                                      # the man of the clips: his smears are the drawn sheets; between two blows he stays in the style's stance
    def swept(s, keep=4): return {}
    def dash(s, dx=40, n=8):                            # the slip: the lunge itself, long and low over the grass, his head up
        s.solid = False; s.c.dust(s.x, s.y, 7, s.f); yield from s.play(Key(Q['draw1'], 3, 0, 'both', 'n'), Key(Q['slip'], n, abs(dx), 'out', 'n'), Key(Q['draw1'], 4, 0, 'both')); s.solid = True; s.c.dust(s.x + 10 * s.f, s.y, 5, -s.f)
    held = None
    def spent(s): (keys.press(s.held, 0), keys.let(s.held)) if s.held else None; s.held = None      # the strip's stage boxes go out when the deed is over
    def home(s, n=10): s.spent(); s.rest = Q['stance']; yield from s.settle(n)
    def ready(s, n, pose=None):
        s.spent() if pose is None else None; s.calm = False; g = pose or s.guard; p0 = as_bow(s.p)
        for i in range(n):
            u = .5 + .5 * math.sin(s.c.t * .3); q = g.but(hip=(g.hip[0], g.hip[1] + .9 * u)); s.p = p0.mix(q, min(1, (i + 1) / 5)); yield
def fallen(c, w, wait=0, power=1.4):                    # a script: once it is down again it breaks
    for _ in range(wait): yield
    while w.lift > 0 or w.vu > 0: yield
    slain(c, w, power)
def flown(c, w, n, way=0):                              # it breaks after n frames, wherever it is
    for _ in range(n): yield
    slain(c, w, way=way)
def breaks(c, w, n, way=0):                             # it breaks n frames after the next blow it takes
    h = w.hits
    def go():
        while w.hits == h: yield
        yield from flown(c, w, n, way)
    return go()
def loose_air(c, me, dist, kw, v=9, most=2, l=30, w=8, up=None):      # the air he was drawn with goes on without him: a torn head, dist px at most
    x0, y, f = me.x + me.f * 30, me.y, me.f; up = up or 15; seen = []; x = x0
    for k in range(round(dist / v)):
        x += f * v; film(c, x, y, [lambda k=k: shaft(k, me.level, l * (1 if k * v < dist * .6 else .7), w)], up, f, 1, 3)
        for g in alive(c):
            if g not in seen and len(seen) < most and abs(g.y - y) < 14 and abs(g.x - x) < g.w + 4: seen.append(g); struck(c, me, g, kw, 0, .7)
        yield
    film(c, x, y, [lambda k=k: burst(2, 0, me.level, .6) for k in (0,)], up, f, 3, 3)
def cast(c, x, y, me, big=False, off=26, **k):           # a foe that comes up to off px before him and waits there
    w = Foe(c, x, y, big, 'left' if x > me.x else 'right', **k); s = 1 if x > me.x else -1; w.speed = 1.5 if 10 < x < 150 else 2.6; w.way = lambda: (me.x + s * off, me.y) if abs(w.x - me.x) > off else None; return w
