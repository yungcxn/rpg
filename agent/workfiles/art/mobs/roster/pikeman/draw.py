import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'samurai'))
from parts import *
# the head: 0,0 is the middle of the chin
HATD = '''
......Wy......
.....WWyb.....
...WWyWybbb...
..WWyyWybbbb..
..WyyyWybbbb..
..WyyyWybbbb..
.WWyyyyyybbbb.
WWyyyyyyyybbbn
Wyy.nnnnnn.bbn
'''
HATR = '''
.....WWWWy......
....WyyyyybB....
...WkkkkkkkkB...
..WWyyyyybbbb...
..Wyyyyyybbbb..y
W.Wyyyyyybbbb.yy
WWyyyyyyyybbbbyb
.WWyyyyyyybbbbb.
...nnnnnnnnnn...
'''.replace('B', 'b')
HD = put(rows('''
.wukkkkkkuw.
.weeeeeeeow.
.wkkeeekkow.
.weWkekWeow.
..eeeoeeoo..
..wuuuuuuw..
...wwuuww...
....wwww....
''', 5, 7), at(rows(HATD, 6, 8), 0, -7))
HR = put(rows('''
.wwukkkkkk.
.wwwueeeee.
.wwuuekkke.
.wwueeWke..
..wueeeeeeo
..wwwuuuuo.
...wwuuuuw.
....wwwww..
''', 4, 7), at(rows(HATR, 6, 8), 0, -7))
HU = put(rows('''
.uwwwuwwwww.
.uwwwuwwwww.
.uwwuwwwuww.
.uwwuwwwuww.
.uwwuwwwwww.
..wuwwuwww..
..wuwwwwww..
...wwwwww...
''', 5, 7), at(rows(HATD, 6, 8), 0, -7))
# the trunk: 0,0 is the middle of the belt
TD = rows('''
..WWyyyybb..
.WWyyykybbb.
.WyyyykybbN.
.yyyyykybbn.
..yyyybbbn..
.uuusuwwww..
'''.replace('N', 'n'), 6, 5)
TU = rows('''
..WWyWbbbb..
.WWyyWybbbb.
.WyyyWybbbN.
.yyyyWybbbn.
..yyyybbbn..
.uuuuuwwww..
'''.replace('N', 'n'), 6, 5)
TR = rows('''
..WWyyyb..
.WWyyyyyb.
.Wyyyyybbn
.yyyyybbbn
..yyybbbn.
.uuuuwwww.
''', 5, 5)
S = '''
..psp.
.ppsps
ppspsw
ppspsw
ppspsw
.wsww.
..eoo.
..oou.
'''
SL = rows(S, 5, 0)
SR = flip(rows(S.replace('eoo', 'ooe'), 5, 0))
def legs(a, b, far=0):                                    # the puffed breeches, stockings, shoes; a, b lift a foot
    leg = lambda up: rows('''
.ppspw.
ppspsww
ppspsww
.wspww.
''' + '..uuu..\n' * (2 - up) + '..www..', 3, 5 - up)
    return put(at(leg(a), -4 - far, -1 - a), at(leg(b), 3 + far, -1 - b))
STEP = rows('''
...ppspkpspw...
..ppspwkppspw..
..ppsww.kpspsw.
...wsw...ppspw.
..uuu.....uuu..
.uuu......uuu..
.www......wwww.
''', 7, 6)
SN = rows('''
..pspw.
.pspspw
ppspspw
ppspspw
ppspsww
.wspww.
''', 3, 0)
def pike(x, y, dx, dy, n=42, back=20):                    # x y the front hand; n px of shaft ahead of it
    p = lambda k: (round(x + dx * k), round(y + dy * k)); a, b, t = p(-back), p(n - 7), p(n); w = 1 if dx else 0
    px = put(bar(*a, *b, 'ow'), {})
    s = (0, 1) if abs(dx) > abs(dy) else (1, 0); f = (s[1] if dy else 0, 0)
    head = {}
    for k in range(9):
        q = p(n - 7 + k); h = (0, 1, 1, 1, 1, 1, 0, 0, 0)[k]
        for i in range(-h, h + 2): head[q[0] + s[0] * i, q[1] + s[1] * i] = 'W' if i <= 0 else 'y'
    return put(px, ring(head))
