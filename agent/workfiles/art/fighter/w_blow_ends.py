# w_blow_ends.py: what the three plays of The One Blow leave, and what bends before them. laid: grass combed flat one way. groove: turf torn by feet that
# would not lift, light on its near lip. slab: a plate of field stood up, with a hole burst through it. bent: air and grass round a drawn fist. the arrow.
from w_blow_art import *
BLOW = P['cross'].but(sink=1, lean=.42, near=(13, -10), far=(-8, -8), feet=((-10, 0), (7, 0)))
ARROW = P['arrow'].but(near=(16, -10), far=(-4, -6), feet=((-14, -6), (-13, -5)), sink=2)
PALM = P['palms'].but(near=(13, -8), far=(-5, -8), hands=('palm', 'fist'))
DRAWN = Pose(sink=3, lean=-.15, near=(-9, -11), far=(10, -11), feet=((-9, 0), (8, 0)), hands=('fist', 'palm'), front=(1, 1, 1, 0))
def stretched(n=6):                                  # me.over: for the frames he flies his arm is a stroke longer, the fist at its point
    def g(s): x, y = (round(q) for q in s._m.handat[0]); return {(x + i, y + j): 'k' for i in range(-2, n + 2) for j in ((-1, 0, 1) if i < n - 2 else (-2, -1, 0, 1, 2)) if not (i == n + 1 and abs(j) == 2)}
    return g
def laid(a, half, x0, x1, y, seed=3, way=1, k=1.0, lips=8, tones=('gg', 'gg', 'ng', 'gW'), base='l'):
    """half(x): how wide it lies open at x, a px number. blades flat along the way; along both lips they stand, blown outward. k 0..1 how far it has run"""
    xe = x0 + (x1 - x0) * k; L, R = min(x0, xe), max(x0, xe); g = random.Random(seed); hw = lambda x, s_: half(x) * (.82 + .4 * float(noise(x / 7 + 40 * s_ + 50, 3, seed)))
    for x in range(max(0, round(L)), min(W, round(R) + 1)): t, b = round(y - hw(x, -1)), round(y + hw(x, 1)); a[max(0, t):max(0, min(H, b)), x] = NUM[base]
    for x, Y, v, w in lattice(6.2, 2.6, seed + 20):
        h = half(x)
        if L < x < R and h > 1.5 and abs(Y - y) < h * .9 and v < .82:
            n = 3 + int(w * 8); s_ = (Y - y) / max(9, h) * .16; T = tones[int(v * 4.8) % len(tones)]
            for i in range(n): dot(a, x + i * way, Y + s_ * i, T[-1] if i > n * .62 else T[0])
    x = L + 1
    while x < R - 1:
        for s_ in (-1, 1):
            h = half(x)
            if h < 2 or g.random() < .22: continue
            m = round(lips * g.uniform(.45, 1.1) * min(1, h / 7)); Y = y + s_ * (hw(x, s_) + .5); blade(a, x + g.random() * 2, Y + (m * .5 if s_ > 0 else 0), max(2, m), way * m * .9, ('ngg', 'ggW', 'ngl')[g.randrange(3)])
        x += g.uniform(1.6, 3.4)
def groove(a, x0, x1, y, w=2.4, seed=4, k=1.0, slope=0.0):       # the way of one foot: short torn bites in a line, grass whole between them, each with its light lip and a sod turned over
    s_ = 1 if x1 > x0 else -1; g = random.Random(seed); u = 0; L = abs(x1 - x0) * k
    while u < L:
        n = g.randint(14, 34); f = min(1, (u + 12) / 50); Y0 = y + slope * u + g.uniform(-1, 1)
        for i in range(n):
            if u + i > L: break
            q = math.sin((i + .7) / (n + .4) * math.pi) ** .5 * (.55 + .8 * float(noise((u + i) / 4, 2, seed))); d = w * f * q; X = x0 + s_ * (u + i); t, b = round(Y0 - d * .6), round(Y0 + d * .6)
            for Z in range(t, b + 1): dot(a, X, Z, 'n' if Z < b or d < 1.4 else 'b')
            dot(a, X, b + 1, 'W' if d > 1.2 else 'l'); dot(a, X, t - 1, 'k' if d > 1.6 else 'g')
        if f > .6 and g.random() < .55: sod(a, x0 + s_ * (u + n), Y0 - g.uniform(3, 5), 2)
        elif f > .4: blade(a, x0 + s_ * (u + n), Y0 - 1, 4, s_ * 3, 'ngg')
        u += n + g.randint(1, 3)
def heap(a, x, y, seed=1, n=5):                      # what the feet pushed up before them: single sods, grass between
    g = random.Random(seed)
    for i in sorted(range(n), key=lambda i: i % 3): sod(a, x + (i - n / 2) * 4 + g.uniform(-1, 1), y - (i % 2) * 3 + g.uniform(-1, 1), (0, 2, 1)[i % 3])
