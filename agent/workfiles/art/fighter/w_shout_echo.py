# w_shout_echo.py: the echo of The Shout: HE, his own frame of 18 frames ago, as a hole in the flying straw. nothing of him is filled, the field is seen through
# him. a white edge where the air parts before him (hat, brow, arm, fist, front leg), straw along his arm, his back open and frayed away behind.
from w_shout_sod import *
def seg(x0, y0, x1, y1, r0, r1=None): r1 = r0 if r1 is None else r1; dx, dy = x1 - x0, y1 - y0; t = np.clip(((XX - x0) * dx + (YY - y0) * dy) / (dx * dx + dy * dy + 1e-6), 0, 1); return np.hypot(XX - x0 - t * dx, YY - y0 - t * dy) < r0 + (r1 - r0) * t
def grab(me, pose):                                  # the joints of a pose, right facing, soles at 0
    m = mane.Man(3, pose.but(view='right') if pose.view != 'right' else pose, wind=(.9, .2)); return tuple(tuple(map(tuple, q)) if isinstance(q[0], (tuple, list)) else tuple(q) for q in (m.shoulder, m.elbow, m.handat, m.hip, m.kneeat, m.footat, m.head, m.crown, m.knot))
@functools.lru_cache(maxsize=200)
def figure_(J, Z_, reach_, limb):                    # his shape from his joints, Z_ times his size, middle 104, 84: mask, the lines inside it, where the blow is
    sh, el, ha, hp, kn, ft, head, crown, knot = J; T = lambda q: (104 + q[0] * Z_, 84 + q[1] * Z_); m = np.zeros((H, W), bool); L = lambda a, b, r0, r1=None: seg(*T(a), *T(b), r0 * Z_, None if r1 is None else r1 * Z_)
    ext = lambda a, b, k: (a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k); ha = list(ha); ft = list(ft); el = list(el); kn = list(kn)
    n = {'n': 0, 'f': 1, 'N': 0, 'F': 1, 'e': 0}[limb]
    if limb in 'nf': ha[n] = ext(sh[n], ha[n], reach_); el[n] = ext(sh[n], ha[n], .5)
    elif limb in 'NF': ft[n] = ext(hp[n], ft[n], reach_ * .95); kn[n] = ext(hp[n], ft[n], .5)
    elif limb == 'e': el[0] = (sh[0][0] + 9.5, sh[0][1] - .5); ha[0] = (sh[0][0] + 3, sh[0][1] + 3.5)
    cx, by = crown[0], crown[1] + 9.5; hat = poly([T((cx - 8.4, by + 1.2)), T((cx - 5.6, by - 3.2)), T((cx - .9, crown[1])), T((cx + .9, crown[1])), T((cx + 5.4, by - 3.2)), T((cx + 8, by + 1.2))]); m |= hat; m |= L((cx - .5, by + 2), (cx + 3, by + 3.5), 4.0, 3.6); m |= L((cx + 5.5, by + 3.4), (cx + 6.8, by + 4.2), 1.0)      # hat, head, nose
    m |= L((cx + 1.5, by + 4), (cx + 3, by + 7), 3, 1.4); m |= L(ext(sh[0], sh[1], .5), ext(hp[0], hp[1], .5), 3.6, 2.8)      # beard, trunk
    for i in (0, 1): m |= L(sh[i], el[i], 1.6, 1.5) | L(el[i], ha[i], 1.3, 1.2) | L(ha[i], ha[i], 3.0 if limb in 'nf' and i == n else 2) | L(hp[i], kn[i], 1.9, 1.6) | L(kn[i], ft[i], 1.5, 1.3) | L(ft[i], (ft[i][0] + 2.4, ft[i][1] - .4), 1.5 if not (limb in 'NF' and i == n) else 2.6)
    kx, ky = cx - 6.5, by - .5                       # the tail of his cap: a ribbon that waves, its end cut slant
    P_ = [T((kx - 2.1 * j, ky + .2 * j + 1.5 * math.sin(j * 1.1))) for j in range(8)]
    for (a, b), (c, d) in zip(P_, P_[1:]): m |= seg(a, b, c, d, 1.5 * Z_, 1.4 * Z_)
    band = (T((cx - 6.5, by + .4)), T((cx + 6.8, by + .4))); hit = T(ha[n]) if limb in 'nf' else T((ft[n][0] + 3, ft[n][1])) if limb in 'NF' else T((el[0][0] + 1, el[0][1])); src = T(sh[n]) if limb in 'nfe' else T(hp[n])
    return m, band, hit, src
