# sdf.py: a small px raster for one body: soft joined masses (round cones, ellipsoids), one light, 3 to 4 tones, ink where depth breaks.
# points are (side, forward, up) in px, his left is +side. yaw 0 faces us, 90 faces right. the view is export.py's: up is up, depth sinks a quarter.
import numpy as np
W, H, SS, T = 64, 48, 3, 0.25
V = lambda *a: np.array(a, np.float32)

class Body:
    def __init__(s): s.p = []; s.g = {}; s.stamps = []
    def cap(s, a, b, ra, rb, mat, g='body', k=1.6):
        s.p.append(('c', V(*a), V(*b), ra, rb, mat, s.g.setdefault(g, len(s.g)), k)); return s
    def ell(s, c, r, mat, g='body', k=1.6, pitch=0, roll=0):
        q, w = np.radians(pitch), np.radians(roll)
        m = np.array([[1, 0, 0], [0, np.cos(q), np.sin(q)], [0, -np.sin(q), np.cos(q)]]) @ np.array([[np.cos(w), 0, np.sin(w)], [0, 1, 0], [-np.sin(w), 0, np.cos(w)]])
        s.p.append(('e', V(*c), V(*r), m.astype(np.float32), 0, mat, s.g.setdefault(g, len(s.g)), k)); return s
    def tuft(s, at, d, n, r, mat, g='body', k=0.8):
        d = V(*d); d = d / np.linalg.norm(d); return s.cap(at, V(*at) + d * n, r, 0.12, mat, g, k)

def dist(prims, ng, P):
    D = np.full((ng, len(P)), 99., np.float32); best = np.full((ng, len(P)), 99., np.float32); mat = np.zeros((ng, len(P)), np.int16)
    for i, (t, a, b, ra, rb, m, g, k) in enumerate(prims):
        if t == 'c':
            ba = b - a; pa = P - a; h = np.clip(pa @ ba / max(ba @ ba, 1e-6), 0, 1); q = pa - h[:, None] * ba
            d = np.sqrt((q * q).sum(1)) - (ra + (rb - ra) * h)
        else:
            q = (P - a) @ ra.T; k0 = np.sqrt(((q / b) ** 2).sum(1)) + 1e-6; k1 = np.sqrt(((q / (b * b)) ** 2).sum(1)) + 1e-6; d = k0 * (k0 - 1) / k1
        w = d < best[g]; mat[g][w] = i; best[g][w] = d[w]
        h = np.maximum(k - np.abs(D[g] - d), 0) / k; D[g] = np.minimum(D[g], d) - h * h * k * 0.25
    return D, mat

