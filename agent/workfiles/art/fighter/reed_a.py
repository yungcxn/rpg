# reed_a.py: set a, Drawn, Let Go. how far he is drawn is the state: the lunge, the fist at the ear and the bow of air ahead of him. a move is a generator (c, me, ..)
from reed_moves import *
def flicker(c, me, stage, n, shut=0.0, z=.2):           # the bow of air grows ahead of him in three frames, stands for n and breathes
    t0 = c.t; done = {}
    def d(sc, t):
        k = t - t0
        if k >= n or me.hidden: return
        i = k if k < 3 else 3 + k // 4 % 3; q = done.setdefault(i, Cell({(a * me.f, b): v for (a, b), v in airbow(stage, me.level, 2 + max(0, i - 3) * 3, shut, (.35, .65, .9, 1, 1, 1)[i]).items()}, True)); sc.put(q, me.x + (k % 2 if stage == 3 else 0), me.y, lift=me.lift, shadow=False, z=z)
    c.each.append(d)
def draw(c, me, stages, each=11, key='light', low=False):        # held: a stage a depth. at 1 one stage, at 2 two, at 3 three
    keys.press(key, stages); me.held = key; D = {1: ('draw2',), 2: ('draw1', 'draw3'), 3: ('draw1', 'draw2', 'draw3')}[stages]
    for i, d in enumerate(D):
        s = {1: (1,), 2: (1, 3), 3: (1, 2, 3)}[stages][i]; yield from me.play(Key(Q[d], 6, -2, 'both')); keys.stage(i + 1); flicker(c, me, s, each); c.dust(me.x - 14 * me.f, me.y, 2 + i, -me.f)
        for k in range(each - 6 if i < len(D) - 1 else each): me.p = Q[d].but(near=(Q[d].near[0] - (k // 2 % 2) * (s > 1), Q[d].near[1])); yield
def let_go(c, me, stage, kw=None, reach=20, air=0, air_kw=None, key='light', most=2):      # let go: the drawn fist, as hard as he was drawn; from the second depth the air goes on without him
    keys.let(key); film(c, me.x + me.f * 2, me.y, [lambda k=k: {(a + 5 + 9 * k, b): v for (a, b), v in airbow(max(1, stage), me.level, 5, .35 + .3 * k).items()} for k in range(3)], me.lift, me.f, 1, .2)
    p = Q['loose']; far = me.level > 1 and air
    if far: c.go(loose_after(c, me, 2, air, air_kw or kw, most))
    yield from hits(c, me, p, 'n', kw or dict(vx=2 + stage, up=1.5 + stage * .7, stun=30, spin=9), hi=reach, size=.42 if far else .55 + .1 * stage, stop=1 + (stage > 1), hold=6, w=.9, bow=5, tail=.42)
def loose_after(c, me, wait, *a):
    for _ in range(wait): yield
    yield from loose_air(c, me, a[0], a[1], most=a[2])
def turning(c, me, turns, slow=4, fast=2, blow=None, back=0):    # once round and round in the lunge, arms wide: right, to us, left, away; the wind goes round at his knees with him
    st = dict(ph=0.0, on=True, k=0)
    def d(sc, t):
        if not st['on'] and st['k'] > 6: return
        torn = 0 if st['on'] else st['k'] / 8; st['k'] += 0 if st['on'] else 1; g = min(1, .35 + st['ph'] / 420)
        a, b = whirl(st['ph'] % 360, me.level, {1: 130, 2: 175, 3: 215}[me.level] * g, torn, 27 + 2 * me.level, 3)
        for q, z in ((a, -1), (b, 2)): q and sc.put(Cell({(x * me.f, y): v for (x, y), v in q.items()}, True), me.x, me.y, shadow=False, z=z)
    c.each.append(d); film(c, me.x, me.y, [combed(-60, 200, 27, me.level)] * 2, 0, 1, (20 + 12 * turns, 6), 0, True)
    for n in range(turns):
        for i, v in enumerate(('turn2', 'turn3', 'turn4', 'turn1')):
            m = max(fast, slow - n); a = as_bow(me.p); b = Q[v]; p0 = st['ph']
            for k in range(m): me.p = b if k or m < 2 else a.mix(b, .6) if n == i == 0 else b.but(hip=(b.hip[0], b.hip[1] - 1)); st['ph'] = p0 + 90 * (k + 1) / m; me.x += back / (4 * m) * me.f * (n == 0); yield
            if blow: blow(n, i)
    st['on'] = False
def palm(c, me, kw=None, d='draw1', n=5, reach=20): yield from me.play(Key(Q[d], n, room(c, me), 'both')); yield from hits(c, me, Q['palms'], 'n', kw or dict(vx=1, stun=26), hi=reach, size=.6, stop=1, hold=4, bow=3, w=.8, tail=.45)      # both palms out of the lunge
def fall(c, me, kw=None, kw2=None, size=1.0, stop=3, ang=60):        # the wind he wound up: both arms carry it up behind him and over his head, then his front arm pulls it down: the crest tips, its lip on the first foe; what is left runs out into the next
    l = me.level; f = me.f; film(c, me.x + f * 5, me.y, [lambda k=k: breaker(k, l) for k in (0, 1, 2)], 0, f, (2, 2, 2), -1.2, inked=True)
    yield from me.play(Key(Q['start'].but(bent=1), 3, room(c, me), 'both', 'n'), Key(Q['raise_'], 3, 2, 'line', 'n'))
    q = sorted([w for w in alive(c) if 0 < (w.x - me.x) * f], key=lambda w: abs(w.x - me.x)); w = q[0] if q else None; big = bool(w and w.big); g = max(0, min(34, (w.x - me.x) * f - 38 - 4 * big)) if w else 6
    film(c, me.x + f * g, me.y, [lambda: breaker(3, l)], 0, f, 4, -1.2, inked=True); yield from me.play(Key(Q['lifts'], 3, g, 'snap', 'n'), Key(Q['lifts'].but(hip=(1, -12.5)), 1))
    X = max(30, min(58, (w.x - me.x) * f)) if w else 40; h = 24 if big else 15; film(c, me.x, me.y, [lambda: crest(0, X, l, h)], 0, f, 2, -1.2, inked=True); yield from me.play(Key(Q['lifts'].mix(Q['pulls'], .45), 2, 1, 'into', 'n'))
    film(c, me.x, me.y, [lambda: crest(1, X, l, h)], 0, f, 2, -.4, inked=True); film(c, me.x, me.y, [lambda e=e: crest(1, X, l, h, 4, e) for e in (.4, .75)], 0, f, (2, 1), -.5, inked=True, wait=2); film(c, me.x, me.y, [lambda k=k: crest(k, X, l, h) for k in range(2, 8)], 0, f, 1, .3, inked=True, wait=2); me.got = []; x0 = me.x
    if w: me.got.append(w); struck(c, me, w, kw or dict(vx=1.2, up=2.6, stun=50, spin=8), ang, size, (w.x, w.y, w.high * 2 - 4)); c.go(squashed(c, w, .7)); pressed(c, w.x, me.y + 2, 11 + 4 * l)
    c.thud(me.x + X * f, me.y, .5 + .2 * l); c.stop = stop; c.jolt = 6 if stop > 3 else c.jolt
    def rest():
        for k in range(1, 8):
            for v in q[1:]:
                if k > 1 and not v.hidden and v not in me.got and (v.x - x0) * f - v.w < X + RUN(k): me.got.append(v); struck(c, me, v, kw2 or dict(vx=2.4, up=3, stun=50, spin=10), 0, size * .7)
            yield
    c.go(rest()); yield from me.play(Key(Q['pulls'], 1, 2, 'line', 'n'), Key(Q['pulls'].but(hip=(5, -9.5)), 8))
def kick_up(c, me, kw=None, n=5, reach=14): yield from me.play(Key(Q['draw1'], n, room(c, me, 32), 'both')); yield from hits(c, me, Q['skyward'], 'N', kw or dict(vx=.35, up=5.2, stun=50, spin=9), hi=reach, mid=(Q['raised'],), ang=-70, hold=7, reach=18)
def spin_kick(c, me, kw=None, turns=1, reach=20):       # the last of the chain: wound up once round on the ball of his foot, the heel comes at the height of a head
    yield from turning(c, me, turns, 3, 2, back=room(c, me, 44, 16)); yield from hits(c, me, Q['wheel'], 'N', kw or dict(vx=4, up=2.8, stun=40, spin=14), lo=-8, hi=reach, mid=(Q['raised'],), ang=10, size=1.0, stop=2, hold=7, bow=-9)
def elbow(c, me, kw=None, d='draw1', n=5, reach=20): yield from me.play(Key(Q[d], n, room(c, me), 'both')); yield from hits(c, me, Q['elbow'], 'e', kw or dict(vx=1, stun=26), hi=reach, size=.6, stop=1, hold=4, bow=6, tail=.45); yield from me.play(Key(Q['fold'], 2, 0, 'snap'))
def mule(c, me, kw=None, back=True):                    # he turns his back to it, his eyes stay on it, and the heel goes out into it
    yield from pivot(me, 3); yield from me.play(Key(Q['away'], 3, room(c, me, 32, 12, -1), 'both')); yield from hits(c, me, Q['heel'], 'N', kw or dict(vx=1.4, stun=28), lo=-20, hi=6, ang=0, size=.7, stop=1, hold=5)
    if back: yield from pivot(me, 3, 'away')
def after_it(c, me, w, kw=None, go=None):               # he leaps after what he kicked up and the round heel meets it in the air
    yield from me.play(Key(Q['start'], 3, 0, 'both')); leaves_ground(c, me); g = (w.x - me.x) * me.f - 34; yield from me.play(Key(Q['rise'], 6, g, 'out', 'n', lift=20)); yield from hits(c, me, Q['wheel'], 'N', kw or dict(vx=4.4, up=.6, stun=50, spin=16), who=[w], lift=23, mid=(Q['raised'],), size=.9, bow=-7, reach=18, hold=4)
    yield from me.play(Key(Q['start'], 6, 3, 'into', 'n', lift=0)); c.thud(me.x, me.y, .5); pressed(c, me.x, me.y + 1, 12)
Q['raise_'] = Bow((-1, -12), (6, 10), (-10, -20), (14, -22), ((-10, 0), (7, 0)), 4, 12, tail=-60, bent=.6, elbow=((-13, -22), 1))
Drawn.guard = Q['draw1']
# ---- scenes
def calm(c, me, x=None, n=18):                           # home, upright, his own look
    keys.say('')
    if me.f < 0: yield from pivot(me, 4)
    yield from me.home(9); [setattr(p, 'lie', max(p.lie, p.rest - 8)) for p in c.pieces if p.down]; [slain(c, w) for w in alive(c)]
    if x is not None and abs(x - me.x) > 4: keys.stick(1 if x > me.x else -1); yield from me.go(x - me.x, 1.6); keys.stick(); me.dir = 'right'
    for i in range(n + 4):                               # what lies there goes piece by piece, the last frames are clear grass
        q = [p for p in c.pieces if p.down or i > n - 8]
        for p in q[:1 + (i > n - 8)]: c.pieces.remove(p)
        yield from me.stand(1)
    c.pieces.clear()
def waited(c, me, ws, most=30):                          # in his stance until they have come up
    for _ in range(most):
        p = [w.x for w in ws]; yield from me.ready(1)
        if all(abs(w.x - x) < .1 for w, x in zip(ws, p)): break
def begin(level, x=46, y=72): c = Stage(); c.each.append(lambda sc, t: [setattr(p, 'lie', p.lie + 2) for p in c.pieces if p.down]); me = Drawn(c, x, y, level, Canes(level), Q['stance']); return c, me
def whole_(c, script, most=215):                        # as long as the scene is
    end = []; import scene
    def run(): yield from script; end.append(len(c.sc.frames))
    fr = c.film(run(), n=300); n = end[0] if end else 300; scene.FACTS['way'] = scene.FACTS['way'][:n]; print('long:', n) if n > most else None; return fr[:n]
def look(level):
    c, me = begin(level, 40); t0 = [0]; each_ = lambda sc, t: (sc.put(Cell(motes(level, t % 40), True), me.x, me.y, shadow=False, z=-1) if t % 40 < 24 and me.calm else None); c.each.append(each_)
    def go():
        keys.say(('split cane on shin and forearm', 'a bow of dark horn down his back', 'three leaves of old spring steel')[level - 1]); yield from me.stand(16); keys.say('he draws, with nothing in his hands')
        yield from me.play(Key(Q['draw1' if level == 1 else 'draw3'], 9, 0, 'both')); flicker(c, me, level, 9) if level > 1 else None; yield from me.ready(9, Q['draw1' if level == 1 else 'draw3']); yield from me.home(8); yield from me.stand(3)
        keys.say('walks'); keys.stick(1); yield from me.go(26); keys.say('runs'); yield from me.go(34, 2.6, True); keys.stick(-1); keys.say('slips'); me.dir = 'left'; yield from me.dash(-44); yield from me.home(6); me.dir = 'right'; keys.stick(); keys.say(''); yield from me.stand(18)
    return whole_(c, go(), 122)
