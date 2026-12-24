# ground.py: his three trees come down every way he can run, for the game's sheet: aside (left mirrors right), away from the
# eye, toward it. the film's own falls are kept where it has one; k 0 is the standing frame, so no fall starts with it
import math
from show import Cell, ink, rot
import draw
from draw import P, ell, tube, turned, CUT, BARK, NEEDLE, LEAF, PALE
KS = dict(side=(.1, .28, .52, .8, 1), up=(.28, .52, .8, 1), down=(.28, .52, .8, 1))
def tipped(way, k):                             # a point x across, u over the cut, on the screen
    if way == 'side':
        at = (-3 * k, -CUT + (CUT - 5) * k ** 3); f = turned((0, 0), -90 * k); return lambda x, u: tuple(a + b for a, b in zip(f(x, -u), at))
    w = -1 if way == 'up' else 1; base = -CUT + (CUT - 8) * k ** 3 - 4 * k ** 3 if w < 0 else -CUT * (1 - k ** 3); return lambda x, u: (x, base + draw.lean_(u, k, w))
def disc(p, f, a): x, y = f(0, 0); return p.solid(ell(x, y, a, 2 + a * .5), 'o', 's', 'W', d=1)
def pine(way, k):
    if way == 'side': return draw.pine(k, 'top')
    p = P(); f = tipped(way, k); trunk = lambda: p.shape(BARK, f(-4, -1), f(4, -1), f(3, 10), f(-3, 10), d=2)
    if way == 'down' or k < .4: trunk()
    skirts = ((5, 13, 15), (15, 11, 15), (25, 8.6, 13), (34, 6, 13))
    if k > (.6 if way == 'up' else .5):                           # seen along the trunk a skirt is a ragged round, the nearer over the farther
        for u, w, h in skirts if way == 'down' else skirts[::-1]:
            x, y = f(0, u + h * .4); n = 18; r = [1 if i % 2 else .82 for i in range(n)]
            p.shape(NEEDLE, *[(x + math.cos(math.tau * i / n) * w * r[i], y + math.sin(math.tau * i / n) * w * .56 * r[i]) for i in range(n)], d=2)
        if way == 'up': disc(p, f, 4.4)
        else: x, y = f(0, 46); p.dots('l', (x, y), (x - 1, y))
        return p
    for u, w, h in skirts:
        n = 7; hem = [f(-w + 2 * w * i / n, u - (2.4 if i % 2 == 0 else -.6) + abs(i / n - .5) * 3) for i in range(n + 1)]
        p.shape(NEEDLE, *hem, f(w * .36, u + h * .62), f(0, u + h), f(-w * .36, u + h * .62), d=2)
        for x0 in (-w * .3, w * .25): p.mark(tube((*f(x0, u + 6), .5), (*f(x0 * 1.5, u + 2), .5)), 'n')
    if way == 'up' and k > .4: disc(p, f, 4.4)
    return p
def apple(way, k):
    if way == 'up': return draw.apple(k, 'top')
    p = P(); f = tipped(way, k); trunk = lambda: (p.limb(BARK, (*f(0, 0), 4.6), (*f(0, 8), 4.2), (*f(0, 15), 4), d=2), p.limb(BARK, (*f(0, 12), 2.4), (*f(-7, 19), 1.6)), p.limb(BARK, (*f(0, 12), 2.4), (*f(7, 19), 1.6)))
    trunk()
    for x, u, a, b in ((-9, 20, 7, 5.6), (9, 19, 7, 5.6), (0, 22, 9, 7), (-7, 28, 7, 6), (7, 28, 7.4, 6), (0, 33, 7, 5)): p.solid(ell(*f(x, u), a, b), *(LEAF if k < .9 else ('n', 'g', 'g')), d=2)
    for x, u in ((-11, 20), (-5, 29), (2, 21), (10, 18), (7, 28), (-1, 34)): x, y = f(x, u); p.dots('r', (x, y), (x + 1, y), (x + 1, y + 1), (x, y + 1)); p.dots('i', (x, y))
    return p
def birch(way, k):
    if way == 'down': return draw.birch(k, 'top')
    p = P(); f = tipped(way, k); a, b = f(0, 0), f(0, 26)
    def trunk():
        p.limb(('b', 'W', 'W'), (*a, 2.2), (*b, 2), d=1)
        for i, u in enumerate(range(4, 26, 4)): p.dots('k', f(-1.4 if i % 2 else .6, u))
    trunk() if way == 'side' or k < .4 else None
    crown = ((2, 17, 2.8, 2.2), (-7, 20, 3.4, 2.8), (3, 23, 3.6, 3), (-3, 25, 4.2, 3.4), (-9, 27, 3.4, 3), (1, 30, 4, 3.4), (-6, 32, 4.4, 3.6), (-1, 36, 4, 3.4), (-5, 39, 3.4, 3), (-2, 43, 2.4, 2.4))
    for x, u, r, s in crown if way == 'side' or k < .4 else crown[::-1]: p.solid(ell(*f(x, u), r, s), *PALE, d=1, edge=False)
    for x, u, r, s in crown[::2]: x, y = f(x, u); p.mark(tube((x - 2, y + 2, .5), (x + 2, y + 3, .5)), 'n')
    if way == 'up' and k >= .4: trunk(); disc(p, f, 2.6)
    return p
TREES = dict(pine=pine, apple=apple, birch=birch)
LEFT = tuple(f'fx_{n}_{i}' for n in TREES for i in range(6))
def tops():                                     # what his own saw takes off the legs, tipping away from it; stood where the legs stand
    top = {(x, y + 16): v for (x, y), v in draw.load()['fear_r'].px.items() if y < -15}; top.update({(x, 0): 'o' for x, y in list(top) if y == 0 and top[x, y] != 'k'}); out = {}
    for i, k in enumerate(draw.FALL[:5]):
        q = rot(Cell(top), -97 * k) if i else Cell(top); dx, dy = round(-24 * k * k - 4 * (i > 0)), -round(17 * (1 - k * k)); out[f'fx_top{i}'] = Cell({(x + dx, y + dy): v for (x, y), v in q.px.items()})
    return out
def all_():
    return tops() | {f'fx_{n}_{way}{i + 1}': Cell(ink(f(way, k).px)) for n, f in TREES.items() for way in KS for i, k in enumerate(KS[way])}
if __name__ == '__main__':
    F = all_(); draw.contact([(k, F[k]) for k in F], '/home/can/Documents/rpg/agent/scratch/mobs/check/lumberjack_falls.png', 6, 330)
    n = 0
    for q in F.values(): xs, ys = [x for x, _ in q.px], [y for _, y in q.px]; n += -(-(max(xs) - min(xs) + 1) // 16) * -(-(max(ys) - min(ys) + 1) // 16)
    print('tiles', n)
