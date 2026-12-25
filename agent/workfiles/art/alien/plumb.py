# plumb.py: the Plumb, the grey one's stone on a thread: down is where it says. He never swings it, he tells it where to fall.
# round two: a The Stone Is Down, b One Is Down, c Down Is Where I Point (scratch/alien/plumb/page.txt). foes play only their own frames, moved and lifted
from scene import *
import scene, mob, body_levels
body_levels.wear(grey='greyc', skirt='skirtb', shell='shella')
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
R_ = {1: 7, 2: 9, 3: 12}                             # px from the stone's middle to its end
HANG = {1: (13, 6), 2: (23, 15), 3: (-13, 50)}     # where it hangs by itself: a little askew, straight ahead, up over his back, clear of the pieces of his horns: down is elsewhere
SPARKS = {1: ('ssou', 'uw'), 2: ('WWyb', 'uwk'), 3: ('eipw', 'ipk')}
def sgn(v): return 1 if v >= 0 else -1
def film(c, g, *more):
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), *more, n=330); c.sc._close(); return c.sc.frames[:end[0] if end else 330]
def fx(c, n, fn, wait=0):                            # fn(k, sc) for n frames
    t0 = c.t + wait; c.each.append(lambda sc, t: fn(t - t0, sc) if 0 <= t - t0 < n else None)
# the stone at three levels, its own axis turned to ang (90 hangs down): shapes, never sprites, so it is whole at every angle
def bob(u, v, x, y, lit, t, load, gap):
    H = ((-7, 1.4), (-5.2, 1.4), (-5, 2.6), (-3.6, 2.6), (-3.4, 4.2), (-1.5, 4.9), (.5, 4.5), (4, 2.3), (7.2, .4))
    if u < -7 or u > 7.2: return
    a, b = next((p, q) for p, q in zip(H, H[1:]) if p[0] <= u <= q[0]); h = lerp(a[1], b[1], (u - a[0]) / max(.01, b[0] - a[0]))
    if abs(v) > h + .2: return
    q = v / max(.6, h) * lit
    if u > 4.2: return 'W' if q > .1 else 'y' if q > -.5 else 'n'
    if -3.6 < u < -2.7: return 'w' if q < .3 else 'u'
    if 1.4 < u < 2.2: return 'u' if q > 0 else 'w'
    return 'W' if q > .3 and q < .75 and -2.4 < u < -.4 else 's' if q > -.05 else 'u' if q > -.62 else 'w'
def split(u, v, x, y, lit, t, load, gap):
    z = (u + 11) % 7.4; m = (z if z < 3.7 else 7.4 - z) * .8 - 1.5; side = 1 if v > m else -1; g = gap * (1.5 - abs(u) * .07); d = abs(v - m); s = u + side * gap * .7
    H = ((-10.4, 2.2), (-6.4, 5.6), (-1.2, 7), (4.6, 5), (11.4, .8))
    if s < -10.4 or s >= 11.4: return
    a, b = next((p, q) for p, q in zip(H, H[1:]) if p[0] <= s <= q[0]); h = lerp(a[1], b[1], (s - a[0]) / (b[0] - a[0])) + g / 2
    if abs(v) > h: return
    if d < g / 2: return 'W' if d < g / 2 - .9 else 'y'
    if d < g / 2 + .7: return 'k'
    q = v / h * lit; e = h - abs(v)
    if q > 0: return 's' if e < 1.1 and -6.4 < s < -1 else 'u' if e < 2.2 or s < -6.4 else 'w'
    return 'n' if e < 1.2 and s > -1 else 'w' if s < -4 else 'k'
def mass(u, v, x, y, lit, t, load, gap):
    d = math.hypot(x, y); a = math.degrees(math.atan2(y, x)); o = (gap - 1.6) * 1.2; l = -(x * .62 + y * .78) / max(1, d)
    for j, (a0, w, sp, r0, r1) in enumerate(((5, 38, 2.2, 9.4, 13), (100, 30, 2.2, 9.6, 12.6), (178, 26, 2.2, 9.2, 13.4), (262, 34, 2.2, 9.6, 12.4))):
        q = (a - a0 - t * sp + 180) % 360 - 180; e = w - 12 * noise2(round(d), j, 3); R = r1 + o - 1.8 * (abs(q) / w) ** 3
        if abs(q) < e and r0 + o <= d <= R:
            f = (d - r0 - o) / (r1 - r0); return 'e' if f < .22 and l < .2 else 'i' if f < .22 else 'W' if l > .8 and f > .55 else 'y' if l > .45 and f > .35 else 'b' if l > -.25 else 'n'
    if d < 7.8: return ('e' if d > 6.9 else 'i') if d > 6 and l < -.35 + .1 * math.sin(t * .13) else 'p' if d > 5.2 and l < -.5 else 'n' if 5 < d < 6.2 and l > .75 else 'k'
SHAPE_ = {1: bob, 2: split, 3: mass}
def stone(level, ang, t=0, gap=1.8, sx=1.0):
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); lit = 1 if v * .6 - u * .8 > 0 else -1; r = R_[level] + 9 + round(max(0, gap - 6) * 1.3); px = {}; fn = SHAPE_[level]
    for x in range(-r, r + 1):
        for y in range(-r, r + 1):
            X, Y = x / sx, y * sx; c = fn(X * u + Y * v, -X * v + Y * u, X, Y, lit, t, 0, gap)
            if c: px[x, y] = c
    return ink(px)
class Stone(Act):
    """the plumb on its own: x, up its middle, y the ground row it is over. aim (ahead, up) in his frame it hangs toward, fly() a way through places, load 0..1 how much it holds"""
    at, dyto = None, 0
    def __init__(s, c, me):
        super().__init__(c, {}, me.x, me.y, 'right'); s.me, s.level = me, me.level; s.aim = None; s.path = None; s.load = 0; s.n = 0; s.vx = s.vu = 0; s.trail = []; s.smear = False; s.gap = s.gapto = 1.8; s.free = False; s.ang = 90; s.angto = None; s.dy = 0; s.sq = 1; s.pulse = 0; s.r = R_[s.level]; s.k = .16; s.wide = 1
        a = s.want(); s.x, s.up = a; s.lift = 0; c.acts.append(s); me.st = s; c.st = s; s.thread = True; s.then = s.on = None; s.zz = 0; s.ring = False; s.max = s.level + 2
    def want(s):
        m = s.me; q = s.aim
        if s.at: return s.at[0], s.at[1]
        if q is None:
            q = HANG[s.level]; lo = {1: (15, 5), 2: (19, 8), 3: (-11, 46)}[s.level]; q = lerp(q[0], lo[0], s.load), lerp(q[1], lo[1], s.load); b = math.sin(s.c.t * .09) * (1 - s.load); q = q[0] + b * .8, q[1] + math.cos(s.c.t * .06) * 1.2 * (1 - s.load)
            if m.side_ == 'down': q = {1: (-11, 3), 2: (-19, 12), 3: (-12, 50)}[s.level]
        return m.x + m.f * q[0], q[1] + (m.lift + m.hover if s.aim is None else 0)
    def place(s, q): return (s.me.x + s.me.f * q[0], q[1])
    def fly(s, pts, n, how='into', smear=True, world=False, on=None, ring=False):
        if s.level == 3 and not world and s.up > 34 and len(pts) > 1 and pts[0][0] <= 0: pts = [(12, 38), *pts[1:]]
        s.on, s.hitset, s.ring = on, set(), ring; s.path = ([(s.x - s.me.x) * s.me.f] + [], pts, n, how, 0); s.way = curve([((s.x - s.me.x) * s.me.f, s.up), *pts]); s.smear = smear; s.vx = s.vu = 0; s.world_ = world; s.x0 = s.me.x
    def tick(s):
        s.flash -= 1; s.pulse = max(0, s.pulse - 1); m = s.me; s.gap += (s.gapto - s.gap) * .3; s.sq += (1 - s.sq) * .3
        if s.path:
            _, pts, n, how, i = s.path; i += 1; t = EASE[how](i / n); q = s.way[min(len(s.way) - 1, round(t * (len(s.way) - 1)))]; ox = s.x0 if s.world_ else m.x; s.x, s.up = ox + m.f * q[0], q[1]; s.path = (*s.path[:4], i)
            if s.on:                                 # what its way sweeps is hit, also between two frames
                a, b = (round(EASE[how](v / n) * (len(s.way) - 1)) for v in (i - 1, i)); keep = s.x, s.up
                for j in (*range(a, b, 6), b):
                    s.x, s.up = ox + m.f * s.way[j][0], s.way[j][1]
                    for f in struck_by(m):
                        if f not in s.hitset: s.hitset.add(f); s.on(f)
                s.x, s.up = keep
            if i >= n: s.path = None; s.ring = False; s.aim = pts[-1] if not s.world_ else ((s.x - m.x) * m.f, s.up); s.zz = 0; g = s.then; s.then = None; g() if g else None
        elif s.free: pass
        else:
            a, b = s.want(); k = s.k * (1 - .45 * s.load); s.vx = (s.vx + (a - s.x) * k) * .7; s.vu = (s.vu + (b - s.up) * k) * .7; v = math.hypot(s.vx, s.vu); v = max(1, v / 6); s.x += s.vx / v; s.up += s.vu / v
            if s.x != s.x or abs(s.x) > 999: s.x = a
        s.dy += ((9 if s.up < 15 else -5) - s.dy) * .5 if s.ring else (s.dyto - s.dy) * .4; s.y = s.y + (s.at[2] - s.y) * .3 if s.at else m.y + s.dy; s.dy = s.y - m.y; s.up = max(s.r * .55, s.up)
        if s.smear: s.trail.append((s.x, -s.up, s.c.t))
        s.trail = [q for q in s.trail if s.c.t - q[2] <= 6]
        if not s.path: s.smear = False
        h = s.root(); to = math.degrees(math.atan2(-(s.up - h[1]), s.x - h[0])) if s.angto is None else s.angto; d = (to - s.ang + 180) % 360 - 180; s.ang += max(-24, min(24, d * .5))
        s.alive()
    def root(s):                                    # where the thread is held: x, height
        m = s.me; far = m.p.far is not None and m.p.near is None; h = m.hand(1 if far else 0) if s.level < 3 or m.p.near or m.p.far or m.side_ == 'down' else (-4, -16); x, _, u = m.world(h); return x, u + s.y - m.y
    def alive(s):                                    # what it does to the land just by being there
        c, t = s.c, s.c.t; calm = not s.path
        if s.level == 1 and t % 13 == 0 and calm: c.bit(s.x + random.uniform(-2, 2), s.y, max(1, s.up - 4), .25 * s.me.f, 0, -.1, .02, 16, 'su', shape='dot')
        if s.level == 2 and t % 5 == 0: a = random.uniform(-15, 15); draw_up(c, s, s.x + a, s.y + random.uniform(-3, 4), random.choice(('blade', 'blade', 'grit')))
        if s.level == 3 and t % 11 == 0: a = random.uniform(-19, 19); draw_up(c, s, s.x + a, s.y + random.uniform(-3, 5), random.choice(('pebble', 'clod')), 38)
    def swept(s):
        T = [q for q in s.trail if s.c.t - q[2] <= 5]
        if len(T) < 2 or math.dist(T[0][:2], T[-1][:2]) < 4 or s.c.t - T[-1][2] > 1: return {}
        way = curve([(a - s.x, b) for a, b, _ in T]); N = len(way); px = {}; near_ = set(); W = {1: 3.8, 2: 6, 3: 8.6}[s.level] * s.wide
        for i, (x, y) in enumerate(way):
            k = (i + 1) / N; a, b = way[max(0, i - 1)], way[min(N - 1, i + 1)]; m = math.dist(a, b) or 1; ux, uy = -(b[1] - a[1]) / m, (b[0] - a[0]) / m; h = W * k ** 1.15; q = -h
            while q <= h:
                X, Y = round(x + ux * q), round(y + uy * q); f = abs(q) / h; q += .5
                if Y > 3 or soft(i * .3, q * 1.7 + 40, 4) > .22 + k * .85 or f > .55 and soft(X, Y, 4) > .2 + k * .8: continue
                near_ |= {(X, Y)} if k > .62 else set(); px[X, Y] = ('W' if f < .35 and k > .5 else 's' if f < .7 else 'u') if s.level == 1 else ('W' if f < .2 else 'y' if f < .34 else 'u' if f < .7 and k > .45 else 'w') if s.level == 2 else ('i' if f > .82 else 'e' if .5 < f < .6 and k > .5 else 'k' if k > .35 else 'p')
        return {**{q: v for q, v in ink({q: px[q] for q in near_}).items() if q not in px}, **px}
    def draw(s, sc):
        if s.hidden: return
        c = s.c; t = c.t; me = s.me; r = s.r; L = s.level; z = (-6 if s.up > 15 else 2) if s.ring else s.zz if s.zz else s.z if s.z else -6 if not s.path and (abs(s.x - me.x) < 17 or L == 3 and s.aim is None) and me.lift < 9 else -6 if (s.x - me.x) * me.f < 6 and s.dy < 8 and me.side_ != 'down' and L < 3 else 1.5
        w = r * .9 * (1 - min(.5, s.up / 90)); sc.flat(Cell({(x, y): 'g' for x in range(-16, 17) for y in range(-4, 5) if (x / w) ** 2 + (y / (w * .34)) ** 2 <= 1}), s.x, s.y); s.lean_grass(sc)
        sw = s.swept()
        if sw: sc.put(Cell(sw, True), s.x, s.y, shadow=False, z=z - .1)
        if s.thread: s.cord(sc, z)
        px = stone(L, s.ang, t, s.gap + (.8 + .7 * math.sin(t * .11) if L == 2 else 0), s.sq) 
        if s.pulse > 0: px = {q: {'w': 'u', 'u': 's', 's': 'W', 'k': 'k', 'n': 'y', 'b': 'W', 'p': 'i', 'i': 'e'}.get(v, 'W') for q, v in px.items()}
        s.shards(px, t); s.moons(sc, t, z) if L == 3 and not s.n else None; sc.put(Cell(px, True), s.x, s.y, lift=s.up, shadow=False, z=z)
    def shards(s, px, t): slivers(px, t, s.n, s.max, s.r + (4 if s.level < 3 else 5.5) + max(0, s.gap - 5) * .9, s.level)
    def moons(s, sc, t, z):                           # three splinters of the ground it once took, each on its own slow way round
        for j, (r, sp, g) in enumerate(((17, .05, CHIP[0]), (19, -.035, CHIP[1]), (16, .07, CHIP[2]))): a = t * sp + j * 2.2; b = math.sin(a); sc.put(Cell(ink(g), True), s.x + math.cos(a) * r, s.y, lift=s.up + b * r * .45, shadow=False, z=z - .3 if b > 0 else z + .1)
    def lean_grass(s, sc):                            # the grass under it bows toward it, the more it holds the flatter
        n = {1: 5, 2: 9, 3: 16}[s.level] + round(s.load * 8); R = {1: 10, 2: 15, 3: 23}[s.level] * (1 + .3 * s.load); px = {}
        for j in range(n):
            a = j * 2.399 + round(s.x / 40); d = R * (.45 + .55 * ((j * 7) % n) / n); x, y = math.cos(a) * d, math.sin(a) * d * .38; l = 2 + s.level * .9 + 2 * s.load + math.sin(s.c.t * .1 + j)
            for i in range(round(l)): px[round(x - math.cos(a) * i), round(y - math.sin(a) * i * .5)] = 'g' if i or s.level < 3 else 'n'
        sc.flat(Cell(px), s.x, s.y)
    def cord(s, sc, z, to=None, a=None):
        x0, u0 = a or s.root(); g = math.radians(s.ang); x1, u1 = to or (s.x - math.cos(g) * (s.r - 1), s.up + math.sin(g) * (s.r - 1)); cord_(sc, s.level, x0, u0, x1, u1, s.y, z - .2, 1.5 if s.path else 3 * (1 - s.load), s.c.t)
def slivers(px, t, n, most, r, level, flat=1):       # each weight is a black sliver on its way round, point first, all the same way; an empty place is one not yet taken
    E = {1: 's', 2: 'W', 3: 'e'}[level]; m = max(3, most); l = 10 / r
    for j in range(n):
        a0 = t * .075 + j * math.tau / m
        for i in range(22):
            q = i / 21; a = a0 - q * l; w = 3.3 * math.sin(min(1, q * 1.5 + .1) * math.pi * .5) * (1 - max(0, q - .55) * 1.7)
            for v in range(round(w * 2) + 1): d = r - w / 2 + v / 2; px[round(math.cos(a) * d), round(math.sin(a) * d * flat)] = E if v >= round(w * 2) - 1 and .12 < q < .4 else 'k'
