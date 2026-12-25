# gibbet.py: the Gibbet, the post he hung on. a It Swings, b Locked In, c Hung Up. scratch/zombie/gibbet/page.txt says the rules. what hangs is a pendulum: length, speed, damping,
# fed by the way its hook goes (Rig.tick); all it strikes it strikes by how fast it is. places are in the world: x, height
from scene import *
def ss(a): a = max(0, min(1, a)); return a * a * (3 - 2 * a)
def fx(c, n, fn, wait=0): t0 = c.t + wait; c.each.append(lambda sc, t: fn(t - t0, sc) if 0 <= t - t0 < n else None)
POST = {1: (33, 13, 3, 'oouw'), 2: (41, 16, 4, 'uuwk'), 3: (49, 20, 5, 'ynkk')}       # post, arm, how thick, tones
CAGE = {1: (10, 10), 2: (22, 14), 3: (27, 20)}; ROPE = {1: 9, 2: 7, 3: 8}; IRON = {1: 'yybn', 2: 'Wybn', 3: 'ybnk'}; SMEAR = {1: 'Wyb', 2: 'Wso', 3: 'WWy'}; G = .2; DAMP = .006
def cage(level, th, t=0, door=0.0, who=None, bent=0, seat=False):
    """px round the hook of the cage, hanging th degrees off straight down (+ ahead). who: px of what is in it, its feet at 0, 0; bent: bars pushed out"""
    H, W = CAGE[level]; A, B, C_, D = IRON[level]; a = math.radians(90 - th); ca, sa = math.cos(a), math.sin(a); s = 1 if sa > 0 else -1; h = W / 2
    if level == 1:
        if seat:                                     # he sits in it as in a swing: it lies round his hips, its far half behind him
            ring = lambda near_: {(round(ca * 6 + 6.6 * math.cos(q / 40 * math.tau)), round(sa * 6 + 2.8 * math.sin(q / 40 * math.tau)) + k): (A if k == 0 else C_) for q in range(41) if (math.sin(q / 40 * math.tau) > -.1) == near_ for k in (0, 1)}
            return {**ring(False), **{(x + round(ca * 6), y + round(sa * 6)): c for (x, y), c in who.items()}, **ring(True)}
        def hoop(u, v):
            d = math.hypot(u - 6, v * 1.05); 
            if abs(d - 4.8) <= 1.15: return A if v * s > 1.5 or u < 3 else C_ if v * s < -2 else B
            if -.5 < u < 1.4 and abs(v) < 1: return D
        g = shape(hoop, 90 - th, (14, 8)); return ({**{(x + round(ca * 6), y + round(sa * 10)): c for (x, y), c in who.items()}, **g} if who else g)
    def back(u, v):                                  # its far side: thin, dark, the grass is seen through it
        if 4 < u < H and (abs(abs(v) - h * .35) < .55) : return D if level == 2 else 'n'
        if level == 3 and 4 < u < H - 1 and abs(v) < h - 1:
            n = soft(v * 1.2 + math.sin(u * .4 + t * .11) * 2, u * .7 + t * .35, 5); return 'W' if n > .72 else 'y' if n > .6 else None
    def front(u, v):
        w = h * math.sin(min(1, u / 5.5) * math.pi / 2) if u < 5.5 else h; q = abs(v); bow = bent * math.sin(max(0, min(1, (u - 5) / (H - 6))) * math.pi) * (1 + (math.floor(v) % 2)); w += bow
        if u < 0 or u > H or q > w + .4: return
        if u < 1.6 and q < 1.6: return A
        if u > H - 1.8: return B if v * s < h * .4 else A
        if abs(u - 6) < .8 or level == 3 and abs(u - H * .62) < .8 or level == 2 and abs(u - 13) < .6: return A if v * s < 0 else B
        if q > w - 1.1: return A if v * s < 0 and level < 3 or v * s > 0 and level == 3 else C_
        if abs(q - (h * .42 if level == 3 else 1.6) - bow * .5) < .62 or level == 3 and q < .6: return B if u < H * .6 else C_
        if level == 2 and u < 5 and abs(q - w * .5) < .6: return B
    g = shape(back, 90 - th, (H + 1, h + 4))
    if who: fx_, fy = ca * (H - 2), sa * (H - 2); g.update({(x + round(fx_), y + round(fy)): c for (x, y), c in who.items()})
    g.update(shape(front, 90 - th, (H + 1, h + 4)))
    if level > 1 and door > .05:                     # the door on its hinge, it flaps behind the swing
        l = (h * 1.7) * door; o = h
        def leaf(u, v): return (A if abs(u - 6.5) < .7 or abs(u - H + 2) < .7 or abs(v - o - l) < .7 else C_ if abs(v - o - l * .5) < .5 else None) if 6 < u < H - 1 and o < v <= o + l + .4 else None
        g = {**shape(leaf, 90 - th, (H + 1, h * 3)), **g}
    return g
