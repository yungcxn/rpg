import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'imp'))
from pix import *
B = ('w', 'u', 's'); FAR = ('k', 'w', 'u'); C = ('k', 'n', 'n')
FRONT = '''
......wwwwww.......
....wwwwwwwwww.....
...wwwssuuuwwww....
...wwsssuuuuwww....
...wsssssuuuuww....
...kkkkssskkkkw....
...kookssskookw....
...uukssssukuuu....
...wukssssukuuww...
...wkssssssukuww...
...wkssssssukuww...
...wwkssssukwwww...
...w.wkkkkkuuw.w...
...w..uuuuuuw..w...'''
SIDE = '''
......wwwwww.......
....wwwwwwwwwu.....
...wwwwwwwwssu.....
..wwwwwwwssssu.....
..wwwwwwskkkkss....
..wwwwwuskokssss...
..wwuwwuusssssssu..
..wwuuuuuuukssssss.
.wwssuuuuuuukssssu.
.wwwuuuuuuuuukssuu.
.www.wuuukkkkkkuu..
.ww..wuuuuuuuu.....
.ww...uuuuuuu......'''
BACK = '''
......wwwwww.......
....wwwwwwwwww.....
...wwwwwwwwwwww....
...wwwwwwwwwwww....
...wwwuwwwwwwww....
...wwwuwwwwwwww....
...wwuwwwwwwkww....
...wwuwwwwwwkww....
...wwuwwwwwwkww....
...wwwwwwwwwkww....'''
def shade(f, shape, t, d=2, u=2):
    f.part(shape, t[1])
    for x, y in shape:
        if (x + d, y + d) not in shape: f.px[x, y] = t[0]
        elif (x - u, y - u) not in shape: f.px[x, y] = t[2]
def ear(f, x, y, s):                                        # long, drooping, laid over the shoulder
    f.body(('u', 's', 's'), (x, y - 3), (x + s * 5, y - 3), (x + s * 11, y + 4), (x + s * 4, y + 3), (x, y + 2), d=1); f.mark(tube((x + s * 3, y, .8), (x + s * 7, y + 1.5, .8)), 'w')
def fist(f, t, x, y, r=3.4):
    shade(f, disc(x, y, r), t, 1, 2)
    for i in (-1, 1): f.mark(tube((x + i * 1.4, y + 1, .6), (x + i * 1.4, y + r, .6)), 'k')
def arm(f, t, *p, r=2.8):
    shade(f, tube(*[(x, y, r + (i == 1) * .5) for i, (x, y) in enumerate(p)]), t); fist(f, t, *p[-1])
def legf(f, x, up=0, t=B): f.limb(t, (x * .75, -13, 3.8), (x, -7 - up, 3.2), (x, -3 - up, 3), d=2); f.body(t, (x - 5, -up), (x - 4, -4 - up), (x + 4, -4 - up), (x + 5, -up), d=1)
def warts(f, *p):
    for x, y in p: f.mark({(x, y), (x + 1, y), (x, y + 1)}, 'w')
def front(pose, back):
    f = Fig(); T = B
    if pose == 'walk1': legf(f, -6); legf(f, 6); a = [(-12, -26), (-16, -15), (-14, -5)], [(12, -26), (16, -15), (14, -5)]; h = (0, -20); d = 0
    if pose == 'walk2': legf(f, -6, 4); legf(f, 6); a = [(-12, -24), (-17, -13), (-13, -2)], [(12, -27), (17, -18), (16, -9)]; h = (1, -20); d = 1
    if pose == 'wind': legf(f, -7); legf(f, 7); a = [(-11, -27), (-19, -34), (-11, -43)], [(11, -27), (19, -34), (11, -43)]; h = (0, -23); d = -2
    if pose == 'hit': legf(f, -8); legf(f, 8); a = [(-11, -20), (-15, -12), (-7, -3)], [(11, -20), (15, -12), (7, -3)]; h = (0, -13); d = 7
    if pose != 'hit' and not back or back:
        pass
    k = 1 if back else -1
    if pose == 'wind' and not back or pose != 'wind' and back:
        for p in a: arm(f, T, *p)
    shade(f, tube((0, -14 + d * .3, 7.5), (0, -20 + d * .8, 9), (0, -25 + d, 9.5)) | tube((-11, -26 + d, 4), (11, -26 + d, 4)), T, 4, 5)
    f.body(C, (-8, -14), (8, -14), (7, -7), (2, -9), (-1, -5), (-4, -9), (-8, -7), d=1)
    if back: warts(f, (-6, -24 + d), (4, -20 + d), (-2, -17 + d), (7, -26 + d))
    x, y = h
    if back:
        f.stamp(BACK, x - 9, y - 4); f.body(('k', 'w', 'w'), (-5, y - 5), (5, y - 5), (4, y + 1), (1, y - 1), (-1, y + 4), (-3, y), d=1, edge=False)
        if pose == 'wind':
            for p in a: arm(f, T, *p)
        for s in (-1, 1): ear(f, s * 6 + (s > 0), y - 9, s)
    else:
        f.stamp(FRONT, x - 9, y)
        if pose != 'wind':
            for p in a: arm(f, T, *p)
        for s in (-1, 1): ear(f, x + s * 6 + (s > 0), y - 8, s)
    return f.cell()
