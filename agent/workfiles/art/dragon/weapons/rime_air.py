"""rime_air: what the frost antlers do to the air, the foes and the ground: flakes (glitter, snow), the cold that jumps over, fern frost on a body, the wood with depth"""
from rime_horn import *

FLAKE = ({(0, 0): 'W', (1, 0): 'y'}, {(0, 0): 'W', (1, -1): 'W', (0, 1): 'y'}, {(0, 0): 'W', (1, 0): 'W', (0, 1): 'y', (1, 1): 'y'}, {(-1, 0): 'y', (0, 0): 'W', (1, 0): 'y', (0, -1): 'W', (0, 1): 'y'}, {(-1, 1): 'y', (0, 0): 'W', (1, -1): 'W', (2, -2): 'y'})
def flakes(c, S, drag=.86, fall=.42, z=2.5, lies=12):
    """S: rows of x, y on the ground, height, vx, vh, form, wait, life. thrown, they slow down in the air, then sink swaying, turn (white, dull, white) and lie a while"""
    t0 = c.t; P = [[*q, 0] for q in S]
    def d(sc, t):
        k = t - t0
        for i, q in enumerate(P):
            if k < q[6] or q[7] <= 0: continue
            if q[2] > 0: q[0] += q[3] + math.sin(k * .22 + i * 1.9) * .35; q[2] += q[4]; q[3] *= drag; q[4] = max(-fall * (.7 + .6 * noise2(i, 3)), q[4] - .16 if q[4] > 0 else q[4] * .9 - .06)
            else: q[2] = 0; q[8] += 1; q[7] = 0 if q[8] > lies else q[7]
            if getattr(c, 'close', 1e9) - t < 7 + i % 16: q[7] = min(q[7], 5)       # the clip ends: the air is clear
            q[7] -= 1; turn = (k + i * 3) % 9; g = FLAKE[q[5] % 5] if turn > 2 or q[2] <= 0 else {(0, 0): 'W', (1, 0): 'W'}
            if q[7] < 5 or q[8] > lies - 4: g = {(0, 0): 'y', (1, 0): 'y'}
            sc.put(Cell(g, True), q[0], q[1], lift=max(0, q[2]), shadow=False, z=z if q[2] > 0 else -1)
    c.each.append(d)
def boughs_(q, k, full=False):
    """where the points of an antler of his hang now: x, height over the ground, how far out 0 .. 1, thickness"""
    me = q.me; L = me.level; o = []
    if me.dir in ('left', 'right'):
        r = {}; probe = lambda px, w, p: r.update(at=q.root(k, p, w.h)); me.parts['head'].append(probe); s_ = q.body(); me.parts['head'].remove(probe)
        if 'at' not in r: return o
        P = Pen(*r['at'], q.slant()); C, _ = bent(q.set, L)
        for i, b in enumerate(C):
            for j, a in enumerate(b[:max(1, round(len(b) * (1 if full else q.W[k][i])))]): x, y = P.at(a); o.append((me.x + me.f * x, -y + me.m['lift'], j / len(b), a[2]))
    else:
        x, _, up = me.at('brow'); P = Pen(0, 0, 16, 1 if k == 'near' else -1)
        for b in RIME[L]: o += [(x + P.at(a)[0], up - P.at(a)[1], j / 10, a[2]) for j, a in enumerate(crv(b, 10))]
    return o
