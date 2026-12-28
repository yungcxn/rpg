# w_crack_plate.py: one drawing of a crack for all of Cracked Air. Field: the place cut once into wide flat plates, big ones far from the
# blows; a blow breaks the four to six next to the fist, so the next crack shares an edge with the last. plate(): one of them, lying (the field in it
# 2 to 3 px off, a dark gap round it, one short white edge) or flying (its outline and thickness come): the same polygon from birth to end
from w_crack_glass import *
def halve(q, x, y, g):                               # a polygon cut in two by the line through (x, y)
    nx, ny = -math.sin(g), math.cos(g); A, B = [], []
    for (a, b), (c, d) in zip(q, q[1:] + q[:1]):
        u, v = (a - x) * nx + (b - y) * ny, (c - x) * nx + (d - y) * ny; (A if u >= 0 else B).append((a, b))
        if (u >= 0) != (v >= 0): t = u / (u - v); p = (a + (c - a) * t, b + (d - b) * t); A.append(p); B.append(p)
    return A, B
def inset(q, d):                                     # a convex polygon, every side d px further in
    A = sum(a * f - b * e for (a, b), (e, f) in zip(q, q[1:] + q[:1])); w = 1 if A > 0 else -1; out = q
    for (a, b), (e, f) in zip(q, q[1:] + q[:1]):
        l = math.dist((a, b), (e, f))
        if l < .01: continue
        n = (-(f - b) / l * w, (e - a) / l * w); P_ = (a + n[0] * d, b + n[1] * d); new = []; h = lambda p: (p[0] - P_[0]) * n[0] + (p[1] - P_[1]) * n[1]
        for p, r in zip(out, out[1:] + out[:1]):
            u, v = h(p), h(r); new += [p] if u >= 0 else []
            if (u >= 0) != (v >= 0): t = u / (u - v); new.append((p[0] + (r[0] - p[0]) * t, p[1] + (r[1] - p[1]) * t))
        out = new
        if len(out) < 3: return q
    return out
def area(q): return abs(sum(a * d - b * c for (a, b), (c, d) in zip(q, q[1:] + q[:1]))) / 2
def edge(M): return (rolled(M, 1, 0) | rolled(M, -1, 0) | rolled(M, 0, 1) | rolled(M, 0, -1)) & ~M
class Field:
    def __init__(s, points, seed=3, small=500, grow=9, box=(-14, -14, W + 14, H + 14)):
        r = s.r = random.Random(seed); x0, y0, x1, y1 = box; todo = [[(x0, y0), (x1, y0), (x1, y1), (x0, y1)]]; s.q = []; left = list(points)
        while todo:
            q = todo.pop(); X, Y = centre(q); p = next((p for p in left if inside(q, np.array([p[0]]), np.array([p[1]]))[0]), None); n = len(q); xy = [(math.cos(g := math.atan2(q[(i + 1) % n][1] - b, q[(i + 1) % n][0] - a)), math.sin(g), math.dist(q[(i + 1) % n], (a, b))) for i, (a, b) in enumerate(q)]
            far = min(math.hypot(X - a, (Y - b) * 1.2) for a, b in points); A = area(q)
            if p is None and A < (small + grow * max(0, far - 30)) * r.uniform(.8, 1.35): s.q.append(q); continue
            sx = sum((c * c - d * d) * l for c, d, l in xy); sy = sum(2 * c * d * l for c, d, l in xy); g = math.atan2(sy, sx) / 2 + math.pi / 2 + r.uniform(-.55, .55)      # across its long way
            if p: left.remove(p); X, Y = p; g = r.uniform(.5, 1.1) * r.choice((-1, 1)) + r.choice((0, 0, 1.2))
            else: X += r.uniform(-2, 2); Y += r.uniform(-2, 2)
            todo += [h for h in halve(q, X, Y, g) if len(h) > 2 and area(h) > 12]
        s.mid = [centre(q) for q in s.q]; s.I = np.full((H, W), -1)
        for n, q in enumerate(s.q): s.I[inside(q, XX + .01, YY + .013)] = n
        s.go = [((r.choice((-1, 1)) * r.uniform(2, 3.2), r.choice((-1, 1)) * r.uniform(1.6, 3)), (r.uniform(-.8, .8), r.uniform(-.8, .8)), r.choice((-1, 1)) * r.uniform(.05, .11)) for _ in s.q]
        s.tone = [LEAN if i % 5 == 2 else CLEAR for i in range(len(s.q))]
    def near(s, x, y, n=5, but=()): return sorted((i for i in range(len(s.q)) if i not in but), key=lambda i: math.hypot(s.mid[i][0] - x, s.mid[i][1] - y))[:n]
