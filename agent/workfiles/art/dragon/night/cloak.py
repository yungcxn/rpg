"""cloak: number 12, black. his wings hang round him as the cloak hangs on the man: a red roll at the neck, two wing claws hooked into a clasp, a red worn hem; thrown open they are all red, and he breathes blue once: ahead from the side, onto the grass before his paws from the front. a crest of the man's hair from brow to nape: mane()
a wing is a row of fingers with skin between, front one first: FINGER[level][view]: (shut root, middle, tip), (open root, middle, tip); a panel turns from hide to lining as its finger swings out: skin()
eyes: W s o, ! the slit. the lining is r and w in every coat, as the man's cloak; the hair u and w. his head is his own: flat, heavy brow, square snout; raven.py lends shapes only"""
from night import *
from kit import rad, G, mass, blade, tip, dim, edge, ring, face, candle, soften, seen, PAW, PAWF
COAT = 'black'
TONES = dict(white=dict(C='y'), pink=dict(C='e'))
# a head is its skull and one of two jaws: flat on top, a heavy ridge over the eye that breaks off to a square snout
SKULL = {1: '''
...kkkkkk.....
..kAAAAAAkkk..
.kABBBBBBBAAk.
kABBBBBBBBBBAk
kBBCCCCCCBBBBk
kBkkkkkkCBBBAk
kBkWss!kkCBBBk
kBCkss!skCBkBk
kCBCkoskCBBBBk
kCBBCkkCBBBBBk''', 2: '''
....kkkkkk......
..kkAAAAAAkk....
.kABBBBBBBAAkkk.
kABBBBBBBBBBAAAk
kBBCCCCCCCCBBBAk
kBBCkkkkkkkCBBBk
kBCCkWso!kkCBkBk
kBBCCkoskkCBBBBk
kCABCCkkkCBBBBBk''', 3: '''
....kkkkkkk.......
..kkAAAAAAAkk.....
.kABBBBBBBBAAkkkk.
kABBBBBBBBBBBAAAAk
kBBBCCCCCCCCBBBBAk
kBBCkkkkkkkkCBBBBk
kBCCkWsso!kkCBBkBk
kBBCCkosskkCBBBBBk
kBABCCkkkkCBBBBBBk
kBBABCCCCCCBBBBBBk'''}
SHUT = {1: '''
.kCBACkkkkkkk.
..kCBCkABBBBk.
..kkCBBBBBCk..
....kkkkkkk...''', 2: '''
kCBABkkkkkkkkkk.
.kCBBCkABBBBBk..
.kkCBBBBBBBCk...
...kkkkkkkkk....''', 3: '''
kCBBABkkkkkkkkkkk.
.kCBBBCkABBBBBBk..
.kkCCBBBBBBBBCk...
...kkCCCCCCCkk....
.....kkkkkkk......'''}
GAPE = {1: '''
.kCBACkkkkkkkk
..kCBCkHGGHkk.
..kkCBCkHGHkk.
....kCBCkkkBk.
.....kkCBBBk..
.......kkkk...''', 2: '''
kCBABkkkkkkkkkkk
.kCBBCkHHGkkWkk.
.kCBBBkHGFGHkWk.
..kCBBCkkkkkkBk.
..kkCCBBBBBBCk..
....kkkkkkkkk...''', 3: '''
kCBBABkkkkkkkkkkkk
.kCBBCkHHGkkWkkWk.
.kCBBBkHGFFGHkk...
..kCBBCkHGGGGHkWk.
..kkCBBCkkkkkkkBk.
....kCCBBBBBBBCk..
.....kkkkkkkkkk...'''}
MASK = {1: '''
.....kkkkk
..kkkAAAAA
.kAABBBBBB
kABBBBBBBB
kkkCCBBBBB
kkkkkkCBBB
kWss!kk4BB
kkss!sk4BB
.kkosskk4B
..kkkk44BA''', 2: '''
......kkkkk
..kkkkAAAAA
kkAAABBBBBB
kABBBBBBBBB
kkkCCBBBBBB
kkkkkkCBBBB
kWso!kk4BBB
.kss!skk4BB
.kkoskk44BB
..kkkk44BBA''', 3: '''
.......kkkkkk
...kkkkAAAAAA
.kkAAABBBBBBB
kAABBBBBBBBBB
kABBBBBBBBBBB
kkkCCBBBBBBBB
kkkkkkCBBBBBB
kWssokk4BBBBB
.kss!sskk4BBB
.kkosskk44BBB
..kkkkk44BBBA'''}
LIPS = {1: '''
.kABC4BAAA
..kBC4BBBB
..kkC4kBBB
...k44BBBB
...kk444kk
.....kkk4B
.......kkk''', 2: '''
.kABC4BAAAA
..kBC4BBBBB
..kkC4kBBBB
...k44BBBBB
...kk444BBB
....kkk4kkk
......kk44B
........kkk''', 3: '''
.kABCC4BBAAAA
..kBC4BBBBBBB
..kkC4BkBBBBB
...k44BBBBBBB
...kk444BBBBB
....kkk44kkkk
......kk444BB
........kkkkk'''}
CRY = {1: '''
.kABC4BAAA
..kBC4BBBB
..kkC4kBBB
...k44BBBB
...k4kkkkk
...k4kkHGG
....k4kHGF
....kk4kkk
......kkkk''', 2: '''
.kABC4BAAAA
..kBC4BBBBB
..kkC4kBBBB
...k44BBBBB
...k4kkBBBB
...k4kWkkkk
...k4kkHHGG
....k4kHGFF
....kk4kkkk
......kk44B
........kkk''', 3: '''
.kABCC4BBAAAA
..kBC4BBBBBBB
..kkC4BkBBBBB
...k44BBBBBBB
...k4kkkBBBBB
...k4kWkkkkkk
...k4kkkHHHGG
...k44kHHGGFF
....k44kHGGFF
.....k44kkkkk
......kk444BB
........kkkkk'''}
HEAD, MAW, FACE, YAWN = ({n: a[n] + b[n] for n in a} for a, b in ((SKULL, SHUT), (SKULL, GAPE), (MASK, LIPS), (MASK, CRY)))
HAIR = {1: '''
...u.u..
.u.uuu..
..uwuu..
...uw...
...w....''', 2: '''
...u..u.
.u.uu.u.
.uuuwuu.
..uwuu..
...uuw..
...wu...
....w...''', 3: '''
...u..u.
.u.uu.u.
.uuuwuu.
.wuwuuw.
..uuuw..
...uwu..
...wu...
....w...'''}
# from the brow back: x y from the head's corner, angle, length
MANE = {1: [(8, 2, 124, 4), (5, 2, 136, 5), (2, 3, 150, 5), (0, 6, 166, 5)], 2: [(8, 2, 124, 5), (5, 2, 132, 6), (2, 3, 144, 6), (1, 6, 158, 6)], 3: [(10, 2, 124, 5), (7, 2, 130, 6), (4, 2, 138, 7), (1, 4, 148, 7), (0, 7, 160, 7), (1, 9, 172, 6)]}
# 1 a heap that trails far behind him, 2 a cape to the hip, 3 the great one, to the ground
FINGER = {
 1: {True: [[(10, -10), (10, -6), (8, -1)], [(6, -12), (5, -6), (2, -1)], [(3, -13), (-1, -6), (-5, -1)], [(1, -13), (-5, -7), (-13, -1)], [(0, -12), (-8, -5), (-20, -1)], [(0, -12), (-8, -5), (-20, -1)]],
     False: [[(3, -10), (5, -6), (6, -1)], [(5, -11), (8, -6), (9, -1)], [(7, -11), (11, -7), (13, -1)], [(8, -11), (12, -7), (17, -1)], [(8, -11), (12, -7), (17, -1)], [(8, -11), (12, -7), (17, -1)]]},
 2: {True: [[(10, -20), (10, -15), (9, -11)], [(7, -23), (5, -16), (2, -10)], [(5, -24), (0, -17), (-5, -10)], [(3, -25), (-4, -19), (-12, -12)], [(2, -25), (-7, -21), (-17, -16)], [(2, -25), (-7, -21), (-17, -16)]],
     False: [[(3, -19), (5, -15), (6, -11)], [(5, -21), (8, -16), (10, -10)], [(7, -21), (11, -16), (14, -11)], [(8, -21), (12, -17), (18, -14)], [(8, -21), (12, -17), (18, -14)], [(8, -21), (12, -17), (18, -14)]]},
 3: {True: [[(12, -16), (10, -10), (7, -3)], [(9, -19), (5, -11), (1, -1)], [(5, -20), (-1, -12), (-7, -2)], [(1, -20), (-7, -14), (-14, -2)], [(-2, -19), (-10, -14), (-21, -1)], [(-2, -19), (-10, -14), (-21, -1)]],
     False: [[(3, -14), (7, -10), (9, -1)], [(6, -17), (10, -12), (13, -1)], [(9, -19), (13, -13), (17, -1)], [(10, -18), (15, -12), (21, -1)], [(10, -18), (15, -12), (21, -1)], [(10, -18), (15, -12), (21, -1)]]}}
