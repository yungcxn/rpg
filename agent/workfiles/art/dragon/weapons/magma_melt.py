# magma_melt.py: the melt of chapter magma, one engine for all of it. a body is a list of blobs and capsules, joined softly, so necks form and snap. THE rule is tone(): heat by age, less at the rim, streaks along the flow
# melt(): what lies (pool, lake, ridge). air(): what flies, never black. runs(): what is on a foe. SHARE: the measure (scratch magma/share.py). used by magma*.py only
import numpy as np
from arena import *
from breath_fire import nz, _R
from scipy.ndimage import distance_transform_edt as edt, gaussian_filter as blur, maximum_filter as most, binary_fill_holes as whole
fl = lambda v: math.floor(v + .5)
def B(x, y, r, heat=1., x1=None, y1=None, r1=None): return (x, y, r, x if x1 is None else x1, y if y1 is None else y1, r if r1 is None else r1, heat)
def grid(P, pad=5, sy=1.):
    if not P: return None
    x0 = min(min(p[0] - p[2], p[3] - p[5]) for p in P) - pad; x1 = max(max(p[0] + p[2], p[3] + p[5]) for p in P) + pad; y0 = min(min(p[1] - p[2] * sy, p[4] - p[5] * sy) for p in P) - pad; y1 = max(max(p[1] + p[2] * sy, p[4] + p[5] * sy) for p in P) + pad
    x0, x1, y0, y1 = max(-40, fl(x0)), min(240, fl(x1)), max(-90, fl(y0)), min(190, fl(y1)); return np.meshgrid(np.arange(x0, max(x1, x0 + 2)) * 1., np.arange(y0, max(y1, y0 + 2)) * 1.)
def union(P, X, Y, k=.9, sy=1.):                    # depth in px (over 0 inside) and heat; sy: how flat it lies
    S = np.zeros(X.shape); H = np.zeros(X.shape)
    for x, y, r, u, v, q, h in P:
        ex, ey = u - x, (v - y) / sy; L = ex * ex + ey * ey; dx, dy = X - x, (Y - y) / sy; t = np.clip((dx * ex + dy * ey) / L, 0, 1) if L > .01 else 0.; d = np.hypot(dx - t * ex, dy - t * ey) - (r + (q - r) * t); w = np.exp(np.clip(-k * d, -30, 30)); S += w; H += w * h
    return np.log(S + 1e-13) / k, H / (S + 1e-13)
