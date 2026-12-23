# body.py: the headless body as jointed parts, three tones a part, light from the upper left in every facing
import math
from shape import Fig
from stage import *
M = cells(__file__)
COLLAR, LEATHER, SLEEVE, BOOT, HAND = 'uww', 'ouw', 'ouw', 'bnk', 'Wee'   # light, middle, shade
def mix(a, b, t):
    if isinstance(a, dict): return {k: mix(a[k], b.get(k, a[k]), t) for k in a}
    if isinstance(a, tuple): return tuple(mix(p, q, t) for p, q in zip(a, b))
    return a + (b - a) * t if isinstance(a, (int, float)) and not isinstance(a, bool) else (b if t >= 1 else a)
def lay(px, mask, tones, lit=(1, 1), dark=(2, 1), line='k'):
    ring = {(x + i, y + j) for x, y in mask for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))} - mask
    for p in ring:
        if p in px: px[p] = line
    for x, y in mask:
        shade = (x + dark[0], y) not in mask or (x, y + dark[1]) not in mask
        light = (x - lit[0], y) not in mask and (x, y - 1) in mask or (x, y - lit[1]) not in mask
        px[x, y] = tones[0] if light and not (x + 1, y) not in mask else tones[2] if shade else tones[1]
def limb(w, *pts): return set(Fig().limb('k', w, *pts).px)
def poly(*pts): return set(Fig().poly('k', *pts).px)
def fisted(x, y): return {(round(x) + i, round(y) + j) for i in range(-2, 2) for j in range(-2, 2) if (i, j) not in ((-2, -2), (1, -2), (1, 1))}
def joint(a, b, l0, l1, bend):          # the elbow or knee between two ends, bend 1 or -1
    d = max(0.1, min(math.hypot(b[0] - a[0], b[1] - a[1]), l0 + l1 - 0.1)); k = (l0 * l0 - l1 * l1 + d * d) / (2 * d)
    h = math.sqrt(max(0, l0 * l0 - k * k)) * bend; ux, uy = (b[0] - a[0]) / d, (b[1] - a[1]) / d
    return a[0] + ux * k - uy * h, a[1] + uy * k + ux * h
def axe(px, hand, ang, back, out, side):  # the shaft runs through the hand; ang in degrees, 0 to the right, 90 down
    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang)); n = (-s * side, c * side)
    q = lambda a, b=0: (hand[0] + c * a + n[0] * b, hand[1] + s * a + n[1] * b)
    lay(px, limb(1.7, q(-back), q(out + 3)), 'uuu')
    blade = poly(q(out - 2, 0), q(out - 3, 4), q(out - 7, 8), q(out - 5, 10), q(out, 11), q(out + 5, 10), q(out + 6, 8), q(out + 2, 4), q(out + 1, 0))
    lay(px, blade, 'WyW'); edge = {p for p in blade if (p[0] - hand[0] - c * out) * n[0] + (p[1] - hand[1] - s * out) * n[1] > 8.6}
    for p in blade: px[p] = 'W' if p in edge else 'y'
    for p in poly(q(out - 1.6, 1), q(out - 2, 4), q(out + 1, 4), q(out + 1.4, 1)): px[p] = 'b'
CUT = ('..rrrrr..', 'rrrrWWrrr', 'errrWWrre', 'eeerrreeu', '.eeeeeeu.', '.eeeeeuu.', '.eeeeuu..', '..eeeu...')    # the neck cut flat and short, looked down on: meat, a pale bone in it, a rim of skin
def stump(px, x, y, ux, uy=-1):         # it looks along the trunk; past 30 degrees the drawing is turned with it
    mask = {}; far = abs(ux) > 0.5
    for q in range(-9, 10):
        for r in range(-9, 10):
            i, j = (q * -uy + r * ux + 4, q * -ux + r * -uy + 4) if far else (q + 4 - ux * (-r) * 0.5, r + 4)
            i, j = round(i), round(j)
            if 0 <= j < len(CUT) and 0 <= i < 9 and CUT[j][i] != '.': mask[round(x) + q, round(y) + r] = CUT[j][i]
    for x, y in list(mask):
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if q in px and q not in mask: px[q] = 'k'
    px.update(mask)
