# w_bolt_ends.py: the light of Three Steps (12-29): a bolt is one line with a direction that thins from its birth to its end,
# many short corners, two or three thin forks forward, drawn anew every 2 frames, it dies into white hairlines; where he lands a jagged star is burnt into the grass, low violet fire off it. nothing at an end is a
# closed kite. S here is a list of ways: (points, whole width at each point)
from w_bolt_art import *
def norm(ax, ay, bx, by): L = math.dist((ax, ay), (bx, by)) or 1; return -(by - ay) / L, (bx - ax) / L
def crooked(x0, y0, x1, y1, run=20, rough=.8, seed=1):           # many short uneven corners, one direction: it never turns back, so it never writes a letter
    g = random.Random(seed); L = math.dist((x0, y0), (x1, y1)); lo, hi = 3, max(6, min(18, run * .5))
    if L < 6: return [(x0, y0), (x1, y1)]
    ux, uy = (x1 - x0) / L, (y1 - y0) / L; q = [(x0, y0)]; s = o = 0; side = g.choice((-1, 1)); A = (2 + min(L, 90) * .045 + hi * .12) * min(1.3, .55 + rough * .7)
    while True:
        s += g.choice((lo, lo + 1, (lo + hi) / 2, hi)) * g.uniform(.8, 1.25)
        if s > L - lo: break
        side = -side if g.random() < .8 else side; o = o * .3 + side * A * g.choice((.35, .6, 1.0)) * (.35 + .65 * min(1, 5 * s / L, 5 * (L - s) / L)); q.append((x0 + ux * s - uy * o, y0 + uy * s + ux * o))
    return q + [(x1, y1)]
def crooked_way(pts, run=20, rough=.6, seed=1): q = [pts[0]]; [q.extend(crooked(*a, *b, run, rough, seed * 31 + i)[1:]) for i, (a, b) in enumerate(on_seg(pts))]; return q
def tree(q, w0, w1=0, seed=1, p=.45, far=.25, deep=1, belly=.0): # one line that thins from its birth to its end, fat ones only near their root; two or three thin forks, forward
    g = random.Random(seed * 7 + 5); n = len(q) - 1; T = math.dist(q[0], q[-1]); e_ = 2.0 if w0 >= 4 else 1.0; w = lambda u: w1 + (w0 - w1) * (1 - u) ** e_ if w1 <= w0 else w0 + (w1 - w0) * u ** e_
    out = [(q, [w(i / max(1, n)) * (g.uniform(.7, 1.3) if 0 < i < n and max(w0, w1) >= 4 else 1) for i in range(n + 1)])]; m = 0 if not deep or p <= 0 or n < 4 or T < 14 else 1 if T < 34 else 2 if p < .5 else 3
    for i in sorted(g.sample(range(1, n - 1), min(m, n - 2))) if m else ():
        A = math.atan2(q[-1][1] - q[i][1], q[-1][0] - q[i][0]) + g.choice((-1, 1)) * g.uniform(.4, .8); l = min(30, max(7, T * max(.2, far) * g.uniform(.6, 1.2))); r = crooked(*q[i], q[i][0] + math.cos(A) * l, q[i][1] + math.sin(A) * l, 10, .6, seed * 11 + i); k = len(r) - 1; v = min(2.0, max(.8, w(i / n) * .5)); out.append((r, [v * (1 - j / k) for j in range(k + 1)]))
    return out
def torn(S, k, seed=1):                              # gaps: a run here and there is missing, what is left thins toward the gap on both sides
    g = random.Random(seed * 9 + 1); out = []
    for q, w in S:
        r, v = [q[0]], [w[0]]
        for i in range(1, len(q)):
            if g.random() < k and 0 < i - 1: v[-1] *= .45; out.append((r, v)); (a, b), (c, d) = q[i - 1], q[i]; u = g.uniform(.45, .8); r, v = [(a + (c - a) * u, b + (d - b) * u), q[i]], [0, w[i]]
            else: r.append(q[i]); v.append(w[i])
        out.append((r, v))
    return out
