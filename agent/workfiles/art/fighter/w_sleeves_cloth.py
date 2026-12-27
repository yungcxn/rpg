# w_sleeves_cloth.py: the cloth of the long sleeves. a sleeve is a flat ribbon drawn as a broad pen draws: a line in space (x, depth, up) and an edge
# that keeps its own direction (nib, degrees on the screen). where the line runs along the edge it is thin, past it the ribbon has turned over and
# shows its lining. cloth(a, lit, points, w, nib, lv, t): on the picture; shade(..): its shadow on the grass. bell(..): an open sleeve, night inside; hem(..): the weight across its end
from blaze import *
TILT = .55
WEAVE = {1: dict(outer='Wyb', lining='bnn', rim='W', hem='stone'), 2: dict(outer='nnk', lining='rrw', rim='b', hem='brass'), 3: dict(outer='pnk', lining='yyb', rim='i', hem='torn')}
def line(knots, step=.4, screen=True):               # smooth through the knots; even steps on the screen: points (x, depth, up), the way along it
    K = np.array(knots, float); n = len(K); u = np.linspace(0, n - 1, (n - 1) * 60 + 1); i = np.clip(np.floor(u).astype(int), 0, n - 2); f = (u - i)[:, None]; g = lambda j: K[np.clip(j, 0, n - 1)]; a, b, c, d = g(i - 1), g(i), g(i + 1), g(i + 2)
    a, d = np.where((i == 0)[:, None], 2 * b - c, a), np.where((i == n - 2)[:, None], 2 * c - b, d); C = .5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3)
    X, Y = scr(C); way = np.concatenate(([0], np.cumsum(np.hypot(np.diff(X), np.diff(Y))))); m = max(8, int(way[-1] / step)); w = np.linspace(0, way[-1], m); return np.stack([np.interp(w, way, C[:, q]) for q in (0, 1, 2)], 1), w
def scr(C): return C[:, 0], GY + C[:, 1] * TILT - C[:, 2]
def put(a, lit, X, Y, Z, col, arc=None, gap=7, rim='k', keep=None):      # samples to px: the nearest wins, ink round it and where it lies over itself
    X, Y = np.floor(X + .5).astype(int).ravel(), np.floor(Y + .5).astype(int).ravel(); Z = np.broadcast_to(Z, col.shape).ravel(); col = col.ravel(); arc = np.zeros(col.shape) if arc is None else np.broadcast_to(arc, col.shape if arc.ndim == 1 else arc.shape).ravel()
    m = (X >= 0) & (X < W) & (Y >= 0) & (Y < H) & (col > 0); X, Y, Z, col, arc = X[m], Y[m], Z[m], col[m], arc[m]; o = np.argsort(Z, kind='stable'); X, Y, Z, col, arc = X[o], Y[o], Z[o], col[o], arc[o]
    c = np.zeros((H + 2, W + 2), int); z = np.full((H + 2, W + 2), -1e9); r = np.zeros((H + 2, W + 2)); c[Y + 1, X + 1] = col; z[Y + 1, X + 1] = Z; r[Y + 1, X + 1] = arc; out = c.copy(); ring = np.zeros_like(c, bool)
    for dx, dy in N4:
        q = (slice(1 + dy, H + 1 + dy), slice(1 + dx, W + 1 + dx)); me = (slice(1, H + 1), slice(1, W + 1)); over = (c[q] > 0) & (c[me] > 0) & (np.abs(r[q] - r[me]) > gap) & (z[q] > z[me]); out[me] = np.where(over, NUM['k'], out[me]); ring[me] |= (c[q] > 0) & (c[me] == 0)
    out, ring = out[1:-1, 1:-1], ring[1:-1, 1:-1]
    if keep is not None: out = np.where(keep, out, 0); ring &= keep
    if rim: a[ring] = NUM[rim]
    a[out > 0] = out[out > 0]
    if lit is not None: lit[(out > 0) | ring] = True
    return out > 0
def stars(way, v, w, t, seed, much=1.0):              # sand grains that travel in the cloth: 1 small, 2 bright, 0 none
    i, j = np.floor((way - t * .35) / 1.0).astype(np.int64), np.floor((v + 1) * w).astype(np.int64); h = hash_(i, j, seed); tw = hash_(i, j, seed + 5); return np.where(h < .045 * much, np.where((tw * 40 + t * .15) % 3 < 1, 2, 1), 0)
