import math, os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'imp'))
from pix import *
D = ('n', 'p', 'p'); S = ('p', 'e', 'e'); FAR = ('n', 'p', 'p'); H = ('k', 'w', 'w')
REST = '''
....wwwww....
..wwwwwwwww..
.wwweeeewwww.
.wweeeeepwww.
.wweeeeepwww.
.wwppeeppwww.
.wwwpeepwkww.
.wwkeeeepkww.
.wwkekkkpkww.
.wwkekrkpkww.
.wwkekkkpkww.
.wwkeekppkww.
.ww..eep..ww.
.ww..uuu..ww.'''
SCREAM = '''
......wwwww......
....wwwwwwwww....
...wweeeeewwww...
..wwweeeeepwwww..
..wwwppeeppkwww..
.wwwekkkkkkkpwww.
.wwkekWkWkWkpkww.
.wwkekrrrrrkpkww.
.wwkekrrrrrkpkww.
ww.kekwrrrwkpk.ww
ww..ekwrrrwkp..ww
ww..eekwwwkpp..ww
.w...ekWkWkp...w.
.....eekkkpp.....
......uuuuu......'''
RSIDE = '''
....wwwwww....
..wwwwwwwww...
.wwwwwweeeee..
.wwwwweeeeee..
wwwwwweeeeee..
wwwwwpeeppeee.
wwwkwpeeepeee.
wwwkwwpeeeeek.
wwwwkwpeeekkk.
wwwwkwpeeekk..
.wwwkwpeeekk..
.wwwwkpeeekkk.
.wwwwkppeeeee.
.w.www.kpppe..'''
SSIDE = '''
......wwwwwww....
....wwwwwwweeeee.
w.wwwwwwweeeppee.
wwwwwwwweeeepeee.
wwwwwwwpeeeeekWk.
.wwkwwwpeeekrrr..
wwwwkwwpeekrrr...
.wwwwkwpeekrrr...
ww.wwkwpeekwrr...
...wwkkpeekwwr...
..ww.kkpeeekWkk..
......kppeeeeee..
.......kuuuuee...'''
BACK = '''
....wwwww....
..wwwwwwwww..
.wwwwwwwwwww.
.wwwwwwwwwww.
.wwwkwwwwwww.
.wwwkwwwkwww.
.wwwwwwwkwww.
.wwwwwwwkwww.
.wkwwwwwkwww.
.wkwwwwwwwkw.
.wkwwkwwwwkw.
.wwwwkwwwwkw.
.w.wwkwwkw.w.
...ww.wwkw...
....w.ww.....'''
def gown(f, l, r, y0, a, b, seed=0):
    p = [(l, y0), (r, y0)] + [(b + (a - b) * i / 8, -1 - ((i * 3 + seed) % 5) * (i % 2)) for i in range(9)]
    f.body(D, *p, d=3)
    for i in (1, 2): x = a + (b - a) * (i / 3 + .04); f.mark(tube((x, -7 + i, .6), (x, 0, .6)), 'n')
def arm(f, t, *p):
    f.limb(t, *[(x, y, 1.4) for x, y in p]); x, y = p[-1]; dx = x - p[-2][0]
    f.body(t, (x - 2, y - 1), (x + 2, y - 1), (x + 2.6, y + 3), (x + 1, y + 2), (x, y + 4), (x - 1, y + 2), (x - 2.6, y + 3), d=1)
def rest(back):
    f = Fig()
    for s in (-1, 1): arm(f, S, (s * 4, -19), (s * 7, -13), (s * 7, -6))
    gown(f, -4, 5, -21, -6, 7); f.stamp(BACK if back else REST, -6, -16); return f.cell()
def scream():
    f = Fig()
    for s in (-1, 1): arm(f, S, (s * 3, -17), (s * 9, -15), (s * 14, -9))
    gown(f, -4, 5, -20, -8, 9, 1); f.stamp(SCREAM, -8, -14); return f.cell()
def rside():
    f = Fig(); arm(f, FAR, (3, -18), (7, -13), (9, -7)); gown(f, -4, 4, -20, -8, 5); arm(f, S, (-1, -18), (0, -12), (4, -6)); f.stamp(RSIDE, -6, -17); return f.cell()
def sside():
    f = Fig(); arm(f, FAR, (3, -17), (-3, -20), (-11, -21)); gown(f, -3, 5, -19, -11, 7, 1); arm(f, S, (0, -17), (-6, -12), (-12, -12)); f.stamp(SSIDE, -5, -15); return f.cell()
def breath():
    f = Fig(); gown(f, -7, 7, -13, -8, 8, 2)
    f.solid(tube((-5, -10, 4), (0, -13, 5.5), (5, -10, 4)), *D, d=2)
    f.limb(S, (-7, -10, 1.7), (-9, -5, 1.6), (2, -4, 1.6)); f.limb(S, (7, -10, 1.7), (9, -6, 1.6), (-1, -6, 1.6))
    f.body(H, (-5, -15), (0, -18), (5, -15), (7, -8), (6, -1), (4, -4), (2, 0), (0, -4), (-2, 0), (-3, -4), (-6, -1), (-7, -8), d=2)
    for x in (-3, 1, 4): f.mark(tube((x, -11, .6), (x, -5, .6)), 'k')
    return f.cell()
def dead():
    f = Fig(); f.limb(S, (-12, -3, 1.7), (-19, -2, 1.6)); f.body(D, (-14, -5), (4, -8), (6, -1), (-16, -1), (-13, -3), d=2)
    f.limb(S, (2, -6, 1.7), (-3, -10, 1.6), (-8, -9, 1.6)); f.limb(S, (3, -2, 1.7), (-2, -1.6, 1.6), (-7, -1.6, 1.6))
    f.body(H, (5, -8), (13, -11), (22, -8), (27, -3), (22, -4), (24, 0), (15, -1), (5, -1), d=2)
    f.stamp('''
..eeeee.
.eeuueee
eekkkeee
ekrrrkeu
eekkkuu.
.uuuuu..''', 6, -2); return f.cell()
def wave(r, down, half=34):
    f = {}; w = 3 + r / 11
    for i in range(int(r * half / 8)):
        t = i / (r * half / 8) * 2 - 1; a = math.radians(half * t); th = w * (1 - abs(t) ** 2.4) + .8; rag = 1.6 * math.sin(t * 6 + r)
        for q in range(int(th * 3)):
            d = r + rag - q / 3; x, y = math.cos(a) * d, math.sin(a) * d
            f[(round(y), round(x * .7)) if down else (round(x), round(y * .8))] = 'W' if q < th * 1.6 else 'y'
    return Cell(ink(f), True)
N = {'walk1_d': rest(False), 'walk1_r': rside(), 'walk1_u': rest(True), 'wind': breath(), 'hit_d': scream(), 'hit_r': sside(), 'dead': dead(),
     **{f'fx_wave{i + 1}': wave(r, False) for i, r in enumerate((12, 24, 38))}, **{f'fx_down{i + 1}': wave(r, True) for i, r in enumerate((12, 24, 38))}}
save(__file__, N, [n for n in N if n[:2] == 'fx'])
