# exhale_beast.py: the beast of fire (a). its head is cut from flat shapes, so it turns and bites; its body is a way with licks that grow out of it and stream to its tail
from exhale_ink import *
# head at rest: looks right, the hinge of its jaws at 0 0, px of level 2. upper parts, then what hangs on the jaw. later lies over earlier
UP = [('r', [(-9, -4), (-12, -10), (-5, -9), (-4, -14), (1, -10.5), (7, -9.5), (10, -6.4), (16, -7.6), (21, -6), (23, -2), (21.4, 3), (19, 0), (12, .6), (6, 3), (1, 2), (-3, 7), (-5, 2), (-11, 3)]),
      ('o', [(-7, -4), (-9, -8), (-3, -8), (-2.6, -11.4), (2, -9.4), (7, -8.6), (10, -5.4), (16, -6.4), (20.4, -5), (21.6, -2), (18, -1), (12, -.6), (5, 1.6), (0, .6), (-3, 4), (-5, 0)]),
      ('s', [(-4, -5), (-1, -7.6), (3, -8.6), (7.4, -7.4), (10, -4.4), (16, -5.4), (20, -4), (20.4, -2.6), (15, -1.8), (10, -2), (6, -.4), (1, -2), (-3, -1)]),
      ('W', [(2, -7.8), (7, -6.8), (10, -3.6), (16, -4.6), (19.4, -3.4), (14, -2.6), (9, -2.8), (7, -4)]),
      ('k', [(-1.4, -7.6), (3, -6.2), (8.4, -3), (5, -1.6), (1.4, -2.4)]), ('r', [(1.8, -4.4), (5.2, -3.2), (3.4, -2.6)]), ('k', [(17, -5.4), (20, -4), (18, -3)]), ('k', [(-6, -3), (-1, -1.4), (-3, 1.4)])]
LOW = [('r', [(-6, 1), (-2, -1), (4, 2.4), (11, 3.4), (17, 1), (18, 3), (14, 6.6), (9, 6), (6, 9), (3, 6.4), (-3, 9), (-4, 5)]), ('o', [(-5, 1), (-2, 0), (4, 3.2), (11, 4), (16.4, 2.4), (13, 5.4), (6, 5.6), (-2, 5.6)]), ('s', [(-2, 1.6), (4, 4), (10, 4.6), (14, 3.8), (9, 5), (1, 4.6)])]
UTEETH = [[(18.6, -.6), (21.8, -1.6), (19.8, 6)], [(14, -.8), (16.6, -1), (14.4, 3.4)], [(10, -.4), (12.4, -.8), (10.4, 4.4)], [(6.4, 1), (8.4, .2), (6.6, 3.4)]]
LTEETH = [[(14.6, 3), (17.4, 1.8), (17.6, -4)], [(10.6, 3.6), (12.8, 3.4), (12.4, -.6)], [(7, 3.2), (9, 3.6), (8.6, .4)]]
def head(x, y, way, jaw, size, up=1, boil=0., t=0):
    """px of it: hinge at x y, muzzle to way degrees, jaw 0 shut .. 1 wide open; up -1: its crown is on the other side"""
    o = {}; r = math.ceil(27 * size); x0, y0 = fl(x), fl(y); X, Y = np.meshgrid(np.arange(-r, r + 1) + .0 + x0 - x, np.arange(-r, r + 1) + .0 + y0 - y); a = math.radians(way); U = (X * math.cos(a) + Y * math.sin(a)) / size; V = (-X * math.sin(a) + Y * math.cos(a)) / size * up
    if boil: A = 3.2 * size ** -.5; U, V = U + boil * (nz(X * .16 + 5 + t * .5, Y * .16) - .5) * A * 2 + boil * (nz(X * .5, Y * .5 + t) - .5) * A * .8, V + boil * (nz(X * .16 + 31, Y * .16 + t * .8) - .5) * A * 2      # a great one boils: its edges lick
    lift, drop = -15 * jaw, 36 * jaw; g = np.full(X.shape, ' ')
    T = lambda P, d: [turned(p, d) for p in P]
    if jaw > .12: g[inside(T([(-2, -1), (6, -1), (18, -1)], lift) + T([(14, 3.6), (5, 4), (-2, 2)], drop), U, V)] = 'k'
    if jaw > .4: g[inside([(0, .6)] + T([(7, 2)], lift + 9) + [(4.5, 2.4)] + T([(8, 2)], drop - 8), U, V)] = 'r'
    for c_, P in LOW: g[inside(T(P, drop), U, V)] = c_
    for P in LTEETH: g[inside(T(P, drop), U, V)] = 'W'
    for c_, P in UP: g[inside(T(P, lift), U, V)] = c_
    for P in UTEETH: g[inside(T(P, lift), U, V)] = 'W'
    if boil:                                        # tongues run back over its cheek and brow, dark between them
        n = np.abs(nz(U * .16 + t * .4, V * .42 + 9) - .5); hot = (g == 's') | (g == 'o'); g[hot & (n < .035)] = 'r'; g[(g == 's') & (n < .09)] = 'o'; g[(g == 'o') & (n > .36)] = 's'
    ys, xs = np.nonzero(g != ' '); return {(int(b) - r + x0, int(c) - r + y0): 'o' if g[c, b] == 'r' and g[c - 1, b] == ' ' else str(g[c, b]) for c, b in zip(ys, xs)}