OPEN = {
 1: {True: [[(-5, -22), (-5, -28), (-3, -34)], [(-5, -22), (-12, -28), (-17, -32)], [(-5, -22), (-14, -21), (-23, -22)], [(-5, -22), (-12, -16), (-21, -12)], [(-5, -14), (-10, -10), (-15, -6)], [(-2, -11), (-5, -8), (-8, -5)]],
     'far': [[(0, -24), (3, -30), (5, -36)], [(0, -24), (0, -31), (-1, -38)], [(0, -24), (-3, -28), (-6, -34)], [(0, -24), (-4, -25), (-8, -28)], [(0, -17), (-3, -19), (-6, -20)], [(1, -12), (0, -11), (-2, -10)]],
     False: [[(14, -20), (14, -26), (16, -32)], [(14, -20), (20, -24), (25, -29)], [(14, -20), (22, -20), (30, -19)], [(14, -20), (22, -15), (29, -7)], [(9, -15), (14, -9), (19, -2)], [(5, -12), (6, -8), (8, -3)]]},
 2: {True: [[(-9, -41), (-8, -49), (-5, -57)], [(-9, -41), (-17, -48), (-23, -54)], [(-9, -41), (-21, -40), (-32, -42)], [(-9, -41), (-19, -32), (-31, -27)], [(-12, -28), (-20, -22), (-26, -15)], [(-2, -21), (-7, -17), (-12, -13)]],
     'far': [[(9, -43), (15, -50), (19, -58)], [(9, -43), (11, -52), (10, -61)], [(9, -43), (5, -50), (1, -57)], [(9, -43), (2, -44), (-3, -48)], [(4, -31), (0, -34), (-4, -37)], [(4, -22), (2, -22), (0, -24)]],
     False: [[(20, -36), (23, -44), (25, -52)], [(20, -36), (28, -41), (35, -45)], [(20, -36), (30, -34), (39, -31)], [(20, -36), (28, -28), (34, -19)], [(12, -28), (18, -20), (23, -13)], [(5, -21), (7, -17), (9, -12)]]},
 3: {True: [[(-9, -42), (-8, -52), (-4, -61)], [(-9, -42), (-18, -51), (-25, -58)], [(-9, -42), (-23, -42), (-36, -46)], [(-9, -42), (-23, -32), (-37, -28)], [(-14, -28), (-24, -21), (-31, -13)], [(-2, -19), (-8, -14), (-14, -8)]],
     'far': [[(10, -43), (16, -51), (21, -60)], [(10, -43), (13, -53), (13, -63)], [(10, -43), (6, -52), (2, -61)], [(10, -43), (2, -44), (-5, -50)], [(4, -31), (-1, -35), (-6, -38)], [(4, -20), (2, -21), (-1, -24)]],
     False: [[(26, -38), (31, -49), (33, -59)], [(26, -38), (36, -43), (42, -48)], [(26, -38), (37, -34), (43, -29)], [(26, -38), (35, -26), (41, -14)], [(15, -30), (22, -18), (27, -7)], [(7, -21), (9, -14), (11, -5)]]}}
