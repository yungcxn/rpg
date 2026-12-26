# reed_moves.py: the poses of The Drawn Bow and what his blows need; the scenes that string them: reed.py. his head is up and his eyes ahead in every one
from reed_gear import *
PALM = ('palm', 'palm')
Q = dict(                                               # near is the drawn fist, far the one ahead
    stance=Bow((0, -11), (2, 4), (-6, -11), (14, -20), ((-7, 0), (6, 0)), 0, 10),
    # a: an archer's draw, three depths: the lunge longer and lower, the fist further back, the chest opener, the horn more bent
    draw1=Bow((0, -10), (4, 6), (-3, -19), (18, -23), ((-11, 0), (8, 0)), 0, 10, bent=.35, elbow=((-12, -20), 1), trunk='down'),
    draw2=Bow((-1, -8), (6, 4), (-6, -17), (20, -21), ((-15, 0), (11, 0)), 0, 10, bent=.65, elbow=((-15, -19), 1), trunk='down'),
    draw3=Bow((-2, -6), (8, 2), (-10, -15), (20, -18), ((-18, 0), (13, 0)), 0, 10, bent=1, elbow=((-19, -18), 1), trunk='down'),
    low=Bow((-2, -5), (34, 40), (-5, -13), (22, -14), ((-18, 0), (13, 0)), 0, 10, bent=1, elbow=((-14, -16), 1), trunk='down'),
    loose=Bow((3, -10), (38, 44), (28, -17), (-3, -14), ((-13, 0), (13, 0)), 4, 13, bent=0, tail=-90),
    whip=Bow((-4, -12), (10, 52), (21, -17), (-6, -17), ((-5, 0), (5, 0)), 8, 13, bent=0),
    heel=Bow((3, -13), (72, 44), (15, -13), (25, -22), ((-12, -22), (3, 0)), -2, 13, tail=-80, knee=(1, -1), bent=.3),
    wheel=Bow((0, -14), (-24, -14), (-15, -19), (8, -27), ((22, -24), (-3, 0)), -2, 12, tail=-95, knee=(-1, 1), bent=.2),
    skyward=Bow((1, -17), (-38, -20), (-19, -17), (-14, -27), ((13, -38), (-3, 0)), -6, 12, tail=-95, knee=(-1, 1), bent=.2, front=(0, 0, 1, 0)),
    turn1=Bow((0, -9), (4, 4), (-19, -15), (19, -19), ((-13, 0), (11, 0)), 0, 10, bent=.6, trunk='down'),
    turn2=Bow((0, -9), (-6, -4), (-19, -12), (18, -20), ((-12, 0), (11, 1)), 0, 10, view='down', bent=.4),
    turn3=Bow((0, -9), (-4, -4), (19, -15), (-19, -19), ((13, 0), (-11, 0)), 0, 10, view='left', bent=.6, trunk='down', tail=82, knee=(1, 1), elbow=(-1, -1)),
    turn4=Bow((0, -9), (6, 4), (-18, -19), (19, -19), ((-11, 1), (12, 0)), 0, 10, view='up', bent=.4),
    brow=Bow((3, -13), (20, 34), (0, -21), (19, -20), ((-9, 0), (7, 0)), 8, 13, tail=-100, bent=0, elbow=((-10, -23), 1)),
    # b: coiled low over both feet, fists drawn back, head up; off, knee, both heels, flat, down on it
    start=Bow((-3, -8), (34, 22), (-16, -13), (-10, -20), ((-15, 0), (9, 0)), 0, 11, tail=-80, bent=.9, elbow=((-15, -20), 1)),
    bound=Bow((-2, -20), (26, 34), (-12, -27), (14, -28), ((4, -8), (-17, -10)), 6, 11, True, knee=((11, -18), -1), tail=-95, bent=.3, size=.7),
    heels=Bow((-1, -20), (-58, -52), (-21, -16), (-23, -27), ((15, -18), (15, -14)), -8, 13, True, tail=-60, bent=.3, size=.6),
    arrow=Bow((-4, -12), (84, 72), (28, -8), (27, -12), ((-20, -9), (-19, -12)), 8, 15, True, tail=-88, bent=0, size=.6),
    tread=Bow((0, -19), (8, 14), (-13, -27), (14, -29), ((-3, -4), (4, -3)), 6, 12, tail=-20, bent=.6, size=.8),
)
def film(c, x, y, seq, up=0, f=1, per=2, z=4, flat_=False, inked=False):     # drawn things one after another, each per frames (one number or one each)
    t0 = c.t; per = per if isinstance(per, tuple) else (per,) * len(seq); at = [i for i, n in enumerate(per) for _ in range(n)]; done = {}
    def d(sc, t):
        k = t - t0
        if k >= len(at): return
        i = at[k]
        if i not in done: q = seq[i]() if callable(seq[i]) else seq[i]; q = {(a * f, b): v for (a, b), v in q.items()}; done[i] = Cell(q if flat_ or inked else ink(q), True)
        sc.flat(done[i], x, y) if flat_ else sc.put(done[i], x, y, lift=up, shadow=False, z=z)
    c.each.append(d)
