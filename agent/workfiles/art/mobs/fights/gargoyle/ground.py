# ground.py: the gargoyle for the game's sheet, three levels: his poses in flesh, the chalk that will not hold on him, his end as dust;
# the statues he sits in, whole and hollow, their eyes; what his claws leave in the air, a statue's pieces and its rubble
import math, random
from show import Cell, ink, parts, ground_
import draw
from draw import held, chalk, husk
LEFT = tuple(draw.load())                                          # the films' own frames are level 2 alone: all three are named here
STATUES = dict(low='walk1', up='wind')                             # a statue sits, or stands with its claw raised
ARC = dict(r=(1, -17, -96, 34, (22, 25, 28)), d=(4, -17, -70, 92, (17, 20, 23)), u=(8, -19, 10, -128, (19, 22, 25)))   # as garg.py
def claws(way, lines):                                             # as Garg.smear: three claws, the middle one longest
    ox, oy, a0, a1, rr = ARC[way]; px = {}
    for k in range(lines):
        for j, r in enumerate(rr):
            lo = a0 + (a1 - a0) * (.12 * abs(j - 1) + .3 * k)
            for i in range(61):
                u = i / 60; a = math.radians(lo + (a1 - lo) * u); p = (round(ox + math.cos(a) * r), round(oy + math.sin(a) * r * .9))
                px[p] = 'W' if u > .55 - .2 * k else 'y'
                if u > .5: px[p[0], p[1] + 1] = 'W' if u > .8 else 'y'
    return Cell(ink(px), True)
def dusts(lv, n=5):                                                # from the raised hand down, chalk before it goes
    q = held('r', 'wind', lv); xs = [x for x, _ in q.px]; ys = [y for _, y in q.px]; r = random.Random(5); out = []
    when = {p: (p[1] - min(ys)) / 44 * .7 + (p[0] - min(xs)) / 60 * .3 + r.uniform(-.08, .08) for p in q.px}; top = max(when.values())
    for k in range(n):
        t = (k + .35) / n * top; out.append(Cell({p: ('W' if when[p] < t + .1 and v != 'k' else v) for p, v in chalk(q).px.items() if when[p] > t}))
    return out
def rubble(seed):                                                  # what stays where one stood: two feet and crumbs, flat on the ground
    r = random.Random(seed); px = {}
    for _ in range(13):
        x, y = round(r.gauss(0, 7)), round(r.uniform(-4, 1)); w = r.choice((1, 2, 2, 3))
        for i in range(w):
            for j in range(max(1, w - 1)): px[x + i, y - j] = 'W' if i == 0 and j else 'y' if i < w - 1 else 'b'
    return Cell(ink(px))
def hole(whole, open_): return Cell({p: v for p, v in open_.px.items() if whole.px[p] != v})     # all a hollow one differs by
def all_():
    F = {}
    for lv in (1, 2, 3):
        for w in 'rdu':
            for p in ('walk1', 'walk2', 'wind', 'hit'): F[f'{p}_{lv}_{w}'] = held(w, p, lv)
        for i, high in enumerate((9, 14)):                         # only what of him is chalk so far, laid over him
            q = held('r', 'walk1', lv); F[f'fx_climb{i + 1}_{lv}'] = Cell({p: v for p, v in chalk(q, high).px.items() if p[1] > -16})
        for i, c in enumerate(dusts(lv)[1:]): F[f'dust{i + 1}_{lv}_r'] = c             # the first is the statue with its claw up
        for name, pose in STATUES.items():
            for w in 'dr':
                q = held(w, pose, lv); F[f'fx_whole_{name}_{w}_{lv}'] = chalk(q); F[f'fx_hole_{name}_{w}_{lv}'] = hole(chalk(q), husk(w, lv, 0, pose))
                F[f'fx_eyes_{name}_{w}_{lv}'] = Cell({p: 'W' for p in q.eyes}, True)
    for w in 'rdu': F[f'fx_claws_{w}'] = claws(w, 3)
    bits = sorted((Cell(px) for px, _, _ in parts(husk('d'), 17, 6)), key=lambda c: -len(c.px))[:7]
    for i, c in enumerate(bits): F[f'fx_piece{i + 1}'] = ground_(c)
    for i in (1, 2): F[f'fx_rubble{i}'] = rubble(i)
    return F
