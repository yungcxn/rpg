# reed_art.py: The Drawn Bow's drawn things. one matter for all: a sheet of wind, torn, with holes in it, loose straws flying apart from it
# (blow, breaker, whirl, flat); burst: where he lands; turf: what he kicks up; dent, combed: what stays on the ground
from scene import *
AIR = {1: ('W', 'y', 'y'), 2: ('W', 'y', 'y'), 3: ('W', 'y', 'p')}; STRAW = {1: 'lg', 2: 'ug', 3: 'Wy'}
def line(P, n=80):                                      # a smooth way through points
    out = []; m = len(P) - 1
    for i in range(n + 1):
        u = min(m - .001, i / n * m); j = int(u); t = u - j; p = [P[max(0, min(m, j + k))] for k in (-1, 0, 1, 2)]
        out.append(tuple(.5 * (2 * p[1][z] + (p[2][z] - p[0][z]) * t + (2 * p[0][z] - 5 * p[1][z] + 4 * p[2][z] - p[3][z]) * t * t + (3 * p[1][z] - p[0][z] - 3 * p[2][z] + p[3][z]) * t ** 3) for z in (0, 1)))
    return out
def ring(d0, d1, r, at=(0, 0), flat=1.0, r1=None): return [(at[0] + math.sin(math.radians(lerp(d0, d1, i / 12))) * lerp(r, r1 or r, i / 12), at[1] - math.cos(math.radians(lerp(d0, d1, i / 12))) * lerp(r, r1 or r, i / 12) * flat) for i in range(13)]     # a way round a point, 0 up, + ahead
def whole(px, least=5):                                 # no lone crumbs: islands of fewer px go
    left = set(px); out = {}
    while left:
        q = [left.pop()]; isle = []
        while q: p = q.pop(); isle.append(p); near_ = [(p[0] + a, p[1] + b) for a in (-1, 0, 1) for b in (-1, 0, 1) if (p[0] + a, p[1] + b) in left]; left.difference_update(near_); q += near_
        if len(isle) >= least: out.update({p: px[p] for p in isle})
    return out
def stick(px, x, y, deg, l, tones='su'):                # a broken straw: straight, one bright half, no ink
    u = UPV(deg)
    for i in range(round(l * 2) + 1): px[round(x + u[0] * (i / 2 - l / 2)), round(y + u[1] * (i / 2 - l / 2))] = tones[0] if i < l * 1.3 else tones[1]
UPV = lambda deg: (math.sin(math.radians(deg)), -math.cos(math.radians(deg)))
CLAWS = ((0, .42, 1, 0), (.46, .74, .9, .25), (.78, 1, .8, .5))      # the sheet's lip: across from, to (0 its outer edge), where it ends, how far it curls in
def wind(P, w, level=2, lo=0.0, hi=1.0, torn=0.0, seed=1, side=1, claws=CLAWS, straws=0, split=.66):
    """one torn sheet of wind along the way P, from lo to hi, w px across: its outer edge (side) smooth, white and inked in broken strokes, the inner one ragged,
    holes with grass in them, its lip in uneven claws; torn 0 to 1 eats it from the tail. comes with its ink"""
    L = line(P, 160); N = len(L) - 1; far = [0]; T = AIR[level]; px, edge = {}, {}; rnd = random.Random(seed)
    for a, b in zip(L, L[1:]): far.append(far[-1] + math.dist(a, b))
    m = max(2, round(far[-1] * (hi - lo) * 2.2))
    for i in range(m + 1):
        t = i / m; z = min(N - .001, lerp(lo, hi, t) * N); n = int(z); a, b = L[max(0, n - 3)], L[min(N, n + 4)]; d = math.dist(a, b) or 1; u, v = (b[0] - a[0]) / d * side, (b[1] - a[1]) / d * side; x, y = lerp(L[n][0], L[n + 1][0], z - n), lerp(L[n][1], L[n + 1][1], z - n); s = lerp(far[n], far[n + 1], z - n)
        W = w * min(1, t * 1.7 + .12) * (.8 + .4 * soft(s * .7, 3, seed)); at = lambda o: (round(x - v * o), round(y + u * o))
        for h in range(round(W * 2) + 1):
            o = h / 2; k = o / W if W else 0; grain = soft(s * .45 + 50, o * 1.7, seed + 1)
            if t < k * .3 * (.4 + 1.2 * soft(o * 1.3, 7, seed)) + torn * (.35 + .5 * soft(o * 1.5, 1, seed)): continue
            if k > .22 and grain < .25 + .33 * torn + .1 * k: continue
            c = T[0] if k < .4 or grain > .8 else T[1] if k < .6 or level < 3 else T[2]
            if t <= split: px[at(o)] = c; continue
            for c0, c1, end, curl in claws:
                q = (t - split) / (end - split); mid = (c0 + c1) / 2; r = (c1 - c0) / 2 * (1 - max(0, q) ** 2.2) ** .8 if q < 1 else 0; e = k - mid
                if abs(e) <= r and q < 1: px[at(o + curl * w * q * q)] = c
        if t > torn * .6 + .04 and soft(s * .6, 9, seed + 2) > .33 and (t < split or t < claws[0][2] - .05): edge[at(-1)] = 'k'; edge[at(-.5)] = 'k'
        elif t >= split and soft(s, 5, seed) > .4: q = (t - split) / (claws[0][2] - split); edge[at(max(-1, W * (claws[0][1] / 2) * (1 - (1 - min(1, q) ** 2.2) ** .8) - 1))] = 'k'
    px = whole(px, 7); px = {**{p: c for p, c in edge.items() if any((p[0] + a, p[1] + b) in px for a in (-1, 0, 1) for b in (-1, 0, 1))}, **px}
    for i in range(straws):
        q = lerp(lo, hi, (i + .6) / straws); n = min(N - 1, int(q * N)); a, b = L[n], L[n + 1]; g = math.degrees(math.atan2(b[0] - a[0], a[1] - b[1])); o = (-5, w + 4)[i % 2] + rnd.uniform(-1, 1); d = math.dist(a, b) or 1; stick(px, a[0] - (b[1] - a[1]) / d * side * o, a[1] + (b[0] - a[0]) / d * side * o, g + rnd.uniform(-35, 35), rnd.choice((6, 7, 9)), STRAW[level])
    return px
