# saw.py: the shell "Saw Back": a tooth on every plate (placed in 3d, so all four facings show them) and the body from behind
import math, os, re, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D)
import kit, rig, turtle as base, horns
from turtle import SPEC, ROADS, Fig, D8, BEAT, glyph, limb, hand, ell, line, stamp, SK, FAR, mir
from PIL import Image
base.HEAD, base.SIDE = dict(M=''), dict(M='')  # the first rig's face goes
TONES = {1: 'ouw', 2: 'eip', 3: 'Wei'}
SKIN = {1: 'ouw', 2: 'ipn', 3: 'ipn'}
HORN = {1: 'ouw', 2: 'eip', 3: 'Wei'}
# a tooth on the shell's face: every plate bears one, hooked up and back; the outline keeps the picked saw (horns.saw)
TOOTH = {('back', 1): ('T..', 'UU.', '.UV'), ('back', 2): ('TT..', 'TUU.', '.UUV', '..VV'), ('back', 3): ('TT...', 'TTU..', '.TUU.', '.UUVV', '..VVV'),
         ('mid', 1): ('.T.', 'UUV'), ('mid', 2): ('.T..', '.TU.', 'TUUV', 'UVVV'), ('mid', 3): ('..T..', '..TU.', '.TTU.', '.TUUV', 'UUUVV')}
def seat(f, x, y, L, kind, dy, flip=False, low=False):  # x y: where its foot stands on the shell
    r = TOOTH[kind, L]; w = len(r[0]); r = [q[::-1] for q in r] if flip else r; g = {}
    for j, q in enumerate(r):
        for i, c in enumerate(q):
            if c != '.': g[round(x) - w // 2 + i, round(y) - len(r) + 1 + j] = c
    if flip and kind == 'back': g = {q: {'T': 'U', 'U': 'V'}.get(c, c) if c != 'T' or (q[0] + 1, q[1]) in g else 'T' for q, c in g.items()}
    f.put(g, dy=dy, keep=True)
QUIN = [(1.4, -6.4), (-4, -2.8), (1.2, .8), (-4, 4.4), (.8, 8)]   # like the five on a die, from the shell's middle, at level 3's size
def on_side(P):
    cx, cy, rx, ry, _ = P['shell']; return [(cx + x * rx / 9, cy + y * ry / 12.4) for x, y in QUIN]
IN_BACK = [(0, -.5), (0, .02), (0, .5), (-.5, -.22), (.5, -.22), (-.52, .36), (.52, .36)]
BACK_OF_HEAD = {}  # a head from behind, drawn before the shell that covers its neck
def seams_back(f, P, L, dy):  # the plates seen from behind: a row down his spine, one each side, a rim
    cx, cy, rx, ry = P['shell']; p = {q: c for q, c in ell(cx, cy, rx, ry, 'aabbc', bias=.05).items()}; f.put(p, dy=dy); s = {}
    for k in (-.34, .34):
        for a, b in zip((-1, -.5, 0, .45, .9), (-.5, 0, .45, .9)): m = 1 if a in (-1, 0, .9) else .72; n = .72 if m == 1 else 1; s |= line([(cx + k * rx * m, cy + ry * a), (cx + k * rx * n, cy + ry * b)], p)
    for a in (-.5, 0, .45): s |= line([(cx - rx * .3, cy + ry * a), (cx + rx * .3, cy + ry * a)], p)
    for a in (-.28, .2, .66): s |= line([(cx - rx, cy + ry * a + 1), (cx - rx * .3, cy + ry * a), ], p) | line([(cx + rx * .3, cy + ry * a), (cx + rx, cy + ry * a + 1)], p)
    f.put(s, ink=False, dy=dy, keep=True)
    if L == 3: f.put({q: 'L' for a in (0,) for q in line([(cx - rx * .26, cy + ry * a), (cx + rx * .26, cy + ry * a)], p)} | {q: 'L' for q in line([(cx - rx * .9, cy + ry * .2 + 1), (cx - rx * .36, cy + ry * .2)], p)} | {q: 'L' for q in line([(cx + rx * .36, cy + ry * .2), (cx + rx * .9, cy + ry * .2 + 1)], p)}, ink=False, dy=dy, keep=True)
def behind(f, s, L, P, c, h, r, t, last):
    for m in (1, 0):
        g = mir(P['leg']) if m else P['leg']; f.put(limb(g, '11223')); x, y, _ = g[-1]; f.put({(round(x) + d, 46): 'C' if d % 2 == 0 else 'k' for d in range(-2, 3)}, keep=True)
    f.put(limb(P['trunk'], '22233'), dy=c)
    for m in (0, 1):
        g = mir(P['arm']) if m else P['arm']; f.put(limb(g, SK, .06 if not m else -.12), dy=r); x, y, rr = g[-1]; hand(f, x, P['claw'], 3, dy=r)
    BACK_OF_HEAD[s](f, P, L, h)
    base.shellthorns(f, P['shell'], [], c); seams_back(f, P, L, c); cx, cy, rx, ry = P['shell']
    for x, y in sorted(IN_BACK, key=lambda q: q[1]): seat(f, cx + x * rx, cy + y * ry + 1.5, L, 'mid' if abs(x) < .3 else 'back', c, x > 0)
    last(f, c, 99, r); f.put(limb([(31.5, cy + ry + .5, 2.2 + L * .15), (32.4, cy + ry + 3, 1.6 + L * .12), (35, 45, .9)], '01222'), dy=t)
DOME = base.dome_s