def cloth(a, lit, knots, w, nib=90, lv=3, t=0, fold=(16, 26), seed=1, wave=1.2, z=None, tip=None, flat=False, taut=0, much=1.0, look=None, keep=None, bar=None):
    """w: half its breadth, a number or fn(q 0 to 1); nib: degrees or fn(q); fold: how far (degrees) and how often (px) the edge sways; flat: lies on the grass, always its outer side"""
    k = {**WEAVE[lv], **(look or {})}; C, way = line(knots); q = way / way[-1]; L = way[-1]; X, Y = scr(C); g = way / fold[1] * math.tau - t * .22 + seed * 1.9
    tx, ty = np.gradient(X), np.gradient(Y); l = np.maximum(1e-5, np.hypot(tx, ty)); tx, ty = tx / l, ty / l; amp = wave * np.minimum(1, way / 14); X, Y = X - ty * amp * np.sin(g * .9), Y + tx * amp * np.sin(g * .9)
    tx, ty = np.gradient(X), np.gradient(Y); l = np.maximum(1e-5, np.hypot(tx, ty)); tx, ty = tx / l, ty / l; hw = np.array([w(v) for v in q]) if callable(w) else np.full(len(q), float(w)); hw = hw * np.minimum(1, .45 + way / 20)
    if flat: nx, ny = -ty + .25 * np.sin(g) * tx, (tx + .25 * np.sin(g) * ty) * .8; side = np.ones(len(q))
    else: th = np.radians((np.array([nib(v) for v in q]) if callable(nib) else nib) + fold[0] * np.sin(g)); nx, ny = np.cos(th), -np.sin(th); side = tx * ny - ty * nx; b = np.clip((way - L + 15) / 9, 0, 1) if tip is None else 0; s0 = np.sign(side + 1e-9) if tip else np.sign(side[np.searchsorted(way, max(0, L - 15))] + 1e-9); nx, ny = nx * (1 - b) - ty * s0 * b, ny * (1 - b) + tx * s0 * b; side = tx * ny - ty * nx      # the hem hangs open, never a pinched tip
    M = max(5, int(hw.max() * 4) + 1); v = np.linspace(-1, 1, M)[None, :]; face = side < 0 if not flat else np.ones(len(q), bool); s_ = np.sign(side + 1e-9); slim = np.abs(side) * hw < 1.3
    PX, PY = X[:, None] + nx[:, None] * hw[:, None] * v - ty[:, None] * v * .8 * s_[:, None], Y[:, None] + ny[:, None] * hw[:, None] * v + tx[:, None] * v * .8 * s_[:, None]; left = (L - way)[:, None]
    light = .5 + .42 * np.cos(g[:, None] + v * 1.5) + .16 * v - .1; T = lambda s: np.array([NUM[c] for c in k[s]]); idx = np.where(light > .42, 0, np.where(light > -.06, 1, 2)); idx = np.where(slim[:, None], 2, idx); O, I = T('outer')[idx], T('lining')[idx]; col = np.where(face[:, None], O, I)
    if lv == 3: st = stars(way[:, None], v, hw.max(), t, seed, much); on = face[:, None] & ~slim[:, None] & (np.abs(v) < .8); col = np.where(on & (st == 1), NUM['s'], np.where(on & (st == 2), NUM['W'], col))
    edge = (hw * np.abs(side) if not flat else hw)[:, None] * (1 - v); col = np.where((edge < 1.1) & ~slim[:, None], NUM[k['rim']], col)
    h = tip or k['hem']
    if h in ('torn', 'point'): cut = (1.7 * hw[-1] * (v + 1) if h == 'torn' else 2.4 * hw[-1] * np.abs(v)) + (.2 + .12 * hw[-1]) * np.sin(v * 8 + seed); col = np.where(left < cut, 0, col); col = np.where((left < cut + 1.2) & (col > 0), np.where(np.sin(v * 14 + seed) > .75, NUM['s'], NUM['i']), col)
    elif h == 'brass': col = np.where(left < 1.2 * (v + 1), 0, col); left = left - .9 * (v + 1); m = (left < 3) & (col > 0); col = np.where(left < 0, 0, np.where(m, np.where(left > 2, NUM['k'], np.where(v > -.4, NUM['s'], NUM['o'])), col))
    elif h == 'stone': col = np.where(left < 1.5 * (v + 1), 0, col)
    Z = (np.asarray([z(u) for u in q]) if callable(z) else q * 1.0 if z is None else np.full(len(q), z))[:, None] + 0 * v; m = put(a, lit, PX, PY, Z, col, way[:, None] + 0 * v, keep=keep)
    if bar: hem(a, lit, (PX[-1, 0], PY[-1, 0]), (PX[-1, -1], PY[-1, -1]), (tx[-1], ty[-1]), bar)
    if h == 'stone' and L > 12:
        x, y = round(X[-1]), round(Y[-1])
        for j, r in enumerate(('.kkkk.', 'kyybbk', 'kybbnk', 'kbbnnk', '.knnk.', '..kk..')):
            for i, c in enumerate(r):
                if c != '.' and 0 <= x + i - 2 < W and 0 <= y + j - 2 < H: a[y + j - 2, x + i - 2] = NUM[c]
    return X[-1], Y[-1]