CHIP = ({(0, 0): 'y', (1, 0): 'b', (2, 0): 'b', (1, 1): 'n', (2, 1): 'n', (3, 1): 'n'}, {(0, 0): 'y', (0, 1): 'b', (1, 1): 'n', (0, 2): 'n'}, {(0, 0): 'u', (1, 0): 'w', (1, 1): 'w'})
def cord_(sc, level, x0, u0, x1, u1, y, z, sag=0, t=0):
    d = math.hypot(x1 - x0, u1 - u0); n = max(1, round(d)); px = {}
    for i in range(n + 1):
        k = i / n; x = round(lerp(x0, x1, k)); v = round(-lerp(u0, u1, k) + sag * 4 * k * (1 - k) * min(1, d / 14))
        if level == 1: px[x - round(x0), v] = 'u' if i % 3 else 'w'
        elif level == 2: px[x - round(x0), v] = 'W' if (i - t // 2) % 7 < 5 else 'y'
        else:
            if i % 5 < 3: px.update({(x - round(x0) + a, v + b): 'k' for a in (0, 1) for b in (0, 1)}); px[x - round(x0), v] = 'n'
            else: px.setdefault((x - round(x0), v), 'i')
    if level < 3: px = {**{(x + a, y_ + b): 'k' for x, y_ in px for a, b in N4}, **px}
    sc.put(Cell(px, True), round(x0), y, shadow=False, z=z)
def draw_up(c, st, x, y, kind, life=26):             # grass, grit, pebbles fall into it: slow off the ground, fast at the end, swallowed
    s0 = random.randrange(99); up0 = 0
    def d(k, sc):
        q = k / life; e = q ** 2.4; X, U = lerp(x + math.sin(k * .2 + s0) * 1.2, st.x, e), lerp(q * 6, st.up, e); T = k // 4 + s0
        px = {'blade': lambda: {(i, round((i - 1.5) * ((T % 3) - 1) * .7)): 'g' if i else 's' if T % 5 == 0 else 'g' for i in range(4 if q < .8 else 2)}, 'grit': lambda: {(0, 0): 'W', (1, 0): 'y', (0, 1): 'y'} if q < .8 else {(0, 0): 'W', (1, 0): 'W'},
            'pebble': lambda: ink(CHIP[s0 % 3]) if q < .86 else {(0, 0): 'i', (1, 0): 'e'}, 'clod': lambda: {(0, 0): 'g', (1, 0): 'g', (0, 1): 'u', (1, 1): 'w', (2, 1): 'w', (1, 2): 'w'} if q < .86 else {(0, 0): 'i', (1, 1): 'p'}}[kind]()
        sc.put(Cell(px, True), X, y + 1, lift=U, shadow=False, z=-3)
    fx(c, life, d)
# what a blow of it looks like, by level: brass rings, a dark stone cracks the air, the black mass draws all in before it lets go
def clang(c, x, y, up, level, way=1, size=1.0, yo=6):
    seed = random.randrange(99); yo = -9 if level == 3 and yo == 6 else yo; size *= .62 if level == 3 and size < 1.2 else 1
    if level == 1:
        def d(k, sc):
            px = {}; L = (7, 11, 10, 7, 4)[k] * size
            for j, (a, l, w) in enumerate(((8, 1, 2.6), (62, .6, 1.8), (118, .75, 2), (171, .5, 1.6), (232, .8, 2.2), (300, .65, 1.8))):
                a = math.radians(a * way + seed % 20); r0 = (0, 0, 2, 5, 7)[k] * size
                for r in range(round(r0 * 2), round(L * l * 2 + r0)): r /= 2; h = w * (1 - (r - r0) / (L * l + .1)) / 2; [px.__setitem__((round(math.cos(a) * r - math.sin(a) * q), round(math.sin(a) * r + math.cos(a) * q)), 'W' if k < 2 else 's' if k < 4 else 'o') for q in (-h, 0, h)]
            sc.put(Cell(ink(px) if k < 4 else px, True), x, y + yo, lift=up, shadow=False)
        fx(c, 5, d); c.burst('ssou', x, y + 1, up, round(5 * size), 2.2, 0 if way > 0 else 180, 120, lift=1.3, life=14, streak=4)
    elif level == 2:
        way_ = []; r = random.Random(seed)              # cold light out of a split: few cracks, wide at the root, each with one bend, eaten from the middle outward
        for j in range(4):
            a = j * 90 + seed + r.uniform(-24, 24); l = (13, 6, 8, 5)[j] * size; b = a + r.choice((-38, 38)); m = l * .5
            q = math.cos(math.radians(a)) * m, math.sin(math.radians(a)) * m * .85; way_.append(((0, 0), q, (q[0] + math.cos(math.radians(b)) * m, q[1] + math.sin(math.radians(b)) * m * .85)))
        def d(k, sc):
            px = {}; to = (.7, 1, 1, 1)[k]; fr = (0, 0, .3, .65)[k]
            for p in way_:
                for i in range(41):
                    q = i / 40
                    if not fr <= q <= to: continue
                    e = q * 2 % 1 if q < 1 else 1; a, b = p[min(1, int(q * 2))], p[min(1, int(q * 2)) + 1]; X, Y = lerp(a[0], b[0], e), lerp(a[1], b[1], e); w = 1.7 * size ** .5 * (1 - q) + .3
                    for u in range(-3, 4):
                        for v in range(-3, 4):
                            if math.hypot(u, v) <= w: g = round(X) + u, round(Y) + v; px[g] = 'W' if math.hypot(u, v) <= w * .6 or px.get(g) == 'W' else 'y'
            sc.put(Cell(ink(px) if k < 3 else px, True), x, y + yo, lift=up, shadow=False)
        fx(c, 4, d); c.burst('uwk', x, y + 1, up, round(4 * size), 2.1, 0 if way > 0 else 180, 150, lift=1.2, streak=4, life=12); c.burst('WWyb', x, y + 1, up, round(3 * size), 2.6, 0 if way > 0 else 180, 120, lift=1, life=12, streak=5)
    else:
        def d(k, sc):
            px = {}; R = (9, 15, 15, 13, 11, 9, 12, 15)[k] * size; H = (9, 12, 8, 5, 3, 1.6, 1, .6)[k] * size
            for X in range(-round(R) - 2, round(R) + 3):
                for Y in range(-round(H) - 2, round(H) + 3):
                    q = math.hypot(X / R, Y / H) + (soft(X + seed, Y + k, seed) - .5) * .55
                    if q < 1: px[X, Y] = 'k' if q < .74 else 'p' if q < .87 else 'e' if k in (1, 2, 5) else 'i'
            if 1 <= k < 6:
                for j in range(9):
                    a = j * .698 + seed; r1 = (0, 27, 23, 18, 13, 9)[k] * size
                    for i in range(5): px.setdefault((round(math.cos(a + i * .05) * (r1 + i)), round(math.sin(a + i * .05) * (r1 + i) * .8)), 'e' if i < 2 else 'i' if i < 4 else 'p')
            sc.put(Cell(ink(px) if k < 6 else px, True), x, y + yo, lift=up, shadow=False)
        fx(c, 8, d); fx(c, 1, lambda k, sc: c.burst('eipp', x, y + 1, up, round(8 * size), 2.8, 0 if way > 0 else 180, 200, lift=1.4, life=16, streak=6), 5); fx(c, 1, lambda k, sc: c.burst('ybn', x, y + 1, up, round(4 * size), 2, None, 360, lift=1.4, streak=4, life=13), 5)
def dent(c, x, y, r, level, life=42):                # what it leaves in the turf
    seed = random.randrange(99); rays = [(j * 2.399 + seed, r * (1.05 + .55 * noise2(j, seed))) for j in range(round(4 + r * .6))]
    def d(k, sc):
        q = k / life; px = {}; R = round(r) + 2
        for X in range(-R, R + 1):
            for Y in range(-R // 2, R // 2 + 1):
                e = math.hypot(X, Y * 2.5) / r + (soft(X + seed, Y, seed) - .5) * .7
                if e < 1 and soft(X + 31, Y + seed, 7) > (q - .35) * 1.7: px[X, Y] = 'g' if e > .74 else ('u' if level == 1 else 'w' if level == 2 else 'n') if Y > -r * .16 else 'w' if level < 3 else 'k'
        for a, l in rays:
            for i in range(round(r * .55), round(l * min(1, .4 + k * .2) * (1 - q * .5))): X, Y = round(math.cos(a + i * .03) * i), round(math.sin(a + i * .03) * i * .4); px[X, Y] = 'g' if level == 1 else ('W' if k < 9 else 'y' if k < 15 else 'w') if level == 2 else ('e' if k < 6 else 'i' if k < 13 else 'p' if k < 20 else 'n')
        sc.flat(Cell(px, True), x, y)
    fx(c, life, d)
def steal(c, foe, st, n=13):                          # its weight: the shadow is pulled out from under its feet and goes up into the stone
    L = st.level; rim = {1: 'u', 2: 'y', 3: 'i'}[L]; x0, y0 = foe.x, foe.y; side = sgn(st.x - x0)
    def d(k, sc):
        a, b = min(1, (k + 1) / 8), max(0, (k - 4) / 9) ** 1.3; way = curve([(x0 - side * 7, 0), (x0 - side * 1, -1), (lerp(x0, st.x, .45), -min(3, st.up * .2)), (st.x, -st.up)]); N = len(way); px = {}
        for i in range(round(b * N), round(a * N)):
            x, y = way[i]; q = (i / N - b) / max(.05, a - b); w = 4.4 * math.sin(min(1, q * .85 + .12) * math.pi) ** .6 * (1 - .4 * i / N)
            for v in range(-4, 5):
                if abs(v) <= w and soft(round(x) + v, round(y) + k, 5) > .3 * (1 - q): px[round(x), round(y + v * (.45 if y > -2 else 1))] = 'k' if abs(v) < w * .45 else 'n' if abs(v) < w - 1 else rim
        if px: me = c.me; y1 = me.y - 1 if (x0 - me.x) * (st.x - me.x) < 0 else max(y0, st.y) + 2; sc.put(Cell(px, True), 0, y1, shadow=False)
    def got(k, sc): st.pulse = 3; st.sq = 1.18; st.n = min(st.max, st.n + 1); st.load = st.n / st.max
    fx(c, n, d); fx(c, 1, got, n - 3)
def hollow(R, H, L, seed, k=1.0):                       # seen from above: a dark floor, its wall only on the north side, a flat torn rim; k: how much of it is left
    px = {}
    for x in range(-round(R) - 2, round(R) + 3):
        for y in range(-round(H) - 1, round(H) + 2):
            e = math.hypot(x / R, y / H) + (soft(x * 1.4 + seed, y * 2 + seed, seed) - .5) * .62
            if e < k: px[x, y] = ('k' if y < -H * .2 else 'w') if e < k - .34 else 'u' if soft(x * 2.1, y * 2 + 9, seed) > .52 else 'g'
    return px
def trodden(c, x, y, R, L, life=52):
    seed = random.randrange(99); fx(c, life, lambda k, sc: sc.flat(Cell(hollow(R, R * .3 + 1, L, seed, min(1, .6 + k * .2) - max(0, k - life * .6) / (life * .4)), True), x, y + 1))
def torn(c, x, y, up, way, size, seed, n=8):            # a death: what was left of its weight tears off it, black slivers as they race round the stone, four of four sizes, most of them on the way it was struck
    E = {1: 's', 2: 'W', 3: 'e'}[c.me.L]; w = 1 if way > 0 else -1; j_ = seed % 24 - 12
    def d(k, sc):
        px = {}; e = 1 - (1 - (k + 1) / n) ** 2.4
        for j, (a, l, b, r) in enumerate(((-38, 13, 5, 19), (14, 10, 4.2, 24), (-104, 8, 3.6, 15), (158, 7, 3, 17))):
            a = math.radians(a + j_); u, v = math.cos(a) * w, math.sin(a) * .8; r0 = (3 + r * e) * size; l = l * size * min(1, .55 + k * .25); bow = (.16, -.2, .22, -.18)[j]
            for i in range(round(l * 2) + 1):
                q = i / (l * 2); h = b * size * math.sin(min(1, q * 1.25 + .12) * math.pi) ** .8 * (1 - .55 * max(0, k - 4) / (n - 5)); m = r0 - l * .5 + i / 2; o = bow * l * (q - .5) ** 2 * 4
                for g in range(-6, 7):
                    if h < 1.4 or abs(g / 2) > h / 2 or soft(i * .8 + seed, g * .7 + j * 9, seed) < (k - 4.2) * .17 * (1.5 - q): continue
                    X, Y = round(u * m - v * (g / 2 + o)), round(v * m + u * (g / 2 + o)); px[X, Y] = E if (g / 2 + .8 > h / 2) == (u > 0) and .25 < q < .8 and abs(g / 2) + .9 > h / 2 and k < 6 else px.get((X, Y), 'k')
        px = {q: v for q, v in px.items() if sum((q[0] + a, q[1] + b) in px for a, b in N4) > 1}; sc.put(Cell(px, True), x, y, lift=up, shadow=False, z=1)
    fx(c, n, d)
CRABS = ('crab', 'banger')
@functools.lru_cache(maxsize=None)
def body_of(kind):                                     # half its width and its height, in px
    px = (CRAB if kind == 'crab' else BANG)('walk')[0].px if kind in CRABS else mob.frames(kind, 'walk')[0].px; xs = [x for x, _ in px]; return (max(xs) - min(xs) + 1) / 2, -min(y for _, y in px)
class Mob(Foe):
    """any mob of the game that can lose its weight: gone 0..3 stacks of Lift, it hangs higher over its small still shadow with each and bobs, nothing else; the big one hangs 3 px at most and slides as on ice.
    move(s): something else moves it (falls sideways, circles, sticks); load: weights poured into it, sunk px it is in the turf"""
    HIGH = (0, 9, 17, 25)
    def __init__(s, c, x, y, kind='crab', gap=None, speed=.5, dy=0, dir=None):
        super().__init__(c, x, y, kind in mob.HEAVY, dir or ('left' if x > c.me.x else 'right')); s.kind, s.show = kind, None
        if kind not in CRABS: s.high = mob.ON_SHEET[kind][4] if kind in mob.ON_SHEET else mob.PACKED[kind][7]
        s.half, s.tall = body_of(kind); s.gone = 0; s.move = None; s.seed_ = random.uniform(0, 6); s.rise = 0.0; s.load = 0; s.sunk = 0.0; s.sink = 0; s.old = (x, y, 0); s.v = (0, 0); s.cool = 0; s.drag_ = 0; s.anchor = False; s.pale = 0
        if gap is not None: s.nears(gap, speed, dy)
    def nears(s, gap=22, speed=.5, dy=0): me = s.c.me; s.way = lambda: (me.x + (gap if s.x > me.x else -gap), me.y + dy); s.speed = speed; return s
    def off(s, speed=1.2): s.way = (s.x + 220 * sgn(s.x - s.c.me.x), s.y); s.speed = speed
    def lose(s, st, n=1): s.gone = min(3, s.gone + n); steal(s.c, s, st)
    def touch(s, way=1, push=.6, stun=8): s.flash = 2; s.stunned = max(s.stunned, stun); s.vx += push * way * (1.6 if s.big and s.gone else .3 if s.big else 1)
    def drop(s, stun=12): s.gone = 0; s.move = None; s.vu = min(s.vu, 0); s.stunned = max(s.stunned, stun)
    def tick(s):
        if s.hidden: return
        t = s.c.t; s.cool -= 1; x, y, l = s.x, s.y, s.lift
        if s.move: s.flash -= 1; s.stunned -= 1; s.steps += t % 2; s.vu = 0; s.move(s)
        elif s.gone and not s.big:
            s.flash -= 1; s.stunned -= 1; s.steps += t % 2; h = s.HIGH[s.gone] + math.sin(t * .1 + s.seed_) * 1.7; s.vu = (s.vu + (h - s.lift) * .04) * .8; s.lift = max(0, s.lift + s.vu); s.x += s.vx; s.y += s.vy; s.vx *= .93; s.vy *= .93
        else:
            v, q = s.vx, s.speed
            if s.big and s.gone: s.speed *= .3
            super().tick(); s.speed = q
            if s.big and s.gone and s.lift <= 0: s.vx = v * .965
        s.rise += ((s.gone if s.big and not s.load else 0) - s.rise) * .2; s.sunk += (s.sink - s.sunk) * .3
        if s.lift <= 0 and not s.move and not s.anchor:       # 17 px of their own each
            for o in s.c.foes:
                d = s.x - o.x; m = 17 + 6 * (s.big or o.big)
                if o is not s and not o.hidden and o.lift < 6 and abs(d) < m and abs(s.y - o.y) < 9: s.x += (1 if d > 0 or (d == 0 and id(s) > id(o)) else -1) * min(1.1, (m - abs(d)) * .3) * (.3 if s.big else 1)
            if not s.big and abs(s.x - s.c.me.x) < 18 and abs(s.y - s.c.me.y) < 8 and s.c.me.lift < 5: s.x += sgn(s.x - s.c.me.x) * 1.2
        s.v = (s.x - x, s.y - y - (s.lift - l))
    def cell(s):
        w, st = s.way, s.stunned
        if s.load or s.anchor: s.stunned = 0; s.way = w or (lambda: None)
        if (s.gone or s.move or s.drag_) and not s.big or s.load: s.way = w or (lambda: None); h_, s.held_ = s.held_, False
        else: h_ = s.held_
        q = Foe.cell(s) if s.kind in CRABS else mob.Mob.cell(s); s.way, s.stunned, s.held_ = w, st, h_; return q
    def wake(s, sc): wake_(sc, s.x, s.y, s.lift + s.high, s.high, s.v, s.c.me.L, s.c.t, s.seed_, s.z - .4)      # it falls sideways: the air behind it is torn along the way it came
    def draw(s, sc):
        if s.hidden: return
        c = s.cell(); up = s.lift + s.rise; r = ((12 if s.big else 9) * (.55 if s.gone or up > 6 else 1)); d = round(s.sunk)
        sc.flat(Cell({(x, y): 'g' for x in range(-13, 14) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / (2.6 if r > 6 else 1.7)) ** 2 <= 1}), s.x, s.y); s.wake(sc)
        if s.flash > 0: c = Cell({q: 'W' if v != 'k' else 'k' for q, v in c.px.items()}, True)
        px = dict(c.px)
        if d > 0:                                      # so heavy the turf closes over its feet: its own frame lower, a torn rim of sod before it
            R = s.half + 3 + min(4, d) * .6; rim = lambda x: round((1.4 + min(4, d) * .5) * math.sqrt(max(0, 1 - (x / R) ** 2))); sd = int(s.seed_ * 9); sc.flat(Cell(hollow(R, 2.6 + min(4, d) * .55, s.c.me.L, sd), True), s.x, s.y); px = {(x, y + d): v for (x, y), v in px.items() if y + d <= rim(x)}
            for x in range(-round(R), round(R) + 1):
                h = round((soft(x * 1.7, 3, sd) - .42) * 5)
                for i in range(max(0, h)): px[x, rim(x) + 1 - i] = 'g' if i == h - 1 else 'u' if i else 'w'
        if s.load:
            R = max(12, s.high + 5); ring = {}; slivers(ring, s.c.t * 1.6, s.load, 3, R, s.c.me.L, .5); px.update({}) ; sc.put(Cell({q: v for q, v in ring.items() if q[1] < 0}, True), s.x, s.y, lift=s.high, shadow=False, z=s.z - .3); sc.put(Cell({q: v for q, v in ring.items() if q[1] >= 0}, True), s.x, s.y, lift=s.high, shadow=False, z=s.z + .3)
        sc.put(Cell(px, True), s.x + ((s.c.t % 2) * 2 - 1 if s.shake else 0), s.y, lift=up, shadow=False, z=s.z)
    def wreck(s, power=1.7, n=9, way=0):
        if s.hidden: return
        s.stunned = 9; s.move = None; n0 = len(s.c.pieces); shatter(s.c, s, n * 2 // 3 + 1, power, None, 1.9, 4, 3, way); m = s.c.me
        for p in s.c.pieces[n0:]: p.rest = 18; p.g = .4; p.vx = sgn(p.x - m.x) * max(abs(p.vx), (36 - abs(p.x - m.x)) / 13) if abs(p.x - m.x) < 34 else p.vx; p.z = -3 if abs(p.x - m.x) < 26 else 0
        s.c.burst('ember', s.x, s.y, s.high + s.lift, 7, 2.2, lift=1.3, life=15); torn(s.c, s.x, s.y, s.high + s.lift, way or sgn(s.x - m.x), 1.3 if s.big else 1, random.randrange(999))
# what moves them: every fall is sideways, through the air, into something
def fall_to(at, on=None, wait=0, v0=.7, acc=1.24, top=7.5, low=None):      # at() -> x, y, lift; slow, then fast; on(f) as it strikes
    q = [v0, 0]
    def m(s):
        q[1] += 1
        if q[1] <= wait: s.lift += (s.HIGH[s.gone] - s.lift) * .1; return
        X, Y, U = at(); a, b, e = X - s.x, Y - s.y, U - s.lift; d = math.sqrt(a * a + b * b + e * e) or .01; q[0] = min(top, q[0] * acc + .16); s.stunned = max(s.stunned, 12)
        if d <= q[0] + .6: s.x, s.y, s.lift = X, Y, U; s.move = None; on and on(s)
        else: s.x += a / d * q[0]; s.y += b / d * q[0]; s.lift += e / d * q[0]
    return m
def stay(at, shiver=0):                                # it sticks there
    def m(s): X, Y, U = at(); s.x += (X - s.x) * .5; s.y += (Y - s.y) * .5; s.lift += (U - s.lift) * .5; s.stunned = max(s.stunned, 8)
    return m
def ran_into(f, r=15, dy=11): return next((o for o in f.c.foes if o is not f and not o.hidden and not o.move and o.cool <= 0 and abs(o.x - f.x) < r + (4 if o.big else 0) and abs(o.y - f.y) < dy and abs(o.lift + o.high - f.lift - f.high) < 14 + 6 * o.big), None)
def shot(vx, vy, on, n=26, low=7, keep=.965, sinks=.16):          # flung along a line: it falls that way till something stops it
    q = [vx, vy, 0]
    def m(s):
        q[2] += 1; s.x += q[0]; s.y += q[1]; s.lift += (low - s.lift) * sinks; q[0] *= keep; q[1] *= keep; s.stunned = max(s.stunned, 12); o = ran_into(s)
        if o: s.move = None; on(s, o); return
        if q[2] > n or abs(q[0]) + abs(q[1]) < 1: s.move = None; s.vx, s.vy = q[0] * .6, q[1] * .6
    return m
def crash(level, size=1.0, kill='both', stop=0):       # two bodies meet: the light answers at the place they touch
    def on(f, o):
        c = f.c; w = sgn(o.x - f.x); clang(c, (f.x + o.x) / 2, max(f.y, o.y), (f.lift + f.high + o.lift + o.high) / 2, level, w, size); c.jolt = max(c.jolt, 3); c.stop = max(c.stop, stop); o.cool = 12
        if o.big: o.touch(w, 2.6, 22); c.dust(o.x - 9 * w, o.y, 7, w)
        elif kill in ('both', 'other'): o.wreck(1.7, way=.6 * w)
        else: o.gone = 0; o.hit(2.4 * w, up=2.2, stun=26, scrap=False)
        if kill in ('both', 'self'): f.wreck(1.7, way=.2 * w)
        else: f.gone = 0; f.vx = -1.1 * w; f.vu = 1; f.lift = max(.2, f.lift); f.stunned = 26
    return on
# the land says where down is: short strokes of grass run that way, to a point or along the stick
class Down:
    def __init__(s, c): s.c = c; s.k = 0.0; s.to = 0; s.at = None; s.dir = (1, 0); s.R = 60; s.fast = 1.0; r = random.Random(4); s.t = 0.0; s.seed = [(r.uniform(4, 172), r.uniform(30, 98), r.random(), r.uniform(.7, 1.3)) for _ in range(86)]; c.each.append(s.draw)
    def point(s, at, R=60, k=1): s.at, s.R, s.to = at, R, k
    def along(s, x, y, k=1): s.at = None; m = math.hypot(x, y) or 1; s.dir = (x / m, y / m); s.to = k
    def none(s): s.to = 0
    def draw(s, sc, t):
        s.k += (s.to - s.k) * .16; s.t += s.fast * .045
        if s.k < .06: return
        px = {}; L = s.c.me.L; tip = {1: 's', 2: 'W', 3: 'p'}[L]
        for j, (x, y, p, m) in enumerate(s.seed):
            q = (s.t * m + p) % 1; l = 7 * math.sin(q * math.pi) * s.k * m
            if s.at:
                X, Y = s.at() if callable(s.at) else s.at; a, b = X - x, (Y - y) * 2.2; d = math.hypot(a, b)
                if d > s.R or d < 12: continue
                ux, uy = a / d, b / d * .5
            else: ux, uy = s.dir
            g = (q - .5) * 13 * m; x, y = x + ux * g, y + uy * g
            for i in range(round(l)): px[round(x - ux * i), round(y - uy * i)] = tip if i == 0 and j % 4 == 0 and l > 4 else 'g'
        sc.flat(Cell(px), 0, 0)
# his own ways to stand with it: one thin hand leads, the head keeps still
F_ = lambda turn=0, **k: dict(feelers=dict(turn=turn, **k))
WIND = P(lean=-.12, near=(-9, -17), far=(5, -17), feet=((-3, 1), (2, 0)), hang=F_(-12, wave=1))
OUT = P(lean=.24, near=(14, -13), far=(3, -7), head=(1, 0), feet=((-7, 0), (-3, -1)), hang=F_(22, wave=2, far=1.1))
STOOP = P(sink=4, lean=.2, near=(3, -3), far=(8, -6), feet=((-6, 0), (4, 0)), hang=F_(-8))
RAISE = P(lean=-.14, near=(8, -27), far=(5, -25), head=(-1, 0), tilt=-8, feet=((-4, 1), (0, 0)), hang=F_(-18, wave=1.5))
CRADLE = P(lean=-.1, near=(7, -20), far=(9, -17), feet=((-3, 0), (3, 0)), hang=F_(-10))
PALM = P(lean=.16, near=(15, -15), far=(11, -10), tilt=8, feet=((-6, 0), (-1, -1)), hang=F_(18, wave=2))
HOLD = P(lean=-.04, near=(14, -17), far=(8, -13), feet=((-4, 0), (2, 0)), hang=F_(8, wave=1.6))
HEEL = P(lean=-.3, sink=2, near=(13, -17), far=(12, -12), feet=((3, 0), (7, 0)), hang=F_(28, wave=2, far=1.15))       # he digs in against its pull
WIDE = P(lean=.1, near=(13, -25), far=(-10, -20), tilt=6, feet=((-7, 0), (5, 0)), hang=F_(-26, wave=2, far=1.2))
YANK = P(lean=-.34, sink=1, near=(-7, -15), far=(3, -9), feet=((4, 0), (-4, 0)), hang=F_(-20, wave=2))
def over(me, q): return (-15, 49) if me.L == 3 and q[0] < 0 else q      # level 3: drawn back it goes up over his back, not onto the pieces of his horns
def tell(me, wind, aim, pose, path, then=None, nw=7, ns=4, keep=3, go=0, how='into', lift=2, on=None, ring=False, dy=0):
    """a blow: the hand calls, the stone goes the other way, hangs, then falls where he says"""
    st = me.st; st.aim = over(me, aim); yield from me.play(Key(wind, nw, how='both', lift=lift)); st.dyto = dy; st.fly(path, ns, how, on=on, ring=ring); st.then = then; yield from me.play(Key(pose, ns, go, 'into', smear=True)); yield from me.play(Key(pose, keep, 1))
def back(me, n=7): me.st.aim = me.st.at = None; me.st.dyto = 0; me.st.angto = None; yield from me.settle(n)
def struck_by(me, r=6, dy=11): st = me.st; return [f for f in me.c.foes if not f.hidden and not f.move and abs(f.x - st.x) <= r + st.r * .6 + f.w * .7 and abs(f.y - st.y) <= dy and abs(f.lift + f.high - st.up) < st.r * .9 + f.high + 4]
def stage_(level, x=48, y=72, seed=5): c = Stage(seed=seed); me = Alien(c, x, y, 'grey', level); me.L = level; c.each.append(lambda sc, t: [setattr(b, 'rest', min(b.rest, 7)) for b in c.bits]); st = Stone(c, me); c.down = Down(c); return c, me, st
def until_(test, most=30):
    for _ in range(most):
        if test(): return
        yield
def home(me, x, n=14, speed=3.0, y=72):                      # calm again, where he began
    if abs(me.x - x) > 3 or abs(me.y - y) > 3: keys.stick(sgn(x - me.x), sgn(y - me.y) if abs(y - me.y) > 6 else 0); yield from me.go(x - me.x, y - me.y, run=True, speed=speed); keys.stick()
    me.dir = 'right'; yield from me.stand(n)
def empty(me): me.st.n = 0; me.st.load = 0
def arms(level):
    c, me, st = stage_(level, 52)
    def go():
        yield from me.stand(15); yield from me.go(24); yield from me.stand(4); yield from me.go(46, run=True); yield from me.stand(5); me.dir = 'left'; yield from me.stand(5); yield from me.go(-46, run=True); me.dir = 'down'; yield from me.stand(14); yield from me.go(-24, speed=1.7); me.dir = 'right'; yield from me.stand(9)
    return film(c, go())
def take(me, n=1, push=.7, toward=False):              # its touch hurts hardly at all: it takes
    def on(f): w = sgn(f.x - me.x); clang(me.c, f.x, f.y, f.high + f.lift, me.L, w, .55); f.touch(-w if toward else w, push); f.lose(me.st, n)
    return on
# a The Stone Is Down
RING = [(10, 24), (30, 19), (38, 12), (24, 5), (0, 3), (-26, 6), (-38, 13), (-24, 23), (4, 26), (30, 18)]
def light1(me, go=6): keys.tap('light'); yield from tell(me, WIND, (-20, 21), OUT, [(-6, 7), (18, 4), (37, 12)], go=go, on=take(me))
def light2(me, go=4): keys.tap('light'); yield from tell(me, STOOP, (-4, 6), RAISE, [(20, 4), (37, 14), (35, 34)], go=go, on=take(me), nw=6)
def light3(me): keys.tap('light'); yield from tell(me, CRADLE, (-14, 26), OUT, RING, ns=9, how='both', on=take(me), ring=True, nw=6)
def gulp(me, n=2, hold=12):                            # level 3: it hangs still over the ground before him, opens, and every shadow near comes to it
    c, st = me.c, me.st; keys.tap('light'); st.aim = (21, 45); st.gapto = 4.6; yield from me.play(Key(RAISE, 9, how='both', lift=5)); clang(c, st.x, me.y, st.up, 3, me.f, .8, -4)
    for f in c.foes:
        if not f.hidden and abs(f.x - me.x) < 88: f.touch(sgn(f.x - me.x), .2, 6); f.lose(st, n)
    yield from me.play(Key(RAISE, hold, lift=5)); st.gapto = 1.8
def moons(me, F, R, pace, open_=0):                    # they fall round it for ever: seen from above, near ones before it, far ones behind; who stands in the way is struck
    c, st = me.c, me.st; T = [0]; a0 = {f: math.atan2((f.y - st.y) * 2.2, f.x - st.x) for f in F}; q = sorted(F, key=lambda f: a0[f]); b0 = a0[q[0]]
    for j, f in enumerate(q):
        def m(s, j=j, n=[0]):
            n[0] += 1; k = EASE['both'](min(1, n[0] / 14)); a = b0 + j * math.tau / len(q) + c.moon * me.f; r = lerp(R, R + open_, min(1, n[0] / 60)); X, Y, U = st.x + math.cos(a) * r, st.y + math.sin(a) * r * .42, max(4, st.up - s.high + 1); g = .1 + .5 * k; s.x += (X - s.x) * g; s.y += (Y - s.y) * g; s.lift += (U - s.lift) * g; s.z = 0
            if n[0] > 12:
                for o in c.foes:
                    if not o.move and not o.hidden and o.cool <= 0 and o.gone == 0 and abs(o.x - s.x) < 14 + 3 * o.big and abs(o.y - s.y) < 9: w = sgn(o.x - st.x); o.cool = 14; s.flash = 2; clang(c, (o.x + s.x) / 2, max(o.y, s.y), o.high + 2, me.L, w, .7); o.hit(3.2 * w, up=1.6, stun=22, scrap=False); o.big and o.touch(w, 1.4, 16)
        f.move = m; f.gone = max(1, f.gone)
    c.moon = 0.0; c.moonpace = pace; c.each.append(lambda sc, t: setattr(c, 'moon', c.moon + c.moonpace)) if not getattr(c, 'mooning', 0) else None; c.mooning = 1
def orbit(me, F, dx, R=25, pace=.2, open_=0, n=16, after_=10, speed=1.3, says=()):       # light held
    c, st = me.c, me.st; keys.press('light'); st.aim = ((46, 17), (50, 17), (56, 17))[me.L - 1]; st.k = .24; yield from me.play(Key(HOLD, 8, how='both', lift=2)); c.down.point(lambda: (st.x, st.y), 58); st.gapto = (1.8, 3.4, 4.4)[me.L - 1]; moons(me, F, R, pace, open_); yield from me.play(Key(HOLD, n, lift=2)); keys.stick(me.f)
    if says: keys.say(says[0])
    for _ in me.go(dx * me.f, speed=speed, hold=dict(near=(14, -17), far=(8, -13)), turn=False): yield
    keys.stick(); me.p = HOLD; me.calm = False; yield from me.play(Key(HOLD, after_, lift=2)); keys.let('light'); c.down.none(); st.gapto = 1.8; st.k = .16
    for f in F: f.move = None; f.gone = 1; f.vx, f.vy = f.v[0] * .5, 0
def into(me, F, at, on, waits=(0, 1, 2, 3), spread=1.45):       # all that float fall sideways to one point and meet there, each on the side it came from
    c, st = me.c, me.st; G = sorted(F, key=lambda f: math.atan2(f.lift + f.high - at()[2], f.x - at()[0])); L_ = [f for f in F if f.x < at()[0]]; R_2 = [f for f in F if f.x >= at()[0]]
    for S, w in ((sorted(L_, key=lambda f: f.lift), -1), (sorted(R_2, key=lambda f: f.lift), 1)):
        for j, f in enumerate(S):
            u = (0,) if len(S) == 1 else (-9, 10) if len(S) == 2 else (-13, 2, 15); d = (st.r * .8 + f.half * .85) * (1 if j != 1 or len(S) < 3 else 1.35)
            f.slot = (lambda w=w, u=u[min(j, len(u) - 1)], d=d, f=f: (at()[0] + w * d * spread, at()[1] + (u < 0) * 2 - (u > 5) * 2, max(0, at()[2] + u - f.high))); f.move = fall_to(f.slot, on, waits[min(3, F.index(f))])
def hurl(me, x, up=20, n=6):                           # heavy, set a: the stone is thrown along the stick, it stops in the air and is down
    x = min(x, me.x - 20 if me.f < 0 else 158 - me.x); c, st, L = me.c, me.st, me.L; keys.tap('heavy'); st.aim = over(me, (-18, 20)); st.gapto = 1.8 if L == 1 else 5; yield from me.play(Key(YANK, 10, -2, 'both', lift=1)); st.fly([(-6, 12), (x * .5, 15), (x, up)], n, 'into', smear=True); yield from me.play(Key(OUT, n, 6, 'into', lift=0, smear=True)); st.gapto = 4; st.at = None; st.at = (st.x, up, me.y); st.pulse = 4; c.down.point((st.x, me.y), 74); clang(c, st.x, me.y, up, L, me.f, .5)
def gathered(me, F, say=None, kill=1):                 # they meet at the stone, all in a breath
    c, st, L = me.c, me.st, me.L; got = []
    def on(f): got.append(f); f.flash = 2; f.move = stay(f.slot); c.jolt = 3; st.pulse = 3; st.sq = .9; clang(c, (f.x + st.x) / 2, f.y, f.lift + f.high, L, sgn(f.x - st.x), .5 + .15 * len(got)); c.stop = 2 if len(got) == len(F) else 0
    into(me, F, lambda: (st.x, st.y, st.up), on); return got
def tossed(dx, dy, n=9, on=None, lie=22, hop=6, wait=0):       # flung: it flies, comes down, skids over the grass and lies there
    q = [-wait, 0, 0, 0]
    def m(s):
        c = s.c; q[0] += 1; i = q[0]; s.stunned = max(s.stunned, 7)
        if i <= 0: return
        if i == 1: q[1:] = s.x, s.y, s.lift
        x0, y0, u0 = q[1:]
        if i <= n:
            k = i / n; e = 1 - (1 - k) ** 1.4; s.x = max(15, min(161, x0 + dx * e)); s.y = y0 + dy * e; s.lift = u0 * (1 - k * k) + hop * math.sin(k * math.pi); s.steps += 1; o = on and i > 2 and ran_into(s, 15, 13)
            if o: on(s, o); return
            if i == n: s.lift = 0; s.flash = 1; c.dust(s.x + 5 * sgn(dx), s.y, 6, sgn(dx)); c.jolt = max(c.jolt, 2)
        elif i <= n + 8:
            v = 1 - (i - n) / 9; x = s.x; s.x = max(15, min(161, s.x + dx / n * .55 * v)); s.y += dy / n * .5 * v
            if i % 3 == 1 and abs(s.x - x) > .8: furrow(c, s.x - 5, s.x + 2, s.y + 1, c.me.L, 30)
        elif i > n + 8 + lie: s.move = None; s.gone = 0; s.stunned = 0
    return m
def into_one(level, size=.75, back_=(-13, 9)):         # flung into one who stands: that one breaks, the flung one drops off it and lies
    def on(f, o):
        c = f.c; w = sgn(o.x - f.x); clang(c, (f.x + o.x) / 2, max(f.y, o.y), (f.lift + f.high + o.lift + o.high) / 2, level, w, size); c.jolt = 4; c.stop = 2; f.flash = 2; o.wreck(1.8, way=.6 * w); f.move = tossed(back_[0] * w, back_[1], 7, None, 18, 5)
    return on
def ball(c, G, w, to=None, n=16, y=0):                 # the big one shoots; to(): where the shot falls when it is drawn off its way
    x0, u0 = G.x + 15 * w, G.high + 1; seed = random.randrange(99); c.puff(x0, G.y, u0, 7, 'Wyb', 12, vx=.6 * w); c.jolt = 4; G.flash = 0
    def d(k, sc):
        q = (k + 1) / n; x, u, yy = x0 + 100 * w * q, u0, G.y + y * q
        if to: X, U, Y = to(); e = q ** 1.6; x, u = lerp(x0 + 30 * w * min(1, q * 2), X, e), lerp(u0, U, e)
        r = 4.2 * (1 if not to or q < .8 else .6); px = {(i, j): 'W' if i * -w + j < -3 else 'y' if j < 0 else 'b' if j < 2 else 'n' for i in range(-5, 6) for j in range(-5, 6) if math.hypot(i, j) <= r}; px = ink(px)
        for i in range(5, 24):
            if soft(i, k, seed) > .2 + i * .03: px[-w * i, round((soft(i, k + 5, seed) - .5) * 4)] = 'W' if i < 8 else 'y'
        sc.flat(Cell({(i, j): 'g' for i in range(-3, 4) for j in (0, 1)}), x, yy); sc.put(Cell(px, True), x, yy, lift=u, shadow=False)
    fx(c, n, d)
def lane(s, me, w, side, row=None):                    # who falls past him has a way of its own, above or below him, and closes in again beyond
    d = (s.x - me.x) * w
    if -36 < d < 14: s.y += max(-3.4, min(3.4, me.y + side * 15 - s.y))
    elif row is not None and d >= 14: s.y += (row - s.y) * .4
def past(me, F, w, on, row, top=8):                    # he stands, they do not: two lanes, him free between them, and into the next one, one after the other
    for j, f in enumerate(sorted(F, key=lambda f: -f.x * w)):
        def m(s, q=[0, 4.0], j=j, side=1 if f.y > me.y else -1):
            q[0] += 1; q[1] = min(top - .8 * j, q[1] * 1.14); s.x += w * q[1]; lane(s, me, w, side, row); s.lift += (7 - s.lift) * .2; s.stunned = max(s.stunned, 12); s.ln = side; o = ran_into(s, 15, 13)
            if o and o not in F: on(s, o)
            elif q[0] > 30 or not 16 < s.x < 160: s.move = tossed(4 * w, 6 * side, 5, None, 16, 0)
        f.move = m
def hammer(level, n, size=.55):                        # they strike the same one after another; the last one breaks it
    q = [0]
    def on(f, o):
        c = f.c; q[0] += 1; w = sgn(o.x - f.x); last = q[0] >= n; clang(c, (f.x + o.x) / 2, max(f.y, o.y), 13, level, w, size + (.2 if last else 0)); f.flash = 2; f.move = tossed(-(3 + 6 * (q[0] % 3)) * w, (20, 18, 20)[q[0] % 3] * getattr(f, 'ln', 1), 9, None, 16, 9)
        if last: o.wreck(2, 16 if o.big else 10, .8 * w); c.stop = 3; c.jolt = 6
        else: o.flash = 2; o.stunned = 24; o.vx = (3.2 if o.big and o.gone else 1.4) * w; c.jolt = 3; c.stop = 1
    return on
def swept(me, F, on):                                  # who still stands in the way of a falling one is struck
    def g():
        for _ in range(40):
            for f in F:
                if f.move and math.hypot(*f.v) > 2.5:
                    o = ran_into(f)
                    if o and o not in F: o.cool = 20; on(f, o)
            yield
    me.c.go(g())
def a_light(level):
    c, me, st = stage_(level, 42); A = Mob(c, 116, 72, 'crab', 36); B = Mob(c, 182, 73, ('grazer', 'kite', 'collie')[level - 1], (104, 100, 112)[level - 1], .8); D = Mob(c, 2, 75, 'grazer', 27, .6) if level > 1 else None; E = Mob(c, 158, 60, 'kite', 78, .5, -10) if level == 3 else None
    def go():
        yield from me.stand(6); yield from until_(lambda: A.x - me.x < 46, 24); keys.say('light: its touch takes weight'); yield from light1(me); yield from back(me, 6); yield from me.stand((7, 4, 0)[level - 1])
        keys.say('again: it hangs higher'); yield from light2(me); yield from back(me, 6); yield from me.stand((9, 3, 0)[level - 1])
        if level > 1: keys.say('the third goes round him, takes from all'); yield from light3(me); yield from back(me, 6)
        if level > 2: keys.say('the fourth takes from all who are near'); B.nears(108, 1.4); yield from gulp(me, 1); yield from back(me, 5)
        M = [f for f in (A, D, E) if f and f.gone]; B.gone = 0; B.nears((56, 58, 62)[level - 1], 1.5); keys.say('light held: they fall round the stone'); yield from orbit(me, M, (20, 18, 14)[level - 1], (24, 26, 25)[level - 1], (.17, .19, .2)[level - 1], (0, 0, 9)[level - 1], (24, 18, 12)[level - 1], (26, 18, 14)[level - 1], says=('who stands in their way is struck',)); keys.say('let go: they hang where they are'); yield from back(me, 7); yield from wait((14, 8, 4)[level - 1])
        for f in c.foes: f.hidden or (f.drop(8), f.off(1.8))
        empty(me); yield from home(me, 42, 12)
    return film(c, go())
def spiral(sc, st, y, R, k, L, t):                      # what falls in runs round it once more: bent slivers, wide in the middle, thin at both ends
    px = {}; T = {1: 'suk', 2: 'Wyk', 3: 'kpi'}[L]
    for j in range(4 + 2 * L):
        q = (t * .04 + j * .618) % 1; r0 = R * (1.3 - .8 * q); a0 = j * 2.4 + q * 3.4; n = round(26 * k * math.sin(q * math.pi))
        for i in range(n):
            u = i / max(1, n - 1); r = r0 + i * .32; a = a0 - i / r0; w = (.9, 1.5, 3)[L - 1] * math.sin(u * math.pi) ** .7
            for v in range(round(w * 2) + 1): d = r + v / 2 - w / 2; px[round(math.cos(a) * d), round(math.sin(a) * d * .85)] = T[2] if L == 3 and v == 0 else T[0] if v < w * 1.2 else T[1]
    sc.put(Cell(px, True), st.x, y - 3, lift=st.up, shadow=False, z=-3)
def cluster(me, F, X, up, says=(), N=13):              # heavy held, set a: all that float fall in round the stone, tighter each stage
    c, st, L = me.c, me.st, me.L; keys.press('heavy', L); w = me.f; st.at = (X, up, me.y); st.k = .26; yield from me.play(Key(CRADLE, 6, how='both', lift=1)); c.down.point(lambda: (st.x, st.y), 84); R = [(25,), (27, 20), (30, 24, 18)][L - 1]; cl = dict(R=44.0, spin=0.0, sp=.02)
    G = sorted(F, key=lambda f: math.atan2(st.up - f.lift - f.high, f.x - st.x)); a0 = math.atan2(st.up - G[0].lift - G[0].high, G[0].x - X)
    for j, f in enumerate(G):
        def m(s, a=a0 + j * math.tau / len(G), n=[0], v=[0.0]):
            n[0] += 1; b = a + cl['spin']; s.b = b; x, u = st.x + math.cos(b) * cl['R'], max(0, st.up - s.high - math.sin(b) * cl['R'] * .86); y = me.y + (2 if math.sin(b) > .3 else -1); v[0] = min(8, v[0] * 1.2 + .3); d = math.dist((x, u), (s.x, s.lift)) or .1; g = min(1, v[0] / d); s.x += (x - s.x) * g; s.lift += (u - s.lift) * g; s.y += (y - s.y) * .2; s.stunned = max(s.stunned, 8)
        f.move = m
    f0 = [0.0]; run = [1]
    def air(sc, t): run[0] and spiral(sc, st, me.y, cl['R'] + 6, f0[0], L, t)
    c.each.append(air)
    for j in range(L):
        keys.say(says[j]) if j < len(says) else None; r0 = cl['R']
        for i in range(N):
            k = EASE['both']((i + 1) / N); cl['R'] = lerp(r0, R[j], k); cl['sp'] += (.05 + .045 * j - cl['sp']) * .15; cl['spin'] += cl['sp'] * w; f0[0] = min(1.2, f0[0] + .06); st.gapto = ((3, 3, 3), (4, 6, 6), (9, 17, 13))[L - 1][j]; st.zz = 5; c.down.fast = 1 + j * .8
            me.p = CRADLE.mix(HEEL, min(1, (j * N + i) / 9)); me.calm = False; me.tremble = j == L - 1 and i > N - 7 or i > N - 3; me.x += .22 * w * (i % 4 == 0); yield
        keys.stage(j + 1); st.pulse = 4; c.jolt = 1 + j; [c.burst('turf', X + q, me.y + 2, 1, 3, 1.6, 180 if q > 0 else 0, 60, lift=1.4, shape='leaf', rest=6, glow=False) for q in (-26, 26)]
    yield from wait(3); me.tremble = 0; run[0] = 0; return
def straight(v, on, wait):                            # flung level: it sinks to the height of a body and goes on till one stops it
    g = shot(v, 0, on, 30, 5, .99, .34); q = [0]
    def m(s):
        q[0] += 1
        if q[0] > wait: g(s)
        else: s.lift += (5 - s.lift) * .2; s.stunned = 9
    return m
RAYS = {1: ((62, 0), (-8, -34)), 2: ((31, 0), (14, 21), (-12, -36)), 3: ((62, -2), (38, 20), (-14, -34), (-18, 21))}      # from the stone: where each comes down
def fling(me, F, on, rays=None, waits=(0, 0, 0, 0)):   # let go: their weight comes back sideways: a star, each its own way, out to where it falls down
    c, st, L = me.c, me.st, me.L; keys.let('heavy'); c.down.none(); c.down.fast = 1; clang(c, st.x, me.y, st.up, L, me.f, (.9, 1.1, 1.25)[L - 1], -12); c.stop = 2; c.jolt = 6; st.gapto = 1.8; st.sq = 1.3; empty(me); st.zz = 0; w = me.f
    G = sorted(F, key=lambda f: -(f.x - st.x) * w + (f.y - me.y) * .1)
    for f, (dx, dy), t in zip(G, rays or (RAYS[L] if len(G) > 2 else RAYS[L][-2:] if L == 2 else (RAYS[L][0], RAYS[L][-1])), waits): f.gone = 0; f.flash = 2; far = dx >= 80; f.y = me.y if far else f.y; f.move = straight(6.8 * w, on, t) if far else tossed(st.x + dx * w - f.x, dy, 10, on, 24, 4, t)
    yield from me.play(Key(WIDE, 3, -4, 'snap')); yield from me.play(Key(WIDE, 12, -1)); st.k = .16
def flick(me, F, to, n=8, bow=0):                       # the stone moves on in the air, and who hangs on it falls after it
    c, st, L = me.c, me.st, me.L; x0, u0, y0 = st.at; x1, u1, y1 = to; st.gapto = 6; st.smear = True
    for i in range(n):
        k = EASE['into']((i + 1) / n) * .6 + (i + 1) / n * .4; st.at = lerp(x0, x1, k), lerp(u0, u1, k), lerp(y0, y1, k) - bow * math.sin(k * math.pi); st.x, st.y, st.up = st.at[0], st.at[2], st.at[1]; st.smear = True; yield
def a_heavy(level):
    X0 = (40, 92, 42)[level - 1]; c, me, st = stage_(level, X0); A = Mob(c, X0 + 48, 69, 'crab', 36, .5, -3); B = Mob(c, X0 + 66, 77, ('grazer', 'kite', 'collie')[level - 1], 52, .7, 5); D = Mob(c, 160, 60, 'grazer', 74, .6, -14) if level == 3 else None
    def go():
        yield from me.stand(4); yield from until_(lambda: B.x - me.x < 56, 12); keys.say('light: both hang in the air' if level < 3 else 'one light for all: they hang in the air'); yield from (light1(me, 0) if level < 3 else gulp(me, 2, 5)); yield from back(me, 5 if level == 1 else 3)
        if level == 1: yield from light2(me, 0); yield from back(me, 4)
        F = [f for f in (A, B, D) if f]; [setattr(f, 'gone', max(1, f.gone)) for f in F]; keys.say('heavy: the stone stops in the air'); yield from hurl(me, (72, 50, 62)[level - 1], (30, 32, 34)[level - 1]); keys.say('that is down now: they fall to it'); gathered(me, F); yield from me.play(Key(PALM, 6)); yield from until_(lambda: all(not f.move or math.hypot(*f.v) < 1 for f in F), 16); yield from wait((9, 5, 4)[level - 1])
        if level == 2:                               # down is somewhere else: behind him, where one comes at his back
            E = Mob(c, 14, 72, 'crab', 36, 1.6, 0); yield from until_(lambda: E.x > 40, 8); keys.say('heavy again: down is over there now'); keys.stick(-1); keys.tap('heavy'); yield from me.play(Key(YANK, 6, 0, 'both')); me.dir = 'left'; me.go_ = 0; swept(me, F, into_one(level, .8)); c.go(flick(me, F, (50, 30, 68), 9, 16)); yield from me.play(Key(OUT, 9, 0, 'into')); keys.stick(); yield from wait(8); E.hidden or E.wreck(1.6)
        elif level == 3:                             # it does not stay there: on along the stick, with all who hang on it
            E = Mob(c, 200, 73, 'crab', 95, 2.4); yield from until_(lambda: E.x < 160, 12); keys.say('and on it goes, with them'); keys.stick(1); c.go(flick(me, F, (132, 30, 72), 9)); me.p = PALM; yield from me.play(Key(OUT, 9, 3, 'into')); keys.stick(); crash(level, .9, 'other')(max(F, key=lambda f: f.x), E); yield from wait(5)
        else: yield from wait(5)
        empty(me); c.down.none(); st.gapto = 1.8; st.at = None
        for j, f in enumerate(F): f.drop(18)
        yield from back(me, 4); me.dir = 'right'; keys.say('light again, and they hang once more'); H = F
        for f, (g, d) in zip(H, (((36, -4), (54, 6)), ((36, -4), (54, 6)), ((34, -5), (54, 8), (70, -10)))[level - 1]): f.stunned = 0; f.x = f.x if level != 2 else f.x; f.nears(g, 2.4, d)
        if level == 2: me.dir = 'left'
        P_ = me.x + (52, -43, 50)[level - 1]; w = -1 if level == 2 else 1; R = RAYS[level]; S = [Mob(c, x, y, k, None) for x, y, k in (((P_ + 100, 70, 'kite'),), ((34, 116, 'grazer'), (P_ + 10, 10, 'kite')), ((P_ + 100, 70, 'kite'), (P_ + 30, 114, 'grazer')))[level - 1]]
        for f, q in zip(S, (((P_ + 55, 71),), ((32, 93), (P_ + 13, 36)), ((P_ + 55, 71), (P_ + 42, 93)))[level - 1]): f.way = q; f.speed = 1.6; f.dir = 'left' if q[0] > me.x else 'right'
        yield from until_(lambda: all(abs(f.x - me.x) < 60 for f in H), 14)
        yield from (light1(me, 0) if level == 1 else light3(me) if level == 2 else gulp(me, 2, 6)); yield from back(me, 3)
        for f in S: f.gone = 0; f.stunned = 0
        for f in H: f.gone = max(1, f.gone)
        yield from cluster(me, H, P_, (28, 30, 36)[level - 1], ('heavy held: all fall in round the stone', 'longer: closer, heavier', 'its shells shut round them')[:level], (22, 10, 10)[level - 1])
        keys.say('let go: each is flung its own way'); yield from fling(me, H, into_one(level)); yield from back(me, 9)
        for f in c.foes: f.hidden or f.off(2)
        yield from home(me, X0, 9)
    return film(c, go())
# b One Is Down
def hook1(me, go=4): keys.tap('light'); yield from tell(me, WIND, (-18, 14), OUT, [(4, 32), (36, 35), (60, 22), (52, 8), (32, 9)], ns=9, how='both', go=go, on=take(me, 1, .5, True))       # over it, and home through it
def hook2(me, go=3): keys.tap('light'); yield from tell(me, STOOP, (-10, 8), RAISE, [(20, 4), (52, 4), (64, 18), (50, 30), (30, 24)], ns=9, how='both', go=go, on=take(me, 1, .5, True), nw=6)
class Heavy:
    """one of them holds all the weight: it is down. F fall onto it and stick while it is"""
    side = True
    def __init__(s, me, H): s.me, s.H, s.F, s.n = me, H, [], 0; H.anchor = True; H.gone = 0; H.held_ = True; H.move = None; H.lift = 0; H.stunned = 90; H.shake = 1
    def pour(s, n, sink=4): H = s.H; H.load = min(3, H.load + n); H.sink = max(H.sink, sink); c = s.me.c; H.flash = 3; c.jolt = 3; c.burst('dirt', H.x, H.y, 1, 8, 1.8, None, 360, lift=1.5, shape='chip', rest=7, glow=False); s.me.st.n = 0; s.me.st.load = 0; c.down.point(lambda: (H.x, H.y), 64)
    def at(s): return s.H.x, s.H.y, s.H.high
    def slot(s, f, top=7.5, wait=0, on=None):           # a place of its own on the heavy one. side: the stone lies against its near side, so they go on its head, then beyond, then before the stone
        H = s.H; n = len(s.F); m = s.me.f; k = (H.half + f.half) * .82; low = 2
        if s.side: X, U = ((m * 2, H.tall - 3), (m * k, low), (-m * (k + 2 * s.me.st.r), low), (m * k * .95, H.tall - 2))[min(3, n)]
        else: w = sgn(f.x - H.x); w = -w if any(g.X * w > 0 for g in s.F) and not any(g.X * w < 0 for g in s.F) else w; q = sum(1 for g in s.F if g.X * w > 0); X, U = w * (k if q == 0 else k * .95), low if q == 0 else H.tall - 3
        f.X, f.top = X, U > low; f.side = w = sgn(X); s.F.append(f); f.slot = lambda: (H.x + X, H.y + (-1 if f.top else (8, -7)[n % 2]), U); f.gone = max(1, f.gone)
        def got(g):
            s.n += 1; c = g.c; c.stop = 1; H.flash = 2; H.sink = min(7, H.sink + 1); g.move = stay(g.slot); g.flash = 2; c.jolt = 3; clang(c, (g.x + H.x) / 2, max(g.y, H.y), (g.lift + g.high + H.high) / 2, s.me.L, -w, .4 + .1 * s.n); c.dust(H.x - 8 * w, H.y, 5, -w); on and on(g)
        f.move = fall_to(f.slot, got, wait, top=top)
    def all_in(s): return s.n >= len(s.F)
    def leave(s, hurt=18, keep=False):                 # keep: their weight is still in it, so they hang in the air again
        H = s.H; H.load = 0; H.sink = 0; H.anchor = False; H.held_ = False; H.shake = 0; H.stunned = hurt; s.me.c.down.none()
        for f in s.F: f.hidden or (setattr(f, 'move', None) if keep else f.drop(hurt), setattr(f, 'vx', (1.5 if keep else 1.7) * f.side))
        if keep: H.stunned = 0; H.speed = 0
def pour_on(me, H, F, say=None, n=5):                   # heavy: all of it into the one he strikes, from the side; it can not lift a foot, and they fall onto it
    c, st, L = me.c, me.st, me.L; keys.tap('heavy'); st.at = None; st.aim = over(me, (-20, 12)); yield from me.play(Key(YANK, 9, -2, 'both', lift=1)); d = abs(H.x - me.x) - 6; got = [None]; k = max(1, st.n); st.fly([(-4, 5), (d * .5, 7), (d - H.w * .4, H.high)], n, 'into')
    yield from me.play(Key(OUT, n, 6, 'into', lift=0, smear=True)); W = Heavy(me, H); W.pour(k); clang(c, H.x - 8 * me.f, H.y, H.high, L, me.f, .9); c.stop = 3; H.touch(me.f, 0, 60); keys.say(say) if say else None
    for j, f in enumerate(F): W.slot(f, wait=4 + 4 * j)
    st.at = (H.x - me.f * (H.half * .8 + st.r), H.high + 3, H.y); yield from me.play(Key(PALM, 5)); me.W = W
def pass_on(me, N, F, n=6):                            # level 2: he strikes the next one, the weight goes over, and they all fall across to it
    c, st = me.c, me.st; O = me.W; keys.tap('heavy'); H = O.H; st.at = (H.x - me.f * 26, 20, H.y); yield from me.play(Key(YANK, 7, 0, 'both')); k = H.load; st.at = None; st.fly([((H.x - me.x) * me.f, 9), ((N.x - me.x) * me.f - N.w * .4, N.high)], n, 'into'); yield from me.play(Key(OUT, n, 6, 'into', smear=True)); H.load = 0; H.sink = 0; H.anchor = False; H.held_ = False; H.shake = 0; H.gone = 1; H.stunned = 0
    W = me.W = Heavy(me, N); W.pour(k); clang(c, N.x - 8 * me.f, N.y, N.high, me.L, me.f, .9); c.stop = 3; st.at = (N.x - me.f * (N.half * .8 + st.r), N.high + 3, N.y)
    for j, f in enumerate([*F, H]): W.slot(f, wait=2 + 4 * j)
    yield from me.play(Key(PALM, 5))
def furrow(c, x0, x1, y, L, life=40):                    # it goes through the turf like a plough: wavy, torn, what it threw up lies beside it
    a, b = sorted((x0, x1)); seed = 7; T = {1: 'uw', 2: 'uw', 3: 'wk'}[L]
    def d(k, sc):
        q = max(0, (k - life * .5) / (life * .5)); px = {}
        for x in range(round(a) - 1, round(b) + 2):
            m = round((soft(x * .6, 2, 5) - .5) * 9); h = (4.4 * soft(x * 1.3, 1, seed) + .6) * (1 - q)
            if h < 1.5: continue
            for v in range(round(h)): px[x - round(a), m + v - 1] = T[1] if v < h * .5 else T[0]
            if soft(x * 1.5, 9, seed) > .55: px[x - round(a), m - 2] = 'g'
            if soft(x * 1.8, 5, seed) > .6: px[x - round(a), m + round(h)] = 'u'
        sc.flat(Cell(px, True), a, y)
    fx(c, life, d)
def lay_on(me, H, F, walk, push=None, n=16, tow=None):              # light held: one of them is down as long as he likes: they stick to it, he walks. level 3: it goes before him
    c, st, L = me.c, me.st, me.L; keys.press('light'); st.k = .3; st.at = (H.x - 4 * me.f, H.high * 2 + st.r + 3, H.y); yield from me.play(Key(HOLD, 8, how='both', lift=2)); W = Heavy(me, H); H.load = 1; H.sink = 3; H.touch(0, 0, 90); clang(c, H.x, H.y, H.high * 2, L, me.f, .5); c.down.point(lambda: (H.x, H.y), 60)
    for j, f in enumerate(F): W.slot(f, 3.4, 2 + 5 * j)
    st.at = (H.x - me.f * (H.half * .8 + st.r), H.high + 5, H.y); yield from me.play(Key(HOLD, n)); keys.say('he drags it along, it takes who stands there' if tow else 'he walks, and still they stick to it' if not push else 'he walks, and it ploughs on before him')
    if tow:
        g = abs(H.x - me.x); keys.stick(-me.f); me.tremble = 0
        for i, _ in enumerate(me.go(walk * me.f, speed=1.35, hold=dict(near=(14, -17), far=(11, -12)), turn=False)):
            x = H.x; H.x += max(-1.6, min(1.6, (me.x + me.f * g - H.x) * .5)); st.at = (H.x - me.f * (H.half * .8 + st.r), H.high + 5, H.y); i % 4 or furrow(c, H.x + 2 * me.f, H.x + 10 * me.f, H.y + 1, L, 44); i % 6 or c.dust(H.x - 9 * me.f, H.y, 4, -me.f)
            for o in tow:
                if o not in W.F and abs(o.x - H.x) < 34 and abs(o.y - H.y) < 34: o.gone = 1; steal(c, o, st, 10); W.side = False; W.slot(o, 5)
            yield
        keys.stick()
    if push:
        x0 = H.x; g = abs(H.x - me.x); keys.stick(me.f)
        for i, _ in enumerate(me.go(walk * me.f, speed=1.7, hold=dict(near=(14, -17), far=(11, -12)), turn=False)):
            H.x += (me.x + me.f * g - H.x) * .5; st.at = (H.x - me.f * (H.half * .8 + st.r), H.high + 5, H.y); i % 4 or furrow(c, H.x - 9 * me.f, H.x - 1 * me.f, H.y + 1, L, 30); i % 5 or c.dust(H.x + 8 * me.f, H.y, 5, me.f)
            for o in c.foes:
                if o is not H and o not in F and not o.hidden and o.cool <= 0 and abs(o.x - H.x) < 40 and any(abs(o.x - q.x) < 16 and abs(o.y - q.y) < 11 for q in (H, *F)): push(H, o)
            yield
        keys.stick()
    elif not tow:
        for dx, dy in walk: keys.stick(sgn(dx) if dx else 0, sgn(dy) if dy else 0); yield from me.go(dx, dy, speed=1.9, hold=dict(near=(14, -17)))
        keys.stick(); me.dir = 'right' if H.x > me.x else 'left'
    me.p = HOLD; me.calm = False; yield from me.play(Key(HOLD, 7, lift=2)); keys.let('light'); [f.hidden or setattr(f, 'move', None) for f in (tow or ())]; W.leave(22); st.k = .16; st.at = None
def slide_to(W, s, G, sp):                             # who stands is drawn too: it runs from it and gets nowhere, its feet plough
    H = W.H; w = sgn(G.x - H.x); q = [0.0, 0]
    def m(f):
        q[1] += 1; q[0] = min(sp[0], q[0] + .08); f.dir = 'right' if w > 0 else 'left'; f.drag_ = 1; f.steps += 1; lying = next((g for g in W.F if g.X * w > 0 and not g.top), None); x = H.x + w * (H.half * .82 + f.half * .82 + (lying.half * 1.6 if lying else 0)); f.lift = 0
        if abs(f.x - x) <= q[0] + .5: f.drag_ = 0; f.stunned = 30; f.side = w; f.top = False; f.X = x - H.x; W.F.append(f); yo = 9 if w > 0 else -7; f.slot = lambda: (H.x + f.X * .85, H.y + yo, 0); f.move = stay(f.slot); W.n += 1; H.flash = 2; f.flash = 2; H.sink = min(7, H.sink + 1); clang(f.c, (f.x + H.x) / 2, H.y, H.high, W.me.L, -w, .6); return
        f.x -= w * q[0]; f.y += (H.y + (9 if w > 0 else -7) - f.y) * .08
        if q[1] % 7 == 0: furrow(f.c, f.x + w * 2, f.x + w * (4 + 7 * q[0]), f.y + 1, W.me.L, 24); f.c.burst('dirt', f.x, f.y, 1, 2, 1.2, 180 if w < 0 else 0, 50, lift=1.2, shape='chip', rest=5, glow=False)
    G.move = m; return G
def press_down(me, H, F, G, says=(), N=15):              # heavy held: weight after weight goes into it; let go, it cracks
    c, st, L = me.c, me.st, me.L; keys.press('heavy', L); st.k = .3; top = H.tall + st.r + 4; st.at = (H.x - 6 * me.f, top, H.y); yield from me.play(Key(CRADLE, 7, how='both', lift=1)); W = Heavy(me, H); W.side = False; W.pour(1, 3); H.touch(0, 0, 200); c.down.R = 80; sp = [.5]
    for j, f in enumerate(F): W.slot(f, wait=3 + 5 * j)
    for j in range(L):
        keys.say(says[j]) if j < len(says) else None
        if j: H.load = min(3, j + 1); H.sink += 1; H.flash = 2; clang(c, H.x, H.y, H.high * 2, L, me.f, .5); sp[0] = (.5, 1.1, 1.9)[j]
        if j == min(1, L - 1):
            for g in G: slide_to(W, st, g, sp)
        c.down.fast = 1 + j
        for i in range(N): me.p = CRADLE.mix(HEEL, min(1, (j * N + i) / 9)); me.calm = False; me.tremble = i > N - 4 or j == L - 1 and i > N - 9; H.stunned = 60; st.at = (H.x - 6 * me.f, top - H.sink + math.sin(i * .5), H.y); yield
        keys.stage(j + 1); st.pulse = 4; c.jolt = 1 + j
    yield from wait(2); me.tremble = 0; keys.let('heavy'); c.down.none(); c.down.fast = 1; keys.say('let go: it breaks, they drop into its hole'); f_ = me.f; hx, hy = H.x, H.y; H.load = 0; empty(me); c.stop = 3; c.jolt = 6; H.wreck(1.5, 10 + 8 * H.big); N_ = len(W.F); clang(c, hx, hy, 9, L, f_, (.8, .95, 1.22)[L - 1], -10); trodden(c, hx, hy, 13 + 5 * N_, L); st.at = (hx, 44, hy - 6); down = []
    for j, f in enumerate(sorted(W.F, key=lambda f: f.x)):      # nobody is thrown: what held them up is gone, they come down side by side where it stood, and their weight goes home
        X = max(me.x + 27, hx + (j - (N_ - 1) / 2) * 19); Y = hy + (-3, 5)[j % 2]; f.drag_ = 0; f.gone = 0
        def m(s, X=X, Y=Y, q=[-2 - 3 * j, 0.0]):
            q[0] += 1; s.stunned = max(s.stunned, 8)
            if q[0] < 0: return
            s.x += (X - s.x) * .4; s.y += (Y - s.y) * .4
            if s in down: return
            q[1] += .9; s.lift = max(0, s.lift - q[1])
            if s.lift <= 0 and abs(s.x - X) < 2: down.append(s); s.flash = 2; s.sink = 4; c.jolt = 3; c.dust(X - 6, Y, 5, -1); c.dust(X + 6, Y, 5, 1); steal(c, s, st, 12)
        f.move = m
    yield from me.play(Key(WIDE, 3, -4, 'snap')); yield from until_(lambda: len(down) >= N_, 16); yield from me.play(Key(CRADLE, 9, 0, 'both')); st.k = .16; st.at = None
    if L == 3:
        for f in down: f.wreck(1.5, 7); clang(c, f.x, f.y, 8, L, f_, .7); c.jolt = 3; yield from wait(3)
    for f in down: f.sink = 0
    yield from me.play(Key(CRADLE, 5)); empty(me)
    for f in down: f.move = None; f.stunned = 0
def b_light(level):
    X0 = (42, 82, 42)[level - 1]; c, me, st = stage_(level, X0); A = Mob(c, X0 + 62, 68, 'grazer', 40, .7, -5); B = Mob(c, X0 + 92, 80, 'kite', 68, 1, 8); H = Mob(c, X0 + 140, 72, 'crab', 88, 1.1); C = Mob(c, 214, 70, 'collie', 116, 1) if level == 3 else None; K = Mob(c, 98, 138, 'imp', None) if level == 2 else None
    def go():
        yield from me.stand(6); yield from until_(lambda: A.x - me.x < 46, 14); keys.say('light: over it, and home with its weight'); yield from hook1(me); yield from back(me, 5); yield from me.stand((8, 0, 0)[level - 1]); B.nears(50, 1.6, 7); A.gone = 1
        keys.say('and one more'); yield from until_(lambda: B.x - me.x < 56, 12); yield from hook2(me); yield from back(me, 5); B.gone = max(1, B.gone)
        if level > 2: keys.say('the third goes round him'); yield from light3(me); yield from back(me, 4)
        F = [f for f in (A, B) if f.gone]; H.gone = 0; H.lift = 0; H.nears(58, 2); yield from until_(lambda: H.x - me.x < 64 and H.lift <= 0, 16); keys.say('light held: this one is down now')
        if C: C.nears(108, 2)
        if K: K.way = (98, 91); K.speed = 1.8; K.dir = 'right'
        yield from lay_on(me, H, F, ([(-10, 14), (24, 6), (-16, -16)], -42, 32)[level - 1], None if level < 3 else crash_push(level), (16, 12, 12)[level - 1], [K] if K else None); keys.say('let go: they slip off'); yield from back(me, 6)
        for f in c.foes: f.hidden or f.off(2)
        yield from home(me, X0, 10)
    return film(c, go())
def crash_push(level):
    def on(H, o): w = sgn(o.x - H.x); o.cool = 60; clang(o.c, (o.x + H.x) / 2, max(o.y, H.y), 9, level, w, .9); o.wreck(1.8, way=.8 * w); o.c.jolt = 4
    return on
def b_heavy(level):
    X0 = (42, 34, 32)[level - 1]; c, me, st = stage_(level, X0); A = Mob(c, X0 + 48, 68, 'grazer', 36, .5, -4); B = Mob(c, X0 + 66, 80, 'kite', 52, .7, 8); H = Mob(c, X0 + 104, 71, 'crab', (80, 58, 74)[level - 1], .8); K = Mob(c, 190, 71, 'collie' if level < 3 else 'crab', (150, 88, 122)[level - 1], .9) if level > 1 else None
    def go():
        yield from me.stand(6); yield from until_(lambda: A.x - me.x < 44, 14); keys.say('light: their weight goes into the stone'); yield from light1(me, 0); yield from back(me, 5); yield from hook2(me, 0) if level == 1 else wait(0); yield from back(me, 5) if level == 1 else wait(0)
        F = [A, B]; keys.say('heavy: all of it into one of them')
        if level < 3:
            yield from pour_on(me, H, F, 'it can not lift a foot, they fall on it'); yield from until_(me.W.all_in, 20); yield from wait(6)
            if level == 2: keys.say('heavy again: the weight goes to the next'); yield from pass_on(me, K, F); yield from until_(me.W.all_in, 20); yield from wait(5)
            me.W.leave(16, True)
        else: yield from two(me, H, K, F)
        yield from back(me, 5); yield from b_heavy2(c, me, level, A, B, H, K)
        for f in c.foes: f.hidden or f.off(2.4)
        yield from home(me, X0, 8)
    return film(c, go())
def b_heavy2(c, me, level, A, B, H, K):
    D = H if level != 2 else K; F = [f for f in (A, B, H) if f is not D and not f.hidden]; G = []
    if level > 1: G = [Mob(c, 200, 73, 'grazer' if level == 2 else 'collie', 76 if level == 3 else 118, 3), *([Mob(c, -18, 66, 'grazer', 26, 2, -6)] if level == 3 else [])]
    if level == 2: G = G[:1]
    if D.x - me.x > 92: keys.stick(1); yield from me.go(D.x - me.x - 84, run=True); keys.stick()
    for f in G: f.way = (D.x + 44 * sgn(f.x - D.x), f.y)
    keys.say('they hang there still: heavy held'); yield from me.stand((12, 1, 9)[level - 1])
    yield from press_down(me, D, F, G, (('heavy held: more and more weight',), ('heavy held: more and more weight', 'now those who stand are drawn too'), ('heavy held: more and more weight', 'now those who stand are drawn too', 'nobody gets away'))[level - 1], (24, 10, 12)[level - 1]); yield from back(me, 6)
def two(me, H, K, F):                                 # level 3: one throw, two of them heavy: they fall into each other, and all between them with them
    c, st, L = me.c, me.st, me.L; keys.tap('heavy'); st.aim = over(me, (-20, 12)); yield from me.play(Key(YANK, 9, -2, 'both', lift=1)); a, b = abs(H.x - me.x), abs(K.x - me.x); k = st.n; st.fly([(-4, 5), (a, H.high + 4), (b - 6, K.high)], 8, 'into'); got = []
    for i, _ in enumerate(me.play(Key(OUT, 8, 6, 'into', lift=0, smear=True))):
        if st.x > H.x - 4 and not got: got.append(Heavy(me, H)); got[0].pour(2); clang(c, H.x, H.y, H.high, L, me.f, .45)
        yield
    got = got or [Heavy(me, H)]; W = Heavy(me, K); W.pour(2); clang(c, K.x - 9, K.y, K.high, L, me.f, .5); c.stop = 3; got[0].pour(2); V = got[0]; keys.say('two are heavy: they fall into each other'); me.W = V; st.at = ((H.x + K.x) / 2, 34, me.y); c.down.point(lambda: ((H.x + K.x) / 2, me.y), 84)
    for j, f in enumerate(F): V.slot(f, wait=2 + 3 * j)
    v = .2
    for i in range(40):
        d = K.x - H.x; me.p = PALM.mix(HEEL, min(1, i / 8)); me.calm = False
        if d < 24: break
        v = min(3.4, v * 1.16 + .05); H.x += v; K.x -= v
        if i % 3 == 0: furrow(c, H.x - 10, H.x - 2, H.y + 1, L, 30); furrow(c, K.x + 2, K.x + 10, K.y + 1, L, 30)
        yield
    clang(c, (H.x + K.x) / 2, me.y, 10, L, 1, 1.15); c.stop = 3; c.jolt = 6; K.wreck(2, 12, .8); yield from me.play(Key(WIDE, 7, -3, 'snap')); V.leave(18, True)
# c Down Is Where I Point
AIM = {(1, 0): (16, -14), (1, -1): (12, -25), (0, -1): (6, -29), (1, 1): (13, -5), (0, 1): (9, -1), (-1, 0): (16, -14)}
def pointing(x, y, k=0): f = x or 1; return P(lean=.1 + k, near=AIM.get((abs(x), y), (16, -14)), far=(5, -8), feet=((-5, 0), (3, 0)), hang=F_(10 + 40 * k, wave=2))
def jab(me, x=1, y=0, nw=6, reach_=56, up=12, turn=True):        # light: it falls straight along the stick, the thread taut
    if x and turn: me.dir = 'right' if x > 0 else 'left'
    keys.stick(x, y); keys.tap('light'); q = pointing(x, y); yield from tell(me, WIND if y <= 0 else RAISE, (-20, 16 + 10 * y), q, [(10, up), (reach_, up)], ns=4, how='into', nw=nw, keep=4, go=3, on=take(me), dy=y * 17)
FORM = {1: ((0, 0),), 2: ((9, -9), (-9, 9)), 3: ((13, 1), (-9, -13), (-10, 14)), 4: ((15, -8), (-9, -14), (-14, 9), (12, 12))}
def flock(me, F, turns, on, says=(), join=False):        # light held: the stick is their down: all who float fall that way together, slowly, each with room of its own
    c, st = me.c, me.st; keys.press('light'); d = [1.0, 0.0]; st.k = .3; v = [0.0]; C = [sum(f.x for f in F) / len(F), sum(f.y for f in F) / len(F)]; F.sort(key=lambda f: f.y)
    def m(s):
        j = F.index(s); a, b = FORM[min(4, len(F))][j] if len(F) != 3 else FORM[3][(1, 0, 2)[j]]; g = .16 - .03 * j; s.x += max(-3.4, min(3.4, (C[0] + a + 2 * math.sin(c.t * .07 + j * 2) - s.x) * g)); s.y += max(-2.6, min(2.6, (C[1] + b - s.y) * g)); s.lift += (9 + math.sin(c.t * .11 + j * 2.1) * 3 - s.lift) * .12; s.steps += 1; o = ran_into(s, 15, 11)
        if o and o not in F:
            on(s, o)
            if join and len(F) < 4: o.gone = 1; o.vx = 0; F.append(o); o.move = m
    for f in F: f.move = m
    for i, (x, y, n) in enumerate(turns):
        keys.say(says[i]) if i < len(says) and says[i] else None; keys.stick(x, y); g = math.hypot(x, y); d[:] = (x / g, y / g); c.down.along(x, y); p0 = me.p
        for k in range(n):
            v[0] = min(2.4, v[0] + .16); C[0] = max(30, min(142, C[0] + d[0] * v[0])); C[1] = max(56, min(80, C[1] + d[1] * v[0] * .8)); me.dir = 'right' if x > 0 else 'left' if x < 0 else me.dir; q = pointing(x, y); a = q.near; me.p = p0.mix(q, EASE['both'](min(1, k / 8))); me.calm = False; st.at = (max(17, min(160, me.x + me.f * a[0] + x / g * 26)), max(9, -a[1] + (0 if y else 0) - y * 6), me.y + y / g * 15); yield
    keys.let('light'); keys.stick(); c.down.none(); st.k = .16
    for f in F: f.move = None; f.gone = max(1, f.gone)
def tumble(F, x, y, on, top=8, chain=False, n=34):            # at once and fast, till something stops them
    g = math.hypot(x, y)
    for j, f in enumerate(F):
        def m(s, q=[.7, 0], j=j):
            q[1] += 1
            if q[1] <= 2 * j: return
            q[0] = min(top, q[0] * 1.24 + .1); s.x += x / g * q[0]; s.y += y / g * q[0] * .7; y or lane(s, s.c.me, sgn(x), 1 if (j % 2) else -1, 72); s.lift += (6 - s.lift) * .16; s.stunned = max(s.stunned, 12); o = ran_into(s, 15, 12)
            if o and o not in F: on(s, o)
            elif q[1] > n or not -30 < s.x < 206: s.move = None; s.vx = x * 2; s.hidden = s.hidden or not -28 < s.x < 204
        f.move = m
def heave(me, F, x, y, on, say=None, fall=None, high=32):                     # heavy: he says it hard: the stone shoots out along the stick till the thread stops it, and all fall after it
    c, st, L = me.c, me.st, me.L; keys.stick(x, y); keys.tap('heavy')
    if x: me.dir = 'right' if x > 0 else 'left'
    st.gapto = 1.8 if L == 1 else 4.4; st.aim = over(me, (-24, 20)); yield from me.play(Key(YANK, 9, -2, 'both', lift=1)); st.dyto = 18 * y; r_ = min(64, me.x - 20 if me.f < 0 else 158 - me.x); st.fly([(8, 14), (r_, 13 if L == 1 else high)], 5, 'into'); c.down.along(x, y, 1.2); c.down.fast = 3; yield from me.play(Key(pointing(x, y, .16), 5, 7, 'into', lift=0, smear=True)); clang(c, st.x, st.y, st.up, L, me.f, .5); (fall or tumble)(F, x, y, on); keys.say(say) if say else None; yield from me.play(Key(pointing(x, y, .22), 4, 2))
    yield from until_(lambda: not any(f.move and not f.hidden for f in F), 24 - 9 * bool(fall)); c.down.none(); c.down.fast = 1; keys.stick(); st.gapto = 1.8; empty(me)
def carry(F, level, most, keep=False):                               # who is struck falls on with them, till the last one stops them all
    n = [0]
    def on(f, o):
        if most < 1: return
        n[0] += 1; o.cool = 30; w = sgn(f.v[0]); c = f.c; clang(c, (f.x + o.x) / 2, max(f.y, o.y), (f.lift + o.lift) / 2 + 9, level, w, .6 + .15 * n[0])
        if n[0] < most and not o.big: o.gone = 1; o.lift = max(o.lift, 5); o.flash = 2; F.append(o); v = f.move; tumble([o], w, 0, on, 6.5); return
        c.stop = 2; c.jolt = 4; o.wreck(2, way=w) if not o.big else o.touch(w, 3, 24)
        for g in F: g.hidden or (setattr(g, 'move', None), setattr(g, 'gone', int(keep)), setattr(g, 'vx', -1.2 * w), setattr(g, 'stunned', 26), setattr(g, 'flash', 2))
    return on
def train(me, S, E):                                      # level 3: they fall into S, it falls on ahead of them, a wedge of three, and E stops them all: the two break on each other, the thrown ones drop there and lie
    c, L = me.c, me.L; v = [0.0]; hit = [0]
    def fall(F, x, y, on):
        for f, row, lag, dy in zip(F, (62, 82), (19, 17), ((15, 0), (3, -1))):
            def m(s, q=[.9], row=row, lag=lag, dy=dy):
                s.stunned = max(s.stunned, 12); s.lift += (6 - s.lift) * .2; s.y += (row - s.y) * .3
                if hit[0] < 1:
                    q[0] = min(6.5, q[0] * 1.3 + .1); s.x = min(s.x + q[0], S.x - lag)
                    if s.x >= S.x - lag and s is F[0]: hit[0] = 1; v[0] = 1.6; S.gone = 1; S.lift = 1; S.move = lead; S.flash = 2; s.flash = 2; clang(c, S.x - 9, S.y, 13, L, 1, .6); c.stop = 2; c.jolt = 3
                elif hit[0] < 2: s.x += (S.x - lag - s.x) * .6
                else: s.flash = 2; s.move = tossed(*dy, 8, None, 10, 8)
            f.move = m
    def lead(s):
        v[0] = min(5.2, v[0] * 1.22 + .1); s.x += v[0]; s.y += (E.y - s.y) * .3; s.lift += (6 - s.lift) * .3; s.stunned = max(s.stunned, 12)
        if s.x >= E.x - 17: hit[0] = 2; clang(c, E.x - 9, E.y, 12, L, 1, .9); c.stop = 3; c.jolt = 5; E.wreck(1.7, way=.5); s.wreck(1.5, way=-.3)
    return fall
FALLING = P(lean=.62, near=(17, -9), far=(13, -6), head=(1, 1), feet=((-13, -1), (-9, 0)), hang=F_(30, wave=3, far=1.25))
BRAKE = P(lean=-.26, sink=3, near=(13, -14), far=(11, -9), feet=((4, 0), (9, 0)), hang=F_(-22, wave=1, far=1.1))
BEHIND = ((-13, -16, 4), (-17, 16, 3), (-35, -14, 7), (-39, 15, 2))       # they fall beside him and after him, never through him
def ride(me, F, turns, on, says=(), out=None, last=None):               # heavy held: his own weight goes too: he falls along the stick, and they with him, faster each stage
    c, st, L = me.c, me.st, me.L; keys.press('heavy', L); yield from me.play(Key(YANK, 6, 0, 'both', lift=3)); v = [0.0, 0.0]; N = sum(q[2] for q in turns); i = 0; st.k = .4; got = 0; c.down.fast = 2.4
    for j, f in enumerate(F):
        a, b, u = BEHIND[j % 4]
        def m(s, a=a, b=b, u=u, n=[0]): n[0] += 1; g = math.hypot(*v) or 1; w = v[0] / g; X, Y, U = me.x + a * w + b * 1.25 * abs(v[1]) / g, me.y + b * (.45 + .55 * abs(w)) + v[1] / g * a * .4, 9 + u; k = .06 + .16 * min(1, n[0] / 14); s.x += (X - s.x) * k; s.y += (Y - s.y) * k; s.lift += (U - s.lift) * .15; s.stunned = max(s.stunned, 10)
        f.move = m
    me.calm = False; seed = 3; tail = []; run = [1]
    def air(sc, t):
        if run[0]: wake_(sc, me.x, me.y, me.lift + 13, 15, v, L, t, seed, -1.2)
    c.each.append(air)
    for h, (x, y, n) in enumerate(turns):
        keys.say(says[h]) if h < len(says) and says[h] else None; keys.stick(x, y); c.down.along(x, y); g = math.hypot(x, y)
        for _ in range(n):
            i += 1; s_ = min(L - 1, i * L // N); top = (3.0, 4.1, 5.0)[s_]
            if s_ > got: got = s_; keys.stage(s_); st.pulse = 3; c.jolt = 1
            v[0] += (x / g * top - v[0]) * .14; v[1] += (y / g * top * .62 - v[1]) * .16; me.x += v[0]; me.y = max(46, min(90, me.y + v[1])) + ((72 - me.y) * .12 if not y else 0)
            if abs(v[0]) > .5: me.dir = 'right' if v[0] > 0 else 'left'
            k = min(1, i / 9) * min(1, .35 + abs(v[0]) / 4); me.p = P().mix(FALLING, k); me.p.phase = i * .6; me.lift = 5 + 2 * math.sin(i * .2); st.at = (me.x + v[0] * 9 + me.f * 12 * min(1, abs(v[0]) / 2), 13 - min(0, v[1]) * 6, me.y + v[1] * 5); i % 4 or c.dust(me.x - 9 * me.f, me.y, 5, me.f)
            for o in c.foes:
                if o not in F and not o.hidden and not o.move and o.cool <= 0 and abs(o.x - me.x - 10 * me.f) < 17 and abs(o.y - me.y) < 11: on(me, o)
            yield
    keys.stage(L); keys.let('heavy'); c.down.none(); c.down.fast = 1; x, y = out or turns[-1][:2]; run[0] = 0; w = sgn(x) if x else me.f; me.dir = 'right' if w > 0 else 'left'; keys.say('let go: he stops, they do not')
    past(me, F, w, last or hammer(L, len(F)), 72)
    empty(me); st.at = None; st.aim = (30, 16); c.dust(me.x + 9 * w, me.y, 8, -w); c.dust(me.x + 4 * w, me.y, 6, w); yield from me.play(Key(BRAKE, 5, 7, 'out', lift=0)); yield from me.play(Key(BRAKE, 15, 1)); st.k = .16; keys.stick()
def wake_(sc, X, Y, up, high, v, L, t, seed, z):           # the torn air behind who falls sideways
    s = math.hypot(*v); W = high * .72
    if s < 2.4: return
    n = min(27, s * 4.2); ux, uy = v[0] / s, v[1] / s; px = {}
    for i in range(round(n * 2)):
        k = i / n / 2; h = W * (1 - k) ** .7; q = -h
        while q <= h:
            x, y = round(-ux * i / 2 - uy * q), round(-uy * i / 2 + ux * q); f = abs(q) / max(.1, h); q += .5
            if y > up + 2 or soft(q * 1.9 + 30, i * .22 - t * .8 + seed, 6) < .22 + k * .62: continue
            px[x, y] = ('W' if f < .3 and k < .4 else 's' if k < .55 else 'u') if L == 1 else ('W' if f < .45 and k < .5 else 'y') if L == 2 else ('k' if f < .62 and k < .7 else 'p' if k < .6 or f < .5 else 'i')
    sc.put(Cell(px, True), X, Y, lift=up, shadow=False, z=z)
def bump(level):                                        # slow, but a whole body: who stands is struck and stumbles
    def on(f, o): w = sgn(o.x - f.x); o.cool = 22; f.flash = 2; clang(f.c, (f.x + o.x) / 2, max(f.y, o.y), 14, level, w, .6); o.hit(2.6 * w, 0, up=1.4, stun=20, scrap=False)
    return on
def c_light(level):
    X0 = (34, 62, 30)[level - 1]; c, me, st = stage_(level, X0); A = Mob(c, X0 + 62, 72, 'crab', 42, .5); B = Mob(c, X0 + 64, 90, 'grazer', 46, .7, 16) if level > 1 else None; C = Mob(c, X0 + 66, 52, 'kite', 50, .8, -17) if level == 3 else None; D = Mob(c, X0 - 66, 73, 'kite', 40, .6) if level == 2 else None; E = Mob(c, 200, (74, 58, 78)[level - 1], 'collie', (100, 74, 104)[level - 1], 1.2, (2, -14, 6)[level - 1]); G = None
    def go():
        yield from me.stand(8); yield from until_(lambda: A.x - X0 < 46, 12); keys.say('light: it falls where the stick points'); yield from jab(me); keys.stick(); yield from back(me, 5)
        if level == 1: yield from me.stand(8); keys.say('again: it hangs higher'); yield from jab(me, up=20); keys.stick(); yield from back(me, 5)
        if level > 1: yield from jab(me, 1, 1); keys.stick(); yield from back(me, 4)
        if level == 2: keys.say('back too: down is anywhere'); yield from jab(me, -1, 0); keys.stick(); yield from back(me, 4); me.dir = 'right'
        if level == 3: keys.say('up, along, down the view: one each'); yield from jab(me, 1, -1); keys.stick(); yield from back(me, 4)
        F = [f for f in (A, B, C, D) if f and f.gone]; keys.say('light held: they fall where he points')
        for f in (E, G): f and (setattr(f, 'gone', 0), setattr(f, 'way', (f.way()[0], f.y)))
        yield from flock(me, F, ([(1, 0, 25), (0, -1, 16), (-1, 0, 26)], [(1, 0, 26), (0, -1, 16), (-1, 0, 30)], [(1, 0, 26), (0, -1, 12), (-1, 0, 22), (0, 1, 14)])[level - 1], bump(level), (None, ('the stick turns, and so does its fall', 'he steers them, all at once', 'who they strike falls with them')[level - 1], None, None), level == 3)
        keys.say('let go: they hang where they are'); yield from back(me, 6); yield from wait((10, 2, 2)[level - 1])
        for f in c.foes: f.hidden or (f.drop(6), f.off(2.2))
        empty(me); yield from home(me, X0, 10)
    return film(c, go())
def c_heavy(level):
    X0 = (28, 62, 34)[level - 1]; c, me, st = stage_(level, X0); A = Mob(c, X0 + 52, 66, 'crab', 42, .5, -6); B = Mob(c, X0 + 72, 78, 'kite', 56, .7, 6); S = Mob(c, X0 + (118, 118, 101)[level - 1], 73, 'collie', (106, 84, 81)[level - 1], 1.2); S2 = Mob(c, 2, 71, 'crab', 40, .6) if level == 2 else Mob(c, 178, 74, 'crab', 114, 1.3) if level == 3 else None
    Q = [Mob(c, x, y, k, g, v, y - 72) for x, y, k, g, v in ((226, 50 - 12 * (level == 3), 'grazer', 52, 1.5), (240 - 18 * (level == 3), 92 + 7 * (level == 3), 'kite', 66 - 8 * (level == 3), 1.5))]
    def go():
        yield from me.stand((6, 6, 3)[level - 1]); yield from until_(lambda: A.x - me.x < 48, 10); keys.say('light: they lose their weight'); yield from jab(me, nw=5); keys.stick(); yield from back(me, 5); F = [f for f in (A, B) if f.gone]
        keys.say('heavy: that way, at once'); yield from heave(me, F, 1, 0, carry(F, level, 1, level == 2), 'till something stops them' if level < 3 else 'who is struck falls on with them', train(me, S, S2) if level == 3 else None, 32 if level < 3 else 45); yield from back(me, 4)
        if level == 2: keys.say('and the other way'); F = [f for f in (A, B) if not f.hidden]; [setattr(f, 'stunned', 0) for f in F]; yield from heave(me, F, -1, 0, carry(F, level, 1)); me.dir = 'right'; yield from back(me, 4)
        for f in (A, B): f.hidden or (setattr(f, 'way', (f.x + 60, 72)), setattr(f, 'speed', 2)) if level != 2 else f.hidden or f.off(2.4)
        if level == 3: A.way, B.way, A.speed, B.speed = (240, 58), (240, 88), 2.8, 2.8
        for f, g, d in zip(Q, (38, 54), (-4, 5)): f.nears(g, 2.6, d)
        if level == 3:                                     # round those who lie there, not through them
            for f, g, d, y in zip(Q, (38, 54), (-4, 5), (38, 99)): f.speed = 3.3; f.way = lambda f=f, g=g, d=d, y=y: (me.x + g, 72 + d if f.x < 118 else y)
            Q.append(Mob(c, -14, 76, 'kite', 34, 2.4, 6))
        T = Mob(c, (216, -30, 218)[level - 1], 72, 'crab'); T.way = ((138, 72), (20, 72), (142, 72))[level - 1]; T.speed = 1.2; yield from until_(lambda: all(abs(f.x - me.x) < 58 and abs(f.y - 72) < 9 for f in Q[:2]), 22); keys.say('light again')
        yield from (jab(me, nw=5) if level < 3 else gulp(me, 1, 5)); keys.stick(); yield from back(me, 3); [setattr(f, 'gone', 0) for f in c.foes if f not in Q]
        yield from ride(me, [f for f in Q if f.gone], ([(1, 0, 22)], [(1, 0, 18), (0, 1, 5), (-1, 0, 20)], [(1, 0, 15), (0, -1, 7), (-1, 0, 15), (0, 1, 6), (1, 0, 12)])[level - 1], bump(level), (('heavy held: he falls that way with them',), ('heavy held: he falls that way with them', None, 'stick back: all of them turn with him'), ('heavy held: he falls that way with them', None, 'faster and faster, wherever he points'))[level - 1])
        yield from back(me, 5); [f.hidden or f.off(2.4) for f in c.foes]; yield from home(me, X0, (8, 5, 3)[level - 1], 4.6)
    return film(c, go())
# the big one, and a whole fight
def lunge(G, me, far=3.8):                             # the big one's own blow: it shakes, then throws itself forward; without weight it does not stop where it wants
    G.shake = 1; yield from wait(11); G.shake = 0; w = sgn(me.x - G.x); G.dir = 'right' if w > 0 else 'left'; G.vx = far * w; G.c.dust(G.x - 10 * w, G.y, 7, -w); yield from wait(10)
def beats(level, G, n, F=()):                          # who falls into the big one strikes it; the last blow breaks it
    q = [0]
    def on(f, o):
        if o is not G: return crash(level, .8, 'other')(f, o)
        q[0] += 1; w = sgn(G.x - f.x); clang(f.c, (f.x + G.x) / 2, max(f.y, G.y), 14, level, w, .7 + .15 * q[0]); G.touch(w, 1.5, 24); f.move = tossed(-22 * w, -16, 9, None, 14, 9); f.c.jolt = 4; f.c.stop = 2 if q[0] >= n else 0
        if q[0] >= n: G.wreck(2.1, 16, .8 * w)
    return on
def bite(me, f):                                       # a small one hops in from behind
    w = sgn(me.x - f.x); f.gone = 0; f.move = None; f.way = None; f.x = me.x - 27 * w if abs(f.x - me.x) > 27 else f.x; f.y = me.y; f.lift = .1; f.vu = 2.2; f.vx = 2.6 * w; yield from wait(4); clang(me.c, me.x - 7 * w, me.y, 12, 1, w, .6); f.vx = -1.6 * w; f.stunned = 12; me.c.stop = 2; yield from me.struck(1 if w == me.f else -1, 9); f.nears(40, 1.2)
def pound(c, me, level, G, need, power=1.0, back_=None):      # bodies thrown into the big one: it slides from each, the last one breaks it
    q = [0]
    def on(f, o):
        if o is not G: return into_one(level)(f, o)
        q[0] += 1; w = sgn(G.x - f.x); last = q[0] >= need; clang(c, (f.x + G.x) / 2, max(f.y, G.y), 14, level, w, .7 if not last else 1.0); f.flash = 2; f.move = tossed(-20 * w, (-20, 18)[q[0] % 2], 9, None, 16, 9); c.jolt = 5
        if last: G.wreck(2.1, 16, .5 * w); c.stop = 3
        else: G.flash = 2; G.stunned = 20; G.vx = 1.5 * power * w; c.stop = 1
    return on
def aside(at): return lambda s: (setattr(s, 'x', s.x + (at[0] - s.x) * .22), setattr(s, 'y', s.y + (at[1] - s.y) * .22), setattr(s, 'lift', s.lift + (at[2] - s.lift) * .22), setattr(s, 'steps', s.steps + s.c.t % 2))
def beaten(me, G, F, blows=3, R=22):                    # light held at the big one: the stone hangs short of it and higher, the two swing round it, down into its chest and up again behind
    c, st = me.c, me.st; keys.press('light'); T = [-1.05]; k_ = [0.0]; n = [0]; st.k = .3; st.gapto = 3.4; X = [G.x - R - 13]; st.at = (X[0], 31, me.y); c.down.point(lambda: (st.x, st.y), 58)
    def slide(w):
        for v in (1.6, 1.2, .8, .4): G.x += v * w; yield
    def blow(f):
        n[0] += 1; clang(c, G.x - 9, G.y, 15, me.L, 1, .8); f.flash = 1; G.flash = 2; G.stunned = 7; c.jolt = 3; c.stop = 1; c.go(slide(1)); c.dust(G.x + 8, G.y, 5, 1)
    def m(s, j):
        a = T[0] + j * math.pi; X_, Y, U = X[0] + math.cos(a) * R, 72 + math.sin(a) * 10, 14 - 8 * math.cos(a); k = k_[0]; s.x += (X_ - s.x) * k; s.y += (Y - s.y) * k; s.lift += (U - s.lift) * k; s.steps += 1
    for j, f in enumerate(F): f.move = lambda s, j=j: m(s, j)
    yield from me.play(Key(HOLD, 5, how='both', lift=2)); walk = None
    while n[0] < blows or T[0] % math.pi < .7:
        k_[0] = min(1, k_[0] + .2); t = T[0]; T[0] += .33 - .15 * math.sin(2 * t); X[0] += (G.x - R - 13 - X[0]) * .3; st.at = (X[0], 31, me.y)
        if t // math.pi != T[0] // math.pi and n[0] < blows: blow(F[int(T[0] // math.pi) % 2])
        if n[0] == 1 and not walk: keys.stick(1); walk = me.go(13, speed=.8, hold=dict(near=(14, -17), far=(8, -13)), turn=False)
        if walk and next(walk, 1): keys.stick(); me.p = HOLD; me.calm = False
        yield
    keys.let('light'); keys.stick(); c.down.none(); st.gapto = 1.8; st.k = .16; st.at = None
    for f in F: f.move = None; f.vx, f.vy = 0, 0
def a_big(level):
    c, me, st = stage_(level, 34); G = Mob(c, 94, 72, 'banger', 46, .45); A = Mob(c, 180, 50, 'grazer', None); B = Mob(c, 190, 92, 'kite', None)
    def go():
        yield from me.stand(5); yield from until_(lambda: G.x - me.x < 48, 14); keys.say('light: too heavy to lift, but now it slides'); G.vx = 0; yield from light1(me, 0); yield from back(me, 3); G.speed = 0; A.speed = B.speed = 1.9; A.way = (me.x + 44, 50); B.way = (me.x + 62, 90)
        G.shake = 1; yield from me.stand(9); G.shake = 0; keys.say('it shoots, and its own shot throws it back'); keys.stick(0, -1); c.go(me.go(0, -16, run=True, turn=False)); ball(c, G, -1, n=15, y=8); G.vx = 1.9; yield from wait(20); keys.stick(); G.vx = 0
        keys.say('light: the small ones hang'); G.gone = 1; B.way = (me.x + 46, 66); B.speed = 2.6; yield from until_(lambda: B.y < 74, 8); yield from light1(me, 0); [setattr(f, 'gone', 2) for f in (A, B)]; A.move, B.move = aside((G.x - 24, 60, 11)), aside((G.x - 46, 84, 11)); yield from back(me, 4)
        keys.say('light held: they beat it as they go round'); keys.stick(0, 1); yield from me.go(0, 16, run=True, turn=False); G.way = None; yield from beaten(me, G, [A, B]); A.gone = B.gone = 2; A.move, B.move = aside((G.x - 44, 88, 14)), aside((G.x - 50, 56, 14)); yield from back(me, 3)
        keys.say('heavy: down is there now, just before it'); on = pound(c, me, level, G, 2); X = min(G.x, 132); yield from hurl(me, X - me.x - 4, 48); st.gapto = 5
        for j, f in enumerate((A, B)): f.move = fall_to(lambda f=f, j=j: (G.x - 17, 72 + (-3, 4)[j], 4), lambda f: on(f, G), 2 + 9 * j)
        yield from me.play(Key(PALM, 6)); keys.say('two bodies fall into it'); yield from until_(lambda: G.hidden, 26); yield from me.play(Key(PALM, 5)); c.down.none(); empty(me); st.gapto = 1.8; yield from back(me, 6); [f.hidden or f.off(2) for f in c.foes]; yield from home(me, 34, 7)
    return film(c, go())
def b_big(level):
    c, me, st = stage_(level, 44); G = Mob(c, 150, 72, 'banger', 74, .6); A = Mob(c, 90, 73, 'grazer', 36); B = Mob(c, 112, 71, 'kite', 53, .8); D = Mob(c, 206, 74, 'collie', 128, .8)
    def go():
        yield from me.stand(6); keys.say('light: the small ones hang'); yield from hook1(me, 2); yield from back(me, 4); A.gone = A.gone or 1; B.gone = B.gone or 1; keys.say('heavy: all of it into the big one'); yield from pour_on(me, G, [A, B], 'it sinks in, in the middle of its step'); yield from until_(me.W.all_in, 24); yield from wait(8); keys.say('and what floats falls on it'); me.W.leave(14, True); yield from back(me, 5); G.speed = .3; yield from me.stand(8)
        D.way = (G.x + 46, 73); D.speed = 2; yield from me.stand(6); yield from press_down(me, G, [A, B], [D], ('heavy held: more, and they fall again', 'now one who stands is drawn too'), 20); yield from me.play(Key(WIDE, 6)); yield from back(me, 6); [f.hidden or f.off(2) for f in c.foes]; yield from home(me, 44, 14)
    return film(c, go())
def c_big(level):
    c, me, st = stage_(level, 40); G = Mob(c, 146, 72, 'banger', 82, .5); A = Mob(c, 92, 70, 'crab', 40); B = Mob(c, 210, 90, 'kite', 64, .9, 17); D = Mob(c, 236, 54, 'grazer', 60, 1, -18)
    def go():
        yield from me.stand(6); yield from until_(lambda: A.x - me.x < 44, 12); keys.say('light: the small one hangs'); yield from jab(me, nw=5); keys.stick(); yield from back(me, 4); F = [A]; on = beats(level, G, 9); keys.say('heavy: it falls into the big one'); G.gone = 0; yield from heave(me, F, 1, 0, on); yield from back(me, 4)
        keys.say('light: the big one slides now'); keys.stick(1); yield from me.go(max(0, G.x - me.x - 52), run=True); G.nears(44, .5); [f.nears(g, 2, d) for f, g, d in ((B, 40, 10), (D, 36, -10))]; yield from until_(lambda: abs(B.x - me.x) < 62, 7); yield from light3(me); yield from back(me, 4); [setattr(f, 'gone', max(1, f.gone)) for f in (A, B, D, G)]
        yield from ride(me, [A, B, D], [(-1, 0, 12), (0, 1, 4), (1, 0, 16)], bump(level), ('heavy held: they all fall with him', None, 'and back, straight at it'), last=hammer(level, sum(not f.hidden for f in (A, B, D)), .7))
        yield from back(me, 6); [f.hidden or f.off(2) for f in c.foes]; yield from home(me, 40, 8, 4.4)
    return film(c, go())
def a_fight(level):
    c, me, st = stage_(level, 58); A = Mob(c, 104, 70, 'crab', 34); B = Mob(c, 8, 74, 'grazer', 30, .6); E = Mob(c, 190, 74, 'collie', 74, 1.2, 2); G = Mob(c, 236, 72, 'banger', 70, 0); Z = []
    def go():
        yield from me.stand(4); keys.say('light: round him, both hang'); yield from light3(me); yield from back(me, 3); keys.say('light held: they circle, he walks in'); yield from orbit(me, [A, B], 20, 27, .22, 8, 9, 5, 1.6); yield from back(me, 3); A.gone = B.gone = 1
        keys.say('a bite in the back'); yield from bite(me, E); keys.say('the leap'); keys.stick(-1); yield from me.dash(-46); keys.stick(); me.dir = 'right'; Z.append(Mob(c, -14, 70, 'kite', 40, 1.6)); E.nears(58, 1.6)
        keys.say('light: from all who are near'); yield from gulp(me, 1, 6); yield from back(me, 3); G.x = 196; G.speed = 2.2; G.way = (132, 72); F = [f for f in (A, B, E, Z[0]) if not f.hidden]; [setattr(f, 'gone', max(1, f.gone)) for f in F]; q = pound(c, me, level, G, 2, 1.0); G.vx = 0
        def act(): yield from wait(20); G.shake = 1; yield from wait(9); G.shake = 0; ball(c, G, -1, lambda: (st.x, st.up, me.y), 13); G.vx = 1.2; yield
        c.go(act())
        yield from cluster(me, F, me.x + 50, 38, ('heavy held: all fall in round the stone', 'longer: its shot falls in as well', 'its shells shut round them'), 13); keys.say('let go: each is flung its own way'); yield from fling(me, F, q, ((90, -2), (80, 5), (-16, 21), (-12, -34)), (0, 5, 0, 0)); yield from me.play(Key(WIDE, 12)); yield from back(me, 5); [f.hidden or f.off(2.4) for f in c.foes]; yield from home(me, 58, 8, 4)
    return film(c, go())
def b_fight(level):
    c, me, st = stage_(level, 48); A = Mob(c, 96, 72, 'grazer', 36); B = Mob(c, 116, 74, 'kite', 53); H = Mob(c, 170, 72, 'crab', 78, 1); E = Mob(c, 220, 71, 'collie', 122, 1.4); G = Mob(c, -40, 72, 'banger', 0, 0)
    def go():
        yield from me.stand(4); keys.say('light: over them, and home'); yield from hook1(me, 2); yield from back(me, 3); A.gone = A.gone or 1; B.gone = B.gone or 1; H.gone = 0; keys.say('light held: this one is down'); yield from lay_on(me, H, [A, B], 20, crash_push(level), 7); me.W = None; yield from back(me, 3); [setattr(f, 'gone', 1) for f in (A, B)]
        keys.say('the big one from behind: a miss'); G.x = me.x - 56; G.way = (me.x - 40, 72); G.speed = 1.4; c.go(lunge(G, me, 12)); yield from wait(8); keys.stick(-1); yield from me.dash(-38); keys.stick(); me.dir = 'right'; E.hidden or E.off(2); G.way = (me.x + 62, 72); G.speed = 1
        keys.say('heavy: all of it into the big one'); st.n = max(3, st.n); [setattr(f, 'gone', max(1, f.gone)) for f in (A, B, H)]; yield from pour_on(me, G, [A, B], 'it can not lift a foot'); yield from until_(me.W.all_in, 14); me.W.leave(9, True); yield from wait(1)
        yield from press_down(me, G, [f for f in (A, B, H) if not f.hidden], [], ('heavy held: more and more weight', 'they fall on it once more', 'nobody gets away'), 8); yield from back(me, 5); [f.hidden or f.off(2.4) for f in c.foes]; yield from home(me, 48, 8, 4)
    return film(c, go())
def c_fight(level):
    c, me, st = stage_(level, 44); A = Mob(c, 92, 70, 'crab', 38); B = Mob(c, 114, 74, 'kite', 54); E = Mob(c, 190, 72, 'collie', 100, 1.2); D = Mob(c, -14, 72, 'grazer', 30, .5); G = Mob(c, 420, 72, 'banger', None)
    def go():
        yield from me.stand(4); keys.say('light: they lose their weight'); yield from jab(me, nw=5); keys.stick(); yield from back(me, 3); A.gone = A.gone or 1; B.gone = B.gone or 1; keys.say('light held: they fall where he points'); yield from flock(me, [A, B], [(1, 0, 18), (0, 1, 9)], bump(level)); yield from back(me, 3); me.dir = 'right'
        keys.say('a bite in the back'); yield from bite(me, D); keys.say('heavy: that way, at once'); E.way = (150, 72); E.gone = 0; F = [A, B]; yield from heave(me, F, 1, 0, carry(F, level, 1, True)); yield from back(me, 2); G.x = 200; G.way = (138, 72); G.speed = 2
        keys.say('the leap'); keys.stick(1); yield from me.dash(34); keys.stick(); D.nears(34, 2.4); yield from gulp(me, 1, 4); yield from back(me, 2); F = [f for f in (A, B, D) if not f.hidden]; [setattr(f, 'gone', max(1, f.gone)) for f in F]; G.gone = 1
        yield from ride(me, F, [(-1, 0, 20), (0, -1, 7), (1, 0, 12)], bump(level), ('heavy held: he falls, and they with him', None, 'faster and faster, straight at it'), last=hammer(level, 3, .6)); yield from back(me, 4); [f.hidden or f.off(2.4) for f in c.foes]; yield from home(me, 44, 6, 4.4)
    return film(c, go())
# each set's one rule alone, slowly: one of them, then two
def a_rule(level):
    c, me, st = stage_(level, 44); A = Mob(c, 84, 72, 'crab', 38); B = Mob(c, 206, 74, 'grazer', None)
    def go():
        yield from me.stand(10); keys.say('light: it has no weight left, it hangs'); yield from light1(me, 0); yield from back(me, 8); yield from me.stand(12); keys.say('heavy: the stone stops there, that is down'); yield from hurl(me, 92, 24); gathered(me, [A]); yield from until_(lambda: math.hypot(*A.v) < .3, 30); yield from wait(17)
        c.down.none(); A.move = None; yield from back(me, 6); keys.say('two of them'); keys.stick(1); yield from me.go(A.x - me.x - 46); keys.stick(); B.x = 178; B.way = (me.x + 62, 74); B.speed = 2; yield from until_(lambda: B.x - me.x < 64, 30); B.gone = 1; steal(c, B, st); yield from me.stand(12)
        me.dir = 'left'; keys.stick(-1); keys.say('thrown the other way: down is there now'); yield from hurl(me, 62, 24); keys.stick(); gathered(me, [A, B]); yield from until_(lambda: False, 24); c.down.none(); [f.drop(10) for f in (A, B)]; empty(me); yield from back(me, 6); [f.off(1.6) for f in (A, B)]; yield from home(me, 44, 10)
    return film(c, go())
def b_rule(level):
    c, me, st = stage_(level, 40); A = Mob(c, 78, 72, 'grazer', 38); H = Mob(c, 136, 72, 'crab', 96, 0); B = Mob(c, 220, 73, 'kite', None)
    def go():
        yield from me.stand(10); keys.say('light: its weight goes into the stone'); yield from light1(me, 0); yield from back(me, 8); yield from me.stand(12); keys.say('heavy: all of it into another one'); yield from pour_on(me, H, [A], 'that one is down now: the first falls to it'); yield from until_(me.W.all_in, 30); yield from wait(14); me.W.leave(12, True); keys.say('it hangs there still'); yield from back(me, 8); yield from me.stand(6)
        B.gone = 1; B.lift = 9; B.move = lambda s: setattr(s, 'x', s.x - 1.6); yield from until_(lambda: B.x < 172, 30); B.move = None; st.n = 2; keys.say('two of them: the more, the harder'); yield from pour_on(me, H, [A, B]); yield from until_(me.W.all_in, 30); yield from wait(18); me.W.leave(16); empty(me); yield from back(me, 8); [f.off(1.6) for f in (A, B, H)]; yield from me.stand(12)
    return film(c, go())
def c_rule(level):
    c, me, st = stage_(level, 52); A = Mob(c, 98, 72, 'crab', 44); B = Mob(c, 122, 90, 'grazer', None); none = lambda f, o: None
    def go():
        yield from me.stand(10); keys.say('light: it has no weight left, it hangs'); yield from jab(me); keys.stick(); yield from back(me, 8); yield from me.stand(8); keys.say('light held: the stick is its down'); yield from flock(me, [A], [(1, 0, 24), (0, -1, 16), (-1, 0, 24)], none, (None, 'up is down', 'back is down')); yield from back(me, 6); me.dir = 'right'
        keys.say('two of them'); B.gone = 1; steal(c, B, st); yield from me.stand(16); keys.say('one stick, one fall for all'); yield from flock(me, [A, B], [(0, 1, 16), (1, 0, 20)], none); yield from back(me, 6); keys.say('who has weight feels nothing of it'); [f.drop(8) for f in (A, B)]; empty(me); yield from me.stand(8); [f.off(1.6) for f in (A, B)]; yield from me.stand(16)
    return film(c, go())
SCENES = {k: v for k, v in list(globals().items()) if k == 'arms' or k[:2] in ('a_', 'b_', 'c_') and k[2:] in ('rule', 'light', 'heavy', 'big', 'fight')}; LEVELS = {f'{s}_{n}': (l,) for s in 'abc' for n, l in (('rule', 2), ('big', 2), ('fight', 3))}
