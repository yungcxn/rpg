# ground.py: the imps for the game's sheet: what the great fire leaves standing of them, soot with the eyes still white, open and shut
import draw
from show import Cell
SOOT = dict(w='k', n='k', r='n', b='n', o='w', s='w', u='w', W='u')
def soot(q, shut, eyes):                        # the film's: burnt black where he was; `eyes` the rows they are in
    return Cell({(x, y): ('k' if shut else 'W') if v == 'W' and abs(x) < 6 and eyes[0] < y < eyes[1] else SOOT.get(v, v) for (x, y), v in q.px.items()})
def all_():
    F = draw.load(); out = {}
    for name, pose, eyes in (('sits', 'burnt_d', (-15, -8)), ('stands', 'scream_d', (-19, -8))):
        for lid in ('', '_shut'): out[f'fx_{name}{lid}'] = soot(F[pose], lid, eyes)
    return out