def shift(M, dx, dy, fill=False):
    o = np.full(M.shape, fill); h, w = M.shape; o[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = M[max(0, -dy):h - max(0, dy), max(0, -dx):w - max(0, dx)]; return o
def ways(P, X, Y, sy=1., flow=(1, 0)):               # which way it runs at each px: a blob along flow and outward, a capsule along itself
    U = np.zeros(X.shape); V = np.zeros(X.shape); fx, fy = flow
    for x, y, r, u, v, q, h in P:
        ex, ey = u - x, v - y; L = math.hypot(ex, ey); dx, dy = X - x, Y - y; w = np.exp(np.clip(-.35 * (np.hypot(dx, dy / sy) - r), -20, 6))
        if L > 2: U += w * ex / L; V += w * ey / L
        else: m = np.maximum(1, np.hypot(dx, dy / sy)); k = np.clip(m / max(2, r), 0, 1) * .5; U += w * (fx + k * dx / m); V += w * (fy + k * dy / m)
    n = np.hypot(U, V) + 1e-9; return U / n, V / n
def streaks(X, Y, U, V, t=0., seed=0, long=11, speed=.35, fine=(.5, .62)):   # 0..1, drawn out along the way it runs, and carried along by it
    out = 0
    for ph in (0., .5):
        c = (t / 26 + ph) % 1; w = 1 - abs(2 * c - 1); m = (c - .5) * 26 * speed; S = 0
        for sg in (1, -1):
            x, y = X - U * m, Y - V * m
            for i in range(long): S = S + nz(x * fine[0] + seed * 7.3 + ph * 20, y * fine[1] + seed * 3.1); j, k = np.clip(np.rint(x - X[0, 0]).astype(int), 0, X.shape[1] - 1), np.clip(np.rint(y - Y[0, 0]).astype(int), 0, X.shape[0] - 1); x, y = x + sg * U[k, j] * 1.3, y + sg * V[k, j] * 1.3
        out = out + w * S / (2 * long)
    out = out - .85 * blur(out, 2.6)
    return np.clip((out - out.mean()) / (out.std() + 1e-6) * .25 + .5, 0, 1)
def depth(on, flat=1.5, near=17):                   # px from the rim, and the same as 0 rim .. 1 the heart of this piece: what is left hot last
    d = edt(np.pad(on, 1), sampling=(flat, 1))[1:-1, 1:-1]; m = blur(most(d, 2 * near + 1), near * .4); return d, np.clip(d / np.maximum(m, 1.5), 0, 1)
def joints(X, Y, seed, w=15, h=8.5):                # px to the next joint between plates that cooled apart: three always meet
    a, b = X / w + seed * 1.37 + .5 * nz(X * .3, Y * .4), Y / h + seed * .71 + .45 * nz(X * .3 + 9, Y * .4); i, j = np.floor(a), np.floor(b); E = []
    for p in (-1, 0, 1):
        for q in (-1, 0, 1): I, J = (i + p).astype(int), (j + q).astype(int); E.append(np.hypot((I + .15 + .7 * _rnd(I, J, 1) - a) * w, (J + .15 + .7 * _rnd(I, J, 2) - b) * h * 1.5))
    o = np.sort(np.stack(E), 0); return (o[1] - o[0]) * .5
def _rnd(i, j, s): return _R[(i * 7 + s * 13) & 63, (j * 5 + s * 29) & 63]
def tone(d, q, H, L, C, B=0.):
    """THE melt rule. d px from the rim, q 0 rim .. 1 heart, H heat by age 1 .. 0, L streaks along the flow, C px to a joint, B where the rim cools sooner (-.5 .. .5). it loses heat at its rim: skin (never before H .92) grows inward as one piece,
    what is open shrinks to the heart, at last the skin only stands apart along a few joints there. fresh: gold ribbons along the flow in orange, a red rim, no black"""
    H = np.clip(H, 0, 1); a = np.interp(H, (0, .2, .32, .5, .7, .84, .92), (1.6, 1.12, .92, .7, .42, .12, -.04)); m = np.maximum(.12, 1 - np.minimum(a, .9)); e = (q + B * np.interp(H, (.2, .4, .92), (0, .75, .6)) - a) / m; z = e + .3 * (L - .5) / m; shut = (z < 0) & (H < .92)
    f = .95 * q + np.interp(H, (.55, .72, .88, 1), (-.26, -.26, -.1, .04)) + 1.25 * (L - .5); k = np.clip((H - .55) / .31, 0, 1); z = z * (1 - k) + f * k
    g = np.where(z > .5, 's', np.where(z > .25, 'o', 'r'))
    w = np.interp(H, (.03, .12, .36, .52), (0, .5, .8, 0)); far = np.interp(H, (.03, .14, .42), (1, .56, .4)); on = shut & (C < w) & (q > far); hem = shut & ~on & (C < w + .9) & (q > far)
    g = np.where(shut, np.where(e > -.1, 'w', 'k'), g); g = np.where(hem, np.where(L > .5, 'r', 'w'), g); return np.where(on, np.where(q > far + .13, 's', 'o'), g), shut
def melt(P, X, Y, D, H, t, seed=0, flow=(1, 0), sy=.5, lip=1, near=17, L=None, C=None):   # a body that lies: the letters of the rule, folds in its skin across the flow, the lit edge, what it is thick
    on = D > 0; U, V = ways(P, X, Y, sy, flow); d, q = depth(on, near=near); gy, gx = np.gradient(blur(d, 1.)); n = np.hypot(gx, gy) + .05; m = np.sign(-gy * U + gx * V + 1e-6) * np.clip(1.15 - 1.5 * q, 0, 1) * 1.6; U, V = U + m * -gy / n, V + m * gx / n; U, V = blur(U, 1.2), blur(V, 1.2); n = np.hypot(U, V) + 1e-6; U, V = U / n, V / n   # along the rim it runs with the rim
    L = streaks(X, Y, U, V, t, seed, speed=.4) if L is None else L; C = joints(X, Y, seed) if C is None else C; g, shut = tone(d, q, H, L, C, nz(X * .17 + seed * 5.3, Y * .34 + 12) - .5); hot = ~shut
    front = -(gx * U + gy * V); fold = shut & (g == 'k') & (front > .15) & ((d + 1.6 * nz(X * .16 + seed, Y * .3)) % 3.7 < 1.05) & (d > 1.8) & (nz(X * .2 + 31, Y * .33 + seed) > .36); g = np.where(fold, 'w', g)
    top = on & ~shift(on, 0, 1); low = on & ~shift(on, 0, -1); side = on & (~shift(on, 1, 0) | ~shift(on, -1, 0)); lit = shift(top, 0, 1) & on & shut & (g == 'k') & (nz(X * .25 + seed, Y * .2) > .4)
    g = np.where(lit, 'n', g); g = np.where((top | side | low) & hot, np.where(top & (L < .62), 'w', 'r'), g); g = np.where((top | side | low) & shut, 'k', g); g = np.where(low & hot & (H < .97), 'w', g); g = np.where(on, g, ' ')
    for i in range(1, lip + 1): u = shift(low, 0, i) & ~on; g = np.where(u & (g == ' '), np.where(shift(shut, 0, i), 'k', 'w'), g)
    SHARE is not None and SHARE.append((t, [(g == k).sum() / max(1, (g != ' ').sum()) for k in 'sorwkn'])); return g
SHARE = None                                        # a list here: every melt() writes the time and the share of each tone, for the measure
def air(P, X, Y, D, H, t, seed=0, flow=(1, 0), near=9, thick=0):   # what flies, by the same rule and never cold: gold in the heart and in front, by its heat H down to red where it is drawn out behind, streaks along the way it flies
    on = D > 0; U, V = ways(P, X, Y, 1., flow); d, q = depth(on, 1, near); L = streaks(X, Y, U, V, t, seed, 7, .5); f = .8 * np.minimum(q, d / 2.2) + .16 + (.5 + .6 * thick) * (L - .5) - 1.25 * (1 - H); g = np.where(f > .5, 's', np.where(f > .22, 'o', 'r')); low = on & ~shift(on, 0, -1); g = np.where(low & (d < 1.5), np.where(f > .6, 'o', np.where(most(d, 5) > 2.2, 'w', 'r')), g); return np.where(on, g, ' ')
def cells(g, X, Y): x0, y0 = int(X[0, 0]), int(Y[0, 0]); yy, xx = np.nonzero(g != ' '); return {(x + x0, y + y0): g[y, x] for y, x in zip(yy.tolist(), xx.tolist())}
_TUFT = {}
_BLADE = ['g']
def tufts(sc):
    if id(sc.ground) not in _TUFT: _TUFT.clear(); im = sc.ground.convert('RGB'); p = im.load(); lawn = max(im.getcolors(), key=lambda q: q[0])[1]; _BLADE[0] = 'n' if lawn == RGB['g'] else 'g'; _TUFT[id(sc.ground)] = {(x, y) for x in range(im.width) for y in range(im.height) if p[x, y] == RGB[_BLADE[0]]}      # by night the lawn has the colour the blades have by day
    return _TUFT[id(sc.ground)]
def lamps(c): L = c.__dict__.setdefault('lamps', []); L[:] = [q for q in L if c.t - q[0] < 2]; return L
def glow(sc, x, y, r, k=1., seed=0, c=None):        # the grass beside it answers: blades gold, then orange; on the bare lawn a few torn dashes close by; c: he and the foes are lit by it too
    r *= k; T = tufts(sc); px = {}; c and lamps(c).append((c.t, x, y, r))
    for a in range(fl(x - r), fl(x + r) + 1):
        for b in range(fl(y - r * .55), fl(y + r * .55) + 1):
            d = math.hypot(a - x, (b - y) * 1.9) / max(1, r) + .4 * noise2(a // 2, b, seed)
            if (a, b) in T: px[a, b] = 's' if d < .85 else 'o' if d < 1.1 else _BLADE[0]
            elif d < .95 and noise2(a // 3, b, seed + 4) > .84: px[a, b] = 's' if d < .7 else _BLADE[0]
    px and sc.flat(Cell(px), 0, 0)
LIT = dict(k='w', w='r', r='o', u='o', n='r', b='o', y='s', o='s', j='o', g='o')
def rimmed(px, f, x, y, c, two=1.):                 # px of a body at x, y (f its way): the inner edge toward the melt takes its light
    L = [(u - x, v - y, r) for _, u, v, r in lamps(c) if abs(u - x) < r + 26 and abs(v - y) < r * .6 + 16]
    if not L: return px
    o = dict(px)
    for way in {(1 if dx > 0 else -1) for dx, dy, r in L if abs(dx) > 4} or {1, -1}:
        w = way * f; near_ = min(max(0, abs(dx) - r) for dx, dy, r in L); deep = 3 if near_ < 6 else 2
        for (a, b), v in px.items():
            if v == ' ' or any((a + w * i, b) not in px for i in range(1, deep)) and (a + w, b) in px and noise2(a, b // 2, 6) > .12: o[a, b] = LIT.get(v, v)
    return o
def runs(px, k, cold, seed, t):                     # melt on a body: two runs from its upper edge down, over what is blue or dark on it, 2 px wide, a dark edge on the one side, a drop at the end. his outline stays his
    o = dict(px); inner = {c for c in px if px[c] != ' ' and all(px.get((c[0] + a, c[1] + b), ' ') != ' ' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
    if not inner: return o
    rows = [b for b in range(-40, 3) if sum(q[1] == b for q in inner) >= 8]; X = [c[0] for c in inner]; x0, x1 = min(X), max(X); mid = (x0 + x1) // 2; dark = lambda x: sum((x + i, b) in inner and px[x + i, b] in 'nbywk' for i in (0, 1) for b in range(-22, 1)); hot = 1 - cold
    A = max(range(x0, mid), key=lambda x: (dark(x), -x), default=x0); E = max((x for x in range(x0, x1) if abs(x - A) > 6), key=lambda x: (dark(x), x), default=x1)
    for i, (x, n) in enumerate(((A, 1.), (E, .62))):
        col = [b for a, b in inner if a in (x, x + 1)]
        if not col: continue
        y0, y1 = max(min(col), rows[0] if rows else -40), max(col); end = y0 + fl((y1 - y0) * min(1, n * (.45 + .55 * k) * k ** .3)); bend = 0
        for b in range(y0, end + 1):
            bend = (b - y0 + i * 3) // 5 % 2; W = (0, 1, 2) if end - b < 3 and end - y0 > 4 else (0, 1)
            for a in W:
                c = (x + bend + a - (len(W) == 3), b)
                if c in inner: o[c] = ('s' if hot > .5 else 'o' if hot > .3 and a == 0 else 'k')
            c = (x + bend + 2, b); c in inner and o.__setitem__(c, 'w' if hot > .3 else 'k')
        if hot <= .3: c = (x + bend, fl(lerp(y0, end, .6))); c in inner and o.__setitem__(c, 'o')
    return o
class Foe(Foe):
    """a foe that the melt lights, coats (coat 0..1, going cold) and lets in (sink px)"""
    def __init__(s, *k, **w): s.sink = 0; s.coat = 0.; s.cold = 0.; s.hit_ = None; super().__init__(*k, **w)
    def cell(s):
        q = super().cell(); px = rimmed(q.px, s.f, s.x, s.y, s.c)
        if s.coat <= 0: s.hit_ = None
        else: s.hit_ = s.c.t if s.hit_ is None else s.hit_; px = runs(px, s.coat * min(1, (s.c.t - s.hit_ + 2) / 9), s.cold, fl(s.x0_ if hasattr(s, 'x0_') else 7), s.c.t)
        if s.sink: px = {(a, b + fl(s.sink)): v for (a, b), v in px.items() if b + s.sink <= 0}
        return Cell(px, q.glow)
def cooling(age, life=150): return max(0., min(1., 1.05 * math.exp(-age / (life * .43)) + .04))
class Pool:
    """what lies on the ground: pools, strokes, a lake. pour(x, y, r) adds to it, it spreads in toes by itself; stir(x, y, r) breaks its skin. life: frames till the grass has it back"""
    def __init__(s, c, life=150, seed=1, slow=1., flow=(1, .15)): s.flow = flow; s.spit = None; s.c, s.life, s.seed, s.slow, s.P, s.stirs, s.breaks, s.rnd, s.z = c, life, seed, slow, [], [], [], random.Random(seed), 0; c.each.append(s.draw)
    def pour(s, x, y, r, toes=5, way=None, grow=5, wait=0, spread=1., wide=360, life=0):
        t0 = s.c.t + wait - (life and s.life - life); s.P.append(dict(x=x, y=y, r=r, t=t0, grow=grow, dx=0, dy=0, toe=False)); n = toes; a0 = s.rnd.random() * 360
        for i in range(n):
            a = (way if way is not None else a0) + ((i + .5) / n - .5) * wide + s.rnd.uniform(-.4, .4) * wide / max(1, n); a = math.radians(a); l = r * s.rnd.choice((.05, .2, .35, .5, .8)) * spread * (.75 + .5 * math.cos(a - math.atan2(s.flow[1], s.flow[0])) * (way is None))
            s.P.append(dict(x=x, y=y, r=r * s.rnd.uniform(.17, .3) + .7, t=t0 + 3 + s.rnd.randrange(7), grow=s.rnd.randrange(14, 34), dx=math.cos(a) * (r * .72 + l), dy=math.sin(a) * (r * .72 + l) * .5, toe=True, bow=s.rnd.uniform(-.4, .4), root=r))
    def stir(s, x, y, r, n=26): s.stirs.append((x, y, r, s.c.t, n))
    def crack(s, x, y, r, n=60, way=1):             # the skin breaks from one side: three or four large plates, two of them tipped up; the cracks between them are thin and meet
        q = s.rnd; K = [(x - r * .5, y - r * .1, .15, 2.2, 1.), (x + r * .12, y + r * .17, 0., .4, .85), (x + r * .6, y - r * .12, -.13, 1.8, 1.15)] + ([(x + r * 1.02, y + r * .14, 0., .4, .9)] if r > 36 else []); K = [(a + q.uniform(-2, 2), b + q.uniform(-1, 1), c_, d, e) for a, b, c_, d, e in K]; s.breaks.append((x, y, r, s.c.t, n, way, K))
    def body(s, t):
        out = []
        for p in s.P:
            a = t - p['t']
            if a < 0: continue
            k = 1 - (1 - min(1, a / p['grow'])) ** (3 if not p['toe'] else 2.2); h = cooling(a * s.slow - (6 if p['toe'] else 0), s.life); end = max(0, (a - s.life + 26) / 26); r = p['r'] * (1 - end)
            if end >= 1: continue
            if not p['toe']: r *= .36 + .5 * k + .14 * math.sin(min(1, a / 8) * math.pi); out.append(B(p['x'], p['y'], r, h)); continue
            x, y = p['x'] + p['dx'] * k, p['y'] + p['dy'] * k; m = .55; bx, by = p['x'] + p['dx'] * k * m - p['dy'] * p['bow'] * 1.4 * k, p['y'] + p['dy'] * k * m + p['dx'] * p['bow'] * .4 * k
            w = p['root'] * .52 * (1 - end); out += [B(p['x'], p['y'], w, h, bx, by, (w + r) * .56), B(bx, by, (w + r) * .56, h, x, y, r)]; out.append(B(x, y, r * (.9 + .2 * k), min(1, h + .22 * (a < p['grow'] * 1.5))))
        return out
    def heat_at(s, x, y): return max([p[6] for p in s.body(s.c.t) if math.hypot(p[0] - x, (p[1] - y) * 2) < p[2] + 2], default=-1)
    def draw(s, sc, t):
        P = s.body(t)
        s.P = [p for p in s.P if t - p['t'] < s.life]
        if not P: return
        X, Y = grid(P, 6, .5); D, H = union(P, X, Y, .7, .5); D = D - .3 + (nz(X * .17 + s.seed, Y * .34) - .5) * 3.6; D = np.where(whole(D > 0) & (D <= 0), .5, D); C = None; s.stirs = [q for q in s.stirs if t - q[3] < q[4]]
        for x, y, r, t0, n in s.stirs:
            k = (t - t0) / n; d = np.hypot(X - x, (Y - y) * 2); w = np.clip(1.5 - d / (r * min(1, .35 + (t - t0) / 6)), 0, 1) * (1 - k ** 2); H = np.minimum(1, H + w * .85)
        for x, y, r, t0, n, way, K in [q for q in s.breaks if t - q[3] < q[4]]:
            a = t - t0; d = np.hypot(X - x, (Y - y) * 2) + (nz(X * .3, Y * .5) - .5) * 5; run = np.clip((a * 7 - (X - x + r) * way) / 14, 0, 1); on = (d < r * 1.25) & (run > .02); H = np.where(on, np.maximum(H, .97 * run * (1 - max(0, (a / n - .45) / .55) ** 2)), H)
        s.breaks = [q for q in s.breaks if t - q[3] < q[4]]
        g = melt(P, X, Y, D, H, t, s.seed, s.flow, C=C)
        for q in s.breaks: g = s.plates(g, X, Y, D, t, *q)
        burnt = (D <= 0) & (D > -2.6) & (nz(X * .45 + 3, Y * .8) + D * .12 > .36); sc.flat(Cell(cells(np.where(burnt, np.where((D > -1.6) & (nz(X * .7, Y * .9 + 8) > .55), 'w', 'g'), ' '), X, Y)), 0, 0); sc.put(Cell(cells(g, X, Y), True), 0, 0, shadow=False, z=s.z - 300)
        wet = [p for p in s.P if not p['toe'] and p['r'] > 4 and 3 < t - p['t'] < s.life * .4]   # while it is open it spits: a drop out of the heart now and then
        if wet and (t * 5 + s.seed) % 4 == 0: s.spit = s.spit or Spray(s.c, .4, seed=s.seed); k = s.spit.rnd; p = k.choice(wet); s.spit.add(p['x'] + k.uniform(-.6, .6) * p['r'], p['y'] + k.uniform(-.2, .2) * p['r'], 1, k.uniform(.6, 1.3), k.uniform(-.5, .5), 0, k.uniform(1.3, 2.4))
        hot = [p for p in P if p[6] > .45]
        for p in hot[::2]: glow(sc, p[0], p[1], p[2] + 8, .7 + .3 * p[6], s.seed, s.c)
    def plates(s, g, X, Y, D, t, x, y, r, t0, n, way, K):   # the skin in a few flat pieces, each tipped its own way, its upper edge in the light, its thickness below, melt between them; they drift apart and go under
        a = t - t0; E = np.stack([np.hypot(X - k[0], (Y - k[1]) * 2.3) for k in K]); near_ = E.argmin(0); o = np.sort(E, 0); rim = (o[1] - o[0]) * .5 + (nz(X * .3 + 5, Y * .4) - .5) * .9; h, w = X.shape
        for i in sorted(range(len(K)), key=lambda i: K[i][1]):
            u, v, tip, up, slow = K[i]; e = max(0, min(1, (a - (u - x + r) * way / 7) / 9)); sunk = max(0, min(1, (a * slow / n - .42) / .5))
            if sunk >= 1: continue
            base = (near_ == i) & (D > 1.2) & (E[i] < r * .95) & (rim > .8 * e + 7 * sunk); lean = np.rint(tip * e * (X - u) - up * e + 2.5 * sunk).astype(int); yy = np.clip(np.arange(h)[:, None] - lean, 0, h - 1); on = np.take_along_axis(base, yy, 0); on = blur(on * 1., .8) > .5
            low = shift(on, 0, 1) & ~on; top = on & ~shift(on, 0, 1); g = np.where(low & (e > .2), 'w', g); g = np.where(on, 'k', g); g = np.where(shift(top, 0, 1) & on & (abs(tip) > 0) & (e > .3), 'n', g); g = np.where(top & (e > .3), 'n', g)
        return g
def stroke(pool, x, y, way=1, k=1., wait=0, toes=3):  # what one throw of the mane leaves: one broad mass, wider than high, heaviest in the middle; its far edge alone runs out in a few toes of unlike length
    rnd = random.Random(fl(x * 7 + y * 3 + way))
    for i, (a, b, r) in enumerate(((-14, -5, 8.5), (-6, 3.5, 11.), (5, -4.5, 11.5), (12, 4.5, 10.5), (1, 8., 8.5), (-1, -8.5, 7.))): pool.pour(x + a * k + rnd.uniform(-1.5, 1.5), y + b * way * k, r * k, 0, wait=wait + i // 2, grow=7)
    for i in range(toes):
        u = (i + .5) / toes - .5 + rnd.uniform(-.1, .1); l = (6, 15, 9, 20, 4)[(i * 2 + fl(x)) % 5] * k; b = y + u * 24 * k; a = x + (18 - 24 * u * u) * k; t0 = pool.c.t + wait + 2 + rnd.randrange(5)
        pool.P.append(dict(x=a - 3 * k, y=b, r=rnd.uniform(1.7, 2.9) * k, t=t0, grow=rnd.randrange(12, 26), dx=l, dy=u * 5 + rnd.uniform(-1, 1), toe=True, bow=rnd.uniform(-.25, .25), root=5.5 * k))
class Spray:
    """what flies: drops on their own fall, each stretched along its way; close ones hang together in threads. pool: where they fall they lie"""
    def __init__(s, c, z=3, pool=None, g=.34, seed=2, long=None): s.long = long; s.c, s.z, s.pool, s.g, s.P, s.rnd, s.seed = c, z, pool, g, [], random.Random(seed), seed; c.each.append(s.draw)
    def add(s, x, y, up, r, vx=0., vy=0., vu=0., heat=1., wait=0, lie=0., cb=None): s.P.append(dict(x=x, y=y, up=up, r=r, vx=vx, vy=vy, vu=vu, h=heat, w=wait, lie=lie, t=0, cb=cb))
    def crown(s, x, y, n, power, r=2., way=None, wide=360, heat=1., lie=.0, up=1.):
        for i in range(n):
            a = math.radians((way or 0) + ((i + s.rnd.random()) / n - .5) * wide); v = power * s.rnd.choice((.6, .9, 1.2, 1.5)); u = power * up * s.rnd.choice((.45, .7, 1., 1.4))
            for j in range(3): k = 1 - j * .3; s.add(x + math.cos(a) * 3, y + math.sin(a) * 1.5, 1, r * (.8, .3, .25)[j] * s.rnd.uniform(.8, 1.1), math.cos(a) * v * k, math.sin(a) * v * .5 * k, u * k, heat, i % 3, lie if j == 1 else 0)
    def spout(s, x, y, vx, vy, vu, r, n=7, lie=0., wait=0, cb=None):   # one jet: a heavy lump first, after it the slower ones on the same thread; they hang, thin, snap and fall
        for i in range(n): s.add(x, y, 1, r * (.95 if i == 0 else .3 + .36 * (i % 3 == 2)), vx * (1 - i * .08), vy * (1 - i * .08), vu * (1 - i * .085), 1, wait + i, lie if i == 0 else 0, cb if i == 0 else None)
    def draw(s, sc, t):
        out = []; sh = {}
        for p in s.P:
            if p['w'] > 0: p['w'] -= 1; continue
            p['t'] += 1; p['x'] += p['vx']; p['y'] += p['vy']; p['up'] += p['vu']; p['vu'] -= s.g; p['h'] *= .986
            if p['up'] <= 0:
                p['dead'] = True; s.pool and p['lie'] and s.pool.pour(p['x'], p['y'], p['lie'], 0, life=40); p['cb'] and p['cb'](p); continue
            st = 1.7 if s.long is None else min(1.7, s.long * p['r'] / (math.hypot(p['vx'], p['vy'] - p['vu']) + .01)); out.append((p['y'], B(p['x'], p['y'] - p['up'], p['r'], p['h'], p['x'] - p['vx'] * st, p['y'] - p['up'] - (p['vy'] - p['vu']) * st, p['r'] * .45)))
            for a in range(-fl(p['r']), fl(p['r']) + 1): sh[fl(p['x']) + a, fl(p['y'])] = 'g'
        s.P = [p for p in s.P if not p.get('dead')]; sh and sc.flat(Cell(sh), 0, 0)
        if not out: return
        Yb = max(y for y, _ in out); Q = [b for _, b in out]; X, Y = grid(Q, 4); D, H = union(Q, X, Y, 2.); g = air(Q, X, Y, D, H, t, s.seed, (0, -1)); px = cells(g, X, Y); sc.put(Cell({(x, y - fl(Yb)): v for (x, y), v in px.items()}, True), 0, fl(Yb), shadow=False, z=s.z)
class Ball:
    """one lump on its way: soft, gold in front, its hind end drawn out in lobes, a thread behind it that sags and snaps. to x, y in n frames over a bow high; land(ball) when it is there"""
    def __init__(s, c, x, y, up, x1, y1, n, high, r, land=None, z=3, seed=1, spin=16, thread=1.):
        s.c, s.a, s.b, s.n, s.high, s.r, s.land, s.z, s.seed, s.spin, s.i, s.way, s.done, s.thread = c, (x, y, up), (x1, y1, 0), n, high, r, land, z, seed, spin, 0, [], False, thread; s.f = 1 if x1 >= x else -1; s.cut = 0; s.x, s.y, s.up = x, y, up; s.shed = Spray(c, z - .1, seed=seed); s.clots = [(seed * 1.9 + i * 2.6, (.85, .6, .3)[i], (.32, .22, .16)[i]) for i in range(3 if r > 4 else 2)]; c.each.append(s.draw)
    def draw(s, sc, t):
        if s.done:
            s.cut += 1
            if s.cut > 6: return
        else:
            s.i += 1; k = s.i / s.n; s.x, s.y, s.up = [lerp(a, b, k) for a, b in zip(s.a, s.b)]; s.up += s.high * 4 * k * (1 - k); s.way.append([s.x, s.y, s.up, 0.])
            if s.i >= s.n: s.done = True; s.land and s.land(s)
        if s.thread and s.i % 3 == 2 and s.i > 4 and not s.done: q = s.way[-min(len(s.way), 5)]; s.shed.add(q[0], q[1], q[2], s.r * (.2, .13, .26)[s.i // 3 % 3] + .4, (q[0] - s.way[0][0]) / s.n * .12, 0, -.3, .97)      # the thread snaps: this one falls by itself
        for q in s.way: q[3] += .16 + q[3] * .14; q[2] = max(0, q[2] - q[3])
        r = s.r; W = s.way[-10:][::-1] if not s.done else s.way[-10 + s.cut:][::-1]; Q = []; base = fl(s.y); hx, hy = (s.way[-1][0] - s.way[-2][0], s.way[-1][1] - s.way[-1][2] - s.way[-2][1] + s.way[-2][2]) if len(s.way) > 1 else (s.f, 0); l = math.hypot(hx, hy) or 1; hx, hy = hx / l, hy / l
        if s.thread:
            for i, (p, q) in enumerate(zip(W, W[1:])):   # threads out of its hind end, unlike in length, that waver, thin and tear into drops
                for j, (far, off, thick) in enumerate(((6, .1, .9), (4, .6, .7), (3, -.62, .6))[:3 if r > 3 else 1]):
                    if i > far or i > far * .5 and (i + s.seed + j) % 3 != 0: continue
                    a, b = [off * r * (1 - i * .06) + (.25 + .1 * i) * math.sin(k * .9 + s.seed + j * 2) for k in (s.i - i, s.i - i - 1)]; w = (.5 + r * .11) * s.thread * thick * (1 - .06 * i) + (.9 if i > far * .5 else 0); Q.append(B(p[0] - hy * a, p[1] - p[2] + hx * a, w, .84 - i * .06, q[0] - hy * b, q[1] - q[2] + hx * b, max(.4, w * .6)))
        if s.done and s.cut == 0: s.cut = 1; Q += [B(s.x - r * 1.5, s.y, r * .5, .95, s.x + r * 1.7, s.y, r * .55), B(s.x, s.y - 1, r * .8, 1.05)]   # it bursts flat
        if not s.done:
            cx, cy = s.x, s.y - s.up; Q.append(B(cx, cy, r * 1.08, 1.08, cx - hx * r * .2, cy - hy * r * .2, r)); L = min(1, s.i / 4)
            for i, (side, back, w) in enumerate(((.6, 1.1, .42), (-.62, 1.4, .34), (.1, 1.8, .3))): m = side + .16 * math.sin(s.i * .8 + i * 2 + s.seed); b = back * (1 + .15 * math.sin(s.i * .6 + i * 1.7)) * L; Q.append(B(cx - hy * m * r * .8 - hx * r * .3, cy + hx * m * r * .8 - hy * r * .3, r * w * 1.15, .9, cx - hy * m * r - hx * r * b, cy + hx * m * r - hy * r * b, r * w * .35))
        if Q: X, Y = grid(Q, 4); D, H = union(Q, X, Y, 1.3); g = air(Q, X, Y, D, H, t, s.seed, (hx, hy), 9, .9); g = g if s.done or s.i < (6, s.n * .6)[s.a[2] == 14] else s.black(g, X, Y, D, hx, hy); sc.put(Cell({(x, y - base): v for (x, y), v in cells(g, X, Y).items()}, True), 0, base, shadow=False, z=s.z)
        if s.done: return
        rr = r * (1 - min(.45, s.up / 160)); sc.flat(Cell({(a, b): 'g' for a in range(-fl(rr), fl(rr) + 1) for b in (-1, 0, 1) if abs(a) + abs(b) * 2 <= rr}), s.x, s.y); s.up < 26 and glow(sc, s.x, s.y, r + 11 - s.up * .2, 1, s.seed, s.c)
    def black(s, g, X, Y, D, hx, hy):               # clots of skin ride in it, turn with it, torn, lit on the side of the heart
        for i, (a, far, w) in enumerate(s.clots):
            a += s.i * .16 * s.f; x = s.x + math.cos(a) * far * s.r - hx * s.r * (-.1, 1.1, 2.)[i]; y = s.y - s.up + math.sin(a) * far * s.r * .8 - hy * s.r * (-.1, 1.1, 2.)[i]; r = max(1.1, w * s.r); u, v = (X - x) * hx + (Y - y) * hy, -(X - x) * hy + (Y - y) * hx
            d = np.hypot(u * .5, v + .22 * u * math.sin(a)) + (nz(X * .7 + i * 5 + s.i * .05, Y * .7) - .5) * 2.2; g = np.where((d < r) & (D > .2), 'k', np.where((d < r + .7) & (D > .2) & (g == 's'), 'r', g))
        return g
class Ridge:
    """a low ridge that stays, x0..x1 along y: black skin, one torn hot crack along it, toes at its foot, ends that run out thin. way: the side the lane is on (1 below it). rise(): the melt comes up out of the crack as a torn sheet, bends over the lane and lies there"""
    def __init__(s, c, x0, x1, y, high=10, seed=1, wait=0, pool=None, way=1, run=0):
        s.c, s.x0, s.x1, s.y, s.high, s.seed, s.t0, s.way, s.end, s.up, s.run, s.pool, s.zip = c, x0, x1, y, high, seed, c.t + wait, way, None, None, run, pool, 0; s.arms = [fl(x0 + (x1 - x0) * k) for k in (.24, .47, .71)]; s.gave = None; s.spit = Spray(c, .4, seed=seed); c.each.append(s.draw); s.gaps = [(x0 + (x1 - x0) * k + 5 * math.sin(seed * 3 + k * 9), w) for k, w in ((.33, 9), (.72, 4))] if way < 0 else []; rnd = random.Random(seed); n = max(2, fl((x1 - x0) / 11)); m0 = len(pool.P) if pool else 0; pool and way > 0 and [pool.pour(x0 + 5 + (x1 - x0 - 10) * (i + rnd.uniform(-.3, .3)) / n, y + rnd.uniform(-1, 1), rnd.uniform(1.6, 2.8), 2, way=90 if rnd.random() < .7 else -90, wide=100, spread=2.4, wait=wait + 6 + fl(run * i / n), life=pool.life) for i in range(n + 1)]; s.toes = pool.P[m0:] if pool else []
    def line(s, x): return s.y + 2.2 * math.sin(x * .07 + s.seed * 1.7) + 1.1 * math.sin(x * .19 + s.seed)
    def whole_(s, x): return min([max(0., min(1, (abs(x - g) - w) / 3)) for g, w in s.gaps], default=1.)      # the near wall is broken: gaps in it, 0 in one .. 1
    def tall(s, x, t):
        a = t - s.t0 - s.run * (x - s.x0) / max(1, s.x1 - s.x0); k = max(0, min(1, a / 7)); e = min(1, (x - s.x0) / 13, (s.x1 - x) / 16) ; sink = 1 if s.end is None else max(0, 1 - (t - s.end) / 7); sink *= 1 if s.gave is None else 1 - .45 * min(1, max(0, t - s.gave) / 7); return s.whole_(x) * s.high * max(0, e) ** .7 * (.5 + .55 * float(nz(np.array(x * .13 + s.seed * 5), np.array(2.))) + .6 * float(nz(np.array(x * .37 + s.seed * 3), np.array(5.)))) * (k * (2 - k)) * sink + (2.4 * math.sin(k * math.pi)), a
    def rise(s, reach, high, n=5, hold=4): s.up = (s.c.t, reach, high, n, hold); s.gave = s.c.t
    def hot(s): return s.end is None and s.c.t > s.t0 + 6
    def draw(s, sc, t):
        if t < s.t0 or s.end is not None and t - s.end > 20: return
        if s.end is not None:
            for q in s.toes: q['t'] = min(q['t'], s.end - s.pool.life + 5)
            if t - s.end > 5:                       # sunk: flat torn shreds of it along the line, unlike, each draws in on itself
                k = (t - s.end - 5) / 15; g = {}; x = s.x0 + 6
                while x < s.x1 - 8:
                    q = noise2(fl(x), 3, s.seed); l = 5 + 15 * q; m = x + l * .5; Y = fl(s.line(x) + 7 * noise2(fl(x), 5, s.seed) - 2); a, b = lerp(x, m, k), lerp(x + l, m, k); g.update({(i, Y + j - (i > m) * (q > .5)): 'kw'[j] for i in range(fl(a), fl(b)) for j in range(1 + (l > 14 and i < m - 1))}); x += l + 4 + 12 * noise2(fl(x), 8, s.seed)
                sc.flat(Cell(g), 0, 0); return
        yb = fl(s.y); X, Y = np.meshgrid(np.arange(fl(s.x0) - 2, fl(s.x1) + 3) * 1., np.arange(yb - s.high * 2 - 4, yb + 8) * 1.); xs = X[0]; T = [s.tall(x, t) for x in xs]; h = np.array([q[0] for q in T]); a = np.array([q[1] for q in T]); y0 = np.array([s.line(x) for x in xs]); foot = 1.2 + 4.2 * np.clip(nz(xs * .19 + s.seed, xs * 0 + 3) - .42, 0, 1) * np.minimum(1, h / 5) * 1.6
        on = (h > 1.1) & (Y > y0 - h) & (Y <= y0 + foot); H = np.broadcast_to(1.04 * np.exp(-np.maximum(0, a - 5) / 15) + .22, X.shape); H = H if s.gave is None else np.minimum(H, max(.2, .6 - (t - s.gave) / 20)); H = np.clip(H, 0, 1) if s.end is None else np.minimum(H, max(.05, .4 - (t - s.end) / 60))
        zig = np.abs(((xs * .062 + s.seed * .37 + .3 * nz(xs * .11, xs * 0 + 2)) % 1) - .5) * 4 - 1; mid = y0 - h * .36 + zig * np.minimum(2.2, h * .22); shut = nz(xs * .13 + s.seed * 3, xs * 0 + 7) > .62; C = np.abs(Y - mid) * (1.2 + .35 * np.sin(xs * .3 - t * .11)) + shut * 2.
        for x in s.arms: k = Y - np.interp(x, xs, mid); C = np.minimum(C, np.where((k > 0) & (k < s.high * .55), np.abs(X - x - k * (.7 if x % 2 else -.8)) * 1.3, 9))
        px = cells(melt([B(s.x0, s.y, 4, 1, s.x1, s.y, 4)], X, Y, np.where(on, 1., 0.), H, t, s.seed, (1, 0), 1., 1, 8, C=C), X, Y); px = {(x, y - yb): v for (x, y), v in px.items()}
        sc.put(Cell(px, True), 0, yb, shadow=False, z=.3); s.end is None and [glow(sc, x, s.y + 1, 13, .8 + .1 * math.sin(t * .2 + x), s.seed, s.c) for x in range(fl(s.x0) + 8, fl(s.x1) - 4, 13)]
        if s.end is None and (t * 7 + s.seed) % (1 if t - s.t0 < 22 else 9) == 0: k = s.spit.rnd; x = lerp(s.x0 + 12, lerp(s.x0 + 14, s.x1 - 12, min(1, (t - s.t0) / max(1, s.run + 4))), k.random()); s.spit.add(x, s.line(x), s.high * .5, k.uniform(.6, 1.2), k.uniform(-.5, .5), 0, k.uniform(1.2, 2.3) * (1.35 if t - s.t0 < 22 else .8))
        if s.up: s.sheet(sc, t, yb)
    def sheet(s, sc, t, yb):                        # one low wave rolls out over the ground to the middle: a thick torn crest in front, a thinning back, bare grass behind it. it is gone where it meets the other: there it lies
        t0, reach, high, n, hold = s.up; a = t - t0; gone = max(0, (a - n - hold) / 4)
        if gone >= 1: s.up = None; return
        yb_ = fl(s.y); X, Y = np.meshgrid(np.arange(fl(s.x0) - 4, fl(s.x1) + 5) * 1., np.arange(yb_ - reach - 26, yb_ + reach + 26) * 1.); xs = X[0]; v1 = nz(xs * .11 + s.seed * 5, xs * 0 + 4); v2 = nz(xs * .34 + s.seed * 3, xs * 0 + 11); v3 = nz(xs * .42 + s.seed, xs * 0 + 17)
        end = np.clip(np.minimum((xs - s.x0 + 2) / 16, (s.x1 + 2 - xs) / 16), 0, 1) ** .6 * np.array([s.whole_(x) for x in xs]); k = np.clip((a + 1 - 1.5 * v1 - s.zip * (xs - s.x0)) / n, 0, 1) ** 1.25; front = s.way * reach * k * (.82 + .3 * v1) * (.6 + .4 * end); mid = np.array([s.line(x) for x in xs]) - 1 + front
        up = high * (.55 + .7 * v2) * np.sin(math.pi * np.clip(.16 + .62 * k, 0, 1)) * end * (1 - gone); lead = (2. + 5.5 * np.clip(v3 - .42, 0, 1) * 1.7) * end; back = (3.5 + 4.5 * v2) * end * (1 - .5 * gone)
        top, low = (mid - up - back, mid + lead) if s.way > 0 else (mid - up - lead, mid + back * .7); on = (Y >= top) & (Y <= low) & (k > .04) & (end > .12); q = np.where(on, (Y - top) / np.maximum(1, low - top), 0); q = q if s.way > 0 else 1 - q
        L = nz(X * .3 + s.seed, (Y - mid) * .13 + 3 + a * .12); f = 1.15 * q + .8 * (L - .5) - .5 * gone; g = np.where(f > .52, 's', np.where(f > .24, 'o', 'r')); hole = on & (q < .5) & (L < .4) & (q > .06); g = np.where(on & ~hole, g, ' '); edge = on & ~shift(on, 0, -1); g = np.where(edge & (g != ' '), 'r', g); g = np.where(on & ~shift(on, 0, 1) & (g != ' '), 'r' if s.way > 0 else 'w', g)
        base = fl(s.y + 6 + reach * .7) if s.way > 0 else fl(s.y - reach * .35); sc.put(Cell({(x, y - base): v for (x, y), v in cells(g, X, Y).items()}, True), 0, base, shadow=False, z=0); [glow(sc, x, float(np.interp(x, xs, mid)), 12, 1, s.seed, s.c) for x in range(fl(s.x0) + 6, fl(s.x1), 14)]
class Fling:
    """a wave of melt: three tongues side by side, unlike. each comes up off the ground on threads, thickens into a roll and bends over ahead; from the roll runs hang, no two as long, clots of black skin are carried in it. it only ever falls: where it is down it lies flat and torn, gone in 20 frames
    from x0 to x1 in n frames, half as wide as it is across the way, up at the start; touch(foe) when the front is at him; pool: it stays there"""
    def __init__(s, c, x0, y, x1, n, half, r, up=12, seed=1, tilt=0., touch=None, land=None, y1=None, long=1., pool=None):
        s.c, s.x0, s.y0, s.y1, s.x1, s.n, s.half, s.r, s.up, s.seed, s.tilt, s.touch, s.land, s.long, s.pool = c, x0, y, y if y1 is None else y1, x1, n, half, r, up, seed, tilt, touch, land, long, pool; s.drops = Spray(c, 2, seed=seed, long=1.4); s.i, s.done, s.met = 0, 0, set(); s.x = x0; c.each.append(s.draw); s.k = k = random.Random(seed)
        s.tongues = [(dy * half * .62, q * k.uniform(.92, 1.08), lag, [(u + k.uniform(-.05, .05), k.choice((.25, .45, .7, 1.15)), k.uniform(.7, 1.3)) for u in (.1, .22, .36, .45, .58, .66, .78, .86)], [(k.uniform(.5, 1.5), k.uniform(-.5, .5), k.uniform(.6, 1.1)) for _ in range(4)]) for dy, q, lag in ((-.6, .88, .08), (.05, 1.06, 0.), (.6, .72, .16))[half < 16:]]
        s.lie = [(k.uniform(-1.5, .25), k.uniform(-.6, .6), k.uniform(2.2, 4.6), k.uniform(4, 11)) for _ in range(7)]
    def draw(s, sc, t):
        if s.done > 21: return
        s.i += 1; k = min(1, s.i / s.n); f = 1 if s.x1 > s.x0 else -1; e = 1 - (1 - k) ** 1.4; s.x = lerp(s.x0, s.x1, e); y = lerp(s.y0, s.y1, e); up = s.up * (1 - k ** 1.8) + 2
        if k >= 1:
            s.done += 1
            if s.done == 1: s.land and s.land(s); s.pool and [s.pool.pour(s.x - f * (4 + 9 * i), y + (3, -4, 2)[i], s.r * (1.7, 1.5, 1.2)[i], 2, life=50, way=0 if f > 0 else 180, wide=80) for i in range(3)]
        wide = (s.half * 1.25 + 7) * s.long; Q = []; fall = max(0, s.done - 1) / 5
        if s.done:                                  # spent: flat, drawn out along the way it came, torn, it goes black from its rim in and is gone
            g = min(1, s.done / 4); a = s.done / 21; F = [B(s.x + f * wide * .75 * u - f * l / 2, y + v * s.half * .7, r_ * g * (1 - .75 * a), 1, s.x + f * wide * .75 * u + f * l / 2, y + v * s.half * .7 + v, r_ * .4 * g * (1 - a)) for u, v, r_, l in s.lie]; G = grid(F, 4, .45); D, _ = union(F, *G, .9, .45); D = D - 3.2 * a * nz(G[0] * .3 + s.seed, G[1] * .5); sc.flat(Cell(cells(melt(F, *G, D, max(.12, 1 - 1.15 * a) + 0 * D, t, s.seed, (f, 0), .45, 0, 9), *G)), 0, 0)
        if fall < 1:
            for dy, q, lag, hang, tips in s.tongues:
                j = max(0., min(1, (s.i / s.n - lag * .5) / (1 - lag * .5))) if s.done == 0 else 1.; tall = q * (min(s.up, 30) * .62 + s.half * .42) * min(1, .45 + s.i / 5) * (1 - .62 * j ** 2.6) * (1 - fall) ** 1.3; w = wide * q * min(1, .35 + s.i / 6); x = s.x - f * lag * wide * .8; Y = y + dy * min(1, .3 + s.i / 5) + dy * s.tilt * .1; r = s.r * q * (.7 + .5 * min(1, s.i / 5)) * (1 - .5 * fall); lean = .3 + .7 * j
                Z = [(-1.3, .0, .5), (-1.08, .3, .55), (-.8, .74, .7), (-.42, 1., 1.), (-.05, .94, 1.35), (.22, .92 - .4 * lean, 1.45), (.24, .7 - .5 * lean, 1.2)]; C = [(x + f * a * w, Y - b * tall, r * m) for a, b, m in Z]; Q += [B(*a, (.2, .34, .55, .82, 1., 1.)[i], *b) for i, (a, b) in enumerate(zip(C, C[1:]))]; tx, ty, _ = C[-1]; Q += [B(C[-2][0], C[-2][1] + v * r * 1.6, r * .7, 1, tx + f * r * (.2 + 1.1 * v), min(Y + 1, ty + l * r * (.5 + 1.1 * lean)), r * .42 * m) for l, v, m in tips]
                for u, l, m in hang:                # what runs down from it: some to the ground, those hold it there, a drop at the end
                    i = min(5, int(u * 6)); a = u * 6 - i; hx, hy = lerp(C[i][0], C[i + 1][0], a), lerp(C[i][1], C[i + 1][1], a); hy2 = min(Y, hy + (Y - hy) * l * min(1, s.i / 5)); back = f * (hy2 - hy) * .3; h_ = .3 + .7 * u; Q += [B(hx, hy, 2. * m, h_, hx - back, hy2, .5), B(hx - back, hy2, 1. * m, h_)] if hy2 - hy > 2 else []
            X, Y_ = grid(Q, 4); D, H = union(Q, X, Y_, 1.7); D = D - 2.6 * (nz((X - s.x) * .3 + s.seed * 5, (Y_ - y) * .3 + s.i * .1) - .42) * (D < 2.5); on = D > 0; U, V = ways(Q, X, Y_, 1., (f, 0)); d, q = depth(on, 1, 8); L = streaks(X, Y_, U, V, t, s.seed, 6, .5, (.3, .36)); z = .55 * np.minimum(q, d / 2.4) + np.where(H > .8, .95, 1.05) * (L - .5) + 1.25 * H - .72 - .25 * fall      # hot where it leans ahead, behind it skins over in long streaks
            g = np.where(z > .72, 's', np.where(z > .3, 'o', np.where(z > .12, 'r', np.where(z > .0, 'w', 'k')))); low = on & (~shift(on, 0, -1) | ~shift(on, 0, 1)); g = np.where(low, np.where(z > .75, 'o', np.where(z > .2, 'r', 'k')), g); g = np.where(on, g, ' ')
            base = fl(y); px = cells(g, X, Y_); sc.flat(Cell({(a, base + dy): 'g' for a in {q[0] for q in px} for dy in range(-3, 4) if noise2((a + 2 * dy) // 5, dy // 2, s.seed) > .45 + .1 * abs(dy)}), 0, 0); sc.put(Cell({(a, b - base): v for (a, b), v in px.items()}, True), 0, base, shadow=False, z=2)
            if s.i % 3 == 0 and not s.done: s.drops.add(s.x - f * wide * s.k.uniform(.2, 1.1), y + s.k.uniform(-.5, .5) * s.half, s.k.uniform(4, max(5, up)), s.k.uniform(.8, 1.6), f * .7, 0, -.3, .95)
        s.done < 8 and [glow(sc, s.x + f * 3, y + q * s.half * .8, 9, 1 - .1 * s.done, s.seed, s.c) for q in (-.6, 0, .6)]
        for q in s.c.foes:
            if s.touch and up < 15 and q not in s.met and not q.hidden and abs(q.y - y) < s.half * .85 + 5 and s.i > 2 and (1 if s.done == 0 else -9) < (s.x + f * s.half * .2 - q.x) * f < 36 and s.done < 2: s.met.add(q); s.touch(q)
