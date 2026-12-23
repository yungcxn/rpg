# draw.py [sets] : every strip of the five sets, one function a set: f facing, L level, i frame 0..7
import sys, os; sys.path.insert(0, '..'); import glyph, heads
from shape import *
def head(F, name, at, extra=None):
    g = rows(at[0], at[1], getattr(heads, name)); F.put(g); return set(g)
exec(open('set_b.py').read()) if os.path.exists('set_b.py') else 0
for q in 'acde':
    if os.path.exists(f'set_{q}.py'): exec(open(f'set_{q}.py').read())
FACE = {'a': (1, 1, 9, 9), 'b': (1, 4, 8, 13), 'c': (1, 2, 8, 12), 'd': (1, 1, 9, 10), 'e': (1, 2, 9, 12)}  # the inner px of a head
def main(sets):
    try: old = {tuple(l.split()[1:3]): l for l in open('face.txt')}
    except OSError: old = {}
    for s in sets:
        for f in ('down', 'right'):
            strips = {}
            for L in (1, 2, 3):
                strips[L] = []
                for i in range(8):
                    F = Frame(); at, keep = globals()['set_' + s](F, f, L, i); F.done(keep); strips[L].append((F.p, at))
            up = max(y for st in strips.values() for p, _ in st for _, y in p) - 42
            for L, st in strips.items():
                xs = [x for p, _ in st for x, _ in p]; ys = [y for p, _ in st for _, y in p]
                print(s, f, L, 'x', min(xs), max(xs), 'top', min(ys) - up, 'px', len(st[0][0]))
                glyph.save([[''.join(p.get((x, y + up), '.') for x in range(64)) for y in range(48)] for p, _ in st], 'scarecrow_ae', f'{s}_{f}_{L}')
            x, y = strips[1][0][1]; b = FACE[s]
            old[s, f] = f'face {s} {f} {x + b[0]} {y + b[1] - up} {x + b[2]} {y + b[3] - up}\n'
    open('face.txt', 'w').writelines(old[k] for k in sorted(old))
main(sys.argv[1] if len(sys.argv) > 1 else 'abcde')
