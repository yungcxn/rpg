# comet_jaws.py: the great jaws of light of comet a, three ways to draw them (head is taken; rows and rake only for shapes.py). light, not a beast: snow within, a gold rim, orange only in the rags at the hinge; no eye, brow, horn or mane (that is the fire beast of chapter 2)
from leap_moves import *
from PIL import Image as _I, ImageDraw as _D
HOT = {1: 'sooorr', 2: 'sssooor', 3: 'Wsssooor'}
def filled(poly, box):                               # a polygon as cover 0..1 per px
    x0, y0, w, h = box; q = 4; im = _I.new('L', (w * q, h * q)); _D.Draw(im).polygon([((x - x0 + .5) * q, (y - y0 + .5) * q) for x, y in poly], fill=255); return np.asarray(im, float).reshape(h, q, w, q).mean((1, 3)) / 255
def far_from(way, X, Y):                             # px to a polyline
    d = np.full(X.shape, 999.)
    for (ax, ay), (bx, by) in zip(way, way[1:]):
        dx, dy = bx - ax, by - ay; n = dx * dx + dy * dy or 1; k = np.clip(((X - ax) * dx + (Y - ay) * dy) / n, 0, 1); d = np.minimum(d, np.hypot(X - ax - dx * k, Y - ay - dy * k))
    return d
def tooth(a, d, l, w, bend):                         # a fang: broad at the gum, bowed, its point sharp
    u = (math.cos(d), math.sin(d)); v = (-u[1], u[0]); L_, R_ = [], []
    for i in range(6): k = i / 5; h = w * (1 - k) ** .85; o = bend * l * k * k; L_.append((a[0] + u[0] * l * k + v[0] * (o + h), a[1] + u[1] * l * k + v[1] * (o + h))); R_.append((a[0] + u[0] * l * k + v[0] * (o - h), a[1] + u[1] * l * k + v[1] * (o - h)))
    return L_ + R_[::-1]
def fire(masses, rags, t, seed, hot, k=0., back=(-1, 0)):
    """masses: (polygon, mouth line, px from it to its coldest, how torn away from the line); rags: strokes of flame(). k 0..1: torn off, cold side first, blown along back"""
    P = [p for m in masses for p in m[0]] + [(q[a], q[a + 1]) for q in rags for a in (0, 4)]
    x0, y0 = math.floor(min(p[0] for p in P)) - 6, math.floor(min(p[1] for p in P)) - 6; w, h = math.ceil(max(p[0] for p in P)) + 7 - x0, math.ceil(max(p[1] for p in P)) + 7 - y0; X, Y = np.meshgrid(np.arange(x0, x0 + w), np.arange(y0, y0 + h)); V = np.full(X.shape, -9.)
    g = grain(X - back[0] * t * 1.5, Y - back[1] * t * 1.5, seed, 3.2) - .5; g2 = grain(X - back[0] * t * 1.5, Y - back[1] * t * 1.5, seed + 9, 2.2) - .5
    for poly, line, reach, tear in masses:
        d = far_from(line, X, Y) / reach; v = 1.08 - d * .86 + g * .34; on = (filled(poly, (x0, y0, w, h)) > .42) & (v + g2 * tear * np.clip(d, 0, 1.3) > .06 + k * (1.25 - .5 * np.clip(1 - d, 0, 1)) + g * k); V = np.where(on, np.maximum(V, np.maximum(v - .55 * k, .02)), V)
    n = len(hot); px = {(int(x), int(y)): hot[max(0, min(n - 1, int((1 - v) * n)))] for x, y, v in zip(X[V > -5], Y[V > -5], V[V > -5])}
    return {**flame(rags, t, seed, hot[1:] if len(hot) > 5 else hot, .75 + k, (back[0] * 1.6, -back[1] * 1.6), 2.6, None, .12 + .35 * k), **px} if rags else px
