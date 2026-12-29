# w_smoke_art.py: he in smoke (the material: w_smoke_body.py): ghost() a man of smoke in the pose of a blow at any size: hood, night under it, two slanted
# eyes and the fist that strikes are firm, all behind them is drawn out along flow. burst() where a blow lands, sea() the field of it, wisps() what
# lies low over the grass, soot() what he leaves on the ground
from w_smoke_body import *
import ground
Z = NUM
# joints in his px round his feet (x ahead, y up is negative): hat top, head, chest, hip, then (elbow, fist) far and near, (knee, foot) far and near
G = dict(
    cross=dict(top=(3, -31), head=(6, -18), chest=(1, -12), hip=(-2, -7), far=((-5, -7), (-7, -12)), near=((9, -10), (17, -12)), fleg=((5, -4), (8, 0)), nleg=((-6, -4), (-11, 0))),
    jab=dict(top=(1, -31), head=(4, -18), chest=(0, -12), hip=(-1, -7), far=((8, -12), (16, -14)), near=((-5, -8), (1, -9)), fleg=((5, -4), (7, 0)), nleg=((-5, -4), (-8, 0))),
    upper=dict(top=(-5, -32), head=(0, -19), chest=(0, -12), hip=(-1, -7), far=((-6, -9), (-6, -4)), near=((10, -13), (13, -27)), fleg=((4, -4), (4, 0)), nleg=((-4, -4), (-7, 0))),
    kick=dict(top=(-12, -30), head=(-7, -18), chest=(-4, -12), hip=(-2, -8), far=((2, -14), (6, -17)), near=((-10, -12), (-15, -9)), fleg=((-2, -4), (-2, 0)), nleg=((7, -10), (17, -13))),
    axe=dict(top=(-14, -29), head=(-9, -18), chest=(-5, -12), hip=(-2, -8), far=((1, -13), (4, -17)), near=((-12, -12), (-16, -8)), fleg=((-2, -4), (-3, 0)), nleg=((7, -14), (13, -25))),
    slam=dict(top=(4, -31), head=(6, -18), chest=(1, -13), hip=(-3, -8), far=((9, -23), (15, -16)), near=((6, -13), (17, -9)), fleg=((3, -4), (6, 0)), nleg=((-7, -4), (-11, 0))),
    palms=dict(top=(4, -30), head=(6, -17), chest=(1, -11), hip=(-3, -7), far=((9, -13), (16, -17)), near=((8, -8), (17, -7)), fleg=((4, -4), (6, 0)), nleg=((-7, -4), (-12, 0))),
    guard=dict(top=(-1, -31), head=(2, -18), chest=(0, -12), hip=(-1, -7), far=((6, -9), (11, -13)), near=((-2, -7), (6, -8)), fleg=((3, -4), (5, 0)), nleg=((-3, -4), (-5, 0))),
    dive=dict(top=(13, -25), head=(12, -12), chest=(3, -11), hip=(-5, -12), far=((13, -4), (20, -3)), near=((9, -8), (20, -9)), fleg=((-11, -14), (-16, -13)), nleg=((-10, -11), (-16, -8))),
    stomp=dict(top=(-4, -33), head=(0, -20), chest=(-1, -14), hip=(-1, -9), far=((7, -17), (12, -23)), near=((-9, -15), (-14, -21)), fleg=((6, -9), (4, -3)), nleg=((0, -4), (1, 4))),
    hug=dict(top=(4, -31), head=(6, -18), chest=(1, -13), hip=(-3, -8), far=((11, -21), (19, -17)), near=((8, -7), (21, -5)), fleg=((3, -4), (5, 0)), nleg=((-7, -4), (-11, 0))),
    drop=dict(top=(-9, -27), head=(-4, -16), chest=(-3, -10), hip=(0, -6), far=((-9, -14), (-14, -17)), near=((-8, -7), (-13, -10)), fleg=((3, -9), (0, -4)), nleg=((7, -3), (17, 2))),
    down=dict(top=(9, -28), head=(10, -16), chest=(3, -11), hip=(-3, -8), far=((-4, -5), (-9, -9)), near=((12, -9), (20, -2)), fleg=((4, -4), (7, 0)), nleg=((-8, -5), (-14, 0))),
    rear=dict(top=(-9, -34), head=(-2, -22), chest=(-3, -13), hip=(-2, -8), far=((6, -10), (11, -14)), near=((-12, -17), (-15, -28)), fleg=((4, -4), (7, 0)), nleg=((-5, -4), (-9, 0))),
    over=dict(top=(4, -36), head=(8, -23), chest=(1, -14), hip=(-3, -8), far=((-6, -10), (-10, -5)), near=((14, -15), (25, -3)), fleg=((3, -4), (6, 0)), nleg=((-7, -4), (-12, 0))))
