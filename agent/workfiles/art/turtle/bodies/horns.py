# horns.py [sets]: r9, "Sheds His Skin" to the px, only his thorns and horns are new: eight ways they grow with the level.
import math, os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D)
import turtle as base
from turtle import SPEC, ROADS, Fig, D8, BEAT, glyph
LX, LY = -.59, -.81
TONES = {1: 'ouw', 2: 'eip', 3: 'Wei'}
def curve(pts, n=48):  # a smooth line through the points
    p = [pts[0], *pts, pts[-1]]; o = []; m = len(pts) - 1
    for k in range(n + 1):
        s = min(k / n * m, m - 1e-6); i = int(s); t = s - i; a, b, c, d = p[i:i + 4]
        o.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    return o
def horn(pts, w, root=.3):  # w: half its width at the root; dark at the root, brightest at the tip, lit from the upper left
    c = curve(pts); n = len(c) - 1; o = {}; R = int(w) + 2
    xs, ys = [q[0] for q in c], [q[1] for q in c]
    for y in range(int(min(ys)) - R, int(max(ys)) + R + 1):
        for x in range(int(min(xs)) - R, int(max(xs)) + R + 1):
            best = None
            for i, (a, b) in enumerate(c):
                r = max(.62, w * (1 - i / n) ** .8); d = math.hypot(x - a, y - b)
                if d <= r and (best is None or d / r < best[0]): best = d / r, i, (x - a) / r, (y - b) / r
            if best:
                _, i, u, v = best; k = i / n; s = u * LX + v * LY
                o[x, y] = 'V' if k < root and s < .35 or s < -.55 and k < .8 else 'T' if s > .2 or k > .72 else 'U'
    return o
mir = lambda pts: [(63 - x, y) for x, y in pts]
def lay(f, pts, w, dy, both=False, **k):
    f.put(horn(pts, w, **k), dy=dy, keep=True)
    if both: f.put(horn(mir(pts), w, **k), dy=dy, keep=True)
def rim(P, face, a, inset=.8):  # a point on the shell's edge and the way out of it; a: degrees from the top, facing right towards the back
    r = math.radians(a)
    if face == 'down': cx, cy, rx, ry = P['shell']; return cx - rx * inset * math.sin(r), cy - ry * inset * math.cos(r), -math.sin(r), -math.cos(r)
    cx, cy, rx, ry, tilt = P['shell']; t = math.radians(tilt); x, y = -rx * inset * math.sin(r), -ry * inset * math.cos(r)
    x, y = x * math.cos(t) - y * math.sin(t), x * math.sin(t) + y * math.cos(t); q = math.radians(a - tilt); return cx + x, cy + y, -math.sin(q), -math.cos(q)
def thorns(f, P, face, rows, dy):  # rows: (degrees, length, half width, bend: over 0 the tip hangs down and back)
    for a, n, w, bend in rows:
        x, y, u, v = rim(P, face, a); n += 2; s = -1
        if w < 0:  # a tooth: three corners, half lit
            for m in (0, 1) if face == 'down' and a > 0 else (0,):
                p = [(x - v * w, y + u * w), (x + u * n, y + v * n), (x + v * w, y - u * w)]; p = mir(p) if m else p; ax, ay = ((63 - x) if m else x), y; g = {}
                for Y in range(int(min(q[1] for q in p)) - 1, int(max(q[1] for q in p)) + 2):
                    for X in range(int(min(q[0] for q in p)) - 1, int(max(q[0] for q in p)) + 2):
                        if base.inside(p, X + .01, Y + .01):
                            U = -u if m else u; k = ((X - ax) * U + (Y - ay) * v) / n; b = (-(X - ax) * v + (Y - ay) * U) * (-1 if -v * LX + U * LY < 0 else 1); g[X, Y] = 'T' if k > .72 or b > .4 and k > .34 else 'V' if k < .45 or b < -1 else 'U'
                f.put(g, dy=dy, keep=True)
            continue
        px, py = -v * s, u * s; m = (x + u * n * .55 - px * bend * .25, y + v * n * .55 - py * bend * .25); e = (x + u * n + px * bend, y + v * n + py * bend)
        lay(f, [(x, y), m, e], w, dy, face == 'down' and a > 0)
