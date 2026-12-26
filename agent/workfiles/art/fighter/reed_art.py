# reed_art.py: The Drawn Bow's drawn things. one matter for all: a sheet of wind, torn, with holes in it, loose straws flying apart from it
# (blow, breaker, whirl, flat); burst: where he lands; turf: what he kicks up; dent, combed: what stays on the ground
from scene import *
AIR = {1: ('W', 'y', 'y'), 2: ('W', 'y', 'y'), 3: ('W', 'y', 'p')}; STRAW = {1: 'so', 2: 'su', 3: 'Wy'}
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
def whirl(level=2, k=1, side=1, seed=3):                # what his two fists drag round while he turns, laid behind him: from over his head down to the fist ahead (side 1: right) a long torn sheet, to the one behind him a short one; never lower than his fists
    px = {}; lo, torn = ((.5, 0), (0, .08), (.1, .4), (.3, .7))[k]
    for s, a, r, w in ((side, 8, 23, 1), (-side, 38, 25, .7)): px.update(wind(ring(s * a, s * 94, r, (0, -14), .95), {1: 3, 2: 8, 3: 12}[level] * w, level, lo, 1, torn, seed + s, s, CLAWS[:2], 1 if level == 2 else 0, .6))
    return px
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
    px = {}; J = {1: ((-60, 11, 2), (-18, 15, 2.4), (22, 14, 2.4), (66, 10, 2), (180, 7, 1.6)), 2: ((-96, 12, 1.9), (-58, 18, 2.4), (-29, 23, 2.6), (-3, 15, 2.2), (24, 24, 2.6), (52, 17, 2.4), (94, 12, 1.9), (170, 9, 1.7), (-150, 8, 1.6)), 3: ((-112, 15, 2.2), (-74, 21, 2.7), (-44, 29, 3), (-16, 19, 2.5), (10, 28, 3), (38, 22, 2.8), (72, 18, 2.4), (118, 13, 2), (165, 11, 2), (-155, 10, 1.8))}[level]; T = {1: 'WWy', 2: 'WWso', 3: 'WWyp'}[level]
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
def dent(k=1, l=17, seed=5):                            # where he fell: the turf is pressed open along him, torn to its ends
    px = {}; L = l * (.6, 1, 1)[k]
    for x in range(-round(L) - 4, round(L) + 5):
        for y in range(-7, 8):
            d = math.hypot(x / L, y / 4.2) + (soft(x * .8 + seed, y * 1.4, seed) - .5) * .7
            if d < 1 and not (k == 2 and soft(x + 5, y, 4) < .5): px[x, y] = 'k' if d < .4 and k < 2 else 'w' if d < .72 else 'u' if y > 0 else 'g'
    return px
def combed(ph0, ph1, r=25, level=2, seed=6):            # the grass his wind has laid down: short strokes along the way he turned, two tones, with gaps
    px = {}; rnd = random.Random(seed)
    for i in range(int(abs(ph1 - ph0) / 7)):
        a = math.radians(ph0 + (ph1 - ph0) * rnd.random()); q = r * rnd.uniform(.62, 1.1); x, y = math.cos(a) * q, math.sin(a) * q * .42; g = math.degrees(math.atan2(-math.sin(a), -math.cos(a) * .42)); stick(px, x, y, g, 5, 'gg' if i % 3 else ('sg', 'sg', 'yg')[level - 1])
    return px
def motes(level, t=0, seed=4):                          # what is in the air round him while he only stands: 1 a few short bits of chaff low at his feet, 2 long straws that turn, 3 no straw: scraps of torn wind behind him
    px = {}; rnd = random.Random(seed)
    if level == 1: [stick(px, x, y - (t * .3 + i * 3) % 9, 60 + i * 50 + t * 6, 3, 'so') for i, (x, y) in enumerate(((-14, -1), (13, -2), (4, -1)))]
    if level == 2: [stick(px, x + 2 * math.sin(t * .15 + i), y - (t * .4 + i * 5) % 9, 20 + i * 65 + t * 8, 7, 'su') for i, (x, y) in enumerate(((-21, -3), (20, -1), (-25, -14), (27, -8)))]
    if level == 3:
        for i, (x, y) in enumerate(((-28, -30), (-30, -8), (19, -2))): x -= (t * .5 + i * 4) % 8; px.update(wind([(x, y + 1), (x + 5, y - 1), (x + 10, y + 1), (x + 15, y - 1)], 3.4, 3, seed=i + 2, claws=CLAWS[:1]))
    return px
