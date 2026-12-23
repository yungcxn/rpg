# draw.py: the bride from the cloth of ../../bride/gown.py -> cells.txt (change poses here); the train is laid once and stays
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.dont_write_bytecode = True; sys.path.insert(0, os.path.join(D, '..', '..', 'bride'))
from gown import *
D = os.path.dirname(os.path.abspath(__file__))
def train(*pts): t = Train(0, 0); t.p = [(float(x), float(y)) for x, y in pts]; return t.cell(0, 0)
def over(*cells): px = {}; [px.update(c.px) for c in cells]; return Cell(px)
TAIL = train((-6, -1), (-11, -1), (-16, 0), (-21, 1), (-25, 1))
GLIDE = pose(chest=(2, -17), head=(3, -18.5), hand=(8, -13), far=(9, -13), veil=(-9, -14))
STAB = pose(hip=(1, -11), chest=(5, -17), head=(7, -18.5), hem=(9, -13), hand=(-2, -31), ang=-48, item='both', far=(9, -11), veil=(-9, -20), face='suck', bend=-1)
def side_(p): return over(TAIL, side(p))
def down(stab=False):
    t = train((2, -4), (8, -3), (14, -3), (19, -2), (23, -2))
    if not stab: return over(t, front())
    px = {}; skirt = poly((-3, -12), (3, -12), (7, -8), (12, -2), (12, 1), (-9, 1), (-9, -3), (-6, -8)); lay(px, skirt, CLOTH, (1, 1), (2, 1))
    for q in (limb(1, (-2, -8), (-5, -1)) | limb(1, (1, -8), (2, -1)) | limb(1, (4, -7), (8, -1))) & skirt: px[q] = 'y'
    for x in range(-14, 15):
        for y in (0, 1):
            if (x, y) in skirt: px[x, y] = 'u' if x % 5 not in (1, 2) else 'y'
    lay(px, poly((-3, -10), (3, -10), (5, -15), (-5, -15)), CLOTH)
    lay(px, poly((-5, -22), (-3, -15), (-6, -11), (-13, -12), (-8, -18)), CLOTH); lay(px, poly((6, -22), (3, -15), (7, -10), (14, -13), (8, -18)), 'yyb')
    lay(px, limb(2.8, (5, -14), (9, -11), (8, -7)), CLOTH); bouquet(px, 9, -6, 1, 1)
    knife(px, -12, -25, -72); lay(px, limb(3, (-5, -13), (-12, -15), (-12, -23)), CLOTH); lay(px, set(Fig().blob('k', -12, -24, 1.6).px), SKIN)
    h = M['down']; mask = {(x, y - 14): c for (x, y), c in h.px.items() if c != 'k' or (x, y) in FACE['down'][1]}
    mask = {(x, y): 'k' if c == 'n' and (y + 14 in (-3, -2, -1)) and abs(x) in (2, 3, 4) else c for (x, y), c in mask.items()}      # the breath in: two holes
    for x, y in mask:
        for q in ((x, y + 1), (x + 1, y), (x - 1, y)):
            if q in px and q not in mask: px[q] = 'k'
    px.update(mask); return over(t, Cell(ink(px)))