hand = lambda: rows('eeo\neoo\noou', 1, 1)
C = {}
for i in (1, 2):
    b = i - 1; l = legs(0, 0) if i == 1 else legs(2, 0); L = legs(0, 0) if i == 1 else legs(0, 2)
    lr = at(put(at(legs(0, 0), 0, 0)), 0, 0)
    side = put(at(rows('.ppspw.\nppspsww\nppspsww\n.wspww.\n..uuu..\n..uuu..\n..wwww.', 3, 6), 0, 0)) if i == 1 else STEP
    C[f'walk{i}_d'] = put(l, at(TD, 0, -6), at(SR, 5, -11 + b), at(HD, 0, -11), pike(-9, -7 + b, 0, -1, 32, 6), at(SL, -5, -11 + b))
    C[f'walk{i}_r'] = put(side, at(TR, 0, -6), at(HR, 0, -11), pike(9, -8 + b, 0, -1, 31, 7), tube([(0, -5 + b), (8, -7 + b)], 2, 'ppw'), at(SN, 0, -11 + b), at(hand(), 9, -7 + b))
    C[f'walk{i}_u'] = put(pike(9, -7 + b, 0, -1, 32, 6), at(L, 0, 0), at(TU, 0, -6), at(SL, -5, -11 + b), at(SR, 5, -11 + b), at(HU, 0, -11))
ARM = lambda *p: tube(p, 2, 'ppw')
WD = put(tube([(-3, -6), (-7, -2)], [3.4, 1.8], 'ppw'), tube([(3, -6), (7, -2)], [3.4, 1.8], 'ppw'), at(rows('www', 1, 0), -8, -1), at(rows('www', 1, 0), 8, -1))
SHW = at(SL, 0, 0)
# drawn back: the shaft level at the shoulder, the butt far behind; then the whole man behind the point
C['wind_d'] = put(WD, at(TD, 0, -5), at(SR, 5, -11), at(HD, 0, -11), pike(-9, -5, 0, 1, 22, 13), at(SL, -5, -12), at(hand(), -8, -4))
C['wind_r'] = put(at(STEP, -1, -1), at(TR, -2, -6), at(HR, -2, -11), pike(4, -9, 1, 0, 17, 27), ARM((-6, -7), (-10, -9)), at(hand(), -11, -8), at(SN, -3, -11), at(hand(), 3, -8))
C['wind_u'] = put(pike(6, -9, 0, -1, 24, 8), WD, at(TU, 0, -5), at(SL, -5, -11), at(SR, 6, -13), at(HU, 0, -11))
C['hit_d'] = put(WD, at(TD, 0, -5), at(SR, 6, -13), at(HD, 0, -9), pike(-4, 0, 0, 1, 40, 10), ARM((-6, -7), (-5, -2)), at(SL, -6, -12), at(hand(), -3, 0))
C['hit_r'] = put(tube([(-3, -6), (-9, -2)], [3.4, 1.8], 'ppw'), at(rows('www', 1, 0), -11, -1), tube([(3, -6), (8, -3)], [3.4, 2], 'ppw'), at(rows('wwww', 1, 0), 9, -1),
                 at(TR, 0, -6), at(HR, 3, -10), pike(14, -8, 1, 0, 32, 20), ARM((2, -8), (8, -6), (12, -7)), at(SN, 0, -11), at(hand(), 13, -7))
C['hit_u'] = put(pike(5, -14, 0, -1, 32, 8), ARM((5, -10), (5, -14)), at(hand(), 5, -15), WD, at(TU, 0, -5), at(SL, -6, -10), at(SR, 5, -13), at(HU, -1, -12))
C['dead'] = at(rot(put(at(legs(1, 0), 0, 4), tube([(-3, -4), (-4, 1)], 3, 'ppw'), tube([(3, -4), (3, 1)], 3, 'ppw'), tube([(5, -10), (9, -14)], 2, 'ppw'), at(hand(), 10, -16), at(TU, 0, -6), at(SL, -6, -9), at(SR, 5, -13),
                       at(rows('''
.wuwwwwuwww.
wuwwwuwwwuww
wuwwwuwwwuww
wuwwuwwwuwww
.wwuwwwwwww.
..wwwuwwuw..
''', 5, 6), 0, -11))), 10, -4)
C['dead'] = put(at(rot(rows(HATD, 6, 8)), -18, 2), C['dead'], at(pike(0, 0, 1, 0, 24, 18), 4, 7))
write(__file__, C)