def leant(p, deg):                                    # the whole pose turned round his belt, for one who comes down out of the air
    p = G[p] if isinstance(p, str) else p; tn = lambda q: mane.turn(q, deg, (0, -10)); return {n: tuple(tn(i) for i in v) if isinstance(v[0], tuple) else tn(v) for n, v in p.items()}
def mixed(p, q, k): return {n: tuple(tuple(lerp(a, b, k) for a, b in zip(i, j)) for i, j in zip(p[n], q[n])) if isinstance(p[n][0], tuple) else tuple(lerp(a, b, k) for a, b in zip(p[n], q[n])) for n in p}
def firm(w, x, y, r, ang, ramp='nbyW', up=None):      # the fist that strikes: one block, flat in front, three seams between the fingers, the thumb across
    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang)); up = up or (1 if c >= 0 else -1); u = ((w.X - x) * c + (w.Y - y) * s) / r; v = (-(w.X - x) * s + (w.Y - y) * c) / r * up; R = [NUM[q] for q in ramp]
    m = (np.maximum(np.abs(u + .05) / .98, np.abs(v) / .92) < 1) & (np.abs(u) + np.abs(v) < 1.55) & ~((u > .62) & (np.abs(v) > .8)); w.put(spread(m) & ~m, 'n'); l = -(w.X - x) / r * .45 - (w.Y - y) / r * .9; w.p[m] = R[1]; w.p[m & (l > -.1)] = R[2]; w.p[m & (l > .42)] = R[3]; w.p[m & (l < -.62)] = R[0]
    if r > 3.4:
        for g in (-.42, .02, .46): w.p[m & (u > .1) & (np.abs(v - g) < .5 / r)] = R[0]
        w.p[m & (np.abs(u - .12) < .5 / r) & (np.abs(v) < .8)] = R[1 if r < 7 else 0]
        if r > 5: w.p[m & (u < .34) & (u > -.6) & (np.abs(v - .52 - .25 * u) < .5 / r)] = R[0]
def sole(w, bx, by, x, y, r, ramp='nbyW'):            # the foot that strikes, square to the shin: heel, arch, ball, wound in his rags
    a = math.atan2(y - by, x - bx); c, s = math.cos(a), math.sin(a); up = -1 if c >= 0 else 1; u = ((w.X - x) * c + (w.Y - y) * s) / r; v = (-(w.X - x) * s + (w.Y - y) * c) / r * up; R = [NUM[q] for q in ramp]
    m = (u < .62 + .1 * np.sin(v * 3)) & (u > -.35 - .5 * (v < .1)) & (v > -.75) & (v < 1.45) & ~((v > 1.1) & (u < 0)); w.put(spread(m) & ~m, 'n'); w.p[m] = R[1]; w.p[m & (u < .1)] = R[2]; w.p[m & (u > .3)] = R[3]; w.p[m & (np.abs(u - .22) < .5 / r)] = R[0]
    if r > 4: w.p[m & (u < .2) & (np.abs((v * 1.6 + u) % .9 - .45) < .6 / r)] = R[0]
def night(w, x, y, S):                               # the hollow under the hat: deeper than any smoke
    w.put(((w.X - x) / (4.3 * S)) ** 2 + ((w.Y - y) / (3.1 * S)) ** 2 < 1, 'n'); w.put(((w.X - x) / (3.9 * S)) ** 2 + ((w.Y - y + .5 * S) / (2.6 * S)) ** 2 < 1, 'k')
def eyes(w, x, y, S, f=1, tone_='W', wide=1.0, shut=0):       # two slits a hand apart, night between, that slant hard to the nose: no row, no teeth; shut 0 to 1
    n = max(2, round(1.7 * S)); h = max(1.0, .85 * S * min(1.35, wide) * (1 - shut)); drop = max(1.0, 1.15 * S) if S > 1.15 else .75 * S
    for X, near_ in ((x - 2.15 * S * f, 0), (x + 2.15 * S * f, 1)):
        for i in range(n):
            u = i / max(1, n - 1); inner = 1 - u if near_ else u; hh = max(1, round(h * (.55 + .75 * inner)))
            for j in range(hh):
                px, py = round(X - (n - 1) / 2 * f + i * f) - w.x0, round(y - .35 * S + inner * drop - j) - w.y0
                if 0 <= px < w.w and 0 <= py < w.h: w.p[py, px] = NUM[tone_]
