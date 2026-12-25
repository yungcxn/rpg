"""free.py: the stage of round four: any dragon, level 1 included, drawn by its own file free/<set>.py, no kit body behind it. Everything is a function of the frame t, 0 to 143, and loops.
a set: from free import *, then
  body(px, q)      draws him into px {(x, y): letter}, feet at y 0, up is minus, x 0 his middle, the side view looks right; parts back to front with lay()
  under(put, q)    optional, what lies behind or below him; over(put, q) optional, what flies before him: put(px, x, y, up=0), x y on the ground round his feet, up its height; flat(..) the same, on the ground under all
  lift(q)          optional, px he hangs over the ground; shadow(q) optional, half the width of his shadow
q: lv 1 2 3, side True or False, t the frame, b h breath of trunk and head (0 or 1 px), a slow one; s 1 (a place for a mirror sign). colours: the palette's letters k ink w wine u umber r red o orange s sand W white b dark blue grey n grey blue y pale grey c sky l g green
shapes: crv tube poly rim lay plates grid scutes mirror; time: ease(t, a, b) 0 to 1 smooth, snap(t, a, b) fast then slow, heavy(t, a, b) slow then fast, bump(t, a, b, c, d) up a..b, down c..d, wave(t, n, at) a sine n times a loop
things: fly(age, vx, vu, g, up) a thrown thing -> x, up, landed for how many frames; bits(q, births, life, draw) ; smoke(..) ; flame(..)
run: python3 free.py <set> film            all 144 frames -> scratch/dragon/round5/<set>/glance.png (1 2 3 side by side, front above, side below) and numbers
     python3 free.py <set> look <frames 3,9 or 0:144:12> [cols] [lv,view or x,y,w,h]   -> look.png enlarged, drawn fresh, no film needed; lv,view: 3,side
     python3 free.py <set> sheet            -> sheet.png: rest and widest frame of each level in black at 1x and 3x and in colour, with sizes and what levels share
     python3 free.py black <set>[@t or @t1,t2,t3] ..   -> black.png: sets under each other as outlines at rest, or each level at its own frame (one set alone: into its folder)"""
import importlib, math, os, random, sys, types
os.environ.setdefault('OPENBLAS_NUM_THREADS', '1'); sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, *['..'] * 4)); sys.path[:0] = [HERE, os.path.join(HERE, 'free'), os.path.join(HERE, '..', 'mobs')]
if __name__ == '__main__': sys.modules['free'] = sys.modules['__main__']
from PIL import Image
import stage
from stage import Cell, Scene, RGB
W, H, LOOP = 240, 178, 144; XS = {1: 36, 2: 108, 3: 192}; ROWS = {False: 76, True: 158}
OUT = lambda name: f'{ROOT}/agent/scratch/dragon/round5/{name}'
def clamp(v): return max(0., min(1., v))
def ease(t, a, b): v = clamp((t - a) / (b - a)); return v * v * (3 - 2 * v)
def snap(t, a, b): return 1 - (1 - clamp((t - a) / (b - a))) ** 3
def heavy(t, a, b): return clamp((t - a) / (b - a)) ** 2.4
def bump(t, a, b, c, d): return ease(t, a, b) - ease(t, c, d)
def wave(t, n=1, at=0.): return math.sin(2 * math.pi * (t * n / LOOP + at))
def mix(a, b, k): return tuple(mix(p, q, k) for p, q in zip(a, b)) if isinstance(a, (tuple, list)) else a + (b - a) * k
def noise(x, y, seed=0): v = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0xffffffff; v = (v ^ (v >> 13)) * 1274126177 & 0xffffffff; return ((v ^ (v >> 16)) & 1023) / 1023
def soft(x, y, seed=0): a, b = x / 3, y / 3; i, j = math.floor(a), math.floor(b); u, v = a - i, b - j; return mix(mix(noise(i, j, seed), noise(i + 1, j, seed), u), mix(noise(i, j + 1, seed), noise(i + 1, j + 1, seed), u), v)
def crv(P, n=14):
    """a smooth curve through rows of numbers, places first -> rows"""
    P = [P[0]] + list(P) + [P[-1]]; o = []
    for a, b, c, d in zip(P, P[1:], P[2:], P[3:]):
        for j in range(n): t = j / n; o.append(tuple(.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t + (3 * q - p - 3 * r + s) * t ** 3) for p, q, r, s in zip(a, b, c, d)))
    return o + [tuple(P[-1])]
