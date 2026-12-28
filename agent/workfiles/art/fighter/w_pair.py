# w_pair.py: Fire and Frost. heat climbs, cold lies down: fire is tongues that stand up (flames), frost needles, ferns and white breath over
# the ground (needles, breath); where they touch a white torn seam, never a mix. band(): both as one road, the seam its middle. scorch() and
# rime() turn the field itself to ash and to winter. w_pair_shapes.py: the twelve stills.
from blaze import *
TAU = math.tau
def rolled(m, dx, dy): h, w = m.shape; return m[np.clip(np.arange(h) - dy, 0, h - 1)][:, np.clip(np.arange(w) - dx, 0, w - 1)]
def wide(m, n=1):
    for _ in range(n): m = m | rolled(m, 1, 0) | rolled(m, -1, 0) | rolled(m, 0, 1) | rolled(m, 0, -1)
    return m
def lay(a, c, m, tone): a[m] = NUM[tone]; c.lit |= m
def table(**k): t = np.arange(len(LET)); [t.__setitem__(NUM[p], NUM[q]) for p, q in k.items()]; return t
WINTER, ASH = table(l='W', g='y', n='b', w='b', k='n'), table(l='w', g='k', n='k')
def licks(T, t, k=1.0, shift=0.0):                   # tongues (x, y foot, height, half width, lean, phase) as one mask, k how far in
    m = np.zeros((H, W), bool)
    for x, y, h, w, lean, ph in T:
        q = (y - YY) / (h * k); z = np.clip(q, 0, 1); hw = w * k ** .8 * (1 - z) ** .7 * (1 + .3 * np.sin(z * 7 + ph - t * .3)); xc = x + shift * w * (1 - k) + lean * z ** 1.6 * k + w * .5 * np.sin(z * 4.4 + ph * 1.7 - t * .25) * z
        tip = (np.abs(q - .74 - .02 * (XX - xc)) < 1.1 / (h * k)) & (h > 16) & (k > .9)      # a tall one lets its tip go
        m |= (np.abs(XX - xc) < hw) & (q < 1) & (q * h * k > -1.5 + 2.4 * np.abs(XX - x) / w + 1.2 * np.sin(XX * 1.3 + ph)) & ~tip
    return m
def flames(a, c, T, t, side=.3, tones='wrosW', cuts=(1, .84, .58, .28), core=1):      # drawn fire: an outline, red outside, white at its foot; side: where its hot side is
    m = licks(T, t, 1, side); lay(a, c, wide(m), tones[0])
    for tone, k in zip(tones[1:4 + core], cuts): lay(a, c, licks(T, t, k, side) & m, tone)
def fire(x, y, h, n=4, lean=0, seed=1):              # one fire of a few tongues that share a foot, the tallest off its middle
    r = random.Random(seed); m = r.uniform(.3, .7); return [(x + (z - m) * h * .8, y + r.uniform(-1, 1), h * (1 - 1.1 * abs(z - m)) * r.uniform(.8, 1.1), max(2.2, h * .17 * r.uniform(.8, 1.2)), lean + (z - m) * h * .25, r.uniform(0, 6)) for z in (i / max(1, n - 1) for i in range(n))]
def fire_row(x0, x1, y, h, n, w, seed=1, lean=0, slope=0):     # a stand of tongues, no two alike
    r = random.Random(seed); return [(x0 + (x1 - x0) * (i + r.uniform(.2, .8)) / n, y + slope * i / n + r.uniform(-2, 2), h((i + .5) / n) * r.uniform(.72, 1.15), w * r.uniform(.7, 1.3), lean * r.uniform(.6, 1.3), r.uniform(0, 6)) for i in range(n)]
def needle(a, c, x, y, l, deg, w=2.0, barbs=0, tones='Wybn'):       # one needle of rime: white side, blue side, dark line round it; barbs: small ones off its sides
    g = math.radians(deg); u, v = math.cos(g), -math.sin(g); s = (XX - x) * u + (YY - y) * v; o = -(XX - x) * v + (YY - y) * u; h = w * (1 - np.clip(s / l, 0, 1)) ** .75; m = (s > -1) & (s < l) & (np.abs(o) < np.maximum(h, .55))
    lay(a, c, wide(m), tones[3] if w > 2.5 else tones[2]); lit = -o if u >= 0 else o
    lay(a, c, m, tones[0]); lay(a, c, m & (lit < h * (.3 if w > 2.5 else -.1)), tones[1]); lay(a, c, m & (lit < -h * .4) & (h > 1.4), tones[2])
    for i in range(barbs):
        p = .3 + .55 * i / max(1, barbs); X, Y = x + u * l * p, y + v * l * p; L = min(6, l * .3) * (1.15 - p)
        for e in (-1, 1): G = g + e * 1.0; trace(a, [(X, Y), (X + math.cos(G) * L, Y - math.sin(G) * L)], tones[0] if e > 0 else tones[1], 1, c.lit)
def needles(a, c, N):
    for q in sorted(N, key=lambda q: (round(q[1] / 3), -q[2])): needle(a, c, *q)
def clump(x, y, l, n=6, w=2.0, seed=1, spread=60, lean=90, foot=8):       # needles out of one place, the longest near its middle
    r = random.Random(seed); return [(x + (i / max(1, n - 1) - .5) * -foot * 2 + r.uniform(-1, 1), y + r.uniform(-1, 2), l * r.uniform(.5, 1.1) * (1 - 1.0 * abs(i / max(1, n - 1) - .5)), lean + (i / max(1, n - 1) - .5) * spread + r.uniform(-9, 9), w * r.uniform(.7, 1.15), 2 if l > 18 and i % 2 else 0) for i in range(n)]
