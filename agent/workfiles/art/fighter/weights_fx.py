# weights_fx.py: what the loads do to the air and the land: the torn sheet of a swing, a burst for each blow, slabs, cracks, prints, a load
# in the turf, the thin wind of the man without them. all {(x, y): letter}, y down, 0 the ground; ink() is on where it is needed
from weights_man import *
SWING = {1: 'Wybn', 2: 'Wppn', 3: 'Wyyb'}; AIR = {1: 'Wyb', 2: 'Wpn', 3: 'Wyb'}; HIT = {1: 'Wyn', 2: 'Wpn', 3: 'Wyb'}
def line(*pts):                                     # points a half px apart through pts, a smooth curve
    P_ = [pts[0], *pts, pts[-1]]; out = []
    for p0, p1, p2, p3 in zip(P_, P_[1:], P_[2:], P_[3:]):
        n = max(2, int(math.dist(p1, p2) * 2))
        for i in range(n): t = i / n; out.append(tuple(.5 * (2 * p1[z] + (p2[z] - p0[z]) * t + (2 * p0[z] - 5 * p1[z] + 4 * p2[z] - p3[z]) * t * t + (3 * p1[z] - p0[z] - 3 * p2[z] + p3[z]) * t ** 3) for z in (0, 1)))
    return out + [pts[-1]]
def dense(path):
    out = []
    for a, b in zip(path, path[1:]): n = max(1, math.ceil(math.dist(a, b) * 3)); out += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n)]
    return out + [path[-1]]
def round_(at, rx, ry, a0, a1, n=24): return [(at[0] + math.cos(math.radians(a0 + (a1 - a0) * i / n)) * rx, at[1] + math.sin(math.radians(a0 + (a1 - a0) * i / n)) * ry) for i in range(n + 1)]
def swing(path, w, tones, seed=1, tear=0, side=1, cracks=3, **_):      # the air a load drags with it: a sheet torn from behind into strands of unlike length with the grass between them, whole, broad and dark only right behind the load; the load's weight breaks it there, two or three cracks of unlike size. tear 0..1: it opens on to the load. side: which edge is the outer one
    path = dense(path); N = len(path) - 1; out = {}; L = max(6, N / 3); R = random.Random(seed); n = 5
    cut = [(1 - d / max(9, L), deep, bend) for d, deep, bend in ((5, .9, 2.2), (9, .55, -1.6), (13, .32, 1.2))][:cracks]; start = [k + R.uniform(-.05, .05) + tear * .6 for k in R.sample((0, .14, .3, .42, .52), n)]; fat = min(.45, 15 / L)
    for i, (x, y) in enumerate(path):
        k = i / N; near_ = max(0, (k - 1 + fat) / fat); h = w * (.62 + .38 * near_) / 2 * (1 - tear * .3); a, b = path[max(0, i - 5)], path[min(N, i + 5)]; d = math.dist(a, b) or 1; nx, ny = -(b[1] - a[1]) / d * side, (b[0] - a[0]) / d * side
        for j in range(-math.ceil(h * 2), math.ceil(h * 2) + 1):
            o = j / 2
            if abs(o) > h: continue
            z = (o / h + 1) / 2; m = min(n - 1, int(z * n)); c = (m + .5) / n; k0 = start[m]; full = (.16 + .3 * min(1, max(0, (k - k0) / .3))) / n * 1.05 if not near_ else (.4 + .4 * near_ ** .6) / n
            if k < k0 or abs(z - c) > full or (tear and near_ and z > 1 - tear * .7): continue
            t = 0 if m == 0 and k < .9 or m == 2 and k < .55 else 1 if m < 3 else 2; t = min(3, t + (near_ > .45) + (near_ > .3 and m > 2))
            for ck, deep, bend in cut:
                if z < deep and abs(k - ck - (bend * math.sin(z * 7) + z * 2) / max(9, L)) * L < .8: t = 9
            q = math.floor(x + nx * o + .5), math.floor(y + ny * o + .5)
            if out.get(q) != 'k': out[q] = 'k' if t == 9 else tones[min(len(tones) - 1, t)]
    out = {p: c for p, c in out.items() if any((p[0] + a, p[1] + b) in out for a, b in N4)}
    full = {p for p in out if sum((p[0] + a, p[1] + b) in out for a in (-1, 0, 1) for b in (-1, 0, 1)) > 6}
    return {**{p: 'k' for p in ink({p: 's' for p in full}) if p not in out}, **out}
