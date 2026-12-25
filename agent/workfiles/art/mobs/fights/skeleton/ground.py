# ground.py: the skeleton for the game's sheet: the bare body with his arm, board and leg as layers of their own over it, each part
# flung, lying and creeping, its dust, the trunk's fall to a heap, the falchion's sweep, his eyes by night, what is left at his end
import math, random
from show import Cell, ink, parts
from moves import heavy
import draw
POSES = tuple(draw.SIDE); ORDER = ('leg', 'board', 'arm')
def bare(way, pose, have=()): return ink(draw.fig(way, pose, have).px)
# the sheet is full: a frame that is another one a px or two aside is that one, moved (view/mob/skeleton.zig has the same table)
BODY = {'r': {p: (p, 0) for p in POSES}, 'd': dict(walk1=('walk1', 0), walk2=('walk1', -1), wind=('walk1', 0), hit=('hit', 0))}; BODY['u'] = BODY['d']
BOARD = dict(r=((0, 0), (0, -1), (-1, -3), (-7, 2)), d=((0, 0), (0, -1), (-2, 1), (2, -3)), u=((0, 0), (0, -1), (2, 1), (-2, -3)))
def drawn(w, p):                                # which body frames there are
    return BODY[w][p] == (p, 0)
def delta(w, p, n):                             # what a part adds over the ones before it
    k = ORDER.index(n); a = bare(w, p, ORDER[:k]); return {q: v for q, v in bare(w, p, ORDER[:k + 1]).items() if a.get(q) != v}
def layers():
    out = {f'fx_leg_{p}_{w}': Cell(delta(w, p, 'leg')) for w in 'rdu' for p in POSES} | {f'fx_board_{w}': Cell(delta(w, 'walk1', 'board')) for w in 'rdu'}
    return out | {f'fx_arm_{p}_{w}': Cell(delta(w, p, 'arm')) for w in 'rdu' for p in POSES if p != 'walk2'}
def worn(w, p, have, F):                        # the game's man put together again, to hold against the drawn one
    b, up = BODY[w][p]; px = {(x, y + up): v for (x, y), v in F[f'{b}_{w}'].px.items()}
    for n in ORDER:
        if n not in have: continue
        if n == 'leg': c, at = F[f'fx_leg_{p}_{w}'], (0, 0)
        elif n == 'board': c, at = F[f'fx_board_{w}'], BOARD[w][POSES.index(p)]
        else: c, at = F[f'fx_arm_{"walk1" if p == "walk2" else p}_{w}'], (0, -1 if p == 'walk2' else 0)
        px |= {(x + at[0], y + at[1]): v for (x, y), v in c.px.items()}
    return px
def part(n):                                    # one part alone about its middle, as the film flings it
    if n == 'leg': px = ink(draw.leg(draw.P(), (-2, -11), (-6, -6), (-9, -1)).px)
    else:
        a, b = draw.fig('r', 'walk1', (n,)).px, draw.fig('r', 'walk1', ()).px; px = ink({q: v for q, v in a.items() if b.get(q) != v and v != 'k'})
    mx = round(sum(x for x, _ in px) / len(px)); my = round(sum(y for _, y in px) / len(px)); return {(x - mx, y - my): v for (x, y), v in px.items()}
def low(px): y0 = max(y for _, y in px); return Cell({(x, y - y0): v for (x, y), v in px.items()})
def turned(px, r): return {((x, y), (-y, x), (-x, -y), (y, -x))[r]: v for (x, y), v in px.items()}
def bones():
    out = {}
    for n in ORDER:
        px = part(n); flat = 0 if max(x for x, _ in px) >= max(y for _, y in px) else 1
        for r in range(2): out[f'fx_{n}_turn{r + 1}'] = low(turned(px, (flat + r) % 4))
        rnd = random.Random(5); out[f'fx_{n}_dust'] = Cell({(x, y // 3): v for (x, y), v in px.items() if rnd.random() < .34 and v != 'k'})
    return out
FOLDS = (.52, .76, 1)
def folds():                                    # the trunk comes down lump by lump
    rnd = random.Random(2); lumps = parts(Cell(bare('r', 'walk1')), 10, 11); at = [(mx * .8 + rnd.uniform(-5, 5), rnd.uniform(-2, 4)) for _, mx, my in lumps]; out = {}
    for f, k0 in enumerate(FOLDS):
        put = []
        for (px, mx, my), (ax, ay) in zip(lumps, at):
            u = heavy(max(0, min(1, k0 * 1.5 + my * .012))); y0 = max(y for _, y in px); y = round(ay * u - (max(0, -my - (-my - y0) * u) if u else -my)); x = round(mx + (ax - mx) * u); put.append((ay * u, {(a + x, b + y): v for (a, b), v in px.items()}))
        out[f'fx_fold{f + 1}'] = Cell({q: v for _, px in sorted(put, key=lambda p: p[0]) for q, v in px.items()})
    return out
SMEAR = {'r': (-110, 24, 33, 7, .8, -18), 'd': (200, 60, 28, 7, .8, -8), 'u': (-20, -130, 30, 7, .8, -24)}
def smear(a0, a1, r, wide, flat, cy):           # the falchion's crescent, broad at its head (fight.py)
    px = {}
    for i in range(200):
        t = i / 199; a = math.radians(a0 + (a1 - a0) * t); w = wide * t ** 1.4 * min(1, (1 - t) * 9) ** .5
        for j in range(int(w * 2) + 1): q = r - j / 2; px[round(math.cos(a) * q), round(cy + math.sin(a) * q * flat)] = 'W' if j < w * .8 else 'y' if j < w * 1.5 else 'b'
    return ink({q: v for q, v in px.items() if sum((q[0] + x, q[1] + y) in px for x, y in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 1})
def sweeps():
    out = {}
    for w, a in SMEAR.items(): px = smear(*a); out[f'fx_sweep_{w}'] = Cell(px, True)
    return out
def eyes():                                     # of the stand; the other poses move it
    return {f'fx_eyes_{w}': Cell({q: 'r' for q, v in bare(w, 'walk1').items() if v == 'r' and q[1] < -18}, True) for w in 'rd'}
def bits():                                     # the bare man in lumps, each about its own middle; mx, my for the game's table
    out = sorted(parts(Cell(bare('r', 'walk1')), 13, 6), key=lambda p: -len(p[0]))[:7]
    return {f'fx_bit{i + 1}': low(px) for i, (px, _, _) in enumerate(out)}, [(round(mx), round(my)) for _, mx, my in out]
def all_():
    F = {f'{p}_{w}': Cell(bare(w, p)) for w in 'rdu' for p in POSES if drawn(w, p)}
    return F | layers() | bones() | folds() | sweeps() | eyes() | bits()[0]
LEFT = tuple(f'{b}{p}_{w}' for b in ('', 'bare') for p in POSES for w in 'rdu')
if __name__ == '__main__':
    from draw import contact
    import sys
    print(bits()[1]); contact(list(all_().items()), sys.argv[1], 12, 220)