def hem(a, lit, p, q, way, kind):                     # a flat cut end with its weight across it: stones sewn in, a brass rod with knobs, a rod of sand light
    (x0, y0), (x1, y1) = p, q; n = max(1.0, math.dist(p, q)); ux, uy = (x1 - x0) / n, (y1 - y0) / n; mx, my = (x0 + x1) / 2, (y0 + y1) / 2; L = max(n / 2 + .8, 3); px = {}
    for i in range(int(L * 4) + 1):
        o = -L + i / 2
        for j in (0, 1):
            c = {'stone': 'Wy'[j], 'brass': 'so'[j], 'star': 'Ws'[j]}[kind]
            if kind == 'stone': c = ('Wyb'[int((o + L) % 4) % 3] if j == 0 else 'ybn'[int((o + L) % 4) % 3]) if (o + L) % 4 < 3 else 'k'
            if kind == 'brass' and abs(abs(o) - L) < 1: c = 'W' if j == 0 else 's'
            px[round(mx + ux * o + way[0] * j), round(my + uy * o + way[1] * j)] = c
    for (x, y), v in {**{(x + a_, y + b_): 'k' for x, y in px for a_, b_ in N4 if (x + a_, y + b_) not in px}, **px}.items():
        if 0 <= x < W and 0 <= y < H: a[y, x] = NUM[v]; lit[y, x] = True
GRASS = lambda a: (a == NUM['l'])
def shade(a, knots, w, squash_=.45, tone='g'):         # where it hangs over the grass
    C, way = line(knots); x, y = C[:, 0], GY + C[:, 1] * TILT; m = np.zeros((H, W), bool); hw = np.array([w(v) for v in way / way[-1]]) if callable(w) else np.full(len(way), float(w))
    for v in np.linspace(-1, 1, max(3, int(hw.max() * 2))): X, Y = np.floor(x + v * hw * .5 + .5).astype(int), np.floor(y + v * hw * squash_ + .5).astype(int); o = (X >= 0) & (X < W) & (Y >= 0) & (Y < H); m[Y[o], X[o]] = True
    a[m & GRASS(a)] = NUM[tone]
def pool(a, x, y, rx, ry=None):                         # the shadow of a big thing: a round torn patch
    m = np.hypot((XX - x) / rx, (YY - y) / (ry or rx * .24)) + .3 * (noise(XX / 4, YY / 2.5, 7) - .5) < 1; a[m & GRASS(a)] = NUM['g']
def swept(a, cx, d, rx, a0, a1, w=2.0, seed=3, tones='gn'):       # an arc the hem has brushed into the grass: broad in its middle, thin at its ends, star dust in it
    ry = rx * TILT; dx, dy = XX - cx, (YY - GY - d * TILT) / TILT; r = np.hypot(dx, dy); th = np.degrees(np.arctan2(dy, dx)) % 360; k = ((th - a0) % 360) / ((a1 - a0) % 360 or 360); on = k <= 1; b = w * np.sin(np.clip(k, 0, 1) * math.pi) ** .6 * (.6 + .8 * noise(th / 9, r * 0 + 2, seed)); e = np.abs(r - rx) / 1.3
    m = on & (e < b); a[m] = NUM[tones[0]]; m = on & (e < b * .42) & (noise(th / 4, r / 2, seed + 1) > .35); a[m] = NUM[tones[1]]; h = hash_(XX.astype(np.int64), YY.astype(np.int64), seed); m = on & (e < b + 1.5) & (h < .05); a[m] = NUM['s']
def dust(a, lit, pts, tone='sW'):                    # stars off the cloth: (x, y, size 1 to 3)
    for x, y, n in pts:
        for dx, dy in {1: ((0, 0), (1, 0)), 2: ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)), 3: ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1), (2, 0), (-2, 0), (0, 2), (0, -2))}[n]:
            X, Y = int(x) + dx, int(y) + dy
            if 0 <= X < W and 0 <= Y < H: a[Y, X] = NUM[tone[1] if (dx, dy) == (0, 0) and n > 1 else tone[0]]; lit[Y, X] = True
def shed(knots, n, seed, reach_=9, fall=0):            # places for dust near a cloth, more at its end
    r = random.Random(seed); C, way = line(knots); X, Y = scr(C); out = []
    for _ in range(n): i = int(len(X) * r.random() ** .6) if len(X) else 0; out.append((X[i] + r.gauss(0, reach_ * .6), Y[i] + abs(r.gauss(0, reach_)) * .8 + fall, r.choice((1, 1, 1, 2, 2, 3))))
    return out
