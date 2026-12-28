# w_sleeves_silk.py: the cloth of the look: a flat ribbon, narrow at the wrist, broad at its hem. silk(): one face or the other, each in flat steps, pleats
# that run along it, a hem with two corners | Silk: such a cloth on a man anywhere on the field (his own ground) | sheet(): the great cloth that falls on the big one
from w_sleeves_move import *
TONE = {1: dict(outer='Wyb', lining='bbn', rim='y', stitch='b'), 2: dict(outer='bnk', lining='rrw', rim='b', stitch='o'), 3: dict(outer='pnk', lining='yyb', rim='i', stitch='s')}
def silk(a, lit, K, w, nib, y0, t, lv, seed=1, z=None, sway=9, part=None):
    k = TONE[lv]; C, way = line(K, .45); L = way[-1]; q = way / max(1, L); X, Y = C[:, 0], y0 + C[:, 1] * TILT - C[:, 2]; T_ = lambda v: np.gradient(v); tx, ty = T_(X), T_(Y); l = np.maximum(1e-5, np.hypot(tx, ty)); tx, ty = tx / l, ty / l
    hw = np.array([w(v) for v in q]); th = np.radians(np.array([nib(v) for v in q]) + sway * np.sin(way / 13 - t * .17 + seed * 2)); nx, ny = np.cos(th), -np.sin(th); side = tx * ny - ty * nx; b = np.clip((way - L + 11) / 9, 0, 1) * .8; s0 = np.sign(side[np.searchsorted(way, max(0, L - 12))] + 1e-9); nx, ny = nx * (1 - b) - ty * s0 * b, ny * (1 - b) + tx * s0 * b; side = tx * ny - ty * nx
    M = max(7, int(hw.max() * 4.4)); v = np.linspace(-1, 1, M)[None, :]; W_, h, sd = way[:, None], hw[:, None], side[:, None]; s_ = np.sign(sd + 1e-9); PX, PY = X[:, None] + nx[:, None] * h * v - ty[:, None] * .8 * v * s_, Y[:, None] + ny[:, None] * h * v + tx[:, None] * .8 * v * s_
    n_ = lambda s: np.array([NUM[c] for c in k[s]]); br = np.abs(sd) + .22 * np.sin(W_ / 10 + seed * 1.7 - t * .1) + .16 * v * s_; idx = np.where(br > .8, 0, np.where(br > .36, 1, 2)); broad = np.abs(sd) * h
    for j, (v0, p) in enumerate(((-.42, 0), (.18, 2.2), (.58, 4.1))): on = (np.sin(W_ / 9.5 - t * .12 + p + seed) > (-.2, .15, .1)[j]) & (np.abs(v - v0 - .14 * np.sin(W_ / 14 + p)) * h < .6) & (broad > 2.6); idx = np.where(on, 2, idx)      # a pleat: it runs along, sinks away, comes back
    face = sd < 0; col = np.where(face, n_('outer')[idx], n_('lining')[idx]); left = L - W_; long_ = 1 if PY[-1, -1] >= PY[-1, 0] else -1
    if lv == 3: st = stars(W_, v, hw.max(), t, seed, 1.6); on = face & (broad > 1.4) & (np.abs(v) < .85); col = np.where(on & (st == 1), NUM['s'], np.where(on & (st == 2), NUM['W'], col))
    if L > 12: cut = .34 * hw[-1] * (1 - v * long_) + .9 * np.sin(v * 4.2 + t * .3 + seed); sew = (left > cut + 2.6) & (left < cut + 3.8) & (np.floor(v * hw[-1] * .9) % 2 == 0); col = np.where(sew, NUM[k['stitch']], col); col = np.where(left < cut + 1.1, NUM[k['rim']], col); col = np.where(left < cut, 0, col)
    d = np.repeat(C[:, 1:2], M, 1)
    if part: col = np.where(d >= 0, col, 0)
    put(a, lit, PX, PY, q[:, None] * (1 if z is None else z) + 0 * v, col, W_ + 0 * v, gap=6)