class Rig:
    """post, arm, chain and what hangs: carried by him (base in his hand) or rammed in (stood). th, w: angle and speed of the swing in radians a tick; out: chain paid out; mode hang, over, round, free, gone"""
    def __init__(s, me): s.me, s.c, s.L = me, me.c, me.level; s.th = .15; s.w = 0; s.out = 0; s.mode = 'hang'; s.stood = None; s.ang = None; s.who = None; s.bent = 0; s.hot = 0; s.old = None; s.oldv = 0; s.trail = []; s.hits = {}; s.on = None; s.x = s.up = 0; s.phi = 0; s.cone = 0; s.side = 0; s.tilt = 0; s.vx = s.vu = 0; s.f = me.f; s.door = .8; s.rider = False; s.spent = False; s.lash = 0; s.fv = float(me.f); s.quiet = False; me.c.each.append(s.draw); s.tick()
    def base(s):                                     # foot of the post, its angle, where the arm looks
        if s.stood: return s.stood[0], s.stood[2], s.stood[1], s.fv
        h = s.me.hand(); a = math.radians(s.me.ang); l = {1: 12, 2: 14, 3: 15}[s.L]; s.f = s.me.f; f = s.fv; return s.me.x + f * (h[0] - math.cos(a) * l), -(h[1] - math.sin(a) * l) + s.me.lift, s.me.ang, f
    def hook(s): x, u, a, f = s.base(); P, A, *_ = POST[s.L]; a = math.radians(a); b = a + math.pi / 2; q = P - 3; return x + f * (math.cos(a) * q + math.cos(b) * A), u - math.sin(a) * q - math.sin(b) * A
    def rope(s): return ROPE[s.L] + s.out + (5 if s.rider and s.L == 1 else 0)
    def tick(s):
        s.fv += max(-.22, min(.22, s.f - s.fv)); s.swinground = math.sqrt(max(0, 1 - s.fv * s.fv)) * 9
        if s.mode == 'round': s.fv = math.cos(s.phi)          # the arm turns with it
        hx, hu = s.hook(); H = CAGE[s.L][0]; r = s.rope() + H * .6; s.hot = max(0, s.hot - 1)
        if s.mode == 'free': s.x += s.vx; s.up += s.vu; s.vu -= .5; s.tilt += s.vx * 5; s.trail.append((s.x, s.up + H * .5, s.c.t)); del s.trail[:-8]; return
        if s.old: vx, vu = hx - s.old[0], hu - s.old[1]; ax = max(-1.6, min(1.6, vx - s.oldv)) if abs(vx) < 9 else 0; s.oldv = vx if abs(vx) < 9 else 0
        else: ax = 0
        s.old = (hx, hu)
        if s.mode == 'hang':
            for _ in range(2): s.w += -G / r * math.sin(s.th) - ax * .32 / r * math.cos(s.th) - DAMP * (24 if s.quiet else 1) * s.w; s.w = max(-.3, min(.3, s.w)); s.th += s.w
            if abs(s.th) > 1.9: s.w *= .8
        if s.mode == 'over': s.th += s.w * 2
        if s.mode == 'round': s.x = hx + math.cos(s.phi) * math.sin(s.cone) * (r + 3); s.side = math.sin(s.phi) * (math.sin(s.cone) * (r + 3) + POST[s.L][1]) * .5; s.up = hu - math.cos(s.cone) * r + H * .6; s.tilt = math.degrees(math.atan2((s.x - hx), max(4, hu - s.up)))
        elif s.mode != 'gone': s.side = s.swinground; s.tilt = math.degrees(s.th); s.x = hx + math.sin(s.th) * s.rope(); s.up = max(H if s.out else 0, hu - math.cos(s.th) * s.rope())
        cx, cu = s.x + math.sin(math.radians(s.tilt)) * H * .55, s.up - math.cos(math.radians(s.tilt)) * H * .55; s.mid = (cx, cu); s.trail.append((cx, cu - s.side, s.c.t)); del s.trail[:-8]; s.strike()
    def speed(s): return math.dist(s.trail[-1][:2], s.trail[-2][:2]) if len(s.trail) > 1 else 0
    def strike(s):                                   # what it goes through it strikes, by how fast it is
        v = s.speed(); c = s.c; H, W = CAGE[s.L]
        if v < 2.2 or s.mode == 'gone' or not s.on: return
        for f in list(c.foes):
            if f.hidden or f is s.who or s.hits.get(f, -99) > c.t - 11 or abs(f.x - s.mid[0]) > W * .5 + f.w * .7 + v * .5 or abs(f.y - s.me.y - s.side) > 12 or s.mid[1] - H * .5 > f.high * 2.2 + f.lift: continue
            s.hits[f] = c.t; s.hot = 6; way = 1 if s.trail[-1][0] > s.trail[-2][0] else -1; s.on(f, v, way)
    def draw(s, sc, t):
        me = s.me; L = s.L; x, u, a, f = s.base(); P, A, T, tones = POST[L]; X0, Y0 = round(me.x), round(s.stood[3] if s.stood else me.y); ar = math.radians(a); d = (math.cos(ar), math.sin(ar)); e = (-d[1], d[0]); at = lambda p, q: (x - X0 + f * (d[0] * p + e[0] * q), -u + d[1] * p + e[1] * q); g = {}
        line(g, at(P - 9 - L, 0), at(P - 3, 6 + 2 * L), 1.6, tones[1:3]); line(g, at(0, 0), at(P, 0), T, tones[:3] if L < 3 else 'ynk'); line(g, at(P - 3, -2), at(P - 3, A + 1), T * .8, tones[:3] if L < 3 else 'ynk')
        for q in ((.3, .62) if L < 3 else (.12, .28, .44, .6, .76)): p = at(P * q, -T / 2); r_ = at(P * q, T / 2); line(g, p, r_, 1.2, 'yb'[:1] if L == 2 else 'w' if L == 1 else 'b')
        if L == 3: p = at(P - 3, A * .5); g[round(p[0]), round(p[1])] = 'W'
        g = {q: v for q, v in g.items() if q[1] <= 1}; sc.put(Cell(ink(g), True), X0, Y0, shadow=False, z=-.4 if not s.stood else .1)
        for i in range(3, P, 3): p = at(i, 0); s.stood and i == 3 and sc.flat(Cell({(i_, j): 'g' for i_ in range(-6, 20) for j in range(-1, 2)}), X0 + p[0], Y0 + 1)
        if s.mode == 'gone': return
        hx, hu = s.hook(); Y = Y0 + s.side; n = max(2, round(math.dist((hx, hu), (s.x, s.up)))); k = {}
        for i in range(n + 1 if s.mode != 'free' else 0):    # links on edge and flat in turn, sagging behind the swing
            q = i / n; px_, py_ = lerp(hx, s.x, q) - X0, -lerp(hu, s.up, q) + s.side * q; b = math.sin(q * math.pi) * s.w * -14; X, Y_ = round(px_ + b), round(py_)
            k.update([{(X, Y_): 'y'}, {(X, Y_): 'W'}, {(X - 1, Y_): 'y', (X + 1, Y_): 'b', (X, Y_): 'k'}, {(X - 1, Y_): 'W', (X + 1, Y_): 'b', (X, Y_): 'k'}][i % 4])
        who = s.inside(); H, W = CAGE[L]; g = cage(L, s.tilt, t, 0 if s.who or s.rider else s.door * (.75 + .25 * math.sin(t * .2 + s.w * 20)), who, s.bent, s.rider)
        for i, (r_, tone) in enumerate((((W * .6, 'g'),) if L < 3 else ((W * .6, 'g'),))): sc.flat(Cell({(i_, j): tone for i_ in range(-20, 21) for j in range(-3, 4) if (i_ / r_) ** 2 + (j / 2.6) ** 2 <= 1}), s.x, Y + 1)
        if L == 3:                                   # cold light out of it, its bars lie over the grass as shadows
            m = s.mid[0] if s.mode != 'free' else s.x; R = 26; sc.flat(Cell({(i_, j): 'g' if abs(((i_ - (m - s.x)) / (1 + abs(j + 5) * .12) + 40) % 6 - 3) < 1.1 else 'y' for i_ in range(-R, R + 1) for j in range(-5, 9) if math.hypot(i_, (j - 1) * 3) < R * (.75 + .1 * math.sin(t * .2)) and (abs(((i_ - (m - s.x)) / (1 + abs(j + 5) * .12) + 40) % 6 - 3) < 1.1 or kept(i_ + round(s.x), j + round(Y), .3))}, True), s.x, Y)
        sc.put(Cell(ink(k), True), X0, Y0, shadow=False, z=.6 + s.side); g = {(q[0], q[1]): v for q, v in g.items() if q[1] - s.up <= 3}; g = {q: 'W' if s.hot > 4 and v not in 'k' else v for q, v in g.items()}; sc.put(Cell(ink(g), True), s.x, Y, lift=s.up, shadow=False, z=.8)
        T_ = [q for q in s.trail if t - q[2] <= 7]
        if len(T_) > 2 and s.speed() > 2.6:          # its smear: as wide as the cage, bars of it left hanging in the air
            way = curve([(p - X0, -q) for p, q, _ in T_]); N = len(way); m = {}
            for i, (p, q) in enumerate(way[:-4]):
                z = (i + 1) / N; b = way[min(N - 1, i + 2)]; o = math.dist((p, q), b) or 1; ux, uy = -(b[1] - q) / o, (b[0] - p) / o; w = H * .5 * z ** .6
                for j in range(-round(w * 2), round(w * 2) + 1):
                    v = j / 2; stripe = abs((v / max(1, w) * (1 + L) + 9) % 2 - 1) < (.3 + .35 * z)
                    if stripe and z > .25 + .3 * soft(i, v, 3): Q = round(p + ux * v), round(q + uy * v); Q[1] <= 2 and m.setdefault(Q, SMEAR[L][0] if z > .75 else SMEAR[L][1] if z > .5 else SMEAR[L][2])
            sc.put(Cell(m, True), X0, Y0, shadow=False, z=.5 + min(0, s.side))
    def inside(s):
        if s.rider and s.L == 1:                     # sits in the hoop, a hand on its chain, his head hangs
            p = P(sink=1, lean=.16, head=(1, 1), tilt=16, near=(3, -17) if not s.lash else (10, -6), far=(6, -4) if not s.lash else (9, -3), feet=((3, 1), (5, 0)), hide=('tip',)); return {(s.me.f * x, y + 5): c for (x, y), c in zombie.cell(1, 'right', p).px.items()}
        if s.rider:                                  # he sits in it, one arm out between the bars
            p = P(sink=4, lean=.12, head=(0, 1), near=(6, -3) if not s.lash else (10, 0), far=(4, -5) if not s.lash else (9, -3), feet=((-3, 0), (3, 0)), hide=('sword', 'tip') if s.L == 3 else ('tip',)); g = zombie.cell(s.L, 'right', p).px; return {(f_ * x, y + 2): c for f_ in (s.me.f,) for (x, y), c in g.items()}
        if not s.who: return
        t = s.c.t; J = CRAB('jab') if s.bent and t // 3 % 5 < 3 else CRAB('idle'); q = J[(t // 3) % len(J)]; q = q.flip() if (s.w < 0) != (t // 23 % 2) else q; return {(x, y): c for (x, y), c in squash(q, .72 if s.L < 3 else .85, .8).px.items()}
    def feed(s, k): s.w += k * (1 if s.w > .004 or abs(s.w) <= .004 and s.th < 0 else -1)