def turned(p, a, o=(0, 0)): c, s = math.cos(a), math.sin(a); return o[0] + p[0] * c + p[1] * s, o[1] + p[0] * s - p[1] * c      # y up in, screen out; a > 0 turns down
# the great jaws in profile: only a snout and a lower jaw, no skull behind them: past the hinge they run out in a few rags
UP_ = ((-.34, -.04), (-.2, .13), (.02, .22), (.2, .25), (.36, .26), (.6, .25), (.8, .35), (.97, .27), (1.06, .08), (.98, -.02)); UL = ((.98, -.02), (.84, .08), (.62, .02), (.4, .05), (.18, 0), (-.05, -.08))
LO_ = ((-.05, .08), (.2, .02), (.45, -.03), (.7, 0), (.93, .08)); LU = ((.93, .08), (.97, -.06), (.78, -.2), (.45, -.2), (.1, -.27), (-.22, -.2))
UT = {1: ((.9, .34, .075), (.52, .2, .07)), 2: ((.92, .38, .08), (.7, .15, .055), (.47, .24, .07)), 3: ((.93, .44, .085), (.74, .16, .05), (.56, .27, .07), (.34, .15, .06))}
LT = {1: ((.76, .26, .07),), 2: ((.8, .3, .07), (.55, .17, .06)), 3: ((.82, .33, .075), (.63, .15, .05), (.43, .2, .06))}
RAGS = ((-.12, .1, 172, .5, .085, 12), (-.2, -.02, 186, .34, .07, -16), (.0, .17, 163, .3, .06, 14), (-.1, .04, 179, .62, .05, 9), (.14, .22, 167, .24, .05, -12))       # x, y, way, long, thick, bend: all off the hinge, low and back, none stands up
LOWR = ((-.12, -.12, 190, .4, .08, -12), (.02, -.2, 199, .26, .06, 14), (-.16, -.08, 184, .54, .05, 8))
def line_at(L_, x):
    for a, b in zip(L_, L_[1:]):
        if min(a[0], b[0]) <= x <= max(a[0], b[0]): u = (x - a[0]) / ((b[0] - a[0]) or 1); return x, lerp(a[1], b[1], u)
RIM = {1: 3.3, 2: 2.7, 3: 2.3}                      # px of gold round the snow
def jaw(poly, line, o, R, L, t, seed, k):    # light: snow within, a gold rim all round; gold alone and torn towards the hinge o; k 0..1: let go, the hinge first, the edge of the mouth last
    x0, y0 = math.floor(min(p[0] for p in poly)) - 2, math.floor(min(p[1] for p in poly)) - 2; w, h = math.ceil(max(p[0] for p in poly)) + 3 - x0, math.ceil(max(p[1] for p in poly)) + 3 - y0; X, Y = np.meshgrid(np.arange(x0, x0 + w), np.arange(y0, y0 + h))
    g = grain(X + t * 1.5, Y, seed, 3.4) - .5; g2 = grain(X + t * 1.5, Y, seed + 9, 2.2) - .5; d = far_from(list(poly) + [poly[0]], X, Y); u = np.hypot(X - o[0], Y - o[1]) / R          # u: 0 hinge, 1.6 the snout's tip
    m = far_from(line, X, Y) / R
    on = (filled(poly, (x0, y0, w, h)) > .42) & (u + g2 * .5 > .1) & ((.3 * u + .75 * np.clip(1 - m * 4, 0, 1) + g * .8 > k * 1.5) | (k < .02)); heat = d + g * 2.6 - RIM[L] * (1 + 2.6 * np.clip(.62 - u, 0, 1)) - 5 * k; cold = (u + g * .5 < .3) | (k > .3) & (g < 0)
    return {(int(x), int(y)): 'W' if q > 0 else 'o' if c else 's' for x, y, q, c in zip(X[on], Y[on], heat[on], cold[on])}