def glitter(q, ks):
    """a side is cast: the antler that was there hangs in the air as a cloud of splinters, comes apart from its ends, sinks sparkling"""
    c, me = q.me.c, q.me; L = me.level; r = random.Random(c.t + 5); t0 = c.t; B = [p for k in ks for p in boughs_(q, k)]
    if not B: return
    S = [(x + r.uniform(-2, 2), me.y + r.uniform(-3, 4), max(2, h + r.uniform(-2, 2)), r.gauss(-.5 * me.f, 1.1), r.uniform(-.1, 1.5), r.randrange(5), round((1 - u) * 5), r.randint(20, 44)) for x, h, u, w in B if r.random() < (.5, .42, .36)[L - 1]]; flakes(c, S, .88, .5)
    def d(sc, t):
        k = t - t0
        if k > 7: return
        g = {}
        for i, (x, h, u, w) in enumerate(B):
            if u > 1.15 - k * .13 or noise2(i // 2, 5, t0) < k * .1: continue
            R = max(.6, w * (1 + .08 * k)); g.update({(math.floor(x - me.x + a + .5), math.floor(-h - k * .3 + b + .5)): 'W' if b < 1 and k < 5 else 'y' for a in range(-1, 2) for b in range(-1, 2) if math.hypot(a, b) <= R and noise2(i * 3 + a, b, t0) > k * .1})
        sc.put(Cell(g, True), me.x, me.y, shadow=False, z=2)
    c.each.append(d)

# ---- the third blow: what lay on the antlers and in the grass goes up and comes down as snow
def snowfall(q, size=1.):
    c, me = q.me.c, q.me; L = me.level; r = random.Random(c.t); t0 = c.t; f = me.f; B = boughs_(q, 'near') or boughs_(q, 'far')
    if not B: return
    S = [(x + r.uniform(-1, 9) * f, me.y + r.uniform(-7, 6), min(74, max(5, h * r.uniform(.45, 1.))), (r.uniform(-.8, 5.6) + u * 1.6) * f, r.uniform(-.2, 1.5), r.choice((0, 1, 1, 2, 3, 3, 4)), r.randint(0, 3), r.randint(44, 78)) for x, h, u, w in (r.choice(B) for _ in range(round((24, 80, 130)[L - 1] * size)))]; flakes(c, S, .87, .46)
    x0, h0 = max(B, key=lambda p: p[0] * f)[:2]; A = [(r.uniform(20, 98), r.uniform(15, 27) * (.55, .8, 1.05)[L - 1] * size, r.uniform(-7, 5), r.randrange(99)) for _ in range(4 + 3 * L)]
    def d(sc, t):                                       # the sheet of it, torn streaks that bow over ahead, open from behind
        k = t - t0
        if k > 8: return
        g = {}
        for a, l, off, sd in A:
            v = math.radians(a); e = l * (.5, .85, 1.08, 1.2, 1.27, 1.32, 1.35, 1.37, 1.38)[k]; o = l * (0, .1, .28, .48, .68, .85, 1, 1.12, 1.22)[k]
            for j in range(round(o * 2), round(e * 2)):
                m = j / 2; w = (m - o) / max(1, e - o); y = -math.sin(v) * m + m * m * .012 + k * .3
                for b in range(-1, 2) if w > .45 else (0,):
                    if noise2(j // 3, sd + b, 3) > .14 + k * .085: g[math.floor(off + math.cos(v) * m + .5) * f, math.floor(y + b * .8 + .5)] = 'W' if w > .5 and b < 1 else 'y'
        sc.put(Cell(g, True), x0 - 6 * f, me.y, lift=max(2, h0 - 6), shadow=False, z=2)
    c.each.append(d)

# ---- the cold jumps over
def jump(c, a, b, L, seed=0, bow=.1, clear=None):
    """from the tine at a to the body at b (x, y on the ground, height): it grows across as frost does, a jagged stem with twigs at sixty degrees, stands white, then breaks up from where it came"""
    t0 = c.t; r = random.Random(seed + c.t); x0, y0 = a[0], a[1] - a[2]; x1, y1 = b[0], b[1] - b[2]; D = math.dist((x0, y0), (x1, y1))
    if D < 3: x0 -= 5 * (1 if x1 >= x0 else -1); y0 -= 5; D = math.dist((x0, y0), (x1, y1))
    n = max(3, round(D / 5)); nx, ny = -(y1 - y0) / D, (x1 - x0) / D; Q = [(x0 + (x1 - x0) * i / n + nx * o, y0 + (y1 - y0) * i / n + ny * o) for i in range(n + 1) for o in [r.uniform(-3, 3) * (0 < i < n)]]; Q = [(x, y - math.sin(i / n * math.pi) * D * bow) for i, (x, y) in enumerate(Q)]; way = math.atan2(y1 - y0, x1 - x0); T = [(i, s, r.uniform(4, 6 + 1.6 * L)) for i in range(1, n + 1) for s in (-1, 1) if i > n * .5 and r.random() < .4 + .15 * L]
    T += [(n, s, r.uniform(5, 6 + 2 * L)) for s in (-1.4, -.5, .5, 1.4)]
    def d(sc, t):
        k = t - t0
        if k > 7: return
        head = n * min(1, (k + 1.6) / 2.6); tail = n * max(0, (k - 3) / 4); g = {}
        for i in range(n):
            if i + 1 <= head + .5 and i >= tail: g.update({(p[0], p[1] + 1): 'y' for p in stroke(Q[i], Q[i + 1], 0) if (p[0], p[1] + 1) not in g}); g.update(stroke(Q[i], Q[i + 1], 'W'))
        for i, s, l in T:
            e = min(1, (head - i + 1) / 1.4)
            if e <= 0 or i < tail: continue
            v = way + s * 1.05; l *= e * (1 - .12 * max(0, k - 4)); p = (Q[i][0] + math.cos(v) * l, Q[i][1] + math.sin(v) * l); [g.setdefault(z, 'y' if k > 4 else 'W') for z in stroke(Q[i], p, 0)]
            if l > 5: m = (lerp(Q[i][0], p[0], .55), lerp(Q[i][1], p[1], .55)); [g.setdefault(z, 'y') for z in stroke(m, (m[0] + math.cos(way) * l * .4, m[1] + math.sin(way) * l * .4), 0)]
        if g: f, X = clear or (1, -999); sc.put(Cell({(x - round(x1), y - round(b[1])): v for (x, y), v in g.items() if x * f > X * f}, True), x1, b[1], shadow=False, z=5)
    c.each.append(d)

# ---- fern frost on who was touched
ICED = dict(r='b', o='y', s='W', u='b', w='n', e='W', i='y', p='b', l='y', g='b')
class Fern(Cold):
    """the skin comes from the side he was touched on, a white rim before it, and white ferns run in it over his body; at the touch they run over all of him, stand, and draw back from his far edge to where the skin ends; stiff all through he bristles"""
    touch = 0; seen = 0.; fern = -99
    def cell(s):
        q = Foe.cell(s); age = s.c.t - s.fern; sign = min(1, .45 + age * .2) * (1 - ease01((age - 6) / 20)) if 0 <= age < 26 else 0
        if s.skin <= .5 and not sign: s.touch = 0; s.seen = 0.; return q
        s.touch = s.touch or (1 if s.c.me and s.c.me.x > s.x else -1); f = s.touch; runs = s.skin > s.seen + .15; s.seen = s.skin; k = min(1.15, s.skin / (s.high * 2.6)); B = q.px; ys = [y for _, y in B]; xs = [x for x, _ in B]; top, foot, near_, far_ = min(ys), max(ys), max(x * f for x in xs), min(x * f for x in xs)
        ax, ay = near_ - 1, lerp(foot, top, .55); W = math.hypot(near_ - far_, (foot - top) * .6) + 5; R = k * W; Z = max(R, sign * W); dist = lambda x, y: math.hypot(x * f - ax, y - ay) + 5 * (soft(x + 30, y + 40, 7) - .5); px = {}
        for (x, y), v in B.items(): d = dist(x, y); px[x, y] = v if d > R or s.skin <= .5 else 'W' if runs and d > R - 1.8 and v != 'k' else ICED.get(v, v)
        skin = dict(px); on = lambda p: p in skin and (skin[p] in ('b', 'y', 'n') or skin[p] != 'k' and Z > R)
        for i, (lean, long) in enumerate(((.12, 1), (.8, .7), (-.75, .6))):
            x, y = ax, ay; way = lean; n = 0; reach_ = Z * long
            while n < reach_:
                n += 1; x -= math.cos(way); y += math.sin(way); way *= .94; p = (math.floor(x * f + .5), math.floor(y + .5))
                if on(p): px[p] = 'W'
                if n % 4 == 3 and (not i or n > R and n % 8 == 3):
                    for sgn in (-1, 1):
                        l = min(4 if not i else 3, (reach_ - n) * .6)
                        for j in range(1, round(l) + 1): a = (math.floor((x - math.cos(way + sgn * 1.05) * j) * f + .5), math.floor(y + math.sin(way + sgn * 1.05) * j + .5)); on(a) and px.__setitem__(a, 'W' if j < l - 1 else 'y')
        if k > .9:                                       # hoar stands off his far side and back
            for i, a in enumerate((66, 97, 124, 152)):
                v = math.radians(a); cx, cy = (near_ + far_) / 2, lerp(foot, top, .5); m = 0
                while (math.floor((cx + math.cos(v) * m) * f + .5), math.floor(cy - math.sin(v) * m + .5)) in B or m < 4: m += 1
                l = (3, 5, 3, 4)[i] * min(1, (k - .9) * 8) * (1.3 if s.big else 1); P = [(math.floor((cx + math.cos(v) * (m + j)) * f + .5), math.floor(cy - math.sin(v) * (m + j) + .5)) for j in range(round(l) + 1)]; [px.update({p: 'W' if j else 'y'}) for j, p in enumerate(P)]; [px.setdefault((p[0], p[1] + 1), 'y') for p in P[:-2]]
        return Cell(px, q.glow)

# ---- the wood that stays in the ground, with depth
STAND = [(5, -4, 72, 40, 9, 0), (-5, -3, 104, 27, 7, 2), (17, -3, 46, 32, 7, 3), (-23, -1, 150, 14, 5, 5), (32, -1, 22, 22, 5.6, 5), (24, 3, 82, 13, 5, 7)]      # level 3: few trunks, and between them grass and who stands there
def through(me): """he runs with his head down: what stands before him goes""" ; return me.smearing and me.ant.tilt > 34 and me.level == 3
def aside(p, me, r, s): """a piece leaves his lane: ahead of him, up and to the side s of it""" ; p.vx = me.f * r.uniform(2.6, 5.6); p.vy = s * r.uniform(1.1, 2.1); p.vu = r.uniform(1.4, 3.2) if s < 0 else r.uniform(.4, 1.6); p.g = .34; p.rest = r.randint(12, 20); p.spin = r.choice((-.3, .25, .3)); p.bounce = .25
def hoar_(c, x, y, rx, ry, life, seed, thick):
    """frost_ice.rime, but where he has run through it the grass is bare"""
    t0 = c.t; r = random.Random(seed); c.until = max(getattr(c, 'until', 0), t0 + life); T = []; gone = {}
    for _ in range(round(rx * ry * .13 * thick)):
        a, m = r.random() * math.tau, r.random() ** .75; u, v = math.cos(a) * m, math.sin(a) * m
        if soft(u * 9 + 40, v * 5 + 9, seed) < .2 + m * .34 or any(abs(u * rx - p[0]) < 7 and abs(v * ry - p[1]) < 3 for p in T): continue
        T.append((u * rx, v * ry, 2 if m < .5 and r.random() < .5 else 1 if m < .85 else 0, r.uniform(-.2, .5), m * 11, r.uniform(-4, 4) - m * 24))
    def d(sc, t):
        k = t - t0; end = min(life, getattr(c, 'close', 1e9) - t0); me = c.me
        if k >= end: return
        for i, (a, b, s, lean, born, dies) in enumerate(T):
            if through(me) and abs(y + b - me.y) < 8 and -8 < (x + a - me.x) * me.f < 30: gone.setdefault(i, t)
            e = grown(k - born, 4) * (1 - ease01((k - end - dies * (end == life) + 12) / 10)) * (1 - ease01((t - gone.get(i, t)) / 5))
            if e > .15: sc.put(Cell(stiff_tuft(s, e, abs(round(a * 7))), True), x + a, y + b, shadow=False, z=-1)
    c.each.append(d)
def wood(c, x, y, lv, f=1, stand=60, seed=2):
    """frost_ice.thicket's shards where they were; behind them a darker row further off, before them low bright ones; the antler itself stands behind, a light goes over them; they crack, slide off and glitter"""
    t0 = c.t; near_ = [(*q, 1) for q in (THICKET[lv] if lv < 3 else STAND)]; back = [(a, -8 - i % 2 * 2, ang, l, w, 3 + 2 * i, 0) for i, (a, ang, l, w) in enumerate({1: [(12, 58, 15, 5)], 2: [(-13, 112, 24, 6), (17, 62, 27, 7)], 3: [(-10, 101, 41, 8), (21, 68, 50, 9), (37, 50, 32, 7)]}[lv])]
    low = [(a, 7 + i % 2, ang, l, 3.6 + .3 * lv, 6 + i, 2) for i, (a, ang, l) in enumerate(((13, 40, 8), (-13, 142, 8), (30, 26, 10), (-27, 152, 7))[:lv + 1] if lv < 3 else ((27, 34, 10), (-20, 146, 9)))]
    rows = sorted(back + near_ + low, key=lambda q: q[1]); wide = (12, 21, 34)[lv - 1]; (rime(c, x + 3 * f, y + 1, wide + 9, 6 + lv * 2, stand + 34, seed, thick=1.3) if lv < 3 else hoar_(c, x + 3 * f, y + 1, wide + 9, 12, stand + 34, seed, 1.)); c.woods = max(getattr(c, 'woods', 0), t0 + stand + 6) * (lv == 3); fell = set(); ends = {}; run = set(); lane = []; r = random.Random(seed); mir = lambda px: {(a * f, b): v for (a, b), v in px.items()}; C, _ = bent('b', lv); n = len(C)
    def d(sc, t):
        k = t - t0
        me = c.me; go = k > 20 and through(me) and (x - me.x) * me.f > -40
        if go and 'tree' not in ends and -8 < (x - me.x) * me.f < 58:
            ends['tree'] = k; run.add('tree'); T_ = Pen(0, 0, 14)
            for i, B in enumerate(C):
                for u in (4,): p, q = T_.at(B[u]), T_.at(B[u + 7]); P_ = Piece(mir(ink(shard((0, 0), (q[0] - p[0], q[1] - p[1]), 2.6, 'ybn'))), x + p[0] * f, y - 5, up=max(1, -p[1])); aside(P_, me, r, -1 if (i + u) % 3 else 1); c.pieces.append(P_)
        sink = ease01((k - ends.get('tree', stand + 6)) / (12 if 'tree' not in run else 4)); e = grown(k, 5)                     # the antler
        if sink < 1:
            g = {}; [red.lay(g, p[0] if isinstance(p, tuple) else p, ink=p[1] if isinstance(p, tuple) else 'k') for p in tree_(Pen(0, 1, 14), 'b', lv, [min(1, max(0, e * 1.6 - .12 * i)) for i in range(n)], [ease01((k - 7 - i) / 9) for i in range(n)], (k % 44) / 16 - .1, .95)]
            up = round(sink * (26 if 'tree' not in run else 4)); g = {(p[0], p[1] + up): v for p, v in g.items() if p[1] + up <= 1 and not (sink and noise2(p[0], p[1], 4) < sink)}; g = {p: FAR.get(v, v) if v != 'k' else 'n' for p, v in g.items()} if k > 9 else g; sc.put(Cell(mir(g), True), x + 1 * f, y - 6, shadow=False, z=.4)
        if go: lane[:] = [me.x + 24 * me.f]
        sc.flat(Cell({(a, b): 'g' for a in range(-wide - 6, wide + 13) for b in range(-9, 8) if ((a - 3) / (wide + 6)) ** 2 + ((b + 1) / 7.5) ** 2 < min(1, k / 5) * (1 - ease01((k - stand - 8) / 12)) * (.7 + .5 * soft(a + 50, b + 20, seed)) and not (lane and abs(y + b - me.y) < 7 and (x + a - lane[0]) * me.f < 0)}), x, y)
        for i, (a, b, ang, l, w, born, plane) in enumerate(rows):
            e = grown(k - born * 1.2, 5); over = 1 + .16 * math.sin(min(1, max(0, (k - born * 1.2) / 7)) * math.pi); end = ends.setdefault(i, stand + (len(rows) - i) * .8); me = c.me
            if go and k < end and -8 < (x + a * f - me.x) * me.f < 54 + i * 5 % 9: end = ends[i] = k; run.add(i)          # he runs through: it breaks before him
            if i in run:                                 # one frame it stands cracked and leans, then it is pieces
                if k == end: q = math.radians(ang - 9); px = {}; g = shard((0, 1), (math.cos(q) * l, -math.sin(q) * l), w, ('nnk', 'Wyb', 'WWy')[plane]); [g.update({p: 'k' for p in stroke((math.cos(q) * l * u - 4, -math.sin(q) * l * u + 3), (math.cos(q) * l * u + 4, -math.sin(q) * l * u - 2), 'k') if p in g}) for u in (.3, .6)]; red.lay(px, g, ink='k'); sc.put(Cell(mir(px), True), x + a * f, y + b, shadow=False, z=.4)
                if i not in fell:
                    fell.add(i); q = math.radians(ang); m = 1 if l < 16 else 2; s = -1 if not plane else 1 if plane == 2 or i % 2 else -1
                    for j in range(m): u = j / m; P_ = Piece(mir(ink(shard((0, 0), (math.cos(q) * l / m, -math.sin(q) * l / m), w * (.85 - .5 * u), ('bnn', 'Wyb', 'WWy')[plane], belly=.4))), x + (a + math.cos(q) * l * u) * f, y + b, up=max(1, math.sin(q) * l * u), glow=True, wait=1); aside(P_, me, r, s); c.pieces.append(P_)
                    P_ = Piece({(0, 0): 'W', (1, 0): 'y'}, x + (a + r.uniform(-4, 4)) * f, me.y + r.uniform(-7, 7), up=3, glow=True); aside(P_, me, r, s); P_.vx *= .3; P_.vy *= .3; P_.rest = 34; c.pieces.append(P_)
                continue
            sink = ease01((k - end - 5) / 12)
            if e <= 0 or sink >= 1: continue
            q = math.radians(ang); l_ = l * e * over; tip = (math.cos(q) * l_, -math.sin(q) * l_); cut = .48 if k >= end else 0; tones = ('bbn' if lv < 3 else 'nnk', 'Wyb', 'WWy')[plane]; g = shard((0, 1), tip, w * (.6 + .4 * e), tones, blunt=cut)
            if w > 5 and k > born + 6:
                h = ease01((k - born - 6) / 8); [g.update(feather((math.cos(q) * l_ * u, -math.sin(q) * l_ * u), ang + s * 38, l * .2 * h, 2.4, ('bbn' if lv < 3 else 'bnk') if not plane else 'WWy', i)) for u, s in ((.34, 1), (.5, -1)) if u < 1 - cut]
            shine = (k * 1.6 + 20) % 90 - 30 - a * .5
            if plane == 1: g = {p: 'W' if abs(p[0] * .5 - p[1] - shine) < 1.6 and v == 'y' else v for p, v in g.items()}
            if end - 7 < k < end: g.update({p: 'k' for p in stroke((tip[0] * .5 - 3, tip[1] * .5 + 2), (tip[0] * .5 + 3, tip[1] * .5 - 1), 'k') if p in g})
            px = {}; red.lay(px, g, ink='k' if plane else 'n'); px = {(p[0], p[1] + round(sink * l * .5)): v for p, v in px.items()}; px = {p: v for p, v in px.items() if p[1] <= 1}; sc.put(Cell(mir(px), True), x + a * f, y + b, shadow=False, z=.4)
            if k >= end and i not in fell:
                fell.add(i); X, Y, H = x + (a + tip[0] * .5) * f, y + b + 1, -math.sin(q) * l * .5
                if plane == 1: c.pieces.append(Piece(mir(ink(shard((0, 0), (math.cos(q) * l * .5, -math.sin(q) * l * .5), w * .8, belly=.05))), X, Y, up=max(1, H), vx=(.35 + r.random() * .5) * f * (1 if ang < 90 else -1), vy=.2, vu=.6, g=.28, spin=.06 if l < 24 else 0, rest=26, glow=True))
                flakes(c, [(X + r.uniform(-3, 3), Y, max(2, H * r.uniform(.6, 1.8)), r.gauss(0, .9), r.uniform(.2, 1.6), r.randrange(5), 0, r.randint(12, 26)) for _ in range(3 + (plane == 1))])
        if k < 7:                                       # the turf where it drives in
            for i in range(5 + 2 * lv): a = -.5 + i / (4 + 2 * lv); h = (5 + 4 * lv) * math.sin((k + 1) / 8 * math.pi) * (.45 + noise2(i, 4, seed)); sc.put(Cell(ink(shard((0, 0), (a * 7 * f, -h), 3.4, 'gnn')), False), x + a * wide * 1.3 * f, y + 2 + (i % 3), shadow=False, z=1)
    c.each.append(d)

class Alive(Rime):
    """standing still: once in 40 frames the hoar of one bough lets go and sinks, grows again, and a light climbs in them"""
    def breathes(s, sc, t):
        super().breathes(sc, t); q = s.now() % 40; me = s.me
        if s.bare or me.hidden or s.W['near'] is None: return
        if q == 30 and s.gleam > 1.3: s.gleam = -.1
        if q == 1 and me.dir in ('left', 'right') and not me.smearing and not s.half and s.full > .9:
            r = random.Random(s.now()); B = [p for p in boughs_(s, 'near') if p[2] > .5]; flakes(me.c, [(x, me.y + 1, h, -.3 * me.f, .1, r.choice((0, 1, 2, 4)), r.randint(0, 3), r.randint(10, 15) if s.now() // 40 % 3 == 1 else r.randint(20, 28)) for x, h, u, w in (r.choice(B) for _ in range(2 + 2 * me.level)) if B])
