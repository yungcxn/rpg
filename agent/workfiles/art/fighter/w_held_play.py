# w_held_play.py: what the three fights of The Held Ball share: his poses, Load (the ball in five stages and what the field does under
# it), let_go() hands forward as one, flown() the ball on its way, burst_() the shell that opens on a foe, and pieces of the key pictures.
from w_held_look import *
LOAD = HIP; PUSH = P['palms'].but(sink=1, near=(10, -11), far=(9, -11)); LUNGE = PUSH.but(sink=2, lean=.35, near=(10, -13), far=(9, -13), feet=((-10, 0), (7, 0)))
BEAR = Pose(sink=-2, near=(-8, -21), far=(9, -21), feet=((-5, 0), (6, 0)), head=(0, 3), hands='up', view='down', elbow=(1, -1), front=(1, 1, 1, 1)); HURL = P['palms'].but(sink=1, lean=.55, near=(10, -12), far=(11, -10), hands='palm', feet=((-9, 0), (6, 0)))
CARRY = P['dash'].but(sink=1, lean=.4, near=(12, -12), far=(-5, -8), feet=((-9, -3), (6, 0)), hands=('bear', 'fist'), front=(1, 0, 1, 0)); GIVE = P['cross'].but(sink=2, lean=.55, near=(12, -9), far=(8, -6), hands=('palm', 'palm'), feet=((-10, 0), (5, 0)), front=(1, 1, 1, 0))
BOW = lambda q: -7 * np.sin(np.pi * np.clip(q, 0, 1)) * (1 - q * .3)
def line_(x0, x1, y, bow, n=120): return [(x0 + (x1 - x0) * k, y + float(bow(np.float64(k))), k, 0) for k in (i / (n - 1) for i in range(n))]
WRECKS = ((True, .62, .24, 200), (False, -.62, .34, 120), (False, .22, -.66, 60), (True, -.4, -.45, 90), (False, -.05, .12, 200), (False, .74, -.36, 30))
def slate(a, c, me, w, seed=9):                      # the lowest slab lies on both his palms
    (x0, y0), (x1, _) = me.hand(0), me.hand(1); block(a, c.lit, (x0 + x1) / 2, y0 - 9, w, 11, 3, seed, (((x0 + x1) / 2), y0 + 30), True, 2)
def out_(cx, cy, r0, r1, turns, a0, q=.45, n=320, pow_=1.9): return [(cx + math.cos(a0 + turns * math.tau * k) * r, cy + math.sin(a0 + turns * math.tau * k) * r * q, k, a0 + turns * math.tau * k) for k in (i / (n - 1) for i in range(n)) for r in ((r0 + (r1 - r0) * k ** pow_) * (1 + .06 * math.sin(k * 23)),)]
GLOW = dict(w='u', u='o', o='s', n='u', b='o')
def arcs(cx, cy, r0, r1, turns, a0, q=.45, n=260):   # the way it drilled off: a widening turn; pts for turned()
    P_ = [(cx + math.cos(a0 + turns * math.tau * k) * (r0 + (r1 - r0) * k ** 1.5), cy + math.sin(a0 + turns * math.tau * k) * (r0 + (r1 - r0) * k ** 1.5) * q, k) for k in (i / (n - 1) for i in range(n))]
    return [(x, y, k, math.degrees(math.atan2((P_[min(i + 1, n - 1)][1] - P_[max(0, i - 1)][1]) / q, P_[min(i + 1, n - 1)][0] - P_[max(0, i - 1)][0]))) for i, (x, y, k) in enumerate(P_)]
def core(me): return {(round(math.cos(i * .15 + e) * (.6 + i * .3)), round(-12 + math.sin(i * .15 + e) * (.6 + i * .3))): 'W' if i < 14 else 'y' if i < 20 else 'b' for i in range(22, -1, -1) for e in (0, 2.1, 4.2)}
# ---- what all three use
def wait_(n):
    for _ in range(n): yield
def at_(n, fn, *more):                               # a script: n frames later fn() is done
    yield from wait_(n); fn()
