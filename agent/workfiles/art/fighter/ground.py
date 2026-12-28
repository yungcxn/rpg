# ground.py: the one broken ground all weapons of the fighter share (waves 2 to 4). crater(): turf beaten in, plates of sod tilted up round a floor of
# broken earth, light on every edge, black only in the gaps, so that it is no dark blot at 1x. python3 ground.py -> scratch/fighter/new/ground.png
from blaze import *
def poly(p):                                         # the px inside a closed way, even odd
    m = np.zeros((H, W), bool)
    for (x0, y0), (x1, y1) in zip(p, p[1:] + p[:1]):
        if y0 != y1: m ^= ((y0 > YY) != (y1 > YY)) & (XX < (x1 - x0) * (YY - y0) / (y1 - y0) + x0)
    return m
def grow(m): q = m.copy(); q[1:] |= m[:-1]; q[:-1] |= m[1:]; q[:, 1:] |= m[:, :-1]; q[:, :-1] |= m[:, 1:]; return q
def crater(a, x, y, r, seed=1, sq=2.3, kick=0, k=1.0, lit=None):
    """middle x, y on the picture, r half its width (7 to 40); kick -1..1: the blow went that way, its flaps stand higher; k 0..1: how far it is open"""
    k = min(1, k); r = r * (.5 + .5 * k); g = random.Random(seed * 7 + 1); dx, dy = XX - x, (YY - y) * sq; th = np.arctan2(dy, dx); d = np.hypot(dx, dy)
    rim = r * (.92 + .3 * (noise(np.cos(th) * 2 + 20, np.sin(th) * 2 + 20, seed) - .5) + .3 * (noise(np.cos(th) * 6 + 40, np.sin(th) * 6 + 40, seed + 1) - .5)); inside = d < rim; S = [(0, 0)]
    for q in ((.55,) if r < 14 else (.38, .75)): n = max(4, round(q * r / 2.6 if r < 20 else q * r / 3.6)); o = g.uniform(0, 6); S += [(math.cos(A) * r * q, math.sin(A) * r * q) for i in range(n) for A in (o + (i + g.uniform(-.3, .3)) / n * math.tau,)]
    D = np.stack([np.hypot(dx - u, dy - v) for u, v in S]); o = np.sort(D, 0); near = D.argmin(0); gap = (o[1] - o[0]) < 1.3
    a[inside] = NUM['n']; deep = inside & (dy < -.1 * r) & (d > .35 * rim); a[inside & gap] = NUM['k']; top = inside & ~gap & (np.roll(gap, 1, 0) | np.roll(near, 1, 0) != near); a[top & (hash_(near, near, seed) > .45) & (dy > 0)] = NUM['b']; sod_ = inside & ~gap & (hash_(near, near * 3, seed + 2) > .42) & (near > 0); a[sod_] = NUM['g']; a[sod_ & top] = NUM['l']; a[inside & ~np.roll(inside, 1, 0)] = NUM['k']
    X = np.nonzero(inside.any(0))[0]                 # one torn lip all round: behind it stands up, its earth seen; before it the grass side, low
    if len(X) < 3: return inside
    x0, x1 = X[0], X[-1]; cuts = [x0 - 1.0]
    while cuts[-1] < x1 + 1: cuts.append(cuts[-1] + g.uniform(.16, .36) * r + 1.5)
    tall = [(g.uniform(.35, 1.0), g.uniform(.2, .8)) for _ in cuts]
    for X_ in range(x0, x1 + 1):
        col = np.nonzero(inside[:, X_])[0]; t, b = col[0], col[-1]; i = max(j for j, q in enumerate(cuts) if q <= X_); u = (X_ - cuts[i]) / (cuts[min(i + 1, len(cuts) - 1)] - cuts[i] or 1); z, p = tall[i]; saw = (u / p if u < p else (1 - u) / (1 - p)); side = (X_ - x) / r; e = max(0, 1 - side * side) ** .35
        h = round((1 + r * .13) * (.25 + .75 * saw) * z * e * (1 + .6 * kick * side) * k); f = round((.8 + r * .13) * (.2 + .8 * saw) * tall[-1 - i][0] * e * k)
        for j in range(h + 1):
            Y = t - j
            if 0 <= Y < H: a[Y, X_] = NUM['g' if j >= h - (r > 20) else 'n' if saw < .3 or hash_(X_ // 2, Y // 2, seed) > .8 else 'b']
        w = round(r * .07 * (.6 + .8 * saw) * e)     # the wall goes on down inside, in the light, then its foot in the dark
        for j in range(1, w + 3):
            Y = t + j
            if Y < b - f and inside[Y, X_]: a[Y, X_] = NUM['k' if j > w else 'n' if saw < .3 or hash_(X_ // 3, Y // 2, seed + 1) > .72 else 'b']
        for j in range(f + 1):
            Y = b - j
            if 0 <= Y < H and inside[Y, X_]: a[Y, X_] = NUM['l' if j == f and f else 'g']
        if f and 0 <= b - f - 1 < H and inside[b - f - 1, X_]: a[b - f - 1, X_] = NUM['k']
        if b + 1 < H and a[b + 1, X_] == NUM['l'] and hash_(X_ // 3, 1, seed) > .35: a[b + 1, X_] = NUM['g']
    if lit is not None: lit |= inside
    return inside
def scar(a, x, y, r, seed=1, n=5, sq=2.3):           # short cracks that run out of it into the grass, unequal, none straight
    g = random.Random(seed * 5 + 2)
    for i in range(n): A = (i + g.uniform(-.35, .35)) / n * math.tau; L = r * g.uniform(.3, .8); q = jag(x + math.cos(A) * r, y + math.sin(A) * r / sq, x + math.cos(A) * (r + L), y + math.sin(A) * (r + L) / sq, .3, seed + i, 4); trace(a, q, 'n', 1); trace(a, q[:len(q) // 2 + 1], 'k', 1)
if __name__ == '__main__':                           # one of each size on the grass, 1x and 3x
    a = nums(Air(3).sc.ground)
    for X, Y, R, s in ((26, 30, 9, 1), (70, 30, 16, 2), (140, 44, 34, 3), (50, 84, 22, 4), (120, 92, 18, 5), (176, 90, 12, 6)): crater(a, X, Y, R, s); scar(a, X, Y, R, s)
    o = Image.fromarray(PAL[a]); z = Image.new('RGB', (W * 4, H * 3)); z.paste(o, (0, 0)); z.paste(o.resize((W * 3, H * 3), 0), (W, 0)); z.save(f'{OUT}/ground.png')
