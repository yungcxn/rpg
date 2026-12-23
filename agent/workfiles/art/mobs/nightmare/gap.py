# gap.py: the two boulders, and the nightmare that grows between them: x 0 the middle of the gap, its feet 0
from rig import *
from fx import *
IN = 4  # the stones stand this much nearer than it does
class Rocks:
    L = ((-10, 1), (-9, -10), (-10, -22), (-8, -33), (-12, -44), (-20, -53), (-33, -55), (-45, -47), (-52, -33), (-57, -15), (-54, -2), (-48, 1))
    R = ((10, 1), (11, -12), (8, -24), (10, -36), (15, -46), (25, -50), (37, -44), (45, -31), (51, -16), (49, -3), (43, 1))
    def __init__(s):
        s.left, s.right = s.stone(s.L, 1), s.stone(s.R, -1); s.wall = {}
        for y in range(-60, 1):
            a = [x for x, q in s.left.px if q == y - IN] or [-15]; b = [x for x, q in s.right.px if q == y - IN] or [15]
            s.wall[y] = (max(a), min(b))
    def stone(s, P, side):
        p = Pen(); p.poly('n', *P); near = lambda x, y: sum(q in p.px for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
        p.px = {q: c for q, c in p.px.items() if near(*q) > 1}; m = set(p.px)
        def on(c, *pts):
            q = Pen(); q.poly(c, *pts); p.px.update({k: v for k, v in q.px.items() if k in m})
        if side > 0:
            on('b', (-57, -14), (-52, -33), (-45, -48), (-33, -56), (-22, -54), (-32, -44), (-41, -33), (-44, -16), (-50, -8), (-57, -8))
            on('b', (-22, -36), (-13, -42), (-9, -33), (-13, -20), (-20, -24)); on('b', (-34, -19), (-27, -20), (-24, -11), (-31, -7), (-36, -10))
            on('y', (-52, -34), (-45, -48), (-33, -56), (-24, -55), (-35, -49), (-43, -41), (-47, -32))
            cuts = (((-24, -41, .7), (-29, -31, .7), (-26, -22, .5)), ((-37, -13, .6), (-34, -21, .6), (-29, -23, .5)), ((-16, -9, .6), (-14, -3, .5)))
        else:
            on('b', (10, -36), (15, -47), (25, -51), (33, -47), (27, -38), (20, -33), (12, -28)); on('b', (12, -15), (19, -17), (21, -10), (15, -6))
            on('b', (35, -29), (41, -30), (42, -20), (37, -15), (33, -20))
            on('y', (13, -42), (16, -48), (25, -52), (31, -49), (23, -46), (17, -40))
            cuts = (((31, -36, .7), (27, -27, .7), (31, -18, .5)), ((22, -26, .6), (17, -21, .5)), ((36, -9, .6), (31, -4, .5)))
        for c in cuts: p.limb('k', *c)
        for x, w in ((P[-1][0] + 8 * side, 5), (P[0][0] - 9 * side, 4)): p.tuft('g', x, 1, -1, -5, w); p.tuft('g', x + 3, 1, 2, -4, 3)
        return Cell(ink({k: v for k, v in p.px.items() if k[1] < 1}), True)
MASS = {  # lumps (x, y, r) of the black in the gap, the last ones lie over the stones' edges
 36: dict(top=-25, lump=((-5, -26, 5), (4, -25, 5)), over=((-9, -14, 2.6),), head=(-4, -25), hw=5.2, hh=6.4,
          arm=(((-7, -25, 1.9), (-13, -31, 1.7), (-19, -25, 1.3)), ((6, -24, 1.8), (13, -29, 1.6), (19, -22, 1.2))), fl=7),
 52: dict(top=-37, lump=((-6, -38, 6.5), (5, -37, 6.5)), over=((-9, -24, 3.6), (10, -13, 3.2)), head=(-5, -38), hw=6.2, hh=8.2,
          arm=(((-8, -38, 2.4), (-17, -45, 2.1), (-27, -36, 1.6)), ((8, -37, 2.3), (17, -42, 2), (27, -32, 1.5))), fl=10),
 64: dict(top=-49, lump=((-10, -50, 8.5), (9, -49, 8.5), (0, -54, 9)), over=((-10, -35, 5), (9, -26, 4.4), (-10, -13, 4.2)), head=(-5, -51), hw=7.4, hh=9.8,
          arm=(((-14, -52, 3), (-28, -58, 2.5), (-39, -43, 1.9)), ((13, -51, 2.9), (27, -55, 2.4), (37, -38, 1.8))), fl=12)}
SEAM = (((-3, -40), (1, -34), (-3, -27), (2, -20)), ((1, -34), (7, -31), (10, -25)), ((-3, -27), (-9, -23), (-10, -17)), ((2, -20), (-2, -12), (2, -5)), ((-9, -46), (-14, -50), (-16, -55)), ((6, -44), (12, -48), (14, -53)))
def wedge(H, n, f, push, crush, R):
    """n frames since it grew to H, push 0..1 the arms' heave against the stone, crush 0..1 on the way to bursting"""
    M = MASS[H]; k = {0: .72, 1: .86, 2: 1.05, 3: 1.08, 4: 1.03}.get(n, 1); p = Pen(); w = math.sin(f * .28)
    fat = 1 + .1 * push + .28 * crush; g = {}
    for y in range(round(M['top'] * k), 0):  # wall to wall, no light between it and the stone
        a, b = R.wall[max(-60, y)]
        if y > -46:
            for x in range(a - 1, b + 2): p.px[x, y] = 'k'
    for x, y, r in M['lump']: p.disc('k', x, y * k, r * (fat if H == 64 else 1), r * (1 + .05 * w))
    if H == 64: p.disc('k', 0, -45, 11)
    for x, y, r in M['over']:  # it swells out over the stones' edges in folds that sag
        s = 1 if x > 0 else -1; r *= fat; y = y * k + push; p.limb('k', (x - s * r * .4, y - r * 1.3, r * .55), (x + s * r * .3, y, r * .85), (x + s * r * .1, y + r * 1.5, .6))
    for i, (x, l) in enumerate(((-7, 4), (-2, 6), (3, 4), (7, 6))): p.tuft('k', x, -2, math.sin(f * .2 + i), l, 5)  # its hem runs out under the stones
    for x, y, r in M['lump'][:2]: p.limb('n', (x - r * .5, y * k - r * .15, .5), (x - r * .25, y * k - r * .55, max(.5, r * .16)), (x + r * .15, y * k - r * .6, .5))
    for s, (a, b, c) in zip((-1, 1), M['arm']):  # the arms want up: elbows over the stone, the claws slip on its face
        hv = -4 * push * (1 - crush * .5); slip = 2 * (1 - push); j = lambda q, u: (q[0], q[1] * k + hv * u, q[2])
        a, b, c = j(a, .2), j(b, 1), (c[0], c[1] * k + slip, c[2])
        for i, (u, L) in enumerate(((.35, 9), (.7, 6))): x, y = a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u; H > 36 and p.tuft('k', x, y, math.sin(f * .3 + i) * 1.5, L * H / 64 + 2, 5)
        p.limb('k', a, b, c)
        for i in range(4 if H > 36 else 3):
            t = math.radians(90 + s * -18 + (i - 1.5) * 27); m = (c[0] + math.cos(t) * M['fl'] * .5, c[1] + math.sin(t) * M['fl'] * .5)
            p.limb('k', c, (*m, 1), (m[0] + math.cos(t + .25 * s) * M['fl'] * .5, m[1] + math.sin(t + .25 * s) * M['fl'] * .5, .5))
        if s < 0: p.limb('n', *[(x - r * .4, y - r * .4, max(.5, r * .45)) for x, y, r in (a, b, c)])
        else: p.limb('n', *[(x - r * .2, y - r * .5, max(.5, r * .3)) for x, y, r in (a, b)])
    hx, hy = M['head'][0] + .8 * w, M['head'][1] * k + push * 1.5 - 2 * crush; hw, hh = M['hw'], M['hh']; a = math.radians(14 + 5 * w); c, s = math.cos(a), math.sin(a)
    at = lambda x, y: (hx + x * c - y * s, hy + x * s + y * c)
    for y in range(-13, 14):
        for x in range(-13, 14):
            u, v = x * c + y * s, -x * s + y * c; e = (u / hw) ** 2 + (v / hh) ** 2
            if e <= 1: p.px[round(hx) + x, round(hy) + y] = 'n' if .62 < e and u + v < -1.5 else 'k'
    if crush > 0:  # it tears from inside, seam after seam
        for i, line in enumerate(SEAM):
            u = min(1, max(0, crush * 2.2 - i * .24)); m = u * (len(line) - 1); z = int(m); pts = list(line[:z + 1])
            if z < len(line) - 1: q, o = line[z], line[z + 1]; pts.append((q[0] + (o[0] - q[0]) * (m - z), q[1] + (o[1] - q[1]) * (m - z)))
            if u > 0 and len(pts) > 1: p.limb('r', *[(x, y, .55 + .9 * crush * (1 if 0 < j < len(line) - 1 else .5)) for j, (x, y) in enumerate(pts)])
    jaw = (.3 if H == 36 else .55) + .3 * push + .5 * crush; m = Pen()
    m.limb('r', (*at(0, hh * .22), .6), (*at(0, hh * (.25 + .4 * jaw)), hw * .3 * min(1.3, jaw + .2)), (*at(0, hh * (.3 + .62 * min(1, jaw))), .6)); g.update(m.px)
    big = 1 if H == 36 else 2 + (crush > .45)
    for sd in (-1, 1):
        x, y = at(sd * hw * .5, -hh * .16); x, y = round(x - (big - 1) / 2), round(y - (big - 1) / 2)
        for i in range(big):
            for q in range(big): g[x + i, y + q] = 'W'
    return Cell(ink(whole({q: c for q, c in p.px.items() if q[1] < 3})), True), Cell(g, True)
def burst(k, R, skin):  # red to the skin with its seams black, flung apart in rags, and what filled the gap falls out of it
    if k > 12: return None
    o = {}
    if k < 3:
        W = (-3.3, -2.95, -2.35, -2.1, -1.4, -1.1, -.5, -.15, 1.1, 2, 2.8, 3.3); far = (0, 3, 9)[k]
        for (x, y), c in skin.px.items():
            a = math.atan2(y + 42, x); i = next(i for i in range(11) if a < W[i + 1]); m = (W[i] + W[i + 1]) / 2; q = math.hypot(x, y + 42)
            if k > 1 and (abs(a - m) > (.9, .7)[k - 2] * (W[i + 1] - W[i]) / 2 * (1.25 - q / 60) or q < (0, 0, 8, 17)[k]): continue
            d = far * (.7 + .5 * (i * 5 % 4) / 3); p = (round(x + math.cos(m) * d), round(y + math.sin(m) * d * .8 + (0, 0, 0, 2)[k]))
            if y + 42 < 16 or k < 2: o[p] = 'k' if c == 'r' and k < 3 else 'r'
        g = {q for q in o if sum((q[0] + i, q[1] + j) in o for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))) < 2}; o = {q: c for q, c in o.items() if q not in g}
        for g in list(parts(o)):
            if len(g) < 16: [o.pop(q) for q in g]
    if k > 1:
        h = 40 * (1 - ((k - 1) / 12) ** 1.5); top = lambda x: h * (.66 + .34 * abs(math.sin(x * .27 + 1.1)) - .012 * x * math.sin(x * .5))
        for y in range(-int(h * 1.1), 4):  # a sheet of it, its upper edge torn in tongues, spilling out over the stones' feet
            a, b = R.wall[min(0, max(-60, y))]
            for x in range(a - 1, b + 2):
                if -y < top(x): o[x, y] = 'r'
    return Cell({(x, y): 'w' if c == 'r' and (x, y + 1) not in o and y < 3 else c for (x, y), c in o.items()}, True)
