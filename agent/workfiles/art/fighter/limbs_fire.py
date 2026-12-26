# limbs_fire.py: the fire of the Five Limbs. a flame is a field of discs along bent spines (hot and wide at its root, thin and dark at its
# torn tip), all tongues of one fire share one edge. every element is px {(x, y): letter} by its age, round its own root; x ahead, y down
from scene import *
RAMPS = {1: 'soorr', 2: 'Wsorw', 3: 'Wsorr'}
class Fire:
    """discs gathered, then burnt to px. add(x, y, r, heat); tongue(): a bent spine; out(): px, not yet inked"""
    def __init__(s, t=0, seed=0): s.d, s.t, s.seed, s.f = [], t, seed, {}
    def add(s, x, y, r, h): s.d.append((x, y, r, h)) if r > .3 else None; return s
    def tongue(s, at, ang, L, w, h0=1, h1=.25, sway=.16, curl=0, ph=0, fat=.25):      # fat: where along it is widest
        n = max(3, round(L * 1.3)); x, y = at; a = math.radians(ang)
        for i in range(n + 1):
            q = i / n; b = a + math.radians(curl) * q + math.sin(q * 5.2 - s.t * .75 + ph) * sway * 3 * q; g = (.72 + .28 * q / fat) if q < fat else (1 - (q - fat) / (1 - fat)) ** 1.1
            s.add(x, y, w / 2 * g, lerp(h0, h1, q ** .8)); x += math.cos(b) * L / n; y += math.sin(b) * L / n
        return x, y
    def blaze(s, at, ang, L, w, h0=1, n=2, ph=0, curl=0, bits=True, sway=.16):        # a fire that lives: one tongue, others that climb it and tear off
        s.tongue(at, ang, L * (1 + .1 * math.sin(s.t * .9 + ph)), w, h0, .22, sway, curl, ph); a = math.radians(ang); u, v = math.cos(a), math.sin(a)
        for j in range(n):
            k = (s.t / 11 + j / n + ph * .16) % 1; side = 1 if (j + int(s.t / 11 + j / n + ph * .16)) % 2 else -1; o = w * .3 * side; q = .02 + k * .45
            s.tongue((at[0] + u * L * q - v * o, at[1] + v * L * q + u * o), ang + side * (34 - 16 * k), L * (.62 - .3 * k), w * (.5 - .22 * k), h0 * .85, .2, sway, -side * 30, ph + j)
        if bits and L > 7:
            k = (s.t / 7 + ph) % 1; r = w * .2 * (1 - k); d = L * (1.12 + .4 * k); o = math.sin(ph + s.t // 7) * w * .3
            if r > .5: s.tongue((at[0] + u * d - v * o, at[1] + v * d + u * o), ang, 2.5, r * 2, .4, .1)
    def band(s, way, W, side=1, teeth=5, lean=1.1, h0=1.08, h1=.5, tail=0, nose=.2, ph=0, slant=38):     # fire like torn cloth: way(q) its hot clean edge, off the other side sharp tongues that lag behind; head at q 1
        P = [way(i / 60) for i in range(61)]; L = sum(math.dist(p, q) for p, q in zip(P, P[1:])); n = max(8, round(L * 1.6)); dirs = {}
        def at(q): x, y = way(q); u, v = way(max(0, q - .02)), way(min(1, q + .02)); d = math.hypot(v[0] - u[0], v[1] - u[1]) or 1; return x, y, (v[0] - u[0]) / d, (v[1] - u[1]) / d
        size = lambda z: W * z ** .8 * min(1, (1 - z) / nose + .1) ** .7
        for i in range(n + 1):
            z = i / n; q = lerp(tail, 1, z); x, y, dx, dy = at(q); w = size(z) * .5
            for m in range(round(w * 2) + 1): o = m / 2; r = o / max(1, w); X, Y = round(x - dy * side * o), round(y + dx * side * o); s.f[X, Y] = max(s.f.get((X, Y), 0), lerp(h1, h0, z ** .7) * (1 - .42 * r))
        k = (s.t * .09 + ph) % 1
        for j in range(teeth + 1):
            z = (j + 1 - k) / (teeth + .4)
            if not .06 < z < .97: continue
            x, y, dx, dy = at(lerp(tail, 1, z)); w = size(z); a = math.degrees(math.atan2(-dy, -dx)) - side * slant * (1 + .3 * (noise2(j + s.t // 11, 2, s.seed) - .5)); o = w * .15
            s.tongue((x - dy * side * o, y + dx * side * o), a, w * (.95 + .5 * noise2(j, 5, s.seed)) + 2, w * .5 + 1.2, lerp(h1, h0, z) * .8, .2, .05, side * 14 * lean, j, .1)
        return s
    def arc(s, c, R, a0, a1, w, h0=1.08, teeth=5, flat=1, tail=.0, ph=0):        # a blow's way burning: sharp at both ends, its outer edge clean
        s.band(lambda q: (c[0] + math.cos(math.radians(lerp(a0, a1, q))) * R, c[1] + math.sin(math.radians(lerp(a0, a1, q))) * R * flat), w, 1 if a1 > a0 else -1, teeth, tail=tail, h0=h0, ph=ph, slant=66, lean=-1.5, nose=.3)
    def out(s, ramp=2, tear=0, cool=0):               # tear 0..1: eaten from the cold end; cool: heat taken off everywhere
        f = s.f; R = RAMPS.get(ramp, ramp)
        for x, y, r, h in s.d:
            for a in range(math.floor(x - r), math.ceil(x + r) + 1):
                for b in range(math.floor(y - r), math.ceil(y + r) + 1):
                    d = math.hypot(a - x, b - y) / r
                    if d <= 1: v = h * (.42 + .58 * min(1, (1 - d) * 1.45)); f[a, b] = max(f.get((a, b), 0), v)
        px = {}
        for (a, b), v in f.items():
            if tear and soft(a + s.seed * 7, b + s.t * .6, s.seed) * .8 + v * .5 < tear * 1.25: continue
            v -= tear * .3; v = v - cool if ramp != 3 else v * 1.12 - cool; px[a, b] = R[0] if v > .86 else R[1] if v > .68 else R[2] if v > .5 else R[3] if v > .13 else R[4]
        return clean(px)
def clean(px):                                      # no lone px, no hole of one px
    for _ in range(2): px = {p: c for p, c in px.items() if sum((p[0] + a, p[1] + b) in px for a, b in N4) >= 1 and sum((p[0] + a, p[1] + b) in px for a in (-1, 0, 1) for b in (-1, 0, 1)) >= 4}
    for (x, y) in {(x + a, y + b) for x, y in px for a, b in N4} - set(px):
        q = [px[x + a, y + b] for a, b in N4 if (x + a, y + b) in px]
        if len(q) >= 4: px[x, y] = q[0]
    left = set(px)
    while left:                                      # crumbs under 7 px are dropped: what flies off is drawn as an ember
        q = [left.pop()]; one = set(q)
        while q: x, y = q.pop(); n = {(x + a, y + b) for a, b in N4} & left; left -= n; one |= n; q += n
        if len(one) < 7: [px.pop(p) for p in one]
    return px
def life(t, birth, hold, end): return (t / birth, 0) if t < birth else (1, 0) if t < birth + hold else (1, min(1, (t - birth - hold) / end))
SIZES = {1: (8, 5), 2: (12, 6.5), 3: (17, 8), 4: (22, 10), 5: (28, 12)}
def licks(size, t, ang=-90, ph=0, level=2, grow=1, tear=0):       # the fire on a limb, five sizes
    L, w = SIZES[size]; F = Fire(t, int(ph * 5)); k = EASE['out'](min(1, grow)); m = math.sin(t * .7 + ph)
    if size == 1: F.tongue((0, 1), ang - 14 + 4 * m, L * 1.25 * k, w * .9, 1.05, .3, .05, 95 + 14 * m, ph, .2); F.tongue((-1, 1), ang - 30, L * .6 * k, w * .5, .9, .3, .1, 20, ph, .2); return F.out(level, tear)
    F.tongue((0, 1), ang + 5 * m, L * k, w * .95, 1.05, .3, .13, 16 * m, ph, .22)
    for j in range(1 + size):                        # each a spike of its own, born at the root, climbing, thin at last
        q = (t / 12 + j * .618 + ph * .3) % 1; g = 1 if j % 2 else -1; a = math.radians(ang); o = g * w * (.2 + .16 * (j // 2) * .6); d = L * .42 * q
        F.tongue((-math.sin(a) * o + math.cos(a) * d, math.cos(a) * o + math.sin(a) * d + 1), ang + g * (30 - 12 * q), L * k * (.62 - .3 * q), w * (.62 - .25 * q), .95 - .2 * q, .25, .12, -g * 38, j + ph, .15)
    return F.out(level if size < 4 else 3, tear)
def ball(tails, t, level=2, grow=1, tear=0, seed=3):   # the thrown fire: a breaking crest round a white heart, one long burning end behind it for each limb it took along
    R = {1: 5, 2: 6, 3: 6.6}[level] * (.35 + .65 * grow); F = Fire(t, seed); F.add(R * .1, 0, R * .84, 1.3); F.add(-R * .6, 0, R * .8, .8); F.tongue((0, 0), 0, R * 1.35, R * 1.5, 1.3, 1.1, 0, 0, 0, .3)
    for j, (a, l) in enumerate(((50, 1.2), (92, 1.5), (132, 1.25))):     # the mane: fire swept back off the prow
        for g in (-1, 1): b = math.radians(a); F.tongue((math.cos(b) * R * .7, g * math.sin(b) * R * .72), g * (a + 62 - j * 14 + 6 * math.sin(t * .8 + j + g)), R * l * (1 + .15 * math.sin(t * .9 + j * 2 + g)), R * .85, .85, .3, .06, g * 26, j + g, .12)
    for j in range(tails):                           # they wave one after the other
        o = (j - (tails - 1) / 2) / max(1, tails - 1) * 2 if tails > 1 else 0; L = (17 + 2.5 * tails + 4 * math.sin(t * .6 + j * 2.1)) * grow
        for i in range(41): q = i / 40; F.add(-R * .3 - L * q, o * R * (.62 + (.62 + .16 * tails) * q ** .8) + math.sin(q * 5.5 - t * .7 + j * 2.2) * 1.5 * q, (R * .46 - tails * .16) * (1 - q) ** .7 + .4, .98 - .75 * q)
    return F.out(3 if level == 3 else 2, tear)
def strikes(kind, t, level=2):                      # what each limb of the fireball does when it lands: 0 fist, 1 elbow, 2 shin, 3 heel, 4 head
    k = min(1, (t + 1) / 3); tear = max(0, (t - 4) / 5); F = Fire(t, kind + 2); gone = max(0, (t - 3) * .12)
    if kind == 0: return dart(t, 3, level, tear, .5 + .5 * k)
    elif kind == 1: F.arc((-6, 6), 17, 70, 70 - 165 * k, 10, teeth=4, tail=gone)
    elif kind == 2: F.arc((0, -6), 20, 175, 175 - 170 * k, 11, teeth=5, flat=.45, tail=gone)
    elif kind == 3: F.arc((-10, 2), 19, -140, -140 + 170 * k, 11, teeth=4, tail=gone)
    else: [F.arc((0, 10), 15, -90 + g * 88, -90 + g * (88 - 86 * k), 12, teeth=3, tail=gone) for g in (-1, 1)]
    return F.out(3 if level == 3 else 2, tear)
def coil(turns, H, t, k=1, level=2, tear=0, R=13, spin=0, clear=99):     # the rising fire, a turn a limb: a burning band that winds up behind him; at most two and a half turns stand, each older one wider, tilted and torn. clear: from this height up nothing passes before him. (behind him, before him)
    out = [Fire(t, 4), Fire(t, 4)]; N = round(60 * turns + 20)
    for i in range(N + 1):
        q = i / N
        if q > k: break
        age = (k - q) * turns; a = math.tau * turns * (q - 1) + .9 + spin; z = math.sin(a); m = q * turns * 5.5 - t * .2; g = m % 1; cut = noise2(int(q * turns * 7), 11)
        if age > 2.5 or (z > 0 and abs(math.cos(a)) < .9 and q * H > clear) or cut < (age - .9) * .26 + tear * .55: continue
        n = q * turns; r = R * (.62 + .2 * age); x, y = math.cos(a) * r, -q * H + z * (2.6 + age) + math.cos(a) * r * .36 * math.sin(n * 2.4 + 1); F = out[z > 0]; hot = max(0, 1 - age * .42)
        w = (4 + 7 * q) * (.7 + .6 * noise2(int(m), 3)) * min(1, q * 5 + .15) * min(1, (k - q) * 9 + .35) * (.12 + .88 * g ** 1.8) * (.45 if z > .3 else 1) * (1 - .16 * age)
        for j in range(round(w * 2) + 1): o = j / 2; e = o / max(1, w); X, Y = round(x + math.cos(a) * o * .55 + math.sin(a) * o * .4), round(y - o); v = (.42 + .55 * hot) * (1 - .8 * e ** .9); F.f[X, Y] = max(F.f.get((X, Y), 0), v)
        F.add(x, y - .4, .9 + .7 * hot, .42 + .62 * hot)
    B, A = (F.out(3 if level == 3 else 2, tear * .8) for F in out); return ink(B), {p: c for p, c in ink(A).items() if c != 'k' or p not in B}
def sail(t, size, H, k=1, level=2, tear=0):          # b's rise: the one fire drawn up behind his back by the fist, a torn sail, its clean edge toward him, all its ends on the far side; H: how high the fist is
    L, w = SIZES[size]; F = Fire(t, 12); W = w * 1.5 + 2; at = lambda q: tuple((1 - q) ** 3 * a + 3 * q * (1 - q) ** 2 * b + 3 * q * q * (1 - q) * c + q ** 3 * d for a, b, c, d in ((13, -15 - size, -13 - size, 5), (-1, 3, -H * .82, -H)))
    F.band(lambda q: at(q * k), W * .72, -1, 3 + size, 1.2, tail=min(.8, tear * .9), nose=.22, slant=-26, h1=.45)
    for j, (q, l) in enumerate(((.3, .7), (.44, 1.1), (.58, .8), (.72, 1.2), (.86, .7))[5 - size if size < 5 else 0:]):     # the ends that go up on their own once it tears
        if q * k > tear * .8: x, y = at(q * k); F.tongue((x - W * .22, y), -132 - 10 * (1 - q) + 7 * math.sin(t * .8 + j * 2), (L * .5 + 7) * l * k, w * .56, .84, .2, .06, 44, j, .14)
    return {p: c for p, c in F.out(3 if size > 3 else level, tear * .8).items() if p[1] < 2}
def crest(t, k=1, level=2, tear=0, L=20):           # the flame off the risen fist: up, then breaking over ahead like a wave
    F = Fire(t, 6); F.add(0, 0, 3.6 * k, 1.05); F.tongue((-1, 1), -112, L * 1.25 * k, 9, 1.1, .25, .03, 128, 0, .3)
    for j, (a, l, c) in enumerate(((-150, .55, 60), (-128, .7, 50), (-40, .4, 40))): F.tongue((-1, 0), a + 5 * math.sin(t * .8 + j), L * l * k, 5.5, .9, .2, .06, c, j, .15)
    return F.out(3 if level == 3 else 2, tear)
def chop(t, level=2, R=23, a0=-160, a1=25, n=4):    # the heel's way down
    k = min(1, (t + 1) / n); F = Fire(t, 8); F.arc((0, 0), R, a0, lerp(a0, a1, k), 13 if level < 3 else 16, teeth=5, tail=max(0, (t - 1) * .11)); return F.out(3 if level == 3 else 2, max(0, (t - n) / 7))
def splash(t, level=2, W=24):                        # where it lands: fire pressed out flat to both sides, up at its ends
    k = EASE['out'](min(1, (t + 1) / 4)); F = Fire(t, 9); d = max(0, t - 5) / 6; F.add(0, 0, 4.5 * k * (1 - d), 1.05)
    for g in (-1, 1):
        for j, (x, a, l, z) in enumerate(((.08, 12, .62, 6), (.3, 30, .78, 6.5), (.55, 50, .74, 6), (.78, 68, .6, 5))): F.tongue((g * W * x * k, 0), -90 + g * (a + 5 * math.sin(t * .8 + j)), W * l * k * (1 - .5 * d), z * (1 - .4 * d), 1.1 - .12 * j, .22, .06, -g * 34, j * 2 + g, .16)
    return {p: c for p, c in F.out(3 if level == 3 else 2, max(0, (t - 5) / 7)).items() if p[1] < 3}
CRACK = ((0, 0, 13, -1), (13, -1, 25, 2), (4, 0, 12, 5), (15, 0, 21, -5), (0, 0, -6, 1), (25, 2, 34, 0), (12, 5, 17, 5), (21, -5, 28, -6), (25, 2, 29, 5))
def cracks(t, size=1.0):                             # the turf broken open: a jagged dark crack, fire in it that dies from the ends in
    px = {}; k = min(1, (t + 1) / 3); hot = max(0, 1 - max(0, t - 8) / 26)
    for j, (a, b, c, d) in enumerate(CRACK):
        n = round(math.hypot(c - a, d - b) * 1.5); first = j < 5
        for i in range(n + 1):
            q = i / n
            if (q * .6 if first else .6 + q * .4) > k: break
            w = (1.6 - q * .8) if first else .7; o = (noise2(i // 3, j, 5) - .5) * 3; x, y = round((a + (c - a) * q) * size), round((b + (d - b) * q) * size + o * (0 < i < n) * .8)
            for v in range(-1, 2 if w > 1 else 1): px.setdefault((x, y + v), 'k' if w > 1 or v == 0 else 'w'); 
            far = math.hypot(x, y * 2) / 34 / size
            if w > .9 and far < hot: px[x, y] = 'W' if far < hot - .75 else 's' if far < hot - .45 else 'o' if far < hot - .2 else 'r'
    for (x, y) in {(x, y + 1) for x, y in px} - set(px): px[x, y] = 'g'
    return px
def leap(a, b, k, size, t, level=2, h=9):                 # the fire jumps from the limb at a to the limb at b, k 0..1 on its way
    F = Fire(t, 5); L, w = SIZES[size]; h += size * 1.5; q0, q1 = max(0, k * 1.5 - .62), min(1, k * 1.5 + .05); at = lambda q: (lerp(a[0], b[0], q), lerp(a[1], b[1], q) - math.sin(q * math.pi) * h)
    F.band(lambda z: at(lerp(q0, q1, z)), w * 1.5, 1 if b[0] > a[0] else -1, 3, -1.5, nose=.3, slant=60); return F.out(level if size < 4 else 3)
def runner(t, size, level=2, tear=0, grow=1):        # thrown off the heel: a fin of fire that runs along the ground, its teeth blown back
    L, w = SIZES[size]; F = Fire(t, 7); H = (7 + L * .72) * grow; n = 4 + size; F.add(0, -2, 3 * grow, 1.15)
    for j in range(n): q = j / (n - 1); F.tongue((3 - q * H * 1.5, -.5), -126 - q * 30 + 7 * math.sin(t * .9 + j * 1.4), H * (1.05 - .55 * q) * (1.05 if j % 2 == 0 else .68) * (.88 + .24 * noise2(j, t // 3, 2)), 6.4 + size * .5 - q * 3, 1.15 - .45 * q, .22, .08, 42, j * 1.7, .16)
    F.tongue((6, -1), 180, H * 2.1, 4, 1.15, .3, .02, fat=.1); return {p: c for p, c in F.out(level if size < 4 else 3, tear).items() if p[1] <= 1}
def dart(t, size, level=2, tear=0, grow=1):          # thrown off the fist: a spear of fire, barbs swept back
    L, w = SIZES[size]; F = Fire(t, 8); l = (12 + L) * grow; F.tongue((-l, 0), 0, l + 8, w * .46, .3, 1.25, .05, 0, 1, .8)
    for j in range(2):
        for g in (-1, 1): F.tongue((4 - j * l * .42, g * .5), g * (140 + 5 * math.sin(t + j)), (w * 1.3 + 4) * (1 - .25 * j) * grow, w * .46, 1.1 - .2 * j, .25, .02, g * 12, j, .12)
    return F.out(level if size < 4 else 3, tear)
def fan(t, size, level=2, tear=0):                   # thrown off the elbow: short and wide, five tongues from one root
    L, w = SIZES[size]; F = Fire(t, 9); k = EASE['out'](min(1, (t + 1) / 3)); F.add(2, 0, w * .4, 1.05)
    for j in range(-2, 3): F.tongue((1, j), j * 31, (L * .95 + 6) * k * (1 - abs(j) * .13), w * .72, 1.08, .3, .08, -j * 16, j, .3)
    return F.out(level if size < 4 else 3, tear)
def tips(t, ph, ang, L, level=3):                    # what burns on a wrap at rest: two or three short torn points
    F = Fire(t, int(ph * 7))
    for j, (o, l, w) in enumerate(((-1.8, .74, 3.2), (.3, 1.05, 3.8), (2, .6, 2.8))): F.tongue((o, 1), ang + o * 7 + 6 * math.sin(t * .6 + ph + j * 2), L * l * (.8 + .3 * noise2(j, t // 5, int(ph * 3))), w, .95, .2, .05, 0, j, .1)
    return F.out(level)
def pierced(t, level=2, size=4):                     # a blow stamped through a body: the fire comes out at its back
    F = Fire(t, 3); g = EASE['out'](min(1, (t + 1) / 3)); L, w = SIZES[size]; [F.tongue((0, j * 2.4), j * 21 - 8, (L * 1.2 - abs(j) * 5) * g, w * .85 - abs(j), 1.1, .25, .06, -j * 14 - 10, j, .25) for j in (-2, -1, 0, 1, 2)]; return F.out(3 if level == 3 else 2, max(0, t - 4) / 6)