def blow(d0, d1, r, k, level=2, at=(0, -4), seed=1):    # the way of a blow, d0 to d1 degrees round his feet. k 0 born, 1 peak, 2 torn, 3 last shreds
    lo, hi, torn = ((.35, .8, 0), (0, 1, 0), (.12, 1, .35), (.4, 1, .7))[k]
    return wind(ring(d0, d1, r, at), {1: 4, 2: 9, 3: 13}[level], level, lo, hi, torn, seed, 1 if d1 > d0 else -1, CLAWS[:1] if level == 1 else CLAWS, (0, 4, 5)[min(2, k)] if level == 2 else 0)
WAY = ((-23, 1), (-32, -10), (-36, -27), (-29, -45), (-11, -56), (11, -56), (27, -46), (35, -31))
LIP = ((0, .4, 1, 0), (.44, .72, .86, .5), (.76, 1, .7, .7))
def breaker(k, level=2, seed=4):                        # the wind he wound up stands behind him as one sheet and falls over his head on the foe. k 0 1 2 up, 3 breaks, 4 torn, 5 last
    top = (.3, .58, .86, 1, 1, 1)[k]; torn = (0, 0, 0, 0, .4, .75)[k]
    return wind(WAY, {1: 11, 2: 17, 3: 22}[level] * (.6, .85, 1, 1, 1, .9)[k], level, 0, top, torn, seed, 1, LIP, 6 if level == 2 else 0, .6)
def crest(k, X, level=2, high=15, seed=4, torn=.12):               # then he pulls it down: the whole crest tips over ahead of him, its lip on the foe X px ahead; what is left runs out over the grass. k 0 tips, 1 its lip is on it, 2 to 7 runs out
    w = {1: 11, 2: 17, 3: 22}[level]
    if k == 0: d = X - 40; return wind([(-27 + d * .2, -27), (-25 + d * .3, -42), (-12 + d * .5, -56), (9 + d * .7, -60), (29 + d * .9, -53), (42 + d, -38), (46 + d, -24)], w, level, 0, 1, 0, seed, 1, LIP, 0, .6)
    if k == 1: return wind([(X - 48, -36), (X - 42, -50), (X - 26, -59), (X - 8, -55), (X + 5, -41), (X + 8, -26), (X + 1, -high + 3)], w * .95, level, 0, 1, torn, seed, 1, LIP, 0, .6)
    q = (k - 2) / 5; a = 8 * (k - 2); return wind([(X - 14 + a, -lerp(19, 7, q)), (X - 2 + a, -lerp(17, 8, q)), (X + 10 + a, -lerp(9, 5, q)), (X + 24 + a, -2), (X + 40 + a, -1)], w * lerp(.55, .3, q), level, 0, 1, lerp(.1, .85, q), seed + k, 1, CLAWS[:level], 0, .6)
