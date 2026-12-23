import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'imp'))
from pix import *
B = ('k', 'w', 'u'); FAR = ('k', 'k', 'w')
HEAD = '''
uu.............
wuu............
wwuuk..........
.wwuuk.........
.wwwuuuuu......
wwwuuuuuuu.....
wkwuossuuuuuk..
wwwwoowwuuuuuk.
wwwwwwwwwwwwkk.
.wwwwwkWkWkWk..
..wwwwwwwwww...
....wwwwww.....'''
OPEN = '''
uu.............
wuu............
wwuuk..........
.wwuuk.....uuk.
.wwwuuuuuuuuuu.
wwwuossuuuuwwk.
wkwwoowwwkWkWk.
wwwwwwwkrrrrr..
wwwwwwkrrrrk...
wwwwwwkrrkWk...
.wwwwwwwkwwwk..
..wwwwwwwwww...
....wwwwww.....'''
FRONT = '''
ww..........ww
wuw........wuw
wkuw......wukw
.wkuuuuuuwwkw.
..uuuuuuuwww..
..uuuuuuuwww..
..kkuuuuwkk...
..sskuuwkss...
..uoouuwoow...
..wuuuuuwww...
...uuuuuww....
...uukkkww....
...kWkWkWk....
....wwwww.....'''
FOPEN = '''
ww..........ww
wuw........wuw
wkuw......wukw
.wkuuuuuuwwkw.
..uuuuuuuwww..
..kkuuuuwkk...
..sskuuwkss...
..uoouuwoow...
...uukkkww....
...WkrrrkW....
...wkrrrkw....
...wkrrrkw....
...wWkrkWw....
....wwwww.....'''
def flames(f, pts, w=3, edge=False):                                   # tongues along a line: (x, y, height)
    for x, y, h in pts: f.part(poly((x - w, y + 1), (x - w - 1, y - h * .5), (x - w - 3, y - h), (x, y - h * .6), (x + w, y + 1)), 'r', edge=edge)
    for x, y, h in pts:
        if h > 5: f.mark(poly((x - w + 1, y + 1), (x - w, y - h * .55), (x + 1, y - h * .35), (x + w - 1, y + 1)), 'o')
def ribs(f, x, y, n=4, tall=6, lit='o', core='s'):         # the fire behind the bars
    for i in range(n):
        for j in range(tall - (i == 0) - (i == n - 1)):
            for a in (0, 1): f.px[x + i * 3 + a, y + j + (i == 0) + (i * 0)] = core if lit != 'n' and 1 < j < 4 and a == 0 else lit
        for j in range(-1, tall): f.px[x + i * 3 + 2, y + j] = 'k'
def leg(f, t, hip, knee, foot, r=2.2):
    f.limb(t, (*hip, r + .6), (*knee, r - .5), (*foot, 1.4)); x, y = foot; f.body(t, (x - 2, y + 1.6), (x - 2, y - 1), (x + 2, y - 1), (x + 4, y + 1.6), d=1)
def side(pose):
    f = Fig()
    if pose == 'walk1': S = dict(rump=(-9, -11), chest=(4, -11), head=(6, -9), far=((-7, -9), (-11, -5), (-8, -1.6), (6, -8), (8, -5), (8, -1.6)), near=((-9, -10), (-13, -6), (-11, -1.6), (3, -8), (4, -5), (3, -1.6)), tail=((-12, -12, 1.4), (-17, -11, 1.3), (-20, -14, 1)), h=(6, 8, 7, 8))
    if pose == 'walk2': S = dict(rump=(-9, -12), chest=(5, -12), head=(8, -10), far=((-7, -10), (-13, -8), (-18, -5), (6, -9), (12, -8), (17, -4)), near=((-9, -11), (-15, -7), (-21, -3), (4, -9), (10, -6), (14, -2)), tail=((-12, -13, 1.4), (-18, -15, 1.3), (-23, -14, 1)), h=(8, 9, 8, 9))
    if pose == 'wind': S = dict(rump=(-9, -13), chest=(3, -8), head=(4, -5), far=((-7, -11), (-10, -6), (-6, -1.6), (5, -5), (9, -3), (13, -1.6)), near=((-10, -12), (-15, -7), (-12, -1.6), (2, -5), (4, -3), (9, -1.6)), tail=((-12, -14, 1.4), (-15, -19, 1.3), (-12, -23, 1)), h=(10, 12, 12, 11))
    if pose == 'hit': S = dict(rump=(-10, -9), chest=(4, -13), head=(6, -11), far=((-8, -8), (-14, -5), (-19, -2), (6, -10), (13, -10), (18, -7)), near=((-10, -8), (-16, -3), (-22, -1), (4, -10), (10, -7), (16, -4)), tail=((-13, -9, 1.4), (-19, -10, 1.3), (-24, -7, 1)), h=(7, 9, 10, 11))
    (a, b), (c, d) = S['rump'], S['chest']; x, y = S['head']; p = S['far']; q = S['near']
    leg(f, FAR, *p[:3]); leg(f, FAR, *p[3:]); f.limb(('k', 'w', 'w'), *S['tail'])
    at = lambda t: (a + (c - a) * t, b + (d - b) * t)
    flames(f, [(*[round(v) for v in (at(t)[0], at(t)[1] - 2)], h) for t, h in zip((.0, .36, .72, 1.05), S['h'])])
    f.solid(tube((a, b, 4), (a + 6, (b + d) / 2, 3.2), (c - 3, d, 4.6), (c + 2, d - 1, 4.4), (x + 4, y - 4, 3.6)), *B, d=2)
    m = at(.45); ribs(f, round(m[0]) - 1, round((b + d) / 2) - 2 + (2 if pose == 'wind' else 0) * 0, 3, 5)
    leg(f, B, *q[:3], r=2.6); leg(f, B, *q[3:]); f.stamp(OPEN if pose == 'hit' else HEAD, x, y + (2 if pose == 'hit' else 0)); return f.cell()
