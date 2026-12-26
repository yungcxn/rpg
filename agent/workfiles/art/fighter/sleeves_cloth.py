# sleeves_cloth.py: a sleeve as real cloth: a net of 15 x 3 knots in space (x, depth y, up), verlet, heavy at the hem. drawn as a band with an
# outer side and a lining, folds shaded by their slope, an ink line where it lies over itself. screen: x, y * TILT - up
import math
import numpy as np
from man import ink
TILT = .55; N, R = 15, 3
VIEW = np.array((0, 1, TILT)) / math.hypot(1, TILT); LIGHT = np.array((-.5, .35, .79)); BROAD = np.array((0, .72, -.69))
def unit(v): return v / np.maximum(1e-6, np.linalg.norm(v, axis=-1, keepdims=True))
def noise(x, y, seed=0):
    def h(i, j): v = (i.astype(np.int64) * 374761393 + j.astype(np.int64) * 668265263 + seed * 1442695041) & 0xffffffff; v = (v ^ (v >> 13)) * 1274126177 & 0xffffffff; return ((v ^ (v >> 16)) & 1023) / 1023
    i, j = np.floor(x), np.floor(y); u, v = x - i, y - j; return (h(i, j) * (1 - u) + h(i + 1, j) * u) * (1 - v) + (h(i, j + 1) * (1 - u) + h(i + 1, j + 1) * u) * v
class Weave:                                        # what a sleeve is made of: letters lit to dark, hem 'stone' 'brass' 'torn', w0 w1 widths, long at rest
    def __init__(s, outer, lining, hem, w0, w1, long, lift=0, live=0, specks='', rise=.012, crease=None): s.rise = rise; s.crease = crease or (outer[2], lining[2]); s.outer, s.lining, s.hem, s.w0, s.w1, s.long, s.lift, s.live, s.specks = outer, lining, hem, w0, w1, long, lift, live, specks
