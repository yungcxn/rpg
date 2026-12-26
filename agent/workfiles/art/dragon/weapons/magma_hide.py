# magma_hide.py: melt on his hide. a: the throat, black scales with gold between, light behind shut teeth. b: Hair, the crest of black strands laid back, gold in the grooves
from magma_melt import *
from red import crv, lay, mass as bodymass
import red
LIGHT = {(1, 1): ((8, 7, 'o'), (9, 7, 's'), (10, 7, 's'), (9, 8, 's'), (10, 8, 'o')), (2, 1): ((9, 7, 's'), (10, 7, 's'), (11, 7, 's'), (12, 7, 'o'), (9, 8, 'o'), (10, 8, 's'), (10, 9, 'o'), (7, 7, 'W'), (8, 7, 'W'), (8, 8, 'W'), (12, 8, 'W')),
         (3, 1): ((10, 7, 's'), (11, 7, 's'), (12, 7, 's'), (13, 7, 's'), (14, 7, 'o'), (10, 8, 's'), (11, 8, 's'), (10, 9, 'o'), (11, 9, 'o'), (12, 9, 'o'), (8, 7, 'W'), (9, 7, 'W'), (9, 8, 'W'), (13, 8, 'W')),
         (1, 0): ((4, 11, 'o'), (5, 11, 's'), (6, 11, 's'), (7, 11, 'o')), (2, 0): ((3, 14, 'o'), (4, 15, 's'), (5, 15, 's'), (6, 15, 's'), (7, 15, 's'), (8, 14, 'o')), (3, 0): ((3, 14, 'o'), (4, 15, 's'), (5, 15, 's'), (6, 15, 's'), (7, 15, 's'), (8, 15, 's'), (9, 15, 's'), (10, 14, 'o'), (4, 14, 'W'), (9, 14, 'W'))}
