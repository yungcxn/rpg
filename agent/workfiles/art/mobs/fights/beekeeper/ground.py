# ground.py: the beekeeper for the game's sheet: a bee and the streak behind it by the swarm's quickness and way, the swarm's shade,
# comb that breaks off, how he goes over with his back torn open, the honey under him, his eyes by night
import math, random
from show import Cell, ink, rot, ground_, parts
import draw
def bee(wing): return {(0, 0): 's', (1, 0): 'k', (2, 0): 's', (wing, -1): 'W', (1 + wing, -1): 'W'}
WAYS = dict(r=(1, 0), rd=(1, 1), d=(0, 1), ru=(1, -1), u=(0, -1))         # the way it flies; the left ones mirror
def streaked(k, way, wing):                     # yellow, orange, red: the quicker the longer
    dx, dy = WAYS[way]; n = 3 * k + 1; n = n if dx * dy == 0 else round(n * .75); px = {}
    for i in range(1, n + 1): px[(0 if dx > 0 else 1) - dx * i, -dy * i] = 's' if i < 4 else 'o' if i < 7 else 'r'
    return Cell(px | bee(wing), True)
def shade(odd): return Cell({(x, y): 'g' for x in range(-13, 14) for y in range(-5, 6) if (x / 13) ** 2 + (y / 5) ** 2 < 1 and (x + y) % 2 == odd})
def lump(): return Cell(ink({q: 'w' if q in ((0, -2), (3, -1), (1, 1)) else 's' if q[1] < -1 else 'o' for q in draw.ell(1, -1, 3.2, 2.8)}))
def wax():                                      # the hive in pieces, as it bursts
    out = [Cell(ink(px)) for px, _, _ in parts(Cell({p: v for p, v in draw.hive('u').items() if v != 'k'}), 13, 4)]
    return sorted(out, key=lambda c: -len(c.px))[:6]
def pool(r):
    f = lambda a, b, q: (a / max(1, q)) ** 2 + (b / max(1, q * .34)) ** 2
    return Cell({(a, b): 's' if (a + 2) ** 2 / 20 + (b + 1) ** 2 < 1.6 and r > 9 else 'o' if f(a, b, r - 1) < 1 else 'u' for a in range(-20, 21) for b in range(-8, 9) if f(a, b, r) < 1 + .12 * math.sin(a * .9)})
def eyes():                                     # the lit px in the dark of the socket
    out = {}
    for k, c in draw.load().items():
        if k[-2:] not in ('_r', '_d'): continue
        px = {p: 's' for p, v in c.px.items() if v == 's' and p[1] < -26 and all(c.px.get((p[0] + d, p[1])) == 'k' for d in (-1, 1))}
        if px: out[f'fx_eyes_{k}'] = Cell(px, True)
    return out
def all_():
    limp = draw.held('r', 'limp', True); F = {'openhit_r': draw.held('r', 'hit', True), 'openhit_d': draw.held('d', 'hit', True)}
    for i in (0, 1): F[f'fx_bee{i + 1}'] = Cell(bee(i), True); F[f'fx_shade{i + 1}'] = shade(i)
    for k in (1, 2, 3):
        for w in WAYS:
            for i in (0, 1): F[f'fx_fast{k}_{w}{i + 1}'] = streaked(k, w, i)
    F['fx_lump'] = lump(); F['fx_falls1'] = ground_(rot(limp, 28)); F['fx_falls2'] = ground_(rot(limp, 62)); F['fx_lies'] = ground_(rot(limp, 90))
    for i, c in enumerate(wax()): F[f'fx_wax{i + 1}'] = ground_(c)
    for i, r in enumerate((6, 12, 17)): F[f'fx_pool{i + 1}'] = pool(r)
    return F | eyes()
LEFT = ('dead',)
if __name__ == '__main__':
    from draw import contact
    contact(list(all_().items()), '/home/can/Documents/rpg/agent/scratch/mobs/check/bee_ground.png', 8, 200)