def tube(P, tone='rw', at=-.25, n=14, raw=False):
    """rows (x, y, radius) -> px; tone lit and dark, at: how far round the light reaches, -1 all lit"""
    C = P if raw else crv(P, n); o = {}
    for x in range(math.floor(min(c[0] - c[2] for c in C)), math.ceil(max(c[0] + c[2] for c in C)) + 1):
        for y in range(math.floor(min(c[1] - c[2] for c in C)), math.ceil(max(c[1] + c[2] for c in C)) + 1):
            d, a, b, r = min((math.hypot(x - a, y - b) / max(r, .3), a, b, max(r, .3)) for a, b, r in C)
            if d <= 1: o[x, y] = tone[0] if (-(x - a) * .55 - (y - b) * .83) / r >= at else tone[1]
    return o
def poly(P, tone='r', smooth=False):
    P = crv(list(P) + [P[0]], 6) if smooth else P; o = {}
    for y in range(math.floor(min(p[1] for p in P)), math.ceil(max(p[1] for p in P)) + 1):
        for x in range(math.floor(min(p[0] for p in P)), math.ceil(max(p[0] for p in P)) + 1):
            c = False
            for (a, b), (d, e) in zip(P, P[1:] + P[:1]):
                if (b > y + .01) != (e > y + .01) and x + .01 < (d - a) * (y + .01 - b) / (e - b) + a: c = not c
            if c: o[x, y] = tone
    return o
def rim(o, dark, x=1, y=1, own=None):
    """the edge that looks away from the light, x y px deep"""
    return {q: dark if (own is None or c in own) and (q[0] + x, q[1] + y) not in o else c for q, c in o.items()}
def lay(px, *parts, ink='k'):
    """parts as one mass, closed in ink over what lies there"""
    o = {}; [o.update(p) for p in parts]
    if ink:
        for x, y in o:
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if q not in o: px[q] = ink
    px.update(o)
def plates(px, C, cuts, tone='rw', at=-.25, step=1.0):
    """a row of plates along the curve C (rows of x y radius), each lying over the next one: cuts are places along it 0 to 1; step: px a plate stands out at its hind end"""
    n = len(C) - 1
    for a, b in list(zip(cuts, cuts[1:]))[::-1]:
        i, j = round(a * n), round(b * n); lay(px, tube([(x, y, r + step * k / max(1, j - i)) for k, (x, y, r) in enumerate(C[i:j + 1])], tone, at, raw=True))
def grid(px, rows, x, y, flip=False):
    for j, r in enumerate(rows.strip('\n').split('\n')):
        for i, c in enumerate(r):
            if c not in '. ': px[x + (-i if flip else i), y + j] = c
def scutes(px, C, first, last, n, long, high, side=1, seam=.5):
    """n pointed plates on the back of the curve C from first to last (0 to 1 of its way), each leans to the tip, over the one before; long, high: px of the first and the last; seam: how far its hind edge runs down the flank"""
    way = [0]; [way.append(way[-1] + math.hypot(q[0] - p[0], q[1] - p[1])) for p, q in zip(C, C[1:])]
    for j in range(n):
        t = j / max(1, n - 1); at = (first + (last - first) * t) * way[-1]; i = min(range(len(C)), key=lambda i: abs(way[i] - at)); x, y, r = C[i]; (x0, y0, _), (x1, y1, _) = C[max(0, i - 3)], C[min(len(C) - 1, i + 3)]; d = math.hypot(x1 - x0, y1 - y0) or 1; tx, ty = (x1 - x0) / d, (y1 - y0) / d; nx, ny = ty * side, -tx * side
        l, h = (u + (v - u) * t for u, v in (long, high)); q = lambda a, o: (x + tx * a + nx * o, y + ty * a + ny * o); o = poly([q(-l * .5, r - 1), q(-l * .2, r + h * .55), q(l * .7, r + h), q(l * .35, r - 1)], 'r'); lay(px, {k: 'w' if (k[0] - x) * tx + (k[1] - y) * ty > l * .28 and (k[0] - x) * nx + (k[1] - y) * ny < r + h * .75 else c for k, c in o.items()})
        for m in range(round(r * 2)):
            u = r - m * .5; k = q(l * .35 - (r - u) * .35, u); k = round(k[0]), round(k[1])
            if u > r - r * 2 * seam and px.get(k) in ('r', 'k'): px[k] = 'w' if m > 2 else 'k'