def body(S, k=1.0, up=0.0, dn=0.0):                  # the px of the ways as one shape with sharp knees; up and dn widen it on its upper and its lower side
    m = np.zeros((H, W), bool)
    for q, w in S:
        n = len(q)
        if n < 2: continue
        N = [norm(*a, *b) for a, b in on_seg(q)]; J = []
        for i in range(n):
            a, b = N[max(0, i - 1)], N[min(n - 2, i)]; mx, my = a[0] + b[0], a[1] + b[1]; l = math.hypot(mx, my)
            if l < .35: J.append((b[0], b[1], 1.0))
            else: mx, my = mx / l, my / l; J.append((mx, my, min(1.9, 1 / max(.3, mx * b[0] + my * b[1]))))
        side = lambda i, s: (lambda nx, ny, z: (q[i][0] + nx * s * z * (w[i] * k + (dn if ny * s > 0 or (ny * s == 0 and nx * s > 0) else up)), q[i][1] + ny * s * z * (w[i] * k + (dn if ny * s > 0 or (ny * s == 0 and nx * s > 0) else up))))(*J[i])
        for i in range(n - 1):
            m |= ground.poly([side(i, 1), side(i + 1, 1), side(i + 1, -1), side(i, -1)])
            if i and N[i - 1][0] * N[i][0] + N[i - 1][1] * N[i][1] < .1:      # a sharp knee keeps its point
                (x, y), z = q[i], w[i] * k + (up + dn) / 2; u, v = N[i - 1], N[i]; tx, ty = u[1] - v[1], v[0] - u[0]; l = math.hypot(tx, ty) or 1; c = 1 if (u[1] * (q[i][0] - q[i - 1][0]) - u[0] * (q[i][1] - q[i - 1][1])) > 0 else -1; tx, ty = tx * c / l, ty * c / l
                m |= ground.poly([(x + tx * z * 1.7, y + ty * z * 1.7), (x + ty * z * 1.1, y - tx * z * 1.1), (x - ty * z * 1.1, y + tx * z * 1.1)])
            if w[i] * k + up > .1:
                for x, y in dots([q[i], q[i + 1]]):  # never thinner than a px
                    if 0 <= x < W and 0 <= y < H: m[y, x] = True
    return m
def line(S, k=0.0, seed=1):                          # the px of the ways: (white, thin): w is their whole width; k eats gaps into them
    core, thin = np.zeros((H, W), bool), np.zeros((H, W), bool)
    for q, w in S:
        for (p0, p1), (v0, v1) in zip(on_seg(q), zip(w, w[1:])):
            n = max(1, round(max(abs(p1[0] - p0[0]), abs(p1[1] - p0[1]))))
            for i in range(n):
                u = i / n; x, y, z = p0[0] + (p1[0] - p0[0]) * u, p0[1] + (p1[1] - p0[1]) * u, v0 + (v1 - v0) * u
                if k and noise(x / 4 + y / 5, seed * 1.7, seed) < k * .85: continue
                r = (min(3, z) * (1 - .8 * k) - 1) / 2; X0, X1, Y0, Y1 = round(x - r), round(x + r), round(y - r), round(y + r); m = core if z > .4 or k else thin; X0, Y0 = min(X0, X1), min(Y0, Y1); m[max(0, Y0):max(0, Y1 + 1), max(0, X0):max(0, X1 + 1)] = True
    return core, thin
def light(a, lit, S, look='violet', gaps=0.0, seed=1, k=0.0):     # white, violet under it, a breath of pink on its other side here and there, forks that end pink. k its age: a white hairline with gaps, nothing filled
    core, thin = line(S, min(1, k), seed); n = noise(XX / 4, YY / 4, seed + 3)
    if look == 'heavy' and k < .55:
        F = [(q, [v * (1 - 1.3 * k) for v in w]) for q, w in S if max(w) > 2.6]
        if F: core |= body(F, .8); under = body(F, 1.0, .3, 2.2) & ~core; e = ground.grow(under | core) & ~core & ~under; a[e] = Z['k']; a[under] = Z['p']
    full = core | thin; lo = (np.roll(core, 1, 0) | np.roll(core, 1, 1)) & ~full; hi = np.roll(core, -1, 0) & ~full & ~lo; lo[0] = lo[:, 0] = hi[-1] = False; q = Z['n'] if look == 'white' else Z['p']
    if k < .5: a[lo] = q; a[hi & (n > .62)] = Z['b'] if look == 'white' else Z['i']
    else: a[lo & (n > .5)] = q
    a[thin] = Z['b'] if look == 'white' else Z['i']; a[core] = Z['W']
    if lit is not None: lit |= full | lo | hi
    return full