RUN = lambda k: 26 + 8 * (k - 2)                        # how far beyond that foe the run out has come at k
def whirl(ph, level=2, span=None, torn=0.0, r=30, seed=3, high=15):      # the wind his turn drags round him: an open sheet, its tail low on the turf, its head up at the fist behind him (ph 0 ahead, 90 to us, 180 behind, 270 away). gives (away half, near half)
    span = span or {1: 130, 2: 175, 3: 215}[level]; g = [ph + 180 - span + span * i / 20 for i in range(21)]; P = [(math.cos(math.radians(a)) * lerp(r, 21, i / 20), lerp(2, -high, (i / 20) ** 1.25) + math.sin(math.radians(a)) * lerp(r, 21, i / 20) * .3) for i, a in enumerate(g)]
    px = wind(P, {1: 4, 2: 6.5, 3: 8.5}[level], level, 0, 1, torn, seed, 1, CLAWS[:2], 0, .75); far, near_ = {}, {}
    for p, v in px.items(): i = min(range(21), key=lambda i: (P[i][0] - p[0]) ** 2 + (P[i][1] - p[1]) ** 2); (near_ if math.sin(math.radians(g[i])) > .12 else far)[p] = v
    return far, near_
def airbow(stage, level=2, seed=1, shut=0.0, grown=1.0):           # (grown below 1: it is born)  what he draws: the air ahead of him bends to a bow, taller by the stage; its middle at the fist ahead. shut 1: loosed, it springs flat
    r = (0, 20, 25, 30)[stage]; h = (0, 30, 47, 62)[stage] * grown; return wind(ring(90 - h, 90 + h, r, (22 - r + shut * 5, -18), 1, r), (0, 2.6, 4, 5.5)[stage] * (.4 + .6 * grown) * (.8 + .1 * level), level, .1 * shut, 1 - .1 * shut, .5 * shut, seed, 1, CLAWS[:1], 0, .8)
def shaft(k, level=2, l=30, w=8, seed=1):               # torn air as a head: its tip at 0, both edges bend back, hollow behind, its tail in rags. k its age
    def fn(u, v):
        q = -u / l
        if q < 0 or q > 1: return
        h = w * (q + .01) ** .62 + .6; d = abs(v) / h; n = soft(u * .5 + k * 4, v * 1.3 + 20, seed)
        if d > 1 or d < min(.86, (q - .1) * 1.9) or n < (q - .35) * 1.15: return
        return AIR[level][0] if d > .72 or q < .22 else AIR[level][1] if d > .4 or level < 3 else AIR[level][2]
    return whole(shape(fn, 0, (l, w)), 6)
def clods(k, level=2, seed=3):                          # where he left the ground: clods hop up and fall straight down again. k 0 to 7
    rnd = random.Random(seed); px = {}
    for i in range((0, 3, 4, 5)[level]):
        x = (-9, 6, -2, 11, -15)[i]; top = rnd.uniform(6, 11) * (.8 + .15 * level); t = (k + 1) / 8; y = -4 * top * t * (1 - t)
        for a, b, c in ((-1, 0, 'u'), (0, 0, 'w'), (1, 0, 'w'), (0, -1, 'g'), (-1, -1, 'g'), (1, -1, 'l' if i % 2 else 'g')) + (((2, 0, 'w'), (0, 1, 'w')) if i % 2 == 0 else ()): px[round(x) + a, round(y) + b - 1] = c
    return px
SLABS = ((-23, 0, 11, 9, -26), (25, 1, 12, 8, 34), (36, -3, 8, 9, -12), (-34, 3, 9, 5, -58), (-43, -2, 8, 7, 14), (47, 3, 9, 4, 40))
def slab(x, y, w, h, lean, sink, seed):                 # one torn slab of sod tipped up out of the turf, with its ink: grass on its top edge, its broken face lit, the side away from the light dark
    px = {}; u, v = UPV(lean); R = w + h
    for a in range(-R, R + 1):
        for b in range(-R, 1):
            up = a * u + b * v; al = -a * v + b * u; e = soft(up * .9 + seed * 9, 4, seed) * 2.6 - 1.3; t = h + soft(al * .8 + 30, seed * 7, seed) * 3.6 - 1.8
            if not (-w / 2 + e <= al <= w / 2 + e and -4 <= up <= t) or b + sink > 0: continue
            px[x + a, y + b + round(sink)] = 'g' if up > t - 1.3 else 'l' if up > t - 2.3 else 'w' if al > w * .22 + e or soft(al * 1.2, up * .7 + 60, seed) > .74 else 'u'
    return ink(px)
