# slash_ring.py: b at rest: Three Ends as drawn, laid on the grass round him: the braid thick at his hip and thin where it parts, a gap of grass between it and his belly, then the ends spread flat beside each other: 1 one, 2 hook and wedge, 3 the thorn too
from slash_air import *
from lash_rig import Curve, bone
import red
WAY = {'right': ((-16, -9), (-26, -8), (-31, 0), (-24, 8), (-9, 12), (8, 12)), 'down': ((11, -9), (23, -9), (29, -1), (21, 8), (9, 12), (-3, 12)), 'up': ((2, -4), (6, 5), (17, 8), (27, 4), (31, -4))}      # px from his feet to where the ends part, he looks right
ENDS = {'right': dict(hook=((18, 8.4), (28, 7), (36.5, 4)), wedge=((14, 14.6), (22, 15.6)), thorn=((17, 12), (26, 11.6)), one=((17, 11), (26, 10))), 'down': dict(hook=((-13, 9), (-21, 8), (-28.5, 5)), wedge=((-9, 14.6), (-17, 15.6)), thorn=((-12, 12), (-21, 11.6)), one=((-12, 11), (-20, 9))), 'up': dict(hook=((31, -10), (30, -17), (26, -22)), wedge=((35, -9), (38, -15)), thorn=((36, -2), (41, -3)), one=((31, -10), (30, -16)))}      # each its own bend on from there
SIZE = (.84, .95, 1.06)
def spline(P, n=14):
    Q = [P[0], *P, P[-1]]; o = []
    for a, b, c, d in zip(Q, Q[1:], Q[2:], Q[3:]):
        for i in range(n): t = i / n; o.append(tuple(.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t ** 3) for k in (0, 1)))
    return o + [P[-1]]
