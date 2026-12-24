# ground.py: the berserker with arms gone, what he hacks off, the axe's way through the air and him on his back, for the game's sheet
import math
from show import Cell, ink, rot, ground_
import draw
LEFT = dict(three=('low', 'back'), two=('back',))          # which arms are left beside the one with the axe
def smear():                                    # the axe's way from over him to the ground, bright where it is now
    px = {}; a0, a1 = -34, 74; sx, sy = draw.SHOULDER['r']
    for i in range(121):
        u = i / 120; a = math.radians(a0 + (a1 - a0) * u - 48)
        for j in range(round(20 * u) + 1): r = 29 - j / 2; px[round(sx + math.cos(a) * r), round(sy + math.sin(a) * r)] = 'W' if r > 27 else 's' if u > .7 else 'o' if u > .35 else 'r'
    return Cell(px, True)
def alone(n):                                   # an arm on the ground, on its own middle
    q = ground_(draw.part('r', n)).px; xs, ys = [x for x, _ in q], [y for _, y in q]; mx, low = (min(xs) + max(xs)) // 2, max(ys)
    return Cell({(x - mx, y - low): v for (x, y), v in q.items()})
def lies(): return ground_(rot(draw.held('r', 'wind', (), -78), -90))
def all_():
    F = {}
    for w in 'rdu':
        for n, have in LEFT.items(): F[f'{n}1_{w}'] = draw.held(w, 'walk1', have, 0); F[f'{n}2_{w}'] = draw.held(w, 'walk2', have, 0); F[f'{n}_wind_{w}'] = draw.held(w, 'wind', have, -34)
        F[f'one2_{w}'] = draw.held(w, 'walk2', (), 0)
    F['fx_smear'] = smear(); F['fx_lies'] = lies()
    for n in draw.ALL: F[f'fx_{n}'] = alone(n)
    return F