CARRY = {1: (P(near=(6, -11), far=(-3, -6), lean=.06), -58), 2: (P(near=(6, -11), far=(-3, -6), lean=.1, sink=1), -60), 3: (P(near=(6, -11), far=(-3, -5), lean=.14, sink=1, head=(1, 1)), -62)}
class Him(Zombie):
    def __init__(s, c, x, y, level, dir='right'): r, a = CARRY[level]; super().__init__(c, x, y, level, dir, rest=r, ang=a); s.rig = Rig(s)
    def tick(s):
        super().tick(); s.rig.tick(); c, L, R = s.c, s.level, s.rig; t = c.t
        if R.mode in ('gone', 'free'): return
        if L == 1 and t % 11 == 0 and R.speed() > .8: c.bit(R.x, s.y + 1, R.up, 0, 0, 0, .1, 26, 'ouw', shape='flake', sway=.3, rest=10)
        if L == 2 and t % 9 == 0 and R.speed() > .8: c.burst('ssou', R.x, s.y + 1, R.up, 2, .8, lift=.6, life=12, shape='flake')
        if L == 3 and t % 4 == 0: c.rise_('WyyB'.replace('B', 'b'), R.x, s.y + 1, max(2, R.up - 14), 1, 7, .4, 26, shape='shard', sway=.4)
H_ = dict(near=(6, -11), far=(-3, -6))
def stage_(level, x, y=66): c = Stage(); c.sc.sky = (0, 4, 10)[level - 1]; me = Him(c, x, y, level); [me.rig.tick() for _ in range(40)]; return c, me
def film(c, g, name, most=240):
    end = []
    def run(): yield from g; end.append(len(c.sc.frames))
    c.run(run(), n=max(340, most)); c.sc._close(); n = end[0] if end else 340; print(name, 'needs', n) if n > most else None; return c.sc.frames[:min(n, most)]
def home(me, x, y=66, n=8):
    me.rig.on = None; me.rig.quiet = True
    if abs(me.x - x) > 3 or abs(me.y - y) > 3: yield from me.go(x - me.x, y - me.y, hold=H_, speed=1.4)
    me.dir = 'right'; yield from me.play(Key(me.rest, n, 0, 'both', ang=me.restang)); me.p = me.rest; me.calm = True
def arms(level):
    c, me = stage_(level, 70)
    def script(): yield from me.stand(12); yield from me.go(24, hold=H_); yield from me.stand(12); me.dir = 'left'; yield from me.stand(8); yield from me.go(-30, run=True, hold=H_); yield from me.stand(10); me.dir = 'right'; yield from me.go(6, hold=H_); yield from me.stand(8); me.rig.quiet = True; yield from me.stand(22)
    return film(c, script(), 'arms', 120)
class Crab(Foe):
    def wreck(s, power=1.6, n=9, way=0):             # its scrap is small and soon gone: the swing goes on over it
        if s.hidden: return
        c = s.c; s.stunned = 0; shatter(c, s, n, power, None, 1.8, 24, 3, way); c.burst('ember', s.x, s.y, s.high, 9, 2.2, lift=1.5, life=18); c.puff(s.x, s.y, s.high, 6, 'yybn', 14)
def bite(f, me, hit=None):                           # its blow, the game's own
    f.held_ = True; f.dir = 'right' if me.x > f.x else 'left'
    for i in range(8): f.lean = -.02 * f.f * i * (2 if f.big else 1); yield
    f.lean = .3 * f.f; (hit or (lambda: me.struck(f.f, 1.4 if f.big else 1)))(); yield from wait(5); f.lean = 0; f.held_ = False
def walkin(f, x, y, v=1.5): f.way = (x, y); f.speed = v
def blows(me, big=7, small=2, hard=5.2):             # a slow cage shoves, a fast one breaks
    def on(f, v, way):
        c = me.c; f.hits += 1 + (v > hard); c.jolt = max(c.jolt, 2 + (v > hard)); c.burst(IRON[me.level][:3], f.x, f.y + 1, 10, 4, 1.8, 0 if way > 0 else 180, 90, lift=1.5, life=14)
        if f.hits >= (big if f.big else small): f.wreck(1.5 + .1 * v, 11, way * .5)
        else: f.hit(way * (1 + v * .22), up=.28 * v if v > 3.5 else 0, stun=16, size=.8)
    return on
def phase(me, ahead_=True, most=15):                 # waits for the moment: it hangs back and begins to come
    R = me.rig
    for _ in range(most):
        if (R.th * me.f < -.06 and R.w * me.f > 0) if ahead_ else (R.th * me.f > .1 and R.w * me.f < 0): return
        yield
