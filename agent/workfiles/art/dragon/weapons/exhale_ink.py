# exhale_ink.py: how the three fires are drawn. a sheet is a field of heat in view px; tongues and strands are laid into it and melt together, then it is cut into colours. nothing random without a seed
import numpy as np
from arena import *
_R = np.random.RandomState(23).rand(64, 64)
fl = lambda v: math.floor(v + .5)
def nz(x, y):
    i, j = np.floor(x).astype(int), np.floor(y).astype(int); u, v = x - i, y - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v); a = lambda p, q: _R[(i + p) & 63, (j + q) & 63]
    return (a(0, 0) * (1 - u) + a(1, 0) * u) * (1 - v) + (a(0, 1) * (1 - u) + a(1, 1) * u) * v
def rnd(i, seed=0): return noise2(int(i) * 7 + 3, int(i) * 3 + 11, seed + 17)
def turned(v, deg): a = math.radians(deg); c, s = math.cos(a), math.sin(a); return v[0] * c - v[1] * s, v[0] * s + v[1] * c
class Sheet:
    """a field over the view, a border of 64 px round it"""
    B = 64
    def __init__(s, w=200, h=112): s.w, s.h = w + 2 * s.B, h + 2 * s.B; s.H = np.full((s.h, s.w), -1.); s.G = None
    def box(s, x, y, r):
        x0, x1, y0, y1 = (max(0, min(n, v)) for v, n in ((fl(x - r) + s.B, s.w), (fl(x + r) + 1 + s.B, s.w), (fl(y - r) + s.B, s.h), (fl(y + r) + 1 + s.B, s.h)))
        if x1 <= x0 or y1 <= y0: return None
        X, Y = np.meshgrid(np.arange(x0, x1) - s.B + .5 - x, np.arange(y0, y1) - s.B + .5 - y); return (slice(y0, y1), slice(x0, x1)), X, Y
    def tongue(s, x, y, way, long, wide, bow=0., hot=1., cool=.75, tear=0., seed=0):
        """a lick: round foot at x y, runs way degrees (0 right, 90 down the picture), bow: how far its tip is blown aside, in lengths; wide: half its width at the belly"""
        q = s.box(x, y, long * (1 + abs(bow)) + wide + 1)
        if q is None or long <= .5 or wide <= .3: return
        at, X, Y = q; a = math.radians(way); u = (X * math.cos(a) + Y * math.sin(a)) / long; v = -X * math.sin(a) + Y * math.cos(a); v = v - bow * long * np.clip(u, 0, 1) ** 2
        U = np.clip(u, 0, 1); w = wide * np.maximum(0, (1 - U) ** .85 * (.72 + 1.5 * U * (1 - U))); foot = np.where(u < 0, (-u * long / (wide * .8)) ** 2, 0); d = np.sqrt((v / np.maximum(w, .2)) ** 2 + foot); d = np.where(u >= 1, 9, d)
        if tear: d = d + tear * U * (nz(X * .35 + seed * 3.1, Y * .35 + seed * 1.7) - .35) * 2
        d = np.maximum(d, 0); h = np.where(d < 1, hot * (1 - cool * U ** 1.1) * (1 - .55 * d ** 2.4), -1); s.put(at, h)
    def put(s, at, h):
        if s.G is None: s.H[at] = np.maximum(s.H[at], h); return
        on = h > 0; g = np.full(h.shape, s.tones[-1])
        for c, t in list(zip(s.cuts, s.tones))[::-1]: g[h > c] = t
        s.H[at] = np.where(on, h, s.H[at]); s.G[at] = np.where(on, g, s.G[at])
    def over(s, cuts, tones): s.G = np.full(s.H.shape, ' ') if s.G is None else s.G; s.cuts, s.tones = cuts, tones; return s      # from now on each lick is laid over the last with its own edge, they no longer melt
    def got(s): return s.cells(s.G != ' ', s.G)
    def ball(s, x, y, r, hot=1., soft_=.6):
        q = s.box(x, y, r + 1)
        if q is None: return
        at, X, Y = q; d = np.hypot(X, Y) / max(r, .3); s.put(at, np.where(d < 1, hot * (1 - soft_ * d ** 2), -1))
    def bite(s, x, y, r):                           # a hole eaten into it
        q = s.box(x, y, r + 1)
        if q is None: return
        at, X, Y = q; s.H[at] = np.where(np.hypot(X, Y) < r, -1, s.H[at])
    def fire(s, cuts=(.8, .5, .24), tones='Wsor', edge=None):
        """to colours: hottest first. edge: letter for the lower rim where it meets the ground's green"""
        H = s.H; on = H > 0; g = np.full(H.shape, tones[-1]); 
        for c, t in list(zip(cuts, tones))[::-1]: g[H > c] = t
        if edge: up = np.zeros_like(on); up[:-1] = on[1:]; g[on & ~up & (H < cuts[0])] = edge
        return s.cells(on, g)
    def black(s, t=0, rim='W', gap=.36, body='k', deep='n', cut=.34, whole=False):
        """to black fire: ink, a navy heart, a hard thin snow rim on its upper edges, broken"""
        H = s.H; on = H > 0; ab = np.zeros_like(on); ab[1:] = on[:-1]; le = np.zeros_like(on); le[:, 1:] = on[:, :-1]; ri = np.zeros_like(on); ri[:, :-1] = on[:, 1:]
        Y, X = np.indices(H.shape); n = nz(X * .22 + t * .05, Y * .22 - t * .11); g = np.where((H > cut) & (H < cut + .22) & (n > .42), deep, body); top = on & (~ab | ((~le | ~ri) & ((n > .5) | whole))); g = np.where(top, np.where(n > gap, rim, deep), g); return s.cells(on, g)
    def cells(s, on, g):
        ys, xs = np.nonzero(on); return {(x - s.B, y - s.B): v for x, y, v in zip(xs.tolist(), ys.tolist(), g[ys, xs].tolist())}
def crumbs(o, small=4):                             # lone px go
    for p in list(red.islands(o)):
        if len(p) < small: [o.pop(c) for c in p]
    return o
def lay(sc, o, gy, z=2, glow=True): o and sc.put(Cell({(x, y - fl(gy)): v for (x, y), v in o.items()}, glow), 0, fl(gy), shadow=False, z=z)
def smooth(P, n=10):                                # a round way through points
    P = [np.array(p, float) for p in P]; P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; o = []
    for a, b, c, d in zip(P, P[1:], P[2:], P[3:]): o += [.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for t in (i / n for i in range(n))]
    return np.array(o + [P[-2]])
class Way:
    """a line by its length: at(s) -> x, y, unit along"""
    def __init__(w, P): w.P = np.array(P, float); D = np.hypot(*np.diff(w.P, axis=0).T); w.S = np.concatenate([[0], np.cumsum(D)]); w.long = float(w.S[-1])
    def at(w, s):
        s = max(0, min(w.long, s)); i = max(0, min(len(w.S) - 2, int(np.searchsorted(w.S, s, 'right')) - 1)); a, b = w.P[i], w.P[i + 1]; L = max(1e-6, w.S[i + 1] - w.S[i]); k = (s - w.S[i]) / L; d = (b - a) / L; return a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, d[0], d[1]
def inside(P, X, Y):                                # which px lie in a polygon
    c = np.zeros(X.shape, bool); n = len(P)
    for i in range(n):
        (x0, y0), (x1, y1) = P[i], P[i - 1]; m = (y0 > Y) != (y1 > Y); c ^= m & (X < (x1 - x0) * (Y - y0) / ((y1 - y0) or 1e-9) + x0)
    return c