# the wing's own arm, shoulder elbow wrist: shut it lies under the roll and its claw holds the clasp
ARM = {
 1: {True: ([(3, -11), (7, -8), (10, -8)], [(-2, -12), (-8, -17), (-5, -22)]), 'far': ([(6, -12), (9, -9), (11, -8)], [(2, -13), (-2, -18), (0, -24)]), False: ([(9, -10), (6, -8), (2, -7)], [(5, -12), (9, -16), (14, -20)])},
 2: {True: ([(2, -23), (7, -18), (11, -18)], [(-3, -20), (-14, -28), (-9, -41)]), 'far': ([(6, -22), (10, -19), (12, -18)], [(2, -21), (1, -32), (9, -43)]), False: ([(9, -19), (6, -17), (2, -16)], [(5, -21), (12, -29), (20, -36)])},
 3: {True: ([(2, -18), (8, -13), (13, -14)], [(-3, -17), (-15, -26), (-9, -42)]), 'far': ([(8, -17), (12, -14), (14, -13)], [(4, -18), (2, -30), (10, -43)]), False: ([(11, -17), (7, -13), (2, -12)], [(7, -18), (15, -30), (26, -38)])}}
def bez(a, b, c, v): return tuple(p * (1 - v) ** 2 + 2 * m * v * (1 - v) + r * v * v for p, m, r in zip(a, b, c))
def torn(i, s, lv, bow=1.6):
    """how far the hem is worn up between two fingers, in px: a bow (deep on the open wing), and a few old tears"""
    return bow * math.sin(math.pi * s) + sum(d * max(0, 1 - abs(s - at) / wide) for j, at, wide, d in ((0, .55, .16, 4), (1, .3, .12, 6), (2, .62, .2, 8), (3, .35, .14, 6), (3, .8, .1, 4), (4, .5, .2, 7)) if i == j) * (0, .2, .22, 1)[lv]