def fern(a, c, x, y, l, deg, squash_=.5, seed=1, dark='b'):       # rime that runs over the ground: a bent spine, barbs that shorten to its end
    r = random.Random(seed); g = math.radians(deg); q = [(x, y)]
    for i in range(max(2, round(l / 3))): g += r.uniform(-.16, .16); q.append((q[-1][0] + math.cos(g) * 3, q[-1][1] - math.sin(g) * 3 * squash_))
    L = [q]
    for i in range(1, len(q) - 1):
        b = l * .36 * (1 - i / len(q)) * r.uniform(.6, 1.1)
        for e in (-1, 1): L.append([q[i], (q[i][0] + math.cos(g + e) * b, q[i][1] - math.sin(g + e) * b * squash_)])
    [trace(a, [(p, v + 1) for p, v in z], dark, 1, c.lit) for z in L]; [trace(a, z, 'W', 1, c.lit) for z in L]
def breath(a, c, B, t, tones='by', seed=5, flat=.42, cut=.5):       # white breath that lies: balls (x, y, r) pulled out to long torn wisps, the grass seen between them
    F = np.zeros((H, W))
    for x, y, r in B: F += np.clip(1 - ((XX - x) ** 2 + ((YY - y) / flat) ** 2) / (r * r), 0, 1)
    n = noise(XX / 9 - t * .06, YY / 1.3, seed); m = (F > 0) & (np.minimum(F, 1) * .75 + n * .75 > .5 + cut); lay(a, c, rolled(m, 1, 1) & ~m & (F > 0) & (a != NUM['n']), tones[0]); lay(a, c, m, 'W'); lay(a, c, m & (n < .62), tones[1]); return m
def area(x, y, rx, ry, seed=1, teeth=22, deep=.35, rough=.25):      # a place on the ground with a feathered rim, 1 at its middle, 0 at its rim
    dx, dy = (XX - x) / rx, (YY - y) / ry; th = (np.arctan2(dy, dx) / TAU % 1) * teeth; i = np.floor(th).astype(int); f = th - i; R = 1 - deep * (.35 + .65 * hash_(i, i * 0, seed)) * np.abs(f * 2 - 1) + rough * (noise(XX / 9, YY / 6, seed) - .5); return R - np.hypot(dx, dy)