def edge(m): e = np.zeros_like(m); e[1:] |= m[:-1]; e[:-1] |= m[1:]; e[:, 1:] |= m[:, :-1]; e[:, :-1] |= m[:, 1:]; return e & ~m      # the ring outside; edge(~m): the ring inside
def night(a, m, t, at, pull=0, seed=3, deep='k'):              # what is inside: deep black, a river of purple, sand stars in three sizes
    x, y = XX - at[0], YY - at[1]; r = np.hypot(x, y); th = np.arctan2(y, x); u, v = x * .8 + y * .6, y * .8 - x * .6; F = noise(u / 11 + t * .02 + 20, v / 6 + 20 + pull * r / 30, seed) + .5 * noise(u / 4 + 9, v / 3 + 9, seed + 1); a[m] = NUM[deep]; a[m & (F > .72)] = NUM['n']; a[m & (F > .98)] = NUM['p']
    h = hash_(XX.astype(np.int64), YY.astype(np.int64), seed + 2); a[m & (h < .035)] = NUM['s']; big_ = m & (h > .993)
    for d in ((0, 0), *N4): q = np.roll(np.roll(big_, d[1], 0), d[0], 1) & m; a[q] = NUM['W' if d == (0, 0) else 's']
def bell(a, lit, hand, at, rx, ry, ang, t, seed=1, away=False, bow=(0, 0), root=2.2):
    """an open sleeve from his wrist to its mouth at (x, y): rx, ry the mouth's half sizes, ang its lean in degrees, bow how far its middle is pushed off the
    straight way; away: we see its back, the mouth opens past it. returns (inside, all of it)"""
    ca, sa = math.cos(math.radians(ang)), math.sin(math.radians(ang)); el = lambda cx, cy, a_, b_: np.hypot(((XX - cx) * ca + (YY - cy) * sa) / a_, ((YY - cy) * ca - (XX - cx) * sa) / b_); L = math.dist(hand, at); n = max(12, int(L * 1.5)); fx, fy = (at[0] - hand[0]) / L, (at[1] - hand[1]) / L
    best = np.full((H, W), -1.0); side = np.zeros((H, W))
    for i in range(n + 1):
        q = i / n; b = 4 * q * (1 - q); g = q ** 1.25 * (1 + .07 * math.sin(q * 9 - t * .25 + seed) * b); x, y = hand[0] + (at[0] - hand[0]) * q + bow[0] * b, hand[1] + (at[1] - hand[1]) * q + bow[1] * b + .8 * math.sin(t * .16 + q * 4 + seed) * b; r1, r2 = root + (rx - root) * g, root + (ry - root) * g
        m = el(x, y, max(1.5, r1), r2) < 1; best[m] = q; side[m] = ((XX - x) * -fy + (YY - y) * fx)[m] / max(r2, 1.5)
    body = best >= 0; rim = el(*at, rx, ry); mouth = rim < 1; all_ = body | mouth; a[edge(all_)] = NUM['k']; f = 1 if fx >= 0 else -1; v = side * f; w = v * 3.4 + .55 * math.sin(seed) + .5 * np.sin(best * 5 + seed) + .5 * noise(best * 3, v * 1.5 + 9, seed); g = np.sin(w)
    a[body] = NUM['n']; a[body & (g > .1)] = NUM['p']; a[body & (g < -.93) & (best > .15)] = NUM['k']; a[body & edge(~all_) & (v < .1)] = NUM['i']; h = hash_(np.floor(best * L - t * .3).astype(np.int64), np.floor(side * 14).astype(np.int64), seed); a[body & (h < .03)] = NUM['s']; a[body & (h > .994)] = NUM['W']
    if away: inside = np.zeros((H, W), bool); k = 3 if rx > 7 else 2; lip = mouth & ~(el(at[0] - fx * k, at[1] - fy * k, rx, ry) < 1); a[mouth & ~lip & (best < .97)] = NUM['n']
    else: inside = el(*at, max(1, rx - 2.6), ry - 2.6) < 1; lip = mouth & ~inside; night(a, inside, t, at, 1, seed); a[edge(inside) & lip] = NUM['k']
    lx, ly = XX - at[0], YY - at[1]; lamp = -(lx * .5 / rx + ly / ry); a[lip] = NUM['y']; a[lip & (lamp > .45)] = NUM['W']; a[lip & (lamp < -.5)] = NUM['b']; a[inside & edge(~inside)] = NUM['n'] if not away else 0; lit[all_ | edge(all_)] = True
    return inside, all_