def skin(shut, wide, k, lv, flip=False, stir=0., far=False, hem=3.):
    """the skin between the fingers: k 0 shut to 1 open; flip: seen in a mirror, only the light changes"""
    out = {}; n = len(shut); F = []
    for i in range(n):
        g = clamp(k * 1.5 - .5 * (n - 1 - i) / n) if k < 1 else k; F.append((g, [mix(a, b, g) for a, b in zip(shut[i], wide[i])]))
    for i in range(n - 2, -1, -1):
        (g, A), (h, B) = F[i], F[i + 1]; red = (g + h) / 2 > .3; ln = math.dist(A[0], A[2]) + math.dist(B[0], B[2]); steps = int(ln * .9) + 4; w = max(math.dist(A[2], B[2]), math.dist(A[1], B[1])); across = int(w * 1.8) + 2
        if w < .5: continue
        for a in range(across + 1):
            s = a / across; end = 1 - torn(i, s, lv, mix(1.6 * (lv > 1), (0, 3, 4, 5)[lv], clamp((g + h) / 2)) * (w > 6)) * 2 / ln
            for b in range(steps + 1):
                v = b / steps
                if v > end: break
                p, r = bez(*A, v), bez(*B, v); gap = math.dist(p, r); x, y = (mix(p[0], r[0], s), mix(p[1], r[1], s)); y += stir * v * v * math.sin(i * 1.3 + s * 2) * (1 - g); from_hem = (end - v) * ln / 2; t = 1 - s if flip else s
                if red: c = 'w' if s * w < 1.1 or t > .72 or from_hem < 1 else 'r'
                elif i == 0 and s * w < 2.6: c = 'w' if s * w > 1.8 else 'r'
                elif from_hem < 1.1 or (1 - v) * ln / 2 < hem + 1.5 * math.sin(math.pi * s): c = 'w' if t > .8 else 'r'
                else: c = 'A' if t * gap < .55 and gap > 3 and v > .2 else 'B' if t < .36 else 'C'
                if far: c = {'r': 'w', 'A': 'B', 'B': 'C'}.get(c, c)
                out[round(x), round(y)] = c
    for x, y in list(out):                          # px the net of samples missed
        for p in ((x + 1, y), (x, y + 1)):
            if p not in out and sum(e in out for e in ((p[0] + 1, p[1]), (p[0] - 1, p[1]), (p[0], p[1] + 1), (p[0], p[1] - 1))) > 2: out[p] = out[x, y]
    return out, F

