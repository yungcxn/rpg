# body.py: the ram out of parts; a pose is a dict of points (feet row -1), facing right; ram(pose) -> Cell
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
FLEECE, SKIN, HORN = ('n', 'w', 'u'), ('w', 'u', 'o'), ('u', 's', 's')
def leg(f, a, b, c, far):
    t = ('w', 'w', 'w') if far else ('w', 'u', 'u')
    f.solid(tube((*a, 2.4), (*b, 1.5), (*c, 1.3), smooth=False), *t, d=2, up=1)
    x, y = round(c[0] - .5), min(-1, math.floor(c[1] + .6)); f.part({(x + i, y - j) for i in (0, 1, 2) for j in (0, 1)}, 'k', False)
def horn(f, ring, tick, ends=(2, 1)):
    q = spline(ring, 12); shape = tube(*ring); f.solid(shape, *HORN, d=1, up=1); run = 0
    for (x0, y0, r0), (x1, y1, r1) in zip(q, q[1:]):
        L = math.hypot(x1 - x0, y1 - y0) or 1; run += L
        if run >= tick and r1 > 1.3:
            run = 0; nx, ny = (y1 - y0) / L, -(x1 - x0) / L
            if ends[0] < 0: nx, ny = -nx, -ny
            for k in range(0, 8):
                p = (math.floor(x1 + nx * r1 * k / 7), math.floor(y1 + ny * r1 * k / 7))
                if p in shape: f.px[p] = 'u'
RING = ((0, -5, 2.4), (-2.5, -9.5, 3), (-8, -11, 3.1), (-12.5, -7.5, 2.9), (-13, -1.5, 2.6), (-9.5, 3.4, 2.2), (-4.5, 5, 1.8), (-1, 6.6, 1.4), (.5, 9.4, .9))
HEAD = ((-5, -4), (2, -5), (6, -3), (11, 1.5), (12.5, 4), (11, 6.5), (6, 6), (1, 5), (-4, 4))
def fleece(f, spine):
    q = spline(spine, 10); shape = tube(*spine); n = len(q)
    for i in range(3, n - 9, 4):
        (x0, y0, r), (x1, y1, _) = q[i], q[i + 1]; L = math.hypot(x1 - x0, y1 - y0) or 1; tx, ty = (x1 - x0) / L, (y1 - y0) / L
        nx, ny = -ty, tx; drop = 3.2 if i % 8 == 3 else 1.8
        shape |= poly((x0 + tx * 2.6 + nx * (r - 2), y0 + ty * 2.6 + ny * (r - 2)), (x0 - tx * 2.4 + nx * (r - 2), y0 - ty * 2.4 + ny * (r - 2)),
                      (x0 - tx * 1.2 + nx * (r + drop), y0 - ty * 1.2 + ny * (r + drop)))
    shape = {p for p in shape if p[1] < 0}
    f.solid(shape, *FLEECE, d=3, up=1)
    for i, s in ((7, -.35), (14, .1), (19, -.45), (25, .15), (30, -.3)):
        if i < n - 1:
            x, y, r = q[i]; x, y = math.floor(x), math.floor(y + s * r); f.mark({(x, y), (x + 1, y), (x + 2, y + 1), (x - 1, y + 1)}, 'u')
def ram(p, eye='W', nose=None):
    f = Fig(); h, t = (round(p['head'][0]), round(p['head'][1])), round(p['turn'] / 6) * 6
    for k in ('hf', 'ff'): leg(f, *p[k], True)
    for k in ('hn', 'fn'): leg(f, *p[k], False)
    b = p['body'][0]; f.part(tube((b[0] - b[2] + 1.5, b[1] - 1, 1.8), (b[0] - b[2] - .5, b[1] + 2.5, 1.3), smooth=False), 'w')
    fleece(f, p['body'])
    f.solid(poly(*HEAD, at=h, turn=t), *SKIN, d=2, up=1)
    horn(f, [(*on(h, t, x, y), r) for x, y, r in RING], 3.2)
    e = on(h, t, 4.6, -.4); e = (math.floor(e[0]), math.floor(e[1])); f.px[e] = eye; f.px[e[0] + 1, e[1]] = f.px[e[0], e[1] - 1] = f.px[e[0] - 1, e[1] - 1] = 'k'
    n = on(h, t, 11.2, 2.8); f.part({(math.floor(n[0]), math.floor(n[1])), (math.floor(n[0]), math.floor(n[1]) + 1)}, 'k', False)
    return f.cell()
L = lambda *a: list(a)
STAND = dict(body=L((5, -15, 6), (10, -14.5, 6), (16, -15, 6.6), (20, -18, 5)), head=(26, -20), turn=4,
             hf=L((8, -11), (9, -6), (9, -2)), ff=L((20, -11), (21, -6), (21, -2)), hn=L((3, -11), (1, -6), (3, -2)), fn=L((15, -11), (15, -6), (15, -2)))
WAIT = dict(body=L((5, -14.5, 6), (10, -14.5, 6), (15, -16, 6.6), (18, -21, 5)), head=(23, -26), turn=-14,
            hf=L((8, -11), (9, -6), (9, -2)), ff=L((15, -11), (14, -6), (14, -2)), hn=L((3, -11), (1, -6), (3, -2)), fn=L((19, -12), (25, -11), (24, -5)))
PAW = dict(WAIT, fn=L((19, -12), (22, -7), (17, -2)))
LOW = dict(body=L((5, -16, 6), (10, -15, 6), (16, -13.5, 6.6), (21, -14.5, 5)), head=(27, -14), turn=20,
           hf=L((8, -11), (9, -6), (8, -2)), ff=L((20, -9), (23, -6), (23, -2)), hn=L((3, -11), (0, -6), (1, -2)), fn=L((16, -9), (18, -6), (17, -2)))
