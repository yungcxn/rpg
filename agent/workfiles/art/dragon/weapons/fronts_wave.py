# fronts_wave.py: the Breaker's body: a sea wave of fire seen from the side. its skin runs from the grass up the back, over the crest and out in a hooked lip; the streaks run with it; under the lip the hollow is open grass
from fire_kit import *
def fl(v): return math.floor(v + .5)
# outline of one slice, crest = 1 high: BACK from the tail over the crest to the tip, FACE from the foot up the hollow to the same tip. low swell, standing, curled, thrown down
BACK = np.array([[(-1.5, 0), (-1., .1), (-.6, .25), (-.25, .42), (0, .5), (.2, .46), (.34, .34)], [(-1.4, 0), (-.88, .17), (-.48, .46), (-.2, .78), (.0, 1.), (.17, 1.1), (.34, 1.06)],
                 [(-1.55, 0), (-.95, .16), (-.5, .5), (-.12, .88), (.36, 1.02), (.78, .84), (.9, .46)], [(-1.6, 0), (-1., .1), (-.45, .3), (.1, .52), (.68, .56), (1.12, .34), (1.3, .02)]])
FACE = np.array([[(.62, 0), (.52, .04), (.45, .1), (.4, .17), (.37, .24), (.35, .3), (.34, .33)], [(.6, 0), (.3, .07), (.13, .28), (.09, .52), (.12, .76), (.2, .94), (.33, 1.05)],
                 [(.72, 0), (.26, .07), (.02, .28), (.0, .56), (.2, .8), (.56, .8), (.86, .47)], [(.6, 0), (.3, .03), (.16, .12), (.18, .27), (.5, .39), (.96, .25), (1.27, .0)]])
R1, R2 = (np.array([noise2(i, k, 4) for i in range(97)]) for k in (1, 2))
def spline(P, k):                                   # smooth through all points, k 0 .. 1
    n = len(P) - 1; i = np.minimum((k * n).astype(int), n - 1); f = (k * n - i)[:, None]; Q = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]]); a, b, c, d = Q[i], Q[i + 1], Q[i + 2], Q[i + 3]
    return .5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f ** 2 + (3 * b - a - 3 * c + d) * f ** 3)
