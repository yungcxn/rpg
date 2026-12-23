# draws cells.txt: petals of flesh round a mouth. p petal, i its light, n its shade, r w gum, W s teeth
import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kit; from kit import _r as R
poly, tube, Fig = R.poly, R.tube, R.Fig
def oval(x, y, a, b): return {(i, j) for i in range(-30, 31) for j in range(-40, 10) if ((i + .5 - x) / a) ** 2 + ((j + .5 - y) / b) ** 2 <= 1}
def roots(f):
    for x, y in ((-10, -1), (10, -1), (-6, 1), (6, 1)): f.solid(tube((0, -5, 2.2), (x * .6, -3.5, 1.8), (x, y, 1.1)), 'n', 'w', 'u', 1)
def petal(f, cx, cy, ang, L, w, ry=.86):                # a pointed leaf of flesh, a wine vein down its middle
    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang))
    at = lambda k, o: (cx + (c * L * k - s * w * o), cy + (s * L * k + c * w * o) * ry)
    b = poly(at(.2, -.8), at(.55, -1), at(.8, -.75), at(1, 0), at(.8, .75), at(.55, 1), at(.2, .8)); f.solid(b, 'n', 'p', 'i', 2, 1)
    f.mark({(math.floor(x), math.floor(y)) for x, y in (at(k / 20, 0) for k in range(10, 18))}, 'w')
def mouth(f, cx, cy, a, b, teeth):
    f.part(oval(cx, cy, a + 2, b + 2), 'r'); f.mark(oval(cx + 1, cy + 1.5, a + 2, b + 2) - oval(cx - .5, cy - .8, a + 2, b + 2), 'w')
    f.part(oval(cx, cy, a, b), 'k', False)
    for q in range(teeth):
        t = 2 * math.pi * (q + .5) / teeth; at = lambda t, k: (cx + math.cos(t) * a * k, cy + math.sin(t) * b * k); h = math.pi / teeth * .72
        p = poly(at(t - h, 1.12), at(t + h, 1.12), at(t, .42)) & oval(cx, cy, a + .8, b + .8)
        for z in p: f.px[z] = 'W' if z[1] < cy + 1 else 's'
def open_(L, w, a, b, cy, teeth, lift=0):
    f = Fig(); f.solid(tube((0, -3, 3), (0, cy + 3, 2.6)), 'n', 'w', 'u', 1); roots(f)
    for g in (242, 298, 193, 347, 90, 142, 38): petal(f, 0, cy + lift, g, L, w)
    mouth(f, 0, cy, a, b, teeth); return f.cell()
def bud(w, h, split):
    f = Fig(); roots(f)
    f.solid(oval(0, -h * .5 - 3, w, h * .5), 'n', 'p', 'i', 2, 2)
    for x in (-1, 1):
        for y in range(int(-h - 1), -4): 
            k = (y + 3 + h * .5) / (h * .5)
            if abs(k) < .93: f.px[math.floor(x * w * .42 * math.sqrt(1 - k * k)), y] = 'k'
    if split:
        g = poly((-1.5, -h - 3), (-split, -h * .55 - 3), (-1, -5), (1, -5), (split, -h * .55 - 3), (1.5, -h - 3)); f.part(g, 'r')
        for i, y in enumerate(range(int(-h), -7, 3)):
            for x in (-1, 1):
                e = max((abs(q[0]) for q in g if q[1] == y and q[0] * x >= 0), default=0)
                if e > 1: f.px[x * e - (x < 0), y] = 'W'; f.px[x * (e - 1) - (x < 0), y] = 'W'
    return f
def tooth(turn):
    f = Fig(); f.px = {q: 'W' for q in poly((-3, -1.5), (0, -2.5), (4, 0), (0, 2), (-3, 1.5), turn=turn)}
    for q in list(f.px):
        if (q[0], q[1] + 1) not in f.px: f.px[q] = 's'
    for q in poly((-3.5, -2), (-1.6, -2.4), (-1.6, 2), (-3.5, 2), turn=turn): f.px[q] = 'r'
    return kit.Cell(kit.ink(f.px))
b1 = bud(6.5, 15, 0).cell(); b2 = bud(9.5, 21, 4).cell(); op = open_(16, 5.2, 6, 4.8, -15, 8)
d = Fig(); roots(d)
for g in (200, 340, 165, 15, 125, 55): petal(d, 0, -5, g, 14, 5, .45)
d.part(oval(0, -6, 6, 2.8), 'r'); d.part(oval(0, -6, 4.4, 1.7), 'k', False); d.dots('W', (-3, -5), (-2, -5), (0, -5), (1, -5), (-1, -7), (2, -7))
R.write_cells(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cells.txt'),
    [('shut', b1), ('wind', b2), ('hit', op), ('dead', d.cell()), ('fx_seed1', tooth(20)), ('fx_seed2', tooth(110)), ('fx_seed3', tooth(200)), ('fx_seed4', tooth(290))])
