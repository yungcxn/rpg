# round_band.py: what the round hands lead: the band (a torn sheet: chalk dust, water, black flood with stones and leaves in it), the ring his heel
# ploughs round him, the lane it opens to, bursts whose wedges all bend one way. all are px dicts round his feet
from scene import *
TONES = {1: 'WWWWsu', 2: 'WyybbN', 3: 'pnkkkk'}; LIP = {1: 'W', 2: 'W', 3: 'i'}
def walk(pts, step=.5):                             # a smooth way through points: [(x, y)] step px apart
    P_ = [pts[0]] + list(pts) + [pts[-1]]; out = []
    for p0, p1, p2, p3 in zip(P_, P_[1:], P_[2:], P_[3:]):
        n = max(2, int(math.dist(p1, p2) / step)); out += [tuple(.5 * (2 * p1[z] + (p2[z] - p0[z]) * t + (2 * p0[z] - 5 * p1[z] + 4 * p2[z] - p3[z]) * t * t + (3 * p1[z] - p0[z] - 3 * p2[z] + p3[z]) * t ** 3) for z in range(len(p1))) for t in (i / n for i in range(n))]
    return out + [tuple(pts[-1])]
def band(level, pts, w0=2, w1=6, seed=0, tail=.4, head=.0, lip=1, up=False, slits=3, load=(), split=4, peel=None):
    """a torn sheet along pts, half w0 wide at its first point (the tail, torn into long tongues), w1 at its last. head: how far its front is torn too.
    lip: which edge is lit (1 the left of its way, -1 the right). up: it stands upright, else it lies across its way. load: (t, v, 'stone' or 'leaf', size). peel: how many tongues tear off its lit edge"""
    q = {}; W = walk(pts); n = len(W); r = random.Random(seed * 77 + level); L = n * .5
    T = [(r.uniform(.0, tail) if i else 0, r.uniform(1 - head, 1)) for i in range(split)]; r.shuffle(T)
    S = [(r.uniform(tail * .7, .78), r.uniform(-.6, .6), r.uniform(7, 13) / L, r.uniform(.14, .24)) for _ in range(slits)]
    for i, p in enumerate(W):
        t = i / (n - 1); x, y = p[:2]; a, b = W[max(0, i - 2)], W[min(n - 1, i + 2)]; d = math.dist(a[:2], b[:2]) or 1; u, v = (0, -1) if up else ((b[1] - a[1]) / d, -(b[0] - a[0]) / d)
        h = (w0 + (w1 - w0) * t ** .8) if len(p) < 3 else p[2]; m = max(1, round(h * 2))
        for j in range(-m, m + 1):
            c = j / m; k = min(split - 1, int((c + 1) / 2 * split)); mid = (k + .5) / split * 2 - 1; s, e = T[k]
            if t < s or t > e: continue
            open_ = min(1, (t - s) / max(.01, tail * .8 + .12)) if t < tail + .12 else 1; open_ = min(open_, (e - t) / max(.01, head) * 1.5 + .1) if head and t > 1 - head * 1.4 else open_
            if open_ < 1 and abs(c - mid) * split > open_ * 1.05 + .05: continue
            if abs(c) > .8 + .3 * soft(t * L * .8, c > 0, seed + 3): continue
            if any(abs(t - a_) < l_ and abs(c - v_ - (t - a_) * .5) < b_ * (1 - ((t - a_) / l_) ** 2) for a_, v_, l_, b_ in S): continue
            f = soft(t * L * .45, c * h * .9 + 40, seed + 9) * 1.25 - .62; g = .42 - c * lip * .42 + f * .62; tone = TONES[level]
            q[round(x + u * c * h), round(y + v * c * h)] = LIP[level] if c * lip > .72 and soft(t * L * .5, 3, seed) > .3 else tone[max(0, min(len(tone) - 1, int(g * len(tone))))].lower().replace('w', 'W')
    for i in range(round(n * .012 * (w0 + w1) ** .5) if peel is None else peel):     # tongues that tear off its lit edge and trail behind, no two as long
        t = r.uniform(tail * .5, .93); l = r.uniform(8, 15) * (.5 + w1 / 12); k = min(n - 1, int(t * n)); d_ = r.uniform(.1, .26); g = lip if r.random() < .75 else -lip
        for m in range(int(l * 2)):
            z = m / l / 2; j = max(0, k - m); a, b = W[max(0, j - 2)], W[min(n - 1, j + 2)]; d = math.dist(a[:2], b[:2]) or 1; u, v = (0, -1) if up else ((b[1] - a[1]) / d, -(b[0] - a[0]) / d); h = (w0 + (w1 - w0) * (j / n) ** .8) * .7 + m * d_ * .8
            for o in range(3 if z < .45 else 2 if z < .8 else 1): q.setdefault((round(W[j][0] + u * g * (h - o * .8)), round(W[j][1] + v * g * (h - o * .8))), LIP[level] if g == lip and o == 0 and z < .7 else TONES[level][1 if g == lip else 3].lower().replace('w', 'W'))
    q = {p: c for p, c in q.items() if sum((p[0] + a, p[1] + b) in q for a, b in N4) > 0}
    if level == 1:                                  # dust has no ink: torn into streaks along its way, a dark seam under it
        out = {(x, y): c for (x, y), c in q.items()}; out.update({(x, y + 1): 'u' for (x, y) in q if (x, y + 1) not in q and soft(x * .6, y, seed) > .35})
    else: out = ink(q)
    for t, c, kind, size in load:
        x, y = W[min(n - 1, int(t * n))][:2]; a, b = W[max(0, int(t * n) - 3)], W[min(n - 1, int(t * n) + 3)]; d = math.dist(a[:2], b[:2]) or 1; h = w0 + (w1 - w0) * t ** .8; at = (x + (0 if up else (b[1] - a[1]) / d) * c * h, y - (1 if up else (b[0] - a[0]) / d) * c * h)
        out.update(stone(at, size, seed + int(t * 50)) if kind == 'stone' else leaf(at, size, seed + int(t * 50)))
    return out