STAND = dict(hip=(0, -13), chest=(1, -24), near=(-4, 0), far=(5, 0), hand=(-8, -14), fist=(16, -26), ang=145, hold=(6, 14),
             side=1, coat=0, head='right', axe=True, bend=-1, fbend=1, lift=(0, 0))
def pose(**k): return {**STAND, **k}
def side(p, right=True, blood=0):       # drawn facing right; for left the joints are mirrored, never the light
    m = 1 if right else -1; f = lambda q: (q[0] * m, q[1]); px = {}
    hip, chest = p['hip'], p['chest']; dx, dy = chest[0] - hip[0], chest[1] - hip[1]; d = math.hypot(dx, dy); u = (dx / d, dy / d); n = (-u[1], u[0])
    at = lambda a, b: (hip[0] + u[0] * a + n[0] * b, hip[1] + u[1] * a + n[1] * b)   # a up the trunk, b to the front
    P = lambda *q: poly(*[f(i) for i in q]); L = lambda w, *q: limb(w, *[f(i) for i in q])
    sf, sn = at(d - 1, 3), at(d - 2, p.get('arm', -1))
    if p['fist']:
        e = joint(sf, p['fist'], 8, 9, p['fbend']); lay(px, L(4, sf, e, p['fist']), 'uww')
        if p['head']:
            h = M[p['head']] if right else M[p['head']].flip()
            for (x, y), c in h.px.items(): px[round(p['fist'][0] * m) + x, round(p['fist'][1]) + y] = c
        lay(px, fisted(p['fist'][0] * m, p['fist'][1]), HAND)
    for foot, base, tone in ((p['far'], 3, 'nnk'), (p['near'], -3, BOOT)):
        top = at(0, base); k = joint(top, (foot[0] - 1, foot[1] - 3), 6, 6, -1)
        lay(px, L(4.6, top, k, (foot[0] - 1, foot[1] - 3)) | P((foot[0] - 3, foot[1] - 4), (foot[0] + 1, foot[1] - 4), (foot[0] + 4, foot[1] - 1), (foot[0] + 4, foot[1]), (foot[0] - 3, foot[1])) - {(x, y) for x in range(-40, 40) for y in (round(foot[1]) + 1, round(foot[1]) + 2)}, tone)
    knee = lambda q: q[1] - 5
    lo, hi = sorted((p['near'], p['far'])); c = p['coat']
    coat = P(at(d - 2, -7), at(d + 1, -5.5), at(d + 2, -3), at(d + 1.6, 5), at(d - 2, 7), at(d * 0.45, 5), at(0, 5.5),
             (max(hi[0] + 2, hip[0] + 5), knee(hi)), (hip[0] + 1, -6), (min(lo[0] - 2, hip[0] - 6) - c, knee(lo) + 1), at(0, -6), at(d * 0.45, -5.5))
    lay(px, coat, LEATHER, (1, 1), (3, 2))
    for q in L(1, at(d - 4, 4), at(3, 3)) & coat: px[q] = 'w'
    if blood:
        for q in P(at(d - 1, 4), at(d - 1, 7), at(d - 3 - blood, 6)): px[q] = 'r'
    for q in L(1.6, at(1, -5), at(0, 5.5)) & coat: px[q] = 'k'
    for q in P(at(2, 2), at(2, 4), at(-1, 4), at(-1, 2)) & coat: px[q] = 's'
    stump(px, at(d + 2, 0.5)[0] * m, at(d + 2, 0.5)[1], u[0] * m, u[1])
    collar = lambda: lay(px, P(at(d + 2, -7), at(d - 1.5, -8.4), at(d - 3, -3), at(d - 3.4, 3), at(d - 2.4, 8.4), at(d + 1, 7.4), at(d - 0.4, 3), at(d - 0.2, -3)), COLLAR)
    if not p['hand']: collar()
    if p['hand']:
        e = joint(sn, p['hand'], 8, 8, p['bend'])
        if p['axe']: axe(px, f(p['hand']), p['ang'] if right else 180 - p['ang'], *p['hold'], p['side'] * m)
        high = p['hand'][1] < chest[1] - 1; lay(px, L(5, sn, e) | (set() if high else L(4, e, p['hand'])), SLEEVE); collar()
        if high: lay(px, L(4.4, e, p['hand']), SLEEVE)
        lay(px, fisted(*f(p['hand'])), HAND)
    return Cell(ink({q: c for q, c in px.items() if q[1] < 1 or c in 'yWbu'}))
