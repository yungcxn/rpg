# reed_art.py: The Bent Reed's drawn things. one matter for all: a thin sheet of wind, ripped along its way into strands with grass between them, straws riding in it
# (blow, breaker, sickle, flat); burst: where he lands; turf: what he kicks up; dent, combed: what stays on the ground
from scene import *
AIR = {1: ('W', 'y', 'b'), 2: ('W', 's', 'o'), 3: ('W', 'y', 'b')}; STRAW = {1: 'so', 2: 'su', 3: 'Wp'}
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
def stick(px, x, y, deg, l, tones='su'):                # a broken straw: straight, one bright half
    u = UPV(deg)
    for i in range(round(l * 2) + 1): px[round(x + u[0] * (i / 2 - l / 2)), round(y + u[1] * (i / 2 - l / 2))] = tones[0] if i < l * 1.3 else tones[1]
UPV = lambda deg: (math.sin(math.radians(deg)), -math.cos(math.radians(deg)))
def sheet_(P, w, level=2, lo=0.0, hi=1.0, torn=0.0, n=4, seed=1, straws=6, side=1, fat=2.6, flare=0.0):
    """wind along the way P from lo to hi: n strands over a width of w, the outermost (side) the longest, its head fat and white; torn 0 to 1 eats them from
    the tail and in the middle; flare: how far the strands part at the head. gaps between them stay grass"""
    L = line(P); N = len(L) - 1; px = {}; T = AIR[level]; rnd = random.Random(seed)
    def at(q, o):
        i = max(0, min(N - 1, int(q * N))); a, b = L[i], L[i + 1]; d = math.dist(a, b) or 1; u, v = (b[0] - a[0]) / d, (b[1] - a[1]) / d; return a[0] + v * o, a[1] - u * o, math.degrees(math.atan2(u, -v))
    S = []
    for j in range(n):
        k = j / max(1, n - 1); a0 = lo + (hi - lo) * (.0 if j == 0 else rnd.uniform(.1, .42)) + (hi - lo) * torn * rnd.uniform(.35, .75); a1 = hi - (hi - lo) * (0 if j == 0 else .06 + .16 * k + rnd.uniform(0, .1)); S.append((k, a0, a1, rnd.uniform(.2, .8)))
    for k, a0, a1, hole in reversed(S):
        m = max(2, round((a1 - a0) * N * 1.6))
        if a1 - a0 < .06: continue
        for i in range(m + 1):
            t = i / m; q = lerp(a0, a1, t); o = side * (w / 2 - k * w) * (.35 + .65 * min(1, (q - lo) / (hi - lo) * 1.6)) * (1 + flare * max(0, t - .7) * 3 * (1 if k < .5 else 1.6)); r = fat * (1 - k * .45) * (math.sin(min(1, t * 1.12 + .04) * math.pi * .5) ** 1.2) * min(1, (1 - t) * 7 + .25)
            if torn > .3 and abs(t - hole) < .09 * torn: continue
            x, y, g = at(q, o)
            for a in range(-3, 4):
                z = a / 2
                if abs(z) <= max(.3, r / 2): p = at(q, o + z * side); px[round(p[0]), round(p[1])] = T[0] if (z >= 0 and t > .3 and k < .6) else T[1] if t > .16 or z > 0 else T[2]
    px = whole(px, 7)
    for i in range(straws):
        q = lo + (hi - lo) * (torn * .5 + (1 - torn * .5) * (i + .5) / straws); x, y, g = at(q, side * (rnd.choice((-.62, .72, .95, -.9)) * w + rnd.uniform(-1, 1))); stick(px, x, y, g + rnd.uniform(-34, 34), rnd.choice((4, 5, 6)), STRAW[level])
    return px
def blow(d0, d1, r, k, level=2, at=(0, -4), seed=1):    # the way his whole length went, d0 to d1 degrees round his feet. k 0 born, 1 peak, 2 torn, 3 last shreds
    lo, hi, torn = ((.35, .8, 0), (0, 1, 0), (.2, 1, .5), (.45, 1, .9))[k]; side = 1 if d1 > d0 else -1; w = {1: 4, 2: 11, 3: 14}[level]
    px = sheet_(ring(d0, d1, r, at), w, level, lo, hi, torn, {1: 2, 2: 4, 3: 5}[level], seed, {1: 1, 2: 5, 3: 4}[level] if k else 1, side, {1: 2, 2: 2.8, 3: 3.2}[level], .5)
    if level == 3 and k in (1, 2):                       # the storm: its back is torn up into tongues
        for i in range(4): q = .3 + i * .18; g = d0 + (d1 - d0) * q; u = UPV(g); lick(px, (at[0] + u[0] * (r + 6), at[1] + u[1] * (r + 6)), g - 90 - 50 * side, (7, 13, 10, 15)[i] * (1 if k == 1 else .6), 2.4, 'Wyb', .6 * side)
    return px
