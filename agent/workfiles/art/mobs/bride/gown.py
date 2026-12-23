# gown.py: the bride as cloth and joints; the train is a chain that lies on the ground and is pulled along
import math, os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(os.path.dirname(D), 'headless'), os.path.dirname(D)]

from body import lay, limb, poly, joint, mix, Fig
from stage import *
M = cells(__file__)
CLOTH, SKIN = 'WWy', 'Wee'
class Train:                            # nodes in the world, each drawn along by the one before it
    def __init__(s, x, y, dir=-1, n=6, step=5.2): s.p = [(x + dir * step * i, y) for i in range(n)]; s.step = step
    def pull(s, x, y, pin=None):
        s.p[0] = (x, y)
        for i in range(1, len(s.p)):
            (ax, ay), (bx, by) = s.p[i - 1], s.p[i]; dx, dy = bx - ax, (by - ay) / 0.7; d = math.hypot(dx, dy) or 1
            if d > s.step: s.p[i] = (ax + dx / d * s.step, ay + dy / d * s.step * 0.7)
        if pin:                         # a foot on its end
            s.p[-1] = pin; n = len(s.p) - 1
            for i in range(1, n): s.p[i] = tuple(s.p[0][k] + (pin[k] - s.p[0][k]) * i / n for k in (0, 1))
    def cell(s, ox, oy, red=0, lift=0):
        wave = s.p[-1][0] * 0.16
        pts = [(x - ox, y - oy) for x, y in s.p]; path = [pts[0], *pts, pts[-1]]; mid = []
        for a, b, d, e in zip(path, path[1:], path[2:], path[3:]):
            for i in range(8):
                u = i / 8; mid.append(tuple(0.5 * (2 * b[k] + (d[k] - a[k]) * u + (2 * a[k] - 5 * b[k] + 4 * d[k] - e[k]) * u * u + (3 * b[k] - a[k] - 3 * d[k] + e[k]) * u ** 3) for k in (0, 1)))
        n = len(mid); edge = lambda i, q: at(i, q)
        def at(i, q):                   # q across the cloth, -1 to 1
            a, b = mid[max(0, i - 2)], mid[min(n - 1, i + 2)]; dx, dy = b[0] - a[0], (b[1] - a[1]) / 0.6; d = math.hypot(dx, dy) or 1
            t = i / (n - 1); w = 5.5 + 3.5 * t + (0.9 * math.sin(i * 0.42 + wave) if abs(q) > 0.7 else 0); rise = lift * math.sin(t * math.pi * 0.9)
            sag = 1.1 * t * math.sin(i * 0.2 + wave); return mid[i][0] - dy / d * w * q, mid[i][1] + dx / d * w * q * 0.6 - rise + sag
        px = {}
        for i in range(n):
            for q in range(-20, 21): x, y = at(i, q / 20); px[round(x), round(y)] = 'W'
        ex, ey = mid[-1][0] - mid[-4][0], (mid[-1][1] - mid[-4][1]) / 0.6; d = math.hypot(ex, ey) or 1
        for q in (-0.9, -0.5, 0.0, 0.5, 0.9):                                    # the lace: four lobes at its end
            x, y = at(n - 1, q); push = 4.2 - 4.4 * q * q
            for p in Fig().blob('W', x + ex / d * push, y + ey / d * push * 0.6, 2.1, 1.5).px: px[p] = 'W'
        for q, a, b in ((-0.5, 0.35, 0.93), (0.0, 0.12, 0.6), (0.5, 0.3, 0.93)):    # folds along it
            for i in range(int(a * n), int(b * n)): x, y = at(i, q); px[round(x), round(y)] = 'y'
        for q in range(-20, 21, 1):
            x, y = at(n - 1, q / 20); push = 2.4 - 3.4 * (q / 20) ** 2
            if abs(q) < 17 and q % 8 > 2: px[round(x + ex / d * push), round(y + ey / d * push * 0.6)] = 'y'
        x, y = at(int(n * 0.55), -0.1)
        for p in Fig().blob('u', x, y, 1.7, 1.1).px: px[p] = 'u'
        for (x, y) in list(px):
            if (x, y + 1) not in px and px[x, y] == 'W': px[x, y] = 'y'
        if red: px = {(x, y): ({'W': 'r', 'y': 'w', 'u': 'w'}[c] if x > pts[0][0] - red * 34 + 3 * math.sin(y * 1.7) or red >= 1 else c) for (x, y), c in px.items()}
        out = dict(px)
        for (x, y) in px:
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)): out.setdefault(q, 'n')
        return Cell(out)