class Silk:
    """goal(t): places round his feet (along, depth, up), the wrist comes first by itself. to(): there in n frames, the hem lag later, a wave of hump px before it. after that every place hangs on a spring, softer to the hem"""
    def __init__(s, me, hand, goal, w, nib=80, seed=1, over=False, soft_=.10): s.me, s.n, s.goal, s.w, s.nib, s.seed, s.over, s.soft = me, hand, goal, w, const(nib), seed, over, soft_; s.p = None; s.k = s.T = 1; s.lag, s.hump, s.off = .5, 0, False; s.w0, s.nib0 = w, s.nib; s.shade = True
    def at(s, q): return ease(clip((s.k / s.T - s.lag * q) / max(.05, 1 - s.lag)))
    def mixed(s, f, g): v = [f(q) + (g(q) - f(q)) * s.at(q) for q in np.linspace(0, 1, 9)]; return lambda q: float(np.interp(q, np.linspace(0, 1, 9), v))
    def to(s, goal, n, lag=.5, hump=0, w=None, nib=None, over=None, soft_=.10): s.w0, s.nib0 = s.mixed(s.w0, s.w), s.mixed(s.nib0, s.nib); s.a = s.p.copy(); s.goal, s.T, s.k, s.lag, s.hump, s.soft = goal, n, 0, lag, hump, soft_; s.w = w or s.w; s.nib = s.nib if nib is None else const(nib); s.over = s.over if over is None else over; s.v[:] = 0; return s
    def step(s, t):
        me = s.me; x, y = me.hand(s.n); h0 = np.array([x - me.x, 0, me.y - y]); g = even([tuple(h0)] + s.goal(t)); q = np.arange(N_) / (N_ - 1)
        if s.p is None: s.p = g; s.v = np.zeros_like(g)
        elif s.k < s.T:
            s.k += 1; was = s.p; m = np.array([s.at(v) for v in q])[:, None]; s.p = s.a + (g - s.a) * m; s.p[:, 2] += s.hump * np.exp(-((q - s.k / s.T * 1.15) / .13) ** 2) * (s.k < s.T) * np.minimum(1, q * 5); s.v = (s.p - was) * .35
        else: k = (.5 - (.5 - s.soft) * q ** .6)[:, None]; s.v = (s.v + (g - s.p) * k) * .74; s.p = s.p + s.v
        s.p = s.p + (h0 - s.p[0]) * (np.clip(1 - np.arange(N_) / 3, 0, 1) ** 1.3)[:, None]; s.p[1:, 2] = np.maximum(s.p[1:, 2], .5)
    def world(s): return s.p + np.array([s.me.x, 0, 0])
    def screen(s, i=-1): x, d, u = s.p[i]; return s.me.x + x, s.me.y + d * TILT - u
    def ground(s, a):
        C = s.world(); hi = np.interp(np.linspace(0, N_ - 1, 90), range(N_), s.p[:, 2]); X, Y = C[:, 0], s.me.y + C[:, 1] * TILT; q = np.linspace(0, N_ - 1, 90); X, Y = np.interp(q, range(N_), X), np.interp(q, range(N_), Y); m = np.zeros((H, W), bool)
        for x, y, u, z in zip(X, Y, q / (N_ - 1), hi): r = s.w(u) * (1.1 - z / 26) - .8 + 1.2 * S(x * .5); m |= z < 20 and (np.abs(YY - y) < .4 + r * .34) & (np.abs(XX - x) < 1.5)
        a[m & GRASS(a)] = NUM['g']
    def draw(s, a, lit, t, part=None): m = [s.at(q) for q in np.linspace(0, 1, 9)]; mix = lambda f, g: (lambda q: f(q) + (g(q) - f(q)) * float(np.interp(q, np.linspace(0, 1, 9), m))); silk(a, lit, s.world(), mix(s.w0, s.w), mix(s.nib0, s.nib), s.me.y, t, s.me.level, s.seed, part=part)
def wear(c, me, silks):
    me.silks = silks; me.marks = []
    def back(a, t):
        [swept(a, x, d + (me.y - GY) / TILT, *r) for x, d, *r in me.marks]; [s.step(t) for s in silks if not s.off]; [s.ground(a) for s in silks if not s.off and s.shade]
        for s in silks:
            if not s.off and s.over is not True: s.draw(a, c.lit, t)
    def front(a, t):
        for s in silks:
            if s.off: continue
            if s.over is not False: s.draw(a, c.lit, t, s.over is None)
            if (t + s.seed * 7) % (23, 17, 8)[me.level - 1] == 0: X, Y = s.screen(); (fall(c, X, Y) if me.level == 3 else grass_cut(c, X, min(Y + 3, me.y + 6), 2, 1, s.seed) if s.p[-1][2] < 8 else None)
    c.back.append(back); c.front.append(front); return silks
