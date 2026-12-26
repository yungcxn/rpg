# black_lie.py: the breath and what lies after it, round 4, step L. Wash: a low black surf out of his mouth, its lip rolls and licks up, hind end torn; swept round him (sweep) or straight (shot). Lie: a burnt patch with four to six tongues that lick one way
from black_fire import *
SQ = .55                                            # the ground is seen this flat
class Wash:
    """at the ground below his jaws. sweep: a0 a1 degrees (0 ahead, + toward us), r0 r1 px from there. shot: a0 None, r1 long, r0 half width. n frames of way, held, then it tears in 9; hit(x, y): frame its lip comes there or None"""
    def __init__(s, me, L, a0, a1, r0, r1, n, held=2, high=0):
        s.me, s.c, s.L, s.a0, s.a1, s.r0, s.r1, s.n, s.held, s.t0, s.f = me, me.c, L, a0, a1, r0, r1, n, held, me.c.t, me.f; s.high = high or 6 + 1.5 * L; s.x, s.y = me.x + 25 * me.f, me.y - 1; s.seed = 3 + (a1 or 1) % 7; s.many = 15 if a0 is not None else 13; s.pour = False
        x1 = r1 + 14; y1 = fl((r1 + 8) * SQ) if a0 is not None else r0 + 4; s.X, s.Y = np.meshgrid(np.arange(-14, x1), np.arange(-y1, y1 + 1)); s.c.each.append(s.draw)
        if a0 is None: s.along = s.X.astype(float); s.over = s.Y / SQ / (r0 / SQ); s.R = s.along
        else: s.R = np.hypot(s.X, s.Y / SQ); s.A = np.degrees(np.arctan2(s.Y / SQ, s.X)); s.way = 1 if a1 > a0 else -1; s.over = (s.R - (r0 + r1) / 2) / ((r1 - r0) / 2)
    def at_(s, k): return EASE['both'](min(1, max(0, k / s.n))) * .4 + .6 * min(1, max(0, k / s.n))
    def when(s, u): return next((k for k in range(1, s.n + 1) if s.at_(k) >= u), s.n)
    def reach(s, x, y):                             # what the lip has to go to a px of the ground, 0..1, None: beside it
        u, v = (x - s.x) * s.f, (y - s.y) / SQ
        if s.a0 is None: return max(0, u / s.r1) if -6 < u < s.r1 and abs(v) < s.r0 / SQ + 5 else None
        r, a = math.hypot(u, v), math.degrees(math.atan2(v, u)); q = (a - s.a0) / (s.a1 - s.a0); return q if -.04 <= q <= 1.04 and s.r0 - 7 < r < s.r1 + 3 else None
    def draw(s, sc, t):
        k = t - s.t0 + 1; out = max(0, (k - s.n - s.held) / 10)
        if s.pour and not out: s.x, s.y = s.me.x + 25 * s.me.f, s.me.y - 1
        if out >= 1: return
        p = s.at_(k); X, Y, R = s.X, s.Y, s.R; sweep = s.a0 is not None
        if sweep: b = (p * (s.a1 - s.a0) + s.a0 - s.A) * s.way * np.radians(1) * np.clip(R, 12, 46); rag = 9 * (nz(R * .16 + s.seed, R * 0 + k * .5) - .5); long = 38 + 22 * p; flow = nz(R * .20 + 5, b * .045 + 9); fold = nz(R * .24 + s.seed, b * .06 + k * .2)
        else: b = p * s.r1 - s.along; rag = 12 * (nz(Y * .30 + s.seed, Y * 0 + k * .4) - .5) - 9 * s.over ** 2; long = s.r1 * 1.25; flow = nz(Y * .34 + 5, s.along * .05 - k * .12 + 9); fold = nz(Y * .33 + s.seed, s.along * .06 - k * .2)
        b = b + rag; edge = np.abs(s.over) + .7 * (nz(X * .13 + k * .1, Y * .22 + s.seed) - .5); far = np.clip(b / long, 0, 1); on = (b > 0) & (b < long) & (edge < 1) & (flow > .12 + .52 * far ** 1.2 + .75 * out) & (R > 4) & (X > -3)
        curl = nz(X * .17 + s.seed + k * .2, Y * .30 - k * .15); lip = np.exp(-np.clip(b - 2, 0, 99) / 7.) * np.clip(b / 2.5, .3, 1); H = on * (1.4 + s.high * .55 * lip * (.35 + 1.5 * curl) + 6 * np.clip(curl - .55, 0, 1)) * (1 - .8 * out); o = {}; own = {}
        for j in range(H.shape[0]):
            y = int(Y[j, 0])
            for i in np.nonzero(on[j])[0].tolist():
                x = int(X[j, i]); bb = b[j, i]; c = 'n' if .47 < fold[j, i] < .58 else 'k'
                for m in range(int(H[j, i]) + 1): q = x + fl(m * m * .035), y - m; o[q] = c if m < 3 or c == 'k' else 'k'; own[q] = bb
        crumbs(o, 8); edge_ = {}
        for (x, y) in o:
            if (x, y - 1) not in o and own[x, y] < 10 and soft(x * .5, y * .5 + k, 4) > .30: edge_[x, y] = 'W'
            elif (x, y - 1) not in o and own[x, y] < 26 and soft(x * .6, y, 7) > .55: edge_[x, y] = 'b'
        o.update(edge_); f = s.f; X0, Y0 = fl(s.x), fl(s.y); px = {(X0 + x * f, Y0 + y): v for (x, y), v in o.items()}
        ROW = [Sheet(), Sheet(), Sheet()]            # the fire on it: each tongue stands where the lip went, shoots up as it comes, leans the way it goes, and is torn off its foot after it
        for i in range(s.many):
            u = (i + .5) / s.many; d = ((.80, .22, .52)[i % 3] + .16 * (rnd(i, s.seed) - .5)); age = k - s.when(u); age = (age + i * 3) % 8 if s.pour and age > 0 and not out else age + (i * 3 % 5) * bool(s.pour and out) - (s.n + s.held if s.pour and out else 0)
            if age < 0 or age > 7: continue
            z = (.75, 1.2, 1.12, 1., .82, .6, .38, .2)[int(age)]; ln = s.high * (2.5, 1.7, 2.1)[i % 3] * (.85 + .35 * rnd(i, 5)) * z; wd = s.high * (.50, .40, .46)[i % 3] * min(1, .35 + .75 * z)
            if sweep: a = math.radians(lerp(s.a0, s.a1, u)); q_ = lerp(s.r0 + 4, s.r1 - 5, d); x, y = math.cos(a) * q_, math.sin(a) * q_ * SQ; gx, gy = -math.sin(a) * s.way + .75 * math.cos(a), (math.cos(a) * s.way + .75 * math.sin(a)) * SQ
            else: x, y = u * s.r1 - 4, (d - .5) * 1.7 * s.r0; gx, gy = 1.25, 0
            w = math.degrees(math.atan2(gy * .8 - .78, gx * f)); plume(ROW[0 if y < -5 else 1 if y < 6 else 2], X0 + x * f, Y0 + y - 1, wd, ln, k * 2, i * 1.9, lo=.03, tear=max(0, (age - 5) * .2), bend=16 * (1 if gx * f > 0 else -1), wave=22, way=w)
        if k <= s.n + s.held:
            jx, jy, up = s.me.at('jaws'); jx -= 3 * f; jy -= up; r = max(9, s.r0 + 4) if sweep else 10; a = math.radians(p * (s.a1 - s.a0) + s.a0) if sweep else 0; x, y = X0 + math.cos(a) * r * f, Y0 + math.sin(a) * r * SQ - 2; m = max(5, int(math.hypot(x - jx, y - jy) / 1.5))
            q2 = Sheet()
            for i in range(m + 1): u = i / m; q2.ball(lerp(jx, x, u), lerp(jy, y, u ** 1.3), 1.5 + (3.6 if sweep else 5) * u, 1, .5)
            px.update({p_: 'k' if v == 'W' else v for p_, v in folds(q2.black(t, 'W', .34), t * 2).items()})
        G = {(x, y + 1): 'g' for x, y in px if (x, y + 1) not in px and noise2(x, y, 5) > .3}; sc.flat(Cell(G), 0, 0); zy = s.y + (s.r1 * SQ * .35 if sweep else 1); lay(sc, px, s.y - s.r1 * SQ * .55 if sweep else s.y - 9, .4, True)
        for i, q in enumerate(ROW): lay(sc, cut(folds(q.black(k + i * 7, 'W', .30), k * 2), 5), (s.y + (-11, 2, 14)[i] if sweep else s.y + (-6, 0, 5)[i]), .6, True)