def bouquet(px, x, y, m=1, tilt=0):     # dry flowers, brown stalks
    x, y = round(x), round(y)
    lay(px, limb(2.4, (x - m, y + 2), (x - 3 * m - tilt * m, y + 6)), 'uww')
    for i, (a, b, c) in enumerate(((-3, 0, 'sse'), (2, 1, 'WWs'), (0, -3, 'WWs'))):
        lay(px, {(x + a + i2, y + b + j) for i2, j in ((0, 0), (1, 0), (0, 1), (1, 1), (-1, 0), (0, -1), (1, -1), (2, 0))}, c); px[x + a, y + b] = 'u'
def knife(px, x, y, ang):
    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang)); q = lambda a, b: (x + c * a - s * b, y + s * a + c * b)
    lay(px, poly(q(1, -1.6), q(9, -1.6), q(14, 0.6), q(9, 1.4), q(1, 1.2)), 'Wyb'); lay(px, limb(2, q(-2, 0), q(1, 0)), 'www')
STAND = dict(hip=(0, -11), chest=(1, -16.5), head=(1.5, -18), hem=(8, -9), sway=0, hand=(7, -13), far=(8, -13), veil=(-9, -13), item='flowers', ang=0, face='right', bend=1)
def pose(**k): return {**STAND, **k}
def stain(px, level):                   # the blood climbs from the hem; level in px
    if level <= 0: return px
    return {(x, y): ({'W': 'r', 'y': 'w', 'b': 'w', 'u': 'w'}.get(c, c) if y > -level + 1.1 * math.sin(x * 0.55) + 0.7 * math.sin(x * 1.7) else c) for (x, y), c in px.items()}
def side(p, right=True, red=0):
    m = 1 if right else -1; f = lambda q: (q[0] * m, q[1]); px = {}; hip, ch, hd = p['hip'], p['chest'], p['head']
    P = lambda *q: poly(*[f(i) for i in q]); L = lambda w, *q: limb(w, *[f(i) for i in q]); a, b = p['hem']; sw = p['sway']
    skirt = P((hip[0] - 3, hip[1] - 1), (hip[0] + 3, hip[1] - 1), (hip[0] + 5, hip[1] + 4), (a - 1 + sw, -3), (a + sw, 0), (b + sw, 0), (b + 1 + sw, -5), (hip[0] - 7, hip[1] + 3), (hip[0] - 6, hip[1]))
    lay(px, skirt, CLOTH, (1, 1), (2, 1))
    for q in (L(1, (hip[0] - 2, hip[1] + 3), (b + 4 + sw, -2)) | L(1, (hip[0] + 1, hip[1] + 3), (1 + sw, -3)) | L(1, (hip[0] + 3, hip[1] + 5), (a - 3 + sw, -1))) & skirt: px[q] = 'y'
    for x in range(-24, 25):            # the torn, dirty hem
        for y in (0, 1):
            if (x, y) in skirt: px[x, y] = 'u' if (x + round(sw)) % 5 not in (1, 2) else 'y'
    for q in P((a - 4 + sw, -5), (a - 1 + sw, -5), (a - 2 + sw, -2), (a - 4 + sw, -2)) & skirt: px[q] = 'u'
    px = stain(px, red); e = joint((ch[0] + 1, ch[1] + 1), p['far'], 5, 6, 1)
    lay(px, L(2.6, (ch[0] + 1, ch[1] + 1), e, p['far']), 'yyb')
    if p['item'] == 'both': bouquet(px, p['far'][0] * m + m, p['far'][1], m, 1)
    lay(px, P((hip[0] - 2.6, hip[1] + 1), (hip[0] + 2.6, hip[1] + 1), (ch[0] + 4.4, ch[1] + 1), (ch[0] + 3, ch[1] - 2), (ch[0] - 3, ch[1] - 2), (ch[0] - 3.4, ch[1] + 1)), CLOTH)
    for q in L(1.2, (hip[0] - 2, hip[1]), (hip[0] + 2, hip[1])): px[q] = 'b'
    vx, vy = p['veil']; veil = P((hd[0] - 6, hd[1] - 8), (hd[0], hd[1] - 9), (hd[0] + 1, hd[1] + 1), ((hd[0] + vx) / 2 + 1, max(hd[1] + 3, vy - 1)), (vx + 1, vy + 1), (vx - 1, vy), ((hd[0] - 6 + vx) / 2 - 1, (hd[1] - 6 + vy) / 2))
    lay(px, veil, CLOTH, (1, 1), (2, 2))
    for q in L(1, (hd[0] - 4, hd[1] - 1), (vx + 2, vy - 1)) & veil: px[q] = 'y'
    h = M[p['face']] if right else M[p['face']].flip(); hx, hy = round(hd[0] * m), round(hd[1])
    mask = {(x + hx, y + hy): c for (x, y), c in h.px.items() if c != 'k' or (x, y) in FACE[p['face']][m]}
    for x, y in mask:
        for q in ((x + 1, y), (x, y + 1), (x, y - 1), (x - 1, y)):
            if q in px and q not in mask and q[1] > hy - 2 and q[0] * m > hx * m: px[q] = 'k'
    px.update(mask)
    if p['item'] == 'flowers': bouquet(px, p['hand'][0] * m + m, p['hand'][1] - 1, m)
    e = joint((ch[0], ch[1] + 1), p['hand'], 8, 9, p['bend'])
    if p['item'] in ('knife', 'both'): knife(px, *f(p['hand']), p['ang'] if right else 180 - p['ang'])
    lay(px, L(3, (ch[0], ch[1] + 1), e, p['hand']), CLOTH); lay(px, set(Fig().blob('k', *f(p['hand']), 1.5).px), SKIN)
    return Cell(ink(stain({q: c for q, c in px.items() if q[1] < 2}, red if red > 14 else 0)))
