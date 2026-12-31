# set_DK_18c.py: set_DK_18b with the man of DK_l5 and DK_a4 (the user 2026-12-31: "the body of G should be the body of B and C"): black smoke, cold blue eyes, blue and violet edges; crown, hands, heap and every move are 18b's px
from parts5_DK_l5 import *
base = again('DK_18b')
NAME, LEVELS, FLOATS, LIFT_ = base.NAME, base.LEVELS, True, base.LIFT_
LINE = 'A king of black smoke who has never touched the ground. The buried have to carry him.'
CLOTH = dict(W='y', s='n', y='b', o='n', u='k', w='k', b='n', r='n')
MAN = dict(W='b', s='b', y='b', o='n', u='n', w='k', b='n', p='n', r='n')
FRONT = ((.14, 'b'), (.36, 'n'), (.64, 'k'), (.86, 'n'), (2, 'k'))       # the masses of DK_l5's cloth: a cold side, a black middle, a violet edge
def smoked(px, m):                                     # the lit edges lie inside the ink: his outline stays 18b's
    o = {p: m.get(c, c) for p, c in px.items()}; within = {p: c for p, c in o.items() if all((p[0] + a, p[1] + b) in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))}; return {**o, **edged(within)}
def man(fr, key):
    h = smokehead(fr); o = {p: 'k' if fr.dir != 'down' and fr.part.get(p) == 'cloth' and c == 's' else c for p, c in MAN_(fr, key).items() if p not in h}; return {**smoked(o, MAN), **h}
MAN_, CAPE_, SHOES_, BEAR_ = base.man, base.cape, base.shoes, base.bearer
base.man = man
def cape(fr, *a):                                      # where 18b has its gold hem, the violet hem of DK_h3: it parts him from the heap
    px = CAPE_(fr, *a); hem = {p for p, c in px.items() if c in 'so' and any((p[0], p[1] + n) not in px for n in (1, 2, 3))}; o = dict(px)
    if fr.dir == 'down':
        for y in {y for _, y in px}:
            r = [x for x, v in px if v == y]; a_, z = min(r), max(r)
            for x in r:
                if px[x, y] != 'k' or (x - a_) / max(1, z - a_) < .36: o[x, y] = next(c for u, c in FRONT if (x - a_) / max(1, z - a_) <= u) if (x * 3 + y) % 11 else 'k'
        o.update({p: 'k' for p in px if any((p[0] + i, p[1] + j) not in px for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))})
    o = smoked(o, CLOTH); o.update({p: 'p' for p in hem}); return o
base.cape = cape
base.shoes = lambda *a: {p: dict(s='b', o='n').get(c, c) for p, c in SHOES_(*a).items()}
base.bearer = lambda *a, **k: {p: 'bn'[c == 'o'] if c in 'so' else c for p, c in BEAR_(*a, **k).items()}
KING_ = base.king
base.king = lambda *a, **k: {p: 'W' if c == 's' else c for p, c in KING_(*a, **k).items()}      # he looks down with the same cold eyes
dress = base.dress
