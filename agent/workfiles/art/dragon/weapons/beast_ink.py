# beast_ink.py: three bodies for the beast of fire, behind the head of exhale_beast.py (its drawing stays). bones: a burnt carcass that the fire moves; smoke: thick dark smoke lit from inside; flame: one whip, a horse's mane, a dark flame wound round it
from exhale_beast import *
FOLD = [False]                                      # True on the way home and while the coils climb: then its way may fold back on itself
def along(way, pad, up=1):
    """the picture as the body sees it: q px behind the head, v px off its middle, + is the side of its crown"""
    n = max(2, int(way.long) + 1); S = np.array([way.at(way.long * i / (n - 1)) for i in range(n)]); z = [i for i in range(n) if math.hypot(S[i, 2], S[i, 3]) > .5]; S[:, 2:] = S[[min(z or [0], key=lambda a: abs(a - i)) for i in range(n)], 2:]; x0, x1 = fl(S[:, 0].min() - pad), fl(S[:, 0].max() + pad); y0, y1 = fl(S[:, 1].min() - pad), fl(S[:, 1].max() + pad); X, Y = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5)
    D = (X[..., None] - S[:, 0]) ** 2 + (Y[..., None] - S[:, 1]) ** 2; i = D.argmin(-1); dx, dy = S[i, 2], S[i, 3]; a, b = X - S[i, 0], Y - S[i, 1]
    g = a * dx + b * dy; v = -a * dy + b * dx; cusp = FOLD[0] & (i > 0) & (i < n - 1) & (np.abs(g) > 1.5)      # where it folds back on itself: round the tip, not straight on out of the picture
    return x0, y0, i * way.long / (n - 1) + np.where((i == 0) | (i == n - 1), g, 0), np.where(cusp, np.copysign(np.hypot(g, v), v), v) * up
def px_of(g, x0, y0): ys, xs = np.nonzero(g != ' '); return {(x + x0, y + y0): v for x, y, v in zip(xs.tolist(), ys.tolist(), g[ys, xs].tolist())}
COMB = [1.]                                         # how far back its mane goes, of its length: short while it shoots out, so that his back stays free
ROOT = [0.]                                         # how thick it still is at his mouth, of its girth: while it strikes it comes out of him thick
def girth(q, r, long, tail=.12): tail = max(tail, ROOT[0]); u = np.clip(q / long, 0, 1); return r * np.minimum(1, .74 + np.maximum(q, 0) / (5 * r)) * (1 - (1 - tail) * np.clip((u - .28) / .72, 0, 1) ** 1.25)
def blown(way, t, r, long, up, seed, every, high, wide, lean, side=1, cuts=(.84, .56, .3), bow=-.16, off=.45, gust=.3):
    """tongues along one side of it, all leaning back to its tail; they stay in their place and lick"""
    s = Sheet().over(cuts, 'Wsor'); n = int(long / every)
    for i in range(n, -1, -1):
        q = (i + .5 * rnd(i, seed)) * every
        if q > long * .84: continue
        x, y, dx, dy = way.at(q); w = float(girth(q, r, long)); a = math.degrees(math.atan2(dy, dx)); v = rnd(i, seed + 5); k = 1 + gust * math.sin(t * .42 - i * .9); sd = up * side
        s.tongue(x - dy * w * off * sd, y + dx * w * off * sd, a + sd * (lean + 12 * v + 5 * math.sin(t * .3 - i * .7)), w * (high + high * .7 * v) * k, w * wide * (.8 + .4 * v), bow * sd, 1 - .22 * q / long, .72, .7, i + seed)
    return s.got()
