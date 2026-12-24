"""flashover.py: his mane is heavy black smoke that falls over him, and it is fuel: on a blow the fire runs through it from the skull to the last lobe.
level 2 (smoke2): lobes on three lines (PATH: out seen from the front, out from the side, fwd, up, radius). level 3 (smoke3): torn strands (STRAND) off the nape that stand clear of the wing and
fall behind it. each part of the smoke is where he was some frames ago (live), so it hangs back, whips and settles by itself. cloud() draws it: ink with a wine underside, or folded flame.
st = (creep 0..143, frames since it caught or -1, speed 0..4, the ember 0..14 or below 0 how far it is swollen, lag ..)."""
from scene import *
import numpy as np
import skulls
from drake import cr, screen
FORM = {2: Form(1.7, head=2), 3: Form(2.2, head=3)}
LAG = (0, 1, 2, 4, 6)                                # frames a fifth of the line hangs behind
PATH = [[(0, 0, 0, 0, 2.6), (1, 0, -3, 2, 4.4), (3, 0, -9, 27, 5.2), (8, 1, -19, 31, 3.6), (16, 1, -30, 34, .5)],
            [(2, 0, -2, 0, 2.4), (8, 0, -8, 26, 5), (17, 1, -17, 27, 4.4), (25, 1, -27, 28, 2.8), (31, 1, -35, 25, .5)],
            [(-1, 0, -1, 0, 2.2), (-7, 0, -8, 26, 4.4), (-13, 2, -16, 27, 3.8), (-19, 2, -24, 23, 2.4), (-24, 2, -32, 15, .5)]]
MANY = 5
FAT = (1.16, .84, 1.02)
def soft01(t): t = max(0, min(1, t)); return t * t * (3 - 2 * t)
def cloud(groups, warm=1, fat=1, W=200, H=150, ox=100, oy=110, hand=1, fine=2.2):
    """groups, far to near: (discs [(x, y, r, flat)], near, age, glow): age None smoke, else frames it has burnt; -> letters, nearness. each group is worked out in its own box of px"""
    Y, X = np.mgrid[0:H, 0:W].astype(np.float32); X -= ox; Y -= oy; col = np.full((H, W), '', '<U1'); dep = np.full((H, W), -1e9, np.float32); fire = np.zeros((H, W), bool); fold = fire.copy(); heat = np.zeros((H, W), np.float32); B = [W, H, 0, 0]
    for ds, near, age, glow in groups:
        q = np.array(ds, np.float32); x, y, r, f = q.T[:, :, None, None]; r_ = q[:, 2] + 1; ry = r_ / np.minimum(q[:, 3], 1)
        x0, x1, y0, y1 = max(0, int((q[:, 0] - r_).min()) + ox - 1), min(W, int((q[:, 0] + r_).max()) + ox + 2), max(0, int((q[:, 1] - ry).min()) + oy - 1), min(H, int((q[:, 1] + ry).max()) + oy + 2)
        if x0 >= x1 or y0 >= y1: continue
        w = np.s_[y0:y1, x0:x1]; Xw, Yw = X[y0, x0:x1], Y[y0:y1, x0]; C, D, T, I, G = (m[w] for m in (col, dep, fold, fire, heat))
        def sd(a=0, b=0): dx = Xw + np.float32(a) - x[:, 0]; dy = (Yw + np.float32(b) - y[:, 0]) * f[:, 0]; return (r - np.sqrt(dx[:, None, :] ** 2 + dy[:, :, None] ** 2)).max(0)
        d = sd() - (0 if age in (None, 'ember') else max(0, age - 10) * .42 * fat); on = d > 0      # it dies from its rim inward
        if not on.any(): continue
        B = [min(B[0], x0), min(B[1], y0), max(B[2], x1), max(B[3], y1)]
        if age == 'ember': C[on] = 'r'; C[d > .7] = 'o'; C[d > 1.3] = 's'; I[on] = False
        elif age is None:
            big = q[:, 2].max(); sh = (2.9 if big > 4 else 2.4) * fat ** 1.5; low = sd(sh * .5 * hand, sh); rim = on & (d > .9) & (low <= .55); C[on] = 'k'; C[rim & (big > fine)] = 'w'
            if glow: C[rim] = 'r'; C[rim & (low < (-.2, -.2, -.2, .2)[glow - 1]) & (glow > 1)] = 'o'; C[rim & (low < -1.2) & (glow > 3)] = 's'
            I[on] = False
        else:
            hot = 1.25 if age < 2 else 1 if age < 9 else 1 - (age - 9) / 11; hot *= warm; e = sd() / 5.8 / fat * hot; G[on] = np.maximum(G, e)[on]; low = sd(1.3, 2.6 * fat); m = on & (d > .9) & (low <= .4); T[on] = False; T[m] = True; I[on] = True
        D[on] = near
    if B[0] >= B[2]: return {}
    w = np.s_[max(0, B[1] - 1):B[3] + 1, max(0, B[0] - 1):B[2] + 1]; col, dep, fire, fold, heat = (m[w] for m in (col, dep, fire, fold, heat)); ox -= w[1].start; oy -= w[0].start
    if fire.any():
        h = heat - fold * .42; col[fire] = 'w'; col[fire & (h > .07)] = 'r'; col[fire & (h > .30)] = 'o'; col[fire & (h > .52)] = 's'; col[fire & (h > .92)] = 'W'
    f = np.pad(col != '', 1); edge = (f[1:-1, :-2] | f[1:-1, 2:] | f[:-2, 1:-1] | f[2:, 1:-1]) & ~f[1:-1, 1:-1]; col[edge] = 'k'
    n = np.pad(dep, 1, constant_values=-1e9); dep[edge] = np.max([n[1:-1, :-2], n[1:-1, 2:], n[:-2, 1:-1], n[2:, 1:-1]], 0)[edge]
    if fine < 2: f = np.pad(col != '', 1); n = np.pad(dep, 1); hole = f[1:-1, :-2] & f[1:-1, 2:] & f[:-2, 1:-1] & f[2:, 1:-1] & (col == ''); col[hole] = 'k'; dep[hole] = n[1:-1, :-2][hole]
    ys, xs = np.nonzero(col != ''); return dict(zip(zip((xs - ox).tolist(), (ys - oy).tolist()), zip(col[ys, xs].tolist(), dep[ys, xs].tolist())))
