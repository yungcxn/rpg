# plumb.py: the Plumb, the grey one's stone on a thread: down is where it says. He never swings it, he tells it where to fall.
# a Stolen Weight, b Scales, c That Way Down (scratch/alien/plumb/page.txt)
from scene import *
import scene
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
R_ = {1: 7, 2: 9, 3: 12}                             # px from the stone's middle to its end
HANG = {1: (13, 6), 2: (23, 15), 3: (-24, 31)}      # where it hangs by itself: a little askew, straight ahead, up behind him: down is elsewhere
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
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); lit = 1 if v * .6 - u * .8 > 0 else -1; r = R_[level] + 9; px = {}; fn = SHAPE_[level]
    for x in range(-r, r + 1):
        for y in range(-r, r + 1):
            X, Y = x / sx, y * sx; c = fn(X * u + Y * v, -X * v + Y * u, X, Y, lit, t, 0, gap)
            if c: px[x, y] = c
    return ink(px)
class Stone(Act):
    """the plumb on its own: x, up its middle, y the ground row it is over. aim (ahead, up) in his frame it hangs toward, fly() a way through places, load 0..1 how much it holds"""
    def __init__(s, c, me):
        super().__init__(c, {}, me.x, me.y, 'right'); s.me, s.level = me, me.level; s.aim = None; s.path = None; s.load = 0; s.n = 0; s.vx = s.vu = 0; s.trail = []; s.smear = False; s.gap = s.gapto = 1.8; s.free = False; s.ang = 90; s.angto = None; s.dy = 0; s.sq = 1; s.pulse = 0; s.r = R_[s.level]; s.k = .16; s.wide = 1
        a = s.want(); s.x, s.up = a; s.lift = 0; c.acts.append(s); me.st = s; c.st = s; s.thread = True; s.then = s.on = None; s.zz = 0; s.ring = False; s.max = s.level + 2
    def want(s):
        m = s.me; q = s.aim
        if q is None:
            q = HANG[s.level]; lo = {1: (15, 5), 2: (19, 8), 3: (-22, 12)}[s.level]; q = lerp(q[0], lo[0], s.load), lerp(q[1], lo[1], s.load); b = math.sin(s.c.t * .09) * (1 - s.load); q = q[0] + b * .8, q[1] + math.cos(s.c.t * .06) * 1.2 * (1 - s.load)
            if m.side_ == 'down': q = {1: (-11, 3), 2: (-19, 12), 3: (-21, 34)}[s.level]
        return m.x + m.f * q[0], q[1] + (m.lift + m.hover if s.aim is None else 0)
    def place(s, q): return (s.me.x + s.me.f * q[0], q[1])
    def fly(s, pts, n, how='into', smear=True, world=False, on=None, ring=False): s.on, s.hitset, s.ring = on, set(), ring; s.path = ([(s.x - s.me.x) * s.me.f] + [], pts, n, how, 0); s.way = curve([((s.x - s.me.x) * s.me.f, s.up), *pts]); s.smear = smear; s.vx = s.vu = 0; s.world_ = world; s.x0 = s.me.x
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
        s.dy += ((9 if s.up < 15 else -5) - s.dy) * .5 if s.ring else -s.dy * .5; s.y = m.y + s.dy; s.up = max(s.r * .55, s.up)
        if s.smear: s.trail.append((s.x, -s.up, s.c.t))
        s.trail = [q for q in s.trail if s.c.t - q[2] <= 6]
        if not s.path: s.smear = False
        h = s.root(); to = math.degrees(math.atan2(-(s.up - h[1]), s.x - h[0])) if s.angto is None else s.angto; d = (to - s.ang + 180) % 360 - 180; s.ang += max(-24, min(24, d * .5))
        s.alive()
    def root(s):                                    # where the thread is held: x, height
        m = s.me; far = m.p.far is not None and m.p.near is None; h = m.hand(1 if far else 0) if s.level < 3 or m.p.near or m.p.far or m.side_ == 'down' else (-4, -16); x, _, u = m.world(h); return x, u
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
        c = s.c; t = c.t; me = s.me; r = s.r; L = s.level; z = (-6 if s.up > 15 else 2) if s.ring else s.zz if s.zz else s.z if s.z else -6 if not s.path and (abs(s.x - me.x) < 17 or L == 3 and s.aim is None) and me.lift < 9 else 1.5
        w = r * .9 * (1 - min(.5, s.up / 90)); sc.flat(Cell({(x, y): 'g' for x in range(-16, 17) for y in range(-4, 5) if (x / w) ** 2 + (y / (w * .34)) ** 2 <= 1}), s.x, s.y); s.lean_grass(sc)
        sw = s.swept()
        if sw: sc.put(Cell(sw, True), s.x, s.y, shadow=False, z=z - .1)
        if s.thread: s.cord(sc, z)
        px = stone(L, s.ang, t, s.gap + (.8 + .7 * math.sin(t * .11) if L == 2 else 0), s.sq) 
        if s.pulse > 0: px = {q: {'w': 'u', 'u': 's', 's': 'W', 'k': 'k', 'n': 'y', 'b': 'W', 'p': 'i', 'i': 'e'}.get(v, 'W') for q, v in px.items()}
        s.shards(px, t); s.moons(sc, t, z) if L == 3 and not s.n else None; sc.put(Cell(px, True), s.x, s.y, lift=s.up, shadow=False, z=z)
    def shards(s, px, t):                             # each weight it holds is a black sliver close round it, point first, all the same way; an empty place is one not yet taken
        E = {1: 's', 2: 'W', 3: 'e'}[s.level]; m = max(3, s.max)
        for j in range(s.n):
            a0 = t * .075 + j * math.tau / m; r = s.r + (4 if s.level < 3 else 5.5); l = 10 / r
            for i in range(22):
                q = i / 21; a = a0 - q * l; w = 3.3 * math.sin(min(1, q * 1.5 + .1) * math.pi * .5) * (1 - max(0, q - .55) * 1.7)
                for v in range(round(w * 2) + 1): d = r - w / 2 + v / 2; px[round(math.cos(a) * d), round(math.sin(a) * d)] = E if v >= round(w * 2) - 1 and .12 < q < .4 else 'k'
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
    seed = random.randrange(99)
    if level == 1:
        def d(k, sc):
            px = {}; L = (7, 11, 10, 7, 4)[k] * size
            for j, (a, l, w) in enumerate(((8, 1, 2.6), (62, .6, 1.8), (118, .75, 2), (171, .5, 1.6), (232, .8, 2.2), (300, .65, 1.8))):
                a = math.radians(a * way + seed % 20); r0 = (0, 0, 2, 5, 7)[k] * size
                for r in range(round(r0 * 2), round(L * l * 2 + r0)): r /= 2; h = w * (1 - (r - r0) / (L * l + .1)) / 2; [px.__setitem__((round(math.cos(a) * r - math.sin(a) * q), round(math.sin(a) * r + math.cos(a) * q)), 'W' if k < 2 else 's' if k < 4 else 'o') for q in (-h, 0, h)]
            sc.put(Cell(ink(px) if k < 4 else px, True), x, y + yo, lift=up, shadow=False)
        fx(c, 5, d); c.burst('ssou', x, y + 1, up, round(5 * size), 2.2, 0 if way > 0 else 180, 120, lift=1.3, life=14, streak=4)
    elif level == 2:
        way_ = []; r = random.Random(seed)
        for j in range(6):
            a = j * 60 + r.uniform(-18, 18); p = [(0, 0)]
            for i in range(4): a = j * 60 + seed + (-1) ** (i + j) * r.uniform(24, 52); p.append((p[-1][0] + math.cos(math.radians(a)) * r.uniform(3, 5.5) * size, p[-1][1] + math.sin(math.radians(a)) * r.uniform(2.4, 4.6) * size))
            way_.append(p)
        def d(k, sc):
            px = {}; to = (2, 4, 4, 4, 4, 4, 4)[k]; fr = (0, 0, 0, 1, 1.8, 2.6, 3.3)[k]
            for p in way_:
                for i in range(4):
                    for e in range(12):
                        q = i + e / 12
                        if fr <= q < to: X, Y = lerp(p[i][0], p[i + 1][0], e / 12), lerp(p[i][1], p[i + 1][1], e / 12); px[round(X), round(Y)] = 'W' if k < 4 else 'y'; (px.setdefault((round(X), round(Y) + 1), 'y') if q < 2 else None)
            sc.put(Cell(ink(px), True), x, y + yo, lift=up, shadow=False)
        fx(c, 7, d); c.burst('uwk', x, y + 1, up, round(5 * size), 2.1, 0 if way > 0 else 180, 150, lift=1.2, streak=4, life=13); c.burst('WWyb', x, y + 1, up, round(4 * size), 2.6, 0 if way > 0 else 180, 120, lift=1, life=13, streak=5)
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
def smooth(a): a = max(0, min(1, a)); return a * a * (3 - 2 * a)
def torn(a, seed, rough=.2, n=9): q = (a / math.tau % 1) * n; i = math.floor(q); u = smooth(q - i); return 1 + rough * (lerp(noise2(i % n, seed, 5), noise2((i + 1) % n, seed, 5), u) - .5) * 2      # a radius that never runs even
def pit(c, x, y, r, level, life=44, sods=6, deep=None):       # a hole in the turf, seen from above: dark floor, inner wall on its north side only, a flat torn rim, what flew out of it lies outside
    seed = random.randrange(99); c.pits.append((x, y, r, c.t + life - 12)); T = {1: ('u', 'w', 'w', 's'), 2: ('u', 'w', 'n', 'y'), 3: ('p', 'n', 'k', 'i')}[level]; D = deep or 2 + r * .16; FL = .5; me = c.me
    cr = [((j + .3 * noise2(j, seed)) * math.tau / 5 + seed, 1.18 + .5 * noise2(j, seed, 2)) for j in range(5)]
    def inside(X, Y, R): return math.hypot(X, Y / FL) < R * torn(math.atan2(Y / FL, X), seed)
    def d(k, sc):
        q = max(0, (k - life * .55) / (life * .45)); R = r * (.62, .95, 1.06, 1)[min(3, k)]; dd = D * (1 - q); px = {}; W = round(R * 1.3) + 1
        for X in range(-W, W + 1):
            for Y in range(-round(W * FL) - 1, round(W * FL) + 2):
                if not inside(X, Y, R):
                    if inside(X, Y - 1, R) or inside(X, Y + 1, R) or inside(X - 1, Y, R) or inside(X + 1, Y, R): px.update({(X, Y): 'g' if Y < 0 or soft(X, Y, seed) > .42 else 'u'} if soft(X + seed, Y, 8) > q * 1.4 - .1 else {})
                    continue
                if soft(X + seed, Y, 8) < q * 1.15 - .08: px[X, Y] = 'g' if soft(X + seed, Y, 8) > q * 1.15 - .28 else 'l'; continue
                e = next((i for i in range(1, round(dd) + 2) if not inside(X, Y - i, R)), 99); px[X, Y] = T[0] if e <= dd * .5 else T[1] if e <= dd else (T[1] if soft(X, Y, seed + 3) > .68 else 'k' if level > 1 or soft(X, Y, seed + 5) < .5 else 'w')
                if k < 6 and e > dd and soft(X, Y, seed + 9) > .62 + k * .05: px[X, Y] = T[3]
        for a, l in cr:                              # the turf splits on from it, wide at the hole, bent, short
            n = r * (l - 1) * min(1, k / 3) * (1 - q)
            for i in range(round(n)):
                b = a + math.sin(i * .7 + a) * .1; rr = R * torn(b, seed) + i
                for v in range(2 if i < n * .5 else 1): px.setdefault((round(math.cos(b) * rr), round(math.sin(b) * rr * FL) + v), 'w' if v or i < n * .3 else 'u')
        sc.flat(Cell(px, True), x, y)
    fx(c, life, d)
    for j in range(sods):
        a = math.radians(j * 137.5 + seed); s = (5, 2, 3, 6, 2, 4, 2, 3)[(j + seed) % 8] * min(1.15, .55 + r / 40); rr = r * (1.28 + .5 * noise2(j, seed, 6)) + s; X, Y = math.cos(a) * rr, math.sin(a) * rr * FL
        if abs(x + X - me.x) < 14 and abs(y + Y - me.y) < 13: X += (me.x - x - X) - 17 * me.f if abs(X) < 1 else 0; X, Y = X * .5, -r * FL - 5
        sod(c, x, y, X, Y, s, 9 + round(rr * .16), life - 6)