def head(R, L, op, t, seed, k=0., born=1., rag=1.):  # op 0..1; the mouth's middle at 0, 0. the lower jaw first, the upper over it; rag: how long the rags off the hinge
    if op < .12: return shut_(R, L, t, seed, k)
    au, al = -math.radians(42 * op - 3), math.radians(36 * op); o = (-.58 * R, 0); sc = lambda p: (p[0] * R, p[1] * R); out = {}; low = {}
    for prof, line, a, T, s in ((LU, LO_, al, LT, -1), (UP_, UL, au, UT, 1)):
        G, F = [], []; ln = [turned(sc(p), a, o) for p in line]; poly = [turned(sc(p), a, o) for p in (prof + line[1:] if s > 0 else prof + line[:-1])]
        for x, l, w in T[L]: x, y = line_at(line, x); F.append((tooth(turned(sc((x, y + .05 * s)), a, o), a + s * math.pi / 2, l * R * (.3 + .7 * born) * (1 - .75 * k), w * R * (1 - .5 * k), .16 * s), [turned(sc((x, y)), a, o)] * 2, l * R * 1.7, .1))
        for i, (x, y, d, l, w, b) in enumerate((RAGS if s > 0 else LOWR)[:2 + L if s > 0 else L]): G += bow(*turned(sc((x, y)), a, o), d - s * math.degrees(a) * .5 * s, l * R * rag * (.8 + .25 * math.sin(t * .8 + i * 2)) * born * (1 + .5 * k), w * R, .8, .1, b, 5, .4)
        px = {**flame(G, t, seed, 'soor', .7 + k, (-1.6, 0), 2.6, None, .12 + .35 * k), **jaw(poly, ln, o, R, L, t, seed, k)}; fang = dict.fromkeys(fire(F, [], t, seed, 'WWWs', min(1, 1.6 * k)), 'W'); edge = {}
        for x, y in fang:
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if q not in fang and (q in px or s > 0 and q in low): edge[q] = 'o'
        lay = out if s > 0 else low; lay.update(px); lay.update(edge if k < .6 else {}); lay.update(fang if k < .6 else {})
    return low, out
# shut: long and low, the snout hooked down over the chin, the mouth one dark bent line and the fangs across it, up and down by turns
MOUTH = ((-.5, -.06), (-.3, .04), (-.05, .08), (.2, .02), (.45, -.07), (.7, -.02), (.88, .02), (1.0, -.05))
BROW_ = ((1.0, -.12), (1.0, -.36), (1.13, -.12), (1.17, .08), (1.06, .25), (.92, .17), (.78, .15), (.52, .09), (.3, .15), (.02, .36), (.06, .2), (-.12, .22), (-.42, .4), (-.3, .19), (-.68, .22), (-.54, .03)); CHIN = ((-.54, -.1), (-.7, -.24), (-.36, -.22), (-.32, -.38), (-.02, -.23), (.3, -.18), (.5, -.2), (.52, -.33), (.74, -.19), (.85, -.12))
OVER = {1: ((.8, .4, .06), (.36, .27, .055)), 2: ((.81, .42, .06), (.55, .24, .05), (.14, .3, .055)), 3: ((.81, .44, .06), (.62, .24, .045), (.32, .34, .055), (.02, .2, .045))}
BELOW_ = {1: ((.64, .33, .055),), 2: ((.67, .34, .055), (.35, .27, .05)), 3: ((.69, .38, .055), (.46, .28, .05), (.17, .32, .05))}
def shut_(R, L, t, seed, k):                         # k 0..1: it goes to sparks from the snout back
    sc = lambda P: [(x * R, -y * R) for x, y in P]; ln = red.crv([(x, y, 1) for x, y in sc(MOUTH)], 24); ln = [(x, y) for x, y, _ in ln]; P = sc(BROW_) + ln[::-1]; Q = sc(CHIN) + [q for q in ln[::-1] if q[0] < .85 * R]; x0, y0 = math.floor(-.6 * R) - 2, math.floor(-.3 * R) - 2; w, h = math.ceil(1.8 * R) + 6, math.ceil(.6 * R) + 6
    X, Y = np.meshgrid(np.arange(x0, x0 + w), np.arange(y0, y0 + h)); g = grain(X + t * 1.5, Y, seed, 3.4) - .5; g2 = grain(X + t * 1.5, Y, seed + 9, 2.2) - .5; u = (X / R + .54) / 1.67; there = (u + g2 * .3 < 1.12 - 1.25 * k) & (u + g2 * .35 > .06); px = {}
    put = lambda on, tone: px.update({(int(a), int(b)): tone for a, b in zip(X[on & there], Y[on & there])}); up, low = filled(P, (x0, y0, w, h)) > .42, filled(Q, (x0, y0, w, h)) > .42; m = far_from(ln, X, Y); e = far_from(sc(BROW_[3:]), X, Y); c = far_from(sc(CHIN), X, Y); hind = np.clip(.42 - u, 0, 1) * 9
    lay_ = lambda on, v: [put(on & (v <= b) & (v > a), z) for z, a, b in (('W', .86 - .08 * L, 9), ('s', .36, .86 - .08 * L), ('o', -.12, .36), ('r', -9, -.12))]; g3 = grain((X + t * 2) / 2.6, Y * 1.3 + 40, seed + 3, 2.2) - .5
    lay_(up, 1.05 - e / R / .2 + g3 * .9 - hind * .16); lay_(low, .98 - m / R / .19 + g3 * .9 - hind * .06); put((up | low) & (m < 2) & (m > 1), 'o'); put((up | low) & (m + g * .4 < 1.05), 'k')
    fang = {}
    for T, s in ((BELOW_[L], -1), (OVER[L], 1)):
        for x, l, wd in T: a = line_at(ln, x * R); fang.update(fire([(tooth((a[0], a[1] - 1.5 * s), s * math.pi / 2, l * R, wd * R, .12 * s), [a] * 2, l * R * 1.7, .0)], [], t, seed, 'WWWW'))
    fang = {q: 'W' for q in fang if (q[0] / R + .54) / 1.67 < 1.1 - 1.25 * k}; rim = {n: 'r' for x, y in fang for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if n in px and px[n] != 'k'}
    G = []; [G.extend(bow(x * R, -y * R, d, l * R * (.8 + .25 * math.sin(t * .8 + i * 2)), wd * R, .8, .1, b, 5, .4)) for i, (x, y, d, l, wd, b) in enumerate(((-.42, .06, 172, .3, .08, 10), (-.44, -.1, 188, .24, .07, -12), (-.3, .14, 164, .22, .06, 12), (-.34, -.2, 197, .2, .05, 8))[:1 + L])]
    return {}, {**flame(G, t, seed, 'soor', .7 + k, (-1.6, 0), 2.6, None, .12 + .4 * k), **px, **rim, **fang}