def flame(x, y, r, id, t, way, tall=1.0):            # a lobe that burns: its ball and a bent tongue that licks up and away
    w = math.sin(t * .5 + id * 2.1); L = r * (2.1 + .4 * math.sin(t * .5 + id * 2.3)) * tall; out = [(x, y, r, 1)]
    for j in range(1, 14): u = j / 14; out.append((x + way * L * .55 * u * u + w * 1.6 * math.sin(u * 3), y - L * u, r * (1 - u) ** 1.05 * .9 + .3, 1))
    return out
# level 3: torn strands off the nape, each drawn three times as px round his feet (seen from the front, the side facing right, from behind) and one radius a place
K3 = .87                                             # his size at 3 the drawing was made at
STRAND = [dict(f=((0, -20), (5, -25.5), (13, -31), (21, -35), (27, -34.5), (33, -36.5)), h=((0, -20), (4, -30), (9, -41), (13, -52), (18, -62), (27, -70)), s=((8, -25), (0, -27), (-9, -28.5), (-17, -33.5), (-25, -35.5), (-32.5, -33)), b=((0, -29), (-6, -31.5), (-14, -34.5), (-21, -36), (-27, -36), (-33, -39)), r=(2, 2, 2.3, 2.5, 1.9, .5)),
          dict(f=((0, -20), (6, -25), (15, -30.5), (24, -32), (28.5, -28), (30, -24), (34, -21)), h=((0, -20), (6, -27), (16, -38), (25, -47), (33, -54), (40, -60), (50, -62)), s=((8, -25), (-1, -27), (-10, -28.5), (-20, -32.5), (-26.5, -29), (-29.5, -23), (-33, -20)), b=((0, -29), (-7, -31), (-16, -34), (-25, -32.5), (-29, -28), (-30, -23), (-34, -20)), r=(2, 2, 2.2, 2.6, 2.3, 1.7, .5)),
          dict(f=((0, -20), (6, -25), (15, -30.5), (24, -32), (28.5, -26), (29, -17), (29.5, -11), (32, -6)), h=((0, -20), (6, -25), (17, -32), (28, -37), (36, -39), (43, -40), (49, -42), (56, -47)), s=((8, -25), (-1, -27), (-10, -28.5), (-20, -32.5), (-26, -28), (-28.5, -18), (-29, -10), (-32, -4)), b=((0, -29), (-7, -31), (-16, -34), (-25, -32.5), (-29.5, -26), (-30, -16), (-30, -9), (-32, -4)), r=(2, 2, 2.2, 2.4, 2.1, 1.6, 1.2, .5)),
          dict(f=((0, -20), (-5, -25.5), (-12, -29.5), (-19, -33), (-25, -36.5)), h=((0, -20), (-6, -30), (-13, -42), (-22, -54), (-33, -64)), s=((8, -25), (0, -27), (-7, -28.5), (-14, -32.5), (-19, -37.5)), b=((0, -29), (6, -31.5), (13, -34), (20, -36), (26, -39)), r=(2, 2, 2.2, 1.8, .5)),
          dict(f=((0, -20), (-6, -25), (-15, -30), (-22, -30), (-26, -26)), h=((0, -20), (-7, -26), (-19, -35), (-34, -40), (-50, -48)), s=((8, -25), (0, -27), (-9, -29), (-17, -32), (-24, -30)), b=((0, -29), (6, -32), (15, -34), (22, -33), (26, -28)), r=(2, 2.1, 2.3, 2, .5))]