ROW = {1: [(38, 1.4, 1.5, 0), (76, 1.4, 1.5, 0)], 2: [(30, 3, 1.8, .6), (62, 3.4, 1.8, .8), (94, 3, 1.7, .8)], 3: [(28, 4.6, 2.1, 1), (58, 5.2, 2.2, 1.2), (90, 4.6, 2, 1.2)]}
ROW_R = {1: [(20, 1.4, 1.5, 0), (62, 1.4, 1.5, 0), (104, 1.4, 1.4, 0)], 2: [(14, 3, 1.8, .6), (48, 3.4, 1.8, .8), (82, 3.4, 1.8, .8), (116, 2.6, 1.6, .6)], 3: [(8, 4.6, 2.1, 1), (42, 5.4, 2.2, 1.2), (76, 5.4, 2.2, 1.2), (110, 4.2, 1.9, 1)]}
plain = lambda face, L: (ROW if face == 'down' else ROW_R)[L]
# the crown of his head: facing down x 27 (his temple), y; facing right the back of the crown
TOP = {1: 19, 2: 17, 3: 15}
SETS = {}
def of(name): return lambda g: SETS.setdefault(name, g)
# a set: (face, level) -> back thorns, [(pts, w, both)] behind the head, the same before the head, the same on the arms
@of('a')
def rose(face, L):
    n, w, b = {1: (2, 2, .8), 2: (4.4, 2.6, 2.4), 3: (7.4, 3.2, 4)}[L]; A = (54, 92) if face == 'down' else (4, 42, 80, 116)
    y = TOP[L]; h = {1: [], 2: [([(28, y + 3), (25.6, y), (24.6, y - 3)], 1.8, 1)], 3: [([(28, y + 3), (24.8, y - 1), (24.4, y - 7)], 2.5, 1)]}[L]
    if face == 'right': h = {1: [], 2: [([(34, y + 2), (31.4, y - 1), (31.6, y - 4)], 1.8, 0)], 3: [([(35.4, y + 2), (32, y - 2), (32.6, y - 7)], 2.4, 0)]}[L]
    return [(a, n, w, b) for a in A], h, [], []
@of('b')
def bull(face, L):
    y = TOP[L]
    if face == 'down': h = {1: [([(28, y + 3), (24, y + 2.4), (22.6, y - .4)], 1.7, 1)], 2: [([(28, y + 3.4), (21.6, y + 2.4), (18.6, y - 4)], 2.4, 1)], 3: [([(28.4, y + 3.6), (20, y + 3), (15.4, y - 2), (16.6, y - 9)], 3.1, 1)]}[L]
    else: h = {1: [([(34, y + 3), (35, y), (37, y - 1.4)], 1.6, 0)], 2: [([(34, y + 3), (35, y - 2), (40, y - 5)], 2.2, 0)], 3: [([(34.6, y + 4), (34, y - 2), (38, y - 6), (45, y - 7)], 3, 0)]}[L]
    return (plain(face, L), h, [], []) if face == 'down' else (plain(face, L), [], h, [])
@of('c')
def ram(face, L):
    y = TOP[L]
    if face == 'down': h = {1: [([(28.4, y + 2.4), (24.6, y + 1.4), (23.4, y + 4.4)], 1.7, 1)], 2: [([(28.6, y + 2), (23.4, y), (20.6, y + 5), (22.6, y + 8)], 2.3, 1)], 3: [([(28.8, y + 2), (22.4, y - 1.4), (17.4, y + 3), (18.2, y + 10), (22.6, y + 10.4)], 2.8, 1)]}[L]
    else: h = {1: [([(35, y + 1.6), (32.4, y + 2), (32.4, y + 4.4)], 1.5, 0)], 2: [([(37, y + 1), (32, y), (30, y + 5), (33.4, y + 7.6)], 2.1, 0)], 3: [([(39, y + .6), (32.6, y - 2), (28.4, y + 3.4), (30.4, y + 9.6), (35.4, y + 8.6), (35, y + 5)], 2.7, 0)]}[L]
    return (plain(face, L)[:1], h, [], []) if face == 'down' else (plain(face, L), [], h, [])
@of('d')
def comb(face, L):
    y = TOP[L]; n, w = {1: (2, 1.7), 2: (5, 2), 3: (9, 2.4)}[L]
    if face == 'down': return [(a, n * k, w * j, 0) for a, k, j in ((66, .45, .8), (44, .7, .9), (22, .9, 1))], [([(31.5, y + 2), (31.5, y - n * .5), (31.5, y - n)], w, 0)], [], []
    head = [([(x, y + 2 + d), (x - 1.4, y - n * k * .5 + d), (x - 4.4 * (L > 1), y - n * k + d)], w * j, 0) for x, k, j, d in ((39, .35, .7, .6), (35, .62, .9, 0))]
    return [(a, n * k, w, .8 * L) for a, k in ((-8, .95), (22, 1), (52, .8), (80, .55), (106, .4))], head, [], []