CLASP = """
.kkkk.kk
kssssksk
.kkkskok
...kook.
....kk.."""
SIDE = {
 1: dict(head=(2, -24), trunk=[(-6, -6, 4), (0, -8, 4.4)], neck=[(3, -11, 4), (7, -14, 4)], thigh=[(-6, -5, 3.4)], shank=[(-6, -4, 2.4), (-6, -2, 2)], hpaw=-9, fore=[(3, -7, 3), (4, -2, 2)], fpaw=2, hind2=[(-2, -5, 3), (-2, -2, 1.8)], hpaw2=-4, fore2=[(8, -7, 2.6), (9, -2, 1.8)], fpaw2=7,
          tail=[(-9, -5, 2.2), (-13, -3, 1.4)], fin=((-13, -3), (160, 4), (195, 4)), roll=[(12, -9, 2.6), (6, -10, 3.3), (0, -14, 2.8)], ease=[(4, -11, 2), (2, -12, 2.2), (0, -13, 1.8)], clasp=(8, -10), breast=(0, 0), ears2=((150, 7, 6, 2, 3.4),), ears=((186, 9, 3, 5, 4.8),)),
 2: dict(head=(6, -34), trunk=[(-8, -16, 3.2), (-2, -17, 3.3), (5, -18, 4)], neck=[(6, -20, 3.4), (8, -24, 2.9), (10, -28, 2.8)], thigh=[(-9, -14, 3.6), (-6, -10, 2.5)], shank=[(-6, -10, 2.1), (-10, -6, 1.6), (-9, -2, 1.5)], hpaw=-11, fore=[(6, -16, 3), (7, -9, 1.9), (6, -2, 1.6)], fpaw=4, hind2=[(-5, -14, 3), (-2, -9, 1.9), (-5, -6, 1.4), (-4, -2, 1.4)], hpaw2=-6, fore2=[(8, -15, 2.4), (12, -8, 1.7), (12, -2, 1.5)], fpaw2=10,
          tail=[(-10, -15, 2.4), (-14, -9, 1.7), (-19, -7, 1.1)], fin=((-17, -8), (138, 9), (182, 8)), roll=[(12, -19, 2), (7, -21, 2.6), (3, -25, 2.3)], ease=[(6, -21, 1.8), (5, -22, 2), (4, -24, 1.8)], clasp=(7, -20), breast=(-25, -14), ears2=((158, 10, 5, 2, 3.6),), ears=((192, 7, 2, 7, 4), (174, 11, 3, 4, 4.8))),
 3: dict(head=(9, -31), trunk=[(-10, -12, 4.6), (-3, -13, 4.4), (5, -13, 5.4)], neck=[(6, -14, 4.8), (11, -18, 4.2), (15, -21, 3.8)], thigh=[(-9, -10, 4.8), (-6, -6, 3.2)], shank=[(-7, -6, 2.8), (-11, -4, 2), (-10, -2, 1.9)], hpaw=-12, fore=[(6, -12, 4), (5, -6, 2.6), (6, -2, 2)], fpaw=4, hind2=[(-4, -11, 3.4), (-2, -6, 2.1), (-3, -2, 1.7)], hpaw2=-4, fore2=[(9, -11, 3), (14, -6, 2.1), (13, -2, 1.8)], fpaw2=11,
          tail=[(-12, -10, 3.2), (-16, -5, 2.4), (-20, -3, 1.6), (-22, -5, 1.1)], fin=((-19, -4), (112, 10), (150, 7)), roll=[(13, -13, 2.4), (8, -15, 3), (1, -20, 2.7)], ease=[(6, -17, 2), (3, -18, 2.4), (0, -19, 2)], clasp=(9, -15), breast=(-16, -5), ears2=((160, 8, 6, 2, 4.4),), ears=((194, 7, 2, 8, 4.4), (178, 11, 4, 5, 5.4)))}