REAR = dict(body=L((6, -13, 5.6), (7, -18, 5.6), (10, -25, 6.2), (13, -32, 4.6)), head=(20, -35), turn=14,
            hf=L((9, -10), (13, -6), (10, -2)), ff=L((15, -25), (24, -26), (25, -19)), hn=L((3, -10), (4, -6), (0, -2)), fn=L((13, -21), (21, -18), (19, -11)))
REACH = dict(body=L((3, -16, 5.4), (10, -16, 5.8), (17, -15, 6.4), (23, -15, 5)), head=(30, -14), turn=26,
             hf=L((3, -12), (-4, -9), (-9, -5)), ff=L((21, -10), (28, -8), (33, -5)), hn=L((4, -12), (-2, -7), (-6, -3)), fn=L((18, -10), (24, -6), (28, -3)))
GATHER = dict(body=L((5, -16, 5.8), (9, -18, 6), (15, -17, 6.4), (20, -16, 5)), head=(27, -15), turn=22,
              hf=L((8, -12), (14, -8), (15, -3)), ff=L((18, -11), (16, -6), (11, -4)), hn=L((6, -12), (10, -7), (11, -2)), fn=L((15, -11), (13, -6), (7, -3)))
CLASH = dict(body=L((3, -16, 5.4), (10, -15, 5.8), (18, -13, 6.4), (24, -12.5, 5)), head=(30, -11), turn=44,
             hf=L((3, -12), (-4, -8), (-10, -3)), ff=L((21, -9), (25, -6), (22, -2)), hn=L((4, -12), (-2, -6), (-7, -2)), fn=L((16, -9), (18, -5), (14, -2)))
FLUNG = dict(body=L((5, -11, 5.8), (6, -17, 5.8), (6, -24, 6.4), (6, -30, 4.8)), head=(9, -36), turn=-42,
             hf=L((8, -8), (15, -8), (18, -4)), ff=L((11, -24), (19, -28), (23, -24)), hn=L((6, -6), (12, -4), (15, -1.5)), fn=L((10, -20), (18, -21), (21, -16)))
SIT = dict(body=L((5, -7, 6), (7, -12, 6), (11, -18, 6), (15, -22, 4.8)), head=(21, -22), turn=26,
           hf=L((9, -6), (16, -7), (20, -2)), ff=L((15, -15), (21, -9), (25, -2)), hn=L((6, -5), (12, -4), (16, -1.5)), fn=L((13, -14), (14, -7), (11, -2)))
LIE = dict(body=L((5, -7, 6), (10, -7.5, 6.2), (15, -9, 6.4), (18, -14, 5)), head=(23, -18), turn=-8,
           hf=L((9, -5), (13, -3), (17, -1.5)), ff=L((18, -6), (23, -4), (19, -1.5)), hn=L((3, -5), (8, -3), (11, -1.5)), fn=L((15, -5), (22, -4), (27, -1.5)))
def walk(i, base=STAND, back=False, n=6, stride=3):       # diagonal pairs; i counts the frames of a step cycle
    p = dict(base); a = 2 * math.pi * (i % n) / n * (-1 if back else 1)
    for k, ph in (('hn', 0), ('ff', 0), ('hf', math.pi), ('fn', math.pi)):
        s, l = math.sin(a + ph) * stride, max(0, math.cos(a + ph)) * 2.6; h, m, c = base[k]
        p[k] = L(h, (m[0] + s * .5 + l * .3, m[1] - l * .5), (c[0] + s, c[1] - l))
    b = -1 if (i % n) % (n // 2) == 0 else 0; return shift(p, 0, b, ('body', 'head'))
RUN = [REACH, mix(REACH, GATHER, .5), GATHER, shift(mix(GATHER, REACH, .5), 0, -2, ('body', 'head', 'hn', 'hf', 'fn', 'ff'))]
def front(breath=0, tilt=0, eye='W'):
    f = Fig(); b = -breath
    for x in (-4, 4): f.solid(tube((x, -8, 2), (x, -2, 1.4), smooth=False), *SKIN, up=1); f.part({(x + i - 1, -1 - j) for i in (0, 1) for j in (0, 1)}, 'k', False)
    body = tube((1, -20 + b, 6), (0, -13 + b, 7.4)) | {q for k, x in enumerate((-5.5, -2, 2, 5.5)) for q in poly((x - 2.3, -9), (x + 2.3, -9), (x - .5, -3.5 - k % 2 * 1.5))}
    f.solid(body, *FLEECE, d=3, up=1); t = tilt
    f.solid(poly((-4, -23 + b), (4, -23 + b), (4.5, -17 + b), (2 + t, -7 + b), (-2 + t, -7 + b), (-4.5, -17 + b)), *SKIN, up=1)
    f.mark({(x + t, y + b) for x in (-1, 0) for y in range(-20, -11)}, 'o')
    for s in (-1, 1):
        horn(f, [(s * x + t * .5, y + b + s * t * .7, r) for x, y, r in ((2.6, -23, 2.2), (6.5, -27, 2.7), (11.5, -25, 2.8), (13.2, -18.5, 2.6), (10.5, -13, 2.1), (7.5, -11, 1.5), (9.5, -8.2, 1))], 3.2, (s, 0))
    y = -18 + b
    for x in (-4, 3): f.px[x, y] = eye
    for x in (-3, 2): f.px[x, y] = f.px[x, y - 1] = 'k'
    for x in (-4, 3): f.px[x, y - 1] = 'k'
    for x, y in ((-1, -9), (0, -9), (-1, -8), (0, -8)): f.px[x + t, y + b] = 'k'
    return f.cell()
