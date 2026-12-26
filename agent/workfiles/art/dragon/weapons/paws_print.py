"""paws_print: what a paw leaves and what lies under it. Print: pressed into the turf, burning, on the grass or on a foe. fall: the burning sole (paws_sole.py) that comes down on a print. pinned: a small foe under
his paw, deeper by the stage"""
from paws_sole import *
def turf(c, x, y, r, n, seed, power=1.6, up=2): c.burst('dirt', x, y, 1, n, power, lift=up, shape='chip', rest=26, glow=False)
MARK = """
..c.........
.c.pp....cc.
.ccpxpppxx.c
...pxxpp...c
..ppxxp.....
..xp.pxp....
..x...pxx...
..c.....xc..
...c.....c.."""                                      # on a foe: the same track, small
def pressed(deep, way, seed):                        # in the grass: the track laid down, toes ahead of him
    return sole_px((8, 9.5, 11)[deep - 1], -36 if way > 0 else -144, .62, seed)
class Print:
    """a print in the grass, or on a foe it burns on; deep 1 2 3: its size and fire; way 1 or -1, life frames"""
    def __init__(s, c, x, y, deep=1, way=1, on=None, life=100):
        s.c, s.x, s.y, s.deep, s.way, s.on, s.t0, s.life, s.seed, s.hot, s.dx, s.dz = c, x, y, deep, way, on, c.t, life, random.randrange(999), 0, 0, 0; c.each.append(s.draw); rows = MARK.split(); px = pressed(deep, way, s.seed) if not on else {}; s.light = {q: v[1] for q, v in px.items()}; s.px = {q: 'pxc'[v[0]] for q, v in px.items()} if not on else {((a - 5) * (-1 if s.seed % 2 else 1), b - 4): v for b, r in enumerate(rows) for a, v in enumerate(r) if v != '.'}; X, Y = [q[0] for q in s.px], [q[1] for q in s.px]; s.w, s.h = max(X) - min(X) + 1, max(Y) - min(Y) + 1; s.rim = {}
        for (a, b), q in s.px.items():
            for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                e = a + d[0], b + d[1]
                if e not in s.px and (on or q != 'c' or d[1] == 1): s.rim[e] = 'k' if on else 'u' if d[1] == 1 else 'g'
        s.shut, seen = {}, set()                      # each mark closes for itself, from its thin end, one after the other
        for q0 in sorted(s.px):
            if q0 in seen: continue
            part, todo = [], [q0]; seen.add(q0)
            while todo:
                a, b = todo.pop(); part.append((a, b))     # a scale, a claw, the net of cracks
                for e in ((a + i, b + j) for i in (-1, 0, 1) for j in (-1, 0, 1)): s.px.get(e) == s.px[q0] and e not in seen and (seen.add(e), todo.append(e))
            x0, x1 = min(p[0] for p in part), max(p[0] for p in part); w0 = random.random() * .5
            for a, b in part: s.shut[a, b] = w0 + .5 * (x1 - a + 1) / (x1 - x0 + 2)
        for a, b in s.rim: s.shut[a, b] = min(s.shut.get((a + i, b + j), 9) for i in (-1, 0, 1) for j in (-1, 0, 1))
        s.waste = {} if on else {(a, b): 'g' for a in range(-s.w, s.w) for b in range(-s.h, s.h) if (a / s.w * 1.7) ** 2 + (b / s.h * 1.75) ** 2 + (soft(a, b, s.seed) - .5) * 1.1 < 1.02}
    def draw(s, sc, t):
        age = t - s.t0
        if age > s.life or s.on and s.on.hidden: return
        gone = (age - s.life + 24) / 24; h = (1.5 - age * .1 if age < 6 else .8 - (.95 if not s.on else .45) * age / s.life + .1 * math.sin(age * .2 + s.seed)) + s.hot; g = {q: v for q, v in {**s.waste, **s.rim}.items() if s.shut.get(q, 1 - .8 * math.hypot(q[0] / s.w, q[1] / s.h)) > gone}
        for (a, b), q in s.px.items():
            if s.shut[a, b] < gone: continue
            f = h + .16 * (soft(a, b - age * .05, s.seed) - .5)
            if s.on: g[a, b] = 'W' if h > 1.3 or q == 'c' and h > 1. else 's' if q == 'c' or h > 1. else 'o' if q == 'x' else 'k'; continue
            f += .3 if q == 'c' else .7 * s.light[a, b] - .2 if q == 'x' else .5 * s.light[a, b] - .75
            if q == 'p': g[a, b] = 's' if f > .75 else 'o' if f > .5 else 'r' if f > .3 else 'k' if (a, b - 1) not in s.px or noise2(a // 2, b // 2, s.seed) > .45 else 'w'
            else: g[a, b] = 'W' if f > 1.35 else 's' if f > .85 else 'o' if f > .42 else 'r' if f > .26 else 'u' if f > .1 else 'w'
        g = Cell(g, True)
        if s.on: sc.put(g, s.on.x + (1 if s.on.f > 0 else -1) + s.dx, s.on.y, lift=s.on.high + s.on.lift + s.dz, shadow=False, z=.4)
        else: sc.flat(g, s.x, s.y)
        if t % (13 - 3 * s.deep) == 0 and h > .2: x, y, u = (s.on.x, s.on.y + 1, s.on.high) if s.on else (s.x, s.y, 1); s.c.bit(x + random.uniform(-s.w, s.w) * .35, y, u, random.uniform(-.1, .1), 0, .6, -.004, 20, 'ember', sway=.3)
# ---- what comes down on it
NEAR = []                                            # px between a sole and his face, one a frame: never under 12
def way_(turn, c, x, flip=False): a = -58 + 80 * turn; return round(a if flip != (not c.me or x >= c.me.x) else -180 - a)     # heel up, toes down and away from him; flip: toward him
def ahead(c, x, flip=False): return 4 if flip != (not c.me or x >= c.me.x) else -4     # the palm on the print, the claws beyond it, off his face
def hangs(sc, c, x, y, lift, R, L, age, way, squash, tear, seed, high=1., heat=0., glow=1., flip=False):
    """the burning sole over the ground, its light on the grass and on the backs under it"""
    R = round(R * 2) / 2; x += ahead(c, x, flip); q = sole(R, L, age, way, squash, tear, seed, high, heat); sc.put(Cell(q, True), x, y - 2, lift=round(lift), shadow=False, z=14); me = c.me
    if me and me.dir in ('left', 'right') and not me.hidden:
        for n in ('jaws', 'brow'): a = me.at(n); NEAR.append((min(math.hypot(px_(x) + i - a[0], y - 2 - round(lift) + j - (a[1] - a[2])) for i, j in sole_px(R, way, squash, seed)), len(c.sc.frames)))
    if glow <= 0: return
    r = R * (1.5 - lift / 90); sc.flat(Cell({(a, b): 'o' if noise2(a, b, seed) > .3 else 's' for a in range(-round(r), round(r) + 1) for b in range(-round(r * .42), round(r * .42) + 1) if math.hypot(a / r, b / r / .42) + 1.1 * (soft(a * 1.4, b * 2, seed) - .5) < .8 and noise2((a + px_(x)) // 2, b, 4) > .5 - .3 * glow * (1 - lift / 70)}, True), x, y)
    for f in c.foes:
        if f.hidden or f.flash > 0 or abs(f.x - x) > r + 5 or abs(f.y - y) > 9: continue
        b = f.cell().px; g = {}
        for (i, j), v in b.items():
            n = next((n for n in (1, 2, 3) if (i, j - n) not in b), 4)
            if abs(f.x + i - x) < r and (v == 'k' and n == 1 or v != 'k' and n < 4): g[i, j] = 'r' if v == 'k' else 's' if n < 3 else 'o'
        sc.put(Cell(g, True), f.x, f.y, lift=f.lift, shadow=False, z=f.z + .2)
def fall(c, x, y, R, L, seed, high=52, stay=5, on=None, fast=False, turn=0., flip=False):
    """comes down larger and larger, lies on the print for stay, its fire goes out px by px; sods and low smoke to both sides"""
    st = dict(up=high, k=0., age=0, tear=0., heat=0., squash=.86, high=1., out=0., on=True); w = way_(turn, c, x, flip)
    def d(sc, t):
        if not st['on']: return
        if st['out'] <= 0: return hangs(sc, c, x, y, st['up'], R * (.74 + .46 * st['k']), L, st['age'], w, st['squash'], st['tear'], seed, st['high'], st['heat'], flip=flip)
        q = {e: dict(W='s', s='o', o='r', r='w').get(v, v) if noise2(*e, seed) < st['out'] else v for e, v in sole(round(R * 2.4) / 2, L, st['age'], w, .7, st['tear'], seed, st['high'], st['heat']).items() if soft(e[0] * .8, e[1] * .8, seed + 3) + .3 * noise2(*e, 7) > st['out'] * 1.25 - .1}; sc.put(Cell(q, True), x + ahead(c, x, flip), y - 2, shadow=False, z=3 + 11 * (st['out'] < .5))
    c.each.append(d)
    for i in range(5 * fast, 9): st['age'] += 1; st['k'] = (.0, .02, .05, .1, .18, .34, .58, .82, 1.)[i]; st['up'] = high * (1 - st['k']); st['tear'] = max(0, .4 - i * .1); st['squash'] = .86 if i < 7 else .78 if i < 8 else .7; st['heat'] = -.12 + .1 * st['k']; yield
    on and on(); c.jolt = 1 + L; c.scorch(x, y, R * 1.1, 32); turf(c, x, y, R, 7 + 4 * L, seed, 1.8 + .3 * L); c.lit(x, y, R * 2, 4, 's'); c.burst('ember', x, y, 1, 5 + 4 * L, 1.8, lift=1.5, life=16)
    for s in (-1, 1): c.each.append(lambda sc, t, s=s, t0=c.t: t - t0 < 16 and sc.put(Cell({q: dict(r='w', m='k', w='k').get(v, v) for q, v in cloud(t - t0, min(3, L), R * .42, s * 1.1, seed + s, 16, 1.5).items()}, True), x + s * R * 1.25, y + 2, shadow=False, z=-1))
    for i in range(stay): st['age'] += 1; st['heat'] = (.4, .1, 0, -.06, -.1)[min(4, i)]; st['high'] = max(.35, .8 - .15 * i); st['tear'] = .1 * i; yield
    for i in range(9): st['age'] += 1; st['out'] = (i + 1) / 10; st['tear'] = .4 + .06 * i; st['heat'] = -.1 - .05 * i; yield
    st['on'] = False
# ---- under his paw
def pit(r, deep, seed):
    """what the turf does round a thing pressed in: behind it a dark cut, before it sods of unlike width and height stand up and lean outward, grass on top, a little earth under each"""
    far, nearer = {}, {}
    for a in range(-round(r), round(r) + 1): h = math.sqrt(max(0, 1 - (a / r) ** 2)); f = -round(h * r * .3); far.update({(a, b): 'k' if b < f + 2 else 'w' for b in range(f, round(h * r * .26))})
    rnd = random.Random(seed); a = -r - 1.
    while a < r:
        w = rnd.uniform(3, 7.5); m = a + w / 2; k = max(-1, min(1, m / (r + 1))); y = round(math.sqrt(1 - k * k) * r * .3) + 1; up = max(1., (1.2 + deep * 1.25) * rnd.uniform(.55, 1.25)); lean = k * 1.6 + rnd.uniform(-.5, .5)
        for i in range(math.ceil(w)):
            t = i / max(1, w - 1); hi = round(up * (1 - abs(t - .5 - k * .3) * .9))
            for j in range(-1, hi + 1): q = px_(a + i + lean * j / 3), y - j; nearer[q] = 'k' if j < 0 or i == 0 and deep > 1 else ('u' if noise2(i, j, seed) > .6 else 'w') if j < hi - 1 - (hi > 3) else 'l' if j == hi and k < .4 else 'g'
        a += w + (1.5 if rnd.random() < .35 else 0)
    return far, nearer
class Pinned:
    """foe under the paw at x y: sink px of it are in the ground: hidden there, no more; it kicks with its own frames"""
    def __init__(s, c, f, L): s.c, s.f, s.L, s.sink, s.alive, s.seed = c, f, L, 0, True, 4; f.hidden = True; c.each.append(s.draw)
    def draw(s, sc, t):
        if not s.alive: return
        f = s.f; K = CRAB('hurt') if t % 9 < 5 else CRAB('walk'); q = K[t // 3 % len(K)]; q = q.flip() if f.f < 0 else q; k = round(s.sink); wob = (0, 1, 0, -1)[t // 2 % 4] if t % 24 < 15 else 0
        far, nearer = pit(12 + s.sink * .5, s.sink / 3, s.seed) if k else ({}, {}); sc.flat(Cell(far), f.x, f.y - 1)
        sc.put(Cell({(a, b + k): v for (a, b), v in q.px.items() if b + k <= 2}), f.x + wob, f.y, shadow=False, z=0); k and sc.put(Cell(nearer, True), f.x, f.y, shadow=False, z=1)