def struck(f, vx=1.5, vy=0, up=0, stun=16, spin=0, size=1): f.hit(vx, vy, up, stun, spin, size=size); f.flash = 0      # he keeps his colours
def gone(f, power=2.4, n=12, way=0): f.flash = 0; f.wreck(power, n, way)
def faded(a, lit, k, seed, fn):                      # fn(a) drawn, k 0 to 1 of it torn away
    if k <= 0: return fn(a)
    was, wl = a.copy(), lit.copy(); fn(a); m = (a != was) & (noise(XX / 3.2, YY / 2.8, seed) * .8 + .2 * hash_(XX.astype(int), YY.astype(int), seed) < k); a[m] = was[m]; lit[m] = wl[m]
def flare_(c, x, y, size, f=1, n=5, seed=1, ahead=1.9, back=False, sky=False):      # sky: no ray goes down | the light that leaves two palms, or a stage that clicks in: unequal torn rays, long ahead; its heart goes first
    rnd = random.Random(seed); R_ = [(e / 11 * math.tau + rnd.uniform(-.25, .25), rnd.uniform(.45, 1.25), rnd.uniform(.14, .3)) for e in range(11)]; R_ = [q for q in R_ if not sky or math.sin(q[0]) < -.2]
    def g(a, k):
        dx, dy = (XX - x) * f, YY - y; d = np.hypot(dx, dy) + 1e-6; th = np.arctan2(dy, dx); q = (k + 1) / n; v = 1 - d / (size * .6); grow = .7 + .6 * q ** .5
        for A, l, w in R_: l *= 1 + (ahead - 1) * max(0, math.cos(A)) ** 3; o = np.abs((th - A + math.pi) % math.tau - math.pi); v = np.maximum(v, 1 - d / (size * l * grow) - o / w * (d / (size * l * grow)) ** .5 * .9)
        m = (v > 0) & (noise(XX / 2.6, YY / 2.6, seed) > (q - .4) * 1.2) & (d > size * .9 * max(0, q - .5)) & ((dy < 3) | (not sky)); lay_(a, c.lit, m, steps(v, 'byW', (.1, .26 + .2 * q)), 'n')
    c.lay(g, n, back=back)
