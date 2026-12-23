# paint.py: planes, ribbons and stamps on one canvas a frame; fr(fn) runs fn(canvas, i) for the 8 frames -> a layer for draw.py
import math
import numpy as np
YY, XX = np.mgrid[0:48, 0:64].astype(float)
def wave(i, amp, phase=0.0, n=1): return amp * math.sin(2 * math.pi * (i * n / 8 - phase))
def spline(pts, n=120):
    out = []; P = [pts[0]] + list(pts) + [pts[-1]]; m = n // (len(pts) - 1)
    for k in range(1, len(P) - 2):
        a, b, c, d = P[k - 1:k + 3]
        for j in range(m):
            t = j / m
            out.append([.5 * (2 * b[q] + (c[q] - a[q]) * t + (2 * a[q] - 5 * b[q] + 4 * c[q] - d[q]) * t * t + (3 * b[q] - a[q] - 3 * c[q] + d[q]) * t ** 3) for q in (0, 1)])
    return np.array(out + [list(pts[-1])], float)
class Can:
    def __init__(s): s.g = np.full((48, 64), '.', dtype='<U1'); s.sc = None
    def fit(s, pts): return pts if not s.sc else [(s.sc[1] + (x - s.sc[1]) * s.sc[0], s.sc[2] + (y - s.sc[2]) * s.sc[0]) for x, y in pts]
    def ink(s, m, on=True):
        if not on: return
        e = np.zeros_like(m); e[1:] |= m[:-1]; e[:-1] |= m[1:]; e[:, 1:] |= m[:, :-1]; e[:, :-1] |= m[:, 1:]
        s.g[e & ~m & (s.g != '.')] = 'k'
    def mask(s, pts):
        m = np.zeros((48, 64), bool); n = len(pts)
        for a in range(n):
            (x0, y0), (x1, y1) = pts[a], pts[(a + 1) % n]
            if y0 == y1: continue
            m ^= ((y0 > YY + .01) != (y1 > YY + .01)) & (XX < (x1 - x0) * (YY + .01 - y0) / (y1 - y0) + x0)
        return m
    def poly(s, pts, col, ink=True, inside=None):
        m = s.mask(s.fit(pts))
        if inside is not None: m &= inside
        s.ink(m, ink); s.g[m] = col; return m
    def rib(s, pts, w, tones, ink=True, amp=0, i=0, phase=0.0, run=.6, fork=0, cut=True, inside=None, tip=None, lo=-.4, hi=.4, saw=None):
        """a ribbon along pts, w: its width at even steps; amp: the wave that runs down it; fork: a notch this deep; tip: (px, tones) of the end"""
        q = spline(s.fit(pts)); n = len(q); t = np.linspace(0, 1, n)
        if amp:
            a = amp * t * np.sin(2 * np.pi * (i / 8 - t * run - phase)); d = np.gradient(q, axis=0); d /= np.maximum(np.hypot(d[:, 0], d[:, 1]), 1e-6)[:, None]
            q = q + np.stack([-d[:, 1] * a, d[:, 0] * a], 1)
        wd = np.interp(t, np.linspace(0, 1, len(w)), w) / 2
        D = np.hypot(XX[..., None] - q[:, 0], YY[..., None] - q[:, 1]); j = D.argmin(-1); dist = D.min(-1); half = wd[j]; m = dist <= half
        g = np.gradient(q, axis=0); g /= np.maximum(np.hypot(g[:, 0], g[:, 1]), 1e-6)[:, None]
        cum = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(q, axis=0).T))]); left = cum[-1] - cum[j]
        ox, oy = XX - q[j, 0], YY - q[j, 1]; o = ox * -g[j, 1] + oy * g[j, 0]
        if saw:  # torn edge: (period, depth px, side)
            per, dep, side = saw; ph = (cum[j] / per) % 1; m &= ~((o * side > 0) & (np.abs(o) > half - dep * ph * np.minimum(1, t[j] * 4)))
        if cut: m &= ~((j == n - 1) & (ox * g[-1, 0] + oy * g[-1, 1] > .5))
        if fork: m &= ~((left < fork) & (np.abs(o) < half * (1 - left / fork) * .8))
        if inside is not None: m &= inside
        lit = (ox * -.6 + oy * -.8) / np.maximum(half, .5)
        s.ink(m, ink)
        for q2, k in ((m, tones),) + (((m & (left < tip[0]), tip[1]),) if tip else ()):
            s.g[q2] = k[1]; s.g[q2 & (lit > hi)] = k[0]; s.g[q2 & (lit < lo)] = k[2]
        return m
    def put(s, x, y, rows, swap=None, ink=False):
        rows = [r.strip() for r in rows.strip().split('\n')]; m = np.zeros((48, 64), bool); x, y = round(x), round(y)
        for r, q in enumerate(rows):
            for c, v in enumerate(q):
                if v != '.': m[y + r, x + c] = True
        s.ink(m, ink)
        for r, q in enumerate(rows):
            for c, v in enumerate(q):
                if v != '.': s.g[y + r, x + c] = (swap or {}).get(v, v)
def fr(fn):
    out = []
    for i in range(8): c = Can(); fn(c, i); out.append([list(r) for r in c.g])
    return [dict(x=0, y=0, frames=out, rows=[], dx=[0] * 8, dy=[0] * 8, rsh=None, csh=None)]
def move(pts, dx, dy): return [(x + dx, y + dy) for x, y in pts]
def robe(c, neck, hem, tones, i, y=0, yh=0, amp=1.2, folds=(), lx=.3, dx=.68, phase=0.0, run=.35):
    """torn cloth: neck two points, hem a row of teeth left to right (tip, notch, tip ..), each led by the wave; an ink fold up from the notches in folds"""
    n = len(hem); h = [(x + wave(i, amp, phase + k * run / n * 2), hy + yh) for k, (x, hy) in enumerate(hem)]
    a, b = move(neck, 0, y); m = c.poly([a] + h + [b], tones[1])
    def cut(t): j = t * (n - 1); k = min(int(j), n - 2); return tuple(h[k][q] + (h[k + 1][q] - h[k][q]) * (j - k) for q in (0, 1))
    p, q = cut(lx), cut(dx); u = lambda t: (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
    c.poly([(a[0] - 9, a[1] - 3), u(lx * .8), (p[0], p[1] + 6), (h[0][0] - 9, h[0][1] + 9)], tones[0], ink=False, inside=m)
    c.poly([u(dx), (b[0] + 9, b[1] - 3), (h[-1][0] + 9, h[-1][1] + 9), (q[0], q[1] + 6)], tones[2], ink=False, inside=m)
    for k in folds:
        t = k / (n - 1); e = u(t); f = h[k]
        for s in np.linspace(0, .45, 14):
            X, Y = round(f[0] + (e[0] - f[0]) * s), round(f[1] - .6 + (e[1] - f[1]) * s)
            if m[Y, X]: c.g[Y, X] = 'k'
    return m
