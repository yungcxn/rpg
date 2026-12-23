# gorilla: writes cells.txt. arms like trunks, fists on the ground, a small dark face under a heavy brow, a silver back
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(D, '..', '..', 'ram'))
from kit import *
FUR, FAR, SKIN, GREY = ('n', 'n', 'b'), ('n', 'n', 'n'), ('w', 'w', 'u'), ('b', 'y', 'W')
def stamp(f, rows, x, y, sym=False):
    rows = [r + r[-2::-1] for r in rows] if sym else rows; px = {(x + i, y + j): c for j, r in enumerate(rows) for i, c in enumerate(r) if c != '.'}
    for q in near(px):
        if q in f.px: f.px[q] = 'k'
    f.px.update(px)
def arm(f, a, b, c, far=False, fist=4.4, r=5.2):
    f.solid(tube((*a, r + 1), (*b, r), (*c, r - 1.2), smooth=False), *(FAR if far else FUR), d=2, up=2)
    x, y = c; f.solid(tube((x - 1, y, fist), (x + 1, y, fist), smooth=False), *(('w', 'w', 'w') if far else ('w', 'u', 'u')), d=2, up=1)
    if not far: f.mark({(math.floor(x) + i, math.floor(y + fist) - j) for i in (-3, 0, 3) for j in (2, 3, 4, 5)}, 'w')
def leg(f, x, y, dx, far=False):
    f.solid(tube((x, y, 5), (x + dx, -6, 4.2), smooth=False), *(FAR if far else FUR), d=2, up=1)
    f.solid({(math.floor(x + dx) + i, -j) for i in range(-5, 5) for j in (1, 2, 3) if not (j == 3 and i in (-5, 4))}, 'w', 'w' if far else 'u', 'u', d=1)
