import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'skeleton'))
from bits import *
SHIELD = '''
...yWWWyyyyyb...
.yyuuuuyyuwwwbb.
yyuuuuwyywwwwwbb
yuuuwwwyywwwwwwb
yuuwwwwyywwkwwwb
yuwwwwwyywkswwwb
yuwwwwwyykswwwwb
yuwwwyyyyyywwwwb
yuwwyyWWyybbwwwb
yyyyyWWyyybbbbbb
yybbyyyyybbbbbnb
yuwwyyyybbbnwwwb
yuwwwbbbbbnwwwwb
yuwwwwwybwwwwwwb
yuwkwwwybwwwwnnb
yuswkwwybwwwwnnb
yuwswwwybwwwwnnb
yuwwwwwybwwwnnnb
yywwwwwybwwnnnbb
.ybwwwwybwnnnbb.
..bbbbbbbbbbbb..
....bbbbbbbb....'''
FRONT = '''
....ybbbbn...
..yyybbbbbnn.
.yybbbbbbbbnn
.ybbbbbbbbbnn
.suuuuuuuuuww
.nkkkkyykkkkn
.nkWkkyykWkkn
.nnuooyyoounn
.nnnuobbouunn
.nnnnkkkknnn.
..nnnnnnnnn..'''
SIDE = '''
...ybbbbn....
..yybbbbbnn..
.yybbbbbbbnn.
.ybbbbbbbbnn.
.suuuuuuuuuww
.nnnnkkkkkkyy
.nnnnnkkkWkyb
.nnnnnnuookyb
.nnnnnnnuoooo
..nnnnnnnuuo.
...nnnnnnn...'''
BACK = '''
....ybbbbn...
..yyybbbbbnn.
.yybbbbbbbbnn
.ybbbbbbbbbnn
.suuuuuuuuuww
.nbnnnnnnnnnn
.nbnnnnknnnnk
.nnnnnnnknnkk
.nnnnnnnnnnkk
..nnnnnnnnnk.'''
CLOTH, LEG = ('w', 'u', 's'), ('k', 'n', 'b')
def boot(p, x, y, side): return p.art('.wwww\nwwuww' if side < 0 else ('wwuw.\nwwwwu'), x, y - 1)
SHIELD_R = '''
..Wyyyy....
.yuuyuwb...
yuuwywwwb..
yuwwywwwb..
yuwwykwwb..
yuwwyskwb..
yuwwywwwb..
yuwyyyybwb.
yuyyWWyybb.
yyyyWWyybbb
ybyyyyybbbb
yuwyyybbbb.
yuwwbbbwb..
yuwwywwwb..
yuwwywwwb..
yukwywwnb..
yuskywwnb..
yuwwywnnb..
yuwwywnnb..
.ywwywnb...
.ybwynnb...
..bbbbb....'''
def edge(p, x, y, lean=0):                                   # the shield seen from the side; lean: px its top stands ahead of its foot
    rows = SHIELD_R.strip('\n').split('\n'); off = [round(lean * (21 - j) / 21) for j in range(22)]; m = min(off)
    return p.art('\n'.join('.' * (o - m) + r for o, r in zip(off, rows)), x + m, y - 21)
def front(step, h=0):
    p = P(); a, b = (0, -2) if step == 1 else (-2, 0)
    p.limb(LEG, (-3, -5, 2.2), (-4, -2 + a, 2.1)); boot(p, -7, a, -1); p.limb(LEG, (3, -5, 2.2), (5, -2 + b, 2.1)); boot(p, 3, b, 1)
    p.shape(CLOTH, (-8, -16), (8, -16), (8, -4), (-8, -4), d=2); p.limb(CLOTH, (8, -14, 2.4), (10, -10, 2.2), (8, -7, 2)); p.limb(CLOTH, (-8, -14, 2.4), (-10, -10, 2.2), (-8, -7, 2))
    return p.art(FRONT, -6, -28 + h).art(SHIELD, -8, -19 - h)
def body_r(p, x=0, h=0):
    p.shape(CLOTH, (-6 + x, -17 + h), (4 + x, -17 + h), (5 + x, -9 + h), (4 + x, -3 + h), (-7 + x, -3 + h), d=2); return p.mark(poly((-8 + x, -8 + h), (6 + x, -8 + h), (6 + x, -6 + h), (-8 + x, -6 + h)), 'w')
