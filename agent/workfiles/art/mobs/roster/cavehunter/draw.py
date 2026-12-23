import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'samurai'))
from parts import *
# the head under the skull of a cave bear: 0,0 is the middle of the chin
HD = rows('''
....WWWWyy....
..WWWWWWyyyy..
.WWWWWWWyyyyb.
.WkkkWWWkkkyb.
.WkkkWWykkkyb.
.WWkWWWyykyyb.
..WWWkkkWyyb..
.sWWWWkWWyyyu.
sskWkWkWkykyuu
suWkkkkkkkkWuw
suykWkoukWkyuw
ssukkoouukkuuw
s.suuoouuuuuw.
..ssuuuuuuw.w.
...swwwwww....
.....wwww.....
''', 6, 13)
HR = rows('''
....WWWWy.......
..WWWWWWWyy.....
.sWWWWWWWWyyy...
.sWWWWWkkkWWyyy.
ssWWWyykkkWWWWyy
sssWWyyykyWWWWkk
ssusWWyyyyyyyykb
susssuykWkykyk..
ssuosuykkkkWy...
ssusuukkWkWkW...
sssssuukkoookk..
s.ssusuuoouuo...
.sssuuuuuuuu....
..ssuwwuuww.....
.s.s..wwww......
''', 6, 13)
HU = rows('''
....WWWWyy....
...WWWWWyyyy..
..WWWWkWyyyyb.
.sWWWWkWyyybu.
ssWWWWWyyyyuuu
sswsWWyybuuuuu
sswssssuukuuuw
.sswsssuwwkuuw
ssskswsuuwkuw.
sswksssuukuuuw
s.sswsswuukuww
.sssksssuwuuw.
ss.sskssuuu.uw
.s..ss.uuw..w.
''', 6, 13)
TD = rows('''
..eeoossu..
.eeesssuuu.
.eesswwsuu.
.essswsuuu.
..sssssuuu.
.wwwwwwwww.
.sswwssuwu.
ssswssuuuuu
.s.ss.uu.u.
''', 5, 6)
TU = rows('''
..ssssuuu..
.ssswssuuu.
.sswwssuuo.
.sssssswoo.
..sswssuuu.
.wwwwwwwww.
.sswssuuwu.
ssssswwuuuu
.s.ss.uu.u.
''', 5, 6)
TR = rows('''
..sssouu.
.sswsssuu
.swwssuuu
.sssswsuu
..ssswuu.
.wwwwwwww
.sswssuwu
sssssuuuu
.s.ss.uu.
''', 4, 6)
LEG = '''
.eoo.
.eoo.
.uuw.
uuuww
.wwww
'''
def legs(a, b): return put(at(rows(LEG, 2, 4), -3, -1 - a), at(rows(LEG, 2, 4), 3, -1 - b))
FOOT = lambda x, y: at(rows('.uuw.\nuuuww\n.wwww', 2, 2), x, y)
STEP = put(tube([(-2, -5), (-6, -3)], 1.8, 'eou'), tube([(2, -5), (5, -2)], 1.8, 'eou'), FOOT(-7, -2), FOOT(5, -1))
WIDE = put(tube([(-3, -6), (-7, -2)], 2, 'eou'), tube([(3, -6), (7, -2)], 2, 'eou'), FOOT(-8, -1), FOOT(8, -1))
LUNGE = put(tube([(-3, -6), (-9, -3)], 2.2, 'eou'), tube([(3, -6), (8, -2)], 2.2, 'eou'), FOOT(-11, -2), FOOT(9, -1))
hand = lambda: rows('eeo\neoo\noou', 1, 1)
skin = lambda *p: tube(p, 2, 'eou')
def spear(x0, x1):                                        # level, the stone to the right
    px = {}
    for x in range(x0, x1 - 8): px[x, 0], px[x, 1] = ('o', 'u') if x < x1 - 12 else ('s', 'w')
    for i, h in enumerate((1, 2, 2, 2, 1, 1, 0, 0)):
        for y in range(-h, h + 2): px[x1 - 8 + i, y] = 'W' if y <= 0 else 'y' if y < h + 1 else 'b'
    return ring(px)