def stone(at, r, seed=0):                           # a broken lump, lit from upper left, all corners
    q = {}; R = random.Random(seed); C = [R.uniform(.7, 1.15) for _ in range(5)]
    for x in range(-6, 7):
        for y in range(-6, 7):
            a = (math.atan2(y, x) % math.tau) / math.tau * 5; i = int(a) % 5; f = a - int(a)
            if math.hypot(x, y * 1.15) <= r * (C[i] * (1 - f) + C[(i + 1) % 5] * f): g = x + y * 1.4 + (soft(x, y, seed) - .5) * r; q[round(at[0]) + x, round(at[1]) + y] = 'y' if g < -r * .45 else 'b' if g < r * .55 else 'n'
    return ink(q)
LEAVES = (('.ro', 'ors', 'rr.'), ('rr..', '.oso', '..r.'), ('.r', 'os', 'ro', 'r.'), ('oo', '.r'), ('so.', '.or'))
def leaf(at, size=1, seed=0, edge=True):
    R = LEAVES[(seed % 3) if size > 1 else 3 + seed % 2]; q = {(round(at[0]) + i - 1, round(at[1]) + j - 1): c for j, r in enumerate(R) for i, c in enumerate(r) if c != '.'}; return ink(q) if edge and size > 1 else q
def ell(cx, cy, rx, ry, a0, a1, n=24): return [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
def ring(level, turns=1, r=20, seed=0, a0=30, open_=70, at=(-1, 0)):
    """the furrow his heel ploughs: from the heel (a0) round him, never closed; one more for each foe he turned, each wider, none like the last"""
    q = {}; R = random.Random(seed + 5)
    for k in range(turns):
        rx = r + k * 6; ry = rx * .42; s = a0 + k * 47; e = s + 360 - open_ - k * 18; W = walk(ell(*at, rx, ry, s, e, 30)); n = len(W)
        for i, (x, y) in enumerate(W):
            t = i / n; th = math.atan2(y - at[1], x - at[0]); f = soft(i * .28, k * 9, seed); X, Y = round(x), round(y)
            if f < .27 and t > .1: continue
            w = 1 + (f > .5) * (t > .12) * (t < .9)
            if level == 1:
                q[X, Y] = 'W' if f > .42 else 's'
                if w > 1: q[X, Y + 1] = 's'
            elif level == 2: q[X, Y] = 'y' if f < .6 else 'W'; q.setdefault((X, Y + 1), 'b'); q[X, Y - 1] = 'g'
            else: q[X, Y] = 'k'; q[X, Y + 1] = 'k' if w > 1 else 'w'; q.setdefault((X, Y - 1), 'n' if f > .5 else 'g')
        if level > 1:                                # turf turned out on its outer side
            for _ in range(5 + k * 2): x, y = W[int(R.uniform(.08, .95) * n)]; u = (x - at[0]) / rx; c = ('gg', 'uw') if R.random() < .5 else ('.g', 'gu'); [q.__setitem__((round(x + u * 3) + i, round(y + (y - at[1]) / ry * 2) + j), v) for j, z in enumerate(c) for i, v in enumerate(z) if v != '.']
    return q
def whirl(spec, level=2, core=.42, tones=None):     # a burst that turns: uneven solid wedges, every one bent the same way. spec: (angle, length, half width, bend)
    T_ = tones or {1: 'Wso', 2: 'Wyb', 3: 'Wrk'}[level]; q = {}; R = max(p[1] for p in spec) + 8
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            best = 9
            for a, l, w, b in spec:
                a = math.radians(a); m, o = x * math.cos(a) + y * math.sin(a), -x * math.sin(a) + y * math.cos(a); k = m / l
                if -.1 <= k <= 1: k = max(0, k); d = abs(o - b * k * k); e = w * (1 - k) ** .8 + .3; best = min(best, max(k * .9, d / e * .55 + k * .35)) if d <= e else best
            if best < 9: q[x, y] = T_[0] if best < core else T_[1] if best < core + .25 else T_[2]
    return ink(q)
def motes(level, n=8, seed=0, box=(-20, -26, 20, 0)):      # what hangs in his air: 1 flakes of chalk, 2 drops that rise, long, 3 leaves and chips
    R = random.Random(seed); q = {}
    for i in range(n):
        x, y = box[0] + (i + R.random()) / n * (box[2] - box[0]), R.uniform(box[1], box[3]); X, Y = round(x), round(y)
        if level == 1: q.update({(X, Y): 'W', (X + 1, Y): 's'} if i % 3 else {(X, Y): 'W', (X + 1, Y): 'W', (X, Y + 1): 's', (X + 1, Y + 1): 'u', (X + 2, Y): 's'})
        elif level == 2: q.update({(X, Y): 'W', (X, Y + 1): 'y', (X, Y + 2): 'b'} if i % 3 else ink({(X, Y): 'W', (X, Y + 1): 'W', (X, Y + 2): 'y', (X + 1, Y + 2): 'y', (X, Y + 3): 'y', (X + 1, Y + 3): 'b'}))
        else: q.update(leaf((x, y), 2 if i % 3 == 0 else 1, i + seed) if i % 4 != 1 else stone((x, y), 1.8, i))
    return q