def wave(H, L, t, seed=0, rise=1., bend=1., fall=0., lv=2, slope=.0, deep=.5):
    """px of a wave that rolls to the right, foot at 0, 0. H its crest, L half as deep as it is wide"""
    s = rise if rise < 1 else 1 + bend if fall <= 0 else 2 + fall; s = min(2.999, max(0, s)) if rise >= 1 else rise
    s = min(2.999, rise + (bend if rise > .6 else 0) * (1 if rise >= 1 else .5) + fall); i, f = int(s), s - int(s); B = BACK[i] * (1 - f) + BACK[i + 1] * f; F = FACE[i] * (1 - f) + FACE[i + 1] * f
    grow = min(1, .45 + .55 * rise) * H; px = {}; young = min(1, max(0, (1.3 - s) / .4)); n = int((3.2 + 3 * (young > 0)) * H); k = np.linspace(0, 1, n); U = np.arange(L, -L - .1, -.7); tongue = 2.2 + .1 * L
    curl = max(0, s - 1)
    for u in U:
        q = u / L; own = noise2(int((u + 40) // tongue / 1), 3, seed); size = (1 - .38 * max(0, q) ** 1.6 - .16 * max(0, -q) ** 3) * (.9 + .2 * vn(np.array(u / 4. + seed), t * .05)); h = grow * float(size)
        reach = 1 - (.42 * vn(np.array(u / 4.5 + 5 + seed), t * .04) if curl > .1 else .12 * vn(np.array(u / 2. + seed), t * .1)) * (abs(u + L) > 1.2)
        k_ = k * float(reach); b, a = spline(B, k_) * h, spline(F, k_) * h; m = max(3, int(np.hypot(*(b - a).T).max() * 1.5)); v = np.linspace(0, 1, m)[:, None]
        X = b[None, :, 0] * (1 - v) + a[None, :, 0] * v; Y = b[None, :, 1] * (1 - v) + a[None, :, 1] * v; K = np.broadcast_to(k_, X.shape); V = np.broadcast_to(v, X.shape)
        thick = np.hypot(*(b - a).T)[None, :]; A = V * thick - (u + L) * deep * .9; run = vn(A / 2.1 + 40 + seed, K * 3.4 - t * .16)             # long streaks that climb the back and fly out over the lip
        tail = (K < .26) & (vn(V * 7 + u * .6 + seed, K * 14 - t * .12) > .25 + 2.4 * K); tip = (K > reach - .16) & (vn(V * 2.6 + u * .7 + seed, K * 5 - t * .3) > .95 - 3.2 * (reach - K))
        J = np.floor(A / 1.9 + 60 + .8 * np.sin(K * 7 + seed)).astype(int); own = R1[(J + seed * 7) % 97]; run = (K * (1.1 + .7 * R2[(J + seed) % 97]) - t * (.045 + .03 * own) + own * 5) % 1.
        c = np.full(X.shape, 'r', dtype='U1'); lit = (.36 + .1 * lv + .22 * np.clip(K * 1.4 - .3, 0, 1)) * (1 - .35 * V); c[run < lit] = 'o'; c[(run < lit * .66) & (run > lit * .1) & (K > .22 + .2 * own)] = 's'; c[(run < lit * (.18 + .13 * lv)) & (run > lit * .2) & (K > .5) & (lv > 1)] = 'W'
        c[(run > .8 + .1 * own) & (K > .1) & (A > 0)] = 'w'; c[(V > .74 - .2 * own) & (K > .2)] = 'w';         rim = (A + 2 * L * deep * .9 < 1.6 + .5 * lv * (K > .55)); 
        c[rim & (K > .2)] = 'o'; c[rim & (K > .42)] = 's'; c[rim & (K > .62) & (lv > 1)] = 'W'
        if young > .1: c[(c == 'w') & (vn(A / 2.1 + 9, K * 9 + t * .1) > .18)] = 'r'
        if young:                                   # before it bends: a wide ragged lip along the ground, its crest are three tongues (Wave.draw)
            Y = Y * (1 - young * (.62 - .2 * vn(X / 5. + 30 + u * .1, Y * 0 + t * .08))); X = X * (1 + .7 * young * (1 - min(1, rise) * .6))
        sx, sy = fl(u * slope), fl(-u * deep)
        for x, y, z in zip(X[~(tail | tip)], Y[~(tail | tip)], c[~(tail | tip)]): px[fl(x) + sx, sy - fl(y)] = z
    size = grow * (1 - .3 * fall); w_ = min(1, .35 + .65 * rise)
    for i in range(6):                              # claws of the lip: each hooks forward and down, none as long as the next
        k0 = (.72, .8, .86, .92, .97, .995)[i]; u = L * (.7, .2, -.35, .45, -.75, -.1)[i]; p, q = spline(B, np.array([k0 - .04, k0])) * grow * (1 - .3 * max(0, u / L)); d = (q - p) / (math.hypot(*(q - p)) or 1); own = noise2(i, 7, seed); l = size * (.16 + .13 * own) * (1 + .3 * math.sin(t * .5 + i * 2.3)) * w_ * (.5 + .5 * min(1, curl)) * (1 - young)
        for j in range(15):
            z = j / 14; x, y = q + d * l * z * 1.05 + np.array([-.1 * z * z, -.85 * z * z]) * l * (.4 + .6 * min(1, curl)); r = (.05 * H) * (1 - z) ** .6
            for a in np.arange(-r, r + .5, .8): px[fl(x + a * d[1]) + fl(u * slope), fl(-u * deep) - fl(y - a * d[0])] = 'o' if z > .7 or a < -.2 * r else 's'
    for i in range(2 + lv):                         # rags the run of it tears off the crest: loose, they stay behind it
        age = (t * .07 + noise2(i, 3, seed)) % 1; k0 = .42 + .1 * i % .3; q = spline(B, np.array([k0]))[0] * grow; u = L * (.6, -.3, .1, .8, -.6)[i]; l = (5 + 5 * noise2(i, 4, seed)) * (1 - age) * w_; x0, y0 = q[0] - 14 * age - 1, q[1] + 2 + 9 * age ** .7 * w_
        for j in range(12):
            z = j / 11; r = 1.7 * (1 - age) * math.sin(math.pi * (.15 + .85 * z) ** .7)
            for a in np.arange(-r, r + .1, .8): px[fl(x0 - l * z) + fl(u * slope), fl(-u * deep) - fl(y0 + a + 2.5 * z * z)] = 'r' if z > .55 or age > .6 else 'o' if z > .2 else 's'
    if px:                                          # no hole in the lip: a spot there is an eye
        xs, ys = zip(*px); x0, x1, y0, y1 = min(xs) - 1, max(xs) + 1, min(ys) - 1, max(ys) + 1; out, new = {(x0, y0)}, [(x0, y0)]
        while new:
            x, y = new.pop()
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if x0 <= q[0] <= x1 and y0 <= q[1] <= y1 and q not in out and q not in px: out.add(q); new.append(q)
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1): (x, y) in px or (x, y) in out or px.__setitem__((x, y), px.get((x - 1, y), 'o'))
    for a, b in [q for q in px if sum((q[0] + a, q[1] + b) in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) < 2]: del px[a, b]
    return px
