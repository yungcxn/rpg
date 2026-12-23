import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'samurai'))
from parts import *
# the head: 0,0 is the middle of the chin
HD = rows('''
....bnnn....
..bbnnnnnn..
.bbnnnnnnnn.
.bnnnnnnnnk.
.wwrrrrwwww.
.nkkkkkkkkn.
.nekkeekkon.
.noWkeoWkun.
.bnkkkkkknk.
.bbnnnnnnnk.
..bnnnnnnk..
...nnnnnk...
''', 5, 11)
HR = rows('''
....bbnnn...
..bbnnnnnn..
.bbnnnnnnnk.
.bnnnnnnnnk.
.wwwwrrrrrr.
.nnnnkkkkkk.
.nnnkeekkke.
.bnnkoeeWko.
.bnnnkkkkkkk
.bbnnnnnnnnk
..bnnnnnnnk.
...nnnnnkk..
''', 5, 11)
HU = rows('''
....bnnn....
..bbnnnnnn..
.bbnnnnnnnn.
.bnnnnnnnnk.
.wrrrrwwwww.
.bnnwwwwnnk.
.bnwwwnwwnk.
.bnnnnnnnnk.
.bnnnnnnnnk.
.bbnnnnnnnk.
..bnnnnnnk..
...nnnnnk...
''', 5, 11)
TD = rows('''
.bnnnknnn.
bbnnkknnnk
.bnnnkknnk
.bbnnnknk.
.wrrrwwww.
.bnnnnnnk.
''', 5, 5)
TU = rows('''
.bnnnnnnn.
bbnnnnnnnk
.bnnnnnnnk
.bbnnnnnk.
.wrrrwwww.
.bnnnnnnk.
''', 5, 5)
TR = rows('''
.bbnnnnn.
bbnnnnnnk
bnnnnnnnk
.bnnnnnk.
.wrrrwww.
.bnnnnnk.
''', 4, 5)
FOOT = lambda x, y, d=1: at(rows('.bnn.\n.wwk.\n.wwww' if d > 0 else '.bnn.\n.wwk.\nwwww.', 2, 2), x, y)
leg = lambda *p: tube(p, 2.1, 'bnk')
def legs(a, b): return put(leg((-3, -5), (-4, -3 - a)), leg((3, -5), (4, -3 - b)), FOOT(-4, -1 - a, -1), FOOT(4, -1 - b))
STAND = put(leg((2, -5), (3, -3)), FOOT(3, -1), leg((-1, -5), (-3, -3)), FOOT(-3, -1))
STEP = put(leg((2, -5), (6, -3)), FOOT(7, -1), leg((-1, -5), (-6, -4)), FOOT(-8, -2))
WIDE = put(leg((-3, -5), (-7, -3)), leg((3, -5), (7, -3)), FOOT(-8, -1, -1), FOOT(8, -1))
LUNGE = put(leg((-3, -5), (-10, -3)), FOOT(-12, -1), leg((3, -5), (8, -4)), FOOT(9, -1))
arm = lambda *p: tube(p, 2, 'bnk')
hand = lambda: rows('eeo\nwww\nwww', 1, 1)
tail = lambda *p: tube(p, [1.4] + [1.9] * (len(p) - 2) + [1.2], 'rww')
neck = lambda w=9: rows('.' + 'r' * (w - 4) + 'ww.\n' + 'w' * w, w // 2, 0)
def blade(x0, y0, x1, y1): return put(bar(x0, y0, x1, y1, 'Wy'), at(ring({(0, 0): 's', (1, 0): 'u', (0, 1): 'u', (1, 1): 'w'}), x0, y0))
C = {}
for i in (1, 2):
    b = i - 1; w = 3 * b
    C[f'walk{i}_d'] = put(tail((2, -12), (8, -12 - b), (12, -9 - w), (15, -10 + w)), legs(0, 0) if i == 1 else legs(2, 0), at(TD, 0, -5), blade(-9, -5 + b, -15, 2 + b), arm((-4, -9 + b), (-8, -8 + b), (-8, -6 + b)), at(hand(), -8, -5 + b),
                          arm((4, -9 + b), (8, -7 + b), (6, -5 + b)), at(hand(), 5, -5 + b), at(neck(), 0, -11 + b), at(HD, 0, -11 + b))
    C[f'walk{i}_r'] = put(tail((-2, -12), (-8, -13 + b), (-13, -10 - w), (-18, -11 + w)), arm((2, -8), (6, -6)), at(hand(), 8, -6), STAND if i == 1 else STEP, at(TR, 0, -5), at(neck(8), 0, -11 + b), at(HR, 1, -11 + b),
                          blade(-6, -5 + b, -16, -2 + b), arm((-1, -8 + b), (-5, -7 + b)), at(hand(), -6, -5 + b))
    C[f'walk{i}_u'] = put(blade(9, -7 + b, 15, -14 + b), legs(0, 0) if i == 1 else legs(0, 2), at(TU, 0, -5), arm((-4, -9 + b), (-8, -7 + b), (-6, -5 + b)), at(hand(), -7, -5 + b), arm((4, -9 + b), (8, -8 + b)), at(hand(), 9, -6 + b),
                          at(HU, 0, -11 + b), at(neck(), 0, -11 + b), tail((-1, -10), (-6, -8 - b), (-10, -4 + w), (-14, -5 - w)))
# up tall over his man, both fists on the hilt; then the whole weight behind the stab
C['wind_d'] = put(tail((2, -13), (9, -15), (14, -20), (17, -26)), legs(0, 0), at(TD, 0, -6), at(neck(), 0, -13), blade(3, -28, 16, -30), arm((5, -11), (10, -17), (5, -25)), arm((-5, -11), (-10, -18), (-3, -26)), at(hand(), 1, -27), at(HD, 0, -13))
C['wind_r'] = put(tail((-2, -14), (-9, -13), (-12, -7), (-17, -5)), arm((2, -10), (3, -17), (-2, -25)), STAND, at(TR, 0, -6), at(neck(8), 0, -13), at(HR, 1, -13), blade(-3, -26, 10, -30), arm((-2, -10), (-8, -16), (-5, -24)), at(hand(), -4, -26))
C['wind_u'] = put(blade(8, -24, 8, -38), arm((4, -11), (10, -16), (8, -22)), arm((-3, -11), (-3, -19), (5, -24)), at(hand(), 8, -24), legs(0, 0), at(TU, 0, -6), at(HU, 0, -13), at(neck(), 0, -13), tail((-1, -12), (-7, -10), (-11, -5), (-15, -4)))
C['hit_d'] = put(tail((2, -11), (8, -16), (13, -17), (16, -22)), LUNGE, at(TD, 0, -4), at(neck(), 0, -8), at(HD, 1, -7), blade(-4, 1, -4, 15), arm((5, -7), (4, -2), (-2, 0)), arm((-4, -7), (-7, -4), (-5, -1)), at(hand(), -4, 1))
C['hit_r'] = put(tail((-2, -12), (-9, -15), (-15, -13), (-21, -16)), LUNGE, at(TR, 1, -5), arm((3, -9), (12, -8)), at(neck(8), 3, -10), at(HR, 4, -9), blade(15, -8, 29, -6), arm((1, -8), (7, -5), (13, -7)), at(hand(), 14, -7))
C['hit_u'] = put(blade(4, -18, 4, -32), arm((5, -10), (4, -17)), at(hand(), 4, -18), LUNGE, at(TU, 0, -5), at(HU, 0, -10), at(neck(), 0, -10), tail((-1, -9), (-7, -6), (-13, -4), (-16, 1)))
C['dead'] = at(rot(put(leg((-3, -4), (-5, 1)), leg((3, -4), (3, 1)), FOOT(-6, 4, -1), FOOT(4, 4), at(TU, 0, -5), arm((4, -9), (9, -12), (8, -17)), at(hand(), 8, -19), arm((-4, -9), (-8, -5)), at(hand(), -9, -3), at(HU, 0, -11), at(neck(), 0, -11), tail((-1, -11), (-7, -13), (-9, -18), (-8, -24)))), 10, -4)
C['dead'] = put(C['dead'], at(blade(0, 0, 13, 2), -2, 7))
write(__file__, C)
