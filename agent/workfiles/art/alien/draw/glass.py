import re
from plate import *
D = '/home/can/Documents/rpg/agent/workfiles/art/alien/parts'
BEATS = '''beat breath 0,0 0,0 0,0 0,0 0,1 0,1 0,1 0,1
beat lag 0,1 0,0 0,0 0,0 0,-1 0,0 0,0 0,0
beat off 0,0 0,0 -1,0 -1,0 -1,0 0,0 0,0 0,0
light 5 rrrrrrrk
light 6 rrrkrrrr
light 7 kkrrrrrk'''
NIGHT = {1: 'sooiiiippppn', 2: 'ooiiipppnnnn', 3: 'soiippnnnnnn'}      # the dusk in the plate, its last light behind, night over his face; a level more, more night; 3: in it other eyes are awake
def eyes(px, *E):
    """small slanted eyes of unequal size, sunk in the plate: (x, y, rows)"""
    for x0, y0, r in E:
        Q = {(x0 + x, y0 + y): c for y, l in enumerate(r.split('/')) for x, c in enumerate(l) if c != '.'}
        for x, y in Q: [px.__setitem__(q, 'k') for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if q in px and q not in Q]
        px.update(Q)
used['r', 9] = '5'
def hand(name, at, tail, text): return f'part {name} at {at} {tail}\n' + text.strip('\n')
LEGFAR = hand('legfar', '31 36', 'move still z 0', '''
kk......
.kkk....
...kk...
...kkk..
....kk..
...kk...
...kk...
...kkk..
....kpp.
.....ppp''')
LEGS = hand('legs', '24 35', 'move still z 1', '''
..wwkk...
.wwwkkk..
.wwwkkkk.
.wwkkk...
.wwkk....
..wwk....
..wwk....
...wwk...
...wwk...
...wkkk..
...Wopp..''')
BODY = hand('body', '25 28', 'move breath z 2 cover 1', '''
...wwk...
.wwwwkkk.
wwwwkkWok
wwwkkkooi
wwwwkkoik
.wwwkkip.
..wwkkp..
..wwkkk..''')
FAR = hand('armfar', '33 30', 'on body move still z 1', '''
kk......
.kkk....
...kkk..
....kkk.
.....Wip
.....i.p
.....p..''')
ARM = '''
..kkk.........
.kwwkk........
.kwwkk........
kwwkk.........
kwwkk.........
kwwwkkkkkk....
.kwwwwwwkkkk..
..kkkwwwkWoipk
.....kkkkkkpk.
.....kWooipkk.
......kkkkWoip
..........kkk.'''
FACE = '''
.wwkkkkkkk.
.wwkWkkkkkk
.wwkWWWkkkk
.wwkkkWWWkk
.wwwkkkkkkk
..wwwwkkkk.
...wwwkkk..
....wwk....'''
def head_r(l):
    a = plate([(11 - l, 12 - l), (25, 12.4 - .7 * l), (34, 14.6), (40.6, 20.6), (33, 21), (27, 21.6), (18, 17.6 - .5 * l)], (11 - l, 12 - l), (41, 22), [(19, 12 - l, 22, 22)] + ([(30, 12, 28, 26)] if l > 1 else []) + ([(30, 17, 40, 17.6)] if l > 2 else []), NIGHT[l])
    if l == 3: eyes(a, (22, 13, '55.../5s55./..555'), (32, 17, '66./.66'), (15, 11, '77'))
    return part('head', a, 'move breath z 5') + '\n' + hand('face', '28 21', 'move breath z 6', FACE)
def right(l):
    P = [LEGFAR, LEGS, BODY, FAR, hand('arm', '24 30', 'on body move still z 8', ARM), head_r(l)]
    if l > 1: P.append(part('forearm', plate([(18, 28), (22, 30), (33, 36), (34, 38.4), (30, 38), (21, 34)], (18, 28), (35, 38), [(25, 28, 24, 38)], off=9, thin=1.5), 'on body move still z 9'))
    B = {2: [([(9, 25), (12, 25), (24, 29), (28, 33), (22, 34), (14, 30)], (9, 25), (29, 33), [(17, 24, 16, 34)])],
         3: [([(5, 20), (9, 20), (22, 25.6), (28, 31), (21, 30), (11, 25.4)], (5, 20), (29, 31), [(14, 18, 13, 29)]), ([(1, 29.6), (13, 27), (26, 31), (26, 34), (12, 33)], (1, 30), (28, 32), [(11, 25, 13, 35)]), ([(6, 41), (15, 34), (25, 32), (26, 35.6), (16, 39)], (6, 41), (28, 33), [(15, 32, 17, 41)])]}.get(l, [])
    P += [part(f'back{j}', plate(*b, off=5 * j + 3), f'move {("lag", "breath", "off")[j]} z 1') for j, b in enumerate(B)]
    return P
