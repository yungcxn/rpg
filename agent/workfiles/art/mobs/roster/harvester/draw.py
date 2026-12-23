import math, os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'imp'))
from pix import *
R = ('k', 'n', 'w'); S = ('w', 'u', 'e'); FAR = ('k', 'k', 'n')
FRONT = '''
........sssss........
.......sssssuu.......
......ssssssuuu......
......wwwwwwwww......
..sssssssssssssuuuu..
sssssssssssssuuuuuuuu
..uuuukkkkkkkkkuuuu..
......kkkkkkkkk......
......ukkkukkku......
......ukskukskw......
......uukeuukuw......
......wukuuukww......
.......wukkkuw.......
........uuuuw........
.........uuw.........'''
BACK = '''
........sssss........
.......sssssuu.......
......ssssssuuu......
......wwwwwwwww......
..sssssssssssssuuuu..
sssssssssssssuuuuuuuu
..uuuukkkkkkkkkuuuu..
......wwwwwwwkk......
......wwwwwwkkw......
......wwwwwwwkk......
.......wwwwwkw.......
.......w.ww.w........'''
SIDE = '''
........sssss........
.......sssssuu.......
......ssssssuuu......
......wwwwwwwww......
..sssssssssssssuuuu..
sssssssssssssuuuuuuuu
..uuuukkkkkkkkkuuuu..
......wwkkkkkkkk.....
......wwuukkkkuu.....
.....wwwuuukksuuu....
.....wwuuuuuuuueuu...
.....wwwukwuuuuu.....
......ww.ukwukkk.....
......w...wuuuu......
...........wuu.......'''
def scythe(f, a, b, s=1, big=1):                               # a the butt, b the head of the shaft, s the side the blade turns to
    d = math.hypot(b[0] - a[0], b[1] - a[1]); u = ((b[0] - a[0]) / d, (b[1] - a[1]) / d); v = (-u[1] * s, u[0] * s)
    at = lambda p, q: (b[0] + u[0] * p + v[0] * q, b[1] + u[1] * p + v[1] * q)
    f.limb(('w', 'u', 'u'), (*a, 1.3), (*b, 1.3), smooth=False)
    blade = poly(*[at(p * big, q * big) for p, q in ((3, -3), (4.5, 4), (4, 11), (1, 17), (-5, 22), (-11, 24), (-5, 18), (-2, 12), (-1, 5), (-2, -3))])
    f.part(blade, 'y')
    for x, y in blade:
        if (x, y - 1) not in blade or (x - 1, y) not in blade: f.px[x, y] = 'W'
        elif (x, y + 1) not in blade or (x + 1, y) not in blade: f.px[x, y] = 'b'
def feet(f, *p):
    for x, y, t in p: f.limb(t, (x * .6, -9, 1.9), (x, -2 - y, 1.7)); f.body(t, (x - 3, -y), (x - 2, -3 - y), (x + 2, -3 - y), (x + 4, -y), d=1)
def rags(f, top, hem, y0, y1, seed=0):                          # shoulders (l, r) at y0, a torn hem (l, r) at y1
    (a, b), (c, d) = top, hem; n = 5; p = [(a, y0), ((a + b) / 2, y0 - 2), (b, y0)]
    for i in range(n * 2 + 1): p.append((d + (c - d) * i / (n * 2), y1 + (0 if i % 2 else 4 - (i + seed) % 4)))
    f.body(R, *p, d=3)
    for i in (1, 2): x = c + (d - c) * (i / 3 + .05); f.mark(tube((x, y1 - 7 + i, .6), (x + .5, y1 + 2, .6)), 'k')
def arm(f, *p, t=S, sleeve=True):
    f.limb(t, *[(x, y, 1.7) for x, y in p]); (x, y), (z, w) = p[0], p[1]
    if sleeve: f.limb(R if t is S else FAR, (x, y, 2.6), ((x + z) / 2, (y + w) / 2, 2.6), (z, w, 2.4))
    f.solid(disc(*p[-1], 2), *t, d=1)
