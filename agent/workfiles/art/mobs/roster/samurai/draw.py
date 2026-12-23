from parts import *
# the head: 0,0 is the middle of the chin
HD = rows('''
...........
....bnn....
....knnk...
...bbnnn...
..bnnnnnnn.
.bnnkkkkknn
.nkeeeeeokn
.nkkkekkkon
..oWkekWou.
..eoeoeouu.
..eooooou..
...uuuuu...
''', 5, 11)
HR = rows('''
...........
..bnn......
.bnnnk.....
...kbbnnn..
..bnnnnnkk.
.bnnnnkeeee
.nnnnkekkk.
.nnnuoeWke.
..nnueoeeoe
...nuoeoou.
...uuooooo.
....uuuuu..
''', 5, 11)
HU = rows('''
...........
....bnn....
....knnk...
...bbnnn...
..bnnnnnnn.
.bbnnnnnnnn
.bnnnnnnnnn
.bnnnnnnnnn
.unnnnnnnnu
..nnnknnkn.
...uoooou..
....uuuu...
''', 5, 11)
# the trunk: 0,0 is the middle of the belt
TD = rows('''
..WWkeekyy..
.WWWWkeyyyy.
.WWWWWkyyyb.
.WWWWkyyyyb.
.WWWWWyyybb.
..rrrrrwww..
''', 6, 5)
TU = rows('''
..WWWWyyyy..
.WWWWWyyyyb.
.WWWWWkyyyb.
.WWWWWkyyyb.
.WWWWWyyybb.
..rrrrrwww..
''', 6, 5)
TR = rows('''
..WWWWke...
.WWWWWyke..
.WWWWWyyy..
.WWWWyyyy..
.WWWyyyyb..
..rrrrrww..
''', 5, 5)
SL = rows('''
...WWW
..WWWW
.WWWWy
.WWWWy
WWWWyy
WWWWyy
WWWyyy
WWWyyb
yyybbb
wkkkw.
''', 5, 0)
SR = rows('''
yyy...
yyyy..
yyyyb.
yyyyb.
yyyybb
yyyybb
yyyybb
yyybbb
bbbbbn
.wkkkw
''', 0, 0)
SN = rows('''
.WWWW..
.WWWWW.
.WWWWyy
WWWWWyy
WWWWyyy
WWWWyyy
WWyyyyb
yyyybbb
wkkkkw.
''', 3, 0)
HAK1 = rows('''
..bnnnnknnnn..
..bnnnkknnnn..
.bbnnnknnnnnn.
.bnnnnknnnnnn.
bbnnnkknnnnnnn
bnnnnk.knnnnnn
..www...www...
''', 7, 0)
HAK2 = rows('''
..bnnnnknnnn..
.bbnnnkknnnn..
.bnnnnknnnnnn.
bbnnnnknnnnnn.
bnnnnkknnnnnn.
bnnnk..knnnnn.
.www....knnk..
''', 7, 0)
HAR1 = rows('''
..bbnnnnnk..
..bnnnknnn..
.bbnnnknnnn.
.bnnnkknnnn.
bbnnnknnnnnn
bnnnnkknnnnn
..www..wwww.
''', 6, 0)
HAR2 = rows('''
..bbnnnnnk...
.bbnnnnknnn..
.bnnnnkknnnn.
bbnnnnkknnnnn
bnnnnk..knnnn
nnnnk....knnn
.www.....wwww
''', 6, 0)
WIDE = rows('''
...bbnnnnkkknnnnn...
..bbnnnnkk.kknnnnnn.
.bbnnnnkk...kknnnnnn
bbnnnnk.......knnnnn
bnnnnk.........knnnn
.wwww..........wwww.
''', 9, 0)
def sheath(x0, y0, x1, y1, side=None): return put(bar(x0, y0, x1, y1, 'rw', side))
def hilt(x0, y0, x1, y1, side=None): return put(bar(x0, y0, x1, y1, 'ns', side))
hand = lambda: rows('eeo\neoo\noou', 1, 1)
C = {}
for i, (hd, hr) in enumerate(((HAK1, HAR1), (HAK2, HAR2)), 1):
    b = i - 1
    C[f'walk{i}_d'] = put(at(sheath(4, -7, 13, -2, (0, 1)), 0, 0), at(hd, 0, -7), at(TD, 0, -7 + b * 0), at(SL, -5, -12 + b), at(SR, 4, -12 + b),
                          hilt(2, -8, -3, -10, (0, 1)), at(HD, 0, -12))
    C[f'walk{i}_r'] = put(sheath(-2, -7, -14, -3, (0, 1)), at(hr, 0, -7), at(TR, 0, -7), hilt(4, -8, 8, -10, (0, 1)), at(SN, -1, -12 + b), at(HR, 0, -12))
    C[f'walk{i}_u'] = put(at(flip(hd, -1), 0, -7), at(TU, 0, -7), at(SL, -5, -12 + b), at(SR, 4, -12 + b), sheath(-3, -7, -14, -2, (0, 1)), at(HU, 0, -12))