def wind(path, w=5, tones='Wyb', seed=1, tear=0, cuts=True):   # the man without his loads: thin flat strips, sharp at both ends, not one of them as long as the other
    path = dense(path); R = random.Random(seed); N = len(path) - 1; out = {}
    for l, o in enumerate((0, -w * .6, w * .6)):
        a, b = ((.1, 1), (.35, .7), (.55, .88))[l]; a, b = a + R.uniform(-.08, .08) + tear * .5, b; q = {}
        for i in range(max(0, round(a * N)), round(b * N)):
            k = min(1, max(0, (i / N - a) / (b - a))); h = (2, 1, 1.2)[l] * max(0, math.sin(math.pi * k ** 1.5)) ** .7; p0, p1 = path[max(0, i - 6)], path[min(N, i + 6)]; d = math.dist(p0, p1) or 1; nx, ny = -(p1[1] - p0[1]) / d, (p1[0] - p0[0]) / d
            for j in range(round(h * 2) + 1): v = o + j / 2 - h / 2; q[math.floor(path[i][0] + nx * v + .5), math.floor(path[i][1] + ny * v + .5)] = tones[0] if k > .35 and l != 1 else tones[1] if k > .2 else tones[2]
        cut = R.uniform(.45, .6); lo, hi = (min(p[z] for p in q), max(p[z] for p in q)) if (z := int(abs(path[-1][1] - path[0][1]) > abs(path[-1][0] - path[0][0]))) in (0, 1) and q else (0, 0); q = {p: c for p, c in q.items() if not cuts or abs(p[z] - lo - (hi - lo) * cut) > 1.6}
        out.update({p: c for p, c in q.items() if p not in out})
    return out
def poly(pts, fn):                                  # a filled shape; fn(x, y) -> letter
    px = {}
    for x in range(math.floor(min(p[0] for p in pts)), math.ceil(max(p[0] for p in pts)) + 1):
        for y in range(math.floor(min(p[1] for p in pts)), math.ceil(max(p[1] for p in pts)) + 1):
            h = False
            for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
                if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax: h = not h
            if h: px[x, y] = fn(x, y)
    return px
