# draw.py: the crocodile from a spine, a hinge and two jaw angles -> cells.txt (letters only); then scene.py
from pen import *
def rot(o, a, pts):
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); return [(o[0] + x * c - y * s, o[1] + x * s + y * c) for x, y in pts]
def curve(pts, n=10):
    P, out = [pts[0]] + list(pts) + [pts[-1]], []
    for i in range(1, len(P) - 2):
        for k in range(n):
            t = k / n
            out.append(tuple(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
                             for a, b, c, d in zip(P[i - 1], P[i], P[i + 1], P[i + 2])))
    return out + [tuple(pts[-1])]
def limb(p, pts, tone):       # tone(nx, ny, i) -> letter; nx ny: -1..1 off the middle line, i along it 0..1
    c = curve(pts); best = {}
    for i, (x, y, r) in enumerate(c):
        r = max(r, .8)
        for yy in range(int(y - r) - 1, int(y + r) + 2):
            for xx in range(int(x - r) - 1, int(x + r) + 2):
                dx, dy = (xx + .5 - x) / r, (yy + .5 - y) / r; d = dx * dx + dy * dy
                if d <= 1 and d < best.get((xx, yy), (2,))[0]: best[xx, yy] = (d, dx, dy, i / len(c))
    for q, (_, dx, dy, i) in best.items(): p.g[q] = tone(dx, dy, i)
    return c
def flank(nx, ny, i): return 'b' if ny < -.62 and i > .3 else 'n' if ny < .3 else 'w' if ny < .52 or i < .3 else 's' if ny < .86 else 'u'
def above(nx, ny, i): v = nx * .6 + ny * .8; return 'b' if v < -.55 else 'n' if v < .45 else 'w'
def near(nx, ny, i): v = nx + ny * .5; return 'b' if v < -.7 else 'n'
def far(nx, ny, i): return 'w'
def plates(p, spots, c='w'):
    for x, y in spots:
        x, y = round(x), round(y); p.row(x, y - 2, c); p.row(x - 1, y - 1, c * 3); p.row(x - 1, y, c * 4)
def foot(p, x, y, tone, d=1):
    c = 'w' if tone is far else 'n'
    x, y = round(x), round(y); p.row(x - 2 if d > 0 else x - 4, y - 1, c * 6); p.row(x - 2 if d > 0 else x - 4, y, c * 6)
    if tone is not far: p.row(x + 3 if d > 0 else x - 5, y, 's'); p.row(x + 2 if d > 0 else x - 4, y, 's')