# rows: the mouth from its front, an arch above and one below, fangs of unlike length
def rows(R, L, op, t, seed, k=0., born=1.):
    M, G = [], []; W_ = .62 * R; gap = op * .5 * R
    for s in (-1, 1):
        N = 12; y = lambda u, s=s: s * (gap * (1 - .55 * abs(u) ** 2.2)); th = lambda u: (.2 - .15 * abs(u) ** 1.5) * R; ln = [(W_ * (2 * i / N - 1), y(2 * i / N - 1)) for i in range(N + 1)]
        M.append((ln + [(x, q + s * th(x / W_)) for x, q in ln[::-1]], ln, .24 * R, .9)); F = {1: (-.55, .5), 2: (-.72, -.42, .1, .55), 3: (-.8, -.52, -.16, .22, .6, .85)}[L] if s < 0 else {1: (-.05,), 2: (-.18, .32), 3: (-.36, .02, .42, .72)}[L]
        for i, u in enumerate(F): l = (.4, .24, .19, .34, .42, .2)[(i + (s > 0)) % 6] * R * born; r = (W_ * u, y(u)); M.append((tooth((r[0], r[1] + s * .05 * R), -s * math.pi / 2 + .25 * u * s, l, .085 * R, .1 * (1 if u > 0 else -1) * s), [r, r], l * 1.15, .1))
        for i in range(3 + 2 * L): u = -.85 + 1.7 * i / (2 + 2 * L); G += bow(W_ * u, y(u) + s * th(u) * .7, -s * 90 - s * 0 + 40 * -u * -s + 14 * math.sin(i * 2.3 + t * .5), R * (.16 + .2 * noise2(i, s, seed)) * (1 + k), .06 * R, .7, .1, 30 * s, 4, .4)
    return fire(M, G, t, seed, HOT[L], k, (0, -1))