def ring(T, dir_, heat, light, grown=1.):
    """px round (0, 0), his feet. heat: how far from the ends back its edge burns and how hot, light: 0 to 1, where the light runs just now"""
    L = T.lv; t = T.now_; d_ = 'right' if dir_ == 'left' else dir_; k = SIZE[L - 1]; g_ = min(1, grown); W_ = [(x * k, y * k) for x, y in WAY[d_]]; Q = spline(W_); Q = Q[:max(16, int(len(Q) * g_))]; C = Curve(Q[::6] + Q[-1:]); N = C.L; Z = {}; m = (2, 2, 3)[L - 1]; A, R, w = (2., 2.4, 2.7)[L - 1], (2.4, 2.5, 2.4)[L - 1], (2.1, 2.3, 2.6)[L - 1]
    for i in range(m):                              # the strands, one over the other; toward the ends all of it half as thick
        for j in range(int(N * 2) + 1):
            d = j / 2; e = d / N; thin = lerp(1.18, .62, e); a = math.tau * (i / m + (e + .05 * math.sin(e * 9 + 1)) * w); v, z = A * math.sin(a) * thin, math.cos(a); r = R * thin * (1.1, .96, .9)[i]; x, y = C.p(d, v)
            for X in range(fl(x) - 4, fl(x) + 5):
                for Y in range(fl(y) - 4, fl(y) + 5):
                    q = math.hypot(X - x, Y - y) / r
                    if q <= 1 and ((X, Y) not in Z or z - q * .12 > Z[X, Y][0]): Z[X, Y] = (z - q * .12, i, -(X - x) * .4 / r - (Y - y) * .9 / r, d)
    T_ = {1: ('rww', 'uwk'), 2: ('rwk', 'uwk'), 3: ('rwk', 'suw', 'wwk')}[L]; px = {}; U = {}
    for (x, y), (z, i, l, d) in Z.items():
        under = any((q := Z.get((x + a, y + b))) and q[1] != i and q[0] > z + .25 for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))); px[x, y] = 'k' if under or (l > -.3 and int(d * 2 + i * 3) % (9 + 2 * i) == 0) else T_[i][0 if l > .42 else 1 if l > -.45 else 2]; U[x, y] = d / N * .72
    def over(o, u):                                 # a part on the others, its own dark line round it
        for q, z in ink(o).items():
            if z == 'k' and q not in o and px.get(q) is None: continue
            px[q] = z; U[q] = u
    for i in range(3 + 2 * L):                       # thorns along the braid, the ones toward him longer
        d = N * (.12 + .8 * i / (2 + 2 * L)); s_ = 1 if i % 2 else -1; h = (3.2, 4.2, 5.2)[L - 1] * (1, .7, 1.2)[i % 3] * lerp(1.1, .8, d / N); b = (A + R) * lerp(1.1, .6, d / N) - .6
        if d < N - 4: over({q: ('u' if L < 3 else 's') for q in red.poly([C.p(d - 1.8, b * s_), C.p(d + 2.4, (b + h) * s_), C.p(d + 1.6, b * s_)], 's')}, .72 * d / N)
    x0, y0, *_ = C.at(N - 2); E = ENDS[d_]; bow_ = -1 if d_ == 'right' else 1
    def way(n, r): P = [(x0, y0)] + [(x0 + (x * k - W_[-1][0]) * g_, y0 + (y * k - W_[-1][1]) * g_) for x, y in E[n]]; P[-1] = (P[-1][0], P[-1][1] - .7 * math.sin(t * .09 + len(n))); S = spline(P, 5); a, b = S[-4], S[-1]; return [(x, y, r * (1 - .5 * i / len(S))) for i, (x, y) in enumerate(S)], math.atan2(b[1] - a[1], b[0] - a[0])
    def tip(P, q, *S): x, y, _ = P[-1]; c_, s_ = math.cos(q), math.sin(q); return [(x + c_ * a * g_ - s_ * b * g_ * -bow_, y + s_ * a * g_ + c_ * b * g_ * -bow_, *r) for a, b, *r in S]
    if L == 1:                                      # one, torn into strips, a blade at its point
        P, q = way('one', 2.7); n = len(P); over(red.mass(P, 'rwk', (0, -.9), 4), .85)
        for i, l, s_ in ((2, 4.4, 1), (5, 3.4, -1), (8, 3.8, 1)):       # torn: plates stand off it like thorns
            x, y, r = P[min(n - 1, i)]; f_ = -bow_; over({z: 'u' for z in red.poly([(x - 2 * f_, y - s_ * r * .6), (x - 3.4 * f_, y - s_ * (r + l * .8 * g_)), (x + 1.6 * f_, y - s_ * r * .6)], 'u')}, .85)
        over(bone(tip(P, q, (-2.4, 0, 1.9), (3, -.4, 1.7), (8, -2.6, 1.2), (12, -7, .4)), 'suw'), 1.)
    else:
        if L == 3: P, q = way('thorn', 2.2); over(red.mass(P, 'suw', (.1, -.8), 4), .85); over(bone(tip(P, q, (1, 0, 1.1), (3.2, -2.6, .8), (5.4, -4.2, .4)), 'suw'), 1.); over(bone(tip(P, q, (-2, 0, 1.6), (5, -.6, 1.4), (11, .4, .5)), 'suw'), 1.)
        P, q = way('hook', 2.7); over(red.mass(P, 'uwk' if L == 2 else 'wwk', (-.1, -.9), 4), .85); over(bone(tip(P, q, (-3, .2, 1.9), (2, -.6, 1.9), (5.6, -3.4, 1.7), (6.4, -7.6, 1.3), (3.6, -11, .5)), 'suw'), 1.)
        P, q = way('wedge', 2.4); over(red.mass(P, 'rwk', (.1, -.8), 4), .85); S = ((-4, 1.4), (-.5, 2), (-4.6, 6.4), (5, 5.2), (18, -.4), (7, -2.6), (3.4, -4.6), (2.6, -2), (-3, -1.6)) if L == 3 else ((-3, 1.6), (-1, 4.6), (4, 3.6), (14, -1), (5, -3), (0, -1.8)); over({z: 'w' for z in red.poly(tip(P, q, *S), 'w')}, 1.)
        top = (((2.8, -2.4), (3.6, -4.2)), ((3.6, -4.2), (7, -2.4)), ((7, -2.4), (17.4, -.4))) if L == 3 else (((0, -1.6), (5, -2.6)), ((5, -2.6), (13.4, -1)))
        for a, b in top: [px.__setitem__((fl(x), fl(y)), 's') for x, y in tip(P, q, *[(lerp(a[0], b[0], i / 14), lerp(a[1], b[1], i / 14)) for i in range(15)])]
        for x, y in tip(P, q, *[(1 + (8 if L == 3 else 5) * i / 9, .8 - .1 * i) for i in range(10)]): px[fl(x), fl(y)] = 'o' if L == 3 else 'u'
    # the count: the edge toward him burns from the ends back, then the seams between the strands, then low fire stands on it
    hot = 'roosW'[max(0, min(4, int(heat + .9)))]; seam = ' rroo'[max(0, min(4, int(heat + .4)))]; back = 1 - min(1, .22 + heat * .3); o = dict(px); fl_ = {}
    for (x, y), z in px.items():
        u = U.get((x, y), 0); g = soft(x * .5 + t * .07, y * .5, 11)
        if u <= back: continue
        if (x, y - 1) not in px:
            if z != 'k' and g < .5 + .16 * heat: o[x, y] = hot
            if heat > 1.7 and g < .62: h = (heat - 1.2) * (1.3, 1.8, 2.2)[L - 1] * (soft(x * .7, t * .5, 5) * 1.9 - .55); [fl_.setdefault((x - fl(q * .4), y - 1 - q), 's' if q < h * .4 else 'o' if q < h * .75 else 'r') for q in range(int(h + .5))]
        elif (x, y - 2) not in px and z in 'rwu' and heat > 1.4 and g < .22 * heat: o[x, y] = 'o'
        elif z == 'k' and seam != ' ' and g < .3 + .14 * heat: o[x, y] = seam
    if light is not None:
        up = {'w': 'u', 'u': 'o', 'r': 'o', 'o': 's', 's': 'W'}
        for q, z in px.items():
            if z != 'k' and abs(U.get(q, 0) - light + (q[1] % 3 - 1) * .008) < .035: o[q] = up.get(o[q], o[q])
        if L > 1 and .2 < light < .72 and grown >= 1: bx, by = C.p(light / .72 * N, 0); by -= 3; [o.setdefault((fl(bx - d * .7 + a), fl(by - d)), 's' if d < 2 else 'o' if d < 3 + a % 2 else 'r') for a in range(-3, 3) for d in range(0, int((2, 5, 7)[L - 1] * (.4 + noise2(a, t, 3))))]
    if T.flash > 0: o = {(x, y): 'W' if z == 's' or z in 'or' and (x, y - 1) not in px else z for (x, y), z in o.items()}
    return {**ink(o), **{q: z for q, z in fl_.items() if q not in o}}