def rows(name):                         # the k px that were drawn, not laid as ink
    own, take, i = {}, False, 0
    for l in open(f'{D}/cells_head.txt'):
        l = l.split('#')[0].split()
        if l[:1] == ['cell']: take, i = l[1] == name, 0
        elif l and take: own.update({(x - 6, i - 11): 1 for x, c in enumerate(l[0]) if c == 'k'}); i += 1
    return own
FACE = {n: {1: set(rows(n)), -1: {(-x, y) for x, y in rows(n)}} for n in M}
def taut(pin, red=0, end=-6):           # the train pulled straight, off the ground at her waist, flat under his feet; pin: his feet, from hers
    px = {}; x0 = pin - 7; m = lay(px, poly((-3, -11), (pin + 9, -6), (pin + 3, -5), (x0 + 1, -5), (x0 - 1, -3), (x0, -1), (x0 - 1, 1), (x0 + 2, 3), (pin + 6, 3), (-8, 0), (-3, 0)), CLOTH, (1, 1), (0, 2)) or set(px)
    for q in (limb(1, (-6, -8), (pin + 5, -3)) | limb(1, (-7, -5), (pin + 8, -1)) | limb(1, (-9, -3), (pin + 12, 1)) | limb(1, (pin + 1, -3), (x0 + 2, -3)) | limb(1, (pin - 1, 0), (x0 + 2, 1))) & m: px[q] = 'y'
    for q in limb(1.6, (pin + 14, -3), (pin + 15, -3)): px[q] = 'u'
    return px if not red else {(x, y): {'W': 'r', 'y': 'w', 'u': 'w'}[c] if x > -4 - red + 2 * math.sin(y * 1.7) else c for (x, y), c in px.items()}