def jerk(me, k=.075, n=7):                           # light: a jerk of the post, his weight back, then into it
    R = me.rig; yield from me.play(Key(P(sink=2, lean=-.16, near=(3, -12), far=(-5, -6), feet=((-4, 0), (3, 0))), n - 3, -2, 'both', ang=me.restang - 12)); R.w += k * me.f * (1 if R.w * me.f > -.02 else -1); me.c.dust(me.x - 4 * me.f, me.y, 4, -me.f)
    yield from me.play(Key(P(sink=2, lean=.32, head=(1, 1), near=(8, -10), far=(-3, -6), feet=((-5, 0), (5, 0))), 3, 5, 'into', ang=me.restang + 12), Key(P(sink=1, lean=.2, near=(7, -10), far=(-3, -6), feet=((-4, 0), (4, 0))), 6, 0, ang=me.restang + 5))
def ready(me, n=6): yield from me.play(Key(me.rest, n, 0, 'both', ang=me.restang)); me.p = me.rest; me.calm = True
def tread(me, dx, k=.02):                            # light held: a step each time it comes, so each step feeds it
    R = me.rig; me.feed_ = True
    def f():
        while me.feed_:
            if R.mode == 'hang' and abs(R.th) < 1.15 and R.w * me.f > 0: R.w += k * me.f * .45
            yield
    keys.press('light'); keys.stick(1 if dx > 0 else -1); me.c.go(f()); yield from me.go(dx, hold=H_, speed=.9); me.feed_ = False; keys.let('light'); keys.stick()
def crash(me, x, r, power=1.6, big=3):               # where the cage comes down
    c, L = me.c, me.level; c.thud(x, me.y + 2, 1 + .25 * L); c.stop = 2; mark(c, x, me.y + 2, min(r, 15 + 3 * L))
    for f in list(c.foes):
        if not f.hidden and abs(f.x - x) < r + f.w * .6 and abs(f.y - me.y) < 13: f.hits += big; f.hits += 9 * (f.big and L == 2); (f.wreck(power, 13, .4 * (1 if f.x > x else -1)) if not f.big or f.hits >= 7 else f.hit(3 * me.f, stun=26, size=1.6))
    if L == 3: c.lit(x, me.y, 34, 6, 'W'); shards(c, x, me.y + 2)
    c.burst(IRON[L][:3], x, me.y + 2, 6, 7 + 3 * L, 2.6, lift=2.2, life=20)
def mark(c, x, y, r, life=56):                       # a torn dent in the sod: dark floor, its north side seen, the rim thrown up
    seed = random.randrange(40); d = {}
    for i in range(-round(r) - 3, round(r) + 4):
        for j in range(-round(r * .4) - 2, round(r * .4) + 3):
            q = math.hypot(i, j * 2.7) / (r * .85) + (soft(i + seed, j * 2, seed) - .5) * .5
            if q < 1.12: d[i, j] = (q, 'k' if q < .5 or q < .72 and j < 0 else 'w' if q < .74 else 'g')
    fx(c, life, lambda k, sc: sc.flat(Cell({q: v for q, (e, v) in d.items() if noise2(*q, seed) > (k / life - .55) * 2.3 - e * .3}), x, y))
def shards(c, x, y, n=9):                            # level 3: the light in it breaks out along the ground, in long uneven splinters
    seed = random.randrange(40)
    def d(k, sc):
        g = {}
        for i in range(n):
            a = i / n * math.tau + noise2(i, seed); l = (15 + 16 * noise2(i, seed + 1)) * ss((k + 2) / 5); a0 = l * ss((k - 3) / 9)
            for j in range(round(a0), round(l)): w = 1.8 * (1 - j / l) + .3; [g.__setitem__((round(math.cos(a) * j), round(math.sin(a) * j * .45 + b)), 'W' if k < 6 else 'y') for b in range(-round(w), round(w) + 1)]
        sc.flat(Cell({**{(p, q + 1): 'b' for p, q in g if (p, q + 1) not in g}, **g}, True), x, y)
    fx(c, 13, d)
def over(me, turns=1):                               # heavy: stops dead; it does not: back, over the top, and down before him
    R, c, L = me.rig, me.c, me.level; f = me.f; yield from me.play(Key(P(sink=3, lean=-.24, head=(-1, 0), near=(4, -12), far=(3, -10), feet=((-5, 0), (4, 0))), 4, 3, 'out', ang=me.restang - 6)); c.dust(me.x + 5 * f, me.y, 8, f); R.mode = 'over'; end = f * (-math.tau * turns + .62); t0 = R.th; n = 15 + 9 * (turns - 1); on, R.on = R.on, None
    for i in range(n):
        q = (i + 1) / n; R.w = 0; R.th = lerp(t0, end, q ** 1.7); R.out = (R.hook()[1] - ROPE[L] * math.cos(.62) - CAGE[L][0] * .92) * ss((q - .82) / .18) if q > .82 else 0
        k = ss((q - .55) / .45); me.p = P(sink=3, lean=lerp(-.24, .5, k), head=(1, 1), near=(lerp(4, 10, k), lerp(-13, -9, k)), far=(4, -9), feet=((-6, 0), (5, 0))); me.ang = lerp(me.restang - 8, me.restang + 14, k); yield
    R.hot = 6; crash(me, R.mid[0], 13 + 3 * L); yield from me.play(Key(me.p, 7)); R.th -= -f * math.tau * turns; R.th = math.remainder(R.th, math.tau); R.mode = 'hang'; R.w = 0
    for i in range(8): R.out *= .6; yield
    R.out = 0; R.on = on
def ram(me, dx=9):                                   # the post goes into the grass
    R, c = me.rig, me.c; f = me.f; yield from me.play(Key(P(sink=0, lean=-.14, near=(7, -14), far=(5, -10), feet=((-3, 0), (3, 0))), 6, 0, 'both', ang=-88)); x = R.base()[0]; u = R.base()[1]; x1 = me.x + f * dx; hold = P(sink=3, lean=.2, head=(1, 1), near=(9, -8), far=(8, -12), feet=((-4, 0), (4, 0))); a = me.p
    for i in range(4): q = ((i + 1) / 4) ** 2; R.stood = (lerp(x, x1, q), -90, lerp(u, -2, q), me.y); me.p = a.mix(hold, q); yield
    c.thud(x1, me.y, .9); c.jolt = 4; mark(c, x1, me.y + 1, 6, 80); yield from me.play(Key(hold, 2))
def pull(me):                                        # and out again, over the shoulder
    R, c = me.rig, me.c; x1 = R.stood[0]
    if abs(me.x - (x1 - 9 * me.f)) > 3: me.dir = 'right'; yield from me.go(x1 - 9 - me.x, speed=1.6, turn=False)
    me.dir = 'right'; hold = P(sink=3, lean=.1, near=(9, -7), far=(8, -11), feet=((-4, 0), (4, 0))); yield from me.play(Key(hold, 4)); a0 = R.stood[1]; me.ang = -90; me.p = P(near=(7, -13)); bx, _, bu, _ = *R.base()[:1], 0, R.base()[1], 0; st = R.stood; me.p = hold; q0 = R.th; R.stood = None; me.ang = -90
    c.burst('dirt', x1, me.y, 2, 7, 1.6, lift=2.2, shape='chip', rest=24, glow=False); yield from me.play(Key(P(sink=1, near=(7, -12), far=(3, -8)), 4, 0, 'out', ang=-84)); yield from ready(me, 6)