def turf_(s, seed, n=0):                              # one sod from above: grass on top, a brown broken face toward us
    px = {}; w = max(1, round(s)); h = max(1, round(s * .5)); t = max(1, round(s * .55))
    for X in range(-w, w + 1):
        e = h * math.sqrt(max(0, 1 - (X / (w + .3)) ** 2)) * torn(X * .8, seed, .3); f = round(t * (.6 + .8 * noise2(X // 2, seed, 4)))
        for Y in range(round(-e), round(e) + 1): px[X, Y] = 'g' if (X * 3 + Y * 5 + seed) % 7 == 0 else 'l'
        for q in range(1, f + 1): px[X, round(e) + q] = 'u' if X < w * .2 and q < f else 'w'
    return ink(px) if s > 2.4 else px
def sod(c, x, y, X, Y, s, up, life):                  # thrown out of the hole, falls, lies there, is gone
    seed = random.randrange(99); n = 9 + round(up * .3); cell = Cell(turf_(s, seed), True); st = Cell({q: v for q, v in cell.px.items() if v != 'k'}, True)
    def d(k, sc):
        t = min(1, (k + 1) / n); q = max(0, (k - life * .6) / (life * .4)); L = up * 4 * t * (1 - t)
        if q > 0: sc.flat(Cell({p: v if soft(p[0] + seed, p[1], 6) > q else 'g' for p, v in st.px.items() if soft(p[0] + seed, p[1], 6) > q * 1.3 - .2}, True), x + X, y + Y); return
        e = .55 + .45 * t; sc.put(cell, x + X * e, y + Y * e, lift=L + s * .5 * (t < 1), shadow=False, z=-1)
        if k == n: c.burst('dirt', x + X, y + Y, 1, round(s * .7), .9, None, 360, lift=.7, shape='chip', rest=6, glow=False)
    fx(c, life, d)
def sheet(rx, ry, w, S, H, gap, L, run, blades, to=None, seed=3, thin=0):
    """a piece of the turf come loose, from above: its near end torn off the land (a dark gap, inner wall north), the grass combed one way, its far end pushed up into a fold that follows the oval.
    gives (flat px, px of the fold's face toward us). to: all of it runs to one point, torn off all round"""
    low, face = {}, {}; ragged = lambda X, Y: 1.02 - .2 * noise2(int((math.atan2(Y / ry, X / rx) + 9) * 2.6), seed) * smooth(soft(X, Y, 8) * 1.6) if to else 1; ED = {1: 'u', 2: 'u', 3: 'p'}[L]; e0 = lambda X, Y, o=0, k=1: math.hypot((X - o) / rx, Y / ry) / k < torn(math.atan2(Y / ry, (X - o) / rx), seed, .07, 13); k1 = 1
    M = round(rx * 1.1) + round(gap) + 2; N = round(ry * 1.15) + 2; hi = {}
    def z(X, Y):
        a, b = (X - gap * w) / rx, Y / ry; p = math.hypot(a, b); return 0 if to else H * smooth((a * w / max(.01, p) - .1) / .55) * smooth((p - .7) / .28)
    for X in range(-M, M + 1):
        rim = None
        for Y in range(-N, N + 1):
            if to is None and H > 2 and not e0(X, Y, gap * w) and e0(X - w * round(H * .55), Y - 1, gap * w) and X * w > 0: low[X, Y] = 'g'      # what stands up throws a shade
            if e0(X, Y) and not e0(X, Y, gap * w, ragged(X, Y)):
                wall = next((i for i in range(1, 5) if not e0(X, Y - i)), 9); low[X, Y] = 'g' if wall == 1 else 'u' if wall < 3 else 'w' if wall < 5 or L == 1 and soft(X, Y, 2) > .4 else 'n' if L == 3 and soft(X, Y, 2) > .66 else 'k'
        for Y in range(-N, N + 1):
            if not e0(X, Y, gap * w, ragged(X, Y)): continue
            h = z(X, Y); up = z(X, Y - 1) if e0(X, Y - 1, gap * w, ragged(X, Y)) else h; tone = 'l'; f = max(0, h / max(1, H))
            if .3 < f < .95 and soft(X * .7, Y * 1.6, 4) > .55: tone = 'g'
            if .1 < f < .22 and H > 3: tone = 'g'
            for q in range(max(1, round(up - h) + 2)): low[X, round(Y - h) - q + 0] = tone
            hi[X] = (Y, h); rim = Y, h
            if not e0(X, Y - 1, gap * w, ragged(X, Y)): low.update({(X, round(Y - h) - 1): 'k' if h > 2.5 else 'g', (X, round(Y - h)): ED if h > 2.5 else tone}) if h > 2.5 or soft(X, 1, 9) > .45 else None
        if rim:
            Y, h = rim; t = round(h) + (1 if S > .8 and (h > 1 or soft(X, 3, 9) > .62) else 0); t -= 2 * (h > 4 and not e0(X + w * 2, Y, gap * w))
            for q in range(t + 1): v = 'g' if q == 0 else ED if q <= t * .5 + (X % 3 == 0) else 'w'; (face if h > 2 else low)[X, round(Y - h) + q] = v
            if h > 2.5: face[X, Y + 2] = 'k'; face[X, round(Y - h)] = 's' if (X * 7) % 5 < 2 else 'l'
    for j, (a, b, m) in enumerate(blades):           # combed along the new down, and the comb runs
        if j > 12 + 9 * S: break
        a = ((a + 1) * .5 + run * (w if to is None else 1) * (.012 + .004 * m)) % 1 * 2 - 1; l = 2 + S * (1.6 + m * .5); tone = 'g'
        if to is None:
            hh = math.sqrt(max(0, 1 - b * b)); X, Y = a * rx * hh * .94 + gap * w, b * ry * .92
            for i in range(round(l)): p = X + w * i, Y + (i / l) ** 2 * (1.4 if b > 0 else -1.4) * .5; e0(*p, gap * w, .96) and low.__setitem__((round(p[0]), round(p[1] - z(*p))), tone)
        else:
            t = m * 1.571 + b * .8 + j; r = (1 - (a + 1) / 2) ** .8 * .95
            for i in range(round(l)): rr = max(.05, r - i / rx); X, Y = math.cos(t + i * .03) * rr * rx, math.sin(t + i * .03) * rr * ry; e0(X, Y, 0, .85) and low.__setitem__((round(X), round(Y)), 'g')
    if thin: low = {q: v for q, v in low.items() if soft(q[0] + 9, q[1], 6) > thin}; face = {q: v for q, v in face.items() if soft(q[0] + 9, q[1], 6) > thin * 1.6}
    return low, face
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
class Mob(Foe):
    """a foe that can lose its weight: gone 0..3 of it, it treads the air; ram: it was shoved and strikes what it meets; grip: something else moves it"""
    HIGH = (0, 8, 19, 29)
    def __init__(s, *a, **k): super().__init__(*a, **k); s.gone = 0; s.ram = None; s.fell = None; s.seed_ = random.uniform(0, 6); s.lv = 0; s.rear = 0; s.c.mobs = getattr(s.c, 'mobs', []) + [s]; s.dark = 1; s.slid = 0; s.knot = (s.x, s.high * 2)
    def nears(s, me, gap=22, speed=.5, dy=0): s.way = lambda: (me.x + (gap if s.x > me.x else -gap), me.y + dy); s.speed = speed; return s
    def lose(s, st, n=1): s.gone = min(3, s.gone + n); steal(s.c, s, st); s.stunned = max(s.stunned, 6)
    def drop(s, then=None, hard=6.0): s.gone = 0; s.fell = then or (lambda f: None); s.ram = None; s.vu = -hard * .4; s.vx *= .2; s.hard = hard
    def hit(s, vx=1.5, *a, **k):
        super().hit(vx, *a, **k)
        if s.big: s.lv += max(-.15, min(.15, vx * .04))
        elif not s.vu: s.lv += max(-.2, min(.2, vx * .06))
    def tick(s):
        if s.grip or s.hidden: s.sq += (1 - s.sq) * .2; s.lean *= .7; s.flash -= 1; s.stunned -= 1; s.steps += 1; return
        t = s.c.t
        if s.fell:                                   # all its weight at once
            s.flash -= 1; s.vu -= 1.1; s.lift += s.vu; s.turn += (0 - s.turn) * .2
            if s.lift <= 0: s.lift = 0; s.vu = 0; f = s.fell; s.fell = None; s.turn = 0; s.sq = .5; s.stunned = 26; f(s)
        elif s.gone and not s.big:
            s.flash -= 1; s.stunned -= 1; s.steps += 1; h = s.HIGH[s.gone] + math.sin(t * .11 + s.seed_) * (1 + s.gone * .7); s.vu = (s.vu + (h - s.lift) * .035) * .84; s.lift = max(0, s.lift + s.vu); s.x += s.vx; s.y += s.vy; s.vx *= .975 if s.ram else .93; s.vy *= .93; s.x = s.x if s.ram else max(14, min(161, s.x))
            to = math.sin(t * .07 + s.seed_) * (3, 6, 13, 24)[s.gone] + s.vx * 7; s.turn += (to - s.turn) * .16
            if s.gone > 1 and t % 9 == 0: s.c.bit(s.x + random.uniform(-6, 6), s.y, 1, 0, 0, .5, -.004, 16, 'ug', shape='dot', glow=False)
        else:
            super().tick()
            if s.big: s.turn += (s.rear - s.turn) * .18; s.x += math.sin(t * .4) * .25 * (abs(s.rear) > 18)
        s.lean += s.lv; s.lv = (s.lv - s.lean * .22) * .74; s.sq += (1 - s.sq) * .22; s.lean = 0 if abs(s.lean) < .02 else s.lean
        if s.ram:
            for o in s.c.foes:
                if o is not s and not o.ram and not o.hidden and not o.grip and abs(o.x - s.x) < 17 and abs(o.y - s.y) < 11 and (o.x - s.x) * s.vx > 0 and abs(o.lift - s.lift) < 22: f = s.ram; s.ram = None; f(s, o); break
        for x, y, r, t1 in s.c.pits:
            if t < t1 and s.lift <= 0 and not s.big and abs(s.y - y) < r * .5 + 3 and abs(s.x - x) < r + 7: s.x += 1.6 * sgn(s.x - x)
        if s.lift <= 0 and not s.fell:               # 17 px of their own each
            for o in s.c.foes:
                d = s.x - o.x; m = 17 + 6 * (s.big or o.big)
                if o is not s and not o.hidden and o.lift < 6 and abs(d) < m and abs(s.y - o.y) < 9: s.x += (1 if d > 0 or (d == 0 and id(s) > id(o)) else -1) * min(1.1, (m - abs(d)) * .3) * (.3 if s.big else 1)
            if not s.big and abs(s.x - s.c.me.x) < 18 and abs(s.y - s.c.me.y) < 8 and s.c.me.lift < 8: s.x += sgn(s.x - s.c.me.x) * 1.2
    def draw(s, sc):
        if s.hidden: return
        c = s.cell(); r = ((11 if s.big else 9) - min(4, s.lift * .12)) * (.62 if s.gone and not s.big else 1); sc.flat(Cell({(x, y): 'g' for x in range(-13, 14) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}), s.x, s.y)
        if s.flash > 0: c = Cell({q: 'W' if v != 'k' else 'k' for q, v in c.px.items()}, True)
        a, b = min(c.px, key=lambda q: q[1] * 1.0 + abs(q[0]) * .8); s.knot = round(s.x) + a, round(s.lift) - b
        sc.put(c, s.x, s.y, lift=s.lift, shadow=False, z=s.z)
    def cell(s):
        w = s.way
        if s.slid: h_, s.held_ = s.held_, False; q = super().cell(); s.held_ = h_; return q
        if s.gone and not s.big or s.grip: s.way = s.way or (lambda: None); st, s.stunned = s.stunned, (s.stunned if s.flash > 0 else 0); s.steps += 1
        else: st = s.stunned
        q = super().cell(); s.way = w; s.stunned = st; return q
    def wreck(s, power=1.7, n=9, way=0):
        n = n * 2 // 3 + 1
        if s.hidden: return
        s.stunned = 0; s.sq = 1; s.lean = 0; n0 = len(s.c.pieces); shatter(s.c, s, n, power, None, 1.9, 2, 3, way); m = s.c.me
        for p in s.c.pieces[n0:]: p.g = .4; p.vx = sgn(p.x - m.x) * max(abs(p.vx), (36 - abs(p.x - m.x)) / 13) if abs(p.x - m.x) < 34 else p.vx; p.z = -3 if abs(p.x - m.x) < 26 else 0
        s.c.burst('ember', s.x, s.y, s.high + s.lift, 7, 2.2, lift=1.3, life=15); s.c.puff(s.x, s.y, s.high + s.lift, 6, 'yybn', 14, vu=.4)
# his own ways to stand with it: one thin hand leads, the head keeps still
WIND = P(lean=-.12, near=(-9, -17), far=(5, -17), feet=((-3, 1), (2, 0)), hang=dict(feelers=dict(turn=-12, wave=1)))
OUT = P(lean=.24, near=(14, -13), far=(3, -7), head=(1, 0), feet=((-7, 0), (-3, -1)), hang=dict(feelers=dict(turn=22, wave=2, far=1.1)))
STOOP = P(sink=4, lean=.2, near=(3, -3), far=(8, -6), feet=((-6, 0), (4, 0)), hang=dict(feelers=dict(turn=-8)))
RAISE = P(lean=-.14, near=(8, -27), far=(5, -25), head=(-1, 0), tilt=-8, feet=((-4, 1), (0, 0)), hang=dict(feelers=dict(turn=-18, wave=1.5)))
CRADLE = P(lean=-.1, near=(7, -20), far=(9, -17), feet=((-3, 0), (3, 0)), hang=dict(feelers=dict(turn=-10)))
PALM = P(lean=.16, near=(15, -15), far=(11, -10), tilt=8, feet=((-6, 0), (-1, -1)), hang=dict(feelers=dict(turn=18, wave=2)))
def tell(me, wind, aim, pose, path, then=None, nw=7, ns=4, keep=3, go=0, how='into', lift=2, on=None, ring=False):
    """a blow: the hand calls, the stone goes the other way, hangs, then falls where he says"""
    st = me.st; st.aim = aim; yield from me.play(Key(wind, nw, how='both', lift=lift)); st.fly(path, ns, how, on=on, ring=ring); st.then = then; yield from me.play(Key(pose, ns, go, 'into', smear=True)); yield from me.play(Key(pose, keep, 1))
def back(me, n=7): me.st.aim = None; yield from me.settle(n)
def struck_by(me, r=6, dy=11, low=30): st = me.st; return [f for f in me.c.foes if not f.hidden and not f.grip and abs(f.x - st.x) <= r + st.r * .6 + f.w * .8 and abs(f.y - st.y) <= dy and abs(f.lift + f.high - st.up) < low]
def foe(c, x, y, big=False, dir='left', gap=24, speed=.5, dy=0): return Mob(c, x, y, big, dir).nears(c.me, gap, speed, dy)
def stage_(level, x=48, y=72, seed=5): c = Stage(seed=seed); me = Alien(c, x, y, 'grey', level); me.L = level; c.pits = []; c.each.append(lambda sc, t: [setattr(b, 'rest', min(b.rest, 7)) for b in c.bits]); st = Stone(c, me); return c, me, st
def arms(level):
    c, me, st = stage_(level, 52)
    def go():
        yield from me.stand(15); yield from me.go(24); yield from me.stand(4); yield from me.go(46, run=True); yield from me.stand(5); me.dir = 'left'; yield from me.stand(5); yield from me.go(-46, run=True); me.dir = 'down'; yield from me.stand(14); yield from me.go(-24, speed=1.7); me.dir = 'right'; yield from me.stand(9)
    return film(c, go())
# a Stolen Weight
RING = [(10, 24), (30, 19), (38, 12), (24, 5), (0, 3), (-26, 6), (-38, 13), (-24, 23), (4, 26), (30, 18)]
def take(me, n=1, push=.7):                          # its touch hurts hardly at all: it takes
    def on(f):
        L = me.L; clang(me.c, f.x, f.y, f.high + f.lift, L, me.f, .62); f.hit(push * sgn(f.x - me.x), stun=8, scrap=False)
        if f.big: f.rear += 12 * -f.f; steal(me.c, f, me.st); f.stunned = 16
        else: f.lose(me.st, n)
    return on
def light1(me, go=6): keys.tap('light'); yield from tell(me, WIND, (-20, 21), OUT, [(-6, 7), (18, 4), (37, 12)], go=go, on=take(me))
def light2(me, go=4): keys.tap('light'); yield from tell(me, STOOP, (-4, 6), RAISE, [(20, 4), (37, 14), (35, 34)], go=go, on=take(me), nw=6)
def light3(me): keys.tap('light'); yield from tell(me, CRADLE, (-14, 26), OUT, RING, ns=9, how='both', on=take(me), ring=True, nw=6)
def gulp(me):                                        # level 3: it hangs still over the ground before him, opens, and every shadow near comes to it
    c, st = me.c, me.st; keys.tap('light'); st.aim = (21, 45); st.gapto = 4.6; yield from me.play(Key(RAISE, 9, how='both', lift=5)); F = [f for f in c.foes if not f.hidden and abs(f.x - me.x) < 88]; clang(c, st.x, me.y, st.up, 3, me.f, .8, -4)
    for f in F:
        f.hit(0, stun=6, scrap=False); f.lose(st, 2) if not f.big else steal(c, f, st)
        if f.big: f.rear = -30 * f.f; f.speed = 0
    yield from me.play(Key(RAISE, 14, lift=5)); st.gapto = 1.8
def shove(me, f, dx, meet, speed=2.1, say=''):       # light held: the palm open, what floats goes before him; let go, it flies on by itself till it meets something
    st, c = me.st, me.c; keys.press('light'); st.aim = (22, 17); F = f if isinstance(f, list) else [f]; yield from me.play(Key(CRADLE, 5, how='both', lift=2)); keys.stick(me.f)
    for f in F: f.ram = meet; f.gone = 1
    for _ in me.go(dx * me.f, speed=speed, hold=dict(near=(15, -15), far=(11, -10))):
        for j, f in enumerate(F):
            if f.ram: f.x += (me.x + me.f * (37 + 18 * j) - f.x) * .22; f.vx = speed * me.f * .6; f.y += (me.y + (0, -7)[j % 2] - f.y) * .1
        c.t % 3 or c.bit(st.x + 6 * me.f, st.y, st.up + random.uniform(-6, 6), 2.4 * me.f, 0, 0, 0, 9, SPARKS[me.L][0], streak=5)
        yield
    for f in F: f.vx = 3.1 * me.f; c.dust(f.x - 8 * me.f, f.y, 5, me.f)
    keys.let('light'); keys.stick(); clang(c, st.x + 8 * me.f, me.y, st.up, me.L, me.f, .4); keys.say(say) if say else None; yield from me.play(Key(PALM, 5))
def smash(level):                                    # two bodies meet in the air
    def on(f, o):
        c = f.c; clang(c, (f.x + o.x) / 2, max(f.y, o.y), o.high + (f.lift + o.lift) / 2, level, sgn(f.vx), 1.15); w = sgn(f.vx); f.wreck(1.6); c.jolt = max(c.jolt, 3)
        def late(g): yield from wait(5); g.hidden or (clang(c, g.x, g.y, g.high + g.lift, level, w, .7), g.wreck(1.6, way=.5 * w))
        for g in c.foes:                             # what flies close behind goes into the same heap
            if g.ram and not g.hidden and abs(g.x - f.x) < 34: g.ram = None; c.go(late(g))
        if o.big: o.hit(5, stun=26); o.sq = .86
        elif level == 1: o.hit(3, up=2.6, spin=9 * w, stun=30)
        else: o.wreck(1.8, way=w * .8)
    return on
def a_light(level):
    c, me, st = stage_(level, 42); A = foe(c, 116, 72, gap=36); B = foe(c, 178, 70, gap=114, speed=.35); D = foe(c, 6, 75, dir='right', gap=26, speed=.6) if level > 1 else None; D3 = foe(c, 146, 60, gap=80, speed=.4) if level == 3 else None
    def go():
        yield from me.stand(6); yield from until_(lambda: A.x - me.x < 46, 24); keys.say('light: its touch takes weight'); yield from light1(me); yield from back(me, 6); yield from me.stand(6 if level == 1 else 2)
        keys.say('again: it treads air, the stone sinks' if level < 3 else 'again: it treads air, the stone fills'); yield from light2(me); yield from back(me, 6); yield from me.stand(8 if level == 1 else 2)
        if level > 1: keys.say('the third goes round him, takes from all'); yield from light3(me); yield from back(me, 6)
        if level > 2: keys.say('the fourth takes from all who are near'); yield from gulp(me); yield from back(me, 6)
        keys.say('light held: push what floats' if level < 3 else 'light held: push all that floats'); A.gone = max(2, A.gone); B.way = (158, 71); B.gone = 0
        if D: D.drop(lambda f: f.c.thud(f.x, f.y, .4), 3); D.way = (-30, 76); D.speed = 1.5
        yield from shove(me, [A, D3] if level == 3 else A, 16 if level < 3 else 9, smash(level), 1.9, 'let go: it glides until it meets another'); yield from wait(26 if level < 3 else 20); yield from back(me, 6)
        for f in c.foes:
            f.ram = None; f.gone and not f.hidden and f.drop(landed(level, .5), 3)
        st.n = 0; st.load = 0; keys.stick(-1); yield from me.go(42 - me.x, run=True); keys.stick(); me.dir = 'right'; yield from me.stand(14)
    return film(c, go())
def until_(test, most=30):
    for _ in range(most):
        if test(): return
        yield
def landed(level, size=1.0, kill=False):
    def on(f):
        c = f.c; dent(c, f.x, f.y, 11 * size + 3, level, 28); c.thud(f.x, f.y, .7 * size)
        if kill: clang(c, f.x, f.y, 7, level, 1, .8 if level < 3 else .5); f.wreck(1.5)
        else: f.hit(0, up=1.4, stun=24, scrap=False)
    return on
def pay(me): st = me.st; k = st.n / st.max; st.n = 0; st.load = 0; return k
def rift(c, x, y, way, ang, n, level, life=34):       # the ground breaks on from the hole: one crack, wide where it starts, bent, uneven, seen from above
    seed = random.randrange(99); P_ = [(0, 0)]; a = math.radians(ang)
    for i in range(n): b = a + (-1) ** i * (.35 + .4 * noise2(i, seed)); l = 6 + 6 * noise2(i, seed, 3); P_.append((P_[-1][0] + math.cos(b) * l * way, P_[-1][1] + math.sin(b) * l * .55))
    way_ = curve(P_); N = len(way_)
    def d(k, sc):
        q = max(0, (k - life * .5) / (life * .5)); px = {}
        for i in range(round(N * min(1, (k + 1) / 7))):
            X, Y = way_[i]; w = (4.2 * (1 - i / N) ** .7 + 1.6 * noise2(i // 3, seed, 6)) * (1 - q)
            if w < .8: continue
            for v in range(round(-w / 2) - 1, round(w / 2) + 1): px[round(X), round(Y) + v] = 'u' if v == round(-w / 2) - 1 else 'w' if v == round(-w / 2) and w > 2.4 else 'k' if k > 5 or i % 5 else {1: 's', 2: 'W', 3: 'e'}[level]
        sc.flat(Cell(px, True), x, y)
    fx(c, life, d); [fx(c, 1, lambda k, sc, j=j: c.burst('dirt', x + way_[j][0], y + way_[j][1], 1, 4, 1.3, None, 360, lift=2, shape='chip', rest=8, glow=False), 1 + 7 * j // N) for j in range(6, N, 9)]
def slam(me):                                        # heavy: all of it at once on the one before him; the more it held the deeper
    c, st, L = me.c, me.st, me.L; keys.tap('heavy'); st.aim = (4, 46 if L < 3 else 50); st.gapto = 1.8 if L == 1 else 5
    yield from me.play(Key(STOOP, 6, how='both', lift=0), Key(RAISE, 8, how='both', lift=4)); yield from me.play(Key(RAISE, 3, lift=4)); k = .5 + .5 * st.load; r = (15, 19, 24)[L - 1] * k; x = me.x + me.f * 42
    def down():
        pay(me); st.sq = .75; c.stop = 2 if L < 3 else 3; c.jolt = 5; pit(c, x, me.y + 1, r, L); clang(c, st.x, me.y, 9, L, me.f, (1, 1, .85)[L - 1], -3); c.burst('dirt', x, me.y, 2, 14, 2.4, None, 360, lift=3, shape='chip', rest=8, glow=False)
        for f in list(c.foes):
            if f.hidden or abs(f.x - x) > r + 8 or abs(f.y - me.y) > 14: continue
            w = sgn(f.x - x); f.gone = 0; f.lift = min(f.lift, 6); f.wreck(1.9, way=w * .6) if abs(f.x - x) < 18 and not f.big else f.hit(2.6 * w, up=3, spin=7 * w, stun=30)
        for a in ((), (6,), (-30, 4, 34))[L - 1]:    # it does not stay in one place: the ground breaks on along the stick
            rift(c, x + me.f * r * .92 * math.cos(math.radians(a)), me.y + 1 + r * .5 * math.sin(math.radians(a)), me.f, a, 5 if L == 2 else 4, L)
        def far(k, sc):
            for f in c.foes:
                if not f.hidden and r < (f.x - x) * me.f < r + 14 + 11 * k and f.hits < 90 and abs(f.y - me.y) < 8 + 8 * (L == 3) and f not in hit_: hit_.append(f); clang(c, f.x, f.y, 6, L, me.f, .6); f.hit(2 * me.f, up=3.4, spin=8 * me.f, stun=30)
        hit_ = []; L > 1 and fx(c, 5, far)
    st.fly([(18, 52), (36, 44), (42, st.r * .7)], 7, 'into'); st.then = down
    if L == 3: c.go(drawin(c, x, me.y, 7))
    yield from me.play(Key(OUT, 7, 0, 'into', lift=0, smear=True)); st.gapto = 1.8; yield from me.play(Key(STOOP, 9, 1))
def drawin(c, x, y, n):                              # before it lands they are already falling toward it
    for _ in range(n):
        for f in c.foes:
            if not f.hidden and abs(f.x - x) < 46 and abs(f.y - y) < 16 and not f.big: f.x += (x - f.x) * .12; f.lean = .3 * sgn(x - f.x)
        yield
def rise(me, tops, say=(), q=11):                          # heavy held: up on his feelers, the stone under him, the higher the longer
    c, st = me.c, me.st; f0 = [(me.x + q * me.f, y) for q, y in ((-19, 0), (-8, 3), (9, 3), (20, 0))]; me.legs_ = [0.0]
    def g(m): return limbs(m, [(lerp(-4, (x - m.x) * m.f, m.legs_[0]), lerp(-9, y + m.lift + m.hover, m.legs_[0])) for x, y in f0], roots=[(-5, -14), (-3, -13), (0, -13), (2, -14)], sag=7, w0=3, wild=.5)
    me.under.append(g); me.g_ = g; keys.press('heavy', len(tops)); UP = P(lean=0, near=(8, -6), far=(9, -10), head=(0, 1), feet=((-3, 2), (1, 3)), hide=('feelers', 'spur')); st.aim = (13, 8); l0 = 0
    for i in range(6): me.legs_[0] = EASE['out']((i + 1) / 6); me.p = me.rest.mix(UP, (i + 1) / 6); me.calm = False; yield
    for x, y in f0: c.thud(x, me.y + y, .35)
    for j, top in enumerate(tops):
        if j == 2: [setattr(f, 'gone', max(f.gone, 2)) for f in c.foes if not f.big]
        keys.say(say[j]) if j < len(say) else None
        for i in range(q): me.lift = lerp(l0, top, EASE['both']((i + 1) / q)); me.tremble = i > q - 3; st.aim = (12, me.lift * .82 + 4); st.gapto = 1.8 + j * 1.6; yield
        l0 = top; me.tremble = 0; keys.stage(j + 1); st.pulse = 4; clang(c, st.x, me.y, st.up, me.L, me.f, .5); yield from wait(5 if j < len(tops) - 1 else 8)
def plunge(me, kill=True):                           # lets go: he and it fall, and all that floats falls that moment. it lands before him, he on the rim
    c, st, L = me.c, me.st, me.L; keys.let('heavy'); up0 = me.lift; r = (16, 21, 27)[L - 1] * (.7 + .3 * st.load); q = r + 6; st.fly([(q * .7, up0 * .8), (q, up0 * .4), (q, st.r * .7)], 5, 'into'); DOWN = P(lean=.1, sink=2, near=(9, -4), far=(10, -8), feet=((-5, -2), (0, -4)), hide=('feelers', 'spur')); F = [f for f in c.foes if not f.hidden and f.gone and not f.big]
    for i in range(5): t = (i + 1) / 5; me.legs_[0] = 1 - t; me.lift = lerp(up0, 0, t ** 2); me.p = DOWN; yield
    for f in F: f.drop(landed(L, .8, kill), 9)
    me.under.remove(me.g_); pay(me); st.sq = .7; st.gapto = 1.8; c.stop = 2 + L // 2; c.jolt = 6; x = me.x + q * me.f
    if L == 3: c.flash = 2
    pit(c, x, me.y + 1, r, L, 34, 7); clang(c, x + 4 * me.f, me.y, 9, L, me.f, (1.1, 1.2, 1)[L - 1], -4); c.burst('dirt', x, me.y, 2, 18, 2.8, None, 360, lift=3.4, shape='chip', rest=8, glow=False)
    for f in c.foes:
        if not f.hidden and f not in F and abs(f.x - x) < r + 12 and abs(f.y - me.y) < 18: f.hit(3 * sgn(f.x - x), up=3.2, spin=8 * sgn(f.x - x), stun=34)
    LOW = dict(sink=6, lean=.12, near=(9, -2), far=(10, -4), feet=((-6, 0), (5, 0))); yield from me.play(Key(P(**LOW, hang=dict(feelers=dict(turn=30, far=1.2))), 2), Key(P(**LOW, hang=dict(feelers=dict(turn=-14))), 9))
def clods(c, places, off):                           # level 3: a few sods of the land itself go up and wait, no two alike
    for j, (X, Y, W, h) in enumerate(places):
        def d(k, sc, X=X, Y=Y, h=h, W=W, cell=Cell(turf_(W, 7 * j + 3), True), q=[0.0, 0.0, 0], s0=j * 2.3):
            if q[2]: return
            if off and off[0]:
                q[1] -= 1.2; q[0] += q[1]
                if q[0] <= 0: q[2] = 1; c.thud(X, Y, .5); [sod(c, X, Y, a, b, e, 6, 22) for a, b, e in ((-W, 1, W * .5), (W * .8, 2, W * .35))]; return
            else: q[0] += (h + math.sin(k * .1 + s0) * 2 - q[0]) * .06
            r = W * (1 - q[0] / 70); sc.flat(Cell({(a, b): 'g' for a in range(-W, W + 1) for b in range(-W, W + 1) if math.hypot(a, b * 2.4) < r * torn(math.atan2(b, a), 5)}), X, Y + 1); sc.put(cell, X, Y, lift=q[0] + W * .5, shadow=False)
        fx(c, 200, d, j)
def a_heavy(level):
    c, me, st = stage_(level, 44); A = foe(c, 98, 72, gap=36); B = foe(c, 176, 75, gap=100 if level > 1 else 84, speed=.8); C = foe(c, -8, 67, dir='right', gap=30, speed=0) if level > 1 else None; D = foe(c, 200, 56, gap=88, speed=.5, dy=-14) if level == 3 else None
    def go():
        yield from me.stand(2); yield from until_(lambda: A.x - me.x < 47, 12); keys.say('each light fills the stone'); yield from light1(me, 0); yield from light2(me, 0)
        keys.say('heavy: all of it on one place'); yield from slam(me); B.nears(me, 33, 3.2); yield from back(me, 4)
        if C: C.speed = .9; C.nears(me, 26, .9)
        yield from until_(lambda: B.x - me.x < 42, 20); keys.say(('fill it once more', 'fill it once more, from both sides', 'fill it once more, from all who are near')[level - 1])
        if level == 2: yield from until_(lambda: me.x - C.x < 38 and B.x - me.x < 44, 4)
        yield from (light1(me, 0) if level == 1 else light3(me) if level == 2 else gulp(me)); yield from back(me, 3); off = [0]
        for f in c.foes: f.gone = max(f.gone, 2) if f.gone else 0
        if level == 3: clods(c, [(me.x - 30, 58, 6, 15), (me.x + 53, 90, 10, 12), (me.x + 104, 68, 7, 24)], off)
        yield from rise(me, ((19,), (15, 28), (13, 25, 37))[level - 1], ('heavy held: up on his feelers', 'higher: the stone gets heavier', 'the land itself floats'), (11, 7, 6)[level - 1]); keys.say('let go: all that floats falls'); yield from wait(1); off[0] = 1; yield from plunge(me); yield from back(me, 7)
        if abs(me.x - 44) > 4: yield from me.go(44 - me.x, run=True); me.dir = 'right'
        yield from me.stand((20, 15, 12)[level - 1])
    return film(c, go())
def swing(big, me, on=None, back_=26, lunge=0):               # the banger's own blow: it leans back slowly, then its hammer comes down
    big.held_ = True; w = big.f
    for i in range(9): big.lean = -.02 * w * i; big.lv = 0; big.x += lunge * w * (.7 if i > 5 else 0); yield
    big.x += lunge * w * 3; big.c.thud(big.x + 15 * w, big.y, .8); big.lv = .22 * w; big.lean = .3 * w; hit_ = abs(me.x - big.x) < back_ and me.solid and me.lift < 9
    if on and hit_: on()
    yield from wait(8); big.held_ = False
def topple(big, way, then=None, n=12):               # it goes over on its back, slow then fast
    big.held_ = True; big.way = None; a = big.turn; big.stunned = 60
    for i in range(n): t = ((i + 1) / n) ** 2.4; big.rear = big.turn = lerp(a, 84 * way, t); big.x += way * (.8 + t); big.lift = max(0, big.lift) * .8; yield
    big.c.thud(big.x + 8 * way, big.y, 1.2); dent(big.c, big.x + 6 * way, big.y + 1, 15, big.c.me.L, 40); then() if then else None
def a_big(level):
    c, me, st = stage_(level, 40); G = foe(c, 116, 72, True, gap=38, speed=.45); A = foe(c, 176, 80, gap=92, speed=.3)
    def go():
        yield from me.stand(6); keys.say('too heavy to lift: three touches'); yield from until_(lambda: G.x - me.x < 46, 12); yield from light1(me); yield from back(me, 5)
        keys.say('it strikes, he is not there'); c.go(swing(G, me)); keys.stick(-1); yield from me.go(-22, run=True, turn=False); keys.stick(); yield from me.stand(1); keys.say('its front comes off the ground')
        yield from me.go(16, run=True); yield from light2(me); yield from back(me, 5); G.speed = 0; yield from light3(me); G.rear = -G.f * 32; yield from back(me, 5); keys.say('it stands on its heels: heavy'); yield from me.stand(3)
        keys.tap('heavy'); st.aim = (-12, 6); yield from me.play(Key(STOOP, 9, how='both')); st.then = None
        def belly(f=None):
            pay(me); clang(c, G.x - 8, G.y, 16, level, 1, 1.5); c.stop = 3; c.jolt = 5; G.flash = 2; c.go(topple(G, 1, lambda: pit(c, G.x + 6, G.y + 1, 17, level, 40)))
        st.fly([(14, 3), (G.x - me.x - 10, 18)], 5, 'into'); st.then = belly; yield from me.play(Key(OUT, 5, 8, 'into', smear=True), Key(OUT, 4)); yield from back(me, 6); yield from wait(2)
        keys.say('and once from above, while it lies'); st.n = 2; st.load = .5; yield from slam(me); [f.wreck(1.8, 14, .5) for f in c.foes if f.big and not f.hidden]; yield from back(me, 8); yield from me.go(40 - me.x, run=True, speed=4); me.dir = 'right'; yield from me.stand(18)
    return film(c, go())
def a_fight(level):
    c, me, st = stage_(level, 56); A = foe(c, 104, 70, gap=34); B = foe(c, 176, 74, gap=88, speed=.9); G = foe(c, -22, 72, True, dir='right', gap=26, speed=.8); D = foe(c, 210, 66, gap=30, speed=0)
    def go():
        yield from me.stand(3); keys.say('light, light: it treads the air'); yield from light1(me, 3); yield from light2(me, 3); yield from back(me, 4)
        keys.say('light held: he shoves it into the next'); B.way = (150, 73); G.speed = 1.1; yield from shove(me, A, 12, smash(level)); yield from back(me, 4)
        yield from until_(lambda: me.x - G.x < 28, 8); keys.say('a blow in the back while he looks ahead'); D.speed = 2; D.way = (153, 66); c.go(swing(G, me, None, 40, 1)); yield from me.stand(9); clang(c, me.x - 7, me.y, 14, 1, 1, .7); c.stop = 2; yield from me.struck(1, 9); G.nears(me, 42, 1.5)
        keys.say('the leap, and all are before him'); keys.stick(1); yield from me.dash(52); keys.stick(); me.dir = 'left'
        keys.say('all who are near lose their weight'); yield from gulp(me); yield from back(me, 3)
        for f in c.foes: f.gone = max(f.gone, 2) if f.gone else 0
        off = [0]; clods(c, [(me.x - 84, 60, 6, 15), (me.x - 62, 92, 10, 11), (me.x + 34, 88, 7, 20)], off); yield from rise(me, (13, 25, 37), ('heavy held: up on his feelers', 'the big one stands on its heels', 'the land itself floats'), 6); keys.say('let go: everything falls'); off[0] = 1; yield from plunge_on(me, G)
        yield from back(me, 5); keys.stick(-1); yield from me.go(56 - me.x, run=True, speed=4); keys.stick(); me.dir = 'right'; yield from me.stand(8)
    return film(c, go())
def plunge_on(me, G):
    w = me.f
    for i, _ in enumerate(plunge(me)):
        if i == 5 and not G.hidden: G.gone = 0; me.c.go(topple(G, w, lambda: G.wreck(2, 14, w * .8), 7))
        yield
# b Scales
class Scales:
    """two foes on one thread over the stone: d is how far a is down and b is up; it swings, each blow adds. row: three hang on it, the outer two against the middle one (b). th not None: the thread goes round"""
    def __init__(s, c, near, far, gap=22, more=(), row=False):
        s.c, s.a, s.b, s.gap, s.d, s.v = c, near, far, gap, 0, 0; s.th = None; s.om = 0; s.more = more; s.row = row; s.on = True; s.press = None; s.t = 0; s.hidden = False; st = c.st; s.f = c.me.f; s.px = far.x if row else (near.x + far.x) / 2; s.pu = 50; s.y0 = c.me.y
        for f in s.ends(): f.grip = s; f.l0 = f.lift; f.y_ = f.y
        c.acts.append(s)
    def ends(s): return (s.a, s.b, *s.more)
    def sides(s): return ((s.a, -1, -1), (s.b, 0, 1), *((f, 1, -1) for f in s.more)) if s.row else ((s.a, -1, -1), (s.b, 1, 1))      # who, where, up or down with d
    def tick(s):
        if not s.on: return
        s.t += 1; t = s.c.t; k = EASE['both'](min(1, s.t / 10))
        for f in s.ends(): f.y += (s.y0 - f.y) * .16 if not f.big else 0
        if s.th is not None:
            s.th += s.om * s.f; F = s.ends(); R = 25
            for j, f in enumerate(F): a = math.radians(s.th + 180 + (180 * j if j < 2 else 90 + 180 * (j - 2))); x, u = s.px + math.cos(a) * R, s.pu - math.sin(a) * R - f.high; f.x += (x - f.x) * .5 if s.om < 9 else x - f.x; f.lift = max(1, f.lift + ((u - f.lift) * .5 if s.om < 9 else u - f.lift)); f.turn = (s.th * .8 if s.om > 9 else math.sin(t * .1) * 12)
            return
        if s.press is None: s.v += -s.d * .022; s.v *= .975; s.d = max(-46, min(46, s.d + s.v)); hi = 13 * k
        else: s.d += ((40 if s.press is s.a else -40) - s.d) * .3; hi = 13
        for f, o, up in s.sides():
            f.x += (s.px + s.f * s.gap * o - f.x) * .12
            if f.big: continue
            was = f.lift; f.lift = lerp(f.l0, max(0, hi + up * s.d + math.sin(t * .1 + f.seed_) * 1.5), k); f.turn += (max(-24, min(24, (f.lift - was) * 6)) + math.sin(t * .09 + f.seed_) * 7 - f.turn) * .2
            if was > 1 and f.lift <= .5 and abs(s.v) > 1.4: landed(s.c.me.L, .55)(f); f.sq = .6; clang(s.c, f.x, f.y, 6, s.c.me.L, 1, .5)
            if s.press is f and t % 3 == 0: s.c.burst('dirt', f.x, f.y, 1, 3, 1.6, None, 360, lift=1.4, shape='chip', rest=6, glow=False)
    def draw(s, sc):
        if not s.on: return
        for f in s.ends(): s.string(sc, f)
        if s.th is not None and s.om >= 9:
            for j, f in enumerate(s.ends()): s.arc(sc, math.radians(s.th + 180 + (180 * j if j < 2 else 90 + 180 * (j - 2))), 25, f)
    def string(s, sc, f): st = s.c.st; cord_(sc, st.level, *f.knot, st.x, st.up, max(f.y, st.y) - 1, -.5, 0, s.c.t)
    def arc(s, sc, a, R, f):
        L = s.c.me.L; px = {}; n = round(s.om * 3.4); T = {1: 'su', 2: 'Wu', 3: 'ek'}[L]
        for i in range(0, n, 2):
            q = a - math.radians(i) * s.f; w = (1 - i / n) * (2 + L)
            for v in range(-round(w), round(w) + 1):
                if soft(i, v, 3) > i / n * .8: px[round(math.cos(q) * (R + v)), round(math.sin(q) * (R + v))] = T[0] if v > w * .3 else T[1]
        sc.put(Cell(ink(px), True), s.px, f.y, lift=s.pu, shadow=False, z=-2)
    def let(s):
        s.on = False
        for f in s.ends(): f.grip = None; f.tied = False
def hook(me, f):                                      # a light that ties: the stone goes round it once and leaves its thread there
    c, st = me.c, me.st; f.tied = True; clang(c, f.x, f.y, f.high + f.lift, me.L, me.f, .6); f.hit(.8 * me.f, stun=10, scrap=False)
def ties(c, *F):                                      # the loose thread from the stone to who is tied but not yet in the scales
    def d(sc, t):
        for f in F:
            if getattr(f, 'tied', 0) and not f.grip and not f.hidden: cord_(sc, c.st.level, *f.knot, c.st.x, c.st.up, max(f.y, c.st.y), -.4, 5, t)
    c.each.append(d)
def tie(me, f, low=False):
    keys.tap('light'); f.speed = min(f.speed, .3); q = (f.x - me.x) * me.f; w = (STOOP, (-4, 6), RAISE, [(q * .6, 5), (q, 12), (q + 4, 26)]) if low else (WIND, (-20, 21), OUT, [(-6, 7), (q * .5, 4), (q, 12)])
    yield from tell(me, *w, go=0, nw=6, on=lambda g: hook(me, g) if g is f else None)
def pair(me, near, far, more=(), row=False, gap=22, n=9):       # the stone goes up between them and is the point they hang on
    c, st = me.c, me.st; px = ((far.x if row else (near.x + far.x) / 2) - me.x) * me.f; px = 0 if abs(px) < 9 else px; st.fly([(px, 50)], 6, 'out', smear=False); s = Scales(c, near, far, gap, more, row); s.px = me.x + px * me.f; st.free = False; yield from me.play(Key(HOLD_, n, how='both')); st.aim = (px, 50); return s
HOLD_ = P(lean=-.06, near=(12, -18), far=(8, -15), feet=((-4, 0), (2, 0)), hang=dict(feelers=dict(turn=-8, wave=1.4)))
def blow(me, s, power, on_=None):                     # light on the scales: the stone drops on one of them, who hangs against it hits the sky
    c, st = me.c, me.st; keys.tap('light'); f_ = on_ or s.a; q = (s.px - me.x) * me.f; o = next(o for f, o, u in s.sides() if f is f_) * s.gap * s.f * me.f; up = next(u for f, o, u in s.sides() if f is f_); yield from me.play(Key(RAISE, 5, how='both')); st.fly([(q + o * .6, 42), (q + o, max(12, f_.lift + 10))], 4, 'into')
    def on():
        s.v = -power * up; s.d = -up * max(abs(s.d) if s.d * up < 0 else 0, 8); c.jolt = 3; st.sq = .8
        for f, _, u in s.sides():                    # in a row the thread pulls the other outer one down as hard
            if u == up: f.hit(0, stun=8, scrap=False); clang(c, f.x, f.y, f.lift + 10, me.L, me.f, .7 if f is f_ else .5); dent(c, f.x, f.y, 9, me.L, 30)
    st.then = on; yield from me.play(Key(STOOP, 4, how='into')); yield from wait(2); st.fly([(q, 50)], 5, 'out', smear=False); yield from me.play(Key(HOLD_, 6, how='both'))
def lean_on(me, s, n=24, on_=None):                   # light held: he keeps one end in the turf; let go, who hangs against it comes down on it
    c, st, L = me.c, me.st, me.L; keys.press('light'); a = on_ or s.a; up = next(u for f, o, u in s.sides() if f is a); B = [f for f, o, u in s.sides() if u != up]; s.press = a; q = (a.x - me.x) * me.f; st.fly([(q, 17)], 5, 'into'); yield from me.play(Key(STOOP, 5, how='into')); s.v = 0
    DIG = P(sink=5, lean=.26, near=(5, -2), far=(9, -4), head=(1, 0), feet=((-7, 0), (4, 0)), hang=dict(feelers=dict(turn=-26, far=1.15)))
    for i in range(n): a.sq = .66 + .05 * (i % 2); a.turn = 0; st.aim = ((a.x - me.x) * me.f, 16); me.p = STOOP.mix(DIG, min(1, i / 8)); me.tremble = i > 5; i % 6 or c.dust(me.x - 7 * me.f, me.y, 4, me.f); yield
    me.tremble = 0; keys.let('light'); s.press = None; s.let(); st.aim = (4, 40); a.stunned = 40
    for b in B: b.x0 = b.x; b.top = max(b.lift, 40)
    for i in range(6):
        for b in B: b.grip = True; t = (i + 1) / 6; b.x = lerp(b.x0, a.x + sgn(b.x0 - a.x) * (3 if len(B) > 1 else 0), t); b.lift = max(b.lift, b.top + 10 * math.sin(t * math.pi)); b.turn = 30 * i
        yield
    def both(f):
        if a.hidden: f.wreck(1.8, way=.6 * sgn(f.x0 - a.x)); return
        pit(c, a.x, a.y + 1, 11 + 3 * L, L, 34); clang(c, a.x, a.y, 9, L, 1, 1.1 if L < 3 else .9); c.jolt = 5; c.stop = 2; a.wreck(1.8); f.wreck(1.8, way=.6 * sgn(f.x0 - a.x))
    for b in B: b.grip = None; b.drop(both, 9)
    yield from me.play(Key(RAISE, 6, how='both')); yield from wait(5)
def tip(me, s):                                       # heavy: up is down. who hung high is under, who was low is thrown, then the thread tears
    c, st, L = me.c, me.st, me.L; keys.tap('heavy'); q = (s.px - me.x) * me.f; st.gapto = 4; yield from me.play(Key(CRADLE, 6, how='both')); a, b = s.a, s.b; s.on = False; st.fly([(q + 8, 44), (q + s.gap - 2, 9)], 5, 'into'); a.fy = a.lift; b.fy = b.lift
    c.go(after(1, me.play(Key(OUT, 5, how='into'))))
    for i in range(5): t = ((i + 1) / 5) ** 2; b.lift = lerp(b.fy, 0, t); a.lift = lerp(a.fy, 54, t ** .6); a.turn = 40 * t; fx(c, 1, lambda k, sc: (s.string(sc, a), s.string(sc, b))); yield
    big = (.7, .95, 1.2)[L - 1]; pit(c, b.x, b.y + 1, 18 * big, L, 42); clang(c, b.x, b.y, 8, L, me.f, big, -3); c.jolt = 5; c.stop = 2; b.grip = None; b.lift = 0; b.wreck(1.9, way=.6 * me.f)
    for x in (-3, 3): c.burst(SPARKS[L][0], st.x + x, st.y, 30, 5, 1.8, None, 360, lift=1, life=16, streak=5)
    st.gapto = 1.8; st.aim = (6, 30); yield from wait(5); a.grip = None; a.gone = 0; a.drop(landed(L, 1, True), 9); yield from me.play(Key(CRADLE, 8, how='both')); yield from wait(2)
def wheel(me, s, says=(), pace=13):                            # heavy held: the beam goes round the stone, faster, then breaks along the stick
    c, st, L = me.c, me.st, me.L; keys.press('heavy', L); s.th = 0; s.pu = 38; q = (s.px - me.x) * me.f; st.aim = (q, 38); st.gapto = 3; yield from me.play(Key(CRADLE, 6, how='both'))
    for j in range(L):
        keys.say(says[j]) if j < len(says) else None
        for i in range(pace if j else pace + 3): s.om += ((8, 15, 22)[j] - s.om) * .2; me.p = CRADLE.mix(HOLD_, .5 + .5 * math.sin(math.radians(s.th))); me.calm = False; st.aim = (q, 38); c.dust(s.px + random.uniform(-22, 22), me.y, 5, random.choice((-1, 1))) if s.om > 7 and i % 5 == 0 else None; yield
        keys.stage(j + 1); st.pulse = 4; clang(c, st.x, me.y, st.up, L, me.f, .55)
    yield from wait(5); keys.let('heavy')
    for _ in range(30):                              # it breaks when the first one is on its way ahead
        if math.cos(math.radians(s.th * me.f)) < -.6 and s.om: break
        yield
    F = s.ends(); s.let(); c.stop = 2; c.jolt = 6; clang(c, st.x, me.y, st.up, L, me.f, 1.5); c.flash = 2 if L == 3 else 0
    for j, f in enumerate(F): f.gone = 0; f.vx = (5.2, -.6, 3.4, 2)[j] * me.f; f.vu = (-1, 0, 2.6, -2)[j]; f.grip = None; f.x = max(f.x, me.x + 24) if me.f > 0 else min(f.x, me.x - 24); f.drop(landed(L, 1.1, True), (3, 8, 2, 9)[j]); f.vx = (6, .6, 4.4, 2.4)[j] * me.f; f.vu = (3, -4, 5.5, -1)[j]
    keys.press('heavy'); keys.let('heavy'); st.gapto = 1.8; yield from me.play(Key(OUT, 3, how='into'), Key(OUT, 9, 1)); yield from wait(2)
def b_light(level):
    H_ = (36, 88, 44)[level - 1]; c, me, st = stage_(level, H_); far = 84 if level == 2 else 0
    if level == 2: A = foe(c, 150, 72, gap=29, speed=.9); B = foe(c, 22, 74, dir='right', gap=29, speed=.8)
    else: A = foe(c, me.x + 62, 71, gap=36, speed=.7); B = foe(c, me.x + 104, 74, gap=(80, 58)[level == 3], speed=(.9, 1.6)[level == 3]); C = foe(c, 190, 70, gap=80, speed=1.6) if level == 3 else None
    ties(c, *c.foes)
    def go():
        yield from me.stand(12 if level < 3 else 16)
        if level == 2:                               # the scales over his own head: one before him, one at his back
            keys.stick(1); keys.say('light ties one, stick back, the next'); yield from tie(me, A); yield from me.play(Key(CRADLE, 4, how='both')); me.dir = 'left'; keys.stick(-1); yield from tie(me, B); s = yield from pair(me, A, B, gap=31); s.px = me.x; keys.stick(); me.dir = 'right'; keys.stick(1); keys.say('he is the post they hang on'); yield from wait(3)
            keys.say('strike this one: that one flies'); yield from blow(me, s, 5); yield from wait(13); me.dir = 'left'; keys.stick(-1); keys.say('turn, strike that one: this one flies'); yield from blow(me, s, 6.2, B); yield from wait(12); me.dir = 'right'; keys.stick(1)
            keys.say('light held: keep one down, one up'); yield from lean_on(me, s, 22); keys.say('let go: it falls over him onto it'); keys.stick(); yield from back(me, 8); yield from me.stand(22); return
        if level == 3:                               # one light ties a row, and the whole row goes up and down against its middle
            keys.say('one light ties the whole row'); keys.tap('light'); st.wide = .45; yield from tell(me, WIND, (-20, 21), OUT, [(-6, 7), (40, 4), (82, 12)], nw=6, ns=5, on=lambda f: hook(me, f)); st.wide = 1; [setattr(f, 'tied', True) for f in (A, B, C)]; s = yield from pair(me, A, B, (C,), True); keys.say('strike the middle: both ends fly'); yield from wait(3); yield from blow(me, s, 5.4, B); yield from wait(13)
            keys.say('strike an end: both ends go down'); yield from blow(me, s, 6.4, A); yield from wait(12); keys.say('each blow makes the swing bigger'); yield from blow(me, s, 7, B); yield from wait(9); keys.say('light held: keep the middle down'); yield from lean_on(me, s, 17, B); keys.say('let go: both come down on it'); yield from back(me, 8); yield from me.stand(23); return
        keys.say('light ties one, light ties the next'); yield from tie(me, A); yield from me.play(Key(CRADLE, 5, how='both')); yield from tie(me, B, True); s = yield from pair(me, A, B); keys.say('they hang on one thread, in balance'); yield from wait(12)
        keys.say('strike one down: the other flies'); yield from blow(me, s, 4.4); yield from wait(22); keys.say('light held: keep one down, one up'); yield from lean_on(me, s, 26); keys.say('let go: it comes down on it'); yield from back(me, 8); yield from me.stand(22)
    return film(c, go())
def b_heavy(level):
    c, me, st = stage_(level, 34 + 9 * (level > 2)); A = foe(c, me.x + 40, 72, gap=40, speed=.2); B = foe(c, me.x + 77, 72, gap=78, speed=.2); A.tied = False; ties(c, A, B)
    def go():
        yield from me.stand(5); keys.say('two on one thread'); yield from tie(me, A); yield from tie(me, B, True); s = yield from pair(me, A, B); s.v = 1.9; yield from wait(7); keys.say('heavy: up is down'); yield from tip(me, s); yield from back(me, 3)
        A2, B2 = foe(c, 184, 72, gap=40, speed=3), foe(c, 206, 74, gap=80, speed=3.4); more = [foe(c, 196, 55, gap=50, speed=3.2, dy=-17), foe(c, 212, 88, gap=64, speed=3.6, dy=16)] if level == 3 else []; ties(c, A2, B2, *more); yield from until_(lambda: A2.x - me.x < 43 and B2.x - me.x < 84, 22); keys.say('tie two more' if level < 3 else 'at the third level one light ties two')
        if more: keys.tap('light'); st.wide = .45; yield from tell(me, WIND, (-20, 21), OUT, [(-6, 7), (36, 4), (78, 12)], nw=6, ns=5, on=lambda f: hook(me, f)); st.wide = 1; [setattr(f, 'tied', True) for f in (A2, B2, *more)]
        else: yield from tie(me, A2); yield from tie(me, B2, True)
        s = yield from pair(me, A2, B2, more); yield from wheel(me, s, ('heavy held: the thread goes round', 'faster, the longer he holds', 'then it breaks'), (13, 8, 9)[level - 1]); yield from back(me, 7); yield from me.stand(18)
    return film(c, go())
def b_big(level):
    c, me, st = stage_(level, 34); G = foe(c, 92, 72, True, gap=52, speed=.3); A = foe(c, 132, 72, gap=94, speed=.3); ties(c, G, A)
    def go():
        yield from me.stand(8); keys.say('one end on the big one, one on the small'); yield from tie(me, G); G.speed = 0; yield from me.play(Key(CRADLE, 4, how='both')); yield from tie(me, A, True); A.speed = 0; A.hp = 1; s = yield from pair(me, G, A); keys.say('it is too heavy: only the small one rises'); yield from wait(8)
        q = (s.px - me.x) * me.f
        for j in range(2):                           # each blow on the big one throws the small one up; its fall ends on the big one's back
            keys.tap('light'); yield from me.play(Key(RAISE, 5, how='both')); st.fly([(q - 14, 44), (G.x - me.x - 6, 26)], 4, 'into')
            def on(): clang(c, G.x, G.y, 24, level, 1, 1); G.hit(1.5, stun=16, scrap=False); G.sq = .84; c.jolt = 4; dent(c, G.x, G.y + 1, 14, level, 34); s.v = 6.4; s.d = 6
            st.then = on; keys.say('strike it: the small one hits the sky' if not j else 'and again, harder'); yield from me.play(Key(STOOP, 4, how='into')); yield from wait(2); st.fly([(q, 50)], 5, 'out', smear=False); yield from me.play(Key(HOLD_, 6, how='both')); yield from wait(4)
            x0 = A.x; A.grip = True; s.b = A; m = s.on; s.on = False
            for i in range(9): t = (i + 1) / 9; A.x = lerp(x0, G.x + 4, t); A.lift = lerp(A.lift, 26, t ** 2); A.turn = 200 * t; fx(c, 1, lambda k, sc: (s.string(sc, G), s.string(sc, A))); yield
            clang(c, G.x + 4, G.y, 30, level, 1, 1.1); G.hit(-1.5, stun=20); G.rear = 16; G.sq = .8; A.flash = 2; c.stop = 2; c.jolt = 4
            if j: break
            for i in range(9): t = (i + 1) / 9; A.x = lerp(G.x + 4, x0, t); A.lift = lerp(26, 10, t) + 14 * math.sin(math.pi * t); A.turn = 200 + 160 * t; fx(c, 1, lambda k, sc: (s.string(sc, G), s.string(sc, A))); yield
            A.turn = 0; G.rear = 0; s.d, s.v = -3, 0; s.on = True; yield from wait(6)
        keys.say('heavy: up is down, for both at once'); keys.tap('heavy'); G.grip = None; G.rear = 22; st.gapto = 5; x1 = A.x; st.aim = (q, 54); me.calm = False
        for i in range(10): t = (i + 1) / 10; A.lift = lerp(26, 58, EASE['out'](t)); A.x = lerp(x1, G.x + 2, t); A.turn += 9; me.p = HOLD_.mix(RAISE, t); fx(c, 1, lambda k, sc: s.string(sc, A)); yield
        A.grip = None; st.fly([(q - 6, 40), (G.x - me.x + 3, 14)], 6, 'into'); A.drop(lambda f: None, 8)
        def end(): c.stop = 3; pit(c, G.x, G.y + 1, 21, level, 36); clang(c, G.x, G.y, 12, level, 1, 1.6); G.wreck(2, 14, .3); A.wreck(1.8, way=.6); c.jolt = 6
        st.then = end; yield from me.play(Key(OUT, 6, how='into')); st.gapto = 1.8; yield from me.play(Key(STOOP, 8)); yield from back(me, 9); yield from me.stand(20)
    return film(c, go())
def b_fight(level):
    c, me, st = stage_(level, 43); A = foe(c, 90, 72, gap=40, speed=.5); B = foe(c, 126, 74, gap=76, speed=.5); ties(c, A, B); L = foe(c, -10, 66, dir='right', gap=24, speed=.22)
    def go():
        yield from me.stand(2); keys.say('two lights, two foes, one thread'); yield from tie(me, A); yield from tie(me, B, True); s = yield from pair(me, A, B); keys.say('each blow makes the swing bigger'); yield from blow(me, s, 6.2); yield from wait(2)
        keys.say('heavy: up is down'); yield from tip(me, s); keys.say('one blow taken'); L.speed = 1.6; yield from until_(lambda: me.x - L.x < 22, 3); L.nears(me, 5, 0); L.vx = 3; L.lift = .1; L.vu = 2; yield from wait(3); clang(c, me.x - 7, me.y, 12, 1, 1, .6); L.vx = -1; L.stunned = 9; yield from me.struck(1, 8); me.dir = 'left'
        keys.stick(1); keys.say('away, and round'); yield from me.dash(52); keys.stick(); me.dir = 'left'; X = [foe(c, x, 72 + d, dir='right', gap=g, speed=v, dy=d) for x, g, v, d in ((-12, 78, 1.9, 0), (-24, 58, 2.1, 12))]; ties(c, L, *X); L.nears(me, 42, 1.4); yield from until_(lambda: me.x - L.x < 46, 5)
        keys.say('one light ties a row of them'); keys.tap('light'); st.wide = .45; F = [L, *X]; yield from tell(me, WIND, (-20, 21), OUT, [(-6, 7), (38, 4), (80, 12)], nw=6, ns=5, on=lambda f: hook(me, f)); st.wide = 1; [setattr(f, 'tied', True) for f in F]
        s = yield from pair(me, L, X[0], X[1:], n=7); s.px = me.x - 48; yield from wheel(me, s, ('heavy held: the thread goes round', 'faster', 'and then it breaks'), 4); keys.say(''); yield from back(me, 4); keys.stick(-1); yield from me.go(43 - me.x, run=True, speed=4.4); keys.stick(); me.dir = 'right'; yield from me.stand(8)
    return film(c, go())
# c That Way Down
class Patch:
    """a piece of the land with a down of its own along way (-1, 1): slope 0..3 how far it has tipped, 4 and more it goes for good; at pt: all of it falls toward one point. things: stones and flowers that slide with it"""
    def __init__(s, c, x, y, rx, way, level, ry=15, things=()): s.c, s.x, s.y, s.rx, s.ry, s.way, s.L = c, x, y, rx, ry, way, level; s.s = 0.0; s.slope = 1; s.t = 0; s.run = 0; s.pt = None; s.gone = 0; r = random.Random(3); s.st = [(r.uniform(-1, 1), r.uniform(-1, 1), r.randrange(4)) for _ in range(70)]; s.fur = []; s.things = [list(q) + [0] for q in things]; c.each.insert(0, s.step)
    def gap(s): return 0 if s.pt else min(15, s.s * 3.1)
    def holds(s, f): return not f.hidden and ((f.x - s.x - s.gap() * s.way) / s.rx) ** 2 + ((f.y - s.y) / (s.ry + 3)) ** 2 < 1.1
    def end(s, y): return s.x + s.way * (s.rx * .7 * math.sqrt(max(.1, 1 - ((y - s.y) / (s.ry + 4)) ** 2)) + s.gap())
    def step(s, sc, t):
        if s.gone > 16: return
        s.t += 1; s.gone += 1 if s.gone else 0; s.s += ((0 if s.pt else s.slope) - s.s) * .2; s.run += (s.s if not s.pt else 3) * .55; S, w, L = s.s if not s.pt else 2, s.way, s.L
        low, face = sheet(s.rx, s.ry, w, S, S * 2.9 if not s.pt else 0, s.gap(), L, s.run, s.st, s.pt, thin=max(s.gone / 16, 1 - s.t / 6))
        sc.flat(Cell(low, True), s.x, s.y); s.fur = [q for q in s.fur if t - q[2] < 26]
        if face: sc.put(Cell({(a, b - 9): v for (a, b), v in face.items()}, True), s.x, s.y + 9, shadow=False)
        sc.flat(Cell({(round(x) + o - round(s.x), round(y) + d - round(s.y)): v for x, y, t0 in s.fur for o, d, v in ((-4, 0, 'u'), (-4, 1, 'w'), (4, 2, 'u'), (3, 3, 'w')) if soft(x + o * 3, d, 3) > .3 + (t - t0) / 40}, True), s.x, s.y)
        if s.gone: return
        for q in s.things:                           # stones and flowers go the same way, some sooner, and heap up at the fold
            x, y, kind, v = q
            if (s.end(y) - x) * w > 0: q[3] = min(3.4, v + .035 * S * (.7 + .3 * (kind % 2))); q[0] += q[3] * w * .6
            sc.put(Cell((dict if kind % 2 else ink)({(a, b): e for a, b, e in THING[kind]}), True), q[0], y, lift=abs(math.sin(x * .3)) * 2 * min(1, v), shadow=False)
        for f in s.c.foes:
            if not s.holds(f) or f.grip or f.fell or s.pt: f.slid = 0; f.held_ = f.held_ and f.big; continue
            if f.stunned > 14: continue
            to = min([(s.end(f.y) - f.x) * w - f.w * .5] + [(o.x - f.x) * w - 17 for o in s.c.foes if o is not f and not o.hidden and (o.x - f.x) * w > 0 and abs(o.y - f.y) < 9]); f.held_ = True; f.dir = 'left' if w > 0 else 'right'; f.steps += 1
            if to > 0:
                f.slid = min((1.9, .8)[f.big] * (.45 + S * .4), (f.slid or .15) * 1.09 + .035 * S); f.x += w * min(to, f.slid)
                if t % 2 == 0: s.fur.append((f.x, f.y, t))
                if t % 5 == 0: s.c.bit(f.x - w * 8, f.y + 1, 1, -w * .5, 0, 1.1, .14, 12, 'uw', shape='chip', rest=4, glow=False)
                lean = 8 + 8 * S
            else:
                if f.slid > .7: s.c.dust(f.x + 8 * w, f.y, 5, -w); f.sq = .82
                f.slid = .01; lean = 5 + 3 * S
            if f.big: f.rear = w * S * 7
            else: f.turn += (w * lean + math.sin(t * .6) * 4 - f.turn) * .3
THING = [[(-2, -2, 'W'), (-1, -3, 'W'), (0, -3, 'u'), (1, -2, 'u'), (-1, -2, 'u'), (0, -2, 'u'), (-3, -1, 'u'), (-2, -1, 'u'), (-1, -1, 'u'), (0, -1, 'w'), (1, -1, 'w'), (2, -1, 'w'), (-2, 0, 'w'), (-1, 0, 'w'), (0, 0, 'w'), (1, 0, 'w')], [(0, -7, 's'), (-1, -6, 's'), (1, -6, 's'), (0, -6, 'u'), (0, -5, 's'), (0, -4, 'g'), (0, -3, 'g'), (1, -3, 'l'), (0, -2, 'g'), (-1, -2, 'l'), (0, -1, 'g'), (0, 0, 'g'), (-1, 0, 'g'), (1, 0, 'g')],
    [(-1, -2, 'u'), (0, -2, 'u'), (-1, -1, 'u'), (0, -1, 'w'), (1, -1, 'w'), (0, 0, 'w'), (-1, 0, 'w')], [(-2, -4, 'l'), (-2, -3, 'g'), (0, -5, 'l'), (0, -4, 'g'), (0, -3, 'g'), (2, -3, 'l'), (2, -2, 'g'), (-1, -2, 'g'), (0, -2, 'g'), (1, -1, 'g'), (0, -1, 'g'), (-1, -1, 'g'), (-1, 0, 'g'), (0, 0, 'g'), (1, 0, 'g')]]
def plant(me, p, n=1, x=54, make=None):              # light: the stone goes into the turf and says which way is down
    c, st, L = me.c, me.st, me.L; keys.tap('light'); q = 27 if p[0] is None or p[0].gone else (p[0].x - me.x) * me.f - 34 + 12 * n; q = max(20, min(46, q)); W_ = (WIND, (-18, 24), STOOP2, [(-4, 36), (q * .6, 34), (q, 7)]) if n % 2 else (CRADLE, (-12, 8), OUT, [(6, 5), (q + 8, 8)])
    def then():
        dent(c, st.x, me.y + 1, 9 + 2 * L, L, 30); clang(c, st.x, me.y, 7, L, me.f, .7); c.jolt = 3; c.thud(st.x, me.y, .5)
        if p[0] is None or p[0].gone: p[0] = make() if make else Patch(c, me.x + me.f * x, me.y, (40, 43, 44)[L - 1], me.f, L)
        else: p[0].slope = n
        for f in c.foes:
            if p[0].holds(f) and not f.big and f.lift < 2: f.lift += 1; f.vu = 1.4
    yield from tell(me, *W_, nw=6, ns=4, keep=4, then=then, on=lambda f: (f.hit(1.2 * me.f, stun=8, scrap=False), clang(c, f.x, f.y, f.high, L, me.f, .5)))
STOOP2 = P(sink=2, lean=.26, near=(12, -8), far=(6, -5), feet=((-7, 0), (2, 0)), hang=dict(feelers=dict(turn=20, wave=2, far=1.1)))
FALLING = P(lean=.62, near=(17, -9), far=(13, -6), head=(1, 1), feet=((-13, -1), (-9, 0)), hang=dict(feelers=dict(turn=30, wave=3, far=1.25)))
def breaks(c, f, L, w):                               # thrown over the fold: where it comes down it breaks
    yield from wait(2)
    while f.lift > 0 and not f.hidden: yield
    f.hidden or (clang(c, f.x, f.y, 6, L, w, .6), f.wreck(1.5, way=.8 * w))
def downhill(me, p, dx):                              # light held: he falls along it himself, over the flat land, the stone before him
    c, st, L = me.c, me.st, me.L; keys.press('light'); st.aim = (24, 13); yield from me.play(Key(P(lean=.2, near=(12, -12), hang=dict(feelers=dict(turn=10))), 5, how='both', lift=3)); keys.stick(me.f); hitby = set(); v = .6; x1 = me.x + dx * me.f; me.calm = False; i = 0
    while abs(x1 - me.x) > 4 and i < 50:
        i += 1; v = min(4.4, v * 1.16 + .12) if abs(x1 - me.x) > 18 else max(1.4, v * .84); me.x += v * me.f; me.p = me.p.mix(FALLING, .3); me.p.phase = i * .6; st.aim = (30, 11 + math.sin(i * .7)); st.smear = v > 2
        if i % 3 == 0: c.dust(me.x - 9 * me.f, me.y, 5, me.f); c.burst('turf', st.x, me.y, 1, 3, 1.4, 180 if me.f > 0 else 0, 70, lift=1.2, shape='leaf', rest=10, glow=False)
        for f in struck_by(me, 6, 17):
            if f not in hitby: hitby.add(f); f.slid = 0; f.held_ = False; clang(c, f.x, f.y, f.high, L, me.f, .75); f.hit((3 + len(hitby) * .4) * me.f, up=2.6 + .4 * len(hitby), spin=15 * me.f, stun=36) if not f.big else f.hit(4 * me.f, stun=20); f.big or c.go(breaks(c, f, L, me.f))
        yield
    keys.let('light'); keys.stick(); c.dust(me.x + 8 * me.f, me.y, 8, -me.f); st.aim = (26, 14); yield from me.play(Key(P(lean=-.2, sink=3, near=(13, -12), feet=((3, 0), (9, 0)), hang=dict(feelers=dict(turn=-20))), 7))
def tilt(me, p):                                      # heavy: it tips for good; all on it falls sideways, into the lip where the land is right again
    c, st, L = me.c, me.st, me.L; keys.tap('heavy'); w = me.f; k = p[0].slope; st.gapto = 4; st.aim = (-20, 34); yield from me.play(Key(P(lean=-.26, near=(-11, -21), far=(3, -20), tilt=-10, feet=((-5, 1), (1, 0)), hang=dict(feelers=dict(turn=-20))), 9, how='both', lift=3)); st.fly([(10, 44), (44, 24), (50, 14)], 5, 'into'); yield from me.play(Key(OUT, 5, 5, 'into', lift=0, smear=True)); pt = p[0]; pt.slope = 4.6; pt.s = max(pt.s, 3.4); c.jolt = 5; dent(c, st.x, me.y + 1, 11, L, 26); clang(c, st.x, me.y, 9, L, w, .7)
    F = [f for f in c.foes if pt.holds(f)]
    for i, f in enumerate(F): f.grip = pt; f.stunned = 40; f.slid = 0; f.held_ = False
    V = {f: 1.0 + .8 * k for f in F}; done = 0
    for i in range(24):
        for f in list(V):
            V[f] = min(8, V[f] * 1.22 + .3); f.x += V[f] * w * (.7 if f.big else 1); f.turn += (17 if not f.big else 0) * w * min(1, V[f] / 3); f.lift = 3 + abs(math.sin(i * .7)) * 5 if not f.big else 0; f.y += (pt.y - f.y) * .1; f.big and setattr(f, 'turn', min(84, abs(f.turn) + 9) * w)
            if i % 2 == 0: c.dust(f.x - 6 * w, f.y, 5, w)
            end = pt.end(f.y)
            if (end - f.x) * w < 5: [sod(c, end + 4 * w, f.y, w * a, b, e, 13, 24) for a, b, e in ((9, -8, 4), (15, 6, 2.6), (3, 12, 3.2))]; del V[f]; f.grip = None; f.turn = 0; f.lift = 2; clang(c, f.x, f.y, 9, L, -w, (1, 1, .85)[L - 1]); f.wreck(1.7, way=-w * .5); c.jolt = 5; c.stop = 2 if not done else 0; done += 1
        yield
        if not V: break
    st.gapto = 1.8; pt.gone = 1; yield from wait(4)
def point(me, p, says=(), N=15):                            # heavy held: every down leads to the stone; they fall into each other
    c, st, L = me.c, me.st, me.L; pt = p[0]; w = me.f; keys.press('heavy', L); q = (pt.x - me.x) * w + 4; st.fly([(q * .6, 34), (q, 16)], 7, 'both', smear=False); yield from me.play(Key(CRADLE, 7, how='both', lift=2)); pt.pt = (st.x, me.y); F = [f for f in c.foes if abs(f.x - st.x) < 66 and not f.hidden]; F = [f for f in F if not f.big]; dirt = []
    for f in F: f.grip = pt; f.slid = 0; f.held_ = False; f.a0 = math.atan2(-(f.lift + f.high - st.up), f.x - st.x); f.d0 = abs(f.x - st.x)
    for j in range(L):
        keys.say(says[j]) if j < len(says) else None
        for i in range(N):
            up = lerp((9, 13, 24)[j - 1] if j else 12, (13, 24, 42)[j], EASE['both']((i + 1) / N)); st.aim = (q, up); st.gapto = 3 + j; me.p = CRADLE.mix(RAISE, min(1, j * .5 + i / 40)); me.calm = False; me.lift = 2 + j * 1.5
            for n, f in enumerate(F): f.a0 += (.035 + .05 * j) * w; r = max(13 + 3 * (n % 2), f.d0 * (1 - .075) ** (j * N + i)); b = f.a0 + n * .4 if j == 0 else f.a0 + n * .4; x, u = st.x + math.cos(b) * r, st.up - f.high - math.sin(b) * min(r, 15 + 3 * j); f.x += (x - f.x) * .22; f.lift += (max(0, u) - f.lift) * .2; f.y += (me.y + (2 if math.sin(b) > 0 else -2) - f.y) * .2; f.turn = math.degrees(b) * .5 + j * 12
            if (j * N + i) % 3 == 0 and L > 1: draw_up(c, st, st.x + random.choice((-1, 1)) * random.uniform(16, 44), me.y + random.uniform(-6, 7), 'clod' if j else 'blade', 20)
            if j and i % 3 == 0: dirt.append((random.uniform(0, 6.28), random.uniform(17, 24), random.randrange(99)))
            fx(c, 1, lambda k, sc: planet(sc, st, me.y, dirt, c.t))
            yield
        keys.stage(j + 1); st.pulse = 4; clang(c, st.x, me.y, st.up, L, w, .6)
    for i in range(8): fx(c, 1, lambda k, sc: planet(sc, st, me.y, dirt, c.t)); me.tremble = 1; yield
    me.tremble = 0; keys.let('heavy'); keys.press('heavy'); keys.let('heavy'); st.gapto = 0
    st.fly([(q, st.up + 4), (q, st.r * .6)], 5, 'into'); u0 = st.up
    for i in range(5): [setattr(f, 'lift', max(0, f.lift * (.86 - .1 * i))) or setattr(f, 'x', f.x + (st.x - f.x) * .1) for f in F]; me.p = me.p.mix(STOOP, .5); me.lift *= .6; yield
    me.lift = 0; big = (.8, 1.1, 1.45)[L - 1]; c.stop = 2 + L // 2; c.jolt = 6; c.flash = 3 if L == 3 else 0; pit(c, st.x, me.y + 1, (16, 20, 25)[L - 1], L, 32, 7); clang(c, st.x, me.y, 10, L, w, (1.1, 1.2, 1.1)[L - 1]); pt.gone = 1
    for n, f in enumerate(F): f.grip = None; f.wreck(2.1, way=(-1.2, 1.2, .5, 1.8)[n % 4])
    for a, r, sd in dirt: c.burst('turf', st.x, me.y, 8, 2, 2.6, math.degrees(a), 40, lift=2, shape='leaf', rest=14, glow=False)
    st.gapto = 1.8; yield from me.play(Key(STOOP, 9))
def planet(sc, st, y, dirt, t):                       # what it tore out of the land packs round it: a small dark world, grass outside
    for a, r, sd in dirt: b = a + t * .07; px = {(i, j): 'g' if i * math.cos(b) + j * math.sin(b) > .8 else 'u' if (i + j + sd) % 3 else 'w' for i in range(-4, 5) for j in range(-4, 5) if abs(i) + abs(j) < 5 + (i * 7 + j * 3 + sd) % 2}; sc.put(Cell(ink(px), True), st.x + math.cos(b) * r, y, lift=st.up - math.sin(b) * r * .85, shadow=False, z=1.4 if math.sin(b * 2) > 0 else -1)
def c_light(level):
    H_ = (36, 88, 42)[level - 1]; c, me, st = stage_(level, H_); p, q = [None], [None]
    if level == 1: foe(c, 96, 72, gap=38, speed=.4); foe(c, 150, 77, gap=72, speed=.8)
    if level == 2: foe(c, 136, 70, gap=28, speed=.5); foe(c, 172, 77, gap=52, speed=.5); foe(c, 40, 73, dir='right', gap=30, speed=.4)
    if level == 3: foe(c, 104, 72, gap=36, speed=.4); foe(c, 140, 56, gap=46, speed=.6, dy=-16); foe(c, 164, 88, gap=58, speed=.6, dy=15)
    big = lambda: Patch(c, 104, 71, 54, 1, 3, 26, ((66, 60, 0), (76, 88, 1), (92, 52, 3), (98, 82, 2), (72, 74, 3), (118, 94, 0), (112, 63, 1), (84, 95, 2)))
    def go():
        yield from me.stand(12)
        if level == 2:                               # two pieces of land, two downs, he on the ridge between them
            side = lambda: Patch(c, me.x + me.f * 45, me.y, 33, me.f, 2, 15)
            keys.stick(1); keys.say('light: the land gets a new down'); yield from plant(me, p, 1, make=side); yield from me.play(Key(CRADLE, 5, how='both')); me.dir = 'left'; keys.stick(-1); keys.say('stick back, light: a second down'); yield from plant(me, q, 1, make=side); yield from me.play(Key(CRADLE, 5, how='both')); yield from plant(me, q, 3); yield from me.play(Key(CRADLE, 5, how='both')); me.dir = 'right'; keys.stick(1); keys.say('each blow tips it further'); yield from plant(me, p, 3); yield from me.play(Key(CRADLE, 5, how='both')); keys.stick(); yield from wait(4)
            keys.say('light held: he falls that way himself'); yield from downhill(me, p, 56); p[0].gone = 1; me.dir = 'left'; keys.say('and down the other side'); yield from downhill(me, q, 108); q[0].gone = 1; yield from back(me, 6); keys.stick(1); yield from me.go(H_ - me.x, run=True, speed=3.2); keys.stick(); yield from me.stand(12); return
        mk = big if level == 3 else None; keys.say('light: the land gets a new down' if level == 1 else 'light: all the land gets a new down'); yield from plant(me, p, 1, make=mk); yield from me.play(Key(CRADLE, 6, how='both')); keys.say('they slide, away from him' if level == 1 else 'stones, flowers, foes: all of it slides'); yield from wait(16 if level == 1 else 10); keys.say('each blow tips it further'); yield from plant(me, p, 2 if level == 3 else 3); yield from me.play(Key(CRADLE, 6, how='both')); yield from wait(18 if level == 1 else 4)
        if level == 3: yield from plant(me, p, 3); yield from me.play(Key(CRADLE, 5, how='both')); yield from wait(12)
        keys.say('light held: he falls that way himself'); yield from downhill(me, p, 84); p[0].gone = 1; yield from wait(3); yield from back(me, 6); keys.stick(-1); yield from me.go(H_ - me.x, run=True, speed=3.2); keys.stick(); me.dir = 'right'; yield from me.stand(12)
    return film(c, go())
def c_heavy(level):
    c, me, st = stage_(level, 36 + 7 * (level > 2)); A = foe(c, 80, 72, gap=42, speed=.4); B = foe(c, 112, 76, gap=66, speed=.6); p = [None]
    def go():
        yield from me.stand(6); keys.say('two lights tip the land'); yield from plant(me, p, 1); yield from me.play(Key(CRADLE, 4, how='both')); yield from plant(me, p, 2); yield from me.play(Key(CRADLE, 4, how='both')); keys.say('heavy: it tips for good, they fall'); yield from tilt(me, p); yield from back(me, 5); keys.stick(-1); yield from me.go(36 + 7 * (level > 2) - me.x, speed=2.4, turn=False); keys.stick(); X = [foe(c, x, y, gap=g, speed=v, dy=y - 72) for x, y, g, v in ((184, 72, 42, 2.6), (206, 60, 62, 2.8), (204, 85, 60, 2.6), (226, 73, 82, 3))[:1 + level]]
        yield from until_(lambda: X[0].x - me.x < 54, 22); keys.say('a new down for the next ones'); yield from plant(me, p, 1); yield from me.play(Key(CRADLE, 3, how='both')); yield from point(me, p, ('heavy held: all falls to one point', 'the turf comes off and falls too', 'a small dark world, made of them'), 15 if level < 3 else 12); keys.say('let go, and it is over'); yield from back(me, 8); yield from me.stand(17)
    return film(c, go())
def c_big(level):
    c, me, st = stage_(level, 36 + 7 * (level > 2)); G = foe(c, 90, 72, True, gap=44, speed=.3); A = foe(c, 170, 78, gap=84, speed=.5); p = [None]
    def go():
        yield from me.stand(10); keys.say('it does not fall, but it must lean'); yield from plant(me, p, 1); yield from me.play(Key(CRADLE, 5, how='both')); keys.say('its blow falls short, it slides off'); c.go(swing(G, me)); yield from wait(18); yield from plant(me, p, 2); yield from me.play(Key(CRADLE, 5, how='both')); yield from wait(6); yield from plant(me, p, 3); yield from me.play(Key(CRADLE, 5, how='both')); keys.say('it can not turn, it can not stand'); yield from wait(12)
        keys.say('heavy: over it goes'); G.held_ = True; yield from tilt(me, p); yield from wait(6); keys.say('into the fold of its own land'); yield from back(me, 8); keys.stick(-1); yield from me.go(36 + 7 * (level > 2) - me.x, speed=2.4, turn=False); keys.stick(); yield from me.stand(18)
    return film(c, go())
def c_fight(level):
    c, me, st = stage_(level, 36 + 7 * (level > 2)); A = foe(c, 88, 70, gap=40, speed=.5); B = foe(c, 118, 76, gap=64, speed=.5); L = foe(c, -12, 68, dir='right', gap=24, speed=.3); p = [None]
    def go():
        yield from me.stand(5); keys.say('the land leans, then it tips'); yield from plant(me, p, 1); yield from me.play(Key(CRADLE, 3, how='both')); keys.say('heavy: they break on the fold'); yield from tilt(me, p); yield from back(me, 3)
        keys.say('one blow taken'); L.speed = 1.8; yield from until_(lambda: me.x - L.x < 22, 5); L.nears(me, 5, 0); L.vx = 3; L.lift = .1; L.vu = 2; yield from wait(3); clang(c, me.x - 7, me.y, 12, 1, 1, .6); L.vx = -1; L.stunned = 9; yield from me.struck(1, 9); keys.say('the leap'); keys.stick(1); yield from me.dash(60); keys.stick(); me.dir = 'left'; X = [foe(c, x, 72 + d, dir='right', gap=g, speed=v, dy=d) for x, d, g, v in ((-14, 5, 70, 2), (-26, -14, 56, 2.4))]; L.nears(me, 44, 1.6); yield from until_(lambda: X[0].x > me.x - 72, 3)
        keys.say('the other way round'); q = [None]; yield from plant(me, q, 1); yield from me.play(Key(CRADLE, 3, how='both')); yield from point(me, q, ('heavy held: all falls to one point', 'the turf comes off and falls too', 'a small dark world, made of them'), 9); yield from back(me, 3)
        G = foe(c, -16, 72, True, dir='right', gap=30, speed=2.4); keys.say('light held: he falls that way himself'); yield from until_(lambda: G.x > 14, 5); r = [None]; yield from downhill(me, r, me.x - 58); G.hidden or G.wreck(1.9, 14, -.7); yield from back(me, 5); keys.stick(-1); yield from me.go(36 + 7 * (level > 2) - me.x, run=True, speed=4); keys.stick(); me.dir = 'right'; yield from me.stand(8)
    return film(c, go())
SCENES = {k: v for k, v in list(globals().items()) if k == 'arms' or k[:2] in ('a_', 'b_', 'c_') and k[2:] in ('light', 'heavy', 'big', 'fight')}; LEVELS = dict(a_big=(2,), a_fight=(3,), b_big=(2,), b_fight=(3,), c_big=(2,), c_fight=(3,))