FRONT = {
 1: dict(head=-25, chest=[(-.5, -8, 5.6)], haunch=(6, -4, 3), hpaw=4, fore=(3, 2.1, -6), fpaw=0, tail=[(8, -4, 2), (13, -4, 1.3)], fin=((13, -4), (60, 4), (10, 4)), under=[(10, -10, 2.8), (6, -8, 3), (1, -7, 2.6)], over=[(-11, -10, 2.8), (-5, -8, 3), (3, -6, 2.6)], ease=[(7, -12, 1.8), (8, -12, 1.8), (9, -11, 1.4)], clasp=(3, -6), breast=(0, 0), ears=((-52, 7, 7, 9, 4), (-10, 7, 7, 6, 4.6))),
 2: dict(head=-34, chest=[(-.5, -19, 4.8), (-.5, -14, 4)], haunch=(6, -9, 3), hpaw=5, fore=(3.5, 1.7, -15), fpaw=1, tail=[(5, -12, 2), (12, -9, 1.6), (17, -11, 1.1)], fin=((15, -10), (62, 9), (16, 9)), under=[(9, -20, 2.2), (6, -17, 2.4), (1, -15, 2)], over=[(-9, -20, 2.3), (-4, -17, 2.6), (3, -14, 2.2)], ease=[(6, -21, 1.8), (7, -21, 1.8), (8, -20, 1.4)], clasp=(3, -14), breast=(-18, -12), ears=((-46, 9, 8, 10, 4.4), (-10, 9, 8, 6, 5))),
 3: dict(head=-30, chest=[(-.5, -13, 7), (-.5, -8, 6.6)], haunch=(9, -5, 4.2), hpaw=9, fore=(4.5, 2.6, -12), fpaw=2, tail=[(8, -4, 2.6), (16, -3, 2), (22, -6, 1.3)], fin=((20, -5), (66, 9), (22, 9)), under=[(12, -16, 2.6), (7, -13, 2.8), (1, -10, 2.4)], over=[(-12, -16, 2.7), (-5, -13, 3), (4, -10, 2.6)], ease=[(9, -18, 2), (10, -17, 2.2), (11, -16, 1.6)], clasp=(4, -10), breast=(-13, -8), ears=((-62, 8, 9, 12, 4.4), (-36, 11, 9, 10, 5), (-8, 9, 10, 6, 5)))}
def stage(q):
    u = q.open; past = .11 * math.sin(math.pi * clamp((q.t - 40) / 7)) - .04 * math.sin(math.pi * clamp((q.t - 47) / 7)); return ease(u, 0, .7) + past * .5, u + past * u + .012 * math.sin(q.t * .5) * u
def wing(px, q, side, m=1, far=False):
    """one wing whole: skin, the bones over it, the claw at the wrist; m -1: the left one from the front"""
    key = 'far' if far else side; arm, k = stage(q); b = q.b; place = lambda p: (m * p[0] - (m < 0), p[1] - b * (1 - k) * (p[1] < -8)); shut = FINGER[q.lv][side]
    if far: shut = [[(x + 4, y + (1 if y < -8 else 0)) for x, y in f] for f in shut]
    A, W = [[tuple(place(p)) for p in f] for f in shut], [[tuple(place(p)) for p in f] for f in OPEN[q.lv][key]]
    out, F = skin(A, W, k, q.lv, m < 0, 1.3 * wave(q.t, 2), far); lay(px, out)
    for i, (g, (r, c, t)) in enumerate(F[:-1]):
        if g > .3:
            bone = tube([(*bez(r, c, t, v / 6), 1.5 - 1.1 * v / 6) for v in range(7)], 'BC', .2); px.update(bone if not far else dim(bone))
        if g > .3 or i in (1, 2, 3) and q.lv == 3: x, y = round(t[0]), round(t[1]); px[x, y] = 'A' if g > .3 else 'B'
    if not far or arm > .12:
        S, E, K = [place(mix(p, r, arm)) for p, r in zip(*ARM[q.lv][key])]; w = (0, .6, .8, 1)[q.lv] * mix(.62, 1, arm); limb = mass([(*S, 3 * w), (*E, 2.5 * w), (*K, 1.7 * w)]); ring(px, dim(limb) if far else limb)
        if arm > .12: x, y = round(K[0]), round(K[1]); lay(px, {(x + m, y - 2): 's', (x, y - 1): 'o'})