def arc(c, me, d0, d1, r=33, level=None, at=(0, -4), per=(1, 3, 3)): l = level or me.level; film(c, me.x, me.y, [lambda k=k: blow(d0, d1, r, k, l, at) for k in (1, 2, 3)], me.lift, me.f, per, -1, inked=True)
def land(c, x, y, up, ang, level, size=.8, f=1):      # the burst stands behind the foe, only a white fleck on the place of contact lies over it
    film(c, x, y, [lambda k=k: burst(k, ang, level, size) for k in (0, 1, 2)], up, f, (1, 3, 3), -.5); film(c, x, y, [burst(0, 0, 1, .45)], up, f, 2, 6)
def pressed(c, x, y, l=17): film(c, x, y, [dent(1, l), dent(2, l)], 0, 1, (14, 22), 0, True)
def foes(c, me, reach=30, dy=11, back=0, up=99): return [f for f in ahead(c, reach, dy, back) if f.lift < up]
def strike(c, me, foe_kw, reach=30, stop=2, ang=0, size=.8, level=None, up=99, back=0):
    got = foes(c, me, reach, back=back, up=up); f = me.f
    for w in got: k = dict(foe_kw); k['vx'] = k.get('vx', 1.5) * f; w.hit(**k); land(c, w.x - f * w.w * .8, w.y, w.lift + w.high, ang, level or me.level, size, f); c.stop = stop
    return got
def gap(c, me, want, lo=2, hi=18):                    # how far he goes so that the next foe ahead is want px away
    q = [abs(w.x - me.x) for w in c.foes if not w.hidden and (w.x - me.x) * me.f > 4 and abs(w.y - me.y) < 14]; return max(lo, min(hi, min(q) - want)) if q else lo + 3
def slain(c, w, power=1.6):                            # it breaks; its pieces are gone before the clip begins again
    if w.hidden: return
    w.over = []; w.stunned = 0; shatter(c, w, 9, power, None, 1.9, 16, 3, 0); c.burst('ember', w.x, w.y, w.high + w.lift, 9, 2.2, lift=1.5, life=20); c.rags(w.x, w.y, w.high + w.lift); w.hidden = True; c.foes.remove(w) if w in c.foes else None
def butt(c, w, me, n=16):                              # the big one: draws back, then its whole head comes; a script beside his
    s = -1 if w.x > me.x else 1; w.held_ = True; w.dir = 'left' if s < 0 else 'right'
    for i in range(n): w.lean = -s * .3 * EASE['out']((i + 1) / n); w.shake = i > n - 5; yield
    w.shake = False; x = w.x
    for i in range(3): w.lean = s * .4; w.x = x + s * 5 * (i + 1); yield
    c.thud(w.x + s * 12, w.y, .7)
    for i in range(12): w.lean *= .8; w.x -= s * .6; yield
    w.lean = 0; w.held_ = False
