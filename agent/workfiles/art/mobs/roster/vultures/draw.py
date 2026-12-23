# draw.py: the vulture from the shapes of ../../vultures/draw.py -> cells.txt (change poses here)
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.dont_write_bytecode = True; sys.path.insert(0, os.path.join(D, '..', '..', 'vultures'))
import importlib.util; _s = importlib.util.spec_from_file_location('old', os.path.join(D, '..', '..', 'vultures', 'draw.py')); old = importlib.util.module_from_spec(_s); _s.loader.exec_module(old)
Pen, mir = old.Pen, old.mir
old.front('walk1_d'); old.side('walk1_r'); old.side('walk2_r', 1, (1, 1), 2); old.soar('soar'); old.stoop('stoop', 9); old.land('hit'); old.down_('dead')
def back(name):              # from behind: the folded wings, the tail between them, the bare head sunk in the ruff
    p = Pen(30, 30); old.legs(p, 9, 15, 20, 21); p.poly('n', (9, 16), (16, 16), (15, 24), (12.5, 25), (10, 24))
    p.tube('r', (12.5, 4, 3.2), (12.5, 6, 3)); p.poly('W', (6, 7), (9, 5.4), (16, 5.4), (19, 7), (17, 10.5), (12.5, 12), (8, 10.5))
    L = [(1, 10), (2, 6), (5, 5), (8, 8), (12.2, 11), (12.2, 16), (9, 20), (6, 23), (4, 20), (2, 16)]; p.poly('n', *L); p.poly('n', *mir(12.5, L))
    M = [(12, y, 'w') for y in range(13, 20)] + [(4, 13, 'w'), (5, 14, 'w'), (5, 15, 'w'), (6, 16, 'w'), (20, 13, 'w'), (19, 14, 'w'), (19, 15, 'w'), (18, 16, 'w'), (11, 2, 'ii')]
    old.keep(name, p, 13, 22, M)
back('walk1_u')
W, H = 26, 9
wing = {(round(x * .72), round(y * .5)): 'n' for (x, y) in ((x - 25, y - 15) for x, y in old.out['soar'][0].g)}      # the bird's own shape on the ground
with open(f'{D}/cells.txt', 'w') as f:
    f.write('# made by draw.py: change the poses there\n')
    def put(name, g, opt=''):
        x0, x1 = min(x for x, _ in g), max(x for x, _ in g); y0, y1 = min(y for _, y in g), max(y for _, y in g)
        f.write(f'cell {name} at {-x0} {-y0}{opt}\n' + '\n'.join(''.join(g.get((x, y), '.') for x in range(x0, x1 + 1)) for y in range(y0, y1 + 1)) + '\n')
    for n in ('walk1_d', 'walk1_r', 'walk2_r', 'walk1_u', 'soar', 'stoop', 'hit', 'dead'): p, ax, ay = old.out[n]; put(n, {(x - ax, y - ay): c for (x, y), c in p.g.items()})
    f.write('cell walk2_d like walk1_d\ncell walk2_u like walk1_u\n'); put('fx_shadow', wing, ' noink')