def strands(F, st):
    """-> per strand its places root to end: x, y, radius, nearness, the way it runs, how far along"""
    creep, burn, fast, glow, lag = state(st); k = F.k / K3; q = F.q; run = fast / 4; out = []; cs = math.cos(math.radians(F.yaw)); wf, wb = (1 - q) * (cs > 0), (1 - q) * (cs <= 0); roll = creep / 72 * math.tau; hand = max(-1, min(1, math.sin(math.radians(F.yaw)) * 1.4 + 1 - q))
    swell = -glow / 4 if glow < 0 else 0
    sunk = F.hip - V(0, F.f['trunk'][0][1] + 3 + F.f['c'] * q, F.f['trunk'][0][2] + 1) + V(0, F.P.chest[1] * .5, F.P.chest[2]) * F.k; nape = F.neckline[6, :3]
    for s, L in enumerate(STRAND):
        if s == 4 and not swell: continue
        n = len(L['r']); P3 = []
        for j, (a, b, c, r) in enumerate(zip(L['f'], L['s'], L['b'], L['r'])):
            if swell: h = L['h'][j]; a = a[0] + (h[0] - a[0]) * swell, a[1] + (h[1] - a[1]) * swell; r *= (1 if s < 4 else swell) * (1 + .8 * swell)
            u = j / (n - 1); fwd = b[0] if q > .02 or j else 0; p = V(a[0] * wf - c[0] * wb, fwd, (1 - a[1] + .25 * fwd) * wf + (1 - b[1]) * q + (1 - c[1] - .25 * fwd) * wb) * k
            if j == 0: shift = nape - p; p = nape
            else: w = min(.8, max(0, j - 2) * .4); t = F.T(p); t = (t + p + shift) * .5 if j == 1 else t; p = t * (1 - w) + (p + sunk) * w
            if run: p = p * (1 - run * u) + V(p[0] / k * (.5 + .4 * wb) + (s - 1.5) * 3 * u * (1 - q), b[0] * 1.1 - 5 * u, 28 + (9, 1, -9, 14, 0)[s] * u - 6 * u * u + 2.4 * math.sin(roll * 3 - u * 6 + s * 2) * u) * k * run * u
            P3.append((p[0], p[1], max(p[2], r), r * k))
        A = cr(P3, 25); T = []
        for i, p in enumerate(A):
            u = i / 24; e = u * 4; m = min(3, int(e)); dx, dy, dw = (g + (h - g) * (e - m) for g, h in zip(lag[m], lag[m + 1])); x, y, near = screen(p[:3], F.yaw + dw); T.append([x + dx * .55, y + dy, p[3] * (soft01(abs(x) / (17 * k)) if cs < 0 and .1 < q < .97 and u > .4 and p[2] < 26 * k else 1), near + dy, 0, 0, u])
        for i, t in enumerate(T): a, b = T[max(0, i - 1)], T[min(24, i + 1)]; m = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; t[4:6] = (b[0] - a[0]) / m, (b[1] - a[1]) / m
        out.append([(x - ty * w, y + tx * w, r, near, tx, ty, u) for x, y, r, near, tx, ty, u in T for w in (math.sin(roll * 2 - u * 7 + s * 2.1) * max(0, u - .35) * 2.8 * k * hand,)])
    return out
