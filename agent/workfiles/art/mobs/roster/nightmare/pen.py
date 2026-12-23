# pen.py: what the draw.py of these six mobs share (nightmare tyrannosaur organthief hitman beekeeper headless): cells from the old folders, joined, touched up, written
import os, sys
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); MOBS = os.path.dirname(HERE); sys.path[:0] = [MOBS]
from stage import Cell, cells, ink
def old(folder): return cells(f'{MOBS}/{folder}/x.py')
def dump(id, out, opt='', head='written by draw.py'):
    with open(f'{HERE}/{id}/cells.txt', 'w') as f:
        f.write(f'# {head}\n')
        for n, c in out.items():
            X, Y = [x for x, _ in c.px], [y for _, y in c.px]; a, b = min(X), min(Y)
            f.write(f'cell {n} at {-a} {-b} noink{" glow" if c.glow else ""} {opt}\n' + ''.join(''.join(c.px.get((x, y), '.') for x in range(a, max(X) + 1)) + '\n' for y in range(b, max(Y) + 1)))
def text(rows, ax=None, inked=True, glow=False):         # rows of letters, feet in the last one, ax the anchor column
    rows = rows.strip('\n').split('\n'); ax = max(map(len, rows)) // 2 if ax is None else ax
    px = {(x - ax, y - len(rows) + 1): c for y, r in enumerate(rows) for x, c in enumerate(r) if c not in '. '}
    return Cell(ink(px) if inked else px, glow)
def join(*parts):                                        # (cell, dx, dy) laid over each other
    px = {}
    for c, dx, dy in parts: px.update({(x + dx, y + dy): l for (x, y), l in c.px.items()})
    return Cell(px)
def put(cell, spots): return Cell({**cell.px, **spots}, cell.glow)
def rows(cell, lo, hi): return Cell({(x, y): c for (x, y), c in cell.px.items() if lo <= y <= hi}, cell.glow)