BURST = dict(                                       # one drawing a blow, the blow goes to +x, 0 is where it touched
    press=([(8, -14), (13, -9), (15, -1), (14, 5), (10, 4), (10, -3), (9, -9)], [(9, 7), (14, 8), (11, 14), (6, 17), (8, 12)], [(17, -8), (21, -3), (20, 3), (18, 1)]),       # a wall of air pushed on: bowed, broken in two, a second one before it
    light=([(-3, -1), (9, -4), (30, -5), (15, 0), (26, 3), (8, 3)], [(4, -6), (9, -13), (8, -5)], [(3, 5), (6, 11), (8, 5)]),      # a long needle through it, split at its end
    empty=([(6, 0), (15, -5), (27, -4), (21, 0), (25, 5), (14, 3)], [(-2, -7), (-7, -14), (-3, -20), (1, -15), (5, -17), (2, -9)], [(-6, 2), (-13, 1), (-17, 6), (-12, 6), (-13, 10), (-7, 6)], [(3, 7), (4, 13), (10, 17), (9, 12), (13, 11)]),      # struck from four sides: a blunt wedge each side, none as long as another
    low=([(-4, 8), (8, 7), (15, -2), (16, -15), (10, -5), (4, 2)], [(18, 2), (22, -5), (21, 5), (15, 9)]),      # a hook that rises
    wide=([(-3, -5), (13, -9), (11, -4), (27, -6), (13, 3), (14, -1), (-1, 1)], [(2, 5), (14, 7), (6, 9)]),    # a flat bolt
    one=([(-2, -9), (9, -14), (19, -7), (20, 2), (14, -5), (7, -8)], [(3, 9), (-8, 13), (-17, 6), (-18, -2), (-12, 5), (-5, 8)]),      # two bows that chase each other
    pull=([(2, -15), (22, 0), (13, 1), (6, -6)], [(12, 5), (19, 4), (3, 16), (7, 8)], [(-3, -8), (7, 0), (-2, 7), (1, 0)]),      # an arrow's head, its lower half broken off
    fourth=([(-5, -14), (3, -17), (4, 10), (0, 17), (-3, 6)], [(7, -9), (12, -11), (9, 6), (6, 9)], [(-9, -6), (-7, 8), (-12, 4)]),      # a post driven down
    stomp=([(-7, 1), (-13, -7), (-27, -8), (-19, -3), (-24, 1), (-13, 3)], [(7, 1), (15, -9), (31, -5), (20, -2), (22, 3), (12, 4)], [(9, 7), (20, 8), (13, 11)]),      # from above: flat, out to both sides
    up=([(-6, 6), (-3, -7), (3, -26), (4, -9), (8, 4), (1, 1)], [(10, 2), (13, -13), (15, 0)], [(-10, 3), (-11, -9), (-7, 0)]),      # three spikes that stand up
)
def burst(name, level, k, size=1.0, ang=0):         # k its age: small, whole, torn, last shreds; {} when it is over
    if k > 4: return {}
    g = (.72, 1, 1.08, 1.14, 1.18)[k] * size; a = math.radians(ang); u, v = math.cos(a), math.sin(a); out = {}; T = HIT[level]
    for i, L in enumerate(BURST[name]):
        px = poly([((x * u - y * v) * g, (x * v + y * u) * g) for x, y in L], lambda x, y: 'W')
        px = {p: T[2] if (p[0] + 1, p[1] + 1) not in px else T[0] if (p[0] - 1, p[1]) in px and (p[0], p[1] + 1) in px and k < 3 else T[1] for p in px}
        if k > 1: px = {p: c for p, c in px.items() if soft(p[0] * .8 + 40, p[1] * .8 + i * 9, 5) > (0, 0, .34, .5, .62)[k]}
        out.update(ink(px) if k < 3 else px)
    return out
def wedges(L, tones, grow=1, at=(0, 0)):            # the blow pressed out of the foe: each wedge narrow where it was hit, broad and broken at its end. L: (angle, from, to, breadth)
    out = {}
    for i, (a, r0, r1, b) in enumerate(L):
        a = math.radians(a); u, v = math.cos(a), math.sin(a); r1 = r0 + (r1 - r0) * grow; f = lambda r, o: (at[0] + u * r - v * o, at[1] + v * r + u * o); m = r0 + (r1 - r0) * .6
        out.update(ink(poly([f(r0, -.9), f(r0 + (r1 - r0) * .5, -b * .3), f(r1 * (.95, .8, 1)[i % 3], -b / 2), f(r1 * (.8, .92, .84)[i % 3], -b * .08), f(r1 * (.86, 1, .9)[i % 3], b / 2), f(r0 + (r1 - r0) * .5, b * .25), f(r0, .9)], lambda x, y: tones[0] if math.hypot(x - at[0], y - at[1]) < m and abs(v * (x - at[0]) * -1 + u * (y - at[1])) < b * .3 else tones[1] if math.hypot(x - at[0], y - at[1]) < m + (r1 - r0) * .22 else tones[2])))
    return out
def slab(w, h, lean, seed=1):                       # a plate of turf broken out and stood up, its earth side to us: jagged grass edge on top, never level
    R = random.Random(seed); n = max(3, round(w / 3)); top = []; tilt = lean * .5
    for i in range(n + 1): top.append((-w / 2 + lean + w * i / n, -h - tilt * (i / n - .5) * -2 + R.uniform(-1.6, 1.6) + (-1.8 if i == n else .6 if i == 0 else 0)))
    P_ = [(-w / 2 + 1, 2), (-w / 2 + lean * .5 - .5, -h * .5), *top, (w / 2 + lean * .5 - .6, -h * .5), (w / 2 - 1, 2)]; f = R.uniform(-.15, .2) * w
    def tone(x, y):
        m = lean * min(1.2, max(0, -y / h)); i = min(n - 1, max(0, int((x - lean + w / 2) / w * n))); k = (x - top[i][0]) / (top[i + 1][0] - top[i][0]); t = top[i][1] + (top[i + 1][1] - top[i][1]) * k
        if y < t + 1.6: return 'g'
        if y < t + 2.8: return 'g'
        return 'k' if abs(x - m - f - y * .3) < .6 and t + 5 < y < t + h * .5 else 'u' if x - m < f + y * .3 else 'w'
    return ink(poly(P_, tone))
