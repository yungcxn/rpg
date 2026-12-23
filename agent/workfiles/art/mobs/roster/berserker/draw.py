import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'samurai'))
from parts import *
# the head: 0,0 is the bottom of the beard's middle, 14 rows
HD = rows('''
....ss.sssu....
..ssssussssuu..
.sssssksssuuuu.
.ssskkkkkksuuu.
ssskeeeeeekuuuw
sskwkkeekkwkuuw
sskwwWwwWwwkuuw
sswwwweowwwwuuw
sskssseeousskuw
.ksssssussuuuk.
.sssussssusuuw.
sssusssssuuuuww
.s.ssussuu.uw..
...sssusuuw....
....ss.uuw.....
.....s..u......
''', 7, 15)
HR = rows('''
.....ss.ssu...
...ssssussuu..
..sssssussskk.
.ssssusssskkkk
sssssussskeeee
.sssusssskkkke
ssssusskwwWww.
ssskussuwwwwwo
.sskussukeeooo
sssksusskssssk
.ssksussssssuu
ssusssssussuu.
s.ssuusssssuuu
...su.ssussuu.
......sssuuu..
.......ss.u...
........s.....
''', 5, 16)
HU = rows('''
....ss.sssu....
..ssssussssuu..
.sssssusssuuuu.
.ssksssusskuuu.
sssksssusskuuuw
ssssksssuskuuuw
ssssksssusuuuuw
sskssksssusukuw
sskssksssusukuw
ssssssusssuuuuw
.sksssusskuukw.
ssksssusskuukuw
s.sskss.uuk.u.w
..s.ss...u..w..
''', 7, 14)
# the bear's pelt on his shoulders; 0,0 its top middle
FD = rows('''
......uuuuuwwww.......
.o.uuouuuuuwwwwww.w...
..ouuuuouuwwuwwwwwww..
.ouuuouuuwuuwwwwkwwww.
ouuuouuuwwuwwwwwwkwwww
.uuouuwuuuwwwkwwwwwwk.
ouuuuwwuuwwwkwwkwwwwww
uu.uw.wuw.ww.ww.ww.w.w
.u..w..u..w...w..w..w.
''', 10, 0)
FR = rows('''
....uuuuwww...
.o.uouuuwwwww.
..ouuuuwuwwww.
.ouuouuwuwwkww
ouuuouwuuwwwww
.uuouuwuwwwkww
ouuouwuuwwkww.
uu.uu.wuw.ww.w
.u..u..w...w..
''', 7, 0)
TD = rows('''
..bnnnknnn..
..bnnnknnn..
.bnnnnknnnn.
.bnnnnknnnn.
.uuuussuwww.
.bnnnnknnnn.
bnnkunknnknn
.nn.nn.nn.n.
''', 6, 7)
TR = rows('''
..bnnnnnn.
..bnnnnnn.
.bnnnnnnnn
.bnnnnnnnn
.uuuuuwsw.
.bnnnnnnnn
bnnknnnnkn
.nn.nn.nn.
''', 5, 7)
LEG = '''
.wwww.
.wwwk.
.ouuw.
ouuuww
.wwww.
'''
def legs(a, b): return put(at(rows(LEG, 3, 4), -4, -1 - a), at(rows(LEG, 2, 4), 3, -1 - b))
STEP = put(tube([(-2, -5), (-5, -3)], 2.2, 'wwk'), tube([(2, -5), (5, -3)], 2.2, 'wwk'), at(rows('.ouw.\nouuww\nwwww.', 2, 2), -7, -1), at(rows('.ouw.\nouuww\n.wwww', 2, 2), 6, -1))
WIDE = put(tube([(-3, -6), (-7, -3)], 2.4, 'wwk'), tube([(3, -6), (7, -3)], 2.4, 'wwk'), at(rows('.ouw.\nouuww\nwwww.', 2, 2), -9, -1), at(rows('.ouw.\nouuww\n.wwww', 2, 2), 9, -1))
AXE = rows('''
...yy.sw
..Wyyyuw
.WWyybuw
.WWybbuw
WWyybbuw
WWyybkuw
WWyyb.uw
.WWyb.uw
.WWy..uw
..W...uw
......uw
......uw
......uw
......uw
......uw
......uw
......uw
''', 6, 12)                                              # the edge to the left, 0,0 the grip
up_l = AXE; up_r = {(1 - x, y): c for (x, y), c in AXE.items()}
dn_l = {(x, -y): c for (x, y), c in AXE.items()}; dn_r = {(1 - x, -y): c for (x, y), c in AXE.items()}
fw_dn = {(-y, 1 - x): c for (x, y), c in AXE.items()}; fw_up = {(-y, x): c for (x, y), c in AXE.items()}   # pointing right
bk_up = {(y, x): c for (x, y), c in AXE.items()}; bk_dn = {(y, 1 - x): c for (x, y), c in AXE.items()}     # pointing left
hand = lambda: rows('.eeo\neeoo\neooo\n.oo.', 2, 2)
skin = lambda *p: tube(p, 2.6, 'eoo')
C = {}
for i in (1, 2):
    b = i - 1
    C[f'walk{i}_d'] = put(legs(0, 0) if i == 1 else legs(2, 0), at(TD, 0, -5), skin((-9, -13 + b), (-12, -9 + b)), skin((9, -13 + b), (12, -9 + b)), at(dn_l, -13, -8 + b), at(dn_r, 13, -8 + b),
                          at(hand(), -12, -8 + b), at(hand(), 13, -8 + b), at(FD, 0, -17 + b), at(HD, 0, -12 + b))
    C[f'walk{i}_r'] = put(at(bk_dn, -5, -9 + b), at(legs(0, 0), 0, 0) if i == 1 else STEP, at(TR, 0, -5), at(HR, 2, -13 + b), at(fw_dn, 6, -6 + b), skin((0, -11 + b), (2, -7 + b), (5, -6 + b)), at(hand(), 6, -5 + b), at(FR, -1, -16 + b))
    C[f'walk{i}_u'] = put(legs(0, 0) if i == 1 else legs(0, 2), at(TD, 0, -5), skin((-9, -13 + b), (-12, -9 + b)), skin((9, -13 + b), (12, -9 + b)), at(dn_l, -13, -8 + b), at(dn_r, 13, -8 + b),
                          at(hand(), -12, -8 + b), at(hand(), 13, -8 + b), at(FD, 0, -17 + b), at(HU, 0, -14 + b))