def seam(w, F, age, S, dx=.6, dy=1.2): e = (F <= 0) & (w.at(F, w.X - dx * S, w.Y - dy * S) > 0) & (age < .25); w.p[e & (w.p > 0) & (w.p != Z['k'])] = Z['n']     # its shade on what lies behind it
STRIKE = ('kick', 'axe', 'drop', 'stomp')
def ghost(a, lit, x, y, S, pose='cross', f=1, t=0, flow=(-24, -8), seed=1, look='storm', dark=0, thin=0, fist=1.0, legs=True, only=None, curl=1.3, eye=1.0, shut=0, foot=None, strands=1.0):
    """a man of smoke, his feet at x, y on the picture, S his size in his own; flow: how far and where the way of his blow draws him out, in his
    own px (x behind him is under 0); t rolls it; thin 0 to 1: he goes (or comes, from 1 to 0); only='near': the arm that strikes alone"""
    p = G[pose] if isinstance(pose, str) else pose; foot = pose in STRIKE if foot is None and isinstance(pose, str) else foot; q = lambda j: (x + j[0] * S * f, y + j[1] * S); fl = (flow[0] * S * f, flow[1] * S); c, h, hd, tp = p['chest'], p['hip'], p['head'], p['top']
    pts = [q(v) for v in (c, h, hd, tp, *p['far'], *p['near'], *p['fleg'], *p['nleg'])]; r_ = 13 * S; xs, ys = [v[0] for v in pts], [v[1] for v in pts]; w = Win(min(xs) - r_ + min(0, fl[0]), min(ys) - r_ + min(0, fl[1]), max(xs) + r_ + max(0, fl[0]), max(ys) + r_ * .7 + max(0, fl[1])); g = random.Random(seed * 3); s = 6 * S
    seg = lambda a_, b_, r0, r1, z: (*q(a_), r0 * S, *q(b_), r1 * S, z * S); ramp = LOOK[look]['ramp']; stiff = ramp if look not in ('dust', 'sky') else 'byWW' if look == 'dust' else 'nbyW'
    far = [seg((c[0] + 3, c[1]), p['far'][0], 3, 2.6, -5), seg(*p['far'], 2.6, 2.4, -5)] + ([seg((h[0] + 1.5, h[1]), p['fleg'][0], 3.4, 2.3, -3), seg(*p['fleg'], 2.3, 1.6, -3)] if legs else []); near_ = [seg((c[0] - 3, c[1] + 1), p['near'][0], 4, 3.3, 4), seg(*p['near'], 3.3, 3, 4)]
    body = [seg((c[0] - 1.5, c[1]), h, 6, 4.2, 0), seg(c, (hd[0] - 1, hd[1] + 1), 5, 4.4, -1)] + ([seg((h[0] - 1, h[1]), p['nleg'][0], 3.9 + foot * .6, 2.8 + foot * .6, -1), seg(*p['nleg'], 2.8 + foot * .6, 1.7 + foot * 1.0, -1)] if legs else [])
    back = math.degrees(math.atan2(fl[1], fl[0])); hook = -1 if fl[0] <= 0 else 1
    for j, (o, r, an, ln, hk) in enumerate((((c[0] - 4, c[1] - 4), 1.9, 16, 22, -210), ((c[0] - 4, c[1] + 1), 2.4, -2, 30, 220), ((h[0] - 2, h[1]), 2.0, -16, 27, 200), (p['nleg'][0], 1.6, -8, 15, 170))[:4 if legs else 3]): X, Y = q(o); body += lock(X, Y, r * S * strands ** .5, back - an * hook + g.uniform(-8, 8), ln * S * g.uniform(.8, 1.15) * strands * min(1.3, .35 + math.hypot(*flow) / 38), hk * -hook, t, j + seed)
    def layer(B, k, sh, sd, seam_=False, op=.62, big_=1.0, cu=curl):
        F, Z_ = bones(w, B); F, Z_, age = drift(w, F, Z_, (fl[0] * k, fl[1] * k), t, seed + sd * 7, s, cu); seam(w, F, age, S, .6 * f) if seam_ else None; tone(w, F, Z_, age, S, t, seed + sd, look, sh + dark, op, big_, thin)
    def hood():
        ux, uy = tp[0] - hd[0], tp[1] - hd[1]; n = math.hypot(ux, uy); ux, uy = ux / n, uy / n; at = lambda k, o=0: q((hd[0] + ux * k - uy * o, hd[1] + uy * k + ux * o)); B = [(*q(hd), 5.6 * S, *at(5), 6.2 * S, 0), (*at(5), 6.2 * S, *at(9.5, -.4), 4.7 * S, 0), (*at(9.5, -.4), 4.7 * S, *at(n + .5, -1.8), 2.5 * S, 0), (*at(n + .5, -1.8), 2.5 * S, *at(n + 1.5, -5.5 - math.sin(t * .17 + seed)), .9 * S, 0)]
        F, Z_ = bones(w, B); F, Z_, age = drift(w, F, Z_, (fl[0] * .5, fl[1] * .5 + 1.5 * S), t, seed + 40, s, .8, 8, 1.2, .8); seam(w, F, age, S, .6 * f); tone(w, F, Z_, age, S, t, seed + 4, look, dark - .04, .55, 1.6, thin * .8, .45, holes=0)
        X, Y = q(hd)
        if thin < .75: night(w, X + 1.6 * S * f, Y + 1.0 * S, S); eyes(w, X + 1.9 * S * f, Y + 1.2 * S, S, f, wide=eye, shut=shut) if shut < 1 else None
    def hand(j, r, rm): (bx, by), (cx, cy) = map(q, j); firm(w, cx, cy, r * S * fist, math.degrees(math.atan2(cy - by, cx - bx)), rm)
    if only != 'near':
        layer(far, .8, .26, 3)
        if thin < .7: hand(p['far'], 3.6, ramp[0] + ramp[0] + ramp[1] + ramp[2])
        layer(body, 1, 0, 1)
        if foot and thin < .7: sole(w, *q(p['nleg'][0]), *q(p['nleg'][1]), 4.3 * S * fist, stiff)
        hood()
    layer(near_, .16 if thin < .3 else .5, 0, 2, True, .9, 1.0, .35 if thin < .3 else curl)      # the arm that strikes hangs in no threads
    if thin < .7: hand(p['near'], 4.5, stiff)
    w.stamp(a, lit); return w
