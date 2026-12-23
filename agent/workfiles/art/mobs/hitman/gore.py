# blood for the hitman and the organ thief: streaks that fly the blow's way, arc and land as torn flecks; a pool that grows
from stage import *
FLECK = [Cell({(x, y): c for y, r in enumerate(t.split('/')) for x, c in enumerate(r) if c != '.'}, True) for t in
         ('.rrrr/rrrw.', 'rrr..../.wrrrr.', '..rr./rrrrr/.ww..', '.rrr.../rrrrrrr/..wwrw.', 'rrrr./.wrrr', '.rrrrrr./rrrww...')]
FLY = [(4.3, .5, 9), (2.9, 1.7, 7), (3.7, 1.3, 5), (1.6, 1.3, 5), (2.4, .4, 6), (5.0, 1.0, 5), (1.1, 2.1, 4)]
def blood(s, x, y, k, d=1, high=13, seed=0, n=6, g=.42, z=9):      # k frames after the blow, d its direction, high the wound
    if k < 0: return
    px = {}
    for i in range(n):
        vx, vy, long = FLY[(i + seed) % 7]; vx *= 1 - .06 * (seed % 3)
        land = (vy + math.sqrt(vy * vy + 2 * g * high)) / g; t = k + .7
        if t >= land: s.flat(FLECK[(i * 2 + seed) % 6] if d > 0 else FLECK[(i * 2 + seed) % 6].flip(), x + d * vx * land, y - 1 + (i * 5 + seed) % 6); continue
        v = math.hypot(vx, vy - g * t); back = long / v
        for j in range(long * 2 + 1):
            u = t - back * j / (long * 2)
            if u < 0: continue
            qx, qy = round(d * vx * u), round(-(high + vy * u - g * u * u / 2)); under = long * .5 < j < long * 1.3
            if j < long * 1.4:
                for e in (0, 1):
                    px[qx - d * e, qy] = 'r'
                    if px.get((qx - d * e, qy + 1)) != 'r': px[qx - d * e, qy + 1] = 'w' if under and e == 0 else 'r'
            else: px[qx, qy] = 'r'
    if px: s.put(Cell(px, True), x, y, shadow=False, z=z)
def puddle(s, x, y, k, size=13, seed=1.0):                    # one flat pool with a ragged rim, k frames old
    if k < 0: return
    r = size * (1 - math.exp(-(k + 2) / 8)); px = {}
    for X in range(-2 * size, 2 * size + 1):
        for Y in range(-size, size + 1):
            a = math.atan2(Y * 3.1, X)
            m = 1 + .16 * math.sin(2 * a + seed) + .15 * math.sin(5 * a + 2 * seed) + .13 * math.sin(9 * a + seed * 3)
            if math.hypot(X, Y * 3.1) < r * m: px[X, Y] = 'r'
    px = {p: c for p, c in px.items() if sum((p[0] + i, p[1] + j) in px for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 1}
    for X, Y in list(px):
        if (X, Y + 1) not in px and (X, Y - 1) in px: px[X, Y] = 'w'
    if r > 8:
        top = min(Y for _, Y in px) + 1
        for X in range(round(-r * .5), round(-r * .5) + 4):
            if px.get((X, top + 1)) == 'r': px[X, top + 1] = 'i'
    s.flat(Cell(px, True), x, y)