L = V(-0.62, 0.50, 0.66); L = L / np.linalg.norm(L)   # view axes: right, toward us, up
def render(body, yaw, shift=(0, 0), shadow=True):
    """-> tone value, prim index, group, depth, point (character axes) a px; prim -1 is empty"""
    pr, ng = body.p, len(body.g); c, s = np.cos(np.radians(yaw)), np.sin(np.radians(yaw))
    n = SS; ys, xs = np.mgrid[0:H * n, 0:W * n]; sx = ((xs + .5) / n).ravel().astype(np.float32) - shift[0]; sy = ((ys + .5) / n).ravel().astype(np.float32) - shift[1]
    # view (vx, vy, z) -> character (side, fwd, z)
    def ch(vx, vy, z): return np.stack([vx * c - vy * s, vx * s + vy * c, z], 1)
    t = np.full(len(sx), 26., np.float32); live = np.arange(len(sx)); hit = np.zeros(len(sx), bool); ln = np.sqrt(1 + T * T)
    at = lambda i, t: ch(sx[i] - 32, t, 47 - sy[i] + t * T)
    for _ in range(46):
        d = dist(pr, ng, at(live, t[live]))[0].min(0); h = d < 0.05; hit[live[h]] = True
        t[live] -= np.maximum(d, 0.05) / ln * 0.9; live = live[~h & (t[live] > -26)]
        if not len(live): break
    I = np.nonzero(hit)[0]; P = at(I, t[I]); D, M = dist(pr, ng, P); g = D.argmin(0); m = M[g, np.arange(len(I))]
    e = 0.35; N = np.zeros_like(P); R = np.arange(len(I))
    for q in ((1, -1, -1), (-1, -1, 1), (-1, 1, -1), (1, 1, 1)): N += V(*q) * dist(pr, ng, P + V(*q) * e)[0][g, R][:, None]
    N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-6
    Lc = V(L[0] * c - L[1] * s, L[0] * s + L[1] * c, L[2]); v = N @ Lc
    if shadow:
        lit = np.ones(len(I), bool)
        for d in (1.5, 2.5, 3.5, 5, 7, 9): lit &= dist(pr, ng, P + N * 0.5 + Lc * d)[0].min(0) > 0
        v = np.where(lit, v, np.minimum(v, 0.12))
    F = lambda x, fill, ty: (lambda a: (a.__setitem__(I, x), a.reshape(H, n, W, n).transpose(0, 2, 1, 3).reshape(H, W, n * n))[1])(np.full(len(sx), fill, ty))
    vv, mm, gg, tt = F(v, 0, np.float32), F(m, -1, np.int16), F(g, -1, np.int16), F(t[I], -99, np.float32)
    pp = np.stack([F(P[:, j], 0, np.float32) for j in range(3)], -1)
    full = (mm >= 0).sum(2) >= (n * n + 1) // 2
    G = np.full((H, W), -1); M_ = np.full((H, W), -1); val = np.zeros((H, W)); dep = np.full((H, W), -99.); pt = np.zeros((H, W, 3))
    for y, x in zip(*np.nonzero(full)):
        a = gg[y, x]; k = np.bincount(a[a >= 0]).argmax(); w = a == k; G[y, x] = k; q = mm[y, x][w]; M_[y, x] = np.bincount(q).argmax()
        val[y, x] = vv[y, x][w].mean(); dep[y, x] = tt[y, x][w].mean(); pt[y, x] = pp[y, x][w].mean(0)
    return val, M_, G, dep, pt

N4 = ((1, 0), (-1, 0), (0, 1), (0, -1)); N8 = N4 + ((1, 1), (1, -1), (-1, 1), (-1, -1))
def paint(body, r, colour, gap=2.2, same=3.2):
    """colour(mat, value, point, x, y) -> a letter; -> rows of letters"""
    val, M, G, dep, pt = r; o = [['.'] * W for _ in range(H)]
    for y in range(H):
        for x in range(W):
            if M[y, x] >= 0: o[y][x] = colour(body.p[M[y, x]][5], val[y, x], pt[y, x], x, y)
    for _ in range(2):  # a px that touches none of its colour goes to its neighbours'
        q = [l[:] for l in o]
        for y in range(1, H - 1):
            for x in range(1, W - 1):
                if o[y][x] in '.': continue
                nb = [o[y + e][x + d] for d, e in N8 if o[y + e][x + d] != '.' and G[y + e, x + d] == G[y, x]]
                if nb and nb.count(o[y][x]) < 2: q[y][x] = max(set(nb), key=nb.count)
        o = q
    line = [l[:] for l in o]
    for y in range(H):
        for x in range(W):
            for d, e in N4:
                X, Y = x + d, y + e
                if not (0 <= X < W and 0 <= Y < H): continue
                if M[y, x] < 0:
                    if M[Y, X] >= 0: line[y][x] = 'k'
                elif M[Y, X] >= 0 and dep[Y, X] - dep[y, x] > (gap if G[Y, X] != G[y, x] else same): line[y][x] = 'k'
    return [''.join(l) for l in line]

def ik(a, c, l1, l2, bend):
    """the joint between a and c, bones l1 and l2 long, bent toward bend"""
    a, c, b = V(*a), V(*c), V(*bend); d = c - a; n = np.linalg.norm(d); n1 = min(n, (l1 + l2) * .999); u = d / n
    x = (l1 * l1 - l2 * l2 + n1 * n1) / (2 * n1); h = np.sqrt(max(l1 * l1 - x * x, 0)); b = b - (b @ u) * u; b = b / (np.linalg.norm(b) + 1e-6)
    return a + u * x + b * h
