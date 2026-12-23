# writes cells.txt: the tyrannosaur of ../../tyrannosaur/body.py: side poses as they were, front and back out of the same tubes and plates
import os, sys; R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path[:0] = [os.path.join(R, 'nightmare')]
from pen import *
sys.path[:0] = [f'{MOBS}/tyrannosaur']; from body import *; import body as T
def hind(f, x, y, far, lean=0):
    s = tube((x, -24 + min(0, y), 6), (x + 3 + lean, -16 + y * .6, 4.4), (x + 2, -9 + y, 2.6), (x + 1, -3 + y, 2.2)) | poly((-6, 0), (-6, -2), (-3, -4), (4, -4), (5, 0), at=(x + 1, y))
    f.solid(s, *(FAR if far else HIDE), d=2, up=1)
    if not far:
        for q in ((x - 2, y - 1), (x + 1, y - 1), (x - 2, y - 2), (x + 1, y - 2)): f.px[q] = 'k'
def skull(f, at, turn, gape):                            # the head of front(), its jaw as wide as asked
    m = lambda p, k, w: [(-x * k, y * w) for x, y in p]; mark = lambda x, y, c: f.px.__setitem__(tuple(math.floor(v) for v in on(at, turn, x, y)), c)
    if gape > 9: f.part(poly((1, -2), (-14, 0), (-12, 7), (-1, 6), at=at, turn=turn - gape * .5), 'r', False)
    f.solid(poly(*m(JAW, .8, 1), at=at, turn=turn - gape), *SAND, d=2, up=1); f.solid(poly(*m(SKULL, .85, 1.1), at=at, turn=turn), *HIDE, d=2, up=1)
    for x in (6, 9, 12, 15):
        mark(-x, 2.4, 'W')
        if gape > 9: q = on(at, turn - gape, -x * .8, 1); f.px[math.floor(q[0]), math.floor(q[1])] = 'W'
    f.mark(poly((2, -8), (-3, -11), (-3, -6), (1, -3), at=at, turn=turn), 'w')
    for x, y in ((-10, -5), (-11, -4), (-12, -3), (-13, -6), (-14, -5)): q = on(at, turn, x, y); f.mark({(math.floor(q[0]), math.floor(q[1]))}, 'e')
    q = on(at, turn, -5.5, -6); q = (math.floor(q[0]), math.floor(q[1])); f.px[q] = 'W'
    for d in ((-1, 0), (0, -1), (-1, -1), (1, -1), (1, 0)): f.px[q[0] + d[0], q[1] + d[1]] = 'k'
    mark(-16.5, -4, 'k')
def front(far=-2, near=0, b=0, at=(-8, -36), turn=-55, gape=3, tail=((6, -31, 7), (12, -39, 4.8), (17, -46, 3), (19, -52, 1.8), (17, -57, .9)), neck=((-2, -33, 6.5), (-6, -36, 5.5)), arm=-26):
    f = Fig(); U = lambda pts: [(x, y + b, r) for x, y, r in pts]
    f.solid(tube(*U(tail)), *FAR, d=2, up=1); hind(f, 0, far, True); at = (at[0], at[1] + b)
    top = neck[0][1] - 5
    f.part({q for x in (-2, 2, 6) for q in poly((x - 2, top), (x + 2, top), (x + 3, top - 6))}, 'w')
    f.solid(tube((7, -31 + b, 9), (3, -30 + b, 8.5), *U(neck)), *HIDE, d=3, up=1)
    for x in (1, 6, 11): f.mark(poly((x - 1.5, -42 + b), (x + 2, -42 + b), (x + 1.5, -31 + b)), 'w')
    f.mark(tube((-2, arm + b, 2), (4, -22 + b, 2)), 's'); hind(f, 12, near, False)
    f.solid(tube((-2, arm + b, 2), (-3, arm + 6 + b, 1.7), (-7, arm + 8 + b, 1.6), smooth=False), *HIDE, d=1, up=1)
    skull(f, at, turn, gape); return Cell({c: v for c, v in f.cell().px.items() if c[1] < 0})
