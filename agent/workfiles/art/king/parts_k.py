# parts_k.py: helpers for the sets k, l, DK_k, DK_l: cloth in long folds, strokes that taper, polygons, small effects
from kingkit import *
from PIL import ImageDraw
def swing(fr, t, amp, lag=.9, idle=.5, turns=1, phase=0.):      # how far a row at v (0 root, 1 hem) hangs sideways: walking twice a stride pair, standing one slow breath
    if fr.act == 'walk': return lambda v: amp * v * math.sin(2 * math.pi * (t / 6 + phase) - lag * 2 * v)
    return lambda v: amp * idle * v * math.sin(2 * math.pi * (turns * t / N + phase) - lag * 2 * v)
def span(keys, bob=0, sw=None, back=None):                       # keys (y, left, right) top to hem -> [(y, l, r, v)]; the upper part goes with the bob
    ks = [(y + (bob if y < -5 else 0), l, r) for y, l, r in keys]; y0, y1 = ks[0][0], ks[-1][0]; out = []
    for (a, l, r), (b, m, s) in zip(ks, ks[1:]):
        for y in range(a, b + (b == y1)):
            k = (y - a) / (b - a); v = (y - y0) / (y1 - y0); d = (sw(v) if sw else 0) + (back(v) if back else 0); out.append((y, round(l + (m - l) * k + d), round(r + (s - r) * k + d), v))
    return out
def cloth(sp, folds, arc=0, bands=(), cut=None):                 # folds (u at the top, u at the hem, letter): each begins there; bands (rows above the hem, thick, letters across); arc: the hem hangs lower in the middle
    px = {}; end = sp[-1][0]
    for y, l, r, v in sp:
        for x in range(l, r + 1):
            u = (x - l + .5) / (r - l + 1); w = y + arc * (2 * u - 1) ** 2
            if w > end + .5 or (cut and w > end - cut(u)): continue
            c = folds[0][2]
            for a, b, q in folds:
                if u >= a + (b - a) * v: c = q
            for up, thick, pat in bands:
                k = end - w
                if up - thick < k <= up: c = pat[min(len(pat) - 1, int(u * len(pat)))]
            px[x, y] = c
    return px
def ink4(px, c='k'):
    o = {(x + a, y + b): c for x, y in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + a, y + b) not in px}; o.update(px); return o
def fill(o):                                                     # close holes of a px or two inside with ink
    for _ in range(2):
        add = {(x + 1, y): 'k' for x, y in o if (x + 1, y) not in o and (x + 2, y) in o and (x + 1, y - 1) in o and (x + 1, y + 1) in o}; o.update(add)
    return o
def poly(pts):                                                   # the px inside a polygon
    im = Image.new('1', (100, 100)); ImageDraw.Draw(im).polygon([(round(x + 50), round(y + 70)) for x, y in pts], fill=1); p = im.load()
    return {(x - 50, y - 70) for x in range(100) for y in range(100) if p[x, y]}
def curve(pts, n=30):                                            # a smooth line through the points (Catmull-Rom)
    P = [pts[0], *pts, pts[-1]]; out = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]
        for j in range(n):
            s = j / n; out.append(tuple(.5 * (2 * b[m] + (c[m] - a[m]) * s + (2 * a[m] - 5 * b[m] + 4 * c[m] - d[m]) * s * s + (3 * b[m] - a[m] - 3 * c[m] + d[m]) * s ** 3) for m in (0, 1)))
    return out + [pts[-1]]
def stroke(pts, w0, w1, tones='sou', n=30, tone=None):           # a tapering limb: tones from the lit side (upper left) to the dark
    L = curve(pts, n); px = {}; m = len(L) - 1
    for i, (x, y) in enumerate(L):
        k = i / m; w = w0 + (w1 - w0) * k; r = w / 2
        for a in range(math.floor(x - r), math.ceil(x + r) + 1):
            for b in range(math.floor(y - r), math.ceil(y + r) + 1):
                if math.hypot(a - x, b - y) <= max(.5, r):
                    q = ((a - x) * .8 + (b - y) * .6) / max(.5, r); px[a, b] = tone(k, q, a, b) if tone else tones[max(0, min(len(tones) - 1, int((q + 1) / 2 * len(tones))))]
    return px
