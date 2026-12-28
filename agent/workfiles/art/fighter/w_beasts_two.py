# w_beasts_two.py: what the MEND added to the ink (w_beasts_art.py stands px for px): the thin snake of level 1, the mantis's arm that shuts on a crab,
# the tiger that sinks with its catch, the hound in fur, dried plates, dry hairs. foes that back off, that kneel. python3 w_beasts_two.py -> two.png
from w_beasts_art import *
class Wary(Foe):                                     # not struck: it has its claw up and backs off (jab 0, 1 of the game)
    def __init__(s, c, x, y, face, back=0): super().__init__(c, x, y, dir=face); s.back = back; s.t0 = c.t
    def cell(s):
        if s.stunned > 0 or s.grip: return super().cell()
        q = (CRAB('jab')[s.c.t // 7 % 2] if s.c.t // 5 % 4 or not s.back else CRAB('walk')[s.c.t // 4 % 4]); return q.flip() if s.f < 0 else q
def kneel(q, k=1.0, lean=0):                         # the big one goes down on its knees, horn up: its legs go under it, k 0 to 1
    d = round(6 * k); px = {}
    for (x, y), v in q.px.items():
        if y + d <= 0: px[x + round(-(y + 6) * lean * k), y + d] = v
    for x in range(-7, 8): px[x + 1, 0] = 'k'; px.setdefault((x + 1, -1), 'n') if k > .6 and abs(x) > 3 else None
    return Cell(px, q.glow)
def hairs(I, P, W_, seed=1, spread=1.0, c='k', cut=.3):      # dry hairs of one stroke, each by itself: way P (u, v), W_ [(across, from, to, width)]; broken where the brush skipped
    way = smooth(P, step=2); n = len(way); g = random.Random(seed)
    for o, a, b, w in W_:
        i0, i1 = int(a * (n - 1)), max(int(a * (n - 1)) + 2, int(b * (n - 1))); q = []
        for i in range(i0, i1 + 1):
            (x0, y0), (x1, y1) = way[max(0, i - 1)], way[min(n - 1, i + 1)]; l = math.hypot(x1 - x0, y1 - y0) or 1; k = spread * (.5 + .7 * i / n); q.append((way[i][0] - (y1 - y0) / l * o * k, way[i][1] + (x1 - x0) / l * o * k))
        m = len(q); stop = g.uniform(.45, .8) if g.random() < cut * 2 else 2
        for i, (x, y) in enumerate(q):
            u = i / m
            if stop < u < stop + .1: continue
            r = w * (.5 + .5 * min(1, u * 5)) * (1 if u < .55 else 1 - (u - .55) * 1.9) / 2
            for e in (0, .5):
                X, Y = I.at(x, y) if not e or i + 1 >= m else I.at((x + q[i + 1][0]) / 2, (y + q[i + 1][1]) / 2)
                if r < .8: I.dot(X, Y, c)
                else: d = np.hypot(XX - X, YY - Y) <= r * I.k; I.p[d] = NUM[c]
    return I
def eye(I, u, v): X, Y = I.at(u, v); X, Y = round(X), round(Y); [I.dot(X + a * I.f, Y + b, c) for a, b, c in ((-1, 0, 'W'), (0, 0, 'W'), (1, 0, 'k'), (0, 1, 'W'), (1, 1, 'W'))]      # white with a pupil that looks ahead: 3 px, seen at 1x
def thin_head(I, gape=.6):                           # flat, an eye, two needles; no tongue. origin at the neck, looks right
    t = .75 * gape; j = lambda u, v: (u * math.cos(t) - v * math.sin(t), u * math.sin(t) + v * math.cos(t)); u_ = lambda u, v: (u * math.cos(-t * .4) - v * math.sin(-t * .4), u * math.sin(-t * .4) + v * math.cos(-t * .4))
    I.fill([(-3, 0), j(5, 1), j(13, .6, ), (*j(14, 2), C_), j(7, 4.4), (-2, 3.4)]); I.fill([(-5, 2), (-4, -4), u_(3, -6), u_(10, -4.6), u_(17, -2), (*u_(18, .8), C_), u_(9, .6), (0, 2)])
    for u in (12.5, 15.5): I.line_((u_(u, .6)), (u_(u - 1.4, 5.6)))
    eye(I, *u_(6.5, -2.4)); return I
def _line(I, p, q, c='W'): [I.dot(x, y, c) for x, y in dots([I.at(*p), I.at(*q)])]
Ink.line_ = _line
def thin_snake(I, body, turn=0, gape=.6, head=1.0, dry=.0, step=9):       # body (x, y, width) tail to neck: one lean stroke, open diamonds down its back; dry: how much of the tail is only hairs
    I.brush(body, dry=1, split=0, seam='W', seed=6, gap=.1); P = smooth([p[:2] for p in body], step=1.5 / I.k); n = len(P); w = [p[2] for p in body]; L = 0; at = step * .6
    for i in range(1, n - 1):
        L += math.dist(P[i], P[i - 1]) * I.k
        if L < at: continue
        at += step; r = float(np.interp(i / n * (len(w) - 1), range(len(w)), w)) * I.k / 2
        if r < 2.1: continue
        (x0, y0), (x1, y1) = I.at(*P[i - 1]), I.at(*P[i + 1]); l = math.hypot(x1 - x0, y1 - y0) or 1; tx, ty = (x1 - x0) / l, (y1 - y0) / l; X, Y = I.at(*P[i]); h = max(1, min(r - 1.2, 2)); z = h + 1.6
        for a, b in ((z, 0), (-z, 0), (0, h), (0, -h)): I.dot(X + tx * a - ty * b, Y + ty * a + tx * b, 'W')
        if h > 1.5: [I.dot(X + tx * a - ty * b, Y + ty * a + tx * b, 'W') for a, b in ((z / 2, h / 2), (-z / 2, h / 2), (z / 2, -h / 2), (-z / 2, -h / 2))]
    if dry:
        x0, x1 = I.at(*P[0])[0], I.at(*P[int(n * dry)])[0]; I.sweep(x1, x0 - 12 * (1 if x1 > x0 else -1), 5, .8)
    thin_head(I.sub(*body[-1][:2], head, turn), gape); return I
def grasp(I, S, B, E, k=1.0, w=13, seed=1, tip=None):       # the mantis's arm as it shuts: S shoulder, B where the thigh begins, E the knee; k 0 the sickle stands open, 1 folded over what it holds
    I.brush([(*S, w * .75), ((S[0] + B[0]) / 2, (S[1] + B[1]) / 2 + 2, w * .85), (*B, w * .9)], dry=1, split=0, seed=seed); ux, uy = E[0] - B[0], E[1] - B[1]; L = math.hypot(ux, uy); ux, uy = ux / L, uy / L; nx, ny = -uy, ux; q = lambda t, h: (B[0] + ux * L * t + nx * h, B[1] + uy * L * t + ny * h)
    for i, t in enumerate((.2, .34, .48, .62, .76, .88)): h = w * (.62 - .2 * t) + (7.5, 4.5, 8, 4.5, 6.5, 3.5)[i]; I.fill([(*q(t - .05, w * .3), C_), (*q(t + .015, h), C_), (*q(t + .06, w * .3), C_)], 'k', None)      # thorns, long and short in turn, on the inner side
    I.brush([(*q(-.06, 0), w * .8), (*q(.25, -1.5), w * 1.15), (*q(.62, -1), w * .85), (*E, w * .55)], dry=1, split=0, seed=seed + 1); a0 = math.atan2(uy, ux); a = a0 + math.radians(28 + 74 * k); l = L * .68; c, s = math.cos(a), math.sin(a); K = (E[0] + c * l * .55 - s * -5, E[1] + s * l * .55 + c * -5); a2 = a + math.radians(28 + 26 * k); M = (K[0] + math.cos(a2) * l * .52, K[1] + math.sin(a2) * l * .52); a3 = a2 + math.radians(50 + 22 * k); T = (M[0] + math.cos(a3) * l * .5, M[1] + math.sin(a3) * l * .5)
    for t, h in ((.3, 5), (.55, 4), (.8, 4)): x, y = E[0] + (M[0] - E[0]) * t + (3 if t < .8 else 0), E[1] + (M[1] - E[1]) * t; I.fill([(x - c * 2, y - s * 2, C_), (x - s * (h + 3), y + c * (h + 3), C_), (x + c * 2, y + s * 2, C_)], 'k', None)
    I.brush([(*E, w * .62), (*K, w * .6), (*M, w * .42), (*T, 1)], dry=1, split=0, seed=seed + 2); I.brush([(E[0] - ux * 2, E[1] - uy * 2, w * .8), (E[0] + ux * 2, E[1] + uy * 2, w * .7)], dry=1, split=0, seam=None)
    I.line((*q(.02, -2), 1), (*q(.35, -3.4), w * .24), (*q(.85, -2), 1), dry=.7); I.line((E[0] * .7 + K[0] * .3, E[1] * .7 + K[1] * .3, 1), (*K, w * .2), (*M, 1), dry=.8); I.line((*q(.12, 2), 1), (*q(.3, 3), 2), dry=.6); return I
def tiger_low(I, sink=.5, gape=.5, tail=0):          # it goes home: head under its shoulders, legs run into the ink it stands in. origin at the shoulder, ground at 38
    G = 38; I.brush([(-54, -8, 8), (-64, 0, 7), (-71, 12, 6), (-81, 15 + tail, 6), (-88, 6 + tail, 5.4), (-86, -6 + tail, 4)], dry=.85, split=.12, seed=5); [I.line((u, v, 2.6), (u + a, v + b, 2), dry=1) for u, v, a, b in ((-62, -8, -4, 8), (-69, 1, -4, 9), (-77, 10, 0, 9), (-91, 2, 8, 2))]
    for q in ([(-44, 0, 17), (-36, 14, 12), (-33, 26, 9), (-31, G, 12)], [(16, 0, 14), (22, 14, 11), (25, 26, 9), (28, G, 12)]): I.brush(q, dry=1, split=0, seed=3)
    I.fill([(14, -20), (4, -27), (-8, -25), (-20, -17), (-34, -17), (-46, -20), (-57, -12), (-58, 2), (-46, 9), (-26, 10), (-8, 15), (8, 16), (20, 8), (22, -6)])
    I.brush([(-49, -4, 23), (-50, 10, 16), (-57, 22, 10), (-55, G, 14)], dry=1, split=0, seed=3); [I.line(*q, dry=.9) for q in (((-57, -10, 3), (-51, -6, 3.4), (-44, -9, 1)), ((-59, 1, 3), (-51, 4, 3.4), (-43, 1, 1)), ((-58, 12, 2.4), (-52, 14, 3), (-45, 11, 1)))]
    [I.line(*q, dry=.85) for q in (((-2, -25, 3.6), (-5, -14, 3.8), (-1, -4, 1)), ((-12, -21, 3.4), (-16, -10, 4), (-12, 0, 1)), ((-22, -15, 3), (-26, -6, 3.6), (-22, 2, 1)), ((-33, -15, 3), (-36, -7, 3.4), (-32, 0, 1)), ((-16, 11, 3), (-18, 5, 2.6), (-15, 1, 1)), ((-28, 10, 2.8), (-29, 5, 2.2), (-26, 2, 1)))]
    I.brush([(0, -8, 23), (2, 8, 17), (1, 22, 11), (4, G, 15)], dry=1, split=0, seed=6); [I.line(*q, dry=.9) for q in (((-9, -10, 3), (-1, -5, 3.6), (8, -9, 1)), ((-6, 3, 3), (2, 6, 3.4), (10, 2, 1)), ((-4, 14, 2.4), (2, 16, 2.6), (8, 13, 1)))]
    I.fill([(2, -25), (18, -24), (32, -14), (30, 8), (18, 14), (8, 4)], seam=None); tiger_head(I.sub(29, -2, 1.0, 16), gape); y = I.at(0, G)[1]; m = I.p > 0; low = np.clip((YY - (y - 17)) / 17, 0, 1); I.p[m & (noise(XX / 1.5 + 3, YY / 12 + 3, 5) < low * .5 * (1 + sink))] = 0; I.p[YY > y] = 0; return I
def fur(I, Q, L=5, seed=1):                          # short strokes that lie the way the hair does: (u, v, angle)
    g = random.Random(seed)
    for u, v, A in Q: l = L * g.uniform(.6, 1.2); a = math.radians(A + g.uniform(-9, 9)); I.line((u, v, 1), (u + math.cos(a) * l, v + math.sin(a) * l, 1.1), dry=1, split=0)
def hound2(I, ph=0.0, turn=8):                       # a hound in its coat: hanging ear, square muzzle shut on what it brings, a sabre of a tail. origin under its breast on the ground; ph its gait
    s = math.sin(ph); I.brush([(-34, -30, 7), (-45, -35, 6), (-55, -45, 5), (-59, -57, 3.4)], dry=.55, split=.35, hair=1.4); leg = lambda q, d, **k: I.brush([(u + d * (i / (len(q) - 1)) ** 1.4, v, w) for i, (u, v, w) in enumerate(q)], dry=1, split=0, **k)
    leg([(-27, -24, 12), (-23, -14, 7), (-31, -9, 5), (-33, -1, 4.4), (-28, 0, 4)], 7 * s, seed=2); leg([(10, -20, 10), (15, -12, 6), (17, -4, 4.4), (20, 0, 4.4)], -6 * s)
    I.fill([(12, -39), (0, -38), (-14, -36), (-28, -37), (-37, -32), (-37, -21), (-28, -16), (-16, -16), (-6, -11), (4, -9), (13, -13), (18, -26)])
    leg([(-31, -27, 16), (-30, -15, 10), (-40, -10, 5.4), (-43, -1, 5), (-37, 0, 4.6)], -7 * s, seed=2); leg([(5, -24, 14), (5, -12, 8), (4, -4, 5), (8, 0, 5)], 7 * s)
    I.fill([(-2, -37), (10, -47), (23, -50), (31, -39), (22, -21), (9, -15)], seam=None); h = I.sub(26, -43, 1.1, turn)
    h.fill([(-2, 3), (6, 6), (14, 7), (20, 6), (20, 9.6), (12, 11.6), (3, 10), (-5, 7)]); h.fill([(-8, 4), (-8, -5), (-2, -9), (5, -8.6), (8.6, -4.6), (15, -4), (22, -4), (24, -1), (23.4, 5, C_), (17, 6), (10, 4.4), (3, 6), (-3, 4)])
    h.fill([(0, -8), (-5, -9.4), (-9, -5), (-11, 4), (-8, 11), (-4, 10), (-2, 3), (1, -3)]); eye(h, 5.6, -4); h.fill([(16.4, 5, C_), (19, 5, C_), (17.8, 9.4, C_)], 'W', None); h.line((11, -2, 1), (16, -1.6, 1.4), (20, -1.4, 1), dry=1); [h.line_(a, b) for a, b in (((1, -6), (1, -3)), ((1, -3), (-1, 3)), ((-1, 3), (-3, 10)), ((-10, -4), (-12, 4)), ((-12, 4), (-8, 12)))]; h.line((5, 1, 1), (9, 2, 1.6), (12, 5, 1), dry=1)
    fur(I, [(-3, -33, 168), (-11, -31, 172), (-20, -32, 176), (-29, -32, 170), (-6, -26, 165), (-15, -25, 172), (-24, -26, 178), (4, -30, 160), (-10, -19, 170), (-20, -20, 176), (10, -41, 130), (17, -38, 125), (12, -33, 125), (20, -30, 120), (9, -24, 120), (5, -18, 105), (-31, -22, 110), (-35, -26, 120), (-28, -16, 110)], 5, 3); return I
def plates(a, x, y, r, seed=1, k=1.0, sq=2.1, tone='n'):     # ink that has dried: plates with grass in the cracks, their far edge curls up and is pale; k 1 whole, 0 gone
    g = random.Random(seed * 11); th = np.arctan2((YY - y) * sq, XX - x); d = np.hypot(XX - x, (YY - y) * sq); m = d < r * (.6 + .7 * noise(np.cos(th) * 2.2 + 9, np.sin(th) * 2.2 + 9, seed)); n = max(5, round(r * r / 26)); S = [(x + math.cos(A) * R, y + math.sin(A) * R / sq) for A, R in ((g.uniform(0, math.tau), r * 1.2 * g.random() ** .5) for _ in range(n))]
    D = np.stack([np.hypot(XX - u, (YY - v) * sq) for u, v in S]); o = np.sort(D, 0); i = D.argmin(0); far = np.array([math.hypot(u - x, (v - y) * sq) / r for u, v in S])[i]; m &= ((o[1] - o[0]) > 1.7) & (hash_(i, i * 5, seed) > (1 - k) + far * .3 - .12); a[m] = NUM[tone]; e = m & ~np.roll(m, 1, 0); a[e & (hash_(i, i, seed) > .25)] = NUM['b']; e2 = m & ~np.roll(m, -1, 0); a[e2 & (tone == 'n')] = NUM['k']; return m
if __name__ == '__main__':
    q = dict(thin=lambda I: thin_snake(I.pen(0, 0), [(50, 74, 1.6), (66, 84, 3), (84, 87, 5.4), (99, 82, 6.6), (100, 69, 7), (91, 57, 6.8), (94, 45, 6.4), (107, 41, 6), (117, 48, 5.6)], 58, .7, 1.0, .25), arm=lambda I: grasp(I.pen(0, 0), (60, 70), (76, 62), (122, 28)), open_=lambda I: grasp(I.pen(0, 0), (60, 70), (76, 62), (122, 28), 0),
        low=lambda I: tiger_low(I.pen(118, 62, .95)), hound=lambda I: hound2(I.pen(100, 88)), hairs=lambda I: hairs(I.pen(0, 0), [(40, 90), (80, 98), (110, 80), (116, 50), (104, 30)], ((-6, .1, .7, 2), (-3, 0, .95, 3), (0, .06, .8, 1.4), (3, .02, 1, 2.4), (6, .2, .75, 1.2), (9, .3, .9, 1))))
    o = Image.new('RGB', (3 * W * 3, 2 * H * 3), (0, 0, 0)); g0 = nums(Air(3).sc.ground)
    for i, fn in enumerate(q.values()): I = Ink(); fn(I); I.rim(); a = g0.copy(); plates(a, 40, 30, 18, 3); I.stamp(a); o.paste(Image.fromarray(PAL[a]).resize((W * 3, H * 3), 0), (i % 3 * W * 3, i // 3 * H * 3))
    o.save(f'{OUT}/beasts/two.png')