def bolt(a, lit, x0, y0, x1, y1, w=2.0, t=0, seed=1, look='violet', run=20, rough=.8, p=.45, far=.25, gaps=.1, k=0.0, w1=0, belly=0): s = seed * 100 + t // 2; return light(a, lit, tree(crooked(x0, y0, x1, y1, run, rough, s), w, w1, s, p, far, 1, belly), look, gaps, s, k)
def through(a, lit, pts, w=2.0, t=0, seed=1, look='violet', run=20, rough=.6, p=.4, far=.15, gaps=.08, k=0.0, w1=0, belly=0): s = seed * 100 + t // 2; return light(a, lit, tree(crooked_way(pts, run, rough, s), w, w1, s, p, far, 1, belly), look, gaps, s, k)
def strike(a, lit, x, y, r, ang=0, spread=300, n=6, t=0, seed=1, look='violet', w=1.6, k=0.0):      # where it goes in: one line runs on with the blow, hairs off it, short and long, none from the very middle: never a hand
    s = seed * 100 + t // 2; g = random.Random(s); S = []; n = max(3, min(n, 6))
    for i in range(n):
        u = (i + g.uniform(.1, .9)) / n - .5; big_ = i == n // 2; A = math.radians(ang + (u * .3 if big_ else u) * spread); l = r * (1.15 if big_ else g.choice((.3, .45, .8))); h = 0 if big_ else g.uniform(2, 5)
        q = crooked(x + math.cos(A) * h, y + math.sin(A) * h, x + math.cos(A) * (l + h), y + math.sin(A) * (l + h), 9, .8, s + i * 7); m = len(q) - 1; v = w * 1.3 if big_ else min(1.2, w * .6); S.append((q, [v * (1 - .8 * j / m) for j in range(m + 1)]))
    return light(a, lit, S, look, 0, s, k)
def fire(a, lit, m, h, t=0, seed=1, tones='piW', lean=0.0, thin=.34):        # low fire off a shape on the ground: tongues of unequal height and gaps between them, their roots on its far edge
    any_ = m.any(0); root = np.where(any_, m.argmax(0), -999.); y0 = float(root[any_].mean()) if any_.any() else 0
    X = np.clip(np.round(XX - lean * (y0 - YY)).astype(int), 0, W - 1); up = root[X] + 1.5 - YY; f = noise(X / 2.7, np.full_like(XX, t * .3), seed); hh = h * np.clip((f - thin) / (1 - thin), 0, 1) ** .8 * 1.35; F = np.where((root[X] > 0) & (up >= 0), 1 - up / np.maximum(hh, .01), -1)
    for c, k in zip(tones, (0, .42, .78)): a[F > k] = Z[c]
    loose = (root[X] > 0) & (np.abs(up - hh - 2.6 - 2 * noise(X / 2, np.full_like(XX, t * .5), seed + 2)) < .9) & (f > .62); a[loose] = Z[tones[0]]
    if lit is not None: lit |= (F > 0) | loose
def star_way(x, y, r, seed=1, ang=0.0, sq=1.75):       # the outline of a burnt star: seven points, no two alike, the longest the way he went (ang), each side of a point broken once
    g = random.Random(seed * 13 + 3); A = (0, 38, 84, 143, 196, 247, 309); R = (1.15, .55, 1.0, .5, .9, .6, .95); q = []
    for i in range(7):
        a0, a1 = A[i] + g.uniform(-9, 9), A[(i + 1) % 7] + (360 if i == 6 else 0); d = R[i] * g.uniform(.85, 1.15)
        for a, u in ((a0, d), (a0 + (a1 - a0) * .22, d * .46 + .06), (a0 + (a1 - a0) * .3, d * .5), (a0 + (a1 - a0) * .55, g.uniform(.24, .32))): b = math.radians(a + ang); q.append((x + math.cos(b) * u * r + .01, y + math.sin(b) * u * r / sq + .01))
    return q
def step_(a, lit, x, y, f=1, t=0, seed=1, r=12, h=9, k=1.0, ang=None):      # what a landing leaves: a jagged star burnt into the grass, violet at its near lips, low fire that leans off its far ones. k its strength: over 1 its heart is white, 0 is dead; h 0: no fire
    ang = (0 if f > 0 else 180) if ang is None else ang; m = ground.poly(star_way(x, y, r, seed, ang)); deep = ground.poly(star_way(x, y, r * .55, seed, ang)); n = noise(XX / 2.4, YY / 1.7, seed); e = ground.grow(m) & ~m; green = (a == Z['l']) | (a == Z['g']); a[e & (n > .3) & green] = Z['g']
    a[m] = Z['n']; a[deep] = Z['k']; near = m & ~np.roll(m, -1, 0)
    if k <= .05: return m
    a[near & (n < .25 + .75 * k)] = Z['p']; a[near & (n < .62 * k)] = Z['i']; a[deep & (np.abs(n - .5) < .07 * k)] = Z['p']
    if k > 1: q = ground.poly(star_way(x, y, r * min(.8, (k - 1) * 1.1), seed, ang)); a[ground.grow(q) & m] = Z['i']; a[q] = Z['W']
    if lit is not None: lit |= m
    if h * k > 1.5: fire(a, lit, m & (np.hypot(XX - x, (YY - y) * 2) < r * .85), h * min(1, k), t, seed, 'piW' if k > .5 else 'ppi', .3 * f)
    return m