@of('e')
def saw(face, L):  # the alligator snapper's back: broad teeth of the shell itself
    n, w = {1: (2.4, 2.6), 2: (5, 3.6), 3: (8.4, 4.6)}[L]
    return [(a, n * k, -w * k ** .5, 0) for a, k in (((0, .9), (34, 1), (66, .9), (94, .6)) if face == 'down' else ((-4, .7), (28, 1), (62, 1), (94, .8), (120, .5)))], [], [], []
@of('f')
def arms(face, L):
    y = TOP[L]; r, h, _, _ = rose(face, L); P = SPEC['d', face, L]['arm']; n, w = {1: (2, 1.5), 2: (4.4, 2.1), 3: (7, 2.7)}[L]
    (sx, sy, sr), (ex, ey, er), (hx, hy, hr) = P
    if face == 'down': g = [([(sx - 1, sy), (sx - 2 - n * .5, sy - n * .7), (sx - 1.4 - n * .5, sy - 1 - n * 1.25)], w, 1), ([(ex - 1, ey + .6), (ex - 2 - n * .3, ey), (ex - 2.2 - n * .45, ey - n * .5)], w * .75, 1)]
    else: g = [([(sx, sy + .6), (sx - 1 - n * .4, sy - n * .6), (sx - .6 - n * .4, sy - 1 - n * 1.3)], w, 0), ([(ex - .6, ey + 1), (ex - 1.4 - n * .4, ey + 2), (ex - 2 - n * .6, ey + 1)], w * .8, 0)]
    return plain(face, L)[1:] if L > 1 else plain(face, L), [], [], g
@of('g')
def quills(face, L):
    n, w = {1: (2.6, 1.1), 2: (6.4, 1.35), 3: (11, 1.6)}[L]
    if face == 'down': return [(a, n * k, w, -.12 * n * (a / 60)) for a, k in ((100, .55), (80, .75), (60, .9), (40, 1), (20, 1), (0, .95))], [], [], []
    return [(a, n * k, w, .1 * n) for a, k in ((118, .5), (98, .72), (78, .88), (58, 1), (38, 1), (18, .9), (-2, .75))], [], [], []
@of('h')
def rhino(face, L):
    y = TOP[L]
    if face == 'down': h = {1: [([(31.5, y + 6), (31.5, y + 4.4), (31.5, y + 3)], 1.5, 0)], 2: [([(31.5, y + 5), (31.5, y + 2), (31.5, y - 2)], 1.8, 0)], 3: [([(31.5, y + 5), (31.5, y + 1), (31.5, y - 7)], 2.3, 0)]}[L]
    else: h = {1: [([(41, y + 5), (42.6, y + 3), (43.4, y + 1.4)], 1.6, 0)], 2: [([(41.4, y + 4.6), (44.4, y + 1.6), (44.8, y - 3)], 2.1, 0)], 3: [([(38, y + 2), (39.4, y - 2), (39, y - 5)], 1.8, 0), ([(42.4, y + 5), (47, y + 1), (47.6, y - 7)], 2.6, 0)]}[L]
    return plain(face, L), [], h, []
def draw(s, face, L, i):
    P = dict(SPEC['d', face, L]); back, behind, before, arm = SETS[s](face, L)
    base.shellthorns = base.shellthorns_s = lambda f, sh, th, dy: thorns(f, P, face, back, dy)
    base.horn_pair = base.thorn = lambda f, pts, w, both, dy=0: lay(f, pts, w, dy, both)
    last = P.get('last', lambda *a: 0); P |= dict(th=[], horn=behind, body=arm)
    def after(f, c, h, r):
        last(f, c, h, r)
        for pts, w, both in before: lay(f, pts, w, h, both)
    P['last'] = after; f = Fig(); c, h, r, t = (D8(*BEAT['d'][k])[i] for k in ('chest', 'head', 'arm', 'tail'))
    base.front(f, P, c, h, r) if face == 'down' else base.side(f, P, c, h, r, t)
    return f.rows({k: v if len(v) == 8 else v * 8 for k, v in (ROADS['d'][L] | dict(zip('TUV', TONES[L]))).items()}, i)
if __name__ == '__main__':
    for s in sys.argv[1] if len(sys.argv) > 1 else SETS:
        for face in ('down', 'right'):
            for L in (1, 2, 3): glyph.save([draw(s, face, L, i) for i in range(8)], 'r9_turtle', f'{s}_{face}_{L}')
