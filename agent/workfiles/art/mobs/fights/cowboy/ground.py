# ground.py: the cowboy for the game's sheet: his bike alone (as it stands, on its hind wheel, its eyes out), the rope's twine by two px,
# the loop on the turf, a tyre's mark five ways, the lamp's beam in blots, his skull as it rolls, a rib
import math
from show import Cell, ink
import draw
LEFT = ('bike_r', 'bike_u')
def tilted(px, deg, o):                         # turned round o, sampled back so that no hole stays
    a = math.radians(-deg); c, s = math.cos(a), math.sin(a); out = {}
    for y in range(-52, 14):
        for x in range(-44, 44):
            u, v = x - o[0], y - o[1]; q = (round(o[0] + u * c - v * s), round(o[1] + u * s + v * c))
            if q in px: out[x, y] = px[q]
    return out
def hoop(rx, ry):                               # the cut loop as it lies, a tail of rope to it
    px = {}
    for i in range(48):
        a = i / 24 * math.pi; p = (round(math.cos(a) * rx), round(math.sin(a) * ry)); px[p] = 'o' if i % 6 > 3 else 's'
    for i in range(8): px[rx + i, round(math.sin(i * .7))] = 's' if i // 2 % 2 else 'o'
    return px
def rut(way):                                   # a tyre's mark, broken: across, a little down, down as much, steep, down; mirrored in the game
    d, n = (((2, 0), 16), ((2, 1), 15), ((2, 2), 12), ((1, 2), 15), ((0, 2), 16))[way]
    return {((i - n // 2) * d[0] // 2, (i - n // 2) * d[1] // 2): 'w' for i in range(n) if (i * 7) % 5 > 0}
def blot(w, h, core): return {(x, y): 'W' if core and abs(x) <= w - 2 and abs(y) <= h - 1 else 's' for x in range(-w, w + 1) for y in range(-h, h + 1) if (x / (w + .4)) ** 2 + (y / (h + .4)) ** 2 <= 1}
def rot4(px, r): return {((x, y), (-y, x), (-x, -y), (y, -x))[r]: v for (x, y), v in px.items()}
def low(px): m = max(y for _, y in px); a = (min(x for x, _ in px) + max(x for x, _ in px)) // 2; return Cell({(x - a, y - m): v for (x, y), v in px.items()})
def all_():
    F = draw.load(); r = F['bike_r'].px; dark = {q: 'k' if v == 'r' else v for q, v in r.items()}
    out = {'fx_bike_r': Cell(dict(r)), 'fx_bike_u': F['bike_u'], 'fx_bike_rears': Cell(tilted(r, -24, (-14, -4))), 'fx_bike_dark': Cell(dark)}
    out |= {'fx_twine1': Cell({(0, 0): 's', (1, 0): 's', (0, 1): 'o', (1, 1): 'o'}), 'fx_twine2': Cell({(0, 0): 's', (1, 0): 'o', (0, 1): 'u', (1, 1): 'u'}), 'fx_twine_lit': Cell({(0, 0): 'W', (1, 0): 'W', (0, 1): 's', (1, 1): 's'}, True)}
    out |= {'fx_lasso': Cell(hoop(7, 2))} | {f'fx_rut{w + 1}': Cell(rut(w)) for w in range(5)}
    out |= {f'fx_beam{k + 1}': Cell(blot(*b), True) for k, b in enumerate(((2, 1, 1), (3, 2, 1), (4, 2, 0)))}
    s = F['fx_skull'].px; out |= {f'fx_skull{q + 1}': low(rot4(s, q)) for q in range(1, 4)}
    out['fx_rib'] = Cell(ink({(-3, -1): 'W', (-3, 0): 'W', (-2, 1): 's', (-1, 1): 'W', (0, 1): 'W', (1, 1): 's', (2, 0): 'W', (2, -1): 'W'}))
    return out