def round_(me, turns=2, on=None):                    # heavy held: it goes round the post, wide and flat, lower each turn
    keys.press('heavy', me.level); R, c, L = me.rig, me.c, me.level; yield from me.play(Key(P(sink=2, lean=-.12, near=(3, -13), far=(-4, -7)), 6, 0, 'both', ang=me.restang - 10)); keys.stage(1); yield from ram(me); [keys.stage(i + 1) for i in range(L)]; keys.let('heavy'); R.mode = 'round'; R.phi = 0 if me.f > 0 else math.pi; n = 12 * turns; me.z = 0
    for i in range(n):
        q = i / n; R.phi += lerp(.26, .46, math.sin(min(1, q * 1.5) * math.pi * .5)) * (1 if q < .85 else 1 - (q - .85) * 4); R.cone = lerp(.5, 1.32, ss(q * 5)) if q < .2 else lerp(1.32, .75, ss((q - .3) / .7)); R.out = 7 * ss(q * 4); R.stood = (*R.stood[:2], lerp(-2, -17, ss(q * 1.5)), R.stood[3]); me.p = P(sink=3, lean=.2 + .06 * math.sin(R.phi), head=(1, 1), near=(9, -8), far=(8, -12), feet=((-4, 0), (4, 0)))
        if i % 3 == 0: c.burst('turf', R.x, me.y + R.side, 0, 2, 1.2, math.degrees(R.phi) + 90, 60, lift=1, shape='leaf', rest=10, glow=False)
        yield
    hx, hu = R.hook(); R.mode = 'hang'; R.th = math.asin(max(-.95, min(.95, (R.x - hx) / (R.rope() + 9)))); R.w = 0; o = R.stood
    for i in range(6): k = ss((i + 1) / 6); R.out = 7 * (1 - k); R.stood = (*o[:2], lerp(o[2], -2, k), o[3]); me.p = P(sink=3 - k, lean=.2 - .25 * k, near=(9, -7 - 3 * k), far=(8, -11 - 3 * k), feet=((-4, 0), (4, 0))); i % 2 == 0 and c.burst('dirt', o[0], me.y, 1, 3, 1.2, lift=1.6, shape='chip', rest=16, glow=False); yield
    yield from pull(me)
A_ = lambda c, x, y=66, **k: Crab(c, x, y, **k)
def a_1(c, me):
    R = me.rig; R.on = blows(me, small=3); A = A_(c, 168); walkin(A, 125, 66, 1.4); B = A_(c, 206, 64); keys.say('light: a jerk of the post, and it swings'); yield from me.stand(5)
    for i in range(3): yield from phase(me, i > 0); keys.tap('light'); i == 1 and keys.say('in its time, each jerk swings it higher'); yield from jerk(me, (.09, .07, .08)[i])
    walkin(B, 150, 66, 1.5); keys.say('light held: he walks in time, it goes on'); yield from tread(me, 20); yield from phase(me, False); keys.tap('heavy'); keys.say('heavy: he stops dead. it goes over the top'); walkin(B, R.hook()[0] + 9 + me.f * 3, 66, 3); yield from over(me); yield from ready(me)
    D = A_(c, 186, 74); E = A_(c, -12, 60, dir='right'); walkin(D, me.x + 38, 73, 2.6); walkin(E, me.x - 24, 60, 2.9); D.hits = E.hits = 2; yield from me.stand(2); keys.say('heavy held: post in, round it goes'); yield from round_(me, 2); yield from home(me, 70); yield from me.stand(5)
def a_2(c, me):
    R = me.rig; R.on = blows(me, big=16, small=2); G = A_(c, 170, big=True); walkin(G, 120, 66, 2); B = A_(c, 200, 74); walkin(B, 158, 73, 1.2); keys.say('the big one takes many: keep it swinging'); yield from me.stand(5)
    for i in range(3): yield from phase(me, i > 0); keys.tap('light'); i == 1 and c.go(bite(G, me)); i == 2 and keys.say('his blow does not stop it, it feeds it'); yield from jerk(me, (.09, .08, .08)[i])
    keys.say('light held: into it, blow after blow'); yield from tread(me, 8, .03); yield from phase(me, False); keys.tap('heavy'); keys.say('heavy: over the top, down on its head'); yield from over(me); yield from ready(me)
    D = A_(c, -12, 60, dir='right'); walkin(D, me.x - 24, 61, 2); keys.say('heavy held: round the post, all of them'); yield from round_(me, 2); yield from home(me, 66); yield from me.stand(5)
def a_3(c, me):
    R = me.rig; R.on = blows(me, big=8, small=2); A = A_(c, 160); walkin(A, 124, 66, 1.8); B = A_(c, -14, 68, dir='right'); walkin(B, 52, 67, 1.7); G = A_(c, 220, big=True); keys.say('at the wrong moment it only dies down'); yield from me.stand(8); keys.tap('light'); yield from jerk(me, .1); yield from phase(me, False); keys.tap('light'); yield from jerk(me, -.02, 5)
    c.go(bite(B, me)); yield from phase(me); keys.tap('light'); keys.say('in time: it breaks what it meets'); walkin(G, 142, 66, 1.4); yield from jerk(me, .1); me.dir = 'left'; me.p = me.rest; yield from wait(9); keys.tap('light'); yield from jerk(me, .1); yield from me.stand(3); me.dir = 'right'; yield from me.stand(6); yield from tread(me, 14, .03)
    keys.tap('heavy'); keys.say('heavy: over the top, twice'); yield from over(me, 2); yield from ready(me); D = A_(c, 196, 74); walkin(D, me.x + 40, 74, 2.6); E = A_(c, -12, 60, dir='right'); walkin(E, me.x - 26, 60, 3); G.hits = max(G.hits, 5); keys.say('heavy held: the cold cage goes round'); yield from round_(me, 2); yield from home(me, 78); yield from me.stand(2)
def a(level): c, me = stage_(level, (70, 66, 78)[level - 1]); return film(c, [a_1, a_2, a_3][level - 1](c, me), f'a{level}')
# b) Locked In
def free_all(me): me.rig.who = None
def snap(me):                                        # who is locked in strikes through the bars at all that comes near, also at rest
    R, c = me.rig, me.c; f0 = {}
    def go():
        while True:
            if R.who and R.mode in ('hang', 'over'):
                H, W = CAGE[me.level]
                for f in list(c.foes):
                    if f.hidden or f is R.who or c.t - f0.get(f, -99) < 16 or abs(f.x - R.mid[0]) > W * .5 + f.w + 5 + R.bent or abs(f.y - me.y) > 13 or R.up - H > f.high * 1.8: continue
                    f0[f] = c.t; way = 1 if f.x > R.mid[0] else -1; f.hits += 1; claw(c, R.mid[0] + way * W * .4, me.y, max(6, R.mid[1] - 3), way, 1 + .2 * R.bent)
                    if f.hits >= (12 if f.big else 2): f.wreck(1.7, 11, way * .5)
                    else: f.hit(way * 1.8, up=1, stun=15)
            yield
    c.go(go())