def front(pose, back):
    f = Fig(); w = {'walk1': 0, 'walk2': 1, 'wind': 2, 'hit': 3}[pose]
    lift = (0, 0, 0, 0)[w]
    if not back:
        up = (w == 3) * 3 + (w == 1); tall = (0, 1, 5, 4)[w]
        flames(f, [(-7, -13 - up, 5 + tall // 2), (8, -14 - up, 7 + tall // 2), (-3, -17 - up, 7 + tall), (3, -17 - up, 10 + tall)], w=2.5)
        y = {0: -5, 1: -7, 2: -2, 3: -7}[w]
        for s in (-1, 1): f.limb(FAR, (s * 5, -10, 2.6), (s * (7 + (w == 2)), -6, 2), (s * (6 + 2 * (w == 2)), -2 - (w == 1 and s > 0) * 3, 1.5))
        f.solid(tube((0, -14, 5.5), (0, y - 5, 5.2)), *B, d=2)
        for s in (-1, 1):
            u = 3 if w == 1 and s < 0 else 0
            if w == 3: f.limb(B, (s * 5, -11, 2.3), (s * 10, -11, 2), (s * 10, -5, 1.7)); f.body(B, (s * 10 - 3, -2), (s * 10 - 2, -6), (s * 10 + 2, -6), (s * 10 + 3, -2), d=1)
            else: f.limb(B, (s * 4, -9, 2.3), (s * (4 + (w == 2) * 4), -5 - u, 1.9), (s * (4 + (w == 2) * 4), -1.6 - u, 1.6)); f.body(B, (s * (4 + (w == 2) * 4) - 3, -u), (s * (4 + (w == 2) * 4) - 2, -3 - u), (s * (4 + (w == 2) * 4) + 2, -3 - u), (s * (4 + (w == 2) * 4) + 3, -u), d=1)
        f.stamp(FOPEN if w == 3 else FRONT, -7, y)
    else:
        y = (-15, -17, -9, -18)[w]
        for s in (-1, 1): f.limb(FAR, (s * 4, -10, 2), (s * (5 + (w > 1) * 3), -7, 1.8), (s * (5 + (w > 1) * 4), -4 - (w == 1 and s > 0) * 2, 1.5))
        f.stamp('''
ww..........ww
wuw........wuw
wwuw......wuww
.wwuuuuuuwwww.
..uuuuuuuwww..
..uuuuuuwwww..
...uuuuuwww...''', -7, y)
        f.solid(tube((0, y + 5, 5), (0, -11, 4.8), (0, -8 - (w == 2) * 5, 5.6)), *B, d=2); r = -9 - (w == 2) * 5
        flames(f, [(1, y + 5, 8), (3, (y + r) // 2 + 4, 9), (1, r + 5, 9 + (w > 1) * 3)], w=3, edge=True)
        for s in (-1, 1):
            u = 3 if w == 1 and s < 0 else 0; k = s * (5 + (w == 3) * 2)
            f.limb(B, (s * 4, -8 - (w == 2) * 2, 3), (k, -4 - u, 1.9), (k, -1.6 - u, 1.6)); f.body(B, (k - 3, -u), (k - 2, -3 - u), (k + 2, -3 - u), (k + 3, -u), d=1)
        f.limb(('k', 'w', 'u'), (0, -9, 1.5), (2, -5, 1.4), (-1, -3 - w, 1.2))
    return f.cell()
def dead():
    f = Fig(); D = ('k', 'w', 'u')
    leg(f, FAR, (-8, -5), (-13, -5), (-17, -2)); leg(f, FAR, (4, -4), (9, -4), (14, -2)); f.limb(('k', 'w', 'w'), (-12, -5, 1.4), (-17, -7, 1.3), (-22, -5, 1))
    f.solid(tube((-9, -5, 3.6), (-3, -5, 3.2), (4, -5, 4.2), (9, -5, 3)), *D, d=2); ribs(f, -5, -7, 3, 4, 'n')
    leg(f, D, (-9, -4), (-10, -2), (-4, -1.6), r=2); leg(f, D, (3, -3), (6, -1.6), (10, -1.6), r=2)
    f.stamp('''
.ww...........
wuuuuu........
wuuuuuuuu.....
wwwkkuuuuuuuu.
wwwwwwwwwwuuuk
.wwwwwkWkWkWkk
..wwwwwwwwww..''', 9, -1); return f.cell()
N = {f'{p}_{d}': g for p in ('walk1', 'walk2', 'wind', 'hit') for d, g in (('d', front(p, False)), ('r', side(p)), ('u', front(p, True)))}
N['dead'] = dead(); N = {k: c.recolour({'w': 'n', 'u': 'w'}) for k, c in N.items()}; save(__file__, N)
