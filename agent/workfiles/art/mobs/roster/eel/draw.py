# eel: writes cells.txt. seen from above in the water: a thick dark ribbon with a wine fin, lamps along its side, a blunt head
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(D, '..', '..', 'ram'))
from kit import *
def eel(spine, back, fin, lamp, head, belly=None, fins=1):
    f = Fig(); q = spline(spine, 10); s = tube(*spine)
    ridge = tube(*[(x, y - r - .9, 1.9) for x, y, r in spine[:-1]], (spine[-1][0] - 5, spine[-1][1] - spine[-1][2] + .5, 1)); f.solid(ridge, *fin, d=1); f.solid(s, *back, d=2, up=1)
    if belly: f.solid({p for p in tube(*[(x, y + r * .35, max(1, r * .6)) for x, y, r in spine]) if p in s}, *belly, d=1, edge=False)
    for i in range(12, len(q) - 12, 7): x, y, r = q[i]; f.mark({(math.floor(x) + a, math.floor(y + r * .1) + b) for a in (0, 1) for b in (0, 1)}, lamp)
    x, y = spine[-1][:2]; rows = head; px = {(math.floor(x) - 7 + i, math.floor(y) - 6 + j): c for j, r in enumerate(rows) for i, c in enumerate(r) if c != '.'}
    for p in near(px):
        if p in f.px and p not in s: f.px[p] = 'k'
    f.px.update(px); return Cell(ink(f.px))
HEAD = ['...nnnnnn......', '.nnbbbbnnnn....', 'nnbbnnnkkknnn..', 'nnnnnnnnsWnnnn.', 'nnnnnnnWnkWnkWk', 'nnnwnnkkrrkkrk.', '.nwwnnnWkkWkWn.', '.nnnnnnnnnnnnn.', '...nnnnnnnn....']
LIT = [r.translate(str.maketrans('nbws', 'WWsk')) for r in HEAD]
LIMP = ['...nnnnnn......', '.nnnnnnnnnn....', 'nnnnnnnnnnnnn..', 'nnnnnnnnkknnnn.', 'nnnsssnWnkWnnWk', 'nsssskkrrrrkk..', '.ssssskrrrrrk..', '.ssssskkrrrkW..', '..ssssssWkkss..', '...sssssssss...']
DARK, FIN = ('n', 'n', 'b'), ('w', 'w', 'u')
W1 = [(-22, -5, 1.4), (-16, -8, 2.6), (-9, -9, 3.4), (-2, -5, 4), (7, -4, 4.4), (15, -6, 4.2)]; W2 = [(-22, -9, 1.4), (-16, -5, 2.6), (-9, -4, 3.4), (-2, -8, 4), (7, -9, 4.4), (15, -6, 4.2)]
f = {'walk1': eel(W1, DARK, FIN, 's', HEAD), 'walk2': eel(W2, DARK, FIN, 's', HEAD),
     'glow': eel([(-13, -18, 1.6), (-17, -13, 2.8), (-14, -7, 3.6), (-6, -5, 4.2), (2, -8, 4.6), (10, -10, 4.6)], ('s', 'W', 'W'), ('u', 's', 's'), 'o', LIT),
     'spent': eel([(-21, -2, 1.4), (-15, -5, 2.6), (-8, -7, 3.4), (-1, -6, 4), (6, -5, 4.4), (12, -6, 4.4)], DARK, FIN, 'u', LIMP, ('u', 's', 's'))}
f['dead'] = eel([(-20, -9, 1.4), (-16, -4, 2.6), (-8, -3, 3.4), (-1, -5, 4), (6, -7, 4.4), (12, -5, 4.4)], ('u', 's', 's'), ('n', 'n', 'n'), 'u', [r.replace('s', 'u').replace('n', 's') for r in LIMP])
def bolt(*lines):                                # a jagged run of light: the stem 2 px, every branch 1, a sand edge below
    px = {}
    for n, pts in enumerate(lines):
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            for i in range(41): x, y = x0 + (x1 - x0) * i / 40, y0 + (y1 - y0) * i / 40; px.update({(math.floor(x) + a, math.floor(y)): 'W' for a in ((0, 1) if n == 0 and x < 34 else (0,))})
    return Cell(ink(px))
Z1 = bolt([(4, 0), (10, -6), (12, -1), (20, -7), (22, 1), (31, -5), (33, 0), (44, -6), (52, -3)], [(22, 1), (27, 7), (30, 4), (37, 12), (45, 11)], [(12, -1), (13, 6), (18, 5), (19, 13), (26, 17)])
Z2 = bolt([(4, 0), (9, 5), (14, -1), (21, 4), (25, -4), (34, 3), (38, -2), (50, 5)], [(25, -4), (24, -10), (33, -9), (35, -16), (43, -17)], [(21, 4), (22, 11), (30, 10), (33, 16)])
write_cells(f'{D}/cells.txt', list(f.items()) + [('fx_bolt1', Z1), ('fx_bolt2', Z2)])