def claw(c, x, y, up, way, size):                    # a pincer out between the bars: three frames, its bite a bent pair of blades
    def d(k, sc):
        L = (8, 13, 11, 5)[k] * size; g = {}
        for m in (-1, 1):
            for i in range(round(L * 2)): e = i / L / 2; o = m * math.sin(e * math.pi) * (4.5 if k < 1 else 2.2) * size; w = 1.6 * (1 - e) + .4; [g.__setitem__((round(way * e * L), round(o + j)), 'W' if k == 1 or j * m > 0 else 'y' if e > .4 else 'b') for j in (-w, -w / 2, 0, w / 2, w)]
        sc.put(Cell(ink(g), True), x, y + 3, lift=up, shadow=False, z=3)
    fx(c, 4, d)
def drop(me, foe):                                   # heavy: straight down off its hook, over who stands under it, and shut
    R, c, L = me.rig, me.c, me.level; H = CAGE[L][0]; yield from me.play(Key(P(sink=0, lean=-.1, near=(6, -14), far=(-3, -7)), 6, 0, 'both', ang=me.restang - 8)); R.w *= .2; big = foe and foe.big and abs(foe.x - 9 * foe.f * -1 - R.hook()[0]) < 24; low = R.hook()[1] - ROPE[L] - (34 if big else H if L > 1 else 9); R.mode = 'fall'
    for i in range(4): R.out = max(0, low) * ((i + 1) / 4) ** 2; R.th *= .4; R.w = 0; me.p.sink = i * .8; yield
    ok = foe and not foe.hidden and abs(foe.x - R.x) < (26 if foe.big else 14); big or (c.thud(R.x, me.y + 1, .7 + .2 * L), mark(c, R.x, me.y + 2, CAGE[L][1] * .7)); R.hot = 6; c.burst(IRON[L][:3], R.x, me.y + 2, 26 if big else 6, 8, 2, lift=1.6, life=16)
    if ok and not foe.big: foe.hidden = True; R.who = foe; R.bent = 0; R.door = 0
    if ok and foe.big: foe.held_ = True; foe.grip = R; foe.stunned = 0
    if ok and foe.big: R.th = 0; yield from me.play(Key(P(sink=1, lean=-.1, near=(6, -16), far=(-4, -8), feet=((-5, 0), (4, 0))), 5, 0, ang=me.restang - 16))
    else: yield from me.play(Key(P(sink=3, lean=.25, near=(7, -9), far=(4, -8), feet=((-5, 0), (4, 0))), 8, 0, ang=me.restang + 8))
    o = R.out
    for i in range(10 if not (ok and foe.big) else 0): R.out = o * (1 - ss((i + 1) / 10)); i % 3 == 0 and c.burst('spark', R.x, me.y, R.up, 1, 1, lift=.5, life=8); yield
    R.mode = 'hang' if not (ok and foe.big) else 'fall'; yield from ready(me, 5) if R.mode == 'hang' else wait(1)
def wild(me, n=30):                                  # light held: he lowers it over them; it reaches out on both sides
    R = me.rig; keys.press('light'); yield from me.play(Key(P(sink=3, lean=.26, near=(9, -9), far=(5, -8), feet=((-5, 0), (5, 0))), 6, 3, 'both', ang=me.restang + 12)); 
    for i in range(n): R.w += .012 * math.sin(i * .7); yield
    keys.let('light')
def sling(me, x1):                                   # heavy held: swings it up and lets it go; it opens where it lands
    R, c, L = me.rig, me.c, me.level; keys.press('heavy', L)
    for i in range(L): yield from me.play(Key(P(sink=2, lean=-.2, near=(2, -13), far=(-5, -7), feet=((-4, 0), (3, 0))), 6 if not i else 4, 0, 'both', ang=me.restang - 14)); R.w -= .06 * me.f; keys.stage(i + 1)
    keys.let('heavy'); R.w += .16 * me.f; yield from me.play(Key(P(sink=2, lean=.4, head=(1, 1), near=(10, -11), far=(-4, -8), feet=((-6, 0), (6, 0))), 5, 6, 'into', ang=me.restang + 18)); yield from until(lambda: R.th * me.f > .35 or R.w * me.f < 0); me.calm = False
    n = 17; H = CAGE[L][0]; R.mode = 'free'; R.vx = (x1 - R.x) / n; R.vu = (H * .8 - R.up) / n + .25 * n; R.trail.clear()
    for i in range(n): yield
    R.mode = 'gone'; c.go(pieces(c, L, x1, me.y)); w = R.who; R.who = None; crash(me, x1, 24 + 3 * L, 1.9)
    if w: w.hidden = False; w.x, w.y, w.lift = x1, me.y, 0; w in c.foes or c.foes.append(w); w.wreck(1.5, 8, .4 * me.f)
    yield from me.play(Key(P(sink=3, lean=.3, near=(8, -9), far=(3, -7)), 8)); yield from ready(me, 6)
def pieces(c, L, x, y):                              # its bars, thrown apart, bent
    A, B, C_, D = IRON[L]
    for i in range(4 + L): a = i * 2.4; c.pieces.append(Piece(ink({(min(j, 5) - 3, -max(0, j - 5)): A if j < 3 else B if j < 6 else C_ for j in range(6 + L)}), x, y + 1, 6, math.cos(a) * 1.9, math.sin(a) * .6, 2.2 + noise2(i, 1) * 1.8, spin=.18, rest=22))
    yield
def regrow(me):                                      # the chain runs back in, another hoop comes up out of the grass on it
    R, c, L = me.rig, me.c, me.level; R.th = .1; R.w = 0; R.bent = 0; R.door = .8; H = CAGE[L][0]; R.mode = 'hang'; R.out = R.hook()[1] - ROPE[L] - 1; o = R.out; mark(c, R.hook()[0], me.y + 1, 8 + 2 * L, 40)
    for i in range(12): R.out = o * (1 - ss((i + 1) / 12)); i % 2 == 0 and c.burst('dirt', R.x, me.y, 1, 2, 1, lift=1.4, shape='chip', rest=10, glow=False); yield
    R.out = 0
def under(me, f, v=1.6): f.way = lambda: (me.rig.hook()[0], me.y); f.speed = v
def b_1(c, me):
    R = me.rig; snap(me); A = A_(c, 150); under(me, A, 2); B = A_(c, 206, 66); D = A_(c, 230, 70); keys.say('heavy: down over a small one, and shut'); yield from me.stand(18); keys.tap('heavy'); walkin(B, 142, 66, 1.4); yield from drop(me, A); keys.say('it is locked in now, and snaps at its own')
    for i in range(3): yield from phase(me, i > 0); keys.tap('light'); i == 1 and keys.say('light: swings it into them. it gets wilder'); R.bent += .8; yield from jerk(me, .07)
    walkin(D, me.x + 48, 69, 2.4); keys.say('light held: lowers it, it snaps at all near'); E = A_(c, 224, 74); walkin(E, me.x + 78, 76, 2.8); yield from wild(me, 26); yield from ready(me, 5)
    F = A_(c, 200, 62); H = A_(c, 214, 72); walkin(F, 150, 64, 2.4); walkin(H, 158, 72, 2.4); keys.say('heavy held: slings it, it bursts among them'); yield from sling(me, 152); yield from regrow(me); yield from home(me, 62); yield from me.stand(8)