def bones(way, t, r, long, up=1, seed=0, hot=1., gape=0.):
    """a burnt carcass that the fire moves: thorned joints, a basket of ribs that opens and shuts, the white of the fire between them, its tongues all blown one way"""
    o = blown(way, t, r, long, up, seed, r * 1.5, 2.2, .5, 24, off=.2); x0, y0, q, v = along(way, r * 3 + 3, up); w = girth(q, r, long); g = np.full(q.shape, ' '); m = (q > -r * .5) & (q < long)
    cage = np.clip(np.sin(np.pi * np.clip((q / long - .04) / .62, 0, 1)), 0, 1); deep = w * (.62 + .75 * cage)           # how far the fire hangs down in the ribs
    e = np.where(v > 0, v / np.maximum(w * .8, .3), -v / np.maximum(deep, .3)) + 1.15 * (nz((q - np.abs(v) * 1.7) * .2 - t * .66 + seed, v * .15 + 9 + (v > 0) * 7) - .40); e = np.where(m, e + np.clip((q - long + 9) / 9, 0, 1), 9)
    for c_, k in (('r', 1.10), ('o', .90), ('s', .64), ('W', .38)): g[e < k] = c_
    S = max(4.6 if r > 3 else 6.6, r * (1.12 + .95 * min(1, max(0, (long - 62) / 24)))); K = np.full(q.shape, False); lit = K.copy(); a = S * .55; j = 0
    while a < long - 2:
        b = float(girth(a, r, long)); st = S * (.55 + .45 * b / r); u = a / long
        if b < 1.: break
        z = q - a; back = b * .30; body = (np.abs(z) < st * .34 - .12 * np.abs(v - back)) & (np.abs(v - back) < max(.8, b * .36)); f = np.clip((v - back) / (b * 1.5), 0, 1); th = (v > back) & (v < back + b * (1.5 - .5 * (j % 2))) & (np.abs(z - f * st * 1.1) < st * .27 * (1 - f) + .35); K |= body | th; lit |= body & (np.abs(z + st * .1) < .6) & (np.abs(v - back - .4) < .6)
        if u < .68 and rnd(j, seed + 8) > .16 and RIBS[0] > .05:      # some are broken off; stretched out they are fewer, bigger, no two alike
            h = b * (1.3 + 1.75 * max(0, math.sin(math.pi * min(1, (u + .06) / .72)))) * (.62 + .55 * rnd(j, seed + 3) if S < r * 1.5 else .35 + .85 * rnd(j, seed + 6)) * RIBS[0]; f = np.clip((back - v) / h, 0, 1); bow = st * (.8 + .28 * math.sin(t * .13 - j * .35) + gape); K |= (v < back) & (back - v < h) & (np.abs(z - bow * np.sin(f * 2.7)) < (1.35 if S < r * 1.5 else 2.1) - .62 * f)
        a += st; j += 1
    g[K & m] = 'k'; g[lit & m] = 'u'; o.update(px_of(g, x0, y0)); return o
def smoke(way, t, r, long, up=1, seed=0, hot=1., gape=0.):
    """rolls of dark smoke over an ember; they are born at its neck, turn, swell and tear off at the tail; back and belly burn"""
    o = blown(way, t, r, long * .8, up, seed, r * 1.05, 2.5, .5, 44, off=.7); x0, y0, q, v = along(way, r * 3 + 5, up); g = np.full(q.shape, ' '); w = girth(q, r, long, .5); m = (q > -2) & (q < long)
    e = np.abs(v + w * .4) / w + .9 * (nz((q - np.abs(v)) * .2 - t * .4, v * .2 + seed) - .4) + 1.3 * np.clip((q / long - .66) / .34, 0, 1)
    for c_, k in (('r', 1.25), ('o', 1.0), ('s', .7), ('W', .35)): g[m & (e < k)] = c_
    st = r * .95; flow = t * .55; first = math.floor(flow / st); Y, X = np.indices(q.shape) + .0; X += x0 + .5; Y += y0 + .5; ember = g.copy(); wx = 6 * (nz(X * .13 + 3, Y * .13 + t * .03) - .5) + 3 * (nz(X * .34, Y * .34 + t * .05) - .5); wy = 6 * (nz(X * .13 + 40, Y * .13 + t * .03) - .5) + 3 * (nz(X * .34 + 9, Y * .34 + t * .05) - .5)
    for i in range(int(long / st) + 2, -2, -1):
        k = first - i; a = i * st + flow % st
        if not 0 < a < long + r: continue
        x, y, dx, dy = way.at(a); b = float(girth(a, r, long, .5)); v_ = rnd(k, seed); R = b * (1.0 + .75 * v_) * min(1, .55 + a / (3 * r)); sd = b * (.95 * rnd(k, seed + 1) - .22) * up; x, y = x - dy * sd, y + dx * sd; A, B = X - x + wx * R / 7, Y - y + wy * R / 7; d = np.hypot(A, B * 1.12) / R; n = nz(A * .2 + k * 5.3, B * .3 + 3 - t * .02); d = d + max(0, a / long - .62) * 2.2 * n
        on = d < 1; L_ = (A * .45 + B) / R; g[on] = 'n'; g[on & (L_ + n * .9 > .52)] = 'w'; g[on & (L_ < -.45) & (d < .93) & (n > .40)] = 'b'; g[on & (d > .86) & (n > .30)] = 'k'; g[on & (L_ + n > 1.0) & (d < .86)] = 'k'
        fold = np.abs(n - .47); hot_ = max(0, 1 - a / long * 1.25); g[on & (fold < .035 + .05 * hot_) & (d < .8)] = 'r'; g[on & (fold < .06 * hot_) & (d < .72)] = 'o'; v_ > .45 and g.__setitem__(on & (fold < .035 * hot_) & (d < .55), 's')
    for i in range(int(long / (r * 2.1)) + 1):      # torn off its back and off its end: rags of it, blown back
        k = fl(t * .35 / (r * 2.1)) - i; a = i * r * 2.1 + (t * .35) % (r * 2.1); x, y, dx, dy = way.at(a); b = float(girth(a, r, long, .5)); age = min(1, a / long + .15); sd = b * (1.35 + 1.1 * age * rnd(k, 9)) * up; x, y = x - dy * sd + dx * b, y + dx * sd + dy * b; A, B = X - x, Y - y; U, V = A * dx + B * dy, -A * dy + B * dx; d = np.hypot(U / (b * 1.9), V / (b * .62)) + 1.5 * (nz(X * .22 + k * 3, Y * .22 + t * .06) - .42)
        z = (d < .9) & (g == ' ') & (rnd(k, 12) > .25); g[z] = np.where(d[z] > .62, 'k', 'n')
    belly = m & (v < -.62 * w) & (ember != ' ') & (nz(q * .22 - t * .5, v * .2 + 4) > .40); g[belly] = ember[belly]; o.update(px_of(g, x0, y0)); return o