def plate(a, x, y, pts, ang=0):            # a broken piece of the field: earth in two tones, its grass along one edge
    r = math.radians(ang); q = [(x + u * math.cos(r) - v * math.sin(r), y + u * math.sin(r) + v * math.cos(r)) for u, v in pts]; m = poly(q)
    if not m.any(): return
    e = m & ~(np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1)); up = m & ~np.roll(m, 1, 0); a[grow(m) & ~m] = K_; a[m] = N_; l = noise((XX - x) / 4 + 60, (YY - y) / 5 + 60, 5); a[m & (l > .62)] = B_; a[m & (np.abs(noise((XX - x) / 5 + 30, (YY - y) / 8 + 30, 9) - .5) < .05)] = K_; a[m & ~np.roll(m, 1, 1)] = Y_; a[e & up] = L_; a[np.roll(e & up, 1, 0) & m] = G_
CHIP = (((-6, -3), (1, -5), (6, -1), (3, 4), (-4, 3)), ((-3, -3), (4, -2), (3, 3), (-3, 2)), ((-2, -2), (2, -1), (1, 2), (-2, 1)))
def slab(a, x, y, h=36, burst=1.0):                  # stood up out of the field across the line, turf on its top; burst 0..1: it is broken from its back out: two shards that lean off the gap, unequal
    g = burst; tall = [(-11, 1), (-13, -h * .5), (-10, -h), (-4, -h * .92), (0, -h * .97), (4 - 7 * g, -h * (.9 - .22 * g)), (4 - 2 * g, -h * .55), (3 - 6 * g, -h * .3), (3, 2)]; low = [(3, 2), (4 + 3 * g, -h * (.5 - .36 * g)), (4 + 2 * g, -h * (.9 - .55 * g)), (9, -h * (.95 - .47 * g)), (13, -h * (.9 - .52 * g)), (14, -h * .2), (12, 3)]
    plate(a, x + 3 * g, y, low, 20 * g); plate(a, x - 2 * g, y, tall, -7 * g)
    for i in range(8): X = x - 11 - 2 * g - h * .11 * g + i * 1.6; blade(a, X, y - h * (.95 - .02 * i) + 1, 4 + i * 5 % 4, 2 - i % 3, 'ngg' if i % 3 else 'ggl')
HOOKS = ((96, -26, 1.0, 1.6), (60, -17, .7, 1), (112, -40, .8, 1), (62, 15, .8, 1.4), (92, 27, .9, 1), (44, -36, .5, 1))
def bent(a, x, y, t=0, k=1.0, lit=None):             # air that lay before him is drawn back over and under him and bent in behind his fist: open hooks, each its own length, torn, thick where it turns
    for i, (far, off, f, w) in enumerate(HOOKS):
        if i > 1 + 5 * k: break
        off *= .3 + .7 * k; q = []; r = (10 + i * 6) * (.3 + .7 * k); s_ = -1 if off < 0 else 1
        for j in range(40):
            z = j / 39
            if z < .6: e = z / .6; X = x + far * k * (1 - e); Y = y + off * (1 - .35 * e ** 2)
            else: e = (z - .6) / .4 * math.pi * .62 * f; X = x - math.sin(e) * r; Y = y + s_ * (abs(off) * .65 * math.cos(e) ** 1 if e < math.pi / 2 else 0) + (s_ * -abs(math.cos(e)) * 5 if e > math.pi / 2 else 0)
            q.append((X, Y + 1.2 * math.sin(j / 4 + i)))
        ph = (t * 2 + i * 13) % 40
        for j in range(39):
            if (j + 40 - ph) % 40 < 5 + i or j < 3 * i % 7: continue
            W_n = max(1, round(w * (.35 + .9 * (j / 39) ** 1.5) + (.4 if j > 22 else 0))); [dot(a, X, Y + W_n, 'n') for X, Y in dots(q[j:j + 2])] if W_n > 1 else None; trace(a, q[j:j + 2], 'W' if j > 14 or W_n > 1 else 'y', W_n)
def swirl(a, x, y, r, skip=None, seed=5, k=1.0):     # all grass round him is pulled long toward the fist, the nearer the longer
    for X, Y, v, w in lattice(6.4, 4.4, seed):
        dx, dy = X - x, (Y - y) * SQ; d = math.hypot(dx, dy)
        if d > r * (.8 + .4 * w) or d < 11 or skip and skip(X, Y): continue
        f = (1 - d / (r * 1.25)) * k; n = 4 + round(9 * f); [dot(a, X + q - dx / d * j * 1.1, Y - dy / d * j * .42 - math.sin(j / n * 2.2) * 3.2 * (1 - .4 * f), ('gggW', 'nggg', 'ggWW')[int(v * 3)][4 * j // n]) for q in (0, 1) for j in range(n - q * 2)]
def parted(a, x0, x1, y, h, k=1.0, slope=0.0, seed=6, high=5):    # a line opens in the grass: a clean strip, blades on both its sides leaning off it
    xe = x0 + (x1 - x0) * k
    for x, Y, v, w in lattice(4.4, 3.2, seed):
        d = Y - y - (x - x0) * slope
        if x0 < x < xe and abs(d) < h * 2: f = 1 - abs(d) / (h * 2.2); blade(a, x, Y, 3 + round((high - 2) * f + 2 * w), math.copysign(5 * f, d) * (1 if x % 2 > 1 else .6) + 2, ('ngg', 'gg', 'ggW')[int(v * 3)]) if abs(d) > h * .4 else None