_i, _j = np.meshgrid(np.arange(0, W // 9 + 2), np.arange(0, H // 6 + 2)); _h = lambda s: hash_(_i, _j, s); _t = lambda v: np.repeat(v, 5, 1); _e = np.tile(np.arange(5) - 2, (_j.shape[0], _j.shape[1] // 1 and _i.shape[1]))      # tufts of five blades out of one foot, the middle ones taller
BLADE = dict(x=np.clip(_t(_i * 9 + (_j % 2) * 4 + np.round(_h(1) * 4 - 2).astype(int)) + _e, 0, W - 1), y=np.clip(_t(_j * 6 + np.round(_h(2) * 2 - 1).astype(int)) + (abs(_e) < 2), 0, H - 1), keep=_t(_h(3)), tall=(.55 + .45 * _t(_h(4))) * (1 - .22 * abs(_e)) * (.7 + .3 * hash_(_t(_i) * 5 + _e, _t(_j), 7)), lean=_e * 1.7 + _t(_h(5) * 1.6 - .8), hue=hash_(_t(_i) * 5 + _e, _t(_j), 6))
def blades(a, c, F, tone, h=(2, 7), thick=1.0, bend=0):      # the grass itself, blade by blade, each as high as F at its foot says; tone(hue, 0 to 1 up the blade, F) -> letters' numbers
    B = BLADE; f = F[B['y'], B['x']]; on = (f > 0) & (B['keep'] < (.3 + 1.5 * f) * thick); L = np.where(on, np.round(h[0] + (h[1] - h[0]) * np.clip(f * 1.4, 0, 1) * B['tall']), 0).astype(int)
    for j in range(len(L)):
        n = L[j].max()
        for k in range(n):
            q = L[j] > k; u = k / np.maximum(1, L[j][q] - 1); X = np.clip(B['x'][j][q] + np.round((B['lean'][j][q] + bend) * u * L[j][q] / 5).astype(int), 0, W - 1); Y = np.clip(B['y'][j][q] - k, 0, H - 1); a[Y, X] = tone(B['hue'][j][q], u, f[j][q]); c.lit[Y, X] = True
            if k == 0: Y = np.clip(Y + 1, 0, H - 1); a[Y, X] = np.where(a[Y, X] == NUM['l'], NUM['g'], a[Y, X])
    return F > 0
def cold_blade(hue, u, f): return np.where(u > .3, np.where(hue > .7, NUM['y'], NUM['W']), np.where(hue > .4, NUM['b'], NUM['y']))
def burnt_blade(hue, u, f): return np.where((u > .8) & (hue > .72), NUM['o'], np.where((u > .5) & (hue > .6), NUM['r'], np.where(hue > .35, NUM['w'], NUM['k'])))
def rime(a, c, F, h=(3, 10), thick=1.0, bend=0, body=0):      # the field goes to winter blade by blade: green between them, blue at their feet, thick and pale only where it was made
    if body:                                         # a small place: one sheet of ice with a blue edge, the blades stand white out of it
        m = F + .5 * (noise(XX / 5, YY / 2.2, 33) - .5) > body; lay(a, c, m, 'y'); lay(a, c, m & ~(rolled(m, 0, 1) & rolled(m, 1, 0)), 'W'); lay(a, c, rolled(m, 0, 1) & ~m, 'b')
    g = a == NUM['l']; n = noise(XX / 8, YY / 2.6, 31); a[g & (F > .1) & (n > .8 - .3 * F)] = NUM['g']; a[g & (F > .5) & (n > 1.08 - .75 * F)] = NUM['y']; return blades(a, c, F, cold_blade, h, thick, bend)
def clear(F, x, y, rx=19, ry=8, seed=2): return np.where(np.hypot((XX - x) / rx, (YY - y) / ry) < 1 + .5 * (noise(XX / 5, YY / 3, seed) - .5), -1, F)      # plain grass round him who stands in it
def singe(a, c, F, h=(2, 6), thick=.9):              # singed: single black blades, some still glow at the tip, ash between them only in torn patches
    n = noise(XX / 7, YY / 2.4, 17); m = (F > .12) & (n > .78 - .5 * F); a[m] = NUM['w']; a[m & (n > 1.02 - .5 * F)] = NUM['k']; c.lit |= m; return blades(a, c, F, burnt_blade, h, thick)
def fall(a, c, x, y, gy, t, f=1, n=9, far=13, seed=1):       # cold off an open palm: short icicles under it, splinters that drift ahead as they sink, unequal and apart; it lies down a step away
    needles(a, c, [(x + (i - 1) * 2, y + 1, l, -90 + (i - 1) * 9, 1.1) for i, l in enumerate((4, 7, 3))])
    for i in range(n):
        k = (t * (.018 + .008 * hash_(i, 2, seed)) + i * .618) % 1; X = x + f * far * k ** 1.3 + (hash_(i, 5, seed) - .5) * 14 * (.3 + k); Y = y + 5 + (gy - y - 6) * k ** 1.5
        flakes(a, c, [(X, Y, 1 if i % 3 == 0 else 0)])
def scorch(a, c, F, t=0, glow=.5, seed=3):           # and to ash: black grass, a rim that still burns, veins of ember
    m = F > 0; a[m] = ASH[a[m]]; v = np.abs(noise(XX / 7, YY / 4, seed) - .5); q = m & (v < .03 * glow) & (F > .08); a[q] = NUM['r']; a[q & (noise(XX / 5, YY / 5, seed + 2) > .55)] = NUM['o']; e = m & (F < .07) & (hash_(XX.astype(int) // 2, YY.astype(int), 4) > .45); a[e] = NUM['o']; c.lit |= m; return m
def smooth(pts, step=.8):
    P_ = [pts[0]] + list(pts) + [pts[-1]]; out = []
    for p0, p1, p2, p3 in zip(P_, P_[1:], P_[2:], P_[3:]):
        n = max(2, int(math.dist(p1[:2], p2[:2]) / step)); out += [[.5 * (2 * p1[z] + (p2[z] - p0[z]) * q + (2 * p0[z] - 5 * p1[z] + 4 * p2[z] - p3[z]) * q * q + (3 * p1[z] - p0[z] - 3 * p2[z] + p3[z]) * q ** 3) for z in range(len(p1))] for q in (i / n for i in range(n))]
    return np.array(out + [list(pts[-1])], float)
def road(pts):                                       # for each px: how far along a way (x, y, width), how far off it to the left, the width there, 0 to 1 along
    q = smooth(pts); x, y = q[:, 0], q[:, 1]; S = np.concatenate([[0], np.cumsum(np.hypot(np.diff(x), np.diff(y)))]); I = np.zeros((H, W), int); best = np.full((H, W), 1e9)
    for i in range(0, len(q)): d = (XX - x[i]) ** 2 + (YY - y[i]) ** 2; m = d < best; best[m] = d[m]; I[m] = i
    tx, ty = np.gradient(x), np.gradient(y); L = np.hypot(tx, ty) + 1e-6; tx, ty = tx / L, ty / L; dx, dy = XX - x[I], YY - y[I]; V = dx * ty[I] - dy * tx[I]; end = np.abs(dx * tx[I] + dy * ty[I]) > 2.0
    return S[I], np.where(end, 99, V), q[:, 2][I], S[I] / S[-1], (np.where(end, 99, np.sqrt(best)))
def teeth(U, p, seed):                               # a row of uneven strokes that lag behind their way: 0 to 1
    q = U / p + .6 * noise(U / 23, U * 0, seed); i = np.floor(q).astype(int); return (.35 + .65 * hash_(i, i * 0 + 3, seed)) * (1 - (q - i)) ** 1.15, i, q - i
def fire_side(a, c, U, D, B, t, seed=1, sharp=1.0, floor=0.0):      # fire on one side of a line, D px off it, B wide: tongues lie back along the way
    m0 = None
    for tone, k, lag in (('w', 1.0, 0), ('r', 1.0, 0), ('o', .8, 1), ('s', .5, 2), ('W', .2, 3)):
        h, _, _ = teeth(U + D * 1.5 - t * 3 + lag, 15 * sharp, seed); E = B * k * (.42 + .95 * h); m = (D >= floor) & (D < E) & (B > .6)
        if tone == 'w': m0 = m; lay(a, c, wide(m) & (D >= floor) & (D < 90), 'w')
        else: lay(a, c, m & m0, tone)
    return m0
def frost_side(a, c, U, D, B, t, seed=2, floor=0.0):     # frost on the other: needles close together, white at the seam, blue at their ends
    h, i, f = teeth(U + D * .9 - t * 3, 6.5, seed); h2, i2, f2 = teeth(U + D * .5 - t * 3 + 3, 9, seed + 5); E = B * (.4 + .95 * h); m = (D >= floor) & (D < E) & (B > .6); lay(a, c, wide(m) & (D >= floor) & (D < 90), 'n'); lay(a, c, m, 'b')
    lay(a, c, m & (D < E * .82), 'y'); lay(a, c, m & (D < B * (.2 + .55 * h2)), 'W'); lay(a, c, m & (f2 > .82) & (D > B * .22), 'b'); lay(a, c, m & (f < .16) & (D > B * .3), 'W'); return m
def seam(a, c, D, B, on=True): m = (np.abs(D) < 1.0) & (B > 1.2) & on; e = rolled(m, 0, 1) & ~m & (np.abs(D) < 3); lay(a, c, e, 'n'); lay(a, c, m, 'W')
def band(a, c, pts, t, fh=16, ih=12, seed=1, front='frost', gap=6.5, rough=False, run=0.0, k0=0.0, k1=1.0, only=None):      # both on one road: fire to the left of its way, frost to the right, a white torn seam between; the part k0 to k1 of it is there, narrow at
    U, V, B, K, _ = road(pts); q = smooth(pts); S = np.concatenate([[0], np.cumsum(np.hypot(np.diff(q[:, 0]), np.diff(q[:, 1])))]); L_ = S[-1]; ends = lambda s: min(1, max(0, (s - k0 * L_) / 16 if k0 > 0 else 9), max(0, (k1 * L_ - s) / 16 if k1 < 1 else 9)) ** .6      # both tips; all that stands on it travels: run px so far
    if k0 > 0 or k1 < 1: B = B * np.clip(np.minimum((U - k0 * L_) / 16 if k0 > 0 else 9, (k1 * L_ - U) / 16 if k1 < 1 else 9), 0, 1) ** .6
    R = U - run; z = 2.4 * (teeth(R, 9, seed + 9)[0] - .45); D = np.where(V == 99, 99, V - z); T, N = [], []
    for n in range(math.floor((k0 * L_ - run) / gap) - 1, math.ceil((k1 * L_ - run) / gap) + 1):
        r = random.Random(n * 31 + seed); s = (n + r.uniform(0, .45)) * gap + run
        if not max(gap * .6, k0 * L_) < s < min(L_ - 3, k1 * L_): continue
        i = int(np.searchsorted(S, s)); j = min(len(q) - 1, i + 2); dx, dy = q[j, 0] - q[j - 2, 0], q[j, 1] - q[j - 2, 1]; L = math.hypot(dx, dy) or 1; dx, dy = dx / L, dy / L; w = q[i, 2] * ends(s); k = min(1, w / 9); g_ = max(0, math.sin((s - run) / 13.0 + seed)) if rough else 1
        T.append((q[i, 0] + dy * w * .7, q[i, 1] - dx * w * (.6 if dx > 0 else .85) + 2, fh * k * r.uniform(.45, 1.3) * (.25 + 1.5 * g_ if rough else 1), (2.2 + fh * .07) * k * r.uniform(.8, 1.3), (-dx * .42 + dy * .3) * fh, r.uniform(0, 6)))
        if not rough or g_ < .55: N += [(q[i, 0] - dy * w * .55 + e * 3, q[i, 1] + dx * w * .55 + 1, ih * k * z_ * r.uniform(.6, 1.35), 90 + dx * 30 + e * 17, 2.3 * z_) for e, z_ in ((-1, .6), (0, 1.25), (1, .75))] if rough else [(q[i, 0] - dy * w * .55 + r.uniform(-2, 2), q[i, 1] + dx * w * .55 + 1, ih * k * r.uniform(.4, 1.4), 90 + dx * 30 + dy * 22 + r.uniform(-18, 18), 1.9 * r.uniform(.8, 1.2))]
    N = [n for n in N if n[2] > 2]; T = [n for n in T if n[2] > 2]
    def hot():
        E = B * (.75 + .4 * noise(R / 7, V * 0, seed)); m = (D >= 0) & (D < E) & (B > 1); lay(a, c, wide(m) & (D >= 0) & (D < 90), 'w'); lay(a, c, m, 'r'); lay(a, c, m & (D < E * .8), 'o'); lay(a, c, m & (D < E * (.2 + .4 * teeth(R, 11, seed)[0])), 's'); flames(a, c, T, t, 0, cuts=(1, .8, .5, .2))
    def cold():                                      # torn ice: long uneven teeth off the seam, blue between them, white only in broken strokes
        h, _, f = teeth(R, 10, seed + 2); E = B * (.45 + .75 * h * noise(R / 4, V * 0, seed + 4) ** .5); m = (D < 0) & (-D < E) & (B > 1); lay(a, c, wide(m) & (D < 0) & (D > -90), 'n'); lay(a, c, m, 'b'); lay(a, c, m & (-D < E * .8), 'y'); lay(a, c, m & (-D < E * (.1 + .75 * h)) & (f > .18), 'W'); needles(a, c, N)
    [g() for g in ((hot, cold) if front == 'frost' else (cold, hot))]; m = (np.abs(D) < 1.0) & (B > 1.2); e = rolled(m, 0, 1) & ~m & (np.abs(D) < 3); lay(a, c, e, 'n'); lay(a, c, m & (teeth(R, 7, seed + 6)[2] > .25), 'W')
    if rough: flames(a, c, [(x, y + 4, h * 1.25, w * 1.25, l, p) for x, y, h, w, l, p in T if h > fh * .95], t, .2)
def low(a, c, pts, t, h=(5, 30), seed=1, gap=13, lean=30, upto=1.0, frm=0.0):       # frost alone runs over the ground: the blades whiten along its way, needles break out of it in a few clumps, each higher than the last, bent the way it runs
    U, V, B, K, _ = road(pts); F = np.where((V == 99) | (K > upto) | (K < frm), -1, (1.15 - np.abs(V) / np.maximum(B * (.7 + .9 * noise(U / 5, V * 0 + 2 * (V > 0), seed)), .5)) * .8); q = smooth(pts); S = np.concatenate([[0], np.cumsum(np.hypot(np.diff(q[:, 0]), np.diff(q[:, 1])))]); r = random.Random(seed); s = gap * .8; f0 = 1 if q[-1, 0] >= q[0, 0] else -1
    rime(a, c, F, (2, 6), 1, f0 * 1.5)
    while s < S[-1] * upto:
        i = int(np.searchsorted(S, s)); k = s / S[-1]; f = 1 if q[min(len(q) - 1, i + 2), 0] >= q[max(0, i - 2), 0] else -1; l = (h[0] + (h[1] - h[0]) * k ** 1.5) * r.uniform(.8, 1.15); z = clump(q[i, 0], q[i, 1] + r.uniform(-1, 2), l, 3 + round(l / 11), 1.7 + l * .06, r.randrange(99), 74, 90 - f * lean * .8, 4 + l * .2); needles(a, c, z) if k >= frm else None; s += gap * r.uniform(.8, 1.2) * (.8 + .6 * k)
def steam(a, c, B, warm=None, seed=3, hole=None, t=0):       # B (x, y, r) far to near: one white body; each billow in it is seen by the shade under its own round; warm: where fire lights it from under
    S = np.zeros((H, W)); T_ = np.full((H, W), -9.0); N_ = [np.hypot(XX - x, (YY - y) * 1.1) / r + .4 * (noise(XX / 6 + n * 9, YY / 6, seed) - .5) for n, (x, y, r) in enumerate(B)]      # hole (x, y, rx, ry): it opens round him, light at its rim
    for n, ((x, y, r), d) in enumerate(zip(B, N_)): l = ((XX - x) * .35 + (YY - y)) / r + .55 * (noise((XX - x) / 5, (YY - y) / 4 + n * 5 + t * .05, seed + 1) - .5); S = np.where(d < 1, l, S); T_ = np.maximum(T_, 1 - d)
    way = np.sign(XX - (hole[0] if hole else W / 2)); drag = noise((XX - way * YY * .9) / 19 - way * t * .05, (YY + np.abs(XX - 104) * .1) / 2.9, seed + 6); near = 9.0
    if hole: v_ = np.clip((YY - hole[1]) / hole[3], -1.2, 1.2); near = np.hypot((XX - hole[0] - 4 * np.sin(v_ * 4)) / (hole[2] * (.95 + .5 * v_)), v_ * 1.0) - 1 + 1.1 * (noise(XX / 7, YY / 5 + t * .06, seed + 7) - .5) + .35 * (noise(XX / 3, YY / 2.2, seed + 9) - .5); T_ = np.minimum(T_, near * 1.4)
    far_ = rolled(T_, 0, -4) + .32 - .85 * noise((XX - way * YY * .6) / 23 - way * t * .03, YY / 2.4, seed + 8) > 0; far_ &= near > 0; lay(a, c, far_, 'b'); lay(a, c, far_ & (drag > .62), 'y'); M = T_ - .5 * drag > -.12      # its edge is torn and drawn out sideways: a blue veil behind, the white body before it
    lay(a, c, wide(M) & ~M & ~far_, 'b'); lay(a, c, M, 'W'); S = S + .5 * np.clip((YY - 50) / 40, -.4, 1); S = np.where(near < .4, np.minimum(S, .3), S); w = warm if warm is not None else M & False
    for k, cold, hot in ((.42, 'y', 's'), (.7, 'b', 'o'), (1.02, 'n', 'r')): lay(a, c, M & (S > k) & ~w, cold); lay(a, c, M & (S > k) & w, hot)
def comet(a, c, x, y, ang, w, L, t, seed=1):         # a thrown tongue: its head is an open jaw of fire with nothing in it, three torn tails of unequal length behind
    g = math.radians(ang); u = -((XX - x) * math.cos(g) + (YY - y) * math.sin(g)); v = -(XX - x) * math.sin(g) + (YY - y) * math.cos(g); F = np.zeros((H, W))
    for e, (l, o, h) in enumerate(((1, -.72, .5), (.62, .1, .4), (.8, .75, .46))): q = np.clip(u / (L * l), 0, 1); yc = w * (o * (1 - .35 * q) + .4 * np.sin(u / (w * 1.1) - t * .7 + e * 2.1) * q); hw = w * h * (1 - q) ** 1.1 * (.55 + .9 * noise(u / 5 - t * 1.4, u * 0 + e * 4, seed)); F = np.maximum(F, np.where((u > -1) & (u < L * l), 1.1 - np.abs(v - yc) / np.maximum(hw, .3) - .5 * q, 0))
    d = np.hypot(u * .85, v) / w; th = np.arctan2(v, -u); jaw = np.clip((np.abs(th - .12) - .25) / 1.9, 0, 1); r_ = .78 + .1 * np.sin(th * 5 + t * .6) + .12 * (1 - jaw); F = np.maximum(F, np.where(jaw > 0, 1.3 * jaw ** .45 - np.abs(d - r_) / (.1 + .34 * jaw) * (.8 + .5 * noise(th * 3.5 + 9, d * 2 - t * .5, seed + 1)), 0)); F = np.where((d < .46) & (u < w * .35), 0, F); m = F > .12; lay(a, c, wide(m) & ~m, 'w')
    for k, tone in ((.12, 'r'), (.42, 'o'), (.72, 's'), (1.12, 'W')): lay(a, c, m & (F > k), tone)
def tongue(a, c, x, y, f, w, L, t, seed=1):          # a thrown flame, x, y its head, f its way: one leaning tongue, broad and torn at the head, thin behind and drawn up, three loose licks after it
    u = (x - XX) * f; q = np.clip(u / L, 0, 1); yc = y - w * .8 * q ** 1.6 + w * .35 * np.sin(u / (w * 1.1) - t * .8) * q; v = YY - yc; hw = w * np.interp(q, [0, .1, .28, .6, 1], [.62, .95, 1, .5, 0]) * (.72 + .55 * noise(u / 5 + t, np.sign(v) * 3, seed))
    F = np.where((u > -w * (1.25 * teeth(v + 40 + t, w * .55, seed)[0] - .35) * (1 - np.clip(np.abs(v) / w, 0, 1) * .5)) & (u < L), 1.1 - np.abs(v) / np.maximum(hw, .4), 0); m = F > .1
    for i, (p, o, l) in enumerate(((1.05, -.9, 6), (1.3, -.2, 5), (1.55, -1.1, 3.5))): X, Y = x - f * L * p, y + w * o + math.sin(t * .9 + i * 2) * 1.5; z = ((XX - X) * f + l) / (2 * l); b = (z > 0) & (z < 1); z = np.clip(z, 0, 1); e = np.abs(YY - Y + l * .5 * (1 - z) ** 1.5) / (l * .42 * z ** .8 * (1 - z ** 6) + .01); m |= b & (e < 1); F = np.where(b & (e < 1), np.maximum(F, 1.05 - e), F)
    lay(a, c, wide(m), 'w'); lay(a, c, m, 'r')
    for k, tone, z in ((.3, 'o', 1.0), (.55, 's', .8), (.82, 'W', .5)): lay(a, c, (F > k) & ((q < z) | (u > L * .98)), tone)
def hedge(a, c, pts, t, h=(8, 26), seed=1, gap=7, upto=1.0):       # fire laid down on the ground that stays: groups of unequal tongues on a singed line, bare embers between them
    U, V, B, K, _ = road(pts); singe(a, c, np.where((V == 99) | (K > upto), -1, 1.1 - np.abs(V) / np.maximum(B * (.6 + .8 * noise(U / 6, V * 0, seed)), .5)), (2, 5), 1); q = smooth(pts); n = len(q); r = random.Random(seed); T = []; s = .01
    while s < upto:
        i = min(n - 1, int(s * n)); j, l = min(n - 1, i + 2), max(0, i - 2); dx, dy = q[j, 0] - q[l, 0], q[j, 1] - q[l, 1]; z = math.hypot(dx, dy) or 1; big_ = max(0, math.sin(s * 21 + seed)) ** .7; k = min(1, q[i, 2] / 6); hh = (h[0] + (h[1] - h[0]) * big_) * r.uniform(.6, 1.2) * k
        if big_ > .12 and hh > 4: T.append((q[i, 0], q[i, 1] + r.uniform(-1, 2), hh, max(1.8, hh * .17) * r.uniform(.8, 1.2), -dx / z * hh * .4, r.uniform(0, 6)))
        s += gap * r.uniform(.6, 1.3) / (n * .8)
    flames(a, c, sorted(T, key=lambda q: q[1]), t, .2)
def trail(a, c, pts, t, h=(4, 19), n=7, seed=1):       # the way of a thing that burns: tongues left standing in the air one behind the other, blown back, small, red and far apart where it was, white hot close at it; soot under them
    q = smooth(pts); r = random.Random(seed); m = len(q)
    for i in range(n):
        k = ((i + .3) / n) ** .75; j = min(m - 3, int(k * m)); x, y = q[j, 0], q[j, 1]; H_ = h[0] + (h[1] - h[0]) * k ** 1.4; f = 1 if q[-1, 0] > q[0, 0] else -1
        [put(a, c, x + e, y + 2 + r.uniform(0, 3), 'k' if e % 3 else 'w') for e in range(-round(2 + 3 * k), round(2 + 3 * k)) if r.random() < .8]
        T = [(x, y + 2, H_, H_ * .23, -f * H_ * .75, r.uniform(0, 6))] + ([(x - f * H_ * .3, y + 2, H_ * .55, H_ * .16, -f * H_ * .5, r.uniform(0, 6)), (x + f * H_ * .22, y + 3, H_ * .5, H_ * .15, -f * H_ * .3, 1)] if k > .35 else []); flames(a, c, T, t, 0, cuts=(1, .84, .58, .28 if k > .5 else 0.01))
def wedge(a, c, x, y, h, w, lean=0, seed=2):          # where hot meets cold inside a thing it is driven apart: white, narrow at its foot, torn open at the top
    q = (y - YY) / h; r_ = 2.4 * (teeth(YY, 5, seed)[0] - .5); xc = x + lean * q + r_; top = 1 - .34 * teeth(XX + 90, 4.5, seed + 1)[0]; m = (q > 0) & (q < top) & (np.abs(XX - xc) < .8 + w * q); lay(a, c, wide(m), 'n'); lay(a, c, m, 'W'); lay(a, c, m & (XX - xc > w * q * .55) & (q > .25), 'y'); lay(a, c, m & (XX - xc < -w * q * .55) & (q > .25), 's')
def touch(a, c, x, y0, y1, seed=4):                  # where the two walls meet over him: a white torn edge that widens to the sky, fire bites in from the left, needles from the right
    q = np.clip((y1 - YY) / (y1 - y0), 0, 1); l = 5 * q + 7 * (teeth(YY, 8, seed)[0] - .5) * (q > .05); r_ = 4 * q + 6 * (teeth(-YY, 6, seed + 1)[0] - .5) * (q > .05); m = (YY < y1) & (XX > x - l * .8 - 1 + 2 * q) & (XX < x + r_ + 1 + 2 * q); lay(a, c, wide(m), 'n'); lay(a, c, m, 'W')
def ribbon(a, c, pts, t, kind='fire', side=1, seed=1):       # one of them alone: one clean edge, one torn
    U, V, B, K, _ = road(pts); D = np.where(V == 99, 99, V * side + B * .4); fire_side(a, c, U, np.where(D < 0, 99, D), B * 1.4, t, seed) if kind == 'fire' else frost_side(a, c, U, np.where(D < 0, 99, D), B * 1.4, t, seed)
    m = (D >= -1.2) & (D < 0); lay(a, c, m & (B > 1), 'w' if kind == 'fire' else 'n')
def embers(a, c, L):                                 # (x, y, size): torn bits of it that fly
    for x, y, s in L:
        for i, j, k in (((0, 0, 's'), (1, 0, 'o'), (0, -1, 'o')), ((0, 0, 'W'), (1, 0, 's'), (0, -1, 's'), (1, -1, 'o'), (1, -2, 'o'), (0, 1, 'o')), ((0, 0, 'W'), (0, 1, 's'), (1, 0, 's'), (-1, 0, 's'), (0, -1, 's'), (1, -1, 'o'), (0, -2, 'o'), (1, -3, 'r'), (-1, 1, 'o'), (1, 1, 'r')))[s]: put(a, c, x + i, y + j, k)
def flakes(a, c, L):                                 # (x, y, size): bits of rime, a splinter, never a dot
    for x, y, s in L:
        for i, j, k in (((0, 0, 'W'), (1, -1, 'W'), (0, 1, 'b')), ((0, 0, 'W'), (1, -1, 'W'), (-1, 1, 'y'), (0, 1, 'b'), (2, -2, 'y')), ((0, 0, 'W'), (1, 0, 'W'), (-1, 0, 'W'), (0, -1, 'W'), (0, 1, 'y'), (2, -1, 'y'), (-2, 1, 'y'), (0, -2, 'y'), (0, 2, 'b'), (1, 1, 'b')))[s]: put(a, c, x + i, y + j, k)
def put(a, c, x, y, k):
    x, y = round(x), round(y)
    if 0 <= x < W and 0 <= y < H: a[y, x] = NUM[k]; c.lit[y, x] = True
COLD = dict(k='n', w='b', r='b', u='y', o='y', s='W', e='W', i='b', n='b', b='y', y='W', W='W', g='b', l='y', p='b'); HOT = dict(k='k', w='k', r='w', u='w', o='w', s='r', e='o', i='w', n='k', b='k', y='r', W='o', g='k', l='w', p='k')
class Two(Foe):
    """a foe that has had one or both: was = 'cold', 'hot', 'both' (black on his side, white on the other, gap px apart) or None. cold: blue line, blue shade, rime
    only on top; hot: black, cracks and claws still red. both stand on a dark gap of their own; more: 0 to 1 how far it has gone over, from its foot up"""
    more = 1.0; half = False; dust = 0; hs = None; palm = 0                             # dust 0 to 1: it falls to ash and to snow from its top down
    def __init__(s, c, x, y, big=False, was=None, way='left', gap=0): super().__init__(c, x, y, big, dir=way); s.was, s.gap = was, gap; s.stunned = 99 if was else 0
    def struck(s, hot, way): s.hs = way * s.f * (-1 if hot else 1)      # the blow went way (1 to the right): the side it met is that one, on the body, also when it turns
    @property
    def side(s): return (s.hs if s.hs is not None else -1 * s.f) * s.f      # where its hot half is on the screen
    def cell(s):
        if not s.was: return Cell(super().cell().px, False)
        if s.half and s.was != 'both': return Cell(halved(super().cell().px, s.was, s.big, s.side, s.f, s.more), True)
        keep = s.stunned, s.way, s.c.t; s.stunned, s.way, s.c.t = 0, None, 0; px = super().cell().px; s.stunned, s.way, s.c.t = keep      # it stands as it stood
        G_ = -s.side; top = {}; out = {}; mid = 0; ink_ = {(x, y) for x, y in px if any((x + i, y + j) not in px for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))}; hi = max(1, -min(y for _, y in px)); side_ = max(abs(x) for x, _ in px)
        for x, y in px: top[x] = min(top.get(x, 99), y)
        for (x, y), v in px.items():
            if s.dust and .55 * (1 + y / hi) + .45 * noise2(x, y, 9) < s.dust: continue
            z = mid + ((0, 2, 1, 3, 1, -1, 0, -2)[y % 8]); cold = s.was == 'cold' or (s.was == 'both' and (x - z) * G_ > 0); d = round(s.gap * (.35 + .65 * min(1, -y / 20)) * (1 if x > z else -1)) if s.was == 'both' else 0
            if -y / hi > s.more * 1.2 - .2 * noise2(x // 2, 3, 5): out[x, y] = v; continue
            k = COLD.get(v, v) if cold else HOT.get(v, v)
            if (x, y) in ink_: k = 'n' if cold else 'k'
            elif cold and not s.big and v in 'rosu' and -y < hi * .42: k = 'u' if v in 'ru' else 'o'      # under the rime it is still the crab it was
            elif cold and y - top[x] < 2 + (x % 3) and v != 'k': k = 'W'
            elif s.was == 'cold': k = v
            elif cold and s.big: k = {'b': 'y', 'y': 'W'}.get(k, k) if x < 3 else k
            elif s.was == 'hot' and v in 'rosu' and noise(x / 2.6, y / 2.6, 6) > .36: k = 'o' if v == 's' or noise2(x, y, 3) > .8 else 'r'      # burnt it is still a crab: shell and claws in ember under the black
            elif cold and v in 'rosu' and noise2(x // 2, y, 4) > .55: k = 'b'
            elif not cold and (v in 'rosu' and abs(x) > side_ * .62 or abs(noise(x / 3.1, y / 3.1, 6) - .5) < (.03 if s.was == 'both' else .035)): k = 'o' if noise2(x, y, 3) > .7 else 'r'
            if s.was == 'both' and (x - z) * G_ in (0, 1): k = 'W' if cold else 'r' if y % 3 else 'o'
            out[x + d, y] = k
        if s.lift < 1 and s.was != 'hot':            # what it stands on: a plate of ice, its legs seen dark on it
            X = [x for x, y in out if y > -4] or [0]; m, r = (min(X) + max(X)) / 2, (max(X) - min(X)) / 2 + 3.5
            for x in range(round(m - r), round(m + r) + 1):
                for y in (-1, 0, 1, 2, 3):
                    e = ((x - m) / r) ** 2 + ((y - .5) / 2.6) ** 2
                    if e < 1 and (s.was == 'cold' or (x - mid) * G_ > 0): out.setdefault((x, y), 'b' if e > .6 or y > 1 else 'y')
        if s.was == 'cold' and s.more >= 1 and not s.dust: out = iced(out, s.big, hi, s.f)
        if s.palm and s.was == 'cold':                # his hand stays printed in the ice, on the side it came from
            X0, Y0 = (3 if s.f < 0 else 0) * s.big + s.palm * 3 - 3, -19 if s.big else -13
            for j, r in enumerate(('n.n.n..', 'n.n.n..', 'nnnnn.n', 'nnnnnnn', '.nnnnn.', '..nnn..')): out.update({(X0 + i, Y0 + j): 'n' for i, k in enumerate(r) if k == 'n'})
        return Cell(out, True)
def halved(px, was, big, hot_side=-1, f=-1, more=1.0):      # who has had one: that side of it only, a clean seam down its middle; the other half is as it was and walks on
    out = {}; ink_ = {(x, y) for x, y in px if any((x + i, y + j) not in px for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))}; m = (3 if f < 0 else 0) if big else 0; g = hot_side if was == 'hot' else -hot_side; hi = max(1, -min(y for _, y in px))
    for (x, y), v in px.items():
        hot = was == 'hot'; on = (x - m) * g > 0 and -y / hi <= more * 1.1
        if x == m and -y / hi <= more * 1.1: v = ('o' if y % 3 else 's') if hot else 'W'
        elif on and hot: v = 'k' if (x, y) in ink_ and y < -3 else 'w' if y >= -3 and v in 'knw' else 'o' if v in 'yWs' and noise2(x, y, 5) > .55 else 'r' if v in 'yWs' else 'r' if v in 'ros' and noise2(x // 2, y // 2, 6) > .66 else 'k' if noise2(x // 2, y // 2, 8) > .3 else 'w'
        elif on: v = 'n' if (x, y) in ink_ else 'b' if v in 'kn' else 'y' if v in 'wub' else 'W'
        out[x, y] = v
    return out
SHARDS = (dict(big=((-6, 15, -6, 6), (-3, 26, -2, 9), (4, 32, 2, 10), (9, 19, 5, 7)), small=((-6, 8, -9, 5), (-2, 13, -4, 6), (4, 15, 4, 6), (8, 8, 10, 5))))
def iced(px, big, hi, f=-1):                         # it stands in slabs that shot up round it, unequal, each its own lean: what they froze is seen in its colours through them, its legs, claw and horn stick out
    cx = (3 if f < 0 else 0) if big else 0; out = dict(px); own = {}; O = SHARDS['big' if big else 'small']; edge_ = {}
    for n, (x0, h, l, w) in enumerate(O):
        for y in range(-h - 2, -1 if big else -2):
            q = (-y) / (h + 2); hw = w * (.62 + .5 * q if q < .55 else .9 * (1 - q) / .45) * .62; mx = cx + x0 * .8 + l * q
            for x in range(round(mx - hw), round(mx + hw) + 1): own[x, y] = (n, x - (mx - hw), hw)
    for (x, y), (n, u, hw) in own.items():
        v = px.get((x, y)); d = {(i, j): own.get((x + i, y + j), (-1,))[0] for i, j in ((1, 0), (-1, 0), (0, -1), (0, 1))}
        if d[-1, 0] != n and d[-1, 0] < n or d[0, -1] == -1: k = 'W'
        elif d[1, 0] == -1: k = 'b'
        elif v: k = 'W' if abs(u - hw * 1.3) < .6 and not (x + y) % 3 else {'k': 'n', 'w': 'u', 'n': 'n', 'b': 'b', 'y': 'y'}.get(v, v)
        else: k = 'y' if u < hw * 1.2 else 'b'
        out[x, y] = k
        for i, j in ((1, 0), (-1, 0), (0, -1), (0, 1)):
            if (x + i, y + j) not in own: edge_[x + i, y + j] = 'n'
    for q, k in edge_.items(): out.setdefault(q, k)
    return out
class Hands(Gear):
    """near arm fire, far arm frost. 1 a singed palm, a blue one; 2 a red and a blue wrap; 3 an arm of coals, an arm of ice"""
    def __init__(s, level): s.l = level; s.fore = (None, ('rw', 'yb'), ('so', 'Wy'))[level - 1]; s.sleeve = (None, None, ('or', 'yb'))[level - 1]; s.air = None
    def hand(s, at, ang, n, man):
        X, Y = math.floor(at[0]), math.floor(at[1]); R = ((('rw', 'ww'), ('yb', 'bb')), (('sr', 'rw'), ('Wy', 'yb')), (('Ws', 'so'), ('WW', 'Wy')))[s.l - 1][n]; return {(X + i, Y + j): k for j, r in enumerate(R) for i, k in enumerate(r)}
    def on(s, man):                                  # 3: coals with open cracks to the elbow, clear ice to the elbow with splinters off it; thicker than an arm, never before his face
        if s.l < 3: return {}
        q = {}; fr = man.p.front or mane.FRONT[man.view]
        for n in (0, 1):
            (x0, y0), (x1, y1) = man._el[n], man._ha[n]; L = max(1, math.ceil(math.dist((x0, y0), (x1, y1)))); flat = abs(x1 - x0) > abs(y1 - y0); part = {}
            for i in range(L + 1):
                x, y = x0 + (x1 - x0) * i / L, y0 + (y1 - y0) * i / L
                for o in (-1, 0, 1):
                    X, Y = (round(x), round(y) + o) if flat else (round(x) + o, round(y)); hot = (X + Y * 2) % 5
                    part[X, Y] = (('o' if hot in (1, 2, 4) else 's') if o < 0 else ('W' if hot == 0 else 's' if hot == 2 else 'o') if o == 0 else 'r' if hot else 'w') if n == 0 else ('W' if o < 0 else ('W' if hot in (0, 1, 3) else 'y') if o == 0 else 'b')
            u, v = (x0 - x1) / L, (y0 - y1) / L
            t = s.air.t if s.air else 0; g = -1 if x0 <= 0 else 1; ex, ey = x0 + g, y0 - 1      # a flame and two needles stand on them, off the elbow, away from his face
            if man.view == 'right' and n: ex, ey, g = x1 + 1, y1 - 1, 1
            if n == 0:
                h = 8 + round(1.6 * math.sin(t * .8)); w_ = lambda k: 1.7 * (1 - k / h) ** .6 + .3; part2 = {}
                for k in range(h + 1): m = ex + g * (1 + k * .32) + .8 * math.sin(k * .8 - t * .7); part2.update({(round(m) + i, round(ey - k)): 'W' if k < 2 and not i else 's' if k < h * .45 and abs(i) < 1 else 'o' if k < h * .75 else 'r' for i in range(-round(w_(k)), round(w_(k)) + 1)})
            else: part2 = {(round(ex + g * k * a), round(ey - k * b)): 'W' if k < m - 2 else 'y' for m, a, b in ((8, .45, .9), (6, .95, .45)) for k in range(m)}; part2.update({(X, Y + 1): 'b' for X, Y in list(part2) if (X, Y + 1) not in part2})
            q.update({(X, Y): c for (X, Y), c in part2.items() if math.dist((X, Y), (man.head[0], man.head[1])) > 8 and Y > man.head[1] - 9})
            q.update({(X, Y): c for (X, Y), c in part.items() if math.dist((X, Y), man.head) > 6.5 and (fr[n] or not (-4 < X < 4 and -12 < Y < -3))})
        return q
def still(level, x, fn, n=14, y=GY, seed=5, view=None):
    c = Air(seed=seed); me = Lad(c, x, y, level, Hands(level)); fn(c, me)
    if view: me.p = me.rest = Pose(view=view); me.calm = True; return c.film(me.stand(n + 4), n=n)
    return c.film(me.keep(n + 4), n=n)
def __getattr__(n):
    if n == 'SHAPES': import w_pair_shapes; return w_pair_shapes.SHAPES
    if n == 'SCENES':
        import importlib; q = {}
        for m in ('look', 'a', 'b', 'c'):
            try: M = importlib.import_module(f'w_pair_{m}')
            except ModuleNotFoundError: continue
            q |= dict(look=M.look) if m == 'look' else {f'{m}_{k}': getattr(M, k) for k in ('rule', 'fight') if hasattr(M, k)}
        return q
    raise AttributeError(n)
