# set_DK_l5.py: DK_l3 with another man in front (the user 2026-12-30: his 4C, the man in the look of DK_h3): black smoke, cold blue eyes; the shadow, its hand and both crowns are DK_l3's px
from parts5_DK_l5 import *
base = again('DK_l3')
from parts3_DK_l3 import *
NAME = base.NAME
LINE = 'A king of black smoke, and behind him his own shadow has got up. The gold goes out of his crown and into the crown of the shadow.'
LEVELS = base.LEVELS
FRONT = [(0, 0, 'b'), (.16, .14, 'n'), (.4, .3, 'k'), (.62, .68, 'n')]                     # the masses of DK_h3: a blue edge, a broad cold side, a black middle, a violet edge
BACK = [(0, 0, 'b'), (.16, .12, 'n'), (.42, .34, 'k'), (.58, .56, 'n'), (.74, .7, 'k')]
def man(fr, level, t):                                # DK_l3's man, every px where it was: only his letters are new
    d, b = fr.dir, fr.bob; sw = swing(fr, t, 1.5, .6, .4)
    feet = {p: {'r': 'n', 'u': 'n', 'w': 'k', 'o': 'b'}.get(c, c) for p, c in fr.px.items() if p[1] > -4}
    if d == 'right': C = cloth(span([(-11, -5, 3), (-7, -6, 3), (0, -9, 3)], b, sw), [(0, 0, 'b'), (.22, .2, 'n'), (.5, .46, 'k'), (.66, .62, 'n')], 1.2)
    else: C = cloth(span([(-11 - (d == 'up'), -5, 4), (-8, -7, 6), (0, -9, 8)], b, sw), FRONT if d == 'down' else BACK, 2.4)
    C = edged(C)
    if d == 'down':
        for x, y in list(C):
            w = 1.2 + 2.2 * max(0, (y + 9) / 9); m = -.5 + sw((y + 10) / 10)
            if y > -10 + b and abs(x - m) <= w: C[x, y] = 'k'
    if level == 3: C.update({p: 'y' for p, c in C.items() if c == 'b' and p[1] < -7 + b})   # as on DK_h3: the pale crown lights the shoulder under it
    if level > 1: C = climb(C, (0, -2, -3)[level - 1], t)
    neck = {p: 'k' for p, c in fr.px.items() if c == 'r' and fr.head[3] < p[1] <= -10 + b}
    cr = OLD(fr, level, t)[1]
    if level == 3 and cr: low = max(y for _, y in cr); cr = {(x, y): ('b' if x < 0 else 'n') if y == low - 1 + (cr[x, y] != 'k' and (x, y + 1) not in cr) and c in 'Wy' else c for (x, y), c in cr.items()}     # a dark rim: a crown, no teeth under the shadow's eyes
    if d == 'up' and level > 1: cr = {}               # from behind the shadow hides it, no sliver of it at the side
    return put(feet, ink4(C), neck, smokehead(fr, t % N == 3)), cr
OLD, base.man = base.man, man
dress = base.dress
