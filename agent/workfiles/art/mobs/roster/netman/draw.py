import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'samurai'))
from parts import *
# the head: 0,0 is the middle of the chin
HD = rows('''
...wkwwkw..
..wwwkwwww.
.wwkwwwwkww
.wrrrrrrrww
.eeeeeeeeou
.ekkkeekkou
.eoWkekWoou
..eeeoeoou.
..eooooouu.
...wuuuuw..
....uuuu...
''', 5, 10)
HR = rows('''
...wwkww...
..wwwwkwww.
.wwkwwwwwww
.wwwrrrrrrr
.wrreeeeee.
.wrwoeekkk.
..wuoeeWke.
..uueoeeeoe
...uooeooo.
...uuuuuuw.
....uuuuu..
''', 5, 10)
HU = rows('''
...wkwwkw..
..wwwwwkww.
.wwkwwwwkww
.wrrrrrrrww
.wwwwwwkwww
.wkwwkwwkww
.uwwwkwwwwu
..wwwwkwww.
...wuuuuw..
...uuuuuu..
....uuuu...
''', 5, 10)
# the trunk: 0,0 is the middle of the belt
TD = rows('''
..eeeoeeww..
.eeeeowwoou.
.eeeewwoouu.
.eowwukoouu.
..weeokoou..
..eeooouuu..
.sssssuuuuw.
''', 5, 6)
TU = rows('''
..wweeoooo..
.eewwooooou.
.eeeewwouuu.
.eeeouwwouu.
..eeoukwww..
..eeooouuu..
.sssssuuuuw.
''', 5, 6)
TR = rows('''
..eeeeoww..
.eeeeowwo..
.eeeewwoou.
.eoowwkoou.
..wwoouuu..
..eeoouuu..
.sssssuuuw.
''', 4, 6)
def legs(a, b):
    leg = lambda up, t: rows('.eeo.\n' * (2 - up) + '.Wyy.\n.yyb.\n.wwww', 2, 5 - up - 1)
    return put(at(leg(a, 0), -3, -1 - a), at(leg(b, 1), 3, -1 - b), at(rows('''
.bbnkbbnn.
.bbnkbnnn.
bbnnkbnnnn
''', 5, 0), 0, -6))
STEP = put(tube([(-2, -5), (-5, -2)], 1.7, 'eou'), tube([(2, -5), (4, -2)], 1.7, 'eou'), at(rows('.Wyy.\n.yyb.\nwwww.', 2, 2), -6, -1), at(rows('.Wyy.\n.yyb.\n.wwww', 2, 2), 5, -1),
           at(rows('.bbnbbnn.\nbbnnbbnnn\nbbnn.bnnn', 4, 0), 0, -6))
WIDE = put(tube([(-3, -5), (-7, -2)], 1.9, 'eou'), tube([(3, -5), (7, -2)], 1.9, 'eou'), at(rows('.Wyy.\n.yyb.\nwwww.', 2, 2), -8, -1), at(rows('.Wyy.\n.yyb.\n.wwww', 2, 2), 8, -1),
           at(rows('..bbnkbbnn..\n.bbnnkbbnnn.\nbbnn.kk.bnnn', 6, 0), 0, -6))
PLATE = rows('''
...sss..
..ssssu.
.ssssuuu
.ssuusuu
sssuusuu
.sssuuuw
..suuww.
''', 4, 4)
hand = lambda: rows('eeo\neoo\noou', 1, 1)
skin = lambda *p: tube(p, 2.1, 'eou')
wrap = lambda *p: tube(p, 2.3, 'Wyb')
def trident(x, y, dx, dy, n=24, back=14):                 # x y the hand
    s = (0, 1) if dx else (1, 0); a = (x - dx * back, y - dy * back); b = (x + dx * n, y + dy * n)
    px = bar(*a, *b, 'ow'); f = {}
    for i in range(-5, 7):
        for k in range(1, 3): f[b[0] + dx * k + s[0] * i, b[1] + dy * k + s[1] * i] = 'y' if i < 3 else 'b'
    for i in (-5, 0, 5):
        for k in range(3, 10 if i == 0 else 8):
            for j in (0, 1): f[b[0] + dx * k + s[0] * (i + j), b[1] + dy * k + s[1] * (i + j)] = 'W' if j == 0 else 'y'
    return put(px, ring(f))
C = {}
for i in (1, 2):
    b = i - 1
    C[f'walk{i}_d'] = put(legs(0, 0) if i == 1 else legs(2, 0), at(TD, 0, -7), trident(8, -6 + b, 0, -1, 14, 5), wrap((6, -11 + b), (8, -7 + b)), at(hand(), 8, -5 + b),
                          skin((-5, -11 + b), (-8, -8 + b), (-8, -6 + b)), at(hand(), -8, -4 + b), at(HD, 0, -12), at(PLATE, 7, -12 + b))
    C[f'walk{i}_r'] = put(skin((-2, -10), (-6, -7 + b)), at(hand(), -8, -6 + b), at(legs(0, 0), 0, 0) if i == 1 else STEP, at(TR, 0, -7), at(HR, 0, -12), trident(8, -7 + b, 0, -1, 14, 6),
                          skin((1, -8 + b), (4, -6 + b), (7, -7 + b)), at(hand(), 8, -7 + b), at(PLATE, -2, -11 + b))
    C[f'walk{i}_u'] = put(trident(-8, -6 + b, 0, -1, 14, 5), legs(0, 0) if i == 1 else legs(0, 2), at(TU, 0, -7), wrap((-6, -11 + b), (-8, -7 + b)), at(hand(), -8, -5 + b),
                          skin((5, -11 + b), (8, -8 + b), (8, -6 + b)), at(hand(), 8, -4 + b), at(HU, 0, -12), at(PLATE, -6, -12 + b))
