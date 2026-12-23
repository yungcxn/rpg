from base import *
from open2 import SKULL, BONE
DARK = ('k', 'n', 'b')
def beak(p, rows, x, y): return p.art(rows, x, y)
def vul_a():                                    # stands like a mourner: the wings a floor long coat, a raw neck hung forward
    p = P(); p.bone((1, -5), (2, -1), 'uu'); p.bone((-3, -5), (-2, -1), 'uu'); p.art('u.u.u', 1, 0, edge=False); p.art('u.u.u', -4, 0, edge=False)
    p.shape(DARK, (2, -29), (-5, -29), (-11, -22), (-12, -10), (-15, -1), (-10, -4), (-8, 0), (-5, -5), (-1, -1), (2, -6), (6, -4), (7, -16), d=2)
    for a, b in (((-6, -22), (-9, -8)), ((-2, -20), (-4, -7)), ((3, -18), (2, -8))): p.mark(tube((*a, .6), (*b, .8)), 'k')
    p.limb(('w', 'r', 'i'), (2, -27, 2), (8, -31, 1.8), (13, -27, 1.8)); p.shape(('s', 'W', 'W'), (-4, -31), (2, -32), (6, -27), (4, -22), (1, -25), (-1, -21), (-4, -25), (-7, -23)); p.art('''
..rrii...
.rrrrriw.
rrkkrrrss
rrkskrssss
.wrrrsssss
..wwwuuuss
.......kss
........u.''', 11, -31); return p
def vul_b():                                    # dead long ago: a skull, bare wing bones with a few black quills
    p = P(); p.bone((2, -7), (4, -1)); p.bone((-3, -7), (-3, -1)); p.art('s.s.s', 3, 0, edge=False); p.art('s.s.s', -5, 0, edge=False)
    for x, y, u, v in ((-9, -30, -13, -17), (-13, -32, -19, -18), (-17, -33, -25, -20), (-20, -32, -30, -24)): p.shape(DARK, (0, -1.5), (15, -2), (17, 0), (14, 2), (0, 1.5), at=(x, y), turn=math.degrees(math.atan2(v - y, u - x)))
    p.bone((-3, -19), (-9, -27)); p.bone((-9, -27), (-21, -34)); p.limb(('k', 'k', 'w'), (-5, -9, 3), (0, -14, 4), (3, -18, 3))
    for r in range(4): p.dots('W', *[(-3 + r + i, -17 + r * 2) for i in range(5)]); p.dots('s', (2 + r, -16 + r * 2))
    p.shape(DARK, (-6, -9), (-3, -7), (-9, -1), (-14, 0), (-13, -4))
    for x, y in ((3, -20), (6, -22), (9, -23), (12, -22)): p.art('Ws\nsu', x, y)
    return p.art('''
..WWWs....
.WWWWWss..
WWkkkWsss.
WskokWsssss
sskkksskuuss
.usssskkkkuu
...uuukk..ku''', 12, -27)
def vul_c():                                    # huge and bald, fat with the dead, a sack of a crop, walks on its wrists
    p = P(); p.limb(('w', 'u', 's'), (-3, -6, 2), (-4, -1, 1.4)); p.art('s.s.s', -6, 0, edge=False); p.shape(DARK, (7, -19), (15, -23), (18, -12), (16, 0), (13, -4), (11, 0), (9, -8), d=2)
    p.limb(DARK, (-19, -4, 2.4), (-12, -9, 5), (-3, -14, 7.4), (5, -17, 6.4), d=3); p.shape(('i', 'e', 'W'), (3, -22), (10, -20), (10, -12), (5, -9), (1, -13), d=1); p.mark(tube((5, -19, .5), (5, -12, .5)), 'r'); p.mark(tube((8, -18, .5), (8, -13, .5)), 'r')
    p.shape(DARK, (-1, -24), (-9, -24), (-14, -14), (-13, 0), (-10, -4), (-8, 0), (-5, -5), (-2, -1), (1, -8), (3, -17), d=2); p.mark(tube((-7, -18, .6), (-9, -6, .7)), 'k'); p.mark(tube((-3, -17, .6), (-4, -7, .7)), 'k')
    p.solid(ell(2, -24, 6, 3.4), 's', 'W', 'W'); p.limb(('r', 'i', 'e'), (4, -25, 2.4), (9, -28, 2.4)); return p.art('''
..iiee....
.iiiiiei..
iikkiiisss
iiksriissss
.iiiisssssss
..rrkkkkuuss
...rrrsskkss
......uss.u.''', 8, -34)
def shadow(kind, up):                           # on the turf: navy, seen from above, two wing beats
    p = P(); s = 1 if up else .8
    if kind == 'a':                             # true soaring outline: broad wings, five open fingers each, short fan tail
        for g in (-1, 1):
            p.part(poly((0, -5), (g * 9 * s, -8), (g * 17 * s, -7), (g * 18 * s, -1), (g * 8 * s, 2), (0, 3)), 'n', False)
            for u, v in ((27, -9), (28, -6), (28, -3), (26, 0), (23, 2)): p.part(tube((g * 15 * s, -4 + v * .2, 1.2), (g * u * s, v, .7)), 'n', False)
        p.part(poly((-2, 2), (2, 2), (4, 8), (0, 9), (-4, 8)), 'n', False); return p.part(ell(0, -7, 1.6, 3), 'n', False)
    if kind == 'b':                             # bones: the light falls through between the ribs of the wings
        for g in (-1, 1):
            p.part(tube((0, -2, 1.3), (g * 10 * s, -7, 1.1), (g * 25 * s, -6, .7), smooth=False), 'n', False)
            for a, b, c in ((8, 6, 5), (13, 12, 6), (18, 18, 5), (22, 24, 3), (25, 29, 0)): p.part(tube((g * a * s, -6, .8), (g * b * s, c, .7)), 'n', False)
        for y in (-3, 0, 3): p.part({(x, y) for x in range(-3, 4)}, 'n', False)
        p.part({(0, y) for y in range(-5, 9)} | {(1, y) for y in range(-5, 9)}, 'n', False); return p.part(ell(0, -8, 2.4, 2.6) | poly((-1, -10), (1, -10), (0, -14)), 'n', False)
    for dx, dy, k in ((-13, 4, .62), (12, 5, .62), (0, -7, .8)):   # three that wheel as one ragged ring, closing over you
        for g in (-1, 1): p.part(poly((dx, dy - 3 * k), (dx + g * 9 * k, dy - 7 * k * s), (dx + g * 20 * k, dy - 2 * k), (dx + g * 14 * k, dy - 1 * k), (dx + g * 12 * k, dy + 3 * k), (dx + g * 8 * k, dy), (dx + g * 5 * k, dy + 4 * k), (dx, dy + 3 * k)), 'n', False)
        p.part(poly((dx - 2, dy), (dx + 2, dy), (dx + 3, dy + 8 * k), (dx, dy + 6 * k), (dx - 3, dy + 8 * k)), 'n', False); p.part(ell(dx, dy - 5 * k, 1.5, 2.2), 'n', False)
    return p