PEAKS = ((-3, 0, 25), (9, 0, 27), (-9, 2, 17), (6, 4, 15))      # what stands under it: crown, horn, shoulders
def sheet(a, lit, y0, hand, fx, fd, t, out=1.0, fall_=0.0, stand=1.0, back_=0.0, kick=None, seed=3):
    """one great cloth from his fist (x, up) over the big one at fx, fd: out 0 to 1 it opens in the air, fall_ 0 to 1 it comes down, its middle first, stand: how much still
    stands under it, back_ 0 to 1 it runs back up his sleeve. the same cloth all the way: a net of places, lit by how it lies"""
    A, B = np.meshgrid(np.linspace(-1, 1, 300), np.linspace(-1, 1, 130), indexing='ij'); g = 1 - (1 - A) * max(.02, out * (1 - back_)); r_ = clip_v((g + .1) / 1.1); D = 25 * (1 - .62 * r_ ** 1.5) * (.3 + .7 * out) * (1 - .55 * back_) * (1 + .10 * np.sin(g * 9 + seed) + .07 * np.sin(g * 21)); R = np.where(g > 0, hand[0] - fx, 38 + 4 * np.sin(B * 5 + 1) + 2.5 * np.sin(B * 13)); X = fx + g * R
    air_u = hand[1] + 9 * np.sin(math.pi * clip_v((1 - g) / 1.7)) - 15 * clip_v(-g) ** 2 + 3.4 * np.sin(g * 7.5 + t * .33 + B * 1.2) * (1 - r_) + 2.4 * np.sin(B * 6 + g * 3 - t * .2) * (1 - r_ * .7) - 5 * B * B
    d = fd + B * D; top = np.zeros_like(X); th = np.arctan2(d - fd, X - fx); far = np.hypot(X - fx, (d - fd))
    for px, pd, pu in PEAKS + ((kick,) if kick else ()): top = np.maximum(top, pu * np.exp(-(np.hypot(X - fx - px, (d - fd - pd) * 1.15) / 13.5) ** 1.35))
    pleat = 2.6 * np.sin(th * 9 + 1.6 * np.sin(th * 2 + seed) + seed) * clip_v(far / 9) * clip_v(1.5 - far / 40) * (.35 + .65 * stand); low_u = np.maximum(.3, top * stand + pleat * .8 + 1.4 + 1.1 * np.sin(far / 3.4 + th * 3) * (1 - stand)); low_u = low_u + (hand[1] - low_u) * clip_v((g - .42) / .58) ** 1.7
    f = clip_v(fall_ * 1.7 - .7 * np.clip(far / 42, 0, 1)); f = f * f * (3 - 2 * f); U = air_u + (low_u - air_u) * f; Y = y0 + d * TILT - U
    ux, ud = np.gradient(U, axis=0) / np.maximum(.05, np.gradient(X, axis=0)), np.gradient(U, axis=1) / np.maximum(.05, np.gradient(d, axis=1)); face = np.gradient(X, axis=0) * np.gradient(Y, axis=1) - np.gradient(X, axis=1) * np.gradient(Y, axis=0) > 0; l = (.62 * ux + .28 * -ud + .75) / np.sqrt(1 + ux * ux + ud * ud)
    col = np.where(face, np.where(l > .985, NUM['i'], np.where(l > .72, NUM['p'], np.where(l > -.06, NUM['n'], NUM['k']))), np.where(l > .3, NUM['y'], NUM['b'])); q = hash_(np.floor(A * 46).astype(np.int64), np.floor(B * 26).astype(np.int64), seed); mid = (np.abs(A * 46 % 1 - .5) < .17) & (np.abs(B * 26 % 1 - .5) < .26); tw = (q * 9999 + t * .12) % 3
    col = np.where(face & (q < .15) & mid, np.where(tw < 1, NUM['W'], NUM['s']), col); hem = (np.abs(B) > .955) | (A < -.975); col = np.where(hem, np.where(np.floor(A * 60 + B * 9) % 3 == 0, NUM['s'], NUM['y']), col); put(a, lit, X, Y, d + U * .3, col, np.broadcast_to(d, d.shape) * .8, gap=9)
def clip_v(v): return np.clip(v, 0, 1)
def under_night(a, x, y, rx, ry, k=1.0, seed=9):      # the grass under it: night, stars in it, its rim torn
    m = np.hypot((XX - x) / rx, (YY - y) / ry) + .4 * (noise(XX / 5, YY / 3, seed) - .5) < k; g = m & GRASS(a); h = hash_(XX.astype(np.int64), YY.astype(np.int64), seed); a[g] = NUM['g']; a[g & (noise(XX / 7, YY / 3, seed + 1) > .62)] = NUM['n']; a[g & (h < .012)] = NUM['s']