def put(*ds):
    o = {}
    for d in ds: o.update(d)
    return o
def hang(grid, x0, y1): g = grid.split(); return rows(x0, y1 - len(g) + 1, grid)      # a grid by its lowest row
def glint(px, t, on='so', at=0, wide=2, turns=1, slope=1):       # a light that runs once over the metal: px whose diagonal is lit now
    xs = [x + slope * y for (x, y), c in px.items() if c in on]
    if not xs: return {}
    a, b = min(xs), max(xs); k = ((t * turns / N + at) % 1) * 1.8; m = a + (b - a) * k
    return {(x, y): 'W' for (x, y), c in px.items() if c in on and 0 <= x + slope * y - m < wide}
SPARK = ('.s.|sWo|.uu', '.s.|sWs|ouo|.w.', '.s|so|ou|w.', '.o|ou|w.', 'u.|.w')
def spark(x, y, age, pics=SPARK):                                # age 0..1: born, rising, dying: a drawn cluster
    return rows(round(x), round(y), pics[min(len(pics) - 1, int(age * len(pics)))].replace('|', ' '))
def sparks(t, spots, life=12, rise=11, drift=2, pics=SPARK):     # spots (x, y, birth): each lives `life` of the 24 steps
    o = {}
    for i, (x, y, b) in enumerate(spots):
        k = ((t - b) % N) / life
        if k < 1: o.update(spark(x + drift * math.sin(k * 4 + i), y - rise * k ** .8, k, pics))
    return o
TUFTS = ((-15, 1), (-11, 4), (-5, 6), (3, 5), (9, 4), (13, 0), (-13, -3), (12, -4), (-19, 3), (17, 3))
def shine(t, fr, tufts=TUFTS, c='l'):                            # his light on the grass: blades that catch it, some brighter, some out
    o = {}
    for i, (x, y) in enumerate(tufts):
        k = math.sin(2 * math.pi * (t / N * (2 if fr.act == 'walk' else 1) + i * .37))
        if k > -.55: o.update(rows(x - 2, y - 1, ('.%s... %s.%s.. ..%s%s.' if k > .3 else '..... %s.%s.. .....').replace('%s', c)))
    return o
def finish(q, src=None):                                         # ink wherever a colour would touch the grass, and in every hole of one px
    p = {**q.behind, **q.body, **q.front}; N4 = ((1, 0), (-1, 0), (0, 1), (0, -1)); add = {}
    for (x, y), c in p.items():
        for a, b in N4:
            n = (x + a, y + b)
            if n in p: continue
            if c != 'k' or all((n[0] + e, n[1] + f) in p for e, f in N4): add[n] = 'k'
    p.update(add)
    for x, y in list(p):
        n = (x + 1, y)
        if n not in p and all((n[0] + e, n[1] + f) in p for e, f in N4): add[n] = 'k'; p[n] = 'k'
    q.behind = {**q.behind, **add}; return q
def inside(px): return {q: c for q, c in px.items() if -CX < q[0] < W - CX - 1 and -FEET < q[1] < H - FEET - 1}
def trail(fr, t, marks, life=5):                                 # marks (birth in the 6 steps of the walk, px dict by age 0..1 -> dict): they stay on the ground while he goes on
    if fr.act != 'walk': return {}
    vx, vy = SPEED[fr.dir]; o = {}
    for b, f in marks:
        a = (t - b) % 6
        if a < life: o.update(move(f(a / life), round(-vx * a), round(-vy * a)))
    return inside(o)
def flip(px, tones=None): return mirror(swap(px, *tones) if tones else px)