C['wind_d'] = put(WIDE, at(TD, 0, -5), at(up_r, -13, -22), at(up_l, 13, -22), skin((-8, -14), (-13, -16), (-13, -20)), skin((8, -14), (13, -16), (13, -20)), at(hand(), -13, -22), at(hand(), 13, -22), at(FD, 0, -17), at(HD, 0, -13))
C['wind_r'] = put(at(up_l, -4, -25), skin((4, -14), (-1, -22)), at(hand(), -4, -24), WIDE, at(TR, -1, -5), at(HR, 1, -13), at(bk_up, -13, -18), at(FR, -3, -16), skin((-3, -13), (-8, -13), (-12, -16)), at(hand(), -13, -17))
C['wind_u'] = put(at(up_r, -13, -22), at(up_l, 13, -22), WIDE, at(TD, 0, -5), skin((-8, -14), (-13, -16), (-13, -20)), skin((8, -14), (13, -16), (13, -20)), at(hand(), -13, -22), at(hand(), 13, -22), at(FD, 0, -17), at(HU, 0, -14))
C['hit_d'] = put(WIDE, at(TD, 0, -4), at(FD, 0, -15), at(HD, 0, -7), at(dn_r, -6, 2), at(dn_l, 7, 2), skin((-8, -9), (-9, -4), (-6, 0)), skin((8, -9), (9, -4), (6, 0)), at(hand(), -6, 1), at(hand(), 7, 1))
C['hit_r'] = put(WIDE, skin((4, -10), (10, -12)), at(fw_dn, 13, -13), at(hand(), 12, -12), at(TR, 0, -4), at(HR, 6, -8), at(FR, 0, -14), at(fw_dn, 12, -3), skin((2, -8), (7, -5), (10, -3)), at(hand(), 12, -2))
C['hit_u'] = put(at(up_r, -7, -20), at(up_l, 8, -20), skin((-8, -13), (-7, -18)), skin((8, -13), (8, -18)), at(hand(), -7, -20), at(hand(), 8, -20), WIDE, at(TD, 0, -4), at(HU, 0, -14), at(FD, 0, -15), )
C['dead'] = at(rot(put(WIDE, at(TD, 0, -5), skin((8, -13), (13, -15), (13, -20)), at(hand(), 13, -22), skin((-8, -13), (-12, -8), (-11, -4)), at(hand(), -11, -2), at(HU, 0, -13), at(FD, 0, -16))), 13, -2)
C['dead'] = put(at(bk_up, 4, 13), C['dead'], at(up_l, 21, -4))
px = {}                                                 # the chop: from over the head down before him
for t in range(0, 121):
    a = math.radians(-105 + 125 * t / 120); q = 1.2 + 5 * (t / 120) ** 1.5 * (1 if t < 105 else (120 - t) / 15)
    for j in range(int(q * 2) + 1): r = 25 - j / 2; px[round(math.cos(a) * r), round(math.sin(a) * r * .9) - 9] = 'W' if j < q * 1.1 else 'y'
C['fx_chop*'] = ring(px)
write(__file__, C)