def mirror(px, half, x, y):
    """a head from the front: its left half, the right one is turned away from the light"""
    for j, r in enumerate(half.strip('\n').split('\n')):
        n = len(r)
        for i, c in enumerate(r):
            if c in '. ': continue
            px[x - n + i, y + j] = {'2': 'r', '3': 'r', '4': 'w'}.get(c, c); px[x + n - 1 - i, y + j] = {'2': 'w', '3': 'w', '4': 'w'}.get(c, c)
def close(px, small=5):                              # bits of ground shut in between two parts are ink, only wide gaps stay open
    out, todo = set(), [(-60, -70)]
    while todo:
        p = todo.pop()
        if p in out or p in px or not (-61 < p[0] < 61 and -71 < p[1] < 3): continue
        out.add(p); todo += [(p[0] + 1, p[1]), (p[0] - 1, p[1]), (p[0], p[1] + 1), (p[0], p[1] - 1)]
    left = {(x, y) for x in range(-60, 61) for y in range(-70, 2)} - out - set(px)
    while left:
        hole, todo = set(), [left.pop()]
        while todo:
            x, y = p = todo.pop(); hole.add(p)
            for e in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if e in left: left.discard(e); todo.append(e)
        if len(hole) < small: px.update(dict.fromkeys(hole, 'k'))
def fly(age, vx, vu, g=.16, up=0.):
    """thrown from the height up: -> x, height, frames since it lies (0 in the air)"""
    land = (vu + math.sqrt(max(0, vu * vu + 2 * g * up))) / g; a = min(age, land); return vx * a, max(0, up + vu * a - g * a * a / 2), max(0, age - land)
def bits(q, births, life, draw):
    """births [(frame, seed) ..]; draw(age, seed) is called for each that lives now, over the loop's end too"""
    for at, seed in births:
        age = (q.t - at) % LOOP
        if age < life: draw(age, seed)