def shreds(k):  # rags of its black hide, thrown and left lying, thinning into the ground
    for i, (vx, vy, l) in enumerate(((-3.1, -4.2, 9), (-1.7, -5.6, 7), (2.7, -4.6, 9), (1.4, -6, 6), (-4.3, -2.4, 6), (3.9, -2.8, 7))):
        T = (-vy + math.sqrt(vy * vy + .9 * 44)) / .45; u = min(k, T); y = 44 - (vy * u + .225 * u * u); p = Pen()
        if k < 2: continue
        if k < T: a = i * 1.3 + k * .5; p.limb('k', (0, -3, 1.7), (math.cos(a) * l * .6, -3 + math.sin(a) * l * .4, 1.3), (math.cos(a + .6) * l, -3 + math.sin(a + .6) * l * .7, .5)); yield Cell(p.px, True), vx * u, i * 3 % 7, y
        elif k < T + 13: z = 1 - (k - T) / 13; p.limb('k', (-l * .6 * z, 0, .6), (0, 0, 1.5 * z + .3), (l * .7 * z, 0, .6)); yield Cell(p.px, True), vx * T, i * 3 % 7, 0
def SPLASH(k, R):  # what sticks to the inner faces of both stones and runs down them
    for side, P, st in ((-1, ((-13, -42, 5), (-17, -33, 4), (-12, -26, 4), (-22, -45, 3)), R.left), (1, ((14, -41, 5), (17, -31, 4), (13, -22, 4), (24, -43, 3)), R.right)):
        p = Pen(); g = min(1, (k + 2) / 3)
        for i, (x, y, r) in enumerate(P):
            p.disc('r', x, y, r * g, r * 1.2 * g); p.tuft('r', x, y, side * (r + 5) * g, -3 + i, r * 1.4)
            L = (13 + i * 5 % 9) * out(k / 30); p.limb('r', (x - 1, y, 1), (x - 1, y + r + L, .9)); p.limb('w', (x, y + r, .5), (x, y + r + L, .5))
        yield Cell({q: c for q, c in p.px.items() if st.px.get(q, 'k') != 'k'}, True)