LEAN = table(l='g', g='n')
def plate(a, c, snap, q, dx=0, dy=0, rot_=0, size=1, flat=1, see=(0, 0), tone=CLEAR, fly=0, glint=None, white=True):      # see: how far off the field in it is; fly 0 to 1: lying to loose
    cx, cy = centre(q); R_ = max(math.dist(p, (cx, cy)) for p in q) * size + 5; x0, x1, y0, y1 = max(0, int(cx + dx - R_)), min(W, int(cx + dx + R_) + 2), max(0, int(cy + dy - R_)), min(H, int(cy + dy + R_) + 2)
    if x1 - x0 < 2 or y1 - y0 < 2: return None
    a, lit = a[y0:y1, x0:x1], c.lit[y0:y1, x0:x1]; X, Y = XX[y0:y1, x0:x1] - cx - dx, YY[y0:y1, x0:x1] - cy - dy; s_, o = math.sin(rot_), math.cos(rot_); U, V = (X * o + Y * s_) / size / flat + cx, (-X * s_ + Y * o) / size + cy; M = inside(q, U + .01, V + .013)
    if not M.any(): return None
    v = tone[snap[np.clip(np.round(V + see[1]).astype(int), 0, H - 1), np.clip(np.round(U + see[0]).astype(int), 0, W - 1)]]
    if glint is not None: w = U - cx + (V - cy) * .8 - glint; v = np.where(np.abs(w) < 1.5, GLINT[v], v)
    a[M] = v[M]; lit |= M; up = M & (~rolled(M, 0, 1) | ~rolled(M, 1, 0)); i = max(range(len(q)), key=lambda i: math.dist(q[i], q[(i + 1) % len(q)]) * (1.6 if (q[i][1] + q[(i + 1) % len(q)][1]) / 2 < cy else .5)); p, r = q[i], q[(i + 1) % len(q)]
    if fly > .35:
        rim = np.zeros_like(M)
        for j in range(1, 3 if fly > .7 else 2): rim |= rolled(M, 0, j)
        rim &= ~M; k = edge(M | rim); a[k] = NUM['k']; a[rim] = NUM['b']; a[up] = NUM['W']; lit |= rim | k
    elif white:                                      # one short white edge: the middle of its longest upper side
        d = lambda f: (p[0] + (r[0] - p[0]) * f, p[1] + (r[1] - p[1]) * f); (x0, y0), (x1, y1) = d(.2), d(.8); L = math.dist((x0, y0), (x1, y1)) or 1; w = ((U - x0) * (x1 - x0) + (V - y0) * (y1 - y0)) / L; h = np.abs((U - x0) * (y1 - y0) - (V - y0) * (x1 - x0)) / L; m = M & (edge(~M) | (h < 1.0)) & (w > 0) & (w < L) & (h < 1.7) & edge_in(M); a[m] = NUM['W']
    return M