def front(pose, back):
    f = Fig(); head = BACK if back else FRONT; m = -1 if back else 1
    if pose in ('walk1', 'walk2'):
        w = pose == 'walk2'; feet(f, (-4, 3 * w, S), (4, 0, S)); A = lambda: (scythe(f, (12 * m, -1 - w), (11 * m, -35 - w), -m), )
        if back: A(); arm(f, (-7, -19), (-11, -14), (-12, -18 - w))
        rags(f, (-7, 7), (-8, 8), -21, -7, w); arm(f, (-7 * m, -19), (-10 * m, -13), (-6 * m, -9))
        if not back: arm(f, (7, -19), (11, -14), (12, -18 - w)); A(); f.solid(disc(12, -18 - w, 2), *S, d=1)
        f.stamp(head, -10, -19 + w); return f.cell()
    if pose == 'wind':
        feet(f, (-7, 0, S), (6, 0, S)); q = lambda: scythe(f, (12 * m, -14), (-22 * m, -7), m)
        if back: q()
        rags(f, (-9, 6), (-9, 8), -17, -6, 1)
        if not back: q()
        arm(f, (6 * m, -15), (8 * m, -9), (2 * m, -12)); arm(f, (-8 * m, -15), (-13 * m, -8), (-10 * m, -11)); f.stamp(head, -10 - 3 * m, -14); return f.cell()
    feet(f, (-8, 0, S), (8, 0, S)); q = lambda: scythe(f, (-7 * m, -11), (25 * m, -6), -m)
    if back: q()
    rags(f, (-6, 9), (-14, 8) if m > 0 else (-8, 14), -18, -7, 1)
    if not back: q()
    arm(f, (-6 * m, -16), (-5 * m, -9), (2 * m, -10)); arm(f, (8 * m, -16), (13 * m, -14), (13 * m, -9)); f.stamp(head, -10 + 3 * m, -15); return f.cell()
def side(pose):
    f = Fig()
    if pose in ('walk1', 'walk2'):
        w = pose == 'walk2'; feet(f, *(((5, 0, FAR), (-3, 0, S)) if not w else ((-6, 3, FAR), (5, 0, S))))
        arm(f, (4, -18), (9, -14), (10, -17), t=FAR); rags(f, (-6, 5), (-9, 5), -21, -7, w)
        scythe(f, (13, -10), (-14, -29), -1); arm(f, (-1, -18), (2, -12), (7, -14)); f.stamp(SIDE, -8, -19 + w); return f.cell()
    if pose == 'wind':
        feet(f, (8, 0, FAR), (-7, 0, S)); rags(f, (-7, 5), (-10, 6), -17, -6, 1); scythe(f, (9, -14), (-23, -6), 1)
        arm(f, (3, -15), (6, -10), (3, -13)); arm(f, (-5, -15), (-11, -13), (-13, -10)); f.stamp(SIDE, -7, -14); return f.cell()
    feet(f, (-10, 0, FAR), (8, 0, S)); arm(f, (6, -16), (12, -15), (15, -11), t=FAR); rags(f, (-5, 7), (-17, 5), -18, -7, 1); scythe(f, (1, -11), (29, -6), -1)
    arm(f, (0, -16), (3, -10), (7, -11)); f.stamp(SIDE, -3, -15); return f.cell()
def dead():
    f = Fig(); scythe(f, (-24, -9), (12, -9), -1, .9)
    f.limb(S, (-8, -4, 1.8), (-17, -5, 1.6), (-22, -3, 1.6)); f.limb(S, (-8, -2.5, 1.8), (-18, -2, 1.7), (-24, -2, 1.7))
    f.body(R, (-13, -6), (-11, -4), (-14, -2), (-10, 0), (6, 0), (8, -7), (2, -9), (-8, -8), d=2); f.limb(S, (4, -3, 1.8), (0, -2, 1.7), (-5, -2, 1.9))
    f.stamp('''
..wwwuuuuu..
.wwwuuekkuu.
wwwwuueeeeue
.wwwuuuueeee
..wwwuuwkku.
....uuuuu...''', 7, -1); f.stamp('''
.......sssss.....
......ssssuuu....
......wwwwwww....
..sssssssssuuuu..
ssssssssuuuuuuuuu
..uuuuuuuuuuuuu..''', 17, 0); return f.cell()
def arc(head, span=230, R=31, k=.62):
    f = {}
    for i in range(0, span * 3):
        t = i / (span * 3); a = math.radians(head - span * (1 - t)); w = 9 * t ** 1.4 * (1 - t ** 14)
        for q in range(int(w * 3)):
            r = R - q / 3; f[round(math.cos(a) * r), round(math.sin(a) * r * k)] = 'W' if q < w and t > .3 else 'y' if q < w * 2.1 else 'b'
    return Cell(ink(f), True)
N = {f'{p}_{d}': g for p in ('walk1', 'walk2', 'wind', 'hit') for d, g in (('d', front(p, False)), ('r', side(p)), ('u', front(p, True)))}
N |= {'dead': dead(), **{f'fx_arc{i + 1}': arc(200 + 90 * i) for i in range(4)}}
save(__file__, N, [n for n in N if n[:2] == 'fx'])