def rift(k, level=3, seed=2, n=None):                   # the turf bursts where he comes down: a few torn slabs of sod tip up to both sides of him, one leaning on another, never before him; clods fly; they sink again. k 0 to 5. with its ink
    px = {}; n = n or {1: 3, 2: 4, 3: 6}[level]; s = (.4, 0, 0, .25, .5, .75)[k]
    for i in sorted(range(n), key=lambda i: (SLABS[i][1], -abs(SLABS[i][0]))): x, y, w, h, a = SLABS[i]; px.update(slab(round(x * (.88 + .04 * level)), y - 1, w, h, a * (.5 if k == 0 else 1), s * (h + 5), i + seed))
    for i in range(n - 1 if k < 4 else 0):
        x = (-29, 30, -41, 42, 18)[i] * (.7 + .16 * k); y = -(6, 14, 14, 5)[k] - (i * 5 % 7); q = {}
        for a, b, c in ((0, 0, 'u'), (1, 0, 'w'), (0, 1, 'w'), (1, 1, 'w'), (0, -1, 'g'), (1, -1, 'g')) + (((-1, 0, 'u'), (2, 0, 'w'), (2, -1, 'g')) if i % 2 else ()): q[round(x) + a, round(y) + b] = c
        px.update(ink(q))
    return px
def furrow(l, k, seed=1): return {(-x, y + dy): 'w' if y == 0 else 'u' for dy in (-1, 2) for x in range(round(l)) for y in (0, 1) if soft(x, dy * 3 + y, seed) > .28 + .2 * k}      # his soles were shoved over the grass
def flat(l, k, level=2, seed=2):                        # over the back of him who flies flat: one sheet from ahead of his head back past his heels, bowed; never out of his end
    return wind([(-l, 2), (-l * .66, -4), (-l * .3, -9), (4, -11), (17, -6)], {1: 3, 2: 7, 3: 10}[level], level, (.6, 0, .1, .3)[k], 1, (0, 0, .4, .75)[k], seed, 1, CLAWS[:1] if level == 1 else CLAWS, 3 if level == 2 else 0)
def lick(px, at, ang, l, w, tones, curl=0, seed=0):     # one torn tongue: fat a third up, thin at the end, its tip bent; tones light to dark
    a = math.radians(ang); n = max(2, round(l * 2)); ca, sa = math.cos(a), math.sin(a)
    for i in range(n + 1):
        q = i / n; h = w * (math.sin(min(1, q * 1.5 + .22) * math.pi * .5) * (1 - q) ** .75) * 1.25; o = curl * q * q * l * .5; cx = at[0] + ca * q * l - sa * o; cy = at[1] + sa * q * l + ca * o
        for j in range(-round(h * 2), round(h * 2) + 1):
            v = j / 2
            if abs(v) > h: continue
            m = q * .85 + abs(v) / (h + .01) * .45; p = (round(cx - sa * v), round(cy + ca * v)); c = min(len(tones) - 1, int(m * len(tones) * .86))
            if p not in px or tones.find(px[p]) > c: px[p] = tones[c]
    return px
def burst(k, ang, level=2, size=1.0, seed=2):           # where he lands: it parts to both sides of the blow, long splinters ahead, little behind. k 0 white, 1 peak, 2 hollow, only its ends
    px = {}; J = {1: ((-60, 11, 2), (-18, 15, 2.4), (22, 14, 2.4), (66, 10, 2), (180, 7, 1.6)), 2: ((-96, 12, 1.9), (-58, 18, 2.4), (-29, 23, 2.6), (-3, 15, 2.2), (24, 24, 2.6), (52, 17, 2.4), (94, 12, 1.9), (170, 9, 1.7), (-150, 8, 1.6)), 3: ((-112, 15, 2.2), (-74, 21, 2.7), (-44, 29, 3), (-16, 19, 2.5), (10, 28, 3), (38, 22, 2.8), (72, 18, 2.4), (118, 13, 2), (165, 11, 2), (-155, 10, 1.8))}[level]; T = {1: 'WWy', 2: 'WWyb', 3: 'WWyp'}[level]
    for i, (a, l, w) in enumerate(J):
        g = a + ang; L = l * size * (.55, 1, 1.12)[k]
        if k < 2: lick(px, (0, 0), g, L, w * size * (1.3, 1, 1)[k], T if k else 'WWW', (-.3 if a < 0 else .3))
        elif i % 2 == 0: u = (math.cos(math.radians(g)), math.sin(math.radians(g))); lick(px, (u[0] * L * .6, u[1] * L * .6), g, L * .5, w * .75, T[1:], (-.5 if a < 0 else .5))
    if k and level > 1:
        rnd = random.Random(seed); [stick(px, math.cos(math.radians(ang + a)) * r * size, math.sin(math.radians(ang + a)) * r * size, ang + a + 90 + rnd.uniform(-40, 40), 5, STRAW[level]) for a, r in ((-78, 17 + 3 * k), (40, 18 + 3 * k), (8, 21 + 3 * k))]
    return px