RIBS = [1.]                                         # how far its ribs stand out: drawn in while it folds on the way home
RIBBON = [False]                                    # b at rest: not a bank of smoke but one low torn ribbon with fire in its core
def ribbon(way, t, r, long, up=1, seed=0, hot=1., gape=0.):
    """fire at the head, farther back a hot core in a torn dark sheet; its rags all trail back, its end is in shreds"""
    o = blown(way, t, r, long * .55, up, seed, r * 1.15, 3.1, .55, 30, cuts=(.95, .62, .34), bow=-.24, gust=.2); x0, y0, q, v = along(way, r * 3 + 3, up); w = girth(q, r, long, .45); k = np.clip(q / long, 0, 1); w = w * (1 - .8 * np.clip((k - .55) / .45, 0, 1) ** 1.3); m = (q > -r * .5) & (q < long + 2); s = Sheet().over((.62, .3), 'wnk'); n = int(long / (r * 1.5))
    for i in range(n, 1, -1):
        a = (i + .4 * rnd(i, seed)) * r * 1.5; x, y, dx, dy = way.at(a); an = math.degrees(math.atan2(dy, dx)); b = float(girth(a, r, long, .45)); sd = up * (1 if i % 3 else -1); s.tongue(x - dy * b * .5 * sd, y + dx * b * .5 * sd, an + sd * (17 + 13 * rnd(i, seed + 2) + 6 * math.sin(t * .22 - i)), b * (3.2 + 2.6 * rnd(i, seed + 4)) * (1 + .15 * math.sin(t * .3 - i * 1.3)), b * .75, -.2 * sd, 1, .7, .9, i + seed)
    o.update(crumbs(s.got(), 6)); g = np.full(q.shape, ' '); f = nz(q * .10 - t * .30 + seed, v * .42 + 3); e = np.abs(v) / np.maximum(w, .3) + .9 * (f - .5) + 1.2 * np.maximum(0, nz(q * .16 - t * .3, v * .1 + 40.) - .5) * k + np.clip((k - .72) / .28, 0, 1) * (.3 + 1.1 * f)
    g[m & (e < 1.12)] = 'k'; g[m & (e < 1.0)] = 'n'; g[m & (e < .82) & (v > 0)] = 'w'; z = e + 1.05 * np.clip((q - 2.4 * r) / (long * 1.05), 0, 1)
    for c_, h in (('r', 1.08), ('o', .86), ('s', .58), ('W', .24)): g[m & (z < h)] = c_
    o.update(px_of(g, x0, y0)); return o
