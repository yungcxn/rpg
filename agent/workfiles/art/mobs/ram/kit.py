# kit.py: figures out of tapered tubes and polygons on whole px, parts laid back to front, each with its own ink edge
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from stage import *
def spline(pts, n=10):
    p = [pts[0]] + list(pts) + [pts[-1]]; out = []
    for i in range(1, len(p) - 2):
        for k in range(n):
            t = k / n
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
                             for a, b, c, d in zip(p[i - 1], p[i], p[i + 1], p[i + 2])))
    return out + [tuple(pts[-1])]
def tube(*pts, smooth=True):
    out = set(); q = spline(pts) if smooth and len(pts) > 2 else [tuple(a + (b - a) * k / 24 for a, b in zip(u, v))
                                                                 for u, v in zip(pts, pts[1:]) for k in range(25)]
    for x, y, r in q:
        for i in range(math.floor(x - r), math.ceil(x + r) + 1):
            for j in range(math.floor(y - r), math.ceil(y + r) + 1):
                if (i + .5 - x) ** 2 + (j + .5 - y) ** 2 <= r * r: out.add((i, j))
    return {(x, y) for x, y in out if len({(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)} & out) > 1}
def poly(*pts, at=(0, 0), turn=0):
    a = math.radians(turn); c, s = math.cos(a), math.sin(a)
    p = [(at[0] + x * c - y * s, at[1] + x * s + y * c) for x, y in pts]; out = set()
    for i in range(math.floor(min(x for x, _ in p)), math.ceil(max(x for x, _ in p)) + 1):
        for j in range(math.floor(min(y for _, y in p)), math.ceil(max(y for _, y in p)) + 1):
            x, y, hit = i + .5, j + .5, False
            for (x0, y0), (x1, y1) in zip(p, p[1:] + p[:1]):
                if (y0 > y) != (y1 > y) and x < (x1 - x0) * (y - y0) / (y1 - y0) + x0: hit = not hit
            if hit: out.add((i, j))
    return out
def on(at, turn, x, y):
    a = math.radians(turn); return at[0] + x * math.cos(a) - y * math.sin(a), at[1] + x * math.sin(a) + y * math.cos(a)
def near(px):
    return {(x + a, y + b) for x, y in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))} - set(px)
class Fig:
    def __init__(s): s.px = {}
    def part(s, shape, tone, edge=True):        # edge: an ink line where it lies over what is already there
        if edge:
            for q in near(shape):
                if q in s.px: s.px[q] = 'k'
        for q in shape: s.px[q] = tone
        return s
    def mark(s, shape, tone):                   # colour on what is there, never outside, never over ink
        for q in shape:
            if s.px.get(q, 'k') != 'k': s.px[q] = tone
        return s
    def dots(s, tone, *at):
        for q in at: s.px[math.floor(q[0]), math.floor(q[1])] = tone
        return s
    def solid(s, shape, lo, mid, hi, d=2, up=None, edge=True):   # light from the upper left, shade at the lower right
        up = d if up is None else up; s.part(shape, mid, edge)
        for x, y in shape:
            if (x + d, y + d) not in shape or (x, y + d) not in shape: s.px[x, y] = lo
            elif (x - up, y - up) not in shape and (x, y - up) not in shape: s.px[x, y] = hi
        return s
    def cell(s): return Cell({q: c for q, c in ink(s.px).items() if q[1] < 0})
def sheet(script, figs, gap=6, up=60):          # player, ink shapes, then the colour ones
    d = os.path.dirname(os.path.abspath(script)); row = [('p', player('idle', 'down'))] + figs
    w = lambda c: (min(x for x, _ in c.px), max(x for x, _ in c.px))
    W = sum(w(c)[1] - w(c)[0] + 1 + gap for _, c in row) + gap; s = Scene(W + 1, up); s.frame(); x = gap
    for kind, c in row:
        lo, hi = w(c); s.put(c.flat() if kind == 'ink' else c, x - lo, up - 6); x += hi - lo + 1 + gap
    s._close(); im = s.frames[0]; im.save(f'{d}/silhouette.png'); im.resize((im.width * 4, im.height * 4), 0).save(f'{d}/silhouette_look.png'); print(im.size)
def mix(a, b, t):                               # two poses of one build, blended
    if isinstance(a, dict): return {k: mix(a[k], b[k], t) for k in a}
    if isinstance(a, (tuple, list)): return type(a)(mix(p, q, t) for p, q in zip(a, b))
    return a + (b - a) * t
def shift(a, dx, dy, keys):                     # a copy with some parts moved
    return {k: move(v, dx, dy) if k in keys else v for k, v in a.items()}