def burst(a, lit, x, y, r, ang=0, k=0.0, fan=75, n=5, seed=1, look='sky', t=0, up=0, star=None):      # where a blow of smoke lands: tongues thrown on along it; k 0 to 1 its life: white and hard, then it rolls, rises, thins
    g = random.Random(seed); R = r * (.55 + .75 * (1 - (1 - min(1, k * 1.6 + .25)) ** 2)); B = []; S = max(.8, r / 13); w = Win(x - R * 1.9, y - R * 2.0, x + R * 1.9, y + R * 1.7)
    for i in range(n): u = (i + g.uniform(-.2, .2)) / max(1, n - 1) * 2 - 1; l = R * g.uniform(.75, 1.15) * (1.25 - .5 * abs(u)); A = ang + u * fan; B += lock(x + math.cos(math.radians(A)) * r * .15, y + math.sin(math.radians(A)) * r * .15 - k * up, r * g.uniform(.3, .42) * (1 - .25 * k), A, l, g.choice((-1, 1)) * g.uniform(60, 190) * k, t, i + seed, 0)
    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang)); F, Z_ = bones(w, B); F, Z_, age = drift(w, F, Z_, (c * r * .9 * k * (fan < 120), s * r * .9 * k * (fan < 120) - r * .5 * k), t, seed, 5 * S, .5 + k, 7, 1.0, .7); tone(w, F, Z_, np.maximum(age, k * .8), S, t, seed, look, -.14 * (1 - k), .5, 1.0, max(0, k - .35) / .65)
    if k < .3 if star is None else star:             # the first frames: a hard white star, unequal, in the heart of it
        for i in range(n + 2): A = math.radians(ang + ((i + g.uniform(.1, .9)) / (n + 2) * 2 - 1) * fan * 1.15); l = r * g.uniform(.8, 1.5); X, Y = x + math.cos(A) * l, y + math.sin(A) * l; ex, ey = X - x, Y - y; u = np.clip(((w.X - x) * ex + (w.Y - y) * ey) / (ex * ex + ey * ey), 0, 1); w.put(np.hypot(w.X - x - u * ex, w.Y - y - u * ey) < r * .13 * (1 - u) + .25, 'W')
    w.stamp(a, lit)
