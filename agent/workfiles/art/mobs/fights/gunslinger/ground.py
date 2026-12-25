# ground.py: the gunslinger for the game's sheet: his bodies with every pipe dark, the lit pipes alone (a row of two, both or one),
# his shot and the flash of his guns turned, his hat aslant, his eye gone out; python3 ground.py prints pipes.zig's table
import math, sys
import draw
from draw import ink
from show import Cell
from moves import rot
LEFT = ('fx_stone', 'fx_split', 'fx_shot')      # the film's stone is no part of him
DARK, LIT = dict(y='n', b='k'), dict(y='W', b='y')
SIDES = (('both', (0, 1)), ('first', (0,)), ('second', (1,)))
def flame(k=1):                                 # the film's (fight.py flame)
    px = {}
    for a, l, w in ((0, 13, 3), (-32, 8, 2), (32, 8, 2), (-75, 5, 1.6), (75, 5, 1.6)):
        for q in draw.poly((0, -w), (l * k, 0), (0, w), turn=a): px[q] = 'W' if math.hypot(*q) < 5 * k else 's' if math.hypot(*q) < 9 * k else 'o'
    return px
def pipes(F):                                   # each lit row once, and where which body wears it
    seen, worn = {}, {}
    for key, ribs in F['_ribs'].items():
        for row in range(3):
            for side, which in SIDES:
                px = {q: LIT[F[key].px[q]] for i in which for q in ribs[2 * row + i]}
                x0, y0 = min(x for x, _ in px), min(y for _, y in px)
                shape = tuple(sorted(((x - x0, y - y0), v) for (x, y), v in px.items()))
                worn[key, row, side] = (seen.setdefault(shape, len(seen) + 1), x0, y0)
    return seen, worn
def all_():
    F = draw.load(); out = {}
    for key, ribs in F['_ribs'].items(): out[key] = Cell({**F[key].px, **{q: DARK[F[key].px[q]] for r in ribs for q in r}})
    for shape, n in pipes(F)[0].items(): out[f'fx_pipe{n}'] = Cell(dict(shape), True)
    shot = Cell({q: v for q, v in F['fx_shot'].px.items() if v != 'k'})
    for n, a in enumerate(range(-90, 91, 15)): out[f'fx_shot{n + 1}'] = Cell(ink(rot(shot, a).px), True)
    for n, a in enumerate(range(-90, 91, 30)): out[f'fx_flash{n + 1}'] = Cell(ink(rot(Cell(flame()), a).px), True)
    out['fx_hat_aslant'] = rot(F['fx_hat'], 16); out['fx_eye_out'] = F['fx_eye'].recolour({'s': 'w', 'W': 'n'})
    return out
if __name__ == '__main__':
    worn = pipes(draw.load())[1]
    for way, name in zip('rdu', ('right', 'down', 'up')):
        print(f'    .{name} = .{{')
        for pose in draw.POSES:
            print('        .{')
            for row in range(3): print('            .{ ' + ', '.join('worn(%d, %d, %d)' % worn[f'{pose}_{way}', row, side] for side, _ in SIDES) + ' },')
            print('        },')
        print('    },')
