# slash_ring.py: b at rest: the tail lies as one ring on the grass round him, a gap of grass between it and his belly, plates along its back, its ends flat, one on the other like a blade put away
from slash_air import *
WAY = {'right': ((-17, -9), (-27, -6), (-29, 2), (-20, 9), (-2, 11), (17, 11), (32, 8), (41, 1), (40, -8)), 'down': ((10, -9), (22, -8), (26, 0), (16, 8), (0, 10), (-15, 8), (-25, 1), (-27, -9)), 'up': ((3, -4), (9, 4), (19, 4), (26, -2), (26, -9), (19, -15), (10, -18), (0, -19))}      # px from his feet, he looks right
SIZE = (.84, .95, 1.06)
def spline(P, n=14):
    Q = [P[0], *P, P[-1]]; o = []
    for a, b, c, d in zip(Q, Q[1:], Q[2:], Q[3:]):
        for i in range(n): t = i / n; o.append(tuple(.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t ** 3) for k in (0, 1)))
    return o + [P[-1]]
def ring(T, dir_, heat, light, grown=1.):
    """px round (0, 0), his feet. heat: how far from the ends back its edge burns and how hot, light: 0 to 1, where the light runs just now"""
    L = T.lv; k = SIZE[L - 1]; t = T.now_; W_ = [(x * k, y * k + (1 if dir_ != 'up' else 0)) for x, y in WAY['right' if dir_ in ('right', 'left') else dir_]]; x, y = W_[-1]; W_[-1] = (x, y - .8 * math.sin(t * .09)); Q = even(spline(W_), .5); m = len(Q) - 1; px = {}; B = .7; hot = {0: 'r', 1: 'o', 2: 's', 3: 'W'}[max(0, min(3, int(heat + .6)))]; back = 1 - min(1, .3 + heat * .3)
    def side(i): a, b = Q[max(0, i - 4)], Q[min(m, i + 4)]; g = math.dist(a, b) or 1; return -(b[1] - a[1]) / g, (b[0] - a[0]) / g
    sg = {'down': -1}.get(dir_, -1)                    # the back of the tail looks at him
    def lay(i, h, z): nx, ny = side(i); q = fl(Q[i][0] + nx * h * sg * SG), fl(Q[i][1] + ny * h * sg * SG); px[q] = z
    SG = 1 if side(m // 2)[1] > 0 else -1              # + is always toward him
    n = int(m * min(1, grown)); shut = int(m * B)
    for j in range(L - 1, -1, -1):                      # the ends: the lowest first, each a little shorter, a dark line between two
        e = int(m * (1 - .075 * j)); w = (2.6, 2.5, 2.4)[L - 1]; off = -2.1 * j
        for i in range(int(m * (B - .06)), min(n, e) + 1):
            u = (i - m * (B - .06)) / (e - m * (B - .06)); r = w * min(1, .5 + u * 1.6) * min(1, (1 - u) * 2.6) ** .8; h = -r
            while h <= r + .01: lay(i, h + off * min(1, u * 2.4), 'k' if j < L - 1 and h < -r + .9 else (('W' if hot == 'W' and .2 < u < .9 else 's' if L > 1 or hot in 'sW' else hot) if h > r - 1.05 else 'u' if h > -r * .3 else 'w')); h += .4
    for i in range(0, min(n, int(m * (B + .04))) + 1):
        u = i / m; r = lerp((3.1, 3.4, 3.7)[L - 1], 2., u / B) * (min(1, (n - i) / 22) ** .6 if n < m else 1); p = (i * .5 + u * 3) % 6; h = -r
        while h <= r + .01:
            s = (p + h * .6) % 6                         # plates: each lies over the next, a dark seam between
            lay(i, h, (hot if u > back and s > 1 else 'o' if L > 1 and s > 2 else 'r') if h > r - 1.05 else 'k' if s < .9 else 'r' if h > -r * .05 else 'w' if h > -r * .7 else 'k' if L == 1 else 'w'); h += .4
        if L > 1 and .1 < u < B - .05 and i % (22 if L == 2 else 18) < 5: q = i % (22 if L == 2 else 18); [lay(i, r + d * .5, 'u' if d < 2 else 's' if L == 3 else 'o') for d in range(1, int((5 - q) * (.8, .8, 1.)[L - 1]) + 1)]
    if light is not None:
        for q in list(px):
            i = min(range(0, m + 1, 3), key=lambda i: (Q[i][0] - q[0]) ** 2 + (Q[i][1] - q[1]) ** 2) if px[q] != 'k' else -99
            if abs(i / m - light + (q[1] % 3 - 1) * .008) < .03: px[q] = {'w': 'u', 'u': 'o', 'r': 'o', 'o': 's', 's': 'W'}.get(px[q], px[q])
        i = int(min(1, max(0, light)) * m)
        if L > 1 and light > .3 and i <= n: nx, ny = side(i); bx, by = Q[i][0] + nx * 3 * sg * SG, Q[i][1] + ny * 3 * sg * SG; [px.setdefault((fl(bx - d * .7 + a), fl(by - d)), 's' if d < 2 else 'o' if d < 3 + a % 2 else 'r') for a in range(-3, 3) for d in range(0, int((2, 3, 5)[L - 1] * (.4 + noise2(a, t, 3))))]
    if T.flash > 0: px = {q: 'W' if z in 'sor' else z for q, z in px.items()}
    return ink(px)