# before the draw: low, wide, the sheath up behind, the hand across on the hilt
C['wind_d'] = put(sheath(4, -8, 17, -12, (0, 1)), at(WIDE, 0, -5), at(TD, 0, -6), at(SR, 4, -10), tube([(-6, -9), (-6, -5), (0, -4)], [3, 3, 2.4], 'WWy'),
                  hilt(1, -5, -7, -1, (0, 1)), at(hand(), -1, -4), at(HD, 0, -9))
C['wind_r'] = put(sheath(-4, -7, -18, -11, (0, 1)), at(WIDE, 0, -5), at(TR, 0, -6), hilt(5, -6, 11, -4, (0, 1)),
                  tube([(-2, -9), (0, -5), (5, -6)], [3, 3.2, 2.4], 'WWy'), at(hand(), 6, -6), at(HR, 3, -9))
C['wind_u'] = put(hilt(-3, -8, -11, -12, (0, 1)), at(WIDE, 0, -5), at(TU, 0, -6), tube([(6, -10), (8, -6), (4, -4)], [3, 3, 2.4], 'yyb'), at(SL, -5, -10),
                  sheath(-2, -5, 14, -2, (0, 1)), at(HU, 0, -10))
# after it: the whole body behind the blade
C['hit_d'] = put(sheath(4, -8, 14, -14, (0, 1)), at(WIDE, 0, -5), tube([(6, -11), (10, -13), (13, -9)], [3, 3, 3.4], 'yyb'), at(TD, 0, -6),
                 at(HD, 1, -9), tube([(-5, -9), (-9, -6), (-10, -2)], [3, 3.2, 3], 'WWy'), bar(-10, 2, -13, 16, 'Wy'), bar(-11, 1, -8, 2, 'su'), at(hand(), -10, 0))
C['hit_r'] = put(sheath(-5, -7, -16, -2, (0, 1)), at(WIDE, 0, -5), tube([(-3, -9), (-9, -11), (-13, -7)], [3, 3, 3.4], 'yyb'), at(TR, 1, -6),
                 tube([(1, -9), (7, -9), (12, -9)], [3, 3.2, 3], 'WWy'), bar(16, -11, 33, -13, 'Wy'), bar(16, -12, 15, -7, 'su'), at(hand(), 14, -10), at(HR, 3, -9))
C['hit_u'] = put(bar(9, -14, 13, -29, 'Wy'), bar(7, -14, 12, -13, 'su'), at(WIDE, 0, -5), tube([(5, -9), (9, -10), (10, -13)], [3, 3.2, 3], 'yyb'), at(hand(), 10, -14),
                 at(TU, 0, -6), tube([(-5, -9), (-9, -11), (-12, -6)], [3, 3, 3.4], 'WWy'), sheath(-2, -5, 13, -1, (0, 1)), at(HU, 0, -10))
low = lambda n: n[:4] in ('wind', 'hit_')
C = {n: p if low(n) else feet(p, 0) for n, p in C.items()}
# he falls on his face
C['dead'] = at(rot(put(tube([(5, -10), (9, -13), (9, -19)], [3, 3.2, 3.2], 'yyb'), at(hand(), 9, -22), at(HAK2, 0, -5), at(TU, 0, -6),
                       tube([(-5, -9), (-8, -5), (-9, 0)], [3, 3.2, 3], 'WWy'), at(hand(), -9, 3), at(HU, 0, -11))), 10, -5)
def arc(w, thick, h, a=.05, b=.97):
    px = {}
    for x in range(w):
        t = a + (b - a) * x / (w - 1); y = -h * math.sin(math.pi * t); q = max(2, thick * math.sin(math.pi * t ** 1.5))
        for i in range(round(y), max(round(y) + 2, round(y + q))): px[x, i] = 'W' if i < y + q * .55 else 'y'
    return px
C['fx_cut1*'] = ring(arc(48, 6, 10))
C['fx_cut2*'] = ring({p: 'y' for p in arc(48, 2, 10) if 20 < p[0] < 44 and p[0] not in (32, 33, 34)})
write(__file__, C)