def clod(r, seed=1): return ink({(x, y): 'g' if y < -r * .3 else 'u' if x + y < 0 else 'w' for x in range(-6, 7) for y in range(-6, 7) if abs(x) * .8 + abs(y) + soft(x + seed * 5, y + seed, seed) * 1.6 < r})
def crack(seed=1, reach=18, forks=2, way=0, side=1, back=.35):      # the land broken from 0: one jagged stem each way, the forks of it to one side only, flat as the ground lies
    R = random.Random(seed); px = {}
    def run(x, y, a, L, w, d):
        L0 = L; z = 1
        while L > 0:
            s = min(L, R.uniform(4, 7)); b = a + z * R.uniform(12, 34); z = -z; nx, ny = x + math.cos(math.radians(b)) * s, y + math.sin(math.radians(b)) * s * .5
            for i in range(int(s * 2) + 1):
                X, Y = round(x + (nx - x) * i / s / 2), round(y + (ny - y) * i / s / 2); px[X, Y] = 'k'
                if w and L > L0 * .4 and px.get((X, Y + 1)) != 'k': px[X, Y + 1] = 'w'
            x, y = nx, ny; L -= s
            if d and L > L0 * .15: d -= 1; run(x, y, a + side * R.uniform(48, 70), L0 * R.uniform(.35, .55), 0, 0)
    run(0, 0, way, reach, 1, forks); run(0, 0, way + 180 - side * 20, reach * back, 1, 0); return px
def dent(rx, ry, seed=1, deep=.45):                 # broken ground, not a hole: the far wall dark, earth lying in it, a ragged edge
    px = {}
    for x in range(-round(rx) - 3, round(rx) + 4):
        for y in range(-round(ry) - 2, round(ry) + 3):
            d = math.hypot(x / rx, y / ry) + (soft(x + seed * 9, y * 2 + seed, seed) - .5) * .5
            if d < 1: px[x, y] = 'k' if y < -ry * deep and d < .95 else 'u' if soft(x * 1.2 + 3, y * 2 + seed * 5, 2) > .58 and y > -ry * .2 else 'w'
            elif d < 1.16: px[x, y] = 'g'
    return px
def sunk(level, m):                                 # how deep he stands: (what lies under his feet, the lip of turf over his shoes). m: the drawn man
    a, b = {}, {}
    if level == 1: return {(round(f[0]) + x, y): 'g' for f in m.footat for x in range(-4, 5) for y in (0, 1)}, {}
    for n, f in enumerate(m.footat):
        x = round(f[0]); a.update(move(dent((7, 10)[level == 3], (2.6, 3.4)[level == 3], 2 + n * 3), x, 1))
        if level == 3 and n: a = over((crack(5, 17, 2), x + 5, 2), a)
        if level == 3 and not n: a = over((crack(8, 13, 1, 180, -1), x - 6, 2), a)
        b.update({(x + i, 1 - (soft(x + i, n, 7) > .5)): 'g' for i in range(-5, 6)} if level == 2 else {(x + i, 1 + j): 'u' if j else 'g' for i in range(-7, 8) for j in (0, 1) if soft(x + i, n, 7) > .35 - j * .2})
    return a, b
def over(*L):                                       # px dicts (or (px, x, y)) one over the other
    out = {}
    for q in L: out.update(move(*q) if isinstance(q, tuple) else q)
    return out