SUIT, SHIRT = ('k', 'n', 'b'), ('y', 'W', 'W')
def case(p, x, y, open_=False):
    p.shape(('w', 'u', 'o'), (-6, -4), (6, -4), (6, 4), (-6, 4), at=(x, y)); p.art('kkk\nk.k', x - 1, y - 6); p.dots('s', (x - 3, y - 1), (x + 2, y - 1)); p.mark({(i, y) for i in range(x - 6, x + 6)}, 'w')
    return p.art('.pi.\nippi\n.ip.', x - 5, y + 3) if open_ else p
def trousers(p, a=0):
    p.limb(SUIT, (2, -11, 2.4), (5, -6, 2), (5, -2, 1.8)); p.limb(SUIT, (-2, -11, 2.8), (-4, -6, 2.2), (-5, -2, 1.9)); p.art('kkkk\nuwwwk', 4, -1); return p.art('kkkk\nuwwwk', -7, -1)
def jacket(p, w=0):
    p.shape(SUIT, (-5, -26), (4, -26), (7 + w, -20), (6 + w, -12), (4, -9), (-5, -8), (-10, -6), (-8, -14), (-8, -21), d=2)
    for x in (-5, -2): p.mark({(x, y) for y in range(-22, -9)}, 'b')
    p.shape(SHIRT, (1, -26), (5, -26), (6 + w, -21), (4, -15), d=1); return p.art('rr\nrr\n.r\n.rr\n.rr\n..r', 3, -25)