def side(step, h=0):
    p = P()
    if step == 1: p.limb(LEG, (1, -4, 2.2), (4, -2, 2.1)); boot(p, 2, 0, 1); p.limb(LEG, (-3, -4, 2.2), (-5, -2, 2.1)); boot(p, -7, 0, 1)
    else: p.limb(LEG, (1, -4, 2.2), (0, -3, 2.1)); boot(p, 0, -1, 1); p.limb(LEG, (-3, -4, 2.2), (-2, -2, 2.1)); boot(p, -4, 0, 1)
    body_r(p, -1); p.art(SIDE, -8, -27 + h); p.limb(CLOTH, (-3, -14, 2.4), (-2, -9, 2.3), (4, -10, 2))
    return edge(p, 4, 1 - h)
def back(step, h=0):
    p = P(); a, b = (0, -2) if step == 1 else (-2, 0); p.art(SHIELD, -8, -21 - h, table={c: 'n' for c in 'wuksn'})
    p.limb(LEG, (-3, -5, 2.2), (-4, -2 + a, 2.1)); boot(p, -7, a, -1); p.limb(LEG, (3, -5, 2.2), (5, -2 + b, 2.1)); boot(p, 3, b, 1)
    p.limb(CLOTH, (-7, -14, 2.4), (-9, -10, 2.2), (-7, -8, 2)); p.limb(CLOTH, (7, -14, 2.4), (9, -10, 2.2), (7, -8, 2))
    p.shape(CLOTH, (-7, -17), (7, -17), (6, -9), (7, -3), (-7, -3), (-6, -9), d=2); p.mark(poly((-8, -8), (8, -8), (8, -6), (-8, -6)), 'w'); p.mark(tube((-6, -16, 1), (6, -8, 1)), 'w')
    return p.art(BACK, -6, -27 + h)
def wind_d():                                                # the shield goes up, he sinks down under it
    p = P(); p.limb(LEG, (-4, -5, 2.4), (-9, -5, 2.3), (-9, -2, 2.1)); boot(p, -12, 0, -1); p.limb(LEG, (4, -5, 2.4), (9, -5, 2.3), (9, -2, 2.1)); boot(p, 8, 0, 1)
    p.shape(CLOTH, (-7, -14), (7, -14), (7, -3), (-7, -3), d=2); p.mark(poly((-8, -6), (8, -6), (8, -4), (-8, -4)), 'w')
    p.art(FRONT, -6, -20); p.art(SHIELD, -8, -36)
    for s in (-1, 1): p.limb(CLOTH, (8 * s, -11, 2.4), (11 * s, -15, 2.2), (9 * s, -19, 2)); p.art('oou\nouu\nouu', 9 * s - 1, -22)
    return p
def hit_d():                                                 # driven into the ground before him, he hangs over it
    p = P(); p.limb(LEG, (-4, -7, 2.4), (-9, -8, 2.3), (-11, -5, 2.1)); boot(p, -14, -3, -1); p.limb(LEG, (4, -7, 2.4), (9, -8, 2.3), (11, -5, 2.1)); boot(p, 10, -3, 1)
    p.shape(CLOTH, (-8, -15), (8, -15), (8, -4), (-8, -4), d=2); p.limb(CLOTH, (-8, -13, 2.4), (-10, -8, 2.2)); p.limb(CLOTH, (8, -13, 2.4), (10, -8, 2.2))
    return p.art(FRONT, -6, -20).art(SHIELD, -8, -13)
def wind_r():
    p = P(); p.limb(LEG, (1, -5, 2.4), (6, -5, 2.3), (6, -2, 2.1)); boot(p, 5, 0, 1); p.limb(LEG, (-5, -5, 2.4), (-9, -4, 2.3), (-10, -2, 2.1)); boot(p, -12, 0, 1)
    body_r(p, -4, 1); p.art(SIDE, -12, -25); p.limb(CLOTH, (-6, -12, 2.4), (-1, -9, 2.3), (4, -14, 2)); return edge(p, 5, -8, -6)