def tuft(f, *at): f.mark({(x + i, y + i // 2 + j) for x, y in at for i in range(4) for j in (0, 1)}, 'b')
FACE = ['...nnn', '..nbbn', '.nbbnn', '.nnnnn', 'nwwwww', 'nkkkkw', 'nwsskw', 'nwwkwu', '.wuukw', '.wuuuu', '.wukkk', '..wuuu', '...www']
YELL = ['...nnn', '..nbbn', '.nnnnn', 'nwwwww', 'nkkkkw', 'nwsskw', '.wwkuk', '.wuuuu', '.uWkkk', '.ukrrr', '.ukrrr', '.uWkkk', '..uuuu', '...www']
SIDE = ['...nnnn......', '..nbbnnn.....', '.nnnnnnnww...', 'nnnnnwwwkkkk.', 'nnnwwwwkssk..', 'nnnwuwwwkkwu.', 'nnnwuuwwwuukk', '.nnwwwwuuuuuk', '..nnwwwuuuuu.', '..nnnwwkkkkk.', '...nnwwuuuu..', '....nnwwww...']
def front(l, r, ls, face=FACE, at=-31, chest=True, first=False, dy=0):
    f = Fig()
    for x, dx in ls: leg(f, x, -11, dx)
    if first: [arm(f, *a, fist=4.8) for a in (l, r)]
    f.solid(tube((0, -14 + dy, 10), (0, -20 + dy, 11.5), smooth=False) | tube((-11, -26 + dy, 7), (0, -28 + dy, 7.5), (11, -26 + dy, 7)), *FUR, d=4, up=2)
    if chest:
        for k in (-1, 1): f.solid(poly((k, -23 + dy), (k * 9, -24 + dy), (k * 10, -18 + dy), (k * 7, -14 + dy), (k, -14 + dy)), *SKIN, d=2, up=1, edge=False)
        f.mark({(i, -13 + dy + j) for i in range(-4, 5) for j in (0, 4)}, 'b')
    if not first: [arm(f, *a) for a in (l, r)]
    stamp(f, face, -5, at + dy, True); return f.cell()
def side(fa, na, ls, b, head=SIDE, at=(6, -34), grey=True, over=False):
    f = Fig(); arm(f, *fa, True)
    leg(f, *ls[1], True); s = tube(*b); f.solid(s, *FUR, d=4, up=2)
    if grey: f.solid({q for q in tube(*[(x, y - 4, r - 1) for x, y, r in b[:3]]) if q in s}, *GREY, d=2, up=1, edge=False); f.mark({q for q in s if (q[0], q[1] - 1) not in s}, 'y')
    leg(f, *ls[0])
    if over: arm(f, *na)
    stamp(f, head, *at)
    if not over: arm(f, *na)
    return f.cell()
def back(l, r, ls, dy=0):
    f = Fig(); stamp(f, ['...nnn', '..nbbb', '.nnbbn', '.nnnnn', 'nnnnnn', 'nnnnnn', '.nnnnn'], -5, -39 + dy, True)
    for x, dx in ls: leg(f, x, -11, dx)
    [arm(f, *a) for a in (l, r)]
    f.solid(tube((0, -13 + dy, 9.5), (0, -20 + dy, 11.5), smooth=False) | tube((-10, -26 + dy, 7), (0, -28 + dy, 7.5), (10, -26 + dy, 7)), *FUR, d=4, up=2)
    f.solid(poly((-9, -27 + dy), (0, -30 + dy), (9, -27 + dy), (8, -17 + dy), (4, -12 + dy), (0, -14 + dy), (-4, -12 + dy), (-8, -17 + dy)), *GREY, d=3, up=1, edge=False)
    f.mark({(0, y + dy) for y in range(-27, -16)} | {(1, y + dy) for y in range(-27, -16)}, 'b'); return f.cell()
f = {}; S, T = (-13, -26), (13, -26)
f['walk1_d'] = front((S, (-19, -16), (-18, -4.6)), (T, (19, -16), (18, -4.6)), [(-6, -1), (6, 1)])
f['walk2_d'] = front((S, (-20, -18), (-17, -8)), (T, (18, -16), (15, -4.6)), [(-6, -2), (6, 2)], dy=1)
f['walk1_u'] = back((S, (-19, -16), (-18, -4.6)), (T, (19, -16), (18, -4.6)), [(-6, -1), (6, 1)])
f['walk2_u'] = back((S, (-20, -18), (-17, -8)), (T, (18, -16), (15, -4.6)), [(-6, -2), (6, 2)], 1)
B = [(-12, -14, 7.6), (-6, -19, 8.4), (2, -25, 9)]
f['walk1_r'] = side(((6, -24), (14, -15), (17, -5)), ((1, -24), (3, -14), (5, -4.6)), [(-11, -11, -1), (-6, -11, 1)], B)
f['walk2_r'] = side(((4, -24), (5, -14), (3, -5)), ((3, -24), (11, -15), (15, -4.6)), [(-10, -11, 2), (-10, -11, -5)], B, at=(6, -33))
f['wind'] = front((S, (-20, -33), (-12, -44)), (T, (20, -33), (12, -44)), [(-8, -2), (8, 2)], YELL, -31, first=True)
f['hit'] = front(((-11, -20), (-13, -12), (-9, -5)), ((11, -20), (13, -12), (9, -5)), [(-10, -3), (10, 3)], FACE, -28, chest=False, dy=4)
f['wind_r'] = side(((2, -29), (7, -39), (2, -46)), ((-3, -28), (-11, -36), (-9, -46)), [(-7, -11, -2), (-1, -11, 3)], [(-5, -14, 7.6), (-4, -20, 8.4), (-1, -27, 8.6)], ['...nnnn......', '..nbbnnnww...', '.nnnnnnnkkk..', 'nnnnnwwkssk..', 'nnnwwwwwkkwu.', 'nnnwuwwwwuukk', 'nnnwuuwwuuuuk', '.nnwwwwuWkWk.', '..nnwwwukrr..', '..nnnwwukrW..', '...nnwwwuuu..', '....nnwww....'], (0, -40), over=False)
f['hit_r'] = side(((9, -19), (18, -15), (25, -7)), ((5, -18), (14, -12), (20, -4.6)), [(-10, -11, -4), (-4, -11, 0)], [(-10, -14, 7.6), (-3, -18, 8.4), (6, -20, 8.6)], at=(11, -28))
f['chest1'] = front((S, (-21, -20), (-6, -18)), (T, (24, -23), (22, -32)), [(-8, -2), (8, 2)], YELL, -37)
f['chest2'] = front((S, (-24, -23), (-22, -32)), (T, (21, -20), (6, -18)), [(-8, -2), (8, 2)], YELL, -37)
g = Fig(); g.solid(tube((-13, -6, 4.6), (-24, -5, 3.8), smooth=False), *FUR, d=2, up=1); g.solid(tube((-27, -5, 3), (-28, -8, 2.6), smooth=False), 'w', 'u', 'u', d=1)
g.solid(tube((-10, -8, 6.6), (0, -9, 8.2), (10, -8, 7.6)), *FUR, d=4, up=2); g.solid({q for q in tube((-10, -12, 5), (0, -14, 6), (10, -13, 5)) if q[1] < -10}, *GREY, d=2, up=1, edge=False)
arm(g, (6, -7), (15, -4.5), (31, -4.6), r=4.4); stamp(g, SIDE[:10], 13, -13); f['dead'] = g.cell()
rock = Fig(); rock.solid(poly((-8, -3), (-9, -9), (-5, -14), (3, -15), (8, -11), (9, -5), (6, -1), (-5, -1)), 'n', 'b', 'y', d=3, up=2); rock.mark({(-2, -12), (-1, -11), (-1, -10), (0, -9), (0, -8), (1, -8), (3, -5), (4, -5), (4, -4), (-5, -6), (-4, -6), (-4, -5)}, 'n')
write_cells(f'{D}/cells.txt', list(f.items()) + [('fx_rock', rock.cell())])