def move(v, dx, dy): return (v[0] + dx, v[1] + dy, *v[2:]) if isinstance(v[0], (int, float)) else [move(q, dx, dy) for q in v]
def out(t): return 1 - (1 - t) ** 3
def into(t): return t ** 3
def both(t): return t * t * (3 - 2 * t)
def write_cells(path, named):
    with open(path, 'w') as f:
        for name, c in named:
            xs = [x for x, _ in c.px]; ys = [y for _, y in c.px]; x0, y0 = min(xs), min(ys)
            f.write(f'cell {name} at {-x0} {-y0} noink\n')
            for y in range(y0, max(ys) + 1): f.write(''.join(c.px.get((x, y), '.') for x in range(x0, max(xs) + 1)) + '\n')
def contact(script, cells, name, k=6, cols=6, bg=RGB['l']):    # every distinct cell large, for the eye
    d = '/tmp/mobs_look'; os.makedirs(d, exist_ok=True)
    W = max(max(x for x, _ in c.px) - min(x for x, _ in c.px) for c in cells) + 4; H = max(max(y for _, y in c.px) - min(y for _, y in c.px) for c in cells) + 4
    im = Image.new('RGB', (W * min(cols, len(cells)), H * -(-len(cells) // cols)), bg)
    for i, c in enumerate(cells):
        x0 = min(x for x, _ in c.px); y1 = max(y for _, y in c.px)
        for (x, y), t in c.px.items(): im.putpixel((i % cols * W + 2 + x - x0, i // cols * H + H - 2 + y - y1), RGB[t])
    im.resize((im.width * k, im.height * k), 0).save(f'{d}/{name}.png'); print(f'{d}/{name}.png', im.size)

# effects: every one a function of its age, drawn shapes with an ink edge
def seg(f, a, b): return max(0, min(1, (f - a) / (b - a)))
def under(px, tone='r', low='w'): return {q: low if (q[0], q[1] + 1) not in px and (q[0], q[1] - 1) in px else tone for q in px}
def drop(vx, vy, k=8):                                  # a streak 2 px thick, tapering against its flight, no ink round it
    v = math.hypot(vx, vy) or 1; L = k * min(1.15, .55 + v * .2); n = int(L * 3); px = set()
    for i in range(n + 1):
        t = i / n; x, y = -vx / v * L * t, -vy / v * L * t; px |= {(math.floor(x + a), math.floor(y + b)) for a in (0, 1) for b in (0, 1)} if t < .55 else {(math.floor(x + .5), math.floor(y + .5))}
    return Cell(under(px))
FLECK = (((-1, 0), (-.5, -.8), (.1, -.35), (.45, -1), (1, -.2), (.5, .1), (.2, .8), (-.4, .35)), ((-1, .2), (-.3, -.3), (.2, -1), (.4, -.2), (1, .1), (.3, .5), (-.2, 1)), ((-1, -.4), (-.1, -.6), (.4, -.1), (1, -.5), (.6, .5), (0, .3), (-.6, .8)))
def fleck(i, w, way=1): return Cell(under({(round(q[0]), round(q[1])) for q in poly(*[(way * x * w, y * max(1.7, w * .42)) for x, y in FLECK[i % 3]])}))
CLOD = (((-2.4, -.6), (-.4, -2.6), (2.2, -1.8), (2.6, .8), (.4, 1.8), (-1.8, 1.2)), ((-3, .4), (-1.4, -1.8), (1.8, -1.6), (2.6, 1), (-1, 1.6)), ((-1.6, -2), (1.4, -2.2), (2.2, .6), (.2, 2.4), (-2.2, .8)))
def clod(i, size=1.7):
    p = poly(*[(x * size / 1.7, y * size / 1.7) for x, y in CLOD[i % 3]]); top = min(y for _, y in p)
    return Cell(ink({(x, y): 'u' if y <= top + (size > 2.2) else 'w' for x, y in p}))
def chip(i): return Cell(ink({q: 's' if (i + q[0]) % 4 else 'o' for q in (((0, 0), (1, 0), (2, 0), (3, 0), (1, -1), (2, -1)), ((0, 0), (1, 0), (1, -1), (2, -1), (2, -2), (3, -2)), ((0, 0), (0, -1), (1, -1), (0, -2), (1, -2), (1, -3)), ((0, -2), (0, -1), (1, -1), (1, 0), (2, 0), (2, 1)))[i % 4]}))
class Spray:                                           # thrown bits that fly, fall and stay a while as splats
    def __init__(s): s.bits = []
    def add(s, t, x, y, h, vx, vh, kind='blood', size=1.7, stay=40, depth=0): s.bits.append((t, x, y, h, vx, vh, kind, size, stay, depth))
    def burst(s, t, x, y, h, n, way, kind='blood', power=3, size=1.7, stay=40, seed=1):
        for i in range(n):
            r = math.sin((i + 1) * 12.9898 + seed * 78.233) * 43758.5453; r -= math.floor(r); q = (i + .5) / n
            s.add(t + i * 5 // n, x + way * 2 * (i % 3), y, h, way * power * (.2 + 1.1 * r), power * (.25 + .95 * q), kind, size * (.65 + .55 * ((i * 3 % 5) / 4)), stay, round((((i * 5) % 7) / 6 - .5) * 11))
    def draw(s, sc, f, g=.42):
        for i, (t, x, y, h, vx, vh, kind, size, stay, dep) in enumerate(s.bits):
            a = f - t
            if a < 0: continue
            land = (vh + math.sqrt(vh * vh + 2 * g * h)) / g
            if a < land:
                H = h + vh * a - g * a * a / 2; c = drop(vx, -(vh - g * a), size * 4.4).recolour({'r': 'W', 'w': 'y'} if kind == 'water' else {}) if kind in ('blood', 'water') else chip(i + int(a) // 3) if kind == 'chip' else clod(i + int(a) // 3, size)
                sc.put(c, x + vx * a, y + dep, lift=H, shadow=False, z=2)
            elif a < land + stay:
                k = 1 - max(0, a - land - stay + 10) / 10; X = x + vx * land
                if kind == 'blood': sc.flat(fleck(i, size * 2.5 * min(1, .6 + (a - land) * .2), 1 if vx > 0 else -1), X, y + dep)
                elif k > .4: sc.flat(chip(i * 2) if kind == 'chip' else clod(i, size), X, y + dep)
def pool(w, seed=0):                                   # lies on the ground, one flat sheet, its rim ragged; grows with w
    px = set()
    for x in range(-int(w * 3), int(w * 3) + 1):
        for y in range(-int(w * 1.3) - 1, int(w * 1.3) + 2):
            a = math.atan2(y / .4, x + .001); r = w * 1.9 * (1 + .16 * math.sin(3 * a + 1 + seed) + .11 * math.sin(5 * a + 2.3) + .09 * math.sin(11 * a + seed))
            if math.hypot(x, y / .4) <= r: px.add((x, y))
    return Cell(under({q for q in px if len({(q[0] + 1, q[1]), (q[0] - 1, q[1]), (q[0], q[1] + 1), (q[0], q[1] - 1)} & px) > 1}))
def crack(a, size=1, way=1):                           # the blow itself: splinters that burst, stretch and thin out
    f = {}; R = (7, 14, 17, 19)[a] * size; r0 = (0, 2, 8, 14)[a] * size; w = (3.4, 3.2, 2, 1.2)[a] * size
    for i, ang in enumerate((-100, -62, -24, 14, 48, 86, 130, 168, 208, 236)):
        L = R * (1 if i % 2 else .68); c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang)) * .85
        for q in poly((c * r0 - s * w, s * r0 + c * w), (c * L, s * L), (c * r0 + s * w, s * r0 - c * w)): f[q] = 'W' if a < 3 else 'y'
    if a < 2:
        for q in tube((-2 * size, 0, 3 * size), (2 * size, 0, 3 * size)): f[q] = 'W'
    return Cell(ink(f), True)
def sheet_of_turf(a, way, size=1):                     # a jagged sheet torn up to one side, 0..7
    k = (.45, .85, 1, 1, .9, .7, .45, .2)[min(a, 7)] * size; far = (.5, .8, 1, 1.15, 1.25, 1.3, 1.35, 1.35)[min(a, 7)] * size
    p = [(0, 0), (2, -5 * k), (6 * far, -8 * k), (7 * far, -13 * k), (11 * far, -10 * k), (15 * far, -15 * k), (16 * far, -8 * k), (22 * far, -8 * k), (17 * far, -3 * k), (19 * far, 0)]
    b = poly(*[(way * x, y) for x, y in p])
    return Cell(ink({q: 'u' if (q[0], q[1] - 3) not in b else 'w' for q in b}))

def sword(deg, L=17):                                  # held at 0,0; 0 points right, 90 up
    c, k = math.cos(math.radians(deg)), -math.sin(math.radians(deg)); nx, ny = -k, c
    b = poly((c * 3 + nx * 1.6, k * 3 + ny * 1.6), (c * (L - 3) + nx * 1.4, k * (L - 3) + ny * 1.4), (c * L, k * L), (c * (L - 3) - nx * 1.4, k * (L - 3) - ny * 1.4), (c * 3 - nx * 1.6, k * 3 - ny * 1.6))
    f = {q: 'W' for q in b}
    for q in b:
        if (q[0], q[1] + 1) not in b: f[q] = 'y'
    for q in tube((c * 2 + nx * 2.6, k * 2 + ny * 2.6, .8), (c * 2 - nx * 2.6, k * 2 - ny * 2.6, .8), smooth=False): f[q] = 's'
    return Cell(ink(f))
def spin(cell, quarter):                               # turned on its middle by quarters, feet row kept
    px = cell.px
    for _ in range(quarter % 4): px = {(-y, x): c for (x, y), c in px.items()}
    xs = [x for x, _ in px]; ys = [y for _, y in px]; dx = (min(xs) + max(xs)) // 2; dy = max(ys)
    return Cell({(x - dx, y - dy): c for (x, y), c in px.items()})
def disc(x, y, r): return {(i, j) for i in range(math.floor(x - r), math.ceil(x + r) + 1) for j in range(math.floor(y - r), math.ceil(y + r) + 1) if (i + .5 - x) ** 2 + (j + .5 - y) ** 2 <= r * r}
def dust(lumps, way=1):                                # billows, each round and clear of the ground; an old one is eaten from behind. (x, h, age, up)
    px = {}
    for i, (x, h, age, up) in enumerate(lumps):
        R = h * .6; cy = -R * .75 - up; g = {}; turn = way * age * .045 + i * 1.3; e = max(0, min(1, (age - 9) / 17)); n = 5 if R > 5 else 3
        L = sorted(((.58 * math.cos(turn + j * 2 * math.pi / n), .5 * math.sin(turn + j * 2 * math.pi / n), (.46, .36, .42, .33, .4)[j]) for j in range(n)), key=lambda l: l[1]) + [(-.08, -.08, .55)]
        for a, b, r in L:                               # a lobe: its own shade where it turns from the light
            q, w = (x + a * R, cy + b * R), max(1.3, r * R); body = disc(*q, w); lit = disc(q[0] - w * .28, q[1] - w * .34, w * 1.02)
            for p in body: g[p] = 's' if p in lit or w < 2 else 'u'
        for p in list(g):                               # one light over the whole billow: no shade in its upper left
            if (p[0] - x) + (p[1] - cy) < -R * .35: g[p] = 's'
        if e:
            for p in disc(x - way * R * (1.9 - 1.5 * e), cy + R * (.9 - .7 * e), R * (.5 + .75 * e)): g.pop(p, None)
        g = {p: c for p, c in g.items() if p[1] < 2 and len({(p[0] + 1, p[1]), (p[0] - 1, p[1]), (p[0], p[1] + 1), (p[0], p[1] - 1)} & g.keys()) > 1}
        for p in near(g):
            if p in px: px[p] = 'u'
        px |= g
    return Cell(px)
class Dust:                                            # what a runner raises: a puff a step, each bigger than the last; big by the way it ran
    def __init__(s, at, t0, t1, y, k=.23, step=4, surge=0, gone=22, z=-2, front=3): s.front = front; s.at, s.t0, s.t1, s.y, s.k, s.step, s.surge, s.gone, s.z = at, t0, t1, y, k, step, surge, gone, z
    def draw(s, sc, f):                                 # at(t): where its heels are; surge: how far the cloud rolls on over the clash
        L = []; x0, x1 = s.at(s.t0), s.at(s.t1); way = 1 if x1 > x0 else -1; big = 4 + s.k * abs(x1 - x0); n = max(1, (s.t1 - s.t0) // s.step); a = f - s.t1
        for i in range(n + 1):
            t = s.t0 + i * s.step
            if t <= f: x = s.at(t); L.append([x, (3 + s.k * abs(x - x0)) * (1.12, .84, 1)[i % 3], f - t, i])
        for j in range(3 if s.surge else 0):
            if a >= 5 + 2 * j: L.append([x1 + way * s.surge * (j + 1) / 3 * out(seg(a, 5 + 2 * j, 13 + 2 * j)), big * (1.05, .9, .7)[j], a - 5 - 2 * j, n + 1 + j])
        q = ([], [])
        for x, h, age, i in L:
            d = seg(a, 3 + i * 1.1, s.gone + i * 1.1) if i <= n else seg(a, 10, 21); h *= min(1, .5 + age * .17) * (1 - d ** 1.5)
            if h >= 3: q[i > n].append((x - way * h * .8 + way * 6 * d, h, age, 7 * d + (age * .12 if age > 6 else 0)))
        for l, z in zip(q, (s.z, s.front)):
            if l: sc.put(dust(l, way), 0, s.y, z=z, shadow=False)
def lean(c, k): return Cell({(x + round(-y * k), y): v for (x, y), v in c.px.items()})