def rear(l=0, r=-3, head=(-2, -45), big=1, tail=((0, -27, 7), (4, -19, 5.2), (7, -11, 3.6), (4, -6, 2.4), (-3, -4, 1.2)), up=False, b=0):   # from behind: haunches, the tail over them, the back of the skull beyond
    f = Fig(); hx, hy = head[0], head[1] + b
    if head[1] < -30: skull(f, (hx + 4, hy), 22 if big > 1 else 4, 34 if big > 1 else 3)      # he looks away to the left, the snout shows
    for x in (-3, 1, 5): f.part(poly((x - 2, -36 + b), (x + 2, -36 + b), (x + 1, -42 + b)), 'w')
    f.solid(tube((hx * .6, min(-33, hy + 9), 6.5), (0, -31 + b, 9.5), (0, -25 + b, 9)), *HIDE, d=3, up=1)
    for y in (-37, -32): f.mark(poly((-5, y + b), (6, y + b), (1, y + 3 + b)), 'w')
    for s, y in ((-1, l), (1, r)):
        g = tube((s * 8, -23 + b, 6.5), (s * 10, -15 + y * .6, 4.6), (s * 8, -8 + y, 2.7), (s * 9, -3 + y, 2.3)) | poly((-5, 0), (-5, -3), (-2, -4), (3, -4), (5, -2), (5, 0), at=(s * 9, y)); f.solid(g, *HIDE, d=2, up=1)
    t = [(x, y + b, r) for x, y, r in tail]; f.solid(tube(*t), *HIDE, d=2, up=1)
    for (x0, y0, r0), (x1, y1, r1) in zip(t[:-1], t[1:-1]): x, y, w = (x0 + x1) / 2, (y0 + y1) / 2, (r0 + r1) / 2 - 1; f.mark(poly((x - w, y - 1), (x + w, y - 1), (x + w * .3, y + 2.5), (x - w * .3, y + 2.5)), 'w')
    return Cell({c: v for c, v in f.cell().px.items() if c[1] < 0})
SOD = '''
..uuw...
.uuwwww.
uwwwwwww
wwwwuwww
.wwwwww.
...ww...
'''
HOLE = '''
....wwwwwww.......
.wwwkkkkkkwwwww...
wwkkkkkkkkkkkwwww.
.wwkkkkkkkkkkkkww.
..uwwkkkkkkkwwwu..
....uuwwwwwuuu....
'''
O = old('tyrannosaur'); shift_ = lambda c, d: Cell({(x - d, y): v for (x, y), v in c.px.items()})
WT = ((6, -31, 7), (13, -34, 4.8), (20, -33, 3), (25, -29, 1.8), (28, -24, .9))
if __name__ == '__main__':
    dump('tyrannosaur', {'walk1_d': front(), 'walk2_d': front(1, -4, 1), 'wind_d': front(0, 0, 1, (-3, -51), -14, 34, WT, ((-1, -38, 6.5), (-1, -47, 5.5))), 'hit_d': front(0, 0, 2, (-13, -21), -78, 5, ((7, -33, 7), (14, -43, 4.8), (15, -52, 3), (11, -59, 1.8), (6, -62, .9)), ((-4, -31, 6.5), (-11, -24, 5.5)), -22),
          'walk1_r': shift_(O['walk0'], 28), 'walk2_r': shift_(O['walk4'], 28), 'wind_r': shift_(O['wind'], 28), 'hit_r': shift_(O['stuck'], 28),
          'walk1_u': rear(), 'walk2_u': rear(-3, 0, (1, -44), 1, ((0, -27, 7), (-4, -19, 5.2), (-6, -11, 3.6), (-2, -6, 2.4), (5, -4, 1.2)), b=1),
          'wind_u': rear(0, 0, (0, -52), 2, ((0, -26, 7), (1, -17, 5.4), (0, -9, 3.8), (-5, -4, 2.4), (-12, -3, 1.2))), 'hit_u': rear(0, 0, (0, -20), 1, ((0, -28, 7), (1, -38, 5.2), (-2, -47, 3.6), (-7, -54, 2.2), (-13, -58, 1.1)), b=2),
          'fx_sod': text(SOD, 5), 'fx_hole': text(HOLE, 9, False),
          'dead': shift_(O['down'], 22)})
