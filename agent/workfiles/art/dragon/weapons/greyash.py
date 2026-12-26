"""the ruff's ash in grey (round 4, the second reading of his "greyish and not dark"): element.py's b2 px for px in shape, another ramp: snow in the light, sky and peach, navy and rust as checkers: grey at 1x"""
import element, element_ash, element_kit, element_swap as swap
from arena import Cell
def grey(px, glow=False):
    out = {}
    for (x, y), v in px.items():
        if v not in 'knw': out[x, y] = v; continue
        rim = sum((x + a, y + b) not in px for a, b in ((1, 0), (-1, 0), (0, 1))); top = (x, y - 1) not in px
        out[x, y] = 'W' if top and v != 'k' else 'n' if rim and v == 'k' else ('ye' if v != 'k' else 'nu')[(x + y) % 2]
    return Cell(out, glow)
class Grey(element.Ash): pass
def clip(fn):
    def go(L):
        was = [(m, m.Cell) for m in (element_ash, element_kit) if hasattr(m, 'Cell')]
        for m, _ in was: m.Cell = grey
        try: return swap.run(fn, L, Grey(L))
        finally:
            for m, c in was: m.Cell = c
    return go
SCENES = {n[:-1] + 'b2': clip(element.BASE[n]) for n in element.BASE if n.endswith('_b') and not n.startswith('arms')}
LEVELS = {n: (3,) for n in SCENES}