def scute(q, i, j):
    """a plate of the breast, i px off its middle, j its row: dark at rest, the fire stands behind it"""
    if j % 3 == 0: return 'D'
    g = heat(q) * 1.25 - (-5 - j) * .02 + .1 * math.sin(q.t * .9 + j); return 'X' if g < .32 else 'H' if g < .55 or i > 1 else 'G'
def lapel(roll, loose, u, m=1): k = ease(u, .05, .5); return mass([tuple(mix(a, b, k)) for a, b in zip(roll, [(m * x - (m < 0), y, r) for x, y, r in loose])], (-.35, 0), 'rrw')
def mane(px, q, X, Y):
    """the man's hair, grown in: tufts laid back from the brow to the nape, one mass"""
    o = {}; s = 5 * wave(q.t, 1, .1)
    for i, (x, y, d, l) in enumerate(MANE[q.lv][::-1]): o.update(blade((X + x, Y + y), d + s - 16 * q.open, l + q.open, 3, .5, 'uuw', blunt=.2))
    ring(px, o)
def heat(q): return .15 + .85 * bump(q.t, 38, 50, 68, 84)
def breath(px, q, x, y, deg, ln):
    """his one breath: it leaves the mouth with a gap, widens and tears"""
    k = bump(q.t, 46, 52, 62, 69)
    if k < .1 or q.lv == 1: return
    at = lambda d, n: (x + math.cos(rad(d)) * n, y - math.sin(rad(d)) * n)
    for up, r, c in ((1, 2.4, 'H'), (.8, 1.6, 'G'), (.52, .9, 'F')):
        for i in range(5):
            d = deg + (i - 2) * 11 + 5 * math.sin(q.t * .6 + i * 1.9); n = ln * k * up * (.72 + .28 * math.sin(q.t * 1.05 + i * 2.4)) * (1 - .06 * abs(i - 2)); px.update({p: c for p in tube([(*at(deg, 1.5), r * .4), (*at(d, n * .5), r * k), (*at(d + 4 * math.sin(q.t * .9 + i), n), .3)], 'HH')})
    for i in range(3):
        a = (q.t * 1.4 + i * 9) % 26 / 26; d = deg + (i - 1) * 24
        if k > .5: f = at(d, ln * (.75 + .5 * a)); px.update({p: 'H' if a > .5 else 'G' for p in tube([(*f, 1.3 * (1 - a) + .4), (*at(d, ln * (.75 + .5 * a) + 2.5), .3)], 'HH')})
def side(px, q):
    v = types.SimpleNamespace(**SIDE[q.lv]); b, h, u = q.b, q.h, q.open; s = wave(q.t, 1); X, Y = v.head[0], v.head[1] - h; up = lambda P: [(x, y - b * (y < -10), r) for x, y, r in P]; tw = 14 * bump(q.t, 8, 10, 12, 18)
    wing(px, q, True, far=True); [ring(px, dim(blade((X + x + 2, Y + y - 1), d - u * 18, l, w, 1, 'ABC'))) for d, l, x, y, w in v.ears2]
    for d, l in v.fin[1:]: ring(px, blade(v.fin[0], d + 6 * s, l, 3.8, .6, 'ABC', blunt=.3))
    ring(px, mass(v.tail)); v.hind2 and ring(px, dim(mass(v.hind2)), dim(G(PAW, v.hpaw2, -3))); ring(px, dim(mass(v.fore2)), dim(G(PAW, v.fpaw2, -3)))
    N = mass(up(v.neck)); T = mass(up(v.trunk)); ring(px, T); ring(px, N); body = {**T, **N}
    for y in range(v.breast[0], v.breast[1]):
        row = [x for x, yy in body if yy == y]
        for i in range(4):
            if row: px[max(row) - i, y] = scute(q, abs(i - 1), y)
    ring(px, mass(v.thigh), mass(v.shank), G(PAW, v.hpaw, -3)); ring(px, mass(up(v.fore[:1]) + v.fore[1:]), G(PAW, v.fpaw, -3))
    wing(px, q, True); u < .45 and lay(px, lapel(up(v.roll), v.ease, u))
    if u < .05: lay(px, G(CLASP, v.clasp[0], v.clasp[1] - b), ink=None)
    mane(px, q, X, Y); ring(px, soften(G(seen(HEAD, q, MAW, 'Wso!'), X, Y)))
    for d, l, x, y, w in v.ears: ring(px, blade((X + x, Y + y), d - u * 30 - tw * (d < 180), l, w, 1, 'ABC', blunt=.7))