def up(stab=False):
    px = {}; s = 2 if stab else 0; skirt = poly((-3, -12), (3, -12), (6, -8), (9 + s, -3), (10 + s, 0), (-10, 0), (-9, -3), (-6, -8)); lay(px, skirt, CLOTH, (1, 1), (2, 1))
    for x in range(-14, 15):
        for y in (0, 1):
            if (x, y) in skirt: px[x, y] = 'u' if x % 5 not in (1, 2) else 'y'
    for q in (limb(1, (-3, -9), (-7, -2)) | limb(1, (4, -8), (7, -2))) & skirt: px[q] = 'y'
    if stab: knife(px, 11, -29, -76); lay(px, limb(3, (4, -17), (11, -20), (11, -27)), 'WWy'); lay(px, set(Fig().blob('k', 11, -28, 1.6).px), SKIN); lay(px, limb(2.8, (-4, -16), (-9, -13), (-10, -9)), CLOTH); bouquet(px, -10, -8, -1)
    else: lay(px, limb(2.8, (-4, -16), (-8, -13), (-4, -10)), CLOTH); lay(px, limb(2.8, (4, -16), (8, -13), (4, -10)), 'yyb')
    k = 2 if stab else 0; veil = poly((-6, -21 - k), (-4, -25 - k), (0, -26 - k), (4, -25 - k), (6, -21 - k), (7, -15), (10 + k, -9), (5, -7), (0, -8), (-5, -7), (-10 - k, -9), (-7, -15)); lay(px, veil, CLOTH, (1, 1), (2, 2))
    for q in (limb(1, (-3, -18 - k), (-6, -10)) | limb(1, (0, -16), (0, -10)) | limb(1, (3, -18 - k), (6, -10))) & veil: px[q] = 'y'
    for q in poly((-3, -22 - k), (0, -23.4 - k), (3, -22 - k), (4, -17), (2, -13), (0, -12), (-2, -13), (-4, -17)): px[q] = 'n' if q[0] in (-2, 1) and q[1] < -13 else 'b' if q[0] > -3 else 'y'   # her hair through the cloth
    long = poly((-3, -9), (3, -9), (6, -3), (10, 2), (14, 6), (11, 8), (8, 7), (5, 9), (2, 8), (-1, 9), (-4, 8), (-7, 9), (-10, 7), (-13, 7), (-10, 2), (-6, -3)); lay(px, long, CLOTH, (1, 1), (2, 1))   # the train, wide on the ground behind her
    for q in (limb(1, (-2, -6), (-6, 5)) | limb(1, (0, -5), (0, 6)) | limb(1, (3, -5), (7, 5))) & long: px[q] = 'y'
    for q in poly((-9, 3), (-7, 2), (-4, 5), (-7, 7)) & long: px[q] = 'u'
    return Cell(ink(px))
def fallen():                # laid out on her back, the veil fallen off the face to the ground
    px = {}; skirt = poly((-3, -7), (3, -6), (3, -1), (-3, 1), (-14, 5), (-24, 6), (-29, 2), (-27, -6), (-15, -9)); lay(px, skirt, CLOTH, (1, 1), (2, 1))
    for q in (limb(1, (-3, -4), (-25, -2)) | limb(1, (-3, -2), (-23, 3)) | limb(1, (-5, -6), (-20, -6))) & skirt: px[q] = 'y'
    for x, y in ((-27, -4), (-27, -3), (-28, -1), (-28, 0), (-27, 2), (-27, 3)): px[x, y] = 'u'
    lay(px, poly((8, -9), (17, -10), (24, -4), (22, 2), (9, 2)), CLOTH, (1, 1), (2, 2)); lay(px, poly((2, -6), (9, -7), (10, 0), (2, -1)), CLOTH)
    h = {(-y + 9, -x - 3): c for (x, y), c in M['right'].px.items() if c != 'k' or (x, y) in FACE['right'][1]}; px.update({(x + a, y + b): 'k' for x, y in h for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + a, y + b) in px}); px.update(h)
    lay(px, limb(2.8, (4, -2), (1, 2), (6, 5)), CLOTH); lay(px, set(Fig().blob('k', 7, 5, 1.5).px), SKIN); knife(px, 13, 6, 8); bouquet(px, -4, 4, 1)
    return Cell(ink(px))
F = dict(walk1_d=down(), hit_d=down(True), walk1_r=side_(GLIDE), hit_r=side_(STAB), walk1_u=up(), hit_u=up(True), dead=fallen())
with open(f'{D}/cells.txt', 'w') as f:
    f.write('# made by draw.py: change the poses there\n')
    for n, c in F.items():
        x0, x1 = min(x for x, _ in c.px), max(x for x, _ in c.px); y0, y1 = min(y for _, y in c.px), max(y for _, y in c.px)
        f.write(f'cell {n} at {-x0} {-y0} noink\n' + '\n'.join(''.join(c.px.get((x, y), '.') for x in range(x0, x1 + 1)) for y in range(y0, y1 + 1)) + '\n')
