# ground.py: the wolves for the game's sheet: the leader's scar alone, laid over the plain wolf, and the rings of his call
import math
import draw
from show import Cell
SCARRED = ('walk1', 'walk2', 'wind', 'hit', 'call', 'dead')
def slash(q):                                   # from the side: two px wide across the mane's light patch
    P = [p for p, v in q.px.items() if v == 'u' and p[0] < 5]; top = min(y for _, y in P); P = [p for p in P if p[1] < top + 8]
    cx, cy = round(sum(x for x, _ in P) / len(P)), round(sum(y for _, y in P) / len(P))
    return Cell({(x, y): 'r' for (x, y), v in q.px.items() if v != 'k' and abs(y - cy) < 6 and (x - cx) + (y - cy) in (0, 1)})
def scars(F):                                   # only the px the scar recolours
    S = draw.scarred(F); out = {}
    for pose in SCARRED:
        for w in 'rdu':
            n = f'{pose}_{w}'
            if n not in F: n = pose if w == 'r' and pose in F else None
            if n: out[f'fx_scar_{pose}_{w}'] = slash(F[n]) if w == 'r' else Cell({p: v for p, v in S[n].px.items() if F[n].px[p] != v})
    return out
def eyes(F, red):                               # seen by night: the one of the side, the two slits from before
    out = {}
    for pose in ('walk1', 'walk2', 'wind', 'hit'):
        P = F[f'{pose}_r'].px; at = min((p for p, v in P.items() if v == 's' and p[0] >= 8 and P.get((p[0] - 1, p[1])) == 'w'), key=lambda p: p[1])
        D = F[f'{pose}_d'].px; slits = [p for p, v in D.items() if v == 's' and 4 <= abs(p[0]) <= 5 and all(D.get((x * (1 if p[0] > 0 else -1), p[1])) == 's' for x in (4, 5))]
        assert len(slits) == 4, (pose, slits)
        for w, px in (('r', [at]), ('d', slits)): out[f"fx_{'red' if red else 'eyes'}_{pose}_{w}"] = Cell({p: 'r' if red else 's' for p in px}, True)
    return out
def ring(k):                                    # the film's: two arcs off the muzzle, the outer one dotted
    return Cell({(round(math.cos(math.radians(q)) * r * 1.2), round(-math.sin(math.radians(q)) * r)): 'W' if r < 11 else 'y' for r in (k + 2, k + 11) for q in range(35, 146, 5 if r < 11 else 9)}, True)
def all_():
    F = draw.load(); return scars(F) | eyes(F, False) | eyes(F, True) | {f'fx_ring{n + 1}': ring(k) for n, k in enumerate((0, 2, 4, 6, 8))}
