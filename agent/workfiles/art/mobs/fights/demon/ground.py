# ground.py: the demon's fire and what is left of him, as cells: the film and the game's sheet both take them here
import math, random
from show import Cell, ink, squash, ease, heavy
from moves import ring as ring0
import draw
ORB = [Cell(ink({(x, y): 'W' if x * x + y * y < 3 else 's' if x * x + y * y < 8 else 'o' if x * x + y * y < 14 + 3 * ((x + y + k) % 2) else 'r' for x in range(-5, 6) for y in range(-5, 6) if x * x + y * y < 20 + (x * 3 + y * 5 + k) % 5}), True) for k in range(3)]
GLOW = Cell({(i, j): 's' if (i + j) % 2 else 'l' for i in range(-6, 7) for j in range(-2, 3) if (i / 6) ** 2 + (j / 2.4) ** 2 < 1}, True)    # its light in the grass
TONGUES = ((0, 0, 1.7), (-6, 1, 1.1), (6, 1, 1.2), (-2, 2, .9))     # burning turf: a flame each, its size
def scorch_px(r, w):                            # what stays in the turf: singed blades, the grass still seen between them
    px = {}
    for i in range(-w, w + 1):
        for j in range(-w // 2, w // 2 + 1):
            d = (i / w) ** 2 + (j / (w * .42)) ** 2
            if d < 1.05 and r.random() < 1.05 - d * .8: px[i, j] = 'n' if d > .55 else 'w' if r.random() < .75 else 'k'
    return px
def thinned(r, px, part): return Cell({a: v for a, v in px.items() if r.random() < part})
def blaze(share, k):                            # the four tongues as one frame, for the sheet
    px = {}
    for j, (a, b, m) in enumerate(TONGUES):
        z = m * share
        if z > .35: px.update({(x + a, y + b): v for (x, y), v in squash(draw.FLAME[(k + j) % 3], z, z).px.items()})
    return Cell(px, True)
ARC = {'r': (-150, 12, 27, 7, .8, -18), 'd': (-60, 80, 26, 7, .8, -14), 'u': (30, -100, 28, 7, .9, -24)}
def smear(a0, a1, r, wide, flat, cy):           # the claw's three rakes, still hot
    px = {}
    for i in range(200):
        t = i / 199; a = math.radians(a0 + (a1 - a0) * t); w = wide * t ** 1.3 * min(1, (1 - t) * 8) ** .5
        for j in range(int(w * 2) + 1): q = r - j / 2; px[round(math.cos(a) * q), round(cy + math.sin(a) * q * flat)] = 'W' if j < w * .6 else 's' if j < w * 1.1 else 'o' if j < w * 1.6 else 'r'
    return Cell(ink({q: v for q, v in px.items() if sum((q[0] + x, q[1] + y) in px for x, y in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 1}), True)
def aside(q, px): return Cell({(x - px, y): v for (x, y), v in q.px.items()}, q.glow)
def torn(q): return Cell({p: v for p, v in q.px.items() if (p[0] + p[1]) % 2}, True)
def ring_(r, tone): return ring0(r, tone, .45)
def half(r): return Cell({(round(math.cos(a / 200 * math.pi) * r), round(math.sin(a / 200 * math.pi) * r * .45)): 'o' for a in range(-100, 101)}, True)   # its right half without a gap, for the sheet
ASH = 34                                        # ticks of the film he runs out in
class Ash:                                      # facing left: from the horns' roots down he runs out as ash; the skull comes down last and lies in it
    def __init__(s, spent):
        q = spent.recolour(draw.COLD).flip().px; dx, dy = draw.SIDE['spent']['d']; k = draw.P(); [k.solid(draw.tube(*[(x + 3 + dx, y + 3 + dy, r) for x, y, r in t]), *draw.HORN) for t in (((3, -29, 1.8), (-3, -33, 1.4), (-2, -39, .6)), ((8, -30, 1.8), (13, -34, 1.4), (12, -40, .6)))]; k.art(draw.SKULL, 4 + dx, -29 + dy)
        skull = Cell(ink(k.px)).recolour(draw.COLD).flip().px; low = max(y for _, y in skull); s.body = {a: v for a, v in q.items() if a not in skull}; r = random.Random(5); s.ragged = {x: r.uniform(-3, 3) for x in range(-60, 61)}; s.rough = {x: r.choice((-1, 0, 0, 1)) for x in range(-30, 31)}; s.clump = {(x, y): r.random() for x in range(-20, 21) for y in range(-12, 4)}
        s.top = min(y for _, y in s.body); s.head = Cell({(x, y - low): v for (x, y), v in skull.items()}); s.up0 = -low
    def line(s, k): return s.top + (4 - s.top) * k
    def heap(s, k):                             # two loose heaps that ran into each other, crumbs at the foot, no line round them
        px = {}; h = 12 * ease(k * 1.1); w = 8 + 16 * ease(k * 1.2)
        for x in range(-30, 31):
            m = max(h * max(0, 1 - abs((x + 4) / (w * .72)) ** 1.3), h * .55 * max(0, 1 - abs((x - w * .55) / (w * .5)) ** 1.2)); m += s.rough[x] if m > 1.5 else 0
            for y in range(-round(m), 1 + (m > 3)):
                if m >= .8: edge = y + round(m); lit = x < -4 or w * .3 < x < w * .55; px[x + 7, y] = 'y' if edge < (2 if lit else 1) else 'n' if y > -2 or s.clump[(x + y) // 3, y // 2] < .22 + .3 * (not lit) else 'b'
            if .1 < m < .8 or (abs(x) == round(w) + 3 and w > 14): px[x + 7, 1] = 'b'
        return px
    def left(s, k, t): return {(x + (1 if (y + t) % 5 == 0 else 0), y): 'y' if y < s.line(k) + s.ragged[x] + 1.5 and v != 'k' else v for (x, y), v in s.body.items() if y > s.line(k) + s.ragged[x]}
    def lift(s, k): return max(3, s.up0 - (s.up0 - 3) * heavy(k * 1.25))
RINGS = (12, 21, 30, 38)                        # half of each, the other half is mirrored
ASIDE = 12                                      # px a frame all to one side is stored nearer its feet (the pack grows it else)
MELTS = (.08, .22, .36, .5, .64, .78)       # how far he has run out in each of his ash frames
HEAPS = (.25, .5, 1)
def all_():
    F = {f'fx_flame{k + 1}': q for k, q in enumerate(draw.FLAME)}; F['fx_lit'] = squash(draw.FLAME[0], 1.6, 1.7); F.update({f'fx_orb{k + 1}': q for k, q in enumerate(ORB)}); F.update({'fx_seed1': squash(ORB[0], .5, .5), 'fx_seed2': squash(ORB[1], .75, .75), 'fx_glow': GLOW})
    for n, share in enumerate((1, .7, .42)): F.update({f'fx_blaze{n + 1}_{k + 1}': blaze(share, k) for k in range(3)})
    for name, seed, w in (('scorch', 3, 7), ('burst', 5, 13)): r = random.Random(seed); px = scorch_px(r, w); F[f'fx_{name}'] = Cell(px); F[f'fx_{name}_old'] = thinned(r, px, .45)
    for d in 'rdu': F[f'fx_smear_{d}'] = aside(smear(*ARC[d]), ASIDE if d != 'r' else 0); F[f'fx_torn_{d}'] = torn(F[f'fx_smear_{d}'])
    F.update({f'fx_ring{n + 1}': aside(half(r), ASIDE) for n, r in enumerate(RINGS)})
    body = draw.load(); F['fx_cold'] = body['walk1_r'].recolour(draw.COLD); F['fx_spent'] = body['spent_r'].recolour(draw.COLD); F.update({f'spent_{d}': Cell({}) for d in 'rdu'})   # spent he always sits side on, cold
    a = Ash(body['spent_r']); F.update({f'fx_ash{n + 1}': Cell(a.left(k, n * 2)).flip() for n, k in enumerate(MELTS)}); F.update({f'fx_heap{n + 1}': Cell(a.heap(k)).flip() for n, k in enumerate(HEAPS)}); F['fx_skull'] = a.head.flip()
    return F
