# flytrap: writes cells.txt. two red leaves lie open on the ground, a comb of teeth round each; shut they stand as a bag that chews
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(D, '..', '..', 'ram'))
from kit import *
RIND, FLESH, TOOTH = ('n', 'w', 'p'), ('w', 'r', 'i'), ('u', 's', 'W')
def tooth(f, x, y, tx, ty, w=1.9):
    L = math.hypot(tx - x, ty - y); nx, ny = -(ty - y) / L * w, (tx - x) / L * w
    f.solid(poly((x + nx, y + ny), (tx, ty), (x - nx, y - ny)), *TOOTH, d=1, up=1)
def oval(x, y, a, b, turn=0): return poly(*[(math.cos(t * math.pi / 16) * a, math.sin(t * math.pi / 16) * b) for t in range(32)], at=(x, y), turn=turn)
def roots(f):
    for p in (((-3, -4, 2.4), (-12, -2.5, 1.8), (-17, -1.5, 1.3)), ((3, -4, 2.4), (11, -2, 1.8), (18, -2, 1.3))): f.solid(tube(*p), *RIND, d=1)
def lobe(f, k, x, y, a, b, turn, angles, long=6):
    for g in angles:
        t = math.radians(g); c, s = math.cos(t), math.sin(t); p = on((x, y), turn, c * (a - 1), s * (b - 1)); q = on((x, y), turn, c * (a + long), s * (b + long * .8))
        tooth(f, *p, *q)
    f.solid(oval(x, y, a, b, turn), *RIND, d=2, up=1); f.solid(oval(x, y - .5, a - 2.4, b - 2.2, turn), *FLESH, d=2, up=1, edge=False)
    for u, v in ((-3, -1), (3, -2), (1, 2)):
        q = on((x, y), turn, u, v); q = (math.floor(q[0]), math.floor(q[1])); f.mark({q, (q[0] + 1, q[1]), (q[0] + 1, q[1] - 1), (q[0], q[1] + 1)}, 'w'); f.mark({(q[0], q[1] - 1)}, 'i')
def opened():
    f = Fig(); lobe(f, -1, -12, -10, 13, 8, 10, (95, 125, 155, 180, 205, 235, 262)); lobe(f, 1, 12, -10, 13, 8, -10, (-82, -55, -25, 0, 25, 55, 85))
    f.solid(tube((0, -15, 2.2), (0, -9, 2.8), (0, -4, 2.4)), *RIND, d=1); return f.cell()
def bag(w, h, dy=0):                              # shut: the near leaf in front of the far one, the teeth crossed over the rim
    f = Fig(); roots(f); top = -h - 2; u = w * .37; edge = lambda x: top + 3 + (abs(x) / u) ** 1.6 * 1.7
    for i in (-1.5, -.5, .5, 1.5): tooth(f, i * u, edge(i * u), i * u * 1.15, edge(i * u) - 9, 2.2)
    s = oval(0, -h / 2 - 2, w, h / 2) | poly((-w * .8, -h * .75), (0, top), (w * .8, -h * .75), (w * .5, -4), (-w * .5, -4)); f.solid(s, *RIND, d=4, up=2)
    rim = {q for q in s if q[1] < edge(q[0]) + 1}; f.mark(rim, 'r'); f.mark({q for q in rim if (q[0], q[1] - 1) not in rim}, 'i')
    for q in near(rim) & s: f.px[q] = 'k'
    for i in (-2, -1, 0, 1, 2): tooth(f, i * u * .97, edge(i * u) + 1, i * u * .86, edge(i * u) + 10, 2.3)
    for x in (-.55, 0, .5): f.mark({(math.floor(x * w * (.5 + j * .05)), math.floor(-5 - j)) for j in range(math.floor(h * .28))}, 'n')
    return f.cell()
f = {'walk1': opened(), 'shut': bag(13, 26), 'chew': bag(16.5, 21)}
g = Fig(); lobe(g, -1, -13, -5, 12, 5, -8, (150, 180, 205, 235, 265), 5); g.solid(tube((0, -6, 3), (8, -9, 2.6), (15, -6, 2)), *RIND, d=1)
for x, y, tx, ty in ((13, -6, 11, -13), (18, -7, 18, -14), (23, -6, 26, -12)): tooth(g, x, y, tx, ty)
g.solid(poly((7, -6), (14, -8), (24, -8), (29, -4), (24, -1), (10, -1)), *RIND, d=2, up=1); g.mark(poly((9, -5), (15, -6), (15, -2), (10, -2)), 'r'); f['dead'] = g.cell()
write_cells(f'{D}/cells.txt', list(f.items()))