def smoke(put, q, at, x, y, up, r, ramp='WWyyb', life=26, vx=0., vu=.4, grow=1.3, seed=0):
    """one ball of smoke born at frame at: lit from upper left, torn open from its thin side; ramp light to dark"""
    age = (q.t - at) % LOOP
    if age >= life: return
    go = (1 - .9 ** age) / .1; rise = (1 - .95 ** age) / .05; k = age / life; r = r * (.45 + .55 * min(1, age / 3)) * (1 + (grow - 1) * k); px = {}; R = math.ceil(r) + 1; n = len(ramp)
    for i in range(-R, R + 1):
        for j in range(-R, R + 1):
            d = math.hypot(i, j * 1.15) / r + (soft(i + seed, j + seed * 3, seed) - .5) * .55
            if d > 1 or soft(i + 40 + seed, j - age // 3, 5) < (k - .35) * 1.55: continue
            l = (i * .5 + j * .85) / r + d * .35 + k * .8 - .1; px[i, j] = ramp[max(0, min(n - 1, int(max(0, (l + .8) / 1.9) ** 1.45 * n)))]
    if px: put(px, x + vx * go, y, up + vu * rise)
def flame(t, high, wide, seed=0, lean=0., tones='rosW', beats=8):
    """one tongue of fire, its root at 0, 0: licks and sways, sheds a lick from its tip; tones outside to core. a start, shape your own where the fire is the point"""
    o = {}; a = 2 * math.pi * (t * beats / LOOP + noise(seed, 3)); mid = lambda v: lean * v * v + math.sin(a - v * 3.4) * wide * .3 * v; half = lambda v: wide / 2 * math.sin(math.pi * min(1, .3 + .7 * v)) ** .8 * (1 + .22 * math.sin(a * 2 - v * 7 + seed)) if 0 <= v <= 1 else 0
    tall = high * (1 + .12 * math.sin(a * 2 + seed))
    for j in range(0, round(tall) + 1):
        for i in range(-round(wide + abs(lean)) - 2, round(wide + abs(lean)) + 3):
            for n, c in enumerate(tones):
                k = 1 - n * .24; v = j / max(1, tall * k * (1 if n < 2 else .9))
                if v <= 1 and abs(i - mid(j / max(1, tall))) <= half(v) * k: o[i, -j] = c
    p = (t * beats / LOOP + noise(seed, 3)) % 1
    if high > 7 and p < .55: x, y = mid(1) + lean * p * .5, tall + 1 + p * high * .5; [o.setdefault((round(x) + i, -round(y) - j), tones[1] if p < .3 else tones[0]) for i, j in (((0, 0), (1, 0), (0, 1), (0, 2)) if p < .35 else ((0, 0), (0, 1)))]
    return o
def look_at(lv, side, t): b = wave(t, 3); return types.SimpleNamespace(lv=lv, side=side, t=t, b=int(b > .1), h=int(wave(t, 3, -.09) > .1), s=1)
def drawn(m, q):
    px = {}; m.body(px, q)
    for p in [p for p in px if p[1] > 1]: del px[p]
    close(px); return px
def picture(m, t, only=None):
    sc = Scene(W, H, False, 9); sc.frame()
    for side in (False, True):
        for lv in (1, 2, 3):
            if only and only != (lv, side): continue
            q = look_at(lv, side, t); X, Y = XS[lv], ROWS[side]; up = m.lift(q) if hasattr(m, 'lift') else 0; px = drawn(m, q); low = [p[0] for p in px if p[1] > -6] or [0]; r = m.shadow(q) if hasattr(m, 'shadow') else (max(low) - min(low)) / 2 + 1; mid = 0 if hasattr(m, 'shadow') else (max(low) + min(low)) / 2
            sc.flat(Cell({(x, y): 'g' for x in range(-40, 41) for y in range(-3, 5) if ((x - mid) / r) ** 2 + ((y - .5) / 3.4) ** 2 <= 1}), X, Y)
            z = [0]; put = lambda px, x, y, up=0: sc.put(Cell({k: v for k, v in px.items()}, True), X + x, Y + y, lift=up, shadow=False, z=z[0] - round(y))
            if hasattr(m, 'flat'): m.flat(lambda px, x, y, up=0: sc.flat(Cell(px), X + x, Y + y - up), q)
            z[0] = -3; m.under(put, q) if hasattr(m, 'under') else 0
            sc.put(Cell(px, True), X, Y, lift=up, shadow=False); z[0] = 3; m.over(put, q) if hasattr(m, 'over') else 0
    sc._close(); return sc.frames[-1]
def load(name):
    """a set, or one look of it: detail-paws is free/detail.py after its choose('paws')"""
    name, _, look = name.partition('-'); m = importlib.import_module(name); look and m.choose(look); return m
def _one(job): name, t = job; return picture(load(name), t)
def _size(job):
    name, lv, side, t = job; m = load(name); q = look_at(lv, side, t); px = drawn(m, q); xs, ys = zip(*px); return max(xs) - min(xs) + 1, 1 - min(ys), px if t == 0 else None, t
def shared(p, q):
    best = max(((a, b) for a in range(-3, 4) for b in range(-3, 4)), key=lambda d: len(set(p) & {(x + d[0], y + d[1]) for x, y in q})); q = {(x + best[0], y + best[1]): c for (x, y), c in q.items()}; u = set(p) | set(q); return len(set(p) & set(q)) / len(u), sum(p.get(k) != q.get(k) for k in u) / len(u)
def tile(o, px, x, y, k, black=False):
    for (a, b), c in px.items(): o.paste((0, 0, 0) if black else RGB[c][:3], (x + a * k, y + b * k, x + a * k + k, y + b * k + k))
def main(a):
    from multiprocessing import get_context
    if a[0] == 'black':
        o = Image.new('RGB', (6 * 60 * 3, 48 * 3 * len(a[1:])), RGB['l'][:3])
        for j, n in enumerate(a[1:]):
            n, _, at = n.partition('@'); m = load(n); at = [int(v) for v in at.split(',')] if at else [0]
            for i in range(6): tile(o, drawn(m, look_at(i % 3 + 1, i > 2, at[i % 3 % len(at)])), i * 180 + 90, j * 144 + 138, 3, True)
        p = OUT('black.png') if len(a) > 2 else f"{OUT(n)}/black{'_at' if at != [0] else ''}.png"; os.makedirs(os.path.dirname(p), exist_ok=True); o.save(p); print(p); return
    name, what = a[0], a[1]; d = OUT(name); os.makedirs(d, exist_ok=True); pool = get_context('fork').Pool(int(os.environ.get('N', 3)))
    if what == 'film':
        fr = pool.map(_one, [(name, t) for t in range(LOOP)], 6); o = Image.new('RGB', (W * LOOP, H)); [o.paste(f.convert('RGB'), (i * W, 0)) for i, f in enumerate(fr)]; pal = Image.new('P', (1, 1)); pal.putpalette([v for q in RGB.values() for v in q[:3]]); o.quantize(palette=pal, dither=0).save(f'{d}/glance.png')
        gap = lambda p, q: sum(x != y for x, y in zip(p.convert('RGB').get_flattened_data() if hasattr(p, 'get_flattened_data') else p.convert('RGB').getdata(), q.convert('RGB').get_flattened_data() if hasattr(q, 'get_flattened_data') else q.convert('RGB').getdata())); steps = [gap(fr[i - 1], fr[i]) for i in range(LOOP)]
        print(f'{d}/glance.png; loop end to start {steps[0]} px changed, the median step {sorted(steps)[LOOP // 2]}, the biggest {max(steps)} at {steps.index(max(steps))}')
    if what == 'look':
        F = [t for t in range(*map(int, a[2].split(':')))] if ':' in a[2] else [int(t) for t in a[2].split(',')]; cols = int(a[3]) if len(a) > 3 else 4; c = a[4].split(',') if len(a) > 4 else []; box = (0, 0, W, H)
        if len(c) == 2: lv, side = int(c[0]), c[1] == 'side'; X, Y = XS[lv], ROWS[side]; box = (max(0, X - 46), max(0, Y - 62), min(W, X + 46), min(H, Y + 10))
        elif c: x, y, w, h = map(int, c); box = (x, y, x + w, y + h)
        fr = [f.convert('RGB').crop(box) for f in pool.map(_one, [(name, t) for t in F], 1)]; w, h = fr[0].size; k = max(1, 1560 // (cols * (w + 1))); o = Image.new('RGB', (cols * (w + 1), -(-len(fr) // cols) * (h + 1)), (255, 0, 255)); [o.paste(f, (i % cols * (w + 1), i // cols * (h + 1))) for i, f in enumerate(fr)]; o.resize((o.width * k, o.height * k), 0).save(f'{d}/look.png'); print(f'{d}/look.png {len(fr)} frames at {k}x')
    if what == 'sheet':
        o = Image.new('RGB', (6 * 90 * 3, 3 * 64 * 3 + 64), RGB['l'][:3]); rest = {}
        for i in range(6):
            lv, side = i % 3 + 1, i > 2; got = pool.map(_size, [(name, lv, side, t) for t in range(0, LOOP, 3)], 4); px = got[0][2]; rest[side, lv] = px; big = max(got, key=lambda g: g[0] * g[1]); wide = drawn(load(name), look_at(lv, side, big[3])); X = i * 270 + 135
            tile(o, px, X, 180, 3); tile(o, px, X, 372, 3, True); tile(o, wide, X, 564, 3); tile(o, px, X, 630, 1, True); n = max(1, len(px)); print(f"{'side' if side else 'front'} {lv}: rest {got[0][0]}x{got[0][1]}, biggest {big[0]}x{big[1]} at {big[3]}, red {sum(c == 'r' for c in px.values()) / n:.2f} wine {sum(c == 'w' for c in px.values()) / n:.2f} ink {sum(c == 'k' for c in px.values()) / n:.2f}, lone px {sum(all(px.get((x + a, y + b)) != c for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1))) for (x, y), c in px.items())}")
        for side in (False, True): print('side ' if side else 'front', '  '.join('%d-%d outline %.2f changed %.2f' % (p, q, *shared(rest[side, p], rest[side, q])) for p, q in ((1, 2), (2, 3), (1, 3))))
        o.save(f'{d}/sheet.png'); print(f'{d}/sheet.png')
if __name__ == '__main__': main(sys.argv[1:])