def flame(way, t, r, long, up=1, seed=0, hot=1., gape=0.):
    """one whip of fire, thicker toward the head, white in the core; a high torn mane, and a darker flame wound round it the other way"""
    x0, y0, q, v = along(way, r * 2.6 + 3, up); w = girth(q, r, long, .1); m = (q > -r * .5) & (q < long + 2); P = max(26, r * 7); ph = 2 * math.pi * q / P + t * .24 + seed
    H = (1.35 * w + .8) * np.sin(ph); th = np.maximum(1., w * .46) * (.6 + .8 * nz(q * .22 - t * .3, v * .2 + 20)); near_ = np.cos(ph) > 0; on = m & (q > r) & (q < long * .92); coil = on & (np.abs(v - H) < th); u = (np.abs(v) - w * .9) / np.maximum(w, .5); lick = on & (np.abs(np.sin(ph - u * .9)) > .80) & (u > 0) & (u < 1.5) & (np.sign(v) == np.sign(np.sin(ph - u * .9))) & (np.abs(np.sin(ph - u * .9)) > .80 + .13 * u)
    g = np.full(q.shape, ' '); back = (coil & ~near_) | lick; g[back] = 'r'; g[back & (np.abs(v) > np.abs(H) + th * .1)] = 'w'; o = blown(way, t, r, long * COMB[0], up, seed, r * .95, 3.6, .56, 34, cuts=(.95, .62, .34), bow=-.24, gust=.2); o.update(px_of(g, x0, y0)); g = np.full(q.shape, ' ')
    e = np.abs(v) / np.maximum(w, .3) + .5 * (nz(q * .07 - t * .28 + seed, v * .38 + 3) - .5) + np.where(v < .1 * w, 2.4 * np.maximum(0, nz((q - np.abs(v) * 2) * .17 - t * .55, 60. + 0 * v) - .45), 0)
    for c_, k in (('r', 1.06), ('o', .88), ('s', .60), ('W', .24)): g[m & (e < k)] = c_
    f = coil & near_; g[f] = 'r'; g[f & (v - H < -th * .45)] = 'w'; o.update(px_of(g, x0, y0)); return o
BODY = dict(a=bones, b=smoke, c=flame)
def horns(kind, x, y, a, z, f, t, L):
    """what stands off the back of its skull, the head itself is untouched: a burnt horns, b a plume of smoke over short fire, c a mane"""
    H = Sheet(); T = dict(a=((-6, -4, 186, 12, 3, .26), (-6, 2, 164, 11, 2.6, -.3), (-1, -9, 210, 11, 2.4, .1)), b=((-3, -9, 206, 14, 2.6, .3), (-6, 2, 164, 11, 2.6, -.3), (0, 5, 140, 9, 2.4, -.4)), c=((-3, -9, 204, 25, 2.8, .3), (-6, -4, 188, 20, 3, .22), (-6, 2, 166, 14, 2.6, -.3), (3, -9, 226, 15, 2.2, .4), (-1, -9, 214, 21, 2.4, .1), (0, 5, 140, 11, 2.4, -.4)))[kind]
    for j, (u, v, an, ln, wd, bw) in enumerate(T): px, py = turned((u * z, v * z * f), a); H.tongue(x + px, y + py, a + an * f, ln * z * (1 + .16 * math.sin(t * .7854 + j * 2.1)), wd * z, bw * f, .8, .72, .5, j)
    o = H.fire((.74, .5, .27))
    if kind == 'a' and L > 1:
        for u, v, an, ln, wd in ((-4, -9, 200, 17, 1.9), (1, -10, 214, 12, 1.5))[:L]:
            P = []; px, py = turned((u * z, v * z * f), a); d = a + an * f
            for i in range(int(ln * z * 2)): k = i / (ln * z * 2); P.append((x + px, y + py, max(.55, wd * z * (1 - k)))); px += .5 * math.cos(math.radians(d + 46 * k * f)); py += .5 * math.sin(math.radians(d + 46 * k * f))
            for X, Y, R in P: [o.__setitem__((fl(X + i), fl(Y + j)), 'k') for i in range(-2, 3) for j in range(-2, 3) if math.hypot(i, j) <= R]
            for X, Y, R in P[1:-4]: o[fl(X), fl(Y - .4 * R)] = 'u'
    return o
def whole(kind, way, t, L, jaw=.2, look=None, r=5., up=1, body=1, seed=0, thin=0., size=1., headless=False, gape=0.):
    """body and head. -> (body px, head px)"""
    long = way.long * (1 - thin); b = (ribbon if kind == 'b' and RIBBON[0] else BODY[kind])(way, t, r, max(4, long), up * body, seed, 1., gape) if long > 3 else {}
    if kind == 'a' and RIBS[0] < 1 and b:            # folded short on the way home: nothing of it stands farther off than its flames
        K = np.array(list(b), float); D = np.hypot(*(K[:, None] - way.P[None]).transpose(2, 0, 1)).min(1); b = {p: v for (p, v), d in zip(b.items(), D.tolist()) if d < r * (1.3 + 2.2 * RIBS[0])}
    if headless: return b, {}
    x, y, dx, dy = way.at(0); a = look if look is not None else math.degrees(math.atan2(-dy, -dx)); o = horns(kind, x, y, a, size, up, t, L); o.update(head(x, y, a, jaw, size, up)); return b, o