def edge_in(M): return M & (~rolled(M, 1, 0) | ~rolled(M, -1, 0) | ~rolled(M, 0, 1) | ~rolled(M, 0, -1))
class Panes:
    """the broken part of a Field: hit(x, y) breaks the plates next to the fist; each goes out of place in 4 frames, gaps between; take() hands them over to a Flight"""
    def __init__(s, c, F, back=False, wide=.9, deep='k'): s.c, s.F, s.b, s.wide, s.deep, s.jolt, s.lean, s.heal = c, F, {}, wide, deep, {}, 1, None; (c.back if back else c.front).append(s.draw)
    def hit(s, x, y, n=5, slow=1.0):
        L = s.F.near(x, y, n, s.b); [(s.b.__setitem__(i, s.c.t + round(j // 2 * slow)), s.F.tone.__setitem__(i, LEAN if j == s.lean else CLEAR)) for j, i in enumerate(L)]; s.lean = (s.lean + 1) % 4; return L
    def at(s, x, y): X, Y = round(x), round(y); return 0 <= X < W and 0 <= Y < H and int(s.F.I[Y, X]) in s.b
    def draw(s, a, t):
        if not s.b: return
        h = 1 if s.heal is None else 1 - (t - s.heal + 1) / 9; L = [(i, ease((t - t0 + 1) / 4) * h) for i, t0 in s.b.items() if t >= t0]
        if h <= 0: s.b = {}; return
        U = np.isin(s.F.I, [i for i, _ in L]); snap = a.copy(); a[U] = NUM['n' if h > .45 else 'g']; a[U & ~edge_in(U)] = NUM[s.deep if h > .45 else 'n']; s.c.lit |= U
        for i, k in L:
            (sx, sy), (ox, oy), g = s.F.go[i]; j = s.jolt.get(i, -99); e = math.exp(-(t - j) / 3) * math.cos((t - j) * 2.2) * 2 if 0 <= t - j < 10 else 0
            plate(a, s.c, snap, inset(s.F.q[i], s.wide * k), ox * k, oy * k + e, g * k * (1 + e * .5), see=(sx * k, sy * k), tone=s.F.tone[i], white=h > .3, glint=(q if abs(q := (t * 1.2 + i * 53) % 170 - 85) < 24 else None))
    def take(s): b, s.b = list(s.b), {}; return b
class Flight:
    """the plates of a Panes go off: on the first frame the same plates 1 to 2 px apart, then each its own way, turning edge on; who is touched is told on that frame.
    dark: frames the night looks through where they stood (0: the field stays whole behind them)"""
    def __init__(s, c, F, L, x, y, way=1, power=3.2, n=24, dark=0, gy=GY, up=1.0, foes=(), touch=None, bits=None, seed=2, fan=.7):
        s.c, s.F, s.L, s.x, s.y, s.t0, s.n, s.dark, s.gy, s.foes, s.touch, s.bits, s.snap = c, F, L, x, y, c.t, n, dark, gy, list(foes), touch, bits, None; r = random.Random(seed); s.v = {}
        for i in L: X, Y = F.mid[i]; d = math.hypot(X - x, Y - y) + 8; z = r.uniform(.75, 1.25); s.v[i] = (((X - x) / d * .6 + way) * power * z, (Y - y) / d * power * fan - up * r.uniform(.2, 1), r.uniform(-.12, .12), r.uniform(.12, .22), r.uniform(0, .6))
        c.front.append(s.draw)
    def draw(s, a, t):
        k = t - s.t0; c, F = s.c, s.F
        if s.snap is None: s.snap = a.copy()
        if k >= s.n: c.front.remove(s.draw); return
        if k < s.dark:
            z = 1 - (k / s.dark) ** 2; u, v = s.x + (XX - s.x) / max(.05, .4 + .6 * z), s.y + (YY - s.y) / max(.03, z); m = np.isin(F.I[np.clip(np.round(v).astype(int), 0, H - 1), np.clip(np.round(u).astype(int), 0, W - 1)], s.L) & (np.abs(u - W / 2) < W / 2) & (np.abs(v - H / 2) < H / 2); night(a, m, t, c.lit); e = edge(m); a[e] = NUM['W' if k > 1 else 'k']; c.lit |= e
        elif k == 0: m = np.isin(F.I, s.L); a[m] = NUM['n']; c.lit |= m
        for i in sorted(s.L, key=lambda i: F.mid[i][1]):
            (sx, sy), (ox, oy), g = F.go[i]; vx, vy, w, fl, ph = s.v[i]; X, Y = F.mid[i]; d = math.hypot(X - s.x, Y - s.y) + 1; u = max(0, k - 1) * (1 - .011 * k); size = 1 - max(0, (k - s.n * .45) / (s.n * .55)) ** 1.2 * .85; e = 1.6 if k < 2 else 0; j = max(0, k - 1)
            dx, dy = ox + vx * u + (X - s.x) / d * e, oy + vy * u + .085 * j * j + (Y - s.y) / d * e
            if Y + dy > max(s.gy + 8, Y + 6) and k > 6 and size < .5:
                continue
            plate(a, c, s.snap, inset(F.q[i], .9), dx, dy, g + w * j, size, max(.24, abs(math.cos(j * fl + ph * min(1, j / 3)))), (sx, sy), F.tone[i], min(1, k / 4), (k * 4 + i * 7) % 60 - 30 if k > 1 else None)
            for f in list(s.foes):
                if k and not f.hidden and abs(X + dx - f.x) < f.w + 6 and abs(Y + dy - (f.y - f.lift - f.high)) < f.high + 12: s.foes.remove(f); s.touch(f)
def side(L, x, y): g, X, Y = L; return -(x - X) * math.sin(math.radians(g)) + (y - Y) * math.cos(math.radians(g))
def parted(px, L, d, g, hot=False):                  # a foe's px cut along the line L (degrees, x, y): what lies above it stands d px along it and g px off, night in the gap, the lower lip lit
    o, s = math.cos(math.radians(L[0])), math.sin(math.radians(L[0])); dx, dy = round(o * d + s * g), round(s * d - o * g); low, up = {q: v for q, v in px.items() if side(L, *q) >= 0}, {q: v for q, v in px.items() if side(L, *q) < 0}; along_ = lambda x, y: (x - L[1]) * o + (y - L[2]) * s
    E = [along_(x, y) for x, y in low if side(L, x, y) < 1.5]; E2 = [along_(x + dx, y + dy) for x, y in up if side(L, x, y) >= -1.5]; new = {q: 'W' if side(L, *q) < 1 else v for q, v in low.items()}
    if E and E2:
        u0, u1 = max(min(E), min(E2)) - 1, min(max(E), max(E2)) + 1
        for x in range(-24, 25):
            for y in range(-40, 6):
                if -g - 1 <= side(L, x, y) < 0 and u0 <= along_(x, y) <= u1: new[x, y] = 'W' if hot else 'y' if hash_(x, y, 5) > .95 else 'k'
    new.update({(x + dx, y + dy): v for (x, y), v in up.items()}); return new
class Caught:
    """who walks into the broken field: one whole crab, cut by the nearest plate's edge, the far part 3 px off along it, its legs kick; until free()"""
    def __init__(s, c, F, L, f, bits):
        s.c, s.f, s.on, s.t0 = c, f, True, c.t; f.hidden = True; f.grip = True; X, Y = f.x, f.y - f.high; best = []
        for i in L:
            for p, q in zip(F.q[i], F.q[i][1:] + F.q[i][:1]):
                l = math.dist(p, q)
                if l > 9: g = math.atan2(q[1] - p[1], q[0] - p[0]); d = abs(-(X - p[0]) * math.sin(g) + (Y - p[1]) * math.cos(g)); best.append((d + 6 * (abs(math.sin(g)) < .4), g))
        s.g = min(best)[1] if best else 1.0; s.g = s.g + math.pi if math.sin(s.g) > 0 else s.g; bits.spray(X, Y, f.y, 8, 0 if X > c.me.x else 180, 120, 2.2, 1.2, .3); c.shake(3); f.hits += 1; c.front.append(s.draw)
    def draw(s, a, t):                               # its own frames, quick: it walks on the spot, in four pieces, cut by the plate's edge and once across
        if not s.on: return
        f = s.f; w = CRAB('walk'); q = w[(t // 3) % len(w)]; q = q.flip() if f.f < 0 else q; g = math.degrees(s.g); k = min(1, (t - s.t0 + 1) / 3); e = 2 if t - s.t0 in (2, 3, 4) else 0; new = t - s.t0 < 3; o, i = math.cos(s.g), math.sin(s.g)
        p = parted(parted(q.px, (g, 0, -f.high), 4 * k + e, 3 * k, new), (g + 68, 1, -f.high), -3 * k - e, 2 * k, new); up = round(3 * k)
        for d in (-1, 1): seam(a, s.c, [(f.x + o * j * d, f.y - f.high - up + i * j * d) for j in (10, 14, 19)])
        for (x, y), v in p.items():
            X, Y = round(f.x + x), round(f.y + y - up)
            if 0 <= X < W and 0 <= Y < H and v != '.': a[Y, X] = NUM['W' if new and v != 'k' else v]; s.c.lit[Y, X] = True
    def free(s): s.on = False; s.c.front.remove(s.draw); s.f.hidden = False; s.f.grip = None
def apart(F, v):                                     # the halves of a Fall go apart, never one on the other: (vx, vu) of each, from the left
    for q, (a, b) in zip(sorted(F.p, key=lambda q: q.x), v): q.vx, q.vu, q.va = a, b, math.copysign(2, a)
