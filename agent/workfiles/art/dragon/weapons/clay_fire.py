# clay_fire.py: clay's own copy (2026-12-25) of vn burn clump rag from fire_air.py, which its artist was still changing
import numpy as np
from arena import *
_R = np.random.default_rng(11).random((64, 64))
def vn(x, y):
    i, j = np.floor(x).astype(int), np.floor(y).astype(int); u, v = x - i, y - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v); a, b, c, d = i & 63, (i + 1) & 63, j & 63, (j + 1) & 63
    return (_R[c, a] * (1 - u) + _R[c, b] * u) * (1 - v) + (_R[d, a] * (1 - u) + _R[d, b] * u) * v
def burn(T, t, seed=0, tones='Wsor', die=0., torn=.55, edge='w'):
    """T: tongues (x, y of the foot, high, half wide, lean at the tip). die 0 .. 1: each lets go of the ground in its own time, thins from below, its rag goes out"""
    if not T: return {}
    x0 = math.floor(min(q[0] - q[3] - abs(q[4]) - 5 for q in T)); x1 = math.ceil(max(q[0] + q[3] + abs(q[4]) + 5 for q in T)); y0 = math.floor(min(q[1] - q[2] * 1.1 for q in T)) - 2; y1 = math.ceil(max(q[1] for q in T)) + 3
    X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); N = vn(X / 3.6 + seed * 7.3, (Y + t * 1.7) / 6.5 + seed * 3.1); M = vn(X / 2.1 + seed, (Y + t * 2.3) / 3.4); heat = np.full(X.shape, -1.); low = np.zeros(X.shape, bool)
    for i, (x, y, h, w, lean) in enumerate(T):
        if h < 1.5: continue
        ph = noise2(i, 5, seed) * 6.3; d_ = max(0., min(1., die * 1.8 - noise2(i, 9, seed) * .8)); h = h * (.86 + .28 * noise2(i, (t + int(ph * 3)) // 3, seed))
        u = (y - Y) / h; v = np.clip(u, 0, 1); mid = x + lean * v ** 1.4 + (.9 + h * .085) * v * np.sin(3.1 * v - t * .43 + ph); side = np.where(X > mid, 1.18, .82) if ph > 3.1 else np.where(X > mid, .82, 1.18)
        wide = w * side * (1 - v) ** .72 * (.82 + .3 * np.sin(5.2 * v - t * .6 + ph) * v) + .25; wide = np.where(u < 0, w * (1 + u * h / 3.2), wide); foot = d_ * 1.05; wide = wide * (1 - .45 * d_) * np.clip((u - foot + .12 * (N - .5)) / .3, 0, 1) if d_ > 0 else wide; small = min(1., h / 15); d = np.abs(X - mid) / np.maximum(wide, .2)
        ok = (d < 1) & (u < 1) & (u * h > -2.6 * (.4 + N)) & (wide > .3); tear = (torn * v ** 1.1 * 1.05 + .28 * d * v) * (.45 + .55 * small) + .3 * d_; ok &= N * .75 + M * .25 > tear * .72
        q = (1 - d * .75) * (1.12 - .78 * v) * (1 - .55 * d_) + .3 * (M - .5) * small - .16 * (1 - small); q = np.where(ok, q, -1.); low |= ok & (u < .5) & (d_ < .25); heat = np.maximum(heat, q)
    px = {}; n = len(tones); at = np.argwhere(heat > -1)
    for r, c in at: px[int(X[r, c]), int(Y[r, c])] = tones[max(0, min(n - 1, int((1 - heat[r, c]) * n * .98)))]
    for q in [q for q in px if not any((q[0] + a, q[1] + b) in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))]: del px[q]
    if edge:
        o = {}
        for r, c in at:
            if low[r, c] and (int(X[r, c]), int(Y[r, c])) in px: x, y = int(X[r, c]), int(Y[r, c]); [o.__setitem__(q, edge) for q in ((x - 1, y), (x + 1, y), (x, y + 1)) if q not in px and noise2(q[0], q[1] - t // 4, seed) > .22]
        px = {**o, **px}
    return px
def clump(w, high, seed, lean=0.):                  # one leads, off the middle; the others are half as high or less, uneven gaps, all on one joined foot
    at = (noise2(1, 2, seed) - .5) * w * .9; T = [(at, 0, high, 2. + min(2.4, high * .13), lean + (noise2(1, 6, seed) - .5) * high * .5)]
    for s_ in (1, -1):
        x, i = at, 1
        while abs(x + s_ * 2.4 - at * 0) < w: x += s_ * (2.4 + 2.4 * noise2(i, s_ + 3, seed)); h = high * (.24 + .42 * noise2(i, s_ + 5, seed)); T.append((x, 1.6 * noise2(i, s_ + 7, seed) - .8, h, 1.7 + min(1.8, h * .14), lean * .6 + s_ * high * .1)); i += 1
    return T
def rag(c, x, y, up, size=12, life=26, vx=.5, tones='WWy', seed=None, z=3, wait=0):         # steam: a torn cloth of it, open at both ends, it leans off to one side and thins into threads
    t0 = c.t + wait; seed = random.randrange(90) if seed is None else seed
    def d(sc, t):
        k = t - t0
        if k < 0 or k >= life: return
        q = k / life; hi = size * (.7 + 1.1 * q); w = size * (.34 + .2 * q); r = math.ceil(hi + w); X, Y = np.meshgrid(np.arange(-r, r + 1), np.arange(-r, r + 1)); v = Y / hi; mid = -vx * 14 * v * (.4 + q) + 2.6 * np.sin(v * 3 + k * .16 + seed); D = np.abs(X - mid) / np.maximum(.4, w * (1 - v * v * .75)) + np.abs(v) ** 3
        n = vn(X / 5. + seed, Y / 2.6 + k * .12 + seed) * .7 + vn(X / 2.2, Y / 1.7 + k * .2) * .3; ok = (np.abs(v) < 1) & (D < 1) & (n > .24 + .5 * q + .22 * D * D); px = {(int(X[a, b]), int(Y[a, b])): tones[min(len(tones) - 1, int((D[a, b] * .7 + (X[a, b] > mid[a, b]) * .35 + q * .3) * len(tones)))] for a, b in np.argwhere(ok)}
        sc.put(Cell(px, True), x + vx * k, y, lift=up + k * .75, shadow=False, z=z)
    c.each.append(d)