# rake: only the fangs, each a torn streak of light on its way in; no gum, the mouth is the gap between them
def rake(R, L, op, t, seed, k=0., born=1.):
    G = []
    for s in (-1, 1):
        n = 2 + L + (s < 0)
        for i in range(n):
            u = -1 + 2 * (i + .5 * (s > 0)) / (n - 1 + .5); l = (.46, .3, .4, .26, .5, .34)[(i + 2 * (s > 0)) % 6] * R; x = .6 * R * u; tip = s * (op * .3 * R * (1 - .5 * u * u) - (1 - op) * .1 * R); G += bow(x, tip, -s * 90 - 24 * u * s * -1, l, .5, 1.1, .2, -40 * u * s, 5, .11 * R * (1 - k))
    return flame(G, t, seed, HOT[L], .7 + k, (0, 1), 2.6, None, .12 + .3 * k)

# a stroke of light: the one brush for the streaks, the star, the bow and what is knocked out of the ground
def brush(way, wide, t, seed, hot, tear=.9, heat=1., side=0, fat=.6, end=.0):
    """way: px points, the last its front. wide at its fullest (fat of the way along), grain along the way, hind end in rags; side 1/-1: hot along that edge, thin and cold to the other; end: its front opens too, 0..1"""
    A = np.array(way, float); S = np.r_[0, np.cumsum(np.hypot(*np.diff(A, axis=0).T))]; T = S[-1]
    if T < 2: return {}
    m = wide + 3; x0, y0 = np.floor(A.min(0) - m); x1, y1 = np.ceil(A.max(0) + m); X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); D = np.full(X.shape, 999.); U = np.zeros(X.shape); C = np.zeros(X.shape)
    for i in range(len(A) - 1):
        (ax, ay), (bx, by) = A[i], A[i + 1]; dx, dy = bx - ax, by - ay; n = dx * dx + dy * dy
        if n < .01: continue
        k = np.clip(((X - ax) * dx + (Y - ay) * dy) / n, 0, 1); px, py = X - ax - dx * k, Y - ay - dy * k; d = np.hypot(px, py); w = d < D; D = np.where(w, d, D); U = np.where(w, S[i] + k * n ** .5, U); C = np.where(w, np.sign(dx * py - dy * px), C)
    u = np.clip(U / T, 0, 1); g = grain(U / 3.4 - t * .7 + 90, D * C / 1.1 + 40, seed, 1.6); g3 = grain(U / 2 - t * .5 + 50, D * C + 30, seed + 5, 2.4)
    W_ = wide * np.where(u < fat, (u / fat) ** .55 * .85 + .15, (1 - np.clip((u - fat) / (1 - fat), 0, 1) ** 2.4) * (1 - end) + end) + .45; v = D / W_; v = np.where(C * side < 0, v * 2.2, v) if side else v
    on = (v < 1.05 + (g - .5) * .5) & (g * .7 + g3 * .3 > tear * (1 - u) ** 1.1 * .78 + .1 * np.clip(v, 0, 1)); q = heat * (.34 + .74 * u ** .8) - .42 * v ** 1.4 + (g - .5) * .5 + (.25 * (v - .4) if side else 0); n = len(hot)
    return {(int(a), int(b)): hot[max(0, min(n - 1, int((1 - c) * n)))] for a, b, c in zip(X[on], Y[on], q[on])}
LINE = {1: 'sooor', 2: 'Wssoor', 3: 'WWsssoor'}
def beam(a, r0, r1, wide, hot, squat=1.):              # a straight ray off 0, 0: broad and hot at its root, a hair at its end; hot: its colours from root to end
    c, s, out = math.cos(math.radians(a)), -math.sin(math.radians(a)) * squat, {}; n = max(1, math.ceil((r1 - r0) * 1.6))
    for i in range(n + 1):
        r = lerp(r0, r1, i / n); u = (r - r0) / max(1, r1 - r0); h = max(0, wide * (1 - u) ** .8 / 2 - .5); m = math.ceil(h)
        for j in range(-m, m + 1):
            if abs(j) <= h + .3: v = min(len(hot) - 1, int(u * len(hot)) + (abs(j) > h - .4 and h > .6)); q = fl(c * r - s * j), fl(s * r + c * j); out[q] = hot[v] if q not in out else min(out[q], hot[v], key=hot.index)
    return out
