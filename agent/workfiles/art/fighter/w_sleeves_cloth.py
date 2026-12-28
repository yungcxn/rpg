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
def cloth(a, lit, knots, w, nib=90, lv=3, t=0, fold=(16, 26), seed=1, wave=1.2, z=None, tip=None, flat=False, taut=0, much=1.0, look=None, keep=None, bar=None, roll=None):
    """w: half its breadth, a number or fn(q 0 to 1); nib: degrees or fn(q); fold: how far (degrees) and how often (px) the edge sways; flat: lies on the grass, always its outer side;
    roll: (where, where) of its way, 0 to 1: there it turns over by itself. two widths, narrow into a slanted hem; bar: the one weight at the hem's lower corner"""
    k = {**WEAVE[lv], **(look or {})}; C, way = line(knots); q = way / way[-1]; L = way[-1]; X, Y = scr(C); g = way / fold[1] * math.tau - t * .22 + seed * 1.9
    tx, ty = np.gradient(X), np.gradient(Y); l = np.maximum(1e-5, np.hypot(tx, ty)); tx, ty = tx / l, ty / l; amp = wave * np.minimum(1, way / 14); X, Y = X - ty * amp * np.sin(g * .9), Y + tx * amp * np.sin(g * .9)
    tx, ty = np.gradient(X), np.gradient(Y); l = np.maximum(1e-5, np.hypot(tx, ty)); tx, ty = tx / l, ty / l; hw = np.array([w(v) for v in q]) if callable(w) else np.full(len(q), float(w)); hw = hw * np.minimum(1, .45 + way / 20)
    live = tip != 'none' and L > 14; hw = hw * (1 - .34 * (.5 + .5 * np.sin(way / 8.5 + seed * 2.1 - t * .07))) * (.5 + .5 * np.clip((L - way) / 17, 0, 1) ** .8) if live else hw
    if flat: nx, ny = -ty + .25 * np.sin(g) * tx, (tx + .25 * np.sin(g) * ty) * .8; side = np.ones(len(q))
    else: th = np.radians((np.array([nib(v) for v in q]) if callable(nib) else nib) + fold[0] * np.sin(g)); nx, ny = np.cos(th), -np.sin(th); side = tx * ny - ty * nx; b = np.clip((way - L + 15) / 9, 0, 1) if tip is None else 0; s0 = np.sign(side + 1e-9) if tip else np.sign(side[np.searchsorted(way, max(0, L - 15))] + 1e-9); nx, ny = nx * (1 - b) - ty * s0 * b, ny * (1 - b) + tx * s0 * b; side = tx * ny - ty * nx      # the hem hangs open, never a pinched tip
    M = max(5, int(hw.max() * 4) + 1); v = np.linspace(-1, 1, M)[None, :]; R_ = np.ones((len(q), M)); W_ = way[:, None]; h2, n2, m2, sd = hw[:, None], nx[:, None], ny[:, None], side[:, None]
    if roll and live: R_ = np.prod([np.cos(math.pi * ease_(np.clip((W_ - L * r + 1.1 * h2 * v * (-1) ** i) / 13 + .5, 0, 1))) for i, r in enumerate(roll)], 0)      # it folds over on the slant, along one edge: never a pinch in the middle
    sd = sd * R_; face = sd < 0 if not flat else np.ones_like(sd, bool); s_ = np.sign(sd + 1e-9); slim = np.abs(sd) * h2 < 1.3; o_ = h2 * (v * R_ + (1 - np.abs(R_)) * .8)
    PX, PY = X[:, None] + n2 * o_ - ty[:, None] * v * .8 * s_, Y[:, None] + m2 * o_ + tx[:, None] * v * .8 * s_; left = (L - way)[:, None]
    light = .5 + .42 * np.cos(g[:, None] + v * 1.5) + .16 * v - .1; T = lambda s: np.array([NUM[c] for c in k[s]]); idx = np.where(light > .42, 0, np.where(light > -.06, 1, 2)); idx = np.where(slim, 2, idx); O, I = T('outer')[idx], T('lining')[idx]; col = np.where(face, O, I)
    if lv == 3: st = stars(way[:, None], v, hw.max(), t, seed, k.get('much', much)); on = face & ~slim & (np.abs(v) < .8); col = np.where(on & (st == 1), NUM['s'], np.where(on & (st == 2), NUM['W'], col))
    edge = (h2 * np.abs(sd) if not flat else h2) * (1 - v); col = np.where((edge < 1.1) & ~slim, NUM[k['rim']], col)
    long_ = -1 if PY[-1, 0] >= PY[-1, -1] else 1; slant = np.maximum(0, 1.25 * hw[-1] * (1 - long_ * v) - .5) if live and bar else None      # cut on the slant, its lower corner the long one
    if slant is not None: e_ = (left < slant + 1.3) & (left >= slant); col = np.where(left < slant, 0, np.where(e_, np.where(np.floor(v * hw[-1] * 1.4) % 2 == 0, NUM[STITCH[bar]], NUM[k['rim']]), col))
    h = tip or k['hem']
    if h == 'long': cut = 9 * (1 + v * long_) + 1.2 * np.sin(v * 5 + seed); col = np.where(left < cut, 0, col); col = np.where((left < cut + 1.4) & (col > 0), NUM[k['rim']], col)      # runs out in one long blade
    elif h in ('torn', 'point'): cut = (1.7 * hw[-1] * (v + 1) if h == 'torn' else 2.4 * hw[-1] * np.abs(v)) + (.2 + .12 * hw[-1]) * np.sin(v * 8 + seed); col = np.where(left < cut, 0, col); col = np.where((left < cut + 1.2) & (col > 0), np.where(np.sin(v * 14 + seed) > .75, NUM['s'], NUM['i']), col)
    elif h == 'brass': col = np.where(left < 1.2 * (v + 1), 0, col); left = left - .9 * (v + 1); m = (left < 3) & (col > 0); col = np.where(left < 0, 0, np.where(m, np.where(left > 2, NUM['k'], np.where(v > -.4, NUM['s'], NUM['o'])), col))
    elif h == 'stone': col = np.where(left < 1.5 * (v + 1), 0, col)
    Z = (np.asarray([z(u) for u in q]) if callable(z) else q * 1.0 if z is None else np.full(len(q), z))[:, None] + 0 * v; m = put(a, lit, PX, PY, Z, col, way[:, None] + 0 * v, keep=keep)
    if bar: j = 0 if long_ < 0 else -1; weight(a, lit, PX[-1, j], PY[-1, j], (tx[-1], ty[-1]), bar, t)
    if h == 'stone' and L > 12:
        x, y = round(X[-1]), round(Y[-1])
        for j, r in enumerate(('.kkkk.', 'kyybbk', 'kybbnk', 'kbbnnk', '.knnk.', '..kk..')):
            for i, c in enumerate(r):
                if c != '.' and 0 <= x + i - 2 < W and 0 <= y + j - 2 < H: a[y + j - 2, x + i - 2] = NUM[c]
    return X[-1], Y[-1]