SIZE = (.7, .88, 1.06)
def beast(way_, t, L, jaw=.2, look=None, r=None, up=1, seed=0, thin=0., front=None, horns=None, headless=False, small=1., cool=0.):
    """way_: Way from the back of its head to its tail; look: where its muzzle points in degrees, else along its neck; thin 0..1 how far it has burnt out from the tail. -> (body px, head px)"""
    s = Sheet(); r = r or (3.8, 5.2, 6.6)[L - 1]; long = way_.long; z = SIZE[L - 1] * small; flow = t * 1.5; end = long * (1 - thin)
    fat = lambda q: r * min(1, .72 + q / 26) * (1 - .72 * max(0, (q - long * .35) / (long * .65)) ** 1.3)
    s.over([c + cool for c in ((.9, .6, .3), (.86, .54, .27), (.8, .5, .25))[L - 1]], 'Wsor'); hot = lambda q: 1 - .3 * q / long
    if end < long + 1:
        for j, b in ((0, 0), (1, .5), (2, -.5)): x, y, dx, dy = way_.at(end - 2 - j * 3); s.tongue(x, y, math.degrees(math.atan2(dy, dx)) + b * 50, fat(end) * (3.4 - .6 * j) + 2, fat(end) * .8 + .6, b * .5 + .2 * math.sin(t * .589 + j), .6, .8)
    for i in range(int(end / 1.5)): x, y, dx, dy = way_.at(i * 1.5); w = fat(i * 1.5); e = float(nz(np.array(i * .3 - t * .5), np.array(5. + seed))); s.ball(x + dy * w * (e - .5) * .5, y - dx * w * (e - .5) * .5, w * (.55 + .5 * e), .24 if i % 2 else .3, .1)       # what is seen between them: deep red
    step = r * .62; first = math.floor(flow / step)
    for i in range(int(end / step) + 1, -3, -1):    # licks swept back, tail first, each lies over the one behind it and keeps its own size while it travels
        k = first - i; q = i * step + flow % step
        if not -r < q < end: continue
        x, y, dx, dy = way_.at(q); w = fat(max(0, q)); n = k % 3; v = rnd(k % 66, seed); u_ = 1 if dx < 0 else -1; grow = min(1, .6 + q / 14)               # n: 0 the back, 1 the belly, 2 down the middle; u_: the side that looks up
        side = (u_, -u_, 0)[n]; big = n == 0 and v > .4; a = math.degrees(math.atan2(dy, dx)) + side * (((34 if big else 24) if n == 0 else 20) + 14 * v) + (n == 2) * (v - .5) * 16
        ln = w * ((4.0 if big else 2.7) + v if n == 0 else 2.2 + 1.3 * v if n == 1 else 3.0 + v) * grow; at_ = (.5, .5, 0)[n] * side * w; s.tongue(x - dy * at_, y + dx * at_, a, ln, w * ((.66 if big else .56), .5, .62)[n], -side * (.2 + .12 * math.sin(t * .5 + k * 2)) + (n == 2) * .14 * math.sin(t * .4 + k), hot(q) * (.93, .84, 1.06)[n], .72, .45, k)
    body = s.got(); crumbs(body)
    if headless: return body, {}
    x, y, dx, dy = way_.at(0); a = look if look is not None else math.degrees(math.atan2(-dy, -dx)); h = Sheet(); f = up
    for j, (u, v, ang, ln, wd, bw) in enumerate(((-3, -9, 200, 19, 2.8, .34), (-6, -4, 186, 13, 3, .26), (-6, 2, 164, 12, 2.6, -.3), (3, -9, 222, 10, 2, .4), (-1, -9, 210, 14, 2.4, .1), (0, 5, 140, 9, 2.4, -.4))[:(3, 6, 6)[L - 1]]):       # horns and mane of flame off the back of its skull
        px, py = turned((u * z, v * z * f), a); k = 1 + .16 * math.sin(t * .7854 + j * 2.1); h.tongue(x + px, y + py, a + ang * f, ln * z * k * (1, 1.05, 1.25)[L - 1], wd * z, bw * f, .8, .72, .5, j)
    o = h.fire((.74, .5, .27)); o.update(head(x, y, a, jaw, z, up)); return body, o
