# the bear out of tubes and polygons; writes cells.txt. feet row -1, facing right
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'ram'))
from kit import *
FUR, FAR, SNOUT = ('w', 'w', 'u'), ('w', 'w', 'w'), ('u', 'u', 'o')
def claws(f, x, y, way=1, n=3):
    for i in range(n): f.dots('W', (x + way * i * 2, y), (x + way * i * 2, y - 1))
def leg(f, a, b, c, far=False, r=(4.4, 3.6, 3.2)):
    f.solid(tube((*a, r[0]), (*b, r[1]), (*c, r[2]), smooth=False), *(FAR if far else FUR), d=2, up=1)
    x, y = math.floor(c[0]), math.floor(c[1]); f.solid(tube((x, y + .5, 2.6), (x + 3.4, y + .8, 2.2), smooth=False), *(FAR if far else FUR), d=1, up=1)
    if not far: f.dots('s', (x + 3, y + 2), (x + 5, y + 2), (x + 1, y + 2))
def paw(f, a, b, c, far=False):                          # an arm held up: bent, the paw hangs, claws down
    f.solid(tube((*a, 4.4), (*b, 3.8), (*c, 3.4), smooth=False), *(FAR if far else FUR), d=2, up=1); x, y = math.floor(c[0]), math.floor(c[1])
    for i in (0, 2, 4): f.dots('W', (x + i - 1, y + 3 - i // 3), (x + i - 1, y + 4 - i // 3)); f.dots('k', (x + i - 1, y + 5 - i // 3), (x + i, y + 4 - i // 3))
def head(f, at, turn=0, jaw=0):
    p = lambda *q: poly(*q, at=at, turn=turn); m = lambda x, y: tuple(math.floor(v) for v in on(at, turn, x, y))
    if jaw:
        f.solid(poly((1, 3), (12, 4), (12, 7), (3, 8), at=at, turn=turn + jaw), *FUR, d=1, up=1)
        f.part(poly((3, 2), (12, 2), (11, 5.4), (3, 5), at=at, turn=turn + jaw * .55), 'r', False)
    f.solid(p((-7, -4), (-3, -7), (2, -6.4), (5, -3), (9, -2.4), (13, -2), (13.6, 2.6), (8, 4.6), (2, 7), (-5, 6)), *FUR, d=2, up=1)
    f.solid(p((6, -2.4), (13, -2), (13.6, 2.6), (8, 4.4), (5.4, 2)), *SNOUT, d=1, up=1, edge=False)
    ear = on(at, turn, -3.4, -7); f.solid(tube((*ear, 2.8), (ear[0] + .2, ear[1] + .2, 2.4), smooth=False), 'w', 'u', 'u', d=1, up=1); f.mark(tube((ear[0] + .4, ear[1] + .6, 1.3), (ear[0] + .6, ear[1] + .6, 1.3), smooth=False), 'w')
    f.part(p((11.4, -2.6), (14, -2.2), (14, .6), (11.8, .4)), 'k', False)
    e = m(3, -2.6); f.dots('s', e); f.dots('k', (e[0] - 1, e[1]), (e[0] + 1, e[1]), (e[0], e[1] - 1), (e[0] + 1, e[1] - 1))
    if jaw: f.dots('W', m(12, 3.4), m(12, 4.4), m(9, 4.6), m(7, 5.2)); q = on(at, turn + jaw, 11, 3); f.dots('W', q, (q[0], q[1] - 1))
def shag(f, *at):                                       # tufts: three px of light that hang the way the fur lies
    for x, y in at: f.mark({(x, y), (x + 1, y), (x + 1, y + 1), (x + 2, y + 1), (x + 2, y + 2)}, 'u')
def side(p):
    f = Fig()
    for k in ('ff', 'hf'): (paw if p.get('up') and k == 'ff' else leg)(f, *p[k], True)
    f.solid(tube(*p['body']), *FUR, d=4, up=2)
    shag(f, *p.get('shag', ()))
    if 'belly' in p: f.solid(tube(*p['belly']), 'u', 'o', 'o', d=2, up=1, edge=False)
    if p.get('over'): head(f, *p['head'])
    for k in ('hn', 'fn'): (paw if p.get('up') and k == 'fn' else leg)(f, *p[k])
    if not p.get('over'): head(f, *p['head'])
    return f.cell()
L = lambda *a: list(a)
W1 = dict(body=L((-12, -14, 8), (-4, -15, 8.4), (5, -18, 9), (11, -17, 7)), head=((17, -14), 12), hn=L((-13, -11), (-16, -7), (-14, -3.6)), hf=L((-9, -9), (-6, -6), (-4, -3.6)),
          fn=L((6, -12), (7, -8), (5, -3.6)), ff=L((10, -11), (13, -7), (15, -3.6)))
W2 = dict(shift(W1, 0, -1, ('body',)), head=((17, -15), 14), hn=L((-13, -11), (-11, -7), (-7, -3.6)), hf=L((-9, -9), (-13, -6), (-15, -4.6)), fn=L((6, -12), (10, -8), (12, -3.6)), ff=L((10, -11), (8, -7), (5, -4.6)))
W1['shag'] = ((-12, -17), (-6, -13), (-3, -19), (3, -15), (6, -21), (-1, -10), (11, -13)); W2['shag'] = [(x, y - 1) for x, y in W1['shag']]
WIND = dict(body=L((-4, -11, 8), (-3, -19, 8.8), (0, -28, 8.6), (2, -33, 6)), belly=L((3, -10, 3.4), (4.4, -17, 4.6), (5.4, -25, 3.6)), head=((5, -40), -16, 26), shag=((-9, -16), (-7, -23), (-5, -29), (-10, -10)),
            hn=L((-5, -8), (-6, -6), (-6, -3.6)), hf=L((3, -8), (6, -6), (6, -3.6)), fn=L((-2, -28), (5, -23), (11, -26)), ff=L((6, -30), (14, -26), (20, -29)), up=True)
HIT = dict(body=L((-15, -18, 8), (-7, -18, 8.4), (3, -17, 9), (9, -16, 7)), head=((13, -17), 10, 30), shag=((-14, -21), (-7, -20), (-3, -14), (2, -18), (-10, -13)),
           hn=L((-16, -14), (-20, -9), (-17, -3.6)), hf=L((-11, -12), (-11, -7), (-9, -3.6)), fn=L((4, -14), (11, -8), (17, -3.6)), ff=L((9, -13), (19, -9), (25, -4.6)), over=True)
def dead():
    f = Fig(); leg(f, (12, -9), (15, -15), (12, -20), True, (4, 3.2, 2.8)); leg(f, (-9, -9), (-13, -14), (-14, -18), True, (4, 3.2, 2.8))
    f.solid(tube((-11, -7, 6.6), (-2, -8, 7.6), (8, -7.4, 6.8)), *FUR, d=3, up=1); f.solid(tube((-9, -11, 2.4), (-1, -12.4, 3), (8, -11, 2.4)), 'u', 'o', 'o', d=2, up=1, edge=False)
    leg(f, (-12, -7), (-16, -11), (-13, -15), False, (4, 3, 2.6)); leg(f, (9, -7), (8, -13), (5, -17), False, (4, 3, 2.6))
    f.solid(poly((12, -11), (18, -12), (23, -8), (30, -7), (30, -3), (23, -1), (13, -1)), *FUR, d=2, up=1); f.solid(poly((23, -7), (30, -6.4), (30, -3), (23, -2)), *SNOUT, d=1, up=1, edge=False)
    f.dots('k', (28, -7), (29, -7), (29, -6), (21, -7), (22, -6), (21, -5), (20, -6)); f.dots('r', (26, -2), (27, -2), (26, -1), (27, -1), (28, -1)); return f.cell()
def front(p):                                           # seen from before: head low between the shoulders, or stood up
    f = Fig(); up = p.get('up')
    for x, y in p['back']: f.solid(tube((x * .8, y - 5, 4), (x, y, 3.2), smooth=False), *(FAR if not up else FUR), d=1, up=1); f.dots('s', *[(math.floor(x) + i, math.floor(y) + 2) for i in (-2, 0, 2)]) if up else None
    f.solid(tube(*p['body']), *FUR, d=3, up=2)
    if up: f.solid(tube(*p['belly']), 'u', 'o', 'o', d=2, up=1, edge=False)
    shag(f, *p.get('shag', ()))
    for a, b, c in p['arms']:
        f.solid(tube((*a, 4.4), (*b, 3.8), (*c, 3.6), smooth=False), *FUR, d=2, up=1); x, y = math.floor(c[0]), math.floor(c[1])
        for i in (-2, 0, 2): f.dots('W' if up else 's', (x + i, y + (-4 if up else 2)), *([(x + i, y - 3)] if up else []))
    hx, hy = p['head']; j = p.get('jaw', 0)
    for s in (-1, 1): f.solid(tube((hx + s * 7 - .5, hy - 5, 2.3), (hx + s * 7 - .3, hy - 5, 2.3), smooth=False), 'w', 'u', 'u', d=1, up=1); f.mark({(math.floor(hx + s * 7 - .5), hy - 5), (math.floor(hx + s * 7 - .5), hy - 4)}, 'w')
    f.solid(poly((hx - 8, hy - 3), (hx - 4, hy - 6), (hx + 4, hy - 6), (hx + 8, hy - 3), (hx + 8, hy + 3), (hx + 5, hy + 7 + j), (hx - 5, hy + 7 + j), (hx - 8, hy + 3)), *FUR, d=2, up=1)
    f.solid(poly((hx - 3, hy - 1), (hx + 3, hy - 1), (hx + 5, hy + 4), (hx + 3, hy + 6.4), (hx - 3, hy + 6.4), (hx - 5, hy + 4)), *SNOUT, d=1, up=1, edge=False)
    f.part({(x, y) for x in (hx - 2, hx - 1, hx, hx + 1) for y in (hy, hy + 1)} | {(hx - 1, hy + 2), (hx, hy + 2)}, 'k', False)
    for s in (-5, 4): f.dots('s', (hx + s, hy - 2)); f.dots('k', (hx + s, hy - 3), (hx + s + (1 if s < 0 else -1), hy - 3), (hx + s + (1 if s < 0 else -1), hy - 2), (hx + s, hy - 1))
    if j:
        f.part({(x, y) for x in range(hx - 4, hx + 4) for y in range(hy + 4, hy + 5 + j)}, 'r', False)
        f.dots('W', (hx - 4, hy + 4), (hx - 4, hy + 5), (hx + 3, hy + 4), (hx + 3, hy + 5), (hx - 3, hy + 4 + j), (hx + 2, hy + 4 + j), (hx - 1, hy + 4), (hx, hy + 4))
    return f.cell()
D1 = dict(back=((-8, -4), (8, -5)), body=L((0, -21, 11), (0, -14, 12)), shag=((-8, -24), (-10, -17), (5, -25), (7, -18)), arms=(((-9, -13), (-10, -8), (-9, -3.6)), ((9, -13), (10, -9), (9, -6))), head=(0, -13))
WINDD = dict(up=True, back=((-6, -4), (6, -4)), body=L((0, -30, 9), (0, -22, 9.8), (0, -13, 10)), belly=L((0, -25, 4), (0, -15, 5.6)), shag=((-8, -16), (6, -18), (-8, -23)), arms=(((-8, -29), (-14, -31), (-15, -37)), ((8, -29), (14, -31), (15, -37))), head=(0, -37), jaw=3)
HITD = dict(back=((-7, -12), (7, -12)), body=L((0, -22, 10), (0, -15, 12)), shag=((-6, -27), (3, -28), (-1, -24)), arms=(((-9, -14), (-15, -9), (-14, -4)), ((9, -14), (15, -9), (14, -4))), head=(0, -10), jaw=3)
def back(p):                                            # from behind: the rump, or the broad back stood up
    f = Fig(); hx, hy = p['head']
    for a, b, c in p['arms']: f.solid(tube((*a, 4.4), (*b, 3.8), (*c, 3.6), smooth=False), *FUR, d=2, up=1)
    f.solid(poly((hx - 8, hy + 6), (hx - 7, hy - 3), (hx - 4, hy - 7), (hx + 4, hy - 7), (hx + 7, hy - 3), (hx + 8, hy + 6), (hx, hy + 9)), *FUR, d=2, up=1)
    for s in (-1, 1): f.solid(tube((hx + s * 5.4 - .5, hy - 6, 2.3), (hx + s * 5.4 - .3, hy - 6, 2.3), smooth=False), *FUR, d=1, up=1)
    f.solid(tube(*p['body']), *FUR, d=3, up=2); shag(f, *p.get('shag', ()))
    for x, y in p['legs']: f.solid(tube((x * .8, y - 5, 4.6), (x, y, 3.8), smooth=False), *FUR, d=2, up=1)
    t = p['tail']; f.solid(tube((t[0], t[1], 2), (t[0], t[1] + 2, 1.8), smooth=False), 'w', 'u', 'u', d=1, up=1); return f.cell()
U1 = dict(head=(0, -28), arms=(((-9, -13), (-11, -8), (-11, -5)), ((9, -13), (11, -8), (11, -4))), body=L((0, -20, 10), (0, -13, 11)), shag=((-8, -20), (4, -22), (-3, -16), (6, -15)), legs=((-6, -4), (6, -6)), tail=(0, -13))
WINDU = dict(head=(0, -38), arms=(((-8, -29), (-14, -31), (-15, -37)), ((8, -29), (14, -31), (15, -37))), body=L((0, -30, 9.4), (0, -21, 10), (0, -13, 9.6)), shag=((-8, -28), (3, -30), (-4, -23), (5, -20), (-7, -16)), legs=((-6, -4), (6, -4)), tail=(0, -10))
HITU = dict(head=(0, -25), arms=(((-9, -17), (-15, -20), (-17, -25)), ((9, -17), (15, -20), (17, -25))), body=L((0, -17, 9.4), (0, -13, 11)), shag=((-8, -17), (4, -18), (-3, -13), (6, -12)), legs=((-8, -4), (8, -4)), tail=(0, -12))
shift1 = lambda c: Cell({(x - 1, y): v for (x, y), v in c.px.items()})
d, u = front(D1), back(U1)
named = [('walk1_r', side(W1)), ('walk2_r', side(W2)), ('wind_r', side(WIND)), ('hit_r', side(HIT)), ('walk1_d', d), ('walk2_d', shift1(d.flip())), ('wind_d', front(WINDD)), ('hit_d', front(HITD)),
         ('walk1_u', u), ('walk2_u', shift1(u.flip())), ('wind_u', back(WINDU)), ('hit_u', back(HITU)), ('dead', dead())]
if __name__ == '__main__': write_cells(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cells.txt'), named)