def bent(p, pin, red=0):                # one body bent back over the taut train, her weight hangs in it
    px = dict(taut(pin, max(0, red - 6))); a, b, hd = p['hip'], p['chest'], p['head']; tip = p['veil']
    skirt = poly((a[0] - 3, a[1] - 1), (a[0] + 3, a[1] - 1), (a[0] + 7, a[1] + 5), (13, -2), (12, 0), (-5, 0), (-6, -3), (a[0] - 6, a[1] + 4)); body = {}
    lay(body, skirt, CLOTH, (1, 1), (2, 1))
    for q in (limb(1, (a[0] - 1, a[1] + 2), (0, -1)) | limb(1, (a[0] + 2, a[1] + 3), (5, -1)) | limb(1, (a[0] + 4, a[1] + 4), (10, -2))) & skirt: body[q] = 'y'
    for x in range(-6, 14):
        if (x, 0) in skirt: body[x, 0] = 'u' if x % 5 not in (1, 2) else 'y'
    body = stain(body, red)
    px.update(body)
    e = joint((b[0] + 1, b[1] + 1), p['far'], 5, 6, 1); lay(px, limb(2.8, (b[0] + 1, b[1] + 1), e, p['far']), 'yyb'); bouquet(px, p['far'][0] + 1, p['far'][1], 1, 1)
    lay(px, poly((a[0] - 3, a[1] + 1), (a[0] + 3, a[1] + 1), (b[0] + 5, b[1]), (b[0] + 2.5, b[1] - 3), (b[0] - 3, b[1] - 1), (b[0] - 4, b[1] + 2)), CLOTH)
    for q in limb(1.2, (a[0] - 3, a[1]), (a[0] + 3, a[1])): px[q] = 'b'
    veil = poly((hd[0] - 6, hd[1] - 7), (hd[0] - 1, hd[1] - 9), (hd[0] + 3, hd[1]), (b[0] - 1, b[1] + 4), (tip[0] + 5, tip[1]), (tip[0], tip[1] + 1), (tip[0] - 2, tip[1] - 2), (hd[0] - 7, hd[1] - 1)); lay(px, veil, CLOTH, (1, 1), (2, 2))
    for q in (limb(1, (hd[0] - 3, hd[1]), (tip[0] + 2, tip[1] - 1)) | limb(1, (hd[0], hd[1] + 1), (tip[0] + 5, tip[1] - 2))) & veil: px[q] = 'y'
    hx, hy = round(hd[0]), round(hd[1]); mask = {(x + hx, y + hy): c for (x, y), c in M['back'].px.items() if c != 'k' or (x, y) in FACE['back'][1]}
    for x, y in mask:
        for q in ((x + 1, y), (x, y + 1), (x, y - 1)):
            if q in px and q not in mask and q[0] > hx - 1: px[q] = 'k'
    px.update(mask)
    knife(px, *p['hand'], p['ang']); e = joint((b[0], b[1] + 1), p['hand'], 8, 9, p['bend'])
    lay(px, limb(3.2, (b[0], b[1] + 1), e, p['hand']), CLOTH); lay(px, set(Fig().blob('k', *p['hand'], 1.5).px), SKIN)
    return Cell(ink(px))
def under(lo, hi):                      # her shadow, laid before the train so it never falls on it
    return Cell({(x, y): 'g' for y, i in ((-1, 1), (0, 0), (1, 1), (2, 3)) for x in range(lo + i, hi + 1 - i)})
def her(s, cell, x, y, train=None, dy=-1, lo=-10, hi=11):
    s.flat(under(lo, hi), x, y)
    if train: s.flat(train, x, y + dy)
    s.put(cell, x, y, shadow=False)
def front(b=0, sway=0, red=0, veil=0):
    px = {}; skirt = poly((-3, -12), (3, -12), (6, -8), (9 + sway, -3), (10 + sway, 0), (-10 + sway, 0), (-9 + sway, -3), (-6, -8))
    lay(px, skirt, CLOTH, (1, 1), (2, 1))
    for q in (limb(1, (-2, -9), (-5 + sway, -2)) | limb(1, (1, -8), (1 + sway, -2)) | limb(1, (4, -8), (6 + sway, -2))) & skirt: px[q] = 'y'
    for x in range(-14, 15):
        for y in (0, 1):
            if (x, y) in skirt: px[x, y] = 'u' if (x + round(sway)) % 5 not in (1, 2) else 'y'
    for q in poly((-7 + sway, -5), (-4 + sway, -5), (-4 + sway, -2), (-6 + sway, -2)): px[q] = 'u'
    lay(px, poly((-3, -11), (3, -11), (5, -17 - b), (-5, -17 - b)), CLOTH)
    lay(px, poly((-6, -24 - b), (-3, -18 - b), (-5, -14 - b), (-9 + veil, -13 - b), (-7, -20 - b)), CLOTH); lay(px, poly((6, -24 - b), (3, -18 - b), (5, -14 - b), (9 + veil, -13 - b), (7, -20 - b)), 'yyb')
    h = M['down']; mask = {(x, y - 17 - b): c for (x, y), c in h.px.items() if c != 'k' or (x, y) in FACE['down'][1]}
    for x, y in mask:
        if (x, y + 1) in px and (x, y + 1) not in mask: px[x, y + 1] = 'k'
    px.update(mask)
    lay(px, limb(2.6, (-5, -15 - b), (-5, -12 - b), (-1, -10 - b)), CLOTH); lay(px, limb(2.6, (5, -15 - b), (5, -12 - b), (1, -10 - b)), 'WyB'.lower().replace('w', 'W'))
    bouquet(px, 0, -13 - b)
    return Cell(ink(stain({q: c for q, c in px.items() if q[1] < 2}, red)))
