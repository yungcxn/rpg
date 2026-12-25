# plate.py: cut mirror plates as px: a polygon with hard edges, another world's dusk along it, white where the light meets its edge, cracks that part it, a glint that runs over all of them
import math
SKY = 'nnnpppiiooss'                                 # tip to root
KEYS = 'ABCDEFGHIJKLMNOPQRSTUVXYZabcdfhjmqtvxz0123456789!$%&*+:;<=>?@^_~|'
used = {}
def glint(c, j): return used.setdefault((c, j), KEYS[len(used)])
def lights(): return [f'light {k} ' + ''.join('W' if i == j else c for i in range(8)) for (c, j), k in used.items()]
def inside(P, x, y):
    n = False
    for (a, b), (c, d) in zip(P, P[1:] + P[:1]):
        if (b > y) != (d > y) and x < (c - a) * (y - b) / (d - b) + a: n = not n
    return n
def plate(P, tip, root, cracks=(), sky=SKY, edge=(-.5, -.86), off=0, thin=3):
    """P: corners in px; tip, root: ends of the dusk; cracks: (x, y, x, y) lines where it is broken through (left open: ink)"""
    xs, ys = [p[0] for p in P], [p[1] for p in P]; px = {}; L = math.dist(tip, root) or 1; u = ((root[0] - tip[0]) / L, (root[1] - tip[1]) / L); full = {(x, y) for x in range(math.floor(min(xs)) - 1, math.ceil(max(xs)) + 2) for y in range(math.floor(min(ys)) - 1, math.ceil(max(ys)) + 2) if inside(P, x + .5, y + .5)}
    for x, y in full:
        k = ((x + .5 - tip[0]) * u[0] + (y + .5 - tip[1]) * u[1]) / L; s = 0; hit = False
        for a, b, c, d in cracks:
            l = math.dist((a, b), (c, d)); w = ((x + .5 - a) * (d - b) - (y + .5 - b) * (c - a)) / l; t = ((x + .5 - a) * (c - a) + (y + .5 - b) * (d - b)) / l / l
            if -.1 <= t <= 1.1: hit |= abs(w) < .5; s += 1 if w > 0 else 0
        if hit: px[x, y] = 'k'; continue
        k += .09 * s; c = sky[max(0, min(len(sky) - 1, int(k * len(sky))))]           # behind each crack the picture is shifted
        lit = (x, y - 1) not in full if abs(edge[1]) > abs(edge[0]) else (x - 1, y) not in full
        px[x, y] = 'W' if lit else c
    for (x, y), c in list(px.items()):
        j = math.floor((x * .8 + y * .6 + 40 + off) / thin) % 16
        if c not in 'kW' and j < 8: px[x, y] = glint(c, j)
    return px
def rows(px):
    x0, y0 = min(x for x, _ in px), min(y for _, y in px); return x0, y0, [''.join(px.get((x, y), '.') for x in range(x0, max(x for x, _ in px) + 1)) for y in range(y0, max(y for _, y in px) + 1)]
def part(name, px, tail): x, y, r = rows(px); return '\n'.join([f'part {name} at {x} {y} {tail}', *r])
