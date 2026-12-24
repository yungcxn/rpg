# ground.py: what the ogre does to the ground and what flies off it, as cells: the film and the game's sheet both take them here
import math, random
from show import Cell, ink
from moves import rot
import draw
def broken(n):                                  # the place, worse with each blow
    px = {}
    for x in range(-24, 25):
        for y in range(-10, 11):
            r = math.hypot(x / (5 + 4.4 * n), y / (2 + 1.75 * n)) * (1 + .12 * math.sin(math.atan2(y * 2.4, x) * 5 + 1))
            if r < 1 and n > 1: px[x, y] = 'w' if (x * 5 + y * 3) % 7 else 'u'
    for i in range(6 + n * 2):
        a = i * 2.4 + .4; l = 7 + n * 5
        for j in range(l): u = a + math.sin(j * .55 + i) * .22; q = (round(math.cos(u) * j), round(math.sin(u) * j * .42)); px[q] = 'k' if j < l * .75 else 'w'; px.setdefault((q[0], q[1] + 1), 'u') if j < l * .5 else None
    return Cell(px)
def smear(a0, a1, r, wide, flat, cx, cy):       # a tree goes through the air
    px = {}
    for i in range(260):
        t = i / 259; a = math.radians(a0 + (a1 - a0) * t); w = wide * t ** 1.1 * min(1, (1 - t) * 7) ** .5
        for j in range(int(w * 2) + 1): q = r - j / 2; px[round(cx + math.cos(a) * q), round(cy + math.sin(a) * q * flat)] = 'W' if j < w * .5 else 's' if j < w * 1.1 else 'o' if j < w * 1.6 else 'u'
    return Cell(ink({q: v for q, v in px.items() if sum((q[0] + x, q[1] + y) in px for x, y in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 1}), True)
ARC = {'r': (-128, 18, 44, 14, .9, 0, -16), 'd': (-70, 74, 34, 12, 1, 4, -18), 'u': (-10, -88, 34, 11, .9, 6, -26)}
def torn(q): return Cell({p: v for p, v in q.px.items() if (p[0] + p[1]) % 2}, True)
def hole(): return Cell({(x, y): 'k' if (x / 25) ** 2 + (y / 7) ** 2 < .8 else 'w' for x in range(-28, 29) for y in range(-9, 10) if (x / 25) ** 2 + (y / 7) ** 2 < 1 + .14 * math.sin(x)})
def heap():
    p = draw.P(); [p.solid(draw.ell(x, y, w, h), 'k', 'w', 'u', d=1) for x, y, w, h in ((-15, 1, 7, 3), (15, 2, 7, 3), (-8, -2, 8, 4), (9, -2, 8, 4), (0, 0, 10, 5), (-5, 3, 6, 3), (7, 4, 5, 2))]
    p.dots('l', (-20, -1), (-19, -2), (21, 0), (20, -1), (-2, 6)); p.dots('o', (-9, -5), (8, -5), (0, -4), (-1, -4)); return Cell(ink(p.px))
def club(): return Cell(ink({q: v for q, v in draw.club(draw.P(), 0, 6, -84).px.items() if q[1] <= 0}))
def grave():                                    # all that stays of him: the heap over the hole, his club in it
    px = {(x, y - 1): v for (x, y), v in hole().px.items()}; px.update({(x, y + 1): v for (x, y), v in heap().px.items()}); px.update({(x + 7, y + 1): v for (x, y), v in club().px.items()}); return Cell(px)
WAYS = 5                                        # a tear's piece lies along 0, 22.5 .. 90 degrees, the rest is mirrored
def tear(way, look, old):                       # one step of the tear, its ends on the line so that the next goes on from it
    a = math.radians(way * 22.5); r = random.Random(way * 7 + look * 31 + 3); px = {}; ax, ay = math.cos(a), math.sin(a)
    spots = [(-8, 0), (-4, r.uniform(1.4, 3) * (1 if look else -1)), (1, r.uniform(1.4, 3) * (-1 if look else 1)), (4, r.uniform(-1, 1)), (8, 0)]
    at = lambda u, v: (u * ax - v * ay, u * ay + v * ax)
    def line(p, q, w):
        for k in range(13):
            x, y = (round(p[j] + (q[j] - p[j]) * k / 12) for j in (0, 1)); px[x, y] = 'k'
            for j in range(1, w + 1): px.setdefault((x + (j if way > 2 else 0), y + (0 if way > 2 else j)), 'k' if j < w else 'w')
    for p, q in zip(spots, spots[1:]): line(at(*p), at(*q), 2)
    g = 1 if look else -1; line(at(*spots[2]), at(spots[2][0] + 3.5, spots[2][1] + g * 4.5), 1)
    px = {(x, y): v for (x, y), v in px.items() if -8 <= x < 8 and -8 <= y < 8}
    return Cell({(x, y): v for (x, y), v in px.items() if not old or (x * 7 + y * 3) % 9 < 4})
def chips():                                    # the stump in four, each about its own middle
    q = draw.load_stump(); xs = [x for x, _ in q.px]; ys = [y for _, y in q.px]; mx, my = (min(xs) + max(xs)) // 2, (min(ys) + max(ys)) // 2; out = []
    for sx, sy in ((0, 0), (1, 0), (0, 1), (1, 1)):
        px = {p: v for p, v in q.px.items() if (p[0] > mx) == bool(sx) and (p[1] > my) == bool(sy)}; low = max(y for _, y in px); cx = sum(x for x, _ in px) // len(px); out.append(Cell(ink({(x - cx, y - low): v for (x, y), v in px.items()})))
    return out
def all_():
    q = draw.load_stump(); F = {f'fx_stump{k + 1}': rot(Cell({(x, y + 7): v for (x, y), v in q.px.items()}), -90 * k) for k in range(4)}
    F.update({f'fx_chip{k + 1}': c for k, c in enumerate(chips())}); F.update({f'fx_broken{n}': broken(n) for n in (1, 2, 3, 4)}); F['fx_hole'] = hole(); F['fx_grave'] = grave()
    for d in 'rdu': F[f'fx_smear_{d}'] = smear(*ARC[d]); F[f'fx_torn_{d}'] = torn(F[f'fx_smear_{d}'])
    for old in (0, 1):
        for look in (0, 1):
            for way in range(WAYS): F[f"fx_{'old' if old else 'tear'}{look + 1}_{way}"] = tear(way, look, old)
    return F