def swoosh(c, me, n=2): c.stop = max(c.stop, n)
class Load:
    """the ball held at the hip in five stages, and what the field does: the dark, the grass that lies down toward it, stones that leave the ground.
    up(n) the next stage | walk() a script that loads | off(way) let go: grass and stones go with it"""
    DARK = (0, .12, .35, .62, .95, 1.4); REACH = (0, 22, 34, 50, 70, 96)
    def __init__(s, c, me, seed=3, most=5, at=None):
        s.c, s.me, s.most, s.n, s.k, s.way, s.t0 = c, me, most, 0, 0.0, 0, 0; rnd = random.Random(seed); s.hot = 0; s.at = at or me.ballat
        s.g = [(rnd.uniform(0, math.tau), 13 + 88 * rnd.random() ** .8, rnd.randint(4, 8), rnd.random()) for _ in range(210)]; s.o = (me.x, me.y)
        s.st = [dict(A=A, r=r, n=k, need=need, tall=tall, up=0.0, vu=0, x=0, y=0, vx=0, live=False) for A, r, k, need, tall in ((.35, 33, 4, 2, 24), (2.7, 31, 1, 2, 20), (5.6, 36, 3, 3, 34), (3.5, 40, 0, 3, 36), (1.0, 42, 2, 4, 22), (4.3, 31, 2, 4, 46), (2.2, 44, 1, 5, 25), (.0, 50, 3, 5, 42), (5.0, 45, 4, 5, 58), (3.1, 54, 2, 5, 28))]
        c.back.append(s.back); c.front.append(s.front); c.lamp['load'] = lambda: (*(s.at() if s.n else (me.x, me.y - 10)), 40 + 6 * s.n)
    def up(s, n):
        n = min(n, s.most); s.o = (s.me.x, s.me.y); s.n = n; s.me.ball = n; s.hot = 5; s.way = 0; keys.stage(n); s.c.want = s.DARK[n]; x, y = s.at(); flare_(s.c, x, y, 6 + 3.0 * n, s.me.f, 6, n, 1.0, True, True); [s.c.burst('turf', s.me.x + d * (12 + 3 * n), s.me.y, 1, 1 + n, .9 + .25 * n, 180 if d > 0 else 0, 70, lift=.8 + .25 * n, shape='leaf', life=20 + 3 * n, glow=False) for d in (-1, 1)]; s.c.shake(n - 1) if n > 1 else None
    def back(s, a, t):
        s.k += ((s.REACH[s.n] if s.n else 0) - s.k) * (.2 if s.n else .06); s.hot -= 1; bx, by = s.o; me = s.me
        if s.n: s.o = (lerp(bx, me.x, .3), me.y)
        for A, r, L, p in s.g:                       # each blade lies toward him, and off with the ball when it goes
            if r > s.k or (abs(math.cos(A) * r) < 11 and math.sin(A) > 0): continue
            x, y = bx + math.cos(A) * r, by + math.sin(A) * r * .45; d = (-math.cos(A), -math.sin(A) * .45) if not s.way else (s.way, .08 * math.sin(A)); j_ = .5 + .5 * math.sin(t * (.25 + .1 * s.n) + p * 9 - r * .1); m = max(2, round(L * (.55 + .45 * j_)))
            for i in range(m):
                X, Y = round(x + d[0] * i), round(y + d[1] * i - .5 * math.sin(i / m * math.pi))
                if 0 <= X < W and 0 <= Y < H and a[Y, X] in (N['l'], N['g']): a[Y, X] = N['n' if i == 0 else 'g' if i < m - 2 else ('W' if s.n > 2 or s.way else 'y') if p < .2 + .1 * s.n else 'g']
        for q in s.st: s.move(q, t)
        s.pulls = min(1 + 3 * s.n, getattr(s, 'pulls', 0) + .3) if s.n and not s.way else 0
        if s.pulls: inrush(a, s.c.lit, *s.at(), t * (.7 + .16 * s.n), 9 + s.n, 18 + 9 * s.n, s.pulls, 2, keep=(me.x, me.y))
        s.rocks(a, False)
    def move(s, q, t):
        want = s.n >= q['need'] and not s.way
        if want and not q['live']: q.update(live=True, up=0.0, vu=0, vx=0, x=s.me.x + math.cos(q['A']) * q['r'], y=s.me.y + math.sin(q['A']) * q['r'] * .42); s.c.burst('stone', q['x'], q['y'], 2, 4, .9, lift=1.2, shape='chip', rest=14, glow=False)
        if not q['live']: return
        if want: q['up'] += (q['tall'] - q['up']) * .09 + .3 * math.sin(t * .2 + q['A'] * 5) * (q['up'] > 5); q['vu'] = 0; q['x'] += (s.me.x + math.cos(q['A'] + t * .004) * q['r'] - q['x']) * .1
        elif q['up'] > 0 or q['vx']:
            q['vu'] -= .32; q['up'] += q['vu']; q['x'] += q['vx']
            if q['up'] < 6 and abs(q['x'] - s.me.x) < 15 and abs(q['y'] - s.me.y) < 9: q['x'] += 2 if q['x'] > s.me.x else -2
            if q['up'] <= 0: q['up'] = 0; q['vu'] = -q['vu'] * .3 if q['vu'] < -2 else 0; q['vx'] *= .4; q['vx'] = 0 if abs(q['vx']) < .5 else q['vx']
    def rocks(s, a, front):
        for q in sorted((q for q in s.st if q['live']), key=lambda q: q['y']):
            if (q['y'] > s.me.y) != front or not -9 < q['x'] < W + 9: continue
            w = (3.4, 4.2, 2.2, 3.2, 1.7)[q['n']]; m = np.hypot((XX - q['x']) / w, (YY - q['y'] - 1) / 1.4) < 1; a[m] = N['g' if q['up'] > 2 else 'n']; x, y = q['x'] + (s.c.t % 2 if s.n == 5 else 0), q['y'] - q['up'] - 2; stone(a, s.c.lit, q['n'], x, y)
    def front(s, a, t):
        s.rocks(a, True)
        if s.n > 1 and not s.way:                    # it jumps over to the stones, more often by the stage
            every = 13 - 2 * s.n; q = s.st[(t // every * 3) % (2 * s.n)]
            if q['live'] and t % every < 2 and q['up'] > 6: x, y = s.at(); thread(a, s.c.lit, (x, y - 3), (q['x'], q['y'] - q['up'] - 2), t // 2, s.n > 3)
    def fill(s, plan, walk=0, pose=HIP, fn=None):    # plan: frames in each stage; walk: px a frame, at half pace
        n0 = 0
        for m in plan:
            n0 += 1; s.up(n0); yield from s.stay(m, walk, pose, fn)
    def stay(s, m, walk=0, pose=HIP, fn=None):
        me = s.me; me.calm = False
        for i in range(m):
            s.w = getattr(s, 'w', 0) + abs(walk) / 11 * math.tau; j = int(s.w / math.tau * 6) % 6; ft = lambda q: (mane.WALK[q % 6][0] * (1 if walk > 0 else -1), -mane.WALK[q % 6][1]); kick = max(0, 3 - i)
            me.p = pose.but(feet=(ft(j), ft(j + 3))) if walk else pose.but(sink=pose.sink + (1 if kick or s.n > 3 else 0), lean=pose.lean - .05 * kick); me.x += walk * me.f; me.flare = min(1, .12 * s.n + (.3 if kick else 0)); me.gust = (.1 * s.n * (1 if me.f > 0 else 1), .16 * s.n + .15 * math.sin(s.c.t * .9)); me.tremble = 1 if s.n > 3 and i % 2 else 0; fn(i) if fn else None; yield
        me.tremble = 0
    def lose(s):                                     # a piece breaks out of the ball, falls and goes out in the grass
        s.n -= 1; s.me.ball = max(1, s.n - 1); s.me.flash = 2; x0, y0 = s.at(); f = -s.me.f; st = dict(x=x0 + 4 * f, y=y0, v=-1.8)
        def bit(a, k):
            st['v'] += .3; st['x'] += 1.1 * f if st['y'] < s.me.y + 2 else 0; st['y'] = min(s.me.y + 3, st['y'] + st['v']); r = 3.6 * min(1, (30 - k) / 12); A = k * .5 if st['y'] < s.me.y + 3 else 1; u = (XX - st['x']) * math.cos(A) + (YY - st['y']) * math.sin(A); v = -(XX - st['x']) * math.sin(A) + (YY - st['y']) * math.cos(A); lay_(a, s.c.lit, (np.hypot(u, v) < r) & (v < .8 + .9 * np.sin(u * 1.7)), steps(1 - np.hypot(u, v + 1) / r, 'byW', (.2, .45)), 'n')
        s.c.lay(bit, 30); s.c.want = s.DARK[s.n]; keys.stage(s.n); x, y = s.at(); s.c.burst('soul', x, s.me.y, s.me.y - y, 6, 2, life=18); s.c.burst('steel', x, s.me.y, s.me.y - y, 3, 1.8, lift=2, shape='shard', rest=20, streak=0, life=26)
    def off(s, way):
        s.way = way; s.n = 0; s.c.want = .6
        for q in s.st: q['vx'] = way * random.uniform(1.5, 3.5) * (1.4 if q['n'] in (2, 4) else 1); q['vu'] = random.uniform(-.5, 1)
def walk_to(me, x, y, speed=2.6, pose=None):        # over the field, also up and down
    n = max(1, round(math.dist((x, y), (me.x, me.y)) / speed)); x0, y0 = me.x, me.y; me.dir = 'right' if x > x0 - 6 else 'left'; me.calm = False
    for i in range(n):
        q = (i + 1) / n; ph = int((i * speed / 18) * 6) % 6; ft = lambda v: (mane.RUN[v % 6][0], -mane.RUN[v % 6][1]); me.x, me.y = lerp(x0, x, q), lerp(y0, y, q)
        if pose: me.p = pose.but(feet=(ft(ph), ft(ph + 3)))
        else: me.p, me.step = me.rest, ('run', ph)
        yield
    me.step = None
def let_go(c, me, pose=LUNGE, go=5, size=16, antic=5, shake=4):      # both hands forward as one: drawn back, then in two frames all of him behind it
    me.gust = (.9, .4); yield from me.play(Key(HIP.but(lean=-.28, sink=2, feet=((-9, 0), (5, 0))), antic, -2, 'out')); a = me.p; me.calm = False; me.smear = 'nf'
    me.p = a.mix(pose, .55).but(hands=pose.hands, front=pose.front); me.x += go * .6 * me.f; me.gust = (-1.2, .1); x, y = me.palms(); c.lay(lambda a, k: ball(a, c.lit, x + 7 * me.f, y, size * .42, c.t * 2, 5, .8), 1); yield
    me.p = pose; me.x += go * .4 * me.f; me.gust = (-2.4, .5); me.flare = 1; x, y = me.palms(); flare_(c, x + 9 * me.f, y, size, me.f, 6, 7); c.shake(shake); c.dust(me.x - 8 * me.f, me.y, 8, -me.f); c.burst('soul', x + 8 * me.f, me.y, me.y - y, 9, 3, 0 if me.f > 0 else 180, 80, life=14); yield
    me.smear = ''
def recoil(c, me, px, n, pose=LUNGE):                # pushed back by what he let go: soles tear the turf
    x0 = me.x
    for i in range(n):
        me.x = x0 - me.f * px * EASE['out']((i + 1) / n); me.p = pose.but(sink=pose.sink + (i % 2 if i < n * .6 else 0), lean=pose.lean - .12 * math.sin((i + 1) / n * math.pi)); me.flare = max(0, 1 - i / n); me.gust = (-1.2 * (1 - i / n), .2)
        if i % 3 == 0 and i < n * .7: c.burst('turf', me.x - 9 * me.f, me.y, 1, 3, 1.8, 180 if me.f > 0 else 0, 60, lift=1.6, shape='leaf', rest=30, life=30, glow=False)
        yield
class Plough:                                        # the ground under what flew: it grows with it and stays
    def __init__(s, c, pts, w0=2, w1=7, seed=4, gaps=.35, grass=None, hot=.6, lumps=1.0): s.lumps = lumps; s.pts, s.w, s.seed, s.gaps, s.k, s.grass, s.hot = pts, (w0, w1), seed, gaps, 0.0, grass, hot; s.c = c; s.last = None; c.back.insert(0, s.draw)
    def draw(s, a, t):
        n = int(len(s.pts) * min(1, s.k))
        if n < 3: return
        s.hot = max(0, s.hot - .012)
        if s.grass: s.grass(a, s.k)
        turned(a, s.c.lit if s.hot > .1 else np.zeros((H, W), bool), s.pts[:n], *s.w, s.seed, s.gaps, hot=s.hot, lumps=s.lumps)
def flown(c, x0, x1, y0, y1, r, n, how='into', f=1, on=None, tail=70, wide=.8, seed=1):      # the ball on its way: a turning head, a torn comet behind; on(x, y, k) every frame. a script
    st = dict(x=x0, y=y0, q=0); base = c.t
    def g(a, k):
        x, y, q = st['x'], st['y'], st['q']; L = min(tail, abs(x - x0) + 2); sl = (y1 - y0) / max(1, abs(x1 - x0))
        if L > 6: wisp(a, c.lit, x, y, r * wide, L * 1.15, c.t, f, seed); wisp(a, c.lit, x - f * 2, y, r * .62, L * .62, c.t + 9, f, seed + 3)
        ball(a, c.lit, x, y, r, c.t * 2.2 * f, 5, .5, 'n', seed)
    d = c.lay(g)
    for i in range(n):
        q = EASE[how]((i + 1) / n) if how in EASE else how((i + 1) / n); st.update(x=lerp(x0, x1, q), y=lerp(y0, y1, q), q=q); on(st['x'], st['y'], q) if on else None; yield
    c.front.remove(d)
class Burst:
    """the shell that opens on a foe: shut, cracked, wide (it stands), then the light tears away and the plates fall and lie there cold"""
    def __init__(s, c, x, y, gy, r=34, f=1, seed=2, hold=9, lie=(0, 2, 5, 7, 10), dark=None, quick=4, swell=3):
        hold -= swell; s.swell = swell; s.c, s.x, s.y, s.gy, s.r, s.f, s.seed, s.hold, s.lie, s.quick, s.t0 = c, x, y, gy, r, f, seed, hold, lie, quick, c.t; rnd = random.Random(seed); s.k = 0; s.kept = True
        s.land = {i: gy + rnd.uniform(-.25, .5) * r * .7 for i in range(len(SEEDS))}; c.back.append(s.heart); c.front.append(s.plates); c.lamp[f'burst{x}{c.t}'] = lambda: (x, y, s.glow())
        c.want = 0; c.shake(round(3 + r / 7)); c.turf(x, gy, round(r / 3), 2.4 + r / 30); c.burst('soul', x, gy, gy - y, round(r / 2), 2 + r / 14, life=26); c.burst('steel', x, gy, gy - y, round(r / 4), 1.5 + r / 16, lift=2, shape='shard', rest=30, streak=0, life=34)
    def glow(s): k = s.c.t - s.t0; return s.r * 3.3 if k < s.swell + s.hold + s.quick else max(1, s.r * 3.3 * (1 - (k - s.swell - s.hold - s.quick) / 26))
    def open(s, k):                                  # it swells and cracks, flies open, and its plates drift on
        j = k - s.swell; return .05 + .05 * k if j < 0 else .16 + .64 * EASE['out'](min(1, (j + 1) / s.quick)) + .26 * min(1, max(0, j - 1) / max(1, s.quick + s.hold - 2))
    def heart(s, a, t):
        k = t - s.t0; out = (k - s.swell - s.quick - s.hold) / 13
        if out < 1: faded(a, s.c.lit, out, s.seed + 3, lambda b: shell(b, s.c.lit, s.x, s.y, s.r * (1 - .3 * max(0, out)) * (1 if k >= s.swell else .8 + .1 * k), s.open(k), t, s.seed, s.f, 'heart'))
        for i in s.lie: s.one(a, t, i) if k > s.swell + s.quick + s.hold + 12 else None
    def plates(s, a, t):
        k = t - s.t0; j = k - s.swell - s.quick - s.hold
        if j < 0: shell(a, s.c.lit, s.x, s.y, s.r * (1 if k >= s.swell else .8 + .1 * k), s.open(k), t, s.seed, s.f, 'plates'); return
        [s.one(a, t, i) for i in range(len(SEEDS)) if (i not in s.lie and j < 16) or (i in s.lie and k <= s.swell + s.quick + s.hold + 12)]
    def one(s, a, t, i):
        j = t - s.t0 - s.swell - s.quick - s.hold; sx, sy = SEEDS[i]; go = 1.6 if sy > 0 else 1.3; at = s.y + sy * s.r * go; fall = min(max(0, s.land[i] - at), .22 * max(0, j - hash_(i, 2, s.seed) * 5) ** 2); down = fall >= s.land[i] - at - .1; L = s.c.lit if j < 26 else np.zeros((H, W), bool)
        draw = lambda b: shell(b, L, s.x, s.y + fall, s.r, 1.06 + (.02 * min(j, 9)), t, s.seed, s.f, 'plates', (i,), j > 7 and down or j > 14)
        faded(a, L, 0 if i in s.lie else j / 16, s.seed + i, draw)
def crabs_to(c, me, f, gap, speed): k = f.y * 1.7; w = lambda: gap + (6 * math.sin(c.t * .12 + k) if gap > 40 else 0); f.way = lambda: (me.x + math.copysign(w(), f.x - me.x), f.y) if abs(abs(f.x - me.x) - w()) > 2 else None; f.speed = speed
def bite(c, me, f, lands):                          # the crab gathers itself, springs at him, drops back
    f.grip = True; x0, x1 = f.x, me.x + math.copysign(13, f.x - me.x)
    for i in range(7): f.sq = 1 - .22 * EASE['out']((i + 1) / 7); f.lean = -.1; yield
    f.sq = 1.15
    for i in range(6): q = (i + 1) / 6; f.x = lerp(x0, x1, q); f.lift = 22 * q * (1.45 - q); yield
    f.sq = 1; lands()
    for i in range(7): q = (i + 1) / 7; f.x = lerp(x1, x0 + (x1 - x0) * .25, q); f.lift = 9.9 * (1 - q * q); yield
    f.lift = 0; f.grip = None; f.lean = 0