def front(b=0, head='down', fist=(18, -27), swing=0, coat=0, blood=0):   # facing down; b the breath, 0 or 1 px up
    px = {}
    lay(px, limb(4.4, (8, -23 - b), (13, -19), fist), 'ouw')
    h = M[head.lstrip('-')]; h = h.flip() if head[0] == '-' else h
    for (x, y), c in h.px.items(): px[fist[0] + x + (round(swing * y / 14) if y > 5 else 0), fist[1] + y] = c
    lay(px, fisted(*fist), HAND)
    lay(px, poly((-7, -8), (-2, -8), (-2, 0), (-8, 0), (-8, -2)), BOOT); lay(px, poly((2, -8), (7, -8), (8, -2), (8, 0), (2, 0)), 'nnk')
    trunk = poly((-8, -26 - b), (-3, -27 - b), (3, -27 - b), (8, -26 - b), (9, -22 - b), (7, -14), (9 + coat, -5), (2, -6), (0, -8), (-2, -6), (-9 + coat, -5), (-7, -14), (-9, -22 - b))
    lay(px, trunk, LEATHER, (1, 1), (3, 2))
    for q in limb(1, (0, -13), (0, -8)): px[q] = 'k'
    stump(px, 0, -28 - b, 0)
    lay(px, poly((-8, -28 - b), (-4, -27 - b), (0, -23 - b), (-1, -20 - b), (-4, -22 - b), (-8, -25 - b)), COLLAR); lay(px, poly((8, -28 - b), (4, -27 - b), (0, -23 - b), (1, -20 - b), (4, -22 - b), (8, -25 - b)), COLLAR)
    for q in limb(1.6, (-7, -14), (7, -14)) & trunk: px[q] = 'k'
    for q in poly((-1, -15), (1, -15), (1, -13), (-1, -13)): px[q] = 's'
    axe(px, (-13, -13 - b), 106, 8, 9, 1)
    lay(px, limb(5, (-8, -23 - b), (-12, -18 - b)) | limb(4, (-12, -18 - b), (-13, -13 - b)), 'ouw'); lay(px, fisted(-13, -12 - b), HAND)
    return Cell(ink(px))
def lying():                            # down on his face, the neck to the right, one arm under him, one flung out
    px = {}
    lay(px, limb(4, (4, -7), (13, -9), (19, -7)), 'uww'); lay(px, fisted(20, -7), HAND)
    lay(px, poly((-24, -6), (-20, -7), (-15, -6), (-15, -2), (-20, -2), (-22, -2), (-24, -1)), 'nnk'); lay(px, poly((-22, -3), (-19, -4), (-13, -4), (-13, 0), (-18, 0), (-20, 0), (-22, 1)), BOOT)
    coat = poly((-17, -6), (-10, -8), (-4, -10), (3, -11), (8, -10), (9, -4), (7, 0), (-6, 0), (-12, 1), (-17, 0), (-16, -3)); lay(px, coat, LEATHER, (1, 1), (2, 3))
    for q in (limb(1, (-14, -4), (-5, -4)) | limb(1, (-13, -2), (-7, -1))) & coat: px[q] = 'w'
    for q in limb(1.6, (-3, -10), (-3, 0)) & coat: px[q] = 'k'
    stump(px, 11, -5, 1, 0)
    lay(px, poly((5, -12), (8, -12), (10, -8), (10, -2), (8, 1), (5, 1), (7, -3), (7, -8)), COLLAR)
    lay(px, limb(4.4, (4, -5), (6, 0), (13, 1)), SLEEVE); lay(px, fisted(15, 1), HAND)
    return Cell(ink(px))