LUNGE = put(tube([(-3, -5), (-9, -2)], [2.6, 1.8], 'eou'), tube([(3, -5), (8, -3)], [2.6, 1.8], 'eou'), at(rows('.Wyy.\n.yyb.\nwwww.', 2, 2), -11, -1), at(rows('.Wyy.\n.yyb.\n.wwww', 2, 2), 9, -1),
            at(rows('..bbnkbbnn..\n.bbnnkbbnnn.\nbbnn.kk.bnnn', 6, 0), 0, -6))
C['wind_d'] = put(skin((-5, -9), (-10, -9), (-12, -5)), at(hand(), -12, -4), WIDE, at(TD, 0, -6), trident(9, -10, 0, 1, 10, 9), skin((6, -9), (9, -11)), at(hand(), 9, -10), at(HD, -1, -10), at(PLATE, 7, -11))
C['wind_r'] = put(skin((-5, -9), (-10, -6)), at(hand(), -12, -5), WIDE, at(TR, -1, -6), trident(-5, -9, 1, 0, 15, 13), at(HR, -2, -11), at(hand(), -6, -8), at(PLATE, -4, -10))
C['wind_u'] = put(trident(-9, -10, 0, -1, 10, 9), WIDE, at(TU, 0, -6), skin((-6, -9), (-9, -10)), at(hand(), -9, -9), skin((5, -9), (10, -9), (12, -5)), at(hand(), 12, -4), at(HU, 1, -10), at(PLATE, -6, -11))
C['hit_d'] = put(LUNGE, skin((-5, -9), (-10, -11)), at(hand(), -12, -12), at(TD, 0, -6), at(HD, 0, -9), trident(5, -1, 0, 1, 17, 8), skin((6, -8), (6, -3)), at(hand(), 5, -1), at(PLATE, 6, -9))
C['hit_r'] = put(LUNGE, skin((-3, -9), (-9, -11)), at(hand(), -11, -11), at(TR, 1, -6), at(HR, 4, -10), trident(13, -7, 1, 0, 19, 18), skin((3, -8), (9, -5), (12, -7)), at(hand(), 13, -6), at(PLATE, 1, -9))
C['hit_u'] = put(trident(-5, -14, 0, -1, 14, 6), skin((-6, -10), (-6, -13)), at(hand(), -5, -14), LUNGE, at(TU, 0, -6), skin((5, -9), (10, -10)), at(hand(), 12, -9), at(HU, 1, -11), at(PLATE, -6, -10))
C['dead'] = at(rot(put(tube([(-3, -3), (-5, 2)], 1.9, 'eou'), tube([(3, -3), (4, 2)], 1.9, 'eou'), at(rows('.Wyy.\n.yyb.\n.wwww', 2, 0), -5, 3), at(rows('.Wyy.\n.yyb.\n.wwww', 2, 0), 5, 3), at(rows('.bbnkbbnn.\n.bbnkbnnn.\nbbnnkbnnnn', 5, 0), 0, -6),
                       at(TU, 0, -7), skin((5, -11), (9, -14), (9, -19)), at(hand(), 9, -21), skin((-6, -10), (-8, -5), (-8, -2)), at(hand(), -8, 0), at(HU, 0, -12), at(PLATE, -6, -12))), 10, -5)
C['dead'] = put(at(trident(0, 0, 1, 0, 16, 18), 2, 8), C['dead'])
# the net, laid on his free hand by the game; open in the air; lying
C['fx_bundle'] = rows('''
....yWyy....
...WWkWyy...
..yWkWkWyy..
..WkWWWkWy..
.WWWkWkWWyy.
.WkWWkWWkWb.
WWWkWWkWWkyb
yWkWWkWWkyyb
.ykyykyykyb.
.bbkybkybkb.
nn.bb.bbk.nn
nn...nn...nn
.....nn.....
''', 6, 1)
def net(a, b, tall, tones):
    px = {}
    for y in range(-b, b + 1):
        for x in range(-a, a + 1):
            r = (x / a) ** 2 + (y / b) ** 2
            if r > 1: continue
            edge = any(((x + i) / a) ** 2 + ((y + j) / b) ** 2 > 1 for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            u, v = x + round(y * tall), x - round(y * tall)
            if edge or u % 8 == 0 or v % 8 == 0: px[x, y] = tones[0] if x + y * 2 < 0 or edge and y < 0 else tones[1]
    rim = {p for p in px if (p[0] / a) ** 2 + (p[1] / b) ** 2 > .8}; out = dict(px)
    for x, y in rim:
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if (q[0] / a) ** 2 + (q[1] / b) ** 2 > 1: out.setdefault(q, 'k')
    for t in range(0, 360, 45):
        x, y = round(math.cos(math.radians(t)) * a), round(math.sin(math.radians(t)) * b)
        out.update(ring({(x + i, y + j): 'n' for i in (0, 1) for j in (0, 1)}))
    return out
C['fx_net'] = at(net(13, 9, 1, 'Wy'), 0, 0)
C['fx_netlie'] = net(18, 8, 1, 'Wy')
write(__file__, C)
