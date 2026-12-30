# parts4_L10.py: what L10, L14, L18 got in the second round: people as one long shadow that fans out of his feet, a cape that is spun, strings of beads
import numpy as np
from parts3_L10 import *
# --- the shadow: every figure is 20 high in its own measure (a sideways, h up), laid flat from one root at an angle, thin at the feet and wide at the head, as a low sun draws it
def cap(a0, h0, a1, h1, r0, r1=None):                 # a limb: thick line from one point to the other; tests take whole fields of px
    r1 = r0 if r1 is None else r1; da, dh = a1 - a0, h1 - h0; n = da * da + dh * dh or 1e-6
    def f(a, h): s = np.clip(((a - a0) * da + (h - h0) * dh) / n, 0, 1); return np.hypot(a - a0 - da * s, h - h0 - dh * s) <= r0 + (r1 - r0) * s
    return f
def poly(*p):
    def f(a, h):
        o = np.zeros(a.shape, bool)
        for (x0, y0), (x1, y1) in zip(p, p[1:] + p[:1]):
            if y0 != y1: o ^= ((y0 > h) != (y1 > h)) & (a < (x1 - x0) * (h - y0) / (y1 - y0) + x0)
        return o
    return f
THIRD = np.arange(3 * 66), np.arange(3 * 56); GX, GY = np.meshgrid(THIRD[0] / 3 - 33 - 1 / 3, THIRD[1] / 3 - 45 - 1 / 3)      # nine looks a px: x -33..32, y -45..10
def laid(root, ang, shapes):                          # shapes: [(test(a, h), letter)] a: px crosswise, clockwise is plus; h: px away from the root
    dx, dy = cos(math.radians(ang)), -sin(math.radians(ang)); px, py = GX - root[0], GY - root[1]; h, a = px * dx + py * dy, py * dx - px * dy; o = {}; sort = np.zeros(h.shape, int); cs = 'nrwso'
    for f, c in shapes: sort[f(a, h)] = cs.index(c) + 1
    n = np.stack([(sort == i).reshape(56, 3, 66, 3).sum((1, 3)) for i in range(6)]); best = n[1:].argmax(0)
    for y, x in zip(*np.nonzero(n[0] < 5)): o[int(x) - 33, int(y) - 45] = cs[best[y, x]]
    return o
def poles(root, ang, thin):                           # thin: [((a, h), (a, h), letters)] one px wide
    dx, dy = cos(math.radians(ang)), -sin(math.radians(ang)); at_ = lambda a, h: (root[0] + dx * h - dy * a, root[1] + dy * h + dx * a); o = {}
    for p, r, c in thin: o |= line(*at_(*p), *at_(*r), c)
    return o
def ball(a, h, r): return cap(a, h, a, h, r)
def folk(H, i, walk, girl=False, crown_=False):       # one of them, H px long: long legs that step (i 0..5), a trunk, a big head; -> shapes, add(tests), arm(side, up, wag)
    st = (2.2, 1.2, -.8, -2.2, -1.2, .8)[i % 6] if walk else 0; o = []; add = lambda *f: o.extend((g, 'n') for g in f); g = H - 13
    add(cap(-1.8, g, -1.8 - st, g * .3, 1.4, 1.1), cap(1.8, g, 1.8 + st, g * .3, 1.4, 1.1), poly((-3.8, H - 8.2), (3.8, H - 8.2), (2.7, g - 1), (-2.7, g - 1)), ball(0, H - 3, 3.1), cap(0, H - 9, 0, H - 4, 1.2))
    if girl: add(poly((-2, H - 9), (2, H - 9), (5.4, g - 2.5), (-5.4, g - 2.5)))
    if crown_: add(poly((-3.4, H - 1.6), (3.4, H - 1.6), (5.2, H + 5), (2.5, H + 1.2), (0, H + 6.4), (-2.5, H + 1.2), (-5.2, H + 5)), poly((-4, H - 8), (4, H - 8), (6, g - 3), (-6, g - 3)))
    def arm(s, u, w=0):
        if u > .1: add(cap(3.6 * s, H - 9, (4 + 2.4 * u) * s, H - 9 + 2 * u, 1.1), cap((4 + 2.4 * u) * s, H - 9 + 2 * u, (4 + 2.2 * u) * s + w * u, H - 11 + 10 * u, 1.1))
    return o, add, arm
def tuft(px, c='n'):                                  # no lone px, no pin hole: one clean shape
    for _ in range(2):
        for x, y in {(x + a, y + b) for x, y in px for a, b in N4} - set(px):
            if sum((x + a, y + b) in px for a, b in N4) >= 4: px[x, y] = c
    return {(x, y): q for (x, y), q in px.items() if sum((x + a, y + b) in px for a in (-1, 0, 1) for b in (-1, 0, 1)) > 2}
# --- a cape that is spun: a cone of cloth in the round, open at his front, seen a little from above
def spun(yaw, gap, r, drop, tones, lining, edge, high=10.5, tilt=0., way=0., n=7, spiral=.35, wave_=.8, ph=0.):   # yaw: where its opening looks (0 right, pi/2 to us); -> (far half, near half): far you see the lining, near the cloth
    far, near = {}, {}
    for i in range(420):
        f = yaw + gap / 2 + (2 * pi - gap) * i / 419; c, s_ = cos(f), sin(f); w = (f - yaw) * n / (2 * pi)
        for j in range(61):
            q = j / 60; rad = 3.6 + (r * (1 + .06 * sin(2 * pi * w + ph)) - 3.6) * q ** .85; z = high - drop * q ** 1.5 + tilt * q * cos(f - way) + wave_ * q * q * sin(2 * pi * w + ph); x, y = round(-.5 + rad * c), round(-z + rad * s_ * .42)
            m = (w + spiral * q) % 1; k = 0 if m < .28 else 1 if m < .7 else 2; o = far if s_ < 0 else near; t_ = lining if s_ < 0 else tones; g = (edge[1] if s_ < 0 or c > .45 else edge[0]) if q > 1 - .75 / max(3, r * abs(c) + r * .42 * abs(s_)) * 1.2 else t_[k]
            if (x, y) not in o or o[x, y][0] < q: o[x, y] = (q, g)
    return {p: g for p, (_, g) in far.items()}, {p: g for p, (_, g) in near.items()}
def limb(pts, a, b, cuff, hand, w=2.7, n=40): return ribbon(curve(*pts), lambda s: w - .5 * s, lambda s, v: hand if s > .82 else cuff if s > .7 else a if v < .6 else b, n)     # an arm along a curve
