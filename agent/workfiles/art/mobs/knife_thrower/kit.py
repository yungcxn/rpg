# kit.py: a figure out of parts, each with its own ink, back to front; 0,0 is between the feet, y up is minus
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from stage import *
from PIL import ImageDraw
class Fig:
    def __init__(s): s.px = {}
    def add(s, px, line=True):
        if line: s.px.update({p: 'k' for p in ink(px) if p not in px})
        s.px.update(px); return s
    def poly(s, c, *pts, line=True):
        im = Image.new('1', (128, 128)); ImageDraw.Draw(im).polygon([(x + 64, y + 90) for x, y in pts], 1, 1)
        q = im.load(); return s.add({(x - 64, y - 90): c for x in range(128) for y in range(128) if q[x, y]}, line)
    def limb(s, c, *pts, w=3, line=True):
        px = {}; o = (w - 1) // 2
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = max(abs(x1 - x0), abs(y1 - y0), 1)
            for i in range(n + 1):
                x, y = round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)
                for a in range(w):
                    for b in range(w): px[x + a - o, y + b - o] = c
        return s.add(px, line)
    def lit(s, tones, px, line=True):     # light mid dark: the light from the upper left
        l, m, d = tones; out = {}
        for x, y in px:
            up = (x - 1, y) not in px or (x, y - 1) not in px; low = (x + 1, y) not in px or (x, y + 1) not in px
            out[x, y] = l if up and not low else d if low and not up else m
        return s.add(out, line)
    def form(s, tones, *pts, line=True): return s.lit(tones, Fig().poly('k', *pts, line=False).px, line)
    def bar(s, tones, *pts, w=3, line=True): return s.lit(tones, Fig().limb('k', *pts, w=w, line=False).px, line)
    def grid(s, x, y, rows, line=True):
        return s.add({(x + i, y + j): c for j, r in enumerate(rows.split()) for i, c in enumerate(r) if c != '.'}, line)
    def knife(s, x, y, deg, n=10, haft=5):   # the wine handle in the hand x, y, then n px of blade toward deg (90 is up)
        a = math.radians(deg); dx, dy = math.cos(a), -math.sin(a); px = {}
        side = (0, 1) if abs(dx) > abs(dy) else (1, 0)
        for i in range(haft + n):
            p = round(x + dx * i), round(y + dy * i); q = p[0] + side[0], p[1] + side[1]
            if i < haft: px[p], px[q] = 'u' if i > 1 else 'w', 'w'
            else:
                px[p] = 'W'
                if i < haft + n * .7: px[q] = 'y'
        return s.add(px)
    def cell(s): return Cell(dict(s.px))
def noise(*q): v = math.sin(sum(a * b for a, b in zip(q, (12.9898, 78.233, 37.719)))) * 43758.5453; return v - math.floor(v)
def blood(s, f, t, x, y, ground, way, n=6, seed=1, power=1, z=2):   # a hit at frame t: streaks that arc along the blow and land as torn flecks
    if f < t: return
    for i in range(n):
        a, b, c = noise(i, seed, 1), noise(i, seed, 2), noise(i, seed, 3)
        vx, vy = way * power * (1.4 + 3.4 * (i + a) / n), -power * (.5 + 1.9 * b); floor = ground - 2 + round(6 * c); long = 3 + round(5 * noise(i, seed, 4)); g = .42; k = f - t + 1
        land = (-vy + math.sqrt(vy * vy + 2 * g * max(1, floor - y))) / g
        if k >= land:
            w = 3 + int(4 * noise(i, seed, 5)); X = x + vx * land; px = {(j, 0): 'r' for j in range(w)}
            px |= {(j + (way < 0), 1): 'w' for j in range(1, w - 1)}; px[-1 if way > 0 else w, 1] = 'r'
            if w > 4: px[2, -1] = px[3, -1] = 'r'
            s.flat(Cell(px), X - w / 2, floor); continue
        px = {}; X, Y, u = x + vx * k, y + vy * k + g * k * k / 2, vy + g * k; d = math.hypot(vx, u)
        for j in range(min(long, 1 + int(d * k))):
            p = round(-vx / d * j), round(-u / d * j)
            if j < long * .6: px[p[0], p[1] + 1] = 'w' if j else 'r'
            px[p] = 'r'
        h = ground - round(Y); s.put(Cell({(a, b - h): c for (a, b), c in px.items()}), X, ground, shadow=False, z=z)
def pool(s, f, t, x, y, wide=13, over=26, seed=3):     # a death: one flat pool, a torn rim, that grows
    if f < t: return
    k = min(1, (f - t + 2) / over); r = wide * (1 - (1 - k) ** 2); px = set()
    for a in range(-wide - 6, wide + 7):
        for b in range(-9, 10):
            q = math.atan2(b * 2.6, a); w = 1 + .1 * math.sin(2 * q + seed) + .14 * math.sin(5 * q + seed * 2) + .11 * math.sin(9 * q + seed)
            if math.hypot(a, b * 2.6) < r * w: px.add((a, b))
    s.flat(Cell({(a, b): 'w' if (a, b + 1) not in px and abs(a) < r * .85 else 'r' for a, b in px}), x, y)
def dump(script, figs, note):        # {name: Fig} -> cells.txt
    out = [f'# {note}']
    for name, f in figs.items():
        xs = [p[0] for p in f.px]; ys = [p[1] for p in f.px]; x0, y0 = min(xs), min(ys)
        out.append(f'cell {name} at {-x0} {-y0} noink')
        out += [''.join(f.px.get((x, y), '.') for x in range(x0, max(xs) + 1)) for y in range(y0, max(ys) + 1)]
    open(os.path.join(os.path.dirname(os.path.abspath(script)), 'cells.txt'), 'w').write('\n'.join(out) + '\n')
def look(path, pairs, w, h, k=6, step=40, cols=8):   # cells side by side on grass
    s = Scene(w, h); s.frame()
    for i, c in enumerate(pairs): s.put(c, step // 2 + i % cols * step, (i // cols + 1) * 44 - 4)
    s._close(); s.frames[0].resize((w * k, h * k), 0).save(path)
def sheet(script, w, h, rows):   # rows: [(feet y, [(cell, x)])]
    s = Scene(w, h); s.frame()
    for y, row in rows:
        for c, x in row: s.put(c, x, y, shadow=False)
    s._close(); d = os.path.dirname(os.path.abspath(script)); im = s.frames[0]
    im.save(f'{d}/silhouette.png'); im.resize((w * 4, h * 4), 0).save(f'{d}/silhouette_look.png')