class Sleeve:
    def __init__(s, weave, side, hand, seed=1):
        s.w, s.side, s.seed, s.t = weave, side, seed, 0; s.out = s.want = weave.long; s.guide = None; s.grip = 0; s.wide = side * np.array((0, .72, -.69)); s.taut = 0.0; s.bare = 1; s.over = False; s.flip = 1
        k = np.linspace(0, 1, N); s.full = s.width = weave.w0 + (weave.w1 - weave.w0) * k ** .7; s.inv = np.ones((N, R, 1)); s.inv[0] = 0; s.inv[-2:] = .35; v = np.array((-.5, 0, .5))
        s.P = np.zeros((N, R, 3)); s.P[:] = hand; s.P[:, :, 0] += (side * k * weave.long * .5)[:, None]; s.P[:, :, 2] -= np.minimum(k * weave.long * .8, hand[2])[:, None]; s.P[:, :, 1] += v * 5; s.O = s.P.copy(); s.old = []
    def _pull(s, a, b, d, k, only=False):           # two slices of knots drawn to their distance
        A, B = s.P[a], s.P[b]; v = B - A; l = np.maximum(1e-4, np.linalg.norm(v, axis=-1, keepdims=True)); e = (l - d) / l
        if only: e = np.maximum(0, e)
        wa, wb = s.inv[a], s.inv[b]; m = v * e * k / np.maximum(1e-6, wa + wb); s.P[a] = A + m * wa; s.P[b] = B - m * wb
    def step(s, hand, way, wind=0.0, steps=4):      # hand (x, y, up) and the way of the forearm, once a frame
        s.t += 1; s.old = (s.old + [s.P.copy()])[-5:]; s.out += (s.want - s.out) * .13; s.taut *= .9; z = np.linspace(0, 1, N); s.width = s.full * (1 - s.taut * np.minimum(.28, 1.1 * z) * (1 - np.clip((z - .62) * 2.6, 0, 1) * .9)); L = s.out / (N - 1); h0 = s.P[0, 1].copy(); hand = np.array(hand, float); g = np.array((0, 0, -.42 * (1 - s.w.lift))) / steps ** 2
        T = unit(s.P[3, 1] - s.P[0, 1]); flat = math.hypot(T[0], T[1]); want = s.side * np.array((T[2], 0, 0)) + flat * BROAD + np.array((0, .25, 0)); s.wide = unit(s.wide * .6 + unit(want) * .4); v = np.array((-.5, 0, .5))[:, None]
        for q in range(steps):
            k = (q + 1) / steps; V = (s.P - s.O) * (.985 if s.w.lift < .5 else .965); low = s.P[:, :, 2:3] <= .3; V = np.where(low, V * np.array((.72, .72, 1)), V); s.O = s.P.copy(); n = unit(np.cross(np.gradient(s.P, axis=0), np.gradient(s.P, axis=1))); V -= n * (V * n).sum(-1, keepdims=True) * .10
            a = np.zeros_like(s.P); a[:] = g; i = np.arange(N)[:, None]; a[:, :, 0] += wind * .02 / steps
            z = i / N; run = min(1, max(0, (float(np.hypot(*(hand - h0)[:2])) - .5) / 2)); a[:, :, 2] += run * z * (.10 * np.sin(s.t * .55 - i * .62 + s.seed) + .05) / steps * (1 - s.w.lift * .7); a[:, :, 1] += run * z * .05 * np.cos(s.t * .55 - i * .62) / steps
            if s.w.live:                            # night cloth: it moves by itself, slow waves that run out along it
                z = (i / N) ** .8; p = s.t * .13 - i * .42 + s.seed * 1.7; a[:, :, 2] += s.w.live * (.075 * np.sin(p) + s.w.rise) * z / steps; a[:, :, 0] += s.w.live * s.side * (.045 * np.cos(p * .8) + .034) * z / steps; a[:, :, 1] += s.w.live * .03 * np.sin(p * .8 + 1) * z / steps
            s.P = s.P + V + a * (s.inv > 0); s.P[0] = h0 + (hand - h0) * k + s.wide * v * s.width[0]
            if s.guide is not None: G = s.guide(k); s.P += (G - s.P) * s.grip * (s.inv > 0)
            for _ in range(5):
                for o in (0, 1): s._pull(slice(o, N - 1, 2), slice(o + 1, N, 2), L, 1) if (N - 1 - o) % 2 == 0 or True else None
                for r in (0, 1): w = (s.width / 2)[:, None]; s.P[:, r], s.P[:, r + 1] = s._row(r, r + 1, w)
                s.P[:, 0], s.P[:, 2] = s._row(0, 2, s.width[:, None])
                s._bend(L)
                s.P[:, :, 2] = np.maximum(s.P[:, :, 2], .2)
    def _row(s, a, b, d):
        A, B = s.P[:, a], s.P[:, b]; v = B - A; l = np.maximum(1e-4, np.linalg.norm(v, axis=-1, keepdims=True)); m = v * (l - d) / l * .45 * (s.inv[:, 0] > 0); return A + m, B - m
    def _bend(s, L):                                # it folds, it never breaks: two knots apart keep half their way
        for o in range(4):
            a, b = slice(o, N - 2, 4), slice(o + 2, N, 4); A, B = s.P[a], s.P[b][:s.P[a].shape[0]]; A = A[:B.shape[0]]
            v = B - A; l = np.maximum(1e-4, np.linalg.norm(v, axis=-1, keepdims=True)); e = np.minimum(0, l - L * 1.45) / l; m = v * e * .25; wa, wb = s.inv[a][:B.shape[0]] > 0, s.inv[b][:B.shape[0]] > 0; s.P[o:o + 4 * B.shape[0]:4] += m * wa; s.P[o + 2:o + 2 + 4 * B.shape[0]:4] -= m * wb
    def right(s):                                   # turned over whole: the same cloth with its rows named anew, nothing is seen of it
        if s.flip < 0: s.P, s.O, s.flip = s.P[:, ::-1].copy(), s.O[:, ::-1].copy(), 1; s.old = [q[:, ::-1] for q in s.old]
    def tip(s): return s.P[-1, 1]
    def fine(s, P=None, a=0.0):                      # the net drawn fine enough that every px of it is met
        P = s.P if P is None else P; x = P[:, :, 0]; y = P[:, :, 1] * TILT - P[:, :, 2]; n = int(max(40, np.abs(np.diff(x, axis=0)).max() * N * 2.2, np.abs(np.diff(y, axis=0)).max() * N * 2.2)); m = int(max(9, s.width.max() * 2.4))
        u = np.linspace(a * (N - 1), N - 1, n); i = np.clip(np.floor(u).astype(int), 0, N - 2); t = (u - i)[:, None, None]; g = lambda j: P[np.clip(j, 0, N - 1)]; p0, p1, p2, p3 = g(i - 1), g(i), g(i + 1), g(i + 2); C = .5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3)
        w = np.linspace(0, 2, m); j = np.clip(np.floor(w).astype(int), 0, 1); r = (w - j)[None, :, None]; return u / (N - 1), w - 1, C[:, j] * (1 - r) + C[:, j + 1] * r
    def draw(s, ox, oy):                            # ({(x, y): letter}, {(x, y): depth}) round (ox, oy), without its outline
        q, v, F = s.fine(); w = s.w; ds, dv = np.gradient(F, axis=0), np.gradient(F, axis=1); c = np.cross(ds, dv); f = (c * VIEW).sum(-1); face = f * s.side * s.flip > 0; n = unit(c) * np.sign(f)[..., None]
        lit = (n * LIGHT).sum(-1); way = np.cumsum(np.concatenate(([0], np.linalg.norm(np.diff(F[:, F.shape[1] // 2], axis=0), axis=1)))); left = way[-1] - way; near = F[..., 1] + TILT * F[..., 2]; X = np.floor(F[..., 0] - ox + .5).astype(int); Y = np.floor((F[..., 1] - oy) * TILT - F[..., 2] + .5).astype(int)
        px, dep, arc, zb = {}, {}, {}, {}; cut = lambda a, b: False; pleats = max(1, round(w.w1 / 7))
        if w.hem == 'torn': cut = lambda a, b: a < 5.5 * (1 - abs(b)) ** .8 or a < 1.2 + 1.2 * math.sin(b * 9 + s.seed)
        elif w.hem == 'stone': cut = lambda a, b: a < .9 * (b + 1)
        thin = np.hypot(np.abs(X[:, -1] - X[:, 0]), np.abs(Y[:, -1] - Y[:, 0])) < 2
        for i in range(F.shape[0]):
            for j in range(F.shape[1]):
                a, b = left[i], v[j]
                if cut(a, b): continue
                k = X[i, j], Y[i, j]; z = near[i, j]
                if k in zb and zb[k] >= z: continue
                zb[k] = z; arc[k] = q[i]; dep[k] = F[i, j, 1] - oy; l = lit[i, j] - .10 * b; fold = q[i] > .1 and noise1(int(q[i] * 7), int((b + 1) * 1.4), s.seed + 3) > .3 and ((b + 1) / 2 * pleats + .5 + .10 * math.sin(q[i] * 7 + s.seed)) % 1 < 1.25 * pleats / (w.w0 + (w.w1 - w.w0) * q[i] ** .7); T = w.outer if face[i, j] != (s.over and q[i] > s.bare + .06) else w.lining
                c_ = w.crease[T is not w.outer] if fold else T[0] if l > .5 else T[1] if l > .16 else T[2]
                if w.hem == 'brass': c_ = ('s' if l > .3 else 'u') if a < 2.6 else 'k' if a < 3.4 else c_
                elif w.hem == 'stone' and 1.4 < a < 3: c_ = 'u'
                elif w.specks and T is w.outer and noise1(int(q[i] * 21), int((b + 1) * 2.4), s.seed) < .03 + .11 * q[i]: c_ = w.specks[(int(q[i] * 21) + s.t // 9) % len(w.specks)]
                px[k] = c_
                for e in ((0, 1), (1, 0), (1, 1)) if thin[i] else (): e = (k[0] + e[0], k[1] + e[1]); px.setdefault(e, T[1]); dep.setdefault(e, dep[k]); arc.setdefault(e, q[i]); zb.setdefault(e, z - 1)
        gap = 3.2 / max(8, s.out) + .05
        for (x, y) in list(px):                     # over itself: the lower layer gets the ink
            for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                o = (x + d[0], y + d[1])
                if o in arc and abs(arc[o] - arc[x, y]) > gap and zb[o] > zb[x, y]: px[x, y] = 'k'; break
        if w.hem == 'stone':                        # the stone tied into the corner
            c = s.P[-1, 2]; x, y = round(c[0] - ox), round((c[1] - oy) * TILT - c[2])
            for (a, b), t in {(0, -1): 'y', (1, -1): 'b', (0, 0): 'b', (1, 0): 'n', (-1, 0): 'y', (0, 1): 'n', (1, 1): 'n', (-1, -1): 'k', (2, 0): 'n'}.items(): px[x + a, y + b] = t; dep[x + a, y + b] = c[1] - oy + 1
        s.arc = arc; return px, dep
    def wake(s, ox, oy, tones='Wyb', seed=0, n=3):     # the way the hem has just swept: streaks as high as the hem, bright at the cloth, each of another length
        H = [s.P] + s.old[::-1][:n]; E = np.array([np.concatenate((h[-1], h[-3:-1, 1], h[-4:-3, 1])) for h in H]); far = np.linalg.norm(np.diff(E[:, 1], axis=0), axis=1).sum(); px = {}
        if far < 7: return px
        m = int(far * 2.2); u = np.linspace(0, len(H) - 1, m); i = np.clip(np.floor(u).astype(int), 0, len(H) - 2); t = (u - i)[:, None]; g = lambda j: E[np.clip(j, 0, len(H) - 1)]; lanes = max(5, round(s.width[-1] / 2))
        for l in range(lanes + 1):
            v = l / lanes; row = lambda Q: Q[:, 0] * (1 - v) + Q[:, 2] * v; p0, p1, p2, p3 = (row(g(i + z)) for z in (-1, 0, 1, 2)); C = .5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3); end = (.35 + .65 * noise1(l, seed // 2, s.seed)) * min(1, 20 / far)
            for k in range(int(m * end)):
                x, y = math.floor(C[k, 0] - ox + .5), math.floor((C[k, 1] - oy) * TILT - C[k, 2] + .5); e = k / (m * end); c = tones[0] if e < .4 else tones[1] if e < .75 else tones[2]
                for d in ((0, 1) if e < .7 else (0,)): px.setdefault((x, y + d), c)
        return px
def noise1(a, b, seed): v = (a * 374761393 + b * 668265263 + seed * 1442695041) & 0xffffffff; v = (v ^ (v >> 13)) * 1274126177 & 0xffffffff; return ((v ^ (v >> 16)) & 1023) / 1023
# guides: where the knots are led while he strikes. each gives fn(k in 0..1 of this frame) -> (N, R, 3)
def band(C, width, wide): v = np.array((-.5, 0, .5))[None, :, None]; W = wide if np.ndim(wide) == 2 else np.repeat(np.array(wide, float)[None], N, 0); return C[:, None, :] + W[:, None, :] * v * width[:, None, None]
def bez(p, q): p = [np.array(a, float) for a in p]; q = np.asarray(q)[:, None]; return p[0] * (1 - q) ** 2 + 2 * p[1] * q * (1 - q) + p[2] * q * q if len(p) == 3 else p[0] * (1 - q) + p[1] * q
def unroll(path, f, high, width, wide=BROAD, up=(0, 0, 1), ripple=0, t=0, twist=None):     # a whip: a fold runs out along the path, f 0 to 1; what is behind it lies still
    q = np.linspace(0, 1, N); on = np.minimum(q, f); C = bez(path, on); past = np.maximum(0, q - f); L = np.linalg.norm(np.array(path[-1], float) - np.array(path[0], float)); T = unit(bez(path, on + .02) - bez(path, on - .02)); b = past * L
    C = C + T * np.where(b < high, np.sin(np.minimum(1, b / high) * math.pi) * high * .45, -(b - high) * .8)[:, None] + np.array(up, float) * ((1 - np.cos(np.minimum(1, b / high) * math.pi)) * .5 * high)[:, None]
    C[:, 2] += ripple * np.sin(q * 8 - t) * np.minimum(1, q * 4) * (1.2 - q * .7); G = unit(np.gradient(C, axis=0)); h = np.abs(G[:, :1]) ** .7; s_ = 1 if path[-1][0] > path[0][0] else -1; W = unit(h * np.array(wide, float) + (1 - h) * np.concatenate((s_ * G[:, 2:], np.full((N, 1), .3), np.zeros((N, 1))), 1))
    if twist is not None: st = lambda a: ease_(np.clip((q - a) / .12, 0, 1)); o = (math.pi * st(twist))[:, None]; W = W * np.cos(o) + np.cross(G, W) * np.sin(o)     # it turns over once on its way: a band, no hose
    return band(C, width, W)
def ease_(t): return t * t * (3 - 2 * t)
def arclen(path): return float(np.linalg.norm(np.diff(bez(path, np.linspace(0, 1, 40)), axis=0), axis=1).sum())
def spun(hand, ang, R0, bow, width, dip=0):         # out from his turning: the farther, the later
    q = np.linspace(0, 1, N); a = ang - bow * q ** 1.6; C = np.stack((np.cos(a) * q * R0, np.sin(a) * q * R0, np.sin(q * 7 - ang * 2) * 1.6 * q - dip * q * q), 1) + np.array(hand, float); G = np.abs(unit(np.gradient(C, axis=0))[:, 1:2]); return band(C, width, unit(np.array((0, .35, -.94)) + G * np.array((.75, 0, .1))))
def wound(hand, foe, r, turns, f, width, low=2, high=15, way=1, a0=None):      # from his hand to the foe and round it, f how much of the turns lies on
    d = math.hypot(foe[0] - hand[0], foe[1] - hand[1]); a0 = math.atan2(hand[1] - foe[1], hand[0] - foe[0]) + way * 1.2 if a0 is None else a0; around = turns * math.tau * r * f; L = d + around; q = np.linspace(0, 1, N) * L; C = np.zeros((N, 3))
    s0 = np.array((foe[0] + math.cos(a0) * r, foe[1] + math.sin(a0) * r, high)); t = np.clip(q / max(1, d), 0, 1)[:, None]; C = np.array(hand, float) * (1 - t) + s0 * t; C[:, 2] -= np.sin(t[:, 0] * math.pi) * d * .06; b = np.maximum(0, q - d) / r; on = q > d
    z = np.clip(b[on] / max(.1, turns * math.tau), 0, 1); r_ = r * (.86 + .28 * np.sin(z * math.pi)); C[on, 0] = foe[0] + np.cos(a0 + way * b[on]) * r_; C[on, 1] = foe[1] + np.sin(a0 + way * b[on]) * r_; C[on, 2] = high - (high - low) * np.clip(b[on] / max(.1, turns * math.tau), 0, 1); return band(C, width, (0, .2, -.98)), d / L
def column(hand, foot, top, r, turns, ang, width):   # the sleeve turns under him on its point: an open band from his hand down to the grass, wide above, narrow below
    q = np.linspace(0, 1, N); z = np.clip((q - .1) / .9, 0, 1); a = ang - turns * math.tau * z ** .85; r_ = r * (1.15 - .75 * z) ; C = np.stack((foot[0] + np.cos(a) * r_, foot[1] + np.sin(a) * r_, top * (1 - z) + 2 * z), 1); k = np.clip(q / .1, 0, 1)[:, None]; C = np.array(hand, float) * (1 - k) + C * k; return band(C, width, (0, .15, -.99))