def torn(T, s, creep, k):                            # smoke: the strand with lumps that roll down it, and teeth on its upper edge that slide along and close
    side = -1 if T[12][4] > 0 else 1; ds = []
    for a, b in zip(T, T[1:] + T[-1:]):
        if min(a[2], b[2]) < .4: continue      # turning past his back what would hang before him is gone
        x, y, r, _, tx, ty, u = a; w = 1 + .2 * math.sin(u * 15 - creep / 72 * math.tau * 2 + s * 2) * min(1, u * 3) * (u < .95); n = max(1, math.ceil(math.dist(a[:2], b[:2]) / max(1, r))); ds += [(x + (b[0] - x) * j / n, y + (b[1] - y) * j / n, max(.55, r * w), 1) for j in range(n)]
    for j in range(2):
        u = .34 + .56 * ((creep / 72 + j) / 2 % 1); grow = math.sin(math.pi * (u - .34) / .56) ** .7; x, y, r, _, tx, ty, _ = T[round(u * 24)]; nx, ny = ty * side, -tx * side
        ds += [(x + nx * (r * .5 + l * .55) + tx * l * (.75 + l * .03), y + ny * (r * .5 + l * .55) + ty * l * (.75 + l * .03), max(.5, r * .62 * (1 - l / (7.5 * k))), 1) for l in np.arange(0, 6.5 * grow * k, .9)]
    return ds
