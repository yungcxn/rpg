# ground.py: the mecha for the game's sheet beside his poses: what glows on him as he heats (tail, knees, core), each pose cut into at
# most three small layers; the marks of his cuts in the turf, the pieces he breaks into. Names: hot<n>_<pose>_<facing>
import math, os, sys
sys.dont_write_bytecode = True; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from show import Cell, parts
import draw
F = draw.load()
LEFT = ('dead',)                                # the film's heap with its swords: the game stands them up one by one
GLOW = {'w': 'r', 'r': 'o', 'o': 's'}           # a step hotter; the game's own burn swap makes the next of it
LEAST = 9                                       # px that hang together: less is a glint on a grip
def lumps(px):
    left = set(px)
    while left:
        st = [left.pop()]; c = set(st)
        while st:
            x, y = st.pop()
            for q in [(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)]:
                if q in left: left.remove(q); c.add(q); st.append(q)
        yield c
def tiles(px):                                  # what the packer takes for a box standing on his feet
    if not px: return 0
    x = [q[0] for q in px]; y = [q[1] for q in px]; return ((max(x) - min(x)) // 16 + 1) * ((max(y) - min(y)) // 16 + 1)
def cut(px, n):                                 # the cheapest way to lay it into n boxes
    best = (tiles(px), [px])
    if n == 1: return best
    for ax in (0, 1):
        for at in sorted({q[ax] for q in px})[1:]:
            a = {q for q in px if q[ax] < at}; b = px - a; ta, tb = tiles(a), tiles(b)
            if ta + tb >= best[0]: continue
            for k in range(1, n):
                ca, cb = cut(a, k) if k > 1 else (ta, [a]), cut(b, n - k) if n - k > 1 else (tb, [b])
                if ca[0] + cb[0] < best[0]: best = (ca[0] + cb[0], ca[1] + cb[1])
    return best
def hot():
    out = {}; seen = {}
    for name, c in F.items():
        if name[-2:] not in ('_r', '_d', '_u') or name.startswith('fx'): continue
        warm = {q for q, v in c.px.items() if v in GLOW}; keep = set().union(*[l for l in lumps(warm) if len(l) >= LEAST])
        for k, box in enumerate(sorted(cut(keep, 3)[1], key=lambda b: (min(y for _, y in b), min(x for x, _ in b)))):
            out[f'fx_hot{k + 1}_{name}'] = Cell({q: GLOW[c.px[q]] for q in box})
    return out
def gouge(way, long):                           # Show.gouge: a cut in the turf that stays
    a, b = math.cos(math.radians(way)), math.sin(math.radians(way)) * .6; px = {}
    for i in range(long):
        w = 1 + (3 < i < long - 4); u, v = round(a * (i - long / 2)), round(b * (i - long / 2))
        for j in range(w): px[u, v + j] = 'w'
        px.setdefault((u, v + w), 'g')
    return Cell(px)
def all_():
    shell = {q: v for q, v in F['vent_r'].px.items() if v not in 'yW' or q[1] > -30}
    lump = sorted(parts(Cell(shell), 6, 5), key=lambda p: -len(p[0] if isinstance(p[0], dict) else p[0].px))
    bits = {f'fx_bit{k + 1}': Cell(dict(p[0] if isinstance(p[0], dict) else p[0].px)) for k, p in enumerate(lump)}
    return hot() | {'fx_gouge_r': gouge(25, 20), 'fx_gouge_d': gouge(80, 22), 'fx_gold': F['fx_glint'].recolour({'W': 's', 'y': 's', 's': 'o', 'b': 'o'})} | bits
if __name__ == '__main__':
    A = all_(); n = {k: tiles(c.px) for k, c in A.items()}
    print(sum(v for k, v in n.items() if 'hot' in k), 'tiles hot', len(A), 'frames;', {k: v for k, v in n.items() if 'hot' not in k})