def turf(k, level=2, way=-1, seed=3):                   # his heels leave the ground: sods and torn blades go up and back in a low fan. k 0 1 2 3
    rnd = random.Random(seed); px = {}; n = {1: 4, 2: 7, 3: 9}[level]
    for i in range(n):
        a = math.radians(18 + 118 * (i + .5) / n); l = (6, 14, 18, 19)[k] * rnd.uniform(.6, 1.15) * (1 if level < 3 else 1.25); x, y = way * math.cos(a) * l, -math.sin(a) * l * .8 + (0, 0, 2, 6)[k]
        if y > 0: continue
        if i % 3 == 1: px.update({(round(x) + p, round(y) + q): 'w' if q > 0 else 'u' if p < 1 else 'g' for p in (-1, 0, 1, 2) for q in (-1, 0, 1) if not (abs(p - .5) > 1 and q)})
        else: stick(px, x, y, way * (90 - math.degrees(a)) + rnd.uniform(-30, 30) + k * 25, 6 if k < 3 else 4, 'lg' if i % 2 and level == 1 else 'gg' if i % 2 else STRAW[level])
    return px
def dent(k=1, l=17, seed=5):                            # where he fell: the turf is trodden open, flat: dark grass laid flat, a few torn strokes of navy in its middle (brown was a dung heap), a ragged edge, never a hole
    px = {}; L = l * (.6, 1, 1)[k]
    for x in range(-round(L) - 5, round(L) + 6):
        for y in range(-6, 7):
            d = math.hypot(x / L, y / 3.4) + (soft(x * .7 + seed, y * 1.5, seed) - .5) * 1.15; m = soft(x * .55 + 40, y * 1.3 + 9, seed + 1)
            if d < 1 and m > (.2, .2, .45)[k]: px[x, y] = 'g' if d > .5 or m > .6 or (x + y * 2) % 5 == 0 else 'n'
    return px
def combed(ph0, ph1, r=25, level=2, seed=6):            # the grass his wind has laid down: short strokes along the way he turned, two tones, with gaps
    px = {}; rnd = random.Random(seed)
    for i in range(int(abs(ph1 - ph0) / 7)):
        a = math.radians(ph0 + (ph1 - ph0) * rnd.random()); q = r * rnd.uniform(.62, 1.1); x, y = math.cos(a) * q, math.sin(a) * q * .42; g = math.degrees(math.atan2(-math.sin(a), -math.cos(a) * .42)); stick(px, x, y, g, 5, 'gg' if i % 3 else ('ug', 'ug', 'yg')[level - 1])
    return px
def motes(level, t=0, seed=4):                          # what is in the air round him while he only stands: 1 a few short bits of chaff low at his feet, 2 long straws that turn, 3 no straw: scraps of torn wind behind him
    px = {}; rnd = random.Random(seed)
    if level == 1: [stick(px, x, y - (t * .3 + i * 3) % 9, 60 + i * 50 + t * 6, 3, 'so') for i, (x, y) in enumerate(((-14, -1), (13, -2), (4, -1)))]
    if level == 2: [stick(px, x + 2 * math.sin(t * .15 + i), y - (t * .4 + i * 5) % 9, 20 + i * 65 + t * 8, 7, 'su') for i, (x, y) in enumerate(((-21, -3), (20, -1), (-25, -14), (27, -8)))]
    if level == 3:
        k = t % 40; px.update(wind([(-34 - k * .4, -9), (-26 - k * .4, -13), (-17 - k * .4, -12), (-9 - k * .4, -16)], 5, 3, .0 if k > 5 else .5, 1, max(0, k - 8) / 26, 5, 1, CLAWS[:2]))
    return px