class Lie:
    """black fire that lies: rx half its patch, fw the side its tongues lick to; born after wait frames; up 0..1 they stand straight and grow (the heavy held); pull as in Pool; end(): it burns down"""
    def __init__(s, c, x, y, rx, L, fw=1, wait=0): s.c, s.x, s.y, s.rx, s.L, s.fw, s.t0, s.pull, s.up, s.on, s.stop, s.point, s.seed = c, x, y, rx, L, fw, c.t + wait, 0., 0., True, None, (x, y - 9), int(x * 3 + y) % 31; c.each.append(s.draw)
    def end(s): s.stop = s.c.t if s.stop is None else s.stop
    def draw(s, sc, t):
        T = t - s.t0; out = 0 if s.stop is None else (t - s.stop) / 22
        if not s.on or T < 0 or out >= 1: return
        g = min(1, (T + 1) / 7) ** .6; rx, ry = s.rx * (1 + .15 * s.up), s.rx * .40; o = {}; keep = g * (1 - .35 * s.pull) * (1 - out)
        for a in range(-fl(rx) - 3, fl(rx) + 4):
            for b in range(-fl(ry) - 2, fl(ry) + 3):
                e = math.hypot(a / rx, b / ry) + (soft(a * .45, b * .8, s.seed) - .5) * .75
                if e < 1.0 * keep: o[a, b] = 'k' if e < .55 * keep and soft(a * .5, b, 9) > .3 else 'n' if e < .8 * keep else 'g'
        sc.flat(Cell(o), fl(s.x), fl(s.y)); n = (4, 4, 6)[s.L - 1]; q = [Sheet(), Sheet()]; fw = s.fw; HI = (.95, .55, 1.25, .7, .42, .8)
        for i in range(n):
            a = (-.72, -.30, .12, .55, .84, -.05)[i] * rx; b = (.1, .75, -.6, .35, -.2, .9)[i] * ry; grow = min(1, max(0, T - 2 - i * 1.5) / 7); gone = min(1, max(0, out * 1.7 - i * 2 % 5 * .14)); grow *= 1 - .3 * gone
            if grow <= .22 or gone >= .97: continue
            ln = (13 + 2.5 * s.L) * HI[(i + s.seed) % 6] * grow * (1 + .15 * math.sin(T * (.17, .23, .13)[i % 3] + i * 2)) * (1 + 1.5 * s.up); wd = (3. + .3 * s.L) * (.7 + .4 * HI[(i + s.seed) % 6]) * min(1, .4 + grow) * (1 + .3 * s.up) * (1 - .75 * gone); way = -90 + fw * 30 * (1 - s.up); sh = q[b > 0]
            plume(sh, s.x + a, s.y + b, wd, ln, T * 1.1, i * 1.7 + s.seed, lo=.8 * gone, bend=fw * 20 * (1 - .8 * s.up), wave=24, way=way)
            if i % 2 == 0 and not out: u = (T * (.034, .043, .027)[i % 3] + i * .37) % 1; v = math.radians(way + fw * 26 * (1 - s.up)); d = ln * (.85 + .7 * u); flame(sh, s.x + a + math.cos(v) * d, s.y + b + math.sin(v) * d, math.degrees(v), 6 * (1 - u) ** .5 * grow, 1.7 * (1 - u) ** .6, .3, 20 * fw, 20, i)
        for sh, z, y in ((q[0], -.4, s.y - ry * .5), (q[1], .6, s.y + ry * .5)): lay(sc, cut(pulled(folds(sh.black(T, 'W', .5), T), *s.point, s.pull, s.seed), 4), y, z, True)