def b_2(c, me):
    R = me.rig; snap(me); G = A_(c, 140, big=True); G.way = lambda: (R.hook()[0] + 9, 66); G.speed = 2.2; G.dir = 'left'; keys.say('the big one: the cage takes only its hammer'); yield from me.stand(13); c.go(bite(G, me)); yield from me.stand(3); keys.tap('heavy'); yield from drop(me, G); keys.say('its hammer is locked in, it only pulls'); G.stunned = 0
    for i in range(14): z = math.sin(i * .9); R.out = max(0, R.hook()[1] - ROPE[2] - 35); R.th = .13 * z; G.x += (R.x + 9 - G.x) * .45; G.lean = .1 * z; R.hot = 6 * (i % 7 == 0); i % 7 == 0 and c.burst('spark', R.x, me.y + 1, 26, 4, 1.6, lift=.8, life=10); me.p = P(sink=1 + z, lean=-.1 - .06 * z, near=(6 - z, -16), far=(-4, -8), feet=((-5, 0), (4, 0))); yield
    yield from ready(me, 3)
    G.lean = 0; G.grip = None; R.mode = 'hang'; o = R.out; G.hit(3, stun=30)
    for i in range(8): R.out = o * (1 - (i + 1) / 8); yield
    R.out = 0; B = A_(c, -12, 66, dir='right'); G.way = (150, 66); G.held_ = False; me.dir = 'left'; walkin(B, 14, 66, 3); yield from me.stand(5); under(me, B, 2.6); keys.say('heavy: a small one, now it fights for him'); yield from me.stand(6); keys.tap('heavy'); yield from drop(me, B); me.dir = 'right'; G.way = lambda: (me.x + 46, 66); yield from me.stand(3)
    for i in range(2): yield from phase(me, most=9); keys.tap('light'); R.bent += 1; yield from jerk(me, .08)
    keys.say('heavy held: into the big one with it'); G.hits = 7; yield from sling(me, G.x - 6); yield from regrow(me); yield from home(me, 66); yield from me.stand(3)
def b_3(c, me):
    R = me.rig; snap(me); A = A_(c, 150); under(me, A, 2.4); B = A_(c, -14, 68, dir='right'); G = A_(c, 214, big=True); D = A_(c, 206, 73); keys.say('heavy: one of them, for him, against its will'); yield from me.stand(14); keys.tap('heavy'); walkin(B, 52, 67, 1.6); yield from drop(me, A); c.go(bite(B, me)); walkin(D, 136, 72, 1.8); walkin(G, 156, 66, 1.4)
    keys.tap('light'); R.bent += 1; yield from jerk(me, .1); me.dir = 'left'; yield from me.stand(9); keys.tap('light'); keys.say('light: whoever it swings past, it bites'); R.bent += 1; yield from jerk(me, .08); yield from me.stand(3); me.dir = 'right'; yield from me.stand(7); keys.press('light'); keys.stick(1); yield from me.go(12, hold=H_); keys.let('light'); keys.stick(); keys.say('light held: lowered over them, wild'); E = A_(c, 220, 62); walkin(E, 140, 62, 2.4); R.bent += 1; yield from wild(me, 22); c.go(bite(G, me)); yield from ready(me, 6)
    F = A_(c, 230, 74); walkin(F, 160, 73, 3); G.hits = 7; keys.say('heavy held: it flies, it opens, cold'); yield from sling(me, 150); yield from regrow(me); yield from home(me, 76); yield from me.stand(6)
def b(level): c, me = stage_(level, (62, 66, 76)[level - 1]); return film(c, [b_1, b_2, b_3][level - 1](c, me), f'b{level}')
# c) Hung Up
def climb(me):                                       # heavy again and again the same: the post stands, he is in it
    R, c, L = me.rig, me.c, me.level; f = me.f; yield from ram(me, 8); x1 = R.hook()[0]; x0 = me.x; R.w = 0; R.th = 0; a = me.p; R.on = None
    for i in range(9): q = ss((i + 1) / 9); me.x = lerp(x0, x1, q); me.p = a.mix(P(sink=2, lean=.3, near=(8, -14), far=(6, -12), feet=((-3, -3), (3, -1))), q); me.lift = 5 * math.sin(q * math.pi / 2); yield
    me.hidden = True; me.lift = 0; me.shut = dict(me.chains); me.chains = {}; R.rider = True; R.w = .05 * f; c.burst(IRON[L][:3], x1, me.y + 1, 14, 5, 1.4, lift=1, life=12)
    for i in range(5): me.x = x1; yield
def swung(me, big=6):                                # he strikes with the whole cage; with his arms out he takes one along
    base = blows(me, big, 2, 4.5)
    def on(f, v, way):
        if me.rig.lash and not f.big and not me.took and f.hits: me.took = f; f.held_ = True; f.stunned = 40; return
        base(f, v, way)
    return on
def blow_(me, way, k=.085):                          # their blow lands on the cage and sends him out, further each time
    R, c = me.rig, me.c; R.w += k * way; R.hot = 4; c.burst('spark', R.mid[0] - way * 6, me.y + 1, R.mid[1], 7, 2, 0 if way > 0 else 180, 90, lift=1.2, life=14); c.jolt = max(c.jolt, 2)
def hang(me, n, kicks=(), tap=True):                 # in the cage: the feet push off the grass at the lowest point
    R, c = me.rig, me.c
    for i in range(n):
        if i in kicks: keys.tap('light'); R.w += .06 * (1 if R.w >= 0 else -1); c.burst('turf', R.x, me.y, 0, 5, 1.6, 180 if R.w > 0 else 0, 80, lift=1.4, shape='leaf', rest=12, glow=False); c.dust(R.x, me.y, 5, -1 if R.w > 0 else 1)
        if me.took: f = me.took; f.x, f.lift = R.mid[0] + 13 * (1 if R.w > 0 else -1), max(0, R.up - CAGE[me.level][0]); f.vx = f.vu = 0; f.turn = R.tilt
        yield
def lash(me, n):                                     # light held: his arms hang out
    keys.press('light'); me.rig.lash = 1; yield from hang(me, n); keys.let('light'); me.rig.lash = 0; f = me.took; me.took = None
    if f: f.hits += 1; f.held_ = False; f.turn = 0; f.hit(4 * (1 if me.rig.w > 0 else -1), up=3, spin=20); me.c.go(after(13, _end(f)))
def _end(f): f.lift = 0; f.wreck(1.6, 9); yield
def out_(me, x):                                     # he gets up out of it where it came down
    R, c, L = me.rig, me.c, me.level; me.hidden = False; me.chains = me.shut; me.x = x; me.dir = 'right'; me.calm = False; R.rider = False; [setattr(ch, 'at', me.anchor(q)) for q, ch in me.chains.items()]
    for ch in me.chains.values(): dx = me.x - ch.p[0][0]; ch.p = [[p[0] + dx, p[1], p[2]] for p in ch.p]; ch.o = [q[:] for q in ch.p]
    me.p = P(sink=4, lean=.6, head=(2, 2), near=(6, -1), far=(8, -2), feet=((-5, 0), (3, 0))); yield from me.play(Key(P(sink=4, lean=.6, head=(2, 3), near=(6, -1), far=(8, -2), feet=((-5, 0), (3, 0))), 7), Key(P(sink=2, lean=.2, near=(3, -3), far=(4, -4)), 7, 0, 'both')); me.calm = True; me.p = P()
