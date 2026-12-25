# carve.py: flat planes (polygons in cell px) -> parts files. tones A light B mid C dark D deep, mapped a set
from PIL import Image, ImageDraw
import os
HERE = os.path.dirname(os.path.abspath(__file__)); W, H = 64, 48
def fill(pts):
    im = Image.new('1', (W, H)); d = ImageDraw.Draw(im)
    d.polygon(pts, fill=1, outline=1) if len(pts) > 2 else d.line(pts, fill=1)
    return {(x, y) for x in range(W) for y in range(H) if im.getpixel((x, y))}
def path(pts):
    im = Image.new('1', (W, H)); ImageDraw.Draw(im).line(pts, fill=1)
    return {(x, y) for x in range(W) for y in range(H) if im.getpixel((x, y))}
DOWN = {'A': 'B', 'B': 'C', 'C': 'D'}
class Part:
    def __init__(s, fig, name, on=None, move='still', z=0, ink='lrtb', cover=0):
        s.fig, s.name, s.on, s.move, s.z, s.ink, s.cover, s.g, s.free = fig, name, on, move, z, ink, cover, {}, set()
        fig.parts.append(s)
    def poly(s, c, *pts):
        for q in fill(list(pts)): s.g[q] = c
        return s
    def on_(s, c, *pts):            # a plane: only where the part already is
        for q in fill(list(pts)):
            if q in s.g: s.g[q] = c
        return s
    def line(s, c, *pts):
        for q in path(list(pts)):
            if q in s.g: s.g[q] = c
        return s
    def rows(s, x, y, *rows):       # '.' leaves, '_' bites out
        for j, r in enumerate(rows):
            for i, c in enumerate(r):
                if c == '_': s.g.pop((x + i, y + j), None)
                elif c != '.': s.g[(x + i, y + j)] = c
        return s
    def down(s, n):
        s.g = {(x, y + n): c for (x, y), c in s.g.items()}; return s
    def noink(s, *box):
        x0, y0, x1, y1 = box; s.free |= {(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)}; return s
    def mir(s, name, on=None, shade=True, move=None, z=None):
        p = Part(s.fig, name, on or s.on, move or s.move, s.z if z is None else z, s.ink.translate(str.maketrans('lr', 'rl')), s.cover)
        p.g = {(63 - x, y): (DOWN.get(c, c) if shade else c) for (x, y), c in s.g.items()}
        p.free = {(63 - x, y) for x, y in s.free}; return p
class Fig:
    def __init__(s, tones): s.parts, s.tones, s.beats, s.lights = [], tones, {}, {}
    def part(s, *a, **k): return Part(s, *a, **k)
    def save(s, name):
        t = [f'beat {k} {v}' for k, v in s.beats.items()] + [f'light {k} {v}' for k, v in s.lights.items()]
        for p in s.parts:
            g = {q: s.tones.get(c, c) for q, c in p.g.items()}
            for (x, y) in p.g:
                for d, (a, b) in dict(l=(-1, 0), r=(1, 0), t=(0, -1), b=(0, 1)).items():
                    q = (x + a, y + b)
                    if d in p.ink and q not in p.g and q not in p.free and 0 <= q[0] < W and 0 <= q[1] < H: g[q] = 'k'
            xs = [q[0] for q in g]; ys = [q[1] for q in g]
            t.append(f'part {p.name} at {min(xs)} {min(ys)}' + (f' on {p.on}' if p.on else '') + f' move {p.move} z {p.z} cover {p.cover}')
            t += [''.join(g.get((x, y), '.') for x in range(min(xs), max(xs) + 1)) for y in range(min(ys), max(ys) + 1)]
        os.makedirs(HERE + '/parts', exist_ok=True); open(f'{HERE}/parts/{name}.txt', 'w').write('\n'.join(t) + '\n')
GRIND = '0,0 0,0 0,-1 0,-1 0,-1 0,0 0,0 0,0'