def head(p, o, up, low, red=True, blink=False, tongue=0):
    # o the hinge; up, low the jaws' angles (minus lifts)
    if low - up > 6 and red:
        L = min(17, 9 + (low - up) * .1)
        p.poly('r', o, *rot(o, up, [(L, -1)]), *rot(o, (up + low) / 2, [(L * .82, 0)]), *rot(o, low, [(L, 1)]))
        p.poly('w', o, *rot(o, up, [(8, 0)]), *rot(o, low, [(8, 0)]))
    else: p.poly('w', o, *rot(o, up, [(27, .2)]), *rot(o, low, [(26, .4)]))       # no grass between the jaws
    P = lambda c, a, *q: p.poly(c, *rot(o, a, q))
    P('s', low, (-6, 0), (27, 0), (27, 2), (25, 3.6), (5, 4.6), (-4, 4)); P('u', low, (0, 3), (25, 2.4), (25, 3.8), (5, 4.8), (-3, 4.4))
    P('n', up, (-7, 3), (-6, -5), (-3, -7), (0, -7), (1, -10), (5, -10), (7, -6.4), (15, -3.6), (20, -3.6), (21, -5.6), (25, -5.6), (27.4, -3.4), (27.4, .2), (-2, .4))
    P('b', up, (1, -10), (4.6, -10), (5, -8.6), (1.6, -8)); P('b', up, (7, -6.4), (15, -3.8), (20, -3.6), (20, -2.2), (14, -2.2), (7, -4.6)); P('b', up, (21, -5.8), (25, -5.8), (25, -4.4), (21, -4.2))
    P('w', up, (3, -1.6), (27.4, -1.4), (27.4, .3), (3, .3))
    a = rot(o, up, [(3.4, -7.4)])[0]; q = (math.floor(a[0]), math.floor(a[1]))
    if not blink: p.px(q[0], q[1], 'o'); p.px(q[0] + 1, q[1], 'k')
    else: p.px(q[0], q[1], 'k'); p.px(q[0] + 1, q[1], 'k')
    if tongue:          # hangs over the lower lip
        a = rot(o, low, [(17, 1)])[0]; X, Y = math.floor(a[0]), math.floor(a[1])
        for k in range(tongue): p.row(X + (k > 4), Y + k, 'rrrw' if k < tongue - 1 else ' rr')
    gap = low - up
    for x in (10, 16, 22):     # upper teeth stand over the lip
        if gap < 14: a = rot(o, up, [(x + .5, .6)])[0]; X, Y = math.floor(a[0]), math.floor(a[1]); p.row(X, Y, 'WWW'); p.row(X, Y + 1, 'WW')
        else: P('W', up, (x, -.6), (x + 3.4, -.6), (x + 2, 4.4))
    if gap >= 14:
        for x in (13, 19, 24): P('W', low, (x - .5, .6), (x + 3, .6), (x + 1.6, -4))
def clean(p, keep='sWok'):
    for _ in range(2):
        for q, c in list(p.g.items()):
            if c in keep: continue
            N = [p.g.get((q[0] + a, q[1] + b)) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))]
            if c not in N:
                M = [m for m in N if m and m not in 'Wok']
                if M: p.g[q] = max(set(M), key=M.count)
