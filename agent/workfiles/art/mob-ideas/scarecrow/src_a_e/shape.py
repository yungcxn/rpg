# shape.py: one frame as layers. a shape is {(x, y): letter}; put() lays its ink first, then its px.
import math
import numpy as np
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
YY, XX = np.mgrid[0:48, 0:64].astype(float)
def rag(x0, y0, x1, y1, w0, w1, tones, end='flat', bend=0, tip=None, cut=(.36, .72)):
    """a bar of cloth or straw from (x0,y0) to (x1,y1), widths w0 w1, tones light mid dark over its width;
    end flat | slant (longer on the light side) | back (on the dark side) | point | fish; tip (tones, px)"""
    x0 += .001; L = math.hypot(x1 - x0, y1 - y0); nx, ny = -(y1 - y0) / L, (x1 - x0) / L
    cx, cy = (x0 + x1) / 2 + nx * bend * 2, (y0 + y1) / 2 + ny * bend * 2
    t = np.linspace(0, 1, 60); a, b, c = (1 - t) ** 2, 2 * t * (1 - t), t * t
    X, Y = a * x0 + b * cx + c * x1, a * y0 + b * cy + c * y1
    dx, dy = 2 * (1 - t) * (cx - x0) + 2 * t * (x1 - cx), 2 * (1 - t) * (cy - y0) + 2 * t * (y1 - cy)
    m = np.hypot(dx, dy); ux, uy = dx / m, dy / m
    d2 = (XX[..., None] - X) ** 2 + (YY[..., None] - Y) ** 2; j = d2.argmin(-1)
    rx, ry = XX - X[j], YY - Y[j]; NX, NY, UX, UY = -uy[j], ux[j], ux[j], uy[j]
    d = rx * NX + ry * NY; al = rx * UX + ry * UY; T = t[j]
    lit = np.where(NX * -.8 + NY * -1 > 0, d, -d); left = (1 - T) * L - al; h = (w0 + (w1 - w0) * T) / 2
    if end == 'point': h = np.where(left < w1 * 1.5, np.minimum(h, .35 + np.maximum(left, 0) / 2.8), h)
    over = {'slant': -lit * .8 + .4, 'back': lit * .8 + .4, 'fish': (w1 / 2 - np.abs(d)) * 1.3 - .3}.get(end, np.zeros_like(d) - .5)
    ok = (np.abs(d) <= h) & (left >= over) & ~((T == 0) & (al < -.5))
    f = np.where(h > 0, (h - lit) / (2 * np.maximum(h, .01)), 0); g = {}
    for y, x in zip(*np.nonzero(ok)):
        tn = tip[0] if tip and left[y, x] - max(over[y, x], 0) < tip[1] else tones
        g[int(x), int(y)] = tn[0] if f[y, x] < cut[0] else tn[1] if f[y, x] < cut[1] else tn[-1]
    return g
def curve(pts, n=8):
    """a closed line through pts; a point with a third value is a corner"""
    out = []; P = [(p[0], p[1]) for p in pts]; C = [len(p) > 2 for p in pts]; k = len(P)
    for i in range(k):
        p0, p1, p2, p3 = P[i - 1], P[i], P[(i + 1) % k], P[(i + 2) % k]
        m1 = (0, 0) if C[i] else ((p2[0] - p0[0]) / 2, (p2[1] - p0[1]) / 2)
        m2 = (0, 0) if C[(i + 1) % k] else ((p3[0] - p1[0]) / 2, (p3[1] - p1[1]) / 2)
        for j in range(n):
            t = j / n; a, b, c, d = 2 * t ** 3 - 3 * t * t + 1, t ** 3 - 2 * t * t + t, -2 * t ** 3 + 3 * t * t, t ** 3 - t * t
            out.append(tuple(a * p1[q] + b * m1[q] + c * p2[q] + d * m2[q] for q in (0, 1)))
    return out
def blob(pts, tones, lit=1, dark=2, smooth=True):
    """a filled outline: light where the upper left edge is lit px away, dark where the lower right one is dark px away"""
    P = curve(pts) if smooth else [(p[0], p[1]) for p in pts]; m = np.zeros((48, 64), bool)
    for (x0, y0), (x1, y1) in zip(P, P[1:] + P[:1]):
        if y0 == y1: continue
        m ^= ((y0 > YY) != (y1 > YY)) & (XX < (x1 - x0) * (YY - y0) / (y1 - y0) + x0)
    q = {(int(x), int(y)) for y, x in zip(*np.nonzero(m))}
    return {(x, y): tones[0] if any((x - i, y - i) not in q for i in range(1, lit + 1)) else
            tones[2] if any((x + i, y + i // 2) not in q for i in range(1, dark + 1)) else tones[1] for x, y in q}
def rows(x, y, r, flip=False):
    r = r.split() if isinstance(r, str) else r
    return {(x + i, y + j): c for j, l in enumerate(r) for i, c in enumerate(l[::-1] if flip else l) if c != '.'}
def line(pts, c='k'):
    g = {}
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(int(n) + 1): g[round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)] = c
    return g
def swap(g, a, b): t = str.maketrans(a, b); return {q: c.translate(t) for q, c in g.items()}
class Frame:
    def __init__(s): s.p = {}
    def put(s, *shapes, at=(0, 0), ink=True, only=False):
        """shapes laid as one piece; only: just on px that are drawn already"""
        g = {}
        for h in shapes: g.update(h)
        g = {(x + at[0], y + at[1]): c for (x, y), c in g.items()}
        if only: g = {q: c for q, c in g.items() if q in s.p}
        elif ink:
            for x, y in g:
                for a, b in N4:
                    if (x + a, y + b) not in g: s.p[x + a, y + b] = 'k'
        s.p.update(g); return s
    def each(s, *shapes, at=(0, 0)):
        """shapes laid one over the other, each with its own ink"""
        for h in shapes: s.put(h, at=at)
        return s
    def done(s, keep=()):
        p = {q: c for q, c in s.p.items() if 0 < q[0] < 63 and 0 < q[1] < 47}
        for (x, y), c in list(p.items()):
            if c != 'k':
                for a, b in N4: p.setdefault((x + a, y + b), 'k')
        seen = set()
        for y in range(48):  # holes of 3 px or less are ink
            for x in range(64):
                if (x, y) in p or (x, y) in seen: continue
                q = [(x, y)]; seen.add((x, y))
                for a, b in q:
                    for d, e in N4:
                        c = (a + d, b + e)
                        if 0 <= c[0] < 64 and 0 <= c[1] < 48 and c not in seen and c not in p: seen.add(c); q.append(c)
                if len(q) <= 3:
                    for c in q: p[c] = 'k'
        for q, c in list(p.items()):  # a px that touches none of its colour takes its neighbours'
            if c == 'k' or q in keep: continue
            near = [p.get((q[0] + a, q[1] + b)) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b]
            if c in near: continue
            t = [n for n in near if n and n != 'k']; p[q] = max(set(t), key=lambda n: (t.count(n), n)) if t else 'k'
        s.p = p; return s
def coat(neck, hem, tones, folds, lit=1, dark=2, at=(0, 0)):
    """one ragged cloth: a straight outline neck + hem, folds: (from, to, letter) lines on it"""
    g = blob([(x + at[0], y + at[1]) for x, y in neck + hem], tones, lit, dark, smooth=False)
    for a, b, c in folds:
        for q in line([a, b], c): 
            q = (q[0] + at[0], q[1] + at[1])
            if q in g: g[q] = c
    return g