STITCH = dict(stone='b', brass='o', star='s'); ease_ = lambda k: k * k * (3 - 2 * k)
WEIGHT = dict(stone=('.yy.', 'yWyb', 'ybbn', '.bn.'), brass=('.o.', 'oso', 'sWo', 'oso', '.o.'), star=('.s.', 'sWs', '.W.', '.s.'))
def weight(a, lit, x, y, way, kind, t):              # what hangs at the hem's corner and leads it: a river stone, a brass drop, a splinter of star; on a short thread that lies along the move
    dx, dy = way[0] * 1.8, way[1] * 1.2 + 1.2; x1, y1 = x + dx, y + dy; rows = WEIGHT[kind]; px = {}
    for u, v in dots([(x, y), (x1, y1)]): px[u, v] = 'k'
    for v, r in enumerate(rows):
        for u, c in enumerate(r):
            if c != '.': px[round(x1 + dx * .3) + u - len(r) // 2, round(y1 + dy * .3) + v - 1] = c
    for (u, v), c in {**{(u + i, v + j): 'k' for (u, v), q in px.items() if q != 'k' for i, j in N4 if px.get((u + i, v + j), 'k') == 'k'}, **{q: c for q, c in px.items() if c != 'k'}}.items():
        if 0 <= u < W and 0 <= v < H: a[v, u] = NUM[c]; lit[v, u] = True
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
def bell(a, lit, hand, at, rx, ry, ang, t, seed=1, away=False, bow=(0, 0), root=2.2, neck=None):
    """an open sleeve: a flat ribbon from his wrist to its neck, there it opens late as a hood of soft cloth, bent over what lies under its mouth at (x, y). rx, ry the mouth's
    half sizes, ang its lean in degrees; neck: how far from the mouth the ribbon ends (x, y); away: we see its back, the mouth opens past it. returns (inside, all of it)"""
    f = 1 if at[0] >= hand[0] else -1; big_ = clip_((max(rx, ry) - 3) / 12); neck = neck or ((-f * (rx + 13), -3) if away else (-f * rx * 1.25, -ry - 3)); N = (at[0] + neck[0] * (.4 + .6 * big_), at[1] + neck[1] * (.4 + .6 * big_)); L = max(4, math.dist(hand, N)); up_ = lambda q: (hand[0] + (N[0] - hand[0]) * q, 0, GY - (hand[1] + (N[1] - hand[1]) * q) - bow[1] * 4 * q * (1 - q) + 2 * math.sin(q * 6.5 - t * .16) * q)
    if L > 8: cloth(a, lit, [up_(q) for q in (0, .25, .5, .75, 1)], lambda q: 2.4 + 2.0 * q, 74, 3, t, seed=seed, fold=(12, 60), wave=.4, tip='none', look=dict(outer='pnn', lining='yyb', rim='i', hem=''), roll=(.5,))
    ca, sa = math.cos(math.radians(ang)), math.sin(math.radians(ang)); dx, dy = XX - at[0], YY - at[1]; u, v = dx * ca + dy * sa, dy * ca - dx * sa; th = np.arctan2(v / ry, u / rx); soft_ = lambda th: 1 + .10 * np.sin(2 * th + 1.1 + seed + .25 * math.sin(t * .11)) + .06 * np.sin(5 * th + seed * 2 + t * .07) + .04 * np.sin(9 * th + seed); r = np.hypot(u / rx, v / ry) / soft_(th)
    best = np.full((H, W), -1.0); side = np.zeros((H, W)); n = max(14, int(math.dist(N, at) * 1.6)); cx, cy = (N[0] + .1 * rx, at[1] + neck[1] * .45) if away else (at[0] - f * rx * .12, at[1] + neck[1] * 1.35); dirx, diry = at[0] - N[0], at[1] - N[1]; D = math.hypot(dirx, diry) or 1; dirx, diry = dirx / D, diry / D
    for i in range(n + 1):                           # the hood: narrow for long, then it falls open
        q = i / n; g = (.12 + .30 * q + .58 * q ** 3.2) if not away else q ** 1.9; x, y = (1 - q) ** 2 * N[0] + 2 * q * (1 - q) * cx + q * q * at[0], (1 - q) ** 2 * N[1] + 2 * q * (1 - q) * cy + q * q * at[1]; r1, r2 = max(1.5, 3.6 + (rx - 3.6) * g), max(1.5, 3.6 + (ry - 3.6) * g); X, Y = XX - x, YY - y; U, V = X * ca + Y * sa, Y * ca - X * sa
        m = np.hypot(U / r1, V / r2) / (1 + (soft_(np.arctan2(V / r2, U / r1)) - 1) * q) < 1; best[m] = q; side[m] = ((X * -diry + Y * dirx) / max(3.6, r1 * abs(diry) + r2 * abs(dirx)))[m]
    lipw = 1.6 + 1.6 * np.clip(np.sin(th), 0, 1) if not away else 2.0 + 0 * th; hang_ = np.clip(np.sin(th), 0, 1) ** 1.5 * (1 + 6.5 * np.abs(np.sin(th * 2.5 + seed * .8 + .12 * math.sin(t * .13))) ** 2.2) * big_ * (not away); d = (r - 1) * np.minimum(rx, ry); mouth = d < hang_; body = best >= 0; inside = (d < -lipw + hang_ * .4) if not away else np.zeros((H, W), bool)      # its near lip is thick, uneven and hangs
    all_ = body | mouth; a[edge(all_)] = NUM['k']; v_ = side * f; w = v_ * (5.5 + 3 * best) + .55 * math.sin(seed) + .8 * np.sin(best * 5 + seed) + .5 * noise(best * 3, v_ * 1.5 + 9, seed); g = np.sin(w)
    a[body] = NUM['n']; a[body & (g > .1)] = NUM['p']; a[body & (g < -.86) & (best > .1)] = NUM['k']; a[body & edge(~all_) & (YY < at[1])] = NUM['i']; h = hash_(np.floor(XX + f * t * .3).astype(np.int64), np.floor(YY).astype(np.int64), seed); a[body & (h < .025)] = NUM['s']; a[body & (h > .994)] = NUM['W']
    if away: lip = body & (f * u > 0) & (r > .8) & (r < 1.1) & (best > .85); a[lip] = NUM['b']; a[lip & (v < -ry * .1)] = NUM['y']
    else:
        lip = mouth & ~inside; night(a, inside, t, at, 1, seed); a[edge(inside) & lip] = NUM['k']; fold_ = np.sin(th * 11 + 1.5 * np.sin(th * 3 + seed)); a[lip] = NUM['b']; a[lip & (d > hang_ - 2.2)] = NUM['y']; a[lip & (d > hang_ - 1.1) & (np.cos(th) * f < .4)] = NUM['W']; a[inside & edge(~inside)] = NUM['n']; a[edge(~mouth) & mouth & body & (np.sin(th) < 0)] = NUM['k']
    lit[all_ | edge(all_)] = True
    return inside, all_
clip_ = lambda v, a=0, b=1: max(a, min(b, v))