LEGS_D = hand('legs', '23 36', 'move still z 1', '''
....wwwkkkk....
...wwwkkkkkk...
..wwwk..kkkk...
..wwk.....kkk..
.wwk......kkk..
.wwk.......kk..
..wwk.....kkk..
..wwk.....kk...
...wk.....kk...
..Woi.....oip..''')
BODY_D = hand('body', '26 28', 'move breath z 2 cover 1', '''
...wwkkk....
.wwwwkkkkk..
wwwwkWokkkkk
.wwwkooikkk.
..wwkooikk..
..wwwkoikk..
...wwkikk...
...wwkkkk...''')
ARML = '''
.....kkk
....kwwk
...kwwkk
...kwwk.
..kwwk..
..kwwk..
.kwwk...
.kwwk...
.kWoik..
kWkokik.
kokokipk
.k.k.kpk
......k.'''
ARMR = '''
kkk.....
kwkkk...
.kwkkk..
..kwkk..
...kwkk.
...kwkk.
....kkkk
....kwkk
...kWoik
..kokikk
..kokipk
..k.kpkk
.....k..'''
FACE_D = '''
.wwk.....kk.
wwkWkkkkkWkk
wwkWWkkkWWkk
wwkkWWkWWkkk
wwwkkkkkkkkk
.wwwwkkkkkk.
..wwwwkkkk..
...wwwkkk...
....wwkk....'''
def down(l):
    h = plate([(22, 10 - l), (24.6, 12 - l), (29, 11.6), (33, 16), (38.4, 21.4), (36, 24), (31.6, 26.4), (26, 24), (22.4, 23), (20.6, 17)], (22, 9 - l), (36, 26), [(19, 17, 34, 14.6 - .5 * l)] + ([(31, 13, 28, 27)] if l > 1 else []) + ([] if l > 2 else []), NIGHT[l])
    if l == 3: eyes(h, (23, 16, '55../.5s5/..55'), (32, 18, '.66/66.'), (25, 11, '7./.7'))
    P = [LEGS_D, BODY_D, hand('armL', '20 30', 'on body move still z 5', ARML), hand('armR', '37 30', 'on body move still z 5', ARMR), part('head', h, 'move breath z 4'), hand('face', '26 23', 'move breath z 5', FACE_D)]
    if l > 1: P += [part('forearm', plate([(16.4, 29), (19, 30), (25, 38), (24, 40.4), (20, 38)], (16, 29), (25, 41), [(17, 35, 24, 34)], off=8, thin=1.5), 'on body move still z 6'), part('forearmr', plate([(47, 28.4), (47.4, 31), (43, 40), (40.4, 40), (42, 35)], (47, 28), (41, 41), [(40, 35, 48, 36)], off=2, thin=1.5), 'on body move still z 6')]
    B = {2: [([(11, 21), (14, 21.4), (24, 28), (28, 33), (23, 32), (15, 27)], (11, 21), (29, 33), [(18, 20, 17, 33)])],
         3: [([(8, 16), (11.6, 16.4), (23, 25), (28, 31), (21, 29), (12, 23)], (8, 16), (29, 31), [(16, 14, 15, 28)]), ([(5, 28), (15, 27.4), (26, 31), (26, 34), (13, 32.6)], (5, 28), (28, 33), [(14, 25, 15, 35)]), ([(53, 17), (55, 19.6), (45, 27.4), (36, 31), (39, 26), (46, 20)], (55, 17), (35, 31), [(46, 16, 48, 29)]), ([(58, 32), (47, 33.6), (37, 32), (37, 29), (48, 29)], (58, 32), (35, 30), [(48, 27, 46, 35)])]}.get(l, [])
    P += [part(f'back{j}', plate(*b, off=5 * j + 3), f'move {("lag", "breath", "breath", "lag")[j]} z 1') for j, b in enumerate(B)]
    return P
for l in (1, 2, 3):
    for f, fn in (('right', right), ('down', down)):
        used.clear(); P = fn(l); open(f'{D}/glass{l}_{f}.txt', 'w').write(BEATS + '\n' + '\n'.join(lights()) + '\n' + '\n'.join(P) + '\n')