def front(px, q):
    v = types.SimpleNamespace(**FRONT[q.lv]); b, h, u = q.b, q.h, q.open; s = wave(q.t, 1); Y = v.head - h; up = lambda P: [(x, y - b * (y < -10), r) for x, y, r in P]; tw = 14 * bump(q.t, 8, 10, 12, 18); X = lambda m, x: m * x - (m < 0)
    for d, l in v.fin[1:]: ring(px, blade(v.fin[0], d + 6 * s, l, 3.8, .6, 'ABC', blunt=.3))
    ring(px, mass(v.tail))
    if u > .3: wing(px, q, False, -1); wing(px, q, False)
    x, y, r = v.haunch; [ring(px, mass([(X(m, x), y, r)]), G(PAWF, v.hpaw if m > 0 else -v.hpaw - 6, -3)) for m in (-1, 1)]
    ring(px, mass(up(v.chest), (.15, 0)))
    for y in range(v.breast[0], v.breast[1]):
        for x in range(-3, 3): px[x, y - b] = scute(q, abs(x + .5) - .5, y)
    x, r, top = v.fore; [ring(px, mass([(X(m, x), top - b, r * 1.4), (X(m, x + .5), top / 2, r * 1.1), (X(m, x), -2, r)]), G(PAWF, v.fpaw if m > 0 else -v.fpaw - 6, -3)) for m in (-1, 1)]
    if u <= .3: wing(px, q, False); wing(px, q, False, -1)
    u < .45 and (lay(px, lapel(up(v.under), v.ease, u)), lay(px, lapel(up(v.over), v.ease, u, -1)))
    if u < .05: lay(px, G(CLASP, v.clasp[0] - 3, v.clasp[1] - 3 - b), ink=None)
    for m in (-1, 1):
        for d, l, ex, ey, w in v.ears: d = d + 42 * u + (tw if m > 0 else 0); ring(px, blade((m * ex - .5, Y + ey), d if m > 0 else 180 - d, l + 2 * u, w, 1, 'ABC', blunt=.45))
    ring(px, soften(face(seen(FACE, q, YAWN, 'Wso!'), 0, Y))); lay(px, G(HAIR[q.lv], -4, Y - 2))
def body(px, q):
    (side if q.side else front)(px, q); edge(px)
    if q.side: (X, Y), o = SIDE[q.lv]['head'], {}; breath(o, q, X + (0, 14, 14, 17)[q.lv], Y - q.h + 12, -8, (0, 0, 15, 24)[q.lv]); px.update({p: c for p, c in o.items() if p[1] < -6})
def over(put, q):
    """1 hiccups: a puff of blue out of his mouth, up and gone. from the front the breath of 2 3 comes at us: the fire stands on the grass before his paws"""
    a = q.t - 50; o = {}; t = q.t
    if q.lv == 1 and 0 <= a < 14: candle(o, 0, 0, 7 * (1 - a / 16), t, 1); put(o, (17 if q.side else 5) + a * .5, 3, (10 if q.side else 7) + a * .5)
    k = bump(t, 49, 55, 63, 72)
    if q.lv == 1 or q.side or not 46 < t < 72: return
    T = ((-13, 7), (-8, 11), (-3, 5), (3, 4), (8, 10), (13, 8)) if q.lv == 3 else ((-9, 6), (-5, 9), (0, 4), (5, 8), (9, 5))
    for up, r, c in ((1, 2.6, 'H'), (.68, 1.7, 'G'), (.38, .9, 'F')):
        for i, (x, n) in enumerate(T):
            n *= 1.35 * k * up * (.8 + .25 * math.sin(t * .95 + i * 2.2)); x *= .4 + .6 * k; lean = 1.8 * math.sin(t * .5 + i * 1.6)
            if k > .1: o.update({p: c for p in tube([(x, -.6, r * k), (x + lean * .3, -n * .45, r * .85 * k), (x + lean, -n, .3)], 'HH') if p[1] < 1})
    if o: put(o, 0, 5)