LYING = {1: '......bbbb....y..\n...bbbbnnnnnn.yy.\n.bbnnynnynnnnnn..\nbbnnynnynnynnnnk.\nbnnnnynnynnynnnkk\nnnnnnnnnnnnnnnnkk\n.nnnnnnnnkkkkkkk.', 2: '..ypn......ypn.\n.yppnyyyyyyppnk\nyppnppppppppnnk\nypnnpWnnpWnnnnk\nypnnpnnnpnnnnnk\nyppnnnnnnnnppnk\n.pnnkkkkkkkpnk.\nyppnk......kk..\nypnnnk........y\n.ypWnnk........\n..yppnnk.......\n....nnk........'}      # as they lie: the bag sunk flat, its lace open; the iron still shut round nothing, its other half hanging from the hinge, the rivet broken
def fallen(level, small=False): return ink(half(-14, 76, 8.6 if not small else 6.6, 2)) if level == 3 else ink(stamp(LYING[level], (0, 0), {1: 4, 2: 0}[level]))
def down(level, seed=1, small=False, k=1):         # a load where he threw it: a third in the turf, before the plates of turf it broke out. k: how far they are up
    q = .75 if small else 1; r = {1: 9, 2: 10, 3: 14}[level] * q; L = fallen(level); low = max(y for _, y in L); top = min(y for _, y in L); cut = round((low - top) * .24)
    L = {(x, y - low + cut): c for (x, y), c in L.items() if y - low + cut <= 1 + (soft(x + 9, seed, 4) > .5)}; lip = {(x, y): 'g' for x in range(-round(r * .7), round(r * .7)) for y in (2, 3) if soft(x + 4, y, seed) > .5}
    H = {1: ((11, 11, 2, 7),), 2: ((9, 8, -4, -8), (13, 15, 4, 5)), 3: ((11, 12, -5, -13), (13, 15, 6, 14), (15, 22, 2, 3))}[level]; up = [(slab(w * q, max(2, h * q * k), l * q, seed + i), x * q + 3, -3) for i, (w, h, l, x) in enumerate(H)]
    return over((crack(seed + 2, {1: 12, 2: 24, 3: 36}[level] * q, {1: 0, 2: 1, 3: 2}[level], 12), r * .7, 1), dent(r, r * .36, seed), *up, L, lip)
def land(level, k):                                 # a load comes down: k 0 it strikes, 1 the turf stands up, 2 it lies there and the turf has sunk back
    if k == 0: L = fallen(level); return over(shade_(11), move(L, 0, -max(y for _, y in L)), wedges(((205, 12, 23, 9), (-28, 12, 26, 10)), HIT[level], at=(0, -2)))
    out = down(level, 1, k=1 if k == 1 else .45)
    return over(out, *[(clod(r, i), x, y) for i, (r, x, y) in enumerate(((4, -15, -20), (4.6, 17, -30), (3.2, 3, -36), (3, 26, -14))[:level + 1])]) if k == 1 else out
def shade_(r): return {(a, b): 'g' for a in range(-r, r + 1) for b in range(-2, 4) if (a / r) ** 2 + ((b - .5) / 2.8) ** 2 <= 1}
def motes(level, t=0):                              # what always comes off him: 1 crumbs of the seam at his wrists, 2 rim knocks on rim, 3 the ground jumps
    if level == 1: return {(-19, 4 - t): 'o', (-15, 5 - t): 'u', (20, -3 - t): 'o', (23, -1 - t): 'u'}
    if level == 2: return over(*[{(x, y): 'W', (x + a, y + 1): 'p', (x + 2 * a, y + 2): 'n'} for x, y, a in ((23, -20, 1), (-24, -9, -1), (-20, -4, -1))])
    return over(crack(5, 17, 2), *[(ink({(0, 0): 'y', (1, 0): 'y', (2, 0): 'b', (1, 1): 'n', (2, 1): 'n'}), x, y) for x, y in ((-13, -9), (20, -6))], (clod(3, 2), 2, -5))
def hop(L, seed=1, h=1.0):                          # the ground shakes: tufts leap off it, each at its own height, its hole under it. L: x places
    out = {}; R = random.Random(seed)
    for i, x in enumerate(L): u = round(h * R.uniform(3, 9)); y = R.randrange(-2, 4); out.update({(x + a, y): 'w' for a in range(-2, 3)}); out.update(move(clod(R.uniform(2.6, 4), seed + i), x, y - u))
    return out