down = lambda p: {(-y, x): c for (x, y), c in p.items()}; up = lambda p: {(y, -x): c for (x, y), c in p.items()}
C = {}
for i in (1, 2):
    b = i - 1
    C[f'walk{i}_d'] = put(legs(0, 0) if i == 1 else legs(2, 0), at(TD, 0, -6), skin((-5, -11 + b), (-8, -8 + b), (-7, -6 + b)), at(hand(), -7, -4 + b), skin((5, -11 + b), (8, -8 + b), (7, -6 + b)), at(hand(), 7, -4 + b), at(HD, 0, -11))
    C[f'walk{i}_r'] = put(skin((-1, -9), (4, -7 + b)), at(hand(), 6, -7 + b), legs(0, 0) if i == 1 else STEP, at(TR, 0, -6), at(HR, 0, -11), skin((-1, -9 + b), (-4, -6 + b), (-2, -5 + b)), at(hand(), 0, -4 + b))
    C[f'walk{i}_u'] = put(skin((-5, -11 + b), (-8, -8 + b), (-7, -6 + b)), at(hand(), -7, -4 + b), skin((5, -11 + b), (8, -8 + b), (7, -6 + b)), at(hand(), 7, -4 + b), legs(0, 0) if i == 1 else legs(0, 2), at(TU, 0, -6), at(HU, 0, -11))
C['wind_d'] = put(WIDE, at(TD, 0, -6), skin((5, -10), (9, -8), (8, -5)), at(hand(), 8, -4), at(HD, 1, -10), at(down(spear(-10, 18)), -11, -14), skin((-5, -9), (-10, -10), (-11, -14)), at(hand(), -11, -16))
C['wind_r'] = put(skin((0, -10), (6, -8)), at(hand(), 8, -9), LUNGE, at(TR, -2, -6), at(spear(-17, 18), -5, -18), at(HR, -3, -10), skin((-4, -8), (-10, -9), (-11, -15)), at(hand(), -11, -17))
C['wind_u'] = put(at(up(spear(-10, 18)), 11, -16), skin((5, -9), (10, -10), (11, -14)), at(hand(), 11, -16), WIDE, skin((-5, -10), (-9, -8), (-8, -5)), at(hand(), -8, -4), at(TU, 0, -6), at(HU, -1, -10))
C['hit_d'] = put(LUNGE, at(TD, 0, -5), skin((5, -9), (11, -10)), at(hand(), 13, -9), at(HD, 0, -6), skin((-5, -7), (-4, -2)), at(hand(), -2, 0))
C['hit_r'] = put(skin((-3, -9), (-10, -9)), at(hand(), -12, -8), LUNGE, at(TR, 1, -6), at(HR, 4, -8), skin((2, -7), (7, -5), (12, -2)), at(hand(), 13, -1))
C['hit_u'] = put(skin((5, -12), (8, -19)), at(hand(), 8, -21), LUNGE, at(TU, 0, -6), skin((-5, -9), (-10, -8)), at(hand(), -12, -7), at(HU, 0, -11))
C['dead'] = at(rot(put(tube([(-3, -3), (-5, 2)], 2, 'eou'), tube([(3, -3), (3, 2)], 2, 'eou'), FOOT(-6, 5), FOOT(4, 5), at(TU, 0, -6), skin((5, -10), (10, -13), (9, -18)), at(hand(), 9, -20), skin((-5, -9), (-9, -5)), at(hand(), -10, -3), at(HU, 0, -11))), 10, -4)
C['fx_spear'] = spear(-16, 16)
C['fx_spearv'] = up(spear(-16, 16))
stuck = tube([(0, -2), (12, -22)], .9, 'oou')
C['fx_stuck'] = put(ring({**{p: c for p, c in stuck.items() if c != 'k'}}), at(rows('sws\nwsw', 1, 0), 2, -7), rows('''
...ww...
.wwuuww.
wwuwwuww
''', 4, 1))
write(__file__, C)