def legs(f, x0, x1, up=0, t=B, k=2):
    f.limb(t, (x0, -13, 4), (max(x0, x1) + k, -8 - up, 3.3), (x1, -3 - up, 2.8), d=2); f.body(t, (x1 - 4, -up), (x1 - 3, -4 - up), (x1 + 4, -4 - up), (x1 + 7, -up), d=1)
def side(pose):
    f = Fig(); T = B
    if pose == 'walk1': L = (2, 5, 0), (-3, -4, 0); sp = (-2, -14), (0, -21), (3, -27); h = (6, -20); fa = (8, -24), (13, -14), (13, -5); na = (0, -25), (-3, -14), (3, -4)
    if pose == 'walk2': L = (2, -6, 3), (-3, 5, 0); sp = (-2, -14), (1, -21), (4, -26); h = (7, -19); fa = (8, -24), (5, -14), (0, -6); na = (1, -25), (4, -13), (12, -5)
    if pose == 'wind': L = (2, 6, 0), (-4, -8, 0); sp = (-2, -14), (-3, -22), (-4, -28); h = (0, -24); fa = (1, -28), (10, -36), (3, -45); na = (-7, -28), (-16, -34), (-11, -44)
    if pose == 'hit': L = (3, 9, 0), (-5, -11, 0); sp = (-3, -13), (3, -18), (9, -21); h = (15, -12); fa = (14, -17), (22, -10), (26, -3); na = (3, -18), (7, -7), (18, -3)
    legs(f, *L[0], t=FAR); arm(f, FAR, *fa, r=2.4); legs(f, *L[1])
    (a, b), (c, d), (e, g) = sp; shade(f, tube((a, b, 7), (c, d, 8.5), (e, g, 8)), T, 4, 6)
    f.body(C, (a - 6, b - 1), (a + 7, b), (a + 6, b + 7), (a + 2, b + 4), (a - 1, b + 8), (a - 5, b + 5), d=1); warts(f, (c - 5, d - 2), (c - 2, d + 3), (e - 5, g))
    x, y = h
    f.stamp(SIDE, x - 7, y)
    arm(f, T, *na, r=3); ear(f, x - 1, y - 7, -1); return f.cell()
def dead():
    f = Fig(); legs2 = lambda x, y, t: (f.limb(t, (-8, y, 3.6), (-16, y - 2, 3.2), (x, y + 1, 2.8), d=2), f.body(t, (x - 4, y - 5), (x, y - 5), (x + 1, y + 3), (x - 4, y + 3), d=1))
    legs2(-22, -7, FAR); arm(f, FAR, (6, -10), (0, -15), (10, -18), r=2.4); legs2(-24, -4, B)
    shade(f, tube((-6, -7, 6), (2, -8, 7), (9, -8, 6.5)), B, 3, 5); f.body(C, (-9, -13), (-3, -13), (-3, -1), (-10, -1), d=1)
    f.stamp('''
.....wwwwwww......
...wwwwwwwssssu...
ssswwwwwskkssss...
.sssuwwuuuussssss.
..ssuuwuuuuuksssss
.wwsuuuuuuuuukssuu
.wwwwuuuukkkkkuuu.
wwww.uuuuuuuuu....
www...uuuuuu......''', 14, -2); ear(f, 19, -9, -1)
    arm(f, B, (8, -8), (5, -3), (-4, -3.6), r=2.8); return f.cell()
def wound(v):
    a = {0: ((-6, 3), (-3, -2), (2, -4), (6, -4), (3, 1), (-1, 3), (-5, 5)), 1: ((-6, -4), (0, -3), (6, 3), (5, 5), (-1, 3), (-5, -1))}[v]; f = Fig(); f.part(poly(*a), 'r'); q = dict(f.px)
    return Cell({p: ('w' if (p[0], p[1] + 1) not in q else 'i' if (p[0], p[1] - 1) not in q and p[0] < 0 else 'r') for p in q})
N = {f'{p}_{d}': g for p in ('walk1', 'walk2', 'wind', 'hit') for d, g in (('d', front(p, False)), ('r', side(p)), ('u', front(p, True)))}
N |= {'dead': dead(), 'fx_wound1': wound(0), 'fx_wound2': wound(1)}
save(__file__, N, ('fx_wound1', 'fx_wound2'))