def stamp_(a, lit, X_, Y_, c, x, y, f):
    X_ = np.rint(x + (np.asarray(X_, float) - 104) * f).astype(int); Y_ = np.rint(y + np.asarray(Y_, float) - 84).astype(int); ok = (X_ >= 0) & (X_ < W) & (Y_ >= 0) & (Y_ < H); a[Y_[ok], X_[ok]] = np.asarray(c)[ok]
    if lit is not None: lit[Y_[ok], X_[ok]] = True
def mask_at(J, size, reach_, limb, x, y, f):          # his shape where it stands on the picture
    x, y = round(x), round(y); m, band, hit, src = figure_(J, size, reach_, limb); q = np.zeros((H, W), bool); Y_, X_ = np.nonzero(m); X_ = np.rint(x + (X_ - 104) * f).astype(int); Y_ = np.rint(Y_ + y - 84).astype(int); ok = (X_ >= 0) & (X_ < W) & (Y_ >= 0) & (Y_ < H); q[Y_[ok], X_[ok]] = True; T = lambda p: (x + (p[0] - 104) * f, p[1] + y - 84)
    return q, (T(band[0]), T(band[1])), T(hit), T(src)
def hollow(a, lit, J, x, y, f=1, k=1.0, gone_=0.0, t=0, size=1.5, limb='n', reach_=1.35, seed=3, storm=1.0):      # k 0 to 1: the fist first, then the arm, he behind it; gone_ 0 to 1: frays off from the back, the fist last
    m, band, hit, src = mask_at(J, size, reach_, limb, x, y, f); d = (hit[0] - XX) * f + 7; far = 76.0; seen = (d < 6 + far * k + 8 * (noise(YY / 2.4, XX * 0 + 3, seed) - .5)) & (d < far * (1 - gone_) + 10 * (noise(YY / 2, XX * 0 + 7, seed) - .5) + (99 if not gone_ else 0))
    if storm > .05:                                  # the straw that flies past him, cut out where he is
        ahead_ = (XX - x) * f; ax, ay = hit[0] - src[0], hit[1] - src[1]; q = math.hypot(ax, ay) + 1e-6; ax, ay = ax / q, ay / q; al, ac = (XX - src[0]) * ax + (YY - src[1]) * ay, np.abs((YY - src[1]) * ax - (XX - src[0]) * ay)
        arm = np.where((al > 0) & (al < q + 3) & (ac > 6), .85 - (ac - 6) / 6, 0); cy = y - size * 11; beh = np.where(ahead_ < 2, np.clip((-ahead_ + 4) / 12, 0, 1) * (1.05 - np.abs(YY - cy) / (size * 13)) * np.clip(1.3 + ahead_ / 52, 0, 1), 0); M = np.maximum(arm * .8, beh * .8) * storm
        w = np.where(arm > .1, 1.0, 0); u, v = unit(np.where(w > 0, ax, f), np.where(w > 0, ay, .06 * np.sin(XX / 9 + YY / 5))); S = strands(u, v, 15, seed + t // 2 % 4); r = strands(u, v, 10, seed + 9 + t // 2 % 4)
        s_ = seen & ~grow(m) & (M > .05) & (r < .12 + M * .72); b = S[s_]; a[s_] = np.where(b > .98, Z['W'], np.where(b > .5, Z['s'], np.where(b > .3, Z['l'], np.where(b > .02, Z['g'], Z['n'])))); lit is not None and lit.__ior__(s_)
    fist = np.hypot(XX - hit[0], YY - hit[1]) < size * 5; m2 = grow(m); o1 = m2 & ~m; o2 = grow(m2) & ~m2; back = (x - XX) * f; torn_ = noise(XX / 3 + t * .5, YY / 2.2, seed + 4) * 1.0; keep_ = seen & (fist | (torn_ > np.clip((back - 8) / 34, .1, .62))); i1 = m & (np.roll(~m, 1, 0) | np.roll(~m, -f, 1))
    put(a, i1 & keep_, 'g'); put(a, o2 & keep_ & ((torn_ > .34) | fist), 's'); put(a, o1 & keep_, 'W'); put(a, o2 & keep_ & fist & ((XX - hit[0]) * f > -2), 'W'); lit is not None and lit.__ior__((o1 | o2) & keep_)
    if size > 2: o3 = grow(grow(m2)) & ~grow(m2); put(a, o3 & keep_ & (torn_ > .45), 's'); put(a, o2 & keep_, 'W')
    (bx, by), (cx, _) = band
    for X_ in range(round(min(bx, cx)), round(max(bx, cx)) + 1):
        Y_ = round(by)
        if 0 <= X_ < W and 0 <= Y_ < H and keep_[Y_, X_]: a[Y_, X_] = Z['W']; a[Y_ + 1, X_] = Z['s']
class Ghost:
    """his blow comes again: it stands up out of the straw at x, its fist lands where hit is; box.go: held back until then, it trembles; hit_(x of the fist)"""
    def __init__(s, c, pose, limb, x, y, f, wait=18, size=1.5, reach_=1.5, hit_=None, hold=False, strong=1.0, from_=None, run=14, seed=3, stays=True, storm=1.0, fray=13, stand=3, fan_=44, half=26, dash=0):
        s.c, s.J, s.limb, s.x, s.y, s.f, s.size, s.reach, s.hit_, s.t0, s.go, s.strong, s.run, s.seed, s.stays, s.storm, s.fray, s.stand, s.fan, s.half, s.dash = c, grab(None, pose), limb, x, y, f, size, reach_, hit_, c.t, None if hold else c.t + wait, strong, run, seed, stays, storm, fray, stand, fan_, half, dash; s.from_ = x - 26 * f if from_ is None else from_; s.over = False; s.on = False
        _, _, h, _ = mask_at(s.J, size, reach_, limb, x, y, f); s.fist = h; c.front.append(s.draw)
    def draw(s, a, t):
        if s.over: return
        g = s.go; e = t - s.t0; L = s.c.lit
        if g is None or t < g - (9 if not s.dash else 3):
            if g is None or s.dash: hollow(a, L, s.J, s.x - (7 + s.dash) * s.f + (t // 2 % 2 if e > 9 else 0), s.y, s.f, min(1, (e + 1) / 8), 0, t // 2, s.size, s.limb, s.reach * .8, s.seed, s.storm * .3)
            elif e > 2: [straw(a, L, lerp(s.from_, s.x, min(1, (e + i * 1.5) / 12)) + 9 * s.f * (i % 3 - 1), s.y - s.size * (7 + 4 * i), 6, 0 if s.f > 0 else 180, 'sW'[i % 2]) for i in range(5)]      # what his fist blew off goes there
            return
        k = t - g
        if k < 0 and s.dash: hollow(a, L, s.J, s.x - (-k * .33 * (7 + s.dash)) * s.f, s.y, s.f, 1, 0, t, s.size, s.limb, s.reach, s.seed, s.storm); return
        if k < 0: u = (k + 10) / 10; hollow(a, L, s.J, s.x - s.run * (1 - u ** 1.6) * s.f, s.y, s.f, u * .95, 0, t, s.size, s.limb, s.reach, s.seed, s.storm); return
        if not s.on: s.on = True; s.land()
        if k < s.stand: hollow(a, L, s.J, s.x + min(2, k) * s.f, s.y, s.f, 1, 0, t, s.size, s.limb, s.reach, s.seed, s.storm)
        elif k < s.stand + s.fray: hollow(a, L, s.J, s.x + (2 + .5 * (k - s.stand)) * s.f, s.y, s.f, 1, ((k - s.stand + 1) / s.fray) ** .8, t, s.size, s.limb, s.reach, s.seed, s.storm)
        else: s.over = True
    def land(s):
        c, f, X, y = s.c, s.f, s.fist[0], s.y; ang = 0 if f > 0 else 180
        if s.stays: stay(c, lambda a, k: (fan(a, X - 4 * f, y, s.fan * out((k + 1) / 8), s.half, ang, seed=s.seed, shine=.1, run=min(k, 14) * .08, near=2), torn(a, X + 20 * f, y + 1, 11 * s.strong, 2.6 * s.strong, s.seed, k=.72 * min(1, (k + 2) / 5), open_=.4, blow=f)), 15, True)
        c.shake(round(3 + 3 * s.strong)); c.turf(X, y, round(4 * s.strong), 2.6, ang); s.hit_ and s.hit_(X)
from w_shout_play import *
def seam_x(x, gy): return x + .5 * (gy - 80) + 3 * math.sin(gy / 9)
def seam(a, lit, x, y0, y1, up, fall, t=0, seed=4, tall=44):      # the grass between two blows, pressed from both sides: one tall pale line of it that runs into the depth; fall 0 to 1: it parts and lies down to both sides
    for gy in range(int(y0), int(y1)):
        z = .8 + .3 * math.sin(gy / 7) * math.sin(gy / 17 + 1)
        for i in range(3 if fall < 1 else 2):
            h, q = hash_(gy, i, seed), hash_(gy, i + 7, seed); d = 1 if (gy + i) % 2 else -1; L = tall * z * (.45 + .75 * h * (1 if gy % 7 else 1.25)) * up; f = min(1, max(0, fall * 1.35 - .35 * q)); A = d * (.07 + .16 * q * (1 - f) + 1.42 * f ** 1.3); n = max(2, int(L)); B = seam_x(x, gy) + d * 2 * q
            for j in range(n):
                u = j / n; T = A * (.55 + .6 * u) + .05 * math.sin(t * .8 + gy); X_, Y_ = round(B + math.sin(T) * j), round(gy - math.cos(T) * j * (1 - .25 * f))
                if 0 <= X_ < W and 0 <= Y_ < H: 
                    if f > .6 and j < 5 + 4 * q: continue
                    a[Y_, X_] = Z['g' if j < 2 or fall >= 1 and h > .8 else ('g' if u < .3 else 'l' if u < .5 else 's' if h < .62 or u < .7 else 'W') if i else ('g' if u < .6 else 'l')]; lit is not None and lit.__setitem__((Y_, X_), True)
def parted(a, x, y0, y1, seed=4):                    # and as it lies: the same blades, flat to both sides of a broken line of earth
    dx = XX - x - .5 * (YY - 80) - 3 * np.sin(YY / 9); m = np.clip((YY - y0) / 12, 0, 1) * np.clip((y1 - YY) / 8, 0, 1); f = np.sign(dx); M = np.clip((44 * (.75 + .5 * noise(YY / 6, f * 3 + 5, seed)) - np.abs(dx)) / 22, 0, 1) * m * np.clip((np.abs(dx) - 5) / 3, 0, 1); comb(a, M, f * .98, .16 + 0 * dx, 16, seed, .1)
    seam(a, None, x, y0, y1, 1, 1, 0, seed); r = (np.abs(dx) < 5 + 3 * noise(YY / 5, YY * 0 + 2, seed)); c = hash_(IX // 2, IY, seed); put(a, r & (c > .94), 'w'); put(a, r & (c > .97), 'n'); put(a, r & (c < .05), 's')
