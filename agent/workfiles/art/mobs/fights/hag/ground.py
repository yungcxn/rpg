# ground.py: the hag for the game's sheet: her stone laid over each frame in two halves (it climbs), what her nails leave in the air,
# the candle's pool and tongue, what she breaks into, the veil that comes down last, the candle in the grass
import math
from show import Cell, ink, rot, ground_, parts, bend, squash
import draw
STONE = {'W': 'y', 's': 'b', 'e': 'b', 'o': 'n', 'u': 'n', 'r': 'n', 'w': 'n', 'i': 'b', 'g': 'n', 'l': 'b'}      # as in fight.py
def stone(c): return {p: STONE.get(v, v) for p, v in c.px.items()}
def claws(a0, a1, r, cy, flat):                 # as in fight.py: four thin lines
    px = {}
    for i in range(120):
        t = i / 119; a = math.radians(a0 + (a1 - a0) * t)
        for j in range(4):
            if t > .12 * j and t < 1 - .05 * j: q = r - j * 4; px[round(math.cos(a) * q), round(cy + math.sin(a) * q * flat)] = 'W' if t > .45 else 'y'
    return Cell(ink(px), True)
def pool(r): return Cell({(x, y): 'g' if (x * 3 + y * 5) % 11 < 2 else 'l' for x in range(-r, r + 1) for y in range(-r // 2, r // 2 + 1) if (d := math.hypot(x, y * 2.1) / r) < .72 or (d < 1 and (x + y) % 2 == 0)}, True)
def tongue(d): return Cell({(0, 0): 'W', (0, -1): 's', (1, -1): 's', (-1, -1): 'o', (d if d > 0 else 0, -2): 's', (0, -3): 'o', (d, -4): 'o'}, True)
def veil(b, k): return ground_(squash(bend(Cell(ink({(x, v): 'W' if (x * 2 + v) % 7 else 'y' for x in range(-9, 10) for v in range(-5, 4) if abs(x) < 9 - abs(v) * .8 - (x + v) % 3})), b), 1 + .2 * k, 1 - .45 * k))
def all_():
    F = {}; body = draw.load()
    for k, c in body.items():
        if k == '_count' or k.startswith('walk2'): continue             # in stone she stands, hangs or leaps, a step is none of it
        px = stone(c); half = max(y for _, y in px) - 15               # a whole tile row, so two halves take no more tiles than one
        F[f'fx_low_{k}'] = Cell({p: v for p, v in px.items() if p[1] >= half}); F[f'fx_top_{k}'] = Cell({p: v for p, v in px.items() if p[1] < half})
    F['fx_claws_r'] = claws(-100, 40, 34, -16, .8); F['fx_claws_d'] = claws(200, 80, 26, -12, .7); F['fx_claws_u'] = claws(-20, -140, 28, -26, .7)
    for i, r in enumerate((17, 21)): F[f'fx_pool{i + 1}'] = pool(r)
    for i, d in enumerate((-1, 0, 1)): F[f'fx_tongue{i + 1}'] = tongue(d)
    bits = sorted((Cell(ink({p: v for p, v in px.items() if v != 'k'})) for px, _, _ in parts(Cell(stone(body['hit_r'])), 14, 4)), key=lambda c: -len(c.px))[:7]
    for i, c in enumerate(bits): F[f'fx_shard{i + 1}'] = ground_(c)
    for i, (b, k) in enumerate(((-.5, 0), (0, .2), (.5, 0), (0, 1))): F[f'fx_veil{i + 1}'] = veil(b, k)
    stub = Cell(ink({(0, 0): 'W', (1, 0): 's', (0, 1): 'W', (1, 1): 's', (0, 2): 'W', (1, 2): 's', (0, -1): 'k'})); F['fx_stub'] = ground_(stub); F['fx_stub_lies'] = ground_(rot(stub, 90))
    return F
LEFT = ()