def cord(a, lit, pts, w=1.5, amp=4.4, turn=30, t=0, seed=1, look='violet', tight=None, k=0.0, thin=.35):      # the rope: two strands wound round each other; out of each print they come as one thread, they are thick where it is pulled
    acc = [0]
    for p, q in on_seg(pts): acc.append(acc[-1] + math.dist(p, q))
    T = acc[-1]; g = random.Random(seed * 23 + t // 2); S = []
    for j in range(2):
        s = 0; q = []; v = []
        while s < T:
            i = max(0, min(len(pts) - 2, next((j_ for j_ in range(len(acc) - 1) if s <= acc[j_ + 1]), len(pts) - 2))); (x0, y0), (x1, y1) = pts[i], pts[i + 1]; L = acc[i + 1] - acc[i] or 1; z = (s - acc[i]) / L; u = s / T; near = tight(u) if tight else 0; e = min(1, 5 * u, 5 * (1 - u))
            o = math.sin(s / turn * math.tau + j * math.pi + t * .5) * amp * (1 - .8 * near) * e + g.uniform(-.7, .7); q.append((x0 + (x1 - x0) * z - (y1 - y0) / L * o, y0 + (y1 - y0) * z + (x1 - x0) / L * o)); v.append(w * (thin + (1 - thin) * min(1, 3.4 * min(u, 1 - u))) * g.uniform(.7, 1.3) * (1 + .7 * near)); s += g.uniform(.17, .32) * turn
        q.append(pts[-1]); v.append(w * thin); S.append((q, v))
    return light(a, lit, S, look, 0, seed, k)
def climb(a, lit, x, y, h, t=0, seed=1, w=2.4, lean=0.0, look='violet'):       # what goes up from a print: one crooked trunk that ends in nothing, its foot thin in the fire
    s = seed * 100 + t // 2; return light(a, lit, tree(crooked(x, y, x + lean * h, y - h, 13, .75, s), w, 0, s, .5, .3, 1, .22), look, .06, s)
def wisp(a, x, y, h, t=0, seed=1, tones='nby'):      # smoke off a burnt line: thin, it wavers, thicker and paler above, torn off
    for j in range(h):
        u = j / h
        if noise(j / 3.1, t * .2, seed) < .18 + .3 * u: continue
        X = round(x + math.sin(j / 4.2 - t * .22 + seed) * (1 + 3 * u)); r = 1 + (u > .35)
        for i in range(r):
            if 0 <= X + i < W and 0 <= y - j < H: a[round(y - j), X + i] = Z[tones[min(len(tones) - 1, int(u * len(tones)))]]
def hair(a, x, y, f, h, t=0, seed=1, tones='nnbyW', cloth='wrr'):     # his hide and his cloth stand straight up behind him: thick locks of unequal height, a spark on the longest; the cloth higher than all
    g = random.Random(seed)
    def lock(X0, y0, hh, w0, o, ts, wave):
        ph = g.uniform(0, 6)
        for j in range(round(hh)):
            u = j / hh; X = X0 + o * u * u + math.sin(j / 4.2 + t * .8 + ph) * wave * u; w = max(1, round(w0 * (1 - u ** 1.5)))
            for b in range(w):
                P_, Q_ = round(X + b - w / 2), round(y0 - j)
                if 0 <= P_ < W and 0 <= Q_ < H: a[Q_, P_] = Z[ts[min(len(ts) - 1, int(u * len(ts)))] if b or w < 3 else ts[min(len(ts) - 1, 1 + int(u * len(ts)))]]
    for i in sorted(range(9), key=lambda i: -abs(i - 4)): o = (i - 4) / 4; lock(x - f * 3 + o * 9, y - 12, h * (1 - .42 * abs(o)) * g.choice((.72, .86, 1.0)), 4, o * 6, tones, 1.1)
    lock(x - f * 8, y - 18, h * 1.0, 4, -f * 3, cloth, 2.2)
def sod(a, x, y, r, tilt=0.0, seed=1, deep=3):       # a plate of the lawn that sank askew: grass on it, its raised side shows dark earth, no black line round it
    g = random.Random(seed); n = 6; q = [(x + math.cos(A) * r * d, y + math.sin(A) * r * d * .42 + math.cos(A) * r * tilt) for i in range(n) for A, d in (((i + g.uniform(-.25, .25)) / n * math.tau, g.uniform(.8, 1.12)),)]; top = inside(q); m = top.copy()
    for j in range(1, deep + 1): m |= np.roll(top, j, 0) & (YY >= j)
    ed = m & ~top; a[np.roll(m, 1, 0) & ~m] = Z['k']; a[ed] = Z['n']; a[ed & np.roll(top, 1, 0)] = Z['b']; a[top] = Z['l']; a[top & (noise(XX / 2.2, YY / 1.6, seed) > .66)] = Z['g']; a[top & ~np.roll(top, -1, 1)] = Z['g']; a[top & ~np.roll(top, -1, 0)] = Z['g']