def mouth(px, q, p):                                # shut: a line of light between the teeth. open: the melt stands in it. streaks at the corners alone
    me, L, t = q.me, q.lv, q.me.c.t; full = me.full
    if q.back: return
    if q.side: x, y = round(p.head[0]), round(p.head[1]) - round(q.h)
    else: x, y = round(getattr(p, 'turn', 0)) - (7 if L == 3 else 6), round(p.head) - round(q.h)
    if not q.grin:
        for i, j, v in LIGHT[L, int(q.side)]: (x + i, y + j) in px and px.__setitem__((x + i, y + j), v if full > .4 else 'r' if v != 'W' else 's')
    else:
        area = [(x + i, y + j) for i in range(5, 15) for j in range(6, 11)] if q.side else [(x + i, y + j) for i in range(3, 12) for j in range((11, 12, 13)[L - 1], (14, 14, 16)[L - 1])]
        for c in area:
            if px.get(c, ' ') in ('kwj' if not q.side else 'kw ') and (not q.side or (c[0] - x < 13 and .5 * (c[0] - x) + 3.4 < c[1] - y + 1.6 and c[1] - y < 9 and (c in px or (c[0], c[1] - 2) in px and (c[0], c[1] + 2) in px))): px[c] = 's' if noise2(c[0], c[1] + t // 5, 2) > .25 else 'o'
    if L > 1:
        for s in ((1,) if q.side else (-1, 1)):
            a, b = (x + (6, 7)[L - 2], y + 9) if q.side else (x + (6 if L == 3 else 5) + (s > 0) * 1 + s * (3, 4)[L - 2], y + (14, 14)[L - 2])
            for i in range((2, 4)[L - 2]): (a, b + i) in px and px.__setitem__((a, b + i), 's' if (i - t // 4) % 4 else 'o')
def scales(px, spots, t, L, heat, seed=0):
    """spots {(x, y): (along, across, depth)}: black scales, no two alike, the gold between them pulses against the way (upward)"""
    for c, (u, v, d) in spots.items():
        if px.get(c, ' ') not in 'rwukosme': continue
        a, b = u / 3.9, v / 4.4; ia, ib = math.floor(a), math.floor(b); E = []
        for i in (-1, 0, 1):
            for j in (-1, 0, 1): m, n = ia + i, ib + j; E.append(math.hypot(m + .5 + .8 * (noise2(m, n, 3 + seed) - .5) + .5 * (n % 2) - a, (n + .5 + .7 * (noise2(m, n, 8 + seed) - .5) - b) * .9))
        E.sort(); gap = E[1] - E[0]; beat = .5 + .5 * math.sin(u * .28 + t * (.13 + .2 * heat)); wide = .10 + .13 * beat + .3 * heat - .10 * d
        px[c] = ('s' if beat + heat * .8 > .3 and d < .8 else 'o') if gap < wide else 'r' if gap < wide + .06 and beat < .5 else 'k' if E[0] > .24 or L == 1 and noise2(ia, ib, 5) > .6 else 'w'
def throat(px, q, p):
    """from the corner of the jaw down the front of the neck to the breast. 1 a patch, 2 half the throat, 3 throat and breast"""
    me, L, t = q.me, q.lv, q.me.c.t; S = {}; heat = me.heat; seen = getattr(me, 'swell', 0.)
    if q.back: return
    if q.side:
        T = p.trunk[-1]; C = crv([(a, b - q.b * .6, r) for a, b, r in p.neck[::-1]] + [(T[0] + 1.5, T[1] + 1, T[2]), (T[0] + 2., T[1] + 5, T[2] * .8)], 9); n = len(C); far = (.72, .84, 1.05)[L - 1]; wide = (2., 1.7, 2.1)[L - 1]
        for c in list(px):
            i, d = min(((i, math.hypot(c[0] - x, c[1] - y)) for i, (x, y, r) in enumerate(C)), key=lambda q: q[1])
            x, y, r = C[i]; x1, y1 = C[min(n - 1, i + 2)][:2]; x0, y0 = C[max(0, i - 2)][:2]; l = math.hypot(x1 - x0, y1 - y0) or 1; v = ((c[0] - x) * -(y1 - y0) + (c[1] - y) * (x1 - x0)) / l * -1; front = v if (y1 > y0) else -v
            u = i / n; edge_ = r * (1 - wide) + 1.8 * (noise2(c[1] // 2, 3, 1) - .5)
            if d < r + (2.2 if i < n - 4 else 3.4) and front > edge_ and u < far + .1 * (noise2(c[0] // 2, 7, 1) - .5): S[c] = (c[1] - fl(T[1]) + 40, c[0] - fl(T[0]) + 40, min(1, max(0, u / far - .5, 1 - (front - edge_) / 3)))
    else:
        y0 = round(p.sh[1]) - 1; h = (12, 13, 18)[L - 1]; w = (3.4, 5.4, 8.5)[L - 1]; lean = getattr(p, 'turn', 0)
        for c in list(px):
            u = (c[1] - y0) / h; b = w * (1 - .55 * max(0, u)) + 1.4 * (noise2(c[1] // 2, c[0] > 0, 4) - .5)
            if -.5 < u < 1 and abs(c[0]) < b and c[1] < (-7, -6, -4)[L - 1]: S[c] = (c[1] - y0, c[0] + 40, min(1, max(0, 1 - (b - abs(c[0])) / 2)))
    scales(px, S, t, L, heat)
class Hair:
    """his mane: strands that run without a break from the brow over the neck to the shoulder and beyond. each a black back and one gold line along its whole length, 2 px at the root, 1 at the end; the gold moves down it. they lie beside each other and never cross.
    throw 0 lies .. 1 flung over his head and forward; rise 0..1 stands up; each strand a beat behind him"""
    ROOT = {1: ((3, 1.5), (4.5, 3.5), (5, 6)), 2: ((2, 0), (3, 2), (4, 5), (5, 8.5)), 3: ((1, -1), (2, 0), (3, 2), (4, 4.5), (4.5, 7.5), (5.5, 11))}      # from the corner of his head: the brow, the nape, behind the jaw
    VIA = {1: ((-1, -25), (1, -20.5), (3, -17)), 2: ((-3, -31), (-.5, -25), (2.5, -20.5), (6.5, -17)), 3: ((-6, -30), (-4, -25.8), (-1.5, -21.8), (1.5, -18), (5.5, -15.2), (9.5, -13))}
    END = {1: ((-8, -17.5), (-3.5, -13.5), (1.5, -10.5)), 2: ((-14, -18), (-9, -11.5), (-3, -11), (3.5, -7.5)), 3: ((-21, -15), (-17, -8.5), (-10, -4.5), (-4.5, -7.5), (1.5, -2), (7, -4.5))}
    FRONT = {1: ((-6, 13, 1.), (6, 15, 1.), (-3, 9, 1.)), 2: ((-8, 21, 1.2), (8, 19, 1.2), (-6, 16, 1.), (6, 23, 1.), (-3.5, 10, 1.)), 3: ((-12, 23, 1.3), (12, 26, 1.3), (-9.5, 30, 1.3), (9.5, 23, 1.3), (-7, 19, 1.2), (7, 28, 1.2), (-4, 12, 1.1), (4, 11, 1.1))}
    off = 0.; turn_ = 200                                      # five swells of gold in so many frames: arms (120 frames) loop
    def __init__(s, c, me): s.c, s.me, s.T, s.dir, s.throw, s.rise, s.lag = c, me, {}, None, 0., 0., .5; me.over.append(lambda m: s.px() if m.dir in ('right', 'left') else {}); me.part('crest', lambda px, q, p: px.update(s.px()))
    def strands(s):                                 # i, root, length of a part, width, the way of each of its six parts (0 ahead, 90 up, 180 back)
        me = s.me; L = me.level; full = .35 + .65 * me.full; n = 6; sway = lambda i, j: 3.5 * math.sin(me.i * math.tau / 60 + i * 1.3 - j * .6)
        if me.p is None or hasattr(me.p, 'trunk') != (me.dir in ('right', 'left')): me.cell()
        p = me.p
        if me.dir in ('right', 'left'):
            T = p.trunk[-1]; dx, dy = T[0] - 3, T[1] + (18.5, 18.5, 17)[L - 1]
            for i, ((a, b), v, e) in enumerate(zip(s.ROOT[L], s.VIA[L], s.END[L])):
                P0 = (p.head[0] + a, p.head[1] + b); P1 = ((P0[0] + v[0] + dx) / 2 - 1, (P0[1] + v[1] + dy) / 2 - 1); P2 = (v[0] + dx, v[1] + dy); P3 = (e[0] + dx * .8, e[1] + dy * .6); W = [P0, P1, P2, *[(lerp(P2[0], P3[0], k), lerp(P2[1], P3[1], k) - 1.6 * math.sin(k * math.pi)) for k in (.36, .7, 1.)]]
                seg = sum(math.dist(x, y) for x, y in zip(W, W[1:])) / (n - 1) * full; way = []
                for j, (x, y) in enumerate(zip(W, W[1:])): r = math.degrees(math.atan2(x[1] - y[1], y[0] - x[0])) % 360; r = r - 360 if r > 300 else r; ahead = 74 - 13 * i - j * (31 - 2 * i); r -= 46 * s.rise * (1 - abs(s.throw)) * (1 - .1 * j); way.append(lerp(r, ahead, s.throw) + sway(i, j))
                yield i, P0, seg * (1 - .12 * max(0, s.throw)), (1.1, 1.25, 1.35)[L - 1] + .25 * (i % 2) + .6 * abs(s.throw), way
        else:
            y, tx, up = p.head, getattr(p, 'turn', 0), me.dir == 'up'
            for i, (x, ln, r) in enumerate(s.FRONT[L]):
                g = 1 if x > 0 else -1 if x < 0 else (-1, 1)[i % 2]; A = [270 + g * (24 - 5 * j) for j in range(5)] if up else [90 - g * (30 + 4 * abs(x)), 90 - g * 128, 90 - g * 160, 90 - g * 174, 90 - g * 182]
                yield i, (x * (.8 if up else .62) + tx, y + (5 if up else 4) + abs(x) * (.2 if up else .3)), ln * full / (n - 1), r, [a - g * 40 * s.rise * (j / 4) * -1 + sway(i, j) for j, a in enumerate(A)]
    def step(s):
        me = s.me
        if me.dir != s.dir: s.T.clear(); s.dir = me.dir
        for i, (rx, ry), seg, r, way in list(s.strands()):
            n = 6; x, y = me.x + me.f * rx, ry - me.m['lift']; T = s.T.get(i); pts = [(x, y)]
            for d in way: d = math.radians(d); x += me.f * math.cos(d) * seg; y -= math.sin(d) * seg; pts.append((x, y))
            if T is None: s.T[i] = [[*q, 0., 0.] for q in pts]; continue
            for j, (q, w) in enumerate(zip(T, pts)):
                if j == 0: q[:2] = w; continue
                k = s.lag * (1 - .09 * j); q[2] = q[2] * .55 + (w[0] - q[0]) * k * .6; q[3] = q[3] * .55 + (w[1] - q[1]) * k * .6; q[0] += q[2]; q[1] = min(q[1] + q[3], .5)
            for j in range(1, n):
                u, q = T[j - 1], T[j]; dx, dy = q[0] - u[0], q[1] - u[1]; d = math.hypot(dx, dy) or 1; m = max(.7, min(1.12, d / seg)) * seg / d; q[0], q[1] = u[0] + dx * m, u[1] + dy * m
        if me.i % (40, 11, 6)[me.level - 1] == 0 and getattr(me, 'wet', 1) and s.T and me.dir != 'up' and me.full > .3: q = s.T[(me.i * 7 // 5) % len(s.T)][-1]; q[1] < -3 and me.drip.add(q[0], me.y + 1, -q[1], (.8, 1., 1.2)[me.level - 1], 0, 0, -.1, 1)
    def horns(s):                                   # they stand out of it
        q = {}; lay(q, bodymass([(x, y, r) for x, y, r in s.me.p.horn], 'ssu')); return q
    def tips(s): return [(q[-1][0], q[-1][1]) for q in s.T.values()]
    def px(s):
        me, t, L = s.me, s.c.t, s.me.level; f = me.f if me.dir in ('left', 'right') else 1; body, line, hem, own = {}, {}, {}, {}
        for i, root, seg, r, _ in sorted(s.strands(), key=lambda q: -q[0] % 2):
            T = s.T.get(i)
            if not T: continue
            ox, oy = root[0] - f * (T[0][0] - me.x), root[1] - me.m['lift'] - T[0][1]; C = crv([(f * (q[0] - me.x) + ox * (1 - j / 5), q[1] + me.m['lift'] + oy * (1 - j / 5), 1) for j, q in enumerate(T)], 8); n = len(C); far = 0.
            for j, (x, y, _) in enumerate(C):
                k = j / (n - 1); w = r * (1 - k ** 2.2 * .75); a, b = C[max(0, j - 2)], C[min(n - 1, j + 2)]; dx, dy = b[0] - a[0], b[1] - a[1]; l = math.hypot(dx, dy) or 1; nx, ny = dy / l * -1, dx / l; far += math.dist(C[j - 1][:2], (x, y)) if j else 0
                if (ny < 0 if abs(ny) > .35 else (nx < 0) == (me.dir in ('right', 'left') and s.throw < .5)): nx, ny = -nx, -ny      # the lit side: below, and toward his breast where it hangs
                X, Y = x - nx * .6, y - ny * .6
                for a in range(-2, 3):
                    for b in range(-2, 3):
                        if math.hypot(a, b) <= w: body[fl(X) + a, fl(Y) + b] = 'k'
                beat = (far - t * 17 * 5 / s.turn_ - s.off + i * 5.3) % 17; v = 's' if beat < 9 + 6 * me.heat and (k < .9 or me.heat > .5) else 'o' if k < .86 or beat < 12 else 'r'
                near_ = lambda q: any(own.get((q[0] + a, q[1] + b), i) != i for a in (-1, 0, 1) for b in (-1, 0, 1)); c = (fl(x + nx * .7), fl(y + ny * .7))
                if near_(c) and k < .6: continue             # where two still lie on each other only one shows: they part farther down
                line[c] = v; own[c] = i
                q = (fl(x + nx * 1.6), fl(y + ny * 1.6))
                if k < .34 + .1 * me.heat + .3 * abs(s.throw) and not near_(q): line[q] = v; own[q] = i; hem.setdefault((fl(x + nx * 2.6), fl(y + ny * 2.6)), 'k')
                else: hem.setdefault(q, 'w')
        o = {**hem, **body, **line}
        if me.dir in ('right', 'left'): hide = s.face(); o = {c: v for c, v in o.items() if c not in hide}; o.update(s.horns())
        return o
    def face(s): p = s.me.p; x, y = round(p.head[0]), round(p.head[1]); return {(x + a, y + b) for a in range(5, 19) for b in range(1, 13)}