def puff(a, lit, x, y, r, k=0, t=0, seed=1, look='storm', flow=(-6, -6)):       # one ball of it that rolls off; k 0 to 1 its life
    w = Win(x - r * 2.4 + min(0, flow[0]), y - r * 2.4 + min(0, flow[1]), x + r * 2.4 + max(0, flow[0]), y + r * 2.2); S = max(.7, r / 6); F, Z_ = bones(w, [(x - r * .5, y + r * .25, r * .8, x + r * .5, y, r, 0), (x, y - r * .5, r * .6, x + .1, y - r * .6, r * .6, 0)]); F, Z_, age = drift(w, F, Z_, flow, t, seed, 6 * S, .9, 7); tone(w, F, Z_, age, S, t, seed, look, 0, .4, .8, k); w.stamp(a, lit)
def wisps(a, lit, q, r=3, t=0, seed=1, look='sky', thin=0.0, end=None):   # torn wisps that lie low over the grass along a way; thin at its start to end at its end
    P = list(dots(q)); n = len(P); g = random.Random(seed); xs, ys = [v[0] for v in P], [v[1] for v in P]; w = Win(min(xs) - 14, min(ys) - 14, max(xs) + 14, max(ys) + 9); B = []; i = 0; end = thin if end is None else end
    while i < n: l = g.uniform(7, 15) * max(.7, r / 3); j = min(n - 1, int(i + l)); k = i / n; rr = r * g.uniform(.5, 1.0) * (1 - (thin + (end - thin) * k)); o = g.uniform(-1, 1) * r; B.append((P[i][0], P[i][1] + o, rr * .6, *((P[(i + j) // 2][0], P[(i + j) // 2][1] + o - r * .3)), rr, 0)); B.append((P[(i + j) // 2][0], P[(i + j) // 2][1] + o - r * .3, rr, P[j][0], P[j][1] + o * .5, rr * .2, 0)); i = j + round(g.uniform(1, 9) * (1 + thin * 2))
    S = max(.8, r / 3.5); F, Z_ = bones(w, B); F, Z_, age = drift(w, F, Z_, (6 * math.sin(t * .05), -r * 1.3), t, seed, 5 * S, .8, 7); tone(w, F, Z_, np.maximum(age, .3), S, t, seed, look, 0, .5, 1, min(1, (thin + end) / 2 * .8)); w.stamp(a, lit)
TURN = dict(zip('kwnrugolspbiyeW', 'nnnbbbybWbbyyWW'))
def husk(a, lit, px, x, y, f=1, k=0.0, t=0, seed=1, flow=(-14, -4), whole=0.0, side=0):      # he himself, px for px (a cell's px), as smoke. k 0 to 1: how far it has gone, from his feet and his back on; whole: the part of him from the hat down that is still skin and cloth; side -1, 1: it tears from there, where he was struck
    w = Win(x - 34 + min(0, flow[0] * f), y - 48, x + 34 + max(0, flow[0] * f), y + 10); src = np.zeros((w.h, w.w), int); own = np.zeros((w.h, w.w), int); top = min(v for _, v in px)
    for (u, v), c in px.items():
        X, Y = round(x + u * f) - w.x0, round(y + v) - w.y0
        if 0 <= X < w.w and 0 <= Y < w.h: src[Y, X] = NUM[TURN.get(c, c)]; own[Y, X] = NUM[c]
    in_ = src > 0; top_ = in_ & ~np.roll(in_, 1, 0) & ~(np.roll(np.roll(in_, 1, 0), 1, 1)); src[top_] = Z['W']; src[in_ & ~top_ & np.roll(top_, 1, 0) & (noise(w.X / 4, w.Y / 4, seed) > .35)] = Z['y']      # the light lies on its upper edge
    wx, wy = swirl(w, 7, t, seed); n = noise(w.X / 6 + 5 - t * .1 * f, w.Y / 2.6 + 5, seed + 2); down = np.clip((w.Y - y - top) / -top, 0, 1); down = np.clip(.5 + (w.X - x) * side / 18, 0, 1) if side else down
    for i in range(11, -1, -1):                      # from the end of the wind to him, the later over the former
        q = i / 11; b = 1.5 * q * (.6 + k) + 2.2 * k * down; X, Y = np.round(w.X - flow[0] * f * q * (.35 + k) + wx * b * 2.4 - w.x0).astype(int), np.round(w.Y - flow[1] * q * (.35 + k) + wy * b * 2.4 - w.y0).astype(int); ok = (X >= 0) & (X < w.w) & (Y >= 0) & (Y < w.h); c = np.where(ok, src[np.clip(Y, 0, w.h - 1), np.clip(X, 0, w.w - 1)], 0)
        m = (c > 0) & (n > q * .95 + k * .75 * (.35 + down) - .1); m &= w.check | (q < .45 - .3 * k); w.p[m] = c[m] if i else c[m]
        pale = (i > 3) + (i > 7) + (k > .55)     # the further it has gone the paler
        if pale: w.p[m & (c == NUM['n'])] = NUM['b' if pale < 2 else 'y']; w.p[m & (c == NUM['b'])] = NUM['y' if pale < 3 else 'W']
    e = (own > 0) & (np.clip((w.Y - y - top) / -top, 0, 1) < whole + .12 * (n - .5)); w.p[e] = own[e]; w.stamp(a, lit)
def home(a, lit, q, w0, w1, t=0, seed=1, look='sky', n=3, thin=.42):       # it runs home: n strands apart where they begin, one where they end, grass between them
    g = random.Random(seed); m = len(q) - 1
    for i in range(n): o = (i / (n - 1) - .5) * 2; ribbon(a, lit, [(x, y + o * w0 * (1 - j / m) ** 1.3 + 2.2 * math.sin(j * 1.9 + i * 2.3 + t * .18) * (1 - j / m)) for j, (x, y) in enumerate(q)][i % 2:], w0 * g.uniform(.34, .55), w1, t + i * 5, seed + i, look, (thin * g.uniform(.6, 1.2), 0), (-9, -5))
def ribbon(a, lit, q, w0, w1, t=0, seed=1, look='sky', thin=(0, 0), flow=(0, -4)):       # a torn sheet of it along a way (points), w0 half wide where it begins, w1 where it ends
    P = list(dots(q)); P = P[::4] + [P[-1]]; n = len(P) - 1; r = lambda i: (w0 + (w1 - w0) * i / n) * (.75 + .5 * float(noise(np.array(i * .7 - t * .22), np.array(3.), seed))); M = max(w0, w1) * 1.6 + 10; xs, ys = [v[0] for v in P], [v[1] for v in P]; w = Win(min(xs) - M, min(ys) - M, max(xs) + M, max(ys) + M); wob = lambda i: math.sin(i * .5 - t * .25 + seed) * 1.6 * min(1, (n - i) / 5)
    B = [(P[i][0], P[i][1] + wob(i), r(i), P[i + 1][0], P[i + 1][1] + wob(i + 1), r(i + 1), 0) for i in range(n)]; S = max(.8, (w0 + w1) / 8); F, Z_ = bones(w, B); F, Z_, age = drift(w, F, Z_, flow, t, seed, 5 * S, .9, 8, 1, .8); ex, ey = P[-1][0] - P[0][0], P[-1][1] - P[0][1]; u = np.clip(((w.X - P[0][0]) * ex + (w.Y - P[0][1]) * ey) / (ex * ex + ey * ey + 1e-6), 0, 1); h = thin[0] + (thin[1] - thin[0]) * u
    al = (ex * w.X + ey * w.Y) / (math.hypot(ex, ey) + 1e-6); ac = (ex * w.Y - ey * w.X) / (math.hypot(ex, ey) + 1e-6); F = F - h * 3.2 * max(w0, w1) * noise((al - t * 1.6) / (4 * S) + 60, ac / (1.5 * S) + 60, seed + 6) ** 1.2; tone(w, F, Z_, np.maximum(age, h * .8), S, t, seed, look, 0, .5); w.stamp(a, lit)
ROWS = ((-6, 1), (15, 2), (36, 3), (57, 4), (78, 5), (99, 6))
def bank(a, lit, y0, t=0, seed=1, look='sea', h=27, holes=(), thin=0, push=0):       # one bank of the sea: a crest that heaves, lit on its back, its lower edge torn; holes: (x, y, rx, ry) where it is thin; push: it is drawn off to both sides (px)
    w = Win(-6, y0 - 16, W + 6, y0 + h + 14); s = 1 if seed % 2 else -1; u = w.X + s * t * .35; crest = y0 + 13 * (.5 - np.abs(2 * noise(u / 27 + seed * 7, np.full_like(u, t * .02 + 3), seed) - 1)) + 5 * (.5 - np.abs(2 * noise(u / 11 + seed * 5, np.full_like(u, t * .035 + 9), seed + 3) - 1))
    wx, wy = swirl(w, 9, t, seed); d = w.Y + wy * 2.5 - crest; rag = h * (.55 + .75 * noise((w.X + wx * 8) / 9 + 11, np.full_like(u, t * .03), seed + 5)); F = np.minimum(np.minimum(d, 9), (rag - d) * .6); age = np.clip(d / h - .15, 0, 1) * .9
    for x, y, rx, ry in holes: e = np.hypot((w.X + wx * 4 - x) / rx, (w.Y + wy * 4 - y) / ry); F = np.minimum(F, (e - 1) * min(rx, ry) * .55); age = np.maximum(age, np.clip(1.75 - e, 0, 1))
    if push: F = F - push * (1 - np.abs(w.X - W / 2) / (W * .62)) * .35
    Z_ = 11 * np.sqrt(np.clip(d, 0, 15) / 15); tone(w, F, Z_, age, 2.4, t, seed, look, np.clip(d / h, 0, 1) * .55 - .02, .62, 1.7, thin, .42); w.stamp(a, lit)
def corners(a, lit, k, t=0, seed=1, look='storm'):       # the sea drawn off over the four corners: k 0 it still closes over the field, 1 it is out
    w = Win(-30, -24, W + 30, H + 24); wx, wy = swirl(w, 13, t, seed); dx, dy = (w.X + wx * 6 - W / 2) / (W / 2), (w.Y + wy * 6 - H / 2) / (H / 2); d = np.hypot(dx, dy); th = np.arctan2(dy, dx); diag = np.abs(np.sin(2 * th)); R = .2 + .75 * k + .75 * (1 - diag) * k; streak = noise(th * 9 + 30, d * 1.6 - t * .08, seed + 1); F = (d - R - .5 * streak * (.4 + k)) * 40; Z_ = np.clip(F, 0, 18) * 1.1
    age = np.clip(1 - F / 26, 0, 1) * .75; tone(w, np.minimum(F, 12), Z_, age, 2.4, t, seed, look, .1, .6, 1.6, 0, .6); w.stamp(a, lit)
def soot(a, x, y, S, pose, f=1, seed=1, lie=.5, k=1.0, t=0, live=1.0, pale=False, fade=0.0):     # what stays: his shape burnt into the ground where he stood, flat, torn, blades of grass through it, its rim still smoulders (live 1 to 0); k: how far it has come out
    p = G[pose] if isinstance(pose, str) else pose; w = Win(x - 40 * S, y - 34 * S * lie - 4, x + 40 * S, y + 6 * S + 3); q = lambda j: (x + (j[0] - j[1] * .12) * S * f, y + j[1] * S * lie); m = np.full((w.h, w.w), -9.0); ed = 2.0 * (noise(w.X / 2.6, w.Y / 1.6, seed) - .5) - (1 - k) * 5 * noise(w.X / 7, w.Y / 4, seed + 2)
    def b(i, j, r0, r1): (x0, y0), (x1, y1) = q(i), q(j); ex, ey = x1 - x0, (y1 - y0) / lie; u = np.clip(((w.X - x0) * ex + (w.Y - y0) / lie * ey) / (ex * ex + ey * ey + 1e-6), 0, 1); m[:] = np.maximum(m, (r0 + (r1 - r0) * u) * S - np.hypot(w.X - x0 - u * ex, (w.Y - y0) / lie - u * ey))
    c, h, hd, tp = p['chest'], p['hip'], p['head'], p['top']; b(c, h, 4.6, 3.6); b(hd, hd, 5.0, 5.0); ux, uy = tp[0] - hd[0], tp[1] - hd[1]; b((hd[0] + ux * .3, hd[1] + uy * .3), tp, 5.6, .8)
    for n, r0, r1, r2 in (('far', 2.2, 1.9, 3.0), ('near', 2.6, 2.2, 3.6)): b(c, p[n][0], r0, r1); b(*p[n], r1, r1); b(p[n][1], p[n][1], r2, r2)
    for n in ('fleg', 'nleg'): b(h, p[n][0], 3.0, 2.4); b(*p[n], 2.4, 2.0); b(p[n][1], (p[n][1][0] + 2.5, p[n][1][1]), 2.0, 1.8)
    X0, X1, Y0, Y1 = max(0, w.x0), min(W, w.x1), max(0, w.y0), min(H, w.y1); cut = lambda A: A[Y0 - w.y0:Y1 - w.y0, X0 - w.x0:X1 - w.x0]; A = a[Y0:Y1, X0:X1]; F = cut(m + ed); gx, gy = cut(w.X), cut(w.Y); grass = (A == Z['l']) | (A == Z['g']); blade = (hash_(gx.astype(int), np.zeros_like(gx).astype(int), seed) > .8) & (hash_(gx.astype(int), gy.astype(int) // 4, seed + 1) > .35)
    A[(F > -2.2) & (F <= 0) & grass & cut(w.check)] = Z['g']; A[(F > 0) & grass] = Z['n']; A[(F > 1.6 * S) & (A == Z['n']) & (noise(gx / 5, gy / 2.5, seed + 4) > .45)] = Z['k']; A[(F > 0) & blade & grass] = Z['g']
    if pale: A[(F > 0) & (A == Z['k'])] = Z['n']; A[(F > 0) & (A == Z['n']) & (cut(w.check) | (F < 1.2 * S))] = Z['g']
    if fade: A[(F > -2.2) & ((A == Z['n']) | (A == Z['k']) | (A == Z['g'])) & (cut(w.bay) < fade)] = Z['l']
    if live > 0 and not fade: glow_ = (F > 0) & (F < 1.1) & (noise(gx / 3 + t * .05, gy / 2, seed + 7) > 1 - .42 * live) & grass; A[glow_] = Z['y']
def smoulder(a, lit, x, y, S, t=0, seed=1, n=2, k=0.0):      # thin smoke that stands over a burnt place, rolls over and is gone; k 0 to 1 its end
    for i in range(n): g = random.Random(seed * 5 + i); r = 2.1 * S * (1 - k); X, Y = x + g.uniform(-11, 11) * S, y - g.uniform(0, 8) * S * .5; w = Win(X - 14 * S, Y - 26 * S, X + 14 * S, Y + 4); F, Z_ = bones(w, lock(X, Y, r, -90 + g.uniform(-14, 14), g.uniform(12, 20) * S, g.choice((-1, 1)) * 190, t, i + seed)); tone(w, F, Z_, np.clip((Y - w.Y) / (18 * S), 0, 1) * .8, S * .7, t, seed + i, 'sky', 0, .5, 1, k); w.stamp(a, lit)
def arcway(x0, y0, x1, y1, h, n=16): return [(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n - 4 * h * (i / n) * (1 - i / n)) for i in range(n + 1)]
if __name__ == '__main__':
    import sys
    cells = []; g0 = nums(Air(43).sc.ground)
    for S, x, y, p, lk, fl in ((1.2, 112, 70, 'cross', 'dust', (-14, -6)), (1.9, 120, 95, 'upper', 'sky', (-40, -2)), (2.8, 118, 104, 'cross', 'night', (-24, -8)), (2.6, 110, 102, 'jab', 'storm', (-24, -8)), (2.6, 110, 102, 'kick', 'storm', (-24, -8)), (3.2, 125, 108, 'slam', 'night', (-20, -8))):
        a = g0.copy(); ghost(a, None, x, y, S, p, 1, 5, fl, 1, lk); cells.append(a)
    for k in (0, .2, .45, .7): a = g0.copy(); burst(a, None, 40, 60, 14, 0, k, t=k * 14); burst(a, None, 130, 60, 26, -20, k, t=k * 14, seed=5, n=7, look='storm'); cells.append(a)
    a = g0.copy(); wisps(a, None, [(20, 30), (90, 36), (190, 30)], 3, 3, 1); wisps(a, None, [(20, 60), (90, 66), (190, 60)], 4, 3, 2, 'storm', .1, .7); [puff(a, None, 20 + i * 34, 95, 4 + 2 * (i % 3), i / 6, i * 3, i) for i in range(6)]; cells.append(a); a = g0.copy(); [ghost(a, None, 30 + i * 48, 90, 1.6, 'cross', 1, 4 * i, (-24 - 20 * i, -8), 2, thin=i * .22) for i in range(4)]; cells.append(a)
    o = Image.new('RGB', (3 * 210, 4 * 114)); [o.paste(Image.fromarray(PAL[a]), (i % 3 * 210, i // 3 * 114)) for i, a in enumerate(cells)]; o.resize((1260, 912), 0).save(f'{OUT}/smoke/parts.png')
