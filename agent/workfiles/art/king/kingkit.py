# kingkit.py: the king's body sets, drawn over the player's own idle and walk frames, four sides, three levels (brief: agent/scratch/king/brief.txt)
# a set is a file set_<letter>.py: NAME, LINE (a sentence), LEVELS (three short texts), dress(fr, level, t) -> Look. light sets are small letters, dark ones DK_<letter>
#   fr: the player's frame: fr.px {(x, y): letter} (0,0 between his feet, x right, y down, so up is minus), fr.part, fr.head (x0, x1, top, chin), fr.neck, fr.dir
#       down | up | right | left, fr.act idle | walk, fr.i (idle 0..1, walk 0..5: the head is 1 px higher in 2 and 5), fr.bob that lift (0 or -1)
#   t: 0..23, a step is 100 ms; everything has to loop after 24 (the walk is 4 strides, idle 3 breaths)
#   Look(behind, body, front, glow, ground): px dicts drawn in that order, ground first; all but glow and ground must carry their own ink against the grass
# python3 kingkit.py <set> look [scale]     levels 1 2 3 across, down right up left below, standing then walking -> scratch/king/<set>/look.png
# python3 kingkit.py <set> film <level> <idle|walk> [scale]   four sides, 12 frames across -> film.png
# python3 kingkit.py <set> check            faults and numbers          python3 kingkit.py <set> build   strips for the page
# python3 kingkit.py all <flat|rest> <sets..>    every set side by side -> scratch/king/all_flat.png, all_rest.png
import functools, importlib, math, os, random, sys
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, *['..'] * 4)); OUT = f'{ROOT}/agent/scratch/king'
sys.path[:0] = [HERE, os.path.join(HERE, '..', 'player', 'levels')]
os.chdir(ROOT)
import him
sys.path.insert(0, HERE)                                                             # him puts the pirate's folder first, it has set_a.py too
from him import Look, RGB, Image, ink
DIRS = ('down', 'right', 'up', 'left'); N = 24; W, H, CX, FEET = 80, 72, 40, 50     # the cell; his feet at 40, 50: 50 px above him, 21 below for a train
SPEED = dict(down=(0, 6), up=(0, -6), right=(16 / 3, 0), left=(-16 / 3, 0))          # how far he walks a step of t: what he leaves on the ground drifts the other way
GRASS = Image.open(f'{HERE}/../bodies-tools/grass.png').convert('RGB')
class Look(him.Look):
    def __init__(s, body, behind=None, front=None, glow=None, ground=None): super().__init__(body, behind, front, glow); s.ground = ground or {}
@functools.lru_cache(maxsize=None)
def _frame(act, d, i):
    f = him.frame(act, d, i); f.bob = -1 if act == 'walk' and i in (2, 5) else 0; return f