def letgo(me, x1):                                   # heavy: the chain lets go at the end of the swing
    R, c, L = me.rig, me.c, me.level; f = 1 if x1 > R.stood[0] else -1; yield from until(lambda: R.w * f < 0 or R.th * f > .85); n = 13; R.mode = 'free'; R.vx = (x1 - R.x) / n; R.vu = (CAGE[L][0] * .9 - R.up) / n + .25 * n; R.trail.clear()
    for i in range(n): R.tilt = f * 60 * (1 - i / n); yield
    R.mode = 'gone'; R.rider = False; c.go(pieces(c, L, x1, me.y)); crash(me, x1, 25 + 2 * L, 1.8); yield from out_(me, x1)
def fell(me):                                        # heavy held: his weight over the point: the whole post goes over, slow and then not
    R, c, L = me.rig, me.c, me.level; keys.press('heavy', L); f = R.f
    for i in range(L): R.w += .05 * f; keys.stage(i + 1); yield from hang(me, 7)
    keys.let('heavy'); x, a, u, y = R.stood; n = 17; R.on = None
    for i in range(n): q = ((i + 1) / n) ** 2.4; R.stood = (x, lerp(-90, -3, q), u, y); R.mode = 'fall'; R.th = f * .5 * q; R.w = 0; R.out = 0; R.up = max(R.up, 3); i == 5 and c.burst('dirt', x, y, 1, 8, 1.6, lift=2, shape='chip', rest=20, glow=False); yield
    P_, A, *_ = POST[L]; x2 = x + f * (P_ + 2)
    for i in range(3): c.go(after(i, _along(me, x + f * P_ * (i + 1) / 3, 8 + 2 * L)))
    crash(me, x2, 17 + 4 * L, 2); R.mode = 'gone'; R.rider = False; c.go(pieces(c, L, x2 + 5 * f, y)); yield from out_(me, x2 - 5 * f); return x
def _along(me, x, r): c = me.c; c.thud(x, me.y, .6); mark(c, x, me.y + 1, r); [f.wreck(1.6, 11) for f in list(c.foes) if not f.hidden and not f.big and abs(f.x - x) < r + 5 and abs(f.y - me.y) < 11]; yield
def again(me, fallen=False):                         # back to the post, on the shoulder with it, the chain in
    R = me.rig; x, a, u, y = R.stood
    if fallen:                                       # it lies: he takes it up by its middle
        me.dir = 'left'; yield from me.go(x + 9 - me.x, speed=2); me.dir = 'right'; yield from me.play(Key(P(sink=4, lean=.4, near=(6, -2), far=(5, -2)), 5))
        for i in range(8): q = ss((i + 1) / 8); R.stood = (lerp(x, me.x - 4, q), lerp(-3, me.restang, q), lerp(u, 3, q), y); me.p = P(sink=4 * (1 - q), lean=.4 * (1 - q), near=(6, lerp(-2, -11, q)), far=(-3, -6)); yield
        R.stood = None; yield from ready(me, 4)
    else: yield from pull(me)
    yield from regrow(me)
def swinger(f, me, gap=30, n=9):                     # a foe that strikes the cage each time it comes to it
    c = me.c; R = me.rig
    for _ in range(n):
        yield from until(lambda: f.hidden or R.rider and abs(R.mid[0] - f.x) < 24 + f.w * .4 and f.stunned <= 0)
        if f.hidden: return
        yield from bite(f, me, lambda: R.rider and blow_(me, f.f, .075 + .035 * f.big)); yield from wait(gap)
def c_1(c, me):
    R = me.rig; me.took = None; A = A_(c, 178); B = A_(c, 200, 70); keys.say('heavy: post in, and he sits in it himself'); walkin(A, 126, 66, 1.4); yield from me.stand(3); keys.tap('heavy'); yield from climb(me); c.go(swinger(A, me)); keys.say('their blows swing him, each one further'); A.way = lambda: (R.stood[0] + 32, 66) if R.stood else (130, 66); yield from hang(me, 22); R.on = swung(me)
    keys.say('light: kicks off the grass, higher'); yield from hang(me, 22, (2, 14)); walkin(B, R.stood[0] + 40, 67, 2.4); keys.say('light held: his arms hang out, he takes one'); B.hits = 1; yield from lash(me, 22)
    D = A_(c, 206, 66); walkin(D, 142, 66, 3.4); keys.say('heavy: the chain lets go. he falls on them'); keys.tap('heavy'); R.w += .05; yield from letgo(me, 142)
    keys.say('heavy held, in it again: the whole post goes'); yield from again(me); yield from home(me, 60); E = A_(c, 200, 66); walkin(E, 118, 66, 3); yield from climb(me); yield from hang(me, 8); yield from fell(me); yield from again(me, True); yield from home(me, 60); yield from me.stand(6)
def c_2(c, me):
    R = me.rig; me.took = None; G = A_(c, 176, big=True); walkin(G, 130, 66, 1.6); keys.say('the big one strikes hardest: so he flies far'); yield from me.stand(6); keys.tap('heavy'); yield from climb(me); G.way = lambda: (R.stood[0] + 38, 66) if R.stood else (130, 66); c.go(swinger(G, me, 22)); yield from hang(me, 34); R.on = swung(me, 11); keys.say('and what it gave comes back, with him'); yield from hang(me, 44, (6, 26)); B = A_(c, 206, 70); walkin(B, 150, 68, 2)
    keys.say('heavy held: the whole post goes over'); G.hits = 6; yield from fell(me); yield from again(me, True); yield from home(me, 62); yield from me.stand(8)
def c_3(c, me):
    R = me.rig; me.took = None; A = A_(c, 160); B = A_(c, -14, 66, dir='right'); G = A_(c, 230, big=True); walkin(A, 128, 66, 2); keys.say('each blow they give him sends him back'); yield from me.stand(4); keys.tap('heavy'); yield from climb(me); A.way = (R.stood[0] + 40, 66); B.way = (R.hook()[0] - 10, 71); B.speed = 2.4; c.go(swinger(A, me, 16)); c.go(swinger(B, me, 16)); yield from hang(me, 34, (20,)); R.on = swung(me, 9); keys.say('light held: arms out, one goes with him'); B.hits = 1; yield from lash(me, 28)
    walkin(G, R.stood[0] + 52, 66, 2.6); D = A_(c, 214, 72); walkin(D, 150, 71, 2.4); yield from hang(me, 16, (2,)); keys.say('heavy held: he takes the crane down with him'); G.hits = 5; yield from fell(me); yield from again(me, True); yield from home(me, 60); yield from me.stand(6)
def c_(level): c, me = stage_(level, (60, 62, 60)[level - 1]); return film(c, [c_1, c_2, c_3][level - 1](c, me), f'c{level}', 370 if level == 1 else 240)
SCENES = dict(arms=arms, a=a, b=b, c=c_); LEVELS = {}