def hit_r():
    p = P(); p.limb(LEG, (0, -5, 2.4), (6, -5, 2.3), (7, -2, 2.1)); boot(p, 6, 0, 1); p.limb(LEG, (-6, -6, 2.4), (-11, -4, 2.3), (-15, -2, 2.1)); boot(p, -18, 0, 1)
    p.shape(CLOTH, (-9, -11), (0, -17), (6, -13), (3, -5), (-7, -3), d=2); p.mark(tube((-8, -7, 1), (3, -6, 1)), 'w'); p.art(SIDE, -2, -24)
    p.limb(CLOTH, (-1, -13, 2.4), (4, -8, 2.3), (10, -10, 2)); return edge(p, 8, 2, 8)
def wind_u():
    p = P(); p.art(SHIELD, -8, -35, table={c: 'n' for c in 'wuksn'}); p.limb(LEG, (-4, -5, 2.4), (-9, -5, 2.3), (-9, -2, 2.1)); boot(p, -12, 0, -1); p.limb(LEG, (4, -5, 2.4), (9, -5, 2.3), (9, -2, 2.1)); boot(p, 8, 0, 1)
    for s in (-1, 1): p.limb(CLOTH, (7 * s, -11, 2.4), (11 * s, -14, 2.2), (8 * s, -19, 2)); p.art('oou\nouu\nouu', 8 * s - 1, -21)
    p.shape(CLOTH, (-7, -14), (7, -14), (6, -7), (7, -3), (-7, -3), (-6, -7), d=2); p.mark(poly((-8, -6), (8, -6), (8, -4), (-8, -4)), 'w'); p.mark(tube((-6, -13, 1), (6, -6, 1)), 'w'); return p.art(BACK, -6, -21)
def hit_u():
    p = P(); p.art(SHIELD, -8, -34, table={c: 'n' for c in 'wuksn'}); p.limb(LEG, (-4, -5, 2.4), (-8, -3, 2.3), (-9, -1, 2.1)); boot(p, -12, 1, -1); p.limb(LEG, (4, -5, 2.4), (7, -5, 2.3), (6, -3, 2.1)); boot(p, 5, -1, 1)
    for s in (-1, 1): p.limb(CLOTH, (7 * s, -15, 2.4), (10 * s, -19, 2.2), (8 * s, -23, 2)); p.art('oou\nouu\nouu', 8 * s - 1, -25)
    p.art(BACK, -6, -27)
    p.shape(CLOTH, (-7, -19), (7, -19), (6, -9), (7, -4), (-7, -4), (-6, -9), d=2); p.mark(poly((-8, -9), (8, -9), (8, -7), (-8, -7)), 'w'); return p.mark(tube((-6, -18, 1), (6, -9, 1)), 'w')
def dead():
    p = P(); p.limb(LEG, (-4, -2, 2.4), (-10, -4, 2.3), (-15, -3, 2.1)); p.limb(LEG, (-4, 1, 2.4), (-10, 2, 2.3), (-15, 2, 2.1)); p.art('ww\nwu\nww\nww', -18, -6); p.art('ww\nwu\nww\nww', -18, 0)
    p.shape(CLOTH, (-6, -7), (5, -7), (6, 3), (-6, 3), d=2); p.mark(poly((-3, -8), (-1, -8), (-1, 4), (-3, 4)), 'w')
    p.art('''
...nnnnuuy...
..nnnnnuybbb.
.nnnooousbbbb
.nnookkusbbbb
.nnooooyybbbn
.nnuokkusbbnn
.nnnuoousbbnn
..nnnnnuwbnn.
...nnnnuwn...''', 4, -7)
    turn = SHIELD.strip('\n').split('\n'); lay = '\n'.join(''.join(turn[21 - y][x] for y in range(22)) for x in range(0, 16, 2)); p.art(lay, -10, 3)
    return p.limb(CLOTH, (2, -3, 2.4), (6, 2, 2.2), (9, 4, 2)).art('oou\nouu\nouu', 10, 3)
if __name__ == '__main__':
    write(__file__, 'shield bearer: y b n iron, w u the painted shield, u s w leather, n mail', {
        'walk1_d': front(1), 'walk2_d': front(2, 1), 'wind_d': wind_d(), 'hit_d': hit_d(), 'walk1_r': side(1), 'walk2_r': side(2, 1), 'wind_r': wind_r(), 'hit_r': hit_r(),
        'walk1_u': back(1), 'walk2_u': back(2, 1), 'wind_u': wind_u(), 'hit_u': hit_u(), 'dead': dead()})