out = {}
def keep(name, p, ax, ay): clean(p); out[name] = (p, ax, ay)
X0, Y0 = 60, 60    # the anchor on the pen: middle of the body, feet row
def side(name, spine, hinge, up=0, low=0, feet=((-16, 0), (-10, -1), (4, 0), (9, -1)), blink=False, pl=None, tongue=0):
    # spine: tail tip to neck, off the anchor; feet near hind, far hind, near fore, far fore
    p = Pen(130, 80); S = [(X0 + x, Y0 + y, r) for x, y, r in spine]; c = curve(S); H = (X0 + hinge[0], Y0 + hinge[1])
    def at(x):  # height of the spine under a hip
        return min(c[len(c) // 3:], key=lambda q: abs(q[0] - X0 - x))
    for (fx, fy), hip, t in ((feet[1], feet[1][0] * .7 - 4, far), (feet[3], feet[3][0] * .8, far)):
        h = at(hip); limb(p, [(h[0], h[1] + 1, 2.6), ((h[0] + X0 + fx) / 2 + 1, (h[1] + Y0 + fy) / 2 + 2, 2.2), (X0 + fx, Y0 + fy - 2, 1.8)], t); foot(p, X0 + fx, Y0 + fy, t)
    limb(p, S, flank)
    for i in (pl or (.2, .3, .4, .5, .6, .7, .8)):
        x, y, r = c[int(i * (len(c) - 1))]; plates(p, [(x, y - r + .6)])
    head(p, H, up, low, blink=blink, tongue=tongue)
    for (fx, fy), hip, t in ((feet[0], feet[0][0] * .8, near), (feet[2], feet[2][0] - 1, near)):
        h = at(hip); limb(p, [(h[0], h[1] + 1, 3.1), ((h[0] + X0 + fx) / 2 - 1, (h[1] + Y0 + fy) / 2 + 2, 2.4), (X0 + fx, Y0 + fy - 2, 1.8)], t); foot(p, X0 + fx, Y0 + fy, t)
    keep(name, p, X0, Y0)
def mix(a, b, t): return [tuple(u + (v - u) * t for u, v in zip(p, q)) for p, q in zip(a, b)]
# spines: tip, tail, tail root, hip, belly, chest, neck
REST = [(-33, -14, 1), (-28, -10, 1.8), (-21, -8, 2.9), (-13, -8.5, 4.2), (-4, -9, 4.9), (5, -8.5, 4.4), (11, -8, 4)]
WIDE = [(-35, -3, 1), (-28, -3, 1.8), (-21, -6, 3), (-13, -9, 4.4), (-4, -11, 5), (4, -14, 4.7), (9, -16, 4.2)]
SLAM = [(-25, -34, 1), (-30, -28, 1.8), (-28, -20, 2.9), (-19, -15, 4.2), (-8, -13, 5), (3, -9, 4.7), (9, -7, 4)]
LUNGE = [(-46, -5, 1), (-38, -6, 1.6), (-28, -8, 2.6), (-17, -10, 3.9), (-5, -11, 4.5), (6, -11, 4.2), (14, -10, 3.8)]
def poses():
    side('rest1', REST, (9, -6)); 
    side('rest2', [(x, y - (1 if i > 2 else 0), r + (.4 if 2 < i < 6 else 0)) for i, (x, y, r) in enumerate(REST)], (9, -6))
    side('rest3', mix(REST, [(-31, -17, 1), (-29, -11, 1.8)] + REST[2:], 1), (9, -6), blink=True)
    for k, t in enumerate((.2, .5, .8, 1), 1):   # the clock: crack, half, more, wide
        side(f'gape{k}', mix(REST, WIDE, t), (9 - 2 * t, -6 - 8 * t), -52 * t, 14 * t, feet=((-16, 0), (-10, -1), (4 - t, 0), (9 - t, -1)))
    side('wide2', WIDE, (7, -14.5), -56, 16, feet=((-16, 0), (-10, -1), (3, 0), (8, -1)))
    side('snap1', mix(WIDE, LUNGE, .7), (15, -11), -26, 12, feet=((-20, 0), (-13, -1), (8, 0), (14, -1)))
    side('snap2', LUNGE, (17, -7), 2, 2, feet=((-22, 0), (-15, -1), (9, 0), (15, -1)))
    side('snap3', mix(LUNGE, REST, .5), (12, -5), 3, 3, feet=((-19, 0), (-12, -1), (6, 0), (11, -1)))
    side('slam1', SLAM, (6, -5), 7, 2, feet=((-17, 0), (-11, -1), (3, 0), (9, -1)), blink=True)
    side('slam2', mix(SLAM, REST, .3), (6, -4), 2, 0, feet=((-17, 0), (-11, -1), (3, 0), (9, -1)), blink=True)
    side('slam3', mix(SLAM, REST, .7), (7, -5), 0, 0)
TIRED = [(-36, -3, 1), (-29, -4, 1.8), (-21, -6, 2.9), (-13, -7, 4.3), (-4, -7, 5), (5, -6.6, 4.5), (11, -6, 4)]
def tired():       # each gape lower than the last, the belly on the ground, at the end the tongue out
    low = ((-19, 0), (-10, -1), (5, 0), (10, -1))
    side('low1', mix(REST, TIRED, .4), (9, -5), -9, 3); side('low2', mix(REST, TIRED, .6), (8, -6), -19, 6); side('low3', mix(REST, TIRED, .6), (8, -6.6), -27, 8)
    side('limp0', TIRED, (9, -4), 0, 0, feet=low, tongue=4, blink=True); side('limp1', TIRED, (9, -4.4), -7, 1, feet=low, tongue=6); side('limp2', TIRED, (9, -4.8), -11.5, 2, feet=low, tongue=7)
    side('sway1', [(x, y - (2.5 if i > 3 else .5), r) for i, (x, y, r) in enumerate(TIRED)], (10, -7), -5, 5, feet=low, tongue=8, blink=True)
    side('sway2', [(x + (2 if i > 3 else 0), y + .6 * (i > 3), r) for i, (x, y, r) in enumerate(TIRED)], (11, -3.8), 2, 3, feet=low, tongue=5, blink=True)
def rolled(name, turn, spine, hinge, gape=9):       # turned about its own length, belly towards us: 0 on its feet, 180 on its back
    p = Pen(150, 90); c = curve([(X0 + x, Y0 + y, r) for x, y, r in spine])
    def tone(nx, ny, i):
        a = math.degrees(math.asin(max(-1, min(1, ny)))); d = abs((a + turn - 90 + 180) % 360 - 180)
        if d < 58 and i > .16: return 'w' if ny > .8 else 'u' if ny > .52 else 's'
        if d < 72 and i > .16: return 'w'
        return 'b' if ny < -.62 and i > .3 else 'n' if ny < .5 else 'w'
    L = []
    for x, m in ((-12, 135), (7, 135), (-14, 42), (5, 42)):
        a = math.radians(m - turn); hy = min(c[len(c) // 3:], key=lambda q: abs(q[0] - X0 - x)); s, k = math.sin(a), math.cos(a); y = hy[1] + hy[2] * .7 * s; v = 9 * (s + .45 * k)
        out_ = 3 if x > 0 else -4; pts = [(hy[0], y, 2.8), (hy[0] + out_, y + v * .6, 2.3), (hy[0] + out_ * 1.8, min(Y0 + 2, y + v), 1.8)]; L.append((k > .05, pts, far if m > 90 and turn < 120 else near))
    def legs(front):
        for f, pts, t in L:
            if f == front: limb(p, pts, t); x, y, _ = pts[-1]; p.row(round(x) - 1, round(y) + (1 if pts[-1][1] > pts[0][1] else -2), 'sns')
    legs(False); limb(p, [(X0 + x, Y0 + y, r) for x, y, r in spine], tone)
    if 60 < turn < 160:
        for x in (-9, -3, 3): q = min(c, key=lambda v: abs(v[0] - X0 - x)); y = round(q[1] - q[2] * math.sin(math.radians(turn - 90)) * .8); [p.row(X0 + x, y + j, 'u') for j in (-1, 0, 1)]
    o = (X0 + hinge[0], Y0 + hinge[1]); q = Pen(150, 90); C, S = math.cos(math.radians(turn)), math.sin(math.radians(turn)); head(q, (60, 60), -gape, 2, blink=True); q.g = {(x - 60, y - 60): e for (x, y), e in q.g.items()}
    ys = [y for _, y in q.g]; k = max(.3, abs(C)) * (1 if C >= 0 else -1); h = 3.3 * S; off = 5.4 * S * (1 if C >= 0 else -1)
    def chin():      # the underside of the jaw, tapering to the nose
        for x in range(-5, 28):
            w = h * (1.25 - .45 * max(0, x) / 27 + (.2 if x > 21 else 0)) * {27: .45, 26: .75, -5: .6}.get(x, 1)
            for j in range(-6, 7):
                if abs(j + .5) <= w: p.g[round(o[0]) + x, round(o[1] + off * .55) + j] = 'u' if j > w * .4 or (j == -1 and 3 < x < 20 and S > .9) else 's'
        if S > .8:
            for x in (9, 15, 21):
                for t in (-1, 1): y = round(o[1] + off * .55) + (-5 if t < 0 else 4); p.row(round(o[0]) + x, y, 'WW')
    def skull():
        n = max(2, round((max(ys) - min(ys)) * abs(k)))
        for x in range(-8, 30):
            col = [q.g.get((x, y)) for y in range(min(ys), max(ys) + 1)]
            for j in range(n):
                e = col[int((j + .5) * len(col) / n)]; y = (min(ys) * abs(k) + j) * (1 if C >= 0 else -1) - off * .6
                if e: p.g[round(o[0]) + x, round(o[1] + y)] = e
    skull(); h > 1 and chin()
    legs(True); keep(name, p, X0, Y0)
def topple():
    up = [(-36, -3, 1), (-29, -5, 1.8), (-21, -7, 2.9), (-13, -8, 4.4), (-4, -8, 5.2), (5, -8, 4.7), (11, -7, 4)]; back = [(-35, -1, 1), (-29, -4, 1.8), (-21, -5, 3), (-12, -8, 5), (-2, -9, 6.2), (8, -8, 5.4), (14, -6, 4)]
    for n, a in enumerate((26, 54, 84, 116, 150), 1): u = a / 180; rolled(f'roll{n}', a, [(x, y - 4 * math.sin(math.pi * u), r) for x, y, r in mix(up, back, u)], (11 + 2 * u, -6 - 4 * math.sin(math.pi * u)))
def bowed(name, spine, hinge, legs, up=2, low=2, smear=None, pl=(.25, .35, .45, .55, .65, .75, .85), blink=False):
    # seen more from above: trunk and tail in one bend, the head as from the side. legs: hip, knee, foot off the anchor
    p = Pen(150, 90); o = lambda q: (X0 + q[0], Y0 + q[1])
    for kind, a, b, f in legs:
        if kind is far: limb(p, [o(a) + (2.6,), o(b) + (2.2,), o(f) + (1.8,)], far); foot(p, X0 + f[0], Y0 + f[1] + 2, far, -1 if f[0] < a[0] else 1)
    if smear: p.poly(smear[0], *[o(q) for q in smear[1:]])
    c = limb(p, [o((x, y)) + (r,) for x, y, r in spine], above)
    for i in pl:
        k = int(i * (len(c) - 1)); x, y, r = c[k]
        if r > 2: plates(p, [(x, y)])
    head(p, o(hinge), up, low, blink=blink)
    for kind, a, b, f in legs:
        if kind is near: limb(p, [o(a) + (3,), o(b) + (2.4,), o(f) + (1.8,)], near); foot(p, X0 + f[0], Y0 + f[1] + 2, near, -1 if f[0] < a[0] else 1)
    keep(name, p, X0, Y0)
def tail():
    F1, N1 = (far, (8, -13), (10, -7), (13, -4)), (near, (3, -11), (4, -5), (6, -2))
    # the tell: the trunk bends away, the tail stands cocked behind the back
    bowed('cock1', [(-20, -36, 1), (-26, -31, 1.8), (-27, -23, 3), (-21, -15, 4.3), (-9, -11, 5), (3, -11, 4.6), (9, -9, 4)], (8, -7),
          (F1, (far, (-14, -14), (-10, -7), (-8, -4)), N1, (near, (-19, -12), (-21, -6), (-19, -2))))
    bowed('cock2', [(-6, -45, 1), (-16, -43, 1.8), (-25, -36, 3), (-25, -24, 4.2), (-15, -14, 5), (0, -11, 4.7), (8, -9, 4)], (7, -7),
          (F1, (far, (-16, -14), (-11, -7), (-9, -4)), N1, (near, (-22, -16), (-24, -8), (-21, -2))))
    # the whip: the fore feet stay, the whole hind body swings round them towards us: hips, hind legs, tail
    ff, nf = (far, (8, -13), (12, -8), (14, -4)), (near, (4, -11), (5, -6), (7, -3)); neck = [(1, -10, 5), (9, -10.5, 4.2)]
    legs = lambda x, y: ((far, (x - 2, y - 2), (x - 8, y - 6), (x - 13, y - 4)), (near, (x - 1, y + 1), (x - 7, y + 4), (x - 10, y + 8)))
    bowed('whip1', [(-50, -20, 1), (-43, -11, 1.8), (-32, -5, 2.9), (-20, -5, 4.3), (-9, -8, 5.2)] + neck, (9, -9), (ff, nf) + legs(-19, -5))
    bowed('whip2', [(-46, 10, 1), (-38, 15, 1.8), (-26, 14, 2.9), (-15, 4, 4.4), (-8, -4, 5.3)] + neck, (9, -10), (ff, nf) + legs(-15, 1), smear=('b', (-54, -8), (-50, 6), (-38, 18), (-46, 17), (-55, 6)))
    bowed('whip3', [(56, 5, 1), (40, 13, 1.9), (20, 16, 2.9), (0, 14, 3.9), (-11, 7, 4.7), (-9, -3, 5.3)] + neck, (9, -10.5), (ff, nf) + legs(-14, 3), smear=('b', (54, 7), (40, 18), (18, 22), (-6, 20), (18, 18), (38, 12)))
    bowed('whip4', [(46, -3, 1), (42, 6, 1.8), (26, 13, 2.8), (4, 14, 3.9), (-10, 8, 4.7), (-9, -3, 5.3)] + neck, (9, -10.5), (ff, nf) + legs(-14, 3))
    bowed('whip5', [(16, 20, 1), (6, 21, 1.8), (-6, 17, 2.9), (-14, 8, 4.4), (-10, -3, 5.3)] + neck, (9, -10), (ff, nf) + legs(-15, 2))
    bowed('whip6', [(-28, 14, 1), (-32, 8, 1.8), (-28, 1, 2.9), (-18, -4, 4.4), (-8, -8, 5.1)] + neck, (9, -8), (ff, nf) + legs(-18, -4))
def upturned(name, o, up, low, p):       # a head on its back: the same head, mirrored on the hinge
    q = Pen(150, 90); head(q, o, up, low, blink=True)
    for (x, y), c in q.g.items(): p.g[x, int(2 * o[1]) - 1 - y] = c
def belly():
    def pale(nx, ny, i): return 'n' if ny < -.8 or i < .1 else 's' if ny < .4 else 'u' if ny < .55 else 'w' if ny < .75 else 'n'
    def lie(name, dy, up, low, fore, hind):
        p = Pen(150, 90); o = lambda x, y, r=None: (X0 + x, Y0 + y) + ((r,) if r else ())
        limb(p, [o(13, -10 + dy, 2.4), o(12, -17 + dy, 2), o(16, -20 + dy, 1.6)], far)      # far fore leg, over the back
        limb(p, [o(-35, -1, 1), o(-29, -4, 1.8), o(-21, -4, 3), o(-12, -8 + dy, 5), o(-2, -9 + dy, 6.8), o(8, -8 + dy, 5.6), o(15, -5, 4)], pale)
        for x in (-9, -3, 3): p.row(X0 + x, Y0 + round(-9 + dy), 'u'); p.row(X0 + x, Y0 + round(-8 + dy), 'u'); p.row(X0 + x, Y0 + round(-7 + dy), 'u')
        upturned(name, o(14, -5), up, low, p)
        for pts in (fore, hind):
            limb(p, [o(*q) for q in pts], near); x, y, _ = pts[-1]; p.row(X0 + round(x) - 1, Y0 + round(y) + 1, 'sns')
        keep(name, p, X0, Y0)
    roll = Pen(150, 90)
    lie('belly1', -5, -20, 14, [(6, -13, 3), (4, -20, 2.4), (9, -24, 1.8)], [(-13, -12, 3), (-19, -17, 2.4), (-24, -15, 1.8)])
    lie('belly0', 0, -5, 10, [(7, -9, 2.8), (9, -16, 2.3), (11, -20, 1.8)], [(-13, -8, 2.8), (-18, -12, 2.4), (-22, -13, 1.8)])
    lie('belly2', 1, -4, 26, [(7, -7, 2.8), (3, -13, 2.3), (-3, -12, 1.8)], [(-13, -5, 2.8), (-17, -1, 2.4), (-22, 0, 1.8)])
    lie('belly3', 0, -4, 19, [(7, -8, 2.8), (5, -14, 2.3), (0, -15, 1.8)], [(-13, -6, 2.8), (-17, -2, 2.4), (-22, 0, 1.8)])
    lie('belly4', -1, -4, 22, [(7, -9, 2.8), (6, -15, 2.3), (1, -17, 1.8)], [(-13, -7, 2.8), (-17, -2, 2.4), (-22, 0, 1.8)])
def front():       # from above and before it: flat on the ground, the legs out to the sides
    def base(p, d=0):
        o = lambda x, y: (X0 + x, Y0 + y)
        for m in (1, -1):
            t = near if m < 0 else (lambda nx, ny, i: 'n' if nx + ny < .5 else 'w')
            for (ax, ay), (bx, by), (cx, cy) in (((5, -33), (11, -36), (14, -31)), ((5, -23), (12, -23), (15, -16))):
                limb(p, [o(m * ax, ay) + (2.6,), o(m * bx, by) + (2.3,), o(m * cx, cy) + (1.9,)], t)
                x, y = X0 + m * cx, Y0 + cy; p.row(x - 2, y + 1, 'nnnnn' if m < 0 else 'nnwww'); p.row(x - 2, y + 2, 'snsns')
        c = limb(p, [o(4 + d, -53) + (1,), o(10, -51) + (1.7,), o(9, -44) + (2.7,), o(3, -38) + (4.2,), o(0, -32) + (6.4 + abs(d) * .3,), o(0, -26) + (6.6,), o(0, -21) + (5.6,)], above)
        for i in (.24, .38, .5, .62, .74): plates(p, [c[int(i * (len(c) - 1))][:2]])
    def shut(name, d=0, blink=False):
        p = Pen(130, 90); base(p, d); q = lambda c, *a: p.poly(c, *[(X0 + x + .5, Y0 + y) for x, y in a])
        q('n', (-7, -24), (7, -24), (7.5, -18), (5, -13), (4, -9), (5.5, -7), (5.5, -2), (-5.5, -2), (-5.5, -7), (-4, -9), (-5, -13), (-7.5, -18))
        q('w', (3, -24), (7, -24), (7.5, -18), (5, -13), (4, -9), (5.5, -7), (5.5, -2), (3, -2), (3, -6), (1.6, -9), (2.4, -14), (4.4, -18))
        q('b', (-2.6, -13), (-.6, -13), (-.6, -8), (-2.6, -8)); q('b', (-5, -7), (-1, -7), (-1.6, -5), (-5, -5))
        for y in (-13, -10): p.row(X0 - 6, Y0 + y, 'WW'); p.row(X0 + 5, Y0 + y, 'WW')
        for m in (-1, 1): x = X0 + m * 7; p.row(x - 2 + (m < 0), Y0 - 24, 'bbb'); p.row(x - 2, Y0 - 23, 'nbbbn'); p.row(x - 2, Y0 - 22, 'nkkkn' if blink else 'nnokn' if m < 0 else 'nkonn'); p.row(x - 2, Y0 - 21, 'nnnnn')
        p.row(X0 - 3, Y0 - 5, 'k'); p.row(X0 + 3, Y0 - 5, 'k'); p.row(X0 - 5, Y0 - 2, 'wwwwwwwwwww'); p.row(X0 - 5, Y0 - 1, 'sWWsssssWWu'); p.row(X0 - 4, Y0, 'sWsssssWu')
        keep(name, p, X0, Y0)
    def wide(name, t):    # t 0..1: the upper jaw stands up between the eyes and shortens, the lower lies in front
        p = Pen(130, 90); base(p); T = -20 - 14 * t; q = lambda c, *a: p.poly(c, *[(X0 + x + .5, Y0 + y) for x, y in a])
        q('n', (-7.5, -18), (-7.5, -25), (-5, -28), (5, -28), (7.5, -25), (7.5, -18)); q('b', (-7.5, -21), (-7.5, -25), (-5, -28), (-4, -28), (-5.5, -21))
        q('s', (-6.5, -19), (6.5, -19), (6, -10), (4.4, -2), (3, .8), (-3, .8), (-4.4, -2), (-6, -10)); q('u', (6.5, -19), (6, -10), (4.4, -2), (3, .8), (0, .8), (3, -3), (4.4, -10), (4.6, -19))
        q('r', (-4.4, -19), (4.4, -19), (4, -10), (2.4, -2.6), (-2.4, -2.6), (-4, -10))
        q('k', (-6.4, -18), (-6, (T - 19) / 2), (-5.4, T + 1), (-3.4, T - 1), (3.4, T - 1), (5.4, T + 1), (6, (T - 19) / 2), (6.4, -18)); q('n', (-5.4, -18), (-5, (T - 18) / 2), (-4.4, T + 1), (-3.2, T), (3.2, T), (4.4, T + 1), (5, (T - 18) / 2), (5.4, -18)); q('r', (-3.6, -18), (-3.2, T + 6), (-2, T + 4), (2, T + 4), (3.2, T + 6), (3.6, -18)); q('b', (-3.2, T), (1, T), (1, T + 2), (-4, T + 2))
        q('w', (-3.6, -21), (3.6, -21), (3.6, -15.6), (2, -14.4), (-2, -14.4), (-3.6, -15.6))
        for m in (-1, 1):
            for y in (-12, -7): a = X0 + m * (5 if y < -8 else 4); p.row(a, Y0 + y, 'W'); p.row(a, Y0 + y - 1, 'W'); p.row(a - (m > 0), Y0 + y + 1, 'WW')
            if t > .5: a = X0 + m * 3; p.row(a - (m < 0), Y0 - 25, 'WW'); p.row(a, Y0 - 24, 'W'); p.row(a, Y0 - 23, 'W')
            x = X0 + m * 8; p.row(x - 2 + (m < 0), Y0 - 28, 'bbb'); p.row(x - 2, Y0 - 27, 'nbbbn'); p.row(x - 2, Y0 - 26, 'nnokn' if m < 0 else 'nkonn'); p.row(x - 2, Y0 - 25, 'nnnnn')
        p.row(X0 - 2, Y0 + round(T) + 2, 'k'); p.row(X0 + 2, Y0 + round(T) + 2, 'k')
        keep(name, p, X0, Y0)
    shut('down1'); shut('down2', 1); shut('down3', 0, True); wide('dgape1', .3); wide('dgape2', .7); wide('dgape3', 1)
def hold():
    global head; h = head
    head = lambda *a, **k: h(*a, red=False, **k)
    side('bite', mix(REST, WIDE, .3), (9, -8), -26, 10); side('drag', mix(REST, SLAM, .25), (8, -7), -20, 12, feet=((-19, 0), (-7, -1), (6, 0), (12, -1)))
    side('drag2', mix(REST, SLAM, .1), (8, -7), -20, 12, feet=((-13, 0), (-13, -1), (1, 0), (7, -1)))
    head = h
if __name__ == '__main__':
    poses()
    tired(); topple(); tail(); belly(); front(); hold()
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cells.txt'), 'w') as f:
        for name, (p, ax, ay) in out.items():
            x0, x1 = min(x for x, _ in p.g), max(x for x, _ in p.g); y0, y1 = min(y for _, y in p.g), max(y for _, y in p.g)
            f.write(f'cell {name} at {ax - x0} {ay - y0}\n' + '\n'.join(''.join(p.g.get((x, y), '.') for x in range(x0, x1 + 1)) for y in range(y0, y1 + 1)) + '\n\n')
    print(len(out), 'cells')