WAY = ((-22, 1), (-31, -10), (-34, -27), (-27, -44), (-10, -55), (12, -54), (27, -44), (35, -28))
def breaker(k, level=2, seed=4):                        # the wind he wound up stands behind him and falls over his head on the foe. k 0 1 2 up, 3 breaks, 4 torn, 5 last. its foot is broad, at the lip the strands part like fingers
    lo, hi, torn = ((0, .32, 0), (0, .6, 0), (0, .86, 0), (.06, 1, .08), (.34, 1, .5), (.62, 1, .9))[k]; W = 19 if level == 2 else 22
    px = sheet_(WAY, W, level, lo, hi, torn, 6, seed, 9 if k in (2, 3) else 5, -1, 3.4, .55)
    if k in (2, 3, 4):                                   # what it throws off its back, few and long
        L = line(WAY)
        for i, (q, l) in enumerate(((.28, 9), (.5, 14), (.68, 10))):
            if lo < q < hi: a, b = L[int(q * 80)], L[int(q * 80) + 1]; g = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])); u = UPV(g); lick(px, (a[0] + u[0] * W * .55, a[1] + u[1] * W * .55), g - 34, l, 2.6, 'Wsso' if level == 2 else 'Wyb', .5, seed)
    return px
def sickle(ph, level=2, k=1, r=27):                     # the wind that goes with him while he bends round: one flat sheet low over the grass, never a closed ring: a third of the way, its head at ph degrees (0 ahead, clockwise from above), split into behind and before him
    P = [(math.cos(math.radians(ph - 135 + i * 11.25)) * r, math.sin(math.radians(ph - 135 + i * 11.25)) * r * .42 - 3 - 4 * i / 12) for i in range(13)]; torn = (0, 0, .45, .8)[k]
    q = sheet_(P, {1: 4, 2: 9, 3: 11}[level], level, (.5, 0, .15, .3)[k], 1, torn, {1: 2, 2: 4, 3: 5}[level], 3, 4, 1, 2.6, .4); return {p: c for p, c in q.items() if p[1] < -3}, {p: c for p, c in q.items() if p[1] >= -3}
def flat(l, k, level=2, seed=2):                        # behind him who flew flat across: the air closes on his way, wide where he left, a point where he is; it lies along the way at his height
    out = {}; [out.update(sheet_([(-l, y0 * 1.6), (-l * .6, y0 * 1.2), (-l * .25, y0 * .8), (-7, y0 * .45)], 5, level, (.5, 0, .3, .5)[k], 1, (0, 0, .5, .9)[k], 2, seed + i, 2, side, 2.4)) for i, (y0, side) in enumerate(((-6, 1), (6, -1)))]; return out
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
    px = {}; J = {1: ((-60, 11, 2), (-18, 15, 2.4), (22, 14, 2.4), (66, 10, 2), (180, 7, 1.6)), 2: ((-96, 12, 1.9), (-58, 18, 2.4), (-29, 23, 2.6), (-3, 15, 2.2), (24, 24, 2.6), (52, 17, 2.4), (94, 12, 1.9), (170, 9, 1.7), (-150, 8, 1.6)), 3: ((-112, 15, 2.2), (-74, 21, 2.7), (-44, 29, 3), (-16, 19, 2.5), (10, 28, 3), (38, 22, 2.8), (72, 18, 2.4), (118, 13, 2), (165, 11, 2), (-155, 10, 1.8))}[level]; T = {1: 'WWy', 2: 'WWso', 3: 'WWyb'}[level]
    for i, (a, l, w) in enumerate(J):
        g = a + ang; L = l * size * (.55, 1, 1.12)[k]
        if k < 2: lick(px, (0, 0), g, L, w * size * (1.3, 1, 1)[k], T if k else 'WWW', (-.3 if a < 0 else .3))
        else: u = (math.cos(math.radians(g)), math.sin(math.radians(g))); lick(px, (u[0] * L * .6, u[1] * L * .6), g, L * .5, w * .75, T[1:], (-.5 if a < 0 else .5))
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
