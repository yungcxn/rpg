import math
from __main__ import HB, L, F, Z, rel, lag, add, neg
LIGHT = {'1': 'ssssWWss'}
def spline(pts, n=160):
    out = []; P = [pts[0]] + pts + [pts[-1]]
    for k in range(1, len(P) - 2):
        a, b, c, d = P[k - 1:k + 3]
        for j in range(n // (len(pts) - 1)):
            t = j / (n // (len(pts) - 1))
            out.append(tuple(.5 * (2 * b[m] + (c[m] - a[m]) * t + (2 * a[m] - 5 * b[m] + 4 * c[m] - d[m]) * t * t + (3 * b[m] - a[m] - 3 * c[m] + d[m]) * t ** 3) for m in (0, 1)))
    return out + [pts[-1]]
SHADE = {'b': ('y', 'b', 'n'), 'w': ('w', 'w', 'k'), 'r': ('r', 'r', 'w'), 'o': ('o', 'o', 'u'), 's': ('s', 's', 's'), 'O': ('o', 'o', 'o')}
def rope(pts, w0, w1, cols, band=6, skew=.8, amp=1.2, phase=0, start=0):
    """a wound cloth along pts, w0 to w1 thick; cols: a colour a turn; ink at each turn"""
    frames = []
    for i in range(8):
        P = spline(pts); n = len(P); q = []; ln = 0
        for j, (x, y) in enumerate(P):
            t = j / (n - 1); a = amp * t * math.sin(2 * math.pi * (i / 8 - t * .8 + phase))
            q.append((x + a * .5, y + a))
        cum = [0]
        for a, b in zip(q, q[1:]): cum.append(cum[-1] + math.dist(a, b))
        px = {}
        for y in range(8, 47):
            for x in range(2, 62):
                d, j = min((math.dist((x, y), p), j) for j, p in enumerate(q))
                t = j / (n - 1); half = (w0 + (w1 - w0) * t) / 2
                if d > half or (j in (0, n - 1) and d > half * .5): continue
                a, b = q[max(j - 2, 0)], q[min(j + 2, n - 1)]; tx, ty = b[0] - a[0], b[1] - a[1]; m = math.hypot(tx, ty) or 1
                o = ((x - q[j][0]) * ty - (y - q[j][1]) * tx) / m            # px off the middle, to the rope's one side
                s = (cum[j] + skew * o + start) / band; c = cols[min(max(int(s), 0), len(cols) - 1)]
                lit = ((x - q[j][0]) * -.6 + (y - q[j][1]) * -.8) / half      # light from the upper left
                px[x, y] = 'k' if (s % 1) * band < 1 and s > .2 else SHADE[c][0 if lit > .45 else 1 if lit > -.45 else 2]
        frames.append(px)
    return frames
def layer(fr, dy=Z):
    ls = []
    for i in range(8):
        g = [['.'] * 64 for _ in range(48)]
        for (x, y), c in fr[i].items(): g[y][x] = c
        ls.append(g)
    return dict(x=0, y=0, frames=ls, rows=[], dx=Z, dy=dy, rsh=None, csh=None)
HEAD = '''
..sssssooo..
.sssssssooo.
.ssssssssoou
kkkssssskkku
skkkkskkkkou
skk1ksk1kkou
sskkssskkoou
.ssssssssoou
..skkkkkkou.
.kksskskskku
.ksssssssoku
..ssssssou..
'''
HEAD_R = '''
...oosssss..
..uoossssss.
.uuoosssssss
.uuooskkssss
.uuooskkkkks
.uuooskkk1ks
.uuoosskkkss
.uuuoossssss
..uuoosskkkk
..uuooskksks
..uuookssss.
...uuuooss..
'''
SCARF = '''
...rrrrrrrrrrr....
.orrrrrrrrrrrrrw..
orrrrwrrrrrrwrrrww
orrrrrwrrrrwrrrwww
rrrrrrrwrrwrrrwwww
.wrrrrrwwwwrrwwww.
..kkwwwwwwwwwwkk..
'''
import functools
from paint import fr
F = [0, 0, -1, -1, -1, 0, 0, 0]; HB = [0, 0, 0, -1, -1, -1, 0, 0]
C = {}
def tail(key, *a, **k):
    if key not in C: C[key] = rope(*a, **k)
    return C[key]
OR = ('s', 'o', 'u'); SA = ('s', 's', 'o'); RD = ('r', 'r', 'w')
def rag(lst, end=None, w=(4, 5, 4), fk=3, amp=1.8):
    def f(c, i):
        for k, (t, ph, *p) in enumerate(lst):
            e = 2 * math.pi * (i / 8 - .8) if end else 0; ox, oy = (1.6 * math.sin(e) * .5, 1.6 * math.sin(e)) if end else (0, 0)
            c.rib([(x + ox, y + oy + F[i]) for x, y in p], w, t, amp=amp, i=i, phase=ph, fork=fk)
    return fr(f)
def draw(face, lv):
    ls = []; d = face == 'down'
    if d: P = [(32, 23), (35, 28), (32, 33.4), (24, 34), (15, 30)]
    else: P = [(36, 23), (35, 28), (30, 32.6), (21, 32.4), (14, 27)]
    A = dict(amp=1.6, skew=1.1)
    sh = lambda dy: [(x + (.8 if d else .4) * dy * (1 - k / 4) , y + dy * min(1, k / 1.5)) for k, (x, y) in enumerate(P)]
    ex, ey = P[-1]
    if lv == 1: ls += rag([(RD, .3, (ex + 3, ey), (ex - 2, ey - 2), (ex - 4, ey - 5))], True, (5, 5, 1.4), 0)
    if lv == 2: ls += rag([(OR, .3, (ex + 3, ey), (ex - 2, ey - 2), (ex - 7, ey - 7))], True, (5, 6, 1.6), 0)
    if lv == 3: ls += rag([(OR, .15, (ex + 4, ey + 3), (ex - 2, ey + 3), (ex - 9, ey + 6)), (RD, .3, (ex + 3, ey - 1), (ex, ey - 4), (ex - 2, ey - 12)), (SA, .2, (ex + 4, ey + 1), (ex - 3, ey - 1), (ex - 10, ey - 4))], True, (4.2, 4.4, 1.4), 0)
    if lv > 1: ls.append(layer(tail(face + 'b' + str(lv), sh(2.3), 11.6 if lv < 3 else 10.6, 5.6, 'O' * 20, band=99, **A), F))
    ls.append(layer(tail(face + 'a' + str(lv), P, *((13.2, 6.8) if lv == 1 else (12.4, 6.4) if lv < 3 else (11.2, 5.4)), 'rwrwrwr', band=8, **A), F))
    ls.append(L(23, 20, SCARF, dy=F) if d else L(27, 20, SCARF, dy=F))
    cone = [(32, 14), (34, 11), (40, 9.6), (47, 13)] if d else [(36, 14), (32, 11), (26, 10), (19, 14)]
    def f(c, i):
        q = [(x, y + HB[i]) for x, y in cone]
        c.rib(q, (10, 8, 5, 2), ('s', 'o', 'u') if d else ('s', 'o', 'u'), amp=.9, i=i, phase=.3)
        c.put(26 if d else 29, 10 + HB[i], HEAD if d else HEAD_R)
    ls += fr(f)
    return ls