def at(act, d, t): return _frame(act, d, (t // 4) % 2 if act == 'idle' else t % 6)
def rows(x0, y0, text): return {(x0 + x, y0 + y): c for y, r in enumerate(text.split()) for x, c in enumerate(r) if c != '.'}     # a grid of letters, '.' is clear, its upper left at x0, y0
def move(px, dx, dy): return {(x + dx, y + dy): c for (x, y), c in px.items()}
def mirror(px): return {(-1 - x, y): c for (x, y), c in px.items()}                   # right to left
def swap(px, a, b): return {p: b[a.index(c)] if c in a else c for p, c in px.items()} # recolour: swap(px, 'rw', 'bn')
def headpx(fr): return {p: c for p, c in fr.px.items() if p[1] <= fr.head[3] and fr.part[p] in ('hair', 'face', 'ink')}
def sway(px, by):                                                                    # shift each row sideways by by(y): cloth that swings, whole rows stay whole
    return {(x + round(by(y)), y): c for (x, y), c in px.items()}
def wave(t, turns=1, phase=0.): return math.sin(2 * math.pi * (turns * t / N + phase))  # a whole number of turns loops
def paint(px, t, act, d, ground=True):
    im = Image.new('RGB', (W, H)); vx, vy = SPEED[d] if act == 'walk' else (0, 0); ox, oy = round(vx * t), round(vy * t)
    g, p = GRASS.load(), im.load()
    for x in range(W):
        for y in range(H): p[x, y] = g[(x + ox) % 64, (y + oy) % 48]
    def lay(q):
        for (x, y), c in q.items():
            if c != '.' and 0 <= x + CX < W and 0 <= y + FEET < H: p[x + CX, y + FEET] = RGB[c]
    lay({(x, y): 'n' for x in range(-7, 8) for y in range(-1, 3) if (x / 7.5) ** 2 + ((y - .5) / 2) ** 2 <= 1 and (x + y) % 2}); lay(px.ground); lay(px.behind); lay(px.body); lay(px.front); lay(px.glow); return im
def look(m, act, d, level, t): return m.dress(at(act, d, t), level, t)
def load(s): return importlib.import_module('set_' + s)
def big(im, k): return im.resize((im.width * k, im.height * k), 0)
def flat(q): return {**q.behind, **q.body, **q.front}
def check(s):
    m = load(s); bad = {}; say = lambda k, *a: bad.setdefault(k, []).append(' '.join(map(str, a)))
    first = {}
    for d in DIRS:
        for act in ('idle', 'walk'):
            for level in (1, 2, 3):
                pics = []
                for t in range(N):
                    fr = at(act, d, t); q = look(m, act, d, level, t); p = flat(q); w = f'{act} {d} {level} t{t}'; pics.append((p, q.glow, q.ground))
                    for x, y in (*p, *q.glow, *q.ground):
                        if not (-CX < x < W - CX - 1 and -FEET < y < H - FEET - 1): say('past the cell', w, x, y); break
                    if any(c not in RGB for c in (*p.values(), *q.glow.values(), *q.ground.values())): say('a letter outside the 16', w)
                    naked = [(x, y) for (x, y), c in p.items() if c != 'k' and fr.px.get((x, y)) != c and any((x + a, y + b) not in p for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
                    if naked: say('no ink towards the grass', w, naked[:4])
                    hole = [(x, y) for x in range(-20, 21) for y in range(-40, 3) if (x, y) not in p and all((x + a, y + b) in p for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
                    if hole: say('hole of 1 px', w, hole[:4])
                    todo = set(p); isl = []
                    while todo:
                        st = [todo.pop()]; n = 1
                        while st:
                            x, y = st.pop()
                            for a in (-1, 0, 1):
                                for b in (-1, 0, 1):
                                    if (x + a, y + b) in todo: todo.remove((x + a, y + b)); st.append((x + a, y + b)); n += 1
                        isl.append(n)
                    if len(isl) > 1 and not getattr(m, 'FLOATS', False): say('a part floats free', w, sorted(isl)[:-1])
                    if t == 0 and act == 'idle': first[d, level] = p
                step = [sum(pics[t][0].get(k) != pics[(t + 1) % N][0].get(k) for k in set(pics[t][0]) | set(pics[(t + 1) % N][0])) for t in range(N)]
                if not any(step): say('nothing moves', act, d, level)
                if max(step) > .75 * len(pics[0][0]) : say(f'{max(step)} of {len(pics[0][0])} px change in one step', act, d, level)
    for d in DIRS:
        def cmp(p, q): u = set(p) | set(q); return len(set(p) & set(q)) / len(u), sum(p.get(k) != q.get(k) for k in u) / len(u)
        n = [len(first[d, l]) for l in (1, 2, 3)]; c = {(a, b): cmp(first[d, a], first[d, b]) for a, b in ((1, 2), (2, 3), (1, 3))}
        print(f'{d:5}', *[f'{a}-{b} outline {o:.2f} changed {k:.2f} |' for (a, b), (o, k) in c.items()], 'px', n, 'high', [-min(y for _, y in first[d, l]) for l in (1, 2, 3)])
        for (a, b), (o, k) in c.items():
            if (a, b) != (1, 3) and (o > .90 or k < .33): say('a level step too small', d, a, b, f'{o:.2f} {k:.2f}')
        if n[2] > (1.5 if s.startswith('DK') else 1.35) * n[0]: say('grew', d, n)
    for k, v in bad.items(): print('FAULT', k, len(v), '|', *v[:3], sep=' ; ')
    print(s, sum(map(len, bad.values())), 'faults')
def main():
    s, what, *r = sys.argv[1:]
    if s == 'all':
        o = Image.new('RGB', (12 * (W - 22), len(r) * (H - 12)))
        for y, k in enumerate(r):
            m = load(k)
            for x, (d, l) in enumerate((d, l) for d in DIRS for l in (1, 2, 3)):
                q = look(m, 'idle', d, l, 6); im = paint(q, 0, 'idle', d)
                if what == 'flat': im = paint(Look({p: 'k' for p in flat(q)}), 0, 'idle', d)
                o.paste(im.crop((11, 6, W - 11, H - 6)), (x * (W - 22), y * (H - 12)))
        big(o, 2).save(f'{OUT}/all_{what}.png'); return print(f'{OUT}/all_{what}.png')
    m = load(s); D = f'{OUT}/{s}'; os.makedirs(D, exist_ok=True)
    if what == 'check': check(s)
    elif what == 'look':
        k = int(r[0]) if r else 6; o = Image.new('RGB', (54 * 6, 58 * 4))
        for y, d in enumerate(DIRS):
            for x, (act, l) in enumerate((a, l) for a in ('idle', 'walk') for l in (1, 2, 3)): o.paste(paint(look(m, act, d, l, 1), 1, act, d).crop((13, 8, 67, 66)), (x * 54, y * 58))
        big(o, k).save(f'{D}/look.png'); print(f'{D}/look.png')
    elif what == 'film':
        l, act = int(r[0]), r[1]; k = int(r[2]) if len(r) > 2 else 3; ts = range(0, N, 2) if act == 'idle' else range(12); o = Image.new('RGB', (54 * 12, 58 * 4))
        for y, d in enumerate(DIRS):
            for x, t in enumerate(ts): o.paste(paint(look(m, act, d, l, t), t, act, d).crop((13, 8, 67, 66)), (x * 54, y * 58))
        big(o, k).save(f'{D}/film.png'); print(f'{D}/film.png')
    elif what == 'build':
        P = f'{OUT}/page'; cuts = set(); os.makedirs(P, exist_ok=True)
        C = 66; box = (7, 5, 7 + C, 5 + C)                                               # the page's cell: closer than the drawing's
        for l in (1, 2, 3):
            for act in ('idle', 'walk'):
                four = Image.new('RGB', (C * 2 * N, C * 2))
                for j, d in enumerate(DIRS):
                    one = Image.new('RGB', (C * N, C))
                    for t in range(N):
                        q = look(m, act, d, l, t); im = paint(q, t, act, d).crop(box); one.paste(im, (t * C, 0)); four.paste(im, (t * C * 2 + j % 2 * C, j // 2 * C))
                        for x, y in flat(q):
                            if not (7 <= x + CX < 7 + C and 5 <= y + FEET < 5 + C): cuts.add((act, d, l, x, y))
                    one.save(f'{P}/{s}_{act}_{d}_{l}.png')
                four.save(f'{P}/{s}_{act}_{l}.png')
        if cuts: print(s, len(cuts), 'px cut by the page cell', sorted(cuts)[:3], {(c[0], c[1], c[2]) for c in cuts})
        print(s, 'built')
    else: sys.exit('look | film | check | build')
if __name__ == '__main__': main()