def suit_a():                                   # a marabou: thin red legs, pinstripe tails, a bald head and a long straight bill
    p = P(); p.bone((1, -13), (4, -7), 'uo'); p.bone((4, -7), (3, -1), 'uo'); p.bone((-3, -13), (-2, -7), 'uo'); p.bone((-2, -7), (-5, -1), 'uo'); p.art('uuuuu', 2, 0); p.art('uuuuu', -6, 0)
    p.shape(SUIT, (-4, -29), (4, -29), (8, -22), (6, -14), (2, -11), (-4, -11), (-9, -3), (-14, -5), (-9, -16), (-8, -25), d=2)
    for a, b in (((-5, -26), (-6, -13)), ((-2, -26), (-2, -12))): p.mark(tube((*a, .5), (*b, .5)), 'b')
    p.shape(SHIRT, (1, -29), (5, -29), (7, -23), (4, -17)); p.art('rr\nrr\n.r\n.rr\n.rr\n..r', 3, -28); p.limb(('w', 'i', 'e'), (1, -30, 2), (0, -35, 1.8), (4, -39, 2)); p.solid(ell(1, -30, 4, 2), 'y', 'W', 'W')
    p.art('''
..eeii........
.eeeiiiss.....
eeikkiisssss..
eiikorissssssss
.iiiiiuuuussssss
..wwii..kkuuuuu.''', 1, -43); p.limb(SUIT, (-3, -26, 2.8), (-5, -19, 2.4), (3, -15, 2)); p.art('ei\nii', 4, -16); return case(p, 5, -9)
def suit_b():                                   # a machine: an exhaust stack for a head, dials in the shirt, smoke for a face
    p = trousers(P()); jacket(p, 1); p.shape(('n', 'b', 'y'), (-4, -28), (5, -28), (4, -31), (-3, -31)); p.shape(('w', 'u', 's'), (-4, -31), (5, -31), (4, -42), (6, -45), (-5, -45), (-3, -42), d=2)
    p.mark({(x, -34) for x in range(-4, 6)} | {(x, -39) for x in range(-4, 6)}, 'w'); p.art('ooo\nsWs\nooo', 0, -38); p.part(ell(.5, -45, 5, 1.4), 'k')
    for x, y, r in ((-1, -49, 3), (3, -52, 2.2), (-5, -53, 3), (-15, -56, 2.6), (-12, -54, 2), (-24, -58, 1.6)): p.solid(ell(x, y, r * 1.5, r), 'n', 'p', 'i', d=1, edge=False)
    p.limb(SUIT, (-4, -23, 3), (-7, -16, 2.4), (-1, -12, 2)); p.art('yb\nbb', 0, -13); return case(p, 1, -6)
def suit_c():                                   # a fly, swollen in a tight suit, wings through the back, two spare arms in the pockets
    p = P(); trousers(p); p.shape(('b', 'y', 'W'), (-4, -25), (-15, -30), (-24, -25), (-22, -19), (-12, -18), (-5, -19), d=1)
    for a, b in (((-6, -23), (-21, -26)), ((-6, -21), (-19, -20))): p.mark(tube((*a, .5), (*b, .5)), 'n')
    jacket(p, 3); p.limb(SUIT, (3, -17, 1.8), (10, -15, 1.4), (14, -18, 1)); p.art('.u\nu.', 14, -20); p.art('''
...nnnnn...
.nnbbbnrrr.
nnbbnnrriirr
nbbnnnrirrrr
nbnnnkrrrrrw
nnnnkkrrrrrw
.nnnkkwrrww.
..nkkkkwwk..
....kkuuk...
......uus...
.......us...
.......uss..''', -3, -38); p.dots('k', (4, -39), (5, -40), (6, -41), (7, -41), (8, -38), (9, -39), (10, -40)); p.limb(SUIT, (-4, -23, 3), (-7, -16, 2.4), (-1, -12, 2)); p.art('.u\nuu', 0, -13); return case(p, 1, -6)
if __name__ == '__main__':
    sh = lambda k, u: Cell(shadow(k, u).px)
    contact([('a', vul_a()), ('b', vul_b()), ('c', vul_c())] + [(k, sh(k, u)) for k in 'abc' for u in (1, 0)] + [('a', suit_a()), ('b', suit_b()), ('c', suit_c())], '/home/can/Documents/rpg/agent/scratch/mobs/picked/open3.png', 5, 250)