def smoke3(F, st, k):
    """his smoke at level 3, and the fire in it: each fifth of a strand has its own time since the front passed; over it, standing long, one ember that creeps down inside a strand"""
    creep, burn, fast, glow, lag = state(st); T = strands(F, st); k = F.k / K3; out = []; hot = []
    for s, t in enumerate(T):
        if burn >= 0: t = [(x, y, r * (1 if a < 0 else 1 - (.4 if glow >= 0 else .15) * min(1, a / 6) if a < 18 else (low := .6 if glow >= 0 else 1) + (1 - low) * soft01((a - 18) / 55)), *z) for x, y, r, *z in t for a in (burn - z[-1] * 8,)]
        out.append((torn(t, s, creep, k), t[12][3], None, 0))
        for i in range(0, 24, 4) if 0 <= burn < 27 else ():
            a = burn - i / 24 * 8
            q = [p for p in T[s][i:i + 5] if p[2] > .4]
            if 0 <= a < 18 and len(q) > 2:
                up = (1.7 if i < 16 else 2) * k; x, y, r, near, tx, *_ = q[2]; w = (1.35 + .4 * math.sin(min(1, a / 12) * math.pi)) * (1 if glow >= 0 else .8)
                hot.append(([(x_, y_, r_ * w + .5, 1) for x_, y_, r_, *_ in q] + flame(x + tx * 2, y, r * w + .4, s + i // 4, burn, max(-1, min(1, tx * 1.5)), up), near, a, 0))
        if 0 < glow < 15 and s == 2 - (glow > 7): g = (glow - 1) % 7; q = t[7 + g:10 + g]; out.append(([(x + (e[0] - x) * j / 3, y + (e[1] - y) * j / 3, (.6, 1.1, 1.6, 1.9, 1.6, 1.1, .6)[g] * k, 1) for (x, y, *_), e in zip(q, q[1:]) for j in range(3)], t[12][3] + 1, 'ember', g))
    return out + hot
def state(st): return st if st else (0, -1, 0, 0, ((0, 0, 0),) * 5)
def smoke2(F, st, k):                                # level 2: lobes on a line, every line ends in a torn tongue; on a blow the tongues catch at once, a glow runs along the rest
    creep, burn, fast, glow, lag = state(st); groups = []; q = F.q; run = fast / 4; sunk = F.hip - V(0, F.f['trunk'][0][1] + 3 + F.f['c'] * F.q, F.f['trunk'][0][2] + 1) + V(0, F.P.chest[1] * .5, F.P.chest[2]) * F.k; back = max(0, -math.cos(math.radians(F.yaw))); nape = F.neckline[6, :3]; lit = 0 <= burn < 15
    for s, line in enumerate(PATH):
        P3 = []; n = len(line)
        for j, (of, os_, fwd, up, r) in enumerate(line):
            u = j / (n - 1); o = of * (1 - q) * (1 - .3 * back * (j > 2)) + os_ * q; c = F.T((o * k, fwd * k, up * k)) if up > 9 or j > 2 else nape + F.D((o * k, fwd * k, up * k))
            if j > 2: w = min(.8, (j - 2) * .4) * .6; c = c * (1 - w) + (V(o * k, fwd * k, up * k) + sunk) * w      # behind the hip a nose down would lift it like a scorpion's tail
            if run: c = c * (1 - run * u) + (V(o * .6, fwd * 1.08 - 4 * u, 27 + (5, 1, -6)[s] * u - 5 * u + 3 * math.sin(creep / 48 * math.tau * 2 + u * 7 + s * 2)) * k) * run * u; r *= 1 - .5 * u * run
            P3.append((*c, r))
        A = cr(P3, 41); ph = creep % 48 / 48; lobes = []
        def at(u): a = u * 40; i = min(39, int(a)); p = A[i] + (A[i + 1] - A[i]) * (a - i); L = u * 4; e = min(3, int(L)); dx, dy, dw = (m + (n_ - m) * (L - e) for m, n_ in zip(lag[e], lag[e + 1])); x, y, near = screen(p[:3], F.yaw + dw); return i, p, x + dx, y + dy, near + dy, dw
        for j in range(MANY + 1):
            u = (j - 1 + ph) / MANY; id = (j + s - creep // 48) % 3
            if not 0 <= u <= .66: continue
            _, p, x, y, near, _ = at(u); r = max(.5, p[3] * k * (1 + (FAT[id] - 1) * .7)) * soft01(u * 6 + .45); a = int(burn - u * 8); g = (2, 3, 4, 4, 3, 3, 3, 2, 2, 2, 1, 1)[a] if burn >= 0 and 0 <= a < 12 else 0
            lobes.append((u, x, y, r, near + 16 * back * (u < .4), g, 1 + .9 * soft01(1 - p[2] / (5 * k)), id))
        T = []; roll = creep / 48 * math.tau          # a torn end: one bent taper with a wave that runs out along it, and the scrap that comes off it
        for j in range(15):
            u = .5 + j / 28; i, p, x, y, near, dw = at(u); t = A[min(40, i + 1)] - A[max(0, i - 1)]
            x0, y0, _ = screen(p[:3], F.yaw + dw); way = screen(p[:3] + t[:3], F.yaw + dw); w = math.sin(roll - u * 9 + s * 2) * (u - .45) * 5.5 * k; tx, ty = way[0] - x0, way[1] - y0; m = math.hypot(tx, ty) or 1; T.append((x - ty / m * w, y + tx / m * w, max(.55, p[3] * k), 1, near, tx / m, ty / m))
        e = T[-1]; ph2 = (creep / 48 + s / 3) % 1; ds = []
        for a, b in zip(T, T[1:] + T[-1:]): n = max(1, math.ceil(math.dist(a[:2], b[:2]) / max(.9 if run else 2.1, a[2] * 1.5))); ds += [(a[0] + (b[0] - a[0]) * j / n, a[1] + (b[1] - a[1]) * j / n, a[2], 1) for j in range(n)]
        groups.append((ds, T[7][4] - 1, None, 0, .7))
        if lit: groups += [([(x, y, r * 1.15 + .5, 1) for x, y, r, *_ in T[i:i + 6]] + flame(T[i + 2][0], T[i + 2][1], T[i + 2][2] * 1.1 + .5, s + i, burn, max(-1, min(1, T[i][5] * 1.6)), 1.15), T[7][4] - 1, max(0, burn - i * .3) * 1.25, 0, .7) for i in (1, 5, 9)]
        c_ = 1.6 * k * math.sin(math.pi * min(1, ph2 * 1.25)); far = .4 + 3.5 * ph2
        if c_ > .7 and not lit and not run: groups.append(([(e[0] + e[5] * (far + j) - j * .3, e[1] + e[6] * (far + j), c_ * (1, .8, .45)[j], 1.3) for j in range(3)], e[4] - 1, None, 0, .9))
        for a, b in zip(lobes, lobes[1:] + [None]):
            u, x, y, r, near, g, sq, id = a; ds = [(x, y, r, sq)]
            if b: ds += [((x + b[1]) * .5, (y + b[2]) * .5, min(r, b[3]) * .86, (sq + b[6]) / 2)]
            bud = math.sin(id * 1.9 + creep / 48 * math.tau) * .7 - 2.1 + (.9 if q > .5 and F.yaw == 270 or q < .5 else 0) + u * .8
            if r > 2.6: groups.append(([(x + math.cos(bud) * r * .95, y + math.sin(bud) * r * .8, r * .52, sq)], near - 1, None, 0, u + .3))
            groups.append((ds, near, None, g, u))
    groups.sort(key=lambda g: (g[2] is not None, -g[4])); return [g[:4] for g in groups]
mat('furl', 'kkwww', .72)
def wing(w, F, lv, st, i): w.skin = 'furl' if w.skin == 'sail' else w.skin      # the open skin without its navy shade
def mass(B, F, lv, i, P): B.drop('mane')
def head(face, view, jaw, lv, st, size):
    k = 1 if lv == 3 else .74; c = lambda *p: [(x * k, y * k, r * (k if j < len(p) - 1 else 1)) for j, (x, y, r) in enumerate(p)]
    if view == 'side': skulls.horn(face, c((-1, -4, 2), (-8, -9, 1.7), (-16, -12, 1.2), *(((-23, -15, .5),) if lv == 3 else ((-22, -11, .5),))))
    elif view == 'front': [skulls.horn(face, c((s * 4, -4, 2), (s * 8.5, -8, 1.7), (s * 11.5, -12.5, 1.2), (s * 11.5, -17, .5)), under=True) for s in (-1, 1)]
    elif view == 'quarter': [skulls.horn(face, c(*q), under=True) for q in (((-4, -4, 2), (-10, -8, 1.8), (-15, -13, 1.3), (-17, -19, .5)), ((3, -5, 1.8), (6, -10, 1.6), (6, -16, 1.1), (3, -20, .5)))]
    elif view == 'away': [skulls.horn(face, c(*q)) for q in (((2, -6, 1.7), (-1, -12, 1.5), (-6, -16, 1), (-10, -17, .5)), ((-3, -4, 2), (-10, -7, 1.7), (-16, -9, 1.2), (-21, -8, .5)))]
    else: [skulls.horn(face, c((s * 4, -4, 2), (s * 8.5, -8, 1.7), (s * 11.5, -12.5, 1.2), (s * 11.5, -17, .5))) for s in (-1, 1)]
    return face
def paint(px, F, S, dep, lv, i, P, view):
    face = [(*F.at[n], r * F.k) for n, r in (('head', 9), ('mouth', 6))] if math.cos(math.radians(F.yaw)) > -.35 and any(map(any, state(P.st)[4])) else (); horn = {(x + a, y + b) for (x, y), c in px.items() if c == 's' and y < F.at['head'][1] - 2 for a in (-2, -1, 0, 1, 2) for b in (-1, 0, 1)} if state(P.st)[1] >= 0 else ()
    for q, (c, near) in cloud(smoke3(F, P.st, 1) if lv == 3 else smoke2(F, P.st, FORM[lv].body / 3 * .42 + .62), .82 if lv == 2 else 1.35 / (1 + .16 * max(0, -state(P.st)[3])), hand=-1 if lv == 3 and F.q > .5 and F.yaw > 180 else 1, fine=1.2 if lv == 3 else 2.2).items():
        if q not in px or near > dep[q] and not any(math.dist(q, f[:2]) < f[2] for f in face): px[q] = 'r' if q in horn and c in 'osW' else c
def live(me):
    m = me.mind; t = me.c.t; yaw = drake.YAW[me.dir] + me.p.spin; h = m.setdefault('h', []); big = me.level == 3
    yaw = h[-1][3] + (yaw - h[-1][3] + 180) % 360 - 180 if h else yaw; h.append((me.x, me.y, me.lift, yaw)); del h[:-12]; b = m['burn'] = m.get('burn', -1)
    if b >= 0: b = m['burn'] = b + 1 if b < 84 else -1
    v = min(4, math.hypot(me.vx, me.vy) * 1.1); m['v'] = m.get('v', 0) + (v - m.get('v', 0)) * .22; o = lambda j: h[max(0, len(h) - 1 - j)]
    lag = tuple((round((o(j)[0] - me.x) * 2) / 2, round((o(j)[1] - me.y - o(j)[2] + me.lift) * 2) / 2, max(-36, min(36, round(o(j)[3] - yaw)))) for j in LAG); q = (t - 20) % 72; glow = 1 + q // 5 + 7 * ((t - 20) % 144 > 71) if q < 35 and big and b < 0 and m['v'] < .8 else 0
    me.st = (t % 144, b, round(m['v']) if m['v'] > .8 else 0, -m['swell'] if m.get('swell') else glow, lag)
def blow(me, foe, way, size):
    if not 0 <= me.mind.get('burn', -1) < 24: me.mind['burn'] = 0
GATHER = P(squat=6, chest=(0, -3, -1), head=(0, -3, -7), pitch=14, rh=(4, 1, 0), lh=(4, 1, 0), ro=.12, lo=.12, tail=(0, 6, 0))
CATCH = P(squat=1, chest=(0, 1, 2), head=(0, 3, 5), pitch=-14, jaw=1, rh=(7, 3, 0), lh=(7, 3, 0), ro=.3, lo=.3, tail=(8, 8, 0))
def PEAK(level):                                     # he sinks, the smoke stands up behind him to twice his height, and with the roar it goes up
    c = Stage(); me = Drake(c, 104, 98, level, 'down'); c.wind = 0
    def swell(n, a, b, how='both'):
        for i in range(n): me.mind['swell'] = round(lerp(a, b, EASE[how]((i + 1) / n)) * 4) / 4; yield
    def s():
        yield from me.stand(12); c.go(swell(30, 0, 4)); yield from me.play(Key(GATHER, 20, 0, 'both'), Key(P(GATHER, squat=8, head=(0, -3, -9)), 12, 0, 'line')); me.mind['burn'] = 0; c.jolt = 4
        yield from me.play(Key(CATCH, 4, 0, 'snap')); me.tremble = 1; c.go(after(11, swell(24, 4, 0)))
        for i in range(20): w = math.sin(i * .8); me.p = P(CATCH, pitch=-14 + w * 3, head=(w * .7, 3, 5 + w * .5)); yield
        me.tremble = 0; yield from me.play(Key(P(squat=5, head=(0, 1, -5), pitch=10, rh=(3, 1, 0), lh=(3, 1, 0), jaw=.3), 12, 0, 'both')); yield from me.settle(12); yield from me.stand(48)
    return c.film(s(), n=144)
